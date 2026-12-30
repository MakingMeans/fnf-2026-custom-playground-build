# Las maldiciones de Raymond, los rezos y el hueco de carta

> Estado: hecho, pendiente de la prueba del usuario (**lo de Raymond lo va a revisar él**) · Última revisión: 30/12/2026
> Detalle de sus charlas: `raymond.md` · Cartas: `cards.md` · Tienda: `shops.md`

Desde el cuarto encuentro con Raymond, cada charla de castillo deja una maldición, **siempre** (él, 29/12/2026). Se acumulan. Cada una se quita de dos maneras: **ofreciendo un objeto** en el inventario (uno corriente falla el 20 % de las veces; uno único, nunca) o pagando un rezo a quien sepa quitarla (cada dueño de tienda quita solo las suyas, `shops.md`). El séptimo encuentro es aparte: susto,
pantallazo negro y la carta más usada bajo llave.

## Archivos

| Archivo | Papel |
|---|---|
| `assets/shared/data/descriptions.json` | El nombre y lo que hace cada una (`curses`; `backend/Descriptions`, 28/12/2026). Se editan en `dialogos.bat` |
| `source/backend/Curses.hx` | La lista (`ALL`), las que se llevan (`mine`, `give`, `lift`), la ofrenda (`offer`, `offerings`, `OFFER_WORKS`), la carta más usada (`favorite`, `countCard`), cuál toca (`next`) y las que valen en la canción (`startSong`, `on`) |
| `source/objects/CurseEffects.hx` | Lo que hacen durante la canción el veneno, el tajo, la EXP por fallo y la vuelta de las flechas; la lista de abajo a la derecha y los dibujos (`icon`) |
| `source/backend/RaymondCastles.hx` | Qué encuentro es (`number`), qué maldición deja (`FIRST_CURSE`, `SEVENTH`, `giveCurse`) y las frases que se añaden (`castLines`) |
| `source/states/RaymondState.hx` | El cartel de la maldición (`showCurse`) y el séptimo encuentro (`seventh`) |
| `source/substates/InventorySubState.hx` | La página CURSES y la ofrenda (`openOffer`, `makeOffer`, `afterOffer`) |
| `source/backend/Shops.hx`, `source/states/ShopState.hx` | Quién quita cada una rezando (`heals`) y la opción PRAY |
| `assets/shared/images/raymond/curses.png` | Los nueve dibujos, de 16x16, en el orden de `ALL`. Los redibujó GPT (24/12/2026); los originales, en `tools/remaster/maldiciones/`, y los pone `tools/apply_remaster.py` |

## Datos

- Partida: `curses` (ids), `curseLast` (la última que cayó), `offeringTold` (ya vio la hoja del tutorial con la ofrenda), `cursedCard` (la carta bajo llave; el campo se queda, en `null`, al quitarla: así se sabe que el robo ya pasó, `Curses.everRobbed`), `cardUses` (canciones con cada carta), `raymondCursedAt` (mundo de la última charla que dejó una: no se repite).
- El hueco de carta es el objeto `card_pocket` de la tienda (`Cards.POCKET`), 1000 EXP (600 hasta el 30/12/2026). **No es `card_slot`**, que `Cards.refundSlot` borra al abrir el juego y devuelve.
- Las frases, en `assets/shared/data/raymond/script.json` y en el archivo de cada tienda (`assets/shared/data/gaster_shop/gaster_wN.json`).

## Comportamiento

| Maldición | Qué hace |
|---|---|
| Curse of the Blind | Sin HUD, solo flechas: tampoco la carta, los objetos ni la piedra. Los avisos de ESPACIO se siguen viendo |
| Curse of the Robbed | La carta más usada no se puede poner. En una partida de antes de contarlas, la que lleve puesta |
| Curse of the Sick | Veneno: 0,4 % de la barra por segundo, hasta el 5 %. No mata |
| Curse of the Hasty | Las notas bajan un 15 % más rápido |
| Curse of the Beggar | Los objetos no se usan ni hacen nada |
| Curse of the Injured | El tajo de TR-BK una vez por canción, entre el 30 y el 80 % y en un hueco sin notas: deja la vida al mínimo, sin matar, con 1,5 s de respiro. Donde la vida es un contador propio (Prey, Somari, Hakurei II, SteamUnlocked, Ursed y las de `SongCounter`), le quita la mitad, sin dejarlo a cero (`PlayState.cutCounter`; hasta el 30/12/2026 ahí no hacía nada; falta que él confirme la medida). El menú previo avisa en las misiones de «no bajar de X %» |
| Curse of the Indebted | 10 EXP por fallo (`MISS_PRICE`; eran 5 hasta el 30/12/2026). Nunca baja de cero |
| Curse of the Wicked | A mitad de la canción (35 a 65 %), las flechas pasan de arriba abajo o al revés, con aviso y en un hueco |
| Curse of the Deaf | No se oyen las voces. En las canciones que no las llevan aparte (36 del mapa), la música suena como tras una pared (`CurseEffects.muffle`) |

