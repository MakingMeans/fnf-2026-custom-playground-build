# Dibujos de los logros (pixel art)

> Estado: hecho, pendiente de la prueba del usuario · Última revisión: 21/12/2026
> Elegido por el usuario: la versión 2 (maqueta `07e-logros-pixel-07.png`, `.claude/maquetas-plan-siguiente/`, local), entre tres.

Cómo se dibuja cada logro nuevo, para que todos se vean iguales: un cuadro de **pixel art de 30x30 ampliado x5** (150x150) con un marco del color de
su grupo, un fondo tramado oscuro de ese color y, encima, **un dibujo que ya está en el juego** ampliado por un entero. Desde el 21/12/2026 también los ocho de Psych
(«que los logros con diseño vanilla se adapten a nuestro estilo»): ya no queda ninguno con su dibujo de siempre.

## Archivos

| Archivo | Papel |
|---|---|
| `tools/build_achievements.py` | Genera los logros nuevos (`logros()`: uno por id de `backend/Achievements.hx`) |
| `assets/shared/images/achievements/<id>.png` | El dibujo de cada logro (150x150); `debugger` y `pessy_easter_egg`, en `assets/base_game/shared/images/achievements/` |
| `art/overworld_source/sprites/smw_objects/` | Recortes de la hoja de SMW que dio el usuario (hongo, estrellas, alas, monedas, P...): la fuente de dibujos nuevos |

## Comportamiento

**El cuadro (30x30, en píxeles de pixel art)**
- Borde exterior: 1 px negro. Luego la banda del grupo, de 2 px: el color del grupo, con la línea de arriba y la de la izquierda aclaradas (45 % hacia
  el blanco) y la de abajo y la de la derecha oscurecidas (40 % hacia el negro). Luego 1 px negro. Dentro, el fondo, de 22x22 (de 4,4 a 25,25).
- El fondo: degradado radial desde el centro (radio 0,7 del lado) con tres tonos, el color del grupo al 55 % y al 78 % hacia el negro y casi negro
  `(8, 8, 12)`, mezclados con tramado de Bayer 4x4 (nada de degradados suaves).
- Adorno del grupo sobre el fondo: el danmaku, siete balas tenues (el color del grupo al 30 % hacia el blanco) en puntos fijos; explorar, un damero
  de 4x4 oscurecido un 30 %; las canciones, un pentagrama (cinco líneas, en las filas 5, 8, 11, 14 y 17, aclaradas un 12 %); el mapa, morir y los
  ocultos, nada.

**Colores de los grupos** (uno por grupo; un grupo nuevo lleva un color nuevo, distinto de estos)

| Grupo | Color | Logros |
|---|---|---|
| Mapa (los de cada mundo) | `(255, 204, 0)` amarillo | castillo, 100 % |
| Danmaku | `(70, 150, 255)` azul | sin que te den, todas las cartas |
| Explorar | `(70, 200, 80)` verde | Warp Zone, primer interruptor, primer objeto, primer secreto |
| Morir | `(232, 60, 60)` rojo | 1, 10, 50 y 67 muertes; los vídeos de Miku y los de Teto (24/12/2026) |
| Canciones | `(168, 96, 255)` violeta | los de Psych al jugar: viernes, menos del 30 %, 99 %, cantar 10 s, sin volver al reposo, dos teclas |
| Ocultos | `(40, 196, 196)` turquesa | los dos ocultos de Psych (Debugger y Pessy) y los cinco de Raymond |
| Star power | `(255, 110, 180)` rosa | 1, 8, 30, 50, 67, 70 y 120 de star power (21/12/2026); 200 y 350 (24/12/2026); 420 (25/12/2026; antes, 408) |

**La chapa del mundo**: los logros de un mundo llevan arriba a la izquierda un rectángulo negro de 13x9 con el color del mundo dentro (de 1,1 a 11,7) y
`W<n>` en blanco, sin borde (la W en 2,2 y el número en 8,2). Colores: W1 `(72, 186, 60)` verde, W2 `(226, 84, 34)` naranja, W3 `(88, 120, 210)` azul violáceo (de prueba, 21/12/2026), W4 `(196, 40, 48)` rojo y W5 `(128, 136, 152)` acero (de prueba, 23/12/2026); los demás, al diseñar
cada mundo (`MUNDO` en el script).

**El dibujo**
- Siempre un dibujo del juego (nodos del mapa, objetos, sprites del danmaku, BF del mapa) o de la hoja de SMW; si no existe, se dibuja antes como
  sprite del juego y luego se usa. No se dibujan escenas propias dentro del logro.
- Se amplía por el mayor entero que no pase de un alto de 80-100 px (de 150), sin suavizar, y se centra; puede subir unos píxeles (`dy`) para dejar
  sitio a un texto abajo.
- Si el logro es «sin X», el dibujo de X tachado: una línea de (6,23) a (23,6), 4 px negra y encima 2 px roja `(232, 40, 50)`.

**Los textos** (solo números y `%`): la letra de 3x5 del script (la `W` y el `%`, de 5 de ancho), en blanco con 1 px de borde negro. Un número de
veces, abajo a la derecha, acabando en x=26 y en y=20; un porcentaje, abajo y centrado. Nada de palabras dentro del logro: el nombre y la
descripción van en el menú.

**Los que hay**

