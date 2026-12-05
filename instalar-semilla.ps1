# instalar-semilla.ps1 - Instala la Semilla pBravoT en esta maquina, sin friccion.
# Ejecutar desde la carpeta del repo: powershell -ExecutionPolicy Bypass -File .\instalar-semilla.ps1
# Re-ejecutable: deja la maquina igual a la semilla. -Force evita las preguntas.
#
# Que hace:
#  0. Revisa e instala lo que el PC necesite (instalar-requisitos.ps1: Git, Node.js LTS, PowerShell 7 LTS,
#     Claude Code, politica de ejecucion). -SinRequisitos lo salta.
#  1. Averigua el nombre del usuario (-Nombre, o el de su cuenta de Claude, o lo pregunta) y personaliza
#     los protocolos con ese nombre ({{USUARIO}}) y la ruta de este repo ({{SEMILLA}})
#  2. Copia los protocolos .md a ~/.claude, los scripts del Modo PowerShell a ~/.claude/pbravot y los skills a ~/.claude/skills
#  2b. Guias de diseno de UI -> ~/.claude/diseno: las de la semilla (carpeta diseno\, siempre) + las propias del usuario
#      (-GuiasDiseno <archivos .md/.pdf o carpeta; '<archivo>::<temas>' fija de que temas es principal>, opcional;
#      se recuerda en usuario.json). Roles: diseno\*.rol.txt y diseno\roles-conocidos.json (PBRAVOT-DISENO.md seccion 8)
#  3. Retira archivos de versiones anteriores (PBT-IA) a ~/.claude/backups
#  4. API key de DeepSeek cifrada con DPAPI (nunca en texto plano ni en el entorno)
#  5. Engancha pbravot-perfil.ps1 en los perfiles de PowerShell 5.1 y 7 (claude-deep, claude-sonnet, claude-orig)
#  6. Fusiona en ~/.claude/settings.json los permisos, plugins y modelSettings de la metodologia
#  7. Instala los plugins de la metodologia (ponytail, improve, github)
#  8. Deja descargado Playwright MCP (version fijada) para el Agente de QA
#  9. Abre el inicio de sesion de Claude Code si falta
# 10. Deja las instrucciones de claude.ai personalizadas y copiadas al portapapeles
#     (y, si Codex esta instalado, ~/.codex/AGENTS.md con esas instrucciones adaptadas a Codex como Director)
#
# -NoInteractivo: para cuando lo ejecuta un agente (Claude Desktop). No hace preguntas en la consola:
#   lo que el usuario tiene que escribir el mismo (API key, inicio de sesion) se abre en una ventana
#   propia, para que nunca pase por el chat.
param([switch]$Force, [string]$Nombre = '', [switch]$NoInteractivo, [switch]$SinRequisitos, [string[]]$GuiasDiseno = @())
$ErrorActionPreference = 'Stop'
if ($NoInteractivo) { $Force = $true }

$repo = Split-Path $MyInvocation.MyCommand.Path
$dest = Join-Path $HOME '.claude'
$destP = Join-Path $dest 'pbravot'
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$backup = Join-Path $dest "backups\semilla-$stamp"
$utf8 = New-Object Text.UTF8Encoding $false

$md = @('CLAUDE.md', 'PBRAVOT-MODO-POWERSHELL.md', 'PBRAVOT-DEBUGGING.md', 'PBRAVOT-PUNTOS-REVISION.md',
        'PBRAVOT-FASE-B.md', 'PBRAVOT-SESION-0.md', 'PBRAVOT-QA.md', 'PBRAVOT-PARALELO.md', 'PBRAVOT-DISENO.md')
