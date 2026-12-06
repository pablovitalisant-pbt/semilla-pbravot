# BUGS.md — Registro de bugs resueltos (semilla pBravoT)

Protocolo: `~/.claude/PBRAVOT-DEBUGGING.md` (Fase 6). Una entrada por bug, la más nueva arriba.

## 2026-12-05 — deep.ps1 da 401 en DeepSeek cuando se lanza desde la app de escritorio de Claude
- Tipo: C (integración externa) + E (entorno)
- Causa raíz: la consola de la app hereda `CLAUDE_CODE_ENTRYPOINT=claude-desktop`; con esa variable `claude` usa el token OAuth de Anthropic (`~/.claude/.credentials.json`) en vez de `ANTHROPIC_AUTH_TOKEN` y lo envía a `api.deepseek.com` (401 tras ~270 s de renovar y reintentar).
- Fix aplicado: `Set-PBravoTDeepEnv` (`pbravot/pbravot-perfil.ps1`) quita `CLAUDE_CODE_ENTRYPOINT`; caso 10 en `pbravot/pruebas/probar-perfil.ps1`.
- Zona frágil: el entorno heredado por `claude` en `deep.ps1`. No agregar `CLAUDE_CODE_ENTRYPOINT` a `Get-PBravoTModelVars` (el modo sonnet debe conservarla y `Set-PBravoTDeepEnv` le asignaría `deepseek-flash`). Ante un 401 de DeepSeek, comparar la terminación de la key reportada con el `accessToken` de `.credentials.json`, sin mostrar valores.
- Commit: `fe18755`
