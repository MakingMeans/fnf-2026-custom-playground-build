# Objetos del inventario

> Estado: hecho, pendiente de la prueba del usuario · Última revisión: 30/12/2026
> Diseño aprobado: `docs/PLAN_W1.md` (maquetas 12 a 15, locales); los doce genéricos, `docs/PLAN_SIGUIENTE.md` (lista del usuario, 20/12/2026);
> los catorce de Super Mario World, maqueta 05e (`.claude/maquetas-plan-siguiente/`, local), aprobada el 20/12/2026

Objetos de un solo uso al estilo de Undertale: caben ocho, se usan **antes** de una canción y duran hasta que se gana una. Puede haber **tres en uso a la
vez**, también iguales; las cartas van aparte (`cards.md`). Solo valen en las canciones que se abren desde el mapa: ni en Freeplay ni en el danmaku (los efectos de dos key items, sí: «Key items»).

**Rangos** (él, 29/12/2026; `backend/Ranks`, `rank` en `Items.TABLE`, nombres en `game_lines.json`, `item_ranks`): COMMON gris, RARE azul, EPIC morado y LEGENDARY dorado. Se ven en el inventario (la palabra sobre el dibujo y una raya
de su color junto a cada nombre), en las cuatro tiendas, en el cuadro de lo que se consigue y en la guía de Raymond. Un ? Block da más a menudo lo común (`BLOCK_WEIGHTS`: 6, 3, 1 y 0,5).

| Rango | Objetos |
|---|---|
| COMMON | Green Tea, Plaster, Lucky Penny, Pocket Watch, Energy Drink, Two-Faced Coin, Fire Flower, Cape Feather, Note Block, Red Berry, Skull, P-Balloon, Old Twitter, Pet Rock, Catnip, Lemon |
| RARE | 1-Up, Sunky's Cereal, Ham Sandwich, Stale Popcorn, Glow Stick, Papyrus' Spaghetti, Cirno's 9, Leek, Cat Ears, Wind-up Key, Ice Flower, Hot Tea, Iron Plate, Gold Coin, Eraser, Super Mushroom, Starman, P-Switch, Gray P-Switch, Yoshi Egg, ? Block, Green Berry |
| EPIC | Tarnished Oil, Paracetamol, Tsundere Cupcake, Butcher's Knife, Bible, Rosary, Old Ring, Task Manager, Cold Lasagna, Dark Emerald, Security Badge, Real Like, Moon Dial, Skip Ticket, Pink Berry, Steam Sale, Star Shard, Spell Bookmark |
| LEGENDARY | Return by Death Syringe, R Key, Diplopia, Plan C, Heart Locket, Garfield's Plush, Yin-Yang Orb, Love Letter |

Shutdown Note, el objeto glitcheado, el TASK KILLER, los trajes y el hueco de carta no llevan rango.

**Los que prestan una carta** (él, 29/12/2026; `Items.LENDS`): hacen lo bueno de esa carta, sin su pega y sin ensuciar las estrellas, se lleve la que se lleve. Butcher's Knife, verde y amarilla; Ham Sandwich, roja; Papyrus' Spaghetti, azul;
Ice Flower, naranja; Security Badge, morada; Wind-up Key, amarilla. En el código, `Cards.on(id)` es la parte buena (llevada o prestada) y `Cards.pays(id)`, la pega. Donde esa carta no hace nada (`assets/shared/data/card_songs.json`, que saca
`python tools/card_use.py --json`), el menú previo pone el objeto en gris con «No effect here».

| Objeto | Qué hace | De dónde sale | Se vende por |
|---|---|---|---|
| **1-Up** (`one_up`; el hongo de SMW en verde, desde el 20/12/2026) | Al ir a perder, sigue con media vida y 2 s sin poder perderla. Una vez | Las cuatro tiendas, 500 EXP (30 de star power). El primero lo regala Poems n' Thorns (W1, desde el 25/12/2026), para llegar con ayuda a Ursed; Ochame Kinou (hasta el 30/12, World Is Mine) da un Super Mushroom (él, 26/12/2026) | 83 |
| **Sunky's Cereal** (`sunky_cereal`) | Cura el 2 % de la vida cada segundo | Todas las estrellas de Chocolate Milk (W1). Único | 540 |
| **Tarnished Oil** (`tarnished_oil`) | Cada nota cura un 35 % más y hay un 10 % más de margen para acertarla (`Items.hitWindow`; él, 29/12/2026) | Todas las estrellas de Red Terror (W1). Único | 390 |
| **Paracetamol** (`paracetamol`) | Una vez: cuando la vida baja al 20 % o menos, sube al 60 % (`itemsHealth`, antes que el Starman; solo donde la vida es la barra) | Todas las estrellas de Paracetamol (W2, castillo). Único | 516 (el doble de su EXP, 258; antes 442 con la dificultad 3) |
| **Butcher's Knife** (`butcher_knife`; `art/items/butcher_knife.png`) | Las cartas verde y amarilla a la vez, sin sus pegas (él, 29/12/2026: cambio completo; antes rellenaba la vida cada 10 fallos) | Todas las estrellas de Butcher Vanity (W3, `w3-7`). Único | 326 |

