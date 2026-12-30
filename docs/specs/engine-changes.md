# Cambios al motor de Psych Engine

Mapa de lo que este proyecto cambió en los archivos **originales** de Psych Engine 1.0 (base: commit `3af9163`).
Sirve para saber qué comportamiento propio vive en PlayState, los substates o `backend/` antes de tocarlos.

Fuente: `git diff 3af9163 -- source/` (commits + cambios sin commitear a 05/12/2026). `Project.xml` no cambia desde
`3af9163`: el renombrado (FNF 2026 Custom Playground, `FNF2026Playground`, versión 0.1.0) y `BASE_GAME_FILES` /
`VIDEOS_ALLOWED` fuera de `officialBuild` ya venían en ese commit base. Único cambio después (17/12/2026): la línea
`<haxeflag name="-cp" value="source"/>` tras hxvlc, para la copia arreglada de su `Video.hx` (ver "Trampas conocidas").

## Resumen por archivo

| Archivo | Qué se cambió | Ganchos / flags públicos |
|---|---|---|
| `backend/Native.hx` | (25/12/2026) `launch`, `hasMutex`, `pid`, `allowFront` (el programa de Raymond) y `wallpaper`, `setWallpaper`, `steamRunning`, `steamGame`, `steamPath` (`mischief.md`). En `untyped __cpp__`, `{0}` es siempre un argumento: no escribir `= {0}` para vaciar un array | — |
| `states/PlayState.hx` | Stages vanilla → stages portadas; sin cuenta atrás (rótulo SongCard); fin de canción → overworld; EXP; llaves; scripts de la carpeta del chart; efectos de las cartas (`cards.md`) y de los objetos (`items.md`) | `secretHint()`, `drainHealth()`, `cardSavesLife()`, `itemSavesLife()`, `updateItems()`, `songCard`, `pauseMenuFactory`, `storyDifficulty = 0`; usa `OverworldState.songSecret/songKeys/fromOverworld` |
| `substates/GameOverSubstate.hx` | Game over propio por escenario, sonidos `''` = ninguno, BACK vuelve al mapa | `static custom:GameOverCustom`, `exitToMenu()`, `startDeathLoop()`, `isEnding` (lectura pública), `animationOver()` y `playEnd()` (28/12/2026) |
| `substates/PauseSubState.hx` | Rehecha al estilo de Touhou 11 con las opciones de Psych (`pause-menu.md`); "Options" y "Exit to menu" extraídos a estáticos; salir vuelve al mapa | `static openOptions()`, `static exitToMenu()`, `askConfirm()` |
| `states/TitleState.hx` | Reescrito: intro y portada propias (`title-and-menu.md`). Fuera los easter eggs de Psych y `gfDanceTitle.json` | `static initialized`, `closedState`, `startAt` |
| `states/MainMenuState.hx` | Reescrito: menú propio con visiones (`title-and-menu.md`); opciones `codes` y `extras`; Story Mode = overworld; asegura `freakyMenu` | `static ensureMenuMusic(fadeIn)`, `ensureMusic(key, fadeIn)` |
| `states/AchievementsMenuState.hx` | Reescrito: lista y carta (`title-and-menu.md`); los datos siguen siendo los de `backend/Achievements.hx` | `resetSelected()` |
| `states/FreeplayState.hx` | Reescrito el 18/12/2026 al estilo de Hakurei II: carrusel de mods y tabla (`specs/freeplay.md`); lo cerrado sale como «? ? ?» | usa `OverworldData.lockedSongs()`, `CodesState.lockedCodeSongs()`, `data/freeplay.json` |
| `states/StoryMenuState.hx` | `OverworldState.fromOverworld = false` al entrar | — |
| `states/LoadingState.hx` | **Pantalla de carga propia** (26/12/2026, `title-and-menu.md`, «La pantalla de carga»). `loaded++` protegido con mutex; un solo grupo de hilos para toda la partida y todas las listas que comparten con el principal, bajo `mutex` (23/12/2026, ver "Trampas conocidas") | `loadedLock`, `mutex`, `threadPool` (privados) |
| `backend/NativeLoad.hx` (nuevo, 23/12/2026) | Leer imágenes y sonidos desde un hilo sin que el juego se quede parado (ver "Trampas conocidas"); lo usan `LoadingState`, `BackgroundImageLoader` y `Paths` | `bitmap(file)`, `sound(file)`, `collect(compact)` |
| `states/editors/MasterEditorMenu.hx` | Opción "Overworld Editor"; limpia `fromOverworld` | — |
| `states/editors/ChartingState.hx` | Limpia `fromOverworld` en `create()` | — |
| `backend/Difficulty.hx` | Solo `Hard`; `loadFromWeek()` ignora la semana | `defaultList = ['Hard']` |
| `backend/Song.hx` | Si no existe el chart de la dificultad, cae al chart base | `static chartExists(path)` |
| `backend/StageData.hx` | `vanillaSongStage()` siempre `'stage'` | — |
| `backend/Achievements.hx` | Fuera `weekN_nomiss`, `weekend1_nomiss`, `roadkill_enthusiast` | — |
| `states/PlayState.hx` (23/12/2026) | El bloqueo de teclas de la carta naranja también lo puede pedir un escenario (captcha de Machine Love); escenarios propios de Weathergirl, World is Mine y Machine Love elegidos por nombre en `vocaloid-video` | `forceKeyLock()`, `keysLocked()`, `pressKeyLock()` |
| `backend/BaseStage.hx` | Nuevo gancho al final del update de PlayState | `updatePost(elapsed)` |
| `backend/ClientPrefs.hx` | "GPU Caching" encendida por defecto (`cacheOnGPUDefaultOn`); acciones `dodge`, `attack` (18/12/2026), `dm_*`, `ow_*` y `note6k_*` (teclado y mando) | claves `dodge`, `attack` (Mayús / gatillo izquierdo), `dm_up/left/down/right/shoot/bomb/focus`, `ow_up/left/down/right/accept/back/explore/inventory`, `note6k_left/down/midleft/midright/up/right` |
| `backend/InputFormatter.hx` | Nombre de la tecla o el botón que tiene puesto una acción | `static actionName(accion)` |
| `backend/Controls.hx` | Pulsaciones inyectables para pruebas | `static testPresses:Array<String>` |
| `backend/Paths.hx` | `localTrackedAssets` sin repetidos; imágenes solo en la gráfica aunque "GPU Caching" esté apagado; al volver de una canción se suelta todo; copia legible de una imagen que solo está en la gráfica | `forceGPUCaching`, `gpuCaching()`, `freeOnNextMenu`, `clearAllMemory()`, `readablePixels(graphic)` |
| `backend/ui/PsychUIDropDownMenu.hx` | Registro de listas abiertas para que el clic no atraviese | `static openMenus`, `lastItemClick`, `mouseOnOpenList()` |
| `backend/ui/PsychUIButton.hx`, `PsychUICheckBox.hx` | Ignoran el clic si cae en una lista abierta | — |
| `objects/Character.hx` | Atlas: pide el símbolo exacto si existe; un atlas de Animate por animación (campo `atlas`, 18/12/2026); `hitbox` opcional en el JSON (`[ancho, alto]`: tamaño fijo en vez de `updateHitbox`, para personajes cuyo motor no lo recalcula al escalar, como Crossed Out; 18/12/2026); `holdMiss`: la pose de fallo dura `singDuration`, como la de una nota, y no hasta que acaba su animación (Codename 1.0.1, Friday Night Dustin'; 30/12/2026) | `mainAtlas`, `animAtlas`, `loadExtraAtlas()`, `holdMiss` |
| `objects/VideoSprite.hx` | El "mantener para saltar" de Psych (círculo suelto, ENTER) es ahora `HoldToSkip`: Esquivar o ENTER, con texto | `skip()`, `skipper` |
| `objects/Note.hx` | `followStrumNote` suma al final lo que pide `ArrowMods.current.warp(...)` (espiral: el desvío de cada nota crece con su distancia a la flecha; 22/12/2026, sin efecto si no hay modchart). Tipo de nota `Black Note` (flechas negras), que sale en el editor de charts; `splashSkin` vacío = splash por defecto; el cuerpo de las notas largas se centra con su propio ancho y no con el de la cola (Psych lo dejaba a un lado si medían distinto: Murder Drones, 8 px; Ourple Guy, 10; 20/12/2026) | `BLACK_NOTE` |
| `objects/NoteSplash.hx`, `backend/Song.hx` | Campo opcional `splashRGB` del chart: con `disableNoteRGB`, las chispas (splashes) se tiñen igualmente con el color de cada flecha (las dos Glitcher de Hex, 21/12/2026) | `SwagSong.splashRGB` |
| `states/PlayState.hx` | `songStats()` (misiones del mapa: fallos, bad+shit+fallos, vida, corazones, objetos/cartas en uso) y `heartsLeft` (Ursed); el tic de la carta morada (22/12/2026; antes, la naranja) suena con `health <= CLOCK_HEALTH` (0,4 = 20 % de la barra; antes 0,2) | `songStats`, `heartsLeft`, `CLOCK_HEALTH` |
| `options/ControlsSubState.hx` | Filas Dodge y Attack, y secciones 6 KEYS, DANMAKU y OVERWORLD | — |
| `psychlua/FunkinLua.hx` | `songLength` sin música no revienta; en debug, avisos Lua por consola; los tweens de flechas pasan por `Cards.tweenTarget` y `setHealth(0)` por `cardSavesLife` | — |
| `psychlua/ReflectionFunctions.hx` | `setProperty('health', 0)` pasa por `cardSavesLife` | — |
| `Main.hx` | Arranques directos por argumentos; `initDirectLaunch()`; `MusicLoops.init()`; partida en memoria en las pruebas (`TestSave`) | `-song`, `-overworld`, `-overworld-editor`, `-danmaku`, `-extras`, `-codes`... |

Borrados (21 archivos): stages `Spooky`, `Philly`, `Limo`, `Mall`, `MallEvil`, `School`, `SchoolEvil`, `Tank`,
`PhillyStreets`, `PhillyBlazin` y sus objetos (`ABotSpeaker`, `BackgroundDancer`, `BackgroundGirls`, `BackgroundTank`,
`DarnellBlazinHandler`, `MallCrowd`, `PhillyGlowGradient`, `PhillyGlowParticle`, `PhillyTrain`, `PicoBlazinHandler`,
`SpraycanAtlasSprite`).

## Detalle por área

### PlayState
- **Notas largas ignoradas** (24/12/2026): `ignoredLong(note)` dice si es una larga que se dejó pasar entera. No es un fallo en ninguna canción, pero el escenario recibe `noteMiss` igual: el que cobre algo propio (anillos, cartuchos, el aturdido de
  Termination) lo pregunta antes. `missSpared` dice si ese fallo no quitó vida. Fuera `longMissCounts`.
- **Para las maldiciones y las secciones propias** (24/12/2026): `ownLife` (la vida es un contador), `cutCounter` (30/12/2026: cómo le quita la mitad a ese contador el tajo de Curse of the Injured; sin ella no hace nada), `lifeFloor` (por debajo se pierde), `phase` (hay un alma o una hoja en pantalla) y `rest(segundos)` (respiro sin perder vida).
  El HUD se esconde con `Curses.hudHidden()`, no con la opción a secas.
- **Stages**: el `switch (curStage)` solo conserva `'stage'` (`StageWeek1`) y añade las 18 stages portadas
  (`turmoilsweep`, `superbad`, `fleetw`, `majin`, `mazin`, `landstage`, `piracy`, `hakurei-ii`,
  `gorefield-ultrasansfield`, `gorefield-sans`, `gorefield-god`, `ncd`, `prey`, `core`, `waterfall`, `ruins_exit`,
  `hall`, `club`). Una stage nueva con lógica se registra ahí. De Sonic.exe (extras, 15/12): `you-cant-run`, `starved`
  (Fight or Flight) y `fatal` (Fatality). De Friday Night Dustin' (17/12): `bone_stage` (Bonetravaganza), `snowdin_river`
  (Kinemorto) y `lab` (Avulsion). De Indie Cross: Crossed Out (18/12): `crossed-out` (`CrossedOutStage`) y `choma`
  (`ChomaStage`).
- **`popUpScore`**: si la nota lleva `extraData.overrideRating` (nombre de una calificación), cuenta como esa sin mirar el
  tiempo (notas STOLEN de Kinemorto: siempre "bad"). Los sprites de la calificación y del combo se sacan de `comboGroup` al acabar
  (`removeCombo`, 19/12/2026): Psych solo los destruía, y el grupo, que se recorre en cada fotograma, crecía con cada nota (11.356
  al final de Unbeatable).
- **`useModHealth()`** (19/12/2026): la vida por nota de Psych 0.4 a 0.7 (0,023 por acierto, 0,0475 por fallo, y cada trozo de nota
  larga también cura). **`sustainsHeal`** (25/12/2026) es solo lo último, y lo ponen las canciones cuyo rival quita vida por cada trozo de sus largas: las de Pibby, Silly Billy, Last Course, Hell Tequilla, Killbind y Teto the 31st. Sin eso, tocando perfecto se acababa casi sin vida. `useModHealth` lo llaman en `createPost` los escenarios que quitan vida solos (Abandoned, Unbeatable, las de FNF 2024 Copy-Paste).
- **`storyDifficulty`** arranca en `0` (antes `1`): con `Difficulty.defaultList = ['Hard']`, 0 es Hard.
- **Al crear**: tras `GameOverSubstate.resetVariables()` pone `OverworldState.songSecret = false` (la salida secreta
  que decide la canción la pone su escenario) y `OverworldState.songKeys = []`.
- **Scripts de canción**: además de `data/<songName>/`, carga `data/<carpeta del chart>/` si difiere
  (`Song.loadedSongName`). Caso de uso: `tutorial1..5` llevan `"song": "Tutorial"` y su `quick-end.lua`.
- **Cuenta atrás eliminada**: `cacheCountdown()` vacío, sin sprites ni sonidos `intro*`; se conserva el tiempo
  (5 pulsos) y `onCountdownTick`/`countdownTick`. `createCountdownSprite()` borrada; `countdownReady/Set/Go` quedan
  como campos pero ya no se crean.
- **Empezar una canción a mitad** (`startOnTime`: la jeringa, «jugar desde aquí», `-start`; 24/12/2026): los escenarios con `BaseStage.replaySteps` y los guiones Lua y HScript (`onStepHit`, `onBeatHit`) reciben uno a uno los pasos que se han saltado, y los eventos del chart se lanzan en su sitio
  (`PlayState.replaySteps`), con sus tweens y temporizadores avanzando lo que dura cada paso y sin sonidos. Antes los que llevan `lastStep` los corrían de golpe y las transiciones se pisaban (pantalla
  negra en Cataclysm). Un escenario nuevo que cambie cosas en `stepHit` o `beatHit` debe poner `replaySteps = true` en su `create`;
  si reparte sus pasos desde `update` (Gorefield), que los corra también en `stepHit` cuando `play.replaying`. Lo que esos pasos hagan a la vida, a los fallos o a las misiones no cuenta: se guarda antes y
  se vuelve a poner después (`RewindSubState.snapshot` / `apply`), y mientras tanto los ataques se dan por esquivados sin gastar nada.
  Hasta que la canción suena, `MusicBeatState` no da pasos (`waitingSong`): si no, el primero ya traía el número de la mitad y los escenarios con `lastStep` se los saltaban.
  `PlayState.startVideo` no abre nada durante el repaso; un guion que cree vídeos por su cuenta mira `getProperty('replaying')` (Yararara) y su vídeo de entrada, `PlayState.startOnTime > 0`.
  El `startSong` de los escenarios va antes del repaso (sus fundidos llegan acabados), con `play.startedMid` a verdadero para que el rótulo del título no salga otra vez. Un escenario que arranque un vídeo desde
  un evento o un paso pregunta `play.videoAt(video)`: por dónde tiene que ir (ms), o -1 si ya habría acabado (Dismantle, Barnacles).
- **SongCard**: en `startCountdown()`, si `songCard && startOnTime <= 0`, llama a `showSongCard()`
  (`objects/SongCard`, estilo en `data/<canción>/songcard.json`; sin él, `jukebox`, la barra de FNF 2024 Copy-Paste con «mod - canción»). Las stages con rótulo propio
  ponen `songCard = false`.
- **`attackHits`** (19/12/2026): ataques del rival que han dado a BF; -1 si la canción no tiene. Lo pone y lo cuenta su escenario (`RayAttacks`) y lo mira la estrella `dodge`.
- **`pauseMenuFactory:Void->FlxSubState`**: si no es null, `openPauseMenu()` abre ese substate en vez de `PauseSubState`
  (lo usan las pausas propias: Mario, Sonic, WoC, Gorefield, Dustin, Hakurei).
- **Botplay**: cada fotograma `botplayTxt.visible = cpuControlled` (un script lo ocultaba para siempre). Para ocultarlo
  un rato, ocultar `uiGroup`.
- **`stage.updatePost(elapsed)`** se llama al final de `update`, justo antes de `callOnScripts('onUpdatePost')`.
- **`endSong()`**:
  1. Si no es `chartingMode`, da las llaves de `OverworldState.songKeys` (`OverworldData.giveKey`) y vacía la lista.
  2. Nueva rama `else if (OverworldState.fromOverworld)` (tras la de modo historia, antes de Freeplay): sin practice ni
     botplay llama a `OverworldState.completeCurrentNode(songMisses, ratingPercent)`, que devuelve la EXP ganada;
     si es > 0, `showExpGain(xp, backToOverworld)`, si no `OverworldState.backToOverworld()`.
- **`showExpGain(amount, onDone)`**: pantalla de EXP de Friday Night Dustin' (todas las cámaras ocultas, cámara negra,
  "+ N EXP" en `DTM-Mono.ttf` contando 0,7 s, sonido `gaster_shop/levelup`, `onDone` a los 2,6 s).

