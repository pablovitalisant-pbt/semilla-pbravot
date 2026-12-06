# espera.ps1 - Esperas y recordatorios del Director (Metodo pBravoT). Regla: ningun minuto perdido.
# Cada tarea larga (Programador, verificar, E2E, test:db, QA) queda registrada con su estimacion
# medida del historial real. El Director DEBE programar un recordatorio (send_later) por cada tarea
# en curso y registrarlo aqui; vigia-esperas.ps1 alerta si falta o si una tarea termino y nadie la revisa.
#
# Uso:
#   espera.ps1 -DtDir <_dt> -Accion inicio  -Name <n> -Tipo <tipo>    (lo llaman deep/codex/verificar/qa-ciclo)
#   espera.ps1 -DtDir <_dt> -Accion fin     -Name <n> [-Exito $true]   (idem, al terminar)
#   espera.ps1 -DtDir <_dt> -Accion recordatorio -Name <n> -Minutos <m> (el Director, al programar send_later)
#   espera.ps1 -DtDir <_dt> -Accion revisado -Name <n>                  (el Director, al revisar el resultado)
#   espera.ps1 -DtDir <_dt> -Accion estado                              (el Director, en CADA despertar)
#   espera.ps1 -DtDir <_dt> -Accion estimar -Tipo <tipo>                (minutos sugeridos para el recordatorio)
# Tipos sugeridos: deep-BCD, deep-A, deep-DEBUG, sonnet-BCD, codex-BCD, verificar, e2e, db, qa-ciclo, otro.
param(
    [Parameter(Mandatory = $true)][string]$DtDir,
    [Parameter(Mandatory = $true)][ValidateSet('inicio', 'fin', 'recordatorio', 'revisado', 'estado', 'estimar', 'exigir')][string]$Accion,
    [string]$Name = '',
    [string]$Tipo = 'otro',
    [int]$Minutos = 0,
    [bool]$Exito = $true
)
$ErrorActionPreference = 'Stop'
$dir = Join-Path $DtDir 'esperas'
New-Item -ItemType Directory -Force -Path $dir | Out-Null
$hist = Join-Path $dir 'historial.csv'
$utf8 = New-Object Text.UTF8Encoding $false
$ahora = Get-Date
$defecto = @{ 'deep-BCD' = 20; 'deep-A' = 10; 'deep-DEBUG' = 12; 'sonnet-BCD' = 18; 'codex-BCD' = 15; 'verificar' = 4; 'e2e' = 20; 'db' = 10; 'qa-ciclo' = 15; 'otro' = 10 }

function Leer($n) { $p = Join-Path $dir "$n.json"; if (Test-Path $p) { try { Get-Content $p -Raw | ConvertFrom-Json } catch { $null } } else { $null } }
function Guardar($o) { [IO.File]::WriteAllText((Join-Path $dir "$($o.name).json"), ($o | ConvertTo-Json -Compress), $utf8) }
function Estimar([string]$t) {
    $seg = @()
    if (Test-Path $hist) {
        $seg = @(Get-Content $hist | ForEach-Object { $c = $_ -split ','; if ($c.Count -ge 3 -and $c[1] -eq $t -and $c[3] -ne 'falla') { [int]$c[2] } } | Select-Object -Last 15)
    }
    if ($seg.Count -lt 3) { $m = $defecto[$t]; if (-not $m) { $m = 10 }; return [pscustomobject]@{ minutos = $m; base = "defecto (historial=$($seg.Count))" } }
    $o = $seg | Sort-Object; $med = $o[[int][Math]::Floor(($o.Count - 1) / 2)]
    return [pscustomobject]@{ minutos = [int][Math]::Max(1, [Math]::Ceiling($med / 60)); base = "mediana de $($seg.Count) corridas" }
}

# Puerta (como el hook de ponytail): no se lanza trabajo nuevo con esperas descuidadas.
function Infracciones {
    $r = @()
    # umbrales 3/5/10 min: mantener iguales en espera.ps1 (Infracciones y estado) y vigia-esperas.ps1
    foreach ($f in Get-ChildItem $dir -Filter *.json -ErrorAction SilentlyContinue) {
        try { $o = Get-Content $f.FullName -Raw | ConvertFrom-Json } catch { continue }
        if ($o.revisado) { continue }
        if ($o.estado -eq 'corriendo' -and -not $o.recordatorio -and ($ahora - [datetime]$o.inicio).TotalMinutes -gt 3) { $r += "FALTA RECORDATORIO: $($o.name)" }
        elseif ($o.estado -eq 'corriendo' -and $o.recordatorio -and ($ahora - [datetime]$o.recordatorio).TotalMinutes -gt 5) { $r += "RECORDATORIO VENCIDO: $($o.name)" }
        elseif ($o.estado -eq 'terminado' -and $o.fin -and ($ahora - [datetime]$o.fin).TotalMinutes -gt 10) { $r += "TERMINADO_SIN_REVISAR: $($o.name)" }
    }
    $r
}
# Vigia interno: mientras haya esperas abiertas en este _dt corre un proceso oculto que avisa al usuario
# en el escritorio si el Director se olvida (sin tarea programada de Windows). Termina solo.
function Asegurar-Vigia {
    $pidF = Join-Path $dir 'vigia.pid'
    if (Test-Path $pidF) { $v = [int](Get-Content $pidF -Raw); if (Get-Process -Id $v -ErrorAction SilentlyContinue) { return } }
    $s = Join-Path $PSScriptRoot 'vigia-esperas.ps1'
    $pr = Start-Process powershell.exe -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', "`"$s`"", '-DtDir', "`"$DtDir`"", '-Bucle') -WindowStyle Hidden -PassThru
    Set-Content $pidF $pr.Id -Encoding ascii
}

