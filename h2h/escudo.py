#!/usr/bin/env python3
"""Quita el fondo blanco de un escudo y lo guarda en escudos/<CODIGO>.png
Uso: python3 escudo.py imagen.jpg CODIGO [umbral] [erosion]"""
import sys, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

src = Image.open(sys.argv[1]).convert("RGB")
code = sys.argv[2]
th = int(sys.argv[3]) if len(sys.argv) > 3 else 40
erosion = int(sys.argv[4]) if len(sys.argv) > 4 else 0  # px a recortar del borde (sombras)
w, h = src.size
m = src.copy()
semillas = [(x, y) for x in (1, w // 4, w // 2, 3 * w // 4, w - 2) for y in (1, h - 2)] + \
           [(x, y) for x in (1, w - 2) for y in (h // 4, h // 2, 3 * h // 4)]
for p in semillas:
    if sum(m.getpixel(p)) > 650:
        ImageDraw.floodfill(m, p, (255, 0, 255), thresh=th)
a = np.array(m)
fondo = (a[..., 0] == 255) & (a[..., 1] == 0) & (a[..., 2] == 255)
alpha = Image.fromarray(np.where(fondo, 0, 255).astype(np.uint8))
for _ in range(erosion):
    alpha = alpha.filter(ImageFilter.MinFilter(3))
alpha = alpha.filter(ImageFilter.GaussianBlur(0.8))
out = src.convert("RGBA")
out.putalpha(alpha)
out = out.crop(out.getbbox())
ruta = os.path.join(os.path.dirname(os.path.abspath(__file__)), "escudos", code + ".png")
out.save(ruta)
print(ruta, out.size)
