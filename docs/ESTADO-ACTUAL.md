# Estado actual — Semilla pBravoT

> Traspaso para cualquier sesión o cuenta de Claude que retome este trabajo. **Leer primero.**
> Actualizado: 2026-12-06 18:30 (Chile). Último commit de código: `94282e2` (lim6, sección 1c) (+ el commit que actualiza este archivo).
> Fuente de la verdad: `C:\Users\pablo\Documents\METODOLOGIAS\semilla-pbravot` en el PC de Pablo.
> GitHub (`pablovitalisant-pbt/semilla-pbravot`, privado) debe quedar SIEMPRE igual a local (`git status -sb` sin `ahead`).
> Lo instalado vive en `~/.claude` (no es repo git); se genera con `instalar-semilla.ps1 -Force` y debe coincidir con la semilla.
> Las notas de `docs/historial/` son antiguas: solo referencia.

## 1. Resumen en 30 segundos

| Tema | Estado |
|---|---|
| Semilla local = GitHub | OK (verificado por hash de commit el 2026-12-05) |
| `~/.claude` = semilla | OK, salvo `claude-deep-genesis` en `pbravot-perfil.ps1` (solo del PC de Pablo, **no** va a GitHub, a propósito) |
| Nombre del usuario | Ningún archivo instalable trae "Pablo" escrito a mano: todo usa `{{USUARIO}}` (lo reemplaza el instalador con el nombre de la cuenta de Claude) |
| Instrucciones de claude.ai | Regeneradas personalizadas y pegadas por Pablo en sus **4 cuentas** (2026-12-05) |
| Vigía de multi-instancia | **EN PRUEBA**: instalado y corriendo; falta verlo funcionar en una actualización real de Claude Desktop (sección 3) |
| Señal 2 (ponytail) en el propio repo de la semilla | **OK, audit cerrado**: tag `ponytail/2026-12-05-semilla` sobre `d239c69`; limpiezas `lim1`, `lim2` y `lim3` integradas (`ponytail=OK slices=3`) |
| Principio de diseño | La semilla es para la **comunidad**, no solo para Pablo: Codex (`codex.ps1`) se mantiene como Programador opcional oficial aunque Pablo deje de usarlo |
| Verificación completa (2026-12-05 21:05) | 21/21 pruebas OK, 52 scripts sin errores de sintaxis, `~/.claude` = semilla 43/44 (la diferencia esperada: `claude-deep-genesis`), corrida real de `deep.ps1` (DeepSeek) y de `codex.ps1` OK (sección 2.9) |
| Basura en disco (2026-12-06) | **Resuelto en la semilla** (sección 1b): `verificar.ps1` mide los temporales que dejan los tests (`temporales=`), `paralelo.ps1 integrar` limpia el worktree solo, reglas en Fase B / Modo PowerShell / Paralelo. **Pendiente de Pablo:** volver a pegar `instrucciones-claude-chat.md` en las 4 cuentas |
| `~/.claude` vs semilla (2026-12-06 18:30) | Todo igual salvo la diferencia esperada: `pbravot-perfil.ps1` (`claude-deep-genesis`). `deep.ps1` y `qa-env-prueba.ps1` reinstalados a las 17:52 sin sesiones construyendo (respaldo `~/.claude/backups/pbravot-deep-20261206-175201`) |
| Bug 401 de `deep.ps1` desde la app de escritorio | **Resuelto** (`fe18755`, 22:45): la sesión de la app ya no necesita borrar variables `CLAUDE*`/`ANTHROPIC*` antes de lanzar `deep.ps1` (sección 2.10). **Pendiente de Pablo:** `/logout` + `/login` en el `claude` de terminal para invalidar el token OAuth que se filtró a DeepSeek |

## 1b. 2026-12-06 — La metodología ya no deja basura en el disco

Pedido de Pablo tras una limpieza de disco (C: tenía 131 GB libres; quedó en ~212 GB). Plan: `METODOLOGIAS\_dt\prompts\basura-PLAN.md`.

