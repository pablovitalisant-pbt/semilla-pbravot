# paralelo.ps1 - Slices en paralelo del Metodo pBravoT (un git worktree por slice).
# Cada slice de una oleada trabaja en su propia copia del repo (worktree) y su propia rama, asi varios
# Programadores avanzan a la vez sin pisarse. El Director verifica y commitea cada slice en su rama y
# despues los integra en orden a la rama principal (ver PBRAVOT-PARALELO.md).
#
# Uso:
#   paralelo.ps1 -Repo <repo> -Accion crear    -Name s<N> [-SinDependencias] [-Detach]
#   paralelo.ps1 -Repo <repo> -Accion estado
#   paralelo.ps1 -Repo <repo> -Accion integrar -Name s<N>
#   paralelo.ps1 -Repo <repo> -Accion limpiar  -Name s<N> [-Descartar]
#
# crear:    worktree en <carpeta padre del repo>\<repo>--<Name>, rama pbravot/<Name> desde el HEAD del
#           repo principal. Copia los .env* no versionados e instala dependencias (npm ci / pnpm / yarn)
#           salvo -SinDependencias. El worktree es hermano del repo, asi deep.ps1, verificar.ps1 y
#           qa-*.ps1 usan el mismo _dt sin cambiar nada: -Repo <repo>--<Name>.
#           Senal de fin: <DtDir>\logs\wt-<Name>.done
# estado:   lista los worktrees de slices: rama, commits por integrar, cambios sin commitear.
# integrar: merge --no-ff de pbravot/<Name> en la rama actual del repo principal (los dos arboles
#           limpios). Si hay conflicto aborta el merge y lista los archivos (resultado=CONFLICTO).
# limpiar:  quita el worktree (se niega si tiene cambios sin commitear, salvo -Descartar) y borra la
#           rama si ya esta integrada.
param(
    [Parameter(Mandatory = $true)][string]$Repo,
    [Parameter(Mandatory = $true)][ValidateSet('crear', 'estado', 'integrar', 'limpiar')][string]$Accion,
    [string]$Name = '',
    [switch]$SinDependencias,
    [switch]$Descartar,
    [string]$DtDir = '',
    [switch]$Detach
)
$ErrorActionPreference = 'Stop'
$Repo = (Resolve-Path $Repo).Path
if ($DtDir -eq '') { $DtDir = Join-Path (Split-Path $Repo -Parent) '_dt' }
$logDir = Join-Path $DtDir 'logs'
New-Item -ItemType Directory -Force -Path $logDir | Out-Null
$utf8 = New-Object Text.UTF8Encoding $false
if ($Accion -ne 'estado' -and $Name -notmatch '^[A-Za-z0-9._-]+$') { throw 'Falta -Name (letras, numeros, punto, guion o guion bajo)' }
$wt = Join-Path (Split-Path $Repo -Parent) ((Split-Path $Repo -Leaf) + "--$Name")
$rama = "pbravot/$Name"

# git sin que stderr corte el script (PowerShell 5.1 + ErrorActionPreference Stop)
function Invoke-Git([string]$Dir, [string[]]$GitArgs, [switch]$Permitir) {
    $prev = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    try { $o = (& git -C $Dir @GitArgs 2>&1 | Out-String).Trim(); $c = $LASTEXITCODE }
    finally { $ErrorActionPreference = $prev }
    if ($c -ne 0 -and -not $Permitir) { throw "git $($GitArgs -join ' '): $o" }
    $o
}

. (Join-Path $PSScriptRoot 'pbravot-comun.ps1')

if ($Accion -eq 'crear') {
    $done = Join-Path $logDir "wt-$Name.done"
    Remove-Item $done -ErrorAction SilentlyContinue
    if ($Detach) {
        $a = "-Repo `"$Repo`" -Accion crear -Name $Name -DtDir `"$DtDir`""
        if ($SinDependencias) { $a += ' -SinDependencias' }
        Start-PBravoTDetach -Script $PSCommandPath -Argumentos $a
        "lanzado: worktree $Name. Senal de fin: $done"
        exit 0
    }
    $ini = Get-Date
    try {
        if (Test-Path $wt) { throw "ya existe $wt (paralelo.ps1 -Accion limpiar -Name $Name)" }
        Invoke-Git $Repo @('worktree', 'add', '-b', $rama, $wt, 'HEAD') | Out-Null
        $copiados = @()
        Get-ChildItem $Repo -Force -File -Filter '.env*' | ForEach-Object {
            if (-not (Invoke-Git $Repo @('ls-files', '--', $_.Name))) { Copy-Item $_.FullName (Join-Path $wt $_.Name) -Force; $copiados += $_.Name }
        }
        $deps = 'omitidas'
        if (-not $SinDependencias -and (Test-Path (Join-Path $wt 'package.json'))) {
            if (Test-Path (Join-Path $wt 'pnpm-lock.yaml')) { $cmd = 'pnpm install --frozen-lockfile' }
            elseif (Test-Path (Join-Path $wt 'yarn.lock')) { $cmd = 'yarn install --frozen-lockfile' }
            elseif (Test-Path (Join-Path $wt 'package-lock.json')) { $cmd = 'npm ci' }
            else { $cmd = 'npm install' }
            Push-Location $wt
            try { $out = (cmd /c "$cmd 2>&1" | Out-String); $c = $LASTEXITCODE } finally { Pop-Location }
            if ($c -ne 0) { throw "$cmd fallo: $($out.Substring([Math]::Max(0, $out.Length - 800)))" }
            $deps = $cmd
        }
        $estado = @('resultado=OK', "worktree=$wt", "rama=$rama", "base=$(Invoke-Git $Repo @('rev-parse', '--short', 'HEAD'))",
            "env_copiados=$($copiados -join ',')", "dependencias=$deps", "segundos=$([int]((Get-Date) - $ini).TotalSeconds)")
    } catch { $estado = @('resultado=ERROR', "error=$($_.Exception.Message)") }
    [IO.File]::WriteAllText($done, ($estado -join "`r`n"), $utf8)
    $estado -join "`n"
    exit 0
}

