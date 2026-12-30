# Raymond: la primera sesión, las visitas y el final

> Estado: programado entero, pendiente de la prueba del usuario · Última revisión: 24/12/2026
> Las viñetas de los finales tienen su visto bueno en el enfoque (25/12); sus frases y los textos de los créditos son **provisionales** (míos): los define él. El TASK KILLER está en `docs/specs/task-killer.md`; sus dos batallas, en `docs/specs/danmaku.md`; el reparto, en `docs/PLAN_RAYMOND.md`.

La Reimu negra vive en esta copia del juego. En una partida sin empezar sale ella en vez de la intro: pregunta el nombre, pide una key card falsa, apuesta una canción (TR-BK, que se puede
ganar) y, al ganarla, un todo o nada con otra (Killbind, que no); después da un susto y le cambia el nombre y el icono al juego. Luego sale la intro de siempre y, **cada vez que se abre el juego**, una visita suya antes. Desde
entonces, al superar el castillo final de cada mundo hay una charla con ella, que deja un txt en Documentos. Al final, Fate - Gotta Go (el castillo de la isla de W13) da el código que la apaga y Broken Reality y Unbeatable acaban en ella, con cuatro finales. Todo lo que dice va en inglés.

## Archivos

| Archivo | Papel |
|---|---|
| `source/backend/Raymond.hx` | Lo que no se ve: por dónde va la partida, el nombre del PC, la tarjeta falsa, la key card, el código, sus archivos, la tienda, el título y el icono |
| `source/backend/RaymondCastles.hx` | Las charlas de los castillos finales, sus txt y lo que presume de saber del PC |
| `source/states/RaymondState.hx` | Las escenas de la primera sesión, las visitas y las charlas, menos las dos canciones |
| `source/backend/RaymondFinale.hx` | El final: cuándo empieza cada parte, qué hace falta y por dónde va (`raymondFinale`) |
| `source/states/RaymondFinaleState.hx` | Las escenas del final (hereda el escenario, el cuadro y la voz de `RaymondState`) |
| `source/states/StaffRollState.hx` | Los créditos que salen al acabar un final, con su carta (`docs/specs/credits.md`). Los cortos de antes se ven desde CREDITS |
| `source/states/stages/objects/RaymondDrain.hx` | You Are sin bastante star power: vacía la vida desde 4:00 |
| `source/substates/ShutdownNoteSubState.hx` | La nota con el código, abierta, con su `COPY` (estilo Undertale, sonidos incluidos) |
| `assets/shared/images/raymond/endings/` | Las 18 viñetas de los finales, de 200x108, que salen a x3 (`tools/build_raymond_endings.py`) |
| `source/objects/RaymondDialogue.hx` | El cuadro de diálogo: letra a letra, con su pitido y tres tonos (normal, `laugh`, `creepy`). También sin cuadro, sobre negro. **La voz lenta (`creepy`), solo en la frase clave de una escena** (él, 25/12): como mucho una, y dos o tres solo tras Killbind y en la caída del puente |
| `assets/shared/images/raymond/<cara>.png` | Sus dibujos: **los nueve de siempre** (`neutral`, `happy`, `angry`, `confident`, `confused`, `defeated`, `determined`, `surprised`, `worried`), que siguen siendo los que más salen, y dieciséis más. El usuario los eligió uno a uno el 24/12/2026: tal como llegaron de GPT, `crazed`, `shadow_eyes`, `shadow`, `shocked`, `fumo`, `furious` y `gasp`; con mis retoques, `smug`, `mocking`, `puzzled`, `grin`, `sinister`, `grab` e `innocent`; `stare` es `crazed` con las mismas pupilas movidas a donde marcó el usuario, para que mire al jugador (en lugar de la sonrisa maníaca, descartada; `herramientas/mira_al_jugador.py`); y `fedup` (hartazgo), con el ojo cerrado de la versión 5. Los escala y los pone `herramientas/al_juego.py`, en `.claude/raymond-gpt-24-12/` (local, con todas las versiones). **Los nuevos amplían, no sustituyen**: en una frase que ya tenía uno original, se queda el original |
| `assets/shared/data/raymond/script.json` | Todo lo que dice. Cada frase: `[cara, texto, tono, acción]` (los dos últimos, opcionales) |
| `art/raymond/shop.html`, `art/raymond/fumos/` | La página de la tienda (se edita aquí) y los fumos de Reimu que dio el usuario; `angry` es `classic` con cejas |
| `assets/shared/data/raymond/shop.html` | La página ya montada (`tools/build_raymond.py pagina`), con los huecos `{{...}}` que rellena `Raymond.openShop` |
| `tools/build_raymond.py` | Hace los dibujos, el susto, los iconos y los sonidos a partir de `.claude/maquetas-raymond/` (local), y la página |
| `source/backend/Native.hx` | Windows: nombre de la cuenta, RAM instalada, abrir un archivo, leer y poner el icono de un `.exe`, abrir un programa, cerrarse en el acto (`quit`) y las cantidades del PC (`pcFact`) |
| `source/states/stages/KillbindStage.hx` | Las dos canciones, TR-BK y Killbind, del mismo mod (`docs/SONG_PORTS.md`) |

