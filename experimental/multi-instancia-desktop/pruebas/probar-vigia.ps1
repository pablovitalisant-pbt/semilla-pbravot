# Prueba de Get-VigiaDecision y Get-PerfilesAbiertos de Vigia.ps1.
# No ejecuta el bucle ni -UnaVuelta: solo funciones puras con hora inyectada.
$ErrorActionPreference = 'Stop'
function Assert($c, [string]$m) { if (-not $c) { Write-Host "FALLA: $m"; exit 1 }; Write-Host "ok: $m" }
. (Join-Path $PSScriptRoot '..\paquete\Vigia.ps1')

function Hora([string]$s) { return [datetime]::Parse($s, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::RoundtripKind) }
function Pend([string]$perfil, [datetime]$desde, [string]$version) { return @{ perfil = $perfil; desde = $desde.ToUniversalTime().ToString('o'); version = $version } }
function Estado([string]$version, $vista, [string[]]$abiertos, $pendientes, [string[]]$reintentados, [datetime]$ultima) {
    return @{ version = $version; versionVista = $vista; abiertos = $abiertos; pendientes = $pendientes; reintentados = $reintentados; ultimaActividad = $ultima.ToUniversalTime().ToString('o') }
}

$V1 = '18.35363.0.0'
$V2 = '18.35363.2.0'
$t = Hora '2026-12-04T18:14:00Z'

# 1. Cierre por actualizacion: desaparece antes del cambio de version.
$e = Estado $V1 $null @('Principal', 'Cuenta3') @() @() $t
$r = Get-VigiaDecision -Estado $e -Abiertos @('Principal') -Version $V1 -ExeNuevaExiste $true -Hora $t.AddSeconds(26)
Assert ($r.Estado.pendientes.Count -eq 1) '1 cierre: un pendiente'
Assert ($r.Estado.pendientes[0].perfil -eq 'Cuenta3') '1 cierre: Cuenta3'
Assert ($r.Estado.pendientes[0].version -eq $V1) '1 cierre: version de la vuelta anterior'
Assert ($r.Reabrir.Count -eq 0) '1 cierre: no reabre sin cambio de version'

# 2. La version cambia: todavia no reabre.
$r = Get-VigiaDecision -Estado $r.Estado -Abiertos @('Principal') -Version $V2 -ExeNuevaExiste $true -Hora $t.AddSeconds(42)
Assert ($null -ne $r.Estado.versionVista) '2 version: versionVista registrado'
Assert ($r.Reabrir.Count -eq 0) '2 version: 0 s desde la version nueva, no reabre'

# 3. A 44 s sigue sin reabrir.
$r = Get-VigiaDecision -Estado $r.Estado -Abiertos @('Principal') -Version $V2 -ExeNuevaExiste $true -Hora $t.AddSeconds(86)
Assert ($r.Reabrir.Count -eq 0) '3 version: 44 s, no reabre'

# 4. A 45 s reabre Cuenta3 una sola vez.
$r = Get-VigiaDecision -Estado $r.Estado -Abiertos @('Principal') -Version $V2 -ExeNuevaExiste $true -Hora $t.AddSeconds(87)
Assert ($r.Reabrir -contains 'Cuenta3') '4 reabre: Cuenta3 a los 45 s'
Assert ($r.Estado.pendientes.Count -eq 0) '4 reabre: sale de pendientes'
Assert ($r.Estado.reintentados -contains 'Cuenta3') '4 reabre: reintento anotado'

# 5. Sin el Claude.exe nuevo no reabre; cuando existe, si.
$e5 = Estado $V2 $t.AddSeconds(30).ToString('o') @('Principal') @((Pend 'Cuenta3' $t $V1)) @() $t
$r = Get-VigiaDecision -Estado $e5 -Abiertos @('Principal') -Version $V2 -ExeNuevaExiste $false -Hora $t.AddSeconds(75)
Assert (-not ($r.Reabrir -contains 'Cuenta3')) '5 exe ausente: no reabre a los 45 s'
$r = Get-VigiaDecision -Estado $r.Estado -Abiertos @('Principal') -Version $V2 -ExeNuevaExiste $true -Hora $t.AddSeconds(76)
Assert ($r.Reabrir -contains 'Cuenta3') '5 exe presente: reabre'

