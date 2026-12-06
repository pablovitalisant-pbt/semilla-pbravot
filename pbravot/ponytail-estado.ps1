# ponytail-estado.ps1 - Senal 2 del Metodo pBravoT medida desde git (no a mano).
# Cuenta los slices distintos de los commits feat|fix|perf|refactor desde el ultimo tag ponytail/*.
# Clave del slice: sNN/limNN normalizado (s29sa, s29sg2 y s29qa1 son el slice s29); si no, el scope tal cual (tmp1, wt1);
# si el commit no tiene scope, un slice propio sin_scope:<asunto> (en lista= se muestra compacto como sin_scope).
# Salida: ponytail=OK|PROXIMO|VENCIDO slices=N max=M desde=<tag|sin_tag> lista=s29,s30,...
#   OK: N < M-1 | PROXIMO: N = M-1 (lanzar /ponytail-audit en paralelo ya) | VENCIDO: N >= M (no se commitea codigo nuevo)
# Tras revisar el audit: git tag ponytail/<aaaa-mm-dd>-<slice> <commit auditado>   (lo crea solo el Director)
param([Parameter(Mandatory = $true)][string]$Repo, [int]$Max = 5)
$ErrorActionPreference = 'Stop'
Push-Location (Resolve-Path $Repo).Path
try {
    $tag = (git tag --list 'ponytail/*' --sort=-creatordate 2>$null | Select-Object -First 1)
    $rango = if ($tag) { "$tag..HEAD" } else { 'HEAD' }
    $asuntos = @(git log $rango --no-merges --format=%s 2>$null)
    $slices = New-Object System.Collections.Generic.List[string]
    foreach ($s in $asuntos) {
        $m = [regex]::Match($s, '^(feat|fix|perf|refactor)(\(([^)]*)\))?!?:')
        if (-not $m.Success) { continue }
        $sm = [regex]::Match($m.Groups[3].Value, '^(s\d+|lim\d+)')
        $clave = if ($sm.Success) { $sm.Groups[1].Value } elseif ($m.Groups[3].Value) { $m.Groups[3].Value } else { 'sin_scope:' + $s }
        if (-not $slices.Contains($clave)) { $slices.Add($clave) }
    }
    $n = $slices.Count
    $estado = if ($n -ge $Max) { 'VENCIDO' } elseif ($n -eq $Max - 1) { 'PROXIMO' } else { 'OK' }
    $desde = if ($tag) { $tag } else { 'sin_tag' }
    $lista = $slices | ForEach-Object { if ($_ -like 'sin_scope:*') { 'sin_scope' } else { $_ } } | Select-Object -Unique
    "ponytail=$estado slices=$n max=$Max desde=$desde lista=$($lista -join ',')"
} finally { Pop-Location }