$ps = @('deep.ps1', 'codex.ps1', 'paralelo.ps1', 'verificar.ps1', 'ponytail-estado.ps1', 'ponytail-instalar.ps1', 'commit-msg-ponytail', 'espera.ps1', 'vigia-esperas.ps1', 'vigia-instalar.ps1', 'qa.ps1', 'qa-ciclo.ps1', 'qa-entorno.ps1', 'qa-auditar.ps1',
        'qa-cobertura.ps1', 'qa-registrar.ps1', 'qa-continuar.ps1', 'qa-env-prueba.ps1', 'qa-prod.ps1', 'qa-prod-sesion.ps1',
        'qa-prod-guardia.ps1', 'qa-prod-solo-lectura.js', 'qa-prod-agente.md', 'qa-prod-renovar.js', 'qa-prod-mecanico.js',
        'qa-prod-barrera.js', 'qa-prod-cobertura.ps1', 'qa-agente.md', 'pbravot-perfil.ps1', 'pbravot-comun.ps1', 'settings-pbravot.json',
        'playwright-mcp.txt', 'diseno-preparar.ps1', 'diseno-prompt.md')
# Legado: archivos de la version anterior del metodo (PBT-IA). Solo se retiran a backups.
$legacy = @('PBT-IA-AUTO.md', 'PBT-IA-AUTO.md.bak', 'PBT-IA-DEBUGGING.md', 'PBT-IA-PUNTOS-REVISION.md',
            'FASE-B-REFORMULADA.md', 'SESION-0-ACTUALIZACIONES-DEBUGGING.md')

$script:pendientes = @()
function Ok($t) { Write-Host "OK: $t" -ForegroundColor Green }
function Warn($t) { Write-Host "AVISO: $t" -ForegroundColor Yellow }
function Pend($t) { Warn $t; $script:pendientes += $t }

# --- 0. Requisitos del PC
$faltan = @()
foreach ($f in $md) { if (-not (Test-Path (Join-Path $repo $f))) { $faltan += $f } }
foreach ($f in $ps) { if (-not (Test-Path (Join-Path $repo "pbravot\$f"))) { $faltan += "pbravot\$f" } }
if ($faltan.Count -gt 0) { Write-Host "FALTAN en el repo: $($faltan -join ', ')" -ForegroundColor Red; exit 1 }
if (-not $SinRequisitos) { & (Join-Path $repo 'instalar-requisitos.ps1') }
foreach ($c in 'git', 'claude') { if (-not (Get-Command $c -ErrorAction SilentlyContinue)) { Pend "falta '$c': vuelve a correr el instalador cuando este instalado" } }

if ((Test-Path (Join-Path $dest 'CLAUDE.md')) -and -not $Force) {
    $r = Read-Host "Ya existe $dest\CLAUDE.md. Sobreescribir con la Semilla pBravoT? (s/n)"
    if ($r -ne 's') { Write-Host 'Cancelado.' -ForegroundColor Red; exit 1 }
}
New-Item -ItemType Directory -Force -Path $dest, $destP, $backup | Out-Null
# --- 1. Nombre del usuario (el de su cuenta de Claude si ya inicio sesion en Claude Code)
$usuarioJson = Join-Path $destP 'usuario.json'
$guardado = $null
$guiasGuardadas = @()
if (Test-Path $usuarioJson) { try { $uj = Get-Content $usuarioJson -Raw | ConvertFrom-Json; $guardado = $uj.nombre; if ($uj.guiasDiseno) { $guiasGuardadas = @($uj.guiasDiseno) } } catch { } }
$deClaude = $null
$cj = Join-Path $HOME '.claude.json'
if (Test-Path $cj) {
    try {
        $oa = (Get-Content $cj -Raw | ConvertFrom-Json).oauthAccount
        if ($oa.displayName) { $deClaude = [string]$oa.displayName } elseif ($oa.fullName) { $deClaude = ([string]$oa.fullName -split ' ')[0] }
    } catch { }
}
if (-not $Nombre) { $Nombre = @($guardado, $deClaude | Where-Object { $_ })[0] }
if (-not $NoInteractivo) {
    if ($Nombre) {
        $r = Read-Host "Como te llamo? (Enter = $Nombre)"
        if ($r.Trim()) { $Nombre = $r.Trim() }
    } else {
        while (-not $Nombre) { $Nombre = (Read-Host 'Como te llamas? (asi te llamara el Director Tecnico)').Trim() }
    }
}
if (-not $Nombre) { $Nombre = $env:USERNAME; Pend "no se pudo saber tu nombre: se usa '$Nombre'. Para cambiarlo: instalar-semilla.ps1 -Force -Nombre <tu nombre>" }
if ($GuiasDiseno.Count -eq 0) { $GuiasDiseno = $guiasGuardadas }
$GuiasDiseno = @($GuiasDiseno | ForEach-Object { if ($_ -match '::') { $_ } else { $_ -split ',' } } | ForEach-Object { $_.Trim().Trim('"') } | Where-Object { $_ })
[IO.File]::WriteAllText($usuarioJson, (@{ nombre = $Nombre; semilla = $repo; guiasDiseno = @($GuiasDiseno) } | ConvertTo-Json), $utf8)
Ok "te llamaremos: $Nombre"

