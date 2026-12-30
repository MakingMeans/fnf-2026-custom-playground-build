# Intro, portada, menú principal y logros

> Estado: hecho, pendiente de la prueba del usuario · Última revisión: 26/12/2026

Las pantallas propias del juego, todas al estilo de Hakurei II desde el 18/12/2026, como el Freeplay (su fondo, sus letras y sus colores): la **intro y
la portada** siguen el guion de ocho fotogramas `INTRO_MENU_A.png`; el **menú principal** es la maqueta D sin cerezos, y los **logros**, la B (todo en
`.claude/maquetas-menus-hk/`, local). La lista del menú va a la izquierda y, a la derecha, dentro del anillo de la luna, una «visión» (vista previa) de
lo que hay en cada opción. De la portada al menú, del menú a los logros, y de vuelta, se pasa sin fundido. La noche de Touhou del 14/12 ya no está.

## Archivos

| Archivo | Papel |
|---|---|
| `source/states/TitleState.hx` | Intro y portada |
| `source/states/MainMenuState.hx` | Menú principal (`ALL`: id, nombre, descripción y visiones de cada opción; `OPTIONS`, las que se ven) |
| `assets/shared/data/descriptions.json` | El nombre y la descripción de cada logro (`achievements`; 28/12/2026). `Achievements.init` solo dice cuáles hay (`own`), si van escondidos y hasta cuánto cuentan. Se editan en `dialogos.bat` |
| `source/states/AchievementsMenuState.hx` | Logros: cuadrícula de iconos y ficha del elegido; `ResetAchievementSubstate` borra uno |
| `source/objects/HakureiStyle.hx`, `source/objects/HakureiBackground.hx` | El estilo de Hakurei II, común con el Freeplay: colores, letras (Airnt y Eurostile), logo, barras, brillo y el fondo con su shader (`shaders/hakurei-menu.frag`) |
| `source/backend/MenuBeat.hx` | El compás de `freakyMenu`: en qué golpe va la música y el latido del anillo |
| `source/objects/Visions.hx`, `source/shaders/VisionShader.hx` | Las visiones del menú y su ondulación |
| `tools/build_menu_art.py`, `tools/menu_art/` | Dibuja el anillo y los kanjis, y prepara las visiones |
| `assets/shared/images/nightmenu/` | El anillo (`ring.png`), los cuatro kanjis y `visions/` |
| `assets/fonts/Airnt.otf`, `EurostileTBla.ttf` | Las letras: Airnt (sin ligaduras y con signos añadidos, `tools/build_menu_font.py`), y Eurostile para las descripciones de los logros |
| `assets/shared/sounds/touhou/menu_*.ogg` | Sonidos de mover, aceptar y volver: los del menú de Touhou 11 (18/12/2026, `tools/ports/touhou_menu_sfx.py`) |
| `source/backend/MenuSfx.hx` | El único sitio desde el que suenan en los menús de Psych y en las pausas normales (abajo, «Sonidos de los menús») |

## OPTIONS no se rediseña

**Decisión del usuario (14/12/2026, repetida el 26/12/2026): la pantalla de opciones (`source/options/`) se queda con el estilo original de Psych Engine**: su fondo, sus letras y sus submenús. No es algo que falte por hacer.

- No pasarla al estilo de Hakurei II, ni proponerlo, ni hacer maquetas. Que desentone con los demás menús es a propósito.
- Lo que sí lleva nuestro, y se queda: la música de Touhou (`OptionsState.ensureMusic`), los sonidos (`MenuSfx`) y las opciones añadidas. Una opción nueva se hace con las clases de Psych (`Option`, `BaseOptionsMenu`), con el mismo aspecto que las demás. La última, «Mechanic Notices» (30/12/2026, `mechanics-notices.md`).
- Descartadas el 26/12: las maquetas A, B y C de OPTIONS (`.claude/maquetas-opciones/`, local).

## La pantalla de carga

**Opción C, «lo mínimo», elegida por él (26/12/2026)** entre tres maquetas. `states/LoadingState.hx`:

- La luna y las estrellas de Hakurei II (`HakureiBackground`), a oscuras, y el anillo girando despacio arriba a la derecha (`nightmenu/ring_small`: `ring.png` reducido a 210 px).
- Abajo, el nombre de la canción (solo si se va a una canción), «NOW LOADING... N%» y una línea fina de lado a lado que se llena.
- El easter egg de Pessy sigue: ACEPTAR cinco veces. Un mod que traiga su propia pantalla de carga en HScript la sigue usando.
- Suele durar menos de 1,5 s, así que en muchas canciones casi no se ve.

