# Multi-instancia de Claude Desktop (EXPERIMENTAL)

> **Estado: en prueba. NO es parte oficial de la Metodología pBravoT.**
> `instalar-semilla.ps1` no instala nada de esta carpeta ni la menciona. Se usará durante un tiempo
> para validar el uso diario; recién después se decidirá si entra a la semilla y cómo.
> Fecha de este documento: 2026-11-27. **Vigía de reapertura tras actualización (2026-12-05): en prueba**, ver `docs/ESTADO-ACTUAL.md` sección 3.

## 1. Para qué sirve

Tener **varias cuentas de Claude abiertas al mismo tiempo en el mismo PC Windows**, cada una en su
propia ventana de Claude Desktop, para que haya **varios Directores Técnicos** trabajando en paralelo
(cada Director en una cuenta distinta). Los Programadores (Claude Code headless) pueden usar
cualquier cuenta.

Situación verificada el 2026-11-27 en el PC de Pablo:

| Instancia | Cuenta | Estado |
|-----------|--------|--------|
| Principal | cuenta de siempre | abre normal, conserva la sesión |
| Cuenta2 | segunda cuenta Pro | login hecho, la sesión persiste al cerrar y reabrir |
| Cuenta3 | tercera cuenta Pro | funcionando; desde ella se probó PowerShell, archivos y Chrome |
| Cuenta4 | cuarta cuenta | creada a mano el 2026-11-27 (perfil, 2 accesos, 4 scripts ajustados); falta su primer login |

## 2. Cómo funciona

1. **Un perfil de datos por cuenta.** Claude Desktop es una app Electron. Si se abre con
   `--user-data-dir="<carpeta>"` usa esa carpeta para sesión, configuración y conectores, y además
   la "instancia única" de Electron es por carpeta: por eso pueden convivir varias ventanas.
   - Principal: se abre sin `--user-data-dir` (comportamiento oficial; datos en
     `%LOCALAPPDATA%\Claude-Data\claude_<id del paquete>`).
   - Cuenta2 / Cuenta3: `%APPDATA%\Claude-Pablo-Cuenta2` y `%APPDATA%\Claude-Pablo-Cuenta3`.
2. **Una carpeta de Claude Code por cuenta.** El lanzador fija `CLAUDE_CONFIG_DIR`
   (`%USERPROFILE%\.claude-pablo-cuenta2` / `-cuenta3`) para que el Claude Code que use esa instancia
   tenga su propio login y configuración.
3. **El problema del login y su solución (enrutador).** Al iniciar sesión, el navegador devuelve un
   enlace `claude://...`. Windows lo entrega al programa registrado para el protocolo `claude`, que
   siempre abre la instancia **Principal** → las otras instancias quedaban en un bucle de login
   infinito. La solución:
   - El instalador registra un **segundo controlador** del protocolo (`PabloClaudeMulti.claude`,
     nombre visible "Claude multi-instancia Pablo") que ejecuta `Route.ps1`. No pisa el controlador
     oficial ni fuerza `UserChoice`: el usuario lo elige a mano en Windows.
   - El acceso directo "Claude - CuentaN - Iniciar sesion" deja una marca `bin\login-target.json`
     (válida 10 minutos, de un solo uso) diciendo a qué perfil va el próximo login.
   - `Route.ps1` valida el enlace (solo `claude://`, sin comillas ni saltos de línea), lo manda al
     perfil marcado y borra la marca. Sin marca, todo va a Principal. No guarda enlaces ni tokens.

## 3. Archivos de esta carpeta

| Archivo | Qué hace |
|---------|----------|
| `paquete\INSTALAR.cmd` | Doble clic: ejecuta `Install.ps1`. |
| `paquete\Install.ps1` | Crea `Documentos\claude-multi-instance\` (bin, backup, LEEME), los perfiles, `profiles.json`, los 6 accesos del escritorio y registra el controlador `PabloClaudeMulti.claude`. Respalda `config.json` y `claude_desktop_config.json` (pueden tener claves MCP: no compartir el respaldo). |
| `paquete\Launch.ps1` | Abre una instancia: `-Profile Principal|Cuenta2|Cuenta3 [-Login] [-Url]` y lanza el vigía oculto. |
| `paquete\Vigia.ps1` | Reabre las cuentas que Windows cierra al actualizar Claude Desktop. Una sola copia (mutex), se apaga sola tras 30 minutos sin actividad. No registra enlaces ni datos de sesión. |
| `paquete\Route.ps1` | Enrutador del login `claude://` (ver 2.3). |
| `paquete\Remove-Shortcuts.ps1` | Borra solo los accesos que apuntan a esta instalación, detiene el vigía y borra su estado y registro. No borra datos de los perfiles. |
| `paquete\LEEME.md` | LEEME original del paquete (lo copia `Install.ps1`). Describe la revisión de fuentes. |
| `paquete\VALIDACION.txt` | Validación original del paquete (antes de instalarlo). Quedó desactualizada: ver sección 6. |
| `pbravot-cuenta.ps1` | Función `claude-cuenta 1|2|3` para elegir con qué cuenta corren el Director CLI y los Programadores en una terminal (sección 5). |

