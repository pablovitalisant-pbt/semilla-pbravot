# vigia-esperas.ps1 - Vigia interno de la regla "ningun minuto perdido" (Metodo pBravoT).
# Lo arranca espera.ps1 -Accion inicio (oculto, uno por _dt) y termina solo cuando no quedan esperas
# abiertas. No usa tareas programadas de Windows. Cada minuto revisa <_dt>\esperas y avisa al usuario en
# el escritorio cuando:
#   - una tarea lleva > 3 min corriendo y el Director no registro recordatorio;
#   - el recordatorio vencio hace > 5 min y la tarea sigue sin revisar (el Director no desperto);
#   - una tarea termino hace > 10 min y nadie la reviso.
# Repite el aviso de la misma situacion cada 15 min como maximo. Solo lee y escribe en _dt\esperas.
param([Parameter(Mandatory = $true)][string]$DtDir, [switch]$Bucle)
$ErrorActionPreference = 'Continue'
$d = Join-Path $DtDir 'esperas'
$proyecto = Split-Path (Split-Path $DtDir -Parent) -Leaf
$memo = Join-Path $d 'vigia-avisos.txt'
$ultimaActividad = Get-Date

function Avisar([string[]]$alertas) {
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    $n = New-Object System.Windows.Forms.NotifyIcon
    $n.Icon = [System.Drawing.SystemIcons]::Warning
    $n.BalloonTipTitle = "pBravoT ($proyecto): el Director esta perdiendo tiempo"
    $n.BalloonTipText = (($alertas | Select-Object -First 3) -join "`n") + "`nEscribele al Director en el chat."
    $n.Visible = $true
    $n.ShowBalloonTip(15000)
    Start-Sleep -Seconds 16
    $n.Dispose()
}

do {
    $ahora = Get-Date
    $alertas = @(); $abiertas = 0
    $previos = @{}
    if (Test-Path $memo) { Get-Content $memo | ForEach-Object { $c = $_ -split '\|'; if ($c.Count -eq 2) { $previos[$c[0]] = [datetime]$c[1] } } }
    # umbrales 3/5/10 min: mantener iguales en espera.ps1 (Infracciones y estado) y vigia-esperas.ps1
    foreach ($f in Get-ChildItem $d -Filter *.json -ErrorAction SilentlyContinue) {
        try { $o = Get-Content $f.FullName -Raw | ConvertFrom-Json } catch { continue }
        if ($o.revisado) { continue }
        $abiertas++
        $clave = $null; $texto = $null
        if ($o.estado -eq 'corriendo' -and -not $o.recordatorio -and ($ahora - [datetime]$o.inicio).TotalMinutes -gt 3) {
            $clave = "$($o.name):sin"; $texto = "$($o.name): corre sin recordatorio del Director"
        } elseif ($o.recordatorio -and ($ahora - [datetime]$o.recordatorio).TotalMinutes -gt 5) {
            $clave = "$($o.name):vencido"; $texto = "$($o.name): recordatorio vencido hace $([int]($ahora - [datetime]$o.recordatorio).TotalMinutes) min sin revision"
        } elseif ($o.estado -eq 'terminado' -and $o.fin -and ($ahora - [datetime]$o.fin).TotalMinutes -gt 10) {
            $clave = "$($o.name):terminado"; $texto = "$($o.name): termino hace $([int]($ahora - [datetime]$o.fin).TotalMinutes) min y nadie lo reviso"
        }
        if ($clave -and (-not $previos.ContainsKey($clave) -or ($ahora - $previos[$clave]).TotalMinutes -ge 15)) {
            $alertas += $texto; $previos[$clave] = $ahora
        }
    }
    ($previos.GetEnumerator() | ForEach-Object { "$($_.Key)|$($_.Value.ToString('s'))" }) | Set-Content $memo -Encoding ascii
    if ($alertas.Count) {
        ($alertas | ForEach-Object { "$($ahora.ToString('s')) $_" }) | Add-Content (Join-Path $d 'ALERTAS.txt') -Encoding utf8
        Avisar $alertas
    }
    if ($abiertas -gt 0) { $ultimaActividad = $ahora }
    if ($Bucle) {
        # Sin esperas abiertas durante 10 min: el vigia termina (espera.ps1 lo vuelve a arrancar).
        if (($ahora - $ultimaActividad).TotalMinutes -ge 10) { Remove-Item (Join-Path $d 'vigia.pid') -ErrorAction SilentlyContinue; break }
        Start-Sleep -Seconds 60
    }
} while ($Bucle)