<#
COMPETITIVE EXTREME: mide, compara y conserva solo lo que mejora Fortnite en este PC.
Sin parametros abre un menu. Ejemplos:
  INICIAR.bat diagnostico
  INICIAR.bat probar -Ajuste energia
  INICIAR.bat perfil -Nombre TORNEO
#>
param(
    [ValidateSet('menu', 'diagnostico', 'medir', 'optimizar', 'probar', 'limites', 'reflex', 'total', 'perfil', 'informe', 'restaurar')]
    [string]$Accion = 'menu',
    [string]$Ajuste,
    [ValidateSet('COMPETITIVE EXTREME', 'TORNEO', 'NORMAL')][string]$Nombre,
    [ValidateSet('pelea', 'endgame', 'general')][string]$Escenario = 'pelea',
    [switch]$Repetir
)
. (Join-Path $PSScriptRoot 'nucleo.ps1')
Initialize-Rutas $PSScriptRoot

function Confirm-Paso([string]$t) { return ((Read-Host "$t [s/N]") -match '^\s*[sS]') }
function Wait-Paso([string]$t) { Write-Host "`n$t" -ForegroundColor Yellow; Read-Host 'Pulsa Intro cuando este listo' | Out-Null }

function Show-Diagnostico {
    Write-Host "`n== Diagnostico ==" -ForegroundColor Cyan
    $cpu = @(Get-CimInstance Win32_Processor)[0]
    Write-Host "CPU: $($cpu.Name.Trim()) ($($cpu.NumberOfCores) nucleos / $($cpu.NumberOfLogicalProcessors) hilos)"
    $ram = @(Get-CimInstance Win32_PhysicalMemory)
    $gb = [Math]::Round(($ram | Measure-Object Capacity -Sum).Sum / 1GB)
    $vel = ($ram | Measure-Object ConfiguredClockSpeed -Minimum).Minimum
    Write-Host "RAM: $gb GB en $($ram.Count) modulo(s) a $vel MT/s (configurada)"
    if ($ram.Count -eq 1) { Write-Warning 'Un solo modulo = un solo canal. Con esta CPU suele ser un freno grande: pon dos modulos iguales.' }
    if ($vel -lt 3000) { Write-Warning 'RAM por debajo de 3000 MT/s. Mira en la etiqueta que velocidad admite y activa XMP/DOCP en la BIOS.' }
    foreach ($g in Get-CimInstance Win32_VideoController) {
        $pant = if ($g.CurrentHorizontalResolution) { "pantalla $($g.CurrentHorizontalResolution)x$($g.CurrentVerticalResolution) a $($g.CurrentRefreshRate) Hz" } else { 'sin pantalla' }
        Write-Host "GPU: $($g.Name) | driver $($g.DriverVersion) | $pant"
        if ($g.Name -match 'AMD|Radeon' -and $g.CurrentHorizontalResolution) { Write-Warning 'El monitor esta conectado a la placa base (grafica integrada). Conecta el cable a la RTX 5050.' }
        if ($g.Name -match 'NVIDIA' -and $g.CurrentRefreshRate -and $g.CurrentRefreshRate -lt 99) { Write-Warning 'El monitor no esta a 100 Hz: cambialo en Configuracion > Pantalla > Pantalla avanzada.' }
    }
    if (Get-Command nvidia-smi -ErrorAction SilentlyContinue) {
        Write-Host 'NVIDIA (temperatura, consumo, PCIe actual / maximo). Con el juego abierto es representativo:'
        & nvidia-smi --query-gpu=temperature.gpu,power.draw,pcie.link.gen.current,pcie.link.width.current,pcie.link.gen.max,pcie.link.width.max --format=csv
    }
    $lim = Get-LimiteFps
    Write-Host ('Limite de FPS guardado en Fortnite: ' + $(if ($null -eq $lim) { 'no encontrado' } else { Format-Limite $lim }))
    Write-Host "`nAjustes de Windows:"
    foreach ($a in Get-Ajustes) { Write-Host ("  [{0}] {1} ({2})" -f $(if (Test-Aplicado $a) { 'x' } else { ' ' }), $a.Nombre, $a.Id) }
    Write-Host "`nProgramas que arrancan con Windows (desactiva los que no uses en el Administrador de tareas):"
    Get-CimInstance Win32_StartupCommand | Select-Object -ExpandProperty Name -Unique | ForEach-Object { Write-Host "  - $_" }
    Show-RequisitosTorneo
}
function Show-RequisitosTorneo {
    Write-Host "`nRequisitos de torneo de Epic:"
    $sb = try { [bool](Confirm-SecureBootUEFI) } catch { $false }
    $tpm = $false
    try {
        $t = @(Get-CimInstance -Namespace root/cimv2/Security/MicrosoftTpm -ClassName Win32_Tpm)[0]
        $tpm = ($null -ne $t -and $t.IsEnabled_InitialValue -and $t.SpecVersion -like '2.0*')
    } catch { Write-Verbose 'TPM no legible' }
    $dma = $false
    try { $dma = @((Get-CimInstance -Namespace root/Microsoft/Windows/DeviceGuard -ClassName Win32_DeviceGuard).AvailableSecurityProperties) -contains 3 } catch { Write-Verbose 'DeviceGuard no legible' }
    foreach ($x in @(@('Secure Boot', $sb), @('TPM 2.0', $tpm), @('IOMMU / proteccion DMA', $dma))) {
        if ($x[1]) { Write-Host "  OK  $($x[0])" -ForegroundColor Green } else { Write-Host "  NO detectado: $($x[0]). Revisalo en la BIOS antes del torneo." -ForegroundColor Red }
    }
}

