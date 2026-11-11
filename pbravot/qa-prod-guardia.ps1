# qa-prod-guardia.ps1 - Hook PreToolUse del humo en produccion (Metodo pBravoT).
# Claude Code lo ejecuta antes de cada browser_navigate del agente. Bloquea (exit 2):
#   - cualquier host distinto del de produccion declarado
#   - rutas que por GET pueden cambiar algo (logout, borrar, confirmar, pagar, etc.)
#   - rutas excluidas por el proyecto (PBRAVOT_PROD_EXCLUIR, regex)
$ErrorActionPreference = 'Stop'
try {
    $j = [Console]::In.ReadToEnd() | ConvertFrom-Json
    $url = [string]$j.tool_input.url
    $permitido = ([string]$env:PBRAVOT_PROD_HOST).ToLower()
    if (-not $permitido) { [Console]::Error.WriteLine('pbravot: falta PBRAVOT_PROD_HOST'); exit 2 }
    $u = [Uri]$url
    if ($u.Scheme -ne 'https' -or $u.Host.ToLower() -ne $permitido) {
        [Console]::Error.WriteLine("pbravot solo lectura: navegacion fuera de produccion bloqueada ($url). Solo https://$permitido")
        exit 2
    }
    $peligro = '(?i)(log-?out|sign-?out|salir|cerrar-?sesion|delete|borrar|eliminar|remove|destroy|anular|cancel|confirm|unsubscribe|pagar|pay|checkout|reset|verify|activar|desactivar|aprobar|rechazar|/api/)'
    if ($u.PathAndQuery -match $peligro) {
        [Console]::Error.WriteLine("pbravot solo lectura: ruta bloqueada por posible efecto ($($u.PathAndQuery)). Saltala y anotala en Limitaciones.")
        exit 2
    }
    if ($env:PBRAVOT_PROD_EXCLUIR -and $u.PathAndQuery -match $env:PBRAVOT_PROD_EXCLUIR) {
        [Console]::Error.WriteLine("pbravot solo lectura: ruta excluida por el proyecto ($($u.PathAndQuery)).")
        exit 2
    }
    exit 0
} catch {
    [Console]::Error.WriteLine("pbravot solo lectura: no se pudo validar la navegacion ($($_.Exception.Message))")
    exit 2
}
