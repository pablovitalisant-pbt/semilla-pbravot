# qa-prod-cobertura.ps1 - Cobertura del humo en produccion (Metodo pBravoT).
# Se dot-sourcea desde qa-prod.ps1 y desde las pruebas.
# Proyectos Next.js: rutas deducidas de los page.* del App Router (sin segmentos dinamicos).
# Proyectos Vite/React Router: humoProd.rutasDesde, un comando que imprime JSON con las rutas.
# Tambien normaliza humoProd.permitirPost al mapa host -> regex que usan el humo y el navegador.

# permitirPost: string = host de la app (comportamiento Next.js de siempre); objeto = { "<host>": "<regex>" },
# para permitir POST de lectura a una API cross-origin (ej. RPC de Supabase) sin abrir el resto de hosts.
function Get-MapaPermitirPost {
    param($HumoProd, [string]$hostApp)
    $m = @{}
    if (-not $HumoProd.permitirPost) { return $m }
    if ($HumoProd.permitirPost -is [string]) { $m[$hostApp.ToLower()] = [string]$HumoProd.permitirPost; return $m }
    foreach ($p in $HumoProd.permitirPost.PSObject.Properties) { if ($p.Name -and $p.Value) { $m[$p.Name.ToLower()] = [string]$p.Value } }
    return $m
}

function Get-RutasProyecto {
    param([string]$Repo, $HumoProd)
    if ($HumoProd.rutasDesde) {
        $cmd = [string]$HumoProd.rutasDesde
        Push-Location $Repo
        try {
            $prev = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
            $raw = (@(& cmd.exe /c $cmd 2>$null) -join "`n")
            $code = $LASTEXITCODE
            $ErrorActionPreference = $prev
        } finally { Pop-Location }
        if ($code -ne 0) { throw "rutasDesde fallo (exit $code): $cmd" }
        try { $j = $raw | ConvertFrom-Json } catch { throw "rutasDesde no imprimio JSON valido: $($_.Exception.Message)" }
        # Formato: ["/ruta", ...] o { "rutas": ["/ruta", ...] }. Las dinamicas (:id, *) se ignoran:
        # el humo navega rutas concretas.
        $lista = if ($j -is [array]) { @($j) } elseif ($null -ne $j.rutas) { @($j.rutas) } else { throw 'rutasDesde debe imprimir un array JSON de rutas o {"rutas":[...]}' }
        $out = @()
        foreach ($r in $lista) {
            $s = ([string]$r).Trim()
            if (-not $s -or $s -match '[:*]') { continue }
            if (-not $s.StartsWith('/')) { $s = '/' + $s }
            if ($s.Length -gt 1) { $s = $s.TrimEnd('/') }
            if ($out -notcontains $s) { $out += $s }
        }
        return @($out)
    }
    $out = @()
    foreach ($fc in @(git -C $Repo ls-files 2>$null)) {
        $mm = [regex]::Match([string]$fc, '^(?:src/)?app/(?:(.*)/)?page\.[jt]sx?$')
        if (-not $mm.Success -or $mm.Groups[1].Value -match '\[') { continue }
        $rt = '/' + ((($mm.Groups[1].Value -split '/') | Where-Object { $_ -and $_ -notmatch '^\(.*\)$' -and $_ -notmatch '^@' }) -join '/')
        if ($out -notcontains $rt) { $out += $rt }
    }
    return @($out)
}

function Get-PantallasSinCaso {
    param([string[]]$RutasProyecto, $HumoProd)
    $conCaso = @()
    foreach ($r in @($HumoProd.publicas)) { if ($r -and $r.ruta) { $conCaso += [string]$r.ruta } }
    foreach ($r in @($HumoProd.privadas)) { if ($r -and $r.ruta) { $conCaso += [string]$r.ruta } }
    $sin = @()
    foreach ($rt in @($RutasProyecto)) {
        if ($HumoProd.excluir -and $rt -match [string]$HumoProd.excluir) { continue }
        if ($conCaso -notcontains $rt -and $sin -notcontains $rt) { $sin += $rt }
    }
    return @($sin)
}
