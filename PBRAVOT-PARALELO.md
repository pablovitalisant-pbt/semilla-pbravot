# pBravoT — Slices en paralelo (por defecto)

> Se referencia desde ~/.claude/CLAUDE.md y PBRAVOT-MODO-POWERSHELL.md.
> Objetivo: construir lo más rápido posible sin perder control. Los slices se planifican para
> correr en paralelo **siempre que se pueda**; en serie solo cuando dependen uno de otro o se pisan.

---

## Principio

Un slice sigue siendo pequeño (≤200 líneas), con su contrato, sus tests que intentan romperlo y la
verificación propia del Director. Lo que cambia es que **varios slices independientes avanzan a la
vez**, cada uno en su propia copia del repo (git worktree) y su propia rama, con su propio
Programador. El costo en tokens es el mismo (cada slice se paga igual); lo que baja es el tiempo.

---

## 1. Plan de oleadas (al empezar el backlog y cada vez que cambia)

El Director parte el backlog en slices y los agrupa en **oleadas**. En `CONTEXT-CLAUDE-CHAT.md`:

```markdown
## Plan de oleadas
| Slice | Qué | Archivos que toca (estimado) | Tablas / migraciones | Depende de | Oleada |
|-------|-----|------------------------------|----------------------|------------|--------|
| s4 | Listado de clientes | src/app/clientes/*, src/lib/clientes.ts | clientes (lectura) | — | 1 |
| s5 | Login con Google | src/auth/*, middleware.ts | usuarios | — | 1 |
| s6 | Editar cliente | src/app/clientes/[id]/* | clientes (escritura) | s4 | 2 |
```

Dos slices van en la **misma oleada** solo si se cumplen las cuatro:
1. **Sin dependencia:** ninguno necesita algo que el otro construye.
2. **Archivos disjuntos:** no editan el mismo archivo de código. Los "archivos de registro"
   (`config/feature-flags.json`, `humoProd` de `.pbravot/qa-entorno.json`, índices de rutas o menú
   donde cada slice solo **agrega** una línea) no cuentan: ese conflicto es aditivo y lo resuelve el
   Director al integrar.
3. **Sin cambios de esquema en común:** máximo **un** slice con migración de base de datos por oleada.
4. **Tests sin choque:** si los tests escriben en la base de pruebas, no tocan las mismas tablas.

Máximo **3 slices por oleada** por defecto (lo que el PC y el proveedor del Programador aguantan
bien). El Director puede subirlo si el proyecto lo permite. Un slice que no cabe en ninguna oleada
va solo: eso no es un fallo, es el caso serie.

La **Revisión de impacto lateral** de cada Fase A confirma o corrige la lista de archivos del plan:
si dos slices de la misma oleada resultan tocar el mismo archivo de código, el que va segundo se
mueve a la oleada siguiente antes de su Fase B.

---

## 2. Mecánica de una oleada

Herramienta: `~/.claude/pbravot/paralelo.ps1` (worktree hermano del repo: `<repo>--s<N>`, rama
`pbravot/s<N>`). Como el worktree vive junto al repo, `deep.ps1`, `verificar.ps1` y `qa-*.ps1`
usan el mismo `_dt` sin cambiar nada: solo se les pasa `-Repo <repo>--s<N>`.

1. **Fase A de todos los slices de la oleada, a la vez** (solo lectura, sobre el repo principal):
   ```powershell
   & "$HOME\.claude\pbravot\deep.ps1" -Repo <repo> -Name s4-A -Fase A -Detach
   & "$HOME\.claude\pbravot\deep.ps1" -Repo <repo> -Name s5-A -Fase A -Detach
   ```
   El Director aprueba cada contrato (con su plan QA si el QA de UI está activado) y revisa que los
   archivos de los contratos no se crucen (regla 2).
2. **Un worktree por slice** (instala dependencias; puede tardar, por eso `-Detach`):
   ```powershell
   & "$HOME\.claude\pbravot\paralelo.ps1" -Repo <repo> -Accion crear -Name s4 -Detach   # fin: _dt\logs\wt-s4.done
   ```
