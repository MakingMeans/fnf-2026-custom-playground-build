# Plan siguiente: lo que pidió el 20/12/2026

> Estado: **programado el 20/12/2026**, pendiente de su prueba a mano (`BACKLOG.md`). Lo anotó con «todo esto es para que lo anotes para el siguiente plan, no lo hagas ahora»; después dio el visto bueno
> a este plan, a sus cartas y a los bloques, con una condición: «primero haz maquetas de imgs, ya luego cuando te diga cómo me parece comienzas a programar».
> Las maquetas (once láminas), en `.claude/maquetas-plan-siguiente/` (local). Al verlas (20/12/2026): «todo está perfecto, me gustaría que vayas ya trabajando en la implementación», con las
> correcciones de abajo. **Programado el mismo día**: lo que está en cada punto, en su spec (`cards.md`, `items.md`, `gaster-shop.md`, `level-list.md`,
> `title-and-menu.md`, `freeplay.md`, `overworld-data.md`).

## 0. Lo que dijo al ver las maquetas (20/12/2026)

- **Cartas**: los dibujos nuevos de la **naranja, la café, la verde y la azul** no le convencen: proponer otros (maqueta). La amarilla, la roja y la morada, como en la lámina 02.
- **Lista de niveles** (lámina 03, con un dibujo suyo encima):
  - **Pulsar un interruptor da 1 de star power**: su fila lleva una estrella, llena al pulsarlo. W1 pasa de 17 a 18.
  - Los premios, **sin el texto GOT!**: con su color de verdad si se tienen y oscurecidos si no.
  - Los iconos de los niveles **no son sus dibujos del mapa**: son los **iconos de la barra de vida** del rival, los que usaba el Freeplay antes de las portadas. Las que no
    tienen (las de Vocaloid), los de Miku de *Miku Funkin' Project*.
- **Icono del ejecutable**: la **A**, 夜.
- **Portadas del Freeplay**: de acuerdo con las de la lámina 09.
- **Logros**: imitar más el estilo de los dibujos de los logros originales, **trazado y no pixel art**. Los logros de «tal cosa en tal mundo» existirán para todos los mundos:
  su dibujo tiene que distinguirse de los demás (y entre mundos). Quiere verlo.
- Lo demás (tutoriales, inventario, objetos, tienda, combo), como en las maquetas.

### Pendiente de él

1. Cartas: le gusta el estilo sombreado (la café, la naranja C y la verde B). Todas así en `02e-cartas-sombreadas.png`: falta su visto bueno para
   ponerlas. En el juego, la naranja y la café ya sombreadas.
2. Logros: **elegida la versión 2** (07e) y puesta en el juego; sus reglas, en `specs/achievement-art.md`.
3. Dudas 1 a 3 de abajo (cámara, «000» y diálogos del danmaku): no se tocan hasta que conteste.
4. Dónde pide star power algún camino o alguna compra, y cuánto: se programa que se pueda, sin ponerlo en ningún sitio.
5. `PLAN_DANMAKUS.md` (los catorce).
6. Confirmar lo que decido yo para poder programar, apuntado en «Decidido por mí al programar», al final.
> Las cartas y los bloques de flecha van aparte: `PROPUESTA_CARTAS.md`.

Cada punto dice lo que pidió, cómo está hoy en el código y qué habría que cambiar. Lo que empieza por *Propongo* es mío.

## 1. Overworld

| Pedido | Hoy | Qué cambiar |
|---|---|---|
| BF camina un poco más rápido en general, «un aumento ligero» | `walkSpeed` de cada mundo: 48 px/s en casi todos, 60 en W0 y 72 en Lost World | *Propongo* +15 % con un factor en `OverworldState`, sin tocar los JSON de los mundos que guardó él |
| «La cámara no se mueve a lo que se desbloqueó, BF simplemente camina» | Si el camino nuevo se sale de la vista, la cámara va a mirarlo (`revealFocus`) y al acabar BF anda solo hasta allí | **Duda 1**: si describe un fallo o cómo lo quiere |
| La llave de Bad Day se puede conseguir siempre, aunque ya se tenga (aclarado el mismo día) | `SuperBad.spawnKey` no la saca si ya está en la partida (`hasKey`) | Quitar esa condición. Cogerla otra vez no da nada nuevo. |
| Al desbloquear un secreto, ni el sonido de la capa ni el texto de que se encontró: «solo se abre y ya, como pasa con los caminos normales» | Al volver al mapa sale `Secret exit!` en amarillo (`secretMessage`, `showError`) y suena `smw_feather_get`, que es el de la estrella al llenarse (`updateNewStars`), justo antes de abrirse el camino | Quitar el texto. Cuando la estrella abre un secreto, que se llene sin sonido; el camino crece con el suyo de siempre (`unlock`). En las demás estrellas, el sonido se queda como está |

