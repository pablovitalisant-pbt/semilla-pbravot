# pbravot-comun.ps1 - Helpers compartidos por los scripts del Modo PowerShell (Metodo pBravoT).
# Se carga con dot-source: . (Join-Path $PSScriptRoot 'pbravot-comun.ps1')
# Al cargar solo define funciones: no lee archivos ni lanza procesos.

# Carpeta de este archivo (la de los scripts instalados en ~/.claude/pbravot/).
$script:PBravoTDir = $PSScriptRoot

# Version de Playwright MCP fijada en playwright-mcp.txt (primera linea, sin espacios).
function Get-PBravoTPlaywrightVersion {
    param([string]$Archivo = (Join-Path $script:PBravoTDir 'playwright-mcp.txt'))
    (Get-Content $Archivo -TotalCount 1).Trim()
}

# Descubre playwright-core de la version fijada bajo el cache de npx.
function Get-PBravoTPlaywright {
    param(
        [string]$Archivo = (Join-Path $script:PBravoTDir 'playwright-mcp.txt'),
        [string]$RaizNpx = (Join-Path $env:LOCALAPPDATA 'npm-cache\_npx')
    )
    $ver = Get-PBravoTPlaywrightVersion -Archivo $Archivo
    $pkg = Get-ChildItem $RaizNpx -Recurse -Depth 4 -Filter package.json -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -match '\\@playwright\\mcp\\package\.json$' -and (Get-Content $_.FullName -Raw) -match ('"version":\s*"' + [regex]::Escape($ver) + '"') } |
        Select-Object -First 1
    $core = if ($pkg) { Join-Path (Split-Path (Split-Path (Split-Path $pkg.FullName))) 'playwright-core' } else { '' }
    [pscustomobject]@{ Version = $ver; Core = $core; FaltaCore = 'no encuentro playwright-core (ejecutar instalar-semilla.ps1)' }
}

# Canal del navegador del sistema: Chrome si existe alguna de sus rutas, si no Edge.
function Get-PBravoTNavegador {
    param([string[]]$Rutas = @(
        "$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
        "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
        "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe"))
    foreach ($r in $Rutas) { if (Test-Path $r) { return 'chrome' } }
    'msedge'
}

