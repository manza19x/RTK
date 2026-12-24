--!strict
-- Pantalla de carga con el logo. Se quita cuando el juego está listo y, pase lo que pase, a los 20 segundos.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local jugador = Players.LocalPlayer
local hex = Color3.fromHex

local function crear(clase: string, props: any, padre: Instance?): any
	local i = Instance.new(clase :: any) :: any
	for k, v in props do
		i[k] = v
	end
	i.Parent = padre
	return i
end
local gui = crear("ScreenGui", { Name = "Carga", IgnoreGuiInset = true, DisplayOrder = 100, ResetOnSpawn = false }, nil)
local fondo = crear("Frame", { Name = "Fondo", Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("7cc6ff"), BorderSizePixel = 0 }, gui)
crear("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, hex("4a2fb0")), ColorSequenceKeypoint.new(0.45, hex("7cc6ff")), ColorSequenceKeypoint.new(1, hex("8fd14f")) }) }, fondo)
fondo.BackgroundColor3 = Color3.new(1, 1, 1)
-- islas flotantes que suben, como en el juego
local islas = {}
for i = 1, 7 do
	local f = crear("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(90 + i % 3 * 40, 60), AnchorPoint = Vector2.new(0.5, 0.5) }, fondo)
	local c = ({ "6cc644", "2f8a4c", "eab765", "d5f3ff", "f4f7ff", "b32f1c", "5a45c0" })[i]
	crear("UICorner", { CornerRadius = UDim.new(0, 8) }, crear("Frame", { Size = UDim2.new(1, 0, 0, 18), BackgroundColor3 = hex(c), BorderSizePixel = 0 }, f))
	crear("Frame", { Size = UDim2.new(0.8, 0, 0, 16), Position = UDim2.new(0.1, 0, 0, 18), BackgroundColor3 = hex(c):Lerp(Color3.new(), 0.45), BorderSizePixel = 0 }, f)
	crear("Frame", { Size = UDim2.new(0.45, 0, 0, 14), Position = UDim2.new(0.27, 0, 0, 34), BackgroundColor3 = hex(c):Lerp(Color3.new(), 0.58), BorderSizePixel = 0 }, f)
	islas[i] = f
end
local logo = crear("Frame", { Name = "Logo", BackgroundTransparency = 1, Size = UDim2.fromOffset(640, 330), Position = UDim2.fromScale(0.5, 0.42), AnchorPoint = Vector2.new(0.5, 0.5) }, fondo)
local escala = crear("UIScale", { Scale = 0.7 }, logo)
-- cara de perro hecha con bloques: la mascota del logo
local cara = crear("Frame", { Name = "Cara", BackgroundTransparency = 1, Size = UDim2.fromOffset(130, 120), Position = UDim2.fromOffset(255, 0) }, logo)
for _, p in { { 0, 26, 24, 62, "b5632a", 8 }, { 106, 26, 24, 62, "b5632a", 8 }, { 16, 10, 98, 96, "e8944a", 14 }, { 34, 60, 62, 46, "fff3dc", 12 }, { 32, 32, 20, 24, "ffffff", 6 }, { 78, 32, 20, 24, "ffffff", 6 }, { 40, 38, 11, 16, "2a2230", 4 }, { 79, 38, 11, 16, "2a2230", 4 }, { 52, 60, 26, 15, "2a2230", 6 }, { 56, 88, 18, 24, "ff7fa0", 7 } } do
	crear("UICorner", { CornerRadius = UDim.new(0, p[6]) }, crear("Frame", { Position = UDim2.fromOffset(p[1], p[2]), Size = UDim2.fromOffset(p[3], p[4]), BackgroundColor3 = hex(p[5] :: string), BorderSizePixel = 0 }, cara))
end
for i, t in { "Jump for", "Animals" } do
	local l = crear("TextLabel", { Size = UDim2.new(1, 0, 0, 100), Position = UDim2.fromOffset(0, 30 + i * 88), BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, Text = t, TextSize = 104, TextColor3 = hex("ffd23f") }, logo)
	crear("UIStroke", { Thickness = 9, Color = hex("2b1748") }, l)
end
local barra = crear("Frame", { Name = "Barra", Size = UDim2.new(0.5, 0, 0, 26), Position = UDim2.fromScale(0.25, 0.82), BackgroundColor3 = hex("120d20"), BorderSizePixel = 0 }, fondo)
crear("UICorner", { CornerRadius = UDim.new(0, 13) }, barra)
local lleno = crear("Frame", { Name = "Lleno", Size = UDim2.fromScale(0.05, 1), BackgroundColor3 = hex("46e070"), BorderSizePixel = 0 }, barra)
crear("UICorner", { CornerRadius = UDim.new(0, 13) }, lleno)
local TRUCOS = { "Cae en el centro de una diana para un aterrizaje perfecto.", "Pulsa C o el botón Salto para saltar corto y explorar.", "Dicen que hay cuevas con cofres entre los biomas...", "Quédate quieto junto a un animal y se encariñará contigo.", "Los favoritos con candado nunca se venden." }
local truco = crear("TextLabel", { Name = "Truco", Size = UDim2.new(0.9, 0, 0, 30), Position = UDim2.fromScale(0.05, 0.89), BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, Text = TRUCOS[math.random(#TRUCOS)], TextSize = 20, TextColor3 = Color3.new(1, 1, 1) }, fondo)
crear("UIStroke", { Thickness = 2, Color = hex("120d20") }, truco)
gui.Parent = jugador:WaitForChild("PlayerGui")
ReplicatedFirst:RemoveDefaultLoadingScreen()

local t0, avance = os.clock(), 0.05
local bucle = RunService.RenderStepped:Connect(function(dt)
	local t = os.clock() - t0
	local cola = ContentProvider.RequestQueueSize
	local meta = if jugador:GetAttribute("Cargado") then 1 elseif game:IsLoaded() then 0.85 else math.clamp(0.75 - cola / 200, 0.1, 0.75)
	avance += (math.max(avance, meta) - avance) * math.min(1, dt * 3)
	lleno.Size = UDim2.fromScale(avance, 1)
	local v = gui.AbsoluteSize
	escala.Scale = math.clamp(math.min(v.X / 900, v.Y / 640), 0.35, 1.3) * (1 + math.sin(t * 2.4) * 0.015)
	cara.Position = UDim2.fromOffset(255, -math.abs(math.sin(t * 3.2)) * 26)
	for i, f in islas do
		f.Position = UDim2.fromScale((i * 0.37 + 0.07) % 1, 1.1 - (t * (0.05 + i % 3 * 0.02) + i / 7) % 1.2)
	end
end)
while os.clock() - t0 < 20 and not (jugador:GetAttribute("Cargado") and avance > 0.97 and os.clock() - t0 > 2) do
	task.wait(0.1)
end
for _, d in gui:GetDescendants() do
	if d:IsA("Frame") then
		TweenService:Create(d, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
	elseif d:IsA("TextLabel") then
		TweenService:Create(d, TweenInfo.new(0.35), { TextTransparency = 1 }):Play()
	elseif d:IsA("UIStroke") then
		TweenService:Create(d, TweenInfo.new(0.35), { Transparency = 1 }):Play()
	end
end
task.wait(0.55)
bucle:Disconnect()
gui:Destroy()
