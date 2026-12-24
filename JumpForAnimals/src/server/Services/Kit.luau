--!strict
-- Herramientas de construcción del mapa.
local Kit = {}
local CF = CFrame.new
Kit.azar = Random.new(20261224)

function Kit.color(c: string | Color3): Color3
	return if type(c) == "string" then Color3.fromHex(c) else c
end

-- op: nombre, neon, transp, solido, grupo, sombra, cilindro, bola, cuna
function Kit.pieza(padre: Instance, tam: Vector3, cf: CFrame, color: string | Color3, o: any?): BasePart
	local op = o or {}
	local p: any = Instance.new((if op.cuna then "WedgePart" else "Part") :: any)
	p.Name = op.nombre or "Pieza"
	p.Size, p.CFrame, p.Color = tam, cf, Kit.color(color)
	p.Material = if op.neon then Enum.Material.Neon else Enum.Material.Plastic
	p.Transparency = op.transp or 0
	p.Anchored = true
	p.CanCollide = op.solido == true
	p.CanTouch = false
	p.CanQuery = op.solido == true
	-- las piezas pequeñas no dan sombra: es lo que más pesa en móviles
	p.CastShadow = op.sombra ~= false and not op.neon and math.max(tam.X, tam.Y, tam.Z) > 2.5 and (op.transp or 0) < 0.3
	if op.cilindro then
		p.Shape = Enum.PartType.Cylinder
	elseif op.bola then
		p.Shape = Enum.PartType.Ball
	elseif not op.cuna then
		local s = if op.neon then Enum.SurfaceType.Smooth else Enum.SurfaceType.Studs
		p.TopSurface, p.BottomSurface, p.LeftSurface, p.RightSurface, p.FrontSurface, p.BackSurface = s, s, s, s, s, s
	end
	if op.grupo then
		p.CollisionGroup = op.grupo
	end
	p.Parent = padre
	return p
end

-- Marca un modelo para que el cliente lo anime cuando esté cerca.
function Kit.animar(m: Instance, tipo: string, datos: { [string]: any })
	for k, v in datos do
		m:SetAttribute(k, v)
	end
	if m:IsA("Model") then
		m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- llega entero o no llega
	end
	m:AddTag(tipo)
end

-- Una obra es un modelo con su propio origen (cf) y escala (k). Devuelve la función para poner piezas dentro.
-- op.sub = { tipo, id, base, alto, ancho } mete la pieza en un submodelo que el cliente anima (copas, agua).
export type Poner = (Vector3, Vector3, string | Color3, any?) -> BasePart
function Kit.obra(padre: Instance, nombre: string, cf: CFrame, k: number): (Poner, Model)
	local m = Instance.new("Model")
	m.Name = nombre
	m.Parent = padre
	local subs: { [string]: Model } = {}
	return function(tam: Vector3, pos: Vector3, color: string | Color3, op: any?): BasePart
		local q = op or {}
		if q.solido and not q.grupo then
			q.grupo = "Isla" -- se atraviesa al subir saltando, igual que las islas
		end
		local destino = m
		if q.sub then
			local clave = q.sub.tipo .. q.sub.id
			destino = subs[clave]
			if not destino then
				destino = Instance.new("Model")
				destino.Name = q.sub.tipo
				destino.Parent = m
				subs[clave] = destino
				Kit.animar(destino, q.sub.tipo, { Centro = cf * CF(q.sub.base * k), Alto = (q.sub.alto or 0) * k, Ancho = (q.sub.ancho or 0) * k, Fase = pos.X + pos.Z })
			end
		end
		return Kit.pieza(destino, tam * k, cf * CF(pos * k) * (q.rot or CF()), color, q)
	end, m
end

-- Los studs sueltos y la hierba no se crean en el servidor: se anota dónde van y cada cliente genera
-- solo los cercanos, según su calidad gráfica. Antes eran más de mil piezas replicadas.
function Kit.superficie(suelo: BasePart, centro: Vector3, radio: number, paso: number, bioma: number)
	suelo:SetAttribute("Centro", centro)
	suelo:SetAttribute("Radio", radio)
	suelo:SetAttribute("Paso", paso)
	suelo:SetAttribute("Bioma", bioma)
	suelo:AddTag("Superficie")
end

function Kit.texto(p: BasePart, texto: string, color: string?, cara: Enum.NormalId?)
	local g = Instance.new("SurfaceGui")
	g.Face = cara or Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.LightInfluence = 0
	g.Parent = p
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.Text = texto
	l.TextColor3 = Color3.fromHex(color or "ffffff")
	l.Parent = g
	local b = Instance.new("UIStroke")
	b.Thickness = 4
	b.Color = Color3.fromHex("120d20")
	b.Parent = l
end

function Kit.chispas(p: BasePart, color: string, ritmo: number, vel: number, tam: number)
	local e = Instance.new("ParticleEmitter")
	e.Color = ColorSequence.new(Kit.color(color), Color3.new(1, 1, 1))
	e.Rate = ritmo
	e.Speed = NumberRange.new(vel * 0.7, vel)
	e.Lifetime = NumberRange.new(0.8, 1.5)
	e.SpreadAngle = Vector2.new(16, 16)
	e.Acceleration = Vector3.new(0, if vel > 0 then -vel * 1.4 else 0, 0)
	e.LightEmission = 0.7
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, tam), NumberSequenceKeypoint.new(1, 0) })
	e.Parent = p
end

return Kit
