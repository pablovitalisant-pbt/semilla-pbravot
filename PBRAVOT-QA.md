# pBravoT — QA (Plan en Fase A + Fase E)

> Se referencia desde ~/.claude/CLAUDE.md. Complementa, no reemplaza, los tests de Fase B:
> Fase B son tests técnicos escritos por el Programador; Fase E es una prueba independiente,
> desde afuera, hecha por un agente que no escribió el código y no puede leerlo.

---

## Principio central

El software se prueba como lo usaría una persona: mirando la pantalla, haciendo clics y
escribiendo. Quien prueba no es quien construyó. Nadie confía a ciegas en el informe de nadie:
el informe pasa por una **auditoría automática** y el Director verifica por su cuenta antes de
cerrar un slice. Y QA **nunca** modifica producción: lo impiden guardas automáticas, no la
memoria. La única visita a producción es el **humo de solo lectura** después de cada deploy
(sección 7): mira, no toca.

Enfoque: **pruebas basadas en riesgo** para elegir qué probar, **ejemplos Dado / Cuando /
Entonces** para definir qué es "funciona", **regresión** de lo que ya existía y **exploración
acotada** para encontrar lo que nadie anticipó.

---

## QA de código (siempre) y QA de UI (opcional)

| | QA de código | QA de UI |
|--|--------------|----------|
| Qué es | Fase B (tests que intentan romper), Fase D (lint, typecheck, tests, build), `verificar.ps1` y la revisión propia del diff por el Director | Plan QA en Fase A, Fase E con el Agente de QA, barrido de la UI y humo en producción (este documento, secciones 3 a 7) |
| Cuándo | **Siempre**, en cada slice | Solo si el proyecto lo tiene activado |
| Costo | Bajo | Alto (agente con navegador, capturas, re-pruebas) |

**Interruptor por proyecto:** `.pbravot/pbravot.json` → `{ "qaUI": true }` o `{ "qaUI": false }`
(sin el archivo = activado, así los proyectos anteriores no cambian). Se decide **una vez**, en la
Sesión 0: el Director lo pregunta junto con la propuesta de stack y no vuelve a preguntarlo.
{{USUARIO}} lo cambia cuando quiera ("activa QA de UI" / "desactiva QA de UI"): el Director edita
`pbravot.json` y CONTEXT-CLAUDE-CHAT.md y lo commitea. "Haz QA de UI de este slice" con el QA de UI
desactivado = una corrida puntual con `-ConQAUI`, sin cambiar el interruptor.

Con `"qaUI": false`, `qa-ciclo.ps1` y `qa-prod.ps1` responden `veredicto_final=OMITIDO` sin levantar
nada ni gastar tokens (barrera mecánica: no depende de que nadie se acuerde). `.pbravot/qa-entorno.json`
se mantiene igual: sus `envDesde` y `guardas` también protegen los tests y el build del QA de código.

---

## Roles en QA

| Rol | Qué hace |
|-----|----------|
| Product Owner ({{USUARIO}}) | Define en Sesión 0 qué debe ver el usuario en cada flujo del MVP. Hace la UAT antes de cada release (gate humano). |
| Director Técnico | Redacta el plan QA de cada slice, levanta el entorno de pruebas, lanza la Fase E, revisa informe + auditoría, verifica por su cuenta y decide el gate. |
| Programador | En Fase A declara qué flujos existentes toca su cambio (para la regresión). No escribe ni ejecuta la Fase E. |
| Agente de QA | Ejecuta los casos en un navegador aislado, sin acceso al código. Claude Sonnet 5.5 (medium), sesión nueva. Protocolo: ~/.claude/pbravot/qa-agente.md |

---

## Herramientas (~/.claude/pbravot/)

| Script | Qué hace |
|--------|----------|
| `qa-entorno.ps1` | Levanta / detiene la app de pruebas del proyecto con guardas anti-producción |
| `qa-ciclo.ps1` | **Fase E en un comando**: entorno, encargo, agente, re-prueba de fallas, registro y apagado |
| `qa.ps1` | Una corrida del agente: valida el encargo, lanza al Agente de QA y audita el informe (la usa `qa-ciclo.ps1`) |
| `qa-auditar.ps1` | Auditoría mecánica del informe (la llama `qa.ps1`; también se puede correr sola) |
| `qa-cobertura.ps1` | Inventario real de la UI (lo que el navegador vio) y cobertura del barrido |
| `qa-registrar.ps1` | Escribe cada hallazgo como pendiente en `QA-REGISTRO.md` del repo e instala el hook pre-commit |
| `qa-continuar.ps1` | Arma el encargo de continuación de un barrido INCOMPLETO con solo lo pendiente |
| `qa-agente.md` | Protocolo del Agente de QA |
| `qa-prod.ps1` | Humo de **solo lectura** en producción después de cada deploy (sección 7) |
| `qa-prod-sesion.ps1` | {{USUARIO}} inicia sesión una vez por app y rol en el navegador de QA (perfil propio por rol, ver sección 7) |
| `qa-prod-mecanico.js` | Pasadas del humo sin IA (Playwright, 0 tokens) |
| `qa-prod-cobertura.ps1` | Cobertura del humo: toda pantalla debe tener caso en `humoProd` |
| `qa-prod-renovar.js` | Renueva y comprueba la sesión de cada rol antes de su pasada |
| `qa-prod-guardia.ps1` / `qa-prod-barrera.js` / `qa-prod-solo-lectura.js` / `qa-prod-agente.md` | Barreras de solo lectura y protocolo del humo con IA |
| `qa-env-prueba.ps1` | `Set-PBravoTEnvPrueba`: entorno de pruebas para tests y build (lo usan `verificar.ps1` y `deep.ps1`) |

