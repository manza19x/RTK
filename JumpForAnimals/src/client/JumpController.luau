--!strict
-- Salto: calcula la fuerza para llegar justo a la altura comprada (o al bioma elegido en la torre),
-- atraviesa islas al subir, limita la caída y pone efectos.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local HeightMap = require(RS.Shared.HeightMap)
local Economy = require(RS.Shared.Economy)
local Calidad = require(script.Parent.Calidad)
local Sonidos = require(script.Parent.Sonidos)
local jugador = Players.LocalPlayer
local Jump = {}

Jump.destino = 0 -- 0 = lo más alto posible; 1..8 = parar en ese bioma
Jump.ajustes = { efectos = true, camara = true }
Jump.altura = 0 -- altura del marcador, para la interfaz
Jump.alRecord = function(_altura: number) end
Jump.corto = false -- salto corto a petición, para explorar
Jump.enCorto = false -- true si la placa que pisas obliga a saltar corto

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

-- Postura en el aire: brazos y piernas abiertos en caída libre, cuerpo estirado al subir.
-- Se suma a la animación normal girando las articulaciones; vale para R15 y R6.
local JUNTAS: { [string]: { number } } = { -- { caída en Z, caída en X, subida en X }
	RightShoulder = { 1.5, 0.3, 2.9 }, LeftShoulder = { -1.5, 0.3, 2.9 }, RightHip = { 0.45, -0.35, -0.15 }, LeftHip = { -0.45, -0.35, -0.15 },
	["Right Shoulder"] = { 0.3, 0, 0 }, ["Left Shoulder"] = { -0.3, 0, 0 },
}
local juntas: { [Model]: { { j: any, d: { number } } } } = {}
function Jump.postura(vy: number): (number, number)
	return math.clamp((-vy - 45) / 90, 0, 1), math.clamp((vy - 90) / 200, 0, 1)
end
local function posar(c: Model, vy: number, t: number)
	local cae, sube = Jump.postura(vy)
	if cae == 0 and sube == 0 then
		return
	end
	local l = juntas[c]
	if not l then
		l = {}
		for _, d in c:GetDescendants() do
			if JUNTAS[d.Name] and (d:IsA("Motor6D") or d.ClassName == "AnimationConstraint") then
				table.insert(l, { j = d, d = JUNTAS[d.Name] })
			end
		end
		juntas[c] = l
		c.Destroying:Connect(function()
			juntas[c] = nil
		end)
	end
	for i, x in l do
		local temblor = math.sin(t * 17 + i * 1.9) * 0.1 * cae
		x.j.Transform = x.j.Transform:Lerp(CFrame.Angles(x.d[2] * cae + x.d[3] * sube, 0, x.d[1] * cae + temblor), math.max(cae, sube) * 0.85)
	end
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

-- Colores de la estela elegida por un jugador. La clásica usa el brillo del bioma.
function Jump.colores(j: Player, y: number, t: number): (Color3, Color3)
	local x = Economy.Cosmetico.estela[(j:GetAttribute("estela") or "clasica") :: string]
	if not x or x.bioma then
		return Config.Biomas[HeightMap.biomaEn(y)].brillo, Color3.new(1, 1, 1)
	elseif x.arcoiris then
		return Color3.fromHSV(t * 0.5 % 1, 0.75, 1), Color3.fromHSV((t * 0.5 + 0.35) % 1, 0.75, 1)
	end
	return x.c1, x.c2
end

