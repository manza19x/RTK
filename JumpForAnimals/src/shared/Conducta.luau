--!strict
-- Qué hace cada animal cuando nadie le molesta. Todo sale de la hora del servidor: los jugadores ven lo mismo sin enviar nada.
local Fichas = require(script.Parent.Fichas)
local Conducta = {}
local sin, cos, pi = math.sin, math.cos, math.pi

Conducta.CICLO, Conducta.DURA = 26, 10
Conducta.SALUDO = { 15, 19 } -- parte del ciclo en la que dos vecinos se saludan

export type Pose = {
	x: number, y: number, z: number, -- desplazamiento
	giro: number, cabeceo: number, ladeo: number, -- rotación alrededor del centro del cuerpo
	cabeza: number, alas: number, andar: number, dormido: boolean, visible: number,
}

function Conducta.quieta(): Pose
	return { x = 0, y = 0, z = 0, giro = 0, cabeceo = 0, ladeo = 0, cabeza = 0, alas = 0, andar = 0, dormido = false, visible = 1 }
end

-- Avance (0 a 1) de la conducta en este momento, o nil si toca descansar.
function Conducta.avance(fase: number, ahora: number): number?
	local t = (ahora + fase) % Conducta.CICLO
	return if t < Conducta.DURA then t / Conducta.DURA else nil
end

function Conducta.saluda(fase: number, ahora: number): boolean
	local t = (ahora + fase) % Conducta.CICLO
	return t > Conducta.SALUDO[1] and t < Conducta.SALUDO[2]
end

-- u = avance, alto = altura del animal. Empieza y acaba siempre en la postura normal.
function Conducta.pose(id: string, u: number, alto: number): Pose
	local p = Conducta.quieta()
	local tipo = Fichas[id].conducta
	local s = math.clamp(math.min(u, 1 - u) / 0.14, 0, 1)
	s = s * s * (3 - 2 * s)
	local seg = u * Conducta.DURA
	local function corro(r: number, vueltas: number)
		-- vuelta alrededor de su sitio, mirando hacia donde avanza
		local a = u * vueltas * pi * 2
		p.x, p.z = sin(a) * r * s, (cos(a) - 1) * r * s
		p.giro = (a - pi / 2) * s
		p.andar = s
	end
	if tipo == "brinco" then
		if u < 0.55 then
			corro(2.6, 1.8)
			p.y = math.abs(sin(seg * 5)) * math.min(2.6, alto * 0.4) * s
			p.andar = 0
		else -- come
			p.cabeza = (-0.55 + sin(seg * 11) * 0.12) * s
		end
	elseif tipo == "mariposa" then
		corro(3.2, 3)
		p.y = math.max(0, sin(seg * 3.4)) ^ 2 * 1.6 * s
		p.cabeza = 0.3 * s
	elseif tipo == "siesta" then
		if u < 0.3 then -- se estira
			local e = sin(u / 0.3 * pi)
			p.cabeceo, p.cabeza = -0.22 * e, 0.4 * e
		else
			local e = math.min(1, (u - 0.3) / 0.12, (1 - u) / 0.08)
			p.y = -alto * 0.09 * e
			p.ladeo = 0.13 * e
			p.cabeza = (-0.5 + sin(seg * 1.6) * 0.07) * e
			p.dormido = e >= 0.9
		end
	elseif tipo == "vuelo" then
		corro(4, 2)
		p.andar = 0
		p.y = (5.5 + sin(seg * 2)) * s
		p.ladeo = -0.25 * s
		p.alas = s
	elseif tipo == "nado" then
		corro(3, 1.5)
		p.andar = 0
		p.y = (0.5 + sin(seg * 2.6) * 0.5) * s
		p.cabeceo = cos(seg * 2.6) * 0.2 * s
		p.alas = s * 0.4
	elseif tipo == "pasto" then
		p.cabeza = (-0.5 + sin(seg * 6) * 0.08) * s
	elseif tipo == "acrobata" then
		local v = math.floor(u * 3)
		local k = u * 3 - v
		if k > 0.25 and k < 0.75 then -- tres volteretas
			local e = (k - 0.25) / 0.5
			p.y = sin(e * pi) * math.min(5, alto * 0.8)
			p.cabeceo = e * pi * 2 * (if v == 1 then -1 else 1)
		end
	elseif tipo == "excava" then
		p.y = -alto * 0.62 * s * (0.75 + 0.25 * cos(seg * 1.4))
		p.giro = sin(seg * 9) * 0.12 * s
	elseif tipo == "magia" then
		p.y = (0.5 + sin(seg * 2) * 0.25) * s
		p.cabeza, p.alas = 0.28 * s, s * 0.6
		local m = Fichas[id].magia
		if m and m[1] == "camuflaje" then
			p.visible = 1 - 0.82 * s
		end
	end
	return p
end

return Conducta
