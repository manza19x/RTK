"""Sonido de "Los perros que salvaron un pueblo", todo sintetizado: ambiente, viento, latidos, golpes y música. python3 sonido.py salida.wav"""
import sys, wave
import numpy as np
SR, DUR = 44100, 46.2
N = int(SR * DUR); T_ = np.arange(N) / SR
rng = np.random.default_rng(25)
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
# --- viento: suave de noche, fuerte en la ventisca
vg = curva([(0, .3), (3.4, .25), (3.5, .1), (5.6, .1), (5.65, .05), (7.7, .05), (7.75, .02), (10.1, .02), (10.2, .1), (13.8, .1), (14.2, .22), (20.2, .22), (20.25, .7), (21.7, .7), (21.75, .4), (25.7, .4), (26.2, .18), (27.7, .2), (27.75, .95), (31.2, .8), (32, 1), (32.9, .85), (32.95, .5), (34.2, .22), (34.9, .2), (36.7, .15), (39, .06), (43, .06), (46.2, .12)])
va = curva([(0, .15), (5.6, .06), (20.2, .08), (20.25, .5), (21.7, .5), (21.75, .15), (27.7, .12), (27.75, .8), (32.9, .8), (32.95, .4), (34.3, .12), (46.2, .03)])
for c in (0, 1):
    osc = 1 + .35 * np.sin(2 * np.pi * (.55 + c * .1) * T_ + c) + .15 * np.sin(2 * np.pi * 2.3 * T_)
    FX[:N, c] += (norm(rui(DUR, 60, 420))[:N] * vg + norm(rui(DUR, 700, 3600))[:N] * va * .5) * osc * .75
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
# --- sonidos nuevos: patas, ladridos, aullidos, hielo, cascabeles
def patas(t0, t1, v=.3, paso=.072):
    t = t0; i = 0
    while t < t1:
        n = t_(.07); s = norm(rui(.07, 250, 2600)) * np.exp(-n * 55) + np.sin(2 * np.pi * 85 * n) * np.exp(-n * 60) * .7
        pon(FX, s, t + rng.uniform(0, .02), v * rng.uniform(.5, 1) * (1.25 if i % 4 == 0 else 1), rng.uniform(-.5, .5)); t += paso; i += 1
def patin(t0, t1, v=.12):
    d = t1 - t0; n = t_(d); pon(FX, norm(rui(d, 1200, 5000)) * (1 + .4 * np.sin(2 * np.pi * 7 * n)) * np.minimum(1, n / .1) * np.minimum(1, (d - n) / .1), t0, v)
def ladra(t0, v=.4, f=330, pan=0):
    d = .2; n = t_(d); k = n / d; w = f * (1 + .55 * np.sin(np.pi * np.minimum(1, k * 1.5)) - .25 * k)
    p = 2 * np.pi * np.cumsum(w) / SR; s = sum(np.sin(p * h) / h ** .7 for h in range(1, 14)) + rng.standard_normal(len(n)) * 1.1
    s = filt(s, 280, 2300) + .6 * filt(s, 850, 1500); pon(FX, np.tanh(norm(s) * 2.2) * np.minimum(1, n / .008) * np.exp(-k * 3.4), t0, v, pan)
def aulla(t0, d=1.9, f=330, v=.3, pan=0):
    n = t_(d); k = n / d; w = f * np.interp(k, [0, .18, .3, .75, 1], [.62, 1.0, 1.08, 1.02, .7]) * (1 + .008 * np.sin(2 * np.pi * 5 * n))
    p = 2 * np.pi * np.cumsum(w) / SR; s = sum(np.sin(p * h) * a for h, a in ((1, 1), (2, .5), (3, .22), (4, .1))) + rui(d, 400, 1500) * .06
    e = np.minimum(1, n / .18) * np.minimum(1, (d - n) / .45) * s
    for i, a in enumerate((1, .35, .2, .1)): pon(FX, e, t0 + i * .23, v * a, pan * (-1) ** i)
def cruje(t0, v=.7, d=.9):
    n = t_(d); s = np.zeros(len(n))
    for q in np.sort(rng.uniform(0, d * .7, 16)):
        i = int(q * SR); m = t_(.09); m = m[:len(s) - i]; s[i:i + len(m)] += rng.uniform(.3, 1) * rng.standard_normal(len(m)) * np.exp(-m * 70)
    s = filt(s, 500, 7000) + np.sin(2 * np.pi * np.cumsum(900 * np.exp(-n * 9) + 90) / SR) * np.exp(-n * 6) * .6; pon(FX, s, t0, v, -.2)
def cascabel(t0, v=.08):
    for f in (2350, 3120, 4080): n = t_(.16); pon(FX, np.sin(2 * np.pi * f * n) * np.exp(-n * 30), t0, v, rng.uniform(-.4, .4))
def campana(t0, v=.3, f=523):
    n = t_(2.6); pon(FX, sum(a * np.sin(2 * np.pi * f * r * n) * np.exp(-n * q) for r, a, q in ((.5, .5, 1), (1, 1, 1.4), (1.19, .5, 2), (1.5, .4, 2.5), (2, .5, 3), (2.74, .25, 5))), t0, v)
