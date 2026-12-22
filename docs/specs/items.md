# Objetos del inventario

> Estado: hecho, pendiente de la prueba del usuario · Última revisión: 20/12/2026
> Diseño aprobado: `docs/PLAN_W1.md` (maquetas 12 a 15, locales); los doce genéricos, `docs/PLAN_SIGUIENTE.md` (lista del usuario, 20/12/2026);
> los catorce de Super Mario World, maqueta 05e (`.claude/maquetas-plan-siguiente/`, local), aprobada el 20/12/2026

Objetos de un solo uso al estilo de Undertale: caben ocho, se usan **antes** de una canción y duran hasta que se gana una. Puede haber **tres en uso a la
vez**, también iguales; las cartas van aparte (`cards.md`). Solo valen en las canciones que se abren desde el mapa: ni en Freeplay ni en el danmaku.

| Objeto | Qué hace | De dónde sale | Se vende por |
|---|---|---|---|
| **1-Up** (`one_up`; el hongo de SMW en verde, desde el 20/12/2026) | Al ir a perder, sigue con media vida y 2 s sin poder perderla. Una vez | Tienda de Gaster, 450 EXP | 75 |
| **Sunky's Cereal** (`sunky_cereal`) | Cura el 2 % de la vida cada segundo | Todas las estrellas de Chocolate Milk (W1). Único | 540 |
| **Tarnished Oil** (`tarnished_oil`) | Cada nota cura un 35 % más | Todas las estrellas de Red Terror (W1). Único | 390 |
| **Paracetamol** (`paracetamol`) | Una vez: cuando la vida baja al 20 % o menos, sube al 60 % (`itemsHealth`, antes que el Starman; solo donde la vida es la barra) | Todas las estrellas de Paracetamol (W2, castillo). Único | 516 (el doble de su EXP, 258; antes 442 con la dificultad 3) |
| **Butcher's Knife** (`butcher_knife`; el cuchillo de pixel art 16x16 de `art/items/butcher_knife.png`, 21/12/2026) | Cada 10 fallos de la canción (los que borra la goma también cuentan), la vida se rellena hasta la mitad de la barra si estaba por debajo (`PlayState.itemsKnife`: `health = max(health, 1.0)`; suena el `extend` y el objeto salta en el HUD). Con dos puestos no se suman | Todas las estrellas de Butcher Vanity (W3, `w3-7`: ganarla y el combo completo). Único | 326 (el doble de su EXP, 163) |
| **Safety Goggles** (`safety_goggles`; gafas de laboratorio) | Los BAD y los SHIT cuentan como GOOD: calificación, puntos y precisión (`popUpScore`). Para las misiones de precisión | Sin colocar desde el 21/12/2026 (antes, todas las estrellas de Butcher Vanity, W3): se guarda para otra ocasión; sigue en `Items` y en la tienda | 420 |

Los dibujos (`tools/build_items.py`, 20/12/2026): al estilo de Super Mario World (maqueta 05d), 16x16 con la paleta de SMW; las monedas, la Star Shard,
las alas del Skip Ticket y el 1-Up salen de las hojas de SMW (`art/overworld_source/sprites/smw_objects/`).

**Genéricos** (20/12/2026, lista del usuario): los vende Gaster y no son únicos.

| Objeto | Qué hace | Precio | Se vende por |
|---|---|---|---|
| **Green Tea** / **Hot Tea** | Cada nota cura un 10 % / 25 % más (se multiplica con el aceite y entre ellos) | 300 / 600 | 50 / 100 |
| **Plaster** / **Iron Plate** | Lo que quita un fallo baja un 10 % / 25 % | 300 / 600 | 50 / 100 |
| **Lucky Penny** / **Gold Coin** | Un 10 % / 25 % más de EXP al ganar | 250 / 500 | 41 / 83 |
| **Pocket Watch** | En los últimos 20 s de la canción suena un tic cada segundo, bajito (`danmaku/timeout` al 40 %) | 100 | 16 |
| **Eraser** | Los 10 primeros fallos no quitan vida, puntos ni combo (sí cuentan como fallos). Vale también para pulsar sin nota; no para el daño propio de un escenario | 400 | 66 |
| **Energy Drink** | Empieza la canción con la vida llena (donde la vida es propia, no hace nada) | 350 | 58 |
| **Two-Faced Coin** | Al ganar, cara: el doble de EXP (suena el `extend`); cruz: nada de EXP (suena `overworld/wrong`) | 300 | 50 |
| **Skip Ticket** | Se usa **en el mapa**, parado en un nivel cerrado del todo: se abre el camino de delante como si se hubiera superado, y el nivel sigue sin superar (`#skip`). No vale en castillos ni interruptores | 1500 | 250 |

