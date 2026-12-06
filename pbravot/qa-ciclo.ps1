# qa-ciclo.ps1 - Fase E completa en UN comando (Metodo pBravoT).
# Hace en orden, solo, todo lo que antes eran pasos manuales:
#   1. Levanta el entorno de pruebas (qa-entorno.ps1, con sus guardas anti-produccion).
#   2. Arma el encargo: cabecera Entorno (URL, version, cuentas recien creadas, reglas de datos)
#      + casos (requisitos R<n> del PRD y/o archivo de casos) + barrido (opcional).
#   3. Corre al Agente de QA (qa.ps1). Si el servidor de pruebas se cayo, lo levanta y repite una vez.
#      Si la auditoria da INVALIDO, repite una vez.
#   4. Barrido: encadena corridas de continuacion (qa-continuar.ps1) hasta cubrir todo o -MaxCorridas.
#   5. RE-PRUEBA cada caso que fallo en una corrida aparte. Solo lo que vuelve a fallar se reporta
#      como FALLA; lo que no se repite queda como INESTABLE (el Director decide).
#   6. Registra los pendientes confirmados en QA-REGISTRO.md (qa-registrar.ps1).
#   7. Apaga el entorno (siempre, aunque algo falle).
#
# Uso:
#   qa-ciclo.ps1 -Repo <repo> -Name <nombre> [-Requisitos R1,R3 | -Requisitos todos] [-Casos <archivo.md>]
#                [-Barrido] [-Flags a,b] [-MaxCorridas 3] [-DtDir <ruta>] [-ConQAUI] [-Detach]
#   -ConQAUI: corre aunque el proyecto tenga el QA de UI desactivado (.pbravot/pbravot.json "qaUI": false)
#   -Casos: archivo con "### QA-xx (obligatorio) - titulo" + Requisito/Dado/Cuando/Entonces (y opcional ## Exploracion)
#   -Requisitos: toma del PRD.md los bloques "### R<n> - <flujo> (riesgo: x)" con Rol/Dado/Cuando/Entonces
#   -Flags a,b: enciende esos feature flags SOLO durante la Fase E (los restaura al terminar)
#   -Barrido: agrega <repo>\.pbravot\qa-barrido.md (seccion "## Barrido" del proyecto)
#   Reglas de datos de prueba (opcional): <repo>\.pbravot\qa-datos.md (lineas "- ...")
# Salida: <DtDir>\logs\qa-ciclo-<Name>.done (veredicto_final, casos_falla, casos_inestables, pendientes...)
param(
    [Parameter(Mandatory = $true)][string]$Repo,
    [Parameter(Mandatory = $true)][string]$Name,
    [string[]]$Requisitos = @(),
    [string]$Casos = '',
    [switch]$Barrido,
    [string[]]$Flags = @(),
    [int]$MaxCorridas = 3,
    [string]$DtDir = '',
    [switch]$ConQAUI,
    [switch]$Detach
)
$ErrorActionPreference = 'Stop'
$Repo = (Resolve-Path $Repo).Path
if ($DtDir -eq '') { $DtDir = Join-Path (Split-Path $Repo -Parent) '_dt' }
$qaDir = Join-Path $DtDir 'qa'; $logDir = Join-Path $DtDir 'logs'
New-Item -ItemType Directory -Force -Path $qaDir, $logDir | Out-Null
$done = Join-Path $logDir "qa-ciclo-$Name.done"
$traza = Join-Path $logDir "qa-ciclo-$Name.log"
Remove-Item $done, $traza -ErrorAction SilentlyContinue
$utf8 = New-Object Text.UTF8Encoding $false
$ps = Join-Path $PSScriptRoot 'qa.ps1'; $ent = Join-Path $PSScriptRoot 'qa-entorno.ps1'

# QA de UI opcional: si el proyecto lo desactivo (.pbravot/pbravot.json -> "qaUI": false) no se gasta
# nada. -ConQAUI lo corre igual (el usuario lo pidio para esta vez). Sin pbravot.json = activado.
$pbCfg = Join-Path $Repo '.pbravot\pbravot.json'
if (-not $ConQAUI -and (Test-Path $pbCfg) -and ((Get-Content $pbCfg -Raw | ConvertFrom-Json).qaUI -eq $false)) {
    [IO.File]::WriteAllText($done, "veredicto_final=OMITIDO`r`nmotivo=QA de UI desactivado en .pbravot/pbravot.json (-ConQAUI para correrlo igual)", (New-Object Text.UTF8Encoding $false))
    'OMITIDO: QA de UI desactivado en este proyecto'
    exit 0
}
function Log([string]$m) { $l = (Get-Date -Format 'HH:mm:ss') + ' ' + $m; Add-Content -Path $traza -Value $l -Encoding UTF8; $l }
function Fin([string]$v, [string[]]$extra) {
    [IO.File]::WriteAllText($done, ((@("veredicto_final=$v") + $extra) -join "`r`n"), $utf8); "$v"
}

