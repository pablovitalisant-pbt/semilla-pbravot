# probar-verificar-temporales.ps1 - Prueba de tmp1: verificar.ps1 aisla TEMP/TMP y mide lo que dejan los scripts.
# Usa un repo y un _dt temporales en $env:TEMP (se borran en finally). NUNCA toca un _dt real.
# Casos: 1 aislamiento, 2 FUGA con n y ejemplo, 3 carpeta borrada, 4 script limpio (OK + TEMP/TMP restaurados),
# 5 la cache de npm no cuenta como fuga (n=1 y ejemplos sin node-compile-cache).
$ErrorActionPreference = 'Stop'
$verif = Join-Path (Split-Path $PSScriptRoot -Parent) 'verificar.ps1'
$script:fallas = 0
$token = [guid]::NewGuid().ToString('N').Substring(0, 8)
$root = Join-Path $env:TEMP "pbravot-verif-tmp-$token"
$repo = Join-Path $root 'repo'
$dt = Join-Path $root '_dt'
$paso = Join-Path $repo 'paso.js'
$vistos = Join-Path $repo 'vistos.txt'
$log = Join-Path $dt 'logs\verif-t.txt'
$verifTmp = Join-Path (Join-Path $dt 'tmp') 'verif-t'
$utf8 = New-Object Text.UTF8Encoding $false
$tempReal = $env:TEMP
$tmpReal = $env:TMP
$fugaJs = @"
const fs=require('fs'),os=require('os'),path=require('path');
fs.appendFileSync(path.join(__dirname,'vistos.txt'), os.tmpdir()+'\n');
fs.mkdtempSync(path.join(os.tmpdir(),'pbt-tmp-$token-'));
"@
$limpiaJs = @"
const fs=require('fs'),os=require('os'),path=require('path');
fs.rmSync(fs.mkdtempSync(path.join(os.tmpdir(),'pbt-tmp-$token-')),{recursive:true,force:true});
"@

function Caso {
    param([int]$N, [string]$Nombre, [scriptblock]$Cuerpo)
    try {
        if (& $Cuerpo) { "ok: caso ${N} $Nombre" }
        else { "FALLA: caso ${N} $Nombre"; $script:fallas++ }
    } catch {
        "FALLA: caso ${N} $Nombre ($($_.Exception.Message))"; $script:fallas++
    }
}

function LeerLog {
    if (Test-Path $log) { [IO.File]::ReadAllText($log) } else { '' }
}

try {
    New-Item -ItemType Directory -Force -Path $repo | Out-Null
    [IO.File]::WriteAllText((Join-Path $repo 'package.json'), '{"name":"x","scripts":{"test":"node paso.js"}}', $utf8)
    [IO.File]::WriteAllText($paso, $fugaJs, $utf8)
    & $verif -Repo $repo -Name t -Scripts test -DtDir $dt *>&1 | Out-Null
    $log1 = LeerLog

    Caso 1 'el script ve <_dt>\tmp\verif-t como su temporal' {
        $visto = @(Get-Content $vistos)[-1]
        if ($visto -ne $verifTmp) { throw "esperado=$verifTmp visto=$visto" }
        $true
    }

    Caso 2 'FUGA con n y el ejemplo en la linea' {
        $patron = "(?m)^temporales=FUGA n=([1-9]\d*) ejemplos=.*pbt-tmp-$token-"
        if ($log1 -notmatch $patron) { throw ($log1 -replace "`r?`n", ' | ') }
        if ($log1 -match 'temporales_borrado=PARCIAL') { throw 'temporales_borrado=PARCIAL' }
        $true
    }

    Caso 3 'la carpeta aislada no queda tras la corrida con fuga' {
        -not (Test-Path $verifTmp)
    }

    [IO.File]::WriteAllText($paso, $limpiaJs, $utf8)
    & $verif -Repo $repo -Name t -Scripts test -DtDir $dt *>&1 | Out-Null
    $log2 = LeerLog
    Caso 4 'script que limpia: temporales=OK, carpeta borrada y TEMP/TMP restaurados' {
        $okLinea = $log2 -match '(?m)^temporales=OK\r?$'
        $borrada = -not (Test-Path $verifTmp)
        $restaurado = ($env:TEMP -eq $tempReal) -and ($env:TMP -eq $tmpReal)
        if (-not ($okLinea -and $borrada -and $restaurado)) {
            throw "temporales=OK: $okLinea; carpeta borrada: $borrada; TEMP/TMP restaurados: $restaurado"
        }
        $true
    }

    Caso 5 'la cache de npm no cuenta como fuga: n=1 y los ejemplos no la nombran' {
        if ($log1 -notmatch '(?m)^temporales=FUGA n=1 ejemplos=(.+)$') { throw ($log1 -replace "`r?`n", ' | ') }
        if ($Matches[1] -match 'node-compile-cache') { throw "ejemplos=$($Matches[1])" }
        $true
    }
} finally {
    # Fuera del repo antes de borrar: verificar.ps1 dejo el cwd ahi.
    Set-Location $tempReal
    # Vigias: solo los que arranco esta prueba (su CommandLine contiene $root).
    Get-ChildItem $root -Recurse -Filter 'vigia.pid' -ErrorAction SilentlyContinue | ForEach-Object {
        $v = [int](Get-Content $_.FullName -Raw)
        $p = Get-CimInstance Win32_Process -Filter "ProcessId=$v" -ErrorAction SilentlyContinue
        if ($p -and $p.CommandLine -and $p.CommandLine.Contains($root)) {
            Stop-Process -Id $v -Force -ErrorAction SilentlyContinue
            Wait-Process -Id $v -Timeout 5 -ErrorAction SilentlyContinue
        }
    }
    # Corrida en rojo (sin aislamiento): los mkdtemp del script caen en el %TEMP% real.
    Get-ChildItem $tempReal -Filter "pbt-tmp-$token-*" -Force -ErrorAction SilentlyContinue |
        Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item $root -Recurse -Force -ErrorAction SilentlyContinue
}

if ($script:fallas -eq 0) { 'RESULTADO: verificar-temporales OK 5/5'; exit 0 }
"RESULTADO: verificar-temporales FALLA $($script:fallas)/5"
exit 1
