--!strict
-- Monumentos y decoración de cada bioma. Todo son piezas simples: sin mallas ni modelos de la Toolbox.
local Kit = require(script.Parent.Kit)
local M = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
type Poner = Kit.Poner
local TUMBADO = A(0, 0, pi / 2)

-- disco horizontal
local function disco(p: Poner, r: number, h: number, pos: Vector3, c: string, op: any?)
	local o = op or {}
	o.cilindro, o.rot = true, TUMBADO
	p(V(h, r * 2, r * 2), pos, c, o)
end

local function flor(p: Poner, x: number, z: number, c: string, h: number)
	p(V(0.3, h, 0.3), V(x, h / 2, z), "3f9a3a")
	p(V(1.3, 0.3, 0.5), V(x, h, z), c)
	p(V(0.5, 0.32, 1.3), V(x, h, z), c)
	p(V(0.5, 0.5, 0.5), V(x, h + 0.1, z), "ffe14d")
end

local function palmera(p: Poner, x: number, z: number, h: number, giro: number)
	for i = 0, 3 do
		p(V(1.3 - i * 0.12, h / 4 + 0.3, 1.3 - i * 0.12), V(x + i * i * 0.18, h * (i + 0.5) / 4, z), if i % 2 == 0 then "a8733c" else "8f5f30", { rot = A(0, 0, -i * 0.07) })
	end
	for i = 0, 5 do
		local a = giro + i * pi / 3
		p(V(1.4, 0.4, 5), V(x + 1.6 + sin(a) * 2.2, h + 0.4, z + cos(a) * 2.2), if i % 2 == 0 then "3fae4a" else "2f8f3f", { rot = A(0, a, 0) * A(0.35, 0, 0), sub = { tipo = "Viento", id = x .. "," .. z, base = V(x + 1.6, h, z) } })
	end
	p(V(0.9, 0.9, 0.9), V(x + 1.8, h - 0.5, z + 0.6), "7a4a2a")
end

local function columna(p: Poner, x: number, z: number, h: number, c: string, borde: string, rota: boolean?)
	p(V(3, 0.9, 3), V(x, 0.45, z), borde)
	p(V(2, h, 2), V(x, h / 2 + 0.5, z), c, { solido = true })
	for _, s in { -0.5, 0.5 } do
		p(V(0.3, h - 0.6, 2.2), V(x + s, h / 2 + 0.5, z), c)
	end
	if rota then
		p(V(2, 1.4, 2), V(x + 0.3, h + 0.7, z), c, { rot = A(0.25, 0.3, 0.2) })
	else
		p(V(3, 0.9, 3), V(x, h + 0.9, z), borde)
	end
end

local function cascada(p: Poner, x: number, z: number, ancho: number, h: number, agua: string)
	-- la espuma que baja la anima el cliente
	p(V(ancho, h, 0.8), V(x, h / 2, z), agua, { transp = 0.25, sub = { tipo = "Agua", id = x, base = V(x, 0, z - 0.6), alto = h, ancho = ancho } })
	for i = -2, 2 do
		p(V(1.6, 1.1, 1.6), V(x + i * ancho * 0.22, 0.5, z - 1.4 - (i % 2)), "ffffff", { transp = 0.1, rot = A(0, i, 0) })
	end
end

-- ============================================================ PRADERA
function M.molino(padre: Instance, cf: CFrame, k: number)
	local p = Kit.obra(padre, "Molino", cf, k)
	disco(p, 9, 1, V(0, 0.5, 0), "c9bfae", { solido = true })
	for i = 0, 5 do
		local w = 11 - i * 1.1
		p(V(w, 4, w), V(0, 3 + i * 4, 0), if i % 2 == 0 then "fff3dc" else "f3dfba", { solido = i < 3 })
		p(V(w + 0.5, 0.5, w + 0.5), V(0, 1.2 + i * 4, 0), "b5673a")
	end
	for i = 0, 4 do
		p(V(8 - i * 1.6, 1.5, 8 - i * 1.6), V(0, 25.7 + i * 1.4, 0), if i % 2 == 0 then "d9483b" else "b93a30")
	end
	p(V(4, 6, 0.6), V(0, 4, -5.5), "7a4a2a")
	p(V(4.8, 0.7, 0.9), V(0, 7.2, -5.6), "5b3820")
	for _, y in { 12, 18 } do
		p(V(2.4, 2.8, 0.6), V(0, y, -5 + (y - 6) * 0.13), "8fe0ff")
		p(V(3, 0.5, 0.9), V(0, y - 1.7, -5.1 + (y - 6) * 0.13), "7a4a2a")
	end
	-- aspas: las gira el cliente
	local eje = cf * CF(V(0, 22, -5.2) * k)
	local q, m = Kit.obra(padre, "Aspas", eje, k)
	q(V(2, 2, 1.6), V(0, 0, 0), "5b3820")
	for i = 0, 3 do
		local r = A(0, 0, i * pi / 2)
		local d = r * V(0, 7.5, -0.5)
		q(V(0.7, 13, 0.5), d, "7a4a2a", { rot = r })
		q(V(3.4, 10, 0.3), r * V(1.8, 8.6, -0.5), "ffffff", { rot = r })
		for j = 0, 2 do
			q(V(3.5, 0.3, 0.4), r * V(1.8, 5.4 + j * 3.2, -0.6), "d9483b", { rot = r })
		end
	end
	Kit.animar(m, "Gira", { Eje = V(0, 0, 1), Vel = 0.7, Centro = eje })
end

function M.lago(padre: Instance, cf: CFrame, k: number)
	local p = Kit.obra(padre, "Lago", cf, k)
	disco(p, 13, 0.5, V(0, 0.25, 0), "e8cf95")
	disco(p, 11.6, 0.7, V(0, 0.4, 0), "45c8f5", { transp = 0.12 })
	disco(p, 7, 0.75, V(-1, 0.42, 1), "2fa9e0", { transp = 0.2 })
	-- montaña con cascada
	for i, d in { { 0, 3, 17, 15, 6 }, { -1, 9, 13, 16, 6 }, { 1, 15, 9, 17, 7 } } do
		p(V(d[3], 6, d[5] + 3), V(d[1], d[2], d[4]), if i % 2 == 0 then "a9826b" else "c0937a", { solido = true })
		p(V(d[3] + 0.6, 1.2, d[5] + 3.6), V(d[1], d[2] + 3.4, d[4]), "6cc644")
	end
	cascada(p, 0.5, 10.4, 5, 18, "7fe0ff")
	for i = 1, 4 do
		local a = i * 1.7
		disco(p, 1.3, 0.25, V(sin(a) * 6, 0.85, cos(a) * 5 - 2), "3f9a4a")
		if i % 2 == 0 then
			p(V(0.9, 0.7, 0.9), V(sin(a) * 6, 1.2, cos(a) * 5 - 2), "ff8fc0", { rot = A(0, 0.8, 0) })
		end
	end
	-- puente
	for i = -4, 4 do
		p(V(1.5, 0.5, 5), V(i * 1.6, 2.6 - i * i * 0.09, -9), if i % 2 == 0 then "a8733c" else "8f5f30", { solido = true })
	end
	for _, z in { -11.3, -6.7 } do
		for i = -4, 4, 2 do
			p(V(0.5, 2.6, 0.5), V(i * 1.6, 3.6 - i * i * 0.09, z), "6b4526")
		end
		p(V(13, 0.4, 0.4), V(0, 4.6, z), "a8733c")
	end
end

function M.granja(padre: Instance, cf: CFrame, k: number)
	local p = Kit.obra(padre, "Granja", cf, k)
	p(V(15, 9, 12), V(0, 4.5, 2), "d9483b", { solido = true })
	for _, x in { -7.4, 7.4, -2.6, 2.6 } do
		p(V(0.8, 9.2, 0.5), V(x, 4.6, -4.1), "fff6e8")
	end
	p(V(5, 6.4, 0.5), V(0, 3.2, -4.15), "7a2a22")
	p(V(0.6, 8, 0.6), V(0, 3.2, -4.3), "fff6e8", { rot = A(0, 0, 0.66) })
	p(V(0.6, 8, 0.6), V(0, 3.2, -4.3), "fff6e8", { rot = A(0, 0, -0.66) })
	for i = 0, 4 do
		p(V(17 - i * 3.3, 1.6, 13.6), V(0, 9.8 + i * 1.5, 2), if i % 2 == 0 then "5d6a86" else "4b5670")
	end
	p(V(3, 3, 0.5), V(0, 11.5, -4.9), "ffe9a8")
	-- silo
	for i = 0, 4 do
		p(V(3.2, 6, 6), V(11.5, 1.6 + i * 3.2, 4), if i % 2 == 0 then "c9d2e0" else "aab6c8", { cilindro = true, rot = TUMBADO, solido = i < 2 })
	end
	p(V(2, 4.4, 4.4), V(11.5, 16.8, 4), "d9483b", { cilindro = true, rot = TUMBADO })
	-- huerto y valla
	for f = 0, 2 do
		p(V(9, 0.5, 1.6), V(-13.5, 0.25, -4 + f * 3.4), "8a5a36")
		for i = 0, 3 do
			local x = -16.8 + i * 2.2
			p(V(1.1, 1, 1.1), V(x, 0.9, -4 + f * 3.4), if f == 0 then "ff8c2e" elseif f == 1 then "ff4d5e" else "ffd23f")
			p(V(0.4, 0.8, 0.4), V(x, 1.6, -4 + f * 3.4), "3f9a3a")
		end
	end
	for i = 0, 5 do
		p(V(0.7, 2.6, 0.7), V(-19 + i * 2.4, 1.3, -7), "a8733c")
	end
	for _, y in { 0.9, 1.9 } do
		p(V(12.6, 0.45, 0.4), V(-13, y, -7), "c98f52")
	end
	for i = 0, 2 do
		p(V(2.6, 2, 2), V(8 + i * 2.7, 1, -6), "ffd968", { rot = A(0, i * 0.4, 0) })
	end
