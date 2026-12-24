--!strict
-- Bases personales en la Pradera: una parcela por jugador, con espacios, cobro y mejoras visuales.
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local BiomeService = require(script.Parent.BiomeService)
local BaseService = {}

local V, CF = Vector3.new, CFrame.new
local parcelas: { any } = {}
local TEMAS = {
	{ "9a6a3c", "d9a35c", "8fd14f" }, { "7f8fb5", "c9d6f2", "7fe6ff" }, { "1c5fae", "ffc933", "2fe9ff" },
	{ "2a1d26", "ff7a14", "ffc22e" }, { "2b1748", "ffd23f", "2ffff0" },
}
BaseService.alCobrar = function(_jugador: Player) end

local function huecoPos(i: number): Vector3
	return V(((i - 1) % 6 - 2.5) * 9.2, 1.2, 16 - math.floor((i - 1) / 6) * 10.5)
end

function BaseService.iniciar(padre: Instance)
	local cfg = Config.Bases
	for i = 1, cfg.cantidad do
		local a = (i - 1) / cfg.cantidad * math.pi * 2
		local pos = V(math.sin(a) * cfg.radio, 0, math.cos(a) * cfg.radio)
		local m = Instance.new("Model")
		m.Name = "Base" .. i
		-- el frente (-Z local) mira a la torre
		local cf = CFrame.lookAt(pos, V(0, 0, 0))
		local suelo = BiomeService.pieza(m, V(cfg.ancho, 1, cfg.fondo), cf * CF(0, 0.5, 0), Color3.fromHex("d9a35c"), { nombre = "Tarima", solido = true })
		m.PrimaryPart = suelo
		local cobro = BiomeService.pieza(m, V(12, 0.6, 7), cf * CF(0, 1.3, -23), Color3.fromHex("3ddc64"), { nombre = "Cobro", solido = true })
		cobro.CanTouch = true
		local par = { modelo = m, cf = cf, dueno = nil :: Player?, huecos = {}, cobro = cobro, muro = {}, tarima = suelo }
		cobro.Touched:Connect(function(t: BasePart)
			local d = par.dueno
			if d and d.Character and t:IsDescendantOf(d.Character) then
				BaseService.alCobrar(d)
			end
		end)
		for s = -1, 1, 2 do
			table.insert(par.muro, BiomeService.pieza(m, V(1.6, 4, cfg.fondo - 2), cf * CF(s * (cfg.ancho / 2 - 0.8), 3, 0), Color3.new(1, 1, 1), { nombre = "Muro", solido = true }))
			table.insert(par.muro, BiomeService.pieza(m, V(4, 13, 4), cf * CF(s * (cfg.ancho / 2 - 2), 7.4, -cfg.fondo / 2 + 2), Color3.new(1, 1, 1), { nombre = "Torre", solido = true }))
		end
		table.insert(par.muro, BiomeService.pieza(m, V(cfg.ancho - 3.4, 4, 1.6), cf * CF(0, 3.05, cfg.fondo / 2 - 0.8), Color3.new(1, 1, 1), { nombre = "Muro", solido = true }))
		m:SetAttribute("Base", i)
		m:AddTag("Base")
		m.Parent = padre
		parcelas[i] = par
	end
end

function BaseService.asignar(jugador: Player): boolean
	for i, par in parcelas do
		if not par.dueno then
			par.dueno = jugador
			par.modelo:SetAttribute("Dueno", jugador.UserId)
			par.modelo:SetAttribute("Nombre", jugador.DisplayName)
			jugador:SetAttribute("Base", i)
			return true
		end
	end
	return false
end

function BaseService.de(jugador: Player): any
	for _, par in parcelas do
		if par.dueno == jugador then
			return par
		end
	end
	return nil
end

function BaseService.llevar(jugador: Player)
	local par, c = BaseService.de(jugador), jugador.Character
	if par and c then
		c:PivotTo(par.cf * CF(0, 6, -(Config.Bases.fondo / 2 + 5)))
	end
end

-- Actualiza solo lo que cambió.
function BaseService.refrescar(jugador: Player, p: any)
	local par = BaseService.de(jugador)
	if not par then
		return
	end
	local tema = TEMAS[p.nivelBase]
	for _, muro in par.muro do
		muro.Color = Color3.fromHex(if muro.Name == "Torre" then tema[2] else tema[1])
	end
	par.tarima.Color = Color3.fromHex(tema[2]):Lerp(Color3.fromHex(tema[1]), 0.35)
	par.modelo:SetAttribute("Nivel", p.nivelBase)
	for i = 1, p.espacios do
		local h = par.huecos[i]
		if not h then
			h = BiomeService.pieza(par.modelo, V(8, 0.6, 8.6), par.cf * CF(huecoPos(i)), Color3.fromHex(tema[3]), { nombre = "Hueco" .. i, solido = true })
			h:AddTag("Hueco")
			par.huecos[i] = h
		end
		h.Color = Color3.fromHex(tema[3])
		h:SetAttribute("Animal", p.colocados[tostring(i)])
	end
	for i = p.espacios + 1, #par.huecos do
		par.huecos[i]:Destroy()
		par.huecos[i] = nil
	end
end

function BaseService.liberar(jugador: Player)
	local par = BaseService.de(jugador)
	if not par then
		return
	end
	for _, h in par.huecos do
		h:Destroy()
	end
	par.huecos, par.dueno = {}, nil
	par.modelo:SetAttribute("Dueno", nil)
	par.modelo:SetAttribute("Nombre", nil)
end

return BaseService
