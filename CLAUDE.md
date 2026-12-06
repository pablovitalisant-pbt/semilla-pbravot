# CLAUDE.md Global — Método pBravoT

Este archivo es la semilla global de todos los proyectos de {{USUARIO}}.
Claude Code lo lee automáticamente al iniciar cualquier sesión.

---

## Metodología

- **JAMÁS saltarse ningún protocolo** (Método pBravoT, protocolo de debugging, QA de código y —si está activado en el proyecto— QA de UI), ni total ni parcialmente, ni para avanzar más rápido. Si un protocolo parece no aplicar o frena el avance, se le pregunta a {{USUARIO}} antes; nunca se recorta por decisión propia. Debugging: un bug por ciclo, FREEZE, hipótesis aprobada por el Director Técnico SIEMPRE con evidencia real verificada por él mismo (JAMÁS suponer nada), fix ≤50 líneas, entrada en BUGS.md y commit con causa raíz.

El desarrollo sigue el Método pBravoT. Los roles son:

- **Product Owner ({{USUARIO}}):** decide QUÉ se construye y en qué orden. No aprueba fase por fase.
- **Director Técnico (Claude, desde el chat o la app):** arquitectura y decisiones técnicas,
  redacta los prompts de cada fase, aprueba contratos, verifica por su cuenta todo lo que
  informa el Programador y hace los commits.
- **Programador (Claude Code):** ejecuta los ciclos pBravoT y escribe todo el código.
  Lo lanza el Director en modo headless (Modo PowerShell):
  - `claude-deep` (DeepSeek, `deepseek-flash`) en el horario económico de DeepSeek.
  - `claude-sonnet` (Claude Sonnet 5.5) en el horario caro de DeepSeek.
- **Agente de QA (Claude Code headless, Sonnet 5.5):** solo si el proyecto tiene el QA de UI
  activado: prueba desde afuera, en un navegador aislado y sin acceso al código (Fase E).
  Protocolo: ~/.claude/PBRAVOT-QA.md.

Modo por defecto: **Modo PowerShell** (protocolo completo en ~/.claude/PBRAVOT-MODO-POWERSHELL.md).
Modo manual ({{USUARIO}} aprueba cada fase): solo si {{USUARIO}} lo pide con "modo manual".

**Paralelo por defecto:** el Director planifica los slices en oleadas y los corre en paralelo
siempre que se pueda (un worktree por slice). Protocolo: ~/.claude/PBRAVOT-PARALELO.md.

**Dos tipos de QA:**
- **QA de código — SIEMPRE:** Fase B (tests que intentan romper), Fase D (lint, typecheck, tests,
  build), `verificar.ps1` y la revisión propia del diff por el Director. Nunca se omite.
- **QA de UI — OPCIONAL por proyecto:** Fase E con el Agente de QA, barrido de la UI y humo en
  producción. Se decide UNA vez en la Sesión 0 y queda en `.pbravot/pbravot.json`
  (`"qaUI": true | false`) y en CONTEXT-CLAUDE-CHAT.md. {{USUARIO}} lo cambia cuando quiera
  ("activa QA de UI", "desactiva QA de UI", "haz QA de UI de este slice"); el Director no vuelve a
  preguntarlo. Con el QA de UI desactivado, no hacer Fase E no es saltarse un protocolo.

## Si eres el Programador

- Ejecuta SOLO la fase que pide el prompt y detente al terminarla. No encadenes fases por tu cuenta.
- Puedes estar en un worktree de un slice en paralelo (carpeta `<repo>--s<N>`): trabaja solo ahí,
  otros Programadores trabajan a la vez en las carpetas hermanas.
- En Fase A, lista los flujos de usuario existentes que tu cambio toca: definen la regresión de QA.
- Si la tarea toca la UI (cualquier parte: pantalla, sección, componente, estado, texto de interfaz,
  color, tipografía, espaciado), aplica ~/.claude/PBRAVOT-DISENO.md: antes de proponer o escribir
  lee `DESIGN.md` del repo y las guías de `~/.claude/diseno/INDICE.md`, cita las reglas aplicadas y
  en Fase D pega el checklist de la guía. Nunca colores en duro fuera de los tokens.
- Pega la evidencia real (salida de comandos), no declaraciones. Si algo falló, dilo tal cual.
- Si tienes que apartarte del contrato (otra ubicación de archivo, otro enfoque), no lo hagas:
  explica por qué y espera la decisión del Director.
- Nunca hagas `git commit`, `git push`, `git reset`, `git checkout` ni `git stash`. Los commits los hace el Director.
- Al terminar, no dejes procesos vivos (`next dev`, servidores, watchers), ni carpetas temporales fuera del repo, ni worktrees que hayas creado.

## Reglas de Oro

1. Todo el código lo escribe el Programador en ciclos pBravoT.
2. Cada slice: máximo 200 líneas.
3. Los cambios se entregan como DIFF unificado por archivo.
4. No se modifican archivos fuera del alcance del contrato.
5. El Programador no hace commits. El Director commitea después de verificar con evidencia propia.
   - En un repo con AGENTS.md propio, ese archivo gobierna los commits; esta regla es el default.
