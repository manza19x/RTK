--!strict
-- Genera la torre completa de islas flotantes. Es procedural pero siempre sale igual (semilla fija).
local PhysicsService = game:GetService("PhysicsService")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local BiomeService = {}

export type Punto = { bioma: number, pos: Vector3, suerte: number }
BiomeService.Puntos = {} :: { Punto }

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local azar = Random.new(20261224)

local function pieza(padre: Instance, tam: Vector3, cf: CFrame, color: Color3, o: any?): Part
	local op = o or {}
	local p = Instance.new("Part")
	p.Name = op.nombre or "Pieza"
	p.Size, p.CFrame, p.Color = tam, cf, color
	p.Material = if op.neon then Enum.Material.Neon else Enum.Material.Plastic
	p.Transparency = op.transp or 0
	p.Anchored = true
	p.CanCollide = op.solido == true
	p.CanTouch = false
	p.CanQuery = op.solido == true
	p.CastShadow = op.sombra ~= false and not op.neon
	if op.cilindro then
		p.Shape = Enum.PartType.Cylinder
	else
		local s = if op.neon then Enum.SurfaceType.Smooth else Enum.SurfaceType.Studs
		p.TopSurface, p.BottomSurface, p.LeftSurface, p.RightSurface, p.FrontSurface, p.BackSurface = s, s, s, s, s, s
	end
	if op.grupo then
		p.CollisionGroup = op.grupo
	end
	p.Parent = padre
	return p
end
BiomeService.pieza = pieza

-- Studs de verdad (geometría), repartidos en rejilla sobre una superficie redonda.
local function studs(padre: Instance, centro: Vector3, radio: number, color: Color3, paso: number, libre: ((number, number) -> boolean)?)
	local n = math.floor(radio / paso)
	for i = -n, n do
		for j = -n, n do
			local x, z = i * paso, j * paso
			if x * x + z * z < radio * radio and not (libre and libre(x, z)) then
				pieza(padre, V(0.6, paso * 0.56, paso * 0.56), CF(centro + V(x, 0.2, z)) * A(0, 0, math.pi / 2), color, { nombre = "Stud", cilindro = true, sombra = false })
			end
		end
	end
end

local function decorar(padre: Instance, b: number, p: Vector3, k: number)
	local a = azar:NextNumber(0, 6.28)
	local B = Config.Biomas[b]
	local function x(tam: Vector3, dx: number, y: number, dz: number, col: string | Color3, rot: CFrame?, neon: boolean?)
		pieza(padre, tam * k, CF(p) * A(0, a, 0) * CF(V(dx, y, dz) * k) * (rot or CF()), if type(col) == "string" then Color3.fromHex(col) else col, { neon = neon })
	end
	local v = azar:NextInteger(1, 3)
	if b == 1 or b == 2 then
		local h = if b == 2 then 9 else 5
		x(V(1.4, h, 1.4), 0, h / 2, 0, "7a4a2a")
		x(V(6, 3, 6), 0, h + 1, 0, if b == 1 then "4fae3a" else "1f7a44")
		x(V(4.4, 2.6, 4.4), 0.5, h + 3.4, -0.4, if b == 1 then "7ad14a" else "2fa35a")
		x(V(2.4, 1.8, 2.4), 0, h + 5.2, 0, if b == 1 then "a4e86a" else "49c878")
		if b == 2 then
			x(V(0.4, 5, 0.4), 2.7, h - 2, 1, "49c878")
			x(V(0.4, 3.6, 0.4), -2.6, h - 1.4, -1.4, "49c878")
		elseif v == 1 then
			x(V(0.9, 0.9, 0.3), 1.6, h + 1.4, -3.1, "ff4d5e")
		end
	elseif b == 3 then
		if v == 1 then
			for i = 0, 4 do
				x(V(12 - i * 2.4, 2, 12 - i * 2.4), 0, 1 + i * 2, 0, if i % 2 == 0 then "ffd27a" else "eebb5c")
			end
			x(V(1, 1, 1), 0, 11, 0, B.brillo, A(0.8, 0.8, 0), true)
		else
			x(V(1.8, 7, 1.8), 0, 3.5, 0, "3f9a4a")
			x(V(2.6, 1.3, 1.3), 1.8, 3.4, 0, "3f9a4a")
			x(V(1.3, 2.6, 1.3), 2.6, 5, 0, "4fb35c")
			x(V(1.2, 0.8, 1.2), 0, 7.3, 0, "ff6fa5")
		end
	elseif b == 4 then
		for i = 1, 3 do
			x(V(1.8, 5 + i * 2.2, 1.8), (i - 2) * 2, 2 + i, (i % 2) * 1.4, if i == 2 then B.brillo else Color3.fromHex("e8fbff"), A(0, 0.8, (i - 2) * -0.3), i == 2)
		end
	elseif b == 5 then
		if v == 1 then
			for s = -1, 1, 2 do
				x(V(1.8, 11, 1.8), s * 4, 5.5, 0, "fff0c8")
				x(V(2.6, 0.8, 2.6), s * 4, 0.4, 0, "ffd45a")
			end
			x(V(11.5, 1.6, 2.8), 0, 11.8, 0, "ffd45a")
		else
			x(V(7, 2.6, 5), 0, 1.6, 0, "ffffff")
			x(V(4.4, 2.4, 3.6), 0.8, 3.6, 0.4, "ffffff")
		end
	elseif b == 6 then
		if v == 1 then
			for i = 0, 3 do
				x(V(11 - i * 2.4, 2.4, 11 - i * 2.4), 0, 1.2 + i * 2.4, 0, if i % 2 == 0 then "2b181d" else "4a2a2c")
			end
			x(V(3, 0.8, 3), 0, 9.8, 0, "ffb01f", nil, true)
			x(V(1, 8, 0.5), 0.6, 5, -4.6, "ff5a14", A(-0.42, 0, 0), true)
		else
			x(V(1.4, 6, 1.4), 0, 2.6, 0, "2b181d", A(0.2, 0.6, 0.15))
			x(V(1, 3.6, 1), 1.3, 1.6, 0.5, "ff7a14", A(-0.2, 0, -0.3), true)
		end
	elseif b == 7 then
		local cols = { "ff4fe6", "38e1ff", "8f7bff" }
		for i = 1, 3 do
			x(V(1.3, 4 + i * 1.8, 1.3), (i - 2) * 1.7, 2 + i * 0.8, (i % 2) * 1.2, cols[i], A(0, 0.8, (i - 2) * -0.25), i < 3)
		end
	else
		for i = 1, 4 do
			x(V(2, 2, 2) * (1.2 - i * 0.15), (i % 2 - 0.5) * 3, 1.5 + i * 2.6, (i % 3 - 1) * 1.5, if i % 2 == 0 then "ff2fd0" else "2ffff0", A(i, i * 1.7, 0), true)
		end
		x(V(4, 5, 4), 0, 1, 0, "2b1248", A(0.2, 0.4, 0.1))
	end
