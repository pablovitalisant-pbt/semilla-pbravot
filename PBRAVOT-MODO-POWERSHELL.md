# pBravoT — Modo PowerShell (modo por defecto)

> Se referencia desde ~/.claude/CLAUDE.md. Es la forma normal de trabajar en el Método pBravoT.
> Modo manual ({{USUARIO}} aprueba cada fase) solo si {{USUARIO}} dice "modo manual".

---

## Principio central

El Director Técnico y el Programador trabajan solos, sin un humano aprobando cada paso.
El Director toma las decisiones técnicas él mismo y **nunca confía a ciegas en los informes
del Programador**: todo lo que el Programador dice que hizo se comprueba con evidencia propia
(leer el diff, correr los tests, correr `tsc`, ver el comportamiento real).

{{USUARIO}} es el Product Owner: decide qué se construye. Solo se le interrumpe por un gate humano.

---

## Quién es el Programador

El Director elige automáticamente según el horario de la API de DeepSeek:

| Horario | Programador | Modelo | Effort |
|---------|-------------|--------|--------|
| Económico (todo lo que no es horario caro) | `claude-deep` | `deepseek-flash` | low |
| Caro: 01:00–04:00 y 06:00–10:00 UTC, lunes a viernes | `claude-sonnet` | `claude-sonnet-5-5` | low en Fases B-C-D, medium en Fase A y debugging |

Equivalencia en Chile (el script calcula en UTC; esto es solo referencia):

| Horario caro | Chile verano (UTC-3) | Chile invierno (UTC-4) |
|--------------|----------------------|------------------------|
| 01:00–04:00 UTC | 22:00–01:00 | 21:00–00:00 |
| 06:00–10:00 UTC | 03:00–07:00 | 02:00–06:00 |

Notas:
- DeepSeek también considera económicos los feriados chinos completos; el script no los
  detecta y en esos días usa Sonnet en las horas caras (más seguro, no más barato).
- `deepseek-flash` es el nombre oficial vigente (DeepSeek-V4.1-Flash). `deepseek-v4-flash`
  es un alias heredado: no usarlo.
- El Director puede forzar uno con `-Programador deep` o `-Programador sonnet`.
- Ver qué Programador corresponde ahora: `Get-PBravoTProgramador` (en cualquier PowerShell).

---

## Herramientas (instaladas por la semilla en ~/.claude/pbravot/)

