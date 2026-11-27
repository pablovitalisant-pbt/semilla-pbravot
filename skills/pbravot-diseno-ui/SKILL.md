---
name: pbravot-diseno-ui
description: Usar SIEMPRE antes de diseñar, construir, revisar o corregir cualquier UI o parte de una UI (pantalla, sección, landing, componente, formulario, estados vacío/cargando/error, textos de interfaz, colores, tipografía, espaciado, animación). Aplica las guías de diseño de ~/.claude/diseno y el protocolo PBRAVOT-DISENO.md.
---

# Diseño de UI — Método pBravoT

Protocolo completo: `~/.claude/PBRAVOT-DISENO.md`. Este skill es el recordatorio operativo.

## Antes de diseñar o escribir UI

1. Lee `DESIGN.md` del repo (dirección visual, tokens, mapa de pantallas, reglas del proyecto).
   Si el repo tiene UI y no tiene `DESIGN.md`, avísalo: falta el slice de diseño (PBRAVOT-DISENO.md §7).
2. Lee `~/.claude/diseno/INDICE.md`, sección "Que guia manda en cada tema": para cada tema del trabajo
   lee PRIMERO su guía principal y luego las demás como complemento; si se contradicen, manda la
   principal del tema (anótalo en el contrato). Con sus índices abre solo lo que aplica:
   - Guías `.md`: su `<slug>.indice.md` da la línea de cada sección.
   - Guías en PDF (carpeta `<slug>/`): busca el tema en `texto.md` y mira las imágenes `paginas/p-NNN.jpg`
     de esas páginas (los ejemplos bien/mal son visuales).
3. Si `~/.claude/diseno/INDICE.md` no existe: dilo ("guías de diseño no instaladas") y sigue con
   DESIGN.md y PBRAVOT-DISENO.md. Nunca digas que leíste algo que no leíste.

## Al diseñar

- Componentes del registry primero (shadcn/ui → ReUI / Origin UI / Kibo UI → Magic UI solo marketing),
  instalados con `npx shadcn@latest add`, adaptados a los tokens.
- Cero colores, fuentes o radios en duro fuera del archivo de tokens.
- Diseña los 5 estados: vacío, cargando, error, éxito, sin permiso. Textos reales.
- Una acción principal por pantalla; móvil (~390 px) y escritorio (≥1280 px).
- Respeta las reglas anti-slop de PBRAVOT-DISENO.md §5.

## Al entregar

- Cita las reglas aplicadas: `[Guía 2.3 Espaciado]`, `[Guía 4.3 Ficha de producto]`, `[Guía 3.13 Mensajes de error]`.
- Pega el checklist del Anexo B de la guía de diseño de la semilla, punto por punto (cumple / no aplica / no cumple + por qué).
- Mira las imágenes de ejemplo de las secciones que aplicas (`Guia-de-diseno-UI-UX-imagenes/`): son casos reales "Hacer / No hacer" de Material 3.
- Si dos reglas chocan, aplica el Anexo C.11 de la guía.
- No cites como hechos las cifras de conversión de las guías (Anexo C).