## 2. Tutoriales

Cuatro, en inglés, más completos que el de ahora, y un botón para volver a leerlos.

| | Cuándo sale | Qué cuenta |
|---|---|---|
| 1 | La primera vez que se entra al mapa | Introducción general y cómo funciona el overworld. El de hoy (`OverworldTutorialSubState`, cuatro hojas), ampliado |
| 2 | Al completar la primera canción (Lo-Fight) | La información de las canciones, las misiones, las estrellas y el **star power**, que a veces hace falta para abrir un camino o comprarle algo a Gaster. Recomienda leer las mecánicas antes de jugar |
| 3 | Al pulsar el primer interruptor | Para qué sirven, las cartas del inventario y los bloques de flecha que pueden aparecer en algunas canciones |
| 4 | Al conseguir el primer objeto de un uso | Qué es y cómo se usa |

- *Propongo* que el botón sea una tercera página del inventario, HELP, con los que ya se han visto; los demás, como `? ? ?`.
- El 3 depende de las cartas (ya diseñadas por él) y de los bloques (conceptos suyos, con detalles por definir), en `PROPUESTA_CARTAS.md`.
- En una partida ya empezada, los cuatro salen la primera vez que se dé su momento, aunque ya hubiera superado Lo-Fight.

## 3. Combo y precisión de la nota

Que no estén encima de las flechas ni del recorrido de las notas. **Solo** en las 43 canciones de vídeo del Vocaloid Pack (`vocaloid-video`) y en Let There Be Light, y que se
note poco la diferencia con el sitio de siempre (aclarado el mismo día).

- Hoy salen en el centro (`PlayState.popUpScore`, 35 % del ancho) y esas 43 llevan las flechas siempre en el centro (`VocaloidHUD`): se pisan todas.
- Misma altura y mismo tamaño, corridos lo justo hasta el borde de las flechas. Se mueve `comboGroup`, como ya hacen otros escenarios.
- **Let There Be Light**: a la derecha. En la primera parte, entre los dos grupos de flechas; con las flechas en el centro, a su derecha.
- **Las 43**: a la izquierda o a la derecha según qué lado del vídeo esté más libre, con una tabla por canción sacada de capturas.
- Laughing Fit e Ievan Polkka BF Mix usan el mismo HUD pero no son de vídeo: se quedan como están.

## 4. Freeplay

- **Portadas**: rehacer las que son una captura, con el rival recortado, centrado y su escenario desenfocado detrás, como las de W1. **No tocar las que tienen imagen propia de
  su mod.** Son **71** (`CROPS` sin entrada en `RIVALS`, en `tools/freeplay_stage_covers.py`):

| Grupo | Cuántas | | Grupo | Cuántas |
|---|---|---|---|---|
| Vocaloid Pack | 17 | | Touhou Funkin' | 4 |
| Extras | 13 | | Pibby | 3 |
| Doki Doki Takeover | 9 | | Crossed Out | 3 |
| Mario's Madness | 9 | | Hit Single | 2 |
| Gorefield | 4 | | Funky Murder Night | 2 |
| Entity | 4 | | FNF 2024 Copy-Paste | 1 |

  Las 17 de Vocaloid son vídeos y no tienen al rival en sprites: se escoge el fotograma donde mejor salga, centrado en la cara.
- **Future Sound y Fantasy Girl 01** pasan de Extras al grupo FNF 2024 Copy-Paste (`freeplay.json`).
- **Dificultades**: Red Terror 3 → **4**, Ursed 3 → **4**, Let There Be Light 3 → **6**. También en `tools/song_difficulty.py` y `CANCIONES.md`. Con ellas sube su EXP en W1.

## 5. Let There Be Light

Corregido por él el mismo día (antes había pedido un 40 % y más margen para esquivar):

- El rayo quita el **35 %** de la barra, no el 50 % (`RayAttacks.DAMAGE` 1 → 0,7): de vida llena se aguantan dos seguidos, y el tercero mata por poco.
- La ventana para esquivar **se queda como está** (0,222 s a salvo, 0,102 s de recarga).
- La misión pasa de esquivarlos todos a que **te peguen 5 veces o menos**, de 39. Hoy `dodge` pide cero golpes (`OverworldData.takeStars`): hay que darle un `value`, como a la de
  fallos, y cambiar el texto del menú previo, «Dodge every attack». *Propongo* «Get hit 5 times or less».
