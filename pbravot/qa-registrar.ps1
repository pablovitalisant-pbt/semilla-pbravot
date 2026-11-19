# qa-registrar.ps1 - Registro automatico de hallazgos de QA en el repo (Metodo pBravoT).
# Cada defecto, ROTO, FALTA, hallazgo de exploracion y error de consola queda como PENDIENTE
# ABIERTO en <repo>\QA-REGISTRO.md. El Director cierra cada uno marcando [x] y escribiendo la
# resolucion. Ademas instala un hook pre-commit que impide commitear con pendientes de
# severidad alta o critica abiertos.
#
# Uso: qa-registrar.ps1 -Repo <repo> -Name <nombre> -Informe <md> -Veredicto <v> [-Commit <hash>] [-Evidencia <dir>]
# Salida: pendientes_nuevos=N, pendientes_abiertos_altos=M
param(
    [Parameter(Mandatory = $true)][string]$Repo,
    [Parameter(Mandatory = $true)][string]$Name,
    [Parameter(Mandatory = $true)][string]$Informe,
    [Parameter(Mandatory = $true)][string]$Veredicto,
    [string]$Commit = '',
    [string]$Evidencia = '',
    [ValidateSet('alta', 'critica')][string]$SevFalla = 'alta',
    [switch]$SoloNuevos   # no escribir nada si no hay pendientes nuevos (humo en produccion)
)
$utf8 = New-Object Text.UTF8Encoding $false
$reg = Join-Path $Repo 'QA-REGISTRO.md'
$inf = if (Test-Path $Informe) { [IO.File]::ReadAllText($Informe, [Text.Encoding]::UTF8) } else { '' }

function Get-Seccion([string]$titulo) {
    $i = $(if (($mT = [regex]::Match($inf, '(?m)^' + [regex]::Escape("## $titulo"))).Success) { $mT.Index } else { -1 })
    if ($i -lt 0) { return '' }
    $s = $inf.Substring($i); $j = $s.IndexOf("`n## ", 5); if ($j -lt 0) { $j = $s.IndexOf("`n---", 5) }
    if ($j -gt 0) { $s = $s.Substring(0, $j) }
    return $s
}
function Get-Sev([string]$b, [string]$def) {
    $m = [regex]::Match($b, '(?i)severidad:\s*\**\s*(cr.tica|alta|media|baja|ninguna)')
    if ($m.Success) { $v = $m.Groups[1].Value.ToLower(); if ($v -match '^cr') { return 'critica' } return $v }
    return $def
}
function Limpia([string]$s) { ($s -replace '[\r\n]+', ' ' -replace '\s+', ' ' -replace '\|', '/').Trim() }