### Game over y pausa
- `GameOverSubstate.custom:GameOverCustom` (null = normal). Lo pone el escenario; `resetVariables()` lo vuelve a null.
  `skullSounds`: si muere la calavera de Mario's Madness, con su música y su cuchillo aunque haya game over propio (Termination, 30/12/2026).
  `lateEnd`: al confirmar, la música sigue y es el game over propio quien la corta y pone la final con `sub.playEnd()`. `wholeLastFrame`: con un atlas de Animate, la animación no acaba hasta que se ve entero su último fotograma (`sub.animationOver()`).
- `GameOverSubstate.centeredZoom:Float` (0 = la cámara de siempre): BF centrado desde el primer momento, sin giro y con ese zoom. Lo pone el escenario (Funky Murder Night).
  GameOverSubstate llama a `custom.create()` (tras crear personaje y música), `update()`, `canConfirm()` (ACCEPT),
  `confirm()`, `leave()` (BACK) y usa `autoLoop` (false = la clase propia lanza `sub.startDeathLoop()`),
  `endFadeDelay` / `endFadeTime` (por defecto 0,7 / 2 s).
- `deathSoundName`, `loopSoundName`, `endSoundName` admiten `''` = sin sonido; `coolStartDeath()` no hace nada sin
  música de bucle.
