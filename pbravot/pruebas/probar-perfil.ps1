# probar-perfil.ps1 - Pruebas de pbravot/pbravot-perfil.ps1 (secretos DPAPI y comandos del Programador).
# NUNCA toca los secretos reales: $env:LOCALAPPDATA se redirige a una carpeta temporal y se
# restaura en finally; las variables ANTHROPIC_*/CLAUDE_CODE_* del proceso y CLAUDE_CODE_ENTRYPOINT
# se guardan y se restauran igual. Codigo 0 si todos pasan.
$ErrorActionPreference = 'Stop'
$dir = Split-Path $PSScriptRoot -Parent
$perfil = Join-Path $dir 'pbravot-perfil.ps1'
$script:fallas = 0
$varsModelo = @('ANTHROPIC_BASE_URL', 'ANTHROPIC_AUTH_TOKEN', 'ANTHROPIC_MODEL',
    'ANTHROPIC_DEFAULT_OPUS_MODEL', 'ANTHROPIC_DEFAULT_SONNET_MODEL',
    'ANTHROPIC_DEFAULT_HAIKU_MODEL', 'CLAUDE_CODE_SUBAGENT_MODEL', 'CLAUDE_CODE_EFFORT_LEVEL')

function Probar {
    param([int]$N, [string]$Nombre, [scriptblock]$Cuerpo)
    try {
        if (& $Cuerpo) { "caso ${N}: $Nombre OK" }
        else { "caso ${N}: $Nombre FALLA"; $script:fallas++ }
    } catch {
        "caso ${N}: $Nombre FALLA ($($_.Exception.Message))"; $script:fallas++
    }
}

