-- Simulador mínimo de Roblox para lune: abre el .rbxl real y ejecuta los scripts con un reloj propio.
-- Las propiedades las valida lune con la base de datos de Roblox, así que un nombre o tipo mal escrito falla.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local M = { errores = {}, reloj = 0 }
local Instance, V3, CF = roblox.Instance, roblox.Vector3, roblox.CFrame
M.game = roblox.deserializePlace(fs.readFile(M.ruta or (require("@lune/process").args[1])))
local game = M.game
local D = setmetatable({}, { __mode = "k" }) -- datos extra por instancia (clave: id propio)
local nid = 0
local function datos(i)
	local id = i:GetAttribute("__id")
	if not id then
		nid += 1
		id = nid
		i:SetAttribute("__id", id)
	end
	D[id] = D[id] or {}
	return D[id]
end
M.datos = datos
-- ---- reloj y tareas
local cola = {}
local function programar(t, co, ...)
	table.insert(cola, { t = t, co = co, a = table.pack(...) })
end
local function correr(co, ...)
	local r = table.pack(coroutine.resume(co, ...))
	-- leer una instancia destruida falla en lune pero no en Roblox
	if not r[1] and not string.find(tostring(r[2]), "Instance has been destroyed") then
		if #M.errores < 4 then
			print("ERROR:", r[2], debug.traceback(co))
		end
		table.insert(M.errores, tostring(r[2]) .. "\n" .. debug.traceback(co))
	end
end
local task = {}
function task.spawn(f, ...)
	local co = if type(f) == "thread" then f else coroutine.create(f)
	correr(co, ...)
	return co
end
function task.defer(f, ...)
	local co = coroutine.create(f)
	programar(M.reloj, co, ...)
	return co
end
function task.delay(s, f, ...)
	local co = coroutine.create(f)
	programar(M.reloj + s, co, ...)
	return co
end
function task.wait(s)
	local ini = M.reloj
	programar(ini + math.max(s or 0, 1 / 60), coroutine.running())
	coroutine.yield()
	return M.reloj - ini
end
M.task = task
-- ---- señales
local function senal()
	local s = { l = {} }
	function s:Connect(f)
		local c = { f = f, Connected = true }
		function c:Disconnect()
			c.Connected = false
			local k = table.find(s.l, c)
			if k then
				table.remove(s.l, k)
			end
		end
		table.insert(s.l, c)
		return c
	end
	function s:Once(f)
		local c
		c = s:Connect(function(...)
			c:Disconnect()
			f(...)
		end)
		return c
	end
	function s:Wait()
		local co = coroutine.running()
		s:Once(function(...)
			programar(M.reloj, co, ...)
		end)
		return coroutine.yield()
	end
	function s:disparar(...)
		for _, c in table.clone(s.l) do
			task.spawn(c.f, ...)
		end
	end
	return s
end
M.senal = senal
local function prop(clase, nombre, defecto)
	roblox.implementProperty(clase, nombre, function(i)
		local d = datos(i)
		if d[nombre] == nil then
			d[nombre] = if type(defecto) == "function" then defecto(i) else defecto
		end
		return d[nombre]
	end, function(i, v)
		datos(i)[nombre] = v
	end)
end
local function eventos(clase, lista)
	for _, n in lista do
		prop(clase, n, senal)
	end
end
eventos("Instance", { "DescendantAdded", "ChildAdded", "Destroying", "AncestryChanged" })
eventos("GuiObject", { "MouseEnter", "MouseLeave" })
eventos("GuiButton", { "Activated", "MouseButton1Down", "MouseButton1Up" })
eventos("BasePart", { "Touched" })
eventos("ProximityPrompt", { "Triggered" })
eventos("Humanoid", { "StateChanged" })
eventos("Player", { "CharacterAdded" })
eventos("Players", { "PlayerAdded", "PlayerRemoving" })
eventos("RunService", { "Stepped", "RenderStepped", "Heartbeat" })
eventos("RemoteEvent", { "OnClientEvent", "OnServerEvent" })
prop("RemoteFunction", "OnServerInvoke", nil)
game.JobId = ""
game:GetService("UserInputService").GamepadEnabled = false
eventos("UserInputService", { "InputBegan", "InputChanged" })
game:GetService("UserInputService").TouchEnabled = false
game:GetService("ContentProvider").RequestQueueSize = 0
-- lune no enlaza Position con CFrame: las lecturas de X.Position pasan por aquí
local function posicion(o)
	if typeof(o) == "Instance" and o:IsA("BasePart") then
		return o.CFrame.Position
	end
	return o.Position
end
local function traducir(src)
	local r = {}
	for _, linea in string.split(src, "\n") do
		if not string.find(linea, "%.Position%s*=") and not string.find(linea, "%.Position%s*,.*%.Position.*=") then
			linea = string.gsub(linea, "([%a_][%w_%.]*)%.Position%f[^%w_]", "__pos(%1)")
		end
		table.insert(r, linea)
	end
	return table.concat(r, "\n")
