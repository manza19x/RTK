--!strict
-- Torre de saltos (carrera entre jugadores y contrarreloj) y un reto propio por bioma.
-- Los tiempos los mide el servidor y hay que pasar por los puntos de control en orden.
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local HeightMap = require(RS.Shared.HeightMap)
local Remotes = require(RS.Shared.Remotes)
local Kit = require(script.Parent.Kit)
local DataService = require(script.Parent.DataService)
local ExplorationService = require(script.Parent.ExplorationService)
local ChallengeService = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local T = Config.Torre
ChallengeService.placas = {} :: { Vector3 }
ChallengeService.salida = Vector3.zero
ChallengeService.alCambiar = function(_j: Player) end

type Intento = { t0: number, sig: number, carrera: boolean }
local intentos: { [Player]: Intento } = {}
type Carrera = { corre: boolean, fin: number, lista: { Player }, llegados: number }
local carrera: Carrera? = nil
local ultimaCarrera = -1e9
type Reto = { b: number, n: number, fin: number }
local retos: { [Player]: Reto } = {}
local premiado: { [Player]: { [number]: number } } = {}

local function boton(p: BasePart, accion: string, objeto: string, f: (Player) -> ())
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText, pr.ObjectText = accion, objeto
	pr.MaxActivationDistance, pr.RequiresLineOfSight = 9, false
	pr.Parent = p
	pr.Triggered:Connect(function(j: Player)
		local r = j.Character and j.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if r and (r.Position - p.Position).Magnitude < 20 then
			f(j)
		end
	end)
end

function ChallengeService.construir(mundo: Instance, cf: CFrame)
	local p, m = Kit.obra(mundo, "TorreCarrera", cf, 1)
	-- plaza de salida
	p(V(1, 40, 40), V(0, 0.2, 0), "8fa0c4", { cilindro = true, rot = A(0, 0, math.pi / 2) })
	p(V(1.2, 37, 37), V(0, 0.25, 0), "f3ead6", { cilindro = true, rot = A(0, 0, math.pi / 2) })
	for i = 0, 7 do -- línea de salida a cuadros
		p(V(1.6, 0.3, 1.6), V(-5.6 + i * 1.6, 0.95, -15), if i % 2 == 0 then "ffffff" else "120d20")
		p(V(1.6, 0.3, 1.6), V(-5.6 + i * 1.6, 0.95, -16.6), if i % 2 == 1 then "ffffff" else "120d20")
	end
	-- mástil central
	local alto = T.pisos * T.sube
	for i = 0, 3 do
		p(V(alto / 4, 5 - i * 0.8, 5 - i * 0.8), V(0, alto / 8 + i * alto / 4, 0), if i % 2 == 0 then "ff4f7d" else "ffffff", { cilindro = true, rot = A(0, 0, math.pi / 2) })
	end
	for i = 1, T.pisos do
		local a = math.pi + i * T.giro
		local pos = V(math.sin(a) * T.radio, i * T.sube, math.cos(a) * T.radio)
		local ultima, control = i == T.pisos, i % T.control == 0
		local q = p(if ultima then V(10, 1.2, 10) else V(6.4, 1, 6.4), pos - V(0, 0.5, 0), if control then "ffcf2e" elseif i % 2 == 0 then "38a4ff" else "7fe0ff", { solido = true, nombre = "Placa" })
		q:SetAttribute("Corto", true)
		table.insert(ChallengeService.placas, (cf * CF(pos)).Position)
		table.insert(ExplorationService.permisos, { pos = (cf * CF(pos)).Position, r = 18 })
	end
	local s = p(V(9, 0.4, 7), V(0, 1, -12), "46e070", { solido = true, nombre = "Salida" })
	s:SetAttribute("Corto", true)
	ChallengeService.salida = (cf * CF(0, 4, -12)).Position
	-- bandera de meta
	local fin = ChallengeService.placas[T.pisos]
	Kit.pieza(m, V(0.6, 10, 0.6), CF(fin + V(3.6, 5, 0)), "f0e6d8")
	Kit.pieza(m, V(0.4, 3.4, 5), CF(fin + V(3.6, 8.2, 2.6)), "ff4f7d")
	-- mostradores y cartel
	local c1 = p(V(4, 3.4, 1.6), V(-9, 2, -13), "1f57ad", { solido = true })
	local c2 = p(V(4, 3.4, 1.6), V(9, 2, -13), "c0392b", { solido = true })
	p(V(4.6, 0.6, 2.2), V(-9, 4, -13), "ffcf2e")
	p(V(4.6, 0.6, 2.2), V(9, 4, -13), "ffcf2e")
	boton(c1, "Empezar", "Contrarreloj", function(j)
		ChallengeService.contrarreloj(j)
	end)
	boton(c2, "Apuntarse", "Carrera", function(j)
		ChallengeService.apuntar(j)
	end)
	for _, x in { -8, 8 } do
		p(V(1.2, 13, 1.2), V(x, 6.5, -17.6), "5d6a86")
	end
	p(V(19, 5.4, 0.8), V(0, 14, -17.4), "ffcf2e")
	Kit.texto(p(V(17.6, 4.2, 1), V(0, 14, -17.6), "1b1433"), "TORRE DE SALTOS")
