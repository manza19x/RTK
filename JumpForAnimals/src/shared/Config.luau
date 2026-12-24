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

-- Mutaciones: se guardan junto al animal como "Perro#Golden". prob = % al aparecer. mult = ingresos.
Config.Mutaciones = {
	{ id = "Golden", nombre = "Golden", prob = 2, mult = 2, color = c("ffc62e") },
	{ id = "Diamond", nombre = "Diamond", prob = 0.6, mult = 4, color = c("7fe9ff") },
	{ id = "Rainbow", nombre = "Rainbow", prob = 0.15, mult = 8, color = c("ff6fd0") },
	{ id = "Galaxy", nombre = "Galaxy", prob = 0.03, mult = 20, color = c("9b6bff") },
}
Config.Fusion = { cantidad = 4 } -- 4 iguales en la mochila = 1 con la mutación siguiente

-- Clima de todo el servidor. mut = multiplica la probabilidad de mutación; suerte = empuja a rarezas altas.
Config.Clima = {
	pausa = { 200, 320 }, dura = 100,
	tipos = {
		{ id = "lluvia", nombre = "Lluvia dorada", texto = "Más animales Golden", color = c("ffc62e"), peso = 34, mut = { Golden = 10 }, suerte = 0, ingreso = 1 },
		{ id = "arcoiris", nombre = "Arcoíris", texto = "Más Diamond y Rainbow", color = c("ff6fd0"), peso = 20, mut = { Diamond = 10, Rainbow = 14 }, suerte = 0, ingreso = 1 },
		{ id = "viento", nombre = "Viento de la fortuna", texto = "Más animales raros", color = c("7dffb0"), peso = 26, mut = {}, suerte = 0.9, ingreso = 1 },
		{ id = "sol", nombre = "Sol radiante", texto = "Tus animales ganan x2", color = c("ffe66b"), peso = 14, mut = {}, suerte = 0, ingreso = 2 },
		{ id = "estrellas", nombre = "Lluvia de estrellas", texto = "Más animales Galaxy", color = c("9b6bff"), peso = 6, mut = { Galaxy = 30 }, suerte = 0.5, ingreso = 1 },
	},
}
-- Estampida: un bioma al que pueda llegar alguien recibe solo animales de esta rareza o más.
Config.Estampida = { cada = { 420, 600 }, dura = 60, rarezaMin = 4 }

-- Las estrellas solo se consiguen jugando: misiones, logros y biomas completos.
Config.Misiones = {
	porDia = 3,
	lista = {
		{ id = "capturar", texto = "Atrapa %s animales", metas = { 15, 25, 40 }, estrellas = 4 },
		{ id = "raros", texto = "Atrapa %s animales Epic o mejores", metas = { 2, 3, 5 }, estrellas = 6 },
		{ id = "cobrar", texto = "Cobra en tu base %s veces", metas = { 8, 12, 20 }, estrellas = 3 },
		{ id = "salto", texto = "Sube %s niveles de salto", metas = { 5, 8, 12 }, estrellas = 4 },
		{ id = "subir", texto = "Sube %s studs en total", metas = { 5000, 20000, 60000 }, estrellas = 4 },
		{ id = "fusion", texto = "Fusiona animales %s veces", metas = { 1, 2, 3 }, estrellas = 6 },
		{ id = "mutante", texto = "Atrapa %s animales con mutación", metas = { 1, 2, 3 }, estrellas = 7 },
		{ id = "clima", texto = "Atrapa %s animales durante un clima especial", metas = { 5, 8, 12 }, estrellas = 5 },
	},
}