## Datos

- `FlxG.save.data.introSeen`: la intro ya se vio entera una vez. Se guarda al llegar a «Press Enter».

## Comportamiento

### Intro

- Dura 21,8 s y va contada en **golpes** de `freakyMenu`: 154 por minuto desde el milisegundo 0 (`MenuBeat`). El golpe 1 cae en
  1,169 s; cada frase de la música son 12 golpes (4,675 s), con cambio de acorde en el 1, el 4, el 7 y el 10.

| Segundo | Golpe | Qué pasa |
|---|---|---|
| 1,17 | 1 | Sobre negro: «Friday Night Funkin' / by the Funkin' Crew» |
| 5,84 | 13 | «Music from the Touhou Project / by ZUN»; el fondo empieza a asomar |
| 10,52 | 25 | «They say that on Friday nights / the moon comes down to listen»; el fondo, a medias |
| 15,20 | 37 | «And whoever holds the microphone / must sing until it goes down»; el fondo, casi entero |
| 19,87 | 49 a 50,5 | Entra la melodía: caen los cuatro kanjis, **dos por golpe** |
| 21,04 | 52 | Siguiente cambio de acorde, con destello: el logo entra desde la izquierda, pasándose un poco, y los kanjis se recogen debajo |
| 21,24 y 21,82 | 52,5 y 54 | «♪ Playground 2026» y «Press Enter» |

- Cada letrero (`CARDS`) dura una frase. La primera línea, blanca, sale en el golpe 1 y la segunda, rosa, en el 4, escritas a máquina: una letra cada
  0,03 s, como el aviso de Hakurei II (menos de un segundo por línea). Quietas en su sitio: las letras salen de izquierda a derecha.
- Lo oscuro que está el fondo en cada golpe, en `SHADES`: negro al empezar y, al final, el mismo 20 % del menú.
- Los kanjis empiezan a caer medio golpe antes y tocan justo en el suyo. Destellan el primero y, más fuerte, el logo.
- De la melodía a «Press Enter» van dos segundos. Hasta el 18/12 eran 4,7 y se le hacía lento.
- Manda la música. Su posición avanza a saltos de 20 ms, así que el reloj es el del sistema, anclado a ella (`anchor`): medido en la primera versión,
  cada cosa sale de 10 a 25 ms después de su golpe. Cuenta también el retraso de audio de las opciones (`noteOffset`).
- **La primera vez no se puede saltar.** Una vez vista entera, ENTER la salta (aviso «Enter skip» abajo a la derecha).
- Todo sale de `show(golpe)`: saltarla es ponerlo en `END`. No hay animaciones sueltas que se puedan quedar a medias.
- Solo sale al abrir el juego (`initialized`) o al recargar los mods. Volviendo del menú, la portada está ya montada.
- Al pulsar ENTER, «Press Enter» parpadea, los kanjis se van y, con el logo quieto, entra el menú sin fundido, que se lo lleva a su esquina.
- `金曜夜奏` quiere decir «concierto del viernes por la noche».

### Menú principal

- Fondo de Hakurei II (`HakureiBackground`) con un velo negro al 20 %. Sin cerezos (decisión del usuario) ni sus pétalos: solo el anillo de la luna,
  en rosa, que gira despacio y late con la música; dentro, la visión, recortada en círculo para no tapar sus letras.
- Arriba a la izquierda, «Friday Night Funkin'» y «♪ Playground 2026» en rosa. Debajo, la lista grande (Airnt 44): la elegida en rosa y 25 px a la
  derecha; las demás, blancas al 60 %. Debajo del anillo, la descripción de la opción. La versión de Psych ya no sale ahí (26/12/2026); el motor está en los créditos.
- Opciones: Story Mode, Freeplay, Codes, **Danmakus** (era Extras hasta el 25/12/2026; por dentro sigue siendo `extras`), Achievements, Credits, Options y **Exit** (25/12/2026; Mods se quitó el 18/12/2026). **Credits no sale hasta ver un final** (`credits.md`). Arriba y abajo, la rueda o el ratón las cambian.
- Las opciones con varias visiones se turnan solas cada 4,2 s; izquierda y derecha las pasan a mano.
- **Llegada desde la portada** (`fromTitle`): el logo va del centro a su esquina (0,6 s) y las opciones entran detrás desde muy a la izquierda, una cada
  0,1 s, como en Hakurei II, mientras el anillo crece hasta su sitio. Desde los logros, todo por la izquierda y más corto. Detrás de un fundido, ya montado.
