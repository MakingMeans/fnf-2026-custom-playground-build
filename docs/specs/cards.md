# Cartas, inventario, interruptores y tutorial del mapa

> Estado: hecho, pendiente de la prueba del usuario · Última revisión: 21/12/2026
> Cartas reformadas y bloques «!» (diseño del usuario, 20/12/2026; su propuesta, `docs/PROPUESTA_CARTAS.md`): programados el 20/12/2026.
> Dibujos: la azul (escudo con corazón, lámina 02), la café (tecla ESPACIO, 02b A) y la naranja (corazón partido en zigzag y sombreado, 02d), elegidas
> y puestas el 20/12/2026. **El 21/12/2026 aprobó los sombreados de la maqueta 02e**: la amarilla (dado), la azul (escudo con corazón), la verde
> (ojo en el triángulo), la roja (flecha gris con la cruz) y la morada (flecha con el candado de oro) van ya sombreadas, con el negro azulado y los
> grises de la naranja (`tools/build_cards.py`, `shade`); los de antes se guardan como `-old2`.

Los ocho interruptores del mapa no llevan a una canción: se entra a una sala con el botón enorme delante, se pulsa con el ratón
y sale una **carta** de su color, para siempre. En el mapa, la tecla de **inventario** (I) abre un menú al estilo de Undertale
donde se equipa una carta, **siempre una**, y hay que comprar antes su hueco en cualquier tienda (`card_pocket`, 1000 EXP desde el 30/12/2026; `shops.md`). El segundo hueco que vendía se quitó el 24/12/2026. Su efecto vale en las canciones que se abren desde el mapa.
La primera vez que se entra al mapa sale un **tutorial** en el cuadro de bienvenida de Mario's Madness.

## Archivos

| Archivo | Papel |
|---|---|
| `assets/shared/data/descriptions.json` | El nombre y lo que pone de cada carta (`cards`; `backend/Descriptions`, 28/12/2026). Se editan en `dialogos.bat` |
| `source/backend/Cards.hx` | Las ocho cartas (`ALL`), las que se tienen y se llevan (`give`, `has`, `equipped`, `toggle`), la devolución del hueco viejo (`refundSlot`, al abrir el juego), las que valen en la canción (`startSong`, `on`) y la morada (`tweenTarget`) |
| `source/backend/SongRewards.hx` | EXP de cada canción y sus momentos con secreto, de `assets/shared/data/overworld_songs.json` |
| `source/substates/InventorySubState.hx` | El inventario |
| `source/states/PlatformState.hx` | El nivel de plataformas donde está el botón (`platforming.md`; hasta el 25/12/2026, una sala con el botón delante) |
| `source/substates/OverworldTutorialSubState.hx` | El tutorial de la primera vez |
| `source/objects/UndertaleUI.hx` | Cuadros, letras, cartas y corazón de los menús (los usa también `GasterSkin`) |
| `source/backend/CardLife.hx` | Las cartas en las canciones con vida propia en enteros (ver «Vidas propias») |
| `source/objects/CardHud.hx` | Las cartas y los objetos en la canción: abajo a la izquierda los 4 primeros segundos de canción, y otra vez cuando uno actúa. `tell(carta, texto)`: al empezar, un aviso corto al lado de los iconos (6 s, en inglés y del color de la carta) para las cartas con efecto propio en esa canción |
| `source/states/PlayState.hx` | Los efectos: `cardDodges`/`autoDodge` y el bloqueo de teclas `keyLock` (café), `drainHealth` y `blueHeal` (azul), `cardIgnoresBadNote` y el triple en `noteMissCommon` (roja), `noHealing` y `updateHealthClock` (naranja), `holdStrums`/`releaseStrums` y el tope de media barra `PURPLE_CAP` (morada); los bloques (`addSongBlocks`, `hitBlock`, `updateBlocks`) |
| `source/objects/Note.hx` | Las flechas negras (`Note.BLACK_NOTE`, tipo `Black Note`) y los bloques (`<Color> Block`, `makeBlock`) |
| `assets/shared/data/song_blocks.json` | Los bloques de cada canción; lo escribe `tools/song_blocks.py` |
| `source/states/OverworldState.hx` | `enterSwitch`, `pressSwitch`, `backFromSwitch`, `openTutorial`, `secretExitPending` |
| `source/backend/TestSave.hx` | La partida en memoria de las pruebas |
| `tools/build_cards.py` | Dibuja las cartas, el cuadro del tutorial y las flechas negras, y monta el botón, los bloques y la sala (`--preview`: lámina en `%TEMP%`) |
| `art/overworld_source/smw_switch_palace.png` | La hoja del Switch Palace de SMW que dio el usuario, a su tamaño original: de ahí salen botón, bloques y sala |
| `assets/shared/images/cards/`, `overworld/tutorial/`, `noteSkins/BLACK_NOTE_assets` y `sounds/cards/` | Lo que genera |

## Las cartas

