--!strict
-- Modo construcción (fantasma, girar, colocar y quitar), visitas a otras bases y caricias a tus animales.
-- El fantasma usa la misma regla que el servidor: verde = se puede, rojo = no.
local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Muebles = require(RS.Shared.Muebles)
local Remotes = require(RS.Shared.Remotes)
local C = require(script.Parent.Componentes)
local AnimalController = require(script.Parent.AnimalController)
local UI = require(script.Parent.UIController)
local Build = { activo = false }

local U2, OFF = UDim2.new, UDim2.fromOffset
local jugador = Players.LocalPlayer
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local barra: any = nil
local tipo, elegido, giro, quitando = "Caminos", "losa", 0, false
local px, pz = 20, -36
local fantasma: Model? = nil
local firma = ""

local PIDE: { [string]: string } = { oro = "Medalla de Oro en la torre", album = "Completa el álbum" }
for b, B in Config.Biomas do
	PIDE["zona" .. b] = "Los 5 tesoros de " .. (if b == 8 then "la Secreta" else B.nombre)
end

local function baseDe(n: any): CFrame?
	local mundo = workspace:FindFirstChild("Mundo")
	local b = mundo and mundo:FindFirstChild("Base" .. tostring(n))
	local t = b and b:FindFirstChild("Tarima") :: BasePart?
	return t and t.CFrame * CF(0, -0.5, 0) or nil
end

function Build.modelo(id: string): Model
	local m = Instance.new("Model")
	m.Name = id
	for _, q in Muebles.porId[id].piezas do
		local o = q[8] or {}
		local p = Instance.new("Part")
		p.Size = V(q[1], q[2], q[3])
		p.Color = Color3.fromHex(q[7])
		p.Material = if o.n then Enum.Material.Neon else Enum.Material.Plastic
		p.Transparency = o.t or 0
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		if o.c then
			p.Shape = Enum.PartType.Cylinder
		end
		p.CFrame = CF(q[4], q[5], q[6]) * (if o.c then A(0, 0, math.pi / 2) else A(0, o.g or 0, 0))
		p.Parent = m
	end
	m.WorldPivot = CF()
	return m
end

local function ocupado(e: any): { { number } }
	local r = {}
	for id, rects in Config.Construir.decor do
		if e.decor[id] then
			for _, q in rects do
				table.insert(r, q)
			end
		end
	end
	return r
end

local function tiene(e: any, id: string): boolean
	return Muebles.porId[id].precio == 0 or e.catalogo[id] == true
end

-- Mueble que hay debajo de un punto, para quitarlo.
function Build.en(muebles: { any }, x: number, z: number): number?
	local suelo = nil
	for i, o in muebles do
		local m = Muebles.porId[o.id]
		local a, f = Muebles.huella(m, o.r)
		if math.abs(x - o.x) <= a / 2 and math.abs(z - o.z) <= f / 2 then
			if not m.suelo then
				return i -- primero lo que está encima
			end
			suelo = i
		end
	end
	return suelo
end

local function dibujarFantasma()
	if fantasma then
		fantasma:Destroy()
		fantasma = nil
	end
	if Build.activo and not quitando then
		local m = Build.modelo(elegido)
		m.Name = "Fantasma"
		m.Parent = workspace
		fantasma = m
	end
end

local function colocar()
	local e = UI.api.estado()
	if quitando then
		local i = Build.en(e.muebles, px, pz)
		if i then
			UI.api.pedir("derribar", i)
		end
	elseif not tiene(e, elegido) then
		UI.aviso("Primero desbloquéalo.", "mal")
	else
		UI.api.pedir("construir", { id = elegido, x = px, z = pz, r = giro })
	end
end

