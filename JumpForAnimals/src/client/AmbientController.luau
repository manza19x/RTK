--!strict
-- Vida pequeña alrededor del jugador: mariposas de día, luciérnagas de noche y hojas que caen.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local HeightMap = require(RS.Shared.HeightMap)
local Calidad = require(script.Parent.Calidad)
local World = require(script.Parent.WorldController)
local Ambiente = { efectos = true }
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles

local COL = { "ffb0e0", "ffd23f", "7fd8ff", "ff8c5a", "c8a0ff" }
local MARIPOSAS = { [1] = true, [2] = true, [5] = true } -- biomas con mariposas
local HOJAS: { [number]: { Color3 } } = {
	[1] = { Color3.fromHex("8fd14f"), Color3.fromHex("ff9ec4") }, [2] = { Color3.fromHex("2fa35a"), Color3.fromHex("c8e05a") }, [5] = { Color3.fromHex("ffffff"), Color3.fromHex("ffc4dc") },
}
type Bicho = { casa: Vector3, fase: number, p: { Part } }

function Ambiente.iniciar()
	local carpeta = Instance.new("Folder")
	carpeta.Name = "Ambiente"
	carpeta.Parent = workspace
	local function pieza(tam: Vector3, c: string, neon: boolean): Part
		local p = Instance.new("Part")
		p.Size, p.Color = tam, Color3.fromHex(c)
		p.Material = if neon then Enum.Material.Neon else Enum.Material.Plastic
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.CFrame = CF(0, -4000, 0)
		p.Parent = carpeta
		return p
	end
	local mariposas: { Bicho }, luces: { Bicho } = {}, {}
	for i = 1, 7 do
		local c = COL[i % #COL + 1]
		table.insert(mariposas, { casa = V(0, -4000, 0), fase = i * 1.7, p = { pieza(V(0.7, 0.07, 0.8), c, false), pieza(V(0.7, 0.07, 0.8), c, false) } })
	end
	for i = 1, 14 do
		table.insert(luces, { casa = V(0, -4000, 0), fase = i * 2.3, p = { pieza(V(0.28, 0.28, 0.28), "e8ff7a", true) } })
	end
	local caja = pieza(V(80, 1, 80), "ffffff", false)
	caja.Transparency = 1
	local hojas = Instance.new("ParticleEmitter")
	hojas.Rate, hojas.Lifetime, hojas.Speed = 0, NumberRange.new(5, 8), NumberRange.new(4, 7)
	hojas.EmissionDirection = Enum.NormalId.Bottom
	hojas.Rotation, hojas.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-120, 120)
	hojas.Acceleration = V(1.5, 0, 0.8)
	hojas.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	hojas.Size = NumberSequence.new(0.55)
	hojas.Parent = caja

	local function acercar(l: { Bicho }, ojo: Vector3, suelo: number, r: number)
		-- cada bicho vive en un punto fijo; si te alejas, aparece otro cerca de ti
		for _, b in l do
			if (b.casa - ojo).Magnitude > r * 1.7 then
				local a = math.random() * 6.28
				local d = r * (0.35 + math.random() * 0.65)
				b.casa = V(ojo.X + math.sin(a) * d, suelo + 2.5 + math.random() * 5, ojo.Z + math.cos(a) * d)
			end
		end
	end
	local hayM, hayL = false, false
	task.spawn(function()
		while true do
			local ojo = Calidad.ojo()
			local b = HeightMap.biomaEn(ojo.Y - 8)
			local cerca = ojo.Y - World.suelo(b) < 70 -- solo a ras de suelo
			local activo = Ambiente.efectos and Calidad.nivel ~= "baja" and cerca
			hayM = activo and MARIPOSAS[b] == true and World.noche < 0.5
			hayL = activo and b <= 2 and World.noche >= 0.5
			if hayM then
				acercar(mariposas, ojo, World.suelo(b), 42)
			end
			if hayL then
				acercar(luces, ojo, World.suelo(b), 46)
			end
			local h = HOJAS[b]
			hojas.Rate = if activo and h then 9 * Calidad.v.particulas else 0
			if h then
				hojas.Color = ColorSequence.new(h[1], h[2])
			end
			caja.CFrame = CF(ojo + V(0, 22, 0))
			task.wait(0.5)
		end
	end)
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for _, b in mariposas do
			local q = t * 0.6 + b.fase
			local pos = if hayM then b.casa + V(math.sin(q) * 5, math.sin(q * 2.7) * 1.4, math.cos(q * 1.3) * 5) else V(0, -4000, 0)
			local cf = CF(pos) * A(0, q * 1.2, 0)
			local ala = math.sin(t * 20 + b.fase) * 0.95
			b.p[1].CFrame = cf * A(0, 0, ala) * CF(0.38, 0, 0)
			b.p[2].CFrame = cf * A(0, 0, -ala) * CF(-0.38, 0, 0)
		end
		for _, b in luces do
			local q = t * 0.4 + b.fase
			b.p[1].CFrame = CF(if hayL then b.casa + V(math.sin(q) * 4, math.sin(q * 1.9) * 1.6, math.cos(q * 0.8) * 4) else V(0, -4000, 0))
			b.p[1].Transparency = 0.5 - 0.5 * math.sin(t * 2.4 + b.fase * 3)
		end
	end)
end

return Ambiente
