#!/usr/bin/env python3
"""Generador de videos "head to head" (historial completo entre dos equipos) al ritmo de la música.

Uso:
  python3 h2h.py partidos/argentina_brasil.json                      # beat propio
  python3 h2h.py partidos/argentina_brasil.json --cancion tema.mp3 --inicio 42
  python3 h2h.py partidos/argentina_brasil.json --still 5,20,58      # fotogramas de prueba

Cada partido real cae como tarjeta en su columna (gana A / empate / gana B) justo en un beat.
"""
import argparse
import csv
import json
import math
import os
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

import banderas
import ritmo

AQUI = os.path.dirname(os.path.abspath(__file__))
W, H, FPS = 1080, 1920, 30
FD = "/usr/share/fonts/opentype/inter/"
_fcache = {}


def fuente(peso, size):
    k = (peso, size)
    if k not in _fcache:
        _fcache[k] = ImageFont.truetype(FD + f"Inter-{peso}.otf", size)
    return _fcache[k]


def hexrgb(h):
    h = h.lstrip("#")
    if len(h) == 3:
        h = "".join(c * 2 for c in h)
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


# ------------------------------------------------------------------ datos

TORNEOS = {
    "FIFA World Cup": "MUNDIAL",
    "FIFA World Cup qualification": "ELIMINATORIAS",
    "Copa América": "COPA AMÉRICA",
    "Friendly": "AMISTOSO",
    "Confederations Cup": "CONFEDERACIONES",
    "UEFA Euro": "EUROCOPA",
    "UEFA Euro qualification": "CLASIF. EURO",
    "UEFA Nations League": "NATIONS LEAGUE",
    "CONCACAF Nations League": "NATIONS LEAGUE",
    "Gold Cup": "COPA ORO",
    "Olympic Games": "JJOO",
    "Superclásico de las Américas": "SUPERCLÁSICO",
    "Pan American Championship": "PANAMERICANO",
}


def cargar_partidos(cfg):
    a, b = cfg["a"]["nombre_datos"], cfg["b"]["nombre_datos"]
    out = []
    if cfg["fuente"] == "selecciones":
        with open(os.path.join(AQUI, "datos", "selecciones.csv"), newline="") as f:
            for r in csv.DictReader(f):
                if {r["home_team"], r["away_team"]} != {a, b}:
                    continue
                if r["home_score"] in ("NA", ""):
                    continue
                t = r["tournament"]
                etiqueta = TORNEOS.get(t, t.upper()[:16])
                out.append(dict(fecha=r["date"], local=r["home_team"], visita=r["away_team"],
                                gl=int(r["home_score"]), gv=int(r["away_score"]), torneo=etiqueta))
    elif cfg["fuente"] == "laliga":
        with open(os.path.join(AQUI, "datos", "laliga.csv"), newline="") as f:
            for r in csv.DictReader(f):
                if {r["home"], r["visitor"]} != {a, b} or r["tier"] != "1":
                    continue
                out.append(dict(fecha=r["Date"], local=r["home"], visita=r["visitor"],
                                gl=int(r["hgoal"]), gv=int(r["vgoal"]), torneo="LIGA"))
    else:
        sys.exit("fuente desconocida: " + cfg["fuente"])
    # partidos extra a mano (p. ej. los más recientes que aún no están en el CSV)
    out += cfg.get("extra", [])
    out.sort(key=lambda m: m["fecha"])
    if cfg.get("desde"):
        out = [m for m in out if m["fecha"] >= cfg["desde"]]
    for m in out:
        ga = m["gl"] if m["local"] == a else m["gv"]
        gb = m["gv"] if m["local"] == a else m["gl"]
        m["ga"], m["gb"] = ga, gb
        m["col"] = 0 if ga > gb else (1 if ga == gb else 2)
    return out


# ------------------------------------------------------------------ geometría

MX, GAP = 26, 16
CW = (W - 2 * MX - 2 * GAP) / 3
COLX = [MX + i * (CW + GAP) for i in range(3)]
BOX_Y, BOX_H = 330, 300
CARD_TOP, CARD_H, STRIDE = 680, 108, 122
HIT_Y = 668
FADE_A, FADE_B = 1430, 1720
ORO = (255, 207, 64)
ROJO = (255, 74, 61)


