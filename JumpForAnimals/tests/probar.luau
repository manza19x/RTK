-- Prueba completa: servidor + un cliente dentro del simulador.
--   rojo build -o juego.rbxl && lune run tests/probar.luau juego.rbxl [carpeta_salida]
local M = require("./roblox_falso")
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local game = M.game
local bien, mal = 0, 0
local function ver(n, c, extra)
	if c then
		bien += 1
	else
		mal += 1
		print("FALLA:", n, extra or "")
	end
end
local I, V3, CF = roblox.Instance, roblox.Vector3, roblox.CFrame
local PANTALLA = roblox.Vector2.new(1280, 720)
local ws, P = game:GetService("Workspace"), game:GetService("Players")
for _, s in { "PhysicsService", "CollectionService", "RunService", "TweenService", "HttpService", "DataStoreService", "ContextActionService", "UserInputService", "GuiService", "SoundService" } do
	game:GetService(s)
end
-- jugador
local j = I.new("Player")
j.Name, j.UserId, j.DisplayName = "Tester", 77, "Tester"
local pg = I.new("PlayerGui")
pg.Parent = j
local c = I.new("Model")
c.Name = "Tester"
local raiz = I.new("Part")
raiz.Name = "HumanoidRootPart"
raiz.Parent = c
local hum = I.new("Humanoid")
hum.Parent = c
hum.FloorMaterial, hum.CameraOffset, raiz.AssemblyLinearVelocity = roblox.Enum.Material.Plastic, V3.new(), V3.new()
hum.JumpPower, hum.WalkSpeed = 50, 16
c.Parent = ws
j.Character = c
j.Parent = P
M.jugador = j
P.LocalPlayer = j
local cam = I.new("Camera")
cam.Parent = ws
ws.CurrentCamera = cam
-- partida guardada con basura para comprobar que se limpia
M.almacen["perfil_v1_77"] = { perfil = { dinero = 0 / 0, salto = 9999, colocados = { ["1"] = "NoExiste", ["2"] = "Perro", ["99"] = "Gato" }, mochila = { Gato = -4, Conejo = 2 }, indice = { Perro = true, Falso = true } } }

M.servidor = true
local t0 = os.clock()
M.ejecutar(game:GetService("ServerScriptService").Server)
if process.args[3] == "mapa" then
	M.avanzar(0.2)
end
print(string.format("servidor arrancado en %.1f s", os.clock() - t0))
local S = game:GetService("ServerScriptService").Server.Services
local function modulo(n)
	M.servidor = true
	local r
	for _, m in S:GetChildren() do
		if m.Name == n then
			r = m
		end
	end
	return r
end
M.avanzar(1)
local piezas, solidas = 0, 0
for _, d in ws.Mundo:GetDescendants() do
	if d:IsA("BasePart") then
		piezas += 1
	end
end
ver("mapa con piezas razonables", piezas > 4000 and piezas < 14000, piezas)
print("piezas del mapa:", piezas)
local Accion = game:GetService("ReplicatedStorage").Remotes.Accion
local function pedir(...)
	M.avanzar(0.3)
	return Accion:InvokeServer(...)
end
local function ultimo()
	for i = #M.enviados, 1, -1 do
		if M.enviados[i][1] == "Estado" then
			return M.enviados[i][2]
		end
	end
