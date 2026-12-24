--!strict
-- Interfaz completa: dinero, altura, torre de biomas, animales, índice, tienda, renacer y ajustes.
local CollectionService = game:GetService("CollectionService")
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
local HeightMap = require(RS.Shared.HeightMap)
local Remotes = require(RS.Shared.Remotes)
local C = require(script.Parent.Componentes)
local Jump = require(script.Parent.JumpController)
local World = require(script.Parent.WorldController)
local Sonidos = require(script.Parent.Sonidos)
local AnimalController = require(script.Parent.AnimalController)
local DecorController = require(script.Parent.DecorController)
local Calidad = require(script.Parent.Calidad)
local Exploracion = require(script.Parent.ExplorationController)
local Ambiente = require(script.Parent.AmbientController)
local Cine = require(script.Parent.CinematicController)
local EventController = require(script.Parent.EventController)
local SurfaceController = require(script.Parent.SurfaceController)
local jugador = Players.LocalPlayer
local UI = {}

local U2, OFF, ESC = UDim2.new, UDim2.fromOffset, UDim2.fromScale
local estado: any = nil
local gui: any, hud: any, fondo: any, avisos: any
local paneles: { [string]: { marco: any, cuerpo: any, pintar: () -> (), firma: string } } = {}
local abierto: string? = nil
local escala = 1
local escalables: { any } = {}
local et: { [string]: any } = {}
local mostrado = 0
local pestanaLogros = "logros"
local pestanaEstilo = "estela"
-- filtros del inventario. rareza/bioma 0 = todos; mut "" = todas, "no" = sin mutación
local filtro = { texto = "", rareza = 0, bioma = 0, mut = "", favoritos = false, orden = "ingresos" }
local topeTarjetas = 30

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

-- Ventana de confirmación. dibujar(marco) puede añadir una vista previa en los `alto` píxeles centrales.
local dialogo: any = nil
local function cerrarDialogo()
	if dialogo then
		dialogo:Destroy()
		dialogo = nil
	end
end
local function confirmar(titulo: string, texto: string, boton: string, color: Color3, f: () -> (), alto: number?, dibujar: ((any) -> ())?)
	cerrarDialogo()
	local extra = alto or 0
	local d = C.crear("TextButton", { Name = "Confirmar", Text = "", AutoButtonColor = false, BackgroundColor3 = C.Tinta, BackgroundTransparency = 0.35, Size = ESC(1, 1), ZIndex = 12, Selectable = false }, gui)
	dialogo = d
	local m = C.marco(d, { Name = "Ventana", Size = OFF(500, 212 + extra), Position = ESC(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5) }, 22, 4)
	C.degradado(m, C.Blanco, Color3.fromRGB(205, 196, 235))
	C.crear("UIScale", { Scale = escala }, m)
	C.texto(m, { Size = U2(1, -30, 0, 40), Position = OFF(15, 14), Text = titulo, TextSize = 29, TextColor3 = C.Amarillo })
	if dibujar then
		dibujar(C.crear("Frame", { Name = "Vista", BackgroundTransparency = 1, Size = U2(1, -30, 0, extra), Position = OFF(15, 58) }, m))
	end
	C.texto(m, { Size = U2(1, -40, 0, 70), Position = OFF(20, 58 + extra), Text = texto, TextSize = 19 })
	local no = C.boton(m, { Name = "No", Size = OFF(210, 56), Position = OFF(30, 140 + extra) }, "Cancelar", C.Gris, cerrarDialogo)
	C.boton(m, { Name = "Si", Size = OFF(210, 56), Position = OFF(260, 140 + extra) }, boton, color, function()
		cerrarDialogo()
		f()
	end)
	if UserInputService.GamepadEnabled then
		GuiService.SelectedObject = no
	end
end

function UI.abrir(nombre: string?)
	cerrarDialogo()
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
	C.degradado(m, C.Blanco, Color3.fromRGB(205, 196, 235))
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
	local a, mut = Economy.leer(id)
	assert(a, "animal desconocido")
	local r = Config.Rarezas[a.rareza]
	local f = C.marco(padre, { Name = id, LayoutOrder = orden, BackgroundColor3 = if visible then r.color:Lerp(C.Tinta, 0.45) else C.Tinta }, 16)
	C.borde(f, 3, if not visible then C.Gris elseif mut then mut.color else r.color)
	C.degradado(f, C.Blanco, Color3.fromRGB(170, 160, 200))
	C.visor(f, id, { Size = U2(1, -8, 0, 96), Position = OFF(4, 4) }, not visible)
	C.texto(f, { Name = "Nombre", Size = U2(1, -8, 0, 34), Position = OFF(4, 100), Text = if visible then a.nombre else "???", TextSize = 16 })
	if mut then
		local c = C.marco(f, { Size = OFF(72, 20), Position = OFF(6, 6), BackgroundColor3 = mut.color, ZIndex = 2 }, 8)
		C.texto(c, { Size = ESC(1, 1), Text = mut.nombre, TextSize = 13, ZIndex = 3 })
	end
	C.texto(f, { Name = "Rareza", Size = U2(1, -8, 0, 18), Position = OFF(4, 134), Text = r.nombre, TextSize = 14, TextColor3 = r.color:Lerp(C.Blanco, 0.35) })
	return f
end

local TILDES = { ["á"] = "a", ["é"] = "e", ["í"] = "i", ["ó"] = "o", ["ú"] = "u", ["ü"] = "u", ["Á"] = "a", ["É"] = "e", ["Í"] = "i", ["Ó"] = "o", ["Ú"] = "u" }
local function llano(t: string): string
	for a, b in TILDES do
		t = string.gsub(t, a, b)
	end
	return string.lower(t)
end

function UI.pasa(id: string): boolean
	local a, m = Economy.leer(id)
	if not a then
		return false
	end
	return (filtro.rareza == 0 or a.rareza == filtro.rareza)
		and (filtro.bioma == 0 or a.bioma == filtro.bioma)
		and (filtro.mut == "" or (filtro.mut == "no" and m == nil) or (m ~= nil and m.id == filtro.mut))
		and (not filtro.favoritos or estado.favoritos[id] == true)
		and (filtro.texto == "" or string.find(llano(Economy.nombre(id)), llano(filtro.texto), 1, true) ~= nil)
end

local function ordenar(l: { any })
	table.sort(l, function(x, y)
		local a, b = Economy.leer(x.id) :: any, Economy.leer(y.id) :: any
		if filtro.orden == "rareza" and a.rareza ~= b.rareza then
			return a.rareza > b.rareza
		elseif filtro.orden == "nombre" and a.nombre ~= b.nombre then
			return llano(a.nombre) < llano(b.nombre)
		elseif x.v ~= y.v then
			return x.v > y.v
		end
		return tostring(x.h or x.id) < tostring(y.h or y.id)
	end)
end

