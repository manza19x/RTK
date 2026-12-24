"""Mezcla final: narración + música de estepa con intensidad por escena + efectos.
Uso: python tools/audio.py <episodio>   (lee out/<ep>/timeline.json y out/<ep>.audio.json)
"""
import sys, os, json, wave
import numpy as np

SR = 48000
rs = np.random.RandomState(7)
ep = sys.argv[1]
root = os.path.join(os.path.dirname(__file__), '..', 'out')
TL = json.load(open(os.path.join(root, ep, 'timeline.json')))
AJ = json.load(open(os.path.join(root, ep + '.audio.json')))
T = AJ['duration']; n = int(T * SR) + SR
t_all = np.arange(n) / SR

def lp(x, fc):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR); X /= (1 + (f / fc) ** 4); return np.fft.irfft(X, len(x)).astype(np.float32)
def bp(x, lo, hi):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR); X *= 1 / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4); return np.fft.irfft(X, len(x)).astype(np.float32)
def put(buf, x, t, g=1.0):
    s = int(t * SR); e = min(len(buf), s + len(x))
    if s < len(buf) and e > s: buf[s:e] += x[:e - s] * g

# ---------- intensidad por escena (0 calma … 1 batalla) ----------
inten = np.zeros(n, np.float32)
lev = AJ.get('intensity', {})
for sc in TL['scenes']:
    a, b = int(sc['start'] * SR), int((sc['start'] + sc['dur']) * SR)
    inten[a:b] = lev.get(sc['id'], 0.4)
inten[int(TL['scenes'][-1]['start'] * SR + TL['scenes'][-1]['dur'] * SR):] = lev.get(TL['scenes'][-1]['id'], 0.3)
k = int(SR * 2.5); ker = np.ones(k, np.float32) / k
inten = np.convolve(inten, ker, mode='same')

