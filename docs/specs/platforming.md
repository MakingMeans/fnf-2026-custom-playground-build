# Los niveles de plataformas

> Estado: programado, pendiente de la prueba del usuario · Última revisión: 25/12/2026

Doce niveles cortos, al estilo de Super Mario World (él, 25/12/2026): **ocho llevan al botón de cada interruptor** (sustituyen a la sala con el botón delante) y **cuatro están a la entrada de los castillos
amarillos con un key item**. Cada uno se pasa una vez y ya no vuelve a salir. No dan estrellas.

| Nivel | Dónde | Qué tiene |
|---|---|---|
| `w1`, `w2`, `w4`, `w5`, `w8`, `w9`, `w10`, `wl` | Los interruptores amarillo, verde, rojo, azul, naranja, morado, marrón y negro (`palacio` de cada mundo) | Al final, el botón: los bloques de ese color se llenan y sale su carta |
| `uprising` | The Uprising (W1X, `x1-4`) | Al final, la puerta: se abre el menú de la canción |
| `cataclysm` | Cataclysm (W2X, `castillo`) | **Imposible sin el interruptor negro**: dos huecos que solo se cruzan sobre sus bloques |
| `chaos` | World of Chaos (W3X, `castillo`) | La puerta |
| `hakurei` | Hakurei II (Lost World, `castillo`) | Un camino largo y sin peligro al final, con la escena de Raymond |

## Reglas (invariantes)

- **Caer no cuesta nada**: fundido y otra vez al principio. No hay vidas, enemigos ni tiempo.
- **Se puede salir cuando se quiera** (ESC: seguir, volver al principio o salir) y dejarlo para otro día.
- **Los interruptores pulsados ayudan**: los bloques de su color son de verdad en todos los niveles; los demás, solo su contorno. Ningún nivel, menos Cataclysm, necesita uno.
- Hasta pasar el nivel no se llega a la canción del castillo. Si el castillo ya estaba ganado (partidas de antes), no sale.
- En Cataclysm, tras dos caídas, una frase dice que falta algo.
- Las teclas son suyas, en Opciones → Controles → PLATFORMING: mover (A y D, o flechas), bajar, saltar (ESPACIO o Z) y correr (SHIFT o X). También con mando.

## La escena de Hakurei II

En el tramo final, un camino en el que no se puede morir: BF se para, entran barras negras arriba y abajo y llega Raymond andando, dibujada como en SMW. Dice cuánto le molesta que él siga en pie, se va por donde
vino y salta al vacío. Las frases, `platform_hakurei` en `raymond/script.json`; cada una puede llevar una postura (`idle`, `front`, `back`, `up`).

## Cómo se mueve BF

`PlatformWorld` va a 60 pasos por segundo y en enteros (1/256 de píxel): el mismo botón en el mismo paso da siempre lo mismo, y por eso se puede comprobar solo. Aguanta el salto unos pasos después del borde
(`LATE`) y lo recuerda si se pulsa un poco antes de tocar el suelo (`EARLY`). Las piezas: suelo, tablas, bloques de color, muelles, plataformas que se mueven, que se rompen, que parpadean, y troncos.

## Archivos

| Archivo | Papel |
|---|---|
| `source/backend/platform/PlatformWorld.hx` | El movimiento, las piezas y las caídas. Sin nada de dibujo |
| `source/backend/platform/PlatformLevels.hx` | Qué nivel toca en cada sitio, cuáles se han pasado y qué colores están puestos |
| `source/states/PlatformState.hx` | La pantalla: cámara x4, fondo, suelo, piezas, menú, botón y carta, puerta y la escena de Raymond |
| `source/states/OverworldState.hx` | `enterPlatform`, `backFromPlatform` y la puerta de los castillos, antes del menú de la canción |
| `assets/shared/data/platform/*.json` | Los niveles, de `tools/build_platform_levels.py` |
| `tools/platform_check/check.py` | Busca solo, con el mismo `PlatformWorld`, cómo pasar cada nivel, y comprueba que Cataclysm no se puede sin el negro |
| `tools/build_platform_tiles.py`, `build_platform_backs.py`, `build_platform_art.py` | El suelo de cada tema, los fondos y las piezas, BF, Raymond y los sonidos |
| `assets/shared/images/platform/`, `sounds/platform/`, `music/platform/` | Lo que generan. La música la eligió él; `tools/story_music.py`, `PLATFORMS` |

Música (él, 25/12/2026):

| Nivel | Tema | De |
|---|---|---|
| `w1`, `w2` | Sunny Milk (camino), Koishi (camino) | Hero of Ice Fairy |
| `w4`, `w8`, `w9`, `w10` | Fábrica kappa, Suika, Doremy, Bosque de la Magia | Hero of Ice Fairy |
| `w5` | Basement | Power Star Archives |
| `wl`, `chaos` | parallax, hollow | Vs Sonic.exe |
| `uprising` | avulsion (también es la del game over de Avulsion) | Friday Night Dustin' |
| `cataclysm` | Persecución, parte 2 | Hero of Ice Fairy |
| `hakurei` | petal_drift | Hakurei II |

Partida: `platformsDone` (los cuatro de los castillos; los de los interruptores se saben por la carta). En `ProgressSetter.STORY_FIELDS`.

## Cómo se prueba

- Jugarlos: `herramientas.bat`, 3, y el nombre del nivel (`w1`, `cataclysm all`...); `camino`, la escena de Hakurei II. O `eventos.bat`, grupo PLATAFORMAS, desde el mapa.
- `python tools/platform_check/check.py`: todos se pasan, y Cataclysm solo con el negro. Repetirlo al tocar un nivel o el movimiento.
- `-platform <nivel> -platform-demo <solución>`: BF lo juega solo con lo que encontró ese programa (`docs/guides/testing.md`).

## Historial

- 25/12/2026: la escena de Raymond en Hakurei II se quedaba parada con las barras puestas (nadie movía a Raymond); y en `w2`, una tabla pasaba por encima de dos bloques amarillos.
- 25/12/2026: hechos los doce. Los temas, los fondos y la música, elegidos por él sobre maquetas.