def jadeo(t0, t1, v=.3):
    t = t0; i = 0
    while t < t1: respira(t, .13, v * (1 if i % 2 else .7), i % 2 == 0); t += .15; i += 1
# --- efectos por toma
golpe(.02, .8); cruje(.05, .9); patas(0, 3.4, .34); patin(0, 3.4); cruje(.8, .7); cruje(1.5, .8); ladra(.5, .3, 300, -.3); whoosh(1.9, .4, .5); jadeo(2, 3.3, .4); latido(2.3, .6); latido(2.9, .6)
golpe(3.42, .4, 40, 2); whoosh(3.4, .6, .5); aulla(3.9, 1.4, 270, .06, .5)
whoosh(5.6, .5, .35)
for q in (6.25, 6.55, 7.1): n = t_(.17); pon(FX, filt(rng.standard_normal(len(n)), 350, 1700) * np.exp(-n * 24) * np.minimum(1, n / .006), q, .22)
whoosh(7.7, .5, .5, 500, 7000); patas(7.95, 10, .13, .09)
for i in range(9): pon(FX, norm(rui(.05, 1500, 6000)) * np.exp(-t_(.05) * 70), 7.9 + i * .23, .07)
golpe(10.5, .9, 75, .7); metal(10.51, .25, 330, .4); cruje(10.5, .2, .3)
for q, f, p in ((11.85, 300, -.4), (12.1, 380, .3), (12.5, 260, -.1), (12.75, 420, .5), (13.05, 320, -.5), (13.25, 370, .2)): ladra(q, .5, f, p)
jadeo(11.9, 13.4, .18); whoosh(13.95, .6, .9, 200, 6000, .4); golpe(13.95, .9); ladra(13.62, .55, 330); ladra(13.8, .55, 390, .3); patas(13.92, 16.8, .32); patin(13.95, 16.8)
whoosh(15.1, .4, .45); whoosh(16.8, .4, .4); golpe(17.95, .35, 90, .4)
for q in (16.95, 17.25, 17.5): pon(FX, norm(rui(.16, 400, 3000)) * np.exp(-t_(.16) * 22), q, .25)
whoosh(18.6, .4, .5); patas(18.6, 20.2, .32); patin(18.6, 20.2, .15); whoosh(20.2, .5, .7); respira(20.4, .5, .5); respira(21, .6, .5, False)
whoosh(21.7, .5, .5); patas(21.7, 25.7, .24); patin(21.7, 25.7, .13); cruje(22.8, .3); cruje(23.6, .4)
golpe(24.02, .8, 46, 1.4)
for q in np.arange(24.02, 25.7, .24): cruje(q, .75, .5)
sube(24.7, 1.35, .5); ladra(25.75, .5, 300); whoosh(26.05, .8, 1, 180, 5000, .3); golpe(26.1, .8, 40, 2.6)
pon(FX, norm(rui(1.6, 60, 700)) * np.sin(np.pi * t_(1.6) / 1.6), 26.15, .3); cruje(27.45, .7); golpe(27.5, .5, 70, .5)
whoosh(27.7, .5, .8); patas(27.8, 29.6, .16, .1); patas(29.7, 31.1, .1, .17); jadeo(29.8, 31.1, .22)
whoosh(31.5, .5, .9); golpe(31.72, 1.2, 50, 1.4); cruje(31.7, .7, .6); golpe(32.35, .6, 80, .4); golpe(32.62, .5, 95, .3)
for q in np.arange(33, 33.95, .21): pon(FX, norm(rui(.17, 500, 3800)) * np.sin(np.pi * t_(.17) / .17), q, .38)
respira(33.15, .4, .3); respira(33.6, .35, .35); campana(34.12, .2, 784); respira(34.35, .6, .35, False)
whoosh(34.9, .5, .7); golpe(34.92, .7); patas(34.9, 38, .34); patas(38, 38.9, .18, .13); patin(34.9, 38.8); ladra(35.05, .55, 340); ladra(36.2, .4, 340, .3)
for q in (36.9, 37.75, 38.6, 39.4, 40.2): campana(q, .22)
publico(37, 6, .42); whoosh(39.1, .4, .5); golpe(39.35, .7, 45, 2)
ladra(41.1, .4, 360, .3); ladra(41.35, .4, 360, .3); jadeo(41.6, 42.9, .2)
aulla(43.75, 2, 330, .34, -.35); aulla(44.15, 1.9, 415, .3, .35); aulla(44.5, 1.5, 247, .07, .7)
for i in range(120):
    q = i * .19
    if q < 3.4 or 13.9 < q < 16.8 or 18.6 < q < 20.2 or 21.7 < q < 25.7: cascabel(q)
for q in np.arange(34.95, 38.5, .19): cascabel(q)
# --- música: galope en mi menor que se abre a sol mayor en la llegada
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
def flauta(m, t0, d, v=.16):
    n = t_(d); p = 2 * np.pi * np.cumsum(hz(m) * (1 + .005 * np.sin(2 * np.pi * 5 * n) * np.minimum(1, n * 2))) / SR
    s = (np.sin(p) + .25 * np.sin(2 * p) + rui(d, 900, 3000) * .05) * np.minimum(1, n / .06) * np.minimum(1, (d - n) / .15); pon(MU, s, t0, v, .15); pon(MU, s, t0 + .21, v * .3, -.4)
