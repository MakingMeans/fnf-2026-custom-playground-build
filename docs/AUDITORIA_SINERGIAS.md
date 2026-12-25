# Auditoría de sinergias: cartas, maldiciones y objetos

25/12/2026. Sacada **solo leyendo el código y los datos**; nada probado en el juego. «Deducido» = sale de unir varias partes del código, no de una línea que lo diga.
Archivos: `PlayState.hx` = `source/states/`; `CurseEffects.hx`, `SpecialItems.hx` = `source/objects/`; `Items.hx`, `Cards.hx`, `Curses.hx`, `OverworldData.hx` = `source/backend/`;
`RewindSubState.hx` = `source/substates/`; `*Stage.hx` = `source/states/stages/`.

## 1. Lista corta para decidir

### Fallos (los cinco, **arreglados el 25/12/2026**)

Comprobado en el juego (Hito Mania, muriendo en el 55 con la jeringa y las tres maldiciones): el aviso de la vuelta sale en el segundo 43,4 las dos veces, el tajo cae una y no se cobra nada al rebobinar.

| # | Combinación | Qué pasa | Recomendación | Dónde |
|---|---|---|---|---|
| 1 | **FALLO** · Return by Death Syringe + Curse of the Injured | Al rebobinar, el tajo se vuelve a programar: puede caer **dos veces** en la misma canción (deducido) | Recordar que ya cayó | `CurseEffects.hx:86,142`; `PlayState.hx:791-797`; `RewindSubState.hx:72` |
| 2 | **FALLO** · Return by Death Syringe + Curse of the Indebted | Los fallos rebobinados se cobran igual (5 EXP cada uno) al recrear la partida, y repetirlos se cobra otra vez (deducido) | No cobrar al rebobinar | `PlayState.hx:4676-4677`; `RewindSubState.hx:263`; `CurseEffects.hx:197-199` |
| 3 | **FALLO** · Curse of the Deaf en The Uprising y Avulsion | La voz aparte (la de Pico, la de Papyrus) **se sigue oyendo** | Que esas dos voces miren la maldición | `UprisingStage.hx:269`; `AvulsionStage.hx:289`; `PlayState.hx:1521` |
| 4 | **FALLO menor** · Return by Death Syringe + Curse of the Wicked | Si se vuelve a antes del momento recalculado, las flechas vuelven a su lado y se giran otra vez en **otro momento** (deducido) | Guardar el momento del giro | `CurseEffects.hx:85,143-144`; `RewindSubState.hx:263` |
| 5 | **FALLO menor** · Curse of the Robbed («tu carta más usada») | Cada reintento y cada rebobinado cuentan como otra canción con la carta, así que la «más usada» puede no serlo | Contar solo al ganar | `Cards.hx:146`; `Curses.hx:103-108` |

### Cosas que cambian el juego

