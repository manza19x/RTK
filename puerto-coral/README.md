# Puerto Coral

Juego 3D de mundo abierto en el navegador (Three.js r128): una isla tropical con ciudad,
playa, tráfico, peatones, policía, ciclo de día y noche y una historia de seis misiones.

Abre `index.html` (necesita conexión para cargar Three.js y las fuentes).

## Controles
- **WASD**: moverse / conducir · **Ratón**: mirar y apuntar · **Clic**: disparar
- **F**: subir o bajar del coche · **Shift**: correr / turbo · **Espacio**: saltar / freno de mano
- **1 2 3** o rueda: arma · **Enter**: pasar diálogo · **Esc / P**: pausa y mapa
- En móvil aparecen joystick y botones táctiles.

## Archivos
- `js/core.js` utilidades, entrada, audio sintetizado
- `js/world.js` render, cielo, océano, ciudad, colisiones
- `js/actors.js` personas, coches, tráfico
- `js/combat.js` armas, efectos, policía, objetos
- `js/story.js` misiones y diálogos
- `js/main.js` jugador, cámara, HUD y bucle
