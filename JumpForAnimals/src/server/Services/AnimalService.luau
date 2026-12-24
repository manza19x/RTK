--!strict
-- Consulta de animales y captura. Decide el servidor: distancia, espacio libre y que el animal siga ahí.
local RS = game:GetService("ReplicatedStorage")
local Economy = require(RS.Shared.Economy)
local Config = require(RS.Shared.Config)
local Remotes = require(RS.Shared.Remotes)
local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)
local AnimalService = {}

AnimalService.alCambiar = function(_jugador: Player) end -- los conecta init
AnimalService.alCapturar = function(_jugador: Player, _clave: string) end

function AnimalService.capturar(jugador: Player, id: string, pos: Vector3, alcance: number): boolean
	local p = DataService.get(jugador)
	local raiz = jugador.Character and jugador.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not p or not raiz or (raiz.Position - pos).Magnitude > alcance then
		return false
	end
	local ok, nuevo = InventoryService.agregar(p, id)
	if not ok then
		Remotes.Aviso:FireClient(jugador, "Mochila llena. Vende repetidos en Animales.", "mal")
		return false
	end
	local a, mut = Economy.leer(id)
	assert(a, "animal desconocido")
	Remotes.Efecto:FireClient(jugador, "captura", id, nuevo, pos)
	if a.rareza >= Config.Aparicion.anuncioDesde or (mut and mut.orden >= 3) then
		Remotes.Aviso:FireAllClients(jugador.DisplayName .. " consiguió " .. Economy.nombre(id) .. " (" .. Config.Rarezas[a.rareza].nombre .. ")", "raro")
	end
	AnimalService.alCapturar(jugador, id)
	AnimalService.alCambiar(jugador)
	return true
end

return AnimalService