---

## 1. Entorno QA del proyecto (una vez por proyecto, en Sesión 0)

### `.pbravot/qa-entorno.json` (en el repo, sin secretos)

```json
{
  "url": "http://localhost:3123",
  "comando": "npm run dev -- -p 3123",
  "envArchivos": [".env.local", ".env"],
  "envDesde": { "DATABASE_URL": "TEST_DATABASE_URL" },
  "env": { "NEXTAUTH_URL": "http://localhost:3123", "AUTH_URL": "http://localhost:3123", "AUTH_TRUST_HOST": "true" },
  "guardas": [ { "var": "DATABASE_URL", "distintoDe": "DATABASE_URL" } ],
  "produccion": ["miapp.vercel.app"],
  "preview": [],
  "preparar": "node .pbravot/qa-preparar.mjs",
  "restaurar": ["next-env.d.ts"]
}
```

- `envDesde`: la app de pruebas recibe `DATABASE_URL` = el valor de `TEST_DATABASE_URL`.
  Así no importa que el `.env.local` del proyecto apunte a producción.
- `guardas` (**obligatorias si el proyecto tiene base de datos o servicios con datos reales**):
  si la variable final apunta al mismo host que la original, `qa-entorno.ps1` **se niega a
  arrancar**. También aborta si falta la variable de prueba o si algún valor contiene un dominio
  de `produccion`.
- `preparar`: deja los datos de prueba en un estado conocido y crea las cuentas sintéticas.
  Corre con las mismas variables de prueba, recibe `PBRAVOT_QA_DIR` y escribe las cuentas en
  `%PBRAVOT_QA_DIR%\cuentas.json`. Debe ser idempotente, verificar por su cuenta que no está
  conectado a producción y **pasar el lint del proyecto** (en proyectos JS/TS: módulo ES `.mjs`
  con `import`, no `require`). El identificador de cada cuenta sintética debe pasar la
  validación/formato del campo de login de la app (ej. RUT con `formatRut`); al crear `preparar`,
  el Director prueba un login con cada cuenta.
- `restaurar`: archivos autogenerados que el servidor de desarrollo modifica (se restauran al
  detener si estaban limpios antes).

### Variante Vite + React Router + Supabase

El entorno no es exclusivo de Next.js. Un proyecto Vite usa las mismas claves: `envDesde` y
`env` funcionan con variables `VITE_*` (Vite las expone desde el entorno heredado) y el comando
`npm run dev -- --port N --strictPort` se espera con el sondeo HTTP de siempre. Ejemplo:

```json
{
  "url": "http://localhost:3123",
  "comando": "npm run dev -- --port 3123 --strictPort",
  "envArchivos": [".env.local", ".env"],
  "envDesde": {
    "VITE_SUPABASE_URL": "TEST_VITE_SUPABASE_URL",
    "VITE_SUPABASE_PUBLISHABLE_KEY": "TEST_VITE_SUPABASE_KEY"
  },
  "env": { "VITE_FLAGS_ON": "dashboard_v2" },
  "guardas": [ { "var": "VITE_SUPABASE_URL", "distintoDe": "VITE_SUPABASE_URL" } ],
  "produccion": ["<ref-prod>.supabase.co", "miapp.vercel.app"],
  "preparar": "node .pbravot/qa-preparar.mjs",
  "restaurar": []
}
```

- Las guardas comparan hosts igual que en Next.js: si `VITE_SUPABASE_URL` de pruebas termina en
  el mismo host que la original, no levanta.
- Verificado con `pbravot/pruebas/probar-vite-entorno.ps1` (fixture Vite: guardas, `VITE_*`,
  `strictPort`, levantar/detener).

### Base de pruebas
Cada proyecto con base de datos tiene una base o rama de pruebas aislada (ej: rama Neon "test")
y su URL en una variable propia (`TEST_DATABASE_URL`). Sin eso, la Fase E queda BLOQUEADA: no se
prueba contra producción.

---

## 2. Sesión 0 — los criterios nacen en el PRD

El PRD incluye **"Flujos críticos y criterios de aceptación"**: por cada ítem del MVP, ejemplos
verificables desde la pantalla, con ID estable (R1, R2...), rol y riesgo. El CLAUDE.md del
proyecto incluye **"Entorno QA"** (apunta a `.pbravot/qa-entorno.json`). Detalle en
PBRAVOT-SESION-0.md.

---

## 3. Fase A — el plan QA va con el contrato (con QA de UI activado)

