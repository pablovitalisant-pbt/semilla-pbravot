# qa.ps1 - Fase E (QA) del Metodo pBravoT: lanza al Agente de QA en modo headless.
# El Agente de QA prueba "desde afuera": solo tiene un navegador aislado (Playwright MCP),
# sin herramientas para leer codigo, archivos ni terminal.
#
# Uso:
#   qa.ps1 -Repo <ruta-repo> -Name <nombre> [-Programador sonnet|deep] [-Effort medium]
#          [-Visible] [-DtDir <ruta>] [-Detach]
#
# Encargo: <DtDir>\qa\<Name>.md  (casos Dado/Cuando/Entonces, URL, datos, exploracion)
#          se le antepone ~/.claude/pbravot/qa-agente.md (protocolo del Agente de QA)
# Salida:  <DtDir>\qa\<Name>\evidencia\*.png   capturas
#          <DtDir>\logs\qa-<Name>.md / .json / .err.txt
#          <DtDir>\logs\qa-<Name>.done   estado final + veredicto (senal de fin)
# Por defecto el Agente de QA es Sonnet 5.5 (medium): otro modelo y otra sesion que el
# Programador, sin acceso al codigo.
param(
    [Parameter(Mandatory = $true)][string]$Repo,
    [Parameter(Mandatory = $true)][string]$Name,
    [ValidateSet('sonnet', 'deep')][string]$Programador = 'sonnet',
    [ValidateSet('low', 'medium', 'high')][string]$Effort = 'medium',
    [string]$DtDir = '',
    [switch]$Visible,
    [switch]$SinRegistro,   # qa-ciclo.ps1 registra despues de re-probar las fallas
    [switch]$SoloValidar,   # valida el encargo y termina (pruebas de la semilla)
    [switch]$Detach
)
$ErrorActionPreference = 'Stop'
$Repo = (Resolve-Path $Repo).Path
if ($DtDir -eq '') { $DtDir = Join-Path (Split-Path $Repo -Parent) '_dt' }
$qaDir = Join-Path $DtDir 'qa'
$logDir = Join-Path $DtDir 'logs'
$runDir = Join-Path $qaDir $Name
$evid = Join-Path $runDir 'evidencia'
$encargo = Join-Path $qaDir "$Name.md"
New-Item -ItemType Directory -Force -Path $qaDir, $logDir | Out-Null
if (-not (Test-Path $encargo)) { throw "No existe el encargo de QA: $encargo" }

$base = "qa-$Name"
$out = Join-Path $logDir "$base.json"; $md = Join-Path $logDir "$base.md"
$err = Join-Path $logDir "$base.err.txt"; $done = Join-Path $logDir "$base.done"
$aud = Join-Path $logDir "$base.auditoria.txt"
Remove-Item $out, $md, $err, $done, $aud -ErrorAction SilentlyContinue
$utf8 = New-Object Text.UTF8Encoding $false

# --- Validacion del encargo ANTES de lanzar (URL permitida y casos bien formados)
function Stop-Rechazo([string]$motivo) {
    [IO.File]::WriteAllText($done, "exit=2`r`nveredicto=RECHAZADO`r`nveredicto_final=RECHAZADO`r`nmotivo=$motivo", $utf8)
    "RECHAZADO: $motivo"
    exit 2
}
$cfg = $null
$cfgPath = Join-Path $Repo '.pbravot\qa-entorno.json'
if (Test-Path $cfgPath) { $cfg = Get-Content $cfgPath -Raw | ConvertFrom-Json }
$textoEnc = [IO.File]::ReadAllText($encargo, [Text.Encoding]::UTF8)
$mu = [regex]::Match($textoEnc, 'URL de pruebas:\s*(https?://[^\s)]+)')
if (-not $mu.Success) { Stop-Rechazo 'el encargo no declara "URL de pruebas: http..."' }
$hostQa = ([Uri]$mu.Groups[1].Value).Host.ToLower()
$locales = @('localhost', '127.0.0.1', '[::1]', '::1')
$permitido = ($locales -contains $hostQa) -or $hostQa.EndsWith('.localhost') -or $hostQa.EndsWith('.test')
if ($cfg -and $cfg.preview) { if (@($cfg.preview) -contains $hostQa) { $permitido = $true } }
if ($cfg -and $cfg.produccion) { if (@($cfg.produccion | ForEach-Object { $_.ToLower() }) -contains $hostQa) { Stop-Rechazo "la URL de pruebas ($hostQa) es un dominio de produccion" } }
if (-not $permitido) { Stop-Rechazo "la URL de pruebas ($hostQa) no es local ni un preview declarado en .pbravot\qa-entorno.json" }
$bloques = [regex]::Split($textoEnc, '(?m)^(?=###\s+QA-)') | Where-Object { $_ -match '^###\s+QA-' }
$esBarrido = $textoEnc -match '(?m)^##\s+Barrido'
if (@($bloques).Count -eq 0 -and -not $esBarrido) { Stop-Rechazo 'el encargo no tiene casos "### QA-xx (obligatorio)" ni seccion "## Barrido"' }
foreach ($b in $bloques) {
    $id = [regex]::Match($b, '^###\s+(QA-[A-Za-z0-9_-]+)').Groups[1].Value
    if ($b -notmatch '\((no\s+)?obligatorio\)') { Stop-Rechazo "el caso $id no dice (obligatorio) o (no obligatorio)" }
    foreach ($k in 'Dado:', 'Cuando:', 'Entonces:') { if ($b -notmatch [regex]::Escape($k)) { Stop-Rechazo "al caso $id le falta $k" } }
}

