--!strict
-- Interfaz completa: dinero, altura, torre de biomas, animales, índice, tienda, renacer y ajustes.
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Economy = require(RS.Shared.Economy)
local Format = require(RS.Shared.Format)
local Remotes = require(RS.Shared.Remotes)
local C = require(script.Parent.Componentes)
local Jump = require(script.Parent.JumpController)
local World = require(script.Parent.WorldController)
local Sonidos = require(script.Parent.Sonidos)
local jugador = Players.LocalPlayer
local UI = {}

local U2, OFF, ESC = UDim2.new, UDim2.fromOffset, UDim2.fromScale
local estado: any = nil
local gui: any, hud: any, fondo: any, avisos: any
local paneles: { [string]: { marco: any, cuerpo: any, pintar: () -> (), firma: string } } = {}
local abierto: string? = nil
local pestana = 1
local escala = 1
local escalables: { any } = {}

-- Contenedor anclado a un borde de la pantalla, con su propia escala.
local function grupo(nombre: string, tam: Vector2, pos: UDim2, ancla: Vector2): any
	local f = C.crear("Frame", { Name = nombre, BackgroundTransparency = 1, Size = UDim2.fromOffset(tam.X, tam.Y), Position = pos, AnchorPoint = ancla }, hud)
	table.insert(escalables, C.crear("UIScale", {}, f))
	return f
end

local function dinero(): number
	return (jugador:GetAttribute("Dinero") or 0) :: number
end

function UI.aviso(texto: string, tipo: string?)
	local color = if tipo == "mal" then C.Rosa elseif tipo == "raro" then C.Amarillo else C.Verde
	local f = C.marco(avisos, { Size = OFF(420, 38), BackgroundColor3 = C.Tinta, BackgroundTransparency = 0.12, LayoutOrder = math.floor(os.clock() * 100) }, 12)
	C.borde(f, 3, color)
	C.texto(f, { Size = U2(1, -16, 1, 0), Position = OFF(8, 0), Text = texto, TextSize = 18 })
	local e = C.crear("UIScale", { Scale = 0.4 }, f)
	TweenService:Create(e, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(if tipo == "raro" then 5 else 2.4, function()
		f:Destroy()
	end)
end

local ocupado = false
local function pedir(nombre: string, arg: any?)
	if ocupado then
		return
	end
	ocupado = true
	task.spawn(function()
		local listo, ok, m = pcall(function()
			return Remotes.Accion:InvokeServer(nombre, arg)
		end)
		ocupado = false
		if listo and type(m) == "string" then
			UI.aviso(m, if ok then "bien" else "mal")
		end
	end)
end

function UI.abrir(nombre: string?)
	if abierto then
		paneles[abierto].marco.Visible = false
	end
	abierto = if nombre == abierto then nil else nombre
	fondo.Visible = abierto ~= nil
	if abierto then
		local p = paneles[abierto]
		p.firma = ""
		p.pintar()
		p.marco.Visible = true
		local e = p.marco.UIScale
		e.Scale = escala * 0.8
		TweenService:Create(e, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Scale = escala }):Play()
		if UserInputService.GamepadEnabled then
			GuiService.SelectedObject = p.marco.Cerrar
		end
	else
		GuiService.SelectedObject = nil
	end
end

