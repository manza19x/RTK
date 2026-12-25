"""Sonido del short, todo sintetizado: ambiente, viento, latidos, golpes y música. python3 sonido.py salida.wav"""
import sys, wave
import numpy as np
SR, DUR = 44100, 44.2
N = int(SR * DUR); T_ = np.arange(N) / SR
rng = np.random.default_rng(12)
FX, MU = np.zeros((N + SR * 6, 2)), np.zeros((N + SR * 6, 2))
def pon(b, s, t, v=1, pan=0):
    i = int(t * SR); s = s[:max(0, len(b) - i)]
    b[i:i + len(s), 0] += s * v * min(1, 1 - pan); b[i:i + len(s), 1] += s * v * min(1, 1 + pan)
def filt(x, lo=0, hi=20000):
    F = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(F / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4), len(x))
rui = lambda d, lo, hi: filt(rng.standard_normal(int(d * SR)), lo, hi)
norm = lambda x: x / (np.abs(x).max() + 1e-9)
t_ = lambda d: np.arange(int(d * SR)) / SR
def curva(p): return np.interp(T_, [a for a, _ in p], [b for _, b in p])
# --- viento continuo: grave y agudo siguen la velocidad de cada toma
vg = curva([(0, .10), (4.5, .10), (4.55, .16), (8.4, .2), (8.5, .03), (15.9, .03), (16.1, .25), (17.3, .5), (19, .6), (20.9, .8), (21.9, 1), (22, .25), (23.3, .7), (26.9, .85), (26.95, .22), (28.6, .22), (28.65, .7), (30.3, .5), (32.7, .55), (32.78, .12), (34, .08), (36.4, .07), (37.7, .12), (38.2, .05), (44.2, .04)])
va = curva([(0, .03), (15.9, .02), (17.3, .3), (20.9, .6), (21.9, .95), (22, .1), (23.3, .5), (26.9, .7), (26.95, .05), (28.6, .05), (28.65, .5), (30.3, .3), (32.7, .4), (32.78, .05), (44.2, .02)])
for c in (0, 1):
    osc = 1 + .25 * np.sin(2 * np.pi * (1.1 + c * .2) * T_ + c) + .15 * np.sin(2 * np.pi * 3.3 * T_)
    giro = np.where((T_ > 23.3) & (T_ < 28.6), 1 + .55 * np.sin(2 * np.pi * 2.1 * T_ + c * 2), 1)
    FX[:N, c] += (norm(rui(DUR, 60, 420))[:N] * vg + norm(rui(DUR, 900, 5200))[:N] * va * .55) * osc * giro * .8
def whoosh(t0, d=.5, v=.6, lo=300, hi=5000, sube=.6):
    n = t_(d); k = n / d; m = np.where(k < sube, (k / sube) ** 2.2, ((1 - k) / (1 - sube)) ** 1.6)
    a, b = norm(rui(d, lo, hi * .35)), norm(rui(d, lo * 2, hi))
    s = (a * (1 - k) + b * k) * m
    pon(FX, s, t0 - d * sube, v, -.35); pon(FX, s, t0 - d * sube + .012, v * .8, .35)
def golpe(t0, v=1, f=42, d=1.6):
    n = t_(d); s = np.sin(2 * np.pi * np.cumsum(f + 95 * np.exp(-n * 16)) / SR) * np.exp(-n * 3.2) + norm(rui(d, 40, 900)) * np.exp(-n * 9) * .6
    pon(FX, np.tanh(s * 1.5), t0, v)
def latido(t0, v=.7):
    for q, a in ((0, 1), (.2, .7)):
        n = t_(.35); pon(FX, np.sin(2 * np.pi * np.cumsum(46 + 40 * np.exp(-n * 30)) / SR) * np.exp(-n * 13), t0 + q, v * a)
def metal(t0, v=.4, f=420, d=.8):
    n = t_(d); pon(FX, sum(np.sin(2 * np.pi * f * r * n) * np.exp(-n * (6 + 5 * i)) / (i + 1) for i, r in enumerate((1, 2.76, 5.4, 8.9))), t0, v)
def respira(t0, d=.9, v=.3, dentro=True):
    n = t_(d); k = n / d; pon(FX, norm(rui(d, 500 if dentro else 300, 2600 if dentro else 1500)) * np.sin(np.pi * k) ** 1.5, t0, v)
def sube(t0, d, v=.4):
    n = t_(d); k = n / d; pon(FX, (norm(rui(d, 400, 7000)) * k ** 3 * .6 + np.sin(2 * np.pi * np.cumsum(120 + 700 * k ** 2) / SR) * k ** 2 * .35), t0, v)
