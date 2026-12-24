"""Relieve sombreado a partir de teselas Terrarium (AWS Open Data, Mapzen).
Uso: python -I tools/relief.py data/raw/tiles6 data/relief
Genera relief_z6.png (resolución completa) y relief_z5.png (mitad) + relief.json con el origen.
"""
import sys, os, json, math
import numpy as np
from PIL import Image

src, out = sys.argv[1], sys.argv[2]
Z = 6
names = [f for f in os.listdir(src) if f.endswith('.png')]
xs = sorted({int(f.split('_')[0]) for f in names}); ys = sorted({int(f.split('_')[1].split('.')[0]) for f in names})
x0, x1, y0, y1 = xs[0], xs[-1], ys[0], ys[-1]
W, H = (x1 - x0 + 1) * 256, (y1 - y0 + 1) * 256
elev = np.zeros((H, W), np.float32)
for x in range(x0, x1 + 1):
    for y in range(y0, y1 + 1):
        a = np.asarray(Image.open(os.path.join(src, f'{x}_{y}.png')).convert('RGB'), np.float32)
        elev[(y - y0) * 256:(y - y0 + 1) * 256, (x - x0) * 256:(x - x0 + 1) * 256] = a[..., 0] * 256 + a[..., 1] + a[..., 2] / 256 - 32768
# metros por píxel según la latitud de cada fila (Mercator)
n = 256 * 2 ** Z
rows = (np.arange(H) + y0 * 256 + 0.5) / n
lat = np.degrees(np.arctan(np.sinh(np.pi * (1 - 2 * rows))))
mpp = (156543.03392 * np.cos(np.radians(lat)) / 2 ** Z).astype(np.float32)[:, None]
e = np.maximum(elev, 0)
gy, gx = np.gradient(e)
VE = 4.2
dzdx = gx / mpp * VE; dzdy = gy / mpp * VE
slope = np.arctan(np.hypot(dzdx, dzdy))
aspect = np.arctan2(-dzdx, dzdy)
def shade(az, alt):
    az = math.radians(az); zen = math.radians(90 - alt)
    return np.clip(np.cos(zen) * np.cos(slope) + np.sin(zen) * np.sin(slope) * np.cos(az - aspect), 0, 1)
s = shade(315, 42) * 0.55 + shade(270, 50) * 0.25 + shade(0, 50) * 0.2
flat = shade(315, 42)[0, 0] if False else math.cos(math.radians(48))
g = 0.46 + (s - flat) * 1.35 + np.clip(e / 4500, 0, 1) * 0.10
g = np.clip(g, 0.12, 0.92)
img = (g * 255).astype(np.uint8)
os.makedirs(out, exist_ok=True)
Image.fromarray(img, 'L').save(os.path.join(out, 'relief_z6.png'), optimize=True)
Image.fromarray(img, 'L').resize((W // 2, H // 2), Image.LANCZOS).save(os.path.join(out, 'relief_z5.png'), optimize=True)
json.dump({'z': Z, 'x': x0 * 256, 'y': y0 * 256, 'w': W, 'h': H}, open(os.path.join(out, 'relief.json'), 'w'))
print('relieve', W, H, 'origen', x0 * 256, y0 * 256)
