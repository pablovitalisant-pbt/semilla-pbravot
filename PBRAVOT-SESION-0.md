# pBravoT — Reglas de Sesión 0
> Lo que deben incluir los artefactos que genera la Sesión 0. Se referencia desde ~/.claude/CLAUDE.md.

---

## Flujo

1. {{USUARIO}} describe el proyecto con el template de Sesión 0 (en instrucciones-claude-chat.md).
2. El Director Técnico propone el stack y, en el mismo mensaje, pregunta UNA sola vez:
   "¿Quieres QA de UI? (un agente prueba la app en un navegador como un usuario; detecta más
   problemas visibles pero hace el desarrollo más lento y más caro. El QA de código se hace siempre.)"
   Espera la confirmación de {{USUARIO}}. La respuesta queda en `.pbravot/pbravot.json` y en
   CONTEXT-CLAUDE-CHAT.md; no se vuelve a preguntar (se puede cambiar cuando quiera).
   En el mismo mensaje, si el proyecto tiene UI, presenta 2–3 **direcciones visuales** basadas en
   las guías de `~/.claude/diseno/` (leerlas antes) para que {{USUARIO}} elija una
   (PBRAVOT-DISENO.md sección 2).
3. El Director genera exactamente 5 artefactos: PRD.md, CLAUDE.md del proyecto,
   CONTEXT-CLAUDE-CHAT.md, DESIGN.md (solo se omite si el proyecto no tiene UI) y
   `crear-proyecto-[nombre].ps1`.
4. En Modo PowerShell el Director escribe los archivos en `Documents\[nombre]\` y ejecuta
   él mismo el script. En modo manual, {{USUARIO}} los descarga y ejecuta el script.
5. El Director lanza el primer slice (ver PBRAVOT-MODO-POWERSHELL.md).

---

## 1 — CLAUDE.md del proyecto

Debe incluir: stack, comandos de desarrollo (dev, test, lint, build), estructura de carpetas,
naming conventions, referencia al PRD.md y estas dos secciones al final:

```markdown
## Debugging
Protocolo: ~/.claude/PBRAVOT-DEBUGGING.md
Se activa con: "hay un bug", "se rompió", "dejó de funcionar", "sigue pasando"
Registro de bugs resueltos: BUGS.md en la raíz del proyecto

## Modo PowerShell
Protocolo: ~/.claude/PBRAVOT-MODO-POWERSHELL.md
Prompts y logs del Programador: ..\_dt\ (fuera del repo)
Registro de slices: AUTO-LOG.md en la raíz del proyecto
```

Y una sección **Entorno QA** (la usa el Director en la Fase E, ver ~/.claude/PBRAVOT-QA.md).
Los datos operativos van en `.pbravot/qa-entorno.json` (URL, comando, `envDesde`, `guardas`,
`produccion`, `preparar`, `restaurar`); la sección del CLAUDE.md lo resume para humanos:

```markdown
## Entorno QA
- URL de pruebas: http://localhost:<puerto> (o URL de preview)
- Levantar para QA: <comando exacto>
- Datos de prueba: cuentas sintéticas por rol (usuario / contraseña de prueba) y datos iniciales
  (el identificador de cada cuenta debe pasar la validación/formato del login, ej. RUT con
  `formatRut`; el Director prueba un login con cada cuenta al crear `preparar`)
- Reiniciar datos de prueba: <comando exacto>
- Feature flags: se encienden solo en el entorno de pruebas
- Nunca producción ni datos reales
```

Y, si el proyecto tiene UI, una sección **Diseño de UI**:

```markdown
## Diseño de UI
Protocolo: ~/.claude/PBRAVOT-DISENO.md — DESIGN.md en la raíz (tokens, mapa de pantallas, reglas)
Antes de diseñar o tocar cualquier parte de la UI: leer DESIGN.md y ~/.claude/diseno/INDICE.md
Componentes: CLI de shadcn (`npx shadcn@latest add ...`), registries en components.json
Prohibido: colores, fuentes o radios en duro fuera de <archivo de tokens>
```

---

## 2 — PRD.md

Debe terminar con esta sección:

```markdown
## Zonas de riesgo conocidas

> Esta sección se llena durante el desarrollo, no en Sesión 0.
> Cada bug resuelto en BUGS.md que revele una zona frágil del proyecto
> debe tener una entrada aquí.

| Archivo / módulo | Riesgo | Qué no tocar sin revisar |
|-----------------|--------|--------------------------|
| (vacío al inicio) | | |
```

Y, antes de esa sección, **Flujos críticos y criterios de aceptación**: por cada ítem del MVP,
uno o más ejemplos verificables desde la pantalla, con ID estable. Son la base del plan QA de
cada slice y de la regresión de release:

```markdown
## Flujos críticos y criterios de aceptación

