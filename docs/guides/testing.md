# Pruebas y arranques de depuración

Argumentos de línea de comandos del juego, scripts de prueba automática y lanzadores `.bat`.
Fuente de verdad: `source/Main.hx` (y los archivos citados en cada tabla). Todo sacado del código.

## Cómo se leen los argumentos

- `Main.hx` lee `Sys.args()` y elige **un solo** arranque directo, en este orden (el primero que encaje gana):
  `-check-worlds` > `-playtest` > `-mainmenu` > `-title` > `-achievements` > `-options` > `-switch-room` > `-codes` > `-freeplay` > `-gaster-shop` > `-danmaku`/`-extras`
  > `-overworld-editor` > `-song` > `-overworld`. Sin ninguno: `TitleState` (arranque normal).
- Los diez primeros están dentro de `#if debug`: en release se ignoran.
- **Con `-mute`, `-shot`, `-check-worlds` o `-playtest` no se escribe nada en la partida** (14/12/2026): `TestSave.isolate()` trabaja sobre una copia en
  memoria, y `ClientPrefs.saveSettings` no reescribe `controls_v3.sol` (los controles). Lo que digan las tablas en "Partida" vale solo sin ninguno de ellos.
- Todo arranque directo llama a `Main.initDirectLaunch()`: carga las opciones del usuario (`ClientPrefs.loadPrefs`),
  idioma, pantalla completa y aplica `-mute` (`ClientPrefs.loadPrefs`): sin sonido y sin pausarse aunque la ventana no esté delante.
- Columna "Partida": si escribe en `funkin.sol` (la partida del usuario). "Normal" = lo que haría jugando a mano.

## Arranque directo

| Argumento | Qué hace | Build | Partida |
|---|---|---|---|
| `-song <canción>` | `QuickSongState`: la prepara como Freeplay y la abre; al acabar, Freeplay. | debug y release | Normal (récords si no hay botplay) |
| `-song <c> -botplay` | Esa partida en botplay sin guardarlo en las opciones (para probar la release). | debug y release | No guarda récord (botplay) |
| `-overworld [mundo]` | Abre ese mapa. Sin mundo o con `DEFAULT_WORLD` (y sin `-from`/`-warp-from`) sigue donde estaba BF (`restorePosition`). | debug y release | **Sí**: posición y progreso, como el juego |
| `-overworld <m> -from <mundo>` | Entra como si BF llegara de `<mundo>` por una salida `exit` (transiciones laterales). | debug y release | Sí (posición al llegar) |
| `-overworld <m> -warp-from <mundo>` | Entra como si llegara por un warp (iris abriéndose, como en el juego). | debug y release | Sí |
| `-overworld-editor [mundo]` | Abre el editor de overworld (con ese mundo). | debug y release | Guarda JSON de mundos al guardar; puede tocar progreso de nodos renombrados/borrados |
| `-danmaku <jefe>` | Minijuego de un castillo como desde Extras. Jefes: `conch`, `sentinel`, `metronome`, `turntable`, `crystal`, `amp`, `drum`, `maestro` (`assets/shared/data/danmaku/`). | debug y release | **No** (`DanmakuState.noSave`) |
| `-danmaku <j> -dm-map <mundo> <nodo>` | Como si se entrara desde ese castillo: al ganar, su canción (`fromOverworld = false`, no cuenta para el mapa). | debug y release | No |
| `-extras` | Menú EXTRAS (`ExtrasState`). | debug y release | Normal si se juega desde ahí (récords) |
| `-mainmenu` | Menú principal directo (música del menú a volumen 0, `autoPause` off). | solo debug | No por sí mismo |
| `-title` | La intro y la portada, como al abrir el juego. `-intro-at <s>`: empieza en ese segundo. `-intro-seen`: como si ya se hubiera visto (se puede saltar; solo con `-mute`). | solo debug | Apunta `introSeen` al acabar (no con `-mute`) |
| `-achievements` | Los logros directamente. | solo debug | Solo si se borra uno (no con `-mute`) |
| `-options` | Las opciones directamente. | solo debug | Guarda las opciones, como al entrar a mano (no con `-mute`) |
| `-title`/`-mainmenu`/`-achievements`/`-options` con `-press "accept@3,back@8"` | A esos segundos la acción llega a los controles (`Main.menuPresses`, `Controls.testPresses`; sin teclas simuladas). Vale de una pantalla a otra. | solo debug | — |
| `-codes` | Pantalla de códigos de Gorefield (`CodesState`). | solo debug | Normal si se escribe un código a mano |
| `-codes -codes-try <código>` | Escribe ese código solo, en `dryRun`: no da EXP, llaves ni desbloquea canciones. | solo debug | No |
| `-freeplay` | Freeplay directo, empieza en la última canción y escribe `freeplay_songs.txt` junto al exe. | solo debug | No |
| `-gaster-shop <tienda>` | Tienda de Gaster con `remember = false` (no apunta la visita). | solo debug | No |
| `-gaster-shop <t> -forget` | Además borra la marca "ya visitada" de esa tienda. | solo debug | **Sí** (borra `gasterShops.<t>`) |

