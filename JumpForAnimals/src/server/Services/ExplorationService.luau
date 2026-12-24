--!strict
-- Exploración vertical: islas secundarias, cuevas, caminos secretos, parkour, plataformas móviles, anillos,
-- coleccionables, dianas de aterrizaje perfecto y descubrimiento de biomas.
-- El servidor sigue el recorrido de cada jugador: el cliente nunca dice "he cruzado un anillo".
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local HeightMap = require(RS.Shared.HeightMap)
local Remotes = require(RS.Shared.Remotes)
local Kit = require(script.Parent.Kit)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local ExplorationService = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local X = Config.Exploracion
type Esfera = { pos: Vector3, r: number }
export type Anillo = { id: number, b: number, pos: Vector3, r: number }
export type Parkour = { b: number, placas: { Vector3 }, cofre: Vector3 }

ExplorationService.anillos = {} :: { Anillo }
ExplorationService.tesoros = {} :: { { id: string, b: number, pos: Vector3 } }
ExplorationService.dianas = {} :: { { pos: Vector3, b: number } }
ExplorationService.parkours = {} :: { Parkour }
ExplorationService.moviles = {} :: { { de: Vector3, a: Vector3, tam: Vector3 } }
ExplorationService.sitios = {} :: { { pos: Vector3, b: number, r: number, cueva: boolean? } } -- islas donde se puede estar de pie
ExplorationService.ocupado = {} :: { Esfera }
ExplorationService.permisos = {} :: { Esfera } -- sitios a los que se llega escalando, por encima de tu salto
ExplorationService.centros = {} :: { Vector3 }
ExplorationService.alHacer = function(_j: Player, _tipo: string, _b: number) end -- retos por bioma
ExplorationService.alCambiar = function(_j: Player) end

local azar = Random.new(4404)

local function marca(padre: Instance, etiqueta: string, pos: Vector3, tam: Vector3, datos: { [string]: any }): BasePart
	local p = Kit.pieza(padre, tam, CF(pos), "ffffff", { nombre = etiqueta, transp = 1 })
	for k, v in datos do
		p:SetAttribute(k, v)
	end
	p:AddTag(etiqueta)
	return p
end

local function libre(esferas: { Esfera }): boolean
	for _, e in esferas do
		for _, o in ExplorationService.ocupado do
			if (e.pos - o.pos).Magnitude < e.r + o.r then
				return false
			end
		end
	end
	return true
end

-- Prueba sitios al azar (con semilla fija) hasta que todo el conjunto quepa sin tocar nada.
-- ¿Se llega a esta isla desde el borde de su bioma con la potencia que ya alcanza el siguiente? En el aire se avanza a 52.
local function llega(b: number, pos: Vector3, r: number): boolean
	local B, c, G = Config.Biomas[b], ExplorationService.centros[b], workspace.Gravity
	local total = Config.Biomas[b + 1].y - B.y + Config.Salto.margen
	local cae = total - (pos.Y - B.y)
	local vuelo = 52 * (math.sqrt(2 * total / G) + math.min(math.sqrt(2 * cae / G), cae / 100 + 0.6))
	return V(pos.X - c.X, 0, pos.Z - c.Z).Magnitude - (if b == 1 then 190 else B.radio * 0.7) - r < vuelo * 0.95
end

-- eje = centro alrededor del que se busca (en X y Z), para que nada quede demasiado lejos de la subida.
local function buscar(b: number, eje: Vector3, y1: number, y2: number, r1: number, r2: number, generar: (Vector3, Vector3) -> ({ Esfera }, any)): any
	for i = 1, 900 do
		local a, r = azar:NextNumber(0, pi * 2), azar:NextNumber(r1, r2 + i * 0.05)
		local pos = V(eje.X + sin(a) * r, azar:NextNumber(y1, y2), eje.Z + cos(a) * r)
		local lado = if i % 2 == 0 then 1 else -1
		local esferas, datos = generar(pos, V(cos(a) * lado, 0, -sin(a) * lado))
		local vale = true
		for _, q in datos.islas or {} do
			vale = vale and llega(b, q[1], q[2])
		end
		if vale and libre(esferas) then
			for _, e in esferas do
				table.insert(ExplorationService.ocupado, e)
			end
			return datos
		end
	end
	error("no cabe la zona de exploración")