### R1 — <flujo> (riesgo: alto | medio | bajo)
- Rol: <quién>
- Dado: <estado inicial>
- Cuando: <acción del usuario>
- Entonces: <lo que el usuario VE>
```

---

## 3 — CONTEXT-CLAUDE-CHAT.md

Debe incluir: resumen del proyecto, stack, decisiones de arquitectura, "Último slice
completado", el plan de oleadas (PBRAVOT-PARALELO.md), la decisión de QA de UI y el contador de ponytail:

```markdown
## QA de UI
Activado: sí | no   (decidido en Sesión 0; se cambia solo si {{USUARIO}} lo pide)
```

```markdown
## Ponytail (Señal 2)
Último audit: (ninguno). La cuenta de slices la da ponytail-estado.ps1 desde git; no se escribe a mano.
```

```markdown
## Diseño
DESIGN.md: sí | no (proyecto sin UI)
Dirección visual elegida: <cuál y por qué, o "delegada al Director">
```

---

## 3b — DESIGN.md

Contenido y reglas en ~/.claude/PBRAVOT-DISENO.md sección 2 (dirección visual aprobada, tokens,
mapa de pantallas ligado a los R<n> del PRD, fuentes de componentes y reglas anti-slop).
El Director lo redacta después de leer las guías de `~/.claude/diseno/` y cita las reglas en que
se basa cada decisión.

---

## 4 — Script PowerShell `crear-proyecto-[nombre].ps1`

Reglas sin excepción:
- Buscar PRD.md, CLAUDE.md y CONTEXT-CLAUDE-CHAT.md en la misma carpeta del script
  (`Split-Path $MyInvocation.MyCommand.Path`) y abortar con mensaje claro si falta alguno.
- No usar `&&` para encadenar comandos — usar `;` o bloques separados.
- Solo caracteres ASCII en los strings de PowerShell (sin em dash, sin comillas tipográficas,
  sin acentos dentro de here-strings).
- Crear la subcarpeta del proyecto (el repo), copiar los 3 archivos adentro, crear la
  estructura de carpetas, BUGS.md, AUTO-LOG.md y `config\feature-flags.json` con `{}`.
- Copiar también DESIGN.md si está en la carpeta del script; si el proyecto tiene UI y falta,
  abortar con mensaje claro.
- Crear la carpeta hermana `_dt\prompts`, `_dt\logs` y `_dt\qa` (fuera del repo).
- Crear `.pbravot\pbravot.json` con la decisión de QA de UI: `{ "qaUI": true }` o `{ "qaUI": false }`.
- Crear `.pbravot\qa-entorno.json` con la URL y el comando de pruebas del stack elegido, y
  `guardas` si el proyecto tiene base de datos (formato en PBRAVOT-QA.md); se crea siempre, porque
  también protege los tests y el build. Solo con QA de UI activado y si hay login, crear además
  `.pbravot\qa-preparar.mjs` (cuentas sintéticas en la base de pruebas, idempotente).
- git init y primer commit; luego tag inicial y hook de la Señal 2: `git tag -a ponytail/<aaaa-mm-dd>-inicio HEAD -m inicio` y `& "$HOME\.claude\pbravot\ponytail-instalar.ps1" -Repo <repo>`.
- Mensaje final: "Proyecto listo. Siguiente: el Director lanza el primer slice (Modo PowerShell)."

Bloque de BUGS.md y AUTO-LOG.md (ubicar antes del git init):

```powershell
# Crear BUGS.md vacio
$bugsContent = @"
# BUGS

Registro de bugs resueltos. Una entrada por bug, completada en Fase 6 del protocolo pBravoT-DEBUGGING.

## Formato de entrada

## [fecha] - [sintoma en una linea]
- Tipo: [A/B/C/D/E/F/G segun tabla de clasificacion]
- Causa raiz: [descripcion tecnica exacta]
- Fix aplicado: [que se cambio y donde]
- Zona fragil: [que no tocar sin revisar esto primero]
- Commit: [hash]

"@
Set-Content -Path "$projectPath\BUGS.md" -Value $bugsContent -Encoding UTF8
Write-Host "BUGS.md creado"

# Crear AUTO-LOG.md vacio
$autoLog = @"
# AUTO-LOG

Registro de slices del Modo PowerShell. Una entrada por slice (ver PBRAVOT-MODO-POWERSHELL.md).

"@
Set-Content -Path "$projectPath\AUTO-LOG.md" -Value $autoLog -Encoding UTF8
Write-Host "AUTO-LOG.md creado"

# Carpeta de trabajo del Director (fuera del repo)
New-Item -ItemType Directory -Force -Path (Join-Path (Split-Path $projectPath) "_dt\prompts"), (Join-Path (Split-Path $projectPath) "_dt\logs"), (Join-Path (Split-Path $projectPath) "_dt\qa") | Out-Null
```

> CRITICO: no usar acentos ni caracteres especiales en los here-strings de PowerShell.
> El contenido usa "sintoma", "raiz", "tecnica" sin tildes — es intencional.
