# Historia en el mapa — generador de videos

Videos horizontales (1920×1080, 30 fps) de historia contada sobre un mapa animado:
relieve sombreado, reinos de cada época, un imperio que se expande, flechas de campaña,
batallas, ciudades que caen, contador de años, tarjetas de personajes, narración y música.

## Cómo se hace un episodio

```bash
npm install
VOICE=/ruta/es_MX-ald-medium.onnx PY=/ruta/venv/bin/python ./build.sh mongoles
# -> final/mongoles.mp4 y final/mongoles.srt
node render.js mongoles --still 10,60,120   # fotogramas sueltos de prueba -> out/stills
```

El `python` necesita `piper-tts` y `numpy`. Las voces de Piper están en
huggingface.co/rhasspy/piper-voices (se usa `es_MX-ald-medium`).

Pasos del `build.sh`:
1. `tools/script.js` exporta el texto del episodio.
2. `tools/tts.py` narra frase a frase y escribe `out/<ep>/timeline.json` (las escenas duran lo que dura su narración).
3. `render.js` dibuja los fotogramas con `engine/` en Chromium.
4. `tools/audio.py` mezcla voz, música (intensidad por escena) y efectos.

## Escribir un episodio nuevo

Copia `episodes/mongoles.js`. Cada escena tiene `text` (narración), `cam` `[lon, lat, ancho en grados]`
y `year`. Los eventos (`arrow`, `city`, `battle`, `card`, `stat`, `list`, `quote`, `title`, `label`)
se colocan con `s` (escena) y `at` (fracción de la escena, 0 a 1).
Los reinos vecinos salen de los mapas históricos de `data/raw/world_<año>.geojson`; el imperio
protagonista crece con manchas de conquista recortadas a su extensión máxima.

Imágenes: `assets/<ep>/<clave>.jpg` (ver `assets/mongoles/LEEME.txt`).

## Datos y licencias
- Fronteras históricas: [historical-basemaps](https://github.com/aourednik/historical-basemaps) (GPL-3.0), corregidas a mano donde fallan.
- Costas, lagos y ríos: Natural Earth (dominio público), vía `world-atlas`.
- Relieve: teselas Terrarium de AWS Open Data (Mapzen / fuentes de elevación públicas).
- Voz: Piper TTS.

Para regenerar los datos: `python tools/relief.py data/raw/tiles6 data/relief` y `node tools/prep.js`.
