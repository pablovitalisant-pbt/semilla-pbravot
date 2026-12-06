# Semilla pBravoT — Desarrollo de Software con IA

El Método pBravoT es un sistema de trabajo para construir software con Inteligencia Artificial
de forma controlada: tú decides qué se construye, un Director Técnico (Claude) toma las
decisiones técnicas y verifica todo, y un Programador (Claude Code) escribe el código en
ciclos pequeños con tests que intentan romperlo.

Esta semilla instala en cualquier PC con Windows todo lo que la metodología necesita para
funcionar igual que en la máquina original.

---

## Cómo funciona en una frase

Tú describes el producto. El Director Técnico dirige y verifica. El Programador construye.
Nadie aprueba cada paso a mano: solo se te consulta lo que es realmente tuyo decidir.

---

## Roles

| Rol | Quién | Qué hace |
|-----|-------|----------|
| Product Owner | Tú | Decide qué se construye y responde los gates humanos |
| Director Técnico | Claude (chat / app) | Arquitectura, decisiones técnicas, prompts, verificación propia, commits |
| Programador | Claude Code headless | `claude-deep` (DeepSeek) en horario económico, `claude-sonnet` (Sonnet 5.5) en horario caro |
| Agente de QA | Claude Code headless (Sonnet 5.5) | Opcional (QA de UI): prueba la app desde afuera, en un navegador aislado y sin acceso al código |

---

## Instalación (sin saber nada técnico)

### Opción A — Pídeselo a Claude Desktop (recomendada)

Abre la app de escritorio de Claude (con acceso a PowerShell en tu PC) y pégale esto:

> Instala la semilla pBravoT en este PC. Usa PowerShell de Windows. Pasos: (1) si no hay `git`,
> instala Git for Windows (winget `Git.Git` o el instalador oficial de git-scm.com). (2) Clona
> `https://github.com/pablovitalisant-pbt/semilla-pbravot.git` en `Documents\semilla-pbravot`
> (si ya existe, `git pull`). (3) Ejecuta
> `powershell -ExecutionPolicy Bypass -File "$HOME\Documents\semilla-pbravot\instalar-semilla.ps1" -NoInteractivo -Nombre "<mi nombre>"`
> con el nombre con el que me conoces. Si Windows pide permiso de administrador, avísame para que
> pulse "Sí". Al final dime en palabras simples qué me queda por hacer.

El instalador revisa el PC, instala lo que falte y te deja una lista corta de lo único que queda de
tu lado (normalmente: pegar tus instrucciones en claude.ai, que ya quedan copiadas al portapapeles).
Lo que solo tú debes escribir (tu API key de DeepSeek, tu inicio de sesión en Claude Code) se abre
en una ventana propia: nunca pasa por el chat.

### Opción B — A mano

1. Descarga el repo (botón **Code → Download ZIP** en GitHub, y descomprímelo) o clónalo con git.
2. Clic derecho en `instalar-semilla.ps1` → **Ejecutar con PowerShell**
   (o: `powershell -ExecutionPolicy Bypass -File .\instalar-semilla.ps1`).
3. Responde dos preguntas: cómo te llamas (si ya iniciaste sesión en Claude Code, propone el nombre
   de tu cuenta) y tu API key de DeepSeek (opcional).

### Qué revisa e instala solo (`instalar-requisitos.ps1`)

| Requisito | Para qué | Versión |
|-----------|----------|---------|
| Permiso de scripts (RemoteSigned, solo tu usuario) | Que PowerShell cargue `claude-deep` / `claude-sonnet` | — |
| Git for Windows | Repos, commits, Git Bash para Claude Code | La última |
| Node.js | `npx` del Agente de QA y los proyectos JS/TS | **LTS vigente** (mínimo 22) |
| PowerShell 7 | Terminal moderna (los scripts también corren en Windows PowerShell 5.1, que viene con Windows) | **LTS vigente**: soporte largo y estable, mejor que la "Stable" de soporte corto |
| Claude Code | El Programador y el Agente de QA | Instalador oficial nativo |
| curl, Edge/Chrome | Descargas y navegador del QA de UI | Vienen con Windows: solo se revisan |

Las versiones LTS se consultan en línea al instalar (no están fijas en el script). Lo que ya está
instalado en una versión que sirve no se toca. Los instaladores que necesitan administrador muestran
el aviso de Windows: solo hay que pulsar "Sí". Para solo revisar sin instalar:
`.\instalar-requisitos.ps1 -SoloRevisar`.

