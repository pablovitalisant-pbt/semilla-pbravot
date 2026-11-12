# Prueba MQ-S6: barrido parcial (BLOQUEADO/INVALIDO con avance) se trata como INCOMPLETO; login fallido no.
$ErrorActionPreference = 'Stop'
function Assert($c, [string]$m) { if (-not $c) { Write-Host "FALLA: $m"; exit 1 }; Write-Host "ok: $m" }
$utf8 = New-Object Text.UTF8Encoding $false
$root = Join-Path $env:TEMP ('pbravot-bp-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
$repo = Join-Path $root 'repo'; New-Item -ItemType Directory -Force -Path (Join-Path $repo '.pbravot') | Out-Null
$logDir = Join-Path $root 'logs'; New-Item -ItemType Directory -Force -Path $logDir, (Join-Path $root 'qa') | Out-Null
$env:PBRAVOT_QA_SOLO_FUNCIONES = '1'
. (Join-Path $PSScriptRoot '..\qa-ciclo.ps1') -Repo $repo -Name 'p' -DtDir $root -Barrido
function LeeKv($f) { $kv = @{}; foreach ($l in Get-Content $f) { if ($l -match '^([a-z_]+)=(.*)$' -and -not $kv.ContainsKey($Matches[1])) { $kv[$Matches[1]] = $Matches[2] } }; $kv }

$real = 'C:\Users\pablo\Documents\_dt-vida-digital\logs\qa-barrido-vendedores.done'
if (Test-Path $real) {
    $kv = LeeKv $real
    Assert ((Get-AccionCorrida $kv 'barrido-vendedores') -eq 'barrido_parcial') '.done real (BLOQUEADO/INVALIDO, 13 filas, 5 de 72): barrido_parcial'
} else { Write-Host "aviso: no existe $real, se omite el caso real" }

$kv = @{ veredicto_final = 'INVALIDO'; filas_barrido = '13 rotos=0'; elementos_inventario = '72 cubiertos=5 sin_cubrir=67' }
Assert ((Get-AccionCorrida $kv 'p') -eq 'barrido_parcial') 'sintetico: barrido_parcial'
Assert ((Get-AccionCorrida @{ veredicto_final = 'INVALIDO'; filas_barrido = '13 rotos=2'; elementos_inventario = '72 cubiertos=5' } 'p') -eq 'reintentar') 'con rotos: reintentar'
Assert ((Get-AccionCorrida @{ veredicto_final = 'INVALIDO'; filas_barrido = '0 rotos=0'; elementos_inventario = '72 cubiertos=0' } 'p') -eq 'reintentar') 'sin filas: reintentar'
Assert ((Get-AccionCorrida @{ veredicto_final = 'BLOQUEADO'; filas_barrido = '13 rotos=0'; elementos_inventario = '72 cubiertos=72' } 'p') -eq 'reintentar') 'todo cubierto: reintentar'
Assert ((Get-AccionCorrida @{ veredicto_final = 'BLOQUEADO'; causa = 'autenticacion'; filas_barrido = '13 rotos=0'; elementos_inventario = '72 cubiertos=5' } 'p') -eq 'login_claude') 'autenticacion: no continua'

[IO.File]::WriteAllText((Join-Path $logDir 'qa-p.md'), "Error: CredentialsSignin`n", $utf8)
$kv = @{ veredicto_final = 'BLOQUEADO'; filas_barrido = '13 rotos=0'; elementos_inventario = '72 cubiertos=5' }
Assert ((Get-AccionCorrida $kv 'p') -eq 'bloqueo_login') 'BLOQUEADO por login fallido: bloqueo_login, no continua'

$env:PBRAVOT_QA_SOLO_FUNCIONES = ''
Remove-Item $root -Recurse -Force -ErrorAction SilentlyContinue
Write-Host 'RESULTADO: barrido parcial OK'
exit 0
