# Overworld: formato, partida y validación

> Estado: probado y commiteado (ampliado hasta el 05/12/2026); `overworldVisited` (07/12/2026), `camera`, `terrain`, `roads` y regiones (13/12/2026) y estrellas (19/12/2026) sin probar · Última revisión: 19/12/2026
> Formato comentado campo a campo: `docs/OVERWORLD.md`, sección "5. Formato del JSON"

Todo lo que es dato del mapa: el JSON de cada mundo, lo que se guarda en la partida y las comprobaciones que avisan
de mundos mal montados. La lógica vive en `source/backend/OverworldData.hx`.

## JSON de un mundo (`assets/shared/overworlds/<mundo>.json`)

- **Raíz**: `displayName`, `bg`/`bgAnim`/`bgFps`/`bgTile`, `music`, `zoom`, `gridSize`, `startNode`, `player`,
  `walkSpeed`, `nodes`, `paths`, `sprites`. Opcionales (13/12/2026):
  - `camera` `[x, y, ancho, alto]`: lo que puede enseñar la cámara. Con 222x166, una pantalla fija.
  - `terrain`: `cliffs` y `edges` (colores `RRGGBB` de paredes y contornos; lo demás opaco es suelo y lo transparente,
    agua o aire) y `zones` (`{x, y, w, h, kind}`: `vine` se trepa, `planks` se anda, sin dibujar nada encima). Sin
    `terrain` manda la regla general de `OverworldTerrain.classify`.
  - `roads`: `color` de la franja, `bridge` y `holds` (imágenes del puente horizontal y de los agarres), `zones`
    (rectángulos con otro color), `bridges` (`[x, y, ancho, alto]`: puentes elevados sobre otro camino) y `stone` (igual: donde
    se trepa por agarres en un mundo que lleva escaleras, como de W1 al islote de W3X).
    `vine`: la imagen de una enredadera, que se dibuja en las zonas `vine` y crece con su camino (W12).
  - `rocks`: lo que tapa los caminos cerrados: rocas en W2 y W4, árboles en W7. `image` (atlas) y qué animaciones van en el suelo
    (`land`) y en el agua (`water`; sin ellas, en el agua no hay nada); `spacing`, cada cuántos píxeles (13); `skip`,
    zonas `[x, y, ancho, alto]` donde no va ninguna. Cómo funcionan: `overworld-map.md`.
- **Nodo**: `id`, `x`/`y` (centro, en píxeles del mapa), `type` (`level|world|empty|exit|warp|shop|door`), `image`,
  `anim`, `animDone`, `fps`, `name`, `song`, `week`, `difficulty` (no se usa: todo es Hard), `world`, `unlocked`,
  `unlocks`, `needLevels`, `secretUnlocks`, `secretMode` (`fc|accuracy|song`), `secretMisses`, `secretAccuracy`,
  `key`, `shop`, `danmaku` (el nivel que se juega antes de su canción hasta ganarlo desde el mapa; con la misión `danmaku`, da una estrella), `remix` (la otra versión de su canción), `mechanics` (29/12/2026: las que su canción solo lleva en el mapa; las suma el menú previo), `nextSong` (27/12/2026: otra canción que va detrás de la suya sin pasar por el mapa; las estrellas, la EXP y el menú previo cuentan las dos; el editor no lo enseña, pero lo conserva; con él van `together`, la dificultad del conjunto cuando ya se sabe que son dos, y `before` en una misión, lo que se lee hasta entonces: `backend/SecondSong`, 28/12/2026), `missions`
  (`[{type, value, key, id, text}]`: sus estrellas además de la de superarlo; `id` opcional para dos del mismo tipo; `text` opcional, en inglés, si el de su tipo no vale; `pre-song-menu.md`), `item` (lo que da con todas; `items.md`), `keyItem`
  (23/12/2026: el id de un key item que da con todas, en vez de `item`; `items.md`. El editor no lo enseña, pero lo conserva), `needStars`
  (20/12/2026: además de lo que lo abra, cerrado hasta tener ese star power; en el editor, «Star power»), `pair` (en un `warp` o un `exit`: el `id` de su pareja en el mundo `world`; solo hace falta si
  entre los dos mundos hay más de una puerta, o si la pareja es del otro tipo: una tubería que sale por un camino).