**Especiales de W4 en adelante** (23/12/2026, elegidos con el usuario; `docs/PLAN_W4_EN_ADELANTE.md`, sección 6). Los veintitrés, programados y colocados (los de W10 a W3X, el 24/12). Son únicos y se venden por el doble de la EXP de su nodo. Lo que hacen en la
canción está en `source/objects/SpecialItems.hx`; la Return by Death Syringe, en `source/substates/RewindSubState.hx`.

| Objeto | Qué hace | De dónde sale | Se vende por |
|---|---|---|---|
| **Ham Sandwich** (`ham_sandwich`) | Lo bueno de la carta roja (él, 30/12/2026; antes curaba por debajo de media barra) | W1X, Su Vecindad | 370 |
| **Bible** (`bible`) | Las cartas puestas no cobran nada (`Cards`: ninguna de sus pegas); lo que esquiva la café sigue contando para las misiones | **W4, Crucify (Yuri Mix)** | 348 |
| **Rosary** (`rosary`) | El rival no puede bajarte del 40 % (`rosaryStops`); los fallos sí. Además, mientras esté en uso **las maldiciones que se lleven no hacen nada** (`Curses.quiet`; él, 29/12/2026): siguen ahí cuando se gasta. Se puede poner aunque se lleve la del mendigo, y con él puesto la carta robada se puede llevar | **W4, Gospel** | 308 |
| **Old Ring** (`old_ring`) | Cada 41 notas, un anillo (3 como mucho; eran 50); cada uno se come un fallo, que tampoco cuenta para las estrellas (él, 27/12/2026) | **W5, MARIO SING AND GAME RYTHM 9** | 350 |
| **Task Manager** (`task_manager`) | Los 5 primeros ataques de ESPACIO se esquivan solos (eran 3; limpio para las estrellas desde el 27/12/2026, como la carta café). En el final de Avulsion no hace nada: no es un ataque, es un drenaje | **W5, Split Dance** | 352 |
| **Tsundere Cupcake** (`tsundere_cupcake`) | Los BAD y los SHIT cuentan como GOOD. Son las Safety Goggles de antes, con otro nombre y dibujo | **W6, Beathoven (Natsuki Mix)** | 218 |
| **Cold Lasagna** (`cold_lasagna`) | La vida puede pasar del 100 %: hasta un 25 % de reserva, en naranja (`healthExtra`) | **W6, Mondaylovania** | 328 |
| **Dark Emerald** (`dark_emerald`) | Al llegar a 200 de combo, la precisión de la canción sube un 5 % (`EMERALD_ACCURACY`), y vale para las estrellas (él, 29/12/2026: cambio completo) | **W7, Chaos** | 426 |
| **Security Badge** (`security_badge`) | Lo bueno de la carta morada, sin nada de lo malo (él, 29/12/2026: cambio completo) | **W7, Midnight** | 442 |
| **Stale Popcorn** (`stale_popcorn`) | Acabar con el 90 % de vida o más da un 50 % más de EXP (`Items.endHealth`) | **W8, Pop-a-Corn** | 446 |
| **Glow Stick** (`glow_stick`) | Cuanto más combo, más cura cada nota: hasta un 50 % más con 200 | **W9, Fantasy Girl 01** | 354 |
| **Real Like** (`real_like`) | Dos cosas, una vez cada una: el primer golpe que quitaría más del 20 % de la barra no quita nada y el primer ataque que mata de un golpe no hace nada (él, 29/12/2026). Los contadores que se llenan no son un golpe | W10, Miles de Likes | 672 |
| **Papyrus' Spaghetti** (`papyrus_spaghetti`) | Lo bueno de la carta azul (él, 30/12/2026; antes curaba mientras cantaba el rival) | W11, Kinemorto | 386 |
| **Cirno's 9** (`cirno_9`) | Las 9 primeras notas malas que toques no hacen nada, y cada una suma un 0,1 % a la precisión (él, 29/12/2026; con la carta roja puesta, también) | W11, Perfect Math | 188 |
| **Moon Dial** (`moon_dial`) | Las ventanas de acierto son un 20 % más anchas | W12, Lunadial | 456 |
| **Pet Rock** (`pet_rock`) | Nada: se queda en el HUD mirándote (a la izquierda, encima de los objetos) | W2X, Choma (Crossed Out hasta el 29/12/2026) | 1788 |
| **Leek** (`leek`) | Las notas largas curan el doble. Donde nada cura, tus notas curan una cuarta parte de lo normal (él, 29/12/2026; se suma a la Ice Flower) | W2X, Ievan Polkka | 616 |
| **Catnip** (`catnip`) | Nada: un gato da vueltas en el HUD al ritmo de la canción (`items/catnip_cat`), en el mismo sitio que la piedra | WL, OEEA | 320 |
| **Wind-up Key** (`wind_up_key`) | Lo bueno de la carta amarilla (él, 30/12/2026), y el contador propio de la canción (batería, termómetro, rumores, mecha, ego, aplausos, calor, miedo, cartuchos o HP) empieza con un 25 % a favor (`Items.windReserve`): esa reserva se gasta antes. En Power Hour, el sueño tarda un 25 % más | W13, Lore | 470 |
| **Ice Flower** (`ice_flower`) | Lo bueno de la carta naranja (él, 30/12/2026), y donde nada cura (`noHealing`, y el final de Akage), tus notas curan la mitad de lo normal | W13, Thermal Shock | 650 |
| **Return by Death Syringe** (`return_by_death`) | Al ir a perder (después de los 1-Up), la canción **vuelve 15 s atrás**, con la vida, los puntos, los fallos y el combo de entonces y 2,5 s de protección. Una vez. Los objetos que ya se habían gastado siguen gastados y en gris | W14, Termination | 884 |
| **Lemon** (`lemon`) | Solo adorno: un limón a la izquierda del HUD que, al hacerle clic, suena como la nariz de Freddy (`ourple/bBoop`; él, 29/12/2026: cambio completo; antes tachaba respuestas de Mesmerizer) | W14, Mesmerizer | 436 |
| **Cat Ears** (`cat_ears`) | Los avisos de los ataques de ESPACIO salen medio segundo antes (`PlayState.warnAhead()`; canción a canción, en «Cat Ears», abajo) y hay una vez y media más de margen para pulsar (`EARS_MARGIN`; él, 29/12/2026) | W3X, Mew 4 Mew | 630 |