- `playAnim('firstDeath')` solo si el personaje tiene esa animación.
- BACK → `exitToMenu()` (público, protegido por `isEnding`): con `OverworldState.fromOverworld`,
  `backToOverworld()` (el mapa pone su música); si no, Story Mode/Freeplay + `freakyMenu` como antes.
- `PauseSubState.openOptions()` y `PauseSubState.exitToMenu()` son estáticos y los comparten todas las pausas propias.
  `exitToMenu()` vuelve al mapa igual que el game over.
- `OverworldState.backToOverworld()` para la música, pone `fromOverworld = false`, salta la transición de Psych
  (`skipNextTransOut`) y abre el mapa con fundido a saltos (`fadeOpenNext`).

### Menús y flujo
- Título → `MainMenuState` (sin cambios de destino). En el menú, **Story Mode** abre `OverworldState` si existe
  `OverworldData.DEFAULT_WORLD`; si no, `StoryMenuState`. Sin `OverworldState.menuFromMap` llama antes a
  `OverworldState.reset()` (BF al nodo inicial); con él, vuelve al mismo mapa y nodo.
- Opciones nuevas del menú principal: `codes` → `CodesState`, `extras` → `ExtrasState`. BACK va siempre a `TitleState`.
- `MainMenuState.ensureMenuMusic()` se llama en `create()`: pone `freakyMenu` si suena otra cosa o nada.
- `OverworldState.fromOverworld` (lo pone `OverworldState` al preparar una canción) se limpia en `FreeplayState`,
  `StoryMenuState`, `MasterEditorMenu` y `ChartingState`, para no completar un nodo desde otro sitio.
- **Freeplay**: salta las canciones de `OverworldData.lockedSongs()` (niveles cerrados) y
  `CodesState.lockedCodeSongs()` (códigos sin desbloquear). Sonidos `freeplay/scroll` y `freeplay/start`; al elegir,
  `playStartEffect()` (destello, zoom 1.1, fundido a negro, carga a los 3 s; `starting` bloquea el update). En debug,
  `-freeplay` escribe `freeplay_songs.txt` y empieza en la última canción.
- `MasterEditorMenu`: opción "Overworld Editor" → `OverworldEditorState(DEFAULT_WORLD)`.

### Dificultad
- `Difficulty.defaultList = ['Hard']`; `defaultDifficulty` sigue siendo `'Normal'` a propósito (el chart sin sufijo),
  así que todo carga `<song>-hard.json`.
- `loadFromWeek()` siempre hace `resetList()`: el campo `difficulties` de las semanas se ignora.
- `Song.getChart()`: si el chart de la dificultad no existe (`chartExists`), usa `<carpeta>/<carpeta>.json`.

### Controles
- `dodge`: ESPACIO / gatillos L-R del mando (Last Course, chaos, bomba de Hakurei, Blaster...).
- `dm_up/left/down/right` (flechas + WASD), `dm_shoot` (Z, J), `dm_bomb` (X, K), `dm_focus` (SHIFT, L), con sus
  equivalentes de mando; sección DANMAKU en `ControlsSubState`.
- `soul_up/left/down/right` (flechas + WASD) y `soul_shoot` (ESPACIO, Z; 25/12/2026): el alma de las secciones de Undertale, sección SOUL (`song-sections.md`).
- `ow_up/left/down/right` (flechas + WASD), `ow_accept` (ESPACIO, ENTER), `ow_back` (BACKSPACE, ESC), `ow_explore` (C, TAB) y `ow_inventory`
  (I, E), con sus equivalentes de mando: las teclas del mapa, el inventario y la tienda. Sección OVERWORLD en `ControlsSubState`.
- `note6k_left/down/midleft/midright/up/right` (S, D, F, J, K, L; la primera, la segunda, la quinta y la sexta también
  con las flechas; en el mando, la cruceta, A/B/X/Y y los gatillos): las 6 teclas de Rempalago, sección 6 KEYS en
  `ControlsSubState`. Las 4 de siempre (`note_*`) no cambian. El escenario cambia `PlayState.keysArray` a
  `RempalagoStage.KEYS_6K` (orden por carril: izquierda, abajo, arriba, derecha, centro izquierda, centro derecha) y
  `singAnimations` a 6 (`singEXTRA1/2`).
- **6 teclas sin tocar PlayState** (`RempalagoStage`): `generateSong` solo conoce 4 carriles (`data % 4`), así que el
  conversor deja las notas de los carriles 4 y 5 en el 0 y el 1 con el tipo `Extra Lane` y el escenario les pone
  `noteData` 4 o 5 antes de que salgan; las flechas 4 y 5 son `StrumNote` nuevas añadidas a `playerStrums` (se crean con
  `noteData` 0/1 porque `StrumNote` con 4 o más no tiene colores RGB y se rompe; luego `ID` y animaciones propias). Las
  pulsaciones (`keyPressed` exige `key < playerStrums.length`), el bot (no mira el carril) y el seguimiento de las notas
  (`strumGroup.members[noteData]`) ya valen para 6. Otra canción con más teclas puede hacer lo mismo.
- `Controls.testPresses`: acciones que `justPressed`/`pressed` dan por pulsadas (las usa `SongTester -press`; no son
  teclas simuladas).
- **RESET vacío por defecto** (18/12/2026, petición del usuario): `reset` no tiene tecla ni botón de mando (antes R y
  BACK); la opción sigue en Controles. Una partida de controles (`controls_v3`) que aún tenía justo la de antes la pierde
  una vez (marca `resetUnbound18`); si el jugador la había cambiado, se respeta. Las pruebas (`-mute`) no lo guardan.

### Cinemáticas saltables (`objects/HoldToSkip.hx`, 16/12/2026)
Revisión del usuario: toda cinemática de entrada se salta **manteniendo** Esquivar (ESPACIO por defecto) y un círculo que
se rellena lo indica. Solo las que **no** forman parte de la canción (vídeo o escena antes de que suene, o encima de un
trozo sin notas que no cuenta); si la cinemática es parte de la canción, no se puede saltar.
- Abajo a la derecha: aro tenue, relleno blanco y el texto `Hold SPACE to skip` (la tecla es la primera que el jugador
  tenga en Esquivar, o el botón del mando en modo mando: `HoldToSkip.keyName()`). Se llena en `HOLD_TIME` = 1 s; al
  soltar se vacía. Las primeras 0,1 s no cuentan (la tecla con la que se entró). En pausa no avanza.
- Al llenarse se esconde y llama a `onSkip` **al final de ese fotograma** (`FlxG.signals.postUpdate`): en `onSkip` se
  puede destruir el grupo que lo lleva sin romper su `update`. Solo una vez.
- **Vídeos**: `VideoSprite` lo lleva dentro si `canSkip` (lo es por defecto en `PlayState.startVideo`), con ENTER también
  (como antes): no hay que hacer nada. El salto llama a `onSkip` y termina el vídeo sin `finishCallback`.
- **Escenas hechas a mano** (sprites, tweens):
  ```haxe
  skipper = new HoldToSkip(function() { /* saltar: ir al final de la escena */ }, camOther);
  add(skipper);
  // al acabar la escena sola: skipper.finish() (deja de escuchar y se esconde)
  ```
  `new HoldToSkip(onSkip, ?camara, alsoAccept = false)`; sin cámara, la última de la lista (`camOther` en PlayState).
- Probarlo sin teclas: `SongTester -holdskip <desde>,<hasta>` (segundos de reloj desde que abre la canción; ver
  `docs/guides/testing.md`) mantiene Esquivar en ese tramo.
- Lo usan: vídeos de entrada y final de You Can't Run, vídeo de entrada de Demise, vídeo de entrada de Broken Reality
  (suena con la canción ya empezada, como en el mod: el salto lleva canción y vídeo a 32,9 s). `CutsceneHandler` (cinemáticas de la
  semana 7 de Psych, que no se usan) sigue con su círculo de antes.