-- Efecto de aterrizaje. f = fuerza de la caída, de 0 a 1.
local TROZO: { [string]: { any } } = { -- ancho, alto, cuánto sube, giro
	flores = { 1.3, 0.35, 7, 3 }, trueno = { 0.5, 9, 0, 0 }, corazones = { 1.1, 1.1, 10, 0.8 }, cristales = { 0.9, 4.5, 3, 0.5 }, gigante = { 2.2, 1.8, 8, 4 },
}
function Jump.aterrizar(pos: Vector3, id: string, f: number)
	if not Jump.ajustes.efectos then
		return
	end
	local x = Economy.Cosmetico.aterrizaje[id] or Economy.Cosmetico.aterrizaje.onda
	onda(pos, x.color, 6 + f * 12)
	if id == "gigante" then
		task.delay(0.12, onda, pos, Color3.new(1, 1, 1), 12 + f * 18)
	end
	local d = TROZO[id]
	if not d then
		return
	end
	local n = math.ceil((8 + f * 8) * Calidad.v.particulas)
	for i = 1, n do
		local a = i / n * math.pi * 2 + i % 2 * 0.3
		local p = Instance.new("Part")
		p.Size = Vector3.new(d[1], d[2], d[1])
		p.Color = x.color:Lerp(Color3.new(1, 1, 1), (i % 3) * 0.25)
		p.Material = if id == "gigante" or id == "flores" then Enum.Material.Plastic else Enum.Material.Neon
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.CFrame = CFrame.new(pos + Vector3.new(math.sin(a) * 2, d[2] / 2, math.cos(a) * 2)) * CFrame.Angles(0, a, 0)
		p.Parent = workspace
		local r = 5 + f * 9
		TweenService:Create(p, TweenInfo.new(0.55 + f * 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = CFrame.new(pos + Vector3.new(math.sin(a) * r, d[2] / 2 + d[3] * f * (0.6 + i % 3 * 0.3), math.cos(a) * r)) * CFrame.Angles(d[4], a, d[4]),
			Transparency = 1,
		}):Play()
		Debris:AddItem(p, 1)
	end
end

-- Líneas de velocidad: barras finas alrededor de la cámara que pasan en sentido contrario al salto.
local lineas: { Part } = {}
local function velocidad(v: number, t: number)
	local n = if Jump.ajustes.efectos and math.abs(v) > 150 then math.floor(18 * Calidad.v.particulas) else 0
	if n == 0 and #lineas == 0 then
		return
	end
	while #lineas < n do
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material = Enum.Material.Neon
		p.Color = Color3.new(1, 1, 1)
		p.Parent = workspace
		table.insert(lineas, p)
	end
	local ojo = workspace.CurrentCamera.CFrame.Position
	local fuerza = math.clamp((math.abs(v) - 150) / 500, 0, 1)
	for i, p in lineas do
		if i > n then
			p.Transparency = 1
		else
			local a, r = i * 2.4, 13 + i % 4 * 4
			local k = (i * 0.37 - t * 2.6 * math.sign(v)) % 1 - 0.5
			p.Size = Vector3.new(0.1, 5 + fuerza * 14, 0.1)
			p.Transparency = 0.8 - fuerza * 0.3 + math.abs(k) * 0.4
			p.CFrame = CFrame.new(ojo + Vector3.new(math.sin(a) * r, k * 70, math.cos(a) * r))
		end
	end
end

-- Capa de nubes bajo cada bioma: se ve al acercarte y se rompe al atravesarla.
local capa: { m: Model, y: number, t: number? }? = nil
local function nubes(raiz: BasePart, vy: number, t: number)
	local cp = capa
	if cp and cp.t then
		if t - cp.t > 0.9 then
			cp.m:Destroy()
			capa = nil
		end
		return
	end
	if not Jump.ajustes.efectos or Calidad.nivel == "baja" then
		return
	end
	local y = raiz.Position.Y
	if cp then
		if y > cp.y - 2 then -- la atraviesa: los trozos salen despedidos
			cp.t = t
			Sonidos.tocar("salto", 1.7)
			for i, p in cp.m:GetChildren() do
				local a = i / 9 * math.pi * 2
				TweenService:Create(p, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CFrame.new(raiz.Position + Vector3.new(math.sin(a) * 34, 6 + i % 3 * 6, math.cos(a) * 34)), Transparency = 1 }):Play()
			end
		elseif vy < 10 then
			cp.m:Destroy()
			capa = nil
		else -- la capa acompaña tus movimientos laterales para que siempre la cruces
			cp.m:PivotTo(CFrame.new(raiz.Position.X, cp.y, raiz.Position.Z))
		end
		return
	end
	if vy < 130 then
		return
	end
	for b = 2, 8 do
		local alto = Config.Biomas[b].y - Config.Biomas[b].radio * 0.95
		if alto > y + 15 and alto < y + 110 then
			local m = Instance.new("Model")
			for i = 1, 9 do
				local a = i / 9 * math.pi * 2
				local p = Instance.new("Part")
				p.Size = Vector3.new(13 + i % 3 * 3, 5 + i % 2 * 2, 13)
				p.Color = Config.Biomas[b].cielo:Lerp(Color3.new(1, 1, 1), 0.75)
				p.Material = Enum.Material.Plastic
				p.Transparency = 0.35
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
				p.CFrame = CFrame.new(raiz.Position.X + math.sin(a) * 9, alto, raiz.Position.Z + math.cos(a) * 9) * CFrame.Angles(0, i, 0)
				p.Parent = m
			end
			m.Parent = workspace
			capa = { m = m, y = alto, t = nil }
			return
		end
	end
