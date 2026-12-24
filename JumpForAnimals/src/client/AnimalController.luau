--!strict
-- Dibuja y anima en este cliente solo los animales cercanos, con dos niveles de detalle.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Economy = require(RS.Shared.Economy)
local Builder = require(RS.Shared.AnimalBuilder)
local Format = require(RS.Shared.Format)
local Paseo = require(RS.Shared.Paseo)
local C = require(script.Parent.Componentes)
local AnimalController = { efectos = true, indice = {} :: { [string]: boolean } } -- indice lo rellena la interfaz

-- Cuántos animales a la vez y desde qué distancia se simplifican depende de la calidad gráfica
local Calidad = require(script.Parent.Calidad)
type Dibujo = { vivo: Builder.Vivo, clave: string, extra: { Instance }, dist: number, simple: boolean, salvaje: boolean, giro: number, susto: number? }
type Salida = { vivo: Builder.Vivo, t: number, de: Vector3, quien: number, giro: number, extra: { Instance } }
local puestos: { [BasePart]: Dibujo } = {}
local saliendo: { Salida } = {}
local carpeta: Folder

local function cartel(v: Builder.Vivo, padre: BasePart, salvaje: boolean): BillboardGui
	local a, m = Economy.leer(v.id)
	assert(a, "animal desconocido")
	local r = Config.Rarezas[a.rareza]
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromOffset(230, 116)
	g.StudsOffsetWorldSpace = Vector3.new(0, v.altura + (if salvaje then 2 else 0) + 1.8, 0)
	g.MaxDistance = if salvaje then 230 else 62
	g.LightInfluence = 0
	g.Adornee = padre
	local y = 0
	if salvaje and not AnimalController.indice[a.id] then
		local n = C.marco(g, { Size = UDim2.fromOffset(92, 22), Position = UDim2.new(0.5, -46, 0, 0), BackgroundColor3 = C.Rosa }, 8, 2)
		C.texto(n, { Text = "¡NUEVO!", Size = UDim2.fromScale(1, 1), TextSize = 16 })
		y = 23
	end
	if m then
		C.texto(g, { Text = m.nombre, Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, y), TextSize = 17, TextColor3 = m.color })
		y += 19
	end
	C.texto(g, { Text = a.nombre, Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, y), TextSize = 21 })
	C.texto(g, { Text = r.nombre, Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, y + 24), TextSize = 17, TextColor3 = r.color:Lerp(C.Blanco, 0.25) })
	C.texto(g, { Text = "$" .. Format.corto(Economy.ingreso(v.id)) .. "/s", Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, y + 43), TextSize = 19, TextColor3 = C.Verde })
	g.Parent = carpeta
	return g
end

local function particulas(p: BasePart, color: Color3, ritmo: number, alto: number): Attachment
	local at = Instance.new("Attachment")
	at.Position = Vector3.new(0, alto, 0)
	at.Parent = p
	local e = Instance.new("ParticleEmitter")
	e.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	e.LightEmission = 1
	e.Rate = ritmo
	e.Lifetime = NumberRange.new(1, 2)
	e.Speed = NumberRange.new(3, 8)
	e.SpreadAngle = Vector2.new(70, 70)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 0) })
	e.Parent = at
	return at
end

local function poner(p: BasePart, clave: string, salvaje: boolean, dist: number)
	local simple = dist > Calidad.v.detalle + 15
	local escala = 1
	if not salvaje then
		local t = Builder.tamano(clave)
		escala = math.min(7.2 / t.X, 8.5 / t.Y)
	end
	local v = Builder.crear(clave, escala, false, simple)
	v.origen = p.CFrame * CFrame.new(0, if salvaje then -2 else 0.3, 0)
	v.modelo.Parent = carpeta
	local extra: { Instance } = {}
	if dist < 260 then
		table.insert(extra, cartel(v, p, salvaje))
	end
	local a, m = Economy.leer(clave)
	assert(a, "animal desconocido")
	local r = a.rareza
	if salvaje and r >= 5 then
		-- columna de luz para que los raros se vean desde lejos
		local col = Instance.new("Part")
		col.Name = "Columna"
		col.Shape = Enum.PartType.Cylinder
		col.Size = Vector3.new(90 + r * 12, 1.5 + r * 0.5, 1.5 + r * 0.5)
		col.Material = Enum.Material.Neon
		col.Color = Config.Rarezas[r].color
		col.Transparency = 0.74
		col.Anchored, col.CanCollide, col.CanQuery, col.CanTouch, col.CastShadow = true, false, false, false, false
		col.Parent = carpeta
		table.insert(extra, col)
	end
	if AnimalController.efectos and not simple then
		if m then
			table.insert(extra, particulas(p, m.color, 8 + m.orden * 4, v.altura * 0.4))
		elseif r >= 4 then
			table.insert(extra, particulas(p, Config.Rarezas[r].color, r * 1.6, 1))
		end
		if r >= 6 or (m and m.orden >= 3) then
			local luz = Instance.new("PointLight")
			luz.Color = if m then m.color else Config.Rarezas[r].color
			luz.Range, luz.Brightness = 14, 1.2
			luz.Parent = p
			table.insert(extra, luz)
		end
	end
	local antes = puestos[p]
	puestos[p] = { vivo = v, clave = clave, extra = extra, dist = dist, simple = simple, salvaje = salvaje, giro = antes and antes.giro or math.random() * 6.28 }
