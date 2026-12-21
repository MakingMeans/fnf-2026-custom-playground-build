# Danmaku de los castillos

> Estado: hecho el nivel del castillo 1 (19/12/2026) · Última revisión: 20/12/2026
> Los otros trece, planeados sin programar: `docs/PLAN_DANMAKUS.md`
> Diseño aprobado: `docs/PLAN_W1.md` y `.claude/maquetas-w1/` (local, 20 a 35)

Un nivel corto de balas en vertical antes de la canción de un castillo, **con Reimu o Marisa** (ya no se juega con BF). Las jugables, los
enemigos, los jefes, los patrones, los fondos y los efectos son de *Touhou ～ Tales of Danmaku* (ToD; Nyux, MIT), por decisión del usuario.

- Sale en los nodos con `danmaku`, **solo la primera vez** que se entra desde el mapa, después de PLAY en el menú previo. Hay que
  **ganarlo**: no se puede saltar. Al ganar empieza la canción. No da estrella ni EXP, y los objetos y las cartas no hacen nada en él.
- Después se puede repetir siempre desde **EXTRAS**, en el menú principal, donde cada nivel sale al llegar a su castillo (antes, `???`).
- Hoy hay uno: `castle1` (*Meadow of Harmony*, jefa **Daiyousei**), en el castillo de Let There Be Light de W1.

## Archivos

| Archivo | Papel |
|---|---|
| `source/states/DanmakuSelectState.hx` | Elegir jugable y traje; enseña cómo dispara cada una |
| `source/states/DanmakuState.hx` | El nivel: oleadas, diálogo, jefe, bombas, objetos, HUD, pausa, game over y STAGE CLEAR |
| `source/objects/danmaku/DmPlayer.hx` | Reimu y Marisa: velocidad, orbes, disparos (`STYLES`) |
| `source/objects/danmaku/DmPattern.hx` | Los patrones de ToD (`DmPattern`) y quién los dispara paso a paso (`DmEngine`) |
| `source/objects/danmaku/DmBullet.hx`, `DmEnemy.hx`, `DmSprite.hx` | Balas, enemigos con sus rutas y lo que se puede disparar (`DmTarget`) |
| `source/backend/DanmakuData.hx` | Carga de los JSON, jugables, trajes y lo que se guarda en la partida |
| `source/states/ExtrasState.hx` | Menú EXTRAS: la lista sale de `DanmakuData.LIST` |
| `source/states/OverworldState.hx` | `startDanmaku`, `prepareSong`, `goToSong`, `reopenMenu` (volver sin jugar reabre el menú previo) |
| `assets/shared/data/danmaku/<nivel>.json` | Un nivel por archivo; se edita a mano |
| `assets/shared/data/danmaku/patterns.json` | Los patrones de ToD que se usan, por su nombre. Lo genera `tools/build_danmaku.py` |
| `assets/shared/images/danmaku/` | `sprites` (atlas), `masterspark`, `wave`, `portraits/`, `fields/`, `spells/`, `frames/`, `effects/`, `gems/` |
| `tools/build_danmaku.py` | Copia de ToD a `art/tales_of_danmaku/` lo que se usa y monta atlas, fondos teñidos, retratos, patrones y sonidos |
| `tools/ports/tales_of_danmaku.py` | Marco de antes, viñeta, gemas, fuentes y sonidos de los menús (también de ToD) |

## Un nivel (JSON)

- `castle`, `place`, `intro`: el rótulo de entrada. `name`, `boss`, `color`: el jefe. `music`, `musicTitle`.
- `waves`: cada oleada lleva `at` (segundo), `enemy`, `path`, `x` e `y`, `count`, `gap`, `hp` y `patterns`. `x: [desde, hasta]` se reparte entre
  los enemigos; `y` puede ser una lista, que se alterna. Las posiciones son **las de ToD (campo de 256x280)**: el juego las pasa al nuestro
  (320x352) multiplicando por `DmPlayer.K` = 1,25, igual que todas las velocidades. Los tiempos no cambian.
- `bossAt`: cuándo entra el jefe (espera hasta 8 s a que no queden enemigos).
- `dialogue`: por jugable, líneas con `who` (`boss` o `player`), `face` y `text`.
- `phases`: los ataques. `hp`, `time`, `drift` y `every` (cada `every` s se va a un lado o vuelve), `drops` (por nombre de objeto), `patterns` y,
  si es una carta de hechizo, `name`.

**Un nivel nuevo**: su JSON, su id en `DanmakuData.LIST`, sus sprites, fondo, carta, marco y retrato en `tools/build_danmaku.py` (el fondo de ToD, teñido
con el color del mundo y oscuro, como pidió el usuario), su música en `tools/ports/touhou_music.py` y el campo `danmaku` del nodo.

## Las dos jugables

