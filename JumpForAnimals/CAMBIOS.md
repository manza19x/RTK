# Cambios de la versión 3

Copias anteriores: `export/JumpForAnimals_v2.rbxl` y `export/JumpForAnimals_v1_original.rbxl`.
Se conservan los 8 biomas, los 8 animales por zona, alturas, precios, probabilidades, ingresos y ritmo de la partida.
Partió del proyecto de la versión 2 de este repositorio, no de un archivo editado en Studio.

## Qué hay de nuevo
- **Animales:** lomo y cráneo redondeados, y según la especie pecho, cadera, vientre, muslos, sonrisa, orificios y párpados. Un gesto
  propio para cada uno de los 64 (`src/shared/Gestos.luau`). Al acercarte saltan, dan una vuelta o reculan.
- **Lobby:** plaza circular, fuente con tigre dorado, ocho caminos, tienda, probador, laboratorio de fusiones, campamento de
  eventos, clasificaciones, señales 3D, setos y arboledas. Los mostradores abren los menús.
- **Captura:** partículas por bioma, etiqueta "¡NUEVO!", presentación de 3,4 s para Mythic o mejores (también Rainbow y Galaxy)
  al estrenarlos. Se salta tocando y se apaga en Ajustes. Contador de los que faltan en el bioma actual.
- **Inventario:** buscador, filtros por rareza, bioma y mutación, orden, favoritos (no se venden ni fusionan), reservados
  (no entran en "Vender repetidos"), confirmaciones y vista previa de la fusión.
- **Estilo:** 7 estelas, 6 aterrizajes, 6 skins de base, títulos con brillo animado y animal acompañante. Solo cambian el aspecto.
- **Eventos cooperativos** cada 8 a 11 minutos: meteoritos, eclipse, cristales, aurora y gigantes. Meta de equipo según los
  jugadores conectados; cobra quien aporta 3 o más. Cada uno da estrellas, dinero y un cosmético exclusivo.
- **Aspecto:** nubes con volumen, hierba y copas que se mecen, cascadas con espuma, luz propia por evento y líneas de velocidad.
- **Calidad:** Auto, Baja, Media y Alta. Auto empieza en Media si la pantalla es táctil y baja sola si va por debajo de 40 FPS.

## Optimización
- El mapa pasa de 7.749 a 6.133 piezas. Los studs sueltos y la hierba los crea cada cliente, solo cerca (0, 150 o 300 piezas según calidad).
- Los animales cercanos tienen más piezas que antes (5.215 entre los 64, antes 4.542). Los lejanos usan un modelo simple.

## Datos guardados
Misma clave (`perfil_v1_`). Las partidas de las versiones 1 y 2 cargan enteras y lo nuevo empieza con valores por defecto.

## Probado
Simulador propio de Roblox en Lune (`tests/probar.luau`), sobre el `.rbxl` entregado: **427 pruebas bien, 0 mal** (422 si no se le pasa carpeta de salida: cinco van con las escenas de eventos). Lo nuevo:
- Carga de una partida de la versión 2 y limpieza de datos falsos.
- Favoritos y reservados protegidos; el total que se enseña es el que se vende.
- Compra de cosméticos, los de evento no se compran, acompañante solo si es tuyo.
- Los cinco eventos de principio a fin: a distancia no cuenta, pagan una vez, sin meta no hay premio, y el cliente limpia lo dibujado.
- 64 gestos distintos que mueven partes que existen.
- La presentación devuelve la cámara; en calidad Baja no hay studs, hierba ni sombras.
- Economía (`tests/simulacion.luau`): mismo ritmo que la versión 2, unos 201 min hasta la Dimensión Secreta sin renacer.
- Selene: 0 errores y 0 avisos. Pantallas, lobby y eventos revisados en imágenes.

## Falta comprobar en Roblox Studio
Nada de esto se ha abierto todavía en Roblox.
- FPS reales en celular y tableta, y que Auto baje de calidad cuando toca.
- Luz, sombras, partículas, transparencias y texturas de studs.
- Tacto del salto, escribir en el buscador con teclado de pantalla y uso con mando.
- Eventos, estelas y acompañantes con varios jugadores de verdad.
- Guardado real y clasificaciones: necesitan el juego publicado.

---

# Cambios de la versión 2

Copia del original: `export/JumpForAnimals_v1_original.rbxl`.
Se conservan alturas, posiciones de las islas, precios, probabilidades, rarezas e ingresos base.

## Qué hay de nuevo
- **Mapa:** los 8 biomas rehechos, con tres monumentos propios cada uno (la Pradera tiene ocho sectores), acantilados,
  cascadas, senderos y plazas. Aspas, planetas, lava, cristales y rocas se mueven. Caen meteoros en el Volcán.
- **Animales:** cabezas más grandes y mejillas en las zonas 1 a 4. Pasean por su zona, se paran y te miran si te acercas,
  parpadean, y vuelan hacia quien los atrapa.
- **Mutaciones:** Golden x2, Diamond x4, Rainbow x8, Galaxy x20.
- **Fusión:** 4 iguales de la mochila dan 1 con la mutación siguiente.
- **Clima:** cinco tipos, cada 3 a 5 minutos. **Estampidas:** un bioma recibe solo Epic o mejores durante un minuto.
- **Misiones diarias, 16 logros, 19 títulos y premios por completar cada bioma.** Dan estrellas, que no se compran.
- **Bases:** 5 aspectos por nivel, pedestales, cartel con nombre y avatar, luces y 8 decoraciones por estrellas.
- **Clasificaciones mundiales:** altura, dinero por segundo y animales. En la plaza y en el menú.
- **Tutorial** de 4 pasos. Quien ya había jugado no lo ve.
- **Salto:** ondas al despegar y aterrizar, doble estela, más campo de visión, línea de altura máxima, cartel del próximo
  destino y celebración de récord.
- **Interfaz:** iconos 3D, degradados, contador animado, avisos rojos y distribución propia para pantallas de celular.
- **Luz:** cada bioma tiene su ambiente y se mezcla poco a poco al subir.

## Datos guardados
Se usa la misma clave (`perfil_v1_`). Las partidas antiguas se cargan enteras y los campos nuevos empiezan en cero.

## Probado (simulador de Roblox en Lune, `tests/probar.luau`)
- Arranque de servidor y cliente sin errores, y creación de todas las pantallas.
- Migración de una partida de la versión 1 y limpieza de datos falsos.
- Compras, cobros, ventas, fusión, misiones, logros, títulos, premios de bioma, decoraciones y renacer.
- Que el servidor rechaza peticiones inventadas, repetidas, a distancia o demasiado rápidas.
- Probabilidades de mutación (200.000 tiradas), efectos de cada clima, estampida y límites del paseo.
- Vigilancia de altura, tutorial, codificación de clasificaciones, guardado al salir y liberación de la base.
- Que cada nivel de salto llega al bioma que le toca.

## Falta comprobar en Roblox Studio
- Rendimiento real (los 60 FPS), sobre todo en celulares. El mapa tiene unas 7.700 piezas.
- Aspecto final de luz, sombras, partículas y texturas de studs.
- Tacto del salto, la cámara y los controles en móvil y consola.
- Animación de captura (usa `ScaleTo` con soldaduras) y paseo con varios jugadores a la vez.
- Fotos de avatar y clasificaciones mundiales: necesitan el juego publicado y con acceso a la API.
- Sonidos: son los que trae Roblox. No hay música.
- Los FBX importados como mallas.
- El tipado estricto está escrito, pero aquí no se pudo pasar el comprobador de tipos de Studio.
