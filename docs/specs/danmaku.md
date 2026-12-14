# Minijuego danmaku (jefes de los castillos)

> Estado: hecho y **guardado**: desde el 13/12/2026 ningún castillo lleva jefe (decisión del usuario) · Última revisión: 13/12/2026
> Detalle largo: `docs/OVERWORLD.md`, sección "Minijuego danmaku"

Un matamarcianos de balas en vertical, de diseño propio. **Hoy solo se juega desde EXTRAS**, en el menú principal, con los jefes que ya
se hayan visto: en una partida nueva salen todos como `???`, porque ningún castillo los enseña. El motor y los ocho jefes siguen enteros.

Para volver a unir uno a un castillo basta con poner su id en el campo `danmaku` del nodo (en `tools/build_drawn_worlds.py`, o en el
editor, "Danmaku:"). Entonces se juega **solo la primera vez** que se entra desde el mapa; al ganar (o al saltarlo tras 3 derrotas)
empieza la canción del castillo.

## Archivos

| Archivo | Papel |
|---|---|
| `source/states/DanmakuState.hx` | Todo el minijuego: cámaras, jugador, oleadas, jefe, balas, choques, HUD, pausa, game over y STAGE CLEAR |
| `source/backend/DanmakuData.hx` | Carga de `data/danmaku/<id>.json`, lectores con valor por defecto (`num/str/flag/list`), partida (`isDone/markDone`, `isCleared`, `isSeen`, `hiScore`), `pendingFor(nodo)` |
| `source/states/ExtrasState.hx` | Menú EXTRAS: lista de jefes, vista previa sobre su campo, récord |
| `source/states/OverworldState.hx` | `prepareSong`, `startDanmaku`, `goToSong`: el nodo con `danmaku` pasa antes por el minijuego |
| `assets/shared/data/danmaku/<id>.json` | Un jefe por archivo (8) |
| `assets/shared/images/danmaku/` | `sprites` (atlas: BF, jefes y enemigos antiguos propios con el estilo de ToD; balas, disparos, objetos y enemigos de ToD), `frame`, `fields/`, `spells/`, `spell_vignette`, `gems/`, `effects/` (carga, golpe y explosión del jefe) |
| `assets/shared/music/danmaku/<id>.ogg` | Temas de jefe de Touhou (bucle en `music/loops.json`) |
| `assets/shared/sounds/danmaku/` | Efectos de Touhou 10; los de los menús (`menu_pause/move/select`, `gameover`) y `boss_charge`, de ToD |
| `tools/build_danmaku.py` | Atlas `danmaku/sprites` (balas, objetos y enemigos desde `art/tales_of_danmaku/`) y botón `mainmenu/menu_extras` |
| `tools/danmaku_pixel.py` | Pixel art propio con el estilo de ToD: los 8 jefes (40x40), los enemigos antiguos (32x32), BF de espaldas (32x32) y su micrófono |
| `tools/ports/tales_of_danmaku.py` | Marco, fondos de campo y de cartas, viñeta, gemas, fuentes y sonidos de menú (ToD, MIT) |
| `tools/ports/touhou_sfx.py`, `touhou_music.py` | Sonidos y música de los juegos del usuario |

## Jefes

«Castillo» es el último que tuvo cada uno, antes de quitarlos.

| Id | Nombre | Castillo | Campo |
|---|---|---|---|
| `conch` | Tidal Conch | world1 (Grass Castle) | `island` |
| `turntable` | Dune Turntable | world2 (Cliff Castle) | `desert` |
| `crystal` | Echo Crystal | world3 (Crystal Castle) | `cave` |
| `drum` | Magma Drum | world4 (Inferno Castle) | `lava` |
| `amp` | Iron Amplifier | world5 (Iron Fortress) | `fortress` |
| `sentinel` | Speaker Sentinel | world6 (Forest Castle) | `forest` |
| `maestro` | The Dark Maestro | world11 (Snow Tower) | `bowser` |
| `metronome` | Star Metronome (antes Frost Metronome) | world12 (Star Castle) | `stars` (antes `snow`) |

