# Bitácora de mejoras de QA — Método pBravoT

Aquí el Director anota cada vez que QA (Fase E, barrido, humo en producción o las herramientas de sesión)
se equivoca, se traba o gasta de más. Es la fuente para afinar QA con evidencia, no con impresiones.
Protocolo: PBRAVOT-QA.md sección 8.

## Tipos
- **FP (falso positivo):** QA marcó FALLA/hallazgo en algo que estaba bien.
- **ESC (escapado):** bug real que QA no detectó y apareció después (UAT de Pablo, producción, otro slice). Es el más grave.
- **FRIC (fricción):** QA se trabó, pidió pasos manuales de más, mensajes confusos o se colgó.
- **COSTO:** gastó tokens/tiempo sin aportar (ej: IA revisando lo que no cambió).
- **ACIERTO:** QA encontró un bug real que nadie más vio (sirve para medir si QA vale lo que cuesta).

## Formato de entrada
```markdown
### AAAA-MM-DD — <tipo> — <app> / <slice o humo> — <título corto>
- Qué pasó: <hecho observable>
- Evidencia: <ruta de log/captura, comando, salida>
- Causa: <verificada | hipótesis>
- Costo: <tiempo de Pablo, tokens/USD, reintentos>
- Corrección: <archivo de la semilla + commit> | PENDIENTE
```

Regla: QA no se corrige en medio de un slice. Las entradas PENDIENTE se resuelven al cerrar el slice,
se suben a GitHub, se corre `instalar-semilla.ps1 -Force` y se verifica que ~/.claude quede igual al repo.

---

## Entradas

### 2026-11-11 — FRIC — Vida Digital / qa-prod-sesion — el humo no veía la sesión guardada por Pablo
- Qué pasó: Pablo inició sesión varias veces; `qa-prod-sesion.ps1` decía OK pero el humo seguía BLOQUEADO.
- Evidencia: corridas de qa-prod-sesion y humo-admin del 2026-11-11.
- Causa: verificada — Chrome cifra las cookies del perfil amarradas al proceso que las guardó; el humo lo lanza otro proceso.
- Costo: muchos intentos de Pablo y mucha frustración.
- Corrección: sesión cifrada con DPAPI que el humo inyecta en cada corrida (semilla f1c9315).

### 2026-11-11 — FRIC — Vida Digital / qa-prod-sesion — no se veía el aviso "presiona Enter"
- Qué pasó: PowerShell quedó sin mostrar nada; parecía colgado.
- Evidencia: salida pegada por Pablo (solo la línea del comando).
- Causa: verificada — el script capturaba toda la salida de node para buscar COOKIES_B64.
- Costo: un intercambio extra con Pablo.
- Corrección: salida en vivo, solo se retiene COOKIES_B64 (semilla f58fd43).

### 2026-11-11 — COSTO — Vida Digital / humo-4roles — un error de consola se registra una vez por pantalla
- Qué pasó: los mismos errores React #418/#423/#425 quedaron como ~36 pendientes en QA-REGISTRO.md (uno por pantalla y error).
- Evidencia: vida-digital-api/QA-REGISTRO.md, pendientes P-20261111-1108-*.
- Causa: verificada — qa-registrar.ps1 registra cada (mensaje, pantalla) por separado.
- Costo: ruido; cerrar pendientes uno por uno.
- Corrección: PENDIENTE — agrupar errores de consola iguales en un solo pendiente con la lista de pantallas.

### 2026-11-11 — ACIERTO — Vida Digital / humo-4roles — bodeguero entra a /catalogo/admin
- Qué pasó: la revisión mecánica (sin IA, 0 USD) detectó que el rol bodeguero ve la pantalla de catálogos de admin.
- Evidencia: _dt-vida-digital/qa/humo-4roles-bodeguero/evidencia/QA-BOD12.png.
- Causa: verificada — matcher del middleware excluye todo `catalogo`; la página solo exige sesión.
- Costo: 0 USD.
- Corrección: no aplica (bug de la app, va en BACKLOG-DEBUGGING.md D1 de Vida Digital).
### 2026-11-11 — FRIC — Arjun / qa-ciclo animacion-identificar — sesión de Claude vencida se informa como INVALIDO
- Qué pasó: el Agente de QA no arrancó ("Failed to authenticate: OAuth session expired and could not be refreshed"); qa-ciclo lo reportó como INVALIDO y lo reintentó, en vez de decir BLOQUEADO con la causa.
- Evidencia: app-arjun-v2/_dt/logs/qa-animacion-identificar.md y qa-ciclo-animacion-identificar.log (11:32).
- Causa: verificada — qa.ps1 no distingue fallas de autenticación del agente de un informe inválido.
- Costo: un reintento inútil; el Director tuvo que verificar con un script propio de Playwright.
- Corrección: qa.ps1 detecta el error de autenticación → BLOQUEADO, causa=autenticacion, mensaje "claude /login"; qa-ciclo no reintenta.
### 2026-11-11 — FRIC — Arjun / qa-ciclo animacion-identificar-2 — el agente no podía subir archivos
- Qué pasó: un caso pedía subir una foto; el navegador de QA rechazó la ruta y el caso quedó BLOQUEADO.
- Evidencia: app-arjun-v2/_dt/logs/qa-animacion-identificar-2.md (QA-01).
- Causa: verificada — Playwright MCP solo acepta subir archivos de su carpeta de trabajo (la evidencia de la corrida), que qa.ps1 borra y recrea en cada corrida.
- Costo: una corrida del agente sin resultado.
- Corrección: archivos en <DtDir>\qa\archivos\, qa.ps1 los copia a la evidencia y le pasa las rutas al agente (PBRAVOT-QA.md sección 4).