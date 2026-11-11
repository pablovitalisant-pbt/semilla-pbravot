# Prueba qa-entorno levantar: levantar.ps1 generado sin secretos y el hijo hereda el entorno.
$ErrorActionPreference = 'Stop'
function Assert($c, [string]$m) { if (-not $c) { Write-Host "FALLA: $m"; exit 1 }; Write-Host "ok: $m" }
$utf8 = New-Object Text.UTF8Encoding $false
$root = Join-Path $env:TEMP ('pbravot-ent-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
$repo = Join-Path $root 'repo'; New-Item -ItemType Directory -Force -Path (Join-Path $repo '.pbravot') | Out-Null

$l = New-Object Net.Sockets.TcpListener([Net.IPAddress]::Loopback, 0); $l.Start()
$puerto = $l.LocalEndpoint.Port; $l.Stop()

$server = @'
const http = require('http');
const url = new URL(process.env.DATABASE_URL);
require('fs').appendFileSync(__dirname + '/server.log', 'host=' + url.hostname + '\n');
http.createServer((q, s) => s.end('ok')).listen(process.env.PORT, '127.0.0.1');
'@
[IO.File]::WriteAllText((Join-Path $repo 'server.js'), $server, $utf8)
[IO.File]::WriteAllText((Join-Path $repo 'package.json'), '{"name":"prueba","version":"1.0.0","scripts":{"dev":"node server.js"}}', $utf8)
[IO.File]::WriteAllText((Join-Path $repo '.env'), "DATABASE_URL=postgres://produser:prodpass@prod.host/db`nTEST_DATABASE_URL=postgres://secretuser:secretpass@db-test.local/db`n", $utf8)
$cfg = '{"url":"http://127.0.0.1:' + $puerto + '","comando":"node server.js","envDesde":{"DATABASE_URL":"TEST_DATABASE_URL"},"env":{"PORT":"' + $puerto + '"},"produccion":[],"preview":[],"timeoutSeg":60}'
[IO.File]::WriteAllText((Join-Path $repo '.pbravot\qa-entorno.json'), $cfg, $utf8)

$ent = Join-Path $PSScriptRoot '..\qa-entorno.ps1'
$o = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $ent -Repo $repo -Accion levantar -DtDir $root 2>&1 | ForEach-Object { "$_" })
Assert (@($o | Where-Object { $_ -match '^levantado=http' }).Count -eq 1) "levantado: $($o -join ' | ')"

$lz = [IO.File]::ReadAllText((Join-Path $root 'qa\entorno\levantar.ps1'), [Text.Encoding]::UTF8)
Assert ($lz -notmatch '://') 'levantar.ps1 no contiene URLs'
Assert ($lz -notmatch '(?i)password|secretpass|prodpass') 'levantar.ps1 no contiene secretos'
Start-Sleep 1
$slog = [IO.File]::ReadAllText((Join-Path $repo 'server.log'), [Text.Encoding]::UTF8)
Assert ($slog -match 'host=db-test\.local') "el servidor hijo heredo DATABASE_URL: $($slog.Trim())"

& powershell -NoProfile -ExecutionPolicy Bypass -File $ent -Repo $repo -Accion detener -DtDir $root 2>&1 | Out-Null
Start-Sleep 1
Assert (-not (Get-NetTCPConnection -LocalPort $puerto -State Listen -ErrorAction SilentlyContinue)) 'detener libera el puerto'
Remove-Item $root -Recurse -Force -ErrorAction SilentlyContinue
Write-Host 'RESULTADO: entorno-levantar OK'
exit 0
