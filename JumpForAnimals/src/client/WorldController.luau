--!strict
-- Ambiente de cada bioma: luz, niebla, color y partículas alrededor de la cámara. También los carteles de las bases.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local HeightMap = require(RS.Shared.HeightMap)
local C = require(script.Parent.Componentes)
local World = { efectos = true }

local actual = 0
World.alCambiar = function(_b: number) end

local function crear(clase: string, padre: Instance): any
	local i = Instance.new(clase :: any)
	i.Parent = padre
	return i
end

function World.iniciar()
	local atm = crear("Atmosphere", Lighting)
	atm.Density, atm.Offset, atm.Haze = 0.18, 0.2, 0.6
	local bloom = crear("BloomEffect", Lighting)
	bloom.Intensity, bloom.Size, bloom.Threshold = 0.5, 26, 1.4
	local color = crear("ColorCorrectionEffect", Lighting)
	color.Saturation, color.Contrast = 0.16, 0.08
	local rayos = crear("SunRaysEffect", Lighting)
	rayos.Intensity = 0.06

	local caja = Instance.new("Part")
	caja.Size = Vector3.new(90, 50, 90)
	caja.Transparency = 1
	caja.Anchored, caja.CanCollide, caja.CanQuery, caja.CanTouch = true, false, false, false
	caja.Parent = workspace
	local polvo = crear("ParticleEmitter", caja)
	polvo.Lifetime = NumberRange.new(4, 7)
	polvo.Rate = 26
	polvo.LightEmission = 0.6
	polvo.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.55), NumberSequenceKeypoint.new(1, 0) })
	local vel = { -1, 1, 3, -7, 2, 8, 0.5, 4 }

	RunService.RenderStepped:Connect(function()
		local pos = workspace.CurrentCamera.CFrame.Position
		caja.CFrame = CFrame.new(pos)
		polvo.Enabled = World.efectos
		local b = HeightMap.biomaEn(pos.Y - 8)
		if b == actual then
			return
		end
		actual = b
		local B = Config.Biomas[b]
		local info = TweenInfo.new(2.2, Enum.EasingStyle.Sine)
		polvo.Color = ColorSequence.new(B.brillo, Color3.new(1, 1, 1))
		polvo.Speed = NumberRange.new(math.abs(vel[b]) * 0.6, math.abs(vel[b]) + 0.5)
		polvo.EmissionDirection = if vel[b] < 0 then Enum.NormalId.Bottom else Enum.NormalId.Top
		TweenService:Create(atm, info, { Color = B.cielo, Decay = B.cielo:Lerp(B.color, 0.5), Density = if b >= 6 then 0.26 else 0.18, Haze = if b >= 6 then 1.6 else 0.6 }):Play()
		TweenService:Create(Lighting, info, {
			ClockTime = B.luz,
			Ambient = B.cielo:Lerp(Color3.fromRGB(120, 120, 135), if b >= 7 then 0.45 else 0.7),
			OutdoorAmbient = B.cielo:Lerp(Color3.fromRGB(150, 150, 165), 0.6),
			ColorShift_Top = B.brillo:Lerp(Color3.new(), 0.75),
		}):Play()
		TweenService:Create(color, info, { TintColor = Color3.new(1, 1, 1):Lerp(B.cielo, 0.08) }):Play()
		World.alCambiar(b)
	end)

	task.spawn(function()
		local carteles: { [Instance]: TextLabel } = {}
		while true do
			for _, m in CollectionService:GetTagged("Base") do
				local suelo = m:FindFirstChild("Tarima") :: BasePart?
				if suelo then
					local t = carteles[m]
					if not t or not t.Parent then
						local g = Instance.new("BillboardGui")
						g.Size = UDim2.fromOffset(320, 50)
						g.StudsOffsetWorldSpace = Vector3.new(0, 24, 0)
						g.MaxDistance = 320
						g.LightInfluence = 0
						g.Adornee = suelo
						g.Parent = suelo
						t = C.texto(g, { Size = UDim2.fromScale(1, 1), TextSize = 30 })
						carteles[m] = t
					end
					local n = m:GetAttribute("Nombre")
					t.Text = if n then "Base de " .. n else "Base libre"
					t.TextTransparency = if n then 0 else 0.5
				end
			end
			task.wait(1)
		end
	end)
end

return World