end

local function islita(padre: Instance, b: number, pos: Vector3, R: number)
	local B = Config.Biomas[b]
	local p, m = Kit.obra(padre, "IslaSecundaria", CF(pos), 1)
	for i = 0, 1 do
		p(V(R * 1.6, 3, R * 1.6), V(0, -1.5 - i * 0.03, 0), B.suelo, { nombre = "Suelo", solido = true, rot = A(0, i * pi / 4, 0) })
	end
	p(V(R * 1.62, 0.6, R * 1.62), V(0, -3.2, 0), B.brillo, { neon = true, rot = A(0, 0.4, 0) })
	for i = 0, 2 do
		local r = R * (1.45 - i * 0.42)
		p(V(r, R * 0.32, r), V(0, -3.6 - (i + 0.5) * R * 0.3, 0), B.roca:Lerp(Color3.new(), i * 0.07), { nombre = "Roca", rot = A(0, i * 0.7, 0) })
	end
	table.insert(ExplorationService.sitios, { pos = pos, b = b, r = R })
	return m
end

local function placa(padre: Instance, pos: Vector3, tam: Vector3, color: any, corto: boolean): BasePart
	local p = Kit.pieza(padre, tam, CF(pos - V(0, tam.Y / 2, 0)), color, { nombre = "Placa", solido = true, grupo = "Isla" })
	if corto then
		p:SetAttribute("Corto", true) -- desde aquí el salto es corto
	end
	return p
end

local function cofre(padre: Instance, b: number, id: string, pos: Vector3, giro: number, valida: (Player) -> string?)
	local B = Config.Biomas[b]
	local p, m = Kit.obra(padre, "Cofre", CF(pos) * A(0, giro, 0), 1)
	p(V(3.6, 1.8, 2.4), V(0, 0.9, 0), "8f5f30", { solido = true })
	p(V(3.6, 1.1, 2.4), V(0, 2.3, 0), "b87c40")
	p(V(0.6, 3, 2.5), V(-1.2, 1.5, 0), "ffcf2e")
	p(V(0.6, 3, 2.5), V(1.2, 1.5, 0), "ffcf2e")
	local cierre = p(V(0.9, 0.9, 0.4), V(0, 1.8, -1.3), B.brillo, { neon = true })
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText, pr.ObjectText = "Abrir", "Cofre de " .. B.nombre
	pr.HoldDuration, pr.MaxActivationDistance, pr.RequiresLineOfSight = 0.4, 11, false
	pr.Parent = cierre
	m:SetAttribute("Cofre", id)
	pr.Triggered:Connect(function(j: Player)
		local raiz = j.Character and j.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if raiz and (raiz.Position - pos).Magnitude < 20 then
			ExplorationService.abrir(j, id, b, valida(j))
		end
	end)
end

local usados: { [Player]: { [string]: number } } = {}
local function espera(j: Player, clave: string, seg: number): number
	local u = usados[j]
	if not u then
		u = {}
		usados[j] = u
	end
	local queda = (u[clave] or -1e9) + seg - os.clock()
	if queda <= 0 then
		u[clave] = os.clock()
	end
	return queda
end

local function pagar(p: any, segundos: number, minimo: number): number
	local v = math.floor(math.max(minimo, EconomyService.porSegundo(p) * segundos))
	p.dinero += v
	return v
end
ExplorationService.pagar = pagar

