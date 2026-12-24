--!strict
-- Ambiente continuo según la altura (luz, niebla, brillo, color, partículas), clima del servidor,
-- carteles de bases, títulos de jugadores, tableros y señal del próximo destino.
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Format = require(RS.Shared.Format)
local HeightMap = require(RS.Shared.HeightMap)
local C = require(script.Parent.Componentes)
local Calidad = require(script.Parent.Calidad)
local World = { efectos = true }
local jugador = Players.LocalPlayer
World.alCambiar = function(_b: number) end
World.noche = 0 -- 0 = de día, 1 = de noche
function World.suelo(b: number): number
	return Config.Biomas[b].y
end
-- Hora del ciclo según el reloj del servidor. Devuelve (hora de 0 a 24, cuánto es de noche).
function World.ciclo(t: number): (number, number)
	local f = t % Config.Dia.dura / Config.Dia.dura
	local dia = 1 - Config.Dia.noche
	local hora = if f < dia then 6.4 + f / dia * 11.4 else (17.8 + (f - dia) / Config.Dia.noche * 12.6) % 24
	-- anochece y amanece poco a poco
	local n = if f < dia then math.max(0, 1 - f / 0.05) * 0.5 + math.max(0, 1 - (dia - f) / 0.05) * 0.5 else math.min(1, 0.5 + math.min(f - dia, 1 - f) / 0.05 * 0.5)
	return hora, n
end

-- luz = hora del día, bri = Brightness, exp = exposición, den/haze = niebla, sat/con = color, blo = resplandor, vel = partículas
local AMBIENTE = {
	{ luz = 13.6, bri = 2.7, exp = 0.05, den = 0.2, haze = 0.7, sat = 0.18, con = 0.08, blo = 0.35, vel = -1.2, amb = 0.5 },
	{ luz = 14.6, bri = 2.4, exp = 0, den = 0.27, haze = 1.3, sat = 0.2, con = 0.1, blo = 0.4, vel = 1, amb = 0.44 },
	{ luz = 16.4, bri = 2.9, exp = 0.08, den = 0.25, haze = 1.6, sat = 0.14, con = 0.12, blo = 0.4, vel = 3, amb = 0.5 },
	{ luz = 11, bri = 2.3, exp = 0.02, den = 0.25, haze = 1, sat = 0.1, con = 0.07, blo = 0.5, vel = -7, amb = 0.56 },
	{ luz = 17.2, bri = 2.5, exp = 0.08, den = 0.2, haze = 1.2, sat = 0.18, con = 0.06, blo = 0.55, vel = 2, amb = 0.58 },
	{ luz = 18.1, bri = 1.7, exp = 0.12, den = 0.34, haze = 2.4, sat = 0.22, con = 0.16, blo = 0.9, vel = 8, amb = 0.4 },
	{ luz = 0, bri = 1.6, exp = 0.3, den = 0.14, haze = 0.4, sat = 0.26, con = 0.14, blo = 1, vel = 0.6, amb = 0.46 },
	{ luz = 0.5, bri = 1.5, exp = 0.34, den = 0.28, haze = 1.4, sat = 0.3, con = 0.18, blo = 1.1, vel = 4, amb = 0.44 },
}

-- Cada evento especial cambia la luz de todo el mapa: brillo, exposición y tinte.
local LUZ_EVENTO: { [string]: { bri: number, exp: number, tinte: Color3, fuerza: number, hora: number? } } = {
	meteoritos = { bri = 0.75, exp = -0.05, tinte = Color3.fromHex("ff9b5a"), fuerza = 0.35 },
	eclipse = { bri = 0.3, exp = -0.12, tinte = Color3.fromHex("ffb86a"), fuerza = 0.4 },
	cristales = { bri = 0.9, exp = 0.02, tinte = Color3.fromHex("9fefff"), fuerza = 0.35 },
	aurora = { bri = 0.45, exp = 0.02, tinte = Color3.fromHex("8dffd8"), fuerza = 0.35 },
	reliquias = { bri = 1, exp = 0.02, tinte = Color3.fromHex("fff0b0"), fuerza = 0.2 },
	expedicion = { bri = 0.95, exp = 0, tinte = Color3.fromHex("ffd9b0"), fuerza = 0.2 },
	gigantes = { bri = 0.85, exp = 0, tinte = Color3.fromHex("ffc0c0"), fuerza = 0.25 },
}

