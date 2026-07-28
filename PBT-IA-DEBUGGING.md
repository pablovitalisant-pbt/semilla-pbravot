# PBT-IA DEBUGGING — Protocolo de Resolución de Bugs

> Documento separado del workflow principal. Se referencia desde CLAUDE.md del proyecto.
> Se activa con cualquiera de estas frases: "hay un bug", "se rompió", "dejó de funcionar", "sigue pasando".

---

## Principio central

**Un bug no se toca hasta tener evidencia de su causa raíz.**

No existe "intentemos esto a ver si funciona". Cada intento de fix es un experimento con hipótesis previa y criterio de éxito definido de antemano.

---

## Los 4 antipatrones prohibidos

1. **Síntoma → fix inmediato** — describir el error y proponer solución sin ver el código real
2. **Fix encima de fix** — un intento fallido no se revierte; el siguiente fix se aplica sobre él
3. **Victoria sin criterio** — declarar "resuelto" sin evidencia verificable; el bug resurge después
4. **Scope creep en debugging** — mientras se arregla A, se toca B y C; ahora hay 3 problemas

---

## Fase 0 — FREEZE (BLOQUEANTE, antes de cualquier otra cosa)

```powershell
git stash          # si hay cambios sin commitear
git log --oneline -5   # identificar último commit limpio conocido
```

**Sin punto de retorno garantizado, no se avanza.** Este paso no es opcional.

---

## Fase 0.5 — CLASIFICACIÓN DEL BUG

Identificar el tipo antes de pedir evidencia, porque la evidencia necesaria depende del tipo.

| Tipo | Síntoma típico | Evidencia clave |
|------|---------------|-----------------|
| **A) Visual / renderizado** | Error en pantalla, layout roto, hydration error | Error textual en consola del browser |
| **B) Datos incorrectos en DB** | Duplicados, valores erróneos, registros faltantes | Query de diagnóstico directa en DB |
| **C) Integración externa** | Falla con API de terceros (Neon, Resend, DeepSeek, etc.) | Status code + response body de la llamada HTTP |
| **D) Intermitente / timing** | A veces funciona, a veces no; race condition | Secuencia exacta de acciones que lo dispara |
| **E) Solo en producción** | Funciona en dev, rompe en Vercel/Railway | Diff de variables de entorno entre entornos |
| **F) Performance** | App lenta, timeout, se cuelga sin error | Tiempo de respuesta medido, tamaño de payload |
| **G) Regresión** | Funcionaba, dejó de funcionar tras un cambio | `git log` — identificar commit que lo introdujo |

**Regla especial para tipo D (intermitente):** si no es reproducible al 100%, no se escribe código. Primero se agrega logging para capturar evidencia cuando ocurra naturalmente.

---

## Fase 1 — REPRODUCCIÓN

**Entregable obligatorio antes de cualquier hipótesis:**

```
Tipo de bug: [letra de la tabla anterior]
Precondición: [estado inicial exacto de la app / DB]
Pasos:
  1. [acción exacta]
  2. [acción exacta]
Resultado actual: [error textual o comportamiento, copiado literalmente]
Resultado esperado: [comportamiento correcto]
Reproducible 100%: [sí / no / bajo qué condición]
```

Si el bug no es reproducible al 100%, documentar la condición que lo dispara antes de continuar.

---

## Fase 2 — EVIDENCIA

### Evidencia base (todos los tipos)

- Error textual completo (no una descripción — el texto exacto del terminal o consola del browser)
- Archivo exacto donde ocurre (no "en el dashboard" — el path real: `src/components/DashboardShell.tsx`)
- Último commit conocido donde el bug NO existía (o "nunca funcionó" si es nuevo)

### Evidencia extendida según tipo

**Tipo B — Datos en DB:** ejecutar antes de tocar código:
```sql
-- 1. Cuantificar duplicados
SELECT codigo, COUNT(*) FROM productos GROUP BY codigo HAVING COUNT(*) > 1;

-- 2. Cuándo se crearon
SELECT * FROM productos WHERE codigo = '1161' ORDER BY created_at;

-- 3. Verificar constraints existentes
\d public.productos
```

**Tipo C — Integración externa:**
```
Status code: [ej: 429, 503, 200 con body inesperado]
Response body completo: [pegarlo]
¿Es intermitente o siempre falla?: [respuesta]
¿Cambió algo en la API externa recientemente?: [verificar changelog]
```

