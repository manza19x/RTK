--!strict
-- Catálogo del modo construcción. Cada mueble es una lista de piezas { ancho, alto, fondo, x, y, z, color, opciones }.
-- opciones: n = neón, c = cilindro, t = transparencia, s = sólido, g = giro en Y, l = luz.
-- precio en estrellas (se paga una vez y se puede colocar varias), o pide = cómo se desbloquea.
export type Mueble = { id: string, nombre: string, tipo: string, ancho: number, fondo: number, precio: number?, pide: string?, suelo: boolean?, piezas: { { any } } }
local lista: { Mueble } = {
	-- caminos: van a ras de suelo, se puede poner algo encima
	{ id = "losa", nombre = "Losa de piedra", tipo = "Caminos", ancho = 4, fondo = 4, precio = 0, suelo = true, piezas = { { 3.9, 0.3, 3.9, 0, 0.15, 0, "c9d6ee" }, { 2.4, 0.1, 2.4, 0, 0.32, 0, "e4ecfb", { g = 0.785 } } } },
	{ id = "madera", nombre = "Tablas de madera", tipo = "Caminos", ancho = 4, fondo = 4, precio = 3, suelo = true, piezas = { { 3.9, 0.3, 1.2, 0, 0.15, -1.3, "c98f52" }, { 3.9, 0.34, 1.2, 0, 0.17, 0, "b87c40" }, { 3.9, 0.3, 1.2, 0, 0.15, 1.3, "c98f52" } } },
	{ id = "arcoiris", nombre = "Camino arcoíris", tipo = "Caminos", ancho = 4, fondo = 4, precio = 12, suelo = true, piezas = { { 1.3, 0.3, 4, -1.3, 0.15, 0, "ff4f7d" }, { 1.3, 0.34, 4, 0, 0.17, 0, "ffd23f" }, { 1.3, 0.3, 4, 1.3, 0.15, 0, "38a4ff" } } },
	-- cercas
	{ id = "valla", nombre = "Valla de madera", tipo = "Cercas", ancho = 5, fondo = 1, precio = 0, piezas = { { 0.8, 3, 0.8, -2, 1.5, 0, "8f5f30", { s = true } }, { 0.8, 3, 0.8, 2, 1.5, 0, "8f5f30", { s = true } }, { 4.8, 0.6, 0.5, 0, 2.2, 0, "b87c40" }, { 4.8, 0.6, 0.5, 0, 1.1, 0, "b87c40" } } },
	{ id = "seto", nombre = "Seto con flores", tipo = "Cercas", ancho = 5, fondo = 2, precio = 5, piezas = { { 5, 2.4, 1.8, 0, 1.2, 0, "3f9a45", { s = true } }, { 4.8, 0.6, 1.6, 0, 2.6, 0, "6cc64f" }, { 0.8, 0.8, 0.8, -1.5, 2.9, -0.5, "ff5d8f" }, { 0.8, 0.8, 0.8, 1.2, 2.9, 0.3, "ffd23f" } } },
	{ id = "muralla", nombre = "Muralla de castillo", tipo = "Cercas", ancho = 5, fondo = 2, precio = 15, piezas = { { 5, 4, 1.6, 0, 2, 0, "8fa0c4", { s = true } }, { 1.4, 1.2, 1.8, -1.7, 4.6, 0, "b9c6e4" }, { 1.4, 1.2, 1.8, 1.7, 4.6, 0, "b9c6e4" }, { 5, 0.5, 1.9, 0, 1, 0, "7f8fb5" } } },
	-- muebles
	{ id = "banco", nombre = "Banco", tipo = "Muebles", ancho = 5, fondo = 2, precio = 4, piezas = { { 5, 0.5, 1.6, 0, 1.5, 0, "a8733c", { s = true } }, { 5, 1.4, 0.4, 0, 2.6, 0.7, "8f5f30" }, { 0.6, 1.4, 1.4, -1.9, 0.7, 0, "5d6a86" }, { 0.6, 1.4, 1.4, 1.9, 0.7, 0, "5d6a86" } } },
	{ id = "mesa", nombre = "Mesa de picnic", tipo = "Muebles", ancho = 5, fondo = 5, precio = 6, piezas = { { 4.6, 0.5, 2.6, 0, 2.7, 0, "ff6a5a", { s = true } }, { 0.9, 0.52, 2.62, -1, 2.72, 0, "ffffff" }, { 0.9, 0.52, 2.62, 1, 2.72, 0, "ffffff" }, { 1, 2.4, 1, 0, 1.2, 0, "8f5f30" }, { 4.6, 0.4, 1, 0, 1.4, -2, "a8733c" }, { 4.6, 0.4, 1, 0, 1.4, 2, "a8733c" } } },
	{ id = "sofa", nombre = "Sofá de nube", tipo = "Muebles", ancho = 6, fondo = 3, precio = 14, piezas = { { 5.6, 1.4, 2.6, 0, 0.9, 0, "ffffff", { s = true } }, { 5.6, 1.8, 0.9, 0, 2.3, 1, "e4ecfb" }, { 1, 1.4, 2.8, -2.6, 1.8, 0, "e4ecfb" }, { 1, 1.4, 2.8, 2.6, 1.8, 0, "e4ecfb" }, { 1.8, 0.6, 1.6, -1, 1.8, -0.2, "9ad7ff" }, { 1.8, 0.6, 1.6, 1, 1.8, -0.2, "ff9ec4" } } },
	{ id = "sombrilla", nombre = "Sombrilla", tipo = "Muebles", ancho = 5, fondo = 5, precio = 9, piezas = { { 0.5, 7, 0.5, 0, 3.5, 0, "f0e6d8" }, { 5, 0.6, 5, 0, 6.8, 0, "ff4f7d" }, { 3.6, 0.7, 3.6, 0, 7.4, 0, "ffffff" }, { 2, 0.7, 2, 0, 8, 0, "ff4f7d" }, { 1.8, 0.4, 1.8, 0, 0.2, 0, "5d6a86" } } },
	-- árboles
	{ id = "arbol", nombre = "Manzano", tipo = "Árboles", ancho = 5, fondo = 5, precio = 5, piezas = { { 1.4, 5, 1.4, 0, 2.5, 0, "7a4a2a", { s = true } }, { 5, 2.6, 5, 0, 6, 0, "4fae3a" }, { 3.8, 2.2, 3.8, 0.4, 8, -0.3, "7ad14a" }, { 0.8, 0.8, 0.8, -1.8, 5.2, -2.3, "ff4d5e" }, { 0.8, 0.8, 0.8, 1.6, 6.2, -2.4, "ff4d5e" } } },
	{ id = "pino", nombre = "Pino", tipo = "Árboles", ancho = 4, fondo = 4, precio = 5, piezas = { { 1.2, 3, 1.2, 0, 1.5, 0, "6b4526", { s = true } }, { 4.4, 1.6, 4.4, 0, 3.6, 0, "2f8f4a" }, { 3.4, 1.6, 3.4, 0, 5.1, 0, "3da65a", { g = 0.4 } }, { 2.3, 1.6, 2.3, 0, 6.6, 0, "2f8f4a", { g = 0.8 } }, { 1.2, 1.4, 1.2, 0, 8, 0, "3da65a" } } },
	{ id = "palmera", nombre = "Palmera", tipo = "Árboles", ancho = 5, fondo = 5, precio = 9, piezas = { { 1.3, 4, 1.3, 0, 2, 0, "c98f52", { s = true } }, { 1.1, 4, 1.1, 0.4, 5.6, 0, "b87c40" }, { 6, 0.5, 1.6, 0.4, 7.8, 0, "3fae4a" }, { 1.6, 0.5, 6, 0.4, 7.9, 0, "2f8f3f" }, { 4.4, 0.5, 1.4, 0.4, 8.2, 0, "5fc95a", { g = 0.785 } }, { 1, 1, 1, 0.9, 7.2, -0.6, "8a5a36" } } },
	{ id = "cerezo", nombre = "Cerezo", tipo = "Árboles", ancho = 5, fondo = 5, precio = 14, piezas = { { 1.4, 5, 1.4, 0, 2.5, 0, "6b4526", { s = true } }, { 5.2, 2.4, 5, 0, 6, 0, "ff9ec4" }, { 3.8, 2, 3.8, -0.5, 7.9, 0.3, "ffc4dc" }, { 2, 1.4, 2, 0, 9.4, 0, "ffe0ec" } } },
	-- luces
	{ id = "farol", nombre = "Farol", tipo = "Luces", ancho = 2, fondo = 2, precio = 4, piezas = { { 1.4, 0.6, 1.4, 0, 0.3, 0, "5d6a86" }, { 0.5, 6, 0.5, 0, 3.4, 0, "4b5670" }, { 1.5, 1.7, 1.5, 0, 7, 0, "ffe9a8", { n = true, l = "ffdf9a" } }, { 2, 0.5, 2, 0, 8.1, 0, "4b5670" } } },
	{ id = "hoguera", nombre = "Hoguera", tipo = "Luces", ancho = 4, fondo = 4, precio = 8, piezas = { { 3.6, 0.6, 0.7, 0, 0.3, 0, "6b4526", { g = 0.5 } }, { 3.6, 0.6, 0.7, 0, 0.35, 0, "7a4a2a", { g = -0.6 } }, { 1.4, 2, 1.4, 0, 1.6, 0, "ff8c2e", { n = true, l = "ff9a4a", g = 0.6 } }, { 0.8, 1.4, 0.8, 0, 2.8, 0, "ffd23f", { n = true } } } },
	{ id = "cristal", nombre = "Cristal de luz", tipo = "Luces", ancho = 3, fondo = 3, precio = 16, piezas = { { 2.6, 0.8, 2.6, 0, 0.4, 0, "565d8f" }, { 1.3, 4.4, 1.3, 0, 2.8, 0, "6fefff", { n = true, l = "6fefff", g = 0.785 } }, { 0.8, 2.4, 0.8, 1, 1.6, 0.4, "b388ff", { n = true, g = 0.4 } } } },
	-- fuentes
	{ id = "pozo", nombre = "Pozo de los deseos", tipo = "Fuentes", ancho = 5, fondo = 5, precio = 12, piezas = { { 2, 4.4, 4.4, 0, 1, 0, "8fa0c4", { c = true, s = true } }, { 0.3, 3.4, 3.4, 0, 2.1, 0, "45c8f5", { c = true } }, { 0.5, 5, 0.5, -1.9, 3.4, 0, "7a4a2a" }, { 0.5, 5, 0.5, 1.9, 3.4, 0, "7a4a2a" }, { 5, 0.7, 3.6, 0, 6, 0, "c0392b" }, { 4, 0.7, 2.2, 0, 6.6, 0, "e05a44" } } },
	{ id = "fuentecita", nombre = "Fuente de mármol", tipo = "Fuentes", ancho = 7, fondo = 7, precio = 22, piezas = { { 1.4, 6.6, 6.6, 0, 0.7, 0, "dbe4fa", { c = true, s = true } }, { 0.3, 5.6, 5.6, 0, 1.45, 0, "45c8f5", { c = true, t = 0.1 } }, { 1.2, 3.4, 1.2, 0, 2.6, 0, "ffffff" }, { 0.7, 3.4, 3.4, 0, 4.2, 0, "dbe4fa", { c = true } }, { 0.3, 2.8, 2.8, 0, 4.6, 0, "7fe0ff", { c = true } }, { 0.8, 1.6, 0.8, 0, 5.4, 0, "bfefff", { t = 0.3, agua = true } } } },
	-- estatuas
	{ id = "estatuagato", nombre = "Estatua de gato", tipo = "Estatuas", ancho = 4, fondo = 4, precio = 25, piezas = { { 3.6, 1.4, 3.6, 0, 0.7, 0, "5d6a86", { s = true } }, { 2, 2.4, 1.8, 0, 2.6, 0.2, "ffcf3d" }, { 2.4, 2, 2, 0, 4.7, -0.1, "ffcf3d" }, { 0.6, 0.9, 0.5, -0.8, 6, 0, "f0b62a" }, { 0.6, 0.9, 0.5, 0.8, 6, 0, "f0b62a" }, { 0.5, 2.6, 0.5, 1.2, 2.8, 1, "f0b62a" } } },
	{ id = "obelisco", nombre = "Obelisco", tipo = "Estatuas", ancho = 4, fondo = 4, precio = 20, piezas = { { 3.6, 1, 3.6, 0, 0.5, 0, "eab765", { s = true } }, { 2, 6, 2, 0, 4, 0, "f7dc9c", { s = true } }, { 1.3, 1.4, 1.3, 0, 7.6, 0, "ffcf2e" }, { 0.7, 0.7, 0.7, 0, 8.6, 0, "2fe9ff", { n = true, l = "2fe9ff" } } } },
	{ id = "podio", nombre = "Podio de campeón", tipo = "Estatuas", ancho = 7, fondo = 3, pide = "oro", piezas = { { 2.2, 3, 2.6, 0, 1.5, 0, "ffcf2e", { s = true } }, { 2.2, 2, 2.6, -2.2, 1, 0, "c9d2e6", { s = true } }, { 2.2, 1.4, 2.6, 2.2, 0.7, 0, "e0914a", { s = true } }, { 1.4, 1.6, 1.4, 0, 4, 0, "ffe066" }, { 2, 0.5, 0.5, 0, 4.4, 0, "f0b01e" } } },
	{ id = "arca", nombre = "Arca dorada", tipo = "Estatuas", ancho = 8, fondo = 5, pide = "album", piezas = { { 7.4, 1.2, 4, 0, 0.6, 0, "2b86d6", { s = true } }, { 6.4, 2, 3.4, 0, 2.2, 0, "ffcf2e", { s = true } }, { 1, 1.4, 3, -3.4, 3.2, 0, "f0b01e" }, { 1, 1.4, 3, 3.4, 3.2, 0, "f0b01e" }, { 3.4, 2, 2.4, 0, 4.2, 0, "fff3dc" }, { 4, 0.8, 3, 0, 5.5, 0, "ff4f7d" }, { 1, 1, 1, 0, 6.6, 0, "2ffff0", { n = true, l = "2ffff0", g = 0.785 } } } },
}
-- un trofeo por zona, para quien reúna sus cinco coleccionables
local ZONA = { { "Trébol", "6cc644", "ffd23f" }, { "Pluma", "2f8a4c", "ff8c2e" }, { "Amuleto", "eab765", "2fe9ff" }, { "Copo", "7fa8d8", "d8f6ff" }, { "Campana", "ffc4dc", "ffe9a8" }, { "Brasa", "4a2d33", "ff5a14" }, { "Cometa", "2a2068", "ff4fe6" }, { "Vacío", "3a1a5c", "2ffff0" } }
for b, z in ZONA do
	table.insert(lista, { id = "trofeo" .. b, nombre = "Trofeo: " .. z[1], tipo = "Estatuas", ancho = 3, fondo = 3, pide = "zona" .. b, piezas = {
		{ 2.8, 1, 2.8, 0, 0.5, 0, z[2], { s = true } }, { 1.8, 1.6, 1.8, 0, 1.8, 0, "ffffff" }, { 2.4, 0.4, 2.4, 0, 2.8, 0, z[2] },
		{ 1.5, 1.5, 1.5, 0, 4.4, 0, z[3], { n = true, l = z[3], g = 0.785 } }, { 0.6, 2.8, 0.6, 0, 4.4, 0, z[3], { n = true } },
	} })