No se incluyen: `profiles.json`, `shortcuts.json`, `login-target.json` (los genera la instalación y
tienen rutas de este PC), la carpeta `backup\` (puede tener claves) ni la carpeta `audit\` del
paquete (código de terceros usado solo como referencia).

**Origen.** El paquete lo preparó ChatGPT (Codex) el 2026-11-27 adaptando dos proyectos de GitHub
revisados por él: `fredless/claude-windows-multiprofile` (MIT, commit `2ee0305`) y
`Piwqust/claude-switcher` (revisión parcial de `src/core.cpp`). Cambios respecto del original, según
su LEEME: rutas entrecomilladas, Principal sin `--user-data-dir`, destino de login explícito con
caducidad, sin log de enlaces de autenticación, sin borrado recursivo. `pbravot-cuenta.ps1` lo
escribió Claude (Director) en esta misma sesión.

**Nombres fijos.** `Install.ps1` tiene "Pablo" y "Cuenta2/Cuenta3" escritos en el código. Para
entrar a la semilla habría que parametrizarlo (`{{USUARIO}}`, número de cuentas).

## 4. Cómo se instaló (paso a paso real)

1. Copiar la carpeta del paquete completa (no solo el `.cmd`) y dar doble clic en `INSTALAR.cmd`.
   Lo único que se ve abrirse es el LEEME en el Bloc de notas: es lo esperado.
2. Windows → Configuración → Aplicaciones → Aplicaciones predeterminadas → buscar el protocolo
   **CLAUDE** → elegir **"Claude multi-instancia Pablo"** (puede aparecer como Windows PowerShell).
3. Cerrar todas las ventanas de Claude.
4. Por cada cuenta secundaria, la primera vez: doble clic en **"Claude - CuentaN - Iniciar sesion"**
   y completar el login con esa cuenta. Un login a la vez, nunca dos en paralelo.
5. Desde ahí, usar los accesos normales "Claude - Principal / Cuenta2 / Cuenta3".
6. **En cada instancia nueva hay que volver a configurar**, porque parten vacías:
   - Conectores locales (MCP): instalar **Windows-MCP** para que el chat tenga PowerShell de Windows.
     Sin él, el chat solo ve la máquina Linux de la app y no puede ejecutar los scripts pBravoT.
     Tras instalarlo, puede tardar uno o dos mensajes en aparecer en el chat.
   - Carpetas conectadas (para leer/escribir archivos del PC desde el chat).
   - Las instrucciones de la Metodología (`instrucciones-claude-chat.md`) en las preferencias de esa
     cuenta de claude.ai.
   - Pestaña Code: el entorno "Este equipo" (local) es el que trabaja sobre los archivos del PC.

Intentos previos que **no** funcionaron (para no repetirlos):
- Acceso directo con `--user-data-dir` solo: abre la segunda ventana, pero el login vuelve siempre a
  la Principal (bucle de login).
- Reescribir temporalmente el controlador `claude://` del registro para que apuntara a la segunda
  instancia: no funcionó; se revirtió y se verificó idéntico al original.

## 5. Cuentas para Claude Code (Director CLI y Programadores)

El login de Claude Desktop y el de Claude Code CLI son **distintos**. Cada carpeta de config de
Claude Code necesita su propio `/login`.

```powershell
. "$HOME\Documents\claude-multi-instance\bin\pbravot-cuenta.ps1"   # o la copia de esta carpeta
claude-cuenta 3      # 1 = Principal, 2 = Cuenta2, 3 = Cuenta3; sin numero: muestra la activa
```

- Fija `CLAUDE_CONFIG_DIR` **solo en esa terminal**. `claude-sonnet`, `claude-orig`, `deep.ps1`,
  `qa.ps1` y `verificar.ps1` la heredan (también los procesos que relanza `-Detach`, verificado).
- La primera vez por cuenta prepara su carpeta: un `CLAUDE.md` que importa `~/.claude/CLAUDE.md`,
  una unión (junction) a `~/.claude/skills` y una copia de `~/.claude/settings.json`.
- **Login CLI, una vez por cuenta:** `claude-cuenta N` → `claude` → `/login` → aceptar la confianza
  de carpeta → `/exit`.
- DeepSeek (`claude-deep`) no usa cuenta de Claude: usa su API key; funciona igual con cualquier cuenta.

Pruebas del 2026-11-27: `claude-sonnet` con cuenta 1 respondió "hola"; con cuenta 3 respondió
"Not logged in" (falta su `/login` CLI); `claude-deep` respondió "hola" (23:28 UTC, horario económico).