| `-switch-room <color>` | La sala de ese interruptor (`yellow`, `green`, `red`, `blue`, `orange`, `purple`, `brown`, `black`). Con `-switch-press <s>`, se pulsa solo. | solo debug | Apunta la carta (no con `-mute`) |

## Capturas y pruebas automáticas

| Argumento | Qué hace | Build | Partida / salida |
|---|---|---|---|
| `-song <c> -test` | `SongTester`: canción entera en botplay forzado, `autoPause` off; al acabar (o morir) escribe `song_test.txt` y cierra. Tiempo máx. 900 s. | solo debug | No. Archivos junto al exe |
| `-shots 10,45.5` | Capturas internas (`BitmapData.draw`) en esos segundos de canción → `song_shots/<c>-<s>.png`. No dibujan vídeos ni cámaras con shader. | solo debug (`-test`) | `song_shots/` |
| `-winshots 3,27` | En esos segundos escribe `song_winshot.txt`; `run_songtest.ps1` captura la ventana real (PrintWindow, con vídeos y shaders). | solo debug (`-test`) | `song_winshot.txt` |
| `-wallshots 4,6.5` | Igual, pero en segundos de reloj desde el arranque (intros antes de la canción). | solo debug (`-test`) | idem |
| `-die <s>` | Vida a 0 en ese segundo de canción (negativo = durante la cuenta atrás). | solo debug (`-test`) | — |
| `-deathshots 0.5,3` | Capturas de ventana en esos segundos desde que abre el game over. | solo debug (`-test`) | — |
| `-deathconfirm <s>` | Pulsa "reintentar" a los `<s>` s del game over (si el game over lo permite; se rinde a los +15 s). | solo debug (`-test`) | — |
| `-hit "Bad Poison"` | El bot también pulsa esas notas (lista con comas). | solo debug (`-test`) | — |
| `-skip "emerald"` | El bot deja pasar esas notas. | solo debug (`-test`) | — |
| `-pause <s>` | Abre la pausa en ese segundo, pide captura a los 1,5 s y acaba. | solo debug (`-test`) | — |
| `-exp <s>` | Enseña la pantalla de EXP (sin sumar EXP), dos capturas (`exp-a`, `exp-b`) y acaba. | solo debug (`-test`) | No |
| `-press "dodge@12.5,dodge@40"` | En esos segundos la acción cuenta como pulsada un fotograma (`Controls.testPresses`, sin teclas simuladas). | solo debug (`-test`) | — |
| `-holdskip 2,4` | Mantiene Esquivar (`dodge`) cada fotograma entre esos segundos de reloj desde el arranque, como `-wallshots` (también antes de empezar la canción): prueba el "mantener para saltar" de las cinemáticas (`HoldToSkip`). Con `-Extra "-holdskip 2,4"`. | solo debug (`-test`) | — |
| `-dustinold` | Canciones de Dustin' (`DustinStage`): la cámara se gira como en flixel y todos los filtros quedan puestos, como antes de la revisión del 16/12/2026, para comparar. Con el probador, `dustin_perf.txt` (junto al exe) apunta cada 5 s las llamadas de dibujo, las pasadas de filtro y sus megapíxeles. Con `-Extra "-dustinold"`. | solo pruebas | — |
| `-memreport 2` | Cada 2 s de canción apunta en `mem_report.txt` (junto al exe) la memoria por dentro: GC de hxcpp (en uso, reservado y bloques grandes, que son píxeles de imágenes decodificadas y texturas de filtros), gráficos cacheados (con copia en RAM o solo textura), las imágenes mayores y las texturas de filtros que OpenFL estrena en cada cámara. Con `-Extra "-memreport 2"`; junto con `-MemLog` se cruza con la memoria del proceso por el segundo de reloj. | solo debug (`-test`) | — |
| `-start 340` | La canción empieza en ese segundo (`PlayState.startOnTime`, como "jugar desde aquí" del editor de charts; sin vídeos de entrada): para mirar el final de una canción larga sin esperarla entera. Los `-shots`/`-winshots` siguen en segundos de canción. Con `-Extra "-start 340"`. | solo debug (`-test`) | — |
| `-animlog 2,4` | Animación/fotograma de BF y rival, cámara y su objetivo cada fotograma entre esos segundos → `anim_log.txt`. | solo debug (`-test`) | `anim_log.txt` |
| `-noshaders` | Con `-test`: `ClientPrefs.data.shaders = false` en esta partida. En el mapa: sin shaders del overworld. | solo debug | No se guarda |
| `-downscroll` | Con `-test`: downscroll solo en esta partida. | solo debug (`-test`) | No se guarda |
| `-chain b,c -chainsec 30 [-chainto freeplay\|map\|menu] [-chainworld zz_x]` | Con `-test`: prueba de memoria encadenada. Juega `chainsec` s de cada canción en botplay, sale como con «Exit to menu» (a Freeplay, al mapa —`chainworld`: una copia `zz_`— o al menú principal) y en cada vuelta apunta la memoria por dentro (GC de hxcpp, imágenes cacheadas con copia en RAM o solo textura, lo que lleva `Paths`, las 4 mayores) a los 4 s y tras una recolección completa; escribe `song_memmark.txt` para que `run_memchain.ps1` mida desde fuera. | solo debug (`-test`) | No (`-mute`: partida en memoria) |
| `-nogpucache` | Con `-mute`: "GPU Caching" apagada en esta ejecución (para comparar la memoria). | solo debug | No se guarda |
| `-autodraw [nota]` | No Party: calca solo las palabras con esa nota (0-100, por defecto 90); log en `no_party_autodraw.txt`. | solo debug | — |
| `-overworld <m> -shot` | A los 3 s guarda `world_shot.png` junto al exe y cierra. `autoPause` off. No guarda la posición de BF. | solo debug | **Puede escribir progreso** (revelados, sincronizar castillos/llaves); solo se salta la posición |
| `-shotat <s>` | Con `-shot`: segundo de la captura (por defecto 3). | solo debug | — |
| `-walk <left\|right\|up\|down>` | Con `-shot`: a los 0,5 s BF echa a andar por código (ver nadar/trepar) y escribe `world_shot_anims.txt` (animación de BF, posición, terreno, `move` y la música con su volumen en cada fotograma; sigue de un mundo a otro). | solo debug | — |
| `-warp` | Con `-shot`: a los 0,5 s BF entra por la tubería o la estrella donde está (el `startNode` de la copia `zz_`) y se apunta lo mismo que con `-walk` hasta la captura en el otro mundo. | solo debug | — |
| `-fullmap [-region] [-from-row <fila>]` | Con `-shot`: mapa entero a escala 1, sin HUD, marco ni BF (imágenes de `art/world_previews/`, con `tools/world_preview.py`). Con `-region`, el mapa principal entero con sus islas: como no cabe en la ventana (720 px de alto), `-from-row 720` saca lo que falta. | solo debug | — |
| `-reveal <nodo>` | Con `-overworld`: como si se acabara de superar ese nodo (solo en esa ejecución, `OverworldData.testCompleted`), para ver cómo se revelan sus caminos y se deshacen las rocas de W2 y W4 o los árboles de W7. Empieza a los 0,4 s y dura menos de 1 s: usar `-shotat 0.5`, `0.7`... | solo debug | No se guarda |
| `-enter [n]` | Con `-overworld` y `-mute`: BF entra solo en su nodo cuando lleva 1,5 s parado, `n` veces (al volver de la canción, otra vez). Con `-snap`, para ver el recorrido completo con su EXP. | solo debug | No (con `-mute`) |
| `-inventory [n]` | Con `-shot`: pulsa la acción del inventario a los 1,5 s, con el cursor en la casilla `n`. | solo debug | — |
| `-press "<acción>@<s>,..."` | Con `-shot`: esas acciones (`ow_right`, `ow_accept`...) cuentan como recién pulsadas un fotograma entero, en el mapa y en lo que tenga abierto encima. Como el `-press` de las canciones: no son teclas simuladas. | solo debug | — |
| `-tutorial [hoja]` | Con `-overworld`: enseña el tutorial de la primera vez, por esa hoja. | solo debug | — |
| `-cards all\|a,b`, `-equip a,b`, `-slots 2`, `-xp <n>` | Preparan la partida en memoria de la prueba: cartas que se tienen, las puestas, dos ranuras y EXP. | solo debug, con `-mute` | No |
| `-card a,b` | Con `-song`: esas cartas valen en la canción, como si se abriera desde el mapa. | solo debug | No |
| `-blast <s>` | Un ataque mortal en ese segundo de canción (para la carta café). | solo debug (`-test`) | — |
| `-nobot` | Sin botplay y sin nadie tocando: cuánto quita cada fallo. | solo debug (`-test`) | — |
| `-nododge` | SteamUnlocked: con botplay, Isaac no se aparta en la batalla (para ver que los golpes quitan vida). | con `-song steamunlocked` | — |
| `-shop-menu`, `-shop-buy` | Con `-gaster-shop`: salta al menú de la tienda, o compra lo primero. | solo debug | Compra (no con `-mute`) |
| `-snap 1,2.5` | En cualquier arranque directo: capturas internas en esos segundos (`snap_<s>.png` junto al exe); cierra tras la última. En Opciones → Controles pinta en negro las casillas de las teclas y, con `-press`, llegó a cerrar el juego: ahí, capturar la ventana. | solo debug | — |
| `-explore` | Con `-shot`: a los 0,5 s entra en el modo explorar y sube la cámara (capturar el modo sin teclas). | solo debug | — |
| `cruce a <mundo>: N ms` (traza) | Lo que tarda en montarse el mundo vecino al cruzar andando (W1 ↔ W2, W1 ↔ W6, W6 ↔ W7, W7 ↔ W8). Se provoca en copias `zz_` con `-walk up` desde `w1-8` o `-walk right` desde `castillo-islote` (W1), `-walk down` desde `w2-1` o `w6-1`, `-walk up` desde `castillo` (W6) o `w7-4`, y `-walk down` desde `w8-3`. | solo debug | — |
| `-test-key <llave>` | Con `-overworld`: da esa llave solo en esta ejecución (`OverworldData.testKeys`). | solo debug | Con `-shot`, **al cerrar llama a `resetProgress(mundo)`**: borra el progreso del mundo capturado |
| `-overworld-editor <m> -tab <Pestaña>` | Abre esa pestaña del editor (para capturar). | solo debug | No |
| `-select <nodo>` | Editor: deja ese nodo elegido (pestaña Nodo). | solo debug | No |
| `-palette <atlas>` | Editor: carga esa paleta y entra en modo tiles. | solo debug | No |
| `-shop-leave` | Con `-gaster-shop`: sale sola a los 3 s (capturar la salida). | solo debug | — |
| `-visited <mundo,mundo>` | Con `-overworld`: como si BF ya hubiera estado en esos mundos (solo en esa ejecución, `OverworldData.testVisited`), para que se abran las puertas que dependen del otro lado. | solo debug | No se guarda |
| `-check-worlds` | Escribe `check_worlds.txt` (la partida antes y después de pasarla a los números nuevos, sobre una copia; avisos de `checkWorld` y pendientes de todos los mundos) y se cierra. | solo debug | No (solo lee) |

