# diseno-preparar.ps1 - Deja las guias de diseno del usuario en ~/.claude/diseno (Metodo pBravoT, PBRAVOT-DISENO.md).
#
# Uso:
#   diseno-preparar.ps1 -Guias <archivo.md>,<archivo.pdf>,<carpeta>,<archivo::rol>,... [-Destino <ruta>] [-RolesConocidos <json>]
#
# - Una carpeta aporta sus .md y .pdf de primer nivel (orden alfabetico). Archivos identicos (mismo hash) se instalan una vez.
# - Rol de cada guia = de que temas es la guia PRINCIPAL (la que manda si dos guias se contradicen).
#   Se toma de: "<archivo>::<rol>" en -Guias  >  archivo hermano "<archivo>.rol.txt"  >  -RolesConocidos
#   (json [{ "patron": "<regex sobre el nombre del archivo>", "rol": "<temas>" }]). Los temas que ninguna
#   guia reclama los manda la primera de la lista.
# - .md : se copia como <slug>.md y se genera <slug>.indice.md (titulos con numero de linea).
# - .pdf: carpeta <slug>\ con el PDF original, texto.md (marcas "## Pagina N") y paginas\p-NNN.jpg
#         (pdftotext / pdftoppm de Poppler o MiKTeX). Sin esas herramientas: solo el PDF y un aviso.
# - INDICE.md: guias instaladas, como usarlas e indices.
# Re-ejecutable: regenera todo el destino. Solo ASCII en este archivo (PowerShell 5.1).
# Salida: lineas "OK: ..." / "AVISO: ..."; exit 1 si no quedo ninguna guia.
param(
    [Parameter(Mandatory = $true)][string[]]$Guias,
    [string]$Destino = (Join-Path $HOME '.claude\diseno'),
    [string]$RolesConocidos = ''
)
$ErrorActionPreference = 'Stop'
$utf8 = New-Object Text.UTF8Encoding $false
$avisos = @()
function Ok($t) { Write-Host "OK: $t" -ForegroundColor Green }
function Warn($t) { Write-Host "AVISO: $t" -ForegroundColor Yellow; $script:avisos += $t }

function Get-Slug([string]$nombre) {
    $n = ($nombre -split ' -- ')[0]
    $n = [regex]::Replace($n, '\(.*?\)', '')
    $n = $n.Normalize([Text.NormalizationForm]::FormD)
    $n = [regex]::Replace($n, '\p{Mn}', '')
    $n = [regex]::Replace($n.ToLowerInvariant(), '[^a-z0-9]+', '-').Trim('-')
    if ($n.Length -gt 28) { $c = $n.Substring(0, 29); $j = $c.LastIndexOf('-'); if ($j -gt 0) { $n = $c.Substring(0, $j) } else { $n = $n.Substring(0, 28) } }
    if (-not $n) { $n = 'guia' }
    return $n
}

# 1. Resolver la lista de archivos (en el orden dado)
$archivos = @()
$rolDado = @{}
# Una entrada con "::" trae su rol (que puede tener comas): no se parte por comas
foreach ($g in @($Guias | ForEach-Object { if ($_ -match '::') { $_ } else { $_ -split ',' } } | Where-Object { $_.Trim() })) {
    $g = $g.Trim().Trim('"')
    $rol = ''
    $k = $g.IndexOf('::')
    if ($k -ge 0) { $rol = $g.Substring($k + 2).Trim(); $g = $g.Substring(0, $k).Trim().Trim('"') }
    if (Test-Path $g -PathType Container) {
        $archivos += @(Get-ChildItem $g -File | Where-Object { $_.Extension -in '.md', '.pdf' } | Sort-Object Name | ForEach-Object { $_.FullName })
    } elseif (Test-Path $g -PathType Leaf) {
        if ((Get-Item $g).Extension -in '.md', '.pdf') {
            $rp = (Resolve-Path $g).Path; $archivos += $rp
            if ($rol) { $rolDado[$rp] = $rol }
        } else { Warn "no es .md ni .pdf, se omite: $g" }
    } else { Warn "no existe: $g" }
}
$archivos = @($archivos | Select-Object -Unique)
# La misma guia en dos rutas (ej. la copia de la semilla y el original del usuario) se instala una sola vez
$hashes = @{}
$archivos = @($archivos | Where-Object { $h = [BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash([IO.File]::ReadAllBytes($_))); if ($hashes.ContainsKey($h)) { Ok "duplicada, se omite: $_"; $false } else { $hashes[$h] = $true; $true } })
if ($archivos.Count -eq 0) { Warn 'ninguna guia de diseno valida'; exit 1 }

