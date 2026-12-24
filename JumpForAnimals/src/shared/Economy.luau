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

function Economy.ingreso(id: string): number
	local a = Economy.PorId[id]
	local e = Config.Especiales[id]
	return e and e.ingreso or Config.Biomas[a.bioma].ingreso * Config.Rarezas[a.rareza].mult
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

return Economy