end
local e = ultimo()
ver("perfil saneado: salto", e.salto == 78, e.salto)
ver("perfil saneado: colocados", e.colocados["1"] == nil and e.colocados["2"] == "Perro" and e.colocados["99"] == nil)
ver("perfil saneado: mochila", e.mochila.Gato == nil and e.mochila.Conejo == 2)
ver("perfil saneado: índice", e.indice.Falso == nil and e.indice.Perro)
ver("llevado a su base", raiz.CFrame.Position.Magnitude > 100, tostring(raiz.CFrame.Position))
-- producción y cobro
M.avanzar(5)
ver("produce dinero", (j:GetAttribute("Pendiente") or 0) >= 4, j:GetAttribute("Pendiente"))
ws.Mundo.Base1.Cobro.Touched:disparar(raiz)
ver("cobra al pisar", (j:GetAttribute("Dinero") or 0) >= 4, j:GetAttribute("Dinero"))
-- acciones inválidas
ver("rechaza acción inventada", not (pedir("darmeDinero", 1e9)))
ver("rechaza cantidad rara", not (pedir("salto", 1e6)))
ver("rechaza tabla como id", not (pedir("vender", { "Perro" })))
ver("rechaza vender lo que no tienes", not (pedir("vender", "Quimera")))
ver("rechaza ajuste inventado", not (pedir("ajuste", "__index")))
ver("coloca de la mochila", (pedir("colocar", "Conejo")))
ver("queda uno", ultimo().mochila.Conejo == 1)
local d0 = j:GetAttribute("Dinero")
ver("vende", (pedir("vender", "Conejo")))
ver("paga la venta", j:GetAttribute("Dinero") == d0 + 75, j:GetAttribute("Dinero"))
ver("guarda en mochila", (pedir("guardar", "2")) and ultimo().mochila.Perro == 1)
ver("pone los mejores", (pedir("mejores")) and ultimo().colocados["1"] == "Conejo")
ver("sin dinero no amplía", (pedir("ampliar")) or ultimo().espacios == 6)
ver("renace", (pedir("renacer")) and ultimo().rebirths == 1 and ultimo().salto == 0)
ver("no renace sin nivel", not (pedir("renacer")))
local lim = 0
for _ = 1, 40 do
	if Accion:InvokeServer("mejores") then
		lim += 1
	end
