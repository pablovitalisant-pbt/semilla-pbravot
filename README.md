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
| Agente de QA | Claude Code headless (Sonnet 5.5) | Prueba cada slice desde afuera, en un navegador aislado y sin acceso al código |

---

## Requisitos (una sola vez)

1. **Node.js** 18 o superior — https://nodejs.org
2. **Claude Code**:
   ```powershell
   npm install -g @anthropic-ai/claude-code
   ```
   e iniciar sesión una vez con `claude`.
3. **Git** — https://git-scm.com
4. **Cuenta en Claude** — https://claude.ai (plan con Claude Code)
5. **API key de DeepSeek** — https://platform.deepseek.com
6. **App de escritorio de Claude** con acceso a PowerShell en el PC (es lo que permite al
   Director operar al Programador).
7. **Google Chrome** (o Microsoft Edge, que viene con Windows) para la Fase E de QA.

---

## Instalación de la semilla

```powershell
git clone https://github.com/pablovitalisant-pbt/semilla-pbravot.git
cd semilla-pbravot
powershell -ExecutionPolicy Bypass -File .\instalar-semilla.ps1
```

El instalador:
- Copia los protocolos a `~/.claude/` y los scripts del Modo PowerShell a `~/.claude/pbravot/`.
- Retira archivos de versiones anteriores a `~/.claude/backups/`.
- Pide la API key de DeepSeek y la guarda cifrada con DPAPI de Windows (solo tu usuario en tu
  equipo puede leerla). Nunca queda en texto plano ni en variables de entorno globales.
  Para cambiarla: `Set-PBravoTSecret DEEPSEEK_API_KEY`.
- Engancha las funciones `claude-deep`, `claude-sonnet` y `claude-orig` en tus perfiles de
  PowerShell 5.1 y 7.
- Fusiona en `~/.claude/settings.json` los permisos, plugins y ajustes de modelo de la metodología.
- Instala los plugins: ponytail, improve y github.
- Deja descargado Playwright MCP (versión fijada) para el Agente de QA.

Es re-ejecutable: para actualizar, `git pull` y volver a correrlo (`-Force` evita preguntas).

Verificar en una terminal nueva:

```powershell
Get-ChildItem "$HOME\.claude\pbravot"
Get-PBravoTProgramador      # deep o sonnet según la hora
```

### Configurar Claude chat (una sola vez)

1. Abre https://claude.ai → **Settings → Profile → Preferencias personales**.
2. Pega el contenido de `instrucciones-claude-chat.md`.
3. Guarda.

---

## Cómo se trabaja

### Proyecto nuevo — Sesión 0

En una conversación nueva con Claude, pega el template de Sesión 0 (al final de
`instrucciones-claude-chat.md`) con tu proyecto descrito. Claude propone el stack; cuando
confirmas, genera PRD.md, CLAUDE.md, CONTEXT-CLAUDE-CHAT.md y el script de creación, lo
ejecuta en tu PC y empieza a construir.

### Desarrollo — Modo PowerShell (por defecto)

Le dices al Director qué proyecto avanzar ("siguiente slice", "corre el backlog de X").
El Director, solo:

1. Pide al Programador el **contrato** del slice (solo lectura) y lo aprueba o ajusta.
2. Pide **tests que intentan romper el slice** (en rojo), la **implementación mínima** y la
   **verificación** (en verde, con la feature nueva apagada en `config/feature-flags.json`).
3. **Verifica por su cuenta**: lee el diff, corre tests, typecheck y build él mismo.
4. Lanza la **Fase E (QA)**: un Agente de QA independiente prueba el slice desde afuera, en un
   navegador aislado, con los criterios de aceptación del PRD. El Director reproduce él mismo
   cada falla antes de decidir.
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
- **QA independiente en cada slice** — quien prueba no escribió el código ni puede leerlo; solo entornos de prueba y cuentas sintéticas.
- **Nada de secretos en texto plano** — las API keys se guardan cifradas (DPAPI) y solo se descifran al lanzar al Programador.

---

## Archivos de este repositorio

| Archivo | Para qué sirve |
|---------|----------------|
| `instalar-semilla.ps1` | Instala o actualiza la semilla en una máquina |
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
| `pbravot/verificar.ps1` | Verificación independiente del Director |
| `pbravot/pbravot-perfil.ps1` | Funciones de PowerShell de la metodología |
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
Clona el repo, corre `instalar-semilla.ps1` y pega `instrucciones-claude-chat.md` en claude.ai.

## Mejora continua de QA

`MEJORAS-QA.md`: bitácora de falsos positivos, bugs escapados, fricciones, costos y aciertos de QA. Se corrige al cerrar cada slice (PBRAVOT-QA.md sección 8).
