# Overworld: el mapa en juego

> Estado: núcleo probado y commiteado; lo del 05/12/2026 en adelante pendiente de la prueba del usuario · Última revisión: 19/12/2026
> Manual de uso y detalle largo: `docs/OVERWORLD.md` · Formato y validación: `overworld-data.md` · Editor: `overworld-editor.md`

El modo historia es un mapa al estilo Super Mario World, presentado como el de Mario's Madness. BF anda de nodo en
nodo por caminos, entra a niveles (canciones), a castillos (con minijuego danmaku), a tiendas, a submundos y a otros
mapas por salidas, tuberías y estrellas. Al superar un nivel se revelan los caminos que abre.

## Archivos

| Archivo | Papel |
|---|---|
| `source/states/OverworldState.hx` | Runtime del mapa. `buildSprite()`, `buildLine()`, `getDotPositions()` son estáticos y los reusa el editor |
| `source/backend/OverworldData.hx` | Typedefs, carga (`loadCached`), progreso, reglas de apertura, simulación y avisos (ver `overworld-data.md`) |
| `source/backend/OverworldTerrain.hx` | Clasifica tiles por color (suelo, acantilado, nada, contorno) para dibujar carreteras |
| `source/backend/OverworldMusic.hx` | La música del mapa: qué suena y cómo se funde al cambiar de mundo |
| `source/backend/OverworldRegions.hx` | Las regiones: mundos que comparten mar y se ven juntos (`data/overworld_regions.json`) |
| `source/shaders/IrisShader.hx`, `MosaicShader.hx` | Iris (tuberías, mundos) y mosaico (entrar a un nivel) |
| `source/objects/map/MapStorm.hx`, `tools/build_storm.py` | Los truenos de W14 y sus dos sonidos (25/12/2026) |
| `source/objects/MapFilters.hx`, `shaders/MapFilterShader.hx` | Los filtros de W1X, W2X y W3X (23/12/2026) |
| `assets/shared/overworlds/*.json` | Los mundos (catálogo en `worlds.md`) |
| `assets/shared/images/overworld/` | BF (`overworld_bf`), nodos, puntitos, decorados, tilesets, marco `overworld_overlay` |
| `assets/shared/sounds/overworld/` | `move`, `unlock`, `wrong`, `back`, `pipe`, `smw_feather_get`, `quake` (el terremoto; hecho por `tools/build_quake_sound.py`) |
| `assets/shared/music/overworld/<mundo>.ogg` | Música de cada mapa (Touhou; bucles en `music/loops.json`, silencio inicial que se salta en `music/starts.json`) |

Enganches en el motor (buscar `OverworldState`): `TitleState`, `MainMenuState` (Story Mode), `MasterEditorMenu`,
`PlayState.endSong`, `PauseSubState`, `GameOverSubstate`, `FreeplayState`. Ver `engine-changes.md`.

## Tipos de nodo

| Tipo | Qué hace |
|---|---|
| `level` | ENTER = el menú previo de su canción, con sus estrellas (ver `pre-song-menu.md`). Con `danmaku`, la primera vez PLAY lleva antes al danmaku (ver `danmaku.md`). Si su imagen es un interruptor, lleva a la sala del botón (ver `cards.md`) |
| `world` | Castillo o submundo: entra al mundo `world` (se apila en `worldStack`). Superado = todo lo de dentro superado |
| `empty` | Paso o cruce, sin acción (ENTER no hace nada ni suena). Sin imagen = invisible |
| `exit` | Al pisarlo: sin `world`, sale del submundo; con `world`, transición lateral a ese mundo (entra andando por la salida de vuelta, `arrivalPlan`) |
| `warp` | ENTER: va al `warp` pareja del mundo `world` (`warpArrival`). Estrella (imagen con "star") o tubería |
| `shop` | ENTER: la tienda `shop` (ver `shops.md`) |
| `door` | Paso cerrado con `key` (ya no se usa en ningún mundo) |

## Comportamiento