Además necesitas (no se instalan solos): una **cuenta de Claude** con Claude Code (Pro, Max, Team o
Enterprise) y, opcional, una **API key de DeepSeek** (https://platform.deepseek.com): sin ella el
Programador usa Sonnet a toda hora.

### Qué deja instalado la semilla

- Los protocolos en `~/.claude/` y los scripts del Modo PowerShell en `~/.claude/pbravot/`,
  **personalizados con tu nombre** (el Director Técnico te llama así).
- La API key de DeepSeek cifrada con DPAPI de Windows (solo tu usuario en tu equipo puede leerla).
  Para cambiarla: `Set-PBravoTSecret DEEPSEEK_API_KEY`.
- Las funciones `claude-deep`, `claude-sonnet` y `claude-orig` en tus perfiles de PowerShell 5.1 y 7.
- Los permisos, plugins (ponytail, improve, github) y ajustes de modelo en `~/.claude/settings.json`.
- Playwright MCP (versión fijada en `pbravot/playwright-mcp.txt`) para el Agente de QA.
- El skill `pbravot-diseno-ui` en `~/.claude/skills/` y la **guía de diseño de UI** de la semilla (carpeta
  `diseno/`) en `~/.claude/diseno/`, con su índice: Claude la lee siempre antes de tocar una UI.
  Opcional: agregar guías propias (ej. un libro de diseño que compraste, en PDF: se instala con texto e
  imagen por página) con `instalar-semilla.ps1 -GuiasDiseno <guia.md>,<libro.pdf>`; se recuerdan para las
  próximas instalaciones. Los libros de terceros no se suben al repo.
- Tus instrucciones de claude.ai personalizadas en `~/.claude/pbravot/instrucciones-claude-chat.md`: el instalador las deja copiadas en el portapapeles y se pegan en claude.ai → Configuración (Settings) → Instrucciones para Claude (en la app móvil: Perfil).

Es re-ejecutable: para actualizar, `git pull` y volver a correrlo (`-Force` evita preguntas).
Cambiar el nombre: `instalar-semilla.ps1 -Force -Nombre <nombre>`.

---
## Cómo se trabaja

### Proyecto nuevo — Sesión 0

En una conversación nueva con Claude, pega el template de Sesión 0 (al final de
`instrucciones-claude-chat.md`) con tu proyecto descrito. Claude propone el stack; cuando
confirmas (y eliges una de las 2-3 direcciones visuales que te muestra), genera PRD.md, CLAUDE.md, CONTEXT-CLAUDE-CHAT.md, DESIGN.md y el script de creación, lo
ejecuta en tu PC y empieza a construir.

### Desarrollo — Modo PowerShell, en paralelo (por defecto)

Le dices al Director qué proyecto avanzar ("siguiente slice", "corre el backlog de X").
El Director arma un **plan de oleadas**: los slices que no dependen entre sí ni tocan los mismos
archivos corren **a la vez**, cada uno en su propia copia del repo (`paralelo.ps1`, git worktree).
Después los integra en orden y verifica el conjunto. Detalle: `PBRAVOT-PARALELO.md`.

Por cada slice, el Director, solo:

1. Pide al Programador el **contrato** del slice (solo lectura) y lo aprueba o ajusta.
2. Pide **tests que intentan romper el slice** (en rojo), la **implementación mínima** y la
   **verificación** (en verde, con la feature nueva apagada en `config/feature-flags.json`).
3. **Verifica por su cuenta**: lee el diff, corre tests, typecheck y build él mismo.
4. **Solo si activaste el QA de UI:** lanza la **Fase E**, un Agente de QA independiente que prueba
   desde afuera, en un navegador aislado, con los criterios de aceptación del PRD (en paralelo: una
   vez por oleada). El Director reproduce él mismo cada falla antes de decidir.
5. Hace el **commit** y registra el slice en `AUTO-LOG.md`.
6. Sigue con el siguiente slice.

Solo te interrumpe (con notificación push) ante un **gate humano**:
- una decisión de producto que el PRD no cubre,
- una acción destructiva fuera de git (borrar datos reales, rotar credenciales, infraestructura),
- un bug que resistió tres hipótesis.

Detalle completo: `PBRAVOT-MODO-POWERSHELL.md`.

### Modo manual

Si quieres aprobar cada fase tú mismo, dile "modo manual" y trabaja directo en la terminal:

```powershell
cd [proyecto]
claude-deep        # o claude-sonnet en horario caro de DeepSeek
```

---

## Horario de DeepSeek

DeepSeek cobra el doble de 01:00 a 04:00 y de 06:00 a 10:00 UTC, de lunes a viernes.
En ese horario el Programador pasa a ser Claude Sonnet 5.5; el resto del tiempo, DeepSeek.
El cambio es automático (`deep.ps1 -Programador auto`).

---

## Reglas del sistema

- **Máximo 200 líneas por slice** — si es más grande, se divide.
- **Tests que intentan romper** — no tests que solo confirman.
- **El Programador nunca commitea** — el Director commitea tras verificar con evidencia propia.
- **Sin tocar archivos fuera del contrato.**
- **Toda feature nueva nace apagada** en `config/feature-flags.json`.
- **QA de código siempre** — tests que intentan romper, lint, typecheck, build y verificación propia del Director en cada slice.
- **QA de UI opcional** — lo eliges una vez en la Sesión 0 (y lo cambias cuando quieras): quien prueba no escribió el código ni puede leerlo; solo entornos de prueba y cuentas sintéticas.
- **Diseño desde el día 1** — la dirección visual se elige en la Sesión 0 (`DESIGN.md`), cada slice con UI trae su Contrato de UI y todos leen tus guías de diseño antes de tocar la UI. Componentes de registries (shadcn/ui y compatibles), nunca colores en duro (`PBRAVOT-DISENO.md`).
- **Paralelo por defecto** — todo slice que puede avanzar a la vez que otro, avanza a la vez.
- **Nada de secretos en texto plano** — las API keys se guardan cifradas (DPAPI) y solo se descifran al lanzar al Programador.

---

## Archivos de este repositorio

| Archivo | Para qué sirve |
|---------|----------------|
| `instalar-semilla.ps1` | Instala o actualiza la semilla en una máquina (llama a `instalar-requisitos.ps1`) |
| `instalar-requisitos.ps1` | Revisa e instala lo que el PC necesita (Git, Node.js LTS, PowerShell 7 LTS, Claude Code) |
| `PBRAVOT-PARALELO.md` | Slices en paralelo: plan de oleadas, worktrees, integración |
| `PBRAVOT-DISENO.md` | Diseño de UI: DESIGN.md, Contrato de UI, guías de diseño, fuentes de componentes, reglas anti-slop |
| `skills/pbravot-diseno-ui/` | Skill de Claude Code que se activa al diseñar o tocar UI |
| `diseno/` | Guía de diseño de UI que la semilla instala a todo usuario (`Guia-de-diseno-UI-UX.md`: videos públicos de UXPeak + Material 3 + GOV.UK + USWDS) con 68 imágenes "Hacer / No hacer" de Material 3; roles en `*.rol.txt` y `roles-conocidos.json` |
| `pbravot/diseno-preparar.ps1`, `pbravot/diseno-prompt.md` | Instala las guías de diseño en `~/.claude/diseno/` y recordatorio que se antepone a cada prompt |
| `pbravot/paralelo.ps1` | Un worktree y una rama por slice: crear / estado / integrar / limpiar; integrar limpia en el mismo paso y estado delata integrados sin limpiar y worktrees ajenos |
| `pbravot/codex.ps1` | Alternativa opcional a `deep.ps1` con Codex como Programador |
| `pbravot/qa-env-prueba.ps1` | Entorno de pruebas para tests y build (nunca producción) |
| `pbravot/qa-prod-cobertura.ps1` | Cobertura del humo en producción |
| `pbravot/qa-prod-renovar.js` | Renueva y comprueba la sesión de cada rol del humo |
| `pbravot/qa-prod-guardia.ps1`, `qa-prod-barrera.js`, `qa-prod-solo-lectura.js`, `qa-prod-agente.md` | Barreras de solo lectura del humo en producción |
| `pbravot/playwright-mcp.txt` | Versión única de Playwright MCP |
| `pbravot/pruebas/`, `pbravot/playwright-core-local.js` | Pruebas de la propia semilla (no se instalan; ver abajo) |
| `experimental/` | Experimentos que la semilla no instala; ver el README de cada uno |
| `docs/ESTADO-ACTUAL.md` | Traspaso del mantenedor: estado del desarrollo de la semilla (no hace falta para usarla) |
| `docs/historial/` | Notas de traspaso antiguas (solo referencia) |
| `instrucciones-claude-chat.md` | Preferencias personales de claude.ai (Director Técnico) |
| `CLAUDE.md` | Semilla global que lee Claude Code (Programador) |
| `PBRAVOT-MODO-POWERSHELL.md` | Protocolo del modo por defecto |
| `PBRAVOT-FASE-B.md` | Detalle de la fase de tests |
| `PBRAVOT-DEBUGGING.md` | Protocolo de resolución de bugs |
| `PBRAVOT-PUNTOS-REVISION.md` | Revisiones obligatorias por señales |
| `PBRAVOT-SESION-0.md` | Reglas de los artefactos de proyecto nuevo |
| `PBRAVOT-QA.md` | QA: plan en Fase A, Fase E desde afuera, gate y release |
| `pbravot/qa-entorno.ps1` | Levanta / detiene la app de pruebas con guardas anti-producción |
| `pbravot/qa-ciclo.ps1` | Fase E en un comando (entorno, encargo, agente, re-prueba, registro, apagado) |
| `pbravot/qa.ps1` | Una corrida del Agente de QA (la usa qa-ciclo.ps1) |
| `pbravot/qa-auditar.ps1` | Auditoría automática del informe de QA |
| `pbravot/qa-cobertura.ps1` | Inventario real de la UI y cobertura del barrido |
| `pbravot/qa-registrar.ps1` | Pendientes de QA en el repo + bloqueo de commit |
| `pbravot/qa-agente.md` | Protocolo del Agente de QA |
| `pbravot/qa-continuar.ps1` | Encargo de continuación de un barrido incompleto |
| `pbravot/qa-prod.ps1` | Humo de solo lectura en producción después de cada deploy (sin IA; IA solo en pantallas cambiadas) |
| `pbravot/qa-prod-sesion.ps1` | Inicio de sesión una vez por app y rol en el navegador de QA |
| `pbravot/qa-prod-mecanico.js` | Revisión del humo sin IA (Playwright, 0 tokens) |
| `pbravot/deep.ps1` | Ejecuta al Programador en modo headless |
| `pbravot/verificar.ps1` | Verificación independiente del Director (aísla temporales): mide lo que dejan los tests con `temporales=OK\|FUGA\|ERROR` |
| `pbravot/espera.ps1` | Esperas y recordatorios del Director: registra cada tarea larga y avisa si falta el recordatorio o si terminó sin revisar (regla "ningún minuto perdido") |
| `pbravot/vigia-esperas.ps1` | Vigía interno de la regla "ningún minuto perdido": avisa en el escritorio cuando una espera queda sin recordatorio o sin revisar (lo arranca `espera.ps1`) |
| `pbravot/ponytail-estado.ps1` | Señal 2 medida desde git: cuenta los slices desde el último tag `ponytail/*` y dice OK / PROXIMO / VENCIDO |
| `pbravot/ponytail-instalar.ps1` | Instala el hook commit-msg de la Señal 2 en el repo (los worktrees comparten hooks) |
| `pbravot/commit-msg-ponytail` | Hook commit-msg: rechaza el commit de un slice nuevo si ya hay 5 o más slices sin auditar |
| `pbravot/pbravot-perfil.ps1` | Funciones de PowerShell de la metodología |
| `pbravot/pbravot-comun.ps1` | Helpers compartidos: version de Playwright MCP, playwright-core, navegador del sistema, relanzado `-Detach`, y rutas, prompt, entorno de prueba, esperas, git y .done de deep.ps1/codex.ps1 |
| `pbravot/settings-pbravot.json` | Ajustes de Claude Code que la metodología necesita |

---

## Preguntas frecuentes

**¿Necesito saber programar?**
No. Describes qué quieres y validas el producto. Ayuda entender a grandes rasgos qué hace tu software.

**¿Qué pasa si el Programador se equivoca?**
Cada slice es pequeño y el Director verifica todo antes de commitear. Si algo falla, el daño está
contenido y revertir es trivial con git.

**¿Funciona en Mac o Linux?**
Los protocolos sí. Los scripts del Modo PowerShell están hechos para Windows (PowerShell 5.1 y 7).

**¿Qué es una feature flag?**
Un interruptor en `config/feature-flags.json`. Lo nuevo nace en `false` (apagado) hasta que se valida.

**¿Y si cambio de máquina?**
Pídeselo a Claude Desktop (Opción A) o corre `instalar-semilla.ps1`; al final pega en claude.ai las instrucciones que quedan en el portapapeles.

**¿Puedo desactivar el QA de UI a mitad de un proyecto?**
Sí: dile al Director "desactiva QA de UI" (o "activa QA de UI"). No te lo vuelve a preguntar.

## Pruebas de la semilla

`pbravot/pruebas/` tiene pruebas de los propios scripts (guardas anti-producción, auditoría,
cobertura, barreras de solo lectura). Se corren desde el repo, por ejemplo:
`powershell -ExecutionPolicy Bypass -File .\pbravot\pruebas\probar-env-prueba.ps1`.

## Mejora continua de QA

`MEJORAS-QA.md`: bitácora de falsos positivos, bugs escapados, fricciones, costos y aciertos de QA. Se corrige al cerrar cada slice (PBRAVOT-QA.md sección 8).
