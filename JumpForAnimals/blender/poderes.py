"""Segunda pasada: garras, armadura, cuernos, cristales, ojos encendidos, runas y aros.
Cada zona tiene su material y cuanto mayor es la rareza (y la zona) más equipo lleva el animal."""
import math
import dsl

#        armadura   borde      brillo     cuerno
TEMA = {1: ("#2f7d3b", "#ffcf3d", "#b8ff4a", "#f3e2b0"), 2: ("#35604f", "#ffc42e", "#2dffb0", "#e9ddb0"),
        3: ("#1c5fae", "#ffc933", "#2fe9ff", "#fff0c4"), 4: ("#3f6fb5", "#e8f8ff", "#6fefff", "#d6f6ff"),
        5: ("#e9b43a", "#ffffff", "#7fe6ff", "#fff3c9"), 6: ("#1e1620", "#6a4f58", "#ff7a14", "#2a1d26"),
        7: ("#2c3160", "#b9c2f2", "#ff4fe6", "#8fa0ff"), 8: ("#140b22", "#cdb6ff", "#2ffff0", "#2b1748")}
SIN_CUERNOS = set("Ciervo Vaca Minotauro DragonLava DragonCosmico Leviatan Quimera Serafin Elefante Esfinge Escarabajo Ajolote "
                  "Polilla Ciempies Fenec Medusa Buitre BuhoNival Pegaso Rinoceronte Camaleon Caracol Alien Conejo Murcielago Cuervo "
                  "PavoReal Foca Hidra Cangrejo Hamster Cocodrilo Cerbero Leon".split())
SIN_LOMO = set("Tortuga Hidra Quimera DragonCosmico Medusa Pulpo Caracol Escarabajo Esfinge Camello PavoReal Caballo Cuervo Alien "
               "Hamster Minotauro Gorila Ballena Golem Cocodrilo Gato Pinguino BuhoNival Mono Murcielago Colibri Polilla Ajolote "
               "Serafin Leviatan Ciempies Elefante Rinoceronte Cangrejo Serpiente Armadillo Cerbero Mamut Fenix Aguila Tucan Buitre Salamandra".split())
SIN_PLACA = set("Medusa Pulpo Caracol Serafin Leviatan Ciempies Serpiente Hidra Tortuga Manta Escarabajo Esfinge Conejo Oveja "
                "PavoReal Ballena Narval Rana Vaca Alien Hamster Cangrejo Salamandra Armadillo Mono Gato Pinguino BuhoNival "
                "Murcielago Polilla Buitre Tucan Colibri Aguila Fenix Cuervo Minotauro Gorila Morsa Foca Mamut Pegaso Grifo Rinoceronte".split())


def mayor(a, g):
    c = [p for p in a.parts if p["g"] == g and p["kind"] == "box" and not p["neon"] and max(map(abs, p["rot"])) < 21]
    return max(c, key=lambda p: p["size"][0] * p["size"][1] * p["size"][2]) if c else None


def adorable(a):
    """Zonas 1 a 4: cabeza más grande y mejillas. Se escala todo el grupo alrededor del cuello."""
    if a.biome > 4 or "Head" not in a.pivots or a.id in ("Esfinge", "Narval", "Cocodrilo", "Escorpion"):
        return
    k, pv = {1: 1.2, 2: 1.14, 3: 1.12, 4: 1.12}[a.biome], a.pivots["Head"]
    for p in a.parts:
        if p["g"] == "Head" or (p["g"] == "Extra" and a.id in ("Foca", "BuhoNival")):
            p["pos"] = tuple(pv[i] + (p["pos"][i] - pv[i]) * k for i in range(3))
            p["size"] = tuple(v * k for v in p["size"])
    for p in [p for p in a.parts if p["ojo"] == "blanco" and p["g"] == "Head"]:
        w, h, _ = p["size"]
        x, y, z = p["pos"]
        a.b("Head", (w * .8, h * .3, .1), (x + (w * .35 if x > 0 else -w * .35), y - h * .82, z - .02), "#ff8fa8")


def tono(c, k):
    """k > 0 aclara, k < 0 oscurece."""
    c = c.lstrip("#")
    c = "".join(x * 2 for x in c) if len(c) == 3 else c
    v = [int(c[i:i + 2], 16) for i in (0, 2, 4)]
    v = [x + (255 - x) * k if k > 0 else x * (1 + k) for x in v]
    return "#%02x%02x%02x" % tuple(int(max(0, min(255, x))) for x in v)


