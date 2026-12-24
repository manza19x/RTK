--!strict
-- Monta un animal a partir de su plantilla y lo anima por grupos (cabeza, alas, mandíbula...).
-- Opcional: si existe ReplicatedStorage.AnimalesMesh/<id> con las mallas FBX importadas, usa una malla por grupo.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Economy = require(script.Parent.Economy)
local Builder = {}

export type Vivo = {
	modelo: Model, id: string, altura: number, ancho: number,
	raices: { BasePart }, nombres: { string }, pivotes: { Vector3 }, origen: CFrame, desfase: number,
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

function Builder.tamano(id: string): Vector3
	return plantilla(id).tam
end

-- escala: multiplicador del modelo. quieto = true para ViewportFrame (sin soldaduras ni aura).
function Builder.crear(id: string, escala: number, quieto: boolean?): Vivo
	local d = plantilla(id)
	local modelo = Instance.new("Model")
	modelo.Name = id
	local v: Vivo = { modelo = modelo, id = id, altura = d.tam.Y * escala, ancho = d.tam.X * escala, raices = {}, nombres = {}, pivotes = {}, origen = CFrame.new(), desfase = math.random() * 10 }
	for _, g in d.grupos do
		if quieto and g.nombre == "Aura" then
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
			local q = p:Clone()
			q.Size = p.Size * escala
			q.CFrame = CFrame.new((p.Position - d.origen) * escala) * p.CFrame.Rotation
			q.CanCollide, q.CanTouch, q.CanQuery = false, false, false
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
	local a = Economy.PorId[v.id]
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
	local base = v.origen * CFrame.new(0, alto * v.altura, 0)
	if e == "waddle" or e == "wobble" then
		base *= CFrame.Angles(0, 0, sin(k) * 0.1)
	end
	for i, raiz in v.raices do
		local n = v.nombres[i]
		local x, y, z = giro(n, k, e, v.id)
		local p = v.pivotes[i]
		if string.sub(n, 1, 3) == "Seg" then
			local s = tonumber(string.sub(n, 4)) or 1
			p += Vector3.new(sin(k - s * 0.75) * s * 0.012, cos(k - s * 0.6) * s * 0.005, 0) * v.altura
		end
		table.insert(partes, raiz)
		table.insert(cfs, base * CFrame.new(p) * CFrame.Angles(x, y, z))
	end
end

return Builder
