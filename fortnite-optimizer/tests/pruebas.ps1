# Pruebas de la logica sin Windows ni Fortnite: pwsh tests/pruebas.ps1
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('cex-' + [guid]::NewGuid()); New-Item -ItemType Directory $tmp | Out-Null
$raiz = Split-Path $PSScriptRoot
foreach ($f in 'nucleo.ps1', 'competitive-extreme.ps1', 'config.json') { Copy-Item (Join-Path $raiz $f) $tmp }
. (Join-Path $tmp 'competitive-extreme.ps1')
$script:fallos = 0
function Assert-Igual($Real, $Esperado, [string]$Que) {
    if ("$Real" -ceq "$Esperado") { Write-Host "ok   $Que" } else { $script:fallos++; Write-Host "FALLO $Que`: '$Real' en vez de '$Esperado'" -ForegroundColor Red }
}
# --- Windows simulado ---
$script:reg = @{}; $script:plan = 'aaaaaaaa-0000-0000-0000-000000000000'; $script:boot = 1000000000; $script:juego = $true
function Get-Reg($r) { $script:reg["$($r.Path)|$($r.Name)"] }
function Set-Reg($r, $Valor) { if ($null -eq $Valor) { $script:reg.Remove("$($r.Path)|$($r.Name)") } else { $script:reg["$($r.Path)|$($r.Name)"] = $Valor } }
function Get-PlanActivo { $script:plan }
function Get-PlanObjetivo([switch]$Crear) { $script:PlanAlto }
function Set-Plan($g) { $script:plan = $g }
function Get-Arranque { [long]$script:boot }
function Test-Admin { $true }
function Test-Juego { $script:juego }
function Get-RutaJuego { 'D:\Juegos [1]\Fortnite.exe' }
function Get-RutaIni { Join-Path $tmp 'GameUserSettings.ini' }
function Wait-Paso($t) { $script:pasos += @($t) }
function Confirm-Paso($t) { $true }
function Close-Apps { }
function Show-RequisitosTorneo { }
$script:modelo = { 200 }
function Invoke-Captura($Base, $Limite) {
    $script:n++; $f = (& $script:modelo) + ($script:n % 3)
    $r = @{ fps = $f; low1 = $f * 0.6; low01 = $f * 0.4; tironesMin = 1; latencia = 2000 / $f; fuenteLatencia = 'MsPCLatency'; usoGpu = 60; cuello = 'CPU / memoria'; limite = $Limite }
    Write-Json "$Base.json" $r; return $r
}

# --- Estadistica sobre CSV con el formato de PresentMon ---
function New-Csv($Ruta, $Gpu) {
    $l = New-Object Collections.Generic.List[string]; $l.Add('Application,SwapChainAddress,MsBetweenPresents,MsPCLatency,MsGPUBusy,MsClickToPhotonLatency')
    for ($i = 0; $i -lt 10000; $i++) { $ms = if ($i % 100 -eq 0) { '20.0' } else { '5.0' }; $l.Add("F.exe,0x1,$ms,NA,$Gpu,$(if ($i % 50 -eq 0) { '12.5' } else { 'NA' })") }
    1..50 | ForEach-Object { $l.Add('F.exe,0x2,100.0,NA,1,NA') }
    Set-Content $Ruta $l
}
[Threading.Thread]::CurrentThread.CurrentCulture = 'es-ES'
New-Csv "$tmp/a.csv" '2.5'; $m = Measure-Captura "$tmp/a.csv"
Assert-Igual ([Math]::Round($m.fps)) 194 'FPS medios ignorando la superficie secundaria (cultura es-ES)'
Assert-Igual $m.low1 50 '1% low'
Assert-Igual $m.cuello 'CPU / memoria' 'cuello de CPU'
Assert-Igual "$($m.latencia) $($m.fuenteLatencia)" '12,5 MsClickToPhotonLatency'.Replace(',', '.') 'latencia por clic si no hay PCLatency'
Assert-Igual (Measure-Captura "$tmp/a.csv" 200).cuello 'limite de FPS' 'detecta el tope'
New-Csv "$tmp/b.csv" '5.1'; Assert-Igual (Measure-Captura "$tmp/b.csv").cuello 'GPU' 'cuello de GPU'

