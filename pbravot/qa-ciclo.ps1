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
#                [-Barrido] [-MaxCorridas 3] [-DtDir <ruta>] [-Detach]
#   -Casos: archivo con "### QA-xx (obligatorio) - titulo" + Requisito/Dado/Cuando/Entonces (y opcional ## Exploracion)
#   -Requisitos: toma del PRD.md los bloques "### R<n> - <flujo> (riesgo: x)" con Rol/Dado/Cuando/Entonces
#   -Barrido: agrega <repo>\.pbravot\qa-barrido.md (seccion "## Barrido" del proyecto)
#   Reglas de datos de prueba (opcional): <repo>\.pbravot\qa-datos.md (lineas "- ...")
# Salida: <DtDir>\logs\qa-ciclo-<Name>.done (veredicto_final, casos_falla, casos_inestables, pendientes...)
param(
    [Parameter(Mandatory = $true)][string]$Repo,
    [Parameter(Mandatory = $true)][string]$Name,
    [string[]]$Requisitos = @(),
    [string]$Casos = '',
    [switch]$Barrido,
    [int]$MaxCorridas = 3,
    [string]$DtDir = '',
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

function Log([string]$m) { $l = (Get-Date -Format 'HH:mm:ss') + ' ' + $m; Add-Content -Path $traza -Value $l -Encoding UTF8; $l }
function Fin([string]$v, [string[]]$extra) {
    [IO.File]::WriteAllText($done, ((@("veredicto_final=$v") + $extra) -join "`r`n"), $utf8); "$v"
}

# --- Validacion previa (antes de lanzar nada)
$requisitosTxt = @($Requisitos | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
if (-not $Casos -and $requisitosTxt.Count -eq 0 -and -not $Barrido) { Fin 'RECHAZADO' @('motivo=indica -Casos, -Requisitos o -Barrido'); exit 2 }
if ($Casos -and -not (Test-Path $Casos)) { Fin 'RECHAZADO' @("motivo=no existe $Casos"); exit 2 }
$barridoFile = Join-Path $Repo '.pbravot\qa-barrido.md'
if ($Barrido -and -not (Test-Path $barridoFile)) { Fin 'RECHAZADO' @("motivo=falta $barridoFile (seccion ## Barrido del proyecto)"); exit 2 }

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

if ($Detach) {
    $a = "-NoLogo -NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" -Repo `"$Repo`" -Name `"$Name`" -DtDir `"$DtDir`" -MaxCorridas $MaxCorridas"
    if ($requisitosTxt.Count) { $a += " -Requisitos `"$($requisitosTxt -join ',')`"" }
    if ($Casos) { $a += " -Casos `"$((Resolve-Path $Casos).Path)`"" }
    if ($Barrido) { $a += ' -Barrido' }
    Start-Process powershell.exe -ArgumentList $a -WindowStyle Hidden | Out-Null
    "lanzado: qa-ciclo $Name. Senal de fin: $done"; exit 0
}

$cfg = [IO.File]::ReadAllText((Join-Path $Repo '.pbravot\qa-entorno.json'), [Text.Encoding]::UTF8) | ConvertFrom-Json
$url = ([string]$cfg.url).TrimEnd('/')

function Levantar {
    & powershell -NoProfile -ExecutionPolicy Bypass -File $ent -Repo $Repo -Accion detener -DtDir $DtDir 2>&1 | Out-Null
    $o = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $ent -Repo $Repo -Accion levantar -DtDir $DtDir 2>&1 | ForEach-Object { "$_" })
    Log ("entorno: " + ($o -join ' | ')) | Out-Null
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
    $L += '- Usa SIEMPRE valores relativos a lo que anotes antes de cada accion (los datos cambian entre corridas).'
    $L += '- Ejecuta los casos EN ORDEN.'
    return ($L -join "`n") + "`n`n"
}
function Cuerpo {
    $partes = @()
    $casosTxt = ''; $explor = ''
    if ($Casos) {
        $t = [IO.File]::ReadAllText((Resolve-Path $Casos).Path, [Text.Encoding]::UTF8).Replace("`r`n", "`n")
        $i = $t.IndexOf('## Exploraci'); if ($i -ge 0) { $explor = $t.Substring($i); $t = $t.Substring(0, $i) }
        $casosTxt = ($t -replace '(?m)^## Casos\s*\n', '').Trim()
    }
    $partes += "## Casos`n"
    if ($bloquesPrd.Count) { $partes += ($bloquesPrd -join "`n") }
    if ($casosTxt) { $partes += $casosTxt + "`n" }
    $txt = ($partes -join "`n")
    if ($Barrido) { $txt += "`n" + [IO.File]::ReadAllText($barridoFile, [Text.Encoding]::UTF8).Replace("`r`n", "`n").Trim() + "`n" }
    if ($explor) { $txt += "`n" + $explor }
    return $txt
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

$corridas = @(); $vFinal = 'BLOQUEADO'; $falla = @(); $inestables = @(); $extra = @()
try {
    if (-not (Levantar)) { Fin 'BLOQUEADO' @('motivo=no se pudo levantar el entorno de pruebas (ver log)', "log=$traza"); exit 1 }
    $enc = Join-Path $qaDir "$Name.md"
    [IO.File]::WriteAllText($enc, (Cabecera) + (Cuerpo), $utf8)
    $kv = Correr $Name; $corridas += $Name
    $mdN = Join-Path $logDir "qa-$Name.md"

    if ($kv['causa'] -eq 'autenticacion') { Log 'agente sin sesion de Claude Code: claude /login (no se reintenta)' | Out-Null }
    elseif ($kv['veredicto_final'] -in 'BLOQUEADO', 'INVALIDO' -or (ServidorCaido $mdN)) {
        if (ServidorCaido $mdN) { Log 'servidor de pruebas caido: se levanta de nuevo' | Out-Null; [void](Levantar); [IO.File]::WriteAllText($enc, (Cabecera) + (Cuerpo), $utf8) }
        Log "repitiendo una vez por $($kv['veredicto_final'])" | Out-Null
        $kv = Correr $Name
    }

    # Barrido: continuar hasta cubrir todo
    $actual = $Name; $k = 1
    while ($Barrido -and $kv['veredicto_final'] -eq 'INCOMPLETO' -and $k -lt $MaxCorridas) {
        $k++; $nuevo = "$Name-c$k"
        & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'qa-continuar.ps1') -Repo $Repo -Name $actual -Nuevo $nuevo -DtDir $DtDir 2>&1 | Out-Null
        if (-not (Test-Path (Join-Path $qaDir "$nuevo.md"))) { break }
        $kv = Correr $nuevo; $corridas += $nuevo; $actual = $nuevo
    }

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
} finally {
    & powershell -NoProfile -ExecutionPolicy Bypass -File $ent -Repo $Repo -Accion detener -DtDir $DtDir 2>&1 | Out-Null
    Log 'entorno detenido' | Out-Null
}
Fin $vFinal (@("corridas=$($corridas -join ',')", "casos_falla=$($falla -join ',')", "casos_inestables=$($inestables -join ',')") + $extra + @("detalle=$logDir\qa-<corrida>.md", "log=$traza"))
