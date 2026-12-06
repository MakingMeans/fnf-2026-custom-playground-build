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
| 05/12/2026 | sin commit | Mundo 2 (bosque), mundos 3-7, niveles de prueba de 3 s, música de Touhou con bucles, castillos con cartel, BF centrado |
| 05/12/2026 | sin commit | Minijuego danmaku (8 jefes), EXTRAS, controles DANMAKU, interfaz de Touhou Tales of Danmaku, campo agrandado, victoria sin menú |
| 05/12/2026 | sin commit | Documentación reorganizada para ASDD (`docs/README.md`, `docs/specs/`, `docs/guides/`, `docs/history/`) |
| 06/12/2026 | sin commit | Danmaku: balas, disparos de BF, pausa, game over, STAGE CLEAR y sonidos de menú de ToD; con 0 vidas se sigue jugando; `-dm-menu`; maquetas de enemigos nuevos con piezas de ToD y de tres jefes propios con su estilo |
| 06/12/2026 | sin commit | Danmaku: enemigos nuevos de ToD en los castillos, balas `bean`/`dart`/`star`/`laser`, gravedad, rebote y partirse, tercer ataque nuevo de cada jefe, efectos del jefe de ToD |
| 06/12/2026 | sin commit | Danmaku: objetos de poder y puntos de ToD (pequeños y grandes), 4/4 de poder alcanzable en cada nivel; jefes, enemigos antiguos, BF y micrófono redibujados con el estilo de ToD; enemigos antiguos y de ToD mezclados, rutas `sine`/`swoop`; ataques reequilibrados por castillo |
| 06/12/2026 | sin commit | Danmaku: hitbox de ToD (radio 1, punto blanco y aspas cian) en vez del choque por píxeles; deathbomb de 0,15 s; maquetas de los sprites nuevos y de tres propuestas de BF (`art/mockups/`) |
| 06/12/2026 | sin commit | Danmaku: vuelven el BF del mapa trepando y sus micrófonos de siempre, que suben con él al ganar (fuera el BF propio de estilo ToD); hitbox centrada en una esquina de píxel en medio de BF, con el choque medido desde el mismo punto |
