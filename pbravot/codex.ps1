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
. (Join-Path $PSScriptRoot 'pbravot-comun.ps1')

$r = Initialize-PBravoTRutas -Repo $Repo -Name $Name -DtDir $DtDir
$Repo = $r.Repo; $DtDir = $r.DtDir; $promptDir = $r.PromptDir; $logDir = $r.LogDir; $promptFile = $r.PromptFile
$out = $r.Out; $md = $r.Md; $err = $r.Err; $git = $r.Git; $done = $r.Done

if ($Detach) {
    $a = "-Repo `"$Repo`" -Name `"$Name`" -Fase $Fase -DtDir `"$DtDir`""
    Start-PBravoTDetach -Script $PSCommandPath -Argumentos $a
    "lanzado (codex): $Name (Fase $Fase). Senal de fin: $done"
    exit 0
}

$utf8 = New-Object Text.UTF8Encoding $false
# Prefijo propio de codex: aviso de AGENTS y, si existe, el recordatorio de diseno.
$prefijo = "Lee primero AGENTS.md/CLAUDE.md del repo y ~/.claude/CLAUDE.md si existe. NUNCA hagas git commit, push, reset, checkout, stash ni rebase. No dejes procesos vivos."
$disenoPrompt = Join-Path $PSScriptRoot 'diseno-prompt.md'
if (Test-Path $disenoPrompt) { $prefijo += "`n`n" + [IO.File]::ReadAllText($disenoPrompt, [Text.Encoding]::UTF8) }
$prompt = Get-PBravoTPrompt -PromptFile $promptFile -Name $Name -PromptDir $promptDir -Prefijo $prefijo
$ErrorActionPreference = 'Continue'
$OutputEncoding = $utf8; [Console]::OutputEncoding = $utf8
Set-Location $Repo
try { $envPrueba = Initialize-PBravoTEntornoPrueba -Repo $Repo -Fase $Fase }
catch {
    Write-PBravoTDone -Ruta $done -Lineas @('exit=1', 'programador=codex', "fase=$Fase", "error=env_prueba $($_.Exception.Message)")
    exit 1
}
$head0 = (git rev-parse HEAD 2>&1 | Out-String).Trim()
$cx = @('exec', '--skip-git-repo-check', '--json', '--color', 'never', '-C', $Repo, '-o', $md)
if ($Fase -eq 'A') { $cx += @('-s', 'read-only') }
else { $cx += @('-s', 'workspace-write', '-c', 'sandbox_workspace_write.network_access=true', '--add-dir', $DtDir) }
$cx += '-'
$b = Get-PBravoTEsperasDescuidadas -DtDir $DtDir
if ($b) {
    $b
    Write-PBravoTDone -Ruta $done -Lineas ((@('exit=1', "fase=$Fase", 'error=esperas_descuidadas') + ($b -split "`r?`n")))
    exit 1
}
Enter-PBravoTEspera -DtDir $DtDir -Name $Name -Tipo "codex-$Fase"
$inicio = Get-Date
$raw = ($prompt | & codex @cx 2> $err | Out-String)
$code = $LASTEXITCODE
$fin = Get-Date
[IO.File]::WriteAllText($out, $raw, $utf8)
if (-not (Test-Path $md)) { [IO.File]::WriteAllText($md, $raw, $utf8) }
$head1 = (git rev-parse HEAD 2>&1 | Out-String).Trim()
Write-PBravoTGitEstado -Ruta $git
$estado = @("exit=$code", 'programador=codex', 'model=codex-default', "fase=$Fase", $envPrueba,
    "inicio=$($inicio.ToString('s'))", "fin=$($fin.ToString('s'))", "segundos=$([int]($fin - $inicio).TotalSeconds)",
    "head_antes=$head0", "head_despues=$head1", "commit_indebido=$(if ($head0 -ne $head1) { 'SI' } else { 'no' })")
Write-PBravoTDone -Ruta $done -Lineas $estado
Exit-PBravoTEspera -DtDir $DtDir -Name $Name -Exito:($code -eq 0)
