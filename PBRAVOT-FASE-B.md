# Fase B reformulada — Tests que intentan romper el slice

> Detalle de la Fase B del ciclo pBravoT. Se referencia desde ~/.claude/CLAUDE.md.
> Fase B son tests técnicos escritos por el Programador. No reemplazan a la Fase E (QA desde
> afuera, por un agente independiente): son dos evidencias distintas. Ver PBRAVOT-QA.md.

---

## Fase B — Tests que intentan romper el slice

### Paso 1 — Análisis de riesgos del slice (BLOQUEANTE)

Antes de escribir un solo test, el Programador completa esta lista para el slice específico.
Los ítems marcados definen qué tests se escriben.

```
¿Este slice tiene...?

[ ] Renderizado condicional según estado / rol / auth
    riesgo: hydration error (SSR vs client mismatch)

[ ] INSERT o UPDATE a DB
    riesgo: duplicados — ¿existe unique constraint en la tabla afectada?

[ ] Query con más de un JOIN
    riesgo: row explosion — ¿se valida COUNT antes de renderizar?

[ ] Llamada a API externa (Neon, Resend, DeepSeek, Puppeteer, etc.)
    riesgo: timeout / error 429 / cambio de schema — ¿hay fallback?

[ ] Más de un evento asíncrono simultáneo posible
    riesgo: race condition — ¿hay loading state que bloquee doble acción?

[ ] Variable de entorno requerida
    riesgo: funciona en dev, rompe en prod — ¿se valida al arrancar?

[ ] Modificación de estado compartido entre componentes
    riesgo: efecto secundario no esperado en otro módulo
```

**Si no hay ningún riesgo marcado:** igual se escribe el smoke E2E, y se documenta
explícitamente *por qué* no hay otros tests. "No hay riesgos" es una decisión
consciente y documentada, no un olvido.

---

### Paso 2 — Tests escritos para fallar, no para confirmar

La pregunta generadora cambia:

```
// ANTES (test de confianza — prohibido)
"¿Qué hace este código?" → test que confirma que lo hace

// AHORA (test que intenta romper)
"¿Bajo qué condición este código falla?" → test que fuerza esa condición
```

Ejemplo concreto:

```typescript
// MAL — test de confianza
it('renderiza el dashboard', () => {
  render(<Dashboard />)
  expect(screen.getByText('Inicio')).toBeInTheDocument()
})

// BIEN — test que intenta romper
it('no explota en hidratacion cuando userRol llega undefined', () => {
  // forzamos la condicion exacta que causa hydration error
  render(<DashboardShell userRol={undefined} />)
  expect(screen.getByRole('main')).toBeInTheDocument()
})

// BIEN — test que intenta romper (DB)
it('no crea duplicado si el producto ya existe', async () => {
  await insertProducto({ codigo: '1161', nombre: 'Test' })
  // segundo insert con el mismo codigo debe fallar o ser ignorado
  const result = await insertProducto({ codigo: '1161', nombre: 'Test 2' })
  const count = await db.select().from(productos).where(eq(productos.codigo, '1161'))
  expect(count.length).toBe(1)
})
```

---

### Paso 3 — Mínimo exigible por slice

- 1 test por cada riesgo marcado en el análisis de riesgos
- 1 smoke E2E del flujo principal (sin excepción)
- Entregados en DIFF antes de cualquier implementación
- Comandos exactos para ejecutar — no afirmar "está rojo" sin evidencia

---

### Lo que NO cambia de Fase B

- Los tests se entregan en DIFF
- Se dan comandos exactos para ejecutarlos
- No se avanza a Fase C sin evidencia de ROJO revisada por el Director Técnico (en modo manual, aprobación de {{USUARIO}})
