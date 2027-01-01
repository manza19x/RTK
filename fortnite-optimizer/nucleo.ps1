# Funciones de COMPETITIVE EXTREME. Compatible con Windows PowerShell 5.1.
$ErrorActionPreference = 'Stop'
$script:Inv = [Globalization.CultureInfo]::InvariantCulture
$script:ExeJuego = 'FortniteClient-Win64-Shipping'
$script:PmVersion = '2.4.1'
$script:PmSha256 = 'D74183E7AE630F72CD3690BE0373ECBFDC6CBB86578148AAB8FA2A7166068F34'
$script:PlanAlto = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'

function Initialize-Rutas([string]$Raiz) {
    $script:Raiz = $Raiz
    $script:Datos = Join-Path $Raiz 'datos'
    $script:Capturas = Join-Path $script:Datos 'capturas'
    New-Item -ItemType Directory -Force -Path $script:Capturas | Out-Null
    $script:Cfg = Read-Json (Join-Path $Raiz 'config.json')
}

# ---------- JSON ----------
function ConvertTo-Tabla($o) {
    if ($o -is [Management.Automation.PSCustomObject]) {
        $h = @{}
        foreach ($p in $o.PSObject.Properties) { $h[$p.Name] = ConvertTo-Tabla $p.Value }
        return $h
    }
    if ($o -is [array]) { return , @($o | ForEach-Object { ConvertTo-Tabla $_ }) }
    return $o
}
function Read-Json([string]$Ruta) {
    if (-not (Test-Path -LiteralPath $Ruta)) { return @{} }
    return ConvertTo-Tabla (Get-Content -LiteralPath $Ruta -Raw -Encoding UTF8 | ConvertFrom-Json)
}
function Write-Json([string]$Ruta, $Objeto) {
    # Escritura atomica: un corte a medias no puede perder los valores originales.
    $tmp = "$Ruta.tmp"
    ConvertTo-Json -InputObject $Objeto -Depth 8 | Set-Content -LiteralPath $tmp -Encoding UTF8
    Move-Item -LiteralPath $tmp -Destination $Ruta -Force
}
function Get-Estado {
    $e = Read-Json (Join-Path $script:Datos 'estado.json')
    if (-not $e.ContainsKey('originales')) { $e.originales = @{} }
    return $e
}
function Save-Estado($e) { Write-Json (Join-Path $script:Datos 'estado.json') $e }
function Get-Decisiones { Read-Json (Join-Path $script:Datos 'decisiones.json') }
function Save-Decision([string]$Exp, [string]$Escenario, $Valor) {
    $d = Get-Decisiones
    $d["$Exp/$Escenario"] = $Valor
    Write-Json (Join-Path $script:Datos 'decisiones.json') $d
}

# ---------- Sistema ----------
function Test-Admin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    (New-Object Security.Principal.WindowsPrincipal $id).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}
function Assert-Admin { if (-not (Test-Admin)) { throw 'Hace falta abrirlo como administrador: usa INICIAR.bat.' } }
function Get-Arranque { (Get-CimInstance Win32_OperatingSystem).LastBootUpTime.ToUniversalTime().Ticks }
function Test-Juego { [bool](Get-Process -Name $script:ExeJuego -ErrorAction SilentlyContinue) }
function Test-ReinicioPendiente {
    $e = Get-Estado
    # Windows puede corregir la hora de arranque unos milisegundos; un reinicio real la mueve mucho mas.
    return ($e.ContainsKey('reinicioDesde') -and [Math]::Abs([long]$e.reinicioDesde - (Get-Arranque)) -lt 50000000)
}