- Cada rayo de un doble cuenta por separado. El premio, la nota de PIPIPI CRIES, no cambia.

## 6. Logros

Hoy hay 9, todos los que traía Psych (`Achievements.hx`).

**Cambian**: Perfectionist, del 100 % al **95 %**; What a Funkin' Disaster!, de menos del 20 % a menos del **30 %**. **Se quita** Toaster Gamer.

**Nuevos** (los nombres, en inglés, son propuesta):

| Grupo | Nombre | Cómo se consigue |
|---|---|---|
| Meadow of Harmony | Let There Be Victory | Completar el castillo |
| | Pure Harmony | Todo al 100 %: todas las estrellas y los dos secretos |
| | Untouched Wings | El danmaku del castillo sin que te den |
| | No Fireworks | El danmaku del castillo sin usar bombas |
| Exploración | Welcome to the Warp Zone | Visitar la Warp Zone |
| | Click! | Pulsar el primer interruptor |
| | Open the Box | Usar el primer objeto |
| | Something's Off... | Descubrir el primer secreto |
| Muertes | First Blue Balls | Morir por primera vez |
| | Getting Used to It | Morir 10 veces |
| | Still Standing? | Morir 50 veces |
| | Six Seven | Morir 67 veces |

- *Propongo* contar las muertes en canciones, de mapa y de Freeplay, sin las del danmaku. No hay contador de toda la partida: empieza de cero.
- Los de Meadow of Harmony y los de exploración se dan al entrar al mapa si la partida ya los cumple, menos los dos del danmaku, que no dejaron rastro.
- *Propongo* ordenar la pantalla por grupos: canciones, exploración, Meadow of Harmony, danmaku y muertes. Cada mundo traería después los suyos.

## 7. Danmaku

- **«000 en danmakus»**: **duda 2**. Hoy la puntuación sale con nueve cifras (`000,000,000`) y al acabar con once ceros.
- **«Diálogos danmakus»**: **duda 3**. Hoy son tres frases antes de Daiyousei, distintas con Reimu y con Marisa, y ninguna al ganar.

## 8. Lista de niveles del mundo

Un botón en el mapa abre una pantalla con los niveles del mundo en el que se está, como la «Course List» de *Super Mario 3D World* (la imagen que dio), pero con el estilo de Undertale
del inventario y el menú previo, y con lo nuestro. En inglés.

| Columna | De dónde sale hoy |
|---|---|
| Nombre del nivel y su dibujo (castillo, interruptor, tienda...) | El nodo |
| Estrellas, llenas o vacías | `OverworldData.stars` y `hasStar` |
| Mejor puntuación, precisión y menos fallos | `Highscore` (los tres ya se guardan) |
| Premio: camino secreto, objeto o nota, conseguido o no | El nodo |

- Arriba, el nombre del mundo y cuánto lleva: estrellas y niveles. Abajo, cómo volver.
- Con izquierda y derecha se pasa a los otros mundos, como las flechas de la imagen. *Propongo* que solo salgan los ya visitados.
- *Propongo* que un nivel sin abrir salga como `? ? ?`, y que los que tienen remix enseñen el récord de las dos versiones.
- *Propongo* la tecla **L** (en mando, el gatillo izquierdo), que se pueda cambiar en Controles, y apuntarla en el tutorial 1.
- **Antes de programarla, maqueta** para que la vea.

## 9. Icono del ejecutable

Cambiar el icono de la build, «a lo mejor por una letra japonesa de la intro».

- Hoy son los de Psych (`art/icons/`: 16, 32, 64 y `iconOG`), puestos en `Project.xml`.
- Los cuatro de la intro, 金曜夜奏, ya están dibujados en `images/nightmenu/` (blancos con brillo rosa). *Propongo* **夜**, «noche»: es la de *Friday Night* y la que mejor se lee
  pequeña, junto con 金 («oro», la de viernes). 曜 tiene demasiados trazos para 16 px.
- Sin el brillo y con fondo de color a 16 y 32 px, que si no se emborrona. Se enseñan las opciones a su tamaño de verdad y elige él.

## 10. Tienda y star power

- **Gaster pregunta si está seguro** antes de vender algo al jugador. Hoy comprar es inmediato; solo vender pide ENTER dos veces. *Propongo* YES / NO con el corazón, como al usar
  un objeto, empezando en NO, y que diga cuánta EXP quedará.
