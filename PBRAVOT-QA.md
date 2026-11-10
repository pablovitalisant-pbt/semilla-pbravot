# pBravoT — QA (Plan en Fase A + Fase E)

> Se referencia desde ~/.claude/CLAUDE.md. Complementa, no reemplaza, los tests de Fase B:
> Fase B son tests técnicos escritos por el Programador; Fase E es una prueba independiente,
> desde afuera, hecha por un agente que no escribió el código y no puede leerlo.

---

## Principio central

El software se prueba como lo usaría una persona: mirando la pantalla, haciendo clics y
escribiendo. Quien prueba no es quien construyó. Y nadie confía a ciegas en el informe de nadie:
el Director Técnico verifica por su cuenta antes de cerrar un slice.

Enfoque (estándar de la industria, adaptado): **pruebas basadas en riesgo** para elegir qué
probar, **ejemplos Dado / Cuando / Entonces** para definir qué es "funciona", **regresión**
de lo que ya existía y **exploración acotada** para encontrar lo que nadie anticipó. Sin
frameworks adicionales: los ejemplos viven en el PRD y en el encargo de QA.

---

## Roles en QA

| Rol | Qué hace |
|-----|----------|
| Product Owner (Pablo) | Define en Sesión 0 qué debe ver el usuario en cada flujo del MVP. Hace la UAT antes de cada release (gate humano: "cuándo está terminado"). |
| Director Técnico | Escribe y aprueba el plan QA de cada slice, prepara el entorno, lanza la Fase E, verifica el informe y decide el gate. |
| Programador | En Fase A declara qué flujos de usuario existentes toca su cambio (para la regresión). No escribe ni ejecuta la Fase E. |
| Agente de QA | Ejecuta los casos en un navegador aislado, sin acceso al código. Protocolo: ~/.claude/pbravot/qa-agente.md |

El Agente de QA es por defecto **Claude Sonnet 5.5 (effort medium)**, en una sesión nueva: otro
modelo y otro contexto que el Programador.

---

## 1. Sesión 0 — los criterios nacen en el PRD

El PRD incluye la sección **"Flujos críticos y criterios de aceptación"**: por cada ítem del
MVP, uno o más ejemplos verificables desde la pantalla, con ID estable (R1, R2...):

```markdown
### R3 — Registrar una venta (riesgo: alto)
- Rol: vendedor con sesión iniciada
- Dado: un producto con stock 5
- Cuando: registro una venta de 2 unidades
- Entonces: veo "Venta registrada" y el stock del producto muestra 3
```

El CLAUDE.md del proyecto incluye la sección **"Entorno QA"**: URL de pruebas, cómo levantar
la app para QA, cuentas de prueba sintéticas por rol, cómo reiniciar los datos de prueba y
qué feature flags activar. Detalle en PBRAVOT-SESION-0.md.

---

## 2. Fase A — el plan QA va con el contrato

El Director aprueba el contrato del slice junto con su **plan QA**, que él mismo redacta a
partir del PRD (no lo redacta el Programador):

- **Casos de aceptación** del slice: ID del requisito, obligatorio sí/no, rol, Dado / Cuando /
  Entonces con resultado **visible** y sin ambigüedad. Si el "Entonces" es ambiguo y el PRD no
  lo resuelve, es una decisión de producto → gate humano.
- **Regresión:** los flujos críticos existentes que el slice toca, según la revisión de impacto
  lateral del Programador. Siempre incluye el comportamiento con el feature flag **apagado**.
- **Exploración:** área de riesgo y máximo de acciones (típico: 15).
- **Slice sin efecto visible** (API interna, migración, refactor): el contrato lo declara y dice
  qué verificación técnica lo cubre. Igual se corre la regresión de los flujos que dependen de él.

---

## 3. Fase E — QA desde afuera (después de Fase D, antes del commit)

### Preparar
1. Levantar la app en el entorno de pruebas (local o preview), con datos sintéticos
   reiniciados y el flag del slice **encendido** solo en ese entorno.
2. Escribir el encargo en `_dt\qa\<nombre>.md` (plantilla abajo).