Los nueve dibujos son la Reimu de Touhou 12.3 en negro. Vienen cortados a regla por los lados: `soften_cuts` solo ondula ese borde y le pone contorno, **sin tocar lo que haya cerca** (un remate más ancho partía el gohei y se comía las cintas; 24/12/2026).

Huecos de las frases: `{PLAYER}` (el nombre escrito), `{PCNAME}`, `{TIME}`, `{RAM}`, `{TRIES}` (muertes en sus canciones), `{N}` (key cards falladas), `{DAYS}` (días sin abrir el juego), `{FOLDER}` (dónde está la carpeta), `{SCROLL}` (Upscroll o Downscroll), `{STARS}` (star power) y `{CASTLES}` (castillos finales superados).

**Ninguna frase pasa sola**: todas esperan a ENTER (24/12/2026, petición del usuario). Lo dice el triángulo: en el cuadro, en su esquina; sobre negro, debajo del texto. Ninguna pantalla suya dice qué tecla es cada cosa (24/12/2026, él lo pidió): ni el nombre, ni la key card, ni las visitas, ni los créditos. En la risa larga, sigue riéndose hasta que se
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
| 9 | Acabada | La charla de un castillo, si quedó a medias; si no, **siempre** una visita y después la intro (él, 27/12/2026; antes, una de cada cuatro). **Con un encuentro de archivos pendiente, ella no sale** (él, 30/12/2026): sale el encuentro, y lo suyo queda para la vez siguiente. Abajo, «Girls are now playing...» con el yin-yang de Reimu de Touhou 11 dando vueltas (`raymond/orb.png`) |

- `Raymond.due()` lo decide en `TitleState`, una sola vez por arranque. El aviso de luces parpadeantes de Psych sale antes que ella en una instalación nueva.
- «Reimu», «Raymond» y «Gaster» (y sus nombres enteros; el de Gaster, también «Alabaster») cierran el juego en el acto. Se guarda solo cuál fue, para comentarlo al volver.
- `partida-limpia.bat` borra también sus datos: una partida nueva empieza por ella. Los campos son los `raymond…` de `ProgressSetter.STORY_FIELDS`.

## La tarjeta, la página y la key card

**Ella no tiene los datos de la tarjeta** (24/12/2026, decisión del usuario): ha encontrado un archivo protegido que, no sabe por qué, no puede leer (solo ve `####`). Por eso quiere que los escriba el jugador en su página: la key card solo
sale con los datos buenos, así que meter la correcta significa que los ha escrito, y entonces sí los tiene. El txt lo dice también: solo lo lee quien está delante de la pantalla, y no hay que escribirlo en páginas que abre otro.

- Cada partida tiene su tarjeta inventada, su sal y su código de 32 caracteres, todos al azar.
- La key card son 16 caracteres que salen de esos datos con FNV-1a. El juego y la página hacen la misma cuenta por separado: no se hablan.
- Al meter la buena, su programa se cierra solo (él, 26/12/2026; `offering-box.md`).
- `your_card_info.alb` (de Alabaster: ella no lo puede leer; se abre con el Bloc de notas) va a `Documentos/VERY_IMPORTANT_STUFF`; si Windows no deja, a esa carpeta junto al juego. Se vuelve a escribir cada vez que se abre la tienda, por si se ha borrado.
- La página es una web de 2003 que se puede recorrer: Home, Key Cards, Help (dónde está el archivo, qué hacer con la key card), galería de fumos, libro de visitas y About us. Lleva icono de pestaña, barra de ventana (minimizar,
  maximizar, cerrar con aviso), Back, adelante y Home; cada sección es un `#`, así que el botón de atrás del navegador también vale, y la key card sigue ahí al volver. Las imágenes son **fumos de Reimu, nunca Raymond** (decisión del usuario).
- Desde el 25/12/2026 su web se abre en **su propio programa** (`docs/specs/offering-box.md`); el navegador, solo si ese programa no puede abrirse. Desde el susto lleva el botón de apagarla (sección Shut down, con el fumo enfadado) y queda una copia en su carpeta. El botón es un engaño: con el
  código bueno solo manda a meterlo dentro del juego.

**Reglas para que la broma no haga daño (no quitarlas):**

- El número empieza por `0000` (no es de ningún banco) y no cumple Luhn: no puede confundirse con una tarjeta.
- Los campos de la página no son `input` ni hay formulario: el navegador no ofrece tarjetas guardadas. Lo que no sean los datos falsos se rechaza y se borra, sin guardarse.
- La página no puede hacer peticiones (`default-src 'none'`) y lleva un pie que dice que es de un videojuego y que no se escriba ahí una tarjeta de verdad. **No publicarla.**
- El juego solo escribe en esas dos carpetas. El nombre del PC no va a la partida, ni al log, ni a Discord.

## Las dos canciones

La apuesta habla de una sola canción. Al ganar **TR-BK**, Raymond felicita al jugador, hace como que cumple (la tarjeta, la RAM y el alma) y propone un **todo o nada** a cambio de dejar el ordenador. Las dos veces, YES
y NO se deshacen antes de poder elegir, con el tajo del cuchillo de Undertale sobre el alma (`raymond/slash.png`, los `spr_strike` del repositorio que pasó él, `Giaxeri/Determination-Battle-Simulator`; suena `dustin/undertale/snd_laz`). Al partirse el alma suena
el golpe de Undertale (`dustin/undertale/snd_hurt1`) y, con las letras, el de desvanecerse (`raymond/snd_vaporized`, del mismo repositorio). Después desaparece sin animación (ella y luego su cuadro), se apaga la luz, se oye su risa (la corta la primera vez y la media la segunda) y empieza la canción.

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

