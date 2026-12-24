# Raymond: la primera sesión y las visitas

> Estado: primera sesión programada, pendiente de la prueba del usuario · Última revisión: 24/12/2026
> El resto de su historia (el código en Hellbent, los danmakus, los cuatro finales y TASK KILLER) está definido en `docs/PLAN_RAYMOND.md` y **no se programa hasta que él lo diga**.

La Reimu negra vive en esta copia del juego. En una partida sin empezar sale ella en vez de la intro: pregunta el nombre, pide una key card falsa, apuesta una canción (TR-BK, que se puede
ganar) y, al ganarla, un todo o nada con otra (Killbind, que no); después da un susto y le cambia el nombre y el icono al juego. Luego sale la intro de siempre y, de vez en cuando, una visita suya. Desde
entonces, al superar el castillo final de cada mundo hay una charla con ella, que deja un txt en Documentos. Todo lo que dice va en inglés.

## Archivos

| Archivo | Papel |
|---|---|
| `source/backend/Raymond.hx` | Lo que no se ve: por dónde va la partida, el nombre del PC, la tarjeta falsa, la key card, el código, sus archivos, la tienda, el título y el icono |
| `source/backend/RaymondCastles.hx` | Las charlas de los castillos finales, sus txt y lo que presume de saber del PC |
| `source/states/RaymondState.hx` | Todas las escenas menos las dos canciones |
| `source/objects/RaymondDialogue.hx` | El cuadro de diálogo: letra a letra, con su pitido y tres tonos (normal, `laugh`, `creepy`). También sin cuadro, sobre negro |
| `assets/shared/data/raymond/script.json` | Todo lo que dice. Cada frase: `[cara, texto, tono, acción]` (los dos últimos, opcionales) |
| `art/raymond/shop.html`, `art/raymond/fumos/` | La página de la tienda (se edita aquí) y los fumos de Reimu que dio el usuario; `angry` es `classic` con cejas |
| `assets/shared/data/raymond/shop.html` | La página ya montada (`tools/build_raymond.py pagina`), con los huecos `{{...}}` que rellena `Raymond.openShop` |
| `tools/build_raymond.py` | Hace los dibujos, el susto, los iconos y los sonidos a partir de `.claude/maquetas-raymond/` (local), y la página |
| `source/backend/Native.hx` | Windows: nombre de la cuenta, RAM instalada, abrir un archivo, leer y poner el icono de un `.exe`, abrir un programa, cerrarse en el acto (`quit`) y las cantidades del PC (`pcFact`) |
| `source/states/stages/KillbindStage.hx` | Las dos canciones, TR-BK y Killbind, del mismo mod (`docs/SONG_PORTS.md`) |

Los nueve dibujos son la Reimu de Touhou 12.3 en negro. Vienen cortados a regla por los lados: `soften_cuts` solo ondula ese borde y le pone contorno, **sin tocar lo que haya cerca** (un remate más ancho partía el gohei y se comía las cintas; 24/12/2026).

Huecos de las frases: `{PLAYER}` (el nombre escrito), `{PCNAME}`, `{TIME}`, `{RAM}`, `{TRIES}` (muertes en sus canciones), `{N}` (key cards falladas), `{DAYS}` (días sin abrir el juego), `{FOLDER}` (dónde está la carpeta), `{SCROLL}` (Upscroll o Downscroll), `{STARS}` (star power) y `{CASTLES}` (castillos finales superados).

**Ninguna frase pasa sola**: todas esperan a ENTER (24/12/2026, petición del usuario). En el cuadro lo dice el triángulo; sobre negro, `[ENTER]` abajo a la derecha. En la risa larga, sigue riéndose hasta que se
acaban sus frases.

## Voz y sonidos

Como en Undertale: un pitido cada dos letras, que no corta al anterior (tres `FlxSound` por turnos), a volumen 0,9 y con el sonido subido 8 dB; la música, a 0,4. Los menús llevan sonidos de Undertale (`raymond/snd_*`, todos
con el pico en −5 dB): `squeak` al moverse o decir que no, `select` al elegir, `noise` para las luces y lo que no vale, `impact` en los carteles de la apuesta, `power` con la key card buena, `bell` al decir su nombre y al dejar un txt,
`vaporized` al deshacerse YES y NO; y `dustin/undertale/snd_hurt1` con la key card mala.

## Por dónde va: `raymondPhase`

| Fase | Qué ha pasado | Al volver a abrir el juego |
|---|---|---|
| 0 | Nada | La primera sesión, **solo si la partida no tiene progreso** (ni niveles, ni EXP, ni cartas) |
| 1 | Se ha presentado | Lo comenta y pregunta el nombre |
| 2 | Sabe el nombre; pide la key card | Lo comenta y vuelve al menú de la key card |
| 3 | Key card buena | Lo comenta y va a la apuesta |
| 4 | Apuesta hecha | Lo comenta y va a TR-BK |
| 5 | TR-BK ganada | Lo comenta, felicita y propone el todo o nada |
| 6 | Todo o nada hecho | Lo comenta y va a Killbind |
| 7 | Killbind perdida | Se ríe y da el susto |
| 8 | Susto dado: título, icono y portada nuevos | Habla sobre negro |
| 9 | Acabada | La charla de un castillo, si quedó a medias; si no, la intro y, en una de cada cuatro veces o tras tres días sin abrirlo, una visita |