def galope(t0, t1, acordes, v=1, cada=1.92):
    t = t0; i = 0
    while t < t1 - .05:
        r, tr = acordes[int((t - t0) / cada) % len(acordes)]
        if i % 12 == 0: pad(tr, t, min(cada + .1, t1 - t + .1), .24 * v, 1300)
        if i % 3 != 1: pulso(r + (12 if i % 6 == 5 else 0), t, .2, .36 * v)
        if i % 6 == 0: tambor(t, .7 * v)
        if i % 6 == 3: tambor(t, .4 * v, 95)
        pulso(tr[i % len(tr)] + 12, t, .13, .10 * v); t += .16; i += 1
MI = [(40, (52, 55, 59)), (36, (52, 55, 60)), (43, (50, 55, 59)), (38, (50, 54, 57))]
galope(0, 3.36, MI, .9)
for m, a, d in ((71, .1, .9), (76, 1, 1), (74, 2.1, 1.2)): cuerda(m, a, d, .17)
pad((40, 47, 52, 55), 3.42, 2.3, .3, 800); pad((36, 48, 52, 55), 5.6, 2.2, .3, 900); pad((38, 45, 50, 54), 7.7, 2.5, .28, 1000)
for m, a, d in ((76, 3.6, .7), (79, 4.3, .5), (78, 4.8, .8), (74, 5.75, .6), (72, 6.4, .5), (71, 6.9, .9), (74, 7.9, .5), (76, 8.4, .5), (79, 8.9, .5), (83, 9.4, .9)): flauta(m, a, d)
pad((43, 50, 55, 59), 10.1, 1.8, .28, 1100); pad((45, 52, 57, 60), 11.8, 1.8, .28, 1100)
for i in range(12): tambor(11.9 + i * .16, .12 + i * .04, 80)
galope(13.95, 16.8, [MI[2], MI[3]], 1); galope(16.83, 18.55, [MI[1]], .45); galope(18.6, 20.2, [MI[0]], 1)
for m, a, d in ((79, 13.95, .6), (83, 14.6, .5), (81, 15.1, .9), (78, 16, .8), (76, 17, 1.4), (79, 18.6, .7), (83, 19.3, .8)): cuerda(m, a, d, .2)
pad((40, 46, 52), 20.2, 1.6, .3, 420)
galope(21.7, 25.65, MI, .9)
for m, a, d in ((71, 21.8, 1), (76, 22.8, 1.1), (77, 24.1, .8), (80, 24.9, .8)): cuerda(m, a, d, .2)
pad((36, 48, 55, 59, 64), 26.1, 1.7, .4, 2000); cuerda(83, 26.15, 1.4, .22)
pad((40, 46, 51), 27.7, 3.7, .32, 420); pad((39, 45, 51), 31.2, 1.8, .34, 480)
for i in range(16): tambor(27.8 + i * .24, .22)
pad((36, 43, 51), 32.95, 1.2, .2, 380); pad((43, 50, 55, 59, 62), 34.1, .9, .4, 2200)
MA = [(43, (55, 59, 62)), (38, (54, 57, 62)), (40, (55, 59, 64)), (36, (55, 60, 64))]
galope(34.9, 38.85, MA, 1.05, .96)
for m, a, d in ((79, 34.9, .5), (81, 35.4, .4), (83, 35.8, .8), (86, 36.7, .7), (83, 37.4, .4), (84, 37.8, .5), (86, 38.3, .8)): cuerda(m, a, d, .22)
for tr, a, d in (((43, 50, 55, 59, 62, 67), 39.12, 1.8), ((36, 48, 55, 60, 64), 40.9, 1.1), ((38, 50, 54, 57, 62), 41.95, 1.1), ((43, 50, 55, 59, 62), 43, 3.1)): pad(tr, a, d, .4, 2000)
for m, a, d in ((91, 39.12, 1), (90, 40.1, .4), (86, 40.5, .5)): cuerda(m, a, d, .2)
for m, a, d in ((83, 41, .5), (84, 41.5, .4), (83, 41.95, .5), (81, 42.4, .5), (79, 43.05, 1.2)): flauta(m, a, d, .2)
for a in (39.12, 39.6, 40.08, 40.56): tambor(a, .7)
# mezcla: la música se aparta de los golpes fuertes
FX, MU = FX[:N], MU[:N]
env = filt(np.abs(FX).max(1), 0, 6); MU *= (1 / (1 + 1.6 * np.maximum(0, env)))[:, None]
x = FX * .55 + MU * .75
x = np.tanh(x / np.percentile(np.abs(x), 99.8) * .95)
x[:200] *= np.linspace(0, 1, 200)[:, None]; k = int(.55 * SR); x[-k:] *= np.linspace(1, 0, k)[:, None]
with wave.open(sys.argv[1], "wb") as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * .88 * 32767).astype("<i2").tobytes())
print("ok", len(x) / SR)