function Assert-SinReinicio { if (Test-ReinicioPendiente) { throw 'Falta reiniciar Windows. Reinicia y vuelve a lanzar lo mismo (sin -Repetir): sigue donde estaba.' } }

function Invoke-Experimento([string]$Exp, [string[]]$Configs, [scriptblock]$Preparar) {
    # Las pasadas quedan en disco: si se corta o hay que reiniciar, se reanuda.
    Assert-Admin
    $pref = "${Exp}__${Escenario}__"
    if ($Repetir) {
        $arch = Join-Path $script:Datos ('archivo\' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
        $viejas = @(Get-ChildItem -Path $script:Capturas -Filter "$pref*")
        if ($viejas.Count) { New-Item -ItemType Directory -Force -Path $arch | Out-Null; $viejas | Move-Item -Destination $arch }
        $d = Get-Decisiones; $d.Remove("$Exp/$Escenario"); Write-Json (Join-Path $script:Datos 'decisiones.json') $d
    }
    Save-LimiteOriginal
    $ult = $null; $topeOk = ($Exp -eq 'limites')
    foreach ($o in Get-Orden $Configs ([int]$script:Cfg.pasadas)) {
        $base = Join-Path $script:Capturas "$pref$($o.Config)__$($o.Pasada)"
        if (Test-Path -LiteralPath "$base.json") { continue }
        Write-Host "`n--- $Exp | $($o.Config) | pasada $($o.Pasada) de $($script:Cfg.pasadas) ---" -ForegroundColor Cyan
        if ($ult -ne $o.Config) { & $Preparar $o.Config | Out-Null; Assert-SinReinicio }
        $ult = $o.Config
        if (-not $topeOk) {
            # Con un tope puesto, FPS iguales no dirian nada del ajuste.
            $tope = if ($Exp -eq 'reflex') { [int](Get-DecisionLimite 'extreme') } else { 0 }
            if ((Get-LimiteFps) -ne $tope) { Wait-Paso "Para esta prueba pon el limite de FPS del juego en: $(Format-Limite $tope) y pulsa Aplicar." }
            $topeOk = $true
        }
        $lim = if ($Exp -eq 'limites') { [int]$o.Config } else { [int](Get-LimiteFps) }
        $hecho = $false
        while (-not $hecho) {
            Wait-Paso "Colocate en el punto de inicio y repite SIEMPRE la misma ruta de '$Escenario'."
            try { $r = Invoke-Captura $base $lim; Show-Resultado "$($o.Config) #$($o.Pasada)" $r; $hecho = $true }
            catch { Write-Warning $_.Exception.Message; if (-not (Confirm-Paso 'Repetir la pasada?')) { throw 'Prueba detenida. Lo ya medido se conserva.' } }
        }
    }
    $res = @{}
    foreach ($c in $Configs) { $res[$c] = @(1..([int]$script:Cfg.pasadas) | ForEach-Object { Read-Json (Join-Path $script:Capturas "$pref${c}__$_.json") }) }
    return $res
}
function Show-Comparacion($c) {
    foreach ($m in 'fps', 'low1', 'latencia') {
        if ($c.detalle.ContainsKey($m)) { $d = $c.detalle[$m]; Write-Host ("  {0,-9} {1} -> {2} ({3:+0.0;-0.0;0.0}%)" -f $m, $d.antes, $d.despues, $d.cambio) }
    }
    Write-Host "  Resultado: $($c.veredicto)" -ForegroundColor $(if ($c.veredicto -eq 'mejora') { 'Green' } else { 'Yellow' })
}
function Test-Conservado([string]$Exp) {
    # Al menos un escenario mejora y ninguno empeora.
    $d = Get-Decisiones
    $v = @($d.Keys | Where-Object { $_ -like "$Exp/*" } | ForEach-Object { $d[$_].veredicto })
    return (($v -contains 'mejora') -and -not ($v -contains 'empeora'))
}
function Wait-Juego($a) {
    if ($a.Requiere -eq 'juego') { Wait-Paso 'Cierra Fortnite por completo, abrelo otra vez y vuelve al mapa de prueba.' }
}

function Invoke-ProbarAjuste([string]$Id) {
    Assert-Admin
    $a = Get-Ajuste $Id
    $hay = @(Get-ChildItem -Path $script:Capturas -Filter "${Id}__${Escenario}__*.json").Count
    if ((Test-Aplicado $a) -and -not (Get-Estado).originales.ContainsKey($Id) -and -not $hay) {
        Write-Host "$($a.Nombre): ya estaba activo en tu PC. No se toca." -ForegroundColor Green; return
    }
    $previo = Test-Conservado $Id
    $res = Invoke-Experimento $Id @('antes', 'despues') {
        param($c)
        $cambia = (Test-Aplicado $a) -ne ($c -eq 'despues')
        if ($c -eq 'despues') { Enable-Ajuste $a } else { Disable-Ajuste $a }
        if ($cambia) { Wait-Juego $a }
    }
    $c = Compare-Pasadas $res['antes'] $res['despues']
    Write-Host "`n$($a.Nombre)"; Show-Comparacion $c
    Save-Decision $Id $Escenario $c
    if (Test-Conservado $Id) { Enable-Ajuste $a; Write-Host '  Se conserva.' -ForegroundColor Green }
    else { Disable-Ajuste $a; Write-Host $(if ($previo) { '  Otro escenario lo contradice: se restaura.' } else { '  Sin mejora medible: se restaura el valor original.' }) }
}
function Close-Apps {
    $p = @(Get-Process -Name $script:Cfg.appsCerrar -ErrorAction SilentlyContinue)
    if (-not $p.Count) { Write-Host 'No hay programas de la lista abiertos.'; return }
    Write-Host ('Abiertos: ' + (($p | Select-Object -ExpandProperty ProcessName -Unique) -join ', '))
    if (-not (Confirm-Paso 'Cerrarlos de forma normal? Guarda antes tu trabajo.')) { return }
    foreach ($x in $p) { try { [void]$x.CloseMainWindow() } catch { continue } }
    Start-Sleep -Seconds 4
    $q = @(Get-Process -Name $script:Cfg.appsCerrar -ErrorAction SilentlyContinue | Select-Object -ExpandProperty ProcessName -Unique)
    if ($q.Count) { Write-Host "Siguen en segundo plano, cierralos desde la bandeja: $($q -join ', ')" -ForegroundColor Yellow }
}
function Invoke-ProbarFondo {
    $res = Invoke-Experimento 'segundo-plano' @('antes', 'despues') {
        param($c)
        if ($c -eq 'antes') { Wait-Paso 'Abre los programas que sueles tener abiertos mientras juegas (navegador, Spotify...).' } else { Close-Apps; Wait-Paso 'Comprueba que esos programas estan cerrados.' }
    }
    $c = Compare-Pasadas $res['antes'] $res['despues']; Show-Comparacion $c
    Save-Decision 'segundo-plano' $Escenario $c
}
function Invoke-Limites {
    $lims = @($script:Cfg.limites | ForEach-Object { [int]$_ })
    $res = Invoke-Experimento 'limites' @($lims | ForEach-Object { "$_" }) {
        param($c)
        $ok = $false
        while (-not $ok) {
            Wait-Paso "En Fortnite > Ajustes > Video, pon el limite en: $(Format-Limite ([int]$c)) y pulsa Aplicar."
            $leido = Get-LimiteFps
            $ok = ($leido -eq [int]$c) -or (Confirm-Paso "El archivo del juego indica '$leido'. Seguro que esta en $(Format-Limite ([int]$c))?")
        }
    }
    foreach ($l in $lims) { Show-Resultado (Format-Limite $l) (Get-Resumen $res["$l"]) }
    $d = @{ veredicto = 'elegido'; extreme = (Select-Limite $res $lims); torneo = (Select-Limite $res $lims -Estable) }
    Save-Decision 'limites' $Escenario $d
    Write-Host "COMPETITIVE EXTREME: $(Format-Limite $d.extreme) | TORNEO: $(Format-Limite $d.torneo)" -ForegroundColor Green
}
function Get-Resumen($p) {
    $r = @{}
    foreach ($m in 'fps', 'low1', 'low01', 'tironesMin', 'latencia') {
        $x = Get-Mediana @(@($p) | ForEach-Object { $_[$m] } | Where-Object { $null -ne $_ })
        $r[$m] = $(if ($null -ne $x) { [Math]::Round($x, 2) } else { $null })
    }
    return $r
}
function Invoke-Reflex {
    $res = Invoke-Experimento 'reflex' @('activado', 'impulso') {
        param($c)
        Wait-Paso ("En Fortnite > Ajustes > Video, pon NVIDIA Reflex en: " + $(if ($c -eq 'impulso') { 'Activado + Impulso' } else { 'Activado' }))
    }
    $c = Compare-Pasadas $res['activado'] $res['impulso']
    Write-Host "`nReflex: Activado -> Activado + Impulso"; Show-Comparacion $c
    if (-not $c.detalle.ContainsKey('latencia')) { Write-Warning 'No hubo datos de latencia suficientes (dispara a menudo durante la ruta). Solo se han comparado FPS y 1% low.' }
    Save-Decision 'reflex' $Escenario $c
}
function Invoke-Total {
    $aj = @(Get-Ajustes | Where-Object { Test-Conservado $_.Id })
    if (-not $aj.Count) { Write-Host 'Ningun ajuste de Windows ha demostrado mejora todavia: no hay total que comparar.'; return }
    $res = Invoke-Experimento 'total' @('original', 'optimizado') {
        param($c)
        foreach ($a in $aj) { if ($c -eq 'optimizado') { Enable-Ajuste $a } else { Disable-Ajuste $a } }
        Wait-Paso 'Cierra Fortnite, abrelo otra vez y vuelve al mapa de prueba.'
    }
    foreach ($a in $aj) { Enable-Ajuste $a }
    $c = Compare-Pasadas $res['original'] $res['optimizado']; Write-Host "`nOriginal -> todos los ajustes conservados"; Show-Comparacion $c
    Save-Decision 'total' $Escenario $c
}
function Get-DecisionLimite([string]$Campo) {
    $d = Get-Decisiones
    $v = @($d.Keys | Where-Object { $_ -like 'limites/*' } | ForEach-Object { [int]$d[$_][$Campo] })
    if (-not $v.Count) { return $null }
    # Si los escenarios discrepan gana el limite mas bajo (0 = ilimitado = el mas alto).
    return ($v | Sort-Object { if ($_ -eq 0) { [int]::MaxValue } else { $_ } } | Select-Object -First 1)
}
function Set-Perfil([string]$P) {
    Assert-Admin
    Write-Host "`n== Perfil $P ==" -ForegroundColor Cyan
    foreach ($a in Get-Ajustes) {
        if ((Test-Conservado $a.Id) -and ($P -ne 'NORMAL' -or $a.Normal)) { Enable-Ajuste $a; Write-Host "  + $($a.Nombre)" } else { Disable-Ajuste $a }
    }
    $lim = switch ($P) { 'NORMAL' { [int]$script:Cfg.limiteNormal } 'TORNEO' { Get-DecisionLimite 'torneo' } default { Get-DecisionLimite 'extreme' } }
    if ($null -eq $lim) { Write-Host '  Limite de FPS: sin medir, no se cambia. Ejecuta la prueba de limites.' -ForegroundColor Yellow }
    elseif (Test-Juego) { Write-Host "  Limite de FPS: ponlo en el juego a $(Format-Limite $lim)." -ForegroundColor Yellow }
    else { try { Set-LimiteFps $lim; Write-Host "  Limite de FPS: $(Format-Limite $lim)" } catch { Write-Warning $_.Exception.Message } }
    $boost = ($P -ne 'NORMAL') -and (Test-Conservado 'reflex')
    Write-Host ('  En el juego, NVIDIA Reflex: ' + $(if ($boost) { 'Activado + Impulso' } else { 'Activado' }) + '. V-Sync: desactivado. Modo de renderizado: Rendimiento.') -ForegroundColor Yellow
    if ($P -eq 'TORNEO' -or ($P -eq 'COMPETITIVE EXTREME' -and (Test-Conservado 'segundo-plano'))) { Close-Apps }
    if ($P -eq 'TORNEO') { Show-RequisitosTorneo }
    if (Test-ReinicioPendiente) { Write-Warning 'Este cambio necesita reiniciar Windows. Hazlo antes de jugar.' }
    $e = Get-Estado; $e.perfil = $P; Save-Estado $e
}
function Restore-Todo {
    Assert-Admin
    foreach ($a in Get-Ajustes) { Disable-Ajuste $a }
    $e = Get-Estado
    if ($null -ne $e.limiteOriginal) { Set-LimiteFps ([int]$e.limiteOriginal) }
    Write-Host 'Windows y el limite de FPS vuelven a sus valores originales. Reflex se cambia en el juego.' -ForegroundColor Green
    if (Test-ReinicioPendiente) { Write-Warning 'Reinicia Windows para terminar.' }
}
function Show-Informe {
    Write-Host "`n== Informe ==" -ForegroundColor Cyan
    $g = @(Get-ChildItem -Path $script:Capturas -Filter *.json | Group-Object { $_.BaseName -replace '__[^_]+$', '' })
    foreach ($x in $g) { $p = @($x.Group | ForEach-Object { Read-Json $_.FullName }); Show-Resultado "$($x.Name -replace '__', ' / ') (n=$($p.Count))" (Get-Resumen $p) }
    $todas = @(Get-ChildItem -Path $script:Capturas -Filter *.json | Sort-Object LastWriteTime)
    if ($todas.Count) {
        Write-Host "`nCuello de botella por captura:"
        $todas | ForEach-Object { (Read-Json $_.FullName).cuello } | Group-Object | ForEach-Object { Write-Host "  $($_.Name): $($_.Count)" }
        Write-Host "`nProcesos en segundo plano con mas CPU (ultima captura):"
        foreach ($p in @((Read-Json $todas[-1].FullName).procesos)) { Write-Host ("  {0,-28} {1}%" -f $p.nombre, $p.cpu) }
    }
    $d = Get-Decisiones
    if ($d.Count) { Write-Host "`nDecisiones:"; foreach ($k in ($d.Keys | Sort-Object)) { Write-Host "  ${k}: $($d[$k].veredicto)$(if ($d[$k].ContainsKey('extreme')) { " -> EXTREME $(Format-Limite $d[$k].extreme), TORNEO $(Format-Limite $d[$k].torneo)" })" } }
}
function Invoke-Medir {
    $b = Join-Path $script:Capturas ("suelta__${Escenario}__partida__" + (Get-Date -Format 'yyyyMMddHHmmss'))
    Show-Resultado "Medicion ($Escenario)" (Invoke-Captura $b ([int](Get-LimiteFps)))
}
function Invoke-Optimizar {
    foreach ($a in Get-Ajustes) { if ($Repetir -or -not (Get-Decisiones).ContainsKey("$($a.Id)/$Escenario")) { Invoke-ProbarAjuste $a.Id } ; Assert-SinReinicio }
    Invoke-ProbarFondo; Invoke-Limites; Invoke-Reflex; Invoke-Total; Show-Informe
}
function Invoke-Accion([string]$X) {
    switch ($X) {
        'diagnostico' { Show-Diagnostico }
        'medir' { Invoke-Medir }
        'optimizar' { Invoke-Optimizar }
        'probar' { if ($Ajuste -eq 'segundo-plano') { Invoke-ProbarFondo } elseif ($Ajuste) { Invoke-ProbarAjuste $Ajuste } else { throw 'Falta -Ajuste (mira los nombres en diagnostico).' } }
        'limites' { Invoke-Limites }
        'reflex' { Invoke-Reflex }
        'total' { Invoke-Total }
        'perfil' { if (-not $Nombre) { throw 'Falta -Nombre.' }; Set-Perfil $Nombre }
        'informe' { Show-Informe }
        'restaurar' { Restore-Todo }
    }
}
function Show-Menu {
    $op = @(
        @('Diagnostico del PC (no cambia nada)', { Show-Diagnostico }), @('Medir una partida', { Invoke-Medir }),
        @('Optimizar: probarlo todo paso a paso (reanudable)', { Invoke-Optimizar }), @('Probar limites 200 / 240 / ilimitado', { Invoke-Limites }),
        @('Comparar Reflex: Activado / + Impulso', { Invoke-Reflex }), @('Informe', { Show-Informe }),
        @('Perfil COMPETITIVE EXTREME', { Set-Perfil 'COMPETITIVE EXTREME' }), @('Perfil TORNEO', { Set-Perfil 'TORNEO' }),
        @('Perfil NORMAL', { Set-Perfil 'NORMAL' }), @('Restaurar todo como estaba', { Restore-Todo }))
    while ($true) {
        Write-Host "`n=== COMPETITIVE EXTREME ===" -ForegroundColor Cyan
        for ($i = 0; $i -lt $op.Count; $i++) { Write-Host ("{0,3}. {1}" -f ($i + 1), $op[$i][0]) }
        $r = Read-Host '  0. Salir. Opcion'
        if ($r -eq '0') { return }
        $n = 0
        if (-not [int]::TryParse($r, [ref]$n) -or $n -lt 1 -or $n -gt $op.Count) { continue }
        try {
            if ($n -in 2, 3, 4, 5) { $s = Read-Host 'Escenario: pelea, endgame o general [pelea]'; $script:Escenario = if ($s) { $s } else { 'pelea' } }
            & $op[$n - 1][1]
        } catch { Write-Host $_.Exception.Message -ForegroundColor Red }
    }
}
if ($MyInvocation.InvocationName -eq '.') { return }
try { if ($Accion -eq 'menu') { Show-Menu } else { Invoke-Accion $Accion } }
catch { Write-Host $_.Exception.Message -ForegroundColor Red; exit 1 }
