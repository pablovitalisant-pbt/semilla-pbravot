# probar-ponytail-estado.ps1 - Pruebas de pbravot/ponytail-estado.ps1 (lim6: clave = sNN/limNN; si no, el
# scope tal cual; si no hay scope, un slice sin_scope). Repo git temporal en $env:TEMP (se borra en finally).
# Codigo 0 si todos los casos pasan.
$ErrorActionPreference = 'Stop'
$dir = Split-Path $PSScriptRoot -Parent
$est = Join-Path $dir 'ponytail-estado.ps1'
$script:fallas = 0
$tmp = Join-Path $env:TEMP ('pp-' + [guid]::NewGuid().ToString('N'))

function Caso {
    param([int]$N, [string]$Nombre, [scriptblock]$Cuerpo)
    try {
        if (& $Cuerpo) { "ok: caso ${N} $Nombre" }
        else { "FALLA: caso ${N} $Nombre"; $script:fallas++ }
    } catch {
        "FALLA: caso ${N} $Nombre ($($_.Exception.Message))"; $script:fallas++
    }
}

function Nuevo-Repo {
    param([string]$Nombre)
    $r = Join-Path $tmp $Nombre
    New-Item -ItemType Directory -Force -Path $r | Out-Null
    Push-Location $r
    git init -q 2>$null | Out-Null
    git config user.email 'prueba@pbravot.local'
    git config user.name 'prueba'
    git config commit.gpgsign false
    Pop-Location
    $r
}

function Commit {
    param([string]$Repo, [string]$Asunto)
    Push-Location $Repo
    git commit -q --allow-empty -m $Asunto 2>$null | Out-Null
    Pop-Location
}

function Tag {
    param([string]$Repo, [string]$Nombre)
    Push-Location $Repo
    git tag $Nombre 2>$null | Out-Null
    Pop-Location
}

function Estado { param([string]$Repo) & $est -Repo $Repo }

try {
    New-Item -ItemType Directory -Force -Path $tmp | Out-Null

    Caso 1 'feat(s29sa) + fix(s29) = un slice s29' {
        $r = Nuevo-Repo 'a'
        Commit $r 'feat(s29sa): uno'
        Commit $r 'fix(s29): dos'
        $e = Estado $r
        ($e -match 'slices=1 ') -and ($e -match 'lista=s29$')
    }

    Caso 2 'feat(tmp1) + fix(tmp1) = un slice tmp1 y aparece en lista' {
        $r = Nuevo-Repo 'b'
        Commit $r 'feat(tmp1): uno'
        Commit $r 'fix(tmp1): dos'
        $e = Estado $r
        ($e -match 'slices=1 ') -and ($e -match 'lista=tmp1$')
    }

    Caso 3 'commit sin scope = un slice sin_scope visible' {
        $r = Nuevo-Repo 'c'
        Commit $r 'fix: algo'
        $e = Estado $r
        ($e -match 'slices=1 ') -and ($e -match 'lista=sin_scope$')
    }

    Caso 4 'docs(...) y test(...) no cuentan' {
        $r = Nuevo-Repo 'd'
        Commit $r 'docs(x): uno'
        Commit $r 'test(x): dos'
        $e = Estado $r
        ($e -match 'slices=0 ') -and ($e -match 'lista=$')
    }

    Caso 5 'tag ponytail/* reinicia la cuenta' {
        $r = Nuevo-Repo 'e'
        Commit $r 'feat(s1): uno'
        Tag $r 'ponytail/2026-01-01-x'
        Commit $r 'feat(s2): dos'
        $e = Estado $r
        ($e -match 'slices=1 ') -and ($e -match 'lista=s2$') -and ($e -match 'desde=ponytail/2026-01-01-x')
    }

    Caso 6 '4 slices = PROXIMO, 5 = VENCIDO' {
        $r = Nuevo-Repo 'f'
        1..4 | ForEach-Object { Commit $r "feat(s$_): x" }
        $e4 = Estado $r
        Commit $r 'feat(s5): x'
        $e5 = Estado $r
        ($e4 -match 'ponytail=PROXIMO slices=4 ') -and ($e5 -match 'ponytail=VENCIDO slices=5 ')
    }
} finally {
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}

if ($script:fallas -eq 0) { 'RESULTADO: ponytail-estado OK 6/6'; exit 0 }
"RESULTADO: ponytail-estado FALLA $($script:fallas)/6"
exit 1
