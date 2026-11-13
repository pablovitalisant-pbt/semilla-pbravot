# Bitácora de mejoras de QA — Método pBravoT

Aquí el Director anota cada vez que QA (Fase E, barrido, humo en producción o las herramientas de sesión)
se equivoca, se traba o gasta de más. Es la fuente para afinar QA con evidencia, no con impresiones.
Protocolo: PBRAVOT-QA.md sección 8.

## Tipos
- **FP (falso positivo):** QA marcó FALLA/hallazgo en algo que estaba bien.
- **ESC (escapado):** bug real que QA no detectó y apareció después (UAT de Pablo, producción, otro slice). Es el más grave.
- **FRIC (fricción):** QA se trabó, pidió pasos manuales de más, mensajes confusos o se colgó.
- **COSTO:** gastó tokens/tiempo sin aportar (ej: IA revisando lo que no cambió).
- **ACIERTO:** QA encontró un bug real que nadie más vio (sirve para medir si QA vale lo que cuesta).

## Formato de entrada
```markdown
### AAAA-MM-DD — <tipo> — <app> / <slice o humo> — <título corto>
- Qué pasó: <hecho observable>
- Evidencia: <ruta de log/captura, comando, salida>
- Causa: <verificada | hipótesis>
- Costo: <tiempo de Pablo, tokens/USD, reintentos>
- Corrección: <archivo de la semilla + commit> | PENDIENTE
```

Regla: QA no se corrige en medio de un slice. Las entradas PENDIENTE se resuelven al cerrar el slice,
se suben a GitHub, se corre `instalar-semilla.ps1 -Force` y se verifica que ~/.claude quede igual al repo.

---

## Entradas

### 2026-11-11 — FRIC — Vida Digital / qa-prod-sesion — el humo no veía la sesión guardada por Pablo
- Qué pasó: Pablo inició sesión varias veces; `qa-prod-sesion.ps1` decía OK pero el humo seguía BLOQUEADO.
- Evidencia: corridas de qa-prod-sesion y humo-admin del 2026-11-11.
- Causa: verificada — Chrome cifra las cookies del perfil amarradas al proceso que las guardó; el humo lo lanza otro proceso.
- Costo: muchos intentos de Pablo y mucha frustración.
- Corrección: sesión cifrada con DPAPI que el humo inyecta en cada corrida (semilla f1c9315).

### 2026-11-11 — FRIC — Vida Digital / qa-prod-sesion — no se veía el aviso "presiona Enter"
- Qué pasó: PowerShell quedó sin mostrar nada; parecía colgado.
- Evidencia: salida pegada por Pablo (solo la línea del comando).
- Causa: verificada — el script capturaba toda la salida de node para buscar COOKIES_B64.
- Costo: un intercambio extra con Pablo.
- Corrección: salida en vivo, solo se retiene COOKIES_B64 (semilla f58fd43).

### 2026-11-11 — COSTO — Vida Digital / humo-4roles — un error de consola se registra una vez por pantalla
- Qué pasó: los mismos errores React #418/#423/#425 quedaron como ~36 pendientes en QA-REGISTRO.md (uno por pantalla y error).
- Evidencia: vida-digital-api/QA-REGISTRO.md, pendientes P-20261111-1108-*.
- Causa: verificada — qa-registrar.ps1 registra cada (mensaje, pantalla) por separado.
- Costo: ruido; cerrar pendientes uno por uno.
- Corrección: qa-registrar.ps1 agrupa por mensaje: un pendiente "CONSOLA: <msg> (en N pantallas: ...)" y no duplica uno abierto (MQ-S1, commit "fix(qa): MQ-S1"; pruebas en pbravot/pruebas/probar-qa-registrar.ps1).

