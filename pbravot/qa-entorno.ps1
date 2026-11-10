# qa-entorno.ps1 - Entorno de pruebas para la Fase E (QA) del Metodo pBravoT.
# Levanta la app del proyecto apuntando SOLO a recursos de prueba, con guardas que se niegan a
# arrancar si alguna variable termina apuntando a produccion.
#
# Uso:
#   qa-entorno.ps1 -Repo <ruta-repo> -Accion levantar|detener|estado [-DtDir <ruta>]
#
# Configuracion (en el repo, sin secretos): <repo>\.pbravot\qa-entorno.json
# {
#   "url": "http://localhost:3123",              URL de pruebas (local o preview)
#   "comando": "npm run dev -- -p 3123",         como se levanta la app
#   "envArchivos": [".env.local", ".env"],       de donde se leen las variables (primero gana)
#   "envDesde": { "DATABASE_URL": "TEST_DATABASE_URL" },   VAR = valor de OTRA variable
#   "env": { "NEXTAUTH_URL": "http://localhost:3123" },     valores literales
#   "guardas": [ { "var": "DATABASE_URL", "distintoDe": "DATABASE_URL" } ],
#        la variable final no puede apuntar al mismo host que la original de los archivos .env
#   "produccion": ["miapp.vercel.app"],          dominios que QA nunca puede usar
#   "preview": [],                               hosts de preview permitidos para QA
#   "preparar": "node .pbravot/qa-preparar.mjs", opcional: cuentas de prueba / datos conocidos
#   "restaurar": ["next-env.d.ts"],              archivos autogenerados a restaurar al detener
#   "timeoutSeg": 180
# }
# "preparar" corre con las mismas variables del entorno de pruebas y recibe PBRAVOT_QA_DIR
# (carpeta _dt\qa): si crea cuentas, debe escribirlas en %PBRAVOT_QA_DIR%\cuentas.json.
param(
    [Parameter(Mandatory = $true)][string]$Repo,
    [Parameter(Mandatory = $true)][ValidateSet('levantar', 'detener', 'estado')][string]$Accion,
    [string]$DtDir = ''
)
$ErrorActionPreference = 'Stop'
$Repo = (Resolve-Path $Repo).Path
if ($DtDir -eq '') { $DtDir = Join-Path (Split-Path $Repo -Parent) '_dt' }
$qaDir = Join-Path $DtDir 'qa'
$entDir = Join-Path $qaDir 'entorno'
New-Item -ItemType Directory -Force -Path $entDir | Out-Null
$cfgPath = Join-Path $Repo '.pbravot\qa-entorno.json'
if (-not (Test-Path $cfgPath)) { throw "Falta $cfgPath (ver PBRAVOT-QA.md, seccion Entorno QA)" }
$cfg = Get-Content $cfgPath -Raw | ConvertFrom-Json
$uri = [Uri]$cfg.url
$puerto = $uri.Port
$pidFile = Join-Path $entDir 'servidor.pid'
$utf8 = New-Object Text.UTF8Encoding $false

function Invoke-Git {
    $old = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    try { & git -C $Repo @args 2>$null } catch { } finally { $ErrorActionPreference = $old }
}

function Get-Escuchando { [bool](Get-NetTCPConnection -LocalPort $puerto -State Listen -ErrorAction SilentlyContinue) }

function Get-HostDe([string]$v) {
    if (-not $v) { return '' }
    try { $u = [Uri]$v; if ($u.Host) { return $u.Host.ToLower() } } catch { }
    return $v
}

function Read-EnvArchivos {
    $vals = @{}
    $archivos = @('.env.local', '.env')
    if ($cfg.envArchivos) { $archivos = @($cfg.envArchivos) }
    foreach ($a in $archivos) {
        $p = Join-Path $Repo $a
        if (-not (Test-Path $p)) { continue }
        foreach ($l in [IO.File]::ReadAllLines($p)) {
            $t = $l.Trim()
            if ($t -eq '' -or $t.StartsWith('#')) { continue }
            $i = $t.IndexOf('=')
            if ($i -lt 1) { continue }
            $k = $t.Substring(0, $i).Trim()
            $v = $t.Substring($i + 1).Trim().Trim('"').Trim("'")
            if (-not $vals.ContainsKey($k)) { $vals[$k] = $v }
        }
    }
    return $vals
}

function Get-EnvPruebas {
    $orig = Read-EnvArchivos
    $final = @{}
    if ($cfg.envDesde) {
        foreach ($p in $cfg.envDesde.PSObject.Properties) {
            if (-not $orig.ContainsKey($p.Value)) { throw "GUARDA: falta la variable $($p.Value) (fuente de $($p.Name)) en los archivos .env" }
            $final[$p.Name] = $orig[$p.Value]
        }
    }
    if ($cfg.env) { foreach ($p in $cfg.env.PSObject.Properties) { $final[$p.Name] = [string]$p.Value } }
    # Guardas: la variable final no puede apuntar al mismo destino que la original
    foreach ($g in @($cfg.guardas)) {
        if (-not $g) { continue }
        $f = if ($final.ContainsKey($g.var)) { $final[$g.var] } else { $orig[$g.var] }
        $o = $orig[$g.distintoDe]
        if (-not $f) { throw "GUARDA: $($g.var) no tiene valor para el entorno de pruebas" }
        if ($o -and ((Get-HostDe $f) -eq (Get-HostDe $o))) {
            throw "GUARDA: $($g.var) apunta al mismo destino que $($g.distintoDe) original ($(Get-HostDe $o)). Se aborta para no tocar produccion."
        }
    }
    # Ningun valor puede contener un dominio de produccion
    foreach ($k in $final.Keys) {
        foreach ($prod in @($cfg.produccion)) {
            if ($prod -and $final[$k] -match [regex]::Escape($prod)) { throw "GUARDA: $k contiene el dominio de produccion $prod" }
        }
    }
    foreach ($prod in @($cfg.produccion)) {
        if ($prod -and $uri.Host -eq $prod) { throw "GUARDA: la URL de pruebas es un dominio de produccion ($prod)" }
    }
    return $final
}

