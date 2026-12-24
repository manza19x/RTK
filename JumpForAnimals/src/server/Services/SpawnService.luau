--!strict
-- Apariciones, paseo y captura de animales salvajes. El cliente dibuja el modelo; aquí solo hay una pieza invisible.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Economy = require(RS.Shared.Economy)
local Builder = require(RS.Shared.AnimalBuilder)
local Paseo = require(RS.Shared.Paseo)
local Conducta = require(RS.Shared.Conducta)
local Remotes = require(RS.Shared.Remotes)
local AnimalService = require(script.Parent.AnimalService)
local WeatherService = require(script.Parent.WeatherService)
local BiomeService = require(script.Parent.BiomeService)
local SpawnService = {}

type Salvaje = { pieza: BasePart, centro: Vector3, radio: number, espera: number, ancho: number, punto: any }
local azar = Random.new()
local carpeta: Folder
local vivos: { [BasePart]: Salvaje } = {}
SpawnService.vivos = vivos
SpawnService.estampida = 0 -- bioma con estampida activa, 0 = ninguna

-- Busca un sitio donde el cuerpo quepa entero. Si ninguno es perfecto, devuelve el más despejado.
local function sitioLibre(punto: any, centro: Vector3, radio: number, medio: number): (Vector3, number)
	local mejor, hueco = centro, BiomeService.hueco(punto, centro)
	for i = 1, 14 do
		if hueco >= medio then
			break
		end
		local a, r = azar:NextNumber(0, 6.28), math.sqrt(i / 14) * radio
		local q = centro + Vector3.new(math.sin(a) * r, 0, math.cos(a) * r)
		local h = BiomeService.hueco(punto, q)
		if h > hueco then
			mejor, hueco = q, h
		end
	end
	return mejor, hueco
end

-- El camino entero tiene que estar despejado, no solo el destino.
local function caminoLibre(punto: any, de: Vector3, a: Vector3, medio: number): boolean
	local n = math.ceil((a - de).Magnitude / 2)
	for i = 1, n do
		if BiomeService.hueco(punto, de:Lerp(a, i / n)) < medio then
			return false
		end
	end
	return true
end
SpawnService.caminoLibre = caminoLibre

local function aparecer(punto: any): BasePart
	local a = Economy.elegir(punto.bioma, azar:NextNumber(), punto.suerte + WeatherService.suerte() + (if workspace:GetAttribute("Evento") == "eclipse" then 0.7 else 0))
	if SpawnService.estampida == punto.bioma and a.rareza < Config.Estampida.rarezaMin then
		-- reparte entre las rarezas altas con sus propios pesos
		local r = Config.Estampida.rarezaMin
		while r < 8 and azar:NextNumber() < 0.35 do
			r += 1
		end
		a = Economy.PorBioma[punto.bioma][r]
	end
	local mut = Economy.mutar(azar:NextNumber(), WeatherService.mutaciones())
	local clave = Economy.clave(a.id, mut)
	local ancho = Builder.tamano(a.id).X
	local alcance = 9 + ancho * 0.5
	local p = Instance.new("Part")
	p.Name = a.id
	p.Size = Vector3.new(4, 4, 4)
	p.Transparency = 1
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	local sitio = sitioLibre(punto, punto.pos, math.max(0, punto.radio - ancho * 0.25), ancho * 0.36)
	p.CFrame = CFrame.new(sitio + Vector3.new(0, 2, 0))
	p:SetAttribute("Animal", clave)
	p:SetAttribute("Fase", azar:NextNumber(0, Conducta.CICLO))
	Paseo.ir(p, p.Position, p.Position, workspace:GetServerTimeNow(), Config.Paseo.velocidad)
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText = "Atrapar"
	pr.ObjectText = Economy.nombre(clave)
	pr.HoldDuration = 0.25 + a.rareza * 0.12
	pr.MaxActivationDistance = alcance
	pr.RequiresLineOfSight = false
	pr.Parent = p
	pr.Triggered:Connect(function(jugador: Player)
		if vivos[p] and AnimalService.capturar(jugador, clave, p.Position, alcance + 10) then
			vivos[p] = nil
			pr.Enabled = false
			p:SetAttribute("Capturado", jugador.UserId) -- los clientes hacen la animación de captura
			task.delay(0.9, function()
				p:Destroy()
			end)
		end
	end)
	vivos[p] = { pieza = p, centro = punto.pos + Vector3.new(0, 2, 0), punto = punto, radio = math.max(0, punto.radio - ancho * 0.25), espera = 0, ancho = ancho }
	p:AddTag("AnimalSalvaje")
	p.Parent = carpeta
	local nombre = Economy.nombre(clave)
	if a.rareza >= Config.Aparicion.anuncioDesde or mut == "Rainbow" or mut == "Galaxy" then
		Remotes.Aviso:FireAllClients("¡Apareció " .. nombre .. " (" .. Config.Rarezas[a.rareza].nombre .. ") en " .. Config.Biomas[a.bioma].nombre .. "!", "raro")
	end
	return p
