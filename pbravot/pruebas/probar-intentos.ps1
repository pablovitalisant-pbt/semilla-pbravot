# Prueba renombrado de salidas antes de un reintento y suma de costos por intento.
$ErrorActionPreference = 'Stop'
function Assert($c, [string]$m) { if (-not $c) { Write-Host "FALLA: $m"; exit 1 }; Write-Host "ok: $m" }
$utf8 = New-Object Text.UTF8Encoding $false
$root = Join-Path $env:TEMP ('pbravot-int-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
$repo = Join-Path $root 'repo'; New-Item -ItemType Directory -Force -Path (Join-Path $repo '.pbravot') | Out-Null
[IO.File]::WriteAllText((Join-Path $repo '.pbravot\qa-entorno.json'), '{"url":"http://127.0.0.1:1","comando":"node server.js"}', $utf8)
$logDir = Join-Path $root 'logs'; $qaDir = Join-Path $root 'qa'
New-Item -ItemType Directory -Force -Path $logDir, (Join-Path $qaDir 'p\evidencia') | Out-Null
$env:PBRAVOT_QA_SOLO_FUNCIONES = '1'
. (Join-Path $PSScriptRoot '..\qa-ciclo.ps1') -Repo $repo -Name 'p' -DtDir $root

foreach ($f in 'qa-p.md', 'qa-p.done', 'qa-p.auditoria.txt', 'qa-p.json') {
    [IO.File]::WriteAllText((Join-Path $logDir $f), "cost_usd=0.14`n", $utf8)
}
[IO.File]::WriteAllText((Join-Path $qaDir 'p\evidencia\QA-01.png'), 'x', $utf8)
$n = Save-Intento 'p'
Assert ($n -eq 1) "primer intento: $n"
foreach ($f in 'qa-p.intento1.md', 'qa-p.intento1.done', 'qa-p.intento1.auditoria.txt', 'qa-p.intento1.json') {
    Assert (Test-Path (Join-Path $logDir $f)) "existe $f"
}
Assert (Test-Path (Join-Path $qaDir 'p-intento1\evidencia\QA-01.png')) 'evidencia movida a p-intento1'
Assert (-not (Test-Path (Join-Path $logDir 'qa-p.md')) -and -not (Test-Path (Join-Path $qaDir 'p'))) 'originales renombrados, no copiados'

[IO.File]::WriteAllText((Join-Path $logDir 'qa-p.done'), "cost_usd=0.20`n", $utf8)
$n = Save-Intento 'p'
Assert ($n -eq 2) "segundo intento: $n"
$costo = Get-CostoTotal @('p')
Assert ($costo -eq '0.34') "costo total de la corrida y sus intentos: $costo"

$env:PBRAVOT_QA_SOLO_FUNCIONES = ''
Remove-Item $root -Recurse -Force -ErrorAction SilentlyContinue
Write-Host 'RESULTADO: intentos OK'
exit 0
