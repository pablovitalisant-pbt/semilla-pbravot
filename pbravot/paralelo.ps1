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
# estado:   lista los worktrees de slices (rama, commits por integrar, cambios sin commitear), los slices
#           ya integrados que quedaron sin limpiar (INTEGRADO_SIN_LIMPIAR) y los worktrees ajenos (AJENO).
# integrar: merge --no-ff de pbravot/<Name> en la rama actual del repo principal (los dos arboles
#           limpios). Si hay conflicto aborta el merge y lista los archivos (resultado=CONFLICTO).
#           Si el merge sale bien, limpia en el mismo paso (worktree y rama) e informa limpieza=OK o
#           limpieza=PENDIENTE motivo=...; un fallo de limpieza nunca deshace el merge.
# limpiar:  quita el worktree (se niega si tiene cambios sin commitear, salvo -Descartar) y borra la
#           rama si ya esta integrada. Sirve para reintentar una limpieza PENDIENTE o con -Descartar.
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

# Quita el worktree y borra la rama si ya esta integrada. Devuelve Ok/Motivo para que integrar no falle.
function Clear-Slice([string]$Nombre, [switch]$Descartar) {
    $w = Join-Path (Split-Path $Repo -Parent) ((Split-Path $Repo -Leaf) + "--$Nombre")
    $r = "pbravot/$Nombre"
    $quito = $false; $borro = 'no'
    if (Test-Path $w) {
        if ((Invoke-Git $w @('status', '--porcelain') -Permitir) -and -not $Descartar) {
            return [pscustomobject]@{ Ok = $false; Motivo = "el worktree $Nombre tiene cambios sin commitear (usar -Descartar solo si se quieren perder)"; Quito = $false; Rama = 'no' }
        }
        try { Invoke-Git $Repo @('worktree', 'remove', '--force', $w) | Out-Null; $quito = $true }
        catch { return [pscustomobject]@{ Ok = $false; Motivo = $_.Exception.Message; Quito = $false; Rama = 'no' } }
    }
    Invoke-Git $Repo @('worktree', 'prune') -Permitir | Out-Null
    if (Invoke-Git $Repo @('branch', '--merged', 'HEAD', '--list', $r) -Permitir) {
        Invoke-Git $Repo @('branch', '-d', $r) | Out-Null; $borro = 'si'
    } elseif (Invoke-Git $Repo @('branch', '--list', $r) -Permitir) { $borro = 'conservada' }
    [pscustomobject]@{ Ok = $true; Motivo = ''; Quito = $quito; Rama = $borro }
}

function Dias-Worktree([string]$Ruta) {
    $g = Join-Path $Ruta '.git'
    $t = if (Test-Path $g) { (Get-Item $g -Force).CreationTime } else { (Get-Item $Ruta -Force).CreationTime }
    [int]((Get-Date) - $t).TotalDays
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
    $repoFull = [IO.Path]::GetFullPath($Repo)
    $merges = @((Invoke-Git $Repo @('rev-list', '--merges', '--parents', 'HEAD') -Permitir) -split "`r?`n" | Where-Object { $_ })
    $filas = @(); $integrados = @(); $ajenos = @()
    foreach ($b in $bloques) {
        $p = [regex]::Match($b, '(?m)^worktree (.+)$').Groups[1].Value.Trim()
        if (-not $p -or [IO.Path]::GetFullPath($p) -eq $repoFull) { continue }
        $r = [regex]::Match($b, '(?m)^branch refs/heads/(.+)$').Groups[1].Value.Trim()
        $sucio = @((Invoke-Git $p @('status', '--porcelain') -Permitir) -split "`r?`n" | Where-Object { $_ }).Count
        $dias = Dias-Worktree $p
        if (-not $r.StartsWith('pbravot/')) {
            $ram = if ($r) { "rama=$r" } else { 'rama=separado' }
            $ajenos += "estado=AJENO ruta=$p $ram sucio=$sucio dias=$dias"
            continue
        }
        $pend = Invoke-Git $Repo @('rev-list', '--count', "HEAD..$r") -Permitir
        $filas += [pscustomobject]@{ slice = $r.Substring(8); commits_por_integrar = $pend; archivos_sin_commit = $sucio; worktree = $p }
        # Integrado = el tip de la rama es el segundo padre de un merge de integrar (merge --no-ff) en HEAD.
        $tip = Invoke-Git $Repo @('rev-parse', $r) -Permitir
        $dentro = $false
        foreach ($m in $merges) { $h = $m -split ' '; if ($tip -and $h.Count -ge 3 -and $h[2] -eq $tip) { $dentro = $true; break } }
        if ($dentro -and $sucio -eq 0) { $integrados += "estado=INTEGRADO_SIN_LIMPIAR slice=$($r.Substring(8)) worktree=$p dias=$dias" }
    }
    if ($filas) { $filas | Format-Table -AutoSize | Out-String } else { 'sin worktrees de slices' }
    if ($integrados) { $integrados } else { 'sin slices integrados sin limpiar' }
    if ($ajenos) { $ajenos } else { 'sin worktrees ajenos' }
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
    # Limpieza en el mismo paso: si falla (worktree en uso), el merge queda igual y se informa PENDIENTE.
    try {
        $l = Clear-Slice $Name
        if ($l.Ok) { "limpieza=OK quito_worktree=$(if ($l.Quito) { 'si' } else { 'no' }) borro_rama=$(if ($l.Rama -eq 'si') { 'si' } else { 'no' })" }
        else { "limpieza=PENDIENTE motivo=$(($l.Motivo -replace "`r?`n", ' '))" }
    } catch { "limpieza=PENDIENTE motivo=$(($_.Exception.Message -replace "`r?`n", ' '))" }
    exit 0
}

if ($Accion -eq 'limpiar') {
    $l = Clear-Slice $Name -Descartar:$Descartar
    if (-not $l.Ok) { throw $l.Motivo }
    if ($l.Rama -eq 'si') { "worktree quitado; rama $rama borrada (estaba integrada)" }
    elseif ($l.Rama -eq 'conservada') { "worktree quitado; rama $rama conservada (NO esta integrada)" }
    else { 'worktree quitado' }
    exit 0
}