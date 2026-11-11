# qa-prod.ps1 - Humo de SOLO LECTURA sobre la app real en produccion, despues de cada deploy
# (Metodo pBravoT). Lo lanza el Director tras cada push que despliega.
#
# Tres barreras de solo lectura, independientes del agente:
#   1. El agente solo tiene herramientas de lectura (navegar, ver, consola, red): sin clic,
#      teclado, formularios, JavaScript ni subida de archivos.
#   2. qa-prod-solo-lectura.js corta en el navegador todo POST/PUT/PATCH/DELETE y todo submit.
#   3. qa-prod-guardia.ps1 (hook) bloquea navegar fuera del host de produccion y a rutas con
#      posible efecto por GET (logout, borrar, confirmar, /api/...).
#
# Config: <repo>\.pbravot\qa-entorno.json, bloque "humoProd":
#   { "url": "https://app.ejemplo.com",
#     "publicas": [ { "ruta": "/login", "debeVerse": ["Iniciar sesion"] } ],
#     "privadas": [ { "ruta": "/", "debeVerse": ["Inicio"] } ],
#     "excluir": "regex de rutas a no visitar", "enlacesExtra": 10,
#     "permitirPost": "regex de rutas cuyas lecturas usan POST al abrir la pagina (server actions)",
#     "versionUrl": "/version.txt (opcional: responde con el commit desplegado)", "esperaSeg": 300 }
# Sesion (opcional): qa-prod-sesion.ps1 guarda cifrada con DPAPI la sesion de una cuenta de
# solo lectura; sin sesion se revisan las publicas y que las privadas redirijan al login.
#
# Uso: qa-prod.ps1 -Repo <repo> [-Name <nombre>] [-EsperarDeploy] [-SinSesion] [-Visible] [-DtDir <ruta>] [-Detach]
# Salida: <DtDir>\logs\qa-<Name>.md / .auditoria.txt / .done ; pendientes en QA-REGISTRO.md (critica)
param(
    [Parameter(Mandatory = $true)][string]$Repo,
    [string]$Name = '',
    [string]$DtDir = '',
    [switch]$EsperarDeploy,
    [switch]$SinSesion,
    [switch]$Visible,
    [switch]$Detach
)
$ErrorActionPreference = 'Stop'
$Repo = (Resolve-Path $Repo).Path
if ($DtDir -eq '') { $DtDir = Join-Path (Split-Path $Repo -Parent) '_dt' }
$commit = ''
try { $commit = (git -C $Repo rev-parse --short HEAD 2>$null) } catch { }
if ($Name -eq '') { $Name = "prod-$commit-" + (Get-Date -Format 'HHmm') }
$qaDir = Join-Path $DtDir 'qa'; $logDir = Join-Path $DtDir 'logs'
$runDir = Join-Path $qaDir $Name; $evid = Join-Path $runDir 'evidencia'
$encargo = Join-Path $qaDir "$Name.md"
New-Item -ItemType Directory -Force -Path $qaDir, $logDir | Out-Null
$base = "qa-$Name"
$md = Join-Path $logDir "$base.md"; $out = Join-Path $logDir "$base.json"
$err = Join-Path $logDir "$base.err.txt"; $done = Join-Path $logDir "$base.done"
$aud = Join-Path $logDir "$base.auditoria.txt"
Remove-Item $out, $md, $err, $done, $aud -ErrorAction SilentlyContinue
$utf8 = New-Object Text.UTF8Encoding $false