**Diagnóstico (evidencia del Director):**
- %TEMP% tenía 156.619 carpetas `pbt-*` (~20 MB: el daño era la cantidad, los escaneos de disco se colgaban), creadas por `mkdtemp` sin limpieza en los tests de `icm-agente-ventas\pbt-herramientas` (`test\cli.test.ts`, `test\comandos\*`, `test\wa\*`); cada `npm test` del Programador y de `verificar.ps1` dejaba decenas (pico 14.447 el 19-nov). Además 33 sitios `node.exe-playground-cli-site-*` de ~230 MB (WordPress Playground de los tests de korah). Causa en la metodología: ninguna regla pedía que un test limpie lo que crea fuera del repo y nada lo medía.
- Worktrees de slices integrados seguían en disco (`vida-digital-api--s23..25`, `korah-tienda--s19..22`, ~1 GB c/u): la limpieza era el paso 8 manual de la oleada. Worktrees hechos a mano (`santo-tiago\wt-bug43`, `wt-bug54`, del 18-nov, con cambios sin commitear; `genesis-erp\_dt\wt-base`) no aparecían en `paralelo.ps1 -Accion estado`.

**Hecho con el método (Programador deep, prompts y logs en `METODOLOGIAS\_dt`):**
- Oleada 1 en paralelo: `tmp1` (`10afe3c`, en su worktree; integrado con el `paralelo.ps1` nuevo: `limpieza=OK quito_worktree=si borro_rama=si`, merge `93021ff`) y `wt1` (`7335476`).
  - `tmp1`: `verificar.ps1` corre los scripts con TEMP/TMP en `<_dt>\tmp\verif-<Name>` y escribe `temporales=OK|FUGA n=.. ejemplos=..|ERROR`, `temporales_borrado=PARCIAL`; borra la carpeta. Excepción única con evidencia: `node-compile-cache` (npm 11 la crea en el temporal y la reutiliza; reproducido por el Director). Prueba `probar-verificar-temporales.ps1` 5/5.
  - `wt1`: `integrar` limpia worktree y rama tras un merge OK (`limpieza=OK|PENDIENTE`, nunca deshace el merge); `estado` muestra `INTEGRADO_SIN_LIMPIAR` (la punta de la rama es 2.º padre de un merge en HEAD: un slice recién creado no se marca) y `AJENO` (worktrees fuera de `pbravot/*`, con días). Prueba `probar-paralelo.ps1` 7/7.
- Oleada 2: `doc1` (`16a2842`): Fase B paso 4 (todo test borra lo que crea fuera del repo), Modo PowerShell (exigir `temporales=OK`; FUGA no se commitea; desvío nuevo), Paralelo (integrar limpia; cierre de oleada con `estado` limpio; worktrees solo con `paralelo.ps1`, copias para comparar en `<_dt>\wt-<nombre>`), CLAUDE.md, README, `instrucciones-claude-chat.md` (2 líneas).
- Señal 2 estaba en PROXIMO: audit `audit-semilla-20261206` (hallazgos A1/M1/M2/B3 verificados por el Director) → tag `ponytail/2026-12-06-semilla` sobre `aea4064` → `lim4` (`f881d18`): umbral único de la Señal 2 en todos los docs, comentario de `espera.ps1`, fila de `pbravot-comun.ps1`, `experimental/` en README. (lim5 se hizo después: sección 1c.)
- Verificación del Director tras cada oleada y al final: 23/23 pruebas `probar-*.ps1` en PS 5.1, ParseFile 54 `.ps1` sin errores, `PDC_VIVOS=0`. Instalados en `~/.claude` solo los 9 archivos cambiados (respaldo `~/.claude/backups/pbravot-basura-20261206-162530`), sin tocar `claude-deep-genesis`.
- **Desvíos registrados:** `wt1` corrió en el árbol principal y no en su worktree (decisión del Director, archivos disjuntos con `tmp1`); el Programador de `tmp1` mató 3 vigías del `_dt` de la semilla al buscar con un filtro amplio (se recrean solos en la siguiente espera).

**Pendientes de 1b:** todos cerrados en la sección 1c, salvo que Pablo vuelva a pegar `~/.claude/pbravot/instrucciones-claude-chat.md` (18.897 caracteres, 0 `{{`) en sus 4 cuentas de claude.ai.

## 1c. 2026-12-06 (tarde) — Cierre de los pendientes de 1b

Pedido de Pablo: "resuelve todo lo que queda pendiente". Prompts y logs en `METODOLOGIAS\_dt` (semilla) e `icm-agente-ventas\_dt` (proyecto).

