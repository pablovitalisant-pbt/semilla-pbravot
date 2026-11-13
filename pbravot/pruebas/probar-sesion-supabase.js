// probar-sesion-supabase.js - Prueba de qa-prod-renovar.js con sesion Supabase (sin red externa).
// Verifica: sin token -> BLOQUEADO claro; token valido -> rol correcto; token de otro rol -> BLOQUEADO;
// token rechazado por Supabase -> BLOQUEADO con status.
// Uso: node pbravot/pruebas/probar-sesion-supabase.js
const pwCore = require(require('path').join(__dirname, '..', 'playwright-core-local.js'));
const http = require('http');
const fs = require('fs');
const os = require('os');
const path = require('path');
const { execFile } = require('child_process');
const { promisify } = require('util');
const execFileAsync = promisify(execFile);

const fallos = [];
function ok(cond, msg) { if (!cond) fallos.push(msg); console.log((cond ? 'OK   ' : 'FALLA') + ' ' + msg); }
function json(res, code, body) { res.writeHead(code, { 'Content-Type': 'application/json' }); res.end(JSON.stringify(body)); }

function levantar(handler) {
  return new Promise((r) => { const s = http.createServer(handler); s.listen(0, '127.0.0.1', () => r({ s, puerto: s.address().port })); });
}

