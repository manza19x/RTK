# Jump for Animals

Juego de Roblox: saltar, atrapar animales, ganar dinero, mejorar el salto y llegar a biomas más altos.
Hay 8 biomas, 64 animales (8 por bioma, uno de cada rareza) y hasta 8 jugadores por servidor.

## Jugar ya
1. Abre `export/JumpForAnimals_v4.rbxl` en Roblox Studio.
2. Pulsa **Play** (F5). Para probar con varios jugadores: pestaña **Test > Clients and Servers > 2 Players > Start**.

En Studio sin publicar no se guarda la partida y sale un aviso en la consola. Para guardar: publica el juego y activa
**Game Settings > Security > Enable Studio Access to API Services**.

## Versión 2
La versión original está en `export/JumpForAnimals_v1_original.rbxl`. Los cambios y lo que falta por comprobar, en `CAMBIOS.md`. El informe de pruebas de la versión 4 está en `INFORME_V4.md`.

## Controles
| | PC | Móvil | Consola |
|---|---|---|---|
| Saltar | Espacio | botón de salto | A |
| Atrapar | mantener E | mantener el botón | mantener X |
| Mejorar salto | Q | botón de abajo | cruceta abajo |
| Menús | 1 a 9 | botones | cruceta (Animales, Índice, Tienda) y Select (Misiones) |

La torre de la derecha muestra tu altura. Toca un bioma para que el salto pare ahí; tócalo otra vez para saltar al máximo.

## Cambiar el juego
Casi todo está en `src/shared/Config.luau`: alturas, ingresos, probabilidades, precios, tiempos de aparición y renacer.
`Config.Especiales` permite cambiar la probabilidad o los ingresos de un animal concreto.

**Alturas:** el marcador va de 0 a 100.000 studs, pero el mundo real mide unos 2.550. Está comprimido a propósito: así se
ve el bioma siguiente desde abajo, el salto dura pocos segundos y no se superan los límites de física de Roblox
(`JumpPower` máximo 1000). La conversión está en `src/shared/HeightMap.luau`.

## Carpetas
- `src/shared`: configuración, fórmulas (`Economy`), alturas, constructor y animador de animales.
- `src/server/Services`: `DataService`, `BiomeService` (genera el mapa), `BaseService`, `SpawnService`, `AnimalService`,
  `InventoryService`, `EconomyService`, `RebirthService`, `JumpService`, `MissionService`, `AchievementService`,
  `WeatherService`, `LeaderboardService`. `Kit` y `Monumentos` construyen el mapa.
- `src/client`: `JumpController`, `AnimalController`, `WorldController`, `DecorController`, `TutorialController`,
  `UIController`, `Componentes`, `Sonidos`.
- `blender`: los 64 animales. `biomas_*.py` son los modelos, `poderes.py` añade armaduras y brillos.
- `export`: `JumpForAnimals_v4.rbxl` (la actual) y las anteriores (`_v3`, `_v2`, `_v1_original`), `animales.rbxmx` y `fbx/`.
- `pagina`: la galería 3D.

## Seguridad y rendimiento
- El cliente solo pide acciones por su nombre. El servidor comprueba argumentos, distancia, dinero y límite de peticiones.
- La altura se vigila en el servidor: quien pase de la que compró vuelve a su base.
- Los perfiles se limpian al cargar y se bloquean por servidor. Si la carga falla, no se guarda encima.
- El servidor no mueve modelos: cada cliente dibuja y anima solo los 44 animales más cercanos,
  y a partir de 110 studs usa modelos de unas 20 piezas en vez de unas 80.

## Volver a generar
```bash
python3 blender/exportar_roblox.py     # animales.rbxmx y Animals.luau
python3 blender/exportar_web.py        # galería
blender -b -P blender/exportar_fbx.py  # FBX (o: pip install bpy && python3 blender/exportar_fbx.py)
rojo build -o export/JumpForAnimals_v4.rbxl
```

## FBX (opcional)
El juego ya funciona con piezas nativas. Si quieres mallas, que pesan menos en móviles:
1. En Studio: **Avatar > 3D Importer**, elige un FBX de `export/fbx` e impórtalo.
2. Crea la carpeta `AnimalesMesh` en `ReplicatedStorage` y mete ahí el modelo con el mismo nombre que el archivo (`Perro`...).
El juego la usa sola. Con las mallas se pierde el material Neon de las partes brillantes. Esto no se ha probado en Studio.

## Pruebas
```bash
rojo build -o juego.rbxl && lune run tests/probar.luau juego.rbxl   # servidor + cliente en un simulador
lune run tests/simulacion.luau                                       # ritmo de la economía
```
El simulador ejecuta los scripts reales, pero no la física, los gráficos ni la red de Roblox. Eso hay que probarlo en Studio.
