# probar-deep-codex.ps1 - Contrato observable de deep.ps1 y codex.ps1 (slice lim3).
# Congela el comportamiento con CLIs falsos en PATH: nunca se lanza el CLI real.
#   -Salida <dir>  escribe la foto golden de cada caso (solo si TODOS pasan)
#   -Contra <dir>  compara contra esa foto (regresion para el refactor)
# Sin flags: solo corre los casos. Codigo 0 si todo pasa.
param([string]$Salida = '', [string]$Contra = '')
$ErrorActionPreference = 'Stop'
$pbr = Split-Path $PSScriptRoot -Parent
$deep = Join-Path $pbr 'deep.ps1'
$codex = Join-Path $pbr 'codex.ps1'
$utf8 = New-Object Text.UTF8Encoding $false
$tmp = Join-Path $env:TEMP ('pdc-' + [guid]::NewGuid().ToString('N'))
$bin = Join-Path $tmp 'bin'
$repo = Join-Path $tmp 'repo'
$script:resultados = New-Object Collections.ArrayList
$script:fallas = 0
$clavesDeep = 'exit,programador,model,effort,fase,env_prueba,inicio,fin,segundos,session_id,is_error,num_turns,cost_usd'
$clavesCodex = 'exit,programador,model,fase,env_prueba,inicio,fin,segundos,head_antes,head_despues,commit_indebido'

function Leer([string]$P) {
    if (-not ($P -and (Test-Path $P))) { return $null }
    [IO.File]::ReadAllText($P, [Text.Encoding]::UTF8).Replace("`r`n", "`n")
}
function Escribir([string]$P, [string]$T) {
    New-Item -ItemType Directory -Force -Path (Split-Path $P -Parent) | Out-Null
    [IO.File]::WriteAllText($P, $T, $utf8)
}
function Correr([string]$Script, [string[]]$Argumentos) {
    $eap = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try { $s = & powershell -NoProfile -ExecutionPolicy Bypass -File $Script @Argumentos 2>&1 | Out-String -Width 4096 }
    finally { $ErrorActionPreference = $eap }
    [pscustomobject]@{ Salida = $s; Codigo = $LASTEXITCODE }
}
function Norm([string]$s) {
    if ($null -eq $s) { $s = '' }
    $s = $s.Replace($tmp, '<TMP>').Replace($pbr, '<PBR>').Replace($HOME, '<HOME>')
    $s = $s -replace '(?m)^(inicio|fin)=.*$', '$1=<T>'
    $s = $s -replace '(?m)^segundos=.*$', 'segundos=<N>'
    $s = $s -replace '\b[0-9a-f]{40}\b', '<SHA>'
    $s = $s -replace '(?m)^\d{4}-\d{2}-\d{2}T[0-9:]+,', '<TS>,'
    $s = $s -replace '(?m)^(<TS>,[^,]+),\d+,', '$1,<N>,'
    $s.Replace("`r`n", "`n").Replace("`r", '<CR>')
}
function Claves([string]$t) { @($t -split "`r?`n" | Where-Object { $_ -match '^[a-z_]+=' } | ForEach-Object { ($_ -split '=')[0] }) }
function EnvVacio([string]$t) { (@($t -split "`r?`n" | Where-Object { $_ -match '=.+' })).Count -eq 0 }
function Cap([string]$CapDir, [string]$Nom) { $p = Join-Path $CapDir $Nom; if (Test-Path $p) { Leer $p } else { '<SIN CAPTURA>' } }
function Nuevo-Dt([string]$Id) {
    $dt = Join-Path $tmp "dt-$Id"
    New-Item -ItemType Directory -Force -Path (Join-Path $dt 'prompts') | Out-Null
    $dt
}
function Prompt([string]$Dt, [string]$Nombre = 'p1', [string]$Texto = 'PROMPT-FAKE') {
    Escribir (Join-Path (Join-Path $Dt 'prompts') "$Nombre.md") $Texto
}
function Env-Fake([string]$Id, [hashtable]$Extra = @{}) {
    Remove-Item Env:FAKE_EXIT, Env:FAKE_DORMIR_MS, Env:FAKE_SIN_MD -ErrorAction SilentlyContinue
    $d = Join-Path $tmp "cap-$Id"
    $env:FAKE_CAPTURA = $d
    foreach ($k in $Extra.Keys) { Set-Item "Env:$k" $Extra[$k] }
    $d
}
function Espera-Vieja([string]$Dt, [string]$Nombre, [int]$Minutos) {
    $e = Join-Path (Join-Path $Dt 'esperas') "$Nombre.json"
    New-Item -ItemType Directory -Force -Path (Split-Path $e -Parent) | Out-Null
    @{ name = $Nombre; tipo = 'otro'; estado = 'corriendo'; inicio = (Get-Date).AddMinutes(-$Minutos).ToString('s')
        estimadoMin = 20; base = ''; recordatorio = $null; fin = $null; revisado = $null } |
        ConvertTo-Json -Compress | Set-Content $e -Encoding utf8
}
function Forma-Stdin([string]$CapDir, [string]$Cli) {
    $s = Cap $CapDir "$Cli-stdin.txt"
    $iD = $s.IndexOf('Antepuesto por deep.ps1')
    $iB = $s.IndexOf('BASE-FAKE')
    $iP = $s.IndexOf('PROMPT-FAKE')
    $orden = ($iD -ge 0) -and (($iB -lt 0) -or ($iB -gt $iD)) -and (($iP -lt 0) -or ($iP -gt $iD))
    "diseno=$($iD -ge 0) base=$($iB -ge 0) prompt=$($iP -ge 0) orden_diseno_primero=$orden prefijo_codex=$($s.StartsWith('Lee primero AGENTS.md/CLAUDE.md'))"
}
function Volcar([string]$Id, [int]$Codigo, [string]$Consola, [string]$Dt, [string]$CapDir, [string]$Cli, [string]$Nombre = 'p1') {
    $l = New-Object Collections.Generic.List[string]
    $l.Add("caso=$Id"); $l.Add("exit=$Codigo"); $l.Add('--- consola'); $l.Add((Norm $Consola))
    $lg = Join-Path $Dt 'logs'
    foreach ($k in 'done', 'json', 'md', 'err', 'git') {
        $n = switch ($k) { 'err' { "$Nombre.err.txt" } 'git' { "$Nombre.git.txt" } default { "$Nombre.$k" } }
        $p = Join-Path $lg $n
        $l.Add("--- $k")
        $l.Add($(if (Test-Path $p) { Norm (Leer $p) } else { '<AUSENTE>' }))
    }
    $l.Add('--- args'); $l.Add((Norm (Cap $CapDir "$Cli-args.txt")))
    $l.Add('--- cwd'); $l.Add((Norm (Cap $CapDir "$Cli-cwd.txt")))
    $l.Add('--- env'); $l.Add((Norm (Cap $CapDir "$Cli-env.txt")))
    $l.Add('--- stdin'); $l.Add((Forma-Stdin $CapDir $Cli))
    $l.Add('--- espera')
    $ep = Join-Path (Join-Path $Dt 'esperas') "$Nombre.json"
    if (Test-Path $ep) {
        $o = Get-Content $ep -Raw | ConvertFrom-Json
        $l.Add("name=$($o.name); tipo=$($o.tipo); estado=$($o.estado); estimadoMin=$($o.estimadoMin); base=$($o.base); recordatorio=$(if ($o.recordatorio) { 'si' } else { 'no' }); fin=$(if ($o.fin) { 'si' } else { 'no' })")
    } else { $l.Add('<AUSENTE>') }
    $l.Add('--- historial')
    $h = Join-Path (Join-Path $Dt 'esperas') 'historial.csv'
    $l.Add($(if (Test-Path $h) { Norm (Leer $h) } else { '<AUSENTE>' }))
    $l
}
function Caso([string]$Id, [string]$Nombre, [scriptblock]$Cuerpo) {
    $r = $null
    try { $r = & $Cuerpo }
    catch { $r = @{ Ok = $false; Detalle = "EXCEPCION: $($_.Exception.Message)"; Dump = @("caso=$Id", 'excepcion') } }
    $ok = [bool]($r -and $r.Ok)
    if (-not $ok) { $script:fallas++ }
    "$(if ($ok) { 'ok' } else { 'FALLA' }): $Id $Nombre$(if (-not $ok -and $r.Detalle) { " -> $($r.Detalle)" })"
    $script:resultados.Add([pscustomobject]@{ Id = $Id; Nombre = $Nombre; Ok = $ok; Dump = @($r.Dump | ForEach-Object { [string]$_ }) }) | Out-Null
}