# Antes de reintentar con el mismo nombre, conserva los archivos y la evidencia de la corrida previa.
function Save-Intento([string]$n) {
    $i = 1
    while (@(Get-ChildItem -Path $logDir -Filter "qa-$n.intento$i.*" -ErrorAction SilentlyContinue).Count -or (Test-Path (Join-Path $qaDir "$n-intento$i"))) { $i++ }
    foreach ($ext in @('.md', '.done', '.auditoria.txt', '.json')) {
        $p = Join-Path $logDir "qa-$n$ext"
        if (Test-Path $p) { Move-Item -Path $p -Destination (Join-Path $logDir "qa-$n.intento$i$ext") -Force }
    }
    $ev = Join-Path $qaDir $n
    if (Test-Path $ev) { Move-Item -Path $ev -Destination (Join-Path $qaDir "$n-intento$i") -Force }
    return $i
}

# Informe, salida del agente y consola del navegador: algun patron de login fallido de las cuentas.
function Test-LoginFallido([string]$n) {
    $t = ''
    foreach ($f in @("qa-$n.md", "qa-$n.json", "qa-$n.err.txt")) {
        $p = Join-Path $logDir $f
        if (Test-Path $p) { $t += "`n" + [IO.File]::ReadAllText($p, [Text.Encoding]::UTF8) }
    }
    $ev = Join-Path $qaDir $n
    if (Test-Path $ev) {
        foreach ($f in @(Get-ChildItem $ev -Recurse -File -Filter 'console-*' -ErrorAction SilentlyContinue)) {
            $t += "`n" + [IO.File]::ReadAllText($f.FullName, [Text.Encoding]::UTF8)
        }
    }
    return ($t -match '(?i)credenciales|/api/auth/callback/credentials[^\r\n]*401|CredentialsSignin')
}

# Barrido que avanzo (filas, sin rotos) pero no cubrio todo el inventario: es INCOMPLETO, no BLOQUEADO.
function Test-BarridoParcial($kv) {
    if ($kv['veredicto_final'] -notin 'BLOQUEADO', 'INVALIDO') { return $false }
    $f = [regex]::Match("$($kv['filas_barrido'])", '^(\d+)(?:.*rotos=(\d+))?')
    $i = [regex]::Match("$($kv['elementos_inventario'])", '^(\d+).*cubiertos=(\d+)')
    return ($f.Success -and $i.Success -and [int]$f.Groups[1].Value -gt 0 -and $f.Groups[2].Value -eq '0' -and [int]$i.Groups[2].Value -lt [int]$i.Groups[1].Value)
}

function Get-AccionCorrida($kv, [string]$n) {
    if ($kv['causa'] -eq 'autenticacion') { return 'login_claude' }
    if ($kv['veredicto_final'] -eq 'BLOQUEADO' -and (Test-LoginFallido $n)) { return 'bloqueo_login' }
    if ($Barrido -and (Test-BarridoParcial $kv)) { return 'barrido_parcial' }
    if ($kv['veredicto_final'] -in 'BLOQUEADO', 'INVALIDO') { return 'reintentar' }
    return 'seguir'
}

function Get-MotivoLevantar([string[]]$o) {
    $m = @($o | Where-Object { $_ -match '^levantado=NO motivo=(.+)$' })
    if ($m.Count) { return ($m[0] -replace '^levantado=NO motivo=', '').Trim() }
    return 'no se pudo levantar el entorno de pruebas (ver log)'
}