| # | Combinación | Qué pasa | Nota | Recomendación | Dónde |
|---|---|---|---|---|---|
| 6 | Butcher's Knife (solo) | Fallando notas sueltas **no se muere nunca**: cada fallo quita un 5 % y cada 10 fallos se vuelve al 50 %. Las notas largas, los ataques y la carta roja sí pueden matar (deducido) | se ayudan (con todo lo que proteja) | Cambiar: máximo 2 o 3 veces | `PlayState.hx:2699-2703`; `Items.hx:190-191`; `Note.hx:193` |
| 7 | Skull ×3 (o Skull + Two-Faced Coin) | EXP ×8 y daño ×8; con la carta roja, daño ×24: un solo fallo mata | se acumulan | Dejar, avisar del daño | `Items.hx:474,489`; `PlayState.hx:4401` |
| 8 | Gray P-Switch ×3 | 15 EXP por cada SICK! de los últimos 30 s, repetible sin límite: con más de 100 SICK! ya da más de lo que cuestan | granja de EXP | Cambiar: que no se acumule | `Items.hx:498`; `PlayState.hx:2769`; `gaster_shop/items.json` (500) |
| 9 | Carta morada + misiones de vida final | Las estrellas «acabar con más del 50/60/75 %» son **imposibles** (Parasite, Godspeed, Hellbent, Su Vecindad, Mortal Dash, Found You, Barnacles) | anula | Avisar en el menú previo | `PlayState.hx:3147`; `OverworldData.hx:1040` |
| 10 | Curse of the Injured + misiones «no bajar de X %» | El tajo deja la vida en el 5 %: esas estrellas no salen salvo que algo pare el tajo | anula | Que el tajo no cuente, o avisar | `CurseEffects.hx:148`; `OverworldData.hx:1045` |
| 11 | Curse of the Beggar + misiones con objeto | Atrocity, Dismantle y Powerscaling (Skull), Golden Land (Gold Coin) y Zavodila (revivir) no se pueden cumplir hasta rezar. Tampoco se pueden usar Skip Ticket, P-Balloon ni ? Block | anula | Avisar | `Items.hx:449`; `InventorySubState.hx:497` |
| 12 | Curse of the Robbed + Your Demise | Si la carta robada es la roja, su misión no se puede cumplir | anula | Avisar | `Cards.hx:76`; `OverworldData.hx:1049` |
| 13 | Curse of the Sick + carta azul / Rosary / bloque azul | La azul quita el veneno entero, el Rosary lo para en el 40 % y el bloque azul lo convierte en cura (poca: 4 % por bloque) | anula / ayuda | Dejar (es un buen truco) | `PlayState.hx:2025-2032`; `CurseEffects.hx:137-140` |
| 14 | Curse of the Sick + Sunky's Cereal, Ham Sandwich, Spaghetti | Curan 2-3 % por segundo contra 0,4 % de veneno. El sándwich solo por debajo de la mitad: ahí te sujeta | anula | Dejar | `Items.hx:194,208,235`; `Curses.hx:32` |
| 15 | Curse of the Sick + Starman, Super Mushroom | El veneno gasta el Starman solo al llegar al 15 %, y se come el escudo del champiñón en un minuto | estorba | Que el veneno no gaste objetos | `PlayState.hx:2728,2746` |
| 16 | Curse of the Deaf | Unas 40 de las 142 canciones normales del mapa no tienen voz aparte: la maldición no hace nada | — | Otro efecto en esas, o no ofrecerla | `PlayState.hx:1521`; datos de `assets/` |
| 17 | Carta morada + Energy Drink, Cold Lasagna, Stale Popcorn, Paracetamol | Los tres primeros no sirven de nada; el Paracetamol sube solo al 50 %. Todos se gastan igual (salvo con la Bible) | anula | Avisar al ponerlos | `PlayState.hx:1144-1146,3147` |
| 18 | Carta café + Task Manager; roja + Cirno's 9; azul + Rosary | Hacen lo mismo: el objeto se gasta para nada | redundante | Avisar | `PlayState.hx:2049,2079,2025` |
| 19 | Bible + cualquier carta menos la negra | Desaparece todo lo que cobra la carta (la roja ya no triplica, la morada no limita...) | se ayudan | Dejar (es su gracia); con la negra, avisar | `PlayState.hx:320-326,2125,4401` |
| 20 | Note Block + misiones de combo (y Glow Stick) | El combo no se rompe: las estrellas de combo salen solas y el Glow Stick llega a +50 % aunque se falle | muy fuerte | Que las misiones miren el combo sin fallos | `PlayState.hx:4423`; `OverworldData.hx:1043` |

**Lo que eligió (25/12/2026).** Programado: el Butcher's Knife salva tres veces por canción (6); se avisa del daño al ponerse otro Skull (7); con Curse of the Injured, el menú previo avisa en las misiones de «no bajar de X %» (10); en las canciones sin voz aparte, Curse of the Deaf apaga la música (16); se avisa de los objetos que no van a servir (17 y 18). Se quedan como están: 8, 9, 11, 12, 13, 14, 15, 19 y 20.

