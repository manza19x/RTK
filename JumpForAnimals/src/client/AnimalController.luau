--!strict
-- Dibuja y anima en este cliente solo los animales cercanos. El servidor no gasta nada en ellos.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Economy = require(RS.Shared.Economy)
local Builder = require(RS.Shared.AnimalBuilder)
local Format = require(RS.Shared.Format)
local C = require(script.Parent.Componentes)
local AnimalController = {}

local MAX, LEJOS, CERCA = 42, 430, 170
type Dibujo = { vivo: Builder.Vivo, id: string, extra: { Instance }, dist: number }
local puestos: { [BasePart]: Dibujo } = {}
local carpeta: Folder

local function cartel(v: Builder.Vivo, padre: BasePart, salvaje: boolean): BillboardGui
	local a = Economy.PorId[v.id]
	local r = Config.Rarezas[a.rareza]
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromOffset(210, 74)
	g.StudsOffsetWorldSpace = Vector3.new(0, v.altura + (if salvaje then 2 else 0) + 1.5, 0)
	g.MaxDistance = if salvaje then 260 else 70
	g.LightInfluence = 0
	g.Adornee = padre
	C.texto(g, { Text = a.nombre, Size = UDim2.new(1, 0, 0, 26), TextSize = 21 })
	C.texto(g, { Text = r.nombre, Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 25), TextSize = 17, TextColor3 = r.color })
	C.texto(g, { Text = "$" .. Format.corto(Economy.ingreso(v.id)) .. "/s", Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 45), TextSize = 19, TextColor3 = C.Verde })
	g.Parent = carpeta
	return g
end

local function poner(p: BasePart, id: string, salvaje: boolean, dist: number)
	local escala = 1
	if not salvaje then
		local t = Builder.tamano(id)
		escala = math.min(7.4 / t.X, 8.5 / t.Y)
	end
	local v = Builder.crear(id, escala)
	v.origen = p.CFrame * CFrame.new(0, if salvaje then -2 else 0.3, 0)
	v.modelo.Parent = carpeta
	local extra: { Instance } = { cartel(v, p, salvaje) }
	local r = Economy.PorId[id].rareza
	if salvaje and r >= 5 then
		-- columna de luz para que los raros se vean desde lejos
		local col = Instance.new("Part")
		col.Shape = Enum.PartType.Cylinder
		col.Size = Vector3.new(90 + r * 12, 1.5 + r * 0.5, 1.5 + r * 0.5)
		col.CFrame = CFrame.new(p.Position + Vector3.new(0, col.Size.X / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		col.Material = Enum.Material.Neon
		col.Color = Config.Rarezas[r].color
		col.Transparency = 0.72
		col.Anchored, col.CanCollide, col.CanQuery, col.CanTouch, col.CastShadow = true, false, false, false, false
		col.Parent = carpeta
		local at = Instance.new("Attachment")
		at.Position = Vector3.new(0, 1, 0)
		at.Parent = p
		local e = Instance.new("ParticleEmitter")
		e.Color = ColorSequence.new(Config.Rarezas[r].color)
		e.LightEmission = 1
		e.Rate = 6 + r * 3
		e.Lifetime = NumberRange.new(1, 2)
		e.Speed = NumberRange.new(4, 9)
		e.SpreadAngle = Vector2.new(60, 60)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
		e.Parent = at
		table.insert(extra, col)
		table.insert(extra, at)
	end
	puestos[p] = { vivo = v, id = id, extra = extra, dist = dist }
end

local function quitar(p: BasePart)
	local d = puestos[p]
	if d then
		d.vivo.modelo:Destroy()
		for _, x in d.extra do
			x:Destroy()
		end
		puestos[p] = nil
	end
end

-- Decide qué animales se ven. Se repasa en bucle porque, con StreamingEnabled, las piezas entran y salen.
function AnimalController.repasar(ojo: Vector3)
	local lista = {}
	for _, etiqueta in { "AnimalSalvaje", "Hueco" } do
		for _, p in CollectionService:GetTagged(etiqueta) do
			local id = p:GetAttribute("Animal")
			if p:IsA("BasePart") and p:IsDescendantOf(workspace) and type(id) == "string" and Economy.PorId[id] then
				local d = (p.Position - ojo).Magnitude
				if d < LEJOS then
					table.insert(lista, { p = p, id = id, d = d, s = etiqueta == "AnimalSalvaje" })
				end
			end
		end
	end
	table.sort(lista, function(a, b)
		return a.d < b.d
	end)
	local vale = {}
	for i = 1, math.min(MAX, #lista) do
		vale[lista[i].p] = lista[i]
	end
	for p, d in puestos do
		if not vale[p] or vale[p].id ~= d.id then
			quitar(p)
		end
	end
	local nuevos = 0
	for _, x in lista do
		if vale[x.p] == x then
			local d = puestos[x.p]
			if d then
				d.dist = x.d
			elseif nuevos < 3 then -- pocos por repaso para no dar tirones
				nuevos += 1
				poner(x.p, x.id, x.s, x.d)
			end
		end
	end
end

function AnimalController.iniciar()
	carpeta = Instance.new("Folder")
	carpeta.Name = "AnimalesLocales"
	carpeta.Parent = workspace
	task.spawn(function()
		while true do
			AnimalController.repasar(workspace.CurrentCamera.CFrame.Position)
			task.wait(0.15)
		end
	end)
	local n = 0
	RunService.RenderStepped:Connect(function()
		n += 1
		local t = os.clock()
		local partes, cfs = {}, {}
		local i = 0
		for _, d in puestos do
			i += 1
			if d.dist < CERCA or (n + i) % 4 == 0 then
				Builder.animar(d.vivo, t, partes, cfs)
			end
		end
		if #partes > 0 then
			workspace:BulkMoveTo(partes, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

return AnimalController