# Pendientes abiertos o cerrados como BACKLOG del QA-REGISTRO, en una linea corta y sin ID.
# El agente de QA los lee para no gastar acciones re-descubriendo lo ya conocido.
function Get-ProblemasConocidos([string]$rutaReg) {
    if (-not (Test-Path $rutaReg)) { return @() }
    $rank = @{ critica = 0; alta = 1; media = 2; baja = 3 }
    $vistos = @{}; $consolas = [ordered]@{}; $items = @()
    foreach ($l in [IO.File]::ReadAllLines($rutaReg, [Text.Encoding]::UTF8)) {
        $m = [regex]::Match($l, '^\s*-\s*\[([ xX])\]\s+P-\S+\s+\((critica|alta|media|baja)\)\s+([A-Za-z]+):\s*(.+)$', 'IgnoreCase')
        if (-not $m.Success) { continue }
        if ($m.Groups[1].Value -ne ' ' -and $m.Groups[4].Value -notmatch '(?i)->\s*BACKLOG\b') { continue }
        $sev = $m.Groups[2].Value.ToLower(); $tipo = $m.Groups[3].Value.ToUpper()
        $texto = ($m.Groups[4].Value -replace '(?i)\s*->\s*BACKLOG.*$', '' -replace '\s+', ' ').Trim()
        if ($tipo -eq 'CONSOLA') {
            # Misma regla que qa-registrar (MQ-S1): agrupar por mensaje y juntar las pantallas.
            $msg = $texto; $pantallas = @()
            $mg = [regex]::Match($texto, '^(.*?)\s+\(en \d+ pantallas?:\s*(.*)\)$')
            $mp = [regex]::Match($texto, '^(.*?)\s+\((/[^)]*)\)$')
            if ($mg.Success) { $msg = $mg.Groups[1].Value; $pantallas = @($mg.Groups[2].Value -split ',\s*' | Where-Object { $_ }) }
            elseif ($mp.Success -and $texto -notmatch '^Failed to load resource') { $msg = $mp.Groups[1].Value; $pantallas = @($mp.Groups[2].Value) }
            # Los React minificados solo cambian en el numero: el resto del texto es identico.
            $mr = [regex]::Match($msg, '(?i)^(JS:\s*)?Minified React error #(\d+)\b.*$')
            if ($mr.Success) { $msg = (($mr.Groups[1].Value.Trim() + ' Minified React error #' + $mr.Groups[2].Value)).Trim() }
            if ($msg.Length -gt 110) { $msg = $msg.Substring(0, 110).TrimEnd() }
            if (-not $consolas.Contains($msg)) { $consolas[$msg] = @{ sev = $sev; pantallas = New-Object Collections.ArrayList } }
            $g = $consolas[$msg]
            if ($rank[$sev] -lt $rank[$g.sev]) { $g.sev = $sev }
            foreach ($p in $pantallas) { if (-not ($g.pantallas -contains $p)) { [void]$g.pantallas.Add($p) } }
            continue
        }
        if ($texto.Length -gt 110) { $texto = $texto.Substring(0, 110).TrimEnd() }
        $clave = ("$tipo|$texto").ToLowerInvariant()
        if ($vistos.ContainsKey($clave)) { continue }
        $vistos[$clave] = $true
        $items += [pscustomobject]@{ sev = $sev; linea = "- ${tipo}: $texto" }
    }
    foreach ($msg in $consolas.Keys) {
        $g = $consolas[$msg]; $texto = $msg
        if ($g.pantallas.Count -eq 1) { $texto = "$msg ($($g.pantallas[0]))" }
        elseif ($g.pantallas.Count -gt 1) {
            $lista = @($g.pantallas)
            $corto = if ($lista.Count -gt 6) { ($lista[0..5] -join ', ') + " +$($lista.Count - 6)" } else { $lista -join ', ' }
            $texto = "$msg (en $($lista.Count) pantallas: $corto)"
        }
        $items += [pscustomobject]@{ sev = $g.sev; linea = "- CONSOLA: $texto" }
    }
    if (-not $items.Count) { return @() }
    $items = @($items | Sort-Object { $rank[$_.sev] })
    $out = @($items | Select-Object -First 40 | ForEach-Object { $_.linea })
    if ($items.Count -gt 40) { $out += "- (y $($items.Count - 40) mas)" }
    return $out
}

# Seccion del encargo con los problemas ya conocidos; vacia si no hay ninguno.
function Get-SeccionConocidos([string]$rutaReg) {
    $l = @(Get-ProblemasConocidos $rutaReg)
    if (-not $l.Count) { return '' }
    return "## Problemas ya conocidos (no reportar)`n" + ($l -join "`n") + "`n`n"
}