**Truenos de W14** (25/12/2026, los pidió él; `MapStorm`)

- Cada 9 a 16 segundos (al azar) cae un rayo por el cielo, detrás del terreno y del castillo, el mapa se ilumina con dos destellos seguidos y el trueno suena un poco después. Uno de cada tres es lejano: solo un resplandor suave y el retumbo.
- **Suena siempre el trueno de Super Mario World** (él, 28/12/2026; `smw_thunder1` de Mario's Madness; antes salía uno de tres). El lejano es ese mismo, más lento y sin agudos. Suenan fuertes, unos 8 dB por encima de la música de W14, y **la música no baja** (él, 25/12): el volumen va en el propio archivo (`LOUD` en `tools/build_storm.py`).
- El rayo se dibuja nuevo cada vez, píxel a píxel, en uno de seis sitios del cielo (`SKIES`); no repite el anterior. Para otro mundo, añadir ahí sus sitios.
- Con «Flashing Lights» apagado no hay destellos, solo un resplandor lento. No cae ninguno con una pantalla encima, durante un evento ni al entrar en un nivel. No depende de los shaders.
- Prueba: `-storm <s>` deja un rayo parado en ese segundo suyo (0,03, primer destello; 0,2, el segundo; 0,32, apagándose).

**Filtros de mundo** (23/12/2026, maquetas `.claude/maquetas-filtros/`)
- W1X, atardecer (cambio de paleta color a color; los nodos amarillos y rojos, igual). W2X, niebla escarlata (rampa de color más niebla tramada
  que se mueve, con un claro alrededor de BF, que va por encima). W3X, color frío y nieve cayendo. W8, sin filtro.
- Van según el mundo en el que está BF: al cruzar andando entran o salen en 1,1 s (la fuerza se conserva entre un mapa y otro); al llegar de
  otra forma ya están puestos. Solo cubren la ventana del mapa, no el marco ni la cabecera. Con los shaders apagados no hay filtro, como el mosaico.
  Con `-fullmap` se quitan. El mosaico de entrar a un nivel se aplica encima.
- **Al explorar, el filtro sigue a la vista** (24/12/2026, él): manda el mundo que se está mirando y no el de BF, con la misma transición suave al entrar y al salir (de W1 a W1X sube; de W1X a W1 se va).

**Movimiento y cámara**
- Teclas propias del mapa (Opciones → Controles → OVERWORLD, 14/12/2026): andar, confirmar, cancelar, explorar e inventario (`ow_*`).
  De fábrica, flechas o WASD, ENTER, ESC, C o TAB, e I.
- BF va al nodo contiguo en esa dirección por el camino. Un nodo cerrado no deja pasar (`wrong`).
  En `tryWalk()`, un camino hacia un nodo cerrado nunca le quita la dirección a uno abierto.
- BF anima a 6 fps (`BF_FPS`) y anda a `walkSpeed` (48 en todos los mundos). Parado camina en el sitio
  (`idleAnim()` = `walk_down`, lo pidió el usuario). Recorre cada camino según `move`: `walk`, `swim` (nada donde no
  hay decorado debajo) o `climb`.
- BF se centra por lo que se ve de su dibujo (`bodyCenterX/Y`), recolocado cada fotograma.
- Cámara: zoom 3-4, solo dentro de la ventana del marco (`VIEW_X/Y/W/H` = 307, 99, 666, 498). Lo que puede enseñar lo
  da `viewArea`: la región entera, el campo `camera` del mundo (222x166 = una pantalla fija) o el mapa. Si cabe en
  pantalla por un eje, se centra.
- **Modo explorar** (07/12/2026): con `ow_explore` (C o TAB; mando Y o stick derecho; se cambia en Controles,
  sección OVERWORLD) BF se queda quieto y las flechas mueven la cámara (`EXPLORE_SPEED` = 140 px/s) sin salir de lo
  que puede enseñar (`clampExplore`, los límites de `viewArea`: en el mapa principal, todas las islas). La misma tecla o BACK vuelve a BF. Sin
  texto (petición del usuario): cuatro flechas pixeladas (blancas con contorno negro) en el centro de cada borde de la
  vista, con vaivén; la de un lado se esconde cuando la cámara ya no puede ir hacia allí (`buildExploreArrows`,
  `placeExploreArrows`). Solo se entra parado. Donde la cámara no tiene al menos 16 px por recorrer (los mundos de una
  pantalla fija) la tecla no hace nada, ni suena (13/12/2026, petición del usuario; `canExplore`).
- **El mapa** (25/12/2026): con `ow_map` (M; mando, gatillo derecho) se abre el de todos los mundos, con rutas y pistas: `world-map.md`.
- **Eventos** (25/12/2026): nueve escenas cortas que saltan una vez al andar por ciertos caminos: `map-events.md`.
- **Música entre mundos** (13/12/2026, petición del usuario): la que suena se apaga en 0,9 s y la nueva entra en 1,2 s, sin
  corte (`OverworldMusic.play`). Al cruzar andando se funden a la vez; si la pantalla se cierra (tubería, estrella, salida
  con iris) la vieja se apaga mientras (`leaveFor`) y la nueva entra al llegar. Con la misma música en los dos, sigue.
- **Al abrirse una tienda** suena `overworld/shop_open`, el de Mario's Madness al abrir Golden Land (desde el 30/12, solo su último golpe, 2,4 s y más fuerte, y también en la tienda de Gaster de W0; entero, en `art/sounds/`), y **al cumplir una misión**, `overworld/star`, el de entrar en un cuadro de *Super Mario 64* (el archivo lo dio él; dura 2,4 s y, si se llenan varias estrellas seguidas, cada una corta el de la anterior) (27/12/2026).
- Las tuberías no suenan (07/12/2026, el usuario quitó su sonido); la estrella, con el de la pluma de SMW.
- Tiendas sin `key`: se ven como las de llave (blanco → `unlock` → `open` al verse su camino).

**Rocas o árboles sobre los caminos cerrados** (13/12/2026, petición del usuario: rocas en W2 y W4, y árboles en W7)
- Si el mundo tiene `rocks`, cada camino cerrado y cada nivel cerrado van tapados por rocas (`findPathRocks`). En el agua solo
  si `rocks` trae dibujos para ella (`water`): W2 ya no los lleva, a petición suya. No pisan los caminos abiertos, las tuberías, los castillos ni las paredes (el 27/12/2026 se probó a que tampoco taparan casas y él lo revirtió); los caminos que salen
  a otro mundo no llevan, salvo que la salida la abra un nivel de aquí (la de W7 a W8). En una orilla, la roca se mete hacia tierra para no asomar sobre el agua o la lava. Con `skip` se
  dejan zonas sin ninguna.
- Al revelarse el camino, cada roca se deshace en humo cuando llega a ella (`breakRocksUnder`); si se salta la animación,
  todas a la vez (`breakOpenRocks`). No se guardan: salen de qué caminos están abiertos. También se ven desde los mundos
  vecinos.

**Regiones** (13/12/2026)
- Los mundos de una región son archivos aparte con su progreso, pero se dibujan juntos en su sitio
  (`buildNeighbours`: los demás, quietos, con sus caminos abiertos y niveles superados) sobre el mismo mar.
- Entre dos de ellos unidos por un `exit` se pasa andando, sin transición (`crossing`: se conservan la cámara, las olas
  y el paso de BF). Hoy, W1 ↔ W2, W1 ↔ W6, W6 ↔ W7, W7 ↔ W8, W1X ↔ W8 y W3X ↔ W1. El camino entre los dos se ve cuando está abierto por los dos
  lados y, además, en el otro mundo hay un camino abierto hasta la puerta (`exitBackOpen`): así no se ve media ruta a un mundo
  al que aún no se ha llegado.
- Un mundo de una región no lleva nada a cuestas para los demás: sin `overworld_regions.json`, cada uno se ve solo.

**Terremoto** (13/12/2026, petición del usuario: la isla de Bowser de W2X no se ve hasta desbloquear su camino)
- Los decorados con `opensWith` no están hasta que se abre ese nodo (`nodeShown`, `prepareRise`). Al volver de superar el nivel que lo
  abre (`x2-5`), antes del revelado (`prepareQuake`, `updateQuake`, constantes `QUAKE_*`): la música baja (`OverworldMusic.duck`), el
  mapa tiembla a saltos de un píxel suyo (`draw`), BF se gira a mirar y la cámara va hacia allí; desde los 2 s salen las rocas, una
  a una y con salpicaduras (`splashAt`); de 5,6 a 10,2 s sube la isla, recortada por el agua, y acaba en un golpe. A los 11,6 s
  (`endQuake`) vuelve la música y crece el camino. No se puede saltar. Solo pasa una vez; después, la isla está siempre.
- Igual con el montículo de W3X (14/12/2026, petición del usuario): hasta superar el castillo no se ven ni él ni la escalera que baja a W1.
  Es suelo, no un decorado cualquiera (`depth: ground` + `opensWith`): `risingLand` lo apunta en el terreno (`OverworldTerrain.rising`)
  para que el camino sepa que anda sobre él. Un decorado con `closesWith` hace lo contrario: está hasta que ese nodo, de este mundo o de
  otro (`mundo::nodo`), se abre (`decorGone`). Es la costa entera de W1, que tapa el hueco de la escalera.

**Apertura y revelado**
- Un nodo se abre por `unlocked`, por los `unlocks` (o `secretUnlocks`) de otro superado, por `needLevels`, por la
  pareja abierta (los warps y las salidas que nadie abre en su mundo, y los pasos con un nivel en cada orilla; la teoría, en `world-graph.md`) o por su llave (`key`). Un camino se ve si sus dos
  nodos están abiertos y, si tiene `unlockedBy`, cuando ese nodo está superado (con `secret`, por su salida secreta; con
  `*`, cualquiera de sus dos puntas).
- Los nodos cerrados se dibujan igual; lo que se oculta es el camino (como SMW). Dos excepciones (13/12/2026, petición del usuario en
  W12): un nivel en medio de un puente sin abrir no se ve hasta que el puente llega a él (`onBridge`, `showBridgeNodes`: `w12-5`,
  `w2-2`, `w4-6` y `x1-2`), y las enredaderas de `roads.vine` crecen con su camino (`addVineSlice`).
- Primera victoria de un nivel → `pendingReveal`: los caminos nuevos crecen puntito a puntito en oleadas desde nodos
  ya abiertos (`prepareReveal`), con `unlock` + humo cada 2 trozos. **La cámara se queda con BF**, también con un
  secreto o dos caminos a la vez (él, 21/12 y 26/12/2026); solo se va en un evento: el terremoto, los eventos del mapa y el puente. Al acabar, BF anda solo al nodo recién abierto (`pickAutoWalk`: la salida normal antes que la
  secreta, nunca a un `exit`).
- Salida secreta: con `missions`, tener todas las estrellas del nodo. Sin ellas, `secretMode` `fc` (≤ `secretMisses` fallos), `accuracy` (≥ `secretAccuracy` %) o `song` (la decide
  la canción con `OverworldState.songSecret`; chaos con las 7 esmeraldas).
- Niveles superados: cambian a `animDone` si lo tienen; si no, no cambian (SMW). En world1, amarillos y rojos (con
  salida secreta).

**Entrar y volver**
- Entrar a un nivel (PLAY en el menú previo): BF hace `level start`, la música se apaga en 0,7 s, mosaico 1→20 y fundido a negro a saltos, y
  la canción al segundo. No suena nada (pedido del usuario). Sin shaders, sin mosaico.
- Volver de una canción (fin, pausa o game over): el negro se aclara a saltos y la música del mapa entra en fundido.
  No suena `freakyMenu` (`backToOverworld`). Al perder no hay game over del mapa: se vuelve sin más.
- Superar un nivel da EXP, con su pantalla: la de la canción la primera vez y el 20 % las siguientes (ver `pre-song-menu.md`).
- Las estrellas nuevas salen una a una junto al nombre del nivel, antes de crecer los caminos, y después el cuadro del objeto si lo da (`items.md`).
- **Caminos que acaban en otro lugar** (nodo `exit` con mundo destino, 21/12/2026): BF no se vuelve de frente al llegar al final (no se llama a
  `idleAnim`); cruzando de región se corta con un fundido de dos saltos de 0,1 s (`quickFade`, `fadeClose`/`fadeOpen` con `fadeSteps()`) en vez del iris de
  0,5 s, y en el mundo de destino BF aparece ya andando hacia el primer nodo (`updateFacing` en `buildMap`, no en idle). Dentro de una región sigue el
  cruce de `crossTo` sin iris ni fundido. Las salidas sin destino (vuelta al castillo) conservan el iris.
- Tuberías (`pipeExit`/`pipeArrival`): saltito, se hunde recortado por la boca (`pipeMouthY`), iris; al llegar sale.
  Estrellas (`starExit`/`starArrival`): gira con la pluma, vuela, fundido a saltos; al llegar baja girando.
- Salida o warp a un mundo que no existe: aviso y BF vuelve al nodo de antes (`failExit`).

**Inventario, interruptores y tutorial** (14/12/2026): en `cards.md`.

**Menú y reinicio**
- ESC abre el menú principal (`menuFromMap = true`); Story Mode vuelve al mismo mapa y nodo. No saca de un submundo.
- ~~R dos veces~~: quitado el 21/12/2026 (lo pidió él); `resetWorldProgress` solo lo usa `OverworldPlaytest`. Antes: reiniciaba el mundo actual y sus submundos (`worldTree`), quitaba las
  llaves que abren algo en ellos, olvida sus estrellas, sus tiendas y sus castillos de danmaku. No toca la EXP ni vuelve a dar los objetos únicos.
- Mapa sin nodos abiertos: BF vuelve al padre o al mundo por defecto (`escapeClosedWorld`), salvo probando desde el
  editor.

**Dibujo**
- Orden por altura (`sortDepth`): decorados con `depth` ('' auto, `ground`, `ysort`; `front` = delante), puntitos por su centro,
  caminos por su centro sin pasar de su borde de arriba + `NODE_BIAS` (`roadKey`: así nunca tapan la base de un nodo), nodos por su base; BF por encima de todo nodo/camino que solape su recuadro. `gb_void` va
  encima de todo menos de BF: en cuanto BF lo toca, va por encima (`isOverlayNodeImage`; 07/12/2026).
- Decorados quietos horneados en una imagen por tramo al cargar (`bakeStillSprites`); con `bgTile` el fondo es un
  `FlxBackdrop`. El terreno de cada mundo se pinta una vez y se guarda de una pantalla a otra (`paintedTerrain`, 13/12/2026:
  montar miles de tiles de la región en cada cruce se notaba como un tirón; 430-630 ms por cruce en debug). `camGame.pixelPerfectRender = true`.
- Carreteras (`road`): franja beis recortada al suelo, escalera de SMW en acantilados (`smw_ladder` en paredes
  marrones, `smw_holds` en las de piedra: `isStoneCliff`; peldaños centrados en el tramo), puntitos (a nado) o puente de SMW en el agua, la lava o el
  aire, según `OverworldTerrain` (07/12/2026: `smw_bridge_h` en horizontal, `smw_bridge_v` en vertical; un tramo sin
  suelo con algo de agua o aire es puente entero, uno solo de acantilado es escalera). Pilares y peldaños nunca
  cortados (se acaban en la orilla). Se revelan con el camino. BF anda por los puentes (`bridgeCells`) y solo trepa en las escaleras. Sobre un puente de
  tablones pintado en el terreno (`BRIDGE`, mapas viejos) no se pinta nada. `style: rainbow` = Star Road.
- Un mundo con paleta propia dice en `terrain` qué es pared y en `roads` el color de sus caminos, puentes y agarres
  (`overworld-data.md`). `roads.bridges` = paso elevado: se dibuja encima de todo y BF pasa por debajo si va por el otro
  camino (`OVERPASS_KEY`, `isUnderpass`; el de W7). Zonas `vine` del terreno: BF trepa sin escalera encima (W12, donde la enredadera la pinta
  `roads.vine`, y W9).
- Estructuras (tuberías, castillos menos el de Bowser, casas, palacios): su base justo bajo los pies de BF y una
  plataforma redonda como la de un nivel, radio 9 y 2 px más arriba, que asoma alrededor de su base (07/12/2026). Estrellas: 3 px más arriba que el centro.
- Sonidos: ENTER en lo que no es un nivel (cruces, puertas, warps o mundos que no existen, tiendas sin tienda) no
  suena; los avisos de texto se quedan. Las tuberías no suenan al entrar ni al salir.
- Marco de SMW (`overworld_overlay`), nombre del nivel arriba con `smwWORLDS.ttf` (`????` si está cerrado) y a su lado sus estrellas, contadores
  CLEARED/SECRETS abajo (SECRETS, solo si cabe) con `mario2.ttf` y, a la izquierda, el número y el nombre del mundo (`addBorderText`, 13/12/2026). Sin ayudas de teclas.

## Invariantes (no romper)

- El ID de un nodo solo se renombra si queda libre; `#` no vale en IDs (lo usa la partida: `#secret`, `#key`).
- Caché de imágenes del mapa (`framesCache`): validar con `!isDestroyed` y `FlxG.bitmap.get(key) == parent`.
  PlayState libera las imágenes del mapa al empezar cada canción (si no, textura arcoíris al volver).
- `savePosition` no guarda nodos cerrados; `-shot` no guarda la posición.
- Todo lo que ve el jugador, en inglés.
- Una sola tubería gris (`pipegray`) por mundo, la de W0, y la abre el castillo del mundo; las que van a otros mundos son verdes.
- `paintedTerrain` devuelve terrenos compartidos (`shared`): quien los usa no los destruye.

## Cómo se prueba

`-overworld <mundo> [-from <mundo> | -warp-from <mundo>] [-shot [-shotat s] [-walk dir] [-warp] [-reveal <nodo>] [-fullmap [-region] [-from-row <fila>]] [-explore]]`,
`-inventory [n]`, `-tutorial [hoja]`, `-check-worlds`, `play.bat -overworld <mundo>`, `tests/test-world1.bat`. Capturas solo con copias `zz_` si hace falta progreso.
Ver `docs/guides/testing.md`.

`-shot` y `-snap` dibujan por software: con un filtro de mundo (W1X, W2X, W3X) la ventana del mapa sale negra, y con imágenes subidas a la gráfica
pueden salir iconos con basura o cerrarse el juego. Para esas pantallas, capturar la ventana con PrintWindow. `-press` cuenta el tiempo dentro del juego
(unos 5 s detrás del reloj desde que se abre).

## Historial

Resumen en `docs/history/CHANGELOG.md`. Hitos: mapa (13/09/2026), submundos/salidas/revelado (10/11), warps (12/11),
reglas avanzadas e iris (13/11), world1 y estrellas/tuberías (14/11), llaves y tienda (15-16/11), orden por altura
(16/11), estilo Mario's Madness y mundos 2-7 (05/12), reestructuración W0-W10, mundos visitados y modo explorar (07/12),
puentes de SMW que se revelan con el camino y estructuras a los pies de BF (07/12), mapa principal con varias islas,
pantallas fijas y colores de camino por mundo, fundido de la música entre mundos (13/12),
puertas cuya pareja es del otro tipo (`arriveFrom`, 13/12),
terremoto, enredaderas y niveles de puente que salen con su camino, nombre del mundo en el marco (13/12),
teclas propias, inventario, interruptores, tutorial y montículo de W3X escondido (14/12).
