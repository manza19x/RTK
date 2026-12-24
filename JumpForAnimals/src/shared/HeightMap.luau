--!strict
-- Convierte entre altura real del mundo (Y) y altura del marcador.
local Config = require(script.Parent.Config)
local HeightMap = {}

local function interpolar(v: number, de: string, a: string): number
	local B = Config.Biomas :: any
	if v <= 0 then
		return v
	end
	for i = 1, #B - 1 do
		if v < B[i + 1][de] or i == #B - 1 then
			local p, q = B[i], B[i + 1]
			return p[a] + (v - p[de]) * (q[a] - p[a]) / (q[de] - p[de])
		end
	end
	return v
end

function HeightMap.aMarcador(y: number): number
	return interpolar(y, "y", "altura")
end

function HeightMap.aMundo(altura: number): number
	return interpolar(altura, "altura", "y")
end

function HeightMap.biomaEn(y: number): number
	for i = #Config.Biomas, 1, -1 do
		if y >= Config.Biomas[i].y - 25 then
			return i
		end
	end
	return 1
end

return HeightMap
