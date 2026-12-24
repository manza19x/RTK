--!strict
-- Logros, títulos, premios por bioma completo y decoraciones: todo lo que se paga o se gana con estrellas.
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Economy = require(RS.Shared.Economy)
local AchievementService = {}

local porId, decor = {}, {}
for _, l in Config.Logros do
	porId[l.id] = l
end
for _, d in Config.Decoraciones do
	decor[d.id] = d
end
AchievementService.decor = decor
AchievementService.titulos = {} :: { [string]: boolean }
for _, l in Config.Logros do
	if l.titulo then
		AchievementService.titulos[l.titulo] = true
	end
end
for _, b in Config.PremioBioma do
	AchievementService.titulos[b.titulo] = true
end
AchievementService.titulos[Config.Album.titulo] = true

function AchievementService.valor(p: any, dato: string): number
	if dato == "indice" or dato == "tesoros" then
		return Economy.contar(p[dato])
	end
	return p[dato] or 0
end

function AchievementService.reclamar(p: any, id: string): (boolean, string?)
	local l = porId[id]
	if not l or p.logros[id] or AchievementService.valor(p, l.dato) < l.meta then
		return false, "Ese logro todavía no está listo."
	end
	p.logros[id] = true
	p.estrellas += l.estrellas
	if l.titulo then
		p.titulos[l.titulo] = true
	end
	return true, l.nombre .. ": +" .. l.estrellas .. " estrellas"
end

function AchievementService.reclamarBioma(p: any, b: number): (boolean, string?)
	local premio = Config.PremioBioma[b]
	if not premio or p.biomas[tostring(b)] or not Economy.biomaCompleto(p.indice, b) then
		return false, "Completa los 8 animales primero."
	end
	p.biomas[tostring(b)] = true
	p.estrellas += premio.estrellas
	p.titulos[premio.titulo] = true
	return true, "¡" .. Config.Biomas[b].nombre .. " completa! +" .. premio.estrellas .. " estrellas y un título"
end

-- Premio único por los 64 animales: estrellas, título, estela Leyenda y el Arca dorada para la base.
function AchievementService.album(p: any): (boolean, string?)
	if p.album or Economy.contar(p.indice) < #Economy.Lista then
		return false, if p.album then "Ya tienes el premio del álbum." else "Descubre los " .. #Economy.Lista .. " animales primero."
	end
	p.album = true
	p.estrellas += Config.Album.estrellas
	p.titulos[Config.Album.titulo] = true
	p.cosmeticos["estela:leyenda"] = true
	p.catalogo.arca = true
	return true, "¡Álbum completo! +" .. Config.Album.estrellas .. " estrellas, título, estela Leyenda y el Arca dorada"
end

function AchievementService.titulo(p: any, t: string): (boolean, string?)
	if t == "" or p.titulo == t then
		p.titulo = ""
		return true, nil
	end
	if not p.titulos[t] then
		return false, "Aún no tienes ese título."
	end
	p.titulo = t
	return true, nil
end

-- Compra la decoración la primera vez; después la quita o la pone.
function AchievementService.decorar(p: any, id: string): (boolean, string?)
	local d = decor[id]
	if not d then
		return false, nil
	end
	if p.decor[id] ~= nil then
		p.decor[id] = not p.decor[id]
		return true, nil
	end
	if p.estrellas < d.precio then
		return false, "Te faltan estrellas. Consíguelas con misiones y logros."
	end
	p.estrellas -= d.precio
	p.decor[id] = true
	return true, "¡" .. d.nombre .. " en tu base!"
end

return AchievementService
