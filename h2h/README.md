# H2H — historial completo entre dos equipos, al ritmo de la música

Video vertical 1080×1920 al estilo "head to head". Arriba hay tres contadores: gana A, empates y gana B.
Cada partido real es una tarjeta que sube por su columna. Al llegar a la línea de golpe,
justo en un beat, suma al contador y desaparece.

## Datos (reales)
- `datos/selecciones.csv` contiene todos los partidos internacionales desde 1872 hasta nov. 2026 (martj42/international_results).
- `datos/laliga.csv` contiene LaLiga desde 1929 hasta mayo de 2025 (jalapic/engsoccerdata).
- Puedes añadir partidos a mano con `"extra"` en el JSON: `{fecha, local, visita, gl, gv, torneo}`.

## Uso
```bash
python3 h2h.py partidos/argentina_brasil.json                         # beat propio a 124 BPM
python3 h2h.py partidos/argentina_brasil.json --cancion tema.mp3 --inicio 45   # al ritmo de una canción
python3 h2h.py partidos/clasico_liga.json --still 10,30               # fotogramas de prueba
```
- `--cancion` detecta los beats de la canción y hace que cada partido caiga en un beat.
  `--inicio` indica en qué segundo de la canción arranca el video.
- `por_tiempo` (en el JSON o con `--por-tiempo`) fija cuántas tarjetas caen por beat: 0.5, 1 o 2.
- Escudos oficiales: pon `escudos/<CODIGO>.png` (por ejemplo `escudos/RMA.png`) y se usa en vez del escudo genérico.
  Las selecciones con banderas dibujadas son ARG, BRA, ESP, POR, FRA, ITA, MEX, GER, NED, COL, ENG, URU y CHI.

Requiere Python 3 con numpy y Pillow, y ffmpeg.
