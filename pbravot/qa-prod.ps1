# qa-prod.ps1 - Humo de SOLO LECTURA sobre la app real en produccion, despues de cada deploy
# (Metodo pBravoT). Lo lanza el Director tras cada push que despliega.
#
# Orden (detalle en PBRAVOT-QA.md seccion 7):
#   1. Commit ya aprobado (_dt\logs\qa-prod-aprobados.txt) -> PASA sin hacer nada (-Forzar repite).
#   2. Cobertura: toda pantalla page.* de la app debe tener caso en humoProd, si no -> INCOMPLETO.
#   3. Pasada anon SIN IA (qa-prod-mecanico.js, 0 tokens): publicas cargan; privadas redirigen al login.
#   4. Pasada por rol SIN IA, con el navegador de QA del rol (qa-prod-sesion.ps1 -Rol <rol>, una vez):
#      las del rol cargan con lo que deben; las de otros roles no se muestran; menu debeVer/noDebeVer.
#   5. IA (agente Sonnet, solo lectura) solo sobre las pantallas cuyo page.* cambio desde el ultimo
#      commit aprobado, si la pasada sin IA del rol paso. -ConIA: todas (release).
# Veredicto final = el peor (FALLA > INVALIDO/INCOMPLETO > BLOQUEADO > PASA).
#
# Barreras de solo lectura: el script no hace clic ni escribe y el agente no tiene herramientas para
# eso; a nivel de red se cortan PUT/PATCH/DELETE y POST fuera de permitirPost, y qa-prod-solo-lectura.js
# corta fetch/XHR/beacon/submit; con IA, qa-prod-guardia.ps1 bloquea salir del host y rutas peligrosas.
## Config: <repo>\.pbravot\qa-entorno.json, bloque "humoProd":
#   { "url": "https://app.ejemplo.com",
#     "roles": { "admin": { "debeVer": ["Usuarios"] }, "operador": { "noDebeVer": ["Usuarios"] } },
#     "publicas": [ { "ruta": "/login", "debeVerse": ["Iniciar sesion"] } ],
#     "privadas": [ { "ruta": "/", "debeVerse": ["Inicio"] },
#                   { "ruta": "/usuarios", "roles": ["admin"], "debeVerse": ["Usuarios"] } ],
#     "excluir": "regex de rutas a no visitar", "enlacesExtra": 8,
#     "rutasDesde": "node .pbravot/rutas.mjs (opcional: imprime JSON con las rutas; reemplaza page.*)",
#     "permitirPost": "^/api/accion$ (host de la app) | { "<host>": "<regex de pathname>" }",
#     "versionUrl": "/version.txt (opcional: responde con el commit desplegado)", "esperaSeg": 240,
#     "sesionUrl": "/api/auth/session", "rolCampo": "user.role",
#     "rolDesde": { "tipo": "supabase", "url": "https://<ref>.supabase.co", "anonKey": "...",
#                   "tabla": "perfiles", "campo": "rol" } }
#   sesionUrl (opcional): GET de solo lectura que devuelve la sesion; antes de cada pasada por rol
#   se consulta para RENOVAR la sesion y comprobar que es del rol (rolCampo). Auth.js: /api/auth/session.
#   rolDesde (opcional, alternativa a sesionUrl): en Supabase la sesion vive en localStorage del navegador
#   (sb-<ref>-auth-token) y el rol en una tabla: se lee el token del perfil de QA y se consulta por REST.
#   Una privada sin "roles" la deben ver todos los roles.
#
# Uso: qa-prod.ps1 -Repo <repo> [-Name <nombre>] [-EsperarDeploy] [-ConIA] [-Forzar] [-Visible] [-DtDir <ruta>] [-ConQAUI] [-Detach]
# Salida: <DtDir>\logs\qa-<Name>.done (resumen) y qa-<Name>-<pasada>.md/.auditoria.txt/.done
param(
    [Parameter(Mandatory = $true)][string]$Repo,
    [string]$Name = '',
    [string]$DtDir = '',
    [switch]$EsperarDeploy,
    [switch]$Visible,
    [switch]$ConIA,
    [switch]$Forzar,
    [switch]$ConQAUI,
    [switch]$Detach
)
$ErrorActionPreference = 'Stop'
$Repo = (Resolve-Path $Repo).Path
if ($DtDir -eq '') { $DtDir = Join-Path (Split-Path $Repo -Parent) '_dt' }
$commit = ''
try { $commit = (git -C $Repo rev-parse --short HEAD 2>$null) } catch { }
if ($Name -eq '') { $Name = "prod-$commit-" + (Get-Date -Format 'HHmm') }
$qaDir = Join-Path $DtDir 'qa'; $logDir = Join-Path $DtDir 'logs'
New-Item -ItemType Directory -Force -Path $qaDir, $logDir | Out-Null
$done = Join-Path $logDir "qa-$Name.done"
Remove-Item $done -ErrorAction SilentlyContinue
$utf8 = New-Object Text.UTF8Encoding $false