- **Llegar a Broken Reality con una maldición** (él, 25/12/2026): Raymond ni deja cantar, toma el alma (escena `cursed`). La primera vez, el final secreto `ending5` con sus viñetas y los créditos; después, solo la escena. Se vuelve al mapa, con la maldición puesta.
- Encuentros: del 1 al 3, la charla de siempre; del 4 en adelante, una maldición al azar de las que no se llevan (la primera de la partida es siempre «Blind»); el 7, «Robbed» con su susto. Después del 7, «Robbed» también puede volver a caer.
- El encuentro se cuenta por castillos finales ya hablados, no por el número del mundo.
- **Cae siempre, haya o no una tienda abierta que la quite** (él, 29/12/2026: «las maldiciones ya me las puedo quitar sacrificando ítems desde cualquier lugar»). Hasta entonces solo caían las que quitara una tienda ya abierta, y el robo dependía de la de Infemme. Las ramas (`Curses.next`):
  - Ya lleva la que tocaría: cae otra distinta. Con todas puestas a la vez, no cae ninguna y ella lo dice (`curse_full`).
  - Sin ninguna carta, «Robbed» no entra en el sorteo. En el séptimo, después de su frase (`seventh_none`) vuelve la luz y deja otra (`RaymondState.seventhGift`).
  - **El robo atrasado**: quien pasó el séptimo sin él lo tiene en su siguiente castillo, sin repetir el susto. Quien ya lo tuvo no lo vuelve a tener por esto, aunque se lo quitara.
- Si se llega con alguna maldición encima, Raymond lo comenta.
- **Nunca la misma dos veces seguidas** (26/12/2026; `curseLast` en la partida), salvo que sea la única que falte.
- La maldición cae con la primera frase de `curse_<id>`, sea cual sea: hasta el 29/12/2026 dependía de una marca (`curse`) que una de las tres de Blind no llevaba, y a veces la anunciaba y no caía nada.
- PRAY: 400 EXP cada rezo, una a una y con pregunta. **Quién quita cada una** (decisión del usuario; `Shops.OWNERS`, `heals`): desde el 30/12/2026, Gaster, Blind y Robbed; Infemme, Sick, Hasty e Injured; Tetoling, Beggar y Deaf; Spongephanes, Wicked e Indebted. La opción no sale hasta la primera maldición. Todos menos Gaster piden ganarse su ayuda antes (duelo o quiz).
- **La ofrenda** (decisión del usuario, 26/12/2026; `Curses.offer`). En la página CURSES del inventario, elegir una maldición abre la lista de lo que se puede ofrecer:
  - **Todos los objetos** (él, 28/12/2026; antes, los únicos no salían). Los únicos (`unique`) van con marco azul y «ONE OF A KIND», y su pregunta avisa en azul de que no vuelven. Los que están en uso, también, con el aviso «You're using it right now.».
  - **El objeto se pierde siempre.** **Lo que acierta depende de su rango** (él, 30/12/2026; `OFFER_WORKS`): común 50 %, raro 70 %, épico 85 % y legendario siempre. Si falla, la maldición se queda y se puede ofrecer otro, las veces que haga falta. Los únicos que no son legendarios también pueden fallar, y se pierden. Los números son míos, a falta de su sí (`docs/DECISIONES_30-12.html`, pregunta 10). Hasta entonces fallaba el 20 % de los corrientes y ningún único.
  - Pregunta YES/NO con el corazón en NO. El resultado se decide y se guarda antes de la animación: cerrar el juego no da otra oportunidad.
  - Sirve contra cualquiera, también con la del mendigo puesta (ofrecer no es usar). Sin objetos, lo dice y manda a las tiendas.
  - Antes (25/12/2026) se iban solas al ganar tres canciones: quitado, por decisión suya. La pantalla de la EXP ya no habla de maldiciones.
- **Dónde se le explica al jugador**: el cartel de Raymond al caer («Offer it an item to lift it.»), la hoja del tutorial del mapa (sale con la primera maldición, y una vez más a quien ya la hubiera visto sin la ofrenda), el pie de
  la página CURSES y la propia pregunta, con los dos porcentajes.