(async () => {
  const app = await levantar((req, res) => {
    res.writeHead(200, { 'Content-Type': 'text/html' });
    res.end('<!doctype html><script>const t=new URLSearchParams(location.search).get("tok");if(t)localStorage.setItem("sb-ref-auth-token",JSON.stringify({access_token:t,refresh_token:"r"}));</script><h1>app</h1>');
  });
  const api = await levantar((req, res) => {
    const a = String(req.headers.authorization || '');
    if (req.url.startsWith('/rest/v1/perfiles')) {
      if (a === 'Bearer token-bueno') return json(res, 200, [{ rol: 'admin' }]);
      if (a === 'Bearer token-otro') return json(res, 200, [{ rol: 'operador' }]);
      return json(res, 401, { message: 'JWT expired' });
    }
    return json(res, 404, {});
  });
  const appBase = 'http://127.0.0.1:' + app.puerto + '/';
  const rd = JSON.stringify({ tipo: 'supabase', url: 'http://127.0.0.1:' + api.puerto, anonKey: 'anon', tabla: 'perfiles', campo: 'rol' });
  const canal = ['C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe', 'C:\\Program Files (x86)\\Google\\Chrome\\Application\\chrome.exe', path.join(process.env.LOCALAPPDATA || '', 'Google\\Chrome\\Application\\chrome.exe')].some((p) => fs.existsSync(p)) ? 'chrome' : 'msedge';
  const perfiles = [];
  const renovar = path.join(__dirname, '..', 'qa-prod-renovar.js');
  const correr = async (tok, rol) => {
    const url = appBase + (tok ? '?tok=' + tok : '');
    const perfil = fs.mkdtempSync(path.join(os.tmpdir(), 'pbravot-perfil-'));
    perfiles.push(perfil);
    try {
      const { stdout } = await execFileAsync(process.execPath, [renovar, pwCore, canal, perfil, url, '-', rol, '-', url, rd], { encoding: 'utf8', timeout: 45000 });
      return JSON.parse(stdout.trim().split('\n').pop());
    } catch (e) { return { ok: false, motivo: 'proceso fallo: ' + ((e.stdout || '') + (e.stderr || '') || e.message) }; }
  };

  const sinToken = await correr('', 'admin');
  console.log('  -> ' + JSON.stringify(sinToken));
  ok(sinToken.ok === false && /no encuentro la sesion de Supabase/i.test(sinToken.motivo || ''), 'sin sesion en localStorage: BLOQUEADO con mensaje claro');

  const bueno = await correr('token-bueno', 'admin');
  console.log('  -> ' + JSON.stringify(bueno));
  ok(bueno.ok === true && bueno.rol === 'admin', 'token valido y rol de la tabla: PASA');

  const otro = await correr('token-otro', 'admin');
  console.log('  -> ' + JSON.stringify(otro));
  ok(otro.ok === false && /rol "operador"/.test(otro.motivo || ''), 'sesion de otro rol: BLOQUEADO e informa el rol real');

  const malo = await correr('token-malo', 'admin');
  console.log('  -> ' + JSON.stringify(malo));
  ok(malo.ok === false && /respondio 401/.test(malo.motivo || ''), 'token rechazado por Supabase: BLOQUEADO con el status');

  // qa-prod-sesion.ps1: el JS embebido importa un storage-state (cookies + localStorage) y verifica el rol.
  const ps = fs.readFileSync(path.join(__dirname, '..', 'qa-prod-sesion.ps1'), 'utf8');
  const i = ps.indexOf("@'") + 2, j = ps.indexOf("\n'@ | Set-Content");
  const jsSesion = path.join(os.tmpdir(), 'pb-sesion-supabase-test.js');
  fs.writeFileSync(jsSesion, ps.slice(i, j));
  const estado = path.join(os.tmpdir(), 'pb-estado-' + process.pid + '.json');
  const estadoSin = path.join(os.tmpdir(), 'pb-estado-sin-' + process.pid + '.json');
  fs.writeFileSync(estado, JSON.stringify({ cookies: [], origins: [{ origin: appBase.replace(/\/$/, ''), localStorage: [{ name: 'sb-ref-auth-token', value: JSON.stringify({ access_token: 'token-bueno' }) }] }] }));
  fs.writeFileSync(estadoSin, JSON.stringify({ cookies: [], origins: [] }));
  const correrSesion = async (importar) => {
    const perfil = fs.mkdtempSync(path.join(os.tmpdir(), 'pbravot-sesion-'));
    perfiles.push(perfil);
    try {
      const { stdout } = await execFileAsync(process.execPath, [jsSesion, pwCore, canal, perfil, appBase + 'login', 'admin', importar, '127.0.0.1', '-', rd], { encoding: 'utf8', timeout: 60000 });
      return { code: 0, salida: stdout };
    } catch (e) { return { code: e.code || 1, salida: (e.stdout || '') + (e.stderr || '') }; }
  };
  const okSesion = await correrSesion(estado);
  console.log('  -> sesion code=' + okSesion.code + ' | ' + JSON.stringify(okSesion.salida.split('\n').filter((l) => /dentro=|persiste|como_el_humo|diag|Error|error/.test(l))));
  ok(okSesion.code === 0 && /dentro=true/.test(okSesion.salida) && /persiste_al_reabrir=true/.test(okSesion.salida) && /como_el_humo=true/.test(okSesion.salida), 'qa-prod-sesion (Supabase): importa localStorage y verifica el rol en el perfil de QA');
  const sinSesion = await correrSesion(estadoSin);
  console.log('  -> sin sesion code=' + sinSesion.code + ' | ' + JSON.stringify(sinSesion.salida.split('\n').filter((l) => /dentro=|diag|Error|error/.test(l))));
  ok(sinSesion.code === 3 && /dentro=false/.test(sinSesion.salida), 'qa-prod-sesion (Supabase): sin token avisa con exit 3');
  fs.rmSync(estado, { force: true }); fs.rmSync(estadoSin, { force: true }); fs.rmSync(jsSesion, { force: true });

  app.s.close(); api.s.close();
  for (const p of perfiles) { try { fs.rmSync(p, { recursive: true, force: true }); } catch (e) { } }
  if (fallos.length) { console.log('\n' + fallos.length + ' FALLA(S)'); process.exit(1); }
  console.log('\nTODAS LAS PRUEBAS PASARON');
  process.exit(0);
})().catch((e) => { console.error('ERROR: ' + e.message); process.exit(1); });
