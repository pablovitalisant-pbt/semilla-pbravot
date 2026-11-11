// qa-prod-renovar.js - Metodo pBravoT. Antes de cada pasada por rol del humo en produccion:
// abre el perfil del navegador de QA de ese rol, consulta (GET, solo lectura) la URL de sesion de
// la app, lo que ademas RENUEVA la sesion (Auth.js re-emite la cookie con nueva expiracion), y
// comprueba que la sesion es del rol esperado.
// Uso: node qa-prod-renovar.js <playwright-core> <channel> <perfil> <urlSesion> <campoRol|-> <rol>
// Salida: una linea JSON { ok, motivo, rol, expira }
const { chromium } = require(process.argv[2]);
(async () => {
  const [, , , channel, perfil, url, campo, rol, cookiesFile] = process.argv;
  const ctx = await chromium.launchPersistentContext(perfil, { channel, headless: true });
  // Sesion guardada por qa-prod-sesion.ps1 (archivo temporal descifrado de DPAPI): se inyecta antes de consultar
  if (cookiesFile && cookiesFile !== '-' && require('fs').existsSync(cookiesFile)) { try { await ctx.addCookies(JSON.parse(require('fs').readFileSync(cookiesFile, 'utf8'))); } catch (e) { } }
  let out;
  try {
    const r = await ctx.request.get(url, { headers: { 'cache-control': 'no-cache' } });
    // next-auth v4 reemite la cookie de sesion sin vencimiento: se le vuelve a poner 30 dias para que no se pierda al cerrar
    { const host = new URL(url).host; const e = Math.floor(Date.now() / 1000) + 30 * 24 * 3600; const s = (await ctx.cookies()).filter(c => host.endsWith((c.domain || '').replace(/^\./, '')) && !(c.expires > 0)).map(c => ({ ...c, expires: e })); if (s.length) await ctx.addCookies(s); }
    let body = null;
    try { body = await r.json(); } catch (e) { }
    if (r.status() >= 500) out = { ok: false, motivo: 'la URL de sesion respondio ' + r.status() };
    else if (!body || !body.user) out = { ok: false, motivo: 'no hay sesion iniciada (la sesion se cerro o vencio)' };
    else {
      let v = body;
      if (campo && campo !== '-') for (const k of campo.split('.')) v = v == null ? v : v[k];
      if (campo && campo !== '-' && String(v) !== rol) out = { ok: false, motivo: 'la sesion es del rol "' + v + '", no de "' + rol + '"', rol: v };
      else out = { ok: true, rol: campo && campo !== '-' ? v : rol, expira: body.expires || null };
    }
  } catch (e) { out = { ok: false, motivo: 'no se pudo consultar la sesion: ' + e.message }; }
  if (out && out.ok && cookiesFile && cookiesFile !== '-') { try { const host = new URL(url).host; const e = Math.floor(Date.now() / 1000) + 30 * 24 * 3600; const cs = (await ctx.cookies()).filter(c => host.endsWith((c.domain || '').replace(/^\./, ''))).map(c => (c.expires > 0 ? c : { ...c, expires: e })); require('fs').writeFileSync(cookiesFile, JSON.stringify(cs)); } catch (e) { } }
  await ctx.close();
  console.log(JSON.stringify(out));
})();
