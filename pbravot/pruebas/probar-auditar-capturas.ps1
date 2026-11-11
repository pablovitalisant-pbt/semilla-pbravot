# Prueba: qa-auditar acepta capturas de pasos <ID>-N.png, sufijos palabra y .png citados en Evidencia.
$ErrorActionPreference = 'Stop'
function Assert($c, [string]$m) { if (-not $c) { Write-Host "FALLA: $m"; exit 1 }; Write-Host "ok: $m" }
$utf8 = New-Object Text.UTF8Encoding $false
$root = Join-Path $env:TEMP ('pbravot-cap-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
$evid = Join-Path $root 'evidencia'
New-Item -ItemType Directory -Force -Path $evid | Out-Null
$auditar = Join-Path $PSScriptRoot '..\qa-auditar.ps1'
$enc = Join-Path $root 'encargo.md'; $inf = Join-Path $root 'informe.md'

[IO.File]::WriteAllText($enc, "## Casos`n`n### QA-X (obligatorio) - alta`n- Dado: algo`n- Cuando: algo`n- Entonces: algo`n", $utf8)
function Informe([string]$ev) {
    [IO.File]::WriteAllText($inf, "VEREDICTO: PASA`n`n## Casos`n| ID | Obligatorio | Resultado | Esperado | Observado | Evidencia |`n|----|-------------|-----------|----------|-----------|-----------|`n| QA-X | Si | PASA | algo | algo | $ev |`n", $utf8)
}
Informe ''
[IO.File]::WriteAllText((Join-Path $root 'visto.jsonl'), '{"type":"image"}' + "`n" + '{"type":"image"}', $utf8)
[IO.File]::WriteAllText((Join-Path $root 'no-visto.jsonl'), '{"type":"text"}', $utf8)

function Audit([string]$transcript) {
    @(& $auditar -Encargo $enc -Informe $inf -Evidencia $evid -Transcript $transcript) | ForEach-Object { "$_" }
}
function Png([string]$n) { [IO.File]::WriteAllText((Join-Path $evid $n), 'x', $utf8) }

# 1. Caso con solo capturas de pasos, ambas vistas -> sin problemas
Png 'QA-X-1.png'; Png 'QA-X-2.png'
$o = Audit (Join-Path $root 'visto.jsonl')
Assert (($o -match '^problemas_auditoria=0$').Count -eq 1) "pasos vistos sin problema: $($o -join ' | ')"

# 2. La captura de paso existe pero no se vio -> problema
$o = Audit (Join-Path $root 'no-visto.jsonl')
Assert (($o -match '^problema=revision visual insuficiente').Count -eq 1) "no vista = problema: $($o -join ' | ')"

# 3. Sin ninguna captura -> problema
Remove-Item (Join-Path $evid '*.png')
$o = Audit (Join-Path $root 'visto.jsonl')
Assert (($o -match '^problema=sin captura ').Count -eq 1) "sin capturas = problema: $($o -join ' | ')"

# 4. Sufijo palabra (<ID>-vendedor.png) -> sin problemas
Png 'QA-X-vendedor.png'
$o = Audit (Join-Path $root 'visto.jsonl')
Assert (($o -match '^problemas_auditoria=0$').Count -eq 1) "sufijo palabra sin problema: $($o -join ' | ')"

# 5. Captura citada de otro caso, vista -> sin problemas
Remove-Item (Join-Path $evid '*.png'); Png 'QA-Y.png'; Informe 'QA-Y.png'
$o = Audit (Join-Path $root 'visto.jsonl')
Assert (($o -match '^problemas_auditoria=0$').Count -eq 1) "citada de otro caso y vista: $($o -join ' | ')"

# 6. Captura citada pero no vista -> problema
$o = Audit (Join-Path $root 'no-visto.jsonl')
Assert (($o -match '^problema=revision visual insuficiente').Count -eq 1) "citada no vista = problema: $($o -join ' | ')"

Remove-Item $root -Recurse -Force -ErrorAction SilentlyContinue
Write-Host 'RESULTADO: capturas OK'
exit 0
