# qa-auditar.ps1 - Auditoria mecanica del informe del Agente de QA (Metodo pBravoT).
# No juzga el software: comprueba que el informe sea completo y coherente con la evidencia.
#   INVALIDO   : el informe no es confiable (falta caso, captura, revision visual, veredicto incoherente)
#   INCOMPLETO : barrido sin cubrir pantallas o elementos que el navegador si vio
#   FALLA / BLOQUEADO / PASA : calculado de la tabla de casos + barrido + faltantes
#
# Uso: qa-auditar.ps1 -Encargo <md> -Informe <md> -Evidencia <dir> [-Transcript <jsonl>]
# Salida: lineas clave=valor, luego '---' y el bloque "## Errores de consola".
param(
    [Parameter(Mandatory = $true)][string]$Encargo,
    [Parameter(Mandatory = $true)][string]$Informe,
    [Parameter(Mandatory = $true)][string]$Evidencia,
    [string]$Transcript = ''
)
$enc = [IO.File]::ReadAllText($Encargo, [Text.Encoding]::UTF8)
$inf = if (Test-Path $Informe) { [IO.File]::ReadAllText($Informe, [Text.Encoding]::UTF8) } else { '' }
$problemas = New-Object System.Collections.Generic.List[string]
$cobertura = New-Object System.Collections.Generic.List[string]
$esBarrido = $enc -match '(?m)^##\s+Barrido'

# 1. Casos del encargo: "### QA-01 (obligatorio) ..." / "### QA-07 (no obligatorio) ..."
$casos = [ordered]@{}
foreach ($m in [regex]::Matches($enc, '(?m)^###\s+(QA-[A-Za-z0-9_-]+)\s*\(([^)]*)\)')) {
    $casos[$m.Groups[1].Value] = ($m.Groups[2].Value -notmatch '(?i)no\s+obligatorio')
}
if ($casos.Count -eq 0 -and -not $esBarrido) { $problemas.Add('encargo sin casos con formato "### QA-xx (obligatorio)"') }

# 2. Resultados del informe: filas "| QA-01 | Si | PASA | ..."
$res = @{}
foreach ($m in [regex]::Matches($inf, '(?m)^\|\s*\**(QA-[A-Za-z0-9_-]+)\**\s*\|[^|]*\|\s*\**\s*(PASA|FALLA|BLOQUEADO)')) {
    $res[$m.Groups[1].Value] = $m.Groups[2].Value
}
foreach ($id in $casos.Keys) { if (-not $res.ContainsKey($id)) { $problemas.Add("falta el caso $id en el informe") } }

# 3. Evidencia: cada caso PASA/FALLA necesita una captura existente entre <ID>.png,
#    <ID>-<sufijo>.png (numero o palabra) o los .png citados en la celda Evidencia.
#    La revision visual se exige igual (paso 6).
$filas = @{}; $colEv = -1
foreach ($l in ($inf -split "`n")) {
    $cs = $l.Split('|')
    $i = [Array]::IndexOf(@($cs | ForEach-Object { $_.Trim() }), 'Evidencia')
    if ($colEv -lt 0 -and $i -ge 0) { $colEv = $i }
    $m = [regex]::Match($l, '^\|\s*\**(QA-[A-Za-z0-9_-]+)\**\s*\|[^|]*\|\s*\**\s*(PASA|FALLA|BLOQUEADO)')
    if ($m.Success) { $filas[$m.Groups[1].Value] = $cs }
}
foreach ($id in $res.Keys) {
    if ($res[$id] -eq 'BLOQUEADO') { continue }
    $cand = @("$id.png")
    $cand += @(Get-ChildItem $Evidencia -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -match ('^' + [regex]::Escape($id) + '-[A-Za-z0-9_-]+\.png$') } | ForEach-Object { $_.Name })
    $cs = $filas[$id]
    if ($cs -and $colEv -ge 0 -and $colEv -lt $cs.Count) { $cand += @([regex]::Matches($cs[$colEv], '[A-Za-z0-9_.-]+\.png') | ForEach-Object { $_.Value }) }
    if (@($cand | Where-Object { Test-Path (Join-Path $Evidencia $_) }).Count -eq 0) { $problemas.Add("sin captura $id.png, $id-<sufijo>.png ni .png citado en Evidencia para un caso $($res[$id])") }
}

