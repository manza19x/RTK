--!strict
-- Álbum de colección: los 8 animales de cada bioma y la ficha completa del que elijas, con su modelo girando.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Economy = require(RS.Shared.Economy)
local Format = require(RS.Shared.Format)
local Fichas = require(RS.Shared.Fichas)
local Builder = require(RS.Shared.AnimalBuilder)
local C = require(script.Parent.Componentes)
local Calidad = require(script.Parent.Calidad)
local UI = require(script.Parent.UIController)
local Album = {}

local U2, OFF, ESC = UDim2.new, UDim2.fromOffset, UDim2.fromScale
local bioma, elegido = 1, ""
local girando: { { cam: Camera, centro: Vector3, rel: Vector3 } } = {}
local VIVE = {
	brinco = "Salta y come", mariposa = "Persigue mariposas", siesta = "Se estira y duerme", vuelo = "Vuela y aterriza", nado = "Nada y salta",
	pasto = "Come tranquilo", acrobata = "Da volteretas", excava = "Cava y se esconde", magia = "Usa su poder",
}

local function gira(v: any, id: string)
	local cam = v:FindFirstChildOfClass("Camera")
	local centro = Vector3.new(0, Builder.tamano(id).Y * 0.5, 0)
	table.insert(girando, { cam = cam, centro = centro, rel = cam.CFrame.Position - centro })
end

function Album.fecha(f: number): string
	return if f > 0 then os.date("%d/%m/%Y", f) :: string else "antes de la versión 4"
end

