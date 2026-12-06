$ErrorActionPreference='Stop'
try {
    $pkg=Get-AppxPackage -Name Claude -ErrorAction Stop | Sort-Object Version -Descending | Select-Object -First 1
    if(-not $pkg){throw 'Instala primero Claude Desktop oficial.'}
    $dest=Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'claude-multi-instance'
    if($dest.Contains('"')){throw 'Ruta de instalacion no admitida.'}
    New-Item -ItemType Directory -Path $dest -Force | Out-Null
    $bin=Join-Path $dest 'bin'
    New-Item -ItemType Directory -Path $bin -Force | Out-Null
    foreach($f in @('Launch.ps1','Route.ps1','Vigia.ps1','Remove-Shortcuts.ps1')){Copy-Item -LiteralPath (Join-Path $PSScriptRoot $f) -Destination (Join-Path $bin $f) -Force}
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'LEEME.md') -Destination (Join-Path $dest 'LEEME.md') -Force
    $main=Join-Path $env:LOCALAPPDATA ('Claude-Data\'+$pkg.PackageFamilyName.ToLowerInvariant())
    if(-not (Test-Path -LiteralPath $main)){$main=Join-Path $env:LOCALAPPDATA ('Packages\'+$pkg.PackageFamilyName+'\LocalCache\Roaming\Claude')}
    if(-not (Test-Path -LiteralPath $main)){$main=Join-Path $env:APPDATA 'Claude'}
    $backup=Join-Path $dest ('backup\'+(Get-Date -Format 'yyyyMMdd-HHmmss'))
    New-Item -ItemType Directory -Path $backup -Force | Out-Null
    # Local backups only: these JSON files may contain MCP credentials.
    foreach($name in @('claude_desktop_config.json','config.json')){
        $source=Join-Path $main $name
        if(Test-Path -LiteralPath $source){Copy-Item -LiteralPath $source -Destination $backup}
    }
    $profiles=[ordered]@{Principal=@{dataDir=$main;configDir=''}}
    foreach($p in @('Cuenta2','Cuenta3','Cuenta4')){
        $data=Join-Path $env:APPDATA ('Claude-Pablo-'+$p)
        $code=Join-Path $env:USERPROFILE ('.claude-pablo-'+$p.ToLowerInvariant())
        New-Item -ItemType Directory -Path $data -Force | Out-Null
        New-Item -ItemType Directory -Path $code -Force | Out-Null
        # Fresh MCP configuration: no automatic duplication of keys or servers.
        $mcp=Join-Path $data 'claude_desktop_config.json'
        if(-not (Test-Path -LiteralPath $mcp)){'{"mcpServers":{}}' | Set-Content -LiteralPath $mcp -Encoding UTF8}
        $profiles[$p]=@{dataDir=$data;configDir=$code}
    }
    @{version=$pkg.Version.ToString();profiles=$profiles} | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $bin 'profiles.json') -Encoding UTF8
    $ps=Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $conhost=Join-Path $env:WINDIR 'System32\conhost.exe'
    $wsh=New-Object -ComObject WScript.Shell
    $desktop=[Environment]::GetFolderPath('Desktop')
    $links=@()
    foreach($p in @('Principal','Cuenta2','Cuenta3','Cuenta4')){
        foreach($login in @($false,$true)){
            $suffix=if($login){' - Iniciar sesion'}else{''}
            $link=Join-Path $desktop ('Claude - '+$p+$suffix+'.lnk')
            # Preserve any pre-existing shortcut before replacing it.
            if(Test-Path -LiteralPath $link){Copy-Item -LiteralPath $link -Destination $backup}
            $sc=$wsh.CreateShortcut($link)
            $sc.TargetPath=$ps
            $sc.Arguments='-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "'+(Join-Path $bin 'Launch.ps1')+'" -Profile '+$p
            if($login){$sc.Arguments+=' -Login'}
            $sc.WindowStyle=7
            $sc.WorkingDirectory=$bin
            $sc.Description='Claude Desktop: '+$p
            $sc.IconLocation=(Join-Path $pkg.InstallLocation 'app\Claude.exe')+',0'
            $sc.Save()
            $links+=$link
        }
    }
    $links | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $bin 'shortcuts.json') -Encoding UTF8
    # Register a new selectable handler. Do not overwrite Claude or UserChoice.
    $key='HKCU:\Software\Classes\PabloClaudeMulti.claude'
    New-Item -Path ($key+'\shell\open\command') -Force | Out-Null
    Set-Item -LiteralPath $key -Value 'URL:Claude multi-instancia Pablo'
    New-ItemProperty -LiteralPath $key -Name 'URL Protocol' -Value '' -Force | Out-Null
    Set-Item -LiteralPath ($key+'\shell\open\command') -Value ('"'+$conhost+'" --headless "'+$ps+'" -NoProfile -ExecutionPolicy Bypass -File "'+(Join-Path $bin 'Route.ps1')+'" -Url "%1"')
    $cap='HKCU:\Software\PabloClaudeMulti\Capabilities'
    New-Item -Path ($cap+'\URLAssociations') -Force | Out-Null
    New-ItemProperty -LiteralPath $cap -Name 'ApplicationName' -Value 'Claude multi-instancia Pablo' -Force | Out-Null
    New-ItemProperty -LiteralPath ($cap+'\URLAssociations') -Name 'claude' -Value 'PabloClaudeMulti.claude' -Force | Out-Null
    New-Item -Path 'HKCU:\Software\RegisteredApplications' -Force | Out-Null
    New-ItemProperty -LiteralPath 'HKCU:\Software\RegisteredApplications' -Name 'PabloClaudeMulti' -Value 'Software\PabloClaudeMulti\Capabilities' -Force | Out-Null
    Write-Host 'Preparado. Falta seleccionar el controlador CLAUDE en Aplicaciones predeterminadas y verificar las tres ventanas. Lee LEEME.md.'
    Start-Process -FilePath 'notepad.exe' -ArgumentList ('"'+(Join-Path $dest 'LEEME.md')+'"')
} catch {Write-Host ('No se completo la instalacion: '+$_.Exception.Message) -ForegroundColor Red; exit 1}