end

function M.jardin(padre: Instance, cf: CFrame, k: number)
	local p = Kit.obra(padre, "Jardin", cf, k)
	local cols = { "ff5d8f", "ffd23f", "ffffff", "b388ff", "ff8c2e" }
	for i = 0, 27 do
		local a, r = i * 2.4, 2 + math.sqrt(i) * 2.3
		flor(p, sin(a) * r, cos(a) * r, cols[i % 5 + 1], 1.2 + (i % 3) * 0.5)
	end
	-- pérgola
	for _, x in { -4, 4 } do
		for _, z in { -4, 4 } do
			p(V(0.9, 8, 0.9), V(x, 4, z), "fff6e8")
		end
	end
	for i = -3, 3 do
		p(V(0.6, 0.6, 11), V(i * 1.5, 8.3, 0), "fff6e8")
		p(V(1.4, 1.2, 1.4), V(i * 1.5, 8.9, (i % 2) * 4 - 2), cols[(i + 3) % 5 + 1])
	end
end

function M.arbol(p: Poner, x: number, z: number, v: number, b: number)
	if b == 1 and v == 1 then -- roble
		p(V(1.6, 6, 1.6), V(x, 3, z), "7a4a2a")
		local s = { tipo = "Viento", id = x .. "," .. z, base = V(x, 5, z) }
		p(V(7, 3.4, 7), V(x, 7, z), "4fae3a", { sub = s })
		p(V(5.2, 3, 5.4), V(x + 0.7, 9.6, z - 0.5), "7ad14a", { sub = s })
		p(V(3, 2, 3), V(x - 0.4, 11.8, z), "a4e86a", { sub = s })
		p(V(3, 2.6, 3), V(x - 3.6, 6.2, z + 1.4), "5fbc42", { sub = s })
		for i = 0, 2 do
			p(V(0.9, 0.9, 0.9), V(x + (i - 1) * 2.2, 5.6 + i * 0.7, z - 3.6), "ff4d5e", { sub = s })
		end
	elseif b == 1 then -- pino
		p(V(1.4, 4, 1.4), V(x, 2, z), "6b4526")
		for i = 0, 4 do
			p(V(7 - i * 1.4, 1.9, 7 - i * 1.4), V(x, 4.4 + i * 1.9, z), if i % 2 == 0 then "2f8f4a" else "3da65a", { rot = A(0, i * 0.4, 0), sub = { tipo = "Viento", id = x .. "," .. z, base = V(x, 3, z) } })
		end
	else -- jungla: alto con lianas
		local h = 13 + v * 2
		p(V(2, h, 2), V(x, h / 2, z), "5b4026")
		for i = 0, 3 do
			p(V(1, 1.4, 3), V(x + sin(i * 1.6) * 1.3, 0.7, z + cos(i * 1.6) * 1.3), "5b4026", { rot = A(0, i * 1.6, 0) })
		end
		local s = { tipo = "Viento", id = x .. "," .. z, base = V(x, h * 0.7, z) }
		p(V(11, 2.4, 11), V(x, h + 0.6, z), "1f7a44", { sub = s })
		p(V(8, 2.2, 8), V(x + 1, h + 2.8, z - 1), "2fa35a", { rot = A(0, 0.5, 0), sub = s })
		p(V(4.5, 1.8, 4.5), V(x, h + 4.6, z), "49c878", { sub = s })
		for i = 0, 4 do
			local a, l = i * 1.3 + v, 4 + (i % 3) * 2
			p(V(0.4, l, 0.4), V(x + sin(a) * 4.6, h - l / 2, z + cos(a) * 4.6), if i % 2 == 0 then "49c878" else "2fa35a", { sub = s })
		end
	end
end

-- ============================================================ JUNGLA
function M.templo(padre: Instance, cf: CFrame, k: number)
	local p = Kit.obra(padre, "Templo", cf, k)
	for i = 0, 4 do
		local w = 22 - i * 3.8
		p(V(w, 3.4, w), V(0, 1.7 + i * 3.4, 0), if i % 2 == 0 then "7d8a72" else "6a7762", { solido = true })
		p(V(w + 0.6, 0.6, w + 0.6), V(0, 3.2 + i * 3.4, 0), "94a386")
	end
	for i = 0, 8 do
		p(V(5, 1.9, 1.5), V(0, 0.95 + i * 1.9, -12.2 + i * 1.15), "a8b598", { solido = true })
	end
	for _, x in { -3.2, 3.2 } do
		p(V(1.1, 2, 13), V(x, 9, -7.4), "ffcb3d", { rot = A(1.03, 0, 0) })
	end
	p(V(6.4, 5, 6.4), V(0, 19.5, 0), "6a7762")
	p(V(3, 4, 0.6), V(0, 19, -3.2), "17251c")
	p(V(8, 1.2, 8), V(0, 22.4, 0), "ffcb3d")
	p(V(3, 3, 3), V(0, 24.6, 0), "2dffb0", { neon = true, rot = A(0.6, 0.8, 0) })
	for i = 0, 9 do -- musgo y lianas
		local a = i * 0.63
		p(V(2.6, 0.5, 2.6), V(sin(a) * 9.5, 3.6 + (i % 3) * 3.4, cos(a) * (9 - (i % 3) * 2)), "3fae5a")
		p(V(0.5, 3 + i % 4, 0.5), V(sin(a) * 11.2, 2.4 + (i % 2), cos(a) * 11.2), "2fa35a")
	end
	for _, x in { -13, 13 } do
		p(V(1.4, 6, 1.4), V(x, 3, -12), "6a7762")
		p(V(2.2, 0.8, 2.2), V(x, 6.3, -12), "ffcb3d")
		p(V(1.2, 1.8, 1.2), V(x, 7.5, -12), "ff8c2e", { neon = true, rot = A(0, 0.8, 0) })
	end
end

function M.idolo(padre: Instance, cf: CFrame, k: number)
	local p = Kit.obra(padre, "Idolo", cf, k)
	p(V(12, 2, 10), V(0, 1, 0), "6a7762", { solido = true })
	p(V(9, 7, 7), V(0, 5.5, 0), "7d8a72", { solido = true })
	p(V(11, 7, 8), V(0, 12.5, 0), "94a386", { solido = true })
	for _, x in { -2.8, 2.8 } do
		p(V(2.6, 2, 0.6), V(x, 13.6, -4.1), "17251c")
		p(V(1.3, 1.1, 0.6), V(x, 13.6, -4.3), "2dffb0", { neon = true })
		p(V(2.4, 4, 5), V(x * 2.3, 12.5, 0), "ffcb3d")
	end
	p(V(2, 3, 1.4), V(0, 11.8, -4.4), "7d8a72")
	p(V(6, 1.2, 0.6), V(0, 9.9, -4.1), "17251c")
	for i = -2, 2 do
		p(V(0.8, 0.8, 0.5), V(i * 1.2, 10.2, -4.3), "fff3dc")
		p(V(1.6, 4 - math.abs(i), 1.2), V(i * 2.1, 17.6, -2), if i % 2 == 0 then "ffcb3d" else "ff5d4d")
	end
	p(V(6, 0.7, 8.4), V(-3, 16.2, 0.4), "3fae5a")
	p(V(0.5, 6, 0.5), V(-5.4, 13, -3.4), "2fa35a")
end