end

local function borrar(d: Dibujo | Salida)
	d.vivo.modelo:Destroy()
	for _, x in d.extra do
		x:Destroy()
	end
end

local function quitar(p: BasePart)
	local d = puestos[p]
	if d then
		puestos[p] = nil
		borrar(d)
	end
end

-- Cada bioma suelta sus propias partículas al capturar: { cuántas, subida o caída, tamaño, abanico }
local LLUVIA = { { 16, -14, 0.9, 180 }, { 18, -8, 1.1, 180 }, { 26, 4, 0.7, 60 }, { 26, -20, 0.8, 180 }, { 14, 3, 2, 180 }, { 26, 26, 0.9, 50 }, { 24, 0, 0.7, 180 }, { 30, 10, 1.2, 180 } }
-- Captura: el animal gira, encoge y vuela hacia quien lo atrapó, con una lluvia de su color.
local function capturar(p: BasePart, d: Dibujo, quien: number)
	puestos[p] = nil
	for _, x in d.extra do
		x:Destroy()
	end
	local a, m = Economy.leer(d.clave)
	assert(a, "animal desconocido")
	local extra: { Instance } = {}
	if AnimalController.efectos then
		local at = particulas(p, if m then m.color else Config.Rarezas[a.rareza].color, 0, 1)
		at.Parent = workspace.Terrain
		at.WorldPosition = d.vivo.origen.Position + Vector3.new(0, d.vivo.altura * 0.5, 0)
		local e = at:FindFirstChildOfClass("ParticleEmitter") :: ParticleEmitter
		e.Speed = NumberRange.new(10, 26)
		e.SpreadAngle = Vector2.new(180, 180)
		e:Emit(math.ceil((24 + a.rareza * 8) * Calidad.v.particulas))
		table.insert(extra, at)
		local B, l = Config.Biomas[a.bioma], LLUVIA[a.bioma]
		local at2 = particulas(p, B.brillo, 0, 1)
		at2.Parent = workspace.Terrain
		at2.WorldPosition = at.WorldPosition
		local e2 = at2:FindFirstChildOfClass("ParticleEmitter") :: ParticleEmitter
		e2.Color = ColorSequence.new(B.brillo, B.color)
		e2.Acceleration = Vector3.new(0, l[2], 0)
		e2.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, l[3]), NumberSequenceKeypoint.new(1, 0) })
		e2.Speed = NumberRange.new(6, 16)
		e2.SpreadAngle = Vector2.new(l[4], l[4])
		e2:Emit(math.ceil(l[1] * Calidad.v.particulas))
		table.insert(extra, at2)
	end
	table.insert(saliendo, { vivo = d.vivo, t = os.clock(), de = d.vivo.origen.Position, quien = quien, giro = d.giro, extra = extra })
end

