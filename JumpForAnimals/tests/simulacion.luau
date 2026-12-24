-- Ritmo de juego: un jugador atento que atrapa un animal cada N segundos y compra salto en cuanto puede.
--   lune run tests/simulacion.luau
local cargar = require("./cargador")
local Config = cargar("src/shared/Config.luau")
local Eco = cargar("src/shared/Economy.luau")
local Inv = cargar("src/server/Services/InventoryService.luau")
local Es = cargar("src/server/Services/EconomyService.luau")
local Data = { espacios = Config.Base.espaciosInicio }
-- extra = segundos de ingresos que se ganan por minuto explorando (anillos, dianas y cofres)
local function partida(rebirths, semilla, cada, extra)
	math.randomseed(semilla)
	local p = { dinero = 0, salto = 0, rebirths = rebirths, espacios = Data.espacios, nivelBase = 1, pendiente = 0, mochila = {}, favoritos = {}, reservas = {}, fichas = {}, colocados = {}, indice = {}, capturas = 0, mutantes = 0 }
	local hitos, primera = {}, nil
	for t = 1, 60 * 60 * 14 do
		Es.producir(p, 1)
		if extra and t % 60 == 0 then
			p.dinero += Es.porSegundo(p) * extra
		end
		if t % cada == 0 then
			local b = math.min(8, math.floor(p.salto / 10) + 1)
			if Inv.lleno(p) then
				Inv.venderRepetidos(p)
			end
			Inv.agregar(p, Eco.clave(Eco.elegir(b, math.random(), 0.1).id, Eco.mutar(math.random())))
			Inv.mejores(p)
		end
		if t % 20 == 0 then
			Es.cobrar(p)
			local c = Eco.costeEspacio(p.espacios)
			if p.espacios < 24 and c < Eco.costeSalto(p.salto) * 1.5 then
				Es.ampliar(p)
			end
			local n = Es.subirSalto(p, 10)
			if n > 0 and not primera then
				primera = t
			end
			local z = math.floor(p.salto / 10)
			if z > 0 and not hitos[z] then
				hitos[z] = t
			end
			if z >= 7 then
				break
			end
		end
	end
	return hitos, primera, p
end
for i, r in { 0, 1, 3, 0 } do
	local h, primera, p = partida(r, 7 + r, 14, if i == 4 then 22 else nil)
	local s = {}
	for i = 1, 7 do
		table.insert(s, Config.Biomas[i + 1].nombre .. " " .. (h[i] and string.format("%.1f min", h[i] / 60) or "-"))
	end
	print((if i == 4 then "explorando sin parar, " else "") .. "rebirths " .. r .. " | 1ª mejora " .. tostring(primera) .. " s | " .. table.concat(s, ", ") .. " | espacios " .. p.espacios)
end