Orden fijo en `DanmakuData.LIST` (es el de Extras): el de esos mundos. Su campo `castle` (lo que se ve en el HUD y en Extras) es el número de su mundo ("Castle 4"...). El campo `stars` lo hace `tools/ports/tales_of_danmaku.py` (el lago y la carta de Cirno con el morado
del cielo de W12; `--fields` hace solo los campos).

## Datos

- **JSON del jefe**: `name`, `castle`, `place`, `music`, `musicTitle`, `field`, `shade`, colores, `waves` (oleadas de
  enemigos), `bossAt` y `attacks` (4 ataques; 5 el último jefe: normal, carta, normal, carta). Las balas salen de
  emisores con `type`: `ring`, `spiral`, `fan`, `rain`, `rise`, `sides`, `lanes`, `stopaim`, `laser`. Los campos que
  faltan toman su valor por defecto (`DmEmitter`).
- **Balas** (`bullet`): `orb`, `big`, `rice`, `note`, `arrow` (FNF), y desde el 06/12/2026 `bean` (judía), `dart`
  (punta de flecha), `star` (gira) y `laser` (solo para el tipo `laser`). Colores: `COLOR_NAMES`, `cycle`, `rainbow`,
  `lane`.
- **Mecánicas** (06/12/2026), en cualquier emisor: `gravity` (px/s² hacia abajo), `bounce` (rebotes en los lados y
  arriba), `split` + `splitAt` (a los `splitAt` s la bala desaparece y dispara desde allí el emisor `split`, sin
  sonido). Tipo `laser`: `count` rayos (apuntados en abanico de `spread` o en círculo), aviso fino de `warn` s, encendido
  `duration` s con ancho `width`, giro `turn` grados/s (`alternate` lo invierte en los impares). Choque del rayo: a
  menos de un tercio de su ancho del eje; roce cada 0,15 s.
- **Enemigos** (`enemy`): los de ToD montados con sus piezas: `moth` (Ember Moth), `frost` (Frost Wisp), `shade`
  (Shadow Fairy), `sprout` (Sprout Ghost), `vortex` (Gold Vortex); y los antiguos redibujados con el estilo de ToD
  (06/12/2026): `eighth` (corchea con alas), `drone` (altavoz con hélice), `bat` (murciélago), `wisp` (fuego fatuo
  azul). Todos a 10 fps, sin tinte, choque a su tamaño (`TOD_ENEMIES`). Cada castillo mezcla 2 antiguos y 2 de ToD.
- **Oleadas**: `path` `dive` (baja, se queda `stay` s y se va), `fall` (cae recto), `cross` (cruza de lado a lado),
  `sine` (cae haciendo eses) y `swoop` (entra por arriba, baja hasta `y` y se va en curva hacia el otro lado); las dos
  últimas, del 06/12/2026. `drop` (opcional): objetos que suelta, `{"power", "bigpower", "point", "bigpoint"}`; si no,
  según su vida (menos de 8: 1 poder pequeño y a veces 1 de puntos; de 8 a 19: 2 de poder y 1 de puntos; 20 o más: 1
  poder grande, 3 de puntos y 1 de puntos grande). El grande de mitad de oleada suelta 2 poderes grandes.
- **Coordenadas**: las `x` de las oleadas están escritas para un campo de 260 px de ancho y se escalan al de 320
  (`DATA_W`, `dataX`). `lanes` reparte el ancho en 8 carriles.
- **Nodo del mapa**: campo `danmaku` (id del jefe). En el editor, "Danmaku:" en la pestaña Nodo.
- **Partida** (`FlxG.save.data`): `danmakuDone` (castillos que ya no lo piden), `danmakuCleared` (jefes vencidos),
  `danmakuSeen` (vistos; los demás salen como `???` en Extras), `danmakuHiScore` (récord por jefe).

## Comportamiento

- Pantalla interna de 640x360 a x2. Campo de 320x352 (640x704 en pantalla) en (8, 4); a la derecha, el panel.
  Cámaras: `camBack` (marco), `camField` (campo, `pixelPerfectRender`) y `camHUD` (textos a resolución completa).