# 6. Principal reaparece sola: no se relanza y sale de pendientes.
$e6 = Estado $V2 $t.AddSeconds(30).ToString('o') @() @((Pend 'Principal' $t $V1), (Pend 'Cuenta3' $t $V1)) @() $t
$r = Get-VigiaDecision -Estado $e6 -Abiertos @() -Version $V2 -ExeNuevaExiste $true -Hora $t.AddSeconds(75)
Assert ($r.Reabrir -contains 'Cuenta3') '6 45 s: reabre Cuenta3'
Assert (-not ($r.Reabrir -contains 'Principal')) '6 45 s: Principal espera 120 s'
$r = Get-VigiaDecision -Estado $r.Estado -Abiertos @('Cuenta3', 'Principal') -Version $V2 -ExeNuevaExiste $true -Hora $t.AddSeconds(150)
Assert (-not ($r.Reabrir -contains 'Principal')) '6 Principal reaparece: no se relanza'
Assert ($r.Estado.pendientes.Count -eq 0) '6 Principal reaparece: sale de pendientes'

# 7. Principal no reaparece: se relanza a los 120 s, una sola vez.
$e7 = Estado $V2 $t.AddSeconds(30).ToString('o') @() @((Pend 'Principal' $t $V1), (Pend 'Cuenta3' $t $V1)) @() $t
$r = Get-VigiaDecision -Estado $e7 -Abiertos @() -Version $V2 -ExeNuevaExiste $true -Hora $t.AddSeconds(75)
$r = Get-VigiaDecision -Estado $r.Estado -Abiertos @('Cuenta3') -Version $V2 -ExeNuevaExiste $true -Hora $t.AddSeconds(149)
Assert (-not ($r.Reabrir -contains 'Principal')) '7 119 s: Principal aun no'
$r = Get-VigiaDecision -Estado $r.Estado -Abiertos @('Cuenta3') -Version $V2 -ExeNuevaExiste $true -Hora $t.AddSeconds(150)
Assert ($r.Reabrir -contains 'Principal') '7 120 s: reabre Principal'
$r = Get-VigiaDecision -Estado $r.Estado -Abiertos @('Cuenta3') -Version $V2 -ExeNuevaExiste $true -Hora $t.AddSeconds(165)
Assert (-not ($r.Reabrir -contains 'Principal')) '7 no hay segundo intento'

# 8. Principal cerrada antes y sin estar abierta al momento de la actualizacion: nunca se relanza.
$t8 = Hora '2026-12-04T17:00:00Z'
$e8 = Estado $V1 $null @('Principal', 'Cuenta3') @() @() $t8
$r = Get-VigiaDecision -Estado $e8 -Abiertos @('Cuenta3') -Version $V1 -ExeNuevaExiste $true -Hora $t8.AddSeconds(20)
Assert ($r.Estado.pendientes.Count -eq 1) '8 Principal cerrada: pendiente'
$r = Get-VigiaDecision -Estado $r.Estado -Abiertos @('Cuenta3') -Version $V1 -ExeNuevaExiste $true -Hora $t8.AddSeconds(199)
Assert ($r.Estado.pendientes.Count -eq 1) '8 Principal cerrada 2 min 59 s antes: sigue pendiente'
$r = Get-VigiaDecision -Estado $r.Estado -Abiertos @('Cuenta3') -Version $V1 -ExeNuevaExiste $true -Hora $t8.AddSeconds(201)
Assert ($r.Estado.pendientes.Count -eq 0) '8 Principal cerrada 3 min 1 s antes: descartada'
$r = Get-VigiaDecision -Estado $r.Estado -Abiertos @('Cuenta3') -Version $V2 -ExeNuevaExiste $true -Hora $t8.AddSeconds(700)
Assert (-not ($r.Reabrir -contains 'Principal')) '8 cambio de version: no reabre Principal cerrada antes'
$r = Get-VigiaDecision -Estado $r.Estado -Abiertos @('Cuenta3') -Version $V2 -ExeNuevaExiste $true -Hora $t8.AddSeconds(900)
Assert (-not ($r.Reabrir -contains 'Principal')) '8 a los 200 s: sigue sin reabrir Principal'

# 9. Perfil ya abierto al momento de reabrir: no se relanza.
$e9 = Estado $V2 $t.AddSeconds(30).ToString('o') @() @((Pend 'Cuenta3' $t $V1)) @() $t
$r = Get-VigiaDecision -Estado $e9 -Abiertos @('Cuenta3') -Version $V2 -ExeNuevaExiste $true -Hora $t.AddSeconds(75)
Assert ($r.Reabrir.Count -eq 0) '9 perfil ya abierto: no se relanza'
Assert ($r.Estado.pendientes.Count -eq 0) '9 perfil ya abierto: sale de pendientes'

