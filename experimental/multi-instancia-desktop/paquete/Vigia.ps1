param([switch]$UnaVuelta)
$ErrorActionPreference = 'Stop'

# Vigia: reabre las instancias secundarias que Windows cierra al actualizar Claude Desktop.
# Una sola instancia (mutex local). Nunca registra enlaces de login ni datos de sesion.

function ConvertTo-HoraVigia {
    param([string]$Texto)
    if ([string]::IsNullOrWhiteSpace($Texto)) { return $null }
    try { return [datetime]::Parse($Texto, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::RoundtripKind) }
    catch { return $null }
}

function Get-RutaNormalizada {
    param([string]$Ruta)
    if ([string]::IsNullOrWhiteSpace($Ruta)) { return '' }
    return $Ruta.Trim().TrimEnd('\', '/').Replace('/', '\').ToLowerInvariant()
}

# Devuelve solo CommandLine de la app del paquete. Excluye el CLI de Claude Code.
function Select-LineasClaudeApp {
    param($Procesos)
    $salida = @()
    foreach ($p in @($Procesos)) {
        if (-not $p) { continue }
        $exe = [string]$p.ExecutablePath
        if ($exe -and ($exe.IndexOf('\WindowsApps\Claude_', [StringComparison]::OrdinalIgnoreCase) -ge 0)) {
            $salida += [string]$p.CommandLine
        }
    }
    return @($salida)
}

# Devuelve los perfiles abiertos segun la linea de comandos de cada claude.exe.
# Los hijos de Principal llevan su dataDir; cuentan como Principal.
function Get-PerfilesAbiertos {
    param([string[]]$Lineas, $Perfiles)
    $mapa = @()
    foreach ($prop in @($Perfiles.PSObject.Properties)) {
        $ruta = [string]$prop.Value.dataDir
        $mapa += @{ Nombre = $prop.Name; Ruta = (Get-RutaNormalizada $ruta) }
    }
    $vistos = New-Object System.Collections.ArrayList
    foreach ($linea in @($Lineas)) {
        if ([string]::IsNullOrWhiteSpace($linea)) { continue }
        $pos = $linea.IndexOf('--user-data-dir=', [StringComparison]::OrdinalIgnoreCase)
        if ($pos -lt 0) {
            if (-not $vistos.Contains('Principal')) { [void]$vistos.Add('Principal') }
            continue
        }
        $resto = $linea.Substring($pos + 16)
        if ($resto.StartsWith('"')) {
            $fin = $resto.IndexOf('"', 1)
            if ($fin -lt 2) { continue }
            $valor = $resto.Substring(1, $fin - 1)
        } else {
            $valor = @($resto -split '\s+')[0]
        }
        $normal = Get-RutaNormalizada $valor
        foreach ($m in $mapa) {
            if ($m.Ruta -and $m.Ruta -eq $normal) {
                if (-not $vistos.Contains($m.Nombre)) { [void]$vistos.Add($m.Nombre) }
                break
            }
        }
    }
    return @($vistos)
}

# Funcion pura: decide con la hora inyectada, sin tocar el sistema.
function Get-VigiaDecision {
    param(
        $Estado,
        [string[]]$Abiertos = @(),
        [string]$Version = '',
        [bool]$ExeNuevaExiste = $true,
        [datetime]$Hora = (Get-Date)
    )
    $hora = $Hora.ToUniversalTime()
    if (-not $Estado) {
        $Estado = @{ version = ''; versionVista = $null; abiertos = @(); pendientes = @(); reintentados = @(); ultimaActividad = $hora.ToString('o') }
    }
    $prevVersion = [string]$Estado.version
    $versionVista = ConvertTo-HoraVigia ([string]$Estado.versionVista)
    $ultima = ConvertTo-HoraVigia ([string]$Estado.ultimaActividad)
    if (-not $ultima) { $ultima = $hora }
    $abiertosAhora = @(@($Abiertos) | Where-Object { $_ } | ForEach-Object { [string]$_ } | Select-Object -Unique)
    $reintentados = @(@($Estado.reintentados) | Where-Object { $_ } | ForEach-Object { [string]$_ })
    $pendientes = @()
    foreach ($p in @($Estado.pendientes)) {
        if (-not $p) { continue }
        $desde = ConvertTo-HoraVigia ([string]$p.desde)
        if (-not $desde) { $desde = $hora }
        $pendientes += @{ perfil = [string]$p.perfil; desde = $desde; version = [string]$p.version }
    }
    $eventos = @()
    $versionActual = $prevVersion
    $cambio = ($Version -ne '') -and ($Version -ne $prevVersion)
    if ($cambio) {
        $versionActual = $Version
        $versionVista = $hora
        $reintentados = @()
        $eventos += ('version ' + $Version)
    }

    # Un perfil que volvio ya no esta pendiente.
    $quedan = @()
    foreach ($p in $pendientes) { if ($abiertosAhora -notcontains $p.perfil) { $quedan += $p } }
    $pendientes = $quedan

    # Cierres nuevos, con la version de la vuelta anterior (el proceso muere antes del cambio).
    foreach ($perfilCrudo in @($Estado.abiertos)) {
        if (-not $perfilCrudo) { continue }
        $perfil = [string]$perfilCrudo
        if ($abiertosAhora -contains $perfil) { continue }
        $ya = $false
        foreach ($p in $pendientes) { if ($p.perfil -eq $perfil) { $ya = $true; break } }
        if ($ya) { continue }
        $pendientes += @{ perfil = $perfil; desde = $hora; version = $prevVersion }
        $eventos += ('cierre ' + $perfil)
    }

    # Cierre manual: mas de 3 minutos sin cambio de version se descarta.
    $quedan = @()
    foreach ($p in $pendientes) {
        if (($p.version -eq $versionActual) -and ((($hora - $p.desde).TotalMinutes) -gt 3)) {
            $eventos += ('descarte ' + $p.perfil)
            continue
        }
        $quedan += $p
    }
    $pendientes = $quedan

    # Reapertura: 45 s secundarias, 120 s Principal, una vez por version.
    $reabrir = @()
    if (($Version -ne '') -and $versionVista -and $ExeNuevaExiste) {
        $desdeVersion = ($hora - $versionVista).TotalSeconds
        $quedan = @()
        foreach ($p in $pendientes) {
            $espera = 45
            if ($p.perfil -eq 'Principal') { $espera = 120 }
            if (($p.version -ne $versionActual) -and ($desdeVersion -ge $espera) -and ($reintentados -notcontains $p.perfil)) {
                $reabrir += $p.perfil
                $reintentados += $p.perfil
                $eventos += ('reabrir ' + $p.perfil)
                continue
            }
            $quedan += $p
        }
        $pendientes = $quedan
    }

    $actividad = ($abiertosAhora.Count -gt 0) -or ($pendientes.Count -gt 0) -or $cambio
    $ultimaNueva = $ultima
    if ($actividad) { $ultimaNueva = $hora }
    $parar = ($abiertosAhora.Count -eq 0) -and ($pendientes.Count -eq 0) -and ((($hora - $ultimaNueva).TotalMinutes) -ge 30)

    $pendSalida = @()
    foreach ($p in $pendientes) {
        $pendSalida += [ordered]@{ perfil = $p.perfil; desde = $p.desde.ToUniversalTime().ToString('o'); version = $p.version }
    }
    $nuevo = [ordered]@{
        version = $versionActual
        versionVista = $null
        abiertos = @($abiertosAhora)
        pendientes = @($pendSalida)
        reintentados = @($reintentados)
        ultimaActividad = $ultimaNueva.ToUniversalTime().ToString('o')
    }
    if ($versionVista) { $nuevo.versionVista = $versionVista.ToUniversalTime().ToString('o') }
    return [pscustomobject]@{ Estado = $nuevo; Reabrir = @($reabrir); Eventos = @($eventos); Parar = $parar }
}

function Read-VigiaEstado {
    param([string]$Ruta)
    if (-not (Test-Path -LiteralPath $Ruta)) { return $null }
    try {
        $o = Get-Content -LiteralPath $Ruta -Raw | ConvertFrom-Json
        return @{
            version = [string]$o.version
            versionVista = $o.versionVista
            abiertos = @(@($o.abiertos) | Where-Object { $_ })
            pendientes = @(@($o.pendientes) | Where-Object { $_ })
            reintentados = @(@($o.reintentados) | Where-Object { $_ })
            ultimaActividad = $o.ultimaActividad
        }
    } catch { return $null }
}

function Write-VigiaLog {
    param([string]$Ruta, [string]$Evento)
    try {
        $linea = (Get-Date).ToUniversalTime().ToString('o') + ' ' + $Evento
        Add-Content -LiteralPath $Ruta -Value $linea -Encoding ASCII
        $lineas = @(Get-Content -LiteralPath $Ruta)
        if ($lineas.Count -gt 500) { $lineas[-500..-1] | Set-Content -LiteralPath $Ruta -Encoding ASCII }
    } catch { }
}

function Main {
    $mutex = $null
    try {
        $mutex = New-Object System.Threading.Mutex($false, 'Local\ClaudeMultiVigia')
        $tomado = $false
        try { $tomado = $mutex.WaitOne(0) } catch [System.Threading.AbandonedMutexException] { $tomado = $true }
        if (-not $tomado) { return }

        $bin = $PSScriptRoot
        $cfg = Join-Path $bin 'profiles.json'
        $estadoRuta = Join-Path $bin 'vigia-estado.json'
        $logRuta = Join-Path (Split-Path $bin -Parent) 'vigia.log'
        $ps = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
        $lanzador = Join-Path $bin 'Launch.ps1'
        $estado = Read-VigiaEstado $estadoRuta
        $raw = ''
        if (Test-Path -LiteralPath $estadoRuta) { try { $raw = Get-Content -LiteralPath $estadoRuta -Raw } catch { } }
        Write-VigiaLog $logRuta 'inicio'

        while ($true) {
            if (-not (Test-Path -LiteralPath $cfg)) { Write-VigiaLog $logRuta 'sin profiles.json'; break }
            $perfiles = $null
            try { $perfiles = (Get-Content -LiteralPath $cfg -Raw | ConvertFrom-Json).profiles } catch { }
            if (-not $perfiles) { Write-VigiaLog $logRuta 'sin profiles.json'; break }

            $procesos = @()
            $procesosOk = $true
            try { $procesos = @(Get-CimInstance Win32_Process -Filter "Name='claude.exe'" -ErrorAction Stop | Select-Object ExecutablePath, CommandLine) }
            catch { $procesosOk = $false }
            if (-not $procesosOk) {
                if ($UnaVuelta) { break }
                Start-Sleep -Seconds 15
                continue
            }
            $lineas = @(Select-LineasClaudeApp -Procesos $procesos)
            $abiertos = @(Get-PerfilesAbiertos -Lineas $lineas -Perfiles $perfiles)

            $version = ''
            $exe = $false
            try {
                $pkg = Get-AppxPackage -Name Claude -ErrorAction Stop | Sort-Object Version -Descending | Select-Object -First 1
                if ($pkg) {
                    $version = [string]$pkg.Version
                    $exe = Test-Path -LiteralPath (Join-Path $pkg.InstallLocation 'app\Claude.exe')
                }
            } catch { }

            $d = Get-VigiaDecision -Estado $estado -Abiertos $abiertos -Version $version -ExeNuevaExiste $exe -Hora (Get-Date)
            try {
                $json = $d.Estado | ConvertTo-Json -Depth 5
                if ($json.Trim() -ne ([string]$raw).Trim()) {
                    $tmp = $estadoRuta + '.tmp'
                    Set-Content -LiteralPath $tmp -Value $json -Encoding UTF8
                    Move-Item -LiteralPath $tmp -Destination $estadoRuta -Force
                    $raw = $json
                }
            } catch { }
            foreach ($ev in @($d.Eventos)) { Write-VigiaLog $logRuta ([string]$ev) }
            foreach ($perfil in @($d.Reabrir)) {
                try {
                    $argumentos = '-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "{0}" -Profile {1}' -f $lanzador, $perfil
                    Start-Process -FilePath $ps -ArgumentList $argumentos -WindowStyle Hidden -ErrorAction Stop
                } catch { Write-VigiaLog $logRuta ('error reabrir ' + $perfil) }
            }
            $estado = $d.Estado
            if ($d.Parar) { Write-VigiaLog $logRuta 'fin sin actividad'; break }
            if ($UnaVuelta) { break }
            Start-Sleep -Seconds 15
        }
    } finally {
        if ($mutex) {
            try { $mutex.ReleaseMutex() } catch { }
            $mutex.Dispose()
        }
    }
}

if ($MyInvocation.InvocationName -ne '.') { Main }
