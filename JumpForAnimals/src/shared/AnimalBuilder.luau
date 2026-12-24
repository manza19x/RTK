--!strict
-- Monta un animal a partir de su plantilla y lo anima por grupos (cabeza, alas, mandíbula...).
-- Opcional: si existe ReplicatedStorage.AnimalesMesh/<id> con las mallas FBX importadas, usa una malla por grupo.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Economy = require(script.Parent.Economy)
local Gestos = require(script.Parent.Gestos)
local Builder = {}

export type Vivo = {
	modelo: Model, id: string, altura: number, ancho: number,
	raices: { BasePart }, nombres: { string }, pivotes: { Vector3 }, origen: CFrame, desfase: number,
	ojos: { BasePart }, iris: { BasePart }, cerrado: boolean, piel: { BasePart }, mutacion: string?, tono: number,
	cabeza: number, alas: number, dormido: boolean, visto: number, -- los ajusta la conducta de cada especie
	andando: number, atento: number, -- 0..1, los ajusta quien lo anima
}

type Datos = { origen: Vector3, tam: Vector3, grupos: { { nombre: string, pivote: Vector3, partes: { BasePart } } } }
local cache: { [string]: Datos } = {}

local function plantilla(id: string): Datos
	local listo = cache[id]
	if listo then
		return listo
	end
	local carpeta = ReplicatedStorage:FindFirstChild("AnimalesMesh")
	local mallas = carpeta and carpeta:FindFirstChild(id)
	local molde = ReplicatedStorage:WaitForChild("Animales"):FindFirstChild(id, true)
	assert(molde, "Falta el modelo de " .. id)
	local origen = ((molde :: any).Datos.Origen :: Vector3Value).Value
	local d: Datos = { origen = origen, tam = Vector3.zero, grupos = {} }
	local alto, ancho = 0, 0
	for _, g in molde:GetChildren() do
		if g:IsA("Model") then
			local pv = (g:FindFirstChild("Pivote") :: Vector3Value).Value - origen
			local partes = {}
			for _, p in g:GetChildren() do
				if p:IsA("BasePart") then
					table.insert(partes, p)
					if g.Name ~= "Aura" and g.Name ~= "Halo" then
						local r = p.Position - origen
						local m = p.Size.Magnitude / 2
						alto = math.max(alto, r.Y + p.Size.Y / 2)
						ancho = math.max(ancho, math.abs(r.X) + m * 0.7, math.abs(r.Z) + m * 0.7)
					end
				end
			end
			local malla = mallas and mallas:FindFirstChild(g.Name, true)
			if malla and malla:IsA("MeshPart") then
				local cf, tam = g:GetBoundingBox()
				local m = malla:Clone()
				m.Size = tam
				m.CFrame = CFrame.new(cf.Position)
				partes = { m }
			end
			table.insert(d.grupos, { nombre = g.Name, pivote = pv, partes = partes })
		end
	end
	d.tam = Vector3.new(ancho * 2, alto, ancho * 2)
	cache[id] = d
	return d
end

function Builder.tamano(clave: string): Vector3
	local a = Economy.leer(clave)
	return plantilla(if a then a.id else clave).tam
end

-- Cambia el aspecto de una pieza según la mutación.
local function mutar(p: BasePart, m: string, n: number)
	if p.Name == "Ojo" or p.Name == "Iris" or p.Name == "Destello" then
		return
	end
	local h, s, v = p.Color:ToHSV()
	if m == "Golden" then
		p.Color = Color3.fromHSV(0.12 + v * 0.02, 0.62 + (1 - v) * 0.3, 0.62 + v * 0.38)
		p.Reflectance = 0.16
	elseif m == "Diamond" then
		p.Color = Color3.fromHSV(0.51 + h * 0.04, 0.2 + (1 - v) * 0.4, 0.78 + v * 0.22)
		p.Reflectance = 0.28
	elseif m == "Rainbow" then
		p.Color = Color3.fromHSV((n * 0.037) % 1, 0.55 + s * 0.2, 0.8 + v * 0.2)
	elseif m == "Galaxy" then
		p.Color = if p.Material == Enum.Material.Neon or n % 6 == 0 then Color3.fromHSV(0.75 + (n % 5) * 0.045, 0.6, 1) else Color3.fromHSV(0.7 + v * 0.08, 0.72, 0.2 + v * 0.3)
		if n % 6 == 0 then
			p.Material = Enum.Material.Neon
		end
	end
end

-- Nivel de detalle bajo: solo las piezas que dan forma, sin studs ni detalles.
local function esencial(p: BasePart, umbral: number): boolean
	if p.Name == "Ojo" or p.Name == "Iris" then
		return true -- sin ojos dejaría de parecer un animal
	end
	return p.Name ~= "Stud" and p.Name ~= "Destello" and p.Size.X * p.Size.Y * p.Size.Z >= umbral