# Roles: dado en -Guias > <archivo>.rol.txt > roles conocidos por nombre de archivo
$conocidos = @()
if ($RolesConocidos -and (Test-Path $RolesConocidos)) { $conocidos = @([IO.File]::ReadAllText($RolesConocidos, [Text.Encoding]::UTF8) | ConvertFrom-Json) }
$roles = @{}
foreach ($a in $archivos) {
    $r = ''
    if ($rolDado.ContainsKey($a)) { $r = $rolDado[$a] }
    elseif (Test-Path "$a.rol.txt") { $r = ([IO.File]::ReadAllText("$a.rol.txt", [Text.Encoding]::UTF8)).Trim() }
    else { foreach ($kc in $conocidos) { if ((Split-Path $a -Leaf) -match $kc.patron) { $r = [string]$kc.rol; break } } }
    $roles[$a] = $r
}

# 2. Regenerar el destino (dentro de ~/.claude; se vacia solo esta carpeta)
if (Test-Path $Destino) { Remove-Item $Destino -Recurse -Force }
New-Item -ItemType Directory -Force -Path $Destino | Out-Null
$pdftotext = Get-Command pdftotext -ErrorAction SilentlyContinue
$pdftoppm = Get-Command pdftoppm -ErrorAction SilentlyContinue