end

local function raiz(j: Player): BasePart?
	return j.Character and j.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function colocar(j: Player, x: number)
	local c = j.Character
	if c then
		local base = CF(ChallengeService.salida)
		local mira = ChallengeService.placas[1]
		c:PivotTo(CFrame.lookAt(base.Position, V(mira.X, base.Position.Y, mira.Z)) * CF(x, 0, 0))
	end
end

function ChallengeService.contrarreloj(j: Player): (boolean, string?)
	if carrera and carrera.corre and table.find(carrera.lista, j) then
		return false, "Estás en una carrera."
	end
	colocar(j, 0)
	local t0 = workspace:GetServerTimeNow()
	intentos[j] = { t0 = t0, sig = 1, carrera = false }
	j:SetAttribute("Reloj", t0)
	return true, "¡Sube hasta la bandera! Pasa por las placas amarillas."
end

-- Carrera: el primero que se apunta abre la espera; con dos o más se corre.
function ChallengeService.apuntar(j: Player): (boolean, string?)
	local c = carrera
	local ahora = workspace:GetServerTimeNow()
	if c and c.corre then
		return false, "Hay una carrera en marcha."
	end
	if not c then
		if ahora - ultimaCarrera < T.carrera.pausa then
			return false, "Próxima carrera en " .. math.ceil(T.carrera.pausa - (ahora - ultimaCarrera)) .. " s."
		end
		c = { corre = false, fin = ahora + T.carrera.espera, lista = {}, llegados = 0 }
		carrera = c
		workspace:SetAttribute("CarreraFin", c.fin)
		workspace:SetAttribute("Carrera", "espera")
		Remotes.Aviso:FireAllClients(j.DisplayName .. " abre una carrera. ¡Apúntate en Retos!", "raro")
	end
	if table.find(c.lista, j) then
		return false, "Ya estás apuntado."
	end
	table.insert(c.lista, j)
	j:SetAttribute("EnCarrera", true)
	workspace:SetAttribute("CarreraN", #c.lista)
	return true, "Apuntado. Empieza en " .. math.max(0, math.ceil(c.fin - ahora)) .. " s."
end

local function cerrarCarrera()
	local c = carrera
	carrera = nil
	ultimaCarrera = workspace:GetServerTimeNow()
	workspace:SetAttribute("Carrera", nil)
	workspace:SetAttribute("CarreraN", nil)
	if c then
		for _, j in c.lista do
			if j.Parent then
				j:SetAttribute("EnCarrera", nil)
				if intentos[j] and intentos[j].carrera then
					intentos[j] = nil
					j:SetAttribute("Reloj", nil)
				end
			end
		end
	end
end

local function meta(j: Player, x: Intento, seg: number)
	intentos[j] = nil
	j:SetAttribute("Reloj", nil)
	local p = DataService.get(j)
	if not p then
		return
	end
	if x.carrera then
		local c = carrera
		if c then
			c.llegados += 1
			local e = if c.llegados == 1 then T.carrera.primero else T.carrera.resto
			p.estrellas += e
			Remotes.Aviso:FireAllClients(j.DisplayName .. " llega " .. (if c.llegados == 1 then "en primer lugar" else "en el puesto " .. c.llegados) .. ": " .. string.format("%.1f s", seg), "raro")
			Remotes.Aviso:FireClient(j, "+" .. e .. " estrellas", "raro")
			if c.llegados >= #c.lista then
				cerrarCarrera()
			end
		end
	end
	-- la marca personal cuenta en los dos modos
	local mejor = p.torre == 0 or seg < p.torre
	if mejor then
		p.torre = math.floor(seg * 100) / 100
	end
	local e, nombre = 0, nil
	for i = #T.medallas, 1, -1 do
		local m = T.medallas[i]
		if seg <= m.seg and not p.medallas[m.nombre] then
			p.medallas[m.nombre] = true
			e += m.estrellas
			nombre = m.nombre
			if i == 1 then
				p.catalogo.podio = true
			end
		end
	end
	p.estrellas += e
	Remotes.Efecto:FireClient(j, "torre", seg, mejor, nombre, e)
	ChallengeService.alCambiar(j)
end

-- ---------- retos por bioma
function ChallengeService.empezarReto(j: Player, b: any): (boolean, string?)
	local r = type(b) == "number" and Config.Retos[b]
	local p, z = DataService.get(j), raiz(j)
	if not r or not p or not z then
		return false, nil
	end
	if retos[j] then
		return false, "Termina antes el reto que tienes."
	end
	if HeightMap.biomaEn(z.Position.Y - 3) ~= b then
		return false, "Este reto se empieza en " .. Config.Biomas[b].nombre .. "."
	end
	local fin = workspace:GetServerTimeNow() + r.seg
	retos[j] = { b = b, n = 0, fin = fin }
	if r.tipo == "parkour" then
		(ExplorationService.tramos[j] or {})[b] = nil
	end
	j:SetAttribute("RetoN", 0)
	j:SetAttribute("RetoFin", fin)
	j:SetAttribute("Reto", b)
	return true, r.texto
end

local function cerrarReto(j: Player)
	retos[j] = nil
	j:SetAttribute("Reto", nil)
end

function ChallengeService.avanzar(j: Player, tipo: string, b: number)
	local x = retos[j]
	local r = x and Config.Retos[x.b]
	if not x or not r or r.tipo ~= tipo or x.b ~= b then
		return
	end
	x.n += 1
	j:SetAttribute("RetoN", x.n)
	if x.n < r.meta then
		return
	end
	cerrarReto(j)
	local p = DataService.get(j)
	if not p then
		return
	end
	local P = Config.RetoPremio
	local clave, e, v = "b" .. b, 0, 0
	if not p.retos[clave] then
		p.retos[clave] = true
		e = P.base + P.porBioma * b
		p.estrellas += e
	end
	local u = premiado[j] or {}
	premiado[j] = u
	if os.clock() - (u[b] or -1e9) > P.pausa then
		u[b] = os.clock()
		v = ExplorationService.pagar(p, P.segundos, 40 * b)
	end
	Remotes.Efecto:FireClient(j, "reto", b, e, v)
	ChallengeService.alCambiar(j)
end

-- Un paso: puntos de control, límites de tiempo y salida de la carrera.
function ChallengeService.paso()
	local ahora = workspace:GetServerTimeNow()
	local c = carrera
	if c and not c.corre and ahora >= c.fin then
		for i = #c.lista, 1, -1 do
			if not c.lista[i].Parent then
				table.remove(c.lista, i)
			end
		end
		if #c.lista < 2 then
			for _, j in c.lista do
				Remotes.Aviso:FireClient(j, "Hace falta otro jugador. Prueba la contrarreloj.", "mal")
			end
			cerrarCarrera()
			ultimaCarrera = -1e9 -- no hubo carrera: se puede volver a abrir ya
		else
			c.corre, c.fin = true, ahora + 3 + T.carrera.dura
			workspace:SetAttribute("CarreraFin", c.fin)
			workspace:SetAttribute("Carrera", "corre")
			for i, j in c.lista do
				colocar(j, (i - (#c.lista + 1) / 2) * 1.1)
				intentos[j] = { t0 = ahora + 3, sig = 1, carrera = true }
				j:SetAttribute("Reloj", ahora + 3)
				local r = raiz(j)
				if r then -- quietos durante la cuenta atrás
					r.Anchored = true
					task.delay(3, function()
						r.Anchored = false
					end)
				end
			end
		end
	elseif c and c.corre and ahora > c.fin then
		Remotes.Aviso:FireAllClients("Se acabó el tiempo de la carrera.", "mal")
		cerrarCarrera()
	end
	for j, x in intentos do
		local r = raiz(j)
		if not r or not j.Parent then
			continue
		end
		local seg = ahora - x.t0
		local placa = ChallengeService.placas[x.sig * T.control]
		if (r.Position - placa - V(0, 3, 0)).Magnitude < 7 then
			x.sig += 1
			j:SetAttribute("Control", x.sig - 1)
			if x.sig * T.control > T.pisos then
				j:SetAttribute("Control", nil)
				if seg >= T.tiempoMin then
					meta(j, x, seg)
				else
					intentos[j] = nil
					j:SetAttribute("Reloj", nil)
				end
			end
		elseif not x.carrera and (seg > T.limite or V(r.Position.X - ChallengeService.salida.X, 0, r.Position.Z - ChallengeService.salida.Z).Magnitude > 75) then
			intentos[j] = nil
			j:SetAttribute("Reloj", nil)
			j:SetAttribute("Control", nil)
			Remotes.Aviso:FireClient(j, "Contrarreloj terminada. ¡Inténtalo otra vez!", "mal")
		end
	end
	for j, x in retos do
		if ahora > x.fin then
			cerrarReto(j)
			Remotes.Aviso:FireClient(j, "Se acabó el tiempo del reto. ¡Prueba otra vez!", "mal")
		end
	end
end

function ChallengeService.ir(j: Player)
	if not intentos[j] then
		colocar(j, 0)
	end
end

function ChallengeService.olvidar(j: Player)
	intentos[j], retos[j], premiado[j] = nil, nil, nil
	local c = carrera
	local i = c and table.find(c.lista, j)
	if c and i then
		table.remove(c.lista, i)
		if c.corre and (#c.lista == 0 or c.llegados >= #c.lista) then
			cerrarCarrera()
		end
	end
end

function ChallengeService.iniciar()
	ExplorationService.alHacer = ChallengeService.avanzar
	task.spawn(function()
		while true do
			ChallengeService.paso()
			task.wait(0.1)
		end
	end)
end

return ChallengeService
