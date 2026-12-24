--!strict
-- Coloca la torre: 8 biomas uno encima de otro, con sus islotes, monumentos y puntos de aparición.
-- Las posiciones y alturas de las islas son las de la versión 1: la progresión del salto no cambia.
local PhysicsService = game:GetService("PhysicsService")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.Monumentos)
local Builder = require(RS.Shared.AnimalBuilder)
local ExplorationService = require(script.Parent.ExplorationService)
local ChallengeService = require(script.Parent.ChallengeService)
local BiomeService = {}
local islas: { any } = {}

export type Obstaculo = { cf: CFrame, medio: Vector3 }
export type Punto = { bioma: number, pos: Vector3, suerte: number, radio: number, obstaculos: { Obstaculo } }
BiomeService.Puntos = {} :: { Punto }
BiomeService.Centros = {} :: { Vector3 }

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local azar, pieza = Kit.azar, Kit.pieza
local NEGRO, BLANCO = Color3.new(), Color3.new(1, 1, 1)

local function isla(padre: Instance, b: number, c: Vector3, radio: number): Model
	local B = Config.Biomas[b]
	local m = Instance.new("Model")
	m.Name = "Isla"
	-- lejos se ve una versión simplificada, y así el siguiente destino siempre está a la vista
	m.LevelOfDetail = Enum.ModelLevelOfDetail.StreamingMesh
	for i = 0, 2 do
		local s = pieza(m, V(radio * 1.5, 4, radio * 1.5), CF(c - V(0, 2 + i * 0.03, 0)) * A(0, i * math.pi / 6, 0), B.suelo, { nombre = "Suelo", solido = true, grupo = "Isla" })
		if i == 0 then
			Kit.superficie(s, c, radio * 0.72, if radio > 50 then 13 else 9, b)
		end
	end
	for i = 0, 1 do
		pieza(m, V(radio * 1.47, 0.7, radio * 1.47), CF(c - V(0, 4.3 + i * 0.03, 0)) * A(0, i * math.pi / 4 + 0.13, 0), B.brillo, { neon = true, nombre = "Borde" })
	end
	-- acantilado en capas de tonos distintos, con salientes
	local y, r = 4.6, radio * 1.03
	for i = 1, 6 do
		local h = radio * (if i == 1 then 0.09 else 0.14)
		local tono = if i % 2 == 0 then B.roca:Lerp(BLANCO, 0.08) else B.roca:Lerp(NEGRO, i * 0.05)
		for j = 0, if i == 1 then 2 else 0 do
			pieza(m, V(r * 1.4, h, r * 1.36), CF(c - V(azar:NextNumber(-1.5, 1.5), y + h / 2 + j * 0.03, azar:NextNumber(-1.5, 1.5))) * A(0, i * 0.55 + j * math.pi / 6, 0), tono, { nombre = "Roca" })
		end
		if i > 1 and i < 5 then
			for j = 0, 3 do
				local a = i * 1.1 + j * 1.57
				pieza(m, V(r * 0.3, h * 1.5, r * 0.26), CF(c + V(math.sin(a) * r * 0.66, -y - h * 0.6, math.cos(a) * r * 0.66)) * A(0, a, 0), tono:Lerp(BLANCO, 0.06), { nombre = "Roca" })
			end
		end
		y += h * 0.95
		r *= 0.76
	end
	m.Parent = padre
	return m
end