$locOld = [Environment]::GetEnvironmentVariable('LOCALAPPDATA', 'Process')
$envOld = @{}
foreach ($v in $varsModelo) { $envOld[$v] = [Environment]::GetEnvironmentVariable($v, 'Process') }
$envOld['CLAUDE_CODE_ENTRYPOINT'] = [Environment]::GetEnvironmentVariable('CLAUDE_CODE_ENTRYPOINT', 'Process')
$tmp = Join-Path $env:TEMP ('pp-' + [guid]::NewGuid().ToString('N'))
try {
    New-Item -ItemType Directory -Force -Path $tmp | Out-Null
    [Environment]::SetEnvironmentVariable('LOCALAPPDATA', $tmp, 'Process')
    . $perfil

    Probar 1 'Set-PBravoTSecretText guarda cifrado y Get-PBravoTSecret lo lee' {
        Set-PBravoTSecretText 'PRUEBA_PT_S3' 'valor secreto 123'
        $p = Get-PBravoTSecretPath 'PRUEBA_PT_S3'
        $raw = [IO.File]::ReadAllText($p)
        (Get-PBravoTSecret 'PRUEBA_PT_S3') -eq 'valor secreto 123' -and (Test-Path $p) -and
            ($raw -match '^[A-Za-z0-9+/=]+$') -and ($raw -notmatch 'valor secreto')
    }

    Probar 2 'Set-PBravoTSecretText con valor vacio falla y no escribe archivo' {
        $p = Get-PBravoTSecretPath 'PRUEBA_PT_S3_VACIO'
        $msg = ''
        try { Set-PBravoTSecretText 'PRUEBA_PT_S3_VACIO' '' } catch { $msg = $_.Exception.Message }
        ($msg -eq 'Valor vacio para PRUEBA_PT_S3_VACIO') -and (-not (Test-Path $p))
    }

    Probar 3 'Set-PBravoTSecret sigue guardando desde SecureString' {
        Set-PBravoTSecret 'PRUEBA_PT_S3_SS' (ConvertTo-PBravoTSecure 'otro valor')
        (Get-PBravoTSecret 'PRUEBA_PT_S3_SS') -eq 'otro valor'
    }

    Probar 4 'Set-PBravoTDeepEnv fija las 8 variables con los valores de hoy' {
        Set-PBravoTSecret 'DEEPSEEK_API_KEY' (ConvertTo-PBravoTSecure 'k-123')
        Set-PBravoTDeepEnv
        $e = @{}; foreach ($v in $varsModelo) { $e[$v] = [Environment]::GetEnvironmentVariable($v, 'Process') }
        $ok = ($e['ANTHROPIC_BASE_URL'] -eq 'https://api.deepseek.com/anthropic') -and
            ($e['ANTHROPIC_AUTH_TOKEN'] -eq 'k-123') -and ($e['CLAUDE_CODE_EFFORT_LEVEL'] -eq 'low')
        foreach ($v in 'ANTHROPIC_MODEL', 'ANTHROPIC_DEFAULT_OPUS_MODEL', 'ANTHROPIC_DEFAULT_SONNET_MODEL',
            'ANTHROPIC_DEFAULT_HAIKU_MODEL', 'CLAUDE_CODE_SUBAGENT_MODEL') {
            if ($e[$v] -ne 'deepseek-flash') { $ok = $false }
        }
        $ok
    }

    function claude {
        $script:captura = [pscustomobject]@{ Args = @($args); Entorno = @{} }
        foreach ($v in (Get-PBravoTModelVars)) { $script:captura.Entorno[$v] = [Environment]::GetEnvironmentVariable($v, 'Process') }
    }
    function Write-Host {
        param([Parameter(Position = 0)]$Object, $ForegroundColor)
        $script:hist += [pscustomobject]@{ Texto = [string]$Object; Color = [string]$ForegroundColor }
    }

    Probar 5 'claude-deep: mensaje, color, argumentos, entorno DeepSeek y limpieza al salir' {
        $script:captura = $null; $script:hist = @()
        Set-PBravoTSecret 'DEEPSEEK_API_KEY' (ConvertTo-PBravoTSecure 'k-123')
        claude-deep '--foo'
        $c = $script:captura; $h = @($script:hist)[0]
        $ok = [bool]$c -and ((@($c.Args) -join '|') -eq '--foo') -and
            ($c.Entorno['ANTHROPIC_AUTH_TOKEN'] -eq 'k-123') -and ($c.Entorno['ANTHROPIC_MODEL'] -eq 'deepseek-flash') -and
            ($h.Texto -eq '>>> pBravoT: Programador DeepSeek (deepseek-flash, effort low)') -and ($h.Color -eq 'Cyan')
        foreach ($v in $varsModelo) { if ($null -ne [Environment]::GetEnvironmentVariable($v, 'Process')) { $ok = $false } }
        $ok
    }

    Probar 6 'claude-sonnet: argumentos exactos, entorno limpio y mensaje' {
        $script:captura = $null; $script:hist = @()
        claude-sonnet 'x'
        $c = $script:captura; $h = @($script:hist)[0]
        $ok = [bool]$c -and ((@($c.Args) -join '|') -eq '--model|claude-sonnet-5-5|--effort|low|x') -and
            ($h.Texto -eq '>>> pBravoT: Programador Sonnet 5.5 (effort low)') -and ($h.Color -eq 'Yellow')
        foreach ($v in $varsModelo) { if ($null -ne [Environment]::GetEnvironmentVariable($v, 'Process')) { $ok = $false } }
        $ok
    }

    Probar 7 'claude-orig: argumentos, entorno limpio y mensaje' {
        $script:captura = $null; $script:hist = @()
        claude-orig 'a' 'b'
        $c = $script:captura; $h = @($script:hist)[0]
        $ok = [bool]$c -and ((@($c.Args) -join '|') -eq 'a|b') -and
            ($h.Texto -eq '>>> pBravoT: Anthropic') -and ($h.Color -eq 'Green')
        foreach ($v in $varsModelo) { if ($null -ne [Environment]::GetEnvironmentVariable($v, 'Process')) { $ok = $false } }
        $ok
    }

    Probar 8 'claude-deep sin key falla con el mensaje exacto y no lanza claude' {
        Remove-Item (Get-PBravoTSecretPath 'DEEPSEEK_API_KEY') -Force -ErrorAction SilentlyContinue
        $script:captura = $null; $script:hist = @()
        $msg = ''
        try { claude-deep '--foo' } catch { $msg = $_.Exception.Message }
        ($msg -eq 'Falta la key de DeepSeek. Guardala con: Set-PBravoTSecret DEEPSEEK_API_KEY') -and
            (-not $script:captura) -and (@($script:hist).Count -eq 0)
    }

    Remove-Item function:claude -ErrorAction SilentlyContinue
    Remove-Item function:Write-Host -ErrorAction SilentlyContinue

    Probar 9 'qa-prod y qa-prod-sesion usan el setter unico (sin DPAPI inline)' {
        $qp = [IO.File]::ReadAllText((Join-Path $dir 'qa-prod.ps1'))
        $qs = [IO.File]::ReadAllText((Join-Path $dir 'qa-prod-sesion.ps1'))
        ($qp -notmatch 'ProtectedData\]::Protect') -and ($qs -notmatch 'ProtectedData\]::Protect') -and
            ($qp -match 'Set-PBravoTSecretText') -and ($qs -match 'Set-PBravoTSecretText') -and
            ($qs -match "Join-Path \`$PSScriptRoot 'pbravot-perfil\.ps1'")
    }

    Probar 10 'Set-PBravoTDeepEnv quita CLAUDE_CODE_ENTRYPOINT heredada de la app de escritorio' {
        $env:CLAUDE_CODE_ENTRYPOINT = 'claude-desktop'
        Set-PBravoTSecret 'DEEPSEEK_API_KEY' (ConvertTo-PBravoTSecure 'k-123')
        Set-PBravoTDeepEnv
        ($null -eq [Environment]::GetEnvironmentVariable('CLAUDE_CODE_ENTRYPOINT', 'Process')) -and
            ($env:ANTHROPIC_AUTH_TOKEN -eq 'k-123')
    }
} finally {
    foreach ($v in $varsModelo) { [Environment]::SetEnvironmentVariable($v, $envOld[$v], 'Process') }
    [Environment]::SetEnvironmentVariable('CLAUDE_CODE_ENTRYPOINT', $envOld['CLAUDE_CODE_ENTRYPOINT'], 'Process')
    [Environment]::SetEnvironmentVariable('LOCALAPPDATA', $locOld, 'Process')
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}

if ($script:fallas -eq 0) { 'RESULTADO: perfil OK 10/10'; exit 0 }
"RESULTADO: perfil FALLA $($script:fallas)/10"
exit 1
