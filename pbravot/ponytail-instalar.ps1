# ponytail-instalar.ps1 - instala el hook commit-msg de la Senal 2 en el repo (los worktrees comparten hooks).
param([Parameter(Mandatory = $true)][string]$Repo)
$ErrorActionPreference = 'Stop'
$hooks = (git -C $Repo rev-parse --git-common-dir).Trim()
if (-not [IO.Path]::IsPathRooted($hooks)) { $hooks = Join-Path (Resolve-Path $Repo).Path $hooks }
$hooks = Join-Path $hooks 'hooks'
$dest = Join-Path $hooks 'commit-msg'
if ((Test-Path $dest) -and -not (Select-String -Path $dest -Pattern 'pbravot-ponytail-gate' -Quiet)) { "ponytail_hook=OMITIDO (ya existe un commit-msg propio)"; return }
$src = Join-Path $PSScriptRoot 'commit-msg-ponytail'
[IO.File]::WriteAllText($dest, ([IO.File]::ReadAllText($src) -replace "`r`n", "`n"), (New-Object Text.UTF8Encoding($false)))
"ponytail_hook=instalado ($dest)"
