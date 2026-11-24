# instalar-semilla.ps1 - Instala la Semilla pBravoT en esta maquina.
# Ejecutar desde la carpeta del repo: powershell -ExecutionPolicy Bypass -File .\instalar-semilla.ps1
# Re-ejecutable: deja la maquina igual a la semilla. -Force evita las preguntas.
#
# Que hace:
#  1. Copia los protocolos .md a ~/.claude y los scripts del Modo PowerShell a ~/.claude/pbravot
#  2. Retira archivos de versiones anteriores (PBT-IA) a ~/.claude/backups
#  3. Pide la API key de DeepSeek y la guarda cifrada con DPAPI (nunca en texto plano ni en el entorno)
#  4. Engancha pbravot-perfil.ps1 en los perfiles de PowerShell 5.1 y 7 (claude-deep, claude-sonnet, claude-orig)
#  5. Fusiona en ~/.claude/settings.json los permisos, plugins y modelSettings de la metodologia
#  6. Instala los plugins de la metodologia (ponytail, improve, github)
#  7. Deja descargado Playwright MCP (version fijada) para el Agente de QA (Fase E)
param([switch]$Force)
$ErrorActionPreference = 'Stop'

$repo = Split-Path $MyInvocation.MyCommand.Path
$dest = Join-Path $HOME '.claude'
$destP = Join-Path $dest 'pbravot'
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$backup = Join-Path $dest "backups\semilla-$stamp"

$md = @('CLAUDE.md', 'PBRAVOT-MODO-POWERSHELL.md', 'PBRAVOT-DEBUGGING.md',
        'PBRAVOT-PUNTOS-REVISION.md', 'PBRAVOT-FASE-B.md', 'PBRAVOT-SESION-0.md', 'PBRAVOT-QA.md')
$ps = @('deep.ps1', 'codex.ps1', 'verificar.ps1', 'qa.ps1', 'qa-ciclo.ps1', 'qa-entorno.ps1', 'qa-auditar.ps1', 'qa-cobertura.ps1', 'qa-registrar.ps1', 'qa-continuar.ps1','qa-env-prueba.ps1','qa-prod.ps1','qa-prod-sesion.ps1','qa-prod-guardia.ps1','qa-prod-solo-lectura.js','qa-prod-agente.md','qa-prod-renovar.js', 'qa-prod-mecanico.js', 'qa-prod-barrera.js', 'qa-prod-cobertura.ps1', 'qa-agente.md', 'pbravot-perfil.ps1', 'settings-pbravot.json')
$legacy = @('PBT-IA-AUTO.md', 'PBT-IA-AUTO.md.bak', 'PBT-IA-DEBUGGING.md', 'PBT-IA-PUNTOS-REVISION.md',
            'FASE-B-REFORMULADA.md', 'SESION-0-ACTUALIZACIONES-DEBUGGING.md')

function Ok($t) { Write-Host "OK: $t" -ForegroundColor Green }
function Warn($t) { Write-Host "AVISO: $t" -ForegroundColor Yellow }

# --- 0. Verificaciones
$faltan = @()
foreach ($f in $md) { if (-not (Test-Path (Join-Path $repo $f))) { $faltan += $f } }
foreach ($f in $ps) { if (-not (Test-Path (Join-Path $repo "pbravot\$f"))) { $faltan += "pbravot\$f" } }
if ($faltan.Count -gt 0) { Write-Host "FALTAN: $($faltan -join ', ')" -ForegroundColor Red; exit 1 }
foreach ($c in 'git', 'claude') { if (-not (Get-Command $c -ErrorAction SilentlyContinue)) { Warn "no se encontro '$c' en el PATH (ver README)." } }

if ((Test-Path (Join-Path $dest 'CLAUDE.md')) -and -not $Force) {
    $r = Read-Host "Ya existe $dest\CLAUDE.md. Sobreescribir con la Semilla pBravoT? (s/n)"
    if ($r -ne 's') { Write-Host 'Cancelado.' -ForegroundColor Red; exit 1 }
}
New-Item -ItemType Directory -Force -Path $dest, $destP, $backup | Out-Null

# --- 1. Copiar archivos
foreach ($f in $md) { Copy-Item (Join-Path $repo $f) (Join-Path $dest $f) -Force; Ok "$dest\$f" }
foreach ($f in $ps) { Copy-Item (Join-Path $repo "pbravot\$f") (Join-Path $destP $f) -Force; Ok "$destP\$f" }

# --- 2. Retirar versiones anteriores
foreach ($f in $legacy) {
    $p = Join-Path $dest $f
    if (Test-Path $p) { Move-Item $p (Join-Path $backup $f) -Force; Ok "retirado $f -> $backup" }
}