**Tipo E — Solo en producción:**
```
Variables de entorno en dev: [lista de keys, sin valores]
Variables de entorno en prod: [lista de keys, sin valores]
Diferencias: [cuáles están en uno y no en el otro]
Versión de Node/runtime en cada entorno: [verificar]
```

**Tipo G — Regresión:**
```powershell
git log --oneline --since="[fecha aproximada que funcionaba]"
# Identificar commit sospechoso, luego:
git bisect start
git bisect bad HEAD
git bisect good [hash-del-commit-limpio]
```

Sin estos tres elementos base, cualquier respuesta es una suposición. Las suposiciones son el origen de los bugs acumulados.

---

## Fase 3 — HIPÓTESIS

Antes de cualquier fix, se genera exactamente esto. Pablo aprueba o rechaza antes de que Claude Code toque algo:

```
Hipótesis: el bug ocurre porque [causa específica en código o DB]
Evidencia que la sostiene: [línea / query / log / status code]
Archivos afectados: [lista exacta de paths]
Archivos que NO se tocan: [lista explícita]
Cómo confirmo que el fix funcionó: [criterio verificable y exacto]
Cómo confirmo que no rompí nada más: [comando exacto: npm run test / npm run build / query]
```

**Una hipótesis a la vez.** Si hay dos hipótesis posibles, se elige la más probable, se prueba, y solo si falla se prueba la segunda.

---

## Fase 4 — FIX MÍNIMO

Una hipótesis = un fix = un commit.

Reglas:
- Máximo 50 líneas modificadas. Si necesita más, la hipótesis es incorrecta o el scope está mal definido.
- Cero cambios fuera de los archivos declarados en Fase 3.
- Entregado como DIFF unificado por archivo, no como archivo completo.
- Si el fix requiere cambio en DB Y en código, son dos commits separados en ese orden: primero DB, luego código.

---

## Fase 5 — VERIFICACIÓN CON EVIDENCIA

No se declara "resuelto" sin evidencia. Checklist mínimo:

```
[ ] El guión de reproducción de Fase 1 ya no produce el error
[ ] npm run build pasa sin errores
[ ] El comportamiento esperado se cumple (demostrado, no asumido)
[ ] Ningún otro flujo conocido se rompió (smoke test ejecutado)
[ ] Para bugs tipo B: query de diagnóstico confirma que no hay más duplicados
[ ] Para bugs tipo C: llamada a API externa devuelve respuesta esperada
[ ] Para bugs tipo G: git bisect confirma que el commit del fix revierte la regresión
```

Si alguno falla → **revert inmediato al commit de Fase 0** → volver a Fase 2.

---

## Fase 6 — COMMIT + REGISTRO

**Formato de commit:**
```
fix: [descripción concisa] — causa raíz: [X]

Ejemplo:
fix: hydration error en DashboardShell — causa raíz: renderizado condicional de Sidebar según userRol sin mounted guard
```

**Entrada obligatoria en BUGS.md del proyecto:**
```markdown
## [fecha] — [síntoma en una línea]
- Tipo: [letra de la tabla de clasificación]
- Causa raíz: [descripción técnica exacta]
- Fix aplicado: [qué se cambió y dónde]
- Zona frágil: [qué no tocar sin revisar esto primero]
- Commit: [hash]
```

Este registro es el seguro contra amnesia entre sesiones. Claude-Mem captura el contexto automáticamente cuando el worker está activo; BUGS.md es el respaldo que vive en git y no depende de infraestructura externa.

---

## Regla de los 2 intentos fallidos

Si dos hipótesis consecutivas no resuelven el bug → **parar**.

Esto indica que el modelo mental del sistema es incorrecto. Seguir intentando fixes sin entender la causa raíz solo acumula deuda técnica.

Próximo paso obligatorio: diagnóstico más profundo antes del tercer intento.
- Para bugs de UI: agregar logs temporales y reproducir con DevTools abierto
- Para bugs de DB: revisar el schema completo, no solo la tabla afectada
- Para bugs de integración: leer el changelog de la API externa
- Considerar correr **Ponytail audit** — si el código alrededor es complejo, cada fix introduce regresiones nuevas

---

## Integración con Claude-Mem

Cuando el protocolo cierra un bug resuelto (Fase 6), el conocimiento se preserva en dos capas:

1. **Claude-Mem** — captura automática si el worker está activo. Memoria rica, granular, histórica.
2. **BUGS.md** — entrada manual de 5 líneas antes del commit. No depende de workers ni hooks. Vive en git.

Claude-Mem es la memoria rica. BUGS.md es el seguro contra fallos de infraestructura.
