// probar-humo-barreras.js - Prueba negativa de la barrera de red del humo en produccion.
// Demuestra: (a) POST a una RPC no permitida se corta, (b) POST a una RPC permitida pasa,
// (c) PATCH/DELETE a /rest/v1 se cortan, (d) GET pasa, (e) POST a otro host se corta.
// Prueba las dos barreras por separado: qa-prod-solo-lectura.js (init script) y la regla de
// route de qa-prod-mecanico.js (qa-prod-barrera.js). No usa red externa: dos servidores locales.
// Uso: node pbravot/pruebas/probar-humo-barreras.js
const pwCore = require(require('path').join(__dirname, '..', 'playwright-core-local.js'));
const { chromium } = require(pwCore);const http = require('http');
const fs = require('fs');
const os = require('os');
const path = require('path');
const { permitido } = require('../qa-prod-barrera.js');

const fallos = [];
function ok(cond, msg) { if (!cond) fallos.push(msg); console.log((cond ? 'OK   ' : 'FALLA') + ' ' + msg); }

function servidor(etiqueta) {
  const log = [];
  const s = http.createServer((req, res) => {
    log.push(req.method + ' ' + req.url);
    res.setHeader('Access-Control-Allow-Origin', '*');
    res.setHeader('Access-Control-Allow-Methods', 'GET,POST,PATCH,DELETE,OPTIONS');
    res.setHeader('Access-Control-Allow-Headers', '*');
    if (req.method === 'OPTIONS') { res.writeHead(204); return res.end(); }
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end('{"ok":true}');
  });
  return new Promise((r) => s.listen(0, '127.0.0.1', () => r({ s, log, puerto: s.address().port, etiqueta })));
}

(async () => {
  const app = await servidor('app');
  const api = await servidor('api');
  const appUrl = 'http://127.0.0.1:' + app.puerto + '/';
  const apiUrl = 'http://127.0.0.1:' + api.puerto;
  // El mapa usa el host de la URL (incluye puerto cuando no es el estandar).
  const mapa = {}; mapa['127.0.0.1:' + api.puerto] = '^/rest/v1/rpc/(permitida|otra_lectura)$';

  const canal = ['C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe', 'C:\\Program Files (x86)\\Google\\Chrome\\Application\\chrome.exe', path.join(process.env.LOCALAPPDATA || '', 'Google\\Chrome\\Application\\chrome.exe')].some((p) => fs.existsSync(p)) ? 'chrome' : 'msedge';

  async function correr(conInit) {
    const browser = await chromium.launch({ channel: canal, headless: true });
    const ctx = await browser.newContext();
    if (conInit) {
      const pre = path.join(os.tmpdir(), 'pb-pre-' + process.pid + '.js');
      fs.writeFileSync(pre, 'window.__pbPermitirPost = ' + JSON.stringify(mapa) + ';\n' + fs.readFileSync(path.join(__dirname, '..', 'qa-prod-solo-lectura.js'), 'utf8'));
      await ctx.addInitScript({ path: pre });
    }
    await ctx.route('**/*', (route) => permitido(route.request().method(), route.request().url(), mapa, appUrl) ? route.continue() : route.abort());
    const page = await ctx.newPage();
    await page.goto(appUrl);
    const r = await page.evaluate(async ({ apiUrl }) => {
      const out = {};
      const intento = async (n, fn) => { try { const x = await fn(); out[n] = 'paso ' + x.status; } catch (e) { out[n] = 'cortado'; } };
      const f = (metodo, ruta) => fetch(apiUrl + ruta, { method: metodo, body: metodo === 'GET' ? undefined : '{}', headers: { 'content-type': 'text/plain' } });
      await intento('rpc_no_permitida', () => f('POST', '/rest/v1/rpc/no_permitida'));
      await intento('rpc_permitida', () => f('POST', '/rest/v1/rpc/permitida'));
      await intento('patch_rest', () => f('PATCH', '/rest/v1/perfiles'));
      await intento('delete_rest', () => f('DELETE', '/rest/v1/perfiles'));
      await intento('get_rest', () => f('GET', '/rest/v1/perfiles'));
      await intento('post_otro_host', () => fetch(location.origin + '/rest/v1/rpc/permitida', { method: 'POST', body: '{}', headers: { 'content-type': 'text/plain' } }));
      return out;
    }, { apiUrl });
    await browser.close();
    return r;
  }

  const conInit = await correr(true);
  ok(conInit.rpc_no_permitida === 'cortado', 'init script: POST a RPC no permitida cortado');
  ok(conInit.rpc_permitida.startsWith('paso 200'), 'init script: POST a RPC permitida pasa');
  ok(conInit.patch_rest === 'cortado' && conInit.delete_rest === 'cortado', 'init script: PATCH y DELETE a /rest/v1 cortados');
  ok(conInit.get_rest.startsWith('paso 200'), 'init script: GET a /rest/v1 pasa');
  ok(conInit.post_otro_host === 'cortado', 'init script: POST a un host no permitido cortado');

  const sinInit = await correr(false);
  ok(sinInit.rpc_no_permitida === 'cortado', 'route: POST a RPC no permitida cortado');
  ok(sinInit.rpc_permitida.startsWith('paso 200'), 'route: POST a RPC permitida (cross-origin) pasa');
  ok(sinInit.patch_rest === 'cortado' && sinInit.delete_rest === 'cortado', 'route: PATCH y DELETE a /rest/v1 cortados');
  ok(sinInit.get_rest.startsWith('paso 200'), 'route: GET a /rest/v1 pasa');
  ok(sinInit.post_otro_host === 'cortado', 'route: POST a un host no permitido cortado');

  const apiRecibidas = api.log.filter((x) => !x.startsWith('OPTIONS'));
  ok(!apiRecibidas.includes('POST /rest/v1/rpc/no_permitida'), 'el servidor de la API nunca recibio la RPC no permitida');
  ok(apiRecibidas.includes('POST /rest/v1/rpc/permitida'), 'el servidor de la API recibio la RPC permitida');
  ok(apiRecibidas.includes('GET /rest/v1/perfiles'), 'el servidor de la API recibio el GET');
  ok(!apiRecibidas.some((x) => x.startsWith('PATCH') || x.startsWith('DELETE')), 'el servidor de la API no recibio PATCH ni DELETE');

  // Regla pura: compatibilidad del string historico (host de la app) y del mapa por host.
  ok(permitido('POST', appUrl + 'api/accion', '^/api/accion$', appUrl) === true, 'string historico: POST a la app permitido');
  ok(permitido('POST', apiUrl + '/rest/v1/rpc/permitida', '^/api/accion$', appUrl) === false, 'string historico: POST cross-origin no permitido');
  ok(permitido('POST', apiUrl + '/rest/v1/rpc/permitida', mapa, appUrl) === true, 'mapa por host: POST permitido');
  ok(permitido('POST', apiUrl + '/rest/v1/rpc/otra', mapa, appUrl) === false, 'mapa por host: ruta no listada cortada');

  app.s.close(); api.s.close();
  if (fallos.length) { console.log('\n' + fallos.length + ' FALLA(S)'); process.exit(1); }
  console.log('\nTODAS LAS PRUEBAS PASARON');
  process.exit(0);
})().catch((e) => { console.error('ERROR: ' + e.message); process.exit(1); });