- Antes del susto, el `.exe` lleva el icono de FNF (`art/icons/`), BF. Después, **la cara de ella, según lo último que haya pasado** (él, 30/12/2026; antes, el 夜, que sigue en `art/icons/night/` y en `OfferingBox.exe`):

  | Cara | Desde cuándo |
  |---|---|
  | `neutral` | El susto |
  | `happy` | Un final malo (los tres de siempre y los dos secretos) |
  | `angry` | Se aguanta su batalla de Broken Reality |
  | `scared` | Su tramo final, cuando le llega el código |
  | `crazy` | Al ganarle la última batalla, antes de You Are |
  | `ko` | El final bueno |

  La pone `Raymond.mood` (`raymondMood` en la partida) y se ve **la siguiente vez que se abre el juego**. Los `.ico`, con todos los tamaños de 16 a 256 px, los hace `python -I tools/build_raymond.py iconos` en `data/raymond/icon_*.ico`; la ventana lleva el suyo entero (`Native.windowIcon`), así que la barra de título y la de tareas usan cada una su tamaño.
- Tras el susto, `Raymond.redecorate()` copia el `.exe`, le pone el icono nuevo a la copia, renombra el que está abierto a `.old`, pone la copia en su sitio, la abre y cierra este **en el acto** (`Native.quit`). Al arrancar se borra el `.old`.
- **No cambiarlo por `Sys.exit`**: tarda en cerrarse y, en debug, la copia nueva se conecta al puerto de depuración (6972) de la vieja y se queda esperándola, sin ventana. Era el fallo de «no se volvió a abrir» del 24/12/2026.
- Si algo falla, el juego sigue abierto y cambia solo la ventana.
- Un `.exe` recién compilado vuelve a traer el icono de FNF: al arrancar, `Raymond.boot()` lo cambia sin cerrarse si la partida ya pasó el susto. Con una partida nueva, al revés.
- El título de la ventana pasa a «FNF 2027 Raymonds Revenge» y la portada, a «♪ Raymonds Revenge 2027».

## Su página no la apaga (él, 30/12/2026)

Quien escribe el código de la Shutdown Note en la página de `OfferingBox.exe` antes de tiempo ve acabar el escaneo y fallar. Entonces **sale ella en el juego**, que la página nunca ha servido para eso, que ha caído, y **le marca en el mapa el camino** al castillo de Broken Reality; si ya se superó, a Unbeatable.

- Sale al volver al mapa, nunca en mitad de una canción, y no antes de 5 s para que dé tiempo a leer el fallo. Su programa se cierra solo.
- Escenas `code_page` (antes de aguantar su batalla) y `code_page_late` (después), en `acts.json`: una vez cada una.
- El camino (`RaymondFinale.markRoad`, `raymondRoad` en la partida) sale cada vez que se abre el mapa hasta llegar, aguantar su batalla, el final bueno o quitarlo con BACK (`world-map.md`).
- Después de Unbeatable, su web funciona como siempre (`offering-box.md`).
- Si la página se abrió en un navegador (sin WebView2) el juego no se entera, y no hay escena.

## Las charlas de los castillos

Desde la cuarta, cada charla deja una maldición, siempre (29/12/2026: ya no depende de qué tiendas estén abiertas), y la séptima es la del susto y la carta bajo llave: `curses.md`. **Lo de Raymond está programado, y el usuario lo va a revisar** (24/12/2026).

Con la primera sesión acabada, al superar **por primera vez el castillo final de un mundo** (el del danmaku, W1 a W14) sale ella antes de volver al mapa (`RaymondCastles.beaten`, desde `OverworldState.completeCurrentNode`), comenta cómo va
el jugador y deja un txt en `VERY_IMPORTANT_STUFF`. Los textos, en `script.json`: `castle_world<n>` (la charla) y `note_world<n>` (el nombre del txt y sus líneas). **`<n>` es la charla número n, no el mundo** (24/12/2026): cuenta cuántos castillos
finales se llevan, se hagan en el orden que se hagan, y `{PLACE}` dice de cuál viene. Ninguna frase se repite de una charla a otra, y ella no da pistas: ni de los rezos, ni de los finales, ni de cuántas estrellas hacen falta.

- **Y algo del castillo que se acaba de ganar** (28/12/2026, suyo): entre lo de siempre y la despedida, las frases de `castle_at_world<mundo>`, aquí sí por mundo (`RaymondCastles.withPlace`). Catorce, de ejemplo.
- **En la segunda charla, por qué hay danmakus y de dónde salen las de Touhou** (él, 30/12/2026; pedido 215): `castle_touhou`, detrás de lo del castillo (`RaymondCastles.TOUHOU`). A ella le gusta Touhou, las pidió todas y Tetoling les hizo la cara; cada puerta necesita una forma de pasar porque es la regla de Alex; y dos de ellas, la bruja y la de rojo, se pusieron del lado del jugador. Tetoling lo cuenta por su lado en «The castle girls».
- El mundo queda apuntado (`raymondCastle`) hasta que acaba la charla: si se cierra el juego, sale al volver a abrirlo. Los ya hechos, en `raymondChats`.
- Cada txt presume de algo del PC, y el de W14 lo junta todo: cosas en el escritorio (W1), GB libres (W2), pantalla (W3), horas encendido (W4), núcleos y RAM (W5), Descargas (W6), batería (W7), nombre (W8), Imágenes (W9), papelera (W10),
  días de Windows (W11), procesos (W12) y nombre del equipo (W13).
