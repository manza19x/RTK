# Informe de pruebas de la versión 4

**Qué se probó:** el archivo entregado, `export/JumpForAnimals_v4.rbxl`, en un simulador propio de Roblox (Lune) con servidor, un cliente y dos jugadores.
**Resultado:** 591 pruebas bien y 0 mal, cuatro veces seguidas. Selene: 0 errores y 0 avisos.
**Qué NO se probó:** nada se ha abierto en Roblox Studio ni en un aparato real. Ver el último apartado.

| Lo que pediste comprobar | Cómo se comprobó | Resultado |
|---|---|---|
| Todos los biomas alcanzables | Cálculo del salto de cada bioma al siguiente y a las 97 islas; cada paso de los 7 parkour y de la torre | Bien |
| Ningún animal dentro de objetos | 264 apariciones y más de 3.000 posiciones de paseo medidas contra las piezas del mapa | 0 casos |
| Recuperar el progreso | Partidas de las versiones 1, 2 y 3; salir y volver a entrar; datos dañados | Bien |
| Interfaces sin solaparse en móviles | HUD con todas las cajas abiertas, en 9 tamaños de pantalla (4 de celular, 3 de tableta y 2 de PC), dejando libres la palanca y el botón de salto | 0 solapes |
| Favoritos protegidos | Vender, vender repetidos, fusionar y renacer | No se pierde ninguno |
| Eventos con varios jugadores | Los 7 eventos con dos jugadores: meta doble, cobra solo quien aporta y uno se va a mitad | Bien |
| Rendimiento estable | Solo una parte: ver abajo | Sin medir en un aparato |

## También se comprobó
- Anillos cruzados a gran velocidad, por fuera y con teletransporte; aterrizaje perfecto y caer al lado; los 40 coleccionables y los 14 cofres.
- Contrarreloj: ir directo a la meta o hacer un tiempo imposible no cuenta. Carrera: sola se cancela y con dos se corre.
- Construir encima de otra cosa, fuera del jardín, sin desbloquear o sin estar en tu base: rechazado.
- Todos los paneles se abren y ningún botón está sin función.
- La plataforma móvil lleva al jugador, y la pantalla de carga se quita sola aunque algo falle.

## Rendimiento: lo que se sabe
- El mapa tiene 6.856 piezas (6.133 en la versión 3 y 7.749 en la 2).
- Seguir a 8 jugadores cuesta al servidor unos 2 ms por segundo de juego, medido en el simulador.
- Anillos, dianas, coleccionables, mariposas y efectos los crea cada aparato solo cerca, y varios se apagan en calidad Baja.

## Economía
- Sin explorar, el ritmo es idéntico al de la versión 3: unos 201 min hasta la Dimensión Secreta.
- Explorando sin parar baja a unos 154 min (supone 22 segundos de ingresos extra por minuto).

## Falta comprobar en Roblox Studio
1. FPS en celular y tableta.
2. La postura de caída y la cámara con avatares reales, sobre todo R6 y avatares con piezas raras.
3. Que las plataformas móviles se sientan suaves con la física de verdad.
4. El modo construcción tocando la pantalla y con mando.
5. Una carrera y una expedición con amigos.
6. Guardado real y clasificaciones, con el juego publicado.