function M.ceiba(padre: Instance, cf: CFrame, k: number)
	local p = Kit.obra(padre, "ArbolGigante", cf, k)
	p(V(7, 24, 7), V(0, 12, 0), "5b4026", { solido = true })
	for i = 0, 6 do
		local a = i * 0.9
		p(V(2, 5, 7), V(sin(a) * 4.6, 1.8, cos(a) * 4.6), if i % 2 == 0 then "6b4c2e" else "5b4026", { rot = A(0, a, 0) * A(0.5, 0, 0) })
	end
	for i = 0, 5 do
		local a, r = i * 1.05, 8
		p(V(12, 3.2, 12), V(sin(a) * r, 23 + (i % 3) * 2.4, cos(a) * r), if i % 2 == 0 then "1f7a44" else "2a8f50", { rot = A(0, a, 0) })
	end
	p(V(16, 4, 16), V(0, 28, 0), "2fa35a", { rot = A(0, 0.4, 0) })
	p(V(9, 3, 9), V(0, 31, 0), "49c878")
	for i = 0, 11 do
		local a, l = i * 0.53, 6 + (i % 4) * 3
		p(V(0.5, l, 0.5), V(sin(a) * 12, 22 - l / 2, cos(a) * 12), if i % 2 == 0 then "49c878" else "7de08a")
		if i % 3 == 0 then
			p(V(1.2, 1, 1.2), V(sin(a) * 12, 22 - l, cos(a) * 12), "ff5da8")
		end
	end
	p(V(6, 5, 1), V(0, 15, -3.6), "8f6a42") -- casita del árbol
	p(V(10, 0.8, 6), V(0, 12.2, -6), "a8733c")
	p(V(2, 3, 1.2), V(0, 14.2, -3.8), "2a1a10")
	p(V(7.4, 1, 5), V(0, 18, -5), "3fae5a", { rot = A(0.2, 0, 0) })
end

-- ============================================================ DESIERTO
function M.piramide(padre: Instance, cf: CFrame, k: number)
	local p = Kit.obra(padre, "Piramide", cf, k)
	for i = 0, 7 do
		local w = 30 - i * 3.6
		p(V(w, 2.8, w), V(0, 1.4 + i * 2.8, 0), if i % 2 == 0 then "f0c66e" else "e2b257", { solido = true })
	end
	p(V(4, 3, 4), V(0, 23.8, 0), "ffd45a")
	p(V(2, 3, 2), V(0, 26.4, 0), "2fe9ff", { neon = true, rot = A(0, 0.8, 0) })
	p(V(9, 9, 5), V(0, 4.5, -14.5), "d3a44c", { solido = true })
	p(V(4.6, 6.6, 0.6), V(0, 3.4, -17.1), "2a1c10")
	p(V(10, 1.4, 6), V(0, 9.6, -14.6), "1c5fae")
	p(V(10.4, 0.5, 6.4), V(0, 10.5, -14.6), "ffd45a")
	p(V(2, 2, 0.6), V(0, 9.6, -17.7), "2fe9ff", { neon = true, rot = A(0, 0, 0.785) })
	for _, x in { -8, 8 } do -- estatuas guardianas
		p(V(4, 1.6, 4), V(x, 0.8, -19), "d3a44c")
		p(V(2.8, 5, 2.4), V(x, 4, -19), "1c5fae")
		p(V(2.2, 2.6, 2), V(x, 7.6, -19.2), "2a1c10")
		p(V(0.6, 1.8, 0.6), V(x - 0.7, 9.6, -19), "2a1c10")
		p(V(0.6, 1.8, 0.6), V(x + 0.7, 9.6, -19), "2a1c10")
		p(V(3.2, 0.7, 2.8), V(x, 6.2, -19), "ffd45a")
	end
end

function M.oasis(padre: Instance, cf: CFrame, k: number)
	local p = Kit.obra(padre, "Oasis", cf, k)
	disco(p, 11, 0.4, V(0, 0.2, 0), "8fc45a")
	disco(p, 8, 0.6, V(0, 0.35, 0), "35d0e8", { transp = 0.12 })
	disco(p, 4.6, 0.66, V(1, 0.37, 0), "22aed0", { transp = 0.2 })
	palmera(p, -8, 3, 11, 0)
	palmera(p, 6, 7, 13, 1)
	palmera(p, 8.5, -4, 9, 2)
	for i = 0, 8 do
		local a = i * 0.7
		p(V(0.5, 2.4, 0.5), V(sin(a) * 8.8, 1.2, cos(a) * 8.8), "4fae3a", { rot = A(0.15, a, 0) })
	end
	-- carpa
	p(V(8, 0.5, 7), V(-4, 0.5, -10), "e5484d")
	p(V(9, 0.6, 6), V(-6.4, 4.4, -10), "ffffff", { rot = A(0, 0, 0.75) })
	p(V(9, 0.6, 6), V(-1.6, 4.4, -10), "e5484d", { rot = A(0, 0, -0.75) })
	p(V(0.6, 8, 0.6), V(-4, 4, -13), "7a4a2a")
end

function M.ruinas(padre: Instance, cf: CFrame, k: number)
	local p = Kit.obra(padre, "Ruinas", cf, k)
	p(V(20, 1, 14), V(0, 0.5, 0), "d3a44c", { solido = true })
	for i, x in { -8, -3, 3, 8 } do
		columna(p, x, 5, ({ 11, 7, 12, 5 })[i], "f0d9a0", "d3a44c", i % 2 == 0)
	end
	p(V(8, 1.6, 3), V(-5.5, 13.6, 5), "d3a44c", { rot = A(0, 0, -0.06) })
	columna(p, -8, -4, 4, "f0d9a0", "d3a44c", true)
	p(V(9, 2, 2), V(4, 1.9, -3), "f0d9a0", { rot = A(0, 0.5, 0) }) -- columna caída
	p(V(3.4, 3.4, 1), V(8, 2.4, -5), "1c5fae", { rot = A(-0.3, 0.4, 0) })
	p(V(1.6, 1.6, 1.1), V(8, 2.4, -5.1), "ffd45a", { rot = A(-0.3, 0.4, 0.785) })
	for i = 0, 5 do
		p(V(1.6, 1.2, 1.6), V(-9 + i * 3.4, 1.4, -6 + (i % 3)), "e2b257", { rot = A(i * 0.3, i, 0) })
	end
end

function M.cactus(p: Poner, x: number, z: number, v: number)
	local h = 6 + v
	p(V(2, h, 2), V(x, h / 2, z), "3f9a4a")
	for s = -1, 1, 2 do
		local y = h * (if s > 0 then 0.55 else 0.4)
		p(V(2, 1.3, 1.3), V(x + s * 1.9, y, z), "3f9a4a")
		p(V(1.3, 2.8, 1.3), V(x + s * 2.6, y + 1.6, z), "4fb35c")
	end
	p(V(1.4, 0.8, 1.4), V(x, h + 0.4, z), if v % 2 == 0 then "ff6fa5" else "ffd23f")
end

-- ============================================================ GLACIAR
function M.cueva(padre: Instance, cf: CFrame, k: number)
	local p = Kit.obra(padre, "CuevaHelada", cf, k)
	for i = 0, 6 do -- arcos sucesivos que forman el túnel
		local z, c = i * 3 - 6, if i % 2 == 0 then "9ccbee" else "b9e2f7"
		for s = -1, 1, 2 do
			p(V(5, 11, 3.2), V(s * 9, 5.5, z), c, { solido = true })
			p(V(7, 4.6, 3.2), V(s * 6.2, 12.4, z), c, { rot = A(0, 0, s * -0.6) })
		end
		p(V(9, 4.4, 3.2), V(0, 14.6, z), c)
		p(V(10, 1.4, 3.4), V(0, 17.2, z), "ffffff")
		for j = -1, 1 do
			p(V(0.8, 2.6 + (i + j) % 3, 0.8), V(j * 2.6, 11.4 - ((i + j) % 3) / 2, z), "d8f6ff", { transp = 0.15 })
		end
	end
	for i = 0, 4 do
		p(V(1.4, 4 + i % 3, 1.4), V((i - 2) * 2.4, 2, 9 - (i % 2)), "6fefff", { neon = true, rot = A(0.1 * i, 0.8, (i - 2) * -0.16) })
	end
	p(V(15, 0.4, 20), V(0, 0.2, 2), "c9efff")
end

function M.cristales(padre: Instance, cf: CFrame, k: number)
	local p = Kit.obra(padre, "CristalGigante", cf, k)
	disco(p, 9, 0.8, V(0, 0.4, 0), "e8fbff")
	for i = 0, 8 do
		local a, h = i * 2.4, if i == 0 then 22 else 6 + (i * 5) % 9
		local r = if i == 0 then 0 else 2.6 + (i % 3) * 1.6
		local w = if i == 0 then 4.4 else 2.2
		local giro = A(cos(a) * 0.28 * math.min(1, r), 0.8 + i, -sin(a) * 0.28 * math.min(1, r))
		p(V(w, h, w), V(sin(a) * r, h * 0.45, cos(a) * r), if i % 3 == 0 then "6fefff" elseif i % 3 == 1 then "a9d8ff" else "e8fbff", { neon = i % 3 == 0, transp = if i % 3 == 0 then 0.1 else 0.18, rot = giro, solido = i == 0 })
	end
