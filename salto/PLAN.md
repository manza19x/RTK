# Short: el salto desde el borde del espacio

Vertical 1080x1920, 30 fps, 30-45 s. Three.js por código, sin modelos ni medios descargados.
Personaje original: no es un retrato de Felix Baumgartner ni usa marcas.

## Datos comprobados
- 14 de octubre de 2012, Roswell (Nuevo México, EE. UU.). Salida desde 38.969 m (FAI).
- Velocidad máxima 1.357,6 km/h, Mach 1,25 (FAI y Red Bull).
- Caída libre de unos 4 min 20 s; aterrizó de pie.
- Giró sin control unos segundos y se estabilizó. El visor se empañó durante la caída.
- En 2014 Alan Eustace superó la altura: no decir que "sigue siendo" el salto más alto.

## Estado
- Hecho: ficha del personaje y una imagen de prueba (4 rondas).
- Hecho: 24 tomas (`video.js`), sonido (`sonido.py`). Render: `node graba.js tramo 0 1 cuadros` y ffmpeg.

`node foto.js ficha hero` vuelve a dibujar las dos imágenes.