# 10. No mas de un intento por perfil y por cambio de version.
$e10 = Estado $V2 $null @('Principal', 'Cuenta3') @() @('Cuenta3') $t
$r = Get-VigiaDecision -Estado $e10 -Abiertos @('Principal') -Version $V2 -ExeNuevaExiste $true -Hora $t.AddSeconds(20)
Assert ($r.Estado.pendientes.Count -eq 1) '10 cierre tras reintento: pendiente'
Assert ($r.Estado.pendientes[0].version -eq $V2) '10 pendiente con version actual'
Assert (-not ($r.Reabrir -contains 'Cuenta3')) '10 no hay segundo intento'

# 11. Deteccion de perfil desde CommandLine: mayusculas, comillas, barra final, prefijo.
$perfiles = [pscustomobject]@{
    Principal = [pscustomobject]@{ dataDir = 'C:\Users\pablo\AppData\Local\Claude-Data\claude_x' }
    Cuenta2   = [pscustomobject]@{ dataDir = 'C:\Users\Pablo\AppData\Roaming\Claude-Pablo-Cuenta2' }
    Cuenta3   = [pscustomobject]@{ dataDir = 'C:\Users\Pablo\AppData\Roaming\Claude-Pablo-Cuenta3' }
}
$lineas = @(
    '"C:\Program Files\Claude\Claude.exe" --user-data-dir="c:\users\PABLO\appdata\roaming\claude-pablo-cuenta2\\"',
    'C:\Program Files\Claude\Claude.exe --user-data-dir="C:\Users\Pablo\AppData\Roaming\Claude-Pablo-Cuenta3"',
    'C:\Program Files\Claude\Claude.exe --user-data-dir=C:\Users\Pablo\AppData\Roaming\Claude-Pablo-Cuenta2',
    'C:\Program Files\Claude\Claude.exe',
    'C:\Program Files\Claude\Claude.exe --user-data-dir="D:\otra"'
)
$ab = @(Get-PerfilesAbiertos -Lineas $lineas -Perfiles $perfiles)
Assert ($ab -contains 'Principal') '11 comando: detecta Principal'
Assert ($ab -contains 'Cuenta2') '11 comando: detecta Cuenta2 con mayusculas y barra final'
Assert ($ab -contains 'Cuenta3') '11 comando: detecta Cuenta3'
Assert ($ab.Count -eq 3) '11 comando: no agrega perfiles desconocidos'
$solo20 = @('C:\Program Files\Claude\Claude.exe --user-data-dir="C:\Users\Pablo\AppData\Roaming\Claude-Pablo-Cuenta20"')
$ab20 = @(Get-PerfilesAbiertos -Lineas $solo20 -Perfiles $perfiles)
Assert ($ab20.Count -eq 0) '11 comando: Cuenta20 no matchea Cuenta2'

# 12. Termina a los 30 min sin procesos ni pendientes.
$e12 = Estado $V2 $null @() @() @() $t.AddMinutes(-31)
$r = Get-VigiaDecision -Estado $e12 -Abiertos @() -Version $V2 -ExeNuevaExiste $true -Hora $t
Assert ($r.Parar -eq $true) '12 parar: 31 min sin actividad'
$e12 = Estado $V2 $null @() @() @() $t.AddMinutes(-29)
$r = Get-VigiaDecision -Estado $e12 -Abiertos @() -Version $V2 -ExeNuevaExiste $true -Hora $t
Assert ($r.Parar -eq $false) '12 parar: 29 min no para'

# 13. Get-AppxPackage fallo (version vacia): conserva el estado, no reabre.
$e13 = Estado $V1 $null @('Principal') @() @() $t
$r = Get-VigiaDecision -Estado $e13 -Abiertos @('Principal') -Version '' -ExeNuevaExiste $false -Hora $t.AddSeconds(15)
Assert ($r.Estado.version -eq $V1) '13 version vacia: conserva la anterior'
Assert ($null -eq $r.Estado.versionVista) '13 version vacia: no registra versionVista'
Assert ($r.Reabrir.Count -eq 0) '13 version vacia: no reabre'

# 14. Estado nulo: arranca limpio sin excepciones.
$r = Get-VigiaDecision -Estado $null -Abiertos @('Principal') -Version $V1 -ExeNuevaExiste $true -Hora $t
Assert ($r.Estado.version -eq $V1) '14 estado nulo: version actual'
Assert ($r.Estado.abiertos -contains 'Principal') '14 estado nulo: abiertos'
Assert ($r.Reabrir.Count -eq 0) '14 estado nulo: no reabre'

