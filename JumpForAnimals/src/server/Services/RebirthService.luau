--!strict
-- Renacer: vuelve a empezar el salto y el dinero a cambio de un multiplicador para siempre.
-- Los animales, la base, el índice, las estrellas y los títulos se conservan.
local Economy = require(game:GetService("ReplicatedStorage").Shared.Economy)
local RebirthService = {}

function RebirthService.renacer(p: any): (boolean, string?)
	local pide = Economy.nivelRebirth(p.rebirths)
	if p.salto < pide then
		return false, "Necesitas el nivel de salto " .. pide .. "."
	end
	p.rebirths += 1
	p.salto, p.dinero, p.pendiente = 0, 0, 0
	return true, nil
end

return RebirthService
