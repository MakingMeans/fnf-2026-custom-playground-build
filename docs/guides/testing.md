# Pruebas y arranques de depuración

Argumentos de línea de comandos del juego, scripts de prueba automática y lanzadores `.bat`.
Fuente de verdad: `source/Main.hx` (y los archivos citados en cada tabla). Todo sacado del código.

## Teclas de prueba en las canciones (provisionales)

Las pidió el usuario el 27/12/2026 para probar él, **también en la release**. `backend/TestKeys`; al acabar el juego se quitan (ese archivo y donde lo nombran PlayState, OverworldState y OverworldData).

| Tecla | Qué hace |
|---|---|
| CTRL + R | Game over al momento, aunque un objeto o una carta salve la vida |
| CTRL + T | El bot, encendido o apagado. **Cuenta en el mapa** como si la hubiera tocado él: nodo, estrellas y EXP (él, 27/12/2026). No guarda récord ni da los logros de tocar bien, para no pisar los suyos |
| CTRL + Y | Más rápido: x1,5, x2, x3 y otra vez normal |
| CTRL + U | Gana la canción al momento, **sin estrellas** (solo la de «superarla», si el nodo la tiene). Cuenta en el mapa y da EXP; sin récord |
| CTRL + I | La gana **con todas las estrellas del nodo**, también las del danmaku, las plataformas y Raymond, y con lo que dan (camino, objeto o llave) |

En *Fate - Gotta Go*, CTRL + U o I gana la canción que suena y empieza la siguiente; al acabar la segunda vale la última tecla pulsada.

Para verlas sin teclado (solo debug): `-testkeys Y@3,T@5,R@11` (o `U@3`, `I@3`), como si se pulsaran en esos segundos de la canción.

## Cómo se leen los argumentos

- `Main.hx` lee `Sys.args()` y elige **un solo** arranque directo, en este orden (el primero que encaje gana):
  `-check-worlds` > `-playtest` > `-mainmenu` > `-title` > `-achievements` > `-options` > `-platform` > `-codes` > `-freeplay` > `-gaster-shop` > `-danmaku`/`-extras`
  > `-overworld-editor` > `-song` > `-overworld`. Sin ninguno: `TitleState` (arranque normal).
- Los diez primeros están dentro de `#if debug`: en release se ignoran.
- **Con `-mute`, `-shot`, `-check-worlds` o `-playtest` no se escribe nada en la partida** (14/12/2026): `TestSave.isolate()` trabaja sobre una copia en
  memoria, y `ClientPrefs.saveSettings` no reescribe `controls_v3.sol` (los controles). Lo que digan las tablas en "Partida" vale solo sin ninguno de ellos.
- `-practice` hace lo mismo **con sonido** y jugando a mano (24/12/2026); en el mapa deja usar `-inventory`, `-presong` y `-press`, como `-shot`.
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
| `-setprogress <archivo>` | Pone la partida del overworld como diga ese archivo de texto (`partidas/partida.txt`) y cierra el juego sin abrir nada; escribe `partida_resultado.txt` junto al exe. Con `-overworld` no cierra: sigue al mapa con esa partida. Con `-mute` trabaja sobre la copia en memoria (así se prueba). Detalle: «Editar la partida (`partida.bat`)». | debug y release (con `-overworld`, solo debug) | **Sí** (la real, salvo con `-mute`) |
| `-newgame`, `-fullgame` | La partida de cero, o con todo hecho (`ProgressSetter`), y cierra el juego. La copia de antes la guarda el `.bat`. Con `-mute`, en memoria. | debug y release | **Sí** |
| `-overworld-editor [mundo]` | Abre el editor de overworld (con ese mundo). | debug y release | Guarda JSON de mundos al guardar; puede tocar progreso de nodos renombrados/borrados |
| `-danmaku castle1` | El danmaku de un castillo como desde Extras, sin elegir jugable (por defecto, el último elegido). Niveles: los de `assets/shared/data/danmaku/` (`castle1` a `castle14`). | debug y release | **No** (`DanmakuState.noSave`) |
| `-danmaku <n> -dm-map <mundo> <nodo>` | Como si se entrara desde ese castillo: al ganar, su canción (`fromOverworld = false`, no cuenta para el mapa). | debug y release | No |
| `-danmaku <n> -dm-select` | Empieza en la pantalla de elegir jugable. | solo debug | No |
| `-extras` | Menú EXTRAS (`ExtrasState`). | debug y release | Normal si se juega desde ahí (récords) |
| `-mainmenu` | Menú principal directo (música del menú a volumen 0, `autoPause` off). | solo debug | No por sí mismo |
| `-title` | La intro y la portada, como al abrir el juego. `-intro-at <s>`: empieza en ese segundo. `-intro-seen`: como si ya se hubiera visto (se puede saltar; solo con `-mute`). | solo debug | Apunta `introSeen` al acabar (no con `-mute`) |
| `-achievements` | Los logros directamente. Con `-all`, como si estuvieran todos conseguidos. | solo debug | Solo si se borra uno (no con `-mute`) |
| `-credits <1 a 4\|short\|menu>`, `-credits-at <s>` | Los créditos largos de ese final (4, el bueno), desde ese segundo; los cortos de Raymond; o el menú para elegirlos (`docs/specs/credits.md`). `-credits-seen`: como si ya se hubieran visto (se pueden saltar; solo con `-mute`). | solo debug lo del segundo | No |
| `-options` | Las opciones directamente. | solo debug | Guarda las opciones, como al entrar a mano (no con `-mute`) |
| `-title`/`-mainmenu`/`-achievements`/`-options`/`-codes`/`-freeplay`/`-danmaku`/`-gaster-shop`/`-overworld` (sin `-shot`) con `-press "accept@3,back@8"` | A esos segundos la acción llega a los controles (`Main.menuPresses`, `Controls.testPresses`; sin teclas simuladas). Vale de una pantalla a otra. | solo debug | — |
| `-song golden-land -scene` (o `cataclysm`) | La escena de entrada que solo sale la primera vez desde el mapa (`objects/MapScene.hx`). En las de Bikini Horrors, la presentación del episodio. | solo debug | No |
| `-raymond <escena>` | Una escena de Raymond, con `-raymond-pc`, `-raymond-type`, `-raymond-phase`, `-raymond-world`, `-raymond-bot` y `-raymond-swap` (`docs/specs/raymond.md`, «Pruebas»). | solo debug | No (copia en memoria) |
| `-codes -tk-route` | Recorre sin interfaz los dos códigos del TASK KILLER (`docs/specs/task-killer.md`); informe en `raymond_test/tk_report.txt`. Borra los archivos de `raymond_test/Documents/`. | solo debug, con `-mute` | No |
| `-tk-seed <hex>`, `-tk-number <dddd>` | La semilla y el número del TASK KILLER. Con `-keys shutdown_note,glitched_item -codes -codes-try ARG_SYBER_<dddd>` (o `VERIFY_BUILD_…`) se prueban a mano; `-gaster-shop gaster_w3 -keys shutdown_note -xp 7000 -shop-buy 1` lo compra. | solo debug, con `-mute` | No |
| `-codes` | Pantalla de códigos de Gorefield (`CodesState`). | solo debug | Normal si se escribe un código a mano |
| `-codes -codes-try <código>` | Escribe ese código solo. Sin `-mute`, en `dryRun`: no da EXP, llaves ni desbloquea canciones; con `-mute` lo hace todo sobre la copia. Con `-` abre la hoja. Con `"*"`, todos los de la tele, uno cada 3 s desde el segundo 6. | solo debug | No |
| `-freeplay` | Freeplay directo; escribe `freeplay_songs.txt` junto al exe (grupo, canción, id, abierta o no, dificultad, duración y mod). Con `-fp-group <grupo>`, `-fp-song <id>` o `-fp-search <texto>` (guion bajo = espacio), abre esa pantalla (`specs/freeplay.md`); con `-fp-lockdemo`, cierra parte de las canciones para ver «? ? ?»; con `-fp-listen`, pone a sonar la elegida (panel del MusicPlayer); con `-press "ui_right@6,accept@8"`, se mueve sin teclas simuladas. | solo debug | No |
| `-gaster-shop <tienda>` | Tienda de Gaster con `remember = false` (no apunta la visita). | solo debug | No |
| `-gaster-shop <t> -forget` | Además borra la marca "ya visitada" de esa tienda. | solo debug | **Sí** (borra `gasterShops.<t>`) |
| `-gaster-shop <t>` con `-shop-main`, `-shop-menu`, `-shop-buy [fila]`, `-shop-sell`, `-shop-pray`, `-shop-talk`, `-shop-duel [fila]`, `-shop-leave` | La tienda, ya en esa parte. `-shop-need <n>`: star power que hay; `-xp <n>`: EXP; `-shop-visits <n>`: visitas hechas; `-shop-fell`: como si ya se hubiera caído del puente de W12; `-shop-won`: como si ya se hubiera ganado a su dueño; `-teto-songs <n>`: canciones de Vocaloid superadas. `-duel-test <s>` y `-duel-lose <s>`: aceptado el reto, la canción empieza en ese segundo, con el bot (cuenta como ganar) o sin tocar nada. | solo debug | No |
| `-platform <nivel>` | Un nivel de plataformas (`w1`, `w2`, `w4`, `w5`, `w8`, `w9`, `w10`, `wl`, `uprising`, `cataclysm`, `chaos`, `hakurei`). `-platform-solid <colores\|all>`: qué bloques están puestos; `-platform-at <columna>`: desde ahí; `-platform-again`: como al volver a un interruptor ya pulsado; `-platform-tour`: nueve paradas de segundo y medio, de punta a punta (para capturas); `-platform-win <s>`: se pasa solo en ese segundo; `-platform-demo <json>`: se juega solo con una solución de `tools/platform_check/check.py` (`docs/specs/platforming.md`); con bloques puestos, la `<nivel>_todos.json`), y `-platform-speed <n>`, n veces más rápido. `-platform-trace`: con la demo, apunta cada medio segundo por dónde va BF, para compararlo con `FNF_CHECK_TRACE=1 python tools/platform_check/check.py --repasar <nivel>`. El txt de las capturas **se acumula** entre pruebas con la misma etiqueta: usar una nueva o mirar las últimas líneas. Sin `-platform-solid`, cuentan los interruptores de la partida. `-platform-file <json> -platform-edit`: lo que abre su editor (`niveles.bat`); se recarga al cambiar el archivo y F5 lo empieza otra vez. Las caídas y si se ha pasado, en el txt de las capturas. `-platform-pause <s>`: la pausa. `-platform-keys`: con `-platform-demo`, también las teclas de ayuda sobre BF. | solo debug | Apunta la carta o el nivel (no con `-mute` ni `-practice`) |
| `-platform <hakurei \| uprising> -platform-race [scene]` | Directo a la carrera contra MariSAD; con `scene`, en Hakurei II, desde la puerta con alas. Con `-platform-demo`, la juega con la solución `<nombre>_carrera.json` de al lado |
| `-marisad <0 \| 1 \| 2>` | Con `-platform`: lo que ya sabes de MariSAD. 0, no la has visto; 1, ya os conocéis; 2, ya la has vencido. La pelea sola, `-platform test_boss` |
| `-suit <black \| white \| green \| purple \| blue>` | Con `-platform`: el traje de MariSAD, sin elegirlo ni guardarlo | solo debug | No |

