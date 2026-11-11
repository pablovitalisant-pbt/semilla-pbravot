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
#   "esquemaMinimo": { "var": "DATABASE_URL", "tablas": ["usuarios"] },  opcional: tablas que deben
#        existir en la base de esa variable; si falta alguna, no levanta (base de pruebas vacia)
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

# Las variables de prueba viven SOLO en el entorno de este proceso: Start-Process y los hijos
# las heredan. Los .ps1 generados no contienen valores (nada de secretos en texto plano).
function Set-EnvProceso($envFinal) {
    foreach ($k in $envFinal.Keys) { [Environment]::SetEnvironmentVariable($k, [string]$envFinal[$k], 'Process') }
    [Environment]::SetEnvironmentVariable('PBRAVOT_QA_DIR', $qaDir, 'Process')
}

function Get-Lanzador([string]$cmd, [string]$log) {
    $s = New-Object Text.StringBuilder
    [void]$s.AppendLine("Set-Location '" + $Repo + "'")
    [void]$s.AppendLine("cmd /c `"$cmd`" *> '" + $log + "'")
    [void]$s.AppendLine("'exit=' + `$LASTEXITCODE | Add-Content '" + $log + "'")
    return $s.ToString()
}

function New-ConsultorEsquema([string]$Repo, [string]$Js, [string]$Var) {
    $neon = Test-Path (Join-Path $Repo 'node_modules\@neondatabase\serverless\package.json')
    $pg = Test-Path (Join-Path $Repo 'node_modules\pg\package.json')
    if (-not $neon -and -not $pg) { return $null }
    return {
        param([string]$tabla)
        $o = (@(& node $Js $Repo $Var $tabla 2>$null) -join '').Trim()
        if ($o -eq 'existe') { return $true }
        if ($o -eq 'falta') { return $false }
        throw "GUARDA: no se pudo consultar el esquema de $Var ($o). No se levanta."
    }.GetNewClosure()
}

# Devuelve las tablas que faltan. $Consultar recibe el nombre de tabla y devuelve $true si existe;
# se inyecta en las pruebas para simular "tablas faltantes" sin red.
function Get-FaltantesEsquema($Cfg, [scriptblock]$Consultar) {
    if (-not $Cfg.esquemaMinimo) { return @() }
    $tablas = @($Cfg.esquemaMinimo.tablas | Where-Object { $_ })
    if (-not $tablas.Count) { return @() }
    return @($tablas | Where-Object { -not (& $Consultar $_) })
}

if ($env:PBRAVOT_QA_SOLO_FUNCIONES -eq '1') { return }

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
Set-EnvProceso $envFinal
@(Invoke-Git status --porcelain) | Set-Content (Join-Path $entDir 'git-antes.txt') -Encoding utf8

# Base de pruebas con esquema: mejor abortar aqui que fallar mas tarde en preparar o en el agente.
if ($cfg.esquemaMinimo) {
    $varEsq = [string]$cfg.esquemaMinimo.var
    if (-not $varEsq -or -not $envFinal.ContainsKey($varEsq)) { throw "GUARDA: esquemaMinimo usa $varEsq y no tiene valor para el entorno de pruebas" }
    $js = Join-Path $entDir 'esquema-check.mjs'
    $jsTxt = @'
import { createRequire } from 'node:module';
const [repo, variable, tabla] = process.argv.slice(2);
const req = createRequire(repo + '/package.json');
let neon = null, Pg = null;
try { const m = req('@neondatabase/serverless'); if (m && m.neon) neon = m.neon; } catch {}
if (!neon) { try { const m = req('pg'); if (m && m.Client) Pg = m.Client; } catch {} }
if (!neon && !Pg) { console.log('sin_driver'); process.exit(0); }
const url = process.env[variable];
if (!url) { console.log('sin_url'); process.exit(0); }
const sql = "select 1 from pg_class c join pg_namespace n on n.oid = c.relnamespace where c.relname = $1 and c.relkind in ('r','p','v','m','f') and n.nspname not in ('pg_catalog','information_schema') limit 1";
let existe = false;
const sinUrl = (s) => String(s).replace(/(?:postgres(?:ql)?):\/\/\S+/gi, '[url]');
try {
  if (neon) {
    const q = neon(url);
    // @neondatabase/serverless 1.x: solo q.query(texto, params). 0.x: llamada directa q(texto, params).
    const consultar = (q && typeof q.query === 'function') ? (t, p) => q.query(t, p) : (t, p) => q(t, p);
    const r = tabla.includes('.') ? await consultar('select to_regclass($1) as r', [tabla]) : await consultar(sql, [tabla]);
    existe = r.length > 0 && (tabla.includes('.') ? !!r[0].r : true);
  } else {
    const c = new Pg({ connectionString: url });
    await c.connect();
    try {
      const r = tabla.includes('.') ? await c.query('select to_regclass($1) as r', [tabla]) : await c.query(sql, [tabla]);
      existe = tabla.includes('.') ? !!(r.rows[0] && r.rows[0].r) : r.rowCount > 0;
    } finally { await c.end(); }
  }
} catch (e) {
  const code = (e && (e.code || e.name)) || 'error';
  const msg = sinUrl(e && e.message ? e.message : e).replace(/\s+/g, ' ').trim().slice(0, 120);
  console.log('error=' + code + ':' + msg);
  process.exit(0);
}
console.log(existe ? 'existe' : 'falta');
'@
    [IO.File]::WriteAllText($js, $jsTxt, $utf8)
    $cons = New-ConsultorEsquema -Repo $Repo -Js $js -Var $varEsq
    if ($null -eq $cons) { "esquema=omitido (sin pg ni @neondatabase/serverless en el repo)" }
    else {
        $faltan = @(Get-FaltantesEsquema -Cfg $cfg -Consultar $cons)
        if ($faltan.Count) {
            "levantado=NO motivo=base de pruebas sin esquema (faltan: $($faltan -join ', ')). Resetear la rama de pruebas desde su padre."
            exit 1
        }
        "esquema=ok"
    }
}

$log = Join-Path $entDir 'servidor.log'
$lanz = Join-Path $entDir 'levantar.ps1'
[IO.File]::WriteAllText($lanz, (Get-Lanzador $cfg.comando $log), $utf8)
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
    [IO.File]::WriteAllText($plan, (Get-Lanzador $cfg.preparar $plog), $utf8)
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
