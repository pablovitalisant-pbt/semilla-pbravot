# Prueba deteccion de login fallido de cuentas sinteticas: BLOQUEADO no se reintenta.
$ErrorActionPreference = 'Stop'
function Assert($c, [string]$m) { if (-not $c) { Write-Host "FALLA: $m"; exit 1 }; Write-Host "ok: $m" }
$utf8 = New-Object Text.UTF8Encoding $false
$root = Join-Path $env:TEMP ('pbravot-login-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
$repo = Join-Path $root 'repo'; New-Item -ItemType Directory -Force -Path (Join-Path $repo '.pbravot') | Out-Null
[IO.File]::WriteAllText((Join-Path $repo '.pbravot\qa-entorno.json'), '{"url":"http://127.0.0.1:1","comando":"node server.js"}', $utf8)
$logDir = Join-Path $root 'logs'; $qaDir = Join-Path $root 'qa'
New-Item -ItemType Directory -Force -Path $logDir, $qaDir | Out-Null
$env:PBRAVOT_QA_SOLO_FUNCIONES = '1'
. (Join-Path $PSScriptRoot '..\qa-ciclo.ps1') -Repo $repo -Name 'login' -DtDir $root

[IO.File]::WriteAllText((Join-Path $logDir 'qa-login.md'), "## Resultado`n- QA-01 (obligatorio) FALLA`n- Error: Credenciales invalidas o usuario inactivo (401 en /api/auth/callback/credentials)`n", $utf8)
$kv = @{ veredicto_final = 'BLOQUEADO' }
Assert ((Get-AccionCorrida $kv 'login') -eq 'bloqueo_login') 'BLOQUEADO por credenciales no se reintenta'

[IO.File]::WriteAllText((Join-Path $logDir 'qa-otro.md'), "- El boton no responde`n", $utf8)
Assert ((Get-AccionCorrida $kv 'otro') -eq 'reintentar') 'BLOQUEADO sin login si se reintenta'
Assert ((Get-AccionCorrida @{ veredicto_final = 'FALLA' } 'otro') -eq 'seguir') 'FALLA no se reintenta aqui'
Assert ((Get-AccionCorrida @{ veredicto_final = 'INVALIDO' } 'otro') -eq 'reintentar') 'INVALIDO si se reintenta'
Assert ((Get-AccionCorrida @{ causa = 'autenticacion'; veredicto_final = 'BLOQUEADO' } 'otro') -eq 'login_claude') 'sesion de Claude vencida manda'

$env:PBRAVOT_QA_SOLO_FUNCIONES = ''
Remove-Item $root -Recurse -Force -ErrorAction SilentlyContinue
Write-Host 'RESULTADO: login-fallido OK'
exit 0
