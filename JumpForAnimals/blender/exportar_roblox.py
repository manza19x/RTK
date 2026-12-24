"""Genera export/animales.rbxmx: los 64 animales como Parts nativos de Roblox, con superficies Studs.
    python3 exportar_roblox.py
En Studio: clic derecho en Workspace > Insert from File... > animales.rbxmx"""
import math, os
from xml.sax.saxutils import escape
import biomas_1_4, biomas_5_8  # noqa: F401
import dsl
import poderes  # noqa: F401
RAR = ["Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Secret", "Divine"]
MULT = [1, 1.6, 2.5, 4, 6.5, 10, 16, 25]
PESO = [50, 25, 13, 7, 3.2, 1.3, .4, .1]
BIO = ["Pradera", "Jungla", "Desierto", "Glaciar", "Cielo", "Volcan", "Espacio", "DimensionSecreta"]
n = [0]


def item(cls, props, hijos=""):
    n[0] += 1
    return f'<Item class="{cls}" referent="R{n[0]}"><Properties>{props}</Properties>{hijos}</Item>\n'


def s(nombre, v):
    return f'<string name="{nombre}">{escape(str(v))}</string>'


def f(v):
    return f"{v:.5g}"


def rot(rx, ry, rz):
    a, b, c = (math.radians(v) for v in (rx, ry, rz))
    ca, sa, cb, sb, cc, sc = math.cos(a), math.sin(a), math.cos(b), math.sin(b), math.cos(c), math.sin(c)
    # CFrame.Angles(rx, ry, rz) = Rx * Ry * Rz
    return [[cb * cc, -cb * sc, sb], [ca * sc + sa * sb * cc, ca * cc - sa * sb * sc, -sa * cb], [sa * sc - ca * sb * cc, sa * cc + ca * sb * sc, ca * cb]]


def parte(p, e, o):
    R, sz = rot(*p["rot"]), list(p["size"])
    stud = p["kind"] == "stud"
    if stud:  # el eje de un cilindro de Roblox es X: se gira 90 grados sobre Z
        R = [[r[1], -r[0], r[2]] for r in R]
        sz = [sz[1], sz[0], sz[2]]
    col = p["col"].lstrip("#")
    col = "".join(c * 2 for c in col) if len(col) == 3 else col
    pos = [p["pos"][i] * e + o[i] for i in range(3)]
    grande = not stud and not p["neon"] and min(sz) * e >= .3
    sup = 3 if grande else 0
    caras = "".join(f'<token name="{c}Surface">{sup}</token>' for c in ("Top", "Front", "Back", "Left", "Right", "Bottom"))
    cf = "".join(f"<{k}>{f(v)}</{k}>" for k, v in zip("X Y Z R00 R01 R02 R10 R11 R12 R20 R21 R22".split(), pos + R[0] + R[1] + R[2]))
    sx = "".join(f"<{k}>{f(max(.05, v * e))}</{k}>" for k, v in zip("XYZ", sz))
    nombre = {"blanco": "Ojo", "iris": "Iris", "brillo": "Destello"}.get(p.get("ojo")) or ("Stud" if stud else "Brillo" if p["neon"] else "Pieza")
    return item("Part", s("Name", nombre) + '<bool name="Anchored">true</bool><bool name="CanCollide">false</bool><bool name="CanTouch">false</bool>'
                f'<bool name="CastShadow">{"false" if stud or p["neon"] or min(p["size"]) * e < .5 else "true"}</bool><CoordinateFrame name="CFrame">{cf}</CoordinateFrame>'
                f'<Color3uint8 name="Color3uint8">{0xFF000000 | int(col, 16)}</Color3uint8><token name="Material">{288 if p["neon"] else 256}</token>'
                f'<token name="shape">{2 if stud else 1}</token>{caras}<Vector3 name="size">{sx}</Vector3>')


def main():
    z, filas = 0, []
    for b in range(1, 9):
        e, x, modelos = dsl.ESCALA[b], 0, ""
        paso = 17 * e
        z += paso * .75
        for a in sorted((a for a in dsl.ALL if a.biome == b), key=lambda a: a.rarity):
            o = (x, 0, z)
            x += paso
            grupos = {}
            for p in a.parts:
                grupos.setdefault(p["g"], []).append(p)
            hijos = ""
            for g, ps in grupos.items():
                pv = [a.pivots.get(g, (0, 0, 0))[i] * e + o[i] for i in range(3)]
                v = "".join(f"<{k}>{f(q)}</{k}>" for k, q in zip("XYZ", pv))
                hijos += item("Model", s("Name", g), item("Vector3Value", s("Name", "Pivote") + f'<Vector3 name="Value">{v}</Vector3>') + "".join(parte(p, e, o) for p in ps))
            r = a.rarity - 1
            datos = item("StringValue", s("Name", "Nombre") + s("Value", a.name)) + item("StringValue", s("Name", "Rareza") + s("Value", RAR[r])) + item("StringValue", s("Name", "Animacion") + s("Value", a.style))
            datos += item("NumberValue", s("Name", "IngresosPorSegundo") + f'<double name="Value">{30 ** (b - 1) * MULT[r]}</double>') + item("NumberValue", s("Name", "Probabilidad") + f'<double name="Value">{PESO[r]}</double>')
            datos += item("Vector3Value", s("Name", "Origen") + f'<Vector3 name="Value"><X>{f(o[0])}</X><Y>0</Y><Z>{f(o[2])}</Z></Vector3>')
            modelos += item("Model", s("Name", a.id), item("Folder", s("Name", "Datos"), datos) + hijos)
        z += paso * .75
        filas.append(item("Folder", s("Name", f"{b}_{BIO[b - 1]}"), modelos))
    xml = '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" version="4">\n' + item("Folder", s("Name", "Animales"), "".join(filas)) + "</roblox>\n"
    ruta = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "export", "animales.rbxmx")
    os.makedirs(os.path.dirname(ruta), exist_ok=True)
    open(ruta, "w").write(xml)
    # catálogo que usa el juego
    luau = ["-- GENERADO por blender/exportar_roblox.py. No editar a mano: cambia los .py y vuelve a ejecutar.", "--!strict", "return {"]
    for a in sorted(dsl.ALL, key=lambda a: (a.biome, a.rarity)):
        luau.append(f'\t{{ id = "{a.id}", nombre = "{a.name}", bioma = {a.biome}, rareza = {a.rarity}, estilo = "{a.style}", ritmo = {a.speed} }},')
    luau.append("}")
    open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "src", "shared", "Animals.luau"), "w").write("\n".join(luau) + "\n")
    print(xml.count('class="Part"'), "parts,", round(len(xml) / 1e6, 1), "MB")


main()
