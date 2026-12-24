"""Música y efectos originales del tráiler (todo sintetizado, sin derechos de nadie). python3 musica.py salida.wav"""
import sys, wave
import numpy as np
SR, DUR, BPM = 44100, 53.0, 120
B = 60 / BPM
rng = np.random.default_rng(3)
L, R = np.zeros(int(SR * (DUR + 2))), np.zeros(int(SR * (DUR + 2)))
hz = lambda m: 440 * 2 ** ((m - 69) / 12)


def pon(s, t, v=1, pan=0):
    i = int(t * SR)
    s = s[:max(0, len(L) - i)]
    L[i:i + len(s)] += s * v * (1 - max(0, pan))
    R[i:i + len(s)] += s * v * (1 + min(0, pan))


def T(d):
    return np.arange(int(d * SR)) / SR


def env(t, a, d):
    return np.minimum(1, t / a) * np.exp(-t / d)


def bajar(x, k):
    return np.convolve(x, np.ones(k) / k, "same")


def kick():
    t = T(.35)
    return np.sin(2 * np.pi * np.cumsum(46 + 130 * np.exp(-t * 32)) / SR) * env(t, .001, .14)


def caja():
    t = T(.22)
    n = rng.standard_normal(len(t))
    return (n - bajar(n, 12)) * env(t, .001, .06) * .5 + np.sin(2 * np.pi * 190 * t) * env(t, .001, .05) * .5


def hat(d=.03):
    t = T(.1)
    n = rng.standard_normal(len(t))
    return (n - bajar(n, 3)) * env(t, .0005, d) * .3


def marimba(m, d=.25):
    t = T(.7)
    f = hz(m)
    return (np.sin(2 * np.pi * f * t) + .35 * np.sin(2 * np.pi * f * 4 * t) * np.exp(-t * 25)) * env(t, .002, d) * .5


def lead(m, d):
    t = T(d)
    f = hz(m) * (1 + .004 * np.sin(2 * np.pi * 5.5 * t))
    p = 2 * np.pi * np.cumsum(f) / SR
    s = sum(np.sin(k * p) / k for k in (1, 3, 5)) * .5
    return s * np.minimum(1, t / .01) * np.minimum(1, (d - t) / .04)


def bajo(m, d):
    t = T(d)
    return np.tanh(2 * np.sin(2 * np.pi * hz(m) * t)) * np.minimum(1, t / .005) * np.minimum(1, (d - t) / .03) * .4


def acorde(ms, d):
    t = T(d)
    s = sum(np.sin(2 * np.pi * hz(m) * t + i) + .4 * np.sin(4 * np.pi * hz(m) * 1.002 * t) for i, m in enumerate(ms))
    return s / len(ms) * np.minimum(1, t / .08) * np.minimum(1, (d - t) / .15) * .4