### 2026-11-11 — ACIERTO — Vida Digital / humo-4roles — bodeguero entra a /catalogo/admin
- Qué pasó: la revisión mecánica (sin IA, 0 USD) detectó que el rol bodeguero ve la pantalla de catálogos de admin.
- Evidencia: _dt-vida-digital/qa/humo-4roles-bodeguero/evidencia/QA-BOD12.png.
- Causa: verificada — matcher del middleware excluye todo `catalogo`; la página solo exige sesión.
- Costo: 0 USD.
- Corrección: no aplica (bug de la app, va en BACKLOG-DEBUGGING.md D1 de Vida Digital).
### 2026-11-11 — FRIC — Arjun / qa-ciclo animacion-identificar — sesión de Claude vencida se informa como INVALIDO
- Qué pasó: el Agente de QA no arrancó ("Failed to authenticate: OAuth session expired and could not be refreshed"); qa-ciclo lo reportó como INVALIDO y lo reintentó, en vez de decir BLOQUEADO con la causa.
- Evidencia: app-arjun-v2/_dt/logs/qa-animacion-identificar.md y qa-ciclo-animacion-identificar.log (11:32).
- Causa: verificada — qa.ps1 no distingue fallas de autenticación del agente de un informe inválido.
- Costo: un reintento inútil; el Director tuvo que verificar con un script propio de Playwright.
- Corrección: qa.ps1 detecta el error de autenticación → BLOQUEADO, causa=autenticacion, mensaje "claude /login"; qa-ciclo no reintenta.
### 2026-11-11 — FRIC — Arjun / qa-ciclo animacion-identificar-2 — el agente no podía subir archivos
- Qué pasó: un caso pedía subir una foto; el navegador de QA rechazó la ruta y el caso quedó BLOQUEADO.
- Evidencia: app-arjun-v2/_dt/logs/qa-animacion-identificar-2.md (QA-01).
- Causa: verificada — Playwright MCP solo acepta subir archivos de su carpeta de trabajo (la evidencia de la corrida), que qa.ps1 borra y recrea en cada corrida.
- Costo: una corrida del agente sin resultado.
- Corrección: archivos en <DtDir>\qa\archivos\, qa.ps1 los copia a la evidencia y le pasa las rutas al agente (PBRAVOT-QA.md sección 4).
### 2026-11-11 — FRIC — Vida Digital / debugging D1 — la base de pruebas estaba vacia y ninguna guarda lo detecto
- Que paso: la rama Neon de pruebas respondia pero tenia 0 tablas (prod 143). qa-entorno.ps1 solo valida host distinto; el fallo habria aparecido tarde, en qa-preparar ("relation usuarios does not exist") o como BLOQUEADO del agente.
- Evidencia: _dt-vida-digital/db-check.mjs (salida: esquemas null); reset de la rama development desde production el 2026-11-11 ~11:50.
- Causa: verificada — las guardas no comprueban que la base de pruebas tenga el esquema esperado.
- Costo: un gate humano (login en Neon) y ~20 min.
- Correccion: qa-entorno.ps1 esquemaMinimo (tablas que deben existir; si faltan: levantado=NO y qa-ciclo BLOQUEADO sin correr al agente). MQ-S2 + mq-s2-fix, probado en real en vida-digital-api (esquema=ok).

### 2026-11-11 — ESC — Vida Digital / debugging D1 — verificar.ps1 / npm test pueden escribir en la base de produccion
- Que paso: un test preexistente (__tests__/catalogo-precio-override.test.ts) usa sql real; next/jest carga .env y DATABASE_URL es produccion. El Programador corrio jest completo en Fase D y escribio/borro filas en produccion (sin residuos, verificado).
- Evidencia: logs/bug-d1-1.md (informe del Programador); _dt-vida-digital/db-check3.mjs (solo lectura).
- Causa: verificada — ni verificar.ps1 ni el prompt del Programador fuerzan DATABASE_URL de pruebas al correr tests; la regla "los tests nunca tocan produccion" depende de la memoria.
- Costo: riesgo de corromper datos reales; 0 USD.
- Correccion: qa-env-prueba.ps1 (Set-PBravoTEnvPrueba: envDesde + guardas de qa-entorno.json), usado por verificar.ps1 y deep.ps1 en BCD/DEBUG; guarda rota = no corre nada (MQ-S1, commit "fix(qa): MQ-S1"; pruebas en pbravot/pruebas/probar-env-prueba.ps1). Bug de la app: D6 en vida-digital-api.

