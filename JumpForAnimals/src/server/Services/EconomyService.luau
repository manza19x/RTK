--!strict
-- Dinero por segundo, cobros y compras.
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Economy = require(RS.Shared.Economy)
local WeatherService = require(script.Parent.WeatherService)
local EconomyService = {}

function EconomyService.porSegundo(p: any): number
	local n = 0
	for _, id in p.colocados do
		n += Economy.ingreso(id)
	end
	return n * Economy.multiplicador(p) * WeatherService.ingreso()
end

function EconomyService.producir(p: any, segundos: number)
	p.pendiente += EconomyService.porSegundo(p) * segundos
end

function EconomyService.cobrar(p: any): number
	local v = math.floor(p.pendiente)
	p.pendiente -= v
	p.dinero += v
	return v
end

local function pagar(p: any, coste: number): boolean
	if p.dinero < coste then
		return false
	end
	p.dinero -= coste
	return true
end

-- Compra hasta `cantidad` niveles de salto; devuelve cuántos compró.
function EconomyService.subirSalto(p: any, cantidad: number): number
	local n = 0
	while n < cantidad and p.salto < Config.Salto.nivelMax and pagar(p, Economy.costeSalto(p.salto)) do
		p.salto += 1
		n += 1
	end
	return n
end

function EconomyService.ampliar(p: any): (boolean, string?)
	if p.espacios >= Config.Base.espaciosMax then
		return false, "Ya tienes todos los espacios."
	end
	if not pagar(p, Economy.costeEspacio(p.espacios)) then
		return false, "Te falta dinero."
	end
	p.espacios += 1
	return true, nil
end

function EconomyService.mejorarBase(p: any): (boolean, string?)
	if p.nivelBase >= Config.Base.nivelMax then
		return false, "Tu base ya está al máximo."
	end
	if not pagar(p, Economy.costeBase(p.nivelBase)) then
		return false, "Te falta dinero."
	end
	p.nivelBase += 1
	return true, nil
end

return EconomyService
