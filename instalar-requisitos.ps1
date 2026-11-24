# instalar-requisitos.ps1 - Deja este PC listo para el Metodo pBravoT, sin que el usuario tenga que saber nada.
# Lo llama instalar-semilla.ps1 al empezar (tambien se puede correr solo). Re-ejecutable: lo que ya esta
# instalado y en una version que sirve no se toca.
#
# Revisa e instala, en este orden:
#   1. Windows 10 1809+ u 11 (solo revisa)
#   2. Politica de ejecucion del usuario: RemoteSigned (sin esto PowerShell no carga las funciones pBravoT)
#   3. Git for Windows (git + Git Bash, que usa Claude Code)
#   4. Node.js LTS vigente, minimo 22 (npx para el Agente de QA y los proyectos JS/TS)
#   5. PowerShell 7 LTS vigente (soporte largo; los scripts tambien corren en Windows PowerShell 5.1)
#   6. Claude Code (instalador oficial nativo, no necesita administrador)
#   7. curl y un navegador para QA (vienen con Windows; solo revisa)
# Versiones: siempre la LTS vigente al momento de instalar (se consulta en linea), no una fija.
# Usa el instalador oficial; si falla, winget. Los que necesitan administrador muestran el aviso de
# Windows: el usuario solo pulsa "Si".
#
# Uso: instalar-requisitos.ps1 [-SoloRevisar]
param([switch]$SoloRevisar)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

$script:avisos = @()
function Paso($t) { Write-Host ''; Write-Host "== $t" -ForegroundColor Cyan }
function Ok($t) { Write-Host "   listo: $t" -ForegroundColor Green }
function Info($t) { Write-Host "   $t" }
function Warn($t) { Write-Host "   AVISO: $t" -ForegroundColor Yellow; $script:avisos += $t }

function Update-Path {
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
    foreach ($p in "$env:ProgramFiles\Git\cmd", "$env:ProgramFiles\nodejs", "$env:ProgramFiles\PowerShell\7", "$HOME\.local\bin", "$env:APPDATA\npm") {
        if ((Test-Path $p) -and (($env:Path -split ';') -notcontains $p)) { $env:Path += ";$p" }
    }
}
function Test-Cmd($c) { [bool](Get-Command $c -ErrorAction SilentlyContinue) }

$arch = 'x64'
if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64' -or $env:PROCESSOR_ARCHITEW6432 -eq 'ARM64') { $arch = 'arm64' }
$tmp = Join-Path $env:TEMP 'pbravot-requisitos'
New-Item -ItemType Directory -Force -Path $tmp | Out-Null

function Get-Archivo([string]$url, [string]$nombre) {
    $d = Join-Path $tmp $nombre
    Info "descargando $nombre ..."
    Invoke-WebRequest -Uri $url -OutFile $d -UseBasicParsing
    $d
}
function Start-Admin([string]$exe, [string[]]$argumentos) {
    Info 'Windows va a pedir permiso para instalar: pulsa "Si".'
    $p = Start-Process -FilePath $exe -ArgumentList $argumentos -Verb RunAs -Wait -PassThru
    Update-Path
    if ($p.ExitCode -ne 0 -and $p.ExitCode -ne 3010) { throw "el instalador termino con codigo $($p.ExitCode)" }
}
function Install-Winget([string]$id) {
    if (-not (Test-Cmd 'winget')) { return $false }
    Info "probando con winget ($id) ..."
    $p = Start-Process winget -ArgumentList @('install', '--id', $id, '-e', '--source', 'winget', '--silent',
        '--accept-package-agreements', '--accept-source-agreements') -Wait -PassThru -NoNewWindow
    Update-Path
    return ($p.ExitCode -eq 0)
}
# Intenta el instalador oficial; si falla, winget. Devuelve $true si quedo instalado.
function Install-Requisito([string]$nombre, [scriptblock]$oficial, [string]$wingetId, [string]$cmd) {
    if ($SoloRevisar) { Warn "$nombre no esta instalado (falta instalarlo)"; return $false }
    try { & $oficial } catch { Info "instalador oficial: $($_.Exception.Message)"; if ($wingetId) { [void](Install-Winget $wingetId) } }
    Update-Path
    if (Test-Cmd $cmd) { Ok "$nombre instalado"; return $true }
    Warn "no se pudo instalar $nombre. Instalalo a mano y vuelve a correr el instalador."
    return $false
}