- **`lim5`** (`37878af`, contrato `lim5-A`): `probar-diseno.ps1` llamaba a `verificar.ps1` con un `_dt` temporal y nunca detenía el vigía que arranca la espera (causa de los "vigías vivos" de 2.10); además la carpeta no se borraba porque el cwd quedaba dentro. Ahora `try/finally` detiene solo su vigía y verifica cero vivos. `espera.ps1 estado` usa la misma gracia de 3 min que `exigir` (audit B1; caso 4 en `probar-espera.ps1`). `qa-ciclo.ps1` registra su espera tipo `qa-ciclo` (audit M1; fin en el `finally`, `-Exito` solo con PASA; el Programador encontró en Fase D que `-Exito (expr)` posicional rompía el `finally` y lo corrigió a `-Exito:(expr)`); prueba nueva `probar-qa-espera.ps1` (16 s, sin navegador). `probar-verificar-temporales` y `probar-deep-codex` no fugaban (corrida real).
- Señal 2 llegó a PROXIMO → audit `audit-semilla-20261206b` (sin críticos ni altos) → tag `ponytail/2026-12-06-lim5` sobre `37878af` → **`lim6`** (`94282e2`): `ponytail-estado.ps1` mostraba `slices=4 lista=lim5,lim4` (los scopes `tmp1`/`wt1` contaban pero no se listaban, y dos commits del mismo scope contaban doble); ahora la clave es `sNN`/`limNN`, si no el scope, si no `sin_scope`, y `lista=` muestra todo (prueba nueva `probar-ponytail-estado.ps1`). Nota: el hook `commit-msg` recalcula con `sed` y sigue contando cada commit sin scope `sNN`/`limNN` por separado: más estricto, nunca más laxo. Audit B1-B4 (bordes de `paralelo.ps1`, `-Name` repetido en `verificar.ps1`, 3 copias del bloque de vigías en pruebas): no se hacen (YAGNI, sin evidencia de que ocurran).
- **B2 de la zona fix401 descartado con evidencia:** `CLAUDE_CODE_ENTRYPOINT` no existe a nivel de usuario ni de máquina (solo la hereda la consola de la app de escritorio); quitarla deja la terminal igual que una normal, donde `claude-sonnet` funciona. Arreglarlo tocaría la zona frágil sin ganancia.
- **Proyecto `pbt-herramientas`** (`957aac2`, slice `lim1`, contrato `lim1-A` con evidencia de vitest 5.0.5 verificada por el Director): cada `npm test` dejaba **434** carpetas en %TEMP%; un `globalSetup` de vitest apunta TEMP/TMP/TMPDIR a una carpeta propia de la corrida y la borra al cerrar. `verificar.ps1`: 562/562 tests, `temporales=OK`. `src/comandos/voz.ts` ya limpiaba (no se tocó). Sin remoto git: no hay push.
- **`santo-tiago\wt-bug43` y `wt-bug54` borrados:** cada archivo con cambios era idéntico al commiteado en master (`902ae27`, `0e60c21`); rama `bajas-f` ya mergeada, borrada con `-d`.
- **`deep.ps1` y `qa-env-prueba.ps1` reinstalados** (no había otra sesión de Claude Code corriendo). `~/.claude` = semilla salvo `claude-deep-genesis`.
- Verificación del Director: 25/25 pruebas PS 5.1, ParseFile 56 `.ps1` sin errores, sin vigías nuevos.

## 2. Lo que se hizo el 2026-12-05

1. **Push pendiente**: 4 commits de la semilla que no estaban en GitHub (`7d987db`, `c516b8f`, `ae79383`, `1339cd5`) se subieron.
2. **`~/.claude` vs semilla** (comparación archivo por archivo, con `{{USUARIO}}`/`{{SEMILLA}}` sustituidos): 40/44 iguales. Arreglos hechos directo en `~/.claude` que nunca llegaron al repo se trajeron (`471af73`):
   - `PBRAVOT-QA.md`: descartar avisos de hidratación por `caret-color` (los inyecta la captura de Playwright).
   - `qa-env-prueba.ps1`: exige host válido solo si el valor es una URL.
   - `pbravot-perfil.ps1`: `Get-PBravoTDeepSecretName` (variable `PBRAVOT_DEEPSEEK_SECRET` elige otra key DPAPI). La función `claude-deep-genesis` quedó **fuera** del repo por decisión de Pablo.
   - Pruebas: `probar-env-prueba` OK, `probar-perfil` OK 9/9.
