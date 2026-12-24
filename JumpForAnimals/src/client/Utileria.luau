--!strict
-- Objetos pequeños que acompañan a las conductas: mariposas, agua, zzz, tierra, fuego, rayos, portales y corazones.
-- Cada animal tiene como mucho un juego a la vez y se reutiliza mientras dura.
local RS = game:GetService("ReplicatedStorage")
local Fichas = require(RS.Shared.Fichas)
local Calidad = require(script.Parent.Calidad)
local Utileria = { efectos = true }
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi = math.sin, math.cos, math.pi

local carpeta: Folder
local function pieza(m: Instance, tam: Vector3, c: string, neon: boolean?, transp: number?): Part
	local p = Instance.new("Part")
	p.Size = tam
	p.Color = Color3.fromHex(c)
	p.Material = if neon then Enum.Material.Neon else Enum.Material.Plastic
	p.Transparency = transp or 0
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = m
	return p
end

type Cosas = { tipo: string, m: Model, p: { Part } }

local function crear(tipo: string, forma: string, color: string): Cosas
	if not carpeta then
		carpeta = Instance.new("Folder")
		carpeta.Name = "Utileria"
		carpeta.Parent = workspace
	end
	local m = Instance.new("Model")
	local p = {}
	local function n(k: number, tam: Vector3, c: string, neon: boolean?, transp: number?)
		for _ = 1, k do
			table.insert(p, pieza(m, tam, c, neon, transp))
		end
	end
	if tipo == "corazon" then
		n(1, V(0.9, 0.9, 0.4), "ff4f7d", true)
		n(2, V(0.62, 0.62, 0.4), "ff4f7d", true)
	elseif tipo == "mariposa" then
		n(2, V(0.9, 0.08, 1), "ffb0e0")
		n(1, V(0.2, 0.2, 1), "3a2a40")
	elseif tipo == "siesta" then
		n(3, V(0.9, 0.2, 0.2), "bfe3ff", true)
	elseif tipo == "nado" then
		n(2, V(0.15, 1, 1), "7fe0ff", false, 0.45)
		p[1].Shape, p[2].Shape = Enum.PartType.Cylinder, Enum.PartType.Cylinder
		n(3, V(0.5, 0.5, 0.5), "dff6ff", false, 0.3)
	elseif tipo == "pasto" or tipo == "brinco" then
		n(4, V(0.25, 1.1, 0.25), "4fae3a")
	elseif tipo == "excava" then
		n(6, V(0.9, 0.7, 0.9), "a8733c")
	elseif forma == "fuego" then
		n(8, V(0.8, 0.8, 0.8), color, true)
	elseif forma == "orbes" then
		n(5, V(0.9, 0.9, 0.9), color, true)
	elseif forma == "rayo" then
		n(4, V(0.35, 3, 0.35), color, true)
	elseif forma == "anillo" then
		n(12, V(1.1, 0.25, 0.35), color, true)
	elseif forma == "portal" then
		n(12, V(1, 0.45, 0.45), color, true)
	end
	m.Parent = carpeta
	return { tipo = tipo, m = m, p = p }
end

function Utileria.quitar(d: any)
	if d.cosas then
		d.cosas.m:Destroy()
		d.cosas = nil
	end
end

