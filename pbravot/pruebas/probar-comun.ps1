# probar-comun.ps1 - Pruebas de pbravot/pbravot-comun.ps1 (helpers compartidos del Modo PowerShell).
# Casos 1-9. Codigo 0 si todos pasan.
$ErrorActionPreference = 'Continue'
$raiz = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$dir = Join-Path $raiz 'pbravot'
$comun = Join-Path $dir 'pbravot-comun.ps1'
$script:fallas = 0

function Probar {
    param([int]$N, [string]$Nombre, [scriptblock]$Cuerpo)
    try {
        if (& $Cuerpo) { "caso ${N}: $Nombre OK" }
        else { "caso ${N}: $Nombre FALLA"; $script:fallas++ }
    } catch {
        "caso ${N}: $Nombre FALLA ($($_.Exception.Message))"; $script:fallas++
    }
}

. $comun
Probar 1 'pbravot-comun.ps1 existe y define los helpers' {
    (Test-Path $comun) -and [bool](Get-Command Get-PBravoTDetachArgs -ErrorAction SilentlyContinue) -and
        [bool](Get-Command Get-PBravoTPlaywright -ErrorAction SilentlyContinue) -and
        [bool](Get-Command Get-PBravoTNavegador -ErrorAction SilentlyContinue) -and
        [bool](Get-Command Get-PBravoTPlaywrightVersion -ErrorAction SilentlyContinue) -and
        [bool](Get-Command Start-PBravoTDetach -ErrorAction SilentlyContinue)
}

Probar 2 'lee la version de playwright-mcp.txt y encuentra su playwright-core' {
    $t = Join-Path $env:TEMP ('pc2-' + [guid]::NewGuid().ToString('N'))
    $npx = Join-Path $t '_npx'
    $a = Join-Path $npx 'aaa\node_modules\@playwright\mcp'
    $b = Join-Path $npx 'bbb\node_modules\@playwright\mcp'
    New-Item -ItemType Directory -Force -Path $a, $b | Out-Null
    '{"version": "0.0.85"}' | Set-Content (Join-Path $a 'package.json')
    '{"version": "9.9.9"}' | Set-Content (Join-Path $b 'package.json')
    $txt = Join-Path $t 'playwright-mcp.txt'
    "9.9.9`n" | Set-Content $txt
    $r = Get-PBravoTPlaywright -Archivo $txt -RaizNpx $npx
    $ok = ($r.Version -eq '9.9.9') -and ($r.Core -match '\\bbb\\node_modules\\playwright-core$') -and
        ($r.FaltaCore -eq 'no encuentro playwright-core (ejecutar instalar-semilla.ps1)')
    Remove-Item $t -Recurse -Force -ErrorAction SilentlyContinue
    $ok
}

Probar 3 'version ausente del cache: Core vacio y mensaje exacto' {
    $t = Join-Path $env:TEMP ('pc3-' + [guid]::NewGuid().ToString('N'))
    $npx = Join-Path $t '_npx'
    $a = Join-Path $npx 'aaa\node_modules\@playwright\mcp'
    New-Item -ItemType Directory -Force -Path $a | Out-Null
    '{"version": "0.0.85"}' | Set-Content (Join-Path $a 'package.json')
    $txt = Join-Path $t 'playwright-mcp.txt'
    "8.8.8`n" | Set-Content $txt
    $r = Get-PBravoTPlaywright -Archivo $txt -RaizNpx $npx
    $ok = ($r.Version -eq '8.8.8') -and ($r.Core -eq '') -and
        ($r.FaltaCore -eq 'no encuentro playwright-core (ejecutar instalar-semilla.ps1)')
    Remove-Item $t -Recurse -Force -ErrorAction SilentlyContinue
    $ok
}

Probar 4 'qa-prod y qa.ps1 ya no fijan la version a mano' {
    $qp = [IO.File]::ReadAllText((Join-Path $dir 'qa-prod.ps1'))
    $qs = [IO.File]::ReadAllText((Join-Path $dir 'qa-prod-sesion.ps1'))
    $qa = [IO.File]::ReadAllText((Join-Path $dir 'qa.ps1'))
    ($qp -notmatch '0\.0\.85') -and ($qp -match 'Get-PBravoTPlaywright') -and
        ($qs -match 'Get-PBravoTPlaywright') -and ($qa -match 'Get-PBravoTPlaywrightVersion')
}