### Ejecutar
```powershell
& "$HOME\.claude\pbravot\qa.ps1" -Repo <repo> -Name <nombre> -Detach
```
- Navegador aislado (Playwright MCP, sin perfil guardado), Chrome si está instalado, si no Edge.
- El agente solo tiene el navegador: sin lectura de archivos, sin terminal, sin JavaScript.
- Fin: `_dt\logs\qa-<nombre>.done` con `veredicto=PASA|FALLA|BLOQUEADO`. Informe en
  `qa-<nombre>.md`, capturas en `_dt\qa\<nombre>\evidencia\`.
- `-Visible` muestra el navegador (para depurar el propio QA).

### Decidir (el gate lo decide el Director, no el agente)

| Veredicto | Qué hace el Director |
|-----------|----------------------|
| **PASA** | Reproduce él mismo, en el navegador integrado, al menos el caso de mayor riesgo. Si coincide → commit. |
| **FALLA** | Reproduce cada defecto él mismo. Si se reproduce → corrección vía PBRAVOT-DEBUGGING.md (prompt al Programador con `-Resume`) y nueva Fase E: caso fallido + regresión afectada. Si no se reproduce → falso positivo: se anota y se repite la Fase E. |
| **BLOQUEADO** | Resuelve la precondición (datos, entorno, cuenta de prueba) y repite. Si resolverla requiere algo que solo Pablo puede dar (cuenta de un tercero, servicio de pago) → gate humano. |

- **Hallazgos de exploración:** el Director los clasifica: defecto del slice → se corrige antes
  del commit; defecto preexistente → entrada en BUGS.md como pendiente y en el backlog; no es
  defecto → se descarta con una línea de motivo en AUTO-LOG.md.
- **Dos rondas de FALLA en el mismo slice** → regla de los 2 intentos de PBRAVOT-DEBUGGING.md.
- El resultado de QA va en AUTO-LOG.md (veredicto, casos, hallazgos, desvíos).

### Plantilla del encargo (`_dt\qa\<nombre>.md`)

```markdown
## Entorno
- URL de pruebas: <url>  (solo esta URL y sus rutas)
- Versión: <commit> · Feature flag: <nombre>=<on/off>
- Datos de prueba: <cuentas sintéticas por rol y datos iniciales>

## Casos
### QA-01 (obligatorio) — <título>
- Requisito: R<n> · Riesgo: <alto/medio/bajo>
- Dado: ...
- Cuando: ...
- Entonces: ... (resultado visible)

### QA-R1 (obligatorio) — Regresión: <flujo existente>
...

### QA-F0 (obligatorio) — Flag apagado: el flujo anterior sigue igual
...

## Exploración
- Área de riesgo: ...
- Máximo N acciones.
```

---

## 4. Release — QA completo + UAT

Antes de cada deploy a producción (Señal 3 de PBRAVOT-PUNTOS-REVISION.md):
1. Fase E de **regresión completa**: todos los flujos críticos del PRD, sobre el build que se va
   a desplegar, en el entorno de pruebas o preview.
2. El informe de QA queda como evidencia para la **UAT de Pablo** (gate humano): él decide si
   el producto está listo desde el punto de vista del negocio.

---

## Reglas de seguridad de QA

- Solo entornos de prueba (local o preview). **Nunca producción** ni datos reales. QA en
  producción sería una acción sobre datos reales → gate humano.
- Solo **cuentas de prueba sintéticas**. Sus credenciales van en el encargo (`_dt\`, fuera del
  repo), nunca credenciales reales ni API keys.
- El navegador de QA es aislado: no usa el Chrome ni las sesiones de nadie.

---

## Lecciones del piloto (por qué el protocolo es así)

Validado en piloto controlado con una app con un defecto conocido, un defecto oculto y un caso
sin precondición. El agente distinguió PASA, FALLA y BLOQUEADO, y la exploración encontró el
defecto oculto que no se le mencionó. Además se detectó y corrigió:

1. **El agente juzgaba solo por el árbol de accesibilidad.** Un mensaje presente en la página
   pero invisible (blanco sobre blanco) habría pasado como PASA. Por eso el protocolo obliga a
   **mirar la captura** antes de cada veredicto.
2. **Una captura con nombre de archivo no le llega al modelo** (Playwright solo la guarda). Por
   eso el agente toma primero la captura sin nombre (para mirarla) y después la guarda.
3. **El agente agregó un detalle que no observó.** El veredicto era correcto pero la explicación
   no. Por eso solo puede afirmar lo que comprobó con una herramienta, y por eso el Director
   **reproduce todo FALLA** antes de actuar.

Costo de referencia del piloto: 30–50 s y 0,13–0,24 USD por corrida de 3 casos + exploración.

Primera corrida real (app-arjun-v2, 7 casos + exploración de 20 acciones, rama de pruebas): PASA,
168 s, 0,89 USD; verificado por el Director contra la base de pruebas y en pantalla. El Director
encontró dos cosas que el agente no reportó (advertencia de React en consola que el agente no
abrió; opción de menú visible para un rol sin permiso). Por eso el agente ahora lee los errores
de consola y verifica el estado tras cada intento de exploración, y por eso la verificación del
Director no es opcional.
