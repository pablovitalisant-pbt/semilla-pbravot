# qa-cobertura.ps1 - Inventario de la UI y cobertura del barrido (Metodo pBravoT).
# Arma, SIN depender del agente, la lista de pantallas y elementos interactivos que el navegador
# vio (arboles de accesibilidad page-*.yml + transcripcion), y la compara con la tabla
# "## Barrido" del informe. Lo que el navegador vio y el agente no probo = sin cubrir.
#
# Uso: qa-cobertura.ps1 -Evidencia <dir> -Transcript <jsonl> [-Informe <md>] [-Base http://localhost:3123]
# Salida: lineas clave=valor y la lista de elementos sin cubrir.
param(
    [Parameter(Mandatory = $true)][string[]]$Evidencia,
    [Parameter(Mandatory = $true)][string[]]$Transcript,
    [string[]]$Informe = @(),
    [string]$Base = ''
)
$roles = 'link|button|textbox|searchbox|combobox|checkbox|radio|spinbutton|switch|tab|menuitem|slider'

function Sin-Tildes([string]$s) {
    $n = $s.Normalize([Text.NormalizationForm]::FormD)
    ($n.ToCharArray() | Where-Object { [Globalization.CharUnicodeInfo]::GetUnicodeCategory($_) -ne 'NonSpacingMark' }) -join ''
}

function Norm-Ruta([string]$u) {
    if (-not $u) { return '' }
    $p = $u.Trim().Trim('`')
    if ($p -match '^https?://[^/]+(/.*)?$') { $p = $Matches[1]; if (-not $p) { $p = '/' } }
    if ($p -match '^(/\S*)') { $p = $Matches[1] }
    $p = ($p -split '[?#]')[0]
    $p = ($p -split '/' | ForEach-Object { if ($_ -match '^\d+$' -or $_ -match '^[0-9a-f]{8,}$' -or $_ -match '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$') { ':id' } else { $_ } }) -join '/'
    if ($p.Length -gt 1) { $p = $p.TrimEnd('/') }
    if (-not $p) { $p = '/' }
    return $p
}

# 1. Pares (URL de pagina -> archivo de snapshot) y URLs visitadas, desde la transcripcion
$tx = ($Transcript | Where-Object { $_ -and (Test-Path $_) } | ForEach-Object { [IO.File]::ReadAllText($_) }) -join "`n"
$tx = $tx -replace '\\n', "`n"
$visitadas = New-Object System.Collections.Generic.HashSet[string]
$mapa = @{}
foreach ($m in [regex]::Matches($tx, 'Page URL: (https?://[^\s\\"]+)[\s\S]{0,600}?\[Snapshot\]\(\./(page-[^)]+\.yml)\)')) {
    $mapa[$m.Groups[2].Value] = Norm-Ruta $m.Groups[1].Value
}
foreach ($m in [regex]::Matches($tx, 'Page URL: (https?://[^\s\\"]+)')) { [void]$visitadas.Add((Norm-Ruta $m.Groups[1].Value)) }