def bip(t0, f=1180, v=.12): n = t_(.09); pon(FX, np.sin(2 * np.pi * f * n) * np.minimum(1, n / .004) * np.minimum(1, (.09 - n) / .02), t0, v)
def publico(t0, d, v=.35):
    n = t_(d); s = np.zeros(len(n))
    for i in range(26):
        f = rng.uniform(170, 520); a = rng.uniform(0, 6); p = 2 * np.pi * np.cumsum(f * (1 + .05 * np.sin(2 * np.pi * rng.uniform(3, 7) * n + a))) / SR
        s += (np.sin(p) + .5 * np.sin(2 * p) + .35 * np.sin(3 * p)) * np.clip(np.sin(np.pi * np.clip((n - rng.uniform(0, d * .4)) / rng.uniform(.8, 1.8), 0, 1)), 0, 1)
    s = filt(norm(s), 350, 2600) * .6 + norm(rui(d, 700, 3800)) * .5 * (1 + .6 * np.sign(np.sin(2 * np.pi * 9 * n)))
    pon(FX, s * np.minimum(1, n / .25) * np.minimum(1, (d - n) / .8), t0, v)
# --- efectos por toma
golpe(.02, .9); latido(.55); latido(1.25); whoosh(1.7, .45, .55); golpe(1.72, .5, 50, 1)
whoosh(3.4, .3, .4); [latido(3.45 + i * .42, .95) for i in range(3)]; respira(3.5, .8, .35)
golpe(4.5, .45, 60); publico(4.5, 2.6, .34); whoosh(6.8, .6, .6); whoosh(8.4, .5, .45); golpe(8.42, .5, 34, 2.6)
[bip(8.8 + i * .42) for i in range(3)]
metal(10.12, .5, 150, 1.3); whoosh(10.5, .9, .35, 200, 2500); respira(10.3); respira(11.2, .9, .3, False); golpe(10.45, .3, 40)
golpe(12.36, .85, 60, .9); metal(12.37, .35, 260, .6)
for i in range(16): pon(FX, norm(rui(.03, 1500, 6000)) * np.exp(-t_(.03) * 90), 12.95 + i * .055, .09)
whoosh(13.85, .4, .4); respira(14.15, .9, .5); latido(14.2, .8); latido(14.75, .9); respira(14.98, .45, .4, False)
sube(14.3, 1.65, .55)
whoosh(16.02, .7, .9, 200, 6000, .35); golpe(16.06, .95); whoosh(17.3, .5, .7); golpe(17.32, .5, 38, 2)
whoosh(19, .45, .7); whoosh(20.9, .4, .6); sube(20.4, 1.52, .75)
golpe(21.95, 1.5, 30, 3); golpe(21.97, 1.0, 70, 1); pon(FX, norm(rui(2.2, 30, 300)) * np.exp(-t_(2.2) * 1.7), 21.95, .9)
for i in range(3): whoosh(22.1 + i * .16, .6, .5 - i * .1, 200, 4000, .2)
whoosh(23.3, .4, .7)
for i in range(9): whoosh(23.5 + i * .39, .34, .55, 250, 3800, .5)
for i in range(6): n = t_(.16); pon(FX, np.sign(np.sin(2 * np.pi * 760 * n)) * np.minimum(1, (.16 - n) / .03), 24.5 + i * .4, .055)
for i in range(4): respira(27.0 + i * .4, .36, .55, i % 2 == 0)
latido(27.05, .7); latido(27.65, .7); latido(28.2, .7)
sube(27.9, .7, .35); whoosh(28.7, .5, .6); golpe(29.4, .6, 48, 1.2); whoosh(30.3, .5, .4)
whoosh(32.2, .3, .35); metal(32.62, .3, 700, .3); whoosh(32.76, .5, .9, 150, 3500, .7); golpe(32.76, 1.1, 58, 1.1)
for i in range(7): pon(FX, norm(rui(.09, 200, 1800)) * np.exp(-t_(.09) * 40), 32.85 + i * .085, .35 - i * .04)
for i in range(12): pon(FX, norm(rui(.12, 150, 1100)) * np.exp(-t_(.12) * 26), 34.2 + i * .33 + rng.uniform(0, .08), .10)
sube(37.2, .95, .22); golpe(38.2, 1.1, 54, 1); pon(FX, norm(rui(1.6, 200, 2400)) * np.exp(-t_(1.6) * 3), 38.2, .5); golpe(38.36, .4, 80, .4)
pon(FX, norm(rui(1.3, 150, 1500)) * np.sin(np.pi * t_(1.3) / 1.3), 38.6, .16)
whoosh(39.7, .4, .4); publico(39.75, 3.6, .5); golpe(41.7, .75, 40, 2.4)
# --- música: pulso tenso en re menor que se abre a re mayor en el paracaídas
hz = lambda m: 440 * 2 ** ((m - 69) / 12)
def pad(ms, t0, d, v=.3, br=900):
    n = t_(d); s = np.zeros((len(n), 2))
    for i, m in enumerate(ms):
        for k, de in enumerate((-.06, .05)):
            p = 2 * np.pi * hz(m + de) * n + i
            s[:, k] += sum(np.sin(p * h) / h for h in range(1, 9)) / len(ms)
    e = np.minimum(1, n / .5) * np.minimum(1, (d - n) / .5)
    i = int(t0 * SR)
    for c in (0, 1): MU[i:i + len(n), c] += filt(s[:, c], 40, br) * e * v
