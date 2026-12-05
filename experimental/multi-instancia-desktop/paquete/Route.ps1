param([string]$Url)
$ErrorActionPreference='Stop'
# Reject malformed input without saving or displaying authentication data.
if(-not $Url -or $Url -notmatch '^claude://' -or $Url -match '["\r\n\x00]'){exit 1}
$profile='Principal'
$marker=Join-Path $PSScriptRoot 'login-target.json'
if(Test-Path -LiteralPath $marker){
    try {
        $target=Get-Content -LiteralPath $marker -Raw | ConvertFrom-Json
        if($target.profile){
            if($target.profile -notin @('Principal','Cuenta2','Cuenta3','Cuenta4')){exit 1}
            if([datetime]::Parse($target.expires).ToUniversalTime() -le (Get-Date).ToUniversalTime()){exit 1}
            $profile=$target.profile
        }
    } catch {exit 1}
    # Consume before dispatch. A callback cannot leave a sticky routing marker.
    Set-Content -LiteralPath $marker -Value '{}' -Encoding UTF8
}
& (Join-Path $PSScriptRoot 'Launch.ps1') -Profile $profile -Url $Url
