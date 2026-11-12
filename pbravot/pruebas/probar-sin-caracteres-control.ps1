# Prueba: ningun archivo de la semilla tiene caracteres de control (salvo CR, LF y TAB).
# Origen: MQ-S7 escribio un form feed en 'config\feature-flags.json' ("\f" interpretado) y las pruebas no lo vieron.
$raiz = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$malos = @()
foreach ($f in Get-ChildItem $raiz -Recurse -File -Include *.ps1, *.js, *.mjs, *.cjs, *.md, *.json | Where-Object { $_.FullName -notmatch '\\\.git\\' }) {
    $c = [IO.File]::ReadAllText($f.FullName)
    $n = @($c.ToCharArray() | Where-Object { [int]$_ -lt 32 -and $_ -ne "`r" -and $_ -ne "`n" -and $_ -ne "`t" }).Count
    if ($n) { $malos += "$($f.FullName) ($n)" }
}
if ($malos.Count) { "NO OK: caracteres de control en:"; $malos; "RESULTADO: control FALLA"; exit 1 }
"RESULTADO: sin-caracteres-control OK"