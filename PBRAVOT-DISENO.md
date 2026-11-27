# pBravoT — Diseño de UI (desde el día 1)

> Se referencia desde ~/.claude/CLAUDE.md, PBRAVOT-SESION-0.md y PBRAVOT-MODO-POWERSHELL.md.
> Principio: **el Programador nunca decide cómo se ve algo.** Arma piezas que ya fueron decididas
> en `DESIGN.md` (Sesión 0) y en el Contrato de UI de cada slice (Fase A).

---

## 1. Guías de diseño obligatorias

La semilla instala en `~/.claude/diseno/` su guía de diseño (carpeta `diseno/` del repo, siempre y
para todo usuario: `Guia-de-diseno-UI-UX.md`, que une los videos públicos de UXPeak con Material
Design 3, GOV.UK Design System y USWDS, más 68 imágenes reales "Hacer / No hacer" de Material 3 en
`Guia-de-diseno-UI-UX-imagenes/`) más las guías propias que cada usuario agregue
(instalar-semilla.ps1 `-GuiasDiseno`, ver sección 8). Punto de entrada: **`~/.claude/diseno/INDICE.md`**.

**REGLA SIN EXCEPCIÓN:** cada vez que alguien (Director, Programador o un agente) diseñe, proponga,
construya o corrija una UI o una parte de una UI —pantalla, sección, componente, formulario, estado
vacío, texto de interfaz, colores, tipografía, espaciado, animación—, primero lee las guías:

1. `~/.claude/diseno/INDICE.md` (qué guías hay y dónde está cada tema, con números de línea y página).
2. La sección **"Que guia manda en cada tema"** de `INDICE.md`: cada guía es PRINCIPAL para ciertos
   temas, elegidos por lo que cada una cubre mejor (no por orden ni por origen). Para cada tema del
   trabajo se lee PRIMERO su guía principal y después las demás como complemento. Si dos guías se
   contradicen, manda la principal del tema y la contradicción se anota en el contrato.
   Con las guías actuales: la guía de la semilla manda en todo el diseño de UI (fundamentos,
   accesibilidad, componentes, formularios, patrones, psicología, movimiento y checklist); *The
   UI/UX Playbook* (si el usuario lo instaló) es complemento de ejemplos visuales. Dentro de la guía,
   los choques entre fuentes se resuelven con su Anexo C.11.
3. Guías `.md`: leer con su índice (`<slug>.indice.md`) solo las secciones que aplican. Guías en PDF
   (carpeta `<slug>/`): buscar el tema en `texto.md` (marcas `## Pagina N`) y mirar las imágenes
   `paginas/p-NNN.jpg` de esas páginas: los ejemplos "bien / mal" son visuales.
4. Mirar las imágenes de ejemplo de las secciones que aplican (`Guia-de-diseno-UI-UX-imagenes/`).
5. Antes de entregar: pasar el **checklist del Anexo B** de la guía de la semilla y pegar el resultado.

**Evidencia:** todo Contrato de UI y todo cierre de un slice con UI cita las reglas aplicadas
(ej. `[Guía 2.3 Espaciado]`, `[Guía 4.3 Ficha de producto]`, `[Playbook p.24 Whitespace]`).
Un contrato de UI sin citas a las guías se rechaza. Si las guías no están instaladas
(`~/.claude/diseno/INDICE.md` no existe), se dice explícitamente ("guías de diseño no instaladas")
y se sigue solo con `DESIGN.md` y este protocolo; nunca se inventa que se leyeron.

Las cifras de "mejora de conversión" de las guías son afirmaciones de los presentadores, no datos
verificados: sirven para entender la lógica, nunca se citan como hechos (Anexo C de la guía).

---

## 2. Sesión 0 — `DESIGN.md` (quinto artefacto)

Va en la raíz del repo, junto al PRD. Contenido mínimo:

```markdown
# DESIGN.md — <proyecto>

## Dirección visual (aprobada por {{USUARIO}} en Sesión 0)
- Tono: <sobrio | cálido | técnico | ...> y por qué (usuario y negocio del PRD)
- Referencias: <2-3 productos reales que se parecen a lo que queremos> y qué se toma de cada una
- Plataforma principal: <móvil | escritorio | ambas>; ancho de referencia

## Tokens (única fuente de color, tipografía, espaciado, radio y sombra)
- Archivo: <src/app/globals.css | ...> (variables CSS del tema shadcn; generado con tweakcn)
- Color: primario, neutros, éxito/aviso/error; modo oscuro sí/no
- Tipografía: familia(s) (máximo 2) y escala
- Espaciado: escala (ej. 4/8/12/16/24/32/48)
- Radio: uno solo (ej. 0.5rem); sombras: <niveles>

## Mapa de pantallas
| Pantalla | Rol | Requisitos (R<n> del PRD) | Patrón de la guía (Parte 4) | Bloques/componentes base |

## Fuentes de componentes (en orden)
<ver sección 4; las que usa este proyecto y su configuración en components.json>

## Reglas anti-slop del proyecto
<las de la sección 5 + las propias del proyecto>
```

