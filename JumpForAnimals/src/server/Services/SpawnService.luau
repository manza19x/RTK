--!strict
-- Apariciones: cada punto del mapa renueva su animal con temporizador. El cliente dibuja el modelo.
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Economy = require(RS.Shared.Economy)
local Builder = require(RS.Shared.AnimalBuilder)
local Remotes = require(RS.Shared.Remotes)
local AnimalService = require(script.Parent.AnimalService)
local SpawnService = {}

local azar = Random.new()
local carpeta: Folder

local function aparecer(punto: any): BasePart
	local a = Economy.elegir(punto.bioma, azar:NextNumber(), punto.suerte)
	local tam = Builder.tamano(a.id)
	local alcance = 9 + tam.X * 0.5
	local p = Instance.new("Part")
	p.Name = a.id
	p.Size = Vector3.new(4, 4, 4)
	p.Transparency = 1
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.CFrame = CFrame.new(punto.pos + Vector3.new(0, 2, 0)) * CFrame.Angles(0, azar:NextNumber(0, 6.28), 0)
	p:SetAttribute("Animal", a.id)
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText = "Atrapar"
	pr.ObjectText = a.nombre
	pr.HoldDuration = 0.25 + a.rareza * 0.12
	pr.MaxActivationDistance = alcance
	pr.RequiresLineOfSight = false
	pr.Parent = p
	pr.Triggered:Connect(function(jugador: Player)
		if p.Parent and AnimalService.capturar(jugador, a.id, p.Position, alcance + 10) then
			p:Destroy()
		end
	end)
	p:AddTag("AnimalSalvaje")
	p.Parent = carpeta
	if a.rareza >= Config.Aparicion.anuncioDesde then
		Remotes.Aviso:FireAllClients("¡Apareció " .. a.nombre .. " (" .. Config.Rarezas[a.rareza].nombre .. ") en " .. Config.Biomas[a.bioma].nombre .. "!", "raro")
	end
	return p
end
SpawnService.aparecer = aparecer

function SpawnService.iniciar(puntos: { any })
	carpeta = Instance.new("Folder")
	carpeta.Name = "Salvajes"
	carpeta.Parent = workspace
	local r, d = Config.Aparicion.reaparece, Config.Aparicion.dura
	for _, punto in puntos do
		task.spawn(function()
			task.wait(azar:NextNumber(0, 3))
			while true do
				local p = aparecer(punto)
				local fin = os.clock() + azar:NextNumber(d[1], d[2])
				while p.Parent and os.clock() < fin do
					task.wait(0.5)
				end
				p:Destroy()
				task.wait(azar:NextNumber(r[1], r[2]))
			end
		end)
	end
end

return SpawnService
