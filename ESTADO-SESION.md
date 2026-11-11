# Estado del trabajo — Método pBravoT (QA)

> Traspaso para la siguiente sesión de Claude. Actualizado: 2026-11-10 23:50 (Chile).
> Fuente de la verdad: esta carpeta en el PC de Pablo (`C:\Users\pablo\Documents\METODOLOGIAS\semilla-pbravot`).
> GitHub (`pablovitalisant-pbt/semilla-pbravot`, privado) debe quedar SIEMPRE igual a local.
> Instalación en `~/.claude` con `instalar-semilla.ps1 -Force` (sin `-Force` pregunta y se cancela).

## Lo que Pablo quiere (en sus palabras, resumido)

Un agente que revise la UI y asegure que **todo está y todo funciona**, para que cuando Pablo abra
la app en producción funcione "de una y al toque", sin que él tenga que descubrir botones que
faltan o cosas desconectadas. Quiere que sea **simple**. Está muy molesto porque la etapa de QA se
volvió compleja y tomó todo el día. **No hacer nada que no pida explícitamente; preguntar antes de
lanzarse a construir.** Comunicación: directa, corta, sin el widget de preguntas.

## Hecho y funcionando (verificado)

1. **Claude-Mem, cli-bridge y drawio eliminados**; PBT-IA renombrado a pBravoT; Modo PowerShell por
   defecto; keys en DPAPI (`%LOCALAPPDATA%\pbravot\secrets`).
2. **QA en entorno de pruebas (Fase E)** — `pbravot/qa-entorno.ps1`, `qa.ps1`, `qa-auditar.ps1`,
   `qa-agente.md`. Guardas anti-producción, validación del encargo, auditoría mecánica.
3. **Barrido de UI** (sección `## Barrido` en el encargo) — `qa-cobertura.ps1` mide cobertura real,
   `qa-continuar.ps1` encadena corridas. En Arjun: 3 corridas → 65/68 elementos; 5 ROTO, de los que
   2 eran falsos positivos (el Director debe verificar cada ROTO).
4. **Registro y gate** — `qa-registrar.ps1` escribe cada hallazgo en `QA-REGISTRO.md` del repo e
   instala hook pre-commit que bloquea commits con pendientes `(alta)`/`(critica)` abiertos
   (permite commits que solo tocan `QA-REGISTRO.md`, `BUGS.md` o `.pbravot/`).
5. **Humo de solo lectura en producción** — `qa-prod.ps1` + `qa-prod-guardia.ps1` (hook de
   navegación) + `qa-prod-solo-lectura.js` (corta POST/PUT/PATCH/DELETE/beacon/submit salvo
   `permitirPost`) + `qa-prod-agente.md`. Las 3 barreras probadas: nada que no sea GET sale del
   navegador; navegar fuera del host o a `/api/...`/logout queda bloqueado.

## A medio hacer (último cambio, SIN probar de punta a punta)

`qa-prod.ps1` se reescribió para hacer **pasadas por rol** y usar un **navegador de QA con perfil
persistente por rol** (`%LOCALAPPDATA%\pbravot\navegador-qa\<rol>`), en vez de cookies guardadas:

- Pasada `anon` (sin sesión) + una pasada por cada rol de `humoProd.roles`.
- Antes de cada pasada por rol, `qa-prod-renovar.js` hace GET a `humoProd.sesionUrl`
  (`/api/auth/session` en Auth.js): **verificado** que renueva la cookie (+30 días) y devuelve el
  rol. Navegar páginas NO renueva la sesión en Arjun (su `proxy.ts` llama `auth()` a mano).
- `qa-prod-sesion.ps1 -Repo <repo> -Rol <rol>` (nuevo): Pablo inicia sesión UNA vez por app y rol
  en el navegador de QA. `-Importar <storage.json>` migra una sesión guardada antes.
- Parsean sin errores; **falta**: instalar (`instalar-semilla.ps1 -Force`), correr
  `qa-prod.ps1 -Repo C:\Users\pablo\Documents\app-arjun-v2\app-arjun-v2 -Name prod-roles1` y
  verificar el resultado de cada pasada.

Estado de sesiones de Arjun:
- **operador**: ya importada al navegador de QA (`navegador-qa\operador`), verificada dentro (rol
  "operador"). También queda el secreto viejo `PBRAVOT_PROD_SESION_APP_ARJUN_V2_OPERADOR.dpapi`
  (se puede borrar después de probar).
- **admin**: FALTA. A las 23:46 quedaba abierta una ventana del script VIEJO esperando que Pablo
  entre como admin y presione Enter; si lo hizo, existe
  `%LOCALAPPDATA%\pbravot\secrets\PBRAVOT_PROD_SESION_APP_ARJUN_V2_ADMIN.dpapi` y hay que
  importarlo: descifrar con `Get-PBravoTSecret` a un json temporal y correr
  `qa-prod-sesion.ps1 -Repo <arjun> -Rol admin -Importar <tmp.json>` (borrar el tmp). Si no existe,
  Pablo corre `qa-prod-sesion.ps1 -Repo <arjun> -Rol admin` y entra con SU cuenta admin.

Config de Arjun (`app-arjun-v2\.pbravot\qa-entorno.json`, bloque `humoProd`): roles admin
(debeVer Inversión, Usuarios) y operador (noDebeVer Inversión, Usuarios); 11 privadas
(`/inversion-mercaderia` y `/usuarios` solo admin); `permitirPost` para movimientos, detalle de
bodegas/módulos e inversión (este último sin verificar); `sesionUrl` + `rolCampo`.

## Pendientes

1. Terminar y probar lo de arriba (pasadas por rol). Después, commit + push de la semilla y
   comprobar local = GitHub = `~/.claude` por hash.
2. Pablo pidió que QA sea **simple**. Propuesta ya planteada y NO aprobada: un solo comando
   `qa.ps1 -Repo <repo>` que levante el entorno, arme el encargo desde el PRD, encadene corridas
   hasta 100 % de cobertura, re-pruebe cada ROTO antes de reportarlo y apague todo. **Preguntar a
   Pablo antes de hacerlo.**
3. Documentar en `PBRAVOT-QA.md` `sesionUrl`/`rolCampo` y `qa-prod-renovar.js` (la sección 7 ya
   describe pasadas por rol y navegador de QA).
4. `instrucciones-claude-chat.md` cambió hoy; Pablo ya lo pegó en sus Claudes (23:04). Si cambia
   de nuevo, avisarle.

## Arjun (app-arjun-v2) — bugs reales abiertos en QA-REGISTRO.md

Bloquean commits de código (hook) hasta arreglarlos:
- (alta) `/movimientos` "Cargar más" repite filas (cursor del servidor OK; bug del cliente).
- (alta) Packing negativo se guarda (`lib/actions/productos.ts` no valida).
- (alta) POST `/salidas` responde 500 con stock insuficiente.
- (media) El menú muestra "Usuarios" al operador → 403 en cada pantalla
  (`components/DashboardShell.tsx` sin filtro de rol; `proxy.ts` bloquea no-admin).
- (media) Falta campo fecha en entrada manual (PRD 5.4). (media) key duplicada de React.
Commits locales de Arjun sin push: `1b99433`, `bde7ddb`, `c4a7609` (+ cambio sin commit en
`.pbravot/qa-entorno.json`). **Push a main despliega en Vercel → aplicar Señal 3.**
Otra sesión del Director puede estar trabajando en Arjun: coordinar.