- **Solo cantidades**: no se mira ni se guarda el nombre ni el contenido de ningún archivo suyo, y nada sale del PC. Si un dato no se puede saber (la batería de un sobremesa), esa línea no se escribe.
- Una partida empezada antes de que existiera Raymond (fase 0) no tiene charlas.

## La caída del puente de W12 (24/12/2026)

La primera vez que se sale andando de Godspeed hacia la estrella de W2X (`w12-5`, `estrella-w2x`; por la enredadera, no): terremoto y los troncos se sueltan uno a uno, de la estrella hacia BF:
cada uno tiembla, gira y cae a la vista (uno cada 0,5 s), hasta el que él pisa (`objects/BridgeFall`), y ella le habla al jugador mientras sigue cayendo (`states/RaymondFallState`, escena `fall` de `script.json`): dónde está, que es su territorio, cómo va y que BF es
un recipiente. **Desde el 25/12/2026 no lo deja ir**: llama a Buggy y empieza Star Gamble (`star-gamble.md`); al ganar, un error de Windows, el menú principal, y en el mapa BF está en `w12-1` con el puente entero.
`raymondFall` en la partida: 0 sin pasar, 1 cayendo (si se cierra el juego, sigue ahí), 3 en Star Gamble, 2 hecha. En una partida de antes de Raymond no sale. Pruebas: `-bridge-fall` y `-raymond fall`.

## Su música (24/12/2026)

Escena a escena, elegida por él: `docs/PLAN_SUPER.md`, 5.1. Las hace `tools/story_music.py` (`music/raymond/`), cada una con su bucle. Las que no tienen, en silencio a propósito.

**Alex** (25/12, `docs/HISTORIA.md`): en una visita y en una charla nombra a quien la hizo, «the six seven guy», y en otra visita reconoce que ella y Gaster llevaban juntos el sitio. Nunca explica más ni da pistas.

Que el star power sirve contra ella solo se insinúa: le molesta en varias charlas y visitas, y lo dice la tercera línea del tutorial «STAR POWER», con su sprite de SMW al lado (`specs/cards.md`).

El logro oculto **Shady Download** (`raymond_met`) se da al llegar al menú principal con la primera sesión acabada.

## Cómo sale y cómo se va (27/12/2026, reglas del usuario)

- **El cuadro de texto le tapa siempre el corte de abajo**: sus dibujos se desvanecen por abajo, cada uno a una altura. `objects/RaymondFace` sabe hasta qué fila está entero cada uno (`SOLID`; los demás, 516) y
  la baja lo justo (`drop`) para que eso quede detrás del cuadro, esté donde esté. Lo usan sus escenas, `RaymondInterrupt` y las charlas de los archivos. Un dibujo nuevo que acabe antes, a esa lista.
  `python tools/raymond_faces.py` lo comprueba con todos, también que ninguno se salga del cuadro por los lados.
- **Cuando se va, primero ella y después el cuadro, casi detrás** (`RaymondState.vanish`; 28/12/2026, suyo: antes ella se quitaba de golpe y el cuadro tardaba 0,35 s). Ella se desvanece en 0,25 s y el cuadro la sigue 0,1 s después: al irse a la canción, tras una charla de castillo o una visita, en los finales, en la caída del puente, al interrumpir en
  otra pantalla y en las charlas de los archivos. Solo se corta todo a la vez en el susto del séptimo encuentro, que lo tapa entero.

## Entre Fate y Gotta Go (27/12/2026, idea suya)

- En el castillo de la isla de W13 (`castillo-isla`; hasta el 29/12/2026, el nodo 5 del Star Road), Fate acaba con su falso pantallazo azul y detrás va Gotta Go, sin volver al mapa. Encima del azul sale **solo el cuadro de texto** de Raymond, sin ella (`FateStage.raymondStops`, frase
  `fate_troll` de `script.json`); al cerrarlo suena la vida extra de Touhou, la cuenta del pantallazo empieza a subir y ya no se corta: la pantalla de carga es ese mismo azul (`LoadingState.blue`) y Gotta Go sigue contando hasta el 100 %.
  La cuenta sube a saltos y no se pasa a Gotta Go antes del 55 %: preparar la canción la deja quieta un momento. Para verlo sin recorrer el mapa: `eventos.bat fate`.
- **Se acuerda** (28/12/2026; `backend/SecondSong.scene`): la primera vez, `fate_troll` y `fate_first`; después, según cómo acabó la última: `fate_closed` (se cerró el juego con el cuadro delante), `fate_lost` (se quedó en Gotta Go) o `fate_won`.
- Sale cada vez que se gana Fate en ese nodo. Al morir en Gotta Go se repite solo Gotta Go, sin esta escena; al salir al mapa, se vuelve a empezar por Fate. En Freeplay son dos canciones sueltas y no sale.
- Lo hecho en las dos se suma para las estrellas y la EXP (`OverworldState.firstPart`, `wholeStats`; campo `nextSong` del nodo, `overworld-data.md`).