| | Reimu | Marisa |
|---|---|---|
| Velocidad (con FOCUS) | 150 (60) | 180 (70), en px de ToD por segundo |
| Disparo de frente | Amuletos, 1 de daño | Igual |
| Orbes (uno por nivel de poder, hasta 4) | Yin-yang con amuletos que persiguen, 0,2 | Hakkeros con láser recto, **0,4** (en ToD, 0,2: decisión apuntada) |
| Bomba | **Fantasy Seal**: 12 sellos que giran 1,3 s y salen uno a uno hacia lo más cercano, 20 de daño, borran balas | **Master Spark**: 4 s de rayo, 50 de daño por segundo a todo lo que tenga delante; la frena al 30 % |
| Trajes | Rojo, azul (tienda de W3), verde (W8) | Negro, morado (W5), verde (W6) |

Las dos bombas borran todas las balas al salir y la hacen invulnerable mientras duran. Los trajes solo cambian el dibujo; los vende Gaster
(`docs/specs/gaster-shop.md`) y, sin comprar, se ven en gris y no se puede empezar con ellos.

## Comportamiento

- **De EXTRAS a elegir jugable, y de vuelta, sin fundido** (petición del usuario): la lista y la jefa se van por los lados, el marco se abre hasta salirse de la
  pantalla y las fichas entran (`ExtrasState.slide`, `DanmakuSelectState.slide`). Las dos pantallas suenan con los sonidos del menú principal (Touhou 11, `ExtrasState.SFX_*`).
- Pantalla interna de 640x360 a x2. Campo de 320x352 en (8, 4); a la derecha, el panel. Cámaras: `camBack`, `camField` y `camHUD`.
- **Los patrones van a pasos fijos de 1/60 s** (`DmEngine.STEP`), como en ToD, y las balas de un paso salen ya adelantadas lo que tocaba: el
  dibujo es igual a 30, 60 o 144 fps. Los enemigos solo disparan dentro del campo y por encima de su 80 %.
- 3 vidas y 3 bombas (máximo 5), que en el panel son **estrellas** rosas y verdes, como en los Touhou (petición del usuario; `build_gems`). Con 0 vidas se sigue jugando: el siguiente golpe es el game over. Perder **repite el nivel entero**.
- **Objetos**: poder y puntos (pequeños y grandes), bomba (la sueltan las hadas verdes) y vida (al derribar la primera fase del jefe). Poder
  pequeño +0,05 y grande +0,25. Por encima de `COLLECT_LINE` van solos hacia ella. Morir cuesta 0,5 de poder, que se puede recuperar.
- **Choque**: círculo de radio 1 (`HITBOX_RADIUS`) contra el de la bala, desde una esquina de píxel en su centro; con FOCUS se ven el punto y las
  aspas. Tocar a un enemigo también es un golpe.
- **Deathbomb**: 0,15 s tras el golpe para salvarse con una bomba.
- **Mandrágoras**: salen del suelo y gritan; la onda crece hasta 162,5 px en 0,7 s y golpea al pasar. **Polillas**: suben desde abajo, con un aviso
  parpadeando 1,5 s antes. **Burbujas**: se parten a disparos (grande, medianas, pequeñas).
- **Jefe**: entra, hablan (el texto va letra a letra; disparar o ENTER lo completa y pasa) y empieza. Es invulnerable el primer segundo de cada ataque. Cada
  `every` s se mueve y sus patrones empiezan otra vez. Si se acaba el tiempo, pasa al siguiente ataque y solo suelta poder.
- Carta capturada sin morir ni bombear = bono. El fondo de las cartas gira en dos capas, con viñeta y destello.
- Perder el foco pausa. El contador de FPS se esconde.
- **Pausa, game over y victoria como en ToD**. El game over ofrece RESTART, CHANGE CHARACTER y BACK TO MAP/EXTRAS. La victoria no lleva menú: STAGE CLEAR, sus
  resultados, y a la canción o a EXTRAS.
- R dos veces en el mapa olvida los castillos de ese mundo (`DanmakuData.forgetDone`).

## Partida (`FlxG.save.data`)

`danmakuDone` (castillos que ya no lo piden), `danmakuCleared` (niveles ganados), `danmakuSeen` (niveles a los que se ha entrado), `danmakuHiScore` (récord),
`danmakuPlayer` (última jugable y último traje de cada una). Los trajes comprados, en `gasterItems` (`outfit_<jugable>_<traje>`).

## Controles

Sección DANMAKU en Opciones > Controles (`dm_up/left/down/right`, `dm_shoot`, `dm_bomb`, `dm_focus`). Por defecto: flechas o WASD, Z/J disparar, X/K bomba,
SHIFT/L FOCUS. Pausa con ACCEPT o BACK. En la pantalla de elegir: izquierda y derecha, la jugable; arriba y abajo, el traje.

## Invariantes (no romper)

