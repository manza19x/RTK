--!strict
-- Clasificaciones globales con OrderedDataStore: altura, ingresos por segundo y animales descubiertos.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local Kit = require(script.Parent.Kit)
local LeaderboardService = {}

local TABLAS = { "record", "ingresos", "indice" }
local almacenes: { [string]: any } = {}
local nombres: { [number]: string } = {}

-- Los ingresos no caben en un entero de 64 bits: se guarda el logaritmo con 6 decimales.
function LeaderboardService.codificar(tabla: string, v: number): number
	return if tabla == "ingresos" then math.floor(math.log10(math.max(0, v) + 1) * 1e6) else math.floor(v)
end

function LeaderboardService.leer(tabla: string, v: number): number
	return if tabla == "ingresos" then 10 ^ (v / 1e6) - 1 else v
end

local function valores(p: any): { [string]: number }
	local n = 0
	for _ in p.indice do
		n += 1
	end
	return { record = p.record, ingresos = EconomyService.porSegundo(p), indice = n }
end

function LeaderboardService.subir(j: Player)
	local p = DataService.get(j)
	if not p then
		return
	end
	for t, v in valores(p) do
		local a = almacenes[t]
		if a and v > 0 then
			pcall(a.SetAsync, a, tostring(j.UserId), LeaderboardService.codificar(t, v))
		end
	end
end

local function nombre(id: number): string
	if not nombres[id] then
		local ok, n = pcall(Players.GetNameFromUserIdAsync, Players, id)
		nombres[id] = if ok then n else "Jugador " .. id
	end
	return nombres[id]
end

-- Publica las tres listas en un StringValue (JSON) que leen la interfaz y los tableros de la plaza.
function LeaderboardService.publicar(destino: StringValue)
	local todo = {}
	for _, t in TABLAS do
		local filas = {}
		local a = almacenes[t]
		local ok, pag = pcall(function()
			return a:GetSortedAsync(false, 10):GetCurrentPage()
		end)
		if a and ok then
			for _, x in pag do
				table.insert(filas, { n = nombre(tonumber(x.key) or 0), v = LeaderboardService.leer(t, x.value) })
			end
		else
			-- sin DataStore (Studio): al menos los jugadores de este servidor
			for _, j in Players:GetPlayers() do
				local p = DataService.get(j)
				if p then
					table.insert(filas, { n = j.DisplayName, v = valores(p)[t] })
				end
			end
			table.sort(filas, function(x, y)
				return x.v > y.v
			end)
		end
		todo[t] = filas
	end
	destino.Value = HttpService:JSONEncode(todo)
end

-- Tres tableros en la plaza. El contenido lo escribe cada cliente a partir de la clasificación.
function LeaderboardService.construir(padre: Instance, cf: CFrame)
	local p = Kit.obra(padre, "Tableros", cf, 1)
	p(Vector3.new(46, 1.4, 16), Vector3.new(0, 0.7, 0), "7f8fb5", { solido = true })
	p(Vector3.new(42, 0.6, 12), Vector3.new(0, 1.6, 0), "c3cfe8")
	for i, t in TABLAS do
		local x = (i - 2) * 14.4
		local c = ({ "38a4ff", "46e070", "ff4f7d" })[i]
		p(Vector3.new(13.4, 18, 1), Vector3.new(x, 11, 0.7), c)
		local b = p(Vector3.new(12, 16.4, 0.6), Vector3.new(x, 10.8, 0), "1b1433", { nombre = "Tablero" })
		b:SetAttribute("Tabla", t)
		b:AddTag("Tablero")
		p(Vector3.new(14.6, 1.6, 2.4), Vector3.new(x, 20.4, 0.4), "ffcf2e")
		p(Vector3.new(2, 2, 2), Vector3.new(x, 22.4, 0.4), c, { neon = true, rot = CFrame.Angles(0.6, 0.8, 0) })
	end
end

function LeaderboardService.iniciar()
	local destino = Instance.new("StringValue")
	destino.Name = "Clasificacion"
	destino.Value = "{}"
	destino.Parent = RS
	for _, t in TABLAS do
		local ok, a = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, "top_" .. t .. "_v1")
		almacenes[t] = if ok then a else nil
	end
	task.spawn(function()
		task.wait(6)
		while true do
			for _, j in Players:GetPlayers() do
				LeaderboardService.subir(j)
			end
			LeaderboardService.publicar(destino)
			task.wait(120)
		end
	end)
end

return LeaderboardService
