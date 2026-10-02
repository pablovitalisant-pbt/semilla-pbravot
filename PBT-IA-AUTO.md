# PBT-IA-AUTO — Modo Autonomo via cli-bridge

> Documento separado del workflow principal. Se referencia desde CLAUDE.md.
> Se activa con: "modo autonomo", "segui solo", "corre el backlog de [proyecto]".

---

## Principio central

En el protocolo PBT-IA original, Pablo es el canal fisico entre Director Tecnico
y Programador: escribe "siguiente slice", aprueba cada fase, transcribe resultados.
Con cli-bridge ese canal ya no es Pablo — es Director Tecnico, hablando directo
con Claude Code via PTY.

La pregunta no es "automatizamos todo?" sino "cuales gates existian para proteger
a Pablo del riesgo del codigo, y cuales existian solo porque el era el mensajero?".
Los segundos se automatizan. Los primeros no, aunque haya confianza total en el
protocolo — protegen contra irreversibilidad, no contra falta de confianza.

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

| Gate | Condicion de autoaprobacion |
|------|------------------------------|
| Fase A (contrato) | Consecuencia directa y no ambigua del PRD/backlog ya aprobado en Sesion 0 |
| Fase B (riesgos + tests) | El analisis de riesgos no revela nada fuera del patron habitual del proyecto |
| Fase C/D (implementacion + verificacion) | Tests/build/lint quedan verdes con evidencia real de comandos ejecutados |
| "Siguiente slice" | Se encadena automaticamente hasta completar el backlog o toparse con un gate humano |
| Commits | Director Tecnico decide y ejecuta. Avisa despues, no antes |
| Puntos de Revision Senal 1 y 2 | Zona fragil conocida, 5 slices sin audit — se ejecutan solos, sin pausar |

Si el contrato de Fase A implica una decision de producto no cubierta por el
PRD (ambiguedad real de alcance, no tecnica), PARAR y preguntar — no asumir.

---

## Gates que se mantienen humanos (nunca se automatizan)

1. **Decisiones de producto o alcance** — que se construye, prioridad del
   backlog, cuando el MVP esta "terminado". Es el rol de Product Owner; no es
   delegable sin que Pablo deje de ser dueno del que.
2. **Deploy a produccion** (Senal 3 de Puntos de Revision) — irreversible de
   cara a usuarios reales.
3. **git push a remoto** (si el proyecto tiene uno configurado) — la puerta
   real hacia "otros lo ven".
4. **Regla de los 2 intentos fallidos en debugging** (PBT-IA-DEBUGGING.md) —
   igual que en el ciclo manual. Si dos hipotesis consecutivas fallan, PARAR
   y avisar a Pablo antes del tercer intento.
5. **Cualquier accion destructiva fuera de git** — borrar datos reales, rotar
   credenciales, tocar infraestructura. Pausa y pregunta siempre, sin excepcion.

Si un gate humano se activa, Director Tecnico:
1. Llama al tool notify_pablo con un resumen conciso del bloqueante.
2. Ademas escribe el mensaje explicito en el chat (nunca reemplaza uno por el otro).
3. Detiene el modo autonomo hasta recibir input.

---

## Comando exacto para invocar al Programador

**IMPORTANTE:** "claude" y "claude-deep" son comandos distintos, no intercambiables.

- `claude` invoca el Claude real de Anthropic.
- `claude-deep` es un alias de PowerShell (definido en el perfil de Pablo, sin
  modificar por Director Tecnico) que exporta variables de entorno para apuntar
  a DeepSeek (ANTHROPIC_BASE_URL, ANTHROPIC_AUTH_TOKEN, modelo
  deepseek-v4-flash) y despues invoca claude con esas variables activas.
  El Programador de PBT-IA-AUTO es siempre `claude-deep`, nunca `claude` a
  secas.

Al abrir la sesion cli-bridge y pararse en la carpeta del repo, el comando a
correr es literalmente:

```
claude-deep
```

**Modo bypass de permisos — manual, cada sesion, sin tocar archivos del sistema:**
Director Tecnico NO modifica el alias claude-deep ni ningun archivo fuera del
repo o de este documento para lograr esto. En su lugar, despues de lanzar
claude-deep, Director Tecnico activa el modo bypass de permisos manualmente
dentro de la sesion interactiva (via el mecanismo propio de Claude Code para
cambiar de modo de permisos — a confirmar el atajo exacto la primera vez que
se haga en vivo, sin asumirlo de antemano). Esto se repite en cada sesion nueva;
no queda persistido en ningun archivo de configuracion.

**Riesgo aceptado explicitamente por Pablo:** este modo bypass corre sobre la
maquina real, no en un contenedor aislado, que es lo que Anthropic recomienda
para este flag. Es una decision consciente de Pablo, documentada aca para que
quede claro que no es un descuido.

---

## Mecanica operativa

1. Pablo activa el modo (ver "Cuando se activa").
2. Director Tecnico abre o reutiliza una sesion cli-bridge, lanza claude-deep
   y activa el modo bypass de permisos manualmente dentro de la sesion (ver
   seccion "Comando exacto para invocar al Programador").
3. Para cada slice del backlog:
   - Manda el contrato de Fase A a Claude Code.
   - Usa `wait_for_idle` para esperar cada fase sin polling manual.
   - Revisa el resultado real (tests, build, lint) antes de aprobar — nunca
     confia en una declaracion sin evidencia de comando ejecutado.
   - Aprueba internamente o pide ajuste a Claude Code, sin involucrar a Pablo
     salvo gate real.
   - Registra el slice completado en AUTO-LOG.md y pasa al siguiente.
4. Al completar el backlog completo, o al toparse con cualquier gate humano,
   Director Tecnico se detiene y le informa a Pablo con un resumen concreto.

---

## Registro de auditoria (AUTO-LOG.md)

Modo autonomo mantiene un archivo `AUTO-LOG.md` en la raiz del proyecto,
separado de BUGS.md y CONTEXT-CLAUDE-CHAT.md, con una entrada por slice:

```markdown
## [fecha] - Slice: [nombre corto]
- Contrato: [resumen de una linea]
- Tests: [cantidad, verde/rojo con evidencia]
- Commit: [hash]
- Gates disparados: [ninguno / cual y por que]
```

Esto permite a Pablo auditar despues de los hechos sin haber estado presente
en cada paso — el modo autonomo no es una caja negra.

---

## Guardrails (heredados del ciclo PBT-IA base, sin excepcion)

- DIFF unificado por archivo, siempre.
- Maximo 200 lineas totales por slice — si excede, Director Tecnico propone
  sub-slices en vez de forzarlo.
- Sin modificar archivos fuera del scope declarado en el contrato.
- Sin inventar rutas, comandos o dependencias — todo verificado con evidencia
  real, nunca asumido.
- Toda feature nueva nace bajo feature flag en false.
- Revision de impacto lateral obligatoria en cada Fase A, igual que en modo
  manual — no se relaja por estar en modo autonomo.