-- Lo que cuelga del borde: raíces, carámbanos, lava o agua que cae.
local function colgantes(padre: Instance, b: number, c: Vector3, radio: number)
	local B = Config.Biomas[b]
	local p = Kit.obra(padre, "Colgantes", CF(c), 1)
	local cols = { "4fae3a", "2fa35a", "e2b257", "d8f6ff", "ffffff", "ff5a14", "8f7bff", "2ffff0" }
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2 + 0.2
		local l = 5 + (i * 7) % 11
		local neon = b >= 6
		p(V(if b == 4 then 1.8 else 1.1, l, 1.1), V(math.sin(a) * radio * 0.86, -4 - l / 2, math.cos(a) * radio * 0.86), cols[b], { neon = neon, transp = if b == 4 then 0.15 else 0 })
	end
	if b == 1 or b == 2 or b == 5 or b == 6 then
		-- cascada (o lava) que cae desde el borde
		local a = b * 1.9
		local d = CF(V(math.sin(a) * radio * 0.9, 0, math.cos(a) * radio * 0.9)) * A(0, a, 0)
		local q, m = Kit.obra(padre, if b == 6 then "Lava" else "Cascada", CF(c) * d, 1)
		local agua = if b == 6 then "ff5a14" else "7fe0ff"
		q(V(7, 0.8, 10), V(0, 0.3, -3), agua, { neon = b == 6, transp = if b == 6 then 0 else 0.2 })
		q(V(7, 46, 1.2), V(0, -23, 2.4), agua, { neon = b == 6, transp = if b == 6 then 0 else 0.3 })
		if b == 6 then
			for i = -1, 1 do
				q(V(0.9, 46, 0.6), V(i * 2.1, -23, 3.2), "ffc22e", { neon = true, transp = 0.25 })
			end
			Kit.animar(m, "Lava", { Fase = 1 })
		else
			Kit.animar(m, "Agua", { Centro = CF(c) * d * CF(0, -46, 3.4), Alto = 46, Ancho = 7, Fase = b })
		end
	end
	return B
end

local function detalles(padre: Instance, b: number, c: Vector3, radio: number, n: number, k: number, desde: number, evitar: { number }?)
	local p = Kit.obra(padre, "Detalles", CF(c), k)
	for i = 1, n do
		local a = desde + i / n * math.pi * 2
		local libre = true
		for _, e in evitar or {} do
			local d = math.abs((a - e + math.pi) % (math.pi * 2) - math.pi)
			libre = libre and d > 0.42
		end
		if libre then
			local r = radio * (0.76 + (i % 3) * 0.05) / k
			M.detalle(p, b, math.sin(a) * r, math.cos(a) * r, (i * 3 + b) % 4 + 1)
		end
	end
end

local function abrir(p: BasePart, panel: string, texto: string, objeto: string)
	-- botón físico: lo escucha el cliente y abre su panel. Las compras siguen validándose en el servidor.
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText, pr.ObjectText = texto, objeto
	pr.MaxActivationDistance, pr.RequiresLineOfSight = 16, false
	pr.Parent = p
	p:SetAttribute("Panel", panel)
	p:AddTag("Abrir")
end

