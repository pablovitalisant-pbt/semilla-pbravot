---
name: pbravot-diseno-ui
description: Usar SIEMPRE antes de diseñar, construir, revisar o corregir cualquier UI o parte de una UI (pantalla, sección, landing, componente, formulario, estados vacío/cargando/error, textos de interfaz, colores, tipografía, espaciado, animación). Aplica las guías de diseño de ~/.claude/diseno y el protocolo PBRAVOT-DISENO.md.
---

# Diseño de UI — Método pBravoT

Protocolo completo: `~/.claude/PBRAVOT-DISENO.md`. Este skill es el recordatorio operativo.

## Antes de diseñar o escribir UI

1. Lee `DESIGN.md` del repo (dirección visual, tokens, mapa de pantallas, reglas del proyecto).
   Si el repo tiene UI y no tiene `DESIGN.md`, avísalo: falta el slice de diseño (PBRAVOT-DISENO.md §7).
2. Lee `~/.claude/diseno/INDICE.md`. Con sus índices (números de línea y de página) abre solo lo que aplica:
   - Guía principal (la marcada PRINCIPAL en `INDICE.md`): Parte 1 y Parte 2 la primera vez en la sesión; luego el
     patrón de pantalla (Parte 4), los componentes (Parte 3) y la psicología (Parte 5) que toca el trabajo.
   - Playbook (cada PDF tiene su carpeta `<slug>/`): busca el tema en `texto.md` y mira las imágenes `paginas/p-NNN.jpg`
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

- Cita las reglas aplicadas: `[Guía 2.3 Espaciado]`, `[Guía 4.3 Ficha de producto]`, `[Playbook p.24 Whitespace]`.
- Pega el checklist del Anexo B de la guía principal, punto por punto (cumple / no aplica / no cumple + por qué).
- No cites como hechos las cifras de conversión de las guías (Anexo C).