local function pintar()
	local e = UI.api.estado()
	if not barra or not e then
		return
	end
	local cat = {}
	for k in e.catalogo do
		table.insert(cat, k)
	end
	table.sort(cat)
	local f = table.concat({ tipo, elegido, tostring(quitando), e.estrellas, #e.muebles, table.concat(cat, ",") }, "|")
	if f == firma then
		return
	end
	firma = f
	barra:ClearAllChildren()
	C.crear("UIScale", { Scale = UI.api.escala() }, barra)
	C.redondo(barra, 18)
	C.borde(barra, 4)
	for i, t in Muebles.tipos do
		local _, l = C.boton(barra, { Size = OFF(94, 36), Position = OFF(10 + (i - 1) * 99, 8) }, t, if t == tipo then C.Amarillo:Lerp(C.Tinta, 0.2) else C.Panel2, function()
			tipo = t
			pintar()
		end)
		l.TextSize = 15
	end
	C.texto(barra, { Size = OFF(150, 36), Position = U2(1, -164, 0, 8), Text = #e.muebles .. "/" .. Config.Construir.max .. " objetos", TextSize = 17, TextColor3 = C.Amarillo })
	local s = C.crear("ScrollingFrame", { Name = "Catalogo", BackgroundTransparency = 1, BorderSizePixel = 0, Size = OFF(700, 122), Position = OFF(10, 50), ScrollBarThickness = 6, ScrollingDirection = Enum.ScrollingDirection.X, CanvasSize = OFF(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.X }, barra)
	C.crear("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, s)
	local n = 0
	for _, m in Muebles.lista do
		if m.tipo == tipo then
			n += 1
			local ok = tiene(e, m.id)
			local b, t = C.boton(s, { Name = m.id, Size = OFF(112, 112), LayoutOrder = n }, "", if m.id == elegido and not quitando then C.Verde:Lerp(C.Tinta, 0.35) elseif ok then C.Panel2 else C.Gris:Lerp(C.Tinta, 0.4), function()
				if ok then
					elegido, quitando = m.id, false
					dibujarFantasma()
					pintar()
				elseif m.precio then
					UI.api.confirmar("¿Desbloquear " .. m.nombre .. "?", "Cuesta " .. m.precio .. " estrellas y podrás colocarlo todas las veces que quieras.", "Desbloquear", C.Verde, function()
						UI.api.pedir("mueble", m.id)
					end)
				else
					UI.aviso("Se consigue así: " .. PIDE[m.pide :: string] .. ".", "mal")
				end
			end)
			local v = C.crear("ViewportFrame", { Size = OFF(100, 62), Position = OFF(6, 4), BackgroundTransparency = 1, Ambient = Color3.fromRGB(170, 170, 185), LightColor = Color3.fromRGB(255, 250, 240) }, b.Cara)
			local mod = Build.modelo(m.id)
			mod.Name = "mueble_" .. m.id
			mod.Parent = v
			local alto = math.max(m.ancho, m.fondo, 5)
			v.CurrentCamera = C.crear("Camera", { FieldOfView = 30, CFrame = CFrame.lookAt(V(-alto * 1.1, alto * 1.3, -alto * 1.9), V(0, alto * 0.42, 0)) }, v)
			t.Position = OFF(4, 66)
			t.Size, t.TextSize = OFF(104, 38), 13
			t.Text = if ok then m.nombre elseif m.precio then m.nombre .. "\n" .. m.precio .. " estrellas" else m.nombre .. "\nBloqueado"
		end
	end
	local function lado(i: number, texto: string, color: Color3, g: () -> ())
		local _, t = C.boton(barra, { Name = texto, Size = OFF(116, 54), Position = OFF(722 + (i - 1) % 2 * 122, 52 + math.floor((i - 1) / 2) * 60) }, texto, color, g)
		t.TextSize = 17
	end
	lado(1, "Colocar", C.Verde, colocar)
	lado(2, "Girar", C.Azul, function()
		giro = (giro + 1) % 4
	end)
	lado(3, if quitando then "Quitando" else "Quitar", if quitando then C.Rosa else C.Gris, function()
		quitando = not quitando
		dibujarFantasma()
		pintar()
	end)
	lado(4, "Salir", C.Rosa, function()
		Build.salir()
	end)
end

function Build.salir()
	if not Build.activo then
		return
	end
	Build.activo = false
	dibujarFantasma()
	if barra then
		barra:Destroy()
		barra = nil
	end
	UI.api.ocultar(false)
	ContextActionService:UnbindAction("Construir")
end

local function entrar()
	local r = jugador.Character and jugador.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local base = baseDe(jugador:GetAttribute("Base"))
	if not r or not base or Build.activo then
		return
	end
	if (r.Position - base.Position).Magnitude > 58 then
		UI.api.pedir("volver")
	end
	Build.activo, quitando, firma = true, false, ""
	UI.api.ocultar(true)
	barra = C.marco(UI.api.gui(), { Name = "Construccion", Size = OFF(976, 182), Position = U2(0.5, 0, 1, -8), AnchorPoint = Vector2.new(0.5, 1), ZIndex = 3 })
	pintar()
	dibujarFantasma()
	ContextActionService:BindAction("Construir", function(_, fase, x)
		if fase ~= Enum.UserInputState.Begin then
			return Enum.ContextActionResult.Pass
		end
		if x.KeyCode == Enum.KeyCode.R or x.KeyCode == Enum.KeyCode.ButtonX then
			giro = (giro + 1) % 4
		elseif x.KeyCode == Enum.KeyCode.ButtonR2 then
			colocar()
		else
			Build.salir()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.R, Enum.KeyCode.ButtonX, Enum.KeyCode.ButtonR2, Enum.KeyCode.ButtonB)
end

-- Punto del suelo de la base bajo el puntero.
local function apuntar(x: number, y: number)
	local base = baseDe(jugador:GetAttribute("Base"))
	if not base then
		return
	end
	local ray = workspace.CurrentCamera:ScreenPointToRay(x, y)
	if ray.Direction.Y > -0.02 then
		return
	end
	local p = base:PointToObjectSpace(ray.Origin + ray.Direction * ((0.1 - ray.Origin.Y) / ray.Direction.Y))
	local s = Config.Construir.paso
	px, pz = math.clamp(math.round(p.X / s) * s, -41, 41), math.clamp(math.round(p.Z / s) * s, -42, 46)
end

local function pintarVisitar(c: any)
	local api = UI.api
	local e = api.estado()
	local l = {}
	for _, j in Players:GetPlayers() do
		if j:GetAttribute("Base") then
			table.insert(l, { j = j, n = (j:GetAttribute("Likes") or 0) :: number })
		end
	end
	table.sort(l, function(a, b)
		return if a.n == b.n then a.j.UserId < b.j.UserId else a.n > b.n
	end)
	local f = {}
	for _, x in l do
		table.insert(f, x.j.UserId .. ":" .. x.n .. tostring(e.dados.a[tostring(x.j.UserId)]))
	end
	local fi = table.concat(f, ",") .. "-"
	if fi == api.paneles.Visitar.firma then
		return
	end
	api.paneles.Visitar.firma = fi
	c:ClearAllChildren()
	C.texto(c, { Size = U2(1, 0, 0, 24), Text = "Visita una base y dale me gusta. Uno al día por jugador.", TextSize = 17, TextColor3 = Color3.fromHex("d8d0f0") })
	local s = api.lista(c, { Size = U2(1, 0, 1, -32), Position = OFF(0, 32) })
	C.crear("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, s)
	for i, x in l do
		local yo, dado = x.j == jugador, e.dados.a[tostring(x.j.UserId)] == true
		local q = C.marco(s, { Size = U2(1, -14, 0, 62), BackgroundColor3 = C.Panel2, LayoutOrder = i }, 14)
		C.texto(q, { Size = U2(1, -300, 0, 28), Position = OFF(14, 5), Text = x.j.DisplayName .. (if yo then " (tú)" else ""), TextSize = 21, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
		C.texto(q, { Size = U2(1, -300, 0, 22), Position = OFF(14, 34), Text = "Me gusta: " .. x.n, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.Rosa:Lerp(C.Blanco, 0.3) })
		C.boton(q, { Size = OFF(120, 46), Position = U2(1, -262, 0, 8) }, "Visitar", C.Azul, function()
			api.pedir("visitar", x.j.UserId)
			UI.abrir(nil)
		end)
		if not yo then
			C.boton(q, { Size = OFF(128, 46), Position = U2(1, -136, 0, 8) }, if dado then "Enviado" else "Me gusta", if dado then C.Gris else C.Rosa, function()
				api.pedir("megusta", x.j.UserId)
			end)
		end
	end
end

function Build.registrar()
	table.insert(UI.extras, function()
		UI.api.panel("Visitar", "Bases del servidor", Color3.fromHex("a640ff"), Vector2.new(640, 480), pintarVisitar)
	end)
	UI.construir = entrar
	Remotes.Estado.OnClientEvent:Connect(function()
		task.defer(pintar)
	end)
	UserInputService.InputChanged:Connect(function(i: InputObject, usado: boolean)
		if Build.activo and not usado and i.UserInputType == Enum.UserInputType.MouseMovement then
			apuntar(i.Position.X, i.Position.Y)
		end
	end)
	UserInputService.InputBegan:Connect(function(i: InputObject, usado: boolean)
		if not Build.activo or usado then
			return
		end
		if i.UserInputType == Enum.UserInputType.MouseButton1 then
			apuntar(i.Position.X, i.Position.Y)
			colocar()
		elseif i.UserInputType == Enum.UserInputType.Touch then
			apuntar(i.Position.X, i.Position.Y) -- en táctil se toca para mover y se confirma con el botón
		end
	end)
	RunService.RenderStepped:Connect(function()
		if not Build.activo then
			return
		end
		local base = baseDe(jugador:GetAttribute("Base"))
		local e = UI.api.estado()
		local r = jugador.Character and jugador.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not base or not e or not r then
			return
		end
		if UserInputService:GetLastInputType() == Enum.UserInputType.Gamepad1 then -- con mando, delante del personaje
			local p = base:PointToObjectSpace((r.CFrame * CF(0, 0, -7)).Position)
			px, pz = math.round(p.X * 2) / 2, math.round(p.Z * 2) / 2
		end
		local m = fantasma
		if m then
			local pega, alto = Muebles.problema(Config.Construir.zonas, e.muebles, ocupado(e), elegido, px, pz, giro)
			m:PivotTo(base * CF(px, alto, pz) * A(0, giro * math.pi / 2, 0))
			local col = if pega then Color3.fromHex("ff4f5e") else Color3.fromHex("6dff9a")
			for i, p in m:GetChildren() do
				if p:IsA("BasePart") then
					p.Color = Color3.fromHex(Muebles.porId[elegido].piezas[i][7]):Lerp(col, 0.55)
					p.Transparency = 0.35
				end
			end
		end
	end)
	-- acariciar: un botón en cada pedestal ocupado de tu base
	local puestos: { [BasePart]: ProximityPrompt } = {}
	task.spawn(function()
		while true do
			local mia = jugador:GetAttribute("Base")
			for _, t in CollectionService:GetTagged("Hueco") do
				local h = t.Parent
				local b = h and h.Parent
				local vale = b ~= nil and b.Name == "Base" .. tostring(mia) and t:GetAttribute("Animal") ~= nil
				local pr = puestos[t]
				if vale and h and not pr then
					local hueco = string.match(h.Name, "%d+")
					local n = Instance.new("ProximityPrompt")
					n.ActionText, n.ObjectText = "Acariciar", ""
					n.MaxActivationDistance, n.RequiresLineOfSight = 6, false
					n.Parent = t
					n.Triggered:Connect(function()
						AnimalController.mimar(t)
						UI.api.pedir("mimar", hueco)
					end)
					puestos[t] = n
				elseif pr and not vale then
					pr:Destroy()
					puestos[t] = nil
				end
			end
			for t in puestos do
				if not t.Parent then
					puestos[t] = nil
				end
			end
			task.wait(1.5)
		end
	end)
end

return Build
