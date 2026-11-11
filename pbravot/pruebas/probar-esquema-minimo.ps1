# Prueba esquemaMinimo: chequeo separable (sin red), mensaje claro y .done BLOQUEADO.
$ErrorActionPreference = 'Stop'
function Assert($c, [string]$m) { if (-not $c) { Write-Host "FALLA: $m"; exit 1 }; Write-Host "ok: $m" }
$utf8 = New-Object Text.UTF8Encoding $false
$root = Join-Path $env:TEMP ('pbravot-esq-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
$repo = Join-Path $root 'repo'; New-Item -ItemType Directory -Force -Path (Join-Path $repo '.pbravot') | Out-Null
[IO.File]::WriteAllText((Join-Path $repo '.pbravot\qa-entorno.json'), '{"url":"http://127.0.0.1:1","comando":"node server.js"}', $utf8)
$logDir = Join-Path $root 'logs'; $qaDir = Join-Path $root 'qa'
New-Item -ItemType Directory -Force -Path $logDir, $qaDir | Out-Null
$env:PBRAVOT_QA_SOLO_FUNCIONES = '1'
. (Join-Path $PSScriptRoot '..\qa-entorno.ps1') -Repo $repo -Accion estado -DtDir $root

$cfg = '{"esquemaMinimo":{"var":"DATABASE_URL","tablas":["usuarios","empresas"]}}' | ConvertFrom-Json
$falta = @(Get-FaltantesEsquema -Cfg $cfg -Consultar { param($t) $t -eq 'usuarios' })
Assert ($falta.Count -eq 1 -and $falta[0] -eq 'empresas') "detecta faltantes sin red: $($falta -join ',')"
$falta = @(Get-FaltantesEsquema -Cfg $cfg -Consultar { param($t) $true })
Assert ($falta.Count -eq 0) 'sin faltantes cuando todas existen'
$falta = @(Get-FaltantesEsquema -Cfg ([pscustomobject]@{}) -Consultar { param($t) $false })
Assert ($falta.Count -eq 0) 'sin esquemaMinimo no chequea'

# --- .mjs embebido de qa-entorno: neon 1.x (q.query), 0.x (q(...)) y error con causa visible
$js = Join-Path $root 'esquema-check.mjs'
$t = [IO.File]::ReadAllText((Join-Path $PSScriptRoot '..\qa-entorno.ps1'), [Text.Encoding]::UTF8)
$a = $t.IndexOf("`$jsTxt = @'"); $a = $t.IndexOf("`n", $a) + 1
$b = $t.IndexOf("`n'@", $a)
Assert ($a -gt 0 -and $b -gt $a) 'se extrae el .mjs embebido'
[IO.File]::WriteAllText($js, $t.Substring($a, $b - $a), $utf8)

function NuevoModulo([string]$version, [string]$logica) {
    $nm = Join-Path $repo 'node_modules\@neondatabase\serverless'
    New-Item -ItemType Directory -Force -Path $nm | Out-Null
    [IO.File]::WriteAllText((Join-Path $repo 'package.json'), '{"name":"prueba","version":"1.0.0"}', $utf8)
    [IO.File]::WriteAllText((Join-Path $nm 'package.json'), ('{"name":"@neondatabase/serverless","version":"' + $version + '","main":"index.js"}'), $utf8)
    [IO.File]::WriteAllText((Join-Path $nm 'index.js'), $logica, $utf8)
}
function Ejecutar([string]$tabla) {
    $old = $env:DATABASE_URL; $env:DATABASE_URL = 'postgres://u:secret@db.invalid/x'
    try { return (@(& node $js $repo 'DATABASE_URL' $tabla 2>&1) -join '').Trim() } finally { $env:DATABASE_URL = $old }
}

$neon1 = @'
function filas(text, params) {
  if (text.indexOf('to_regclass') >= 0) return [{ r: params[0] === 'public.usuarios' ? 'usuarios' : null }];
  return params[0] === 'usuarios' ? [{ nspname: 'public' }] : [];
}
function neon(url) {
  const q = function () { throw new Error('This function can now be called only as a tagged-template function'); };
  q.query = async function (text, params) { return filas(text, params); };
  return q;
}
module.exports = { neon };
'@
NuevoModulo '1.0.2' $neon1
Assert ((Ejecutar 'usuarios') -eq 'existe') '1.x: existe con q.query'
Assert ((Ejecutar 'empresas') -eq 'falta') '1.x: falta con q.query'
Assert ((Ejecutar 'public.usuarios') -eq 'existe') '1.x: calificada usa to_regclass'

$neon0 = @'
function filas(text, params) {
  if (text.indexOf('to_regclass') >= 0) return [{ r: params[0] === 'public.usuarios' ? 'usuarios' : null }];
  return params[0] === 'usuarios' ? [{ nspname: 'public' }] : [];
}
function neon(url) {
  return async function (text, params) { return filas(text, params); };
}
module.exports = { neon };
'@
NuevoModulo '0.9.3' $neon0
Assert ((Ejecutar 'usuarios') -eq 'existe') '0.x: existe con llamada directa'
Assert ((Ejecutar 'empresas') -eq 'falta') '0.x: falta con llamada directa'

$err = @'
function neon(url) {
  const q = function () { throw new Error('x'); };
  q.query = async function () {
    const e = new Error('connect ECONNREFUSED postgres://u:secret@db.host:5432/x timeout');
    e.code = 'ECONNREFUSED';
    throw e;
  };
  return q;
}
module.exports = { neon };
'@
NuevoModulo '1.0.2' $err
$o = Ejecutar 'usuarios'
Assert ($o -match '^error=ECONNREFUSED:connect ECONNREFUSED \[url\] timeout') "error con causa real: $o"
Assert ($o -notmatch '://' -and $o -notmatch 'secret') "el error no filtra la URL: $o"

. (Join-Path $PSScriptRoot '..\qa-ciclo.ps1') -Repo $repo -Name 'esq' -DtDir $root
$mot = Get-MotivoLevantar @('esquema=ok', 'levantado=NO motivo=base de pruebas sin esquema (faltan: empresas). Resetear la rama de pruebas desde su padre.')
Assert ($mot -eq 'base de pruebas sin esquema (faltan: empresas). Resetear la rama de pruebas desde su padre.') "motivo extraido: $mot"
Fin 'BLOQUEADO' @("motivo=$mot")
$d = [IO.File]::ReadAllText((Join-Path $logDir 'qa-ciclo-esq.done'), [Text.Encoding]::UTF8)
Assert ($d -match '(?m)^veredicto_final=BLOQUEADO\r?$') 'qa-ciclo termina BLOQUEADO'
Assert ($d -match '(?m)^motivo=base de pruebas sin esquema \(faltan: empresas\)') "el .done conserva el motivo: $d"
$env:PBRAVOT_QA_SOLO_FUNCIONES = ''
Remove-Item $root -Recurse -Force -ErrorAction SilentlyContinue
Write-Host 'RESULTADO: esquema-minimo OK'
exit 0
