# probar-qa-espera.ps1 - Prueba de lim5: qa-ciclo registra su espera (tipo qa-ciclo) y la cierra.
# Usa un repo, un _dt y un archivo de casos temporales en $env:TEMP (se borran en finally).
# No lanza navegador ni agente real: el entorno de pruebas no puede levantar (guarda de produccion)
# y qa-ciclo termina en BLOQUEADO antes de llamar al agente.
# Codigo 0 si todos los casos pasan.
$ErrorActionPreference = 'Stop'
$qa = Join-Path (Split-Path $PSScriptRoot -Parent) 'qa-ciclo.ps1'
$script:fallas = 0
$tmp = Join-Path $env:TEMP ('pqe-' + [guid]::NewGuid().ToString('N'))
$repo = Join-Path $tmp 'repo'
$dt = Join-Path $tmp '_dt'
$casos = Join-Path $tmp 'casos.md'
$utf8 = New-Object Text.UTF8Encoding $false

function Caso {
    param([int]$N, [string]$Nombre, [scriptblock]$Cuerpo)
    try {
        if (& $Cuerpo) { "ok: caso ${N} $Nombre" }
        else { "FALLA: caso ${N} $Nombre"; $script:fallas++ }
    } catch {
        "FALLA: caso ${N} $Nombre ($($_.Exception.Message))"; $script:fallas++
    }
}

try {
    # Con un proceso real escuchando en el puerto, qa-entorno -Accion detener lo mataria. No se toca.
    if (Get-NetTCPConnection -LocalPort 3999 -State Listen -ErrorAction SilentlyContinue) {
        throw 'puerto 3999 ocupado por otro proceso: la prueba no corre (no se mata nada ajeno)'
    }
    New-Item -ItemType Directory -Force -Path (Join-Path $repo '.pbravot') | Out-Null
    # Sin comando y con timeout corto: qa-entorno levantar falla por stdout ("la app no respondio"),
    # sin lanzar nada, y qa-ciclo termina en BLOQUEADO. Nada de guardas por stderr (PS 5.1 las hace
    # terminantes dentro de qa-ciclo) ni de dominios de produccion reales.
    $cfg = @{ url = 'http://127.0.0.1:3999'; produccion = @('produccion.invalid'); timeoutSeg = 2 } | ConvertTo-Json -Compress
    [IO.File]::WriteAllText((Join-Path $repo '.pbravot\qa-entorno.json'), $cfg, $utf8)
    [IO.File]::WriteAllText($casos, "### QA-x (obligatorio) - prueba`n- Requisito: x`n- Dado: nada`n- Cuando: nada`n- Entonces: nada`n", $utf8)

    # PS 5.1: con ErrorActionPreference Stop, el stderr de un comando nativo con 2>&1 lanza excepcion.
    $ErrorActionPreference = 'Continue'
    $salida = & powershell -NoProfile -ExecutionPolicy Bypass -File $qa -Repo $repo -Name q -Casos $casos -DtDir $dt 2>&1 | Out-String
    $codigo = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    $done = Join-Path $dt 'logs\qa-ciclo-q.done'
    $ej = Join-Path $dt 'esperas\qa-ciclo-q.json'
    $hist = Join-Path $dt 'esperas\historial.csv'

    Caso 1 'qa-ciclo termina BLOQUEADO sin levantar el entorno (exit 1)' {
        if ($codigo -ne 1) { throw "exit=$codigo salida=$($salida -replace "`r?`n", ' | ')" }
        (Test-Path $done) -and ((Get-Content $done -Raw) -match '(?m)^veredicto_final=BLOQUEADO\r?$')
    }

    Caso 2 'qa-ciclo registro su espera: json terminado, tipo qa-ciclo y fin' {
        if (-not (Test-Path $ej)) { throw "no existe $ej" }
        $e = Get-Content $ej -Raw | ConvertFrom-Json
        ($e.estado -eq 'terminado') -and ($e.tipo -eq 'qa-ciclo') -and $e.fin
    }

    Caso 3 'historial con la corrida qa-ciclo registrada una vez' {
        if (-not (Test-Path $hist)) { throw "no existe $hist" }
        $filas = @(Get-Content $hist | Where-Object { $_ -match ',qa-ciclo,' -and $_ -match ',qa-ciclo-q$' })
        if ($filas.Count -ne 1) { throw "filas qa-ciclo=$($filas.Count)" }
        $true
    }
} finally {
    Set-Location $env:TEMP
    # Vigias: solo los que arranco esta prueba (su CommandLine contiene $tmp).
    Get-ChildItem $dt -Recurse -Filter 'vigia.pid' -ErrorAction SilentlyContinue | ForEach-Object {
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

if ($script:fallas -eq 0) { 'RESULTADO: qa-espera OK 3/3'; exit 0 }
"RESULTADO: qa-espera FALLA $($script:fallas)/3"
exit 1
