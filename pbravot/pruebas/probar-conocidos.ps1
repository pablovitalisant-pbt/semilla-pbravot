# Prueba: seccion "Problemas ya conocidos" del encargo y validacion de qa.ps1.
$ErrorActionPreference = 'Stop'
function Assert($c, [string]$m) { if (-not $c) { Write-Host "FALLA: $m"; exit 1 }; Write-Host "ok: $m" }
$utf8 = New-Object Text.UTF8Encoding $false
$root = Join-Path $env:TEMP ('pbravot-con-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
$repo = Join-Path $root 'repo'; New-Item -ItemType Directory -Force -Path (Join-Path $repo '.pbravot') | Out-Null
[IO.File]::WriteAllText((Join-Path $repo '.pbravot\qa-entorno.json'), '{"url":"http://127.0.0.1:1"}', $utf8)

$reg = @(
    '# QA-REGISTRO',
    '- [ ] P-20260101-0001 (critica) FALLA: el boton de guardar no responde',
    '- [ ] P-20260101-0002 (alta) CONSOLA: Warning: forwardRef recibio una funcion (en 2 pantallas: /a, /b)',
    '- [x] P-20260101-0003 (alta) ROTO: /salidas - boton Borrar: 500 -> ARREGLADO abc1234',
    '- [x] P-20260101-0004 (media) HALLAZGO: falta el favicon -> BACKLOG B-7',
    '- [x] P-20260101-0005 (baja) FALTA: pie de pagina -> DESCARTADO no aplica',
    '- [ ] P-20260101-0002 (alta) CONSOLA: Warning: forwardRef recibio una funcion (en 2 pantallas: /a, /b)',
    ('- [ ] P-20260101-0006 (baja) ROTO: ' + ('x' * 300))
) -join "`n"
[IO.File]::WriteAllText((Join-Path $repo 'QA-REGISTRO.md'), $reg, $utf8)

$env:PBRAVOT_QA_SOLO_FUNCIONES = '1'
. (Join-Path $PSScriptRoot '..\qa-ciclo.ps1') -Repo $repo -Name 'p' -DtDir $root
$env:PBRAVOT_QA_SOLO_FUNCIONES = ''

$l = @(Get-ProblemasConocidos (Join-Path $repo 'QA-REGISTRO.md'))
Assert ($l.Count -eq 4) "solo abiertos y BACKLOG, sin duplicados: $($l.Count)"
Assert ($l[0] -match '^\- FALLA: ') "primero por severidad (critica): $($l[0])"
Assert ($l[1] -match '^\- CONSOLA: .*\(en 2 pantallas: /a, /b\)$') "CONSOLA conserva las pantallas: $($l[1])"
Assert ($l[2] -match '^\- HALLAZGO: ') "BACKLOG incluido: $($l[2])"
Assert ($l[3].Length -le 118) "texto recortado a 110: $($l[3].Length)"
Assert (@($l | Where-Object { $_ -match 'P-20|\(critica\)|\(alta\)|-> ARREGLADO|-> DESCARTADO' }).Count -eq 0) 'sin IDs, severidad ni cierres'

$sec = Get-SeccionConocidos (Join-Path $repo 'QA-REGISTRO.md')
Assert ($sec -match '^## Problemas ya conocidos \(no reportar\)\n- ') 'seccion con titulo y lineas'
Assert ((Get-SeccionConocidos (Join-Path $root 'no-existe.md')) -eq '') 'sin registro no hay seccion'
$vacio = Join-Path $root 'vacio.md'; [IO.File]::WriteAllText($vacio, '- [x] P-1 (baja) FALLA: x -> ARREGLADO abc', $utf8)
Assert ((Get-SeccionConocidos $vacio) -eq '') 'sin abiertos ni BACKLOG no hay seccion'

$r45 = Join-Path $root 'QA-REGISTRO-45.md'
$sev = @('baja', 'media', 'alta', 'critica')
$ls = 1..45 | ForEach-Object { "- [ ] P-X-$_ ($($sev[$_ % 4])) FALLA: pendiente $_" }
[IO.File]::WriteAllText($r45, ($ls -join "`n"), $utf8)
$l45 = @(Get-ProblemasConocidos $r45)
Assert ($l45.Count -eq 41) "tope de 40 mas la linea resumen: $($l45.Count)"
Assert ($l45[40] -eq '- (y 5 mas)') "resumen del resto: $($l45[40])"
$conservadas = $l45[0..39]
$faltan = @(3, 7, 11, 15, 19, 23, 27, 31, 35, 39, 43 | Where-Object { $conservadas -notcontains "- FALLA: pendiente $_" })
Assert ($faltan.Count -eq 0) "las 11 criticas entran antes del tope: faltan $($faltan -join ',')"
Assert ($l45[0] -match 'pendiente (\d+)$' -and ([int]$Matches[1] % 4) -eq 3) "primera linea critica: $($l45[0])"

# Caso real MQ-S3: React minificado registrado una vez por pantalla (antes de MQ-S1).
$rrect = Join-Path $root 'QA-REGISTRO-react.md'
$react = @()
foreach ($n in 1..12) {
    $s1 = if ($n -eq 1) { 'alta' } else { 'media' }
    $s2 = if ($n -eq 1) { 'media' } else { 'baja' }
    $s3 = if ($n -eq 1) { 'critica' } else { 'baja' }
    $react += "- [ ] P-R1-$n ($s1) CONSOLA: JS: Minified React error #418; visit https://react.dev/errors/418 for the full message (/p$n)"
    $react += "- [ ] P-R2-$n ($s2) CONSOLA: JS: Minified React error #423; visit https://react.dev/errors/423 (/p$n)"
    $react += "- [ ] P-R3-$n ($s3) CONSOLA: JS: Minified React error #425; visit https://react.dev/errors/425 (/p$n)"
}
$react += '- [ ] P-D1 (alta) FALLA: el boton de guardar no responde'
$react += '- [ ] P-D2 (media) HALLAZGO: falta el favicon'
$react += '- [ ] P-D3 (baja) ROTO: /salidas - el boton Borrar no hace nada'
[IO.File]::WriteAllText($rrect, ($react -join "`n"), $utf8)
$lr = @(Get-ProblemasConocidos $rrect)
Assert ($lr.Count -eq 6) "3 React agrupados + 3 distintos: $($lr.Count)"
$reactL = @($lr | Where-Object { $_ -match '^\- CONSOLA: ' })
Assert ($reactL.Count -eq 3) "3 grupos CONSOLA: $($reactL.Count)"
$ok = @($reactL | Where-Object { $_ -match '^\- CONSOLA: JS: Minified React error #\d+ \(en 12 pantallas: /p1, /p2, /p3, /p4, /p5, /p6 \+6\)$' })
Assert ($ok.Count -eq 3) "React normalizados, 12 pantallas y +6: $($reactL -join ' | ')"
Assert (@($lr | Where-Object { $_ -match '\(y \d+ mas\)' }).Count -eq 0) 'sin linea de resumen con 6 grupos'

# qa.ps1: la seccion nueva no se confunde con casos; un encargo con casos sigue siendo VALIDO.
$qaScript = Join-Path $PSScriptRoot '..\qa.ps1'
$cab = "## Entorno`n- URL de pruebas: http://127.0.0.1:1/`n`n"
$casos = "## Casos`n`n### QA-01 (obligatorio) - alta`n- Dado: un usuario`n- Cuando: pulsa`n- Entonces: responde`n"
New-Item -ItemType Directory -Force -Path (Join-Path $root 'qa') | Out-Null
[IO.File]::WriteAllText((Join-Path $root 'qa\val.md'), ($cab + $sec + $casos), $utf8)
$o = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $qaScript -Repo $repo -Name 'val' -DtDir $root -SoloValidar 2>&1 | ForEach-Object { "$_" })
Assert ($LASTEXITCODE -eq 0 -and ($o -join ' ') -match 'VALIDO') "qa.ps1 acepta encargo con la seccion: $($o -join ' ')"

[IO.File]::WriteAllText((Join-Path $root 'qa\solo.md'), ($cab + $sec), $utf8)
$o = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $qaScript -Repo $repo -Name 'solo' -DtDir $root -SoloValidar 2>&1 | ForEach-Object { "$_" })
Assert ($LASTEXITCODE -eq 2 -and ($o -join ' ') -match 'RECHAZADO') "la seccion sola no cuenta como casos: $($o -join ' ')"

Remove-Item $root -Recurse -Force -ErrorAction SilentlyContinue
Write-Host 'RESULTADO: conocidos OK'
exit 0