## La pantalla es suya (25/12/2026)

- Desde que se presenta, el juego va a **pantalla completa** y ni Opciones ni Alt+Enter la quitan (`backend/ScreenGrip`): ella se niega con una frase. Alt+Tab, Alt+F4 y la tecla Windows no se tocan nunca.
- **El idioma tampoco** (28/12/2026, suyo; `options/LanguageSubState`): la lista de OPTIONS tiene el inglés arriba y otros muchos, y al elegir uno ella se niega (`lang_first`, `lang_again`), con un guiño a Toby Fox, que tampoco traduce sus juegos. Antes de conocerla, el cursor vuelve al inglés sin más.
- Pasa sola a ventana cuando le hace falta: su programa (sale de la pantalla completa **antes** de abrirlo, `offering-box.md`) y las cartas del escritorio. Al acabar, vuelve.
- `substates/RaymondInterrupt`: ella asoma por la derecha y habla encima de cualquier pantalla, del mismo tamaño que en sus escenas.
- Lo que toca del PC en W5, W12 y W14, en `docs/specs/mischief.md`. Los personajes como archivos, en `docs/specs/character-files.md`.
- Si se cierra el juego en medio de una de sus escenas, sigue donde iba y lo comenta, cada vez con otra frase: `docs/specs/player-acts.md`.
- **Su plan** (suyo): con siete almas humanas manejaría los PC e Internet a su antojo y lo guardaría para las IAs. La del jugador es la séptima. Lo cuenta ella en su última visita de castillo.
- **Sus amenazas** cuando se enfada (escena `threats`) son solo texto: no hace nada de lo que dice.

## Las seis almas (25/12/2026)

Al volver tras Killbind (escena `after`), ella enseña el alma del jugador, roja y latiendo, y encima las seis que ya tenía, una a una y con los colores de Undertale. Dice que la roja no «firma», que da
igual porque las otras también aguantaron y acabaron diciendo que sí, y que quiere estudiarla. Acciones de `script.json`: `soul_red`, `soul_six` y `souls_off`. Los colores y las notas, en `backend/Souls`;
lo que dejó cada una, en `codes.md`; quiénes eran, en `docs/HISTORIA.md`, sección 5b.

## El final (24/12/2026)

```
Fate - Gotta Go (`castillo-isla` de W13; hasta el 29/12/2026, Hellbent) con todas sus estrellas -> key item «Shutdown Note», con el código de 32 letras y números
Broken Reality (castillo de Bowser, W13), ganada desde el mapa -> batalla `raymond1`: no se dispara, se aguanta
  menos de 200 de star power -> imposible -> BAD ENDING 1 -> créditos
  200 o más -> al sobrevivir, estrella «Survive Raymond», que es la que abre el Lost World
Unbeatable (W14), ganada desde el mapa -> el código
  sin la nota -> se ríe y se va
  con el código, la barra llega al 99 %
    falta alguno de los cuatro key items, o el voto de su dueño -> BAD ENDING 2 -> créditos
    están los cuatro, con su voto -> batalla `raymond2`, con disparo y bombas -> You Are
      menos de 350 de star power -> desde 4:00 la vida se vacía sola -> BAD ENDING 2 -> créditos
      350 o más -> se puede ganar, con intentos infinitos -> última conversación, solo texto
        sin TASK KILLER -> BAD ENDING 3 -> créditos
        con TASK KILLER -> END TASK -> se cierran las cinco IAs, la suya la última -> GOOD ENDING -> Daisuki -> créditos
```

### Los cuatro finales, todos (25/12/2026)

**Decisión suya: cada final malo se ve al menos una vez, aunque ya se tenga lo que pide el siguiente.** Quien llega con todo desde el principio no podría verlos sin empezar otra partida. Es una condición
escondida: **no se dice en ningún sitio, ni en el juego ni en una pista.** Lo que se ve es que ella hace trampa, una sola vez en cada uno:

| Final | Cuándo hace trampa | Qué hace | Vuelve por |
|---|---|---|---|
| 1 | 200 o más de star power, sin haberlo visto | Le apaga las estrellas un segundo: la batalla es la imposible (`ending1_cheat`) | `survive` |
| 2 | los cuatro key items y 350 o más, sin haberlo visto | Dice que uno es falso; el jugador los suelta para mirarlos (`code_bluff`) | `code` |
| 2 | lo mismo, pero ya estaba en You Are (salió con menos de 350 y volvió con más) | La vida se vacía igual (`drain_cheat`) | `song` |
| 3 | TASK KILLER, sin haberlo visto | «ACCESS DENIED»: la tarea la están usando las otras cuatro (`talk_in_use`) | `talk` |

- Lo decide `RaymondFinale.mustSee(n)`; la trampa se apunta con `cheat(n, escena)` en `raymondCheated`, y la pista del rótulo es otra (la cuarta línea de `ending<n>_card`).
- **Como ya cumplía, no repite la canción** (lo puse yo): la escena espera en el nodo, con la opción RAYMOND del menú previo (`raymondParked`), y al volver tiene frases propias (`survive_back`, `code_back`,
  `talk_back`). En los finales malos de siempre sigue habiendo que ganar otra vez la canción.