# 4. Barrido y faltantes
$rotos = 0; $faltasAltas = 0; $faltas = 0; $rotosRun = 0; $faltasAltasRun = 0
if ($esBarrido) {
    if ($inf -notmatch '(?m)^##\s+Barrido') { $problemas.Add('encargo de barrido sin tabla "## Barrido" en el informe') }
    # Continuaciones: "- Continua: corrida1, corrida2" suma informes, evidencia y transcripciones previas
    $logDirA = Split-Path $Informe -Parent
    $qaDirA = Split-Path $Encargo -Parent
    $informes = @($Informe); $evids = @($Evidencia); $trans = @($Transcript)
    $mc = [regex]::Match($enc, '(?m)^-\s*Continua:\s*(.+)$')
    if ($mc.Success) {
        foreach ($prev in ($mc.Groups[1].Value -split '[,\s]+' | Where-Object { $_ })) {
            $informes += (Join-Path $logDirA "qa-$prev.md")
            $evids += (Join-Path $qaDirA "$prev\evidencia")
            $dn = Join-Path $logDirA "qa-$prev.done"
            if (Test-Path $dn) {
                $sid = ((Get-Content $dn | Where-Object { $_ -match '^session_id=' }) -replace '^session_id=', '')
                if ($sid) { $tf = Get-ChildItem (Join-Path $HOME '.claude\projects') -Recurse -Filter "$sid.jsonl" -ErrorAction SilentlyContinue | Select-Object -First 1; if ($tf) { $trans += $tf.FullName } }
            }
        }
    }
    $todo = ($informes | Where-Object { Test-Path $_ } | ForEach-Object { [IO.File]::ReadAllText($_, [Text.Encoding]::UTF8) }) -join "`n"
    $rotos = @([regex]::Matches($todo, '(?m)^\|[^|]*\|[^|]*\|[^|]*\|\s*\**\s*ROTO')).Count
    # Conteo solo de esta corrida: el veredicto del agente se compara con SU tabla, no con el acumulado
    $rotosRun = @([regex]::Matches($inf, '(?m)^\|[^|]*\|[^|]*\|[^|]*\|\s*\**\s*ROTO')).Count
    $secRun = (($inf -split '(?m)^(?=## )') | Where-Object { $_ -match '^## Faltantes' }) -join "`n"
    $faltasAltasRun = @([regex]::Split($secRun, '(?m)^(?=###\s+FALTA-)') | Where-Object { $_ -match '^###\s+FALTA-' -and $_ -match '(?i)severidad:\s*\**\s*(cr.tica|alta)' }).Count
    $iF = $(if (($mF = [regex]::Match($todo, '(?m)^## Faltantes')).Success) { $mF.Index } else { -1 })
    if ($iF -ge 0) {
        $secF = (($todo -split '(?m)^(?=## )') | Where-Object { $_ -match '^## Faltantes' }) -join "`n"
        $bloques = [regex]::Split($secF, '(?m)^(?=###\s+FALTA-)') | Where-Object { $_ -match '^###\s+FALTA-' }
        $faltas = @($bloques).Count
        $faltasAltas = @($bloques | Where-Object { $_ -match '(?i)severidad:\s*\**\s*(cr.tica|alta)' }).Count
    } else { $problemas.Add('encargo de barrido sin seccion "## Faltantes" en el informe') }
    if ($Transcript -and (Test-Path $Transcript)) {
        $urlBase = ''; $mu = [regex]::Match($enc, 'URL de pruebas:\s*(https?://[^/\s)]+)'); if ($mu.Success) { $urlBase = $mu.Groups[1].Value }
        $cov = @(& (Join-Path $PSScriptRoot 'qa-cobertura.ps1') -Evidencia $evids -Transcript $trans -Informe $informes -Base $urlBase)
        $excluirNombres = @([regex]::Matches($enc, '(?m)^-\s*Excluir elementos:\s*(.+)$') | ForEach-Object { $_.Groups[1].Value -split ',' } | ForEach-Object { $_.Trim().ToLower() } | Where-Object { $_ })
        $excluir = @([regex]::Matches($enc, '(?m)^-\s*Excluir:\s*(.+)$') | ForEach-Object { $_.Groups[1].Value -split '[,\s]+' } | Where-Object { $_ -match '^/' })
        # Alcance: si el encargo limita la corrida a ciertas pantallas, solo esas cuentan para la cobertura (exacto; ':id' para rutas dinamicas)
        $alcance = @([regex]::Matches($enc, '(?m)^-\s*Alcance:\s*(.+)$') | ForEach-Object { $_.Groups[1].Value -split ',' } | ForEach-Object { $_.Trim().TrimEnd('/') } | Where-Object { $_ -match '^/' })
        foreach ($l in $cov) {
            if ($l -match '^(pantallas_visitadas|enlaces_internos|elementos_inventario|filas_barrido)=') { $cobertura.Add($l) }
            if ($l -match '^pantalla_no_visitada=(.+)$') {
                $r = $Matches[1]; $exc = $false
                foreach ($x in $excluir) { if ($r -eq $x -or $r.StartsWith($x.TrimEnd('/') + '/')) { $exc = $true } }
                if ($alcance.Count -gt 0 -and -not ($alcance -contains $r.TrimEnd('/'))) { $exc = $true }
                if (-not $exc) { $problemas.Add("barrido: pantalla sin visitar $r") }
            }
            if ($l -match '^sin_cubrir=(.+)$') {
                $item = $Matches[1]; $exc = $false
                foreach ($x in $excluir) { if ($item.StartsWith($x + ' |')) { $exc = $true } }
                foreach ($x in $excluirNombres) { if ($item.ToLower().Contains('"' + $x + '"')) { $exc = $true } }
                if ($alcance.Count -gt 0) { $rIt = ($item -split ' \| ', 2)[0].Trim().TrimEnd('/'); if (-not ($alcance -contains $rIt)) { $exc = $true } }
                if (-not $exc) { $problemas.Add("barrido: elemento sin probar $item") }
            }
        }
    }
}

