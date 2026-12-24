--!strict
-- Eventos especiales cooperativos: meteoritos, eclipse, cristales, aurora y gigantes.
-- El estado va en atributos de Workspace (Evento, EventoFin, EventoN, EventoMeta) y cada jugador lleva su aporte.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Economy = require(RS.Shared.Economy)
local Builder = require(RS.Shared.AnimalBuilder)
local Remotes = require(RS.Shared.Remotes)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local InventoryService = require(script.Parent.InventoryService)
local CosmeticService = require(script.Parent.CosmeticService)
local ExplorationService = require(script.Parent.ExplorationService)
local EventService = {}

EventService.alPremiar = function(_j: Player) end
EventService.actual = nil :: any
local azar = Random.new()
local n, meta = 0, 0
local aportes: { [Player]: number } = {}
local ultimo: { [Player]: number } = {}
local carpeta: Folder

local porId = {}
for _, e in Config.Eventos.lista do
	porId[e.id] = e
end
EventService.porId = porId

local function pieza(nombre: string, tam: Vector3, pos: Vector3): Part
	local p = Instance.new("Part")
	p.Name = nombre
	p.Size = tam
	p.CFrame = CFrame.new(pos)
	p.Transparency = 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p:SetAttribute("T0", workspace:GetServerTimeNow())
	p:AddTag("ObjetoEvento") -- el cliente lo dibuja y lo anima
	p.Parent = carpeta
	return p
end

local function jugadorDe(t: BasePart): Player?
	local m = t:FindFirstAncestorOfClass("Model")
	return m and Players:GetPlayerFromCharacter(m) or nil
end

function EventService.sumar(j: Player, k: number)
	if not EventService.actual or not DataService.get(j) then
		return
	end
	aportes[j] = (aportes[j] or 0) + k
	n = math.min(meta, n + k)
	workspace:SetAttribute("EventoN", n)
	j:SetAttribute("Aporte", aportes[j])
end

local function anillo(r1: number, r2: number): Vector3
	local pos = Vector3.zero
	for _ = 1, 12 do
		local a, r = azar:NextNumber(0, 6.28), azar:NextNumber(r1, r2)
		pos = Vector3.new(math.sin(a) * r, 0, math.cos(a) * r)
		-- fuera de los edificios: hay uno en el centro de cada sector, a 80 studs de la fuente
		local paso = math.pi * 2 / Config.Bases.cantidad
		local s = (math.floor(a / paso) + 0.5) * paso
		if (pos - Vector3.new(math.sin(s) * 80, 0, math.cos(s) * 80)).Magnitude > 24 then
			break
		end
	end
	return pos
end

-- ---------- objetos de cada evento. Todos salen en la Pradera para que cualquiera pueda participar.
local crear: { [string]: () -> () } = {}
local function conBoton(p: Part, texto: string, objeto: string, seg: number, alcance: number, f: (Player) -> ())
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText, pr.ObjectText = texto, objeto
	pr.HoldDuration, pr.MaxActivationDistance, pr.RequiresLineOfSight = seg, alcance, false
	pr.Parent = p
	pr.Triggered:Connect(function(j: Player)
		local r = j.Character and j.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if r and p.Parent and EventService.actual and (r.Position - p.Position).Magnitude < alcance + 14 then
			f(j)
		end
	end)
end

local function alTocar(p: Part, f: (Player) -> ())
	p.CanTouch = true
	p.Touched:Connect(function(t: BasePart)
		local j = jugadorDe(t)
		if j and p.Parent and EventService.actual then
			p.CanTouch = false
			f(j)
		end
	end)
end

function crear.meteoritos()
	local p = pieza("Meteorito", Vector3.new(7, 7, 7), anillo(46, 118) + Vector3.new(0, 3, 0))
	conBoton(p, "Romper", "Meteorito", 0.7, 14, function(j)
		p:Destroy()
		EventService.sumar(j, 1)
	end)
end
function crear.cristales()
	-- a distintas alturas: hay para saltos cortos y para saltos largos
	local p = pieza("Cristal", Vector3.new(8, 10, 8), anillo(12, 110) + Vector3.new(0, azar:NextNumber(6, 60), 0))
	alTocar(p, function(j)
		p:Destroy()
		EventService.sumar(j, 1)
	end)
end
function crear.aurora()
	local p = pieza("Anillo", Vector3.new(18, 6, 18), anillo(10, 100) + Vector3.new(0, azar:NextNumber(12, 70), 0))
	alTocar(p, function(j)
		p:Destroy()
		EventService.sumar(j, 1)
	end)
