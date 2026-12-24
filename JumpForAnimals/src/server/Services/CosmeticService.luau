--!strict
-- Estelas, efectos de aterrizaje, skins de base y animal acompañante. Solo aspecto.
local RS = game:GetService("ReplicatedStorage")
local Economy = require(RS.Shared.Economy)
local InventoryService = require(script.Parent.InventoryService)
local CosmeticService = {}

local function buscar(tipo: any, id: any): any
	return type(tipo) == "string" and type(id) == "string" and Economy.Cosmetico[tipo] and Economy.Cosmetico[tipo][id] or nil
end

function CosmeticService.tiene(p: any, tipo: string, id: string): boolean
	local x = buscar(tipo, id)
	return x ~= nil and (x.precio == 0 or p.cosmeticos[tipo .. ":" .. id] == true)
end

-- Pone el cosmético si ya es suyo; si no, intenta comprarlo.
function CosmeticService.usar(p: any, tipo: string, id: string): (boolean, string?)
	local x = buscar(tipo, id)
	if not x then
		return false, nil
	end
	if not CosmeticService.tiene(p, tipo, id) then
		if x.evento or x.premio then
			return false, if x.evento then "Se gana completando su evento especial." else x.premio .. " para conseguirla."
		end
		if p.estrellas < x.precio then
			return false, "Te faltan estrellas."
		end
		p.estrellas -= x.precio
		p.cosmeticos[tipo .. ":" .. id] = true
	end
	p.puesto[tipo] = id
	return true, x.nombre .. " puesto"
end

-- Regalo de evento. Devuelve el nombre si es nuevo.
function CosmeticService.regalar(p: any, evento: string): string?
	for tipo, lista in Economy.Cosmetico do
		for id, x in lista do
			if x.evento == evento and not p.cosmeticos[tipo .. ":" .. id] then
				p.cosmeticos[tipo .. ":" .. id] = true
				return x.nombre
			end
		end
	end
	return nil
end

function CosmeticService.mascota(p: any, clave: string): (boolean, string?)
	if clave == "" or p.mascota == clave then
		p.mascota = ""
		return true, nil
	end
	if not Economy.leer(clave) or not InventoryService.tiene(p, clave) then
		return false, "No tienes ese animal."
	end
	p.mascota = clave
	return true, Economy.nombre(clave) .. " te acompaña"
end

-- Si vende o fusiona a su acompañante, deja de seguirle.
function CosmeticService.revisar(p: any)
	if p.mascota ~= "" and not InventoryService.tiene(p, p.mascota) then
		p.mascota = ""
	end
end

-- Lo que los demás clientes necesitan para dibujar a este jugador.
function CosmeticService.publicar(j: Player, p: any)
	for tipo, id in p.puesto do
		j:SetAttribute(tipo, id)
	end
	j:SetAttribute("Mascota", p.mascota)
end

return CosmeticService