# 15. Select-LineasClaudeApp: descarta el CLI de Claude Code y conserva solo la app del paquete.
$procesos = @(
    [pscustomobject]@{ ExecutablePath = 'C:\Users\pablo\AppData\Local\Claude-Data\claude_pzs8sxrjxfjjc\claude-code\2.1.335\claude.exe'; CommandLine = '"C:\cli1\claude.exe" -p hola' },
    [pscustomobject]@{ ExecutablePath = 'C:\Users\pablo\AppData\Roaming\npm\node_modules\@anthropic-ai\claude-code\bin\claude.exe'; CommandLine = '"C:\cli2\claude.exe" -p hola' },
    [pscustomobject]@{ ExecutablePath = 'c:\program files\windowsapps\claude_6.28899.6.0_x64__pzs8sxrjxfjjc\app\Claude.exe'; CommandLine = '"C:\Program Files\WindowsApps\Claude_6.28899.6.0_x64__pzs8sxrjxfjjc\app\Claude.exe"' },
    [pscustomobject]@{ ExecutablePath = 'C:\Program Files\WindowsApps\OtraApp_1.0.0.0_x64__abc\app\claude.exe'; CommandLine = '"C:\otra\claude.exe"' },
    [pscustomobject]@{ ExecutablePath = ''; CommandLine = '"C:\vacia\claude.exe"' }
)
$sel = @(Select-LineasClaudeApp -Procesos $procesos)
Assert ($sel.Count -eq 1) '15 filtra: solo la app del paquete'
Assert ($sel[0] -eq '"C:\Program Files\WindowsApps\Claude_6.28899.6.0_x64__pzs8sxrjxfjjc\app\Claude.exe"') '15 filtra: conserva la CommandLine de la app'
Assert (-not ($sel -contains '"C:\cli1\claude.exe" -p hola')) '15 filtra: descarta CLI en Claude-Data'
Assert (-not ($sel -contains '"C:\cli2\claude.exe" -p hola')) '15 filtra: descarta CLI de npm'

# 16. Un hijo de Principal con el dataDir de Principal cuenta como Principal.
$hijoPrincipal = @('"C:\Program Files\WindowsApps\Claude_x\app\Claude.exe" --type=gpu-process --user-data-dir="C:\Users\PABLO\AppData\Local\Claude-Data\claude_x\\"')
$ab = @(Get-PerfilesAbiertos -Lineas $hijoPrincipal -Perfiles $perfiles)
Assert ($ab -contains 'Principal') '16 hijo: dataDir de Principal cuenta como Principal'
Assert ($ab.Count -eq 1) '16 hijo: no agrega otros perfiles'

# 17. Estatico: los Start-Process de powershell.exe del paquete no dejan ventana visible.
$paquete = Join-Path $PSScriptRoot '..\paquete'
$lanzamientos = 0
foreach ($a in @(Get-ChildItem -LiteralPath $paquete -Filter '*.ps1')) {
    $n = 0
    foreach ($linea in @(Get-Content -LiteralPath $a.FullName)) {
        $n++
        if ($linea -notmatch 'Start-Process') { continue }
        if ($linea -notmatch 'powershell\.exe|\$ps\b') { continue }
        $lanzamientos++
        $limpia = ($linea -replace "'[^']*'", "''") -replace '"[^"]*"', '""'
        Assert ($limpia -match '-ArgumentList' -and $limpia -match '-WindowStyle\s+Hidden') ('17 oculto: ' + $a.Name + ':' + $n)
    }
}
Assert ($lanzamientos -ge 2) '17 oculto: se revisaron los dos lanzamientos'
$install = Get-Content -LiteralPath (Join-Path $paquete 'Install.ps1') -Raw
Assert ($install -match '\$sc\.WindowStyle\s*=\s*7') '17 oculto: accesos directos minimizados'
$cmdUrl = @(Get-Content -LiteralPath (Join-Path $paquete 'Install.ps1') | Where-Object { $_ -match 'Set-Item' -and $_ -match 'shell\\open\\command' })
Assert ($cmdUrl.Count -eq 1) '17 oculto: un comando de URL'
Assert ($cmdUrl[0] -match 'conhost' -and $cmdUrl[0] -match '--headless') '17 oculto: manejador de URL con conhost --headless'

Write-Host 'RESULTADO: vigia OK'
exit 0
