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