local function pradera(f: Instance)
	local B = Config.Biomas[1]
	for i = 0, 2 do
		local s = pieza(f, V(390, 10, 390), CF(0, -5 - i * 0.03, 0) * A(0, i * math.pi / 6, 0), B.suelo, { nombre = "Suelo", solido = true })
		if i == 0 then
			Kit.superficie(s, V(0, 0, 0), 205, 13, 1)
		end
		pieza(f, V(376, 3, 376), CF(0, -11.6 - i * 0.03, 0) * A(0, i * math.pi / 6 + 0.13, 0), "8a5a36", { nombre = "Tierra" })
	end
	for i = 0, 4 do
		pieza(f, V(350 - i * 62, 20, 344 - i * 62), CF(0, -22 - i * 18, 0) * A(0, i * 0.5, 0), B.roca:Lerp(NEGRO, i * 0.08), { nombre = "Roca" })
	end
	local porBase = math.pi * 2 / Config.Bases.cantidad

	-- plaza central circular: anillos de losa, rosa de los vientos y la fuente
	local plaza = Instance.new("Model")
	plaza.Name = "Plaza"
	plaza.Parent = f
	for i, d in { { 45, "8fa0c4" }, { 43.4, "f3ead6" }, { 34, "e4d6b8" }, { 32.6, "f3ead6" }, { 17, "7fb8e8" }, { 15.6, "f3ead6" } } do
		pieza(plaza, V(0.4 + i * 0.05, d[1] * 2, d[1] * 2), CF(0, 0.1 + i * 0.06, 0) * A(0, 0, math.pi / 2), d[2], { nombre = "Losa", cilindro = true, sombra = false })
	end
	for i = 0, 15 do
		local r = A(0, i * math.pi / 8, 0)
		pieza(plaza, V(if i % 2 == 0 then 2.4 else 1.2, 0.2, 14.5), r * CF(0, 0.74, 25), if i % 2 == 0 then "ffcf2e" else "7fb8e8", { nombre = "Rayo", sombra = false })
	end
	local estatua = Builder.crear("Tigre#Golden", 0.95, true)
	estatua.modelo:PivotTo(estatua.modelo:GetPivot() + V(0, 9.6, 0))
	M.fuenteCentral(plaza, estatua.modelo)
	for i = 0, 7 do
		local a = (i + 0.5) * porBase
		M.jardinera(plaza, CF(math.sin(a) * 39, 0.5, math.cos(a) * 39) * A(0, a, 0), i)
	end

	-- caminos: losa larga, bordillos, incrustaciones, setos y farolas
	for i = 0, 7 do
		local g = A(0, i * porBase, 0)
		local c = Instance.new("Model")
		c.Name = "Camino"
		c.Parent = f
		pieza(c, V(12, 0.5, 96), g * CF(0, 0.14, 90), "f3ead6", { nombre = "Losa", sombra = false })
		for s = -1, 1, 2 do
			pieza(c, V(1, 0.9, 96), g * CF(s * 6.4, 0.3, 90), "8fa0c4", { nombre = "Bordillo", sombra = false })
			for _, z in { 62, 104 } do
				pieza(c, V(1.6, 2.2, 30), g * CF(s * 8.4, 1.1, z), "3f9a45", { nombre = "Seto" })
				pieza(c, V(1.2, 0.6, 29), g * CF(s * 8.4, 2.4, z), "6cc64f", { nombre = "Seto", sombra = false })
			end
		end
		for k = 0, 5 do
			pieza(c, V(3.4, 0.2, 3.4), g * CF(0, 0.42, 52 + k * 15) * A(0, math.pi / 4, 0), if k % 2 == 0 then "ffcf2e" else "7fb8e8", { nombre = "Rombo", sombra = false })
		end
		for _, r in { 82, 126 } do
			local p = Kit.obra(c, "Farola", g * CF(8.4, 0, r), 1)
			p(V(1.6, 0.8, 1.6), V(0, 0.4, 0), "5d6a86")
			p(V(0.7, 8, 0.7), V(0, 4.4, 0), "4b5670")
			p(V(1.9, 2, 1.9), V(0, 9.2, 0), "ffe9a8", { neon = true })
			p(V(2.6, 0.6, 2.6), V(0, 10.4, 0), "4b5670")
		end
	end

	-- ocho sectores entre caminos. Los edificios miran a la plaza.
	local function sector(i: number, r: number): CFrame
		local a = (i + 0.5) * porBase
		return CF(math.sin(a) * r, 0, math.cos(a) * r) * A(0, a, 0)
	end
	M.molino(f, sector(0, 88), 1.2)
	M.lago(f, sector(1, 84), 1.3)
	M.jardin(f, sector(2, 80), 1.2)
	M.granja(f, sector(3, 88), 1.1)
	M.campamento(f, sector(4, 78), 1.1)
	local mejoras, estilo = M.tienda(f, sector(5, 76), 1)
	abrir(mejoras, "Tienda", "Abrir", "Tienda de mejoras")
	abrir(estilo, "Estilo", "Probar", "Estelas, efectos y skins")
	abrir(M.laboratorio(f, sector(6, 78), 1.05), "Animales", "Fusionar", "Laboratorio de fusiones")
	BiomeService.Tableros = sector(7, 78)
	for _, t in { { 4, "Eventos", "ff4f7d" }, { 5, "Tienda", "1f57ad" }, { 6, "Fusiones", "6a2fc0" }, { 7, "Ranking", "22a090" }, { 1, "Lago", "2b86d6" }, { 3, "Granja", "c0392b" } } do
		local a = (t[1] :: number + 0.5) * porBase - 0.2
		M.senal(f, CF(math.sin(a) * 47, 0, math.cos(a) * 47) * A(0, a, 0), t[2] :: string, t[3] :: string, -1)
	end
	-- arboledas al fondo de los sectores y bosque en el borde
	for i = 0, 7 do
		local p = Kit.obra(f, "Arboleda", sector(i, 122), 1.25)
		for j = -1, 1 do
			M.arbol(p, j * 13, (j % 2) * 6, (i + j) % 2 + 1, 1)
		end
	end
	local p = Kit.obra(f, "Bosque", CF(), 1.5)
	for i = 0, 31 do
		local a = i / 32 * math.pi * 2 + 0.05
		local r = (218 + (i % 3) * 9) / 1.5
		if math.abs(math.sin(a * 4)) > 0.45 then
			M.detalle(p, 1, math.sin(a) * r, math.cos(a) * r, i % 4 + 1)
		end
	end