end

function M.castillo(padre: Instance, cf: CFrame, k: number)
	local p = Kit.obra(padre, "CastilloDeHielo", cf, k)
	p(V(16, 11, 12), V(0, 5.5, 2), "b9e2f7", { solido = true })
	p(V(16.6, 1, 12.6), V(0, 11.4, 2), "ffffff")
	for i = -3, 3 do
		p(V(1.4, 1.6, 1.2), V(i * 2.4, 12.6, -3.6), "ffffff")
	end
	p(V(5, 7, 0.8), V(0, 3.5, -4.2), "3f6fb5")
	p(V(6, 0.9, 1.2), V(0, 7.3, -4.3), "ffffff")
	for _, x in { -8.6, 8.6 } do
		for i = 0, 3 do
			p(V(5.6, 4.4, 5.6), V(x, 2.2 + i * 4.4, -2.6), if i % 2 == 0 then "9ccbee" else "b9e2f7", { solido = i < 3 })
		end
		for i = 0, 3 do
			p(V(6.4 - i * 1.6, 1.8, 6.4 - i * 1.6), V(x, 18.4 + i * 1.7, -2.6), if i % 2 == 0 then "3f6fb5" else "5f8fd4")
		end
		p(V(1, 2.4, 1), V(x, 25.4, -2.6), "6fefff", { neon = true })
		p(V(1.6, 2.6, 0.5), V(x, 10, -5.5), "6fefff", { neon = true })
	end
end

function M.pinoNevado(p: Poner, x: number, z: number, v: number)
	p(V(1.2, 3, 1.2), V(x, 1.5, z), "6b4c3a")
	for i = 0, 3 do
		local w = 6.4 - i * 1.5 + v * 0.3
		p(V(w, 1.6, w), V(x, 3.4 + i * 2.1, z), "3f7f8f", { rot = A(0, i * 0.4, 0) })
		p(V(w * 0.94, 0.7, w * 0.94), V(x, 4.5 + i * 2.1, z), "ffffff", { rot = A(0, i * 0.4, 0) })
	end
end

function M.aurora(padre: Instance, c: Vector3, radio: number)
	local cols = { "4dffc3", "5ab8ff", "b66bff" }
	for f = 1, 3 do
		local p, m = Kit.obra(padre, "Aurora", CF(c + V(0, 46 + f * 9, 0)) * A(0, f * 1.1, 0), 1)
		for i = -6, 6 do
			p(V(9, 15 - math.abs(i), 0.4), V(i * 8.4, sin(i * 0.9 + f) * 5, radio * 0.55 + cos(i * 0.7 + f) * 9), cols[f], { neon = true, transp = 0.72, rot = A(0, sin(i * 0.7 + f) * 0.6, 0) })
		end
		Kit.animar(m, "Flota", { Amp = 4, Vel = 0.35, Fase = f * 2, Centro = m:GetPivot() })
	end
end

-- ============================================================ CIELO
function M.partenon(padre: Instance, cf: CFrame, k: number)
	local p = Kit.obra(padre, "TemploBlanco", cf, k)
	for i = 0, 2 do
		p(V(28 - i * 2.4, 1, 20 - i * 2.4), V(0, 0.5 + i, 0), if i % 2 == 0 then "ffffff" else "eef2ff", { solido = true })
	end
	for _, z in { -7, 7 } do
		for i = -2, 2 do
			p(V(2.6, 0.8, 2.6), V(i * 5, 3.4, z), "ffd45a")
			p(V(1.9, 11, 1.9), V(i * 5, 9, z), "ffffff", { solido = true })
			p(V(2.8, 0.9, 2.8), V(i * 5, 14.9, z), "ffd45a")
		end
	end
	p(V(25, 1.8, 18), V(0, 16.2, 0), "eef2ff")
	p(V(25.6, 0.6, 18.6), V(0, 17.4, 0), "ffd45a")
	for i = 0, 4 do
		p(V(24 - i * 4.8, 1.5, 18), V(0, 18.4 + i * 1.5, 0), if i % 2 == 0 then "ffffff" else "e3eaff")
	end
	p(V(3, 3, 0.6), V(0, 20, -9.2), "7fe6ff", { neon = true, rot = A(0, 0, 0.785) })
	p(V(3, 5, 3), V(0, 5.5, 0), "ffd45a")
	p(V(2.4, 2.4, 2.4), V(0, 10, 0), "7fe6ff", { neon = true, rot = A(0.6, 0.8, 0) })
end

function M.arcoDorado(padre: Instance, cf: CFrame, k: number)
	local p = Kit.obra(padre, "PuertaDelCielo", cf, k)
	for s = -1, 1, 2 do
		p(V(6, 3, 6), V(s * 8, 1.5, 0), "ffffff", { solido = true })
		p(V(3.6, 15, 3.6), V(s * 8, 10, 0), "ffd45a", { solido = true })
		p(V(4.6, 1.2, 4.6), V(s * 8, 18, 0), "ffffff")
		for i = 0, 2 do -- alas
			p(V(7 - i * 1.6, 1.3, 1), V(s * (13 - i * 0.6), 12 + i * 2, 0), "ffffff", { rot = A(0, 0, s * (0.5 + i * 0.12)) })
		end
	end
	for i = 0, 8 do
		local a = i / 8 * pi
		p(V(4, 3, 3), V(cos(a) * 8, 18.6 + sin(a) * 7, 0), if i % 2 == 0 then "ffd45a" else "ffffff", { rot = A(0, 0, a - pi / 2) })
	end
	p(V(3.4, 3.4, 3.4), V(0, 27.6, 0), "7fe6ff", { neon = true, rot = A(0.6, 0.8, 0) })
end

function M.fuente(padre: Instance, cf: CFrame, k: number)
	local p = Kit.obra(padre, "Fuente", cf, k)
	disco(p, 9, 1.6, V(0, 0.8, 0), "ffffff", { solido = true })
	disco(p, 8, 0.4, V(0, 1.7, 0), "7fe6ff", { transp = 0.15 })
	p(V(2, 6, 2), V(0, 3.6, 0), "ffd45a")
	disco(p, 4.6, 0.9, V(0, 6.6, 0), "ffffff")
	disco(p, 4, 0.3, V(0, 7.1, 0), "7fe6ff", { transp = 0.15 })
	p(V(1.4, 4, 1.4), V(0, 8.6, 0), "ffd45a")
	disco(p, 2.2, 0.7, V(0, 10.7, 0), "ffffff")
	for i = 0, 7 do
		local a = i * pi / 4
		p(V(0.7, 5.2, 0.7), V(sin(a) * 4.7, 4.2, cos(a) * 4.7), "bdf3ff", { transp = 0.25 })
		p(V(0.5, 3.4, 0.5), V(sin(a) * 2.3, 8.8, cos(a) * 2.3), "bdf3ff", { transp = 0.25 })
	end
end

function M.nube(p: Poner, x: number, z: number, v: number)
	p(V(7, 2.6, 5), V(x, 1.4, z), "ffffff", { transp = 0.05 })
	p(V(4.6, 2.6, 4), V(x + 1, 3.3, z + 0.4), "ffffff", { transp = 0.05 })
	p(V(3.4, 2, 3.2), V(x - 3.6, 1.2, z - 0.8), "eef4ff", { transp = 0.05 })
	if v == 2 then
		for i, c in { "ff5d6d", "ffd23f", "4dd97a", "4da6ff" } do
			for j = 0, 6 do
				local a, r = j / 6 * pi, 7.4 - i * 0.7
				p(V(2.6 - i * 0.12, 0.7, 0.7), V(x + cos(a) * r, 2.4 + sin(a) * r, z), c, { transp = 0.15, rot = A(0, 0, a - pi / 2) })
			end
		end
	end
end