-- Lista de opciones que se abre sobre el panel.
local function elegir(c: any, titulo: string, opciones: { any }, actual: any, f: (any) -> ())
	local viejo = c:FindFirstChild("Opciones")
	if viejo then
		viejo:Destroy()
		return
	end
	local filas = math.ceil(#opciones / 3)
	local m = C.marco(c, { Name = "Opciones", Size = OFF(500, 56 + filas * 54), Position = U2(0.5, -250, 0, 92), BackgroundColor3 = C.Tinta, ZIndex = 6 }, 18, 4)
	C.texto(m, { Size = U2(1, 0, 0, 34), Position = OFF(0, 8), Text = titulo, TextSize = 22, TextColor3 = C.Amarillo })
	for i, o in opciones do
		C.boton(m, { Size = OFF(150, 46), Position = OFF(14 + (i - 1) % 3 * 160, 48 + math.floor((i - 1) / 3) * 54) }, o[2], if o[1] == actual then C.Verde else o[3] or C.Panel2, function()
			m:Destroy()
			f(o[1])
			topeTarjetas = 30
			paneles.Animales.pintar()
		end)
	end
end

local function mutNombre(id: string): string
	return if id == "" then "todas" elseif id == "no" then "ninguna" else Economy.Mutacion[id].nombre
end
local ORDEN = { ingresos = "ingresos", rareza = "rareza", nombre = "nombre" }

local function barraAnimales(c: any)
	local b = C.crear("Frame", { Name = "Barra", BackgroundTransparency = 1, Size = U2(1, 0, 0, 90) }, c)
	local caja = C.marco(b, { Size = OFF(236, 40), BackgroundColor3 = C.Tinta }, 12, 3)
	local t = C.crear("TextBox", { Name = "Buscar", BackgroundTransparency = 1, Size = U2(1, -20, 1, 0), Position = OFF(10, 0), Font = C.Fuente, TextSize = 19, TextColor3 = C.Blanco, PlaceholderText = "Buscar animal...", PlaceholderColor3 = Color3.fromHex("a79fc6"), Text = filtro.texto, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left }, caja)
	t:GetPropertyChangedSignal("Text"):Connect(function()
		filtro.texto = string.sub(t.Text, 1, 30)
		topeTarjetas = 30
		paneles.Animales.pintar()
	end)
	C.boton(b, { Size = OFF(196, 42), Position = OFF(248, 0) }, "Poner los mejores", C.Azul, function()
		pedir("mejores")
	end)
	C.boton(b, { Size = OFF(186, 42), Position = OFF(454, 0) }, "Vender repetidos", C.Verde, function()
		-- misma cuenta que hará el servidor: se enseña antes de vender
		local venta, n, total, fusionables = Economy.repetidos(estado)
		if n == 0 then
			UI.aviso("No hay repetidos sueltos que vender.", "mal")
			return
		end
		local nombres = {}
		for id, k in venta do
			table.insert(nombres, k .. " " .. Economy.nombre(id))
		end
		table.sort(nombres)
		local mas = #nombres - 4
		confirmar("¿Vender " .. n .. (if n == 1 then " repetido?" else " repetidos?"), table.concat(nombres, ", ", 1, math.min(4, #nombres)) .. (if mas > 0 then " y " .. mas .. " más" else "") .. ".\n" .. (if fusionables > 0 then "¡Ojo! Con " .. fusionables .. " de ellos podrías fusionar. Resérvalos con las flechas." else "No toca favoritos ni reservados."), "Vender $" .. Format.corto(total), C.Verde, function()
			pedir("repetidos")
		end)
	end)
	et.fOrden = select(2, C.boton(b, { Size = OFF(182, 42), Position = OFF(650, 0) }, "", C.Panel2, function()
		elegir(c, "Ordenar por", { { "ingresos", "Ingresos" }, { "rareza", "Rareza" }, { "nombre", "Nombre" } }, filtro.orden, function(x)
			filtro.orden = x
		end)
	end))
	et.fRareza = select(2, C.boton(b, { Size = OFF(196, 38), Position = OFF(0, 48) }, "", C.Panel2, function()
		local o: { any } = { { 0, "Todas" } }
		for i, r in Config.Rarezas do
			table.insert(o, { i, r.nombre, r.color:Lerp(C.Tinta, 0.35) })
		end
		elegir(c, "Rareza", o, filtro.rareza, function(x)
			filtro.rareza = x
		end)
	end))
	et.fBioma = select(2, C.boton(b, { Size = OFF(226, 38), Position = OFF(206, 48) }, "", C.Panel2, function()
		local o: { any } = { { 0, "Todos" } }
		for i, B in Config.Biomas do
			table.insert(o, { i, if i == 8 then "Secreta" else B.nombre, B.color:Lerp(C.Tinta, 0.35) })
		end
		elegir(c, "Bioma", o, filtro.bioma, function(x)
			filtro.bioma = x
		end)
	end))
	et.fMut = select(2, C.boton(b, { Size = OFF(206, 38), Position = OFF(442, 48) }, "", C.Panel2, function()
		local o: { any } = { { "", "Todas" }, { "no", "Ninguna" } }
		for _, m in Config.Mutaciones do
			table.insert(o, { m.id, m.nombre, m.color:Lerp(C.Tinta, 0.35) })
		end
		elegir(c, "Mutación", o, filtro.mut, function(x)
			filtro.mut = x
		end)
	end))
	et.fFav = C.boton(b, { Size = OFF(174, 38), Position = OFF(658, 48) }, "Solo favoritos", C.Panel2, function()
		filtro.favoritos = not filtro.favoritos
		topeTarjetas = 30
		paneles.Animales.pintar()
	end)
	for _, l in { et.fOrden, et.fRareza, et.fBioma, et.fMut, et.fFav.Cara.Texto } do
		l.TextSize = 17
	end
end

-- Botón pequeño con icono. Encendido = color, apagado = gris.
local function boton3(padre: any, i: number, n: number, y: number, icono: string, on: boolean, color: Color3, f: () -> ())
	local b = C.boton(padre, { Name = icono, Size = U2(1 / n, -8, 0, 38), Position = U2((i - 1) / n, 4, 0, y) }, "", if on then color else C.Gris, f)
	C.icono(b.Cara, icono, 22, ESC(0.5, 0.5), Vector2.new(0.5, 0.5))
end

local function verFusion(id: string)
	local sig = Economy.siguiente(id) :: string
	local _, m = Economy.leer(sig)
	assert(m, "sin mutación")
	local mult = estado.multiplicador
	confirmar("¿Fusionar " .. Config.Fusion.cantidad .. " iguales?", "Gastas " .. Config.Fusion.cantidad .. " " .. Economy.nombre(id) .. " y consigues 1 " .. Economy.nombre(sig) .. ", que ocupa un solo espacio en tu base.", "Fusionar", m.color:Lerp(C.Tinta, 0.2), function()
		pedir("fusionar", id)
	end, 190, function(v)
		for k = 0, Config.Fusion.cantidad - 1 do
			C.visor(v, id, { Size = OFF(92, 80), Position = OFF(4 + k % 2 * 92, math.floor(k / 2) * 80) })
		end
		C.icono(v, "salto", 48, OFF(224, 82), Vector2.new(0.5, 0.5)).Rotation = 90
		C.visor(v, sig, { Size = OFF(196, 164), Position = OFF(264, 0) })
		C.texto(v, { Size = OFF(190, 24), Position = OFF(0, 166), Text = "$" .. Format.corto(Economy.ingreso(id) * mult) .. "/s cada uno", TextSize = 17, TextColor3 = C.Verde })
		C.texto(v, { Size = OFF(196, 24), Position = OFF(264, 166), Text = "$" .. Format.corto(Economy.ingreso(sig) * mult) .. "/s", TextSize = 22, TextColor3 = C.Verde })
	end)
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
	for _, campo in { "favoritos", "reservas" } do
		for id in estado[campo] do
			table.insert(ids, campo .. id)
		end
	end
	table.sort(ids)
	local firma = table.concat({ table.concat(ids, ","), estado.espacios, estado.mascota, filtro.texto, filtro.rareza, filtro.bioma, filtro.mut, tostring(filtro.favoritos), filtro.orden, topeTarjetas, estado.multiplicador }, "|")
	if firma == p.firma then
		return
	end
	p.firma = firma
	-- la barra no se rehace: así no se pierde el foco al escribir en el buscador
	if not c:FindFirstChild("Barra") then
		barraAnimales(c)
	end
	et.fOrden.Text = "Orden: " .. ORDEN[filtro.orden]
	et.fRareza.Text = "Rareza: " .. (if filtro.rareza == 0 then "todas" else Config.Rarezas[filtro.rareza].nombre)
	et.fBioma.Text = "Bioma: " .. (if filtro.bioma == 0 then "todos" elseif filtro.bioma == 8 then "Secreta" else Config.Biomas[filtro.bioma].nombre)
	et.fMut.Text = "Mutación: " .. mutNombre(filtro.mut)
	C.pintar(et.fFav, if filtro.favoritos then C.Rosa else C.Panel2)
	local vieja = c:FindFirstChild("Lista")
	local bajada = vieja and vieja.CanvasPosition or Vector2.zero
	if vieja then
		vieja:Destroy()
	end
	local s = lista(c, { Name = "Lista", Size = U2(1, 0, 1, -96), Position = OFF(0, 96) })
	C.crear("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, s)
	local GRIS = Color3.fromHex("c9c0e6")
	local function seccion(orden: number, titulo: string, alto: number, n: number): any
		C.texto(s, { Size = U2(1, -12, 0, 26), Text = titulo, TextSize = 21, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = orden })
		local g = C.crear("Frame", { BackgroundTransparency = 1, Size = U2(1, -14, 0, math.ceil(n / 5) * (alto + 10) + 8), LayoutOrder = orden + 2 }, s)
		C.crear("UIGridLayout", { CellSize = OFF(152, alto), CellPadding = OFF(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }, g)
		C.crear("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 8) }, g)
		return g
	end
	local function comunes(t: any, id: string, y: number, conReserva: boolean)
		local n = if conReserva then 3 else 2
		boton3(t, 1, n, y, "candado", estado.favoritos[id] == true, C.Rosa, function()
			pedir("favorito", id)
		end)
		if conReserva then
			boton3(t, 2, n, y, "fusion", estado.reservas[id] == true, Color3.fromHex("a640ff"), function()
				pedir("reservar", id)
			end)
		end
		boton3(t, n, n, y, "pata", estado.mascota == id, C.Azul, function()
			pedir("mascota", id)
		end)
	end
	local puestos, n = {}, 0
	for h, id in estado.colocados do
		n += 1
		if UI.pasa(id) then
			table.insert(puestos, { h = h, id = id, v = Economy.ingreso(id) })
		end
	end
	ordenar(puestos)
	local g = seccion(1, "En tu base (" .. n .. "/" .. estado.espacios .. ")", 264, #puestos)
	for i, x in puestos do
		local t = tarjeta(g, x.id, i, true)
		C.texto(t, { Size = U2(1, 0, 0, 20), Position = OFF(0, 153), Text = "$" .. Format.corto(x.v * estado.multiplicador) .. "/s", TextSize = 17, TextColor3 = C.Verde })
		C.boton(t, { Size = U2(1, -16, 0, 40), Position = OFF(8, 176) }, "Guardar", C.Azul, function()
			pedir("guardar", x.h)
		end)
		comunes(t, x.id, 220, false)
	end
	local bolsa, total = {}, 0
	for id, k in estado.mochila do
		total += k
		if UI.pasa(id) then
			table.insert(bolsa, { id = id, n = k, v = Economy.ingreso(id) })
		end
	end
	ordenar(bolsa)
	local muestra = math.min(#bolsa, topeTarjetas)
	local g2 = seccion(5, "Mochila (" .. total .. "/" .. Config.Base.mochilaMax .. ")", 306, muestra)
	C.texto(s, { Size = U2(1, -12, 0, 20), Text = "Candado: favorito, no se vende ni fusiona.  Flechas: reservado para fusionar.  Huella: te acompaña.", TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = GRIS, LayoutOrder = 6 })
	for i = 1, muestra do
		local x = bolsa[i]
		local fav = estado.favoritos[x.id] == true
		local t = tarjeta(g2, x.id, i, true)
		C.texto(t, { Size = OFF(50, 24), Position = U2(1, -54, 0, 4), Text = "x" .. x.n, TextSize = 20, ZIndex = 2 })
		C.texto(t, { Size = U2(1, 0, 0, 20), Position = OFF(0, 153), Text = "$" .. Format.corto(x.v * estado.multiplicador) .. "/s", TextSize = 17, TextColor3 = C.Verde })
		local _, l1 = C.boton(t, { Size = U2(0.5, -9, 0, 40), Position = OFF(6, 176) }, "Poner", C.Azul, function()
			pedir("colocar", x.id)
		end)
		local precio = Format.corto(Economy.precioVenta(x.id))
		local _, l2 = C.boton(t, { Size = U2(0.5, -9, 0, 40), Position = U2(0.5, 3, 0, 176) }, "$" .. precio, if fav then C.Gris else C.Verde, function()
			if fav then
				UI.aviso("Es favorito: quita el candado para venderlo.", "mal")
				return
			end
			confirmar("¿Vender 1 " .. Economy.nombre(x.id) .. "?", "Te quedarán " .. x.n - 1 .. " en la mochila. No se puede deshacer.", "Vender $" .. precio, C.Verde, function()
				pedir("vender", x.id)
			end)
		end)
		l1.TextSize, l2.TextSize = 16, 15
		local sig = Economy.siguiente(x.id)
		local _, sm = Economy.leer(sig or x.id)
		if sig and sm then
			local puede = x.n >= Config.Fusion.cantidad and not fav
			local _, l3 = C.boton(t, { Size = U2(1, -12, 0, 38), Position = OFF(6, 220) }, if x.n >= Config.Fusion.cantidad then "Fusionar a " .. sm.nombre else x.n .. "/" .. Config.Fusion.cantidad .. " para " .. sm.nombre, if puede then sm.color:Lerp(C.Tinta, 0.2) else C.Gris, function()
				if fav then
					UI.aviso("Es favorito: quita el candado para fusionarlo.", "mal")
				elseif puede then
					verFusion(x.id)
				else
					UI.aviso("Necesitas " .. Config.Fusion.cantidad .. " iguales en la mochila.", "mal")
				end
			end)
			l3.TextSize = 14
		end
		comunes(t, x.id, 262, true)
	end
	if #bolsa > muestra then
		C.boton(s, { Size = OFF(260, 46), LayoutOrder = 9 }, "Ver más (" .. #bolsa - muestra .. ")", C.Azul, function()
			topeTarjetas += 30
			paneles.Animales.pintar()
		end)
	elseif #bolsa == 0 then
		C.texto(s, { Size = U2(1, -12, 0, 40), Text = if total == 0 then "Vacía. Los animales que no quepan en tu base irán aquí." else "Ningún animal de la mochila cumple los filtros.", TextSize = 17, TextColor3 = GRIS, LayoutOrder = 8 })
	end
	s.CanvasPosition = bajada
end

local function progreso(padre: any, props: any, parte: number, texto: string, color: Color3): any
	local f = C.marco(padre, props, 10, 3)
	f.BackgroundColor3 = C.Tinta
	local b = C.marco(f, { Name = "Barra", Size = ESC(math.clamp(parte, 0, 1), 1), BackgroundColor3 = color }, 10)
	b.Visible = parte > 0
	C.texto(f, { Name = "Texto", Size = ESC(1, 1), Text = texto, TextSize = 17, ZIndex = 2 })
	return f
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
		if not listo then
			pedir("renacer") -- el servidor explica cuánto falta
			return
		end
		confirmar("¿Seguro que quieres renacer?", "Pierdes $" .. Format.corto(dinero()) .. " y tus " .. estado.salto .. " niveles de salto.\nGanarás x" .. (1 + (r + 1) * Config.Rebirth.bonus) .. " de dinero para siempre.", "Renacer", Color3.fromHex("a640ff"), function()
			pedir("renacer")
		end)
	end)
end

local function hora(seg: number): string
	return math.floor(seg / 3600) .. " h " .. math.floor(seg % 3600 / 60) .. " min"
end

local MISION = {}
for _, m in Config.Misiones.lista do
	MISION[m.id] = m
end

local function pintarMisiones(c: any)
	local firma = {}
	for _, m in estado.misiones.lista do
		table.insert(firma, m.id .. math.floor(m.n) .. tostring(m.reclamada))
	end
	local f = table.concat(firma, ",") .. math.floor(os.time() / 60)
	if f == paneles.Misiones.firma then
		return
	end
	paneles.Misiones.firma = f
	c:ClearAllChildren()
	C.texto(c, { Size = U2(1, 0, 0, 24), Text = "Misiones nuevas en " .. hora(86400 - os.time() % 86400), TextSize = 18, TextColor3 = Color3.fromHex("d8d0f0") })
	for i, m in estado.misiones.lista do
		local d = MISION[m.id]
		local lista_ = m.n >= m.meta
		local q = C.marco(c, { Size = U2(1, 0, 0, 86), Position = OFF(0, 32 + (i - 1) * 96), BackgroundColor3 = C.Panel2 }, 16)
		C.texto(q, { Size = U2(1, -220, 0, 30), Position = OFF(16, 10), Text = string.format(d.texto, Format.miles(m.meta)), TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left })
		progreso(q, { Size = U2(1, -226, 0, 26), Position = OFF(16, 46) }, m.n / m.meta, Format.miles(math.floor(m.n)) .. "/" .. Format.miles(m.meta), C.Azul)
		C.icono3d(q, "estrella", 34, U2(1, -196, 0, 26))
		C.texto(q, { Size = OFF(34, 30), Position = U2(1, -164, 0, 28), Text = tostring(d.estrellas), TextSize = 22, TextColor3 = C.Amarillo })
		C.boton(q, { Size = OFF(118, 54), Position = U2(1, -128, 0, 16) }, if m.reclamada then "Hecha" elseif lista_ then "Reclamar" else "En curso", if lista_ and not m.reclamada then C.Verde else C.Gris, function()
			pedir("mision", i)
		end)
	end
end

local function valorLogro(dato: string): number
	if dato == "indice" or dato == "tesoros" then
		return Economy.contar(estado[dato])
	elseif dato == "record" then
		return math.max(estado.record or 0, (jugador:GetAttribute("Record") or 0) :: number)
	end
	return estado[dato] or 0
end

local function pintarLogros(c: any)
	local f = { pestanaLogros, estado.titulo }
	for _, l in Config.Logros do
		table.insert(f, tostring(estado.logros[l.id]) .. math.floor(math.min(l.meta, valorLogro(l.dato)) / l.meta * 40))
	end
	for t in estado.titulos do
		table.insert(f, t)
	end
	local firma = table.concat(f, ",")
	if firma == paneles.Logros.firma then
		return
	end
	paneles.Logros.firma = firma
	c:ClearAllChildren()
	for i, x in { { "logros", "Logros" }, { "titulos", "Títulos" } } do
		C.boton(c, { Size = OFF(170, 44), Position = OFF((i - 1) * 182, 0) }, x[2], if pestanaLogros == x[1] then C.Amarillo else C.Panel2, function()
			pestanaLogros = x[1]
			paneles.Logros.pintar()
		end)
	end
	local s = lista(c, { Size = U2(1, 0, 1, -54), Position = OFF(0, 54) })
	C.crear("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, s)
	if pestanaLogros == "logros" then
		for i, l in Config.Logros do
			local v = valorLogro(l.dato)
			local hecho, listo_ = estado.logros[l.id] == true, v >= l.meta
			local q = C.marco(s, { Size = U2(1, -14, 0, 74), BackgroundColor3 = if hecho then Color3.fromHex("2d4a3a") else C.Panel2, LayoutOrder = if listo_ and not hecho then i elseif hecho then 200 + i else 100 + i }, 14)
			C.texto(q, { Size = U2(1, -220, 0, 26), Position = OFF(14, 6), Text = l.nombre .. (if l.titulo then "  (título: " .. l.titulo .. ")" else ""), TextSize = 19, TextXAlignment = Enum.TextXAlignment.Left })
			progreso(q, { Size = U2(1, -226, 0, 24), Position = OFF(14, 40) }, v / l.meta, l.texto .. "  " .. Format.miles(math.min(v, l.meta)) .. "/" .. Format.miles(l.meta), if hecho then C.Verde else C.Azul)
			C.icono3d(q, "estrella", 30, U2(1, -194, 0, 22))
			C.texto(q, { Size = OFF(40, 30), Position = U2(1, -164, 0, 22), Text = tostring(l.estrellas), TextSize = 20, TextColor3 = C.Amarillo })
			C.boton(q, { Size = OFF(112, 48), Position = U2(1, -120, 0, 13) }, if hecho then "Hecho" elseif listo_ then "Reclamar" else "En curso", if listo_ and not hecho then C.Verde else C.Gris, function()
				pedir("logro", l.id)
			end)
		end
	else
		local hay = 0
		for t in estado.titulos do
			hay += 1
			local puesto = estado.titulo == t
			local q = C.marco(s, { Size = U2(1, -14, 0, 58), BackgroundColor3 = C.Panel2, LayoutOrder = hay }, 14)
			local l = C.texto(q, { Size = U2(1, -160, 1, 0), Position = OFF(16, 0), Text = t, TextSize = 24, TextXAlignment = Enum.TextXAlignment.Left })
			C.degradado(l, Color3.fromHex("fff3a8"), Color3.fromHex("ff9b1a"))
			C.boton(q, { Size = OFF(124, 44), Position = U2(1, -132, 0, 7) }, if puesto then "Quitar" else "Usar", if puesto then C.Rosa else C.Verde, function()
				pedir("titulo", t)
			end)
		end
		if hay == 0 then
			C.texto(s, { Size = U2(1, -14, 0, 60), Text = "Aún no tienes títulos. Se ganan con logros y completando biomas.", TextSize = 19 })
		end
	end
end

local function pintarRanking(c: any)
	local datos = World.clasificacion
	local f = {}
	for t, l in datos do
		for _, x in l do
			table.insert(f, t .. x.n .. x.v)
		end
	end
	table.sort(f)
	local firma = table.concat(f, ",") .. "-"
	if firma == paneles.Ranking.firma then
		return
	end
	paneles.Ranking.firma = firma
	c:ClearAllChildren()
	for i, t in { "record", "ingresos", "indice" } do
		local q = C.marco(c, { Size = U2(1 / 3, -8, 1, 0), Position = U2((i - 1) / 3, 4, 0, 0), BackgroundColor3 = C.Panel2 }, 16)
		C.texto(q, { Size = U2(1, 0, 0, 34), Position = OFF(0, 6), Text = World.TABLAS[t], TextSize = 22, TextColor3 = C.Amarillo })
		local l = datos[t] or {}
		for k = 1, math.min(10, #l) do
			local e = C.marco(q, { Size = U2(1, -16, 0, 32), Position = OFF(8, 44 + (k - 1) * 36), BackgroundColor3 = if k == 1 then Color3.fromHex("a87b0c") elseif k <= 3 then C.Gris else C.Panel }, 9)
			C.texto(e, { Size = U2(0.6, -8, 1, 0), Position = OFF(8, 0), Text = k .. ". " .. tostring(l[k].n), TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
			C.texto(e, { Size = U2(0.4, -6, 1, 0), Position = ESC(0.6, 0), Text = World.valor(t, l[k].v), TextSize = 16, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C.Verde })
		end
		if #l == 0 then
			C.texto(q, { Size = U2(1, -16, 0, 50), Position = OFF(8, 60), Text = "Cargando...", TextSize = 17 })
		end
	end
end

local function pintarBase(c: any)
	local f = { estado.estrellas, estado.nivelBase, estado.espacios }
	for _, d in Config.Decoraciones do
		table.insert(f, tostring(estado.decor[d.id]))
	end
	local firma = table.concat(f, ",")
	if firma == paneles.Base.firma then
		return
	end
	paneles.Base.firma = firma
	c:ClearAllChildren()
	for i, x in { { "Ir a mi base", C.Azul, function()
		pedir("volver")
		UI.abrir(nil)
	end }, { "Cobrar todo", C.Verde, function()
		pedir("cobrar")
	end }, { "Construir", Color3.fromHex("ff6a3d"), function()
		UI.abrir(nil)
		UI.construir()
	end }, { "Visitar", Color3.fromHex("a640ff"), function()
		UI.abrir("Visitar")
	end } } do
		local _, t = C.boton(c, { Size = OFF(128, 46), Position = OFF((i - 1) * 135, 0) }, x[1] :: string, x[2] :: Color3, x[3] :: () -> ())
		t.TextSize = 17
	end
	C.icono3d(c, "estrella", 40, U2(1, -124, 0, 2))
	C.texto(c, { Size = OFF(80, 40), Position = U2(1, -82, 0, 3), Text = tostring(estado.estrellas), TextSize = 28, TextColor3 = C.Amarillo, TextXAlignment = Enum.TextXAlignment.Left })
	C.texto(c, { Size = U2(1, 0, 0, 26), Position = OFF(0, 54), Text = "Decora tu base con estrellas de misiones y logros", TextSize = 18, TextColor3 = Color3.fromHex("d8d0f0") })
	local g = C.crear("Frame", { BackgroundTransparency = 1, Size = U2(1, 0, 1, -88), Position = OFF(0, 88) }, c)
	C.crear("UIGridLayout", { CellSize = U2(0.25, -10, 0, 126), CellPadding = OFF(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }, g)
	for i, d in Config.Decoraciones do
		local tiene, puesta = estado.decor[d.id] ~= nil, estado.decor[d.id] == true
		local q = C.marco(g, { Name = d.id, LayoutOrder = i, BackgroundColor3 = if puesta then Color3.fromHex("2d4a3a") else C.Panel2 }, 16)
		C.borde(q, 3, if puesta then C.Verde else C.Gris)
		C.texto(q, { Size = U2(1, -12, 0, 44), Position = OFF(6, 8), Text = d.nombre, TextSize = 18 })
		C.boton(q, { Size = U2(1, -20, 0, 48), Position = OFF(10, 66) }, if puesta then "Quitar" elseif tiene then "Poner" else d.precio .. " estrellas", if puesta then C.Rosa elseif tiene then C.Azul elseif estado.estrellas >= d.precio then C.Verde else C.Gris, function()
			pedir("decorar", d.id)
		end)
	end
end

-- ---------- estilo: estelas, aterrizajes, skins, títulos y acompañante
local ESTILOS = { { "estela", "Estelas" }, { "aterrizaje", "Aterrizaje" }, { "skin", "Base" }, { "titulos", "Títulos" }, { "mascota", "Acompañante" } }
local NOMBRE_EVENTO = {}
for _, e in Config.Eventos.lista do
	NOMBRE_EVENTO[e.id] = e.nombre
end

local function muestraCosmetico(q: any, tipo: string, x: any)
	local v = C.marco(q, { Size = U2(1, -24, 0, 62), Position = OFF(12, 40), BackgroundColor3 = C.Tinta }, 12)
	if tipo == "estela" then
		local b = C.marco(v, { Size = U2(1, -20, 0, 22), Position = U2(0, 10, 0.5, -11), BackgroundColor3 = C.Blanco }, 11)
		C.crear("UIGradient", { Color = if x.arcoiris then ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromHex("ff4d6d")), ColorSequenceKeypoint.new(0.35, Color3.fromHex("ffd23f")), ColorSequenceKeypoint.new(0.65, Color3.fromHex("4dffc3")), ColorSequenceKeypoint.new(1, Color3.fromHex("9b6bff")) }) else ColorSequence.new(x.c1, x.c2) }, b)
	elseif tipo == "aterrizaje" then
		for i = 0, 6 do
			local a = i / 7 * math.pi * 2
			C.marco(v, { Size = OFF(12, 12), Position = U2(0.5, math.sin(a) * 34 - 6, 0.5, math.cos(a) * 20 - 6), BackgroundColor3 = x.color:Lerp(C.Blanco, i % 3 * 0.25), Rotation = i * 30 }, 3)
		end
	else
		for i, h in x.tema or { "a8733c", "ffcf2e", "f3e2c0", "d9a35c", "46e070" } do
			C.marco(v, { Size = U2(0.2, -6, 1, -16), Position = U2((i - 1) * 0.2, 3, 0, 8), BackgroundColor3 = Color3.fromHex(h) }, 6)
		end
	end
end

local function pintarEstilo(c: any)
	local f = { pestanaEstilo, estado.estrellas, estado.mascota, estado.titulo }
	for tipo, id in estado.puesto do
		table.insert(f, tipo .. id)
	end
	local partes = {}
	for k in estado.cosmeticos do
		table.insert(partes, k)
	end
	for t in estado.titulos do
		table.insert(partes, t)
	end
	if pestanaEstilo == "mascota" then
		for id in estado.mochila do
			table.insert(partes, id)
		end
		for _, id in estado.colocados do
			table.insert(partes, id)
		end
	end
	table.sort(partes)
	table.sort(f, function(a, b)
		return tostring(a) < tostring(b)
	end)
	local firma = table.concat(f, ",") .. "|" .. table.concat(partes, ",")
	if firma == paneles.Estilo.firma then
		return
	end
	paneles.Estilo.firma = firma
	c:ClearAllChildren()
	for i, x in ESTILOS do
		local _, t = C.boton(c, { Size = OFF(126, 44), Position = OFF((i - 1) * 132, 0) }, x[2], if pestanaEstilo == x[1] then C.Amarillo:Lerp(C.Tinta, 0.2) else C.Panel2, function()
			pestanaEstilo = x[1]
			paneles.Estilo.pintar()
		end)
		t.TextSize = 17
	end
	C.icono3d(c, "estrella", 36, U2(1, -88, 0, 4))
	C.texto(c, { Size = OFF(52, 40), Position = U2(1, -52, 0, 3), Text = tostring(estado.estrellas), TextSize = 24, TextColor3 = C.Amarillo, TextXAlignment = Enum.TextXAlignment.Left })
	local s = lista(c, { Size = U2(1, 0, 1, -54), Position = OFF(0, 54) })
	C.crear("UIGridLayout", { CellSize = OFF(174, if pestanaEstilo == "mascota" then 206 elseif pestanaEstilo == "titulos" then 116 else 164), CellPadding = OFF(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }, s)
	C.crear("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 8) }, s)
	if pestanaEstilo == "titulos" then
		local n = 0
		for t in estado.titulos do
			n += 1
			local puesto = estado.titulo == t
			local q = C.marco(s, { Name = t, LayoutOrder = n, BackgroundColor3 = C.Panel2 }, 16)
			C.borde(q, 3, if puesto then C.Verde else C.Gris)
			C.degradado(C.texto(q, { Size = U2(1, -12, 0, 48), Position = OFF(6, 6), Text = t, TextSize = 20 }), Color3.fromHex("fff3a8"), Color3.fromHex("ff9b1a"))
			C.boton(q, { Size = U2(1, -20, 0, 44), Position = OFF(10, 62) }, if puesto then "Quitar" else "Usar", if puesto then C.Rosa else C.Verde, function()
				pedir("titulo", t)
			end)
		end
		if n == 0 then
			C.texto(s, { Text = "Se ganan con logros y biomas completos.", TextSize = 18 })
		end
	elseif pestanaEstilo == "mascota" then
		local vistos, l = {}, {}
		for _, id in estado.colocados do
			vistos[id] = true
		end
		for id in estado.mochila do
			vistos[id] = true
		end
		for id in vistos do
			table.insert(l, { id = id, v = Economy.ingreso(id) })
		end
		table.sort(l, function(a, b)
			return if a.v == b.v then a.id < b.id else a.v > b.v
		end)
		for i = 1, math.min(24, #l) do
			local id = l[i].id
			local puesto = estado.mascota == id
			local t = tarjeta(s, id, i, true)
			C.boton(t, { Size = U2(1, -16, 0, 42), Position = OFF(8, 156) }, if puesto then "Quitar" else "Que me siga", if puesto then C.Rosa else C.Verde, function()
				pedir("mascota", id)
			end)
		end
	else
		for i, x in (Config.Cosmeticos :: any)[pestanaEstilo] do
			local tiene = x.precio == 0 or estado.cosmeticos[pestanaEstilo .. ":" .. x.id] == true
			local puesto = estado.puesto[pestanaEstilo] == x.id
			local q = C.marco(s, { Name = x.id, LayoutOrder = i, BackgroundColor3 = if puesto then Color3.fromHex("2d4a3a") else C.Panel2 }, 16)
			C.borde(q, 3, if puesto then C.Verde else C.Gris)
			C.texto(q, { Size = U2(1, -12, 0, 30), Position = OFF(6, 6), Text = x.nombre, TextSize = 19 })
			muestraCosmetico(q, pestanaEstilo, x)
			local _, t = C.boton(q, { Size = U2(1, -20, 0, 46), Position = OFF(10, 110) }, if puesto then "Puesto" elseif tiene then "Usar" elseif x.evento then "Evento: " .. NOMBRE_EVENTO[x.evento] elseif x.premio then x.premio else x.precio .. " estrellas", if puesto then C.Gris elseif tiene then C.Azul elseif x.precio and estado.estrellas >= x.precio then C.Verde else C.Gris, function()
				if not puesto then
					pedir("cosmetico", { tipo = pestanaEstilo, id = x.id })
				end
			end)
			t.TextSize = if (x.evento or x.premio) and not tiene then 14 else 18
		end
	end
end

local CALIDADES = { { "auto", "Auto" }, { "baja", "Baja" }, { "media", "Media" }, { "alta", "Alta" } }
local calidadVista = ""
local AJUSTES = { { "sonido", "Sonidos" }, { "efectos", "Efectos y partículas" }, { "camara", "Movimiento de cámara" }, { "cine", "Presentación de animales raros" } }
local function aplicarAjustes()
	local a = estado.ajustes
	Sonidos.activo = a.sonido
	Jump.ajustes.efectos, Jump.ajustes.camara = a.efectos, a.camara
	World.efectos, AnimalController.efectos, DecorController.efectos = a.efectos, a.efectos, a.efectos
	SurfaceController.efectos, EventController.efectos, Cine.activo = a.efectos, a.efectos, a.cine
	AnimalController.indice = estado.indice
	Exploracion.tesoros, Exploracion.efectos, Ambiente.efectos = estado.tesoros, a.efectos, a.efectos
	if calidadVista ~= estado.calidad then
		calidadVista = estado.calidad
		Calidad.poner(estado.calidad)
	end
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
	local m = C.marco(c, { Size = U2(1, 0, 0, 96), Position = OFF(0, #AJUSTES * 72), BackgroundColor3 = C.Panel2 }, 16)
	C.texto(m, { Size = U2(1, -30, 0, 30), Position = OFF(18, 6), Text = "Calidad gráfica" .. (if estado.calidad == "auto" then " (ahora: " .. Calidad.nivel .. ")" else ""), TextSize = 21, TextXAlignment = Enum.TextXAlignment.Left })
	for i, x in CALIDADES do
		C.boton(m, { Size = U2(0.25, -12, 0, 46), Position = U2((i - 1) * 0.25, 6, 0, 42) }, x[2], if estado.calidad == x[1] then C.Verde else C.Gris, function()
			pedir("calidad", x[1])
		end)
	end
end

-- Lo que usan los paneles que viven en su propio archivo.
UI.extras = {} :: { () -> () }
UI.alFaltar = function(_b: number) end
UI.api = {
	panel = panel, lista = lista, tarjeta = tarjeta, progreso = progreso, confirmar = confirmar, pedir = pedir, paneles = paneles, et = et, grupo = grupo,
	estado = function(): any
		return estado
	end,
	gui = function(): any
		return gui
	end,
	escala = function(): number
		return escala
	end,
	ocultar = function(si: boolean)
		hud.Visible = not si
	end,
}

-- ---------- pantalla principal
local TORRE = 340

local function construirHud()
	-- dinero
	local arriba = grupo("Arriba", Vector2.new(330, 58), U2(0.5, 0, 0, 10), Vector2.new(0.5, 0))
	et.arriba = arriba
	local d = C.marco(arriba, { Name = "Dinero", Size = ESC(1, 1) }, 20, 4)
	C.degradado(d, C.Blanco, Color3.fromRGB(190, 180, 220))
	C.icono3d(d, "moneda", 46, OFF(7, 6))
	local e = C.marco(arriba, { Name = "Estrellas", Size = OFF(96, 46), Position = U2(1, 8, 0, 6) }, 18, 4)
	C.icono3d(e, "estrella", 34, OFF(5, 6))
	et.estrellas = C.texto(e, { Size = U2(1, -44, 1, 0), Position = OFF(40, 0), TextSize = 23, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.Amarillo })
	et.clima = C.marco(arriba, { Name = "Clima", Size = OFF(330, 28), Position = OFF(0, 66), BackgroundColor3 = C.Tinta, Visible = false }, 10, 3)
	et.climaT = C.texto(et.clima, { Size = ESC(1, 1), TextSize = 16 })
	-- evento especial: objetivo del equipo, tiempo y lo que llevas aportado
	et.evento = C.marco(arriba, { Name = "Evento", Size = OFF(390, 80), Position = OFF(-30, 100), ZIndex = 2, BackgroundColor3 = C.Tinta, BackgroundTransparency = 0.1, Visible = false }, 14)
	et.eventoB = C.crear("UIStroke", { Thickness = 3, Color = C.Amarillo, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, et.evento)
	et.eventoT = C.texto(et.evento, { Size = U2(1, -20, 0, 24), Position = OFF(10, 4), TextSize = 19 })
	et.eventoO = C.texto(et.evento, { Size = U2(1, -20, 0, 18), Position = OFF(10, 28), TextSize = 15 })
	et.eventoP = progreso(et.evento, { Size = U2(1, -24, 0, 22), Position = OFF(12, 51) }, 0.01, "", C.Verde)
	et.dinero = C.texto(d, { Size = U2(1, -66, 0, 32), Position = OFF(58, 4), TextSize = 29, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.Amarillo })
	et.ps = C.texto(d, { Size = U2(1, -66, 0, 18), Position = OFF(58, 35), TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.Verde })

	-- menú
	local MORADO = Color3.fromHex("a640ff")
	local menu: { { any } } = {
		{ "Animales", "pata", C.Rosa, "Animales" }, { "Indice", "libro", C.Azul, "Álbum" },
		{ "Tienda", "tienda", C.Verde, "Tienda" }, { "Base", "casa", Color3.fromHex("ff9b1a"), "Mi base" },
		{ "Misiones", "mision", Color3.fromHex("ff6a3d"), "Misiones" }, { "Logros", "logro", Color3.fromHex("e0a800"), "Logros" },
		{ "Renacer", "renacer", MORADO, "Renacer" }, { "Ranking", "ranking", Color3.fromHex("22b8a8"), "Ranking" },
		{ "Estilo", "estilo", Color3.fromHex("d9489f"), "Estilo" }, { "Ajustes", "ajustes", C.Gris, "Ajustes" },
		{ "Retos", "reto", Color3.fromHex("d63a3a"), "Retos" },
	}
	local izq = grupo("Menu", Vector2.new(140, 456), U2(0, 12, 0.5, -20), Vector2.new(0, 0.5))
	et.punto, et.menu, et.izq = {}, {}, izq
	for i, x in menu do
		local b = C.boton(izq, { Name = x[1], Size = OFF(60, 60), Position = OFF(4 + ((i - 1) % 2) * 72, math.floor((i - 1) / 2) * 76) }, "", x[3], function()
			UI.abrir(x[1])
		end)
		et.menu[i] = b
		local ic = C.icono3d(b.Cara, x[2], 46, ESC(0.5, 0.45), Vector2.new(0.5, 0.5))
		b.MouseEnter:Connect(function()
			TweenService:Create(ic, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Rotation = 12, Size = OFF(54, 54) }):Play()
		end)
		b.MouseLeave:Connect(function()
			TweenService:Create(ic, TweenInfo.new(0.18), { Rotation = 0, Size = OFF(46, 46) }):Play()
		end)
		C.texto(b, { Size = OFF(82, 16), Position = U2(0.5, -41, 1, -11), Text = x[4], TextSize = 14, ZIndex = 3 })
		-- punto rojo cuando hay algo que reclamar
		local p = C.marco(b, { Name = "Punto", Size = OFF(18, 18), Position = U2(1, -12, 0, -6), BackgroundColor3 = Color3.fromHex("ff3344"), Visible = false, ZIndex = 4 }, 9, 2)
		C.texto(p, { Size = ESC(1, 1), Text = "!", TextSize = 14, ZIndex = 5 })
		et.punto[x[1]] = p
	end

	-- torre de biomas: marca tu altura y sirve para elegir hasta dónde saltar
	local der = grupo("Derecha", Vector2.new(156, TORRE + 78), U2(1, -14, 0.44, 0), Vector2.new(1, 0.5))
	et.der = der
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
	-- línea de altura máxima que alcanzas
	et.tope = C.marco(t, { Name = "Tope", Size = U2(1, 8, 0, 4), Position = OFF(-4, TORRE), BackgroundColor3 = C.Verde, ZIndex = 3 }, 2, 1)
	local a = C.marco(der, { Name = "Altura", Size = OFF(156, 66) }, 16, 4)
	C.degradado(a, C.Blanco, Color3.fromRGB(190, 180, 220))
	et.altura = C.texto(a, { Size = U2(1, -12, 0, 30), Position = OFF(6, 5), TextSize = 23 })
	et.record = C.texto(a, { Size = U2(1, -12, 0, 20), Position = OFF(6, 38), TextSize = 15, TextColor3 = C.Amarillo })

	-- cuántos animales te faltan en el bioma donde estás; al tocarlo abre el índice por ahí
	et.faltan, et.faltanT = C.boton(der, { Name = "Faltan", Size = OFF(100, 58), Position = OFF(0, 76) }, "", C.Azul, function()
		UI.alFaltar(et.biomaAqui or 1)
		UI.abrir("Indice")
	end)
	et.faltanT.TextSize = 15
	-- salto corto: para explorar islas, cuevas y parkour sin salir disparado
	et.corto, et.cortoT = C.boton(der, { Name = "Corto", Size = OFF(100, 58), Position = OFF(0, 142) }, "", C.Gris, function()
		Jump.corto = not Jump.corto
	end)
	et.cortoT.TextSize = 15

	-- mejora de salto siempre a mano
	local abajo = grupo("Abajo", Vector2.new(420, 74), U2(0.5, 0, 1, -12), Vector2.new(0.5, 1))
	local s = C.marco(abajo, { Name = "Salto", Size = ESC(1, 1) }, 20, 4)
	C.degradado(s, C.Blanco, Color3.fromRGB(190, 180, 220))
	et.nivel = C.texto(s, { Size = OFF(170, 28), Position = OFF(16, 9), TextSize = 22, TextXAlignment = Enum.TextXAlignment.Left })
	et.llega = C.texto(s, { Size = OFF(178, 22), Position = OFF(16, 39), TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromHex("d8d0f0") })
	et.mejorar, et.precio = C.boton(s, { Name = "Mejorar", Size = OFF(150, 56), Position = OFF(194, 9) }, "", C.Verde, function()
		pedir("salto", 1)
	end)
	C.boton(s, { Name = "Diez", Size = OFF(58, 56), Position = OFF(352, 9) }, "x10", Color3.fromHex("a640ff"), function()
		pedir("salto", 10)
	end)

	-- potencia que falta para el siguiente bioma
	local po = grupo("Potencia", Vector2.new(420, 24), U2(0.5, 0, 1, -92), Vector2.new(0.5, 1))
	et.potencia = progreso(po, { Name = "Barra", Size = ESC(1, 1) }, 0.01, "", C.Azul)
	et.potencia.Texto.TextSize = 15
	-- contrarreloj, carrera o reto en marcha
	et.reto = C.marco(arriba, { Name = "Reto", Size = OFF(330, 50), BackgroundColor3 = C.Tinta, BackgroundTransparency = 0.1, Visible = false }, 14)
	C.borde(et.reto, 3, C.Rosa)
	et.retoT = C.texto(et.reto, { Size = U2(1, -16, 0, 24), Position = OFF(8, 2), TextSize = 19, TextColor3 = C.Amarillo })
	et.retoD = C.texto(et.reto, { Size = U2(1, -16, 0, 20), Position = OFF(8, 26), TextSize = 15 })

	avisos = grupo("Avisos", Vector2.new(440, 220), ESC(0.5, 0.29), Vector2.new(0.5, 0))
	avisos.ZIndex = 7
	C.crear("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, avisos)
	-- guía del tutorial
	local gu = grupo("Guia", Vector2.new(520, 64), U2(0.5, 0, 1, -128), Vector2.new(0.5, 1))
	et.guia = C.marco(gu, { Name = "Tutorial", Size = ESC(1, 1), BackgroundColor3 = Color3.fromHex("1f57ad"), Visible = false }, 16, 4)
	et.guiaT = C.texto(et.guia, { Size = U2(1, -128, 1, 0), Position = OFF(14, 0), TextSize = 19, TextXAlignment = Enum.TextXAlignment.Left })
	local _, sl = C.boton(et.guia, { Size = OFF(98, 40), Position = U2(1, -108, 0, 12) }, "Saltar guía", C.Gris, function()
		pedir("saltarTutorial")
	end)
	sl.TextSize = 15
	et.zona = C.texto(grupo("Letrero", Vector2.new(700, 70), ESC(0.5, 0.3), Vector2.new(0.5, 0.5)), { Name = "Zona", Size = OFF(700, 70), TextSize = 56, TextTransparency = 1 })
	et.zona.UIStroke.Transparency = 1
end

local function enTorre(h: number): number
	local B = Config.Biomas
	for b = #B, 1, -1 do
		if h >= B[b].altura then
			local sig = B[b + 1] and B[b + 1].altura or B[b].altura + 20000
			return TORRE - (b - 1 + math.clamp((h - B[b].altura) / (sig - B[b].altura), 0, 1)) * TORRE / 8
		end
	end
	return TORRE
end

function UI.refrescar()
	if not estado then
		return
	end
	local d = dinero()
	et.estrellas.Text = tostring(estado.estrellas)
	local mi, lo, bi = false, false, false
	for _, m in estado.misiones.lista do
		mi = mi or (m.n >= m.meta and not m.reclamada)
	end
	for _, l in Config.Logros do
		lo = lo or (not estado.logros[l.id] and valorLogro(l.dato) >= l.meta)
	end
	for b = 1, 8 do
		bi = bi or (not estado.biomas[tostring(b)] and Economy.biomaCompleto(estado.indice, b))
	end
	et.punto.Misiones.Visible, et.punto.Logros.Visible, et.punto.Indice.Visible = mi, lo, bi
	et.punto.Renacer.Visible = estado.salto >= Economy.nivelRebirth(estado.rebirths)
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
	et.tope.Position = OFF(-4, enTorre(alcanza) - 2)
	if abierto then
		paneles[abierto].pintar()
	end
end

local textos: { [any]: string } = {}
local function escribir(l: any, t: string) -- solo toca la interfaz si el texto cambia
	if textos[l] ~= t then
		textos[l] = t
		l.Text = t
	end
end

local function cadaFotograma(dt: number)
	local h = Jump.altura
	escribir(et.altura, Format.miles(h) .. " studs")
	escribir(et.record, "Récord " .. Format.miles(math.max(h, (jugador:GetAttribute("Record") or 0) :: number)))
	et.flecha.Position = OFF(-6, enTorre(h))
	-- contador de dinero animado
	local real = dinero()
	mostrado = if math.abs(real - mostrado) < math.max(1, real * 0.001) then real else mostrado + (real - mostrado) * math.min(1, dt * 9)
	escribir(et.dinero, "$" .. Format.corto(mostrado))
	local aqui = HeightMap.biomaEn(Calidad.ojo().Y - 8)
	et.biomaAqui = aqui
	if estado then
		local n = Economy.faltan(estado.indice, aqui)
		escribir(et.faltanT, if n == 0 then "Bioma\ncompleto" else "Te faltan\n" .. n .. " aquí")
		if et.faltanN ~= n then
			et.faltanN = n
			C.pintar(et.faltan, if n == 0 then C.Verde else C.Azul)
		end
	end
	local ev = nil
	for _, e in Config.Eventos.lista do
		if e.id == workspace:GetAttribute("Evento") then
			ev = e
		end
	end
	et.evento.Visible = ev ~= nil
	if ev then
		local n, meta = (workspace:GetAttribute("EventoN") or 0) :: number, (workspace:GetAttribute("EventoMeta") or 1) :: number
		local queda = math.max(0, math.ceil(((workspace:GetAttribute("EventoFin") or 0) :: number) - workspace:GetServerTimeNow()))
		et.eventoB.Color = ev.color
		et.eventoT.TextColor3 = ev.color:Lerp(C.Blanco, 0.25)
		escribir(et.eventoT, ev.nombre .. "  " .. queda .. " s")
		local mio = (jugador:GetAttribute("Aporte") or 0) :: number
		escribir(et.eventoO, tostring(workspace:GetAttribute("EventoObjetivo") or ev.objetivo) .. (if mio >= Config.Eventos.minimo then "   (tú: " .. mio .. ")" else "   (tú: " .. mio .. "/" .. Config.Eventos.minimo .. ")"))
		escribir(et.eventoP.Texto, "Equipo " .. n .. "/" .. meta)
		et.eventoP.Barra.Visible = n > 0
		et.eventoP.Barra.Size = ESC(math.clamp(n / meta, 0, 1), 1)
	end
	-- clima y estampida
	local id, fin = workspace:GetAttribute("Clima"), workspace:GetAttribute("ClimaFin")
	local est = workspace:GetAttribute("Estampida")
	local txt, col = nil, C.Amarillo
	if type(est) == "number" then
		txt, col = "¡Estampida en " .. Config.Biomas[est].nombre .. "!", C.Rosa
	elseif id and type(fin) == "number" then
		for _, c in Config.Clima.tipos do
			if c.id == id then
				txt, col = c.nombre .. ": " .. c.texto .. "  " .. math.max(0, math.ceil(fin - workspace:GetServerTimeNow())) .. " s", c.color
			end
		end
	end
	-- reto, contrarreloj o carrera: el reloj sale del servidor
	local ahora = workspace:GetServerTimeNow()
	local reloj, reto, carrera = jugador:GetAttribute("Reloj"), jugador:GetAttribute("Reto"), workspace:GetAttribute("Carrera")
	local t1, t2 = nil, ""
	if type(reloj) == "number" then
		local seg = ahora - reloj
		t1 = if seg < 0 then "¡Preparados! " .. math.ceil(-seg) else string.format("%.1f s", seg)
		t2 = "Control " .. tostring(jugador:GetAttribute("Control") or 0) .. "/" .. Config.Torre.pisos / Config.Torre.control .. ": pasa por las placas amarillas"
	elseif type(reto) == "number" then
		local r = Config.Retos[reto]
		t1 = r.nombre .. "  " .. math.max(0, math.ceil(((jugador:GetAttribute("RetoFin") or 0) :: number) - ahora)) .. " s"
		t2 = r.texto .. "  (" .. tostring(jugador:GetAttribute("RetoN") or 0) .. "/" .. r.meta .. ")"
	elseif carrera == "espera" then
		t1 = "Carrera en " .. math.max(0, math.ceil(((workspace:GetAttribute("CarreraFin") or 0) :: number) - ahora)) .. " s"
		t2 = tostring(workspace:GetAttribute("CarreraN") or 1) .. " apuntados. " .. (if jugador:GetAttribute("EnCarrera") then "¡Ya estás dentro!" else "Apúntate en Retos")
	end
	et.reto.Visible = t1 ~= nil
	if t1 then
		escribir(et.retoT, t1)
		escribir(et.retoD, t2)
	end
	-- salto corto y potencia para el siguiente bioma
	local corto = Jump.corto or Jump.enCorto
	escribir(et.cortoT, "Salto\n" .. (if corto then "corto" else "normal"))
	if et.cortoV ~= corto then
		et.cortoV = corto
		C.pintar(et.corto, if corto then Color3.fromHex("ff9b1a") else C.Gris)
	end
	if estado then
		local sig = HeightMap.biomaEn(HeightMap.aMundo(Economy.alturaDeNivel(estado.salto)) + 25) + 1 -- el primero al que aún no llegas
		local B = Config.Biomas[sig]
		local pide = (sig - 1) * Config.Salto.nivelesPorBioma
		escribir(et.potencia.Texto, if B then "Para " .. B.nombre .. ": salto nivel " .. pide .. " (faltan " .. math.max(0, pide - estado.salto) .. ")" else "¡Llegas a todos los biomas!")
		et.potencia.Barra.Size = ESC(if B then math.clamp(1 - (pide - estado.salto) / Config.Salto.nivelesPorBioma, 0.02, 1) else 1, 1)
	end
	et.clima.Visible = txt ~= nil
	if txt then
		escribir(et.climaT, txt)
		et.climaT.TextColor3 = col:Lerp(C.Blanco, 0.3)
	end
	-- las cajas de arriba se apilan: nunca se pisan entre ellas ni con los avisos
	local y = if et.bajo and et.evento.Visible and et.reto.Visible then 62 else 66
	for _, x in { { et.clima, 28, 0 }, { et.evento, 80, -30 }, { et.reto, 50, 0 } } do
		if x[1].Visible then
			x[1].Position = OFF(x[3] :: number, y)
			y += (x[2] :: number) + 6
		end
	end
	local pos = U2(0.5, et.centroX or 0, 0, (14 + y) * escala)
	if avisos.Position ~= pos then
		avisos.Position = pos
	end
end

-- Celebración al batir tu récord de altura.
function UI.record(altura: number)
	Sonidos.tocar("record", 1.7)
	local g = grupo("Record", Vector2.new(560, 120), ESC(0.5, 0.36), Vector2.new(0.5, 0.5))
	local e0 = g.UIScale
	local t = C.texto(g, { Size = U2(1, 0, 0, 66), Text = "¡Nuevo récord!", TextSize = 60 })
	C.degradado(t, Color3.fromHex("fff3a8"), Color3.fromHex("ff9b1a"))
	C.texto(g, { Size = U2(1, 0, 0, 40), Position = OFF(0, 68), Text = Format.miles(altura) .. " studs", TextSize = 34 })
	if Jump.ajustes.efectos then
		for i = 1, 22 do -- confeti
			local p = C.marco(g, { Size = OFF(10, 14), Position = ESC(0.5, 0.4), BackgroundColor3 = Color3.fromHSV(i / 22, 0.7, 1), Rotation = i * 40, ZIndex = 0 }, 3)
			local a = i / 22 * 6.28
			TweenService:Create(p, TweenInfo.new(1.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = U2(0.5, math.sin(a) * 330, 0.4, math.cos(a) * 190 + 60), Rotation = i * 40 + 360, BackgroundTransparency = 1 }):Play()
		end
	end
	e0.Scale = 0
	TweenService:Create(e0, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Scale = escala }):Play()
	task.delay(1.9, function()
		TweenService:Create(e0, TweenInfo.new(0.2), { Scale = 0 }):Play()
		task.wait(0.22)
		table.remove(escalables, table.find(escalables, e0) or #escalables)
		g:Destroy()
	end)
end

-- Ventana grande cuando descubres un animal nuevo.
function UI.nuevo(id: string)
	local a = Economy.leer(id)
	assert(a, "animal desconocido")
	local r = Config.Rarezas[a.rareza]
	local f = C.marco(gui, { Name = "Nuevo", Size = OFF(290, 330), Position = ESC(0.5, 0.46), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = r.color:Lerp(C.Tinta, 0.5), ZIndex = 8 }, 26)
	C.borde(f, 6, r.color)
	C.texto(f, { Size = U2(1, 0, 0, 44), Position = OFF(0, 8), Text = "¡Nuevo animal!", TextSize = 32, TextColor3 = C.Amarillo, ZIndex = 9 })
	C.visor(f, id, { Size = U2(1, -20, 0, 190), Position = OFF(10, 50), ZIndex = 9 })
	C.texto(f, { Size = U2(1, -10, 0, 34), Position = OFF(5, 242), Text = Economy.nombre(id), TextSize = 26, ZIndex = 9 })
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

UI.construir = function() end
UI.guia = function(texto: string?)
	et.guia.Visible = texto ~= nil
	if texto then
		et.guiaT.Text = texto
	end
end
UI.alRecibir = function(_estado: any) end
UI.botonMejorar = function(): any
	return et.mejorar
end

function UI.recibir(nuevo: any)
	estado = nuevo
	aplicarAjustes()
	UI.refrescar()
	UI.alRecibir(nuevo)
end

function UI.iniciar()
	gui = C.crear("ScreenGui", { Name = "Juego", ResetOnSpawn = false, IgnoreGuiInset = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, nil)
	hud = C.crear("Frame", { Name = "HUD", BackgroundTransparency = 1, Size = ESC(1, 1) }, gui)
	fondo = C.crear("TextButton", { Name = "Fondo", Text = "", AutoButtonColor = false, BackgroundColor3 = C.Tinta, BackgroundTransparency = 0.45, Size = ESC(1, 1), Visible = false, ZIndex = 4, Selectable = false }, gui)
	fondo.Activated:Connect(function()
		UI.abrir(nil)
	end)
	construirHud()
	panel("Animales", "Mis animales", C.Rosa, Vector2.new(864, 590), pintarAnimales)
	panel("Tienda", "Tienda", C.Verde, Vector2.new(640, 440), pintarTienda)
	panel("Renacer", "Renacer", Color3.fromHex("a640ff"), Vector2.new(560, 336), pintarRenacer)
	panel("Ajustes", "Ajustes", C.Gris, Vector2.new(540, 478), pintarAjustes)
	panel("Misiones", "Misiones diarias", Color3.fromHex("ff6a3d"), Vector2.new(660, 404), pintarMisiones)
	panel("Logros", "Logros y títulos", Color3.fromHex("e0a800"), Vector2.new(700, 520), pintarLogros)
	panel("Ranking", "Clasificación mundial", Color3.fromHex("22b8a8"), Vector2.new(820, 490), pintarRanking)
	panel("Base", "Mi base", Color3.fromHex("ff9b1a"), Vector2.new(700, 440), pintarBase)
	panel("Estilo", "Estilo", Color3.fromHex("d9489f"), Vector2.new(790, 520), pintarEstilo)
	for _, f in UI.extras do -- álbum, retos, construcción y visitas
		f()
	end
	gui.Parent = jugador:WaitForChild("PlayerGui")

	local cam = workspace.CurrentCamera
	local function escalar()
		local v = gui.AbsoluteSize
		escala = math.clamp(math.min(v.X / 1180, v.Y / 660), 0.45, 1.5)
		for _, e in escalables do
			e.Scale = escala
		end
		-- en pantallas bajas (celular) el menú sube y se pone en dos filas: deja libre el joystick
		local bajo = v.Y < 520
		local col = if bajo then 6 else 2
		et.izq.AnchorPoint = if bajo then Vector2.zero else Vector2.new(0, 0.5)
		et.izq.Position = if bajo then OFF(8, 4) else U2(0, 12, 0.5, -20)
		et.izq.Size = if bajo then OFF(432, 156) else OFF(140, 456)
		for i, b in et.menu do
			b.Position = OFF(4 + ((i - 1) % col) * 72, math.floor((i - 1) / col) * 76)
		end
		et.bajo = bajo
		et.potencia.Parent.Position = U2(0.5, 0, 1, -18 - 74 * escala)
		et.guia.Parent.Position = U2(0.5, 0, 1, -24 - 98 * escala)
		-- en celulares estrechos el bloque central se aparta del menú
		local izquierda = if bajo then 8 + 432 * escala else 12 + 140 * escala
		et.centroX = math.max(0, izquierda + 12 - (v.X / 2 - 195 * escala))
		et.arriba.Position = U2(0.5, et.centroX, 0, if bajo then 4 else 10)
		et.der.Position = U2(1, -14, if bajo then 0.38 else 0.44, 0)
		for _, p in paneles do
			p.marco.UIScale.Scale = escala
		end
		if dialogo then
			dialogo.Ventana.UIScale.Scale = escala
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
			local a, m = Economy.leer(x)
			assert(a, "animal desconocido")
			Sonidos.tocar("captura", 1 + a.rareza * 0.08)
			local estrena = esNuevo or m ~= nil
			if estrena and Cine.merece(x) then
				-- los más raros se presentan a lo grande; si un panel está abierto, se cierra
				UI.abrir(nil)
				hud.Visible = false
				Cine.mostrar(x, gui, function()
					hud.Visible = true
				end)
			elseif estrena then
				UI.nuevo(x)
			else
				UI.aviso("Atrapaste " .. Economy.nombre(x))
			end
		end
	end)
	for _, a in { "Dinero", "Pendiente", "PorSegundo" } do
		jugador:GetAttributeChangedSignal(a):Connect(UI.refrescar)
	end
	RunService.RenderStepped:Connect(cadaFotograma)
	Jump.alRecord = UI.record
	Jump.corto = false
	-- mostradores del lobby: el botón de cada uno abre su panel
	local function conectar(p: Instance)
		local pr = p:WaitForChild("ProximityPrompt") :: ProximityPrompt
		pr.Triggered:Connect(function()
			local nombre = p:GetAttribute("Panel")
			if type(nombre) == "string" and paneles[nombre] and abierto ~= nombre then
				UI.abrir(nombre)
			end
		end)
	end
	for _, p in CollectionService:GetTagged("Abrir") do
		task.spawn(conectar, p)
	end
	CollectionService:GetInstanceAddedSignal("Abrir"):Connect(conectar)
	-- lo que falta por cobrar, flotando sobre la placa de tu base
	local bb = C.crear("BillboardGui", { Name = "PorCobrar", Size = OFF(240, 64), StudsOffsetWorldSpace = Vector3.new(0, 9.5, 0), MaxDistance = 130, LightInfluence = 0, ResetOnSpawn = false }, jugador:WaitForChild("PlayerGui"))
	C.texto(bb, { Size = U2(1, 0, 0, 24), Text = "Pisa para cobrar", TextSize = 19 })
	local bt = C.texto(bb, { Size = U2(1, 0, 0, 36), Position = OFF(0, 24), TextSize = 32, TextColor3 = C.Verde })
	task.spawn(function()
		while true do
			local mundo = workspace:FindFirstChild("Mundo")
			local base = mundo and mundo:FindFirstChild("Base" .. tostring(jugador:GetAttribute("Base")))
			bb.Adornee = base and base:FindFirstChild("Cobro") or nil
			bt.Text = "$" .. Format.corto((jugador:GetAttribute("Pendiente") or 0) :: number)
			task.wait(0.4)
		end
	end)
	World.alCambiar = anunciarZona

	local teclas: { { any } } = {
		{ "Animales", Enum.KeyCode.One, Enum.KeyCode.DPadLeft }, { "Indice", Enum.KeyCode.Two, Enum.KeyCode.DPadRight },
		{ "Tienda", Enum.KeyCode.Three, Enum.KeyCode.DPadUp }, { "Base", Enum.KeyCode.Four }, { "Misiones", Enum.KeyCode.Five, Enum.KeyCode.ButtonSelect },
		{ "Logros", Enum.KeyCode.Six }, { "Renacer", Enum.KeyCode.Seven }, { "Ranking", Enum.KeyCode.Eight }, { "Ajustes", Enum.KeyCode.Nine }, { "Estilo", Enum.KeyCode.Zero }, { "Retos", Enum.KeyCode.T },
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
	ContextActionService:BindAction("SaltoCorto", function(_, fase)
		if fase == Enum.UserInputState.Begin and not abierto then
			Jump.corto = not Jump.corto
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.C, Enum.KeyCode.ButtonL1)
	ContextActionService:BindAction("Cerrar", function(_, fase)
		if fase == Enum.UserInputState.Begin and abierto then
			if dialogo then
				cerrarDialogo()
				GuiService.SelectedObject = paneles[abierto].marco.Cerrar
			else
				UI.abrir(nil)
			end
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.ButtonB)
	pedir("listo")
end

return UI