Con el QA de UI desactivado no hay plan QA: el contrato declara qué tests de Fase B cubren cada
criterio R<n> que el slice toca.

El Director aprueba el contrato junto con su **plan QA**, que redacta él desde el PRD:

- **Casos de aceptación** del slice: ID, `(obligatorio)` o `(no obligatorio)`, rol, Dado / Cuando
  / Entonces con resultado **visible**. Si el "Entonces" es ambiguo y el PRD no lo resuelve, es
  una decisión de producto → gate humano.
- **Solo lo observable:** el "Entonces" se juzga con lo que el agente puede ver (pantalla, URL, consola). Si depende de algo que no ve (la hora del equipo, un dato de la base), el Director escribe ese dato en el caso ("la corrida empieza ~12:50 hora Chile: debe decir Buenas tardes").
- **Valores relativos:** los datos de prueba cambian entre corridas. Escribir "el saldo sube en
  3 respecto al que se ve antes de registrar", no "el saldo es 43" (salvo que `preparar` fije
  ese valor en cada corrida).
- **Regresión:** flujos críticos existentes que el slice toca (revisión de impacto lateral).
  Siempre incluye el comportamiento con el feature flag **apagado**.
- **Exploración:** área de riesgo y máximo de acciones (típico: 15-20).
- **Casos visuales (slices con UI):** el Director traduce el Contrato de UI y las reglas citadas de
  las guías de diseño (PBRAVOT-DISENO.md) a casos observables: estado vacío y de error visibles y
  con salida, acción principal visible sin scroll en móvil, nada se corta ni se superpone en ~390 px
  y en escritorio. El Agente de QA no lee las guías: solo ve los casos.
- **Slice sin efecto visible:** el contrato declara qué verificación técnica lo cubre. Igual se
  corre la regresión de los flujos que dependen de él.

---

## 4. Fase E — QA desde afuera (después de Fase D, antes del commit)

**Un solo comando** (desde 2026-11-11). El Director solo escribe el plan QA del slice (los casos):

```powershell
& "$HOME\.claude\pbravot\qa-ciclo.ps1" -Repo <repo> -Name s<N> -Casos _dt\qa\s<N>.casos.md -Detach
#   o con los criterios del PRD:   -Requisitos R3,R5      (o -Requisitos todos para regresion)
#   barrido de toda la UI:          -Barrido               (usa <repo>\.pbravot\qa-barrido.md)
#   flags solo durante la Fase E:   -Flags nombre1,nombre2 (config\feature-flags.json; los restaura siempre;
#                                    RECHAZADO si el archivo tiene cambios sin commitear o el flag no existe)
# esperar _dt\logs\qa-ciclo-s<N>.done
```

`qa-ciclo.ps1` hace solo, en orden:
1. Levanta el entorno de pruebas (`qa-entorno.ps1`, con sus guardas y `preparar`).
2. Arma el encargo `_dt\qa\<nombre>.md`: cabecera Entorno (URL, version, **cuentas recien creadas**
   de `cuentas.json`, reglas de datos de `<repo>\.pbravot\qa-datos.md`) + casos (archivo y/o bloques
   `### R<n> — <flujo> (riesgo: x)` del PRD) + `## Barrido` si se pide.
3. Corre al agente (`qa.ps1 -SinRegistro`). Si el servidor de pruebas se cayo (por ejemplo el PC se
   suspendio) lo levanta y repite una vez; si la auditoria da INVALIDO o BLOQUEADO, repite una vez.
4. Barrido: encadena corridas de continuacion (`qa-continuar.ps1`) hasta cubrir todo o `-MaxCorridas`.
   Con casos y `-Barrido` a la vez van en corridas separadas (`<nombre>` y `<nombre>-barrido`), un solo
   levantar/detener; `veredicto_final` es el peor (RECHAZADO > INVALIDO > FALLA > BLOQUEADO > INCOMPLETO > PASA).
   El `.done` trae `veredicto_casos`, `veredicto_barrido`, `flags` y `flags_restaurados` (si es `NO`, revisar antes de commitear).
   El caso QA-F0 (flag apagado) se prueba con otra corrida sin `-Flags`.
5. **Re-prueba cada caso que fallo** en una corrida aparte. Solo lo que vuelve a fallar es FALLA;
   lo que no se repite queda como `INESTABLE` (el Director decide si es real).
6. Registra en `QA-REGISTRO.md` solo los defectos confirmados.
7. Apaga el entorno siempre, aunque algo falle.

Salida: `_dt\logs\qa-ciclo-<nombre>.done` con `veredicto_final` (PASA, FALLA, INESTABLE,
INCOMPLETO, INVALIDO, BLOQUEADO, RECHAZADO), `casos_falla`, `casos_inestables`, las corridas y el log.
El Director sigue reproduciendo cada FALLA confirmada (mirando la captura) antes de decidir.

Archivos fijos del proyecto (se escriben una vez, en Sesion 0 o en el primer slice con UI):
`<repo>\.pbravot\qa-datos.md` (reglas de datos de prueba, lineas `- ...`) y
`<repo>\.pbravot\qa-barrido.md` (seccion `## Barrido`: rol, exclusiones, capacidades esperadas del PRD).

