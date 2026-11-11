# qa-prod-sesion.ps1 - Deja iniciada la sesion de un rol en el NAVEGADOR DE QA (Metodo pBravoT).
# El navegador de QA es un Chrome/Edge aparte con perfil propio, uno por rol, en
# %LOCALAPPDATA%\pbravot\navegador-qa\<rol>. Funciona como tu navegador: la sesion queda
# iniciada y la app la renueva sola cada vez que el humo entra. Es aparte de tu Chrome para que
# el agente no tenga acceso a tus otras cuentas (correo, banco, etc.).
# La persona inicia sesion ella misma: la contrasena nunca pasa por la IA ni queda en archivos.
# Se hace UNA vez por app y rol (y de nuevo solo si la sesion se cierra).
#
# Uso: qa-prod-sesion.ps1 -Repo <repo> -Rol <rol> [-Ruta /login]
#      qa-prod-sesion.ps1 -Repo <repo> -Rol <rol> -Importar <json storage-state>   (migracion)
#      qa-prod-sesion.ps1 -Repo <repo> -Rol <rol> -Olvidar   (saca esta app del perfil del rol)
param(
    [Parameter(Mandatory = $true)][string]$Repo,
    [Parameter(Mandatory = $true)][string]$Rol,
    [string]$Ruta = '/login',
    [string]$Importar = '',
    [switch]$Olvidar
)
$ErrorActionPreference = 'Stop'
$Repo = (Resolve-Path $Repo).Path
$cfg = [IO.File]::ReadAllText((Join-Path $Repo '.pbravot\qa-entorno.json'), [Text.Encoding]::UTF8) | ConvertFrom-Json
if (-not $cfg.humoProd -or -not $cfg.humoProd.url) { throw 'qa-entorno.json no tiene "humoProd.url"' }
$rolesCfg = @(); if ($cfg.humoProd.roles) { $rolesCfg = @($cfg.humoProd.roles.PSObject.Properties | ForEach-Object { $_.Name }) }
if ($rolesCfg -notcontains $Rol) { throw "El rol '$Rol' no esta en humoProd.roles ($($rolesCfg -join ', '))" }
$base = ([string]$cfg.humoProd.url).TrimEnd('/')
$hostP = ([Uri]$base).Host.ToLower()
$perfil = Join-Path $env:LOCALAPPDATA ('pbravot\navegador-qa\' + (($Rol -replace '[^A-Za-z0-9]', '_').ToLower()))
$marca = Join-Path $perfil 'pbravot-apps.txt'
New-Item -ItemType Directory -Force -Path $perfil | Out-Null

if ($Olvidar) {
    if (Test-Path $marca) { (Get-Content $marca | Where-Object { $_ -ne $hostP }) | Set-Content $marca -Encoding ASCII }
    "app $hostP olvidada para el rol $Rol (inicia sesion de nuevo para volver a usarla)"; exit 0
}

# playwright-core que trae Playwright MCP (lo deja instalado instalar-semilla.ps1)
$pwPkg = Get-ChildItem (Join-Path $env:LOCALAPPDATA 'npm-cache\_npx') -Recurse -Depth 4 -Filter package.json -ErrorAction SilentlyContinue |
    Where-Object { $_.FullName -match '\\@playwright\\mcp\\package\.json$' -and (Get-Content $_.FullName -Raw) -match '"version":\s*"0\.0\.85"' } | Select-Object -First 1
if (-not $pwPkg) { throw 'No encuentro Playwright MCP 0.0.85. Ejecuta instalar-semilla.ps1 primero.' }
$core = Join-Path (Split-Path (Split-Path (Split-Path $pwPkg.FullName))) 'playwright-core'
$browser = 'msedge'
foreach ($c in "$env:ProgramFiles\Google\Chrome\Application\chrome.exe", "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe", "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe") { if (Test-Path $c) { $browser = 'chrome'; break } }

$tmp = Join-Path $env:TEMP ("pbravot-sesion-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tmp | Out-Null
$js = Join-Path $tmp 'sesion.js'
@'
const { chromium } = require(process.argv[2]);
const fs = require('fs'); const os = require('os'); const path = require('path');
(async () => {
  const [ , , core, channel, perfil, url, rol, importar, hostP, sesion ] = process.argv;
  // Con sesionUrl (ej. /api/auth/session de next-auth) se pregunta a la app si hay usuario.
  const logueado = async (pg) => {
    if (sesion && sesion !== '-') { try { const r = await pg.context().request.get(sesion); const j = await r.json(); const sc = r.headersArray().filter(h => h.name.toLowerCase() === 'set-cookie').map(h => h.value.split(';')[0].split('=')[0] + (/max-age=0|expires=thu, 01 jan 1970/i.test(h.value) ? '(BORRADA)' : (/expires=/i.test(h.value) ? '(con vencimiento)' : '(SIN vencimiento)'))); console.log('  diag: /api/auth/session -> usuario=' + !!(j && j.user) + ' set-cookie=[' + sc.join(', ') + ']'); await fijar(pg.context()); return !!(j && j.user); } catch (e) { console.log('  diag: error ' + e.message); return false; } }
    await pg.goto(url); return new URL(pg.url()).pathname !== new URL(url).pathname;
  };
  const delHost = (c) => (c.domain || '').replace(/^\./, '').endsWith(hostP);
  // next-auth v4 reemite la cookie de sesion SIN vencimiento en cada consulta de sesion: se le vuelve a poner 30 dias
  // para que sobreviva al cerrar el navegador (el servidor igual valida el vencimiento dentro del token).
  const fijar = async (ctx) => { const e = Math.floor(Date.now() / 1000) + 30 * 24 * 3600; const s = (await ctx.cookies()).filter(c => delHost(c) && !(c.expires > 0)).map(c => ({ ...c, expires: e })); if (s.length) await ctx.addCookies(s); };
  // El perfil de QA se usa SOLO en modo headless (como corre el humo): Chrome cifra distinto las cookies con
  // ventana y sin ventana, y mezclar ambos modos en un mismo perfil las pierde.
  const auto = importar && importar !== '-';
  let ck = [];
  if (auto) {
    ck = (JSON.parse(fs.readFileSync(importar, 'utf8')).cookies || []).filter(delHost);
  } else {
    const c0 = await chromium.launchPersistentContext(perfil, { channel, headless: true });
    const ya = await logueado(c0.pages()[0] || await c0.newPage());
    await c0.close();
    if (ya) { console.log('Ya hay sesion iniciada en el navegador de QA para este rol (se verifica igual que se conserve).'); }
    if (!ya) {
    // Login con ventana en un perfil temporal desechable
    const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'pbravot-login-'));
    const cl = await chromium.launchPersistentContext(tmp, { channel, headless: false });
    const p = cl.pages()[0] || await cl.newPage();
    await p.goto(url);
    console.log('Inicia sesion en la ventana con una cuenta del rol: ' + rol);
    console.log('Cuando veas la app ya dentro, vuelve aqui y presiona Enter.');
    await new Promise(r => process.stdin.once('data', r));
    ck = (await cl.cookies()).filter(delHost);
    await cl.close();
    try { fs.rmSync(tmp, { recursive: true, force: true }); } catch (e) { }
    }
  }
  // Cookies sin vencimiento (de sesion) se pierden al cerrar: se guardan con 30 dias (el servidor igual
  // valida el vencimiento que va dentro del token).
  const exp30 = Math.floor(Date.now() / 1000) + 30 * 24 * 3600;
  ck = ck.map(c => (c.expires > 0 ? c : { ...c, expires: exp30 }));
  const c2 = await chromium.launchPersistentContext(perfil, { channel, headless: true });
  if (ck.length) await c2.addCookies(ck);
  const dentro = await logueado(c2.pages()[0] || await c2.newPage());
  console.log('dentro=' + dentro + ' (verificado en modo headless, como corre el humo; cookies del dominio: ' + ck.length + ')');
  await c2.close();
  // Prueba de persistencia: se reabre el perfil (como hara el humo) y se vuelve a comprobar
  const c3 = await chromium.launchPersistentContext(perfil, { channel, headless: true });
  const lista = (await c3.cookies()).filter(delHost).map(c => c.name + '=' + (c.expires > 0 ? new Date(c.expires * 1000).toISOString().slice(0, 10) : 'SIN-VENCIMIENTO')).join(', ');
  const persiste = await logueado(c3.pages()[0] || await c3.newPage());
  await c3.close();
  console.log('persiste_al_reabrir=' + persiste + ' | cookies: ' + (lista || '(ninguna)'));
  // Cuarta comprobacion, igual a la del humo (qa-prod-renovar.js) en un proceso nuevo
  const c4 = await chromium.launchPersistentContext(perfil, { channel, headless: true });
  const r4 = await c4.request.get(sesion, { headers: { 'cache-control': 'no-cache' } }); const j4 = await r4.json().catch(() => ({}));
  console.log('como_el_humo=' + !!(j4 && j4.user) + ' | cookies: ' + (await c4.cookies()).filter(delHost).map(c => c.name).join(', '));
  // Copia de la sesion para el humo: Chrome cifra las cookies amarradas al proceso que las guardo, y el humo lo lanza
  // otro proceso (el Director). qa-prod.ps1 la inyecta desde este archivo cifrado con DPAPI (solo este usuario).
  const todas = (await c4.cookies()).filter(delHost).map(c => (c.expires > 0 ? c : { ...c, expires: Math.floor(Date.now() / 1000) + 30 * 24 * 3600 }));
  console.log('COOKIES_B64=' + Buffer.from(JSON.stringify(todas)).toString('base64'));
  await c4.close();
  process.exit(dentro && persiste ? 0 : 3);
})().catch(e => { console.error(e.message); process.exit(1); });
'@ | Set-Content -Path $js -Encoding ASCII
try {
    $imp = '-'
    if ($Importar) { $imp = Join-Path $tmp 'importar.json'; Copy-Item $Importar $imp }
    $su = '-'; if ($cfg.humoProd.sesionUrl) { $su = if (([string]$cfg.humoProd.sesionUrl).StartsWith('http')) { [string]$cfg.humoProd.sesionUrl } else { $base + $cfg.humoProd.sesionUrl } }
    # La salida se muestra en vivo (incluye la instruccion "presiona Enter"); solo se retiene la linea COOKIES_B64.
    $b64 = $null
    & node $js $core $browser $perfil ($base + $Ruta) $Rol $imp $hostP $su | ForEach-Object { if ($_ -like 'COOKIES_B64=*') { $b64 = $_ } else { Write-Host $_ } }
    $rc = $LASTEXITCODE
    if ($b64) {
        . (Join-Path $PSScriptRoot 'pbravot-perfil.ps1'); Initialize-PBravoTDpapi
        $nombre = 'PBRAVOT_QA_SESION_' + (($hostP + '_' + $Rol) -replace '[^A-Za-z0-9]', '_').ToUpper()
        $json = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($b64.Substring(12)))
        $enc = [Security.Cryptography.ProtectedData]::Protect([Text.Encoding]::UTF8.GetBytes($json), $null, [Security.Cryptography.DataProtectionScope]::CurrentUser)
        $p = Get-PBravoTSecretPath $nombre; New-Item -ItemType Directory -Force -Path (Split-Path $p) | Out-Null
        [IO.File]::WriteAllText($p, [Convert]::ToBase64String($enc))
        "sesion guardada (cifrada con DPAPI) para el humo: $p"
    }
    if ($rc -eq 0) {
        $apps = @(); if (Test-Path $marca) { $apps = @(Get-Content $marca) }
        if ($apps -notcontains $hostP) { ($apps + $hostP) | Set-Content $marca -Encoding ASCII }
        "listo: el navegador de QA del rol $Rol tiene la sesion iniciada en $hostP"
    } elseif ($rc -eq 3) { 'AVISO: la app sigue mostrando el login; no quedo la sesion iniciada. Repite el comando.'; exit 3 }
    else { throw 'no se pudo abrir el navegador de QA' }
} finally {
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