def ease_out(x):
    x = min(max(x, 0.0), 1.0)
    return 1 - (1 - x) ** 3


def ease_back(x):
    x = min(max(x, 0.0), 1.0)
    c = 1.9
    return 1 + (c + 1) * (x - 1) ** 3 + c * (x - 1) ** 2


def rrect(size, r, fill, borde=None, ancho=0, ss=2):
    w, h = size
    im = Image.new("RGBA", (w * ss, h * ss), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([0, 0, w * ss - 1, h * ss - 1], r * ss, fill=fill,
                        outline=borde, width=ancho * ss)
    return im.resize((w, h), Image.LANCZOS)


def glow(im, radio, color, fuerza=1.0):
    a = im.split()[3].filter(ImageFilter.GaussianBlur(radio))
    a = a.point(lambda v: min(255, int(v * fuerza)))
    g = Image.new("RGBA", im.size, color + (0,))
    g.putalpha(a)
    return g


class Video:
    def __init__(self, cfg, partidos, drops, t_final, dur):
        self.cfg, self.p, self.drops, self.t_final, self.dur = cfg, partidos, drops, t_final, dur
        A, B = cfg["a"], cfg["b"]
        self.colA, self.colB = hexrgb(A["color"]), hexrgb(B["color"])
        self.colcol = [self.colA, ROJO, self.colB]
        self.porcol = [[], [], []]
        for i, m in enumerate(partidos):
            self.porcol[m["col"]].append(i)
        self.iconos_card = {A["nombre_datos"]: banderas.icono(A, 70, 62),
                            B["nombre_datos"]: banderas.icono(B, 70, 62)}
        self.icono_box = [banderas.icono(A, 140, 112), None, banderas.icono(B, 140, 112)]
        self.bg = self._fondo()
        self.cards = [self._card(m) for m in partidos]
        self.card_glow = [glow(c, 10, self.colcol[m["col"]], 2.5) for c, m in zip(self.cards, partidos)]
        self.boxes = [self._box(i, False) for i in range(3)]
        self.boxes_lider = [self._box(i, True) for i in range(3)]
        self.corona = self._corona(74)
        self.goles = (sum(m["ga"] for m in partidos), sum(m["gb"] for m in partidos))
        self._fade_cache = {}
        # velocidad: dos partidos seguidos en la misma columna quedan justo separados
        ts = [d[0] for d in drops]
        paso = float(np.median(np.diff(ts))) if len(ts) > 1 else 0.5
        self.vel = (CARD_H + 18) / paso

    # ---------- piezas estáticas
    def _fondo(self):
        y = np.linspace(0, 1, H)[:, None]
        x = np.linspace(0, 1, W)[None, :]
        base = np.array([14, 15, 22], float)
        img = np.ones((H, W, 3)) * base
        # resplandor superior rojo (como el título del original) y de los colores de cada equipo
        def blob(cx, cy, rx, ry, col, k):
            g = np.exp(-(((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2))
            return g[..., None] * (np.array(col, float) - base) * k
        img += blob(0.5, -0.02, 0.7, 0.12, (150, 30, 25), 0.75)
        img += blob(0.0, 0.45, 0.35, 0.35, self.colA, 0.10)
        img += blob(1.0, 0.45, 0.35, 0.35, self.colB, 0.10)
        img *= (1 - 0.35 * y ** 2)[..., None]
        im = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).convert("RGBA")
        # líneas verticales sutiles de columna
        ov = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        d = ImageDraw.Draw(ov)
        for i in range(3):
            d.rounded_rectangle([COLX[i], CARD_TOP - 14, COLX[i] + CW, H + 40], 24,
                                fill=(255, 255, 255, 6), outline=(255, 255, 255, 18), width=2)
        im.alpha_composite(ov)
        return im

    def _card(self, m):
        w, h = int(CW), CARD_H
        col = self.colcol[m["col"]]
        im = rrect((w, h), 20, (22, 24, 33, 245), col + (210,), 3)
        d = ImageDraw.Draw(im)
        año = m["fecha"][:4]
        d.text((w / 2, 27), f"{año} · {m['torneo']}", font=fuente("Bold", 21 if len(m['torneo']) < 14 else 18),
               fill=(196, 200, 214), anchor="mm")
        il, iv = self.iconos_card[m["local"]], self.iconos_card[m["visita"]]
        cy = 70
        im.alpha_composite(il, (22, int(cy - il.height / 2)))
        im.alpha_composite(iv, (w - 22 - iv.width, int(cy - iv.height / 2)))
        d.text((w / 2, cy), f"{m['gl']}-{m['gv']}", font=fuente("Black", 44), fill="white", anchor="mm")
        return im

    def _box(self, i, lider):
        w, h = int(CW), BOX_H
        col = ORO if lider else self.colcol[i]
        im = rrect((w, h), 28, (24, 26, 36, 240), col + (255,), 6 if lider else 4)
        if lider:
            g = glow(im, 18, ORO, 1.6)
            base = Image.new("RGBA", (w + 60, h + 60), (0, 0, 0, 0))
            base.alpha_composite(g.resize((w, h)), (30, 30))
            g2 = base.filter(ImageFilter.GaussianBlur(14))
            g2.alpha_composite(im, (30, 30))
            im = g2
            off = 30
        else:
            off = 0
            base = Image.new("RGBA", (w + 60, h + 60), (0, 0, 0, 0))
            base.alpha_composite(im, (30, 30))
            im = base
            off = 30
        d = ImageDraw.Draw(im)
        cx = off + w / 2
        if i == 1:
            # signo "=" rojo
            for k in (-1, 1):
                d.rounded_rectangle([cx - 46, off + 82 + k * 17 - 9, cx + 46, off + 82 + k * 17 + 9], 6, fill=ROJO)
            label = "EMPATES"
        else:
            ic = self.icono_box[i]
            im.alpha_composite(ic, (int(cx - ic.width / 2), int(off + 82 - ic.height / 2)))
            label = f"GANA {self.cfg['a' if i == 0 else 'b']['nombre']}"
        f = fuente("ExtraBold", 25 if len(label) < 16 else 21)
        d.text((cx, off + 158), label, font=f, fill=(225, 228, 238), anchor="mm")
        return im

    def _corona(self, s):
        S = s * 4
        im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        pts = [(0.06, 0.82), (0.06, 0.3), (0.3, 0.55), (0.5, 0.12), (0.7, 0.55), (0.94, 0.3), (0.94, 0.82)]
        d.polygon([(x * S, y * S) for x, y in pts], fill=ORO + (255,))
        d.rectangle([0.06 * S, 0.74 * S, 0.94 * S, 0.9 * S], fill=(230, 170, 30, 255))
        for x, y in [(0.06, 0.3), (0.5, 0.12), (0.94, 0.3)]:
            r = 0.07 * S
            d.ellipse([x * S - r, y * S - r, x * S + r, y * S + r], fill=(255, 240, 160, 255))
        im = im.resize((s, s), Image.LANCZOS)
        pad = 20
        big = Image.new("RGBA", (s + 2 * pad, s + 2 * pad), (0, 0, 0, 0))
        big.alpha_composite(im, (pad, pad))
        g = glow(big, 8, ORO, 1.5)
        g.alpha_composite(big)
        return g

    def _faded(self, idx, a):
        q = int(round(a * 12))
        k = (idx, q)
        if k not in self._fade_cache:
            im = self.cards[idx].copy()
            al = im.split()[3].point(lambda v: int(v * q / 12))
            im.putalpha(al)
            self._fade_cache[k] = im
        return self._fade_cache[k]

    # ---------- fotograma
    def frame(self, t):
        im = self.bg.copy()
        d = ImageDraw.Draw(im)
        cfg = self.cfg
        intro = 1.0  # todo visible desde el fotograma 0 (miniatura y vista previa)

        # título
        ty = 150 - (1 - intro) * 40
        d.text((W / 2, ty), cfg["titulo"], font=fuente("Black", cfg.get("titulo_size", 74)), fill="white",
               anchor="mm", stroke_width=3, stroke_fill=(0, 0, 0))
        d.text((W / 2, ty + 72), cfg["subtitulo"], font=fuente("ExtraBold", 38), fill=ROJO,
               anchor="mm", stroke_width=2, stroke_fill=(40, 0, 0))

        # contadores
        cuenta, ultimo = [0, 0, 0], [-9, -9, -9]
        for (td, c) in self.drops:
            if td <= t:
                cuenta[c] += 1
                ultimo[c] = td
        lider = None
        if cuenta[0] != cuenta[2]:
            lider = 0 if cuenta[0] > cuenta[2] else 2

        # barra de progreso por año
        hechos = sum(cuenta)
        if self.p:
            frac = hechos / len(self.p)
            y0 = 256
            d.rounded_rectangle([140, y0, W - 140, y0 + 10], 5, fill=(255, 255, 255, 30))
            if frac > 0:
                d.rounded_rectangle([140, y0, 140 + (W - 280) * frac, y0 + 10], 5, fill=ROJO)
            año = self.p[max(0, hechos - 1)]["fecha"][:4] if hechos else self.p[0]["fecha"][:4]
            d.text((W / 2, y0 + 34), f"{año}  ·  {hechos}/{len(self.p)} PARTIDOS",
                   font=fuente("Bold", 24), fill=(200, 204, 216), anchor="mm")

        for i in range(3):
            sc = 1.0
            box = self.boxes_lider[i] if lider == i else self.boxes[i]
            x, y = COLX[i] - 30, BOX_Y - 30 + 18
            if sc < 0.999:
                bw, bh = box.size
                b2 = box.resize((max(1, int(bw * sc)), max(1, int(bh * sc))))
                im.alpha_composite(b2, (int(x + bw * (1 - sc) / 2), int(y + bh * (1 - sc) / 2)))
            else:
                im.alpha_composite(box, (int(x), int(y)))
            # número con rebote
            k = t - ultimo[i]
            bump = 1 + 0.38 * math.exp(-k * 9) if k >= 0 else 1
            size = int(104 * bump * sc) if sc > 0.05 else 0
            if size > 4:
                col = ORO if lider == i else (255, 255, 255)
                d.text((COLX[i] + CW / 2, BOX_Y + 18 + 232), str(cuenta[i]), font=fuente("Black", size),
                       fill=col, anchor="mm", stroke_width=3, stroke_fill=(0, 0, 0))
        if lider is not None:
            cx = COLX[lider] + CW / 2
            bob = math.sin(t * 5) * 4
            im.alpha_composite(self.corona, (int(cx - self.corona.width / 2), int(BOX_Y + 18 - 66 - 20 + bob)))

        # tarjetas: línea de tiempo que sube; cada partido llega a la línea de golpe en su beat
        for c in range(3):
            x = COLX[c]
            # zona de golpe: línea y destello cuando entra un resultado
            k = t - ultimo[c]
            fl = math.exp(-k * 7) if k >= 0 else 0
            col = self.colcol[c]
            lin = Image.new("RGBA", (int(CW), 40), (0, 0, 0, 0))
            ld = ImageDraw.Draw(lin)
            ld.rounded_rectangle([10, 17, CW - 10, 23], 3, fill=col + (int(70 + 185 * fl),))
            if fl > 0.02:
                lin = Image.alpha_composite(glow(lin, 10, col, 3 * fl), lin)
            im.alpha_composite(lin, (int(x), HIT_Y - 20))
        for i, (td, c) in enumerate(self.drops):
            dt = td - t
            y = HIT_Y + dt * self.vel
            if y > H or dt < -0.2:
                continue
            x = COLX[c]
            if dt >= 0:
                im.alpha_composite(self.cards[i], (int(x), int(y)))
                continue
            # golpe: la tarjeta explota hacia arriba y se desvanece
            age = -dt
            e = ease_out(age / 0.2)
            card = self.cards[i]
            cw, ch = card.size
            sc = 1 + 0.25 * e
            c2 = card.resize((int(cw * sc), int(ch * sc)), Image.BILINEAR)
            g = glow(c2, 12, self.colcol[c], 3)
            g.alpha_composite(c2)
            g.putalpha(g.split()[3].point(lambda v: int(v * (1 - e))))
            im.alpha_composite(g, (int(x + cw * (1 - sc) / 2), int(HIT_Y + ch * (1 - sc) / 2 - 20 * e)))

        # cierre
        if t >= self.t_final:
            self._final(im, t - self.t_final, cuenta)
        return im.convert("RGB")

    def _final(self, im, k, cuenta):
        a = ease_out(k / 0.5)
        ov = Image.new("RGBA", (W, H), (8, 9, 14, int(228 * a)))
        ov_d = ImageDraw.Draw(ov)
        ov_d.rectangle([0, 0, W, BOX_Y + BOX_H + 40], fill=(0, 0, 0, 0))
        im.alpha_composite(ov)
        d = ImageDraw.Draw(im)
        s = ease_back(k / 0.6)
        if s <= 0.05:
            return
        A, B = self.cfg["a"], self.cfg["b"]
        cy = 1060
        if cuenta[0] != cuenta[2]:
            gan = A if cuenta[0] > cuenta[2] else B
            titulo = "GANA EL HISTORIAL"
            nombre = gan["nombre"]
            ic = banderas.icono(gan, int(240 * s), int(190 * s))
        else:
            titulo, nombre, ic = "HISTORIAL", "¡EMPATADOS!", None
        d.text((W / 2, cy - 250), titulo, font=fuente("Black", int(56 * s)), fill=ORO, anchor="mm",
               stroke_width=3, stroke_fill=(0, 0, 0))
        if ic is not None:
            im.alpha_composite(ic, (int(W / 2 - ic.width / 2), int(cy - ic.height / 2 - 20)))
            cr = self.corona
            im.alpha_composite(cr, (int(W / 2 - cr.width / 2), int(cy - ic.height / 2 - 20 - cr.height + 30)))
        d.text((W / 2, cy + 120), nombre, font=fuente("Black", int(84 * s)), fill="white", anchor="mm",
               stroke_width=4, stroke_fill=(0, 0, 0))
        d.text((W / 2, cy + 205), f"GOLES  {self.goles[0]} – {self.goles[1]}", font=fuente("ExtraBold", int(44 * s)),
               fill=(210, 214, 226), anchor="mm")
        if k > 0.9:
            b = ease_out((k - 0.9) / 0.4)
            d.text((W / 2, cy + 330), self.cfg.get("cierre", "¿QUÉ DUELO QUIERES VER? 👇").replace("👇", ""),
                   font=fuente("Black", 44), fill=(255, 255, 255, int(255 * b)), anchor="mm")
            d.text((W / 2, cy + 395), "SIGUE PARA MÁS", font=fuente("ExtraBold", 36), fill=ROJO + (int(255 * b),),
                   anchor="mm")


# ------------------------------------------------------------------ main

def programar(n, beats, por_tiempo, t_inicio):
    """Asigna cada partido a un beat (o subdivisión) a partir de t_inicio."""
    beats = np.asarray(beats, float)
    if por_tiempo == 2:
        mids = (beats[:-1] + beats[1:]) / 2
        grid = np.sort(np.concatenate([beats, mids]))
    elif por_tiempo == 0.5:
        grid = beats[::2]
    else:
        grid = beats
    grid = grid[grid >= t_inicio - 1e-6]
    if len(grid) < n:
        sys.exit(f"La canción no tiene beats suficientes: {len(grid)} para {n} partidos. "
                 "Usa --inicio antes o por_tiempo 2.")
    return list(grid[:n])


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("config")
    ap.add_argument("--cancion", help="archivo de audio (mp3/m4a/wav) para sincronizar al ritmo")
    ap.add_argument("--inicio", type=float, default=0.0, help="segundo de la canción donde empieza el video")
    ap.add_argument("--bpm", type=float, help="forzar BPM (sin canción) o BPM aproximado (con canción)")
    ap.add_argument("--por-tiempo", type=float, help="tarjetas por beat: 0.5, 1 o 2")
    ap.add_argument("--sin-pops", action="store_true", help="no añadir el sonido de cada tarjeta")
    ap.add_argument("--still", help="segundos separados por coma: guarda fotogramas de prueba")
    ap.add_argument("--salida")
    args = ap.parse_args()

    cfg = json.load(open(args.config))
    partidos = cargar_partidos(cfg)
    n = len(partidos)
    print(f"{n} partidos  ({partidos[0]['fecha']} → {partidos[-1]['fecha']})")
    por_tiempo = args.por_tiempo or cfg.get("por_tiempo", 1)
    t_inicio = 1.6

    if args.cancion:
        bpm, beats = ritmo.detectar_beats(args.cancion, args.inicio, dur=200, bpm_aprox=args.bpm)
        print(f"canción: {bpm:.1f} BPM detectados, {len(beats)} beats")
    else:
        bpm = args.bpm or cfg.get("bpm", 124)
        per = 60 / bpm
        beats = np.arange(0, 400) * per
    tiempos = programar(n, beats, por_tiempo, t_inicio)
    per = float(np.median(np.diff(beats)))
    t_final = tiempos[-1] + 2 * per
    dur = t_final + 4.2
    drops = [(t, m["col"]) for t, m in zip(tiempos, partidos)]

    v = Video(cfg, partidos, drops, t_final, dur)
    nombre = os.path.splitext(os.path.basename(args.config))[0]
    if args.still:
        os.makedirs(os.path.join(AQUI, "out", "stills"), exist_ok=True)
        for s in args.still.split(","):
            p = os.path.join(AQUI, "out", "stills", f"{nombre}_{float(s):05.1f}.png")
            v.frame(float(s)).save(p)
            print(p)
        return

    os.makedirs(os.path.join(AQUI, "out"), exist_ok=True)
    salida = args.salida or os.path.join(AQUI, "entrega", nombre + ".mp4")
    os.makedirs(os.path.dirname(os.path.abspath(salida)), exist_ok=True)
    wav = os.path.join(AQUI, "out", nombre + ".wav")
    if args.cancion:
        pops = ritmo.sintetizar(dur, [b for b in beats if b < dur], drops, beat_propio=False,
                                final=t_final) if not args.sin_pops else np.zeros(int(dur * ritmo.SR), np.float32)
        ritmo.guardar_wav(wav, pops * 0.45)
    else:
        ritmo.guardar_wav(wav, ritmo.sintetizar(dur, beats, drops, beat_propio=True, final=t_final))

    mudo = os.path.join(AQUI, "out", nombre + "_mudo.mp4")
    nf = int(dur * FPS)
    enc = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24",
                            "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-", "-c:v", "libx264",
                            "-preset", "medium", "-crf", "18", "-pix_fmt", "yuv420p", "-vf", "setsar=1", mudo],
                           stdin=subprocess.PIPE)
    for f in range(nf):
        enc.stdin.write(v.frame(f / FPS).tobytes())
        if f % 150 == 0:
            print(f"  fotograma {f}/{nf}", flush=True)
    enc.stdin.close()
    enc.wait()

    if args.cancion:
        filt = (f"[1:a]atrim=start={args.inicio}:duration={dur},asetpts=PTS-STARTPTS,"
                f"afade=t=out:st={dur - 1.5}:d=1.5[s];[2:a]volume=1[p];"
                f"[s][p]amix=inputs=2:normalize=0,loudnorm=I=-14:TP=-1.5[a]")
        cmd = ["ffmpeg", "-v", "error", "-y", "-i", mudo, "-i", args.cancion, "-i", wav,
               "-filter_complex", filt, "-map", "0:v", "-map", "[a]"]
    else:
        cmd = ["ffmpeg", "-v", "error", "-y", "-i", mudo, "-i", wav, "-map", "0:v", "-map", "1:a", "-af", "loudnorm=I=-14:TP=-1.5"]
    cmd += ["-c:v", "copy", "-c:a", "aac", "-b:a", "192k", "-shortest", "-movflags", "+faststart", salida]
    subprocess.run(cmd, check=True)
    print("listo:", salida, f"({dur:.1f} s)")


if __name__ == "__main__":
    main()
