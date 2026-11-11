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
    $i = $inf.IndexOf("## $titulo")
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
# Errores de consola (bloque agregado por la auditoria)
$ic = $inf.IndexOf('## Errores de consola')
if ($ic -ge 0) {
    foreach ($l in ($inf.Substring($ic) -split "`n")) {
        if ($l -notmatch '^-\s+(.+)$') { continue }
        # Sin el numero de linea/columna final, para que el mismo error cuente una sola vez
        $e = (Limpia $Matches[1]) -replace '\s+\d+(:\d+)*$', '' -replace '\?[^)\s]*\)', ')'
        $sev = if ($e -match 'status of 5\d\d') { $SevFalla } elseif ($e -match 'status of 404') { 'media' } elseif ($e -match 'status of 40[13]') { 'baja' } else { 'media' }
        $items += [pscustomobject]@{ sev = $sev; tipo = 'CONSOLA'; texto = $e }
    }
}

# No duplicar pendientes abiertos con el mismo texto
$previo = if (Test-Path $reg) { [IO.File]::ReadAllText($reg, [Text.Encoding]::UTF8) } else { '' }
$stamp = Get-Date -Format 'yyyyMMdd-HHmm'
$nuevos = @()
$n = 0
$vistos = @{}
foreach ($it in $items) {
    $clave = "$($it.tipo): $($it.texto)"
    if ($vistos.ContainsKey($clave)) { continue }
    $vistos[$clave] = $true
    if ($previo -match ('(?m)^- \[ \] [^\n]*' + [regex]::Escape($clave))) { continue }
    $n++
    $nuevos += "- [ ] P-$stamp-$n ($($it.sev)) $clave"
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