end
local met = roblox.implementMethod
met("Instance", "WaitForChild", function(i, n)
	local h = i:FindFirstChild(n)
	if not h then
		error("WaitForChild: no existe " .. i:GetFullName() .. "." .. n, 2)
	end
	return h
end)
met("Instance", "GetAttributeChangedSignal", function(i, n)
	local d = datos(i)
	d["@" .. n] = d["@" .. n] or senal()
	return d["@" .. n]
end)
met("Instance", "GetPropertyChangedSignal", function(i, n)
	local d = datos(i)
	d["#" .. n] = d["#" .. n] or senal()
	return d["#" .. n]
end)
met("DataModel", "IsLoaded", function()
	return true
end)
met("DataModel", "BindToClose", function(_, f)
	M.alCerrar = f
end)
met("RunService", "IsServer", function()
	return M.servidor
end)
met("RunService", "IsStudio", function()
	return true
end)
local altas = {}
met("CollectionService", "GetInstanceAddedSignal", function(_, t)
	altas[t] = altas[t] or senal()
	return altas[t]
end)
met("Players", "GetPlayers", function(i)
	return i:GetChildren()
end)
met("Player", "Kick", function(i, m)
	M.expulsado = m
end)
met("CollectionService", "GetTagged", function(_, t)
	local r = {}
	local ws = game:GetService("Workspace")
	local function mirar(padre)
		for _, i in padre:GetChildren() do
			if i:HasTag(t) then
				table.insert(r, i)
			end
		end
	end
	if t ~= "AnimalSalvaje" and t ~= "Hueco" and t ~= "Base" and t ~= "ObjetoEvento" then
		for _, i in ws.Mundo:GetDescendants() do
			if i:HasTag(t) then
				table.insert(r, i)
			end
		end
		return r
	end
	for _, n in { "Salvajes", "Mundo", "Evento" } do
		local f = ws:FindFirstChild(n)
		if f then
			mirar(f)
			if n == "Mundo" then
				for _, b in f:GetChildren() do
					if b:HasTag("Base") or b.Name == "Tableros" then
						mirar(b)
						for _, h in b:GetChildren() do
							if h:IsA("Model") then
								mirar(h)
							end
						end
					end
				end
			end
		end
	end
	return r
end)
M.grupos = {}
met("PhysicsService", "RegisterCollisionGroup", function(_, n)
	M.grupos[n] = true
end)
met("PhysicsService", "CollisionGroupSetCollidable", function(_, a, b)
	assert(M.grupos[a] and M.grupos[b])
end)
met("TweenService", "Create", function(_, o, _, metas)
	return { Play = function()
		for k, v in metas do
			o[k] = v
		end
	end }
end)
met("HttpService", "GenerateGUID", function()
	return "guid"
end)
met("ContextActionService", "BindAction", function(_, n, f)
	M.acciones = M.acciones or {}
	M.acciones[n] = f
end)
met("ContextActionService", "UnbindAction", function(_, n)
	M.acciones[n] = nil
end)
met("Camera", "ScreenPointToRay", function(c)
	return { Origin = c.CFrame.Position, Direction = c.CFrame.LookVector }
end)
met("ReplicatedFirst", "RemoveDefaultLoadingScreen", function() end)
met("UserInputService", "GetLastInputType", function()
	return roblox.Enum.UserInputType.Keyboard
end)
met("Sound", "Play", function() end)
met("ParticleEmitter", "Emit", function() end)
met("Debris", "AddItem", function() end)
met("Players", "GetPlayerFromCharacter", function(_, m)
	for _, j in game:GetService("Players"):GetChildren() do
		if j.Character == m then
			return j
		end
	end
	return nil
end)
met("Model", "ScaleTo", function() end)
met("Players", "GetPlayerByUserId", function(i, id)
	for _, j in game:GetService("Players"):GetChildren() do
		if j.UserId == id then
			return j
		end
	end
	return nil
end)
met("Workspace", "Raycast", function(_, de, dir)
	return if M.rayo then M.rayo(de, dir) else nil
end)
met("Workspace", "GetPartBoundsInBox", function()
	return {}
end)
met("Workspace", "BulkMoveTo", function(_, p, c)
	assert(#p == #c)
	for i, x in p do
		-- lune no simula soldaduras: con M.soldar se mueven a mano las piezas pegadas a cada raíz
		if M.soldar and x.Parent then
			local d = datos(x)
			if not d.pegadas then
				d.pegadas = {}
				for _, q in x.Parent:GetChildren() do
					local w = q:FindFirstChildOfClass("WeldConstraint")
					if w and w.Part0 == x and q ~= x then
						table.insert(d.pegadas, { q, x.CFrame:Inverse() * q.CFrame })
					end
				end
			end
			for _, q in d.pegadas do
				q[1].CFrame = c[i] * q[2]
			end
		end
		x.CFrame = c[i]
	end
end)
met("Model", "PivotTo", function(m, cf)
	local r = m:FindFirstChild("HumanoidRootPart")
	if r then
		r.CFrame = cf
		return
	end
	local d = cf * m:GetPivot():Inverse()
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.CFrame = d * p.CFrame
		end
	end
end)
met("Model", "GetPivot", function(m)
	local s, n = V3.new(), 0
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			s += d.CFrame.Position
			n += 1
		end
	end
	return CF.new(s / math.max(1, n))
end)
met("Workspace", "GetServerTimeNow", function()
	return 1000 + M.reloj
end)
met("Players", "GetNameFromUserIdAsync", function(_, id)
	return "Usuario" .. id
end)
met("HttpService", "JSONEncode", function(_, t)
	return require("@lune/serde").encode("json", t)
end)
met("HttpService", "JSONDecode", function(_, t)
	return require("@lune/serde").decode("json", t)
end)
M.ordenado = {}
met("DataStoreService", "GetOrderedDataStore", function(_, n)
	M.ordenado[n] = M.ordenado[n] or {}
	local t = M.ordenado[n]
	return {
		SetAsync = function(_, k, v)
			assert(v % 1 == 0 and v >= 0 and v < 2 ^ 63)
			t[k] = v
		end,
		GetSortedAsync = function()
			local l = {}
			for k, v in t do
				table.insert(l, { key = k, value = v })
			end
			table.sort(l, function(a, b)
				return a.value > b.value
			end)
			return { GetCurrentPage = function()
				return l
			end }
		end,
	}
end)
-- DataStore en memoria, con fallo opcional
M.almacen, M.sinDatos = {}, false
local copia
copia = function(t)
	if type(t) ~= "table" then
		return t
	end
	local r = {}
	for k, v in t do
		r[k] = copia(v)
	end
	return r
end
met("DataStoreService", "GetDataStore", function()
	return {
		GetAsync = function(_, k)
			assert(not M.sinDatos, "sin acceso a la API")
			return copia(M.almacen[k])
		end,
		UpdateAsync = function(_, k, f)
			assert(not M.sinDatos, "sin acceso a la API")
			local n = f(copia(M.almacen[k]))
			if n ~= nil then
				M.almacen[k] = copia(n)
				return copia(n)
			end
			return nil
		end,
	}
end)
M.enviados = {}
met("RemoteEvent", "FireClient", function(r, j, ...)
	table.insert(M.enviados, { r.Name, ... })
	r.OnClientEvent:disparar(...)
end)
met("RemoteEvent", "FireAllClients", function(r, ...)
	table.insert(M.enviados, { r.Name, ... })
	r.OnClientEvent:disparar(...)
end)
met("RemoteFunction", "InvokeServer", function(r, ...)
	return datos(r).OnServerInvoke(M.jugador, copia((...)), select(2, ...))
end)
-- ---- carga de scripts
local cache = {}
local env
local function pedir(mod)
	local clave = (if M.servidor then "S" else "C") .. mod:GetFullName()
	if cache[clave] == nil then
		cache[clave] = M.ejecutar(mod) or true
	end
	return cache[clave]
end
local otras = { "Vector3", "CFrame", "Color3", "UDim2", "UDim", "Vector2", "Enum", "BrickColor", "NumberSequence", "NumberSequenceKeypoint", "ColorSequence", "ColorSequenceKeypoint", "NumberRange", "Instance" }
env = { __pos = posicion, game = game, task = task, require = pedir, math = math, os = setmetatable({ clock = function()
	return M.reloj
end }, { __index = os }), print = print, warn = function(...)
	print("[warn]", ...)
end,
	OverlapParams = { new = function() return {} end }, RaycastParams = { new = function() return {} end },
	TweenInfo = { new = function() return {} end },
	Random = { new = function(s)
		math.randomseed(s or 5)
		return { NextNumber = function(_, a, b) a, b = a or 0, b or 1 return a + math.random() * (b - a) end, NextInteger = function(_, a, b) return math.random(a, b) end }
	end } }
for _, n in otras do
	env[n] = roblox[n]
end
env.Instance = { new = function(clase, padre)
	local i = roblox.Instance.new(clase, padre)
	if clase == "ScreenGui" then
		i.AbsoluteSize = roblox.Vector2.new(1280, 720)
	elseif i:IsA("BasePart") then
		i.AssemblyLinearVelocity = V3.new()
	end
	return i
end }
function M.ejecutar(script)
	local e = table.clone(env) -- lune copia la tabla sin metatabla
	e.script, e.workspace = script, game:GetService("Workspace")
	local f = luau.load(luau.compile(traducir(script.Source), { optimizationLevel = 1, debugLevel = 2 }), { debugName = script:GetFullName(), environment = e })
	return f()
end
M.modulo = pedir
-- Avanza el reloj; dispara fotogramas.
function M.avanzar(segundos, dt)
	dt = dt or 0.05
	local fin = M.reloj + segundos
	local RS = game:GetService("RunService")
	while M.reloj < fin do
		M.reloj += dt
		RS.Stepped:disparar(M.reloj, dt)
		RS.RenderStepped:disparar(dt)
		local ahora = cola
		cola = {}
		for _, x in ahora do
			if x.t <= M.reloj then
				correr(x.co, table.unpack(x.a, 1, x.a.n))
			else
				table.insert(cola, x)
			end
		end
	end
end
return M
