--!strict
-- Bases personales en la Pradera: pedestales, cobro, cartel del dueño, aspecto por nivel y decoraciones.
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Economy = require(RS.Shared.Economy)
local Muebles = require(RS.Shared.Muebles)
local Kit = require(script.Parent.Kit)
local BaseService = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
type Parcela = { modelo: Model, cf: CFrame, dueno: Player?, huecos: { Model }, nivel: Instance?, decor: { [string]: Instance }, luces: { PointLight }, muebles: { [string]: Instance } }
local parcelas: { Parcela } = {}
-- muro, borde, suelo claro, suelo oscuro, brillo
local TEMAS = {
	{ "9a6a3c", "d9a35c", "e6bd7e", "d6a761", "8fd14f" },
	{ "7f8fb5", "dbe4fa", "c3cfe8", "aab9d8", "7fe6ff" },
	{ "1c5fae", "ffc933", "f3dca0", "e2c47a", "2fe9ff" },
	{ "2a1d26", "ff8a2a", "5a434c", "453239", "ffc22e" },
	{ "2b1748", "ffd23f", "4d2d7a", "3a2060", "2ffff0" },
}
BaseService.TEMAS = TEMAS
BaseService.alCobrar = function(_jugador: Player) end

local function huecoPos(i: number): Vector3
	return V(((i - 1) % 6 - 2.5) * 9.2, 1.2, 16 - math.floor((i - 1) / 6) * 10.5)
end

-- ---------- aspecto que cambia con el nivel de la base
local function construirNivel(par: Parcela, n: number, t: { string }): Instance
	local f, L = Config.Bases.ancho, Config.Bases.fondo
	local p, m = Kit.obra(par.modelo, "Nivel" .. n, par.cf, 1)
	-- suelo a cuadros con borde de luz
	for x = 0, 3 do
		for z = 0, 3 do
			p(V(f / 4 - 0.4, 0.2, L / 4 - 0.4), V((x - 1.5) * f / 4, 1.05, (z - 1.5) * L / 4), if (x + z) % 2 == 0 then t[3] else t[4])
		end
	end
	for s = -1, 1, 2 do
		p(V(0.5, 0.3, L - 4), V(s * (f / 2 - 2.2), 1.2, 0), t[5], { neon = true })
		-- muros con remate y pilares
		p(V(1.6, 4, L - 2), V(s * (f / 2 - 0.8), 3, 0), t[1], { solido = true })
		p(V(2.2, 0.7, L - 2), V(s * (f / 2 - 0.8), 5.3, 0), t[2])
		for i = -2, 2 do
			p(V(2.4, 5.6, 2.4), V(s * (f / 2 - 0.8), 3.6, i * 12), t[1])
			p(V(3, 0.8, 3), V(s * (f / 2 - 0.8), 6.7, i * 12), t[2])
			if n >= 2 then
				p(V(1.3, 1.6, 1.3), V(s * (f / 2 - 0.8), 7.9, i * 12), t[5], { neon = true, rot = A(0, 0.8, 0) })
			end
		end
		-- torres de la entrada
		local h = 12 + n * 1.6
		p(V(5, h, 5), V(s * (f / 2 - 2.5), h / 2 + 1, -L / 2 + 2.5), t[1], { solido = true })
		for i = 1, 3 do
			p(V(5.4, 0.7, 5.4), V(s * (f / 2 - 2.5), 1 + i * h / 3.4, -L / 2 + 2.5), t[2])
		end
		for i = 0, 3 do
			p(V(6.4 - i * 1.5, 1.3, 6.4 - i * 1.5), V(s * (f / 2 - 2.5), h + 1.6 + i * 1.3, -L / 2 + 2.5), if i % 2 == 0 then t[2] else t[1])
		end
		if n >= 4 then
			p(V(1.8, 3, 1.8), V(s * (f / 2 - 2.5), h + 8, -L / 2 + 2.5), t[5], { neon = true, rot = A(0, 0.8, 0) })
		end
	end
	p(V(f - 3.4, 4, 1.6), V(0, 3.05, L / 2 - 0.8), t[1], { solido = true })
	p(V(f - 3.4, 0.7, 2.2), V(0, 5.4, L / 2 - 0.8), t[2])
	-- arco de la entrada, donde va el cartel
	p(V(f - 10, 2.2, 2), V(0, 13.4, -L / 2 + 2.5), t[1])
	p(V(f - 9, 0.7, 2.6), V(0, 14.8, -L / 2 + 2.5), t[2])
	if n >= 3 then -- columnas y fondo con emblema
		for i = -1, 1, 2 do
			p(V(3, 13, 3), V(i * 14, 7.5, L / 2 - 2), t[2])
			p(V(4, 1, 4), V(i * 14, 14.4, L / 2 - 2), t[1])
		end
		p(V(31, 2, 2.4), V(0, 15.6, L / 2 - 2), t[2])
		p(V(4, 4, 1), V(0, 12, L / 2 - 2), t[5], { neon = true, rot = A(0, 0, 0.785) })
	end
	if n >= 5 then -- corona flotante
		for i = 0, 11 do
			local a = i / 12 * math.pi * 2
			p(V(2.6, if i % 2 == 0 then 4 else 2.2, 1), V(math.sin(a) * 9, 30, math.cos(a) * 9), if i % 2 == 0 then t[2] else t[5], { neon = i % 2 == 1, rot = A(0, a, 0) })
		end
	end
	return m