function ExplorationService.abrir(j: Player, id: string, b: number, pega: string?): boolean
	local p = DataService.get(j)
	if not p then
		return false
	end
	if pega then
		Remotes.Aviso:FireClient(j, pega, "mal")
		return false
	end
	if string.sub(id, 1, 1) == "k" then
		ExplorationService.alHacer(j, "parkour", b)
	end
	local queda = espera(j, id, X.cofrePausa)
	if queda > 0 then
		Remotes.Aviso:FireClient(j, "Este cofre se llena otra vez en " .. math.ceil(queda / 60) .. " min.", "mal")
		return false
	end
	local v = pagar(p, X.cofreSegundos, 50 * b)
	local e = 0
	if not p.cofres[id] then
		p.cofres[id] = true
		e = if string.sub(id, 1, 1) == "k" then X.parkourEstrellas else X.cofreEstrellas
		p.estrellas += e
	end
	Remotes.Efecto:FireClient(j, "cofre", v, e)
	ExplorationService.alCambiar(j)
	return true
end

-- ---------- construcción
-- Punto de la subida entre el centro de un bioma y el del siguiente.
function ExplorationService.eje(b: number, t: number): Vector3
	return ExplorationService.centros[b]:Lerp(ExplorationService.centros[b + 1], t)
end
local function tramoParkour(f: Instance, b: number)
	local B, sig = Config.Biomas[b], Config.Biomas[b + 1]
	local H = sig.y - B.y
	local R = 10
	local d = buscar(b, ExplorationService.eje(b, 0.25), B.y + math.max(46, H * 0.16), B.y + H * 0.32, 112, 165, function(pos, dir)
		local esferas, placas = { { pos = pos - V(0, 3, 0), r = R * 1.15 } }, {}
		for i = 1, 7 do
			-- quiebra a los lados para que no sea una línea recta
			local q = pos + dir * (R * 0.8 + 4 + (i - 1) * 8.4) + V(-dir.Z, 0, dir.X) * ((i % 3 - 1) * 3.4) + V(0, 2 + (i - 1) * 4.6, 0)
			table.insert(placas, q)
			table.insert(esferas, { pos = q + V(0, 3, 0), r = 7 })
		end
		local fin = placas[7] + dir * 11 + V(0, 4, 0)
		table.insert(esferas, { pos = fin + V(0, 2, 0), r = 10 })
		return esferas, { pos = pos, placas = placas, fin = fin, dir = dir, islas = { { pos, R }, { fin, 5 } } }
	end)
	islita(f, b, d.pos, R)
	local m = Instance.new("Model")
	m.Name = "Parkour"
	m.Parent = f
	placa(m, d.pos + d.dir * (R * 0.45) + V(0, 0.4, 0), V(6, 0.4, 6), B.brillo, true)
	for i, q in d.placas do
		placa(m, q, V(5, 1, 5), if i % 2 == 0 then B.color:Lerp(Color3.new(1, 1, 1), 0.25) else B.suelo:Lerp(Color3.new(1, 1, 1), 0.5), true)
		table.insert(ExplorationService.permisos, { pos = q, r = 16 })
	end
	placa(m, d.fin, V(11, 1.4, 11), B.suelo, true)
	table.insert(ExplorationService.permisos, { pos = d.fin, r = 18 })
	table.insert(ExplorationService.sitios, { pos = d.fin, b = b, r = 5 })
	local pk: Parkour = { b = b, placas = d.placas, cofre = d.fin }
	table.insert(ExplorationService.parkours, pk)
	cofre(m, b, "k" .. b, d.fin + d.dir * 2.6, math.atan2(d.dir.X, d.dir.Z), function(j)
		return if (ExplorationService.tramos[j] or {})[b] == 3 then nil else "Llega saltando por las plataformas para abrirlo."
	end)
	marca(m, "Senal", d.pos + V(0, 6, 0), V(1, 1, 1), { Texto = "Parkour" })
	return d
end
ExplorationService.tramos = {} :: { [Player]: { [number]: number } }

