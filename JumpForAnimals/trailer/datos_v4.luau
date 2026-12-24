-- Saca del .rbxl todo lo que el tráiler dibuja: mapa, grupos que se mueven, rótulos y sitios de exploración.
--   lune run trailer/datos_v4.luau export/JumpForAnimals_v4.rbxl carpeta
local M = require("../tests/roblox_falso")
local process, fs, serde, roblox = require("@lune/process"), require("@lune/fs"), require("@lune/serde"), require("@lune/roblox")
local game, salida = M.game, process.args[2]
local I, V3, CF = roblox.Instance, roblox.Vector3, roblox.CFrame
local ws, P = game:GetService("Workspace"), game:GetService("Players")
for _, s in { "PhysicsService", "CollectionService", "RunService", "TweenService", "HttpService", "DataStoreService", "ContextActionService", "UserInputService", "GuiService", "SoundService" } do
	game:GetService(s)
end
local j, c, raiz = I.new("Player"), I.new("Model"), I.new("Part")
j.Name, j.UserId, j.DisplayName = "Tester", 77, "Tester"
I.new("PlayerGui").Parent = j
raiz.Name = "HumanoidRootPart"
raiz.AssemblyLinearVelocity = V3.new()
raiz.Parent = c
c.Parent = ws
j.Character = c
j.Parent = P
M.jugador = j
M.almacen["perfil_v1_77"] = { perfil = { salto = 43, nivelBase = 5, espacios = 24, capturas = 9 } }
M.servidor = true
M.ejecutar(game:GetService("ServerScriptService").Server)
M.avanzar(1)
local function mod(n)
	return M.modulo(game:GetService("ServerScriptService").Server.Services[n])
end
local function red(l)
	for i, v in l do
		l[i] = math.round(v * 1000) / 1000
	end
	return l
end
local function v3(v)
	return red({ v.X, v.Y, v.Z })
end
local grupos, piezas = {}, {}
local function sacar(raizI, g)
	for _, d in raizI:GetChildren() do
		local mio = g
		if d:IsA("Model") then
			for _, t in { "Gira", "Flota", "Lava" } do
				if d:HasTag(t) then
					local cc = d:GetAttribute("Centro")
					local e = d:GetAttribute("Eje") or V3.new(0, 1, 0)
					table.insert(grupos, { t = t, c = cc and red({ cc:GetComponents() }) or nil, p = v3((cc or d:GetPivot()).Position), e = v3(e), a = d:GetAttribute("Amp") or 0, v = d:GetAttribute("Vel") or 1, f = d:GetAttribute("Fase") or 0, g = d:GetAttribute("Giro") or 0 })
					mio = #grupos
				end
			end
		end
		if d:IsA("BasePart") and d.Transparency < 0.95 and not d:HasTag("Secreto") and not d:HasTag("Movil") then
			local sg, x = d:FindFirstChildOfClass("SurfaceGui"), nil
			if sg and d.Name ~= "Cartel" then
				local l = sg:FindFirstChildOfClass("TextLabel")
				x = l and l.Text
			end
			table.insert(piezas, { s = v3(d.Size), c = red({ d.CFrame:GetComponents() }), k = "#" .. d.Color:ToHex(), n = d.Material == roblox.Enum.Material.Neon, y = d.Shape == roblox.Enum.PartType.Cylinder, b = d.Shape == roblox.Enum.PartType.Ball, t = math.round(d.Transparency * 100) / 100, g = mio, m = if d.Name == "Cartel" then "Cartel" elseif d:HasTag("Tablero") then "Tablero" else nil, x = x })
		end
		sacar(d, mio)
	end
end
sacar(ws.Mundo, nil)
local Ex, Ch = mod("ExplorationService"), mod("ChallengeService")
local d = { anillos = {}, tesoros = {}, dianas = {}, parkours = {}, moviles = {}, secretos = {}, cuevas = {}, torre = {}, salida = v3(Ch.salida), centros = {} }
for _, a in Ex.anillos do
	table.insert(d.anillos, { b = a.b, p = v3(a.pos), r = a.r })
end
for _, t in Ex.tesoros do
	table.insert(d.tesoros, { id = t.id, b = t.b, p = v3(t.pos) })
end
for _, t in Ex.dianas do
	table.insert(d.dianas, { b = t.b, p = v3(t.pos) })
end
for _, k in Ex.parkours do
	local l = {}
	for _, q in k.placas do
		table.insert(l, v3(q))
	end
	table.insert(d.parkours, { b = k.b, placas = l, cofre = v3(k.cofre) })
end
for _, m in Ex.moviles do
	table.insert(d.moviles, { de = v3(m.de), a = v3(m.a), tam = v3(m.tam) })
end
for _, p in Ch.placas do
	table.insert(d.torre, v3(p))
end
for b, q in Ex.centros do
	d.centros[b] = v3(q)
end
for b = 1, 7 do
	local f, l = ws.Mundo.Exploracion["Tramo" .. b], {}
	for _, p in f.CaminoSecreto:GetChildren() do
		table.insert(l, { p = v3(p.CFrame.Position), k = "#" .. p.Color:ToHex(), s = v3(p.Size) })
	end
	d.secretos[b] = l
end
local muebles = {}
for _, m in M.modulo(game:GetService("ReplicatedStorage").Shared.Muebles).lista do
	local l = {}
	for _, q in m.piezas do
		local o = q[8] or {}
		table.insert(l, { q[1], q[2], q[3], q[4], q[5], q[6], "#" .. q[7], { n = o.n or false, c = o.c or false, t = o.t or 0, g = o.g or 0 } })
	end
	muebles[m.id] = l
end
fs.writeFile(salida .. "/mapa.json", serde.encode("json", piezas))
fs.writeFile(salida .. "/grupos.json", serde.encode("json", grupos))
fs.writeFile(salida .. "/datos.json", serde.encode("json", d))
fs.writeFile(salida .. "/muebles.json", serde.encode("json", muebles))
print(#piezas, "piezas", #grupos, "grupos", #M.errores, "errores")
