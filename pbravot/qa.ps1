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
Remove-Item $out, $md, $err, $done -ErrorAction SilentlyContinue

if ($Detach) {
    $a = "-NoLogo -NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" -Repo `"$Repo`" -Name `"$Name`" -Programador $Programador -Effort $Effort -DtDir `"$DtDir`""
    if ($Visible) { $a += ' -Visible' }
    Start-Process powershell.exe -ArgumentList $a -WindowStyle Hidden | Out-Null
    "lanzado: QA $Name. Senal de fin: $done"
    exit 0
}

if (Test-Path $evid) { Remove-Item $evid -Recurse -Force }
New-Item -ItemType Directory -Force -Path $evid | Out-Null

. (Join-Path $PSScriptRoot 'pbravot-perfil.ps1')
if ($Programador -eq 'deep') { Set-PBravoTDeepEnv; $model = 'deepseek-flash' }
else { Clear-PBravoTModelEnv; $model = 'claude-sonnet-5-5' }

# Navegador: Chrome si esta instalado, si no Edge (viene con Windows)
$browser = 'msedge'
foreach ($c in "$env:ProgramFiles\Google\Chrome\Application\chrome.exe", "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe", "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe") {
    if (Test-Path $c) { $browser = 'chrome'; break }
}
$pw = @('/c', 'npx', '-y', '@playwright/mcp@0.0.85', '--browser', $browser, '--isolated',
        '--caps', 'vision', '--console-level', 'error', '--output-dir', $evid)
if (-not $Visible) { $pw += '--headless' }
$mcp = @{ mcpServers = @{ qa = @{ command = 'cmd'; args = $pw } } }
$mcpFile = Join-Path $runDir 'mcp.json'
$utf8 = New-Object Text.UTF8Encoding $false
[IO.File]::WriteAllText($mcpFile, ($mcp | ConvertTo-Json -Depth 5), $utf8)

$cliArgs = @('-p', '--output-format', 'json', '--model', $model, '--effort', $Effort,
    '--tools', 'TodoWrite',
    '--strict-mcp-config', '--mcp-config', $mcpFile,
    '--setting-sources', 'project',
    '--allowedTools', 'mcp__qa',
    '--disallowedTools', 'mcp__qa__browser_evaluate,mcp__qa__browser_run_code,mcp__qa__browser_network_requests,mcp__qa__browser_install')

$protocolo = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'qa-agente.md'), [Text.Encoding]::UTF8)
$prompt = $protocolo + "`n`n---`n`n# Encargo de esta corrida`n`n" + [IO.File]::ReadAllText($encargo, [Text.Encoding]::UTF8)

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

$res = $null
$line = ($raw -split "`n" | Where-Object { $_.TrimStart().StartsWith('{') -and $_ -match '"session_id"' } | Select-Object -Last 1)
if ($line) { try { $res = $line | ConvertFrom-Json } catch { $res = $null } }
$texto = if ($res) { [string]$res.result } else { $raw }
[IO.File]::WriteAllText($md, $texto, $utf8)
$m = [regex]::Match($texto, 'VEREDICTO:\s*(PASA|FALLA|BLOQUEADO)')
$veredicto = if ($m.Success) { $m.Groups[1].Value } else { 'SIN_VEREDICTO' }
$capturas = @(Get-ChildItem $evid -Recurse -File -Include *.png, *.jpeg, *.jpg -ErrorAction SilentlyContinue).Count

$estado = @(
    "exit=$code",
    "veredicto=$veredicto",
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
