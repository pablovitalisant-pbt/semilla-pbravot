// playwright-core-local.js - Ubica el playwright-core que trae Playwright MCP (lo instala instalar-semilla.ps1).
// Lo usan las pruebas del repo; no es parte del humo.
const fs = require('fs');
const path = require('path');

function buscar(dir, prof) {
  if (prof > 8) return '';
  let entradas;
  try { entradas = fs.readdirSync(dir, { withFileTypes: true }); } catch (e) { return ''; }
  for (const e of entradas) {
    const p = path.join(dir, e.name);
    if (e.isDirectory()) {
      const r = buscar(p, prof + 1);
      if (r) return r;
    } else if (e.name === 'package.json' && /[\\/]@playwright[\\/]mcp[\\/]package\.json$/.test(p)) {
      try { if (JSON.parse(fs.readFileSync(p, 'utf8')).version === '0.0.85') return path.join(path.dirname(path.dirname(path.dirname(p))), 'playwright-core'); } catch (e) { }
    }
  }
  return '';
}

const base = path.join(process.env.LOCALAPPDATA || '', 'npm-cache', '_npx');
let core = '';
try { for (const d of fs.readdirSync(base)) { core = buscar(path.join(base, d), 0); if (core) break; } } catch (e) { }
if (!core) { console.error('No encuentro Playwright MCP 0.0.85: ejecutar instalar-semilla.ps1'); process.exit(1); }
module.exports = core;