# ---------- música ----------
music = np.zeros(n, np.float32)
# bordón: La grave + quinta, con un "canto difónico" (armónicos que barren)
A1 = 55.0
saw = lambda f: (2 * ((f * t_all + rs.rand()) % 1) - 1).astype(np.float32)
drone = lp(saw(A1) * 0.5 + saw(A1 * 1.5) * 0.3 + saw(A1 * 2.002) * 0.25, 420)
over = np.zeros(n, np.float32)
for seg in range(0, n, SR * 4):  # armónico que se mueve despacio (8º–12º)
    L = min(SR * 4, n - seg); tt = np.arange(L) / SR
    h = [8, 9, 10, 12, 10, 9][(seg // (SR * 4)) % 6]
    env = np.sin(np.pi * tt / 4) ** 2
    over[seg:seg + L] = np.sin(2 * np.pi * A1 * 2 * h * (t_all[seg:seg + L])) * env * 0.08
music += drone * 0.55 + over * (0.3 + 0.4 * inten)
# cuerda frotada (estilo violín de cabeza de caballo): frases pentatónicas
penta = [220, 261.6, 293.7, 329.6, 392, 440, 523.3]
phr = [[3, 4, 5, 4, 3, 2], [2, 3, 5, 6, 5, 3], [5, 4, 3, 2, 1, 2], [0, 2, 3, 2, 3, 4]]
tt0 = 3.0; pi = 0
while tt0 < T - 6:
    notes = phr[pi % len(phr)]; pi += 1; t0 = tt0
    for j, ni in enumerate(notes):
        d = 1.1 if j < len(notes) - 1 else 2.4
        L = int(d * SR); tt = np.arange(L) / SR; f = penta[ni]
        vib = 1 + 0.006 * np.sin(2 * np.pi * 5.2 * tt) * np.clip(tt / 0.4, 0, 1)
        ph = np.cumsum(f * vib) / SR
        x = (2 * (ph % 1) - 1) * 0.6 + np.sin(2 * np.pi * ph) * 0.4
        env = np.clip(tt / 0.18, 0, 1) * np.clip((d - tt) / 0.35, 0, 1)
        put(music, lp(x.astype(np.float32), 1800) * env * 0.16, t0)
        t0 += d * 0.92
    tt0 = t0 + 4.5
# cuerdas graves (acordes) en los momentos épicos
chords = [[110, 164.8, 220, 261.6], [87.3, 130.8, 174.6, 220], [130.8, 196, 261.6, 329.6], [98, 146.8, 196, 246.9]]
pad = np.zeros(n, np.float32)
for c in range(0, n, SR * 4):
    L = min(SR * 4 + SR // 2, n - c); tt = np.arange(L) / SR; x = np.zeros(L, np.float32)
    for f in chords[(c // (SR * 4)) % 4]:
        for det in (-0.004, 0.004): x += (2 * ((f * (1 + det) * tt + rs.rand()) % 1) - 1).astype(np.float32)
    env = np.clip(tt / 0.8, 0, 1) * np.clip((L / SR - tt) / 0.8, 0, 1)
    pad[c:c + L] += x * env
music += lp(pad, 900) * 0.05 * np.clip((inten - 0.35) / 0.4, 0, 1)
# tambores de guerra a 72 ppm; el patrón se llena con la intensidad
beat = 60 / 72
def drum(f0=58, dec=7.0, gain=1.0):
    L = int(0.9 * SR); tt = np.arange(L) / SR
    body = np.sin(2 * np.pi * np.cumsum(f0 * (1 + 0.8 * np.exp(-tt * 25))) / SR) * np.exp(-tt * dec)
    skin = lp(rs.randn(L).astype(np.float32), 900) * np.exp(-tt * 30) * 0.5
    return ((body + skin) * gain).astype(np.float32)
D1, D2, D3 = drum(55, 6, 1), drum(75, 9, 0.6), drum(110, 14, 0.35)
b = 0.0; k = 0
while b < T:
    i = inten[min(n - 1, int(b * SR))]
    if k % 4 == 0 and i > 0.15: put(music, D1, b, 0.5 + 0.4 * i)
    if k % 2 == 1 and i > 0.45: put(music, D2, b, 0.5 * i)
    if i > 0.7:
        put(music, D3, b + beat / 2, 0.5 * i)
        if k % 8 == 7: [put(music, D3, b + beat * q / 4, 0.4 * i) for q in (1, 2, 3)]
    b += beat; k += 1
music *= 0.9

# ---------- narración ----------
voice = np.zeros(n, np.float32)
for c in TL['clips']:
    with wave.open(os.path.join(root, ep, c['f'])) as w:
        x = np.frombuffer(w.readframes(w.getnframes()), np.int16).astype(np.float32) / 32768
    put(voice, x, c['t'])
# atenuación de la música bajo la voz
env = np.abs(voice); k = int(SR * 0.25); env = np.convolve(env, np.ones(k, np.float32) / k, mode='same')
duck = 1 - 0.62 * np.clip(env / 0.03, 0, 1)
kk = int(SR * 0.4); duck = np.convolve(duck, np.ones(kk, np.float32) / kk, mode='same')

# ---------- efectos ----------
sfx = np.zeros(n, np.float32)
def whoosh(d=1.2):
    L = int(d * SR); tt = np.arange(L) / SR; x = rs.randn(L).astype(np.float32)
    return bp(x, 300, 2600) * (np.sin(np.pi * tt / d) ** 2) * 0.5
def boom():
    L = int(2.5 * SR); tt = np.arange(L) / SR
    body = np.sin(2 * np.pi * np.cumsum(35 + 60 * np.exp(-tt * 9)) / SR) * np.exp(-tt * 1.8)
    return np.tanh((body + lp(rs.randn(L).astype(np.float32), 600) * np.exp(-tt * 5) * 0.8) * 1.6).astype(np.float32) * 0.8
def clash():
    L = int(1.2 * SR); tt = np.arange(L) / SR; x = np.zeros(L, np.float32)
    for f in (1830, 2410, 3150, 4720): x += np.sin(2 * np.pi * f * tt + rs.rand() * 6) * np.exp(-tt * (5 + rs.rand() * 4))
    return (x * 0.18 + bp(rs.randn(L).astype(np.float32), 3000, 9000) * np.exp(-tt * 25) * 0.6).astype(np.float32)
def riser(d=2.5):
    L = int(d * SR); tt = np.arange(L) / SR
    return (bp(rs.randn(L).astype(np.float32), 400, 6000) * (tt / d) ** 2 * 0.5).astype(np.float32)
for e in AJ.get('events', []):
    t, ty = e['t'], e['type']
    if ty == 'arrow': put(sfx, whoosh(1.4 if e.get('style') != 'route' else 1.0), t, 0.5 if e.get('style') != 'route' else 0.22)
    elif ty == 'battle': put(sfx, D1, t, 1.0); put(sfx, clash(), t + 0.05, 0.6); put(sfx, D1, t + beat / 2, 0.7)
    elif ty == 'city' and e.get('fall'): put(sfx, boom(), t + e['fall'], 0.35)
    elif ty == 'title': put(sfx, boom(), t + 0.2, 0.7)
    elif ty == 'stat': put(sfx, riser(2.0), t - 2.0, 0.6); put(sfx, boom(), t, 0.8)
    elif ty == 'card': put(sfx, whoosh(0.8), t, 0.3)

mix = voice * 1.0 + music * 0.32 * duck + sfx * 0.55
fade = np.clip(t_all / 1.5, 0, 1) * np.clip((T - t_all) / 2.5, 0, 1)
mix = np.tanh(mix * fade * 1.1) * 0.9
out = os.path.join(root, ep + '.wav')
with wave.open(out, 'wb') as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((np.clip(mix[:int(T * SR)], -1, 1) * 32767).astype(np.int16).tobytes())
print('audio', out, f'{T:.1f}s')
