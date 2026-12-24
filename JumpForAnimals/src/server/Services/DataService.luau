--!strict
-- Carga y guarda perfiles. Si DataStore no está disponible (Studio sin publicar) juega en memoria y NO guarda.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Economy = require(game:GetService("ReplicatedStorage").Shared.Economy)
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Muebles = require(game:GetService("ReplicatedStorage").Shared.Muebles)
local HeightMap = require(game:GetService("ReplicatedStorage").Shared.HeightMap)
local MissionService = require(script.Parent.MissionService)
local AchievementService = require(script.Parent.AchievementService)
local DataService = {}

export type Perfil = {
	dinero: number, salto: number, record: number, rebirths: number, espacios: number, nivelBase: number,
	pendiente: number, mochila: { [string]: number }, colocados: { [string]: string }, indice: { [string]: boolean },
	ajustes: { [string]: boolean }, capturas: number,
	-- añadidos en la versión 2
	estrellas: number, mutantes: number, fusiones: number, completadas: number, tutorial: number, titulo: string,
	logros: { [string]: boolean }, titulos: { [string]: boolean }, biomas: { [string]: boolean }, decor: { [string]: boolean },
	misiones: { dia: number, lista: { any } },
	-- añadidos en la versión 3
	favoritos: { [string]: boolean }, reservas: { [string]: boolean }, cosmeticos: { [string]: boolean }, puesto: { [string]: string },
	mascota: string, calidad: string, eventos: number,
	-- añadidos en la versión 4
	fichas: { [string]: { n: number, f: number, m: { [string]: boolean } } }, -- álbum: capturas, fecha de la primera (0 = anterior a la v4) y mutaciones
	tesoros: { [string]: boolean }, cofres: { [string]: boolean }, zonas: { [string]: boolean }, vistos: number, perfectos: number, album: boolean,
	muebles: { { id: string, x: number, z: number, r: number } }, catalogo: { [string]: boolean },
	likes: number, dados: { dia: number, a: { [string]: boolean }, recibidos: number },
	torre: number, medallas: { [string]: boolean }, retos: { [string]: boolean },
}

local CLAVE, BLOQUEO = "perfil_v1_", 600
local perfiles: { [Player]: Perfil } = {}
local guardable: { [Player]: boolean } = {}
local servidor = if game.JobId ~= "" then game.JobId else HttpService:GenerateGUID(false)
local almacen: DataStore? = nil

function DataService.nuevo(): Perfil
	return {
		dinero = 0, salto = 0, record = 0, rebirths = 0, espacios = Config.Base.espaciosInicio, nivelBase = 1, pendiente = 0,
		mochila = {}, colocados = {}, indice = {}, ajustes = { sonido = true, efectos = true, camara = true, cine = true }, capturas = 0,
		estrellas = 0, mutantes = 0, fusiones = 0, completadas = 0, tutorial = 0, titulo = "",
		logros = {}, titulos = {}, biomas = {}, decor = {}, misiones = { dia = 0, lista = {} },
		favoritos = {}, reservas = {}, cosmeticos = {}, puesto = { estela = "clasica", aterrizaje = "onda", skin = "nivel" },
		mascota = "", calidad = "auto", eventos = 0,
		fichas = {}, tesoros = {}, cofres = {}, zonas = {}, vistos = 1, perfectos = 0, album = false, muebles = {}, catalogo = {},
		likes = 0, dados = { dia = 0, a = {}, recibidos = 0 }, torre = 0, medallas = {}, retos = {},
	}
end

local function num(v: any, min: number, max: number, def: number): number
	return if type(v) == "number" and v == v then math.clamp(v, min, max) else def
end

