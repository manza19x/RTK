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
- **Misiones diarias, 16 logros, 18 títulos y premios por completar cada bioma.** Dan estrellas, que no se compran.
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
