--!strict
-- Arranque del servidor: crea el mundo, atiende a los jugadores y valida cada acción.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Economy = require(RS.Shared.Economy)
local Remotes = require(RS.Shared.Remotes)
local S = script.Services
local DataService = require(S.DataService)
local BiomeService = require(S.BiomeService)
local BaseService = require(S.BaseService)
local InventoryService = require(S.InventoryService)
local EconomyService = require(S.EconomyService)
local RebirthService = require(S.RebirthService)
local JumpService = require(S.JumpService)
local AnimalService = require(S.AnimalService)
local SpawnService = require(S.SpawnService)

local function dinero(j: Player, p: any)
	j:SetAttribute("Dinero", p.dinero)
	j:SetAttribute("Pendiente", p.pendiente)
end

local function publicar(j: Player)
	local p = DataService.get(j)
	if not p then
		return
	end
	dinero(j, p)
	JumpService.publicar(j, p)
	BaseService.refrescar(j, p)
	j:SetAttribute("PorSegundo", EconomyService.porSegundo(p))
	local ls = j:FindFirstChild("leaderstats") :: any
	if ls then
		ls.Rebirths.Value = p.rebirths
		ls["Índice"].Value = 0
		for _ in p.indice do
			ls["Índice"].Value += 1
		end
	end
	Remotes.Estado:FireClient(j, {
		salto = p.salto, espacios = p.espacios, nivelBase = p.nivelBase, rebirths = p.rebirths, mochila = p.mochila,
		colocados = p.colocados, indice = p.indice, ajustes = p.ajustes, capturas = p.capturas, multiplicador = Economy.multiplicador(p),
	})
end
AnimalService.alCambiar = publicar

local ultimoCobro: { [Player]: number } = {}
BaseService.alCobrar = function(j: Player)
	local p = DataService.get(j)
	if not p or os.clock() - (ultimoCobro[j] or 0) < 0.8 then
		return
	end
	ultimoCobro[j] = os.clock()
	local v = EconomyService.cobrar(p)
	if v > 0 then
		dinero(j, p)
		Remotes.Efecto:FireClient(j, "cobro", v)
	end
end

-- Acciones que puede pedir el cliente. Cada una valida sus argumentos: el cliente nunca envía precios ni cantidades de dinero.
local Acciones: { [string]: (Player, any, any) -> (boolean, string?) } = {}
function Acciones.listo(j)
	publicar(j)
	return true
end
function Acciones.salto(_, p, n)
	if n ~= 1 and n ~= 10 then
		return false
	end
	local k = EconomyService.subirSalto(p, n)
	return k > 0, if k > 0 then "Salto +" .. k else "Te falta dinero."
end
function Acciones.ampliar(_, p)
	local ok, m = EconomyService.ampliar(p)
	return ok, m or "¡Espacio nuevo!"
end
function Acciones.base(_, p)
	local ok, m = EconomyService.mejorarBase(p)
	return ok, m or "¡Base mejorada!"
end
function Acciones.colocar(_, p, id)
	if type(id) ~= "string" or not Economy.PorId[id] then
		return false
	end
	return InventoryService.colocar(p, id)
end
function Acciones.guardar(_, p, hueco)
	if type(hueco) ~= "string" then
		return false
	end
	return InventoryService.guardarEnMochila(p, hueco)
end
function Acciones.mejores(_, p)
	InventoryService.mejores(p)
	return true, "Pusiste tus mejores animales."
end
function Acciones.vender(_, p, id)
	if type(id) ~= "string" or not Economy.PorId[id] then
		return false
	end
	return InventoryService.vender(p, id) > 0
end
function Acciones.repetidos(_, p)
	local n = InventoryService.venderRepetidos(p)
	return n > 0, if n > 0 then "Vendiste " .. n .. " repetidos." else "No tienes repetidos en la mochila."
end
function Acciones.renacer(j, p)
	local ok, m = RebirthService.renacer(p)
	if ok then
		BaseService.llevar(j)
	end
	return ok, m or "¡Renaciste! Ahora ganas x" .. Economy.multiplicador(p)
end
function Acciones.volver(j)
	BaseService.llevar(j)
	return true
end
function Acciones.ajuste(_, p, clave)
	if type(clave) ~= "string" or type(p.ajustes[clave]) ~= "boolean" then
		return false
	end
	p.ajustes[clave] = not p.ajustes[clave]
	return true
end

local fichas: { [Player]: { n: number, t: number } } = {}
Remotes.Accion.OnServerInvoke = function(j: Player, nombre: any, arg: any): (boolean, string?)
	-- como mucho 12 acciones por segundo
	local f = fichas[j]
	if not f then
		return false
	end
	local t = os.clock()
	f.n = math.min(12, f.n + (t - f.t) * 12)
	f.t = t
	if f.n < 1 then
		return false, "Más despacio."
	end
	f.n -= 1
	local p = DataService.get(j)
	local accion = type(nombre) == "string" and Acciones[nombre]
	if not p or not accion then
		return false
	end
	local ok, m = accion(j, p, arg)
	if ok then
		publicar(j)
	end
	return ok, m
end

local function entrar(j: Player)
	fichas[j] = { n = 12, t = os.clock() }
	local p = DataService.cargar(j)
	if not p then
		return
	end
	if not j.Parent then
		DataService.soltar(j)
		return
	end
	if not BaseService.asignar(j) then
		j:Kick("Este servidor está lleno.")
		return
	end
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	for _, n in { "Rebirths", "Índice" } do
		local v = Instance.new("IntValue")
		v.Name = n
		v.Parent = ls
	end
	ls.Parent = j
	j:SetAttribute("Record", p.record)
	local function personaje(c: Model)
		c:WaitForChild("HumanoidRootPart", 10)
		task.wait()
		BaseService.llevar(j)
	end
	j.CharacterAdded:Connect(personaje)
	publicar(j)
	if j.Character then
		personaje(j.Character)
	end
end

local mundo = BiomeService.iniciar()
BaseService.iniciar(mundo)
DataService.iniciar()
SpawnService.iniciar(BiomeService.Puntos)
JumpService.iniciar()

Players.PlayerAdded:Connect(entrar)
for _, j in Players:GetPlayers() do
	task.spawn(entrar, j)
end
Players.PlayerRemoving:Connect(function(j)
	BaseService.liberar(j)
	JumpService.olvidar(j)
	fichas[j], ultimoCobro[j] = nil, nil
	DataService.soltar(j)
end)

task.spawn(function()
	while true do
		local dt = task.wait(1)
		for _, j in Players:GetPlayers() do
			local p = DataService.get(j)
			if p then
				EconomyService.producir(p, dt)
				dinero(j, p)
			end
		end
	end
end)
print("[JumpForAnimals] listo:", #Economy.Lista, "animales,", #BiomeService.Puntos, "puntos de aparición,", #Config.Biomas, "biomas")