# ---------- Registro ----------
function Get-Reg($r) {
    $k = Get-ItemProperty -LiteralPath $r.Path -ErrorAction SilentlyContinue
    if ($null -eq $k) { return $null }
    $p = $k.PSObject.Properties[$r.Name]
    if ($null -eq $p) { return $null }
    return $p.Value
}
function Set-Reg($r, $Valor) {
    if (-not (Test-Path -LiteralPath $r.Path)) { New-Item -Path $r.Path -Force | Out-Null }
    # El nombre puede ser una ruta de archivo, asi que se usa la API en vez de Set-ItemProperty (que admite comodines).
    $hive = if ($r.Path -like 'HKLM:*') { [Microsoft.Win32.Registry]::LocalMachine } else { [Microsoft.Win32.Registry]::CurrentUser }
    $sub = $hive.OpenSubKey(($r.Path -replace '^HK(LM|CU):\\', ''), $true)
    try {
        if ($null -eq $Valor) { $sub.DeleteValue($r.Name, $false) }
        else { $sub.SetValue($r.Name, $Valor, [Microsoft.Win32.RegistryValueKind]$r.Type) }
    } finally { $sub.Close() }
}
function Get-PlanActivo {
    $t = (& powercfg /getactivescheme) -join ' '
    if ($t -match '[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}') { return $Matches[0].ToLower() }
    throw 'No se pudo leer el plan de energia.'
}
function Set-Plan([string]$Guid) {
    & powercfg /setactive $Guid
    if ($LASTEXITCODE -ne 0) { throw "powercfg no pudo activar el plan $Guid." }
}
function Get-PlanObjetivo([switch]$Crear) {
    $e = Get-Estado
    $lista = (& powercfg /list) -join ' '
    if ($e.ContainsKey('planAlto') -and $lista -match $e.planAlto) { return $e.planAlto }
    $g = $script:PlanAlto
    if ($lista -match $g) { return $g }
    if (-not $Crear) { return $null }
    $t = (& powercfg /duplicatescheme $g) -join ' '
    if ($t -notmatch '[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}') { throw 'Windows no ofrece el plan de alto rendimiento.' }
    $g = $Matches[0].ToLower()
    $e.planAlto = $g; Save-Estado $e
    return $g
}
function Get-RutaJuego {
    $dir = Join-Path $env:ProgramData 'Epic\EpicGamesLauncher\Data\Manifests'
    foreach ($f in @(Get-ChildItem -Path $dir -Filter *.item -ErrorAction SilentlyContinue)) {
        $m = Get-Content -LiteralPath $f.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($m.AppName -eq 'Fortnite') {
            $exe = Join-Path $m.InstallLocation "FortniteGame\Binaries\Win64\$($script:ExeJuego).exe"
            if (Test-Path -LiteralPath $exe) { return ([IO.Path]::GetFullPath($exe)) }
        }
    }
    return $null
}

