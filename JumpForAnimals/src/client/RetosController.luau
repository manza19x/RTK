--!strict
-- Panel de retos y tesoros, y los avisos de los premios de exploración (anillos, aterrizajes, cofres, torre...).
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Format = require(RS.Shared.Format)
local HeightMap = require(RS.Shared.HeightMap)
local Remotes = require(RS.Shared.Remotes)
local C = require(script.Parent.Componentes)
local Calidad = require(script.Parent.Calidad)
local Cine = require(script.Parent.CinematicController)
local Exploracion = require(script.Parent.ExplorationController)
local Sonidos = require(script.Parent.Sonidos)
local UI = require(script.Parent.UIController)
local Retos = {}

local U2, OFF, ESC = UDim2.new, UDim2.fromOffset, UDim2.fromScale
local pestana = "retos"
local GRIS = Color3.fromHex("d8d0f0")

local function fila(s: any, orden: number, titulo: string, detalle: string, color: Color3, boton: string?, activo: boolean, f: (() -> ())?)
	local m = C.marco(s, { Size = U2(1, -14, 0, 64), BackgroundColor3 = C.Panel2, LayoutOrder = orden }, 14)
	C.marco(m, { Size = OFF(8, 44), Position = OFF(8, 10), BackgroundColor3 = color }, 4)
	C.texto(m, { Size = U2(1, -196, 0, 26), Position = OFF(26, 6), Text = titulo, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left })
	C.texto(m, { Size = U2(1, -196, 0, 26), Position = OFF(26, 33), Text = detalle, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = GRIS })
	if boton and f then
		local _, t = C.boton(m, { Size = OFF(150, 48), Position = U2(1, -160, 0, 9) }, boton, if activo then C.Verde else C.Gris, f)
		t.TextSize = 18
	end
end