**Cat Ears, canción a canción** (23/12/2026). Se adelanta **el primer aviso** de cada ataque; los que marcan el compás (el «1, 2, 3» de las sierras, el amarillo y
el verde del semáforo) se quedan en su sitio, porque son los que dicen cuándo pulsar. El momento de esquivar no cambia nunca.

| Canción | Qué sale medio segundo antes |
|---|---|
| Atrocity, Paranoia (`SpaceAttacks`), Let There Be Light (`RayAttacks`) | El aviso del hueso, del caparazón y del rayo |
| Termination | La primera alarma de cada sierra (nunca pegada a la sierra de antes) |
| Perseverance | El cartel de ESPACIO del Blaster, con el aviso suave (200,9 s en vez de 201,4) |
| Trick or Trouble | La luz roja del semáforo |
| Broken Reality | La barra de ataque y su sonido |
| Machine Love | El captcha: hay 4,5 s para marcarlo |
| Prey | Al revés: los peligros salen al azar, así que el aviso sale cuando siempre y **el peligro llega** medio segundo después. La abeja suelta su «!» antes de bajar |
| Last Course | Un aviso suave (`qt/alert`) medio segundo antes de los tres de la lengua |
| Chaos | El cartel de ESPACIO del láser, medio segundo más sobre los dos pulsos que ya sale antes, con el aviso suave; pulsarlo entonces protege todo ese rato |
| Monitoring, Barnacles | Los ojos se abren medio segundo antes de que cuente |
| Power Hour | Un aviso suave medio segundo antes de cada sueño |
| Violent, Vivacious, Execution Clap, Fantasy Girl 01, Avulsion | Ahí el aviso es la propia nota (o el machaqueo): suena un aviso suave (`qt/alert`, `PlayState.earsCue()`) medio segundo antes de la primera de cada tanda (hueco de más de 1,1 s) |

**Donde la vida es del escenario** (revisión del 26/12/2026, canción a canción): lo que quita o da vida pasa por las mismas puertas que la barra normal (`PlayState.shielded`, `noteHeal`, `smoothHealth`, `stageMiss`, `loseNow`), así que los
objetos que protegen o curan valen también en So Sorry, Shotgun Shell, Last Course, DDTO, Vamp y demás; las notas de ESPACIO cuentan para ellos; la goma y el anillo cubren las naranjas de Gorefield que se escapan, aunque no cuenten como fallo (`spareMiss`); y la Syringe devuelve los contadores propios (anillos, vidas, corazones) además de la
barra. Excepciones: las bombas de Hakurei, Tetoris y el tope de Termination. La Wind-up Key no hace nada en Tetoris, Abandoned, Rot for Clout, Fatality, Ursed, Somari, Prey, SteamUnlocked ni Hakurei II. En esas, y en todas las que no tienen contador, el
menú previo la pone en gris con **«No effect here»** encima (él, 26/12/2026; `Items.idle`, y al dar un contador a otra canción, apuntarla en `WIND_SONGS`).

Los dibujos (`tools/build_items.py`, 20/12/2026): al estilo de Super Mario World (maqueta 05d), 16x16 con la paleta de SMW; las monedas, la Star Shard,
las alas del Skip Ticket y el 1-Up salen de las hojas de SMW (`art/overworld_source/sprites/smw_objects/`).

**Genéricos** (20/12/2026, lista del usuario): los venden las tiendas (`shops.md`) y no son únicos.

