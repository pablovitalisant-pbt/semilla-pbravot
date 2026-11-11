// qa-prod-mecanico.js - Metodo pBravoT. Humo en produccion SIN IA (0 tokens).
// Revisa con Playwright, de forma determinista, los mismos casos que arma qa-prod.ps1 desde humoProd.
// Solo lectura: a nivel de red se cortan PUT/PATCH/DELETE y todo POST que no este en permitirPost,
// y ademas se inyecta qa-prod-solo-lectura.js (fetch/XHR/beacon/submit).
// No hace clic ni escribe: solo navega a las rutas configuradas y mira.
//
// Uso: node qa-prod-mecanico.js <playwright-core> <encargo.json>
// encargo.json: { canal, perfil ('' = sin sesion), base, login, permitirPost, initScript, evidencia, informe,
//                 casos: [ { id, ruta, tipo: carga|redirigeLogin|oculta|menuVe|menuNoVe, textos: [] } ] }
// Escribe el informe .md (formato que leen qa-auditar/qa-registrar) y una linea JSON de resumen.
const { chromium } = require(process.argv[2]);
const fs = require('fs');
const path = require('path');
const E = JSON.parse(fs.readFileSync(process.argv[3], 'utf8'));
const host = new URL(E.base).host;
const permitir = E.permitirPost ? new RegExp(E.permitirPost) : null;
const IGNORAR = /favicon\.ico|pbravot-solo-lectura|pbravot: solo lectura/;