## 6. Qué se verificó y qué no

Verificado:
- Principal, Cuenta2 y Cuenta3 abiertas a la vez, cada una con su cuenta; las sesiones persisten.
- Desde el chat de Cuenta3: PowerShell de Windows (Windows-MCP), lectura de una carpeta conectada,
  Chrome del usuario (extensión Claude in Chrome), `claude-deep`.
- `CLAUDE_CONFIG_DIR` llega a procesos hijos y a procesos ocultos lanzados con `Start-Process`.
- `Vigia.ps1` (reapertura tras actualización): probado con pruebas unitarias (48 aserciones, hora
  simulada), no con una actualización real.

No verificado / límites conocidos:
- **Cowork en varias instancias a la vez: SI funciona (corregido el 2026-11-27).** Una primera prueba
  dio `HYPERVISOR_SERVICE_ERROR` y se creyo que la maquina virtual era unica. La prueba posterior lo
  desmintio: con Principal, Cuenta3 y Cuenta4 usando Cowork hubo 3 maquinas virtuales (`vmwp`)
  conviviendo, y cada instancia creo un archivo en una carpeta del PC (verificado en disco).
  Cuenta2 no se probo (limite de uso vencido). Dispatch con varias instancias: Pablo reporta que le
  llegan notificaciones de cada cuenta desde el celular; no se midio. La prueba de trabajo simultaneo
  (bucle de 60 s en las 3 a la vez) quedo sin hacer; no es necesaria para usar el sistema.
- Navegador integrado de Claude en las instancias secundarias: no probado.
- `deep.ps1 -Detach` completo con una cuenta secundaria: pendiente del `/login` CLI.
- Comportamiento tras una actualización de Claude Desktop: no probado (el icono de los accesos puede
  requerir reinstalar; si la app dejara de respetar `--user-data-dir` esto deja de funcionar).
  `Vigia.ps1` solo funciona si las cuentas se abrieron con los accesos o con `Launch.ps1`; no se
  probó durante una actualización real. Límite conocido: una cuenta cerrada a mano menos de 3 minutos
  antes de una actualización será reabierta por el vigía.
- La copia de `settings.json` por cuenta no se actualiza sola si cambia el original.
- `claude-deep` no reenvía la entrada por tubería: usar `claude-deep -p "texto"`, no `"texto" | claude-deep`.
- Separar perfiles no es una barrera de seguridad: todo corre con el mismo usuario de Windows.

## 7. Cómo deshacerlo

1. Configuración → Aplicaciones predeterminadas → protocolo CLAUDE → volver a elegir **Claude**.
2. Cerrar las ventanas secundarias.
3. Ejecutar `Documentos\claude-multi-instance\bin\Remove-Shortcuts.ps1`: además de los accesos,
   detiene el vigía y borra `bin\vigia-estado.json` y `vigia.log`.

Se conservan perfiles, sesiones y respaldos; el controlador adicional queda registrado pero sin
seleccionar. No borrar `Claude-Data` ni las carpetas de perfil sin revisar antes su contenido.

## 8. Propuesta para cuando entre a la Metodología (pendiente, no implementado)

- Módulo opcional del instalador: `instalar-semilla.ps1 -MultiCuenta` (apagado por defecto,
  recordado en `usuario.json`; `-SinMultiCuenta` lo retira). Motivo: toca el registro y requiere un
  paso manual en Windows.
- `pbravot-cuenta.ps1` dentro de `pbravot\`, cargado por `pbravot-perfil.ps1` solo si el módulo está
  activo; parámetro explícito `-Cuenta N` en `deep.ps1`, `paralelo.ps1` y `qa*.ps1`, anotado en
  AUTO-LOG; el instalador actualiza el `settings.json` de cada cuenta en cada corrida.
- Protocolo `PBRAVOT-MULTICUENTA.md`. Regla decidida por Pablo: **varios Directores pueden trabajar
  el mismo proyecto, pero nunca al mismo tiempo.**
  - Candado `.pbravot/director.lock` (fuera de git) con cuenta y hora. Si existe y es de otro
    Director, no se entra y se avisa a Pablo.
  - Al soltar el proyecto: ningún Programador corriendo, worktrees integrados o anotados, sección
    "Traspaso" en `CONTEXT-CLAUDE-CHAT.md`; luego se borra el candado.
  - El siguiente Director lee Traspaso, AUTO-LOG, BUGS y `git log` antes de seguir.
  - El dueño del candado actualiza la hora en cada slice; un candado viejo no se rompe solo:
    gate humano. Umbral por decidir (sugerido: 2 horas).
  - Push, deploy y AUTO-LOG: siempre el Director que tiene el candado.
- Parametrizar `Install.ps1` (nombre del usuario y cantidad de cuentas) y agregar pruebas en
  `pbravot\pruebas` para `claude-cuenta` y `Route.ps1`.