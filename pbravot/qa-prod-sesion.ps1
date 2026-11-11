# qa-prod-sesion.ps1 - Deja iniciada la sesion de un rol en el NAVEGADOR DE QA (Metodo pBravoT).
# El navegador de QA es un Chrome/Edge aparte con perfil propio, uno por rol, en
# %LOCALAPPDATA%\pbravot\navegador-qa\<rol>. Funciona como tu navegador: la sesion queda
# iniciada y la app la renueva sola cada vez que el humo entra. Es aparte de tu Chrome para que
# el agente no tenga acceso a tus otras cuentas (correo, banco, etc.).
# La persona inicia sesion ella misma: la contrasena nunca pasa por la IA ni queda en archivos.
# Se hace UNA vez por app y rol (y de nuevo solo si la sesion se cierra).
#
# Uso: qa-prod-sesion.ps1 -Repo <repo> -Rol <rol> [-Ruta /login]
#      qa-prod-sesion.ps1 -Repo <repo> -Rol <rol> -Importar <json storage-state>   (migracion)
#      qa-prod-sesion.ps1 -Repo <repo> -Rol <rol> -Olvidar   (saca esta app del perfil del rol)
param(
    [Parameter(Mandatory = $true)][string]$Repo,
    [Parameter(Mandatory = $true)][string]$Rol,
    [string]$Ruta = '/login',
    [string]$Importar = '',
    [switch]$Olvidar
)
$ErrorActionPreference = 'Stop'
$Repo = (Resolve-Path $Repo).Path
$cfg = [IO.File]::ReadAllText((Join-Path $Repo '.pbravot\qa-entorno.json'), [Text.Encoding]::UTF8) | ConvertFrom-Json
if (-not $cfg.humoProd -or -not $cfg.humoProd.url) { throw 'qa-entorno.json no tiene "humoProd.url"' }
$rolesCfg = @(); if ($cfg.humoProd.roles) { $rolesCfg = @($cfg.humoProd.roles.PSObject.Properties | ForEach-Object { $_.Name }) }
if ($rolesCfg -notcontains $Rol) { throw "El rol '$Rol' no esta en humoProd.roles ($($rolesCfg -join ', '))" }
$base = ([string]$cfg.humoProd.url).TrimEnd('/')
$hostP = ([Uri]$base).Host.ToLower()
$perfil = Join-Path $env:LOCALAPPDATA ('pbravot\navegador-qa\' + (($Rol -replace '[^A-Za-z0-9]', '_').ToLower()))
$marca = Join-Path $perfil 'pbravot-apps.txt'
New-Item -ItemType Directory -Force -Path $perfil | Out-Null

if ($Olvidar) {
    if (Test-Path $marca) { (Get-Content $marca | Where-Object { $_ -ne $hostP }) | Set-Content $marca -Encoding ASCII }
    "app $hostP olvidada para el rol $Rol (inicia sesion de nuevo para volver a usarla)"; exit 0
}

# playwright-core que trae Playwright MCP (lo deja instalado instalar-semilla.ps1)
$pwPkg = Get-ChildItem (Join-Path $env:LOCALAPPDATA 'npm-cache\_npx') -Recurse -Depth 4 -Filter package.json -ErrorAction SilentlyContinue |
    Where-Object { $_.FullName -match '\\@playwright\\mcp\\package\.json$' -and (Get-Content $_.FullName -Raw) -match '"version":\s*"0\.0\.85"' } | Select-Object -First 1
if (-not $pwPkg) { throw 'No encuentro Playwright MCP 0.0.85. Ejecuta instalar-semilla.ps1 primero.' }
$core = Join-Path (Split-Path (Split-Path (Split-Path $pwPkg.FullName))) 'playwright-core'
$browser = 'msedge'
foreach ($c in "$env:ProgramFiles\Google\Chrome\Application\chrome.exe", "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe", "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe") { if (Test-Path $c) { $browser = 'chrome'; break } }

$tmp = Join-Path $env:TEMP ("pbravot-sesion-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tmp | Out-Null
$js = Join-Path $tmp 'sesion.js'
@'
const { chromium } = require(process.argv[2]);
const fs = require('fs');
(async () => {
  const [ , , core, channel, perfil, url, rol, importar, hostP ] = process.argv;
  const auto = importar && importar !== '-';
  const ctx = await chromium.launchPersistentContext(perfil, { channel, headless: !!auto });
  if (auto) {
    const s = JSON.parse(fs.readFileSync(importar, 'utf8'));
    await ctx.addCookies((s.cookies || []).filter(c => (c.domain || '').replace(/^\./, '').endsWith(hostP)));
  } else {
    const p = ctx.pages()[0] || await ctx.newPage();
    await p.goto(url);
    if (new URL(p.url()).pathname !== new URL(url).pathname) {
      console.log('Ya hay sesion iniciada en el navegador de QA para este rol (' + p.url() + ').');
    } else {
      console.log('Inicia sesion en la ventana con una cuenta del rol: ' + rol);
      console.log('Cuando veas la app ya dentro, vuelve aqui y presiona Enter.');
      await new Promise(r => process.stdin.once('data', r));
    }
  }
  const p2 = ctx.pages()[0] || await ctx.newPage();
  await p2.goto(url);
  const dentro = new URL(p2.url()).pathname !== new URL(url).pathname;
  console.log('dentro=' + dentro + ' url=' + p2.url());
  await ctx.close();
  process.exit(dentro ? 0 : 3);
})().catch(e => { console.error(e.message); process.exit(1); });
'@ | Set-Content -Path $js -Encoding ASCII
try {
    $imp = '-'
    if ($Importar) { $imp = Join-Path $tmp 'importar.json'; Copy-Item $Importar $imp }
    & node $js $core $browser $perfil ($base + $Ruta) $Rol $imp $hostP
    $rc = $LASTEXITCODE
    if ($rc -eq 0) {
        $apps = @(); if (Test-Path $marca) { $apps = @(Get-Content $marca) }
        if ($apps -notcontains $hostP) { ($apps + $hostP) | Set-Content $marca -Encoding ASCII }
        "listo: el navegador de QA del rol $Rol tiene la sesion iniciada en $hostP"
    } elseif ($rc -eq 3) { 'AVISO: la app sigue mostrando el login; no quedo la sesion iniciada. Repite el comando.'; exit 3 }
    else { throw 'no se pudo abrir el navegador de QA' }
} finally {
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