# ---------- Ajustes (todos reversibles) ----------
function Get-Ajustes {
    $a = @(
        @{ Id = 'energia'; Nombre = 'Plan de energia de alto rendimiento'; Requiere = ''; Plan = $true; Normal = $false }
        @{ Id = 'modo-juego'; Nombre = 'Modo Juego de Windows'; Requiere = ''; Normal = $true
            Reg = @(@{ Path = 'HKCU:\Software\Microsoft\GameBar'; Name = 'AutoGameModeEnabled'; Value = 1; Type = 'DWord' }) }
        @{ Id = 'sin-grabacion'; Nombre = 'Desactivar la grabacion en segundo plano (Game DVR)'; Requiere = 'juego'; Normal = $false
            Reg = @(
                @{ Path = 'HKCU:\System\GameConfigStore'; Name = 'GameDVR_Enabled'; Value = 0; Type = 'DWord' }
                @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR'; Name = 'AppCaptureEnabled'; Value = 0; Type = 'DWord' }) }
        @{ Id = 'hags'; Nombre = 'Programacion de GPU acelerada por hardware (HAGS)'; Requiere = 'reinicio'; Normal = $true
            Reg = @(@{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers'; Name = 'HwSchMode'; Value = 2; Type = 'DWord' }) }
    )
    $exe = Get-RutaJuego
    if ($exe) {
        $r = @{ Path = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'; Name = $exe; Type = 'String' }
        $act = [string](Get-Reg $r)
        if ($act -match 'GpuPreference=2(;|$)') { $r.Value = $act }
        else {
            $resto = ($act -replace 'GpuPreference=\d+;?', '').TrimEnd(';')
            $r.Value = $(if ($resto) { "$resto;" } else { '' }) + 'GpuPreference=2;'
        }
        $a += @{ Id = 'gpu-dedicada'; Nombre = 'Forzar la RTX 5050 (no la grafica integrada)'; Requiere = 'juego'; Normal = $true; Reg = @($r) }
    }
    return $a
}
function Get-Ajuste([string]$Id) {
    $a = @(Get-Ajustes | Where-Object { $_.Id -eq $Id })
    if (-not $a.Count) { throw "Ajuste no disponible en este equipo: $Id" }
    return $a[0]
}
function Test-Aplicado($a) {
    if ($a.Plan) { return ((Get-PlanActivo) -eq (Get-PlanObjetivo)) }
    foreach ($r in $a.Reg) { if ((Get-Reg $r) -ne $r.Value -or $null -eq (Get-Reg $r)) { return $false } }
    return $true
}
function Set-PendienteReinicio($a) {
    if ($a.Requiere -eq 'reinicio') { $e = Get-Estado; $e.reinicioDesde = Get-Arranque; Save-Estado $e }
}
function Enable-Ajuste($a) {
    if (Test-Aplicado $a) { return }
    $e = Get-Estado
    if (-not $e.originales.ContainsKey($a.Id)) {
        # Se guarda el original ANTES de tocar nada, y solo la primera vez.
        if ($a.Plan) { $e.originales[$a.Id] = @{ plan = (Get-PlanActivo) } }
        else { $e.originales[$a.Id] = @{ reg = @($a.Reg | ForEach-Object { @{ Path = $_.Path; Name = $_.Name; Type = $_.Type; Value = (Get-Reg $_) } }) } }
        Save-Estado $e
    }
    if ($a.Plan) { Set-Plan (Get-PlanObjetivo -Crear) } else { foreach ($r in $a.Reg) { Set-Reg $r $r.Value } }
    Set-PendienteReinicio $a
}
function Disable-Ajuste($a) {
    $e = Get-Estado
    if (-not $e.originales.ContainsKey($a.Id)) { return }
    $o = $e.originales[$a.Id]; $tocado = $false
    if ($a.Plan) { if (Test-Aplicado $a) { Set-Plan $o.plan; $tocado = $true } }
    else {
        # Solo se restaura lo que sigue con nuestro valor: si el usuario lo cambio despues, manda el usuario.
        foreach ($r in @($o.reg)) {
            $n = @($a.Reg | Where-Object { $_.Path -eq $r.Path -and $_.Name -eq $r.Name })[0]
            if ((Get-Reg $r) -eq $n.Value -and $r.Value -ne $n.Value) { Set-Reg $r $r.Value; $tocado = $true }
        }
    }
    if ($tocado) { Set-PendienteReinicio $a }
}

# ---------- Limite de FPS ----------
function Get-RutaIni { Join-Path $env:LOCALAPPDATA 'FortniteGame\Saved\Config\WindowsClient\GameUserSettings.ini' }
function Get-LimiteFps {
    $f = Get-RutaIni
    if ((Test-Path -LiteralPath $f) -and (Get-Content -LiteralPath $f -Raw) -match '(?m)^FrameRateLimit=([\d.]+)') {
        return [int][double]::Parse($Matches[1], $script:Inv)
    }
    return $null
}
function Save-LimiteOriginal {
    $f = Get-RutaIni; $lim = Get-LimiteFps; $e = Get-Estado
    if ($null -eq $lim -or $e.ContainsKey('limiteOriginal')) { return }
    Copy-Item -LiteralPath $f -Destination (Join-Path $script:Datos 'GameUserSettings.original.ini')
    $e.limiteOriginal = $lim; Save-Estado $e
}
function Set-LimiteFps([int]$Fps) {
    # Solo cambia la clave que escribe el propio menu del juego. Nada de trucos en el INI.
    if (Test-Juego) { throw 'Cierra Fortnite antes de cambiar el limite desde aqui.' }
    $f = Get-RutaIni
    if (-not (Test-Path -LiteralPath $f)) { throw 'No encuentro la configuracion de Fortnite. Abre el juego una vez.' }
    $b = [IO.File]::ReadAllBytes($f)
    # UTF-16 si lleva su marca; si no, Latin-1, que conserva cada byte tal cual.
    $cod = if ($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE) { [Text.Encoding]::Unicode } else { [Text.Encoding]::GetEncoding(28591) }
    $t = $cod.GetString($b)
    if ($t -notmatch '(?m)^FrameRateLimit=') { throw 'El juego no tiene guardado FrameRateLimit. Cambialo una vez desde el menu de video.' }
    Save-LimiteOriginal
    $t = $t -replace '(?m)^FrameRateLimit=[^\r\n]*', ('FrameRateLimit=' + $Fps.ToString($script:Inv) + '.000000')
    [IO.File]::WriteAllBytes($f, $cod.GetBytes($t))
}
function Format-Limite([int]$f) { if ($f -eq 0) { 'Ilimitado' } else { "$f FPS" } }

# ---------- Estadistica ----------
function Get-Mediana($v) {
    $s = @($v | Sort-Object); $n = $s.Count
    if ($n -eq 0) { return $null }
    if ($n % 2) { return [double]$s[($n - 1) / 2] }
    return ([double]$s[$n / 2 - 1] + [double]$s[$n / 2]) / 2
}
function ConvertTo-Num([string]$t) {
    $x = 0.0
    if ([double]::TryParse($t, [Globalization.NumberStyles]::Float, $script:Inv, [ref]$x)) { return $x }
    return $null
}
function Measure-Captura([string]$Csv, [int]$Limite = 0) {
    $filas = @(Import-Csv -LiteralPath $Csv)
    if ($filas.Count -eq 0) { throw 'Captura vacia: el juego no presento fotogramas. Vuelve a la partida antes del pitido.' }
    # Si hay varias superficies se usa la principal.
    $filas = @(($filas | Group-Object SwapChainAddress | Sort-Object Count -Descending)[0].Group)
    $ft = New-Object Collections.Generic.List[double]
    $gpu = 0.0; $gpuN = 0; $gpuFt = 0.0
    $lat = @{ MsPCLatency = New-Object Collections.Generic.List[double]; MsClickToPhotonLatency = New-Object Collections.Generic.List[double] }
    foreach ($f in $filas) {
        $x = ConvertTo-Num $f.MsBetweenPresents
        if ($null -eq $x -or $x -le 0) { continue }
        $ft.Add($x)
        $g = ConvertTo-Num $f.MsGPUBusy
        if ($null -ne $g) { $gpu += $g; $gpuFt += $x; $gpuN++ }
        foreach ($k in @($lat.Keys)) { $l = ConvertTo-Num $f.$k; if ($null -ne $l -and $l -gt 0) { $lat[$k].Add($l) } }
    }
    if ($ft.Count -lt 500) { throw "Captura demasiado corta ($($ft.Count) fotogramas)." }
    $ord = $ft.ToArray(); [Array]::Sort($ord); [Array]::Reverse($ord)
    $total = 0.0; foreach ($x in $ord) { $total += $x }
    $low = {
        param($frac)
        $n = [Math]::Max(1, [int][Math]::Ceiling($ord.Length * $frac)); $s = 0.0
        for ($i = 0; $i -lt $n; $i++) { $s += $ord[$i] }
        1000 * $n / $s
    }
    $med = $ord[[int]($ord.Length / 2)]
    $tirones = @($ord | Where-Object { $_ -gt 2.5 * $med }).Count
    $fps = 1000 * $ord.Length / $total
    $uso = if ($gpuN) { $gpu / $gpuFt } else { $null }
    $fuente = if ($lat.MsPCLatency.Count -ge 100) { 'MsPCLatency' } elseif ($lat.MsClickToPhotonLatency.Count -ge 20) { 'MsClickToPhotonLatency' } else { $null }
    $cuello = 'sin datos de GPU'
    if ($Limite -gt 0 -and $fps -ge 0.97 * $Limite) { $cuello = 'limite de FPS' }
    elseif ($null -ne $uso) { $cuello = if ($uso -ge 0.95) { 'GPU' } elseif ($uso -lt 0.85) { 'CPU / memoria' } else { 'equilibrado' } }
    return @{
        fps = [Math]::Round($fps, 1); low1 = [Math]::Round((& $low 0.01), 1); low01 = [Math]::Round((& $low 0.001), 1)
        tironesMin = [Math]::Round($tirones / ($total / 60000), 1)
        latencia = $(if ($fuente) { [Math]::Round((Get-Mediana $lat[$fuente]), 2) } else { $null }); fuenteLatencia = $fuente
        usoGpu = $(if ($null -ne $uso) { [Math]::Round(100 * $uso, 1) } else { $null }); cuello = $cuello
        segundos = [Math]::Round($total / 1000, 1); fotogramas = $ord.Length
    }
}
function Compare-Pasadas($A, $B) {
    # Una diferencia cuenta solo si supera el umbral Y todas las pasadas de un lado ganan a todas las del otro.
    $A = @($A); $B = @($B); $mejora = @(); $empeora = @(); $det = @{}
    $umbral = [double]$script:Cfg.umbralPorcentaje
    foreach ($m in 'fps', 'low1', 'latencia') {
        $va = @($A | ForEach-Object { $_[$m] } | Where-Object { $null -ne $_ }); $vb = @($B | ForEach-Object { $_[$m] } | Where-Object { $null -ne $_ })
        if ($va.Count -lt $A.Count -or $vb.Count -lt $B.Count -or $va.Count -lt 3 -or $vb.Count -lt 3) { continue }
        if ($m -eq 'latencia' -and @(@($A) + @($B) | ForEach-Object { $_.fuenteLatencia } | Select-Object -Unique).Count -ne 1) { continue }
        $ma = Get-Mediana $va; $mb = Get-Mediana $vb
        $pct = 100 * ($mb - $ma) / $ma
        $det[$m] = @{ antes = [Math]::Round($ma, 2); despues = [Math]::Round($mb, 2); cambio = [Math]::Round($pct, 1) }
        $sa = $va | Measure-Object -Minimum -Maximum; $sb = $vb | Measure-Object -Minimum -Maximum
        $sube = ($pct -ge $umbral -and $sb.Minimum -gt $sa.Maximum); $baja = ($pct -le - $umbral -and $sb.Maximum -lt $sa.Minimum)
        if ($m -eq 'latencia') { $sube, $baja = $baja, $sube }
        if ($sube) { $mejora += $m }
        if ($baja) { $empeora += $m }
    }
    $v = if (-not $det.Count) { 'sin-datos' } elseif ($empeora.Count) { 'empeora' } elseif ($mejora.Count) { 'mejora' } else { 'sin-diferencia' }
    return @{ veredicto = $v; mejora = $mejora; empeora = $empeora; detalle = $det }
}
function Get-Orden([string[]]$Configs, [int]$Pasadas) {
    # Orden intercalado para que calor o servidor no favorezcan siempre a la misma opcion.
    $r = @(); $n = $Configs.Count
    for ($p = 0; $p -lt $Pasadas; $p++) {
        for ($i = 0; $i -lt $n; $i++) { $r += @{ Config = $Configs[($i + $p) % $n]; Pasada = $p + 1 } }
    }
    return $r
}
function Select-Limite($Pasadas, [int[]]$Limites, [switch]$Estable) {
    # Empieza por el mas bajo y solo sube si hay mejora demostrada.
    # -Estable (torneo) exige ademas que mejore el 1% low, no solo la media.
    $mejor = $Limites[0]
    foreach ($l in @($Limites | Select-Object -Skip 1)) {
        $c = Compare-Pasadas $Pasadas["$mejor"] $Pasadas["$l"]
        if ($c.veredicto -eq 'mejora' -and (-not $Estable -or $c.mejora -contains 'low1')) { $mejor = $l }
    }
    return $mejor
}

# ---------- Captura ----------
function Get-PresentMon {
    $dir = Join-Path $script:Raiz 'herramientas'
    $exe = Join-Path $dir "PresentMon-$($script:PmVersion)-x64.exe"
    if (-not (Test-Path -LiteralPath $exe)) {
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
        Write-Host 'Descargando PresentMon (Intel, codigo abierto) desde GitHub...'
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -UseBasicParsing -OutFile $exe -Uri "https://github.com/GameTechDev/PresentMon/releases/download/v$($script:PmVersion)/PresentMon-$($script:PmVersion)-x64.exe"
    }
    if ((Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash -ne $script:PmSha256) {
        Remove-Item -LiteralPath $exe
        throw 'PresentMon no coincide con la version verificada. Se ha borrado y no se ejecuta.'
    }
    return $exe
}
function Get-Nucleos { @(Get-CimInstance Win32_PerfRawData_PerfOS_Processor | Where-Object { $_.Name -ne '_Total' } | ForEach-Object { @{ n = $_.Name; idle = [double]$_.PercentProcessorTime; t = [double]$_.Timestamp_Sys100NS } }) }
function Get-TiemposProcesos {
    $h = @{}
    foreach ($p in Get-Process) { try { if ($null -ne $p.TotalProcessorTime) { $h["$($p.Id)|$($p.ProcessName)"] = $p.TotalProcessorTime.TotalSeconds } } catch { continue } }
    return $h
}
function Invoke-Captura([string]$Base, [int]$Limite) {
    Assert-Admin
    if (-not (Test-Juego)) { throw 'Abre Fortnite y entra en el mapa de prueba antes de medir.' }
    $pm = Get-PresentMon
    $seg = [int]$script:Cfg.segundosCaptura; $csv = "$Base.csv"
    if (Test-Path -LiteralPath $csv) { Remove-Item -LiteralPath $csv }
    Write-Host "Vuelve al juego. Empieza en $($script:Cfg.segundosEspera) s (un pitido) y dura $seg s (dos pitidos al acabar)." -ForegroundColor Cyan
    Start-Sleep -Seconds ([int]$script:Cfg.segundosEspera)
    $n0 = Get-Nucleos; $p0 = Get-TiemposProcesos; $reloj = [Diagnostics.Stopwatch]::StartNew()
    [Console]::Beep(900, 250)
    & $pm --process_name "$($script:ExeJuego).exe" --output_file $csv --timed $seg --terminate_after_timed --no_console_stats --track_pc_latency --session_name CompetitiveExtreme --stop_existing_session | Out-Null
    $cod = $LASTEXITCODE
    $dur = $reloj.Elapsed.TotalSeconds; $n1 = Get-Nucleos; $p1 = Get-TiemposProcesos
    [Console]::Beep(900, 200); [Console]::Beep(900, 200)
    if (-not (Test-Path -LiteralPath $csv)) { throw "PresentMon no genero datos (codigo $cod)." }
    $r = Measure-Captura $csv $Limite
    if ($r.segundos -lt 0.9 * $seg) { throw "Captura incompleta: $($r.segundos) de $seg s. Repite la pasada." }
    $uso = @(foreach ($a in $n0) { $b = @($n1 | Where-Object { $_.n -eq $a.n })[0]; [Math]::Round(100 * (1 - ($b.idle - $a.idle) / ($b.t - $a.t)), 0) })
    $r.nucleoMax = ($uso | Measure-Object -Maximum).Maximum; $r.cpuMedia = [Math]::Round(($uso | Measure-Object -Average).Average, 0)
    $ignorar = @($script:ExeJuego, 'Idle', 'PresentMon*', 'powershell', 'pwsh')
    $proc = @{}
    foreach ($k in $p1.Keys) {
        if (-not $p0.ContainsKey($k)) { continue }
        $nom = $k.Split('|')[1]
        if (@($ignorar | Where-Object { $nom -like $_ }).Count) { continue }
        $proc[$nom] = [double]$proc[$nom] + $p1[$k] - $p0[$k]
    }
    $hilos = [Environment]::ProcessorCount
    $r.procesos = @($proc.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 8 | ForEach-Object { @{ nombre = $_.Key; cpu = [Math]::Round(100 * $_.Value / $dur / $hilos, 2) } })
    $r.limite = $Limite; $r.fecha = (Get-Date).ToString('s')
    Write-Json "$Base.json" $r
    return $r
}
function Show-Resultado([string]$Titulo, $r) {
    $l = if ($null -ne $r.latencia) { "$($r.latencia) ms" } else { 'n/d' }
    Write-Host ("{0}: {1} FPS | 1% low {2} | 0,1% low {3} | tirones/min {4} | latencia {5}" -f $Titulo, $r.fps, $r.low1, $r.low01, $r.tironesMin, $l)
    if ($r.ContainsKey('nucleoMax')) { Write-Host ("   Cuello: {0} | GPU ocupada {1}% | CPU media {2}% | hilo mas cargado {3}%" -f $r.cuello, $r.usoGpu, $r.cpuMedia, $r.nucleoMax) }
}
