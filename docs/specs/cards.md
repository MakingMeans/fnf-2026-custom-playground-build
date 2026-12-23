# Cartas, inventario, interruptores y tutorial del mapa

> Estado: hecho, pendiente de la prueba del usuario · Última revisión: 21/12/2026
> Cartas reformadas y bloques «!» (diseño del usuario, 20/12/2026; su propuesta, `docs/PROPUESTA_CARTAS.md`): programados el 20/12/2026.
> Dibujos: la azul (escudo con corazón, lámina 02), la café (tecla ESPACIO, 02b A) y la naranja (corazón partido en zigzag y sombreado, 02d), elegidas
> y puestas el 20/12/2026. **El 21/12/2026 aprobó los sombreados de la maqueta 02e**: la amarilla (dado), la azul (escudo con corazón), la verde
> (ojo en el triángulo), la roja (flecha gris con la cruz) y la morada (flecha con el candado de oro) van ya sombreadas, con el negro azulado y los
> grises de la naranja (`tools/build_cards.py`, `shade`); los de antes se guardan como `-old2`.

Los ocho interruptores del mapa no llevan a una canción: se entra a una sala con el botón enorme delante, se pulsa con el ratón
y sale una **carta** de su color, para siempre. En el mapa, la tecla de **inventario** (I) abre un menú al estilo de Undertale
donde se equipa una carta, o dos con la mejora que vende Gaster. Su efecto vale en las canciones que se abren desde el mapa.
La primera vez que se entra al mapa sale un **tutorial** en el cuadro de bienvenida de Mario's Madness.

## Archivos

| Archivo | Papel |
|---|---|
| `source/backend/Cards.hx` | Las ocho cartas (`ALL`), las que se tienen y se llevan (`give`, `has`, `equipped`, `toggle`, `slots`), las que valen en la canción (`startSong`, `on`) y la morada (`tweenTarget`) |
| `source/backend/SongRewards.hx` | EXP de cada canción y sus momentos con secreto, de `assets/shared/data/overworld_songs.json` |
| `source/substates/InventorySubState.hx` | El inventario |
| `source/states/SwitchRoomState.hx` | La sala del interruptor |
| `source/substates/OverworldTutorialSubState.hx` | El tutorial de la primera vez |
| `source/objects/UndertaleUI.hx` | Cuadros, letras, cartas y corazón de los menús (los usa también la tienda de Gaster) |
| `source/backend/CardLife.hx` | Las cartas en las canciones con vida propia en enteros (ver «Vidas propias») |
| `source/objects/CardHud.hx` | Las cartas y los objetos en la canción: abajo a la izquierda los 4 primeros segundos de canción, y otra vez cuando uno actúa |
| `source/states/PlayState.hx` | Los efectos: `cardDodges`/`autoDodge` y el tope de media barra (café), `drainHealth` y `blueHeal` (azul), `cardIgnoresBadNote` y el triple en `noteMissCommon` (roja), `noHealing` y `keyLock` (naranja), `holdStrums`/`releaseStrums` y `updateHealthClock` (morada); los bloques (`addSongBlocks`, `hitBlock`, `updateBlocks`) |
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
| Amarilla | 8 | W1 | Donde la vida es un contador (`CardLife.lose`: Ursed, Prey, Somari...), cada golpe tiene un 50 % de no costar nada (suena `danmaku/graze`) | ...y un 5 % de costar el doble (`danmaku/boss_hit_low`) |
| Verde | 9 | W2 | Lo que tapa la pantalla o las notas no sale (`play.distractionsHidden()`; hoy, el veneno de Bad Day) | Cada nota cura la mitad (`GREEN_HEAL`) |
| Roja | 10 | W4 | Las notas malas (las que cuentan como fallo al tocarlas) no hacen nada, ni tocadas ni dejadas pasar | Los fallos de notas normales quitan el triple, por nota entera (una larga no cuenta cada trozo) |
| Azul | J | W5 | El rival no quita vida al cantar (`drainHealth` y la vida que se le restaura en `opponentNoteHit`) | Cada 5 fallos, las notas curan un 10 % menos; con 50, nada |
| Naranja | Q | W8 | Donde no se puede curar (el escenario pone `play.noHealing` o `cardLife.noHealing`: Godspeed, Ursed), los fallos quitan la mitad | Al acabar tu turno se bloquean tus teclas hasta pulsar ESPACIO N veces (se puede durante todo el turno del rival). N = `floor(segundos del hueco hasta tu siguiente nota × 3)`, entre 6 y 24 (`LOCK_MIN/MAX/PER_SEC`, calculado en `startKeyLock`; 21/12/2026, opción B del usuario); un candado sobre cada flecha tuya (`items/lock`, vibra al pulsar), un cuadrito por pulsación que desaparece al pulsar y el rótulo `SPACE xN`, del lado de las flechas contrario al reloj (debajo con el scroll arriba, encima con downscroll). Fuera la barra morada que pisaba el reloj. El turno se acaba con tu última nota antes de un hueco de 2 s o más (`LOCK_GAP`; 21/12/2026: antes era el `mustHitSection`, y en Let There Be Light, donde cantas en secciones del rival, el bloqueo caía con notas encima). Los bloques «!» se pueden tocar durante el bloqueo (21/12/2026: en Red Terror se comía los dos morados) |
| Morada | K | W9 | Las flechas de arriba no se mueven: ni por scripts Lua o HScript ni por el escenario | Con un 20 % de vida o menos (`PlayState.CLOCK_HEALTH`, 0,4 de la barra de 0 a 2; antes el 10 %, subido el 21/12/2026) suena sin parar el aviso de tiempo de Touhou 11 (`danmaku/timeout`) |
| Café | A | W10 | Los ataques que se esquivan con ESPACIO se esquivan solos (`play.autoDodge()`) | La vida no pasa de la mitad de la barra. En Let There Be Light, los rayos que esquiva la carta cuentan como golpes para su estrella |
| Negra | JOKER | Lost World | Se pueden pulsar las flechas negras. Sin ella, no; y cada una que se pasa quita un 5 % de la vida (una larga, también un 5 % en total) | — |