end

-- Tres monumentos entre los puntos de aparición y uno pequeño en el centro.
local function monumentos(f: Instance, b: number, c: Vector3, R: number)
	local function sitio(i: number, r: number): CFrame
		local a = (i + 0.5) / Config.Aparicion.puntosIsla * math.pi * 2 + b
		return CF(c + V(math.sin(a) * R * r, 0, math.cos(a) * R * r)) * A(0, a, 0)
	end
	local k = R / 52
	-- plaza central y senderos hasta cada monumento
	local B = Config.Biomas[b]
	local losa = ({ "", "8a9a7c", "f7dc9c", "a9d8f0", "ffd45a", "6a4a3c", "8f7bff", "6a35a0" })[b]
	for i = 0, 2 do
		pieza(f, V(0.4, R * (0.34 - i * 0.09), R * (0.34 - i * 0.09)), CF(c + V(0, 0.12 + i * 0.12, 0)) * A(0, 0, math.pi / 2), if i % 2 == 0 then Color3.fromHex(losa) else B.suelo:Lerp(BLANCO, 0.35), { nombre = "Plaza", cilindro = true })
	end
	for _, i in { 0, 2, 4 } do
		local a = (i + 0.5) / Config.Aparicion.puntosIsla * math.pi * 2 + b
		for j = 0, 4 do
			pieza(f, V(5.4 + (j % 2) * 1.4, 0.4, R * 0.075), CF(c) * A(0, a, 0) * CF((j % 3 - 1) * 0.9, 0.1 + (j % 2) * 0.05, R * (0.2 + j * 0.078)) * A(0, (j % 3 - 1) * 0.12, 0), Color3.fromHex(losa):Lerp(NEGRO, (j % 2) * 0.08), { nombre = "Sendero" })
		end
	end
	if b == 2 then
		M.templo(f, sitio(0, 0.66), k)
		M.ceiba(f, sitio(2, 0.68), k)
		M.idolo(f, sitio(4, 0.68), k)
	elseif b == 3 then
		M.piramide(f, sitio(0, 0.72), k * 0.9)
		M.oasis(f, sitio(2, 0.66), k)
		M.ruinas(f, sitio(4, 0.68), k)
	elseif b == 4 then
		M.cueva(f, sitio(0, 0.62), k)
		M.castillo(f, sitio(2, 0.7), k)
		M.cristales(f, sitio(4, 0.66), k * 1.1)
		M.aurora(f, c, R)
	elseif b == 5 then
		M.partenon(f, sitio(0, 0.68), k * 0.9)
		M.arcoDorado(f, sitio(2, 0.7), k)
		M.fuente(f, sitio(4, 0.64), k * 1.1)
	elseif b == 6 then
		M.volcan(f, sitio(0, 0.72), k * 0.86)
		M.meteorito(f, sitio(2, 0.66), k)
		M.rocasFlotantes(f, sitio(4, 0.66), k)
	elseif b == 7 then
		M.cohete(f, sitio(0, 0.68), k)
		M.antena(f, sitio(2, 0.68), k)
		M.planeta(f, sitio(4, 0.7).Position + V(0, 34, 0), 17, "ff8a3d", "ffd06b", true, 1)
		M.planeta(f, c + V(210, 60, 90), 34, "3da5ff", "9be8ff", false, 2)
		M.planeta(f, c + V(-190, 110, -150), 46, "c04dff", "ff9cf3", true, 3)
		M.planeta(f, c + V(60, 150, -230), 26, "4dffc3", "1f9f86", false, 5)
		M.satelite(f, c + V(-120, 44, 90), 2, 1)
		M.satelite(f, c + V(130, 88, -70), 1.6, 3)
		M.asteroides(f, c, R * 1.75)
		M.nebulosa(f, c)
	elseif b == 8 then
		M.portal(f, sitio(0, 0.7), k)
		M.obelisco(f, sitio(2, 0.68), k)
		M.escaleras(f, sitio(4, 0.68), k)
		for i = 0, 9 do
			local a = i * 0.63
			M.cristalFlotante(f, c + V(math.sin(a) * R * 1.15, 16 + (i % 4) * 9, math.cos(a) * R * 1.15), 1.4 + (i % 3) * 0.6, i)
		end
	end
	local e = {}
	for _, i in { 0, 2, 4 } do
		table.insert(e, (i + 0.5) / Config.Aparicion.puntosIsla * math.pi * 2 + b)
	end
	detalles(f, b, c, R, 18, 0.9 + b * 0.05, b, e)
