# probar-cobertura-rutas.ps1 - Pruebas de qa-prod-cobertura.ps1 (Metodo pBravoT).
# (d) sin rutasDesde un proyecto Next sigue usando page.*; con rutasDesde se usa el comando JSON.
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\qa-prod-cobertura.ps1')
$utf8 = New-Object Text.UTF8Encoding $false
$fallos = 0
function Ok([bool]$cond, [string]$msg) { if ($cond) { "OK   $msg" } else { "FALLA $msg"; $script:fallos++ } }

$tmp = Join-Path ([IO.Path]::GetTempPath()) ('pbravot-cob-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $tmp | Out-Null
try {
    # Fixture Next.js: con y sin grupos/segmentos dinamicos
    foreach ($f in @('app/page.tsx', 'app/(panel)/usuarios/page.tsx', 'app/clientes/[id]/page.tsx', 'app/@modal/x/page.tsx', 'src/app/socio/page.tsx')) {
        $p = Join-Path $tmp $f
        [IO.Directory]::CreateDirectory((Split-Path $p -Parent)) | Out-Null
        Set-Content -LiteralPath $p -Value 'export default function P(){return null}' -Encoding utf8
    }
    & git -C $tmp init -q 2>$null
    & git -C $tmp add -A 2>$null
    $h = [pscustomobject]@{ publicas = @([pscustomobject]@{ ruta = '/login' }); privadas = @([pscustomobject]@{ ruta = '/' }); excluir = '' }

    # (d) sin rutasDesde: page.* del App Router (dinamicas fuera)
    $rutas = @(Get-RutasProyecto -Repo $tmp -HumoProd $h)
    Ok ($rutas -contains '/' -and $rutas -contains '/usuarios' -and $rutas -contains '/socio') 'Next sin rutasDesde: usa page.*'
    Ok ($rutas -notcontains '/clientes/[id]') 'Next sin rutasDesde: excluye segmentos dinamicos'
    $sin = @(Get-PantallasSinCaso -RutasProyecto $rutas -HumoProd $h)
    Ok ($sin -contains '/usuarios' -and $sin -notcontains '/') 'Next sin rutasDesde: detecta pantallas sin caso'

    # rutasDesde: array JSON, {rutas:[]}, dinamicas ignoradas, barras normalizadas
    Set-Content -Path (Join-Path $tmp 'rutas.mjs') -Value "console.log(JSON.stringify({ rutas: ['/login','admin/usuarios/','/admin/viajes/:id','/admin/usuarios'] }));" -Encoding utf8
    $h2 = [pscustomobject]@{ publicas = @([pscustomobject]@{ ruta = '/login' }); privadas = @([pscustomobject]@{ ruta = '/admin/usuarios' }); excluir = ''; rutasDesde = 'node rutas.mjs' }
    $rutas2 = @(Get-RutasProyecto -Repo $tmp -HumoProd $h2)
    Ok ($rutas2.Count -eq 2 -and $rutas2 -contains '/login' -and $rutas2 -contains '/admin/usuarios') 'rutasDesde: normaliza, deduplica e ignora dinamicas'
    $sin2 = @(Get-PantallasSinCaso -RutasProyecto $rutas2 -HumoProd $h2)
    Ok ($sin2.Count -eq 0) 'rutasDesde: cobertura completa sin faltantes'

    # rutasDesde con array simple y excluir
    Set-Content -Path (Join-Path $tmp 'rutas.mjs') -Value "console.log(JSON.stringify(['/login','/peligrosa']));" -Encoding utf8
    $h3 = [pscustomobject]@{ publicas = @([pscustomobject]@{ ruta = '/login' }); privadas = @(); excluir = '^/peligrosa$'; rutasDesde = 'node rutas.mjs' }
    $rutas3 = @(Get-RutasProyecto -Repo $tmp -HumoProd $h3)
    $sin3 = @(Get-PantallasSinCaso -RutasProyecto $rutas3 -HumoProd $h3)
    Ok ($rutas3 -contains '/peligrosa' -and $sin3.Count -eq 0) 'rutasDesde: array simple y excluir aplican'

    # rutasDesde invalido / fallido -> error claro (qa-prod.ps1 lo convierte en BLOQUEADO)
    Set-Content -Path (Join-Path $tmp 'rutas.mjs') -Value "console.log('no soy json');" -Encoding utf8
    $e1 = ''; try { Get-RutasProyecto -Repo $tmp -HumoProd $h2 | Out-Null } catch { $e1 = $_.Exception.Message }
    Ok ($e1 -match 'JSON valido') 'rutasDesde invalido: error claro'
    Set-Content -Path (Join-Path $tmp 'rutas.mjs') -Value "process.exit(4);" -Encoding utf8
    $e2 = ''; try { Get-RutasProyecto -Repo $tmp -HumoProd $h2 | Out-Null } catch { $e2 = $_.Exception.Message }
    Ok ($e2 -match 'exit 4') 'rutasDesde con exit distinto de 0: error claro'

    # permitirPost: string = host de la app; objeto = mapa host -> regex (host normalizado a minusculas)
    $m1 = Get-MapaPermitirPost ([pscustomobject]@{ permitirPost = '^/api/accion$' }) 'App.Ejemplo.com'
    Ok ($m1.Count -eq 1 -and $m1['app.ejemplo.com'] -eq '^/api/accion$') 'permitirPost string: se aplica al host de la app'
    $m2 = Get-MapaPermitirPost ([pscustomobject]@{ permitirPost = [pscustomobject]@{ 'REF.supabase.co' = '^/rest/v1/rpc/listar$'; 'Otro.Host' = '^/x$' } }) 'app.ejemplo.com'
    Ok ($m2.Count -eq 2 -and $m2['ref.supabase.co'] -match 'rpc/listar' -and $m2['otro.host'] -eq '^/x$') 'permitirPost objeto: mapa por host en minusculas'
    $m3 = Get-MapaPermitirPost ([pscustomobject]@{}) 'app.ejemplo.com'
    Ok ($m3.Count -eq 0) 'permitirPost ausente: no permite ningun POST'
} finally {
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
if ($fallos) { "`n$fallos FALLA(S)"; exit 1 }
"`nTODAS LAS PRUEBAS PASARON"