| Objeto | Qué hace | Precio | Se vende por |
|---|---|---|---|
| **Green Tea** / **Hot Tea** | Cada nota cura un 10 % / 25 % más (se multiplica con el aceite y entre ellos) | 300 / 600 | 50 / 100 |
| **Plaster** / **Iron Plate** | Lo que quita un fallo baja un 10 % / 25 % | 300 / 600 | 50 / 100 |
| **Lucky Penny** / **Gold Coin** | Un 10 % / 25 % más de EXP al ganar | 175 / 285 | 29 / 47 |
| **Pocket Watch** | En los últimos 20 s de la canción suena un tic cada segundo, bajito (`danmaku/timeout` al 40 %) | 100 | 16 |
| **Eraser** | Los 10 primeros fallos no quitan vida, puntos ni combo, y **no cuentan para las estrellas** (`fc`, `misses`, `sloppy`, `nohit`; él, 27/12/2026; `PlayState.forgivenMisses`, `starMisses`). Con varias puestas, para la estrella solo vale la primera (10 fallos). El contador de la pantalla los sigue enseñando. Vale también para pulsar sin nota y para las notas de ESPACIO (`PlayState.stageMiss`) y, desde el 26/12/2026, para los fallos que cuenta un escenario por su cuenta (`missSpared`: Fatality, Dictator, Suffering Siblings, Ursed, Somari, Prey...); no para los ataques que se esquivan | 400 | 66 |
| **Energy Drink** | Empieza la canción con la vida llena (donde la vida es propia, no hace nada). Con la Love Letter ya reconocida, el inventario avisa de que sobra | 280 | 46 |
| **Two-Faced Coin** | Al ganar, cara: el doble de EXP (suena el `extend`); cruz: nada de EXP (suena `overworld/wrong`) | 200 | 33 |
| **Skip Ticket** | Se usa **en el mapa**, parado en un nivel cerrado del todo: se abre el camino de delante como si se hubiera superado, y el nivel sigue sin superar (`#skip`). No vale en castillos ni interruptores | 1500 | 250 |

**Los del 29/12/2026** (dibujos y efectos con su sí; `docs/PLAN_NOCHE_2026-12-29.md`, 3.8). Desde el 30/12 (él), los cuatro primeros son **únicos** y los da un nivel; ya no los vende nadie.

| Objeto | Qué hace | De dónde sale | Se vende por |
|---|---|---|---|
| **R Key** (`r_key`) | Al ganar, los demás objetos que se hayan gastado en esa canción vuelven a la bolsa **sin estar en uso** (también un 1-Up que haya salvado). Ella se gasta siempre, y no devuelve a otra. El Yoshi Egg sigue su cuenta y el premio del nodo no tiene nada que ver. Sin otro objeto en uso, el menú previo la pone en gris con «No effect here» | W10, SteamUnlocked | 810 |
| **Diplopia** (`diplopia`) | Se usa **en el mapa**: se elige un objeto de la bolsa y ella se convierte en otro igual, sin estar en uso. Copia también los únicos; no, otra Diplopia ni los key items (que no van a la bolsa). Sin nada que copiar, no deja usarla | W5, Kyu Kurarin | 324 |
| **Plan C** (`plan_c`) | Al ir a perder (después de los 1-Up y de la jeringa), 30 s sin poder morir (`Items.PLAN_SECONDS`); los cinco últimos suenan. Después, **el siguiente fallo mata**, con el icono de BF y el del objeto latiendo en rojo. La goma y los anillos se siguen comiendo su fallo, con el Starman en marcha un fallo no mata, y con otro Plan C puesto entra el segundo. En las canciones que cuentan golpes en vez de vida (los corazones de *Ursed*), el contador se rehace cada vez que se agota dentro de esos 30 s. Ganar así cuenta como ganar, con sus estrellas; el fallo que mata es una derrota normal | W13, Shotgun Shell | 230 |
| **Steam Sale** (`steam_sale`) | Se usa **en el mapa**: la siguiente compra en una tienda, a mitad de precio, sea lo que sea (también la Star Shard, el hueco de carta o un traje; no los rezos). El precio de antes sale tachado. Una a la vez: con una en marcha no deja usar otra. Se guarda en la partida (`steamSale`) | W9, Fatality | 394 |
| **Old Twitter** (`twitter_old`) | Al ganar, 20 EXP por cada 100 notas acertadas en esa canción (`Items.TWEET_NOTES`, `TWEET_EXP`; eran 140); cada 100 lo avisa el HUD. EXP fija: las monedas no la tocan. Con dos puestos, el doble | Infemme (W5), 250 EXP | 41 |

La **Star Shard** (1000 EXP) también se compra en las tiendas pero no va al inventario: da 1 de star power (`OverworldData.addStarShard`).

**De Super Mario World** (20/12/2026, maqueta 05e; los P-Switch, con la opción B y la EXP que pidió el usuario): los venden las tiendas (`shops.md`) y no son únicos. Su
dibujo es el sprite de SMW tal cual (`art/overworld_source/sprites/smw_objects/`).