$entradas = @()
$usados = @{}
foreach ($a in $archivos) {
    $item = Get-Item $a
    $slug = Get-Slug $item.BaseName
    $base = $slug; $k = 2
    while ($usados.ContainsKey($slug)) { $slug = "$base-$k"; $k++ }
    $usados[$slug] = $true
    $e = [ordered]@{ origen = $item.FullName; slug = $slug; tipo = $item.Extension.TrimStart('.'); rol = $roles[$a] }

    if ($item.Extension -eq '.md') {
        $dst = Join-Path $Destino "$slug.md"
        Copy-Item $item.FullName $dst -Force
        $lineas = [IO.File]::ReadAllLines($dst, [Text.Encoding]::UTF8)
        $titulos = @()
        $enCodigo = $false
        for ($i = 0; $i -lt $lineas.Length; $i++) {
            if ($lineas[$i] -match '^\s*```') { $enCodigo = -not $enCodigo; continue }
            if (-not $enCodigo -and $lineas[$i] -match '^(#{1,3})\s+(.+)$') { $titulos += ('{0,6}  {1} {2}' -f ($i + 1), $Matches[1], $Matches[2]) }
        }
        $idx = "# Indice de $slug.md (linea  titulo)`n`nAbrir con Read: offset = linea, limit = hasta el titulo siguiente.`n`n``````text`n" + ($titulos -join "`n") + "`n```````n"
        [IO.File]::WriteAllText((Join-Path $Destino "$slug.indice.md"), $idx, $utf8)
        # Carpeta hermana de imagenes (<nombre>-imagenes): se copia con el mismo nombre para que los enlaces relativos funcionen
        $imgDir = Join-Path $item.DirectoryName ($item.BaseName + '-imagenes')
        if (Test-Path $imgDir -PathType Container) {
            Copy-Item $imgDir (Join-Path $Destino (Split-Path $imgDir -Leaf)) -Recurse -Force
            $e.imagenes = @(Get-ChildItem $imgDir -File -Filter *.jpg).Count + @(Get-ChildItem $imgDir -File -Filter *.png).Count
            $e.carpetaImagenes = Split-Path $imgDir -Leaf
            Ok "$(Split-Path $imgDir -Leaf) ($($e.imagenes) imagenes)"
        }
        $e.lineas = $lineas.Length
        $e.titulos = $titulos.Count
        Ok "$slug.md ($($lineas.Length) lineas, $($titulos.Count) titulos)"
    } else {
        $dir = Join-Path $Destino $slug
        New-Item -ItemType Directory -Force -Path (Join-Path $dir 'paginas') | Out-Null
        Copy-Item $item.FullName (Join-Path $dir "$slug.pdf") -Force
        $e.paginas = 0
        if ($pdftotext) {
            $tmp = Join-Path $dir '_texto.tmp'
            # PS 5.1 con Stop convierte cualquier aviso de stderr (ej. 'Syntax Warning') en error: tolerarlo aqui
            $ErrorActionPreference = 'Continue'
            & $pdftotext.Source -layout -enc UTF-8 $item.FullName $tmp 2>$null
            $ErrorActionPreference = 'Stop'
            if (Test-Path $tmp) {
                $paginas = [IO.File]::ReadAllText($tmp, [Text.Encoding]::UTF8) -split "`f"
                if ($paginas.Count -gt 1 -and -not $paginas[-1].Trim()) { $paginas = $paginas[0..($paginas.Count - 2)] }
                $sb = New-Object Text.StringBuilder
                [void]$sb.Append("# Texto de $slug.pdf (extraido con pdftotext; la imagen de cada pagina esta en paginas\p-NNN.jpg)`n`n")
                for ($p = 0; $p -lt $paginas.Count; $p++) {
                    $limpio = [regex]::Replace($paginas[$p], '[\x00-\x08\x0B\x0C\x0E-\x1F]', '')
                    [void]$sb.Append("## Pagina $($p + 1)`n`n$($limpio.TrimEnd())`n`n")
                }
                [IO.File]::WriteAllText((Join-Path $dir 'texto.md'), $sb.ToString(), $utf8)
                Remove-Item $tmp -Force
                $e.paginas = $paginas.Count
                Ok "$slug\texto.md ($($paginas.Count) paginas)"
            } else { Warn "pdftotext no pudo leer $($item.Name)" }
        } else { Warn "sin pdftotext (Poppler o MiKTeX): de $($item.Name) queda solo el PDF" }
        if ($pdftoppm) {
            $ErrorActionPreference = 'Continue'
            & $pdftoppm.Source -jpeg -jpegopt quality=75 -r 100 $item.FullName (Join-Path $dir 'paginas\p') 2>$null
            $ErrorActionPreference = 'Stop'
            $n = @(Get-ChildItem (Join-Path $dir 'paginas') -Filter '*.jpg').Count
            if ($n -gt 0) { Ok "$slug\paginas ($n imagenes)" } else { Warn "pdftoppm no genero imagenes de $($item.Name)" }
            $e.imagenes = $n
        } else { Warn "sin pdftoppm (Poppler o MiKTeX): de $($item.Name) no hay imagenes por pagina" }
    }
    $entradas += New-Object PSObject -Property $e
}