**Dirección visual:** en el mismo mensaje en que propone el stack y pregunta por el QA de UI, el
Director presenta 2–3 direcciones visuales (renderizadas cuando el entorno lo permite: una pantalla
clave con tokens distintos) basadas en las guías, y {{USUARIO}} elige. Es una decisión de producto:
se toma UNA vez en la Sesión 0 y después el Director no vuelve a preguntar por estilo salvo que
aparezca un tipo de pantalla que `DESIGN.md` no cubre y cambie la experiencia del usuario
(gate humano 1). Si {{USUARIO}} delega ("elige tú"), el Director elige y lo registra.

Proyectos sin UI (API, scripts): `DESIGN.md` no se crea y se declara en CONTEXT-CLAUDE-CHAT.md.

---

## 3. Fase A — Contrato de UI

Todo slice que crea o cambia UI incluye en su contrato, además del contrato técnico:

```markdown
## Contrato de UI
- Pantallas/secciones: <lista> (fila del Mapa de pantallas de DESIGN.md)
- Patrón aplicado: <[Guía 4.x ...]>; reglas citadas: <[Guía ...], [Playbook p.N ...]>
- Layout: <estructura, jerarquía: qué es lo primero que ve el usuario>
- Componentes: <@registry/nombre por cada pieza; "a mano" solo si no existe, con justificación>
- Estados: vacío | cargando | error | éxito | sin permiso — qué ve el usuario en cada uno
- Responsive: <qué cambia en móvil (~390 px) y en escritorio (≥1280 px)>
- Textos: los reales (nada de lorem ipsum), en el idioma del producto
- Accesibilidad: contraste suficiente, foco visible, áreas táctiles ≥44 px, labels en inputs
```

- El Director fija en el prompt de Fase A los componentes candidatos y verifica que existen
  (WebFetch a la página del registry o `npx shadcn@latest view @registry/item` en su terminal);
  la Fase A es de solo lectura y el Programador no tiene red ni terminal.
- El Director aprueba el Contrato de UI junto con el contrato técnico y el plan QA.
- Si el slice necesita un tipo de pantalla que no está en `DESIGN.md`, primero se agrega su fila.

---

## 4. Fuentes de componentes (en este orden)

| # | Fuente | Costo | Uso |
|---|--------|-------|-----|
| 1 | shadcn/ui (`npx shadcn@latest add <item>`) | Gratis | Base de todo |
| 2 | ReUI (`@reui/...`), Origin UI, Kibo UI | Gratis (ReUI tiene bloques pagos: no usarlos sin acuerdo) | Apps internas, dashboards, tablas, formularios |
| 3 | Magic UI | Gratis | Solo landings y webs de marketing; nunca dentro de la app operativa |
| 4 | 21st.dev | Freemium (plan gratis: copia limitada por día y créditos de IA limitados) | Inspiración y catálogo; no como canal principal |

- Instalación siempre con la CLI de shadcn (funciona en modo headless): `add`, `view`, `search`
  con registries con namespace (`@registry/nombre`), configurados en `components.json` según la
  documentación vigente de cada registry (verificarla antes: las URLs de registry cambian).
- El MCP de shadcn (`npx shadcn@latest mcp init --client claude`) es opcional, para sesiones
  interactivas; el ciclo no depende de él.
- Todo componente instalado se adapta a los tokens de `DESIGN.md`: nunca se dejan colores o
  fuentes propios del ejemplo.
- Stacks que no son React + Tailwind (ej. WordPress): no se usan estos registries; `DESIGN.md`
  define tokens y patrones, y las guías de la sección 1 aplican igual.

---

## 5. Reglas anti-slop (todas las UIs)

1. **Cero colores en duro** fuera del archivo de tokens: ni hex, ni rgb/hsl, ni clases arbitrarias
   tipo `bg-[#...]`. Lo revisa `verificar.ps1` (línea `diseno=`) en los archivos que cambia el slice.
2. Una familia tipográfica (máximo dos), una escala de espaciado, un solo radio.
3. Prohibido por defecto: degradados morados/azules genéricos, emojis como íconos, glassmorphism,
   sombras grandes en todo, animaciones decorativas en la app operativa, tres tarjetas iguales con
   ícono como sección "por defecto". Solo si `DESIGN.md` lo pide.
