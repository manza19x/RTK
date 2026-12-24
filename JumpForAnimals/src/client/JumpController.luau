--!strict
-- Salto: calcula la fuerza para llegar justo a la altura comprada (o al bioma elegido en la torre),
-- atraviesa islas al subir, limita la caída y pone efectos.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local HeightMap = require(RS.Shared.HeightMap)
local Sonidos = require(script.Parent.Sonidos)
local jugador = Players.LocalPlayer
local Jump = {}

Jump.destino = 0 -- 0 = lo más alto posible; 1..8 = parar en ese bioma
Jump.ajustes = { efectos = true, camara = true }
Jump.altura = 0 -- altura del marcador, para la interfaz
Jump.alRecord = function(_altura: number) end

local PIES = 3
-- Fuerza de salto necesaria. Función pura: se prueba fuera de Studio.
function Jump.fuerza(pies: number, techo: number, destino: number, gravedad: number): number
	local meta = techo
	if destino > 0 then
		meta = math.min(techo, Config.Biomas[destino].y + Config.Salto.margen + 8)
	end
	local h = math.max(Config.Salto.saltoMinimo, meta - pies)
	return math.min(1000, math.sqrt(2 * gravedad * h))
end

local partesCuerpo: { BasePart } = {}
local grupo = "Default"
local function ponerGrupo(g: string)
	if g == grupo then
		return
	end
	grupo = g
	for _, p in partesCuerpo do
		p.CollisionGroup = g
	end
end

local function dentroDeIsla(raiz: BasePart): boolean
	local op = OverlapParams.new()
	op.FilterDescendantsInstances = { jugador.Character :: Instance }
	for _, p in workspace:GetPartBoundsInBox(raiz.CFrame, Vector3.new(3, 5.6, 3), op) do
		if p.CollisionGroup == "Isla" then
			return true
		end
	end
	return false
end

local function emisor(padre: Instance, color: Color3, n: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	e.Color = ColorSequence.new(color)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.6), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime = NumberRange.new(0.4, 0.8)
	e.Speed = NumberRange.new(n * 0.5, n)
	e.SpreadAngle = Vector2.new(180, 25)
	e.LightEmission = 0.4
	e.Parent = padre
	return e
end

-- Onda que se expande en el suelo al despegar y al aterrizar.
local function onda(pos: Vector3, color: Color3, radio: number)
	if not Jump.ajustes.efectos then
		return
	end
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Size = Vector3.new(0.4, 3, 3)
	p.Transparency = 0.25
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2)
	p.Parent = workspace
	TweenService:Create(p, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.1, radio * 2, radio * 2), Transparency = 1 }):Play()
	Debris:AddItem(p, 0.6)
end

