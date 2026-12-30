# Catálogo de mundos

> Estado: los 20 mundos hechos, con los números y los nombres que eligió el usuario; pendiente de su prueba · Última revisión: 27/12/2026
> Manual del mapa y del editor: `docs/OVERWORLD.md` · Cómo se abren los caminos y las uniones: `world-graph.md`

Qué mapas existen, cómo se unen y quién los genera. Story Mode abre `OverworldData.DEFAULT_WORLD` = **`world1`**.
Imágenes de cada mapa con todo abierto, sacadas del juego: `art/world_previews/<mundo>.png` (y `region_main.png`, el
mapa principal entero).

## Números y nombres (13/12/2026, decisión del usuario)

El número da el orden recomendado para jugar; el archivo se llama como el número (`world4`, `world1x`, `worldl`).

| Mundo | Nombre | Antes | | Mundo | Nombre | Antes |
|---|---|---|---|---|---|---|
| W0 | Warp Zone | W0 | | W10 · secreto | Dwelling of Doom | WA |
| W1 | Meadow of Harmony | W1 | | W11 | Sky Sanctuary | W7 |
| W2 | Ripped Cliffs | W2 | | W12 | Circle of the Moon | W6 |
| W3 | Iron Blue | W3 | | W13 · secreto | Valley of Despair | WB |
| W4 | Paths of Ruin | W8 | | W14 · final | Abyss of Sorrow | W10 |
| W5 | Metallic Madness | W9 | | W1X | Twilight Pass | WX |
| W6 | Mad Forest | W4 | | W2X | Belmont Pass | W-1 |
| W7 | Lament of Innocence | W5 | | W3X | Rondo of Return | W3X |
| W8 · secreto | Tropic of LARPing | WD | | WL | Lost World REFLUX | Lost World |
| W9 · secreto | Niagara Falls | WC | | WS · secreto | Star Road (27/12/2026) | |

La columna «Antes» sirve para leer el historial, las decisiones, los commits y las maquetas de `art/world_sketches/`, que
conservan los números viejos (solo `2_CONEXIONES.png` está al día). La partida guardada se convierte sola (`overworld-data.md`).

## Mapa de mundos

```
world1 ──a nado──▶ world2 ──tubería verde──▶ world3 ──tubería verde──▶ world1x ──tubería verde──▶ world4 ──estrella──▶ world5 ──estrella──▶ world2x
world1 ──a nado──▶ world6 ──puente──▶ world7 ──estrella──▶ world11 ──estrella──▶ world12 ──estrella──▶ world2x
world2x ──cueva──▶ world14 (final; sin salida a otro mundo)

world3 ◀──río y cueva (a nado)──▶ world6      world7 ◀──a nado──▶ world8      world11 ◀──tubería helada──▶ world1x
world7 ──tubería verde oscuro──▶ world10 ──camino (ciudad)──▶ world1x ──hueco──▶ world13 ──escalera (hueco)──▶ world2x
world2x ──tubería morada──▶ world5 (el trozo de la izquierda) ──tubería morada──▶ world2x
world8 ──puente──▶ world9 ──estrella──▶ worlds (Star Road) ──estrella de la montaña──▶ world13 (isla de Bowser)
world2x (dos), world1x y world12 ──estrella──▶ worlds
world4 (secreto de Crucify) ──tubería naranja──▶ world1x (la isla roja de abajo) ──a nado──▶ world8
world13 (isla de Bowser) ──camino──▶ worldl ──tubería dorada──▶ world3x ──islote (se trepa)──▶ world1 (la casa azul)

world0 ──tuberia-N──▶ tubería gris de worldN      (W1 a W14; la abre el castillo de worldN)
```

La flecha sale del mundo que abre la unión; las de dos puntas se abren desde cualquiera. **Una vez abiertas, todas valen en los dos
sentidos.** Dibujado y con lo que tiene cada mundo (castillos, palacio del "!", tienda):
`art/world_sketches/2_CONEXIONES.png` (sin el Star Road todavía). La isla de la tubería naranja de W1X y la de Bowser de W13 están en su mundo, pero no se llega a ellas
desde el resto de él: a la de W1X, desde W4 (27/12/2026; hasta entonces era morada, con una estrella de W12).

**La partida nueva empieza en la casa azul de W1** (`w1-2`). Al ganarla se abren los dos lados: el nivel rojo (`w1-1`, que lleva al
interruptor amarillo) y `w1-3`. La bajada a W3X solo se abre desde abajo: hasta que se supera el castillo de
W3X no se ven ni el montículo ni la escalera, y la costa de W1 está entera (`closesWith`, 14/12/2026).

**Qué abre cada puerta** (regla del usuario): las salidas a otros mundos, el nivel con el que están unidas directamente; la tubería
gris, el castillo de su mundo.

Los mundos del W1 al W14 tienen **exactamente una tubería gris**, la que va a W0 (los de X y el Lost World no tienen). La abre el
castillo final de ese mundo, el del cartel con su número, aunque no esté a su lado, y con ella se abre la de W0. **También en W2** (él, 27/12/2026: hasta entonces la abría Paracetamol,
el castillo que tiene al lado). Las verdes y las estrellas llevan a otros mundos. El castillo del cartel es la torre de SMW
con su número; los demás, el castillo clásico gris.

## El mapa principal (región `main`)

W1, W2, W6, W7, W8, W1X, W2X y W3X comparten el mismo mar: son archivos aparte, cada uno con su progreso, pero
se dibujan juntos en su sitio y el modo explorar los recorre todos. Dónde cae cada uno lo dice
`assets/shared/data/overworld_regions.json` (768x1016 px), que escribe `tools/build_main_map.py` (`ORIGINS`). Cómo
funciona: `overworld-map.md`, "Regiones".

- **De W1 se sale a nado a W2 y a W6** (dibujo del usuario). Del castillo se cruza un puente al islote de la
  casa (`w1-7`); después, en el nivel del agua (`w1-8`), al norte está W2 y al este el anillo de rocas (`w1-9`), el
  castillo del islote y W6. Pasar `w1-8` abre las dos rutas.
- **De W6 se sube a W7 por un puente**: W7 está justo encima de W6 y la mitad de abajo del puente
  es de W6 (`salida-norte`, la abre el castillo) y la de arriba, de W7 (`salida-sur`).
- **De W7 se nada a W8** (13/12/2026, idea del usuario: «encontrar forma de unir W7 y W8»): W8 está justo encima. Del nivel rojo de
  arriba de W7 (`w7-4`) se baja a la costa, donde se quitó un árbol, y se llega a la isla de la tienda de W8 (`w8-5`; antes del 23/12/2026, al anillo de `w8-3`). Se abre
  desde los dos lados: de W7, con todas las estrellas de `w7-4` (29/12/2026); de W8, al ganar `w8-5`.
- Donde se cruza de un mundo a otro, la salida de los dos cae en el mismo punto de la región: si se mueve un mundo en
  `ORIGINS`, hay que mover también su pareja. En un puente partido entre dos mundos, además, la distancia vertical
  entre los dos tiene que ser múltiplo de 6 (lo que mide un tramo), o se ve el corte. `build_main_map.py` lo comprueba.
- W2X va debajo de W6; W1X, encima de W2 y a la izquierda de W7, con el mismo hueco por arriba que por abajo, y W8, encima de W7.
  De la isla de la estrella de W1X se nada a W8; por lo demás, a W2X y W1X se llega por sus puertas. El
  puente de W8 a W9 sale por el borde de arriba del mapa.