## Capturas y pruebas automáticas

| Argumento | Qué hace | Build | Partida / salida |
|---|---|---|---|
| `-song <c> -test` | `SongTester`: canción entera en botplay forzado, `autoPause` off; al acabar (o morir) escribe `song_test.txt` y cierra. Tiempo máx. 900 s. Escribe también la línea `Misiones:` (fallos, sucias, vida, corazones y objetos/cartas, lo que leen las misiones del mapa). | solo debug | No. Archivos junto al exe |
| `-shots 10,45.5` | Capturas internas (`BitmapData.draw`) en esos segundos de canción → `song_shots/<c>-<s>.png`. No dibujan vídeos ni cámaras con shader. Con "GPU Caching" (por defecto) el juego se cierra al capturar: pasar también `-nogpucache` (y no medir la memoria en esa ejecución). Los sprites lisos semitransparentes (Screen Coverer, parpadeos, tintes) salen opacos en la captura, no en el juego. | solo debug (`-test`) | `song_shots/` |
| `-winshots 3,27` | En esos segundos escribe `song_winshot.txt`; `run_songtest.ps1` captura la ventana real (PrintWindow, con vídeos y shaders). | solo debug (`-test`) | `song_winshot.txt` |
| `-nohud`, `-quitaftershots` | Sin el HUD (para las portadas del Freeplay); cerrar el juego en cuanto se recoge la última de `-winshots`, sin esperar al final. Con `-Extra "-nohud -quitaftershots"`. | solo debug (`-test`) | — |
| `-wallshots 4,6.5` | Igual, pero en segundos de reloj desde el arranque (intros antes de la canción). | solo debug (`-test`) | idem |
| `-deathvideo <nombre>`, `-deathseen` | El vídeo del game over de Vocaloid que sale (`teto_jockey`), y como si ya se hubieran visto los demás (salta su logro). | solo debug | — |
| `-die <s>` | Vida a 0 en ese segundo de canción (negativo = durante la cuenta atrás). | solo debug (`-test`) | — |
| `-deathshots 0.5,3` | Capturas de ventana en esos segundos desde que abre el game over. | solo debug (`-test`) | — |
| `-deathconfirm <s>` | Pulsa "reintentar" a los `<s>` s del game over (si el game over lo permite; se rinde a los +15 s). | solo debug (`-test`) | — |
| `-hit "Bad Poison"` | El bot también pulsa esas notas (lista con comas). | solo debug (`-test`) | — |
| `-skip "emerald"` | El bot deja pasar esas notas. | solo debug (`-test`) | — |
| `-pause <s>` | Abre la pausa en ese segundo, pide captura a los 1,5 s y acaba. Con `-pauseconfirm`, la captura es la de «Really?» (Restart Song). | solo debug (`-test`) | — |
| `-exp <s>` | Enseña la pantalla de EXP (sin sumar EXP), dos capturas (`exp-a`, `exp-b`) y acaba. | solo debug (`-test`) | No |
| `-press "dodge@12.5,dodge@40"` | En esos segundos la acción cuenta como pulsada un fotograma (`Controls.testPresses`, sin teclas simuladas). | solo debug (`-test`) | — |
| `-holdskip 2,4` | Mantiene Esquivar (`dodge`) cada fotograma entre esos segundos de reloj desde el arranque, como `-wallshots` (también antes de empezar la canción): prueba el "mantener para saltar" de las cinemáticas (`HoldToSkip`). Con `-Extra "-holdskip 2,4"`. | solo debug (`-test`) | — |
| `-dustinold` | Canciones de Dustin' (`DustinStage`): la cámara se gira como en flixel y todos los filtros quedan puestos, como antes de la revisión del 16/12/2026, para comparar. Desde el 28/12 quita también la velocidad, la vida y los fallos de su mod (`DustinStage.modFeel`): es la «versión de antes» de `tools/bat/dustin-comparar.bat` (`herramientas.bat`, 16), que él comparará en 2027. Con el probador, `dustin_perf.txt` (junto al exe) apunta cada 5 s las llamadas de dibujo, las pasadas de filtro y sus megapíxeles, y tras "escala" el zoom de cámara x escala más alto de ese tramo de cada personaje y de los sprites que vigila el escenario (`zoomWatch`): por debajo de 1, su textura se puede reducir a eso (`texture_fit`). El tamaño de las pasadas sigue a la ventana: si la partida guardó pantalla completa (`FlxG.save.data.fullscreen`), el probador también va a pantalla completa (1921x1081 por pasada en una pantalla de 1920x1080, 2,25 veces los píxeles de la ventana de 1280x720), y la memoria sube algo; comparar medidas solo con el mismo tamaño. Con `-Extra "-dustinold"`. | solo pruebas | — |
| `-memreport 2` | Cada 2 s de canción apunta en `mem_report.txt` (junto al exe) la memoria por dentro: GC de hxcpp (en uso, reservado y bloques grandes, que son píxeles de imágenes decodificadas y texturas de filtros), gráficos cacheados (con copia en RAM o solo textura), las imágenes mayores y las texturas de filtros que OpenFL estrena en cada cámara. Con `-Extra "-memreport 2"`; junto con `-MemLog` se cruza con la memoria del proceso por el segundo de reloj. | solo debug (`-test`) | — |
| `-start 340` | La canción empieza en ese segundo (`PlayState.startOnTime`, como "jugar desde aquí" del editor de charts; sin vídeos de entrada): para mirar el final de una canción larga sin esperarla entera. Los `-shots`/`-winshots` siguen en segundos de canción. Con `-Extra "-start 340"`. | solo debug (`-test`) | — |
| `-animlog 2,4` | Personaje, animación y fotograma de BF y rival, cámara y su objetivo cada fotograma entre esos segundos → `anim_log.txt` (el personaje, desde el 18/12/2026: sirve para ver si entra un "Change Character"). | solo debug (`-test`) | `anim_log.txt` |
| `-missclick demon\|hola` | Sorry Missclick: fuerza una de sus dos ramas al azar (Josuke y el demonio, o Smallbob y Holabob). Con `-Extra "-missclick hola"`. | solo debug | — |
| `-noshaders` | Con `-test`: `ClientPrefs.data.shaders = false` en esta partida. En el mapa: sin shaders del overworld. | solo debug | No se guarda |
| `-downscroll` | Con `-test`: downscroll solo en esta partida. | solo debug (`-test`) | No se guarda |
| `-middlescroll`, `-lowquality`, `-noflash`, `-flash`, `-rate <x>` | Con `-test`: flechas en el centro, calidad baja, sin destellos, con destellos (28/12/2026: las pruebas copian sus opciones; así, con destellos aunque estén apagados en ellas) o a otra velocidad, solo en esta partida (23/12/2026). Con `-Extra "-lowquality -noflash"`. | solo debug (`-test`) | No se guarda |
| `-loadstress <n>` | Con `-test`: carga n canciones seguidas (las de `-song`, separadas por comas) sin jugarlas y apunta en `load_stress.txt` (junto al exe) cuántas van; si una no acaba en 30 s, escribe PARADO y se queda abierto para mirarlo (23/12/2026) | solo debug (`-test`) | No se guarda |
| `-retired` | Con `-test`: apunta «RETIRADO A LA VISTA» si un personaje ya cambiado por otro se sigue viendo más de medio segundo (23/12/2026). Hay canciones que lo hacen a propósito, y con `-rate` alto salen avisos falsos (los fundidos no se aceleran). Con `-Extra "-retired"` | solo debug (`-test`) | No se guarda |
| `-loadquit` | Con `-test`: se cierra en cuanto la canción ha cargado, para abrir y cargar muchas veces seguidas (23/12/2026) | solo debug (`-test`) | No se guarda |
| `-chain b,c -chainsec 30 [-chainto freeplay\|map\|menu] [-chainworld zz_x]` | Con `-test`: prueba de memoria encadenada. Juega `chainsec` s de cada canción en botplay, sale como con «Exit to menu» (a Freeplay, al mapa —`chainworld`: una copia `zz_`— o al menú principal) y en cada vuelta apunta la memoria por dentro (GC de hxcpp, imágenes cacheadas con copia en RAM o solo textura, lo que lleva `Paths`, las 4 mayores) a los 4 s y tras una recolección completa; escribe `song_memmark.txt` para que `run_memchain.ps1` mida desde fuera. | solo debug (`-test`) | No (`-mute`: partida en memoria) |
| `-nogpucache` | Con `-mute`: "GPU Caching" apagada en esta ejecución (para comparar la memoria). | solo debug | No se guarda |
| `-autodraw [nota]` | No Party: calca solo las palabras con esa nota (0-100, por defecto 90); log en `no_party_autodraw.txt`. | solo debug | — |
| `-ds-pad [inclinación]` | No Party: como si hubiera un mando; el stick y el botón de pintar reciben valores inventados (alguien que repasa las letras con el stick a esa inclinación, 0-1; por defecto 0,75), con pulso tembloroso y 60 ms de retraso. Log en `no_party_autodraw.txt`. | solo debug | — |
| `-overworld <m> -shot` | A los 3 s guarda `world_shot.png` junto al exe y cierra. `autoPause` off. No guarda la posición de BF. | solo debug | **Puede escribir progreso** (revelados, sincronizar castillos/llaves); solo se salta la posición |
| `-shotat <s>` | Con `-shot`: segundo de la captura (por defecto 3). | solo debug | — |
| `-walk <left\|right\|up\|down>` | Con `-shot`: a los 0,5 s BF echa a andar por código (ver nadar/trepar) y escribe `world_shot_anims.txt` (animación de BF, posición, terreno, `move` y la música con su volumen en cada fotograma; sigue de un mundo a otro). | solo debug | — |
| `-warp` | Con `-shot`: a los 0,5 s BF entra por la tubería o la estrella donde está (el `startNode` de la copia `zz_`) y se apunta lo mismo que con `-walk` hasta la captura en el otro mundo. | solo debug | — |
| `-fullmap [-region] [-from-row <fila>]` | Con `-shot`: mapa entero a escala 1, sin HUD, marco ni BF (imágenes de `art/world_previews/`, con `tools/world_preview.py`). Con `-region`, el mapa principal entero con sus islas: como no cabe en la ventana (720 px de alto), `-from-row 720` saca lo que falta. | solo debug | — |
| `-reveal <nodo>` | Con `-overworld`: como si se acabara de superar ese nodo (solo en esa ejecución, `OverworldData.testCompleted`), para ver cómo se revelan sus caminos y se deshacen las rocas de W2 y W4 o los árboles de W7. Empieza a los 0,4 s y dura menos de 1 s: usar `-shotat 0.5`, `0.7`... | solo debug | No se guarda |
| `-enter [n]` | Con `-overworld` y `-mute`: BF entra solo en su nodo cuando lleva 1,5 s parado, `n` veces (al volver de la canción, otra vez). Con `-snap`, para ver el recorrido completo con su EXP. | solo debug | No (con `-mute`) |
| `-inventory [n]` | Con `-shot`: pulsa la acción del inventario a los 1,5 s, con el cursor en la casilla `n`. `help:<n>`: en la página HELP, fila `n`. | solo debug | — |
| `-inventory item:<n>[:use\|drop[:ask]]`, `item:<n>:use:do[:<fila>]` | El objeto `n` de la bolsa (`-items`), en USE o DROP o ya en la pregunta; con `do`, lo usa de verdad al segundo y medio (la Diplopia copia la fila que se diga). | solo debug, con `-mute` | No |
| `-storm <s>` | En W14, un rayo de la tormenta parado en ese segundo suyo (0,03 y 0,2 son los dos destellos). | solo debug, con `-mute` | No |
| `-inventory curse:<n>:offer\|ask\|do\|after`, `-offer <yes\|no>` | La ofrenda contra esa maldición: la lista, la pregunta, cómo sale (lo decide `-offer`) y lo que queda después. Con `-cursed` y `-items`. | solo debug, con `-mute` | No |
| `-miss-clocks` | En las cuatro canciones de Sakuya, con `-botplay`: el bot falla los relojes, y solo los relojes, para ver el tiempo parado. | solo debug | No |
| `-hk-bomb <s,s,...>`, `-hk-deathbomb` | Hakurei II: intenta tirar la bomba en esos segundos de canción (en el registro, si ha podido), y la tira nada más perder una estrella, para ver el deathbomb (con `-hit danmaku_NOTE`). | solo debug | No |
| `-miss-knives` | Con el anterior: falla también los dos primeros cuchillos de cada reloj, para ver lo que quitan. | solo debug | No |
| `-inventory curse:<n>`, `-cursed <id,id>`, `-no-slot` | La página CURSES del inventario, las maldiciones que se llevan y el hueco de carta sin comprar. | solo debug, con `-mute` | No |
| `-curse <id,id>`, `-curseat <s>` | Maldiciones activas en la canción de la prueba, y a qué segundo caen el tajo y la vuelta de las flechas. | solo debug | No |
| `-shop-pray [fila]` | La tienda de Gaster, directamente en PRAY y, con número, ese rezo. | solo debug, con `-mute` | No |
| `-raymond-chats <n>`, `-cast <id>` | Con `-raymond castle -raymond-world world5` (sin el mundo, la charla se cierra sola): charlas ya hechas (la que toca es la siguiente) y la maldición que cae. | solo debug, con `-mute` | No |
| `-levels` | Con `-overworld -shot`: abre la lista de niveles del mundo (`specs/level-list.md`). | solo debug | — |
| `-map` | Con `-overworld -practice`: abre el mapa (`specs/world-map.md`). `-map-in <mundo> [nodo]`: dentro de ese mundo, con la ruta a ese nodo; con `-map-look`, sin ruta: solo la ficha del nodo; con `-map-out`, en la carta. | solo debug | — |
| `-hints all\|<id,id>` | Con `-overworld -practice -map`: esas pistas de los tenderos, ya contadas (`data/overworld_hints.json`), para ver sus marcas. | solo debug | No |
| `-event <id>` | Con `-overworld <mundo>`: BF echa a andar y salta ese evento (`w1`, `w1-souls` con `-cards black`, `w5`, `w6`, `w7`, `w8`, `w10`, `w11`, `lw`, `ray`; `specs/map-events.md`). | solo debug | — |
| `-event-from <mundo>::<nodo>` | Con `-event`: BF empieza en ese nodo de otro mundo, para ver el evento llegando de verdad (`-event w1 -event-from world3x::x3-3 -press ow_up@4`). | solo debug | — |
| `-events-seen <id,id>` | Como si esos eventos ya se hubieran visto, para ver lo que dejan. | solo debug | — |
| `-nochars` | Con `-test` y `-winshots a,b`: tras la primera captura esconde al rival, a BF y a GF (el escenario limpio para las portadas) y apunta en `song_test.txt` dónde estaba el rival en pantalla (`DADBOX x y ancho alto`). Lo usa `freeplay_stage_shots.ps1 -NoChars`. | solo debug (`-test`) | — |
| `-press "<acción>@<s>,..."` | Con `-overworld`: esas acciones (`ow_right`, `ow_accept`...) cuentan como recién pulsadas un fotograma entero, en el mapa, en lo que tenga abierto encima y en las pantallas a las que se pase. No son teclas simuladas. | solo debug | — |
| `-node <id>` | Con `-overworld`: BF empieza en ese nodo (tiene que estar abierto). | solo debug | No |
| `-soulnote <código>` | Con `-overworld` y `-shot` o `-practice`: a los 1,5 s, la nota de esa alma (`SoulNoteSubState`), como al ganarla |
| `-raymond-trick` | Con `-raymond ending1` a `ending3`: el final, como si ella hubiera hecho trampa (sus frases, sus viñetas y su pista) |
| `-raymond-seen <123>`, `-raymond-back` | Con `-raymond <escena>`: los finales malos ya vistos, y que se vuelve desde el nodo tras una de sus trampas (`docs/specs/raymond.md`) |
| `-itemfull <objeto>` | Con `-overworld -shot` y la bolsa llena (`-items` con ocho): a los 1,5 s, el cuadro de un premio con la bolsa llena (`ItemGetSubState`, cuadrícula para elegir cuál tirar). Con un key item, el cuadro al conseguirlo, con su pista; con `-woke`, el de después de enseñárselo a su dueño. El nodo es de mentira (`zz-itemfull`); con `-mute` no escribe. Se maneja con `-press`. | solo debug | No (con `-mute`) |
| `-presong [remix\|back\|4k\|4kremix]` | Con `-overworld -shot`: abre el menú previo del nodo. `4k` y `4kremix`, en la vuelta de 4 teclas (con `-key-on heart_locket`). | solo debug | — |
| `-key-on <a,b>` | Esos key items, ya reconocidos por su dueño: hacen su efecto (`heart_locket`, `garfields_plush`, `yin_yang_orb`, `love_letter`). | solo debug | No |
| `-4k` | Con `-song`: la canción de 5 o 6 teclas, en 4. | solo debug | — |
| `-ratebad`, `-botcounts`, `-lemon-boop` | Con `-song`: todos los aciertos son BAD; lo que toca el bot suma puntos y precisión (para ver en el marcador lo que hacen los objetos); el Lemon, tocado cada segundo y medio. | solo debug | No |
| `-fresh`, `-stars a,b`, `-items a,b+`, `-gave a,b`, `-notes código,código`, `-record c=puntos:%:fallos`, `-bought a,b` | Preparan la partida en memoria: de cero; lo superado, tal cual se guarda (`world1::w1-2`, `world1::w1-2#star-remix`); objetos (con `+`, en uso); canciones que ya dieron su EXP; récords; lo comprado a Gaster. | solo debug, con `-mute` | No |
| `-win <s>` | Con `-overworld` y `-mute`: la canción que se abra desde el mapa se gana sola en ese segundo, sin fallos, para ver la vuelta (estrellas, caminos, objeto). | solo debug | No (con `-mute`) |
| `-item a,b` | Con `-song`: esos objetos están en uso en la canción. | solo debug | No |
| `-lifelog` | Con `-test`: apunta en `song_test.txt` la vida, los fallos, los objetos en uso y el combo de cada segundo, y la EXP fija de los objetos. | solo debug (`-test`) | — |
| `-missevery <n>`, `-letgo` | Con `-test`: el bot deja pasar una de cada `n` notas (fallos de verdad) / suelta las notas largas a la mitad (Cape Feather). | solo debug (`-test`) | — |
| `-tutorial [hoja]` | Con `-overworld`: enseña el tutorial de la primera vez, por esa hoja. `-tutorial-set <2-4>`: otro de los cuatro (Songs and Stars, Cards and Blocks, Items). | solo debug | — |
| `-cards all\|a,b`, `-equip a,b`, `-slots 2`, `-xp <n>`, `-sale` | Preparan la partida en memoria de la prueba: cartas que se tienen, las puestas, dos ranuras y EXP. `-sale`: con una Steam Sale ya usada. | solo debug, con `-mute` | No |
| `-card a,b` | Con `-song`: esas cartas valen en la canción, como si se abriera desde el mapa (y salen los bloques «!»). `-card-free`: sin sus pegas. | solo debug | No |
| `-fp-cards`, `-fp-card <a,b>`, `-fp-card-free <a,b>`, `-fp-key <n>` | Con `-freeplay -fp-group <grupo>`: abre las cartas de Freeplay, con esas puestas (FULL), esas otras con NO NERF y el cursor en el key item `n`. | solo debug, con `-mute` | No |
| `-blocks` | Con `-song` o `-test`: salen los bloques «!», que fuera del mapa no salen. | solo debug | No |
| `-blast <s>` | Un ataque mortal en ese segundo de canción (para la carta café). | solo debug (`-test`) | — |
| `-nobot` | Sin botplay y sin nadie tocando: cuánto quita cada fallo. | solo debug (`-test`) | — |
| `-fakeout` | Overhead Erect (Whitty): fuerza la muerte falsa del game over (en partida sale 1 de cada 4096 veces). | debug y release | — |
| `-spacemiss` | Violent y Vivacious (VS VAMP), Execution Clap y Fantasy Girl 01 (`SpaceNotes`) y Power Hour (se queda dormido): el bot no toca las notas de espacio (se ven la sangre y la vida que baja) y lo pulsado con `-press "dodge@N"` cuenta. | debug y release |
| `-nododge` | Let There Be Light: no se esquiva ningún rayo. Atrocity y Paranoia (`SpaceAttacks`): tampoco los huesos ni los caparazones. Barnacles y Monitoring (`PeepingEyes`): no se esconde. Prey, Broken Reality, Crossed Out y su Nightmare (23/12/2026): el bot no salta, no ataca ni esquiva (con `-card brown` se ve lo que hace la carta; en debug, cada golpe sale en el log). SteamUnlocked: con botplay, Isaac no se aparta en la batalla (para ver que los golpes quitan vida). Termination: el bot solo esquiva las sierras que matan (las demás le dan: barra más corta, aturdido). Last Course y Chaos (23/12/2026): ni la lengua ni el láser. | con `-song steamunlocked` o `-song termination` | — |
| Almas, hojas de dibujo y 6 teclas (24/12/2026) | `-nododge`: el bot del alma se queda quieto y recibe los golpes. `-autodraw <0-100>`: hasta dónde calca las hojas; `-scribble`, con `-autodraw`, garabatea toda la hoja en vez de calcar (debe suspender); `-sketch <nombre>`, el dibujo que sale (cualquiera, esté o no en esa canción). Al cerrarse, el log dice los golpes del bot (`ALMA`) y la nota (`DIBUJO`). | solo debug | — |
| `-takekey` | Las cuatro canciones con llave: Bad Day, Silly Billy, Sorry Missclick y Thermal Shock (23/12/2026; 30/12/2026): la llave escondida se coge sola cuando ya se ve (nada de ratón). | solo debug, con `-song` | — |
| `-padclick` | Fatality, Silly Billy y Sorry Missclick (`PadCursor`, 23/12/2026): un stick inventado lleva el cursor del mando a lo que haya que coger o cerrar y hace clic encima (nada de mando ni ratón). | solo debug | — |
| `-shop-need <n>` | Con `-gaster-shop`: lo de 1500 EXP o más pide ese star power (para ver lo cerrado; con `-fresh`, que no haya). | solo debug | — |
| `-shop-menu [fila]`, `-shop-sell [fila]`, `-shop-buy [fila]` | Con `-gaster-shop`: salta al menú de la tienda o a la lista de vender, en esa fila; `-shop-buy` la elige a los 2 s (dos veces si pregunta). | solo debug | Compra (no con `-mute`) |
| `-snap 1,2.5` | En cualquier arranque directo: capturas internas en esos segundos (`snap_<s>.png` junto al exe); cierra tras la última. En Opciones → Controles pinta en negro las casillas de las teclas y, con `-press`, llegó a cerrar el juego: ahí, capturar la ventana. | solo debug | — |
| `-explore` | Con `-shot`: a los 0,5 s entra en el modo explorar y sube la cámara (capturar el modo sin teclas). | solo debug | — |
| `cruce a <mundo>: N ms` (traza) | Lo que tarda en montarse el mundo vecino al cruzar andando (W1 ↔ W2, W1 ↔ W6, W6 ↔ W7, W7 ↔ W8). Se provoca en copias `zz_` con `-walk up` desde `w1-8` o `-walk right` desde `castillo-islote` (W1), `-walk down` desde `w2-1` o `w6-1`, `-walk up` desde `castillo` (W6) o `w7-4`, y `-walk down` desde `w8-3`. | solo debug | — |
| `-test-key <llave>` | Con `-overworld`: da esa llave solo en esta ejecución (`OverworldData.testKeys`). | solo debug | Con `-shot`, **al cerrar llama a `resetProgress(mundo)`**: borra el progreso del mundo capturado |
| `-overworld-editor <m> -tab <Pestaña>` | Abre esa pestaña del editor (para capturar). | solo debug | No |
| `-select <nodo>` | Editor: deja ese nodo elegido (pestaña Nodo). | solo debug | No |
| `-palette <atlas>` | Editor: carga esa paleta y entra en modo tiles. | solo debug | No |
| `-shop-leave` | Con `-gaster-shop`: sale sola a los 3 s (capturar la salida). | solo debug | — |
| `-shop-pose <nombre>` | Con `-gaster-shop gaster_w5`: Infemme, quieta en esa animación o esa cara (`docs/specs/shops.md`). Con `-shop-won`, las de después del duelo. | solo debug | — |
| `-visited <mundo,mundo>` | Con `-overworld`: como si BF ya hubiera estado en esos mundos (solo en esa ejecución, `OverworldData.testVisited`), para que se abran las puertas que dependen del otro lado. | solo debug | No se guarda |
| `-exploreto x,y` | Con `-overworld`: la vista de explorar, ya en ese punto del mapa principal (para los filtros de W1X, W2X y W3X). | solo debug | No |
| `-tutorial <hoja> -tutorial-set <1 a 11>` | Con `-overworld`: esa hoja de ese aviso del mapa, sin pulsar nada. | solo debug | No |
| `-black-notes`, `-soul-lost`, `-souls-heard all` | Las flechas negras aunque no se venga del mapa; el alma, como si se hubieran fallado de más; las almas que ya han contestado (`docs/specs/souls.md`). | solo debug | No |
| `-tk-step 0\|1\|2` | Por dónde va el octavo candado: sin Gaster, tras echarlo Raymond o ya con la otra mitad (`docs/specs/task-killer.md`). Con `-overworld world0`, su tienda. | con `-mute` o `-practice` | No |
| `-box` | Las pruebas abren de verdad `OfferingBox.exe`, sobre `raymond_test/` (`docs/specs/offering-box.md`). | con `-mute` o `-raymond` | No |
| `-pranks`, `-steam off\|on\|<juego>`, `-live-wallpaper <exe>`, `-notice` | Las travesuras, escritas en `raymond_test/` y sin tocar el PC; cómo está Steam, de mentira; un Wallpaper Engine **de mentira**, por su ruta entera; el aviso del principio (`docs/specs/mischief.md`). | con `-mute` o `-practice` | No |
| `-notices [<id,id>]`, `-notices-go <s>`, `-notices-once` | Los avisos de las mecánicas en una prueba (sin él no salen, que nadie pulsa ENTER): los de la canción o esos, aunque no los lleve; pasar cada hoja sola a los `s` segundos, y como con la opción en «First Time» (`docs/specs/mechanics-notices.md`). Con `-fresh`, sin ninguno visto. | con `-song` o el mapa | No |
| `-visits` | Raymond sale en este arranque como si le tocara la visita, para ver quién gana si además hay un encuentro de archivos (`docs/specs/raymond.md`). | con `-title` | No |
| `-inventory item:<n>:guide[:do]`, `key:<n>:guide`, `help:<n>:guide` | El botón GUIDE del inventario señalado; con `do`, lo pulsa (con `-mute` no abre el programa: lo apunta). Con `-raymond-phase 9`. | solo debug, con `-mute` | No |
| `-files`, `-file-chat "<quién>><casa>"\|raymond_deleted` | Los personajes como archivos, en `raymond_test/`; una de sus charlas (`docs/specs/character-files.md`). | con `-title` | No |
| `-acts`, `-acts-check`, `-act <escena>`, `-left "<qué>"` | Las reacciones a lo que hace el jugador: activarlas en una prueba, comprobarlas todas solas (`acts_check.txt`, con `-acts -files`), una en el mapa, y dónde se cerró el juego la última vez (`docs/specs/player-acts.md`). | con `-mute` o `-practice` | No |
| `-grip`, `-raymond-phase <n>` | La pantalla completa a la fuerza también en las pruebas; por dónde va la historia de Raymond, en cualquier pantalla. | con `-mute` o `-practice` | No |
| `-bridge-fall`, `-raymond fall` | La caída del puente de W12, desde el mapa, y lo que viene después, en negro. | solo debug | No |
| `-raymond show` | El teatro de MariSAD de W14 (`states/DrawingShowState`), desde el principio. `-show-stars <n>`: con esas estrellas; `-show-tries <n>`: como si ya lo hubiera intentado n veces (también en el mapa, con `-event w14-show`); `-show-from <hoja>`: directo a ese dibujo, de 1 a 38; `-show-win`: como si acabara de terminar el último |
| `-show-auto` | Con lo anterior: los diálogos pasan solos y el bot dibuja. `-show-fail <1,5:85,9\|all>`: esas hojas se las deja a medias, o hechas hasta ese tanto por ciento (30/12/2026: 85, 75 y 65 dan los tres precios de en medio); `-show-fast`: cada una en un segundo |
| `-star-gamble <estrellas>` | Star Gamble como en la historia de W12 (`backend/StarGamble`), con esas estrellas. `-star-gamble-won` (30/12/2026) abre directamente el error de Windows de haberle ganado; `-sg-bot`: la juega el bot; `-sg-ignore`: el bot no salta ni ataca; `-sg-stars <n>`: con `-song star-gamble`, con cuántas se empieza. Las estrellas salen por consola cada 100 pasos (`ESTRELLAS`), y también con cuántas empieza y si se rinde. Con `-press "ui_right@60,accept@61"` se contesta a «GIVE UP?». Con `-beta` la juega un jugador de prueba: dice que NO tres veces y a la cuarta se rinde. | solo con `-mute`; lo demás, solo debug | No |
| `-checkpoints` | Con `-song pool-parti`: los puntos de control del duelo, sin pasar por la tienda. | solo debug | No |
| `-soundlog` | Con `-test`: cada medio segundo apunta en `sound_log.txt` lo que está sonando (para buscar un sonido que se queda pegado). | solo debug | — |
| `-deathfilm <carpeta> <antes> <después>` | Con `-die`: graba la muerte desde dentro, de `<antes>` segundos antes a `<después>` segundos después, para ponerla al lado de un vídeo del mod. Al acabar, cierra el juego. Lo pasa a láminas `.claude/lineas/muerte.py`; ver «Comparar con un vídeo del mod». | solo debug (`-test`) | — |
| `-recsound <archivo>` | Apunta en cada fotograma lo que estaría sonando (archivo, por dónde va, volumen y velocidad), aunque vaya con `-mute`. Lo usa `tools/video/`. | solo debug | — |
| `-check-worlds` | Escribe `check_worlds.txt` (la partida antes y después de pasarla a los números nuevos, sobre una copia; avisos de `checkWorld` y pendientes de todos los mundos) y se cierra. | solo debug | No (solo lee) |

