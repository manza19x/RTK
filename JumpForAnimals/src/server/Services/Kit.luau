--!strict
-- Herramientas de construcción del mapa.
local Kit = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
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

-- Una obra es un modelo con su propio origen (cf) y escala (k). Devuelve la función para poner piezas dentro.
export type Poner = (Vector3, Vector3, string | Color3, any?) -> BasePart
function Kit.obra(padre: Instance, nombre: string, cf: CFrame, k: number): (Poner, Model)
	local m = Instance.new("Model")
	m.Name = nombre
	m.Parent = padre
	return function(tam: Vector3, pos: Vector3, color: string | Color3, op: any?): BasePart
		local q = op or {}
		if q.solido and not q.grupo then
			q.grupo = "Isla" -- se atraviesa al subir saltando, igual que las islas
		end
		return Kit.pieza(m, tam * k, cf * CF(pos * k) * (q.rot or CF()), color, q)
	end, m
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

-- Studs de verdad (geometría), en rejilla sobre una superficie redonda.
function Kit.studs(padre: Instance, centro: Vector3, radio: number, color: Color3, paso: number, libre: ((number, number) -> boolean)?)
	local n = math.floor(radio / paso)
	for i = -n, n do
		for j = -n, n do
			local x, z = i * paso, j * paso
			if x * x + z * z < radio * radio and not (libre and libre(x, z)) then
				Kit.pieza(padre, V(0.6, paso * 0.56, paso * 0.56), CF(centro + V(x, 0.2, z)) * A(0, 0, math.pi / 2), color, { nombre = "Stud", cilindro = true, sombra = false })
			end
		end
	end
end

return Kit