- **Star power**: todas las estrellas (misiones) sacadas en el overworld, sumadas. Más adelante podrá **bloquear, de vez en cuando, un camino o una compra de Gaster** hasta tener
  cierta cantidad. Dónde y cuánto, por decidir.
  - Se explica en el **tutorial 2**, el de las estrellas.
  - Los caminos ya saben pedir niveles superados (`needLevels`, con su aviso): lo mismo con estrellas. En la tienda, un mínimo por artículo, que se vea antes de comprar.
  - *Propongo* que un camino ya abierto no se vuelva a cerrar si el star power baja.
  - Hoy W1 tiene 17; los demás mundos, las que salgan al diseñarlos.
  - Se calcula de las estrellas guardadas, más las que den los objetos, que sí hay que guardar aparte. Así una partida ya empezada tiene las suyas.
  - *Propongo* enseñarlo en el inventario junto a la EXP, en la tienda y en la lista de niveles. Con R dos veces se borran las estrellas de ese mundo, así que bajaría.

## 11. Objetos genéricos

Lista suya. Los genéricos se podrán repetir; los especiales son únicos y salen de las estrellas de un nodo. Nombres, precios y de dónde sale cada uno, por decidir.

| Objeto | Qué hace | Hoy |
|---|---|---|
| Cura +10 % | Cada nota cura un 10 % más | Nuevo |
| Daño −10 % | Los fallos quitan un 10 % menos | Nuevo |
| Daño −25 % | Los fallos quitan un 25 % menos | Nuevo |
| EXP +10 % | Un 10 % más de EXP en la canción | Nuevo |
| EXP +25 % | Un 25 % más de EXP en la canción. **Lo escribió dos veces**: duda 4 | Nuevo |
| Aviso de final | Suena el tictac de Touhou 11 cuando quedan 20 s de canción | Nuevo. El sonido ya está: `sounds/danmaku/timeout` |
| Diez fallos gratis | Los primeros 10 fallos no hacen nada: se conservan la precisión y el combo | Nuevo. Duda 5 |
| Vida llena | Se empieza con la barra al 100 % (hoy, a la mitad) | Nuevo |
| 1-Up | Al ir a perder, sigue con media vida | **Ya está**: 450 EXP |
| Level skip | Abre el camino del nivel. No da EXP ni estrella | Nuevo |
| +1 star power | Suma uno | Nuevo |
| Doble o nada | Al acabar la canción, el doble de EXP o nada, con un sonido que dice cuál | Nuevo |
| Nota con un código | Da un código para la pantalla de códigos | Las notas ya están, pero hoy solo salen de un nodo |
| Trajes de Reimu y Marisa | Los cuatro trajes del danmaku | **Ya está**: 750 EXP, uno por tienda |
| Ranura de carta | Llevar dos cartas | **Ya está**: 3000 EXP |

- Los tres últimos no son de usar: se compran y quedan para siempre, sin ocupar sitio en el inventario. El +1 star power, igual.
- Siguen las reglas de hoy: caben ocho, tres en uso a la vez, se gastan al ganar y nada en Freeplay (`specs/items.md`).
- El **level skip** se usa en el mapa, encima del nodo. *Propongo* que abra solo el camino normal, que el nivel quede sin superar para volver a por su estrella, y que no valga en
  los castillos.

**Los especiales que ya hay**, los dos de W1 y únicos:

| Objeto | Qué hace | De dónde sale |
|---|---|---|
| **Sunky's Cereal** | Cura un 2 % de la vida cada segundo | Todas las estrellas de Chocolate Milk |
| **Tarnished Oil** | Cada nota cura un 35 % más | Todas las estrellas de Red Terror |

La nota de PIPIPI CRIES (todas las estrellas de Let There Be Light) es un premio, no un objeto.

## Dudas

1. **Cámara**: ¿quieres que vaya a enseñar lo que se abrió (y ahora no lo hace), o que se quede con BF?
2. **«000»**: ¿quitar los ceros de delante de la puntuación, u otra cosa?
3. **Diálogos**: ¿corregir lo que dicen, hacerlos más largos o poner también al ganar?
4. **EXP +25 %** está dos veces en su lista: ¿la segunda era cura +25 %? Ya hay 10 % y 25 % de daño y de EXP, pero de cura solo 10 %.
5. **Diez fallos gratis**: ¿cuentan para las misiones de fallos (Red Terror pide menos de 30)? *Propongo* que sí cuenten: ningún objeto regala una estrella.

## Decidido por mí al programar (20/12/2026)

Lo que hacía falta para programar y no estaba decidido. Todo se puede cambiar; si algo no te gusta, dímelo con su número.

