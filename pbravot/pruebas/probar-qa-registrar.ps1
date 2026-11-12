# Prueba qa-registrar.ps1: agrupacion de errores de consola iguales y deduplicacion.
$ErrorActionPreference = 'Stop'
function Assert($c, [string]$m) { if (-not $c) { Write-Host "FALLA: $m"; exit 1 }; Write-Host "ok: $m" }
$utf8 = New-Object Text.UTF8Encoding $false
$root = Join-Path $env:TEMP ('pbravot-reg-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
$repo = Join-Path $root 'repo'; New-Item -ItemType Directory -Force -Path $repo | Out-Null
$l = @('## Errores de consola', '')
foreach ($n in 418, 423, 425) {
    foreach ($p in '/admin/caja-config', '/admin/ventas', '/admin/stock', '/admin/clientes') {
        $l += "- JS: Minified React error #$n; visit https://react.dev/errors/$n for the full message ... warnings. ($p)"
    }
}
$l += '- Failed to load resource: the server responded with a status of 401 () (/api/alertas-stock)'
$l += '- Failed to load resource: the server responded with a status of 401 () (/api/otra)'
$l += '- Warning: Function components cannot be given refs. Attempts to access this ref will fail.'
$informe = Join-Path $root 'informe.md'; [IO.File]::WriteAllLines($informe, $l, $utf8)
$run = {
    [int]((@(& (Join-Path $PSScriptRoot '..\qa-registrar.ps1') -Repo $repo -Name 'prueba' -Informe $informe -Veredicto 'BLOQUEADO') |
        Where-Object { $_ -like 'pendientes_nuevos=*' }) -replace 'pendientes_nuevos=', '')
}
$n1 = & $run
Assert ($n1 -eq 6) "primera corrida: 6 pendientes nuevos (fue $n1)"
$txt = [IO.File]::ReadAllText((Join-Path $repo 'QA-REGISTRO.md'), [Text.Encoding]::UTF8)
Assert (([regex]::Matches($txt, '(?m)^- \[ \] \S+ \((media|baja)\) CONSOLA:').Count) -eq 6) 'registro con 6 pendientes CONSOLA'
Assert (([regex]::Matches($txt, '\(en 4 pantallas: /admin/caja-config, /admin/ventas, /admin/stock, /admin/clientes\)').Count) -eq 3) '3 errores React agrupados con (en 4 pantallas: ...)'
Assert ($txt -match '\(/api/alertas-stock\)' -and $txt -match '\(/api/otra\)') 'Failed to load resource conserva el recurso en la clave'
Assert ($txt -match 'CONSOLA: Warning: Function components cannot be given refs\.') 'warning sin ruta queda como CONSOLA: <mensaje>'
$n2 = & $run
Assert ($n2 -eq 0) "segunda corrida: 0 pendientes nuevos (fue $n2)"

# Un BACKLOG sigue vigente (no se repite); un ARREGLADO puede volver (regresion).
$reg = Join-Path $repo 'QA-REGISTRO.md'
$t = [IO.File]::ReadAllText($reg, [Text.Encoding]::UTF8)
$t = $t -replace '(?m)^- \[ \] (\S+ \(media\) CONSOLA: JS: Minified React error #418[^\n]*)$', '- [x] $1 -> ARREGLADO abc1234'
$t = $t -replace '(?m)^- \[ \] (\S+ \(media\) CONSOLA: Warning: Function components[^\n]*)$', '- [x] $1 -> BACKLOG D8'
[IO.File]::WriteAllText($reg, $t, $utf8)
Assert (([regex]::Matches($t, '(?m)^- \[x\] \S+ \(media\) CONSOLA: JS: Minified React error #418')).Count -eq 1) 'React #418 cerrado como ARREGLADO'
Assert (([regex]::Matches($t, '(?m)^- \[x\] \S+ \(media\) CONSOLA: Warning: Function components')).Count -eq 1) 'warning cerrado como BACKLOG'
$n3 = & $run
Assert ($n3 -eq 1) "BACKLOG no se repite; ARREGLADO si se vuelve a registrar: 1 nuevo (fue $n3)"
$txt = [IO.File]::ReadAllText($reg, [Text.Encoding]::UTF8)
Assert (([regex]::Matches($txt, '(?m)^- \[ \] \S+ \(media\) CONSOLA: Warning: Function components')).Count -eq 0) 'el warning en BACKLOG no vuelve abierto'
Assert (([regex]::Matches($txt, '(?m)^- \[ \] \S+ \(media\) CONSOLA: JS: Minified React error #418')).Count -eq 1) 'el React ARREGLADO se volvio a registrar'
Assert (([regex]::Matches($txt, '(?m)^- \[x\] \S+ \(media\) CONSOLA: JS: Minified React error #418[^\n]*-> ARREGLADO')).Count -eq 1) 'el ARREGLADO anterior se conserva'
# MQ-S5: 404 de recursos estaticos agrupados por carpeta.
$root2 = Join-Path $env:TEMP ('pbravot-reg2-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
$repo2 = Join-Path $root2 'repo'; New-Item -ItemType Directory -Force -Path $repo2 | Out-Null
function Lineas([string[]]$rec) { $rec | ForEach-Object { "- Failed to load resource: the server responded with a status of 404 () ($_)" } }
$l2 = @('## Errores de consola', '')
$l2 += Lineas (1..156 | ForEach-Object { "/dxkidwxjl/image/upload/productos/SM$_.jpg" })
$l2 += Lineas '/dxkidwxjl/image/upload/otros/A.jpg', '/dxkidwxjl/image/upload/otros/B.png'
$l2 += Lineas '/api/uno', '/api/dos'
$inf2 = Join-Path $root2 'informe.md'; [IO.File]::WriteAllLines($inf2, $l2, $utf8)
$run2 = {
    [int]((@(& (Join-Path $PSScriptRoot '..\qa-registrar.ps1') -Repo $repo2 -Name 'prueba' -Informe $inf2 -Veredicto 'BLOQUEADO') |
        Where-Object { $_ -like 'pendientes_nuevos=*' }) -replace 'pendientes_nuevos=', '')
}
$m1 = & $run2
Assert ($m1 -eq 4) "estaticos: 4 pendientes (grupo 156 + grupo 2 + 2 api), fue $m1"
$reg2 = Join-Path $repo2 'QA-REGISTRO.md'
$txt = [IO.File]::ReadAllText($reg2, [Text.Encoding]::UTF8)
Assert ($txt -match '\(156 recursos en /dxkidwxjl/image/upload/productos/: SM1\.jpg, SM2\.jpg, SM3\.jpg, SM4\.jpg, SM5\.jpg \+151\)') 'grupo de 156: 5 nombres y +151'
Assert ($txt -match '\(2 recursos en /dxkidwxjl/image/upload/otros/: A\.jpg, B\.png\)') 'grupo de 2 en otra carpeta'
Assert (([regex]::Matches($txt, '(?m)^- \[ \] \S+ \(media\) CONSOLA: Failed to load resource: the server responded with a status of 404 \(\) \(/api/(uno|dos)\)').Count) -eq 2) 'rutas no estaticas siguen una por recurso'
$l2 = @('## Errores de consola', '') + (Lineas (1..10 | ForEach-Object { "/dxkidwxjl/image/upload/productos/N$_.jpg" }))
[IO.File]::WriteAllLines($inf2, $l2, $utf8)
$m2 = & $run2
Assert ($m2 -eq 0) "misma carpeta con otros 10 recursos: 0 nuevos (fue $m2)"
$t2 = [IO.File]::ReadAllText($reg2, [Text.Encoding]::UTF8)
$t2 = $t2 -replace '(?m)^- \[ \] (\S+ \(media\) CONSOLA: Failed to load resource: [^\n]*productos[^\n]*)$', '- [x] $1 -> BACKLOG D11'
[IO.File]::WriteAllText($reg2, $t2, $utf8)
$m3 = & $run2
Assert ($m3 -eq 0) "grupo cerrado como BACKLOG no se repite (fue $m3)"
$t2 = [IO.File]::ReadAllText($reg2, [Text.Encoding]::UTF8)
$t2 = $t2 -replace '(?m)^- \[x\] (\S+ \(media\) CONSOLA: Failed to load resource: [^\n]*productos[^\n]*) -> BACKLOG D11$', '- [x] $1 -> ARREGLADO abc1234'
[IO.File]::WriteAllText($reg2, $t2, $utf8)
$m4 = & $run2
Assert ($m4 -eq 1) "grupo cerrado como ARREGLADO se vuelve a registrar: 1 (fue $m4)"
# MQ-S5b: parentesis en el nombre y "/" en el codigo caen en el mismo grupo.
$root3 = Join-Path $env:TEMP ('pbravot-reg3-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
$repo3 = Join-Path $root3 'repo'; New-Item -ItemType Directory -Force -Path $repo3 | Out-Null
$l3 = @('## Errores de consola', '') + (Lineas '/dxkidwxjl/image/upload/productos/BP-008(ANIL).jpg',
    '/dxkidwxjl/image/upload/productos/TG23/L7.jpg', '/dxkidwxjl/image/upload/productos/SM88.jpg')
$inf3 = Join-Path $root3 'informe.md'; [IO.File]::WriteAllLines($inf3, $l3, $utf8)
$n3 = [int]((@(& (Join-Path $PSScriptRoot '..\qa-registrar.ps1') -Repo $repo3 -Name 'prueba' -Informe $inf3 -Veredicto 'BLOQUEADO') |
    Where-Object { $_ -like 'pendientes_nuevos=*' }) -replace 'pendientes_nuevos=', '')
Assert ($n3 -eq 1) "parentesis y codigos con /: 1 grupo (fue $n3)"
$txt3 = [IO.File]::ReadAllText((Join-Path $repo3 'QA-REGISTRO.md'), [Text.Encoding]::UTF8)
Assert ($txt3 -match '\(3 recursos en /dxkidwxjl/image/upload/productos/: BP-008\(ANIL\)\.jpg, TG23/L7\.jpg, SM88\.jpg\)') 'nombres con parentesis y / dentro del grupo'
Remove-Item $root3 -Recurse -Force -ErrorAction SilentlyContinue
# Caso real (informe del humo de vida-digital); se omite si no esta.
$real = 'C:\Users\pablo\Documents\_dt-vida-digital\logs\qa-prod-2ac571c-1552-admin-ia.md'
if (Test-Path $real) {
    $root4 = Join-Path $env:TEMP ('pbravot-reg4-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
    $repo4 = Join-Path $root4 'repo'; New-Item -ItemType Directory -Force -Path $repo4 | Out-Null
    $n4 = [int]((@(& (Join-Path $PSScriptRoot '..\qa-registrar.ps1') -Repo $repo4 -Name 'real' -Informe $real -Veredicto 'BLOQUEADO') |
        Where-Object { $_ -like 'pendientes_nuevos=*' }) -replace 'pendientes_nuevos=', '')
    Assert ($n4 -eq 1) "informe real: 1 pendiente 404 de la carpeta (fue $n4)"
    $txt4 = [IO.File]::ReadAllText((Join-Path $repo4 'QA-REGISTRO.md'), [Text.Encoding]::UTF8)
    Assert ($txt4 -match '\(156 recursos en /dxkidwxjl/image/upload/productos/:' -and ([regex]::Matches($txt4, '(?m)^- \[ \] .*CONSOLA:').Count -eq 1)) 'informe real: un solo grupo de 156'
    Remove-Item $root4 -Recurse -Force -ErrorAction SilentlyContinue
} else { Write-Host "aviso: no existe $real, se omite la prueba del caso real" }
# CDN sin extension (MQ-S6): 37 URLs reales con transformacion -> 1 grupo; cerrado como BACKLOG -> 0 nuevos.
$root5 = Join-Path $env:TEMP ('pbravot-reg5-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
$repo5 = Join-Path $root5 'repo'; New-Item -ItemType Directory -Force -Path $repo5 | Out-Null
$inf5 = Join-Path $root5 'informe.md'
[IO.File]::WriteAllLines($inf5, (@('## Errores de consola', '') + (Lineas (1..37 | ForEach-Object { "/dxkidwxjl/image/upload/q_auto,w_1200,c_limit/productos/250$_" }))), $utf8)
$run5 = { [int]((@(& (Join-Path $PSScriptRoot '..\qa-registrar.ps1') -Repo $repo5 -Name 'cdn' -Informe $inf5 -Veredicto 'BLOQUEADO') |
    Where-Object { $_ -like 'pendientes_nuevos=*' }) -replace 'pendientes_nuevos=', '') }
Assert ((& $run5) -eq 1) 'CDN sin extension: 1 pendiente'
$reg5 = Join-Path $repo5 'QA-REGISTRO.md'; $txt5 = [IO.File]::ReadAllText($reg5, [Text.Encoding]::UTF8)
Assert ($txt5 -match '\(37 recursos en /dxkidwxjl/image/upload/q_auto,w_1200,c_limit/: ') 'grupo de 37 con la carpeta de la transformacion'
Assert ((& $run5) -eq 0) 'CDN abierto: no se duplica'
[IO.File]::WriteAllText($reg5, ($txt5 -replace '- \[ \] ', '- [x] ').TrimEnd() + " -> BACKLOG D11`n", $utf8)
Assert ((& $run5) -eq 0) 'CDN cerrado como BACKLOG: 0 nuevos'
# MQ-S6-fix: grupo CDN contra lineas sueltas viejas cerradas BACKLOG; hallazgo DESCARTADO vs ARREGLADO.
$root6 = Join-Path $env:TEMP ('pbravot-reg6-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
$repo6 = Join-Path $root6 'repo'; New-Item -ItemType Directory -Force -Path $repo6 | Out-Null
$inf6 = Join-Path $root6 'informe.md'; $reg6 = Join-Path $repo6 'QA-REGISTRO.md'
$cdn6 = 1..5 | ForEach-Object { "/dxkidwxjl/image/upload/q_auto,w_1200,c_limit/productos/250$_" }
$run6 = { [int]((@(& (Join-Path $PSScriptRoot '..\qa-registrar.ps1') -Repo $repo6 -Name 'fix' -Informe $inf6 -Veredicto 'PASA') |
    Where-Object { $_ -like 'pendientes_nuevos=*' }) -replace 'pendientes_nuevos=', '') }
$viejo = (1..5 | ForEach-Object { "- [x] P-20261111-2059-$_ (media) CONSOLA: Failed to load resource: the server responded with a status of 404 () (/dxkidwxjl/image/upload/q_auto,w_1200,c_limit/productos/250$_) -> BACKLOG D11 (x)" }) -join "`n"
[IO.File]::WriteAllText($reg6, "# QA-REGISTRO`n$viejo`n", $utf8)
[IO.File]::WriteAllLines($inf6, (@('## Errores de consola', '') + (Lineas $cdn6)), $utf8)
Assert ((& $run6) -eq 0) '(a) grupo CDN contra lineas sueltas viejas cerradas BACKLOG: 0 nuevos'
$hall = 'HALLAZGO: EXP-2 - Tras "Limpiar fechas de venta" las fechas volvieron al mes en curso'
[IO.File]::WriteAllText($reg6, [IO.File]::ReadAllText($reg6, [Text.Encoding]::UTF8) + "- [x] P-1 (media) $hall -> DESCARTADO: por diseno (x)`n", $utf8)
[IO.File]::WriteAllText($inf6, "## Hallazgos de exploracion`n- EXP-2 (media): Tras `"Limpiar fechas de venta`" las fechas volvieron al mes en curso`n", $utf8)
Assert ((& $run6) -eq 0) '(b) hallazgo cerrado DESCARTADO: 0 nuevos'
[IO.File]::WriteAllText($reg6, ([IO.File]::ReadAllText($reg6, [Text.Encoding]::UTF8) -replace '-> DESCARTADO: por diseno', '-> ARREGLADO abc1234'), $utf8)
Assert ((& $run6) -eq 1) '(c) hallazgo cerrado ARREGLADO: 1 nuevo'
Remove-Item $root6 -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item $root5 -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item $root2 -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item $root -Recurse -Force -ErrorAction SilentlyContinue
Write-Host 'RESULTADO: qa-registrar OK'
exit 0
