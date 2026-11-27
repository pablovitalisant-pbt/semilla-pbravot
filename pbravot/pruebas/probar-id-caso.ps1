# Prueba del id de caso de qa-prod.ps1: QA-<3 letras><2 digitos> y un solo literal del formato.
$ErrorActionPreference = 'Stop'
function Assert($c, [string]$m) { if (-not $c) { Write-Host "FALLA: $m"; exit 1 }; Write-Host "ok: $m" }
$ls = [IO.File]::ReadAllLines((Join-Path $PSScriptRoot '..\qa-prod.ps1'))
$def = @($ls | Where-Object { $_ -like 'function IdCaso(*' })
Assert ($def.Count -eq 1) "qa-prod.ps1 define IdCaso una vez (encontradas: $($def.Count))"
Invoke-Expression $def[0]
Assert ((IdCaso 'anon' 1) -eq 'QA-ANO01') 'anon 1 -> QA-ANO01'
Assert ((IdCaso 'admin' 3) -eq 'QA-ADM03') 'admin 3 -> QA-ADM03'
Assert ((IdCaso 'ab' 7) -eq 'QA-AB07') 'tag corto 7 -> QA-AB07'
Assert ((IdCaso 'ADMIN' 12) -eq 'QA-ADM12') 'ADMIN 12 -> QA-ADM12'
$lit = @($ls | Where-Object { $_ -match "'QA-\{0\}\{1:D2\}'" })
Assert ($lit.Count -eq 1) "un solo literal 'QA-{0}{1:D2}' en qa-prod.ps1 (encontrados: $($lit.Count))"
Write-Host 'RESULTADO: id-caso OK'
exit 0