# QA de UI opcional: si el proyecto lo desactivo (.pbravot/pbravot.json -> "qaUI": false) no se gasta
# nada. -ConQAUI lo corre igual (el usuario lo pidio para esta vez). Sin pbravot.json = activado.
$pbCfg = Join-Path $Repo '.pbravot\pbravot.json'
if (-not $ConQAUI -and (Test-Path $pbCfg) -and ((Get-Content $pbCfg -Raw | ConvertFrom-Json).qaUI -eq $false)) {
    [IO.File]::WriteAllText($done, "veredicto_final=OMITIDO`r`nmotivo=QA de UI desactivado en .pbravot/pbravot.json (-ConQAUI para correrlo igual)", (New-Object Text.UTF8Encoding $false))
    'OMITIDO: QA de UI desactivado en este proyecto'
    exit 0
}
function Stop-Con([string]$v, [string]$motivo) {
    [IO.File]::WriteAllText($done, "exit=2`r`nveredicto_final=$v`r`nmotivo=$motivo`r`ncommit=$commit", $utf8)
    "${v}: $motivo"
    exit 2
}

$cfgPath = Join-Path $Repo '.pbravot\qa-entorno.json'
if (-not (Test-Path $cfgPath)) { Stop-Con 'RECHAZADO' "no existe $cfgPath" }
$cfg = [IO.File]::ReadAllText($cfgPath, [Text.Encoding]::UTF8) | ConvertFrom-Json
$h = $cfg.humoProd
if (-not $h -or -not $h.url) { Stop-Con 'RECHAZADO' 'qa-entorno.json no tiene "humoProd.url"' }
$prodUrl = ([string]$h.url).TrimEnd('/')
$prodHost = ([Uri]$prodUrl).Host.ToLower()
if (([Uri]$prodUrl).Scheme -ne 'https') { Stop-Con 'RECHAZADO' 'humoProd.url debe ser https' }
if (-not (@($cfg.produccion | ForEach-Object { $_.ToLower() }) -contains $prodHost)) { Stop-Con 'RECHAZADO' "humoProd.url ($prodHost) no esta en la lista 'produccion' de qa-entorno.json" }
$publicas = @($h.publicas | Where-Object { $_ })
$privadas = @($h.privadas | Where-Object { $_ })
$roles = @(); if ($h.roles) { $roles = @($h.roles.PSObject.Properties | ForEach-Object { $_.Name }) }
if ($privadas.Count -gt 0 -and $roles.Count -eq 0) { Stop-Con 'RECHAZADO' 'humoProd tiene "privadas" pero no "roles" (ej: "roles": { "admin": {} })' }
foreach ($p in $privadas) { foreach ($r in @($p.roles | Where-Object { $_ })) { if ($roles -notcontains $r) { Stop-Con 'RECHAZADO' "la privada $($p.ruta) usa el rol '$r', que no esta en humoProd.roles" } } }
if ($h.rolDesde -and [string]$h.rolDesde.tipo -ne 'supabase') { Stop-Con 'RECHAZADO' 'humoProd.rolDesde.tipo debe ser "supabase"' }

# Cobertura del proyecto (page.* o rutasDesde) y normalizacion de permitirPost.
. (Join-Path $PSScriptRoot 'qa-prod-cobertura.ps1')
$permitirPost = Get-MapaPermitirPost $h $prodHost
$rolDesdeJson = '-'
if ($h.rolDesde) { $rolDesdeJson = $h.rolDesde | ConvertTo-Json -Compress -Depth 5 }

if ($Detach) {
    $a = "-NoLogo -NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" -Repo `"$Repo`" -Name `"$Name`" -DtDir `"$DtDir`""
    if ($EsperarDeploy) { $a += ' -EsperarDeploy' }; if ($Visible) { $a += ' -Visible' }; if ($ConIA) { $a += ' -ConIA' }; if ($Forzar) { $a += ' -Forzar' }; if ($ConQAUI) { $a += ' -ConQAUI' }
    Start-Process powershell.exe -ArgumentList $a -WindowStyle Hidden | Out-Null
    "lanzado: humo en produccion $Name. Senal de fin: $done"
    exit 0
}