end

-- ---------- decoraciones que se compran con estrellas
local DECOR: { [string]: (Instance, CFrame) -> () } = {}
function DECOR.flores(padre, cf)
	local p = Kit.obra(padre, "flores", cf, 1)
	local cols = { "ff5d8f", "ffd23f", "ffffff", "b388ff" }
	for s = -1, 1, 2 do
		p(V(3, 1, 50), V(s * 33.4, 0.5, 0), "8a5a36")
		for i = 0, 15 do
			local z = -23 + i * 3.1
			p(V(0.4, 1.8, 0.4), V(s * 33.4, 1.8, z), "3f9a3a")
			p(V(1.7, 0.6, 1.7), V(s * 33.4 + (i % 2 - 0.5), 2.8, z), cols[i % 4 + 1], { rot = A(0, i, 0) })
			p(V(0.7, 0.8, 0.7), V(s * 33.4 + (i % 2 - 0.5), 2.9, z), "fff3a8")
		end
	end
end
function DECOR.faroles(padre, cf)
	for i = 0, 5 do
		local p, m = Kit.obra(padre, "faroles", cf * CF(-23 + i * 9.2, 13 + (i % 2) * 2, 6), 1)
		p(V(2.4, 3, 2.4), V(0, 0, 0), if i % 2 == 0 then "ff5d4d" else "ffd23f", { neon = true })
		p(V(3, 0.6, 3), V(0, 1.7, 0), "3a2a20")
		p(V(3, 0.6, 3), V(0, -1.7, 0), "3a2a20")
		p(V(0.4, 1.8, 0.4), V(0, -2.7, 0), "ffd23f")
		Kit.animar(m, "Flota", { Amp = 0.7, Vel = 0.8, Fase = i, Centro = m:GetPivot() })
	end
end
function DECOR.fuente(padre, cf)
	require(script.Parent.Monumentos).fuente(padre, cf * CF(-22, 0, -39), 0.75)
end
function DECOR.cerezos(padre, cf)
	local p = Kit.obra(padre, "cerezos", cf, 1)
	for i, x in { -22, 0, 22 } do
		p(V(1.8, 8, 1.8), V(x, 4, 36), "6b4526")
		p(V(9, 3.6, 7), V(x, 9.4, 36), "ff9ec4")
		p(V(6.6, 3.2, 6), V(x + 1, 12.2, 35.4), "ffc4dc", { rot = A(0, i, 0) })
		p(V(4, 2, 4), V(x, 14.6, 36), "ffe0ec")
		for j = 0, 3 do
			p(V(0.9, 0.2, 0.9), V(x + j * 2 - 3, 0.2, 32 + j % 2 * 2), "ff9ec4", { rot = A(0, j, 0) })
		end
	end
end
function DECOR.banderas(padre, cf)
	local cols = { "ff4f7d", "38a4ff", "ffcf2e", "46e070", "a640ff" }
	local p = Kit.obra(padre, "banderas", cf, 1)
	for s = -1, 1, 2 do
		for i = -2, 2 do
			p(V(0.5, 9, 0.5), V(s * 30.2, 11, i * 12), "f0e6d8")
			p(V(0.3, 3.4, 5), V(s * 30.2, 13.4, i * 12 + 2.6), cols[i + 3])
			p(V(0.35, 1.4, 1.4), V(s * 30.2, 13.4, i * 12 + 2.6), "ffffff", { rot = A(0.785, 0, 0) })
		end
	end
end
function DECOR.cristales(padre, cf)
	for i = 0, 3 do
		require(script.Parent.Monumentos).cristalFlotante(padre, (cf * CF(if i < 2 then -28 else 28, 13, if i % 2 == 0 then 8 else 24)).Position, 1, i)
	end
