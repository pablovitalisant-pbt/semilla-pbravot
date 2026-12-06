# verificar.ps1 - Verificacion independiente del Director Tecnico (Metodo pBravoT).
# Corre los scripts de calidad del proyecto sin pasar por el Programador.
#
# Uso:
#   verificar.ps1 -Repo <ruta-repo> -Name <nombre> [-Scripts typecheck,lint,test,build] [-DtDir <ruta>] [-Detach]
#
# Salida: <DtDir>\logs\verif-<Name>.txt  (una linea "script=exit" por script + extracto de errores)
#         termina con la linea FIN (senal de fin)
# Si el proyecto no tiene script "typecheck" pero si tsconfig.json, corre "npx tsc --noEmit".
# Con DESIGN.md en el repo agrega la linea diseno=OK|FALLA (colores en duro en lo que cambia el slice, PBRAVOT-DISENO.md).
param(
    [Parameter(Mandatory = $true)][string]$Repo,
    [Parameter(Mandatory = $true)][string]$Name,
    [string[]]$Scripts = @('typecheck', 'lint', 'test', 'build'),
    [string]$DtDir = '',
    [switch]$Detach
)
$ErrorActionPreference = 'Continue'
$Repo = (Resolve-Path $Repo).Path
if ($DtDir -eq '') { $DtDir = Join-Path (Split-Path $Repo -Parent) '_dt' }
$logDir = Join-Path $DtDir 'logs'
New-Item -ItemType Directory -Force -Path $logDir | Out-Null
$log = Join-Path $logDir "verif-$Name.txt"
Remove-Item $log -ErrorAction SilentlyContinue

. (Join-Path $PSScriptRoot 'pbravot-comun.ps1')

if ($Detach) {
    $a = "-Repo `"$Repo`" -Name `"$Name`" -Scripts $($Scripts -join ',') -DtDir `"$DtDir`""
    Start-PBravoTDetach -Script $PSCommandPath -Argumentos $a
    "lanzado: verif-$Name. Senal de fin: linea FIN en $log"
    exit 0
}

$Scripts = @($Scripts | ForEach-Object { $_ -split ',' } | Where-Object { $_ -ne '' })
Set-Location $Repo
$env:CI = 'true'
# Test y build NUNCA contra la base de produccion: aplica el entorno de prueba del repo.
. (Join-Path $PSScriptRoot 'qa-env-prueba.ps1')
try { $envResumen = Set-PBravoTEnvPrueba -Repo $Repo }
catch { $envResumen = "env_prueba=ERROR $($_.Exception.Message)" }
$envResumen | Add-Content $log
if ($envResumen -like 'env_prueba=ERROR*') { 'FIN' | Add-Content $log; exit 1 }
$g = (& (Join-Path $PSScriptRoot 'espera.ps1') -DtDir $DtDir -Accion exigir 2>&1 | Out-String); if ($LASTEXITCODE -ne 0) { $g.Trim() | Add-Content $log; 'FIN' | Add-Content $log; exit 1 }
try { & (Join-Path $PSScriptRoot 'espera.ps1') -DtDir $DtDir -Accion inicio -Name "verif-$Name" -Tipo verificar | Add-Content $log } catch { }
$pkg = Get-Content (Join-Path $Repo 'package.json') -Raw | ConvertFrom-Json
$disponibles = @()
if ($pkg.scripts) { $disponibles = $pkg.scripts.PSObject.Properties.Name }
$patron = 'Tests? |passed|failed|FAIL|error TS|Error:|warning|Compiled|exit code'
# Aislamiento de temporales (tmp1): los scripts corren con TEMP/TMP propios y se mide que dejan.
$verifTmp = Join-Path (Join-Path $DtDir 'tmp') "verif-$Name"
$tempPrevio = $env:TEMP; $tmpPrevio = $env:TMP
$tmpAislado = $true
try {
    if (Test-Path $verifTmp) { Remove-Item $verifTmp -Recurse -Force -ErrorAction Stop }
    New-Item -ItemType Directory -Force -Path $verifTmp -ErrorAction Stop | Out-Null
} catch { $tmpAislado = $false }
if ($tmpAislado) { $env:TEMP = $verifTmp; $env:TMP = $verifTmp }