local function crear(clase: string, padre: Instance): any
	local i = Instance.new(clase :: any)
	i.Parent = padre
	return i
end

local function tableros(json: string)
	local ok, datos = pcall(HttpService.JSONDecode, HttpService, json)
	if not ok or type(datos) ~= "table" then
		return
	end
	World.clasificacion = datos
	for _, b in CollectionService:GetTagged("Tablero") do
		local t = b:GetAttribute("Tabla") :: string
		local g: any = b:FindFirstChildOfClass("SurfaceGui")
		if g then
			g:ClearAllChildren()
		else
			g = C.crear("SurfaceGui", { Face = Enum.NormalId.Front, CanvasSize = Vector2.new(480, 656), LightInfluence = 0 }, b)
		end
		C.texto(g, { Size = UDim2.new(1, 0, 0, 80), Position = UDim2.fromOffset(0, 10), Text = World.TABLAS[t], TextSize = 46, TextColor3 = C.Amarillo })
		for i, x in datos[t] or {} do
			if i <= 10 then
				local f = C.marco(g, { Size = UDim2.fromOffset(448, 48), Position = UDim2.fromOffset(16, 96 + (i - 1) * 55), BackgroundColor3 = if i == 1 then Color3.fromHex("b8860b") elseif i <= 3 then C.Gris else C.Panel2 }, 12)
				C.texto(f, { Size = UDim2.new(0.62, 0, 1, 0), Position = UDim2.fromOffset(12, 0), Text = i .. ". " .. tostring(x.n), TextSize = 27, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false })
				C.texto(f, { Size = UDim2.new(0.36, 0, 1, 0), Position = UDim2.fromScale(0.62, 0), Text = World.valor(t, x.v), TextSize = 27, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C.Verde })
			end
		end
	end
end
World.clasificacion = {} :: any
World.TABLAS = { record = "Más altura", ingresos = "Más dinero", indice = "Más animales" }
function World.valor(t: string, v: number): string
	return if t == "ingresos" then "$" .. Format.corto(v) .. "/s" elseif t == "record" then Format.miles(v) else tostring(math.floor(v)) .. "/64"
end

