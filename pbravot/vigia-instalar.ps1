# vigia-instalar.ps1 - Registra la tarea programada "pBravoT vigia esperas" (cada 2 min, usuario actual,
# solo con sesion iniciada para poder mostrar el aviso). Idempotente. Para quitarla:
#   Unregister-ScheduledTask -TaskName 'pBravoT vigia esperas' -Confirm:$false
$script = Join-Path $PSScriptRoot 'vigia-esperas.ps1'
$accion = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$script`""
$disparo = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 2)
$ajustes = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -MultipleInstances IgnoreNew -ExecutionTimeLimit (New-TimeSpan -Minutes 1)
Register-ScheduledTask -TaskName 'pBravoT vigia esperas' -Action $accion -Trigger $disparo -Settings $ajustes -Description 'Metodo pBravoT: avisa si el Director deja tareas sin recordatorio o sin revisar.' -Force | Out-Null
"vigia instalado: cada 2 min -> $script"