## Solo depuración (pruebas viejas y trucos)

| Argumento | Qué hace | Partida |
|---|---|---|
| `-playtest` | `OverworldPlaytest`: monta `zz_demo*` con funciones del editor, los juega por código, escribe `playtest_result.txt` y `playtest_shots/`, los borra y cierra. **No ejecutar salvo petición.** | Escribe y luego resetea el progreso de los `zz_` |
| `-overworld-editor test_graph -selftest` | Autoprueba del editor: crea mundos `zz_*`, los comprueba y los borra. **No cierra el juego. No ejecutar salvo petición.** Necesita `test_graph`, borrado el 16/12/2026 (está en git, commit `96792dc`). | Toca solo `zz_*` |
| `-danmaku raymond1` / `raymond2`, `-dm-doomed` | Las dos batallas de Raymond (24/12/2026, `specs/danmaku.md`). Con `-dm-doomed`, `raymond1` es la imposible. Al acabar escriben en la consola `Raymond: <nivel> onEnd(true|false)` y van a EXTRAS. Capturas, con `-raymond-pc Alex`. | — |
| `-dm-god` | Danmaku: invencible. | — |
| `-dm-bot` | Danmaku: juega solo. | — |
| `-dm-pure` | Danmaku (30/12/2026), solo debug, con `-dm-bot`: ni muere ni tira bombas, y cuenta cada golpe. Con `-dm-tour`, dice si cada ataque se puede pasar sin golpes, sin bombas y antes de que se acabe su tiempo. | — |
| `-taunt first\|again\|lost_1\|lost_2\|won` | Con `-song unbeatable`: qué tanda de frases dice Raymond en el último minuto (30/12/2026). | No |
| `-dm-select`, `-bought <objetos>` | Con `-danmaku <n>`: abre la pantalla de elegir; con `-dm-player reimu:blue`, en ese traje; `-bought outfit_reimu_blue` lo da por comprado (30/12/2026). | No |
| `-raymond friends` | Lo último del final bueno, tras los créditos: MariSAD y Buggy (30/12/2026). | No |
| `-dm-focus` | Danmaku: FOCUS siempre puesto (se ven la hitbox y las aspas, y los orbes en sus huecos de FOCUS), para capturarlos sin teclado. | — |
| `-dm-attack <n>` | Danmaku: empieza en esa fase de la jefa (0 o 1). `-dm-from <s>`: en ese segundo de las oleadas. | — |
| `-dm-player <quién>[:<traje>[:<disparo>]]`, `-dm-power <p>`, `-dm-bomb <s>` | Danmaku: jugable (`reimu`, `marisa`), traje y disparo (0, el de siempre; 1, agujas o misiles; 26/12/2026), poder al empezar y una bomba en ese segundo. | — |
| `-dm-menu <pause\|over\|clear> <s>` | Danmaku: abre la pausa, el game over o la victoria (STAGE CLEAR, como si cayera el último ataque; necesita `-dm-attack`) a los `s` segundos del minijuego, que empiezan a contar unos 3 s después de abrir la ventana. Para capturarlos sin teclado. | — |
| `-dm-lock <s>`, `-dm-count <s>` | Danmaku (UX bloque 1, 22/12/2026): alargan a `<s>` segundos el bloqueo de entrada de la pausa y el game over (normal, 0,5 s; barra fina de 4 px) y la cuenta atrás al reanudar (normal, 1 s), para poder capturarlos. Con `-dm-menu pause 5 -dm-lock 6`, la barra a medias a los ~3 s del menú; con `-press "accept@9" -dm-count 6`, la cuenta atrás tras elegir RESUME. | — |
| `-dm-pad` | Danmaku: las leyendas de teclas (panel, elegir jugable, EXTRAS) y el rótulo «Hold ... to skip» del diálogo salen como si lo último usado fuera un mando. Sin mando conectado, los botones salen con los nombres de un mando desconocido («Action Down»). | — |
| `-dm-talk <n>` | Danmaku (23/12/2026), solo debug: la jefa entra nada más empezar, sin oleadas ni jefa intermedia, y su diálogo arranca en la línea `n` (desde 0). Para ver los retratos y las caras de cada línea. | — |
| `-dm-kill <s>` | Danmaku (27/12/2026), solo debug: rompe el ataque en curso a ese segundo, para ver la muerte de la jefa y el paso de un ataque a otro. | — |
| `-dm-lives <n>`, `-dm-die <s>`, `-dm-help-seen`, `-dm-skip <s>` | Danmaku (UX bloque 2, 22/12/2026), solo debug: empezar con `n` vidas de reserva (con `0`, LAST LIFE desde el principio); con `-dm-hit`, un golpe de verdad en vez de eso, con su margen para la bomba; perder una vida a ese segundo del nivel (`-dm-lives 1 -dm-die 8 -dm-god`: LAST LIFE y, 3 s después, el aro de la invulnerabilidad); dar por vistas las ayudas de la primera vez (línea de la tarjeta de entrada y pista del primer golpe; sin esta opción salen siempre en una prueba directa, porque lo visto va a un objeto suelto). El diálogo de la jefa: `-dm-from <s>` justo antes de que entre (castillo 3: `-dm-from 54`); `-dm-skip <s>` lo salta a esos segundos de empezar, para comprobar que lleva a la jefa (mantener ESPACIO de verdad no se puede simular: `-press` solo dura un fotograma). | — |
| `-extras-at <n>`, `-dm-dim <v>` | Danmaku, solo debug: `-extras-at 7` empieza EXTRAS en ese castillo (0 es el primero), para capturar la lista desplazada sin pulsar nada; los no vistos salen como «? ? ?» y con `-extras-all` se abren todos; combinar con `-extras-records -mute` y moverse con `-press "ui_down@5.5,ui_down@6,..."` (las pulsaciones llegan a la pantalla unos segundos después de abrir la ventana y alguna se pierde: poner varias de más y capturar tarde). `-dm-dim 0.5` pone el «Danmaku Background Dim» (0, 0,25 o 0,5) solo en esa ejecución, sin tocar las opciones guardadas. Para ver el ajuste en Opciones: `-options -mute -press "ui_down@5,ui_down@5.4,ui_down@5.8,ui_down@6.2,accept@6.8,ui_down@12.6,..."` (en Visuals, 6 abajo desde la primera fila; la pantalla va ~4 s por detrás del reloj de la ventana). El STAGE CLEAR dura 13 s: `-dm-menu clear 4 -dm-attack 1` y capturar de los 15 a los 29 s de la ventana. | — |
| `-extras-all` | Extras: enseña todos los niveles aunque no se hayan visto. | — |
| `-dm-done castle1,castle2` | Con `-mute` (partida en memoria; UX bloque 4, 22/12/2026), solo debug: esos danmakus cuentan como ya ganados desde el mapa (`danmakuDone`) y sin la marca `danmakuStarsMigrated`, así que al arrancar corre la migración que da la estrella «Beat the danmaku» a esos castillos (ver con `-overworld ... -presong`). Sin esta opción, una partida de prueba sin `danmakuDone` no recibe nada. | No (copia en memoria) |
| `-dm-losses <n>`, `-dm-offer <pay\|no>`, `-dm-paid <castillos>` | Danmaku (30/12/2026): con `-dm-map`, las veces que ya se ha perdido ese castillo (`-dm-losses 4 -dm-menu over 1`: a la quinta sale Raymond a ofrecer saltárselo); `-dm-offer` contesta por ella sin teclas; `-dm-paid castle1,castle2`, en el mapa, los da por pagados, y con `-presong danmaku` el menú previo se abre en esa hoja. | solo debug | No (copia en memoria) |
| `-dm-save` | Con `-danmaku <n> -dm-map <mundo> <nodo>` y `-mute` (UX bloque 4, 22/12/2026): en vez de no apuntar nada, lo apunta todo en la **copia en memoria** de la partida. Sirve para probar el recorrido entero del castillo sin teclas: `-danmaku castle1 -dm-map zz_x castillo-final -dm-save -dm-menu clear 3 -win 5 -mute` gana el danmaku, da su estrella, gana la canción y vuelve al mapa. Sin `-mute` no hace nada. | solo debug | No (copia en memoria) |
| `-extras-records` | Solo con `-extras` y `-mute`: apunta records inventados de cartas y niveles en la copia en memoria de la partida, para capturar el panel de EXTRAS. | solo debug | No (copia en memoria) |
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
`bin\song_test.txt` (resultado: inicio, capturas, game over, FPS medios, peor segundo real, segundos < 60 FPS y sus
tramos —segundo de la canción y el peor FPS de cada uno, hasta 20—, y al empezar cada tramo los tweens, temporizadores,
objetos, notas y sprites de puntuación, y lo que se dibuja: cuántos sprites, su área en pantallas de 1280×720 y los cuatro
que más ocupan, el zoom del juego y del HUD, y en qué se va cada fotograma: `update` y `draw` de flixel y el resto, que es
el render de OpenFL, la gráfica y la espera de la pantalla (18/12/2026); saltos de cámara > 30 px). Al acabar imprime el resultado, las líneas de error de scripts (`[lua]`, `Error`,
`Exception`...) y la lista de capturas.