Uso manual (solo para depurar el tooling): `qa-entorno.ps1 -Accion levantar`, `qa.ps1`, `qa-entorno.ps1 -Accion detener`.

**Archivos para subir** (fotos, PDFs, planillas que un caso pide cargar): se dejan en `<DtDir>\qa\archivos\`. `qa.ps1` los copia a la carpeta de evidencia de cada corrida (el navegador de QA solo acepta subir archivos de ahi) y le pasa al agente la lista de rutas. En el caso se nombra solo el archivo (ej. `foto-prueba.jpg`).

### Lo que `qa.ps1` hace solo (cada corrida del agente)
1. **Valida el encargo antes de gastar nada:** la URL debe ser local (`localhost`, `127.0.0.1`,
   `*.localhost`, `*.test`) o un `preview` declarado, y nunca un dominio de `produccion`; cada
   caso debe tener `(obligatorio|no obligatorio)`, `Dado:`, `Cuando:` y `Entonces:`. Si no →
   `veredicto_final=RECHAZADO` y no se lanza el agente.
2. Lanza al agente con navegador aislado (Playwright MCP fijado, Chrome o Edge), sin
   herramientas de código, archivos ni terminal, y sin JavaScript.
3. **Audita el informe** (`qa-auditar.ps1`): todos los casos del encargo están en la tabla;
   cada PASA o FALLA tiene su captura `<ID>.png`; el agente **recibió de verdad las imágenes**
   (cuenta en la transcripción); el veredicto cuadra con la tabla. Si algo falla →
   `veredicto_final=INVALIDO`. Además extrae los **errores de consola** del navegador y los
   agrega al informe, los haya leído el agente o no.

4. **Registra cada hallazgo en el repo** (`qa-registrar.ps1`): defectos, ROTO, FALTA, hallazgos de
   exploración y errores de consola quedan como **pendientes abiertos** en `QA-REGISTRO.md`, con
   severidad. El Director cierra cada uno cambiando `[ ]` por `[x]` y agregando
   `-> ARREGLADO <commit>`, `-> DESCARTADO <motivo>` o `-> BACKLOG <ref>` (BACKLOG solo para
   severidad media o baja: un pendiente alto o crítico se arregla o se descarta con motivo, por
   ejemplo falso positivo verificado). El Director puede ajustar la severidad con una nota. Un **hook pre-commit**
   bloquea el commit mientras haya pendientes `(alta)` o `(critica)` abiertos: no depende de que
   nadie se acuerde. `QA-REGISTRO.md` se commitea con el slice (queda versionado).

### Salidas
`_dt\logs\qa-<nombre>.done` (`veredicto_final`, problemas de auditoría, costo),
`qa-<nombre>.md` (informe + errores de consola), `qa-<nombre>.auditoria.txt`, capturas en
`_dt\qa\<nombre>\evidencia\`.

### El gate lo decide el Director

| `veredicto_final` | Qué hace el Director |
|-------------------|----------------------|
| **PASA** | Reproduce él mismo, en el navegador integrado, al menos el caso de mayor riesgo, y revisa los errores de consola. Si todo coincide → commit. |
| **FALLA** | Reproduce cada defecto. Si se reproduce → corrección vía PBRAVOT-DEBUGGING.md y nueva Fase E (caso fallido + regresión afectada). Si no se reproduce → falso positivo: se anota y se repite la Fase E. |
| **BLOQUEADO** | Resuelve la precondición (entorno, datos, cuenta) y repite. Si requiere algo que solo {{USUARIO}} puede dar → gate humano. |
| **INVALIDO** | El informe no es confiable (falta caso, captura o revisión visual, o veredicto incoherente). Se repite la Fase E; si se repite dos veces, el Director revisa el encargo y el entorno. |
| **RECHAZADO** | El encargo no pasó la validación (URL no permitida o caso mal formado). Se corrige el encargo. |

- **Errores de consola** (los extrae la auditoría): el Director los clasifica igual que los
  hallazgos de exploración.
- **Hallazgos de exploración:** defecto del slice → se corrige antes del commit; defecto
  preexistente → BUGS.md como pendiente y backlog; no es defecto → se descarta con motivo en
  AUTO-LOG.md.
- **Dos rondas de FALLA en el mismo slice** → regla de los 2 intentos de PBRAVOT-DEBUGGING.md.

### Plantilla del encargo (`_dt\qa\<nombre>.md`)

```markdown
## Entorno
- URL de pruebas: http://localhost:<puerto>/  (solo esta URL y sus rutas)
- Versión: <commit> · Base: pruebas · Feature flag: <nombre>=on (solo en pruebas)
- Cuentas de prueba (sintéticas): <de _dt\qa\cuentas.json>
- Datos de prueba: <productos, registros de referencia>

## Casos
### QA-01 (obligatorio) — <título>
- Requisito: R<n> · Riesgo: <alto/medio/bajo>
- Dado: ...
- Cuando: ...
- Entonces: ... (resultado visible; relativo a lo observado antes si los datos cambian)