| Objeto | Qué hace | Precio | Se vende por |
|---|---|---|---|
| **Super Mushroom** | Escudo: el primer 25 % de la barra que se perdería lo pierde él (fallos, drenajes, ataques). Se ve en gris encima del trozo de barra que protege; al romperse suena `danmaku/damage` | 400 | 66 |
| **Fire Flower** | Los SICK! curan el doble (dos flores, el cuádruple) | 270 | 45 |
| **Cape Feather** | Soltar antes una nota larga con la cabeza tocada no es fallo y el resto de la nota cura igual | 350 | 58 |
| **Starman** | Al bajar al 15 % de vida o menos, 8 s sin perder vida; el icono de BF cambia de color y el objeto parpadea. Una vez por canción (cada uno) | 500 | 83 |
| **P-Switch** | Tras el primer fallo de la canción, durante 15 s cada nota tocada da 10 EXP (él, 29/12/2026; antes, 10 s y 3 EXP) | 350 | 58 |
| **Note Block** | Los fallos no rompen el combo, tampoco los de ESPACIO (siguen contando como fallos y en la precisión) | 330 | 55 |
| **Yoshi Egg** | No se gasta al ganar: cuenta las canciones ganadas con él en uso y a la tercera se abre; en su hueco queda un 1-Up (sin usar) y el mapa lo dice | 300 | 50 |
| **? Block** | Se abre en el inventario (sin ponerlo en uso, aunque haya tres): en su hueco queda un genérico al azar de los once (no la Star Shard), más a menudo uno común | 500 | 83 |
| **Red Berry** | Cada 10 notas seguidas curan un 5 % (era un 3 %) | 120 | 20 |
| **Pink Berry** | La precisión de la canción sube un 2 %, y vale para las estrellas (él, 29/12/2026: cambio completo). Con dos, un 4 % | 800 | 133 |
| **Green Berry** | Los 15 primeros BAD y SHIT cuentan como SICK!, en la precisión, los puntos y las estrellas (él, 29/12/2026: cambio completo) | 550 | 91 |
| **Skull** | Los fallos quitan el cuádruple (él, 29/12/2026; antes, el doble) y la EXP de la canción se dobla. Va por `healthLoss`, así que dobla también el daño de los escenarios, menos el drenaje del final de Avulsion (`Items.skullDamage()`: con ella no se podía ganar). También en las que cuentan golpes (él, 26/12/2026, `Items.skullHits`): en **Ursed**, un corazón entero por fallo; en **Prey**, el doble de anillos; en **Somari** los anillos ya se pierden todos, así que se queda en la mitad el tiempo sin poder recibir otro golpe | 200 | 33 |
| **Gray P-Switch** | Al ganar, 10 EXP por cada SICK! de los últimos 30 s (eran 5) | 500 | 83 |
| **P-Balloon** | Se usa **en el mapa**: se abre la lista de niveles (`level-list.md`) para elegir un nodo abierto de cualquier mundo ya visitado **y con camino hasta él** (25/12/2026: los que el JSON trae abiertos dejaban saltarse media historia); BF sale volando (como por una estrella) y baja en él, sin entrar. Se gasta al elegir; volviendo atrás sin elegir, se queda | 250 | 41 |