end

-- clave: "Perro" o "Perro#Golden". escala: multiplicador del modelo.
-- quieto = true para ViewportFrame (sin soldaduras ni aura). simple = true para verlo de lejos.
function Builder.crear(clave: string, escala: number, quieto: boolean?, simple: boolean?): Vivo
	local animal, mut = Economy.leer(clave)
	assert(animal, "animal desconocido")
	local id = animal.id
	local d = plantilla(id)
	local umbral = 0
	if simple then
		-- el umbral deja unas 16 piezas por animal
		local vol = {}
		for _, g in d.grupos do
			for _, p in g.partes do
				if p.Name ~= "Stud" and p.Name ~= "Destello" then
					table.insert(vol, p.Size.X * p.Size.Y * p.Size.Z)
				end
			end
		end
		table.sort(vol, function(a, b)
			return a > b
		end)
		umbral = vol[math.min(16, #vol)]
	end
	local cuenta = 0
	local modelo = Instance.new("Model")
	modelo.Name = id
	local v: Vivo = { modelo = modelo, id = clave, altura = d.tam.Y * escala, ancho = d.tam.X * escala, raices = {}, nombres = {}, pivotes = {}, origen = CFrame.new(), desfase = math.random() * 10,
		ojos = {}, iris = {}, cerrado = false, piel = {}, mutacion = mut and mut.id or nil, tono = 0, cabeza = 0, alas = 0, dormido = false, visto = 1, andando = 0, atento = 0 }
	for _, g in d.grupos do
		if (quieto or simple) and (g.nombre == "Aura" or (simple and g.nombre == "Halo")) then
			continue
		end
		local raiz: BasePart? = nil
		if not quieto then
			local r = Instance.new("Part")
			r.Name = g.nombre
			r.Size = Vector3.new(0.2, 0.2, 0.2)
			r.Transparency = 1
			r.Anchored, r.CanCollide, r.CanTouch, r.CanQuery = true, false, false, false
			r.CFrame = CFrame.new(g.pivote * escala)
			r.Parent = modelo
			raiz = r
		end
		for _, p in g.partes do
			if simple and not esencial(p, umbral) then
				continue
			end
			local q = p:Clone()
			cuenta += 1
			if mut then
				mutar(q, mut.id, cuenta)
				table.insert(v.piel, q)
			end
			if q.Name == "Ojo" then
				table.insert(v.ojos, q)
			elseif q.Name == "Iris" or q.Name == "Destello" then
				table.insert(v.iris, q)
			end
			q.Size = p.Size * escala
			q.CFrame = CFrame.new((p.Position - d.origen) * escala) * p.CFrame.Rotation
			q.CanCollide, q.CanTouch, q.CanQuery = false, false, false
			if simple then
				q.CastShadow = false
			end
			q.Parent = modelo
			if raiz then
				q.Massless = true
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = raiz, q
				w.Parent = q
				q.Anchored = false
			end
		end
		if raiz then
			table.insert(v.raices, raiz)
			table.insert(v.nombres, g.nombre)
			table.insert(v.pivotes, g.pivote * escala)
		end
	end
	return v
end

local sin, cos, max, abs = math.sin, math.cos, math.max, math.abs
local PLANO = { Medusa = true, Manta = true, DragonCosmico = true, Quimera = true, Serafin = true, Cuervo = true, Tortuga = true, Ballena = true }

type Gesto = { eje: string, amp: number, vel: number, forma: string }
local gestos: { [string]: { [string]: { Gesto } } } = {}
for id, lista in Gestos do
	gestos[id] = {}
	for _, texto in lista do
		local g, eje, amp, vel, forma = string.match(texto, "^(%w+) (%a) ([%d%.]+) (%-?[%d%.]+) (%a)$")
		assert(g and eje and forma, "gesto mal escrito: " .. id)
		gestos[id][g] = gestos[id][g] or {}
		table.insert(gestos[id][g], { eje = eje, amp = tonumber(amp) or 0, vel = tonumber(vel) or 1, forma = forma })
	end
end
Builder.gestos = gestos

local function gesto(g: Gesto, t: number): number
	if g.forma == "s" then
		return sin(t * g.vel) * g.amp
	elseif g.forma == "p" then
		-- solo en la cresta de una onda lenta: el gesto aparece cada pocos segundos
		return max(0, sin(t * g.vel) - 0.55) / 0.45 * g.amp
	end
	return if sin(t * 0.9) > 0.35 then sin(t * g.vel * 2) * g.amp else 0
end

-- Devuelve la rotación (x, y, z) de un grupo en el instante k. Mismas animaciones que la página de muestra.
local function giro(n: string, k: number, e: string, id: string): (number, number, number)
	local S, C = sin(k), cos(k)
	local up = max(0, S)
	local lado = if string.sub(n, -1) == "L" then 1 elseif string.sub(n, -1) == "R" then -1 else 0
	local num = tonumber(string.match(n, "%d")) or 1
	if n == "Halo" then
		return 0, 0, k * 0.16
	elseif n == "Aura" then
		return S * 0.05, k * 0.28, 0
	elseif n == "Orb2" then
		return if id == "Leon" then 0 else 0, if id == "Leon" then 0 else -k * 0.25, if id == "Leon" then -k * 0.25 else 0.14
	elseif n == "Orb" then
		if PLANO[id] then
			return 0, k * 0.35, 0
		end
		return 0, 0, k * 0.35
	elseif string.sub(n, 1, 3) == "Jaw" then
		return -0.1 - max(0, sin(k + num * 1.7 - 1.7)) * 0.26, 0, 0
	elseif string.sub(n, 1, 3) == "Seg" then
		return 0, cos(k - num * 0.75) * 0.14, 0
	elseif string.sub(n, 1, 4) == "Tent" then
		local w = sin(k + num * 1.4) * 0.2
		return w * 0.7, 0, w * lado
	elseif string.sub(n, 1, 4) == "Head" and num > 1 then
		return sin(k + num * 1.3) * 0.09, cos(k * 0.8 + num) * 0.12, sin(k * 0.7 + num * 2) * 0.06
	elseif string.sub(n, 1, 4) == "Wing" then
		if e == "fly" then
			return 0, 0, (sin(k * 2.2 - (num - 1) * 0.6) * 0.42 - 0.08) * lado
		elseif e == "flap" then
			return 0, 0, (sin(k * 3) * 0.35 - 0.2) * lado
		elseif e == "hoverwings" then
			return 0, 0.1 * lado, (-0.25 + sin(k * 9) * 0.12) * lado
		elseif e == "pound" then
			return -max(0, sin(k * 3) * lado) * 0.6, 0, 0
		elseif e == "claws" then
			return 0, S * 0.2 * lado, 0
		elseif e == "slam" or e == "wobble" then
			return max(0, S * lado), 0, 0
		elseif e == "waddle" then
			return 0, 0, -up * 0.5 * lado
		end
		return 0, 0, sin(k - (num - 1) * 0.7) * (if e == "float" or e == "swim" or e == "gallop" then 0.32 else 0.12) * lado
	elseif string.sub(n, 1, 3) == "Leg" then
		local diag = if n == "LegFL" or n == "LegBR" then 1 else -1
		if e == "prowl" or e == "crawl" then
			return S * 0.32 * diag, 0, 0
		elseif e == "gallop" then
			return sin(k * 2) * 0.4 * (if string.sub(n, 4, 4) == "F" then 1 else -1), 0, 0
		elseif (e == "stomp" and n == "LegFL") or (e == "charge" and n == "LegFL") then
			return -up * 0.5, 0, 0
		elseif e == "hop" and string.sub(n, 4, 4) == "B" then
			return -up * 0.5, 0, 0
		end
		return 0, 0, 0
	elseif n == "Head" then
		if e == "headspin" then
			return 0, sin(k * 0.5) * 1.4, 0
		elseif e == "alert" then
			return 0, math.sign(S) * math.min(1, abs(S) * 4) * 0.45, 0
		elseif e == "chew" then
			return sin(k * 3) * 0.05, S * 0.1, 0
		elseif e == "charge" then
			return -up * 0.25, 0, 0
		elseif e == "slither" then
			return 0, S * 0.3, C * 0.1
		end
		return S * 0.06, C * 0.1, 0
	elseif n == "Tail2" then
		return if id == "Cocodrilo" then -up * 0.25 else -up * 0.35, S * 0.1, 0
	elseif n == "Tail" then
		return if e == "fan" then S * 0.09 - 0.1 else 0, if e == "wag" then sin(k * 4) * 0.6 else S * 0.25, 0
	elseif n == "Extra" then
		return 0, if id == "Escarabajo" then 0 else k * 0.4, if id == "Escarabajo" then k * 0.4 else 0
	end
	return 0, 0, 0
end

-- Añade a las listas las raíces y sus CFrame para moverlas todas juntas con BulkMoveTo.
function Builder.animar(v: Vivo, t: number, partes: { BasePart }, cfs: { CFrame })
	local a = Economy.PorId[v.modelo.Name]
	local e = a.estilo
	local k = (t + v.desfase) * 2.2 * a.ritmo
	local alto = 0
	if e == "fly" then
		alto = 0.05 - sin(k * 2.2) * 0.03
	elseif e == "float" or e == "swim" or e == "hoverwings" then
		alto = 0.06 + sin(k) * 0.04
	elseif e == "hop" or e == "swing" then
		alto = max(0, sin(k)) * 0.14
	elseif e == "gallop" then
		alto = max(0, sin(k * 2)) * 0.05
	end
	alto += abs(sin(t * 9 * a.ritmo ^ 0.5 + v.desfase)) * 0.035 * v.andando + max(0, sin(t * 6)) * 0.05 * v.atento * (if a.bioma < 5 then 1 else 0.2)
	local base = v.origen * CFrame.new(0, alto * v.altura, 0)
	local propios = gestos[a.id]
	if e == "waddle" or e == "wobble" then
		base *= CFrame.Angles(0, 0, sin(k) * 0.1)
	end
	for i, raiz in v.raices do
		local n = v.nombres[i]
		local x, y, z = giro(n, k, e, a.id)
		local suyos = propios and propios[n]
		if suyos then
			local quieto = 1 - v.andando * 0.8 -- al caminar manda el paso
			for _, g in suyos do
				local d = gesto(g, t + v.desfase) * quieto
				if g.eje == "x" then
					x += d
				elseif g.eje == "y" then
					y += d
				else
					z += d
				end
			end
		end
		if v.andando > 0.01 then
			local pata = string.sub(n, 1, 3) == "Leg"
			if pata then -- paso en diagonal
				local s = if n == "LegFL" or n == "LegBR" then 1 else -1
				x += (sin(t * 9 * a.ritmo ^ 0.5 + v.desfase) * 0.55 * s - x) * v.andando
			elseif n == "Tail" then
				y += sin(t * 7) * 0.2 * v.andando
			end
		end
		if v.cabeza ~= 0 and string.sub(n, 1, 4) == "Head" then
			x += v.cabeza
		elseif v.alas > 0.01 and string.sub(n, 1, 4) == "Wing" then -- aletea fuerte
			z += sin(t * 11 + v.desfase) * 0.75 * v.alas * (if string.sub(n, -1) == "L" then 1 else -1)
		end
		if v.atento > 0.01 and string.sub(n, 1, 4) == "Head" then
			-- mira al jugador: levanta la cabeza y la ladea con curiosidad
			x += 0.16 * v.atento
			z += sin(t * 2.4 + v.desfase) * 0.16 * v.atento
		elseif v.atento > 0.01 and string.sub(n, 1, 3) == "Jaw" and a.bioma >= 5 then
			x -= max(0, sin(t * 5)) * 0.3 * v.atento -- los monstruos gruñen
		end
		local p = v.pivotes[i]
		if string.sub(n, 1, 3) == "Seg" then
			local s = tonumber(string.sub(n, 4)) or 1
			p += Vector3.new(sin(k - s * 0.75) * s * 0.012, cos(k - s * 0.6) * s * 0.005, 0) * v.altura
		end
		table.insert(partes, raiz)
		table.insert(cfs, base * CFrame.new(p) * CFrame.Angles(x, y, z))
	end
end

-- Parpadeo: cada animal a su ritmo. Solo toca las piezas cuando cambia de estado.
function Builder.parpadear(v: Vivo, t: number)
	local c = v.dormido or (t + v.desfase * 3) % (3 + v.desfase * 0.25) < 0.13
	if c == v.cerrado then
		return
	end
	v.cerrado = c
	for _, p in v.iris do
		p.Transparency = if c then 1 else 0
	end
	for _, p in v.ojos do
		if c then
			p:SetAttribute("Color", p.Color)
			p.Color = Color3.fromHex("2a2230")
		else
			p.Color = (p:GetAttribute("Color") or p.Color) :: Color3
		end
	end
end

-- Camuflaje: 1 = normal, 0 = invisible. Solo toca las piezas cuando cambia de verdad.
function Builder.ocultar(v: Vivo, visible: number)
	local q = math.floor(visible * 10 + 0.5) / 10
	if q == v.visto then
		return
	end
	v.visto = q
	for _, p in v.piel do
		if p.Name ~= "Ojo" and p.Name ~= "Iris" and p.Name ~= "Destello" then
			p.Transparency = 1 - q
		end
	end
end

-- Los Rainbow cambian de color con el tiempo.
function Builder.colorear(v: Vivo, t: number)
	if v.mutacion ~= "Rainbow" then
		return
	end
	for i, p in v.piel do
		if p.Name ~= "Ojo" and p.Name ~= "Iris" and p.Name ~= "Destello" then
			p.Color = Color3.fromHSV((t * 0.12 + i * 0.012) % 1, 0.6, 1)
		end
	end
end

return Builder