- No se puede tener los cuatro key items sin haber pasado por el final 1: el Yin-Yang Orb está en el Lost World, que se abre al sobrevivir.
- **Raymond se mete en Unbeatable** (él, 30/12/2026): en el solo de BF, de 9:28 a 9:52, asoma por la izquierda con un cuadro pequeño, se burla y con cada frase echa encima una mecánica (`static`, más interferencias; `ducks`, diez patos más; `drain`, cada nota del rival quita vida). `RaymondTaunt` y `UnbeatableExtra`.
  Las frases pasan solas, a la hora de la canción (`TALK`): las manos están en las flechas; es la única excepción a que sus textos no avanzan solos. Primero se borra ella y después se va el cuadro. Grupos: `taunt_first`, `taunt_again` (salió a mitad), `taunt_lost_1` y `_2` (perdió; se turnan) y `taunt_won`. De ejemplo: las decide él.
  Lo que pasó la última vez, en `raymondTaunt` y `raymondTaunts`. Si aún no se la conoce (Freeplay), las mecánicas entran a la misma hora sin ella.
- **Música de después de Broken Reality y de después de Unbeatable** (él, 30/12/2026): cada una la suya, `raymond/after_reality` (Dark Road, Touhou 10) y `raymond/after_unbeatable` (Higan Retour ~ Riverside View, Touhou 9). Al salir el panel del código sigue entrando la suya de siempre (`code`).
- **La pantalla del código** (repasada el 30/12/2026): pegar escribe las letras una a una y deja el corazón en SHUT DOWN, que está apagado hasta tener las 32; la casilla que toca parpadea; debajo de los botones pone lo que falta (`code_help` en `game_lines.json`); el triángulo del cuadro no sale mientras se escribe.
- **Entrar maldito en Unbeatable acaba como en Broken Reality** (él, 30/12/2026): el menú previo lo avisa, no se canta y lleva al mismo `ending5`, con frases de su sitio (`cursed_last`, `cursed_last_again`; de ejemplo). Las decide `RaymondFinale.cursedAt` y `cursedScene`.
- **Dos finales malos secretos** (él, 25/12/2026), que no cuentan para lo anterior ni tocan la escena que ella tuviera esperando en un nodo (`RaymondFinale.open`, arreglado el 30/12/2026): `ending4`, rendirse en Star Gamble (`star-gamble.md`) o quedarse sin estrellas en el teatro de MariSAD (`drawing-show.md`), y `ending5`, llegar a Broken Reality con una maldición (`curses.md`). Desde el 30/12/2026 (él) no salta al pulsar ENTER en el nodo: antes se abre el menú previo con su aviso, y es al confirmar (`pre-song-menu.md`).
- **END TASK borra a las cinco**: la lista de tareas las cierra una a una (Alabaster, Infemme, Tetoling, Spongephanes), y la de Raymond se queda en «ONE SONG LEFT» hasta Daisuki.


### Cómo se ven los finales (25 y 26/12/2026)

**Decisión suya: como la intro de Undertale**, con una paleta limitada y dibujos sencillos o siluetas; y donde ella se queda con el alma, **las otras seis de fondo**. Desde el 26/12, los dibujos son **los que hizo él con
Gemini** (24 viñetas nuevas y las dos suyas que ya valían: la campana, `ending1_b`, y la correa, `ending5_b`), en `images/raymond/vignettes/`. La última, `good_silent` (los dos mirándose, en pantalla partida), la mandó él el 26/12 por la tarde; traía siete corazones y se quedó en **seis, uno por alma** (decisión suya). Las 18 de antes (`tools/build_raymond_endings.py`) siguen en `images/raymond/endings/`, sin usar.

- Fondo negro, la viñeta arriba (encajada en 768x432, en x 256, y 24) y lo que dice Raymond debajo, a la izquierda (`RaymondDialogue.corner`). La viñeta cambia con un fundido cuando la frase trae otra; con la última se queda, y debajo sale el rótulo.
  Si dos seguidas pasan en el mismo sitio (`SAME_PLACE`), una se funde con la otra sin pasar por negro.
- **Una viñeta puede llevar los textos que hagan falta** (él, 28/12/2026). Cada frase dice su viñeta en su cuarto dato de `script.json`: `art:nombre`, o `art:una,otra` si alguna pasa antes sola, sin texto (2,6 s, o ENTER). Si es la que ya está puesta, solo cambia el texto.
  Se maneja en `dialogos.bat`, en «Los finales»: el **+** añade otro texto a la misma imagen y pulsando la imagen se elige otra. `LATER`, en el código, son las mudas que van tras la última frase.
  Las segundas frases de cada viñeta son **de ejemplo** (mías): las ajusta él.