| Id | Grupo | Dibujo | Extra |
|---|---|---|---|
| `warp_zone` | explorar | nodo estrella del mapa (`overworld/nodes/smw_star`) | |
| `first_switch` | explorar | el interruptor amarillo (`overworld/nodes/smw_switch`) | |
| `first_item` | explorar | el 1-Up (`items/items`, el hongo de SMW en verde) | |
| `first_secret` | explorar | el camino secreto (`items/secret_path.png`) | |
| `death_1`, `_10`, `_50`, `_67` | morir | BF del mapa azulado con la aureola de su muerte | el número |
| `friday_night_play` | canciones | la bola de discoteca de SMW (`disco_light_inactive`) | |
| `ur_bad` | canciones | la flecha de pixel gris de la línea de notas (`pixelUI/noteSkins/NOTE_assets`, fila 0) | `30%` abajo |
| `ur_good` | canciones | la nota de pixel izquierda, pintada como en el juego (`flecha()`: la máscara RGB con `arrowRGBPixel`) | `99%` abajo |
| `oversinging` | canciones | el bloque de nota de SMW (`note_block`) | `10` |
| `hype` | canciones | la estrella de SMW (`starman_1`) | |
| `vocaloid_miku`, `vocaloid_teto` | morir | el puerro (`items/items`, `leek`) y el pan (`smw_objects/baguette.png`, nuestro, de 16x16), 2 px más arriba | |
| `two_keys` | canciones | dos notas de pixel, izquierda y derecha (`juntas()`) | |
| `first_5k`, `first_6k` | canciones | la flecha de pixel de abajo y la de la derecha, pintadas como en el juego | `5K`, `6K` abajo |
| `first_drawing` | canciones | un lápiz de 14x14 (`lapiz()`, nuestro) | |
| `first_soul` | canciones | el corazón rojo de la carta (`atlas_corazon()`) | |
| `difficulty_7` a `difficulty_10` | canciones | la calavera de los objetos (`items/items`, `skull`) | el número, abajo |
| `raymond_met` | ocultos | la Raymond de los niveles de plataformas (`platform/raymond.png`, estilo SMW), de frente y centrada | |
| `debugger` | ocultos | el bloque de mensaje de SMW (`message_block`) | |
| `pessy_easter_egg` | ocultos | la baya rosa de SMW (`pink_berry`) | |
| `star_power_1`, `_8`, `_30`, `_50`, `_67`, `_70`, `_120` | star power | la estrella llena del menú previo (`items/stars`, `menu_full`), 10 px más arriba | el número, abajo y centrado |
| `world1_castle` | mapa | el castillo (`overworld/nodes/smw_castle`) | W1 |
| `world1_complete` | mapa | la estrella llena del menú previo (`items/stars`, `menu_full`), 10 px más arriba | W1 y `100%` |
| `world1_nohit` | danmaku | Reimu (`danmaku/sprites`, `reimu_default_`) | W1 |
| `world1_spells` | danmaku | tres cartas de hechizo, la de delante con su estrella (`cartas()`; 30/12/2026, antes la bomba tachada de `_nobomb`) | W1 |
| `world2_*` a `world14_*`, y `world1x_complete`, `world2x_*`, `world3x_*` y `worldl_*` (sin danmaku: solo castillo y 100 %) | mapa y danmaku | los mismos cuatro dibujos que W1 (`castle`, `complete`, `nohit`, `spells`) | la chapa W2 (naranja), W3 (azul violáceo), W4 (rojo), W5 (acero), W6 (verde oliva), W7 (añil), W8 (turquesa) o W9 (azul agua) |

## Invariantes (no romper)

- Los mismos temas que la lámina 07 (petición del usuario: cambiar el estilo no cambia lo que se dibuja).
- Pixel art de verdad: todo en la rejilla de 30x30 a x5 menos el dibujo, que va a su propio entero; nada de antialiasing ni de degradados suaves.
- Cada mundo nuevo: sus cuatro logros con el mismo dibujo que los de W1 (castillo, estrella con `100%`, jugable del danmaku, bomba tachada) y su
  chapa `W<n>` con el color de ese mundo. El jugable del danmaku cambia si el mundo lo tiene distinto.

## Cómo se prueba

`python -I tools/build_achievements.py --out <carpeta>` los escribe fuera para mirarlos: **después hay que ejecutarlo sin `--out`** y pasar `--comprobar`, que dice qué logros del juego no tienen imagen (salen con un «?»; pasó el 27/12/2026 con los ocho nuevos). En el juego: `-achievements -mute` y una captura.

## Historial

| Fecha | Cambio |
|---|---|
| 20/12/2026 | La versión 2 (07e), elegida entre tres (iconos de la barra de vida, esta y escenas propias en pixel); sustituye a los trazados de la 07b, que no le gustaron. El 1-Up, con el hongo de SMW |
| 21/12/2026 | Los ocho de Psych, a este estilo: grupos nuevos «canciones» (violeta, con pentagrama) y «ocultos» (turquesa); las flechas de pixel del juego pintadas con su paleta |
| 21/12/2026 | Los cuatro de W2 y de W3 (chapa naranja y azul violáceo) y los siete de star power (grupo nuevo, rosa); `logros()` los genera con un bucle por mundo |
| 23/12/2026 | Los cuatro de W4 y de W5, y los `nohit` de W1 a W3 rehechos con la Reimu nueva. El de castillo (`_castle`) lo da la torre con danmaku, no el primer castillo del mundo |
| 27/12/2026 | Ocho nuevos (5 y 6 teclas, dibujo, alma y dificultades 7 a 10); el de Raymond, con su dibujo de SMW centrado, y los `_nohit` y `_nobomb` con Reimu y la bomba de Touhou 11 (los píxeles de GPT, solo en las tiendas: decisión suya) |
| 30/12/2026 | Los catorce `_nobomb` son ahora `_spells` (capturar todas las cartas del castillo), con dibujo nuevo |