La carta amarilla ya no avisa de los secretos (se quitó el susurro: `secretHint` queda vacío para no tocar a quien lo llama) y la naranja ya no da EXP.
La café ya no salva del primer ataque mortal: `cardSavesLife` devuelve siempre `false`.
| Negra | JOKER | Lost World | Se pueden pulsar las flechas negras. Sin ella, no; y cada una que se pasa quita un 5 % de la vida (una larga, también un 5 % en total) |

## Datos

- Partida: `cards` (ids de color), `cardsEquipped`, `gasterItems` (`{card_slot: true}`), `overworldTutorial`.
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
- **Inventario**: tres páginas, ITEMS (`items.md`), CARDS y HELP (los cuatro tutoriales, para leerlos otra vez; los que aún no han salido, `- - -`).
  Arriba, junto a BF, el star power (`OverworldData.starPower`). Se abre parado en el mapa, con el mapa atenuado detrás y moviéndose (`persistentUpdate`). Confirmar pone o quita la carta; sin sitio,
  sale la que llevaba más tiempo puesta. Dentro de una canción no se puede cambiar.
- **Teclas del mapa** (Opciones → Controles → OVERWORLD): andar, confirmar, cancelar, explorar e inventario (`ow_up`, `ow_left`,
  `ow_down`, `ow_right`, `ow_accept`, `ow_back`, `ow_explore`, `ow_inventory`). Las usan también el inventario, la sala, el tutorial y la tienda.
- **Tutoriales** (20/12/2026, cuatro): *The Map* (la primera vez: bienvenida, teclas —con la lista de niveles—, mapa y explorar), *Songs and Stars*
  (al tener star power), *Cards and Blocks* (al tener una carta) e *Items* (al tener un objeto). Cada uno sale una vez (`overworldTutorial` el
  primero, `overworldTutorials` los demás) y se puede volver a leer en HELP. `OverworldTutorialSubState.due()` dice cuál toca.
- **Freeplay**: no hay cartas equipadas, objetos ni EXP. Las flechas negras se pueden pulsar si se tiene la carta negra.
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

## Efectos propios de una canción (planeados, sin programar; con las cartas de antes del 20/12/2026, por revisar)

Algunas cartas no tienen nada sobre lo que actuar en una canción concreta. Ahí pueden tener un efecto propio, distinto del general.
**Decisión del usuario (16/12/2026): se anotan aquí y no se programan todavía.** Antes hay que enseñarle al jugador qué hace cada carta en
cada canción (por ejemplo, en el inventario o en `CardHud` al empezar la canción), porque si no, no tiene forma de saberlo.