## Solo depuración (pruebas viejas y trucos)

| Argumento | Qué hace | Partida |
|---|---|---|
| `-playtest` | `OverworldPlaytest`: monta `zz_demo*` con funciones del editor, los juega por código, escribe `playtest_result.txt` y `playtest_shots/`, los borra y cierra. **No ejecutar salvo petición.** | Escribe y luego resetea el progreso de los `zz_` |
| `-overworld-editor test_graph -selftest` | Autoprueba del editor: crea mundos `zz_*`, los comprueba y los borra. **No cierra el juego. No ejecutar salvo petición.** Necesita `test_graph`, borrado el 16/12/2026 (está en git, commit `96792dc`). | Toca solo `zz_*` |
| `-dm-god` | Danmaku: invencible. | — |
| `-dm-bot` | Danmaku: juega solo. | — |
| `-dm-attack <n>` | Danmaku: empieza en el ataque `n`. | — |
| `-dm-menu <pause\|over\|clear> <s>` | Danmaku: abre la pausa, el game over o la victoria (STAGE CLEAR, como si cayera el último ataque; necesita `-dm-attack`) a los `s` segundos del minijuego, que empiezan a contar unos 3 s después de abrir la ventana. Para capturarlos sin teclado. | — |
| `-extras-all` | Extras: enseña todos los jefes aunque no se hayan visto. | — |
| `-dm-forget` | Borra todos los campos del minijuego de la partida (`DanmakuData.resetSave`). **No usar.** | **Sí, borra récords reales** |
| `-mute` | Sin sonido en esta ejecución (`FlxG.sound.muted`; solo en arranques directos). También en release. | No se guarda |

