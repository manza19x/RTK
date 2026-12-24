"""Vuelca los 64 animales a pagina/animales.js:  python3 exportar_web.py"""
import json, os
import biomas_1_4, biomas_5_8  # noqa: F401
import dsl
import poderes  # noqa: F401  (debe ir después de los biomas)
ids = [a.id for a in dsl.ALL]
assert len(set(ids)) == 64, len(set(ids))
for b in range(1, 9):
    assert sorted(a.rarity for a in dsl.ALL if a.biome == b) == list(range(1, 9)), b
filas = []
for a in dsl.ALL:
    for g in {p["g"] for p in a.parts} - {"Body"} - set(a.pivots):
        print("aviso: sin pivote", a.id, g)
    r = lambda t: [round(v, 3) for v in t]
    filas.append(json.dumps(dict(id=a.id, n=a.name, b=a.biome, r=a.rarity, s=a.style, v=a.speed, e=dsl.ESCALA[a.biome], piv=a.pivots,
        p=[[p["g"], r(p["size"]), r(p["pos"]), p["col"], r(p["rot"]), int(p["neon"]), int(p["kind"] == "stud")] for p in a.parts]),
        separators=(",", ":"), ensure_ascii=False))
ruta = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "pagina", "animales.js")
open(ruta, "w").write("const ANIMALES=[\n" + ",\n".join(filas) + "\n]")
print(len(filas), "animales")