$items = @()
# Defectos de casos: "### QA-02 - sintoma"
foreach ($b in ([regex]::Split((Get-Seccion 'Defectos'), '(?m)^(?=###\s)') | Where-Object { $_ -match '^###\s' })) {
    $t = Limpia ([regex]::Match($b, '^###\s+(.+)').Groups[1].Value)
    $sev = Get-Sev $b $SevFalla
    if ($SevFalla -eq 'critica') { $sev = 'critica' }   # en produccion toda falla es critica
    $items += [pscustomobject]@{ sev = $sev; tipo = 'FALLA'; texto = $t }
}
# ROTO del barrido: filas "| ruta | elemento | accion | ROTO ..."
foreach ($m in [regex]::Matches((Get-Seccion 'Barrido'), '(?m)^\|\s*([^|]+?)\s*\|\s*([^|]+?)\s*\|\s*([^|]*?)\s*\|\s*\**\s*ROTO\**:?\s*([^|]*)')) {
    $items += [pscustomobject]@{ sev = 'alta'; tipo = 'ROTO'; texto = (Limpia "$($m.Groups[1].Value) - $($m.Groups[2].Value): $($m.Groups[4].Value)") }
}
# Faltantes: "### FALTA-1 - que falta"
foreach ($b in ([regex]::Split((Get-Seccion 'Faltantes'), '(?m)^(?=###\s)') | Where-Object { $_ -match '^###\s' })) {
    $t = Limpia ([regex]::Match($b, '^###\s+(.+)').Groups[1].Value)
    $items += [pscustomobject]@{ sev = (Get-Sev $b 'alta'); tipo = 'FALTA'; texto = $t }
}
# Hallazgos de exploracion (salvo severidad "ninguna")
foreach ($b in ([regex]::Split((Get-Seccion 'Hallazgos de exploraci'), '(?m)^(?=###\s)') | Where-Object { $_ -match '^###\s' })) {
    $sev = Get-Sev $b 'media'
    if ($sev -eq 'ninguna' -or $b -match '(?i)\(sin (defecto|hallazgo)\)|comportamiento correcto') { continue }
    $items += [pscustomobject]@{ sev = $sev; tipo = 'HALLAZGO'; texto = (Limpia ([regex]::Match($b, '^###\s+(.+)').Groups[1].Value)) }
}
# Hallazgos escritos como vinetas: "- **EXP-1 (baja):** texto"
foreach ($m in [regex]::Matches((Get-Seccion 'Hallazgos de exploraci'), '(?m)^-\s*\**\s*(EXP-\d+)\s*\(([^)]+)\)\s*:?\**\s*:?\s*(.+)$')) {
    $sev = (Get-Sev ("Severidad: " + $m.Groups[2].Value) 'media')
    if ($sev -eq 'ninguna') { continue }
    $items += [pscustomobject]@{ sev = $sev; tipo = 'HALLAZGO'; texto = (Limpia ($m.Groups[1].Value + ' - ' + $m.Groups[3].Value)) }
}
# Errores de consola (bloque agregado por la auditoria). Se agrupan por mensaje: un pendiente
# por error, con todas las pantallas donde aparece. La ruta final "(/...)" se separa del mensaje
# salvo en "Failed to load resource", donde la ruta ES el recurso que fallo. Si ese recurso es
# un archivo estatico (.jpg, .css, ...) se agrupa por mensaje + status + carpeta: un solo
# pendiente por grupo, con la lista de recursos (asi 156 imagenes 404 no dan 156 pendientes).
$ic = $(if (($mC = [regex]::Match($inf, '(?m)^## Errores de consola')).Success) { $mC.Index } else { -1 })
if ($ic -ge 0) {
    $rank = @{ baja = 1; media = 2; alta = 3; critica = 4 }
    $grupos = [ordered]@{}
    foreach ($l in ($inf.Substring($ic) -split "`n")) {
        if ($l -notmatch '^-\s+(.+)$') { continue }
        # Sin el numero de linea/columna final, para que el mismo error cuente una sola vez
        $e = (Limpia $Matches[1]) -replace '\s+\d+(:\d+)*$', '' -replace '\?[^)\s]*\)', ')'
        $sev = if ($e -match 'status of 5\d\d') { $SevFalla } elseif ($e -match 'status of 404') { 'media' } elseif ($e -match 'status of 40[13]') { 'baja' } else { 'media' }
        $est = $false; $pref = ''; $carpSlash = ''; $arch = ''
        if ($e -match '^Failed to load resource') {
            # El recurso va del ultimo " (/" al ")" final: el nombre puede traer parentesis.
            $i = $e.LastIndexOf(' (/')
            if ($i -ge 0 -and $e.EndsWith(')')) {
                $ruta = $e.Substring($i + 2, $e.Length - $i - 3)
                if ($ruta -match '(?i)(\.(jpg|jpeg|png|gif|webp|svg|ico|css|js|woff2|woff|map)$|/(image|video|raw)/upload/|^/_next/image)') {
                    $pref = $e.Substring(0, $i).Trim()
                    # Carpeta: hasta 4 segmentos; el resto (ej. TG23/L7.jpg) va en la lista.
                    $segs = @($ruta.Substring(0, $ruta.LastIndexOf('/')).Split('/') | Where-Object { $_ -ne '' })
                    if ($segs.Count -gt 4) { $segs = $segs[0..3] }
                    $carpSlash = if ($segs.Count -gt 0) { '/' + ($segs -join '/') + '/' } else { '/' }
                    $arch = $ruta.Substring($carpSlash.Length)
                    $e = "$pref|$carpSlash"
                    $est = $true
                }
            }
        }
        $pantalla = ''
        if (-not $est -and $e -notmatch '^Failed to load resource') {
            $rm = [regex]::Match($e, '\s+\((/[^)]*)\)$')
            if ($rm.Success) { $pantalla = $rm.Groups[1].Value; $e = $e.Substring(0, $rm.Index).Trim() }
        }
        if (-not $grupos.Contains($e)) {
            $grupos[$e] = @{ sev = $sev; pantallas = New-Object Collections.ArrayList }
            if ($est) {
                $grupos[$e].prefijo = $pref; $grupos[$e].carpSlash = $carpSlash
                $grupos[$e].archivos = New-Object Collections.ArrayList
            }
        }
        $g = $grupos[$e]
        if ($rank[$sev] -gt $rank[$g.sev]) { $g.sev = $sev }
        if ($est) { if (-not ($g.archivos -contains $arch)) { [void]$g.archivos.Add($arch) } }
        elseif ($pantalla -and -not ($g.pantallas -contains $pantalla)) { [void]$g.pantallas.Add($pantalla) }
    }
    foreach ($msg in $grupos.Keys) {
        $g = $grupos[$msg]
        if ($g.ContainsKey('archivos')) {
            if ($g.archivos.Count -eq 1) {
                $texto = "$($g.prefijo) ($($g.carpSlash)$($g.archivos[0]))"
            } else {
                $nombres = @($g.archivos[0..([Math]::Min(4, $g.archivos.Count - 1))]) -join ', '
                if ($g.archivos.Count -gt 5) { $nombres += " +$($g.archivos.Count - 5)" }
                $texto = "$($g.prefijo) ($($g.archivos.Count) recursos en $($g.carpSlash): $nombres)"
            }
            $items += [pscustomobject]@{ sev = $g.sev; tipo = 'CONSOLA'; texto = $texto
                clave = "CONSOLA: $($g.prefijo) $($g.carpSlash)"; estatico = $true; prefijo = $g.prefijo; carpSlash = $g.carpSlash }
        } else {
            $texto = $msg
            if ($g.pantallas.Count -eq 1) { $texto = "$msg ($($g.pantallas[0]))" }
            elseif ($g.pantallas.Count -gt 1) { $texto = "$msg (en $($g.pantallas.Count) pantallas: $($g.pantallas -join ', '))" }
            $items += [pscustomobject]@{ sev = $g.sev; tipo = 'CONSOLA'; texto = $texto; clave = "CONSOLA: $msg" }
        }
    }
}