## 2. Cartas × maldiciones

`Robbed*` = solo si la carta robada es esa (`Cards.hx:76`). Las ocho quedan anuladas cuando les toca.

| Carta \ Maldición | Blind | Robbed* | Sick | Hasty | Beggar | Injured | Indebted | Wicked | Deaf |
|---|---|---|---|---|---|---|---|---|---|
| Amarilla | estorba | anula | nada | nada | nada | nada | nada | nada | nada |
| Verde | nada | anula | estorba | nada | nada | estorba | nada | nada | nada |
| Roja | nada | anula | nada | nada | nada | nada | ayuda | nada | nada |
| Azul | nada | anula | anula | nada | nada | nada | nada | nada | nada |
| Naranja | ayuda | anula | estorba | nada | nada | estorba | nada | nada | nada |
| Morada | estorba | anula | estorba | nada | nada | nada | nada | anula | nada |
| Café | nada | anula | nada | nada | nada | nada | nada | nada | nada |
| Negra | nada | anula | nada | nada | nada | nada | nada | nada | nada |

- Amarilla × Blind: el dado actúa sobre contadores que no se ven; solo queda el sonido (`CardLife.hx:54-70`; `SongCounter.hx:59`).
- Verde × Sick y × Injured: las notas curan la mitad, cuesta más recuperarse (`PlayState.hx:322`).
- Roja × Indebted: las notas malas no cuentan como fallo, así que no cobran (`PlayState.hx:2062`).
- Azul × Sick: el veneno no hace nada (`PlayState.hx:2025`).
- Naranja × Blind: el reloj avisa de la vida baja cuando no hay barra (`PlayState.hx:2143`).
- Naranja × Sick y × Injured: el veneno o el tajo dejan la vida al 5 % y el reloj no para de sonar.
- Morada × Blind: el tope de media barra no se ve. Morada × Sick: se parte de la mitad como mucho (`PlayState.hx:3147`).
- Morada × Wicked: las flechas no se giran (`CurseEffects.hx:85`); el bloque morado **no** lo evita, porque el momento se decide al empezar.
- Negra: hoy ninguna canción tiene flechas negras en sus datos, así que no hace nada con nada.
- Las canciones con vida propia (Hakurei II, Prey, Somari, SteamUnlocked, Ursed y las dos con contador de W13 y W3X) ignoran Sick e Injured (`CurseEffects.hx:137`; `PlayState.ownLife`).

## 3. Objetos × maldiciones y objetos × cartas (solo lo que no es «nada»)

### Objetos × maldiciones

| Objeto | Maldición | Nota | Qué pasa | Dónde |
|---|---|---|---|---|
| Todos | Beggar | anula | Ni actúan ni se gastan; el Yoshi Egg no cuenta la victoria | `Items.hx:449,515` |
| Rosary | Sick | ayuda | El veneno se para en el 40 % | `PlayState.hx:2032` |
| Cereal, Sandwich, Spaghetti, Red Berry | Sick, Injured | ayuda | Recuperan más de lo que quita | `SpecialItems.hx:188`; `PlayState.hx:2762` |
| Dark Emerald, Security Badge | Sick, Injured | ayuda | Los paran mientras duran (el Badge solo coincide con el tajo en canciones de menos de 100 s) | `SpecialItems.hx:132` |
| Paracetamol | Sick | se gasta solo | El veneno lo dispara al 20 % | `PlayState.hx:2738` |
| Starman, Super Mushroom | Sick | estorba | Ver caso 15 | `PlayState.hx:2728,2746` |
| Real Like | Injured | ayuda | Para el tajo entero si quitaba más del 20 % de la barra y no se había gastado ya | `SpecialItems.hx:132` |
| Paracetamol, Starman, Super Mushroom | Injured | ayuda | Devuelve al 60 % / 8 s sin daño tras el tajo / absorbe parte | `PlayState.hx:2728-2752` |
| Eraser, Old Ring | Indebted | ayuda | El fallo comido no cobra EXP | `PlayState.hx:4326-4329,4418` |
| Cirno's 9, Cape Feather | Indebted | ayuda | Lo que no cuenta como fallo no se cobra | `PlayState.hx:2079` |
| Return by Death Syringe | Injured, Indebted, Wicked | fallo | Casos 1, 2 y 4 | — |
| Super Mushroom, Cold Lasagna | Blind | estorba | Su barra no se ve | `PlayState.hx:2792`; `SpecialItems.hx` (`place`) |
| Pocket Watch | Blind | ayuda | El tic sustituye al reloj | `PlayState.hx:2813` |