Los FPS del probador son los de la **build debug**, que va sin optimizar: un tramo lento puede ir bien en la release
(Suffering Siblings V3, 18/12/2026: ~40 FPS en debug, 144 en release). Para mirarlo en la release:
`tools/run_releaseshots.ps1 -Song <c> -From <s> -To <s> -Every <s>` la abre con `-song <c> -botplay -mute` y captura la
ventana cada `-Every` segundos de reloj (con el contador de FPS si está puesto) en `%TEMP%\fnf-songtest\release_<c>\`.

**Una canción entera** (24/12/2026): sin `-start` y con `-Extra "-rate 4"`, cerca de un minuto por canción. Las capturas a mitad no enseñan ni el vídeo de
entrada de la primera vez ni cuánta vida queda al final; así salieron Fantasy Girl 01 (se cerraba al entrar), Termination, Found You y Parasite. Qué mirar:

- `vida` y `vida minima` del bot, que no falla: si una misión de vida pide más de lo que saca él, es imposible. La de Gospel lo es a propósito (carta azul).
- A 4x salen avisos falsos en lo que va con el reloj: en Power Hour el bot se duerme. Repetirlo a velocidad normal antes de tocar nada.
- Una nota tuya cura 0,02 y un fallo quita 0,1, con la barra entera en 2 (`Note.hitHealth`, `missHealth`).

### `tools/run_playtest.ps1`

Lanza `-playtest` (**sin `-mute`**). Parámetros: `-Out` (por defecto `$env:TEMP\fnf-playtest`, log en
`playtest_log.txt`) y `-TimeoutSec` (300). Produce `bin\playtest_result.txt` y `bin\playtest_shots\*.png`.
Es una prueba vieja del grafo: ver reglas.

## Editar la partida (`partida.bat`)

Para probar sin jugar el mapa entero (18/12/2026). Se edita `partidas/partida.txt`, se cierra el juego y se ejecuta `partida.bat`. **Lo que no
aparece en las listas queda cerrado. No hace copia de seguridad: toca la partida real** (`funkin.sol`, la misma en debug y en release).

```
mundos = 1, 2, 3, 15        # 1-14 = W1..W14; 15 = W1X, 16 = W2X, 17 = W3X, 18 = Lost World, 19 = Star Road (también "1-6", "todos", "ninguno")
interruptores = 1, 2        # 1-8 = las cartas 8, 9, 10, J, Q, K, A, JOKER (amarilla, verde, roja, azul, naranja, morada, café, negra)
empezar_en =                # opcional: 0 = W0, 1-19 = ese mundo (en su nodo inicial); vacío = al principio del juego
```

`partida.bat todo` y `partida.bat nada` usan `partidas/todo.txt` y `partidas/nada.txt`; también acepta una ruta. Código: `source/backend/ProgressSetter.hx`
(el archivo se lee entero y se valida antes: con un error no se toca nada) y los ganchos de `Main.hx`.

Qué pone exactamente (reescribe `overworldProgress`, `overworldVisited`, `cards`, `cardsEquipped` y `overworldPosition`; lo demás de la partida no se toca):

| Campo | Resultado |
|---|---|
| Mundo de la lista | Todos sus niveles superados (`mundo::nodo`), con todas sus estrellas y su salida secreta (`#secret`) si el nivel la tiene. Los objetos de esos nodos los da el mapa al pisarlos. Los caminos que abre quedan abiertos. Hoy ningún mundo tiene llaves ni puertas; si las hubiera, se marcan solo si ya se tiene su llave (las llaves no se tocan) |
| Mundo que no está | Sin nada superado (se borra todo lo guardado antes en `overworldProgress`) y sin marca de visitado |
| W0 (Warp Zone) | No tiene niveles ni lista. Sus tuberías se abren solas: la de un mundo se abre con su castillo (la tubería gris de ese mundo) y con el mundo marcado como visitado. Con algún mundo W1-W14 en la lista, W0 también se marca visitado |
| Visitados | Los mundos de la lista (más W0). Los que no están, sin marca, para que tampoco abran puertas del otro lado |
| Interruptor de la lista | Su nodo (`palacio` de W1, W2, W4, W5, W8, W9, W10 y Lost World) superado y la carta en `cards` |
| Interruptor que no está | Nodo sin pulsar, carta fuera de `cards` y fuera de `cardsEquipped`. **Manda sobre la lista de mundos**: con W2 y sin el interruptor 2, W2 queda a 8/9 (el resumen lo avisa) |
| Posición de BF | Sin `empezar_en`, se borra (el juego empieza en W1). Con él, el nodo inicial de ese mundo si está abierto con esta partida |
| Sin tocar | EXP y EXP ya dada (repetir un nivel superado da el 20 %), llaves, tienda de Gaster y mejoras, tutorial, records, códigos, minijuego y ajustes |

