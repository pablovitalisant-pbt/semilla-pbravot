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
Remove-Item $root -Recurse -Force -ErrorAction SilentlyContinue
Write-Host 'RESULTADO: qa-registrar OK'
exit 0