## Scripts de prueba (PowerShell, build debug)

Los tres lanzan `export/debug/windows/bin/FNF2026Playground.exe` con `-WorkingDirectory` en esa carpeta.

### `tools/run_memchain.ps1` (16/12/2026)

Prueba de memoria: `-Songs "demise,bite,steamunlocked"` (obligatorio), `-Sec 30`, `-To freeplay|map|menu`, `-World world1` (con `-To map`
copia ese mundo a `zz_memchain` en la carpeta del exe y la borra al acabar), `-Extra "-nogpucache"`. Lanza `-song <primera> -test -mute -chain ...`;
en cada momento apuntado (en la canción, fuera a los 4 s, fuera tras recolectar) mide la memoria en uso y la privada del proceso y
el pico del tramo, y captura la ventana en `%TEMP%\memchain_shots\`. Al final, la tabla, el pico de toda la prueba, `song_test.txt`
(la memoria por dentro) y los errores de consola. Medir siempre antes y después de un cambio con las mismas canciones.

### `tools/run_songtest.ps1`

Lanza `-song <Song> -test -mute` + lo pedido; vigila `song_winshot.txt` para capturar la ventana con PrintWindow.

| Parámetro | Pasa al juego | Notas |
|---|---|---|
| `-Song` (obligatorio) | `-song` | |
| `-Shots "10,45"` | `-shots` | Capturas internas en `bin/song_shots/` |
| `-WinShots "3,27"` | `-winshots` | Capturas de ventana real |
| `-WallShots "4,6"` | `-wallshots` | Segundos de reloj |
| `-MemLog` | — | Además del pico, cada segundo "reloj;MB en uso;MB privados" en `<Out>\memlog_<canción>.csv` (para ver dónde sube la memoria) |
| `-NoShaders` (switch) | `-noshaders` | |
| `-Die 40` | `-die` | |
| `-DeathShots "0.5,3"` | `-deathshots` | |
| `-DeathConfirm 10` | `-deathconfirm` | |
| `-Hit "Bad Poison"` | `-hit` | |
| `-Skip "emerald"` | `-skip` | |
| `-Pause 30` | `-pause` | |
| `-Exp 20` | `-exp` | |
| `-Press "dodge@12.5"` | `-press` | |
| `-AutoDraw 70` | `-autodraw` | Solo No Party |
| `-Downscroll` (switch) | `-downscroll` | |
| `-AnimLog "2,4"` | `-animlog` | `bin/anim_log.txt` |
| `-Extra "-card black -nobot"` | tal cual | Cualquier otro argumento, separados por espacios |
| `-Out` | — | Por defecto `$env:TEMP\fnf-songtest` |
| `-TimeoutSec` | — | Por defecto 900; luego mata el proceso |

Produce: `<Out>\winshots_<Song>\*.png` (se vacía al empezar), `<Out>\songtest_<Song>.log` (consola),
`bin\song_test.txt` (resultado: inicio, capturas, game over, FPS medios, peor segundo real, segundos < 60 FPS,
saltos de cámara > 30 px). Al acabar imprime el resultado, las líneas de error de scripts (`[lua]`, `Error`,
`Exception`...) y la lista de capturas.

### `tools/run_playtest.ps1`

Lanza `-playtest` (**sin `-mute`**). Parámetros: `-Out` (por defecto `$env:TEMP\fnf-playtest`, log en
`playtest_log.txt`) y `-TimeoutSec` (300). Produce `bin\playtest_result.txt` y `bin\playtest_shots\*.png`.
Es una prueba vieja del grafo: ver reglas.

## Lanzadores `.bat`

Raíz (los que abren el juego pasan por `play.bat`, que hace `start /D <carpeta del exe>`; usa debug y, si no hay, release):

| Archivo | Qué hace |
|---|---|
| `check-dependencies.bat` | Verifica/instala Git, Haxe, VS C++ (winget) y rellena `.haxelib/`. |
| `run.bat [args lime]` | `lime test windows -debug` (compila y abre). |
| `build-release.bat [args lime]` | `lime build windows -release` → `export/release/windows/bin/`. |
| `clean.bat` | Borra `export/` (pide confirmación). |
| `play.bat [args]` | Abre el exe ya compilado con esos argumentos. No compila. |
| `play-song.bat <canción>` | `play.bat -song <canción>`. |
| `run-world.bat [mundo]` | `play.bat -overworld [mundo]`. |
| `run-editor.bat [mundo]` | `play.bat -overworld-editor [mundo]`. |
| `sync-overworlds.bat` | Copia `export/*/windows/bin/assets/shared/overworlds/*.json` al repo. |
| `sync-overworld-art.bat` | Copia `assets/shared/images/overworld/` a las dos builds (arte nuevo sin recompilar). |

`tests/` (doble clic):

| Archivo | Abre |
|---|---|
| `test-world1.bat` / `edit-world1.bat` | Mapa / editor con `world1` |
| `test-danmaku.bat [jefe]` | `-danmaku <jefe>` (por defecto `sentinel`; sin tocar la partida) |
| `test-extras.bat` | `-extras` |
| `test-yararara.bat`, `test-bad-day.bat`, `test-last-course.bat`, `test-chaos.bat`, `test-endless-us.bat`, `test-world-of-chaos.bat` | Canciones del mundo 1 (`play-song.bat`) |
| `test-endless-jp.bat`, `test-golden-land.bat`, `test-hakurei-ii.bat`, `test-ultra-field.bat`, `test-mondaylovania.bat`, `test-thermal-shock.bat`, `test-cornered.bat`, `test-found-you.bat`, `test-perseverance.bat`, `test-broken-reality.bat`, `test-cataclysm.bat`, `test-no-party.bat`, `test-prey.bat` | Canciones de Freeplay (`play-song.bat`) |

Ninguno pasa `-mute`.

## Reglas de las pruebas

- Nunca simular teclado ni ratón (`keybd_event`/`SendKeys`): la ventana no recibe el foco de forma fiable y las
  teclas acaban en otra ventana del usuario. Solo capturas con PrintWindow.
- Lanzar siempre con `-mute` y desde la carpeta del exe (`export/<debug|release>/windows/bin`): el juego busca
  `assets\` en su carpeta de trabajo.
- Las pruebas no deben escribir en la partida del usuario (`funkin.sol`); no restaurar copias de la partida encima
  de la suya. Para capturas del mapa con progreso, usar una copia temporal del mundo con prefijo `zz_`, nunca
  `world1`. No usar `-dm-forget` (la partida guarda récords reales del danmaku).
- No ejecutar las pruebas viejas del grafo (`-selftest` del editor sobre `test_graph` ni el playtest `zz_demo`)
  salvo que el usuario lo pida.
- Una instancia abierta ocupa el puerto de depuración 6972 y cuelga la siguiente (se queda en negro, con "Connected to vsc debugger"). Pasa con la
  autoprueba del editor, que no cierra el juego, y con `-song` de una canción que no existe, que se queda en el menú.
- En debug no hay `CRASH_HANDLER` (cierre mudo); en release los crashes dejan log en
  `export/release/windows/bin/crash/`.
- Compilar: `export HAXELIB_PATH='<raiz>\.haxelib'` antes de `haxelib run lime build windows -debug|-release`
  (desde Bash); los `.bat` ya lo hacen.