### QA-R1 (obligatorio) — Regresión: <flujo existente>
### QA-F0 (obligatorio) — Flag apagado: el flujo anterior sigue igual

## Exploración
- Área de riesgo: ...
- Máximo N acciones.
```

---

## 5. Barrido total de la UI (que todo lo visible funcione y no falte nada)

Modo que se activa con una sección `## Barrido` en el encargo. El agente recorre **todas** las
pantallas (menú y enlaces internos) y prueba **cada** elemento interactivo; registra cada uno en
la tabla `## Barrido` (FUNCIONA / ROTO / NO PROBADO) y revisa en `## Faltantes` lo que la app
necesita y no tiene (capacidades del PRD, cerrar sesión, validaciones, mensajes, estados vacíos).

La cobertura **no se le cree al agente**: `qa-cobertura.ps1` arma el inventario con los árboles
de accesibilidad que guardó el navegador y las URLs que visitó de verdad. Pantalla o elemento
visto y no probado → `veredicto_final=INCOMPLETO`. Cualquier ROTO o FALTA alta/crítica → FALLA.

```markdown
## Barrido
- Rol del barrido: <cuenta con más permisos; los permisos de otros roles van como casos>
- Excluir: <rutas que no se pueden probar en local, con motivo>
- Capacidades esperadas (del PRD; cada una debe tener un control visible y funcionar):
  1. ...
```

**Continuaciones (hasta cubrir el 100 %):** un agente rara vez cubre todo en una pasada. Si el
veredicto es INCOMPLETO, `qa-continuar.ps1 -Name <corrida> -Nuevo <corrida>-c1` arma un encargo
con **solo** lo pendiente y la auditoría suma la cobertura de todas las corridas de la cadena
(`- Continua: ...`). Se repite hasta que no quede nada sin cubrir.

**Cada ROTO lo verifica el Director** (reproduciéndolo o en el código) antes de actuar: en la
primera corrida real, 2 de 5 ROTO eran falsos positivos (un botón que funciona por diseño; un
clic fuera del área clicable).

Cuándo: en cada slice, barrido de las pantallas que el slice toca; antes de cada release,
barrido **completo** de todas las pantallas con cada rol que tenga menú distinto.

---

## 6. Release — QA completo + UAT

Antes de cada deploy a producción (Señal 3 de PBRAVOT-PUNTOS-REVISION.md):
1. Fase E de **regresión completa** (todos los flujos críticos del PRD) y **barrido total** de la
   UI, sobre el build que se va a desplegar, en el entorno de pruebas o un preview declarado.
   Un comando: `qa-ciclo.ps1 -Repo <repo> -Name release-<fecha> -Requisitos todos -Barrido -Detach`.
   `QA-REGISTRO.md` sin pendientes altos o críticos abiertos.
2. El informe queda como evidencia para la **UAT de {{USUARIO}}** (gate humano).
3. **Después** del deploy: humo de solo lectura en producción (sección 7).

---

## 7. Humo en producción después de cada deploy (solo lectura, sin IA)

Objetivo: que {{USUARIO}} no sea quien descubra que producción quedó rota (variables de entorno que
faltan, migraciones sin aplicar, sesión mal configurada, deploy a medias). Después de **cada**
deploy (incluye cada push a una rama que despliega sola) el Director lanza:

```powershell
& "$HOME\.claude\pbravot\qa-prod.ps1" -Repo <repo> -EsperarDeploy -Detach   # esperar logs\qa-prod-*.done
```

**Cómo trabaja (en este orden):**
1. Si este commit ya pasó el humo (`_dt\logs\qa-prod-aprobados.txt`), no hace nada: PASA en 1 s.
   `-Forzar` lo repite.
2. **Cobertura:** toda pantalla de la app debe tener caso en `humoProd`. En Next.js se deducen de
   los `page.*` del App Router (sin segmentos dinámicos); en Vite/React Router se leen de
   `humoProd.rutasDesde`. Si falta alguna → **INCOMPLETO** con la lista. Así una pantalla nueva
   no puede quedar sin revisar porque nadie la anotó.
3. **Pasada sin sesión, sin IA** (`qa-prod-mecanico.js`, Playwright, **0 tokens**, ~15 s): las
   públicas cargan y muestran lo que deben; cada privada redirige al login.
4. **Una pasada por rol, sin IA** (~40 s cada una), con el navegador de QA del rol (antes
   `qa-prod-renovar.js` consulta `sesionUrl` y renueva la sesión, o con `rolDesde` lee el token de
   Supabase y comprueba el rol; en ambos casos verifica que la sesión es del rol): las
   pantallas del rol cargan y muestran lo que deben (`debeVerse`); las de otros roles **no** se
   muestran (se juzga por lo que se ve: un 404/no autorizado en pantalla cuenta, aunque el
   servidor responda 200); el menú muestra `debeVer` y no muestra `noDebeVer`; sin 5xx ni errores
   de JavaScript.
