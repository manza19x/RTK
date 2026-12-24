"""Música y efectos originales del tráiler (todo sintetizado, sin derechos de nadie). python3 musica_v4.py salida.wav"""
import sys, wave
import numpy as np
SR, DUR, BPM = 44100, 56.0, 128
B = 60 / BPM
rng = np.random.default_rng(8)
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


# Fa  Sol  Mi menor  La menor (un compás por acorde). La cueva y la noche bajan a acordes suaves.
MAY = [(41, (60, 65, 69)), (43, (59, 62, 67)), (40, (59, 64, 67)), (45, (60, 64, 69))]
ARP = (0, 2, 1, 2, 0, 1, 2, 1)
MEL = [[(0, 81), (.5, 84), (1, 88), (2, 86), (2.75, 84), (3.5, 81)], [(0, 83), (.75, 86), (1.5, 91), (2.5, 88), (3.25, 86)], [(0, 88), (1, 83), (1.75, 86), (2.5, 84), (3.5, 83)], [(0, 84), (.75, 81), (1.5, 84), (2, 88), (3, 91)]]
for c in range(int(DUR // (4 * B)) + 1):
    t0 = c * 4 * B
    suave = 26.8 <= t0 + .1 < 32 or 45.8 <= t0 + .1 < 48.6
    sube = 2 if t0 >= 35.5 else 0  # cambio de tono al empezar la carrera
    raiz, tri = MAY[c % 4]
    raiz, tri = raiz + sube, tuple(x + sube for x in tri)
    lleno = t0 >= 1.8 and not suave
    if t0 > DUR - 1.8:
        break
    pon(acorde(tri, 4 * B), t0, .75 if suave else .5)
    for k in range(8):
        t = t0 + k * B / 2
        pon(marimba(tri[ARP[k]] + 12, .4 if suave else .25), t, .5 if suave else .38, -.4 if k % 2 else .4)
        if lleno:
            pon(hat(.05 if k % 2 else .025), t, .55, .3)
            pon(bajo(raiz + (12 if k in (3, 6) else 0), B * .4), t, .55)
    for k in range(4):
        t = t0 + k * B
        if lleno or k == 0:
            pon(kick(), t, .95 if lleno else .5)
        if lleno and k % 2:
            pon(caja(), t, .8)
        if lleno and k == 3 and c % 2:
            pon(kick(), t + B / 2, .7)
    if t0 >= 3.6 and not suave:
        for q, x in MEL[c % 4]:
            pon(lead(x + sube, .42), t0 + q * B, .15)
            pon(marimba(x + sube, .2), t0 + q * B, .3)
# subidas de tensión antes de los cortes grandes
for fin, d in ((1.6, 1), (15.5, 1.2), (22.5, 1), (36, 1.4), (52, 1.2)):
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


golpe(1.7, .8)                                   # título
for i in range(9):                               # brincos del conejo
    pon(marimba(76 + i % 3 * 4, .12), 5 + i * .31, .5, -.4)
viento(10.5, 1.4, .5); viento(12, 1.3, .3)       # águila y foca
for i in range(7):
    pon(marimba(88 - i * 2, .15), 12.2 + i * .13, .45)
rugido(13.6, 58, 1.3)                            # dragón
golpe(15.55, .8); viento(15.5, 4, .6)            # salto
for i, t in enumerate((15.77, 15.95, 16.2, 16.5, 16.86)):  # anillos (tiempos de la escena)
    pon(marimba(76 + i * 3, .5), t, .95); pon(marimba(88 + i * 3, .4), t + .05, .45)
viento(17.15, .9, .9); golpe(17.15, .35)         # nubes rotas
viento(19.3, 1.35, .5)
golpe(20.65, 1)                                  # aterrizaje perfecto
for i, x in enumerate((81, 84, 88, 93)):
    pon(marimba(x, .6), 20.7 + i * .07, .9)
for i in range(8):                               # parkour: un toque por plataforma
    pon(marimba(72 + (0, 2, 4, 7, 9, 12, 14, 16)[i], .25), 23.06 + i * .46, .85)
monedas(26.35, 10)                               # cofre
for i in range(5):                               # camino secreto
    pon(marimba(81 + i * 2, .7), 27.65 + i * .5, .6, (-1) ** i * .4)
for i, x in enumerate((76, 81, 84, 88)):         # pluma
    pon(marimba(x, .7), 31.6 + i * .08, .8)
viento(32.6, 2, .3)
for i, x in enumerate((77, 81, 84, 89)):         # trébol
    pon(marimba(x, .6), 35.3 + i * .07, .8)
for i in range(16):                              # carrera
    pon(marimba(67 + i, .12), 36.28 + i * .288, .55, -.4); pon(hat(.02), 36.42 + i * .288, .8, .4)
golpe(40.65, .8); monedas(40.65, 6)              # meta
for i in range(15):                              # muebles
    pon(marimba(74 + (i % 5) * 3, .14), 41.55 + i * .24, .7, (-1) ** i * .3)
    pon(kick(), 41.57 + i * .24, .3)
for i in range(3):                               # menús
    pon(marimba(84 + i * 3, .2), 49 + i, .8)
golpe(52.5, 1)
for i, x in enumerate((67, 71, 74, 79, 83, 91)): # final
    pon(marimba(x, 1.2), 54.4 + i * .05, .6)
    pon(lead(x, 1.5), 54.4, .06)
n = int(SR * DUR)
x = np.stack([L[:n], R[:n]], 1)
x = np.tanh(x / np.percentile(np.abs(x), 99.7) * .95)
x[-int(SR * .5):] *= np.linspace(1, 0, int(SR * .5))[:, None]
with wave.open(sys.argv[1], "wb") as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((x * .89 * 32767).astype("<i2").tobytes())
print("ok", n / SR, "s")