local function tramoCueva(f: Instance, b: number)
	local B, sig = Config.Biomas[b], Config.Biomas[b + 1]
	local H = sig.y - B.y
	local R = 16
	local d = buscar(b, ExplorationService.eje(b, 0.45), B.y + math.max(60, H * 0.36), B.y + H * 0.55, 112, 170, function(pos, dir)
		local otra = pos + dir * 62 + V(0, 7, 0)
		local esferas = { { pos = pos, r = R * 1.25 }, { pos = otra - V(0, 3, 0), r = 12 } }
		local paso = {}
		for i = 1, 4 do
			local q = pos:Lerp(otra, 0.28 + i * 0.115)
			table.insert(paso, q)
			table.insert(esferas, { pos = q + V(0, 2, 0), r = 5 })
		end
		return esferas, { pos = pos, otra = otra, paso = paso, dir = dir, islas = { { pos, R }, { otra, 10 } } }
	end)
	islita(f, b, d.pos, R)
	ExplorationService.sitios[#ExplorationService.sitios].cueva = true -- techada: ni dianas ni reliquias
	islita(f, b, d.otra, 10)
	-- camino secreto: solo se ve de cerca
	local sec = Instance.new("Model")
	sec.Name = "CaminoSecreto"
	sec.Parent = f
	for i, q in d.paso do
		local p = placa(sec, q, V(4.6, 0.8, 4.6), if i % 2 == 0 then B.brillo else B.color, true)
		p.Transparency = 0.94
		p.CastShadow = false
		p:AddTag("Secreto")
	end
	-- cueva: la boca mira al camino secreto y la tapan unas lianas que se atraviesan
	local cf = CFrame.lookAt(d.pos, d.pos + d.dir)
	local p, m = Kit.obra(f, "Cueva", cf, 1)
	local r1, r2 = B.roca, B.roca:Lerp(Color3.new(1, 1, 1), 0.12)
	p(V(4, 11, 19), V(-9, 5.5, 1), r1, { solido = true, rot = A(0, 0.1, 0) })
	p(V(4, 11, 19), V(9, 5.5, 1), r1, { solido = true, rot = A(0, -0.1, 0) })
	p(V(19, 11, 4), V(0, 5.5, 10), r1, { solido = true })
	p(V(22, 3.4, 22), V(0, 12, 0.6), r2, { solido = true, rot = A(0, 0.12, 0) })
	p(V(16, 3, 15), V(0.8, 14.6, 1.4), B.suelo, { rot = A(0, 0.5, 0) })
	p(V(7, 4, 6), V(-2, 17, 2), r1, { rot = A(0, 0.9, 0) })
	p(V(4.6, 7, 3), V(-5.4, 3.5, -8.6), r2, { solido = true, rot = A(0, 0.3, 0) })
	p(V(4.6, 7, 3), V(5.4, 3.5, -8.6), r2, { solido = true, rot = A(0, -0.3, 0) })
	for i = -2, 2 do
		p(V(1.1, 7 - math.abs(i) * 0.8, 0.5), V(i * 1.35, 7, -9.4), if i % 2 == 0 then B.brillo:Lerp(Color3.new(), 0.3) else B.color, { sombra = false })
	end
	for i, x in { -6, 6 } do
		local luz = p(V(1.1, 3, 1.1), V(x, 1.5, 6), B.brillo, { neon = true, rot = A(0, i, 0.25) })
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = B.brillo, 20, 1.6, false
		l.Parent = luz
	end
	cofre(m, b, "c" .. b, (cf * CF(3.4, 0, 6)).Position, math.atan2(d.dir.X, d.dir.Z) + pi, function()
		return nil
	end)
	d.dentro = (cf * CF(-3.6, 0, 4)).Position
	return d
end

local function movil(f: Instance, b: number, de: Vector3, a: Vector3, periodo: number)
	local tam = V(9, 1.2, 9)
	local p = placa(f, de, tam, Config.Biomas[b].brillo:Lerp(Color3.new(1, 1, 1), 0.45), false)
	p.Name = "PlataformaMovil"
	p:SetAttribute("De", de - V(0, tam.Y / 2, 0))
	p:SetAttribute("A", a - V(0, tam.Y / 2, 0))
	p:SetAttribute("Periodo", periodo)
	p:AddTag("Movil")
	table.insert(ExplorationService.moviles, { de = de, a = a, tam = tam })
	for i = 0, 3 do
		table.insert(ExplorationService.permisos, { pos = de:Lerp(a, i / 3), r = 18 })
	end
end

local function tramoMovil(f: Instance, b: number)
	local B, sig = Config.Biomas[b], Config.Biomas[b + 1]
	local H = sig.y - B.y
	local d = buscar(b, ExplorationService.eje(b, 0.65), B.y + H * 0.58, B.y + H * 0.76, 108, 160, function(pos, dir)
		local nido = pos + dir * 66
		return {
			{ pos = pos - V(0, 3, 0), r = 12 }, { pos = nido - V(0, 2, 0), r = 9 },
			{ pos = pos + dir * 24, r = 8 }, { pos = pos + dir * 38, r = 8 }, { pos = pos + dir * 50, r = 7 },
			{ pos = pos - dir * 17 + V(0, 4, 0), r = 8 }, { pos = pos - dir * 17 + V(0, 18, 0), r = 9 }, { pos = pos - dir * 27 + V(0, 22, 0), r = 7 },
		}, { pos = pos, nido = nido, dir = dir, islas = { { pos, 10 }, { nido, 7 }, { pos - dir * 26 + V(0, 20, 0), 4 } } }
	end)
	islita(f, b, d.pos, 10)
	islita(f, b, d.nido, 7)
	movil(f, b, d.pos + d.dir * 17, d.pos + d.dir * 51, 9)
	movil(f, b, d.pos - d.dir * 16 + V(0, 0.5, 0), d.pos - d.dir * 16 + V(0, 20, 0), 8)
	d.alto = d.pos - d.dir * 26 + V(0, 20, 0)
	placa(f, d.alto, V(8, 1.2, 8), B.suelo, false)
	table.insert(ExplorationService.sitios, { pos = d.alto, b = b, r = 4 })
	table.insert(ExplorationService.permisos, { pos = d.alto, r = 16 })
	return d
end

-- centros = centro de cada bioma, islas = { pos, r, b } de todas las que ya existían, limpio(b) = un punto despejado del bioma
function ExplorationService.construir(mundo: Instance, centros: { Vector3 }, islas: { any }, limpio: (number) -> Vector3)
	ExplorationService.centros = centros
	for _, i in islas do
		table.insert(ExplorationService.ocupado, { pos = i.pos - V(0, i.r * 0.2, 0), r = i.r * 1.08 })
		if not i.centro then
			table.insert(ExplorationService.sitios, { pos = i.pos, b = i.b, r = i.r })
		end
	end
	local carpeta = Instance.new("Folder")
	carpeta.Name = "Exploracion"
	carpeta.Parent = mundo
	local function tesoro(b: number, i: number, pos: Vector3)
		local id = b .. "_" .. i
		marca(carpeta, "Tesoro", pos + V(0, 2.6, 0), V(2, 2, 2), { Id = id, Bioma = b })
		table.insert(ExplorationService.tesoros, { id = id, b = b, pos = pos + V(0, 2.6, 0) })
	end
	for b = 1, 7 do
		local f = Instance.new("Folder")
		f.Name = "Tramo" .. b
		f.Parent = carpeta
		-- los anillos van primero: marcan la subida directa y se quedan con el sitio del centro
		local B, sig = Config.Biomas[b], Config.Biomas[b + 1]
		for i = 1, X.anillos do
			local t = 0.16 + (i - 1) * 0.13
			local eje = centros[b]:Lerp(centros[b + 1], t)
			local y = B.y + (sig.y - B.y) * t
			local pos = buscar(b, Vector3.zero, y - 6, y + 6, 0, 45, function(q)
				local c = V(eje.X + q.X, q.Y, eje.Z + q.Z)
				return { { pos = c, r = X.anilloRadio + 2 } }, { pos = c }
			end).pos
			local id = #ExplorationService.anillos + 1
			table.insert(ExplorationService.anillos, { id = id, b = b, pos = pos, r = X.anilloRadio })
			marca(f, "AnilloSalto", pos, V(1, 1, 1), { Id = id, Bioma = b, Radio = X.anilloRadio })
		end
		local k = tramoParkour(f, b)
		local c = tramoCueva(f, b)
		local m = tramoMovil(f, b)
		tesoro(b, 1, c.dentro)
		tesoro(b, 2, k.pos - k.dir * 5)
		tesoro(b, 3, c.otra)
		tesoro(b, 4, m.nido)
		tesoro(b, 5, limpio(b))
	end
	-- la Dimensión Secreta es la última: los suyos están en sus islotes
	local n = 0
	for _, i in islas do
		if i.b == 8 and not i.centro and n < 4 then
			n += 1
			tesoro(8, n, i.pos + V(i.r * 0.5, 0, 0))
		end
	end
	tesoro(8, 5, limpio(8))
	-- dianas en todos los sitios donde se puede caer
	local function diana(pos: Vector3, b: number)
		table.insert(ExplorationService.dianas, { pos = pos, b = b })
		marca(carpeta, "Diana", pos, V(1, 1, 1), { Bioma = b })
	end
	for b = 2, 8 do
		diana(centros[b] + V(0, 0.4, 0), b)
	end
	for i = 0, 6, 2 do -- en los caminos de la Pradera
		local a = i * pi / 4
		diana(V(sin(a) * 62, 0.45, cos(a) * 62), 1)
	end
	for _, s in ExplorationService.sitios do
		if s.r >= 7 and not s.cueva then
			diana(s.pos, s.b)
		end
	end
end

-- ---------- seguimiento de cada jugador
type Estado = { pos: Vector3, tope: number, combo: number, comboT: number, serie: { [number]: boolean } }
local estados: { [Player]: Estado } = {}

function ExplorationService.permitido(pos: Vector3): boolean
	for _, e in ExplorationService.permisos do
		if (e.pos - pos).Magnitude < e.r then
			return true
		end
	end
	return false
end

local function anillo(j: Player, p: any, e: Estado, r: Anillo)
	if espera(j, "a" .. r.id, X.anilloPausa) > 0 then
		return
	end
	e.serie[r.id] = true
	local n = 0
	for _, o in ExplorationService.anillos do
		if o.b == r.b and e.serie[o.id] then
			n += 1
		end
	end
	local v = pagar(p, X.anilloSegundos, 5 * r.b)
	if n == X.anillos then
		v += pagar(p, X.serieSegundos, 20 * r.b)
		for _, o in ExplorationService.anillos do
			if o.b == r.b then
				e.serie[o.id] = nil
			end
		end
	end
	Remotes.Efecto:FireClient(j, "anillo", n, v, r.id)
	ExplorationService.alHacer(j, "anillo", r.b)
end

local function aterrizar(j: Player, p: any, e: Estado, pies: Vector3): boolean
	for i, d in ExplorationService.dianas do
		local q = pies - d.pos
		if math.abs(q.Y) < 2 and V(q.X, 0, q.Z).Magnitude <= X.perfectoRadio then
			e.combo = if os.clock() - e.comboT < X.comboDura then math.min(X.comboMax, e.combo + 1) else 1
			e.comboT = os.clock()
			local v = 0
			if espera(j, "d" .. i, X.perfectoPausa) <= 0 then
				v = pagar(p, X.perfectoSegundos * e.combo, 5 * d.b * e.combo)
				p.perfectos += 1
			end
			Remotes.Efecto:FireClient(j, "perfecto", e.combo, v)
			ExplorationService.alHacer(j, "perfecto", d.b)
			return true
		end
	end
	return false
end

-- Un paso para un jugador. pos = posición de su raíz.
function ExplorationService.seguir(j: Player, pos: Vector3)
	local p = DataService.get(j)
	if not p then
		return
	end
	local e = estados[j]
	if not e then
		estados[j] = { pos = pos, tope = pos.Y, combo = 0, comboT = 0, serie = {} }
		return
	end
	local antes = e.pos
	e.pos = pos
	local d = pos - antes
	if V(d.X, 0, d.Z).Magnitude > 60 then
		e.tope = pos.Y -- teletransporte: no cuenta
		return
	end
	-- anillos: se mira si el segmento recorrido atraviesa su plano por dentro
	if math.abs(d.Y) > 0.5 then
		for _, r in ExplorationService.anillos do
			if (antes.Y - r.pos.Y) * (pos.Y - r.pos.Y) <= 0 then
				local q = antes + d * ((r.pos.Y - antes.Y) / d.Y) - r.pos
				if V(q.X, 0, q.Z).Magnitude < r.r + 1.5 then
					anillo(j, p, e, r)
				end
			end
		end
	end
	for _, t in ExplorationService.tesoros do
		if not p.tesoros[t.id] and (t.pos - pos).Magnitude < 5.5 then
			p.tesoros[t.id] = true
			p.estrellas += X.tesoroEstrellas
			local n = 0
			for i = 1, Config.Tesoros.porZona do
				n += if p.tesoros[t.b .. "_" .. i] then 1 else 0
			end
			local completa = n == Config.Tesoros.porZona and not p.zonas["zona" .. t.b]
			if completa then
				p.zonas["zona" .. t.b] = true
				p.estrellas += X.zonaEstrellas
				p.catalogo["trofeo" .. t.b] = true
			end
			Remotes.Efecto:FireClient(j, "tesoro", t.id, n, completa)
			ExplorationService.alCambiar(j)
		end
	end
	-- parkour: hay que pasar por el principio, la mitad y el final
	local tr = ExplorationService.tramos[j]
	if not tr then
		tr = {}
		ExplorationService.tramos[j] = tr
	end
	for _, k in ExplorationService.parkours do
		if math.abs(k.placas[4].Y - pos.Y) < 60 then
			for paso, i in { 1, 4, 7 } do
				if (tr[k.b] or 0) == paso - 1 and (k.placas[i] + V(0, 3, 0) - pos).Magnitude < 6 then
					tr[k.b] = paso
				end
			end
		end
	end
	e.tope = math.max(e.tope, pos.Y)
	if math.abs(d.Y) < 0.5 then -- está apoyado
		local pies = pos - V(0, 3, 0)
		if e.tope - pos.Y >= X.perfectoCaida then
			aterrizar(j, p, e, pies)
		end
		e.tope = pos.Y
		local b = HeightMap.biomaEn(pies.Y)
		local c = ExplorationService.centros[b]
		if b > p.vistos and math.abs(pies.Y - Config.Biomas[b].y) < 3 and V(pies.X - c.X, 0, pies.Z - c.Z).Magnitude < Config.Biomas[b].radio then
			local estrellas = 0
			for i = p.vistos + 1, b do
				estrellas += i * X.bioma
			end
			p.vistos = b
			p.estrellas += estrellas
			Remotes.Efecto:FireClient(j, "bioma", b, estrellas, c)
			ExplorationService.alCambiar(j)
		end
	end
end

function ExplorationService.olvidar(j: Player)
	estados[j], usados[j], ExplorationService.tramos[j] = nil, nil, nil
end

function ExplorationService.iniciar(centros: { Vector3 })
	ExplorationService.centros = centros
	task.spawn(function()
		while true do
			task.wait(0.1)
			for _, j in Players:GetPlayers() do
				local r = j.Character and j.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if r then
					ExplorationService.seguir(j, r.Position)
				end
			end
		end
	end)
end

return ExplorationService