# cuerpos que ya son orgánicos o no tienen patas de mamífero: no se les añade musculatura
SIN_MUSLO = set("PavoReal Tucan Rana Mono Gorila Escorpion Escarabajo Cangrejo Aguila Fenix Cuervo Colibri Murcielago Polilla Buitre BuhoNival "
                "Pinguino Alien Hamster Minotauro DragonCosmico Gato Conejo Esfinge Foca Morsa Narval Ajolote Salamandra Cocodrilo Tortuga Hidra Armadillo".split())
SIN_REDONDEO = set("Tortuga Escarabajo Caracol Medusa Armadillo Esfinge Serpiente Ciempies".split())


def anatomia(a):
    """Convierte cajas en volúmenes: lomo y cráneo redondeados, pecho, cadera, vientre, muslos, corvejones,
    hocico con orificios y boca, dedos y orejas con interior."""
    P = a.parts
    cuerpo, cab = mayor(a, "Body"), mayor(a, "Head")

    def redondear(p, g, cabeza=False):
        w, h, l = p["size"]
        x, y, z = p["pos"]
        rot, c = p["rot"], p["col"]
        # sección octogonal: una pieza ancha y baja más otra estrecha y alta
        p["size"] = (w, h * .8, l if cabeza else l * .96)
        a.b(g, (w * .8, h * 1.03, l * (.94 if cabeza else .9)), (x, y, z), c, rot)
        if not cabeza:
            a.b(g, (w * .86, h * .72, l * 1.06), (x, y, z), c, rot)

    if a.id not in SIN_REDONDEO:
        if cuerpo and min(cuerpo["size"]) > 1.2 and cuerpo["g"] == "Body":
            w, h, l = cuerpo["size"]
            x, y, z = cuerpo["pos"]
            c, rot = cuerpo["col"], cuerpo["rot"]
            redondear(cuerpo, "Body")
            if a.id not in SIN_MUSLO and "LegBL" in a.pivots and a.id != "Golem":
                # pecho adelantado, cadera ancha y vientre claro
                a.b("Body", (w * .9, h * .78, l * .2), (x, y + h * .04, z - l * .5), tono(c, .06), (rot[0] - 8, 0, 0))
                a.b("Body", (w * 1.07, h * .62, l * .3), (x, y - h * .02, z + l * .3), c, rot)
                a.b("Body", (w * 1.05, h * .56, l * .24), (x, y + h * .02, z - l * .3), c, rot)
                a.b("Body", (w * .7, h * .16, l * .8), (x, y - h * .5, z), tono(c, .32), rot)
        if cab and min(cab["size"]) > 1:
            w, h, l = cab["size"]
            x, y, z = cab["pos"]
            c, rot = cab["col"], cab["rot"]
            redondear(cab, "Head", True)
            a.b("Head", (w * 1.07, h * .4, l * .62), (x, y - h * .16, z + l * .06), c, rot)       # mejillas
            a.b("Head", (w * .6, h * .5, l * .3), (x, y - h * .1, z + l * .5), tono(c, -.08), rot)  # nuca

    # patas: muslo, caña y corvejón en vez de un palo
    if a.id not in SIN_MUSLO:
        for g in ("LegFL", "LegFR", "LegBL", "LegBR"):
            ps = [p for p in P if p["g"] == g and p["kind"] == "box" and not p["neon"]]
            if not ps:
                continue
            q = max(ps, key=lambda p: p["size"][1])
            w, h, l = q["size"]
            x, y, z = q["pos"]
            if h < .9 or max(map(abs, q["rot"])) > 5:
                continue
            atras, c = g[3] == "B", q["col"]
            lado = 1 if x > 0 else -1
            top = y + h / 2
            q["size"], q["pos"] = (w * .82, h * .62, l * .8), (x, y - h * .19, z + (l * .16 if atras else 0))
            a.b(g, (w * 1.12, h * .56, l * (1.5 if atras else 1.2)), (x + lado * w * .04, top - h * .22, z - (l * .04 if atras else 0)), c, (10 if atras else -4, 0, 0))
            a.b(g, (w * .9, h * .2, l * .98), (x, y - h * .12, z + (l * .1 if atras else -.02)), tono(c, -.06))

    # hocico: orificios, comisura y brillo de la nariz
    if cab and a.biome <= 4 and a.id not in ("Esfinge", "Buitre", "Tucan", "Pinguino", "BuhoNival", "PavoReal", "Escorpion", "Escarabajo", "Narval", "Gorila", "Rana"):
        frente = cab["pos"][2] - cab["size"][2] / 2
        hoc = [p for p in P if p["g"] == "Head" and p["kind"] == "box" and not p["neon"] and not p["ojo"] and abs(p["pos"][0]) < .06
               and p["pos"][2] - p["size"][2] / 2 < frente - .1 and .5 < p["size"][0] < cab["size"][0] and p["size"][1] < cab["size"][1] * .75 and p["pos"][1] < cab["pos"][1] + .2]
        if hoc:
            q = max(hoc, key=lambda p: p["size"][0] * p["size"][1])
            w, h, l = q["size"]
            x, y, z = q["pos"]
            fz = min(p["pos"][2] - p["size"][2] / 2 for p in hoc)
            zz = z - l / 2
            q["size"] = (w, h * .84, l)
            a.b("Head", (w * .8, h * 1.06, l * .92), (x, y, z), q["col"], q["rot"])
            a.m("Head", (w * .34, .07, .08), (w * .17, y - h * .26, zz - .03), "#5a2f38", (0, 0, -16))   # sonrisa
            if fz > zz - .12:
                a.m("Head", (w * .1, h * .14, .08), (w * .18, y + h * .22, zz - .03), "#5a2f38")
        # párpado superior y pestañas: da expresión sin tapar el iris
        for p in [p for p in P if p["ojo"] == "blanco" and p["g"] == "Head"]:
            w, h, _ = p["size"]
            x, y, z = p["pos"]
            a.b("Head", (w * 1.16, h * .16, .16), (x, y + h * .52, z - .03), tono(cab["col"], -.35), (0, 0, 5 if x < 0 else -5))
            a._ojo = "brillo"
            a.b("Head", (w * .16, h * .14, .06), (x + (w * .14 if x < 0 else -w * .02), y - h * .26, z - .15), "#ffffff")
            a._ojo = ""


