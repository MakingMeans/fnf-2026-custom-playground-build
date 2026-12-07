# Overworld: el mapa en juego

> Estado: núcleo probado y commiteado; lo del 05/12/2026 en adelante pendiente de la prueba del usuario · Última revisión: 07/12/2026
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
| `source/shaders/IrisShader.hx`, `MosaicShader.hx` | Iris (tuberías, mundos) y mosaico (entrar a un nivel) |
| `assets/shared/overworlds/*.json` | Los mundos (catálogo en `worlds.md`) |
| `assets/shared/images/overworld/` | BF (`overworld_bf`), nodos, puntitos, decorados, tilesets, marco `overworld_overlay` |
| `assets/shared/sounds/overworld/` | `move`, `unlock`, `wrong`, `back`, `pipe`, `smw_feather_get` |
| `assets/shared/music/overworld/<mundo>.ogg` | Música de cada mapa (Touhou; bucles en `music/loops.json`) |

Enganches en el motor (buscar `OverworldState`): `TitleState`, `MainMenuState` (Story Mode), `MasterEditorMenu`,
`PlayState.endSong`, `PauseSubState`, `GameOverSubstate`, `FreeplayState`. Ver `engine-changes.md`.

## Tipos de nodo

| Tipo | Qué hace |
|---|---|
| `level` | ENTER = su canción (`song`, `week`). Con `danmaku` pasa antes por el minijuego (ver `danmaku.md`) |
| `world` | Castillo o submundo: entra al mundo `world` (se apila en `worldStack`). Superado = todo lo de dentro superado |
| `empty` | Paso o cruce, sin acción (ENTER no hace nada ni suena). Sin imagen = invisible |
| `exit` | Al pisarlo: sin `world`, sale del submundo; con `world`, transición lateral a ese mundo (entra andando por la salida de vuelta) |
| `warp` | ENTER: va al `warp` pareja del mundo `world`. Estrella (imagen con "star") o tubería |
| `shop` | ENTER: tienda de Gaster `shop` (ver `gaster-shop.md`) |
| `door` | Paso cerrado con `key` (ya no se usa en ningún mundo) |

## Comportamiento

**Movimiento y cámara**
- Flechas/WASD: BF va al nodo contiguo en esa dirección por el camino. Un nodo cerrado no deja pasar (`wrong`).
  En `tryWalk()`, un camino hacia un nodo cerrado nunca le quita la dirección a uno abierto.
- BF anima a 6 fps (`BF_FPS`) y anda a `walkSpeed` (48 en todos los mundos). Parado camina en el sitio
  (`idleAnim()` = `walk_down`, lo pidió el usuario). Recorre cada camino según `move`: `walk`, `swim` (nada donde no
  hay decorado debajo) o `climb`.
- BF se centra por lo que se ve de su dibujo (`bodyCenterX/Y`), recolocado cada fotograma.
- Cámara: zoom 3-4, solo dentro de la ventana del marco (`VIEW_X/Y/W/H` = 307, 99, 666, 498). Si el mapa cabe en
  pantalla por un eje, se centra (`applyCameraBounds`, `cameraArea`).
- **Modo explorar** (07/12/2026): con `ow_explore` (C o TAB; mando Y o stick derecho; se cambia en Controles,
  sección OVERWORLD) BF se queda quieto y las flechas mueven la cámara (`EXPLORE_SPEED` = 140 px/s) sin salir de lo
  que puede enseñar (`clampExplore`, los mismos límites de `cameraArea`). La misma tecla o BACK vuelve a BF. Sin
  texto (petición del usuario): cuatro flechas pixeladas (blancas con contorno negro) en el centro de cada borde de la
  vista, con vaivén; la de un lado se esconde cuando la cámara ya no puede ir hacia allí (`buildExploreArrows`,
  `placeExploreArrows`). Solo se entra parado.
- Las tuberías no suenan (07/12/2026, el usuario quitó su sonido); la estrella, con el de la pluma de SMW.
- Tiendas sin `key`: se ven como las de llave (blanco → `unlock` → `open` al verse su camino).

**Apertura y revelado**
- Un nodo se abre por `unlocked`, por los `unlocks` (o `secretUnlocks`) de otro superado, por `needLevels`, por la
  pareja abierta (warps) o por su llave (`key`). Un camino se ve si sus dos nodos están abiertos y, si tiene
  `unlockedBy`, cuando ese nodo está superado (con `secret`, por su salida secreta).
- Los nodos cerrados se dibujan igual; lo que se oculta es el camino (como SMW).
- Primera victoria de un nivel → `pendingReveal`: los caminos nuevos crecen puntito a puntito en oleadas desde nodos
  ya abiertos (`prepareReveal`), con `unlock` + humo cada 2 trozos. La cámara va a mirarlos si se salen de la vista
  (`revealFocus`). Al acabar, BF anda solo al nodo recién abierto (`pickAutoWalk`: la salida normal antes que la
  secreta, nunca a un `exit`).
- Salida secreta: `secretMode` `fc` (≤ `secretMisses` fallos), `accuracy` (≥ `secretAccuracy` %) o `song` (la decide
  la canción con `OverworldState.songSecret`; chaos con las 7 esmeraldas).
- Niveles superados: cambian a `animDone` si lo tienen; si no, no cambian (SMW). En world1, amarillos y rojos (con
  salida secreta).

