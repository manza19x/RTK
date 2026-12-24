--!strict
-- Mueve lo que está vivo en el mapa (aspas, planetas, lava, cristales) solo si está cerca. También meteoros del Volcán.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Decor = { efectos = true }
local Calidad = require(script.Parent.Calidad)

type Cosa = { m: Model, tipo: string, base: CFrame, centro: CFrame, eje: Vector3, vel: number, amp: number, fase: number, giro: number, deriva: number, partes: { BasePart }, colores: { Color3 }, alto: number, ancho: number, espuma: { BasePart } }
local cosas: { [Instance]: Cosa } = {}
local cerca: { Cosa } = {}

local function sumar(m: Instance, tipo: string)
	if cosas[m] or not m:IsA("Model") or not m:IsDescendantOf(workspace) then
		return
	end
	local partes, colores = {}, {}
	if tipo == "Lava" or tipo == "Agua" then
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				table.insert(partes, p)
				table.insert(colores, p.Color)
			end
		end
	end
	local base = m:GetPivot()
	cosas[m] = {
		m = m, tipo = tipo, base = base, centro = (m:GetAttribute("Centro") or base) :: CFrame, eje = (m:GetAttribute("Eje") or Vector3.yAxis) :: Vector3,
		vel = (m:GetAttribute("Vel") or 1) :: number, amp = (m:GetAttribute("Amp") or 0) :: number, fase = (m:GetAttribute("Fase") or 0) :: number,
		giro = (m:GetAttribute("Giro") or 0) :: number, deriva = (m:GetAttribute("Deriva") or 0) :: number, partes = partes, colores = colores,
		alto = (m:GetAttribute("Alto") or 0) :: number, ancho = (m:GetAttribute("Ancho") or 0) :: number, espuma = {},
	}
end

local function mover(c: Cosa, t: number)
	if c.tipo == "Gira" then
		c.m:PivotTo(c.centro * CFrame.fromAxisAngle(c.eje, t * c.vel) * c.centro:ToObjectSpace(c.base))
	elseif c.tipo == "Flota" then
		-- las nubes dan la vuelta a la torre muy despacio
		c.m:PivotTo(CFrame.Angles(0, if c.deriva ~= 0 then workspace:GetServerTimeNow() * c.deriva % (math.pi * 2) else 0, 0) * c.base * CFrame.Angles(0, t * c.giro, 0) + Vector3.new(0, math.sin(t * c.vel + c.fase) * c.amp, 0))
	elseif c.tipo == "Viento" then
		-- la copa se mece desde donde nace del tronco
		local a, b = math.sin(t * 1.3 + c.fase) * 0.035, math.cos(t * 1.05 + c.fase * 1.7) * 0.03
		c.m:PivotTo(c.centro * CFrame.Angles(a, 0, b) * c.centro:ToObjectSpace(c.base))
	elseif c.tipo == "Agua" then
		for i, p in c.partes do
			p.Transparency = 0.24 + math.sin(t * 3 + i + c.fase) * 0.06
		end
		-- franjas de espuma que caen en bucle
		if #c.espuma == 0 then
			for _ = 1, 7 do
				local p = Instance.new("Part")
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
				p.Material = Enum.Material.Plastic
				p.Color = Color3.new(1, 1, 1)
				p.Transparency = 0.25
				p.Parent = c.m
				table.insert(c.espuma, p)
			end
		end
		for i, p in c.espuma do
			local k = (t * 0.55 + i / 7) % 1
			local w = c.ancho * (0.14 + (i % 3) * 0.06)
			p.Size = Vector3.new(w, c.alto * (0.08 + k * 0.1), 0.4)
			p.CFrame = c.centro * CFrame.new(((i * 0.37) % 1 - 0.5) * (c.ancho - w), c.alto * (1 - k * k * 0.95), 0)
		end
	else -- lava: una ola de brillo que recorre las piezas
		for i, p in c.partes do
			local k = 0.5 + 0.5 * math.sin(t * 2.2 - i * 0.55 + c.fase)
			p.Color = c.colores[i]:Lerp(Color3.fromRGB(255, 214, 90), k * 0.55)
		end
	end
end

local function meteoro(ojo: Vector3)
	local V = Config.Biomas[6]
	local a, r = math.random() * 6.28, 90 + math.random() * 130
	local fin = Vector3.new(math.sin(a) * r, V.y - 60, math.cos(a) * r)
	local ini = fin + Vector3.new(120, 260, 60)
	if (ini - ojo).Magnitude > 600 then
		return
	end
	local p = Instance.new("Part")
	p.Size = Vector3.new(5, 5, 5)
	p.Material = Enum.Material.Neon
	p.Color = Color3.fromHex("ff7a14")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.CFrame = CFrame.new(ini) * CFrame.Angles(1, 2, 0)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(0, 2.4, 0), Vector3.new(0, -2.4, 0)
	a0.Parent, a1.Parent = p, p
	local e = Instance.new("Trail")
	e.Attachment0, e.Attachment1 = a0, a1
	e.Color = ColorSequence.new(Color3.fromHex("ffc22e"), Color3.fromHex("ff3d14"))
	e.Transparency = NumberSequence.new(0.1, 1)
	e.Lifetime, e.LightEmission = 0.8, 1
	e.Parent = p
	p.Parent = workspace
	TweenService:Create(p, TweenInfo.new(2.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(fin) * CFrame.Angles(4, 7, 3) }):Play()
	Debris:AddItem(p, 3.4)
end

function Decor.iniciar()
	task.spawn(function()
		while true do
			for _, tipo in { "Gira", "Flota", "Lava", "Agua", "Viento" } do
				for _, m in CollectionService:GetTagged(tipo) do
					sumar(m, tipo)
				end
			end
			local ojo = Calidad.ojo()
			local nueva = {}
			for m, c in cosas do
				if not m:IsDescendantOf(workspace) then
					cosas[m] = nil -- se descargó o se borró: fuera de la lista
				elseif (c.base.Position - ojo).Magnitude < (if c.tipo == "Viento" then Calidad.v.decor * 0.45 else Calidad.v.decor) then
					table.insert(nueva, c)
				end
			end
			cerca = nueva
			if Decor.efectos and math.abs(ojo.Y - Config.Biomas[6].y - 60) < 170 and math.random() < 0.6 then
				meteoro(ojo)
			end
			task.wait(1)
		end
	end)
	local n = 0
	RunService.RenderStepped:Connect(function()
		n += 1
		local t = os.clock()
		for i, c in cerca do
			if (n + i) % (if c.tipo == "Lava" then 6 elseif c.tipo == "Viento" then 3 else 2) == 0 and c.m.Parent then
				mover(c, t)
			end
		end
	end)
end

return Decor