def mejorar(a):
    adorable(a)
    anatomia(a)
    arm, bor, luz, cue = TEMA[a.biome]
    n = a.rarity + (a.biome - 1) * 0.6            # nivel de poder
    base = list(a.parts)
    cab, cue_p = mayor(a, "Head"), mayor(a, "Body")

    # ojos encendidos
    if n >= 6:
        for p in base:
            if p["ojo"] == "blanco":
                p["col"], p["neon"] = "#160f22", False
            elif p["ojo"] == "iris":
                p["col"], p["neon"] = luz, True

    # garras
    for g in ("LegFL", "LegFR", "LegBL", "LegBR"):
        ps = [p for p in base if p["g"] == g and p["kind"] == "box"]
        if not ps or a.id in ("Cangrejo", "Escorpion", "Escarabajo", "Aguila", "OsoPolar", "Golem", "Polilla"):
            continue
        pie = min(ps, key=lambda p: p["pos"][1] - p["size"][1] / 2)
        if pie["pos"][1] - pie["size"][1] / 2 > 0.4:
            continue
        w, h, l = pie["size"]
        k = min(1, w) * (0.75 + n * 0.05)
        for dx in (-0.32, 0, 0.32):
            a.b(g, (0.2 * k + .04, 0.24 * k + .04, 0.55 * k), (pie["pos"][0] + dx * w, 0.17 * k + .02, pie["pos"][2] - l / 2 - 0.16 * k), bor if a.biome != 6 else "#ffe3b0", (14, 0, 0))

    # corona-casco con gema
    if cab:
        w, h, l = cab["size"]
        x, y, z = cab["pos"]
        top, fr = y + h / 2, z - l / 2
        if n >= 3 and a.id not in ("Pulpo", "Quimera", "Esfinge", "Buitre", "Morsa", "Polilla", "Ciempies", "Ajolote", "Golem", "Elefante", "Leon", "Leviatan", "Pegaso", "Escarabajo", "Alien", "Caracol", "Camaleon", "Hamster", "Fenec", "Foca"):
            a.b("Head", (w * 1.06, .3, .5), (x, top + .02, fr + .22), arm).b("Head", (w * .4, .5, .45), (x, top + .22, fr + .12), bor)
            a.b("Head", (w * .2 + .1,) * 2 + (.3,), (x, top + .3, fr - .12), luz, (0, 0, 45), True)
        if n >= 5 and a.id not in SIN_CUERNOS:
            f = 0.55 + w * .16 + n * .035
            for dx, dy, dz, rz, s, c, ne in ((.12, -.12, .1, -65, 1, cue, False), (.62, .28, .16, -28, .82, cue, False), (.74, 1.0, .1, 8, .62, cue, False), (.6, 1.62, -.04, 24, .4, luz, True)):
                a.m("Head", (.5 * s * f, .95 * f * (.6 + s * .4), .5 * s * f), (abs(x) + w / 2 + dx * f, top + dy * f, z + dz + .1), c, (0, 0, rz), ne)

    if cue_p:
        w, h, l = cue_p["size"]
        x, y, z = cue_p["pos"]
        tilt = cue_p["rot"][0]
        # cresta de cristales en el lomo
        if n >= 3.5 and a.id not in SIN_LOMO:
            m = max(3, min(6, round(l / .9)))
            for i in range(m):
                t = i / (m - 1)
                hh = (.55 + n * .1) * (1 - abs(t - .35) * .9)
                a.b("Body", (.42, hh, .5), (x, y + h / 2 + hh * .36, z - l * .36 + t * l * .76), luz if i % 2 == 0 else arm, (24 + tilt, 45 if i % 2 == 0 else 0, 0), i % 2 == 0)
        # placas laterales con borde y gema
        if n >= 5 and a.id not in SIN_PLACA:
            pw = l * .42
            a.m("Body", (.26, h * .62, pw), (w / 2 + .1, y + h * .12, z - l * .1), arm, (tilt, 0, 0))
            a.m("Body", (.32, .24, pw + .16), (w / 2 + .11, y + h * .42, z - l * .1), bor, (tilt, 0, 0)).m("Body", (.32, .24, pw + .16), (w / 2 + .11, y - h * .18, z - l * .1), bor, (tilt, 0, 0))
            a.m("Body", (.2, .55, .55), (w / 2 + .24, y + h * .12, z - l * .1), luz, (45, 0, 0), True)

    # hombreras con púa
    if n >= 6 and "LegBL" in a.pivots and "LegFL" in a.pivots and a.id not in ("Escorpion", "Escarabajo", "Cangrejo", "Rana", "Conejo", "DragonCosmico", "Quimera", "Rinoceronte", "Ajolote", "Salamandra", "Tortuga", "Hidra"):
        px, py, pz = a.pivots["LegFL"]
        ps = max((p for p in base if p["g"] == "LegFL"), key=lambda p: p["size"][1])
        s = ps["size"][0]
        ex = max(abs(px) + s / 2, (cue_p["size"][0] / 2 if cue_p else 0))
        for g in ("LegFL",):
            a.m(g, (.5, s * 1.25, s * 1.5), (ex + .16, py + .25, pz), arm).m(g, (.56, .22, s * 1.6), (ex + .17, py + .25 - s * .55, pz), bor)
            a.m(g, (.34, .95, .34), (ex + .5, py + .65 + s * .3, pz), luz, (0, 45, -38), True)

    alto = max(p["pos"][1] + p["size"][1] / 2 for p in base)
    ancho = max(abs(p["pos"][0]) for p in base if p["g"] in ("Body", "Head"))
    cz = cue_p["pos"][2] if cue_p else 0
    # runas flotando alrededor
    if a.rarity >= 7 and a.id not in ("Cuervo",):
        m, r = (6, 10)[a.rarity - 7], max(3.2, ancho + 2.1)
        for i in range(m):
            t = math.radians(i * 360 / m)
            yy = alto * (.42 + .16 * (i % 2))
            a.b("Aura", (.42, 1.15, .42), (math.sin(t) * r, yy, cz + math.cos(t) * r), luz if i % 2 == 0 else bor, (0, i * 40, 14), i % 2 == 0)
        a.piv("Aura", (0, alto * .45, cz))
    # aro de poder de los divinos
    if a.rarity == 8 and a.id not in ("PavoReal", "Escarabajo"):
        cy, hz, r = alto * .66, cz + (cue_p["size"][2] * .2 if cue_p else 0), alto * .42
        for i in range(24):
            t = math.radians(i * 15)
            gr = i % 3 == 0
            a.b("Halo", (r * .27, .34, .3), (math.sin(t) * r, cy + math.cos(t) * r, hz), luz if i % 2 else bor, (0, 0, -i * 15), i % 2 == 1)
            if gr:
                a.b("Halo", (r * .13, r * .36, .26), (math.sin(t) * r * 1.2, cy + math.cos(t) * r * 1.2, hz), bor, (0, 0, -i * 15)).b("Halo", (r * .09, r * .16, .3), (math.sin(t) * r * 1.42, cy + math.cos(t) * r * 1.42, hz), luz, (0, 0, -i * 15 + 45), True)
        a.piv("Halo", (0, cy, hz))


for _a in dsl.ALL:
    mejorar(_a)