Son una baraja de póker: figura doble (del derecho y del revés) con el dibujo de su poder, índice y palo en las esquinas —el palo es el
mismo poder en pequeño— y dorso rojo con la admiración de los interruptores. Índices en `RANKS`, de `tools/build_cards.py`.

| Carta | Índice | Mundo de su interruptor | Efecto |
|---|---|---|---|
Desde el 20/12/2026 (diseño del usuario) cada carta anula un tipo de mecánica y cobra algo a cambio:

| Carta | Índice | Mundo de su interruptor | Lo que anula | Lo que cobra |
|---|---|---|---|---|
| Amarilla | 8 | W1 | Todos los contadores en pantalla (23/12/2026, decisión del usuario): los de vida (`CardLife.lose`: Ursed, Prey, Somari —también con cero anillos—...) y los que suben o bajan al fallar (`CardLife.roll()`: el miedo de Fight or Flight, el calor de Launch Sequence, los seguidores de Rot for Clout; en Prey, también los anillos que se pierden al fallar una nota, y en SteamUnlocked, los corazones: `PlayState.rollMisses`). Cada golpe tiene un 50 % de no costar nada (suena `danmaku/graze`) | ...y un 5 % de costar el doble (`danmaku/boss_hit_low`) |
| Verde | 9 | W2 | Lo que tapa la pantalla o las notas no sale (`play.distractionsHidden()`): el veneno de Bad Day, el barro de Flintstone, los ojos y pájaros de Birdbrain, la lluvia de Weathergirl y, en W4, las flechas que borra Monika (Your Demise), las notas fantasma de Crucify, las notificaciones de Rot for Clout, las llamas de Gospel y la oscuridad de Paranoia; y (23/12/2026) la tinta y los carteles de Bendy (Choma y, la tinta, también en Larping y Looping the Rooms; sigue contando), los huesos y las barras negras de Kinemorto, las barras negras de Bonetravaganza, los sustos de Miles de Likes y las flechas que se esconden en Ghost Train; y (26/12/2026) en Chocolate Milk, además de los renders que cruzan, el cartel del altavoz del principio y la pantalla en negro con la risa | Cada nota cura la mitad (`GREEN_HEAL`) |
| Roja | 10 | W4 | Todas las notas malas (`Note.badNote`, 23/12/2026) no hacen nada, ni tocadas ni dejadas pasar: las que cuentan como fallo al tocarlas y las de cada mod (Markov, Flandre, Glitch, Phantom, azules y de hielo, trampa de Trick or Trouble). Tocarlas **no cuenta para la misión `bad`** (él, 27/12/2026; antes sí, y solo el bloque rojo libraba) | Los fallos de notas normales quitan el triple, por nota entera (una larga no cuenta cada trozo) |
| Azul | J | W5 | El rival no quita vida al cantar (`drainHealth` y la vida que se le restaura en `opponentNoteHit`). En Abandoned, el agua tapa pero no quita vida (él, 26/12/2026) | Cada 5 fallos, las notas curan un 10 % menos; con 50, nada |
| Naranja | Q | W8 | Donde no se puede curar (el escenario pone `play.noHealing` o `cardLife.noHealing`: Godspeed, Ursed y, de 60 a 70 s, Akage), los fallos quitan la mitad. También en Teto the 31st, donde solo curan las largas (`play.scarceHealing`; él, 26/12/2026). En Akage apenas se nota: los golpes del guion ("Hurt Player") dejan la vida al mínimo en dos segundos y ahí nada mata | Con un 20 % de vida o menos (`PlayState.CLOCK_HEALTH`, 0,4 de la barra de 0 a 2; antes el 10 %, subido el 21/12/2026) suena sin parar el aviso de tiempo de Touhou 11 (`danmaku/timeout`) |
| Morada | K | W9 | Las flechas de arriba no se mueven: ni por scripts Lua o HScript ni por el escenario; si lo que se mueve es el HUD entero con las flechas dentro, tampoco (Ultra Field, Ghost Train, Power Hour). En **Broken Reality** no cambian de lado (él, 26/12/2026: «la gracia de la morada es evitar eso»). **Un movimiento leve, o pasar una vez al centro, no se anula** (suyo): Bonetravaganza y No Hero Remix siguen igual | La vida no pasa de la mitad de la barra (`PURPLE_CAP`) |
| Café | A | W10 | Los ataques que se esquivan con ESPACIO se esquivan solos (`play.autoDodge()`) | Al acabar tu turno se bloquean tus teclas hasta pulsar ESPACIO N veces (se puede durante todo el turno del rival). N = `floor(segundos del hueco hasta tu siguiente nota × 3)`, entre 6 y 24 (`LOCK_MIN/MAX/PER_SEC`, calculado en `startKeyLock`; 21/12/2026, opción B del usuario); un candado sobre cada flecha tuya (`items/lock`, vibra al pulsar), un cuadrito por pulsación que desaparece al pulsar y el rótulo `SPACE xN`, del lado de las flechas contrario al reloj (debajo con el scroll arriba, encima con downscroll). Fuera la barra morada que pisaba el reloj. El turno se acaba con tu última nota antes de un hueco de 2 s o más (`LOCK_GAP`; 21/12/2026: antes era el `mustHitSection`, y en Let There Be Light, donde cantas en secciones del rival, el bloqueo caía con notas encima). Los bloques «!» se pueden tocar durante el bloqueo (21/12/2026: en Red Terror se comía los dos morados). En Rempalago (30/12/2026, él) la carta quita los candados de la canción, pero **no los suyos**. Lo que esquiva la carta **es limpio para las estrellas** `dodge`, `space` y `gauge` (él, 27/12/2026: «que ayude con esas misiones»; antes contaba como golpe) |
| Negra | JOKER | Lost World | Se pueden pulsar las flechas negras. Sin ella, no; y cada una que se pasa quita un 5 % de la vida (una larga, también un 5 % en total) | — |