local function pintar(c: any)
	local api = UI.api
	local e = api.estado()
	local cuenta, total = table.create(8, 0), 0
	for id in e.indice do
		cuenta[Economy.PorId[id].bioma] += 1
		total += 1
	end
	local a: any = Economy.PorId[elegido]
	if not a or a.bioma ~= bioma then
		a = Economy.PorBioma[bioma][1]
		elegido = a.id
	end
	local ficha = e.fichas[elegido]
	local muts = 0
	if ficha then
		muts = Economy.contar(ficha.m)
	end
	local firma = table.concat({ bioma, elegido, table.concat(cuenta, ","), tostring(e.biomas[tostring(bioma)]), tostring(e.album), if ficha then ficha.n else 0, muts }, "|")
	if firma == api.paneles.Indice.firma then
		return
	end
	api.paneles.Indice.firma = firma
	table.clear(girando)
	c:ClearAllChildren()
	local todos = #Economy.Lista
	api.progreso(c, { Size = U2(1, -546, 0, 34) }, total / todos, "Álbum " .. math.floor(total / todos * 100) .. " %  (" .. total .. "/" .. todos .. ")", C.Amarillo)
	-- premio del bioma y premio final
	local reclamado, premio = e.biomas[tostring(bioma)] == true, Config.PremioBioma[bioma]
	local listo = cuenta[bioma] == 8 and not reclamado
	local _, t1 = C.boton(c, { Size = OFF(262, 38), Position = U2(1, -536, 0, -2) }, if reclamado then "Premio del bioma reclamado" else "8/8: +" .. premio.estrellas .. " estrellas y título", if listo then C.Verde else C.Gris, function()
		api.pedir("bioma", bioma)
	end)
	local final = total == todos and not e.album
	local _, t2 = C.boton(c, { Size = OFF(264, 38), Position = U2(1, -264, 0, -2) }, if e.album then "¡Álbum completado!" else todos .. "/" .. todos .. ": +" .. Config.Album.estrellas .. " y Arca dorada", if final then C.Verde else C.Gris, function()
		api.pedir("album")
	end)
	t1.TextSize, t2.TextSize = 15, 15
	for b, B in Config.Biomas do
		local bt, t = C.boton(c, { Size = U2(0.125, -6, 0, 48), Position = U2((b - 1) / 8, 0, 0, 42) }, (if b == 8 then "Secreta" else B.nombre) .. "\n" .. cuenta[b] .. "/8", if b == bioma then B.color else C.Panel2, function()
			bioma = b
			api.paneles.Indice.pintar()
		end)
		t.TextSize = 15
		if cuenta[b] == 8 then
			C.borde(bt.Cara, 3, C.Amarillo)
		end
	end
	local g = C.crear("Frame", { Name = "Cuadricula", BackgroundTransparency = 1, Size = U2(1, -298, 1, -98), Position = OFF(0, 98) }, c)
	C.crear("UIGridLayout", { CellSize = U2(0.25, -10, 0.5, -10), CellPadding = OFF(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }, g)
	for r, x in Economy.PorBioma[bioma] do
		local ya = e.indice[x.id] == true
		local t = api.tarjeta(g, x.id, r, ya)
		if x.id == elegido then
			C.borde(t.Nombre, 0)
			t.BackgroundColor3 = C.Blanco:Lerp(t.BackgroundColor3, 0.6)
		end
		local f = e.fichas[x.id]
		C.texto(t, { Size = U2(1, 0, 0, 18), Position = OFF(0, 154), Text = if ya and f then "x" .. f.n else "Sin descubrir", TextSize = 15, TextColor3 = if ya then C.Verde else C.Gris:Lerp(C.Blanco, 0.4) })
		local boton = C.crear("TextButton", { Name = "Ver" .. x.id, Text = "", BackgroundTransparency = 1, Size = ESC(1, 1), ZIndex = 4 }, t)
		boton.Activated:Connect(function()
			elegido = x.id
			api.paneles.Indice.pintar()
		end)
		if Calidad.nivel == "alta" and ya then
			gira(t.ViewportFrame, x.id)
		end
	end
	-- ficha
	local ya = e.indice[elegido] == true
	local r, B = Config.Rarezas[a.rareza], Config.Biomas[a.bioma]
	local d = C.marco(c, { Name = "Ficha", Size = U2(0, 286, 1, -98), Position = U2(1, -286, 0, 98), BackgroundColor3 = if ya then r.color:Lerp(C.Tinta, 0.55) else C.Tinta }, 18)
	C.borde(d, 3, if ya then r.color else C.Gris)
	gira(C.visor(d, elegido, { Name = "Modelo", Size = U2(1, -20, 0, 146), Position = OFF(10, 6) }, not ya), elegido)
	C.texto(d, { Size = U2(1, -16, 0, 28), Position = OFF(8, 152), Text = if ya then a.nombre else "???", TextSize = 24 })
	C.texto(d, { Size = U2(1, -16, 0, 20), Position = OFF(8, 180), Text = r.nombre .. "  " .. string.gsub(tostring(Economy.peso(elegido)), "%.", ",") .. " %", TextSize = 16, TextColor3 = r.color:Lerp(C.Blanco, 0.4) })
	C.texto(d, { Size = U2(1, -20, 0, 50), Position = OFF(10, 202), Text = if ya then Fichas[elegido].texto else "Atrápalo para leer su historia.", TextSize = 15, TextColor3 = Color3.fromHex("e6dff8") })
	local datos = {
		{ "Dónde", B.nombre .. ", desde " .. Format.miles(B.altura) },
		{ "Costumbre", if ya then VIVE[Fichas[elegido].conducta] else "???" },
		{ "Gana", if ya then "$" .. Format.corto(Economy.ingreso(elegido)) .. "/s" else "???" },
		{ "Atrapados", if ficha then tostring(ficha.n) else "0" },
		{ "Primera vez", if ficha then Album.fecha(ficha.f) else "todavía no" },
	}
	for i, x in datos do
		local y = 254 + (i - 1) * 21
		C.texto(d, { Size = OFF(94, 20), Position = OFF(12, y), Text = x[1], TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromHex("bfb4e0") })
		C.texto(d, { Size = U2(1, -116, 0, 20), Position = OFF(106, y), Text = x[2], TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left })
	end
	for i, m in Config.Mutaciones do
		local tiene = ficha ~= nil and ficha.m[m.id] == true
		local q = C.marco(d, { Name = m.id, Size = U2(0.25, -6, 0, 26), Position = U2((i - 1) * 0.25, 3, 1, -34), BackgroundColor3 = if tiene then m.color else C.Panel }, 8, 2)
		C.texto(q, { Size = ESC(1, 1), Text = if tiene then m.nombre else "?", TextSize = 13 })
	end
end

function Album.registrar()
	table.insert(UI.extras, function()
		UI.api.panel("Indice", "Álbum de animales", C.Azul, Vector2.new(900, 600), pintar)
	end)
	UI.alFaltar = function(b: number)
		bioma = b
	end
	RunService.RenderStepped:Connect(function()
		local p = UI.api.paneles.Indice
		if p and p.marco.Visible then
			local giro = CFrame.Angles(0, os.clock() * 0.7, 0)
			for _, x in girando do
				x.cam.CFrame = CFrame.lookAt(x.centro + giro * x.rel, x.centro)
			end
		end
	end)
end

return Album