# --- Commit ya aprobado por el humo: no se repite (salvo -Forzar o -ConIA)
$login = if ($h.login) { [string]$h.login } else { '/login' }
$aprobadosTxt = Join-Path $logDir 'qa-prod-aprobados.txt'
$aprobados = @(); if (Test-Path $aprobadosTxt) { $aprobados = @(Get-Content $aprobadosTxt | Where-Object { $_ }) }
if ($commit -and -not $Forzar -and -not $ConIA -and ($aprobados -contains $commit)) {
    [IO.File]::WriteAllText($done, "exit=0`r`nveredicto_final=PASA`r`nmotivo=el commit $commit ya paso el humo; no se repite (usar -Forzar para repetir)`r`ncommit=$commit`r`ncost_usd=0", $utf8)
    "PASA: el commit $commit ya paso el humo; no se repite"
    exit 0
}

# --- Esperar a que produccion sirva este commit
if ($EsperarDeploy) {
    $espera = if ($h.esperaSeg) { [int]$h.esperaSeg } else { 300 }
    if ($h.versionUrl) {
        $vu = if (([string]$h.versionUrl).StartsWith('http')) { [string]$h.versionUrl } else { $prodUrl + $h.versionUrl }
        $limite = (Get-Date).AddSeconds($espera); $listo = $false
        while ((Get-Date) -lt $limite) {
            try { $c = (Invoke-WebRequest $vu -UseBasicParsing -TimeoutSec 15 -Headers @{ 'Cache-Control' = 'no-cache' }).Content; if ([string]$c -match [regex]::Escape($commit)) { $listo = $true; break } } catch { }
            Start-Sleep 15
        }
        if (-not $listo) { Stop-Con 'BLOQUEADO' "produccion no sirve el commit $commit tras $espera s ($vu)" }
    } else { Start-Sleep $espera }
}

# --- Produccion responde?
try { $null = Invoke-WebRequest $prodUrl -UseBasicParsing -TimeoutSec 30 -MaximumRedirection 5 }
catch {
    $sc = $null; try { $sc = [int]$_.Exception.Response.StatusCode } catch { }
    if (-not $sc -or $sc -ge 500) { Stop-Con 'FALLA' "produccion no responde ($prodUrl): $($_.Exception.Message)" }
}

. (Join-Path $PSScriptRoot 'pbravot-perfil.ps1')

# playwright-core que trae Playwright MCP y navegador del sistema
$pwPkg = Get-ChildItem (Join-Path $env:LOCALAPPDATA 'npm-cache\_npx') -Recurse -Depth 4 -Filter package.json -ErrorAction SilentlyContinue |
    Where-Object { $_.FullName -match '\\@playwright\\mcp\\package\.json$' -and (Get-Content $_.FullName -Raw) -match '"version":\s*"0\.0\.85"' } | Select-Object -First 1
$pwCore = if ($pwPkg) { Join-Path (Split-Path (Split-Path (Split-Path $pwPkg.FullName))) 'playwright-core' } else { '' }
$canal = 'msedge'
foreach ($b in "$env:ProgramFiles\Google\Chrome\Application\chrome.exe", "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe", "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe") { if (Test-Path $b) { $canal = 'chrome'; break } }

function Ver($r) { $v = @($r.debeVerse | Where-Object { $_ }); if ($v.Count) { ' y se ve: ' + (($v | ForEach-Object { '"' + $_ + '"' }) -join ', ') } else { '' } }