if ($SoloValidar) {
    [IO.File]::WriteAllText($done, "veredicto=VALIDO`r`nveredicto_final=VALIDO", $utf8)
    'VALIDO'; exit 0
}

if ($Detach) {
    $a = "-NoLogo -NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" -Repo `"$Repo`" -Name `"$Name`" -Programador $Programador -Effort $Effort -DtDir `"$DtDir`""
    if ($Visible) { $a += ' -Visible' }; if ($SinRegistro) { $a += ' -SinRegistro' }
    Start-Process powershell.exe -ArgumentList $a -WindowStyle Hidden | Out-Null
    "lanzado: QA $Name. Senal de fin: $done"
    exit 0
}

if (Test-Path $evid) { Remove-Item $evid -Recurse -Force }
New-Item -ItemType Directory -Force -Path $evid | Out-Null
# Archivos que los casos pueden pedir subir (<DtDir>\qa\archivos): el navegador de QA solo acepta
# subir archivos de su carpeta de evidencia, por eso se copian ahi.
$notaArch = ''
$archDir = Join-Path $qaDir 'archivos'
if (Test-Path $archDir) {
    Copy-Item $archDir (Join-Path $evid 'archivos') -Recurse -Force
    $lista = @(Get-ChildItem (Join-Path $evid 'archivos') -File -Recurse | ForEach-Object { '- ' + $_.FullName })
    if ($lista.Count) { $notaArch = "`n`n## Archivos para subir`nCuando un caso pida subir un archivo, usa SOLO estas rutas (la herramienta de subida solo acepta archivos de tu carpeta de evidencia):`n" + ($lista -join "`n") + "`n" }
}

. (Join-Path $PSScriptRoot 'pbravot-perfil.ps1')
if ($Programador -eq 'deep') { Set-PBravoTDeepEnv; $model = 'deepseek-flash' }
else { Clear-PBravoTModelEnv; $model = 'claude-sonnet-5-5' }

# Navegador: Chrome si esta instalado, si no Edge (viene con Windows)
$browser = 'msedge'
foreach ($c in "$env:ProgramFiles\Google\Chrome\Application\chrome.exe", "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe", "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe") {
    if (Test-Path $c) { $browser = 'chrome'; break }
}
$pwVer = (Get-Content (Join-Path $PSScriptRoot 'playwright-mcp.txt') -TotalCount 1).Trim()   # version unica de Playwright MCP
$pw = @('/c', 'npx', '-y', "@playwright/mcp@$pwVer", '--browser', $browser, '--isolated',
        '--caps', 'vision', '--console-level', 'error', '--output-dir', $evid)
if (-not $Visible) { $pw += '--headless' }
$mcp = @{ mcpServers = @{ qa = @{ command = 'cmd'; args = $pw } } }
$mcpFile = Join-Path $runDir 'mcp.json'
[IO.File]::WriteAllText($mcpFile, ($mcp | ConvertTo-Json -Depth 5), $utf8)

$cliArgs = @('-p', '--output-format', 'json', '--model', $model, '--effort', $Effort,
    '--tools', 'TodoWrite',
    '--strict-mcp-config', '--mcp-config', $mcpFile,
    '--setting-sources', 'project',
    '--allowedTools', 'mcp__qa',
    '--disallowedTools', 'mcp__qa__browser_evaluate,mcp__qa__browser_run_code,mcp__qa__browser_run_code_unsafe,mcp__qa__browser_network_requests,mcp__qa__browser_install')

$protocolo = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'qa-agente.md'), [Text.Encoding]::UTF8)
$prompt = $protocolo + "`n`n---`n`n# Encargo de esta corrida`n`n" + [IO.File]::ReadAllText($encargo, [Text.Encoding]::UTF8) + $notaArch

$commit = ''
try { $commit = (git -C $Repo rev-parse --short HEAD 2>$null) } catch { }