La carta amarilla ya no avisa de los secretos (se quitó el susurro: `secretHint` queda vacío para no tocar a quien lo llama) y la naranja ya no da EXP.
La café ya no salva del primer ataque mortal: `cardSavesLife` devuelve siempre `false`.
| Negra | JOKER | Lost World | Se pueden pulsar las flechas negras. Sin ella, no; y cada una que se pasa quita un 5 % de la vida (una larga, también un 5 % en total) |

## Cuánto sirve cada una (30/12/2026)

Contado con `python tools/card_use.py` (con `--todas`, canción a canción) sobre las 161 canciones del mapa: 144 normales y 17 remixes. «Sirve» es que anula algo de esa canción.
«Quedan» son las normales en las que sirve y que aún no se han jugado al conseguirla, yendo por los mundos en orden.

| Carta | Se consigue en | Canciones en las que sirve | Solo sirve ella | Quedan al conseguirla | Bloques |
|---|---|---|---|---|---|
| Amarilla | W1 | 22 (14 %) | 3 | 21 de 21 | 35 en 16 canciones |
| Verde | W2 | 41 (25 %) | 11 | 33 de 38 | 22 en 13 |
| Roja | W4 | 39 (24 %) | 11 | 32 de 34 | 54 en 29 |
| Azul | W5 | 47 (29 %) | 7 | 33 de 42 | 32 en 18 |
| Naranja | W8 | 20 (12 %) | 4 | 9 de 20 | 15 en 11 |
| Morada | W9 | 65 (40 %) | 19 | 31 de 58 | 34 en 18 |
| Café | W10 | 33 (20 %) | 10 | 16 de 30 | 26 en 15 |
| Negra | Lost World | 0 | 0 | 0 | 0 |

- **218 bloques en 99 canciones** (contado el 30/12/2026); 62 no llevan ninguno (las de W3X, todas). En 8 no sirve ninguna carta: Lo-Fight (y su Erect), Parish, Ochame Kinou, No Party, High School Conflict, Your Reality y Happy Ending.
- Yendo por orden se pasan 12 de los 34 bloques morados y 8 de los 26 cafés antes de tener su carta (se ven a trazos).
- Ocho misiones piden ganar con una carta puesta y otras cuatro, con un objeto (`worlds.md`, «Las misiones de carta»); el 29/12/2026 él quitó la de la azul en I'm Talking to You.
- La negra: con ella puesta se vuelve a hablar con las seis almas (`SOUL`), que es donde salen las flechas negras: las de W3X se quitaron el 30/12/2026 (`souls.md`).

**Revisión del 26/12/2026**: leída cada canción contra lo que dice cada carta. Lo que no valía donde tenía que valer y ahora sí: la marrón pulsa también los anillos de Triple Trouble (y su bloque, en las notas de ESPACIO, solo se gasta si hacía falta);
la verde quita la estática y los sustos de ese mismo nivel; la verde y la morada, varios cambios de vista que se les escapaban. La cuenta de la roja baja porque
había canciones apuntadas de más. Lo que tiene que decidir él: `docs/PRUEBAS_NOCHE_2026-12-26.md`.

## Datos

- Partida: `cards` (ids de color), `cardsEquipped`, `gasterItems` (`card_slot`, el segundo hueco, ya no existe: `Cards.refundSlot` lo quita y devuelve sus 3.000 EXP), `overworldTutorial`.
- `overworld_songs.json`: `defaultXP` (500), `repeatPercent` (20) y `songs.<canción>`: `secrets` (`[{time: ms, key: ""}]`;
  con `key`, el secreto es esa llave; sin ella, la salida secreta del nodo).
- **EXP de una canción = sus segundos por el multiplicador de su dificultad** (19/12/2026; `pre-song-menu.md`). Repetirla da el
  `repeatPercent` % (la carta naranja ya no da más; desde el 20/12/2026 eso lo hacen la Lucky Penny y la Gold Coin, `items.md`). El campo `xp` ya no se usa; `defaultXP`, solo si no se sabe cuánto dura.
