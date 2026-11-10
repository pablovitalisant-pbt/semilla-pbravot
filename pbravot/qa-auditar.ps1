# qa-auditar.ps1 - Auditoria mecanica del informe del Agente de QA (Metodo pBravoT).
# No juzga el software: comprueba que el informe sea completo y coherente con la evidencia.
# Si algo no cuadra, el veredicto final es INVALIDO (el Director investiga o repite la Fase E).
#
# Uso: qa-auditar.ps1 -Encargo <md> -Informe <md> -Evidencia <dir> [-Transcript <jsonl>]
# Salida: lineas clave=valor (para .done) y, al final, el bloque "## Errores de consola".
param(
    [Parameter(Mandatory = $true)][string]$Encargo,
    [Parameter(Mandatory = $true)][string]$Informe,
    [Parameter(Mandatory = $true)][string]$Evidencia,
    [string]$Transcript = ''
)
$enc = [IO.File]::ReadAllText($Encargo, [Text.Encoding]::UTF8)
$inf = if (Test-Path $Informe) { [IO.File]::ReadAllText($Informe, [Text.Encoding]::UTF8) } else { '' }
$problemas = New-Object System.Collections.Generic.List[string]

# 1. Casos del encargo: "### QA-01 (obligatorio) ..." / "### QA-07 (no obligatorio) ..."
$casos = [ordered]@{}
foreach ($m in [regex]::Matches($enc, '(?m)^###\s+(QA-[A-Za-z0-9_-]+)\s*\(([^)]*)\)')) {
    $casos[$m.Groups[1].Value] = ($m.Groups[2].Value -notmatch '(?i)no\s+obligatorio')
}
if ($casos.Count -eq 0) { $problemas.Add('encargo sin casos con formato "### QA-xx (obligatorio)"') }

# 2. Resultados del informe: filas "| QA-01 | Si | PASA | ..."
$res = @{}
foreach ($m in [regex]::Matches($inf, '(?m)^\|\s*(QA-[A-Za-z0-9_-]+)\s*\|[^|]*\|\s*(PASA|FALLA|BLOQUEADO)')) {
    $res[$m.Groups[1].Value] = $m.Groups[2].Value
}
foreach ($id in $casos.Keys) { if (-not $res.ContainsKey($id)) { $problemas.Add("falta el caso $id en el informe") } }

# 3. Evidencia: cada caso PASA o FALLA debe tener su captura <ID>.png
foreach ($id in $res.Keys) {
    if ($res[$id] -ne 'BLOQUEADO' -and -not (Test-Path (Join-Path $Evidencia "$id.png"))) { $problemas.Add("sin captura $id.png para un caso $($res[$id])") }
}

# 4. Veredicto: debe cuadrar con la tabla (solo cuentan los obligatorios)
$mv = [regex]::Match($inf, 'VEREDICTO:\s*(PASA|FALLA|BLOQUEADO)')
$vAgente = if ($mv.Success) { $mv.Groups[1].Value } else { 'SIN_VEREDICTO' }
$oblig = @($casos.Keys | Where-Object { $casos[$_] } | ForEach-Object { $res[$_] })
$vCalc = if ($oblig -contains 'FALLA') { 'FALLA' } elseif (($oblig -contains 'BLOQUEADO') -or ($oblig -contains $null)) { 'BLOQUEADO' } else { 'PASA' }
if ($vAgente -eq 'SIN_VEREDICTO') { $problemas.Add('el informe no tiene linea VEREDICTO') }
elseif ($vAgente -ne $vCalc) { $problemas.Add("veredicto del agente ($vAgente) no cuadra con la tabla ($vCalc)") }

# 5. Revision visual: el agente debe haber recibido al menos una imagen por caso PASA/FALLA
$imagenes = -1
$necesarias = @($res.Values | Where-Object { $_ -ne 'BLOQUEADO' }).Count
if ($Transcript -and (Test-Path $Transcript)) {
    $imagenes = @(Select-String -Path $Transcript -Pattern '"type":"image"' -SimpleMatch:$false).Count
    if ($imagenes -lt $necesarias) { $problemas.Add("revision visual insuficiente: $imagenes imagenes vistas para $necesarias casos PASA/FALLA") }
} else { $problemas.Add('no se encontro la transcripcion para verificar la revision visual') }

# 6. Errores de consola capturados por el navegador (los lee el script, no depende del agente)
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

$final = if ($problemas.Count -gt 0) { 'INVALIDO' } else { $vCalc }
"veredicto_agente=$vAgente"
"veredicto_calculado=$vCalc"
"veredicto_final=$final"
"casos=$($casos.Count) obligatorios=$(@($casos.Values | Where-Object { $_ }).Count) en_informe=$($res.Count)"
"imagenes_vistas=$imagenes necesarias=$necesarias"
"errores_consola_unicos=$($errores.Count)"
"problemas_auditoria=$($problemas.Count)"
foreach ($p in $problemas) { "problema=$p" }
'---'
'## Errores de consola (extraidos automaticamente de la evidencia)'
if ($errores.Count -eq 0) { '(ninguno, sin contar favicon)' } else { foreach ($e in $errores) { '- ' + $e } }