- Unos 25 s de oleadas (31 enemigos) y después el jefe. 3 vidas y 3 bombas; el poder (1 a 4) añade micrófonos y
  disparos.
- **Objetos de ToD** (06/12/2026): poder (rojo) y puntos (azul), pequeños (`powermini`/`pointmini`, 6 px) y grandes
  (`power`/`point`, 12 px). Poder pequeño +0,05 y grande +0,25 (ToD: 0,02 y 0,2, pero aquí hay menos enemigos); con
  el poder al máximo los de poder salen ya de puntos. Puntos: de 3000 a 10000 según la altura (10000 arriba de
  `COLLECT_LINE` o si van solos); los grandes, x5. Salen lanzados hacia arriba girando y luego caen despacio y recto
  (`ITEM_FALL` 48 px/s; ToD 40), como su `Item.ts`.
- **Poder máximo alcanzable**: cada ataque del jefe, al acabar (derribado **o** por tiempo), suelta 2 poderes grandes
  (3 en las cartas) y 3 pequeños, que van solos hacia BF; los puntos, solo si se derriba. Con las oleadas (unos +2,2 si
  se recoge todo) se llega a 4/4 hacia la mitad del jefe. Morir cuesta 0,5 de poder, que sale disparado en objetos
  (grandes y pequeños) para recuperarlo (`DEATH_POWER`).
- **BF**: el del mapa trepando (`overworld/overworld_bf`, `overworld bf climb`, 25x30, de espaldas); la animación
  solo avanza mientras se mueve. Se probó un BF propio con el estilo de ToD y tres propuestas más
  (`art/mockups/danmaku_bf_proposals.png`), pero el usuario prefirió volver a este (06/12/2026). Los micrófonos de las
  opciones también son los de siempre (`mic`, 9x13, en `build_player_bits`), y en la victoria suben con BF
  (`placeMics`, también desde `updateOutro`).
- **Jefes** (06/12/2026): redibujados con el estilo de ToD a 40x40 y 4 fotogramas (6 fps), cada uno con su idea de
  antes (caracola, altavoz con corona, metrónomo de hielo, tocadiscos con gafas, cristal con ojo, amplificador,
  tambor de magma, director). Choque de los disparos: ±18 px del centro.
- **Vidas de reserva** (06/12/2026): con 0 vidas se sigue jugando; el siguiente golpe es el game over (`die`).
- **Deathbomb** (06/12/2026): al recibir el golpe suena ya la muerte y BF se queda quieto (en rojo) `DEATHBOMB_TIME`
  (0,15 s); si se pulsa bomba en ese margen y quedan bombas, no muere y sale la bomba entera, como cualquier otra
  (`useBomb`: gasta una, borra las balas, daña a enemigos y jefe, ondas, destello e invulnerabilidad, y la carta
  queda sin bono). `hitPlayer` abre el margen; `die` es la muerte de verdad. ToD no lo tiene: es lo de Touhou. Si el jefe cae en ese margen, también se salva.
  En el game over BF y sus micrófonos ya no vuelven a salir (`updatePlayer` con `phase == 'over'`).
- Disparos de BF: los amuletos de ToD (`shot` = `amulet`, `shot_opt` = `homingamulet`, semitransparente).
- FOCUS: más lento, se ven el punto de impacto y las 4 aspas cian de ToD (`focus_ring`, ya no gira).
- **Balas de ToD** (06/12/2026): `orb` = su bolita de 12x12, `big` = su orbe de 24x24, `rice` = su grano (6x10,
  aquí girado para apuntar a la derecha), `note` = sus notas de 25x25 animadas (4 fotogramas cada 0,22 s,
  `noteBase`/`noteFrame`). Los colores que ToD no tiene salen recoloreados (`hsv_recolor`, `hue_rotate`). `arrow` sigue
  siendo la flecha de FNF propia. Radio de choque (`b.radius`) = el de ToD (`orb` 4, `big` 10, `rice` 2, `note` 9).