# --- Una pasada = un encargo + una corrida del agente + auditoria + registro
function Invoke-Pasada([string]$tag, [string]$perfilDir, [string]$titulo, $casos, [string]$modo = 'ia') {
    $pn = "$Name-$tag"
    $runDir = Join-Path $qaDir $pn; $evid = Join-Path $runDir 'evidencia'
    $encargo = Join-Path $qaDir "$pn.md"
    $md = Join-Path $logDir "qa-$pn.md"; $out = Join-Path $logDir "qa-$pn.json"
    $err = Join-Path $logDir "qa-$pn.err.txt"; $dn = Join-Path $logDir "qa-$pn.done"; $aud = Join-Path $logDir "qa-$pn.auditoria.txt"
    Remove-Item $out, $md, $err, $dn, $aud -ErrorAction SilentlyContinue

    # --- Modo SIN IA (por defecto): qa-prod-mecanico.js revisa los casos con Playwright, 0 tokens
    if ($modo -eq 'mecanico') {
        if (-not $pwCore) { return [pscustomobject]@{ tag = $tag; veredicto = 'BLOQUEADO'; motivo = 'no encuentro playwright-core (ejecutar instalar-semilla.ps1)'; costo = 0 } }
        if (Test-Path $runDir) { Remove-Item $runDir -Recurse -Force }
        New-Item -ItemType Directory -Force -Path $evid | Out-Null
        $initJs = Join-Path $runDir 'solo-lectura.js'
        $pre = if ($permitirPost.Count) { 'window.__pbPermitirPost = ' + ($permitirPost | ConvertTo-Json -Compress) + ';' } else { '' }
        [IO.File]::WriteAllText($initJs, $pre + [Environment]::NewLine + [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'qa-prod-solo-lectura.js')), $utf8)
        $i = 0; $lista = @()
        foreach ($c in $casos) {
            $i++
            $lista += [pscustomobject]@{ id = ('QA-{0}{1:D2}' -f ($tag.Substring(0, [Math]::Min(3, $tag.Length)).ToUpper()), $i); ruta = $c.ruta; tipo = $c.tipo; textos = @($c.textos | Where-Object { $_ }); esperado = $c.entonces }
        }
        $enc = [pscustomobject]@{ canal = $canal; perfil = $perfilDir; base = $prodUrl; login = $login; permitirPost = $permitirPost; initScript = $initJs; evidencia = $evid; informe = $md; casos = $lista }
        $encJson = Join-Path $runDir 'encargo.json'
        [IO.File]::WriteAllText($encJson, ($enc | ConvertTo-Json -Depth 6), $utf8)
        $inicio = Get-Date
        $prevE = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
        $sal = (& node (Join-Path $PSScriptRoot 'qa-prod-mecanico.js') $pwCore $encJson 2> $err | Select-Object -Last 1)
        $code = $LASTEXITCODE; $ErrorActionPreference = $prevE; $fin = Get-Date
        $s = $null; try { $s = $sal | ConvertFrom-Json } catch { }
        $vFinal = if ($s -and $s.veredicto) { [string]$s.veredicto } else { 'BLOQUEADO' }
        $mot = if ($s -and $s.motivo) { [string]$s.motivo } elseif (-not $s) { 'qa-prod-mecanico.js no entrego resultado (ver ' + $err + ')' } else { '' }
        $registro = @()
        if ((Test-Path $md) -and ($vFinal -ne 'PASA' -or ($s -and [int]$s.consola -gt 0))) {
            $registro = @(& (Join-Path $PSScriptRoot 'qa-registrar.ps1') -Repo $Repo -Name $pn -Informe $md -Veredicto "PRODUCCION $vFinal" -Commit $commit -Evidencia $runDir -SevFalla 'critica' -SoloNuevos)
        }
        $estado = @("exit=$code", "veredicto_final=$vFinal", 'modo=sin-ia', "casos=$($lista.Count)", "fallas=$(if ($s) { $s.fallas })", "errores_consola=$(if ($s) { $s.consola })") +
            @($registro | Where-Object { $_ -match '^(pendientes_|hook_precommit|registro=)' }) +
            @("pasada=$titulo", "url=$prodUrl", "commit=$commit", "evidencia=$evid", "inicio=$($inicio.ToString('s'))", "fin=$($fin.ToString('s'))", 'cost_usd=0')
        if ($mot) { $estado += "motivo=$mot" }
        [IO.File]::WriteAllText($dn, ($estado -join "`r`n"), $utf8)
        return [pscustomobject]@{ tag = $tag; veredicto = $vFinal; motivo = $mot; costo = 0 }
    }

    $L = New-Object System.Collections.Generic.List[string]
    $L.Add("# Humo en produccion - $pn"); $L.Add('')
    $L.Add("URL de produccion: $prodUrl"); $L.Add("Commit desplegado: $commit"); $L.Add("Pasada: $titulo"); $L.Add('')
    $L.Add('## Casos'); $L.Add('')
    $i = 0
    foreach ($c in $casos) {
        $i++; $id = 'QA-{0}{1:D2}' -f ($tag.Substring(0, [Math]::Min(3, $tag.Length)).ToUpper()), $i
        $L.Add("### $id (obligatorio) $($c.ruta)"); $L.Add("- Dado: $($c.dado)")
        $L.Add("- Cuando: navego a $prodUrl$($c.ruta)"); $L.Add("- Entonces: $($c.entonces)"); $L.Add('')
    }
    $extra = if ($null -ne $h.enlacesExtra) { [int]$h.enlacesExtra } else { 8 }
    if ($perfilDir -and $extra -gt 0) { $L.Add('## Enlaces descubiertos'); $L.Add("Navega ademas a hasta $extra enlaces internos que no esten en los casos.") }
    [IO.File]::WriteAllText($encargo, ($L -join "`n"), $utf8)

    if (Test-Path $runDir) { Remove-Item $runDir -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $evid, (Join-Path $evid '.claude') | Out-Null
    $raw = ''; $code = -1; $inicio = Get-Date; $fin = $inicio
    try {
        $guardia = Join-Path $PSScriptRoot 'qa-prod-guardia.ps1'
        $hook = @{ hooks = @{ PreToolUse = @(@{ matcher = 'mcp__qa__browser_navigate'; hooks = @(@{ type = 'command'; command = "powershell -NoProfile -ExecutionPolicy Bypass -File `"$guardia`"" }) }) } }
        [IO.File]::WriteAllText((Join-Path $evid '.claude\settings.json'), ($hook | ConvertTo-Json -Depth 8), $utf8)
        $env:PBRAVOT_PROD_HOST = $prodHost
        $env:PBRAVOT_PROD_EXCLUIR = [string]$h.excluir

        $initJs = Join-Path $runDir 'solo-lectura.js'
        $pre = if ($permitirPost.Count) { 'window.__pbPermitirPost = ' + ($permitirPost | ConvertTo-Json -Compress) + ';' } else { '' }
        [IO.File]::WriteAllText($initJs, $pre + [Environment]::NewLine + [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'qa-prod-solo-lectura.js')), $utf8)
        $browser = 'msedge'
        foreach ($b in "$env:ProgramFiles\Google\Chrome\Application\chrome.exe", "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe", "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe") { if (Test-Path $b) { $browser = 'chrome'; break } }
        $pwVer = (Get-Content (Join-Path $PSScriptRoot 'playwright-mcp.txt') -TotalCount 1).Trim()   # version unica de Playwright MCP
$pw = @('/c', 'npx', '-y', "@playwright/mcp@$pwVer", '--browser', $browser,
                '--caps', 'vision', '--console-level', 'warning', '--output-dir', $evid,
                '--init-script', $initJs, '--block-service-workers')
        if ($perfilDir) { $pw += @('--user-data-dir', $perfilDir) } else { $pw += '--isolated' }
        if (-not $Visible) { $pw += '--headless' }
        $mcpFile = Join-Path $runDir 'mcp.json'
        [IO.File]::WriteAllText($mcpFile, (@{ mcpServers = @{ qa = @{ command = 'cmd'; args = $pw } } } | ConvertTo-Json -Depth 5), $utf8)

        $lectura = 'browser_navigate,browser_navigate_back,browser_snapshot,browser_take_screenshot,browser_console_messages,browser_network_requests,browser_network_request,browser_wait_for,browser_find'
        $escritura = 'browser_click,browser_type,browser_fill_form,browser_press_key,browser_select_option,browser_hover,browser_drag,browser_drop,browser_file_upload,browser_evaluate,browser_run_code_unsafe,browser_run_code,browser_handle_dialog,browser_emulate_media,browser_resize,browser_tabs,browser_close,browser_install'
        $cliArgs = @('-p', '--output-format', 'json', '--model', 'claude-sonnet-5-5', '--effort', 'medium',
            '--tools', 'TodoWrite', '--strict-mcp-config', '--mcp-config', $mcpFile, '--setting-sources', 'project',
            '--allowedTools', (($lectura -split ',' | ForEach-Object { "mcp__qa__$_" }) -join ','),
            '--disallowedTools', (($escritura -split ',' | ForEach-Object { "mcp__qa__$_" }) -join ','))
        Clear-PBravoTModelEnv
        $protocolo = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'qa-prod-agente.md'), [Text.Encoding]::UTF8)
        $prompt = $protocolo + "`n`n---`n`n# Encargo de esta corrida`n`n" + [IO.File]::ReadAllText($encargo, [Text.Encoding]::UTF8)

        $OutputEncoding = $utf8; [Console]::OutputEncoding = $utf8
        $prev = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
        Push-Location $evid
        $inicio = Get-Date
        $raw = ($prompt | & claude @cliArgs 2> $err | Out-String)
        $code = $LASTEXITCODE
        $fin = Get-Date
        Pop-Location
        $ErrorActionPreference = $prev
    } finally {
        Remove-Item Env:PBRAVOT_PROD_HOST, Env:PBRAVOT_PROD_EXCLUIR -ErrorAction SilentlyContinue
    }
    [IO.File]::WriteAllText($out, $raw, $utf8)
    $res = $null
    $line = ($raw -split "`n" | Where-Object { $_.TrimStart().StartsWith('{') -and $_ -match '"session_id"' } | Select-Object -Last 1)
    if ($line) { try { $res = $line | ConvertFrom-Json } catch { } }
    $texto = if ($res) { [string]$res.result } else { $raw }
    [IO.File]::WriteAllText($md, $texto, $utf8)

    $transcript = ''
    if ($res -and $res.session_id) { $tf = Get-ChildItem (Join-Path $HOME '.claude\projects') -Recurse -Filter "$($res.session_id).jsonl" -ErrorAction SilentlyContinue | Select-Object -First 1; if ($tf) { $transcript = $tf.FullName } }
    $audit = @(& (Join-Path $PSScriptRoot 'qa-auditar.ps1') -Encargo $encargo -Informe $md -Evidencia $evid -Transcript $transcript)
    [IO.File]::WriteAllText($aud, ($audit -join "`r`n"), $utf8)
    $corte = [Array]::IndexOf($audit, '---')
    $clave = if ($corte -ge 0) { $audit[0..($corte - 1)] } else { $audit }
    $consola = if ($corte -ge 0) { $audit[($corte + 1)..($audit.Count - 1)] } else { @() }
    $consola = @($consola | Where-Object { $_ -notmatch 'pbravot-solo-lectura' })
    [IO.File]::AppendAllText($md, "`n`n---`n" + ($consola -join "`n") + "`n", $utf8)

    $vFinal = (($clave | Where-Object { $_ -match '^veredicto_final=' }) -replace '^veredicto_final=', '')
    $registro = @(& (Join-Path $PSScriptRoot 'qa-registrar.ps1') -Repo $Repo -Name $pn -Informe $md -Veredicto "PRODUCCION $vFinal" -Commit $commit -Evidencia $runDir -SevFalla 'critica' -SoloNuevos)
    $clave = @($clave) + @($registro | Where-Object { $_ -match '^(pendientes_|hook_precommit|registro=)' })
    $estado = @("exit=$code", ($clave -join "`r`n"), "pasada=$titulo", "url=$prodUrl", "commit=$commit", "evidencia=$evid",
        "inicio=$($inicio.ToString('s'))", "fin=$($fin.ToString('s'))", "session_id=$(if ($res) { $res.session_id })", "cost_usd=$(if ($res) { $res.total_cost_usd })")
    [IO.File]::WriteAllText($dn, ($estado -join "`r`n"), $utf8)
    return [pscustomobject]@{ tag = $tag; veredicto = $vFinal; motivo = ''; costo = $(if ($res) { $res.total_cost_usd } else { 0 }) }
}

$resultados = @()

# --- Pantallas que cambio este deploy (desde el ultimo commit aprobado): solo esas van a la pasada con IA.
# Se mapean los page.* del App Router de Next.js a su ruta (sin grupos "(x)" ni slots "@x").
$cambiadas = @()
$baseAprob = if ($aprobados.Count) { $aprobados[-1] } else { '' }
if ($baseAprob -and $commit -and $h.iaEnCambios -ne $false) {
    foreach ($fc in @(git -C $Repo diff --name-only "$baseAprob..$commit" 2>$null)) {
        $mm = [regex]::Match([string]$fc, '^(?:src/)?app/(?:(.*)/)?page\.[jt]sx?$')
        if ($mm.Success) { $cambiadas += '/' + ((($mm.Groups[1].Value -split '/') | Where-Object { $_ -and $_ -notmatch '^\(.*\)$' -and $_ -notmatch '^@' }) -join '/') }
    }
}

# --- Cobertura: toda pantalla de la app debe tener caso en humoProd.
# Next.js: page.* del App Router (sin segmentos dinamicos). Vite/React Router: humoProd.rutasDesde.
try { $rutasProyecto = @(Get-RutasProyecto -Repo $Repo -HumoProd $h) }
catch {
    $rutasProyecto = @()
    $resultados += [pscustomobject]@{ tag = 'cobertura'; veredicto = 'BLOQUEADO'; motivo = "no se pudo obtener la lista de pantallas: $($_.Exception.Message)"; costo = 0 }
}
if ($h.rutasDesde -and $rutasProyecto.Count -eq 0) {
    $resultados += [pscustomobject]@{ tag = 'cobertura'; veredicto = 'BLOQUEADO'; motivo = "humoProd.rutasDesde no devolvio rutas estaticas ($($h.rutasDesde))"; costo = 0 }
} else {
    $sinCaso = @(Get-PantallasSinCaso -RutasProyecto $rutasProyecto -HumoProd $h)
    if ($sinCaso.Count) { $resultados += [pscustomobject]@{ tag = 'cobertura'; veredicto = 'INCOMPLETO'; motivo = 'pantallas sin caso en humoProd (agregarlas a .pbravot/qa-entorno.json): ' + ($sinCaso -join ', '); costo = 0 } }
}

# --- Pasada sin sesion
$casosAnon = @()
foreach ($r in $publicas) { $casosAnon += [pscustomobject]@{ ruta = $r.ruta; dado = 'sin sesion'; entonces = ('la pagina carga completa, sin errores en pantalla, consola ni red' + (Ver $r)); tipo = 'carga'; textos = @($r.debeVerse | Where-Object { $_ }) } }
foreach ($r in $privadas) { $casosAnon += [pscustomobject]@{ ruta = $r.ruta; dado = 'sin sesion'; entonces = 'redirige a la pantalla de inicio de sesion sin mostrar datos ni errores'; tipo = 'redirigeLogin'; textos = @() } }
if ($casosAnon.Count) { $resultados += Invoke-Pasada 'anon' '' 'sin sesion' $casosAnon 'mecanico' }

# --- Una pasada por rol
foreach ($rol in $roles) {
    $tag = ($rol -replace '[^A-Za-z0-9]', '').ToLower()
    $perfil = Join-Path $env:LOCALAPPDATA ('pbravot\navegador-qa\' + (($rol -replace '[^A-Za-z0-9]', '_').ToLower()))
    $marca = Join-Path $perfil 'pbravot-apps.txt'
    $secRol = 'PBRAVOT_QA_SESION_' + (($prodHost + '_' + $rol) -replace '[^A-Za-z0-9]', '_').ToUpper()
    if (-not (((Test-Path $marca) -and (@(Get-Content $marca) -contains $prodHost)) -or (Test-PBravoTSecret $secRol))) {
        $resultados += [pscustomobject]@{ tag = $tag; veredicto = 'BLOQUEADO'; motivo = "el navegador de QA del rol '$rol' no tiene sesion en esta app: el usuario corre qa-prod-sesion.ps1 -Repo `"$Repo`" -Rol $rol (una vez)"; costo = 0 }
        continue
    }
    if ($h.sesionUrl -or $h.rolDesde) {
        if (-not $pwCore) { $resultados += [pscustomobject]@{ tag = $tag; veredicto = 'BLOQUEADO'; motivo = 'no encuentro playwright-core (ejecutar instalar-semilla.ps1)'; costo = 0 }; continue }
        $su = '-'
        if ($h.sesionUrl) { $su = if (([string]$h.sesionUrl).StartsWith('http')) { [string]$h.sesionUrl } else { $prodUrl + $h.sesionUrl } }
        $campo = if ($h.rolCampo) { [string]$h.rolCampo } else { '-' }
        $prevE = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
        # Sesion guardada por qa-prod-sesion.ps1 (DPAPI): se inyecta y se guarda renovada. Asi no depende de que este
        # proceso pueda descifrar las cookies que Chrome guardo en el proceso del usuario.
        $secNombre = 'PBRAVOT_QA_SESION_' + (($prodHost + '_' + $rol) -replace '[^A-Za-z0-9]', '_').ToUpper()
        $ckTmp = '-'
        $secJson = Get-PBravoTSecret $secNombre
        if ($secJson) { $ckTmp = Join-Path $env:TEMP ("pbravot-ck-" + [guid]::NewGuid().ToString('N') + '.json'); [IO.File]::WriteAllText($ckTmp, $secJson, $utf8) }
        try {
            $sj = (& node (Join-Path $PSScriptRoot 'qa-prod-renovar.js') $pwCore $canal $perfil $su $campo $rol $ckTmp $prodUrl $rolDesdeJson 2>$null | Select-Object -Last 1)
            if ($ckTmp -ne '-' -and (Test-Path $ckTmp)) {
                $nuevo = [IO.File]::ReadAllText($ckTmp)
                if ($nuevo -and $nuevo -ne $secJson) {
                    Initialize-PBravoTDpapi
                    $enc = [Security.Cryptography.ProtectedData]::Protect([Text.Encoding]::UTF8.GetBytes($nuevo), $null, [Security.Cryptography.DataProtectionScope]::CurrentUser)
                    [IO.File]::WriteAllText((Get-PBravoTSecretPath $secNombre), [Convert]::ToBase64String($enc))
                }
            }
        } finally { if ($ckTmp -ne '-') { Remove-Item $ckTmp -Force -ErrorAction SilentlyContinue } }
        $ErrorActionPreference = $prevE
        $s = $null; try { $s = $sj | ConvertFrom-Json } catch { }
        if (-not $s -or -not $s.ok) {
            $mot = if ($s) { $s.motivo } else { 'no se pudo comprobar la sesion' }
            $resultados += [pscustomobject]@{ tag = $tag; veredicto = 'BLOQUEADO'; motivo = "rol '$rol': $mot. El usuario corre qa-prod-sesion.ps1 -Repo $Repo -Rol $rol"; costo = 0 }
            continue
        }
    }
    $cfgRol = $h.roles.$rol
    $casos = @()
    foreach ($r in $privadas) {
        $rs = @($r.roles | Where-Object { $_ })
        if ($rs.Count -eq 0 -or $rs -contains $rol) {
            $casos += [pscustomobject]@{ ruta = $r.ruta; dado = "con la sesion del rol $rol"; entonces = ('la pagina carga con datos, sin errores en pantalla, consola ni red' + (Ver $r)); tipo = 'carga'; textos = @($r.debeVerse | Where-Object { $_ }) }
        } else {
            $casos += [pscustomobject]@{ ruta = $r.ruta; dado = "con la sesion del rol $rol (esta pantalla es solo para: $($rs -join ', '))"; entonces = 'NO se muestra esta pantalla ni sus datos: responde "no encontrado", "no autorizado" o redirige a otra pantalla, sin error 500 ni datos de la pantalla'; tipo = 'oculta'; textos = @($r.debeVerse | Where-Object { $_ }) }
        }
    }
    $dv = @($cfgRol.debeVer | Where-Object { $_ })
    if ($dv.Count) {
        $casos += [pscustomobject]@{ ruta = '/'; dado = "con la sesion del rol $rol"; entonces = ('en el menu aparecen, visibles, todos estos textos o enlaces: ' + (($dv | ForEach-Object { '"' + $_ + '"' }) -join ', ')); tipo = 'menuVe'; textos = $dv }
    }
    $nv = @($cfgRol.noDebeVer | Where-Object { $_ })
    if ($nv.Count) {
        $casos += [pscustomobject]@{ ruta = '/'; dado = "con la sesion del rol $rol"; entonces = ('en el menu y en la pantalla NO aparece ninguno de estos textos ni enlaces: ' + (($nv | ForEach-Object { '"' + $_ + '"' }) -join ', ')); tipo = 'menuNoVe'; textos = $nv }
    }
    $r = Invoke-Pasada $tag $perfil "con la sesion del rol $rol" $casos 'mecanico'
    $resultados += $r
    # IA solo si lo mecanico paso y hay pantallas de este rol que cambiaron (o -ConIA: todas, para release)
    if ($r.veredicto -eq 'PASA') {
        $casosIA = if ($ConIA) { @($casos) } else { @($casos | Where-Object { $_.tipo -eq 'carga' -and $cambiadas -contains $_.ruta }) }
        if ($casosIA.Count) {
            $r2 = Invoke-Pasada "$tag-ia" $perfil "con la sesion del rol $rol (con IA: $(($casosIA | ForEach-Object { $_.ruta }) -join ', '))" $casosIA 'ia'
            if ($r2.veredicto -eq 'BLOQUEADO') { $r2.motivo = "si el agente vio el login, la sesion del rol '$rol' se cerro: el usuario corre qa-prod-sesion.ps1 -Repo $Repo -Rol $rol" }
            $resultados += $r2
        }
    }
}

# --- Resumen: el peor veredicto manda
$orden = @{ 'FALLA' = 4; 'INVALIDO' = 3; 'INCOMPLETO' = 3; 'BLOQUEADO' = 2; 'PASA' = 1 }
$peor = 'PASA'
foreach ($r in $resultados) { $v = if ($orden.ContainsKey($r.veredicto)) { $r.veredicto } else { 'INVALIDO' }; if ($orden[$v] -gt $orden[$peor]) { $peor = $v } }
$costo = 0; foreach ($r in $resultados) { if ($r.costo) { $costo += [double]$r.costo } }
$lineas = @("exit=0", "veredicto_final=$peor", "modo=produccion-solo-lectura", "url=$prodUrl", "commit=$commit")
foreach ($r in $resultados) { $lineas += "pasada_$($r.tag)=$($r.veredicto)" + $(if ($r.motivo) { " ($($r.motivo))" } else { '' }) }
$lineas += "cost_usd=$costo"
$lineas += "pantallas_con_ia=$(if ($ConIA) { 'todas (-ConIA)' } elseif ($cambiadas.Count) { $cambiadas -join ', ' } else { 'ninguna' })"
if ($peor -eq 'PASA' -and $commit -and ($aprobados -notcontains $commit)) { [IO.File]::AppendAllText($aprobadosTxt, $commit + "`r`n", $utf8) }
$lineas += "detalle=$logDir\qa-$Name-<pasada>.md"
[IO.File]::WriteAllText($done, ($lineas -join "`r`n"), $utf8)
$lineas