end

function BiomeService.iniciar(): Folder
	PhysicsService:RegisterCollisionGroup("Isla")
	PhysicsService:RegisterCollisionGroup("Subiendo") -- el personaje al subir atraviesa las islas
	PhysicsService:CollisionGroupSetCollidable("Isla", "Subiendo", false)
	local mundo = Instance.new("Folder")
	mundo.Name = "Mundo"
	local cfg = Config.Aparicion
	for b, B in Config.Biomas do
		local f = Instance.new("Folder")
		f.Name = b .. "_" .. B.nombre
		f.Parent = mundo
		local centro = V(0, B.y, 0)
		if b == 1 then
			pradera(f)
		else
			local a = b * 2.1
			centro = V(math.sin(a) * 42, B.y, math.cos(a) * 42)
			isla(f, b, centro, B.radio)
			colgantes(f, b, centro, B.radio)
			monumentos(f, b, centro, B.radio)
		end
		BiomeService.Centros[b] = centro
		if b > 1 then
			table.insert(islas, { pos = centro, r = B.radio, b = b, centro = true })
		end
		for i = 1, cfg.puntosIsla do
			local a = i / cfg.puntosIsla * 6.28 + b
			local r = B.radio * 0.46
			table.insert(BiomeService.Puntos, { bioma = b, pos = centro + V(math.sin(a) * r, 0, math.cos(a) * r), suerte = 0, radio = B.radio * 0.2, obstaculos = {} })
		end
		-- islotes entre este bioma y el siguiente: cuanto más altos, más suerte
		local techo = if Config.Biomas[b + 1] then Config.Biomas[b + 1].y else B.y + 165
		for i = 1, cfg.islotes do
			local t = 0.12 + (i - 1) / (cfg.islotes - 1) * 0.68
			local a = b * 0.9 + i * 2.4
			local r = 78 + b * 5 + (i % 2) * 26
			local pos = V(math.sin(a) * r, B.y + (techo - B.y) * t, math.cos(a) * r)
			local R = 15 + b * 3
			isla(f, b, pos, R)
			detalles(f, b, pos, R, 4, 0.75 + b * 0.05, i * 1.3)
			table.insert(BiomeService.Puntos, { bioma = b, pos = pos, suerte = cfg.suerteAltura * t, radio = R * 0.4, obstaculos = {} })
			table.insert(islas, { pos = pos, r = R, b = b })
		end
	end
	-- nubes para que la subida tenga referencias de velocidad
	local nubes = Instance.new("Folder")
	nubes.Name = "Nubes"
	nubes.Parent = mundo
	for i = 1, 24 do
		local a, r, y = azar:NextNumber(0, 6.28), azar:NextNumber(265, 450), 80 + i * 58 + azar:NextNumber(-15, 15)
		local k = azar:NextNumber(1, 2)
		local p, m = Kit.obra(nubes, "Nube", CF(math.sin(a) * r, y, math.cos(a) * r) * A(0, a, 0), k)
		-- capas superpuestas, más anchas abajo y más claras arriba: volumen sin mallas
		-- { x, y, z, ancho, alto, fondo }
		for j, d in { { 0, 0, 0, 54, 9, 24 }, { -15, 6, 3, 24, 16, 22 }, { 5, 9, -2, 28, 22, 24 }, { 20, 4, 3, 20, 13, 18 }, { -4, 18, 1, 16, 12, 14 }, { 12, 16, -5, 12, 9, 12 }, { -26, 2, -2, 14, 9, 14 } } do
			p(V(d[4], d[5], d[6]), V(d[1], d[2], d[3]), BLANCO:Lerp(Color3.fromHex("c4d4f2"), math.clamp(0.5 - d[2] * 0.028, 0, 0.5)), { nombre = "Nube", sombra = false, transp = 0.06, rot = A(0, (j % 3 - 1) * 0.2, 0) })
		end
		Kit.animar(m, "Flota", { Amp = 5, Vel = 0.16, Fase = i, Centro = m:GetPivot(), Deriva = 0.004 + (i % 3) * 0.002 })
	end
	-- torre de carreras detrás de una arboleda, entre dos bases
	local at = 1.5 * math.pi * 2 / Config.Bases.cantidad
	local torre = CF(math.sin(at) * 184, 0, math.cos(at) * 184) * A(0, at, 0)
	ChallengeService.construir(mundo, torre)
	for y = 10, 150, 20 do
		table.insert(ExplorationService.ocupado, { pos = torre.Position + V(0, y, 0), r = 26 })
	end
	mundo.Parent = workspace
	BiomeService.medir(mundo)
	ExplorationService.construir(mundo, BiomeService.Centros, islas, function(b)
		-- un punto del bioma despejado y apartado del centro
		local mejor, libre = BiomeService.Centros[b], -1
		for i = 0, 59 do
			local a, r = i * 2.4, Config.Biomas[b].radio * (0.35 + (i % 5) * 0.08) * (if b == 1 then 2.1 else 1)
			local q = BiomeService.Centros[b] + V(math.sin(a) * r, 0, math.cos(a) * r)
			local d = math.huge
			for _, o in BiomeService.obstaculosCerca(q, 14) do
				d = math.min(d, BiomeService.distancia(o, q))
			end
			if d > libre then
				mejor, libre = q, d
			end
		end
		return mejor
	end)
	return mundo