-- dato: contador del perfil que se compara con la meta. titulo: se desbloquea al reclamarlo.
Config.Logros = {
	{ id = "cap1", nombre = "Primeros amigos", texto = "Atrapa 10 animales", dato = "capturas", meta = 10, estrellas = 5 },
	{ id = "cap2", nombre = "Cuidador", texto = "Atrapa 100 animales", dato = "capturas", meta = 100, estrellas = 10, titulo = "Cuidador" },
	{ id = "cap3", nombre = "Domador legendario", texto = "Atrapa 1.000 animales", dato = "capturas", meta = 1000, estrellas = 30, titulo = "Domador" },
	{ id = "alt1", nombre = "Entre lianas", texto = "Llega a la Jungla", dato = "record", meta = 500, estrellas = 5 },
	{ id = "alt2", nombre = "Tocar las nubes", texto = "Llega al Cielo", dato = "record", meta = 15000, estrellas = 15, titulo = "Tocanubes" },
	{ id = "alt3", nombre = "Astronauta", texto = "Llega al Espacio", dato = "record", meta = 50000, estrellas = 25, titulo = "Astronauta" },
	{ id = "alt4", nombre = "Más allá", texto = "Llega a la Dimensión Secreta", dato = "record", meta = 100000, estrellas = 40, titulo = "Viajero Secreto" },
	{ id = "ind1", nombre = "Explorador", texto = "Descubre 16 animales", dato = "indice", meta = 16, estrellas = 10 },
	{ id = "ind2", nombre = "Enciclopedia", texto = "Descubre 40 animales", dato = "indice", meta = 40, estrellas = 25, titulo = "Enciclopedia" },
	{ id = "ind3", nombre = "Colección total", texto = "Descubre los 64 animales", dato = "indice", meta = 64, estrellas = 100, titulo = "Leyenda Animal" },
	{ id = "mut1", nombre = "Algo brilla", texto = "Consigue 1 animal con mutación", dato = "mutantes", meta = 1, estrellas = 5 },
	{ id = "mut2", nombre = "Brillo infinito", texto = "Consigue 25 animales con mutación", dato = "mutantes", meta = 25, estrellas = 25, titulo = "Brillante" },
	{ id = "fus1", nombre = "Alquimista", texto = "Fusiona 10 veces", dato = "fusiones", meta = 10, estrellas = 15, titulo = "Alquimista" },
	{ id = "ren1", nombre = "Volver a empezar", texto = "Renace 1 vez", dato = "rebirths", meta = 1, estrellas = 10 },
	{ id = "ren2", nombre = "Eterno", texto = "Renace 5 veces", dato = "rebirths", meta = 5, estrellas = 40, titulo = "Eterno" },
	{ id = "mis1", nombre = "Constante", texto = "Completa 15 misiones", dato = "completadas", meta = 15, estrellas = 30, titulo = "Constante" },
}

-- Al completar 8/8 de un bioma: estrellas, título y el +10 % de dinero que ya existía.
Config.PremioBioma = {
	{ estrellas = 10, titulo = "Guardián de la Pradera" }, { estrellas = 15, titulo = "Rey de la Jungla" },
	{ estrellas = 20, titulo = "Faraón" }, { estrellas = 25, titulo = "Corazón de Hielo" },
	{ estrellas = 30, titulo = "Guardián del Cielo" }, { estrellas = 40, titulo = "Señor del Volcán" },
	{ estrellas = 50, titulo = "Comandante Estelar" }, { estrellas = 80, titulo = "Amo del Vacío" },
}

-- Decoraciones de la base. Se compran una vez con estrellas y se pueden quitar y poner.
Config.Decoraciones = {
	{ id = "flores", nombre = "Jardín de flores", precio = 8 }, { id = "faroles", nombre = "Faroles", precio = 12 },
	{ id = "fuente", nombre = "Fuente", precio = 20 }, { id = "cerezos", nombre = "Cerezos", precio = 25 },
	{ id = "banderas", nombre = "Banderas", precio = 30 }, { id = "cristales", nombre = "Cristales mágicos", precio = 45 },
	{ id = "estatua", nombre = "Estatua dorada", precio = 60 }, { id = "portal", nombre = "Portal cósmico", precio = 100 },
}

Config.Premio = { segundos = 240, minimo = 150 } -- dinero de una misión = segundos de tus ingresos
Config.Paseo = { cerca = 20, velocidad = 5, pausa = { 2, 6 } }

