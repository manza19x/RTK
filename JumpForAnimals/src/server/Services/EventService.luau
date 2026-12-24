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
EventService.gigante = nil :: string?
local AFORO = { meteoritos = 10, cristales = 16, aurora = 12, gigantes = 1 }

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
	workspace:SetAttribute("EventoFin", workspace:GetServerTimeNow() + Config.Eventos.dura)
	workspace:SetAttribute("Evento", id)
	Remotes.Aviso:FireAllClients("¡" .. e.nombre .. "! " .. e.objetivo, "raro")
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
			task.wait(azar:NextNumber(Config.Eventos.cada[1], Config.Eventos.cada[2]))
			if #cola == 0 then -- salen los cinco antes de repetir
				cola = table.clone(Config.Eventos.lista)
			end
			EventService.empezar((table.remove(cola, azar:NextInteger(1, #cola)) :: any).id)
			local fin = os.clock() + Config.Eventos.dura
			while os.clock() < fin and n < meta do
				EventService.paso()
				task.wait(0.5)
			end
			EventService.terminar()
		end
	end)
end

return EventService