- **Camino**: `a`, `b`, `points` (curvas), `dots`/`dotAnim`/`dotSpacing`, `unlockedBy` (un nodo, o `*`: cualquiera de las dos puntas), `secret`, `secretFrom` (29/12/2026; con `*`: desde esa punta hace falta su salida secreta y desde la otra basta con superarla), `road`, `move`
  (`walk|swim|climb`), `style` (`''|rainbow`).
- **Decorado**: `image`, `anim`, `fps`, `x`, `y`, `flipX/Y`, `scale`, `alpha`, `front`, `depth` (`''|ground|ysort`),
  `piece` (id de pieza: varios decorados que se mueven juntos en el editor), `opensWith` (id de un nodo: el decorado no está hasta que
  ese nodo se abre, y entonces sale del mar con un terremoto: `overworld-map.md`; con `depth: ground`, es suelo del mapa),
  `closesWith` (id de un nodo, o `mundo::nodo`: el decorado está hasta que ese nodo se abre). `checkWorld` avisa si ese nodo no existe.
- `needs` de un nodo (`gaster_moved`): el nodo y sus caminos no existen hasta que pasa eso en la historia (`OverworldData.dropHidden`), y entonces la cámara fija crece hasta él.
- Un tile pintado es un decorado con `anim` = nombre exacto del fotograma.
- Campos nuevos siempre con valor por defecto (`applyDefaults`): los JSON viejos siguen valiendo.
- El editor guarda en dos sitios: `export/<build>/windows/bin/assets/shared/overworlds/` y el repo.
  `tools/bat/sync-overworlds.bat` copia de la build al repo.

## Regiones (`assets/shared/data/overworld_regions.json`)

`{"<región>": {"width", "height", "worlds": [{"world", "x", "y"}]}}`: mundos que comparten mar y dónde cae el (0, 0) de
cada uno. La lee `OverworldRegions` y la escribe `tools/build_main_map.py`. Las copias de prueba `zz_<mundo>` ocupan el
sitio del mundo de verdad.

## Partida (`FlxG.save.data`)

| Clave | Contenido |
|---|---|
| `overworldProgress` | `"<mundo>::<nodo>"` superado; `#star-<misión>` cada estrella que no es la primera; `#secret` salida secreta; `#key` nodo con llave ya abierto; `#skip` (20/12/2026) camino abierto con el Skip Ticket sin superar el nivel; `#stars` nodo con `needStars` ya abierto (para revelarlo una vez) |
| `overworldPosition` | Mundo, nodo y pila de submundos donde está BF |
| `overworldKeys` | Llaves que se tienen |
| `overworldVisited` | Mundos en los que ha estado BF (lo apunta `OverworldState.savePosition`; las partidas viejas cuentan también los mundos con algo superado: `isWorldVisited`) |
| `overworldXP`, `overworldXPGiven` | EXP y canciones que ya la dieron la primera vez (`song::<canción>`; repetirlas da el 20 %) |
| `items`, `itemsGiven` | Inventario de objetos y nodos que ya dieron el suyo (`items.md`) |
| `keyItems` | Los key items que se tienen (`items.md`) |
| `songMisses` | Mejor número de fallos de cada canción (`Highscore`) |
| `cards`, `cardsEquipped` | Cartas que se tienen y las que se llevan puestas (ver `cards.md`) |
| `gasterItems` | Lo comprado a Gaster (`outfit_<jugable>_<traje>`: trajes del danmaku) |
| `overworldTutorial` | El tutorial de la primera vez ya ha salido |
| `overworldTutorials` | Los otros tutoriales que ya han salido (2 a 4: `cards.md`) |
| `scenesSeen` | Canciones cuya escena de entrada ya se ha visto (Fight or Flight; `OverworldData.firstScene`) |
| `starShards` | Star power comprado a Gaster (Star Shard); se suma al de las estrellas (`starPower`) |
| `overworldNumbering` | 2 = ya convertida a los números del 13/12/2026 (abajo) |
| `danmakuDone/Cleared/Seen/HiScore/Player` | Danmaku (ver `danmaku.md`) |
| `gottenCodes`, `codeSongs`, `codeNotes` | Códigos usados, canciones que abrieron y notas encontradas (ver `codes.md`) |

