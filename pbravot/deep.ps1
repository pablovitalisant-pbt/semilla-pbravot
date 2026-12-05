# deep.ps1 - Modo PowerShell del Metodo pBravoT.
# El Director Tecnico ejecuta al Programador (Claude Code) en modo headless.
#
# Uso:
#   deep.ps1 -Repo <ruta-repo> -Name <nombre> [-Fase A|BCD|DEBUG]
#            [-Programador auto|deep|sonnet] [-Resume <session_id>] [-DtDir <ruta>] [-Detach]
#
# Prompt:  <DtDir>\prompts\<Name>.md  (si existe <DtDir>\prompts\_base.md se antepone)
# Salida:  <DtDir>\logs\<Name>.json   salida JSON de claude
#          <DtDir>\logs\<Name>.md     texto final del Programador
#          <DtDir>\logs\<Name>.err.txt stderr
#          <DtDir>\logs\<Name>.git.txt git status + diff --stat al terminar
#          <DtDir>\logs\<Name>.done   estado final (se escribe al ultimo: es la senal de fin)
# DtDir por defecto: <carpeta padre del repo>\_dt  (fuera del repo, nunca se commitea)
#
# -Programador auto: deep en horario economico de DeepSeek, sonnet en horario caro.
# -Fase A: solo lectura (+ Skill, para /ponytail-audit y similares). BCD y DEBUG: puede editar y correr comandos, nunca commit/push.
# -Detach: se relanza oculto y vuelve al instante (la tool de PowerShell corta a los 60 s).
param(
    [Parameter(Mandatory = $true)][string]$Repo,
    [Parameter(Mandatory = $true)][string]$Name,
    [ValidateSet('A', 'BCD', 'DEBUG')][string]$Fase = 'BCD',
    [ValidateSet('auto', 'deep', 'sonnet')][string]$Programador = 'auto',
    [string]$DtDir = '',
    [string]$Resume = '',
    [switch]$Detach
)
$ErrorActionPreference = 'Stop'
$Repo = (Resolve-Path $Repo).Path
if ($DtDir -eq '') { $DtDir = Join-Path (Split-Path $Repo -Parent) '_dt' }
$promptDir = Join-Path $DtDir 'prompts'
$logDir = Join-Path $DtDir 'logs'
New-Item -ItemType Directory -Force -Path $promptDir, $logDir | Out-Null
$promptFile = Join-Path $promptDir "$Name.md"
if (-not (Test-Path $promptFile)) { throw "No existe el prompt: $promptFile" }

$out = Join-Path $logDir "$Name.json"
$md = Join-Path $logDir "$Name.md"
$err = Join-Path $logDir "$Name.err.txt"
$git = Join-Path $logDir "$Name.git.txt"
$done = Join-Path $logDir "$Name.done"
Remove-Item $out, $md, $err, $git, $done -ErrorAction SilentlyContinue

. (Join-Path $PSScriptRoot 'pbravot-comun.ps1')

if ($Detach) {
    $a = "-Repo `"$Repo`" -Name `"$Name`" -Fase $Fase -Programador $Programador -DtDir `"$DtDir`""
    if ($Resume -ne '') { $a += " -Resume $Resume" }
    Start-PBravoTDetach -Script $PSCommandPath -Argumentos $a
    "lanzado: $Name (Fase $Fase). Senal de fin: $done"
    exit 0
}

. (Join-Path $PSScriptRoot 'pbravot-perfil.ps1')
if ($Programador -eq 'auto') { $Programador = Get-PBravoTProgramador }

if ($Programador -eq 'deep') {
    Set-PBravoTDeepEnv
    $model = 'deepseek-flash'
    $effort = 'low'
} else {
    Clear-PBravoTModelEnv
    $model = 'claude-sonnet-5-5'
    if ($Fase -eq 'BCD') { $effort = 'low' } else { $effort = 'medium' }
}

$cliArgs = @('-p', '--output-format', 'json', '--model', $model, '--effort', $effort)
if ($Fase -eq 'A') {
    # Fase A = solo lectura de verdad: --allowedTools solo aprueba, no bloquea (v2-24/v2-25 editaron en Fase A)
    $cliArgs += @('--allowedTools', 'Read,Glob,Grep,Skill', '--disallowedTools', 'Edit,Write,MultiEdit,NotebookEdit,Bash')
} else {
    $cliArgs += @('--permission-mode', 'acceptEdits',
        '--allowedTools', 'Read,Edit,Write,Glob,Grep,Bash,WebFetch,WebSearch,Skill',
        '--disallowedTools', 'Bash(git commit:*),Bash(git push:*),Bash(git reset:*),Bash(git checkout:*),Bash(git stash:*),Bash(git rebase:*),Bash(rm -rf:*)')
}
# Guias de diseno (PBRAVOT-DISENO.md): lectura fuera del repo, en todas las fases
$disenoDir = Join-Path $HOME '.claude\diseno'
if (Test-Path $disenoDir) { $cliArgs += @('--add-dir', $disenoDir) }
if ($Resume -ne '') { $cliArgs += @('--resume', $Resume) }