- `Raymond.due()` lo decide en `TitleState`, una sola vez por arranque. El aviso de luces parpadeantes de Psych sale antes que ella en una instalación nueva.
- «Reimu», «Raymond» y «Gaster» (y sus nombres enteros) cierran el juego en el acto. Se guarda solo cuál fue, para comentarlo al volver.
- `partida-nueva.bat` borra también sus datos: una partida nueva empieza por ella. Los campos son los `raymond…` de `ProgressSetter.STORY_FIELDS`.

## La tarjeta, la página y la key card

**Ella no tiene los datos de la tarjeta** (24/12/2026, decisión del usuario): ha encontrado un archivo protegido que, no sabe por qué, no puede leer (solo ve `####`). Por eso quiere que los escriba el jugador en su página: la key card solo
sale con los datos buenos, así que meter la correcta significa que los ha escrito, y entonces sí los tiene. El txt lo dice también: solo lo lee quien está delante de la pantalla, y no hay que escribirlo en páginas que abre otro.

- Cada partida tiene su tarjeta inventada, su sal y su código de 32 caracteres, todos al azar.
- La key card son 16 caracteres que salen de esos datos con FNV-1a. El juego y la página hacen la misma cuenta por separado: no se hablan.
- `your_card_info.txt` va a `Documentos/VERY_IMPORTANT_STUFF`; si Windows no deja, a esa carpeta junto al juego. Se vuelve a escribir cada vez que se abre la tienda, por si se ha borrado.
- La página es una web de 2003 que se puede recorrer: Home, Key Cards, Help (dónde está el archivo, qué hacer con la key card), galería de fumos, libro de visitas y About us. Lleva icono de pestaña, barra de ventana (minimizar,
  maximizar, cerrar con aviso), Back, adelante y Home; cada sección es un `#`, así que el botón de atrás del navegador también vale, y la key card sigue ahí al volver. Las imágenes son **fumos de Reimu, nunca Raymond** (decisión del usuario).
- La página se escribe en la carpeta de datos del juego (`shop/offering_box.html`) y se abre en el navegador. Desde el susto lleva el botón de apagarla (sección Shut down, con el fumo enfadado) y queda una copia en su carpeta. El botón es un engaño: con el
  código bueno solo manda a meterlo dentro del juego.

**Reglas para que la broma no haga daño (no quitarlas):**

- El número empieza por `0000` (no es de ningún banco) y no cumple Luhn: no puede confundirse con una tarjeta.
- Los campos de la página no son `input` ni hay formulario: el navegador no ofrece tarjetas guardadas. Lo que no sean los datos falsos se rechaza y se borra, sin guardarse.
- La página no puede hacer peticiones (`default-src 'none'`) y lleva un pie que dice que es de un videojuego y que no se escriba ahí una tarjeta de verdad. **No publicarla.**
- El juego solo escribe en esas dos carpetas. El nombre del PC no va a la partida, ni al log, ni a Discord.

## Las dos canciones

La apuesta habla de una sola canción. Al ganar **TR-BK**, Raymond felicita al jugador, hace como que cumple (la tarjeta, la RAM y el alma) y propone un **todo o nada** a cambio de dejar el ordenador. Las dos veces, YES
y NO se deshacen antes de poder elegir, con el tajo del cuchillo de Undertale sobre el alma (`raymond/slash.png`, los `spr_strike` del repositorio que pasó él, `Giaxeri/Determination-Battle-Simulator`; suena `dustin/undertale/snd_laz`). Al partirse el alma suena
el golpe de Undertale (`dustin/undertale/snd_hurt1`) y, con las letras, el de desvanecerse (`raymond/snd_vaporized`, del mismo repositorio). Después desaparece sin animación, se apaga la luz, se oye su risa (la corta la primera vez y la media la segunda) y empieza la canción.

`Raymond.playing` está puesto mientras se juegan. Con él:

- no hay botplay, práctica ni modificadores (`ClientPrefs.getGameplaySetting` da los valores de siempre), ni editores;
- la pausa solo tiene Resume, Restart Song y Options;
- el game over no deja volver: Raymond se burla en su cuadro, sin dibujo (`game_over` en orden y luego `game_over_random`), y una de cada cuatro veces se oye su risa;
- al acabar (TR-BK ganada, o el final obligado de Killbind), `PlayState.endSong` guarda la puntuación y los fallos (`saveBest`, los mismos que se ven en Freeplay) y va a `Raymond.songOver()`;
- **no dan logros ni cuentan sus muertes para ellos** (decisión del usuario, 24/12/2026): nada salta en mitad de su historia. Desde Freeplay, como cualquier canción.

