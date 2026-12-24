--!strict
-- Todo lo que se puede ajustar sin tocar el código está aquí.
local Config = {}

export type Bioma = {
	nombre: string, y: number, altura: number, suelo: Color3, roca: Color3, color: Color3, brillo: Color3,
	cielo: Color3, ingreso: number, radio: number, luz: number,
}

local function c(h: string): Color3
	return Color3.fromHex(h)
end

-- y      = altura real en el mundo (studs)
-- altura = altura que ve el jugador en el marcador. El mundo está comprimido para que se vea el bioma
--          siguiente desde abajo, los saltos duren pocos segundos y la física no pierda precisión.
Config.Biomas = {
	{ nombre = "Pradera", y = 0, altura = 0, suelo = c("6cc644"), roca = c("c98a6a"), color = c("8fd14f"), brillo = c("c8ff5a"), cielo = c("9ad7ff"), ingreso = 1, radio = 60, luz = 13.5 },
	{ nombre = "Jungla", y = 220, altura = 500, suelo = c("2f8a4c"), roca = c("6b5a48"), color = c("2f9e63"), brillo = c("2dffb0"), cielo = c("6fd6a0"), ingreso = 30, radio = 62, luz = 14 },
	{ nombre = "Desierto", y = 480, altura = 1500, suelo = c("eab765"), roca = c("c98048"), color = c("f0b84e"), brillo = c("2fe9ff"), cielo = c("ffc877"), ingreso = 900, radio = 66, luz = 16 },
	{ nombre = "Glaciar", y = 780, altura = 5000, suelo = c("d5f3ff"), roca = c("7fa8d8"), color = c("a9e6f5"), brillo = c("6fefff"), cielo = c("a9d8ff"), ingreso = 27000, radio = 70, luz = 12 },
	{ nombre = "Cielo", y = 1120, altura = 15000, suelo = c("f4f7ff"), roca = c("cfe2ff"), color = c("7cc0ff"), brillo = c("7fe6ff"), cielo = c("ffc4dc"), ingreso = 810000, radio = 74, luz = 17.2 },
	{ nombre = "Volcán", y = 1500, altura = 30000, suelo = c("4a2d33"), roca = c("22141a"), color = c("b32f1c"), brillo = c("ff7a14"), cielo = c("a02a18"), ingreso = 24300000, radio = 80, luz = 18.3 },
	{ nombre = "Espacio", y = 1920, altura = 50000, suelo = c("5a45c0"), roca = c("2a2068"), color = c("4c3bb8"), brillo = c("ff4fe6"), cielo = c("1a0f4a"), ingreso = 729000000, radio = 90, luz = 0 },
	{ nombre = "Dimensión Secreta", y = 2380, altura = 100000, suelo = c("3a1a5c"), roca = c("1b0c2e"), color = c("6d1a86"), brillo = c("2ffff0"), cielo = c("4a0a66"), ingreso = 21870000000, radio = 104, luz = 0 },
} :: { Bioma }

-- peso = probabilidad de aparición (suman 100). mult = ingresos respecto al Common del bioma.
-- El Divine (x25) de un bioma siempre gana menos que el Common del siguiente (x30).
Config.Rarezas = {
	{ nombre = "Common", color = c("8b96ab"), peso = 50, mult = 1 },
	{ nombre = "Uncommon", color = c("35c257"), peso = 25, mult = 1.6 },
	{ nombre = "Rare", color = c("2f86ff"), peso = 13, mult = 2.5 },
	{ nombre = "Epic", color = c("a640ff"), peso = 7, mult = 4 },
	{ nombre = "Legendary", color = c("ff9b1a"), peso = 3.2, mult = 6.5 },
	{ nombre = "Mythic", color = c("ff2f6a"), peso = 1.3, mult = 10 },
	{ nombre = "Secret", color = c("6a5f9c"), peso = 0.4, mult = 16 },
	{ nombre = "Divine", color = c("ffd23f"), peso = 0.1, mult = 25 },
}

-- Cambia aquí la probabilidad o los ingresos de un animal suelto, por ejemplo:
-- Config.Especiales.Perro = { peso = 80, ingreso = 2 }
Config.Especiales = {} :: { [string]: { peso: number?, ingreso: number? } }

Config.Salto = {
	nivelesPorBioma = 10,
	nivelMax = 78,
	alturaInicial = 60,
	margen = 12, -- studs reales de más para poder aterrizar encima de la isla
	saltoMinimo = 22, -- siempre se puede dar un saltito
	caidaMax = 230, -- velocidad máxima de caída
	costeBase = 10,
	costeCrece = 1.56,
}

Config.Base = {
	espaciosInicio = 6, espaciosMax = 24, espacioCoste = 60, espacioCrece = 3.7,
	mochilaMax = 60, -- animales sin colocar
	nivelMax = 5, nivelCoste = 5000, nivelCrece = 220, nivelBonus = 0.1,
	ventaSegundos = 30, -- vender un animal da estos segundos de sus ingresos
}

Config.Rebirth = { nivelInicio = 20, nivelExtra = 6, bonus = 0.5 }
Config.BonusBioma = 0.1 -- por completar 8/8 de un bioma

Config.Aparicion = { reaparece = { 6, 14 }, dura = { 60, 110 }, suerteAltura = 0.35, puntosIsla = 5, islotes = 6, anuncioDesde = 7 }
Config.Bases = { cantidad = 8, radio = 165, ancho = 62, fondo = 58 }

return Config