- **W3X va debajo de W1** (dibujo del usuario): de su islote se trepa por la pared de W1 hasta la casa azul. Esa subida
  lleva agarres, aunque las de W1 son escaleras (`roads.stone`).
- Ideas para el mar entre las islas, sin programar: `art/world_sketches/1_IDEAS_MAR.png`.

Los demás (W3, W4, W9-W14 y el Lost World) son **una pantalla fija** de 222x166 px (campo `camera`). W5 (262 px) y W0 (374 px) son
igual de altos y algo más anchos, y la cámara sigue a BF.

## La isla de Bowser de W2X

La cara de Bowser con la cueva a W14, y sus 13 rocas alrededor, **no se ven hasta abrir el camino** (13/12/2026, petición del usuario).
Al superar el castillo hay un terremoto de unos 12 s: tiembla el mapa, salen las rocas y la isla sube despacio del mar. Es la marca
`opensWith` de sus decorados; la secuencia está en `overworld-map.md`, "Terremoto".

## Puertas que solo abre el otro lado

La teoría, con la lista de las que se pueden ver cerradas: `world-graph.md`.

- **Pasos con un nivel en cada orilla**: el río de W3 a W6 (`w3-3` y `w6-5`), el mar de W7 a W8 (`w7-4` y `w8-5`) y la tubería helada
  de W11 a W1X (`w11-3` y `x1-4`) se abren desde cualquiera de las dos, y desde un nodo rojo piden **todas sus estrellas** (el río, desde el 25/12/2026; el mar y la tubería, desde el 29/12/2026). Hasta el 30/12/2026
  los caminos de alrededor llevaban `unlockedBy: "*"` y se abrían al superar cualquiera de sus puntas; ahora, solo hacia delante (`world-graph.md`, «Siempre hacia delante»).
- **Un nodo rojo tiene siempre dos caminos** (regla suya, 29/12/2026): el normal, que se abre al ganar, y otro secreto, con todas sus estrellas. Los siete que abrían los dos a la vez, corregidos: `w3-4` (la
  tienda), `w5-7` (la tubería morada), `w6-3` (`w6-5`), `w7-4` (el mar a W8), `w7-6` (la tubería oscura a W10), `w8-3` (`w8-5`) y `w11-3` (la tubería helada). `tools/world_graph.py` avisa si falta alguno. En `w6-3` y `w8-3`
  el camino se abría también desde la otra punta, hasta el 30/12/2026.
- **Las puertas de llegada** (las salidas `salida-sur`, `entrada`, `ciudad`, `hueco`..., y las tuberías y estrellas por las que se llega)
  no las abre ningún nivel de su mundo: se abren cuando se abre la del otro (`overworld-data.md`, "Reglas de apertura").
- **Las tuberías moradas** van por parejas con nombre (`pair`), porque entre W2X y W5 hay además una estrella: la derecha de W2X
  (`morada-ida`, la abre `x2-6`) sale por la izquierda de W5 (`morada-llegada`), y la derecha de W5 (`morada-ida`, la abren
  todas las estrellas de `w5-7`) sale por la izquierda de W2X (`morada-llegada`).

## Mundos de juego