if ($Accion -eq 'estado') {
    $bloques = (Invoke-Git $Repo @('worktree', 'list', '--porcelain')) -split "(`r?`n){2}"
    $filas = foreach ($b in $bloques) {
        $p = [regex]::Match($b, '(?m)^worktree (.+)$').Groups[1].Value.Trim()
        $r = [regex]::Match($b, '(?m)^branch refs/heads/(.+)$').Groups[1].Value.Trim()
        if (-not $r.StartsWith('pbravot/')) { continue }
        $pend = Invoke-Git $Repo @('rev-list', '--count', "HEAD..$r") -Permitir
        $sucio = @((Invoke-Git $p @('status', '--porcelain') -Permitir) -split "`r?`n" | Where-Object { $_ }).Count
        [pscustomobject]@{ slice = $r.Substring(8); commits_por_integrar = $pend; archivos_sin_commit = $sucio; worktree = $p }
    }
    if (-not $filas) { 'sin worktrees de slices' } else { $filas | Format-Table -AutoSize | Out-String }
    exit 0
}

if ($Accion -eq 'integrar') {
    if (Invoke-Git $Repo @('status', '--porcelain')) { throw 'el repo principal tiene cambios sin commitear: resolverlos antes de integrar' }
    if ((Test-Path $wt) -and (Invoke-Git $wt @('status', '--porcelain') -Permitir)) { throw "el worktree $Name tiene cambios sin commitear: el Director commitea el slice en su rama antes de integrar" }
    # Senal 2 (PBRAVOT-PUNTOS-REVISION.md): no se integra una rama que deja la cuenta de slices sin audit en VENCIDO.
    if (Test-Path $wt) { $pt = & (Join-Path $PSScriptRoot 'ponytail-estado.ps1') -Repo $wt; if ($pt -like 'ponytail=VENCIDO*') { "resultado=PONYTAIL_VENCIDO"; $pt; 'Correr /ponytail-audit, revisarlo y crear el tag ponytail/<fecha>-<slice> antes de integrar.'; exit 1 } }
    $antes = Invoke-Git $Repo @('rev-parse', '--short', 'HEAD')
    $o = Invoke-Git $Repo @('merge', '--no-ff', '-m', "merge: slice $Name (oleada en paralelo)", $rama) -Permitir
    if ($LASTEXITCODE -ne 0) {
        $conf = @((Invoke-Git $Repo @('diff', '--name-only', '--diff-filter=U') -Permitir) -split "`r?`n" | Where-Object { $_ })
        Invoke-Git $Repo @('merge', '--abort') -Permitir | Out-Null
        "resultado=CONFLICTO`narchivos=$($conf -join ',')`ndetalle=$($o -replace "`r?`n", ' | ')"
        exit 1
    }
    "resultado=OK`nantes=$antes`nahora=$(Invoke-Git $Repo @('rev-parse', '--short', 'HEAD'))"
    exit 0
}

if ($Accion -eq 'limpiar') {
    if (Test-Path $wt) {
        if ((Invoke-Git $wt @('status', '--porcelain') -Permitir) -and -not $Descartar) { throw "el worktree $Name tiene cambios sin commitear (usar -Descartar solo si se quieren perder)" }
        Invoke-Git $Repo @('worktree', 'remove', '--force', $wt) | Out-Null
    }
    Invoke-Git $Repo @('worktree', 'prune') | Out-Null
    $integrada = Invoke-Git $Repo @('branch', '--merged', 'HEAD', '--list', $rama)
    if ($integrada) { Invoke-Git $Repo @('branch', '-d', $rama) | Out-Null; "worktree quitado; rama $rama borrada (estaba integrada)" }
    elseif (Invoke-Git $Repo @('branch', '--list', $rama)) { "worktree quitado; rama $rama conservada (NO esta integrada)" }
    else { 'worktree quitado' }
    exit 0
}