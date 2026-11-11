# qa-env-prueba.ps1 - Entorno de prueba para test/build del Programador (Metodo pBravoT).
# Apunta las variables de <repo>\.pbravot\qa-entorno.json ("envDesde") a sus fuentes de prueba
# y se niega a seguir si alguna termina en el mismo host que la original. Uso (dot-source):
#   . qa-env-prueba.ps1 ; Set-PBravoTEnvPrueba -Repo <repo>
# Devuelve env_prueba=aplicado (VAR<-OTRA, host <host>) | env_prueba=no_configurado, sin valores.
# ponytail: parser/orden duplicados de qa-entorno.ps1 (el primero que define la variable gana).
function Get-PBravoTHostPrueba([string]$v) {
    try { $u = [Uri]$v; if ($u.Host) { return $u.Host.ToLower() } } catch { }
    return ''
}
function Read-PBravoTPruebaEnv([string]$Repo, $cfg) {
    $vals = @{}
    $archivos = @('.env.local', '.env'); if ($cfg.envArchivos) { $archivos = @($cfg.envArchivos) }
    foreach ($a in $archivos) {
        $p = Join-Path $Repo $a; if (-not (Test-Path $p)) { continue }
        foreach ($l in [IO.File]::ReadAllLines($p)) {
            $t = $l.Trim(); if ($t -eq '' -or $t.StartsWith('#')) { continue }
            $i = $t.IndexOf('='); if ($i -lt 1) { continue }
            $k = $t.Substring(0, $i).Trim(); if (-not $vals.ContainsKey($k)) { $vals[$k] = $t.Substring($i + 1).Trim().Trim('"').Trim("'") }
        }
    }
    $vals
}
function Set-PBravoTEnvPrueba {
    param([Parameter(Mandatory = $true)][string]$Repo)
    $cfgPath = Join-Path $Repo '.pbravot\qa-entorno.json'
    if (-not (Test-Path $cfgPath)) { return 'env_prueba=no_configurado' }
    $cfg = Get-Content $cfgPath -Raw | ConvertFrom-Json
    if (-not $cfg.envDesde) { return 'env_prueba=no_configurado' }
    $orig = Read-PBravoTPruebaEnv $Repo $cfg; $resumen = @()
    foreach ($p in $cfg.envDesde.PSObject.Properties) {
        if (-not $orig.ContainsKey($p.Value)) { throw "env_prueba: falta la variable $($p.Value) (fuente de $($p.Name)) en los archivos .env" }
        Set-Item "Env:$($p.Name)" $orig[$p.Value]
        $h = Get-PBravoTHostPrueba $orig[$p.Value]
        if (-not $h) { throw "env_prueba: $($p.Value) no define un host valido para $($p.Name)" }
        $resumen += "$($p.Name)<-$($p.Value), host $h"
    }
    foreach ($g in @($cfg.guardas)) {
        if (-not $g) { continue }
        $f = [Environment]::GetEnvironmentVariable($g.var, 'Process')
        if (-not $f) { throw "env_prueba: GUARDA: $($g.var) quedo sin valor" }
        $hf = Get-PBravoTHostPrueba $f; $ho = Get-PBravoTHostPrueba $orig[$g.distintoDe]
        if (-not $hf) { throw "env_prueba: GUARDA: $($g.var) no apunta a un host valido" }
        if ($ho -and $hf -eq $ho) { throw "env_prueba: GUARDA: $($g.var) apunta al mismo host que $($g.distintoDe) ($hf). Se aborta para no tocar produccion." }
    }
    'env_prueba=aplicado (' + ($resumen -join '; ') + ')'
}