3. **Fases B-C-D de todos a la vez**, cada uno en su worktree:
   ```powershell
   & "$HOME\.claude\pbravot\deep.ps1" -Repo <repo>--s4 -Name s4-BCD -Fase BCD -Detach
   & "$HOME\.claude\pbravot\deep.ps1" -Repo <repo>--s5 -Name s5-BCD -Fase BCD -Detach
   ```
4. **QA de código de cada slice en su worktree** (siempre): `verificar.ps1 -Repo <repo>--s4 -Name s4`
   + revisión propia del diff, como en un slice normal. Si está todo verde, el Director **commitea el
   slice en su rama** (dentro del worktree). Un slice que falla no frena a los otros: se corrige en
   su worktree (`-Resume`) mientras los demás siguen.
5. **Integración en orden** (el de la tabla del plan), uno por uno, en el repo principal:
   ```powershell
   & "$HOME\.claude\pbravot\paralelo.ps1" -Repo <repo> -Accion integrar -Name s4
   ```
   - `resultado=CONFLICTO` en un archivo de registro (regla 2) → el Director resuelve manteniendo
     las dos entradas y commitea el merge.
   - `resultado=CONFLICTO` en código → el merge se abortó solo; el Programador del slice rebasa su
     rama sobre la principal en su worktree (prompt nuevo con `-Resume`, Fase DEBUG), se repite la
     verificación de ese slice y se vuelve a integrar.
   - Al integrar, `paralelo.ps1` limpia en el mismo paso: `limpieza=OK quito_worktree=si|no
     borro_rama=si|no`. Si responde `limpieza=PENDIENTE motivo=..` (worktree en uso) el merge ya
     quedó hecho: se cierra el proceso que lo bloquea y se reintenta con
     `paralelo.ps1 -Repo <repo> -Accion limpiar -Name s4`.
6. **Verificación de integración** (siempre): `verificar.ps1 -Repo <repo> -Name oleada<K>` sobre la
   rama principal ya con todos los slices. Si falla algo que ningún slice fallaba solo, es un bug de
   integración → PBRAVOT-DEBUGGING.md.
7. **QA de UI de la oleada** (solo si está activado en el proyecto): **una** Fase E sobre la rama
   principal integrada, con los casos de todos los slices de la oleada + la regresión, y los flags
   de todos encendidos solo en pruebas:
   ```powershell
   & "$HOME\.claude\pbravot\qa-ciclo.ps1" -Repo <repo> -Name oleada<K> -Casos ..\_dt\qa\oleada<K>.casos.md -Flags flag4,flag5 -Detach
   ```
   Una sola corrida por oleada (un entorno, un agente) en vez de una por slice: más barato y más
   rápido. Una FALLA se asigna al slice por el ID del caso y se corrige como debugging de ese slice.
8. **Push** (con la Señal 3 si despliega) y `AUTO-LOG.md` (una entrada por slice, con su oleada).
   Cierre de la oleada: `paralelo.ps1 -Repo <repo> -Accion estado` debe decir
   `sin slices integrados sin limpiar` y `sin worktrees ajenos`. Si no lo dice, se limpia lo que
   indique (`-Accion limpiar`) antes de dar la oleada por cerrada.

Estado de una oleada en cualquier momento: `paralelo.ps1 -Repo <repo> -Accion estado`.

---

## 3. Reglas que no cambian

- El Programador nunca commitea; el Director commitea cada slice en su rama y los merges.
- Cada slice tiene su contrato, su Fase B en rojo, su verificación propia y su entrada en AUTO-LOG.md.
- `QA-REGISTRO.md` y `AUTO-LOG.md` se editan solo en la rama principal (no en los worktrees).
- Un bug durante una oleada sigue PBRAVOT-DEBUGGING.md en el worktree del slice afectado.
- Ante un gate humano se detiene **toda** la oleada (los slices en curso terminan su fase, no se
  lanza nada nuevo) hasta la respuesta de {{USUARIO}}.
- Los worktrees se crean y se quitan solo con `paralelo.ps1`. Única excepción: una copia de otro
  commit para comparar (golden, bisect, debugging), que va en `<_dt>\wt-<nombre>`, la quita con
  `git worktree remove` quien la creó al cerrar esa fase, y mientras exista aparece como `AJENO`
  en `-Accion estado`.