// qa-prod-renovar.js - Metodo pBravoT. Antes de cada pasada por rol del humo en produccion:
// abre el perfil del navegador de QA de ese rol, consulta (GET, solo lectura) la URL de sesion de
// la app, lo que ademas RENUEVA la sesion (Auth.js re-emite la cookie con nueva expiracion), y
// comprueba que la sesion es del rol esperado.
// Uso: node qa-prod-renovar.js <playwright-core> <channel> <perfil> <urlSesion> <campoRol|-> <rol>
// Salida: una linea JSON { ok, motivo, rol, expira }
const { chromium } = require(process.argv[2]);
(async () => {
  const [, , , channel, perfil, url, campo, rol] = process.argv;
  const ctx = await chromium.launchPersistentContext(perfil, { channel, headless: true });
  let out;
  try {
    const r = await ctx.request.get(url, { headers: { 'cache-control': 'no-cache' } });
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
  await ctx.close();
  console.log(JSON.stringify(out));
})();