-- ============================================================ VOLCÁN
function M.volcan(padre: Instance, cf: CFrame, k: number)
	local p = Kit.obra(padre, "Volcan", cf, k)
	for i = 0, 7 do
		local w = 32 - i * 3.1
		p(V(w, 3.2, w), V(0, 1.6 + i * 3.2, 0), if i % 2 == 0 then "2b181d" else "3d2429", { rot = A(0, i * 0.16, 0), solido = true })
	end
	local q, m = Kit.obra(padre, "Lava", cf, k)
	q(V(7.4, 0.8, 7.4), V(0, 25.8, 0), "ffc22e", { neon = true })
	for r = 0, 3 do -- ríos de lava que bajan por las terrazas
		local g = A(0, r * pi / 2 + 0.5, 0)
		for i = 0, 7 do
			local z = -(32 - i * 3.1) / 2 - 0.15
			q(V(2.2 + (r % 2), 3.4, 0.5), g * V((i % 2) * 0.6, 1.6 + i * 3.2, z), if (i + r) % 2 == 0 then "ff5a14" else "ff8c1a", { neon = true, rot = g })
			q(V(2.2 + (r % 2), 0.4, 1.8), g * V((i % 2) * 0.6, 3.35 + i * 3.2, z + 0.8), "ffb01f", { neon = true, rot = g })
		end
	end
	Kit.animar(m, "Lava", { Fase = 0 })
	for i = 0, 6 do -- columna de humo
		p(V(5 + i, 4, 5 + i), V(sin(i) * 1.6, 29 + i * 3.6, cos(i) * 1.6), "5d4a52", { transp = 0.35 + i * 0.08, rot = A(0, i, 0) })
	end
end

function M.meteorito(padre: Instance, cf: CFrame, k: number)
	local p = Kit.obra(padre, "Meteorito", cf, k)
	disco(p, 10, 0.5, V(0, 0.25, 0), "1a0e12")
	for i = 0, 9 do
		local a = i * 0.63
		p(V(3.4, 1.6 + i % 3, 2.6), V(sin(a) * 9.6, 0.7, cos(a) * 9.6), "3d2429", { rot = A(0.3, a, 0) })
	end
	p(V(9, 8, 9), V(0, 4, 0), "4a3a44", { rot = A(0.35, 0.5, 0.2), solido = true })
	p(V(6.4, 9.6, 6.6), V(0.4, 4.2, 0), "3a2c36", { rot = A(0.1, 1.1, 0.4) })
	for i = 0, 5 do
		local a = i * 1.05
		p(V(1.3, 3.6, 1), V(sin(a) * 4.7, 3.6 + (i % 2) * 2, cos(a) * 4.7), "ff7a14", { neon = true, rot = A(0, a, 0.5) })
	end
end

function M.rocasFlotantes(padre: Instance, cf: CFrame, k: number)
	for i = 0, 4 do
		local a = i * 1.26
		local p, m = Kit.obra(padre, "RocaFlotante", cf * CF(V(sin(a) * 9, 9 + i * 4.6, cos(a) * 9) * k) * A(0, a, 0), k)
		p(V(6 - i * 0.6, 2, 5 - i * 0.5), V(0, 0, 0), "3d2429")
		p(V(4 - i * 0.4, 2.4, 3.4), V(0, -1.9, 0), "2b181d")
		p(V(1.8, 1.8, 1.6), V(0, -3.6, 0), "ff5a14", { neon = true })
		Kit.animar(m, "Flota", { Amp = 1.6, Vel = 0.7, Fase = i * 1.3, Centro = m:GetPivot() })
	end
	local p = Kit.obra(padre, "PozoDeLava", cf, k)
	disco(p, 11, 0.7, V(0, 0.35, 0), "2b181d")
	local q, m = Kit.obra(padre, "Lava", cf, k)
	disco(q, 9.4, 0.6, V(0, 0.55, 0), "ff5a14", { neon = true })
	disco(q, 5.6, 0.64, V(1, 0.6, 0.6), "ffa51f", { neon = true })
	Kit.animar(m, "Lava", { Fase = 2 })
end

-- ============================================================ ESPACIO
function M.planeta(padre: Instance, pos: Vector3, r: number, c1: string, c2: string, anillo: boolean, fase: number)
	local p, m = Kit.obra(padre, "Planeta", CF(pos) * A(0.4, fase, 0.35), r)
	p(V(2, 2, 2), V(0, 0, 0), c1, { bola = true, sombra = false })
	-- franjas y continentes: cubos hundidos en la esfera
	for i = 0, 6 do
		local a, b = i * 2.4, sin(i * 1.7) * 0.7
		p(V(0.7, 0.36, 0.7), V(sin(a) * cos(b), sin(b), cos(a) * cos(b)) * 0.78, c2, { sombra = false, rot = A(0, a, 0) })
	end
	if anillo then
		for i = 0, 19 do
			local a = i / 20 * pi * 2
			p(V(0.56, 0.07, 0.42), V(sin(a) * 1.7, 0, cos(a) * 1.7), if i % 2 == 0 then c2 else "fff0d8", { sombra = false, rot = A(0, a, 0) })
		end
	end
	Kit.animar(m, "Gira", { Eje = V(0, 1, 0), Vel = 0.12, Centro = m:GetPivot() })
end

function M.cohete(padre: Instance, cf: CFrame, k: number)
	local p = Kit.obra(padre, "Cohete", cf, k)
	disco(p, 11, 1, V(0, 0.5, 0), "3a3f66", { solido = true })
	disco(p, 9, 1.1, V(0, 0.55, 0), "565d8f")
	for i = 0, 3 do
		p(V(6.6, 5, 6.6), V(0, 7 + i * 5, 0), if i == 1 then "ff4d6d" else "f2f4ff", { solido = true })
	end
	for i = 0, 3 do
		p(V(6 - i * 1.6, 2, 6 - i * 1.6), V(0, 25.4 + i * 1.9, 0), if i % 2 == 0 then "ff4d6d" else "e03a5a")
	end
	disco(p, 1.7, 0.8, V(0, 18, -3), "8fe9ff")
	p(V(3, 3, 0.6), V(0, 18, -3.5), "38e1ff", { neon = true, rot = A(0, 0, 0.785) })
	for i = 0, 3 do
		local g = A(0, i * pi / 2 + pi / 4, 0)
		p(V(1, 7, 4.4), g * V(0, 6, 5), "ff4d6d", { rot = g })
		p(V(1.2, 2.6, 2), g * V(0, 1.9, 6.4), "3a3f66", { rot = g })
	end
	p(V(3.6, 2.4, 3.6), V(0, 3.2, 0), "ffb21e", { neon = true })
	for i = 0, 6 do -- torre de lanzamiento
		p(V(3, 0.5, 3), V(8, 2 + i * 4, 0), "b9c2f2")
	end
	for _, d in { V(6.7, 14, 1.3), V(6.7, 14, -1.3), V(9.3, 14, 1.3), V(9.3, 14, -1.3) } do
		p(V(0.5, 27, 0.5), d, "8f97c9")
	end
end

function M.antena(padre: Instance, cf: CFrame, k: number)
	local p = Kit.obra(padre, "BaseLunar", cf, k)
	disco(p, 9, 1, V(0, 0.5, 0), "3a3f66", { solido = true })
	p(V(11, 5, 8), V(0, 3.4, 2), "f2f4ff", { solido = true })
	p(V(8, 2.4, 6), V(0, 7, 2), "b9c2f2")
	p(V(8, 1.6, 0.6), V(0, 4, -2.1), "38e1ff", { neon = true })
	p(V(1.4, 9, 1.4), V(0, 11, 2), "8f97c9")
	for i = 0, 7 do
		local a = i * pi / 4
		p(V(2.6, 0.5, 3), V(sin(a) * 2.8, 16.5 + 1, 2 + cos(a) * 2.8), if i % 2 == 0 then "ffffff" else "d3daff", { rot = A(0, a, 0) * A(-0.6, 0, 0) })
	end
	p(V(0.6, 4, 0.6), V(0, 18, 2), "ff4fe6", { neon = true })
	for s = -1, 1, 2 do
		p(V(7, 0.4, 5), V(s * 10, 7, 2), "2f55c9", { rot = A(0, 0, s * 0.25) })
		p(V(0.6, 6, 0.6), V(s * 9, 3.6, 2), "8f97c9")
	end
end

function M.satelite(padre: Instance, pos: Vector3, k: number, fase: number)
	local cf = CF(pos) * A(0.3, fase, 0.2)
	local p, m = Kit.obra(padre, "Satelite", cf, k)
	p(V(3, 3, 4), V(0, 0, 0), "ffd45a")
	p(V(2, 2, 1), V(0, 0, -2.5), "38e1ff", { neon = true })
	for s = -1, 1, 2 do
		p(V(1.6, 0.4, 0.4), V(s * 2.2, 0, 0), "b9c2f2")
		p(V(6, 0.3, 3), V(s * 6, 0, 0), "2f55c9")
		p(V(0.3, 0.4, 3.1), V(s * 6, 0, 0), "b9c2f2")
	end
	Kit.animar(m, "Flota", { Amp = 5, Vel = 0.4, Fase = fase, Centro = m:GetPivot() })
end