| Final | Viñetas, en orden |
|---|---|
| 1 | sentada con las siete almas, campana |
| 1, con trampa | BF en la camilla y ella con su alma y su tarjeta; se compra un refresco con la tarjeta |
| 2, faltan estrellas | la pose; lo levanta del cuello de la camisa (sin texto); le quita el alma |
| 2, sin los cuatro objetos | BF vivo ante su propia lápida; ella se hace la selfie; y las dos últimas de la anterior, sin texto |
| 2, con trampa | jaque mate con los cuatro objetos; vuelca el tablero |
| 3 | mascota de escritorio; ella en su templo a oscuras |
| 3, con trampa | los cinco en el escritorio; ella apoya la mano en el cristal |
| 4 | Buggy se bebe el cielo; la última estrella; solo la mano de ella, sin ojos |
| 5 | el regalo; la correa |
| Bueno | sin una palabra: los otros cuatro se deshacen a lo lejos, sentados al sol, y le pasa el micro con el rótulo. Daisuki. Se queda solo con el lazo (`bow`) y los créditos |
| Bueno, con las seis almas | igual, pero entre la primera y la segunda BF la reta y ella no contesta, solo mira al cielo; las seis almas suben sobre «sentados» |

- **Quitadas por él** (26/12): los cinco mirándote (3, con trampa) y la de apagar la pantalla (bueno).
- **Son sus originales, solo limpias** (suyo, 26/12): `limpiar.py` lleva cada una a su rejilla de verdad y a sus propios colores, sin el ruido del jpg, y `poner.py` las prepara. Lo único cambiado es lo que él dijo:
  - **BF, con el pelo oscuro en todas y sin cara**: fuera los ojos de la 02 y la 05, la boca de la 09 y la 10, y los ojos y la boca de la 26. La piel se queda **como venía en cada una**, clara u oscura (`bf.py`).
  - **La del hospital (02), con el encuadre de su captura**: más estrecha que las demás y centrada.
  - Los primeros retoques míos (`retoques.py`: paletas comunes, la cara siempre en sombra, pantalones, fondos, iconos) no le gustaron. No volver a retocar una imagen suya sin que lo pida.
- Los `.png` miden un múltiplo entero de su dibujo (1344 a 1536 de ancho) y el juego los encaja en el hueco con `RaymondFinaleState.fit`.
- Para probar las versiones con trampa: `-raymond ending1 -raymond-trick` (1 a 3); el bueno con las almas, `-raymond good -souls-heard all`; lo de después de Daisuki, `-raymond bow`.

- **Los cuatro key items** (`Items.SECRET_KEYS`): Heart Locket, Garfield's Plush, Yin-Yang Orb y Love Letter. **Solo la sujetan los que su dueño ya ha visto** (él, 30/12/2026: «que hayan dado su voto»): hay que haber conocido a los cuatro vendedores y haberles enseñado el suyo (`Items.keyWorks`, `RaymondFinale.missingKeys`). Con los cuatro encima y sin algún voto, los que faltan salen apagados y dice `code_unblessed` en vez de `code_missing`.
- **Por dónde va** se guarda en `raymondFinale` (`survive`, `code`, `battle`, `song`, `talk`, `good`, `daisuki`). Si se cierra el juego en medio, sigue por ahí al abrirlo. Si se sale a propósito, con la pausa, de una batalla o de You Are
  (también desde su game over), no salta sola al abrirlo (`raymondParked`): el menú previo de ese nodo tiene una opción **RAYMOND** al lado de NORMAL y REMIX para volver a ella sin repetir la canción.
- **Un final malo no quita nada**: se vuelve al mapa y, para reintentarlo, hay que ganar otra vez esa canción (salvo si salió con trampas, arriba). Ella se burla de que vuelvas (`survive_again`, `code_again`). Cuántas veces se ha visto cada uno: `raymondBad1` a `raymondBad3`.
- **La estrella «Survive Raymond»** (misión `raymond`) no la da la canción: la da `RaymondFinale.survive()`. Con ella en un nodo, `unlocks` espera a esa estrella (`OverworldData.opensNormal`). Una vez conseguida, la batalla no vuelve a salir.
- **El código**: se escribe, se pega con Ctrl+V o con `PASTE`. Si en el portapapeles no hay 32 letras y números, `PASTE` pone el de la nota: así con mando no hay que teclear nada. Los botones, con las flechas (escribiendo, WASD son letras).
- **You Are y Daisuki** salen cerradas en Freeplay («? ? ?») en todas las partidas: You Are se abre al jugarla contra Raymond y Daisuki, con el final bueno. Daisuki con ella no se puede perder.
- **Después del final bueno** (`raymondGood`), la partida queda como justo antes de él, como en los RPG antiguos (decisión del usuario, 25/12/2026): siguen Raymond (visitas, charlas de castillo, la caída de W12), las cuatro tiendas y las almas. Se queda lo que abre (Daisuki en Freeplay, los créditos y el logro) y lo ganado en Unbeatable: estrellas, EXP y récord (decisión suya).
  El tramo final se puede repetir: el menú previo de Unbeatable lleva **RAYMOND** detrás de NORMAL y empieza por el código, como la primera vez. Ganar Unbeatable otra vez ya no lo lanza solo (`RaymondFinale.waiting`, `beaten`).
- **Logros ocultos**: `raymond_bad1` a `raymond_bad5` y `raymond_good`. **Su aviso sale al empezar los créditos**, después de las imágenes (él, 28/12/2026); se guarda ya al empezar el final, por si se cierra el juego (`Achievements.unlockQuiet` y `showHeld`). Durante You Are y Daisuki con ella no salta ningún otro, y la puntuación sí se guarda.
- **Una partida de antes de que existiera Raymond** (fase 0) también tiene final: se presenta con `stranger` antes de la primera batalla.

