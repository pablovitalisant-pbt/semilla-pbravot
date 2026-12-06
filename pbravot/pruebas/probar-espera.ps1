# probar-espera.ps1 - Pruebas de pbravot/espera.ps1 (lim2: umbral unico, fin sin inicio, json corrupto;
# lim5 caso 4: estado y exigir coinciden con la gracia de 3 min para el recordatorio).
# Usa un _dt temporal en $env:TEMP (se borra en finally). NUNCA toca el _dt real.
# Codigo 0 si todos los casos pasan.
$ErrorActionPreference = 'Stop'
$dir = Split-Path $PSScriptRoot -Parent
$esp = Join-Path $dir 'espera.ps1'
$script:fallas = 0
$tmp = Join-Path $env:TEMP ('pe-' + [guid]::NewGuid().ToString('N'))

function Caso {
    param([int]$N, [string]$Nombre, [scriptblock]$Cuerpo)
    try {
        if (& $Cuerpo) { "ok: caso ${N} $Nombre" }
        else { "FALLA: caso ${N} $Nombre"; $script:fallas++ }
    } catch {
        "FALLA: caso ${N} $Nombre ($($_.Exception.Message))"; $script:fallas++
    }
}

function Espera {
    param([string]$Dt, [string[]]$Argumentos)
    $salida = & powershell -NoProfile -ExecutionPolicy Bypass -File $esp -DtDir $Dt @Argumentos 2>&1 | Out-String
    [pscustomobject]@{ Salida = $salida; Codigo = $LASTEXITCODE }
}

function Escribir-Json {
    param([string]$Dt, [string]$Nombre, [int]$VencidaHaceMin, [int]$InicioHaceMin = 10, [switch]$SinRecordatorio)
    $e = Join-Path (Join-Path $Dt 'esperas') "$Nombre.json"
    New-Item -ItemType Directory -Force -Path (Split-Path $e -Parent) | Out-Null
    $rec = if ($SinRecordatorio) { $null } else { (Get-Date).AddMinutes(-$VencidaHaceMin).ToString('s') }
    @{ name = $Nombre; tipo = 'otro'; estado = 'corriendo'; inicio = (Get-Date).AddMinutes(-$InicioHaceMin).ToString('s')
        estimadoMin = 20; base = ''; recordatorio = $rec
        fin = $null; revisado = $null } | ConvertTo-Json -Compress | Set-Content $e -Encoding utf8
}