3. **Sin nombre escrito a mano** (`fcf0728`): `PBRAVOT-MODO-POWERSHELL.md` (9 menciones), `instrucciones-claude-chat.md` y comentarios de `espera.ps1`/`vigia-esperas.ps1` usan `{{USUARIO}}` o "el usuario". Quedan menciones a Pablo solo en lo que no se instala: URL del repo, `MEJORAS-QA.md`, `docs/historial/`, dos pruebas con rutas reales, y `experimental/multi-instancia-desktop` (hecho a la medida del PC de Pablo).
4. **Instrucciones de claude.ai**: claude.ai NO sustituye `{{USUARIO}}` (el texto se pega literal). Por eso el instalador entrega `~/.claude/pbravot/instrucciones-claude-chat.md` ya personalizado. Se regeneró (18.680 caracteres, 0 `{{`, verificado igual a la fuente) y Pablo lo pegó en sus 4 cuentas.
5. **Vigía de multi-instancia** (`5adc81b`): ver sección 3.
6. **Audit ponytail de la semilla** (Señal 2 estaba `VENCIDO`: 54 commits sin audit). Informe: `_dt\logs\audit-semilla-20261205.md`; decisiones guardadas en el tag `ponytail/2026-12-05-semilla`.
   - `lim1` (`ace098d`, docs): `deep-genesis.ps1` fuera de PUNTOS-REVISION; `qa-preparar.mjs` con extensión en SESION-0 (la Fase E fallaba en proyectos nuevos); tablas de README y MODO-POWERSHELL con `espera`, `vigia-esperas` y `ponytail-*`; una sola indicación de dónde pegar las instrucciones; este archivo ya no es 'leer primero' en el README.
   - `lim2` (`c79b4ea`, `113b069`): umbral de RECORDATORIO VENCIDO único (5 min) en `espera.ps1` y el vigía; `fin` sin `inicio` ya no ensucia el historial; JSON corrupto no tumba `exigir`/`estado`; prueba nueva `probar-espera.ps1` (y su fuga de un `vigia-esperas` vivo, corregida).
   - Descartados: B1 (plugins verificados), B2 (renombrar `deep.ps1` rompe compatibilidad), B3 (duplicación `CLAUDE.md`/instrucciones necesaria: claude.ai no lee el repo), M1 grande (bastó alinear umbrales).
   - **M5 resuelto por Pablo:** `codex.ps1` se queda (la semilla es para la comunidad); el código repetido con `deep.ps1` se movió a `pbravot-comun.ps1` (slice `lim3`, punto 7).
7. **`lim3` — deduplicar `deep.ps1`/`codex.ps1`** (sin cambiar comportamiento):
   - `lim3a` (`9aed060`): 8 funciones nuevas al final de `pbravot-comun.ps1` (`Initialize-PBravoTRutas`, `Get-PBravoTPrompt`, `Initialize-PBravoTEntornoPrueba`, `Get-PBravoTEsperasDescuidadas`, `Enter-/Exit-PBravoTEspera`, `Write-PBravoTGitEstado`, `Write-PBravoTDone`); `deep.ps1` las usa. Prueba nueva `pbravot/pruebas/probar-deep-codex.ps1`: CLIs falsos en PATH (nunca lanza el CLI real), foto golden con `-Salida` y regresión con `-Contra`.
   - `lim3b` (`70527b0`): `codex.ps1` usa las mismas funciones (mismo orden del prompt: aviso AGENTS, diseño, `_base`, prompt; mismas 11 claves y detección de commit indebido). La prueba quedó hermética: guarda, vacía y restaura las 8 variables `ANTHROPIC_*`/`CLAUDE_CODE_*` del que la llama (caso U4).
   - Verificación del Director: golden propio sacado de un worktree del commit anterior a cada refactor -> `CONTRA OK 17/17`, también con el entorno contaminado a propósito.