5. **IA solo donde cambió algo:** si la pasada sin IA de un rol pasó, el agente de QA (Sonnet,
   solo lectura) revisa **solo las pantallas cuyo `page.*` cambió** desde el último commit
   aprobado. Si no cambió ninguna, la IA no corre. `-ConIA` hace la pasada con IA de todas las
   pantallas (para el release, Señal 3). En proyectos Vite con `rutasDesde` no hay mapeo de
   `page.*`: la IA por rol solo corre con `-ConIA`.
6. Veredicto final = el peor de las pasadas. Si es PASA, el commit queda en `qa-prod-aprobados.txt`.

`QA-REGISTRO.md` solo se toca cuando aparece un pendiente **nuevo** (`qa-registrar.ps1
-SoloNuevos`); un defecto ya abierto no se duplica en cada deploy. El título de cada defecto no
lleva el ID del caso (ruta + tipo + lo observado), para que sea estable entre corridas.

**Barreras de solo lectura (no dependen de nadie):**
1. Sin IA: el script solo navega a las rutas configuradas y mira; no hace clic ni escribe. Con
   IA: el agente solo tiene herramientas de lectura (navegar, ver, captura, consola, red).
2. A nivel de red se cortan PUT/PATCH/DELETE y todo POST que no esté en `permitirPost`, y
   `qa-prod-solo-lectura.js` corta en la página fetch/XHR/`sendBeacon`/envío de formularios. Lo
   que se corta se lista en el informe ("no son errores de la app").
3. Con IA, `qa-prod-guardia.ps1` (hook) bloquea navegar fuera del host de producción y a rutas con
   posible efecto por GET (logout, borrar, confirmar, pagar, `/api/...`).

**Config** en `.pbravot/qa-entorno.json` (el host debe estar también en `produccion`):

```json
"humoProd": {
  "url": "https://miapp.vercel.app",
  "login": "/login",
  "roles": { "admin": { "debeVer": ["Usuarios"] }, "operador": { "noDebeVer": ["Usuarios"] } },
  "publicas": [ { "ruta": "/login", "debeVerse": ["Iniciar sesión"] } ],
  "privadas": [ { "ruta": "/", "debeVerse": ["Dashboard"] },
                { "ruta": "/usuarios", "roles": ["admin"], "debeVerse": ["Usuarios"] } ],
  "excluir": "^/configuracion-peligrosa",
  "permitirPost": "^/(movimientos|usuarios|bodegas/\\d+)$",
  "sesionUrl": "/api/auth/session", "rolCampo": "user.role",
  "iaEnCambios": true, "enlacesExtra": 8,
  "versionUrl": "/version.txt", "esperaSeg": 240
}
```

Variante Vite + React Router + Supabase (cambian la cobertura, la red cross-origin y la sesión):

```json
"humoProd": {
  "url": "https://santo-tiago.ejemplo.com",
  "login": "/login",
  "roles": { "admin": { "debeVer": ["Usuarios"] }, "bodeguero": { "noDebeVer": ["Usuarios"] } },
  "publicas": [ { "ruta": "/login", "debeVerse": ["Iniciar sesión"] } ],
  "privadas": [ { "ruta": "/admin", "roles": ["admin"], "debeVerse": ["Panel"] },
                { "ruta": "/admin/usuarios", "roles": ["admin"], "debeVerse": ["Usuarios"] } ],
  "rutasDesde": "node .pbravot/rutas.mjs",
  "permitirPost": {
    "<ref>.supabase.co": "^/rest/v1/rpc/(listar_viajes|mis_perfiles)$"
  },
  "rolDesde": { "tipo": "supabase", "url": "https://<ref>.supabase.co",
                "anonKey": "<publishable key>", "tabla": "perfiles", "campo": "rol" }
}
```

- `privadas`: **todas** las pantallas de la app (lo exige el paso 2). Sin `roles`, la deben ver
  todos los roles; con `roles`, solo esos, y para los demás se comprueba que no se muestre.
  `debeVerse`: un texto que solo aparece cuando la pantalla cargó bien (su título).
- **Regla del ciclo:** el slice que agrega, renombra o cambia el título de una pantalla actualiza
  `humoProd` (y el comando de `rutasDesde` si aplica) en la misma Revisión de impacto lateral
  (Fase A). Si se olvida, el humo da INCOMPLETO.
- `rutasDesde` (solo si no es Next.js App Router): comando que se ejecuta desde la raíz del repo
  e imprime **solo** JSON con las rutas estáticas: `["/login","/admin","/admin/usuarios"]` o
  `{"rutas":[...]}`. Reemplaza el escaneo de `page.*`; las rutas con `:id` o `*` se ignoran (el
  humo navega rutas concretas) y `excluir` se aplica igual. Si el comando falla o no imprime JSON
  válido → **BLOQUEADO** con el motivo. Ejemplo de `.pbravot/rutas.mjs`:
  `console.log(JSON.stringify(['/login','/admin','/admin/usuarios']));`