function Copy-Personalizado([string]$origen, [string]$destino) {
    if ($origen -like '*.md') {
        $t = [IO.File]::ReadAllText($origen, [Text.Encoding]::UTF8).Replace('{{USUARIO}}', $Nombre).Replace('{{SEMILLA}}', $repo)
        [IO.File]::WriteAllText($destino, $t, $utf8)
    } else { Copy-Item $origen $destino -Force }
}

# --- 2. Copiar archivos
foreach ($f in $md) { Copy-Personalizado (Join-Path $repo $f) (Join-Path $dest $f); Ok "$dest\$f" }
foreach ($f in $ps) { Copy-Personalizado (Join-Path $repo "pbravot\$f") (Join-Path $destP $f); Ok "$destP\$f" }
# Skills de la metodologia (Claude Code los activa solo segun su descripcion)
foreach ($sk in Get-ChildItem (Join-Path $repo 'skills') -Directory -ErrorAction SilentlyContinue) {
    $skDest = Join-Path $dest "skills\$($sk.Name)"
    New-Item -ItemType Directory -Force -Path $skDest | Out-Null
    foreach ($sf in Get-ChildItem $sk.FullName -File) { Copy-Personalizado $sf.FullName (Join-Path $skDest $sf.Name) }
    Ok "skill $skDest"
}

# --- 2b. Guias de diseno de UI (PBRAVOT-DISENO.md): las de la semilla siempre (cada una con su rol: de que temas es principal)
#      + las propias del usuario (-GuiasDiseno). Material de terceros con derechos (libros) no va en el repo.
$guiasSemilla = @(Get-ChildItem (Join-Path $repo 'diseno') -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in '.md', '.pdf' } | Sort-Object Name | ForEach-Object { $_.FullName })
$todasGuias = @($guiasSemilla + $GuiasDiseno)
if ($todasGuias.Count -gt 0) {
    try {
        & (Join-Path $destP 'diseno-preparar.ps1') -Guias $todasGuias -Destino (Join-Path $dest 'diseno') -RolesConocidos (Join-Path $repo 'diseno\roles-conocidos.json')
        if ($LASTEXITCODE -eq 1) { Pend 'no se pudo instalar ninguna guia de diseno: revisa las rutas en -GuiasDiseno' } else { Ok "guias de diseno en $dest\diseno (INDICE.md)" }
    } catch { Pend "guias de diseno: $($_.Exception.Message)" }
} else { Pend 'falta la carpeta diseno\ de la semilla: vuelve a clonar el repo' }

# --- 3. Retirar versiones anteriores
foreach ($f in $legacy) {
    $p = Join-Path $dest $f
    if (Test-Path $p) { Move-Item $p (Join-Path $backup $f) -Force; Ok "retirado $f -> $backup" }
}