La debug y la release comparten partida (`funkin.sol`). El juego la reescribe al salir.

**Las pruebas no la escriben** (14/12/2026): en un arranque de prueba (`-mute`, `-shot`, `-check-worlds`, `-playtest`: `Main.isTestRun`), `TestSave.isolate` cambia la
partida por una copia en memoria nada más abrirla, así que leen la del usuario pero no guardan nada, tampoco al salir.

**Cambio de números (13/12/2026)**: al arrancar, `Main` llama a `updateNumbering` una sola vez (marca `overworldNumbering`), que pasa a
los nombres nuevos el progreso, los mundos visitados, la EXP dada, la posición y las tiendas (`RENAMED_WORLDS`, `RENAMED_LEVELS`,
`RENAMED_SHOPS`, `RENAMED_PIPES`). Los arranques de prueba (`-mute`, `-shot`, `-check-worlds`, `-playtest`) no convierten nada;
`-check-worlds` enseña cómo quedaría, sobre una copia.

## Reglas de apertura (funciones clave)

- **Star power** (20/12/2026, idea del usuario): cada estrella de cualquier mundo da 1, y los interruptores dan una (la de pulsarlos), más las
  Star Shards (`starPower`, `worldStars`). Un nodo con `needStars` no se abre hasta tenerlo, aunque se haya superado lo de antes; Gaster lo usa
  también para lo que vende (`shops.md`). Dónde se pone, lo decide el usuario: hoy ningún nodo lo lleva.
- Un nivel con `#skip` abre lo que abriría superado (`opensNormal`), pero sigue sin superar: no cuenta para `needLevels`, el castillo ni el 100 %.
- `isUnlocked(...)` → `openedInWorld` (+ `partnerOpen`, con `loadCached`: la pareja abierta **y su mundo
  ya visitado**, `isWorldVisited`; y, si es una salida, con un camino abierto hasta ella: `doorReached`), `isKeyed`, `needLevels`
  (`completedCount`, que no cuenta los `world` de vuelta: `isBackLink`).
- Qué se abre desde el otro mundo (`opensFromPartner`): un `warp`, siempre; un `exit`, solo si en su mundo no lo abre nadie
  (la puerta por la que se llega, como la ciudad de W1X) o si la de allí también la abre un nivel: un paso con un nivel en cada
  orilla, como el río entre W3 y W6, que abre el primero de los dos que se supere.
- **Las puertas de llegada no llevan `unlocked`** (13/12/2026), tampoco las tuberías y las estrellas: las abre su pareja. Si no, al llegar
  a ese mundo por otro lado se podría cruzar hacia atrás y salir en un sitio cerrado. La única que lo lleva es `salida-w8`, en la isla
  de W1X. Lo comprueba `tools/world_graph.py` (`world-graph.md`).
- `partnerOf(mundo, nodo)`: la puerta de allí por la que se sale: la de `pair`, sea `warp` o
  `exit`, o, si no hay, la primera del mismo tipo que vuelva a este mundo.
- `isPathUnlocked` (para `unlockedBy`/`secret`), usado en `isPathOpen`, `tryWalk`, `arrivalPlan` y las simulaciones.
- `isNodeCompleted`: un `world` cuenta como superado si su mundo está superado (`isWorldCleared`, recursivo; los
  nodos que vuelven a un padre son salidas y no cuentan).
