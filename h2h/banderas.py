"""Banderas dibujadas (de dominio público) y escudos.

Para clubes: si existe escudos/<CODIGO>.png se usa esa imagen (pon tú el escudo oficial);
si no, se dibuja un escudo genérico con los colores y las iniciales del club.
"""
import os
from PIL import Image, ImageDraw, ImageFont

AQUI = os.path.dirname(os.path.abspath(__file__))
FUENTE = "/usr/share/fonts/opentype/inter/Inter-Black.otf"
SS = 4  # supersampling


def _sol(d, cx, cy, r, col="#F6B40E"):
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=col)


def _h(d, w, h, cols):
    n = len(cols)
    for i, c in enumerate(cols):
        d.rectangle([0, h * i / n, w, h * (i + 1) / n], fill=c)


def _v(d, w, h, cols):
    n = len(cols)
    for i, c in enumerate(cols):
        d.rectangle([w * i / n, 0, w * (i + 1) / n, h], fill=c)


def _dibujar(code, w, h):
    im = Image.new("RGB", (w, h), "white")
    d = ImageDraw.Draw(im)
    if code == "ARG":
        _h(d, w, h, ["#74ACDF", "#FFFFFF", "#74ACDF"])
        _sol(d, w / 2, h / 2, h * 0.12)
    elif code == "BRA":
        d.rectangle([0, 0, w, h], fill="#009C3B")
        m = h * 0.09
        d.polygon([(w / 2, m), (w - m * 1.2, h / 2), (w / 2, h - m), (m * 1.2, h / 2)], fill="#FFDF00")
        r = h * 0.24
        d.ellipse([w / 2 - r, h / 2 - r, w / 2 + r, h / 2 + r], fill="#002776")
    elif code == "ESP":
        d.rectangle([0, 0, w, h], fill="#AA151B")
        d.rectangle([0, h / 4, w, h * 3 / 4], fill="#F1BF00")
    elif code == "POR":
        d.rectangle([0, 0, w, h], fill="#FF0000")
        d.rectangle([0, 0, w * 0.4, h], fill="#006600")
        _sol(d, w * 0.4, h / 2, h * 0.2, "#FFCC00")
    elif code == "FRA":
        _v(d, w, h, ["#0055A4", "#FFFFFF", "#EF4135"])
    elif code == "ITA":
        _v(d, w, h, ["#009246", "#FFFFFF", "#CE2B37"])
    elif code == "MEX":
        _v(d, w, h, ["#006847", "#FFFFFF", "#CE1126"])
        _sol(d, w / 2, h / 2, h * 0.13, "#8C5A2B")
    elif code == "GER":
        _h(d, w, h, ["#000000", "#DD0000", "#FFCE00"])
    elif code == "NED":
        _h(d, w, h, ["#AE1C28", "#FFFFFF", "#21468B"])
    elif code == "COL":
        d.rectangle([0, 0, w, h], fill="#CE1126")
        d.rectangle([0, 0, w, h * 0.75], fill="#003893")
        d.rectangle([0, 0, w, h * 0.5], fill="#FCD116")
    elif code == "ENG":
        d.rectangle([0, 0, w, h], fill="white")
        t = h * 0.2
        d.rectangle([0, h / 2 - t / 2, w, h / 2 + t / 2], fill="#CE1124")
        d.rectangle([w / 2 - t / 2, 0, w / 2 + t / 2, h], fill="#CE1124")
    elif code == "URU":
        _h(d, w, h, ["#FFFFFF", "#0038A8"] * 4 + ["#FFFFFF"])
        d.rectangle([0, 0, w * 0.4, h * 5 / 9], fill="white")
        _sol(d, w * 0.2, h * 2.5 / 9, h * 0.17, "#FCD116")
    elif code == "CHI":
        d.rectangle([0, 0, w, h], fill="#D52B1E")
        d.rectangle([0, 0, w, h / 2], fill="white")
        d.rectangle([0, 0, h / 2, h / 2], fill="#0039A6")
        _sol(d, h / 4, h / 4, h * 0.08, "white")
    else:
        return None
    return im


def bandera(code, w, h, radio=None):
    im = _dibujar(code, w * SS, h * SS)
    if im is None:
        return None
    im = im.resize((w, h), Image.LANCZOS).convert("RGBA")
    r = radio if radio is not None else max(2, h // 7)
    m = Image.new("L", (w * SS, h * SS), 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, w * SS - 1, h * SS - 1], r * SS, fill=255)
    im.putalpha(m.resize((w, h), Image.LANCZOS))
    return im


def escudo_generico(code, colores, size):
    S = size * SS
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    pts = [(S * 0.12, S * 0.06), (S * 0.88, S * 0.06), (S * 0.88, S * 0.5),
           (S * 0.5, S * 0.96), (S * 0.12, S * 0.5)]
    d.polygon(pts, fill=colores[0])
    if len(colores) > 1:
        m = Image.new("L", (S, S), 0)
        ImageDraw.Draw(m).polygon(pts, fill=255)
        franja = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        fd = ImageDraw.Draw(franja)
        for k in range(1, 6, 2):
            fd.rectangle([S * (0.12 + 0.76 * k / 6), 0, S * (0.12 + 0.76 * (k + 1) / 6), S], fill=colores[1])
        im.paste(franja, (0, 0), Image.composite(franja, Image.new("RGBA", (S, S)), m))
    d.line(pts + [pts[0]], fill="white", width=int(S * 0.045), joint="curve")
    f = ImageFont.truetype(FUENTE, int(S * (0.3 if len(code) <= 3 else 0.24)))
    d.text((S / 2, S * 0.42), code, font=f, fill="white", anchor="mm",
           stroke_width=int(S * 0.025), stroke_fill="#000000")
    return im.resize((size, size), Image.LANCZOS)


def icono(equipo, w, h):
    """equipo: dict con 'codigo' y 'colores'. Devuelve imagen RGBA que cabe en w×h."""
    code = equipo["codigo"]
    ruta = os.path.join(AQUI, "escudos", code + ".png")
    if os.path.exists(ruta):
        im = Image.open(ruta).convert("RGBA")
        im.thumbnail((w, h), Image.LANCZOS)
        return im
    b = bandera(code, w, int(w * 2 / 3) if h >= w * 2 / 3 else h)
    if b is not None:
        if b.height > h:
            b = b.resize((int(h * 3 / 2), h), Image.LANCZOS)
        return b
    return escudo_generico(code, equipo.get("colores", ["#444", "#888"]), min(w, h))