# --- 3. API key de DeepSeek: cifrada con DPAPI (solo este usuario en este equipo)
. (Join-Path $destP 'pbravot-perfil.ps1')
$envKey = [Environment]::GetEnvironmentVariable('DEEPSEEK_API_KEY', 'User')
if (Test-PBravoTSecret 'DEEPSEEK_API_KEY') {
    Ok 'key de DeepSeek cifrada (DPAPI) ya existe'
} elseif ($envKey) {
    Set-PBravoTSecret 'DEEPSEEK_API_KEY' (ConvertTo-PBravoTSecure $envKey)
    Ok 'key de DeepSeek migrada desde variable de entorno a almacen cifrado (DPAPI)'
} else {
    $s = Read-Host 'API key de DeepSeek (Enter para omitir)' -AsSecureString
    if ($s.Length -gt 0) { Set-PBravoTSecret 'DEEPSEEK_API_KEY' $s; Ok 'key de DeepSeek guardada cifrada (DPAPI)' }
    else { Warn 'sin key de DeepSeek: claude-deep no funcionara hasta ejecutar Set-PBravoTSecret DEEPSEEK_API_KEY' }
}
if ($envKey -and (Test-PBravoTSecret 'DEEPSEEK_API_KEY')) {
    Remove-ItemProperty -Path 'HKCU:\Environment' -Name 'DEEPSEEK_API_KEY' -ErrorAction SilentlyContinue
    Ok 'variable de entorno DEEPSEEK_API_KEY eliminada (la heredaban todos los procesos)'
}
# --- 4. Perfiles de PowerShell
$docs = [Environment]::GetFolderPath('MyDocuments')
$hook = '. "$HOME\.claude\pbravot\pbravot-perfil.ps1"   # Metodo pBravoT'
foreach ($prof in (Join-Path $docs 'WindowsPowerShell\Microsoft.PowerShell_profile.ps1'),
                  (Join-Path $docs 'PowerShell\Microsoft.PowerShell_profile.ps1')) {
    New-Item -ItemType Directory -Force -Path (Split-Path $prof) | Out-Null
    $txt = ''
    if (Test-Path $prof) { $txt = [IO.File]::ReadAllText($prof); Copy-Item $prof (Join-Path $backup ((Split-Path (Split-Path $prof) -Leaf) + '.profile.ps1')) }
    # quitar definiciones antiguas (traian la API key escrita)
    $nuevo = [regex]::Replace($txt, '(?s)function\s+claude-(deep|orig)\s*\{.*?\r?\n\}\s*', '')
    if ($nuevo -notmatch [regex]::Escape('.claude\pbravot\pbravot-perfil.ps1')) { $nuevo = $hook + "`r`n`r`n" + $nuevo.TrimStart() }
    [IO.File]::WriteAllText($prof, $nuevo, (New-Object Text.UTF8Encoding $true))
    Ok "perfil $prof"
}

# --- 5. settings.json
function Merge-Obj($dst, $src) {
    foreach ($p in $src.PSObject.Properties) {
        $cur = $dst.PSObject.Properties[$p.Name]
        if ($null -eq $cur) { $dst | Add-Member -NotePropertyName $p.Name -NotePropertyValue $p.Value }
        elseif ($p.Value -is [array]) { $dst.($p.Name) = @(@($cur.Value) + @($p.Value) | Select-Object -Unique) }
        elseif ($p.Value -is [System.Management.Automation.PSCustomObject] -and $cur.Value -is [System.Management.Automation.PSCustomObject]) { Merge-Obj $cur.Value $p.Value }
        else { $dst.($p.Name) = $p.Value }
    }
}
$sp = Join-Path $dest 'settings.json'
$cfg = New-Object PSObject
if (Test-Path $sp) { Copy-Item $sp (Join-Path $backup 'settings.json'); $cfg = Get-Content $sp -Raw | ConvertFrom-Json }
Merge-Obj $cfg (Get-Content (Join-Path $repo 'pbravot\settings-pbravot.json') -Raw | ConvertFrom-Json)
[IO.File]::WriteAllText($sp, ($cfg | ConvertTo-Json -Depth 50), (New-Object Text.UTF8Encoding $false))
Ok "settings $sp"

# --- 6. Plugins (un plugin no disponible es aviso, no error)
$ErrorActionPreference = 'Continue'
if (Get-Command claude -ErrorAction SilentlyContinue) {
    $plug = @{ 'ponytail' = 'DietrichGebert/ponytail'; 'improve' = 'shadcn/improve';
               'akiojin-skills' = 'akiojin/skills' }
    $ya = (claude plugin marketplace list 2>&1 | Out-String)
    foreach ($m in $plug.Keys) { if ($ya -notmatch [regex]::Escape($m)) { claude plugin marketplace add $plug[$m] 2>&1 | Out-Null } }
    foreach ($id in 'ponytail@ponytail', 'improve@improve', 'github@akiojin-skills') {
        $r = (claude plugin install $id 2>&1 | Out-String).Trim()
        if ($LASTEXITCODE -eq 0) { Ok "plugin $id" } else { Warn "plugin $id -> $r" }
    }
}

# --- 7. Playwright MCP para el Agente de QA (version fijada, la misma que usa qa.ps1)
$pwVer = '0.0.85'
if (Get-Command npx -ErrorAction SilentlyContinue) {
    $v = (npx -y "@playwright/mcp@$pwVer" --version 2>&1 | Out-String).Trim()
    if ($LASTEXITCODE -eq 0) { Ok "Playwright MCP $v listo" } else { Warn "Playwright MCP no se pudo descargar: $v" }
} else { Warn 'npx no encontrado: instala Node.js para la Fase E de QA' }
$hayNav = (Test-Path "$env:ProgramFiles\Google\Chrome\Application\chrome.exe") -or (Test-Path "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe")
if ($hayNav) { Ok 'navegador para QA disponible (Chrome o Edge)' } else { Warn 'no se encontro Chrome ni Edge para la Fase E de QA' }

Write-Host ''
Write-Host 'Semilla pBravoT instalada.' -ForegroundColor Cyan
Write-Host "Respaldo de lo reemplazado: $backup"
Write-Host 'Abre una terminal nueva para cargar claude-deep / claude-sonnet / claude-orig.'