local function preparar(c: Model)
	local hum = c:WaitForChild("Humanoid") :: Humanoid
	local raiz = c:WaitForChild("HumanoidRootPart") :: BasePart
	hum.UseJumpPower = true
	partesCuerpo, grupo = {}, "Default"
	local function sumar(p: Instance)
		if p:IsA("BasePart") then
			table.insert(partesCuerpo, p)
			p.CollisionGroup = grupo
		end
	end
	for _, p in c:GetDescendants() do
		sumar(p)
	end
	c.DescendantAdded:Connect(sumar)

	local a0, a1, suelo = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position, suelo.Position = Vector3.new(-1.2, 0, 0), Vector3.new(1.2, 0, 0), Vector3.new(0, -PIES, 0)
	a0.Parent, a1.Parent, suelo.Parent = raiz, raiz, raiz
	local estela = Instance.new("Trail")
	estela.Attachment0, estela.Attachment1 = a0, a1
	estela.Lifetime = 0.45
	estela.LightEmission = 0.7
	estela.Transparency = NumberSequence.new(0.25, 1)
	estela.Enabled = false
	estela.WidthScale = NumberSequence.new(1, 0.1)
	estela.Parent = raiz
	-- segunda estela, ancha y suave, para los saltos muy rápidos
	local b0, b1 = Instance.new("Attachment"), Instance.new("Attachment")
	b0.Position, b1.Position = Vector3.new(0, 1, -1.8), Vector3.new(0, 1, 1.8)
	b0.Parent, b1.Parent = raiz, raiz
	local estela2 = Instance.new("Trail")
	estela2.Attachment0, estela2.Attachment1 = b0, b1
	estela2.Lifetime = 0.9
	estela2.LightEmission = 1
	estela2.Transparency = NumberSequence.new(0.6, 1)
	estela2.WidthScale = NumberSequence.new(1, 0)
	estela2.Enabled = false
	estela2.Parent = raiz
	local polvo = emisor(suelo, Color3.new(1, 1, 1), 26)

	-- círculo que marca dónde vas a caer
	local marca = Instance.new("Part")
	marca.Shape = Enum.PartType.Cylinder
	marca.Size = Vector3.new(0.3, 7, 7)
	marca.Material = Enum.Material.Neon
	marca.Transparency = 1
	marca.Anchored, marca.CanCollide, marca.CanQuery, marca.CanTouch, marca.CastShadow = true, false, false, false, false
	marca.Parent = workspace
	local rayo = RaycastParams.new()
	rayo.FilterDescendantsInstances = { c }

	local caida, sacudida = 0, 0
	local recordAntes, subiendo = 0, false
	hum.StateChanged:Connect(function(_, nuevo)
		if nuevo == Enum.HumanoidStateType.Jumping then
			Sonidos.tocar("salto", 0.9 + math.min(0.6, hum.JumpPower / 1500))
			subiendo = true
			recordAntes = (jugador:GetAttribute("Record") or 0) :: number
			local pies = raiz.Position - Vector3.new(0, PIES - 0.3, 0)
			onda(pies, Config.Biomas[HeightMap.biomaEn(pies.Y)].brillo, 5 + hum.JumpPower / 70)
			if Jump.ajustes.efectos then
				polvo.Color = ColorSequence.new(Config.Biomas[HeightMap.biomaEn(pies.Y)].brillo, Color3.new(1, 1, 1))
				polvo:Emit(18 + math.floor(hum.JumpPower / 25))
			end
		elseif nuevo == Enum.HumanoidStateType.Landed then
			local f = math.clamp(caida / Config.Salto.caidaMax, 0, 1)
			if f > 0.25 then
				Sonidos.tocar("caer", 1.3 - f * 0.5)
				sacudida = f
				onda(raiz.Position - Vector3.new(0, PIES - 0.3, 0), Color3.new(1, 1, 1), 6 + f * 12)
				if Jump.ajustes.efectos then
					polvo:Emit(math.floor(15 + f * 45))
				end
			end
			caida = 0
		end
	end)

	local paso, dibujo
	paso = RunService.Stepped:Connect(function()
		local vel = raiz.AssemblyLinearVelocity
		local enSuelo = hum.FloorMaterial ~= Enum.Material.Air
		if enSuelo then
			local techo = jugador:GetAttribute("Techo")
			hum.JumpPower = Jump.fuerza(raiz.Position.Y - PIES, if type(techo) == "number" then techo else 30, Jump.destino, workspace.Gravity)
		end
		hum.WalkSpeed = if enSuelo then 28 else 52 -- más control en el aire para apuntar a las islas
		if vel.Y > 14 then
			ponerGrupo("Subiendo")
		elseif grupo == "Subiendo" and not dentroDeIsla(raiz) then
			ponerGrupo("Default")
		end
		if vel.Y < -Config.Salto.caidaMax then
			raiz.AssemblyLinearVelocity = Vector3.new(vel.X, -Config.Salto.caidaMax, vel.Z)
		end
		if subiendo and vel.Y <= 0 and not enSuelo then
			-- punto más alto del salto
			subiendo = false
			local alto = HeightMap.aMarcador(math.max(0, raiz.Position.Y - PIES))
			if alto > recordAntes * 1.02 and alto > 100 then
				Jump.alRecord(alto)
				if Jump.ajustes.efectos then
					polvo.Color = ColorSequence.new(Color3.fromHex("ffd23f"), Color3.new(1, 1, 1))
					polvo:Emit(70)
				end
			end
		end
		if vel.Y < -20 then
			caida = -vel.Y
		end
	end)
	dibujo = RunService.RenderStepped:Connect(function(dt)
		local cam = workspace.CurrentCamera
		local y = raiz.Position.Y - PIES
		Jump.altura = math.max(0, HeightMap.aMarcador(y))
		local v = math.abs(raiz.AssemblyLinearVelocity.Y)
		local brillo = Config.Biomas[HeightMap.biomaEn(y)].brillo
		estela.Color = ColorSequence.new(brillo)
		estela.Enabled = Jump.ajustes.efectos and v > 90
		estela2.Color = ColorSequence.new(Color3.new(1, 1, 1), brillo)
		estela2.Enabled = Jump.ajustes.efectos and v > 260
		cam.FieldOfView += ((if Jump.ajustes.camara then 70 + math.min(30, v / 24) else 70) - cam.FieldOfView) * math.min(1, dt * 4)
		sacudida = math.max(0, sacudida - dt * 2.6)
		local t = os.clock()
		hum.CameraOffset = if Jump.ajustes.camara and sacudida > 0 then Vector3.new(math.sin(t * 61), math.sin(t * 73), 0) * sacudida * 0.6 else Vector3.zero
		local g = if hum.FloorMaterial == Enum.Material.Air then workspace:Raycast(raiz.Position, Vector3.new(0, -700, 0), rayo) else nil
		if g and g.Distance > 14 then
			marca.CFrame = CFrame.new(g.Position + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.pi / 2)
			marca.Color = brillo
			marca.Transparency = 0.35
		else
			marca.Transparency = 1
		end
	end)
	c.Destroying:Connect(function()
		paso:Disconnect()
		dibujo:Disconnect()
		marca:Destroy()
	end)
end

function Jump.iniciar()
	jugador.CharacterAdded:Connect(preparar)
	if jugador.Character then
		preparar(jugador.Character)
	end
end

return Jump