- Desde el 26/12/2026 también los vídeos que abren **Trick or Trouble, Barnacles, Pool-Parti** (`BikiniStage.offerIntroSkip`, para cualquier `VideoSprite` del
  segundo 0), **Silly Billy** (`SillyBillyStage.skipOpen`) y **Dismantle** (`OurpleStage.offerIntroSkip`): no llevaban el aviso. Todos llevan canción y vídeo
  al final del vídeo (`setSongTime` + `clearNotesBefore`). Al empezar a mitad de canción no sale.

### Audio
- `Main` llama a `backend.MusicLoops.init()`: las músicas con intro (Touhou) vuelven a su punto de bucle
  (`music/loops.json`), no al principio. Desde el 30/12/2026, las que empiezan en silencio saltan a donde suenan (`music/starts.json`, de `tools/music_starts.py`).
- `TitleState` no usa `Conductor`: la intro se cuenta con el tiempo de la música (`MenuBeat.at`, el compás de `freakyMenu`).

### Scripts Lua/HScript
- `FunkinLua`: `songLength = 0` si no hay `FlxG.sound.music`.
- En `#if debug`, `luaTrace` imprime por consola (`[lua] ...`) los avisos de scripts sin `luaDebugMode`.
- PlayState carga también los scripts de la carpeta del chart (ver arriba).

### Otros
- `Main.hx`: arranques directos (`-overworld [mundo] [-from|-warp-from <mundo>] [-shot]`, `-overworld-editor [mundo]`,
  `-song <c> [-botplay] [-test]`, `-danmaku <jefe>`, `-extras`; solo debug: `-check-worlds`, `-playtest`, `-title`, `-mainmenu`, `-achievements`, `-options`,
  `-codes [-codes-try X]`, `-freeplay`, `-gaster-shop <t> [-forget]`, `-test-key`, `-dm-*`). Todos pasan por
  `initDirectLaunch()` (carga `ClientPrefs`, idioma, pantalla completa y `-mute`), que antes solo hacía `TitleState`.
- `ClientPrefs.loadPrefs()`: con `-mute`, además de callar el sonido, el juego no se pausa al no tener la ventana delante.
- `Character`: con atlas de Animate, si `symbolDictionary` tiene el nombre exacto se pide con `\` final (flxanimate
  buscaba por prefijo: `1` cogía `1idle`).
- `Character` (18/12/2026): una animación con `"atlas": "<carpeta de images>"` en el JSON se carga en su propio
  FlxAnimate (uno por carpeta) y, al ponerla, el personaje dibuja ese atlas; las demás vuelven al principal (Sparrow o
  Animate). Es el "multianimateatlas" de V-Slice; también vale para un BF Sparrow con poses sueltas de Animate.
- `Paths`: no repite claves en `localTrackedAssets` (en editores con miles de sprites crecía sin parar).
- `Paths.forceGPUCaching` (15/12/2026): mientras está encendido, `cacheBitmap` sube cada imagen a la gráfica y suelta la
  copia en memoria como si "GPU Caching" estuviera activado (`gpuCaching()` = la opción o el interruptor; también lo usa
  `BackgroundImageLoader`). Con la opción apagada (la de fábrica) cada imagen ocupaba dos veces. Lo enciende `BikiniStage`
  al crearse y lo apaga al destruirse: SteamUnlocked pasó de 2,05 a 1,44 GB en uso. Ojo: una imagen así no se puede leer
  píxel a píxel (`pixels`, `getPixel`, `loadGraphic(..., unique)`).
- **Memoria al salir de una canción** (16/12/2026, revisión del usuario: «MIRAR DE FORMA URGENTE LO DE LA MEMORIA RAM»).
  Antes, todo lo de una canción (imágenes, sonidos) se quedaba en memoria hasta empezar la siguiente: Psych solo limpia en
  `PlayState.create`, y en Freeplay las llamadas estaban comentadas. Ahora `PlayState.destroy` (y el del danmaku) ponen
  `Paths.freeOnNextMenu` y `FreeplayState`, `OverworldState` y `MainMenuState`, al principio de `create()`, llaman a
  `Paths.clearAllMemory()`: suelta todas las imágenes y sonidos (menos `dumpExclusions` y la música que suena), vacía la caché
  de openfl y recoge la basura con compactación (`Gc.run(true)` + `Gc.compact()`). Al cruzar de un mundo a otro no se hace
  (el mapa reutiliza sus atlas). Medido con `tools/run_memchain.ps1` (ver `guides/testing.md`).
- **"GPU Caching" encendida por defecto** (16/12/2026). Cada imagen deja de ocupar dos veces (la copia del juego y la textura).
  Una partida de antes la guardó apagada por el defecto de entonces: `loadPrefs` la lee encendida si la partida no tiene
  `cacheOnGPUDefaultOn` (la marca se guarda con las opciones, así que lo que el jugador elija después se respeta). Lo que lee
  píxeles carga sus imágenes con `allowGPU = false`: los atlas del mapa y su editor (`buildSprite`, `atlasFrames`, BF:
  terreno, `bodyBottom`, `bodyShiftX`, `bodyCenter`), la barra de vida de Gorefield (`createImageBar`), el cursor de No Party
  y los logros (ya lo hacían). Si la imagen pedida así ya estaba cargada solo en la gráfica, `Paths.image` da una copia aparte
  con sus píxeles (clave con `#pixels`). `CoolUtil.dominantColor` (editor de personajes) y `getPixelColor` de Lua leen con
  `Paths.readablePixels`, que la relee del disco si hace falta. Con `-nogpucache` (debug, pruebas) se mide con la opción apagada.
- `Note.set_noteType`: un chart con `"splashSkin": ""` (los portados) dejaba la textura del splash vacía y cada nota
  acertada recargaba el splash tras buscar `images/.png` (cientos de `Bitmap not found` por canción); ahora vacío = null
  (el de siempre).
- `LoadingState`: `loaded++` desde varios hilos perdía sumas y `loadAndSwitchState` esperaba para siempre (Cataclysm). Lo mismo con la cuenta de los personajes en
  `prepareToSong` (`threadsCompleted`, 23/12/2026): 1 de unas 50 cargas se quedaba parada, con cualquier canción. Ahora va con candado y no empieza hasta que están todos apuntados.
- PsychUI: un clic en una opción de un desplegable ya no marca la casilla ni pulsa el botón de debajo.

## Archivos nuevos

