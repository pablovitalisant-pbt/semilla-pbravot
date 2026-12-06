param([ValidateSet('Principal','Cuenta2','Cuenta3','Cuenta4')][string]$Profile='Principal',[string]$Url,[switch]$Login)
$ErrorActionPreference='Stop'
try {
    $cfg=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'profiles.json') -Raw | ConvertFrom-Json
    $entry=$cfg.profiles.$Profile
    if(-not $entry){throw 'Perfil no configurado.'}
    if($Url -and ($Url -notmatch '^claude://' -or $Url -match '["\r\n\x00]')){throw 'Enlace de Claude no valido.'}
    $pkg=Get-AppxPackage -Name Claude -ErrorAction Stop | Sort-Object Version -Descending | Select-Object -First 1
    if(-not $pkg){throw 'No se encontro el paquete oficial Claude.'}
    $exe=Join-Path $pkg.InstallLocation 'app\Claude.exe'
    if(-not (Test-Path -LiteralPath $exe)){throw 'No se encontro el ejecutable oficial.'}
    if($Login){
        # Explicit target, valid for ten minutes. Never record callback URLs.
        @{profile=$Profile;expires=(Get-Date).ToUniversalTime().AddMinutes(10).ToString('o')} | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $PSScriptRoot 'login-target.json') -Encoding UTF8
    }
    $launchArgs=@()
    if($Profile -ne 'Principal'){
        New-Item -ItemType Directory -Path $entry.dataDir -Force | Out-Null
        New-Item -ItemType Directory -Path $entry.configDir -Force | Out-Null
        $env:CLAUDE_CONFIG_DIR=$entry.configDir
        $launchArgs+=('--user-data-dir="{0}"' -f $entry.dataDir)
    }
    if($Url){$launchArgs+=('"{0}"' -f $Url)}
    if($launchArgs.Count){Start-Process -FilePath $exe -ArgumentList ($launchArgs -join ' ')}
    else {
        # Keep the primary app's MSIX identity and its official data-path behavior.
        Start-Process -FilePath (Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\claude-desktop.exe')
    }
    # Reopens secondary instances after an app update. Never block this launch.
    try {Start-Process -FilePath (Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe') -ArgumentList ('-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "{0}"' -f (Join-Path $PSScriptRoot 'Vigia.ps1')) -WindowStyle Hidden -ErrorAction Stop} catch {}
} catch {
    Add-Type -AssemblyName PresentationFramework
    [System.Windows.MessageBox]::Show($_.Exception.Message,'Claude multi-instancia') | Out-Null
    exit 1
}