- **Hitbox de ToD** (06/12/2026, sustituye al choque por píxeles): BF choca con un círculo de radio 1
  (`HITBOX_RADIUS`, el `PLAYER.HITBOX_RADIUS` de ToD) contra el círculo de la bala (`b.radius`): da si la distancia
  es <= 1 + radio. Los rayos, a menos de un tercio de su ancho + 1. Se ve igual que en ToD (`renderHitbox`): punto
  blanco de radio 2,5 con brillo cian (`hitbox`, 20x20) sobre las 4 aspas de 12 px (`focus_ring`, 32x32), los dos
  con suavizado como su canvas, calculados con fórmulas para que sean simétricos al píxel (`tod_hitbox`,
  `tod_focus_blades` en `build_danmaku.py`). Es bastante más
  pequeña que el punto de 7x7 de antes: el juego es algo más fácil.
- **Hitbox centrada al píxel** (06/12/2026): el punto de impacto (`hitX`, `hitY`) es una **esquina** de píxel, no un
  píxel: el cuerpo de BF es simétrico respecto a la línea entre sus columnas 13 y 14 (gorra 10-17, camiseta y pantalón
  11-16, en los dos fotogramas) y lo visible va de la fila 11 a la 26, con el centro entre la 18 y la 19. BF se coloca
  con esa esquina (`BF_AXIS_X/Y` = 14, 19) en el punto; el punto (20x20) y las aspas (32x32) tienen el centro en su
  esquina central; y el choque se mide desde ese mismo punto (`placePlayer`, `dist2(b.cx, b.cy, hitX, hitY)`).
  Comprobado en una captura: el centro del punto cae en el eje de la gorra y a media altura de BF, sin desvío.
- Rozar balas da puntos; arriba de `COLLECT_LINE` los objetos van solos a BF.
- Carta capturada sin morir ni bombear = bono. Se acaba el tiempo = siguiente ataque.
- Efectos del jefe de ToD: carga (`bosscharge` + `boss_charge`) en su primer ataque y al declarar cada carta, golpe
  (`bosshurt`) al acabar cada ataque y explosión (`destruction`) al morir (`bossFx`, `playFx`).
- El tercer ataque de cada jefe (no es carta) usa las balas y mecánicas nuevas: fuente con gravedad (conch), rayos
  apuntados (sentinel), puntas que rebotan y nieve de estrellas (metronome), estrellas que se parten (turntable),
  estrellas que rebotan y rayos que giran (crystal), aspa de rayos que gira con judías (amp), erupción que revienta en
  judías (drum), rayos y estrellas que rebotan y se parten en notas (maestro).
- **Curva de dificultad** (06/12/2026): las oleadas aceleran sus disparos con el castillo (velocidad x1 a x1,45 y
  cadencia igual), y los ataques van de unas 8-14 balas/s en el castillo 1 a 40-50 en Bowser (se bajaron el
  tocadiscos, el tambor y el eco del cristal, que llegaban a 68-100). Nada nace junto a BF: la erupción del tambor sale
  del jefe hacia arriba y cae (antes subía desde abajo). La vida de los ataques es la de antes y hasta un 15 % más en
  los últimos castillos, donde se llega con más poder.
- Las cartas se declaran como en ToD: nombre grande en el centro que sube a la esquina; su fondo gira en dos capas
  (0,22 y -0,38 rad/s) con viñeta y destello blanco (`declareSpell`, `updateSpellBg`).