Al acabar, el `.bat` enseña `partida_resultado.txt` (junto al exe): mundos y niveles superados, el estado de cada interruptor, qué tuberías de W0 están abiertas
y avisos (un mundo sin su interruptor, o al revés). El `.bat` se niega si el juego está abierto (al cerrarse reescribiría la partida) y usa debug si existe, si no release;
la release solo sirve si se ha recompilado desde este cambio. El juego abre una ventana un instante y la cierra (la crea la librería antes de que corra nuestro código).

### Guardar y empezar de cero (19/12/2026)

- `partida-guardar.bat minombre` guarda la partida de ahora y `partida-cargar.bat minombre` la vuelve a poner (antes guarda la que hubiera en `antes_de_cargar`). Copian
  `funkin.sol` entero, con récords y todo.
- `partida-limpia.bat` deja el juego de cero: mapa, estrellas, EXP, cartas, objetos, llaves, Gaster, tutorial y danmaku (`ProgressSetter.STORY_FIELDS`) y, desde el
  21/12/2026, también récords, logros, códigos y la intro vista. **Solo se quedan las opciones** (`ClientPrefs.data`, el volumen; las teclas van en otro archivo).
  Antes guarda una copia en `antes_de_empezar`.
- Los tres se niegan con el juego abierto. Para probarlos sin tocar la partida: `FNF_SAVE_DIR`, `FNF_COPIES_DIR`, `FNF_YES=1`, `FNF_NO_PAUSE=1` y `FNF_GAME_ARGS=-mute`.

