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
	p.indice[a.id] = true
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
	if not InventoryService.quitarDeMochila(p, id) then
		return 0
	end
	local v = Economy.precioVenta(id)
	p.dinero += v
	return v
end

-- Vende los repetidos de la mochila: deja uno de cada animal, contando los colocados.
function InventoryService.venderRepetidos(p: any): (number, number)
	local puestos = {}
	for _, id in p.colocados do
		puestos[id] = true
	end
	local n, total = 0, 0
	for id, k in table.clone(p.mochila) do
		for _ = 1, if puestos[id] then k else k - 1 do
			total += InventoryService.vender(p, id)
			n += 1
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
	if (p.mochila[id] or 0) < k then
		return false, "Necesitas " .. k .. " iguales en la mochila."
	end
	for _ = 1, k do
		InventoryService.quitarDeMochila(p, id)
	end
	p.mochila[nueva] = (p.mochila[nueva] or 0) + 1
	p.fusiones += 1
	return true, "¡Conseguiste " .. Economy.nombre(nueva) .. "!"
end

return InventoryService