Write-Host 'Revisando que este PC tenga todo lo que pBravoT necesita. Lo que falte se instala solo.' -ForegroundColor Cyan
Update-Path

# 1. Windows
Paso 'Windows'
$build = [Environment]::OSVersion.Version.Build
if ($build -ge 17763) { Ok "Windows compatible (build $build)" } else { Warn "Windows build ${build}: Claude Code necesita Windows 10 1809 o superior" }

# 2. Politica de ejecucion
Paso 'Permiso para scripts de PowerShell'
# La que tendra una terminal NUEVA (sin contar -ExecutionPolicy Bypass de este proceso):
# la primera definida entre MachinePolicy, UserPolicy, CurrentUser y LocalMachine; si ninguna, Restricted.
function Get-PoliticaNueva {
    foreach ($sc in 'MachinePolicy', 'UserPolicy', 'CurrentUser', 'LocalMachine') {
        $v = [string](Get-ExecutionPolicy -Scope $sc)
        if ($v -and $v -ne 'Undefined') { return $v }
    }
    'Restricted'
}
$ep = Get-PoliticaNueva
if (@('RemoteSigned', 'Unrestricted', 'Bypass') -notcontains $ep) {
    if ($SoloRevisar) { Warn "politica de ejecucion $ep (se cambiaria a RemoteSigned para tu usuario)" }
    else {
        try { Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned -Force -ErrorAction Stop } catch { }
        $ep = Get-PoliticaNueva
        if (@('RemoteSigned', 'Unrestricted', 'Bypass') -contains $ep) { Ok 'PowerShell puede cargar las funciones pBravoT (RemoteSigned, solo tu usuario)' }
        else { Warn "la politica de ejecucion la fija tu organizacion ($ep): las funciones claude-deep/claude-sonnet no cargaran en tu terminal (los scripts del Director funcionan igual)" }
    }
} else { Ok "politica de ejecucion para terminales nuevas: $ep" }

# 3. Git
Paso 'Git'
if (Test-Cmd 'git') { Ok ((git --version) -join '') }
else {
    [void](Install-Requisito 'Git' {
        $r = Invoke-RestMethod 'https://api.github.com/repos/git-for-windows/git/releases/latest' -Headers @{ 'User-Agent' = 'pbravot' }
        $pat = if ($arch -eq 'arm64') { '^Git-[\d.]+-arm64\.exe$' } else { '^Git-[\d.]+-64-bit\.exe$' }
        $a = $r.assets | Where-Object { $_.name -match $pat } | Select-Object -First 1
        if (-not $a) { throw 'no encontre el instalador de Git' }
        $f = Get-Archivo $a.browser_download_url $a.name
        Start-Admin $f @('/VERYSILENT', '/NORESTART', '/NOCANCEL', '/SP-', '/SUPPRESSMSGBOXES')
    } 'Git.Git' 'git')
}