| Carpeta | Archivos | Para qué |
|---|---|---|
| `backend/` | `OverworldData`, `OverworldTerrain` | Datos, progreso y validación del overworld; terreno por color de los tiles (carreteras) |
| `backend/` | `DanmakuData`, `MusicLoops` | Niveles, trajes y partida del danmaku; puntos de bucle de la música |
| `backend/` | `Items`, `ItemLife` | Objetos del inventario, y lo que curan en las canciones con vida propia: `docs/specs/items.md` |
| `substates/` | `PreSongSubState`, `ItemGetSubState` | Menú previo con las estrellas, y el cuadro de un objeto conseguido: `docs/specs/pre-song-menu.md`, `items.md` |
| `objects/danmaku/` | `DmSprite`, `DmPattern`, `DmBullet`, `DmEnemy`, `DmPlayer` | El motor del danmaku: `docs/specs/danmaku.md` |
| `backend/`, `objects/` | `Curses`, `CurseEffects` | Las maldiciones de Raymond: `docs/specs/curses.md` |
| `states/stages/objects/` | `SoulAttack`, `SketchPages`, `SixKeys`, `Gloom` | Ataques del alma, hojas de dibujo, 6 teclas y penumbra: `docs/specs/song-sections.md` y `songs.md` |
| `backend/` | `CardLife` | Las cartas en las canciones con vida propia en enteros (anillos, estrellas, corazones): `docs/specs/cards.md` |
| `objects/` | `SongCard` | Rótulo de la canción en lugar de la cuenta atrás |
| `objects/` | `PerspectiveSkewSprite` | Suelo, techo o pared en perspectiva, con un scroll en cada borde (de FPS Plus; Launch Sequence) |
| `objects/` | `HoldToSkip` | Mantener Esquivar para saltar una cinemática, con círculo y texto (ver "Cinemáticas saltables") |
| `shaders/` | `IrisShader`, `MosaicShader` | Transiciones del mapa (iris de SMW, mosaico de MM) |
| `shaders/` | `RippleShader`, `TVStaticShader`, `VCRBorderShader` | Shaders de Mario's Madness (Bad Day, pausa, Golden Land) |
| `states/` | `OverworldState`, `editors/OverworldEditorState`, `OverworldPlaytest` | Mapa, su editor y su prueba automática (debug) |
| `states/` | `QuickSongState`, `SongTester` | `-song <c>` directo; prueba automática de canciones (debug) |
| `states/` | `CodesState`, `ShopState`, `TetoQuizState`, `RaymondFallState`, `DanmakuSelectState`, `DanmakuState`, `ExtrasState` | Códigos de Gorefield, las cuatro tiendas (`shops.md`), el quiz, la caída del puente (`raymond.md`), danmaku (elegir jugable y jugarlo) y su menú |
| `states/stages/` | `MarioStage` → `TurmoilSweep`, `SuperBad`, `LandStage`, `PiracyStage` | Mario's Madness (base común + Last Course, Bad Day, Golden Land, No Party) |
| `states/stages/` | `SonicStage` → `FleetwayStage`, `MajinStage` → `MazinStage`, `NCDStage`, `PreyStage` | Vs Sonic.exe (chaos, endless-us, endless-jp, Found You, Prey) |
| `states/stages/` | `SonicStage` → `YouCantRunStage` (+ `YouCantRunPixelHUD`, `YouCantRunGameOver`), `FightOrFlightStage` (+ `FightOrFlightHUD`, `FightOrFlightGameOver`), `FatalityStage` (+ `FatalPopup`, `FatalHand`, `FatalityGameOver`); `objects/SonicStartScreen` | Vs Sonic.exe extras (You Can't Run, Fight or Flight, Fatality). Fatality cambia el orden de las cámaras (escritorio y manos debajo de `camGame`; borde, barras y ventanas encima de `camOther`) y encoge `camGame`/`camHUD` a 960x720 a 0,75 en el centro; enseña el ratón con su cursor y lo devuelve al salir |
| `states/stages/` | `CodenameStage` → `GorefieldStage` (`UltraFieldStage`, `MondaylovaniaStage`, `CataclysmStage`), `DustinStage` (`ThermalShockStage`, `CorneredStage`, `PerseveranceStage`, `BrokenRealityStage`, `BonetravaganzaStage`, `KinemortoStage`, `AvulsionStage`), `HakureiStage` | Base de Codename Engine y sus mods |
| `states/stages/` | `ClubStage` | World of Chaos (cámara/eventos de Codename propios) |
| `states/stages/` | `ProjectFunkinStage` → `FutureSoundStage`, `ConcertStage` → `FantasyGirlStage`, `VocaloidMikuStage`; `LaunchSequenceStage` | Hatsune Miku: Project Funkin (y las dos del pack Vocaloid con Miku) y Evil B01-K1LL3R |
| `states/stages/` | `CrossedOutStage`, `ChomaStage` | Indie Cross: Crossed Out (lógica sacada del exe). Choma añade una cámara (`camChoma`, las cajas) entre `camGame` y `camHUD` |
| `states/stages/` | `OurpleStage` | Vs Ourple Guy (5 escenarios `ourple-*`): HUD normal del exe rehecho (barra a mano, pizzas, iconos fijos, estrellas; el pixel no lo usa ninguna de las cinco), eventos del exe (`tweenZoom`, `setNotePosition`, `PlayVideoSprite`, `dismantledShader`), `hudAssets`/`stars` para los Lua del mod, cámara del game over al centro del muerto |
| `backend/` | `ArrowMods` | Mini `modManager` (22/12/2026): tabla de eventos `set` / `ease` / `pulse` por paso de canción (`x`, `y`, `spread`, `swap`, `drunk`, `tipsy`, `beat`, `bounce`, `spiralX/Y` + `Period`/`Offset`, `spin`, `hop`) que mueve las flechas y, vía `Note.followStrumNote`, las notas; `strength` 0 con la carta o el bloque morado. Lo usan Glitcher 2026, Mortal Dash, Space Girl y Bird Brain. **24/12/2026**: por fila (el nombre acabado en `#0`, la tuya, o `#1`, la del rival), `sway`, `brake`, `boost`, `ripple`, `pull()` y `stretch()` (Swing's Hell Tequilla) y los movimientos de Unbeatable (`UnbeatableMods`). Ver `songs.md` |
| `states/stages/objects/` | `ScreenFx`, `CamSway`, `PulseVignette`, `TotEye` | Cromática y cortes de imagen sobre cámaras; desplazamiento de `camFollow` y de zoom (por `defaultCamZoom`); viñeta de color que late; ojo de Trick or Trouble compartido con Bird Brain |
| `states/stages/` | `Glitcher2026Stage` (sobre `HexStage`), `DroneFxStage` → `MortalDashStage`, `SpaceGirlStage` (sobre `FunkyMurderStage`), `BirdBrainStage` (sobre `VocaloidVideoStage`) | Efectos y modcharts del bloque 5 |
| `states/stages/objects/` | `HitPopup` | Lo que acaba de sacar `popUpScore` (calificación, combo y números), una vez por nota, para que el escenario lo ponga donde su mod: `HitPopup.take(play)` en su `goodNoteHit` (Ourple Guy y Doki Doki, 30/12/2026) |
| `states/stages/objects/` | `SonicHUD`, `SonicLyrics`, `SonicRatings`, `SonicSplashes`, `DokiHUD`, `DustinHUD`, `GorefieldHUD`, `GorefieldTrail`, `HakureiHUD` | HUD, letras, splashes y rastros de los mods |
| `states/stages/objects/` | `Prey*` (`Floors`, `HUD`, `Hazards`, `Lights`, `SkyParade`, `Splashes`), `DSWriting`, `ExtraSingers`, `BackgroundImageLoader`, `LazyCharacters` | Piezas de Prey, dibujo de No Party, cantantes extra (`extra-singers.json`), carga por fases en otro hilo (Cataclysm, Crossed Out, Choma), personajes a demanda (Bikini Horrors; `fromList` con una lista propia, Crossed Out; `preload(desde, hasta)`, para empezar a mitad de Pool-Parti) |
| `backend/` | `Checkpoints` | Puntos de control (24/12/2026): al perder un duelo, volver al principio de la fase con lo que se llevaba. Usa lo de la jeringa (`RewindSubState.gearOf`, que guarda bloque, objetos y carta de quien juega) |
| `objects/` | `EvenBackdrop` | Un `FlxBackdrop` que se repite sin costuras al escalarlo (24/12/2026; Unbeatable y Wet World): redondea el tamaño de la loseta al píxel |
| `objects/` | `MapFilters` | Los filtros de W1X, W2X y W3X en una cámara propia por encima de BF, que suben y bajan con la vista (24/12/2026; `overworld-map.md`) |
| `states/stages/objects/` | `EpisodeIntro` | Presentación de episodio de Bikini Horrors (27/12/2026). `wanted()` se pregunta en `create`, porque la cuenta atrás marca `seenCutscene`; `hold()` la pone con la cuenta atrás ya empezada y parada, porque esos escenarios colocan las flechas en `createPost` |
| `PlayState` | `sawMechanic(nombre)`, `mechanics` | Lo llaman las piezas al salir de verdad (5 y 6 teclas, dibujo, alma, ESPACIO); `endSong` da los logros con ello (27/12/2026) |
| `substates/` | `GameOverSubstate.DEFAULT_ZOOM` | El esqueleto de siempre, centrado y al mismo tamaño en todas las canciones (27/12/2026) |
| `states/stages/objects/` | `RageBar`, `SongMeter`, `SongCounter` | La barra de rabia de Whitty (dibujo) y las dos cuentas que la usan o llevan unidades (24/12/2026) |
| `substates/` | `GameOverCustom` | Base de los game over propios (ver arriba) |
| `substates/` | `VocaloidGameOver` | El de las canciones de Vocaloid con el game over por defecto: un vídeo en bucle (`docs/specs/songs.md`). Lo pone solo `GameOverSubstate.useVocaloidVideo()` si el escenario no trae otro |
| `hxvlc/flixel/` | `FlxVideoSprite` | Copia de la de hxvlc 2.0.1 que, al destruirse, se quita de las señales de foco de la ventana: si no, cada vídeo soltado se quedaba en memoria con su canción entera (26/12/2026). Ver "Trampas conocidas" |
| `hxvlc/openfl/` | `Video` | Copia de la de hxvlc 2.0.1 que cambia cómo se enganchan al GC los hilos de VLC (17 y 23/12/2026) y para los vídeos en la zona libre del GC (25/12/2026). Tapa a la de la librería porque `Project.xml` vuelve a poner `-cp source` al final (el `include.xml` de hxvlc añade su carpeta después de la nuestra y en Haxe gana la última). Ver "Trampas conocidas" |
| `flixel/graphics/tile/` | `FlxDrawQuadsItem` | Copia de la de flixel 5.6.1 (25/12/2026) que quita las **rayas de un píxel al borde de los dibujos de pixel art**: en una hoja de fotogramas pegados, con el dibujo a mitad de un píxel de la pantalla (a pantalla completa, un punto del mapa son 4,5), la tarjeta leía la última columna del fotograma de al lado. Sin suavizado, cada fotograma se lee 0,02 puntos más adentro y se agranda lo mismo, así que ocupa lo de siempre y no abre juntas entre baldosas. Comparar: `-quad-edges` (solo debug) lo deja como en flixel. Al actualizar flixel, rehacer la copia |
| `substates/` | `MarioPauseSubState`, `SonicPauseSubState`, `WoCPauseSubState`, `GorefieldPauseSubState`, `DustinPauseSubState`, `HakureiPauseSubState` | Pausas propias, vía `PlayState.pauseMenuFactory` |

Detalle: `docs/OVERWORLD.md` (mapa, editor, danmaku) y `docs/SONG_PORTS.md` (canciones portadas, códigos).

## Los sonidos de las mecánicas (30/12/2026)

Los eligió él en `docs/SUPER_SONIDOS.html`: de 58, 45 cambian y 13 se quedan. Los hace `tools/build_mechanic_sounds.py` en `sounds/mech/`, **uno por sitio**, porque varios de los de antes sonaban en sitios distintos y
para cada uno eligió otro; salen tan fuertes como se oía el que sustituyen (`loud`, en `tools/sounds_page.py`), así que en el código solo cambia el nombre. Los de antes siguen en su carpeta y dan la medida.
La nota de anillo, el contador en rojo, la risa de Laughing Fit, el aviso y la esquiva de ESPACIO, los de Rot for Clout, Your Demise, Yourself, la salvación de un objeto, el bloque «!», el bostezo y el rebobinado no cambian.

| Sonido (número de Sonic 3) | Dónde suena | Antes |
|---|---|---|
| `row` (5D) | Cae una fila gris | `w9/row` |
| `clear` (63) | Se borra una fila | `w9/clear` |
| `topout` (35) | El tablero se llena | `w9/topout` |
| `pill` (38) | Coges una pastilla buena | `w13/pill` |
| `pill_bad` (44) | Coges una pastilla mala | `w13/pill-bad` |
| `peep_open` (76) | Se abre la mirilla | `w12/open` |
| `peep_hide` (42) | Te escondes a tiempo | `w12/hide` |
| `peep_caught` (37) | Te ve | `w12/caught` |
| `bad_note` (B2) | Tocas una nota mala | `w12/error` |
| `broken_heart` (3D) | Tocas un corazón roto | `wl/break` |
| `point_back` (33) | Recuperas un punto | `w10/recharge` |
| `quiz` (A9) | Sale una pregunta | `w14/quiz` |
| `quiz_right` (63) | Aciertas la pregunta | `w14/right` |
| `quiz_wrong` (B2) | Fallas la pregunta | `w14/wrong` |
| `rumor` (38) | Llega un rumor | `w14/message` |
| `derail` (59) | El tren descarrila | `w14/derail` |
| `leek` (42) | Giras el puerro | `w2x/leek` |
| `no_signal` (45) | Tocas una nota sin señal | `w8/nosignal` |
| `no_heal` (85) | Se acaba la cura | `w7/noheal` |
| `heal_again` (84) | Vuelve la cura | `w7/heal` |
| `six_keys` (AF) | Vienen las 6 teclas | `cards/equip` |
| `captcha` (99) | Sale el captcha | `cards/move` |
| `captcha_ok` (63) | Marcas el captcha | `cards/equip` |
| `captcha_fail` (B2) | Se te pasa el captcha | `danmaku/boss_hit_low` |
| `wake` (46) | Te despiertas | `w9/wake` |
| `wind` (94) | Das cuerda al traje | `w13/wind` |
| `wind_ok` (63) | Le das cuerda a tiempo | `w10/recharge` |
| `spring` (37) | Salta el resorte | `w13/spring` |
| `lie` (50) | Sale una mentira | `w13/lie` |
| `objection` (5F) | Protestas a tiempo | `w13/objection` |
| `lie_passed` (B2) | Se te pasa la mentira | `w12/caught` |
| `pump` (76) | Cargan la escopeta | `w13/pump` |
| `shot` (B4) | El escopetazo | `w13/shot` |
| `blackout_thunder` (overworld/thunder_near) | El relámpago del apagón | `w7/thunder` |
| `burnt` (70) | Tocas un cupcake quemado | `w6/burnt` |
| `markov` (37) | Tocas una nota de Markov | `w12/caught` |
| `hud_broken` (A8) | Se rompe el marcador | `w12/error` |
| `lasagna` (39) | La lasaña | `w2x/splat` |
| `stomp` (61) | El pisotón | `w14/stomp` |
| `hit` (6E) | Te da un ataque | `qt/sawbladeHit` |
| `ring` (33) | Ganas un anillo | `danmaku/item` |
| `mushroom_gone` (3D) | Se gasta la Super Mushroom | `danmaku/damage` |
| `p_switch` (AE) | Empieza el P-Switch | `danmaku/power` |
| `unlock_press` (5B) | Sueltas las flechas, pulsación a pulsación | `cards/move` |
| `unlocked` (3D) | Las flechas quedan sueltas | `cards/equip` |

## Sonidos de Sonic 3 (26/12/2026)

Los eligió él de oído, entre los de antes y varias propuestas (`.claude/s3k/sonidos_sonic3.html`, local). Los hace `tools/build_s3k_sounds.py` en `sounds/s3k/`, cada uno al volumen del que
sustituye. Los de antes siguen en su carpeta. Donde no salen aquí, no cambian: medidores en rojo, el agujero de Gaster y la Dark Emerald se quedan como estaban.

| Sonido | Dónde suena | Antes |
|---|---|---|
| `recharge` (41), `shutdown` (85) | Hito Mania: la batería sube y se acaba | `w10/recharge`, `w10/shutdown` |
| `bolt` (79) | Midnight: empieza un apagón | `w7/powercut` |
| `ice` (80) | Thermal Shock: nota de hielo | `w13/chill` |
| `boom` (4E); `bumper` (AA), sin uso desde el 30/12 | Bombas de Ballistic y de Overhead (te da) y medidor lleno de Thermal Shock y Ballistic | `w1x/boom`, `w1x/return` |
| `quake` (CB largo) | W10: el temblor del pantano | `events/rumble` |
| `collapse` (59) | W12: la primera tabla del puente; las demás, `overworld/plank` | `overworld/plank` |
| `ghost` (92) | W7: los primeros ojos; los demás, `events/tick` | `events/tick` |
| `super` (9F) | La estrella, en una canción | `danmaku/spell` |
| `ring_loss` (B9) | Un anillo se lleva un fallo | `danmaku/damage` |
| `register` (B0) | Vender a Gaster, Tetoling y Spongephanes; Infemme, sus monedas | `cards/equip` |

Aparte: los del incendio (`tools/build_world13_fire.py`) y los dos de plataformas (checkpoint, 63; aparición de Raymond, 9C).

## Trampas conocidas

- **`backend/SelfShots` solo existe en la debug** (30/12/2026): llamarlo fuera de `#if debug` compila en la debug y en la de pruebas, pero no en la release. Antes de dar algo por hecho, comprobar también los tipos con la
  configuración de la release: `haxe export/release/windows/haxe/release.hxml --no-output` (16 s; `.claude/tcr.sh`, y la cadena final ya lo hace sola).
- **El centro de giro de un atlas de Animate era un punto prestado** (28/12/2026): `PsychFlxAnimate.loadAtlasEx` ponía de `origin` el `transformationPoint` del símbolo, un `FlxPoint.weak` ya devuelto al montón, y cualquier otra cosa lo pisaba.
  Se nota en los dibujos con escala, giro o volteo que no son personajes (la cabeza de Lord X salía en un sitio en Fate y en otro en Hellbent), y al destruirlo se devolvía dos veces. Ahora cada atlas tiene su punto, con el valor que trae. Regla: **nunca guardar un `FlxPoint.weak`**; se copia (`set`, `copyFrom`).
- **flxanimate no hace lo mismo que el `flixel-animate` de los mods nuevos** (28/12/2026, medido con sus vídeos). Al traer un atlas de Animate:
  - `flipX` lo refleja según el ancho del fotograma anterior, y el dibujo salta al cambiar de animación: reflejar con `scale.x` negativa (`FateGameOver`).
  - Coloca el dibujo por el origen del símbolo y el mod, por la esquina de su recuadro: cada animación necesita su sitio (`HEAD_IN` y `HEAD_LOOP` de `FateStage`).
  - Da por acabada la animación nada más **llegar** al último fotograma, sin enseñarlo: en un game over propio, `wholeLastFrame` y `sub.animationOver()`.
  - Los filtros de brillo y desenfoque salen mucho más grandes: `soften_glow`, en `tools/ports/sonic_exe.py`, los rebaja en el `Animation.json`.
  - El juego no le cuenta el tamaño a un personaje atlas y la cámara apunta a su esquina (`YourselfGameOver.create`).
  - No lee las **mezclas** (`"B"`): lo que Animate pinta en modo «sumar» (fuego, luces, pantallas) sale opaco. El port marca esos símbolos con `mz-add` y `PsychFlxAnimate` los suma (`_mark_blends`, en `tools/ports/vslice.py`).
  - No recorta bien con **máscaras** (`"LT": "Clp"`): deja manchas negras. Mirar si el atlas las lleva y quitarlas al traerlo (`_mask_to_picture`).
  - Guarda un solo lienzo de filtros por capa: el mismo símbolo con sombra o desenfoque dos veces en un fotograma se pisaba y podía **cerrar el juego** (al final del grito de Fate, 4:21). `PsychFlxAnimate.renderFilter`
    aparta el lienzo ya mandado pintar y usa otro. Afecta a todos los personajes de Animate con filtros.
- **Un vídeo que se abre en el momento entra tarde** (28/12/2026, medido con el `.mp4`): VLC lee 300 ms antes de pintar. Quitarle esa espera a VLC lo deja en unos 0,3 s, pero no desaparece.
  Para que vaya clavado, `SyncedVideo`: abierto y en pausa 3 s antes, y `start()` en su paso. Medido con él: el solo de Dad Battle y el de Bendy en Nightmare, a 0,06 s del mod. `BikiniStage` y `OurpleStage` también lo abren en el momento, sin medir.
  Un vídeo corto puede gastarse entero durante la carga (el de la ruptura de Yourself dura 1,7 s). A uno acabado VLC no le hace caso con `play()`: primero `stop()`, como hacen `SyncedVideo` y `BikiniStage` (29/12/2026). Se prueba con `-slowvideo` (debug), que alarga la carga 4 s.
- **El paso fijo de flixel sigue puesto en todo el juego** (27/12/2026, medido con `-film`): `FlxG.fixedTimestep = false` de `Main.hx` no hace nada, porque flixel reinicia sus ajustes al arrancar el juego, después de esa línea.
  A los FPS puestos no se nota; por debajo, lo que no va con la música se mueve a cámara lenta y las notas se retrasan. Se arreglaría quitándolo en `FlxG.signals.preGameStart`, pero cambia el tiempo de todo. **Se queda así** (él, 27/12/2026): viene de Psych Engine, cuya base ya trae esa línea.
  Excepciones, las canciones de motor Codename: las diez de Friday Night Dustin' (él, 28/12/2026; `DustinStage`, `stepFreed`) y las de Gorefield y Bikini Horrors (él, 30/12/2026; `CodenameStage.ownClock`, que llaman `GorefieldStage` y `BikiniStage`). El escenario lo quita al entrar y lo vuelve a poner al salir.
- **La primera ventana del proceso no tiene por qué ser la del juego** (26/12/2026): `Native.getHandle` cogía un indicador de Windows y todo lo que mira la ventana contestaba de ella. Ahora prefiere la de clase `SDL_app`.
- **`Paths.getSparrowAtlas` con un atlas que no está en el manifiesto cierra el juego** (26/12/2026): pasa a flixel la ruta y este la lee como si fuera el XML. Un atlas nuevo, probado solo con `aparte.sh` (que no rehace el manifiesto), se carga con `Paths.getAtlas`.
- **Un .ogg cortado sin volver a codificar cierra el juego** (25/12/2026): lime reserva la memoria con lo que el archivo dice que dura y luego lee hasta el final; si salen más muestras, escribe fuera (0xc0000374, al momento o mucho después). Había siete: dos frases de la derrota de Found You (al morir ahí, 2 de cada 7 veces), una de Chaos,
  los instrumentales de Chocolate Milk, Endless US y Fatality, y una música de Raymond. `python tools/check_sounds.py` los encuentra (`--fix` corrige lo que dicen que duran, sin tocar el sonido). **Pasarlo después de traer sonidos de un mod**, también si se vuelve a ejecutar un port de esas canciones.
- **`BitmapData.draw(FlxG.stage)` durante una canción puede cerrar el juego** (25/12/2026): redibuja la pantalla por software, y con shaders o dibujos que solo están en la gráfica lee memoria que no existe
  (pasaba siempre al ganar Star Gamble). Para quedarse con el último fotograma: `window.readPixels()` en `window.onRender`, el último de todos (`StarGambleErrorState.open`).
- **El personaje inicial no está en `boyfriendMap`, `dadMap` ni `gfMap`** (25/12/2026): si el código o un Lua vuelve a él con «Change Character», se carga entero en plena canción. Hay que precargarlo como a los demás, con `addCharacterToList`; los cambios que vienen en el chart ya lo hacen solos.
- **OpenFL no compila un shader hasta que lo dibuja** (25/12/2026): el de algo que sale a mitad de la canción la dejaba congelada hasta un segundo. `shaders/ShaderWarmup.all` los compila al final de `PlayState.create`: mira los campos del escenario, todo lo que está añadido (se vea o no) y los filtros de las cámaras. Uno que se cree a mitad con código nuevo se escapa: hay que crearlo una vez en `create` (los compilados se guardan por su código). Para buscar parones: `-beta-lab` los apunta en su diario («parones 1078ms@108.5»).
- **Una nota mala se quedaba con la pulsación de la buena de detrás** (25/12/2026): `sortHitNotes` manda al final las de `lowPriority`, pero `keyPressed` volvía a poner delante la que fuera antes. En Termination, 38 golpes imposibles de evitar. `PlayState.nearestGood` da la pulsación a la que esté más cerca; también en la prueba del editor de charts. El bot de siempre no lo ve: no pulsa teclas.
- **El `ID` de una flecha (`StrumNote`) no dice su carril** (24/12/2026): el constructor lo pone antes de `super()` y `FlxBasic` lo pisa. El carril es su sitio en `playerStrums` u `opponentStrums`. Por eso las flechas pixeladas de Perseverance podían salir giradas.
- **Un rival que en el mod se llama `gf...` y aquí no** pierde el trato de Psych: ir al sitio de la novia y esconderla (24/12/2026, Daisuki).
- **El juego se cerraba de vez en cuando con un vídeo** (0xc0000005 en `Dynamic::operator()`, `Dynamic.h:304`): el hilo principal llamaba a
  un cierre de `MainLoop.runInMainThread` cuya memoria ya era de otro. Los callbacks de hxvlc corren en hilos de VLC, que se enganchan al GC y
  se sueltan en cada aviso (unas 200 veces por segundo). Eran tres fallos, los tres arreglados en `source/hxvlc/openfl/Video.hx` (`VlcThreadScope`):
  1. (17/12/2026) hxvlc pasaba el número 99 como cima de la pila y el GC no miraba la pila de esos hilos.
  2. (23/12/2026) La cima era una variable local del callback: en release el compilador mete dentro el método de Haxe y sus datos pueden
     quedar por encima. Ahora es la dirección de retorno.
  3. (23/12/2026) **Carrera de hxcpp 4.3.2**: `hx::RegisterCurrentThread` saca un asignador usado del montón (`GetPooledAllocator`) y lo apunta en
     la lista (`AddLocal`) con dos candados separados. Si el GC limpia entre los dos, ese asignador no se reinicia y reparte memoria que ya es de
     otro. Pasaba en 1 de 68 cargas. Ahora se hace todo bajo `gThreadStateChangeLock`.
  Demostrado con un programa aparte (`.claude/carrera-hxcpp/`, local): el enganche viejo revienta en milisegundos, el nuevo aguanta más de un
  millón de avisos. Los hilos que crea Haxe (`Thread.create`) tienen la misma carrera al nacer: por eso hay que crear pocos y guardarlos (punto siguiente).
- **El juego se quedaba colgado alguna vez al parar un vídeo** (You Are, 25/12/2026; se vio en una prueba, pero podía pasar en cualquier canción con vídeo): `stop`, `dispose` y `load` esperan a que
  acaben los hilos de VLC. Si justo entonces otro hilo limpiaba la memoria (el que lee imágenes en segundo plano, con `NativeLoad`), se esperaban en círculo: la limpieza al hilo principal, este a VLC, y VLC a la limpieza. Ahora esas llamadas se hacen en la zona libre del GC (`hx::TryGCFreeZone`), en la misma copia de `Video.hx`.
  VLC manda el aviso de «parado» desde el propio hilo que para el vídeo, y ese aviso lo saca de la zona: `VlcThreadScope` lo devuelve a ella al acabar. Para ver en qué está parado un juego que no responde: `python tools/crash_dump.py --colgado`.
  Otro cierre, «Null Object Reference» (26/12/2026): los avisos de VLC pasan al hilo principal con retraso, y al saltar un vídeo que aún se abría, el del tamaño (`onFormatSetup`) llegaba con el sprite ya destruido.
  Con el vídeo ya soltado, `Video.notify` no los da. Para provocarlo: `-beta-lab` con una canción que empiece con vídeo, y `-beta-cut` (los salta nada más abrirse).
  Y una fuga (26/12/2026): `FlxVideoSprite.load` apunta el sprite a `FlxG.signals.focusGained` y `focusLost` y su `destroy` no lo quitaba. Cada vídeo soltado se quedaba en memoria para siempre, con todo lo
  que cuelga de sus avisos (el escenario, `PlayState`, las notas). Con Broken Reality eran 23 MB por intento; ahora, nada (387 MB fijos en seis cargas seguidas). Arreglado en una segunda copia, `source/hxvlc/flixel/FlxVideoSprite.hx`.
  Para medirlo: `-beta-lab` con la misma canción repetida; cada línea del diario trae la memoria viva («GC … MB en uso»).
  La copia gana a la de la librería por el `<haxeflag name="-cp" value="source"/>` de `Project.xml`. Al actualizar hxvlc o hxcpp, comprobar los
  tres (y este) antes de quitarla; si no están arreglados, rehacer la copia sobre la versión nueva.
- **La carga de una canción se quedaba parada alguna vez** (Godrays, una de unas 230 cargas, 23/12/2026). `LoadingState` tenía dos fallos de hilos:
  1. **Listas compartidas sin candado**: `checkLoaded()` recorría y vaciaba `requestedBitmaps` mientras los hilos de carga escribían en él, y
     `Paths.image`, `preloadSound` y `preloadCharacter` tocaban listas de los dos lados. En hxcpp un mapa que se vacía a la vez que se escribe se
     rompe. Demostrado con un programa aparte (`.claude/carrera-hxcpp/Mapa.hx`, local): sin candado se cierra 3 de 3 veces en segundos; con
     candado, 285.000 cargas sin fallos ni imágenes perdidas. El bloqueo exacto de Godrays no se volvió a dar dentro del juego.
  2. **Tres grupos de hilos por carga** (`_startPool`) y solo se apagaba el último: unos 28 hilos parados más por cada canción, y cada hilo
     nuevo pasa por la carrera de hxcpp de arriba. Ahora hay uno para toda la partida (`Pool.hx`: con grupos nuevos, un cierre en 12.000
     cargas; con uno fijo, ninguno en 38.000).
  Regla: lo que toque un hilo de carga y también el principal va con `mutex`, y no se crean grupos de hilos nuevos.
- **Todos los hilos parados a la vez al cargar una canción** (23/12/2026; Kinemorto, 12 de 40 cargas antes y 0 de 40 después; seguramente también era lo de Godrays): **fallo de lime 8.1.2**. Sus funciones nativas
  (`BitmapData.fromFile`, `Sound.fromFile`...) guardan los datos bajo un candado propio y, con él cogido, piden memoria a Haxe. Si en ese momento toca limpiar memoria, ese hilo se para con el candado puesto, los demás
  lo esperan sin avisar al GC y el GC los espera a ellos. lime viene compilado y sin su código, así que se evita desde el nuestro: `backend/NativeLoad.hx` apaga el GC mientras haya un hilo dentro de lime y limpia en una
  pausa, cada 256 MB leídos (Bonetravaganza, 1,25 GB de pico: como antes; y 50 cargas de Godrays, Bonetravaganza y Cataclysm, ninguna parada). Regla: **lo que un hilo que no sea el principal le pida a lime va por `NativeLoad`**, y en lugar de `System.gc()` o `Gc.run`, `NativeLoad.collect()`. Para volver a medirlo:
  `python -B .claude/carga/bucle.py <canción> <veces>` (local; abre el juego muchas veces y, si se para, saca la pila de todos los hilos).
- **Con "GPU Caching" (encendida por defecto desde el 16/12/2026) una imagen de `Paths.image` no tiene píxeles**: `pixels.getPixel32`,
  `copyPixels`/`frame.paint` desde ella, `updateFramePixels`, `createImageBar`, `replaceColor`, `clone()` o `loadGraphic(..., unique)`
  fallan o salen vacíos. Lo que vaya a leerla o copiarla tiene que cargarla con `allowGPU = false` (`Paths.image(clave, null, false)`)
  o leer con `Paths.readablePixels(graphic)`. Las de `makeGraphic`, `FlxText` y `FlxPieDial` no tienen el problema.
- **Con "GPU Caching" la carga de una canción con muchos atlas grandes tiene un pico de memoria de un segundo** (cientos de MB
  por encima de lo que gasta luego): las copias en RAM de lo que se sube a la GPU no se sueltan a la vez. Bonetravaganza
  (ocho personajes) va de 1,09 a 1,53 GB en uso en ese segundo según la vez y luego baja a ~1 GB. Un `System.gc()` entre
  personajes no lo bajaba de forma fiable (17/12/2026).

- **Una cámara con filtros (`cam.filters`) que se queda sin nada que dibujar genera basura grande sin parar**: OpenFL le
  rehace las texturas de filtros (ancho x alto x 4 bytes; 3,7 MB a 1280x720) cada vez que se vuelven a pintar, y la memoria
  privada sube y baja cientos de MB. Pasaba en Demise con `camEst` (filtros VCR) cuando la transición se iba de la pantalla
  (17/12/2026): ahora vuelve a su sitio, donde asoma su parte transparente. Para encontrarlo: `-memreport` del probador
  (cuenta las texturas de filtros nuevas por cámara). Arreglos posibles: que la cámara siempre tenga algo dibujado, o
  quitarle los filtros (o esconderla) mientras esté vacía; ojo, el filtro VCR pinta líneas tenues aun sin contenido.

- **`FlxTween.color(sprite, ...)` también cambia la opacidad** (la pone a la del color de destino, casi siempre 1). Sobre un personaje que un
  «Change Character» acaba de retirar (opacidad 0,00001), lo vuelve a enseñar detrás del nuevo. Para personajes, cambiar solo el color
  (`PibbyStage.tweenColor`). Se busca con `-retired` del probador (23/12/2026).
- `new StrumNote(x, y, 4 o más, ...)` revienta (lee `ClientPrefs.data.arrowRGB[noteData]`, que solo tiene 4): crear las
  flechas de más con 0-3 y cambiarles el `ID` y las animaciones después (ver Controles, 6 teclas).

- **`.json` de chispazos con dos variantes por color**: las segundas llevan `noteData` de 4 a 7. Con los números repetidos no falla
  nada, pero la mitad de las veces no hay animación que poner y el chispazo se queda quieto en pantalla (19/12/2026: Markov, Pibby y
  Perfect Math).
- **Al reempaquetar un personaje hay que guardar el primer fotograma de su hoja**, aunque su animación no se use: Psych mide con él el
  ancho y el alto (sitio, cámara y origen de la escala). Pasó con el BF de Perfect Math y la Yuri de Crucify (19/12/2026).
- **`create()` de una stage se llama desde el constructor de `BaseStage`**: los campos de las subclases no pueden
  llevar valor inicial (se pisarían después); se inicializan dentro de `create()` (comentario en casi todas las stages).
- **`startCountdown()` va antes del `createPost` de las stages** y pone `seenCutscene = true`: "primera vez" se mira
  en `create()` (comentario en `MajinStage`).
- **Psych solo avisa del último paso si en un fotograma pasan varios**, y `beatHit` solo cuando ese paso es múltiplo de 4: un tirón se salta un
  pulso entero. Lo que dependa de un pulso concreto recorre los pasos de uno en uno (`lastStep`; `AnimaniaStage.songBeat`). En Winter Horrorland
  dejaba la pelea atascada hasta el final (27/12/2026).
- **hxcpp + `haxe.Json.parse`**: leer un array más allá de su final da `0`, no `null` (y copiarlo a otro
  `Array<Dynamic>` tampoco lo arregla). `CodenameStage.parseParams` rellena con null hasta `PARAM_SLOTS`.
- **Un `.ogg` puede cerrar el juego sin aviso al cargarlo** (acceso inválido dentro de `lime.ndll`, en el hilo de
  precarga; el registro se corta antes): pasó con el Inst de Fatality aunque ffprobe lo lee bien. Se arregla rehaciendo
  el contenedor sin recodificar (`ffmpeg -i x.ogg -map_metadata -1 -c:a copy y.ogg`; `remux_ogg` en
  `tools/ports/sonic_exe_extras.py`).
- **hxcpp: nada puede llamarse `SING`** (macro de `math.h` de Windows); por eso `ExtraSingers.SING_ANIMS` y
  `HakureiStage.SING_ANIMS` (anotado en CLAUDE.md).
- **PlayState libera las imágenes del mapa al empezar cada canción**; una imagen destruida conserva su `bitmap`, así
  que una caché de frames debe validar `!isDestroyed` y `FlxG.bitmap.get(key) == parent` (`OverworldState.atlasFrames`).
- **`fromOverworld` se queda puesto** si no se limpia: cualquier estado nuevo que abra canciones fuera del mapa debe
  ponerlo a false, o `endSong` completará el nodo del mapa.
- **`botplayTxt.visible` lo reescribe PlayState cada fotograma**: no se puede ocultar desde un script; ocultar `uiGroup`.
- **`countdownReady/Set/Go` ya no existen en partida**: scripts o stages que los toquen reciben null.
- **Atlas de Animate con matrices "MX"** (BTA 1.3, los de V-Slice 0.8): el flxanimate de Psych solo lee "M3D" y no
  dibuja nada, sin error. `vslice.copy_animate` las convierte al copiar el atlas.
- **Atlas de Animate**: flxanimate busca símbolos por prefijo; `Character` lo evita con el sufijo `\`, pero el código
  propio que llame a `addBySymbol` debe hacer lo mismo.
- **`GameOverSubstate.custom` y los nombres de sonido `''`** se reinician en `resetVariables()`: la stage debe ponerlos
  en cada `create()`, no una sola vez.
- `GameOverSubstate.centeredZoom` no vale con un game over hecho en atlas de Animate (sale en negro, visto en *Winter Horrorland*): ahí se mide el `camera_position` del personaje en el juego y se pone el zoom en el escenario.
