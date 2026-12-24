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
ver("mapa con piezas razonables", piezas > 1500 and piezas < 9000, piezas)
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
ver("cerca captura", ultimo().indice[id] == true)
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
				table.insert(ps, { s = { d.Size.X, d.Size.Y, d.Size.Z }, c = k, k = col(d.Color), n = d.Material == roblox.Enum.Material.Neon, y = d.Shape == roblox.Enum.PartType.Cylinder, t = d.Transparency })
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
			elseif h.ClassName == "UIPadding" then
				table.insert(st, "padding:4px 0 8px 4px")
			end
		end
		if i:IsA("ScrollingFrame") then
			table.insert(st, "overflow:hidden")
		end
		if i:IsA("TextLabel") and i.TextTransparency < 1 then
			local h = if i.TextXAlignment == roblox.Enum.TextXAlignment.Left then "left" else "center"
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
	local ind, moch, col2 = {}, { Gato = 3, Tigre = 1, Fenec = 2 }, {}
	for i, a in Eco.Lista do
		if i % 3 ~= 0 and a.bioma < 6 or a.bioma == 2 then
			ind[a.id] = true
		end
		if a.bioma == 5 then
			col2[tostring(a.rareza)] = a.id
		end
	end
	local remotos = game:GetService("ReplicatedStorage").Remotes
	j:SetAttribute("Dinero", 48230000000)
	j:SetAttribute("PorSegundo", 53100000)
	j:SetAttribute("Pendiente", 1240000000)
	raiz.CFrame = CF.new(0, 1150, 0)
	hum.FloorMaterial = roblox.Enum.Material.Plastic
	remotos.Estado.OnClientEvent:disparar({ salto = 43, espacios = 12, nivelBase = 2, rebirths = 1, mochila = moch, colocados = col2, indice = ind, ajustes = { sonido = true, efectos = true, camara = false }, capturas = 90, multiplicador = 1.8 })
	M.servidor = true
	M.avanzar(0.1)
	remotos.Aviso.OnClientEvent:disparar("¡Apareció Quimera Suprema (Divine) en Dimensión Secreta!", "raro")
	foto("hud")
	for _, n in { "Animales", "Indice", "Tienda", "Renacer", "Ajustes" } do
		M.acciones["Panel" .. n](nil, roblox.Enum.UserInputState.Begin)
		foto(n)
		M.acciones["Panel" .. n](nil, roblox.Enum.UserInputState.Begin)
	end
	remotos.Efecto.OnClientEvent:disparar("captura", "Fenix", true)
	foto("nuevo")
end
-- salida del jugador: guarda y suelta el bloqueo
M.servidor = true
P.PlayerRemoving:disparar(j)
local g = M.almacen["perfil_v1_77"]
ver("guarda al salir", g and g.perfil.rebirths == 1 and g.servidor == nil)
for i, x in M.errores do
	if i <= 6 then
		print("ERROR:", x)
	end
end
ver("sin errores en los scripts", #M.errores == 0, #M.errores)
print(bien .. " pruebas bien, " .. mal .. " mal")
process.exit(if mal > 0 then 1 else 0)