local function panel(nombre: string, titulo: string, color: Color3, tam: Vector2, pintar: (any) -> ())
	local m = C.marco(gui, { Name = nombre, Size = OFF(tam.X, tam.Y), Position = ESC(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, ZIndex = 5 }, 22, 4)
	C.crear("UIScale", {}, m)
	local cab = C.marco(m, { Name = "Cabecera", Size = U2(1, 0, 0, 56), BackgroundColor3 = color }, 22)
	C.marco(cab, { Size = U2(1, 0, 0, 22), Position = U2(0, 0, 1, -22), BackgroundColor3 = color })
	C.texto(cab, { Size = U2(1, -90, 1, 0), Position = OFF(20, 0), Text = titulo, TextSize = 30, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2 })
	local x = C.boton(m, { Name = "Cerrar", Size = OFF(48, 48), Position = U2(1, -54, 0, 5), ZIndex = 3 }, "", C.Rosa, function()
		UI.abrir(nil)
	end)
	C.icono(x.Cara, "cerrar", 22, ESC(0.5, 0.5), Vector2.new(0.5, 0.5))
	local cuerpo = C.crear("Frame", { Name = "Cuerpo", BackgroundTransparency = 1, Size = U2(1, -28, 1, -76), Position = OFF(14, 66) }, m)
	paneles[nombre] = { marco = m, cuerpo = cuerpo, firma = "", pintar = function()
		if estado then
			pintar(cuerpo)
		end
	end }
end

local function lista(padre: any, props: any): any
	local s = C.crear("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8, ScrollBarImageColor3 = C.Gris, CanvasSize = OFF(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y }, nil)
	for k, v in props do
		s[k] = v
	end
	s.Parent = padre
	return s
end

-- Tarjeta de animal, común al índice y a la mochila.
local function tarjeta(padre: any, id: string, orden: number, visible: boolean): any
	local a = Economy.PorId[id]
	local r = Config.Rarezas[a.rareza]
	local f = C.marco(padre, { Name = id, LayoutOrder = orden, BackgroundColor3 = if visible then r.color:Lerp(C.Tinta, 0.45) else C.Tinta }, 16)
	C.borde(f, 3, if visible then r.color else C.Gris)
	C.visor(f, id, { Size = U2(1, -8, 0, 96), Position = OFF(4, 4) }, not visible)
	C.texto(f, { Name = "Nombre", Size = U2(1, -8, 0, 34), Position = OFF(4, 100), Text = if visible then a.nombre else "???", TextSize = 16 })
	C.texto(f, { Name = "Rareza", Size = U2(1, -8, 0, 18), Position = OFF(4, 134), Text = r.nombre, TextSize = 14, TextColor3 = r.color:Lerp(C.Blanco, 0.35) })
	return f
end

local function pintarAnimales(c: any)
	local p = paneles.Animales
	local ids = {}
	for id, n in estado.mochila do
		table.insert(ids, id .. n)
	end
	for h, id in estado.colocados do
		table.insert(ids, h .. id)
	end
	table.sort(ids)
	local firma = table.concat(ids, ",") .. estado.espacios
	if firma == p.firma then
		return
	end
	p.firma = firma
	c:ClearAllChildren()
	C.boton(c, { Size = OFF(220, 44) }, "Poner los mejores", C.Azul, function()
		pedir("mejores")
	end)
	C.boton(c, { Size = OFF(220, 44), Position = OFF(232, 0) }, "Vender repetidos", C.Verde, function()
		pedir("repetidos")
	end)
	local s = lista(c, { Size = U2(1, 0, 1, -54), Position = OFF(0, 54) })
	C.crear("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, s)
	local function seccion(orden: number, titulo: string): any
		C.texto(s, { Size = U2(1, -12, 0, 26), Text = titulo, TextSize = 21, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = orden })
		local g = C.crear("Frame", { BackgroundTransparency = 1, Size = U2(1, -14, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = orden + 1 }, s)
		C.crear("UIGridLayout", { CellSize = OFF(150, 226), CellPadding = OFF(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }, g)
		C.crear("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 8) }, g)
		return g
	end
	local puestos, n = {}, 0
	for h, id in estado.colocados do
		n += 1
		table.insert(puestos, { h = h, id = id, v = Economy.ingreso(id) })
	end
	table.sort(puestos, function(a, b)
		return if a.v == b.v then (tonumber(a.h) or 0) < (tonumber(b.h) or 0) else a.v > b.v
	end)
	local g = seccion(1, "En tu base (" .. n .. "/" .. estado.espacios .. ")")
	for i, x in puestos do
		local t = tarjeta(g, x.id, i, true)
		C.texto(t, { Size = U2(1, 0, 0, 20), Position = OFF(0, 153), Text = "$" .. Format.corto(x.v * estado.multiplicador) .. "/s", TextSize = 17, TextColor3 = C.Verde })
		C.boton(t, { Size = U2(1, -16, 0, 40), Position = OFF(8, 178) }, "Guardar", C.Gris, function()
			pedir("guardar", x.h)
		end)
	end
	local bolsa, total = {}, 0
	for id, k in estado.mochila do
		total += k
		table.insert(bolsa, { id = id, n = k, v = Economy.ingreso(id) })
	end
	table.sort(bolsa, function(a, b)
		return a.v > b.v
	end)
	local g2 = seccion(3, "Mochila (" .. total .. "/" .. Config.Base.mochilaMax .. ")")
	for i, x in bolsa do
		local t = tarjeta(g2, x.id, i, true)
		C.texto(t, { Size = OFF(50, 24), Position = U2(1, -54, 0, 4), Text = "x" .. x.n, TextSize = 20, ZIndex = 2 })
		C.texto(t, { Size = U2(1, 0, 0, 20), Position = OFF(0, 153), Text = "$" .. Format.corto(x.v * estado.multiplicador) .. "/s", TextSize = 17, TextColor3 = C.Verde })
		local _, l1 = C.boton(t, { Size = U2(0.5, -9, 0, 40), Position = OFF(6, 178) }, "Poner", C.Azul, function()
			pedir("colocar", x.id)
		end)
		local _, l2 = C.boton(t, { Size = U2(0.5, -9, 0, 40), Position = U2(0.5, 3, 0, 178) }, "$" .. Format.corto(Economy.precioVenta(x.id)), C.Verde, function()
			pedir("vender", x.id)
		end)
		l1.TextSize, l2.TextSize = 16, 15
	end
	if total == 0 then
		C.texto(s, { Size = U2(1, -12, 0, 40), Text = "Vacía. Los animales que no quepan en tu base irán aquí.", TextSize = 17, TextColor3 = Color3.fromHex("c9c0e6"), LayoutOrder = 5 })
	end
end

local function progreso(padre: any, props: any, parte: number, texto: string, color: Color3): any
	local f = C.marco(padre, props, 10, 3)
	f.BackgroundColor3 = C.Tinta
	local b = C.marco(f, { Name = "Barra", Size = ESC(math.clamp(parte, 0, 1), 1), BackgroundColor3 = color }, 10)
	b.Visible = parte > 0
	C.texto(f, { Name = "Texto", Size = ESC(1, 1), Text = texto, TextSize = 17, ZIndex = 2 })
	return f
end

local function pintarIndice(c: any)
	local cuenta, total = table.create(8, 0), 0
	for id in estado.indice do
		cuenta[Economy.PorId[id].bioma] += 1
		total += 1
	end
	local firma = pestana .. ":" .. table.concat(cuenta, ",")
	if firma == paneles.Indice.firma then
		return
	end
	paneles.Indice.firma = firma
	c:ClearAllChildren()
	progreso(c, { Size = U2(1, 0, 0, 30) }, total / 64, "Colección completa: " .. total .. "/64", C.Amarillo)
	for b, B in Config.Biomas do
		local bt, t = C.boton(c, { Size = U2(0.125, -6, 0, 50), Position = U2((b - 1) / 8, 0, 0, 40) }, (if b == 8 then "Secreta" else B.nombre) .. "\n" .. cuenta[b] .. "/8", if b == pestana then B.color else C.Panel2, function()
			pestana = b
			paneles.Indice.pintar()
		end)
		t.TextSize = 15
		if cuenta[b] == 8 then
			C.borde(bt.Cara, 3, C.Amarillo)
		end
	end
	local g = C.crear("Frame", { BackgroundTransparency = 1, Size = U2(1, 0, 1, -104), Position = OFF(0, 104) }, c)
	C.crear("UIGridLayout", { CellSize = U2(0.25, -10, 0, 192), CellPadding = OFF(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }, g)
	for r, a in Economy.PorBioma[pestana] do
		local ya = estado.indice[a.id] == true
		local t = tarjeta(g, a.id, r, ya)
		C.texto(t, { Size = U2(1, 0, 0, 18), Position = OFF(0, 153), Text = if ya then "$" .. Format.corto(Economy.ingreso(a.id)) .. "/s" else "Sin descubrir", TextSize = 16, TextColor3 = if ya then C.Verde else C.Gris:Lerp(C.Blanco, 0.4) })
		C.texto(t, { Size = U2(1, 0, 0, 16), Position = OFF(0, 171), Text = "Aparece " .. string.gsub(tostring(Economy.peso(a.id)), "%.", ",") .. " %", TextSize = 13 })
	end
end

local function fila(c: any, i: number, icono: string, color: Color3, titulo: string, detalle: string, boton: string, activo: boolean, f: () -> ())
	local m = C.marco(c, { Size = U2(1, 0, 0, 78), Position = OFF(0, (i - 1) * 88), BackgroundColor3 = C.Panel2 }, 16)
	local q = C.marco(m, { Size = OFF(58, 58), Position = OFF(10, 10), BackgroundColor3 = color }, 14, 3)
	C.icono(q, icono, 38, ESC(0.5, 0.5), Vector2.new(0.5, 0.5))
	C.texto(m, { Size = U2(1, -270, 0, 28), Position = OFF(82, 10), Text = titulo, TextSize = 22, TextXAlignment = Enum.TextXAlignment.Left })
	C.texto(m, { Size = U2(1, -270, 0, 32), Position = OFF(82, 38), Text = detalle, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = Color3.fromHex("d8d0f0") })
	C.boton(m, { Size = OFF(168, 54), Position = U2(1, -178, 0, 12) }, boton, if activo then C.Verde else C.Gris, f)
end

local function coste10(): number
	local n = 0
	for i = 0, 9 do
		if estado.salto + i < Config.Salto.nivelMax then
			n += Economy.costeSalto(estado.salto + i)
		end
	end
	return n
end

local function pintarTienda(c: any)
	local d = dinero()
	local s, e, b = estado.salto, estado.espacios, estado.nivelBase
	local topeS, topeE, topeB = s >= Config.Salto.nivelMax, e >= Config.Base.espaciosMax, b >= Config.Base.nivelMax
	local c1, c10, ce, cb = Economy.costeSalto(s), coste10(), Economy.costeEspacio(e), Economy.costeBase(b)
	local firma = table.concat({ s, e, b, tostring(d >= c1), tostring(d >= c10), tostring(d >= ce), tostring(d >= cb) }, ",")
	if firma == paneles.Tienda.firma then
		return
	end
	paneles.Tienda.firma = firma
	c:ClearAllChildren()
	fila(c, 1, "salto", C.Azul, "Salto nivel " .. s, if topeS then "Ya llegas a lo más alto." else "Subes hasta " .. Format.miles(Economy.alturaDeNivel(s + 1)) .. " studs", if topeS then "Máximo" else "$" .. Format.corto(c1), d >= c1 and not topeS, function()
		pedir("salto", 1)
	end)
	fila(c, 2, "salto", Color3.fromHex("a640ff"), "Salto +10 niveles", "Compra hasta donde te alcance el dinero.", if topeS then "Máximo" else "$" .. Format.corto(c10), d >= c1 and not topeS, function()
		pedir("salto", 10)
	end)
	fila(c, 3, "pata", C.Rosa, "Espacio para animales", "Tienes " .. e .. " de " .. Config.Base.espaciosMax .. " espacios en tu base.", if topeE then "Máximo" else "$" .. Format.corto(ce), d >= ce and not topeE, function()
		pedir("ampliar")
	end)
	fila(c, 4, "casa", Color3.fromHex("ff9b1a"), "Mejorar la base (nivel " .. b .. ")", "Cambia su aspecto y ganas +10 % de dinero.", if topeB then "Máximo" else "$" .. Format.corto(cb), d >= cb and not topeB, function()
		pedir("base")
	end)
end

local function pintarRenacer(c: any)
	local pide = Economy.nivelRebirth(estado.rebirths)
	local firma = estado.rebirths .. ":" .. estado.salto
	if firma == paneles.Renacer.firma then
		return
	end
	paneles.Renacer.firma = firma
	c:ClearAllChildren()
	local r = estado.rebirths
	C.texto(c, { Size = U2(1, 0, 0, 44), Text = "x" .. (1 + r * Config.Rebirth.bonus) .. "  >  x" .. (1 + (r + 1) * Config.Rebirth.bonus) .. " dinero", TextSize = 36, TextColor3 = C.Amarillo })
	C.texto(c, { Size = U2(1, 0, 0, 66), Position = OFF(0, 52), Text = "Pierdes el dinero y los niveles de salto.\nTe quedas con tus animales, tu base y tu índice.", TextSize = 19 })
	progreso(c, { Size = U2(1, 0, 0, 36), Position = OFF(0, 130) }, estado.salto / pide, "Salto nivel " .. math.min(estado.salto, pide) .. "/" .. pide, C.Azul)
	local listo = estado.salto >= pide
	C.boton(c, { Size = OFF(260, 62), Position = U2(0.5, -130, 0, 184) }, if listo then "¡Renacer!" else "Te falta salto", if listo then Color3.fromHex("a640ff") else C.Gris, function()
		pedir("renacer")
	end)
end

local AJUSTES = { { "sonido", "Sonidos" }, { "efectos", "Efectos y partículas" }, { "camara", "Movimiento de cámara" } }
local function aplicarAjustes()
	local a = estado.ajustes
	Sonidos.activo = a.sonido
	Jump.ajustes.efectos, Jump.ajustes.camara = a.efectos, a.camara
	World.efectos = a.efectos
end

local function pintarAjustes(c: any)
	c:ClearAllChildren()
	for i, x in AJUSTES do
		local on = estado.ajustes[x[1]]
		local m = C.marco(c, { Size = U2(1, 0, 0, 62), Position = OFF(0, (i - 1) * 72), BackgroundColor3 = C.Panel2 }, 16)
		C.texto(m, { Size = U2(1, -150, 1, 0), Position = OFF(18, 0), Text = x[2], TextSize = 21, TextXAlignment = Enum.TextXAlignment.Left })
		C.boton(m, { Size = OFF(104, 46), Position = U2(1, -114, 0, 8) }, if on then "Sí" else "No", if on then C.Verde else C.Gris, function()
			pedir("ajuste", x[1])
		end)
	end
end

-- ---------- pantalla principal
local et: { [string]: any } = {}
local TORRE = 340

local function construirHud()
	-- dinero
	local arriba = grupo("Arriba", Vector2.new(330, 58), U2(0.5, 0, 0, 10), Vector2.new(0.5, 0))
	local d = C.marco(arriba, { Name = "Dinero", Size = ESC(1, 1) }, 20, 4)
	C.icono(d, "moneda", 42, OFF(9, 8))
	et.dinero = C.texto(d, { Size = U2(1, -66, 0, 32), Position = OFF(58, 4), TextSize = 29, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.Amarillo })
	et.ps = C.texto(d, { Size = U2(1, -66, 0, 18), Position = OFF(58, 35), TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.Verde })

	-- menú
	local menu = { { "Animales", "pata", C.Rosa }, { "Indice", "libro", C.Azul }, { "Tienda", "tienda", C.Verde }, { "Renacer", "renacer", Color3.fromHex("a640ff") }, { "Ajustes", "ajustes", C.Gris } }
	local izq = grupo("Menu", Vector2.new(146, 254), U2(0, 14, 0.5, -20), Vector2.new(0, 0.5))
	for i, x in menu do
		local b = C.boton(izq, { Name = x[1], Size = OFF(66, 66), Position = OFF(4 + ((i - 1) % 2) * 78, math.floor((i - 1) / 2) * 88) }, "", x[3] :: Color3, function()
			UI.abrir(x[1] :: string)
		end)
		C.icono(b.Cara, x[2] :: string, 34, ESC(0.5, 0.42), Vector2.new(0.5, 0.5))
		C.texto(b, { Size = OFF(86, 18), Position = U2(0.5, -43, 1, -12), Text = if x[1] == "Indice" then "Índice" else x[1], TextSize = 15, ZIndex = 3 })
	end
	local v = C.boton(izq, { Name = "Volver", Size = OFF(66, 66), Position = OFF(82, 176) }, "", Color3.fromHex("ff9b1a"), function()
		pedir("volver")
	end)
	C.icono(v.Cara, "casa", 34, ESC(0.5, 0.42), Vector2.new(0.5, 0.5))
	C.texto(v, { Size = OFF(86, 18), Position = U2(0.5, -43, 1, -12), Text = "Mi base", TextSize = 15, ZIndex = 3 })

	-- torre de biomas: marca tu altura y sirve para elegir hasta dónde saltar
	local der = grupo("Derecha", Vector2.new(156, TORRE + 78), U2(1, -14, 0.44, 0), Vector2.new(1, 0.5))
	local t = C.marco(der, { Name = "Torre", Size = OFF(44, TORRE), Position = OFF(112, 78) }, 14, 4)
	et.tramos = {}
	for b, B in Config.Biomas do
		local s = C.crear("TextButton", { Name = "Bioma" .. b, Text = "", AutoButtonColor = true, BorderSizePixel = 0, BackgroundColor3 = B.color, Size = U2(1, -8, 0, TORRE / 8 - 5), Position = OFF(4, TORRE - b * (TORRE / 8) + 3) }, t)
		C.redondo(s, 9)
		et.tramos[b] = { b = s, candado = C.icono(s, "candado", 20, ESC(0.5, 0.5), Vector2.new(0.5, 0.5)), borde = C.crear("UIStroke", { Thickness = 3, Color = C.Blanco, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Enabled = false }, s) }
		s.Activated:Connect(function()
			if estado and Economy.alturaDeNivel(estado.salto) < B.altura then
				UI.aviso(B.nombre .. " está a " .. Format.miles(B.altura) .. " studs. Mejora tu salto.", "mal")
				return
			end
			Jump.destino = if Jump.destino == b then 0 else b
			UI.aviso(if Jump.destino == 0 then "Saltarás a lo más alto que puedas." else "Saltarás hasta " .. B.nombre .. ".")
			UI.refrescar()
		end)
	end
	et.flecha = C.marco(t, { Name = "Tu", Size = OFF(20, 20), AnchorPoint = Vector2.new(0.5, 0.5), Position = OFF(-6, TORRE), BackgroundColor3 = C.Amarillo, Rotation = 45, ZIndex = 4 }, 4, 3)
	local a = C.marco(der, { Name = "Altura", Size = OFF(156, 66) }, 16, 4)
	et.altura = C.texto(a, { Size = U2(1, -12, 0, 30), Position = OFF(6, 5), TextSize = 23 })
	et.record = C.texto(a, { Size = U2(1, -12, 0, 20), Position = OFF(6, 38), TextSize = 15, TextColor3 = C.Amarillo })

	-- mejora de salto siempre a mano
	local abajo = grupo("Abajo", Vector2.new(420, 74), U2(0.5, 0, 1, -12), Vector2.new(0.5, 1))
	local s = C.marco(abajo, { Name = "Salto", Size = ESC(1, 1) }, 20, 4)
	et.nivel = C.texto(s, { Size = OFF(170, 28), Position = OFF(16, 9), TextSize = 22, TextXAlignment = Enum.TextXAlignment.Left })
	et.llega = C.texto(s, { Size = OFF(178, 22), Position = OFF(16, 39), TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromHex("d8d0f0") })
	et.mejorar, et.precio = C.boton(s, { Name = "Mejorar", Size = OFF(150, 56), Position = OFF(194, 9) }, "", C.Verde, function()
		pedir("salto", 1)
	end)
	C.boton(s, { Name = "Diez", Size = OFF(58, 56), Position = OFF(352, 9) }, "x10", Color3.fromHex("a640ff"), function()
		pedir("salto", 10)
	end)

	avisos = grupo("Avisos", Vector2.new(440, 220), ESC(0.5, 0.14), Vector2.new(0.5, 0))
	avisos.ZIndex = 7
	C.crear("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, avisos)
	et.zona = C.texto(grupo("Letrero", Vector2.new(700, 70), ESC(0.5, 0.3), Vector2.new(0.5, 0.5)), { Name = "Zona", Size = OFF(700, 70), TextSize = 56, TextTransparency = 1 })
	et.zona.UIStroke.Transparency = 1
end

function UI.refrescar()
	if not estado then
		return
	end
	local d = dinero()
	et.dinero.Text = "$" .. Format.corto(d)
	et.ps.Text = "+$" .. Format.corto((jugador:GetAttribute("PorSegundo") or 0) :: number) .. "/s   Por cobrar $" .. Format.corto((jugador:GetAttribute("Pendiente") or 0) :: number)
	local tope = estado.salto >= Config.Salto.nivelMax
	local c = Economy.costeSalto(estado.salto)
	et.nivel.Text = "Salto nivel " .. estado.salto
	local alcanza = Economy.alturaDeNivel(estado.salto)
	et.llega.Text = "Llega a " .. Format.miles(alcanza)
	et.precio.Text = if tope then "Máximo" else "$" .. Format.corto(c)
	C.pintar(et.mejorar, if d >= c and not tope then C.Verde else C.Gris)
	for b, x in et.tramos do
		local libre = alcanza >= Config.Biomas[b].altura
		x.candado.Visible = not libre
		x.b.BackgroundColor3 = if libre then Config.Biomas[b].color else Config.Biomas[b].color:Lerp(C.Tinta, 0.72)
		x.borde.Enabled = Jump.destino == b
	end
	if abierto then
		paneles[abierto].pintar()
	end
end

local function pintarAltura()
	local h = Jump.altura
	et.altura.Text = Format.miles(h) .. " studs"
	et.record.Text = "Récord " .. Format.miles(math.max(h, (jugador:GetAttribute("Record") or 0) :: number))
	local B = Config.Biomas
	local y = TORRE
	for b = #B, 1, -1 do
		if h >= B[b].altura then
			local sig = B[b + 1] and B[b + 1].altura or B[b].altura + 20000
			y = TORRE - (b - 1 + math.clamp((h - B[b].altura) / (sig - B[b].altura), 0, 1)) * TORRE / 8
			break
		end
	end
	et.flecha.Position = OFF(-6, y)
end

-- Ventana grande cuando descubres un animal nuevo.
function UI.nuevo(id: string)
	local a = Economy.PorId[id]
	local r = Config.Rarezas[a.rareza]
	local f = C.marco(gui, { Name = "Nuevo", Size = OFF(290, 330), Position = ESC(0.5, 0.46), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = r.color:Lerp(C.Tinta, 0.5), ZIndex = 8 }, 26)
	C.borde(f, 6, r.color)
	C.texto(f, { Size = U2(1, 0, 0, 44), Position = OFF(0, 8), Text = "¡Nuevo animal!", TextSize = 32, TextColor3 = C.Amarillo, ZIndex = 9 })
	C.visor(f, id, { Size = U2(1, -20, 0, 190), Position = OFF(10, 50), ZIndex = 9 })
	C.texto(f, { Size = U2(1, -10, 0, 34), Position = OFF(5, 242), Text = a.nombre, TextSize = 26, ZIndex = 9 })
	C.texto(f, { Size = U2(1, 0, 0, 24), Position = OFF(0, 276), Text = r.nombre .. "  $" .. Format.corto(Economy.ingreso(id)) .. "/s", TextSize = 20, TextColor3 = r.color:Lerp(C.Blanco, 0.4), ZIndex = 9 })
	local e = C.crear("UIScale", { Scale = 0 }, f)
	TweenService:Create(e, TweenInfo.new(0.45, Enum.EasingStyle.Back), { Scale = escala }):Play()
	task.delay(2.6, function()
		TweenService:Create(e, TweenInfo.new(0.2), { Scale = 0 }):Play()
		task.wait(0.22)
		f:Destroy()
	end)
end

local function anunciarZona(b: number)
	local z = et.zona
	z.Text = Config.Biomas[b].nombre
	z.TextColor3 = Config.Biomas[b].color:Lerp(C.Blanco, 0.35)
	for _, x in { { z, "TextTransparency" }, { z.UIStroke, "Transparency" } } do
		TweenService:Create(x[1] :: any, TweenInfo.new(0.3), { [x[2] :: string] = 0 }):Play()
	end
	task.delay(1.6, function()
		if z.Text == Config.Biomas[b].nombre then
			for _, x in { { z, "TextTransparency" }, { z.UIStroke, "Transparency" } } do
				TweenService:Create(x[1] :: any, TweenInfo.new(0.6), { [x[2] :: string] = 1 }):Play()
			end
		end
	end)
end

function UI.recibir(nuevo: any)
	estado = nuevo
	aplicarAjustes()
	UI.refrescar()
end

function UI.iniciar()
	gui = C.crear("ScreenGui", { Name = "Juego", ResetOnSpawn = false, IgnoreGuiInset = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, nil)
	hud = C.crear("Frame", { Name = "HUD", BackgroundTransparency = 1, Size = ESC(1, 1) }, gui)
	fondo = C.crear("TextButton", { Name = "Fondo", Text = "", AutoButtonColor = false, BackgroundColor3 = C.Tinta, BackgroundTransparency = 0.45, Size = ESC(1, 1), Visible = false, ZIndex = 4, Selectable = false }, gui)
	fondo.Activated:Connect(function()
		UI.abrir(nil)
	end)
	construirHud()
	panel("Animales", "Mis animales", C.Rosa, Vector2.new(704, 500), pintarAnimales)
	panel("Indice", "Índice de animales", C.Azul, Vector2.new(740, 590), pintarIndice)
	panel("Tienda", "Tienda", C.Verde, Vector2.new(640, 440), pintarTienda)
	panel("Renacer", "Renacer", Color3.fromHex("a640ff"), Vector2.new(560, 336), pintarRenacer)
	panel("Ajustes", "Ajustes", C.Gris, Vector2.new(500, 300), pintarAjustes)
	gui.Parent = jugador:WaitForChild("PlayerGui")

	local cam = workspace.CurrentCamera
	local function escalar()
		local v = gui.AbsoluteSize
		escala = math.clamp(math.min(v.X / 1180, v.Y / 660), 0.45, 1.5)
		for _, e in escalables do
			e.Scale = escala
		end
		for _, p in paneles do
			p.marco.UIScale.Scale = escala
		end
	end
	cam:GetPropertyChangedSignal("ViewportSize"):Connect(escalar)
	escalar()

	Remotes.Estado.OnClientEvent:Connect(UI.recibir)
	Remotes.Aviso.OnClientEvent:Connect(UI.aviso)
	Remotes.Efecto.OnClientEvent:Connect(function(tipo: string, x: any, esNuevo: any)
		if tipo == "cobro" then
			Sonidos.tocar("cobro", 1.4)
			UI.aviso("+$" .. Format.corto(x))
		elseif tipo == "captura" then
			Sonidos.tocar("captura", 1 + Economy.PorId[x].rareza * 0.08)
			if esNuevo then
				UI.nuevo(x)
			else
				UI.aviso("Atrapaste " .. Economy.PorId[x].nombre)
			end
		end
	end)
	for _, a in { "Dinero", "Pendiente", "PorSegundo" } do
		jugador:GetAttributeChangedSignal(a):Connect(UI.refrescar)
	end
	RunService.RenderStepped:Connect(pintarAltura)
	World.alCambiar = anunciarZona

	local teclas: { { any } } = {
		{ "Animales", Enum.KeyCode.One, Enum.KeyCode.DPadLeft }, { "Indice", Enum.KeyCode.Two, Enum.KeyCode.DPadRight },
		{ "Tienda", Enum.KeyCode.Three, Enum.KeyCode.DPadUp }, { "Renacer", Enum.KeyCode.Four }, { "Ajustes", Enum.KeyCode.Five },
	}
	for _, k in teclas do
		ContextActionService:BindAction("Panel" .. k[1], function(_, fase)
			if fase == Enum.UserInputState.Begin and not (abierto and UserInputService:GetLastInputType() == Enum.UserInputType.Gamepad1) then
				UI.abrir(k[1])
				return Enum.ContextActionResult.Sink
			end
			return Enum.ContextActionResult.Pass
		end, false, table.unpack(k, 2))
	end
	ContextActionService:BindAction("SubirSalto", function(_, fase)
		if fase == Enum.UserInputState.Begin and not abierto then
			pedir("salto", 1)
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.Q, Enum.KeyCode.DPadDown)
	ContextActionService:BindAction("Cerrar", function(_, fase)
		if fase == Enum.UserInputState.Begin and abierto then
			UI.abrir(nil)
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.ButtonB)
	pedir("listo")
end

return UI
