// qa-prod-solo-lectura.js - Metodo pBravoT, humo en produccion.
// Se inyecta en cada pagina antes que sus scripts (--init-script de Playwright MCP).
// Segunda barrera de solo lectura: corta toda peticion que no sea GET/HEAD/OPTIONS
// (fetch, XMLHttpRequest, sendBeacon) y todo envio de formulario. La primera barrera es
// que el agente no tiene herramientas para clic ni teclado.
(function () {
  var TAG = '[pbravot-solo-lectura] bloqueado';
  var OK = { GET: 1, HEAD: 1, OPTIONS: 1 };
  // Lecturas por POST que la pagina hace sola al abrirse, declaradas por el proyecto en
  // humoProd.permitirPost: { "<host>": "<regex de pathname>" }. El host puede ser el de la app
  // (server actions de Next.js) o el de una API cross-origin (RPC de lectura de Supabase).
  // Solo POST y solo esas rutas; PUT/PATCH/DELETE nunca.
  var PERMITIR = window.__pbPermitirPost || null;
  function permitido(m, u) {
    if (OK[m]) return true;
    if (m !== 'POST' || !PERMITIR) return false;
    try {
      var x = new URL(u, location.href);
      var re = PERMITIR[x.host.toLowerCase()] || PERMITIR[x.hostname.toLowerCase()];
      return !!re && new RegExp(re).test(x.pathname);
    } catch (e) { return false; }
  }
  function aviso(m, u) { try { console.warn(TAG + ' ' + m + ' ' + u); } catch (e) {} }

  var f = window.fetch;
  if (f) {
    window.fetch = function (input, init) {
      var m = ((init && init.method) || (input && input.method) || 'GET').toUpperCase();
      var u = typeof input === 'string' ? input : (input && input.url) || '';
      if (!permitido(m, u)) {
        aviso(m, u);
        return Promise.reject(new TypeError('pbravot: solo lectura'));
      }
      return f.apply(this, arguments);
    };
  }

  var open = XMLHttpRequest.prototype.open, send = XMLHttpRequest.prototype.send;
  XMLHttpRequest.prototype.open = function (m, u) {
    this.__pbm = String(m || 'GET').toUpperCase(); this.__pbu = u;
    return open.apply(this, arguments);
  };
  XMLHttpRequest.prototype.send = function () {
    if (!permitido(this.__pbm, this.__pbu)) { aviso(this.__pbm, this.__pbu); throw new Error('pbravot: solo lectura'); }
    return send.apply(this, arguments);
  };

  if (navigator.sendBeacon) {
    navigator.sendBeacon = function (u) { aviso('BEACON', u); return false; };
  }

  document.addEventListener('submit', function (e) {
    aviso('SUBMIT', (e.target && e.target.action) || '');
    e.preventDefault(); e.stopImmediatePropagation();
  }, true);
  HTMLFormElement.prototype.submit = function () { aviso('SUBMIT', this.action || ''); };
  HTMLFormElement.prototype.requestSubmit = function () { aviso('SUBMIT', this.action || ''); };
})();
