# Historial del proyecto

Qué se hizo y cuándo, en una línea por cambio. El detalle técnico está en las specs (`docs/specs/`); los commits,
en `git log`. Fechas en dd/mm/aaaa.

## Base

| Fecha | Commit | Cambio |
|---|---|---|
| — | `3af9163` | Psych Engine 1.0 (pre-release, `5c67ced`) con scripts de compilación |
| — | `d2df9d4` | Fuera semanas 1-7 y Weekend 1 (charts, personajes, stages hardcodeados, logros) |
| 13/09/2026 | `30f1cb8` | Overworld estilo SMW sustituye al modo historia |

## Overworld y editor

| Fecha | Commit | Cambio |
|---|---|---|
| 09/11/2026 | | Validación del grafo (`checkWorld`, `simulateReachable`) |
| 10/11/2026 | `20a4420`, `1c5975b`, `9ad8830` | Sensación SMW (revelado, mosaico de fondo), submundos, salidas, ESC al menú, posición guardada; editor bloque A (enlazar, curvas, avisos, deshacer) |
| 12/11/2026 | `277ddc3`, `c54743a`, `076e3a7` | Warps en pareja, unir mundos desde el editor; dos revisiones (rendimiento, pila, simulación de partida) |
| 13/11/2026 | `ed10096`, `ac72878` | Reglas avanzadas (`needLevels`, atajos, salida secreta), iris, grupos, caminos en L; isla piloto |
| 14/11/2026 | `c13d703`, `bd3d54c` | world1 (yararara), Last Course y Bad Day, estrellas y tuberías de Mario's Madness |
| 14/11/2026 | | chaos, endless-us, World of Chaos; arte del mundo 1 (isla de MM), nadar y trepar, sonidos del mapa, rótulos de canción |
| 15/11/2026 | `2eecd14` | Capas del editor, copiar/pegar/mover, pendientes, piezas, carreteras automáticas (`OverworldTerrain`), star_world, biblioteca de decorados |
| 15-16/11/2026 | `eddb8c0`, `4e168ed` | Tienda de Gaster, llaves, EXP, pausas propias, sprites de nodo de SMW, textos del jugador en inglés |
| 16/11/2026 | `89e946b` | Orden por altura en el mapa; los desplegables ya no dejan pasar el clic |

## Canciones de Freeplay

| Fecha | Commit | Cambio |
|---|---|---|
| 17-18/11/2026 | `c8e2a65` | 13 canciones de cinco mods (Sonic.EXE, Mario's Madness, Hakurei, Gorefield, Dustin'), castillos SMW con número, BF encima de nodos; correcciones tras la primera prueba |

## Diciembre

