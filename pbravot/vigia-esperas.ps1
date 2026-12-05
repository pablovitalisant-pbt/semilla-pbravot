# vigia-esperas.ps1 - Red de seguridad de la regla "ningun minuto perdido" (Metodo pBravoT).
# Lo corre una tarea programada de Windows cada 2 minutos (vigia-instalar.ps1). Revisa todas las
# carpetas <proyecto>\_dt\esperas bajo Documents y avisa a Pablo en el escritorio cuando:
#   - una tarea lleva > 3 min corriendo y el Director no registro recordatorio;
#   - el recordatorio vencio hace > 5 min y la tarea sigue sin revisar (el Director no desperto);
#   - una tarea termino hace > 10 min y nadie la reviso.
# Repite el aviso de la misma situacion cada 15 min como maximo. Solo lee y escribe en _dt\esperas.
param([string]$Raiz = (Join-Path $HOME 'Documents'))
$ErrorActionPreference = 'Continue'
$ahora = Get-Date
$alertas = @()
$dirs = @(Get-ChildItem $Raiz -Directory -ErrorAction SilentlyContinue | ForEach-Object { Join-Path $_.FullName '_dt\esperas' } | Where-Object { Test-Path $_ })
$dirs += @(Get-ChildItem $Raiz -Directory -Filter '_dt*' -ErrorAction SilentlyContinue | ForEach-Object { Join-Path $_.FullName 'esperas' } | Where-Object { Test-Path $_ })
foreach ($d in $dirs) {
    $proyecto = Split-Path (Split-Path (Split-Path $d -Parent) -Parent) -Leaf
    $memo = Join-Path $d 'vigia-avisos.txt'
    $previos = @{}
    if (Test-Path $memo) { Get-Content $memo | ForEach-Object { $c = $_ -split '\|'; if ($c.Count -eq 2) { $previos[$c[0]] = [datetime]$c[1] } } }
    foreach ($f in Get-ChildItem $d -Filter *.json -ErrorAction SilentlyContinue) {
        try { $o = Get-Content $f.FullName -Raw | ConvertFrom-Json } catch { continue }
        if ($o.revisado) { continue }
        $clave = $null; $texto = $null
        if ($o.estado -eq 'corriendo' -and -not $o.recordatorio -and ($ahora - [datetime]$o.inicio).TotalMinutes -gt 3) {
            $clave = "$($o.name):sin"; $texto = "$proyecto/$($o.name): corre sin recordatorio del Director"
        } elseif ($o.recordatorio -and ($ahora - [datetime]$o.recordatorio).TotalMinutes -gt 5) {
            $clave = "$($o.name):vencido"; $texto = "$proyecto/$($o.name): recordatorio vencido hace $([int]($ahora - [datetime]$o.recordatorio).TotalMinutes) min sin revision"
        } elseif ($o.estado -eq 'terminado' -and $o.fin -and ($ahora - [datetime]$o.fin).TotalMinutes -gt 10) {
            $clave = "$($o.name):terminado"; $texto = "$proyecto/$($o.name): termino hace $([int]($ahora - [datetime]$o.fin).TotalMinutes) min y nadie lo reviso"
        }
        if ($clave -and (-not $previos.ContainsKey($clave) -or ($ahora - $previos[$clave]).TotalMinutes -ge 15)) {
            $alertas += $texto; $previos[$clave] = $ahora
        }
    }
    ($previos.GetEnumerator() | ForEach-Object { "$($_.Key)|$($_.Value.ToString('s'))" }) | Set-Content $memo -Encoding ascii
    if ($alertas.Count) { ($alertas | ForEach-Object { "$($ahora.ToString('s')) $_" }) | Add-Content (Join-Path $d 'ALERTAS.txt') -Encoding utf8 }
}
if ($alertas.Count) {
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    $n = New-Object System.Windows.Forms.NotifyIcon
    $n.Icon = [System.Drawing.SystemIcons]::Warning
    $n.BalloonTipTitle = 'pBravoT: el Director esta perdiendo tiempo'
    $n.BalloonTipText = (($alertas | Select-Object -First 3) -join "`n") + "`nEscribele al Director en el chat."
    $n.Visible = $true
    $n.ShowBalloonTip(15000)
    Start-Sleep -Seconds 16
    $n.Dispose()
}