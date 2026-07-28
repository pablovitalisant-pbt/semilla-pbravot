# instalar-semilla.ps1
# Instala la semilla PBT-IA en ~/.claude/
# Ejecutar una sola vez por maquina.

$destino = "$HOME\.claude"

New-Item -ItemType Directory -Force -Path $destino | Out-Null

$repo = Split-Path $MyInvocation.MyCommand.Path

# Archivos a copiar
$archivos = @(
    @{ origen = "$repo\CLAUDE.md";                                  destino = "$destino\CLAUDE.md" },
    @{ origen = "$repo\PBT-IA-DEBUGGING.md";                        destino = "$destino\PBT-IA-DEBUGGING.md" },
    @{ origen = "$repo\PBT-IA-PUNTOS-REVISION.md";                  destino = "$destino\PBT-IA-PUNTOS-REVISION.md" },
    @{ origen = "$repo\FASE-B-REFORMULADA.md";                      destino = "$destino\FASE-B-REFORMULADA.md" },
    @{ origen = "$repo\SESION-0-ACTUALIZACIONES-DEBUGGING.md";      destino = "$destino\SESION-0-ACTUALIZACIONES-DEBUGGING.md" },
    @{ origen = "$repo\PBT-IA-AUTO.md";                             destino = "$destino\PBT-IA-AUTO.md" }
)

# Verificar que todos los archivos origen existen
$faltantes = 0
foreach ($a in $archivos) {
    if (-not (Test-Path $a.origen)) {
        Write-Host "FALTA: $($a.origen)" -ForegroundColor Red
        $faltantes++
    }
}
if ($faltantes -gt 0) {
    Write-Host "Abortando: $faltantes archivo(s) faltante(s)." -ForegroundColor Red
    exit 1
}

# Advertir si ya existe CLAUDE.md
if (Test-Path "$destino\CLAUDE.md") {
    Write-Host "ADVERTENCIA: Ya existe $destino\CLAUDE.md" -ForegroundColor Yellow
    $resp = Read-Host "Sobreescribir? (s/n)"
    if ($resp -ne "s") {
        Write-Host "Cancelado." -ForegroundColor Red
        exit 1
    }
}

# Copiar todos los archivos
foreach ($a in $archivos) {
    Copy-Item -Path $a.origen -Destination $a.destino -Force
    Write-Host "OK: $($a.destino)" -ForegroundColor Green
}

Write-Host ""
Write-Host "Semilla PBT-IA instalada correctamente." -ForegroundColor Cyan
Write-Host "Abre cualquier proyecto con: claude ."