# codex.ps1 - Modo PowerShell del Metodo pBravoT con Codex como Programador (horario caro de DeepSeek).
# Aditivo: no toca deep.ps1. Misma interfaz y mismos archivos de salida que deep.ps1.
# Uso: codex.ps1 -Repo <ruta> -Name <nombre> [-Fase A|BCD|DEBUG] [-Detach]
# Fase A: sandbox read-only. BCD/DEBUG: workspace-write con red (tests de Playground la necesitan).
# Codex no puede vetar "git commit" por comando: el script compara HEAD antes/despues y lo deja en .done.
param(
    [Parameter(Mandatory = $true)][string]$Repo,
    [Parameter(Mandatory = $true)][string]$Name,
    [ValidateSet('A', 'BCD', 'DEBUG')][string]$Fase = 'BCD',
    [string]$DtDir = '',
    [switch]$Detach
)
$ErrorActionPreference = 'Stop'
$Repo = (Resolve-Path $Repo).Path
if ($DtDir -eq '') { $DtDir = Join-Path (Split-Path $Repo -Parent) '_dt' }
$promptDir = Join-Path $DtDir 'prompts'; $logDir = Join-Path $DtDir 'logs'
New-Item -ItemType Directory -Force -Path $promptDir, $logDir | Out-Null
$promptFile = Join-Path $promptDir "$Name.md"
if (-not (Test-Path $promptFile)) { throw "No existe el prompt: $promptFile" }
$out = Join-Path $logDir "$Name.json"; $md = Join-Path $logDir "$Name.md"; $err = Join-Path $logDir "$Name.err.txt"
$git = Join-Path $logDir "$Name.git.txt"; $done = Join-Path $logDir "$Name.done"
Remove-Item $out, $md, $err, $git, $done -ErrorAction SilentlyContinue

. (Join-Path $PSScriptRoot 'pbravot-comun.ps1')

if ($Detach) {
    $a = "-Repo `"$Repo`" -Name `"$Name`" -Fase $Fase -DtDir `"$DtDir`""
    Start-PBravoTDetach -Script $PSCommandPath -Argumentos $a
    "lanzado (codex): $Name (Fase $Fase). Senal de fin: $done"
    exit 0
}

$utf8 = New-Object Text.UTF8Encoding $false
$prompt = [IO.File]::ReadAllText($promptFile, [Text.Encoding]::UTF8)
$base = Join-Path $promptDir '_base.md'
if ((Test-Path $base) -and ($Name -ne '_base')) { $prompt = [IO.File]::ReadAllText($base, [Text.Encoding]::UTF8) + "`n`n" + $prompt }
$disenoPrompt = Join-Path $PSScriptRoot 'diseno-prompt.md'
if (Test-Path $disenoPrompt) { $prompt = [IO.File]::ReadAllText($disenoPrompt, [Text.Encoding]::UTF8) + "`n`n" + $prompt }
$prompt = "Lee primero AGENTS.md/CLAUDE.md del repo y ~/.claude/CLAUDE.md si existe. NUNCA hagas git commit, push, reset, checkout, stash ni rebase. No dejes procesos vivos.`n`n" + $prompt
$ErrorActionPreference = 'Continue'
$OutputEncoding = $utf8; [Console]::OutputEncoding = $utf8
Set-Location $Repo
$envPrueba = 'env_prueba=no_aplica'
if ($Fase -ne 'A') {
    . (Join-Path $PSScriptRoot 'qa-env-prueba.ps1')
    try { $envPrueba = Set-PBravoTEnvPrueba -Repo $Repo }
    catch {
        [IO.File]::WriteAllText($done, (@('exit=1', 'programador=codex', "fase=$Fase", "error=env_prueba $($_.Exception.Message)") -join "`r`n"), $utf8)
        exit 1
    }
}
$head0 = (git rev-parse HEAD 2>&1 | Out-String).Trim()
$cx = @('exec', '--skip-git-repo-check', '--json', '--color', 'never', '-C', $Repo, '-o', $md)
if ($Fase -eq 'A') { $cx += @('-s', 'read-only') }
else { $cx += @('-s', 'workspace-write', '-c', 'sandbox_workspace_write.network_access=true', '--add-dir', $DtDir) }
$cx += '-'
$g = (& (Join-Path $PSScriptRoot 'espera.ps1') -DtDir $DtDir -Accion exigir 2>&1 | Out-String); if ($LASTEXITCODE -ne 0) { $g.Trim(); [IO.File]::WriteAllText($done, ((@('exit=1', "fase=$Fase", 'error=esperas_descuidadas') + ($g.Trim() -split "`r?`n")) -join "`r`n"), $utf8); exit 1 }
try { & (Join-Path $PSScriptRoot 'espera.ps1') -DtDir $DtDir -Accion inicio -Name $Name -Tipo "codex-$Fase" } catch { "espera=ERROR $($_.Exception.Message)" }
$inicio = Get-Date
$raw = ($prompt | & codex @cx 2> $err | Out-String)
$code = $LASTEXITCODE
$fin = Get-Date
[IO.File]::WriteAllText($out, $raw, $utf8)
if (-not (Test-Path $md)) { [IO.File]::WriteAllText($md, $raw, $utf8) }
$head1 = (git rev-parse HEAD 2>&1 | Out-String).Trim()
$g = (git status --short 2>&1 | Out-String) + "`n--- diff --stat`n" + (git diff --stat 2>&1 | Out-String)
[IO.File]::WriteAllText($git, $g, $utf8)
$estado = @("exit=$code", 'programador=codex', 'model=codex-default', "fase=$Fase", $envPrueba,
    "inicio=$($inicio.ToString('s'))", "fin=$($fin.ToString('s'))", "segundos=$([int]($fin - $inicio).TotalSeconds)",
    "head_antes=$head0", "head_despues=$head1", "commit_indebido=$(if ($head0 -ne $head1) { 'SI' } else { 'no' })")
[IO.File]::WriteAllText($done, ($estado -join "`r`n"), $utf8)
try { & (Join-Path $PSScriptRoot 'espera.ps1') -DtDir $DtDir -Accion fin -Name $Name -Exito ($code -eq 0) | Out-Null } catch { }