| Mundo | Tema | Orden de los niveles | Castillos | Especial |
|---|---|---|---|---|
| `world0` | Meseta roja con 14 tuberías grises y sus carteles, impares arriba y pares abajo | — | Tienda provisional de Gaster (`tienda`, en una península a la izquierda que está siempre), solo desde que Raymond le quita la de W3; su agujero y su camino salen la primera vez que se vuelve a W0 | `tuberia-1`..`tuberia-14` |
| `world1` | Pradera, con tres islotes en el mar | `w1-2` (la casa azul, donde empieza la partida) → `w1-3` → ... → `w1-6` → castillo final → puente → `w1-7` (casa, en el islote) → `w1-8` (en el agua) → W2. Con todas las estrellas: de `w1-2`, `w1-1`; de `w1-8`, `w1-9` (en el anillo de rocas) → castillo del islote → W6 | Let There Be Light, Red Terror | Yellow Switch (`palacio`), lo abre `w1-1`. De la casa se baja a W3X cuando se ha llegado desde allí |
| `world2` | Volcán marrón con agua: una cascada baja del cráter al mar | `w2-1` → `w2-2` (en el puente) → `w2-3` → castillo → `w2-4` (en el lago) → `w2-5` (rojo) → `w2-6` → castillo final → tubería verde y tubería gris | Falls Castle, Cliff Castle | Green Switch (`palacio`), justo encima de `w2-5`, que lo abre. Los caminos cerrados están tapados por rocas, menos en el agua |
| `world3` | Subterráneo con cristales de hielo | `w3-1` → ... → `w3-8` (`w3-3` y `w3-4` rojos, `w3-4` de tierra roja, `w3-1` y `w3-6` de tierra amarilla, `w3-7` casa) → castillo | Avulsion (el nodo se llama como su canción) | Tienda `gaster_w3`, la abre `w3-4` con todas sus estrellas (él, 29/12/2026). De `w3-3`, en el puente del río, se nada a la cueva que sale en W6 |
| `world4` | Infierno. Se llega por la tubería verde de W1X | `w4-1` (rojo) → `w4-2` (tierra amarilla) → ... → castillo → `w4-6` → `w4-7` (casa) → castillo final → estrella; y, con todas las estrellas de `w4-1`, `w4-8` → palacio; con todas las de Crucify, a la izquierda, la tubería naranja a W1X | Ash Castle, Inferno Castle | Red Switch. Los caminos cerrados están tapados por rocas, solo en el suelo. La franja de la izquierda (32 px, 27/12/2026) lleva catorce rocas |
| `world5` | Fortaleza sobre veneno morado | `w5-1` (amarillo) → ... → `w5-4` (tierra roja; con todas sus estrellas, el palacio) → `w5-5` → `w5-6` → castillo → estrella. Aparte, a la izquierda: tubería morada → `w5-7` (rojo) → tienda y la otra tubería morada | Iron Fortress | Blue Switch. El trozo de la izquierda solo se alcanza por las tuberías moradas de W2X. Tienda `gaster_w5`, la abre `w5-7` |
| `world6` | Bosque con un entrante de mar en medio, que se cruza por el puente | `w6-1` → `w6-2` → `w6-3` (rojo) → `w6-4` (abre la tienda) y, con todas las estrellas de `w6-3`, `w6-5` (abre el castillo; también se llega a él desde W3, por la cueva) | Forest Castle | Tienda `gaster_w6`, en su islote. Del castillo sale el camino a W7. De `w6-5` (rojo) se nada a la cueva de la laguna, que sale en W3 |
| `world7` | Bosque oscuro | `w7-1` (nada más cruzar el puente) → ... → `w7-4` (rojo) → `w7-5` → `w7-6` (rojo) → `w7-7` → castillo → puente → estrella | Dark Forest Castle | El puente del castillo pasa por encima de otro camino. Con todas las estrellas de `w7-4` se nada a W8. Tubería verde oscuro (`tuberia-oscura`) a W10, con todas las de `w7-6`. Los caminos cerrados están tapados por árboles, menos al pie del castillo y a su derecha (los dos que tachó el usuario) |
| `world8` | Islas tropicales, en el mapa principal | `w8-1` (rojo) → `w8-2` → `w8-3` (rojo, en el anillo) → castillo final → `w8-4` → puente a W9 | Lagoon Castle | Orange Switch, lo abre `w8-1` con todas sus estrellas (23/12/2026); la tienda `gaster_w8`, `w8-5` (amarillo, en su isla, unido también a la escalera de `w8-3`, con todas sus estrellas; 23/12/2026, sin puente desde `w8-1`). Se llega a nado desde W7 (a `w8-5`) o desde la isla de W1X (a `w8-1`) |
| `world9` | Montaña de las cataratas, con el cielo detrás | `w9-1` → `w9-2` (rojo) → `w9-3` → castillo → `w9-4` → ... → `w9-7` → castillo final → estrella al Star Road | Cascade Keep, Glacier Castle | Purple Switch, lo abre `w9-2` con todas sus estrellas (23/12/2026). Se entra por abajo, por el puente que sube de W8. La tubería gris está encima de la colina del castillo: BF trepa por ella sin escalera a la vista (zona `vine`) |
| `world10` | Pantano de tuberías viejas. Se llega desde W7 por la tubería verde oscuro | `w10-1` → `w10-2` → castillo → `w10-3` → `w10-4` (rojo) → `w10-5` → castillo final → salida a la ciudad de W1X | Rusty Castle, Sunken Castle | `w10-5` (Dictator) no tiene secreto ni camino aparte (él, 27/12/2026). Brown Switch, lo abre `w10-4` (dentro de la ciénaga): se sale por la derecha y se trepa. De las tuberías viejas, la gris es la única que funciona: se baja a ella desde `w10-2` |
| `world11` | Nieve | `w11-1` → `w11-2` (casa) → `w11-3` (rojo) → castillo → `w11-4` → `w11-5` → castillo final → estrella a W12 | Frost Castle, Snow Tower | De `w11-3`, con todas sus estrellas, tubería azul hielo a la isla nevada de W1X |
| `world12` | Cielo de estrellas morado | `w12-1` → ... → `w12-3` → castillo → enredadera → `w12-4` (la luna) → `w12-5` (rojo, en el puente) → estrella a W2X, o, con todas las estrellas de `w12-5`, enredadera → estrella al Star Road | Star Castle | Las dos enredaderas moradas crecen con su camino y no se ven antes; `w12-5` sale con su puente. La meseta de la segunda estrella nace del suelo. La luna es el nivel: su nodo no lleva punto |
| `world13` | Valle de lava con el castillo de Bowser en su isla | `w13-1` → `w13-2` → `w13-3` (casa) → ... → `w13-5` → castillo → `w13-6` → `w13-7` → castillo final → escalera a W2X. En la isla: estrella → castillo (**Fate - Gotta Go**, dos canciones seguidas) → castillo de Bowser → camino al Lost World | Ember Keep, Skull Castle, Gate Castle, Bowser's Castle | Se entra por el camino de la derecha, desde W1X. A la isla solo se llega por la estrella, desde la montaña del Star Road |
| `world14` | Noche del castillo de Bowser | `w14-1` → ... → `w14-5` → castillo → `w14-6` → ... → `w14-9` → castillo con el 14 (`castillo-14`) → castillo final | Black Keep, Dread Castle, Bowser's Castle | Mundo final |
| `world1x` | El cruce: siete islas en el mar con los colores del primer volcán, el rojo; la ciudad en ruinas y la nevada, con los del mundo al que llevan | desde W3: `x1-1` → a nado → `x1-3` (rojo desde el 27/12/2026) → `x1-4`; con todas las estrellas de `x1-3`, el hueco a W13. `x1-4` (en la punta de tierra que sube de la isla de abajo; con la torre suelta de Lost Castle; hasta el 25/12 era un punto rojo en el agua) lleva a la tubería de W4, a pie, y, con todas sus estrellas, a la isla nevada de W11 (él, 27/12/2026). Desde W10: ciudad → `x1-2` (en el puente) → `x1-1`. Con todas las estrellas de `x1-2`, una liana baja del puente a un islote plano con una estrella del Star Road. Aparte: tubería naranja (desde W4) → a nado a W8 | La torre suelta de `x1-4`, sin nombre propio | Calcado del dibujo del usuario, después compactado. Los caminos entre sus niveles los abre cualquiera de sus puntas (`unlockedBy: "*"`) |
| `world2x` | Mesetas rojas y la cueva de Bowser en el mar | desde W5: `x2-1` → `x2-2`; desde W12: `x2-3` → `x2-4`; desde W13 (el hueco): `x2-6` → tubería morada → W5 → la otra morada → castillo; las tres → castillo (hundido en el agua desde el 23/12/2026, donde estaba `x2-5`) → cueva; `x2-5`, en la isla de abajo, también lleva a él | Fossil Castle, como el del Lost World y sin cartel | Dos estrellas de llegada; la cueva es un `exit` a W14 y su isla sale del mar con un terremoto. La isla de abajo es simétrica y un desprendimiento de rocas separa las dos tuberías moradas |
| `world3x` | Dos islas nevadas y un islote verde, debajo de W1 en el mapa principal. Es la vuelta al principio desde el Lost World | tubería dorada → `x3-1` → `x3-2` (las setas) → a nado → castillo → puente → `x3-3` (en el islote) → casa azul de W1 | Homeward Castle, como el del Lost World | Calcado del dibujo del usuario. El islote (`mound`) sale con un terremoto al superar el castillo |
| `worldl` | Lost World: el camino de la captura del usuario sobre el cielo negro, con menos nodos. BF anda a 72 px/s | `wl-1` → ... → `wl-4` → castillo → palacio → tubería dorada a W3X | Lost Castle, con la torre suelta del castillo de Bowser (`smw_lost_castle`) | Black Switch. Se llega desde W13 por detrás del castillo de Bowser. Las estrellas que forman las letras parpadean (`twinkle()`) |
| `worlds` | Star Road: el dibujo del usuario, con un cielo que parpadea (`tools/star_road_art.py`). Cinco puntas, cinco nodos en anillo cerrado y una montaña en medio | `ws-1` a `ws-5`, cada uno entre dos puntas, con la numeración de él: `ws-1` Yourself, `ws-2` Dad Battle, `ws-3` Happy Ending, `ws-4` Winter Horrorland y `ws-5` (el único rojo) **Hellbent** (desde el 29/12/2026, cambiada de sitio con Fate - Gotta Go) | | Puntas, y el nodo al que lleva cada una: W2X Flowering Night (`ws-2`), W1X Overhead (`ws-3`), W2X Scarlet (`ws-4`), W12 Godspeed (`ws-5`) y W9 Terminated (`ws-1`). **El camino de cada estrella a su nodo está siempre abierto**, y ganar un nodo abre el de la estrella siguiente, en el sentido del reloj. La estrella de lo alto de la montaña lleva a W13 y es el secreto de `ws-5`: se abre con sus tres estrellas; se sube sin escalera a la vista (`vine`). Llegar a un mundo por su estrella **no abre nada en él**: su nivel y el camino que los une siguen cerrados hasta ganarlo por donde toca (regla suya) |

- Desde el 23/12/2026 **todos los niveles tienen su canción**. Las de prueba (`tutorialN` con `quick-end.lua`: acaban solas a
  los 3 s y cuentan sin fallos) solo quedan en los nodos de los interruptores, que no la usan. Qué canciones hay hechas y dónde están puestas: `docs/CANCIONES.md`. IDs neutros para cambiar las canciones sin renombrar nada.
