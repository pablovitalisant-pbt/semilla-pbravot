# probar-vite-entorno.ps1 - Verifica que qa-entorno.ps1 funcione con un proyecto Vite
# (variables VITE_*, comando `npm run dev -- --port N --strictPort`) y que las guardas sigan cortando.
$ErrorActionPreference = 'Stop'
$qaEntorno = Join-Path $PSScriptRoot '..\qa-entorno.ps1'
$utf8 = New-Object Text.UTF8Encoding $false
$fallos = 0
function Ok([bool]$cond, [string]$msg) { if ($cond) { "OK   $msg" } else { "FALLA $msg"; $script:fallos++ } }
function Correr([string]$repo, [string]$accion, [string]$dt) {
    $prev = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    try { $sal = (& powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File $qaEntorno -Repo $repo -Accion $accion -DtDir $dt 2>&1 | Out-String); $code = $LASTEXITCODE }
    finally { $ErrorActionPreference = $prev }
    return [pscustomobject]@{ salida = $sal; code = $code }
}

$puerto = 34671
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('pbravot-vite-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path (Join-Path $tmp '.pbravot') | Out-Null
try {
    # Servidor "tipo Vite": solo responde si el entorno de pruebas llego bien; queda vivo hasta que lo maten.
    $server = @'
import http from 'node:http';
const i = process.argv.indexOf('--port');
const puerto = i > 0 ? Number(process.argv[i + 1]) : 0;
const malo = [];
if (process.env.VITE_SUPABASE_URL !== 'https://pruebas.example.com') malo.push('VITE_SUPABASE_URL');
if (process.env.VITE_FLAGS_ON !== 'dashboard_v2') malo.push('VITE_FLAGS_ON');
if (String(process.env.DATABASE_URL || '').includes('prod.example.com')) malo.push('DATABASE_URL apunta a produccion');
if (malo.length) { console.error('ENV MAL: ' + malo.join(', ')); process.exit(9); }
http.createServer((q, r) => { r.writeHead(200, { 'content-type': 'text/html' }); r.end('<!doctype html><h1>vite ok</h1>'); }).listen(puerto, '127.0.0.1');
'@
    Set-Content -Path (Join-Path $tmp 'server.mjs') -Value $server -Encoding utf8
    Set-Content -Path (Join-Path $tmp 'package.json') -Value '{ "name": "fixture-vite", "private": true, "type": "module", "scripts": { "dev": "node server.mjs" } }' -Encoding utf8
    Set-Content -Path (Join-Path $tmp '.env.local') -Value @'
VITE_SUPABASE_URL=https://prod.example.com
VITE_SUPABASE_PUBLISHABLE_KEY=clave-publica
TEST_SUPABASE_URL=https://pruebas.example.com
DATABASE_URL=postgresql://usuario:clave@prod.example.com:5432/app
TEST_DATABASE_URL=postgresql://usuario:clave@localhost:5432/app_test
'@ -Encoding utf8
    $cfgOk = @"
{
  "url": "http://localhost:$puerto",
  "comando": "npm run dev -- --port $puerto --strictPort",
  "envArchivos": [".env.local"],
  "envDesde": { "VITE_SUPABASE_URL": "TEST_SUPABASE_URL", "DATABASE_URL": "TEST_DATABASE_URL" },
  "env": { "VITE_FLAGS_ON": "dashboard_v2" },
  "guardas": [ { "var": "DATABASE_URL", "distintoDe": "DATABASE_URL" } ],
  "produccion": ["prod.example.com"],
  "timeoutSeg": 60
}
"@
    Set-Content -Path (Join-Path $tmp '.pbravot\qa-entorno.json') -Value $cfgOk -Encoding utf8

    # Guarda: sin envDesde, VITE_SUPABASE_URL apunta al mismo host que la original -> no levanta
    $cfgMala = @"
{
  "url": "http://localhost:$puerto",
  "comando": "npm run dev -- --port $puerto --strictPort",
  "envArchivos": [".env.local"],
  "guardas": [ { "var": "VITE_SUPABASE_URL", "distintoDe": "VITE_SUPABASE_URL" } ],
  "produccion": ["prod.example.com"],
  "timeoutSeg": 30
}
"@
    Set-Content -Path (Join-Path $tmp '.pbravot\qa-entorno.json') -Value $cfgMala -Encoding utf8
    $rMala = Correr $tmp 'levantar' (Join-Path $tmp '_dt')
    Ok ($rMala.code -ne 0 -and $rMala.salida -match 'GUARDA') 'guarda con VITE_*: se niega a levantar si apunta al mismo host'

    # Produccion en una variable -> no levanta
    $cfgProd = $cfgOk -replace '"VITE_FLAGS_ON": "dashboard_v2"', '"VITE_FLAGS_ON": "https://prod.example.com"'
    Set-Content -Path (Join-Path $tmp '.pbravot\qa-entorno.json') -Value $cfgProd -Encoding utf8
    $rProd = Correr $tmp 'levantar' (Join-Path $tmp '_dt')
    Ok ($rProd.code -ne 0 -and $rProd.salida -match 'dominio de produccion') 'produccion: una variable con dominio de produccion no levanta'

    # Comando Vite (npm run dev -- --port N --strictPort): levanta solo si el entorno VITE_* es el de pruebas
    Set-Content -Path (Join-Path $tmp '.pbravot\qa-entorno.json') -Value $cfgOk -Encoding utf8
    $rOk = Correr $tmp 'levantar' (Join-Path $tmp '_dt')
    Ok ($rOk.code -eq 0 -and $rOk.salida -match 'levantado=') 'Vite: npm run dev -- --port N --strictPort levanta y responde'
    if (Test-Path (Join-Path $tmp '_dt\qa\entorno\levantar.ps1')) {
        $lanz = Get-Content (Join-Path $tmp '_dt\qa\entorno\levantar.ps1') -Raw
        Ok ($lanz -notmatch '://') 'levantar.ps1 no escribe secretos (la URL de la base no queda en texto plano)'
    }
    $r = $null
    try { $r = Invoke-WebRequest "http://localhost:$puerto" -UseBasicParsing -TimeoutSec 10 } catch { }
    Ok ($r -and $r.Content -match 'vite ok') 'la app responde con el entorno VITE_* de pruebas aplicado'
    $rStop = Correr $tmp 'detener' (Join-Path $tmp '_dt')
    Start-Sleep 1
    $sigue = [bool](Get-NetTCPConnection -LocalPort $puerto -State Listen -ErrorAction SilentlyContinue)
    Ok (-not $sigue) 'detener deja el puerto libre'
} finally {
    $pidFile = Join-Path $tmp '_dt\qa\entorno\servidor.pid'
    if (Test-Path $pidFile) { $spid = Get-Content $pidFile -ErrorAction SilentlyContinue; if ($spid) { & taskkill.exe /F /T /PID $spid 2>$null | Out-Null } }
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
if ($fallos) { "`n$fallos FALLA(S)"; exit 1 }
"`nTODAS LAS PRUEBAS PASARON"