-- ============================================================ versión 3
-- Cosméticos: solo aspecto, no dan ventaja. precio en estrellas; evento = se gana cumpliendo ese evento.
Config.Cosmeticos = {
	estela = {
		{ id = "clasica", nombre = "Clásica", precio = 0, c1 = c("ffffff"), c2 = c("c8ff5a"), bioma = true },
		{ id = "fuego", nombre = "Fuego", precio = 15, c1 = c("ffd23f"), c2 = c("ff3d14") },
		{ id = "hielo", nombre = "Hielo", precio = 15, c1 = c("ffffff"), c2 = c("4fc8ff") },
		{ id = "arcoiris", nombre = "Arcoíris", precio = 60, c1 = c("ff4d6d"), c2 = c("4dffc3"), arcoiris = true },
		{ id = "meteoro", nombre = "Meteoro", evento = "meteoritos", c1 = c("ffb02e"), c2 = c("5a1414") },
		{ id = "eclipse", nombre = "Eclipse", evento = "eclipse", c1 = c("ffcf2e"), c2 = c("1b0c2e") },
		{ id = "aurora", nombre = "Aurora", evento = "aurora", c1 = c("4dffc3"), c2 = c("b66bff") },
	},
	aterrizaje = {
		{ id = "onda", nombre = "Onda", precio = 0, color = c("ffffff") },
		{ id = "flores", nombre = "Flores", precio = 12, color = c("ff8fc0") },
		{ id = "trueno", nombre = "Trueno", precio = 25, color = c("ffe14d") },
		{ id = "corazones", nombre = "Corazones", precio = 25, color = c("ff4d6d") },
		{ id = "cristales", nombre = "Cristales", evento = "cristales", color = c("6fefff") },
		{ id = "gigante", nombre = "Pisotón gigante", evento = "gigantes", color = c("c98a6a") },
	},
	skin = {
		{ id = "nivel", nombre = "Según nivel", precio = 0 },
		{ id = "dulce", nombre = "Dulce", precio = 30, tema = { "ff8fc0", "ffffff", "ffe0ec", "ffc4dc", "7fe6ff" } },
		{ id = "bosque", nombre = "Bosque", precio = 30, tema = { "3f6b3a", "8fd14f", "d9c79a", "c2ad7c", "c8ff5a" } },
		{ id = "oceano", nombre = "Océano", precio = 40, tema = { "1f5f9a", "7fe0ff", "d6f3ff", "a9dff5", "2fe9ff" } },
		{ id = "lava", nombre = "Lava", precio = 50, tema = { "2b181d", "ff5a14", "4a2f38", "3a232a", "ffb01f" } },
		{ id = "galaxia", nombre = "Galaxia", precio = 90, tema = { "1b0c3e", "b388ff", "2f1a66", "241250", "ff4fe6" } },
	},
}

-- Calidad gráfica. "auto" empieza en alta (media en móvil) y baja sola si el aparato va justo.
Config.Calidad = {
	baja = { animales = 18, detalle = 50, lejos = 260, studs = 0, hierba = 0, decor = 160, sombras = false, particulas = 0.25 },
	media = { animales = 30, detalle = 80, lejos = 360, studs = 90, hierba = 60, decor = 260, sombras = true, particulas = 0.6 },
	alta = { animales = 44, detalle = 110, lejos = 460, studs = 170, hierba = 130, decor = 380, sombras = true, particulas = 1 },
}

-- Eventos especiales cooperativos. meta = aportes por jugador (el objetivo es del equipo entero).
-- Quien aporta al menos `minimo` cobra si el equipo llega a la meta, y gana el cosmético la primera vez.
Config.Eventos = {
	cada = { 480, 660 }, dura = 120, descanso = 6, minimo = 3,
	lista = {
		{ id = "meteoritos", nombre = "Lluvia de meteoritos", objetivo = "Rompe meteoritos en la Pradera", meta = 8, estrellas = 12, color = c("ff7a14") },
		{ id = "eclipse", nombre = "Eclipse solar", objetivo = "Atrapa animales en la oscuridad", meta = 7, estrellas = 12, color = c("ffcf2e") },
		{ id = "cristales", nombre = "Tormenta de cristales", objetivo = "Recoge cristales saltando", meta = 12, estrellas = 12, color = c("6fefff") },
		{ id = "aurora", nombre = "Aurora celestial", objetivo = "Cruza los anillos de luz", meta = 10, estrellas = 12, color = c("4dffc3") },
		{ id = "gigantes", nombre = "Invasión de gigantes", objetivo = "Calmad al animal gigante entre todos", meta = 14, estrellas = 18, color = c("ff4f7d") },
	},
}

Config.Cinematica = { rarezaMin = 6, dura = 3.4 }

return Config