La **Star Shard** (2000 EXP) también se compra a Gaster pero no va al inventario: da 1 de star power (`OverworldData.addStarShard`).

**De Super Mario World** (20/12/2026, maqueta 05e; los P-Switch, con la opción B y la EXP que pidió el usuario): los vende Gaster y no son únicos. Su
dibujo es el sprite de SMW tal cual (`art/overworld_source/sprites/smw_objects/`).

| Objeto | Qué hace | Precio | Se vende por |
|---|---|---|---|
| **Super Mushroom** | Escudo: el primer 25 % de la barra que se perdería lo pierde él (fallos, drenajes, ataques). Se ve en gris encima del trozo de barra que protege; al romperse suena `danmaku/damage` | 400 | 66 |
| **Fire Flower** | Los SICK! curan el doble (dos flores, el cuádruple) | 350 | 58 |
| **Cape Feather** | Soltar antes una nota larga con la cabeza tocada no es fallo y el resto de la nota cura igual | 300 | 50 |
| **Starman** | Al bajar al 15 % de vida o menos, 8 s sin perder vida; el icono de BF cambia de color y el objeto parpadea. Una vez por canción (cada uno) | 500 | 83 |
| **P-Switch** | Tras el primer fallo de la canción, durante 10 s cada nota tocada da 3 EXP | 250 | 41 |
| **Note Block** | Los fallos no rompen el combo (siguen contando como fallos y en la precisión) | 250 | 41 |
| **Yoshi Egg** | No se gasta al ganar: cuenta las canciones ganadas con él en uso y a la tercera se abre; en su hueco queda un 1-Up (sin usar) y el mapa lo dice | 300 | 50 |
| **? Block** | Se abre en el inventario (sin ponerlo en uso, aunque haya tres): en su hueco queda un genérico al azar de los once (no la Star Shard) | 200 | 33 |
| **Red Berry** | Cada 10 notas seguidas curan un 3 % | 120 | 20 |
| **Pink Berry** | Al ganar, 1 EXP por cada 20 notas del mejor combo | 120 | 20 |
| **Green Berry** | Al ganar, 20 EXP | 150 | 25 |
| **Skull** | Los fallos quitan el doble y la EXP de la canción se dobla. Va por `healthLoss`, así que dobla también el daño de los escenarios, menos el drenaje del final de Avulsion (`Items.skullDamage()`: con ella no se podía ganar) | 300 | 50 |
| **Gray P-Switch** | Al ganar, 5 EXP por cada SICK! de los últimos 30 s | 500 | 83 |
| **P-Balloon** | Se usa **en el mapa**: se abre la lista de niveles (`level-list.md`) para elegir un nodo abierto de cualquier mundo ya visitado; BF sale volando (como por una estrella) y baja en él, sin entrar. Se gasta al elegir; volviendo atrás sin elegir, se queda | 300 | 50 |

- La EXP fija (P-Switch, Gray P-Switch, bayas rosa y verde, `Items.bonusXP`) se suma aparte: las monedas, la calavera y la de dos caras no la tocan.
- Los que curan o protegen la barra (Super Mushroom, Starman, Fire Flower, Red Berry) no hacen nada en las canciones con vida propia (`itemHealRate` = 0).
- La **llave** de Bad Day (`stages/SuperBad`) es la de SMW (`images/items/key.png`) y la **nota** con un código, el bloque de mensaje de SMW.
Un objeto **único** sale una vez en la partida: su nodo no lo repite aunque se gaste, se tire, se venda o se reinicie el mundo.

