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

-- ---- sistemas de la versión 3
M.servidor = true
do
	local D3, Inv, Cos, Ev = mod("DataService"), mod("InventoryService"), mod("CosmeticService"), mod("EventService")
	local E3 = M.modulo(game:GetService("ReplicatedStorage").Shared.Economy)
	-- una partida de la versión 2 carga entera y recibe los valores nuevos por defecto
	local v2 = D3.sanear({ dinero = 500, salto = 12, capturas = 9, estrellas = 33, mochila = { Gato = 3 }, colocados = { ["1"] = "Perro#Golden" }, indice = { Perro = true }, titulos = { Cuidador = true }, titulo = "Cuidador", decor = { fuente = true }, ajustes = { sonido = false, efectos = true, camara = true } })
	ver("v2 conserva dinero, estrellas y animales", v2.dinero == 500 and v2.estrellas == 33 and v2.mochila.Gato == 3 and v2.colocados["1"] == "Perro#Golden" and v2.titulo == "Cuidador" and v2.decor.fuente and v2.ajustes.sonido == false)
	ver("v2 recibe lo nuevo", v2.ajustes.cine == true and v2.puesto.estela == "clasica" and v2.puesto.skin == "nivel" and v2.mascota == "" and v2.calidad == "auto" and next(v2.favoritos) == nil)
	local sucio = D3.sanear({ favoritos = { Gato = true, Falso = true }, reservas = { ["Gato#Golden"] = true, x = 4 }, cosmeticos = { ["estela:fuego"] = true, ["estela:gratis"] = true, basura = true }, puesto = { estela = "galaxia", skin = "lava" }, mascota = "Nadie", calidad = "ultra" })
	ver("limpia datos nuevos falsos", sucio.favoritos.Gato and not sucio.favoritos.Falso and sucio.reservas["Gato#Golden"] and not sucio.reservas.x and sucio.cosmeticos["estela:fuego"] and not sucio.cosmeticos["estela:gratis"] and not sucio.cosmeticos.basura)
	ver("no deja puesto lo que no es suyo", sucio.puesto.estela == "clasica" and sucio.puesto.skin == "nivel" and sucio.mascota == "" and sucio.calidad == "auto")
	local vuelta = D3.sanear(D3.sanear({ cosmeticos = { ["skin:lava"] = true }, puesto = { skin = "lava" }, mascota = "Gato", calidad = "baja", eventos = 4 }))
	ver("lo nuevo sobrevive a guardar y cargar", vuelta.puesto.skin == "lava" and vuelta.mascota == "Gato" and vuelta.calidad == "baja" and vuelta.eventos == 4)

	-- vender repetidos: protege favoritos, reservados, mutaciones y grupos de fusión
	local q = D3.nuevo()
	q.mochila = { Perro = 3, Gato = 4, Conejo = 6, Oveja = 5, Vaca = 2, ["Perro#Golden"] = 3 }
	q.colocados = { ["1"] = "Vaca" }
	q.favoritos.Perro = true
	q.reservas.Conejo = true
	local venta, n, total, fus = E3.repetidos(q)
	ver("no vende favoritos", venta.Perro == nil)
	ver("no vende reservados", venta.Conejo == nil)
	ver("deja uno de cada uno", venta.Gato == 3 and venta.Oveja == 4 and venta["Perro#Golden"] == 2)
	ver("avisa de lo que se podría fusionar", fus == 2, fus)
	ver("vende lo que ya está en la base", venta.Vaca == 2)
	local antes = q.dinero
	local n2, total2 = Inv.venderRepetidos(q)
	ver("la vista previa coincide con la venta", n == n2 and total == total2 and q.dinero == antes + total, total)
	ver("tras vender quedan los protegidos", q.mochila.Perro == 3 and q.mochila.Conejo == 6 and q.mochila.Gato == 1 and q.mochila.Oveja == 1 and q.mochila.Vaca == nil)
	ver("favorito no se vende suelto", Inv.vender(q, "Perro") == 0 and q.mochila.Perro == 3)
	q.mochila.Perro = 4
	ver("favorito no se fusiona", not (Inv.fusionar(q, "Perro")) and q.mochila.Perro == 4)
	ver("reservado sí se fusiona", (Inv.fusionar(q, "Conejo")) and q.mochila.Conejo == 2 and q.mochila["Conejo#Golden"] == 1)

	-- cosméticos: se pagan una vez, los de evento no se compran
	q.estrellas = 20
	ver("compra estela", (Cos.usar(q, "estela", "fuego")) and q.estrellas == 5 and q.puesto.estela == "fuego")
	ver("volver a ponerla es gratis", (Cos.usar(q, "estela", "clasica")) and (Cos.usar(q, "estela", "fuego")) and q.estrellas == 5)
	ver("sin estrellas no compra", not (Cos.usar(q, "skin", "galaxia")) and q.estrellas == 5 and q.puesto.skin == "nivel")
	q.estrellas = 999
	ver("lo de evento no se compra", not (Cos.usar(q, "estela", "aurora")) and q.estrellas == 999)
	ver("evento regala una sola vez", Cos.regalar(q, "aurora") == "Aurora" and Cos.regalar(q, "aurora") == nil and (Cos.usar(q, "estela", "aurora")))
	ver("cosmético inventado", not (Cos.usar(q, "estela", "zzz")) and not (Cos.usar(q, "zzz", "fuego")) and not (Cos.usar(q, 4, {})))
	ver("acompañante propio", (Cos.mascota(q, "Gato")) and q.mascota == "Gato")
	ver("acompañante ajeno no", not (Cos.mascota(q, "Quimera")) and q.mascota == "Gato")
	q.mochila.Gato = nil
	Cos.revisar(q)
	ver("si ya no lo tienes deja de seguirte", q.mascota == "")
	-- cada evento tiene recompensa propia
	local premios = {}
	for _, l in E3.Cosmetico do
		for _, x in l do
			if x.evento then
				premios[x.evento] = true
			end
		end
	end
	for _, x in Ev.porId do
		ver("premio propio de " .. x.id, premios[x.id])
	end

	-- acciones por el remoto
	ver("marca favorito", (pedir("favorito", "Conejo")) and ultimo().favoritos.Conejo)
	ver("rechaza favorito raro", not (pedir("favorito", { 1 })) and not (pedir("reservar", "Falso")))
	ver("rechaza cosmético raro", not (pedir("cosmetico", "fuego")) and not (pedir("cosmetico", {})) and not (pedir("mascota", 7)))
	ver("calidad", (pedir("calidad", "baja")) and ultimo().calidad == "baja" and not (pedir("calidad", "ultra")) and (pedir("calidad", "auto")))
	pedir("favorito", "Conejo")
	local yo = D3.get(j)
	yo.cosmeticos["skin:lava"] = true
	ver("cambia la skin de la base", (pedir("cosmetico", { tipo = "skin", id = "lava" })) and ws.Mundo.Base1:GetAttribute("Aspecto") == yo.nivelBase .. "lava", ws.Mundo.Base1:GetAttribute("Aspecto"))
	pedir("cosmetico", { tipo = "skin", id = "nivel" })

	-- los cinco eventos, de principio a fin
	for id, x in Ev.porId do
		local est0, ev0 = yo.estrellas, yo.eventos
		Ev.empezar(id)
		ver(id .. " empieza", ws:GetAttribute("Evento") == id and ws:GetAttribute("EventoMeta") == x.meta)
		for k = 1, 60 do
			Ev.paso()
			M.avanzar(0.55, 0.55)
			local p = ws.Evento:GetChildren()[1]
			if id == "eclipse" then
				mod("AnimalService").alCapturar(j, "Perro")
			elseif p then
				raiz.CFrame = p.CFrame
				if p:FindFirstChild("ProximityPrompt") then
					if k == 1 then
						raiz.CFrame = p.CFrame + V3.new(0, 0, 300)
						p.ProximityPrompt.Triggered:disparar(j)
						ver(id .. " de lejos no cuenta", ws:GetAttribute("EventoN") == 0)
						raiz.CFrame = p.CFrame
					end
					p.ProximityPrompt.Triggered:disparar(j)
				else
					p.Touched:disparar(raiz)
				end
			end
			if ws:GetAttribute("EventoN") >= x.meta then
				break
			end
		end
		ver(id .. " llega a la meta", ws:GetAttribute("EventoN") == x.meta, ws:GetAttribute("EventoN"))
		ver(id .. " paga su premio", Ev.terminar() and yo.estrellas == est0 + x.estrellas and yo.eventos == ev0 + 1)
		ver(id .. " limpia", ws:GetAttribute("Evento") == nil and #ws.Evento:GetChildren() == 0)
	end
	local tiene = 0
	for k in yo.cosmeticos do
		tiene += 1
	end
	ver("cinco cosméticos de evento", tiene == 6, tiene)
	Ev.empezar("cristales")
	Ev.sumar(j, 2)
	local e1 = yo.estrellas
	ver("sin meta no hay premio", not Ev.terminar() and yo.estrellas == e1)
	Ev.empezar("cristales")
	Ev.sumar(j, 1)
	-- otro jugador termina el evento: aportar menos del mínimo no cobra
	for _ = 1, 20 do
		Ev.sumar(j, 0)
	end
	Ev.terminar()
	ver("aportar poco no cobra", yo.estrellas == e1)

	-- gestos: los 64 animales tienen el suyo, distinto y con partes que existen
	local Gest = M.modulo(game:GetService("ReplicatedStorage").Shared.Gestos)
	local B3 = M.modulo(game:GetService("ReplicatedStorage").Shared.AnimalBuilder)
	local vistos, malos, total64 = {}, {}, 0
	for _, a in E3.Lista do
		local g = Gest[a.id]
		local f = g and table.concat(g, ";")
		if not g or vistos[f] then
			table.insert(malos, a.id)
		else
			vistos[f] = true
			total64 += 1
		end
		local v = B3.crear(a.id, 1)
		local grupos = {}
		for _, r in v.raices do
			grupos[r.Name] = true
		end
		for k in B3.gestos[a.id] do
			if not grupos[k] then
				table.insert(malos, a.id .. "." .. k)
			end
		end
		v.modelo:Destroy()
	end
	ver("64 gestos propios y válidos", total64 == 64 and #malos == 0, table.concat(malos, " "))
end

-- ---- cliente
M.servidor = false
M.soldar = process.args[2] ~= nil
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
cam.CFrame = CF.new(150, 10, 60)
M.avanzar(1)
local alta = #ws.SuperficieLocal:GetChildren()
ver("genera studs y hierba cerca", alta > 40, #ws.SuperficieLocal:GetChildren())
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
	local est = { salto = 43, espacios = 12, nivelBase = 2, rebirths = 1, mochila = moch, colocados = col2, indice = ind, ajustes = { sonido = true, efectos = true, camara = false, cine = true }, capturas = 90, multiplicador = 1.8,
		favoritos = { Fenix = true, ["Perro#Galaxy"] = true }, reservas = { ["Tigre#Golden"] = true }, cosmeticos = { ["estela:fuego"] = true }, puesto = { estela = "fuego", aterrizaje = "onda", skin = "nivel" }, mascota = "Gato", calidad = "auto", eventos = 1,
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
	for _, n in { "Animales", "Indice", "Tienda", "Renacer", "Ajustes", "Misiones", "Logros", "Ranking", "Base", "Estilo" } do
		M.acciones["Panel" .. n](nil, roblox.Enum.UserInputState.Begin)
		foto(n)
		M.acciones["Panel" .. n](nil, roblox.Enum.UserInputState.Begin)
	end
	local function pulsar(texto, donde)
		for _, d in (donde or gui):GetDescendants() do
			if d.ClassName == "TextButton" and d:FindFirstChild("Cara") and d.Cara.Texto.Text == texto then
				d.Activated:disparar()
				return true
			end
		end
		print("no encuentro el botón", texto)
		return false
	end
	local function tecla(n)
		M.acciones["Panel" .. n](nil, roblox.Enum.UserInputState.Begin)
	end
	tecla("Animales")
	pulsar("Fusionar a Golden")
	foto("fusion")
	tecla("Animales")
	tecla("Animales")
	pulsar("Rareza: todas")
	foto("filtro")
	pulsar("Epic")
	foto("filtrado")
	pulsar("Rareza: Epic")
	pulsar("Todas")
	pulsar("Vender repetidos")
	foto("vender")
	tecla("Animales")
	tecla("Estilo")
	for _, x in { "Aterrizaje", "Base", "Títulos", "Acompañante" } do
		pulsar(x, gui.Estilo)
		foto("estilo_" .. string.sub(x, 1, 1))
	end
	tecla("Estilo")
	ws:SetAttribute("EventoN", 5)
	ws:SetAttribute("EventoMeta", 14)
	ws:SetAttribute("EventoFin", 1000 + M.reloj + 80)
	ws:SetAttribute("Evento", "eclipse")
	M.avanzar(0.3)
	foto("evento")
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
	-- escenas de eventos con todo lo que dibuja el cliente
	ws:SetAttribute("Evento", nil)
	M.servidor = true
	local Ev = mod("EventService")
	raiz.CFrame = CF.new(20, 3, -40)
	j:SetAttribute("Mascota", "Perro")
	for _, id in { "gigantes", "meteoritos", "cristales", "aurora", "eclipse" } do
		M.servidor = true
		Ev.empezar(id)
		for _ = 1, 8 do
			Ev.paso()
		end
		M.servidor = false
		cam.CFrame = CF.new(20, 14, -60)
		ws:GetAttributeChangedSignal("Evento"):disparar()
		M.avanzar(3)
		ps = {}
		sacar(ws.Mundo)
		for _, n in { "EventoLocal", "Acompanantes", "SuperficieLocal" } do
			sacar(ws[n])
		end
		local g = ws.Evento:FindFirstChild("Gigante")
		fs.writeFile(salida .. "/esc_" .. id .. ".json", serde.encode("json", { p = ps, g = g and { g.CFrame.Position.X, g.CFrame.Position.Z } or nil }))
		local dibujados = #ws.EventoLocal:GetChildren()
		M.servidor = true
		Ev.terminar()
		M.servidor = false
		ws:GetAttributeChangedSignal("Evento"):disparar()
		M.avanzar(1)
		local quedan = 0
		for _, x in ws.EventoLocal:GetChildren() do
			quedan += if x:IsA("Model") then 1 else 0
		end
		ver(id .. ": el cliente lo dibuja y luego lo limpia", dibujados > 0 and quedan == 0, dibujados .. "/" .. quedan)
	end
	est.tutorial = 0
	est.salto = 0
	remotos.Estado.OnClientEvent:disparar(est)
	remotos.Efecto.OnClientEvent:disparar("captura", "Fenix#Golden", true)
	foto("nuevo")
end
-- presentación de un animal raro: la cámara se va y vuelve, y el mundo no cambia de bioma
do
	M.servidor = false
	local Cal
	for _, m in game:GetService("StarterPlayer").StarterPlayerScripts.Client:GetChildren() do
		if m.Name == "Calidad" then
			Cal = M.modulo(m)
		end
	end
	M.avanzar(5)
	local sitio = CF.new(30, 20, 40)
	cam.CFrame = sitio
	game:GetService("ReplicatedStorage").Remotes.Efecto.OnClientEvent:disparar("captura", "Fenix#Golden", true)
	M.avanzar(1.6)
	ver("presentación en curso", gui:FindFirstChild("Cine") ~= nil and not gui.HUD.Visible and cam.CFrame.Position.Y > 5000 and Cal.ojo().Y == 20)
	if salida then
		local ps = {}
		for _, m in ws:GetChildren() do
			if m.ClassName == "Model" and m:FindFirstChildOfClass("Model") and m.Name ~= "Tester" then
				for _, d in m:GetDescendants() do
					if d:IsA("BasePart") and d.Transparency < 0.95 then
						table.insert(ps, { s = { d.Size.X, d.Size.Y, d.Size.Z }, c = { d.CFrame:GetComponents() }, k = "#" .. d.Color:ToHex(), n = d.Material == roblox.Enum.Material.Neon, y = d.Shape == roblox.Enum.PartType.Cylinder, b = false, t = d.Transparency })
					end
				end
			end
		end
		fs.writeFile(salida .. "/esc_cine.json", serde.encode("json", { p = ps, cam = { cam.CFrame:GetComponents() } }))
	end
	M.avanzar(3)
	ver("la presentación termina y devuelve la cámara", gui:FindFirstChild("Cine") == nil and gui.HUD.Visible and cam.CFrame == sitio and Cal.fijo == nil)
	game:GetService("ReplicatedStorage").Remotes.Efecto.OnClientEvent:disparar("captura", "Perro", true)
	M.avanzar(0.2)
	ver("un animal común no corta el juego", gui:FindFirstChild("Cine") == nil and gui:FindFirstChild("Nuevo") ~= nil)
	-- calidad gráfica
	Cal.poner("baja")
	M.avanzar(1)
	local usados = 0
	for _, p in ws.SuperficieLocal:GetChildren() do
		usados += if p.CFrame.Position.Y > -1000 then 1 else 0
	end
	ver("en baja no hay studs ni hierba", usados == 0 and not game:GetService("Lighting").GlobalShadows, usados)
	Cal.poner("alta")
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