end

local function isla(padre: Instance, b: number, c: Vector3, radio: number, adornos: number)
	local B = Config.Biomas[b]
	local m = Instance.new("Model")
	m.Name = "Isla"
	for i = 0, 2 do
		-- tres cuadrados girados: silueta redondeada pero cuadrada. Desfase mínimo contra parpadeos.
		pieza(m, V(radio * 1.5, 4, radio * 1.5), CF(c - V(0, 2 + i * 0.03, 0)) * A(0, i * math.pi / 6, 0), B.suelo, { nombre = "Suelo", solido = true, grupo = "Isla" })
	end
	for i = 0, 1 do
		pieza(m, V(radio * 1.47, 0.7, radio * 1.47), CF(c - V(0, 4.3 + i * 0.03, 0)) * A(0, i * math.pi / 4 + 0.13, 0), B.brillo, { neon = true, nombre = "Borde" })
	end
	for i = 0, 2 do
		pieza(m, V(radio * 1.44, radio * 0.1, radio * 1.44), CF(c - V(0, 4.62 + radio * 0.05 + i * 0.03, 0)) * A(0, i * math.pi / 6 + 0.13, 0), B.roca:Lerp(Color3.new(1, 1, 1), 0.06), { nombre = "Roca" })
	end
	local y, r = 4.6 + radio * 0.1, radio * 0.94
	for i = 1, 4 do
		local h = radio * 0.2
		pieza(m, V(r * 1.3, h, r * 1.24), CF(c - V(azar:NextNumber(-2, 2), y + h / 2, azar:NextNumber(-2, 2))) * A(0, i * 0.7, 0), B.roca:Lerp(Color3.new(), (i - 1) * 0.09), { nombre = "Roca" })
		y += h * 0.92
		r *= 0.68
	end
	studs(m, c, radio * 0.78, B.suelo:Lerp(Color3.new(1, 1, 1), 0.08), if radio > 50 then 11 else 8)
	for i = 1, adornos do
		local a = i / adornos * 6.28 + azar:NextNumber(-0.2, 0.2)
		decorar(m, b, c + V(math.sin(a) * radio * 0.74, 0, math.cos(a) * radio * 0.74), azar:NextNumber(0.9, 1.35) * (0.85 + b * 0.1))
	end
	m.Parent = padre
end