# 3. INDICE.md
$sb = New-Object Text.StringBuilder
[void]$sb.Append("# Guias de diseno de UI (Metodo pBravoT)`n`n")
[void]$sb.Append("> Generado por diseno-preparar.ps1 el $(Get-Date -Format 'yyyy-MM-dd HH:mm'). No editar: se regenera en cada instalacion de la semilla.`n")
[void]$sb.Append("> Protocolo: ~/.claude/PBRAVOT-DISENO.md. Leer SIEMPRE antes de disenar o tocar una UI o una parte de ella.`n`n")
[void]$sb.Append("## Como usarlas`n`n")
[void]$sb.Append("1. Ver abajo 'Que guia manda en cada tema': para cada tema se lee PRIMERO la guia principal de ese tema; las demas complementan. Si dos guias se contradicen, manda la principal del tema y se anota la contradiccion en el contrato. Si una guia trae su propia seccion de uso (ej. 'Como usar este documento'), seguirla.`n")
[void]$sb.Append("2. Guias .md: abrir su indice (<slug>.indice.md) y leer con Read solo las secciones que aplican (offset = linea del titulo).`n")
[void]$sb.Append("3. Guias .pdf: buscar el tema con Grep en <slug>/texto.md (marcas '## Pagina N') y mirar con Read las imagenes <slug>/paginas/p-NNN.jpg de esas paginas: los ejemplos bien/mal son visuales. La numeracion impresa del libro puede diferir de N.`n")
[void]$sb.Append("4. Citar en la entrega las reglas aplicadas: [Guia 2.3 Espaciado], [<slug> p.N].`n`n")
[void]$sb.Append("## Que guia manda en cada tema`n`n")
foreach ($e in $entradas) {
    $nom = if ($e.tipo -eq 'md') { "$($e.slug).md" } else { "$($e.slug)/" }
    if ($e.rol -match '^complemento') { [void]$sb.Append("- **$nom** es $($e.rol)`n") } elseif ($e.rol) { [void]$sb.Append("- **$nom** es PRINCIPAL para: $($e.rol)`n") }
}
[void]$sb.Append("- Temas que ninguna guia reclama: manda **$(if ($entradas[0].tipo -eq 'md') { "$($entradas[0].slug).md" } else { "$($entradas[0].slug)/" })** (la primera de la lista).`n`n")
[void]$sb.Append("## Guias instaladas`n`n")
$i = 0
foreach ($e in $entradas) {
    $i++
    $rol = ''
    if ($e.tipo -eq 'md') {
        $im = if ($e.carpetaImagenes) { " Imagenes de ejemplo: $($e.carpetaImagenes)/ ($($e.imagenes))." } else { '' }; [void]$sb.Append("$i. **$($e.slug).md**$rol - $($e.lineas) lineas. Indice: $($e.slug).indice.md.$im Origen: $($e.origen)`n")
    } else {
        [void]$sb.Append("$i. **$($e.slug)/**$rol - PDF de $($e.paginas) paginas: $($e.slug)/$($e.slug).pdf, $($e.slug)/texto.md, $($e.slug)/paginas/ ($($e.imagenes) imagenes). Origen: $($e.origen)`n")
    }
}
foreach ($e in $entradas | Where-Object { $_.tipo -eq 'pdf' -and $_.paginas -gt 0 }) {
    $txt = [IO.File]::ReadAllText((Join-Path $Destino "$($e.slug)\texto.md"), [Text.Encoding]::UTF8)
    $m = [regex]::Match($txt, '(?s)## Pagina (\d+)\s*\n((?:(?!## Pagina).)*?(contents|contenido|indice).*?)(?=## Pagina|\z)', 'IgnoreCase')
    if ($m.Success) {
        $toc = [regex]::Replace($m.Groups[2].Value, '\.{3,}', ' ... ')
        $toc = [regex]::Replace($toc, '[ \t]{2,}', ' ')
        $toc = [regex]::Replace($toc, '(\r?\n){2,}', "`n")
        [void]$sb.Append("`n## Tabla de contenidos de $($e.slug) (pagina $($m.Groups[1].Value) del PDF)`n`n``````text`n$($toc.Trim())`n```````n")
    }
}
if ($avisos.Count) { [void]$sb.Append("`n## Avisos de la generacion`n`n" + (($avisos | ForEach-Object { "- $_" }) -join "`n") + "`n") }
[IO.File]::WriteAllText((Join-Path $Destino 'INDICE.md'), $sb.ToString(), $utf8)
Ok "$Destino\INDICE.md ($($entradas.Count) guias)"
exit 0