## Archivos

| Archivo | Papel |
|---|---|
| `source/backend/Items.hx` | La lista (`ALL`), el inventario (`bag`, `give`, `use`, `remove`), el objeto de cada nodo y los de la canción (`startSong`, `spendLife`, `songWon`) |
| `source/backend/ItemLife.hx` | Los que curan en las canciones con vida propia contada en enteros |
| `source/states/PlayState.hx` | `updateItems` (cereal, reloj, Starman, P-Switch y la barra del Super Mushroom), `healthGain`/`healthLoss` (aceite, tés, tirita, placa y calavera), la goma y el Note Block en `noteMissCommon`, la pluma en `noteMiss`, la bebida en `startCountdown`, `itemSavesLife` (1-Up), `itemsHealth` (Super Mushroom y Starman, desde `set_health`), `itemsNoteHit` (bayas y P-Switch) y `flowerHeal` |
| `source/states/OverworldState.hx` | La EXP con las monedas (`Items.expMultiplier`) y la fija (`Items.bonusXP`), el Skip Ticket (`skipProblem`, `useSkipTicket`), el P-Balloon (`chooseBalloonTarget`, `useBalloon`) y el aviso del Yoshi Egg (`checkNodeItem`) |
| `source/substates/InventorySubState.hx` | Inventario: páginas ITEMS y CARDS, usar y tirar |
| `source/substates/ItemGetSubState.hx` | El cuadro que sale en el mapa al conseguir uno y, con la bolsa llena, la cuadrícula para elegir cuál tirar (`Items.swapFromNode`) |
| `source/objects/CardHud.hx` | En la canción, los que están en uso, abajo a la izquierda junto a las cartas |
| `assets/shared/images/items/` | `items`, `stars`, `lock`, `arrow`, `chevron` y `secret_path`; los dibuja `tools/build_items.py` |

## Datos

- Partida: `items` (`[{id, on}]`, `on` = en uso; el Yoshi Egg lleva `wins`) e `itemsGiven` (`"mundo::nodo"` que ya dieron el suyo).
- Nodo: campo `item`. Lo da con **todas** sus estrellas (`overworld-data.md`).

**Un objeto nuevo**: su ficha en `Items.ALL`, su dibujo de 16x16 en `tools/build_items.py` y lo que haga en `PlayState`. Si lo vende Gaster, en `STOCK` de
`tools/ports/gaster_shop.py`.

## Comportamiento

- **Usar** pregunta (el corazón empieza en YES). Uno en uso no se puede guardar otra vez: solo tirar. Con tres en uso avisa y no hace nada.
- **Tirar** pregunta con el corazón en NO, esté en uso o no.
- **Premio con la bolsa llena** (21/12/2026, respuesta del usuario; `ItemGetSubState`): al volver de ganar un nivel cuyo objeto no cabe, sale «YOUR POCKETS ARE FULL!» con una cuadrícula
  de los ocho objetos de la bolsa (los que están en uso llevan «IN USE») y, al final de la fila de arriba, el premio («PRIZE»). Se elige uno con el corazón y ENTER pregunta
  «Drop X and take the Y?»: **YES, DROP IT** tira el objeto y da el premio (`Items.swapFromNode`, que apunta el nodo como dado), **NO, LEAVE THE PRIZE** vuelve a la cuadrícula
  (empieza en NO: lo tirado no vuelve). Elegir el premio o volver lo deja esperando en el nodo, como antes (se da al pisarlo con sitio). Las cartas y los objetos
  ya puestos en el equipo no son de la bolsa: no salen. Solo sale al volver de ganar el nivel (`wonStars`); pisándolo después con la bolsa llena no pregunta.