(async () => {
  fs.mkdirSync(E.evidencia, { recursive: true });
  const opts = { channel: E.canal, headless: true };
  let browser = null, ctx;
  if (E.perfil) ctx = await chromium.launchPersistentContext(E.perfil, opts);
  else { browser = await chromium.launch(opts); ctx = await browser.newContext(); }
  if (E.initScript) await ctx.addInitScript({ path: E.initScript });
  const bloqueados = [];
  await ctx.route('**/*', (route) => {
    const r = route.request(), m = r.method();
    if (m === 'GET' || m === 'HEAD' || m === 'OPTIONS') return route.continue();
    let p = ''; try { p = new URL(r.url()).pathname; } catch (e) { }
    if (m === 'POST' && permitir && permitir.test(p)) return route.continue();
    bloqueados.push(m + ' ' + r.url());
    return route.abort();
  });
  const page = ctx.pages()[0] || await ctx.newPage();
  const consola = new Set();
  page.on('console', (msg) => { if (msg.text().includes('[pbravot-solo-lectura] bloqueado')) bloqueados.push(msg.text().replace('[pbravot-solo-lectura] bloqueado ', '') + ' (en ' + new URL(page.url()).pathname + ')'); if (msg.type() === 'error' && !IGNORAR.test(msg.text())) consola.add(msg.text() + ' (' + (msg.location().url ? new URL(msg.location().url).pathname : page.url()) + ')'); });
  page.on('pageerror', (err) => IGNORAR.test(err.message) || consola.add('JS: ' + err.message + ' (' + new URL(page.url()).pathname + ')'));
  page.on('response', (res) => {
    try { const u = new URL(res.url()); if (u.host === host && res.status() >= 500) consola.add('Failed to load resource: the server responded with a status of ' + res.status() + ' (' + u.pathname + ')'); } catch (e) { }
  });

  async function abrir(ruta) {
    let status = 0;
    try { const r = await page.goto(E.base + ruta, { waitUntil: 'load', timeout: 45000 }); status = r ? r.status() : 0; }
    catch (e) { return { error: e.message.split('\n')[0] }; }
    await page.waitForLoadState('networkidle', { timeout: 10000 }).catch(() => { });
    return { status, ruta: new URL(page.url()).pathname };
  }
  async function visible(t) { return await page.getByText(t).first().isVisible().catch(() => false); }

  const filas = [], defectos = [];
  for (const c of E.casos) {
    const n = consola.size;
    const antes = new Set(consola);
    const a = await abrir(c.tipo.startsWith('menu') ? '/' : c.ruta);
    let ok = false, obs = '';
    if (a.error) obs = 'no cargo: ' + a.error;
    else if (a.status >= 500) obs = 'respondio ' + a.status;
    else if (c.tipo === 'redirigeLogin') { ok = a.ruta === E.login; obs = 'termino en ' + a.ruta; }
    else if (c.tipo === 'oculta') {
      // Next.js con loading.tsx puede responder 200 y mostrar el 404: se juzga por lo que se VE
      const aviso = await page.getByText(/\b40[134]\b|could not be found|not found|no encontrad|no autorizad|unauthorized|forbidden|acceso denegado|sin permiso/i).first().isVisible().catch(() => false);
      const fuga = []; for (const t of c.textos || []) if (await visible(t)) fuga.push(t);
      ok = (a.ruta !== c.ruta || a.status === 401 || a.status === 403 || a.status === 404 || aviso) && fuga.length === 0;
      obs = 'termino en ' + a.ruta + ' (status ' + a.status + ')' + (aviso ? '; muestra aviso de no encontrado/no autorizado' : '') + (fuga.length ? '; SE VEN textos de la pantalla: ' + fuga.join(', ') : '');
    } else if (c.tipo === 'carga' && E.perfil && a.ruta === E.login) obs = 'redirigio al login: la sesion se cerro';
    else {
      const faltan = [], sobran = [];
      for (const t of c.textos || []) { const v = await visible(t); if (c.tipo === 'menuNoVe' ? v : !v) (c.tipo === 'menuNoVe' ? sobran : faltan).push(t); }
      ok = faltan.length === 0 && sobran.length === 0 && (c.tipo !== 'carga' || a.ruta === c.ruta);
      obs = 'termino en ' + a.ruta + ' (status ' + a.status + ')' + (faltan.length ? '; no se ve: ' + faltan.join(', ') : '') + (sobran.length ? '; SE VE: ' + sobran.join(', ') : '');
    }
    // En una pantalla que debe quedar oculta, el 401/403/404 es lo esperado: no es un error de la app
    if (c.tipo === 'oculta') for (const e of [...consola]) if (!antes.has(e)) consola.delete(e);
    if (consola.size > n && c.tipo === 'carga') obs += '; errores nuevos en consola: ' + (consola.size - n);
    const img = c.id + '.png';
    await page.screenshot({ path: path.join(E.evidencia, img) }).catch(() => { });
    filas.push('| ' + c.id + ' | Si | ' + (ok ? 'PASA' : 'FALLA') + ' | ' + c.esperado.replace(/\|/g, '/') + ' | ' + obs.replace(/\|/g, '/') + ' | ' + img + ' |');
    if (!ok) defectos.push('### ' + c.ruta + ' (' + c.tipo + '): ' + obs + '\n- Caso: ' + c.id + '\n- Esperado: ' + c.esperado + '\n- Evidencia: ' + img);  // titulo sin ID: estable entre corridas para no duplicar pendientes
  }
  await ctx.close(); if (browser) await browser.close();

  const v = defectos.length ? 'FALLA' : 'PASA';
  const md = ['VEREDICTO: ' + v, '', '_Revision sin IA (qa-prod-mecanico.js)._', '', '## Casos',
    '| ID | Obligatorio | Resultado | Esperado | Observado | Evidencia |', '|----|-------------|-----------|----------|-----------|-----------|', ...filas, '',
    '## Defectos', defectos.length ? defectos.join('\n\n') : 'Ninguno.', '',
    '## Bloqueos', 'Ninguno.', '',
    '## Limitaciones', '- Escrituras cortadas por la barrera de solo lectura (no son errores de la app): ' + (bloqueados.length ? bloqueados.length + ' (' + [...new Set(bloqueados)].slice(0, 5).join('; ') + ')' : 'ninguna'),
    '', '---', '## Errores de consola (extraidos automaticamente de la evidencia)',
    ...(consola.size ? [...consola].map((e) => '- ' + e) : ['(ninguno, sin contar favicon)']), ''];
  fs.writeFileSync(E.informe, md.join('\n'), 'utf8');
  console.log(JSON.stringify({ veredicto: v, casos: filas.length, fallas: defectos.length, consola: consola.size }));
})().catch((e) => { console.log(JSON.stringify({ veredicto: 'BLOQUEADO', motivo: e.message.split('\n')[0] })); process.exit(1); });
