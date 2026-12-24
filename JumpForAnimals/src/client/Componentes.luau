--!strict
-- Piezas de interfaz: textos, botones con relieve, iconos dibujados con marcos y visores 3D de animales.
local TweenService = game:GetService("TweenService")
local RS = game:GetService("ReplicatedStorage")
local Builder = require(RS.Shared.AnimalBuilder)
local Sonidos = require(script.Parent.Sonidos)
local C = {}

local hex = Color3.fromHex
C.Tinta, C.Panel, C.Panel2, C.Blanco = hex("120d20"), hex("241c3f"), hex("352b5a"), hex("ffffff")
C.Amarillo, C.Verde, C.Rosa, C.Azul, C.Gris = hex("ffcf2e"), hex("46e070"), hex("ff4f7d"), hex("38a4ff"), hex("6b628f")
C.Fuente = Enum.Font.FredokaOne

function C.crear(clase: string, props: any, padre: Instance?): any
	local i = Instance.new(clase :: any) :: any
	for k, v in props do
		i[k] = v
	end
	i.Parent = padre
	return i
end

function C.redondo(o: Instance, r: number)
	C.crear("UICorner", { CornerRadius = UDim.new(0, r) }, o)
end

function C.borde(o: Instance, grosor: number, color: Color3?)
	C.crear("UIStroke", { Thickness = grosor, Color = color or C.Tinta, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end

-- Degradado suave de arriba abajo. Sin segundo color, aclara arriba y oscurece abajo.
function C.degradado(o: Instance, arriba: Color3?, abajo: Color3?)
	C.crear("UIGradient", { Rotation = 90, Color = ColorSequence.new(arriba or C.Blanco, abajo or Color3.fromRGB(196, 190, 214)) }, o)
end

function C.marco(padre: Instance?, props: any, r: number?, borde: number?): any
	local p = { BackgroundColor3 = C.Panel, BorderSizePixel = 0 }
	for k, v in props do
		(p :: any)[k] = v
	end
	local f = C.crear("Frame", p, padre)
	if r then
		C.redondo(f, r)
	end
	if borde then
		C.borde(f, borde)
	end
	return f
end

function C.texto(padre: Instance?, props: any): any
	local p = { BackgroundTransparency = 1, Font = C.Fuente, TextColor3 = C.Blanco, TextSize = 18, Text = "", TextWrapped = true }
	for k, v in props do
		(p :: any)[k] = v
	end
	local t = C.crear("TextLabel", p, padre)
	C.crear("UIStroke", { Thickness = 2, Color = C.Tinta }, t)
	return t
end

-- Botón con sombra inferior: al pulsar se hunde. Devuelve (botón, etiqueta).
function C.boton(padre: Instance?, props: any, texto: string, color: Color3, alPulsar: () -> ()): (any, any)
	local b = C.crear("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = color:Lerp(Color3.new(), 0.42), BorderSizePixel = 0 }, nil)
	for k, v in props do
		b[k] = v
	end
	C.redondo(b, 12)
	C.borde(b, 3)
	local cara = C.marco(b, { Name = "Cara", Size = UDim2.new(1, 0, 1, -5), BackgroundColor3 = color }, 12)
	C.degradado(cara)
	C.marco(cara, { Name = "Luz", Size = UDim2.new(1, -12, 0, 4), Position = UDim2.fromOffset(6, 4), BackgroundColor3 = C.Blanco, BackgroundTransparency = 0.6 }, 2)
	local t = C.texto(cara, { Name = "Texto", Size = UDim2.new(1, -10, 1, 0), Position = UDim2.fromOffset(5, 0), Text = texto, TextSize = 20 })
	local e = C.crear("UIScale", {}, b)
	local function ir(s: number, y: number)
		TweenService:Create(e, TweenInfo.new(0.12, Enum.EasingStyle.Back), { Scale = s }):Play()
		TweenService:Create(cara, TweenInfo.new(0.07), { Position = UDim2.fromOffset(0, y) }):Play()
	end
	b.MouseEnter:Connect(function()
		ir(1.05, 0)
	end)
	b.MouseLeave:Connect(function()
		ir(1, 0)
	end)
	b.MouseButton1Down:Connect(function()
		ir(0.97, 4)
	end)
	b.MouseButton1Up:Connect(function()
		ir(1, 0)
	end)
	b.Activated:Connect(function()
		Sonidos.tocar("boton")
		alPulsar()
	end)
	b.Parent = padre
	return b, t
end

function C.pintar(b: any, color: Color3)
	b.BackgroundColor3 = color:Lerp(Color3.new(), 0.42)
	b.Cara.BackgroundColor3 = color
end

-- Iconos originales: listas de {x, y, ancho, alto, color, redondeo, giro} en una rejilla de 0 a 100.
local ICONOS: { [string]: { { any } } } = {
	pata = { { 50, 64, 46, 40, "ffffff", 50 }, { 20, 40, 20, 26, "ffffff", 50, -20 }, { 40, 22, 20, 28, "ffffff", 50 }, { 62, 22, 20, 28, "ffffff", 50 }, { 82, 40, 20, 26, "ffffff", 50, 20 } },
	libro = { { 50, 50, 78, 82, "ffffff", 12 }, { 20, 50, 14, 82, "ffcf2e", 8 }, { 60, 34, 42, 9, "352b5a", 5 }, { 60, 52, 42, 9, "352b5a", 5 }, { 54, 70, 30, 9, "352b5a", 5 } },
	tienda = { { 50, 62, 78, 56, "ffffff", 8 }, { 50, 26, 92, 26, "ff4f7d", 10 }, { 31, 26, 16, 26, "ffffff", 0 }, { 69, 26, 16, 26, "ffffff", 0 }, { 50, 74, 24, 34, "352b5a", 5 } },
	renacer = { { 50, 50, 84, 84, "ffffff", 50 }, { 50, 50, 54, 54, "a640ff", 50 }, { 50, 46, 14, 40, "ffffff", 6 }, { 40, 36, 14, 30, "ffffff", 6, 45 }, { 60, 36, 14, 30, "ffffff", 6, -45 } },
	ajustes = { { 50, 50, 22, 96, "ffffff", 6 }, { 50, 50, 22, 96, "ffffff", 6, 60 }, { 50, 50, 22, 96, "ffffff", 6, 120 }, { 50, 50, 66, 66, "ffffff", 50 }, { 50, 50, 28, 28, "352b5a", 50 } },
	moneda = { { 50, 50, 96, 96, "e79a12", 50 }, { 50, 47, 84, 84, "ffd84a", 50 }, { 50, 47, 16, 46, "e79a12", 8 }, { 50, 36, 34, 11, "e79a12", 6 }, { 50, 58, 34, 11, "e79a12", 6 } },
	salto = { { 50, 62, 26, 60, "ffffff", 8 }, { 34, 34, 24, 54, "ffffff", 8, 45 }, { 66, 34, 24, 54, "ffffff", 8, -45 } },
	casa = { { 50, 66, 62, 52, "ffffff", 6 }, { 32, 32, 22, 60, "ffcf2e", 6, 50 }, { 68, 32, 22, 60, "ffcf2e", 6, -50 }, { 50, 74, 22, 36, "352b5a", 5 } },
	cerrar = { { 50, 50, 22, 96, "ffffff", 8, 45 }, { 50, 50, 22, 96, "ffffff", 8, -45 } },
	fusion = { { 36, 34, 56, 16, "ffffff", 6 }, { 66, 24, 14, 34, "ffffff", 6, -45 }, { 66, 44, 14, 34, "ffffff", 6, 45 }, { 64, 72, 56, 16, "ffffff", 6 }, { 34, 62, 14, 34, "ffffff", 6, 45 }, { 34, 82, 14, 34, "ffffff", 6, -45 } },
	candado = { { 50, 34, 46, 50, "ffffff", 50 }, { 50, 36, 24, 34, "352b5a", 50 }, { 50, 66, 70, 52, "ffffff", 12 }, { 50, 66, 14, 22, "352b5a", 6 } },
}

function C.icono(padre: Instance?, nombre: string, tam: number, pos: UDim2, ancla: Vector2?): any
	local f = C.crear("Frame", { Name = "Icono", BackgroundTransparency = 1, Size = UDim2.fromOffset(tam, tam), Position = pos, AnchorPoint = ancla or Vector2.zero }, padre)
	for _, p in ICONOS[nombre] do
		local m = C.crear("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(p[1] / 100, p[2] / 100), Size = UDim2.fromScale(p[3] / 100, p[4] / 100),
			BackgroundColor3 = hex(p[5]), BorderSizePixel = 0, Rotation = p[7] or 0,
		}, f)
		C.crear("UICorner", { CornerRadius = if p[6] >= 50 then UDim.new(0.5, 0) else UDim.new(0, p[6] * tam / 100) }, m)
	end
	return f
end

-- Animal en 3D dentro de la interfaz. oculto = silueta negra.
-- Iconos 3D originales: { ancho, alto, fondo, x, y, z, color, giroZ, forma } en una caja de unas 10 unidades.
local ICONOS3D: { [string]: { { any } } } = {
	pata = { { 5, 4, 2, 0, -1.6, 0, "ff8fb0", 0, "c" }, { 2.1, 2.6, 2, -3.4, 1, 0, "ff8fb0", 20 }, { 2.1, 2.8, 2, -1.2, 2.8, 0, "ff8fb0", 6 }, { 2.1, 2.8, 2, 1.2, 2.8, 0, "ff8fb0", -6 }, { 2.1, 2.6, 2, 3.4, 1, 0, "ff8fb0", -20 }, { 3, 2.2, 2.4, 0, -1.8, 0, "ffd0de", 0 } },
	libro = { { 7.4, 8.6, 1, 0, 0, 1, "2b6fd6", 0 }, { 6.6, 7.8, 1.4, 0.3, 0, 0, "fff6e0", 0 }, { 7.4, 8.6, 0.6, 0, 0, -0.9, "38a4ff", 0 }, { 1, 8.7, 2.8, -3.6, 0, 0, "1f57ad", 0 }, { 3, 3, 0.8, 0.4, 0.4, -1.2, "ffcf2e", 45 } },
	tienda = { { 8.4, 5.4, 5, 0, -1.8, 0, "fff3dc", 0 }, { 9.4, 1.6, 6.4, 0, 1.8, -0.4, "ff4f7d", 0 }, { 1.8, 1.7, 6.6, -2.8, 1.8, -0.4, "ffffff", 0 }, { 1.8, 1.7, 6.6, 2.8, 1.8, -0.4, "ffffff", 0 }, { 8.4, 1.4, 5, 0, 3.4, 0, "e03a68", 0 }, { 2.6, 3.6, 0.6, -1.8, -2.6, -2.7, "7a4a2a", 0 }, { 3, 2.2, 0.6, 2, -1.6, -2.7, "7fd8ff", 0 } },
	renacer = { { 5, 5, 2, 0, 0, 0, "a640ff", 45 }, { 3.2, 3.2, 2.6, 0, 0, 0, "e6c8ff", 45, "n" }, { 1.6, 6.4, 1.6, -4.2, 0.6, 0, "c88bff", 0 }, { 3, 1.6, 1.6, -4.2, 4, 0, "c88bff", 45 }, { 1.6, 6.4, 1.6, 4.2, -0.6, 0, "c88bff", 0 }, { 3, 1.6, 1.6, 4.2, -4, 0, "c88bff", 45 } },
	mision = { { 7, 8, 1.2, 0, 0, 0.4, "fff0cc", 0 }, { 8.4, 1.6, 2, 0, 4.2, 0, "d99a4a", 0 }, { 8.4, 1.6, 2, 0, -4.2, 0, "d99a4a", 0 }, { 1.4, 3.6, 0.8, 0, 0.8, -0.4, "ff4f4f", 0 }, { 1.4, 1.3, 0.8, 0, -2, -0.4, "ff4f4f", 0 } },
	logro = { { 5.6, 4.6, 4, 0, 2, 0, "ffcf2e", 0 }, { 4, 1.6, 3, 0, -1, 0, "f0b01e", 0 }, { 1.6, 2, 1.6, 0, -2.4, 0, "ffcf2e", 0 }, { 5, 1.6, 4, 0, -4, 0, "7a4a2a", 0 }, { 1.2, 3, 1.2, -3.9, 2.4, 0, "f0b01e", 0 }, { 1.2, 3, 1.2, 3.9, 2.4, 0, "f0b01e", 0 }, { 1.8, 1.8, 0.8, 0, 2.2, -2.1, "fff6c8", 45 } },
	reto = { { 1, 9.4, 1, -3, 0, 0, "f0e6d8", 0 }, { 5.6, 3.8, 0.8, 0.4, 2.6, 0, "ff4f7d", 0 }, { 1.9, 1.9, 0.9, -1.4, 3.6, 0, "ffffff", 0 }, { 1.9, 1.9, 0.9, 0.5, 1.7, 0, "ffffff", 0 }, { 1.4, 1.4, 0.95, 2.4, 3.6, 0, "ffffff", 0 }, { 3, 1, 3, -3, -4.6, 0, "7a4a2a", 0 } },
	estilo = { { 5, 5.6, 2.4, 0, -1.4, 0, "ff6fd0", 0 }, { 2.4, 3.4, 2.4, -3.6, 0.6, 0, "ff6fd0", -35 }, { 2.4, 3.4, 2.4, 3.6, 0.6, 0, "ff6fd0", 35 }, { 2.6, 1.2, 2.6, 0, 1.4, 0, "b03a8a", 0 }, { 2, 2, 1, 0, -1.2, -1.2, "ffcf2e", 45, "n" } },
	ranking = { { 3, 7.4, 3, 0, -0.6, 0, "ffcf2e", 0 }, { 3, 5, 3, -3.1, -1.8, 0, "c9d2e6", 0 }, { 3, 3.6, 3, 3.1, -2.5, 0, "e0914a", 0 }, { 1.8, 1.8, 1.4, 0, 4.6, 0, "fff3a8", 45, "n" } },
	casa = { { 6.6, 5, 5, 0, -2, 0, "fff3dc", 0 }, { 6.4, 2, 5.8, -2, 2.2, 0, "ff8a2a", 40 }, { 6.4, 2, 5.8, 2, 2.2, 0, "ff8a2a", -40 }, { 2, 3.4, 0.6, 0, -2.8, -2.7, "7a4a2a", 0 }, { 1.4, 2.4, 1.4, 2.6, 4, 0.6, "c95a3a", 0 } },
	ajustes = { { 6, 6, 2, 0, 0, 0, "b9b2d6", 0, "c" }, { 2, 9.6, 1.8, 0, 0, 0, "b9b2d6", 0 }, { 2, 9.6, 1.8, 0, 0, 0, "b9b2d6", 60 }, { 2, 9.6, 1.8, 0, 0, 0, "b9b2d6", 120 }, { 2.8, 2.8, 2.4, 0, 0, 0, "4a4170", 0, "c" } },
	moneda = { { 8.6, 8.6, 1.6, 0, 0, 0, "ffcf2e", 0, "c" }, { 6.6, 6.6, 1.9, 0, 0, 0, "f0a81e", 0, "c" }, { 1.6, 4.4, 2.3, 0, 0, 0, "fff0a8", 0 } },
	estrella = { { 4.6, 4.6, 2.4, 0, 0, 0, "ffd83a", 0 }, { 4.6, 4.6, 2.4, 0, 0, 0, "ffd83a", 45 }, { 2.6, 2.6, 3, 0, 0, 0, "fff8cc", 45, "n" }, { 2.9, 3, 1.9, -0.00, 3.30, 0, "ffcf2e", 0 }, { 1.6, 2.4, 1.9, -0.00, 4.60, 0, "ffc01e", 0 }, { 2.9, 3, 1.9, -3.14, 1.02, 0, "ffcf2e", 72 }, { 1.6, 2.4, 1.9, -4.37, 1.42, 0, "ffc01e", 72 }, { 2.9, 3, 1.9, -1.94, -2.67, 0, "ffcf2e", 144 }, { 1.6, 2.4, 1.9, -2.70, -3.72, 0, "ffc01e", 144 }, { 2.9, 3, 1.9, 1.94, -2.67, 0, "ffcf2e", 216 }, { 1.6, 2.4, 1.9, 2.70, -3.72, 0, "ffc01e", 216 }, { 2.9, 3, 1.9, 3.14, 1.02, 0, "ffcf2e", 288 }, { 1.6, 2.4, 1.9, 4.37, 1.42, 0, "ffc01e", 288 } },
}

function C.icono3d(padre: Instance?, nombre: string, tam: number, pos: UDim2, ancla: Vector2?): any
	local v = C.crear("ViewportFrame", { Name = "Icono", BackgroundTransparency = 1, Size = UDim2.fromOffset(tam, tam), Position = pos, AnchorPoint = ancla or Vector2.zero, LightDirection = Vector3.new(0.5, -1, 0.8), Ambient = Color3.fromRGB(165, 160, 180), LightColor = Color3.fromRGB(255, 250, 240) }, nil)
	local m = Instance.new("Model")
	m.Name = "ico_" .. nombre
	for _, d in ICONOS3D[nombre] do
		local cf = CFrame.new(d[4], d[5], d[6]) * CFrame.Angles(0, 0, math.rad(d[8]))
		local p: any = Instance.new("Part")
		p.Anchored = true
		p.Material = if d[9] == "n" then Enum.Material.Neon else Enum.Material.SmoothPlastic
		p.Color = hex(d[7])
		if d[9] == "c" then
			p.Shape = Enum.PartType.Cylinder
			p.Size, p.CFrame = Vector3.new(d[3], d[1], d[2]), cf * CFrame.Angles(0, math.pi / 2, 0)
		else
			p.Size, p.CFrame = Vector3.new(d[1], d[2], d[3]), cf
		end
		p.Parent = m
	end
	m.Parent = v
	local cam = C.crear("Camera", { FieldOfView = 24, CFrame = CFrame.lookAt(Vector3.new(-9, 8, -25), Vector3.zero) }, v)
	v.CurrentCamera = cam
	v.Parent = padre
	return v
end

function C.visor(padre: Instance?, id: string, props: any, oculto: boolean?): any
	local v = C.crear("ViewportFrame", { BackgroundTransparency = 1, LightDirection = Vector3.new(0.6, -1, 0.9), Ambient = Color3.fromRGB(150, 150, 165), LightColor = Color3.fromRGB(255, 250, 240) }, nil)
	for k, x in props do
		v[k] = x
	end
	if oculto then
		v.Ambient, v.LightColor, v.ImageColor3 = Color3.new(), Color3.new(), Color3.new()
	end
	local a = Builder.crear(id, 1, true)
	a.modelo.Parent = v
	local cam = C.crear("Camera", { FieldOfView = 26 }, v)
	local r = math.max(a.altura * 1.06, a.ancho * 0.8)
	local d = r / 2 / math.tan(math.rad(13)) + a.ancho * 0.35
	local centro = Vector3.new(0, a.altura * 0.5, 0)
	-- los animales miran hacia -Z: la cámara va delante y un poco de lado
	cam.CFrame = CFrame.lookAt(centro + Vector3.new(-math.sin(0.55) * d, d * 0.2, -math.cos(0.55) * d), centro)
	v.CurrentCamera = cam
	v.Parent = padre
	return v
end

return C
