--!strict
-- Parte visual de los eventos especiales: meteoritos que caen, cristales, anillos, gigante, eclipse y aurora.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local RS = game:GetService("ReplicatedStorage")
local Builder = require(RS.Shared.AnimalBuilder)
local Calidad = require(script.Parent.Calidad)
local Sonidos = require(script.Parent.Sonidos)
local Eventos = { efectos = true }

type Objeto = { nombre: string, pos: Vector3, m: Model, t: number, vivo: Builder.Vivo? }
local objetos: { [BasePart]: Objeto } = {}
local carpeta: Folder
local cielo: Model? = nil
local hex = Color3.fromHex

local function pieza(m: Instance, tam: Vector3, cf: CFrame, c: string, neon: boolean?, transp: number?): Part
	local p = Instance.new("Part")
	p.Size, p.CFrame, p.Color = tam, cf, hex(c)
	p.Material = if neon then Enum.Material.Neon else Enum.Material.Plastic
	p.Transparency = transp or 0
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = m
	return p
end

local A, CF, V = CFrame.Angles, CFrame.new, Vector3.new
local function modelo(nombre: string): Model
	local m = Instance.new("Model")
	m.Name = nombre
	if nombre == "Meteorito" then
		pieza(m, V(6, 5.4, 6), CF(), "4a3a44")
		pieza(m, V(4.6, 6.6, 4.8), A(0.3, 0.7, 0.2), "3a2c36")
		for i = 0, 4 do
			pieza(m, V(1.2, 3, 1), A(0, i * 1.26, 0) * CF(0, (i % 2) * 1.4 - 0.6, 3) * A(0, 0, 0.5), "ff7a14", true)
		end
	elseif nombre == "Cristal" then
		pieza(m, V(2.6, 6, 2.6), A(0, 0.8, 0), "6fefff", true)
		pieza(m, V(1.6, 8.4, 1.6), A(0, 0.2, 0), "ffffff", true, 0.35)
		pieza(m, V(1.4, 3.4, 1.4), CF(1.8, -1.6, 0.6) * A(0.3, 0.6, -0.5), "a9d8ff", true)
	elseif nombre == "Anillo" then
		for i = 0, 15 do
			local a = i / 16 * math.pi * 2
			pieza(m, V(3.8, 1, 1.4), CF(math.sin(a) * 8.6, 0, math.cos(a) * 8.6) * A(0, a, 0), ({ "4dffc3", "5ab8ff", "b66bff" })[i % 3 + 1], true, 0.1)
		end
	end
	if nombre == "Reliquia" then
		pieza(m, V(3, 1, 3), CF(0, -1.4, 0), "8f5f30")
		pieza(m, V(1.8, 1.8, 1.8), A(0.6, 0.6, 0), "ffe066", true)
		pieza(m, V(2.4, 0.5, 2.4), CF(0, -0.6, 0), "ffcf2e")
	elseif nombre == "Faro" then
		pieza(m, V(3, 1, 3), CF(0, -1.5, 0), "8fa0c4")
		pieza(m, V(1.8, 5, 1.8), CF(0, 1.4, 0), "ffffff")
		pieza(m, V(2, 1, 2), CF(0, 2, 0), "ff4f7d")
		pieza(m, V(1.6, 1.6, 1.6), CF(0, 4.8, 0), "5d6a86")
	elseif nombre == "Provision" then
		pieza(m, V(3, 2.4, 2.6), CF(0, -0.8, 0), "c98f52")
		pieza(m, V(3.2, 0.5, 2.8), CF(0, 0.6, 0), "ff6a3d")
		pieza(m, V(1, 1, 1), CF(0.4, 1.3, 0), "ff4d5e")
	end
	if nombre == "Reliquia" or nombre == "Faro" or nombre == "Provision" then
		-- columna de luz para encontrarlo desde lejos
		local c = pieza(m, V(90, 1.4, 1.4), CF(0, 46, 0) * A(0, 0, math.pi / 2), "ffe9a8", true, 0.6)
		c.Shape = Enum.PartType.Cylinder
		m.WorldPivot = CF()
	end
	m.Parent = carpeta
	return m
end

local function estallido(pos: Vector3, c: string)
	Sonidos.tocar("captura", 0.7)
	if not Eventos.efectos then
		return
	end
	for i = 1, math.ceil(10 * Calidad.v.particulas) do
		local p = pieza(carpeta, V(1.2, 1.2, 1.2), CF(pos), c, true)
		local a = i * 2.4
		TweenService:Create(p, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CF(pos + V(math.sin(a) * 11, 3 + (i % 4) * 2.4, math.cos(a) * 11)) * A(i, i, 0), Size = V(0.1, 0.1, 0.1), Transparency = 1 }):Play()
		Debris:AddItem(p, 0.7)
	end
end

local COLUMNA = { Reliquia = true, Faro = true, Provision = true }
local COLOR = { Meteorito = "ff7a14", Cristal = "6fefff", Anillo = "4dffc3", Gigante = "ffd23f", Reliquia = "ffe066", Faro = "ffcf2e", Provision = "ff6a3d" }