- La EXP fija (P-Switch, Gray P-Switch y Old Twitter, `Items.bonusXP`) se suma aparte: las monedas, la calavera y la de dos caras no la tocan. **La de los dos P-Switch, al repetir una canción ganada, baja como la de la canción** (él, 29/12/2026): el 20 %, o el 40 % con el Garfield's Plush (`SongRewards.repeatPercent`); la del Old Twitter, no. En Fate - Gotta Go cuentan las dos canciones juntas, y el 1-Up gastado en la primera ya no salva en la segunda (30/12/2026).
- Lo que suma precisión (Pink Berry, Dark Emerald, Cirno's 9) se ve en el marcador desde el momento en que entra y nunca pasa del 100 % (`PlayState`, `Items.accuracyBonus`).
- Los que curan o protegen la barra (Super Mushroom, Starman, Fire Flower, Red Berry) no hacen nada en las canciones con vida propia (`itemHealRate` = 0).
- **Cualquier objeto sirve de ofrenda** contra una maldición (`Curses.offer`, `curses.md`): se pierde. Lo que acierta depende de su rango (él, 30/12/2026): común 50 %, raro 70 %, épico 85 % y legendario siempre. Si es único, la pregunta avisa de que no vuelve.
- La **llave** de Bad Day (`stages/SuperBad`) es la de SMW (`images/items/key.png`) y la **nota** con un código, el bloque de mensaje de SMW.
Un objeto **único** sale una vez en la partida: su nodo no lo repite aunque se gaste, se tire, se venda o se reinicie el mundo.

## Archivos

| Archivo | Papel |
|---|---|
| `tools/items_page.py` | Hace `docs/OBJETOS.html`, la página para que el usuario repase todos (29/12/2026). Precios, tiendas y nodos salen del juego; lo que hace cada uno está escrito en `EFECTOS`: al cambiar un objeto, cambiarlo ahí y volver a ejecutarla |
| `assets/shared/data/descriptions.json` | Nombre y descripción de cada objeto (`items`) y key item (`keys`), que lee `backend/Descriptions` (28/12/2026). Se editan en `dialogos.bat`; un objeto nuevo necesita el suyo ahí |
| `source/backend/Items.hx` | La lista (`ALL`, con `TABLE`: lo que vale, si es único y si se usa en el mapa), el inventario (`bag`, `give`, `use`, `remove`), el objeto de cada nodo y los de la canción (`startSong`, `spendLife`, `songWon`) |
| `source/objects/SpecialItems.hx` | Lo que hacen en la canción los especiales de W4 en adelante (23/12/2026) |
| `source/backend/ItemLife.hx` | Los que curan en las canciones con vida propia contada en enteros |
| `source/states/PlayState.hx` | `updateItems` (cereal, reloj, Starman, P-Switch y la barra del Super Mushroom), `healthGain`/`healthLoss` (aceite, tés, tirita, placa y calavera), la goma (`eraseMiss`) y el Note Block en `noteMissCommon` y en `stageMiss` (los fallos de ESPACIO que lleva un escenario; `missSpared` dice si un objeto se comió el último), la pluma en `noteMiss`, la bebida en `startCountdown`, `itemSavesLife` (1-Up), `itemsHealth` (Super Mushroom y Starman, desde `set_health`), `itemsNoteHit` (bayas y P-Switch) y `flowerHeal` |
| `source/states/OverworldState.hx` | La EXP con las monedas (`Items.expMultiplier`) y la fija (`Items.bonusXP`), el Skip Ticket (`skipProblem`, `useSkipTicket`), el P-Balloon (`chooseBalloonTarget`, `useBalloon`) y el aviso del Yoshi Egg (`checkNodeItem`) |
| `source/substates/InventorySubState.hx` | Inventario: páginas ITEMS, CARDS, KEY ITEMS y HELP; usar y tirar |
| `source/substates/ItemGetSubState.hx` | El cuadro que sale en el mapa al conseguir uno y, con la bolsa llena, la cuadrícula para elegir cuál tirar (`Items.swapFromNode`) |
| `source/objects/CardHud.hx` | En la canción, los que están en uso, abajo a la izquierda junto a las cartas |
| `assets/shared/images/items/` | `items`, `stars`, `lock`, `arrow` y `secret_path`; los dibuja `tools/build_items.py` |

## Datos

- Partida: `items` (`[{id, on}]`, `on` = en uso; el Yoshi Egg lleva `wins`), `itemsGiven` (`"mundo::nodo"` que ya dieron el suyo) y `steamSale` (la próxima compra, a mitad de precio).
- Nodo: campo `item`. Lo da con **todas** sus estrellas (`overworld-data.md`).

**Un objeto nuevo**: su ficha en `Items.TABLE`, su nombre y descripción en `descriptions.json`, su dibujo de 16x16 en `art/items/<id>.png` y en el atlas, y lo que haga en `PlayState`. Si se vende, en
`assets/shared/data/gaster_shop/items.json` (`shop`: en qué tiendas), con la frase de cada dueño que lo tenga y su línea en `tools/shop_use.py`. Si se usa en el mapa, `onMap` en su ficha y su caso en `InventorySubState` (`mapProblem`, `confirm`).

## Comportamiento

- **Usar** pregunta (el corazón empieza en YES). Uno en uso no se puede guardar otra vez: solo tirar. Con tres en uso avisa y no hace nada.
- **Tirar** pregunta con el corazón en NO, esté en uso o no.
- **Premio con la bolsa llena** (21/12/2026, respuesta del usuario; `ItemGetSubState`): al volver de ganar un nivel cuyo objeto no cabe, sale «YOUR POCKETS ARE FULL!» con una cuadrícula
  de los ocho objetos de la bolsa (los que están en uso llevan «IN USE») y, al final de la fila de arriba, el premio («PRIZE»). Se elige uno con el corazón y ENTER pregunta
  «Drop X and take the Y?»: **YES, DROP IT** tira el objeto y da el premio (`Items.swapFromNode`, que apunta el nodo como dado), **NO, LEAVE THE PRIZE** vuelve a la cuadrícula
  (empieza en NO: lo tirado no vuelve). Elegir el premio o volver lo deja esperando en el nodo, como antes (se da al pisarlo con sitio). Las cartas y los objetos
  ya puestos en el equipo no son de la bolsa: no salen. Solo sale al volver de ganar el nivel (`wonStars`); pisándolo después con la bolsa llena no pregunta.
- **Al ganar** una canción se gastan los que estaban en uso, menos los 1-Up que no hayan hecho falta, que siguen en uso; con la R Key, los gastados vuelven a la bolsa. **Al perder** no se gasta nada.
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
| Hakurei II | 5 estrellas (hasta 10) | 5 estrellas | 1 cada 69 s | 1 cada 535 aciertos |
| Godspeed | Barra que solo baja | La mitad | 0,27 % por segundo | 1 % cada 24 aciertos |
| Prey, Mario Sing and Game Rythm 9 | Anillos | 10 anillos | 1 cada 5 s | Un 35 % más por nota |

- Los ataques que matan de un golpe también los para el 1-Up. Los sostenidos no cuentan como aciertos para el aceite «cada N».
- Donde la vida no puede subir (Akage, de 60 a 70 s), el cereal se para.
- En un escenario nuevo con vida propia: `play.itemHealRate = 0`, un `ItemLife` con cada cuánto cura allí y `play.itemRevive` con lo que devuelve el 1-Up.

## Key items (23/12/2026)

**Cada uno de los cuatro del secreto da un efecto desde que su dueño lo reconoce** (él, 29/12/2026; `Items.keyWorks`: tenerlo y `Shops.recognised`). No se gasta ni se pone en uso. Textos, `key_effects` en `game_lines.json`.

| Key item | A quién | Dónde sale | Qué hace |
|---|---|---|---|
| Heart Locket | Gaster | W1X, The Uprising | Las canciones de 5 y 6 teclas se pueden jugar en 4: se elige en el menú previo (`pre-song-menu.md`, `song-sections.md`) |
| Garfield's Plush | Spongephanes | W2X, Cataclysm | Repetir una canción ganada da el 40 % de su EXP en vez del 20 |
| Yin-Yang Orb | Tetoling | WL, Hakurei II | En el inventario se puede usar: vuela como un P-Balloon, sin gastarse |
| Love Letter | Infemme | W12, World of Chaos | Todas las canciones del mapa empiezan con la vida llena (donde la vida es la barra) |

- **La pista de a quién llevárselo** (él, 30/12/2026; `Shops.keyHint`, textos `key_owner`): en el cuadro al conseguirlo y al pie en KEY ITEMS. Con su tienda ya conocida, «Gaster would want to see this. Take it to his shop.» y **su tienda sale en el mapa de la M con un aro dorado y un «!»** (`world-map.md`);
  si no, «Somebody who runs a shop is missing this.», sin decir quién, y al entrar por primera vez su dueño lo reconoce igual.
- Tras enseñárselo, al volver al mapa sale un cuadro con lo que hace desde ese momento (`ItemGetSubState.WOKE`).
- En **Freeplay** se eligen los del Heart Locket y la Love Letter en la pantalla de las cartas (tecla C, `cards.md`); los otros dos allí no harían nada.

En `Items.KEY_ITEMS`. Cuatro los dan canciones y son los del secreto (`Items.SECRET_KEYS`: sin ellos, Raymond se escapa al meter el código, `raymond.md`): `heart_locket` (The Uprising), `garfields_plush` (Cataclysm), `yin_yang_orb` (Hakurei II) y `love_letter` (World of Chaos).
El último renglón de KEY ITEMS son las **Soul Notes** (n/6), en cuanto se tiene una: las notas con código de las seis almas, para releerlas (`codes.md`). No son un key item.
Otros tres son de la historia de Raymond: `shutdown_note` (Fate - Gotta Go, el castillo de la isla de W13, desde el 30/12/2026; antes, Hellbent; ENTER la abre, con el código y su `COPY`), `glitched_item` (Gaster, W3) y `task_killer` (`task-killer.md`).
El otro, `spell_bookmark`, lo **vende Tetoling** en W6 (1200 EXP, una vez; hasta el 30/12/2026, Gaster) y **no cuenta** para ese secreto: en el game over de un castillo deja volver a la jefa (`docs/specs/danmaku.md`).

- No ocupan bolsa, no se ponen en uso (el Yin-Yang Orb se usa sin gastarse), no se tiran ni se venden. Se guardan en `keyItems` (`Items.keys/hasKey/giveKey/keyInfo`), que cuenta como
  partida del modo historia (`ProgressSetter.STORY_FIELDS`).
- Los da un nodo con `keyItem: "<id>"` al tener todas sus estrellas, con el mismo cuadro de premio («KEY ITEM», sin mirar la bolsa), una sola vez.
  El menú previo lo anuncia donde iría el objeto.
- **GUIDE** (él, 30/12/2026): en ITEMS, junto a USE y DROP, y abajo a la derecha en KEY ITEMS y HELP, abre la guía de objetos de `OfferingBox.exe` (`offering-box.md`). Sale cuando la guía existe: acabada la primera sesión con Raymond.
- Se ven en el inventario, página KEY ITEMS (entre CARDS y HELP), **igual que la lista de objetos** (icono, nombre y descripción al lado; 24/12/2026, petición del usuario) pero sin USE ni DROP. Los cuatro del secreto que faltan salen
  en silueta con «???»; los demás, solo cuando se tienen.
- Sus dibujos, y los de los objetos nuevos, están en `art/items/<id>.png`: `tools/build_items.py` mete en el atlas todo lo que haya allí (cambiar
  el PNG y volver a ejecutarlo basta).
- El **? Block** solo da lo que ya se podría comprar con el star power que se tiene (`Items.blockPool()`).

## Invariantes (no romper)

- **Tres en uso como mucho** y las cartas no cuentan (decisión del usuario, 19/12/2026).
- En Freeplay no hay objetos ni EXP.
- Un único que se vende o se tira no vuelve: siempre se pregunta antes.

## Cómo se prueba

- `-keys love_letter,heart_locket` (con esos key items), `-power <n>` (star power), `-overworld <mundo> -shot -inventory key:0`.
- `-key-on heart_locket,love_letter`: esos key items, ya reconocidos por su dueño. `-4k`: la canción de `-song`, en 4 teclas. `-lemon-boop`: el limón, tocado cada segundo y medio. `-ratebad`: todos los aciertos son BAD. `-botcounts`: lo que toca el bot suma puntos y precisión (se ve en el marcador lo que hacen los objetos).
- `-items one_up,sunky_cereal+on` (la partida de la prueba empieza con ellos; `+on`, en uso), `-overworld world1 -shot -itemfull super_mushroom -items <ocho objetos>` (a los 1,5 s, el cuadro de la bolsa llena; con `-press "ow_right@3"`... se mueve), `-overworld world1 -shot -inventory 0`.
- `-inventory item:<n>:use:do[:<fila>]` usa de verdad el objeto `n` de `-items` (la Diplopia copia la fila que se diga) y `-sale` empieza con la Steam Sale en marcha.
- En una canción: `-item one_up,tarnished_oil` (como si estuvieran en uso; no toca la partida). Con `-test -lifelog`, la vida, los fallos y el combo de
  cada segundo y la EXP fija; `-missevery <n>` hace que el bot falle una de cada n notas y `-letgo`, que suelte las largas a la mitad.

## Historial

| Fecha | Cambio |
|---|---|
| 30/12/2026 | Rangos. Precios y efectos nuevos de 25 objetos, los que prestan una carta, cuatro únicos que ya no se venden y los cuatro key items, con efecto y con la pista de a quién llevárselos. El Spell Bookmark, solo en la de Tetoling; la Shutdown Note, en W13 |
| 29/12/2026 | Cinco objetos: R Key, Diplopia, Plan C, Steam Sale y Old Twitter. El 1-Up, en las cuatro tiendas |
| 25/12/2026 | Aviso en el inventario, sin prohibirlo, al ponerse algo que no va a servir (con la carta morada, café, roja o azul) o un segundo Skull (`Items.warning`); el Butcher's Knife, tres salvadas por canción; la piedra y el gato, a la izquierda |
| 24/12/2026 | Dibujos nuevos de GPT (`tools/apply_remaster.py`, originales en `tools/remaster/`). Con la maldición «Beggar» no se usan ni se gastan (`Items.startSong`) |
| 24/12/2026 | Colocados los de W10 a W3X; nuevos la Return by Death Syringe, la Wind-up Key, la Ice Flower y el Lemon; tres key items de Raymond; la página KEY ITEMS, como la de objetos |
| 23/12/2026 | Colocados el Stale Popcorn (W8) y el Glow Stick (W9); Cat Ears en Powerscaling, Rempalago, Fantasy Girl 01 y Power Hour |
| 23/12/2026 | Diecinueve objetos especiales de W4 en adelante (Tsundere Cupcake sustituye a las Safety Goggles); colocados Bible, Rosary, Old Ring y Task Manager |
| 23/12/2026 | Los 35 dibujos de GPT al estilo de SMW sustituyen a los míos en `art/items/` |
| 23/12/2026 | Cuatro key items y su página del inventario; dibujos de veinte objetos nuevos en `art/items/` y el atlas; el ? Block respeta el star power |
| 21/12/2026 | Butcher's Knife, el objeto único de Butcher Vanity (`w3-7`); el dibujo se guarda en `art/items/` y `build_items.py` lo mete en el atlas |
| 21/12/2026 | Premio con la bolsa llena: cuadrícula para elegir cuál tirar, con confirmación; `Items.freeSlots` y `swapFromNode` |
| 21/12/2026 | Las Safety Goggles salen del nodo de Butcher Vanity (`w3-7`), que pasa a tener la misión de combo completo (`pre-song-menu.md`); el objeto sigue existiendo |
| 21/12/2026 | Paracetamol, el único de W2 (efecto mío, por confirmar). Safety Goggles, el único de W3 (también mío). El premio sale antes del paseo automático al nivel siguiente (si no, BF se iba sin él) La Skull ya no dobla el drenaje del final de Avulsion. |
| 20/12/2026 | Catorce objetos de Super Mario World (maqueta 05e) y la llave y la nota con los sprites de SMW |
| 20/12/2026 | Doce objetos genéricos (once en el inventario y la Star Shard), en la tienda de Gaster. HELP, tercera página del inventario |
| 19/12/2026 | Hecho: tres objetos, inventario con dos páginas, objetos en canciones con vida propia |