# Suma el costo de todas las corridas e intentos (los intentos son qa-<n>.intentoN.done).
function Get-CostoTotal([string[]]$nombres) {
    $sum = 0.0
    foreach ($n in @($nombres)) {
        if (-not $n) { continue }
        $fs = @(Join-Path $logDir "qa-$n.done") + @(Get-ChildItem -Path $logDir -Filter "qa-$n.intento*.done" -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName })
        foreach ($f in $fs) {
            if (-not (Test-Path $f)) { continue }
            foreach ($l in @(Get-Content $f -ErrorAction SilentlyContinue)) {
                if ($l -match '^cost_usd=([0-9.]+)') { $sum += [double]$Matches[1] }
            }
        }
    }
    return $sum.ToString('0.####', [Globalization.CultureInfo]::InvariantCulture)
}

# Peor veredicto de una lista (de peor a mejor); lo desconocido cuenta como BLOQUEADO.
function Get-PeorVeredicto([string[]]$v) {
    $orden = 'RECHAZADO', 'INVALIDO', 'FALLA', 'INESTABLE', 'BLOQUEADO', 'INCOMPLETO', 'PASA'
    $r = @($v | ForEach-Object { $i = [array]::IndexOf($orden, $_); if ($i -lt 0) { 4 } else { $i } })
    return $orden[($r | Measure-Object -Minimum).Minimum]
}

# -Flags: motivo de rechazo ('' si todo bien) antes de levantar nada.
function Test-Flags([string]$repo, [string]$arch, [string[]]$nombres) {
    if (-not (Test-Path $arch)) { return "no existe $arch" }
    try { $j = ([IO.File]::ReadAllText($arch, [Text.Encoding]::UTF8)).TrimStart([char]0xFEFF) | ConvertFrom-Json } catch { return "$arch no es JSON valido" }
    foreach ($n in $nombres) { if ($j.PSObject.Properties.Name -notcontains $n) { return "el flag '$n' no existe en $arch" } }
    if (@(git -C $repo status --porcelain -- $arch 2>$null).Count) { return "$arch tiene cambios sin commitear" }
    return ''
}

# Enciende los flags conservando el formato; devuelve los bytes originales para restaurar.
function Set-FlagsOn([string]$arch, [string[]]$nombres) {
    $orig = [IO.File]::ReadAllBytes($arch); $enc = New-Object Text.UTF8Encoding $false
    $t = $enc.GetString($orig)
    foreach ($n in $nombres) { $t = [regex]::Replace($t, '(?<="' + [regex]::Escape($n) + '"\s*:\s*)false', 'true') }
    [IO.File]::WriteAllBytes($arch, $enc.GetBytes($t))
    return , $orig
}

# Restaura los bytes originales; true si git ve el archivo limpio.
function Restore-Flags([string]$repo, [string]$arch, [byte[]]$orig) {
    [IO.File]::WriteAllBytes($arch, $orig)
    return (-not @(git -C $repo status --porcelain -- $arch 2>$null).Count)
}

# modo: 'todo' (casos y barrido), 'casos' o 'barrido' (corridas separadas)
function Cuerpo([string]$modo = 'todo') {
    $partes = @()
    $casosTxt = ''; $explor = ''
    if ($Casos) {
        $t = [IO.File]::ReadAllText((Resolve-Path $Casos).Path, [Text.Encoding]::UTF8).Replace("`r`n", "`n")
        $i = $(if (($mX = [regex]::Match($t, '(?m)^## Exploraci')).Success) { $mX.Index } else { -1 }); if ($i -ge 0) { $explor = $t.Substring($i); $t = $t.Substring(0, $i) }
        $casosTxt = ($t -replace '(?m)^## Casos\s*\n', '').Trim()
    }
    $conocidos = Get-SeccionConocidos (Join-Path $Repo 'QA-REGISTRO.md')
    if ($conocidos) { $partes += $conocidos }
    if ($modo -ne 'barrido') { $partes += "## Casos`n" }
    if ($modo -ne 'barrido' -and $bloquesPrd.Count) { $partes += ($bloquesPrd -join "`n") }
    if ($modo -ne 'barrido' -and $casosTxt) { $partes += $casosTxt + "`n" }
    $txt = ($partes -join "`n")
    if ($Barrido -and $modo -ne 'casos') { $txt += "`n" + [IO.File]::ReadAllText($barridoFile, [Text.Encoding]::UTF8).Replace("`r`n", "`n").Trim() + "`n" }
    if ($explor -and $modo -ne 'barrido') { $txt += "`n" + $explor }
    return $txt
}