- Qué nodo es un interruptor lo dice su imagen (`OverworldData.switchCard`: un nivel con `overworld/nodes/smw_switch`; la carta es
  su animación). No hay que tocar el JSON del mundo, y la canción que tenga puesta no se usa.

## Comportamiento

- **Sala**: un Switch Palace de SMW, todo a x8 (techo, suelo y paredes rayados, rombos detrás). Clic en el botón (con mando, confirmar):
  se hunde, tiembla la sala, los seis huecos punteados de los lados se llenan de bloques «!» de dos en dos, sale la carta girando y se dice
  qué hace. Salir sin pulsar no supera el nodo. Al volver crecen los caminos que abre. Uno ya pulsado enseña el botón hundido, los bloques llenos
  y recuerda su carta.
- El amarillo y el verde van con los colores de la hoja; los otros seis son el dibujo del verde con otra paleta (`RECOLOR`). El rojo y el azul son
  los de sus interruptores del mapa (`nodes/smw_switch`): los de la hoja, sin pulsar, eran rosa y lila.
- Una partida de antes que ya tenía superado un interruptor puede volver a entrar y pulsarlo para llevarse la carta.
- Pulsar un interruptor no da EXP (no hay canción).
- **Inventario**: cuatro páginas, ITEMS (`items.md`), CARDS, KEY ITEMS (`items.md`) y HELP (los once tutoriales, para leerlos otra vez; los que aún no han salido, `- - -`); con maldiciones, también CURSES (`curses.md`).
  Los nombres de las páginas llenan su cuadro; la carta puesta ya no se ve ahí (24/12/2026, él lo pidió): la dice la **E** amarilla de su página.
  Arriba, junto a BF, el star power (`OverworldData.starPower`). Se abre parado en el mapa, con el mapa atenuado detrás y moviéndose (`persistentUpdate`). Confirmar pone o quita la carta; sin sitio,
  sale la que llevaba más tiempo puesta. Dentro de una canción no se puede cambiar.
- **Teclas del mapa** (Opciones → Controles → OVERWORLD): andar, confirmar, cancelar, explorar e inventario (`ow_up`, `ow_left`,
  `ow_down`, `ow_right`, `ow_accept`, `ow_back`, `ow_explore`, `ow_inventory`). Las usan también el inventario, la sala, el tutorial y la tienda.
- **Tutoriales** (20/12/2026, cuatro; **diez** desde el 25/12/2026, con los textos más cortos): *The Map* (la primera vez: bienvenida, teclas —con la lista de niveles—, mapa y explorar), *Songs and Stars*
  (al tener star power; a quien ya conoce a Raymond, su última línea insinúa que sirve contra ella), *Cards and Blocks* (al tener una carta) e *Items* (al tener un objeto). Cada uno sale una vez (`overworldTutorial` el
  primero, `overworldTutorials` los demás) y se puede volver a leer en HELP. `OverworldTutorialSubState.due()` dice cuál toca.
  Los siete nuevos, de una hoja: *Castles* (al pararse en el primer castillo con danmaku), *Curses* (con la primera maldición), *Shops* (tras entrar en la segunda tienda), *Key Items* (con el primero), *Level List* (con tres mapas pisados, contando W0), *Remixes* (al abrirse uno) y *World Map* (la visita siguiente a la de Level List). Dan pistas y no soluciones: no dicen quién quita una maldición, ni que hay duelos, ni dónde se escriben los códigos.
  Se miran al entrar en el mapa y sale **uno por visita**, por orden: si se cumplen dos a la vez, el segundo espera a la siguiente. Solo el de Castles sale parado en el nodo, y el de Items, al coger el objeto. Una partida nueva los olvida todos.
- **Freeplay** (él, 27/12 y 30/12/2026): con **C**, en la lista de canciones, sale la pantalla de las cartas (`FreeplayCardsSubState`). Se llevan **todas las que se quiera a la vez**, de las que ya se tienen, y **aparte de la del mapa**: no hace falta el hueco. ENTER sobre una pasa por
  nada → **FULL** (con su pega) → **NO NERF** (sin ella, como con la Bible); la negra, solo ON. Debajo, la fila de los **key items** ya reconocidos que allí hacen algo: Heart Locket (4 teclas) y Love Letter (vida llena), cada uno ON u OFF. Arriba y abajo cambian de fila. Se recuerda en la partida.
  En el mapa, una sola carta y siempre con su pega. Las que se llevan salen en la barra de arriba del Freeplay. **Los bloques «!» siguen sin salir en Freeplay**, y no hay objetos ni EXP. Ni Codes, ni los duelos, ni las canciones de
  Raymond llevan carta. El récord cuenta igual, como en el mapa.
- **EXP**: la de la canción la primera vez que se supera y el 20 % las siguientes (`OverworldData.awardLevelXP`).

## Vidas propias (16/12/2026)