- **Al ganar** una canción se gastan los que estaban en uso, menos los 1-Up que no hayan hecho falta, que siguen en uso. **Al perder** no se gasta nada.
- Al sacar la última estrella de un nodo con objeto, al volver al mapa sale el cuadro. Si el inventario está lleno, el cuadro lo dice una vez y el objeto
  espera: se da al pisar el nodo con sitio. Si esa victoria abre un camino nuevo, el cuadro sale antes de que BF se vaya andando por él (`walkAfterPrize`).
- El 1-Up no salva si se pulsa RESET ni hace nada en modo práctica. Si se lleva la carta café, actúa ella antes y el 1-Up se guarda. Suena el `extend` de
  Touhou 11.
- El cereal y el aceite iguales se suman; los 1-Up salvan de uno en uno.

### En las canciones con vida propia

| Canción | Su vida | 1-Up | Sunky's Cereal | Tarnished Oil |
|---|---|---|---|---|
| SteamUnlocked | 5 corazones; las notas curan | 2,5 corazones | 1 corazón cada 10 s | Cada nota cura más |
| Ursed | 3 corazones; no se cura | 1,5 corazones | Medio cada 28 s | Medio cada 110 aciertos |
| Hakurei II | 7 estrellas | 5 estrellas | 1 cada 69 s | 1 cada 535 aciertos |
| Godspeed | Barra que solo baja | La mitad | 0,27 % por segundo | 1 % cada 24 aciertos |
| Prey, Mario Sing and Game Rythm 9 | Anillos | 10 anillos | 1 cada 5 s | Un 35 % más por nota |

- Los ataques que matan de un golpe también los para el 1-Up. Los sostenidos no cuentan como aciertos para el aceite «cada N».
- Donde la vida no puede subir (Akage, de 60 a 70 s), el cereal se para.
- En un escenario nuevo con vida propia: `play.itemHealRate = 0`, un `ItemLife` con cada cuánto cura allí y `play.itemRevive` con lo que devuelve el 1-Up.

## Invariantes (no romper)

- **Tres en uso como mucho** y las cartas no cuentan (decisión del usuario, 19/12/2026).
- El Freeplay no cambia: sin objetos, cartas ni EXP.
- Un único que se vende o se tira no vuelve: siempre se pregunta antes.

## Cómo se prueba

- `-items one_up,sunky_cereal+on` (la partida de la prueba empieza con ellos; `+on`, en uso), `-overworld world1 -shot -itemfull super_mushroom -items <ocho objetos>` (a los 1,5 s, el cuadro de la bolsa llena; con `-press "ow_right@3"`... se mueve), `-overworld world1 -shot -inventory 0`.
- En una canción: `-item one_up,tarnished_oil` (como si estuvieran en uso; no toca la partida). Con `-test -lifelog`, la vida, los fallos y el combo de
  cada segundo y la EXP fija; `-missevery <n>` hace que el bot falle una de cada n notas y `-letgo`, que suelte las largas a la mitad.

## Historial

| Fecha | Cambio |
|---|---|
| 21/12/2026 | Butcher's Knife, el objeto único de Butcher Vanity (`w3-7`); el dibujo se guarda en `art/items/` y `build_items.py` lo mete en el atlas |
| 21/12/2026 | Premio con la bolsa llena: cuadrícula para elegir cuál tirar, con confirmación; `Items.freeSlots` y `swapFromNode` |
| 21/12/2026 | Las Safety Goggles salen del nodo de Butcher Vanity (`w3-7`), que pasa a tener la misión de combo completo (`pre-song-menu.md`); el objeto sigue existiendo |
| 21/12/2026 | Paracetamol, el único de W2 (efecto mío, por confirmar). Safety Goggles, el único de W3 (también mío). El premio sale antes del paseo automático al nivel siguiente (si no, BF se iba sin él) La Skull ya no dobla el drenaje del final de Avulsion. |
| 20/12/2026 | Catorce objetos de Super Mario World (maqueta 05e) y la llave y la nota con los sprites de SMW |
| 20/12/2026 | Doce objetos genéricos (once en el inventario y la Star Shard), en la tienda de Gaster. HELP, tercera página del inventario |
| 19/12/2026 | Hecho: tres objetos, inventario con dos páginas, objetos en canciones con vida propia |