$OutputEncoding = $utf8
[Console]::OutputEncoding = $utf8
$ErrorActionPreference = 'Continue'
Set-Location $evid
$inicio = Get-Date
$raw = ($prompt | & claude @cliArgs 2> $err | Out-String)
$code = $LASTEXITCODE
$fin = Get-Date
[IO.File]::WriteAllText($out, $raw, $utf8)
# Sesion de Claude Code vencida o invalida: no es un informe INVALIDO, es BLOQUEADO con causa clara.
$errTxt = if (Test-Path $err) { [IO.File]::ReadAllText($err) } else { '' }
if (($raw + $errTxt) -match 'Failed to authenticate|OAuth session expired|Invalid API key|Please run /login|Not logged in') {
    $msg = "VEREDICTO: BLOQUEADO`n`nEl Agente de QA no pudo iniciar: la sesion de Claude Code no es valida (vencida o sin login).`nSolucion: en PowerShell escribe ``claude`` y luego ``/login`` con la cuenta de siempre; despues repite la corrida.`n"
    [IO.File]::WriteAllText($md, $msg, $utf8)
    [IO.File]::WriteAllText($done, (@("exit=$code", 'veredicto=BLOQUEADO', 'veredicto_final=BLOQUEADO', 'causa=autenticacion', 'motivo=sesion de Claude Code vencida o sin login: claude /login', "agente=$Programador", "model=$model") -join "`r`n"), $utf8)
    exit 0
}

$res = $null
$line = ($raw -split "`n" | Where-Object { $_.TrimStart().StartsWith('{') -and $_ -match '"session_id"' } | Select-Object -Last 1)
if ($line) { try { $res = $line | ConvertFrom-Json } catch { $res = $null } }
$texto = if ($res) { [string]$res.result } else { $raw }
[IO.File]::WriteAllText($md, $texto, $utf8)
$m = [regex]::Match($texto, 'VEREDICTO:\s*(PASA|FALLA|BLOQUEADO)')
$veredicto = if ($m.Success) { $m.Groups[1].Value } else { 'SIN_VEREDICTO' }
$capturas = @(Get-ChildItem $evid -Recurse -File -Include *.png, *.jpeg, *.jpg -ErrorAction SilentlyContinue).Count

# --- Auditoria mecanica del informe (no depende del agente)
$transcript = ''
if ($res -and $res.session_id) {
    $tf = Get-ChildItem (Join-Path $HOME '.claude\projects') -Recurse -Filter "$($res.session_id).jsonl" -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($tf) { $transcript = $tf.FullName }
}
$audit = @(& (Join-Path $PSScriptRoot 'qa-auditar.ps1') -Encargo $encargo -Informe $md -Evidencia $evid -Transcript $transcript)
[IO.File]::WriteAllText($aud, ($audit -join "`r`n"), $utf8)
$corte = [Array]::IndexOf($audit, '---')
$clave = if ($corte -ge 0) { $audit[0..($corte - 1)] } else { $audit }
$consola = if ($corte -ge 0) { $audit[($corte + 1)..($audit.Count - 1)] } else { @() }
[IO.File]::AppendAllText($md, "`n`n---`n" + ($consola -join "`n") + "`n", $utf8)

# --- Registro automatico de pendientes en el repo (QA-REGISTRO.md) + hook pre-commit
$vFinal = (($clave | Where-Object { $_ -match '^veredicto_final=' }) -replace '^veredicto_final=', '')
$registro = if ($SinRegistro) { @('registro=omitido (qa-ciclo registra tras re-probar)') } else { @(& (Join-Path $PSScriptRoot 'qa-registrar.ps1') -Repo $Repo -Name $Name -Informe $md -Veredicto $vFinal -Commit $commit -Evidencia $runDir) }
$clave = @($clave) + @($registro | Where-Object { $_ -match '^(pendientes_|hook_precommit|registro=)' })

$estado = @(
    "exit=$code",
    "veredicto=$veredicto",
    ($clave -join "`r`n"),
    "agente=$Programador",
    "model=$model",
    "effort=$Effort",
    "navegador=$browser",
    "commit=$commit",
    "capturas=$capturas",
    "evidencia=$evid",
    "inicio=$($inicio.ToString('s'))",
    "fin=$($fin.ToString('s'))",
    "segundos=$([int]($fin - $inicio).TotalSeconds)",
    "session_id=$(if ($res) { $res.session_id })",
    "is_error=$(if ($res) { $res.is_error })",
    "num_turns=$(if ($res) { $res.num_turns })",
    "cost_usd=$(if ($res) { $res.total_cost_usd })"
)
[IO.File]::WriteAllText($done, ($estado -join "`r`n"), $utf8)
