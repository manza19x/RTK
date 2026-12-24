--!strict
-- Clima del servidor. El estado va en atributos de Workspace para que cualquier cliente lo lea, aunque entre tarde.
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Remotes = require(RS.Shared.Remotes)
local WeatherService = { actual = nil :: any }
local azar = Random.new()

function WeatherService.elegir(x: number): any
	local total = 0
	for _, c in Config.Clima.tipos do
		total += c.peso
	end
	x *= total
	for _, c in Config.Clima.tipos do
		x -= c.peso
		if x < 0 then
			return c
		end
	end
	return Config.Clima.tipos[1]
end

function WeatherService.poner(c: any?)
	WeatherService.actual = c
	workspace:SetAttribute("Clima", c and c.id or nil)
	workspace:SetAttribute("ClimaFin", c and workspace:GetServerTimeNow() + Config.Clima.dura or nil)
	if c then
		Remotes.Aviso:FireAllClients(c.nombre .. ": " .. c.texto, "raro")
	end
end

function WeatherService.suerte(): number
	return WeatherService.actual and WeatherService.actual.suerte or 0
end

function WeatherService.mutaciones(): { [string]: number }?
	return WeatherService.actual and WeatherService.actual.mut or nil
end

function WeatherService.ingreso(): number
	return WeatherService.actual and WeatherService.actual.ingreso or 1
end

function WeatherService.iniciar()
	task.spawn(function()
		while true do
			task.wait(azar:NextNumber(Config.Clima.pausa[1], Config.Clima.pausa[2]))
			WeatherService.poner(WeatherService.elegir(azar:NextNumber()))
			task.wait(Config.Clima.dura)
			WeatherService.poner(nil)
		end
	end)
end

return WeatherService
