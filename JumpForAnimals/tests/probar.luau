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
raiz.Anchored = false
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
	ver("lo del álbum no se compra", not (Cos.usar(q, "estela", "leyenda")))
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
			if id == "eclipse" or (id == "expedicion" and Ev.fase() == 2) then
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
	ver("un cosmético por evento", tiene == 8, tiene)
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

-- ---- versión 4
local Ex, Ch, Bu, BS
local j2
do
	M.servidor = true
	Ex, Ch, Bu, BS = mod("ExplorationService"), mod("ChallengeService"), mod("BuildService"), mod("BiomeService")
	local D, Inv, Ev, Js, Ap4 = mod("DataService"), mod("InventoryService"), mod("EventService"), mod("JumpService"), mod("SpawnService")
	local RSh = game:GetService("ReplicatedStorage").Shared
	local E4, Conf, Mu, Con, Fi = M.modulo(RSh.Economy), M.modulo(RSh.Config), M.modulo(RSh.Muebles), M.modulo(RSh.Conducta), M.modulo(RSh.Fichas)
	local G = 196.2
	-- segundo jugador
	j2 = I.new("Player")
	j2.Name, j2.UserId, j2.DisplayName = "Luna", 88, "Luna"
	local c2 = I.new("Model")
	c2.Name = "Luna"
	local r2 = I.new("Part")
	r2.Name = "HumanoidRootPart"
	r2.AssemblyLinearVelocity = V3.new()
	r2.Parent = c2
	c2.Parent = ws
	j2.Character = c2
	j2.Parent = P
	P.PlayerAdded:disparar(j2)
	M.avanzar(0.5)
	local p1, p2 = D.get(j), D.get(j2)
	ver("entra un segundo jugador con su propia base", p2 ~= nil and j2:GetAttribute("Base") == 2 and j:GetAttribute("Base") == 1)
	local function como(quien, ...)
		M.jugador = quien
		local a, b = pedir(...)
		M.jugador = j
		return a, b
	end

	-- ---------- biomas e islas alcanzables
	-- tiempo de vuelo de un salto que sube h y vuelve a caer en una isla a altura d; en el aire se avanza a 52
	local function alcance(sube, cae)
		return 52 * (math.sqrt(2 * sube / G) + math.min(math.sqrt(2 * cae / G), cae / 100 + 0.6))
	end
	for b = 1, 7 do
		local de, a = BS.Centros[b], BS.Centros[b + 1]
		local h = Conf.Biomas[b + 1].y - Conf.Biomas[b].y + 12
		local lejos = V3.new(a.X - de.X, 0, a.Z - de.Z).Magnitude - Conf.Biomas[b + 1].radio * 0.7
		ver("de " .. Conf.Biomas[b].nombre .. " a " .. Conf.Biomas[b + 1].nombre .. " en un salto", alcance(h, 12) > lejos and math.sqrt(2 * G * h) <= 1000)
	end
	local lejanas = {}
	for _, x in Ex.sitios do
		-- con la potencia que ya llega al siguiente bioma, saltando desde el borde del suyo
		local c0 = BS.Centros[x.b]
		local h = x.pos.Y - Conf.Biomas[x.b].y
		local borde = if x.b == 1 then 190 else Conf.Biomas[x.b].radio * 0.7
		local d = V3.new(x.pos.X - c0.X, 0, x.pos.Z - c0.Z).Magnitude - borde - x.r
		local total = (if Conf.Biomas[x.b + 1] then Conf.Biomas[x.b + 1].y - Conf.Biomas[x.b].y else 165) + 12
		if d > alcance(total, total - h) then
			table.insert(lejanas, string.format("b%d y%.0f d%.0f", x.b, x.pos.Y, d))
		end
	end
	ver("todas las islas se alcanzan saltando", #lejanas == 0, #lejanas .. "/" .. #Ex.sitios .. " " .. table.concat(lejanas, "; ", 1, math.min(4, #lejanas)))
	-- parkour, camino secreto y torre: cada paso cabe en un salto corto a 28 studs/s
	local corto = Conf.Salto.corto
	local v0 = math.sqrt(2 * G * corto)
	local function pasoCorto(de, a, medio)
		local sube = a.Y - de.Y
		if sube > corto - 1 then
			return false
		end
		local t = (v0 + math.sqrt(v0 * v0 - 2 * G * sube)) / G
		return V3.new(a.X - de.X, 0, a.Z - de.Z).Magnitude - medio < 28 * t * 0.9
	end
	local malos = 0
	for _, k in Ex.parkours do
		for i = 2, 7 do
			malos += if pasoCorto(k.placas[i - 1], k.placas[i], 4.4) then 0 else 1
		end
		malos += if pasoCorto(k.placas[7], k.cofre, 7) then 0 else 1
	end
	ver("los 7 parkour se pueden terminar", #Ex.parkours == 7 and malos == 0, malos)
	malos = 0
	for i = 2, #Ch.placas do
		malos += if pasoCorto(Ch.placas[i - 1], Ch.placas[i], 5) then 0 else 1
	end
	ver("la torre se puede subir entera", #Ch.placas == Conf.Torre.pisos and malos == 0 and pasoCorto(Ch.salida - V3.new(0, 3, 0), Ch.placas[1], 5), malos)
	ver("cinco anillos por tramo", #Ex.anillos == 35)
	ver("cuarenta coleccionables", #Ex.tesoros == 40)
	-- la exploración no tapa la subida: nada sólido que no se atraviese al saltar
	local tapa = 0
	for _, d in ws.Mundo:GetDescendants() do
		if d:IsA("BasePart") and d.CanCollide and d.CFrame.Position.Y > 45 and d.CollisionGroup ~= "Isla" then
			tapa += 1
		end
	end
	ver("todo lo que hay en el aire se atraviesa al subir", tapa == 0, tapa)
	-- islas nuevas separadas entre sí
	local choca = 0
	for a = 1, #Ex.sitios do
		for b = a + 1, #Ex.sitios do
			local x, y = Ex.sitios[a], Ex.sitios[b]
			if (x.pos - y.pos).Magnitude < (x.r + y.r) * 0.95 then
				choca += 1
			end
		end
	end
	ver("ninguna isla se mete en otra", choca == 0, choca)

	-- ---------- animales fuera de los objetos: se muestrean apariciones y paseos en los 88 puntos
	local dentro, camino, peor, pr = 0, 0, 1e9, 0
	local azar4 = 0
	for _ = 1, 3 do
		for _, punto in BS.Puntos do
			local pz = Ap4.aparecer(punto)
			local sv = Ap4.vivos[pz]
			local h = BS.hueco(punto, pz.CFrame.Position - V3.new(0, 2, 0))
			pr += 1
			peor = math.min(peor, h - sv.ancho * 0.36)
			if h < math.min(sv.ancho * 0.36, 1.2) then
				dentro += 1
			end
			Ap4.vivos[pz] = nil
			pz:Destroy()
		end
	end
	ver("ningún animal aparece dentro de un objeto", dentro == 0, dentro .. "/" .. pr .. " peor hueco " .. peor)
	raiz.CFrame, r2.CFrame = CF.new(0, 30, 0), CF.new(0, 40, 0)
	for _ = 1, 60 do
		M.avanzar(0.5, 0.25)
		for pz, sv in Ap4.vivos do
			azar4 += 1
			if BS.hueco(sv.punto, pz.CFrame.Position - V3.new(0, 2, 0)) < 0.4 then
				camino += 1
			end
		end
	end
	ver("ningún animal camina a través de un objeto", camino == 0 and azar4 > 3000, camino .. "/" .. azar4)

	-- ---------- conductas
	local raras, tipos = {}, {}
	for _, a in E4.Lista do
		local t = Fi[a.id].conducta
		tipos[t] = true
		for _, u in { 0, 1 } do
			local q = Con.pose(a.id, u, 6)
			local giro = (q.cabeceo + 0.001) % (math.pi * 2)
			if math.abs(q.x) + math.abs(q.y) + math.abs(q.z) > 0.05 or giro > 0.02 or q.visible < 0.99 or q.dormido then
				table.insert(raras, a.id .. u)
			end
		end
		for i = 0, 60 do
			local q = Con.pose(a.id, i / 60, 6)
			if math.abs(q.x) > 9 or math.abs(q.z) > 9 or q.y > 8 or q.y < -4 then
				table.insert(raras, a.id .. "!")
				break
			end
		end
	end
	ver("cada conducta empieza y acaba en reposo sin alejarse", #raras == 0, table.concat(raras, " "))
	ver("nueve conductas distintas", E4.contar(tipos) == 9, E4.contar(tipos))
	ver("conejo brinca, perro persigue, gato duerme", Fi.Conejo.conducta == "brinco" and Fi.Perro.conducta == "mariposa" and Con.pose("Gato", 0.6, 5).dormido and Con.pose("Aguila", 0.5, 5).y > 3)

	-- ---------- exploración con un jugador
	p1.salto, p1.perfectos, p1.record = 78, 0, 100000
	p1.vistos = 1
	Js.publicar(j, p1)
	local function mover(q)
		raiz.CFrame = CF.new(q)
		Ex.seguir(j, q)
	end
	local function lento(q) -- quieto en un sitio
		mover(q)
		mover(q)
	end
	local e0 = p1.estrellas
	Ex.olvidar(j)
	local an = Ex.anillos[1]
	lento(an.pos - V3.new(0, 25, 0))
	local d0 = p1.dinero
	mover(an.pos + V3.new(2, 45, 1)) -- cruza a 700 studs por segundo
	ver("cruzar un anillo muy rápido cuenta", p1.dinero > d0)
	d0 = p1.dinero
	mover(an.pos - V3.new(0, 25, 0))
	ver("el mismo anillo no paga dos veces seguidas", p1.dinero == d0)
	lento(Ex.anillos[2].pos + V3.new(14, -20, 0))
	mover(Ex.anillos[2].pos + V3.new(14, 20, 0))
	ver("pasar por fuera no cuenta", p1.dinero == d0)
	mover(Ex.anillos[3].pos + V3.new(200, -10, 0))
	mover(Ex.anillos[3].pos + V3.new(0, 10, 0))
	ver("teletransportarse no cuenta", p1.dinero == d0)
	-- aterrizaje perfecto
	local di = Ex.dianas[1]
	lento(di.pos + V3.new(0, 90, 0))
	for y = 80, 10, -14 do
		mover(di.pos + V3.new(1, y, 1))
	end
	lento(di.pos + V3.new(1, 3, 1))
	ver("aterrizaje perfecto", p1.perfectos == 1, p1.perfectos)
	lento(di.pos + V3.new(0, 90, 0))
	mover(di.pos + V3.new(9, 20, 0))
	lento(di.pos + V3.new(9, 3, 0))
	lento(di.pos + V3.new(0, 3, 0))
	ver("caer fuera y entrar andando no cuenta", p1.perfectos == 1, p1.perfectos)
	-- coleccionables: los 40 y sus 8 trofeos
	e0 = p1.estrellas
	for _, t in Ex.tesoros do
		lento(t.pos + V3.new(0, 1, 0))
	end
	ver("los 40 coleccionables se recogen una vez", E4.contar(p1.tesoros) == 40 and E4.contar(p1.zonas) == 8 and p1.catalogo.trofeo1 and p1.catalogo.trofeo8)
	e0 = p1.estrellas
	lento(Ex.tesoros[1].pos)
	ver("un coleccionable no se repite", p1.estrellas == e0)
	-- descubrir biomas
	p1.vistos = 1
	e0 = p1.estrellas
	lento(BS.Centros[2] + V3.new(20, 3, 0))
	ver("descubrir la Jungla", p1.vistos == 2 and p1.estrellas == e0 + 10, p1.estrellas - e0)
	lento(BS.Centros[2] + V3.new(20, 3, 0))
	ver("solo la primera vez", p1.estrellas == e0 + 10)
	-- cofres
	local k1 = Ex.parkours[1]
	Ex.tramos[j] = {}
	e0 = p1.estrellas
	lento(k1.cofre + V3.new(0, 3, 0))
	local cofres = {}
	for _, d in ws.Mundo.Exploracion:GetDescendants() do
		if d.ClassName == "Model" and d:GetAttribute("Cofre") then
			cofres[d:GetAttribute("Cofre")] = d:FindFirstChildWhichIsA("ProximityPrompt", true)
		end
	end
	ver("14 cofres", E4.contar(cofres) == 14, E4.contar(cofres))
	cofres.k1.Triggered:disparar(j)
	ver("el cofre del parkour pide hacer el recorrido", p1.estrellas == e0)
	for _, q in k1.placas do
		lento(q + V3.new(0, 3, 0))
	end
	lento(k1.cofre + V3.new(0, 3, 0))
	cofres.k1.Triggered:disparar(j)
	ver("con el recorrido hecho se abre", p1.estrellas == e0 + Conf.Exploracion.parkourEstrellas and p1.cofres.k1)
	cofres.k1.Triggered:disparar(j)
	ver("no se abre dos veces seguidas", p1.estrellas == e0 + Conf.Exploracion.parkourEstrellas)
	lento(BS.Centros[2])
	d0 = p1.dinero
	cofres.c1.Triggered:disparar(j)
	ver("un cofre no se abre de lejos", p1.dinero == d0)
	-- escalar por encima de tu salto no te devuelve a casa, volar sí
	p1.salto, p1.rebirths = 0, 0
	Js.publicar(j, p1)
	M.avanzar(21)
	raiz.CFrame = CF.new(Ch.placas[20] + V3.new(0, 3, 0))
	local devuelto = false
	for _ = 1, 6 do
		M.avanzar(0.25)
		devuelto = devuelto or raiz.CFrame.Position.Y < 60
	end
	ver("en la torre no te echa el control de altura", not devuelto)
	M.avanzar(7)
	raiz.CFrame = CF.new(0, 700, 0)
	for _ = 1, 40 do
		M.avanzar(0.25)
	end
	ver("volar sin salto suficiente te devuelve a la base", raiz.CFrame.Position.Y < 60, raiz.CFrame.Position.Y)

	-- coste: seguimiento de 8 jugadores durante un segundo de juego
	local reloj0 = os.clock()
	for i = 1, 80 * 20 do
		Ex.seguir(j, V3.new(300, 100 + i % 7, 300))
	end
	local ms = (os.clock() - reloj0) / 20 * 1000
	print(string.format("seguimiento de 8 jugadores: %.2f ms por segundo de juego", ms))
	ver("el seguimiento es barato", ms < 40, ms)

	-- ---------- torre, contrarreloj y carrera de dos
	local function subir(quien, r, cada)
		for i = Conf.Torre.control, Conf.Torre.pisos, Conf.Torre.control do
			M.avanzar(cada)
			r.CFrame = CF.new(Ch.placas[i] + V3.new(0, 3, 0))
			M.avanzar(0.15)
		end
	end
	pedir("contrarreloj")
	ver("contrarreloj: te lleva a la salida", (raiz.CFrame.Position - Ch.salida).Magnitude < 2 and type(j:GetAttribute("Reloj")) == "number")
	e0 = p1.estrellas
	raiz.CFrame = CF.new(Ch.placas[24] + V3.new(0, 3, 0))
	M.avanzar(20)
	ver("ir directo a la meta no vale", p1.torre == 0)
	pedir("contrarreloj")
	subir(j, raiz, 13)
	ver("contrarreloj: marca y medallas", p1.torre > 50 and p1.torre < 60 and p1.medallas.Plata and p1.medallas.Bronce and not p1.medallas.Oro and p1.estrellas == e0 + 13, p1.torre)
	pedir("contrarreloj")
	subir(j, raiz, 1)
	ver("un tiempo imposible no cuenta", p1.torre > 50, p1.torre)
	pedir("contrarreloj")
	subir(j, raiz, 8)
	ver("medalla de oro y podio", p1.medallas.Oro and p1.catalogo.podio and p1.torre < 40, p1.torre)
	ver("carrera: solo no se corre", (pedir("carrera")) and not (pedir("carrera")))
	M.avanzar(21)
	ver("carrera cancelada sin rival", ws:GetAttribute("Carrera") == nil and j:GetAttribute("EnCarrera") == nil)
	ver("se apuntan dos", (pedir("carrera")) and (como(j2, "carrera")) and ws:GetAttribute("CarreraN") == 2)
	M.avanzar(20.5)
	ver("arrancan juntos y quietos", ws:GetAttribute("Carrera") == "corre" and raiz.Anchored and r2.Anchored and j:GetAttribute("Reloj") == j2:GetAttribute("Reloj"))
	M.avanzar(3)
	ver("salen a la vez", not raiz.Anchored and not r2.Anchored)
	local a1, a2 = p1.estrellas, p2.estrellas
	subir(j2, r2, 5)
	ver("gana quien llega primero", p2.estrellas >= a2 + Conf.Torre.carrera.primero and p1.estrellas == a1 and ws:GetAttribute("Carrera") == "corre")
	subir(j, raiz, 1)
	ver("el segundo también cobra y se cierra", p1.estrellas == a1 + Conf.Torre.carrera.resto and ws:GetAttribute("Carrera") == nil, p1.estrellas - a1)
	ver("hay que esperar para otra carrera", not (pedir("carrera")))

	-- ---------- retos por bioma: los ocho, empezando solo en su bioma
	raiz.CFrame = CF.new(0, 4, 0)
	ver("reto en otro bioma rechazado", not (pedir("reto", 5)) and not (pedir("reto", 99)) and not (pedir("reto", "x")))
	for b, r in Conf.Retos do
		raiz.CFrame = CF.new(BS.Centros[b] + V3.new(0, 4, 0))
		p1.salto, p1.vistos = 78, 8
		local st = p1.estrellas
		local ok = pedir("reto", b)
		for _ = 1, r.meta do
			Ch.avanzar(j, r.tipo, b)
		end
		ver("reto de " .. Conf.Biomas[b].nombre, ok and p1.retos["b" .. b] and p1.estrellas == st + 6 + 2 * b and j:GetAttribute("Reto") == nil, p1.estrellas - st)
	end
	raiz.CFrame = CF.new(0, 4, 0)
	pedir("reto", 1)
	M.avanzar(92)
	ver("el reto caduca", j:GetAttribute("Reto") == nil)

	-- ---------- construcción
	local function caso(id, x, z, r)
		return (pedir("construir", { id = id, x = x, z = z, r = r or 0 }))
	end
	pedir("volver")
	p1.muebles, p1.decor = {}, {}
	ver("coloca una losa gratis", caso("losa", 20, -36) and #p1.muebles == 1)
	ver("no encima de otra", not caso("losa", 21, -36))
	ver("sí un mueble sobre el camino", caso("valla", 20, -36))
	ver("fuera del jardín no", not caso("losa", 0, 0) and not caso("losa", 60, 0) and not caso("losa", 0 / 0, 0))
	ver("no sin desbloquear", not caso("banco", 30, 36) and not caso("arca", 30, 36))
	p1.estrellas = 10
	ver("desbloquea con estrellas", (pedir("mueble", "banco")) and p1.estrellas == 6 and caso("banco", 30, 36))
	ver("lo especial no se compra", not (pedir("mueble", "arca")) and not (pedir("mueble", "nada")) and not (pedir("mueble", 7)))
	p1.decor.cerezos = true
	ver("respeta las decoraciones", not caso("losa", 0, 36))
	p1.decor = {}
	ver("con giro cambia la huella", caso("valla", 40, 0, 1) and not caso("valla", 40, 10, 0))
	ver("se ven en la base", ws.Mundo.Base1:FindFirstChild("Mueble") ~= nil)
	ver("quita uno", (pedir("derribar", 1)) and #p1.muebles == 3 and not (pedir("derribar", 99)))
	raiz.CFrame = CF.new(0, 4, 0)
	ver("lejos de la base no se construye", not caso("losa", -20, -36))
	pedir("volver")
	for x = -39, 39, 4 do
		for _, z in { 33, 37, 41 } do
			caso("losa", x, z)
		end
	end
	ver("tope de objetos", #p1.muebles == Conf.Construir.max, #p1.muebles)
	for _, m in Mu.lista do
		assert(m.precio or m.pide, m.id)
	end
	ver("31 muebles en 7 categorías", #Mu.lista == 31, #Mu.lista)

	-- ---------- visitas y me gusta
	ver("me gusta de lejos no", not (como(j2, "megusta", 77)))
	ver("visita la base de otro", (como(j2, "visitar", 77)) and (r2.CFrame.Position - ws.Mundo.Base1.PrimaryPart.CFrame.Position).Magnitude < 50)
	local st = p1.estrellas
	ver("me gusta", (como(j2, "megusta", 77)) and p1.likes == 1 and p1.estrellas == st + 1 and j:GetAttribute("Likes") == 1)
	ver("solo uno al día", not (como(j2, "megusta", 77)) and p1.likes == 1)
	ver("a uno mismo no", not (pedir("megusta", 77)) and not (pedir("megusta", 12345)))

	-- ---------- álbum
	local q = D.nuevo()
	Inv.agregar(q, "Perro#Golden")
	Inv.agregar(q, "Perro")
	ver("ficha: capturas, fecha y mutación", q.fichas.Perro.n == 2 and q.fichas.Perro.f > 1.7e9 and q.fichas.Perro.m.Golden)
	q.mochila = { Gato = 4 }
	q.indice.Gato = true
	Inv.fusionar(q, "Gato")
	ver("fusionar descubre la mutación", q.fichas.Gato.m.Golden and q.fichas.Gato.n == 0)
	q.estrellas = 0
	local Ach = mod("AchievementService")
	ver("sin los 64 no hay premio", not (Ach.album(q)))
	for _, a in E4.Lista do
		q.indice[a.id] = true
	end
	ver("premio por los 64", (Ach.album(q)) and q.estrellas == 250 and q.titulos["Maestro del Álbum"] and q.catalogo.arca and q.cosmeticos["estela:leyenda"])
	ver("una sola vez", not (Ach.album(q)) and q.estrellas == 250)

	-- ---------- progreso: una partida de la versión 3 y salir y volver a entrar
	local v3 = D.sanear({ dinero = 9e9, salto = 33, record = 9000, rebirths = 2, espacios = 14, estrellas = 77, capturas = 300, indice = { Perro = true, Tigre = true }, mochila = { ["Tigre#Galaxy"] = 1 }, colocados = { ["1"] = "Perro" }, favoritos = { Perro = true }, cosmeticos = { ["skin:lava"] = true }, puesto = { skin = "lava" }, mascota = "Perro", eventos = 3, calidad = "media" })
	ver("la versión 3 carga entera", v3.dinero == 9e9 and v3.salto == 33 and v3.rebirths == 2 and v3.estrellas == 77 and v3.favoritos.Perro and v3.puesto.skin == "lava" and v3.mascota == "Perro" and v3.calidad == "media")
	ver("y recibe álbum y biomas vistos", v3.fichas.Tigre.n == 1 and v3.fichas.Tigre.f == 0 and v3.fichas.Tigre.m.Galaxy and v3.vistos == 4 and #v3.muebles == 0, v3.vistos)
	local sucio = D.sanear({ tesoros = { ["1_1"] = true, ["9_9"] = true, x = true }, muebles = { { id = "losa", x = 20, z = -36, r = 0 }, { id = "losa", x = 20, z = -36, r = 0 }, { id = "nada", x = 1, z = 1, r = 0 }, { id = "losa", x = 0 / 0, z = 0, r = 0 }, 7 }, catalogo = { banco = true, falso = true }, vistos = 99, fichas = { Perro = { n = -4 } }, dados = 5, torre = "x" })
	ver("limpia lo nuevo", sucio.tesoros["1_1"] and E4.contar(sucio.tesoros) == 1 and #sucio.muebles == 1 and sucio.catalogo.banco and not sucio.catalogo.falso and sucio.vistos == 8 and next(sucio.fichas) == nil and sucio.torre == 0)
	local serdeo = serde.encode("json", p2)
	p2.dinero, p2.estrellas = 12345, 44
	p2.tesoros["1_2"], p2.likes, p2.vistos = true, 6, 3
	Inv.agregar(p2, "Vaca")
	como(j2, "volver")
	como(j2, "construir", { id = "losa", x = -20, z = -36, r = 0 })
	local f0 = p2.fichas.Vaca.f
	P.PlayerRemoving:disparar(j2)
	ver("sale: base libre y datos soltados", D.get(j2) == nil and #serdeo > 10)
	P.PlayerAdded:disparar(j2)
	M.avanzar(0.5)
	p2 = D.get(j2)
	ver("vuelve a entrar con todo su progreso", p2.dinero >= 12345 and p2.estrellas == 44 and p2.tesoros["1_2"] and p2.likes == 6 and p2.vistos == 3 and p2.fichas.Vaca.f == f0 and #p2.muebles == 1 and p2.torre > 0)
	ver("y su mueble vuelve a su base", ws.Mundo["Base" .. j2:GetAttribute("Base")]:FindFirstChild("Mueble") ~= nil)
	ver("el otro jugador no pierde nada", D.get(j) == p1 and p1.likes == 1)

	-- ---------- favoritos protegidos por todos los caminos
	p1.mochila, p1.favoritos, p1.reservas = { Oveja = 8 }, { Oveja = true }, {}
	pedir("vender", "Oveja")
	pedir("repetidos")
	pedir("fusionar", "Oveja")
	pedir("renacer")
	ver("un favorito no se pierde de ninguna forma", p1.mochila.Oveja == 8 or (p1.mochila.Oveja or 0) + (function()
		local n = 0
		for _, x in p1.colocados do
			n += if x == "Oveja" then 1 else 0
		end
		return n
	end)() == 8)
	p1.favoritos, p1.mochila = {}, {}

	-- ---------- eventos con dos jugadores
	for id, x in Ev.porId do
		p1.estrellas, p2.estrellas = 0, 0
		Ev.empezar(id)
		ver(id .. " con dos: la meta es de equipo", ws:GetAttribute("EventoMeta") == x.meta * 2)
		Ev.sumar(j, x.meta * 2 - 2)
		Ev.sumar(j2, 2) -- por debajo del mínimo
		ver(id .. " con dos: cobra solo quien ayuda de verdad", Ev.terminar() and p1.estrellas == x.estrellas and p2.estrellas == 0, p1.estrellas .. "/" .. p2.estrellas)
	end
	p1.estrellas, p2.estrellas = 0, 0
	Ev.empezar("cristales")
	Ev.sumar(j, 14)
	Ev.sumar(j2, 10)
	Ev.terminar()
	ver("los dos cobran si los dos ayudan", p1.estrellas == 12 and p2.estrellas == 12)
	Ev.empezar("aurora")
	Ev.sumar(j, 15)
	P.PlayerRemoving:disparar(j2)
	j2.Parent = nil
	Ev.sumar(j, 5)
	ver("si uno se va a mitad, el otro lo termina", Ev.terminar() and p1.estrellas > 12)
	-- expedición: el bioma es uno al que llegan todos
	p1.salto = 0
	Js.publicar(j, p1)
	ver("la expedición se pide", (pedir("expedicion")) and not (pedir("expedicion")))
	M.avanzar(3)
	ver("sale en un bioma alcanzable", ws:GetAttribute("Evento") == "expedicion" and Ev.expedicion == 1, tostring(ws:GetAttribute("Evento")))
	Ev.terminar()

	-- mimos
	pedir("volver")
	p1.colocados = { ["1"] = "Perro" }
	d0 = p1.dinero
	ver("acariciar da un poco de dinero", (pedir("mimar", "1")) and p1.dinero > d0 and not (pedir("mimar", "1")) and not (pedir("mimar", "20")))
	-- se deja la partida como estaba para el resto de pruebas
	p1.titulo, p1.rebirths = "Cuidador", 1
	raiz.CFrame = CF.new(0, 4, 0)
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
-- ninguna pieza del HUD se pisa con otra, ni sale de la pantalla, en móviles, tabletas y PC
do
	local U2 = roblox.UDim2
	M.servidor = false
	ws:SetAttribute("Evento", "expedicion")
	ws:SetAttribute("EventoObjetivo", "Atrapen animales de Dimensión Secreta")
	ws:SetAttribute("EventoN", 5)
	ws:SetAttribute("EventoMeta", 14)
	ws:SetAttribute("EventoFin", 1000 + M.reloj + 900)
	ws:SetAttribute("Estampida", 3)
	j:SetAttribute("Reto", 5)
	j:SetAttribute("RetoFin", 1000 + M.reloj + 900)
	-- rectángulo en píxeles de un grupo anclado con su UIScale
	local function rect(f, W, H)
		local e = f.UIScale.Scale
		local w, h = f.Size.X.Offset * e, f.Size.Y.Offset * e
		local x = f.Position.X.Scale * W + f.Position.X.Offset - f.AnchorPoint.X * w
		local y = f.Position.Y.Scale * H + f.Position.Y.Offset - f.AnchorPoint.Y * h
		return x, y, w, h, e
	end
	local function hijo(f, h, W, H)
		local x, y, _, _, e = rect(f, W, H)
		return { n = f.Name .. "." .. h.Name, x + h.Position.X.Offset * e + h.Position.X.Scale * f.Size.X.Offset * e, y + h.Position.Y.Offset * e, (h.Size.X.Offset + h.Size.X.Scale * f.Size.X.Offset) * e, (h.Size.Y.Offset + h.Size.Y.Scale * f.Size.Y.Offset) * e }
	end
	for _, t in { { 667, 375 }, { 740, 360 }, { 844, 390 }, { 932, 430 }, { 1024, 768 }, { 1180, 820 }, { 1366, 1024 }, { 1280, 720 }, { 1920, 1080 } } do
		local W, H = t[1], t[2]
		gui.AbsoluteSize = roblox.Vector2.new(W, H)
		ws.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):disparar()
		M.avanzar(0.2)
		local l = {}
		for _, n in { "Arriba", "Menu", "Derecha", "Abajo", "Potencia" } do
			for _, h in gui.HUD[n]:GetChildren() do
				if h:IsA("GuiObject") and h.Visible then
					table.insert(l, hijo(gui.HUD[n], h, W, H))
				end
			end
		end
		local av = { rect(gui.HUD.Avisos, W, H) }
		table.insert(l, { n = "Avisos", av[1], av[2], av[3], 80 * av[5] }) -- dos avisos a la vez
		local fallos = {}
		for a = 1, #l do
			local p = l[a]
			if p[1] < -1 or p[2] < -1 or p[1] + p[3] > W + 1 or p[2] + p[4] > H + 1 then
				table.insert(fallos, p.n .. " fuera")
			end
			for b = a + 1, #l do
				local q = l[b]
				if p[1] < q[1] + q[3] - 1 and q[1] < p[1] + p[3] - 1 and p[2] < q[2] + q[4] - 1 and q[2] < p[2] + p[4] - 1 then
					table.insert(fallos, p.n .. "/" .. q.n)
				end
			end
		end
		-- mandos táctiles de Roblox: palanca abajo a la izquierda y botón de salto abajo a la derecha
		if H < 520 then
			for _, p in l do
				if p[2] + p[4] > H - 95 and p[1] + p[3] > W - 100 then
					table.insert(fallos, p.n .. " tapa el salto")
				elseif p[2] + p[4] > H - 140 and p[1] < 150 then
					table.insert(fallos, p.n .. " tapa la palanca")
				end
			end
		end
		ver("HUD sin solapes en " .. W .. "x" .. H, #fallos == 0, table.concat(fallos, "; ", 1, math.min(6, #fallos)))
		local grande = {}
		for _, f in gui:GetChildren() do
			if f:FindFirstChild("Cabecera") then
				local x, y, w, h = rect(f, W, H)
				if x < 0 or y < 0 or x + w > W or y + h > H then
					table.insert(grande, f.Name)
				end
			end
		end
		ver("todos los paneles caben en " .. W .. "x" .. H, #grande == 0, table.concat(grande, " "))
	end
	local _ = U2
	for _, a in { "Evento", "EventoObjetivo", "EventoN", "Estampida" } do
		ws:SetAttribute(a, nil)
	end
	j:SetAttribute("Reto", nil)
	gui.AbsoluteSize = PANTALLA
	ws.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):disparar()
	M.avanzar(0.2)
end
-- ningún botón está de adorno: cada panel se abre, y todos sus botones tienen algo conectado
do
	local mudos, total = {}, 0
	for _, n in { "Animales", "Indice", "Tienda", "Renacer", "Ajustes", "Misiones", "Logros", "Ranking", "Base", "Estilo", "Retos" } do
		M.acciones["Panel" .. n](nil, roblox.Enum.UserInputState.Begin)
		ver("abre " .. n, gui[n].Visible)
		for _, d in gui:GetDescendants() do
			if d.ClassName == "TextButton" and d.Name ~= "Fondo" then
				total += 1
				if #d.Activated.l == 0 then
					table.insert(mudos, n .. ":" .. d.Name)
				end
			end
		end
		M.acciones["Panel" .. n](nil, roblox.Enum.UserInputState.Begin)
	end
	ver("ningún botón sin función", #mudos == 0 and total > 100, table.concat(mudos, " ", 1, math.min(5, #mudos)))
end
-- ciclo de día y noche: continuo y con las dos fases
do
	local W
	for _, m in game:GetService("StarterPlayer").StarterPlayerScripts.Client:GetChildren() do
		if m.Name == "WorldController" then
			W = M.modulo(m)
		end
	end
	local salto, dia, noche = 0, 0, 0
	local h0, n0 = W.ciclo(0)
	for t = 1, 1440 do
		local h, n = W.ciclo(t)
		salto = math.max(salto, math.abs((h - h0 + 12) % 24 - 12), math.abs(n - n0) * 2)
		h0, n0 = h, n
		dia += if n < 0.1 then 1 else 0
		noche += if n > 0.9 then 1 else 0
	end
	ver("el día y la noche cambian sin saltos", salto < 0.12 and dia > 700 and noche > 300, salto .. " " .. dia .. " " .. noche)
end
-- plataforma móvil: lleva encima al jugador
do
	local movil = nil
	for _, d in ws.Mundo.Exploracion:GetDescendants() do
		if d.Name == "PlataformaMovil" and d:GetAttribute("De").Y == d:GetAttribute("A").Y then
			movil = d
		end
	end
	M.avanzar(1)
	raiz.CFrame = CF.new(movil.CFrame.Position + V3.new(1, 3.6, 0))
	M.rayo = function()
		return { Instance = movil, Position = movil.CFrame.Position, Distance = 3 }
	end
	local ini = raiz.CFrame.Position
	M.avanzar(2)
	M.rayo = nil
	local d = raiz.CFrame.Position - movil.CFrame.Position
	ver("la plataforma lleva al jugador", (raiz.CFrame.Position - ini).Magnitude > 5 and math.abs(d.X - 1) < 0.2 and math.abs(d.Z) < 0.2, tostring(d))
end
-- salto corto y pantalla de carga
do
	M.rayo = function()
		return { Instance = ws.Mundo.TorreCarrera.Salida, Position = V3.new(), Distance = 3 }
	end
	M.avanzar(0.2)
	ver("la placa de parkour da salto corto", hum.JumpPower < 70 and hum.JumpPower > 60, hum.JumpPower)
	M.rayo = nil
	M.avanzar(0.2)
	ver("fuera vuelve el salto normal", hum.JumpPower > 80, hum.JumpPower)
	j:SetAttribute("Cargado", nil)
	local co = M.task.spawn(function()
		M.ejecutar(game:GetService("ReplicatedFirst").Carga)
	end)
	M.avanzar(1)
	ver("la pantalla de carga aparece", pg:FindFirstChild("Carga") ~= nil)
	j:SetAttribute("Cargado", true)
	M.avanzar(4)
	ver("y se quita al terminar", pg:FindFirstChild("Carga") == nil and coroutine.status(co) == "dead")
	j:SetAttribute("Cargado", nil)
	M.task.spawn(function()
		M.ejecutar(game:GetService("ReplicatedFirst").Carga)
	end)
	M.avanzar(22)
	ver("nunca se queda atascada", pg:FindFirstChild("Carga") == nil)
end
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
		fichas = {}, tesoros = { ["1_1"] = true, ["1_2"] = true, ["2_3"] = true, ["3_1"] = true, ["3_2"] = true, ["3_3"] = true, ["3_4"] = true, ["3_5"] = true }, cofres = {}, zonas = { zona3 = true }, vistos = 5, perfectos = 12, album = false,
		muebles = { { id = "losa", x = 20, z = -36, r = 0 }, { id = "arbol", x = 36, z = 10, r = 0 } }, catalogo = { banco = true, arbol = true, farol = true }, likes = 6, dados = { dia = 0, a = {}, recibidos = 0 }, torre = 52.3, medallas = { Plata = true, Bronce = true }, retos = { b1 = true },
		favoritos = { Fenix = true, ["Perro#Galaxy"] = true }, reservas = { ["Tigre#Golden"] = true }, cosmeticos = { ["estela:fuego"] = true }, puesto = { estela = "fuego", aterrizaje = "onda", skin = "nivel" }, mascota = "Gato", calidad = "auto", eventos = 1,
		estrellas = 86, mutantes = 6, fusiones = 4, completadas = 7, tutorial = 4, record = 17400, logros = { cap1 = true, alt1 = true }, titulos = { Tocanubes = true, ["Rey de la Jungla"] = true, Cuidador = true }, titulo = "Tocanubes", biomas = {}, decor = { flores = true, faroles = false, fuente = true },
		misiones = { dia = 1, lista = { { id = "capturar", meta = 25, n = 25, reclamada = false }, { id = "subir", meta = 20000, n = 8450, reclamada = false }, { id = "fusion", meta = 2, n = 2, reclamada = true } } } }
	for id in ind do
		est.fichas[id] = { n = #id * 3, f = if #id % 3 == 0 then 0 else 1798000000 - #id * 90000, m = if #id % 2 == 0 then { Golden = true } else {} }
	end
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
	for _, n in { "Animales", "Indice", "Tienda", "Renacer", "Ajustes", "Misiones", "Logros", "Ranking", "Base", "Estilo", "Retos" } do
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
	tecla("Retos")
	pulsar("Tesoros", gui.Retos)
	foto("tesoros")
	tecla("Retos")
	tecla("Base")
	pulsar("Visitar", gui.Base)
	foto("visitar")
	M.acciones.Cerrar(nil, roblox.Enum.UserInputState.Begin)
	j:SetAttribute("Base", 1)
	raiz.CFrame = ws.Mundo.Base1.PrimaryPart.CFrame * CF.new(0, 3, -30)
	tecla("Base")
	pulsar("Construir", gui.Base)
	pulsar("Árboles", gui.Construccion)
	M.avanzar(0.2)
	foto("construir")
	ver("modo construcción con fantasma", ws:FindFirstChild("Fantasma") ~= nil and not gui.HUD.Visible)
	M.acciones.Construir(nil, roblox.Enum.UserInputState.Begin, { KeyCode = roblox.Enum.KeyCode.ButtonB })
	ver("salir de construir lo limpia todo", ws:FindFirstChild("Fantasma") == nil and gui:FindFirstChild("Construccion") == nil and gui.HUD.Visible)
	raiz.CFrame = CF.new(0, 1150, 0)
	j:SetAttribute("Reto", 5)
	j:SetAttribute("RetoN", 2)
	j:SetAttribute("RetoFin", 1000 + M.reloj + 41)
	ws:SetAttribute("EventoObjetivo", "Atrapa animales en la oscuridad")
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
	-- lugares nuevos para mirarlos a ojo
	local function escena(nombre, ojo, mira)
		cam.CFrame = CF.new(ojo)
		raiz.CFrame = CF.new(ojo)
		M.avanzar(2.5)
		ps = {}
		sacar(ws.Mundo)
		for _, n in { "ExploracionLocal", "Ambiente", "AnimalesLocales", "Utileria", "SuperficieLocal" } do
			if ws:FindFirstChild(n) then
				sacar(ws[n])
			end
		end
		fs.writeFile(salida .. "/lug_" .. nombre .. ".json", serde.encode("json", { p = ps, o = { ojo.X, ojo.Y, ojo.Z }, m = { mira.X, mira.Y, mira.Z } }))
	end
	local k = Ex.parkours[1]
	local dir = (k.placas[7] - k.placas[1]).Unit
	local lado = V3.new(-dir.Z, 0, dir.X)
	escena("parkour", k.placas[4] + lado * 55 + V3.new(0, 14, 0), k.placas[4])
	local cv = nil
	for _, d in ws.Mundo.Exploracion.Tramo2:GetChildren() do
		if d.Name == "Cueva" then
			cv = d
		end
	end
	local t1 = nil
	for _, t in Ex.tesoros do
		if t.id == "2_1" then
			t1 = t.pos
		end
	end
	local sec = ws.Mundo.Exploracion.Tramo2.CaminoSecreto:GetChildren()[2].CFrame.Position
	escena("cueva", sec + V3.new(0, 9, 0), t1)
	escena("torre", Ch.salida * 0.72 + V3.new(0, 62, 0), Ch.salida * 1.05 + V3.new(0, 62, 0))
	escena("subida", V3.new(0, 26, -150), V3.new(20, 170, 30))
	-- catálogo de muebles y animales en plena conducta
	local Cl = {}
	for _, m in game:GetService("StarterPlayer").StarterPlayerScripts.Client:GetChildren() do
		if m.Name == "BuildController" or m.Name == "Utileria" or m.Name == "Calidad" then
			Cl[m.Name] = M.modulo(m)
		end
	end
	local RSh = game:GetService("ReplicatedStorage").Shared
	local Mu, Con = M.modulo(RSh.Muebles), M.modulo(RSh.Conducta)
	local mu = I.new("Folder")
	mu.Parent = ws
	for i, m in Mu.lista do
		local d = Cl.BuildController.modelo(m.id)
		local o = CF.new(((i - 1) % 8 - 3.5) * 10, 0, math.floor((i - 1) / 8) * 11)
		for _, p in d:GetChildren() do
			p.CFrame = o * p.CFrame
		end
		d.Parent = mu
	end
	ps = {}
	sacar(mu)
	fs.writeFile(salida .. "/v_muebles.json", serde.encode("json", ps))
	local vi = I.new("Folder")
	vi.Parent = ws
	Cl.Utileria.efectos = true
	Cl.Calidad.poner("alta")
	for _, x in ws:GetChildren() do
		if x.Name == "Utileria" then
			x:ClearAllChildren()
		end
	end
	local antes = {}
	for i, x in { { "Conejo", 0.75 }, { "Perro", 0.4 }, { "Gato", 0.6 }, { "Aguila", 0.5 }, { "Foca", 0.5 }, { "Mono", 0.5 }, { "Escorpion", 0.5 }, { "DragonLava", 0.5 }, { "Alien", 0.5 }, { "Esfinge", 0.5 }, { "Golem", 0.5 }, { "Serafin", 0.5 } } do
		local v = B.crear(x[1], 1)
		local q = Con.pose(x[1], x[2], v.altura)
		local pos = V3.new(((i - 1) % 6 - 2.5) * 16, q.y, math.floor((i - 1) / 6) * 20)
		v.cabeza, v.alas, v.dormido = q.cabeza, q.alas, q.dormido
		v.origen = CF.new(pos) * CF.Angles(0, 0.3, 0) * CF.new(0, v.altura / 2, 0) * CF.Angles(q.cabeceo, 0, q.ladeo) * CF.new(0, -v.altura / 2, 0)
		v.modelo.Parent = vi
		local d = { vivo = v, giro = 0.3, suelo = 0 }
		Cl.Utileria.poner(d, x[1], pos, v.altura, x[2], 3.33)
		table.insert(antes, d)
		local pp, cc = {}, {}
		B.animar(v, 3.2, pp, cc)
		B.parpadear(v, 1.5)
		ws:BulkMoveTo(pp, cc, nil)
	end
	ps = {}
	sacar(vi)
	sacar(ws.Utileria)
	fs.writeFile(salida .. "/v_vida.json", serde.encode("json", ps))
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
