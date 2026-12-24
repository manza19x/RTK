--!strict
-- Dibuja lo que el servidor marca en el mapa: anillos, coleccionables, dianas, caminos secretos y plataformas móviles.
-- Solo existe lo que está cerca. Los premios los decide el servidor.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Calidad = require(script.Parent.Calidad)
local C = require(script.Parent.Componentes)
local Exploracion = { efectos = true, tesoros = {} :: { [string]: boolean } }
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi = math.sin, math.cos, math.pi

type Cosa = { p: BasePart, pos: Vector3, m: Model, partes: { BasePart }, tipo: string, id: any }
local cosas: { [BasePart]: Cosa } = {}
local cruzados: { [number]: number } = {}
local moviles: { [BasePart]: CFrame } = {}
local carpeta: Folder

local function pieza(m: Instance, tam: Vector3, cf: CFrame, color: Color3, neon: boolean, transp: number?, cil: boolean?): Part
	local p = Instance.new("Part")
	p.Size, p.CFrame, p.Color = tam, cf, color
	p.Material = if neon then Enum.Material.Neon else Enum.Material.Plastic
	p.Transparency = transp or 0
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	if cil then
		p.Shape = Enum.PartType.Cylinder
	end
	p.Parent = m
	return p
end

local VER = { AnilloSalto = 420, Tesoro = 170, Diana = 260, Senal = 160 }
local crear: { [string]: (BasePart, Model) -> () } = {}
function crear.AnilloSalto(p, m)
	local B = Config.Biomas[p:GetAttribute("Bioma") :: number]
	local r = p:GetAttribute("Radio") :: number
	for i = 0, 13 do
		local a = i / 14 * pi * 2
		pieza(m, V(r * 0.46, 0.9, 1.1), CF(p.Position) * A(0, a, 0) * CF(0, 0, r), if i % 2 == 0 then B.brillo else Color3.new(1, 1, 1), true, 0.1)
	end
end
function crear.Tesoro(p, m)
	local T = Config.Tesoros[p:GetAttribute("Bioma")]
	local o = CF(p.Position)
	if T.forma == "cruz" then
		for i = 0, 3 do
			pieza(m, V(1.2, 1.2, 0.5), o * A(0, 0, i * pi / 2 + pi / 4) * CF(0, 0.85, 0), T.color, true)
		end
		pieza(m, V(0.3, 1.8, 0.3), o * CF(0, -1.4, 0), Color3.fromHex("3f9a3a"), false)
	elseif T.forma == "pluma" then
		pieza(m, V(1.1, 2.6, 0.3), o * A(0, 0, 0.4), T.color, true)
		pieza(m, V(0.7, 1.2, 0.32), o * A(0, 0, 0.4) * CF(0, 1.7, 0), Color3.new(1, 1, 1), false)
		pieza(m, V(0.2, 3.8, 0.34), o * A(0, 0, 0.4) * CF(0, -0.4, 0), Color3.fromHex("fff3dc"), false)
	elseif T.forma == "estrella" then
		for i = 0, 2 do
			pieza(m, V(0.5, 3, 0.5), o * A(0, 0, i * pi / 3), T.color, true)
		end
		pieza(m, V(1.1, 1.1, 0.7), o * A(0, 0, pi / 4), Color3.new(1, 1, 1), true)
	else
		pieza(m, V(1.6, 1.6, 0.8), o * A(0, 0, pi / 4), T.color, true)
		pieza(m, V(0.9, 0.9, 1.1), o * A(0, 0, pi / 4), Color3.new(1, 1, 1), true)
		pieza(m, V(2.4, 0.4, 0.5), o * CF(0, 1.5, 0), Color3.fromHex("ffcf2e"), false)
	end
end
function crear.Diana(p, m)
	local col = Config.Biomas[p:GetAttribute("Bioma") :: number].brillo
	local tumbado = A(0, 0, pi / 2)
	local r = Config.Exploracion.perfectoRadio
	for i, d in { { r * 2, col }, { r * 1.4, Color3.new(1, 1, 1) }, { r * 0.7, Color3.fromHex("ff4f7d") } } do
		pieza(m, V(0.12 + i * 0.05, d[1], d[1]), CF(p.Position + V(0, 0.12, 0)) * tumbado, d[2], false, 0.25, true)
	end