# No duplicar pendientes abiertos con el mismo texto
$previo = if (Test-Path $reg) { [IO.File]::ReadAllText($reg, [Text.Encoding]::UTF8) } else { '' }
$stamp = Get-Date -Format 'yyyyMMdd-HHmm'
$nuevos = @()
$n = 0
$vistos = @{}
foreach ($it in $items) {
    $texto = "$($it.tipo): $($it.texto)"
    # CONSOLA se deduplica por mensaje (sin la lista de pantallas) y los grupos estaticos por
    # mensaje + carpeta (sin la lista de recursos); el resto, por texto completo.
    $clave = if ($it.clave) { $it.clave } else { $texto }
    if ($vistos.ContainsKey($clave)) { continue }
    $vistos[$clave] = $true
    if ($it.estatico) {
        # El texto lleva los nombres en crudo: parentesis y "/" dentro del nombre son validos.
        $c = [regex]::Escape($it.carpSlash)
        $dupe = [regex]::Escape("CONSOLA: $($it.prefijo)") + ' \((?:\d+ recursos en ' + $c + ': [^\n]*|' + $c + '[^\n]*(?:\.(?i:jpg|jpeg|png|gif|webp|svg|ico|css|js|woff2|woff|map))?\))'
    } else { $dupe = [regex]::Escape($clave) }
    $dup = '(?m)^- \[ \] [^\n]*' + $dupe
    if ($it.clave -and -not $it.estatico) { $dup += '(?= \(|$)' }
    if ($previo -match $dup) { continue }
    # BACKLOG (sigue vigente) y DESCARTADO (decision tomada) no se vuelven a registrar.
    # Solo ARREGLADO se reabre si reaparece (regresion).
    $dup = '(?m)^- \[[xX]\] [^\n]*' + $dupe
    if ($it.clave -and -not $it.estatico) { $dup += '(?: \((?:en \d+ pantallas?: [^\n]*|/[^()\n]*)\))?' }
    $dup += '(?=\s*->\s*(?:BACKLOG|DESCARTADO)\b)'
    if ($previo -match $dup) { continue }
    $n++
    $nuevos += "- [ ] P-$stamp-$n ($($it.sev)) $texto"
}

