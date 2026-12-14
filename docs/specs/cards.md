# Cartas, inventario, interruptores y tutorial del mapa

> Estado: hecho, pendiente de la prueba del usuario · Última revisión: 14/12/2026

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
| `source/objects/CardHud.hx` | Las cartas en la canción: abajo a la izquierda 4 s, y otra vez cuando una actúa |
| `source/states/PlayState.hx` | Los efectos: `cardSavesLife` (café), `drainHealth` (azul), `secretHint` (amarilla), `holdStrums`/`releaseStrums` (morada) |
| `source/objects/Note.hx` | Las flechas negras (`Note.BLACK_NOTE`, tipo `Black Note`) |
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
| Amarilla | 8 | W1 | Suena el susurro de Gaster (`gaster_shop/key_get`) cuando llega un secreto que aún no se ha sacado |
| Verde | 9 | W2 | +5 % de vida ganada |
| Roja | 10 | W4 | -5 % de vida perdida |
| Azul | J | W5 | El veneno no hace daño y el rival no quita vida al cantar |
| Naranja | Q | W8 | +20 % de EXP al acabar la canción |
| Morada | K | W9 | Las flechas de arriba no se mueven: ni por scripts Lua o HScript ni por el escenario |
| Café | A | W10 | El primer ataque de la canción que mataría de un golpe no hace nada |
| Negra | JOKER | Lost World | Se pueden pulsar las flechas negras. Sin ella, no; y cada una que se pasa quita un 5 % de la vida (una larga, también un 5 % en total) |

## Datos

- Partida: `cards` (ids de color), `cardsEquipped`, `gasterItems` (`{card_slot: true}`), `overworldTutorial`.
- `overworld_songs.json`: `defaultXP` (500), `repeatPercent` (20) y `songs.<canción>`: `xp` y `secrets` (`[{time: ms, key: ""}]`;
  con `key`, el secreto es esa llave; sin ella, la salida secreta del nodo).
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
- **Inventario**: se abre parado en el mapa, con el mapa atenuado detrás y moviéndose (`persistentUpdate`). Confirmar pone o quita la carta; sin sitio,
  sale la que llevaba más tiempo puesta. Dentro de una canción no se puede cambiar.
- **Teclas del mapa** (Opciones → Controles → OVERWORLD): andar, confirmar, cancelar, explorar e inventario (`ow_up`, `ow_left`,
  `ow_down`, `ow_right`, `ow_accept`, `ow_back`, `ow_explore`, `ow_inventory`). Las usan también el inventario, la sala, el tutorial y la tienda.
- **Tutorial**: cuatro hojas con las teclas que tenga puestas el jugador. Al cerrarlo se apunta `overworldTutorial` y no vuelve a salir.
- **Freeplay**: no hay cartas equipadas ni EXP. Las flechas negras se pueden pulsar si se tiene la carta negra.
- **EXP**: la de la canción la primera vez que se supera el nivel y el 20 % las siguientes (`OverworldData.awardLevelXP`).

## Invariantes (no romper)

- R dos veces en un mundo no quita las cartas: son permanentes (petición del usuario).
- Un escenario que quite vida porque el rival canta tiene que usar `play.drainHealth`, no `health -=`.
- Un ataque nuevo que mate de un golpe: si quita más de una barra (2) ya lo para la café en `set_health`; si deja la vida a un valor fijo, hay
  que preguntar antes a `play.cardSavesLife()`. Los anillos de Prey no cuentan (decisión de diseño: es su mecánica de vida, no un ataque).
- Un escenario que mueva las flechas por su cuenta tiene que no hacerlo con `Cards.on('purple')`.
- El veneno con la carta azul sigue contando como fallo: solo no hace daño.
- Con `persistentUpdate`, Flixel no borra las teclas al abrir un subestado, y su primer `update` llega en el mismo fotograma: lo que se abra con una
  tecla encima del mapa tiene que saltarse ese primer `update` (`opening` en `InventorySubState`), o esa pulsación también le llega.

## Cómo se prueba

- `-switch-room <color> [-switch-press <s>]`, `-overworld <copia zz_> -shot -inventory [n]` y `-tutorial [hoja]`,
  `-gaster-shop <t> -shop-menu` o `-shop-buy`. `-shot -press "ow_inventory@1.5,ow_right@2,ow_accept@2.3"` maneja el inventario con las
  acciones del juego (no son teclas simuladas). Con `-cards all|a,b`, `-equip a,b`, `-slots 2`, `-xp <n>` se prepara la partida de la prueba.
- El recorrido completo (nivel del mapa → EXP → mapa): `-overworld <copia zz_> -mute -enter 2 -snap 1,2,...`.
- En una canción: `-song <c> -test -card brown -blast 18` (`-blast`: un ataque mortal en ese segundo).
- `-snap 1,2.5`: capturas en esos segundos en cualquier pantalla. La captura interna pinta opaco lo que es medio transparente encima
  del mapa (el fondo del inventario): para eso, capturar la ventana con PrintWindow.

## Historial

| Fecha | Cambio |
|---|---|
| 14/12/2026 | Cartas, inventario, salas de los interruptores, tutorial, EXP por canción y flechas negras |
| 14/12/2026 | Botón, bloques y sala, con los dibujos del Switch Palace de SMW (la hoja del usuario) |
| 14/12/2026 | Botón y bloques rojos y azules, con el rojo y el azul de los interruptores del mapa. Cartas de póker, elegidas entre ocho maquetas |
| 14/12/2026 | Arreglado: el inventario no se abría con su tecla (se cerraba en el mismo fotograma) |