end
function DECOR.estatua(padre, cf)
	local p = Kit.obra(padre, "estatua", cf * CF(22, 0, -39) * A(0, 0, 0), 1)
	p(V(9, 2, 9), V(0, 1, 0), "5d6a86", { solido = true })
	p(V(7, 1.4, 7), V(0, 2.7, 0), "7f8fb5")
	p(V(3.6, 3.4, 5), V(0, 7.4, 0.6), "ffcf3d") -- animal dorado
	for _, x in { -1.2, 1.2 } do
		for _, z in { -1.2, 2.4 } do
			p(V(1.1, 2.6, 1.1), V(x, 4.6, z), "f0b62a")
		end
		p(V(1, 1.8, 0.8), V(x, 13.6, -2.2), "f0b62a")
		p(V(0.8, 1, 0.3), V(x * 0.8, 11.6, -4.4), "3a2a10")
	end
	p(V(4.4, 3.8, 3.8), V(0, 11, -2.4), "ffcf3d")
	p(V(1.8, 1.2, 0.8), V(0, 10.1, -4.6), "fff0b8")
	p(V(0.9, 3.4, 0.9), V(0, 9.8, 3.4), "f0b62a", { rot = A(0.5, 0, 0) })
end
function DECOR.portal(padre, cf)
	require(script.Parent.Monumentos).portal(padre, cf * CF(0, 0, 44), 0.75)
end

-- ---------- cartel con nombre y avatar
local function cartel(par: Parcela)
	local t = Kit.pieza(par.modelo, V(26, 8, 0.8), par.cf * CF(0, 19.6, -Config.Bases.fondo / 2 + 2.5), "241c3f", { nombre = "Cartel" })
	Kit.pieza(par.modelo, V(27.4, 9.4, 0.5), par.cf * CF(0, 19.6, -Config.Bases.fondo / 2 + 2.9), "ffcf2e", { nombre = "Marco" })
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.CanvasSize = Vector2.new(780, 240)
	g.LightInfluence = 0
	g.Parent = t
	local foto = Instance.new("ImageLabel")
	foto.Name = "Avatar"
	foto.Size = UDim2.fromOffset(200, 200)
	foto.Position = UDim2.fromOffset(20, 20)
	foto.BackgroundColor3 = Color3.fromHex("38a4ff")
	foto.Visible = false
	foto.Parent = g
	local r = Instance.new("UICorner")
	r.CornerRadius = UDim.new(0, 40)
	r.Parent = foto
	for i, n in { "Nombre", "Detalle" } do
		local l = Instance.new("TextLabel")
		l.Name = n
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.FredokaOne
		l.TextScaled = true
		l.TextColor3 = if i == 1 then Color3.new(1, 1, 1) else Color3.fromHex("46e070")
		l.Size = UDim2.fromOffset(if i == 1 then 520 else 480, if i == 1 then 110 else 70)
		l.Position = UDim2.fromOffset(240, if i == 1 then 24 else 142)
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.Text = if i == 1 then "Base libre" else ""
		l.Parent = g
	end
end

local function actualizarCartel(par: Parcela, texto: string)
	local g = (par.modelo :: any).Cartel.SurfaceGui
	local j = par.dueno
	g.Nombre.Text = if j then j.DisplayName else "Base libre"
	g.Detalle.Text = texto
	g.Avatar.Visible = j ~= nil
	g.Avatar.Image = if j then "rbxthumb://type=AvatarHeadShot&id=" .. j.UserId .. "&w=150&h=150" else ""
end
BaseService.actualizarCartel = function(j: Player, texto: string)
	local par = BaseService.de(j)
	if par then
		actualizarCartel(par, texto)
	end
end