-- Nunca confía en lo guardado: corrige valores raros y borra animales que ya no existen.
function DataService.sanear(d: any): Perfil
	local p = DataService.nuevo()
	if type(d) ~= "table" then
		return p
	end
	p.dinero = num(d.dinero, 0, 1e60, 0)
	p.pendiente = num(d.pendiente, 0, 1e60, 0)
	p.salto = math.floor(num(d.salto, 0, Config.Salto.nivelMax, 0))
	p.record = num(d.record, 0, 1e7, 0)
	p.rebirths = math.floor(num(d.rebirths, 0, 1e5, 0))
	p.espacios = math.floor(num(d.espacios, Config.Base.espaciosInicio, Config.Base.espaciosMax, Config.Base.espaciosInicio))
	p.nivelBase = math.floor(num(d.nivelBase, 1, Config.Base.nivelMax, 1))
	p.capturas = math.floor(num(d.capturas, 0, 1e12, 0))
	for id, n in (if type(d.mochila) == "table" then d.mochila else {}) do
		if Economy.leer(id) then
			local k = math.floor(num(n, 0, 1e6, 0))
			if k > 0 then
				p.mochila[id] = k
			end
		end
	end
	for hueco, id in (if type(d.colocados) == "table" then d.colocados else {}) do
		local h = tonumber(hueco)
		if h and h % 1 == 0 and h >= 1 and h <= p.espacios and Economy.leer(id) then
			p.colocados[tostring(h)] = id
		end
	end
	for id, v in (if type(d.indice) == "table" then d.indice else {}) do
		if Economy.PorId[id] and v == true then
			p.indice[id] = true
		end
	end
	for k in p.ajustes do
		if type(d.ajustes) == "table" and type(d.ajustes[k]) == "boolean" then
			p.ajustes[k] = d.ajustes[k]
		end
	end
	for _, k in { "estrellas", "mutantes", "fusiones", "completadas", "eventos", "perfectos", "likes" } do
		(p :: any)[k] = math.floor(num(d[k], 0, 1e9, 0))
	end
	-- quien ya jugó antes de existir el tutorial no tiene que hacerlo
	p.tutorial = math.floor(num(d.tutorial, 0, 4, if p.capturas > 0 or p.salto > 0 then 4 else 0))
	local function marcas(campo: string, vale: (string) -> boolean)
		for k, v in (if type(d[campo]) == "table" then d[campo] else {}) do
			if type(k) == "string" and type(v) == "boolean" and vale(k) then
				(p :: any)[campo][k] = v
			end
		end
	end
	marcas("logros", function(k)
		return #k < 12
	end)
	marcas("titulos", function(k)
		return AchievementService.titulos[k] == true
	end)
	marcas("biomas", function(k)
		return Config.PremioBioma[tonumber(k) or 0] ~= nil
	end)
	marcas("decor", function(k)
		return AchievementService.decor[k] ~= nil
	end)
	for _, campo in { "favoritos", "reservas" } do
		marcas(campo, function(k)
			return Economy.leer(k) ~= nil
		end)
	end
	marcas("cosmeticos", function(k)
		local tipo, id = string.match(k, "^(%a+):(%a+)$")
		return tipo ~= nil and Economy.Cosmetico[tipo] ~= nil and Economy.Cosmetico[tipo][id] ~= nil
	end)
	for tipo in p.puesto do
		local id = type(d.puesto) == "table" and d.puesto[tipo]
		if type(id) == "string" and p.cosmeticos[tipo .. ":" .. id] then
			p.puesto[tipo] = id
		end
	end
	p.mascota = if Economy.leer(d.mascota) then d.mascota else ""
	p.calidad = if d.calidad == "baja" or d.calidad == "media" or d.calidad == "alta" then d.calidad else "auto"
	-- ---- versión 4
	for id in p.indice do -- quien ya tenía el animal conserva su ficha, sin inventar fechas ni contadores
		p.fichas[id] = { n = 1, f = 0, m = {} }
	end
	for id, x in (if type(d.fichas) == "table" then d.fichas else {}) do
		if p.fichas[id] and type(x) == "table" then
			local f = p.fichas[id]
			f.n, f.f = math.floor(num(x.n, 1, 1e9, 1)), math.floor(num(x.f, 0, 4e9, 0))
			for m, v in (if type(x.m) == "table" then x.m else {}) do
				if Economy.Mutacion[m] and v == true then
					f.m[m] = true
				end
			end
		end
	end
	local function mutada(clave: string)
		local a, m = Economy.leer(clave)
		if a and m and p.fichas[a.id] then
			p.fichas[a.id].m[m.id] = true
		end
	end
	for clave in p.mochila do
		mutada(clave)
	end
	for _, clave in p.colocados do
		mutada(clave)
	end
	marcas("tesoros", function(k)
		local b, i = string.match(k, "^(%d)_(%d)$")
		return b ~= nil and tonumber(b) :: number >= 1 and tonumber(b) :: number <= 8 and tonumber(i) :: number >= 1 and tonumber(i) :: number <= Config.Tesoros.porZona
	end)
	for _, campo in { "cofres", "zonas", "retos", "medallas" } do
		marcas(campo, function(k)
			return string.match(k, "^%w+$") ~= nil and #k <= 12
		end)
	end
	marcas("catalogo", function(k)
		return Muebles.porId[k] ~= nil
	end)
	p.vistos = math.max(math.floor(num(d.vistos, 1, 8, 1)), HeightMap.biomaEn(HeightMap.aMundo(p.record)))
	p.torre = num(d.torre, 0, 1e4, 0)
	p.album = d.album == true
	for _, x in (if type(d.muebles) == "table" then d.muebles else {}) do
		if type(x) == "table" and #p.muebles < Config.Construir.max and type(x.id) == "string" and Muebles.porId[x.id] and type(x.x) == "number" and type(x.z) == "number" and type(x.r) == "number" then
			local r = math.floor(x.r) % 4
			if x.x == x.x and x.z == x.z and not Muebles.problema(Config.Construir.zonas, p.muebles, {}, x.id, x.x, x.z, r) then
				table.insert(p.muebles, { id = x.id, x = x.x, z = x.z, r = r })
			end
		end
	end
	if type(d.dados) == "table" then
		p.dados.dia, p.dados.recibidos = num(d.dados.dia, 0, 1e7, 0), num(d.dados.recibidos, 0, 1e4, 0)
		for k, v in (if type(d.dados.a) == "table" then d.dados.a else {}) do
			if type(k) == "string" and v == true then
				p.dados.a[k] = true
			end
		end
	end
	p.titulo = if type(d.titulo) == "string" and p.titulos[d.titulo] then d.titulo else ""
	local m = d.misiones
	if type(m) == "table" and type(m.dia) == "number" and type(m.lista) == "table" then
		p.misiones.dia = m.dia
		for _, x in m.lista do
			if type(x) == "table" and MissionService.porId[x.id] and #p.misiones.lista < Config.Misiones.porDia then
				local meta = num(x.meta, 1, 1e7, 1)
				table.insert(p.misiones.lista, { id = x.id, meta = meta, n = num(x.n, 0, meta, 0), reclamada = x.reclamada == true })
			end
		end
	end
	return p