1. **Duda 4** (EXP +25 % dos veces): el segundo es **cura +25 %** (*Hot Tea*), como en la lámina 05b.
2. **Duda 5**: los diez fallos gratis **sí cuentan** para las misiones de fallos. Ningún objeto regala una estrella.
3. **Objetos genéricos**: los vende Gaster en todas sus tiendas, se pueden repetir y Gaster los compra por la sexta parte, como el 1-Up. Precios: Green Tea 300, Hot Tea 600,
   Plaster 300, Iron Plate 600, Lucky Penny 250, Gold Coin 500, Pocket Watch 100, Eraser 400, Energy Drink 350, Two-Faced Coin 300, Skip Ticket 1500 y Star Shard 2000.
4. **Skip Ticket**: se usa en el mapa encima de un nivel superable sin superar; abre solo su camino normal, el nivel queda sin superar (para volver a por la estrella) y no vale en
   castillos ni interruptores.
5. **Star Shard**: como la ranura de carta, no ocupa sitio: suma 1 de star power al comprarla. Se puede comprar más de una.
6. **Cartas, dudas 1 a 5**: la roja triplica por nota y no por trozo (15 %); con la café, los rayos que esquiva ella cuentan como golpes para la misión de Let There Be Light (la
   estrella no sale regalada), y los que esquiva un bloque café no; la morada pide **8** pulsaciones de ESPACIO, con un medidor encima de las flechas, y se pueden hacer durante
   todo el turno del rival; la azul quita un 10 % de la cura cada cinco fallos, y con 50 las notas ya no curan; el susurro de Gaster de la amarilla de antes **se quita**.
7. **Star power**: estrellas de todos los mundos + interruptores pulsados + Star Shards. Un camino abierto no se vuelve a cerrar. Los caminos y la tienda ya saben pedirlo
   (`needStars` en el editor y `stars` en `items.json`), pero **no lo pongo en ningún sitio**: eso lo decides tú.
8. **Pocket Watch**: suena un tic cada segundo de los últimos 20, bajito (el aviso de tiempo de Touhou 11 al 40 %).
9. **Eraser**: también vale para pulsar sin nota (fallo sin nota) y no para el daño propio de un escenario (rayos, golpes); los fallos que borra sí se cuentan.
10. **Energy Drink**: en las canciones con vida propia (corazones, anillos, estrellas) no hace nada.
11. **Two-Faced Coin**: suena el `extend` de Touhou si sale cara y el «no» del mapa si sale cruz.
12. **HELP del inventario**: un icono por tutorial (mapa, estrella, carta, champiñón); los que aún no han salido, `- - -`.
13. **Bloques**: dejarlos pasar no es fallo y tocarlos no da puntos, combo ni vida; **el bot también los toca** (para las pruebas). Los punteados, sin su
    interruptor, ni se tocan. El negro también va con su interruptor (la carta negra), como los demás. Los sitios: Ursed en los pasos 352, 640, 928 y 1216;
    Red Terror en 900 y 2052 (al empezar la ola y los saltos); Let There Be Light en 1448, 2200 y 2404 (antes del primer rayo tras la escena y de los dos dobles).
14. **Bloque morado**: «su sitio» es donde estaban las flechas al empezar la canción. **Bloque naranja**: cada nota cura lo normal de Psych (0,023).
15. **Carta amarilla**: suena bajito el roce de Touhou si el golpe no cuesta, y un golpe sordo si cuesta el doble. **Naranja**: el aviso suena cada medio segundo con un 10 % o menos.
16. **Carta café**: «la vida no pasa de la mitad» también al curar con objetos. **Morada**: el bloqueo empieza al pasar de una sección tuya a una del rival.
17. **Combo al lado de las flechas**: en las 43 de vídeo, el lado lo dice `tools/vocaloid_combo_side.py` (bordes y piel a cada lado en 16 fotogramas): 15 a la derecha
    y 28 a la izquierda. En Let There Be Light, a la derecha; sigue a las flechas cuando se mueven.
18. **Portadas**: 40 con el rival del chart y su captura muy desenfocada detrás; 17 de vídeo, el fotograma elegido a mano con la cara en el centro. Siguen con la captura
    Atrocity, Termination y Test (el rival no está en sprites), Future Sound (su rival es invisible), las dos Glitcher (salía muy oscuro) y World of Chaos (salía cortado).
    **21/12/2026**: eligió el rival de la partida para esas siete, y ya están (`specs/freeplay.md`).
    Las tres de Sakuya, las tres de Miku y las dos de Siblings y de Monika llevan poses distintas para no repetirse.
19. **Logros**: las muertes se cuentan desde hoy (no había contador antes). Open the Box no se puede dar a partidas de antes (no queda rastro de haber usado un objeto).
