# pbravot-perfil.ps1 - Funciones del Metodo pBravoT (Modo PowerShell).
# Se carga desde $PROFILE (PowerShell 5.1 y 7) con:
#   . "$HOME\.claude\pbravot\pbravot-perfil.ps1"
# Las API keys NO viven en este archivo: se leen de la variable de entorno
# de usuario DEEPSEEK_API_KEY (la crea instalar-semilla.ps1).

function Get-PBravoTModelVars {
    @('ANTHROPIC_BASE_URL', 'ANTHROPIC_AUTH_TOKEN', 'ANTHROPIC_MODEL',
      'ANTHROPIC_DEFAULT_OPUS_MODEL', 'ANTHROPIC_DEFAULT_SONNET_MODEL',
      'ANTHROPIC_DEFAULT_HAIKU_MODEL', 'CLAUDE_CODE_SUBAGENT_MODEL',
      'CLAUDE_CODE_EFFORT_LEVEL')
}

function Clear-PBravoTModelEnv {
    foreach ($v in (Get-PBravoTModelVars)) { Remove-Item "Env:$v" -ErrorAction SilentlyContinue }
}

function Set-PBravoTDeepEnv {
    $key = $env:DEEPSEEK_API_KEY
    if (-not $key) { $key = [Environment]::GetEnvironmentVariable('DEEPSEEK_API_KEY', 'User') }
    if (-not $key) { throw 'Falta DEEPSEEK_API_KEY (variable de entorno de usuario). Ejecuta instalar-semilla.ps1.' }
    Clear-PBravoTModelEnv
    $env:ANTHROPIC_BASE_URL = 'https://api.deepseek.com/anthropic'
    $env:ANTHROPIC_AUTH_TOKEN = $key
    foreach ($v in 'ANTHROPIC_MODEL', 'ANTHROPIC_DEFAULT_OPUS_MODEL', 'ANTHROPIC_DEFAULT_SONNET_MODEL',
                   'ANTHROPIC_DEFAULT_HAIKU_MODEL', 'CLAUDE_CODE_SUBAGENT_MODEL') {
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

# Devuelve 'deep' (horario economico) o 'sonnet' (horario caro).
function Get-PBravoTProgramador {
    if (Test-DeepSeekPeak) { 'sonnet' } else { 'deep' }
}

# Programador DeepSeek, interactivo o con argumentos (ej: claude-deep -p "...")
function claude-deep {
    Set-PBravoTDeepEnv
    Write-Host '>>> pBravoT: Programador DeepSeek (deepseek-flash, effort low)' -ForegroundColor Cyan
    claude @args
}

# Programador Anthropic para horario caro de DeepSeek
function claude-sonnet {
    Clear-PBravoTModelEnv
    Write-Host '>>> pBravoT: Programador Sonnet 5.5 (effort low)' -ForegroundColor Yellow
    claude --model claude-sonnet-5-5 --effort low @args
}

# Claude de Anthropic sin ninguna variable de DeepSeek
function claude-orig {
    Clear-PBravoTModelEnv
    Write-Host '>>> pBravoT: Anthropic' -ForegroundColor Green
    claude @args
}