**Probarlo sin tocar la partida**: `FNF2026Playground.exe -setprogress <archivo> -mute` (copia en memoria: nada se escribe, el resumen lo dice) y, para verlo en el mapa,
`-overworld [mundo] -shot -mute -setprogress <archivo>` (captura `world_shot.png`). Sin `-mute`, escribe de verdad.

## Lanzadores `.bat`

En la raíz solo quedan los que él usa (25/12/2026); lo demás está en `tools/bat/` y se abre desde el menú de `herramientas.bat`. Los que abren el juego lo hacen
desde la carpeta del exe, con la debug y, si no hay, con la release.

| Raíz | Qué hace |
|---|---|
| `play.bat [args]` | Abre el juego ya compilado, con esos argumentos (`play.bat -song cornered`, `-overworld world5`, `-overworld-editor world5`). No compila. |
| `partida-limpia.bat` | Su partida, de cero (`-newgame`). Pregunta y guarda antes una copia. |
| `partida-100.bat` | Su partida, con todo hecho (`-fullgame`). Pregunta y guarda antes una copia. |
| `eventos.bat [evento]` | Una partida aparte justo antes de cada evento de la historia, desde un menú; se juega y se guarda sin tocar la suya. `-evento <id>`, `-callado` para capturas y `-evento comprobar -callado` para revisarlos todos. Ver `docs/specs/event-saves.md`. |
| `dialogos.bat` | Abre en el navegador la página de los diálogos; su botón «Ver en el juego» abre esa escena en la debug sin tocar la partida. `--raiz <carpeta>` trabaja sobre una copia de `assets/`. Ver `tools.md`. |
| `herramientas.bat` | El menú con lo de abajo. |

