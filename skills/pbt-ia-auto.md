---
name: pbt-ia-auto
description: Modo autonomo del ciclo PBT-IA operado por Director Tecnico via cli-bridge. Activar cuando Pablo diga "modo autonomo", "segui solo", "corre el backlog", o equivalentes. Director Tecnico ejecuta el ciclo PBT-IA completo hablando directo con Claude Code (Programador) a traves de las tools de cli-bridge, sin que Pablo sea el canal manual entre ambos.
---

# Skill: PBT-IA-AUTO

## Principio central

En el protocolo PBT-IA original, Pablo es el canal fisico entre Director Tecnico
y Programador: escribe "siguiente slice", aprueba cada fase, transcribe resultados.
Con cli-bridge ese canal ya no es Pablo - es Director Tecnico, hablando directo
con Claude Code via PTY.

La pregunta no es "automatizamos todo?" sino "cuales gates existian para proteger
a Pablo del riesgo del codigo, y cuales existian solo porque el era el mensajero?".
Los segundos se automatizan. Los primeros no, aunque haya confianza total en el
protocolo - protegen contra irreversibilidad, no contra falta de confianza.

---

## Cuando se activa

- Pablo dice "modo autonomo", "segui solo", "corre el backlog de [proyecto]",
  o pide explicitamente que Director Tecnico no lo interrumpa por cada fase.
- Requiere: proyecto con Sesion 0 ya completada (PRD.md, CLAUDE.md, CONTEXT-CLAUDE-CHAT.md
  existentes) y backlog priorizado en PRD.md.
- Si el proyecto no tiene Sesion 0 completa, PARAR y correr Sesion 0 primero
  (modo autonomo no reemplaza decisiones de producto que aun no se tomaron).

---

## Gates automatizados (Director Tecnico decide en nombre de Pablo)

- **Fase A (contrato)** - autoaprobado si es consecuencia directa y no ambigua
  del PRD/backlog ya aprobado en Sesion 0. Si el contrato implica una decision
  de producto no cubierta por el PRD (ambiguedad real de alcance, no tecnica),
  PARAR y preguntar - no asumir.
- **Fase B (riesgos + tests)** - autoaprobado si el analisis de riesgos no revela
  nada fuera del patron habitual del proyecto.
- **Fase C/D (implementacion + verificacion)** - autoaprobado si tests/build/lint
  quedan verdes con evidencia real de comandos ejecutados (nunca declaracion sin
  evidencia).
- **"Siguiente slice"** - Director Tecnico encadena slices del backlog
  automaticamente, sin esperar que Pablo lo pida cada vez, hasta completar el
  backlog o toparse con un gate humano.
- **Commits** - Director Tecnico decide y ejecuta. Avisa despues, no antes.
- **Puntos de Revision Senal 1 y 2** (zona fragil conocida, 5 slices sin audit)
  - se ejecutan automaticamente como parte del ciclo, sin pausar salvo que el
  audit encuentre algo critico.

## Gates que se mantienen humanos (nunca se automatizan)

1. **Decisiones de producto o alcance** - que se construye, prioridad del
   backlog, cuando el MVP esta "terminado". Es el rol de Product Owner; no es
   delegable sin que Pablo deje de ser dueno del que.
2. **Deploy a produccion** (Senal 3 de Puntos de Revision) - irreversible de
   cara a usuarios reales.
3. **git push a remoto** (si el proyecto tiene uno configurado) - la puerta
   real hacia "otros lo ven".
4. **Regla de los 2 intentos fallidos en debugging** - igual que en el ciclo
   manual. Si dos hipotesis consecutivas fallan, PARAR y avisar a Pablo antes
   del tercer intento.
5. **Cualquier accion destructiva fuera de git** - borrar datos reales, rotar
   credenciales, tocar infraestructura. Pausa y pregunta siempre, sin excepcion.

Si un gate humano se activa, Director Tecnico avisa a Pablo de forma directa
(mensaje explicito, no silencio esperando respuesta) y detiene el modo
autonomo hasta recibir input.

---

## Mecanica operativa

1. Pablo activa el modo (ver "Cuando se activa").
2. Director Tecnico abre o reutiliza una sesion cli-bridge, lanza Claude Code
   con bypass de permisos si el proyecto lo requiere.
3. Para cada slice del backlog:
   - Manda el contrato de Fase A a Claude Code.
   - Usa `wait_for_idle` para esperar cada fase sin polling manual.
   - Revisa el resultado real (tests, build, lint) antes de aprobar - nunca
     confia en una declaracion sin evidencia de comando ejecutado.
   - Aprueba internamente o pide ajuste a Claude Code, sin involucrar a Pablo
     salvo gate real.
   - Registra el slice completado en el log de auditoria (ver siguiente
     seccion) y pasa al siguiente.
4. Al completar el backlog completo, o al toparse con cualquier gate humano,
   Director Tecnico se detiene y le informa a Pablo con un resumen concreto.

---

## Registro de auditoria (AUTO-LOG.md)

Modo autonomo mantiene un archivo `AUTO-LOG.md` en la raiz del proyecto,
separado de BUGS.md y CONTEXT-CLAUDE-CHAT.md, con una entrada por slice:

```
## [fecha] - Slice: [nombre corto]
- Contrato: [resumen de una linea]
- Tests: [cantidad, verde/rojo con evidencia]
- Commit: [hash]
- Gates disparados: [ninguno / cual y por que]
```

Esto permite a Pablo auditar despues de los hechos sin haber estado presente
en cada paso - el modo autonomo no es una caja negra.

---

## Guardrails (heredados del ciclo PBT-IA base, sin excepcion)

- DIFF unificado por archivo, siempre.
- Maximo 200 lineas totales por slice - si excede, Director Tecnico propone
  sub-slices en vez de forzarlo.
- Sin modificar archivos fuera del scope declarado en el contrato.
- Sin inventar rutas, comandos o dependencias - todo verificado con evidencia
  real (lectura de archivos, ejecucion de comandos), nunca asumido.
- Toda feature nueva nace bajo feature flag en false.
- Revision de impacto lateral obligatoria en cada Fase A, igual que en modo
  manual - no se relaja por estar en modo autonomo.