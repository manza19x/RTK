"""Ritmo: detección de beats de una canción real y síntesis del audio.

- detectar_beats(ruta): lee cualquier audio con ffmpeg y devuelve (bpm, tiempos de beat).
- sintetizar(...): crea un beat propio (kick, palmas, hats, bajo) y un "pop" musical por
  cada tarjeta, para que cada partido suene como una nota del ritmo.
"""
import subprocess
import numpy as np

SR = 44100


def cargar_audio(ruta, sr=SR, inicio=0.0, dur=None):
    cmd = ["ffmpeg", "-v", "error", "-ss", str(inicio), "-i", ruta]
    if dur:
        cmd += ["-t", str(dur)]
    cmd += ["-ac", "1", "-ar", str(sr), "-f", "f32le", "-"]
    raw = subprocess.run(cmd, capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).copy()


def _onset(x, sr=22050, n_fft=2048, hop=512):
    win = np.hanning(n_fft)
    n = 1 + (len(x) - n_fft) // hop
    idx = np.arange(n_fft)[None, :] + hop * np.arange(n)[:, None]
    S = np.abs(np.fft.rfft(x[idx] * win, axis=1))
    # bandas tipo mel simplificadas: log-magnitud
    L = np.log1p(100 * S)
    freqs = np.fft.rfftfreq(n_fft, 1 / sr)
    peso = np.where(freqs < 180, 4.0, np.where(freqs < 2500, 1.0, 0.5))
    flux = (np.maximum(0, np.diff(L, axis=0)) * peso).sum(axis=1)
    flux = np.concatenate([[0], flux])
    flux -= np.convolve(flux, np.ones(16) / 16, "same")
    flux = np.maximum(flux, 0)
    return flux / (flux.std() + 1e-9), sr / hop


def detectar_beats(ruta, inicio=0.0, dur=None, bpm_aprox=None):
    """Beat tracking (programación dinámica, Ellis 2007). Devuelve (bpm, beats en s)."""
    sr = 22050
    x = cargar_audio(ruta, sr, inicio, dur)
    env, fps = _onset(x, sr)
    # tempo por autocorrelación con preferencia alrededor de 120 BPM (o el aproximado dado)
    f = env - env.mean()
    ac = np.correlate(f, f, "full")[len(f) - 1:]
    lags = np.arange(len(ac))
    bpms = 60 * fps / np.maximum(lags, 1)
    centro = bpm_aprox or 120
    peso = np.exp(-0.5 * (np.log2(bpms / centro) / 0.5) ** 2)
    ok = (bpms > 72) & (bpms < 170)
    score = np.where(ok, ac * peso, -np.inf)
    lag = int(np.argmax(score))
    bpm = 60 * fps / lag
    period = lag
    # programación dinámica
    n = len(env)
    D = env.copy()
    back = -np.ones(n, int)
    for i in range(n):
        lo, hi = i - int(2 * period), i - int(period / 2)
        if hi <= 0:
            continue
        lo = max(lo, 0)
        prev = np.arange(lo, hi)
        pen = -100 * (np.log((i - prev) / period)) ** 2
        cand = D[prev] + pen
        j = int(np.argmax(cand))
        D[i] = env[i] + cand[j]
        back[i] = prev[j]
    # empezar desde el máximo en el último periodo
    i = n - int(period) + int(np.argmax(D[n - int(period):]))
    beats = []
    while i >= 0:
        beats.append(i)
        i = back[i]
    # el pico de flujo llega cuando el golpe entra en la ventana: corregir ese retraso
    beats = np.array(beats[::-1]) / fps + 0.66 * 2048 / sr
    # suavizado: cada beat se ajusta a una recta con sus vecinos (quita el temblor de cuantización)
    if len(beats) > 8:
        k = np.arange(len(beats))
        suave = beats.copy()
        for i in range(len(beats)):
            lo, hi = max(0, i - 8), min(len(beats), i + 9)
            a, b = np.polyfit(k[lo:hi], beats[lo:hi], 1)
            suave[i] = a * i + b
        beats = suave
    bpm = 60 / float(np.median(np.diff(beats)))
    return bpm, beats


# ---------------------------------------------------------------- síntesis

def _env(n, a=0.002, d=0.2, sr=SR):
    t = np.arange(n) / sr
    e = np.exp(-t / d)
    na = int(a * sr)
    if na:
        e[:na] *= np.linspace(0, 1, na)
    return e