function BaseService.iniciar(padre: Instance)
	local cfg = Config.Bases
	for i = 1, cfg.cantidad do
		local a = (i - 1) / cfg.cantidad * math.pi * 2
		local pos = V(math.sin(a) * cfg.radio, 0, math.cos(a) * cfg.radio)
		local m = Instance.new("Model")
		m.Name = "Base" .. i
		local cf = CFrame.lookAt(pos, V(0, 0, 0)) -- el frente (-Z local) mira a la torre
		m.PrimaryPart = Kit.pieza(m, V(cfg.ancho, 1, cfg.fondo), cf * CF(0, 0.5, 0), "b98f5e", { nombre = "Tarima", solido = true }) :: any
		-- placa de cobro: moneda gigante en una plataforma
		local cobro = Kit.pieza(m, V(13, 0.6, 8), cf * CF(0, 1.4, -21), "3ddc64", { nombre = "Cobro", solido = true })
		cobro.CanTouch = true
		Kit.pieza(m, V(14.4, 0.4, 9.4), cf * CF(0, 1.25, -21), "ffffff", { nombre = "BordeCobro", neon = true })
		local q, moneda = Kit.obra(m, "Moneda", cf * CF(0, 6.4, -21), 1)
		q(V(0.9, 4.6, 4.6), V(0, 0, 0), "ffd23f", { cilindro = true, rot = A(0, math.pi / 2, 0) })
		q(V(1.1, 3.4, 3.4), V(0, 0, 0), "f0a81e", { cilindro = true, rot = A(0, math.pi / 2, 0) })
		q(V(0.7, 2.2, 1.3), V(0, 0, 0), "fff0a8")
		Kit.animar(moneda, "Flota", { Amp = 0.5, Vel = 1, Fase = i, Giro = 1.6, Centro = moneda:GetPivot() })
		local par: Parcela = { modelo = m, cf = cf, dueno = nil, huecos = {}, nivel = nil, decor = {}, luces = {}, muebles = {} }
		for s = -1, 1, 2 do -- iluminación propia
			for z = -1, 1, 2 do
				local foco = Kit.pieza(m, V(0.4, 0.4, 0.4), cf * CF(s * 18, 11, z * 14), "ffffff", { transp = 1, nombre = "Foco" })
				local luz = Instance.new("PointLight")
				luz.Range, luz.Brightness, luz.Shadows = 26, 0.7, false
				luz.Parent = foco
				table.insert(par.luces, luz)
			end
		end
		cartel(par)
		par.nivel = construirNivel(par, 1, TEMAS[1])
		cobro.Touched:Connect(function(t: BasePart)
			local d = par.dueno
			if d and d.Character and t:IsDescendantOf(d.Character) then
				BaseService.alCobrar(d)
			end
		end)
		m:SetAttribute("Base", i)
		m:SetAttribute("Nivel", 1)
		m:AddTag("Base")
		m.Parent = padre
		parcelas[i] = par
	end
end

function BaseService.asignar(jugador: Player): boolean
	for i, par in parcelas do
		if not par.dueno then
			par.dueno = jugador
			par.modelo:SetAttribute("Dueno", jugador.UserId)
			par.modelo:SetAttribute("Nombre", jugador.DisplayName)
			jugador:SetAttribute("Base", i)
			actualizarCartel(par, "")
			return true
		end
	end
	return false
end

function BaseService.de(jugador: Player): Parcela?
	for _, par in parcelas do
		if par.dueno == jugador then
			return par
		end
	end
	return nil
end

-- duenno: por defecto, su propia base
function BaseService.enCasa(jugador: Player, duenno: Player?): boolean
	local par, c = BaseService.de(duenno or jugador), jugador.Character
	local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	return par ~= nil and r ~= nil and (r.Position - par.cf.Position).Magnitude < 60
end

function BaseService.llevar(jugador: Player, duenno: Player?)
	local par, c = BaseService.de(duenno or jugador), jugador.Character
	if par and c then
		c:PivotTo(par.cf * CF(0, 6, -(Config.Bases.fondo / 2 + 5)))
	end
end

-- Rectángulos que ya ocupan las decoraciones de estrellas.
function BaseService.ocupado(p: any): { { number } }
	local r = {}
	for id, rects in Config.Construir.decor do
		if p.decor[id] then
			for _, q in rects do
				table.insert(r, q)
			end
		end
	end
	return r
end

local function mueble(par: Parcela, x: any): Instance
	local d = Muebles.porId[x.id]
	local _, alto = Muebles.problema(Config.Construir.zonas, {}, {}, x.id, x.x, x.z, x.r)
	local p, m = Kit.obra(par.modelo, "Mueble", par.cf * CF(x.x, alto, x.z) * A(0, x.r * math.pi / 2, 0), 1)
	for _, q in d.piezas do
		local o = q[8] or {}
		local giro = A(0, o.g or 0, 0)
		local pieza = p(V(q[1], q[2], q[3]), V(q[4], q[5], q[6]), q[7], { solido = o.s, neon = o.n, transp = o.t, cilindro = o.c, rot = if o.c then A(0, 0, math.pi / 2) else giro })
		if o.l then
			local luz = Instance.new("PointLight")
			luz.Color, luz.Range, luz.Brightness, luz.Shadows = Color3.fromHex(o.l), 14, 0.9, false
			luz.Parent = pieza
		end
		if o.agua then
			Kit.chispas(pieza, "7fe0ff", 10, 9, 0.6)
		end
	end
	return m