Algunas canciones no usan la barra de vida: Prey cuenta **anillos**, Hakurei II **estrellas** y SteamUnlocked **corazones**. Para que las
cartas también valgan ahí, cada escenario crea un `backend/CardLife` al empezar y le pasa lo que gana y lo que pierde:

Con las cartas reformadas (20/12/2026):

| Método | Carta | Qué hace |
|---|---|---|
| `gain(n)` | Verde | Devuelve lo que se gana de verdad: la mitad, acumulado (de cada dos ganadas, una) |
| `lose(n)` | Naranja y amarilla | Con `noHealing` y la naranja, la mitad (de cada dos golpes, uno no cuesta); luego, con la amarilla, 50 % de nada y 5 % del doble |
| `poison(n)` | Roja | Lo que en esa canción hace de veneno (lo que hay que no tocar) no quita nada: devuelve 0 |
| `savesLife()` | — | Ya no salva (era la café de antes): devuelve `false` |

Cada vez que una actúa sale en `CardHud`. Si la vida propia es `play.health` (Hakurei II: 2 de vida = 10 estrellas), la verde ya va en
`healthGain` y la roja y la naranja en `noteMissCommon`. Ursed usa `CardLife` desde el 20/12/2026 (amarilla y naranja en `lostHP`).

## Efectos propios de una canción

Algunas cartas no tienen nada sobre lo que actuar en una canción concreta. Ahí pueden tener un efecto propio, distinto del general. El
jugador se entera por un aviso al empezar la canción (`play.cardHud.tell('blue', '...')`, en el `createPost` del escenario o, si la
intro taparía el texto, cuando sale su HUD: en Prey, a los 20,5 s; en inglés, solo con esa carta puesta, 6 s, al lado de los iconos). Un efecto propio nuevo lo decide el usuario y siempre lleva ese aviso.

Mecánicas de vida de una canción con las cartas generales (sin efecto propio): **Cornered**, fase de Undyne la Inmortal (16/12/2026): el hueso de
la barra baja la vida 0,1/s hasta el 55 % por `healthLoss` (la roja la reduce; la azul no, no es el rival cantando) y los aciertos curan ×0,75
(se suma a la verde por `healthGain`); nunca mata, así que la café no actúa.

| Canción | Carta | Efecto propio | Estado |
|---|---|---|---|
| Prey | Azul (carta o bloque) | Un golpe de los peligros quita la mitad de los anillos (hacia arriba), no todos. Con la amarilla, el dado se tira sobre esa mitad: nada, la mitad o (5 %) todos. Aviso: «BLUE CARD: hazards take half your rings, not all.» | Hecho el 23/12/2026 (`PreyStage.hurtSonic`) |

Qué hace cada carta en las tres canciones con vida propia (al día el 23/12/2026):

| Canción | Amarilla | Verde | Roja | Azul | Café |
|---|---|---|---|---|---|
| Prey (anillos) | Fallos (−1: nada, 1 o 2) y golpes | Cuesta la mitad de los anillos que se cogen | — (no hay notas malas) | La mitad de los anillos en un golpe (arriba) | Salta sola los peligros (`PreyHazards.dangerAhead`) |
| Hakurei II (estrellas) | Las estrellas que se pierden (`loseStar`) | Cuesta la mitad de `power_NOTE` | Tocar una `danmaku_NOTE` no quita estrella | — | — (ESPACIO es la bomba, no una esquiva) |
| SteamUnlocked (corazones = `play.health`: 2 de vida = 5 corazones) | Los golpes de la batalla y los fallos (`rollMisses`) | Cuesta la mitad de lo que curan las notas | Los golpes de la batalla (filas y columnas) no quitan nada | — | — |

## Bloques «!» (20/12/2026)

**Solo en los niveles del mapa**: en el Freeplay y en Codes no salen, ni los de `song_blocks.json` ni los del chart (20/12/2026, petición del usuario;
`PlayState.blocksAllowed`). Desde el 22/12/2026 (su corrección 27, maqueta aprobada `02e-flechas-bloque-final.png`): **la flecha vanilla con la paleta del bloque y la «!» centrada**
(`cards/block_arrows`, de `noteSkins/NOTE_assets.png`) y, en las canciones pixel, la pixel (`cards/block_arrows_pixel`, de `pixelUI/noteSkins/NOTE_assets.png`), las dos de
`tools/build_block_arrows.py`; frames `<color>_<left|down|up|right>`, del tamaño de una nota normal (`Note.makeBlock`). Con el interruptor de su
color pulsado (su carta en la partida, `Cards.has`) se puede tocar y hace su efecto; si no, sale **solo el borde a trazos** (`empty_<color>_<dir>`: trazos de 2 y
hueco de 1, simétricos desde la punta, sin relleno ni «!»), ni se toca ni cuenta. Antes era el bloque del Switch Palace sin flecha (`cards/blocks`, que siguen
usando el interruptor y el contador de bloques del HUD). El tutorial «BLOCKS» enseña las pixel. **Dejarlo pasar nunca es un fallo** (`ignoreNote`), no da puntos ni combo ni cura, y el bot también los toca.

