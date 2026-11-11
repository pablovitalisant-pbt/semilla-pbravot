# verificar.ps1 - Verificacion independiente del Director Tecnico (Metodo pBravoT).
# Corre los scripts de calidad del proyecto sin pasar por el Programador.
#
# Uso:
#   verificar.ps1 -Repo <ruta-repo> -Name <nombre> [-Scripts typecheck,lint,test,build] [-DtDir <ruta>] [-Detach]
#
# Salida: <DtDir>\logs\verif-<Name>.txt  (una linea "script=exit" por script + extracto de errores)
#         termina con la linea FIN (senal de fin)
# Si el proyecto no tiene script "typecheck" pero si tsconfig.json, corre "npx tsc --noEmit".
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

if ($Detach) {
    $a = "-NoLogo -NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" -Repo `"$Repo`" -Name `"$Name`" -Scripts $($Scripts -join ',') -DtDir `"$DtDir`""
    Start-Process powershell.exe -ArgumentList $a -WindowStyle Hidden | Out-Null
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
$pkg = Get-Content (Join-Path $Repo 'package.json') -Raw | ConvertFrom-Json
$disponibles = @()
if ($pkg.scripts) { $disponibles = $pkg.scripts.PSObject.Properties.Name }
$patron = 'Tests? |passed|failed|FAIL|error TS|Error:|warning|Compiled|exit code'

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
'FIN' | Add-Content $log
