# pbravot-perfil.ps1 - Funciones del Metodo pBravoT (Modo PowerShell).
# Se carga desde $PROFILE (PowerShell 5.1 y 7) con:
#   . "$HOME\.claude\pbravot\pbravot-perfil.ps1"
#
# Secretos (API keys): NUNCA en archivos de texto ni en variables de entorno globales.
# Se guardan cifrados con DPAPI de Windows (solo este usuario en este equipo puede leerlos):
#   %LOCALAPPDATA%\pbravot\secrets\<NOMBRE>.dpapi
# Guardar o cambiar una key:  Set-PBravoTSecret DEEPSEEK_API_KEY
# La key solo se descifra al lanzar al Programador y solo vive en ese proceso.

function Get-PBravoTSecretPath {
    param([Parameter(Mandatory = $true)][string]$Name)
    Join-Path $env:LOCALAPPDATA "pbravot\secrets\$Name.dpapi"
}

function Test-PBravoTSecret {
    param([Parameter(Mandatory = $true)][string]$Name)
    Test-Path (Get-PBravoTSecretPath $Name)
}

# DPAPI via .NET (ProtectedData, alcance CurrentUser). No usa ConvertTo/From-SecureString:
# esos cmdlets fallan en powershell.exe 5.1 lanzado desde PowerShell 7 (PSModulePath mezclado).
function Initialize-PBravoTDpapi {
    if (-not ('System.Security.Cryptography.ProtectedData' -as [type])) {
        Add-Type -AssemblyName System.Security -ErrorAction SilentlyContinue
    }
}

function Set-PBravoTSecret {
    param([Parameter(Mandatory = $true)][string]$Name, [Security.SecureString]$Value)
    if (-not $Value) { $Value = Read-Host "Valor para $Name" -AsSecureString }
    if ($Value.Length -eq 0) { throw "Valor vacio para $Name" }
    $b = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($Value)
    try { $plain = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($b) }
    finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($b) }
    Set-PBravoTSecretText $Name $plain
}

# Guarda un secreto ya en texto. Mismo cifrado y ruta que Set-PBravoTSecret.
function Set-PBravoTSecretText {
    param([Parameter(Mandatory = $true)][string]$Name, [string]$Value)
    if (-not $Value) { throw "Valor vacio para $Name" }
    Initialize-PBravoTDpapi
    $enc = [Security.Cryptography.ProtectedData]::Protect([Text.Encoding]::UTF8.GetBytes($Value), $null,
        [Security.Cryptography.DataProtectionScope]::CurrentUser)
    $p = Get-PBravoTSecretPath $Name
    New-Item -ItemType Directory -Force -Path (Split-Path $p) | Out-Null
    [IO.File]::WriteAllText($p, [Convert]::ToBase64String($enc))
}

function Get-PBravoTSecret {
    param([Parameter(Mandatory = $true)][string]$Name)
    $p = Get-PBravoTSecretPath $Name
    if (-not (Test-Path $p)) { return $null }
    Initialize-PBravoTDpapi
    $dec = [Security.Cryptography.ProtectedData]::Unprotect([Convert]::FromBase64String([IO.File]::ReadAllText($p).Trim()),
        $null, [Security.Cryptography.DataProtectionScope]::CurrentUser)
    [Text.Encoding]::UTF8.GetString($dec)
}

# Convierte texto a SecureString sin depender de ConvertTo-SecureString
function ConvertTo-PBravoTSecure {
    param([Parameter(Mandatory = $true)][string]$Text)
    $s = New-Object Security.SecureString
    foreach ($c in $Text.ToCharArray()) { $s.AppendChar($c) }
    $s.MakeReadOnly(); $s
}
function Get-PBravoTModelVars {
    @('ANTHROPIC_BASE_URL', 'ANTHROPIC_AUTH_TOKEN', 'ANTHROPIC_MODEL',
      'ANTHROPIC_DEFAULT_OPUS_MODEL', 'ANTHROPIC_DEFAULT_SONNET_MODEL',
      'ANTHROPIC_DEFAULT_HAIKU_MODEL', 'CLAUDE_CODE_SUBAGENT_MODEL',
      'CLAUDE_CODE_EFFORT_LEVEL')
}