switch ($Accion) {
    'exigir' {
        $inf = @(Infracciones)
        if ($inf.Count) { $inf | ForEach-Object { "BLOQUEADO $_" }; 'ESPERAS_DESCUIDADAS: registra el recordatorio (-Accion recordatorio) o revisa (-Accion revisado) antes de lanzar trabajo nuevo.'; exit 1 }
        'esperas=OK'; exit 0
    }
    'inicio' {
        $e = Estimar $Tipo
        try { Asegurar-Vigia } catch { }
        Guardar ([pscustomobject]@{ name = $Name; tipo = $Tipo; estado = 'corriendo'; inicio = $ahora.ToString('s'); estimadoMin = $e.minutos; base = $e.base; recordatorio = $null; fin = $null; revisado = $null })
        "ESPERA_REGISTRADA name=$Name tipo=$Tipo estimado=$($e.minutos)min ($($e.base)). RECORDATORIO OBLIGATORIO: send_later en $($e.minutos) min y espera.ps1 -Accion recordatorio."
    }
    'fin' {
        $o = Leer $Name
        # sin registro previo no se inventa nada: ni historial falso (0 s) ni json nuevo.
        if (-not $o) { "ESPERA_SIN_INICIO name=$Name"; exit 0 }
        $o.estado = 'terminado'; $o.fin = $ahora.ToString('s')
        $seg = [int]($ahora - [datetime]$o.inicio).TotalSeconds
        Guardar $o
        Add-Content -Path $hist -Value "$($ahora.ToString('s')),$($o.tipo),$seg,$(if ($Exito) { 'ok' } else { 'falla' }),$Name" -Encoding ascii
        "ESPERA_TERMINADA name=$Name segundos=$seg"
    }
    'recordatorio' {
        $o = Leer $Name
        if (-not $o) { throw "No hay espera registrada con nombre $Name" }
        if ($Minutos -le 0) { throw 'Indica -Minutos (> 0)' }
        $e = [int]$o.estimadoMin; $trans = [int]($ahora - [datetime]$o.inicio).TotalMinutes; $resta = [Math]::Max(1, $e - $trans)
        $o.recordatorio = $ahora.AddMinutes($Minutos).ToString('s'); Guardar $o
        if ($o.estado -eq 'corriendo' -and $Minutos -gt ($resta + 3)) { "AVISO_ESPERA_LARGA name=$Name recordatorio=${Minutos}min > restante estimado ${resta}min + 3: acortalo." }
        "RECORDATORIO_REGISTRADO name=$Name vence=$($o.recordatorio)"
    }
    'revisado' {
        $o = Leer $Name; if (-not $o) { throw "No hay espera registrada con nombre $Name" }
        $o.revisado = $ahora.ToString('s'); Guardar $o; "REVISADO name=$Name"
    }
    'estimar' { $e = Estimar $Tipo; "ESTIMADO tipo=$Tipo minutos=$($e.minutos) ($($e.base))" }
    'estado' {
        $hay = $false
        # umbrales 3/5/10 min: mantener iguales en espera.ps1 (Infracciones y estado) y vigia-esperas.ps1
        foreach ($f in Get-ChildItem $dir -Filter *.json) {
            try { $o = Get-Content $f.FullName -Raw | ConvertFrom-Json } catch { continue }
            if ($o.revisado) { continue }
            $hay = $true
            $min = [int]($ahora - [datetime]$o.inicio).TotalMinutes
            $rec = if ($o.recordatorio) { "recordatorio=$($o.recordatorio)" } else { 'SIN_RECORDATORIO' }
            if ($o.estado -eq 'terminado') {
                $hace = [int]($ahora - [datetime]$o.fin).TotalMinutes
                "TERMINADO_SIN_REVISAR name=$($o.name) tipo=$($o.tipo) hace=${hace}min -> revisalo ahora y marca -Accion revisado"
            } else {
                # Misma gracia de 3 min que Infracciones (exigir): recien pasados 3 min falta el recordatorio.
                $flag = if (-not $o.recordatorio -and ($ahora - [datetime]$o.inicio).TotalMinutes -gt 3) { ' <<< FALTA RECORDATORIO' } elseif ($o.recordatorio -and (($ahora - [datetime]$o.recordatorio).TotalMinutes -gt 5)) { ' <<< RECORDATORIO VENCIDO' } else { '' }
                "CORRIENDO name=$($o.name) tipo=$($o.tipo) lleva=${min}min estimado=$($o.estimadoMin)min $rec$flag"
            }
        }
        if (-not $hay) { 'SIN_ESPERAS_PENDIENTES' }
    }
}