# Argumentos de un relanzado -Detach (los mismos que construye hoy cada script).
function Get-PBravoTDetachArgs {
    param([Parameter(Mandatory = $true)][string]$Script, [string]$Argumentos)
    $a = "-NoLogo -NoProfile -ExecutionPolicy Bypass -File `"$Script`""
    if ($Argumentos) { $a += ' ' + $Argumentos }
    $a
}

# Relanza el script oculto y vuelve al instante.
function Start-PBravoTDetach {
    param([Parameter(Mandatory = $true)][string]$Script, [string]$Argumentos)
    Start-Process powershell.exe -ArgumentList (Get-PBravoTDetachArgs -Script $Script -Argumentos $Argumentos) -WindowStyle Hidden | Out-Null
}

# Lee y combina los .env del repo (el primero que define la variable gana).
# Compartido por qa-env-prueba.ps1 y qa-entorno.ps1.
function Read-PBravoTEnvArchivos {
    param([Parameter(Mandatory = $true)][string]$Repo, $Cfg)
    $vals = @{}
    $archivos = @('.env.local', '.env')
    if ($Cfg -and $Cfg.envArchivos) { $archivos = @($Cfg.envArchivos) }
    foreach ($a in $archivos) {
        $p = Join-Path $Repo $a; if (-not (Test-Path $p)) { continue }
        foreach ($l in [IO.File]::ReadAllLines($p)) {
            $t = $l.Trim(); if ($t -eq '' -or $t.StartsWith('#')) { continue }
            $i = $t.IndexOf('='); if ($i -lt 1) { continue }
            $k = $t.Substring(0, $i).Trim()
            if (-not $vals.ContainsKey($k)) { $vals[$k] = $t.Substring($i + 1).Trim().Trim('"').Trim("'") }
        }
    }
    $vals
}

# --- Rutas, prompt, entorno, esperas y salidas de un Programador headless ---
# (deep.ps1 y codex.ps1 comparten esto; la salida observable no cambia).

# Resuelve carpetas y rutas de _dt, exige el prompt y borra las 5 salidas viejas del Name.
function Initialize-PBravoTRutas {
    param(
        [Parameter(Mandatory = $true)][string]$Repo,
        [Parameter(Mandatory = $true)][string]$Name,
        [string]$DtDir = ''
    )
    $Repo = (Resolve-Path $Repo).Path
    if ($DtDir -eq '') { $DtDir = Join-Path (Split-Path $Repo -Parent) '_dt' }
    $promptDir = Join-Path $DtDir 'prompts'
    $logDir = Join-Path $DtDir 'logs'
    New-Item -ItemType Directory -Force -Path $promptDir, $logDir | Out-Null
    $promptFile = Join-Path $promptDir "$Name.md"
    if (-not (Test-Path $promptFile)) { throw "No existe el prompt: $promptFile" }
    $out = Join-Path $logDir "$Name.json"
    $md = Join-Path $logDir "$Name.md"
    $err = Join-Path $logDir "$Name.err.txt"
    $git = Join-Path $logDir "$Name.git.txt"
    $done = Join-Path $logDir "$Name.done"
    Remove-Item $out, $md, $err, $git, $done -ErrorAction SilentlyContinue
    [pscustomobject]@{
        Repo = $Repo; DtDir = $DtDir; PromptDir = $promptDir; LogDir = $logDir
        PromptFile = $promptFile; Out = $out; Md = $md; Err = $err; Git = $git; Done = $done
    }
}

# Prompt final: [_base.md] y luego [Prefijo] antepuestos al prompt del Name.
# Sin -Prefijo se usa diseno-prompt.md (recordatorio de UI); con -Prefijo, ese texto tal cual.
function Get-PBravoTPrompt {
    param(
        [Parameter(Mandatory = $true)][string]$PromptFile,
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)][string]$PromptDir,
        [string]$Prefijo = ''
    )
    $prompt = [IO.File]::ReadAllText($PromptFile, [Text.Encoding]::UTF8)
    $base = Join-Path $PromptDir '_base.md'
    if ((Test-Path $base) -and ($Name -ne '_base')) { $prompt = [IO.File]::ReadAllText($base, [Text.Encoding]::UTF8) + "`n`n" + $prompt }
    if (-not $PSBoundParameters.ContainsKey('Prefijo')) {
        $f = Join-Path $script:PBravoTDir 'diseno-prompt.md'
        if (Test-Path $f) { $Prefijo = [IO.File]::ReadAllText($f, [Text.Encoding]::UTF8) }
    }
    if ($Prefijo) { $prompt = $Prefijo + "`n`n" + $prompt }
    $prompt
}

# Entorno de prueba para BCD/DEBUG (nunca produccion). Devuelve la linea env_prueba=... del .done.
function Initialize-PBravoTEntornoPrueba {
    param(
        [Parameter(Mandatory = $true)][string]$Repo,
        [Parameter(Mandatory = $true)][string]$Fase
    )
    if ($Fase -eq 'A') { return 'env_prueba=no_aplica' }
    . (Join-Path $script:PBravoTDir 'qa-env-prueba.ps1')
    Set-PBravoTEnvPrueba -Repo $Repo
}

# Corre la puerta de esperas (exigir): $null si esta limpio; si no, el texto del bloqueo.
function Get-PBravoTEsperasDescuidadas {
    param([Parameter(Mandatory = $true)][string]$DtDir)
    $salida = (& (Join-Path $script:PBravoTDir 'espera.ps1') -DtDir $DtDir -Accion exigir 2>&1 | Out-String)
    if ($LASTEXITCODE -eq 0) { return $null }
    $salida.Trim()
}

# Anota el inicio de la corrida en el historial de esperas (no aborta si falla).
function Enter-PBravoTEspera {
    param(
        [Parameter(Mandatory = $true)][string]$DtDir,
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)][string]$Tipo
    )
    try { & (Join-Path $script:PBravoTDir 'espera.ps1') -DtDir $DtDir -Accion inicio -Name $Name -Tipo $Tipo } catch { "espera=ERROR $($_.Exception.Message)" }
}

# Cierra la espera en el historial; -Exito marca el resultado.
function Exit-PBravoTEspera {
    param(
        [Parameter(Mandatory = $true)][string]$DtDir,
        [Parameter(Mandatory = $true)][string]$Name,
        [switch]$Exito
    )
    try { & (Join-Path $script:PBravoTDir 'espera.ps1') -DtDir $DtDir -Accion fin -Name $Name -Exito ([bool]$Exito) | Out-Null } catch { }
}

# git status + diff --stat del repo al terminar, escrito en el .git.txt.
function Write-PBravoTGitEstado {
    param([Parameter(Mandatory = $true)][string]$Ruta)
    $g = (git status --short 2>&1 | Out-String) + "`n--- diff --stat`n" + (git diff --stat 2>&1 | Out-String)
    [IO.File]::WriteAllText($Ruta, $g, (New-Object Text.UTF8Encoding $false))
}

# Escribe el .done (linea por linea, CRLF, UTF-8 sin BOM): es la senal de fin.
function Write-PBravoTDone {
    param(
        [Parameter(Mandatory = $true)][string]$Ruta,
        [Parameter(Mandatory = $true)][string[]]$Lineas
    )
    [IO.File]::WriteAllText($Ruta, ($Lineas -join "`r`n"), (New-Object Text.UTF8Encoding $false))
}