- **Palacios del "!"** (amarillo W1, verde W2, rojo W4, azul W5, naranja W8, morado W9, café W10 y negro Lost World): niveles
  con el aspecto del interruptor. Llevan a la sala de su botón, que da la carta de su color (`cards.md`).
- **Danmaku**: en la torre de W1 a W14, uno por mundo (`danmaku.md`).
- **Tiendas**: Gaster en W3, Infemme en W5, Tetoling en W6 y Spongephanes en W8 (`shops.md`).
- **Música** (14/12/2026): cada mundo tiene la suya, `music/overworld/<mundo>.ogg`, de TH06 a TH16; las eligió el usuario. La lista, en
  `docs/OVERWORLD.md`, "Música de Touhou"; se sacan con `tools/ports/touhou_music.py`.

## W1, el primero con canciones (19/12/2026)

Lo eligió el usuario (`docs/PLAN_W1.md`). 27 estrellas con la del interruptor (25/12/2026; antes, 26, 24 y 18) y 1.726 EXP la primera vez. El menú previo y las estrellas, en `pre-song-menu.md`; los objetos, en `items.md`.

| Nodo | Canción | Estrellas, además de superarla | Con todas |
|---|---|---|---|
| `w1-2` | Lo-Fight | Superar el remix, Lo-Fight Erect | Camino secreto a `w1-1` |
| `w1-1` | Parish | Combo completo | — |
| `palacio` | — (Yellow Switch) | — | — |
| `w1-3` | Poems n' Thorns | — | Un 1-Up (25/12/2026), para llegar con ayuda a Ursed |
| `w1-4` | Weathergirl (hasta el 23/12/2026, Miku) | Más del 90 % de precisión; las dos hojas de dibujo con un 60 % o más (27/12/2026) | — (la nota TEAL TWINTAILS, en W5 `castillo` desde el 27/12/2026: `souls.md`) |
| `w1-5` | Chocolate Milk | Superar el remix, Vanilla Milk; más del 95 % de precisión (jugando cualquiera de las dos) | Sunky's Cereal |
| `w1-6` | Ochame Kinou (hasta el 30/12/2026, World Is Mine, que ahora se abre con el código NUMBER ONE) | — | Un Super Mushroom, el rojo (él, 26/12/2026; del 25 al 26/12, otro 1-Up) |
| `castillo-final` | No Party (hasta el 23/12/2026, Let There Be Light, que va en W13) | El danmaku; todas las palabras con 80 o más (`dodge` con id `words`); menos de 15 fallos | — |
| `w1-7` | Ursed | Ganar con solo medio corazón (`hearts` 0,5) | — |
| `w1-8` | Bad Day | Encontrar la llave secreta; más del 80 % de precisión | Camino secreto a `w1-9`, y de ahí a W6 |
| `w1-9` | High School Conflict | Bad + Shit + fallos: 10 o menos en total (`sloppy` 10) | — |
| `castillo-islote` | Red Terror | Menos de 15 fallos (antes 30); combo completo | Tarnished Oil |

## Las misiones de carta (25/12/2026)

**Total: 432 estrellas** con el superplan del 30/12/2026 acabado (8 son de los interruptores). Eran 437 con la llave de Thermal Shock (`w13-5`; él, 29/12/2026: cuatro misiones de llave en todo el juego); él quitó siete (dos de W8, una de W7, tres de W11 y la de la carta morada de Laughing Fit, `w13-4`) y suman dos una de W8 y la cuarta de Epiphany (`w14-8`). El 29/12/2026 él quitó la de ganar I'm Talking to You con la carta azul (−1). El 28/12/2026 sumó ocho, dos misiones en cada nodo del Star Road del 1 al 4 (abajo). Antes, 429: las 422 de antes, la de superar cada uno de los cinco nodos del Star Road y las dos misiones de `ws-5` (esquivar los cinco tajos de Fate; las dos canciones con 10 fallos o menos). Eran 420, el total que quería el usuario, con doce misiones de carta. El 27/12/2026 él quitó las de Weathergirl, Promenade y Vamp (−3), eligió dos nuevas
(+2: aprobar los dos dibujos en Weathergirl y un combo de 100 en Promenade; Vamp se queda sin misión) y pidió la de pasar el nivel de plataformas en los cuatro castillos amarillos que lo tienen (+4), aunque se pasara de 420. Ese mismo día quitó también la de la carta roja en Heatwave (−1). El último escalón del star power (y su logro, `star_power_432`) es el total.

Quedan siete. Son `{"type": "with", "key": "<color>"}`: ganar con esa carta puesta desde el principio, en la normal o en el remix.

| Carta | Canciones |
|---|---|
| Amarilla (W1) | Rot for Clout (`w4-5`), Launch Sequence (`w5-3`) |
| Verde (W2) | Birdbrain (`w3-8`) |
| Roja (W4) | Your Demise (`w4-8`) |
| Naranja (W8) | Rolling Girl (`w7-5`), Retry Now (`x1-3`) |
| Morada (W9) | Ninguna (Laughing Fit, `w13-4`, hasta el 30/12/2026) |
| Café (W10) | Machine Love (`w3-5`) |

Miku, Spoken For y Human se abren con las notas de Found You, Your Demise y Tetoris (27/12/2026; `souls.md`).

## W4 y W5, con canciones (23/12/2026)

Elegidas con el usuario, canción por canción (`docs/PLAN_W4_EN_ADELANTE.md`, sección 5). Sus mecánicas, en `songs.md`; las misiones, en `pre-song-menu.md`.

**W4 · Paths of Ruin**, 28 estrellas:

| Nodo | Canción | Estrellas, además de superarla | Con todas |
|---|---|---|---|
| `w4-1` | Atrocity | Combo de 200; que te den 3 huesos o menos; ganar con la Skull en uso | El camino a `w4-8` |
| `w4-8` | Your Demise | Ganar con la carta roja; sin cartas ni objetos | La nota ALREADY TAKEN (superarla abre el Red Switch) |
| `w4-2` | Teto the 31st | No soltar antes más de 5 notas largas | — |
| `w4-3` | Execution Clap | «Miss 3 middle notes or fewer» | — |
| `w4-4` | Crucify (Yuri Mix) | 10 teclas al aire o menos; menos de 15 fallos | Bible |
| `w4-5` | Rot for Clout | Acabar con 10.000 seguidores; con la carta amarilla | — |
| `castillo` | Bite | No bajar nunca del 30 % de vida; tocarle la nariz a Freddy 5 veces | — |
| `w4-6` | Heatwave | 3 golpes o menos en la batalla final | — |
| `w4-7` | Gospel | No bajar nunca del 30 % de vida (solo sale con la carta azul o el Rosary; el menú previo lo dice) | Rosary |
| `castillo-final` | Paranoia | El danmaku; más del 90 %; 2 caparazones o menos | — |

**W5 · Metallic Madness**, 23 estrellas:

