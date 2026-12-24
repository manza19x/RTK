--!strict
-- Presentación breve (3,4 s) para capturas muy raras: la cámara rodea al animal sobre un escenario de luz.
-- Se puede saltar tocando la pantalla y desactivar en Ajustes.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Builder = require(RS.Shared.AnimalBuilder)
local Economy = require(RS.Shared.Economy)
local C = require(script.Parent.Componentes)
local Sonidos = require(script.Parent.Sonidos)
local Calidad = require(script.Parent.Calidad)
local Cine = { activo = true, enCurso = false }

function Cine.merece(clave: string): boolean
	local a, m = Economy.leer(clave)
	return Cine.activo and a ~= nil and (a.rareza >= Config.Cinematica.rarezaMin or (m ~= nil and m.orden >= 3))
end

function Cine.mostrar(clave: string, gui: Instance, alAcabar: () -> ())
	if Cine.enCurso then
		return
	end
	Cine.enCurso = true
	local a, m = Economy.leer(clave)
	assert(a, "animal desconocido")
	local r = Config.Rarezas[a.rareza]
	local color = if m then m.color else r.color
	local cam = workspace.CurrentCamera
	local antesTipo, antesCF, antesFOV = cam.CameraType, cam.CFrame, cam.FieldOfView
	-- escenario lejos del mapa, para que nada tape al animal
	local centro = Vector3.new(0, 6000, 0)
	local v = Builder.crear(clave, 1)
	local escena = Instance.new("Model")
	v.modelo.Parent = escena
	local radio = math.max(v.ancho, v.altura) * 0.5
	local function pieza(tam: Vector3, cf: CFrame, c: Color3, transp: number, forma: Enum.PartType?): Part
		local p = Instance.new("Part")
		p.Size, p.CFrame, p.Color, p.Transparency = tam, cf, c, transp
		p.Material = Enum.Material.Neon
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		if forma then
			p.Shape = forma
		end
		p.Parent = escena
		return p
	end
	local tumbado = CFrame.Angles(0, 0, math.pi / 2)
	pieza(Vector3.new(1, radio * 3.4, radio * 3.4), CFrame.new(centro - Vector3.new(0, 0.6, 0)) * tumbado, color:Lerp(Color3.new(), 0.55), 0, Enum.PartType.Cylinder)
	pieza(Vector3.new(0.8, radio * 3.7, radio * 3.7), CFrame.new(centro - Vector3.new(0, 0.9, 0)) * tumbado, color, 0, Enum.PartType.Cylinder)
	local rayos = {}
	for i = 1, 14 do
		table.insert(rayos, pieza(Vector3.new(radio * 0.28, radio * 9, 0.4), CFrame.new(), color:Lerp(Color3.new(1, 1, 1), (i % 2) * 0.4), 0.72))
	end
	local fondo = pieza(Vector3.new(radio * 40, radio * 40, 1), CFrame.new(), color:Lerp(Color3.fromHex("120d20"), 0.82), 0)
	fondo.Material = Enum.Material.SmoothPlastic
	escena.Parent = workspace

	local capa = C.crear("TextButton", { Name = "Cine", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 20 }, gui)
	for s = 0, 1 do
		C.marco(capa, { Size = UDim2.fromScale(1, 0.11), Position = UDim2.fromScale(0, if s == 0 then 0 else 0.89), BackgroundColor3 = Color3.new(), ZIndex = 21 })
	end
	local nombre = C.texto(capa, { Size = UDim2.new(1, 0, 0, 70), Position = UDim2.fromScale(0, 0.68), Text = Economy.nombre(clave), TextSize = 58, ZIndex = 22 })
	local rareza = C.texto(capa, { Size = UDim2.new(1, 0, 0, 44), Position = UDim2.new(0, 0, 0.68, 68), Text = r.nombre, TextSize = 36, TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.2), ZIndex = 22 })
	nombre.TextTransparency, rareza.TextTransparency = 1, 1
	C.texto(capa, { Size = UDim2.new(1, -20, 0, 24), Position = UDim2.fromScale(0, 0.93), Text = "Toca para saltar", TextSize = 18, ZIndex = 22 })
	local saltar = false
	capa.Activated:Connect(function()
		saltar = true
	end)
	local tecla = UserInputService.InputBegan:Connect(function(i: InputObject)
		if i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.ButtonA or i.KeyCode == Enum.KeyCode.ButtonB then
			saltar = true
		end
	end)
	Sonidos.tocar("record", 0.8)
	Calidad.fijo = antesCF.Position
	cam.CameraType = Enum.CameraType.Scriptable
	local t0, dicho = os.clock(), false
	local bucle: RBXScriptConnection
	local function acabar()
		bucle:Disconnect()
		tecla:Disconnect()
		escena:Destroy()
		capa:Destroy()
		cam.CameraType, cam.CFrame, cam.FieldOfView = antesTipo, antesCF, antesFOV
		Calidad.fijo = nil
		Cine.enCurso = false
		alAcabar()
	end
	bucle = RunService.RenderStepped:Connect(function()
		local t = os.clock()
		local k = (t - t0) / Config.Cinematica.dura
		if k >= 1 or saltar then
			acabar()
			return
		end
		local cae = math.max(0, 1 - k / 0.14)
		v.origen = CFrame.new(centro + Vector3.new(0, cae * cae * radio * 5, 0))
		v.atento = if k > 0.3 then 1 else 0
		local partes, cfs = {}, {}
		Builder.animar(v, t, partes, cfs)
		workspace:BulkMoveTo(partes, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		Builder.colorear(v, t)
		local s = k * k * (3 - 2 * k)
		local ang = -0.9 + s * 1.5
		local d = radio * (5.4 - s * 1.6)
		local mira = centro + Vector3.new(0, v.altura * 0.48, 0)
		local pos = mira + Vector3.new(math.sin(ang) * d, v.altura * (0.05 + s * 0.22), -math.cos(ang) * d)
		cam.CFrame = CFrame.lookAt(pos, mira - Vector3.new(0, v.altura * 0.1, 0))
		cam.FieldOfView = 52
		local detras = CFrame.lookAt(mira - (pos - mira).Unit * radio * 3, pos)
		for i, p in rayos do
			p.CFrame = detras * CFrame.Angles(0, 0, i / #rayos * math.pi * 2 + t * 0.35) * CFrame.new(0, radio * 5, 0)
		end
		fondo.CFrame = detras * CFrame.new(0, 0, radio * 3)
		if not dicho and k > 0.2 then
			dicho = true
			for _, l in { nombre, rareza } do
				TweenService:Create(l, TweenInfo.new(0.35), { TextTransparency = 0 }):Play()
			end
		end
	end)
end

-- Descubrir un bioma: vuelta corta de cámara alrededor de la isla con su nombre.
function Cine.bioma(b: number, centro: Vector3, estrellas: number, gui: Instance, alAcabar: () -> ())
	if Cine.enCurso or not Cine.activo then
		alAcabar()
		return
	end
	Cine.enCurso = true
	local B = Config.Biomas[b]
	local cam = workspace.CurrentCamera
	local antesTipo, antesCF, antesFOV = cam.CameraType, cam.CFrame, cam.FieldOfView
	local capa = C.crear("TextButton", { Name = "Cine", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 20 }, gui)
	for s = 0, 1 do
		C.marco(capa, { Size = UDim2.fromScale(1, 0.12), Position = UDim2.fromScale(0, if s == 0 then 0 else 0.88), BackgroundColor3 = Color3.new(), ZIndex = 21 })
	end
	C.texto(capa, { Size = UDim2.new(1, 0, 0, 34), Position = UDim2.new(0, 0, 0.62, -34), Text = "Nuevo bioma descubierto", TextSize = 28, ZIndex = 22 })
	C.texto(capa, { Size = UDim2.new(1, 0, 0, 76), Position = UDim2.fromScale(0, 0.62), Text = B.nombre, TextSize = 66, TextColor3 = B.color:Lerp(Color3.new(1, 1, 1), 0.4), ZIndex = 22 })
	C.texto(capa, { Size = UDim2.new(1, 0, 0, 34), Position = UDim2.new(0, 0, 0.62, 78), Text = "+" .. estrellas .. " estrellas", TextSize = 28, TextColor3 = C.Amarillo, ZIndex = 22 })
	local saltar = false
	capa.Activated:Connect(function()
		saltar = true
	end)
	Sonidos.tocar("record", 0.7)
	cam.CameraType = Enum.CameraType.Scriptable
	local t0 = os.clock()
	local bucle: RBXScriptConnection
	bucle = RunService.RenderStepped:Connect(function()
		local k = (os.clock() - t0) / 3.6
		if k >= 1 or saltar then
			bucle:Disconnect()
			capa:Destroy()
			cam.CameraType, cam.CFrame, cam.FieldOfView = antesTipo, antesCF, antesFOV
			Cine.enCurso = false
			alAcabar()
			return
		end
		local s = k * k * (3 - 2 * k)
		local a = b + s * 1.7
		local d = B.radio * (1.75 - s * 0.35)
		cam.CFrame = CFrame.lookAt(centro + Vector3.new(math.sin(a) * d, B.radio * (0.75 - s * 0.25), math.cos(a) * d), centro + Vector3.new(0, 6, 0))
		cam.FieldOfView = 60
	end)
end

return Cine
