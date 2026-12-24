--!strict
-- Misiones diarias. Cambian cada día (UTC) y dependen del jugador, así que no se pueden elegir reentrando.
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local MissionService = {}

local porId = {}
for _, m in Config.Misiones.lista do
	porId[m.id] = m
end
MissionService.porId = porId

function MissionService.hoy(): number
	return math.floor(os.time() / 86400)
end

-- Reparte las misiones del día si hace falta. Devuelve true si cambió.
function MissionService.renovar(p: any, semilla: number, dia: number): boolean
	if p.misiones.dia == dia and #p.misiones.lista == Config.Misiones.porDia then
		return false
	end
	-- generador simple propio: mismo resultado en cualquier servidor
	local x = (semilla * 48271 + dia * 7919) % 2147483647
	local function azar(n: number): number
		x = (x * 48271 + 11) % 2147483647
		return x % n + 1
	end
	local libres = table.clone(Config.Misiones.lista)
	local nivel = if p.salto >= 40 or p.rebirths >= 2 then 3 elseif p.salto >= 15 or p.rebirths >= 1 then 2 else 1
	p.misiones = { dia = dia, lista = {} }
	for _ = 1, Config.Misiones.porDia do
		local m = table.remove(libres, azar(#libres)) :: any
		table.insert(p.misiones.lista, { id = m.id, meta = m.metas[nivel], n = 0, reclamada = false })
	end
	return true
end

-- Suma avance. Devuelve el texto de la misión si se acaba de completar.
function MissionService.avanzar(p: any, id: string, n: number): string?
	for _, m in p.misiones.lista do
		if m.id == id and m.n < m.meta then
			m.n = math.min(m.meta, m.n + n)
			if m.n >= m.meta then
				return string.format(porId[id].texto, tostring(m.meta))
			end
		end
	end
	return nil
end

function MissionService.reclamar(p: any, indice: number, porSegundo: number): (boolean, string?)
	local m = p.misiones.lista[indice]
	if not m or m.reclamada or m.n < m.meta then
		return false, "Esa misión no está lista."
	end
	m.reclamada = true
	p.completadas += 1
	local e = porId[m.id].estrellas
	p.estrellas += e
	p.dinero += math.floor(math.max(Config.Premio.minimo, porSegundo * Config.Premio.segundos))
	return true, "¡Misión cumplida! +" .. e .. " estrellas"
end

return MissionService
