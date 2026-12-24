--!strict
-- Calidad gráfica: baja, media, alta o automática (mide los fotogramas y baja sola si hace falta).
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Calidad = { nivel = "alta", auto = true }
Calidad.v = Config.Calidad.alta
Calidad.cambios = 0 -- sube con cada cambio, para que los demás módulos rehagan lo suyo

-- Desde dónde mira el jugador. Durante una presentación la cámara está lejos del mapa: se usa el último sitio real,
-- para que ni la luz, ni el bioma, ni los animales cercanos cambien.
Calidad.fijo = nil :: Vector3?
function Calidad.ojo(): Vector3
	return Calidad.fijo or workspace.CurrentCamera.CFrame.Position
end

local function aplicar(nivel: string)
	if Calidad.nivel == nivel and Calidad.cambios > 0 then
		return
	end
	Calidad.nivel = nivel
	Calidad.v = (Config.Calidad :: any)[nivel]
	Calidad.cambios += 1
	Lighting.GlobalShadows = Calidad.v.sombras
	Lighting.ShadowSoftness = if nivel == "alta" then 0.45 else 0.2
end

function Calidad.poner(modo: string)
	Calidad.auto = modo == "auto"
	if Calidad.auto then
		if Calidad.cambios == 0 then
			aplicar(if UserInputService.TouchEnabled then "media" else "alta")
		end
	else
		aplicar(modo)
	end
end

function Calidad.iniciar()
	Calidad.poner("auto")
	local suma, n, malos = 0, 0, 0
	RunService.RenderStepped:Connect(function(dt)
		suma += dt
		n += 1
		if suma >= 4 then
			local fps = n / suma
			suma, n = 0, 0
			-- dos mediciones seguidas por debajo de 40 fotogramas: baja un nivel. No vuelve a subir para no oscilar.
			malos = if fps < 40 then malos + 1 else 0
			if Calidad.auto and malos >= 2 then
				malos = 0
				if Calidad.nivel == "alta" then
					aplicar("media")
				elseif Calidad.nivel == "media" then
					aplicar("baja")
				end
			end
		end
	end)
end

return Calidad