- **Con el Rosary en uso no hacen nada** (él, 29/12/2026; `Curses.quiet`, `works`): ninguna, tampoco la del mendigo ni la del robo. Siguen encima y vuelven cuando se gasta. Como con la del mendigo no se podía usar nada, el Rosary es el único objeto que deja poner.
- Valen en las canciones jugadas desde el mapa. Ni Freeplay, ni danmaku, ni las canciones de la historia de Raymond.
- El inventario tiene la página CURSES, y el menú previo a la canción enseña las que se llevan. Al pie dice quién la quita solo si ya se le conoce (`Shops.liftHint`): sin conocerlo, «Someone out there can lift it.»;
  sin haberse ganado su ayuda, «<nombre> could lift it. Not for a stranger.».
- Quien ya llevaba una carta puesta antes del 24/12/2026 tiene el hueco abierto (`Cards.refundSlot`).
- Hasta comprar el hueco, las cartas se consiguen igual pero no se pueden poner: el inventario lo enseña con un candado.
- El tajo y la vuelta de las flechas esperan si hay un alma o una hoja de dibujo en pantalla (`PlayState.phase`).
- **Con la jeringa de Return by Death o un punto de control** (25/12/2026): el tajo que ya cayó no vuelve a caer, las flechas se giran a la misma hora que antes (o empiezan giradas si ya lo estaban) y los fallos
  rebobinados no se cobran (`RewindSubState.curse`). La carta más usada se cuenta al ganar una canción del mapa o un duelo (`Curses.songWon`).
- Curse of the Wicked: la vuelta la da `objects/ArrowTurn` desde `PlayState.draw` (la misma pieza que los pisotones de Demise; con los dos a la vez, uno deshace el otro: `PlayState.arrowTurn`, que es lo que hay que mirar para saber de qué lado están). Lo que se mueve igual que las flechas sin ser de su grupo (las notas de ESPACIO) va en `PlayState.mirrored`; lo que no cambia de lado, en `stays`.
- Al girarse las flechas, las barras de los contadores (`RageBar`) se quedan donde están: van en un lateral y por piezas (`PlayState.stays`).
- Curse of the Deaf también calla las voces aparte de Pico (The Uprising) y Papyrus (Avulsion).

## Invariantes (no romper)

- Los nombres siguen la forma «Curse of the» y una persona (decisión del usuario).
- El tajo **no mata** y el veneno tampoco (decisión suya). Donde se muere por encima de cero, manda `PlayState.lifeFloor`; donde la vida es un contador propio, `PlayState.ownLife` los apaga.
- Quien esconda o pinte su propio HUD mira `Curses.hudHidden()`, no la opción a secas.

## Cómo se prueba

`-curse <id,id>` y `-curseat <segundo>` en una canción; `-cursed <id,id>`, `-no-slot` y `-inventory curse:<n>[:offer|ask|do|after]` en los menús, con `-offer yes|no` para decidir cómo sale; `-shop-pray [fila]` en la tienda; `-raymond castle` con
`-raymond-chats <n>` (charlas ya hechas) y `-cast <id>` (la que cae). Todo sobre la partida en memoria de las pruebas (`-mute`).
A mano y con sonido, `tools/bat/raymond-escenas.bat`: `m1` a `m9`, `j1` a `j9`, `inv`, `pre` y `rezar`.

## Historial

| Fecha | Cambio |
|---|---|
| 30/12/2026 | Robbed la quita Gaster e Indebted, Spongephanes; Indebted cobra 10 EXP por fallo; con el Rosary en uso no hacen nada; el hueco de carta, a 1000 EXP |
| 29/12/2026 | Una maldición en cada castillo desde el cuarto y el robo en el séptimo, siempre, sin mirar las tiendas; el robo atrasado, en el siguiente; arreglada la que se anunciaba y no caía |
| 28/12/2026 | Se pueden ofrecer los objetos únicos, que no fallan nunca; con los corrientes, el fallo sube del 15 al 20 % |
| 30/12/2026 | La ofrenda acierta según el rango del objeto; entrar maldito en Unbeatable acaba como en Broken Reality |
| 26/12/2026 | Se quitan ofreciendo un objeto corriente, con un 15 % de fallo; ya no por ganar tres canciones |
| 25/12/2026 | Se van también al ganar tres canciones con ellas encima |
| 25/12/2026 | Con «Deaf», las canciones sin voces aparte ya suenan apagadas: el filtro iba a un sonido que no era el que se oye |
| 24/12/2026 | Repartidas entre las cuatro tiendas; con la maldición del sordo no se oyen los latidos del alma en el game over |
| 24/12/2026 | Hecho: nueve maldiciones, rezos, séptimo encuentro y hueco de carta comprado |
