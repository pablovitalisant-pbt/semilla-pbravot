// qa-prod-renovar.js - Metodo pBravoT. Antes de cada pasada por rol del humo en produccion:
// abre el perfil del navegador de QA de ese rol y comprueba que la sesion es del rol esperado.
//   Auth.js: consulta (GET) sesionUrl, lo que ademas RENUEVA la cookie, y compara rolCampo.
//   Supabase: lee el access token del localStorage (sb-<ref>-auth-token) y consulta el rol por REST (GET).
// Uso: node qa-prod-renovar.js <playwright-core> <channel> <perfil> <urlSesion|-> <campoRol|-> <rol>
//         <cookiesFile|-> <urlApp> <rolDesdeJson|->
// Salida: una linea JSON { ok, motivo, rol, expira }
const { chromium } = require(process.argv[2]);
const fs = require('fs');
const VENCE_SESION_S = 30 * 24 * 3600;
(async () => {
  const [, , , channel, perfil, url, campo, rol, cookiesFile, appUrl, rolDesdeJson] = process.argv;
  const ctx = await chromium.launchPersistentContext(perfil, { channel, headless: true });
  // Sesion guardada por qa-prod-sesion.ps1 (archivo temporal descifrado de DPAPI): se inyecta antes de consultar
  if (cookiesFile && cookiesFile !== '-' && fs.existsSync(cookiesFile)) { try { await ctx.addCookies(JSON.parse(fs.readFileSync(cookiesFile, 'utf8'))); } catch (e) { } }
  let rd = null; try { if (rolDesdeJson && rolDesdeJson !== '-') rd = JSON.parse(rolDesdeJson); } catch (e) { }
  const fijarVencimiento = async (host) => {
    const e = Math.floor(Date.now() / 1000) + VENCE_SESION_S;
    const s = (await ctx.cookies()).filter(c => host.endsWith((c.domain || '').replace(/^\./, '')) && !(c.expires > 0)).map(c => ({ ...c, expires: e }));
    if (s.length) await ctx.addCookies(s);
  };
  const tokenSupabase = async () => {
    const pg = ctx.pages()[0] || await ctx.newPage();
    try { await pg.goto(appUrl || url, { waitUntil: 'domcontentloaded', timeout: 30000 }); } catch (e) { }
    return pg.evaluate(() => {
      const re = /^sb-.*-auth-token(\.\d+)?$/;
      for (let i = 0; i < localStorage.length; i++) {
        const k = localStorage.key(i); if (!re.test(k)) continue;
        try { const v = JSON.parse(localStorage.getItem(k)); const t = v && (v.access_token || (v.currentSession && v.currentSession.access_token)); if (t) return t; } catch (e) { }
      }
      return '';
    }).catch(() => '');
  };
  const verificarSupabase = async () => {
    const token = await tokenSupabase();
    if (!token) return { ok: false, motivo: 'no encuentro la sesion de Supabase en el navegador de QA (clave sb-<ref>-auth-token): la sesion se cerro o vencio' };
    const base = String(rd.url || '').replace(/\/+$/, '');
    if (!base) return { ok: false, motivo: 'humoProd.rolDesde.url esta vacio' };
    const tabla = rd.tabla || 'perfiles', campoRol = rd.campo || 'rol';
    const u = base + '/rest/v1/' + encodeURIComponent(tabla) + '?select=' + encodeURIComponent(campoRol) + '&limit=1';
    try {
      const r = await ctx.request.get(u, { headers: { apikey: String(rd.anonKey || ''), authorization: 'Bearer ' + token, 'cache-control': 'no-cache' } });
      if (r.status() >= 400) return { ok: false, motivo: 'Supabase respondio ' + r.status() + ' al consultar el rol de la sesion (token vencido o RLS): repetir qa-prod-sesion.ps1' };
      const b = await r.json().catch(() => null);
      const v = b && b[0] ? b[0][campoRol] : undefined;
      if (v === undefined || v === null) return { ok: false, motivo: 'la tabla ' + tabla + ' no devolvio el campo ' + campoRol + ' (RLS o fila ausente)' };
      if (String(v) !== rol) return { ok: false, motivo: 'la sesion es del rol "' + v + '", no de "' + rol + '"', rol: v };
      return { ok: true, rol: v, expira: null };
    } catch (e) { return { ok: false, motivo: 'no se pudo consultar la sesion: ' + e.message }; }
  };
  let out;
  try {
    if (rd && rd.tipo === 'supabase') out = await verificarSupabase();
    else {
      const r = await ctx.request.get(url, { headers: { 'cache-control': 'no-cache' } });
      // next-auth v4 reemite la cookie de sesion sin vencimiento: se le vuelve a poner 30 dias para que no se pierda al cerrar
      await fijarVencimiento(new URL(url).host);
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
    }
  } catch (e) { out = { ok: false, motivo: 'no se pudo consultar la sesion: ' + e.message }; }
  if (out && out.ok && cookiesFile && cookiesFile !== '-') { try { const host = new URL(appUrl || url).host; const e = Math.floor(Date.now() / 1000) + VENCE_SESION_S; const cs = (await ctx.cookies()).filter(c => host.endsWith((c.domain || '').replace(/^\./, ''))).map(c => (c.expires > 0 ? c : { ...c, expires: e })); fs.writeFileSync(cookiesFile, JSON.stringify(cs)); } catch (e) { } }
  await ctx.close();
  console.log(JSON.stringify(out));
})();