def pulso(m, t0, d=.22, v=.3):
    n = t_(d); p = 2 * np.pi * hz(m) * n; pon(MU, np.tanh(1.6 * (np.sin(p) + .5 * np.sin(2 * p) + .25 * np.sin(3 * p))) * np.minimum(1, n / .004) * np.exp(-n * 9), t0, v)
def cuerda(m, t0, d, v=.2):
    n = t_(d); p = 2 * np.pi * np.cumsum(hz(m) * (1 + .004 * np.sin(2 * np.pi * 5.4 * n) * np.minimum(1, n * 2))) / SR
    s = filt(sum(np.sin(p * h) / h for h in range(1, 10)), 120, 3200) * np.minimum(1, n / .09) * np.minimum(1, (d - n) / .25); pon(MU, s, t0, v, -.2); pon(MU, s, t0 + .018, v * .7, .3)
def tambor(t0, v=.5, f=62): n = t_(.5); pon(MU, np.sin(2 * np.pi * np.cumsum(f + 60 * np.exp(-n * 28)) / SR) * np.exp(-n * 8) + norm(rui(.5, 80, 1200)) * np.exp(-n * 24) * .3, t0, v)
pad((38, 45, 50), 0, 4.6, .3, 500)
pad((43, 50, 55, 59), 4.5, 2.4, .32); pad((45, 52, 57, 61), 6.8, 1.8, .34, 1200); pad((38, 45, 53, 57), 8.4, 1.8, .34, 1000)
for i, m in enumerate((62, 67, 71, 74, 76, 78, 81)): cuerda(m, 4.6 + i * .52, .8, .13)
for i in range(22): pulso(38 if i % 4 else 26 + 12, 10.1 + i * .25, .2, .16 + i * .006)
pad((38, 44, 50), 10.1, 5.4, .26, 420)
AC = [(38, (50, 53, 57)), (34, (50, 53, 58)), (41, (48, 53, 57)), (36, (48, 52, 55))]
B = .25; t = 16.05; i = 0
while t < 26.85:                                  # caída: motor rítmico
    r, tr = AC[int((t - 16.05) // 2) % 4]; hueco = 21.93 < t < 22.75
    if not hueco:
        pulso(r + (12 if i % 4 == 2 else 0), t, .22, .42); pulso(tr[i % 3] + 12, t, .14, .15)
        if i % 4 == 0: tambor(t, .62)
        if i % 8 == 6: tambor(t, .45, 90)
        if i % 8 == 0: pad(tr, t, 2.1, .2, 1500)
    t += B; i += 1
for m, a, d in ((69, 17.4, 1.5), (74, 19.05, 1.7), (77, 20.9, .95), (81, 22.8, .6), (76, 23.4, 1.6), (77, 25.1, 1.6)): cuerda(m, a, d, .2)
pad((37, 44, 49), 26.9, 1.8, .3, 380)
pad((41, 48, 57, 60), 28.65, 1.8, .3, 1300); pad((43, 50, 58, 62), 30.35, 2.4, .32, 1300)
for i in range(14): pulso((41, 43)[i // 7], 28.7 + i * .28, .2, .22)
D = [((50, 57, 62, 66), 33.3), ((47, 54, 62, 66), 35.3), ((43, 50, 59, 62), 37.1)]
for tr, a in D: pad(tr, a, 2.3, .34, 1500)
for m, a, d in ((78, 33.7, 1.3), (81, 35, 1), (86, 36, 1.6)): cuerda(m, a, d, .15)
for tr, a, d in (((38, 50, 57, 62, 66), 38.25, 1.6), ((43, 50, 59, 62, 67), 39.7, 1.1), ((45, 52, 57, 61, 64), 40.7, 1.05), ((38, 50, 57, 62, 66, 69), 41.7, 2.5)): pad(tr, a, d, .42, 2400)
for i, m in enumerate((74, 78, 81, 86, 83, 86, 88, 90)): cuerda(m, 39.7 + i * .25, .5, .2)
cuerda(86, 41.7, 2.4, .26); cuerda(78, 41.7, 2.4, .2)
for a in (39.7, 40.2, 40.7, 41.2, 41.7): tambor(a, .7)
# mezcla: la música se aparta de los golpes fuertes
FX, MU = FX[:N], MU[:N]
env = filt(np.abs(FX).max(1), 0, 6); MU *= (1 / (1 + 1.6 * np.maximum(0, env)))[:, None]
x = FX * .55 + MU * .75
x = np.tanh(x / np.percentile(np.abs(x), 99.8) * .95)
x[:200] *= np.linspace(0, 1, 200)[:, None]; k = int(.55 * SR); x[-k:] *= np.linspace(1, 0, k)[:, None]
with wave.open(sys.argv[1], "wb") as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * .88 * 32767).astype("<i2").tobytes())
print("ok", len(x) / SR)