try {
    New-Item -ItemType Directory -Force -Path $tmp | Out-Null

    Caso 1 'estado: recordatorio vencido hace 3 min NO es VENCIDO; hace 6 min SI' {
        $dt = Join-Path $tmp 'a'; New-Item -ItemType Directory -Force -Path $dt | Out-Null
        Escribir-Json $dt 'p3' 3
        $r3 = Espera $dt @('-Accion', 'estado')
        Escribir-Json $dt 'p6' 6
        $r6 = Espera $dt @('-Accion', 'estado')
        ($r3.Salida -match 'CORRIENDO name=p3') -and ($r3.Salida -notmatch 'VENCIDO') -and
            ($r6.Salida -match 'RECORDATORIO VENCIDO') -and ($r6.Salida -match 'name=p6')
    }

    Caso 2 'fin sin inicio: ESPERA_SIN_INICIO, sin historial nuevo y sin json inventado' {
        $dt = Join-Path $tmp 'b'; New-Item -ItemType Directory -Force -Path $dt | Out-Null
        Espera $dt @('-Accion', 'inicio', '-Name', 'base') | Out-Null
        Espera $dt @('-Accion', 'fin', '-Name', 'base') | Out-Null
        $hist = Join-Path (Join-Path $dt 'esperas') 'historial.csv'
        $antes = @(Get-Content $hist).Count
        $r = Espera $dt @('-Accion', 'fin', '-Name', 'fantasma')
        ($r.Salida -match 'ESPERA_SIN_INICIO name=fantasma') -and
            (@(Get-Content $hist).Count -eq $antes) -and
            (-not (Test-Path (Join-Path (Join-Path $dt 'esperas') 'fantasma.json')))
    }

    Caso 3 'json corrupto: exigir y estado no lanzan excepcion' {
        $dt = Join-Path $tmp 'c'; $ed = Join-Path $dt 'esperas'
        New-Item -ItemType Directory -Force -Path $ed | Out-Null
        Set-Content (Join-Path $ed 'corrupto.json') '{ esto no es json' -Encoding utf8
        $re = Espera $dt @('-Accion', 'exigir')
        $rs = Espera $dt @('-Accion', 'estado')
        $excepcion = 'ConvertFrom-Json|InvalidJson|Invalid JSON|Unexpected character|encountered'
        ($re.Salida -notmatch $excepcion) -and ($rs.Salida -notmatch $excepcion) -and
            ($rs.Codigo -eq 0) -and (@(0, 1) -contains $re.Codigo)
    }

    Caso 4 'sin recordatorio: estado y exigir dan gracia de 3 min' {
        $dd = Join-Path $tmp 'd'; $d1 = Join-Path $tmp 'd1'; $d4 = Join-Path $tmp 'd4'
        Escribir-Json $dd 'n1' 0 -InicioHaceMin 1 -SinRecordatorio
        Escribir-Json $dd 'n4' 0 -InicioHaceMin 4 -SinRecordatorio
        Escribir-Json $d1 'n1' 0 -InicioHaceMin 1 -SinRecordatorio
        Escribir-Json $d4 'n4' 0 -InicioHaceMin 4 -SinRecordatorio
        $rs = Espera $dd @('-Accion', 'estado')
        $l1 = @($rs.Salida -split "`r?`n" | Where-Object { $_ -match 'name=n1' })[0]
        $l4 = @($rs.Salida -split "`r?`n" | Where-Object { $_ -match 'name=n4' })[0]
        $re1 = Espera $d1 @('-Accion', 'exigir')
        $re4 = Espera $d4 @('-Accion', 'exigir')
        ($l1 -match 'SIN_RECORDATORIO') -and ($l1 -notmatch 'FALTA RECORDATORIO') -and
            ($l4 -match 'FALTA RECORDATORIO') -and
            ($re1.Codigo -eq 0) -and ($re1.Salida -match 'esperas=OK') -and
            ($re4.Codigo -eq 1) -and ($re4.Salida -match 'FALTA RECORDATORIO: n4')
    }
} finally {
    # El inicio de una espera arranca un vigia oculto (vigia.pid). Se detiene SOLO el que esta prueba
    # arranco: su CommandLine debe contener $tmp. Nunca se tocan vigias legitimos de otros proyectos.
    Get-ChildItem $tmp -Recurse -Filter 'vigia.pid' -ErrorAction SilentlyContinue | ForEach-Object {
        $v = [int](Get-Content $_.FullName -Raw)
        $p = Get-CimInstance Win32_Process -Filter "ProcessId=$v" -ErrorAction SilentlyContinue
        if ($p -and $p.CommandLine -and $p.CommandLine.Contains($tmp)) {
            Stop-Process -Id $v -Force -ErrorAction SilentlyContinue
            Wait-Process -Id $v -Timeout 5 -ErrorAction SilentlyContinue
        }
    }
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}

# Asercion final: tras el finally no puede quedar ningun powershell.exe con la ruta de esta prueba.
$vivos = @(Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue |
    Where-Object { $_.CommandLine -and $_.CommandLine.Contains($tmp) })
if ($vivos.Count) {
    "FALLA: quedan $($vivos.Count) vigia(s) de la prueba vivos (PID $($vivos.ProcessId -join ','))"
    $script:fallas++
}

if ($script:fallas -eq 0) { 'RESULTADO: espera OK 4/4'; exit 0 }
"RESULTADO: espera FALLA $($script:fallas)/4"
exit 1
