--!strict
-- El cliente mueve a su personaje, así que el servidor vigila que nadie pase de la altura que ha comprado.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Economy = require(RS.Shared.Economy)
local HeightMap = require(RS.Shared.HeightMap)
local DataService = require(script.Parent.DataService)
local BaseService = require(script.Parent.BaseService)
local JumpService = {}
JumpService.alSubir = function(_jugador: Player, _studs: number) end
JumpService.permitido = function(_pos: Vector3): boolean
	return false
end -- sitios a los que se sube escalando (parkour, plataformas, torre)
local alturas: { [Player]: number } = {}
local permiso: { [Player]: number } = {}

local avisos: { [Player]: number } = {}
local ultimaBajada: { [Player]: number } = {}

function JumpService.techo(p: any): number
	return HeightMap.aMundo(Economy.alturaDeNivel(p.salto)) + Config.Salto.margen
end

function JumpService.publicar(jugador: Player, p: any)
	local antes = jugador:GetAttribute("Techo")
	local ahora = JumpService.techo(p)
	if type(antes) == "number" and ahora < antes then
		ultimaBajada[jugador] = os.clock() -- acaba de renacer: puede seguir arriba un momento
	end
	jugador:SetAttribute("Techo", ahora)
end

-- Una pasada de control. Devuelve true si tuvo que devolver al jugador a su base.
function JumpService.revisar(jugador: Player): boolean
	local p = DataService.get(jugador)
	local raiz = jugador.Character and jugador.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not p or not raiz then
		return false
	end
	local y = raiz.Position.Y
	if y < -60 then
		BaseService.llevar(jugador)
		return true
	end
	local techo = JumpService.techo(p)
	if y > techo and JumpService.permitido(raiz.Position) then
		permiso[jugador] = os.clock()
	end
	-- después de escalar hay unos segundos para bajar planeando
	local escala = os.clock() - (permiso[jugador] or -1e9) < 6
	if escala then
		avisos[jugador] = 0
		return false
	end
	if y > techo + 25 then
		avisos[jugador] = (avisos[jugador] or 0) + 1
		if avisos[jugador] >= 3 and os.clock() - (ultimaBajada[jugador] or 0) > 20 then
			avisos[jugador] = 0
			BaseService.llevar(jugador)
			return true
		end
		return false
	end
	avisos[jugador] = 0
	local h = HeightMap.aMarcador(math.max(0, y - 3))
	local antes = alturas[jugador] or h
	alturas[jugador] = h
	if h > antes + 1 then
		JumpService.alSubir(jugador, h - antes)
	end
	if h > p.record then
		p.record = h
		jugador:SetAttribute("Record", h)
	end
	return false
end

function JumpService.olvidar(jugador: Player)
	avisos[jugador], ultimaBajada[jugador], alturas[jugador], permiso[jugador] = nil, nil, nil, nil
end

function JumpService.iniciar()
	task.spawn(function()
		while true do
			task.wait(0.25)
			for _, j in Players:GetPlayers() do
				JumpService.revisar(j)
			end
		end
	end)
end

return JumpService