| Bloque | Efecto |
|---|---|
| Amarillo | Ayuda en el contador de la canción (el escenario pone `play.blockCounter`), sin pasar del máximo: medio corazón en Ursed, un anillo en Somari y Prey, −15 de miedo en Fight or Flight, −25 de calor en Launch Sequence, +500 seguidores en Rot for Clout |
| Verde | 10 s sin los dibujos que distraen (`distractionsHidden`) |
| Rojo | Las 3 notas malas siguientes no hacen nada (se suman: dos bloques, 6; eran 5 hasta el 30/12/2026) |
| Azul | 10 s en los que el drenaje del rival cura en vez de quitar |
| Naranja | 10 s en los que se cura donde no se puede (`noHealing`: cada nota, lo normal de Psych) |
| Morado | 10 s con las flechas en su sitio (las de al empezar la canción): entran poco a poco y al acabar vuelven poco a poco a lo que haga la canción |
| Café | El siguiente ataque con ESPACIO se esquiva solo (se suman), y no cuenta como golpe para las estrellas |
| Negro | Malo: un segundo con la pantalla llena de glitch |

- Otro bloque del mismo color vuelve a empezar los 10 s. Con la carta del mismo color, el bloque no añade nada (ya se tiene).
- Abajo a la izquierda, lo que dura cada uno (icono, segundos y una barra) o lo que queda (`x5`, `x1`).
- Dónde van (`tools/song_blocks.py`, por paso de la canción; el script busca un carril sin notas a ±250 ms): **Ursed**, 4 amarillos (pasos 352,
  640, 928 y 1216); **Red Terror**, 2 morados al empezar las partes que más mueven las flechas (900 y 2052); **Let There Be Light**, 3 cafés antes
  de los rayos más difíciles (1448, 2200 y 2404); **Flintstone** (W2, 21/12/2026), 3 verdes un poco antes de cada barro (202,1 s, 224,2 s y 240,9 s; puestos a
  mano en `data/song_blocks.json`); **Butcher Vanity** (W3, 21/12/2026), 3 morados (34 s, 84 s y 126 s, pasos 322, 795 y 1193 de `tools/song_blocks.py`);
  **Space Girl** (W3, 23/12/2026), 3 morados (38 s, 102 s y 135 s, pasos 608, 1632 y 2160). **W4 y W5** (23/12/2026, segundos puestos a mano en
  `song_blocks.json`, siempre en un turno tuyo y con el carril libre a ±350 ms): Your Demise, 2 rojos (33 y 108); Rot for Clout, 2 amarillos (72 y 150);
  Heatwave, 2 morados (178 y 215); Gospel, 2 azules (34 y 110); Paranoia, 1 verde (150); Somari, 5 amarillos (11, 44, 92, 142 y 172); Launch Sequence,
  2 amarillos (40 y 78); Fight or Flight, 2 amarillos y 2 azules (62, 96, 142 y 186); Prey, 3 amarillos (81, 160 y 236).
  **W6 y W7** (23/12/2026, igual): Beathoven, 2 rojos (51 y 88); Bad Apple y su Sekai, 2 verdes (55 y 139); Worship, 2 azules (22 y 83); Mondaylovania, 2 rojos (21 y 98); Last Course,
  2 cafés (34 y 99); I'm Talking to You, 2 azules (32 y 86, justo antes de los descansos); Endless JP, 2 morados (98 y 164); Rolling Girl, 2 naranjas (102 y 163); Chaos, 2 cafés (17 y 122,
  antes de cada láser); Midnight, 2 verdes (38 y 161); Silly Billy, 3 azules (60, 180 y 245).
  **W8 y W9** (23/12/2026, igual): Barnacles, 2 naranjas (283 y 292); Larping the Rooms, 2 rojos (42 y 98); Powerscaling, ninguno (él quitó sus 2 cafés el 30/12/2026, con los puñetazos); Static, 2 rojos (63 y 206); Rempalago, 2 azules
  (165 y 240, ya con 6 teclas); Looping the Rooms, 2 rojos (40 y 88); Sorry Missclick, 3 morados (130, 139 y 147); Tetoris, 2 amarillos (48 y 96); Fatality, 2 amarillos (78 y 130); Zavodila,
  2 azules (29 y 68); Fantasy Girl 01, 2 cafés (50 y 165); Konton Boogie, 2 rojos (43 y 104; en el Sekai, 38 y 82); Power Hour, 2 cafés (49 y 163, antes de un sueño); Terminated,
  2 morados (96 y 220). También se pueden poner en el editor de charts con los tipos `Yellow Block`... `Black Block`.

## Invariantes (no romper)