end
function crear.gigantes()
	if carpeta:FindFirstChild("Gigante") then
		return -- uno cada vez: es el jefe del evento
	end
	local lista = Economy.PorBioma[1]
	local a = lista[azar:NextInteger(1, #lista)]
	local ancho = Builder.tamano(a.id).X * 3.6
	-- en medio de un camino, que es donde cabe
	local g = azar:NextInteger(0, Config.Bases.cantidad - 1) * math.pi * 2 / Config.Bases.cantidad
	local p = pieza("Gigante", Vector3.new(6, 6, 6), Vector3.new(math.sin(g) * 88, 3, math.cos(g) * 88))
	p:SetAttribute("Animal", a.id)
	EventService.gigante = a.id
	conBoton(p, "Calmar", a.nombre .. " gigante", 0.5, 12 + ancho * 0.5, function(j)
		if os.clock() - (ultimo[j] or 0) < 0.45 then
			return
		end
		ultimo[j] = os.clock()
		EventService.sumar(j, 1)
	end)
end
-- Reliquias: en islas a las que alguien del servidor puede llegar con su salto.
local function techoDeAlguien(menor: boolean): number
	local t = nil
	for _, j in Players:GetPlayers() do
		local x = j:GetAttribute("Techo")
		if type(x) == "number" and (t == nil or (menor and x < t) or (not menor and azar:NextNumber() < 0.5)) then
			t = x
		end
	end
	return t or 30
end
function crear.reliquias()
	local lista = { anillo(50, 120) }
	local techo = techoDeAlguien(false)
	for _, s in ExplorationService.sitios do
		if s.pos.Y < techo - 6 and s.r >= 5 and not s.cueva then
			table.insert(lista, s.pos + Vector3.new(0, 0, s.r * 0.45))
		end
	end
	local p = pieza("Reliquia", Vector3.new(4, 4, 4), lista[azar:NextInteger(1, #lista)] + Vector3.new(0, 2, 0))
	conBoton(p, "Desenterrar", "Reliquia", 0.8, 12, function(j)
		p:Destroy()
		EventService.sumar(j, 1)
	end)
end

-- Expedición: tres fases en un bioma al que llega todo el equipo. Faros, animales y campamento.
local FASES = { "Enciendan los faros de ", "Atrapen animales de ", "Reúnan provisiones en " }
EventService.expedicion = 1 -- bioma
function EventService.fase(): number
	return math.min(3, math.floor(n / (meta / 3)) + 1)
end
local function rotuloFase()
	workspace:SetAttribute("EventoObjetivo", FASES[EventService.fase()] .. Config.Biomas[EventService.expedicion].nombre)
end
function crear.expedicion()
	local f = EventService.fase()
	local nombre = if f == 1 then "Faro" else "Provision"
	for _, x in carpeta:GetChildren() do
		if x.Name ~= nombre or f == 2 then
			x:Destroy()
		end
	end
	if f == 2 or #carpeta:GetChildren() >= 4 then
		return
	end
	local b = EventService.expedicion
	local c = ExplorationService.centros[b]
	local r = if b == 1 then 58 else Config.Biomas[b].radio * 0.4
	local a = azar:NextNumber(0, 6.28)
	local p = pieza(nombre, Vector3.new(4, 4, 4), c + Vector3.new(math.sin(a) * r, 2, math.cos(a) * r))
	conBoton(p, if f == 1 then "Encender" else "Recoger", if f == 1 then "Faro" else "Provisiones", 0.6, 13, function(j)
		p:Destroy()
		EventService.sumar(j, 1)
		rotuloFase()
	end)
end
-- Capturas que cuentan para el evento en curso.
function EventService.captura(j: Player, bioma: number)
	local e = EventService.actual
	if e and (e.id == "eclipse" or (e.id == "expedicion" and EventService.fase() == 2 and bioma == EventService.expedicion)) then
		EventService.sumar(j, 1)
		if e.id == "expedicion" then
			rotuloFase()
		end
	end
end
local ultimaExpedicion = -1e9
local pedido: string? = nil
function EventService.pedirExpedicion(): (boolean, string?)
	if EventService.actual or pedido then
		return false, "Espera a que termine el evento."
	end
	local queda = ultimaExpedicion + 600 - os.clock()
	if queda > 0 then
		return false, "La próxima expedición sale en " .. math.ceil(queda / 60) .. " min."
	end
	ultimaExpedicion = os.clock()
	pedido = "expedicion"
	return true, "¡La expedición está a punto de salir!"
end
EventService.gigante = nil :: string?
local AFORO = { meteoritos = 10, cristales = 16, aurora = 12, gigantes = 1, reliquias = 6, expedicion = 5 }

function EventService.empezar(id: string)
	local e = porId[id]
	n, aportes = 0, {}
	meta = e.meta * math.max(1, #Players:GetPlayers())
	EventService.actual = e
	EventService.gigante = nil
	for _, j in Players:GetPlayers() do
		j:SetAttribute("Aporte", 0)
	end
	workspace:SetAttribute("EventoN", 0)
	workspace:SetAttribute("EventoMeta", meta)
	workspace:SetAttribute("EventoFin", workspace:GetServerTimeNow() + (e.dura or Config.Eventos.dura))
	workspace:SetAttribute("EventoObjetivo", e.objetivo)
	if id == "expedicion" then
		local techo = techoDeAlguien(true) -- el que menos salta también tiene que llegar
		EventService.expedicion = 1
		for b, B in Config.Biomas do
			if techo > B.y + 6 then
				EventService.expedicion = b
			end
		end
		rotuloFase()
	end
	workspace:SetAttribute("Evento", id)
	Remotes.Aviso:FireAllClients("¡" .. e.nombre .. "! " .. tostring(workspace:GetAttribute("EventoObjetivo")), "raro")
end

function EventService.terminar(): boolean
	local e = EventService.actual
	if not e then
		return false
	end
	local gano = n >= meta
	EventService.actual = nil
	carpeta:ClearAllChildren()
	workspace:SetAttribute("Evento", nil)
	workspace:SetAttribute("EventoObjetivo", nil)
	for j, k in aportes do
		local p = DataService.get(j)
		if gano and p and k >= Config.Eventos.minimo then
			p.eventos += 1
			p.estrellas += e.estrellas
			p.dinero += math.floor(math.max(Config.Premio.minimo, EconomyService.porSegundo(p) * Config.Premio.segundos))
			local extra = CosmeticService.regalar(p, e.id)
			if e.id == "gigantes" and EventService.gigante then
				local premio = Economy.clave(EventService.gigante, "Golden")
				if not InventoryService.agregar(p, premio) then
					p.mochila[premio] = (p.mochila[premio] or 0) + 1 -- un premio nunca se pierde por tener la mochila llena
				end
				extra = (if extra then extra .. " y " else "") .. Economy.nombre(EventService.gigante .. "#Golden")
			end
			Remotes.Aviso:FireClient(j, "¡Evento superado! +" .. e.estrellas .. " estrellas" .. (if extra then " y " .. extra else ""), "raro")
			EventService.alPremiar(j)
		elseif k > 0 then
			Remotes.Aviso:FireClient(j, if gano then "El equipo lo logró, pero necesitas aportar " .. Config.Eventos.minimo .. " para el premio." else "¡Casi! El equipo llegó a " .. n .. "/" .. meta .. ".", "mal")
		end
		j:SetAttribute("Aporte", nil)
	end
	aportes = {}
	return gano
end

function EventService.paso()
	local e = EventService.actual
	if e and crear[e.id] and #carpeta:GetChildren() < AFORO[e.id] then
		crear[e.id]()
	end
end

function EventService.olvidar(j: Player)
	aportes[j], ultimo[j] = nil, nil
end

function EventService.iniciar()
	carpeta = Instance.new("Folder")
	carpeta.Name = "Evento"
	carpeta.Parent = workspace
	task.spawn(function()
		local cola = {}
		while true do
			local toca = os.clock() + azar:NextNumber(Config.Eventos.cada[1], Config.Eventos.cada[2])
			while os.clock() < toca and not pedido do
				task.wait(1)
			end
			if #cola == 0 then -- salen los cinco antes de repetir
				for _, e in Config.Eventos.lista do
					if not e.manual then -- las expediciones las abren los jugadores
						table.insert(cola, e)
					end
				end
			end
			local id = pedido or (table.remove(cola, azar:NextInteger(1, #cola)) :: any).id
			pedido = nil
			EventService.empezar(id)
			local fin = os.clock() + (porId[id].dura or Config.Eventos.dura)
			while os.clock() < fin and n < meta do
				EventService.paso()
				task.wait(0.5)
			end
			EventService.terminar()
		end
	end)
end

return EventService