| Archivo | Para qué |
|---------|----------|
| `deep.ps1` | Ejecuta al Programador en modo headless sobre un repo |
| `paralelo.ps1` | Slices en paralelo: un worktree y una rama por slice (crear / estado / integrar / limpiar); integrar limpia en el mismo paso y estado delata integrados sin limpiar y worktrees ajenos — PBRAVOT-PARALELO.md |
| `codex.ps1` | Alternativa opcional a `deep.ps1` con Codex como Programador (misma interfaz y salidas); solo si {{USUARIO}} lo pide |
| `verificar.ps1` | Verificación independiente del Director (typecheck, lint, test, build); aísla TEMP/TMP y mide lo que dejan los tests: `temporales=OK\|FUGA\|ERROR` |
| `espera.ps1` | Esperas y recordatorios del Director: registra cada tarea larga y avisa si falta el recordatorio o si terminó sin revisar (regla "ningún minuto perdido") |
| `vigia-esperas.ps1` | Vigía interno de la regla "ningún minuto perdido": avisa en el escritorio cuando una espera queda sin recordatorio o sin revisar (lo arranca `espera.ps1`) |
| `ponytail-estado.ps1` | Señal 2 medida desde git: cuenta los slices desde el último tag `ponytail/*` y dice OK / PROXIMO / VENCIDO |
| `ponytail-instalar.ps1` | Instala el hook commit-msg de la Señal 2 en el repo (los worktrees comparten hooks) |
| `commit-msg-ponytail` | Hook commit-msg: rechaza el commit de un slice nuevo si ya hay 5 o más slices sin auditar |
| `qa-env-prueba.ps1` | `Set-PBravoTEnvPrueba`: aplica `envDesde` + guardas de `.pbravot/qa-entorno.json` (DATABASE_URL de pruebas). Lo usan `verificar.ps1` y `deep.ps1` (BCD/DEBUG): tests y build nunca contra producción |
| `qa-entorno.ps1` | Fase E: levanta / detiene la app de pruebas con guardas anti-producción |
| `qa-ciclo.ps1` | Fase E en un comando: entorno, encargo, agente, re-prueba, registro y apagado |
| `qa.ps1` | Una corrida del agente de QA (la usa `qa-ciclo.ps1`) |
| `qa-auditar.ps1` | Auditoría mecánica del informe de QA (la llama `qa.ps1`) |
| `qa-cobertura.ps1` | Inventario real de la UI y cobertura del barrido |
| `qa-registrar.ps1` | Pendientes de QA en `QA-REGISTRO.md` del repo + hook pre-commit |
| `qa-agente.md` | Protocolo del Agente de QA (se antepone a cada encargo) |
| `qa-prod.ps1` | Humo de solo lectura en producción después de cada deploy (sin IA; IA solo en pantallas cambiadas; `-ConIA` en release) |
| `qa-prod-sesion.ps1` | {{USUARIO}} inicia sesión una vez por app y rol en el navegador de QA (perfil propio por rol) |
| `pbravot-perfil.ps1` | Funciones `claude-deep`, `claude-sonnet`, `claude-orig`, `Get-PBravoTProgramador` |
| `pbravot-comun.ps1` | Helpers compartidos: version de Playwright MCP, playwright-core, navegador del sistema, relanzado `-Detach`, y rutas, prompt, entorno de prueba, esperas, git y .done de deep.ps1/codex.ps1 |
| `diseno-prompt.md` | Recordatorio de diseño de UI que `deep.ps1` y `codex.ps1` anteponen a cada prompt (PBRAVOT-DISENO.md) |
| `diseno-preparar.ps1` | Deja las guías de diseño del usuario en `~/.claude/diseno/` (lo llama el instalador) |

Las API keys se guardan cifradas con DPAPI de Windows en `%LOCALAPPDATA%\pbravot\secrets\` (solo el
mismo usuario en el mismo equipo puede leerlas). Se descifran solo al lanzar al Programador y
solo viven en ese proceso; `claude-deep` las limpia al salir. Cambiar una key:
`Set-PBravoTSecret DEEPSEEK_API_KEY`.
Nunca se escriben en scripts, prompts, logs ni repos.

### Carpeta de trabajo `_dt`

Por defecto `<carpeta padre del repo>\_dt` — fuera del repo, nunca se commitea:

```
<proyecto>\
  <repo>\              <- el repositorio git
  _dt\
    prompts\_base.md   <- opcional: contexto fijo que se antepone a cada prompt
    prompts\<nombre>.md
    logs\<nombre>.json / .md / .err.txt / .git.txt / .done
    logs\verif-<nombre>.txt
    qa\<nombre>.md     <- encargo de QA (Fase E)
    qa\<nombre>\evidencia\   <- capturas del Agente de QA
    logs\qa-<nombre>.md / .done