# 4. Node.js
Paso 'Node.js'
$nodeMaj = 0
if (Test-Cmd 'node') { try { $nodeMaj = [int](((node -v) -replace '^v', '') -split '\.')[0] } catch { } }
if ($nodeMaj -ge 22) { Ok "Node.js $(node -v)" }
else {
    if ($nodeMaj -gt 0) { Info "Node.js v$nodeMaj es muy antiguo (minimo 22): se actualiza a la LTS vigente" }
    $nodeOk = Install-Requisito 'Node.js LTS' {
        $idx = Invoke-RestMethod 'https://nodejs.org/dist/index.json'
        $lts = $idx | Where-Object { $_.lts } | Select-Object -First 1
        $a = if (@($lts.files) -contains "win-$arch-msi") { $arch } else { 'x64' }
        $n = "node-$($lts.version)-$a.msi"
        $f = Get-Archivo "https://nodejs.org/dist/$($lts.version)/$n" $n
        Start-Admin 'msiexec.exe' @('/i', "`"$f`"", '/qn', '/norestart')
    } 'OpenJS.NodeJS.LTS' 'node'
    if ($nodeOk -and $nodeMaj -gt 0) { try { if ([int](((node -v) -replace '^v', '') -split '\.')[0] -lt 22) { Warn 'Node.js sigue en una version antigua: cierra y abre la terminal, o desinstala la version vieja' } } catch { } }
}

# 5. PowerShell 7 LTS
Paso 'PowerShell 7 (LTS)'
$pwsh = (Get-Command pwsh -ErrorAction SilentlyContinue).Source
if (-not $pwsh -and (Test-Path "$env:ProgramFiles\PowerShell\7\pwsh.exe")) { $pwsh = "$env:ProgramFiles\PowerShell\7\pwsh.exe" }
$pwshVer = $null
if ($pwsh) { try { $pwshVer = [version]((& $pwsh -NoProfile -Command '$PSVersionTable.PSVersion.ToString()') -replace '-.*$', '') } catch { } }
$ltsTag = $null
try { $ltsTag = @((Invoke-RestMethod 'https://raw.githubusercontent.com/PowerShell/PowerShell/master/tools/metadata.json').LTSReleaseTag)[0] } catch { }
$ltsVer = if ($ltsTag) { [version]($ltsTag -replace '^v', '') } else { [version]'7.6.0' }
$ltsLinea = [version]"$($ltsVer.Major).$($ltsVer.Minor)"
if ($pwshVer -and $pwshVer -ge $ltsLinea) { Ok "PowerShell $pwshVer (LTS vigente: $ltsVer)" }
else {
    if ($pwshVer) { Info "PowerShell $pwshVer ya no es la linea LTS vigente: se actualiza a $ltsVer" }
    [void](Install-Requisito "PowerShell $ltsVer LTS" {
        if (-not $ltsTag) { throw 'no pude consultar la version LTS vigente' }
        $v = $ltsTag -replace '^v', ''
        $n = "PowerShell-$v-win-$arch.msi"
        $f = Get-Archivo "https://github.com/PowerShell/PowerShell/releases/download/$ltsTag/$n" $n
        Start-Admin 'msiexec.exe' @('/i', "`"$f`"", '/qn', '/norestart', 'ADD_PATH=1', 'USE_MU=1', 'ENABLE_MU=1')
    } 'Microsoft.PowerShell' 'pwsh')
}

# 6. Claude Code
Paso 'Claude Code'
if (Test-Cmd 'claude') { Ok ((claude --version 2>$null) -join '') }
else {
    [void](Install-Requisito 'Claude Code' {
        Info 'instalador oficial de Anthropic (no necesita administrador) ...'
        $p = Start-Process powershell.exe -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-Command', 'irm https://claude.ai/install.ps1 | iex') -Wait -PassThru -NoNewWindow
        if ($p.ExitCode -ne 0) { throw "el instalador de Claude Code termino con codigo $($p.ExitCode)" }
    } 'Anthropic.ClaudeCode' 'claude')
}

# 7. curl y navegador
Paso 'curl y navegador para QA'
if (Test-Cmd 'curl.exe') { Ok 'curl (viene con Windows)' } else { Warn 'no se encontro curl.exe (viene con Windows 10 1803+)' }
$nav = @("$env:ProgramFiles\Google\Chrome\Application\chrome.exe", "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
    "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe", "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
    "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
if ($nav) { Ok "navegador: $(Split-Path $nav -Leaf)" } else { Warn 'no se encontro Chrome ni Edge (solo hace falta para el QA de UI)' }

Write-Host ''
if ($script:avisos.Count) {
    Write-Host "Requisitos: $($script:avisos.Count) aviso(s):" -ForegroundColor Yellow
    $script:avisos | ForEach-Object { Write-Host "  - $_" -ForegroundColor Yellow }
} else { Write-Host 'Requisitos: todo listo.' -ForegroundColor Green }