end
SpawnService.aparecer = aparecer

-- Un paso de paseo para todos: caminan dentro de su zona y se paran si hay un jugador cerca.
function SpawnService.pasear(ahora: number)
	local ojos = {}
	for _, j in Players:GetPlayers() do
		local r = j.Character and j.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if r then
			table.insert(ojos, r.Position)
		end
	end
	for p, s in vivos do
		local pos, _, k = Paseo.en(p, ahora)
		if not pos then
			continue
		end
		local cerca = math.huge
		for _, o in ojos do
			cerca = math.min(cerca, (o - pos).Magnitude)
		end
		p.CFrame = CFrame.new(pos)
		if cerca < Config.Paseo.cerca + s.ancho * 0.5 then
			if k < 1 then
				Paseo.ir(p, pos, pos, ahora, 1) -- se queda quieto mirando al jugador
			end
			s.espera = ahora + 1.5
		elseif Conducta.avance(p:GetAttribute("Fase") :: number, ahora + 1.5) then
			continue -- está a lo suyo: comer, dormir, volar...
		elseif k >= 1 and ahora >= s.espera and cerca < 600 then
			local a, r = azar:NextNumber(0, 6.28), math.sqrt(azar:NextNumber()) * s.radio
			local meta = s.centro + Vector3.new(math.sin(a) * r, 0, math.cos(a) * r)
			if not caminoLibre(s.punto, pos, meta, math.min(s.ancho * 0.36, BiomeService.hueco(s.punto, pos))) then
				s.espera = ahora + 0.8 -- lo intenta por otro lado
				continue
			end
			Paseo.ir(p, pos, meta, ahora, Config.Paseo.velocidad * (0.8 + s.ancho * 0.03))
			s.espera = ahora + (meta - pos).Magnitude / Config.Paseo.velocidad + azar:NextNumber(Config.Paseo.pausa[1], Config.Paseo.pausa[2])
		end
	end
end

-- Bioma más alto al que puede llegar algún jugador, o uno por debajo.
local function biomaDeEstampida(): number
	local max = 1
	for _, j in Players:GetPlayers() do
		local t = j:GetAttribute("Techo")
		for b, B in Config.Biomas do
			if type(t) == "number" and t > B.y + 5 then
				max = math.max(max, b)
			end
		end
	end
	return azar:NextInteger(math.max(1, max - 1), max)
end

function SpawnService.iniciar(puntos: { any })
	carpeta = Instance.new("Folder")
	carpeta.Name = "Salvajes"
	carpeta.Parent = workspace
	local r, d = Config.Aparicion.reaparece, Config.Aparicion.dura
	for _, punto in puntos do
		task.spawn(function()
			task.wait(azar:NextNumber(0, 3))
			while true do
				local p = aparecer(punto)
				local fin = os.clock() + azar:NextNumber(d[1], d[2])
				while vivos[p] and os.clock() < fin do
					task.wait(0.5)
				end
				if vivos[p] then
					vivos[p] = nil
					p:Destroy()
				end
				local estampida = SpawnService.estampida == punto.bioma
				task.wait(if estampida then 1 else azar:NextNumber(r[1], r[2]))
			end
		end)
	end
	task.spawn(function()
		while true do
			SpawnService.pasear(workspace:GetServerTimeNow())
			task.wait(0.4)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(azar:NextNumber(Config.Estampida.cada[1], Config.Estampida.cada[2]))
			SpawnService.empezarEstampida(biomaDeEstampida())
			task.wait(Config.Estampida.dura)
			SpawnService.estampida = 0
			workspace:SetAttribute("Estampida", nil)
		end
	end)
end

function SpawnService.empezarEstampida(b: number)
	SpawnService.estampida = b
	workspace:SetAttribute("Estampida", b)
	Remotes.Aviso:FireAllClients("¡Estampida en " .. Config.Biomas[b].nombre .. "! Solo animales Epic o mejores", "raro")
	-- los que había se marchan para dejar sitio
	for p in table.clone(vivos) do
		local a = Economy.leer(p:GetAttribute("Animal"))
		if a and a.bioma == b and a.rareza < Config.Estampida.rarezaMin then
			vivos[p] = nil
			p:Destroy()
		end
	end
end

return SpawnService
