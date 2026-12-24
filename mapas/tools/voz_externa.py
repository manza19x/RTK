"""Usa una narración grabada fuera (ElevenLabs, voz propia…): un archivo por escena.
Uso: python tools/voz_externa.py <episodio>
Lee audio_in/<ep>/<escena>.(mp3|wav|m4a) y out/<ep>/script.json; escribe out/<ep>/voz/*.wav y out/<ep>/timeline.json.
Los subtítulos se colocan frase a frase con faster-whisper si está instalado (si no, por longitud del texto).
"""
import sys, os, json, re, wave, subprocess
import numpy as np

ep = sys.argv[1]
here = os.path.dirname(os.path.abspath(__file__))
root = os.path.join(here, '..', 'out', ep)
src = os.path.join(here, '..', 'audio_in', ep)
script = json.load(open(os.path.join(root, 'script.json')))
voz = os.path.join(root, 'voz'); os.makedirs(voz, exist_ok=True)

def find(sid):
    for ext in ('mp3', 'wav', 'm4a', 'ogg', 'flac'):
        p = os.path.join(src, f'{sid}.{ext}')
        if os.path.exists(p): return p
missing = [s['id'] for s in script['scenes'] if not find(s['id'])]
if missing: sys.exit('Faltan audios: ' + ', '.join(missing) + f'  (en {src})')

model = None
def words_of(path):
    global model
    try:
        from faster_whisper import WhisperModel
    except ImportError:
        return None
    if model is None: model = WhisperModel('small', device='cpu', compute_type='int8')
    pcm = np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', path, '-f', 'f32le', '-ac', '1', '-ar', '16000', '-'], capture_output=True, check=True).stdout, np.float32)
    segs, _ = model.transcribe(pcm, language='es', word_timestamps=True)
    return [(w.word.strip(), w.start, w.end) for s in segs for w in s.words]

letters = lambda s: len(re.sub(r'[^\wáéíóúñü]', '', s.lower()))
split = lambda x: [p.strip() for p in re.split(r'(?<=[.?!:])\s+', x) if p.strip()]
LEAD, TAIL = 0.6, 0.8
t = 0.0; scenes, subs, clips = [], [], []
for sc in script['scenes']:
    sid = sc['id']; out = os.path.join(voz, f'{sid}.wav')
    # sin silencios al principio y al final, 48 kHz mono
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', find(sid), '-af',
                    'silenceremove=start_periods=1:start_threshold=-45dB,areverse,silenceremove=start_periods=1:start_threshold=-45dB,areverse,highpass=f=60,aresample=48000',
                    '-ac', '1', '-ar', '48000', out], check=True)
    with wave.open(out) as w: d = w.getnframes() / w.getframerate()
    start = t; t += LEAD
    clips.append({'t': round(t, 3), 'f': os.path.relpath(out, root)})
    parts = split(sc['text'])
    # frontera de cada frase según la proporción de letras dichas
    tot = sum(letters(p) for p in parts); bounds = [0.0]; acc = 0
    for p in parts[:-1]: acc += letters(p); bounds.append(acc / tot)
    ws = words_of(out)
    def time_at(frac):
        if not ws: return frac * d
        cum = 0; total = sum(letters(w[0]) for w in ws) or 1
        for w, s, e in ws:
            if cum / total >= frac - 1e-6: return s
            cum += letters(w)
        return d
    times = [time_at(b) for b in bounds] + [d]
    for i, p in enumerate(parts):
        subs.append({'t': round(t + times[i], 3), 'd': round(max(0.5, times[i + 1] - times[i] - 0.05), 3), 'text': p})
    t += d + TAIL + sc.get('pad', 0)
    scenes.append({'id': sid, 'start': round(start, 3), 'dur': round(t - start, 3)})
    print(sid, f'{d:.1f}s de voz', 'con alineación' if ws else 'sin alineación')
total = t + script.get('tail', 3)
json.dump({'scenes': scenes, 'subs': subs, 'clips': clips, 'total': round(total, 3), 'voice': 'externa'}, open(os.path.join(root, 'timeline.json'), 'w'), ensure_ascii=False, indent=1)
print('total', f'{total:.1f}s')
