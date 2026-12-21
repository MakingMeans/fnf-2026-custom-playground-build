# Dibujos de los logros (pixel art)

> Estado: hecho, pendiente de la prueba del usuario · Última revisión: 20/12/2026
> Elegido por el usuario: la versión 2 (maqueta `07e-logros-pixel-07.png`, `.claude/maquetas-plan-siguiente/`, local), entre tres.

Cómo se dibuja cada logro nuevo, para que todos se vean iguales: un cuadro de **pixel art de 30x30 ampliado x5** (150x150) con un marco del color de
su grupo, un fondo tramado oscuro de ese color y, encima, **un dibujo que ya está en el juego** ampliado por un entero. Los seis de Psych que siguen
(`friday_night_play`, `ur_bad`, `ur_good`, `hype`, `oversinging`, `two_keys`) tienen su dibujo de siempre.

## Archivos

| Archivo | Papel |
|---|---|
| `tools/build_achievements.py` | Genera los logros nuevos (`logros()`: uno por id de `backend/Achievements.hx`) |
| `assets/shared/images/achievements/<id>.png` | El dibujo de cada logro (150x150) |
| `art/overworld_source/sprites/smw_objects/` | Recortes de la hoja de SMW que dio el usuario (hongo, estrellas, alas, monedas, P...): la fuente de dibujos nuevos |

## Comportamiento

**El cuadro (30x30, en píxeles de pixel art)**
- Borde exterior: 1 px negro. Luego la banda del grupo, de 2 px: el color del grupo, con la línea de arriba y la de la izquierda aclaradas (45 % hacia
  el blanco) y la de abajo y la de la derecha oscurecidas (40 % hacia el negro). Luego 1 px negro. Dentro, el fondo, de 22x22 (de 4,4 a 25,25).
- El fondo: degradado radial desde el centro (radio 0,7 del lado) con tres tonos, el color del grupo al 55 % y al 78 % hacia el negro y casi negro
  `(8, 8, 12)`, mezclados con tramado de Bayer 4x4 (nada de degradados suaves).
- Adorno del grupo sobre el fondo: el danmaku, siete balas tenues (el color del grupo al 30 % hacia el blanco) en puntos fijos; explorar, un damero
  de 4x4 oscurecido un 30 %; el mapa y morir, nada.

**Colores de los grupos** (uno por grupo; un grupo nuevo lleva un color nuevo, distinto de estos)

| Grupo | Color | Logros |
|---|---|---|
| Mapa (los de cada mundo) | `(255, 204, 0)` amarillo | castillo, 100 % |
| Danmaku | `(70, 150, 255)` azul | sin que te den, sin bombas |
| Explorar | `(70, 200, 80)` verde | Warp Zone, primer interruptor, primer objeto, primer secreto |
| Morir | `(232, 60, 60)` rojo | 1, 10, 50 y 67 muertes |

**La chapa del mundo**: los logros de un mundo llevan arriba a la izquierda un rectángulo negro de 13x9 con el color del mundo dentro (de 1,1 a 11,7) y
`W<n>` en blanco, sin borde (la W en 2,2 y el número en 8,2). Colores: W1 `(72, 186, 60)` verde, W2 `(226, 84, 34)` naranja; los demás, al diseñar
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
| `world1_castle` | mapa | el castillo (`overworld/nodes/smw_castle`) | W1 |
| `world1_complete` | mapa | la estrella llena del menú previo (`items/stars`, `menu_full`), 10 px más arriba | W1 y `100%` |
| `world1_nohit` | danmaku | Reimu (`danmaku/sprites`, `reimu_default_`) | W1 |
| `world1_nobomb` | danmaku | la bomba del danmaku (`item_bomb`) | W1, tachada |

## Invariantes (no romper)

- Los mismos temas que la lámina 07 (petición del usuario: cambiar el estilo no cambia lo que se dibuja).
- Pixel art de verdad: todo en la rejilla de 30x30 a x5 menos el dibujo, que va a su propio entero; nada de antialiasing ni de degradados suaves.
- Cada mundo nuevo: sus cuatro logros con el mismo dibujo que los de W1 (castillo, estrella con `100%`, jugable del danmaku, bomba tachada) y su
  chapa `W<n>` con el color de ese mundo. El jugable del danmaku cambia si el mundo lo tiene distinto.

## Cómo se prueba

`python -I tools/build_achievements.py --out <carpeta>` los escribe fuera para mirarlos. En el juego: `-achievements -mute` y una captura.

## Historial

| Fecha | Cambio |
|---|---|
| 20/12/2026 | La versión 2 (07e), elegida entre tres (iconos de la barra de vida, esta y escenas propias en pixel); sustituye a los trazados de la 07b, que no le gustaron. El 1-Up, con el hongo de SMW |
