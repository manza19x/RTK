--!strict
-- Sonidos que vienen con Roblox (no hace falta subir nada). Para usar los tuyos, cambia el id: "rbxassetid://123".
local SoundService = game:GetService("SoundService")
local Sonidos = { activo = true }
local IDS = {
	salto = "rbxasset://sounds/swoosh.wav",
	caer = "rbxasset://sounds/bass.wav",
	boton = "rbxasset://sounds/clickfast.wav",
	captura = "rbxasset://sounds/electronicpingshort.wav",
	cobro = "rbxasset://sounds/electronicpingshort.wav",
	record = "rbxasset://sounds/electronicpingshort.wav",
}
local hechos: { [string]: Sound } = {}

function Sonidos.tocar(nombre: string, tono: number?)
	if not Sonidos.activo then
		return
	end
	local s = hechos[nombre]
	if not s then
		s = Instance.new("Sound")
		s.Name = nombre
		s.SoundId = IDS[nombre]
		s.Volume = 0.45
		s.Parent = SoundService
		hechos[nombre] = s
	end
	s.PlaybackSpeed = tono or 1
	s:Play()
end

return Sonidos