if (-not $previo) {
    $previo = "# QA-REGISTRO`n`nRegistro automatico de la Fase E (Metodo pBravoT, ver ~/.claude/PBRAVOT-QA.md).`n" +
        "Cada pendiente se cierra cambiando ``[ ]`` por ``[x]`` y agregando la resolucion al final de la linea:`n" +
        "``-> ARREGLADO <commit>`` / ``-> BACKLOG <referencia>`` / ``-> DESCARTADO <motivo>``.`n" +
        "Con pendientes (alta) o (critica) abiertos, el hook pre-commit bloquea el commit. BACKLOG solo para media o baja.`n"
}
$hora = Get-Date -Format 'yyyy-MM-dd HH:mm'
$entrada = "`n## $hora - $Name - commit $Commit - $Veredicto`n"
if ($Evidencia) { $entrada += "- Evidencia: $Evidencia`n" }
if ($nuevos.Count -eq 0) { $entrada += "- Sin pendientes nuevos.`n" } else { $entrada += ($nuevos -join "`n") + "`n" }
if (-not ($SoloNuevos -and $nuevos.Count -eq 0)) { [IO.File]::WriteAllText($reg, $previo.TrimEnd() + "`n" + $entrada, $utf8) }

# Hook pre-commit: bloquea con pendientes alta/critica abiertos (solo si no hay otro hook propio)
$hooks = Join-Path $Repo '.git\hooks'
if (Test-Path $hooks) {
    $hook = Join-Path $hooks 'pre-commit'
    $marca = '# pbravot-qa-gate'
    $script = @(
        '#!/bin/sh',
        $marca,
        '# Bloquea el commit si QA-REGISTRO.md tiene pendientes (alta) o (critica) abiertos.',
        '# Se permiten commits que solo tocan QA-REGISTRO.md, BUGS.md o la config de QA (.pbravot/).',
        'otros=$(git diff --cached --name-only | grep -vE "^((QA-REGISTRO|BUGS)\.md|\.pbravot/.*)$")',
        '[ -z "$otros" ] && exit 0',
        'if [ -f QA-REGISTRO.md ] && grep -qE "^- \[ \] [^ ]+ \((alta|critica)\)" QA-REGISTRO.md; then',
        '  echo "pBravoT: hay pendientes de QA (alta/critica) abiertos en QA-REGISTRO.md. Cierralos antes de commitear:"',
        '  grep -E "^- \[ \] [^ ]+ \((alta|critica)\)" QA-REGISTRO.md',
        '  exit 1',
        'fi',
        'if [ -f QA-REGISTRO.md ] && grep -qE "^- \[x\] [^ ]+ \((alta|critica)\).*-> *BACKLOG" QA-REGISTRO.md; then',
        '  echo "pBravoT: un pendiente (alta/critica) no se puede cerrar como BACKLOG; solo ARREGLADO o DESCARTADO (con motivo):"',
        '  grep -E "^- \[x\] [^ ]+ \((alta|critica)\).*-> *BACKLOG" QA-REGISTRO.md',
        '  exit 1',
        'fi',
        'exit 0'
    ) -join "`n"
    if (-not (Test-Path $hook) -or ((Get-Content $hook -Raw) -match [regex]::Escape($marca))) {
        [IO.File]::WriteAllText($hook, $script.Replace("`r`n", "`n"), $utf8)
        "hook_precommit=instalado"
    } else { "hook_precommit=OMITIDO (ya existe un pre-commit propio del proyecto)" }
}
$abiertosAltos = @([regex]::Matches([IO.File]::ReadAllText($reg, [Text.Encoding]::UTF8), '(?m)^- \[ \] \S+ \((alta|critica)\)')).Count
"pendientes_nuevos=$($nuevos.Count)"
"pendientes_abiertos_altos=$abiertosAltos"
"registro=$reg"
