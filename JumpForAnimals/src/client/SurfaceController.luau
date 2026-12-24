--!strict
-- Studs y hierba: se generan solo cerca de la cámara y se reciclan. En calidad baja no se crean.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Calidad = require(script.Parent.Calidad)
local Surface = { efectos = true }

type Celda = { p: BasePart, base: CFrame, fase: number }
local studs: { [string]: BasePart } = {}
local hierba: { [string]: Celda } = {}
local libresS: { BasePart }, libresH: { BasePart } = {}, {}
local carpeta: Folder
local FUERA = CFrame.new(0, -5000, 0)

-- En la Pradera no hay studs ni hierba sobre la plaza, los caminos ni los edificios.
function Surface.libre(bioma: number, x: number, z: number): boolean
	local r = math.sqrt(x * x + z * z)
	if bioma ~= 1 then
		return r > 0
	end
	local paso = math.pi * 2 / Config.Bases.cantidad
	local desvio = (math.atan2(x, z) + paso / 2) % paso - paso / 2
	if r < 48 or (r < 142 and math.abs(math.sin(desvio)) * r < 12) then
		return false
	end
	if r > 132 and r < 200 and math.abs(math.sin(desvio)) * r < 36 then
		return false -- bases
	end
	-- edificios: un círculo en el centro de cada sector
	local s = (math.floor(math.atan2(x, z) / paso) + 0.5) * paso
	return (x - math.sin(s) * 80) ^ 2 + (z - math.cos(s) * 80) ^ 2 > 22 * 22
end

local function nueva(libres: { BasePart }, cilindro: boolean): BasePart
	local p = table.remove(libres)
	if p then
		return p
	end
	local q = Instance.new("Part")
	q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch, q.CastShadow = true, false, false, false, false
	q.Material = Enum.Material.Plastic
	if cilindro then
		q.Shape = Enum.PartType.Cylinder
	end
	q.Parent = carpeta
	return q
end

local function ruido(i: number, j: number): number
	return (math.sin(i * 12.9898 + j * 78.233) * 43758.5453) % 1
end

function Surface.repasar(ojo: Vector3)
	local q = Calidad.v
	local quieroS: { [string]: { any } }, quieroH: { [string]: { any } } = {}, {}
	local nS, nH = 0, 0
	for _, s in CollectionService:GetTagged("Superficie") do
		local c, radio = s:GetAttribute("Centro"), s:GetAttribute("Radio")
		if typeof(c) == "Vector3" and type(radio) == "number" and math.abs(ojo.Y - c.Y) < 90 then
			local paso, b = s:GetAttribute("Paso") :: number, s:GetAttribute("Bioma") :: number
			local d = Vector3.new(ojo.X - c.X, 0, ojo.Z - c.Z)
			if d.Magnitude < radio + 90 then
				local function recorrer(pasoR: number, ver: number, tope: number, destino: { [string]: { any } }, cuenta: number, clave: string): number
					local i0, j0 = math.round(d.X / pasoR), math.round(d.Z / pasoR)
					local k = math.floor(ver / pasoR)
					for i = i0 - k, i0 + k do
						for j = j0 - k, j0 + k do
							local x, z = i * pasoR, j * pasoR
							local lejos = (x - d.X) ^ 2 + (z - d.Z) ^ 2
							if cuenta < tope and lejos < ver * ver and x * x + z * z < radio * radio and Surface.libre(b, x, z) then
								cuenta += 1
								destino[clave .. c.Y .. "," .. math.floor(c.X) .. "," .. i .. "," .. j] = { c, x, z, b, paso, i, j }
							end
						end
					end
					return cuenta
				end
				nS = recorrer(paso, 70, q.studs, quieroS, nS, "s")
				nH = recorrer(7, 42, if Surface.efectos then q.hierba else 0, quieroH, nH, "h")
			end
		end
	end
	for k, p in studs do
		if not quieroS[k] then
			studs[k] = nil
			p.CFrame = FUERA
			table.insert(libresS, p)
		end
	end
	for k, h in hierba do
		if not quieroH[k] then
			hierba[k] = nil
			h.p.CFrame = FUERA
			table.insert(libresH, h.p)
		end
	end
	for k, x in quieroS do
		if not studs[k] then
			local p = nueva(libresS, true)
			p.Size = Vector3.new(0.6, x[5] * 0.56, x[5] * 0.56)
			p.Color = Config.Biomas[x[4]].suelo:Lerp(Color3.new(1, 1, 1), 0.09)
			p.CFrame = CFrame.new(x[1] + Vector3.new(x[2], 0.2, x[3])) * CFrame.Angles(0, 0, math.pi / 2)
			studs[k] = p
		end
	end
	for k, x in quieroH do
		if not hierba[k] then
			local r = ruido(x[6], x[7])
			local B = Config.Biomas[x[4]]
			local p = nueva(libresH, false)
			local alto = 1.2 + r * 1.5
			p.Size = Vector3.new(0.4, alto, 0.4)
			p.Color = if x[4] >= 6 then B.suelo:Lerp(B.brillo, 0.5) else B.suelo:Lerp(Color3.new(), 0.12 + r * 0.16)
			local base = CFrame.new(x[1] + Vector3.new(x[2] + (r - 0.5) * 5, 0, x[3] + (ruido(x[7], x[6]) - 0.5) * 5)) * CFrame.Angles(0, r * 6.28, 0)
			p.CFrame = base * CFrame.new(0, alto / 2, 0)
			hierba[k] = { p = p, base = base, fase = r * 6.28 + x[2] * 0.12 }
		end
	end
end

function Surface.iniciar()
	carpeta = Instance.new("Folder")
	carpeta.Name = "SuperficieLocal"
	carpeta.Parent = workspace
	task.spawn(function()
		while true do
			Surface.repasar(Calidad.ojo())
			task.wait(0.35)
		end
	end)
	local n = 0
	RunService.RenderStepped:Connect(function()
		n += 1
		if n % 2 ~= 0 then
			return
		end
		local t = os.clock()
		local partes, cfs = {}, {}
		for _, h in hierba do
			table.insert(partes, h.p)
			-- la brisa avanza por el prado: la fase depende de la posición
			table.insert(cfs, h.base * CFrame.Angles(math.sin(t * 2.1 + h.fase) * 0.24, 0, math.cos(t * 1.7 + h.fase) * 0.16) * CFrame.new(0, h.p.Size.Y / 2, 0))
		end
		if #partes > 0 then
			workspace:BulkMoveTo(partes, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

return Surface