| Nodo | Canción | Estrellas, además de superarla | Con todas |
|---|---|---|---|
| `w5-1` | MARIO SING AND GAME RYTHM 9 | Acabar con 8 anillos | Old Ring |
| `w5-2` | Kyu-kurarin (remix: Kyu-kurarin Sekai) | El remix; más del 92 % | — |
| `w5-3` | Launch Sequence | Que el calor no pase del 50 %; con la carta amarilla | — |
| `w5-4` | Fight or Flight | Que el miedo no pase del 67 % | El Blue Switch |
| `w5-5` | Split Dance | Combo de 150; menos de 67 fallos | Task Manager |
| `w5-6` | Cornered | No bajar nunca del 30 % de vida; menos de 15 fallos | La Diplopia (él, 30/12/2026; antes, en Kyu-kurarin) |
| `castillo` | Found You | El danmaku; más del 50 % de vida al acabar; sin cartas ni objetos | La nota TEAL TWINTAILS |
| `w5-7` | Prey | Acabar con 20 anillos; menos de 25 fallos | La tubería morada a W2X (superarla abre la tienda) |

## W6 y W7, con canciones (23/12/2026)

Igual que W4 y W5: elegidas con el usuario, canción por canción.

**W6 · Mad Forest**, 18 estrellas:

| Nodo | Canción | Estrellas, además de superarla | Con todas |
|---|---|---|---|
| `w6-1` | Casanova | Bad + Shit + fallos: 40 o menos (15 hasta el 29/12/2026) | — |
| `w6-2` | Bake no Hana (remix: Bake no Hana Sekai) | El remix; sin cartas ni objetos | — |
| `w6-3` | Beathoven (Natsuki Mix) | Ni un cupcake quemado; combo completo (menos de 12 fallos hasta el 29/12/2026) | Tsundere Cupcake y el camino a `w6-5` |
| `w6-4` | Bad Apple (remix: Bad Apple Sekai) | El remix; combo de 350 | — (superarla abre la tienda) |
| `w6-5` | Worship | No bajar nunca del 30 % de vida; combo completo | El río a W3, si no lo ha abierto ya Cat Patella |
| `castillo` | Mondaylovania | El danmaku (`castle6`); ni una nota azul; menos de 18 fallos | Cold Lasagna |

**W7 · Lament of Innocence**, 26 estrellas:

| Nodo | Canción | Estrellas, además de superarla | Con todas |
|---|---|---|---|
| `w7-1` | Last Course | Esquivar todas las lenguas; menos de 10 fallos (30 hasta el 29/12/2026) | — |
| `w7-2` | Dismantle | Ganar con la Skull en uso | — |
| `w7-3` | I'm Talking to You | No bajar nunca del 30 % de vida | — |
| `w7-4` | Endless US (remix: Endless JP) | El remix; más del 90 % | El mar a W8 |
| `w7-5` | Rolling Girl | No bajar nunca del 30 % de vida | — |
| `w7-6` | Chaos | Reunir las 7 esmeraldas; menos de 10 fallos; más del 90 % | Dark Emerald y la tubería oscura a W10 |
| `w7-7` | Midnight | Combo de 200; sin cartas ni objetos | Security Badge |
| `castillo` | Silly Billy | El danmaku (`castle7`); menos de 10 fallos; ninguno; encontrar la llave escondida | — |

## W8 y W9, con canciones (23/12/2026)

Igual: elegidas con el usuario, canción por canción.

**W8 · Tropic of LARPing**, 18 estrellas:

| Nodo | Canción | Estrellas, además de superarla | Con todas |
|---|---|---|---|
| `w8-1` | Barnacles | Menos de 20 fallos; acabar con más del 50 % de vida; «Never get caught by the eyes» | **Orange Switch** (camino secreto a `palacio`) |
| `w8-2` | Larping the Rooms | «Don't touch a single ink note»; sin cartas ni objetos | — |
| `w8-3` | Powerscaling | Ganar con la Skull en uso | El camino a `w8-5`, la tienda |
| `castillo-final` | Rempalago | El danmaku (`castle8`); «Break every lock in time»; más del 85 % | — |
| `w8-4` | Pop-a-Corn | Menos de 15 fallos | Stale Popcorn |
| `w8-5` | Static | Ni una nota sin señal | — |

**W9 · Niagara Falls**, 29 estrellas:

| Nodo | Canción | Estrellas, además de superarla | Con todas |
|---|---|---|---|
| `w9-1` | Looping the Rooms | «Touch 5 ink notes or fewer»; «Don't touch a single ink note» | — |
| `w9-2` | Sorry Missclick | Combo de 150; encontrar la llave escondida | **Purple Switch** (camino secreto a `palacio`) |
| `w9-3` | Tetoris | No pasar de 6 filas; acabar con el tablero vacío | La nota NOT A ROBOT |
| `castillo` | Fatality | Más del 92 %; sin cartas ni objetos | Nota BLUE SCREEN |
| `w9-4` | Zavodila | No bajar nunca del 40 % de vida; ganar después de que te salve un 1-Up | — |
| `w9-5` | Fantasy Girl 01 | «Miss 3 middle notes or fewer»; «Don't miss a single middle note» | Glow Stick |
| `w9-6` | Konton Boogie (remix: Konton Boogie Sekai) | El remix; «Don't touch a single blue note»; combo de 200 | — |
| `w9-7` | Power Hour | No pasar de media oscuridad; sin cartas ni objetos | — |
| `castillo-final` | Terminated | El danmaku (`castle9`); menos de 25 fallos; más del 94 % | — |

**W1X y W10 a W3X** (24/12/2026): misiones y premios, también en el juego; entre comillas, el texto propio de la misión. Las mecánicas, en `songs.md`.

**W10**

| Nodo | Canción | Estrellas, además de superarla | Premio |
|---|---|---|---|
| `w10-1` | Golden Land | Menos de 10 fallos; ganar con `gold_coin` | — |
| `w10-2` | Perseverance | «Dodge the blaster»; más del 85 % (él, 30/12/2026; antes, 90) | — |
| `castillo` | Miles de Likes | Menos de 27 fallos; sin cartas ni objetos | Real Like |
| `w10-3` | Hito Mania | «Never let the battery go under 30%»; combo de 240 | — |
| `w10-4` | Abandoned | «Keep the water below 80% of the screen»; menos de 10 fallos (17 hasta el 30/12/2026) | abre `palacio` |
| `w10-5` | Dictator | Full combo (menos de 17 fallos hasta el 30/12/2026); combo de 270 | — |
| `castillo-final` | SteamUnlocked | El danmaku (`castle10`); «Take 3 hits or fewer in the battle»; menos de 20 fallos | — |

**W11**

| Nodo | Canción | Estrellas, además de superarla | Premio |
|---|---|---|---|
| `w11-1` | Parasite | Acabar con más del 60 % de vida | — |
| `w11-2` | Baumkuchen End Credits | Menos de 25 fallos; combo de 250 | — |
| `w11-3` | Kinemorto | Más del 82 %; menos de 25 fallos | Papyrus Spaghetti y la tubería helada a W1X |
| `castillo` | It's Complicated (Sayori Mix) | «Finish with 2 misses or fewer» | — |
| `w11-4` | Perfect Math | «Don't touch a single ice note»; 9 malas o menos | Cirno 9 |
| `w11-5` | Young Girl A | «Don't touch a single crossed-out note» | — |
| `castillo-final` | Bonetravaganza | El danmaku (`castle11`); menos de 45 fallos; más del 85 % | — |

**W12**

