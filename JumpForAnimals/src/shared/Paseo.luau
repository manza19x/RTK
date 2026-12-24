--!strict
-- Trayecto de un animal salvaje. Servidor y cliente calculan la misma posición a partir de los mismos atributos,
-- así el modelo se mueve suave en pantalla sin enviar su posición en cada fotograma.
local Paseo = {}

-- Devuelve (posición, dirección, avance 0..1)
function Paseo.en(p: Instance, ahora: number): (Vector3?, Vector3, number)
	local a, b = p:GetAttribute("De"), p:GetAttribute("A")
	local t0, dur = p:GetAttribute("T0"), p:GetAttribute("Dur")
	if typeof(a) ~= "Vector3" or typeof(b) ~= "Vector3" or type(t0) ~= "number" or type(dur) ~= "number" then
		return nil, Vector3.new(0, 0, -1), 1
	end
	local d = b - a
	local k = if dur > 0 then math.clamp((ahora - t0) / dur, 0, 1) else 1
	return a + d * k, (if d.Magnitude > 0.05 then d.Unit else Vector3.new(0, 0, -1)), k
end

function Paseo.ir(p: Instance, de: Vector3, a: Vector3, ahora: number, velocidad: number)
	p:SetAttribute("De", de)
	p:SetAttribute("A", a)
	p:SetAttribute("T0", ahora)
	p:SetAttribute("Dur", (a - de).Magnitude / velocidad)
end

return Paseo