- Perder el foco de la ventana pausa (salvo en las pruebas directas).
- Durante el minijuego se esconde el contador de FPS; `destroy()` lo devuelve según la opción.
- **Pausa, game over y victoria como en ToD** (`PauseMenu`, `GameOverMenu`, `StageClearMenu` y su `game.css`; 1 px de
  ToD = 2 px de la ventana). Las piezas se crean al abrir y se destruyen al cerrar; la animación va a mano
  (`animateMenu`, a saltos como sus `steps()`), porque en pausa los tweens están parados.
  - **Pausa**: recuadro abajo a la izquierda del campo; PAUSED / RESUME, BACK TO MAP (o BACK TO EXTRAS), RESTART.
    BACK o la tecla de pausa vuelven al juego.
  - **Game over**: campo oscurecido, GAME OVER, resultados (OBTAINED SCORE de 11 cifras, PLAYING TIME, NO OF MISSES,
    NO OF BOMBS USED; sin DIFFICULTY), raya y BACK TO MAP/EXTRAS, RESTART. Desde el mapa, tras 3 derrotas seguidas
    (`SKIP_AFTER`) sale también SKIP TO THE SONG, donde ToD pone SAVE SCORE.
  - **Victoria sin menú**: STAGE CLEAR en verde y, a los 1,4 s, la tarjeta con los mismos resultados (la puntuación
    en dorado si es récord) mientras BF sube trepando y sale por arriba. A los 3,4 s (y con BF fuera) se desvanece en
    0,5 s y se funde a negro en 0,5 s; después, la canción (desde el mapa) o Extras (`win`, `buildStageClear`,
    `animateClear`, `updateOutro`).
  - Sonidos de ToD: `menu_pause`, `menu_move`, `menu_select`, `gameover`.
- R dos veces en el mapa olvida los castillos de ese mundo (`DanmakuData.forgetDone`).

## Controles

Sección DANMAKU propia en Opciones > Controles (`dm_up/left/down/right`, `dm_shoot`, `dm_bomb`, `dm_focus` en
`ClientPrefs`). Por defecto: flechas/WASD, Z/J disparar, X/K bomba, SHIFT/L focus. Pausa con ACCEPT o BACK. El panel
enseña las teclas configuradas.

## Invariantes (no romper)

- **Diseño propio**: no se recrea ningún nivel, personaje, sprite ni patrón de Touhou (el usuario pidió la stage 3 de
  TH08 y se descartó). De Touhou solo se usan música y efectos de sonido de sus copias de los juegos.
- De Touhou Tales of Danmaku (Nyux, MIT) se usan la interfaz, los fondos, las balas, los disparos, los enemigos
  (recombinados), los efectos del jefe, la pausa, el game over, el STAGE CLEAR y sus sonidos, copiados en `art/tales_of_danmaku/` con su LICENSE. **No** sus personajes (Reimu, Marisa,
  Cirno, Rumia...), ni personajes nuevos de Touhou, ni los patrones de sus niveles (pedidos el 06/12/2026 y
  descartados: sería recrear Touhou/ToD). Los ataques son nuestros; de ToD solo se toman tipos de bala y mecánicas
  genéricas (rebote, gravedad, partirse, rayos).
- Las pruebas directas (`-danmaku`) no escriben en la partida (`DanmakuState.noSave`).
- **No usar `-dm-forget`**: la partida del usuario ya tiene récords de verdad.
- Fuentes nítidas solo a múltiplos: Sburbits a 16/24/32/48/64 (24 solo en los botones de los menús), Press Start 2P
  a 8/16.

## Cómo se prueba

- `-danmaku <jefe>` (también release) y `-extras`; `tests/test-danmaku.bat [jefe]`, `tests/test-extras.bat`.
- Solo debug: `-dm-god` (invencible), `-dm-bot` (juega solo: se concentra solo para esquivar, va a por los objetos
  que caen, no hace caso del teclado, hace deathbomb si le quedan bombas y escribe en la consola el poder al empezar
  cada ataque, los deathbombs, las muertes y la victoria), `-dm-attack <n>`, `-dm-map <mundo> <nodo>` (como si se
  entrara desde ese castillo, sin apuntar nada), `-extras-all`, `-dm-menu <pause|over|clear> <s>` (abre la pausa, el
  game over o la victoria a esos segundos del minijuego, que empiezan a contar ~3 s después de abrir la ventana;
  `clear` necesita estar en un ataque: con `-dm-attack`).
- Capturas con `shot.ps1`/PrintWindow. Moverse por los menús pide teclas: eso lo prueba el usuario.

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