- **Ningún menú al estilo de Undertale dice qué tecla es cada cosa** (24/12/2026, decisión del usuario): se da por sabido que ENTER o ESPACIO aceptan y ESC o RETROCESO vuelven. Como mucho, el
  triangulito que parpadea al final del cuadro (`UndertaleUI.arrow` y `blink`), como en los diálogos de Raymond. Vale para el inventario, la sala de los interruptores, la caja de «you got», la lista de niveles, Raymond y los game over.
  No cuenta lo que se enseña una vez (los tutoriales del mapa) ni los avisos de jugar (PRESS SPACE TO DODGE).
- Las cartas son permanentes (petición del usuario). El borrado con R dos veces ya no existe (21/12/2026).
- Un escenario que quite vida porque el rival canta tiene que usar `play.drainHealth`, no `health -=`.
- Un ataque nuevo que se esquive con ESPACIO tiene que preguntar a `play.autoDodge()` al llegar (carta y bloque café). Hoy lo hacen Let There Be
  Light (`RayAttacks`, que separa carta y bloque), Termination, Perseverance, Trick or Trouble, Fleetway, Avulsion (21/12/2026: machaca solo el
  ESPACIO del final, a 10 por segundo), Machine Love (23/12/2026: marca sola el captcha), las de `SpaceAttacks` y `SpaceNotes` (los huesos de Atrocity, los
  caparazones de Paranoia y las palmadas de Execution Clap) y, desde el 23/12/2026, Prey (salta solo) y Broken Reality (no se esquiva nada: es el ataque de BF, y la café pulsa sola en
  el centro). Last Course (`TurmoilSweep`) también. Hakurei II no lleva: su ESPACIO es la bomba. En Violent y Vivacious (21/12/2026) la
  café toca sola las notas de ESPACIO; con la carta o con el bloque, valen para la estrella `space`.
- Lo que tape la pantalla o las notas tiene que no salir con `play.distractionsHidden()` (hoy, Bad Day, el barro de Flintstone, los ojos y pájaros de Bird Brain
  la lluvia de Weathergirl, los pétalos de Bake no Hana, las siluetas de Bad Apple y los apagones de Midnight); lo mismo, al repartir las canciones.
- Una canción donde no se pueda curar tiene que poner `play.noHealing` (o `cardLife.noHealing`) para la naranja. Una canción con vida propia en enteros (anillos, estrellas, corazones) pasa por `CardLife`
  (abajo): desde el 16/12/2026 los anillos de Prey sí cuentan, por la revisión del usuario («cartas y vida en steamunlocked, prey, hakurei II»).
- Un escenario que mueva las flechas por su cuenta tiene que no hacerlo con `Cards.on('purple')`, y mirarlo **cada fotograma** (no solo al
  empezar): el bloque morado mete `purple` en `Cards.active` durante sus 10 s. Lo que cobra la morada (el tope de media barra) solo va con la carta de verdad (`purpleCap`), no con el bloque. El bloqueo de teclas es de la café (`brownLock`); su prueba con el bot, `-card brown -lockbot`.
- Una nota mala con la carta roja (o un bloque rojo) no cuenta como fallo ni hace daño.
- Con `persistentUpdate`, Flixel no borra las teclas al abrir un subestado, y su primer `update` llega en el mismo fotograma: lo que se abra con una
  tecla encima del mapa tiene que saltarse ese primer `update` (`opening` en `InventorySubState`), o esa pulsación también le llega.

## Cómo se prueba

- `-platform w1 [-platform-win <s>]` (el interruptor), `-overworld <copia zz_> -shot -inventory [n]` y `-tutorial [hoja]`,
  `-gaster-shop <t> -shop-menu` o `-shop-buy`. `-shot -press "ow_inventory@1.5,ow_right@2,ow_accept@2.3"` maneja el inventario con las
  acciones del juego (no son teclas simuladas). Con `-cards all|a,b`, `-equip a,b`, `-slots 2` (el hueco viejo, para probar la devolución), `-xp <n>` se prepara la partida de la prueba.
- El recorrido completo (nivel del mapa → EXP → mapa): `-overworld <copia zz_> -mute -enter 2 -snap 1,2,...`.
- En una canción: `-song <c> -test -card <carta> -lifelog` (la vida y los fallos de cada segundo). Los bloques, con `-cards all` (se tienen
  todos los interruptores): `run_songtest.ps1 -Song ursed -WinShots "35.9,36.5" -Extra "-start 32 -cards all"`; en Let There Be Light,
  `-nododge` para que el bot no esquive y se vea el café.
- `-snap 1,2.5`: capturas en esos segundos en cualquier pantalla. La captura interna pinta opaco lo que es medio transparente encima
  del mapa (el fondo del inventario): para eso, capturar la ventana con PrintWindow.

## Historial

