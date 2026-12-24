--!strict
-- Arranque del servidor: crea el mundo, atiende a los jugadores y valida cada acción.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Economy = require(RS.Shared.Economy)
local Format = require(RS.Shared.Format)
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
local MissionService = require(S.MissionService)
local AchievementService = require(S.AchievementService)
local WeatherService = require(S.WeatherService)
local LeaderboardService = require(S.LeaderboardService)
local CosmeticService = require(S.CosmeticService)
local EventService = require(S.EventService)
local ExplorationService = require(S.ExplorationService)
local ChallengeService = require(S.ChallengeService)
local BuildService = require(S.BuildService)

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
	BaseService.actualizarCartel(j, "$" .. Format.corto(EconomyService.porSegundo(p)) .. "/s   Me gusta: " .. p.likes)
	j:SetAttribute("Likes", p.likes)
	j:SetAttribute("PorSegundo", EconomyService.porSegundo(p))
	CosmeticService.revisar(p)
	CosmeticService.publicar(j, p)
	j:SetAttribute("Titulo", p.titulo)
	j:SetAttribute("Record", p.record)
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
		colocados = p.colocados, indice = p.indice, ajustes = p.ajustes, capturas = p.capturas, multiplicador = Economy.multiplicador(p) * WeatherService.ingreso(),
		estrellas = p.estrellas, mutantes = p.mutantes, fusiones = p.fusiones, completadas = p.completadas, tutorial = p.tutorial,
		logros = p.logros, titulos = p.titulos, titulo = p.titulo, biomas = p.biomas, decor = p.decor, misiones = p.misiones, record = p.record,
		favoritos = p.favoritos, reservas = p.reservas, cosmeticos = p.cosmeticos, puesto = p.puesto, mascota = p.mascota, calidad = p.calidad, eventos = p.eventos,
		fichas = p.fichas, tesoros = p.tesoros, cofres = p.cofres, zonas = p.zonas, vistos = p.vistos, perfectos = p.perfectos, album = p.album,
		muebles = p.muebles, catalogo = p.catalogo, likes = p.likes, dados = p.dados, torre = p.torre, medallas = p.medallas, retos = p.retos,
	})
end
AnimalService.alCambiar = publicar
EventService.alPremiar = publicar
ExplorationService.alCambiar = publicar
ChallengeService.alCambiar = publicar
BuildService.alCambiar = publicar
JumpService.permitido = ExplorationService.permitido

-- Suma avance de misión y avisa si se completa.
local function mision(j: Player, p: any, id: string, n: number)
	MissionService.renovar(p, j.UserId, MissionService.hoy())
	local lista = MissionService.avanzar(p, id, n)
	if lista then
		Remotes.Aviso:FireClient(j, "Misión lista: " .. lista, "raro")
		publicar(j)
	end
end

local function tutorial(p: any, paso: number)
	if p.tutorial == paso then
		p.tutorial = paso + 1
	end
end

AnimalService.alCapturar = function(j: Player, clave: string)
	local p = DataService.get(j)
	local a, m = Economy.leer(clave)
	if not p or not a then
		return
	end
	mision(j, p, "capturar", 1)
	if a.rareza >= 4 then
		mision(j, p, "raros", 1)
	end
	if m then
		mision(j, p, "mutante", 1)
	end
	if WeatherService.actual then
		mision(j, p, "clima", 1)
	end
	tutorial(p, 0)
	EventService.captura(j, a.bioma)
	ChallengeService.avanzar(j, "capturar", a.bioma)
	if a.rareza >= 3 then
		ChallengeService.avanzar(j, "raro", a.bioma)
	end
end

JumpService.alSubir = function(j: Player, studs: number)
	local p = DataService.get(j)
	if p then
		mision(j, p, "subir", studs)
		if p.tutorial == 3 and studs > 0 and p.salto > 0 then
			p.tutorial = 4
			publicar(j)
		end
	end
end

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
		mision(j, p, "cobrar", 1)
		if p.tutorial == 1 then
			p.tutorial = 2
			publicar(j)
		end
	end
end

-- Acciones que puede pedir el cliente. Cada una valida sus argumentos: el cliente nunca envía precios ni cantidades de dinero.
local Acciones: { [string]: (Player, any, any) -> (boolean, string?) } = {}
function Acciones.listo(j)
	publicar(j)
	return true
end
function Acciones.salto(j, p, n)
	if n ~= 1 and n ~= 10 then
		return false
	end
	local k = EconomyService.subirSalto(p, n)
	if k > 0 then
		tutorial(p, 2)
		mision(j, p, "salto", k)
	end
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
	if not Economy.leer(id) then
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
	if not Economy.leer(id) then
		return false
	end
	return InventoryService.vender(p, id) > 0
end
function Acciones.repetidos(_, p)
	local n = InventoryService.venderRepetidos(p)
	return n > 0, if n > 0 then "Vendiste " .. n .. " repetidos." else "No tienes repetidos en la mochila."
end
function Acciones.fusionar(j, p, id)
	if not Economy.leer(id) then
		return false
	end
	local ok, m = InventoryService.fusionar(p, id)
	if ok then
		mision(j, p, "fusion", 1)
	end
	return ok, m
