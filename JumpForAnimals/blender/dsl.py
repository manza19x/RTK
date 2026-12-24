"""Mini-lenguaje para esculpir animales con cubos.

Coordenadas de Roblox: X derecha, Y arriba, el animal mira hacia -Z. Suelo en y=0.
Cada pieza pertenece a un grupo (Body, Head, Tail, LegFL, WingL...) que se anima por separado.
"""
ALL = []

# Cada zona es más grande que la anterior (multiplica el modelo entero)
ESCALA = {1: 1, 2: 1.1, 3: 1.2, 4: 1.3, 5: 1.6, 6: 2, 7: 2.5, 8: 3.2}


class Animal:
    _ojo = ""

    def __init__(self, id, name, biome, rarity, style, speed=1.0):
        self.id, self.name, self.biome, self.rarity = id, name, biome, rarity
        self.style, self.speed = style, speed
        self.parts, self.pivots = [], {}
        ALL.append(self)

    def b(self, g, size, pos, col, rot=(0, 0, 0), neon=False, kind="box"):
        """Un cubo (con bordes redondeados en Blender)."""
        self.parts.append(dict(ojo=self._ojo, g=g, size=tuple(size), pos=tuple(pos), col=col, rot=tuple(rot),
                               neon=neon, kind=kind))
        return self

    def m(self, g, size, pos, col, rot=(0, 0, 0), neon=False, kind="box"):
        """Pareja simétrica. Un grupo terminado en L se refleja en R."""
        x, y, z = pos
        rx, ry, rz = rot
        g2 = g[:-1] + "R" if g.endswith("L") else g
        # x negativo = lado izquierdo
        self.b(g, size, (-abs(x), y, z), col, (rx, ry, rz), neon, kind)
        self.b(g2, size, (abs(x), y, z), col, (rx, -ry, -rz), neon, kind)
        return self

    def st(self, g, x, y, z, nx, nz, col, sp=0.8, r=0.5):
        """Studs clásicos: rejilla nx × nz apoyada en la altura y."""
        for i in range(nx):
            for j in range(nz):
                self.b(g, (r, 0.16, r), (x + (i - (nx - 1) / 2) * sp, y + 0.08, z + (j - (nz - 1) / 2) * sp),
                       col, kind="stud")
        return self

    def eye(self, g, x, y, z, s=0.5, mood="n", iris="#15151c", white="#ffffff", lid=None):
        """Par de ojos sobre el plano frontal z. mood: n, angry, sleepy, happy."""
        w = s if mood != "happy" else s * 0.9
        self._ojo = "blanco"
        self.m(g, (w, s * 1.2, 0.12), (x, y, z - 0.03), white)
        self._ojo = "iris"
        self.m(g, (w * 0.58, s * 0.8, 0.12), (x - w * 0.1, y - s * 0.08, z - 0.09), iris)
        self._ojo = "brillo"
        self.m(g, (w * 0.22, s * 0.25, 0.08), (x - w * 0.02, y + s * 0.2, z - 0.15), "#ffffff")
        self._ojo = ""
        lid = lid or "#2a2230"
        if mood == "angry":
            self.m(g, (w * 1.35, s * 0.28, 0.24), (x, y + s * 0.62, z - 0.1), lid, (0, 0, -20))
        elif mood == "sleepy":
            self.m(g, (w * 1.15, s * 0.6, 0.26), (x, y + s * 0.42, z - 0.08), lid)
        elif mood == "happy":
            self.m(g, (w * 1.1, s * 0.2, 0.2), (x, y + s * 0.95, z - 0.08), lid, (0, 0, 12))
        return self

    def legs4(self, x, zf, zb, h, w, col, foot=None, fh=0.35, d=None):
        """Cuatro patas con pie; las medidas cambian por especie."""
        d = d or w
        for g, z in (("LegFL", zf), ("LegBL", zb)):
            self.m(g, (w, h, d), (x, h / 2, z), col)
            if foot:
                self.m(g, (w + 0.14, fh, d + 0.24), (x, fh / 2, z - 0.08), foot)
            self.piv(g, (-x, h, z))
            self.piv(g[:-1] + "R", (x, h, z))
        return self

    def legs2(self, x, z, h, w, col, foot=None, fsize=None):
        self.m("LegFL", (w, h, w), (x, h / 2, z), col)
        if foot:
            f = fsize or (w + 0.5, 0.3, w + 0.8)
            self.m("LegFL", f, (x, f[1] / 2, z - 0.25), foot)
        self.piv("LegFL", (-x, h, z)).piv("LegFR", (x, h, z))
        return self

    def piv(self, g, pos):
        self.pivots[g] = tuple(pos)
        return self