end

local Muebles = { lista = lista, porId = {} :: { [string]: Mueble }, tipos = { "Caminos", "Cercas", "Muebles", "Árboles", "Luces", "Fuentes", "Estatuas" } }
for _, m in lista do
	Muebles.porId[m.id] = m
end

-- Medidas en el suelo con el giro aplicado (r = 0 a 3, cuartos de vuelta).
function Muebles.huella(m: Mueble, r: number): (number, number)
	if r % 2 == 1 then
		return m.fondo, m.ancho
	end
	return m.ancho, m.fondo
end

-- Motivo por el que NO cabe, o nil si se puede poner. La usan el servidor (manda) y el fantasma del cliente (avisa).
-- puestos = { { id, x, z, r } }, ocupado = rectángulos de las decoraciones ya puestas.
function Muebles.problema(zonas: { { number } }, puestos: { any }, ocupado: { { number } }, id: string, x: number, z: number, r: number): (string?, number)
	local m = Muebles.porId[id]
	local a, f = Muebles.huella(m, r)
	local x1, z1, x2, z2 = x - a / 2, z - f / 2, x + a / 2, z + f / 2
	local alto = nil
	for _, q in zonas do
		if x1 >= q[1] - 0.01 and z1 >= q[2] - 0.01 and x2 <= q[3] + 0.01 and z2 <= q[4] + 0.01 then
			alto = q[5]
		end
	end
	if not alto then
		return "Fuera de tu jardín.", 0.1
	end
	for _, q in ocupado do
		if x1 < q[3] and x2 > q[1] and z1 < q[4] and z2 > q[2] then
			return "Ahí hay una decoración de tu base.", alto
		end
	end
	for _, o in puestos do
		local n = Muebles.porId[o.id]
		if n and (n.suelo == true) == (m.suelo == true) then
			local a2, f2 = Muebles.huella(n, o.r)
			if x1 < o.x + a2 / 2 - 0.01 and x2 > o.x - a2 / 2 + 0.01 and z1 < o.z + f2 / 2 - 0.01 and z2 > o.z - f2 / 2 + 0.01 then
				return "Ya hay algo en ese sitio.", alto
			end
		end
	end
	return nil, alto
end

return Muebles
