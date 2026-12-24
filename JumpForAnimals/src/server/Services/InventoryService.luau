--!strict
-- Mochila, animales colocados, ventas e índice. Toda la lógica es del servidor.
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Economy = require(RS.Shared.Economy)
local InventoryService = {}

function InventoryService.enMochila(p: any): number
	local n = 0
	for _, k in p.mochila do
		n += k
	end
	return n
end

function InventoryService.huecoLibre(p: any): string?
	for i = 1, p.espacios do
		if not p.colocados[tostring(i)] then
			return tostring(i)
		end
	end
	return nil
end

function InventoryService.lleno(p: any): boolean
	return InventoryService.huecoLibre(p) == nil and InventoryService.enMochila(p) >= Config.Base.mochilaMax
end

-- Apunta en el álbum: capturas, fecha de la primera y mutaciones vistas.
function InventoryService.anotar(p: any, clave: string, captura: boolean)
	local a, m = Economy.leer(clave)
	if not a then
		return
	end
	p.indice[a.id] = true
	local f = p.fichas[a.id]
	if not f then
		f = { n = 0, f = os.time(), m = {} }
		p.fichas[a.id] = f
	end
	if captura then
		f.n += 1
	end
	if m then
		f.m[m.id] = true
	end
end

-- clave: "Perro" o "Perro#Golden". Devuelve (añadido, esNuevo)
function InventoryService.agregar(p: any, id: string): (boolean, boolean)
	local a, m = Economy.leer(id)
	if not a then
		return false, false
	end
	if InventoryService.lleno(p) then
		return false, false
	end
	local hueco = InventoryService.huecoLibre(p)
	if hueco then
		p.colocados[hueco] = id
	else
		p.mochila[id] = (p.mochila[id] or 0) + 1
	end
	local nuevo = not p.indice[a.id]
	InventoryService.anotar(p, id, true)
	p.capturas += 1
	if m then
		p.mutantes += 1
	end
	return true, nuevo
end

function InventoryService.quitarDeMochila(p: any, id: string): boolean
	local n = p.mochila[id]
	if not n or n < 1 then
		return false
	end
	p.mochila[id] = if n > 1 then n - 1 else nil
	return true
end

function InventoryService.colocar(p: any, id: string): (boolean, string?)
	local hueco = InventoryService.huecoLibre(p)
	if not hueco then
		return false, "Tu base está llena. Amplíala en la tienda."
	end
	if not InventoryService.quitarDeMochila(p, id) then
		return false, "No tienes ese animal en la mochila."
	end
	p.colocados[hueco] = id
	return true, nil
end

function InventoryService.guardarEnMochila(p: any, hueco: string): (boolean, string?)
	local id = p.colocados[hueco]
	if not id then
		return false, "Ese espacio está vacío."
	end
	if InventoryService.enMochila(p) >= Config.Base.mochilaMax then
		return false, "Tu mochila está llena."
	end
	p.colocados[hueco] = nil
	p.mochila[id] = (p.mochila[id] or 0) + 1
	return true, nil
end

-- Pone en la base los animales que más dinero dan.
function InventoryService.mejores(p: any)
	local todos = {}
	for _, id in p.colocados do
		table.insert(todos, id)
	end
	for id, n in p.mochila do
		for _ = 1, n do
			table.insert(todos, id)
		end
	end
	table.sort(todos, function(a, b)
		local x, y = Economy.ingreso(a), Economy.ingreso(b)
		return if x == y then a < b else x > y
	end)
	table.clear(p.colocados)
	table.clear(p.mochila)
	for i, id in todos do
		if i <= p.espacios then
			p.colocados[tostring(i)] = id
		else
			p.mochila[id] = (p.mochila[id] or 0) + 1
		end
	end
end

-- Solo se vende lo que está en la mochila.
function InventoryService.vender(p: any, id: string): number
	if p.favoritos[id] or not InventoryService.quitarDeMochila(p, id) then
		return 0
	end
	local v = Economy.precioVenta(id)
	p.dinero += v
	return v
end

-- Vende solo lo que Economy.repetidos marca como sobrante.
function InventoryService.venderRepetidos(p: any): (number, number)
	local venta, n, total = Economy.repetidos(p)
	for id, k in venta do
		for _ = 1, k do
			InventoryService.vender(p, id)
		end
	end
	return n, total
end

-- Fusión: varios iguales de la mochila se convierten en uno con la mutación siguiente.
function InventoryService.fusionar(p: any, id: string): (boolean, string?)
	local nueva = Economy.siguiente(id)
	if not nueva then
		return false, "Galaxy es la mutación más alta."
	end
	local k = Config.Fusion.cantidad
	if p.favoritos[id] then
		return false, "Está bloqueado como favorito."
	end
	if (p.mochila[id] or 0) < k then
		return false, "Necesitas " .. k .. " iguales en la mochila."
	end
	for _ = 1, k do
		InventoryService.quitarDeMochila(p, id)
	end
	p.mochila[nueva] = (p.mochila[nueva] or 0) + 1
	InventoryService.anotar(p, nueva, false)
	p.fusiones += 1
	return true, "¡Conseguiste " .. Economy.nombre(nueva) .. "!"
end

-- Un favorito no se puede vender ni fusionar. Una reserva solo lo protege de "vender repetidos".
function InventoryService.marcar(p: any, campo: string, id: string): boolean
	if p[campo][id] then
		p[campo][id] = nil
	else
		p[campo][id] = true
	end
	return true
end

function InventoryService.tiene(p: any, id: string): boolean
	if (p.mochila[id] or 0) > 0 then
		return true
	end
	for _, x in p.colocados do
		if x == id then
			return true
		end
	end
	return false
end

return InventoryService