$path0 = $env:PATH; $lad0 = $env:LOCALAPPDATA; $sec0 = $env:PBRAVOT_DEEPSEEK_SECRET
# Hermetica: estas variables del proceso que llama no deben filtrarse a la foto golden.
$envClaves = 'ANTHROPIC_BASE_URL', 'ANTHROPIC_AUTH_TOKEN', 'ANTHROPIC_MODEL', 'ANTHROPIC_DEFAULT_OPUS_MODEL',
    'ANTHROPIC_DEFAULT_SONNET_MODEL', 'ANTHROPIC_DEFAULT_HAIKU_MODEL', 'CLAUDE_CODE_SUBAGENT_MODEL', 'CLAUDE_CODE_EFFORT_LEVEL'
$env0 = @{}
foreach ($k in $envClaves) { $env0[$k] = [Environment]::GetEnvironmentVariable($k) }
foreach ($k in $envClaves) { Remove-Item "Env:$k" -ErrorAction SilentlyContinue }
try {
    New-Item -ItemType Directory -Force -Path $bin, $repo | Out-Null
    $env:LOCALAPPDATA = Join-Path $tmp 'localappdata'
    Remove-Item Env:PBRAVOT_DEEPSEEK_SECRET -ErrorAction SilentlyContinue

    Escribir (Join-Path $bin 'fake-claude.ps1') @'
$cap = $env:FAKE_CAPTURA
if ($cap) {
    New-Item -ItemType Directory -Force -Path $cap | Out-Null
    Set-Content (Join-Path $cap 'claude-args.txt') ($args -join "`n") -Encoding ascii
    Set-Content (Join-Path $cap 'claude-cwd.txt') ((Get-Location).Path) -Encoding ascii
    $vars = @('ANTHROPIC_BASE_URL','ANTHROPIC_AUTH_TOKEN','ANTHROPIC_MODEL','ANTHROPIC_DEFAULT_OPUS_MODEL','ANTHROPIC_DEFAULT_SONNET_MODEL','ANTHROPIC_DEFAULT_HAIKU_MODEL','CLAUDE_CODE_SUBAGENT_MODEL','CLAUDE_CODE_EFFORT_LEVEL')
    Set-Content (Join-Path $cap 'claude-env.txt') (@($vars | ForEach-Object { "$_=$([Environment]::GetEnvironmentVariable($_))" })) -Encoding ascii
    $in = [Console]::In.ReadToEnd()
    Set-Content (Join-Path $cap 'claude-stdin.txt') $in -Encoding ascii
}
if ($env:FAKE_DORMIR_MS) { Start-Sleep -Milliseconds ([int]$env:FAKE_DORMIR_MS) }
'{"session_id":"fake-session-1","is_error":false,"num_turns":2,"total_cost_usd":0.0123,"result":"RESULTADO FALSO"}'
if ($env:FAKE_EXIT) { exit [int]$env:FAKE_EXIT }
exit 0
'@
    Escribir (Join-Path $bin 'fake-codex.ps1') @'
$cap = $env:FAKE_CAPTURA
if ($cap) {
    New-Item -ItemType Directory -Force -Path $cap | Out-Null
    Set-Content (Join-Path $cap 'codex-args.txt') ((@($args) | ForEach-Object { if ($_ -eq '__STDIN__') { '-' } else { $_ } }) -join "`n") -Encoding ascii
    Set-Content (Join-Path $cap 'codex-cwd.txt') ((Get-Location).Path) -Encoding ascii
    $vars = @('ANTHROPIC_BASE_URL','ANTHROPIC_AUTH_TOKEN','ANTHROPIC_MODEL','ANTHROPIC_DEFAULT_OPUS_MODEL','ANTHROPIC_DEFAULT_SONNET_MODEL','ANTHROPIC_DEFAULT_HAIKU_MODEL','CLAUDE_CODE_SUBAGENT_MODEL','CLAUDE_CODE_EFFORT_LEVEL')
    Set-Content (Join-Path $cap 'codex-env.txt') (@($vars | ForEach-Object { "$_=$([Environment]::GetEnvironmentVariable($_))" })) -Encoding ascii
    $in = [Console]::In.ReadToEnd()
    Set-Content (Join-Path $cap 'codex-stdin.txt') $in -Encoding ascii
}
$out = $null
for ($i = 0; $i -lt $args.Count - 1; $i++) { if ($args[$i] -eq '-o') { $out = $args[$i + 1] } }
if ($out -and -not $env:FAKE_SIN_MD) { [IO.File]::WriteAllText($out, "RESULTADO CODEX`n") }
if ($env:FAKE_DORMIR_MS) { Start-Sleep -Milliseconds ([int]$env:FAKE_DORMIR_MS) }
'{"fake":"codex","n":1}'
if ($env:FAKE_EXIT) { exit [int]$env:FAKE_EXIT }
exit 0
'@
    $shim = "@echo off`r`npowershell -NoProfile -ExecutionPolicy Bypass -File `"%~dp0fake-CLI.ps1`" %*`r`nexit /b %ERRORLEVEL%`r`n"
    Escribir (Join-Path $bin 'claude.cmd') $shim.Replace('CLI', 'claude')
    # codex.ps1 pasa un argumento '-' suelto (stdin) y PowerShell -File lo rechaza. Ademas %1
    # parte en dos un argumento con '=' (ej. sandbox_workspace_write.network_access=true), asi
    # que no se rearma token por token: se usa %* tal cual y solo se traduce el '-' final.
    $shimCodex = @(
        '@echo off',
        'set "ARGS=%*"',
        'if "%ARGS:~-2%"==" -" set "ARGS=%ARGS:~0,-2% __STDIN__"',
        'powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0fake-codex.ps1" %ARGS%',
        'exit /b %ERRORLEVEL%'
    ) -join "`r`n"
    Escribir (Join-Path $bin 'codex.cmd') ($shimCodex + "`r`n")
    $env:PATH = "$bin;$env:PATH"
    foreach ($c in 'claude', 'codex') {
        $g = @(Get-Command $c -ErrorAction SilentlyContinue)[0]
        if (-not $g -or -not $g.Source -or -not $g.Source.StartsWith($bin, [StringComparison]::OrdinalIgnoreCase)) {
            throw "ABORTO: '$c' no resuelve a $bin (resuelve a '$($g.Source)'). No se lanza el CLI real."
        }
    }
    & git init -q $repo 2>&1 | Out-Null
    Push-Location $repo
    & git -c user.name=a -c user.email=a@b commit -q --allow-empty -m init 2>&1 | Out-Null
    Pop-Location
    . (Join-Path $pbr 'pbravot-perfil.ps1')
    . (Join-Path $pbr 'pbravot-comun.ps1')
    Set-PBravoTSecretText 'DEEPSEEK_API_KEY' 'k-fake'

    Caso 'U1' 'rutas: salidas viejas se pisan; prompt faltante falla' {
        $dt = Nuevo-Dt 'U1'; Prompt $dt 'p1'
        foreach ($f in 'p1.json', 'p1.md', 'p1.err.txt', 'p1.git.txt', 'p1.done') { Escribir (Join-Path (Join-Path $dt 'logs') $f) 'VIEJO' }
        Env-Fake 'U1' | Out-Null
        $r = Correr $deep @('-Repo', $repo, '-Name', 'p1', '-Fase', 'BCD', '-Programador', 'sonnet', '-DtDir', $dt)
        $lg = Join-Path $dt 'logs'
        $ok1 = ($r.Codigo -eq 0) -and ((Leer (Join-Path $lg 'p1.done')) -notmatch 'VIEJO') -and ((Leer (Join-Path $lg 'p1.json')) -match 'fake-session-1')
        $dt2 = Nuevo-Dt 'U1b'
        $r2 = Correr $deep @('-Repo', $repo, '-Name', 'fantasma', '-Fase', 'BCD', '-Programador', 'sonnet', '-DtDir', $dt2)
        $ok2 = ($r2.Codigo -ne 0) -and ($r2.Salida -match 'No existe el prompt:')
        $ok3 = $true
        if (Get-Command Initialize-PBravoTRutas -ErrorAction SilentlyContinue) {
            $dt3 = Nuevo-Dt 'U1c'; Prompt $dt3 'u1h'
            $o = Initialize-PBravoTRutas -Repo $repo -Name 'u1h' -DtDir $dt3
            $ok3 = ($o.Done -eq (Join-Path $dt3 'logs\u1h.done')) -and (Test-Path $o.LogDir)
            foreach ($x in $o.Out, $o.Md, $o.Err, $o.Git, $o.Done) { Escribir $x 'X' }
            $o2 = Initialize-PBravoTRutas -Repo $repo -Name 'u1h' -DtDir $dt3
            $ok3 = $ok3 -and -not (Test-Path $o2.Done) -and -not (Test-Path $o2.Git)
            try { Initialize-PBravoTRutas -Repo $repo -Name 'nope' -DtDir $dt3 | Out-Null; $ok3 = $false }
            catch { $ok3 = $ok3 -and ($_.Exception.Message -match 'No existe el prompt:') }
        }
        @{ Ok = ($ok1 -and $ok2 -and $ok3); Detalle = "salidas=$ok1 prompt=$ok2 helper=$ok3"; Dump = @('caso=U1') }
    }

    Caso 'U2' 'prompt: diseno, _base y prompt en orden' {
        $dt = Nuevo-Dt 'U2'; Prompt $dt 'p1'
        Escribir (Join-Path (Join-Path $dt 'prompts') '_base.md') 'BASE-FAKE'
        Env-Fake 'U2' | Out-Null
        $r = Correr $deep @('-Repo', $repo, '-Name', 'p1', '-Fase', 'BCD', '-Programador', 'sonnet', '-DtDir', $dt)
        $s = Leer (Join-Path $env:FAKE_CAPTURA 'claude-stdin.txt')
        $iD = $s.IndexOf('Antepuesto por deep.ps1'); $iB = $s.IndexOf('BASE-FAKE'); $iP = $s.IndexOf('PROMPT-FAKE')
        $ok1 = ($r.Codigo -eq 0) -and ($iD -ge 0) -and ($iB -gt $iD) -and ($iP -gt $iB)
        $ok2 = $true
        if (Get-Command Get-PBravoTPrompt -ErrorAction SilentlyContinue) {
            $pd = Join-Path $dt 'prompts'
            $t1 = Get-PBravoTPrompt -PromptFile (Join-Path $pd 'p1.md') -Name 'p1' -PromptDir $pd
            # Comparacion cruda (sin normalizar CRLF): el helper devuelve el texto tal cual.
            $diseno = [IO.File]::ReadAllText((Join-Path $pbr 'diseno-prompt.md'), [Text.Encoding]::UTF8)
            $ok2 = $t1.StartsWith($diseno) -and ($t1.IndexOf('BASE-FAKE') -lt $t1.IndexOf('PROMPT-FAKE'))
            # Con Name '_base' no se antepone _base.md: el texto aparece una sola vez (sin duplicar).
            $t2 = Get-PBravoTPrompt -PromptFile (Join-Path $pd '_base.md') -Name '_base' -PromptDir $pd
            $ok2 = $ok2 -and (([regex]::Matches($t2, 'BASE-FAKE')).Count -eq 1)
            $t3 = Get-PBravoTPrompt -PromptFile (Join-Path $pd 'p1.md') -Name 'p1' -PromptDir $pd -Prefijo 'PREF'
            $ok2 = $ok2 -and $t3.StartsWith('PREF')
        }
        @{ Ok = ($ok1 -and $ok2); Detalle = "flujo=$ok1 helper=$ok2"; Dump = @('caso=U2') }
    }

    Caso 'U3' 'esperas: dt limpio pasa; dt descuidado bloquea' {
        $dt = Nuevo-Dt 'U3'; Prompt $dt 'p1'
        Env-Fake 'U3' | Out-Null
        $r = Correr $deep @('-Repo', $repo, '-Name', 'p1', '-Fase', 'BCD', '-Programador', 'sonnet', '-DtDir', $dt)
        $ok1 = ($r.Codigo -eq 0) -and ($r.Salida -notmatch 'BLOQUEADO')
        $dt2 = Nuevo-Dt 'U3b'; Prompt $dt2 'p1'; Espera-Vieja $dt2 'pend' 30
        Env-Fake 'U3b' | Out-Null
        $r2 = Correr $deep @('-Repo', $repo, '-Name', 'p1', '-Fase', 'BCD', '-Programador', 'sonnet', '-DtDir', $dt2)
        $ok2 = ($r2.Codigo -eq 1) -and ($r2.Salida -match 'BLOQUEADO FALTA RECORDATORIO: pend') -and
            -not (Test-Path (Join-Path $env:FAKE_CAPTURA 'claude-args.txt'))
        $ok3 = $true
        if (Get-Command Get-PBravoTEsperasDescuidadas -ErrorAction SilentlyContinue) {
            $ok3 = ($null -eq (Get-PBravoTEsperasDescuidadas -DtDir $dt)) -and
                ((Get-PBravoTEsperasDescuidadas -DtDir $dt2) -match 'FALTA RECORDATORIO: pend')
        }
        @{ Ok = ($ok1 -and $ok2 -and $ok3); Detalle = "limpio=$ok1 bloqueo=$ok2 helper=$ok3"; Dump = @('caso=U3') }
    }

    Caso 'I1' 'deep A: args, entorno deep, 13 claves en orden' {
        $dt = Nuevo-Dt 'I1'; Prompt $dt 'p1'
        $cap = Env-Fake 'I1'
        $r = Correr $deep @('-Repo', $repo, '-Name', 'p1', '-Fase', 'A', '-Programador', 'deep', '-DtDir', $dt)
        $lg = Join-Path $dt 'logs'
        $done = Leer (Join-Path $lg 'p1.done'); $ca = Leer (Join-Path $cap 'claude-args.txt'); $ce = Leer (Join-Path $cap 'claude-env.txt')
        $ok = ($r.Codigo -eq 0) -and (((Claves $done) -join ',') -eq $clavesDeep) -and
            ($done -match '(?m)^exit=0$') -and ($done -match '(?m)^programador=deep$') -and
            ($done -match '(?m)^model=deepseek-flash$') -and ($done -match '(?m)^effort=low$') -and
            ($done -match '(?m)^fase=A$') -and ($done -match '(?m)^env_prueba=no_aplica$') -and
            ($done -match '(?m)^session_id=fake-session-1$') -and
            ($ca -match 'Read,Glob,Grep,Skill') -and ($ca -notmatch 'acceptEdits') -and
            ($ce -match '(?m)^ANTHROPIC_BASE_URL=https://api.deepseek.com/anthropic$') -and
            ($ce -match '(?m)^ANTHROPIC_AUTH_TOKEN=k-fake$') -and ($ce -match '(?m)^ANTHROPIC_MODEL=deepseek-flash$') -and
            ($r.Salida -match 'tipo=deep-A estimado=10min') -and ((Leer (Join-Path $lg 'p1.md')) -eq 'RESULTADO FALSO')
        $d = Volcar 'I1' $r.Codigo $r.Salida $dt $cap 'claude'
        $script:fotoI1 = ($d -join "`n")
        @{ Ok = $ok; Detalle = 'claves/args/env/consola'; Dump = $d }
    }

    Caso 'U4' 'hermetica: EFFORT_LEVEL del llamador no cambia la foto de I1' {
        $dt = Nuevo-Dt 'U4'; Prompt $dt 'p1'
        $cap = Env-Fake 'U4'
        $env:CLAUDE_CODE_EFFORT_LEVEL = 'xyz'
        try { $r = Correr $deep @('-Repo', $repo, '-Name', 'p1', '-Fase', 'A', '-Programador', 'deep', '-DtDir', $dt) }
        finally { Remove-Item Env:CLAUDE_CODE_EFFORT_LEVEL -ErrorAction SilentlyContinue }
        $m = ((Volcar 'I1' $r.Codigo $r.Salida $dt $cap 'claude') -join "`n")
        $igual = ($m -eq $script:fotoI1)
        @{ Ok = ($r.Codigo -eq 0) -and $igual; Detalle = "igual_a_I1=$igual"; Dump = @('caso=U4', "igual_a_I1=$igual") }
    }

    Caso 'I2' 'deep BCD sonnet: edita y no hereda entorno deep' {
        $dt = Nuevo-Dt 'I2'; Prompt $dt 'p1'
        $cap = Env-Fake 'I2'
        $r = Correr $deep @('-Repo', $repo, '-Name', 'p1', '-Fase', 'BCD', '-Programador', 'sonnet', '-DtDir', $dt)
        $done = Leer (Join-Path (Join-Path $dt 'logs') 'p1.done'); $ca = Leer (Join-Path $cap 'claude-args.txt'); $ce = Leer (Join-Path $cap 'claude-env.txt')
        $ok = ($r.Codigo -eq 0) -and (((Claves $done) -join ',') -eq $clavesDeep) -and
            ($done -match '(?m)^model=claude-sonnet-5-5$') -and ($done -match '(?m)^effort=low$') -and
            ($done -match '(?m)^env_prueba=no_configurado$') -and
            ($ca -match 'acceptEdits') -and ($ca -match '(?m)^--disallowedTools$') -and (EnvVacio $ce) -and
            ($r.Salida -match 'tipo=sonnet-BCD estimado=18min')
        @{ Ok = $ok; Detalle = 'sonnet/BCD'; Dump = Volcar 'I2' $r.Codigo $r.Salida $dt $cap 'claude' }
    }

    Caso 'I3' 'deep DEBUG sonnet: effort medium y estimacion fallback' {
        $dt = Nuevo-Dt 'I3'; Prompt $dt 'p1'
        $cap = Env-Fake 'I3'
        $r = Correr $deep @('-Repo', $repo, '-Name', 'p1', '-Fase', 'DEBUG', '-Programador', 'sonnet', '-DtDir', $dt)
        $done = Leer (Join-Path (Join-Path $dt 'logs') 'p1.done')
        $ok = ($r.Codigo -eq 0) -and (((Claves $done) -join ',') -eq $clavesDeep) -and
            ($done -match '(?m)^effort=medium$') -and ($r.Salida -match 'tipo=sonnet-DEBUG estimado=10min')
        @{ Ok = $ok; Detalle = 'sonnet/DEBUG'; Dump = Volcar 'I3' $r.Codigo $r.Salida $dt $cap 'claude' }
    }

    Caso 'I4' 'deep BCD -Resume: pasa --resume al final' {
        $dt = Nuevo-Dt 'I4'; Prompt $dt 'p1'
        $cap = Env-Fake 'I4'
        $r = Correr $deep @('-Repo', $repo, '-Name', 'p1', '-Fase', 'BCD', '-Programador', 'sonnet', '-DtDir', $dt, '-Resume', 'abc-123')
        $ca = Leer (Join-Path $cap 'claude-args.txt')
        $fin = @($ca -split "`n" | Where-Object { $_ -ne '' })
        $ok = ($r.Codigo -eq 0) -and ($fin.Count -ge 2) -and ($fin[-2] -eq '--resume') -and ($fin[-1] -eq 'abc-123')
        @{ Ok = $ok; Detalle = 'resume'; Dump = Volcar 'I4' $r.Codigo $r.Salida $dt $cap 'claude' }
    }

    Caso 'I5' 'deep: exit del CLI 1 queda en .done y en historial' {
        $dt = Nuevo-Dt 'I5'; Prompt $dt 'p1'
        $cap = Env-Fake 'I5' @{ FAKE_EXIT = '1' }
        $r = Correr $deep @('-Repo', $repo, '-Name', 'p1', '-Fase', 'BCD', '-Programador', 'sonnet', '-DtDir', $dt)
        $done = Leer (Join-Path (Join-Path $dt 'logs') 'p1.done')
        $h = Leer (Join-Path (Join-Path $dt 'esperas') 'historial.csv')
        $ok = ($r.Codigo -eq 0) -and ($done -match '(?m)^exit=1$') -and (((Claves $done) -join ',') -eq $clavesDeep) -and
            ($h -match ',falla,p1')
        @{ Ok = $ok; Detalle = 'exit cli'; Dump = Volcar 'I5' $r.Codigo $r.Salida $dt $cap 'claude' }
    }

    Caso 'I6' 'deep: error de env_prueba antes de lanzar el CLI' {
        $r6 = Join-Path $tmp 'repo6'
        New-Item -ItemType Directory -Force -Path (Join-Path $r6 '.pbravot') | Out-Null
        Escribir (Join-Path $r6 '.pbravot\qa-entorno.json') '{"envDesde":{"DATABASE_URL":"ORIGEN_DB"}}'
        $dt = Nuevo-Dt 'I6'; Prompt $dt 'p1'
        $cap = Env-Fake 'I6'
        $r = Correr $deep @('-Repo', $r6, '-Name', 'p1', '-Fase', 'BCD', '-Programador', 'sonnet', '-DtDir', $dt)
        $lg = Join-Path $dt 'logs'
        $esperado = "exit=1`nprogramador=sonnet`nfase=BCD`nerror=env_prueba env_prueba: falta la variable ORIGEN_DB (fuente de DATABASE_URL) en los archivos .env"
        $ok = ($r.Codigo -eq 1) -and ((Leer (Join-Path $lg 'p1.done')) -eq $esperado) -and
            -not (Test-Path (Join-Path $lg 'p1.json')) -and -not (Test-Path (Join-Path $cap 'claude-args.txt'))
        @{ Ok = $ok; Detalle = 'env error'; Dump = Volcar 'I6' $r.Codigo $r.Salida $dt $cap 'claude' }
    }

    Caso 'I7' 'deep: la puerta de esperas bloquea y no lanza el CLI' {
        $dt = Nuevo-Dt 'I7'; Prompt $dt 'p1'; Espera-Vieja $dt 'pend' 30
        $cap = Env-Fake 'I7'
        $r = Correr $deep @('-Repo', $repo, '-Name', 'p1', '-Fase', 'BCD', '-Programador', 'sonnet', '-DtDir', $dt)
        $done = Leer (Join-Path (Join-Path $dt 'logs') 'p1.done')
        $ok = ($r.Codigo -eq 1) -and ($r.Salida -match 'BLOQUEADO FALTA RECORDATORIO: pend') -and
            ($r.Salida -match 'ESPERAS_DESCUIDADAS:') -and ($done -match '(?m)^error=esperas_descuidadas$') -and
            -not (Test-Path (Join-Path $cap 'claude-args.txt'))
        @{ Ok = $ok; Detalle = 'puerta'; Dump = Volcar 'I7' $r.Codigo $r.Salida $dt $cap 'claude' }
    }

    Caso 'I8' 'deep: prompt faltante falla sin escribir .done' {
        $dt = Nuevo-Dt 'I8'
        $cap = Env-Fake 'I8'
        $r = Correr $deep @('-Repo', $repo, '-Name', 'fantasma', '-Fase', 'BCD', '-Programador', 'sonnet', '-DtDir', $dt)
        $msg = [regex]::Match($r.Salida, 'No existe el prompt:[\s\S]*?fantasma\.md').Value -replace '\s+', ' '
        $ok = ($r.Codigo -ne 0) -and ($msg -ne '') -and -not (Test-Path (Join-Path (Join-Path $dt 'logs') 'fantasma.done'))
        @{ Ok = $ok; Detalle = "msg=[$msg]"; Dump = Volcar 'I8' $r.Codigo $msg $dt $cap 'claude' 'fantasma' }
    }

    Caso 'I9' 'codex A: sandbox read-only, 11 claves y prefijo AGENTS' {
        $dt = Nuevo-Dt 'I9'; Prompt $dt 'p1'
        $cap = Env-Fake 'I9'
        $r = Correr $codex @('-Repo', $repo, '-Name', 'p1', '-Fase', 'A', '-DtDir', $dt)
        $lg = Join-Path $dt 'logs'
        $done = Leer (Join-Path $lg 'p1.done'); $ca = Leer (Join-Path $cap 'codex-args.txt'); $s = Leer (Join-Path $cap 'codex-stdin.txt')
        $ok = ($r.Codigo -eq 0) -and (((Claves $done) -join ',') -eq $clavesCodex) -and
            ($done -match '(?m)^programador=codex$') -and ($done -match '(?m)^model=codex-default$') -and
            ($done -match '(?m)^env_prueba=no_aplica$') -and ($done -match '(?m)^commit_indebido=no$') -and
            ($ca -match '(?m)^read-only$') -and ($ca -notmatch 'workspace-write') -and
            ($s.StartsWith('Lee primero AGENTS.md/CLAUDE.md')) -and ($s.IndexOf('Antepuesto por deep.ps1') -lt $s.IndexOf('PROMPT-FAKE')) -and
            ((Leer (Join-Path $lg 'p1.md')).Trim() -eq 'RESULTADO CODEX') -and
            ($r.Salida -match 'tipo=codex-A estimado=10min')
        @{ Ok = $ok; Detalle = 'codex A'; Dump = Volcar 'I9' $r.Codigo $r.Salida $dt $cap 'codex' }
    }

    Caso 'I10' 'codex BCD: workspace-write con red y add-dir' {
        $dt = Nuevo-Dt 'I10'; Prompt $dt 'p1'
        $cap = Env-Fake 'I10'
        $r = Correr $codex @('-Repo', $repo, '-Name', 'p1', '-Fase', 'BCD', '-DtDir', $dt)
        $done = Leer (Join-Path (Join-Path $dt 'logs') 'p1.done'); $ca = Leer (Join-Path $cap 'codex-args.txt')
        $ok = ($r.Codigo -eq 0) -and (((Claves $done) -join ',') -eq $clavesCodex) -and
            ($done -match '(?m)^env_prueba=no_configurado$') -and
            ($ca -match '(?m)^workspace-write$') -and ($ca -match 'sandbox_workspace_write\.network_access=true') -and
            ($ca -match '(?m)^--add-dir$') -and ($r.Salida -match 'tipo=codex-BCD estimado=15min')
        @{ Ok = $ok; Detalle = 'codex BCD'; Dump = Volcar 'I10' $r.Codigo $r.Salida $dt $cap 'codex' }
    }

    Caso 'I11' 'codex sin .md: el .md cae a la salida cruda' {
        $dt = Nuevo-Dt 'I11'; Prompt $dt 'p1'
        $cap = Env-Fake 'I11' @{ FAKE_SIN_MD = '1' }
        $r = Correr $codex @('-Repo', $repo, '-Name', 'p1', '-Fase', 'BCD', '-DtDir', $dt)
        $lg = Join-Path $dt 'logs'
        $md = Leer (Join-Path $lg 'p1.md'); $js = Leer (Join-Path $lg 'p1.json')
        $ok = ($r.Codigo -eq 0) -and ($md -match '"fake":"codex"') -and ((Norm $md) -eq (Norm $js))
        @{ Ok = $ok; Detalle = 'fallback md'; Dump = Volcar 'I11' $r.Codigo $r.Salida $dt $cap 'codex' }
    }

    Caso 'I12' 'deep -Detach: relanza oculto y escribe las 13 claves' {
        $dt = Nuevo-Dt 'I12'; Prompt $dt 'd1'
        $cap = Env-Fake 'I12' @{ FAKE_DORMIR_MS = '2500' }
        $doneP = Join-Path $dt 'logs\d1.done'
        $r = Correr $deep @('-Repo', $repo, '-Name', 'd1', '-Fase', 'BCD', '-Programador', 'sonnet', '-DtDir', $dt, '-Detach')
        $okMsg = ($r.Codigo -eq 0) -and ($r.Salida.Trim() -eq "lanzado: d1 (Fase BCD). Senal de fin: $doneP")
        $visto = $false
        for ($i = 0; $i -lt 40; $i++) {
            $v = @(Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue |
                Where-Object { $_.CommandLine -and $_.CommandLine.Contains($tmp) -and $_.CommandLine.Contains('deep.ps1') })
            if ($v.Count) { $visto = $true; break }
            Start-Sleep -Milliseconds 100
        }
        for ($i = 0; $i -lt 150; $i++) { if (Test-Path $doneP) { break }; Start-Sleep -Milliseconds 200 }
        for ($i = 0; $i -lt 60; $i++) {
            $v = @(Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue |
                Where-Object { $_.CommandLine -and $_.CommandLine.Contains($tmp) -and $_.CommandLine.Contains('deep.ps1') })
            if (-not $v.Count) { break }
            Start-Sleep -Milliseconds 100
        }
        $done = Leer $doneP
        $ok = $okMsg -and $visto -and (((Claves $done) -join ',') -eq $clavesDeep) -and ($done -match '(?m)^exit=0$')
        @{ Ok = $ok; Detalle = "msg=$okMsg vivo=$visto"; Dump = Volcar 'I12' $r.Codigo $r.Salida $dt $cap 'claude' 'd1' }
    }

    Caso 'I13' 'codex -Detach: relanza oculto y escribe las 11 claves' {
        $dt = Nuevo-Dt 'I13'; Prompt $dt 'd1'
        $cap = Env-Fake 'I13' @{ FAKE_DORMIR_MS = '2500' }
        $doneP = Join-Path $dt 'logs\d1.done'
        $r = Correr $codex @('-Repo', $repo, '-Name', 'd1', '-Fase', 'BCD', '-DtDir', $dt, '-Detach')
        $okMsg = ($r.Codigo -eq 0) -and ($r.Salida.Trim() -eq "lanzado (codex): d1 (Fase BCD). Senal de fin: $doneP")
        $visto = $false
        for ($i = 0; $i -lt 40; $i++) {
            $v = @(Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue |
                Where-Object { $_.CommandLine -and $_.CommandLine.Contains($tmp) -and $_.CommandLine.Contains('codex.ps1') })
            if ($v.Count) { $visto = $true; break }
            Start-Sleep -Milliseconds 100
        }
        for ($i = 0; $i -lt 150; $i++) { if (Test-Path $doneP) { break }; Start-Sleep -Milliseconds 200 }
        for ($i = 0; $i -lt 60; $i++) {
            $v = @(Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue |
                Where-Object { $_.CommandLine -and $_.CommandLine.Contains($tmp) -and $_.CommandLine.Contains('codex.ps1') })
            if (-not $v.Count) { break }
            Start-Sleep -Milliseconds 100
        }
        $done = Leer $doneP
        $ok = $okMsg -and $visto -and (((Claves $done) -join ',') -eq $clavesCodex) -and ($done -match '(?m)^programador=codex$')
        @{ Ok = $ok; Detalle = "msg=$okMsg vivo=$visto"; Dump = Volcar 'I13' $r.Codigo $r.Salida $dt $cap 'codex' 'd1' }
    }
} finally {
    Remove-Item Env:FAKE_EXIT, Env:FAKE_DORMIR_MS, Env:FAKE_SIN_MD, Env:FAKE_CAPTURA -ErrorAction SilentlyContinue
    $env:PATH = $path0
    $env:LOCALAPPDATA = $lad0
    if ($null -ne $sec0) { $env:PBRAVOT_DEEPSEEK_SECRET = $sec0 }
    foreach ($k in $envClaves) {
        if ($null -ne $env0[$k]) { Set-Item "Env:$k" $env0[$k] } else { Remove-Item "Env:$k" -ErrorAction SilentlyContinue }
    }
    # Solo procesos de esta prueba: su CommandLine contiene la carpeta temporal.
    Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue |
        Where-Object { $_.CommandLine -and $_.CommandLine.Contains($tmp) -and $_.ProcessId -ne $PID } |
        ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
    Start-Sleep -Milliseconds 300
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}