function M.nebulosa(padre: Instance, c: Vector3)
	local p = Kit.obra(padre, "Nebulosa", CF(c), 1)
	local cols = { "ff4fe6", "5b48ff", "38e1ff", "b26bff" }
	for i = 0, 13 do
		local a, r = i * 0.7, 270 + (i % 4) * 40
		p(V(90, 26, 40) * (0.8 + (i % 3) * 0.3), V(sin(a) * r, (i % 5) * 34 - 40, cos(a) * r), cols[i % 4 + 1], { neon = true, transp = 0.88, rot = A(0.2 * (i % 3), a, 0.3) })
	end
end

function M.asteroides(padre: Instance, c: Vector3, radio: number)
	for i = 0, 15 do
		local a = i / 16 * pi * 2
		local p, m = Kit.obra(padre, "Asteroide", CF(c + V(sin(a) * radio, 14 + sin(i * 2.1) * 20, cos(a) * radio)) * A(i, i * 2, 0), 1 + (i % 4) * 0.5)
		p(V(6, 5, 5.4), V(0, 0, 0), "5d5a86")
		p(V(4.4, 6, 4.2), V(0.6, 0.3, 0.4), "4a4770", { rot = A(0.5, 0.6, 0) })
		if i % 4 == 0 then
			p(V(1.4, 3, 1.4), V(1, 3, 0), "ff4fe6", { neon = true, rot = A(0.3, 0.8, 0) })
		end
		Kit.animar(m, "Flota", { Amp = 3, Vel = 0.3, Fase = i, Centro = m:GetPivot() })
	end
end

function M.cristalNeon(p: Poner, x: number, z: number, v: number)
	local cols = if v % 2 == 0 then { "ff4fe6", "8f7bff", "38e1ff" } else { "38e1ff", "5b48d6", "ff4fe6" }
	for i = 1, 3 do
		p(V(1.5, 4 + i * 2, 1.5), V(x + (i - 2) * 1.8, 2 + i * 0.8, z + (i % 2) * 1.2), cols[i], { neon = i ~= 2, rot = A(0, 0.8, (i - 2) * -0.25) })
	end
	disco(p, 3.4, 0.5, V(x, 0.25, z), "2a2068")
end

-- ============================================================ DIMENSIÓN SECRETA
function M.portal(padre: Instance, cf: CFrame, k: number)
	local p = Kit.obra(padre, "Portal", cf, k)
	for i = 0, 2 do
		p(V(24 - i * 4, 1.4, 12 - i * 2.4), V(0, 0.7 + i * 1.4, 0), if i % 2 == 0 then "1b0c2e" else "2b1248", { solido = true })
	end
	for i = 0, 17 do
		local a = i / 18 * pi * 2
		p(V(4.2, 3, 3.4), V(sin(a) * 10.4, 15 + cos(a) * 10.4, 0), if i % 3 == 0 then "cdb6ff" else "1b0c2e", { rot = A(0, 0, -a) })
		if i % 3 == 0 then
			p(V(1.4, 1.4, 4), V(sin(a) * 10.4, 15 + cos(a) * 10.4, 0), if i % 2 == 0 then "2ffff0" else "ff2fd0", { neon = true, rot = A(0, 0, -a + 0.785) })
		end
	end
	local centro = cf * CF(V(0, 15, 0) * k)
	local q, m = Kit.obra(padre, "Remolino", centro, k)
	for i = 0, 11 do
		local a, r = i * 1.05, 1.4 + i * 0.6
		q(V(5.4 - i * 0.12, 2.6, 0.5), V(sin(a) * r, cos(a) * r, (i % 3) * 0.2), ({ "ff2fd0", "7a1fd0", "2ffff0" })[i % 3 + 1], { neon = true, transp = 0.2, rot = A(0, 0, -a + 0.5) })
	end
	Kit.animar(m, "Gira", { Eje = V(0, 0, 1), Vel = -1.1, Centro = centro })
end

function M.obelisco(padre: Instance, cf: CFrame, k: number)
	local p = Kit.obra(padre, "OjoDelVacio", cf, k)
	p(V(12, 2, 12), V(0, 1, 0), "1b0c2e", { solido = true })
	for i = 0, 5 do
		p(V(7 - i * 0.7, 4, 7 - i * 0.7), V(0, 4 + i * 4, 0), if i % 2 == 0 then "2b1248" else "3a1a5c", { rot = A(0, i * 0.26, 0), solido = i < 3 })
		p(V(7.2 - i * 0.7, 0.4, 7.2 - i * 0.7), V(0, 6 + i * 4, 0), if i % 2 == 0 then "2ffff0" else "ff2fd0", { neon = true, rot = A(0, i * 0.26, 0) })
	end
	local q, m = Kit.obra(padre, "Ojo", cf * CF(V(0, 33, 0) * k), k)
	q(V(9, 6, 2.4), V(0, 0, 0), "ffffff", { rot = A(0, 0, 0.785) })
	q(V(4, 4, 2.8), V(0, 0, 0), "ff2fd0", { neon = true })
	q(V(1.6, 4.4, 3.2), V(0, 0, 0), "120818")
	Kit.animar(m, "Flota", { Amp = 1.6, Vel = 0.8, Fase = 0, Giro = 0.4, Centro = m:GetPivot() })
end

function M.escaleras(padre: Instance, cf: CFrame, k: number)
	for i = 0, 8 do -- escalera imposible en espiral
		local a = i * 0.55
		local p, m = Kit.obra(padre, "Escalon", cf * CF(V(sin(a) * 8, 1.5 + i * 3, cos(a) * 8) * k) * A(0, a, 0), k)
		p(V(6, 1, 4), V(0, 0, 0), if i % 2 == 0 then "3a1a5c" else "4d2478")
		p(V(6.2, 0.4, 0.5), V(0, 0.4, -2), if i % 2 == 0 then "2ffff0" else "ff2fd0", { neon = true })
		Kit.animar(m, "Flota", { Amp = 0.9, Vel = 0.9, Fase = i * 0.7, Centro = m:GetPivot() })
	end
	local p, m = Kit.obra(padre, "PuertaFlotante", cf * CF(V(0, 33, 0) * k), k)
	p(V(8, 12, 1.4), V(0, 0, 0), "cdb6ff")
	p(V(5.4, 9.6, 1.6), V(0, -0.6, 0), "ff2fd0", { neon = true })
	Kit.animar(m, "Flota", { Amp = 1.4, Vel = 0.6, Fase = 3, Giro = 0.25, Centro = m:GetPivot() })
end

function M.cristalFlotante(padre: Instance, pos: Vector3, k: number, fase: number)
	local p, m = Kit.obra(padre, "CristalFlotante", CF(pos), k)
	local c = if fase % 2 < 1 then "2ffff0" else "ff2fd0"
	p(V(2.4, 5, 2.4), V(0, 0, 0), c, { neon = true, rot = A(0, 0.8, 0) })
	p(V(1.5, 7.4, 1.5), V(0, 0, 0), "ffffff", { neon = true, transp = 0.35, rot = A(0, 0.2, 0) })
	Kit.animar(m, "Flota", { Amp = 2, Vel = 0.8, Fase = fase, Giro = 0.8, Centro = m:GetPivot() })
end

