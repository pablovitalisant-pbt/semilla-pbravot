# Prueba qa-env-prueba.ps1: aplicacion de envDesde y guardas.
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\qa-env-prueba.ps1')
function Assert($c, [string]$m) { if (-not $c) { Write-Host "FALLA: $m"; exit 1 }; Write-Host "ok: $m" }
$utf8 = New-Object Text.UTF8Encoding $false
$root = Join-Path $env:TEMP ('pbravot-env-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
$cfg = '{"envArchivos":[".env"],"envDesde":{"DATABASE_URL":"TEST_DATABASE_URL"},"guardas":[{"var":"DATABASE_URL","distintoDe":"DATABASE_URL"}]}'
function Nuevo([string]$n, [string]$e, [switch]$SinCfg) {
    $r = Join-Path $root $n; New-Item -ItemType Directory -Force -Path $r | Out-Null
    if (-not $SinCfg) {
        New-Item -ItemType Directory -Force -Path (Join-Path $r '.pbravot') | Out-Null
        [IO.File]::WriteAllText((Join-Path $r '.pbravot\qa-entorno.json'), $cfg, $utf8)
    }
    [IO.File]::WriteAllText((Join-Path $r '.env'), $e, $utf8); $r
}
# (a) TEST apunta a test.host: DATABASE_URL queda en test.host y no se filtran valores
$ra = Nuevo 'a' "DATABASE_URL=postgres://u:p@prod.host/db`nTEST_DATABASE_URL=postgres://u:p@test.host/db`n"
$res = Set-PBravoTEnvPrueba -Repo $ra
Assert ($res -eq 'env_prueba=aplicado (DATABASE_URL<-TEST_DATABASE_URL, host test.host)') "a) resumen: $res"
Assert ($res -notmatch 'u:p') 'a) el resumen no contiene usuario/clave'
Assert ([Environment]::GetEnvironmentVariable('DATABASE_URL', 'Process') -eq 'postgres://u:p@test.host/db') 'a) DATABASE_URL quedo en test.host'
# (b) TEST apunta al host de produccion: error
$rb = Nuevo 'b' "DATABASE_URL=postgres://u:p@prod.host/db`nTEST_DATABASE_URL=postgres://u:p@prod.host/x`n"
$err = ''; try { Set-PBravoTEnvPrueba -Repo $rb | Out-Null } catch { $err = $_.Exception.Message }
Assert ($err -match 'GUARDA') "b) guarda aborta: $err"
# (c) falta TEST_DATABASE_URL: error
$rc = Nuevo 'c' "DATABASE_URL=postgres://u:p@prod.host/db`n"
$err = ''; try { Set-PBravoTEnvPrueba -Repo $rc | Out-Null } catch { $err = $_.Exception.Message }
Assert ($err -match 'TEST_DATABASE_URL') "c) error por variable faltante: $err"
# (d) repo sin .pbravot\qa-entorno.json: no_configurado
$res = Set-PBravoTEnvPrueba -Repo (Nuevo 'd' "DATABASE_URL=postgres://u:p@prod.host/db`n" -SinCfg)
Assert ($res -eq 'env_prueba=no_configurado') "d) sin config: $res"
Remove-Item $root -Recurse -Force -ErrorAction SilentlyContinue
Write-Host 'RESULTADO: env-prueba OK'
exit 0
