# qa-prod-sesion.ps1 - Guarda, cifrada con DPAPI, la sesion de una cuenta de SOLO LECTURA en
# produccion para el humo post-deploy (Metodo pBravoT).
# La persona inicia sesion ella misma en una ventana de navegador: la contrasena nunca pasa por
# la IA ni queda en archivos. Se guardan solo las cookies de sesion, cifradas para este usuario
# de Windows en %LOCALAPPDATA%\pbravot\secrets.
#
# Uso: qa-prod-sesion.ps1 -Repo <repo> [-Ruta /login] [-Borrar]
# Usa una cuenta dedicada con el rol de menos permisos (nunca la cuenta de un administrador).
param(
    [Parameter(Mandatory = $true)][string]$Repo,
    [string]$Ruta = '/login',
    [switch]$Borrar,
    [switch]$PruebaAuto   # solo para probar el script: guarda sin esperar el inicio de sesion
)
$ErrorActionPreference = 'Stop'
$Repo = (Resolve-Path $Repo).Path
. (Join-Path $PSScriptRoot 'pbravot-perfil.ps1')
$secName = 'PBRAVOT_PROD_SESION_' + (((Split-Path $Repo -Leaf) -replace '[^A-Za-z0-9]', '_').ToUpper())
$secFile = Get-PBravoTSecretPath $secName
if ($Borrar) { Remove-Item $secFile -Force -ErrorAction SilentlyContinue; "sesion borrada: $secName"; exit 0 }

$cfg = [IO.File]::ReadAllText((Join-Path $Repo '.pbravot\qa-entorno.json'), [Text.Encoding]::UTF8) | ConvertFrom-Json
if (-not $cfg.humoProd -or -not $cfg.humoProd.url) { throw 'qa-entorno.json no tiene "humoProd.url"' }
$url = ([string]$cfg.humoProd.url).TrimEnd('/') + $Ruta

# playwright-core que trae Playwright MCP (lo deja instalado instalar-semilla.ps1)
$pwPkg = Get-ChildItem (Join-Path $env:LOCALAPPDATA 'npm-cache\_npx') -Recurse -Depth 4 -Filter package.json -ErrorAction SilentlyContinue |
    Where-Object { $_.FullName -match '\\@playwright\\mcp\\package\.json$' -and (Get-Content $_.FullName -Raw) -match '"version":\s*"0\.0\.85"' } | Select-Object -First 1
if (-not $pwPkg) { throw 'No encuentro Playwright MCP 0.0.85. Ejecuta instalar-semilla.ps1 primero.' }
$core = Join-Path (Split-Path (Split-Path (Split-Path $pwPkg.FullName))) 'playwright-core'
if (-not (Test-Path $core)) { throw "No encuentro playwright-core en $core" }

$browser = 'msedge'
foreach ($c in "$env:ProgramFiles\Google\Chrome\Application\chrome.exe", "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe", "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe") { if (Test-Path $c) { $browser = 'chrome'; break } }

$tmp = Join-Path $env:TEMP ("pbravot-sesion-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tmp | Out-Null
$js = Join-Path $tmp 'sesion.js'; $estado = Join-Path $tmp 'estado.json'
@'
const { chromium } = require(process.argv[2]);
(async () => {
  const auto = process.argv[6] === 'auto';
  const b = await chromium.launch({ channel: process.argv[3], headless: auto });
  const ctx = await b.newContext();
  const p = await ctx.newPage();
  await p.goto(process.argv[4]);
  if (!auto) {
    console.log('Inicia sesion en la ventana con la cuenta de SOLO LECTURA.');
    console.log('Cuando veas la app ya dentro, vuelve aqui y presiona Enter.');
    await new Promise(r => process.stdin.once('data', r));
  }
  await ctx.storageState({ path: process.argv[5] });
  console.log('url_final=' + p.url());
  await b.close();
  process.exit(0);
})().catch(e => { console.error(e.message); process.exit(1); });
'@ | Set-Content -Path $js -Encoding ASCII
try {
    $modo = if ($PruebaAuto) { 'auto' } else { 'manual' }
    & node $js $core $browser $url $estado $modo
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $estado)) { throw 'no se pudo guardar la sesion' }
    $s = Get-Content $estado -Raw | ConvertFrom-Json
    $cookies = @($s.cookies).Count
    Set-PBravoTSecret -Name $secName -Value (ConvertTo-PBravoTSecure ([IO.File]::ReadAllText($estado)))
    "sesion guardada cifrada: $secName (cookies=$cookies)"
    if ($cookies -eq 0) { 'AVISO: no hay cookies; parece que no se inicio sesion.' }
} finally {
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