| Fecha | Cambio |
|---|---|
| 30/12/2026 | En Freeplay, varias cartas a la vez, cada una FULL o NO NERF, y los key items que valen allí. El hueco de carta, a 1000 EXP. Seis objetos prestan lo bueno de una carta (`Cards.on` y `Cards.pays`; `items.md`). El bloque rojo tapa 3 notas malas |
| 29/12/2026 | En Freeplay, la carta con sus pegas o sin ellas |
| 27/12/2026 | Café: los candados son el dibujo del usuario (`images/cards/lock.png`, de `art/cards/lock_source.png`), del tamaño de la flecha |
| 25/12/2026 | La JOKER ya sirve: SOUL y las flechas negras de W3X |
| 24/12/2026 | Inventario: fuera la vista de la carta puesta y las pistas de teclas; las páginas, más grandes y separadas (peticiones del usuario) |
| 24/12/2026 | **Lo que cobra cada una, corregido** (el usuario se equivocó de carta el 22/12: el cambio era entre morada y café): la **café** bloquea las teclas al acabar tu turno, la **morada** deja la vida por debajo de la mitad y la **naranja** hace sonar el reloj. Lo que anulan no cambia |
| 24/12/2026 | El único hueco empieza cerrado y se compra en la primera tienda que se pise (`Cards.POCKET`, `slotOpen`); hasta entonces, las cartas se consiguen pero no se ponen. La maldición «Robbed» guarda la carta más usada bajo llave |
| 24/12/2026 | Fuera el segundo hueco de carta (decisión del usuario): una siempre, un solo hueco en el inventario y devolución de los 3.000 EXP |
| 23/12/2026 | W8 y W9: bloques en quince canciones y cartas conectadas a sus mecánicas (amarilla en Tetoris y Fatality, morada en Power Hour y Terminated) |
| 23/12/2026 | Cartas que se podían llevar y no hacían nada: café en Prey, Broken Reality, Crossed Out y su Nightmare; morada en OEEA, Ghost Train, Ultra Field y Nightmare; verde en Crossed Out y su Nightmare, Kinemorto, Bonetravaganza, Miles de Likes y Ghost Train; naranja en Akage; amarilla en los fallos de SteamUnlocked. La azul en Prey, con aviso al empezar (`CardHud.tell`) |
| 23/12/2026 | La amarilla vale en todos los contadores en pantalla, y sus bloques también; la roja, en todas las notas malas de los mods; la verde, en las distracciones nuevas de W4. La **Bible** (`items.md`) quita durante una canción lo que cobran todas las cartas puestas. Bloques en nueve canciones de W4 y W5 |
| 22/12/2026 | **Naranja y morada intercambian lo que cobran** (lo pidió el usuario): la naranja bloquea las teclas al acabar tu turno y la morada hace sonar el reloj con un 20 % de vida o menos. Lo que anulan no cambia. En el código, el bloqueo se llama ahora `keyLock` y sus textos son naranjas; `-purplebot` pasa a `-lockbot` |
| 21/12/2026 | Naranja: el tic de Touhou 11 suena desde el 20 % de vida (antes, el 10 %) |
| 20/12/2026 | Cartas reformadas (diseño del usuario): cada una anula una mecánica y cobra algo. Dibujos nuevos de la amarilla (dado) y la roja (nota mala con cruz). Bloques «!» en Ursed, Red Terror y Let There Be Light |
| 21/12/2026 | Morada: el bloqueo va por huecos entre tus notas, no por secciones (arregla Let There Be Light), y deja tocar los bloques «!». Verde en Flintstone y café en las notas de ESPACIO de VAMP; con la morada, quitar el bloqueo en VAMP ya no cuenta como pulsar ESPACIO sin nota Avulsion (W3): la café machaca sola el ESPACIO del final y la verde ya no parte su cura. |
| 21/12/2026 | Dibujos sombreados de la maqueta 02e (los aprobó él) en la amarilla, la azul, la verde, la roja y la morada |
| 21/12/2026 | Morada: pulsaciones según el hueco (6 a 24), candados sobre las flechas y un cuadrito por pulsación (maqueta 01, opción B) |
| 19/12/2026 | El inventario tiene dos páginas: los objetos y las cartas |
| 14/12/2026 | Cartas, inventario, salas de los interruptores, tutorial, EXP por canción y flechas negras |
| 14/12/2026 | Botón, bloques y sala, con los dibujos del Switch Palace de SMW (la hoja del usuario) |
| 14/12/2026 | Botón y bloques rojos y azules, con el rojo y el azul de los interruptores del mapa. Cartas de póker, elegidas entre ocho maquetas |
| 14/12/2026 | Arreglado: el inventario no se abría con su tecla (se cerraba en el mismo fotograma) |
| 16/12/2026 | `CardLife`: las cartas en las vidas propias (anillos de Prey, estrellas de Hakurei II; corazones de SteamUnlocked) |
| 16/12/2026 | Anotados los efectos propios de una canción (la azul en Prey), sin programar hasta que el jugador pueda verlos |
| 27/12/2026 | La café y la roja ayudan también con las estrellas: lo que esquivan o anulan no cuenta en `dodge`, `space`, `gauge` ni `bad`. Las otras seis no tenían ese problema |