**Antes de TR-BK pregunta si se juega con upscroll o downscroll**, si está seguro, y lo guarda en las opciones (`ClientPrefs.data.downScroll`); solo la primera vez.

**El final de TR-BK** (24/12/2026, idea del usuario): 0,35 s después de la última nota del jugador (`KillbindStage.slash`), el tajo de Undertale cae sobre el icono de BF y le deja la vida al mínimo, sin matarlo. Solo en su historia, no en Freeplay. Después ella
hace como que no sabe nada y acaba admitiendo que era demasiado fácil para el jugador (`won_slash`). **Con un full combo** (`raymondPerfect`), en vez de `won` dice `won_perfect`.

Su risa solo suena cuando su dibujo no está en pantalla, y el pitido de sus frases sigue sonando mientras se ríe (decisiones del usuario).

## El título y el icono

- Antes del susto, el `.exe` lleva el icono de FNF (`art/icons/`); el 夜 está en `art/icons/night/`.
- Tras el susto, `Raymond.redecorate()` copia el `.exe`, le pone el icono nuevo a la copia, renombra el que está abierto a `.old`, pone la copia en su sitio, la abre y cierra este **en el acto** (`Native.quit`). Al arrancar se borra el `.old`.
- **No cambiarlo por `Sys.exit`**: tarda en cerrarse y, en debug, la copia nueva se conecta al puerto de depuración (6972) de la vieja y se queda esperándola, sin ventana. Era el fallo de «no se volvió a abrir» del 24/12/2026.
- Si algo falla, el juego sigue abierto y cambia solo la ventana.
- Un `.exe` recién compilado vuelve a traer el icono de FNF: al arrancar, `Raymond.boot()` lo cambia sin cerrarse si la partida ya pasó el susto. Con una partida nueva, al revés.
- El título de la ventana pasa a «FNF 2027 Raymonds Revenge» y la portada, a «♪ Raymonds Revenge 2027».

## Las charlas de los castillos

Con la primera sesión acabada, al superar **por primera vez el castillo final de un mundo** (el del danmaku, W1 a W14) sale ella antes de volver al mapa (`RaymondCastles.beaten`, desde `OverworldState.completeCurrentNode`), comenta cómo va
el jugador y deja un txt en `VERY_IMPORTANT_STUFF`. Los textos, en `script.json`: `castle_world<n>` (la charla) y `note_world<n>` (el nombre del txt y sus líneas).

- El mundo queda apuntado (`raymondCastle`) hasta que acaba la charla: si se cierra el juego, sale al volver a abrirlo. Los ya hechos, en `raymondChats`.
- Cada txt presume de algo del PC, y el de W14 lo junta todo: cosas en el escritorio (W1), GB libres (W2), pantalla (W3), horas encendido (W4), núcleos y RAM (W5), Descargas (W6), batería (W7), nombre (W8), Imágenes (W9), papelera (W10),
  días de Windows (W11), procesos (W12) y nombre del equipo (W13).
- **Solo cantidades**: no se mira ni se guarda el nombre ni el contenido de ningún archivo suyo, y nada sale del PC. Si un dato no se puede saber (la batería de un sobremesa), esa línea no se escribe.
- Una partida empezada antes de que existiera Raymond (fase 0) no tiene charlas.

Que el star power sirve contra ella solo se insinúa: le molesta en varias charlas y visitas, y lo dice la tercera línea del tutorial «STAR POWER» (`specs/cards.md`).

El logro oculto **Shady Download** (`raymond_met`) se da al llegar al menú principal con la primera sesión acabada.

## Pruebas (solo debug)

`-raymond <escena>` abre esa escena: `start`, `closed`, `name`, `pc`, `shop`, `menu`, `card`, `laugh`, `bet`, `choice`, `leave` (con `-raymond-phase 5`, a Killbind), `won`, `scroll`, `castle` (con `-raymond-world world<n>`), `map` (lo mismo, como si se acabara de ganar ese castillo: charla y mapa), `end` (Killbind desde el segundo 94; con `-raymond-phase 4`, el final de TR-BK), `lost`, `scare`, `after` o `visit`. Se le puede añadir:

- `-raymond-pc <nombre>`: el nombre del ordenador que ve ella. **Usarlo siempre en las capturas**, para que no salga el de verdad.
- `-raymond-type <texto>`: lo escribe solo en el primer cuadro que salga; `KEY` es la key card buena.
- `-raymond-phase <n>`: empieza con esa fase.
- `-raymond-bot`: sus dos canciones, en botplay (solo en debug); sirve para ver el diálogo de full combo.
- `-press "accept@3,…"`: pulsaciones, como en los menús.

- `-raymond-swap`: con la escena `scare`, cambia de verdad el icono del `.exe` de debug y lo vuelve a abrir. La segunda vez, como la partida de prueba no ha pasado el susto, lo devuelve al de antes.

`-raymond` cuenta siempre como prueba: la partida es una copia en memoria, los archivos van a `raymond_test/` junto al `.exe`, no se abre el navegador y no se toca el icono. Con `-mute`, además, sin sonido.