### Objetos × cartas

| Objeto | Carta | Nota | Qué pasa | Dónde |
|---|---|---|---|---|
| Bible | todas menos negra | ayuda | Caso 19 | `PlayState.hx:320` |
| Oil, tés, Fire Flower, Leek, Glow Stick | Verde | estorba | La nota curada se parte por la mitad | `PlayState.hx:322,4596` |
| Cereal, Sandwich, Spaghetti, Red Berry | Verde, Azul | ayuda | Curan sin pasar por lo que recortan esas cartas | `PlayState.hx:322,2125` |
| Ice Flower | Verde, Naranja | ayuda | La verde no recorta su cura; con la naranja, se cura algo y los fallos quitan la mitad | `PlayState.hx:4600-4601` |
| Eraser, Old Ring | Roja | ayuda | Se comen el fallo triple | `PlayState.hx:4418-4430` |
| Plaster, Iron Plate | Roja | ayuda | Rebajan el triple | `Items.hx:474` |
| Skull | Roja | estorba | ×6 de daño por fallo (×24 con tres) | `PlayState.hx:4401` |
| Cirno's 9 | Roja | anula | La carta ya las anula | `PlayState.hx:2079` |
| Eraser | Azul | estorba | El fallo borrado sigue contando para que las notas curen menos | `PlayState.hx:4417-4418,2125` |
| Rosary | Azul | anula | La carta no deja drenar nada | `PlayState.hx:2025` |
| Task Manager | Café | anula | La café esquiva antes | `PlayState.hx:2049` |
| Cat Ears | Café | anula | El aviso adelantado ya no hace falta | `PlayState.hx:2045-2052` |
| Energy Drink, Lasagna, Popcorn | Morada | anula | Caso 17 | `PlayState.hx:3147` |
| Paracetamol | Morada | estorba | Sube solo al 50 % | `PlayState.hx:3145-3147` |
| Ham Sandwich | Morada | ayuda (fuerte) | Cura siempre que se está bajo el tope: casi todo el rato | `SpecialItems.hx:188` |

## 4. Objetos entre sí

Los objetos **únicos** (cada uno sale de un solo nodo y no se vende) no se pueden llevar repetidos. Solo se repiten los de tienda. Todos los que están en uso se gastan al ganar, hayan actuado o no; al perder, ninguno (`Items.hx:513-539`).

| Repetido | ×2 / ×3 |
|---|---|
| 1-Up | 2 o 3 vidas; los que no se usen se guardan |
| Green Tea / Hot Tea | cura ×1,21 / ×1,33 y ×1,56 / ×1,95 (se multiplican) |
| Plaster / Iron Plate | daño ×0,81 / ×0,73 y ×0,56 / ×0,42 |
| Lucky Penny / Gold Coin | EXP ×1,21 / ×1,33 y ×1,56 / ×1,95 |
| Skull | daño y EXP ×4 / ×8 |
| Two-Faced Coin | cada una tira aparte: ×4 (1 de 4) o nada; ×8 (1 de 8) o nada (`Items.hx:491-492`) |
| Eraser | 20 / 30 fallos borrados |
| Super Mushroom | escudo del 50 % / 75 % de la barra |
| Fire Flower | los SICK! curan ×4 / ×8 |
| Starman | 2 / 3 activaciones de 8 s |
| Red Berry / Green Berry | 6 % / 9 % cada 10 notas; 40 / 60 EXP |
| P-Switch / Gray P-Switch | 6 / 9 EXP por nota; 10 / 15 EXP por SICK! |
| Yoshi Egg | se abren a la vez tras 3 victorias: tres 1-Up por 900 EXP (sueltos, 1.350) |
| Pocket Watch, Note Block, Cape Feather | no suman nada |