local function pintar(c: any)
	local api = UI.api
	local e = api.estado()
	local jugador = Players.LocalPlayer
	local aqui = HeightMap.biomaEn(Calidad.ojo().Y - 8)
	local f = { pestana, aqui, e.torre, tostring(jugador:GetAttribute("Reto")), tostring(workspace:GetAttribute("Carrera")), tostring(jugador:GetAttribute("EnCarrera")), tostring(workspace:GetAttribute("Evento")) }
	local claves = {}
	for _, campo in { "retos", "medallas", "tesoros", "zonas" } do
		for k in e[campo] do
			table.insert(claves, campo .. k)
		end
	end
	table.sort(claves)
	local firma = table.concat(f, "|") .. table.concat(claves, ",")
	if firma == api.paneles.Retos.firma then
		return
	end
	api.paneles.Retos.firma = firma
	c:ClearAllChildren()
	for i, x in { { "retos", "Retos" }, { "tesoros", "Tesoros" } } do
		C.boton(c, { Size = OFF(170, 44), Position = OFF((i - 1) * 182, 0) }, x[2], if pestana == x[1] then C.Amarillo:Lerp(C.Tinta, 0.2) else C.Panel2, function()
			pestana = x[1]
			api.paneles.Retos.pintar()
		end)
	end
	local s = api.lista(c, { Size = U2(1, 0, 1, -54), Position = OFF(0, 54) })
	C.crear("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, s)
	if pestana == "tesoros" then
		for b, B in Config.Biomas do
			local T, n = Config.Tesoros[b], 0
			for i = 1, Config.Tesoros.porZona do
				n += if e.tesoros[b .. "_" .. i] then 1 else 0
			end
			fila(s, b, T.nombre .. "  " .. n .. "/" .. Config.Tesoros.porZona, if e.zonas["zona" .. b] then "¡Zona completa! Ya tienes su trofeo para tu base." else "Busca en " .. B.nombre .. " y en las islas que tiene encima.", T.color, nil, false, nil)
		end
		return
	end
	local med = {}
	for _, m in Config.Torre.medallas do
		if e.medallas[m.nombre] then
			table.insert(med, m.nombre)
		end
	end
	fila(s, 1, "Contrarreloj de la torre", (if e.torre > 0 then "Tu marca: " .. string.format("%.1f", e.torre) .. " s. " else "Sube la torre lo más rápido que puedas. ") .. (if #med > 0 then "Medallas: " .. table.concat(med, ", ") else "Oro: menos de " .. Config.Torre.medallas[1].seg .. " s"), C.Amarillo, "Empezar", true, function()
		api.pedir("contrarreloj")
		UI.abrir(nil)
	end)
	local corre, dentro = workspace:GetAttribute("Carrera"), jugador:GetAttribute("EnCarrera") == true
	fila(s, 2, "Carrera vertical", if corre == "corre" then "Hay una carrera en marcha." elseif corre then "¡Una carrera está a punto de empezar!" else "De 2 a 8 jugadores. Gana quien toque antes la bandera.", C.Rosa, if dentro then "Apuntado" else "Apuntarse", not dentro and corre ~= "corre", function()
		api.pedir("carrera")
	end)
	local ev = workspace:GetAttribute("Evento")
	fila(s, 3, "Expedición en equipo", "Tres fases en un bioma al que todos lleguen: faros, animales y provisiones.", Color3.fromHex("ff6a3d"), "Salir", ev == nil, function()
		api.pedir("expedicion")
		UI.abrir(nil)
	end)
	fila(s, 4, "Búsqueda de reliquias", if ev == "reliquias" then "¡Está pasando ahora! Sigue las columnas de luz." else "Sale sola, turnándose con los demás eventos.", Color3.fromHex("ffe066"), nil, false, nil)
	for b, r in Config.Retos do
		local B = Config.Biomas[b]
		local hecho = e.retos["b" .. b] == true
		local P = Config.RetoPremio
		fila(s, 10 + b, B.nombre .. ": " .. r.nombre .. (if hecho then "  (superado)" else ""), r.texto .. " en " .. r.seg .. " s. " .. (if hecho then "Premio: dinero" else "Premio: " .. P.base + P.porBioma * b .. " estrellas"), B.color, if aqui == b then "Empezar" else "Ve allí", aqui == b, function()
			api.pedir("reto", b)
			if aqui == b then
				UI.abrir(nil)
			end
		end)
	end
end

-- Texto grande que aparece y se va: aterrizajes perfectos, anillos y premios.
function Retos.golpe(texto: string, detalle: string, color: Color3)
	local api = UI.api
	local gui = api.gui()
	local viejo = gui:FindFirstChild("Golpe")
	if viejo then
		viejo:Destroy()
	end
	local g = C.crear("Frame", { Name = "Golpe", BackgroundTransparency = 1, Size = OFF(420, 84), Position = ESC(0.5, 0.62), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 3 }, gui)
	C.texto(g, { Size = U2(1, 0, 0, 50), Text = texto, TextSize = 42, TextColor3 = color })
	C.texto(g, { Size = U2(1, 0, 0, 28), Position = OFF(0, 50), Text = detalle, TextSize = 22 })
	local e = C.crear("UIScale", { Scale = 0 }, g)
	TweenService:Create(e, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Scale = api.escala() }):Play()
	task.delay(1.4, function()
		TweenService:Create(e, TweenInfo.new(0.18), { Scale = 0 }):Play()
		task.wait(0.2)
		g:Destroy()
	end)
end

local EFECTO: { [string]: (any, any, any, any) -> () } = {}
function EFECTO.perfecto(combo, v)
	Sonidos.tocar("captura", 0.9 + combo * 0.15)
	Retos.golpe("¡Perfecto!" .. (if combo > 1 then " x" .. combo else ""), if v > 0 then "+$" .. Format.corto(v) else "Prueba otra diana", C.Amarillo)
end
function EFECTO.anillo(n, v, id)
	Sonidos.tocar("cobro", 1 + n * 0.12)
	Exploracion.cruzar(id)
	Retos.golpe(if n >= Config.Exploracion.anillos then "¡Serie completa!" else "Anillo " .. n .. "/" .. Config.Exploracion.anillos, "+$" .. Format.corto(v), Color3.fromHex("7fe0ff"))
end
function EFECTO.cofre(v, e)
	Sonidos.tocar("record", 1.2)
	Retos.golpe("¡Cofre!", "+$" .. Format.corto(v) .. (if e > 0 then " y " .. e .. " estrellas" else ""), C.Amarillo)
end
function EFECTO.tesoro(id, n, completa)
	local T = Config.Tesoros[tonumber(string.sub(id, 1, 1))]
	Sonidos.tocar("record", 1.4)
	Retos.golpe(T.nombre .. " " .. n .. "/" .. Config.Tesoros.porZona, if completa then "¡Zona completa! Trofeo para tu base" else "+" .. Config.Exploracion.tesoroEstrellas .. " estrellas", T.color:Lerp(C.Blanco, 0.2))
end
function EFECTO.bioma(b, estrellas, centro)
	UI.abrir(nil)
	UI.api.ocultar(true)
	Cine.bioma(b, centro, estrellas, UI.api.gui(), function()
		UI.api.ocultar(false)
	end)
end
function EFECTO.torre(seg, mejor, medalla, e)
	Sonidos.tocar("record", 1.6)
	Retos.golpe(string.format("%.1f s", seg), if medalla then "Medalla de " .. medalla .. ": +" .. e .. " estrellas" elseif mejor then "¡Tu mejor marca!" else "¡Meta!", C.Amarillo)
end
function EFECTO.reto(b, e, v)
	Sonidos.tocar("record", 1.3)
	Retos.golpe("¡Reto superado!", (if e > 0 then "+" .. e .. " estrellas " else "") .. (if v > 0 then "+$" .. Format.corto(v) else ""), Config.Biomas[b].color:Lerp(C.Blanco, 0.35))
end

function Retos.registrar()
	table.insert(UI.extras, function()
		UI.api.panel("Retos", "Retos y tesoros", Color3.fromHex("d63a3a"), Vector2.new(740, 560), pintar)
	end)
	Remotes.Efecto.OnClientEvent:Connect(function(tipo: string, a: any, b: any, c: any, d: any)
		if EFECTO[tipo] then
			EFECTO[tipo](a, b, c, d)
		end
	end)
	for _, a in { "Reto", "EnCarrera" } do
		Players.LocalPlayer:GetAttributeChangedSignal(a):Connect(UI.refrescar)
	end
	workspace:GetAttributeChangedSignal("Carrera"):Connect(UI.refrescar)
end

return Retos