end

-- ¿Hay una diana justo donde vas a caer?
function Jump.enDiana(pos: Vector3): boolean
	for _, d in CollectionService:GetTagged("Diana") do
		local q = pos - d.Position
		if math.abs(q.Y) < 3 and Vector3.new(q.X, 0, q.Z).Magnitude < Config.Exploracion.perfectoRadio then
			return true
		end
	end
	return false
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

	local caida, sacudida, mirada = 0, 0, 0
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
				Jump.aterrizar(raiz.Position - Vector3.new(0, PIES - 0.3, 0), (jugador:GetAttribute("aterrizaje") or "onda") :: string, f)
				if Jump.ajustes.efectos then
					polvo:Emit(math.floor(15 + f * 45))
				end
			end
			caida = 0
		end
	end)

	local corto = false
	local paso, dibujo
	paso = RunService.Stepped:Connect(function()
		local vel = raiz.AssemblyLinearVelocity
		local enSuelo = hum.FloorMaterial ~= Enum.Material.Air
		if enSuelo then
			local techo = jugador:GetAttribute("Techo")
			local g = workspace:Raycast(raiz.Position, Vector3.new(0, -5, 0), rayo)
			Jump.enCorto = g ~= nil and g.Instance:GetAttribute("Corto") == true
			corto = Jump.corto or Jump.enCorto
			hum.JumpPower = if corto then math.sqrt(2 * workspace.Gravity * Config.Salto.corto) else Jump.fuerza(raiz.Position.Y - PIES, if type(techo) == "number" then techo else 30, Jump.destino, workspace.Gravity)
		end
		hum.WalkSpeed = if enSuelo or corto then 28 else 52 -- más control en el aire para apuntar a las islas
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
		local c1, c2 = Jump.colores(jugador, y, os.clock())
		estela.Color = ColorSequence.new(c1, c2)
		estela.Enabled = Jump.ajustes.efectos and v > 90
		estela2.Color = ColorSequence.new(c2, c1)
		velocidad(raiz.AssemblyLinearVelocity.Y, os.clock())
		estela2.Enabled = Jump.ajustes.efectos and v > 260
		cam.FieldOfView += ((if Jump.ajustes.camara then 70 + math.min(30, v / 24) else 70) - cam.FieldOfView) * math.min(1, dt * 4)
		sacudida = math.max(0, sacudida - dt * 2.6)
		local t = os.clock()
		-- la cámara se adelanta: mira hacia arriba al subir y hacia abajo al caer
		local vy = raiz.AssemblyLinearVelocity.Y
		mirada += ((if Jump.ajustes.camara then math.clamp(vy / 70, -3.2, 4.5) else 0) - mirada) * math.min(1, dt * 3)
		hum.CameraOffset = Vector3.new(0, mirada, 0) + (if Jump.ajustes.camara and sacudida > 0 then Vector3.new(math.sin(t * 61), math.sin(t * 73), 0) * sacudida * 0.6 else Vector3.zero)
		nubes(raiz, vy, t)
		local g = if hum.FloorMaterial == Enum.Material.Air then workspace:Raycast(raiz.Position, Vector3.new(0, -700, 0), rayo) else nil
		if g and g.Distance > 14 then
			marca.CFrame = CFrame.new(g.Position + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.pi / 2)
			-- se cierra al acercarte al suelo y se pone dorada si vas a hacer un aterrizaje perfecto
			local diana = Jump.enDiana(g.Position)
			local k = math.clamp(g.Distance / 160, 0, 1)
			local r = 6 + k * 8 + (if diana then math.sin(t * 14) * 0.8 else 0)
			marca.Size = Vector3.new(0.3, r, r)
			marca.Color = if diana then Color3.fromHex("ffd23f") else brillo
			marca.Transparency = if diana then 0.15 else 0.4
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
	RunService.Stepped:Connect(function()
		local t = os.clock()
		for _, j in Players:GetPlayers() do
			local r = j.Character and j.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if r and j.Character then
				posar(j.Character, r.AssemblyLinearVelocity.Y, t)
			end
		end
	end)
	jugador.CharacterAdded:Connect(preparar)
	if jugador.Character then
		preparar(jugador.Character)
	end
end

return Jump