local function repasar()
	local vistos = {}
	for _, p in CollectionService:GetTagged("ObjetoEvento") do
		if p:IsA("BasePart") and p:IsDescendantOf(workspace) then
			vistos[p] = true
			if not objetos[p] then
				local o: Objeto = { nombre = p.Name, pos = p.Position, m = nil :: any, t = os.clock(), vivo = nil }
				if p.Name == "Gigante" then
					local clave = tostring(p:GetAttribute("Animal"))
					local v = Builder.crear(clave .. "#Golden", 3.6)
					v.modelo.Parent = carpeta
					o.vivo, o.m = v, v.modelo
				else
					o.m = modelo(p.Name)
				end
				objetos[p] = o
			end
		end
	end
	for p, o in objetos do
		if not vistos[p] then
			objetos[p] = nil
			local pos = if o.vivo then o.vivo.origen.Position + V(0, 8, 0) else o.m:GetPivot().Position
			estallido(pos, COLOR[o.nombre] or "ffffff")
			o.m:Destroy()
		end
	end
end

-- Decorado del cielo: disco negro con corona en el eclipse, cintas de luz en la aurora.
local function ponerCielo(id: string?)
	if cielo then
		cielo:Destroy()
		cielo = nil
	end
	if id ~= "eclipse" and id ~= "aurora" then
		return
	end
	local m = Instance.new("Model")
	if id == "eclipse" then
		for i = 0, 15 do
			pieza(m, V(26, 60 + (i % 2) * 40, 2), A(0, 0, i * math.pi / 8) * CF(0, 92, 2), if i % 2 == 0 then "ffcf2e" else "ff8c2e", true, 0.35)
		end
		local d = pieza(m, V(4, 190, 190), A(0, math.pi / 2, 0), "ffe9a8", true)
		d.Shape = Enum.PartType.Cylinder
		local n = pieza(m, V(8, 172, 172), CF(0, 0, -4) * A(0, math.pi / 2, 0), "0a0612")
		n.Shape = Enum.PartType.Cylinder
	else
		for f = 0, 3 do
			for i = -7, 7 do
				pieza(m, V(34, 74 - math.abs(i) * 4, 1), CF(i * 32, math.sin(i * 0.8 + f) * 18 + f * 22, math.cos(i * 0.6 + f) * 30 + f * 40), ({ "4dffc3", "5ab8ff", "b66bff", "7dffd8" })[f + 1], true, 0.7)
			end
		end
	end
	m.Parent = carpeta
	cielo = m
end

function Eventos.iniciar()
	carpeta = Instance.new("Folder")
	carpeta.Name = "EventoLocal"
	carpeta.Parent = workspace
	workspace:GetAttributeChangedSignal("Evento"):Connect(function()
		ponerCielo(workspace:GetAttribute("Evento") :: string?)
	end)
	ponerCielo(workspace:GetAttribute("Evento") :: string?)
	task.spawn(function()
		while true do
			repasar()
			task.wait(0.25)
		end
	end)
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		local partes, cfs = {}, {}
		for _, o in objetos do
			local e = t - o.t
			if o.vivo then
				local v = o.vivo
				-- entra de un salto y se calma según avanza el equipo
				local cae = math.max(0, 1 - e / 0.9)
				local ojo = workspace.CurrentCamera.CFrame.Position
				local n, meta = workspace:GetAttribute("EventoN") or 0, workspace:GetAttribute("EventoMeta") or 1
				local furia = 1 - (n :: number) / (meta :: number)
				v.origen = CF(o.pos - V(0, 3, 0) + V(math.sin(t * 40) * 0.25 * furia, cae * cae * 130, 0)) * A(0, math.atan2(o.pos.X - ojo.X, o.pos.Z - ojo.Z), 0)
				v.atento = furia
				Builder.animar(v, t, partes, cfs)
				Builder.parpadear(v, t)
			elseif o.nombre == "Meteorito" then
				local k = math.max(0, 1 - e / 1.2)
				o.m:PivotTo(CF(o.pos + V(70, 150, 30) * k) * A(k * 9, k * 6, 0))
			elseif COLUMNA[o.nombre] then
				if e < 0.3 then
					o.m:PivotTo(CF(o.pos))
				end
			else
				o.m:PivotTo(CF(o.pos + V(0, math.sin(t * 2 + o.pos.X) * 1.2, 0)) * A(if o.nombre == "Anillo" then math.sin(t + o.pos.Z) * 0.25 else 0, t * 1.2, 0))
			end
		end
		if #partes > 0 then
			workspace:BulkMoveTo(partes, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
		if cielo then
			local cam = workspace.CurrentCamera.CFrame.Position
			if workspace:GetAttribute("Evento") == "eclipse" then
				local pos = cam + V(-420, 620, -900)
				cielo:PivotTo(CFrame.lookAt(pos, cam) * A(0, 0, t * 0.05))
			else
				cielo:PivotTo(CF(cam.X, cam.Y + 210 + math.sin(t * 0.4) * 10, cam.Z - 260) * A(0, math.sin(t * 0.15) * 0.3, 0))
			end
		end
	end)
end

return Eventos
