# BUGS.md — Registro de bugs resueltos (semilla pBravoT)

Protocolo: `~/.claude/PBRAVOT-DEBUGGING.md` (Fase 6). Una entrada por bug, la más nueva arriba.

## 2026-12-06 — Ventanas de PowerShell visibles al abrir Claude Desktop con los accesos multi-instancia
- Tipo: E (entorno: Windows 11 delega las consolas a Windows Terminal)
- Causa raíz: con la terminal por defecto en "dejar que Windows decida" (Terminal 1.25), toda consola nueva abre una pestaña visible; el argumento `-WindowStyle Hidden` de powershell.exe no lo evita. `Launch.ps1` lanzaba `Vigia.ps1` (bucle permanente) con `Start-Process` sin su parámetro `-WindowStyle Hidden`: la ventana quedaba abierta. Reproducido por el Director contando procesos `OpenConsole`: sin el parámetro 2 -> 3, con el parámetro 2 -> 2; `.lnk` estilo 1 -> 3, estilo 7 -> 2; `conhost.exe --headless` -> 2.
- Fix aplicado: `-WindowStyle Hidden` como parámetro de `Start-Process` en `Launch.ps1:30` y `Vigia.ps1:261`; accesos directos con `WindowStyle=7` y manejador de URL con `conhost.exe --headless` (`Install.ps1`); caso 17 estático en `probar-vigia.ps1`.
- Zona frágil: todo lanzamiento oculto de un programa de consola. Regla: ocultar con el parámetro de `Start-Process` (o `.lnk` estilo 7, o `conhost --headless`), nunca solo con `-WindowStyle Hidden` dentro de los argumentos de powershell.exe. Los scripts de `pbravot/` ya lo cumplían (`espera.ps1:61`, `pbravot-comun.ps1:49`, `qa-entorno.ps1:225`).
- Commit: `3f33684`

## 2026-12-05 — deep.ps1 da 401 en DeepSeek cuando se lanza desde la app de escritorio de Claude
- Tipo: C (integración externa) + E (entorno)
- Causa raíz: la consola de la app hereda `CLAUDE_CODE_ENTRYPOINT=claude-desktop`; con esa variable `claude` usa el token OAuth de Anthropic (`~/.claude/.credentials.json`) en vez de `ANTHROPIC_AUTH_TOKEN` y lo envía a `api.deepseek.com` (401 tras ~270 s de renovar y reintentar).
- Fix aplicado: `Set-PBravoTDeepEnv` (`pbravot/pbravot-perfil.ps1`) quita `CLAUDE_CODE_ENTRYPOINT`; caso 10 en `pbravot/pruebas/probar-perfil.ps1`.
- Zona frágil: el entorno heredado por `claude` en `deep.ps1`. No agregar `CLAUDE_CODE_ENTRYPOINT` a `Get-PBravoTModelVars` (el modo sonnet debe conservarla y `Set-PBravoTDeepEnv` le asignaría `deepseek-flash`). Ante un 401 de DeepSeek, comparar la terminación de la key reportada con el `accessToken` de `.credentials.json`, sin mostrar valores.
- Commit: `fe18755`