function Clear-PBravoTModelEnv {
    foreach ($v in (Get-PBravoTModelVars)) { Remove-Item "Env:$v" -ErrorAction SilentlyContinue }
}

# Nombre del secreto DPAPI con la key de DeepSeek. Por defecto la compartida (DEEPSEEK_API_KEY);
# si PBRAVOT_DEEPSEEK_SECRET esta definida en el proceso, se usa esa (key propia de un proyecto).
function Get-PBravoTDeepSecretName {
    if ($env:PBRAVOT_DEEPSEEK_SECRET) { $env:PBRAVOT_DEEPSEEK_SECRET } else { 'DEEPSEEK_API_KEY' }
}

function Set-PBravoTDeepEnv {
    $nombreKey = Get-PBravoTDeepSecretName
    $key = Get-PBravoTSecret $nombreKey
    if (-not $key) { throw "Falta la key de DeepSeek. Guardala con: Set-PBravoTSecret $nombreKey" }
    Clear-PBravoTModelEnv
    # Heredada de la app de escritorio de Claude: con ella, claude usa el OAuth de Anthropic en
    # vez de ANTHROPIC_AUTH_TOKEN (401 en DeepSeek). No va en Get-PBravoTModelVars porque el modo
    # sonnet debe conservarla.
    Remove-Item Env:CLAUDE_CODE_ENTRYPOINT -ErrorAction SilentlyContinue
    $env:ANTHROPIC_BASE_URL = 'https://api.deepseek.com/anthropic'
    $env:ANTHROPIC_AUTH_TOKEN = $key
    foreach ($v in (Get-PBravoTModelVars)) {
        if ($v -in 'ANTHROPIC_BASE_URL', 'ANTHROPIC_AUTH_TOKEN', 'CLAUDE_CODE_EFFORT_LEVEL') { continue }
        Set-Item "Env:$v" 'deepseek-flash'
    }
    $env:CLAUDE_CODE_EFFORT_LEVEL = 'low'
}

# Horario caro de DeepSeek: 01:00-04:00 y 06:00-10:00 UTC, lunes a viernes.
# Todo lo demas (incluido fin de semana) es horario economico.
function Test-DeepSeekPeak {
    param([datetime]$Utc = (Get-Date).ToUniversalTime())
    $dow = [int]$Utc.DayOfWeek
    if ($dow -eq 0 -or $dow -eq 6) { return $false }
    $h = $Utc.Hour
    return (($h -ge 1 -and $h -lt 4) -or ($h -ge 6 -and $h -lt 10))
}

# Devuelve 'deep' (horario economico) o 'sonnet' (horario caro, o si no hay key de DeepSeek guardada).
function Get-PBravoTProgramador {
    if ((Test-DeepSeekPeak) -or -not (Test-PBravoTSecret (Get-PBravoTDeepSecretName))) { 'sonnet' } else { 'deep' }
}

# Ejecuta claude con el entorno del programador elegido. Interno: los comandos publicos
# claude-deep, claude-sonnet y claude-orig conservan su nombre, mensaje y color.
function Invoke-PBravoTClaude {
    param([string]$Mensaje, [string]$Color, [object[]]$Argumentos, [switch]$Deep, [switch]$LimpiarAlSalir)
    if ($Deep) { Set-PBravoTDeepEnv } else { Clear-PBravoTModelEnv }
    Write-Host $Mensaje -ForegroundColor $Color
    try { claude @Argumentos } finally { if ($LimpiarAlSalir) { Clear-PBravoTModelEnv } }
}

# Programador DeepSeek, interactivo o con argumentos (ej: claude-deep -p "...").
# Al salir limpia las variables: la key no queda viva en esta terminal.
function claude-deep {
    Invoke-PBravoTClaude '>>> pBravoT: Programador DeepSeek (deepseek-flash, effort low)' Cyan $args -Deep -LimpiarAlSalir
}

# Programador Anthropic para horario caro de DeepSeek
function claude-sonnet {
    Invoke-PBravoTClaude '>>> pBravoT: Programador Sonnet 5.5 (effort low)' Yellow (@('--model', 'claude-sonnet-5-5', '--effort', 'low') + $args)
}

# Claude de Anthropic sin ninguna variable de DeepSeek
function claude-orig {
    Invoke-PBravoTClaude '>>> pBravoT: Anthropic' Green $args
}
