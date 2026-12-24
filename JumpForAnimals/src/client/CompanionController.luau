--!strict
-- Animal acompañante: sigue a cada jugador que lleve uno. Solo existe en los clientes.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Builder = require(RS.Shared.AnimalBuilder)
local Economy = require(RS.Shared.Economy)
local Calidad = require(script.Parent.Calidad)
local Jump = require(script.Parent.JumpController)
local Companion = {}

type Amigo = { clave: string, vivo: Builder.Vivo, pos: Vector3, giro: number }
local amigos: { [Player]: Amigo } = {}
local carpeta: Folder
local vidas: { [Player]: { estela: Trail, caida: number } } = {}

local function quitar(j: Player)
	local a = amigos[j]
	if a then
		amigos[j] = nil
		a.vivo.modelo:Destroy()
	end
end

function Companion.repasar(ojo: Vector3)
	local cuenta = 0
	for _, j in Players:GetPlayers() do
		local clave = j:GetAttribute("Mascota")
		local r = j.Character and j.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local cerca = r and (r.Position - ojo).Magnitude < 160
		local vale = cerca and Economy.leer(clave) ~= nil and (j == Players.LocalPlayer or cuenta < 5)
		if vale and r then
			cuenta += 1
			local a = amigos[j]
			if a and a.clave ~= clave then
				quitar(j)
				a = nil :: any
			end
			if not a then
				local t = Builder.tamano(clave :: string)
				local v = Builder.crear(clave :: string, math.min(3.4 / t.X, 3.6 / t.Y), false, Calidad.nivel == "baja")
				v.modelo.Parent = carpeta
				amigos[j] = { clave = clave :: string, vivo = v, pos = r.Position - Vector3.new(0, 3, 0), giro = 0 }
			end
		else
			quitar(j)
		end
	end
	for j in amigos do
		if not j.Parent then
			quitar(j)
		end
	end
end

-- La estela y el aterrizaje de los demás jugadores también se ven (los tuyos los lleva JumpController).
local function verOtros(t: number)
	for _, j in Players:GetPlayers() do
		local r = j ~= Players.LocalPlayer and j.Character and j.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local d = vidas[j]
		if r then
			if not d or d.estela.Parent ~= r then
				local a, b, e = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Trail")
				a.Position, b.Position = Vector3.new(-1.2, 0, 0), Vector3.new(1.2, 0, 0)
				a.Parent, b.Parent = r, r
				e.Attachment0, e.Attachment1 = a, b
				e.Lifetime, e.LightEmission = 0.45, 0.7
				e.Transparency = NumberSequence.new(0.25, 1)
				e.WidthScale = NumberSequence.new(1, 0.1)
				e.Parent = r
				d = { estela = e, caida = 0 }
				vidas[j] = d
			end
			local v = r.AssemblyLinearVelocity.Y
			d.estela.Enabled = Jump.ajustes.efectos and math.abs(v) > 90
			if d.estela.Enabled then
				d.estela.Color = ColorSequence.new(Jump.colores(j, r.Position.Y - 3, t))
			end
			if v < -60 then
				d.caida = -v
			elseif d.caida > 0 and v > -5 then
				if (r.Position - Calidad.ojo()).Magnitude < 200 then
					Jump.aterrizar(r.Position - Vector3.new(0, 2.7, 0), (j:GetAttribute("aterrizaje") or "onda") :: string, math.clamp(d.caida / 260, 0.2, 1))
				end
				d.caida = 0
			end
		elseif d then
			vidas[j] = nil
		end
	end
	for j in vidas do
		if not j.Parent then
			vidas[j] = nil
		end
	end
end

function Companion.iniciar()
	carpeta = Instance.new("Folder")
	carpeta.Name = "Acompanantes"
	carpeta.Parent = workspace
	task.spawn(function()
		while true do
			Companion.repasar(Calidad.ojo())
			task.wait(0.5)
		end
	end)
	RunService.RenderStepped:Connect(function(dt)
		local partes, cfs = {}, {}
		local t = os.clock()
		verOtros(t)
		for j, a in amigos do
			local r = j.Character and j.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if r then
				-- va a la derecha y un poco detrás; en los saltos te alcanza volando
				local meta = (r.CFrame * CFrame.new(3.4, -3, 2.6)).Position
				local d = meta - a.pos
				local plano = Vector3.new(d.X, 0, d.Z)
				a.pos = if d.Magnitude > 90 then meta else a.pos + d * math.min(1, dt * (if math.abs(d.Y) > 3 then 12 else 6))
				local v = a.vivo
				local corre = if plano.Magnitude > 0.5 then 1 else 0
				v.andando += (corre - v.andando) * math.min(1, dt * 8)
				local mira = if corre == 1 then math.atan2(-plano.X, -plano.Z) else math.atan2(-r.CFrame.LookVector.X, -r.CFrame.LookVector.Z)
				a.giro += ((mira - a.giro + math.pi) % (math.pi * 2) - math.pi) * math.min(1, dt * 8)
				v.origen = CFrame.new(a.pos) * CFrame.Angles(0, a.giro, 0)
				Builder.animar(v, t, partes, cfs)
				Builder.parpadear(v, t)
			end
		end
		if #partes > 0 then
			workspace:BulkMoveTo(partes, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

return Companion