Probar 5 'navegador: Chrome si existe, si no Edge; los scripts ya no lo eligen' {
    $f = Join-Path $env:TEMP ('chrome-' + [guid]::NewGuid().ToString('N') + '.exe')
    $sin = Get-PBravoTNavegador -Rutas @('C:\no\existe\chrome1.exe', 'C:\no\existe\chrome2.exe')
    New-Item -ItemType File -Force -Path $f | Out-Null
    $con = Get-PBravoTNavegador -Rutas @('C:\no\existe\chrome1.exe', $f)
    Remove-Item $f -Force -ErrorAction SilentlyContinue
    $ok = ($sin -eq 'msedge') -and ($con -eq 'chrome')
    foreach ($s in 'qa.ps1', 'qa-prod.ps1', 'qa-prod-sesion.ps1') {
        if ([IO.File]::ReadAllText((Join-Path $dir $s)) -match 'msedge') { $ok = $false }
    }
    $ok
}

Probar 6 'los argumentos del relanzado son exactamente los de hoy' {
    $r = Get-PBravoTDetachArgs -Script 'C:\mi carpeta\qa.ps1' -Argumentos '-Repo "C:\mi repo" -Name "n 1" -Visible'
    $r -eq '-NoLogo -NoProfile -ExecutionPolicy Bypass -File "C:\mi carpeta\qa.ps1" -Repo "C:\mi repo" -Name "n 1" -Visible'
}

Probar 7 'el relanzado usa powershell.exe oculto y los mismos argumentos' {
    $script:visto = $null
    function Start-Process {
        param($FilePath, $ArgumentList, $WindowStyle)
        $script:visto = [pscustomobject]@{ FilePath = $FilePath; ArgumentList = $ArgumentList; WindowStyle = $WindowStyle }
    }
    Start-PBravoTDetach -Script 'C:\mi carpeta\qa.ps1' -Argumentos '-Repo "C:\mi repo" -Name "n 1" -Visible'
    $esperado = Get-PBravoTDetachArgs -Script 'C:\mi carpeta\qa.ps1' -Argumentos '-Repo "C:\mi repo" -Name "n 1" -Visible'
    $v = $script:visto
    $ok = $v -and ($v.FilePath -eq 'powershell.exe') -and ($v.WindowStyle -eq 'Hidden') -and ($v.ArgumentList -eq $esperado)
    Remove-Item function:Start-Process
    $ok
}

Probar 8 'pbravot-comun.ps1 define el parser unico de .env' {
    [bool](Get-Command Read-PBravoTEnvArchivos -ErrorAction SilentlyContinue) -and
        ([IO.File]::ReadAllText($comun) -match 'function Read-PBravoTEnvArchivos')
}

Probar 9 'Read-PBravoTEnvArchivos: primero gana, comillas, comentarios y orden configurable' {
    $r = Join-Path $env:TEMP ('pc9-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Force -Path $r | Out-Null
    [IO.File]::WriteAllLines((Join-Path $r '.env.local'), @('A=1', 'B="dos"', '# comentario', 'SINIGUAL', ''))
    [IO.File]::WriteAllLines((Join-Path $r '.env'), @('A=otro', "C='tres'", 'D = cuatro '))
    $v1 = Read-PBravoTEnvArchivos -Repo $r
    $v2 = Read-PBravoTEnvArchivos -Repo $r -Cfg ([pscustomobject]@{ envArchivos = @('.env') })
    $ok = ($v1['A'] -eq '1') -and ($v1['B'] -eq 'dos') -and ($v1['C'] -eq 'tres') -and ($v1['D'] -eq 'cuatro') -and
        (-not $v1.ContainsKey('SINIGUAL')) -and (-not $v1.ContainsKey('# comentario')) -and
        ($v2['A'] -eq 'otro') -and (-not $v2.ContainsKey('B'))
    Remove-Item $r -Recurse -Force -ErrorAction SilentlyContinue
    $ok
}

if ($script:fallas -eq 0) { 'RESULTADO: OK 9/9'; exit 0 }
"RESULTADO: FALLA $($script:fallas)/9"
exit 1