| `tools/bat/` | Qué hace |
|---|---|
| `check-dependencies.bat` | Verifica/instala Git, Haxe, VS C++ (winget) y rellena `.haxelib/`. |
| `run.bat [args lime]` | `lime test windows -debug` (compila y abre). |
| `build-release.bat [args lime]` | `lime build windows -release` → `export/release/windows/bin/`. |
| `clean.bat` | Borra `export/` (pide confirmación). |
| `raymond-escenas.bat [opción]` | Todas las escenas de Raymond y las maldiciones, desde un menú, con sonido y sin tocar la partida (usa `-raymond` y `-practice`). Solo debug. Ver `docs/specs/raymond.md`, «Pruebas». |
| `partida.bat [archivo]` | Edita la partida del overworld con `partidas/partida.txt` (o `partidas/<nombre>.txt`, o una ruta): `-setprogress`. Ver «Editar la partida». |
| `partida-guardar.bat [nombre]` / `partida-cargar.bat [nombre]` | Guarda una copia de la partida en `partidas/guardadas/` (fuera del repo) o pone una. Ver «Guardar y empezar de cero». |
| `partida-poner.bat limpia\|completa` | Lo que hacen `partida-limpia.bat` y `partida-100.bat`. |
| `sync-overworlds.bat` | Copia `export/*/windows/bin/assets/shared/overworlds/*.json` al repo. |
| `sync-overworld-art.bat` | Copia `assets/shared/images/overworld/` a las dos builds (arte nuevo sin recompilar). |

`tests/` (doble clic):

| Archivo | Abre |
|---|---|
| `test-world1.bat` / `edit-world1.bat` | Mapa / editor con `world1` |
| `test-danmaku.bat [nivel]` | `-danmaku <nivel>` (por defecto `castle1`; sin tocar la partida) |
| `test-extras.bat` | `-extras` |
| `test-yararara.bat`, `test-bad-day.bat`, `test-last-course.bat`, `test-chaos.bat`, `test-endless-us.bat`, `test-world-of-chaos.bat` | Canciones del mundo 1 (`play.bat -song`) |
| `test-endless-jp.bat`, `test-golden-land.bat`, `test-hakurei-ii.bat`, `test-ultra-field.bat`, `test-mondaylovania.bat`, `test-thermal-shock.bat`, `test-cornered.bat`, `test-found-you.bat`, `test-perseverance.bat`, `test-broken-reality.bat`, `test-cataclysm.bat`, `test-no-party.bat`, `test-prey.bat` | Canciones de Freeplay (`play.bat -song`) |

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
- **La captura interna (`-shot`, `-shots`) cierra el juego pasados unos 5 s** en el mapa y en las canciones desde el 19/12/2026: falla `lime.ndll` al dibujar por software, no
  el juego. Capturar la ventana con PrintWindow (`-winshots`, `run_songtest.ps1 -WinShots`). En los menús sigue yendo bien (`-snap`).
- Una instancia abierta ocupa el puerto de depuración 6972 y cuelga la siguiente (se queda en negro, con "Connected to vsc debugger"; si va bien, el registro dice "Failed to connect"). Pasa también si él está jugando con la debug: mirar antes el puerto (`Get-NetTCPConnection -LocalPort 6972`). Pasa con la
  autoprueba del editor, que no cierra el juego, y con `-song` de una canción que no existe, que se queda en el menú.
- En debug no hay `CRASH_HANDLER` (cierre mudo); en release los crashes dejan log en
  `export/release/windows/bin/crash/`. En los dos, Windows guarda un volcado en `%LOCALAPPDATA%\CrashDumps`:
  `python tools/crash_dump.py [volcado]` (sin nada, el último) dice el hilo, si había un vídeo abierto y la pila con las funciones
  del `.pdb` de `export/debug/windows/obj` (21/12/2026). Si se ha vuelto a compilar desde el cierre, las funciones de Haxe pueden
  salir corridas: lo avisa.
- **Juego congelado** («no responde» o la carga no acaba): sin cerrarlo, `python tools/crash_dump.py --colgado` saca un volcado y dice en qué está
  parado cada hilo (23/12/2026). `--hilos <volcado>` hace lo mismo con uno ya guardado.
- **Nunca abrir dos juegos de depuración a la vez**: el servidor de depuración de uno se conecta al del otro y se congelan los dos (23/12/2026).
- Compilar: `export HAXELIB_PATH='<raiz>\.haxelib'` antes de `haxelib run lime build windows -debug|-release`
  (desde Bash); los `.bat` ya lo hacen.

## Pruebas sin ventanas (25/12/2026)

En su pantalla no sale nada: el juego se abre en un escritorio de Windows aparte (`fnf_pruebas`) y **se hace las fotos él mismo** (`backend/SelfShots`, `-selfshots <carpeta/nombre> -selfshots-at <s,s,s>`, solo debug), con un txt de lo que va apuntando.
`-selfshots-song` cuenta los segundos de la canción (no los del reloj), para comparar con un vídeo del mod, y `-at <s>`, con `-song`, la empieza en ese segundo.
Con `-song`, `-level <mundo::nodo>` la juega como si se entrara a ese nodo del mapa (sus estrellas, la canción que va detrás y la vuelta al mapa); `-counts`: lo que gana el bot cuenta (en la copia de la partida de las pruebas, nunca en la del
jugador); `-raymond-next`: su cuadro entre Fate y Gotta Go se cierra solo.
Los eventos de antes se hacen todos de golpe, así que hay que entrar en el acto anterior al que se mira: entrando justo antes salen personajes, fundidos y avisos de la depuradora que en una partida no están.
`-fpslog` apunta cada segundo, en `<carpeta/nombre>-fps.txt`, el de la canción, los fotogramas y el más largo (ms), sin tope de fotogramas: para comparar antes y después de tocar algo que vaya lento, con `-selfshots-size 1920x1080` y nada más abierto.

`-selfshots-size 1920x1080` abre la ventana de ese tamaño, como a pantalla completa: hay fallos de dibujo que a 1280x720 no salen. Los scripts están en `.claude/lineas/` (local):

| Script | Qué hace |
|---|---|
| `aparte.sh` | Compila la debug sin tocar `export/debug` (él puede estar jugando). El exe queda en `export/pruebas/bin`, que comparte los assets con ella y lleva su propia lista de archivos (`manifiesto.py`), para que vea los nuevos. Mirar que acabe en «salida 0» |
| `ocultas.sh "nombre\|argumentos\|segundos" ...` | Abre ese exe en el escritorio aparte, de dos en dos, y deja las capturas. Si la etiqueta ya tenía, aparta las viejas a `.claude/pruebas_viejas/` (30/12/2026: se mezclaban las de dos exes si la tanda se cortaba) |
| `carriles.sh ... -- ...` | Lo mismo en dos carriles: una prueba larga no frena a las cortas. Se niega si el exe es más viejo que el código |
| `plataformas_fotos.sh [niveles]` | Los niveles de plataformas, de punta a punta |
| `hoja3.py <salida.png> <columnas> <nombre>...` | Junta las capturas en una lámina |