**Máximos** (tres huecos):
- **Cura por nota**: ×8 en los SICK! (tres Fire Flower; o dos + Leek en la cabeza de una larga; o dos + Dark Emerald durante 10 s). En todas las notas: ×2,5 (Oil + Glow Stick + Hot Tea).
- **Daño por fallo**: máximo ×8 (×24 con la carta roja); mínimo ×0,42. Nunca llega a cero.
- **EXP**: multiplicador máximo ×8 (tres Skull seguro). Con ×8, repetir un nivel (20 %) da el 160 % de su EXP. La EXP fija (P-Switch, Gray, bayas) va aparte y no se multiplica (`Items.hx:496-499`).
- **EXP sin límite**: sí, repitiendo niveles (ya era así); con Gray P-Switch además sale rentable gastar objetos (caso 8). El P-Switch empieza con el primer fallo, aunque lo borre la Eraser, así que se puede provocar justo antes de un tramo lleno (`PlayState.hx:4416-4418`).
- **No perder nunca**: por acumulación no (1-Up, Starman, champiñón y Eraser se acaban). La excepción es Butcher's Knife contra fallos sueltos (caso 6). Cereal + Sandwich + Spaghetti juntos curan hasta un 8 % por segundo y casi lo logran salvo contra golpes de golpe.

**Parejas**: Eraser + P-Switch (el P-Switch arranca sin coste); Note Block + Pink Berry (1 EXP por cada 20 notas: poca cosa); Note Block + Dark Emerald (salta seguro, pero **una sola vez**); Skull + Popcorn (×3 cada una con dos Skull: ×6 en total); Two-Faced en cruz anula Penny, Coin, Skull y Popcorn.

## 5. Sin comprobar: probar en el juego

1. `-item return_by_death -curse injured -curseat 40` y morir a los 45 s: ¿vuelve a caer el tajo? Lo mismo sin `-curseat`, muriendo poco después del tajo natural.
2. Con `indebted` puesta desde una partida con EXP, fallar 5, rebobinar y mirar la EXP al volver al mapa.
3. `-curse wicked -item return_by_death`, morir justo después del giro: ¿qué lado tienen las flechas al volver y cuándo giran otra vez?
4. `-curse deaf` en The Uprising y Avulsion: ¿se oyen Pico y Papyrus?
5. `-item butcher_knife` fallando notas sueltas a propósito durante 40 fallos: ¿se llega a morir?
6. `-curse blind`: las cartas, los objetos, los anillos y la piedra van en otra capa y parece que **se siguen viendo** pese a «No HUD»; y algún guion de canción podría volver a enseñar la barra.
7. `-curse wicked -card brown`: que los candados y los cuadritos acompañen a las flechas giradas, sobre todo con downscroll.
8. (**Arreglado**) `-curse sick -item starman`: al acabar el Starman, el icono de BF vuelve a blanco y pierde el verde del veneno (leído en `PlayState.hx:2807`).
9. Real Like y Security Badge contra las muertes por contador (calor, sueño, miedo): el escenario pone la vida a cero en cada fotograma, así que el Real Like se gastaría sin salvar y el Badge sí salvaría (deducido).
10. Ojo al probar con `-item`: se salta la maldición del mendigo (`Items.hx:454-457`).

**Sobre la tabla de partida** (`PLAN_SUPER.md`, sección 7): estaban mal la del rebobinado con Wicked (las flechas no se quedan giradas: se recalculan), las cifras de Deaf (unas 40 de 142, no 50 de 166) y en parte la de Note Block (la Dark Emerald salta una vez y la Pink Berry da poco). El resto se confirma.