- `permitirPost`: acepta el string de siempre (regex sobre la ruta, para POST de lectura al host
  de la app: server actions de Next.js) **o** un objeto `{ "<host>": "<regex de pathname>" }`.
  El host es el de la URL (`URL.host`, con puerto si no es el estándar) y la regex se aplica al
  pathname. Así se permiten solo POST de lectura cross-origin, por ejemplo RPC de Supabase:
  `{ "<ref>.supabase.co": "^/rest/v1/rpc/(listar_viajes|mis_perfiles)$" }`. PUT/PATCH/DELETE se
  cortan en **todos** los hosts y todo POST no listado también. Aplica a las dos barreras
  (red y `qa-prod-solo-lectura.js`).
- `sesionUrl` + `rolCampo` (opcional, recomendado en Auth.js): GET de solo lectura que devuelve la
  sesión (`/api/auth/session`, campo `user.role`). Antes de cada pasada por rol se consulta:
  renueva la sesión (+30 días) y comprueba que el navegador de QA es del rol correcto.
- `rolDesde` (opcional, para Supabase; reemplaza a `sesionUrl`): la sesión vive en el
  `localStorage` del navegador de QA (`sb-<ref>-auth-token`) y el rol en una tabla. Se lee el
  access token del perfil del rol y se consulta
  `GET <url>/rest/v1/<tabla>?select=<campo>&limit=1` con `apikey: anonKey` y
  `Authorization: Bearer <token>`. Si no hay token, la sesión venció, RLS no devuelve la fila o el
  rol no coincide → **BLOQUEADO** con el motivo y el comando de `qa-prod-sesion.ps1` a repetir.
  `qa-prod-sesion.ps1` funciona igual ({{USUARIO}} inicia sesión a mano): al final copia al perfil de QA
  el `localStorage` de Supabase además de las cookies.
- `iaEnCambios: false` apaga la pasada con IA en cada deploy (queda solo `-ConIA`).
- `versionUrl` (opcional): responde con el commit desplegado; con ella `-EsperarDeploy` espera
  hasta que producción sirva **este** commit. Sin ella, espera `esperaSeg` segundos.
- **Navegador de QA (una vez por app y rol):** `qa-prod-sesion.ps1 -Repo <repo> -Rol <rol>` abre
  el navegador de QA de ese rol y {{USUARIO}} inicia sesión él mismo (la contraseña no pasa por la IA).
  Perfil propio por rol en `%LOCALAPPDATA%\pbravot\navegador-qa\<rol>`, aparte del Chrome de
  {{USUARIO}}. Si la sesión se cierra, la pasada de ese rol da BLOQUEADO con el comando a repetir.

**Resultado:**

| `veredicto_final` | Qué hace el Director |
|-------------------|----------------------|
| **PASA** | Anota en AUTO-LOG.md. Listo. |
| **FALLA** | **Notificación push a {{USUARIO}} de inmediato.** Cada defecto nuevo queda en `QA-REGISTRO.md` como `(critica)`. El Director mira la captura y lo verifica antes de creerlo (ajusta la severidad con causa), decide revertir el deploy o corregir con un slice de debugging, y repite el humo. |
| **INCOMPLETO** | Hay pantallas sin caso: el Director las agrega a `humoProd` y repite. |
| **BLOQUEADO** | Producción no sirvió el commit a tiempo, o la sesión de un rol venció: notificación a {{USUARIO}} con el motivo. |
| **INVALIDO** | (solo en la pasada con IA) Se repite. |

Límite honesto: el humo prueba que todo **carga y se ve** con datos reales y que cada rol ve lo
suyo; no ejecuta acciones (guardar, borrar). Las acciones se prueban antes, en el entorno de
pruebas (Fase E y barrido).

---
## 8. Mejora continua de QA (bitácora MEJORAS-QA.md)

QA se afina con evidencia mientras se construye, no con impresiones.

- **Bitácora:** `{{SEMILLA}}\MEJORAS-QA.md` (repo de la semilla en este PC). El Director anota
  cada FP (falso positivo), ESC (bug escapado), FRIC (fricción), COSTO (gasto sin aporte) y ACIERTO
  (bug real que solo QA vio), con evidencia y costo.
- **Todo lo que {{USUARIO}} encuentre en su UAT o en producción que QA no vio es un ESC.** Se anota siempre.
- **No se corrige QA en medio de un slice.** Si QA falla, el slice se cierra con verificación propia
  del Director y la falla queda PENDIENTE en la bitácora.
- **Al cerrar cada slice:** el Director resuelve las entradas PENDIENTE (cambio en la semilla → commit →
  push → `instalar-semilla.ps1 -Force` → hashes iguales repo/GitHub/~/.claude). El slice siguiente ya
  corre con QA mejorado.
- **Métricas por slice** en AUTO-LOG.md (línea "QA métricas"): FP, ESC, ACIERTOS y costo (USD/tokens).
  Si FP o ESC no bajan entre slices, se revisa el diseño, no solo el caso puntual.

---
## Reglas de seguridad de QA

- Solo entornos de prueba. **Nunca producción** ni datos reales: lo impiden las guardas de
  `qa-entorno.ps1` y la validación de URL de `qa.ps1`. Única excepción: `qa-prod.ps1`, que
  solo lee (sección 7).