# Do mayor: C  G  Am  F  (2 s por acorde); los monstruos pasan a La menor
MAY = [(48, (60, 64, 67)), (43, (59, 62, 67)), (45, (60, 64, 69)), (41, (60, 65, 69))]
MEN = [(45, (57, 60, 64)), (41, (57, 60, 65)), (43, (55, 59, 62)), (40, (56, 59, 64))]
ARP = (0, 1, 2, 1, 0, 2, 1, 2)
MEL = [[(0, 76), (.75, 79), (1.5, 84), (2.5, 83), (3, 79)], [(0, 74), (.75, 79), (1.5, 83), (2.5, 81), (3, 79)], [(0, 76), (.75, 81), (1.5, 84), (2.5, 86), (3, 88)], [(0, 84), (1, 81), (2, 79), (3, 77)]]
for c in range(int(DUR // (4 * B)) + 1):
    t0 = c * 4 * B
    mon = 36 <= t0 + .1 < 40
    sube = 2 if t0 >= 22 else 0  # cambio de tono al llegar el gran salto
    raiz, tri = (MEN if mon else MAY)[c % 4]
    raiz, tri = raiz + sube, tuple(x + sube for x in tri)
    lleno = t0 >= 2
    if t0 > DUR - 1.4:
        break
    pon(acorde(tri, 4 * B), t0, .5)
    for k in range(8):
        t = t0 + k * B / 2
        pon(marimba(tri[ARP[k]] + 12), t, .4, -.4 if k % 2 else .4)
        if lleno:
            pon(hat(), t, .55, .3)
            pon(bajo(raiz - (12 if mon else 0), B * .42), t, .8 if mon else .55)
    for k in range(4):
        t = t0 + k * B
        if lleno or k == 0:
            pon(kick(), t, .95)
        if lleno and k % 2:
            pon(caja(), t, .8)
    if t0 >= 4 and not mon and not 14 <= t0 < 18:
        for q, m in MEL[c % 4]:
            pon(lead(m + sube, .5), t0 + q * B, .16)
    if mon:
        for q in (0, 1.5, 2.5):
            pon(lead(raiz + 12, .42), t0 + q * B, .24)
            pon(lead(raiz + 19, .42), t0 + q * B, .16)
# subidas de tensión antes de los cortes grandes
for fin, d in ((4, 1), (15.6, 1), (23, 1.6), (31, 1.2), (48.5, 1.2)):
    t = T(d)
    n = rng.standard_normal(len(t))
    pon((n - bajar(n, 6)) * (t / d) ** 2 * .25 + np.sin(2 * np.pi * np.cumsum(200 + 900 * (t / d) ** 2) / SR) * (t / d) ** 2 * .12, fin - d)


def golpe(t0, v=1):
    t = T(1.6)
    pon(np.sin(2 * np.pi * np.cumsum(38 + 70 * np.exp(-t * 7)) / SR) * np.exp(-t * 2.6), t0, v)
    pon(bajar(rng.standard_normal(len(t)), 5) * np.exp(-t * 4), t0, v * .5)


def viento(t0, d, v=.5):
    t = T(d)
    n = rng.standard_normal(len(t))
    m = np.sin(np.pi * t / d)
    pon((bajar(n, 4) - bajar(n, 40)) * m, t0, v)


def monedas(t0, n):
    for i in range(n):
        pon(marimba(84 + (i % 5) * 2, .12), t0 + i * .06, .35, (-1) ** i * .5)


def rugido(t0, f, d=1.3):
    t = T(d)
    p = 2 * np.pi * np.cumsum(f * (1.25 - .5 * t / d) * (1 + .25 * np.sin(2 * np.pi * 27 * t))) / SR
    s = np.tanh(2.5 * (np.sin(p) + .6 * np.sin(1.49 * p) + .5 * bajar(rng.standard_normal(len(t)), 9) * 3))
    pon(bajar(s, 14) * np.minimum(1, t / .12) * np.minimum(1, (d - t) / .5), t0, .55)


golpe(1.75, .7)                                  # título
for i, x in enumerate((72, 76, 79, 84)):         # captura
    pon(marimba(x, .4), 7.75 + i * .07, .8)
for i in range(5):                               # mutaciones, una por una
    pon(marimba((67, 71, 74, 79, 86)[i], .5), 9.45 + i * .5, .9)
    pon(marimba((67, 71, 74, 79, 86)[i] + 12, .4), 9.5 + i * .5, .4)
golpe(15.65, .9); monedas(15.7, 12)              # fusión
monedas(19.85, 16)                               # cobro
golpe(23.05, .9); viento(23, 5, .7)              # salto
for i, x in enumerate((74, 78, 81, 86, 90)):     # récord
    pon(marimba(x, .6), 27.85 + i * .08, .9)
golpe(28.95, 1)                                  # aterrizaje
for i in range(6):                               # cada bioma
    viento(30.85 + i * 1.5, .35, .5); golpe(31 + i * 1.5, .35)
rugido(35.7, 60, 1); rugido(38.8, 46, 1.1)
viento(40, 2.2, .35)
for i in range(16):                              # estampida
    pon(kick(), 42.2 + i * .13, .45)
for i in range(4):
    pon(marimba(79 + i * 2, .15), 44.5 + i, .8)
golpe(49.05, 1)
for i, x in enumerate((62, 66, 69, 74, 78, 86)): # final
    pon(marimba(x, 1.2), 51.5 + i * .05, .6)
    pon(lead(x, 1.4), 51.5, .06)
n = int(SR * DUR)
x = np.stack([L[:n], R[:n]], 1)
x = np.tanh(x / np.percentile(np.abs(x), 99.7) * .95)
x[-int(SR * .5):] *= np.linspace(1, 0, int(SR * .5))[:, None]
with wave.open(sys.argv[1], "wb") as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((x * .89 * 32767).astype("<i2").tobytes())
print("ok", n / SR, "s")