# --- 4. API key de DeepSeek: cifrada con DPAPI (solo este usuario en este equipo)
. (Join-Path $destP 'pbravot-perfil.ps1')
$envKey = [Environment]::GetEnvironmentVariable('DEEPSEEK_API_KEY', 'User')
if (Test-PBravoTSecret 'DEEPSEEK_API_KEY') {
    Ok 'key de DeepSeek cifrada (DPAPI) ya existe'
} elseif ($envKey) {
    Set-PBravoTSecret 'DEEPSEEK_API_KEY' (ConvertTo-PBravoTSecure $envKey)
    Ok 'key de DeepSeek migrada desde variable de entorno a almacen cifrado (DPAPI)'
} elseif ($NoInteractivo) {
    # Ventana propia: la key la escribe el usuario ahi y nunca pasa por el agente ni por el chat.
    $cmd = ". '$destP\pbravot-perfil.ps1'; Write-Host 'Pega tu API key de DeepSeek (https://platform.deepseek.com/api_keys) y pulsa Enter.' -ForegroundColor Cyan; Write-Host 'Si no tienes una, cierra esta ventana: el Programador usara Sonnet.'; try { Set-PBravoTSecret DEEPSEEK_API_KEY; Write-Host 'Guardada cifrada. Puedes cerrar esta ventana.' -ForegroundColor Green } catch { Write-Host `$_ -ForegroundColor Red }; Start-Sleep 4"
    Start-Process powershell.exe -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-Command', $cmd) | Out-Null
    Pend 'se abrio una ventana para que pegues tu API key de DeepSeek (opcional: sin ella el Programador usa Sonnet)'
} else {
    $s = Read-Host 'API key de DeepSeek (Enter para omitir)' -AsSecureString
    if ($s.Length -gt 0) { Set-PBravoTSecret 'DEEPSEEK_API_KEY' $s; Ok 'key de DeepSeek guardada cifrada (DPAPI)' }
    else { Pend 'sin key de DeepSeek: claude-deep no funcionara hasta ejecutar Set-PBravoTSecret DEEPSEEK_API_KEY' }
}
if ($envKey -and (Test-PBravoTSecret 'DEEPSEEK_API_KEY')) {
    Remove-ItemProperty -Path 'HKCU:\Environment' -Name 'DEEPSEEK_API_KEY' -ErrorAction SilentlyContinue
    Ok 'variable de entorno DEEPSEEK_API_KEY eliminada (la heredaban todos los procesos)'
}
# --- 5. Perfiles de PowerShell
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

# --- 6. settings.json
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
[IO.File]::WriteAllText($sp, ($cfg | ConvertTo-Json -Depth 50), $utf8)
Ok "settings $sp"

# --- 7. Plugins (un plugin no disponible es aviso, no error)
$ErrorActionPreference = 'Continue'
if (Get-Command claude -ErrorAction SilentlyContinue) {
    $plug = @{ 'ponytail' = 'DietrichGebert/ponytail'; 'improve' = 'shadcn/improve'; 'akiojin-skills' = 'akiojin/skills' }
    $ya = (claude plugin marketplace list 2>&1 | Out-String)
    foreach ($m in $plug.Keys) { if ($ya -notmatch [regex]::Escape($m)) { claude plugin marketplace add $plug[$m] 2>&1 | Out-Null } }
    foreach ($id in 'ponytail@ponytail', 'improve@improve', 'github@akiojin-skills') {
        $r = (claude plugin install $id 2>&1 | Out-String).Trim()
        if ($LASTEXITCODE -eq 0) { Ok "plugin $id" } else { Warn "plugin $id -> $r" }
    }
}

# --- 7b. Vigia de esperas (regla 'ningun minuto perdido', PBRAVOT-MODO-POWERSHELL.md): tarea programada cada 2 min
try { & (Join-Path $destP 'vigia-instalar.ps1') | Out-Null; Ok 'vigia de esperas instalado (tarea programada cada 2 min)' } catch { Warn "no se pudo instalar el vigia de esperas: $($_.Exception.Message). Correlo a mano: vigia-instalar.ps1" }

# --- 8. Playwright MCP para el Agente de QA (version unica en pbravot\playwright-mcp.txt)
$pwVer = (Get-Content (Join-Path $repo 'pbravot\playwright-mcp.txt') -TotalCount 1).Trim()
if (Get-Command npx -ErrorAction SilentlyContinue) {
    $v = (npx -y "@playwright/mcp@$pwVer" --version 2>&1 | Out-String).Trim()
    if ($LASTEXITCODE -eq 0) { Ok "Playwright MCP $v listo" } else { Warn "Playwright MCP no se pudo descargar: $v (solo afecta al QA de UI)" }
} else { Warn 'npx no encontrado: el QA de UI no funcionara hasta instalar Node.js' }