end

local function intentar(f: () -> any): (boolean, any)
	local ok, r
	for i = 1, 4 do
		ok, r = pcall(f)
		if ok then
			return true, r
		end
		task.wait(i * 1.5)
	end
	return false, r
end

function DataService.cargar(jugador: Player): Perfil?
	if not almacen then
		perfiles[jugador] = DataService.nuevo()
		return perfiles[jugador]
	end
	local ocupado = false
	local ok, dato
	for _ = 1, 6 do
		ocupado = false
		ok, dato = intentar(function()
			return (almacen :: DataStore):UpdateAsync(CLAVE .. jugador.UserId, function(viejo: any)
				viejo = viejo or {}
				if viejo.servidor and viejo.servidor ~= servidor and os.time() - (viejo.visto or 0) < BLOQUEO then
					ocupado = true
					return nil
				end
				ocupado = false
				viejo.servidor, viejo.visto = servidor, os.time()
				return viejo
			end)
		end)
		if ok and not ocupado then
			break
		end
		task.wait(5)
		if not jugador.Parent then
			return nil
		end
	end
	if not ok or ocupado then
		-- mejor pedir que vuelva a entrar que arriesgarse a borrar su partida
		jugador:Kick("No pudimos cargar tu partida. Vuelve a entrar en un minuto: tus animales están a salvo.")
		return nil
	end
	perfiles[jugador] = DataService.sanear(dato.perfil)
	guardable[jugador] = true
	return perfiles[jugador]
end

function DataService.guardar(jugador: Player, soltar: boolean?)
	local p = perfiles[jugador]
	if not p or not guardable[jugador] or not almacen then
		return
	end
	local ok, err = intentar(function()
		return (almacen :: DataStore):UpdateAsync(CLAVE .. jugador.UserId, function(viejo: any)
			viejo = viejo or {}
			if viejo.servidor and viejo.servidor ~= servidor then
				return nil -- otra sesión es la dueña
			end
			viejo.perfil = p
			viejo.servidor = if soltar then nil else servidor
			viejo.visto = os.time()
			return viejo
		end)
	end)
	if not ok then
		warn("[DataService] no se pudo guardar a", jugador.Name, err)
	end
end

function DataService.get(jugador: Player): Perfil?
	return perfiles[jugador]
end

function DataService.soltar(jugador: Player)
	DataService.guardar(jugador, true)
	perfiles[jugador], guardable[jugador] = nil, nil
end

function DataService.iniciar()
	local ok, r = pcall(function()
		local a = DataStoreService:GetDataStore("JumpForAnimals")
		if RunService:IsStudio() then
			a:GetAsync("prueba") -- falla si Studio no tiene acceso a la API
		end
		return a
	end)
	if ok then
		almacen = r
	else
		warn("[DataService] Sin DataStore: se juega en memoria y no se guarda nada.")
	end
	task.spawn(function()
		while true do
			task.wait(150)
			for _, j in Players:GetPlayers() do
				DataService.guardar(j)
				task.wait(1)
			end
		end
	end)
	game:BindToClose(function()
		local faltan = 0
		for j in perfiles do
			faltan += 1
			task.spawn(function()
				DataService.soltar(j)
				faltan -= 1
			end)
		end
		local t = os.clock()
		while faltan > 0 and os.clock() - t < 25 do
			task.wait(0.2)
		end
	end)
end

return DataService
