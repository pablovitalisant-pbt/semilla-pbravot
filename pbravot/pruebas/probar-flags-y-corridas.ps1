# Prueba MQ-S7: -Flags (encender/restaurar), combinacion de veredictos y separacion casos/barrido.
$ErrorActionPreference = 'Stop'
function Assert($c, [string]$m) { if (-not $c) { Write-Host "FALLA: $m"; exit 1 }; Write-Host "ok: $m" }
$utf8 = New-Object Text.UTF8Encoding $false
$root = Join-Path $env:TEMP ('pbravot-fl-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
$repo = Join-Path $root 'repo'; New-Item -ItemType Directory -Force -Path (Join-Path $repo 'config'), (Join-Path $repo '.pbravot') | Out-Null
$arch = Join-Path $repo 'config\feature-flags.json'
[IO.File]::WriteAllText($arch, "{`r`n  `"a`": false,`r`n  `"b`": false`r`n}`r`n", $utf8)
git -C $repo init -q; git -C $repo add -A | Out-Null
git -C $repo -c user.email=t@t -c user.name=t commit -q -m base
$env:PBRAVOT_QA_SOLO_FUNCIONES = '1'
. (Join-Path $PSScriptRoot '..\qa-ciclo.ps1') -Repo $repo -Name 'p' -DtDir $root -Barrido

Assert ((Test-Flags $repo $arch @('a')) -eq '') 'archivo limpio y flag existente: sin rechazo'
Assert ((Test-Flags $repo $arch @('zzz')) -match 'no existe') 'nombre inexistente: rechazo'
Assert ((Test-Flags $repo (Join-Path $repo 'config\nada.json') @('a')) -match 'no existe') 'archivo inexistente: rechazo'
$antes = [IO.File]::ReadAllBytes($arch)
$orig = Set-FlagsOn $arch @('a')
$j = Get-Content $arch -Raw | ConvertFrom-Json
Assert ($j.a -eq $true -and $j.b -eq $false) 'durante la corrida a=true, b=false'
Assert (Restore-Flags $repo $arch $orig) 'restaurado y git status limpio'
Assert ((Compare-Object $antes ([IO.File]::ReadAllBytes($arch))) -eq $null) 'archivo identico byte a byte'
[IO.File]::WriteAllText($arch, "{`"a`":false,`"b`":true}", $utf8)
Assert ((Test-Flags $repo $arch @('a')) -match 'sin commitear') 'archivo modificado sin commitear: rechazo'
git -C $repo checkout -q -- config

$pares = @(('PASA', 'INCOMPLETO', 'INCOMPLETO'), ('FALLA', 'PASA', 'FALLA'), ('PASA', 'PASA', 'PASA'), ('INVALIDO', 'FALLA', 'INVALIDO'), ('BLOQUEADO', 'INCOMPLETO', 'BLOQUEADO'), ('RECHAZADO', 'INVALIDO', 'RECHAZADO'))
foreach ($p in $pares) { $r = Get-PeorVeredicto @($p[0], $p[1]); Assert ($r -eq $p[2]) "$($p[0]) + $($p[1]) = $r" }

[IO.File]::WriteAllText((Join-Path $repo '.pbravot\qa-barrido.md'), "## Barrido`n- todo`n", $utf8)
$barridoFile = Join-Path $repo '.pbravot\qa-barrido.md'
$bloquesPrd = @("### QA-R1 (obligatorio) - x`n- Dado: d`n")
$c = Cuerpo 'casos'; $b = Cuerpo 'barrido'
Assert ($c -match '## Casos' -and $c -notmatch '## Barrido') 'encargo de casos: sin ## Barrido'
Assert ($b -match '## Barrido' -and $b -notmatch '## Casos' -and $b -notmatch 'QA-R1') 'encargo de barrido: sin ## Casos'

$env:PBRAVOT_QA_SOLO_FUNCIONES = ''
Remove-Item $root -Recurse -Force -ErrorAction SilentlyContinue
Write-Host 'RESULTADO: flags y corridas OK'
exit 0