end
BiomeService.Tableros = CF()

-- ---------- sitios despejados: ningún animal aparece ni camina dentro de un objeto
local solidos: { { cf: CFrame, medio: Vector3, r: number, abajo: number, arriba: number } } = {}

-- Distancia horizontal de un punto a la caja (0 = dentro).
function BiomeService.distancia(o: Obstaculo, pos: Vector3): number
	local q = o.cf:PointToObjectSpace(Vector3.new(pos.X, o.cf.Position.Y, pos.Z))
	return Vector3.new(math.max(0, math.abs(q.X) - o.medio.X), 0, math.max(0, math.abs(q.Z) - o.medio.Z)).Magnitude
end

function BiomeService.obstaculosCerca(pos: Vector3, radio: number): { Obstaculo }
	local r = {}
	for _, s in solidos do
		if s.abajo < pos.Y + 9 and s.arriba > pos.Y + 0.9 and (Vector3.new(s.cf.Position.X, pos.Y, s.cf.Position.Z) - pos).Magnitude < radio + s.r then
			table.insert(r, { cf = s.cf, medio = s.medio })
		end
	end
	return r
end

function BiomeService.medir(mundo: Instance)
	for _, p in mundo:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.9 and math.max(p.Size.X, p.Size.Y, p.Size.Z) > 1.2 then
			local cf, m = p.CFrame, p.Size / 2
			local x, y, z = cf.XVector, cf.YVector, cf.ZVector
			local alto = math.abs(x.Y) * m.X + math.abs(y.Y) * m.Y + math.abs(z.Y) * m.Z
			-- caja alineada al eje vertical que envuelve a la pieza, aunque esté inclinada o tumbada
			local derecho = math.abs(y.Y) > 0.98
			local medio = if derecho then m else Vector3.new(math.abs(x.X) * m.X + math.abs(y.X) * m.Y + math.abs(z.X) * m.Z, alto, math.abs(x.Z) * m.X + math.abs(y.Z) * m.Y + math.abs(z.Z) * m.Z)
			table.insert(solidos, { cf = if derecho then cf else CF(p.Position), medio = medio, r = Vector3.new(medio.X, 0, medio.Z).Magnitude, abajo = p.Position.Y - alto, arriba = p.Position.Y + alto })
		end
	end
	for _, punto in BiomeService.Puntos do
		punto.obstaculos = BiomeService.obstaculosCerca(punto.pos, punto.radio + 12)
	end
end

-- Hueco libre alrededor de un sitio: distancia al objeto más cercano.
function BiomeService.hueco(punto: Punto, pos: Vector3): number
	local d = math.huge
	for _, o in punto.obstaculos do
		d = math.min(d, BiomeService.distancia(o, pos))
	end
	return d
end

return BiomeService