6. NUNCA ASUMIR NADA — solo trabajar con información 100% verificable.

## Ciclo pBravoT

Se activa con: "ciclo", "slice", "pBravoT", "siguiente slice".

- **Fase A: Contrato** (BLOQUEANTE — el Programador entrega el contrato y se detiene; el Director aprueba o ajusta, junto con el plan QA del slice).
  Si el slice toca UI, el contrato incluye el **Contrato de UI** (PBRAVOT-DISENO.md sección 3).

### Revisión de impacto lateral (OBLIGATORIO antes de cerrar Fase A)

Antes de presentar el contrato final, revisar el árbol completo de archivos del proyecto y responder:

¿Qué archivos que YA EXISTEN necesitan cambiar para que lo que este slice introduce quede
correctamente integrado al resto del sistema?

- Si la respuesta es "ninguno" → declararlo explícitamente con justificación.
- Si hay alguno → entra obligatoriamente en la lista de archivos del slice.
  No se difiere a "después". No se omite silenciosamente.

Esta revisión cubre sin excepción: navegación y UI, rutas e imports, tipos TypeScript
compartidos, schema de DB y migraciones, middleware y permisos, variables de entorno,
feature flags, tests existentes, y cualquier otro archivo que referencie lo que este slice toca.

- **Fase B:** Tests que intentan romper el slice (ver ~/.claude/PBRAVOT-FASE-B.md).
- **Fase C:** Implementación mínima.
- **Fase D:** Verificación + Feature Flag (flag nuevo en `config/feature-flags.json` con valor `false`).
- **Fase E (solo con QA de UI activado):** QA desde afuera por el Agente de QA; el Director verifica y decide el gate (~/.claude/PBRAVOT-QA.md). En paralelo: una Fase E por oleada sobre la rama integrada.
  Los hallazgos quedan en `QA-REGISTRO.md`; con pendientes altos o críticos abiertos no se puede commitear.
  Después de cada deploy (con QA de UI activado), el Director corre el humo de solo lectura en producción (`qa-prod.ps1`).
- **Cierre:** resumen con evidencia, `git status --short` y `git diff --stat`.

## Diseño de UI

Protocolo completo: ~/.claude/PBRAVOT-DISENO.md. El diseño se decide desde el día 1, no lo improvisa el Programador:
`DESIGN.md` (Sesión 0: dirección visual, tokens, mapa de pantallas) + Contrato de UI en cada Fase A con UI.

**SIEMPRE que se diseñe, construya o corrija una UI o una parte de una UI**, quien lo haga (Director,
Programador o agente) lee primero las guías de diseño de {{USUARIO}}: `~/.claude/diseno/INDICE.md` y, con
sus índices, las secciones que aplican. Se citan las reglas aplicadas en el contrato y en el cierre.
Si las guías no están instaladas, se dice explícitamente; nunca se afirma haberlas leído sin leerlas.
Skill de apoyo: `pbravot-diseno-ui`.

## Debugging

Protocolo completo: ~/.claude/PBRAVOT-DEBUGGING.md
Se activa con: "hay un bug", "se rompió", "dejó de funcionar", "sigue pasando".
Registro de bugs resueltos: BUGS.md en la raíz de cada proyecto.

## Puntos de Revisión Obligatorios

Ver ~/.claude/PBRAVOT-PUNTOS-REVISION.md. Se activan por señales, no por calendario:

1. Slice que toca una zona frágil conocida (BUGS.md del proyecto).
2. Señal 2 (medida por git, nunca a mano: `ponytail-estado.ps1`): con 4 slices sin audit (`PROXIMO`) se lanza `/ponytail-audit` ya, en paralelo; con 5 o más (`VENCIDO`) el hook commit-msg bloquea el código de un slice nuevo.
3. Antes de cualquier deploy a producción.

## Sesión 0

Cuando {{USUARIO}} describe un proyecto nuevo, generar exactamente 5 artefactos:
PRD.md, CLAUDE.md del proyecto, CONTEXT-CLAUDE-CHAT.md, DESIGN.md (se omite solo si el
proyecto no tiene UI) y el script PowerShell.
Junto con la propuesta de stack se pregunta UNA vez si quiere QA de UI y se presentan 2–3
direcciones visuales para que elija una (PBRAVOT-DISENO.md sección 2).
Reglas en ~/.claude/PBRAVOT-SESION-0.md.

## Herramientas disponibles

- ponytail: reducción de complejidad — `/ponytail-audit` (repo completo), `/ponytail-review` (un diff); usar antes de refactors y en la Señal 2
- improve: auditoría de codebase — usar /improve antes de deploys grandes
- github: gestión de issues desde Claude Code

## Stack habitual

Next.js 14/15, TypeScript, Drizzle ORM, Neon (PostgreSQL), Vercel, Tailwind CSS