### 2026-11-11 — FRIC — Vida Digital / Fase E bug-d1 — las cuentas sinteticas no pueden iniciar sesion (BLOQUEADO x2)
- Que paso: qa-ciclo dio BLOQUEADO en las 2 corridas: "Credenciales invalidas o usuario inactivo" (401 en /api/auth/callback/credentials) con las cuentas recien creadas.
- Evidencia: _dt-vida-digital/qa/bug-d1/evidencia/console-*.log y page-*.yml; lib/utils.ts formatRut.
- Causa: verificada — el campo RUT del login aplica formatRut (borra todo lo que no es digito o K); "qa-bodeguero" llega vacio. La plantilla de qa-preparar usa ids tipo qa-<rol> sin mirar el formato del login.
- Costo: 2 corridas del agente (~3 min, costo en logs/qa-bug-d1.done) + un pendiente falso registrado (P-20261111-1153-1, descartado).
- Correccion: proyecto — qa-preparar.mjs con RUT 99.999.99x-x y qa-datos.md (vida-digital-api 56d361b). Semilla (MQ-S2): PBRAVOT-QA.md seccion 1 y PBRAVOT-SESION-0.md exigen que el id de la cuenta pase el formato del login y probar un login por cuenta; qa-ciclo no reintenta un BLOQUEADO por login fallido.

### 2026-11-11 — FRIC — semilla / qa-entorno.ps1 — levantar.ps1 deja la URL de la base de pruebas con contrasena en texto plano
- Que paso: _dt-vida-digital/qa/entorno/levantar.ps1 contiene $env:DATABASE_URL = 'postgresql://...:<password>@...'.
- Evidencia: lectura del archivo durante el diagnostico de bug-d1.
- Causa: verificada — qa-entorno.ps1 genera el script hijo con los valores resueltos.
- Costo: secreto (de la base de pruebas, no produccion) fuera de .env; contradice "nunca se escriben en scripts, prompts, logs".
- Correccion: qa-entorno.ps1 fija las variables en su propio proceso y los hijos las heredan; levantar.ps1/preparar.ps1 sin valores (MQ-S2; verificado en real: levantar.ps1 sin "://").

### 2026-11-11 — FRIC — Vida Digital / Fase E bug-d1 — el reintento de qa-ciclo sobrescribe los logs de la primera corrida
- Que paso: la 1a corrida de bug-d1 dio BLOQUEADO; qa-ciclo repitio con el mismo nombre y borro qa-bug-d1.md/.done de la 1a (costo y motivo perdidos; hubo que deducir la causa de las capturas).
- Evidencia: _dt-vida-digital/logs (solo queda la 2a corrida, 0.14 USD).
- Causa: verificada — qa.ps1 limpia los archivos de salida del nombre al empezar y qa-ciclo reintenta con el mismo nombre.
- Costo: diagnostico mas lento; costo de la 1a corrida no medido en AUTO-LOG.
- Correccion: qa-ciclo guarda la corrida previa como .intentoN / -intentoN antes de reintentar y suma costo_total_usd en su .done (MQ-S2).

### 2026-11-11 — COSTO — Vida Digital / Fase E bug-d2 — la exploracion re-reporta problemas ya conocidos y abiertos
- Que paso: EXP-1 (favicon 500), EXP-3/consola (warning forwardRef) y EXP-4 (401/403 de alertas) ya estaban como pendientes abiertos o en backlog (D5, D7, D8); el agente gasto acciones en ellos y quedaron 4 pendientes nuevos con otra redaccion que el Director cerro a mano.
- Evidencia: QA-REGISTRO.md de vida-digital-api, bloque 2026-11-11 12:11.
- Causa: verificada — el encargo no lista los problemas ya conocidos; la deduplicacion es por texto exacto.
- Costo: ~3 de 12 acciones de exploracion y cierre manual de 4 pendientes.
- Correccion: qa-ciclo agrega "## Problemas ya conocidos (no reportar)" (abiertos + BACKLOG, agrupados por mensaje, tope 40) y qa-agente.md no gasta acciones en ellos; qa-registrar no reabre lo cerrado como BACKLOG (MQ-S3; probado en real con el QA-REGISTRO de vida-digital-api: 16 lineas).

