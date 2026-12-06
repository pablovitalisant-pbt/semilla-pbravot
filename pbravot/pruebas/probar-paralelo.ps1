# probar-paralelo.ps1 - Pruebas de pbravot/paralelo.ps1 (wt1: limpieza en integrar, worktrees ajenos, estado).
# Repos git temporales en $env:TEMP (se borran en finally, worktrees incluidos). NUNCA toca repos reales.
# Sin red ni npm: siempre -SinDependencias. Codigo 0 si todos los casos pasan.
$ErrorActionPreference = 'Stop'
$par = Join-Path (Split-Path $PSScriptRoot -Parent) 'paralelo.ps1'
$script:fallas = 0
$script:locks = @()
$tmp = Join-Path $env:TEMP ('pp-' + [guid]::NewGuid().ToString('N'))
function Caso {
    param([string]$N, [string]$Nombre, [scriptblock]$Cuerpo)
    try {
        if (& $Cuerpo) { "ok: caso ${N} $Nombre" } else { "FALLA: caso ${N} $Nombre"; $script:fallas++ }
    } catch { "FALLA: caso ${N} $Nombre ($($_.Exception.Message))"; $script:fallas++ }
}
function G {
    param([string]$Dir, [string[]]$Argumentos)
    $prev = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    try { $o = (& git.exe -C $Dir @Argumentos 2>&1 | Out-String).Trim(); $c = $LASTEXITCODE }
    finally { $ErrorActionPreference = $prev }
    if ($c -ne 0) { throw "git $($Argumentos -join ' '): $o" }
    $o
}
function Nuevo-Repo {
    param([string]$Nombre)
    $r = Join-Path $tmp $Nombre
    New-Item -ItemType Directory -Force -Path $r | Out-Null
    G $r @('init', '-q') | Out-Null
    G $r @('config', 'user.email', 'prueba@local') | Out-Null; G $r @('config', 'user.name', 'Prueba') | Out-Null
    Set-Content (Join-Path $r 'base.txt') 'base' -Encoding ascii
    G $r @('add', '.') | Out-Null; G $r @('commit', '-q', '-m', 'inicial') | Out-Null
    $r
}
function Par {
    param([string]$Repo, [string[]]$Argumentos)
    $dt = Join-Path (Split-Path $Repo -Parent) '_dt'
    $salida = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $par -Repo $Repo -DtDir $dt @Argumentos 2>&1 | Out-String
    [pscustomobject]@{ Salida = $salida; Codigo = $LASTEXITCODE }
}
function Slice {
    param([string]$Repo, [string]$Nombre)
    $c = Par $Repo @('-Accion', 'crear', '-Name', $Nombre, '-SinDependencias')
    if ($c.Codigo -ne 0 -or $c.Salida -notmatch 'resultado=OK') { throw "crear $Nombre fallo: $($c.Salida)" }
    $wt = Join-Path (Split-Path $Repo -Parent) ((Split-Path $Repo -Leaf) + "--$Nombre")
    Set-Content (Join-Path $wt 'cambio.txt') "cambio $Nombre" -Encoding ascii
    G $wt @('add', '.') | Out-Null; G $wt @('commit', '-q', '-m', "feat($Nombre): cambio $Nombre") | Out-Null
    $wt
}
try {
    New-Item -ItemType Directory -Force -Path $tmp | Out-Null
    Caso 1 'integrar: merge OK borra worktree y rama, limpieza=OK' {
        $r = Nuevo-Repo 'c1'; $wt = Slice $r 's1'
        $x = Par $r @('-Accion', 'integrar', '-Name', 's1')
        ($x.Salida -match 'resultado=OK') -and ($x.Salida -match 'limpieza=OK') -and (-not (Test-Path $wt)) -and (-not (G $r @('branch', '--list', 'pbravot/s1')))
    }
    Caso 2 'integrar con conflicto: worktree y rama intactos, sin linea limpieza' {
        $r = Nuevo-Repo 'c2'; $wt = Slice $r 's1'
        Set-Content (Join-Path $r 'base.txt') 'main' -Encoding ascii
        G $r @('add', '.') | Out-Null; G $r @('commit', '-q', '-m', 'cambio main') | Out-Null
        Set-Content (Join-Path $wt 'base.txt') 'rama' -Encoding ascii
        G $wt @('add', '.') | Out-Null; G $wt @('commit', '-q', '-m', 'cambio rama') | Out-Null
        $x = Par $r @('-Accion', 'integrar', '-Name', 's1')
        ($x.Salida -match 'resultado=CONFLICTO') -and ($x.Salida -notmatch 'limpieza=') -and (Test-Path $wt) -and (G $r @('branch', '--list', 'pbravot/s1'))
    }
    Caso 3 'archivo bloqueado: merge OK y limpieza=PENDIENTE; rama conservada' {
        $r = Nuevo-Repo 'c3'; $wt = Slice $r 's1'
        # Abierto sin FileShare.Delete: git status lo lee (arbol limpio) pero worktree remove no puede borrarlo.
        $script:locks += [IO.File]::Open((Join-Path $wt 'cambio.txt'), [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
        $x = Par $r @('-Accion', 'integrar', '-Name', 's1')
        ($x.Salida -match 'resultado=OK') -and ($x.Salida -match 'limpieza=PENDIENTE motivo=') -and (G $r @('branch', '--list', 'pbravot/s1'))
    }
    Caso 4 'estado: worktree ajeno en HEAD separado' {
        $r = Nuevo-Repo 'c4'
        $ajeno = Join-Path $tmp 'c4-ajeno'
        G $r @('worktree', 'add', '--detach', $ajeno, 'HEAD') | Out-Null
        $x = Par $r @('-Accion', 'estado')
        ($x.Salida -match 'estado=AJENO') -and ($x.Salida -match 'rama=separado') -and ($x.Salida -match [regex]::Escape(($ajeno -replace '\\', '/'))) -and ($x.Salida -match 'dias=\d+')
    }
    Caso 5 'limpiar sobre slice ya limpiado no falla' {
        $r = Nuevo-Repo 'c5'; $wt = Slice $r 's1'
        Par $r @('-Accion', 'integrar', '-Name', 's1') | Out-Null
        $x = Par $r @('-Accion', 'limpiar', '-Name', 's1')
        ($x.Codigo -eq 0) -and ($x.Salida -match 'worktree quitado')
    }
    Caso '6a' 'estado: slice integrado a mano y sin limpiar se marca' {
        $r = Nuevo-Repo 'c6a'; $wt = Slice $r 's1'
        G $r @('merge', '--no-ff', '-q', '-m', 'merge manual', 'pbravot/s1') | Out-Null
        $x = Par $r @('-Accion', 'estado')
        ($x.Salida -match 'estado=INTEGRADO_SIN_LIMPIAR') -and ($x.Salida -match 'slice=s1') -and ($x.Salida -match 'dias=\d+')
    }
    Caso '6b' 'estado: slice recien creado (0 commits) NO se marca integrado' {
        $r = Nuevo-Repo 'c6b'
        Par $r @('-Accion', 'crear', '-Name', 's1', '-SinDependencias') | Out-Null
        $x = Par $r @('-Accion', 'estado')
        ($x.Salida -notmatch 'INTEGRADO_SIN_LIMPIAR') -and ($x.Salida -match 's1')
    }
} finally {
    foreach ($l in $script:locks) { if ($l) { try { $l.Dispose() } catch { } } }
    # Quita los worktrees de cada repo de la prueba (el principal no) y luego todo el temp.
    $repos = @(Get-ChildItem $tmp -Directory -ErrorAction SilentlyContinue | Where-Object { Test-Path (Join-Path $_.FullName '.git') -PathType Container })
    foreach ($repo in $repos) {
        foreach ($l in @(& git.exe -C $repo.FullName worktree list --porcelain 2>$null)) {
            if ($l -like 'worktree *') {
                $w = $l.Substring(9).Trim()
                if ([IO.Path]::GetFullPath($w) -ne [IO.Path]::GetFullPath($repo.FullName)) { & git.exe -C $repo.FullName worktree remove --force $w 2>$null | Out-Null }
            }
        }
        & git.exe -C $repo.FullName worktree prune 2>$null | Out-Null
    }
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
if ($script:fallas -eq 0) { 'RESULTADO: paralelo OK 7/7'; exit 0 }
"RESULTADO: paralelo FALLA $($script:fallas)/7"
exit 1
