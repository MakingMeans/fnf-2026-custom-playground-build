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
| 15/12/2026 | | Ourple Guy en `fp_ourple` (`ourple.py`, `OurpleStage`): Lore, Midnight, Dismantle, Terminated y Bite, con HUD y flechas pixel rehechos, personajes `ourple-*` y el ratón de Bite (puertas y luces) |
| 15/12/2026 | | Bikini Horrors en `fp_bikini_horrors` (`bikini_horrors.py`, `BikiniStage`, `BikiniHUD`, `BikiniPauseSubState`): Powerscaling, Paracetamol, Rempalago (6 teclas de verdad desde el paso 1841, sección "6 KEYS" en Controles), Trick or Trouble (semáforo con ESPACIO, notas trampa) y SteamUnlocked (batalla de Isaac, 5 corazones) |
| 15/12/2026 | | Memoria de la tercera tanda: personajes cargados en otro hilo antes de salir (`LazyCharacters`), escenarios por partes, `Paths.forceGPUCaching` en Bikini Horrors; `run_songtest.ps1` mide el pico de memoria; `Note.hx` ya no recarga el splash con `splashSkin: ""` |
| 15/12/2026 | | Cat Patella en `fp_gorefield` (`CatPatellaStage`); Dictator (`SecretStage`, notas de bala) y Demise (`DemiseStage`, subterráneo y cinemática cargados por partes) en `fp_mario_madness`; subtítulos de Mario's Madness en `MarioStage` |
| 15/12/2026 | | `docs/CANCIONES.md` pasa a registro de canciones: estado de revisión (anotada, programada, revisada, lista), duración, dificultad calculada del chart, mecánicas y mundo (ninguna en el mapa) |
| 15/12/2026 | | Sonic.exe (extras): You Can't Run (parte pixel, Phantom Note), Fight or Flight (barra de miedo) y Fatality (escritorio y ventanas de error dentro del juego, sin mover la ventana) en `fp_sonic_exe` (`sonic_exe_extras.py`) |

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
| 07/12/2026 | `892f261` | Reestructuración de mundos (W0-W10), paso 1: mundo principal `world0` (hub de MM con 10 tuberías grises); un warp solo se abre por su pareja si BF ya ha estado en ese mundo (`overworldVisited`) |
| 07/12/2026 | `892f261` | Reestructuración, paso 2: W1 con la tubería gris abierta hacia world0 y la salida norte a world4; el bosque pasa de world2 a world4; borrados world3-7 y star_world |
| 07/12/2026 | `892f261` | Reestructuración, paso 3: W2, el desierto (`world2`, boceto del usuario) con su tienda de Gaster (`gaster_w2`); las tiendas sin llave se abren con su animación |
| 07/12/2026 | `892f261` | W2 rehecho según la corrección del usuario (paredes altas, cañón con puente, castillo clásico); modo explorar del mapa (`ow_explore`); validación: una sola tubería gris por mundo, hacia world0 |
| 07/12/2026 | `892f261` | W2: puente de tablones de madera dibujado sobre el cañón (camino `move: 'bridge'`, nuevo: sin escalera encima ni BF trepando); fuera las rocas junto a la escalera de la meseta (repartidas por el mapa). W0: meseta más larga por la derecha (432 px de ancho) y tuberías centradas; sin medias rocas bajo las tuberías |
| 07/12/2026 | `892f261` | Vistas previas de `art/world_previews/` sacadas del juego (`tools/world_preview.py`); las tuberías ya no suenan (fuera `pipe.ogg`); modo explorar sin texto, con cuatro flechas en los bordes; W2 sin decorados bajo el vacío de la tienda |
| 07/12/2026 | `892f261` | Reestructuración, paso 4: W3, el subterráneo (`world3`, boceto del usuario): columnas y pilares sobre el vacío, puentes de tablones con curvas (`World.bridge`), castillo final con `crystal`, tienda `gaster_w3` |
| 07/12/2026 | `892f261` | W3 corregido: se llega por la tubería verde del pilar del centro, la gris va junto a `w3-5` y los caminos de la columna de la derecha van en curva |
| 07/12/2026 | `892f261` | Puentes: su madera es un terreno propio (`OverworldTerrain.BRIDGE`): caminos normales sin escalera encima y BF anda (fuera `move: 'bridge'`); tarima sin rayas negras (parecía una escalera); W2 usa el puente de `world_kit`. W3: fuera el cruce del bloque de abajo, caminos de la derecha simétricos (rectos con curvas). `-shot -walk` escribe `world_shot_anims.txt` |
| 07/12/2026 | `fcf3224` | Reestructuración, paso 5: W4 retocado (anillo del lago con curvas, cruce sin círculo, tienda `gaster_w4`, tubería gris, torre `l4`, estrella a W5, IDs `w4-N`) |
| 07/12/2026 | `fcf3224` | Reestructuración, paso 6: W5, W6 y W7, copias del bosque, las estrellas y la torre de Mario's Madness (`tools/build_mm_worlds.py`): sus capas como terreno, nubes y muro delante de BF, cielo animado; caminos invisibles sobre arcoíris y alfombra |
| 07/12/2026 | `fcf3224` | Reestructuración, paso 7: W8, el infierno (`build_world8.py`, palacio rojo, tienda `gaster_w8`) y W9, la fortaleza (`build_world9.py`, palacio azul, tienda `gaster_w9` solo por la tubería gris); carteles 8 y 9 del castillo de SMW dibujados; `World.trapezoid` y `World.capsule` |
| 07/12/2026 | `fcf3224` | Jefes repartidos por los mundos nuevos (metronome → W6 como Star Metronome con campo `stars`, maestro W7, drum W8, amp W9; W5 sin jefe), carteles `castle` al día y Extras en el orden de los mundos |
| 07/12/2026 | `fcf3224` | Puentes de SMW (`smw_bridge_h`/`smw_bridge_v`, `tools/build_bridge_sprites.py`) pintados por el juego en los caminos sobre agua, lava o aire: se revelan con el camino y BF anda por ellos; fuera los puentes de tablones del terreno (W2, W3 y W8; `World.bridge` borrado) y el arco de W3 en esquinas rectas. Tuberías, castillos, casas y palacios con la base justo bajo los pies de BF, sin plataforma debajo. ENTER en lo que no es un nivel ya no suena. Release recompilada |
| 07/12/2026 | `fcf3224` | Escaleras de SMW (`smw_ladder` en paredes marrones, `smw_holds` en las de piedra) en vez de la dibujada; puente vertical sin las filas negras que lo cortaban (`smw_bridge_v` de 14x6) y pilares del horizontal nunca cortados (orillas de W3 y W8 a múltiplos de 8); niveles pequeños sobre los puentes; plataforma redonda bajo cada estructura (como la de un nivel, radio 9, 2 px más arriba); peldaños y agarres centrados en el tramo; el arco de W3 sobre tres pilares de la fortaleza (con su gris original, un punto más azul para que cuente como aire: `OverworldTerrain.BACKDROP_COLORS`), con `w3-1` en x = 176 y la pata derecha en x = 288; BF siempre por encima del vacío de la tienda. `tools/build_bridge_sprites.py` pasa a `build_road_sprites.py` |
| 13/12/2026 | `2bccdec` | Todos los mundos rediseñados según las imágenes del usuario (`tools/build_drawn_worlds.py`, terreno dibujado): W0 con carteles, W3, W5-W9, W10 (Bowser's Castle) y W-1 (cueva de Bowser, con estrellas de W7 y W9); W0, W3 y W6-W10 son una pantalla fija (`camera`) |
| 13/12/2026 | `2bccdec` | Mapa principal: W1, W2, W4, W5 y W-1 en el mismo mar (`OverworldRegions`), se ven juntos, se recorren con el modo explorar y de W1 a W4 se cruza sin transición; caminos, puentes y agarres con los colores de cada mundo (`roads`, `terrain`), paso elevado en W5 |
| 13/12/2026 | `2bccdec` | Tiendas de Gaster solo en W3 y W4; palacios amarillo en W1 (llave de Bad Day) y verde en W2 |
| 13/12/2026 | `2bccdec` | Isla suelta Pipe Swamp (`tools/relief.py`, `tools/build_main_map.py`). El terreno de cada mundo se guarda pintado entre pantallas (cruces más rápidos). Fuera los generadores `build_world0/2/3/4/8/9` y `build_mm_worlds` |
| 13/12/2026 | `2bccdec` | W4: el lago es ahora un entrante de mar que se cruza por el puente; `w4-5` va 8 px más a la izquierda para que tenga tres troncos enteros. A W8 se llega desde W3 por una tubería verde (`tuberia-w3`; antes, una estrella). Se probó una costa irregular en W1, W2 y W4 y se descartó |
| 13/12/2026 | `2bccdec` | W1 es ahora la pradera y W2, el volcán en marrón y con agua (cascada animada), según los trazos del usuario: se desechan el W1 de antes, el desierto y las islas `isle_meadow` e `isle_volcano`. De W1 se nada a W2 y, por el anillo de rocas y el castillo del islote, a W4; W2 va a W3 por tubería verde. Mapa principal reorganizado (928x584). Todos los niveles de W1 son de prueba: las 19 canciones quedan en Freeplay, abiertas (`docs/CANCIONES.md`). Aristas de las paredes cortadas, corregidas |
| 13/12/2026 | `2bccdec` | W5 pasa a estar encima de W4 y se llega por un camino y un puente (fuera las dos estrellas). W1: puente del castillo a la casa, nivel en el agua (`w1-8`) en vez del cruce, el del anillo pasa a `w1-9` e islote del castillo cuadrado con esquinas redondeadas. W2: tuberías gris y verde cambiadas de sitio. Mapa principal de 664x720 |
| 13/12/2026 | `2bccdec` | El pantano sale del mapa principal: mundo aparte `worlda` (WA), calcado de su captura (borrados `isle_swamp` y `relief.py`). Mundo nuevo `worldb` (WB), el valle de lava con el castillo de Bowser, con hogueras, calaveras y una espiral que funciona como las estrellas (`smw_spiral`) |
| 13/12/2026 | `2bccdec` | La música se funde al pasar de un mundo a otro (`OverworldMusic`); la tecla de explorar no hace nada donde ya se ve todo; olas del mar en crema; cartel del 10 con cifras estrechas, castillos con cartel A y B; `-warp` para probar tuberías y estrellas sin teclas |
| 13/12/2026 | `2bccdec` | Correcciones por mundo. W1: `w1-1` rojo. W2: un nivel menos (IDs corridos), el de junto al palacio en rojo, la cascada del mismo azul que el agua quieta (sin cortes) y rocas sobre los caminos cerrados que se deshacen al abrirse (`rocks`). W4: `w4-3` rojo. W5: nivel nuevo al salir del puente (IDs corridos) y tubería verde oscuro junto a `w5-6`, que pasa a rojo. W6: la luna es un nivel sin punto (`w6-4`) |
| 13/12/2026 | `2bccdec` | Los agarres de las paredes salen siempre por parejas en todos los mundos. `-reveal <nodo>` para ver cómo se abre un camino sin guardar nada |
| 13/12/2026 | `2bccdec` | Mundo nuevo `worldx` (WX), calcado del dibujo del usuario: va entre W3 y W8 por tuberías verdes, y une WA (ciudad en ruinas) con WB (hueco de las calaveras). WA sale de W5 por la tubería verde oscuro y WB acaba en W-1 por su escalera: ya se llega a todos jugando |
| 13/12/2026 | `2bccdec` | W-1 crece a 400x320 (la isla de las calaveras y la de abajo, con dos tuberías moradas a W9 y el castillo del -1). W9 se alarga por la izquierda (264 px): dos tuberías moradas, nivel rojo y tienda `gaster_w9`. W10: el último nivel antes del final es el castillo del 10. Mapa principal de 728x820 |
| 13/12/2026 | `2bccdec` | W5: los caminos cerrados van tapados por árboles; W2, sin rocas en el agua. W8: la primera casa desde la derecha pasa a nivel normal. Carteles de W7, W8, W9 y WA más abajo. Quitados los píxeles sueltos de las capturas en las paredes de W8 y W9. WB: estrella en vez de la espiral (`smw_spiral`, borrada) |
| 13/12/2026 | `2bccdec` | WX entra en el mapa principal (768x1016), encima de W2. Islas de W-1 y WX simétricas, rocas de varios tamaños repartidas y la isla de las calaveras de W-1 con el color de la de WX; la cueva de W-1, 7 px a la izquierda para que el camino del castillo suba recto. W8: rocas sobre los caminos cerrados. Las rocas de las orillas ya no asoman sobre el agua o la lava. W5: dos árboles menos al lado del castillo (`rocks.skip`). Cartel del 10 a la derecha |
| 13/12/2026 | `2bccdec` | Interruptores naranja, morado, café y negro (`smw_switch`), en la paleta de aspectos del editor; aún no están en ningún mundo |
| 13/12/2026 | `2bccdec` | Motor: puertas con pareja propia (`pair`), para tener varias entre los mismos dos mundos; `unlockedBy: "*"` (el camino lo abre cualquiera de sus puntas); una salida que nadie abre en su mundo se abre desde el otro. La fuente del mapa (`smwWORLDS.ttf`) no tenía el signo menos: se le ha añadido («World -1» salía «World 1»). `-from-row` para capturar mapas más altos que la ventana |
| 13/12/2026 | `9f935e9` | Mundos nuevos: `worldc` (WC, las cataratas), `worldd` (WD, las islas tropicales, en el mapa principal) y `worldl` (Lost World). Con ellos se cierra el overworld: W6 → isla de la estrella de WX → WD → WC → isla de Bowser de WB → Lost World → W0. Cada uno, calcado de la imagen del usuario |
| 13/12/2026 | `9f935e9` | Uniones nuevas: W3 ↔ W4 por el río y una cueva, y W7 ↔ WX por una tubería azul hielo a una isla nevada; las abre el primer nivel que se supere de las dos orillas. WX, más compacto, con un nivel nuevo en el agua (`wx-4`) |
| 13/12/2026 | `9f935e9` | Los ocho interruptores tienen mundo: naranja en WD, morado en WC, café en WA y negro en el Lost World. Cuarta tienda de Gaster en WD (`gaster_wd`) |
| 13/12/2026 | `9f935e9` | Motor: la pareja de una puerta puede ser del otro tipo (una tubería que sale por un camino) y, en el mapa principal, la ruta a otro mundo no se ve hasta que hay camino hasta su puerta |
| 13/12/2026 | `9f935e9` | Correcciones del usuario: aristas y bordes que faltaban en las paredes de W3 y W7; la meseta de la estrella de W6 llega al suelo; al interruptor de WA se sube desde el nivel de la ciénaga; carteles de WC y WD recolocados; en WC, un solo tronco junto al cuadro de hierba; puente de WD a WC en vez de tubería; castillo del Lost World como la torre del de Bowser (`smw_lost_castle`) y tubería dorada (`smw_pipe_gold`); WX, 48 px más abajo en el mapa principal |
| 13/12/2026 | `9f935e9` | W3X nuevo (`world3x`), calcado del dibujo del usuario y en el mapa principal, debajo de W1: la tubería dorada del Lost World va allí (antes, a W0) y de su islote se trepa a la casa azul de W1, donde ahora empieza la partida. Agarres en un mundo con escaleras (`roads.stone`) |
| 13/12/2026 | `9f935e9` | WX pasa a llamarse W1X y W-1, W2X. El castillo de W2X pierde su cartel y es, como el de W3X, el del Lost World. Las estrellas del Lost World parpadean |
| 13/12/2026 | `9f935e9` | W0 pasa a 14 tuberías (72 px más ancho, la cámara sigue a BF) con carteles de la A a la D, y WA, WB, WC y WD tienen su tubería gris. Todas las grises las abre el castillo de su mundo |
| 13/12/2026 | `9f935e9` | WB: un nivel (`wb-7`) en lugar del segundo castillo. WC: nivel nuevo a la entrada (IDs corridos), curva en lugar del estanque, colina más baja con la tubería gris encima y tres arreglos del dibujo |
| 13/12/2026 | `9f935e9` | Grafo rehecho (`2_CONEXIONES.png`) y tres propuestas de orden de los mundos según dónde cae cada interruptor (`3_ORDENES_COMPARADOS.png`, `3A`, `3B` y `3C`) |
| 13/12/2026 | `9f935e9` | **Números y nombres definitivos** de los mundos (tabla en `specs/worlds.md`): archivos, IDs, carteles, tiendas, imágenes, generadores y editor. La partida guardada se convierte sola al arrancar (`updateNumbering`). En las filas de arriba, los números son los de antes |
| 13/12/2026 | `9f935e9` | W7 y W8 unidos a nado (`w7-4` y `w8-3`, rojo). Ruta nueva: W7 → W11 → W12 → W2X |
| 13/12/2026 | `9f935e9` | W2X: la isla de Bowser y sus rocas no se ven hasta superar `x2-5`; entonces salen del mar con un terremoto (`opensWith`, `quake.ogg`, `tools/build_quake_sound.py`) |
| 13/12/2026 | `9f935e9` | Enredaderas de W12 y niveles de en medio de un puente, ocultos hasta que su camino se abre (`roads.vine`, `onBridge`). Número y nombre del mundo en el marco |
| 13/12/2026 | `9f935e9` | Teoría del grafo (`specs/world-graph.md`) y `tools/world_graph.py`, que la comprueba. Con él salieron seis puertas que dejaban pasar a un sitio cerrado (tres salidas a pie y tres tuberías o estrellas): las puertas de llegada ya no están abiertas de inicio. `2_CONEXIONES.png` dice desde dónde se abre cada unión |
| 13/12/2026 | `9f935e9` | Un camino que sale hacia abajo ya no tapa la base de lo que tiene encima (interruptores de W2 y W10, castillo de W7: `roadKey`). W10, con tres niveles menos; W3X, con los trazos de W1; tres estrellas más en la S de «LOST» |
| 13/12/2026 | `9f935e9` | Ningún castillo lleva jefe de danmaku; los ocho se guardan y siguen en EXTRAS |
| 14/12/2026 | `7f5cb52` | Cartas, una por interruptor (`specs/cards.md`): cada uno lleva a una sala con su botón enorme, que se pulsa con el ratón y da la carta para siempre. Inventario al estilo de Undertale en el mapa (I), con una carta puesta, o dos con la mejora de Gaster |
| 14/12/2026 | `7f5cb52` | La sala de los interruptores, con los dibujos del Switch Palace de SMW: botón, bloques rayados y huecos que se llenan de bloques «!» al pulsar |
| 14/12/2026 | `7f5cb52` | Las cartas son una baraja de póker: 8, 9, 10, J, Q, K, A y JOKER, con su poder de figura y de palo, y dorso rojo. El botón y los bloques rojos y azules de la sala, con el rojo y el azul de sus interruptores del mapa |
| 14/12/2026 | `7f5cb52` | Arreglado: la tecla del inventario lo abría y lo cerraba en el mismo fotograma. Prueba nueva: `-shot -press` pulsa acciones en el mapa |
| 14/12/2026 | `7f5cb52` | Los efectos de las ocho cartas en las canciones abiertas desde el mapa, y flechas negras (tipo de nota `Black Note`), que ninguna canción lleva todavía |
| 14/12/2026 | `7f5cb52` | Teclas propias del mapa en Controles → OVERWORLD (`ow_*`): andar, confirmar, cancelar, explorar e inventario |
| 14/12/2026 | `7f5cb52` | Tutorial al entrar por primera vez al mapa, en el cuadro de bienvenida de Mario's Madness con la pradera de W1 |
| 14/12/2026 | `7f5cb52` | EXP por canción (`overworld_songs.json`, 500 si no se dice otra) y un 20 % al repetirla. Gaster vende la segunda ranura de cartas (3000 EXP) |
| 14/12/2026 | `7f5cb52` | El montículo de W3X y su escalera no se ven hasta superar el castillo: salen con un terremoto. Mientras tanto, la costa de W1 está entera (`closesWith`) |
| 14/12/2026 | `7f5cb52` | Música nueva en los 19 mundos, una por mundo, de TH06 a TH16 (tabla en `OVERWORLD.md`). `touhou_music.py` y `thdat.py` leen también TH06, TH12 y TH14-TH16; fuera `star_world.ogg` y las de los mapas de Mario's Madness |
| 14/12/2026 | `7f5cb52` | Las pruebas trabajan con una copia de la partida en memoria y no escriben nada (`TestSave`). `-nobot`, `-blast`, `-card`, `-snap` y más arranques de prueba (`guides/testing.md`) |
| 14/12/2026 | | Las opciones tienen su propia música, también de Touhou: *The Sky Where Cherry Blossoms Flutter Down* (TH16). Suena desde el menú y desde la pausa; la pantalla no cambia |
| 14/12/2026 | | Arranque de prueba `-options`, y `-press` también en los menús. Las pruebas ya no reescriben tampoco `controls_v3.sol` |
| 14/12/2026 | | Intro, portada, menú principal y logros propios, al estilo de Touhou (`specs/title-and-menu.md`): intro que la primera vez no se puede saltar, menú con visiones de cada opción a la derecha y logros en lista con su carta. Fuera BF, GF, los altavoces y el menú de Psych |
| 14/12/2026 | | Pruebas: `-title` y `-achievements`; con `-mute` el juego ya no se pausa por no tener la ventana delante (las canciones se quedaban a medio cargar) |
| 14/12/2026 | | La intro va al compás real de la música: un letrero por frase, los kanjis uno por golpe y la cámara cayendo cada vez más rápido desde tres pantallas más arriba. Cuatro letreros nuevos en vez de seis; dura 24,5 s |
| 14/12/2026 | | Borrado lo que quedaba del menú de Psych: `images/mainmenu/`, `gfDanceTitle`, `logoBumpin`, `titleEnter`, `menuBG`, `menuBGBlue`, `menuBGMagenta`, `newgrounds_logo` y `data/introText.txt`. `gorefield_codes.py` y `build_danmaku.py` ya no dibujan sus botones |