8. **Incidente 20:31–20:52 (resuelto, `e264549`)**: otra sesión de Claude (Opus 5.5, `session_01E3mZ4bnixC9nCEEM2cxmWo`) editó a la vez `deep.ps1` (commit `04982ff`) agregando un vigía que mataba a `claude` si el `.err.txt` contenía `unrecognized_model`. Ese aviso **no es un error**: Claude Code 2.1.288 lo imprime en toda corrida con `deepseek-flash` (p. ej. `query_source=compact`) aunque termine bien. Resultado: toda corrida deep se cortaba a los 15–16 s. Además partía de una copia vieja y deshacía `lim3a`. Se revirtió (deep.ps1 queda idéntico a `9aed060`) y se reinstaló; corrida real de DeepSeek OK. Respaldo del archivo malo: `~/.claude/backups/pbravot-lim3-20261205/deep.ps1.04982ff`.
   - **Lección: una sola sesión edita la semilla a la vez.** Otra sesión que encuentre un problema en la semilla se lo pasa a Pablo; no la edita.
   - No se agregó ningún reemplazo de ese vigía (sería funcionalidad nueva; Pablo no la pidió).
9. **Verificación completa de la semilla (21:05)**:
   - Las 21 pruebas `probar-*.ps1` del repo (incluida `experimental/.../probar-vigia.ps1`) en Windows PowerShell 5.1 desde `$HOME`: 21/21 OK. `ParseFile` de los 52 `.ps1`: 0 errores. Sin procesos de prueba vivos.
   - `~/.claude` vs semilla con el mismo reemplazo que hace el instalador: 43/44 iguales; la única diferencia es `claude-deep-genesis` en `pbravot-perfil.ps1` (esperada).
   - Corridas reales de humo (repo temporal, Fase A): `deep.ps1` con `deepseek-flash` -> `exit=0`, 10 s; `codex.ps1` -> `exit=0`, 9 s, `commit_indebido=no`.
   - `instrucciones-claude-chat.md` no cambia desde `471af73` (13:38): las que Pablo pegó en sus 4 cuentas siguen vigentes (18.680 caracteres, 0 `{{`).
10. **Bug 401 de `deep.ps1` lanzado desde la app de escritorio (resuelto, `fe18755`)**. Protocolo de Debugging completo; registro en `BUGS.md`.
   - Síntoma: en aureon (`s1-A`, 21:53) `deep.ps1` terminó con `exit=1` a los ~270 s: `401 Authentication Fails, Your api key: ****OQAA is invalid`.
   - **Causa raíz:** la consola de la app de escritorio hereda `CLAUDE_CODE_ENTRYPOINT=claude-desktop`. Con esa variable, `claude` usa el token OAuth de Anthropic de `~/.claude/.credentials.json` en vez de `ANTHROPIC_AUTH_TOKEN`, y lo manda a `api.deepseek.com`. Ante el 401, renueva el token y reintenta: por eso tarda ~4-5 min y la terminación cambia (OQAA, 4gAA).
   - Evidencia: (1) reproducido sin cambios desde la app: `exit=1`, 266 s, `****4gAA`, y el `accessToken` de `.credentials.json` terminaba en 4gAA y se reescribió en ese instante. (2) Servidor eco local (solo registra un hash de la credencial): con el entorno de la app llega el token OAuth; quitando **solo** `CLAUDE_CODE_ENTRYPOINT` llega la key DPAPI; quitando solo `CLAUDE_CODE_SDK_HAS_HOST_AUTH_REFRESH` sigue llegando el OAuth. Las pruebas anteriores con valores falsos no lo reproducían porque usaban `ENTRYPOINT=sdk-ts`. Descartados: bloque `env` de `settings.json`, `apiKeyHelper`, variables de usuario/máquina, `PBRAVOT_DEEPSEEK_SECRET`.
   - Fix (Programador deep, Fase DEBUG `fix401`): `Set-PBravoTDeepEnv` quita `CLAUDE_CODE_ENTRYPOINT`. **No** está en `Get-PBravoTModelVars`: el modo sonnet debe conservarla; la lista de 8 variables, `codex.ps1` y `probar-deep-codex.ps1` (y su golden) no cambian. Caso nuevo `probar-perfil` 10: `FALLA 1/10` en `6deef42`, `OK 10/10` con el fix.
   - Verificación del Director: 21/21 pruebas en PS 5.1 desde `$HOME`, `ParseFile` de los 52 `.ps1` sin errores, eco local con el fix = key DPAPI, corridas reales desde la app (repo e instalado): `exit=0` en 9 s, `HUMO-OK`, `.credentials.json` intacto.
   - Instalado en `~/.claude/pbravot/pbravot-perfil.ps1` aplicando el mismo bloque, sin sobrescribir `claude-deep-genesis` (respaldo: `~/.claude/backups/pbravot-fix401-20261205-224647`). `~/.claude` = semilla, con la misma diferencia esperada de siempre.
   - **Seguridad (pendiente de Pablo):** al menos en `s1-A` y en la reproducción, el token OAuth de acceso (no el de renovación) viajó a DeepSeek en `Authorization`. Para invalidarlo: `/logout` + `/login` en el `claude` de terminal del PC.
   - Visto de paso, fuera de alcance y **sin investigar** (decisión de Pablo: no se escarba ni se detiene nada mientras haya sesiones abiertas construyendo software para clientes; se retoma cuando terminen, en algunas semanas): vigías `vigia-esperas.ps1 -Bucle` sobre `_dt` temporales de pruebas (`pbravot-diseno-1d8d3543`, `humo-codex`, `repro-cred`) siguen vivos 30 min a 2 h después, con todas sus esperas en `estado=terminado`, aunque `vigia-esperas.ps1` (línea 58) debería cerrarlos a los 10 min sin esperas abiertas. Pertenecen a sesiones activas de otras cuentas: **no tocarlos**. No está demostrado qué los mantiene vivos. Los dos vigías de las pruebas de esta sesión sí se detuvieron.
   - `instrucciones-claude-chat.md` sin cambios: lo pegado en las 4 cuentas sigue vigente.