- Solo **cuentas de prueba sintéticas**, creadas por `preparar` en la base de pruebas. Nunca
  credenciales reales ni API keys en el encargo.
- El navegador de QA es aislado: no usa el Chrome ni las sesiones de nadie.

---

## Por qué el protocolo es así (evidencia)

**Piloto controlado** (app con un defecto conocido, uno oculto y un caso sin precondición): el
agente distinguió PASA / FALLA / BLOQUEADO y la exploración encontró el defecto oculto.
Problemas detectados y corregidos: (1) juzgaba solo por el árbol de accesibilidad → ahora mira
la captura; (2) la captura con nombre no le llegaba → primero la mira, después la guarda;
(3) agregó un detalle que no observó → solo afirma lo comprobado y el Director reproduce cada
FALLA.

**Primera corrida real** (app-arjun-v2, 7 casos + exploración, rama de pruebas): PASA, 168 s,
0,89 USD, verificado contra la base y en pantalla. El agente no reportó un error de consola ni
un error 500 del servidor que sí estaban en la evidencia → por eso la auditoría extrae los
errores de consola sola. El `.env.local` del proyecto apuntaba a producción y hubo que
redirigirlo a mano → por eso existen `qa-entorno.json`, `envDesde` y las guardas.

**Corrida automatizada de punta a punta** (app-arjun-v2, `qa-entorno` + `preparar` + `qa.ps1` +
auditoría + `detener`): PASA con auditoría limpia (7/7 casos, 24 imágenes vistas), 187 s, 0,93 USD;
saldos verificados contra la base de pruebas; repo del proyecto limpio al terminar; la auditoría
destacó errores 500 en `/salidas` y `/retornos` que el agente no reportó.

**Pruebas negativas** (que las guardas bloqueen): URL de producción → RECHAZADO; URL externa →
RECHAZADO; caso sin "Entonces" → RECHAZADO; base de pruebas = producción → no arranca; falta la
variable de pruebas → no arranca; dominio de producción en una variable → no arranca; informe
sin una captura, sin un caso, con veredicto alterado o sin revisión visual → INVALIDO.

**Humo en producción** (app-arjun-v2, sin sesión): PASA, 11/11 casos, 47 s, 0,26 USD; el agente
solo usó navegar, captura, consola y red. Pruebas de las barreras: navegar a otro host →
bloqueado por la guardia; navegar a `/api/auth/signout` → bloqueado; desde la página real,
`fetch` POST, XHR DELETE, `sendBeacon` y envío de formulario → los cuatro cortados, **ninguna
petición que no fuera GET salió del navegador**.

**Humo con sesión** (cuenta operador): la primera corrida falló en falso por la config (una pantalla
solo para admin y tablas vacías por lecturas vía POST cortadas) → por eso existen `permitirPost` y
la regla de `privadas` por rol. La segunda: 10 pantallas con datos y un defecto real que el
barrido local no había marcado como falla: el menú muestra "Usuarios" al operador y cada
pantalla dispara un 403 (verificado en `DashboardShell.tsx` y `proxy.ts`).

**Humo sin IA** (2026-11-11, app-arjun-v2): rediseñado porque revisar con IA las mismas pantallas
en cada deploy gastaba tokens sin aportar (todos los casos son mecánicos). Mismos casos, 0 tokens,
~100 s las 3 pasadas (sin sesión, admin, operador). Primeras corridas: dos falsos positivos
corregidos en el script (contaba como error de la app los cortes de su propia barrera; juzgaba una
pantalla oculta por el status 200 aunque mostraba "404") y un hueco real encontrado por la regla de
cobertura (`/entradas/identificar` no tenía caso). Resultado verificado: anon y admin PASA; operador
FALLA solo por el defecto real del menú "Usuarios". Commit ya aprobado → 1 s, 0 tokens.

**Barreras cross-origin y sesión Supabase** (2026-11-13, semilla): `pbravot/pruebas/probar-humo-barreras.js`
demuestra, con dos servidores locales y Playwright, que las dos barreras cortan POST a una RPC no
permitida y PATCH/DELETE a `/rest/v1`, dejan pasar POST solo a la RPC listada (aunque sea
cross-origin) y GET, y siguen cortando POST a hosts no declarados; el string histórico de
`permitirPost` conserva el comportamiento en el host de la app. `pbravot/pruebas/probar-sesion-supabase.js`
demuestra con `qa-prod-renovar.js` que sin token, con token de otro rol o con token rechazado (401)
el humo queda BLOQUEADO con mensaje claro, y que un token válido devuelve el rol de la tabla.
`pbravot/pruebas/probar-cobertura-rutas.ps1` cubre `rutasDesde` (formatos, dinámicas, errores) y que
sin `rutasDesde` un proyecto Next sigue usando `page.*`. Todos pasaron en la primera corrida tras
corregir los propios scripts de prueba.

## Avisos de hidratacion de la herramienta de captura
Un aviso de hidratacion cuyo unico diff cite `caret-color` en un `input`/`textarea`/`[contenteditable]` se descarta: lo inyecta la herramienta de captura de Playwright antes de cada foto (caso nav-movil, 2026-11-30).