4. Íconos de un solo set (lucide por defecto), mismo tamaño y grosor.
5. Jerarquía clara: una acción principal por pantalla; lo secundario se ve secundario.
6. Componentes del registry primero; uno a mano solo si no existe, y se justifica en el contrato.
7. Todo estado (vacío, cargando, error) se diseña: nunca una pantalla en blanco ni un error crudo.

---

## 6. Fases B–D y cierre

- **Fase C:** el Programador relee las secciones de la guía citadas en el contrato antes de
  escribir la UI.
- **Fase D:** el Programador pega el checklist del Anexo B con cada punto marcado
  (cumple / no aplica / no cumple + por qué) y la salida de la búsqueda de colores en duro.
- **Verificación del Director:** `verificar.ps1` debe dar `diseno=OK` (o cada hallazgo justificado
  en el contrato). Además el Director mira él mismo la pantalla en móvil y escritorio antes del
  commit (su navegador o capturas) y la compara con el Contrato de UI y las guías.
- **Fase E (si hay QA de UI):** el plan QA del slice incluye casos visuales observables derivados del
  Contrato de UI (estados vacío/error, responsive, acción principal visible). El Agente de QA no lee
  las guías: el Director traduce las reglas a casos concretos.

---

## 7. Proyectos existentes

Antes del siguiente slice con UI, un **slice de diseño**: el Director extrae los tokens reales del
código actual, redacta `DESIGN.md` (dirección visual confirmada con {{USUARIO}} si cambia lo que el
usuario ve), y el Programador mueve los colores en duro a tokens. Desde ahí rige este protocolo.
`verificar.ps1` solo aplica la revisión de diseño en repos que tienen `DESIGN.md`.

---

## 8. Instalación de las guías (`diseno-preparar.ps1`)

Cada instalación regenera `~/.claude/diseno/` con:

1. **Las guías de la semilla** (carpeta `diseno/` del repo), siempre y para todo usuario: no hay que
   hacer nada. Su rol viene en `<archivo>.rol.txt`.
2. **Las guías propias del usuario**, opcionales: `instalar-semilla.ps1 -GuiasDiseno <archivo.md>,<archivo.pdf>,...`
   (o una carpeta: toma sus `.md` y `.pdf` de primer nivel). Quedan en `~/.claude/pbravot/usuario.json`
   y se reinstalan solas. Un archivo idéntico a uno ya incluido se instala una sola vez.

**Rol de cada guía** (de qué temas es PRINCIPAL), por criterio técnico: qué cubre en profundidad y
con qué evidencia (capítulos dedicados, ejemplos visuales, medidas, checklist). Se declara, en este
orden de precedencia: `-GuiasDiseno "<archivo>::<temas>"` > archivo hermano `<archivo>.rol.txt`
(así lo trae la guía de la semilla) > `diseno/roles-conocidos.json` (reconoce por nombre libros
conocidos, ej. *The UI/UX Playbook*). Los temas que ninguna guía reclama los manda la primera de la
lista (la de la semilla). Al agregar una guía nueva, el Director evalúa qué cubre mejor que las
existentes y declara su rol; nunca la deja "principal" por defecto sin evaluarla.

Procesamiento:

- `.md`: se copia y se genera su índice de títulos con número de línea. Si tiene al lado una carpeta
  `<nombre>-imagenes/`, se copia también (los enlaces relativos siguen funcionando).
- `.pdf`: se copia, se extrae el texto por página (`texto.md`, marcas `## Pagina N`) y cada página
  como imagen (`paginas/p-NNN.jpg`), con `pdftotext` / `pdftoppm` (Poppler o MiKTeX). Sin esas
  herramientas queda solo el PDF y se avisa.
- `INDICE.md`: lista de guías, cómo usarlas y los índices.

**Qué puede ir en `diseno/` del repo:** solo material propio o con licencia que permita
redistribuirlo (la guía cita sus fuentes y licencias en el Anexo A: Material 3 bajo CC BY 4.0,
GOV.UK bajo Open Government Licence v3.0, USWDS en dominio público). Libros o cursos pagos de
terceros (ej. *The UI/UX Playbook* de UXPeak, que se vende) no se suben: quien tenga su copia la agrega con
`-GuiasDiseno`. `deep.ps1` y `codex.ps1` le dan al Programador acceso de lectura a
`~/.claude/diseno/` y le anteponen el recordatorio `diseno-prompt.md` en cada fase.