def _kick(sr=SR):
    n = int(0.35 * sr)
    t = np.arange(n) / sr
    f = 45 + 110 * np.exp(-t * 28)
    ph = 2 * np.pi * np.cumsum(f) / sr
    return np.sin(ph) * _env(n, 0.001, 0.16) * 1.0


def _clap(rng, sr=SR):
    n = int(0.25 * sr)
    noise = rng.standard_normal(n)
    # filtro paso banda casero
    b = np.convolve(noise, np.ones(4) / 4, "same") - np.convolve(noise, np.ones(30) / 30, "same")
    e = _env(n, 0.001, 0.07)
    for k in (0.010, 0.020):
        e += 0.6 * np.roll(_env(n, 0.001, 0.012), int(k * sr))
    return b * e * 0.5


def _hat(rng, sr=SR):
    n = int(0.06 * sr)
    noise = rng.standard_normal(n)
    h = noise - np.convolve(noise, np.ones(3) / 3, "same")
    return h * _env(n, 0.0005, 0.015) * 0.25


def _pluck(freq, dur=0.32, sr=SR):
    n = int(dur * sr)
    t = np.arange(n) / sr
    s = (np.sin(2 * np.pi * freq * t) + 0.5 * np.sin(4 * np.pi * freq * t)
         + 0.25 * np.sin(6 * np.pi * freq * t) * np.exp(-t * 20))
    return s * _env(n, 0.002, 0.11) * 0.33


def _bass(freq, dur, sr=SR):
    n = int(dur * sr)
    t = np.arange(n) / sr
    s = np.tanh(2.2 * np.sin(2 * np.pi * freq * t))
    return s * _env(n, 0.004, dur * 0.6) * 0.32


def _add(buf, s, t, sr=SR):
    i = int(t * sr)
    if i >= len(buf):
        return
    j = min(len(buf), i + len(s))
    buf[i:j] += s[: j - i]


def _hz(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


# progresión Am - F - C - G (raíces MIDI) y tonos de cada acorde
PROG = [(57, [69, 72, 76]), (53, [65, 69, 72]), (48, [67, 72, 76]), (55, [67, 71, 74])]


def sintetizar(dur, beats, drops, beat_propio=True, vol_pops=1.0, final=None, seed=7):
    """beats: tiempos de beat. drops: lista (t, columna 0/1/2). final: t del cierre."""
    rng = np.random.default_rng(seed)
    buf = np.zeros(int(dur * SR) + SR, np.float32)
    beats = list(beats)
    if beat_propio and len(beats) > 1:
        per = float(np.median(np.diff(beats)))
        kick, clap = _kick(), _clap(rng)
        fin_beat = final if final else dur
        for k, tb in enumerate(beats):
            if tb >= fin_beat:
                break
            bar = k // 4
            root = PROG[bar % 4][0]
            _add(buf, kick, tb)
            if k % 2 == 1:
                _add(buf, clap, tb)
            _add(buf, _hat(rng), tb + per / 2)
            _add(buf, _bass(_hz(root - 12 + 12), per * 0.45), tb)
            _add(buf, _bass(_hz(root), per * 0.4), tb + per / 2)
    # pops por tarjeta: nota del acorde que suena en ese momento
    per = float(np.median(np.diff(beats))) if len(beats) > 1 else 0.5
    t0 = beats[0] if beats else 0
    for t, col in drops:
        bar = int((t - t0 + 1e-3) / per) // 4
        notas = PROG[bar % 4][1]
        nota = {0: notas[2] + 12, 1: notas[0] + 12, 2: notas[1] + 12}[col]
        _add(buf, _pluck(_hz(nota)) * vol_pops, t)
    if final:
        # impacto final
        n = int(1.6 * SR)
        t = np.arange(n) / SR
        boom = np.sin(2 * np.pi * (40 + 60 * np.exp(-t * 6)) * t) * np.exp(-t * 2.2)
        noise = rng.standard_normal(n) * np.exp(-t * 4) * 0.15
        _add(buf, (boom + noise) * 0.9, final)
        for m in (69, 72, 76, 81):
            _add(buf, _pluck(_hz(m), 1.4) * 0.7, final)
    buf = buf[: int(dur * SR)]
    pk = np.abs(buf).max() + 1e-9
    return (buf / pk * 0.89).astype(np.float32)


def guardar_wav(ruta, x, sr=SR):
    import wave
    y = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with wave.open(ruta, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes(y.tobytes())
