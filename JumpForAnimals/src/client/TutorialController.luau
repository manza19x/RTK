--!strict
-- Guía para jugadores nuevos: atrapar, cobrar, mejorar y saltar. El servidor decide cuándo se cumple cada paso.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local C = require(script.Parent.Componentes)
local UI = require(script.Parent.UIController)
local Tutorial = {}
local jugador = Players.LocalPlayer

local PASOS = {
	[0] = "1/4  Sigue la flecha y mantén el botón para atrapar un animal",
	[1] = "2/4  Tu animal gana dinero en tu base. ¡Pisa la placa verde!",
	[2] = "3/4  Mejora tu salto con el botón verde de abajo (Q)",
	[3] = "4/4  ¡Salta! Cuanto más mejores, más alto llegarás",
}

local function objetivo(paso: number, yo: Vector3): Vector3?
	if paso == 0 then
		local mejor, d = nil, math.huge
		for _, p in CollectionService:GetTagged("AnimalSalvaje") do
			if p:IsA("BasePart") and p:IsDescendantOf(workspace) and p.Position.Y < 12 and not p:GetAttribute("Capturado") then
				local x = (p.Position - yo).Magnitude
				if x < d then
					mejor, d = p.Position + Vector3.new(0, 7, 0), x
				end
			end
		end
		return mejor
	elseif paso == 1 then
		local mundo = workspace:FindFirstChild("Mundo")
		local b = mundo and mundo:FindFirstChild("Base" .. tostring(jugador:GetAttribute("Base")))
		local c = b and b:FindFirstChild("Cobro") :: BasePart?
		return c and c.Position + Vector3.new(0, 12, 0) or nil
	end
	return nil
end

function Tutorial.iniciar()
	local paso = 4
	local flecha: Model? = nil
	local bucle: RBXScriptConnection? = nil
	local function terminar()
		if bucle then
			bucle:Disconnect()
			bucle = nil
		end
		if flecha then
			flecha:Destroy()
			flecha = nil
		end
		UI.guia(nil)
	end
	local function empezar()
		if bucle then
			return
		end
		local m = Instance.new("Model")
		for i = 0, 3 do
			local p = Instance.new("Part")
			p.Size = Vector3.new(if i == 3 then 1.4 else 1 + i * 1.3, 1, 1.2)
			p.Size = if i == 3 then Vector3.new(1.5, 3.4, 1.2) else p.Size
			p.CFrame = CFrame.new(0, if i == 3 then 4.2 else i, 0)
			p.Material = Enum.Material.Neon
			p.Color = C.Amarillo
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Parent = m
		end
		m.Parent = workspace
		flecha = m
		local n, meta = 0, nil :: Vector3?
		bucle = RunService.RenderStepped:Connect(function()
			n += 1
			local r = jugador.Character and jugador.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if n % 15 == 1 and r then
				meta = objetivo(paso, r.Position)
			end
			local t = os.clock()
			m:PivotTo(if meta then CFrame.new(meta + Vector3.new(0, math.sin(t * 5) * 1.2, 0)) * CFrame.Angles(0, t * 2, 0) else CFrame.new(0, -900, 0))
			-- el botón de mejorar late en su paso
			UI.botonMejorar().Rotation = if paso == 2 then math.sin(t * 9) * 3 else 0
		end)
	end
	UI.alRecibir = function(e: any)
		paso = e.tutorial
		if paso >= 4 then
			terminar()
		else
			empezar()
			UI.guia(PASOS[paso])
		end
	end
end

return Tutorial