- `canBeCompleted`: `level` con canción, `world` con destino, `door`/nodo con llave si se tiene la llave.
- `lockedSongs()`: canciones de niveles aún cerrados y remixes sin superar su normal (el Freeplay las esconde).
- `danmakuStar(node)`, `takeDanmakuStar(world, node)` y `migrateDanmakuStars()` (22/12/2026): la misión `danmaku` («Beat the danmaku») de un castillo con `danmaku`. Clave de progreso
  `mundo::nodo#star-danmaku`. La apunta `DanmakuState.win` al ganar desde el mapa (nunca desde EXTRAS) y `stars()` la pone **la primera**; `takeStars` no la da. La migración (Main, tras abrir la
  partida y una sola vez: marca `danmakuStarsMigrated`) da la estrella a los castillos con `danmakuDone`. `-check-worlds` avisa de una misión `danmaku` en un nodo sin `danmaku` válido.
- `raymondStar(node)` y `takeRaymondStar(world, node)` (24/12/2026): la misión `raymond`. En un nodo que la tiene, `opensNormal` abre sus `unlocks` solo con esa estrella (`#star-raymond`), no al superar la canción.
- `takeStars(...)`: las estrellas que saca una canción al acabar. Con `missions`, la salida secreta (`isSecretCompleted`) es tenerlas todas; sin ellas, `secretMode`.
- `categoryOf(imagen)`: `player` (anim con "walk"), `bg` (≥120x90 o carpeta `backgrounds/`) o `node`.
- `isStarWarp`: "star" en el nombre de la imagen.

## Validación (`checkWorld` / `checkWorldProblems`)

Única fuente de avisos (el editor la llama al comprobar y al guardar; `-check-worlds` la vuelca a un archivo; en debug
`OverworldState` la imprime al cargar). Avisa de:
- nodos sin caminos, cerrados sin quien los abra (`hasOpener`), niveles sin canción, `world` roto o a sí mismo,
  submundos sin `exit`, bucles de `world`, varios mapas padre, nodo inicial `exit` o cerrado;
- warps sin pareja, dos warps/salidas al mismo mundo sin decir su `pair`, parejas que se esperan entre sí;
- tuberías grises que no van al mundo principal (`HUB_WORLD` = `world0`) o más de una gris en un mundo (fuera de world0; desde el 07/12/2026, en lugar de "castillos que abren una tubería no gris"); nivel de danmaku inexistente;
- misiones desconocidas, repetidas, sin valor o sin llave, remix pedido sin remix y objetos que no existen;
- lo inalcanzable: `simulateReachable` (este mundo, desde `entryNodes`, completando lo alcanzable hasta un punto fijo)
  y `simulateGame` (la partida entera desde `gameStartWorld()`, siguiendo la pila con `returnTo`).
- **Pendientes** (`pending`, aparte y sin contorno rojo): warps/salidas hacia mundos que aún no existen.

## Invariantes (no romper)

- Cachés: `loadCached`/`clearWorldCache()` (al entrar a un mapa, abrir el editor y guardar), `clearWarpCache()`.
- **Mudanzas de partida** (`Main`, al abrir): `migrateStars` y, desde el 29/12/2026, `migrateSwaps`: una vez (`songsMoved`), lo ganado en Hellbent y en Fate - Gotta Go va con la canción a su nodo nuevo, y Choma hay que ganarla en el de Crossed Out;
  los caminos que ya estaban abiertos no se cierran (el nodo queda como saltado, `#skip`, y su secreto, sacado). Siempre: un nivel con secreto y con todas sus estrellas lo tiene sacado.
- **Caminos que ya estaban abiertos** (30/12/2026): `migrateSwaps`, una vez (`pathsForward`), mira con las reglas viejas qué caminos de los mundos cambiados tenía abiertos la partida y los apunta (`mundo::a>b#open`, `keepOpen()`); `isPathOpen` los da por abiertos siempre. Lo ganado en Choma y en Scarlet
  viaja con la canción a su nodo nuevo.
- La simulación no cruza `exit` sin destino y da por conseguidas las llaves.
- Renombrar un nodo mueve su progreso (`renameProgress`); borrarlo lo borra; un nodo nuevo no hereda el de uno borrado.
- Los JSON se generan con Python, nunca con PowerShell 5.1 (BOM y listas anidadas rotas).
