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