-- ============================================================ detalles pequeños por bioma
function M.detalle(p: Poner, b: number, x: number, z: number, v: number)
	if b == 1 then
		if v <= 2 then
			M.arbol(p, x, z, v, 1)
		elseif v == 3 then
			for i = 0, 3 do
				flor(p, x + sin(i * 1.7) * 2, z + cos(i * 1.7) * 2, ({ "ff5d8f", "ffffff", "ffd23f", "b388ff" })[i + 1], 1.4 + i * 0.2)
			end
		else
			p(V(4, 2.4, 3), V(x, 1.2, z), "b9a795", { rot = A(0, v, 0) })
			p(V(2.4, 1.6, 2.2), V(x + 1.4, 3, z), "a08e7c", { rot = A(0, 0.4, 0) })
			p(V(3, 0.5, 2.4), V(x - 0.3, 2.6, z), "7ad14a")
		end
	elseif b == 2 then
		if v <= 2 then
			M.arbol(p, x, z, v, 2)
		elseif v == 3 then
			for i = 0, 4 do
				local a = i * 1.26
				p(V(1.2, 0.4, 4), V(x + sin(a) * 1.7, 1.5, z + cos(a) * 1.7), if i % 2 == 0 then "2fa35a" else "49c878", { rot = A(0, a, 0) * A(-0.5, 0, 0) })
			end
			p(V(1, 1.8, 1), V(x, 1.6, z), "ff5da8")
		else
			p(V(1.2, 4, 1.2), V(x, 2, z), "f3e6d0") -- seta gigante
			p(V(5, 1.4, 5), V(x, 4.4, z), "e5484d")
			p(V(3.2, 1, 3.2), V(x, 5.5, z), "e5484d")
			p(V(1, 0.3, 1), V(x + 1.2, 5.2, z - 1.4), "ffffff")
		end
	elseif b == 3 then
		if v <= 2 then
			M.cactus(p, x, z, v)
		elseif v == 3 then
			palmera(p, x, z, 9, x)
		else
			p(V(5, 2, 4), V(x, 1, z), "d98f50", { rot = A(0, v, 0) })
			p(V(3.4, 2.4, 3), V(x + 0.6, 3, z), "c98048", { rot = A(0, 0.5, 0) })
		end
	elseif b == 4 then
		if v <= 2 then
			M.pinoNevado(p, x, z, v)
		elseif v == 3 then
			p(V(3.6, 3.2, 3.6), V(x, 1.6, z), "ffffff") -- muñeco de nieve
			p(V(2.8, 2.6, 2.8), V(x, 4.4, z), "ffffff")
			p(V(0.5, 0.5, 1.6), V(x, 4.5, z - 2), "ff8c2e")
			p(V(3, 0.7, 3), V(x, 3.3, z), "e5484d")
			p(V(2, 1.8, 2), V(x, 6.4, z), "2b3a67")
		else
			for i = 1, 3 do
				p(V(1.4, 3 + i * 1.6, 1.4), V(x + (i - 2) * 1.7, 1.4 + i * 0.7, z), if i == 2 then "6fefff" else "d8f6ff", { neon = i == 2, rot = A(0, 0.8, (i - 2) * -0.3) })
			end
		end
	elseif b == 5 then
		if v <= 2 then
			M.nube(p, x, z, v)
		elseif v == 3 then
			columna(p, x, z, 9, "ffffff", "ffd45a")
			p(V(1.8, 1.8, 1.8), V(x, 12, z), "7fe6ff", { neon = true, rot = A(0.6, 0.8, 0) })
		else
			p(V(1.2, 5, 1.2), V(x, 2.5, z), "fff0c8")
			p(V(5.4, 2.6, 5.4), V(x, 6, z), "ffc4dc")
			p(V(3.6, 2, 3.6), V(x + 0.4, 8.2, z), "ffe0ec")
		end
	elseif b == 6 then
		if v <= 2 then
			p(V(1.6, 7, 1.6), V(x, 3, z), "2b181d", { rot = A(0.15, 0.6, 0.12) }) -- árbol quemado
			p(V(1, 4, 1), V(x + 1.6, 6, z), "2b181d", { rot = A(0, 0, -0.8) })
			p(V(0.9, 3.4, 0.9), V(x - 1.2, 5.4, z + 0.4), "2b181d", { rot = A(0.3, 0, 0.8) })
			p(V(1.7, 0.6, 1.7), V(x, 2, z), "ff7a14", { neon = true, rot = A(0.15, 0.6, 0.12) })
		elseif v == 3 then
			for i = 1, 3 do
				p(V(2.2, 3 + i * 2, 2.2), V(x + (i - 2) * 2.1, 1.5 + i, z + (i % 2)), if i % 2 == 0 then "4a2f38" else "2b181d", { rot = A(0, i * 0.5, 0) })
			end
		else
			p(V(1.8, 6, 1.8), V(x, 3, z), "ff7a14", { neon = true, rot = A(0.2, 0.8, 0.2) })
			p(V(1.4, 4, 1.4), V(x + 1.7, 2, z), "ffb01f", { neon = true, rot = A(-0.1, 0.4, -0.35) })
			disco(p, 3, 0.6, V(x, 0.3, z), "2b181d")
		end
	elseif b == 7 then
		if v <= 2 then
			M.cristalNeon(p, x, z, v)
		elseif v == 3 then
			disco(p, 3.6, 0.6, V(x, 0.3, z), "4a3aa8") -- cráter
			disco(p, 2.4, 0.7, V(x, 0.35, z), "2a2068")
		else
			p(V(0.6, 7, 0.6), V(x, 3.5, z), "b9c2f2") -- bandera
			p(V(4, 2.4, 0.3), V(x + 2.2, 5.8, z), "ff4d6d")
			p(V(1, 1, 0.4), V(x + 2.2, 5.8, z), "ffe66b", { rot = A(0, 0, 0.785) })
		end
	else
		if v <= 2 then
			for i = 1, 4 do
				p(V(2, 2, 2) * (1.2 - i * 0.15), V(x + (i % 2 - 0.5) * 3, 1 + i * 2.4, z + (i % 3 - 1) * 1.5), if (i + v) % 2 == 0 then "ff2fd0" else "2ffff0", { neon = true, rot = A(i, i * 1.7, 0) })
			end
			p(V(4, 3, 4), V(x, 1, z), "2b1248", { rot = A(0.2, 0.4, 0.1) })
		elseif v == 3 then
			for i = 0, 3 do -- tentáculo
				p(V(2 - i * 0.35, 3, 2 - i * 0.35), V(x + i * i * 0.35, 1.4 + i * 2.4, z), if i % 2 == 0 then "4d2478" else "6a35a0", { rot = A(0, 0, -i * 0.24) })
			end
		else
			p(V(4.6, 7, 1), V(x, 3.5, z), "1b0c2e", { rot = A(0, v, 0.08) }) -- espejo
			p(V(3.4, 5.6, 1.2), V(x, 3.6, z), "cdb6ff", { rot = A(0, v, 0.08) })
			p(V(0.4, 5, 1.3), V(x, 3.6, z), "2ffff0", { neon = true, rot = A(0, v, 0.5) })
		end
	end
end

-- ============================================================ LOBBY
-- Fuente central: tres pisos de agua y, arriba, un animal dorado de verdad (el mismo modelo del juego).
function M.fuenteCentral(padre: Instance, estatua: Model)
	local p = Kit.obra(padre, "FuenteCentral", CF(), 1)
	disco(p, 13, 0.8, V(0, 0.9, 0), "ffffff", { solido = true })
	disco(p, 12, 2.2, V(0, 1.6, 0), "c9d6ee", { solido = true })
	disco(p, 11, 0.5, V(0, 2.6, 0), "45c8f5", { transp = 0.12 })
	disco(p, 6.2, 3.4, V(0, 3.4, 0), "ffffff", { solido = true })
	disco(p, 5.6, 0.5, V(0, 5.1, 0), "45c8f5", { transp = 0.12 })
	disco(p, 3.4, 5, V(0, 6.4, 0), "ffd45a", { solido = true })
	disco(p, 4, 0.8, V(0, 9.2, 0), "ffffff")
	for i = 0, 7 do
		local a = i * pi / 4
		local r = A(0, a, 0)
		p(V(3, 2.6, 0.7), r * V(0, 4, -6.6), "7fe0ff", { transp = 0.2, rot = r })
		p(V(1.8, 1.8, 1.8), r * V(0, 3.6, -12), "ffd45a", { rot = r })
		local chorro = p(V(0.8, 0.8, 0.8), r * V(0, 4.6, -12), "ffffff", { rot = r * A(-0.75, 0, 0), transp = 0.4 })
		if i % 2 == 0 then
			Kit.chispas(chorro, "7fe0ff", 14, 13, 0.7)
		end
	end
	estatua.Name = "EstatuaDorada"
	estatua.Parent = padre
end

local function toldo(p: Poner, ancho: number, y: number, z: number, c1: string, c2: string)
	local n = 7
	for i = 0, n - 1 do
		local x = (i - (n - 1) / 2) * ancho / n
		p(V(ancho / n, 0.7, 6), V(x, y, z), if i % 2 == 0 then c1 else c2, { rot = A(-0.38, 0, 0) })
		p(V(ancho / n, 1.4, 0.5), V(x, y - 1.7, z - 2.8), if i % 2 == 0 then c1 else c2)
	end
end

local function rotulo(p: Poner, texto: string, ancho: number, y: number, z: number, c: string)
	p(V(ancho + 1.4, 5.4, 0.7), V(0, y, z + 0.3), "ffcf2e")
	local t = p(V(ancho, 4.2, 0.8), V(0, y, z), c)
	Kit.texto(t, texto)
end

