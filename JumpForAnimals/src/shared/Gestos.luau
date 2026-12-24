--!strict
-- Un gesto propio por especie, que se suma a su animación base.
-- "Grupo eje amplitud velocidad forma": s = vaivén, p = de vez en cuando, t = golpecitos rápidos en ráfaga.
return {
	Perro = { "Tail y 0.5 9 s", "Head z 0.3 1.1 p" }, Gato = { "Tail z 0.28 1.3 s", "LegFR x 0.9 0.8 p" }, Conejo = { "Head x 0.16 9 t", "LegFL x 0.4 7 t" }, Oveja = { "Head x 0.42 0.7 p" },
	Vaca = { "Head z 0.12 3 s", "Tail z 0.6 1.4 p" }, Caballo = { "Head x 0.34 1.2 p", "LegFR x 0.7 3 t" }, Ciervo = { "Head y 0.5 0.6 s", "LegFL x 0.5 0.9 p" }, PavoReal = { "Tail x 0.2 1.1 p", "Head y 0.4 2.4 s" },
	Mono = { "WingR z 0.7 2.6 s", "WingL x 0.8 1.2 p" }, Tucan = { "Head x 0.3 5 t", "Head y 0.5 0.8 s" }, Rana = { "Head y 0.14 1.7 s", "LegBL y 0.18 1.7 s" }, Jaguar = { "Tail x 0.35 1.6 s", "Head x 0.2 0.6 p" },
	Tigre = { "Head x 0.34 0.8 p", "Tail z 0.4 2.2 s" }, Gorila = { "WingL y 0.3 6 t", "WingR y 0.3 6.5 t" }, Cocodrilo = { "Tail y 0.3 1.2 s", "Tail2 x 0.34 0.7 p" }, Camaleon = { "Head y 0.3 0.5 s", "Tail x 0.3 0.8 s" },
	Camello = { "Head z 0.16 2.6 s", "Head x 0.24 0.5 p" }, Serpiente = { "Tail z 0.35 14 s", "Head x 0.3 1.1 p" }, Escorpion = { "Tail x 0.5 1.4 p", "WingL y 0.4 3 t" }, Fenec = { "Head y 0.6 1.6 p", "Tail y 0.5 3 s" },
	Armadillo = { "Head x 0.55 0.7 p", "LegFL x 0.5 6 t" }, Buitre = { "Head x 0.5 0.9 p", "WingL z 0.5 1.8 p" }, Esfinge = { "WingL z 0.24 0.7 s", "WingR z 0.24 -0.7 s" }, Escarabajo = { "LegFL x 0.35 8 t", "Head x 0.2 2 s" },
	Pinguino = { "WingR z 0.8 3 p", "Head z 0.2 2 s" }, Foca = { "WingL z 0.6 5 t", "Tail x 0.4 1.6 p" }, ZorroArtico = { "Tail x 0.3 1.1 s", "Head x 0.5 0.8 p" }, Morsa = { "Head x 0.3 0.6 p", "WingR z 0.3 1.2 s" },
	OsoPolar = { "LegFR x 0.9 0.7 p", "Head z 0.16 1 s" }, BuhoNival = { "Head z 0.6 0.9 p", "WingL z 0.4 1.3 p" }, Mamut = { "Tail2 x 0.7 0.6 p", "Head y 0.2 0.8 s" }, Narval = { "Head x 0.4 0.9 p", "Tail x 0.3 2.2 s" },
	Colibri = { "Head x 0.2 6 t", "Tail x 0.4 2.8 s" }, Aguila = { "Head y 0.7 0.7 p", "Tail x 0.2 1.3 s" }, Murcielago = { "Head z 0.4 1 p", "Tail y 0.6 2 s" }, Grifo = { "WingL z 0.5 1 p", "WingR z 0.5 -1 p" },
	Pegaso = { "WingL z 0.35 1.6 s", "Head x 0.3 1 p" }, Fenix = { "Tail y 0.35 1.5 s", "Head x 0.34 0.8 p" }, Ballena = { "Seg2 x 0.3 0.9 s", "Jaw x 0.2 0.6 p" }, Serafin = { "Head y 0.3 0.7 s", "Wing3L z 0.3 1.2 s" },
	Salamandra = { "Jaw x 0.3 5 t", "Head y 0.35 1.4 s" }, Tortuga = { "Head z 0.2 0.5 s", "Tail y 0.5 1 p" }, Cerbero = { "Head2 x 0.3 1.3 p", "Head3 x 0.3 1.7 p" }, Cangrejo = { "WingL z 0.4 3.4 t", "Head y 0.25 2 s" },
	Rinoceronte = { "LegFR x 0.6 5 t", "Head x 0.2 1.4 p" }, DragonLava = { "WingL y 0.3 0.9 s", "Jaw x 0.4 0.7 p" }, Hidra = { "Head4 z 0.24 1.1 s", "Head5 z 0.24 1.5 s" }, Minotauro = { "WingR x 0.6 0.8 p", "Head x 0.24 1.2 p" },
	Alien = { "Head y 0.8 0.6 p", "WingL z 0.5 4 t" }, Medusa = { "Tent3L z 0.25 1.9 s", "Tent3R z 0.25 -1.9 s" }, Pulpo = { "TentL x 0.3 1.2 s", "Head z 0.12 1.5 s" }, Hamster = { "Head x 0.14 11 t", "WingR x 0.5 1.1 p" },
	Caracol = { "Head x 0.24 0.6 s", "Jaw x 0.34 3 t" }, Manta = { "Seg5 y 0.4 1.8 s", "Head x 0.18 1 s" }, Golem = { "LegFL x 0.6 0.8 p", "Jaw x 0.3 1 p" }, DragonCosmico = { "LegFR x 0.4 1.4 s", "Head z 0.2 0.8 p" },
	Ajolote = { "WingL z 0.3 2.3 s", "WingR z 0.3 -2.3 s" }, Polilla = { "Head x 0.3 1.2 p", "Wing2L z 0.2 3 s" }, Ciempies = { "Jaw y 0.3 6 t", "Head z 0.24 0.9 s" }, Elefante = { "WingL y 0.5 1.5 s", "Tail2 z 0.3 1 s" },
	Cuervo = { "Head y 0.4 1.1 p", "Head2 y 0.4 1.6 p" }, Leon = { "Head x 0.3 0.6 p", "Seg4 z 0.5 1.4 s" }, Leviatan = { "Jaw x 0.4 0.9 p", "WingR z 0.3 1.1 s" }, Quimera = { "Head2 y 0.3 1 s", "Head3 x 0.3 1.3 p" },
} :: { [string]: { string } }