- Al elegir, la opción parpadea y todo lo demás se desvanece, también el anillo y la visión, que no cambia de tamaño (decisión del usuario, 18/12/2026);
  se entra con el fundido de siempre. A los logros,
  el menú se aparta a la izquierda y se pasa sin fundido.
- **Exit, y también ESC** (él, 25/12/2026: ESC ya no repite la intro): `ExitSubState` pregunta «¿seguro?» en un cuadro de Undertale. Con «sí», y si la primera sesión de Raymond ya ha pasado, ella dice, sin
  dibujo, que lo estará esperando (`exit_first` la primera vez y `exit` después, en `raymond/script.json`), y el juego se cierra. Al confirmar, la música se apaga en medio segundo y no vuelve (27/12/2026: el menú, debajo, la volvía a subir).

### Logros

- Mismo fondo que el menú, con el velo al 55 % (cambia poco a poco al pasar de uno a otro).
- Barra de arriba: «★ Achievements» y, a la derecha, «unlocked 5 / 7» con su barra. Abajo, las teclas.
- Una cuadrícula de iconos de 100 px, **diez por fila**, con el nombre debajo (21/12/2026: antes era una fila que se salía de la pantalla). Se ven
  dos filas; con más, la vista baja o sube lo justo para tener a la vista la del elegido, y a la derecha sale una barra con lo que queda. El elegido,
  con borde y brillo rosas. Los que faltan, con la interrogación de lo cerrado del Freeplay y «? ? ?».
- Debajo, la ficha del elegido: icono grande, nombre, descripción (también de los que faltan), estado, número y, si tiene contador, su progreso con barra.
- Izquierda y derecha, uno a uno (de una fila pasa a la siguiente); arriba, abajo y la rueda, de fila en fila en la misma columna (desde la última,
  a la primera; si la fila es corta, al último). El ratón elige el que tiene debajo. Salen los no ocultos y los ocultos ya conseguidos, por orden.