Mecánicas de vida de una canción con las cartas generales (sin efecto propio): **Cornered**, fase de Undyne la Inmortal (16/12/2026): el hueso de
la barra baja la vida 0,1/s hasta el 55 % por `healthLoss` (la roja la reduce; la azul no, no es el rival cantando) y los aciertos curan ×0,75
(se suma a la verde por `healthGain`); nunca mata, así que la café no actúa.

| Canción | Carta | Efecto propio | Estado |
|---|---|---|---|
| Prey | Azul | Un golpe de los peligros quita la mitad de los anillos, no todos | Decidido, sin programar |

| Canción | Verde | Roja | Azul | Café |
|---|---|---|---|---|
| Prey (anillos) | Al coger anillos | Al fallar (−1) y en un golpe (pierde todos) | — (no hay veneno ni rival que quite vida; efecto propio planeado, abajo) | Sin anillos, el fallo o golpe que mataría; después, 2 s de invulnerabilidad |
| Hakurei II (estrellas) | `power_NOTE` (por `healthGain`) | Fallos y balas (por `healthLoss`) | Tocar una `danmaku_NOTE` no quita estrella | La que dejaría sin ninguna; después, 2 s de invulnerabilidad |
| SteamUnlocked (corazones = `play.health`: 2 de vida = 5 corazones) | Notas (por `healthGain`) | Fallos (por `healthLoss`) y golpes de la batalla (`0,5 × healthLoss`) | Los golpes de la batalla (filas y columnas: lo que no hay que tocar) no quitan nada | El golpe de la batalla que dejaría sin corazones; los 0,5 s de invulnerabilidad de siempre |

## Bloques «!» (20/12/2026)

**Solo en los niveles del mapa**: en el Freeplay y en Codes no salen, ni los de `song_blocks.json` ni los del chart (20/12/2026, petición del usuario;
`PlayState.blocksAllowed`). Desde el 22/12/2026 (su corrección 27, maqueta aprobada `02e-flechas-bloque-final.png`): **la flecha vanilla con la paleta del bloque y la «!» centrada**
(`cards/block_arrows`, de `noteSkins/NOTE_assets.png`) y, en las canciones pixel, la pixel (`cards/block_arrows_pixel`, de `pixelUI/noteSkins/NOTE_assets.png`), las dos de
`tools/build_block_arrows.py`; frames `<color>_<left|down|up|right>`, del tamaño de una nota normal (`Note.makeBlock`). Con el interruptor de su
color pulsado (su carta en la partida, `Cards.has`) se puede tocar y hace su efecto; si no, sale **solo el borde a trazos** (`empty_<color>_<dir>`: trazos de 2 y
hueco de 1, simétricos desde la punta, sin relleno ni «!»), ni se toca ni cuenta. Antes era el bloque del Switch Palace sin flecha (`cards/blocks`, que siguen
usando la sala del interruptor y el contador de bloques del HUD). El tutorial «BLOCKS» enseña las pixel. **Dejarlo pasar nunca es un fallo** (`ignoreNote`), no da puntos ni combo ni cura, y el bot también los toca.

| Bloque | Efecto |
|---|---|
| Amarillo | +1 donde la vida es un contador (el escenario pone `play.blockCounter`; en Ursed, medio corazón), sin pasar del máximo |
| Verde | 10 s sin los dibujos que distraen (`distractionsHidden`) |
| Rojo | Las 5 notas malas siguientes no hacen nada (se suman: dos bloques, 10) |
| Azul | 10 s en los que el drenaje del rival cura en vez de quitar |
| Naranja | 10 s en los que se cura donde no se puede (`noHealing`: cada nota, lo normal de Psych) |
| Morado | 10 s con las flechas en su sitio (las de al empezar la canción): entran poco a poco y al acabar vuelven poco a poco a lo que haga la canción |
| Café | El siguiente ataque con ESPACIO se esquiva solo (se suman), y **no cuenta como golpe** en la estrella de Let There Be Light |
| Negro | Malo: un segundo con la pantalla llena de glitch |

