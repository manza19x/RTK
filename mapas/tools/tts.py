"""Narración con Piper: una frase por archivo, y la línea de tiempo de escenas y subtítulos.
Uso: python tools/tts.py <episodio> <modelo.onnx> [length_scale]
Lee out/<ep>/script.json (de tools/script.js) y escribe out/<ep>/voz/*.wav y out/<ep>/timeline.json.
"""
import sys, os, json, re, wave, subprocess
import numpy as np

def squeeze(path, keep=0.3, minlen=0.5, rel_db=-32):
    """Acorta los silencios internos largos (el modelo a veces se queda callado a media frase)."""
    with wave.open(path) as w: sr = w.getframerate(); x = np.frombuffer(w.readframes(w.getnframes()), np.int16).astype(np.float32)
    hop = int(sr * 0.01); n = len(x) // hop
    rms = np.sqrt(np.mean(x[:n * hop].reshape(n, hop) ** 2, axis=1) + 1e-9)
    quiet = 20 * np.log10(rms / (rms.max() + 1e-9)) < rel_db
    out, i = [], 0
    while i < n:
        j = i
        while j < n and quiet[j] == quiet[i]: j += 1
        seg = x[i * hop:j * hop]
        if quiet[i] and (j - i) * 0.01 > minlen:
            k = int(keep * sr) // 2; seg = np.concatenate([seg[:k], seg[-k:]])
        out.append(seg); i = j
    y = np.concatenate(out + [x[n * hop:]])
    # recorta silencio inicial y final
    nz = np.where(np.abs(y) > np.abs(y).max() * 0.02)[0]
    if len(nz): y = y[max(0, nz[0] - int(0.03 * sr)):nz[-1] + int(0.08 * sr)]
    with wave.open(path, 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr); w.writeframes(y.astype(np.int16).tobytes())

from piper_tts import PiperVoice
from piper_tts.config import SynthesisConfig

ep, model = sys.argv[1], sys.argv[2]
ls = float(sys.argv[3]) if len(sys.argv) > 3 else 1.08
root = os.path.join(os.path.dirname(__file__), '..', 'out', ep)
script = json.load(open(os.path.join(root, 'script.json')))
voz = os.path.join(root, 'voz'); os.makedirs(voz, exist_ok=True)
voice = PiperVoice.load(model)
cfg = SynthesisConfig(length_scale=ls, noise_scale=0.5, noise_w_scale=0.35)

LEAD, GAP, TAIL = 0.6, 0.42, 0.7
t = 0.0; scenes = []; subs = []; clips = []
for sc in script['scenes']:
    start = t; t += LEAD
    # frases: punto, interrogación, dos puntos o punto y coma
    split = lambda x: [p.strip() for p in re.split(r'(?<=[.?!:])\s+', x) if p.strip()]
    parts, says = split(sc['text']), split(sc.get('say', sc['text']))
    assert len(parts) == len(says), sc['id']
    for i, p in enumerate(parts):
        f = os.path.join(voz, f"{sc['id']}_{i:02d}.wav")
        raw = f + '.raw.wav'
        with wave.open(raw, 'wb') as w: voice.synthesize_wav(says[i], w, syn_config=cfg)
        squeeze(raw)
        # 48 kHz, cuerpo en graves, sin siseo y algo de compresión
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', raw, '-af',
                        'aresample=48000:resampler=soxr,highpass=f=70,equalizer=f=180:t=q:w=1:g=3,equalizer=f=6500:t=q:w=2:g=-3,acompressor=threshold=0.12:ratio=3:attack=8:release=120,volume=1.4',
                        '-ar', '48000', '-ac', '1', f], check=True)
        os.remove(raw)
        with wave.open(f) as w: d = w.getnframes() / w.getframerate()
        subs.append({'t': round(t, 3), 'd': round(d, 3), 'text': p}); clips.append({'t': round(t, 3), 'f': os.path.relpath(f, root)})
        t += d + GAP
    t += TAIL - GAP + sc.get('pad', 0)
    scenes.append({'id': sc['id'], 'start': round(start, 3), 'dur': round(t - start, 3)})
    print(sc['id'], f'{t - start:.1f}s', len(parts), 'frases')
total = t + script.get('tail', 3)
json.dump({'scenes': scenes, 'subs': subs, 'clips': clips, 'total': round(total, 3)}, open(os.path.join(root, 'timeline.json'), 'w'), ensure_ascii=False, indent=1)
print('total', f'{total:.1f}s')