**Entrar y volver**
- Entrar a un nivel: BF hace `level start`, la música se apaga en 0,7 s, mosaico 1→20 y fundido a negro a saltos, y
  la canción al segundo. No suena nada (pedido del usuario). Sin shaders, sin mosaico.
- Volver de una canción (fin, pausa o game over): el negro se aclara a saltos y la música del mapa entra en fundido.
  No suena `freakyMenu` (`backToOverworld`). Al perder no hay game over del mapa: se vuelve sin más.
- Primera victoria de un nivel: +500 EXP con su pantalla (ver `gaster-shop.md`).
- Tuberías (`pipeExit`/`pipeArrival`): saltito, se hunde recortado por la boca (`pipeMouthY`), iris; al llegar sale.
  Estrellas (`starExit`/`starArrival`): gira con la pluma, vuela, fundido a saltos; al llegar baja girando.
- Salida o warp a un mundo que no existe: aviso y BF vuelve al nodo de antes (`failExit`).

**Menú y reinicio**
- ESC abre el menú principal (`menuFromMap = true`); Story Mode vuelve al mismo mapa y nodo. No saca de un submundo.
- R dos veces (la primera pide confirmación): reinicia el mundo actual y sus submundos (`worldTree`), quita las
  llaves que abren algo en ellos, olvida sus tiendas y sus castillos de danmaku. No toca la EXP.
- Mapa sin nodos abiertos: BF vuelve al padre o al mundo por defecto (`escapeClosedWorld`), salvo probando desde el
  editor.

**Dibujo**
- Orden por altura (`sortDepth`): decorados con `depth` ('' auto, `ground`, `ysort`; `front` = delante), caminos y
  puntitos por su centro, nodos por su base; BF por encima de todo nodo/camino que solape su recuadro. `gb_void` va
  encima de todo menos de BF: en cuanto BF lo toca, va por encima (`isOverlayNodeImage`; 07/12/2026).
- Decorados quietos horneados en una imagen por tramo al cargar (`bakeStillSprites`); con `bgTile` el fondo es un
  `FlxBackdrop`. `camGame.pixelPerfectRender = true`.
- Carreteras (`road`): franja beis recortada al suelo, escalera de SMW en acantilados (`smw_ladder` en paredes
  marrones, `smw_holds` en las de piedra: `isStoneCliff`; peldaños centrados en el tramo), puntitos (a nado) o puente de SMW en el agua, la lava o el
  aire, según `OverworldTerrain` (07/12/2026: `smw_bridge_h` en horizontal, `smw_bridge_v` en vertical; un tramo sin
  suelo con algo de agua o aire es puente entero, uno solo de acantilado es escalera). Pilares y peldaños nunca
  cortados (se acaban en la orilla). Se revelan con el camino. BF anda por los puentes (`bridgeCells`) y solo trepa en las escaleras. Sobre un puente de
  tablones pintado en el terreno (`BRIDGE`, mapas viejos) no se pinta nada. `style: rainbow` = Star Road.
- Estructuras (tuberías, castillos menos el de Bowser, casas, palacios): su base justo bajo los pies de BF y una
  plataforma redonda como la de un nivel, radio 9 y 2 px más arriba, que asoma alrededor de su base (07/12/2026). Estrellas: 3 px más arriba que el centro.
- Sonidos: ENTER en lo que no es un nivel (cruces, puertas, warps o mundos que no existen, tiendas sin tienda) no
  suena; los avisos de texto se quedan. Las tuberías no suenan al entrar ni al salir.
- Marco de SMW (`overworld_overlay`), nombre del nivel arriba con `smwWORLDS.ttf` (`????` si está cerrado), contadores
  CLEARED/SECRETS abajo con `mario2.ttf`. Sin ayudas de teclas.

## Invariantes (no romper)

- El ID de un nodo solo se renombra si queda libre; `#` no vale en IDs (lo usa la partida: `#secret`, `#key`).
- Caché de imágenes del mapa (`framesCache`): validar con `!isDestroyed` y `FlxG.bitmap.get(key) == parent`.
  PlayState libera las imágenes del mapa al empezar cada canción (si no, textura arcoíris al volver).
- `savePosition` no guarda nodos cerrados; `-shot` no guarda la posición.
- Todo lo que ve el jugador, en inglés.
- La tubería que abre un castillo es gris (`pipegray`), también su pareja.

## Cómo se prueba

`-overworld <mundo> [-from <mundo> | -warp-from <mundo>] [-shot [-shotat s] [-walk dir] [-fullmap] [-explore]]`,
`-check-worlds`, `run-world.bat`, `tests/test-world1.bat`. Capturas solo con copias `zz_` si hace falta progreso.
Ver `docs/guides/testing.md`.

## Historial

Resumen en `docs/history/CHANGELOG.md`. Hitos: mapa (13/09/2026), submundos/salidas/revelado (10/11), warps (12/11),
reglas avanzadas e iris (13/11), world1 y estrellas/tuberías (14/11), llaves y tienda (15-16/11), orden por altura
(16/11), estilo Mario's Madness y mundos 2-7 (05/12), reestructuración W0-W10, mundos visitados y modo explorar (07/12),
puentes de SMW que se revelan con el camino y estructuras a los pies de BF (07/12).