| Nodo | Canción | Estrellas, además de superarla | Premio |
|---|---|---|---|
| `w12-1` | Override (remix: Override Sekai) | El remix; «Don't touch a single error note»; más del 93 % | — |
| `w12-2` | Monitoring (remix: Monitoring Best Friend Remix) | El remix; «Never let the eyes catch you»; más del 91 % | — |
| `w12-3` | Ultra Field | «Don't break a single Blue or Orange note»; menos de 17 fallos | — |
| `castillo` | Trick or Trouble | El danmaku (`castle12`); «Stop at every traffic light»; «Touch 3 trap notes or fewer» | — |
| `w12-4` | Lunadial | «Don't miss a single knife»; más del 88 % | Moon Dial |
| `w12-5` | Godspeed | Acabar con más del 50 % de vida; menos de 20 fallos | abre `estrella-w1x` |

**W13**

| Nodo | Canción | Estrellas, además de superarla | Premio |
|---|---|---|---|
| `w13-1` | YARARARA | No bajar nunca del 30 % de vida; más del 93 % | — |
| `w13-2` | Lore | «Always wind the suit up in time»; combo de 400 | Wind Up Key |
| `w13-3` | Medicine | «Don't take a single bad pill»; más del 93 % | — |
| `w13-4` | Laughing Fit | Más del 95 % (él, 30/12/2026; antes, 91 y con la carta morada) | — |
| `w13-5` | Thermal Shock | «Never let it get over 70% hot» (la barra sube sola desde el 30/12: once fallos la dejan justo ahí); «Take 2 hits or fewer to the heart»; encontrar la llave escondida (30/12/2026) | Ice Flower |
| `castillo` | Suffering Siblings (remix: Suffering Siblings V3) | El remix; menos de 30 fallos (él, 30/12/2026; antes, 40) | El Plan C (él, 30/12/2026; antes, en Shotgun Shell) |
| `w13-6` | Blackened | «Object to every single lie»; «Take 2 hits or fewer to the heart» | — |
| `w13-7` | Shotgun Shell | «Dodge every shotgun blast»; combo completo | — |
| `castillo-final` | Let There Be Light | El danmaku (`castle13`); «dodge»; «dodge» | nota PIPIPI CRIES |
| `castillo-isla` | Fate - Gotta Go (cambiada de sitio con Hellbent el 29/12/2026) | «Dodge every slash in Fate»; las dos con 10 fallos o menos (antes de saber que son dos, «???») | — |
| `castillo-bowser` | Broken Reality | «Miss 2 attacks or fewer»; menos de 33 fallos; sobrevivir a Raymond (`raymond.md`) | — |

**W14**

| Nodo | Canción | Estrellas, además de superarla | Premio |
|---|---|---|---|
| `w14-1` | Akage Reimagined | Menos de 18 fallos; sin cartas ni objetos | — |
| `w14-2` | No Hero Remix | «Don't touch a single Glitch note»; menos de 25 fallos | — |
| `w14-3` | Toxic Gossip Train | «Keep the rumors at 67% or less»; combo de 250 | — |
| `w14-4` | You Can't Run | «Don't touch a single Phantom Note»; 10 fallos o menos | — |
| `w14-5` | Markov | «Don't touch a single Markov note»; menos de 15 fallos | — |
| `castillo` | Termination | «Take 1 saw or fewer»; menos de 50 fallos | Return By Death |
| `w14-6` | Ballistic | «Dodge every bomb»; más del 82 % | — |
| `w14-7` | Mesmerizer | «Get the whole Quiz Time right»; combo de 250 | Lemon |
| `w14-8` | Epiphany (remix: Epiphany (Lyrics)) | El remix; combo completo; nunca por debajo del 25 % de vida | — |
| `w14-9` | Demise | Menos de 18 fallos; más del 90 % (él, 30/12/2026; antes, 26 y 82 %) | — |
| `castillo-14` | Triple Trouble | El danmaku (`castle14`); «Finish with 30 rings or more»; menos de 50 fallos (él, 30/12/2026; antes, 10 Phantom Notes o menos y 110 fallos) | — |
| `castillo-final` | Unbeatable | Combo de 1000 (él, 30/12/2026; antes, menos de 120 fallos); sin cartas ni objetos | — |

**W1X**

| Nodo | Canción | Estrellas, además de superarla | Premio |
|---|---|---|---|
| `x1-1` | Su Vecindad | Acabar con más del 75 % de vida; menos de 13 fallos | Ham Sandwich |
| `x1-2` | Overhead (remix: Overhead Erect). **Nodo rojo** desde el 28/12/2026: abre el camino a Su Vecindad | El remix; «Dodge every bomb»; menos de 5 fallos | La liana a la estrella del Star Road |
| `x1-3` | Retry Now | Combo completo; con la carta naranja | El hueco a W13 |
| `x1-4` | The Uprising | El nivel de plataformas; no bajar nunca del 50 % de vida; «Get hit in the heart once at most» | Heart Locket (key item) y el camino a W11 |

**W2X**

| Nodo | Canción | Estrellas, además de superarla | Premio |
|---|---|---|---|
| `x2-1` | Ego Renegade Boy | «Never let the ego drop below half»; más del 92 % | — |
| `x2-2` | Flowering Night | «Don't miss a single knife»; menos de 60 fallos | — |
| `x2-3` (casa café) | Scarlet | «Don't touch a single Flandre note»; menos de 25 fallos | nota NUMBER ONE (hasta el 30/12/2026, CHOMASTERED) |
| `x2-4` (de tierra, roja) | Choma (Crossed Out y su remix, hasta el 29/12/2026) | «Don't touch a single blue bone or ink note»; «Take 6 soul hits or fewer» (eran 3 con ocho batallas; desde el 30/12/2026 son dieciséis) | Pet Rock |

Choma y Scarlet cambiaron de sitio el 30/12/2026 (él), cada una con su dibujo, sus misiones y su premio: el secreto pasa a ser de Choma, y por eso su nodo es rojo.
| `x2-5` | Too Slow | «Miss 3 Static Notes or fewer» (él, 30/12); menos de 20 fallos | — |
| `x2-6` | Ievan Polkka (remix: Ievan Polkka BF Mix) | El remix; «Don't miss a single middle note» (hasta el 30/12, «Spin the leek»); menos de 25 fallos | Leek |
| `castillo` | Cataclysm | El nivel de plataformas; más del 85 %; no bajar nunca del 20 % de vida; «Take 3 hits or fewer to the heart» | Garfield's Plush (key item) |

**Star Road** (las de los nodos 1 a 4, del 28/12/2026: las propuse yo y él las aprobó)

| Nodo | Canción | Estrellas, además de superarla | Premio |
|---|---|---|---|
| `ws-1` | Yourself | «Don't crack the mirror»; combo de 150 | — |
| `ws-2` | Dad Battle | Acabar con más del 50 % de vida; «Hit 12 of the 15 notes in the solo» | — |
| `ws-3` | Happy Ending | «Never miss a duet note»; más del 95 % | — |
| `ws-4` | Winter Horrorland | «Dodge and hit back every time»; menos de 10 fallos | — |
| `ws-5` | Hellbent | Acabar con más del 50 % de vida; menos de 17 fallos | Shutdown Note (key item) y la montaña a W13 |

**Lost World**

| Nodo | Canción | Estrellas, además de superarla | Premio |
|---|---|---|---|
| `wl-1` | Ghost Train | Menos de 40 fallos; sin cartas ni objetos | — |
| `wl-2` | OEEA | Más del 75 % | Catnip |
| `wl-3` | Night of Nights (remix: Night of Nights (Classic)) | El remix; «Touch 3 Flandre notes or fewer» | — |
| `wl-4` | Rabbit Hole (remix: Rabbit Hole Metal) | El remix; «Touch 3 broken hearts or fewer»; menos de 60 fallos | — |
| `castillo` | Hakurei II | El nivel de plataformas; «Finish with 4 life stars or more»; «Win without using a bomb» | Yin-Yang Orb (key item) |

