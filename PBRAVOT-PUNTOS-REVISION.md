# pBravoT — Puntos de Revisión

> Se referencia desde ~/.claude/CLAUDE.md. En Modo PowerShell las tres señales las ejecuta el Director Técnico.

---

## Puntos de Revisión Obligatorios

No son calendarizados. Se activan por señales específicas.
Cuando se activa cualquiera de las tres condiciones, el desarrollo se pausa
antes de ejecutar el siguiente slice.

---

### Señal 1 — Slice que toca una zona frágil conocida

**Condición:** el slice siguiente modifica un archivo o módulo que tiene
entrada en BUGS.md o en la tabla "Zonas de riesgo conocidas" del PRD.md.

**Acción antes de Fase A del slice:**
```
1. Leer la entrada de BUGS.md de esa zona
2. Confirmar que el fix anterior sigue intacto
3. Agregar al contrato del slice (Fase A): "este slice no modifica [X]"
   o si sí lo modifica: "este slice toca zona frágil — revisar [entrada BUGS.md]"
```

**Ejemplo:** si BUGS.md dice "zona frágil: DashboardShell.tsx — hydration error"
y el siguiente slice agrega un componente al dashboard, eso activa esta señal.

---

### Señal 2 — Más de 5 slices completados sin commit de limpieza

**Condición:** el contador de slices desde el último Ponytail audit supera 5.

**Acción antes del slice N+6:**
```
1. Correr: /ponytail-audit (en Modo PowerShell: prompt "/ponytail-audit" con deep.ps1 -Fase A)
2. Revisar output — identificar archivos con complejidad acumulada
3. Decidir: ¿hacemos un slice de limpieza antes de continuar?
   - Si hay items críticos en el audit: sí, slice de limpieza primero
   - Si todo está verde: documentar en CONTEXT-CLAUDE-CHAT.md y continuar
```

El slice de limpieza no agrega funcionalidad. Solo reduce complejidad.
Se commitea por separado con mensaje: `refactor: limpieza post-audit slice N`

**Contador:** se lleva en CONTEXT-CLAUDE-CHAT.md:
```markdown
## Contador Ponytail
Último audit: slice [N] — [fecha]
Slices desde último audit: [X]
```

---

### Señal 3 — Antes del primer deploy a producción

**Condición:** cualquier slice marcado como "listo para producción" o
cuando el Director Técnico o {{USUARIO}} deciden deployar (incluye push a una rama que despliega sola, ej: Vercel desde main).

**Acción obligatoria antes del deploy:**
```
1. /ponytail-audit — debe estar verde o con plan para items críticos
2. Smoke E2E completo de todos los flujos principales
3. Revisar tabla "Zonas de riesgo conocidas" del PRD.md —
   confirmar que cada zona frágil tiene test que la cubre
4. Verificar variables de entorno prod vs dev (prevención bug tipo E)
5. npm run build en modo producción — cero errores, cero warnings
6. (Solo con QA de UI activado) Fase E de regresión completa (todos los flujos críticos del PRD) y barrido total de la UI (un comando: qa-ciclo.ps1 -Repo <repo> -Name release-<fecha> -Requisitos todos -Barrido -Detach)
   sobre el build a desplegar, en entorno de pruebas o preview — ver PBRAVOT-QA.md.
   `QA-REGISTRO.md` sin pendientes altos o críticos abiertos
7. UAT de {{USUARIO}} con el informe de QA (o, sin QA de UI, el resultado de la suite completa) como evidencia (gate humano: decide si está listo)
```

Si alguno falla: no se deploya. Se abre el protocolo PBRAVOT-DEBUGGING.md.

**Acción obligatoria después de cada deploy (con QA de UI activado):**
```
8. Humo de solo lectura en producción: qa-prod.ps1 -Repo <repo> -EsperarDeploy -Detach (en un release: agregar -ConIA)
   (PBRAVOT-QA.md sección 7). FALLA o BLOQUEADO → notificación push a {{USUARIO}} de inmediato.
```

---

## Resumen visual

```
Slice siguiente
     │
     ▼
¿Toca zona frágil de BUGS.md?  ──sí──► Revisión Señal 1 → luego continuar
     │no
     ▼
¿Más de 5 slices sin audit?    ──sí──► Revisión Señal 2 → luego continuar
     │no
     ▼
¿Es deploy a producción?       ──sí──► Revisión Señal 3 → luego deployar
     │no
     ▼
Ejecutar slice normal
```

---

## Lo que esto NO es

- No es una checklist burocrática que se sigue por inercia
- No reemplaza al protocolo PBRAVOT-DEBUGGING.md (ese es reactivo, este es preventivo)
- No bloquea el desarrollo — si la revisión está verde, se continúa inmediatamente
