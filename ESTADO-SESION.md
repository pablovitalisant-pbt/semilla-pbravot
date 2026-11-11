# Estado del trabajo — Método pBravoT (QA)

> Traspaso para la siguiente sesión de Claude. Actualizado: 2026-11-10 23:58 (Chile).
> Fuente de la verdad: esta carpeta en el PC de Pablo (`C:\Users\pablo\Documents\METODOLOGIAS\semilla-pbravot`).
> GitHub (`pablovitalisant-pbt/semilla-pbravot`, privado) debe quedar SIEMPRE igual a local.
> Instalación en `~/.claude` con `instalar-semilla.ps1 -Force` (sin `-Force` pregunta y se cancela).

## DECISION 00:14 (Pablo) - rediseno del humo en produccion

Pablo: revisar lo mismo con IA en cada deploy es gasto inutil de tokens. Cancelado el relanzamiento de prod-roles1/2.
Nuevo diseno aprobado:
1. Cada deploy: script SIN IA (Playwright determinista, 0 tokens) revisa todas las pantallas por rol con los mismos casos de humoProd.
2. Agente IA solo sobre pantallas que cambio el deploy (diff desde el ultimo humo que paso); si el commit ya paso, no corre nada.
3. Revision completa con IA solo antes de release (Senal 3).
## ESTADO 2026-11-11 05:15 — TODO CERRADO salvo lo que es de Pablo (leer primero)

- Semilla: humo sin IA + IA solo en pantallas cambiadas + cobertura + commit aprobado no se repite: HECHO
  y probado de punta a punta (incluida la pasada con IA: 2 pantallas, USD 0,15). Arreglos extra: auditor lee
  resultados en negrita; registrador ignora "(sin hallazgo)"; -SoloNuevos tambien en la pasada con IA.
  Local = GitHub = ~/.claude (hash).
- Arjun: 19 defectos corregidos (commit e0c1f73 + docs), QA-REGISTRO con 0 pendientes abiertos.
  9 commits locales SIN push. QA desde afuera: fix-noche2 8/8, fix-noche3 2/2. Suite 733/0.
- DE PABLO: (1) UAT y aprobar el push a main (Senal 3; despues correr qa-prod.ps1 -EsperarDeploy, que
  deberia dar PASA en las 3 pasadas). (2) BACKLOG por decidir: columnas Entro/Salida/Saldo sin
  ajustes ni transferencias; imagenes faltantes en Cloudinary; medir lentitud de busqueda en produccion.
- HECHO 2026-11-11 (aprobado por Pablo): qa-ciclo.ps1 = Fase E en un comando (entorno, encargo con cuentas nuevas, agente, re-prueba de fallas -> INESTABLE si no se repite, registro solo de lo confirmado, apagado). Probado en Arjun: falla provocada confirmada por re-prueba y registrada; entorno apagado. Docs: PBRAVOT-QA 4 y 6, MODO-POWERSHELL paso 6, PUNTOS-REVISION Senal 3, README, instrucciones-claude-chat.md (CAMBIO: Pablo debe actualizar sus instrucciones). Sin probar todavia: rama INESTABLE y -Requisitos con un PRD que tenga bloques R<n>.
## ARJUN 01:50 — bugs de QA arreglados SIN commit (falta Fase E)

Arbol de trabajo de app-arjun-v2 con 3 lotes del Programador (deep), verificados por el Director:
tsc OK, lint 45 errores = baseline (0 nuevos), suite COMPLETA 728 pass / 0 fail, build OK.
- bug-altos-1: Cargar mas (cursor en closure), packing (validacion en server action, schema
  compartido lib/validations/producto.ts), stock insuficiente como valor (salidas/retornos/transf.).
- bug-medios-1: menu Usuarios solo admin (showUsuarios), proxy matcher excluye manifest/iconos,
  campo Fecha de ingreso -> movimientos.fecha_compra.
- bug-bajos-1: filtro tipos con ajuste, toLocaleString es-CL, Fragment key UbicacionDetalle,
  textos/estilos, favicon via metadata, nombres de bodega en /productos. G (pegar) = no es bug
  (evidencia QA). H (8 s busqueda) = no es la consulta (2-100 ms); probable dev frio.
SIGUIENTE (02:35): qa-entorno levantar; encargo = cabecera Entorno (cuentas.json nuevo) +
_dt\qa\fix-noche.casos.md; qa.ps1 -Name fix-noche; reproducir FALLAs; cerrar pendientes en
QA-REGISTRO; commit (un commit por lote no es posible: los lotes comparten archivos -> un commit
con detalle por bug); SIN push (Senal 3 = UAT de Pablo). Luego probar IA de qa-prod.ps1.
## AVANCE 00:45 (leer primero)

Humo sin IA HECHO y probado en Arjun (commit fa063d3, 3 pasadas reales en produccion):
- `pbravot/qa-prod-mecanico.js` (nuevo) + `qa-prod.ps1` reescrito: commit aprobado no se repite (1 s);
  cobertura (toda page.* sin caso -> INCOMPLETO); anon + roles sin IA (0 tokens, ~100 s total);
  IA solo en pantallas cuyo page.* cambio desde el ultimo aprobado (o -ConIA en release).
- `qa-registrar.ps1 -SoloNuevos`: el humo solo escribe QA-REGISTRO.md si hay pendiente nuevo.
- Resultado en Arjun: anon PASA, admin PASA, operador FALLA solo por el bug real del menu "Usuarios"
  (P-20261111-0039-1, media). Falsos positivos corregidos en el script y cerrados en el registro.
- Probado: salto por commit aprobado (1 s), mapeo diff -> pantallas, cobertura (encontro
  /entradas/identificar sin caso; ya agregado).
- FALTA probar: la pasada con IA en pantallas cambiadas (necesita cuota Sonnet, despues de 02:30).
- Docs: PBRAVOT-QA.md seccion 7 reescrita; README, MODO-POWERSHELL y PUNTOS-REVISION actualizados.
  instrucciones-claude-chat.md NO cambio (no hay que avisar a Pablo).
- Sesion admin y operador en el navegador de QA: listas. Los .dpapi viejos de sesion se pueden borrar.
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
