# Prueba de la decision de qa-ciclo.ps1 en Ejecutar: mismas ramas y una sola lectura de cada colaborador.
# Antes de la limpieza pt-s1 falla: Get-AccionCorrida se llama hasta 2 veces y ServidorCaido hasta 2 por corrida.
$ErrorActionPreference = 'Stop'
function Assert($c, [string]$m) { if (-not $c) { Write-Host "FALLA: $m"; exit 1 }; Write-Host "ok: $m" }
$root = Join-Path $env:TEMP ('pbravot-dec-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
$repo = Join-Path $root 'repo'; New-Item -ItemType Directory -Force -Path (Join-Path $repo '.pbravot') | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $root 'logs'), (Join-Path $root 'qa') | Out-Null

# En modo solo-funciones qa-ciclo.ps1 retorna antes de Ejecutar: se extrae el texto de la funcion.
$env:PBRAVOT_QA_SOLO_FUNCIONES = '1'
. (Join-Path $PSScriptRoot '..\qa-ciclo.ps1') -Repo $repo -Name 'dec' -DtDir $root
$env:PBRAVOT_QA_SOLO_FUNCIONES = ''
$ls = [IO.File]::ReadAllLines((Join-Path $PSScriptRoot '..\qa-ciclo.ps1'))
$i = -1; for ($k = 0; $k -lt $ls.Count; $k++) { if ($ls[$k] -like 'function Ejecutar(*') { $i = $k; break } }
Assert ($i -ge 0) 'qa-ciclo.ps1 define function Ejecutar'
$j = $i + 1; while ($ls[$j] -ne '}') { $j++ }
Invoke-Expression ($ls[$i..$j] -join "`n")
$MaxCorridas = 1

# Colaboradores simulados: cuentan llamadas y devuelven lo que fija cada escenario.
$script:nAccion = 0; $script:nCaido = 0; $script:nLevantar = 0; $script:nCorrer = 0
function Get-AccionCorrida($kv, [string]$n) { $script:nAccion++; return $script:accionStub }
function ServidorCaido([string]$md) { $script:nCaido++; return $script:caidoStub }
function Correr([string]$n) { $script:nCorrer++; $h = $script:kvBase.Clone(); return $h }
function Levantar { $script:nLevantar++; $script:motivoLevantar = 'prueba'; return $true }
function Save-Intento([string]$n) { return 1 }
function Log([string]$m) { return $m }
function Cabecera { return '' }
function Cuerpo([string]$modo) { return '' }

function Escenario($kv, [string]$accion, [bool]$caido) {
    $script:kvBase = $kv; $script:accionStub = $accion; $script:caidoStub = $caido
    $script:nAccion = 0; $script:nCaido = 0; $script:nLevantar = 0; $script:nCorrer = 0
    $script:bloqueoLogin = $false; $script:parar = $false
    return Ejecutar 'dec' 'todo'
}

# 1. Sin sesion de Claude Code: para todo, sin reintento ni consultas al servidor.
$r = Escenario @{ causa = 'autenticacion'; veredicto_final = 'BLOQUEADO' } 'login_claude' $false
Assert ($script:parar -eq $true) 'autenticacion: parar'
Assert ($script:nCorrer -eq 1) "autenticacion: una corrida (fue $script:nCorrer)"
Assert ($script:nAccion -eq 1) "autenticacion: Get-AccionCorrida una vez (fue $script:nAccion)"
Assert ($script:nCaido -eq 0) "autenticacion: ServidorCaido no se consulta (fue $script:nCaido)"

# 2. Login de cuentas sinteticas fallido: bloquea sin consultar el servidor.
$r = Escenario @{ veredicto_final = 'BLOQUEADO' } 'bloqueo_login' $false
Assert ($script:bloqueoLogin -eq $true) 'bloqueo_login: marca'
Assert ($script:nAccion -eq 1) "bloqueo_login: Get-AccionCorrida una vez (fue $script:nAccion)"
Assert ($script:nCaido -eq 0) "bloqueo_login: ServidorCaido no se consulta (fue $script:nCaido)"
Assert ($script:nCorrer -eq 1) "bloqueo_login: una corrida (fue $script:nCorrer)"

# 3. Barrido parcial con servidor arriba: INCOMPLETO.
$r = Escenario @{ veredicto_final = 'BLOQUEADO' } 'barrido_parcial' $false
Assert ($r['veredicto_final'] -eq 'INCOMPLETO') 'barrido_parcial arriba: INCOMPLETO'
Assert ($script:nAccion -eq 1) "barrido_parcial arriba: Get-AccionCorrida una vez (fue $script:nAccion)"
Assert ($script:nCaido -eq 1) "barrido_parcial arriba: ServidorCaido una vez (fue $script:nCaido)"
Assert ($script:nCorrer -eq 1) "barrido_parcial arriba: una corrida (fue $script:nCorrer)"

# 4. Barrido parcial con servidor caido: levanta y repite.
$r = Escenario @{ veredicto_final = 'BLOQUEADO' } 'barrido_parcial' $true
Assert ($script:nAccion -eq 1) "barrido_parcial caido: Get-AccionCorrida una vez (fue $script:nAccion)"
Assert ($script:nCaido -eq 1) "barrido_parcial caido: ServidorCaido una vez (fue $script:nCaido)"
Assert ($script:nLevantar -eq 1) "barrido_parcial caido: levanta (fue $script:nLevantar)"
Assert ($script:nCorrer -eq 2) "barrido_parcial caido: repite (fue $script:nCorrer)"

# 5. BLOQUEADO/INVALIDO con servidor arriba: repite sin levantar.
$r = Escenario @{ veredicto_final = 'BLOQUEADO' } 'reintentar' $false
Assert ($script:nAccion -eq 1) "reintentar arriba: Get-AccionCorrida una vez (fue $script:nAccion)"
Assert ($script:nCaido -eq 1) "reintentar arriba: ServidorCaido una vez (fue $script:nCaido)"
Assert ($script:nLevantar -eq 0) "reintentar arriba: no levanta (fue $script:nLevantar)"
Assert ($script:nCorrer -eq 2) "reintentar arriba: repite (fue $script:nCorrer)"

# 6. Otro veredicto con servidor caido: levanta y repite.
$r = Escenario @{ veredicto_final = 'PASA' } 'seguir' $true
Assert ($script:nAccion -eq 1) "PASA caido: Get-AccionCorrida una vez (fue $script:nAccion)"
Assert ($script:nCaido -eq 1) "PASA caido: ServidorCaido una vez (fue $script:nCaido)"
Assert ($script:nLevantar -eq 1) "PASA caido: levanta (fue $script:nLevantar)"
Assert ($script:nCorrer -eq 2) "PASA caido: repite (fue $script:nCorrer)"

# 7. Otro veredicto con servidor arriba: no repite.
$r = Escenario @{ veredicto_final = 'PASA' } 'seguir' $false
Assert ($script:nAccion -eq 1) "PASA arriba: Get-AccionCorrida una vez (fue $script:nAccion)"
Assert ($script:nCaido -eq 1) "PASA arriba: ServidorCaido una vez (fue $script:nCaido)"
Assert ($script:nLevantar -eq 0) "PASA arriba: no levanta (fue $script:nLevantar)"
Assert ($script:nCorrer -eq 1) "PASA arriba: una corrida (fue $script:nCorrer)"

Remove-Item $root -Recurse -Force -ErrorAction SilentlyContinue
Write-Host 'RESULTADO: decision-ejecutar OK'
exit 0