function BiomeService.iniciar()
	PhysicsService:RegisterCollisionGroup("Isla")
	PhysicsService:RegisterCollisionGroup("Subiendo") -- el personaje al subir atraviesa las islas
	PhysicsService:CollisionGroupSetCollidable("Isla", "Subiendo", false)
	local mundo = Instance.new("Folder")
	mundo.Name = "Mundo"
	local cfg = Config.Aparicion
	for b, B in Config.Biomas do
		local f = Instance.new("Folder")
		f.Name = b .. "_" .. B.nombre
		f.Parent = mundo
		local centro = V(0, B.y, 0)
		if b == 1 then
			-- suelo grande con las bases alrededor
			for i = 0, 2 do
				pieza(f, V(390, 10, 390), CF(0, -5 - i * 0.03, 0) * A(0, i * math.pi / 6, 0), B.suelo, { nombre = "Suelo", solido = true })
				pieza(f, V(360 - i * 80, 26, 360 - i * 80), CF(0, -23 - i * 24, 0) * A(0, i * 0.5, 0), B.roca:Lerp(Color3.new(), i * 0.1), { nombre = "Roca" })
			end
			studs(f, V(0, 0, 0), 112, B.suelo:Lerp(Color3.new(1, 1, 1), 0.1), 12, function(x, z)
				-- sin studs encima de la plaza ni de los caminos
				local r = math.sqrt(x * x + z * z)
				local paso = math.pi * 2 / Config.Bases.cantidad
				local desvio = (math.atan2(x, z) + paso / 2) % paso - paso / 2
				return r < 22 or math.abs(math.sin(desvio)) * r < 10
			end)
			-- plaza de salto en el centro y un camino hasta cada base
			for i = 0, 3 do
				pieza(f, V(0.5, 34 - i * 8, 34 - i * 8), CF(0, 0.15 + i * 0.14, 0) * A(0, 0, math.pi / 2), ({ Color3.fromHex("ffffff"), Color3.fromHex("38a4ff"), Color3.fromHex("ffffff"), B.brillo })[i + 1], { nombre = "Plaza", cilindro = true, neon = i == 3 })
			end
			for i = 1, Config.Bases.cantidad do
				local a = (i - 1) / Config.Bases.cantidad * 6.2832
				local dir = A(0, a, 0)
				for k = 0, 7 do
					pieza(f, V(9 + (k % 2) * 2, 0.5, 15), dir * CF((k % 3 - 1) * 0.8, 0.12 + (k % 2) * 0.05, 26 + k * 13.6), Color3.fromHex(if k % 2 == 0 then "e8bd7a" else "dcab63"), { nombre = "Camino" })
				end
			end
			for i = 1, 16 do
				local a = (i + 0.5) / 16 * 6.28
				decorar(f, 1, V(math.sin(a) * 222, 0, math.cos(a) * 222), azar:NextNumber(1.2, 2.2))
			end
			for i = 1, 8 do
				local a = (i + 0.5) / 8 * 6.28
				decorar(f, 1, V(math.sin(a) * 104, 0, math.cos(a) * 104), azar:NextNumber(1, 1.4))
			end
		else
			local a = b * 2.1
			centro = V(math.sin(a) * 42, B.y, math.cos(a) * 42)
			isla(f, b, centro, B.radio, 9)
		end
		for i = 1, cfg.puntosIsla do
			local a = i / cfg.puntosIsla * 6.28 + b
			local r = B.radio * 0.46
			table.insert(BiomeService.Puntos, { bioma = b, pos = centro + V(math.sin(a) * r, 0, math.cos(a) * r), suerte = 0 })
		end
		-- islotes entre este bioma y el siguiente: cuanto más altos, más suerte
		local techo = if Config.Biomas[b + 1] then Config.Biomas[b + 1].y else B.y + 165
		for i = 1, cfg.islotes do
			local t = 0.12 + (i - 1) / (cfg.islotes - 1) * 0.68
			local a = b * 0.9 + i * 2.4
			local r = 78 + b * 5 + (i % 2) * 26
			local pos = V(math.sin(a) * r, B.y + (techo - B.y) * t, math.cos(a) * r)
			isla(f, b, pos, 15 + b * 3, 2)
			table.insert(BiomeService.Puntos, { bioma = b, pos = pos, suerte = cfg.suerteAltura * t })
		end
	end
	-- nubes para que la subida tenga referencias de velocidad
	local nubes = Instance.new("Folder")
	nubes.Name = "Nubes"
	nubes.Parent = mundo
	for i = 1, 34 do
		local a, r, y = azar:NextNumber(0, 6.28), azar:NextNumber(210, 420), 90 + i * 42 + azar:NextNumber(-15, 15)
		local k = azar:NextNumber(1, 2)
		for j = 0, 2 do
			pieza(nubes, V(46 - j * 9, 9, 24 - j * 3) * k, CF(math.sin(a) * r, y, math.cos(a) * r) * A(0, a, 0) * CF(V((j - 1) * 20, (j % 2) * 5, j * 4) * k), Color3.new(1, 1, 1), { nombre = "Nube", sombra = false, transp = 0.12 })
		end
	end
	mundo.Parent = workspace
	return mundo
end

return BiomeService
