# pbravot-cuenta.ps1 - Elige con que cuenta de Claude corre esta terminal (Director y Programadores).
# Uso:  . "$HOME\Documents\claude-multi-instance\bin\pbravot-cuenta.ps1"
#       claude-cuenta 1|2|3|4    (1 = Principal, 2 = Cuenta2, 3 = Cuenta3, 4 = Cuenta4)
#       claude-cuenta            (muestra la cuenta activa)
# Efecto: fija CLAUDE_CONFIG_DIR solo en esta terminal. claude-sonnet, claude-orig, deep.ps1, qa.ps1 y
# verificar.ps1 heredan esa variable, asi que el Programador Sonnet usa la cuenta elegida.
# DeepSeek no usa cuenta de Claude (usa su API key); solo toma las reglas de la carpeta de config.
# Primera vez por cuenta: claude-cuenta N ; claude ; /login  (con esa cuenta de Google/Claude)

$script:PBravoTCuentas = @{
    '1' = @{ Nombre = 'Principal'; Dir = '' }
    '2' = @{ Nombre = 'Cuenta2';   Dir = (Join-Path $HOME '.claude-pablo-cuenta2') }
    '3' = @{ Nombre = 'Cuenta3';   Dir = (Join-Path $HOME '.claude-pablo-cuenta3') }
    '4' = @{ Nombre = 'Cuenta4';   Dir = (Join-Path $HOME '.claude-pablo-cuenta4') }
}

function Initialize-PBravoTCuentaDir {
    param([string]$Dir)
    New-Item -ItemType Directory -Force -Path $Dir | Out-Null
    $base = Join-Path $HOME '.claude'
    # Reglas: CLAUDE.md propio que importa el global (no se desactualiza).
    $md = Join-Path $Dir 'CLAUDE.md'
    if (-not (Test-Path $md)) {
        $imp = '@' + ($base -replace '\\', '/') + '/CLAUDE.md'
        [IO.File]::WriteAllText($md, "# Reglas globales pBravoT (importadas del perfil principal)`r`n$imp`r`n")
    }
    # Skills: union (junction) a las del perfil principal.
    $sk = Join-Path $Dir 'skills'
    if (-not (Test-Path $sk) -and (Test-Path (Join-Path $base 'skills'))) {
        New-Item -ItemType Junction -Path $sk -Target (Join-Path $base 'skills') | Out-Null
    }
    # settings.json: copia inicial (permisos, hooks). No se pisa si ya existe.
    $st = Join-Path $Dir 'settings.json'
    if (-not (Test-Path $st) -and (Test-Path (Join-Path $base 'settings.json'))) {
        Copy-Item (Join-Path $base 'settings.json') $st
    }
}

function claude-cuenta {
    param([ValidateSet('1', '2', '3', '4')][string]$N)
    if (-not $N) {
        $d = $env:CLAUDE_CONFIG_DIR
        if (-not $d) { Write-Host 'Cuenta activa: 1 (Principal)'; return }
        foreach ($k in '2', '3', '4') { if ($script:PBravoTCuentas[$k].Dir -eq $d) { Write-Host "Cuenta activa: $k ($($script:PBravoTCuentas[$k].Nombre))"; return } }
        Write-Host "Cuenta activa: personalizada ($d)"; return
    }
    $c = $script:PBravoTCuentas[$N]
    if ($c.Dir) { Initialize-PBravoTCuentaDir $c.Dir; $env:CLAUDE_CONFIG_DIR = $c.Dir }
    else { Remove-Item Env:CLAUDE_CONFIG_DIR -ErrorAction SilentlyContinue }
    Write-Host ">>> pBravoT: esta terminal usa la cuenta $N ($($c.Nombre))" -ForegroundColor Magenta
}