### 2026-11-11 — FRIC — semilla / MQ-S2 — el chequeo esquemaMinimo paso sus pruebas y fallo en el primer uso real
- Que paso: las pruebas de MQ-S2 inyectaban el resultado del chequeo sin red; en real, @neondatabase/serverless 1.x rechaza sql("...", [params]) y el catch lo reporto como "error=conexion": el entorno de Vida Digital no levantaba.
- Evidencia: prueba real del Director (qa-entorno levantar, 2026-11-11 ~12:25) y _dt-vida-digital/neon-api-check.cjs.
- Causa: verificada — prueba de una funcion separable, nunca del script node real contra un driver; catch generico que oculta el mensaje.
- Costo: una vuelta extra del Programador (mq-s2-fix).
- Correccion: mq-s2-fix (q.query en 1.x, error con mensaje sin URL, prueba con modulos falsos 0.x/1.x). Regla para slices de la semilla: toda herramienta nueva de QA se prueba ademas una vez en real sobre un repo de proyecto antes del commit (lo hace el Director).

### 2026-11-11 — FRIC — Vida Digital / Fase E bug-d3 — caso con un "Entonces" que el agente no puede observar
- Que paso: QA-D3-04 pedia comparar el saludo con la hora del navegador; el agente no tiene reloj ni JS: intento1 BLOQUEADO (+ INVALIDO por una captura faltante), intento2 PASA por inferencia de las marcas de hora de sus herramientas.
- Evidencia: _dt-vida-digital/logs/qa-bug-d3.intento1.md (MQ-S2 lo conservo).
- Causa: verificada — caso mal redactado por el Director; la validacion de qa.ps1 no puede detectarlo.
- Costo: una corrida extra (0.61 USD).
- Correccion: PBRAVOT-QA.md seccion 3, regla "Solo lo observable" (el Director pone en el caso el dato que el agente no ve).

### 2026-11-11 — ACIERTO — Vida Digital / debugging D3 — barrido mecanico con servidor desfasado (TZ) encontro 4 fuentes de hidratacion que ni el humo ni el agente distinguian
- Que paso: hidratacion-barrido.cjs (Playwright, 0 tokens, servidor TZ=Asia/Tokyo) dio por pantalla el texto exacto del desajuste y el componente; tambien reprodujo #329 en build de produccion.
- Evidencia: _dt-vida-digital/logs/hid*-*.txt, d4-base.*.txt, d4-head.*.txt.
- Costo: 0 USD.
- Correccion: DESCARTADO por Pablo (2026-11-11): no se agrega a la semilla. El script queda solo como herramienta de diagnostico en _dt-vida-digital (hidratacion-barrido.cjs).
### 2026-11-11 — COSTO — Vida Digital / Fase E bug-d3 y release — INVALIDO porque un caso de varios pasos no tiene captura con el nombre exacto <ID>.png
- Que paso: QA-D3-05 (dos roles, cuatro pantallas) tenia QA-D3-05-1..4.png pero no QA-D3-05.png; la auditoria marco INVALIDO con todos los casos en PASA. Paso 2 veces (bug-d3 intento1 y release-20261111 intento1).
- Evidencia: logs/qa-bug-d3.intento1.done, logs/qa-release-20261111.intento1.done (problema=sin captura QA-D3-05.png para un caso PASA).
- Causa: verificada — qa-auditar.ps1 exige <ID>.png exacto; el agente numera las capturas de los casos con varios pasos.
- Costo: 2 corridas completas repetidas (0.61 + 1.28 USD).
- Correccion: qa-auditar.ps1 acepta <ID>.png, <ID>-<sufijo>.png o cualquier .png citado en la celda Evidencia del caso, siempre que haya sido visto; qa-agente.md: la captura final se llama <ID>.png (MQ-S4). Verificado en real: re-auditar release-20261111 (ambos intentos) da PASA sin problemas.