**W3X**

| Nodo | Canción | Estrellas, además de superarla | Premio |
|---|---|---|---|
| `x3-1` | So Sorry | «Finish with 8 HP or more»; «Don't touch a single broken heart» | — |
| `x3-2` | Mew 4 Mew (remix: Mew 4 Mew (Meaner Mix)) | El remix; menos de 25 fallos | Cat Ears |
| `castillo` | World of Chaos | Menos de 6 fallos (antes, combo completo: 26/12/2026); «Don't touch a single Markov note» | Love Letter (key item) |
| `x3-3` | Future Sound | «Don't miss a single middle note»; combo de 300 | — |

## Quién genera cada uno

| Generador | Mundos | Cómo es el terreno |
|---|---|---|
| `tools/build_main_map.py` | El sitio de cada mundo en la región | — |
| `tools/build_drawn_worlds.py` | Los 19 | Dibujo aprobado por el usuario (`art/overworld_source/terrain/<mundo>.png`). W1, W2, W8, W9, W10, W13 y el Lost World, calcados tile a tile de sus capturas |

- **No usar `build_world1.py`**: es el módulo del que salen la paleta y los troceadores, y escribiría encima el W1 de
  antes. Los decorados de `images/overworld/world1/` (`props`, `fish`, `ladder`) los usan otros mundos: el generador de W1
  los conserva (`keep`).
- **W6 y W7 no se rediseñan**: W6 se queda con su forma de siempre y el mar en medio con su puente; W7, como lo aprobó.
- **Mundos desechados el 13/12/2026**: el W1 de antes (la isla con las canciones), el desierto de W2 y el primer pantano
  (`isle_swamp`, de terreno irregular). Hay una copia local
  en `.claude/mundos-desechados-2026-12-13/`, y el W1 también está en git (`fcf3224`).
- Un mundo con imágenes **nuevas** no se ve en una build ya hecha hasta recompilar (el juego se cierra al abrirlo).
- Ningún generador sobrescribe un mundo guardado desde el editor, salvo con `--force`.

## Avisos esperados de `-check-worlds`

Ninguno.

## Mundos de prueba (no borrar por separado)

## Mundos de prueba

Borrados el 16/12/2026 (decisión del usuario): `test_graph`, `test_subworld`, `test_world2`, `test_hub` (el grafo de la autoprueba
del editor) y `pilot_island` (isla de muestra con tiles de SMW), con sus lanzadores de `tests/`, `tools/build_pilot_island.py` y el
fondo `overworld/backgrounds/smw_sea`, que solo usaba la isla. Si hicieran falta, están en git (commit `96792dc`).

## Reglas

- Al borrar un mundo, borrarlo también de `export/*/windows/bin/assets/shared/overworlds/`.
- **Un nodo con canción se llama como su canción, nunca como el castillo** (regla del usuario, 21/12/2026, para todos los mundos; antes,
  `castillo-final` de W3 se llamaba «Crystal Castle» y llevaba Avulsion). El danmaku de ese castillo puede seguir con su propio título dentro
  (el de Cirno, «Crystal Hollow»).
- **Los nodos «de tierra»** (`smw_dirt_level`, animación `yellow` o `red`) y **las casas** (`smw_house`, `idle`, fps 0): ver cada mundo; en
  W3, `w3-1` y `w3-6` son de tierra amarilla y `w3-4`, de tierra roja; en W2, `w2-3` (Promenade) es una casa (fantasma), y también `w7-2`, `w11-2`, `x2-2` y `x2-3`; `w13-5`, `w14-2` y `w14-7` son de tierra amarilla, y `x2-4`, de tierra roja. En `x1-1` están las setas de `x3-2` en color teja: el fotograma `w1x` de `smw_mushrooms` (una textura suelta nueva no la carga el juego sin recompilar).
- **Las estatuas de Raymond** (él, 29/12/2026): seis en W13 y siete en W14, para que se note de quién es el sitio. Son sus dibujos pequeños del mapa en piedra, sin pedestal y con su sombra, en los sitios que aprobó él (`docs/maqueta_estatuas_*.png`).
  Van como decorados (`overworld/raymond_statue`, `depth: ysort`: BF les pasa por delante o por detrás) y no estorban a ningún nodo ni camino. En **W13** tienen los ojos apagados hasta el incendio, y entonces se les encienden uno a uno, de la más cercana a la hoguera a la más lejana
  (`WorldFire.wake`); en **W14**, siempre encendidos y con una llama azul que se mueve un poco. El dibujo, de `tools/build_raymond_statues.py`. El mapa de la M enseña las de W13 como toque.
- **El punto grande** (`level_dot`, animación `yellow`, o `red` el rojo): amarillo en `w1-6`, `w2-6`, `w3-8`, `w4-5`, `w5-1`, `w8-4`, `w9-7`, `w10-1`, `w11-4`, `w12-3`, `w13-2` y `w13-6`; rojo en `w6-3` y `w7-4`. El usuario quiere repartir
  más el amarillo, y el rojo en menor medida (25/12/2026).
- Qué es pared y qué es suelo: los colores de W1 y W6 los reconoce `OverworldTerrain.classify`; un mundo con otra
  paleta lo dice en su campo `terrain` y el aspecto de sus caminos en `roads` (`overworld-data.md`).
- Un fondo en mosaico necesita fotogramas sin recortar y de tamaño múltiplo del periodo de su patrón.
- Prototipos de mundos futuros (solo imágenes): `art/world_prototypes/` (`build_prototypes.py`). Conservarlos.

## Historial

Hasta la última fila, con los números de antes (tabla de arriba).