## 3. Vigía de multi-instancia — EN FASE DE PRUEBA

### 3.1 Problema (causa raíz verificada con evidencia)
Pablo usa 4 cuentas de Claude Desktop a la vez (`experimental/multi-instancia-desktop`: Principal, Cuenta2, Cuenta3, Cuenta4). Hacia las 18–19 h se cerraban solas y quedaba solo una.
Causa: **actualización automática de Claude Desktop (paquete MSIX)**. Al instalar la versión nueva, Windows cierra todos los procesos del paquete, incluidas las cuentas extra (que `Launch.ps1` abre con `Claude.exe --user-data-dir=...`), y el actualizador solo reabre la Principal.
Evidencia (4-dic): logs de Cuenta3/Cuenta4 a las 18:14:11 `Windows session ending (close-app) - quitting the app`; visor `Microsoft-Windows-AppXDeploymentServer/Operational` registra `Claude_18.35363.0.0 -> 18.35363.2.0` a las 18:14:42. Mismo patrón el 1-dic (18:52–19:03) y el 3-dic (19:34–19:46). La hora no está programada en el PC: depende de cuándo sale una versión.
Logs de cada cuenta: `%LOCALAPPDATA%\Packages\Claude_pzs8sxrjxfjjc\LocalCache\Local\Claude-Pablo-CuentaN\logs\main.log`.

### 3.2 Qué se construyó
- `paquete/Vigia.ps1` (277 líneas, PS 5.1, solo ASCII): un solo vigía por usuario (mutex `Local\ClaudeMultiVigia`), revisa cada 15 s qué cuentas tienen proceso **de la app del paquete** (filtra por `ExecutablePath` con `\WindowsApps\Claude_`, para no confundir el CLI de Claude Code, que también es `claude.exe`). Reglas:
  - cuenta que desaparece -> "pendiente" con la versión de la vuelta anterior;
  - si la versión del paquete cambia: reabre los pendientes a los **45 s** (Principal a los **120 s**, y solo si el actualizador no la abrió), con `Launch.ps1 -Profile <p>`; un intento por cuenta y por versión;
  - pendiente de más de **3 min** sin cambio de versión = cierre manual -> no se reabre;
  - se apaga tras 30 min sin ningún Claude abierto. Sin tareas programadas de Windows.
- `Launch.ps1` arranca el vigía oculto (fallo del vigía no impide abrir Claude). `Install.ps1` lo copia a `bin`. `Remove-Shortcuts.ps1` lo detiene y borra estado/log.
- Pruebas: `experimental/multi-instancia-desktop/pruebas/probar-vigia.ps1` (48 aserciones, hora simulada). Correr con `powershell -NoProfile -ExecutionPolicy Bypass -File ...` (PS 5.1).
- Hecho en Modo PowerShell: Fase A `vigia-multi-A`, BCD `vigia-multi-S1` y `vigia-multi-S2` (Programador deep). Prompts y logs en `C:\Users\pablo\Documents\METODOLOGIAS\_dt\prompts|logs\vigia-multi-*`. Verificación propia del Director: 48/48, `ParseFile` OK en los 4 scripts.