end

local function pedestal(par: Parcela, i: number): Model
	local cf = par.cf * CF(huecoPos(i))
	local m = Instance.new("Model")
	m.Name = "Hueco" .. i
	Kit.pieza(m, V(8.4, 0.5, 9), cf * CF(0, 0, 0), "ffffff", { nombre = "Pie", solido = true })
	local tapa = Kit.pieza(m, V(7.4, 0.5, 8), cf * CF(0, 0.45, 0), "ffffff", { nombre = "Tapa", solido = true })
	Kit.pieza(m, V(7.8, 0.2, 8.4), cf * CF(0, 0.25, 0), "ffffff", { nombre = "Luz", neon = true })
	for s = -1, 1, 2 do
		Kit.pieza(m, V(0.9, 1, 0.9), cf * CF(s * 3.6, 0.6, -4), "ffffff", { nombre = "Esquina" })
	end
	tapa:AddTag("Hueco")
	m.Parent = par.modelo
	return m
end

-- Actualiza solo lo que cambió.
function BaseService.refrescar(jugador: Player, p: any)
	local par = BaseService.de(jugador)
	if not par then
		return
	end
	-- la skin cambia los colores; las torres, columnas y adornos siguen dependiendo del nivel
	local skin = Economy.Cosmetico.skin[p.puesto.skin]
	local tema: { string } = skin and skin.tema or TEMAS[p.nivelBase]
	local aspecto = p.nivelBase .. p.puesto.skin
	if par.modelo:GetAttribute("Aspecto") ~= aspecto then
		par.modelo:SetAttribute("Aspecto", aspecto)
		if par.nivel then
			par.nivel:Destroy()
		end
		par.nivel = construirNivel(par, p.nivelBase, tema)
		par.modelo:SetAttribute("Nivel", p.nivelBase)
	end
	for _, luz in par.luces do
		luz.Color = Color3.fromHex(tema[5]):Lerp(Color3.new(1, 1, 1), 0.55)
		luz.Brightness = 0.5 + p.nivelBase * 0.25
	end
	for i = 1, p.espacios do
		local h: any = par.huecos[i]
		if not h then
			h = pedestal(par, i)
			par.huecos[i] = h
		end
		h.Pie.Color = Color3.fromHex(tema[1])
		h.Tapa.Color = Color3.fromHex(tema[2])
		h.Luz.Color = Color3.fromHex(tema[5])
		h.Tapa:SetAttribute("Animal", p.colocados[tostring(i)])
	end
	for i = #par.huecos, p.espacios + 1, -1 do
		par.huecos[i]:Destroy()
		par.huecos[i] = nil
	end
	for _, d in Config.Decoraciones do
		local puesta = par.decor[d.id]
		if p.decor[d.id] and not puesta then
			local f = Instance.new("Folder")
			f.Name = "Decor_" .. d.id
			f.Parent = par.modelo
			DECOR[d.id](f, par.cf)
			par.decor[d.id] = f
		elseif puesta and not p.decor[d.id] then
			puesta:Destroy()
			par.decor[d.id] = nil
		end
	end
	BaseService.amueblar(jugador, p)
end

-- Muebles del modo construcción: se crean los nuevos y se quitan los que ya no están.
function BaseService.amueblar(jugador: Player, p: any)
	local par = BaseService.de(jugador)
	if not par then
		return
	end
	local quiero = {}
	for _, x in p.muebles do
		quiero[x.id .. "," .. x.x .. "," .. x.z .. "," .. x.r] = x
	end
	for k, m in par.muebles do
		if not quiero[k] then
			m:Destroy()
			par.muebles[k] = nil
		end
	end
	for k, x in quiero do
		if not par.muebles[k] then
			par.muebles[k] = mueble(par, x)
		end
	end
end

function BaseService.liberar(jugador: Player)
	local par = BaseService.de(jugador)
	if not par then
		return
	end
	for _, h in par.huecos do
		h:Destroy()
	end
	for _, d in par.decor do
		d:Destroy()
	end
	if par.nivel then
		par.nivel:Destroy()
	end
	for _, d in par.muebles do
		d:Destroy()
	end
	par.huecos, par.decor, par.muebles, par.dueno = {}, {}, {}, nil
	par.nivel = construirNivel(par, 1, TEMAS[1])
	par.modelo:SetAttribute("Nivel", 1)
	par.modelo:SetAttribute("Aspecto", nil)
	par.modelo:SetAttribute("Dueno", nil)
	par.modelo:SetAttribute("Nombre", nil)
	actualizarCartel(par, "")
end

return BaseService