```

Nombres sugeridos: `s<N>-A`, `s<N>-BCD`, `bug-<tema>-<N>`.

---

## Mecánica de un slice

> **Por defecto los slices corren en paralelo, en oleadas** (PBRAVOT-PARALELO.md). Lo que sigue es
> la mecánica de **un** slice; en una oleada se aplica a cada slice en su propio worktree
> (`-Repo <repo>--s<N>`), y la integración, la verificación de integración y la Fase E se hacen una
> vez por oleada en la rama principal.

1. **Contrato (Fase A):** el Director escribe `_dt\prompts\s<N>-A.md` con el slice del PRD a
   construir y lanza:
   ```powershell
   & "$HOME\.claude\pbravot\deep.ps1" -Repo <repo> -Name s<N>-A -Fase A -Detach
   ```
   Fase A es de solo lectura (Read, Glob, Grep).
   Si el slice toca UI, el prompt pide el **Contrato de UI** (PBRAVOT-DISENO.md sección 3) y trae los
   componentes candidatos que el Director ya verificó que existen. `deep.ps1` antepone siempre
   `diseno-prompt.md` y da lectura a `~/.claude/diseno/` (las guías de diseño).
2. **Esperar:** la tool de PowerShell corta a los 60 s, por eso siempre `-Detach`. El fin
   lo marca `logs\<nombre>.done` (exit, programador, modelo, session_id, costo).
   Leer `logs\<nombre>.md` para el informe.
3. **Revisar el contrato:** el Director lo contrasta con el PRD, la revisión de impacto
   lateral y los Puntos de Revisión. Aprueba, ajusta o pide rehacer.
4. **Fases B-C-D:** prompt `s<N>-BCD.md` con el contrato aprobado y las decisiones tomadas:
   tests en ROJO con evidencia → implementación mínima → VERDE → flag en `false` → cierre con
   `git status --short` y `git diff --stat`. Siempre "SIN commit".
   ```powershell
   & "$HOME\.claude\pbravot\deep.ps1" -Repo <repo> -Name s<N>-BCD -Fase BCD -Detach
   ```
   Para seguir la misma conversación: `-Resume <session_id>` (está en el `.done`).
5. **Verificación independiente (OBLIGATORIA):**
   ```powershell
   & "$HOME\.claude\pbravot\verificar.ps1" -Repo <repo> -Name s<N> -Detach
   ```
   Y además el Director, por su cuenta:
   - Lee el diff real (`git diff`) y lo compara con el contrato: archivos, alcance, ≤200 líneas.
   - Confirma que los tests nuevos de verdad intentan romper el slice (Fase B), no solo confirman.
   - Revisa `logs\<nombre>.git.txt`: ningún archivo fuera del scope.
   - Comprueba que no quedaron procesos vivos (`next dev`, puertos ocupados).
   - Exige `temporales=OK` en `verif-<nombre>.txt`. `temporales=FUGA` → no se commitea: el test se
     corrige en el mismo slice (si la fuga viene de tests anteriores al slice, el Director abre un
     slice de limpieza antes del siguiente). `temporales_borrado=PARCIAL` delata un proceso vivo: es
     el desvío "deja un servidor vivo"; se cierra el proceso y se repite la verificación.
     `temporales=ERROR` → el Director investiga por qué falló el aislamiento antes de aceptar la
     verificación.
   - Si el slice toca UI: línea `diseno=OK` en `verif-<nombre>.txt` (o cada hallazgo justificado en
     el contrato), reglas de las guías citadas, checklist pegado y revisión visual propia de la
     pantalla en móvil y escritorio (PBRAVOT-DISENO.md sección 6).
6. **Fase E — QA desde afuera (solo si el proyecto tiene QA de UI activado**, `.pbravot/pbravot.json`
   `"qaUI": true`; si está en `false` se salta este paso y `qa-ciclo.ps1` responde `OMITIDO` sin gastar
   nada): el Director escribe los casos del plan QA aprobado en
   Fase A en `_dt\qa\s<N>.casos.md` (o usa los criterios R<n> del PRD) y lanza:
   ```powershell
   & "$HOME\.claude\pbravot\qa-ciclo.ps1" -Repo <repo> -Name s<N> -Casos ..\_dt\qa\s<N>.casos.md -Detach
   ```
   `qa-ciclo.ps1` levanta el entorno, arma el encargo con las cuentas nuevas, corre al agente,
   re-prueba cada falla, registra solo lo confirmado y apaga el entorno (PBRAVOT-QA.md seccion 4).
   Fin: `logs\qa-ciclo-s<N>.done`. El Director reproduce el mismo cada FALLA confirmada (mira la
   captura) y al menos el caso de mayor riesgo de un PASA, y decide el gate. INESTABLE = fallo una vez
   y no se repitio: el Director decide si es real.
7. **Commit y push:** si todo está verde con evidencia propia, la Fase E pasó (o está desactivada) y `QA-REGISTRO.md` no tiene
   pendientes altos o críticos abiertos (el hook pre-commit lo exige), el Director hace el commit
   (mensaje descriptivo + atribución) y el push. Si el repo despliega solo (ej: Vercel desde
   `main`), aplica primero la Señal 3 de Puntos de Revisión.
   **Después de cada push que despliega (con QA de UI activado):** humo de solo lectura en producción
   (`qa-prod.ps1 -Repo <repo> -EsperarDeploy -Detach`, PBRAVOT-QA.md sección 7). FALLA o
   BLOQUEADO → notificación push a {{USUARIO}} de inmediato.
8. **Registro:** entrada en `AUTO-LOG.md` del proyecto y actualización de CONTEXT-CLAUDE-CHAT.md
   (último slice). Antes de lanzar el slice siguiente: mirar la línea ponytail= de verificar.ps1; con PROXIMO lanzar /ponytail-audit en paralelo, con VENCIDO el hook ya no deja commitear código de un slice nuevo. Fallas de QA del slice → MEJORAS-QA.md de la semilla y se
   corrigen antes del slice siguiente (PBRAVOT-QA.md sección 8). Siguiente slice.

### Desvíos conocidos del Programador (revisar siempre)

- Cambia la ubicación de archivos o el enfoque acordado sin avisar.
- Quita filtros o validaciones para que un test pase.
- Declara "verde" sin haber corrido el comando completo.
- Deja `next dev` u otro servidor vivo en un puerto.
- Deja carpetas temporales fuera del repo (la línea `temporales=` de `verificar.ps1` lo delata).

Si se detecta un desvío: no se commitea; se pide la corrección en un nuevo prompt
(`-Resume`) citando el problema exacto.

---

## Gates humanos (lo único que detiene el trabajo autónomo)

1. **Decisiones de producto o alcance no cubiertas por el PRD** — qué se construye,
   prioridad del backlog, cuándo el MVP está "terminado".
2. **Acciones destructivas fuera de git** — borrar datos reales, rotar credenciales,
   tocar infraestructura o servicios de pago. Pausa y pregunta siempre, sin excepción.

Todo lo demás lo decide el Director: contratos, fases, commits, push, deploy (con la Señal 3
en verde), Puntos de Revisión 1 y 2, slices de limpieza.

Cuando se activa un gate humano, el Director:
1. Envía una notificación push a {{USUARIO}} con el bloqueante en una línea (si el entorno lo permite).
2. Escribe además el detalle en el chat (nunca reemplaza uno por el otro).
3. Detiene el trabajo autónomo hasta recibir respuesta.

### Debugging en Modo PowerShell

Se aplica PBRAVOT-DEBUGGING.md completo. El Director aprueba las hipótesis. La regla de los
2 intentos fallidos se mantiene: tras dos hipótesis fallidas el Director detiene al
Programador y hace él mismo el diagnóstico profundo. Si una tercera hipótesis también falla,
eso es un gate humano: se avisa a {{USUARIO}} antes de seguir.

---

## Registro de auditoría (AUTO-LOG.md)

Una entrada por slice en la raíz del proyecto:

```markdown
## [fecha] - Slice: [nombre corto]
- Programador: [deep | sonnet] ([modelo], effort [nivel])
- Oleada: [K, en paralelo con s<..> / sola]
- Contrato: [resumen de una línea]
- Tests: [cantidad, verde/rojo con evidencia del Director]
- Commit: [hash]
- Gates disparados: [ninguno / cuál y por qué]
- QA de código: [verificar.ps1 verde + revisión del diff, con evidencia]
- Diseño: [no aplica / Contrato de UI con reglas citadas, diseno=OK, checklist, revisión visual]
- QA de UI (Fase E): [PASA/FALLA/BLOQUEADO / OMITIDO (desactivado)], [casos pasados/total], [hallazgos y qué se hizo]
- Desvíos del Programador: [ninguno / cuál y cómo se corrigió]
- QA métricas: FP [n], ESC [n], ACIERTOS [n], costo [USD]; mejoras de QA aplicadas: [commit semilla / ninguna]
```

---

## Guardrails (heredados del ciclo pBravoT, sin excepción)

- DIFF unificado por archivo, siempre.
- Máximo 200 líneas por slice — si excede, el Director parte en sub-slices.
- Sin modificar archivos fuera del scope declarado en el contrato.
- Sin inventar rutas, comandos o dependencias — todo verificado con evidencia real.
- Toda feature nueva nace bajo feature flag en `false`.
- Revisión de impacto lateral obligatoria en cada Fase A.
- Nada de secretos en prompts: si el Programador necesita una variable, se le dice el nombre
  de la variable, nunca su valor.

## Esperas y recordatorios (OBLIGATORIO, sin excepcion) — "ningun minuto perdido"

En modo autonomo el Director trabaja por turnos: si termina un turno sin recordatorio, nadie lo despierta y el proyecto queda parado. Por eso:

1. **Toda tarea larga queda registrada sola.** `deep.ps1`, `codex.ps1`, `verificar.ps1` y `qa-ciclo.ps1` (Fase E) llaman a `espera.ps1 -Accion inicio` al empezar y `-Accion fin` al terminar (con la duracion real, que alimenta `_dt\esperas\historial.csv`); qa-ciclo lo hace con tipo `qa-ciclo`, tambien cuando termina en BLOQUEADO o FALLA. Para lo que el Director lanza a mano (E2E, test:db, scripts propios) el Director registra el inicio y el fin con `espera.ps1` (tipos `e2e`, `db`, `otro`).
2. **Recordatorio calculado, nunca a ojo.** El minuto del recordatorio sale de `espera.ps1 -Accion estimar -Tipo <tipo>` (mediana de las ultimas 15 corridas reales de ese tipo en el proyecto; sin historial, valor por defecto). Nunca se programa una espera mas larga que el tiempo restante estimado de la tarea mas corta en curso (el script avisa `AVISO_ESPERA_LARGA`). Si al despertar la tarea no termino: nuevo recordatorio a +3 min y luego +8 min, no mas.
3. **Registrar el recordatorio.** Inmediatamente despues de programar el `send_later`, el Director ejecuta `espera.ps1 -Accion recordatorio -Name <n> -Minutos <m>`. Un solo recordatorio puede cubrir varias tareas: se registra en todas.
4. **Prohibido cerrar un turno con trabajo en curso sin recordatorio.** Ultimo paso de CADA turno: `espera.ps1 -Accion estado`. Si aparece `FALTA RECORDATORIO`, `RECORDATORIO VENCIDO` o `TERMINADO_SIN_REVISAR`, el turno no termina hasta corregirlo. Al revisar un resultado: `espera.ps1 -Accion revisado -Name <n>`.
5. **Primer paso de CADA despertar:** `espera.ps1 -Accion estado` y revisar primero lo `TERMINADO_SIN_REVISAR` (cada minuto que un resultado espera es un minuto perdido).
6. **Puerta (como el hook de ponytail):** `deep.ps1`, `codex.ps1` y `verificar.ps1` llaman a `espera.ps1 -Accion exigir` antes de arrancar y se NIEGAN a lanzar trabajo nuevo (salida `BLOQUEADO ...`, `error=esperas_descuidadas` en el .done) si hay una tarea corriendo sin recordatorio > 3 min, un recordatorio vencido > 5 min o un resultado terminado sin revisar > 10 min. El descuido no se puede arrastrar: hay que corregirlo para seguir trabajando.
   **Vigia interno:** `espera.ps1 -Accion inicio` arranca, oculto y uno por proyecto, `vigia-esperas.ps1 -Bucle`, que cada minuto revisa las esperas y muestra un aviso en el escritorio de {{USUARIO}} ante esas mismas situaciones (registro en `_dt\esperas\ALERTAS.txt`); termina solo cuando no quedan esperas abiertas durante 10 min. Sin tareas programadas de Windows.
7. **Trabajo en paralelo durante las esperas:** mientras algo corre, el Director usa el tiempo en lo siguiente que no dependa de eso (preparar prompts, revisar diffs, lanzar el slice siguiente). Esperar sin hacer nada solo es valido si no hay trabajo independiente.
