# Overworld: formato, partida y validación

> Estado: probado y commiteado (ampliado hasta el 05/12/2026); `overworldVisited` (07/12/2026) sin probar · Última revisión: 07/12/2026
> Formato comentado campo a campo: `docs/OVERWORLD.md`, sección "5. Formato del JSON"

Todo lo que es dato del mapa: el JSON de cada mundo, lo que se guarda en la partida y las comprobaciones que avisan
de mundos mal montados. La lógica vive en `source/backend/OverworldData.hx`.

## JSON de un mundo (`assets/shared/overworlds/<mundo>.json`)

- **Raíz**: `displayName`, `bg`/`bgAnim`/`bgFps`/`bgTile`, `music`, `zoom`, `gridSize`, `startNode`, `player`,
  `walkSpeed`, `nodes`, `paths`, `sprites`.
- **Nodo**: `id`, `x`/`y` (centro, en píxeles del mapa), `type` (`level|world|empty|exit|warp|shop|door`), `image`,
  `anim`, `animDone`, `fps`, `name`, `song`, `week`, `difficulty` (no se usa: todo es Hard), `world`, `unlocked`,
  `unlocks`, `needLevels`, `secretUnlocks`, `secretMode` (`fc|accuracy|song`), `secretMisses`, `secretAccuracy`,
  `key`, `shop`, `danmaku`.
- **Camino**: `a`, `b`, `points` (curvas), `dots`/`dotAnim`/`dotSpacing`, `unlockedBy`, `secret`, `road`, `move`
  (`walk|swim|climb`), `style` (`''|rainbow`).
- **Decorado**: `image`, `anim`, `fps`, `x`, `y`, `flipX/Y`, `scale`, `alpha`, `front`, `depth` (`''|ground|ysort`),
  `piece` (id de pieza: varios decorados que se mueven juntos en el editor).
- Un tile pintado es un decorado con `anim` = nombre exacto del fotograma.
- Campos nuevos siempre con valor por defecto (`applyDefaults`): los JSON viejos siguen valiendo.
- El editor guarda en dos sitios: `export/<build>/windows/bin/assets/shared/overworlds/` y el repo.
  `sync-overworlds.bat` copia de la build al repo.

## Partida (`FlxG.save.data`)

| Clave | Contenido |
|---|---|
| `overworldProgress` | `"<mundo>::<nodo>"` superado; `#secret` salida secreta; `#key` nodo con llave ya abierto |
| `overworldPosition` | Mundo, nodo y pila de submundos donde está BF |
| `overworldKeys` | Llaves que se tienen |
| `overworldVisited` | Mundos en los que ha estado BF (lo apunta `OverworldState.savePosition`; las partidas viejas cuentan también los mundos con algo superado: `isWorldVisited`) |
| `overworldXP`, `overworldXPGiven` | EXP y niveles que ya la dieron |
| `danmakuDone/Cleared/Seen/HiScore` | Minijuego (ver `danmaku.md`) |
| `gottenCodes`, `codeSongs` | Códigos (ver `codes.md`) |

La debug y la release comparten partida (`funkin.sol`). El juego la reescribe al salir.

## Reglas de apertura (funciones clave)

- `isUnlocked(...)` → `openedInWorld` (+ `partnerOpen` para warps, con `loadCached`: la pareja abierta **y su mundo
  ya visitado**, `isWorldVisited`; así las tuberías de `world0` se abren al llegar a su mundo), `isKeyed`, `needLevels`
  (`completedCount`, que no cuenta los `world` de vuelta: `isBackLink`).
- `isPathUnlocked` (para `unlockedBy`/`secret`), usado en `isPathOpen`, `tryWalk`, `arrivalPlan` y las simulaciones.
- `isNodeCompleted`: un `world` cuenta como superado si su mundo está superado (`isWorldCleared`, recursivo; los
  nodos que vuelven a un padre son salidas y no cuentan).
- `canBeCompleted`: `level` con canción, `world` con destino, `door`/nodo con llave si se tiene la llave.
- `lockedSongs()`: canciones de niveles aún cerrados en la partida (Freeplay las esconde).
- `categoryOf(imagen)`: `player` (anim con "walk"), `bg` (≥120x90 o carpeta `backgrounds/`) o `node`.
- `isStarWarp`: "star" en el nombre de la imagen.

## Validación (`checkWorld` / `checkWorldProblems`)

Única fuente de avisos (el editor la llama al comprobar y al guardar; `-check-worlds` la vuelca a un archivo; en debug
`OverworldState` la imprime al cargar). Avisa de:
- nodos sin caminos, cerrados sin quien los abra (`hasOpener`), niveles sin canción, `world` roto o a sí mismo,
  submundos sin `exit`, bucles de `world`, varios mapas padre, nodo inicial `exit` o cerrado;
- warps sin pareja, dos warps/salidas al mismo mundo, parejas que se esperan entre sí;
- tuberías grises que no van al mundo principal (`HUB_WORLD` = `world0`) o más de una gris en un mundo (fuera de world0; desde el 07/12/2026, en lugar de "castillos que abren una tubería no gris"); jefe de danmaku inexistente;
- lo inalcanzable: `simulateReachable` (este mundo, desde `entryNodes`, completando lo alcanzable hasta un punto fijo)
  y `simulateGame` (la partida entera desde `gameStartWorld()`, siguiendo la pila con `returnTo`).
- **Pendientes** (`pending`, aparte y sin contorno rojo): warps/salidas hacia mundos que aún no existen.

## Invariantes (no romper)

- Cachés: `loadCached`/`clearWorldCache()` (al entrar a un mapa, abrir el editor y guardar), `clearWarpCache()`.
- La simulación no cruza `exit` sin destino y da por conseguidas las llaves.
- Renombrar un nodo mueve su progreso (`renameProgress`); borrarlo lo borra; un nodo nuevo no hereda el de uno borrado.
- Los JSON se generan con Python, nunca con PowerShell 5.1 (BOM y listas anidadas rotas).