# 2. Inventario desde los snapshots
$inv = @{}          # clave "ruta | elemento" -> descripcion
$ejemplo = @{}      # clave generica de fila -> un nombre real de ejemplo (para que el agente la encuentre)
$enlaces = New-Object System.Collections.Generic.HashSet[string]
$menu = New-Object System.Collections.Generic.HashSet[string]
foreach ($f in ($Evidencia | ForEach-Object { Get-ChildItem $_ -Filter 'page-*.yml' -ErrorAction SilentlyContinue })) {
    $ruta = $mapa[$f.Name]
    if (-not $ruta) { continue }
    if ($ruta -eq '/login') { $ruta = '/login' }
    $lineas = [IO.File]::ReadAllLines($f.FullName)
    $pila = @()   # (indent, rol)
    $ultimoLink = $null
    $conteoFila = @{}
    $items = @()
    foreach ($l in $lineas) {
        if ($l -notmatch '^(\s*)- (.+)$') { continue }
        $ind = $Matches[1].Length; $cuerpo = $Matches[2]
        while ($pila.Count -gt 0 -and $pila[-1].ind -ge $ind) { $pila = @($pila | Select-Object -First ($pila.Count - 1)) }
        $rol = ($cuerpo -split '[\s"\[:]')[0]
        $pila += [pscustomobject]@{ ind = $ind; rol = $rol }
        if ($cuerpo -match '^/url:\s*(\S+)' -and $ultimoLink) {
            $dest = $Matches[1]
            if ($dest -match '^/' -or ($Base -and $dest.StartsWith($Base))) { [void]$enlaces.Add((Norm-Ruta $dest)) }
            continue
        }
        if ($rol -notmatch "^($roles)$") { $ultimoLink = $null; continue }
        $nombre = ''; if ($cuerpo -match '"([^"]*)"') { $nombre = $Matches[1] }
        if ($nombre -match '(?i)Next\.js Dev Tools|issues badge|issues overlay|^Open Next') { $ultimoLink = $null; continue }
        if ($rol -eq 'button' -and $nombre -match '(\.\.\.|' + [char]0x2026 + ')$') { $ultimoLink = $null; continue }
        if ($rol -in @('spinbutton', 'textbox', 'slider') -and $nombre -match '^[\d.,\s-]*$') { $nombre = '' }
        $ancestros = @($pila | Select-Object -First ($pila.Count - 1) | ForEach-Object { $_.rol })
        $enMenu = ($ancestros -contains 'navigation') -or ($ancestros -contains 'complementary')
        $enFila = ($ancestros -contains 'row') -or ($ancestros -contains 'listitem')  # listas <ul><li> de registros: un control por fila basta, igual que en tablas
        $ultimoLink = if ($rol -eq 'link') { $nombre } else { $null }
        $items += [pscustomobject]@{ rol = $rol; nombre = $nombre; menu = $enMenu; fila = $enFila }
        if ($enFila) { $k = "$rol|$nombre"; $conteoFila[$k] = 1 + [int]$conteoFila[$k] }
    }
    foreach ($it in $items) {
        if ($it.menu) { [void]$menu.Add("$($it.rol) `"$($it.nombre)`""); continue }
        if ($it.rol -eq 'option') { continue }
        if ($it.rol -eq 'radio') { $inv["$ruta | radio (grupo de opciones)"] = 'radio (grupo de opciones)'; continue }
        if ($it.fila) {
            $k = "$($it.rol)|$($it.nombre)"
            $desc = if ($conteoFila[$k] -ge 2) { "$($it.rol) `"$($it.nombre)`" (en filas)" } else { "$($it.rol) de fila (en filas)" }
        } else {
            $desc = if ($it.nombre) { "$($it.rol) `"$($it.nombre)`"" } else { "$($it.rol) (sin nombre)" }
        }
        $inv["$ruta | $desc"] = $desc
        if ($it.fila -and $it.nombre -and $desc -like '* de fila (en filas)' -and -not $ejemplo.ContainsKey("$ruta | $desc")) { $ejemplo["$ruta | $desc"] = $it.nombre }
    }
}

# 3. Cobertura contra la tabla "## Barrido" del informe
$filas = @()
foreach ($unInforme in ($Informe | Where-Object { $_ -and (Test-Path $_) })) {
    $inf = [IO.File]::ReadAllText($unInforme, [Text.Encoding]::UTF8)
    $mB = [regex]::Match($inf, '(?m)^## Barrido'); $i = if ($mB.Success) { $mB.Index } else { -1 }
    if ($i -ge 0) {
        $sec = $inf.Substring($i)
        $j = $sec.IndexOf("`n## ", 5); if ($j -gt 0) { $sec = $sec.Substring(0, $j) }
        foreach ($l in ($sec -split "`n")) {
            if ($l -match '^\|\s*([^|]+?)\s*\|\s*([^|]+?)\s*\|\s*([^|]*?)\s*\|\s*\**\s*(FUNCIONA|ROTO|NO PROBADO)') {
                $filas += [pscustomobject]@{ ruta = (Norm-Ruta $Matches[1]); elem = (Sin-Tildes $Matches[2]).ToLower(); res = $Matches[4] }
            }
        }
    }
}
$sinonimos = @{ combobox = 'combobox|selector|desplegable|select|filtro|lista'; textbox = 'textbox|campo|input|caja|buscador|texto'; spinbutton = 'spinbutton|cantidad|numero|n.mero|campo'; button = 'button|bot.n'; link = 'link|enlace|v.nculo'; checkbox = 'checkbox|casilla|check'; radio = 'radio|opci.n|opciones|seleccion'; searchbox = 'searchbox|buscador|b.squeda' }
$sinCubrir = @()
foreach ($k in $inv.Keys) {
    $ruta, $desc = $k -split ' \| ', 2
    $rol = ($desc -split ' ')[0]
    $nombre = ''; if ($desc -match '"([^"]*)"') { $nombre = (Sin-Tildes $Matches[1]).ToLower() }
    $ok = $false
    foreach ($f in ($filas | Where-Object { $_.ruta -eq $ruta -and $_.res -ne 'NO PROBADO' })) {
        if ($nombre -and $f.elem.Contains($nombre)) { $ok = $true; break }
        if (-not $nombre) {
            $pat = $sinonimos[$rol]; if (-not $pat) { $pat = $rol }
            if ($f.elem -match $pat) { $ok = $true; break }
        }
    }
    if (-not $ok) { $sinCubrir += $k }
}
$pantallasNoVisitadas = @($enlaces | Where-Object { -not $visitadas.Contains($_) } | Sort-Object)
$rotos = @($filas | Where-Object { $_.res -eq 'ROTO' }).Count
$total = $inv.Count
$cubiertos = $total - $sinCubrir.Count
"pantallas_visitadas=$($visitadas.Count)"
"enlaces_internos=$($enlaces.Count) no_visitados=$($pantallasNoVisitadas.Count)"
"elementos_inventario=$total cubiertos=$cubiertos sin_cubrir=$($sinCubrir.Count)"
"menu=$($menu.Count)"
"filas_barrido=$($filas.Count) rotos=$rotos"
foreach ($p in $pantallasNoVisitadas) { "pantalla_no_visitada=$p" }
foreach ($s in ($sinCubrir | Sort-Object)) { $ej = if ($ejemplo.ContainsKey($s)) { ' [ej: "' + $ejemplo[$s] + '"]' } else { '' }; "sin_cubrir=$s$ej" }