### 2026-11-11 — COSTO — Vida Digital / humo prod -ConIA — 156 pendientes, uno por cada imagen 404 de Cloudinary
- Que paso: la pasada con IA de admin registro 156 pendientes "Failed to load resource ... 404 (/dxkidwxjl/image/upload/productos/<codigo>.jpg)", todos el mismo problema de datos (productos sin imagen).
- Evidencia: vida-digital-api/QA-REGISTRO.md, bloque 2026-11-11 16:00 (cerrados como BACKLOG D11).
- Causa: verificada — la regla de agrupado (MQ-S1) conserva el recurso en la clave para "Failed to load resource" (para no mezclar APIs distintas), asi que cada imagen es un pendiente.
- Costo: ruido en QA-REGISTRO y cierre manual masivo.
- Correccion: qa-registrar agrupa los 404/errores de recursos estaticos por status + carpeta (max 4 segmentos), un pendiente "(N recursos en <carpeta>: ...)"; /api/ sigue uno por recurso; no reabre un grupo abierto o en BACKLOG (MQ-S5 + ajuste por nombres con parentesis y codigos con "/"). Verificado en real con el informe del humo de Vida Digital: 156 -> 1 pendiente; contra el registro con D11 en BACKLOG -> 0.
### 2026-11-11 — FRIC — Vida Digital / s1 — qa-ciclo no puede encender un feature flag solo durante la Fase E
- Que paso: el slice nace con su flag en false (regla del ciclo) y la Fase E necesita verlo encendido. El Director edito config/feature-flags.json a mano antes de qa-ciclo y lo revirtio despues; el caso "flag apagado" lo verifico el Director a mano.
- Evidencia: vida-digital-api AUTO-LOG.md (S1, commit 1cf3d60); logs/qa-ciclo-s1.log.
- Causa: verificada — qa-ciclo.ps1 no tiene parametro de flags; qa-entorno.ps1 tampoco.
- Costo: pasos manuales con riesgo de commitear el flag encendido (el Director lo revirtio y verifico con git diff antes del commit).
- Correccion: qa-ciclo.ps1 -Flags a,b (config\feature-flags.json o flagsArchivo de qa-entorno.json): RECHAZADO si el archivo tiene cambios sin commitear o el flag no existe; los enciende solo durante la Fase E, avisa al agente en el encargo y restaura los bytes originales en el finally; .done con flags= y flags_restaurados=si|NO (MQ-S7). Verificado en real en vida-digital-api: dashboard_layout_v2 en true durante la corrida, PASA, flags_restaurados=si, git limpio (0,13 USD).

### 2026-11-11 — COSTO — Vida Digital / release-vendedores — 404 de Cloudinary con transformacion no se agrupan
- Que paso: la corrida de release registro 37 pendientes "404 ... /dxkidwxjl/image/upload/q_auto,w_1200,c_limit/productos/<codigo>", uno por imagen, pese a MQ-S5.
- Evidencia: vida-digital-api/QA-REGISTRO.md bloque 2026-11-11 20:59 (cerrados como BACKLOG D11).
- Causa: hipotesis no verificada — la URL lleva un segmento de transformacion (q_auto,w_1200,c_limit) y la regla de agrupado por carpeta no lo contempla, o la ruta de registro de qa-ciclo no aplica el agrupado.
- Costo: ruido y cierre manual de 37 pendientes.
- Correccion: causa verificada — las URLs de Cloudinary con transformacion no tienen extension. qa-registrar considera estaticas tambien las rutas /image|video|raw/upload/ y /_next/image, deduplica contra las lineas sueltas viejas, y lo cerrado como DESCARTADO tampoco se reabre (solo ARREGLADO, por regresion) (MQ-S6 + mq-s6-fix). Verificado en real con el informe release-vendedores contra una copia del QA-REGISTRO de vida-digital-api: 2 -> 0 pendientes nuevos.

### 2026-11-11 — FRIC — Vida Digital / release-vendedores — -Requisitos con -Barrido en una corrida queda INVALIDO
- Que paso: con 10 requisitos + barrido de toda la UI, el agente corrio solo los casos (1a vez incompleto en 60 turnos; 2a vez 10/10 PASA) y no hizo el barrido: INVALIDO por falta de "## Barrido". El Director separo el barrido en otra corrida con continuaciones.
- Evidencia: logs/qa-release-vendedores.intento1.done y qa-release-vendedores.done.
- Costo: 2 corridas (0.69 + ~1.5 USD) sin veredicto valido.
- Correccion: qa-ciclo con casos + -Barrido corre <Name> (solo casos) y <Name>-barrido (solo barrido, con continuaciones), un solo entorno; veredicto combinado (el peor) y veredicto_casos/veredicto_barrido en el .done (MQ-S7). Probado con pruebas sin agente; la combinacion casos+barrido aun no se uso en real (primer release lo valida).