# --- 9. Inicio de sesion en Claude Code (una vez)
$logueado = $false
if (Test-Path $cj) { try { $logueado = [bool](Get-Content $cj -Raw | ConvertFrom-Json).oauthAccount } catch { } }
if (-not $logueado -and (Get-Command claude -ErrorAction SilentlyContinue)) {
    Start-Process powershell.exe -ArgumentList @('-NoExit', '-ExecutionPolicy', 'Bypass', '-Command',
        "Write-Host 'Inicia sesion en Claude Code con tu cuenta de Claude (se abre el navegador). Cuando termine, escribe /exit y cierra esta ventana.' -ForegroundColor Cyan; claude") | Out-Null
    Pend 'se abrio una ventana para que inicies sesion en Claude Code (una sola vez)'
}

# --- 10. Instrucciones de claude.ai personalizadas
$instr = Join-Path $destP 'instrucciones-claude-chat.md'
Copy-Personalizado (Join-Path $repo 'instrucciones-claude-chat.md') $instr
$clip = ''
try { Set-Clipboard -Value ([IO.File]::ReadAllText($instr, [Text.Encoding]::UTF8)); $clip = ' (ya estan copiadas: solo pega con Ctrl+V)' } catch { }
# --- 10b. Codex como Director (opcional): ~/.codex/AGENTS.md = las mismas instrucciones adaptadas
$codexDir = Join-Path $HOME '.codex'
if (Test-Path $codexDir) {
    $ag = Join-Path $codexDir 'AGENTS.md'
    if (Test-Path $ag) { Copy-Item $ag (Join-Path $backup 'codex-AGENTS.md') }
    $commitSem = ''
    try { $commitSem = (git -C $repo rev-parse HEAD 2>$null | Out-String).Trim() } catch { }
    $t = [IO.File]::ReadAllText($instr, [Text.Encoding]::UTF8)
    $t = [regex]::Replace($t, '(## 2\.2 Director T.cnico \()Claude( . este chat\))', '${1}Codex desktop/chat${2}')
    $t = [regex]::Replace($t, '(conversaci.n nueva con )Claude\.', '${1}Codex.')
    $t = [regex]::Replace($t, '(INSTRUCCI.N PARA )CLAUDE', '${1}CODEX')
    $t = $t.Replace('Claude lo convierte en criterios', 'El Director lo convierte en criterios')
    $cab = "<!-- Adaptacion para Codex de instrucciones-claude-chat.md (la genera instalar-semilla.ps1: no editar a mano).`n" +
        "Fuente: https://github.com/pablovitalisant-pbt/semilla-pbravot.git`nCommit: $commitSem`nSincronizado: $(Get-Date -Format 'yyyy-MM-dd')`n" +
        "Copia local: $repo`nCodex ejerce el rol de Director; Claude Code conserva los roles de Programador y QA.`n-->`n"
    [IO.File]::WriteAllText($ag, $cab + $t, $utf8)
    Ok "Codex: $ag actualizado (Codex como Director)"
}

Pend "OBLIGATORIO: pega las instrucciones personales del Metodo pBravoT en claude.ai -> Configuracion (Settings) -> Instrucciones para Claude (en la app movil: Perfil)$clip. Sin ellas Claude no actua como Director. Archivo listo para copiar y pegar: $instr"

Write-Host ''
Write-Host "Semilla pBravoT instalada, $Nombre." -ForegroundColor Cyan
Write-Host "Respaldo de lo reemplazado: $backup"
Write-Host ''
Write-Host 'Lo unico que queda de tu lado:' -ForegroundColor Cyan
$i = 1
foreach ($p in $script:pendientes) { Write-Host "  $i. $p"; $i++ }
Write-Host "  $i. Abre una terminal nueva para tener claude-deep / claude-sonnet / claude-orig."