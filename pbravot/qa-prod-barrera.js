// qa-prod-barrera.js - Metodo pBravoT, humo en produccion.
// Regla de red, compartida por qa-prod-mecanico.js (route) y las pruebas negativas.
// GET/HEAD/OPTIONS siempre pasan. PUT/PATCH/DELETE nunca. POST solo si el host de destino
// esta declarado en permitirPost y su pathname cumple el regex de ese host.
// permitirPost: { "<host>": "<regex de pathname>" }; un string se toma como el host de la app.
function mapaPermitir(permitir, base) {
  if (!permitir) return null;
  if (typeof permitir === 'string') {
    const m = {};
    m[String(base ? new URL(base).host : '').toLowerCase()] = permitir;
    return m;
  }
  const m = {};
  for (const k of Object.keys(permitir)) if (k && permitir[k]) m[k.toLowerCase()] = String(permitir[k]);
  return m;
}

function permitido(method, url, permitir, base) {
  const m = String(method || 'GET').toUpperCase();
  if (m === 'GET' || m === 'HEAD' || m === 'OPTIONS') return true;
  if (m !== 'POST') return false;
  const mapa = mapaPermitir(permitir, base);
  if (!mapa) return false;
  let u;
  try { u = new URL(url, base || undefined); } catch (e) { return false; }
  const re = mapa[u.host.toLowerCase()] || mapa[u.hostname.toLowerCase()];
  if (!re) return false;
  try { return new RegExp(re).test(u.pathname); } catch (e) { return false; }
}

module.exports = { permitido };