-- Título flotando sobre cada jugador.
local function titulos()
	for _, j in Players:GetPlayers() do
		local cabeza = j.Character and j.Character:FindFirstChild("Head")
		local t = j:GetAttribute("Titulo")
		if cabeza then
			local g: any = cabeza:FindFirstChild("Titulo")
			if type(t) == "string" and t ~= "" then
				if not g then
					g = C.crear("BillboardGui", { Name = "Titulo", Size = UDim2.fromOffset(260, 30), StudsOffsetWorldSpace = Vector3.new(0, 3, 0), MaxDistance = 90, LightInfluence = 0, Adornee = cabeza }, cabeza)
					local l = C.texto(g, { Name = "T", Size = UDim2.fromScale(1, 1), TextSize = 22 })
					C.crear("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromHex("ff9b1a")), ColorSequenceKeypoint.new(0.5, Color3.fromHex("fffbe0")), ColorSequenceKeypoint.new(1, Color3.fromHex("ff9b1a")) }) }, l)
				end
				if g.T.Text ~= t then
					g.T.Text = t
				end
			elseif g then
				g:Destroy()
			end
		end
	end
end

-- Tablón del campamento: evento en curso o lista de los que pueden salir.
local function tablon()
	for _, b in CollectionService:GetTagged("TablonEvento") do
		local g: any = b:FindFirstChildOfClass("SurfaceGui")
		if not g then
			g = C.crear("SurfaceGui", { Face = Enum.NormalId.Front, CanvasSize = Vector2.new(780, 480), LightInfluence = 0 }, b)
			C.texto(g, { Name = "T", Size = UDim2.new(1, -30, 0, 110), Position = UDim2.fromOffset(15, 20), TextSize = 66, TextColor3 = C.Amarillo })
			C.texto(g, { Name = "D", Size = UDim2.new(1, -40, 1, -160), Position = UDim2.fromOffset(20, 140), TextSize = 42 })
		end
		local titulo, detalle = "Eventos especiales", "Sale uno cada 8 a 11 minutos.\n¡Únete con los demás para superarlo!"
		for _, e in Config.Eventos.lista do
			if e.id == workspace:GetAttribute("Evento") then
				titulo = e.nombre
				detalle = tostring(workspace:GetAttribute("EventoObjetivo") or e.objetivo) .. "\nEquipo: " .. tostring(workspace:GetAttribute("EventoN") or 0) .. "/" .. tostring(workspace:GetAttribute("EventoMeta") or 0) .. "\nPremio: " .. e.estrellas .. " estrellas"
			end
		end
		if g.T.Text ~= titulo then
			g.T.Text = titulo
		end
		if g.D.Text ~= detalle then
			g.D.Text = detalle
		end
	end
end

function World.iniciar()
	local atm = crear("Atmosphere", Lighting)
	atm.Offset = 0.2
	local bloom = crear("BloomEffect", Lighting)
	bloom.Size, bloom.Threshold = 26, 1.35
	local color = crear("ColorCorrectionEffect", Lighting)
	local rayos = crear("SunRaysEffect", Lighting)
	rayos.Intensity, rayos.Spread = 0.07, 0.6
	Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale = 0.6, 0.6
	Lighting.ShadowSoftness = 0.35

	local caja = Instance.new("Part")
	caja.Name = "Ambiente"
	caja.Size = Vector3.new(90, 50, 90)
	caja.Transparency = 1
	caja.Anchored, caja.CanCollide, caja.CanQuery, caja.CanTouch = true, false, false, false
	caja.Parent = workspace
	local polvo = crear("ParticleEmitter", caja)
	polvo.Lifetime = NumberRange.new(4, 7)
	polvo.Rate = 26
	polvo.LightEmission = 0.6
	polvo.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.55), NumberSequenceKeypoint.new(1, 0) })
	-- lluvia, estrellas o destellos del clima
	local lluvia = crear("ParticleEmitter", caja)
	lluvia.Enabled = false
	lluvia.Lifetime = NumberRange.new(1, 1.6)
	lluvia.EmissionDirection = Enum.NormalId.Bottom
	lluvia.LightEmission = 1
	lluvia.Rate = 120
	lluvia.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0.1) })

	-- cartel del siguiente bioma, visible desde cualquier distancia
	local ancla = Instance.new("Part")
	ancla.Size = Vector3.new(1, 1, 1)
	ancla.Transparency = 1
	ancla.Anchored, ancla.CanCollide, ancla.CanQuery, ancla.CanTouch = true, false, false, false
	ancla.Parent = workspace
	local g = C.crear("BillboardGui", { Size = UDim2.fromOffset(260, 74), AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 1400, Adornee = ancla }, ancla)
	local meta = C.texto(g, { Size = UDim2.new(1, 0, 0, 30), TextSize = 24 })
	local falta = C.texto(g, { Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 28), TextSize = 17 })
	C.marco(g, { Size = UDim2.fromOffset(14, 14), Position = UDim2.new(0.5, -7, 0, 54), Rotation = 45, BackgroundColor3 = C.Amarillo }, 3, 2)

	local actual, ultimaY, cuenta = 0, -1e9, 0
	local evento, mezclaEv, vistoCalidad = nil :: any, 0, -1 -- mezclaEv: de 0 a 1, para que la luz del evento entre y salga suave
	local tinte = Color3.new(1, 1, 1)
	local function mezclar(y: number)
		-- entre dos biomas se mezclan sus ambientes según la altura
		local B = Config.Biomas
		local i = 1
		while i < 7 and y > B[i + 1].y - 20 do
			i += 1
		end
		if y > B[8].y - 20 then
			i = 8
		end
		local j = math.min(8, i + 1)
		local k = if i == 8 then 0 else math.clamp(((y - B[i].y) / (B[j].y - 20 - B[i].y) - 0.45) / 0.55, 0, 1)
		k = k * k * (3 - 2 * k)
		local a, b = AMBIENTE[i], AMBIENTE[j]
		local function m(c: string): number
			return (a :: any)[c] + ((b :: any)[c] - (a :: any)[c]) * k
		end
		local cielo, brillo, tono = B[i].cielo:Lerp(B[j].cielo, k), B[i].brillo:Lerp(B[j].brillo, k), B[i].color:Lerp(B[j].color, k)
		-- la hora pasa por la noche hacia delante, nunca al revés
		local h1, h2 = a.luz, if b.luz < a.luz - 6 then b.luz + 24 else b.luz
		local hora = (h1 + (h2 - h1) * k) % 24
		-- ciclo de día y noche en los biomas de abajo; del Volcán hacia arriba cada uno tiene su propio cielo
		local peso = if i <= 4 then 1 elseif i == 5 then 1 - k else 0
		local reloj, n = World.ciclo(workspace:GetServerTimeNow())
		n *= peso
		World.noche = n
		if peso == 1 then
			hora = reloj
		elseif peso > 0 then
			hora = (reloj + ((hora - reloj + 12) % 24 - 12) * (1 - peso)) % 24
		end
		Lighting.ClockTime = hora
		cielo = cielo:Lerp(Color3.fromHex("1c2a5e"), n * 0.72)
		Lighting.Brightness = m("bri") * (1 - n * 0.45)
		Lighting.ExposureCompensation = m("exp")
		local gris = m("amb") * (1 - n * 0.22)
		Lighting.Ambient = Color3.new(gris, gris, gris * 1.08):Lerp(cielo, 0.28)
		Lighting.OutdoorAmbient = Color3.new(gris, gris, gris * 1.08):Lerp(cielo, 0.38)
		Lighting.ColorShift_Top = brillo:Lerp(Color3.new(), 0.8)
		atm.Color, atm.Decay = cielo, cielo:Lerp(tono, 0.5)
		atm.Density, atm.Haze, atm.Glare = m("den"), m("haze"), 0.1
		bloom.Intensity = m("blo")
		color.Saturation, color.Contrast = m("sat"), m("con")
		color.TintColor = Color3.new(1, 1, 1):Lerp(cielo, 0.07):Lerp(tinte, 0.12)
		if evento then
			Lighting.Brightness *= 1 + (evento.bri - 1) * mezclaEv
			Lighting.ExposureCompensation += evento.exp * mezclaEv
			local sombra = 1 + (evento.bri - 1) * 0.55 * mezclaEv
			local am, om = Lighting.Ambient, Lighting.OutdoorAmbient
			Lighting.Ambient = Color3.new(am.R * sombra, am.G * sombra, am.B * sombra)
			Lighting.OutdoorAmbient = Color3.new(om.R * sombra, om.G * sombra, om.B * sombra)
			atm.Color = atm.Color:Lerp(evento.tinte:Lerp(Color3.new(), 1 - evento.bri), 0.5 * mezclaEv)
			color.TintColor = color.TintColor:Lerp(evento.tinte, evento.fuerza * mezclaEv)
		end
		polvo.Color = ColorSequence.new(brillo, Color3.new(1, 1, 1))
		local v = m("vel")
		polvo.Speed = NumberRange.new(math.abs(v) * 0.6, math.abs(v) + 0.5)
		polvo.EmissionDirection = if v < 0 then Enum.NormalId.Bottom else Enum.NormalId.Top
	end

	RunService.RenderStepped:Connect(function(dt)
		cuenta += 1
		local id = workspace:GetAttribute("Evento") :: string?
		local quiere = id and LUZ_EVENTO[id]
		if quiere and (evento == nil or evento == quiere) then
			evento = quiere
			if mezclaEv < 1 then
				mezclaEv = math.min(1, mezclaEv + dt / 2.5)
				ultimaY = -1e9
			end
		elseif evento then
			mezclaEv = math.max(0, mezclaEv - dt / 2.5)
			ultimaY = -1e9
			if mezclaEv == 0 then
				evento = nil
			end
		end
		if vistoCalidad ~= Calidad.cambios then
			vistoCalidad = Calidad.cambios
			bloom.Enabled = Calidad.nivel ~= "baja"
			rayos.Enabled = Calidad.nivel == "alta"
			polvo.Rate = 26 * Calidad.v.particulas
			lluvia.Rate = 120 * Calidad.v.particulas
		end
		if cuenta % 2 == 0 then
			-- los títulos brillan con un reflejo que los recorre
			local paso = os.clock() * 0.7 % 1 * 2.4 - 1.2
			for _, j in Players:GetPlayers() do
				local cabeza = j.Character and j.Character:FindFirstChild("Head")
				local rotulo: any = cabeza and cabeza:FindFirstChild("Titulo")
				local brillo = rotulo and rotulo.T:FindFirstChildOfClass("UIGradient")
				if brillo then
					brillo.Offset = Vector2.new(paso, 0)
				end
			end
		end
		local pos = Calidad.ojo()
		caja.CFrame = CFrame.new(pos)
		if cuenta % 3 == 0 and (math.abs(pos.Y - ultimaY) > 0.5 or cuenta % 30 == 0) then
			ultimaY = pos.Y
			mezclar(pos.Y - 8)
		end
		local b = HeightMap.biomaEn(pos.Y - 8)
		if b ~= actual then
			actual = b
			World.alCambiar(b)
		end
	end)

	task.spawn(function()
		local datos = RS:WaitForChild("Clasificacion") :: StringValue
		datos:GetPropertyChangedSignal("Value"):Connect(function()
			tableros(datos.Value)
		end)
		tableros(datos.Value)
		while true do
			titulos()
			tablon()
			polvo.Enabled = World.efectos
			-- clima
			local id = workspace:GetAttribute("Clima")
			local c = nil
			for _, x in Config.Clima.tipos do
				if x.id == id then
					c = x
				end
			end
			lluvia.Enabled = World.efectos and c ~= nil and c.id ~= "sol"
			local nuevo = if c then c.color else Color3.new(1, 1, 1)
			if nuevo ~= tinte then
				tinte = nuevo
				ultimaY = -1e9
			end
			if c then
				lluvia.Color = ColorSequence.new(c.color, Color3.new(1, 1, 1))
				lluvia.Speed = if c.id == "viento" then NumberRange.new(14, 22) else NumberRange.new(34, 46)
			end
			-- próximo destino
			local raiz = jugador.Character and jugador.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local y = raiz and raiz.Position.Y - 3 or 0
			local s = math.min(8, HeightMap.biomaEn(y) + 1)
			local B = Config.Biomas[s]
			local ang = s * 2.1
			ancla.CFrame = CFrame.new(math.sin(ang) * 42, B.y + 6, math.cos(ang) * 42)
			local techo = jugador:GetAttribute("Techo")
			local llega = type(techo) == "number" and techo >= B.y + 5
			g.Enabled = HeightMap.biomaEn(y) < 8
			meta.Text = B.nombre
			meta.TextColor3 = B.color:Lerp(C.Blanco, 0.4)
			falta.Text = if llega then "¡Ya llegas! Faltan " .. Format.miles(math.max(0, B.altura - HeightMap.aMarcador(y))) else "Mejora tu salto: " .. Format.miles(B.altura) .. " studs"
			falta.TextColor3 = if llega then C.Verde else C.Amarillo
			task.wait(0.5)
		end
	end)
end

return World