### 3.3 Instalado en el PC de Pablo
- Copiados a `C:\Users\pablo\Documents\claude-multi-instance\bin`: `Vigia.ps1`, `Launch.ps1`, `Remove-Shortcuts.ps1`. Respaldo de lo reemplazado: `...\claude-multi-instance\backup\antes-vigia-20261205-145125`.
- Vigía arrancado a mano el 2026-12-05 14:51 (Chile); vio las 4 cuentas abiertas.
- Estado: `bin\vigia-estado.json`. Registro: `C:\Users\pablo\Documents\claude-multi-instance\vigia.log` (eventos: `inicio`, `cierre X`, `descarte X`, `version V`, `reabrir X`, `error ...`, `fin sin actividad`).
- Consumo medido: ~0,06–0,09 % de CPU (16 núcleos), ~105 MB de RAM, log casi vacío.

### 3.4 Cómo saber si la prueba salió bien (lo que falta)
En la **próxima actualización de Claude Desktop**:
1. Ver en el visor AppXDeploymentServer (o `Get-AppxPackage -Name Claude`) que cambió la versión.
2. En `vigia.log` debe aparecer: `cierre CuentaN` (uno por cuenta), `version <nueva>` y, ~45 s después, `reabrir CuentaN`. La Principal: `reabrir Principal` solo si no la abrió el actualizador.
3. Las cuentas deben quedar abiertas solas en 1–2 minutos.
Para revisar rápido: `Get-Content "$HOME\Documents\claude-multi-instance\vigia.log" -Tail 30` y `Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | ? CommandLine -like '*Vigia.ps1*'`.

**Si funcionó**: actualizar `experimental/multi-instancia-desktop/README.md` sección 6 y `paquete/VALIDACION.txt` a "probado en actualización real (fecha, versión)", y este archivo.
**Si no funcionó**: Protocolo de Debugging pBravoT (`~/.claude/PBRAVOT-DEBUGGING.md`). Evidencia a reunir: `vigia.log`, `bin\vigia-estado.json`, los `main.log` de cada cuenta en el minuto de la actualización y los eventos AppXDeploymentServer. Hipótesis a descartar primero: (a) el vigía no estaba corriendo (solo arranca al abrir una cuenta con los accesos o `Launch.ps1`); (b) Windows también cerró el vigía; (c) la versión nueva aún no estaba registrada a los 45 s (`ExeNuevaExiste`).

### 3.5 Pendientes y decisiones abiertas del vigía
- Límite conocido aceptado: una cuenta cerrada a mano menos de 3 min antes de una actualización se reabre.
- `Vigia.ps1` supera el máximo de 200 líneas por slice (Regla de Oro 4). Pablo fue informado; no pidió compactarlo.
- Nada de `experimental/` entra a la semilla oficial: `instalar-semilla.ps1` no lo instala. Decidir más adelante (README del experimento, sección 8).

## 4. Cómo retomar (checklist)

```powershell
cd C:\Users\pablo\Documents\METODOLOGIAS\semilla-pbravot
git fetch; git status -sb                      # debe decir main...origin/main sin ahead/behind
& "$HOME\.claude\pbravot\espera.ps1" -DtDir ..\_dt -Accion estado   # esperas del Director (debe dar SIN_ESPERAS_PENDIENTES)
Get-Content "$HOME\Documents\claude-multi-instance\vigia.log" -Tail 30   # ¿hubo actualización y reapertura?
```
- Comparar `~/.claude` con la semilla: lo que copia `instalar-semilla.ps1` (listas `$md` y `$ps`, skills e `instrucciones-claude-chat.md`), sustituyendo `{{USUARIO}}` (de `~/.claude/pbravot/usuario.json`) y `{{SEMILLA}}`. Diferencia esperada: solo `claude-deep-genesis`.
- Toda mejora a la semilla: se hace en el repo (no directo en `~/.claude`), se verifica, commit + push, y luego se reinstala o se copia.