# 5. Veredicto calculado (casos obligatorios + barrido + faltantes)
$mv = [regex]::Match($inf, 'VEREDICTO:\s*(PASA|FALLA|BLOQUEADO)')
$vAgente = if ($mv.Success) { $mv.Groups[1].Value } else { 'SIN_VEREDICTO' }
$oblig = @($casos.Keys | Where-Object { $casos[$_] } | ForEach-Object { $res[$_] })
$vCalc = if (($oblig -contains 'FALLA') -or $rotos -gt 0 -or $faltasAltas -gt 0) { 'FALLA' }
         elseif (($oblig -contains 'BLOQUEADO') -or ($oblig -contains $null)) { 'BLOQUEADO' } else { 'PASA' }
if ($vAgente -eq 'SIN_VEREDICTO') { $problemas.Add('el informe no tiene linea VEREDICTO') }
else {
    $vRun = if (($oblig -contains 'FALLA') -or $rotosRun -gt 0 -or $faltasAltasRun -gt 0) { 'FALLA' }
            elseif (($oblig -contains 'BLOQUEADO') -or ($oblig -contains $null)) { 'BLOQUEADO' } else { 'PASA' }
    if ($vAgente -ne $vRun) { $problemas.Add("veredicto del agente ($vAgente) no cuadra con su tabla ($vRun)") }
}

# 6. Revision visual: al menos una imagen vista por caso PASA/FALLA (y por pantalla en barrido)
$imagenes = -1
$necesarias = @($res.Values | Where-Object { $_ -ne 'BLOQUEADO' }).Count
if ($Transcript -and (Test-Path $Transcript)) {
    $imagenes = @(Select-String -Path $Transcript -Pattern '"type":"image"').Count
    if ($imagenes -lt $necesarias) { $problemas.Add("revision visual insuficiente: $imagenes imagenes vistas para $necesarias casos PASA/FALLA") }
} else { $problemas.Add('no se encontro la transcripcion para verificar la revision visual') }

# 7. Errores de consola capturados por el navegador (no depende del agente)
$errores = @()
foreach ($f in Get-ChildItem $Evidencia -Filter 'console-*.log' -ErrorAction SilentlyContinue) {
    foreach ($l in [IO.File]::ReadAllLines($f.FullName)) {
        if ($l -match 'favicon\.ico') { continue }
        if ($l -match '\[ERROR\]\s*(.+)') {
            $msg = $Matches[1]
            $ruta = ''
            if ($msg -match '@\s*https?://[^/\s]+(/[^\s:]*)') { $ruta = $Matches[1] }
            $msg = $msg -replace '@\s*https?://\S+', '' -replace '%[cs]', '' -replace '\s+background:.*$', ''
            if ($ruta -and $ruta -notmatch '^/_next/') { $msg = $msg.Trim() + ' (' + $ruta + ')' }
            $errores += $msg.Trim()
        }
    }
}
$errores = @($errores | Select-Object -Unique)

$soloCobertura = @($problemas | Where-Object { $_ -notmatch '^barrido: ' }).Count -eq 0
$final = if ($problemas.Count -eq 0) { $vCalc } elseif ($soloCobertura -and $vCalc -ne 'FALLA') { 'INCOMPLETO' } elseif ($soloCobertura) { 'FALLA' } else { 'INVALIDO' }
"veredicto_agente=$vAgente"
"veredicto_calculado=$vCalc"
"veredicto_final=$final"
"casos=$($casos.Count) obligatorios=$(@($casos.Values | Where-Object { $_ }).Count) en_informe=$($res.Count)"
if ($esBarrido) { "barrido=si rotos=$rotos faltantes=$faltas faltantes_altos=$faltasAltas"; foreach ($c in $cobertura) { $c } }
"imagenes_vistas=$imagenes necesarias=$necesarias"
"errores_consola_unicos=$($errores.Count)"
"problemas_auditoria=$($problemas.Count)"
foreach ($p in $problemas) { "problema=$p" }
'---'
'## Errores de consola (extraidos automaticamente de la evidencia)'
if ($errores.Count -eq 0) { '(ninguno, sin contar favicon)' } else { foreach ($e in $errores) { '- ' + $e } }