end
function crear.Senal(p, m)
	local g = C.crear("BillboardGui", { Size = UDim2.fromOffset(150, 34), MaxDistance = 150, LightInfluence = 0, Adornee = p }, m)
	C.texto(g, { Size = UDim2.fromScale(1, 1), Text = p:GetAttribute("Texto"), TextSize = 24, TextColor3 = C.Amarillo })
end

function Exploracion.cruzar(id: number)
	cruzados[id] = os.clock()
end

-- Posición de una plataforma en un momento. Todos los jugadores calculan la misma.
function Exploracion.enMovil(p: BasePart, t: number): Vector3
	local a, b, T = p:GetAttribute("De") :: Vector3, p:GetAttribute("A") :: Vector3, p:GetAttribute("Periodo") :: number
	return a:Lerp(b, 0.5 - 0.5 * cos(t / T * pi * 2))
end

function Exploracion.repasar(ojo: Vector3)
	for tipo, lejos in VER do
		local ver = lejos * (if Calidad.nivel == "baja" then 0.6 else 1)
		for _, p in CollectionService:GetTagged(tipo) do
			local d = (p.Position - ojo).Magnitude
			local id = p:GetAttribute("Id")
			local oculto = (tipo == "Tesoro" and Exploracion.tesoros[id :: string]) or (tipo == "AnilloSalto" and os.clock() - (cruzados[id :: number] or -1e9) < Config.Exploracion.anilloPausa)
			local c = cosas[p]
			if d < ver and not oculto and not c then
				local m = Instance.new("Model")
				m.Name = tipo
				crear[tipo](p, m)
				local partes = {}
				for _, x in m:GetChildren() do
					if x:IsA("BasePart") then
						table.insert(partes, x)
					end
				end
				m.Parent = carpeta
				cosas[p] = { p = p, pos = p.Position, m = m, partes = partes, tipo = tipo, id = id }
			elseif c and (oculto or d > ver + 20) then
				cosas[p] = nil
				c.m:Destroy()
			end
		end
	end
	for p, c in cosas do -- lo que dejó de estar en el mapa
		if not p.Parent then
			cosas[p] = nil
			c.m:Destroy()
		end
	end
	for _, p in CollectionService:GetTagged("Secreto") do
		-- el camino secreto aparece al acercarse
		p.Transparency = math.clamp(((p.Position - ojo).Magnitude - 26) / 26, 0.05, 0.94)
	end
	local vistos = {}
	for _, p in CollectionService:GetTagged("Movil") do
		vistos[p] = true
		moviles[p] = moviles[p] or p.CFrame
	end
	for p in moviles do
		if not vistos[p] then
			moviles[p] = nil
		end
	end
end

function Exploracion.iniciar()
	carpeta = Instance.new("Folder")
	carpeta.Name = "ExploracionLocal"
	carpeta.Parent = workspace
	task.spawn(function()
		while true do
			Exploracion.repasar(Calidad.ojo())
			task.wait(0.4)
		end
	end)
	local ray = RaycastParams.new()
	RunService.Stepped:Connect(function()
		-- las plataformas llevan consigo a quien está encima
		local c = Players.LocalPlayer.Character
		local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		local bajo: Instance? = nil
		if r and c and next(moviles) then
			ray.FilterDescendantsInstances = { c }
			local g = workspace:Raycast(r.Position, V(0, -4.4, 0), ray)
			bajo = g and g.Instance
		end
		local t = workspace:GetServerTimeNow()
		for p in moviles do
			local antes = p.CFrame
			local pos = Exploracion.enMovil(p, t)
			p.CFrame = CF(pos)
			if p == bajo and r then
				local d = pos - antes.Position
				if d.Magnitude < 4 then
					r.CFrame += d
				end
			end
		end
	end)
	RunService.RenderStepped:Connect(function(dt)
		local t = os.clock()
		for _, c in cosas do
			if c.tipo == "Tesoro" then
				c.m:PivotTo(CF(c.pos + V(0, sin(t * 2.2) * 0.4, 0)) * A(0, t * 1.6, 0))
			elseif c.tipo == "AnilloSalto" then
				c.m:PivotTo(CF(c.pos) * A(0, t * 0.7, 0))
			end
		end
		local _ = dt
	end)
end

return Exploracion