Las frases, en `script.json`: `stranger`, `survive*`, `survived`, `code*`, `battle_again`, `song`, `drain`, `game_over_youare`, `talk*`, `ending1` a `ending5` (y sus `_cheat` y `_keys`) y las `*_card` (título, nombre y pista de cada final).

## Pruebas (solo debug)

**`tools/bat/raymond-escenas.bat`** (opción 3 de `herramientas.bat`) abre cualquiera desde un menú, por orden de la historia y con sonido, sin tocar la partida: la primera sesión (`1` a `16`), las charlas de los castillos (`c1` a `c14`), las maldiciones (`m1` a `m9`, cómo cae cada una; `j1` a `j9`,
una canción con ella; `inv`, `pre` y `rezar`, el inventario, el menú previo y la tienda), el final (`f1` a `f15`; `t1` a `t3`, sus trampas, y `v1` a `v3`, la vuelta) y las almas (`n1` a `n6`, sus notas, y `notas`, las seis en el inventario). `raymond-escenas.bat c7` la abre sin pasar por el menú. Necesita la compilación de debug (`run.bat`). Lo de abajo es lo que usa por dentro.

`-raymond <escena>` abre esa escena: `start`, `closed`, `name`, `pc`, `shop`, `menu`, `card`, `laugh`, `bet`, `choice`, `leave` (con `-raymond-phase 5`, a Killbind), `won`, `scroll`, `castle` (con `-raymond-world world<n>`), `map` (lo mismo, como si se acabara de ganar ese castillo: charla y mapa), `end` (Killbind desde el segundo 94; con `-raymond-phase 4`, el final de TR-BK), `lost`, `scare`, `after` o `visit`. Las del final: `survive`, `survived`, `code`, `battle`, `song`, `talk`, `ending1`, `ending2`, `ending3`, `good` y `daisuki`; lo que cambian se elige con `-power <n>` (star power de más) y `-keys <id,id>` (`shutdown_note`, los cuatro del secreto, `task_killer`). Se le puede añadir:

- `-raymond-good`: en el mapa (`-overworld`, con `-practice`), como tras el final bueno.
- `-raymond-seen <123>`: los finales malos ya vistos (sin él, sale la trampa de ese final si se cumple lo demás). `-raymond-back`: se vuelve desde el nodo tras una trampa.

- `-raymond-pc <nombre>`: el nombre del ordenador que ve ella. **Usarlo siempre en las capturas**, para que no salga el de verdad.
- `-raymond-type <texto>`: lo escribe solo en el primer cuadro que salga; `KEY` es la key card buena (en la escena `code`, el código bueno, y pulsa SHUT DOWN).
- `-raymond-phase <n>`: empieza con esa fase.
- `-raymond-at <segundo>`: You Are y Daisuki empiezan ahí (escenas `song` y `daisuki`).
- `-dm-bot`, `-dm-god` y `-dm-attack <n>` valen también en `survive` y `battle`, que abren sus danmakus.
- Con `-overworld world13`: `-raymond-step survive` (o `code`) deja su batalla a medias, para el menú previo, y `-raymond-survived` llega al mapa justo después de sobrevivirla.
- `-raymond-bot`: sus dos canciones, en botplay (solo en debug); sirve para ver el diálogo de full combo.
- `-press "accept@3,…"`: pulsaciones, como en los menús.

- `-raymond-swap`: con la escena `scare`, cambia de verdad el icono del `.exe` de debug y lo vuelve a abrir. La segunda vez, como la partida de prueba no ha pasado el susto, lo devuelve al de antes.

`-raymond` cuenta siempre como prueba: la partida es una copia en memoria, los archivos van a `raymond_test/` junto al `.exe`, no se abre el navegador y no se toca el icono. Con `-mute`, además, sin sonido.
- `-visits`: Raymond sale en este arranque como si le tocara la visita. Con `-title -files -file-chat "tetoling>femme"`, la prueba de que gana el encuentro.
- `-raymond-phase 9 -overworld <mundo> -act code_page`: la escena de su página que no la apaga, y el mapa con el camino marcado.

### MariSAD y Buggy en los finales (30/12/2026, pedido por él)

- Tras ganar You Are, Raymond deja dicho qué hacer con ellos (`talk`); su carta de los créditos los nombra en el final bueno (`staff_roll.json`, `good`) y en los malos 1, 2, 3 y 5 (`each`; el de Buggy ya hablaba de él).
- **Lo último del final bueno, después de los créditos** (`RaymondFinaleState`, escena `friends`; `-raymond friends`): MariSAD viene a devolverle el lazo, la esperan los dos delante de la casa azul de W1 y se enciende la ventana. Las IAs menores no están en la lista del TASK KILLER, así que siguen ahí. Frases en `friends_dark`, `friends_wait` y `friends_light`; dibujos, `tools/build_home_scene.py`.
- En los finales con trampa, el rótulo lleva una línea más, en amarillo: ya tenía lo que hacía falta, que vuelva a intentarlo (`ending1_card` a `ending3_card`, la quinta).
