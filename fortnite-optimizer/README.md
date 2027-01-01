# COMPETITIVE EXTREME

Mide Fortnite en tu PC, prueba los ajustes uno a uno y conserva solo los que mejoran de forma medible.
Hecho para RTX 5050 + Ryzen 5 5600GT + 32 GB DDR4 + monitor de 100 Hz.

## Empezar

1. Copia la carpeta `fortnite-optimizer` a tu PC y abre `INICIAR.bat` (pide permiso de administrador).
2. Opción 1, **Diagnóstico**: no cambia nada. Arregla primero lo que avise (RAM sin XMP, un solo módulo, monitor conectado a la placa base).
3. Opción 3, **Optimizar**: te guía por todas las pruebas. Son unas 57 capturas, 2 horas o más en total. Puedes parar y seguir otro día.
4. Opciones 7, 8 y 9: activa un perfil. Opción 10: deja todo como estaba.

## Cómo medir bien

- Usa un mapa privado de Creativo y repite siempre la misma ruta: construir, editar y disparar. Dos partidas reales nunca son iguales.
- Dispara a menudo: sin clics puede no haber datos de latencia.
- No cambies de mapa ni de ajustes gráficos entre pasadas. Tras una actualización de Fortnite o del driver, repite con `-Repetir`.
- Para endgames usa el escenario `endgame` en un mapa con mucha gente (tipo zone wars). Con "Medir una partida" puedes registrar endgames reales; sirven de referencia, no deciden ajustes.

## Qué decide y cómo

Cada opción se mide 3 veces, 90 s, en orden intercalado. Un cambio cuenta solo si la mediana varía un 2 % o más
**y** las tres pasadas de un lado superan a las tres del otro. Se miran FPS medios, 1 % low y latencia.
Si algo empeora, se descarta. Aun así, con tan pocas pasadas puede colarse algún falso positivo: la prueba "total" sirve de comprobación final.

| Prueba | Compara |
| --- | --- |
| `energia` | Plan de alto rendimiento |
| `modo-juego` | Modo Juego de Windows |
| `sin-grabacion` | Grabación en segundo plano desactivada |
| `hags` | Programación de GPU por hardware (pide varios reinicios) |
| `gpu-dedicada` | Forzar la RTX 5050 |
| `segundo-plano` | Con y sin tus programas habituales abiertos |
| `limites` | 200, 240 e ilimitado |
| `reflex` | Activado y Activado + Impulso |
| `total` | PC original frente a todo lo conservado |

El 1 % low es la media del 1 % de fotogramas más lentos. El cuello de botella se deduce de cuánto tiempo está ocupada la GPU en cada fotograma: menos del 85 % apunta a CPU o memoria, 95 % o más a la GPU. Es una estimación.

## Perfiles

| | COMPETITIVE EXTREME | TORNEO | NORMAL |
| --- | --- | --- | --- |
| Ajustes de Windows | Todos los que mejoraron | Todos los que mejoraron | Solo Modo Juego, HAGS y GPU, si mejoraron |
| Límite de FPS | El más alto con mejora y sin empeorar nada | Solo sube si mejora el 1 % low | 200 |
| Reflex | El que gane | El que gane | Activado |
| Programas abiertos | Ofrece cerrarlos si se notó | Ofrece cerrarlos | No toca nada |
| Extra | | Comprueba Secure Boot, TPM 2.0 e IOMMU | Grabación y energía como las tenías |

Reflex se cambia a mano en el juego: la herramienta te dice qué poner.

## Seguridad

- Guarda cada valor original antes de cambiarlo, en `datos/`. No borres esa carpeta sin restaurar antes.
- No inyecta nada en el juego. Mide con [PresentMon](https://github.com/GameTechDev/PresentMon), de Intel, con versión fija y huella comprobada.
- No hace overclock, no toca voltajes, no desactiva Defender ni funciones de seguridad y no fuerza el cierre de programas.
- Del archivo de Fortnite solo cambia `FrameRateLimit`, la clave que escribe su propio menú.

## Línea de comandos

```
INICIAR.bat diagnostico
```

```
INICIAR.bat probar -Ajuste energia -Escenario endgame
```

```
INICIAR.bat perfil -Nombre TORNEO
```

Con parámetros, ábrelo desde una consola de administrador. Los tiempos, pasadas, umbral y programas a cerrar están en `config.json`.

Pruebas de la lógica (PowerShell 7, sin Windows ni Fortnite): `pwsh tests/pruebas.ps1`.