-- Tienda de mejoras: mostrador con botas de salto y monedas. El botón abre el mismo panel de siempre.
function M.tienda(padre: Instance, cf: CFrame, k: number): (BasePart, BasePart)
	local p = Kit.obra(padre, "TiendaMejoras", cf, k)
	p(V(28, 1, 20), V(0, 0.5, 0), "e8d3b0", { solido = true })
	p(V(24, 12, 9), V(0, 7, 5), "fff3dc", { solido = true })
	for _, x in { -11.6, -4, 4, 11.6 } do
		p(V(1.1, 12.4, 0.8), V(x, 7, 0.4), "b5673a")
	end
	for i = 0, 3 do
		p(V(26 - i * 4, 1.8, 11), V(0, 13.8 + i * 1.7, 5), if i % 2 == 0 then "38a4ff" else "2b86d6")
	end
	toldo(p, 24, 10.4, -2.4, "ff4f7d", "ffffff")
	rotulo(p, "MEJORAS", 15, 17, -1, "1f57ad")
	local mostrador = p(V(18, 3.4, 2.6), V(0, 2.7, -3.6), "a8733c", { solido = true })
	p(V(19, 0.6, 3.4), V(0, 4.6, -3.6), "d9a35c")
	for i, x in { -6, 0, 6 } do -- botas de salto en vitrina
		local c = ({ "46e070", "38a4ff", "a640ff" })[i]
		p(V(1.8, 1.5, 1.2), V(x, 5.8, -3.4), c)
		p(V(1.8, 1, 2.2), V(x, 5.4, -4), c)
		p(V(2, 0.4, 2.4), V(x, 5, -4), "ffffff")
		p(V(0.6, 1.8, 0.3), V(x, 8.2, -3.4), c, { neon = true })
	end
	for i = 0, 2 do
		p(V(2.6, 2.4 + i, 2.6), V(-11.4 + (i % 2) * 22.6, 2.2 + i * 0.4, -6 + i), "c98f52", { rot = A(0, i * 0.5, 0) })
	end
	-- probador de estilo, al lado
	p(V(9, 1, 9), V(20, 0.5, -1), "ffc4dc", { solido = true })
	p(V(8, 10, 1), V(20, 6, 2.6), "ff8fc0", { solido = true })
	local espejo = p(V(5.4, 8, 0.5), V(20, 5.6, 1.9), "d6f3ff")
	espejo.Reflectance = 0.35
	p(V(6.6, 0.8, 0.9), V(20, 10, 1.8), "ffcf2e")
	local t = p(V(8, 2.6, 0.8), V(20, 12.6, 2.4), "a640ff")
	Kit.texto(t, "ESTILO")
	return mostrador, espejo
end

-- Laboratorio de fusiones: cuatro cápsulas alimentan una esfera central.
function M.laboratorio(padre: Instance, cf: CFrame, k: number): BasePart
	local p = Kit.obra(padre, "Laboratorio", cf, k)
	disco(p, 15, 1, V(0, 0.5, 0), "3a3f66", { solido = true })
	disco(p, 13.6, 0.4, V(0, 1.1, 0), "565d8f")
	disco(p, 5, 1.4, V(0, 1.6, 0), "b9c2f2", { solido = true })
	local cols = { "ffc62e", "7fe9ff", "ff6fd0", "9b6bff" }
	for i = 1, 4 do
		local a = (i - 0.5) * pi / 2
		local r = A(0, a, 0)
		disco(p, 2.4, 1.2, r * V(0, 1.6, -10), "b9c2f2")
		disco(p, 2, 6, r * V(0, 5, -10), cols[i], { transp = 0.45 })
		disco(p, 2.4, 1, r * V(0, 8.4, -10), "b9c2f2")
		p(V(1.4, 1.4, 1.4), r * V(0, 5, -10), cols[i], { neon = true, rot = A(0.6, a, 0) })
		p(V(0.8, 0.8, 5.4), r * V(0, 1.7, -6.2), cols[i], { neon = true, rot = r }) -- tubo
	end
	local nucleo = p(V(4.6, 4.6, 4.6), V(0, 7, 0), "ffffff", { neon = true, bola = true })
	Kit.chispas(nucleo, "9b6bff", 12, 6, 0.8)
	local q, anillos = Kit.obra(padre, "AnillosFusion", cf * CF(V(0, 7, 0) * k), k)
	for i = 0, 11 do
		local a = i / 12 * pi * 2
		q(V(2.2, 0.6, 0.9), V(sin(a) * 4.2, 0, cos(a) * 4.2), cols[i % 4 + 1], { rot = A(0, a, 0) })
	end
	Kit.animar(anillos, "Gira", { Eje = V(0.3, 1, 0).Unit, Vel = 1.4, Centro = cf * CF(V(0, 7, 0) * k) })
	for _, x in { -8, 8 } do
		p(V(1.2, 15, 1.2), V(x, 8, 7), "565d8f")
	end
	p(V(19, 5.4, 0.8), V(0, 17, 7), "ffcf2e")
	Kit.texto(p(V(17.6, 4.2, 1), V(0, 17, 6.8), "6a2fc0"), "FUSIONES")
	local consola = p(V(6, 3, 2), V(0, 2.4, -7.2), "565d8f", { solido = true, rot = A(0.2, 0, 0) })
	p(V(5, 1.6, 0.4), V(0, 3.4, -8.1), "38e1ff", { neon = true, rot = A(0.5, 0, 0) })
	return consola
end

-- Campamento de eventos: gong, banderas y tablón con el evento en curso (lo escribe el cliente).
function M.campamento(padre: Instance, cf: CFrame, k: number)
	local p = Kit.obra(padre, "Campamento", cf, k)
	disco(p, 14, 0.7, V(0, 0.35, 0), "d9b98a", { solido = true })
	for _, x in { -7, 7 } do
		p(V(1.4, 13, 1.4), V(x, 6.8, 4), "7a4a2a")
		p(V(2, 1, 2), V(x, 13.6, 4), "ffcf2e")
	end
	p(V(17, 1.4, 1.6), V(0, 12.4, 4), "8f5f30")
	local t = p(V(13, 8, 0.6), V(0, 7.4, 4), "1b1433", { nombre = "TablonEvento" })
	t:AddTag("TablonEvento")
	p(V(14.2, 9.2, 0.4), V(0, 7.4, 4.3), "ff4f7d")
	for i = 0, 5 do -- hoguera
		p(V(0.9, 0.9, 4.4), V(0, 0.9, -5), "6b4526", { rot = A(0, i * pi / 6, 0) })
	end
	local fuego = p(V(1.8, 2.8, 1.8), V(0, 2.2, -5), "ff8c2e", { neon = true, rot = A(0, 0.8, 0) })
	Kit.chispas(fuego, "ff7a14", 10, 5, 1)
	for i = 0, 4 do -- troncos para sentarse
		local a = -1.5 + i * 0.75
		p(V(4.6, 1.5, 1.5), V(sin(a) * 9, 1.2, -5 - cos(a) * 6), "8f5f30", { rot = A(0, a, 0) })
	end
	for i, x in { -11, 11 } do -- tiendas de campaña
		local c = if i == 1 then "ff6a3d" else "38a4ff"
		p(V(5.4, 0.5, 7), V(x - 1.7, 3, 3), c, { rot = A(0, 0, 0.95) })
		p(V(5.4, 0.5, 7), V(x + 1.7, 3, 3), "ffffff", { rot = A(0, 0, -0.95) })
	end
end

-- Señal de madera con flecha y texto por las dos caras.
function M.senal(padre: Instance, cf: CFrame, texto: string, c: string, lado: number)
	local p = Kit.obra(padre, "Senal", cf, 1)
	p(V(1, 8, 1), V(0, 4, 0), "7a4a2a")
	p(V(1.6, 0.7, 1.6), V(0, 8.2, 0), "ffcf2e")
	local t = p(V(8, 2.4, 0.7), V(lado * 1.6, 6.4, 0), c)
	p(V(1.7, 1.7, 0.66), V(lado * 5.6, 6.4, 0), c, { rot = A(0, 0, pi / 4) })
	Kit.texto(t, texto, nil, Enum.NormalId.Front)
	Kit.texto(t, texto, nil, Enum.NormalId.Back)
end

-- Jardinera redonda y banco para la plaza.
function M.jardinera(padre: Instance, cf: CFrame, i: number)
	local p = Kit.obra(padre, "Jardinera", cf, 1)
	disco(p, 3.4, 1.6, V(0, 0.8, 0), "c9d6ee", { solido = true })
	disco(p, 2.9, 0.4, V(0, 1.6, 0), "7a4a2a")
	local cols = { "ff5d8f", "ffd23f", "b388ff", "ffffff" }
	local s = { tipo = "Viento", id = 1, base = V(0, 1.6, 0) }
	p(V(3.4, 2.4, 3.4), V(0, 2.8, 0), "4fae3a", { sub = s })
	for j = 0, 4 do
		local a = j * 1.26
		p(V(0.9, 0.9, 0.9), V(sin(a) * 1.7, 3 + (j % 2), cos(a) * 1.7), cols[(i + j) % 4 + 1], { sub = s })
	end
	p(V(6, 0.6, 1.8), V(0, 1.9, -5), "a8733c", { solido = true })
	p(V(6, 1.6, 0.5), V(0, 3, -4.3), "8f5f30")
	for _, x in { -2.3, 2.3 } do
		p(V(0.7, 1.6, 1.6), V(x, 0.8, -5), "5d6a86")
	end
end

return M