-- Decide qué animales se ven. Se repasa en bucle porque, con StreamingEnabled, las piezas entran y salen.
function AnimalController.repasar(ojo: Vector3)
	local lista = {}
	for _, etiqueta in { "AnimalSalvaje", "Hueco" } do
		for _, p in CollectionService:GetTagged(etiqueta) do
			local clave = p:GetAttribute("Animal")
			if p:IsA("BasePart") and p:IsDescendantOf(workspace) and Economy.leer(clave) then
				local quien = p:GetAttribute("Capturado")
				if quien then
					local d = puestos[p]
					if d then
						capturar(p, d, quien :: number)
					end
				else
					local d = (p.Position - ojo).Magnitude
					if d < Calidad.v.lejos then
						table.insert(lista, { p = p, clave = clave :: string, d = d, s = etiqueta == "AnimalSalvaje" })
					end
				end
			end
		end
	end
	table.sort(lista, function(a, b)
		return a.d < b.d
	end)
	local vale = {}
	for i = 1, math.min(Calidad.v.animales, #lista) do
		vale[lista[i].p] = lista[i]
	end
	for p, d in puestos do
		if not vale[p] or vale[p].clave ~= d.clave then
			quitar(p)
		end
	end
	local nuevos = 0
	for _, x in lista do
		if vale[x.p] == x then
			local d = puestos[x.p]
			-- cambia de detalle con margen para no estar alternando en el límite
			local otro = d and ((d.simple and x.d < Calidad.v.detalle - 15) or (not d.simple and x.d > Calidad.v.detalle + 25))
			if d and not otro then
				d.dist = x.d
			elseif nuevos < 3 then -- pocos por repaso para no dar tirones
				nuevos += 1
				if d then
					local giro = d.giro
					quitar(x.p)
					poner(x.p, x.clave, x.s, x.d)
					puestos[x.p].giro = giro
				else
					poner(x.p, x.clave, x.s, x.d)
				end
			end
		end
	end
end

local function hacia(a: number, b: number, k: number): number
	local d = (b - a + math.pi) % (math.pi * 2) - math.pi
	return a + d * k
end

local function mover(p: BasePart, d: Dibujo, ahora: number, dt: number, yo: Vector3?)
	local pos, dir, k = Paseo.en(p, ahora)
	if not pos then
		return
	end
	local v = d.vivo
	local meta = if k < 1 then math.atan2(-dir.X, -dir.Z) else d.giro
	local cerca = yo and (yo - pos).Magnitude < Config.Paseo.cerca + v.ancho * 0.5
	if cerca and yo then
		meta = math.atan2(pos.X - yo.X, pos.Z - yo.Z) -- se gira a mirarte
	end
	local suave = math.min(1, dt * 6)
	d.giro = hacia(d.giro, meta, suave)
	v.andando += ((if k < 1 then 1 else 0) - v.andando) * suave
	v.atento += ((if cerca then 1 else 0) - v.atento) * suave
	-- al acercarte cada uno reacciona a su manera: salta de alegría, da una vuelta o recula con timidez
	d.susto = if cerca then d.susto or ahora else nil
	local alto, vuelta, atras = 0, 0, 0
	if d.susto then
		local s = ahora - d.susto
		local quien = Economy.leer(d.clave) :: any
		local tipo = (quien.bioma + quien.rareza) % 3
		if tipo == 0 and s < 1.2 then
			alto = math.abs(math.sin(s / 1.2 * math.pi * 3)) * (1.2 - s) * 2
		elseif tipo == 1 and s < 0.8 then
			vuelta = s / 0.8 * math.pi * 2
		elseif tipo == 2 then
			atras = math.min(1, s / 0.3) * math.max(0, 1 - math.max(0, s - 1.4) / 0.8) * 2
		end
	end
	v.origen = CFrame.new(pos - Vector3.new(0, 2 - alto, 0)) * CFrame.Angles(0, d.giro + vuelta, 0) * CFrame.new(0, 0, atras)
	for _, x in d.extra do
		if x.Name == "Columna" then
			(x :: Part).CFrame = CFrame.new(pos + Vector3.new(0, (x :: Part).Size.X / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		end
	end
	-- la pieza invisible llega a saltos desde el servidor: aquí se mueve suave para el cartel y el botón
	p.CFrame = CFrame.new(pos)
end

function AnimalController.iniciar()
	carpeta = Instance.new("Folder")
	carpeta.Name = "AnimalesLocales"
	carpeta.Parent = workspace
	task.spawn(function()
		while true do
			AnimalController.repasar(Calidad.ojo())
			task.wait(0.15)
		end
	end)
	local n = 0
	RunService.RenderStepped:Connect(function(dt)
		n += 1
		local t = os.clock()
		local ahora = workspace:GetServerTimeNow()
		local raiz = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local yo = raiz and raiz.Position
		local partes, cfs = {}, {}
		local i = 0
		for p, d in puestos do
			i += 1
			-- los lejanos se animan 1 de cada 5 fotogramas
			local paso = if d.simple then 5 else 1
			if (n + i) % paso == 0 then
				if d.salvaje then
					mover(p, d, ahora, dt * paso, yo)
				end
				Builder.animar(d.vivo, t, partes, cfs)
				if not d.simple then
					Builder.parpadear(d.vivo, t)
					if (n + i) % 6 == 0 then
						Builder.colorear(d.vivo, t)
					end
				end
			end
		end
		for j = #saliendo, 1, -1 do
			local s = saliendo[j]
			local k = (t - s.t) / 0.75
			local j2 = Players:GetPlayerByUserId(s.quien)
			local r2 = j2 and j2.Character and j2.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if k >= 1 then
				table.remove(saliendo, j)
				borrar(s :: any)
			else
				local e = k * k
				local meta = if r2 then r2.Position else s.de + Vector3.new(0, 10, 0)
				local pos = s.de:Lerp(meta, e) + Vector3.new(0, math.sin(k * math.pi) * (4 + s.vivo.altura * 0.3), 0)
				s.vivo.modelo:ScaleTo(math.max(0.05, 1 - e * 0.95))
				s.vivo.modelo:PivotTo(CFrame.new(pos) * CFrame.Angles(0, s.giro + k * 14, 0))
			end
		end
		if #partes > 0 then
			workspace:BulkMoveTo(partes, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

return AnimalController