- De ToD se usa lo que hay en `art/tales_of_danmaku/` con su LICENSE y siempre citando a **Nyux** (`docs/CREDITS.md`). De los juegos de Touhou, solo música y
  sonidos de las copias del usuario. De ningún otro juego se recrean niveles, personajes ni patrones.
- Los fondos son los de ToD, con el color del mundo y **oscuros**.
- Las pruebas directas (`-danmaku`) no escriben en la partida (`DanmakuState.noSave`). **No usar `-dm-forget`**.
- **Ningún sonido de menos de 0,15 s**: uno de 20 ms se queda en cero muestras al comprimirlo, no acaba nunca y gasta uno de los 32 canales. Con el de las letras del
  diálogo, al empezar la pelea ya no sonaba nada más (`build_sounds` los alarga con silencio).
- Los retratos de Reimu cambian de color enteros, también el pañuelo de abajo (`portrait`).
- Fuentes nítidas solo a múltiplos: Sburbits a 16/32/48 y Press Start 2P a 8/16.

## Cómo se prueba

- `-danmaku castle1` (también release) y `-extras`; `tests/test-danmaku.bat`, `tests/test-extras.bat`. Con `-dm-select` empieza en la pantalla de elegir y
  con `-dm-player marisa:purple` se elige sin pasar por ella.
- Solo debug: `-dm-god` (los golpes no matan), `-dm-bot` (juega solo y escribe en la consola el poder, los golpes y la victoria), `-dm-attack <n>`, `-dm-from <s>`
  (empieza en ese segundo), `-dm-power <p>`, `-dm-bomb <s>` (tira una bomba en ese segundo), `-dm-map <mundo> <nodo>`, `-extras-all`, `-dm-menu <pause|over|clear> <s>`.
- El nivel dura unos 2 minutos; el bot lo termina con las dos sin recibir golpes.

## Antes (hasta el 19/12/2026)

Minijuego propio con BF y ocho jefes inventados (Tidal Conch, Dune Turntable, Echo Crystal, Magma Drum, Iron Amplifier, Speaker Sentinel, The Dark Maestro y Star
Metronome), quitados del juego por decisión del usuario junto con su música, su arte y `tools/danmaku_pixel.py`. Están en git (`1d36b3b`).

## Historial

| Fecha | Cambio |
|---|---|
| 05/12/2026 | Minijuego, 8 jefes, Extras, controles propios, choque por píxeles |
| 05/12/2026 | Interfaz y fondos de Touhou Tales of Danmaku; fuentes Sburbits y Press Start 2P |
| 05/12/2026 | Campo agrandado de 260x336 a 320x352; FPS oculto |
| 05/12/2026 | Victoria sin menú: resultados, BF sale por arriba y fundido |
| 06/12/2026 | Balas, pausa, game over, STAGE CLEAR y sonidos de menú de ToD; `-dm-menu` |
| 06/12/2026 | Con 0 vidas se sigue jugando; BF no reaparece en el game over; disparos de BF de ToD |
| 06/12/2026 | Enemigos de ToD recombinados, balas `bean`/`dart`/`star`/`laser`, gravedad, rebote y partirse; tercer ataque nuevo en cada jefe; efectos del jefe de ToD |
| 06/12/2026 | Objetos de ToD (poder y puntos, pequeños y grandes) y 4/4 de poder alcanzable; jefes, enemigos antiguos y BF redibujados con el estilo de ToD; enemigos mezclados y rutas `sine`/`swoop`; ataques reequilibrados |
| 06/12/2026 | Hitbox de ToD (radio 1, punto y aspas como las suyas) en vez del choque por píxeles; deathbomb de 0,15 s; maquetas de los sprites nuevos y de tres propuestas de BF |
| 06/12/2026 | Vuelven el BF del mapa trepando y los micrófonos de siempre, que suben con él al ganar; hitbox centrada en una esquina de píxel en medio de BF, exacta |
| 07/12/2026 | Jefes repartidos por los castillos de los mundos nuevos (W1-W4, W6-W9); el metrónomo pasa a W6 como Star Metronome, con el campo `stars` |
| 13/12/2026 | Los jefes de W6, W7 y W9 pasan a los castillos de los mundos rediseñados (Star Castle, Snow Tower, Iron Fortress) |
| 13/12/2026 | Números nuevos: cambian el orden de Extras y los "Castle N". `drum` y `amp`, equilibrados como los penúltimos, caen ahora en W4 y W5 |
| 13/12/2026 | Ningún castillo lleva ya jefe: se guardan para más adelante |
| 19/12/2026 | Motor nuevo con las piezas y los patrones de ToD: Reimu y Marisa, trajes, pantalla de elegir, diálogo, `castle1` con Daiyousei. Fuera BF y los ocho jefes |
| 19/12/2026 | Sonidos que desaparecían al llegar a Daiyousei, vidas y bombas en estrellas, pañuelo de Reimu del color del traje, paso de EXTRAS a elegir sin fundido y con los sonidos del menú |