end
ver("limita peticiones", lim <= 13, lim)
-- captura: lejos no, cerca sí
local salvajes = ws.Salvajes:GetChildren()
ver("hay animales salvajes", #salvajes == 88, #salvajes)
local s = salvajes[1]
local id = s:GetAttribute("Animal")
raiz.CFrame = CF.new(s.CFrame.Position + V3.new(0, 0, 200))
s.ProximityPrompt.Triggered:disparar(j)
ver("lejos no captura", s.Parent ~= nil)
raiz.CFrame = CF.new(s.CFrame.Position)
s.ProximityPrompt.Triggered:disparar(j)
ver("cerca captura", ultimo().indice[string.match(id, "^%w+")] == true)
-- ---- sistemas de la versión 2
M.servidor = true
local function mod(n)
	return M.modulo(S:FindFirstChild(n))
end
local Datos, Inv2, Mis, Log, Cli, Ap, Cla, Bas = mod("DataService"), mod("InventoryService"), mod("MissionService"), mod("AchievementService"), mod("WeatherService"), mod("SpawnService"), mod("LeaderboardService"), mod("BaseService")
local EcoS = M.modulo(game:GetService("ReplicatedStorage").Shared.Economy)
local CfgS = M.modulo(game:GetService("ReplicatedStorage").Shared.Config)
local perfil = Datos.get(j)

-- una partida guardada con la versión 1 conserva todo
local viejo = { dinero = 5000, pendiente = 12, salto = 17, record = 830, rebirths = 2, espacios = 9, nivelBase = 2, capturas = 41,
	mochila = { Gato = 3, Mono = 1 }, colocados = { ["1"] = "Perro", ["9"] = "Rana" }, indice = { Perro = true, Gato = true, Mono = true, Rana = true }, ajustes = { sonido = false, efectos = true, camara = true } }
local mig = Datos.sanear(viejo)
for k, v in viejo do
	if type(v) == "table" then
		for a, b in v do
			ver("migración conserva " .. k .. "." .. a, mig[k][a] == b)
		end
	else
		ver("migración conserva " .. k, mig[k] == v, mig[k])
	end
end
ver("migración sin tutorial para veteranos", mig.tutorial == 4)
ver("jugador nuevo con tutorial", Datos.sanear(nil).tutorial == 0)
local ida = Datos.sanear(mig)
ver("sanear dos veces no cambia nada", ida.salto == 17 and ida.mochila.Gato == 3 and ida.estrellas == 0)
local malo = Datos.sanear({ estrellas = -5, titulo = "Hacker", titulos = { Hacker = true }, decor = { nave = true }, logros = "x", misiones = { dia = 1, lista = { { id = "nada", meta = 1, n = 9 } } }, mochila = { ["Perro#Golden"] = 2, ["Perro#Falsa"] = 3, ["Perro#"] = 1 } })
ver("descarta datos inventados", malo.estrellas == 0 and malo.titulo == "" and next(malo.titulos) == nil and next(malo.decor) == nil and #malo.misiones.lista == 0)
ver("acepta mutación válida y borra la falsa", malo.mochila["Perro#Golden"] == 2 and malo.mochila["Perro#Falsa"] == nil and malo.mochila["Perro#"] == nil)

-- mutaciones y fusión
ver("ingreso con mutación", EcoS.ingreso("Perro#Galaxy") == 20 and EcoS.ingreso("Perro") == 1)
local cuenta, total = {}, 200000
math.randomseed(3)
for _ = 1, total do
	local m = EcoS.mutar(math.random())
	if m then
		cuenta[m] = (cuenta[m] or 0) + 1
	end
end
for _, m in CfgS.Mutaciones do
	local real = (cuenta[m.id] or 0) / total * 100
	ver("probabilidad de " .. m.id, math.abs(real - m.prob) < m.prob * 0.35 + 0.01, real)
end
perfil.mochila = { Perro = 5 }
ver("fusiona", (pedir("fusionar", "Perro")) and perfil.mochila["Perro#Golden"] == 1 and perfil.mochila.Perro == 1 and perfil.fusiones == 1)
ver("no fusiona sin copias", not (pedir("fusionar", "Perro")))
perfil.mochila["Perro#Galaxy"] = 4
ver("Galaxy es el tope", not (pedir("fusionar", "Perro#Galaxy")) and perfil.mochila["Perro#Galaxy"] == 4)
ver("fusión con dato raro", not (pedir("fusionar", { 1 })))
perfil.mochila = {}

-- misiones
ver("tres misiones distintas", #perfil.misiones.lista == 3 and perfil.misiones.lista[1].id ~= perfil.misiones.lista[2].id and perfil.misiones.lista[2].id ~= perfil.misiones.lista[3].id)
local p2 = Datos.nuevo()
Mis.renovar(p2, 77, 20000)
local antes = p2.misiones.lista[1].id .. p2.misiones.lista[2].id
ver("no cambian el mismo día", Mis.renovar(p2, 77, 20000) == false and p2.misiones.lista[1].id .. p2.misiones.lista[2].id == antes)
ver("cambian al día siguiente", Mis.renovar(p2, 77, 20001) == true)
ver("misión sin terminar no paga", not (pedir("mision", 1)) or perfil.misiones.lista[1].n >= perfil.misiones.lista[1].meta)
local mm = perfil.misiones.lista[2]
Mis.avanzar(perfil, mm.id, 1e9)
local e0 = perfil.estrellas
ver("misión paga estrellas una vez", (pedir("mision", 2)) and perfil.estrellas > e0 and not (pedir("mision", 2)))
ver("índice de misión raro", not (pedir("mision", 1.5)) and not (pedir("mision", 99)) and not (pedir("mision", "a")))

-- logros, títulos y biomas
ver("logro sin meta no paga", not (pedir("logro", "cap3")))
perfil.capturas = 120
ver("logro paga y da título", (pedir("logro", "cap2")) and perfil.titulos.Cuidador == true and not (pedir("logro", "cap2")))
ver("no usa título ajeno", not (pedir("titulo", "Faraón")))
ver("usa su título", (pedir("titulo", "Cuidador")) and j:GetAttribute("Titulo") == "Cuidador")
ver("bioma incompleto no paga", not (pedir("bioma", 2)))
for _, a in EcoS.PorBioma[1] do
	perfil.indice[a.id] = true
end
ver("bioma completo paga una vez", (pedir("bioma", 1)) and perfil.titulos["Guardián de la Pradera"] and not (pedir("bioma", 1)))

-- decoraciones y niveles de la base
perfil.estrellas = 9
ver("sin estrellas no decora", not (pedir("decorar", "portal")))
ver("compra decoración", (pedir("decorar", "flores")) and perfil.estrellas == 1 and ws.Mundo.Base1:FindFirstChild("Decor_flores") ~= nil)
ver("la quita gratis", (pedir("decorar", "flores")) and perfil.estrellas == 1 and ws.Mundo.Base1:FindFirstChild("Decor_flores") == nil)
perfil.estrellas = 1000
for _, d in CfgS.Decoraciones do
	pedir("decorar", d.id)
	ver("decoración " .. d.id, perfil.decor[d.id] ~= nil)
end
for n = 1, 5 do
	perfil.nivelBase = n
	pedir("listo")
	ver("base nivel " .. n, ws.Mundo.Base1:FindFirstChild("Nivel" .. n) ~= nil and (n == 1 or ws.Mundo.Base1:FindFirstChild("Nivel" .. n - 1) == nil))
end
perfil.espacios = 24
pedir("listo")
ver("24 pedestales", ws.Mundo.Base1:FindFirstChild("Hueco24") ~= nil and ws.Mundo.Base1.Hueco24.Tapa:HasTag("Hueco"))
ver("cartel con dueño", ws.Mundo.Base1.Cartel.SurfaceGui.Nombre.Text == "Tester" and string.find(ws.Mundo.Base1.Cartel.SurfaceGui.Avatar.Image, "id=77") ~= nil)

-- clima
local base1 = mod("EconomyService").porSegundo(perfil)
for _, x in CfgS.Clima.tipos do
	Cli.poner(x)
	ver("clima " .. x.id, ws:GetAttribute("Clima") == x.id and math.abs(mod("EconomyService").porSegundo(perfil) - base1 * x.ingreso) < 1e-6)
end
Cli.poner(nil)
ver("clima termina", ws:GetAttribute("Clima") == nil and mod("EconomyService").porSegundo(perfil) == base1)

-- estampida y paseo
Ap.empezarEstampida(3)
M.avanzar(20)
local altos, bajos, fuera, movidos = 0, 0, 0, 0
for pz, sv in Ap.vivos do
	local a = EcoS.leer(pz:GetAttribute("Animal"))
	if a.bioma == 3 then
		if a.rareza >= 4 then
			altos += 1
		else
			bajos += 1
		end
	end
	if (pz.CFrame.Position - sv.centro).Magnitude > sv.radio + 1.6 then
		fuera += 1
	end
end
ver("estampida solo Epic o mejores", altos >= 8 and bajos == 0, altos .. "/" .. bajos)
Ap.estampida = 0
raiz.CFrame = CF.new(0, 30, 0)
local pos0 = {}
for pz in Ap.vivos do
	pos0[pz] = pz.CFrame.Position
end
M.avanzar(12)
for pz, sv in Ap.vivos do
	if pos0[pz] and (pz.CFrame.Position - pos0[pz]).Magnitude > 0.5 then
		movidos += 1
	end
	if (pz.CFrame.Position - sv.centro).Magnitude > sv.radio + 1.6 then
		fuera += 1
	end
end
ver("los animales pasean", movidos > 8, movidos)
ver("nadie sale de su zona", fuera == 0, fuera)
local uno, su
for pz, sv in Ap.vivos do
	if pz.CFrame.Position.Y < 10 then -- a más altura la vigilancia lo mandaría a su base
		uno, su = pz, sv
	end
end
raiz.CFrame = CF.new(uno.CFrame.Position + V3.new(4, 0, 0))
M.avanzar(1)
local quieto = uno.CFrame.Position
M.avanzar(2)
ver("se para si te acercas", (uno.CFrame.Position - quieto).Magnitude < 0.05)

-- cobro a distancia: solo dentro de la base
raiz.CFrame = CF.new(0, 4, 0)
ver("no cobra fuera de la base", not (pedir("cobrar")))
pedir("volver")
raiz.CFrame = Bas.de(j).cf * CF.new(0, 4, 0)
ver("cobra dentro de la base", (pedir("cobrar")))

-- clasificación
Cla.subir(j)
local v0 = Cla.leer("ingresos", Cla.codificar("ingresos", 5.4e17))
ver("codifica ingresos enormes", math.abs(v0 / 5.4e17 - 1) < 1e-4, v0)
Cla.publicar(game:GetService("ReplicatedStorage").Clasificacion)
local tab = serde.decode("json", game:GetService("ReplicatedStorage").Clasificacion.Value)
ver("clasificación con el jugador", tab.record[1].n == "Usuario77" and tab.indice[1].v >= 8)

-- tutorial de un jugador nuevo
perfil.tutorial = 0
local sv2 = nil
for pz, x in Ap.vivos do
	if pz.CFrame.Position.Y < 10 then
		sv2 = pz
	end
end
perfil.mochila = {}
raiz.CFrame = CF.new(sv2.CFrame.Position)
sv2.ProximityPrompt.Triggered:disparar(j)
ver("tutorial: atrapar", perfil.tutorial == 1, perfil.tutorial)
ver("marca la captura para la animación", sv2:GetAttribute("Capturado") == 77)
sv2.ProximityPrompt.Triggered:disparar(j)
raiz.CFrame = Bas.de(j).cf * CF.new(0, 4, 0)
perfil.pendiente = 50
M.avanzar(1)
ws.Mundo.Base1.Cobro.Touched:disparar(raiz)
ver("tutorial: cobrar", perfil.tutorial == 2, perfil.tutorial)
perfil.dinero = 100
pedir("salto", 1)
ver("tutorial: mejorar", perfil.tutorial == 3, perfil.tutorial)
raiz.CFrame = CF.new(0, 4, 0)
M.avanzar(0.6)
raiz.CFrame = CF.new(0, 16, 0)
M.avanzar(0.6)
ver("tutorial: saltar", perfil.tutorial == 4, perfil.tutorial)

-- vigilancia de altura
M.avanzar(21)
raiz.CFrame = CF.new(0, 900, 0)
M.avanzar(2)
ver("devuelve al que vuela", raiz.CFrame.Position.Y < 20, raiz.CFrame.Position.Y)
raiz.CFrame = CF.new(0, 20, 0)
M.avanzar(1)
ver("deja saltar dentro del límite", raiz.CFrame.Position.Y == 20)

-- ---- cliente
M.servidor = false
M.alCrearGui = PANTALLA
M.ejecutar(game:GetService("StarterPlayer").StarterPlayerScripts.Client)
M.avanzar(3)
ver("cliente dibuja animales", #ws.AnimalesLocales:GetChildren() > 5, #ws.AnimalesLocales:GetChildren())
local Jump
for _, m in game:GetService("StarterPlayer").StarterPlayerScripts.Client:GetChildren() do
	if m.Name == "JumpController" then
		Jump = m
	end
end
local gui = pg.Juego
ver("interfaz creada", gui ~= nil)
-- alturas: el salto calculado llega a cada bioma y nunca pide más de 1000
local cargar = require("./cargador")
local Config, Eco, HM = cargar("src/shared/Config.luau"), cargar("src/shared/Economy.luau"), cargar("src/shared/HeightMap.luau")
for b = 2, 8 do
	local techo = HM.aMundo(Eco.alturaDeNivel((b - 1) * 10)) + Config.Salto.margen
	local v = math.min(1000, math.sqrt(2 * 196.2 * techo))
	local llega = v * v / 392.4
	ver("nivel " .. (b - 1) * 10 .. " llega a " .. Config.Biomas[b].nombre, llega >= Config.Biomas[b].y + 5, llega)
	ver("nivel " .. (b - 1) * 10 - 1 .. " no llega", HM.aMundo(Eco.alturaDeNivel((b - 1) * 10 - 1)) + Config.Salto.margen < Config.Biomas[b].y)
end
local tope = HM.aMundo(Eco.alturaDeNivel(Config.Salto.nivelMax)) + Config.Salto.margen
ver("el nivel máximo cabe en JumpPower", math.sqrt(392.4 * tope) <= 1000, math.sqrt(392.4 * tope))
for h = 0, 120000, 777 do
	ver("altura ida y vuelta", math.abs(HM.aMarcador(HM.aMundo(h)) - h) < 0.01)
end
-- ingresos: siempre crecen de bioma en bioma; probabilidades suman 100
local anterior = 0
for b = 1, 8 do
	local suma = 0
	for r = 1, 8 do
		local a = Eco.PorBioma[b][r]
		ver("ingresos crecientes " .. a.id, Eco.ingreso(a.id) > anterior)
		anterior = Eco.ingreso(a.id)
		suma += Eco.peso(a.id)
	end
	ver("pesos suman 100", math.abs(suma - 100) < 1e-6, suma)
end

-- ---- salida para revisar a ojo
local salida = process.args[2]
if salida then
	local function col(x)
		return string.format("#%02x%02x%02x", math.round(x.R * 255), math.round(x.G * 255), math.round(x.B * 255))
	end
	local ps = {}
	local function sacar(raizI)
		for _, d in raizI:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 0.95 then
				local k = { d.CFrame:GetComponents() }
				for i, v in k do
					k[i] = math.round(v * 1000) / 1000
				end
				table.insert(ps, { s = { d.Size.X, d.Size.Y, d.Size.Z }, c = k, k = col(d.Color), n = d.Material == roblox.Enum.Material.Neon, y = d.Shape == roblox.Enum.PartType.Cylinder, b = d.Shape == roblox.Enum.PartType.Ball, t = d.Transparency })
			end
		end
	end
	sacar(ws.Mundo)
	sacar(ws.AnimalesLocales)
	fs.writeFile(salida .. "/mapa.json", serde.encode("json", ps))
	-- interfaz a HTML
	local function px(u, eje)
		return "calc(" .. u.Scale * 100 .. "% + " .. u.Offset .. "px)"
	end
	local function html(i)
		if not i:IsA("GuiObject") then
			return ""
		end
		if not i.Visible then
			return ""
		end
		local st = { "position:absolute", "box-sizing:border-box" }
		local padre = i.Parent
		local capa, hijos = padre:FindFirstChildWhichIsA("UIGridStyleLayout"), {}
		local esc = i:FindFirstChildOfClass("UIScale")
		if capa then
			st[1] = "position:relative;flex:none"
			if capa:IsA("UIGridLayout") then
				table.insert(st, "width:" .. px(capa.CellSize.X) .. ";height:" .. px(capa.CellSize.Y))
			end
			table.insert(st, "order:" .. i.LayoutOrder)
		else
			table.insert(st, "left:" .. px(i.Position.X) .. ";top:" .. px(i.Position.Y))
		end
		if not (capa and capa:IsA("UIGridLayout")) then
			table.insert(st, "width:" .. px(i.Size.X) .. ";" .. (if i.AutomaticSize == roblox.Enum.AutomaticSize.Y then "min-height:" else "height:") .. px(i.Size.Y))
		end
		local a = i.AnchorPoint
		table.insert(st, string.format("transform:translate(%g%%,%g%%) rotate(%gdeg) scale(%g);transform-origin:%g%% %g%%", -a.X * 100, -a.Y * 100, i.Rotation, if esc then esc.Scale else 1, if esc then a.X * 100 else 50, if esc then a.Y * 100 else 50))
		if i.BackgroundTransparency < 1 then
			table.insert(st, "background:" .. col(i.BackgroundColor3) .. string.format("%02x", math.round((1 - i.BackgroundTransparency) * 255)))
		end
		table.insert(st, "z-index:" .. i.ZIndex)
		local r = i:FindFirstChildOfClass("UICorner")
		if r then
			table.insert(st, "border-radius:" .. (if r.CornerRadius.Scale > 0 then "50%" else r.CornerRadius.Offset .. "px"))
		end
		local txt = ""
		for _, h in i:GetChildren() do
			if h.ClassName == "UIStroke" and h.Enabled then
				if i:IsA("TextLabel") then
					table.insert(st, "paint-order:stroke;-webkit-text-stroke:" .. h.Thickness * 2 .. "px " .. col(h.Color))
				else
					table.insert(st, "box-shadow:0 0 0 " .. h.Thickness .. "px " .. col(h.Color))
				end
			elseif h.ClassName == "UIGridLayout" then
				table.insert(st, "display:flex;flex-wrap:wrap;align-content:flex-start;gap:" .. h.CellPadding.Y.Offset .. "px")
			elseif h.ClassName == "UIListLayout" then
				table.insert(st, "display:flex;flex-direction:column;gap:" .. h.Padding.Offset .. "px;align-items:" .. (if h.HorizontalAlignment == roblox.Enum.HorizontalAlignment.Center then "center" else "flex-start"))
			elseif h.ClassName == "UIGradient" then
				local ks = h.Color.Keypoints
				local g = "linear-gradient(" .. col(ks[1].Value) .. "," .. col(ks[#ks].Value) .. ")"
				if i:IsA("TextLabel") then
					table.insert(st, "--g:" .. g)
				elseif i.BackgroundTransparency < 1 then
					table.insert(st, "background-image:" .. g .. ";background-blend-mode:multiply")
				end
			elseif h.ClassName == "UIPadding" then
				table.insert(st, "padding:4px 0 8px 4px")
			end
		end
		if i:IsA("ScrollingFrame") then
			table.insert(st, "overflow:hidden")
		end
		if i:IsA("TextLabel") and i.TextTransparency < 1 then
			local h = if i.TextXAlignment == roblox.Enum.TextXAlignment.Left then "left" elseif i.TextXAlignment == roblox.Enum.TextXAlignment.Right then "right" else "center"
			txt = "<span style='width:100%;text-align:" .. h .. "'>" .. string.gsub(i.Text, "\n", "<br>") .. "</span>"
			table.insert(st, "display:flex;align-items:" .. (if i.TextYAlignment == roblox.Enum.TextYAlignment.Top then "flex-start" else "center") .. ";font-size:" .. i.TextSize .. "px;line-height:1;color:" .. col(i.TextColor3))
		end
		if i:IsA("ViewportFrame") then
			local m = i:FindFirstChildOfClass("Model")
			txt = "<img data-id='" .. m.Name .. "' data-off='" .. tostring(i.Ambient.R == 0) .. "' style='width:100%;height:100%;object-fit:contain'>"
		end
		for _, h in i:GetChildren() do
			table.insert(hijos, html(h))
		end
		return "<div title='" .. i.Name .. "' style=\"" .. table.concat(st, ";") .. "\">" .. txt .. table.concat(hijos) .. "</div>"
	end
	local function foto(n)
		local h = {}
		for _, x in gui:GetChildren() do
			table.insert(h, html(x))
		end
		fs.writeFile(salida .. "/ui_" .. n .. ".html", table.concat(h))
	end
	-- estado vistoso para las capturas
	local ind, moch, col2 = {}, { Gato = 5, ["Tigre#Golden"] = 1, ["Fenec#Rainbow"] = 2, ["Perro#Galaxy"] = 1 }, {}
	for i, a in Eco.Lista do
		if i % 3 ~= 0 and a.bioma < 6 or a.bioma == 2 then
			ind[a.id] = true
		end
		if a.bioma == 5 then
			col2[tostring(a.rareza)] = a.id .. (if a.rareza == 3 then "#Diamond" else "")
		end
	end
	local remotos = game:GetService("ReplicatedStorage").Remotes
	M.servidor = false
	local iconos = {}
	for _, d in gui:GetDescendants() do
		if d.ClassName == "Model" and string.sub(d.Name, 1, 4) == "ico_" and not iconos[d.Name] then
			local l = {}
			for _, p in d:GetChildren() do
				table.insert(l, { s = { p.Size.X, p.Size.Y, p.Size.Z }, c = { p.CFrame:GetComponents() }, k = col(p.Color), n = p.Material == roblox.Enum.Material.Neon, y = p.Shape == roblox.Enum.PartType.Cylinder })
			end
			iconos[d.Name] = l
		end
	end
	fs.writeFile(salida .. "/iconos.json", serde.encode("json", iconos))
	j:SetAttribute("Dinero", 48230000000)
	j:SetAttribute("PorSegundo", 53100000)
	j:SetAttribute("Pendiente", 1240000000)
	j:SetAttribute("Record", 17400)
	raiz.CFrame = CF.new(0, 1150, 0)
	local est = { salto = 43, espacios = 12, nivelBase = 2, rebirths = 1, mochila = moch, colocados = col2, indice = ind, ajustes = { sonido = true, efectos = true, camara = false }, capturas = 90, multiplicador = 1.8,
		estrellas = 86, mutantes = 6, fusiones = 4, completadas = 7, tutorial = 4, record = 17400, logros = { cap1 = true, alt1 = true }, titulos = { Tocanubes = true, ["Rey de la Jungla"] = true, Cuidador = true }, titulo = "Tocanubes", biomas = {}, decor = { flores = true, faroles = false, fuente = true },
		misiones = { dia = 1, lista = { { id = "capturar", meta = 25, n = 25, reclamada = false }, { id = "subir", meta = 20000, n = 8450, reclamada = false }, { id = "fusion", meta = 2, n = 2, reclamada = true } } } }
	remotos.Estado.OnClientEvent:disparar(est)
	ws:SetAttribute("Clima", "estrellas")
	ws:SetAttribute("ClimaFin", 1000 + M.reloj + 73)
	M.avanzar(1.5)
	game:GetService("ReplicatedStorage").Clasificacion.Value = serde.encode("json", { record = { { n = "LunaSalta", v = 104200 }, { n = "MaxCube", v = 88120 }, { n = "Tester", v = 17400 } }, ingresos = { { n = "MaxCube", v = 9.1e13 }, { n = "LunaSalta", v = 4.4e12 }, { n = "Tester", v = 5.3e7 } }, indice = { { n = "LunaSalta", v = 61 }, { n = "MaxCube", v = 52 }, { n = "Tester", v = 29 } } })
	game:GetService("ReplicatedStorage").Clasificacion:GetPropertyChangedSignal("Value"):disparar()
	j:SetAttribute("Dinero", 48230000000)
	M.avanzar(0.3)
	remotos.Aviso.OnClientEvent:disparar("¡Apareció Quimera Suprema (Divine) en Dimensión Secreta!", "raro")
	foto("hud")
	for _, n in { "Animales", "Indice", "Tienda", "Renacer", "Ajustes", "Misiones", "Logros", "Ranking", "Base" } do
		M.acciones["Panel" .. n](nil, roblox.Enum.UserInputState.Begin)
		foto(n)
		M.acciones["Panel" .. n](nil, roblox.Enum.UserInputState.Begin)
	end
	gui.AbsoluteSize = roblox.Vector2.new(844, 390)
	ws.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):disparar()
	foto("movil")
	M.acciones.PanelAnimales(nil, roblox.Enum.UserInputState.Begin)
	foto("movil2")
	M.acciones.PanelAnimales(nil, roblox.Enum.UserInputState.Begin)
	gui.AbsoluteSize = roblox.Vector2.new(1280, 720)
	ws.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):disparar()
	-- desfile: mutaciones, modelo simple, caminando y parpadeando
	local B = M.modulo(game:GetService("ReplicatedStorage").Shared.AnimalBuilder)
	local f = I.new("Folder")
	f.Parent = ws
	for i, x in { "Tigre", "Tigre#Golden", "Tigre#Diamond", "Tigre#Rainbow", "Tigre#Galaxy", "Tigre", "Perro", "Conejo" } do
		local v = B.crear(x, 1, false, i == 6)
		v.origen = CF.new((i - 4.5) * 8, 0, 0)
		v.andando = if i == 7 then 1 else 0
		v.atento = if i == 8 then 1 else 0
		v.modelo.Parent = f
		-- lune no simula soldaduras: se colocan las piezas a mano según su raíz
		local ps, cs = {}, {}
		B.animar(v, 3.2, ps, cs)
		if i == 8 then
			v.desfase = 0
			B.parpadear(v, 0.05)
		end
		for k, r in ps do
			local d = cs[k] * r.CFrame:Inverse()
			for _, q in v.modelo:GetChildren() do
				local w = q:FindFirstChildOfClass("WeldConstraint")
				if w and w.Part0 == r then
					q.CFrame = d * q.CFrame
				end
			end
		end
		if i == 6 or i == 1 then
			print("piezas de " .. x .. (if i == 6 then " simple" else "") .. ":", #v.modelo:GetChildren() - #v.raices)
		end
	end
	ps = {}
	sacar(f)
	fs.writeFile(salida .. "/desfile.json", serde.encode("json", ps))
	est.tutorial = 0
	est.salto = 0
	remotos.Estado.OnClientEvent:disparar(est)
	remotos.Efecto.OnClientEvent:disparar("captura", "Fenix#Golden", true)
	foto("nuevo")
end
-- salida del jugador: guarda y suelta el bloqueo
M.servidor = true
P.PlayerRemoving:disparar(j)
local g = M.almacen["perfil_v1_77"]
ver("guarda al salir", g and g.perfil.rebirths == 1 and g.servidor == nil and g.perfil.titulo == "Cuidador")
ver("base liberada", ws.Mundo.Base1.Cartel.SurfaceGui.Nombre.Text == "Base libre" and ws.Mundo.Base1:FindFirstChild("Decor_fuente") == nil)
for i, x in M.errores do
	if i <= 6 then
		print("ERROR:", x)
	end
end
ver("sin errores en los scripts", #M.errores == 0, #M.errores)
print(bien .. " pruebas bien, " .. mal .. " mal")
process.exit(if mal > 0 then 1 else 0)