if ($env:PBRAVOT_QA_SOLO_FUNCIONES -eq '1') { return }

# --- Validacion previa (antes de lanzar nada)
$requisitosTxt = @($Requisitos | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
if (-not $Casos -and $requisitosTxt.Count -eq 0 -and -not $Barrido) { Fin 'RECHAZADO' @('motivo=indica -Casos, -Requisitos o -Barrido'); exit 2 }
if ($Casos -and -not (Test-Path $Casos)) { Fin 'RECHAZADO' @("motivo=no existe $Casos"); exit 2 }
$barridoFile = Join-Path $Repo '.pbravot\qa-barrido.md'
if ($Barrido -and -not (Test-Path $barridoFile)) { Fin 'RECHAZADO' @("motivo=falta $barridoFile (seccion ## Barrido del proyecto)"); exit 2 }

$flagsLista = @($Flags | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$flagsArch = ''
if ($flagsLista.Count) {
    $rel = 'config\feature-flags.json'
    $cfgE = Join-Path $Repo '.pbravot\qa-entorno.json'
    if (Test-Path $cfgE) { $fa = ([IO.File]::ReadAllText($cfgE, [Text.Encoding]::UTF8) | ConvertFrom-Json).flagsArchivo; if ($fa) { $rel = $fa } }
    $flagsArch = Join-Path $Repo $rel
    $mot = Test-Flags $Repo $flagsArch $flagsLista
    if ($mot) { Fin 'RECHAZADO' @("motivo=-Flags: $mot"); exit 2 }
}

# Casos desde el PRD
$bloquesPrd = @()
if ($requisitosTxt.Count) {
    $prd = Join-Path $Repo 'PRD.md'
    if (-not (Test-Path $prd)) { Fin 'RECHAZADO' @('motivo=no existe PRD.md'); exit 2 }
    $t = [IO.File]::ReadAllText($prd, [Text.Encoding]::UTF8).Replace("`r`n", "`n")
    $ms = [regex]::Matches($t, '(?ms)^###\s+(R\d+)\s*[\u2014-]+\s*(.+?)\s*\(riesgo:\s*(\w+)\)\s*\n(.*?)(?=^#{2,3}\s|\z)')
    $todos = @{}; foreach ($m in $ms) { $todos[$m.Groups[1].Value] = $m }
    $pedidos = if ($requisitosTxt -contains 'todos') { @($todos.Keys | Sort-Object { [int]($_ -replace '\D', '') }) } else { $requisitosTxt }
    foreach ($r in $pedidos) {
        if (-not $todos.ContainsKey($r)) { Fin 'RECHAZADO' @("motivo=$r no esta en PRD.md con el formato '### $r - <flujo> (riesgo: x)'"); exit 2 }
        $m = $todos[$r]; $cuerpo = $m.Groups[4].Value
        $campo = { param($n) $x = [regex]::Match($cuerpo, "(?m)^-\s*$($n):\s*(.+)$"); if ($x.Success) { $x.Groups[1].Value.Trim() } else { '' } }
        $rol = & $campo 'Rol'; $dado = & $campo 'Dado'; $cuando = & $campo 'Cuando'; $ent2 = & $campo 'Entonces'
        if (-not $dado -or -not $cuando -or -not $ent2) { Fin 'RECHAZADO' @("motivo=$r sin Dado/Cuando/Entonces en PRD.md"); exit 2 }
        if ($rol) { $dado = "sesion como el rol $rol; $dado" }
        $bloquesPrd += "### QA-$r (obligatorio) - $($m.Groups[2].Value)`n- Requisito: $r - Riesgo: $($m.Groups[3].Value)`n- Dado: $dado`n- Cuando: $cuando`n- Entonces: $ent2`n"
    }
}

. (Join-Path $PSScriptRoot 'pbravot-comun.ps1')

if ($Detach) {
    $a = "-NoLogo -NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" -Repo `"$Repo`" -Name `"$Name`" -DtDir `"$DtDir`" -MaxCorridas $MaxCorridas"
    if ($requisitosTxt.Count) { $a += " -Requisitos `"$($requisitosTxt -join ',')`"" }
    if ($Casos) { $a += " -Casos `"$((Resolve-Path $Casos).Path)`"" }
    if ($Barrido) { $a += ' -Barrido' }; if ($ConQAUI) { $a += ' -ConQAUI' }
    if ($flagsLista.Count) { $a += " -Flags `"$($flagsLista -join ',')`"" }
    Start-PBravoTDetach -Script $PSCommandPath -Argumentos $a
    "lanzado: qa-ciclo $Name. Senal de fin: $done"; exit 0
}

$cfg = [IO.File]::ReadAllText((Join-Path $Repo '.pbravot\qa-entorno.json'), [Text.Encoding]::UTF8) | ConvertFrom-Json
$url = ([string]$cfg.url).TrimEnd('/')

function Levantar {
    & powershell -NoProfile -ExecutionPolicy Bypass -File $ent -Repo $Repo -Accion detener -DtDir $DtDir 2>&1 | Out-Null
    $o = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $ent -Repo $Repo -Accion levantar -DtDir $DtDir 2>&1 | ForEach-Object { "$_" })
    Log ("entorno: " + ($o -join ' | ')) | Out-Null
    $script:motivoLevantar = Get-MotivoLevantar $o
    return [bool]($o -match '^levantado=')
}
function Cabecera {
    $commit = (git -C $Repo rev-parse --short HEAD 2>$null)
    $sucio = if (@(git -C $Repo status --porcelain 2>$null).Count) { ' + cambios sin commit' } else { '' }
    $L = @('## Entorno',
        "- URL de pruebas: $url/  (solo esta URL y sus rutas). Servidor de desarrollo: la primera carga de cada pantalla puede tardar; espera antes de concluir.",
        "- Version: $commit$sucio - Base: pruebas (datos de prueba)", '- Cuentas de prueba (sinteticas):')
    $cj = Join-Path $qaDir 'cuentas.json'
    if (Test-Path $cj) {
        $c = Get-Content $cj -Raw | ConvertFrom-Json
        foreach ($p in $c.PSObject.Properties) { $L += "  - $($p.Value.role): ``$($p.Name)`` / ``$($p.Value.password)``" }
    }
    $df = Join-Path $Repo '.pbravot\qa-datos.md'
    if (Test-Path $df) { $L += @(Get-Content $df -Encoding UTF8 | Where-Object { $_ -match '^\s*-' }) }
    if ($flagsLista.Count) { $L += "- Feature flags encendidos para esta corrida: $($flagsLista -join ', ')" }
    $L += '- Usa SIEMPRE valores relativos a lo que anotes antes de cada accion (los datos cambian entre corridas).'
    $L += '- Ejecuta los casos EN ORDEN.'
    return ($L -join "`n") + "`n`n"
}
function Correr([string]$n) {
    Log "corriendo agente: $n" | Out-Null
    & powershell -NoProfile -ExecutionPolicy Bypass -File $ps -Repo $Repo -Name $n -DtDir $DtDir -SinRegistro 2>&1 | Out-Null
    $d = Join-Path $logDir "qa-$n.done"
    $kv = @{}; if (Test-Path $d) { foreach ($l in Get-Content $d) { if ($l -match '^([a-z_]+)=(.*)$' -and -not $kv.ContainsKey($Matches[1])) { $kv[$Matches[1]] = $Matches[2] } } }
    Log ("resultado ${n}: " + $kv['veredicto_final']) | Out-Null
    return $kv
}
function CasosEn([string]$md, [string]$res) {
    if (-not (Test-Path $md)) { return @() }
    $t = [IO.File]::ReadAllText($md, [Text.Encoding]::UTF8)
    return @([regex]::Matches($t, "(?m)^\|\s*\**(QA-[A-Za-z0-9_-]+)\**\s*\|[^|]*\|\s*\**\s*$res") | ForEach-Object { $_.Groups[1].Value } | Select-Object -Unique)
}
function ServidorCaido([string]$md) {
    $t = if (Test-Path $md) { [IO.File]::ReadAllText($md, [Text.Encoding]::UTF8) } else { '' }
    $estado = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $ent -Repo $Repo -Accion estado -DtDir $DtDir 2>&1 | ForEach-Object { "$_" })
    return (($estado -match '^escuchando=False') -or ($t -match '(?i)no pude abrir la app|ERR_CONNECTION_REFUSED'))
}

$corridas = @(); $todas = @(); $rn = ''; $vFinal = 'BLOQUEADO'; $falla = @(); $inestables = @(); $extra = @()
$bloqueoLogin = $false; $script:motivoLevantar = ''; $flagsOrig = $null; $flagsOk = ''
$separar = $Barrido -and ($Casos -or $requisitosTxt.Count)
$enc = Join-Path $qaDir "$Name.md"

# Una corrida del agente con su reintento; el barrido (o todo junto) encadena continuaciones.
function Ejecutar([string]$n, [string]$modo) {
    $enc = Join-Path $qaDir "$n.md"
    [IO.File]::WriteAllText($enc, (Cabecera) + (Cuerpo $modo), $utf8)
    $kv = Correr $n; $script:corridas += $n
    $mdN = Join-Path $logDir "qa-$n.md"
    $accion = Get-AccionCorrida $kv $n
    $caido = $null
    if ($kv['causa'] -eq 'autenticacion') { Log 'agente sin sesion de Claude Code: claude /login (no se reintenta)' | Out-Null; $script:parar = $true }
    elseif ($accion -eq 'bloqueo_login') {
        $script:bloqueoLogin = $true
        Log 'login de cuentas sinteticas fallo: no se reintenta (revisar preparar)' | Out-Null
    }
    elseif ($accion -eq 'barrido_parcial' -and -not ($caido = ServidorCaido $mdN)) {
        Log 'barrido parcial tratado como INCOMPLETO' | Out-Null
        $kv['veredicto_final'] = 'INCOMPLETO'
    }
    elseif ($kv['veredicto_final'] -in 'BLOQUEADO', 'INVALIDO' -or ($caido = ServidorCaido $mdN)) {
        if ($null -eq $caido) { $caido = ServidorCaido $mdN }
        if ($caido) { Log 'servidor de pruebas caido: se levanta de nuevo' | Out-Null; [void](Levantar); [IO.File]::WriteAllText($enc, (Cabecera) + (Cuerpo $modo), $utf8) }
        $int = Save-Intento $n
        Log "corrida previa conservada como intento$int; repitiendo una vez por $($kv['veredicto_final'])" | Out-Null
        $kv = Correr $n
    }
    if (-not $script:bloqueoLogin) {
        $actual = $n; $k = 1
        while ($Barrido -and $modo -ne 'casos' -and $kv['veredicto_final'] -eq 'INCOMPLETO' -and $k -lt $MaxCorridas) {
            $k++; $nuevo = "$n-c$k"
            & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'qa-continuar.ps1') -Repo $Repo -Name $actual -Nuevo $nuevo -DtDir $DtDir 2>&1 | Out-Null
            if (-not (Test-Path (Join-Path $qaDir "$nuevo.md"))) { break }
            $kv = Correr $nuevo; $script:corridas += $nuevo; $actual = $nuevo
        }
    }
    return $kv
}

try {
    # Fase E fuera de la red de esperas hasta lim5: la corrida detached se registra sola (tipo qa-ciclo)
    # y el fin va en el finally, tambien cuando falla o sale antes.
    Enter-PBravoTEspera -DtDir $DtDir -Name "qa-ciclo-$Name" -Tipo qa-ciclo
    if ($flagsLista.Count) { $flagsOrig = Set-FlagsOn $flagsArch $flagsLista; Log "flags encendidos: $($flagsLista -join ',')" | Out-Null }
    if (-not (Levantar)) { Fin 'BLOQUEADO' @("motivo=$($script:motivoLevantar)", "log=$traza"); exit 1 }
    $kv = Ejecutar $Name $(if ($separar) { 'casos' } else { 'todo' })
    $kvB = $null
    if ($separar -and -not $bloqueoLogin -and -not $script:parar) { $kvB = Ejecutar "$Name-barrido" 'barrido' }

    if ($bloqueoLogin) {
        $vFinal = 'BLOQUEADO'
        $extra += 'motivo=login de cuentas sinteticas fallo: revisar preparar y el formato del usuario que exige el login'
    } else {
    # Re-prueba de cada caso que fallo (en todas las corridas)
    $fallaron = @(); foreach ($c in $corridas) { $fallaron += CasosEn (Join-Path $logDir "qa-$c.md") 'FALLA' }
    $fallaron = @($fallaron | Select-Object -Unique)
    if ($fallaron.Count) {
        $encTxt = [IO.File]::ReadAllText($enc, [Text.Encoding]::UTF8).Replace("`r`n", "`n")
        $bloques = foreach ($id in $fallaron) { $m = [regex]::Match($encTxt, "(?ms)^###\s+$([regex]::Escape($id))\b.*?(?=^###\s|^##\s|\z)"); if ($m.Success) { $m.Value.Trim() } }
        $bloques = @($bloques | Where-Object { $_ })
        if ($bloques.Count) {
            $rn = "$Name-reprueba"
            [IO.File]::WriteAllText((Join-Path $qaDir "$rn.md"), (Cabecera) + "## Casos`n`n" + ($bloques -join "`n`n") + "`n`n## Exploracion`n- Ninguna. Re-prueba de casos que fallaron en una corrida anterior: repite cada uno desde cero.`n", $utf8)
            $kr = Correr $rn
            $mdR = Join-Path $logDir "qa-$rn.md"
            $otraVez = CasosEn $mdR 'FALLA'
            $falla = @($fallaron | Where-Object { $otraVez -contains $_ })
            $inestables = @($fallaron | Where-Object { $otraVez -notcontains $_ })
            $extra += "reprueba=$rn ($($kr['veredicto_final']))"
        } else { $falla = $fallaron }
    }

    # Registro de pendientes: se quitan del informe los defectos que no se repitieron
    foreach ($c in $corridas) {
        $md = Join-Path $logDir "qa-$c.md"; if (-not (Test-Path $md)) { continue }
        $t = [IO.File]::ReadAllText($md, [Text.Encoding]::UTF8)
        foreach ($id in $inestables) { $t = [regex]::Replace($t, "(?ms)^###\s+$([regex]::Escape($id))\b.*?(?=^###\s|^##\s|\z)", '') }
        $mdF = Join-Path $logDir "qa-$c.registrar.md"; [IO.File]::WriteAllText($mdF, $t, $utf8)
        $kvC = @{}; foreach ($l in Get-Content (Join-Path $logDir "qa-$c.done")) { if ($l -match '^veredicto_final=(.*)$') { $kvC['v'] = $Matches[1] } }
        $vReg = if ($falla.Count) { 'FALLA' } else { $kvC['v'] }
        $reg = @(& (Join-Path $PSScriptRoot 'qa-registrar.ps1') -Repo $Repo -Name $c -Informe $mdF -Veredicto $vReg -Commit (git -C $Repo rev-parse --short HEAD) -Evidencia (Join-Path $qaDir $c))
        $extra += @($reg | Where-Object { $_ -match '^(pendientes_|hook_precommit)' } | ForEach-Object { "${c}_$_" })
    }

    $ultimo = $kv['veredicto_final']
    $vFinal = if ($falla.Count) { 'FALLA' } elseif ($ultimo -eq 'INCOMPLETO') { 'INCOMPLETO' } elseif ($inestables.Count -and $ultimo -eq 'FALLA' -and $fallaron.Count -eq $inestables.Count) { 'INESTABLE' } else { $ultimo }
    if ($kvB) {
        $vCasos = $vFinal; $vBarr = $kvB['veredicto_final']
        $vFinal = Get-PeorVeredicto @($vCasos, $vBarr)
        $extra += @("veredicto_casos=$vCasos", "veredicto_barrido=$vBarr")
    }
    }
    $todas = @($corridas); if ($rn) { $todas += $rn }
} finally {
    Exit-PBravoTEspera -DtDir $DtDir -Name "qa-ciclo-$Name" -Exito:([string]$vFinal -eq 'PASA')
    & powershell -NoProfile -ExecutionPolicy Bypass -File $ent -Repo $Repo -Accion detener -DtDir $DtDir 2>&1 | Out-Null
    Log 'entorno detenido' | Out-Null
    if ($flagsOrig) {
        $flagsOk = if (Restore-Flags $Repo $flagsArch $flagsOrig) { 'si' } else { 'NO' }
        Log "flags restaurados=$flagsOk" | Out-Null
    }
}
if ($flagsLista.Count) { $extra += @("flags=$($flagsLista -join ',')", "flags_restaurados=$flagsOk") }
Fin $vFinal (@("corridas=$($corridas -join ',')", "casos_falla=$($falla -join ',')", "casos_inestables=$($inestables -join ',')", "costo_total_usd=$(Get-CostoTotal $todas)") + $extra + @("detalle=$logDir\qa-<corrida>.md", "log=$traza"))