- Otro bloque del mismo color vuelve a empezar los 10 s. Con la carta del mismo color, el bloque no añade nada (ya se tiene).
- Abajo a la izquierda, lo que dura cada uno (icono, segundos y una barra) o lo que queda (`x5`, `x1`).
- Dónde van (`tools/song_blocks.py`, por paso de la canción; el script busca un carril sin notas a ±250 ms): **Ursed**, 4 amarillos (pasos 352,
  640, 928 y 1216); **Red Terror**, 2 morados al empezar las partes que más mueven las flechas (900 y 2052); **Let There Be Light**, 3 cafés antes
  de los rayos más difíciles (1448, 2200 y 2404); **Flintstone** (W2, 21/12/2026), 3 verdes un poco antes de cada barro (202,1 s, 224,2 s y 240,9 s; puestos a
  mano en `data/song_blocks.json`); **Butcher Vanity** (W3, 21/12/2026), 3 morados (34 s, 84 s y 126 s, pasos 322, 795 y 1193 de `tools/song_blocks.py`). También se pueden poner en el editor de charts con los tipos `Yellow Block`... `Black Block`.

## Invariantes (no romper)

- Las cartas son permanentes (petición del usuario). El borrado con R dos veces ya no existe (21/12/2026).
- Un escenario que quite vida porque el rival canta tiene que usar `play.drainHealth`, no `health -=`.
- Un ataque nuevo que se esquive con ESPACIO tiene que preguntar a `play.autoDodge()` al llegar (carta y bloque café). Hoy lo hacen Let There Be
  Light (`RayAttacks`, que separa carta y bloque), Termination, Perseverance, Trick or Trouble, Fleetway y Avulsion (21/12/2026: machaca solo el
  ESPACIO del final, a 10 por segundo); **faltan** Broken Reality,
  Crossed Out y su Nightmare, Hakurei II, Prey y Turmoil (se hará al repartir sus canciones por los mundos). En Violent y Vivacious (21/12/2026) la
  café toca sola las notas de ESPACIO; con la carta cuentan como falladas para la estrella `space`, con el bloque no (`cardDodgedLast`).
- Lo que tape la pantalla o las notas tiene que no salir con `play.distractionsHidden()` (hoy, Bad Day y el barro de Flintstone); lo mismo, al repartir las canciones.
- Una canción donde no se pueda curar tiene que poner `play.noHealing` (o `cardLife.noHealing`) para la naranja. Una canción con vida propia en enteros (anillos, estrellas, corazones) pasa por `CardLife`
  (abajo): desde el 16/12/2026 los anillos de Prey sí cuentan, por la revisión del usuario («cartas y vida en steamunlocked, prey, hakurei II»).
- Un escenario que mueva las flechas por su cuenta tiene que no hacerlo con `Cards.on('purple')`, y mirarlo **cada fotograma** (no solo al
  empezar): el bloque morado mete `purple` en `Cards.active` durante sus 10 s. Lo que cobra la morada (el reloj) solo va con la carta de verdad (`purpleCard`), no con el bloque. El bloqueo de teclas es de la naranja (`orangeCard`); su prueba con el bot, `-card orange -lockbot`.
- Una nota mala con la carta roja (o un bloque rojo) no cuenta como fallo ni hace daño.
- Con `persistentUpdate`, Flixel no borra las teclas al abrir un subestado, y su primer `update` llega en el mismo fotograma: lo que se abra con una
  tecla encima del mapa tiene que saltarse ese primer `update` (`opening` en `InventorySubState`), o esa pulsación también le llega.

## Cómo se prueba

- `-switch-room <color> [-switch-press <s>]`, `-overworld <copia zz_> -shot -inventory [n]` y `-tutorial [hoja]`,
  `-gaster-shop <t> -shop-menu` o `-shop-buy`. `-shot -press "ow_inventory@1.5,ow_right@2,ow_accept@2.3"` maneja el inventario con las
  acciones del juego (no son teclas simuladas). Con `-cards all|a,b`, `-equip a,b`, `-slots 2`, `-xp <n>` se prepara la partida de la prueba.
- El recorrido completo (nivel del mapa → EXP → mapa): `-overworld <copia zz_> -mute -enter 2 -snap 1,2,...`.
- En una canción: `-song <c> -test -card <carta> -lifelog` (la vida y los fallos de cada segundo). Los bloques, con `-cards all` (se tienen
  todos los interruptores): `run_songtest.ps1 -Song ursed -WinShots "35.9,36.5" -Extra "-start 32 -cards all"`; en Let There Be Light,
  `-nododge` para que el bot no esquive y se vea el café.
- `-snap 1,2.5`: capturas en esos segundos en cualquier pantalla. La captura interna pinta opaco lo que es medio transparente encima
  del mapa (el fondo del inventario): para eso, capturar la ventana con PrintWindow.

## Historial

| Fecha | Cambio |
|---|---|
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
