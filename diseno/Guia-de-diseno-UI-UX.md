# GUÍA DE DISEÑO UI/UX PARA CLAUDE — Método pBravoT

> Documento de referencia para que el agente que ejecute pBravoT diseñe interfaces (apps móviles, web y sistemas internos) con criterio profesional.
> Une dos fuentes en una sola guía:
> 1. **Los 22 videos públicos del canal UXPeak** (transcripciones cruzadas con fotogramas). Sus reglas llevan el código **[V#]**.
> 2. **Sistemas de diseño profesionales con licencia abierta**, con ejemplos reales probados con usuarios: **Material Design 3** de Google **[M3]** (texto e imágenes "Hacer / No hacer", CC BY 4.0), **GOV.UK Design System** **[GOV]** (formularios, errores y textos; Open Government Licence v3.0) y **U.S. Web Design System** **[USWDS]** (tipografía, espaciado y contraste; dominio público CC0).
>
> Las imágenes de ejemplo están en la carpeta `Guia-de-diseno-UI-UX-imagenes/`, junto a este archivo: ábrelas con Read cuando la regla diga "ver imagen". Las licencias y atribuciones están en el Anexo A.

## Cómo usar este documento (instrucciones para Claude)

1. **Antes de diseñar, lee la Parte 1** (proceso y principios) y la Parte 2 (fundamentos visuales). Son las reglas que se aplican a cualquier pantalla.
2. **Para cada pantalla, busca su patrón en la Parte 4** (lista, filtros, ficha de producto, paywall, reserva, transferencia, onboarding, etc.). Cada patrón trae versión "mala → mejor → mejor aún" y el porqué.
3. **Para cada componente, aplica la Parte 3** (botones, formularios, navegación inferior, tarjetas, badges, iconos, estados vacíos).
4. **Usa la Parte 5 (psicología) para decidir la redacción, el orden y el énfasis** de la pantalla, no solo su aspecto.
5. **Usa la Parte 6 (movimiento) y la Parte 7 (recetas completas)** cuando el encargo incluya animación, web de impacto o una landing completa. La Parte 7 trae medidas exactas de tres diseños construidos paso a paso.
6. **Mira las imágenes de ejemplo** de las secciones que aplican (`Guia-de-diseno-UI-UX-imagenes/...`): son casos reales de Material 3, no ilustraciones decorativas.
7. **Si dos reglas chocan**, aplica la resolución del Anexo C (punto 11).
8. **Antes de entregar, pasa el checklist del Anexo B.**
9. **No inventes números de "mejora de conversión".** Las cifras de pruebas A/B y estudios que aparecen aquí son afirmaciones de los presentadores y no están verificadas; sirven para entender la lógica, no para citarlas como datos.
10. Los valores en píxeles son **puntos de partida probados en los videos**, no estándares universales. Adáptalos al tamaño de pantalla y al sistema de diseño del proyecto.

## Convenciones

- **REGLA**: instrucción directa que Claude debe seguir.
- **POR QUÉ**: la razón (sirve para decidir en casos nuevos).
- **MAL / BIEN**: contraste explícito del video.
- **(Verificado en imagen)**: el valor se ve en los fotogramas. **(Dicho)**: lo dice el presentador y no se ve en pantalla.
- Unidades: px en diseño; para móvil, el ancho de referencia es ~375–393 px (iPhone) y 412 px (Android); para desktop, 1920×1080 (o MacBook 16").

## Principio que atraviesa todos los videos

> "Copiar una pantalla te da esa pantalla. Entender por qué un senior decidió lo que decidió es lo que puedes usar en todas las demás." **[V1]**

Toda decisión visual debe poder justificarse con una de estas dos preguntas: *¿ayuda al usuario a decidir/actuar con menos esfuerzo?* o *¿sirve al objetivo del negocio?* Si no responde a ninguna, se quita.

---

## Índice

- Parte 1 — Proceso, mentalidad y niveles de calidad
- Parte 2 — Fundamentos visuales (jerarquía, grid, espaciado, tipografía, color, sombras, formas, imágenes, iconos)
- Parte 3 — Componentes (navegación inferior, botones/CTA, formularios e inputs, tarjetas, badges, filtros, búsqueda, estados vacíos, pistas visuales)
- Parte 4 — Patrones de pantalla (lista, filtros, ficha de producto, ecommerce desktop, paywall, transporte, reserva, onboarding, personalización, seguimiento de pedido, categorías, banca, registro de datos)
- Parte 5 — Psicología aplicada a UI
- Parte 6 — Web de impacto, tendencias, 3D, movimiento y prototipado
- Parte 7 — Recetas completas con medidas (landing "Pride", web "Crown Burger", app de meditación con IA)
- Parte 8 — Herramientas (Figma, IA con Midjourney)
- Anexo A — Fuentes (V1–V22)
- Anexo B — Checklist de revisión
- Anexo C — Límites y datos no verificados
---

# PARTE 1 — Proceso, mentalidad y niveles de calidad

## 1.1 UX vs UI **[V12]**

- **UX** = la experiencia global y el recorrido: necesidades, flujos, wireframes; que sea intuitiva, eficiente y agradable.
- **UI** = los elementos visuales: tipografía, espaciado, color, iconos.
- Regla: "UX hace la app disfrutable, UI la hace hermosa; necesitas ambos". Nunca entregues solo estética ni solo flujo.

## 1.2 Proceso de Design Thinking (no lineal) **[V12]**

1. **Empatizar:** entrevistas con preguntas abiertas → personas, mapas de recorrido del usuario (user journey), diagramas de afinidad.
2. **Definir:** declarar un problema **específico**.
   - MAL: "la gente necesita vender productos digitales".
   - BIEN: "los creadores independientes necesitan llegar a más audiencia y manejar transacciones de forma segura al vender productos digitales".
   - Después se formula "How might we…" (¿cómo podríamos…?).
3. **Idear:** muchas ideas (pizarra, post-its, Miro). Wireframes en tres fidelidades:
   - *Low-fi*: esqueleto, layout y funcionalidad.
   - *Mid-fi*: botones, campos, placeholders.
   - *High-fi*: casi igual al diseño final; ideal para tests.
4. **Prototipar:** lo que separa el prototipo del wireframe hi-fi es la **interactividad** (botones clicables, transiciones, animaciones). Aquí se cierran colores, fuentes y elementos visuales.
5. **Testear:** observar usuarios reales, detectar partes confusas.
6. **Handoff:** especificaciones de UI para desarrollo (dimensiones, espaciado, responsive, elementos interactivos), luego implementación.

Herramienta base: Figma (web, colaboración en tiempo real); se empieza creando un **Frame** (el lienzo). Caso de práctica del video: marketplace de productos digitales con UI oscura, tarjetas con degradados morado/rosa/naranja, sidebar de categorías, buscador y chips Trending/Popular/New.

## 1.3 Investigar antes de diseñar **[V16]**

- Antes de abrir Figma: investiga a la audiencia (tendencias, competidores, foros, reseñas; mejor aún, entrevistas).
- Escribe **supuestos** explícitos (edad, dispositivo, objetivo del negocio) y diseña contra ellos.
- Ejemplo del tutorial: startup de streaming de música sin anuncios; usuarios de 16–26 años (dance, hip-hop, rock, R&B); mayoría en desktop; objetivo = registros. De ahí salen: tema oscuro, tipografía grande y audaz, rojo para CTAs.
- Usa referencias reales de productos que ya existen (en los videos patrocinados se mencionan bibliotecas de pantallas reales; la idea que importa es: **compara cómo resuelven el mismo problema productos fuertes** antes de decidir). **[V1]**

## 1.4 Los cuatro niveles de calidad: Junior → Mid → Senior → Staff **[V1][V8]**

El mismo diseño, resuelto por cuatro niveles, muestra qué distingue el trabajo profesional. Úsalo como escalera de autoevaluación: **diseña siempre apuntando a Senior o Staff**.

| Nivel | Qué hace | Qué suele fallar |
|---|---|---|
| **Junior** | Hace que "se vea simple" mostrando menos a la vez; todo en un mismo peso visual | Oculta funciones (filtros en dropdowns), sin jerarquía, mezcla lenguajes de forma, no da feedback |
| **Mid** | Limpia lo visible: jerarquía básica, formas consistentes, controles visibles, más aire | Aún elige controles por costumbre (steppers donde conviene mostrar todas las opciones) |
| **Senior** | Ayuda a **decidir**: muestra distribución (histograma), cantidad de resultados, da control sobre el layout, elimina pasos | Puede sobrecargar si añade información sin filtrar |
| **Staff** | Conecta la pantalla con la **situación real del usuario** (su presupuesto, su historial) y con el sistema (la tarjeta se ve bien con cualquier foto) | Trade-off: más contenido = interfaz más ocupada; hay que decidir qué es ayuda y qué es ruido |

Frase clave: "hay una diferencia entre **hacer que la interfaz se vea más simple** y **hacer que la decisión sea más fácil**". **[V1]**

## 1.5 Reducir el costo de interacción **[V8][V10]**

*Interaction cost* = esfuerzo cognitivo + físico + de tiempo que exige una acción.

- Elimina toda acción innecesaria: cada una que quitas mejora la UX.
- Muestra el contenido de valor directamente en lugar de un banner que obliga a tocar ("Discover 100+ recipes" → muestra el top 10 de recetas ya). **[V10]**
- Prefiere **selección** a **escritura** (opciones tocables con icono + "Other" en lugar de un campo de texto libre): menos esfuerzo, sin typos, respuestas consistentes. **[V8]**
- En transferencias: una sección "Recent recipients" con avatares + búsqueda + un único CTA "+ New recipient" en vez de dos botones redundantes. **[V8]**

## 1.6 Piensa para el pulgar y para el mundo real **[V10][V7]**

- La mayoría usa el móvil con una mano. Acciones principales y navegación en la zona fácil (parte inferior). Detalle en 3.9.
- Prueba en un **dispositivo real** (Figma Mirror): lo que se ve bien en el monitor puede sentirse distinto al tocarlo. **[V7]**
- Diseña para **2–3 anchos de dispositivo**. **[V7]**

## 1.7 Diseña sistemas, no pantallas sueltas **[V2][V16][V17]**

- Una imagen o un icono debe funcionar con **cualquier** contenido (oscuro, claro, cargado, simple, foto de estilo de vida o de producto). "Es la diferencia entre diseñar una pantalla y diseñar un producto real." **[V2]**
- Crea **text styles** y **color styles** desde el inicio: cambiar un valor se propaga a todo el diseño (cambiar de 22 a 16 px, o la fuente, una sola vez). **[V16][V17]**
- Nombra capas, usa auto layout en todo, bloquea capas de fondo. **[V16]**

## 1.8 No te quedes en "arreglar errores" **[V2]**

Al final de la corrección de 15 errores el presentador insiste: "el diseño fuerte no es solo arreglar lo roto; es hacer que toda la experiencia se sienta más fácil". Tras limpiar, pregúntate qué mejora de **experiencia** (no de estética) falta: tarjeta deslizable, barra de acción pegada, cantidades predefinidas (ver 4.3).

## 1.9 Probar, optimizar, volver a probar **[V11]**

Caso ilustrativo del propio canal: cambiar la imagen de portada de un producto digital mejoró la conversión al mostrar el producto sobre un fondo que combina y, luego, mostrando **páginas reales del interior**. Lección: la transparencia sobre lo que el usuario recibe convierte. (Las cifras de conversión citadas en el video son afirmaciones del presentador; ver Anexo C.)
---

# PARTE 2 — Fundamentos visuales

## 2.1 Jerarquía visual

**REGLA:** en cada tarjeta o bloque debes poder decir **qué se lee primero, segundo y tercero**. Si no puedes, el usuario tampoco. **[V1]**

**Palancas de jerarquía (en este orden de uso):** tamaño → peso → color/contraste → posición → iconos/pistas visuales. **[V11][V2]**

- **Prioriza antes de diseñar:** lista las características, ordénalas por importancia *para el usuario* y recién entonces asigna color/tamaño/posición/contraste. **[V11]**
- **Error común: enfatizar la etiqueta en vez del valor.**
  - MAL: tarjetas de métricas con "Earnings", "Sales", "Views" grandes y los números pequeños.
  - BIEN: el valor grande ("$4,981.00", "591", "2,121", "+3.2%") y la etiqueta pequeña y secundaria. "Make the key values stand out." **[V11]**
- **Tarjeta de propiedad:** MAL = lista monótona "etiqueta: valor" con el mismo peso. BIEN = precio grande destacado (ej. "£3,273,279"), badge de estado ("For sale", amarillo), el resto en jerarquía descendente. **[V11]**
- **Tarjeta de restaurante** (caso completo en 4.1): el nombre sube, el rating toma estrella y peso, todo lo demás baja. Eso permite **escanear una lista en vez de leerla**. **[V1]**
- **Titular vs párrafo:** "los titulares atraen atención, los párrafos apoyan la comprensión". El título de producto debe destacar "sin gritar" (equilibrio de tamaño y peso); el párrafo debe llevar más interlineado y **ligeramente menos contraste**. **[V2]**
- **Elementos primarios** llevan mayor énfasis de color; los secundarios se atenúan. **[V2]**
- **Divisores:** deben separar, no dominar. Si son oscuros y pesados, la página parece partida en bloques duros; suavízalos (gris muy claro, o ninguno). "Los pequeños detalles son lo que hace que una interfaz se sienta premium." **[V2]**

**Reglas de los sistemas de diseño [M3]**
- Da prominencia a lo más importante (contenido, tarea o acción) con **espacio generoso y la superficie más clara/brillante**; lo secundario se ve secundario.
- **Puntos focales consistentes:** las acciones e información clave aparecen en el **mismo lugar en todas las páginas** (carruseles, categorías y títulos siempre en la misma posición).
  ![Ejemplo: carrusel, categorías y títulos en el mismo lugar en cada página](Guia-de-diseno-UI-UX-imagenes/espacio-09.jpg)
- **Espacio negativo para dar énfasis:** enmarcar con espacio generoso lo que importa (ej. la cabecera de un curso).
  ![Ejemplo: el espacio negativo da forma y énfasis a la cabecera](Guia-de-diseno-UI-UX-imagenes/espacio-10.jpg)
- **No metas todo en tarjetas:** si espaciado, títulos o divisores bastan, la jerarquía queda más simple sin tarjetas.
  ![No hacer: forzar contenido en tarjetas cuando el espaciado y los títulos bastan](Guia-de-diseno-UI-UX-imagenes/tarjeta-02-no.jpg)
  ![Hacer: tarjetas solo cuando agrupan algo con sentido](Guia-de-diseno-UI-UX-imagenes/tarjeta-01-hacer.jpg)
- **No llenes la UI de botones:** las acciones de baja prioridad van a un menú de desborde o como botones de icono.
  ![No hacer: demasiados botones compitiendo](Guia-de-diseno-UI-UX-imagenes/boton-02-no.jpg)

## 2.2 Alineación, grid y márgenes

- Texto, iconos, precios, botones y secciones siguen **una grid clara**. Si algo queda unos píxeles a la izquierda o a la derecha, el usuario no lo nombra pero lo **siente**: la pantalla se percibe menos calmada, menos estructurada y menos confiable. **[V2]**
- Define márgenes consistentes: si el contenido arranca a **24 px** del borde izquierdo, mantén esa estructura en toda la pantalla. **[V2]**
- Móvil: márgenes laterales de 24 px es un valor tipo. Barra de navegación: padding lateral 12 px (ver 3.1). **[V2][V7]**
- **Desktop (caso Pride):** frame 1920×1080; grid de **4 columnas**, tipo *stretch*, **margen 200 px**, **gutter 30 px**; todo se alinea a la grid. **[V16]**
- **Desktop (caso Crown Burger):** frame "MacBook 16 in", altura 992 px para presentar cómodamente. **[V17]**
- Usa *nudge* para evitar tamaños decimales (ver Parte 8). **[V14][V16]**

**Reglas de los sistemas de diseño [GOV][USWDS][M3]**
- **Diseña primero para pantallas pequeñas**, con una sola columna; en escritorio, el contenido principal va en una columna de **dos tercios** (o dos tercios + un tercio). Ancho máximo de página por defecto: **1020 px** (puede crecer si el contenido lo exige). Diseña para tamaños de pantalla, no para dispositivos concretos. **[GOV]**
- **Largo de línea:** idealmente **45 a 90 caracteres**, con **~66** como objetivo para textos largos **[USWDS]**; en formularios y páginas de servicio, **no más de ~75** **[GOV]**.
- Los **elementos iniciales** de una fila (miniaturas, avatares, iconos) van **siempre alineados**. **[M3]**
- Ajusta los márgenes en pantallas anchas para mantener un largo de línea cómodo; si el contenido escala, ajusta también el resto (no estires solo el componente). **[M3]**
  ![Hacer: márgenes ajustados para un largo de línea cómodo](Guia-de-diseno-UI-UX-imagenes/lista-03-hacer.jpg)
  ![No hacer: escalar componentes sin ajustar el largo de línea](Guia-de-diseno-UI-UX-imagenes/lista-04-no.jpg)
- Los campos de texto **no deben ocupar todo el ancho** de una pantalla grande. **[M3]**
  ![No hacer: campos a ancho completo en pantalla grande](Guia-de-diseno-UI-UX-imagenes/campo-06-no.jpg)
- Texto **alineado a la izquierda**; evita el justificado. **[USWDS]**

## 2.3 Espaciado

- **Principio:** "un buen espaciado no es añadir más aire, es crear la relación correcta entre elementos." Espacio de más en el lugar equivocado desconecta el layout; ajusta para que el flujo se escanee y todo se sienta cohesionado. **[V2]**
- Agrupa por proximidad: más cerca = más relacionado.
- Valores usados en los tutoriales (auto layout):
  - Entre elementos de un mismo grupo: **8 px**; entre grupos: **24 px**. **[V16]**
  - Título + párrafo de sección: **12 px** (Crown Burger) a **32 px** (Pride, secciones grandes). **[V17][V16]**
  - Título del bloque + fila de categorías (app móvil): **12 px**; icono + etiqueta: **4 px**. **[V15]**
  - Gap entre links de nav: **48 px** (Pride) / **54 px** (Crown Burger). **[V16][V17]**
- **Ritmo:** rompe la monotonía con variaciones intencionales (tarjeta central con más padding inferior; 2.ª y 4.ª tarjeta desplazadas 80 px hacia abajo). **[V16]**
- Usa auto layout con "space between" para espaciado dinámico y posición absoluta solo para superponer (icono de play sobre imagen, imagen que sobresale del contenedor). **[V16]**

**Reglas de los sistemas de diseño [M3][USWDS]**
- **Escala de espaciado con base 8 px** (con 4 px para ajustes finos): 4, 8, 12, 16, 20, 24, 32, 40, 48, 56, 64, 72, 80, 120. Usa solo valores de la escala, nunca arbitrarios. **[USWDS]**
- **Agrupación implícita:** cercanía y espacio abierto (sin líneas ni sombras). Una leyenda bajo su imagen forma un grupo. **[M3]**
  ![Ejemplo: la leyenda bajo la imagen crea un grupo implícito](Guia-de-diseno-UI-UX-imagenes/espacio-02.jpg)
  ![Ejemplo: el espacio estrecho agrupa las imágenes del carrusel](Guia-de-diseno-UI-UX-imagenes/espacio-04.jpg)
- **Agrupación explícita:** contornos, divisores o sombras encierran lo relacionado y además pueden indicar que es interactivo. **[M3]**
  ![Ejemplo: el contorno define un grupo explícito](Guia-de-diseno-UI-UX-imagenes/espacio-03.jpg)
- **Ritmo:** espaciado horizontal consistente entre tarjetas aunque varíe su altura. **[M3]**
  ![Ejemplo: espaciado consistente entre tarjetas de alturas distintas](Guia-de-diseno-UI-UX-imagenes/espacio-05.jpg)
- **Similitud:** elementos del mismo tipo con el mismo tamaño y estilo (miniaturas idénticas en un carrito aunque las fotos originales tengan otra proporción). **[M3]**
  ![Ejemplo: miniaturas idénticas en el carrito](Guia-de-diseno-UI-UX-imagenes/espacio-06.jpg)
- **Proximidad con la acción:** los botones van **cerca del contenido que afectan**. **[M3]**
  ![Ejemplo: dos botones agrupados junto al contenido que afectan](Guia-de-diseno-UI-UX-imagenes/espacio-07.jpg)
- **Continuidad:** una fila de chips se lee como un único control. **[M3]**
  ![Ejemplo: fila de chips como control unificado](Guia-de-diseno-UI-UX-imagenes/espacio-08.jpg)
- **Densidad:** un layout denso se siente serio y concentrado; uno espacioso, calmo y abierto. En escritorio se puede usar más espacio que en móvil. **[M3]**
  ![Ejemplo: escritorio con espaciado más generoso que móvil](Guia-de-diseno-UI-UX-imagenes/espacio-01.jpg)
- **Texto:** separa párrafos con espacio (sin sangría): entre **1 em y 1,5 em**; entre ítems de lista, **al menos 0,5 em**; el espacio **sobre un título** debe ser **al menos 1,5 veces** el espacio bajo él (el título queda más cerca del texto que introduce). **[USWDS]**
- **Separación entre objetivos táctiles:** al menos **8 dp/px**. **[M3]**

## 2.4 Tipografía

**REGLA GENERAL:** una sola familia suele bastar; la jerarquía se construye con **tamaño, peso, color e interlineado**, no con más fuentes. **[V2]**

- Producto/ecommerce: una familia limpia (Lato en el ejemplo). Demasiados estilos hacen que la pantalla se sienta inconsistente. **[V2]**
- Web con carácter: **dos** familias con roles claros. Ejemplo de lujo: **Oswald en MAYÚSCULAS** para titulares + **Inter** para cuerpo. Ejemplo de música: Inter grande y audaz. **[V17][V16]**
- **Escala con nombres (Crown Burger):** **[V17]**
  - Heading XL: 148 px, semibold (Oswald).
  - Heading LG: 70 px, semibold.
  - Heading medium: 24 px, medium, **letter-spacing +4 %**.
  - Body XL: 28 px, semibold, interlineado 160 % (Inter, caso normal, 0 % de spacing).
  - Body LG: 20 px (regular y medium).
  - Body MD: 18 px (regular, medium, semibold).
  - Body SM: 16 px (regular, semibold).
- **Escala del caso Pride:** H1–H4 + 3 tamaños de párrafo + 3 "UI label" (semibold, medium, regular). **[V16]**
- **Interlineado en porcentaje:** titulares **110–130 %**; párrafos **140–170 %** (≈150 % ideal). Cuanto más grande el texto, menor el interlineado. **[V16]**
- **Letter-spacing:** déjalo en 0 salvo en etiquetas pequeñas en mayúsculas (añade un poco para que "respiren") o titulares en mayúsculas de estilo. Si eres principiante, no lo toques. **[V2][V16][V17]**
- **Etiquetas en mayúsculas** (ej. categoría "FRUITS"): letras demasiado juntas se sienten apretadas; añade letter-spacing. **[V2]**
- **Un estilo por dispositivo:** una escala pensada para desktop grande no sirve en laptop/tablet/móvil; crea estilos distintos. **[V16]**
- **Tipografía como protagonista:** tipografía enorme que a veces reemplaza la imagen (tendencia web); exige escoger bien las palabras. **[V13]**
- **Tamaños mínimos:** etiquetas de bottom nav 10–12 px (menos genera problemas de accesibilidad; más, ruido). **[V7]**
- **Anti-ejemplo:** nombre de restaurante 13 px con el resto a 11.5 px en una sola línea gris del mismo color = cero jerarquía. **[V1]**

**Reglas de los sistemas de diseño [M3][USWDS][GOV]**
- **Tamaño mínimo del cuerpo de texto: 16 px.** Por debajo, solo para leyendas, notas al pie o elementos de UI especializados. **[USWDS]**
- **Interlineado:** títulos ~**1,2×** el tamaño; cuerpo y etiquetas ~**1,5×** **[M3]**. Textos largos, **mínimo 1,5**; títulos y textos de una o dos líneas, **1 a 1,35** **[USWDS]**. Muy apretado rompe el flujo; muy suelto, las líneas no se sienten unidas.
- **Cinco roles tipográficos** con tres tamaños cada uno (grande/mediano/pequeño): *display* (texto corto e importante en pantallas grandes), *headline* (texto corto de alto énfasis), *title* (énfasis medio), *body* (pasajes largos) y *label* (texto de componentes, como botones). Las fuentes expresivas solo en display/headline; **nunca en body**. **[M3]**
- **Mayúsculas de oración** (*sentence case*) en botones, títulos y etiquetas; no "Title Case". **[M3][GOV]**
  ![Hacer: mayúscula solo en la primera palabra](Guia-de-diseno-UI-UX-imagenes/texto-03-hacer.jpg)
  ![No hacer: Title Case](Guia-de-diseno-UI-UX-imagenes/texto-04-no.jpg)
- Las etiquetas de botón **no se parten en dos líneas**. **[M3]**
  ![No hacer: etiqueta de botón en dos líneas](Guia-de-diseno-UI-UX-imagenes/boton-05-no.jpg)
- **Números tabulares** (monoespaciados) en tablas y valores que cambian (relojes, contadores): alinean y evitan saltos de layout. **[M3]**
- **Enlaces subrayados** y en color primario. **[M3]**
- Evita pasajes largos en cursiva, negrita o MAYÚSCULAS. Serif para lectura larga y sans serif para UI son guías, no leyes. **[USWDS]**
- **Espaciado entre letras:** +1 en texto muy pequeño y botones en mayúsculas; negativo en títulos grandes. **[USWDS]**

## 2.5 Color

**REGLA:** el color fija el ánimo, apoya el producto y ayuda a enfocar; no debe competir con él. **[V2]**

- **Evita colores demasiado brillantes/saturados:** hacen la pantalla difícil de leer y debilitan la jerarquía porque demasiados elementos compiten. Para comida fresca y orgánica: paleta suave y natural. **[V2]**
  - Antes/después del video: verde neón de botón → verde oliva suave; texto gris oscuro; fondo blanco; rojo solo para badge de descuento. **[V2]**
- **Un color de acción:** un tono único para CTAs (rojo en Pride y Crown Burger; marrón oscuro con verde en el ecommerce de suplementos; azul en banca; verde en onboarding) y neutros para el resto. **[V16][V17][V5][V8]**
- **Paleta base de un proyecto (patrón repetido):** fondo (el más oscuro/claro), un gris neutro para bordes/contornos, un gris claro para copy y etiquetas, color de acción, uno o dos colores crema/blanco (fondos de botón y titulares), y **colores complementarios** para acentos (verde claro para destacar features, rojo claro decorativo, amarillos pastel, rosa, naranja). **[V17]**
- **Tema oscuro (público joven, música, lujo):** fondo casi negro o azul muy oscuro; titulares blancos o crema; párrafos en gris; CTA rojo; acentos rosa/azul/violeta o naranja vivo para estrellas. Es cómodo de noche y suele conectar con 16–26 años. Para lujo: negro puro + cremas + un rojo intenso. **[V16][V17]**
- **Tema claro de producto (ecommerce de salud):** fondo crema/beige cálido, verde bosque para el producto, botón primario marrón oscuro, verde para tags ("MOST POPULAR") y checks. **[V5]**
- **No uses un color distinto para cada pestaña de navegación** (caos visual). Navegación neutral (blanco, gris, oscuro) y colores vivos reservados para acciones clave. **[V7]**
- **Contraste:** WCAG recomienda **mínimo 3:1** para componentes de UI y elementos gráficos (iconos, bordes de controles); verifica con un contrast checker. Comprueba legibilidad en tema oscuro (p. ej. un párrafo gris sobre negro). **[V7][V16]**
- **Iconos sobre imagen:** nunca dependas de que la imagen sea oscura; añade un contenedor de fondo sutil, contraste suficiente y un borde fino (outline). **[V2]**
- **Legibilidad de texto sobre imagen:** añade un segundo *fill* con degradado oscuro encima de la imagen (Figma permite múltiples fills) en lugar de apilar capas. **[V14]**
- **Imágenes con fondo cambiante:** iguala el color del fondo del frame a la imagen con el cuentagotas para una transición sin cortes. **[V15]**
- **Fondos con color por categoría:** tarjetas de color suave sólido (amarillo fruta, verde crucíferas, rosa melones) con imagen aislada del mismo estilo. **[V6]**
- **Opacidad para decoración:** elementos de fondo (fruta decorativa) al ~20 % para no tapar el texto; en fondos claros, texto con contraste. **[V20]**

**Reglas de los sistemas de diseño [M3][USWDS][GOV]**
- **Contraste mínimo (WCAG AA):** **4,5:1** para texto normal; **3:1** para texto grande (desde 18 pt regular o 14 pt negrita) y para elementos gráficos y contenedores de controles. **[M3]**
- Componentes **agrupados** (ej. varios botones juntos): cada uno con **≥ 3:1** contra el fondo. Un componente aislado y prominente (como un FAB) no lo necesita. **[M3]**
- **Nunca uses el color como única señal** (agrega texto, icono o forma). Empieza a diseñar en blanco y negro. **[USWDS]**
- **"Número mágico" para elegir pares de color sin calculadora:** en una escala de grados de 0 (blanco) a 100 (negro), una diferencia de **50+** grados garantiza AA para texto normal; **40+**, AA para texto grande; **70+**, AAA. **[USWDS]**
- **Empareja los roles de color como fueron diseñados** (ej. *primary* con *on primary*): así el texto sigue legible al cambiar el contraste. **[M3]**
  ![Hacer: pares de roles correctos, legibles en todos los niveles de contraste](Guia-de-diseno-UI-UX-imagenes/color-01-hacer.jpg)
  ![No hacer: pares incorrectos que se vuelven ilegibles](Guia-de-diseno-UI-UX-imagenes/color-02-no.jpg)
- **Divisores con el color de contorno suave** (*outline variant*), no con el contorno fuerte; y no uses el contorno suave para marcar los límites de un objetivo interactivo (ahí se necesita 3:1). **[M3]**
  ![No hacer: divisores con el color de contorno fuerte](Guia-de-diseno-UI-UX-imagenes/color-03-no.jpg)
  ![No hacer: contorno suave para definir los límites de un objetivo](Guia-de-diseno-UI-UX-imagenes/color-04-no.jpg)
- **Colores de acento fijos** (que no cambian con tema claro/oscuro) solo donde no se necesite contraste; para acentos con contraste usa los roles primario/secundario/terciario. **[M3]**
  ![No hacer: acentos fijos donde importa el contraste](Guia-de-diseno-UI-UX-imagenes/color-05-no.jpg)
  ![Hacer: roles primario/secundario/terciario como acento](Guia-de-diseno-UI-UX-imagenes/color-06-hacer.jpg)
- Botón blanco sobre fondo oscuro: **≥ 4,5:1** entre botón y fondo. **[GOV]**

## 2.6 Sombras, vidrio y efectos de luz

**REGLA:** las sombras duras se ven poco profesionales; usa sombras **suaves y difusas**. **[V11]**

- **Valores del video:** tarjeta de producto amarilla con sombra "X 0, Y 12, Blur 48, color **#E9E9E9**" (BIEN) frente a "#9F9F9F" (MAL, demasiado oscura). **[V11]**
- **Sombra tintada:** sobre un fondo de color, una sombra gris desentona. Tiñe la sombra con el color del fondo. Ejemplo: fondo lila → "Y 19, Blur 48, color **#CFC9DD**" (BIEN) vs gris **#C7C7C7** (MAL). Evita gris/negro puros sobre fondos de color. **[V11]**
- **Sombra bajo la navegación inferior:** suave (BIEN) vs fuerte (MAL); ver 3.1. **[V7]**
- **Sombras en objetos 3D:** una *drop shadow* suave por capa para dar peso; ajusta "a ojo hasta que se sienta con peso" y añade una elipse base (620×62 px, 13 % de opacidad) bajo el objeto como ancla. **[V17]**
- **Efecto vidrio (glass card):** relleno transparente + borde transparente + *background blur*. Valores del caso Pride: tarjeta con padding 70 px (vertical) / 60 px (horizontal), radio 24 px, **background blur 33**; para tarjetas con lista de canciones: padding 40 (laterales) / 60 (verticales), radio 24 px, blur **48**; añadir degradado dentro del blur. **[V16]**
- **Reflejo/sombra de color bajo tarjetas:** una copia desenfocada de la imagen (layer blur **49**) bajo cada card. Tomar el color de la sombra de la propia foto en avatares (drop shadow con el color de la imagen). **[V16]**
- **Fondos de luz (neon mists):** brillos y neblinas de color suaves detrás de CTAs o fondos, que guían la vista. Rectángulo con degradado angular (rosa + azul) y *layer blur* ≈ **190**. **[V13][V16]**
- **Brillo ("shine") sobre un objeto:** un reflejo sutil que se mueve ligeramente en la animación; reposiciónalo encima del objeto al final. **[V17]**

**Reglas de los sistemas de diseño [M3]**
- Los elementos **flotantes** deben tener **contraste suficiente con la superficie de abajo**: la relación entre superficies tiene que ser evidente.
  ![Hacer: elemento flotante con contraste suficiente](Guia-de-diseno-UI-UX-imagenes/elevacion-01-hacer.jpg)
  ![No hacer: superficies sin contraste](Guia-de-diseno-UI-UX-imagenes/elevacion-02-no.jpg)
- Al **arrastrar** una tarjeta, **sube su elevación** y pasa delante de todo (salvo barras de app y navegación); no empuja a los demás elementos.

## 2.7 Formas, radios y lenguaje de forma

**REGLA:** un solo lenguaje de forma por pantalla. Esquinas de 4 px junto a categorías circulares = dos lenguajes mezclados (error del junior). Las esquinas más redondeadas y **la misma regla de redondeo en toda la pantalla** es lo que hace que se vea pulido. **[V1]**

Radios que aparecen en los tutoriales (úsalos como escala):
- **16 px:** botones y logo-contenedor. **[V16][V17]**
- **24 px:** tarjetas y navegación flotante. **[V16]**
- **32 px:** banners grandes (newsletter). **[V16]**
- **50–55 px (píldora):** botones redondeados y *pills* de etiqueta. **[V17]**
- **8 px:** chips pequeños de categoría (app móvil). **[V15]**
- **Círculos** para avatares y botones de flecha. **[V16]**

## 2.8 Imágenes y fotografía

- **Muestra lo que se compra, no el logo.** En una lista de restaurantes, el logo dice quién vende; la foto dice qué comes, "y a eso vienes". **[V1]**
- **Tamaño:** una imagen en una lista puede *identificar* o *crear apetito*. Para crear apetito necesita espacio real: fotos de 56 px no despiertan antojo; fotos grandes que dominan la tarjeta sí (cuadrada → rectangular 3× más ancha → ancho completo). **[V1]**
- **Mito del pliegue:** querer que quepan seis restaurantes sobre el pliegue es el primer error del junior. "Todo el mundo hace scroll ahora; importa que lo primero que se ve valga la pena para seguir." **[V1]**
- **Consistencia del catálogo:** una foto buena aislada no basta; vivirá en una grilla junto a otros productos. Si cada uno tiene fondo, luz, utilería y color distintos, el catálogo se ve desordenado. Elige imágenes naturales sobre **fondo limpio** dentro de **un sistema visual común**. **[V2]**
  - Ejemplo de las 6 opciones de fresas: A (llena el cuadro, sin foco), B (foco en las manos = lifestyle), C (una sola fresa cuando se vende por peso = desajuste), D (fondo rosa artificial), E (buena pero con estilo propio que desordena la grilla), **F (gana)**. **[V2]**
- **Coherencia entre imagen y oferta:** si el producto se vende por peso, la imagen no debe sugerir una unidad. **[V2]**
- **Ver para creer ("imagination gap"):** el usuario no puede tocar el producto; muestra tarro + vaso preparado + ingrediente (no un tarro aislado sobre fondo vacío). El cerebro procesa imágenes más rápido que texto. **[V5]**
- **Categorías:** evita tarjetas con fotos de stock mezcladas (una brillante, otra oscura, otra de revista) con overlay oscuro "para arreglar el contraste": no funciona. Usa **tarjetas de color suave con imagen aislada del mismo estilo**. **[V6]**
- **Estilo de iconos de categoría propio** (set personalizado) en lugar de fotos: da personalidad y evita que 6 fotos de comida compitan con las 6 de abajo. **[V1]**
- **Imágenes de hero:** quita el fondo, **voltea** la imagen para que el titular quede como foco, y disuelve el borde con un rectángulo difuminado. **[V16]**
- **Que la tarjeta no dependa de la foto del vendedor:** pasa el nombre y los números *fuera* de la foto (patrón tipo Uber Eats: foto arriba, detalles debajo) para que la tarjeta luzca igual con cualquier foto. **[V1]**
- **Objetos que se animarán:** usa imágenes en **capas separadas** (pan, carne, lechuga, tomate…); si no vienen separadas, sepáralas en Photoshop. **[V17]**
- **Bibliotecas:** Envato, Freepik, Unsplash, Pexels (respetar licencia); quitar fondos con Photoshop, Erase.bg, remove.bg. **[V16][V17]**
- **Modelos 3D (.glb):** Sketchfab (filtrar descargables/animados/gratis). **[V18]**
- **IA (Midjourney):** ver Parte 8.

## 2.9 Iconos

- **Un solo estilo** (todos outline o todos filled) y **misma complejidad**: un icono simple y otro detallado rompen la armonía. Excepción: el estado seleccionado puede pasar de outline a filled. **[V7]**
- **Familiares y simples:** lupa antes que binoculares; los diseños complejos confunden. **[V7]**
- **Iconos de features:** pocos colores, mismo peso visual, mismo estilo (no mezclar pesados/livianos, rellenos/de línea), espaciado ajustado, de modo que la sección comunique beneficios sin dominar la pantalla. "Puedes usar distintos colores, pero deben usarse con intención." **[V2]**
- **Sobre imagen:** contenedor de fondo sutil + contraste + outline fino. **[V2]**
- **Tamaño:** 24 px en navegación; set Phosphor (estilo *filled*, 24 px) en el caso Crown Burger; Google Icons / Heroicons para búsqueda. **[V7][V17][V15]**
- **Icono con función de pista visual:** el avatar con inicial de color, la foto de la persona o el logo de la empresa para identificar remitente (ver 3.10). **[V10]**

**Reglas de los sistemas de diseño [M3]**
- En botones con texto, el icono va **a la izquierda de la etiqueta** (en idiomas de izquierda a derecha); **un solo icono** por botón; icono y texto alineados, no apilados.
  ![No hacer: icono y texto apilados en el centro del botón](Guia-de-diseno-UI-UX-imagenes/boton-06-no.jpg)
  ![No hacer: dos iconos en el mismo botón](Guia-de-diseno-UI-UX-imagenes/boton-07-no.jpg)
- Texto o iconos **sobre imágenes**: asegura contraste accesible; si hace falta, usa una **forma de fondo** detrás.
  ![Cuidado: texto sobre imagen debe cumplir contraste](Guia-de-diseno-UI-UX-imagenes/tarjeta-03-cuidado.jpg)
  ![Cuidado: forma de fondo para asegurar contraste](Guia-de-diseno-UI-UX-imagenes/tarjeta-04-cuidado.jpg)

## 2.10 Etiquetas (labels) y badges

- **Badge corto y escaneable:** "20% off" y nada más (sin icono ni la palabra "discount"). **[V2]**
- Badge de **una palabra** cuando sea posible: "Cheaper" (sin "than what"). **[V4]**
- Badge de autoridad antes del título ("Best seller", "New arrival", "Top rated"): *halo effect* que prepara al usuario a ver el producto de forma favorable. **[V5]**
- Badges de estado en listados ("For sale" en amarillo, "Superhost", "Guest favourite", "Top 1% in Marbella"). **[V11][V4]**
- Etiquetas pequeñas en mayúsculas: añade letter-spacing. **[V2]**
- Etiquetas redundantes: quita "Price:" delante de un precio con símbolo de moneda. Si decides etiquetar el precio por accesibilidad, etiqueta también el selector de cantidad para mantener consistencia. Mejor: quitar la etiqueta. **[V2]**
- **Un chip informativo en el momento de decisión:** "Popular time" junto a la hora preseleccionada; "MOST POPULAR" sobre la opción de suscripción. **[V3][V5]**

## 2.11 Accesibilidad mínima (no negociable) **[M3][GOV][USWDS]**

- **Objetivos táctiles de al menos 48 × 48 dp/px** (≈ 9 mm físicos), aunque el icono visible mida 24 px: el resto es relleno tocable. iOS recomienda 44 × 44; con puntero (mouse), mínimo 44 × 44. **[M3]**
- **Separación entre objetivos:** al menos 8 dp/px. **[M3]**
- **Contraste:** 4,5:1 texto normal; 3:1 texto grande, iconos y bordes de controles (2.5).
- **El color nunca es la única señal** (2.5). **[USWDS]**
- **Etiquetas accesibles:** describen la tarea ("búsqueda por voz"), **sin** el tipo de control ("botón", "menú"): el lector de pantalla ya lo anuncia y quedaría "Entendido botón botón". **[M3]**
- **El placeholder no es una etiqueta:** desaparece al escribir, no todos los lectores de pantalla lo leen y su gris por defecto suele no cumplir contraste. **[GOV]**
- **Sin arrastre obligatorio:** si usas un slider o cualquier gesto de arrastre, ofrece otra forma de elegir (WCAG 2.5.1). **[GOV]**
- **No desactives copiar y pegar** en campos. **[GOV]**

---

# PARTE 3 — Componentes

## 3.1 Barra de navegación inferior (Bottom Navigation) — especificación completa **[V7]**

**Qué es:** en iOS se llama *tab bar*; en Android, *bottom navigation*. Es la **estructura de primer nivel** de la app: dice al usuario qué es importante y le deja moverse entre las secciones núcleo. Es "terreno prime": una de las zonas más tocadas de toda la app, así que cada icono, etiqueta y microinteracción debe ser estratégico.

### Qué poner (y qué no)

- **Buenos candidatos:** Home/feed/dashboard · Search/Discover (si se busca o explora a menudo) · Add/Create (si se publica o agrega a menudo) · Messages/Notifications (si lo social importa) · Profile/Settings/History/Saved.
- **Malos candidatos:** Help/FAQ (va en perfil o menú lateral) · Log out (nadie sale a menudo) · páginas legales (privacidad, términos) · botones atrás/adelante · logos.
- **Por qué (Ley de Jakob):** los usuarios pasan la mayor parte del tiempo en *otras* apps y quieren que la tuya funcione igual. Meter en la barra inferior elementos que típicamente van arriba rompe patrones familiares.
- **CTA central:** un botón de acción en el centro de la barra ("crear pedido", "publicar", "+") es buena práctica: destaca, invita a actuar y es fácil de alcanzar, sobre todo en pantallas grandes. (Ejemplo visual: botón "+" circular magenta al centro.)

### Conoce a tu usuario

- Público joven y tech: puede ir **solo con iconos** **[V7]**. *Resolución pBravoT: por defecto, siempre con etiquetas, como exige Material 3; solo iconos si `DESIGN.md` lo justifica para ese público (Anexo C.11).*
- Público mayor o menos familiarizado: **etiquetas bajo los iconos**.
- Pregúntate: ¿qué tan cómodo está con la tecnología?, ¿edad?, ¿qué problema resuelve la app?, ¿qué dispositivos usa?

### Medidas (guías, no reglas rígidas; ancho de referencia iPhone 14/15 Pro = 393 px; Android 412 px) *(Verificado en imagen)*

| Elemento | Valor |
|---|---|
| Icono | **24 px** |
| Etiqueta | **10–12 px** |
| Home indicator (iOS) | ≈ **34 px** de alto reservado |
| Ítem (cota en el video) | ≈ 74 px de ancho × ≈ 58 px de alto |
| Padding lateral | **12 px** |
| Ancho de la barra | el ancho del dispositivo |
| Objetivo táctil | **mínimo 48×48 px** (Material 3; iOS 44×44); 24×24 provoca toques errados |
| Número de pestañas | **3 a 5** (máximo 6) |
| Diseñar para | **2–3 anchos** de dispositivo |

En pantallas pequeñas, una barra más compacta; una barra voluminosa roba espacio y se siente apretada. Busca equilibrio entre visibilidad y accesibilidad sin opacar el contenido.

### Home indicator y zona segura

- **No** modifiques ni ocultes el home indicator y **no** superpongas la barra sobre él.
- Respeta la *safe area*: la barra va **por encima** con espacio suficiente. Si no, el usuario activa el indicador sin querer al tocar los iconos, usarla a una mano se vuelve difícil y el diseño "se ve roto o sin terminar".
- Prueba en un teléfono real (Figma Mirror).

### Cantidad de pestañas

3–5 (máx. 6). Más pestañas = más pequeñas y más difíciles de tocar, y "parálisis por elección". Con menos, cada una respira y hay menos toques erróneos.

### Estado activo vs inactivo

- **Al menos DOS cambios visuales** en el activo: p. ej. icono outline → *filled* + cambio de color, y/o texto más oscuro y más grueso. Cambiar solo el texto no basta.
- Es válido mantener el icono en outline si cambia el color (y la etiqueta se pone más gruesa).
- **Inactivos:** no bajes demasiado el contraste. En lugar de un color muy distinto, reduce ligeramente la **opacidad** (ejemplo del tutorial móvil: activo 100 %, inactivos 60 %; en un fotograma del video de navegación se ve el control de opacidad ajustado a 50 %). Cumple **≥ 3:1** (WCAG para componentes de UI) y verifica con un contrast checker.

### Iconos y etiquetas de la barra

- Un solo estilo (outline o filled) y misma complejidad; excepción: el seleccionado pasa a *filled*.
- Iconos simples y familiares (lupa > binoculares).
- Etiquetas **cortas, de una sola línea** (nunca dos líneas: ensanchan la barra y desequilibran el layout).
- **Sin cajas** alrededor de cada pestaña (ruido visual).

### Color

- **No** un color distinto por pestaña (caos; en el video lo muestran con verde/rosa/morado/naranja/azul como ejemplo de lo que NO hacer).
- Navegación **neutral** (blanco, gris, oscuro); colores vivos reservados para acciones clave en la pantalla.
- Paleta coherente entre barra superior e inferior.
- Se permite un color de marca si no abruma el contenido y complementa los colores primarios.

### Badges de notificación

- Círculo pequeño o con número, **esquina superior derecha del icono**.
- Con **contorno** para que destaque, número legible (sin fuentes diminutas ni estilizadas), color que contraste con barra e iconos.
- **Solo para notificaciones esenciales** (evita la fatiga de notificaciones). Ejemplos del video: "Shop 2", "Chats 4".

### Separar la barra del contenido — "el gran error de los pros"

No separar la barra de navegación del contenido principal. Tres formas:
1. **Borde** sutil de 1 px (o contorno suave).
2. **Color de fondo distinto** (gris claro bajo una pantalla blanca).
3. **Sombra suave** encima de la barra (sombra fuerte = MAL, suave = BIEN).

### Layouts creativos

Permitidos (formas, posiciones, interacciones distintas) **pero nunca sacrificando la usabilidad**. Ejemplos del video: A limpia, B con una línea sobre la pestaña activa, C minimalista con interacción suave, D personalizada.

### Microinteracciones

1. **Feedback al tocar:** cambio de color, *scale up* o *ripple*.
2. **Al cambiar de pestaña:** subrayado deslizante o icono que se anima a su lugar (no saltar).
3. **Transiciones entre pantallas:** fade suave o deslizamiento, para que la navegación se sienta conectada.

"Sin esto, es como presionar un interruptor sin clic."

### Variante animada con "agujero" (tutorial de prototipado) **[V22]**

- Ancho 375; barra rectángulo **375×76** gris oscuro (tema oscuro).
- Círculo activo verde (≈ #6EE04A) de **80×80** estirado a **110** de ancho (elipse), con un recorte cóncavo ("hole") en la barra y esquinas redondeadas.
- Icono activo oscuro sobre el círculo verde; inactivos grises.
- Áreas táctiles de 78×40 (el propio presentador avisa que **deberían ser ≥ 44 de alto**).
- Cada pestaña = variante de un componente (*combine as variants*); prototipo con Smart Animate, easing suave, **1000 ms** entre variantes.

### Versión móvil de la app de meditación **[V15]**

4 iconos; activo a opacidad 100 %, inactivos a **60 %**.

---

### Reglas de Material 3 para la barra de navegación **[M3]**

- **3 a 5 destinos.** Con menos de 3, usa pestañas (*tabs*); con más de 5, otro patrón.
  ![No hacer: más de cinco destinos](Guia-de-diseno-UI-UX-imagenes/navbar-01-no.jpg)
  ![No hacer: barra de navegación con menos de tres destinos](Guia-de-diseno-UI-UX-imagenes/navbar-03-no.jpg)
- **No quites las etiquetas** de los destinos; deben ser breves y no partirse, truncarse ni achicarse para caber.
  ![No hacer: destinos sin etiqueta](Guia-de-diseno-UI-UX-imagenes/navbar-02-no.jpg)
  ![No hacer: etiquetas partidas o truncadas](Guia-de-diseno-UI-UX-imagenes/navbar-07-no.jpg)
- **Icono relleno (*filled*) en el destino activo**; si no existe la versión rellena, sube el grosor del icono.
  ![Hacer: icono relleno en el destino activo](Guia-de-diseno-UI-UX-imagenes/navbar-04-hacer.jpg)
- **Indicador de activo solo en un destino** a la vez.
  ![No hacer: indicador de activo en más de un destino](Guia-de-diseno-UI-UX-imagenes/navbar-06-no.jpg)
- **Nada de varios colores o colores de bajo contraste** en la barra: cuesta distinguir el destino activo.
  ![No hacer: barra multicolor y de bajo contraste](Guia-de-diseno-UI-UX-imagenes/navbar-05-no.jpg)
- Los destinos tienen **posición fija**: no se desplazan ni cambian de lugar.
- El **botón flotante (FAB) va alineado a la derecha, sobre la barra**, nunca tapándola.
  ![Hacer: FAB a la derecha sobre la barra](Guia-de-diseno-UI-UX-imagenes/navbar-08-hacer.jpg)
  ![No hacer: FAB que tapa la barra](Guia-de-diseno-UI-UX-imagenes/navbar-09-no.jpg)
- **En escritorio no se usa barra inferior**: usa riel de navegación (*navigation rail*) lateral o pestañas.
  ![No hacer: barra inferior en un layout de escritorio](Guia-de-diseno-UI-UX-imagenes/navbar-10-no.jpg)

## 3.2 Botones y CTA

- **Un CTA primario por pantalla** con el color de acción; todo lo demás, secundario. **[V16][V17][V4]**
- **Que el texto diga qué ocurre:**
  - "Show 41 homes" en vez de "Show homes": el contador dinámico evita descubrir al tocar que son 4 o 0 resultados. **[V1]**
  - "Search 12 Available Tables" (muestra resultados) en vez de "Search". **[V3]**
  - "Add to cart · $18.60" (el total dentro del botón: el usuario sabe qué pagará antes de hacer clic; elimina incertidumbre). **[V2]**
  - "Reserve · €445 total". **[V4]**
  - "Choose GoX" (nombre del viaje). **[V4]**
  - "Start my free trial" (liviano) en lugar de "Subscribe" (compromiso); "My" (propiedad) en lugar de "Your". **[V4]**
  - "Add to cart – Start my journey" (paso positivo, menos transaccional). **[V5]**
  - "Continue" en lugar de "Sign up" cuando el usuario aún está construyendo algo suyo. **[V3]**
  - "Protect My Files Now" (acción) con descarte "I'll risk it". **[V3]**
- **No grites:** un botón de compra en MAYÚSCULAS y enorme "se siente agresivo"; refínalo (tamaño moderado, caso normal). Ponlo **junto al selector de cantidad**, con la unidad (kg) dentro del selector. **[V2]**
- **Medidas de botón (tutoriales):**
  - Desktop hero (Pride): relleno rojo, **padding 60 × 22**, radio **16 px**. **[V16]**
  - Compacto (Crown Burger): **padding 24 × 12**, radio **50 px** (píldora); primario = relleno rojo con texto crema; secundario = relleno crema con icono (24 px entre icono y texto). **[V17]**
  - Botón circular de enviar junto a un campo de email (icono *send*, mismo estilo que el *play*): gap 24 px. **[V16]**
  - Botones de flecha de carrusel: **55 px**, circulares, trazo **2,2 px**, gap 24 px; solo una flecha "activa". **[V16]**
- **Barra de acción pegada (sticky) inferior** para el CTA de compra: el usuario no siempre decide arriba; cuando lo decide puede actuar al instante. **[V2]**
- **Posición:** la acción principal en la zona de pulgar (3.9). **[V10]**

### Reglas de los sistemas de diseño para botones **[M3][GOV]**

- **Botones para acciones concretas**; el ancho del botón se ajusta a su etiqueta y **nunca es más angosto que el texto**. **[M3]**
  ![Hacer: botones para acciones concretas](Guia-de-diseno-UI-UX-imagenes/boton-01-hacer.jpg)
  ![No hacer: botón más angosto que su etiqueta](Guia-de-diseno-UI-UX-imagenes/boton-03-no.jpg)
- **Mayúscula solo en la primera palabra** de la etiqueta. **[M3][GOV]**
  ![Hacer: etiqueta en mayúscula de oración](Guia-de-diseno-UI-UX-imagenes/boton-04-hacer.jpg)
- **No estires un botón** hasta volverlo una barra larga y plana con poco contenido; icono y texto siempre agrupados y centrados. **[M3]**
  ![No hacer: botón estirado, largo y plano](Guia-de-diseno-UI-UX-imagenes/boton-09-no.jpg)
- Botón con contorno sobre una imagen: cuidado con la legibilidad; dale relleno de contraste o usa un botón relleno. **[M3]**
  ![Cuidado: botón con contorno sobre imagen](Guia-de-diseno-UI-UX-imagenes/boton-08-cuidado.jpg)
- **La etiqueta describe la acción:** "Comenzar", "Iniciar sesión", "Continuar", "Pagar". "Continuar" si no se guarda nada; "Guardar y continuar" si se guarda; "Agregar otro/a" para sumar ítems; "Confirmar y enviar" en la revisión final. Agrega palabras si dan claridad ("Agregar otra dirección"). **[GOV]**
- **Un solo botón principal por página**; antes de sumar botones secundarios, simplifica o divide la página. **[GOV]**
- **En formularios, el botón principal va alineado a la izquierda**, con el borde del formulario (así no se pierde). **[GOV]**
- **Botón de advertencia (rojo) solo para acciones graves e irreversibles** (ej. eliminar una cuenta), y siempre con un **paso de confirmación**: la primera acción usa otro estilo y el rojo queda para la confirmación final. El texto debe explicar qué pasará: el rojo solo no basta. **[GOV]**
- **Evita botones deshabilitados:** tienen poco contraste y confunden; úsalos solo si la investigación con usuarios lo justifica. **[GOV]** (Excepción en diálogos: ver 3.14.)
- **Doble envío:** protege en el servidor siempre; en la interfaz, muestra un indicador de carga en conexiones lentas. **[GOV]**
- Agrupa botones y enlaces relacionados (ej. "Continuar" + enlace "Cancelar"). **[GOV]**

## 3.3 Formularios e inputs

**Elige el método de entrada según el momento, no solo según el dato.** **[V6]**

| Situación | Control | Por qué |
|---|---|---|
| Dato de configuración que se pide **una vez** (peso, altura, edad) | **Scroll wheel o slider** (con regla horizontal y toggle de unidad) | Rango conocido, esfuerzo bajo, casual (ej. "What is your height? 170 cm") |
| Dato **frecuente** o **preciso** (registrar comida: 350 g) | **Campo de texto / stepper / input numérico** con teclado numérico | Rápido, preciso, repetitivo |
| Rango de precio al explorar | **Slider + inputs manuales** (+ histograma) | Exploración rápida y precisión cuando ya sabes tu número |
| Número pequeño y fijo de opciones (habitaciones, baños) | **Chips visibles** (Studio/1+/2+/3+/4+) | Ver todas las opciones, un toque |
| Ajustar un número existente (cantidad en carrito, termostato) | **Stepper +/−** | Ideal para empujones sobre un valor que ya tienes |
| Rol/profesión/categoría común | **Opciones tocables con icono + "Other"** | Sin typos, menos esfuerzo |
| Cantidades de compra | **Opciones predefinidas + selector personalizado** | Un toque para lo habitual |

**Reglas adicionales:**
- **Valores por defecto inteligentes:** preselecciona la opción más común (ver 5.1). **[V3]**
- **Evita el stepper cuando ya sabes qué quieres:** hacer tocar "+" hasta 3 es más lento y oculta las otras opciones. **[V1]**
- **"3+" en vez de "3":** elegir 3 no debe quitar sin querer las de 4; ofrece además "Exact number of bedrooms" si se necesita exactitud. **[V1]**
- **Rangos para hogares con rango:** permite seleccionar "2" y luego "4" para crear un rango. **[V1]**
- **Monto vs moneda:** el **monto** es lo principal (grande y con foco); el selector de moneda va **secundario, en la esquina del campo** (bandera + "GBP ▾"), no en un campo separado de igual peso. **[V8]**
- **Reconocimiento sobre recuerdo:** foto/icono del destinatario + nombre + número de cuenta para evitar transferencias erróneas. **[V8]**
- **Mostrar "Your new balance"** justo tras el monto: transparencia que muchas apps omiten. **[V8]**
- **Varias cuentas:** mostrar de forma prominente cuenta origen y destino ("From: Personal account ▾ / To: Jenny Spenser") y permitir cambiar antes de confirmar. **[V8]**
- **Teclado numérico** para importes. **[V8]**
- **Personalización conversacional en el título:** "Hi Emily, how long did you sleep last night?" en vez de "How long would you say you slept yesterday?". **[V8]**
- **Campo de email con botón de enviar** circular a su lado (24 px). **[V16]**
- **Búsqueda (barra):** icono de lupa, placeholder atenuado, auto layout con fill y stroke. **[V15]**

### Reglas de los sistemas de diseño para formularios **[GOV][M3]**

**Preguntar**
- Pregunta **solo lo que necesitas** y sabe por qué preguntas cada cosa; explica por qué la pides cuando no sea obvio. **[GOV]**
- **Empieza con una pregunta por página**; agrupa varias solo si la investigación lo respalda (ej. sistemas internos de uso intensivo). **[GOV]**
- Marca los campos opcionales con **"(opcional)"** en la etiqueta; **nunca asteriscos** para los obligatorios. **[GOV]**
- Permite "No lo sé" o "No estoy seguro" cuando sean respuestas válidas. **[GOV]**
- **Pide cada dato una sola vez** por recorrido; si ya lo tienes, precárgalo. **[GOV]**
- Botón **"Continuar"**, no "Siguiente"; enlace **"Volver"** arriba, sin romper el botón atrás del navegador. **[GOV]**
- Indicador de progreso: prueba primero sin él; si hace falta, uno simple ("Pregunta 3 de 9"). **[GOV]**

**Etiquetas, ayudas y anchos**
- **Toda entrada lleva etiqueta visible, encima del campo**, corta, directa, en mayúscula de oración y **sin dos puntos** al final. **[GOV]**
- **El placeholder no reemplaza a la etiqueta ni al texto de ayuda** (ver 2.11). **[GOV]**
- **Texto de ayuda:** solo para información que la mayoría necesita, en una oración corta, **sin enlaces**. **[GOV]**
- **Ancho del campo según el dato:** fijo para datos de largo conocido (código postal, teléfono: anchos de 2, 3, 4, 5, 10 o 20 caracteres); fluido para el resto. **[GOV]**
- Etiqueta del campo **completa y en una sola línea**: no la trunques ni la partas. **[M3]**
  ![No hacer: etiqueta truncada](Guia-de-diseno-UI-UX-imagenes/campo-03-no.jpg)
  ![No hacer: etiqueta en varias líneas](Guia-de-diseno-UI-UX-imagenes/campo-04-no.jpg)
- No mezcles los dos estilos de campo (relleno y con contorno) en el mismo formulario; si conviven, sepáralos por región. **[M3]**
  ![Hacer: estilos de campo separados por región](Guia-de-diseno-UI-UX-imagenes/campo-01-hacer.jpg)
  ![No hacer: dos estilos mezclados en el mismo formulario](Guia-de-diseno-UI-UX-imagenes/campo-02-no.jpg)

**Datos especiales**
- Números enteros: `inputmode="numeric"`; decimales: `inputmode="decimal"`. **Evita `type="number"`** (cambia el valor al hacer scroll y no avisa si se escribe algo no numérico). **[GOV]**
- Usa el atributo **`autocomplete`** con su propósito (ej. `postal-code`). **[GOV]**
- **Evita `maxlength`**: corta sin avisar; si hay límite, dilo en la ayuda, acepta más y valida después. **[GOV]**
- Códigos que nadie memoriza (referencias, cuentas): **espaciado entre letras** para distinguir cada carácter. **[GOV]**
- Prefijos y sufijos ($, kg) **fuera del campo**, y además di el tipo de dato en la etiqueta ("Costo, en pesos"): el lector de pantalla no los lee. Si el usuario los escribe igual, acéptalo sin error. **[GOV]**
- `spellcheck="false"` en nombres, correos y números de referencia. **[GOV]**

**Opciones (radios y casillas)**
- **Radio** si se elige una sola opción; **casillas** si pueden ser varias. Radio **a la izquierda** de su etiqueta, agrupados en `fieldset` con una `legend` que es la pregunta. **[GOV]**
- Ordena alfabéticamente por defecto; por frecuencia solo con cuidado (puede reforzar sesgos). **[GOV]**
- Radios en línea **solo con dos opciones cortas**; si no, apilados. Un divisor "o" separa una opción distinta del resto. **[GOV]**
- Revelado condicional: solo para **una pregunta simple** relacionada con la opción elegida (ej. teléfono si eligió "Teléfono"); si es compleja, va en la página siguiente. **[GOV]**
- **Preselección:** ver la resolución entre 5.1 y GOV.UK en el Anexo C.11.

**Validación**
- **Valida al enviar** (botón Continuar/Enviar), **no al salir del campo** y, en general, no mientras escribe. **[GOV]**
- **Acepta variaciones razonables** (espacios en códigos, guiones, tildes y apóstrofos en nombres) e ignora espacios y signos que no cambian el dato. **[GOV]**
- Al fallar: **vuelve a mostrar la página con lo que escribió** (no borres nada), agrega "Error: " al título de la página, pon un **resumen de errores arriba con foco** y el mensaje junto a cada campo. **[GOV]**
- **Validación en el servidor siempre**, aunque haya validación en el cliente. **[GOV]**
- El **texto de error reemplaza al texto de ayuda** (no se suman: el contenido saltaría). Si el error ocupa varias líneas, deja espacio para que no empuje el layout. **[M3]**
  ![Cuidado: errores largos que no deben empujar el contenido](Guia-de-diseno-UI-UX-imagenes/campo-05-cuidado.jpg)
- Errores de campo, **en línea**; errores que no son de un campo, en un diálogo o aviso. **[M3]**
  ![Hacer: errores de campo en línea](Guia-de-diseno-UI-UX-imagenes/dialogo-10-hacer.jpg)
- Mensajes de error: ver 3.13.

## 3.4 Selección en tarjetas en lugar de radios **[V10]**

- Una lista vertical de radios con texto es "aburrida". Usa **tarjetas seleccionables** con etiqueta, color, icono o imagen.
- Ejemplo de planes: Basic 10 credits £5/mes · **Economy** 50 credits £10 (seleccionada, borde morado) · Pro 100 credits £15, en tres cards en vez de radios.
- Suscripción vs compra única: tarjetas **lado a lado** (no radios apilados); la recomendada preseleccionada con **fondo teñido** y tag verde "MOST POPULAR" (ver 4.4). **[V5]**

## 3.5 Selector de cantidad **[V2]**

- Junto al botón de compra; **unidad dentro del selector** ("1 kg").
- Opciones predefinidas con nombre según datos reales de compra: **0,5 kg Snack · 1 kg Regular · 2 kg Family · 3 kg Party**, manteniendo el selector personalizado para flexibilidad.
- El título del producto **no** incluye la cantidad ("– 1 kg" engaña porque el selector la cambia): título = producto; cantidad en la zona de compra.

## 3.6 Filtros y chips **[V1]**

- **Visibles, no escondidos:** 8 chips tocables en lugar de 2 dropdowns con 17 opciones ocultas.
- **Chips rápidos + botón "Filtros" + botón "Ordenar" al lado** (donde lo ponen Zomato, Swiggy y Glovo).
- **Conteo de resultados** ("640 places") para saber cuánto se está explorando.
- **Switch de layout** (tarjetas grandes / lista compacta): "cuando no hay un default correcto para todos, da el control".
- **Filtros como hoja (sheet)** sobre los resultados (conserva el contexto) y **todo en un único scroll** para equilibrar elecciones entre sí. Detalle en 4.2.
- **Filtros horizontales de una app de recetas:** auto layout horizontal, espacio de 20 px, recortar el contenedor al ancho del móvil, *Clip content*, overflow = Horizontal scroll. **[V21]**

## 3.7 Búsqueda inteligente **[V6]**

- La pantalla en blanco al tocar la barra es un **callejón sin salida**; el momento de tocar la búsqueda es un momento de intención.
- Muestra bajo la barra: **búsquedas recientes**, **items populares** y **recomendaciones personalizadas** (sutiles e ignorables).
- Estado activo de la barra: borde de color (azul en el ejemplo); icono de cámara si hay búsqueda visual.
- **Placeholder útil:** dice qué se puede buscar ("places, dishes, cuisines"). **[V1]**

## 3.8 Tarjetas

- **Tarjeta de lista (restaurante, 4.1):** foto grande, nombre en mayor tamaño, rating con estrella, datos secundarios atenuados, badge "Best match" cuando hay personalización. **[V1]**
- **Tarjeta de propiedad:** precio protagonista + badge de estado. **[V11]**
- **Tarjeta de producto:** imagen consistente, título equilibrado, rating junto al título, precio visible pronto, botón. **[V2]**
- **Tarjeta de categoría:** color suave sólido + imagen aislada del mismo estilo + nombre + "n items" + flecha circular. **[V6]**
- **Tarjeta de vidrio:** ver 2.6 y Parte 7.
- **Tarjeta de contenido que se desliza sobre la imagen:** esquinas redondeadas y sombra sutil; sube sobre la foto al hacer scroll y el título pasa a la barra superior fija. **[V2]**

### Reglas de Material 3 para tarjetas **[M3]**

- Una tarjeta **no tiene scroll interno** (aparecerían dos barras de desplazamiento): para mostrar más, se **expande**.
- **Una sola acción de deslizar** por tarjeta; nada de carruseles ni paginación dentro de una tarjeta.
- Texto sobre imagen con contraste accesible (ver 2.9).
- No uses tarjetas si el espaciado y los títulos bastan (ver 2.1).

## 3.9 Zona del pulgar **[V10]**

- La mayoría de usuarios usa el móvil con una mano y el pulgar. Zonas: **difícil de alcanzar / estiramiento aceptable / fácil de alcanzar** (esta última, la parte inferior).
- Pon el **CTA y la navegación principal en la zona fácil.**
- Ejemplo: botón "Sign in" arriba (MAL) frente a un CTA verde con borde en la parte inferior (BIEN) en una landing inmobiliaria.

## 3.9b Indicadores de progreso y de scroll

- **Barra de progreso de pasos** (Sign up ✓, Profile ✓, Photo, Verify, Done) con texto de ánimo ("You're doing great!", 54 %) y **nunca en 0 %** (ver 5.2). **[V3]**
- "2 of 4" en onboarding. **[V8]**
- **Indicador de scroll decorativo** en web interactiva: barra de 8×660 px, crema al 14–18 % de opacidad, a 8 px del borde, con barra interior 4×218 px. **[V17]**

## 3.10 Pistas visuales (visual cues) **[V10]**

- Un inbox sin pistas vs con **avatar circular de color con la inicial**; aún mejor con **fotos de personas y logos de empresas** (Starbucks, Lyft) para identificar remitente y contexto de un vistazo.
- En apps de ejercicio: icono o chip por tipo de entrenamiento.
- Deja ver parte del siguiente elemento para indicar que hay más contenido (scroll horizontal).

## 3.11 Estados vacíos (empty states) **[V10]**

- No pongas "No projects" y nada más. Un estado vacío es una oportunidad: **ilustración + título de solución + (opcional) tips accionables + CTA claro**.
- Ejemplo: "Start managing your projects and stay organized" + tips + botón "Create new project".
- Catálogo del video, todos con **ilustración, título, descripción de una línea y botón de acción** (en azul):
  - No messages · No favourites · Lost connection ("Try again") · Result not found ("Search again") · No address yet ("Add address") · Page not found ("Go home") · Your cart is empty ("Go shop") · No notifications yet ("Refresh"/"Go back").

## 3.12 Microinteracciones generales

- Feedback inmediato al tocar; transición suave entre estados; nada de "teletransportes". **[V7]**
- **Tooltip en hover** que responde al miedo en el momento de duda (ej. descripción de un sabor: "Light, tart, and not overly sweet"). **[V5]**
- **Cursor personalizado** en web de impacto (ver 6.2). **[V13]**

## 3.13 Mensajes de error **[GOV]**

- **Dónde:** en rojo, después de la pregunta y su ayuda, con borde rojo en el campo; el mismo texto en el resumen de errores. Prefijo oculto "Error:" para lectores de pantalla.
- **Qué decir:** qué pasó y cómo arreglarlo, en lenguaje simple y positivo, reutilizando las palabras de la etiqueta. **Instrucción para campos vacíos; descripción para reglas incumplidas.** Mensajes distintos para vacío, muy largo, muy corto, caracteres no permitidos y formato incorrecto.
- **Plantillas** (adaptadas al español):
  - Vacío: "Ingresa [el dato]" → "Ingresa tu nombre".
  - Muy largo: "[El dato] debe tener [n] caracteres o menos".
  - Muy corto: "[El dato] debe tener [n] caracteres o más".
  - Entre dos largos: "[El dato] debe tener entre [n] y [m] caracteres".
  - No es número: "[El dato] debe ser un número".
  - Fuera de rango: "[El dato] debe estar entre [mín] y [máx]".
  - Radio sí/no sin responder: "Selecciona sí si [afirmación]"; con varias opciones: "Selecciona [el ítem]".
  - Fecha: "La fecha de [x] debe estar en el pasado".
- **Prohibido:** mensajes genéricos ("Ocurrió un error", "Campo obligatorio", "Selecciona una opción"), jerga técnica o códigos, palabras de culpa ("prohibido", "ilegal", "olvidaste"), **"por favor"** (sugiere que es opcional), **"lo sentimos"** (no ayuda a arreglar), **"válido/inválido"** (no aportan) y el humor ("¡Ups!").
- No uses mensajes de error para cosas que el usuario no puede arreglar (falta de permisos, no elegible, servicio caído): eso va en una página propia que explique qué hacer.

## 3.14 Diálogos **[M3][GOV]**

- **Solo para lo que bloquea** el uso normal o información crítica que exige una decisión; lo de prioridad baja o media va en un aviso breve (snackbar, 3.15). **[M3]**
  ![Hacer: diálogo para una decisión crítica](Guia-de-diseno-UI-UX-imagenes/dialogo-01-hacer.jpg)
  ![No hacer: diálogo para información de baja prioridad](Guia-de-diseno-UI-UX-imagenes/dialogo-02-no.jpg)
- **Título con una pregunta concreta** que explique la decisión, y acciones claras; nada de preguntas ambiguas. **[M3]**
  ![Hacer: título con pregunta concreta](Guia-de-diseno-UI-UX-imagenes/dialogo-03-hacer.jpg)
  ![No hacer: pregunta ambigua](Guia-de-diseno-UI-UX-imagenes/dialogo-04-no.jpg)
- **La acción de cancelar va a la izquierda** de la de confirmar. **[M3]**
  ![No hacer: cancelar a la derecha de confirmar](Guia-de-diseno-UI-UX-imagenes/dialogo-06-no.jpg)
- La acción de confirmar puede quedar **deshabilitada hasta que se elija algo**; la de cancelar, nunca. **[M3]**
  ![Hacer: confirmar deshabilitado hasta elegir](Guia-de-diseno-UI-UX-imagenes/dialogo-05-hacer.jpg)
- **El botón dice lo que hace** ("Crear", "Eliminar"), no "Aceptar"; no ofrezcas "Cancelar" si no hay una acción clara que cancelar. **[M3]**
  ![Hacer: botón Crear que dice qué pasará](Guia-de-diseno-UI-UX-imagenes/dialogo-08-hacer.jpg)
  ![No hacer: opciones confusas](Guia-de-diseno-UI-UX-imagenes/dialogo-07-no.jpg)
- Usa un diálogo simple para **confirmar descartar cambios** sin guardar. **[M3]**
  ![Hacer: confirmar descartar cambios](Guia-de-diseno-UI-UX-imagenes/dialogo-09-hacer.jpg)
- Acciones destructivas: confirmación con botón de advertencia y texto explícito (ver 3.2). **[GOV]**

## 3.15 Avisos breves (snackbars) **[M3]**

- Para confirmar una acción sin interrumpir; **una línea** si se puede (en móvil, hasta dos); sin iconos, sin texto estilizado ni enlaces dentro (si hace falta, un botón).
  ![No hacer: enlaces o texto estilizado en el aviso](Guia-de-diseno-UI-UX-imagenes/snackbar-03-no.jpg)
- Ofrece **"Deshacer"** cuando la acción se puede revertir; no hace falta botón de cerrar (desaparece solo).
  ![Hacer: acción Deshacer](Guia-de-diseno-UI-UX-imagenes/snackbar-01-hacer.jpg)
- Aparece **delante del contenido, nunca delante de la navegación** ni del botón flotante; no se apilan varios a la vez.
  ![No hacer: aviso delante de la navegación](Guia-de-diseno-UI-UX-imagenes/snackbar-02-no.jpg)

## 3.16 Listas **[M3]**

- Las miniaturas e imágenes de apoyo van **al inicio de la fila** (borde izquierdo), no al centro: así la lista se escanea.
  ![Hacer: miniaturas al inicio de cada fila](Guia-de-diseno-UI-UX-imagenes/lista-01-hacer.jpg)
  ![Cuidado: imágenes al centro dificultan escanear](Guia-de-diseno-UI-UX-imagenes/lista-02-cuidado.jpg)
- Divisores solo en listas sin contenedor; en listas agrupadas, separa con espacio y relleno.

## 3.17 Textos de interfaz **[M3][GOV]**

- **Explica las consecuencias:** di qué pasará si el usuario actúa y cómo deshacerlo; nunca exageres ni manipules la decisión. **[M3]**
  ![Hacer: explicar la consecuencia y cómo deshacer](Guia-de-diseno-UI-UX-imagenes/texto-01-hacer.jpg)
  ![No hacer: tergiversar consecuencias para influir](Guia-de-diseno-UI-UX-imagenes/texto-02-no.jpg)
- **Mayúscula de oración** en todo (ver 2.4). Abreviaturas solo si no hay espacio para la palabra completa. **[M3]**
- Lenguaje simple y directo; lee el texto en voz alta para ver si suena natural. **[GOV]**

---

# PARTE 4 — Patrones de pantalla (de "mal" a "mejor")

> Cada patrón trae una escalera de versiones. Aplica la última salvo que el contexto indique lo contrario, y comprende **por qué** cada paso mejora.

## 4.1 Lista de restaurantes / delivery (pantalla "¿qué voy a comer?") **[V1]**

**Junior (qué hace bien y mal)**
- Bien: muestra **comida**, no el logo del restaurante.
- Mal 1: fotos de **56 px** (se ve "un bol de algo" pero no da hambre); se hizo así para que quepan seis restaurantes sobre el pliegue.
- Mal 2: filtros y orden **escondidos en dos dropdowns con 17 opciones** que nadie descubre.
- Mal 3: **sin jerarquía** en la tarjeta: nombre 13 px y todo lo demás 11,5 px en una sola línea gris del mismo tamaño y color.
- Mal 4: dos lenguajes de forma: esquinas de **4 px** y categorías circulares.

**Mid**
- Foto pasa de cuadrada a **rectangular, 3× más ancha**, lo más grande de la tarjeta.
- Esquinas más redondeadas, **misma regla de redondeo en toda la pantalla**.
- Más espacio en blanco y mejor manejo del color.
- **Jerarquía:** el nombre sube; el rating toma la estrella y el peso; lo demás baja.
- Filtros visibles (8 chips tocables).

**Senior**
- Fotos **a ancho completo** que toman la tarjeta.
- La fila de categorías pasa de fotos a un **set de iconos propio** (da personalidad y evita que 6 fotos compitan con las 6 de abajo).
- Chips rápidos + **botón de filtros** + **botón de ordenar** al lado.
- **Conteo** ("640 places").
- **Interruptor de layout** (tarjetas / lista compacta).

**Staff**
- Placeholder de búsqueda que **dice qué se puede buscar** (lugares, platos, cocinas).
- Iconos y fondos más limpios y silenciosos para que la fila no compita con la comida.
- Etiqueta **"Best match"** según lo que se sabe del usuario.
- **Nombre y números fuera de la foto** (la tarjeta luce igual con cualquier foto que suba el restaurante), como Uber Eats: foto arriba, detalles abajo.
- Aviso del propio video: ninguna versión está terminada; con más tiempo siempre se puede mejorar.

## 4.2 Filtros de búsqueda (ej. viviendas en venta) **[V1]**

**Problema de fondo:** un filtro no solo pide valores y oculta lo que no coincide; debe ayudar a acotar mientras el usuario aún **descubre qué quiere** (quizá acepta 2 habitaciones si 3 deja casi nada; quizá +50.000 de presupuesto abre mucho mejor mercado). Es un problema universal (compras, vuelos, empleos, delivery).

**A — Junior:** cada filtro en **su propia página** (precio, habitaciones, baños, tipo). Resultado: **7 toques** para fijar dos filtros; al elegir baños no ves lo que elegiste en habitaciones ni el precio; el filtro **tapa por completo** los resultados; el botón "Show homes" no da feedback (pueden ser 41, 4 o 0). "Parece más simple, pero la decisión no es más fácil."

**B — Mid:**
- El filtro es una **hoja (sheet) sobre los resultados**: se conserva el contexto de la página.
- **Todo en un solo scroll** para balancear decisiones (3 habitaciones → ajusto presupuesto → bajo a 2 y veo qué cambia).
- Precio con **slider + inputs manuales** (exploración rápida y precisión).
- **Botón dinámico: "Show 41 homes"**.
- Error que el video señala: **steppers +/−** para habitaciones y baños (se usan para empujar un número que ya tienes: carrito, termostato). Si ya sabes que quieres 3, tocar hasta 3 es lento y oculta las otras opciones.

**C — Senior:**
- **Histograma** de distribución de precios detrás del slider: ves si la mayoría se agrupa cerca de tu precio, si estás al borde del mercado, o si estirar el presupuesto abre muchas opciones. Barras seleccionadas en morado fuerte, el resto en lila claro.
- **Opciones visibles** (Studio/1+/2+/3+/4+): "3+" para que elegir 3 no quite las de 4; checkbox "exact number" si se necesita.
- **Tipo de vivienda con iconos** en lugar de solo texto.

**D — Staff:**
- Contexto sobre el histograma ("3+ bed homes · median $568K"; chip "**459 of 1,557**").
- **Calculadora de asequibilidad:** el usuario no sabe su "precio máximo", sabe "tengo 65.000 de depósito y puedo pagar ≈5.000 al mes". Pide depósito, cuota mensual cómoda y tasa de interés, calcula el precio y **coloca ese límite sobre el histograma**.
- Cada opción muestra **cuántos resultados dejaría** antes de elegir ("3+ = 459", "4+ = 229"): el costo de ser más estricto se ve antes de decidir.
- **Rango de habitaciones** (elegir "2" y luego "4").
- Trade-off reconocido: la interfaz se vuelve más ocupada; hay que decidir qué información ayuda de verdad y cuál es ruido.

**Estilo visual del ejemplo:** violeta (#5B2FD6 aprox.) sobre blanco/lavanda; hoja con esquinas muy redondeadas; chips con borde sutil y seleccionado con borde + relleno lila; botón primario morado a ancho completo en la parte inferior con el conteo.

## 4.3 Ficha de producto móvil (ecommerce de fruta orgánica) — los 15 errores **[V2]**

Antes → después visible en los fotogramas: botón verde neón y colores saturados → verde oliva suave, tipografía Lato, tarjeta blanca sobre imagen, rojo solo en el badge de descuento, iconos de línea, esquinas redondeadas.

| # | Error | Corrección |
|---|---|---|
| 1 | Iconos de navegación sobre la imagen que desaparecen si la foto es clara | Contenedor de fondo sutil + contraste + outline fino; diseñar para el **sistema**, no para una imagen |
| 2 | Imagen de producto sin foco / lifestyle / con desajuste / fondo artificial / sin sistema | Imagen natural sobre fondo limpio que funcione en la **grilla** (opción F, ver 2.8) |
| 3 | Desalineación | Grid y márgenes consistentes (ej. 24 px) |
| 4 | Color demasiado brillante y saturado | Paleta suave y natural que apoye al producto |
| 5 | Demasiados estilos tipográficos | Una familia (Lato); jerarquía con tamaño, peso, color e interlineado |
| 6 | Etiqueta apretada y badge de descuento con texto largo e icono | Letter-spacing en mayúsculas; badge "20% off" |
| 7 | Título desequilibrado | Tamaño y peso para "destacar sin gritar" |
| 8 | Párrafo apretado | Más interlineado y un poco menos de contraste |
| 9 | Rating lejos del título | Rating **junto al título**: qué es, cómo está valorado y si confiar |
| 10 | Iconos de features con demasiados colores y estilos mezclados | Pocos colores, mismo estilo, espaciado ajustado |
| 11 | Divisores oscuros y pesados | Divisores suaves |
| 12 | Espaciado excesivo entre secciones | Ajustar para cohesión |
| 13 | Etiqueta "Price:" redundante | Quitarla; el símbolo de moneda basta |
| 14 | Cantidad ("– 1 kg") en el título que engaña; precio muy abajo | Título = producto; cantidad en la zona de compra; **precio arriba** (cerca del título/rating). Final: "$6.20 ~~$7.20~~ per kg" |
| 15 | Botón de compra en MAYÚSCULAS, enorme, selector lejos | Botón refinado, selector **junto** al botón, unidad dentro del selector, **precio total dentro del botón** ("Add to cart · $18.60") |

**Mejoras de experiencia tras corregir los errores**
1. **Contenido en una tarjeta deslizable** de esquinas redondeadas y sombra sutil que sube sobre la imagen; la imagen conserva su espacio; al avanzar, **el título pasa a la barra superior** que queda fija (nunca se pierde el contexto).
2. **Barra de acción inferior pegada** (selector + botón).
3. **Cantidades predefinidas** (0,5 kg Snack / 1 kg Regular / 2 kg Family / 3 kg Party) basadas en datos reales de compra, con selector personalizado como respaldo: "una mejora pequeña con impacto de negocio real".

Resultado: un diseño "que escala bien entre productos": imágenes consistentes, layout predecible, información fácil de escanear.

## 4.4 Página de producto desktop (suplemento en polvo, "Nourish Greens") **[V5]**

Paleta final: fondo crema/beige cálido, verde bosque (producto), botón primario marrón oscuro (≈ #4A2A10) con icono de carrito y flecha, tags verdes ("MOST POPULAR"), tipografía sans limpia (estilo Inter) y títulos grandes.

1. **Badge "Best seller" sobre el título** (*halo effect*: el usuario ya llega predispuesto; sirve también "new arrival" o "top-rated").
2. **Imagen hero:** pasar de un tarro aislado sobre fondo vacío a **tarro + vaso helado de la bebida + piña** (cierra el *imagination gap*). Galería con miniaturas a la izquierda (producto, vaso, lifestyle, persona).
3. **Prueba social específica:** "4.9 (**221** Reviews)" en vez de "200+ reviews" (los números redondos parecen estimados o falsos) + icono de fuego "**500+ sold this week**" (ancla de confianza y efecto manada).
4. **Sabor:** de dropdown ("diseño perezoso") a **swatches visibles con icono de fruta** (Pineapple ✓, Strawberry, Kiwi) y **tooltip en hover** que responde a "¿y si sabe mal?" ("Light, tart, and not overly sweet").
5. **Compra:** de radio buttons apilados (empujan a la compra única, que es la opción de menor riesgo) a **tarjetas lado a lado**. **Subscribe preseleccionada**, con fondo teñido y tag "MOST POPULAR", y dentro: "$19.49 /month · no commitment", "Save 15 % every month + free shipping", "Cancel anytime – no fees", "Priority dispatch – never run out". Si eligen One-time: **progressive disclosure** con paquetes (1 mes $29.99 / 2 meses $51.99 "SAVE 10 %" / 3 meses $69.99 "SAVE 20 %", la seleccionada con borde verde).
6. **CTA:** "Add to cart" → "Add to cart – Start my journey"; selector de cantidad "− 1 +" a la izquierda del botón.
7. **Trust badges:** de textos genéricos ya esperados (free shipping, money back, made in USA) a **iconos ilustrados específicos** de lo que le importa a quien compra salud: "100 % vegan", "60-day guarantee", "third-party tested for heavy metals". Acordeones "Serving Information" / "Ingredients" con "+" a la derecha.

## 4.5 Paywall de suscripción (app de juegos, $19/mes, 7 días gratis) **[V4]**

- **A — clásico:** hero ilustrado con mucho espacio; titular "Get access to 1,000+ games"; precio; 3 bullets con icono; botón "Subscribe and start 7 days for free".
- **B — gana:** pantalla **"How your free trial works"** con **timeline de 3 pasos**: *Today* (desbloqueas la librería) → *Day 5* (recordatorio de que termina) → *Day 7* (primer cobro; cancela antes). Botón **"Start my free trial"** con texto de apoyo **"Start in two taps"**. Hero con **personajes reales de los juegos**.
- **Por qué funciona:**
  - Cambia la pregunta del usuario de "¿vale $19?" a "**¿puedo probarlo gratis?**".
  - El aviso del día 5 es **transparencia** (*transparency bias*) → confianza.
  - "Subscribe" pesa como compromiso; "Start" es liviano; "My" (no "Your") da propiedad.
  - El número ("two taps") elimina incertidumbre: "**especificidad es confianza**".
  - El hero muestra **qué recibes**, no decoración.
- Frase del video: "el mejor paywall es el que te hace sentir seguro, no vendido".

## 4.6 Selección de viaje (ride-hailing) **[V4]**

- **A:** rangos de precio ($13–17, $17–22, $16–21).
- **B — gana:** **un precio por viaje** ($15.99, $19.99, $20.99); bajo el nombre del servicio, "**12:53pm · 2 min away**" (reencuadra costo como conveniencia); badge verde de una palabra **"Cheaper"**; **tarjeta de destino visible sobre el mapa** antes de las opciones (consistencia de compromiso); botón **"Choose GoX"**.
- **Principios:** *anclaje* (con un rango, el usuario se queda con el número alto) y *evaluative ease* (menos trabajo = más decisión). Regla: "**si puedes mostrar un número, no muestres un rango**".

## 4.7 Reserva de alojamiento (villa, €89/noche) **[V4]**

- **A — informa:** foto pequeña, "Beach house with garden", 4.82, €89, dos inputs de fecha, botón "Reserve" (un formulario).
- **B — transporta (gana):**
  - **Foto grande** en la mitad superior con badges (Superhost, Guest favourite, 1/24).
  - Título **emocional**: "Beachside escape steps from the sand" (lenguaje sensorial + detalle espacial).
  - Rating **4.96** y "**Top 1 % in Marbella**".
  - Precio **€89 con €129 tachado** y badge verde "-31 %".
  - Fechas con **día de semana**: "Fri, Mar 28 → Wed, Apr 2" + badge "**5 NIGHTS**".
  - Botón "**Reserve · €445 total**" y debajo escudo verde "**Free cancellation before Mar 26**" (responde la principal objeción).
- Frase: "A informa, B transporta".

## 4.8 Reserva de mesa con valores inteligentes **[V3]**

- **Antes:** "Book a Table" con 5 campos vacíos.
- **Después:** valores más comunes **preseleccionados**: fecha "Tomorrow", hora 7:00 con chip "**Popular time**", 2 invitados, seating Indoor/Outdoor/Bar con icono; botón "**Search 12 Available Tables**". El usuario "escanea y ajusta".

## 4.9 Onboarding con progreso inicial **[V3]**

- **Antes:** "0 % complete".
- **Después:** **20 %** con el paso 1 ("Sign up") ya marcado; barra con pasos (Sign up ✓, Profile ✓, Photo, Verify, Done) y mensaje "You're doing great!" (54 %).
- Variante de "Design your profile": antes de pedir cuenta, deja personalizar (nombre, título, paleta, estilo de tarjeta) y el botón dice **"Continue"**, no "Sign up" (ver 5.4).

## 4.10 Reporte con resultado real antes del registro **[V3]**

- **MAL:** resultado borroso con candado ("Sign up to unlock").
- **BIEN:** informe **real y parcial** (puntaje, principales problemas, qué pasó) y luego el CTA "**Save your report**". Ejemplos citados: muestras gratuitas en tienda, 30 días de Spotify, Notion.

## 4.11 Pantalla de upgrade con aversión a la pérdida **[V3]**

- **Débil:** "Things users could gain" + "Maybe later".
- **Fuerte:** "**Your Files Will Be Deleted**" con cuenta regresiva (3 days), lista de archivos en riesgo en **rojo**, CTA "**Protect My Files Now**" y descarte "**I'll risk it**". Regla: muestra lo que se pierde, no lo que se gana.

## 4.12 Precio con ancla **[V3]**

- Un plan de protección de $50/mes aislado vs mostrado **bajo un laptop de $1,899** con la etiqueta "**just 2.6 %**". No muestres un costo aislado; controla qué número ve primero el usuario. (Ejemplo de carta: Wagyu $90 vs salmón $40.)

## 4.13 Personalización según comportamiento (app de fitness) **[V6]**

- **Usuario nuevo:** pantalla simple (bienvenida, "Set your weekly goals", programas trending, categorías fáciles).
- **Usuario recurrente:** **plan del día** con duración y calorías.
- **Super user:** **estadísticas** (pasos, calorías, ritmo cardíaco) + plan de entrenamiento + sugerencias de dieta (optimizar).
- Principio: "diseño que encuentra a la gente donde está": mensajes personalizados, contenido a medida, seguimiento de progreso.

## 4.14 Seguimiento de pedido (post-compra) **[V6]**

- **Básico (MAL):** número de pedido, lista de items en texto, repartidor con nombre/teléfono, fechas en texto: **datos volcados**.
- **Mejorado (BIEN):**
  - Mensaje seguro: "**Your order is on the way**".
  - Detalles de entrega con iconos (ventana horaria, dirección).
  - **Repartidor humanizado:** foto, nombre, botones de llamar y mensajear.
  - Items como **círculos con imagen** (+2 de desborde) y contador "Your items 6".
  - **Historial como timeline visual** con checks verdes ("Order created 12 Jan 2025").
- Efecto: reduce estrés y responde preguntas antes de que se hagan.

## 4.15 Pantallas de categorías **[V6]**

1. **Lista de texto:** limpia pero sin ritmo ni jerarquía; todo el esfuerzo queda en el usuario.
2. **Tarjetas con fotos (error de junior):** overlay oscuro que no arregla el contraste, imágenes inconsistentes (una brillante, otra oscura, otra de revista = stock aleatorio), bloques ocupados y lentos de entender.
3. **Tarjetas de color suave sólido por categoría** + imagen aislada estilizada del mismo estilo + nombre + "n items" + flecha circular: coherente, de marca y escaneable.

## 4.16 Transferencia de dinero (banca) **[V8]**

- **Elegir destinatario:** junior = 2 botones ("New recipient", "Choose from history") y texto redundante; senior = sección "**Recent recipients**" con avatares + barra de búsqueda + un solo CTA "**+ New recipient**".
- **Monto y moneda:** el monto es lo principal (grande, £250.32); moneda secundaria en la esquina (bandera + "GBP ▾").
- **Confianza y claridad:** foto/icono + nombre + cuenta del destinatario; "**Your new balance £778.73**" justo tras el monto; cuenta origen y destino visibles y cambiables; teclado numérico; botón "Transfer money" (azul). Banca en azul (≈ #1A6FB0).

## 4.17 Registro de horas de sueño **[V8]**

- **A — junior:** "How long would you say you slept yesterday?" con 5 radios (Great 8–9 h, Good 6–7 h, Neutral 5 h, Poor 3–4 h, Bad < 3 h), con la **etiqueta de estado más prominente que las horas**.
- **B:** título conversacional ("Hi Emily, how long did you sleep last night?"); las **horas** más prominentes y el estado secundario; radios a la **izquierda** (patrón F); **emojis** por opción (feliz = más sueño, enojado = menos) para conexión emocional; el estado seleccionado más distinto (color de texto + emoji más grande) + feedback del sistema.
- **C:** slider curvo con swipe y opción central ampliada ("7h Good"): "se siente viaje, no formulario".
- **D:** estado seleccionado al centro con **emoji grande** y mensaje dinámico ("Your sleep was good! Aim for 8+ hours of sleep for the best rest"), tira de emojis abajo.
- **E:** emoji grande al centro + slider debajo; texto dinámico y comparación ("You slept 2 hours more than night before"): interacción más personal.

## 4.18 Onboarding por selección (¿cuál es tu rol?) **[V8]**

- **Junior:** campo de texto libre (esfuerzo, typos, respuestas inconsistentes).
- **Senior:** **opciones tocables de roles comunes con iconos** + "Other", botón "Continue" en verde, barra de progreso "2 of 4".

## 4.19 Contenido directo en vez de banner **[V10]**

- Un banner "Discover 100+ recipes" que obliga a tocar es costo de interacción. Muestra directamente una **lista curada** (top 10): valor rápido, menos fricción, más relevancia.
---

# PARTE 5 — Psicología aplicada a UI

> Marco de los videos: "**Los usuarios no toman decisiones lógicas.** Los valores por defecto se leen como recomendaciones, el primer número fija el ancla, un regalo crea una deuda, construir algo lo vuelve tuyo y el progreso —aunque sea ficticio— crea momentum." **[V3]**
> Cada elemento de la pantalla le hace una pregunta al usuario; la pregunta decide si actúa o duda. **[V4]**
> Los estudios y porcentajes que citan los presentadores son **afirmaciones suyas, no verificadas**. Úsalos para entender el mecanismo, no como datos. Ver Anexo C.

## 5.1 Valores por defecto inteligentes / fatiga de decisión **[V3]**

- **Problema:** un formulario con campos vacíos obliga a tomar una decisión por campo (*decision fatigue*); cuantas más decisiones se apilan, más probable que el usuario no elija ninguna y se vaya. (El video cita el estudio de las mermeladas: 24 sabores vs 6; la cifra es del presentador.)
- **Solución:** preselecciona la opción más común en cada campo; el trabajo del usuario pasa de "llenar desde cero" a "**escanear y ajustar**". Un default se lee como recomendación ("esto es lo que elige la mayoría").
- **Aplicación:** reserva de mesa → "Tomorrow", 7:00 con chip "Popular time", 2 invitados, Indoor/Outdoor/Bar, botón "Search 12 Available Tables". El botón muestra que ya hay resultados esperando.
- **REGLA:** "No hagas pensar al usuario cuando ya sabes la respuesta."
- **Límite (resolución pBravoT con [GOV]):** preselecciona solo cuando el valor por defecto es seguro, es el más común y el usuario lo ve y puede cambiarlo (fecha, hora, cantidad, envío estándar). **Nunca preselecciones** respuestas sobre datos personales, consentimiento, elegibilidad, declaraciones legales ni nada con costo para el usuario: ahí, como en GOV.UK, ninguna opción marcada (Anexo C.11).


## 5.2 Efecto de gradiente de meta — nunca empieces en cero **[V3]**

- **Mecanismo:** cuanto más cerca se siente alguien de terminar algo, más rápido avanza. El punto de partida **lo eliges tú**.
- **Aplicación:** onboarding en **20 %** con el primer paso (crear cuenta) ya contado, en lugar de "0 % complete" con cinco casillas vacías. Reencuadra el registro como el paso 1, no como un evento separado. "0 % se siente como estar quieto; 20 % se siente como impulso."
- Ejemplos citados: tarjeta de lavado de autos con 10 sellos y 2 ya puestos vs 8 vacíos; medidor de fortaleza de perfil de LinkedIn que nunca está en cero.
- **REGLA:** busca algo que el usuario ya hizo y cuéntalo.

## 5.3 Reciprocidad **[V3]**

- **Mecanismo:** cuando alguien te da algo primero, sientes el impulso de devolver el favor (el video cita a Cialdini y las muestras gratis de supermercado; la cifra "+2.000 %" es del presentador).
- **MAL:** el resultado borroso detrás de un candado ("Create an account to see your report"): "tomar los resultados como rehén; es como pedir la tarjeta antes de mostrar el menú".
- **BIEN:** entrega un **informe real y parcial** (puntaje, principales problemas, lo que pasó) y luego ofrece "Want the complete breakdown with step-by-step instructions? **Save your report**".
- Ejemplos: muestras de Costco, 30 días de Spotify Premium, Notion usable completo antes de pagar.

## 5.4 Efecto IKEA / efecto de dotación **[V3]**

- **Mecanismo:** lo que construyes o sientes tuyo lo valoras más.
- **MAL:** pantalla de registro con email, contraseña y botón; no hay nada del usuario; cerrar la pestaña es gratis.
- **BIEN:** antes de pedir la cuenta, el usuario ya está construyendo: elige **nombre, título, paleta de color, estilo de tarjeta**; el botón dice **"Continue"** (no "Sign up"); irse se siente como abandonar algo suyo.
- Ejemplo: Duolingo (idioma, meta y primera lección antes de crear cuenta: "ya invertiste 10 minutos").

## 5.5 Aversión a la pérdida y sesgo de status quo **[V3]**

- **Mecanismo:** perder duele más (el video dice "el doble") que ganar; los humanos protegen lo que ya tienen.
- **DÉBIL ("pitch"):** icono bonito + lista de beneficios + "Upgrade now" y debajo "Maybe later". No hay nada en juego.
- **FUERTE ("threat"):** "**Your Files Will Be Deleted**", cuenta regresiva (3 days), **lista de archivos reales en rojo**, CTA "**Protect My Files Now**" y descarte "**I'll risk it**".
- **REGLA:** en pantallas que piden actuar, **invierte el encuadre**: no vendas lo que ganarán, muestra lo que perderán si no actúan.
- **Nota de criterio:** úsalo con honestidad (la pérdida debe ser real); no inventes amenazas.

## 5.6 Efecto contraste y anclaje **[V3][V4]**

- **Mecanismo:** el cerebro evalúa cada dato **relativo a lo último que vio**.
- **Aplicación:** un plan de protección de $50/mes aislado parece mucho ($600/año). Bajo un laptop de $1.899, con "just 2.6 %", casi no se registra.
- Ejemplos: el Wagyu de $90 en la carta hace que el salmón de $40 parezca razonable; en inmobiliaria, mostrar primero una casa algo cara.
- **REGLA:** no muestres un costo aislado; **controla qué número ve primero** el usuario (será su regla de medir).
- **Rangos:** con "$13–17" el usuario se queda con el 17 (ancla alta); mejor **un precio por opción**. **[V4]**
- **Precio de referencia tachado:** "€129 → €89 (-31 %)" convierte el precio en "oferta". **[V4]**

## 5.7 Sesgo de transparencia **[V4]**

- Cuando una empresa revela proactivamente un posible inconveniente (te avisamos el día 5 antes de cobrar el día 7), el usuario **confía más**.
- Aplicación: paywall con timeline Today / Day 5 / Day 7 (ver 4.5).

## 5.8 Especificidad = confianza **[V4][V5]**

- "Start in two taps" (no "quick setup"); "delivery in 23 minutes" convierte mejor que "fast delivery". Los **números** convencen.
- "4.9 (221 Reviews)" vs "200+ reviews": los números redondos parecen estimados o falsos. **[V5]**
- "Free cancellation before Mar 26" responde la objeción principal con fecha concreta. **[V4]**

## 5.9 Evaluative ease (facilidad de evaluación) **[V4]**

- Cuanto menos trabajo exige una decisión, más probable que se tome. Tres precios claros se comparan en ~2 segundos; tres rangos obligan a negociar mentalmente seis incógnitas.
- "**Doubt is the most expensive thing in your interface.**" ("La duda es lo más caro de tu interfaz").

## 5.10 Consistencia de compromiso **[V4]**

- Mostrar primero la tarjeta de destino en el mapa ("The Westin St. Francis, San Francisco") hace que el usuario ya haya decidido *adónde* va; solo queda elegir el coche: una decisión mucho más pequeña que "¿tomo un viaje o no?".

## 5.11 Reencuadre de costo como conveniencia **[V4]**

- "12:53pm · 2 min away" bajo el servicio: "ya no evalúas un precio; un coche llega en 2 minutos y cuesta menos que un almuerzo".

## 5.12 La pregunta que hace cada pantalla **[V4]**

- Paywall clásico → "¿vale $19 al mes?" (**tarea**, se pospone = nunca).
- Paywall con timeline → "¿puedo probarlo gratis?" (fácil).
- Rangos de precio → "¿cuánto estás dispuesto a arriesgar?"; precio único → "¿cuál quieres?".
- Formulario de reserva → "rellena un formulario" (nadie se emociona); página que transporta → "¿y si voy?".
- **REGLA:** antes de entregar una pantalla, escribe la pregunta que el usuario se hará al verla y reescribe lo necesario para que sea la más fácil de responder con un "sí".

## 5.13 Halo y efecto manada **[V5]**

- *Halo effect:* una insignia de autoridad ("Best seller") antes del título predispone a ver el producto favorablemente.
- *Efecto manada:* "500+ sold this week" con icono de fuego; "MOST POPULAR" sobre la opción recomendada.

## 5.14 Cerrar la brecha de la imaginación **[V5]**

- El usuario no puede tocar el producto: mostrar el producto **en uso** (vaso preparado + ingrediente) y detalles que le hagan "imaginar" reduce incertidumbre; el cerebro procesa imágenes más rápido que texto.

## 5.15 Responder la objeción en el momento de la duda **[V5][V4]**

- Tooltip del sabor al pasar el cursor; "Cancel anytime – no fees" dentro de la tarjeta de suscripción; "Free cancellation" bajo el botón de reservar; trust badges específicos (vegan, garantía de 60 días, probado por terceros para metales pesados).

## 5.16 Divulgación progresiva (progressive disclosure) **[V5]**

- Si el usuario elige "One-time", **entonces** aparecen paquetes de 1/2/3 meses con ahorros (10 %, 20 %); no los muestres todos desde el inicio si empujarían a la opción de menor margen.

## 5.17 Honestidad: línea que no debe cruzarse

- El presentador lo plantea así: "No es manipulación; es diseño inteligente: das razones para quedarse." Mantén la lógica: **informa y reduce incertidumbre real**; no uses cuentas regresivas falsas ni pérdidas inventadas. (Criterio añadido para el uso responsable de esta guía.)
---

# PARTE 6 — Web de impacto, tendencias, 3D, movimiento y prototipado

## 6.1 Tendencias de UI web (video de 2023: tómalas como patrones, no como moda vigente) **[V13]**

1. **Modelos 3D animados:** ver el producto desde todos los ángulos "como si lo tuvieras en la mano"; los modelos interactivos dejan huella en la memoria de marca (el usuario que "juega" con el modelo recuerda más el producto).
2. **Cursor personalizado:** del puntero a elemento de diseño (iconos de marca, formas que cambian según el contenido sobre el que pasa). Puede guiar, resaltar elementos clave o dar información extra. (Ejemplo: círculo negro grande "Start your project" que sigue al cursor.)
3. **Animaciones basadas en scroll:** storytelling cinematográfico; "el usuario decide el ritmo". La narrativa completa del sitio se mapea a cada desplazamiento (personajes que entran, historias que se despliegan, información que se revela).
4. **Neon mists:** neblinas/brillos de color suaves detrás de botones o fondos: toque futurista que **guía la vista** hacia un CTA o sección (estética + función). Frames: fondos azul/verde/violeta difusos y cristal.
5. **Minimalismo:** líneas limpias, paleta limitada, espacios en blanco con propósito, "sin decoración por decoración"; menos carga, mensaje más directo y marcas percibidas como más genuinas y confiables. Ej.: fondos claros con un único producto.
6. **Tipografía enorme:** el texto como protagonista visual; juega con pesos, estilos y composiciones; a veces reemplaza la imagen. Obliga a elegir con cuidado las palabras.

## 6.2 Patrones comunes en sitios premiados **[V9]**

*(Los nombres de varios sitios de ese video provienen de subtítulos automáticos y no se pudieron confirmar; solo Virgin Galactic y Apple AirPods Pro 2 se confirmaron visualmente. Lo valioso son los patrones.)*

- **3D/WebGL en lugar de foto estática:** cristales y 3D en una agencia de branding (paleta morado + teal, tipografía serif elegante sobre negro); portfolio de un desarrollador creativo con WebGL/Three.js: animación de aterrizaje que se transforma en presentación 3D, sección "About" con efecto holograma, ilustración 3D amigable; fabricante de vallas de acero galvanizado que usa **modelos 3D detallados en lugar de fotos de producto**.
- **Animación disparada por scroll + microinteracciones**, con tipografía bold, paleta limitada y chips para elegir objetivo (app de fitness con IA; integración con Apple Watch).
- **Storytelling como recorrido:** de la atmósfera al borde del espacio (Virgin Galactic: modelos 3D interactivos, navegación simple con "Sign up" morado).
- **Contar el diferencial** con animación (la empresa de vallas explica sus juntas plegadas en vez de soldadura).
- **Marca wellness:** fondo submarino morado en 3D, frase "The real limitless pill.", transiciones fluidas, minimalismo.
- **Apple AirPods Pro 2:** transiciones fluidas entre secciones, efectos disparados por scroll, fondo negro, producto en varios ángulos, texto que se revela, **AR** para ver el producto en 3D en móvil.
- Conclusión del video: incluso productos industriales pueden ser visuales; paleta mínima (oscuro + un par de acentos), tipografía grande y limpia.

## 6.3 Principios de animación

- **Smart Animate** interpola un **mismo elemento** que existe en dos frames y cambia de **posición, opacidad, escala, rotación**. Si el elemento no existe en ambos, no se anima. **[V17]**
- **No agrupes capas** que vayan a animarse: agrupa solo para alinear/centrar y desagrupa enseguida. **[V17]**
- **Estructura de entrada:** en el frame inicial deja los elementos en el estado "de origen": **opacidad 0, más pequeños, rotados y más lejos del centro**; así entran con recorrido ("más espacio de viaje = entrada más natural e impactante"). **[V17]**
- **Profundidad:** blur en algunos elementos decorativos; sombra base elíptica; brillo ("shine") que se desplaza un poco; elementos decorativos con volteos y tamaños distintos para romper simetría. **[V17]**
- **Parámetros usados en los tutoriales:**

| Interacción | Trigger | Animación | Easing | Duración | Video |
|---|---|---|---|---|---|
| Hamburguesa: pantalla 1→2→3 y volver | On drag (sobre frame invisible "touch target") | Smart Animate | Ease in and out | **800 ms** | V17 |
| Carrusel 3D de smoothies | On click | Smart Animate | Ease out | **600 ms** | V20 |
| Planetas con rotación | On click (sobre planetas laterales) | Smart Animate | "Quick" | **900 ms** | V19 |
| Barra de navegación con "agujero" | Click en icono → variante | Smart Animate | Gentle (suave) | **1000 ms** | V22 |

- **Navegación en ambos sentidos (carrusel rotatorio):** si solo giras el círculo hacia adelante, al volver no rota; ajusta la rotación inicial de cada elemento en los frames posteriores para que también gire hacia atrás. **[V20]**
- **Recetas para efectos 3D con Smart Animate:**
  - *Carrusel circular* **[V20]:** círculo base con los platos distribuidos; solo el frontal visible en el hero; selectores en miniatura bajo el párrafo + rectángulo blanco indicador del activo; *drop shadow* en cada plato; por frame, rotar el círculo para traer el siguiente y rotar también cada plato; cambiar color de página, sombras y fruta de fondo (opacidad 20 %; texto con contraste en fondos claros).
  - *Planetas* **[V19]:** planeta central grande + dos planetas laterales (mitad visibles) como selectores; por frame, nuevo fill de imagen, **rotar 60°**, fondo de estrellas **60° en sentido contrario**, actualizar color de sombras/blurs/glows, nombre e información; planetas laterales = anterior y siguiente en la secuencia.
  - *Hamburguesa que se abre* **[V17]:** ver 7.2.
- **Scroll en prototipos (Figma)** **[V21]:**
  - Horizontal (filtros): selecciona los items → auto layout horizontal con **20 px**; Cmd + arrastrar el contenedor para dejarlo del ancho del móvil; activar *Clip content*; en Prototype → Overflow = **Horizontal scrolling**.
  - Vertical (recetas): frame de iPhone mini **375×812**; cajas de recetas en auto layout con *Clip content*; contenedor recortado alineado con el fondo del frame; Overflow = **Vertical scrolling**; la navegación inferior queda **fuera** del contenedor (fija).
- **Microinteracciones de navegación:** ver 3.1.

## 6.4 Web 3D animada sin código (Figma → Dora) **[V18]**

1. Plugin "Figma to Dora" → copiar capas al portapapeles → pegar en dora.run (cuenta gratuita).
2. Frame **MacBook 16"**; igualar la altura del frame al de Figma (en el ejemplo **5772 px**). Si tarda, deseleccionar el frame mientras procesa.
3. Corregir elementos que se vean raros (mover, borrar o recrear en Dora).
4. Modelos 3D: **Sketchfab** (buscar, filtrar descargables + animados + gratis); descarga en **.glb**.
5. Widget 3D desde la barra superior; cámara por defecto (rueda = zoom, clic izquierdo arrastrando = rotar, clic derecho arrastrando = mover).
6. Responsive: ancho del widget **100 viewport width**.
7. Animación por scroll: conectar el widget al *viewport top*; en el panel de *keyframes*, seleccionar la cámara por defecto y añadir keyframes en las posiciones **0, 32, 88, 120, 170, 235, 280 y 310**, ajustando valores en cada uno (cambios incrementales = animación fluida).
8. Añadir **constraints** a los elementos para que el sitio se adapte a distintos tamaños (Dora aún tiene límites de responsive).
9. Publicar.
- Estilo del ejemplo: sitio "Sea Turtles" azul intenso, titular gigante blanco sans, tortuga 3D, botón verde menta redondeado.

## 6.5 Barras y componentes animados en Figma

- Ver 3.1 (barra con agujero **[V22]**) y la tabla de 6.3.
- **Carrusel** y **planetas**: ver 6.3.

## 6.6 Cuándo usar cada nivel de movimiento

- Web de producto o marca premium: 3D + scroll + transiciones fluidas (V9, V13, V17).
- App funcional: **microinteracciones** discretas (tap feedback, cambio de tab, fade/slide), no espectáculo (V7).
- En ambos casos: el movimiento debe **reforzar la comprensión o la jerarquía**, nunca competir con el CTA. "Si no tienes lo básico, ninguna microinteracción te salva." **[V7]**
---

# PARTE 7 — Recetas completas con medidas

> Tres diseños construidos paso a paso en los videos. Úsalos como **plantillas de sistema**: cambia contenido, marca y colores, pero conserva la lógica de capas, espaciado y radios.

---

## 7.1 Landing page desktop "Pride" (streaming de música) — de un brief simple a una homepage moderna **[V16]**

### Brief y decisiones previas
- **Brief:** landing de una empresa ficticia de streaming musical **sin anuncios**, con millones de canciones, web por ahora y opción de pre-descargar la versión móvil. **Objetivo:** convertir visitantes en **registros** para la plataforma gratuita.
- **Audiencia:** adultos jóvenes de **16 a 26**, hombres y mujeres, dance/hip-hop/rock/R&B, mayoría en **desktop**, cómodos con tecnología.
- **Decisiones que de ahí se derivan:**
  - **Tema oscuro** (popular en ese grupo y más cómodo de noche, cuando son más activos), fondo **azul oscuro/negro** ("primary dark").
  - **Rojo primario** en **todos los CTAs** (energía y poder); **rosa y azul** secundarios para personalidad y vibrancia.
  - Colores elegidos **experimentando combinaciones y comprobando legibilidad y accesibilidad**.
  - **Tipografía grande, audaz y limpia** (Inter) pensada para esa audiencia (en otros públicos puede no ser apropiada).
  - Contenido "fresco" en la home: las tendencias de la semana mantienen vivo el sitio.

### Sistema de estilos (antes de diseñar)
1. **Plantilla de color:** definir uso de cada color; incluir **transparentes y degradados**.
2. **Color styles:** objeto con el color → icono de cuatro puntos junto a *Fill* → "+" → nombre → *Create style*. Editar con el icono "edit style". **Detach style** solo para excepciones.
3. **Text styles:** H1–H4 (nombres estándar) + 3 tamaños de párrafo + 3 UI labels (semibold, medium, regular); interlineado en %; letter-spacing sin tocar.
4. **Imágenes:** biblioteca premium (Envato) con licencia, o gratuitas (Unsplash, Pexels). **Solo imágenes con derechos de uso.**

### Frame y grid
- Frame **1920×1080**.
- Grid: **4 columnas**, tipo *stretch*, **margen 200 px**, **gutter 30 px**.
- Duplicar el frame y agrandarlo para continuar bajando por la página; fondo del frame = color principal (negro).

### Navegación flotante
1. Logo + links con el estilo **UI label**; copiar el primero para crear los demás (Option+Shift+arrastrar en Mac, o Cmd+C / Cmd+V).
2. **Sign up** como botón: *auto layout* (Shift+A) + relleno + padding horizontal/vertical + **radio 16 px**.
3. **Login + Sign up:** auto layout con **24 px** horizontal entre ellos.
4. **Resto de links:** auto layout con **48 px** de gap.
5. **Logo + los dos auto layouts:** otro auto layout con **386 px** de gap.
6. **Contenedor de la navegación:** auto layout con relleno y trazo **transparentes** (estilos), padding, alineado con la grid, **radio 24 px**, a **24 px del borde superior**.
7. Al final: **background blur** sobre la navegación para el acabado.

### Hero
- Titular (H1) + párrafo + CTA, con los estilos ya creados.
- **Párrafos en gris oscuro** para dar mejor contraste con los titulares (también en el hero).
- **CTA:** auto layout, **padding 60 px horizontal × 22 px vertical**, relleno rojo primario, **radio 16 px**.
- **Fondo de luz:** rectángulo con **degradado angular** (rosa + azul secundarios), ligera rotación, **layer blur ≈ 190** (ajustar posición y opacidad).
- **Imagen:** quitar el fondo (Photoshop o Erase.bg), **voltearla horizontalmente** para que el **titular sea el foco**; un rectángulo con **layer blur** para que la imagen se disuelva.
- Titular centrado y alineado con la grid.

### Sección 2 — "The Hottest Tracks of the Week: Only on Pride" (3 tendencias)
- *Por qué:* mostrar las 3 pistas top de la semana mantiene el contenido fresco, invita a explorar y destaca lo popular.
- **Título H2** + párrafo; **auto layout con 32 px vertical** entre ellos.
- **3 imágenes de 300×420 px** (recortar con Cmd+arrastrar o doble clic y usando los 8 manejadores).
- **Icono de play** con **posición absoluta** (en auto layout no se puede centrar de otra forma).
- Textos: título **H3 blanco**; artista en párrafo medio **gris oscuro**; oyentes en **UI label regular gris** con icono (padding **8**, fondo transparente, radio **25**).
- **Tarjeta (glass):** auto layout con **padding 70 (arriba/abajo) y 60 (izq./der.)**, fondo transparente, **radio 24 px**, trazo transparente, **background blur 33**.
- Copiar la tarjeta dos veces; imágenes con *Paste to replace*.
- Las 3 tarjetas en auto layout con **space between** (espaciado dinámico) y ancho alineado a la grid.
- **Tarjeta central** con **más padding inferior** y **relleno distinto** para destacarla; alineación superior → **centrada**.
- **80 px vertical** entre bloque de texto y tarjetas.
- **Copiar el background blur del hero** y ajustar posición y color.

### Sección 3 — Géneros (carrusel)
- Copiar título y párrafo; cambiar alineación y copia; frame alineado a la grid.
- **Flechas:** elipse **55×55**, **sin relleno, trazo gris oscuro de 2,2 px**; auto layout con el icono de flecha por **posición absoluta**; duplicar y rotar; las dos flechas en auto layout con **24 px**; **diferenciar color** para que se vea cuál es clicable.
- Todo en auto layout con **space between**.
- **4 imágenes de 358×490 px** (arreglar medidas decimales como 490,48 arrastrando 1 px o con el valor de *nudge*).
- Cada imagen en un **frame** (clic derecho → *Frame selection*) con **título de la biblioteca**, **número de canciones** e **icono de música**.
- **Fondo difuminado para legibilidad:** *Clip content* en el frame; color **tomado de la imagen** + **layer blur** con opacidad ajustada.
- **Botón de play ligeramente por encima del centro**; copiar a los otros frames.
- Tarjetas en auto layout con **space between**; las tres últimas con **radio 24 px**.
- **Reflejo/sombra:** copia de la imagen debajo, **blur 49**, auto layout entre sombra y frame; igualar **luminosidad** ajustando opacidad.

### Sección 4 — Trending artists
- **5 imágenes de artistas** convertidas en **círculos de 200×200 px**; junto a cada nombre: **número de canciones** y un **enlace "Explore"**.
- **Jerarquía:** nombre ligeramente mayor (lo más importante); nº de canciones en gris; "Explore" **un poco más prominente** para animar a explorar.
- **Padding 32 (horizontal) × 40 (vertical)**; relleno y trazo **transparentes**.
- **Sombra** en la foto con el **color tomado de la propia foto** (cuentagotas), ajustada para que se note sin abrumar.
- Duplicar tarjetas; copiar el *background blur* de la sección 2.
- **Bloquear** la capa de fondo mientras se trabaja (candado) y desbloquear después.
- Auto layout con **space between** para el grupo.
- **Ritmo:** la **2.ª y 4.ª tarjeta con 80 px de padding superior** (zigzag).
- Sección entera (excepto el blur) en auto layout con **80 px** de espaciado.
- **CTA final:** "**See all artists (N)**" con **contador dinámico** → transparencia, expectativa clara, sensación de abundancia y curiosidad.

### Sección 5 — Artista destacado (spotlight)
- Foto del artista **sin fondo** (rostro de la plataforma, ya usado en el hero); reutiliza el layout de título y párrafo; texto con datos curiosos y **exclusividad** en la plataforma.
- **Lista de 6 canciones:** cada una es un mini-feature con **portada, título, artista y duración**.
  - Textos en auto layout con **8 px**.
  - **Portadas cuadradas de 80×80 px**, esquinas redondeadas; un frame recortado duplicado para no recortar cada imagen.
  - Botón play escalado; **24 px** entre elementos; auto layout con **space between**.
- **Tarjeta glass** que envuelve todo: auto layout con **40 px** de espaciado, **padding 40 (laterales) × 60 (arriba/abajo)**, fondo y trazo transparentes, **radio 24 px**, **background blur 48**.
- Experimentar con **degradado en el blur** hasta lograr el equilibrio.

### Sección 6 — Newsletter "Don't miss a beat"
- **Copy:** título que atrapa + descripción con el **beneficio** de suscribirse; "concisa, clara y centrada en el beneficio".
- Título + descripción en auto layout con **32 px**; *fill container*; ancho **618 px** (alineado a la grid).
- **Imagen de auriculares** sin elementos innecesarios, fondo transparente, proporción bloqueada, ancho **576 px**, a la derecha del texto.
- **Campo de email** + **botón de envío** (copiando el fondo del botón de play y cambiando el icono por *send*); auto layout con **24 px** entre ellos; ese grupo + texto con **56 px**.
- Otra capa de auto layout con **padding 138 (horizontal) × 40 (vertical)**; relleno **degradado lineal sutil**; dirección **horizontal**; **radio 32 px**; *space between*.
- La imagen **sobresale ligeramente** del contenedor con posición absoluta.

### Footer
- Copiar logo y botón *Sign up* de la navegación.
- **3 columnas** (Get started · Account · Pride): títulos en **UI label gris oscuro**; items en **gris más claro** para visibilidad y clic.
- Descripción breve de la marca + **redes sociales** + **línea divisoria**.
- Fila legal: copyright, privacidad y detalles legales, alineados.
- Auto layout entre la segunda y la última sección; **ajustar el divisor** al ancho de la última fila.
- Revisar espaciado entre secciones y alineación.

### Qué se ve en los fotogramas
Fondo negro-vino con neón rosa/azul, hero con foto de una artista de pelo corto y luces de neón, tarjetas glass con borde fino, tipografía blanca grande, botones rojos.

---

## 7.2 Web "Crown Burger" (hamburguesa 3D con scroll animado, sin plugins) **[V17]**

### Preparación (tipografía, color, iconos, imágenes)
- **Tipografías:** Oswald (titulares, MAYÚSCULAS) + Inter (cuerpo). Escala: ver 2.4.
- **Paleta:** negro puro de fondo (sensación de lujo); **gris neutro** para bordes/contornos; **gris claro** para copy y etiquetas; **rojo intenso** para botones principales; **dos cremas** (fondo de botón y titulares); complementarios: **verde claro** (destacar features), **rojo claro** (acentos), **amarillo pastel** y **amarillo más suave**, **rosa claro**, **naranja claro suave**; **naranja vivo** para estrellas.
- **Iconos:** Phosphor Icons (estilo *filled*, 24 px) → copiar al portapapeles → pegar en Figma.
- **Imagen:** hamburguesa con **capas separadas** (pan, carne, lechuga, tomate…). Si no está separada, separarla en Photoshop.
- **Crear text styles y color styles** (icono de cuatro puntos → "+" → nombre).

### Pantalla 1 (frame MacBook 16", altura 992 px)
- Fondo negro; "THIS WEEK'S FAVOURITE" (heading medium, gris claro) sobre "CROWN BURGER" (Heading XL, **crema**), y una **propuesta de valor corta** ("A premium burger that delivers all the flavour you crave. Made with healthier ingredients you can trust.").
- Auto layout (Shift+A): **12 px** entre titular y párrafo.
- **Nav:** items en *body medium* gris claro; izquierda: Order, Find restaurant, Offers; derecha: Menu, Delivery, More; **54 px** entre items; logo **centrado** (los dos lados con el **mismo ancho**).
- **Logo custom "BKG":** Oswald 18 px semibold, línea redondeada, icono de fuego en rojo; auto layout con padding y **radio 16 px**.
- **Botones:** *Sign up* — relleno rojo, texto crema, **padding 24×12**, **radio 50 px**; *Carrito* — relleno crema con icono, **24 px** entre icono y texto.
- Titular y texto algo más arriba para más "aire"; un pequeño **"spark"** gráfico para personalidad.
- **Hamburguesa:** arrastrar al frame; **drop shadow suave** a cada capa; más espacio entre capas ("abierta pero no aplastada"); agrupar solo para centrar y **desagrupar**; **efecto de luz/brillo** encima.
- **Barra de scroll decorativa:** rectángulo **8×660** crema al **14–18 %** de opacidad, a **8 px** del borde; barra interior **4×218**, redondeada, crema.

### Pantalla 2
- Mismo elemento en ambos frames; título ligeramente movido y con menos opacidad.
- **Zona táctil:** frame artificial; en *Prototype*: trigger **On drag**, **Smart Animate**, **Ease in and out**, **800 ms**; segunda zona en la mitad superior con los mismos ajustes.
- **Scroll horizontal:** barra interior centrada para sugerir tres secciones.
- **Hamburguesa abierta:** capas separadas verticalmente con buen espacio, ligeramente más grande, centrada verticalmente; **shine** movido arriba y al costado.
- **Base:** elipse **620×62**, **13 %** de opacidad, enviada atrás y centrada, más sombra; en el frame 1 la copia a opacidad 0 y más pequeña (aparece con *fade + scale*).
- **Decoración:** tomate y albahaca alrededor, volteados y con tamaños variados para **romper la simetría**; algunos con **blur** para profundidad; en el frame 1 **rotados, más lejos y a opacidad 0**.
- **Pills de ingredientes** ("Organic sesame seed bun", etc.): auto layout; **radio 55 px**; relleno crema como **degradado lineal al 16 %**; trazo degradado suave; **padding 16** en todos los lados; **icono en naranja claro**; texto en crema; la del medio en *body LG medium*; duplicar a la derecha y alinear al centro; en el frame 1 **más pequeñas y a 0 %** (fade + scale).

### Pantalla 3
- Hamburguesa **de regreso a su posición apilada** y desplazada a la **esquina** para dar espacio al contenido; pills más pequeñas y a 0 %.
- **Zona de arrastre** que lleva a la pantalla 3 (mismos ajustes). Flecha atrás hacia la 2.
- **Contenido:** título "TRY THE CROWN BURGER TODAY" (ancho **482 px**, interlineado **123 %**, crema); copy; **5 estrellas en naranja vivo** + "5.0 (3,210 reviews)"; **precio grande "$16"** y calorías "2210 kJ / 528.20 kcal"; botones "Add to basket" (crema) y "Order now" (rojo); bloque con **trazo suave** (gris oscuro para más contraste) y espaciado extra.
- Entrada del contenido: desde la pantalla 2, **más pequeño y a 0 %**, para que aparezca con fade.
- Hojas decorativas: rotadas ligeramente, hacia los bordes y **0 %** en la pantalla final; **luz** reubicada directamente sobre la hamburguesa.

### Qué se ve en los fotogramas
Fondo negro, titulares blancos en Oswald mayúsculas, hamburguesa fotorrealista, pills de vidrio con borde fino, botones rojo y crema tipo píldora.

---

## 7.3 App móvil de meditación con imágenes de IA **[V15]**

### Preparación
- Figma: **3 frames de iPhone 14** renombrados: **Splash**, **Home**, **Meditation**.
- Referencias en Pinterest/Google (atardeceres de naranjas/morados suaves).

### Imágenes con IA
1. Subir la imagen de referencia a Midjourney (vía Discord), copiar la **URL de la imagen** y pegarla **antes** del prompt.
2. Prompt corto y claro del estilo deseado (ej. "simple animated nature sunset, beautiful landscape").
3. **Aspect ratio** (por defecto 1:1): **3:2** para la imagen de la home; **2:3** (vertical) para el splash.
4. Itera (si no gusta, más específico), elige una y haz **upscale**.
5. **Mejora de calidad:** modelo de escalado en replicate.com (el video lo menciona como "Nightmare AI"), escala **2**.
6. Llevar a Figma; usar el **cuentagotas** para que el color del frame coincida con el de la imagen (transición sin cortes).

### Splash
Nombre de la app, **tagline** (frase breve que represente el mensaje de marca) y **logo** (flor de loto); la imagen vertical al fondo.

### Home
- Título/introducción (texto copiado y reescrito del splash).
- **Barra de búsqueda:** icono de **lupa** (Google Icons / Heroicons), auto layout con relleno y trazo; elementos internos atenuados para que se lea como inactivo (placeholder).
- **Categorías:** 5 iconos (Calmness, Clarity, Health, Happiness, Fertility); cada uno en auto layout con **padding 10 px** y fondo suave **tomado de la barra de búsqueda** (cuentagotas), **radio 8 px**; duplicar 4 veces y usar *Paste to replace*; color un poco menos vibrante; nombre debajo con **4 px** de espaciado y **opacidad 80 %**; auto layout general; título + fila con **12 px**.
- **Mindfulness sessions:** tarjetas con imagen generada + dos líneas de texto; duplicar y reescribir; generar más imágenes en Midjourney.
- **Navegación inferior de 4 iconos:** el **activo al 100 %**, los **inactivos al 60 %**; subir un poco el contenido para dejar espacio.

### Pantalla de reproducción
- Misma navegación (el segundo icono activo); texto de la sesión.
- **Waveform:** dibujar **4 barras de distinta altura**, agrupar en auto layout y duplicar hasta simular una pista completa; **cambiar el color** de las barras ya reproducidas para mostrar el progreso.
- **Tiempo actual** al inicio y **duración total** al final de la waveform.
- **Controles de reproducción** (iconos de Google Icons).
- **Status bar** arriba.

### Qué se ve en los fotogramas
Tema oscuro azul/morado profundo, degradado de atardecer naranja → morado en las imágenes, iconos de línea blancos sobre cuadros redondeados morados semitransparentes.
---

# PARTE 8 — Herramientas

## 8.1 Figma: trucos de flujo de trabajo **[V14]**

| # | Truco | Cómo |
|---|---|---|
| 1 | **Delete & Heal** | Seleccionar un punto de un path y pulsar **Shift + Delete**: se elimina y Figma "cura" y suaviza la curva (también con varios puntos) |
| 2 | **Seleccionar por propiedades** | Seleccionar un elemento → *Edit* → *Select all with…* → elegir la propiedad (fill, texto, etc.) |
| 3 | **Smart selection** | Al seleccionar varios objetos aparece un icono de grid para ordenarlos y ajustar el espaciado |
| 4 | **Nudge** | Flechas = 1 px; Shift + flechas = 10 px; configurable en *Preferences → Nudge amount* (p. ej. 0,5 o 0,1 px) |
| 5 | **Imágenes como estilos** | Icono de cuatro puntos junto a *Fill* → "+" → nombre (p. ej. "Lake") → *Create style*; aplicable a cualquier forma o texto |
| 6 | **Herramienta Arc** | Handle de inicio, *sweep* (amplitud) y *ratio* (convierte un círculo en anillo) |
| 7 | **Múltiples fills** | "+" junto a *Fill* y degradado oscuro cerca del texto sobre una imagen para mejorar legibilidad, sin capas extra |
| 8 | **Copy / Paste properties** | Clic derecho → copiar propiedades y pegarlas en otro objeto (color, trazo, grosor) |
| 9 | **Ignorar Auto layout** | Mantener **Espacio** mientras se mueve un elemento dentro de un frame auto layout |
| 10 | **Calculadora integrada** | En campos numéricos escribir "+50", paréntesis y porcentajes |

## 8.2 Figma: otros procedimientos recurrentes

- **Auto layout:** Shift + A. *Space between* para espaciado dinámico; **posición absoluta** para superponer; *fill container* y *hug content* según el caso. **[V16][V17]**
- **Recorte de imágenes:** Cmd + arrastrar la imagen, o doble clic y usar los 8 manejadores azules. **[V16]**
- **Reemplazar imagen:** copiar la imagen, seleccionar la destino, clic derecho → *Paste to replace*. **[V16]**
- **Frame selection** sobre una imagen para añadir contenido encima. **[V16]**
- **Bloquear capas** de fondo mientras se trabaja; **nombrar capas** (plugins autoname / rename it). **[V16]**
- **Combine as variants** para crear estados de componentes y animarlos con Smart Animate. **[V22]**
- **Cuentagotas** para igualar colores entre imagen y fondo/sombra/tarjeta. **[V15][V16]**
- **Figma Mirror** para probar en dispositivo real. **[V7]**
- **Plugins/servicios de apoyo mencionados:** Figma to Dora (web 3D sin código), Sketchfab (.glb), Erase.bg / remove.bg (quitar fondos), Midjourney, un modelo de upscaling en replicate.com, Google Icons, Heroicons, Phosphor Icons. **[V18][V15][V16][V17]**

## 8.3 Midjourney para diseño de interfaces **[V15][V19]**

- Sirve para salir de las imágenes de stock y dar un toque único; en los tutoriales se usa para las imágenes de la home, el splash y las pistas de meditación, y para generar planetas en el tutorial de rotación.
- **Flujo:** referencia visual → subir imagen y copiar su URL → pegarla antes del prompt → prompt claro + `--ar` → iterar → *upscale* → mejorar con un modelo de upscaling → llevar a Figma y ajustar color de fondo con cuentagotas.
- **Relaciones de aspecto:** 1:1 por defecto; 3:2 (horizontal, home); 2:3 (vertical, splash).

---

# ANEXO A — Fuentes (los 22 videos del canal UXPeak)

| Código | ID | Título (inglés) | Duración | Tema principal |
|---|---|---|---|---|
| V1 | U7jTCgIWS4w | The INSANE Gap Between Average and World-Class UI/UX Design | 15:32 | Lista de restaurantes y filtros por nivel junior→staff |
| V2 | GGg61sdEjeI | This UI/UX Redesign Will Teach You More Than 100 Tutorials Combined | 13:32 | Ficha de producto móvil: 15 errores + mejoras |
| V3 | 2TlIg3VokY8 | The UX Psychology Behind Apps People Can't Stop Using | 11:34 | 6 principios de psicología |
| V4 | zr37ibqXl1U | Top 3 UX/UI Redesigns That Make You Design Like a Pro | 14:24 | 3 pruebas A/B: paywall, ride-hailing, reserva |
| V5 | oYskl2ZBoBc | Ecommerce Page Redesign: UX/UI Tips to 3.5x Conversion | 8:22 | Ficha de producto desktop |
| V6 | Xzh8xjimmp8 | Top 5 Advanced UX/UI Design Tips and Tricks (Part 3) | 10:12 | Personalización, búsqueda, tracking, categorías, input |
| V7 | wLJ40GV2XEc | Top UI/UX Design Tips – How to Design a Great Bottom Mobile Navigation Bar | 23:46 | Bottom navigation |
| V8 | YlN28RNChl0 | This Video Will Take You From Junior to Senior UX/UI Designer | 16:42 | Sueño, transferencias, monto/moneda, onboarding |
| V9 | Dn8vQGO4RoE | Top 7 Interactive Web Designs That Deserve an Award | 9:33 | Showcase de webs interactivas |
| V10 | gG4urkinFQI | Top 5 UX/UI Design Tips and Tricks, Part 2 | 7:01 | Layouts creativos, interaction cost, pulgar, empty states, cues |
| V11 | 8pMUkEbAM7g | Top 5 UX/UI Design Tips and Tricks, Part 1 | 7:01 | Jerarquía, sombras, imágenes de producto |
| V12 | 03Xw8UyC6uo | The Shortest UX/UI Design Course | 6:41 | Proceso de Design Thinking |
| V13 | BZ0QER_0ZWI | UI Design Trends Everyone Is Talking About | 5:05 | Tendencias web 2023 |
| V14 | GFYc5ZT-vFI | 10 Game-Changing Figma Tips & Tricks | 5:57 | Trucos de Figma |
| V15 | cJmbncvBYJM | How to Use AI to Create Stunning Designs – Midjourney Tutorial | 14:35 | App de meditación con IA |
| V16 | SIoOS6tFw1Y | UX/UI Design Tutorial in Figma – Design Modern Website from Scratch | 56:30 | Landing "Pride" |
| V17 | _kUq8p94NnU | 3D Animated Hamburger Website Figma Tutorial – Smart Animate Scroll Effect | 1:07:40 | Web "Crown Burger" |
| V18 | 5cqpf1rdeFc | Create a 3D Animated Website with Figma & Dora – No Code Required | 6:47 | Web 3D con Dora |
| V19 | J6DjxHXXZGw | 3D Interactive Animation With a Rotating Effect – Figma Prototyping Tutorial | 6:02 | Transición de planetas |
| V20 | xgk5N4rCJIw | 3D Carousel in Figma Using Smart Animate | 7:59 | Carrusel 3D de smoothies |
| V21 | 6lSvKk7lTl0 | Horizontal and Vertical Scroll in Figma – Quick Prototyping Tutorial | 4:25 | Scroll en prototipos |
| V22 | rI4A7whqvgo | Animated Navigation Bar in Figma – Prototyping Tutorial | 11:45 | Barra de navegación con "agujero" |

Enlace al canal: https://www.youtube.com/@uxpeak (existe además 1 Short público —"Next-Level Burger Website Animation Made in Figma"— que **no** se incluyó).

---


## Fuentes de sistemas de diseño y licencias

Estas fuentes se citan con **[M3]**, **[GOV]** y **[USWDS]**. Los textos son traducciones y adaptaciones; las imágenes de Material 3 se redimensionaron y convirtieron a JPG.

| Código | Fuente | Licencia y atribución |
|---|---|---|
| [M3] | Material Design 3, Google — https://m3.material.io (Typography, Color roles, Elevation, Grids & spacing, Accessibility, Content design, y las guías de Buttons, Text fields, Navigation bar, Cards, Dialogs, Lists y Snackbar) | Contenido, guías e imágenes bajo **CC BY 4.0** (https://creativecommons.org/licenses/by/4.0/) o Apache 2.0. © Google. Cambios: traducción al español, resumen y redimensionado de imágenes. |
| [GOV] | GOV.UK Design System — https://design-system.service.gov.uk (Text input, Error message, Button, Radios, Question pages, Validation, Layout) | Documentación © Crown copyright bajo la **Open Government Licence v3.0** (https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/). *Contains public sector information licensed under the Open Government Licence v3.0.* Cambios: traducción y adaptación al español. |
| [USWDS] | U.S. Web Design System — https://designsystem.digital.gov (Typography, Spacing units, Color) | Dominio público (**CC0 1.0**); se cita por trazabilidad. |

Archivo de imágenes: `Guia-de-diseno-UI-UX-imagenes/` (68 imágenes de Material 3, nombradas `<tema>-<nn>-<hacer|no|cuidado>.jpg`).

# ANEXO B — Checklist de revisión antes de entregar un diseño

**Objetivo y usuario**
- [ ] ¿Está claro el objetivo de la pantalla y su **acción principal**? ¿Hay un solo CTA primario?
- [ ] ¿Hay supuestos de audiencia escritos y coherentes con las decisiones (color, tipografía, densidad)?
- [ ] ¿La pregunta que se hace el usuario al ver la pantalla es **fácil de responder con un "sí"**? (5.12)

**Jerarquía y estructura**
- [ ] ¿Se distingue qué se lee primero, segundo y tercero? ¿El **valor** pesa más que la **etiqueta**?
- [ ] ¿Todo está en la **grid** con márgenes consistentes (ej. 24 px móvil; 200 px / 4 columnas desktop)?
- [ ] ¿El espaciado agrupa por relación (8 / 12 / 24 / 32 / 80 según nivel) y no hay aire sin sentido?
- [ ] ¿Un **solo lenguaje de forma** (mismos radios en toda la pantalla)?

**Tipografía y color**
- [ ] ¿Una o dos familias, con interlineado en % (titulares 110–130 %, párrafos 140–170 %)?
- [ ] ¿Titular que "destaca sin gritar" y párrafo con menos contraste y más interlineado?
- [ ] ¿Paleta suave o intencional, un solo **color de acción**, neutros para navegación?
- [ ] ¿Contraste **≥ 3:1** en iconos y controles; texto legible sobre imágenes (degradado o contenedor)?
- [ ] ¿Sombras suaves y tintadas, no grises duros? ¿Divisores suaves?

**Imágenes e iconos**
- [ ] ¿Imágenes consistentes (fondo, luz, estilo) y que muestran **lo que se compra**?
- [ ] ¿Iconos de un solo estilo y complejidad; con contenedor y outline si van sobre imagen?
- [ ] ¿La imagen no depende de que sea oscura/clara para que los controles se vean?

**Componentes y flujos**
- [ ] ¿Filtros y orden **visibles**, con conteo de resultados y CTA dinámico ("Show 41 homes")?
- [ ] ¿Método de entrada adecuado (selección > texto; slider/wheel casual; teclado numérico preciso)?
- [ ] ¿Valores por defecto inteligentes y progreso que **no empieza en 0**?
- [ ] ¿Precio único (no rango), total visible (en el botón), y objeción principal respondida (cancelación, garantía)?
- [ ] ¿Rating junto al título; prueba social con números específicos; badges cortos?
- [ ] ¿Estados vacíos, de error y de carga diseñados, con acción clara?
- [ ] ¿Navegación inferior con 3–5 pestañas, 24 px de icono, etiquetas 10–12 px de una línea, **objetivo ≥ 44×44**, estado activo con **≥ 2 cambios**, separación del contenido y respeto del home indicator?
- [ ] ¿Acciones principales al alcance del pulgar?

**Movimiento**
- [ ] ¿Las animaciones usan los mismos elementos entre frames (sin agrupar), con duración 600–1000 ms y easing suave?
- [ ] ¿El movimiento ayuda a comprender y no compite con el CTA?

**Sistema**
- [ ] ¿Text styles y color styles creados y aplicados? ¿Capas con nombre y auto layout en todo?
- [ ] ¿Probado en 2–3 anchos y, si es móvil, en un dispositivo real?
**Accesibilidad y formularios [M3][GOV][USWDS]**
- [ ] ¿Contraste 4,5:1 en texto normal y 3:1 en texto grande, iconos y bordes de controles? ¿El color nunca es la única señal?
- [ ] ¿Objetivos táctiles de 48×48 (mínimo 44×44) con 8 px de separación?
- [ ] ¿Cuerpo de texto ≥ 16 px, interlineado ~1,5 en cuerpo y ~1,2 en títulos, líneas de 45–90 caracteres (≤ 75 en formularios)?
- [ ] ¿Espaciado solo con valores de la escala de 8 px?
- [ ] ¿Cada campo con etiqueta visible encima (sin placeholder como etiqueta), "(opcional)" en lugar de asteriscos, ancho según el dato?
- [ ] ¿Validación al enviar, sin borrar lo escrito, con resumen de errores arriba y mensaje junto al campo según 3.13?
- [ ] ¿Diálogos solo para decisiones críticas, con título-pregunta, cancelar a la izquierda y botón que dice lo que hace?
- [ ] ¿Barra inferior con 3–5 destinos con etiqueta, icono relleno en el activo, sin multicolor, y riel lateral en escritorio?


---

# ANEXO C — Límites y datos no verificados

1. **Cifras de impacto** (conversión "3,5×", "2 % → 7 %", "22 % → 48 %", estudios de las mermeladas con 3 % vs 30 %, "70–90 % no cambian los valores por defecto", "+2.000 %" en muestras, "pérdida pesa el doble") son **afirmaciones de los presentadores**; no se verificaron de forma independiente. Úsalas como explicación del mecanismo, no como dato citable.
2. Las **tres pruebas A/B** del video V4 se presentan como casos ilustrativos; no se aportan datos de las pruebas.
3. En el video de **sitios premiados (V9)** los nombres de los sitios vienen de subtítulos automáticos; solo **Virgin Galactic** y **Apple AirPods Pro 2** se confirmaron con imagen.
4. El video de **tendencias (V13)** es de 2023: úsalo como catálogo de patrones, no como estado actual de la moda.
5. Los **valores en píxeles** son los que aparecen en los videos y sirven como punto de partida; los propios presentadores advierten que son "guías, no reglas rígidas" (V7). Adáptalos al sistema de diseño y dispositivos del proyecto.
6. Las **medidas de iPhone** (393 px) y Android (412 px) están en un fotograma del video V7; no se validaron contra la documentación oficial de Apple/Google.
7. Se **excluyeron** las promociones, descuentos, patrocinios (bibliotecas de referencias, el curso, el Playbook, Patreon) por no ser contenido de diseño.
8. Los videos son de un solo canal y de un solo equipo editorial: representan **su** criterio. Contrasta con el sistema de diseño y las guías de plataforma del proyecto (Material, Apple HIG) cuando existan.
9. **No incluido:** el PDF "UXPeak Playbook" que ya estaba en la carpeta, y el Short "Next-Level Burger Website Animation Made in Figma".
10. En el apartado 5.17 y en algunos juicios de criterio ("Nota de criterio") se añadieron aclaraciones de uso responsable que **no** provienen de los videos; están señaladas como tales.
11. **Resolución de choques entre fuentes** (criterio pBravoT): manda la regla de accesibilidad y la del sistema de diseño profesional **[M3][GOV][USWDS]** sobre la del video cuando chocan, salvo que `DESIGN.md` documente una razón del proyecto.
    - **Objetivos táctiles:** 48×48 (M3) sobre 44×44 (V7); 44×44 solo como mínimo absoluto o en iOS.
    - **Etiquetas en la navegación inferior:** siempre con etiqueta (M3) salvo justificación en DESIGN.md (V7 permitía solo iconos para público joven).
    - **Valores por defecto (5.1) vs. "no preseleccionar radios" (GOV):** preseleccionar solo valores seguros, comunes, visibles y editables; nunca en datos personales, consentimiento, elegibilidad, declaraciones legales o costos.
    - **Sliders (4.17, 3.3) vs. "evitar sliders" (GOV):** si usas slider, ofrece siempre otra forma de ingresar el valor (campo o botones).
    - **Barra de progreso de pasos (3.9b, 5.2) vs. "probar primero sin indicador" (GOV):** en formularios de servicio, empieza sin indicador o con uno simple ("Paso 2 de 4"); el progreso inicial (5.2) aplica a onboarding de producto.
12. Las imágenes de Material 3 muestran el estilo visual de Google (formas, color dinámico): tómalas como ejemplos del **principio**, no como estética a copiar. La estética del proyecto la define `DESIGN.md`.