try {
foreach ($s in $Scripts) {
    if ($disponibles -contains $s) {
        $o = (npm run $s 2>&1 | Out-String); $c = $LASTEXITCODE
    } elseif ($s -eq 'typecheck' -and (Test-Path (Join-Path $Repo 'tsconfig.json'))) {
        $o = (npx tsc --noEmit 2>&1 | Out-String); $c = $LASTEXITCODE; $s = 'tsc --noEmit'
    } else {
        "$s=NO_EXISTE" | Add-Content $log
        continue
    }
    "$s=$c" | Add-Content $log
    ($o -split "`n" | Select-String -Pattern $patron | Select-Object -First 20) | ForEach-Object { '    ' + $_.Line.Trim() } | Add-Content $log
}
} finally { $env:TEMP = $tempPrevio; $env:TMP = $tmpPrevio }
if (-not $tmpAislado) {
    "temporales=ERROR no_se_pudo_crear $verifTmp" | Add-Content $log
} else {
    # node-compile-cache: cache de compilacion de Node que activa npm; se reutiliza entre corridas, no es fuga.
    $restos = @(Get-ChildItem $verifTmp -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne 'node-compile-cache' })
    if ($restos.Count -eq 0) { 'temporales=OK' | Add-Content $log }
    else {
        $ejemplos = @($restos | Select-Object -First 5 | ForEach-Object { $_.Name }) -join ','
        "temporales=FUGA n=$($restos.Count) ejemplos=$ejemplos" | Add-Content $log
    }
    Remove-Item $verifTmp -Recurse -Force -ErrorAction SilentlyContinue
    if (Test-Path $verifTmp) { 'temporales_borrado=PARCIAL' | Add-Content $log }
}
# Diseno (PBRAVOT-DISENO.md regla 1): colores en duro en los archivos que cambia el slice.
# Solo en repos con DESIGN.md. Excluye el archivo de tokens, la config de Tailwind y los tests.
if (Test-Path (Join-Path $Repo 'DESIGN.md')) {
    $cambiados = @(git diff --name-only HEAD 2>$null) + @(git ls-files --others --exclude-standard 2>$null)
    $ext = '\.(tsx|jsx|ts|js|mjs|vue|svelte|astro|html|css|scss)$'
    $fuera = '(^|/)(globals?|tokens?|theme)\.(css|scss|ts|js)$|^src/index\.css$|^index\.html$|tailwind\.config\.|\.(test|spec)\.|(^|/)(node_modules|\.next|dist|build|coverage)/'
    $hallazgos = @()
    foreach ($a in @($cambiados | Where-Object { $_ -match $ext -and $_ -notmatch $fuera } | Select-Object -Unique)) {
        $p = Join-Path $Repo $a
        if (-not (Test-Path $p -PathType Leaf)) { continue }
        $n = 0
        foreach ($l in [IO.File]::ReadAllLines($p)) {
            $n++
            if ($l -match '(?<![\w&/#-])#(?:[0-9a-fA-F]{8}|[0-9a-fA-F]{6}|[0-9a-fA-F]{3,4})(?![\w-])' -or
                $l -match '\b(rgba?|hsla?|oklch|oklab)\(\s*[\d.]' -or $l -match '-\[#') {
                $hallazgos += "    ${a}:${n}: $($l.Trim())"
            }
        }
    }
    if ($hallazgos.Count) {
        "diseno=FALLA colores_en_duro=$($hallazgos.Count) (usar tokens de DESIGN.md o justificar en el contrato)" | Add-Content $log
        $hallazgos | Select-Object -First 20 | Add-Content $log
    } else { 'diseno=OK' | Add-Content $log }
} else { 'diseno=NO_APLICA (sin DESIGN.md)' | Add-Content $log }
# Senal 2 medida desde git (PBRAVOT-PUNTOS-REVISION.md): VENCIDO bloquea commits de codigo de un slice nuevo.
try { & (Join-Path $PSScriptRoot 'ponytail-estado.ps1') -Repo $Repo | Add-Content $log } catch { 'ponytail=ERROR ' + $_.Exception.Message | Add-Content $log }
try { & (Join-Path $PSScriptRoot 'espera.ps1') -DtDir $DtDir -Accion fin -Name "verif-$Name" | Out-Null } catch { }
'FIN' | Add-Content $log