end
function Acciones.cobrar(j)
	-- mismo cobro que la placa, para mando y móvil: hay que estar en la base
	if not BaseService.enCasa(j) then
		return false, "Vuelve a tu base para cobrar."
	end
	BaseService.alCobrar(j)
	return true
end
function Acciones.mision(_, p, i)
	if type(i) ~= "number" or i % 1 ~= 0 then
		return false
	end
	return MissionService.reclamar(p, i, EconomyService.porSegundo(p))
end
function Acciones.logro(_, p, id)
	if type(id) ~= "string" then
		return false
	end
	return AchievementService.reclamar(p, id)
end
function Acciones.bioma(_, p, b)
	if type(b) ~= "number" then
		return false
	end
	return AchievementService.reclamarBioma(p, b)
end
function Acciones.titulo(_, p, t)
	if type(t) ~= "string" then
		return false
	end
	return AchievementService.titulo(p, t)
end
function Acciones.decorar(_, p, id)
	if type(id) ~= "string" then
		return false
	end
	return AchievementService.decorar(p, id)
end
function Acciones.favorito(_, p, id)
	return Economy.leer(id) ~= nil and InventoryService.marcar(p, "favoritos", id)
end
function Acciones.reservar(_, p, id)
	return Economy.leer(id) ~= nil and InventoryService.marcar(p, "reservas", id)
end
function Acciones.cosmetico(_, p, x)
	if type(x) ~= "table" then
		return false
	end
	return CosmeticService.usar(p, x.tipo, x.id)
end
function Acciones.mascota(_, p, clave)
	if type(clave) ~= "string" then
		return false
	end
	return CosmeticService.mascota(p, clave)
end
function Acciones.calidad(_, p, c)
	if c ~= "auto" and not (type(c) == "string" and (Config.Calidad :: any)[c]) then
		return false
	end
	p.calidad = c
	return true
end
function Acciones.album(_, p)
	return AchievementService.album(p)
end
function Acciones.mueble(_, p, id)
	return BuildService.comprar(p, id)
end
function Acciones.construir(j, p, x)
	if not BaseService.enCasa(j) then
		return false, "Vuelve a tu base para construir."
	end
	return BuildService.colocar(p, x)
end
function Acciones.derribar(j, p, i)
	if not BaseService.enCasa(j) then
		return false, "Vuelve a tu base para construir."
	end
	return BuildService.quitar(p, i)
end
function Acciones.visitar(j, _, uid)
	return BuildService.visitar(j, uid)
end
function Acciones.megusta(j, _, uid)
	return BuildService.meGusta(j, uid)
end
function Acciones.reto(j, _, b)
	return ChallengeService.empezarReto(j, b)
end
function Acciones.contrarreloj(j)
	return ChallengeService.contrarreloj(j)
end
function Acciones.carrera(j)
	return ChallengeService.apuntar(j)
end
function Acciones.expedicion()
	return EventService.pedirExpedicion()
end
local mimos: { [Player]: { [string]: number } } = {}
function Acciones.mimar(j, p, hueco)
	-- acariciar a un animal de tu base: da un poco de su dinero, una vez cada dos minutos
	local clave = type(hueco) == "string" and p.colocados[hueco]
	if not clave or not BaseService.enCasa(j) then
		return false
	end
	local m = mimos[j] or {}
	mimos[j] = m
	if os.clock() - (m[hueco] or -1e9) < 120 then
		return false, "Está feliz. Vuelve en un ratito."
	end
	m[hueco] = os.clock()
	local v = math.floor(math.max(5, Economy.ingreso(clave) * Economy.multiplicador(p) * 15))
	p.dinero += v
	return true, Economy.nombre(clave) .. " te quiere. +$" .. Format.corto(v)
end
function Acciones.saltarTutorial(_, p)
	p.tutorial = 4
	return true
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
	MissionService.renovar(p, j.UserId, MissionService.hoy())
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
LeaderboardService.construir(mundo, BiomeService.Tableros)
DataService.iniciar()
SpawnService.iniciar(BiomeService.Puntos)
JumpService.iniciar()
WeatherService.iniciar()
LeaderboardService.iniciar()
EventService.iniciar()
ExplorationService.iniciar(BiomeService.Centros)
ChallengeService.iniciar()

Players.PlayerAdded:Connect(entrar)
for _, j in Players:GetPlayers() do
	task.spawn(entrar, j)
end
Players.PlayerRemoving:Connect(function(j)
	task.spawn(LeaderboardService.subir, j)
	BaseService.liberar(j)
	JumpService.olvidar(j)
	EventService.olvidar(j)
	ExplorationService.olvidar(j)
	ChallengeService.olvidar(j)
	mimos[j] = nil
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
				j:SetAttribute("PorSegundo", EconomyService.porSegundo(p))
				if MissionService.renovar(p, j.UserId, MissionService.hoy()) then
					publicar(j)
				end
			end
		end
	end
end)
print("[JumpForAnimals] listo:", #Economy.Lista, "animales,", #BiomeService.Puntos, "puntos de aparición,", #Config.Biomas, "biomas")