-- que = id de la especie o "corazon". pos = pies del animal, u = avance de la conducta.
function Utileria.poner(d: any, que: string, pos: Vector3, alto: number, u: number, t: number)
	local f = Fichas[que]
	local tipo = if f then f.conducta else que
	local magia = f and f.magia
	local forma, color = if magia then magia[1] else "", if magia then magia[2] else "ffffff"
	if not Utileria.efectos or Calidad.nivel == "baja" or tipo == "acrobata" or tipo == "vuelo" or forma == "camuflaje" then
		Utileria.quitar(d)
		return
	end
	if d.cosas and d.cosas.tipo ~= tipo then
		Utileria.quitar(d)
	end
	local c: Cosas = d.cosas or crear(tipo, forma, color)
	d.cosas = c
	local p = c.p
	local mira = A(0, d.giro, 0)
	local ancho = d.vivo.ancho
	if tipo == "corazon" then
		local cf = CF(pos + V(0, alto + 1.8 + sin(t * 3) * 0.3, 0)) * A(0, t * 1.5, 0)
		p[1].CFrame = cf * A(0, 0, pi / 4)
		p[2].CFrame = cf * CF(-0.36, 0.42, 0)
		p[3].CFrame = cf * CF(0.36, 0.42, 0)
	elseif tipo == "mariposa" then
		local cf = CF(pos) * mira * CF(sin(t * 2.3) * 1.2, alto + 0.6 + sin(t * 4) * 0.7, -ancho * 0.5 - 1.6)
		local ala = sin(t * 22) * 0.9
		p[1].CFrame = cf * A(0, 0, ala) * CF(0.5, 0, 0)
		p[2].CFrame = cf * A(0, 0, -ala) * CF(-0.5, 0, 0)
		p[3].CFrame = cf
	elseif tipo == "siesta" then
		local k = t * 0.5 % 1
		local cf = CF(pos + V(1 + k, alto + 0.6 + k * 2.4, 0)) * A(0, 0.5, 0) * A(0, 0, 0.12)
		local e = 0.5 + k * 0.7
		local ver = if d.vivo.dormido then k * 0.8 else 1
		for i = 1, 3 do
			p[i].Transparency = ver
			p[i].Size = V((if i == 2 then 1.15 else 0.9) * e, 0.2 * e, 0.2)
		end
		p[1].CFrame = cf * CF(0, 0.42 * e, 0)
		p[2].CFrame = cf * A(0, 0, 0.8)
		p[3].CFrame = cf * CF(0, -0.42 * e, 0)
	elseif tipo == "nado" then
		local k = math.clamp(math.min(u, 1 - u) / 0.14, 0, 1)
		local r = (ancho * 1.25 + 1) * k
		local suelo = CF(pos.X, (d.suelo or pos.Y) + 0.25, pos.Z) * A(0, 0, pi / 2)
		p[1].Size, p[2].Size = V(0.2, r, r), V(0.24, r * (0.5 + t * 0.6 % 0.5), r * (0.5 + t * 0.6 % 0.5))
		p[1].CFrame, p[2].CFrame = suelo, suelo * CF(0.03, 0, 0)
		for i = 1, 3 do
			local q = (t * 0.9 + i / 3) % 1
			p[2 + i].CFrame = CF(pos + V(sin(i * 2.1) * r * 0.4, q * 3, cos(i * 2.1) * r * 0.4))
			p[2 + i].Transparency = 0.2 + q * 0.8
		end
	elseif tipo == "pasto" or tipo == "brinco" then
		for i = 1, 4 do
			p[i].CFrame = CF(pos) * mira * CF((i - 2.5) * 0.45, 0.5, -ancho * 0.5 - 0.4 - i % 2 * 0.4) * A(sin(t * 6 + i) * 0.25, 0, (i - 2.5) * 0.12)
			p[i].Transparency = if tipo == "brinco" and u < 0.55 then 1 else 0
		end
	elseif tipo == "excava" then
		for i = 1, 6 do
			local a, q = i / 6 * pi * 2, math.abs(sin(t * 4 + i * 1.7))
			p[i].CFrame = CF(pos.X, d.vivo.origen.Position.Y, pos.Z) * CF(sin(a) * ancho * 0.6, alto * 0.62 * 0.9 + q * 1.3 - 0.4, cos(a) * ancho * 0.6) * A(t + i, i, 0)
		end
	elseif forma == "fuego" then
		for i = 1, 8 do -- llamarada que sale de la boca
			local q = (t * 1.3 + i / 8) % 1
			p[i].CFrame = CF(pos) * mira * CF(sin(i * 2.4) * q * 1.4, alto * 0.72 + cos(i * 1.7) * q, -ancho * 0.5 - q * 6) * A(t * 4, i, 0)
			p[i].Size = V(1, 1, 1) * (0.4 + q * 0.9)
			p[i].Transparency = q
		end
	elseif forma == "orbes" then
		for i = 1, 5 do
			local a = t * 1.8 + i / 5 * pi * 2
			p[i].CFrame = CF(pos + V(sin(a) * (ancho * 0.5 + 1.6), alto * 0.6 + sin(t * 2 + i) * 1.2, cos(a) * (ancho * 0.5 + 1.6))) * A(t, a, 0)
		end
	elseif forma == "rayo" then
		local g = math.floor(t * 9) -- cambia de forma a golpes, como un relámpago
		for i = 1, 4 do
			p[i].CFrame = CF(pos + V(sin(g * 1.9 + i) * 0.8, alto + i * 2.5 - 0.6, cos(g * 2.7 + i) * 0.8)) * A(0, 0, sin(g * 3.1 + i * 2) * 0.6)
			p[i].Transparency = if g % 4 == 0 then 0.8 else 0.05
		end
	elseif forma == "anillo" then
		local q = t * 0.6 % 1
		for i = 1, 12 do
			local a = i / 12 * pi * 2
			local r = ancho * 0.4 + q * 5
			p[i].CFrame = CF(pos + V(sin(a) * r, 0.4 + q * alto, cos(a) * r)) * A(0, a, 0)
			p[i].Transparency = q
		end
	elseif forma == "portal" then
		local cf = CF(pos) * mira * CF(0, alto * 0.6, ancho * 0.5 + 1.2) * A(0, 0, t * 1.4)
		local r = alto * 0.55 + 0.5
		for i = 1, 12 do
			local a = i / 12 * pi * 2
			p[i].CFrame = cf * CF(cos(a) * r, sin(a) * r, 0) * A(0, 0, a + pi / 2)
		end
	end
end

return Utileria
