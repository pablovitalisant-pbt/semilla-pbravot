# Prueba de la etapa de diseno (PBRAVOT-DISENO.md): diseno-preparar.ps1 y la linea diseno= de verificar.ps1.
$ErrorActionPreference = 'Stop'
function Assert($c, [string]$m) { if (-not $c) { Write-Host "FALLA: $m"; exit 1 }; Write-Host "ok: $m" }
$utf8 = New-Object Text.UTF8Encoding $false
$root = Join-Path $env:TEMP ('pbravot-diseno-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Force -Path $root | Out-Null
$prep = Join-Path $PSScriptRoot '..\diseno-preparar.ps1'
$verif = Join-Path $PSScriptRoot '..\verificar.ps1'

# (a) diseno-preparar: guia .md con nombre raro -> slug, indice con numero de linea, INDICE.md
$g = Join-Path $root 'Mi Guia de Diseno -- Autor -- (copia).md'
[IO.File]::WriteAllText($g, "# Titulo`n`ntexto`n`n## Parte 1`n``````md`n# no es titulo`n```````n### 1.1 Espaciado`n", $utf8)
$dest = Join-Path $root 'diseno'
$o = (& $prep -Guias $g, (Join-Path $root 'no-existe.pdf') -Destino $dest *>&1 | Out-String)
Assert (Test-Path (Join-Path $dest 'mi-guia-de-diseno.md')) "a) slug mi-guia-de-diseno.md ($o)"
$idx = [IO.File]::ReadAllText((Join-Path $dest 'mi-guia-de-diseno.indice.md'))
Assert ($idx -match '\s5\s+## Parte 1') 'a) indice: Parte 1 en la linea 5'
Assert ($idx -match '\s9\s+### 1.1 Espaciado') 'a) indice: 1.1 en la linea 9'
Assert ($idx -notmatch 'no es titulo') 'a) indice: ignora lineas dentro de bloques de codigo'
$ind = [IO.File]::ReadAllText((Join-Path $dest 'INDICE.md'))
Assert ($ind -match 'ninguna guia reclama: manda \*\*mi-guia-de-diseno\.md\*\*') 'a) temas sin rol: manda la primera'
Assert ($ind -match 'no existe') 'a) INDICE.md registra el aviso de la guia que falta'

# (a2) la misma guia en dos rutas: se instala una sola vez
$g2 = Join-Path $root 'copia-identica.md'; Copy-Item $g $g2
& $prep -Guias $g, $g2 -Destino (Join-Path $root 'd3') *>&1 | Out-Null
Assert (-not (Test-Path (Join-Path $root 'd3\copia-identica.md'))) 'a2) duplicada por contenido: se omite'
Assert (([IO.File]::ReadAllText((Join-Path $root 'd3\INDICE.md'))) -match '\(1 guias\)|1\. \*\*mi-guia' ) 'a2) INDICE con una sola guia'
# (a3) roles: "::" en -Guias > <archivo>.rol.txt > roles conocidos por nombre
$gA = Join-Path $root 'Guia A.md'; [IO.File]::WriteAllText($gA, "# A`n", $utf8); [IO.File]::WriteAllText("$gA.rol.txt", "procesos y checklist", $utf8)
$gB = Join-Path $root 'Libro Externo de Diseno.md'; [IO.File]::WriteAllText($gB, "# B`n", $utf8)
$gC = Join-Path $root 'Guia C.md'; [IO.File]::WriteAllText($gC, "# C`n", $utf8)
$rc = Join-Path $root 'roles.json'; [IO.File]::WriteAllText($rc, '[{"patron":"libro.?externo","rol":"fundamentos visuales"}]', $utf8)
& $prep -Guias $gA, $gB, "$($gC)::color, tipografia y contraste" -Destino (Join-Path $root 'd4') -RolesConocidos $rc *>&1 | Out-Null
$i4 = [IO.File]::ReadAllText((Join-Path $root 'd4\INDICE.md'))
Assert ($i4 -match '\*\*guia-a\.md\*\* es PRINCIPAL para: procesos y checklist') 'a3) rol desde <archivo>.rol.txt'
Assert ($i4 -match '\*\*libro-externo-de-diseno\.md\*\* es PRINCIPAL para: fundamentos visuales') 'a3) rol desde roles conocidos'
Assert ($i4 -match '\*\*guia-c\.md\*\* es PRINCIPAL para: color, tipografia y contraste') 'a3) rol con comas desde "::" (no se parte)'
Assert (-not (Test-Path (Join-Path $root 'd4\guia-c-color.md'))) 'a3) "::" no se toma como parte del nombre'
# (a4) carpeta hermana <nombre>-imagenes se copia; rol "complemento" se muestra como complemento
$gI = Join-Path $root 'Guia con fotos.md'; [IO.File]::WriteAllText($gI, "# G`n![x](Guia con fotos-imagenes/a.jpg)`n", $utf8)
New-Item -ItemType Directory -Force -Path (Join-Path $root 'Guia con fotos-imagenes') | Out-Null
[IO.File]::WriteAllBytes((Join-Path $root 'Guia con fotos-imagenes\a.jpg'), [byte[]](255, 216, 255, 217))
$gP = Join-Path $root 'Otra.md'; [IO.File]::WriteAllText($gP, "# O`n", $utf8)
& $prep -Guias $gI, "$($gP)::complemento de la otra" -Destino (Join-Path $root 'd5') *>&1 | Out-Null
Assert (Test-Path (Join-Path $root 'd5\Guia con fotos-imagenes\a.jpg')) 'a4) copia la carpeta hermana de imagenes'
$i5 = [IO.File]::ReadAllText((Join-Path $root 'd5\INDICE.md'))
Assert ($i5 -match 'Imagenes de ejemplo: Guia con fotos-imagenes/ \(1\)') 'a4) INDICE menciona la carpeta de imagenes'
Assert ($i5 -match '\*\*otra\.md\*\* es complemento de la otra') 'a4) rol complemento sin "PRINCIPAL"'
# (b) sin ninguna guia valida: exit 1
& $prep -Guias (Join-Path $root 'nada.md') -Destino (Join-Path $root 'd2') *>&1 | Out-Null
Assert ($LASTEXITCODE -eq 1) 'b) sin guias validas: exit 1'

# (c) verificar.ps1: colores en duro solo en lo que cambia el slice, excluye tokens y tests
$repo = Join-Path $root 'repo'
New-Item -ItemType Directory -Force -Path (Join-Path $repo 'src') | Out-Null
[IO.File]::WriteAllText((Join-Path $repo 'package.json'), '{"name":"x","scripts":{}}', $utf8)
[IO.File]::WriteAllText((Join-Path $repo 'src\viejo.tsx'), 'const v = "#123456"', $utf8)
Push-Location $repo
git init -q 2>&1 | Out-Null; git add -A 2>&1 | Out-Null
git -c user.email=t@t -c user.name=t commit -qm base 2>&1 | Out-Null
Pop-Location
$tsx = @(
    '<div className="bg-[#ff0000] p-4">',
    'const c = "#fff"',
    '<a href="#faq">faq</a>',
    '<b className="text-[hsl(var(--primary))]" id="#add-button" />',
    'const s = { color: "rgb(10, 20, 30)" }'
) -join "`n"
[IO.File]::WriteAllText((Join-Path $repo 'src\nuevo.tsx'), $tsx, $utf8)
[IO.File]::WriteAllText((Join-Path $repo 'src\globals.css'), ':root { --primary: #0a0a0a; }', $utf8)
[IO.File]::WriteAllText((Join-Path $repo 'src\nuevo.test.tsx'), 'expect("#ff0000")', $utf8)
$dt = Join-Path $root '_dt'
try {
& $verif -Repo $repo -Name t -Scripts nada -DtDir $dt *>&1 | Out-Null
$log = [IO.File]::ReadAllText((Join-Path $dt 'logs\verif-t.txt'))
Assert ($log -match 'diseno=NO_APLICA') "c) sin DESIGN.md: NO_APLICA"
[IO.File]::WriteAllText((Join-Path $repo 'DESIGN.md'), '# DESIGN', $utf8)
& $verif -Repo $repo -Name t -Scripts nada -DtDir $dt *>&1 | Out-Null
$log = [IO.File]::ReadAllText((Join-Path $dt 'logs\verif-t.txt'))
Assert ($log -match 'diseno=FALLA colores_en_duro=3') "c) 3 lineas con colores en duro: $log"
Assert ($log -match 'nuevo\.tsx:1:' -and $log -match 'nuevo\.tsx:2:' -and $log -match 'nuevo\.tsx:5:') 'c) lineas 1, 2 y 5'
Assert ($log -notmatch 'nuevo\.tsx:3:' -and $log -notmatch 'nuevo\.tsx:4:') 'c) ancla #faq, id #add-button y hsl(var()) no cuentan'
Assert ($log -notmatch 'globals\.css|viejo\.tsx|nuevo\.test') 'c) excluye tokens, tests y archivos que el slice no cambia'
Assert ($log -match '(?m)^FIN') 'c) termina con FIN'
Remove-Item (Join-Path $repo 'src\nuevo.tsx')
& $verif -Repo $repo -Name t -Scripts nada -DtDir $dt *>&1 | Out-Null
$log = [IO.File]::ReadAllText((Join-Path $dt 'logs\verif-t.txt'))
Assert ($log -match 'diseno=OK') 'c) sin colores en duro: OK'
} finally {
    # verificar.ps1 registra una espera y su inicio arranca un vigia oculto (vigia.pid en este _dt).
    # Se detiene SOLO el que arranco esta prueba: su CommandLine debe contener $root.
    Set-Location $env:TEMP
    Get-ChildItem $root -Recurse -Filter 'vigia.pid' -ErrorAction SilentlyContinue | ForEach-Object {
        $v = [int](Get-Content $_.FullName -Raw)
        $p = Get-CimInstance Win32_Process -Filter "ProcessId=$v" -ErrorAction SilentlyContinue
        if ($p -and $p.CommandLine -and $p.CommandLine.Contains($root)) {
            Stop-Process -Id $v -Force -ErrorAction SilentlyContinue
            Wait-Process -Id $v -Timeout 5 -ErrorAction SilentlyContinue
        }
    }
    Remove-Item $root -Recurse -Force -ErrorAction SilentlyContinue
}

# Asercion final: tras el finally no puede quedar ningun powershell.exe con la ruta de esta prueba.
$vivos = @(Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue |
    Where-Object { $_.CommandLine -and $_.CommandLine.Contains($root) })
if ($vivos.Count) {
    Write-Host "FALLA: quedan $($vivos.Count) vigia(s) de la prueba vivos (PID $($vivos.ProcessId -join ','))"
    exit 1
}

Write-Host 'RESULTADO: diseno OK'
exit 0
