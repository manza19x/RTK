--!strict
-- Modo construcción de la base, visitas y me gusta. Cada colocación se valida aquí con la misma regla que ve el cliente.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Muebles = require(RS.Shared.Muebles)
local Remotes = require(RS.Shared.Remotes)
local BaseService = require(script.Parent.BaseService)
local DataService = require(script.Parent.DataService)
local MissionService = require(script.Parent.MissionService)
local BuildService = {}
BuildService.alCambiar = function(_j: Player) end

function BuildService.tiene(p: any, id: string): boolean
	local m = Muebles.porId[id]
	return m ~= nil and (m.precio == 0 or p.catalogo[id] == true)
end

function BuildService.comprar(p: any, id: any): (boolean, string?)
	local m = type(id) == "string" and Muebles.porId[id]
	if not m or BuildService.tiene(p, m.id) then
		return false, nil
	end
	if not m.precio then
		return false, "Se desbloquea jugando."
	end
	if p.estrellas < m.precio then
		return false, "Te faltan estrellas."
	end
	p.estrellas -= m.precio
	p.catalogo[m.id] = true
	return true, "¡" .. m.nombre .. " desbloqueado!"
end

function BuildService.colocar(p: any, x: any): (boolean, string?)
	if type(x) ~= "table" or type(x.id) ~= "string" or type(x.x) ~= "number" or type(x.z) ~= "number" or type(x.r) ~= "number" then
		return false, nil
	end
	if x.x ~= x.x or x.z ~= x.z or math.abs(x.x) > 100 or math.abs(x.z) > 100 or x.r % 1 ~= 0 then
		return false, nil
	end
	if not BuildService.tiene(p, x.id) then
		return false, "Primero desbloquéalo."
	end
	if #p.muebles >= Config.Construir.max then
		return false, "Tu base ya tiene " .. Config.Construir.max .. " objetos."
	end
	local paso = Config.Construir.paso
	local px, pz, r = math.round(x.x / paso) * paso, math.round(x.z / paso) * paso, x.r % 4
	local pega = Muebles.problema(Config.Construir.zonas, p.muebles, BaseService.ocupado(p), x.id, px, pz, r)
	if pega then
		return false, pega
	end
	table.insert(p.muebles, { id = x.id, x = px, z = pz, r = r })
	return true, nil
end

function BuildService.quitar(p: any, i: any): (boolean, string?)
	if type(i) ~= "number" or not p.muebles[i] then
		return false, nil
	end
	table.remove(p.muebles, i)
	return true, nil
end

function BuildService.visitar(j: Player, uid: any): (boolean, string?)
	local d = type(uid) == "number" and Players:GetPlayerByUserId(uid)
	if not d or not BaseService.de(d) then
		return false, "Ese jugador ya no está."
	end
	BaseService.llevar(j, d)
	return true, if d == j then nil else "Estás en la base de " .. d.DisplayName
end

-- Un me gusta por persona y día. Hay que estar en la base.
function BuildService.meGusta(j: Player, uid: any): (boolean, string?)
	local d = type(uid) == "number" and Players:GetPlayerByUserId(uid)
	local p, q = DataService.get(j), d and DataService.get(d)
	if not d or not p or not q then
		return false, "Ese jugador ya no está."
	end
	if d == j then
		return false, "A tu propia base no vale."
	end
	if not BaseService.enCasa(j, d) then
		return false, "Visita su base primero."
	end
	local hoy = MissionService.hoy()
	if p.dados.dia ~= hoy then
		p.dados = { dia = hoy, a = {}, recibidos = 0 }
	end
	if p.dados.a[tostring(uid)] then
		return false, "Ya le diste me gusta hoy."
	end
	p.dados.a[tostring(uid)] = true
	q.likes += 1
	if q.dados.dia ~= hoy then
		q.dados = { dia = hoy, a = {}, recibidos = 0 }
	end
	if q.dados.recibidos < Config.Construir.likesDia then
		q.dados.recibidos += 1
		q.estrellas += 1
	end
	Remotes.Aviso:FireClient(d, "¡A " .. j.DisplayName .. " le gusta tu base!", "raro")
	BuildService.alCambiar(d)
	return true, "¡Me gusta enviado!"
end

return BuildService