function Get-Lanzador($envFinal, [string]$cmd, [string]$log) {
    $s = New-Object Text.StringBuilder
    foreach ($k in $envFinal.Keys) { [void]$s.AppendLine("`$env:$k = '" + ($envFinal[$k] -replace "'", "''") + "'") }
    [void]$s.AppendLine("`$env:PBRAVOT_QA_DIR = '" + $qaDir + "'")
    [void]$s.AppendLine("Set-Location '" + $Repo + "'")
    [void]$s.AppendLine("cmd /c `"$cmd`" *> '" + $log + "'")
    [void]$s.AppendLine("'exit=' + `$LASTEXITCODE | Add-Content '" + $log + "'")
    return $s.ToString()
}

if ($Accion -eq 'estado') {
    $vivo = $false
    if (Test-Path $pidFile) { $vivo = [bool](Get-Process -Id ([int](Get-Content $pidFile)) -ErrorAction SilentlyContinue) }
    "url=$($cfg.url)"; "escuchando=$(Get-Escuchando)"; "proceso_vivo=$vivo"
    exit 0
}

if ($Accion -eq 'detener') {
    $ids = @()
    if (Test-Path $pidFile) { $ids += [int](Get-Content $pidFile) }
    $ids += @(Get-NetTCPConnection -LocalPort $puerto -State Listen -ErrorAction SilentlyContinue | Select-Object -ExpandProperty OwningProcess)
    $ErrorActionPreference = 'Continue'
    foreach ($id in ($ids | Where-Object { $_ } | Select-Object -Unique)) {
        if (Get-Process -Id $id -ErrorAction SilentlyContinue) { & taskkill.exe /PID $id /T /F 2>$null | Out-Null }
    }
    Start-Sleep 2
    Remove-Item $pidFile -ErrorAction SilentlyContinue
    # Restaurar archivos autogenerados que estaban limpios antes de levantar
    $antes = Join-Path $entDir 'git-antes.txt'
    $previos = @(); if (Test-Path $antes) { $previos = @(Get-Content $antes) }
    foreach ($f in @($cfg.restaurar)) {
        if (-not $f) { continue }
        $sucio = (Invoke-Git status --porcelain -- $f)
        $estabaSucio = @($previos | Where-Object { $_ -match [regex]::Escape($f) }).Count -gt 0
        if ($sucio -and -not $estabaSucio) { Invoke-Git checkout -- $f | Out-Null; "restaurado=$f" }
    }
    "escuchando=$(Get-Escuchando)"
    "git_pendientes=" + @(Invoke-Git status --porcelain).Count
    exit 0
}

# --- levantar
if (Get-Escuchando) { throw "El puerto $puerto ya esta en uso. Deten lo que lo ocupa o usa -Accion detener." }
$envFinal = Get-EnvPruebas
@(Invoke-Git status --porcelain) | Set-Content (Join-Path $entDir 'git-antes.txt') -Encoding utf8

$log = Join-Path $entDir 'servidor.log'
$lanz = Join-Path $entDir 'levantar.ps1'
[IO.File]::WriteAllText($lanz, (Get-Lanzador $envFinal $cfg.comando $log), $utf8)
$pr = Start-Process powershell.exe -ArgumentList '-NoLogo', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$lanz`"" -WindowStyle Hidden -PassThru
Set-Content $pidFile $pr.Id

$timeout = 180; if ($cfg.timeoutSeg) { $timeout = [int]$cfg.timeoutSeg }
$ok = $false; $t0 = Get-Date
while (((Get-Date) - $t0).TotalSeconds -lt $timeout) {
    Start-Sleep 3
    if (-not (Get-Process -Id $pr.Id -ErrorAction SilentlyContinue)) { break }
    try { $r = Invoke-WebRequest $cfg.url -UseBasicParsing -TimeoutSec 60 -MaximumRedirection 5; if ($r.StatusCode -lt 500) { $ok = $true; break } }
    catch { if ($_.Exception.Response -and [int]$_.Exception.Response.StatusCode -lt 500) { $ok = $true; break } }
}
if (-not $ok) {
    "ERROR: la app no respondio en $($cfg.url) dentro de $timeout s. Ultimas lineas del log:"
    Get-Content $log -Tail 15 -ErrorAction SilentlyContinue
    & $PSCommandPath -Repo $Repo -Accion detener -DtDir $DtDir | Out-Null
    exit 1
}
"levantado=$($cfg.url)"

if ($cfg.preparar) {
    $plog = Join-Path $entDir 'preparar.log'
    $plan = Join-Path $entDir 'preparar.ps1'
    [IO.File]::WriteAllText($plan, (Get-Lanzador $envFinal $cfg.preparar $plog), $utf8)
    & powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File $plan
    $res = Get-Content $plog -ErrorAction SilentlyContinue
    if (-not ($res -match '^exit=0$')) {
        "ERROR: preparar fallo:"; $res | Select-Object -Last 15
        & $PSCommandPath -Repo $Repo -Accion detener -DtDir $DtDir | Out-Null
        exit 1
    }
    "preparado=ok"
    if (Test-Path (Join-Path $qaDir 'cuentas.json')) { "cuentas=$(Join-Path $qaDir 'cuentas.json')" }
}