| Fecha | Commit | Cambio |
|---|---|---|
| 05/12/2026 | `5877444` | Mapa al estilo Mario's Madness (marco, mosaico, fuentes, ritmo) y pantalla de códigos de Gorefield |
| 05/12/2026 | `e62ce8c` | Mundo 2 (bosque), mundos 3-7, niveles de prueba de 3 s, música de Touhou con bucles, castillos con cartel, BF centrado |
| 05/12/2026 | `e62ce8c` | Minijuego danmaku (8 jefes), EXTRAS, controles DANMAKU, interfaz de Touhou Tales of Danmaku, campo agrandado, victoria sin menú |
| 05/12/2026 | `e62ce8c` | Documentación reorganizada para ASDD (`docs/README.md`, `docs/specs/`, `docs/guides/`, `docs/history/`) |
| 06/12/2026 | `e62ce8c` | Danmaku: balas, disparos de BF, pausa, game over, STAGE CLEAR y sonidos de menú de ToD; con 0 vidas se sigue jugando; `-dm-menu`; maquetas de enemigos nuevos con piezas de ToD y de tres jefes propios con su estilo |
| 06/12/2026 | `e62ce8c` | Danmaku: enemigos nuevos de ToD en los castillos, balas `bean`/`dart`/`star`/`laser`, gravedad, rebote y partirse, tercer ataque nuevo de cada jefe, efectos del jefe de ToD |
| 06/12/2026 | `e62ce8c` | Danmaku: objetos de poder y puntos de ToD (pequeños y grandes), 4/4 de poder alcanzable en cada nivel; jefes, enemigos antiguos, BF y micrófono redibujados con el estilo de ToD; enemigos antiguos y de ToD mezclados, rutas `sine`/`swoop`; ataques reequilibrados por castillo |
| 06/12/2026 | `e62ce8c` | Danmaku: hitbox de ToD (radio 1, punto blanco y aspas cian) en vez del choque por píxeles; deathbomb de 0,15 s; maquetas de los sprites nuevos y de tres propuestas de BF (`art/mockups/`) |
| 06/12/2026 | `e62ce8c` | Danmaku: vuelven el BF del mapa trepando y sus micrófonos de siempre, que suben con él al ganar (fuera el BF propio de estilo ToD); hitbox centrada en una esquina de píxel en medio de BF, con el choque medido desde el mismo punto |
| 07/12/2026 | | Reestructuración de mundos (W0-W10), paso 1: mundo principal `world0` (hub de MM con 10 tuberías grises); un warp solo se abre por su pareja si BF ya ha estado en ese mundo (`overworldVisited`) |
| 07/12/2026 | | Reestructuración, paso 2: W1 con la tubería gris abierta hacia world0 y la salida norte a world4; el bosque pasa de world2 a world4; borrados world3-7 y star_world |
| 07/12/2026 | | Reestructuración, paso 3: W2, el desierto (`world2`, boceto del usuario) con su tienda de Gaster (`gaster_w2`); las tiendas sin llave se abren con su animación |
| 07/12/2026 | | W2 rehecho según la corrección del usuario (paredes altas, cañón con puente, castillo clásico); modo explorar del mapa (`ow_explore`); validación: una sola tubería gris por mundo, hacia world0 |
| 07/12/2026 | | W2: puente de tablones de madera dibujado sobre el cañón (camino `move: 'bridge'`, nuevo: sin escalera encima ni BF trepando); fuera las rocas junto a la escalera de la meseta (repartidas por el mapa). W0: meseta más larga por la derecha (432 px de ancho) y tuberías centradas; sin medias rocas bajo las tuberías |
| 07/12/2026 | | Vistas previas de `art/world_previews/` sacadas del juego (`tools/world_preview.py`); las tuberías ya no suenan (fuera `pipe.ogg`); modo explorar sin texto, con cuatro flechas en los bordes; W2 sin decorados bajo el vacío de la tienda |
| 07/12/2026 | | Reestructuración, paso 4: W3, el subterráneo (`world3`, boceto del usuario): columnas y pilares sobre el vacío, puentes de tablones con curvas (`World.bridge`), castillo final con `crystal`, tienda `gaster_w3` |
| 07/12/2026 | | W3 corregido: se llega por la tubería verde del pilar del centro, la gris va junto a `w3-5` y los caminos de la columna de la derecha van en curva |
| 07/12/2026 | | Puentes: su madera es un terreno propio (`OverworldTerrain.BRIDGE`): caminos normales sin escalera encima y BF anda (fuera `move: 'bridge'`); tarima sin rayas negras (parecía una escalera); W2 usa el puente de `world_kit`. W3: fuera el cruce del bloque de abajo, caminos de la derecha simétricos (rectos con curvas). `-shot -walk` escribe `world_shot_anims.txt` |
| 07/12/2026 | | Reestructuración, paso 5: W4 retocado (anillo del lago con curvas, cruce sin círculo, tienda `gaster_w4`, tubería gris, torre `l4`, estrella a W5, IDs `w4-N`) |
| 07/12/2026 | | Reestructuración, paso 6: W5, W6 y W7, copias del bosque, las estrellas y la torre de Mario's Madness (`tools/build_mm_worlds.py`): sus capas como terreno, nubes y muro delante de BF, cielo animado; caminos invisibles sobre arcoíris y alfombra |
| 07/12/2026 | | Reestructuración, paso 7: W8, el infierno (`build_world8.py`, palacio rojo, tienda `gaster_w8`) y W9, la fortaleza (`build_world9.py`, palacio azul, tienda `gaster_w9` solo por la tubería gris); carteles 8 y 9 del castillo de SMW dibujados; `World.trapezoid` y `World.capsule` |
| 07/12/2026 | | Jefes repartidos por los mundos nuevos (metronome → W6 como Star Metronome con campo `stars`, maestro W7, drum W8, amp W9; W5 sin jefe), carteles `castle` al día y Extras en el orden de los mundos |
| 07/12/2026 | | Puentes de SMW (`smw_bridge_h`/`smw_bridge_v`, `tools/build_bridge_sprites.py`) pintados por el juego en los caminos sobre agua, lava o aire: se revelan con el camino y BF anda por ellos; fuera los puentes de tablones del terreno (W2, W3 y W8; `World.bridge` borrado) y el arco de W3 en esquinas rectas. Tuberías, castillos, casas y palacios con la base justo bajo los pies de BF, sin plataforma debajo. ENTER en lo que no es un nivel ya no suena. Release recompilada |
| 07/12/2026 | | Escaleras de SMW (`smw_ladder` en paredes marrones, `smw_holds` en las de piedra) en vez de la dibujada; puente vertical sin las filas negras que lo cortaban (`smw_bridge_v` de 14x6) y pilares del horizontal nunca cortados (orillas de W3 y W8 a múltiplos de 8); niveles pequeños sobre los puentes; plataforma redonda bajo cada estructura (como la de un nivel, radio 9, 2 px más arriba); peldaños y agarres centrados en el tramo; el arco de W3 sobre tres pilares de la fortaleza (con su gris original, un punto más azul para que cuente como aire: `OverworldTerrain.BACKDROP_COLORS`), con `w3-1` en x = 176 y la pata derecha en x = 288; BF siempre por encima del vacío de la tienda. `tools/build_bridge_sprites.py` pasa a `build_road_sprites.py` |
