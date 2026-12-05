$ErrorActionPreference='Stop'
$desktop=[IO.Path]::GetFullPath([Environment]::GetFolderPath('Desktop'))
foreach($p in @('Principal','Cuenta2','Cuenta3','Cuenta4')){
    foreach($suffix in @('',' - Iniciar sesion')){
        $link=[IO.Path]::GetFullPath((Join-Path $desktop ('Claude - '+$p+$suffix+'.lnk')))
        if([IO.Path]::GetDirectoryName($link) -ne $desktop){throw 'Ruta fuera del escritorio.'}
        if(Test-Path -LiteralPath $link){
            # Remove only a shortcut still pointing to this installation.
            $sc=(New-Object -ComObject WScript.Shell).CreateShortcut($link)
            if($sc.Arguments.Contains((Join-Path $PSScriptRoot 'Launch.ps1'))){Remove-Item -LiteralPath $link}
        }
    }
}
# Stop this installation's vigia and remove its state and log.
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like '*Vigia.ps1*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Remove-Item -LiteralPath (Join-Path $PSScriptRoot 'vigia-estado.json') -Force -ErrorAction SilentlyContinue
Remove-Item -LiteralPath (Join-Path (Split-Path $PSScriptRoot -Parent) 'vigia.log') -Force -ErrorAction SilentlyContinue
Write-Host 'Accesos eliminados. Datos y sesiones conservados. Vigia detenido. Selecciona Claude como controlador CLAUDE en Aplicaciones predeterminadas.'