- RESET pregunta y borra el elegido.
- **La lista** (20/12/2026, `Achievements.init`, por grupos): canciones (Perfectionist pide un **99 %** desde el 26/12/2026, What a Funkin' Disaster! **menos del 30 %**;
  fuera Toaster Gamer; desde el 27/12/2026, High Five, Sixth Sense, Art Class y Heart to Heart —la primera canción **ganada** con quinta tecla, con seis, con dibujo y con batalla de alma— y Warming Up, Handle With Care,
  Fingers on Fire y Not Even Human —la primera de dificultad 7, 8, 9 y 10—), exploración (Welcome to the Warp Zone, Click!, Open the Box, Something's Off...), cada mundo con su castillo, todo al 100 % y
  su danmaku sin que te den y con todas sus cartas capturadas (`world1_castle`, `_complete`, `_nohit`, `_spells`: Let There Be Victory, Pure Harmony, Untouched Wings,
  Frog in a Jar; W2 y W3 desde el 21/12/2026: Over the Edge, Not a Stone Unturned, Light on the Rocks, Mind Reader y Forged in Blue, Iron to the Core, Blue Steel, Full Freezer; el de las cartas sustituye desde el 30/12/2026 al de no usar bombas, y suma las de todas las partidas, también en EXTRAS: `DanmakuState.checkSpells`), de star power
  (`star_power_1`, `_8`, `_30`, `_50`, `_67`, `_70` y `_120`: A Star Is Born, Star Collector, Constellation, Halfway to the Sky, Six Seven Stars, Seventy Shining, Every Star in the Sky; desde el 24/12/2026, `_200`, `_350` y `_436` (`_408` hasta el 25/12, `_420` hasta el 28/12 y `_437` hasta el 29/12: va con el total de estrellas): Respect, Brighter Than Her y There Are No More Stars) y Raymond (sus cuatro finales, ocultos: `raymond_bad1` a `_bad3` y `raymond_good`; y Shady Download, `raymond_met`, oculto: con su primera sesión acabada, al llegar al menú principal, 24/12/2026) y muertes (First Blue Balls, Getting Used to It con 10, Still Standing? con 50 y Six Seven con 67, con contador; y desde el 24/12/2026 los de los vídeos del game over de Vocaloid, Number One Princess y Teto Territory, `songs.md`).
- Los de mecánicas (`first_*`): la canción avisa cuando sale (`PlayState.sawMechanic`) y se dan en `endSong`, sin bot, sin practice y sin las teclas de prueba. Los de dificultad, con la de `data/freeplay.json`.
- Cuándo: los de exploración, los de star power (`OverworldData.starPower()` ≥ el escalón, `Achievements.STAR_POWER_STEPS`) y los de cada mundo, al entrar al mapa si la partida ya los cumple (`OverworldState.checkAchievements`; Open the Box,
  también al empezar una canción del mapa con objetos en uso o al usar el Skip Ticket); los del danmaku, al ganarlo (`DanmakuState.win`, el
  `castle<N>` de cada mundo, sin bot); las muertes, en cada game over de una canción sin botplay (`PlayState.countDeath`; no las del danmaku).
- **Dibujos** (`tools/build_achievements.py`): pixel art de 30x30 a x5, con marco y fondo tramado del color de su grupo y un dibujo del juego encima
  (la versión 2, elegida el 20/12/2026). Desde el 21/12/2026, también los ocho de Psych. Las reglas para hacer los que falten, en
  `specs/achievement-art.md`.

### Sonidos de los menús

El estándar (26/12/2026, él) son los de Touhou 11: moverse, aceptar, volver y error. En código, `backend/MenuSfx` (`move`, `ok`, `back`, `wrong`);
ningún menú nuevo usa `scrollMenu`, `confirmMenu` ni `cancelMenu`. Se quedan con lo suyo los que imitan a Undertale, el mapa y las pausas de un mod.

| Menú | Moverse | Aceptar | Volver |
|---|---|---|---|
| Menú principal, Freeplay, DANMAKUS, logros, créditos, «¿seguro que quieres salir?» | `touhou/menu_select` | `touhou/menu_ok` | `touhou/menu_cancel` (cerrado o error: `menu_invalid`) |
| Opciones y todas sus pantallas (notas, controles, retraso, gráficos, visuales, jugabilidad, idioma), modificadores, borrar récord, aviso de versión nueva | `touhou/menu_select` | `touhou/menu_ok` | `touhou/menu_cancel` (pegar un color mal: `menu_invalid`) |
| Pausa de las canciones (la normal y la de Hakurei II; al abrir, la normal suena `touhou/pause`) | `touhou/menu_select` | `touhou/menu_ok` | `touhou/menu_cancel` (también «Resume») |
| Pausa de Doki Doki | `ddto/pause_scroll` | `ddto/pause_confirm` | (no tiene) |
| Pausa de Mario's Madness | `mario_madness/pause_scroll` | `mario_madness/restart` al reiniciar | (no tiene) |
| Pausa de Bikini Horrors | `bikini/pause_scroll` | `bikini/pause_confirm` | `bikini/pause_cancel` |
| Pausas de Gorefield, Sonic.exe, World of Chaos y Dustin | las de su mod | las de su mod | las de su mod |
| Game over de Star Gamble y de Hakurei II, aviso de destellos | `touhou/menu_select` | `touhou/menu_ok` | `touhou/menu_cancel` |
| Aviso de logro | | `touhou/extend` | |
| Nota del código de apagado (estilo Undertale) | `raymond/snd_squeak` | `raymond/snd_select` | `raymond/snd_squeak` |
| Pantalla de códigos | las de Gorefield (`gorefield_codes/`) | | |
| Mapa: menú previo, inventario, lista de niveles, mapa, objetos, notas, tutoriales | `cards/move` | `cards/equip` | `overworld/back` (error: `overworld/wrong`) |
| Cajas de Raymond y tiendas | las de Undertale y las de cada tienda | | |

### Común

- El reloj del fondo y lo oscuro de su velo son estáticos (`HakureiBackground`): de una pantalla a otra sigue donde iba.
- El anillo late con la música, una vez por compás (3 golpes: `MenuBeat.pulse`).
- Con «Flashing Lights» apagado, los destellos de la intro quedan al 25 % y «Press Enter» no parpadea al pulsarlo. Sin «Shaders», las visiones no ondulan
  y el fondo es un tono liso.

## Invariantes (no romper)

- **Ni BF, ni GF, ni altavoces, ni notas** en la portada (decisión del usuario). Las visiones son capturas del juego y ahí sí puede salir BF en el mapa.
- La primera vez, la intro no se salta (decisión del usuario).
- Nada de la intro se coloca a ojo: todo en un golpe de la música, y los textos, en inglés.
- Los letreros no salen palabra por palabra (se probó y no le gustó): a máquina y deprisa, como en el guion que aprobó.
- Entre la portada, el menú y los logros no se llama a `Paths.clearStoredMemory()`: se notaría el corte. `TitleState` solo limpia al abrir el juego.
- Sin cerezos en el menú (decisión del usuario, 18/12/2026); ni la portada ni la intro los llevan tampoco.
- Desde el susto de Raymond (`docs/specs/raymond.md`), la segunda línea del logo dice «♪ Raymonds Revenge 2027». Ella, cuando toca, sale antes de la intro (`TitleState.create`).
- El logo está en el mismo sitio en la portada y al llegar al menú (`TitleState.LOGO_X`, `LOGO_Y`; los dos lo sacan de `HakureiStyle.logo()`).
- La pantalla de opciones se queda como está (`menus-and-flow.md`).

## Cómo añadir o cambiar una visión

1. Captura de 1280x720 en `.claude/maquetas-menus/visiones/<nombre>.png` (local).
2. El centro y el diámetro del círculo que se enseña, en `VISIONS` de `tools/build_menu_art.py`, y `python tools/build_menu_art.py --visions <nombre>`.
3. El nombre, en la opción que toque de `OPTIONS` (`MainMenuState`). Una imagen nueva se copia también a las builds.

## Cómo se prueba

- `-title [-intro-at <s>] [-intro-seen]`, `-mainmenu` y `-achievements`, siempre con `-mute`; se recorren con `-press` (`guides/testing.md`).

## Historial

| Fecha | Cambio |
|---|---|
| 14/12/2026 | Primera versión, elegida entre cuatro maquetas (`.claude/maquetas-menus/`, local) |
| 14/12/2026 | La intro, sincronizada de verdad con la música (el compás estaba mal medido: 72 ms y cruzado con las frases) y con textos nuevos: cuatro letreros en vez de seis |
| 14/12/2026 | Los letreros vuelven a salir por líneas, los kanjis van uno por golpe y la cámara empieza tres pantallas más arriba y cae acelerando. Borradas las imágenes del menú de Psych |
| 18/12/2026 | Fuera la opción Mods. El menú y los logros, al estilo de Hakurei II (maquetas D sin cerezos y B, elegidas entre diez); las visiones, en círculo |
| 18/12/2026 | La intro y la portada, también al estilo de Hakurei II, con los mismos textos y golpes; el logo viaja entre la portada y el menú. Fuera la noche de Touhou (`NightScene`, `NightText`, sus capas y P052) |
| 18/12/2026 | Corregido tras su revisión: el título de la intro sale en dos segundos, la visión no se agranda al elegir y las letras repetidas ya no se juntan |
| 19/12/2026 | Las tres visiones de EXTRAS, del danmaku nuevo (pantalla de elegir, oleadas y Daiyousei) |
| 21/12/2026 | Logros en cuadrícula de diez por fila (dos a la vista, barra a la derecha; arriba y abajo cambian de fila) y los ocho de Psych redibujados a nuestro estilo |
| 21/12/2026 | Logros de W2 y W3 y siete de star power (el de 120 no se alcanza con las 50 estrellas de hoy) |
| 26/12/2026 | Los sonidos de menú de Psych que quedaban (opciones, modificadores, pausas...) pasan a los de Touhou (`MenuSfx`) |
| 25/12/2026 | CREDITS, escondido hasta ver un final; EXTRAS pasa a DANMAKUS; las 18 visiones, rehechas con el juego de hoy (mundos, canciones que eligió, bombas y créditos) |
| 29/12/2026 | La visión de EXIT: BF llega a la puerta del final de un nivel de plataformas, y desde que se conoce a Raymond, ella espera dentro (elegida por él entre tres maquetas; la dibuja `way_out`, en `tools/build_menu_art.py`) |
| 27/12/2026 | Opción PLATFORMING debajo de DANMAKUS (los niveles de los castillos amarillos, sueltos: `platforming.md`); ocho logros nuevos; EXIT calla la música |