if ($Salida) {
    if ($script:fallas) { "GOLDEN NO ESCRITO: hay fallas" }
    else {
        New-Item -ItemType Directory -Force -Path $Salida | Out-Null
        Get-ChildItem $Salida -Filter '*.snap' -ErrorAction SilentlyContinue | Remove-Item -Force
        foreach ($r in $script:resultados) { Escribir (Join-Path $Salida "$($r.Id).snap") ((($r.Dump -join "`n")) + "`n") }
        Escribir (Join-Path $Salida 'casos.txt') ((($script:resultados | ForEach-Object { "$($_.Id) $($_.Nombre)" }) -join "`n") + "`n")
        "GOLDEN: $($script:resultados.Count) casos escritos en $Salida"
    }
}
if ($Contra) {
    $errs = @()
    $esperados = @(Get-ChildItem $Contra -Filter '*.snap' -ErrorAction SilentlyContinue | ForEach-Object { $_.BaseName })
    $mios = @($script:resultados | ForEach-Object { $_.Id })
    foreach ($id in $mios) { if ($id -notin $esperados) { $errs += "FALTA en golden: $id" } }
    foreach ($id in $esperados) { if ($id -notin $mios) { $errs += "SOBRA en golden: $id" } }
    foreach ($r in $script:resultados) {
        $p = Join-Path $Contra "$($r.Id).snap"
        if (-not (Test-Path $p)) { continue }
        $a = ((Leer $p) -replace "`r`n", "`n")
        $b = (($r.Dump -join "`n") + "`n")
        if ($a -ne $b) {
            $la = @($a -split "`n"); $lb = @($b -split "`n")
            $errs += "DIFERENCIA $($r.Id):"
            for ($i = 0; $i -lt [Math]::Max($la.Count, $lb.Count); $i++) {
                $x = if ($i -lt $la.Count) { $la[$i] } else { '<SIN LINEA>' }
                $y = if ($i -lt $lb.Count) { $lb[$i] } else { '<SIN LINEA>' }
                if ($x -ne $y) { $errs += "  linea $($i + 1): golden=[$x] actual=[$y]" }
            }
        }
    }
    if ($errs.Count) { 'CONTRA: FALLA'; $errs | Select-Object -First 40 | ForEach-Object { $_ }; $script:fallas++ }
    else { "CONTRA: OK $($script:resultados.Count)/$($script:resultados.Count) contra $Contra" }
}

$vivos = @(Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue |
    Where-Object { $_.CommandLine -and $_.CommandLine.Contains($tmp) -and $_.ProcessId -ne $PID })
if ($vivos.Count) {
    "FALLA: quedan $($vivos.Count) procesos de la prueba vivos (PID $($vivos.ProcessId -join ','))"
    $script:fallas++
}
if ($script:fallas) { "RESULTADO: FALLA $($script:fallas)"; exit 1 }
"RESULTADO: OK $($script:resultados.Count)/$($script:resultados.Count)"
exit 0
