-- Carga los módulos puros de src/shared y src/server fuera de Roblox (lune).
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local cache = {}
local function cargar(ruta, servicios)
	if cache[ruta] then
		return cache[ruta]
	end
	if string.find(ruta, "WeatherService") then
		return { ingreso = function() return 1 end }
	end
	local dir = string.match(ruta, "^(.*)/[^/]+$")
	local nodo = function(d)
		return setmetatable({}, { __index = function(_, k)
			return d .. "/" .. k .. ".luau"
		end })
	end
	local env = setmetatable({
		script = { Parent = nodo(dir) },
		require = function(r)
			return cargar(r, servicios)
		end,
		game = { GetService = function(_, n)
			if n == "ReplicatedStorage" then
				return { Shared = nodo("src/shared") }
			end
			return (servicios or {})[n] or {}
		end },
		Color3 = roblox.Color3, Vector3 = roblox.Vector3, CFrame = roblox.CFrame,
	}, { __index = getfenv(1) })
	local f = luau.load(luau.compile(fs.readFile(ruta)), { debugName = ruta, environment = env })
	cache[ruta] = f()
	return cache[ruta]
end
return cargar