| Fecha | Cambio |
|---|---|
| 07/12/2026 | Reestructuración W0-W9 |
| 13/12/2026 | Rediseño de todos los mundos según las imágenes del usuario, W10 y W-1; mapa principal con W1, W2, W4, W5 y W-1 |
| 13/12/2026 | Pantano suelto; W4, con el mar y el puente en medio; a W8 se llega por una tubería verde |
| 13/12/2026 | W1 pasa a ser la pradera y W2, el volcán con agua (se desechan el W1 de antes y el desierto); ruta nueva por el mar a W2 y a W4; mapa principal reorganizado; W1, con niveles de prueba |
| 13/12/2026 | El pantano sale del mapa principal y pasa a ser WA, calcado de su captura; WB nuevo, también aparte; W5 encima de W4, unidos por un puente; en W1, puente del castillo a la casa, nivel en el agua en vez de cruce e islote cuadrado de esquinas redondeadas; tuberías de W2 con los colores cambiados |
| 13/12/2026 | WX nuevo, entre W3 y W8; WA, WB y WX unidos al resto; W9 alargado por la izquierda; W-1 más grande, con dos islas más; castillos del -1 y del 10; árboles sobre los caminos cerrados de W5 |
| 13/12/2026 | WX entra en el mapa principal; islas de W-1 y WX, simétricas; rocas sobre los caminos cerrados de W8; cartel del 10 a la derecha de su castillo |
| 13/12/2026 | WC, WD (en el mapa principal) y Lost World nuevos; WX compacto y más abajo en el mapa; uniones W3 ↔ W4, W7 ↔ WX, W6 → WX → WD → WC → WB → Lost World → W0; los ocho interruptores, con mundo; cuarta tienda de Gaster, en WD |
| 13/12/2026 | W3X nuevo, debajo de W1: la tubería dorada del Lost World ya no va a W0. La partida empieza en la casa azul. WX y W-1 pasan a llamarse W1X y W2X; el castillo de W2X pierde su cartel. Estrellas del Lost World, animadas |
| 13/12/2026 | W0 con 14 tuberías; tubería gris en WA, WB, WC y WD; todas las grises las abre el castillo de su mundo (antes, abiertas al llegar). En WB, un nivel en lugar del segundo castillo; en WC, un nivel nuevo a la entrada y una curva en lugar del estanque |
| 13/12/2026 | Números y nombres definitivos (W4-W14, W1X, W2X, W3X y WL). W7 y W8 unidos a nado; W7 → W11 → W12 → W2X en vez de W7 → W12 → W11 → W2X. La isla de Bowser de W2X sale del mar con un terremoto. Lianas de W12 y niveles de los puentes, ocultos hasta abrirse. Las puertas de llegada ya no están abiertas desde el principio |
| 13/12/2026 | W10, con tres niveles menos (los que tachó el usuario). W3X, con los trazos de W1: contorno de un píxel y sombra de dos. En el Lost World, tres estrellas más: la fila de arriba de la S de «LOST» |
| 14/12/2026 | El montículo y la escalera de W3X, ocultos hasta superar el castillo; entretanto, W1 con su costa entera |
| 14/12/2026 | Música definitiva de los 19 mundos. El grafo se queda como está (decisión del usuario) |
| 16/12/2026 | Borrados los mundos de prueba y la isla piloto |
| 19/12/2026 | W1 con canciones, estrellas, objetos y danmaku; `w1-1` y el anillo pasan a abrirse con todas las estrellas de `w1-2` y `w1-8` |
| 21/12/2026 | W2 con canciones y estrellas (`PLAN_W2.md`); el Green Switch (`palacio`) se abre con todas las estrellas de `w2-5`. Sin danmaku en Cliff Castle todavía |
| 21/12/2026 | W3 con canciones y estrellas (`PLAN_W3.md`): el remix de Glitcher, la nota NOT A ROBOT y las Safety Goggles. Sin danmaku en Crystal Castle todavía |
| 21/12/2026 | Correcciones (bloques 1 y 2 de `PLAN_CORRECCIONES_W1_W3.md`): `w2-3` pasa a casa fantasma; `w3-1` y `w3-6` a tierra amarilla y `w3-4` a tierra roja; el castillo de W3 se llama «Avulsion»; misiones nuevas en W1, W2 (Vivacious 90 %) y W3 (`pre-song-menu.md`); Butcher Vanity pierde las Safety Goggles (el objeto sigue existiendo, sin colocar) |
| 23/12/2026 | W8 y W9 con sus misiones, premios, bloques y mecánicas; el Orange y el Purple Switch se abren con todas las estrellas de `w8-1` y `w9-2` |
| 25/12/2026 | Punto amarillo grande en `w1-6`, `w2-6`, `w3-8` y `w4-5` (repaso del usuario) |
| 25/12/2026 | Repaso del usuario de W6 a W10: punto grande en `w7-4` (rojo), `w8-4`, `w9-7` y `w10-1`; `w7-2` pasa a casa fantasma |
| 25/12/2026 | Repaso del usuario de W11 a Lost World: punto grande en `w11-4`, `w12-3`, `w13-2` y `w13-6`; casas en `w11-2`, `x2-2` y `x2-4`; setas color teja en `x1-1`; la isla de abajo de W1X llega hasta `x1-4`, que lleva la torre suelta (es un castillo: sin Skip Ticket) |
| 25/12/2026 | W0: nodo `tienda`, puesto a mano; oculto hasta que hace falta (`needs`) |
| 27/12/2026 | Sus pruebas de W1, W2, W3 y W1X: la tubería gris de W2 la abre Flintstone; `x1-3` pasa a rojo, con el hueco a W13 como secreto; el camino a W11, secreto de `x1-4`; el puente de `x1-2`, con el pilar entero; fuera tres misiones de carta y cuatro nuevas de plataformas (421 estrellas) |
| 27/12/2026 | Misiones nuevas en Weathergirl y Promenade, elegidas por él: 423 estrellas |
| 27/12/2026 | **Star Road** (`worlds`), idea y dibujo suyos: cinco nodos en anillo y la montaña que lleva a W13; estrellas nuevas en W2X (dos) y W10, y las de W9 y W12 pasan a ir allí |
| 27/12/2026 | Heatwave se queda sin la misión de la carta roja, decisión suya: 422 estrellas. La página para revisarlo todo, `docs/MAPA_DE_MUNDOS.html` (`tools/bat/mapa.bat`) |
| 27/12/2026 | **Uniones nuevas, suyas** (`tools/map_links.py`): W4 y W1X por una tubería naranja (secreto de Crucify); la estrella de W1X en un islote, bajo el puente de Overhead; Dictator, sin secreto, y su punta del Star Road, para W9; cada estrella del Star Road abre solo su camino; la isla morada de W1X, roja, y los dos islotes señalados, 40 px más abajo |
| 27/12/2026 | El Star Road, con la organización de él: Yourself, Dad Battle, Happy Ending, Winter Horrorland y Fate - Gotta Go (seguidas); la montaña, secreto del nodo 5; música del menú de Touhou 8; 429 estrellas |
| 28/12/2026 | Ocho misiones en los nodos 1 a 4 del Star Road: **437 estrellas**. Fate - Gotta Go, secreto hasta llegar a la segunda. Overhead (`x1-2`), nodo rojo que abre el camino a `x1-1`. En W0, rocas (`closesWith`, `overworld-data.md`) donde va la tienda de Gaster, hasta que llega |
| 29/12/2026 | **Los siete nodos rojos que lo abrían todo al ganar tienen ya su camino secreto**; Hellbent y Fate - Gotta Go cambian de mundo (cada una con sus misiones, su premio y su secreto; el nodo se queda con su dibujo y sus caminos); fuera la misión de la carta azul: **436 estrellas**; Casanova 40, Beathoven combo completo y Last Course 10 |
| 30/12/2026 | Choma y Scarlet cambian de sitio; la llave de Thermal Shock (437 estrellas entonces; **432** al acabar el plan, con lo que se quitó después); las estatuas de Raymond en W13 y W14; ganar un nivel con dos salidas abre solo la que va hacia delante (`world-graph.md`) |
| 30/12/2026 | Ochame Kinou en `w1-6`, el nodo de World Is Mine, que sale del mapa y se abre con código (el de Scarlet). Misiones de Konton Boogie, It's Complicated, Fatality, Tetoris y las de la tecla del medio, con sus números o sus palabras nuevas; el total no cambia |
| 30/12/2026 | Misiones de Bikini Horrors y las Rooms: fuera la de los puñetazos de Powerscaling, entra la de los ojos de Barnacles (el total no cambia), y las de Rempalago, Larping, Looping y Choma, con sus mecánicas nuevas |
| 30/12/2026 | La Diplopia pasa a Cornered y el Plan C, a Suffering Siblings; misiones de Demise y de Triple Trouble (siguen siendo 432 estrellas); Demise, sin flechas de bloque |
