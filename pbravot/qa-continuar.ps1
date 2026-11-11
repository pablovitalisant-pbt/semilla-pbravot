# qa-continuar.ps1 - Genera el encargo de continuacion de un barrido INCOMPLETO (Metodo pBravoT).
# Toma lo que la auditoria marco como no visitado / no probado y arma un encargo nuevo que pide
# SOLO eso. La auditoria de la continuacion suma la cobertura de todas las corridas anteriores.
#
# Uso: qa-continuar.ps1 -Repo <repo> -Name <corrida-anterior> -Nuevo <nombre-nuevo> [-DtDir <ruta>] [-MaxItems 40]
# Luego: qa.ps1 -Repo <repo> -Name <nombre-nuevo> -Detach
param(
    [Parameter(Mandatory = $true)][string]$Repo,
    [Parameter(Mandatory = $true)][string]$Name,
    [Parameter(Mandatory = $true)][string]$Nuevo,
    [string]$DtDir = '',
    [int]$MaxItems = 40
)
$ErrorActionPreference = 'Stop'
$Repo = (Resolve-Path $Repo).Path
if ($DtDir -eq '') { $DtDir = Join-Path (Split-Path $Repo -Parent) '_dt' }
$qaDir = Join-Path $DtDir 'qa'
$logDir = Join-Path $DtDir 'logs'
$encPrev = Join-Path $qaDir "$Name.md"
$audPrev = Join-Path $logDir "qa-$Name.auditoria.txt"
foreach ($f in $encPrev, $audPrev) { if (-not (Test-Path $f)) { throw "No existe $f" } }
$enc = [IO.File]::ReadAllText($encPrev, [Text.Encoding]::UTF8).Replace("`r`n", "`n")
$aud = Get-Content $audPrev

$pantallas = @($aud | Where-Object { $_ -match '^problema=barrido: pantalla sin visitar (.+)$' } | ForEach-Object { $Matches[1] })
$elementos = @($aud | Where-Object { $_ -match '^problema=barrido: elemento sin probar (.+)$' } | ForEach-Object { $Matches[1] })
if ($pantallas.Count -eq 0 -and $elementos.Count -eq 0) { "nada_pendiente=1 (la corrida $Name no dejo cobertura pendiente)"; exit 0 }
$elementos = @($elementos | Select-Object -First $MaxItems)

# Secciones a conservar: Entorno y cabecera de Barrido (sin casos: ya se evaluaron)
$entorno = ([regex]::Match($enc, '(?s)## Entorno.*?(?=\n## )')).Value
$barrido = ([regex]::Match($enc, '(?s)## Barrido.*?(?=\n## |\z)')).Value
$barrido = ($barrido -split "`n" | Where-Object { $_ -notmatch '^-\s*(Continua|Pendientes de esta corrida):' -and $_ -notmatch '^\s+- (pantalla|elemento) ' }) -join "`n"
$cadena = @()
$mc = [regex]::Match($enc, '(?m)^-\s*Continua:\s*(.+)$'); if ($mc.Success) { $cadena += ($mc.Groups[1].Value -split '[,\s]+' | Where-Object { $_ }) }
$cadena += $Name

$lista = @()
foreach ($p in $pantallas) { $lista += "  - pantalla $p (visitala y prueba todos sus elementos)" }
foreach ($e in $elementos) { $lista += "  - elemento $e" }

$texto = $entorno.TrimEnd() + "`n`n" + $barrido.TrimEnd() + "`n" +
    "- Continua: " + ($cadena -join ', ') + "`n" +
    "- Pendientes de esta corrida (prueba SOLO estos; las corridas anteriores ya cubrieron el resto. Registra cada uno en la tabla ## Barrido con su ruta y su nombre visible; en ## Faltantes agrega solo lo nuevo):`n" +
    ($lista -join "`n") + "`n"
$dest = Join-Path $qaDir "$Nuevo.md"
[IO.File]::WriteAllText($dest, $texto, (New-Object Text.UTF8Encoding $false))
"encargo=$dest"
"continua=$($cadena -join ', ')"
"pantallas_pendientes=$($pantallas.Count) elementos_pendientes=$($elementos.Count)"
