#!/bin/bash
# Video completo de un episodio: narración -> fotogramas -> audio -> mp4 final + subtítulos .srt
# Uso: ./build.sh <episodio> [workers]   (PY = python con piper-tts y numpy; VOICE = modelo .onnx)
set -e
cd "$(dirname "$0")"
EP=$1; W=${2:-4}
PY=${PY:-python3}
node tools/script.js "$EP"
if [ -d "audio_in/$EP" ]; then   # narración grabada fuera (ElevenLabs…): audio_in/<ep>/s1.mp3 …
  HF_HUB_DISABLE_XET=1 $PY tools/voz_externa.py "$EP"
else
  $PY tools/tts.py "$EP" "${VOICE:?Falta VOICE=/ruta/a/voz.onnx o audio_in/$EP/}" ${LENGTH:-1.0}
fi
node render.js "$EP" --workers "$W" 2>&1 | grep -v "GL Driver"
$PY tools/audio.py "$EP"
mkdir -p final
ffmpeg -v error -y -i "out/$EP.silent.mp4" -i "out/$EP.wav" -c:v copy -af loudnorm=I=-14:TP=-1.5:LRA=11 -c:a aac -b:a 192k -ar 48000 -shortest -movflags +faststart "final/$EP.mp4"
node -e "
const t=require('./out/$EP/timeline.json'), f=s=>{const h=Math.floor(s/3600),m=Math.floor(s%3600/60),x=(s%60).toFixed(3).padStart(6,'0');return String(h).padStart(2,'0')+':'+String(m).padStart(2,'0')+':'+x.replace('.',',')};
require('fs').writeFileSync('final/$EP.srt', t.subs.map((s,i)=>(i+1)+'\n'+f(s.t)+' --> '+f(s.t+s.d)+'\n'+s.text+'\n').join('\n'));"
echo "FINAL final/$EP.mp4"