function Stop-Con([string]$v, [string]$motivo) {
    [IO.File]::WriteAllText($done, "exit=2`r`nveredicto=$v`r`nveredicto_final=$v`r`nmotivo=$motivo`r`ncommit=$commit", $utf8)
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
if (@($h.publicas).Count + @($h.privadas).Count -eq 0) { Stop-Con 'RECHAZADO' 'humoProd sin rutas "publicas" ni "privadas"' }

if ($Detach) {
    $a = "-NoLogo -NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" -Repo `"$Repo`" -Name `"$Name`" -DtDir `"$DtDir`""
    if ($EsperarDeploy) { $a += ' -EsperarDeploy' }; if ($SinSesion) { $a += ' -SinSesion' }; if ($Visible) { $a += ' -Visible' }
    Start-Process powershell.exe -ArgumentList $a -WindowStyle Hidden | Out-Null
    "lanzado: humo en produccion $Name. Senal de fin: $done"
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

# --- Sesion de solo lectura (DPAPI) si existe
. (Join-Path $PSScriptRoot 'pbravot-perfil.ps1')
$secName = 'PBRAVOT_PROD_SESION_' + (((Split-Path $Repo -Leaf) -replace '[^A-Za-z0-9]', '_').ToUpper())
$conSesion = (-not $SinSesion) -and (Test-PBravoTSecret $secName)

# --- Encargo generado desde la config
$n = 0
$L = New-Object System.Collections.Generic.List[string]
$L.Add("# Humo en produccion - $Name"); $L.Add('')
$L.Add("URL de produccion: $prodUrl"); $L.Add("Commit desplegado: $commit")
$L.Add("Sesion: $(if ($conSesion) { 'si (cuenta de solo lectura ya iniciada)' } else { 'no (sin sesion)' })"); $L.Add('')
$L.Add('## Casos'); $L.Add('')
function Add-Caso([string]$ruta, [string]$dado, [string]$entonces) {
    $script:n++; $id = 'QA-P{0:D2}' -f $script:n
    $script:L.Add("### $id (obligatorio) $ruta"); $script:L.Add("- Dado: $dado")
    $script:L.Add("- Cuando: navego a $prodUrl$ruta"); $script:L.Add("- Entonces: $entonces"); $script:L.Add('')
}
function Ver($r) { $v = @($r.debeVerse | Where-Object { $_ }); if ($v.Count) { ' y se ve: ' + (($v | ForEach-Object { '"' + $_ + '"' }) -join ', ') } else { '' } }
foreach ($r in @($h.publicas)) {
    if (-not $r) { continue }
    if ($conSesion) { Add-Caso $r.ruta 'con la sesion de solo lectura' 'carga sin errores en pantalla, consola ni red; si redirige dentro de la app porque ya hay sesion, tambien es correcto' }
    else { Add-Caso $r.ruta 'sin sesion' ("la pagina carga completa, sin errores en pantalla, consola ni red" + (Ver $r)) }
}
foreach ($r in @($h.privadas)) {
    if (-not $r) { continue }
    if ($conSesion) { Add-Caso $r.ruta 'con la sesion de solo lectura' ("la pagina carga con datos, sin errores en pantalla, consola ni red" + (Ver $r)) }
    else { Add-Caso $r.ruta 'sin sesion' 'redirige a la pantalla de inicio de sesion sin mostrar datos ni errores' }
}
$extra = if ($null -ne $h.enlacesExtra) { [int]$h.enlacesExtra } else { 10 }
if ($extra -gt 0) { $L.Add('## Enlaces descubiertos'); $L.Add("Navega ademas a hasta $extra enlaces internos que no esten en los casos.") }
[IO.File]::WriteAllText($encargo, ($L -join "`n"), $utf8)

if (Test-Path $runDir) { Remove-Item $runDir -Recurse -Force }
New-Item -ItemType Directory -Force -Path $evid, (Join-Path $evid '.claude') | Out-Null
$sesionFile = Join-Path $runDir 'sesion.json'

try {
    # Hook guardia (project settings del directorio de trabajo del agente)
    $guardia = Join-Path $PSScriptRoot 'qa-prod-guardia.ps1'
    $hook = @{ hooks = @{ PreToolUse = @(@{ matcher = 'mcp__qa__browser_navigate'; hooks = @(@{ type = 'command'; command = "powershell -NoProfile -ExecutionPolicy Bypass -File `"$guardia`"" }) }) } }
    [IO.File]::WriteAllText((Join-Path $evid '.claude\settings.json'), ($hook | ConvertTo-Json -Depth 8), $utf8)
    $env:PBRAVOT_PROD_HOST = $prodHost
    $env:PBRAVOT_PROD_EXCLUIR = [string]$h.excluir

    # init-script de esta corrida: regex de POST permitidos + barrera de solo lectura
    $initJs = Join-Path $runDir 'solo-lectura.js'
    $pre = if ($h.permitirPost) { 'window.__pbPermitirPost = new RegExp(' + (ConvertTo-Json ([string]$h.permitirPost)) + ');' } else { '' }
    [IO.File]::WriteAllText($initJs, $pre + [Environment]::NewLine + [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'qa-prod-solo-lectura.js')), $utf8)
    $browser = 'msedge'
    foreach ($c in "$env:ProgramFiles\Google\Chrome\Application\chrome.exe", "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe", "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe") { if (Test-Path $c) { $browser = 'chrome'; break } }
    $pw = @('/c', 'npx', '-y', '@playwright/mcp@0.0.85', '--browser', $browser, '--isolated',
            '--caps', 'vision', '--console-level', 'warning', '--output-dir', $evid,
            '--init-script', $initJs, '--block-service-workers')
    if ($conSesion) { [IO.File]::WriteAllText($sesionFile, (Get-PBravoTSecret $secName), $utf8); $pw += @('--storage-state', $sesionFile) }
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
    $ErrorActionPreference = 'Continue'
    Set-Location $evid
    $inicio = Get-Date
    $raw = ($prompt | & claude @cliArgs 2> $err | Out-String)
    $code = $LASTEXITCODE
    $fin = Get-Date
} finally {
    Remove-Item $sesionFile -Force -ErrorAction SilentlyContinue
    Remove-Item Env:PBRAVOT_PROD_HOST, Env:PBRAVOT_PROD_EXCLUIR -ErrorAction SilentlyContinue
}
[IO.File]::WriteAllText($out, $raw, $utf8)
$res = $null
$line = ($raw -split "`n" | Where-Object { $_.TrimStart().StartsWith('{') -and $_ -match '"session_id"' } | Select-Object -Last 1)
if ($line) { try { $res = $line | ConvertFrom-Json } catch { } }
$texto = if ($res) { [string]$res.result } else { $raw }
[IO.File]::WriteAllText($md, $texto, $utf8)
$m = [regex]::Match($texto, 'VEREDICTO:\s*(PASA|FALLA|BLOQUEADO)')
$veredicto = if ($m.Success) { $m.Groups[1].Value } else { 'SIN_VEREDICTO' }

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
$registro = @(& (Join-Path $PSScriptRoot 'qa-registrar.ps1') -Repo $Repo -Name $Name -Informe $md -Veredicto "PRODUCCION $vFinal" -Commit $commit -Evidencia $runDir -SevFalla 'critica')
$clave = @($clave) + @($registro | Where-Object { $_ -match '^(pendientes_|hook_precommit|registro=)' })
$estado = @("exit=$code", "veredicto=$veredicto", ($clave -join "`r`n"), "modo=produccion-solo-lectura", "url=$prodUrl",
    "sesion=$conSesion", "commit=$commit", "evidencia=$evid", "inicio=$($inicio.ToString('s'))", "fin=$($fin.ToString('s'))",
    "session_id=$(if ($res) { $res.session_id })", "cost_usd=$(if ($res) { $res.total_cost_usd })")
[IO.File]::WriteAllText($done, ($estado -join "`r`n"), $utf8)