`-controls-at <n>`, con `-options`: los controles, desde esa fila.

También con las partidas de los eventos (`-evento <id> -callado`), de una en una. **Las capturas de `-shot` no valen para juzgar los dibujos:** pinta la pantalla sin la tarjeta gráfica y las estrellas de la lista de niveles
salen como ruido azul; con `ocultas.sh` se ven como en el juego. `-acts-check` va solo con `-acts -files` (sin ellos avisa de que no puede borrar un archivo).

**Al quitar un recurso que el exe viejo todavía pide**, esperar a compilar para borrarlo de `export/`: si él tiene el juego abierto, se queda sin ese sonido y con el aviso en pantalla.

### Comparar con un vídeo del mod (28/12/2026)

Los fallos de sitio, tamaño y tiempo no los ve el bot ni se deducen del código: hay que poner los dos dibujos del mismo segundo uno encima de otro. Todo en `.claude/lineas/` (local):

- **Una muerte**: `bash .claude/lineas/muertes.sh "tag|cancion|segundo|confirmar a|más args" ...` mata a BF en ese segundo y la graba en `.claude/pruebas/<tag>/f/<ms>.jpg` (100000 = el momento en que se abre el game over), con los sonidos
  en `sonidos_claro.txt`. «Se cerró solo» es normal: la grabación cierra el juego. Probar **varios momentos** de la canción: con la cámara lejos o en otro escenario es donde se descoloca. `python .claude/lineas/vistas.py salida.jpg 0,0.5,1,2 tag tag` las resume, una por fila.
- **La canción entera**: `bash .claude/lineas/cancion.sh <tag> <cancion> <desde> <hasta> <cada> [args]`, una foto cada tantos segundos **de canción**.
- **El vídeo del mod**: en el navegador, sin sonido, una rejilla con sus fotogramas. El desfase se mide con la primera flecha del jugador (`python .claude/lineas/notas.py <cancion> <desde> <hasta>`) y se comprueba al final de la canción.
- **La pareja**: `pareja.py` (muertes) y `parejas_cancion.py` (canciones) las juntan: arriba el mod, abajo lo nuestro. Y se miran.

## Beta tester (`-beta`, solo debug, 25/12/2026)

`source/backend/BetaTester.hx` se pasa el modo historia solo: canta con errores (más con notas rápidas, dobles, repetidas y 6 teclas), se despista con las mecánicas, usa cartas y objetos cuando pierde, compra,
juega los danmakus y anota todo. Lleva **su propia partida** en un archivo; la del jugador no se toca. Siempre con `-mute`.

| Argumento | Qué hace |
|---|---|
| `-overworld -beta <archivo>` | Su partida. Si no existe, empieza de cero (con la primera sesión de Raymond ya hecha). Al lado escribe `<archivo>.diario.txt` |
| `-beta-skill <0 a 1>` | Lo bien que toca: 0.3, regular tirando a malo; **1, sin un solo fallo** |
| `-beta-speed <n>` | Veces más rápido (hasta 4 va bien; el danmaku, a 2 como mucho) |
| `-beta-minutes <n>` | Cierra al volver al mapa pasado ese rato. También cierra si aparece `<archivo>.para` |
| `-beta-route <lista>` | **Derecho al final** (26/12/2026): solo pisa los niveles de esa lista, `mundo/nodo` por renglón (`#secret` detrás si hacen falta todas sus estrellas). Se rinde en Star Gamble y entra maldito en Broken Reality. Si pierde con Raymond por falta de estrellas, juega de todo hasta tener 200. La ruta corta la calcula `.claude/noche2/ruta.py` | solo debug | En su archivo |
| `-beta-all` | **Lo explora todo** (26/12/2026): se viste para cada misión (carta u objeto que pide), compra el hueco de carta, busca las seis almas, resuelve los candados del TASK KILLER y se quita las maldiciones antes de Broken Reality. En W3X lleva la JOKER (sin ella, las flechas negras son fallos seguros). Con 350 estrellas va a por los cuatro key items y a Unbeatable. Acaba al ver el final bueno | solo debug | En su archivo |
| `-beta-demos <carpeta>` | Juega los niveles de plataformas con las soluciones de `tools/platform_check` (`<nivel>.json`, `<nivel>_todos.json`); sin ellas, se los salta | solo debug | — |
| `-beta-giveup <n>`, `-beta-hopeless <n>` | Muertes seguidas para dejar un nivel para luego (4) y para darlo por imposible (9) | solo debug | — |
| `-beta-undo "world2x/castillo;~cataclysm;world14/*;>world2x/x2-4"` | Una sola vez, al seguir una partida: como si no hubiera ganado esos nodos (`*`, el mundo entero); con `~`, un nivel de plataformas, y con `>`, dónde está BF | solo debug | — |
| `-beta-cut` | El tester salta cada vídeo de entrada nada más abrirse (26/12/2026: así se cerraba el juego) | solo debug | — |
| `-beta-curious` | **Toquetea los menús** (28/12/2026): ofrece objetos por las maldiciones con las teclas del inventario, abre la lista de niveles y el mapa en cada mundo nuevo y pulsa al azar, y a veces pausa una canción y la sigue, la repite o se sale | solo debug | En su archivo |
| `-beta-film <carpeta>` | **Graba la partida** (`backend/BetaFilm`): cada toma en su carpeta con fotogramas, sonido y rótulos, a velocidad normal; entre toma y toma sigue acelerado. Además, una foto de cada pantalla en `fotos/`. Se monta con `tools/video/partida.py` | solo debug | — |
| `-beta-lab <lista>` | En vez de jugar, prueba combinaciones: `cancion\|inicio\|segundos\|cartas\|objetos\|maldiciones` por renglón (`-`, nada). Con `todo` en segundos, la canción entera y qué estrellas da. **Limpiezas de memoria** del motor: cuántas y lo que tarda la mayor (en debug van sin optimizar, más lentas que en la release). **Parones:** cada fotograma de más de 150 ms sale en su renglón con el segundo, lo que tardan las cuentas y el dibujo (lo que falte es la tarjeta gráfica) y lo que se leyó del disco; `SHADER@` es uno que se ha compilado con la canción en marcha. Para medirlos bien, `-beta-skill 1 -beta-speed 1` y nada más abierto |
| `-beta-start "<mundos>;<interruptores>;<empezar_en>;<EXP>"` | Con una partida nueva: empieza más allá, con esos mundos hechos (los números de `partida.txt`), sus llaves y algo más de la mitad de sus misiones. Para repartir el juego entre varios a la vez. | solo debug | En su archivo |

Códigos de salida: 0, fin de turno; 3, atascado; 4, no le queda nada; 5, da vueltas. Para tener varias debug abiertas a la vez hay que compilar con `-Dsin_depurador`: el depurador de hxcpp ocupa un puerto y la
segunda se queda colgada.

## Vídeos del juego (`tools/video/`, 25/12/2026)

Graban la ventana con PrintWindow a 30 fotogramas por segundo, sin tocar teclado ni ratón y sin que el juego suene. El sonido se monta después con lo que
apunta `-recsound`, y una franja debajo del juego lleva los rótulos. Los vídeos que lleva dentro el juego (mp4) salen sin sonido.

- `python tools/video/hacer.py <guion.json> <carpeta de trabajo> <carpeta de salida> [vídeo ...] [--solo clip,clip] [--sin-grabar]`, con el ffmpeg en `FNF_FFMPEG`.
- El guion: por cada vídeo, su título y sus clips (`id`, `args`, `desde`, `segundos` y `rotulos`). Los del 25/12, en `.claude/videos/guion.py` (local).
- No grabar el evento `ray` en ventana con otra herramienta: mueve la ventana de verdad y se vería el escritorio. Aquí solo se graba el interior de la ventana.
- **Una partida entera (26/12/2026)**: lo que graba `-beta-film` se monta con `python tools/video/partida.py trozos <carpeta> <trozos> "<título>" [--borrar]` (cada toma, a su mp4; se puede
  repetir mientras juega) y `python tools/video/partida.py unir <trozos> <salida.mp4> [toma-toma ...]`. Los rangos van en el orden en que se piden. Lo que pasa fuera del juego, con un cartel.
- **Sin ventana (26/12/2026)**: `-platform-record <carpeta> <segundos>` graba desde dentro los niveles de plataformas, las canciones (en `horas.txt`, junto a cada fotograma, el ms de la canción) y también el mapa (`-overworld <mundo> -event <id> -recsound <archivo> ...`), a unos 28 fotogramas por segundo. Ejemplo, con dos versiones de un evento en un solo vídeo: `.claude/videos/incendio.py` (local). Es lo que hay que usar: ninguna ventana en su pantalla.
- **Cualquier pantalla (27/12/2026)**: `-film <carpeta> <desde> <segundos>` graba desde dentro lo que haya (menús, danmaku, mapa, canciones), contando desde que se abre el juego. En `horas.txt`, junto a
  cada fotograma, su hora, el ms de la canción y la pantalla. Con eso, `tools/video/revision.py` hace **un solo vídeo de repaso** con todo lo corregido: `grabar` las tomas, `lamina` para elegir los cortes y
  `montar`, con un número por corrección para que él diga cuál está mal. Los cortes van en segundos de la toma o, con `cancion`, de la canción; los fotogramas se guardan sin comprimir y pasan a JPG al acabar (unos 200 MB por segundo mientras tanto). El guion del 27/12, en `.claude/videos/revision/` (local).
