--!strict
-- Fórmulas puras (sin servicios de Roblox) para poder probarlas fuera de Studio.
local Config = require(script.Parent.Config)
local lista = require(script.Parent.Animals)
local Economy = {}

export type Animal = { id: string, nombre: string, bioma: number, rareza: number, estilo: string, ritmo: number }

Economy.PorId = {} :: { [string]: Animal }
Economy.PorBioma = {} :: { { Animal } }
Economy.Lista = lista :: { Animal }
for _, a in lista :: { Animal } do
	Economy.PorId[a.id] = a
	Economy.PorBioma[a.bioma] = Economy.PorBioma[a.bioma] or {}
	Economy.PorBioma[a.bioma][a.rareza] = a
end

Economy.Mutacion = {} :: { [string]: any }
for i, m in Config.Mutaciones do
	Economy.Mutacion[m.id] = { orden = i, id = m.id, nombre = m.nombre, mult = m.mult, color = m.color, prob = m.prob }
end

-- Una clave es "Perro" o "Perro#Golden". Devuelve (animal, mutación) o nil si no existe.
function Economy.leer(clave: any): (Animal?, any?)
	if type(clave) ~= "string" then
		return nil, nil
	end
	local id, mut = string.match(clave, "^([%w]+)#?(%w*)$")
	local a = id and Economy.PorId[id]
	if not a or (mut ~= "" and not Economy.Mutacion[mut]) or (mut == "" and string.find(clave, "#")) then
		return nil, nil
	end
	return a, if mut ~= "" then Economy.Mutacion[mut] else nil
end

function Economy.clave(id: string, mutacion: string?): string
	return if mutacion then id .. "#" .. mutacion else id
end

-- Clave que sale al fusionar, o nil si ya es Galaxy.
function Economy.siguiente(clave: string): string?
	local a, m = Economy.leer(clave)
	local s = Config.Mutaciones[(if m then m.orden else 0) + 1]
	return if a and s then Economy.clave(a.id, s.id) else nil
end

-- azar en [0,1). factores: multiplicador de probabilidad por mutación (clima).
function Economy.mutar(azar: number, factores: { [string]: number }?): string?
	local x = azar * 100
	for i = #Config.Mutaciones, 1, -1 do
		local m = Config.Mutaciones[i]
		local p = m.prob * (factores and factores[m.id] or 1)
		if x < p then
			return m.id
		end
		x -= p
	end
	return nil
end

function Economy.ingreso(clave: string): number
	local a, m = Economy.leer(clave)
	assert(a, "animal desconocido")
	local e = Config.Especiales[a.id]
	return (e and e.ingreso or Config.Biomas[a.bioma].ingreso * Config.Rarezas[a.rareza].mult) * (if m then m.mult else 1)
end

function Economy.nombre(clave: string): string
	local a, m = Economy.leer(clave)
	return if not a then "?" elseif m then a.nombre .. " " .. m.nombre else a.nombre
end

function Economy.peso(id: string): number
	local e = Config.Especiales[id]
	return e and e.peso or Config.Rarezas[Economy.PorId[id].rareza].peso
end

-- azar en [0,1). suerte > 0 empuja hacia rarezas altas.
function Economy.elegir(bioma: number, azar: number, suerte: number): Animal
	local total, pesos = 0, {}
	for r, a in Economy.PorBioma[bioma] do
		pesos[r] = Economy.peso(a.id) * (1 + suerte * (r - 1))
		total += pesos[r]
	end
	local x = azar * total
	for r, a in Economy.PorBioma[bioma] do
		x -= pesos[r]
		if x < 0 then
			return a
		end
	end
	return Economy.PorBioma[bioma][1]
end

function Economy.alturaDeNivel(nivel: number): number
	local n = Config.Salto.nivelesPorBioma
	local B = Config.Biomas
	local i = math.floor(nivel / n) + 1
	if i >= #B then
		return B[#B].altura + (nivel - (#B - 1) * n) * 2000
	end
	local desde = if i == 1 then Config.Salto.alturaInicial else B[i].altura
	return desde + (B[i + 1].altura - desde) * (nivel % n) / n
end

function Economy.costeSalto(nivel: number): number
	return math.floor(Config.Salto.costeBase * Config.Salto.costeCrece ^ nivel)
end

function Economy.costeEspacio(espacios: number): number
	return math.floor(Config.Base.espacioCoste * Config.Base.espacioCrece ^ (espacios - Config.Base.espaciosInicio))
end

function Economy.costeBase(nivel: number): number
	return math.floor(Config.Base.nivelCoste * Config.Base.nivelCrece ^ (nivel - 1))
end

function Economy.nivelRebirth(rebirths: number): number
	return math.min(70, Config.Rebirth.nivelInicio + rebirths * Config.Rebirth.nivelExtra)
end

function Economy.biomaCompleto(indice: { [string]: boolean }, bioma: number): boolean
	for _, a in Economy.PorBioma[bioma] do
		if indice[a.id] ~= true then
			return false
		end
	end
	return true
end

function Economy.biomasCompletos(indice: { [string]: boolean }): number
	local n = 0
	for _, zona in Economy.PorBioma do
		local todos = true
		for _, a in zona do
			todos = todos and indice[a.id] == true
		end
		n += if todos then 1 else 0
	end
	return n
end

function Economy.multiplicador(p: any): number
	return (1 + p.rebirths * Config.Rebirth.bonus) * (1 + Economy.biomasCompletos(p.indice) * Config.BonusBioma) * (1 + (p.nivelBase - 1) * Config.Base.nivelBonus)
end

function Economy.precioVenta(id: string): number
	return math.floor(Economy.ingreso(id) * Config.Base.ventaSegundos)
end

-- Repetidos de la mochila: deja uno de cada animal, contando los colocados, y nunca toca favoritos ni reservados.
-- La interfaz usa esta misma función para enseñar el total antes de confirmar.
-- Devuelve (venta por animal, cuántos, dinero, cuántos animales distintos se podrían fusionar en vez de vender).
-- Ojo: si se protege más de la cuenta la mochila se llena y la partida se frena (ver tests/simulacion.luau).
function Economy.repetidos(p: any): ({ [string]: number }, number, number, number)
	local puestos = {}
	for _, id in p.colocados do
		puestos[id] = true
	end
	local venta, n, total, fusionables = {}, 0, 0, 0
	for id, k in p.mochila do
		if not p.favoritos[id] and not p.reservas[id] then
			local sobra = if puestos[id] then k else k - 1
			if sobra > 0 then
				venta[id] = sobra
				n += sobra
				total += Economy.precioVenta(id) * sobra
				if k >= Config.Fusion.cantidad and Economy.siguiente(id) then
					fusionables += 1
				end
			end
		end
	end
	return venta, n, total, fusionables
end

function Economy.contar(t: { [any]: any }): number
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end

-- Animales de un bioma que faltan por descubrir.
function Economy.faltan(indice: { [string]: boolean }, bioma: number): number
	local n = 0
	for _, a in Economy.PorBioma[bioma] do
		n += if indice[a.id] then 0 else 1
	end
	return n
end

Economy.Cosmetico = {} :: { [string]: { [string]: any } }
for tipo, lista_ in Config.Cosmeticos :: any do
	Economy.Cosmetico[tipo] = {}
	for _, x in lista_ do
		Economy.Cosmetico[tipo][x.id] = x
	end
end

return Economy