$prompt = [IO.File]::ReadAllText($promptFile, [Text.Encoding]::UTF8)
$base = Join-Path $promptDir '_base.md'
if ((Test-Path $base) -and ($Name -ne '_base')) { $prompt = [IO.File]::ReadAllText($base, [Text.Encoding]::UTF8) + "`n`n" + $prompt }
# Recordatorio de diseno de UI (obligatorio si la tarea toca la UI): PBRAVOT-DISENO.md
$disenoPrompt = Join-Path $PSScriptRoot 'diseno-prompt.md'
if (Test-Path $disenoPrompt) { $prompt = [IO.File]::ReadAllText($disenoPrompt, [Text.Encoding]::UTF8) + "`n`n" + $prompt }

$utf8 = New-Object Text.UTF8Encoding $false
$OutputEncoding = $utf8
[Console]::OutputEncoding = $utf8
$ErrorActionPreference = 'Continue'
Set-Location $Repo
# BCD y DEBUG editan y corren tests/build: el Programador hereda el entorno de prueba, nunca
# el de produccion. En Fase A (solo lectura) no se toca nada.
$envPrueba = 'env_prueba=no_aplica'
if ($Fase -ne 'A') {
    . (Join-Path $PSScriptRoot 'qa-env-prueba.ps1')
    try { $envPrueba = Set-PBravoTEnvPrueba -Repo $Repo }
    catch {
        [IO.File]::WriteAllText($done, (@(
            'exit=1', "programador=$Programador", "fase=$Fase",
            "error=env_prueba $($_.Exception.Message)"
        ) -join "`r`n"), $utf8)
        exit 1
    }
}
$g = (& (Join-Path $PSScriptRoot 'espera.ps1') -DtDir $DtDir -Accion exigir 2>&1 | Out-String); if ($LASTEXITCODE -ne 0) { $g.Trim(); [IO.File]::WriteAllText($done, ((@('exit=1', "fase=$Fase", 'error=esperas_descuidadas') + ($g.Trim() -split "`r?`n")) -join "`r`n"), $utf8); exit 1 }
try { & (Join-Path $PSScriptRoot 'espera.ps1') -DtDir $DtDir -Accion inicio -Name $Name -Tipo "$Programador-$Fase" } catch { "espera=ERROR $($_.Exception.Message)" }
$inicio = Get-Date
# Vigia: si el proveedor rechaza el modelo (unrecognized_model), claude queda colgado sin salida; se corta a los 15 s.
$vigiaModelo = Start-Job -ArgumentList $err, $PID -ScriptBlock { param($e, $padre) while ($true) { Start-Sleep 15; if ((Test-Path $e) -and (Select-String -Path $e -Pattern 'unrecognized_model' -Quiet)) { Get-CimInstance Win32_Process -Filter "ParentProcessId=$padre AND Name='claude.exe'" | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }; break } } }
$raw = ($prompt | & claude @cliArgs 2> $err | Out-String)
Stop-Job $vigiaModelo -ErrorAction SilentlyContinue; Remove-Job $vigiaModelo -Force -ErrorAction SilentlyContinue
if ((Test-Path $err) -and (Select-String -Path $err -Pattern 'unrecognized_model' -Quiet)) { "error=modelo_no_reconocido (relanzar con otro Programador)" }
$code = $LASTEXITCODE
$fin = Get-Date
[IO.File]::WriteAllText($out, $raw, $utf8)

$res = $null
$line = ($raw -split "`n" | Where-Object { $_.TrimStart().StartsWith('{') -and $_ -match '"session_id"' } | Select-Object -Last 1)
if ($line) { try { $res = $line | ConvertFrom-Json } catch { $res = $null } }
if ($res) { [IO.File]::WriteAllText($md, [string]$res.result, $utf8) } else { [IO.File]::WriteAllText($md, $raw, $utf8) }

$g = (git status --short 2>&1 | Out-String) + "`n--- diff --stat`n" + (git diff --stat 2>&1 | Out-String)
[IO.File]::WriteAllText($git, $g, $utf8)

$estado = @(
    "exit=$code",
    "programador=$Programador",
    "model=$model",
    "effort=$effort",
    "fase=$Fase",
    $envPrueba,
    "inicio=$($inicio.ToString('s'))",
    "fin=$($fin.ToString('s'))",
    "segundos=$([int]($fin - $inicio).TotalSeconds)",
    "session_id=$(if ($res) { $res.session_id })",
    "is_error=$(if ($res) { $res.is_error })",
    "num_turns=$(if ($res) { $res.num_turns })",
    "cost_usd=$(if ($res) { $res.total_cost_usd })"
)
[IO.File]::WriteAllText($done, ($estado -join "`r`n"), $utf8)
try { & (Join-Path $PSScriptRoot 'espera.ps1') -DtDir $DtDir -Accion fin -Name $Name -Exito ($code -eq 0) | Out-Null } catch { }