### 2026-11-11 — FRIC — Vida Digital / barrido-vendedores — el agente corta el barrido y lo declara BLOQUEADO en vez de INCOMPLETO
- Que paso: en 2 intentos el agente cubrio solo /login, /dashboard, /vendedores y el drawer de /precios (0 ROTO) y se detuvo por su cuenta con veredicto BLOQUEADO ("la corrida quedo incompleta"). La auditoria lo marca INVALIDO y qa-ciclo no encadena continuaciones (solo continua con INCOMPLETO).
- Evidencia: logs/qa-barrido-vendedores.intento1.done y qa-barrido-vendedores.done (cubiertos 17/126 y 5/72).
- Causa: verificada en qa-ciclo.ps1 (el while de continuacion exige veredicto_final INCOMPLETO); hipotesis sobre el agente: qa-agente.md no le dice que un barrido parcial es INCOMPLETO, no BLOQUEADO.
- Costo: 2 corridas sin veredicto; barrido total del release no completado (hueco declarado en la Senal 3).
- Correccion: qa-agente.md (barrido parcial = INCOMPLETO; BLOQUEADO solo si algo impide probar, con causa) y qa-ciclo (BLOQUEADO/INVALIDO con filas de barrido, 0 rotos y cobertura parcial -> INCOMPLETO y continua; no aplica a login fallido, sesion de Claude ni servidor caido) (MQ-S6; prueba con el .done real de barrido-vendedores).

### 2026-11-11 — FRIC — semilla / MQ-S7 — un "\f" en una ruta quedo como caracter de control y las pruebas no lo vieron
- Que paso: qa-ciclo.ps1 quedo con 'config<form feed>eature-flags.json'; la primera prueba real (vida-digital-api) dio RECHAZADO "no existe ...configeature-flags.json". Tambien en PBRAVOT-QA.md.
- Evidencia: _dt-vida-digital/logs/qa-ciclo-prueba-flags.done (1er intento, 22:44).
- Causa: verificada — la herramienta de escritura del Programador interpreto "\f" como escape; las pruebas usaban su propio repo temporal con la ruta armada distinto.
- Costo: una corrida rechazada (0 USD).
- Correccion: ruta arreglada en ambos archivos; prueba nueva pbravot/pruebas/probar-sin-caracteres-control.ps1 que falla si cualquier archivo de la semilla tiene caracteres de control. Confirma la regla: toda herramienta nueva se prueba una vez en real antes del commit.

### 2026-11-13 — FRIC — Santo Tiago / humo prod — el humo asumia Next.js App Router + Auth.js
- Qué pasó: el proyecto es Vite + React Router + Supabase y el humo no podia cubrirlo: `qa-prod.ps1` buscaba pantallas en `src/app/**/page.*`; `sesionUrl`/`rolCampo` asumian `/api/auth/session` de Auth.js (en Supabase la sesion vive en `localStorage`, clave `sb-<ref>-auth-token`, y el rol en la tabla `perfiles`); `permitirPost` solo entendia rutas de la app y el corte de red bloqueaba todo POST cross-origin, incluidas las RPC de lectura de Supabase (`POST /rest/v1/rpc/...`), dejando las pantallas vacias.
- Evidencia: C:\Users\pablo\Documents\santo-tiago\santo-tiago (src/app/rutasAdmin.tsx y demas rutas, src/lib/supabase.ts, src/features/auth/authService.ts, VITE_SUPABASE_*); pruebas en pbravot/pruebas/probar-humo-barreras.js, probar-sesion-supabase.js, probar-cobertura-rutas.ps1 y probar-vite-entorno.ps1.
- Causa: verificada — las tres suposiciones (cobertura por page.*, sesion Auth.js, permitirPost por ruta de la app) estaban fijas en el tooling.
- Costo: el humo de Santo Tiago quedaba INCOMPLETO/BLOQUEADO o con pantallas vacias; sin medir aun en produccion.
- Corrección: `humoProd.rutasDesde` (comando JSON que reemplaza page.*), `permitirPost` como mapa host→regex (solo POST y solo las RPC listadas; PUT/PATCH/DELETE siguen cortados en todos los hosts, tambien en la barrera del navegador) y `rolDesde` Supabase (lee el token del localStorage del navegador de QA y consulta el rol por REST GET; sin token/sesion vencida/RLS/rol distinto → BLOQUEADO con mensaje claro). `qa-prod-sesion.ps1` copia el localStorage de Supabase al perfil de QA; `qa-entorno.ps1` verificado con VITE_* y `npm run dev -- --port N --strictPort` sin cambios de codigo. Documentado en PBRAVOT-QA.md secciones 1 y 7.