function P($v) { @($v | ForEach-Object { @{ fps = $_; low1 = 100; latencia = $null } }) }
Assert-Igual (Compare-Pasadas (P 200, 201, 202) (P 210, 211, 212)).veredicto 'mejora' 'mejora clara'
Assert-Igual (Compare-Pasadas (P 200, 201, 220) (P 210, 211, 212)).veredicto 'sin-diferencia' 'ruido: no cuenta'
Assert-Igual (Compare-Pasadas (P 200, 201, 202) (P 203, 203, 203)).veredicto 'sin-diferencia' 'menos del umbral: no cuenta'
Assert-Igual (Compare-Pasadas (P 210, 211, 212) (P 200, 201, 202)).veredicto 'empeora' 'empeora'
$lp = @{ '200' = @(1..3 | ForEach-Object { @{ fps = 198 + $_; low1 = 150 + $_ } }); '240' = @(1..3 | ForEach-Object { @{ fps = 230 + $_; low1 = 150 + $_ } }); '0' = @(1..3 | ForEach-Object { @{ fps = 260 + $_; low1 = 120 + $_ } }) }
Assert-Igual (Select-Limite $lp 200, 240, 0) 240 'limite EXTREME: descarta ilimitado si hunde el 1% low'
Assert-Igual (Select-Limite $lp 200, 240, 0 -Estable) 200 'limite TORNEO: solo sube si mejora el 1% low'

# --- Ajustes y restauracion ---
"[/Script/X]`r`nFrameRateLimit=160.000000`r`nOtra=ñ`r`n" | Set-Content -NoNewline (Get-RutaIni) -Encoding utf8
$orig = [IO.File]::ReadAllText((Get-RutaIni))
$script:reg['HKCU:\System\GameConfigStore|GameDVR_Enabled'] = 1
$script:reg['HKCU:\Software\Microsoft\DirectX\UserGpuPreferences|D:\Juegos [1]\Fortnite.exe'] = 'SwapEffectUpgradeEnable=1;GpuPreference=0;'
function Get-Foto { ($script:reg.Keys | Sort-Object | ForEach-Object { "$_=$($script:reg[$_])" }) -join '|' }
$antes = Get-Foto; $planAntes = $script:plan
$script:modelo = { if ($script:plan -eq $script:PlanAlto) { 230 } else { 200 } }
Invoke-ProbarAjuste 'energia'; Assert-Igual $script:plan $script:PlanAlto 'ajuste con mejora: se conserva'
$script:modelo = { 200 }
Invoke-ProbarAjuste 'sin-grabacion'; Assert-Igual (Get-Foto) $antes 'ajuste sin mejora: se restaura exacto'
$script:modelo = { if ($script:reg.Keys -like '*Mode*') { 230 } else { 200 } }
# HAGS pide reinicio en cada cambio y se reanuda
function Invoke-ConReinicios([scriptblock]$X) {
    for ($v = 0; $v -lt 12; $v++) { try { & $X | Out-Null; return $v } catch { if ($_.Exception.Message -notlike '*reiniciar*') { throw }; $script:boot += 10000000000 } }
}
$vueltas = Invoke-ConReinicios { Invoke-ProbarAjuste 'hags' }
Assert-Igual ($vueltas -ge 3) $true "HAGS reanudado tras $vueltas reinicios"
Assert-Igual (Get-Decisiones)['hags/pelea'].veredicto 'mejora' 'HAGS decidido'
Invoke-ProbarAjuste 'gpu-dedicada'
Assert-Igual (Test-Conservado 'gpu-dedicada') $false 'GPU dedicada sin mejora'
Enable-Ajuste (Get-Ajuste 'gpu-dedicada')
Assert-Igual (Get-Reg (Get-Ajuste 'gpu-dedicada').Reg[0]) 'SwapEffectUpgradeEnable=1;GpuPreference=2;' 'conserva otras preferencias de GPU'

$Repetir = [switch]$true; $n0 = $script:n; Invoke-ProbarAjuste 'gpu-dedicada'; $Repetir = [switch]$false
Assert-Igual ($script:n - $n0) 6 '-Repetir vuelve a medir las 6 pasadas'
Invoke-Limites; Invoke-Reflex
$script:juego = $false
Set-Perfil 'NORMAL'; Assert-Igual "$($script:plan) $(Get-LimiteFps)" "$planAntes 200" 'NORMAL: plan original y 200 FPS'
Set-Perfil 'COMPETITIVE EXTREME'; Assert-Igual $script:plan $script:PlanAlto 'EXTREME: aplica lo conservado'
Set-Perfil 'TORNEO'; Assert-Igual $script:plan $script:PlanAlto 'TORNEO: aplica lo conservado'
$script:juego = $true; $vueltas = Invoke-ConReinicios { Invoke-Total }; Assert-Igual (Get-Decisiones)['total/pelea'].veredicto 'mejora' "comparacion total con $vueltas reinicios"; $script:juego = $false
Show-Informe
Set-LimiteFps 240; Assert-Igual (Get-LimiteFps) 240 'cambia el limite'
Restore-Todo
Assert-Igual (Get-Foto) $antes 'restaurar: registro identico'
Assert-Igual $script:plan $planAntes 'restaurar: plan'
Assert-Igual ([IO.File]::ReadAllText((Get-RutaIni))) $orig 'restaurar: INI identico'
Remove-Item -Recurse -Force $tmp
if ($script:fallos) { Write-Host "$($script:fallos) fallos" -ForegroundColor Red; exit 1 }
Write-Host 'Todo correcto' -ForegroundColor Green
