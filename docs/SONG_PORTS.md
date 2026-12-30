# Canciones portadas de otros mods

Las canciones del mundo 1 vienen de mods hechos con otros motores. Se traen **dentro del juego**
(carpetas `assets/`, nunca `mods/`) y se compilan con todo lo demás.

## Cómo se trae una canción

Cada canción (o cada mod, si comparten piezas) tiene su script de importación en `tools/ports/`.
Copia los archivos del mod original con nombres propios de la canción y ajusta las referencias en el
chart y los scripts. Se puede volver a ejecutar cuando se quiera (por ejemplo, si el mod original se
actualiza):

```
python tools/ports/yararara.py [carpeta del mod]
python tools/ports/ochame_kinou.py [carpeta del mod]            (Ochame Kinou; necesita Pillow)
python tools/ports/mario_madness.py [carpeta assets del mod]   (Last Course, Bad Day y Golden Land; necesita Pillow)
python tools/ports/sonic_exe.py [carpeta sanic] [--only=<canción>]   (chaos, endless-us, endless-jp...; necesita Pillow)
python tools/ports/world_of_chaos.py [carpeta clubpe]          (World of Chaos; necesita Pillow)
python tools/ports/hakurei.py [carpeta hakurei]               (Hakurei II; necesita Pillow y numpy)
python tools/ports/gorefield.py [carpeta del mod] [--only=...]  (Ultra Field, Mondaylovania, Cataclysm; Pillow)
python tools/ports/dustin.py [carpeta del mod] [--only=...]     (Thermal Shock, Cornered, Perseverance, Broken Reality)
python tools/ports/prey.py [carpeta sanic] [--debug-floors=<carpeta>]   (Prey; usa sonic_exe.py)
  comunes: tools/ports/codename.py (charts y personajes de Codename, cantantes extra, audio y vídeo)
           tools/ports/texture_fit.py (reduce atlas solo hasta la resolución a la que se ven)
```

Después, `python tools/check_sounds.py`: un .ogg mal cortado del mod cierra el juego al cargarlo (`docs/specs/engine-changes.md`, «Trampas conocidas»).

Si el mod tenía la lógica de la canción en su código (no en scripts), se reescribe en Haxe como una
clase de escenario en `source/states/stages/` registrada en el `switch (curStage)` de `PlayState`.

## Al empezar: rótulo de la canción (sin cuenta atrás)

Ninguna canción tiene ya la cuenta atrás "3, 2, 1, go": ni se ve ni suena. Se conserva su tiempo (los
5 pulsos de entrada y los avisos `onCountdownTick` a escenarios y scripts) y en su lugar sale un
**rótulo con el nombre de la canción** (`source/objects/SongCard.hx`), con el estilo de cada una en
`data/<canción>/songcard.json`: `title`, `subtitle`, `style` (`banner`: franja desde la izquierda;
`circle`: círculo dibujado desde la derecha y título desde la izquierda; `panel`: tarjeta redondeada
que baja desde arriba; `slide`: las pantallas de inicio de Vs Sonic.exe con imágenes a pantalla
completa, `circleImage` por la derecha y `textImage` por la izquierda, con `background` opcional),
`font`, `color`, `accent`, `textColor`, `subtitleColor`, `titleSize`, `delay`, `hold` y `at` (segundo
de canción en que sale). Sin ese archivo sale `jukebox` (desde el 19/12/2026, petición del usuario; antes, la franja): la barra con la nota
musical de FNF 2024 Copy-Paste (`INTRO.lua`), con «mod - canción», que entra por la derecha al empezar la música y se va a los 3 s; con un
título largo la barra se alarga. El mod sale del grupo de la canción en `data/freeplay.json`. Va en
una cámara propia creada al aparecer, por encima de todo, también de un vídeo que ya esté sonando.
Un escenario también puede crear el rótulo por su cuenta (`new objects.SongCard(...)`) en otro
momento: así lo hace chaos.

| Canción | Rótulo |
|---|---|
| yararara | franja roja de Kasane Teto, en el segundo 1 (sobre el vídeo de entrada) |
| chaos | pantalla de inicio como la de endless pero en amarillo (`slide`, fondo negro), antes de la intro y solo la primera vez: la crea `FleetwayStage`, y la intro de la estatua empieza al fundirse. Las imágenes (`chaos/StartScreen/`) las hace `tools/ports/sonic_exe.py`: el círculo de endless con el tono girado al oro y CHAOS ACT 1 con letras de otras pantallas del mod (C y S de CYCLES, H y A de HAZE, O de TOO SLOW) en el sitio del título de HEDGE |
| las de Bikini Horrors | el de siempre desde el 27/12/2026 (él); antes, uno propio cada una |
| world-of-chaos | tarjeta rosa de Doki Doki con `doki.ttf` |
| tutorial (y los niveles de prueba) | franja oscura con raya rosa |
| last-course, bad-day, golden-land, endless-us, endless-jp | ninguno: ya traen el suyo (evento "Show Song" y pantalla de inicio); sus escenarios ponen `PlayState.songCard = false` |

Reglas que siguen todas:

| Qué | Dónde | Por qué |
|---|---|---|
| Créditos | `docs/CREDITS.md` | Canción, mod, personas y piezas que se usan, para unos créditos |
| Chart | `assets/base_game/shared/data/<canción>/<canción>-hard.json` | El juego solo tiene la dificultad Hard |
| Scripts de la canción **y sus eventos propios** | `assets/base_game/shared/data/<canción>/*.lua` | En `custom_events/` serían globales: dos canciones con un evento del mismo nombre ("Flash", "Set Cam Zoom"...) se pisarían |
| Personajes | `assets/base_game/shared/characters/<canción>-*.json` + `images/characters/<canción>/` | Nombres únicos: nada de "1", "BF-GF"... |
| Escenario | `assets/base_game/shared/stages/<escenario>.json` (+ `.lua`) e `images/<canción>/` | |
| Audio | `assets/base_game/songs/<canción>/` (`Inst.ogg`, `Voices-Player.ogg`, `Voices-Opponent.ogg`) | |
| Sonidos, música, shaders, vídeos | `sounds/<canción>/`, `music/<canción>/`, `shaders/<canción>-*.frag`, `assets/videos/<canción>/` | Nombres únicos |
| Piezas comunes de un mod | `images/<mod>/`, `music/<mod>/` (p. ej. `mario_madness/`) | Las comparten varias canciones del mismo mod |
| Fuentes | `assets/fonts/` | Son globales: nombres que no choquen |
| Semana | `assets/base_game/shared/weeks/world1.json`; las que aún no están en un mundo, `fp_<mod>.json` | Una semana por mundo (o por mod, si solo está en Freeplay); sale en Freeplay, no en el modo historia |
| Listas | `weekList.txt`, `stageList.txt`, `characterList.txt` (en `assets/shared/`) | Las añade el script |

## Menú de pausa propio

Si el mod de una canción traía su pausa, el escenario la pone con `PlayState.pauseMenuFactory`
(`play.pauseMenuFactory = function() return new MiPausa();`); si no, sale la de Psych. Las tres comparten
con la de Psych lo que hacen sus opciones: `PauseSubState.restartSong()`, `openOptions()` y `exitToMenu()`
(al mapa si se vino de él). Lo que ve el jugador va en inglés.

| Pausa | Canciones | Origen |
|---|---|---|
| `substates/WoCPauseSubState.hx` | World of Chaos (`ClubStage`) | `data/scripts/Pausemenu.hx` del mod |
| `substates/MarioPauseSubState.hx` | Last Course, Bad Day, Golden Land (`MarioStage`) | `source/PauseSubState.hx` del repo de Mario's Madness: panel con estática de TV (`shaders/TVStaticShader.hx`), botones de Mario, modo, canción, autor, créditos y descripción (`data/<canción>/desc.txt`), música breakfast 1-3. Sin "Options", como el mod; "Botplay" (su botón *Call Luigi*) solo fuera del mapa. Piezas: `mario_madness.py --pause` |
| `substates/SonicPauseSubState.hx` | chaos, endless-us, endless-jp (`SonicStage`; en endless-jp, mientras sale el anuncio, el Sonic de la tele `endless-jp-2`: suposición, la pausa del mod va compilada) | Va compilada en el exe del mod: rehecha con sus imágenes (pixel art x3, panel en sierra por la derecha, PAUSE, CONTINUE/RESTART/OPTIONS/EXIT, raya bajo la elegida y el Sonic en miniatura de la canción). Piezas: `sonic_exe.py --pause` |

yararara no tiene pausa propia (su mod no traía ninguna). Capturas: `run_songtest.ps1 -Song <canción> -Pause 30`.

## Probar una canción

- **`play-song.bat <canción>`** (o `tests\test-<canción>.bat`): abre el juego directamente en la
  canción, con tus opciones. Al acabar vas a Freeplay.
- **Prueba automática** (build debug): `powershell -File tools/run_songtest.ps1 -Song <canción>
  -WinShots "3,27,45"`. Juega la canción entera en botplay, sin teclas simuladas, y captura la
  ventana real en esos segundos de canción. Al final muestra el resultado (fallos, vida, rendimiento)
  y los errores que hayan dado los scripts. Por debajo usa
  `FNF2026Playground.exe -song <canción> -test [-shots ...] [-winshots ...] [-noshaders]`.
  - `-shots`: el juego guarda sus propias capturas en `song_shots/`. Ese método no dibuja vídeos
    ni cámaras con filtro de shader (salen en negro) e ignora la transparencia de los sprites con
    shader (el chispazo de nota precargado sale arriba a la izquierda): para ver el escenario, añade
    `-noshaders`.
  - `-winshots`: captura la ventana real (PrintWindow), con vídeos y shaders. Necesita la pantalla
    encendida.
  - `-WallShots "1.5,2,3"`: captura la ventana en esos segundos de reloj desde que arranca el juego,
    para lo que pasa antes de que empiece la canción (como la intro de chaos).
  - Game over: `-Die 40` deja la vida a 0 en el segundo 40 de canción (`-Die:'-0.5'`, en plena
    cuenta atrás), `-DeathShots "0.5,3,8"`
    captura la ventana en esos segundos desde que se abre el game over y `-DeathConfirm 10` pulsa
    "reintentar" a los 10 s (si ese game over ya lo deja).
  - `-Hit "Bad Poison"`: el bot también pulsa las notas de esos tipos (normalmente deja pasar las
    que no hay que tocar), para ver qué pasa al tocarlas.
  - `-Skip "emerald"`: el bot deja pasar las notas de esos tipos (p. ej. chaos sin esmeraldas).
  - `-Pause 30`: abre el menu de pausa en el segundo 30, captura la ventana y acaba.
  - Las capturas de ventana salen vacías si la ventana del juego está minimizada.

## Iconos y colores de la barra de vida (26/12/2026, pedido por el usuario)

- **Icono de BF**: los jugables que llevaban el icono de siempre usan el de BF de Mario's Madness (`images/icons/icon-bf-mm.png`, `healthicon` «bf-mm»; 48
  personajes). El «bf» de siempre no se ha tocado. Se quedan con «bf» los de **Akage** (su barra dibuja un icono animado propio) y los de **Fatality** (su
  barra tiene el suyo). `bf-pixel` se queda en las canciones pixel. Pibby trae un BF propio para todo su mod (`icon-bf`), que nunca se importó. El de Sonic.exe es
  `you-cant-run-bf`: Hellbent y Godspeed, que llevaban «bf-mm», lo usan desde el 30/12/2026, como en el mod.
- **Sin colores de serie**: ningún personaje se queda con el rojo, el verde (102,255,51) o el gris de Psych salvo que su icono sea de ese color (Fatality,
  Paranoia, Papyrus, Kris). Cada barra lleva el color dominante de su icono; a mano donde quedaba mal (Whitty, más claro que su azul marino; Vamp, el
  blanco de su pelo; Yararara, el carmesí; Mark, sin icono propio, su piel) y donde los dos lados salían iguales (Paracetamol, Pop-a-Corn, Miles de Likes,
  Let There Be Light; en Perfect Math, Cirno con el azul de su vestido; en Godrays, Sol en claro y el BF de Entity en azul más oscuro). En Launch Sequence,
  sin rival a la vista, su lado va casi negro.
- **El dibujo de `icon-bf-mm.png`, 15 px más abajo que en el mod** (él, 26/12/2026): su centro cae a la altura de la barra, como en los demás iconos (el de los otros 214 está de media en el píxel 73 de 150; el suyo, en el 59).
- Las barras que son dibujo del mod no se tocan. **Volver a ejecutar un port devuelve los colores e iconos de antes**: habría que repetir esto.

## De qué dificultad es cada chart (comprobado el 26/12/2026)

La regla suya: de cada mod, **el chart de hard**. Comparados todos con el original, nota por nota: ninguno es easy ni normal. Los que solo traen uno llevan ese, y los de Vocaloid traen las tres dificultades iguales.
- **Lo-Fight Erect y Overhead Erect** van en «nightmare» desde el 26/12/2026 (él); antes iban en «erect», la más baja de las dos que trae el mod. Pasan de 652 a 698 notas del jugador y de 964 a 1.092, y la velocidad, de 2,4 a 2,6 y de 2,9 a 3,2.
  Los eventos y la cámara son los mismos, y las nueve bombas de Overhead Erect siguen cayendo donde no hay notas.
- **Casanova** tiene además una «alt», y **Ballistic** un «hard-stairs» (las mismas notas en escalera, solo si es favorita): son variantes, no dificultades.
- Lo-Fight, Overhead y Ballistic son idénticos al hard de X-PANSION en notas, notas largas, velocidad y audio. X-PANSION es un remake y sus charts son más suaves: él mismo le pone un 3 a Lo-Fight.

## Las otras poses de BF (26/12/2026, pedido por el usuario)

El BF de Mario's Madness trae otras cuatro poses para cantar (COOLLEFT, COOLDOWN, COOLUP y COOLRIGHT). **De vez en cuando canta una frase entera con ellas**: `backend/AltPhrases.hx`, y `data/alt_phrases.json` dice en
qué canciones y cada cuántas frases (de tres en tres; en Lo-Fight y su Erect, de cuatro en cuatro).

- **Catorce canciones**: Ochame Kinou (30/12/2026), Flowering Night, Lunadial, Night of Nights, Scarlet, Parasite, Shotgun Shell, Ballistic, Casanova, Lo-Fight, Lo-Fight Erect, Overhead, Vamp y Violent. **Overhead Erect** ya las llevaba en su chart y no cambia. El BF de Vs Sonic.exe también trae las suyas (`-alt`): Yourself, Too Slow y otras las llevan en el chart, y Fate, por esta tabla (27/12/2026).
- **Al coger un chart nuevo, ponerlas también si el BF las tiene** (él, 26/12/2026): basta con la línea de `alt_phrases.json`, que las frases salen del chart.
- Una frase acaba en un silencio de 6 pasos, o a los 64. **Salen siempre en el mismo sitio** (del chart, no del azar).
- **Solo cambia el dibujo**: ni notas, ni puntos, ni fallos (no hay poses «alt» de fallo: falla como siempre). Si una nota ya pide otra pose, manda la suya; si el personaje no tiene esas poses, canta como siempre.
- La cámara de las canciones de Touhou miraba el nombre de la pose: ahora también conoce estas (`TouhouStage.updateCamera`).
- Fuera: Swing's Hell Tequilla (lleva a ese BF, pero no se le ve), los tutoriales y los personajes que solo llevan su icono, porque su hoja es otra.

## Arreglos de sus pruebas de W2, W3 y W1X (27/12/2026)

- **Bikini Horrors (las once)**: antes de la canción sale la **presentación de episodio del mod**, con su dibujo, su música, los créditos y las burbujas (`EpisodeIntro`, `data/bikini_cards.json`, `tools/ports/bikini_intros.py`). Se salta manteniendo ESPACIO o ENTER. Sale
  cada vez que se entra, no al reintentar; con `-song`, solo si se añade `-scene`. Los rótulos propios (`songcard.json`) ya no están: sale el de siempre.
- **Doki Doki (las cuatro mixes)**: game over con la papelera de DDLC del propio mod (`gameover-generic`; aquí `ddto-doki-dead`), centrado. En el mod, el BF que no es de píxel muere con el esqueleto normal y la papelera es solo para quien no tiene el suyo: ponerla es
  elección mía, a revisar por él.
- **El esqueleto de siempre**, centrado y al mismo tamaño en todas las canciones que lo usan (`GameOverSubstate.DEFAULT_ZOOM`). Su Vecindad no tiene game over propio en el mod.
- **Cutie Mew Mew Magic**: las notas largas se colocan entre su principio y su final de verdad, también cuando la canción pone el downscroll (`MewMods.straighten`). El mod no le da game over a esta canción (solo unas voces a Mew 4 Mew): lleva el de Cat Patella, como pidió.
- **Glitcher 2026 Ver.**: al cambiar de color se carga otro BF y se quedaba sin la luz del escenario; ahora la lleva (`HexStage.createPost`).
- **Machine Love**, diez captchas. **Birdbrain**, los pájaros por encima de las flechas. **Retry Now**, las notas escondidas asoman 0,38 s antes y se ven enteras a los 0,26 s.
- **Overhead y su Erect**: la bomba se esquiva con la pose de BF (no salta) y no vuelve a Whitty; aviso y sonido de Last Course; si da, −65 % (las dos primeras, que enseñan, no matan); fuera la farola y, en su sitio, barras negras arriba y abajo. Mientras cae, la cámara se
  acerca a BF (`SpaceAttacks.peek`, mío). **Ballistic**, igual desde el 30/12/2026 (él): antes se devolvían, quitaban un 12 % y acortaban la mecha un 18 %; la mecha se queda, solo con los fallos y las rachas.

## yararara (mundo 1, primer nivel)

Origen: `teto1/mods/YARARARA` (motor Qsych, basado en Psych 1.0.4). El chart y los scripts ya eran
de Psych 1.0, así que funcionan tal cual; solo cambian nombres y rutas.

- Personajes: `yararara-bf-gf` y `yararara-teto-miku` (el dúo estático del principio),
  `yararara-bf`, `yararara-bf2`, `yararara-teto`, `yararara-teto2` y `yararara-gf` (GF invisible,
  sirve de punto de cámara en el modo golpes).
- Escenario `yararara` (`stages/yararara.lua`): panel del principio, puente rojo desde el paso 224 y,
  en el "HITTING Mode", el escenario partido en dos carriles con zombis que llegan por los dos lados.
- Vídeos `yararara/1` (entrada, a pantalla completa), `yararara/2` y `yararara/3` (bajo las flechas).
  El de entrada (11,54 s) tiene que acabar cuando Teto empieza a cantar (11,52 s). En el mod lo lanzaba un
  evento en el segundo 0, pero abrir un vídeo 1080p tarda unos 2 s y se veía con Teto ya cantando.
  `intro-sync.hx` (script propio que escribe `yararara.py`, que además quita ese evento del chart) lo abre
  antes de la canción, tapado de negro y sin cuenta atrás, y arranca la canción cuando el vídeo ya avanza:
  acaba unos 0,4 s antes de que cante Teto.
- Shader `yararara-chrom` (aberración cromática en la cámara del juego).

Diferencias con el mod, todas a propósito:
- **Zombis**: el mod cargaba 15 texturas de 4096x4096 que eran solo 3 imágenes distintas; ahora son 3
  compartidas (de ~1 GB de textura a ~200 MB). Además, los huecos 3, 6, 7 y 8 pedían
  `zombies-N`, pero el archivo se llamaba `zombeis-N` (errata) y en el mod no cargaban: aquí salen.
- `chrom.lua` ya no da error con los shaders desactivados en las opciones.
- Se mantiene a propósito lo que hace el mod: el evento "Zoom Camera" siempre hace el zoom de golpe
  (su condición en Lua es siempre verdadera) y las barras de cine piden una imagen `empty` que no
  existe (aviso en consola, sin efecto).

## Last Course y Bad Day (Mario's Madness V2)

Origen: carpeta `mamami` (Mario's Madness V2, motor Psych 0.4.2 muy modificado). Casi toda la lógica
de sus canciones estaba escrita en su `PlayState.hx` (código fuente en
https://github.com/Dewott2501/Mario-Madness), así que aquí está reescrita en Haxe:

| Archivo | Qué hace |
|---|---|
| `source/states/stages/MarioStage.hx` | Lo común del mod: cámara con puntos fijos por lado y su zoom (más un empujón hacia cada flecha), la cámara `camEst` entre el juego y el HUD, el HUD (fuente `mario2`, tiempo en rojo o verde con botplay, marco `healthBarNEW`, bote de iconos), el rótulo con título y autor, y los eventos `Triggers Universal`, `Show Song`, `Set Cam Zoom`, `Set Cam Pos`, `Camera Zoom Chain` y `Ocultar HUD`. |
| `source/states/stages/TurmoilSweep.hx` | Last Course (escenario `turmoilsweep`). Las notas largas curan por trozos (`sustainsHeal`, 25/12/2026), como las del rival quitan. |
| `source/states/stages/SuperBad.hx` | Bad Day (escenario `superbad`). |
| `source/shaders/RippleShader.hx` | La distorsión del veneno de Bad Day (copia del mod). |
| `source/substates/GameOverCustom.hx` | Base para game over propios de un escenario (`GameOverSubstate.custom`). |

Las dos usan las flechas, chispazos y calificaciones de Mario's Madness
(`images/mario_madness/` y `"stageUI": "mario_madness"` → `images/mario_madnessUI/`).

**Mario's Madness: cómo se juega** (29/12/2026, `MarioStage.setupFeel` y `setupRatings`; vale para las diez menos Mario Sing, que lleva en `SomariStage` su propio letrero):

| | En el mod | Antes aquí | Ahora |
|---|---|---|---|
| Vida por acierto | 0,023 de 2 | igual en las que lo tenían a mano; 0,02 en Paranoia, Dictator y Demise | la del mod en todas |
| Vida por fallo | 0,0475 | 0,1 en Paranoia, Dictator y Demise | la del mod en todas |
| Notas largas | cada trozo cura y quita como una nota; al soltarla se recupera | al soltarla se perdía entera | como en el mod. `pieceShare` ajusta el valor, porque el mod parte la larga en un trozo por paso y uno más |
| Ventanas | sick 41,7, good 83,3, bad 125 y shit 166,7 ms (el 25, 50 y 75 % de diez fotogramas) | las de Psych (45, 90, 135 y 166,7) | las del mod, por lo que alargue el Moon Dial |
| Letrero y números | sprites del escenario: se mueven y crecen con la cámara y quedan por debajo del HUD | en el HUD, quietos | en el escenario. Los números, solo con 10 o más de combo, o con 0 |
| Marcador | `Score: X      Misses: Y      Rating: S+ (99%)`, con las notas de `ratingStuff` | el de Psych | el del mod (`modScoreText`, `modGrade`) |

Lo que no se ha copiado: en el mod fallar no rompe el combo. Aquí sí, por las misiones y las estrellas.

**Sus game over** (29/12/2026, `MarioGameOver`), frente a su `GameOverSubstate.hx` y a los vídeos `ph1xy6aSZtM` y `5RfjXX3Ox_E`: la cámara no sigue a BF hasta el fotograma 12 de la caída (`followFrame`; Last Course, desde el principio), al reintentar son 0,7 s de
espera y 1,3 de fundido (Bad Day, 1,4 y 2,6), en Dictator la cámara va a 1/60 por fotograma, y en Demise, Abandoned y Unbeatable la pantalla de muerte conserva el filtro de tele de la canción (`PlayState` quita los de la cámara al morir; se vuelven a poner).

**Tecla de esquivar**: nueva acción `dodge` en Opciones > Controles (ESPACIO por defecto; en mando,
los gatillos L/R). La usan Last Course y la usará chaos.

**Last Course** (`last-course-bf` goomba contra `last-course-turmoil`):
- Sin cuenta atrás ni HUD al principio: fundido desde negro y el HUD aparece en el paso 128.
- 18 ataques de lengua (pasos 384, 448, 512, 576, 672, 768, 784, 800, 880, 960, 1024, 1152, 1312,
  1376, 1440, 1504, 1568 y 1764): tres avisos con sonido y, al tercer pulso, el golpe. Se esquiva con
  la tecla de esquivar (0,4 s de protección y 1 s de espera entre esquives); si pilla, quita 1.2 de
  vida. Con botplay esquiva solo.
- Cada nota de Turmoil quita 0.015 de vida mientras quede al menos 0.4.
- Game over propio: BF cae, se desvanece y reaparece en 7 s; hasta entonces no se puede reintentar.

**Bad Day** (`bad-day-bf` contra `bad-day-mario`, GF `bad-day-gf`):
- Mario entra de un salto con todo a oscuras; el HUD aparece en el paso 140.
- 32 caparazones que quitan 0.25 de vida (0.1 con botplay): no se pueden evitar, como en el mod.
- Setas venenosas que anuncian 64 notas "Bad Poison": no hay que tocarlas; tocarlas cuenta como
  fallo y sube una viñeta morada que distorsiona la pantalla (RippleShader; sin él si los shaders
  están desactivados o con calidad baja).
- Un Mario pixel salta a las flechas y las hunde de un pisotón cada una (pasos 560 a 572; con
  downscroll las sube); se quedan así el resto de la canción. Luego tira la barra de vida, que no
  vuelve hasta el "YAHOO" del paso 1312. Con downscroll la coreografía es otra, como en el mod.
- Game over propio: Mario azul pisotea a BF tres veces, dice una frase (6 posibles) y se va.
- **Propio (no es del mod):** cuando el Mario pixel rompe la barra de vida (disparador 14, a los 62,4 s),
  de ella salta una llave (la dorada de la tienda de Gaster de Friday Night Dustin') que cae al pie del
  jarrón de la cómoda, detrás de los personajes. Con un clic encima se recoge (susurro de Gaster) y, si
  se acaba la canción, se gana `world1_key`, que abre el camino a la tienda de Gaster del
  mundo 1 (`SuperBad.spawnKey` / `updateKey`, `OverworldState.songKeys`, que `PlayState.endSong` guarda).
  Al recogerla suena `gaster_shop/key_get`. Una vez ganada (la llave no se gasta) ya no
  vuelve a salir.

Diferencias con el mod, todas a propósito:
- Los desvanecimientos que el mod hacía restando alpha en cada fotograma se calculan por tiempo
  (a 60 FPS, como en el mod), para que no vayan más rápido a 144 FPS.
- La distorsión de Bad Day solo se activa mientras hay veneno (con veneno 0 no movía nada, pero
  costaba lo mismo).
- El rótulo no cambia el título de la ventana del juego.
- El icono de Mario cuando va perdiendo: el mod movía su offset de un lado a otro, pero como
  recolocaba los iconos en cada fotograma no se veía. Aquí tampoco (antes se veía y quedaba encima
  del de BF).
- El último lengüetazo de Last Course llega 0,4 s después de que acabe la música: si la canción ya
  terminó, no quita vida (BF podía morir de camino al mapa).
- Se mantiene a propósito: el evento "Camera Zoom Chain" ignora los valores de zoom que trae (el mod
  siempre usaba 0.015 / 0.03), y "Set Cam Pos" sin valores no hace nada.

## chaos y endless-us (Vs Sonic.exe)

Origen: carpeta `sanic` (`Vs Sonic.exe`, un Psych 1.0.4 modificado y compilado). Charts, personajes,
escenarios y scripts van **dentro del exe** como recursos de Haxe; `tools/ports/sonic_exe.py` los
saca de ahí (con el manifiesto `manifest/default.json`) y pasa las imágenes `.webp` a `.png`,
devolviendo el margen a las que el mod había recortado (`image_trims.json`). La fuente `SonicCD.ttf`
se copia de `sanic/assets/fonts/`.

**Personajes de atlas de Animate** (Fleetway, el BF de chaos, Majin y el BF muerto de endless): el
mod los dibuja con flixel-animate, que coloca cada animación respecto al recuadro de todo el timeline
de su símbolo (y escala desde el centro del recuadro del timeline principal); nuestro flxanimate los
dibuja en las coordenadas del símbolo y escala desde (0, 0). Por eso `sonic_exe.py` calcula ese
recuadro como flixel-animate (`AnimateBounds`: todos los fotogramas, sin capas ocultas ni máscaras y
con el margen de los filtros) y guarda en el JSON `offset del mod + esquina del recuadro × escala −
centro principal × (1 − escala)`. Sin eso los personajes salían desplazados y cada animación en un
sitio distinto. Además, `Character` pide el símbolo con su nombre exacto (flxanimate buscaba por
prefijo: la intro de Fleetway, símbolo `1`, podía coger `1idle`). La estatua de Sonic de la intro de
chaos es otro atlas: `FleetwayStage` le suma al offset la esquina del recuadro de `intro` × escala.


Lo que hacía el motor del mod, y sus scripts globales, está en Haxe:

| Archivo | Qué hace |
|---|---|
| `source/states/stages/SonicStage.hx` | Lo común: cámara por puntos (`data/<canción>/cameraSettings.json`: punto de cada lado, punto medio con el evento `cameracenter` y cuánto se asoma hacia cada flecha), eventos `Tween Camera Zoom`, `Tweening Camera`, `Set Character Offset` y `Change Health Damage`, y el daño por nota del rival (HealthStuff.lua). |
| `source/states/stages/objects/SonicHUD.hx` | La barra de vida del mod (customHealthBar.lua): marco de la canción, iconos que botan, "Score \| Misses" y, con botplay, "SUNKY IS PLAYING" en arcoíris. Medidas de `data/<canción>/healthProps.json`. |
| `source/states/stages/objects/SonicRatings.hx` | El letrero (Sick!!, Good!...) y el combo entre las dos filas de flechas, con los dibujos del mod; en las partes pixeladas, los suyos. También quita la barra de tiempo y deja opacas las notas largas. Lo hace el motor del mod en **todas** sus canciones (28/12/2026, visto en vídeos de dieciséis). Las flechas del mod van 8 px más separadas; las nuestras, donde las pone Psych. |
| `source/states/stages/objects/SonicLyrics.hx` | Las letras karaoke (evento `Normal Lyrics`): frases de `data/<canción>/lyrics.json` en el idioma del juego. |
| `source/states/stages/objects/SonicSplashes.hx` | Sus splashes (noteSplashGlobal.lua): chispazo corto en cada "sick" y fundas en las notas largas (también las del rival). Sustituyen a los de Psych. |
| `source/states/stages/FleetwayStage.hx` | chaos (escenario `fleetw`) y su game over (`ChaosGameOver`). |
| `source/states/stages/MajinStage.hx` | endless-us (escenario `majin`), su pantalla de inicio y su game over (`MajinGameOver`). |

**chaos** (`chaos-bf` contra `chaos-fleetway`):
- Intro: Sonic clásico pensativo en la fuente, se asusta y cae dentro; la cámara mira al punto medio
  de `cameraSettings.json` (la fuente). Se repite cada vez que se empieza o se reintenta.
- Una ventanita con Fleetway (pasos 464-529 y 1600) y letras en pantalla. La ventanita es una cámara
  "por defecto" más, como en el mod: dentro se ve el escenario, no un fondo negro. Cerrada no se dibuja.
- 7 notas "emerald" opcionales: cada una vuela hacia BF y se enciende abajo, junto a la barra. Con las
  7, BF se vuelve Super y Fleetway cambia sus frases. **Es la salida secreta del nivel en el mapa**
  (modo de salida secreta "canción": `OverworldState.songSecret`).
- Láser ("Eat this!"): se esquiva con la tecla de esquivar en el último segundo; si pilla, BF muere. **Medido contra el mod el 30/12/2026** (su `chaosEvent.lua` y su vídeo): dos veces, a los 20,21 s y a los 126,32 s; el disparo llega 0,947 s después (tres pulsos),
  la cara grande de Fleetway solo sale la primera vez, un pulso después de la tecla, y se pone roja justo en el disparo. Aquí, igual, pero con tres arreglos: el disparo va con la posición de la canción y no con un temporizador, la imagen (39 MB de textura) se dibuja una vez al cargar, por si diera un tirón al salir,
  y **la tecla sale dos pulsos antes que en el mod** (0,63 s; se puede pulsar desde entonces).
- Game over: BF hecho ceniza y Fleetway dice una de sus 12 frases, con subtítulo; la música baja
  mientras habla. Reintentar: destello rojo.

**endless-us** (`endless-us-bf` contra `endless-us-majin`):
- Pantalla de inicio "ENDLESS ACT ∞" la primera vez; al reintentar no hay ni cuenta atrás.
- Sus shaders de cámara (aberración, brillo, blanco y negro, color) con los eventos `bloomFlash`,
  `chromFlash`, `bwFlash` y `colorFlash`; el resto (cuenta "3, 2, 1, Go" a mitad de canción, cambio
  de skin de notas, giros de flechas, modchart suave) sigue en sus Lua, que solo usan funciones de Psych.
- Game over: BF esqueleto rodeado de majins y una cuenta atrás de 10 s. Si llega a 0 sin reintentar,
  BF se convierte en Majin (destello azul, zoom y dos sonidos) y se vuelve al mapa.

Diferencias con el mod, todas a propósito:
- chaos sin las 7 esmeraldas se puede pasar (el mod mataba a BF en el láser después del pulso 252 y
  en el paso 1999) y Fleetway hace lo mismo que con ellas: sus frases con sus animaciones, letras y
  zoom, y el fundido a negro final. Solo se salta su "What?" (pasos 1034-1039: audio, animación y
  letra), que reacciona al Super BF. El mod, sin ellas, cambiaba "again" por "2again", callaba su voz
  en las demás frases (y como nada le devolvía el volumen, se quedaba muda hasta el final) y subía el
  daño por nota. Lo de BF sí depende de las esmeraldas: transformarse y sus animaciones de Super.
  Conseguirlas o no decide la salida del nivel.
- La intro de chaos se ve en cada intento (el mod solo la primera vez).
- En el mod, el game over de endless acababa cerrando la ventana del juego: ahora vuelve al mapa (o a
  Freeplay). Su Majin final sale centrado en pantalla (en el mod su sitio dependía de por dónde iba
  la cámara).
- La frase del game over de chaos suena una vez (el mod la cargaba en bucle).
- Las fundas de las notas largas reinician su tiempo al empezar otra nota larga (por un índice mal
  puesto en el script del mod, podían desaparecer al momento).
- No hay rótulo "BOTPLAY" de Psych en estas dos: el del mod es la puntuación en arcoíris.

## World of Chaos (ClubP Literature, Codename Engine)

Origen: carpeta `clubpe` (mod de Codename Engine). Es el castillo del mundo 1. `tools/ports/world_of_chaos.py`:

- **Chart**: Codename no tiene secciones; pasa a psych_v1 con secciones de 4 pulsos (el cambio a 154 BPM
  va al empezar la sección 26, 39 ms antes que en el mod). Las notas de Monika (rival) y Saori
  (jugadora) mantienen sus tiempos. Los 147 eventos de Codename (los del chart y los de `events.json`)
  se guardan como `WoC <nombre>` con sus parámetros en JSON; `Change Character` pasa al de Psych.
- **Personajes** (`woc-monica-faker`, `woc-monica`, `woc-big-monica`, `woc-saori`, `woc-saori-chibi`):
  del XML de Codename al JSON de Psych con sus cuentas: el x/y del XML es la posición (negado en la
  jugadora), los offsets de cada animación se multiplican por la escala, a la jugadora se le
  intercambian singLEFT y singRIGHT (y sus fallos, no las `-alt`: así lo hacía el Codename del mod;
  intercambiadas, las poses especiales de Saori salían al revés) y se compensa la doble inversión con
  la que Codename la dibuja.
  En `camera_position` va el punto de cámara de Codename (centro del primer fotograma, ±100/150, camx
  y camy del XML y del escenario), que usa el escenario.

Lógica en Haxe:

| Archivo | Qué hace |
|---|---|
| `source/states/stages/ClubStage.hx` | Escenario `club`: fondo en tres fases (pasos 446 y 1786), gotas, panel negro del principio y el final, cámara de Codename (sigue a quien diga `Camera Movement`, se asoma 15 px hacia la flecha y `Camera Position` la fija), zoom y "bops" cada N pulsos, balanceo de la cámara, barras de cine, flash y fundido, velocidad de las notas, animaciones `-alt` y `Play Animation` (LOCK: las notas no la cortan), shaders de color y distorsión, flechas de Saori a la izquierda y más pequeñas (las de Monika no se ven), flechas flotando desde el paso 1500, y la animación quieta mientras dura una nota larga (animFix.hx). |
| `source/states/stages/objects/DokiHUD.hx` | La barra "Doki" con los colores de cada personaje, los iconos sobre ella y los textos Score / Misses / Accuracy de Codename con la fuente `doki.ttf`. Sin barra de tiempo (Codename no tiene). |
| `source/substates/WoCPauseSubState.hx` | Su menú de pausa (seguir, reiniciar, opciones, controles y salir), con su música. Se pone con `PlayState.pauseMenuFactory`. |
| `WoCGameOver` (en `ClubStage.hx`) | Su game over: sin personaje muerto, Saori cayendo en bucle aparece en 9 s con su música; reintentar: sonido "reset" y destello rojo. |

Cuenta atrás y calificaciones del mod con `"stageUI": "woc"` (`images/wocUI/`); las calificaciones
salen en el mundo, como en Codename (nodo `ratings` del escenario).

Diferencias con el mod, todas a propósito:
- Dificultad 5 (él, 29/12/2026; antes, 2) y, desde el 30/12/2026, sin las flechas negras que llevaba en el mapa.
- Al acabar, la canción vuelve al mapa (o a Freeplay) como las demás; el mod iba al menú principal.
- "Salir" de la pausa y BACK en el game over también vuelven al mapa.
- En downscroll Codename volteaba toda la cámara del HUD; aquí solo se mueven la barra, los iconos y
  los textos arriba.

## Segunda tanda (solo Freeplay, 17/11/2026)

Canciones que de momento solo están en Freeplay, en una semana por mod oculta en el modo historia
(`fp_sonic_exe`, `fp_mario_madness`, ...). Irán a mundos más adelante.

### Endless JP (Vs Sonic.exe)

Origen: `sanic/contents/MAJIN` (el mismo mod que endless-us). `sonic_exe.py --only=endless-jp`.
- `endless-jp-bf` (BF japonés) contra `endless-jp-mazin`; flechas `endless-jp/noteSkins/NOTE_assetsJP`, splashes
  `noteSplashes-endless-jp`, marco de barra de endless-us.
- Escenario `mazin` (`MazinStage`, hereda de `MajinStage`): ciudad en capas con cuatro focos aditivos que se
  balancean; con `mazinEvents cfbg` la sala de las teles (`bg-2`) con el anuncio en bucle en la tele
  (`videos/endless-jp/commercial.mp4`), y con `cpbg` otra vez la ciudad. Empieza mirando al cielo y baja.
  `mazinEvents saturation` quita color; el `colorFlash` final funde a negro, tiñe a los dos de azul y quita el HUD.
  `SonicStage` ganó el evento `Flash` del mod.
- Siguen en Lua: `modchart.lua` (las flechas cambian de sentido y barren la pantalla en los pulsos 228-292 y
  356-484) y el evento `sign` (carteles Future/Past).
- **Carteles** (revisión del usuario, 16/12/2026: "past cuando dicen past y future cuando dicen future"): en el mod
  cada `sign` iba 2 pulsos antes del cambio de fondo y de la palabra cantada, así que el cartel llegaba al centro y se
  iba antes de oírla. `fix_endless_jp_signs` (en `sonic_exe.py`) los retrasa 2 pulsos (0,8 s: llegan al centro justo
  con la palabra) y cambia a "future" el de los 141,6 s (el mod ponía "past", pero se canta lo mismo que a los 91,2 s,
  que es "future", y le sigue `cfbg`, la sala del futuro). Quedan: 90,4 future, 116 past, 141,6 future y 167,2
  future (este último como el mod). Los cambios de escenario (`cfbg`/`cpbg`) son los del mod, sin tocar.
- **Final** (revisión: "majin ni bf pueden desaparecer como si nada"): a los 196,8 s desaparecían de golpe porque
  `FlxTween.color` partía de `singer.color`, que no lleva alfa (y el tween también pone el alfa). Ahora parte con
  el alfa del sprite, como `doTweenColor` del mod: los dos se quedan, se tiñen de azul y se funden a negro con la
  escena en 5 s. Comprobado con capturas de 194 a 202,5 s.
- Game over (`MazinGameOver`): sin BF; mosaico de BF y título japonés que laten a 97 BPM; "ojojojo"; reintentar =
  destello morado. Usa `endless-us-bf-dead`: necesita endless-us importada.
- Diferencias a propósito: el anuncio va en el hueco de la tele (en el mod, en (650, 150), quedaba tapado por
  `bg-2`); fundido a negro también sin shaders; `sign` sin avisos y borra su cartel; una sola música en el game
  over; el anuncio se para al volver a la ciudad.
- Probada con `run_songtest.ps1`: entera en botplay a 144 FPS sin errores, capturas de las dos salas, game over con
  reintentar y pausa.

### Golden Land (Mario's Madness V2)

`golden-land-bf` contra `golden-land-mario`, que pasa a `golden-land-mario-evil`; GF `golden-land-gf`. Escenario
`landstage` (`source/states/stages/LandStage.hx`, hereda de `MarioStage`):
- Escenario pixel de Game Boy (`"stageUI": "golden-land-pixel"`): flechas `pixelUI/golden-land/GB_NOTE_assets`. Las
  calificaciones y números (`images/golden-landUI/`) son de alta resolución: `LandStage.fixRatings` los deja al
  tamaño del mod (Psych 1.0 los agrandaría x5,1). Chispazos blancos generados por el script (en el mod las notas
  llevaban saturación -100), sin pixelar.
- Cámara del juego con estática de TV y pantalla curvada (`TVStaticShader` + `shaders/VCRBorderShader.hx`), también
  en el game over; sin ellos si los shaders están desactivados.
- Sin cuenta atrás: fundido desde negro de 1 s. HUD gris (también con botplay) con el marco `GBhealthBarNEW`
  (`MarioStage.healthFrameImage`).
- La barra de tiempo miente: dice que la canción dura 0:43 hasta el evento "Timebar Gimmick" (38,9 s), que en 3 s
  descubre la duración real.
- A los 44,9 s ("Triggers Golden Land" 0) Mario se vuelve .EXE: fondo malo, estática encima de todo y GF escondida
  bajo el suelo; sube temblando a los 68,4 s. Disparadores 5/6: HUD casi invisible y zoom antes del cambio;
  7/8: la cámara se acerca al Mario que se ríe (106,6 y 108 s).
- Evento "setProperty" (Lua del mod, aquí en Haxe): apaga y enciende la cámara del juego.
- Game over propio (`LandGameOver`): sin BF; la imagen de BF tirado bajo la luz aparece en 20 s mientras la cámara
  pasa de 0.8 a 1. Al reintentar suenan `GBconfirm` y la risa de Mario.
- Diferencias a propósito: en el game over la cámara se queda centrada (en el mod seguía a un BF invisible y la
  imagen se iba arriba a la izquierda) y la música empieza una vez; el chart empieza a 148 BPM (el del mod decía
  174 y lo corregía su sección 0, que Psych 1.0 no lee); `cutscene2.mp4` (solo modo historia) no se usa.
- Probada con `run_songtest.ps1`: entera en botplay a 144 FPS sin errores, las dos fases, game over con
  reintentar y pausa.

### Hakurei II (Amazing!Oneshots de OneQuart, Codename Engine)

Carpeta `hakurei`. `tools/ports/hakurei.py`, que usa `codename.py` y `texture_fit.py`: chart "lunatic" a psych_v1
(140 → 174 BPM justo al empezar la sección 90; eventos como `CNE <nombre>`), personajes con la escala 0.6 × 0.8 del
escenario, atlas reducidos hasta el tamaño al que se ven (texturas de ~945 MB a ~255 MB; las miniaturas voladoras,
que se dibujan a 0.1, de 256 MB a 4) con los offsets corregidos (`texture_fit.compensate_offset`), vídeo a 720p 60
(de 48 a 14 MB) y los dos sonidos que eran WAV con extensión .ogg pasados a OGG Vorbis. Semana `fp_hakurei`.
- `CodenameStage.hx`: base común de los mods de Codename (cámara y eventos copiados de `ClubStage` y generalizados:
  qué strumline es cada lado, bops por paso/pulso/compás, colocar u ocultar strumlines, shaders). La usan también
  Gorefield y Dustin'.
- `HakureiStage.hx`: marco Touhou (camGame de 800x700 en (200, 10)), fondo con los shaders de raymarching de cada
  fase, miniaturas voladoras, hadas y danmaku **solo de decorado** (como en el mod: las balas tapan notas pero no
  hacen daño; la colisión de verdad está en Pendientes), diálogos con retratos, tarjetas de hechizo (Lavatein,
  Kagome, Maze of Love, Four of a Kind con 4 clones), siluetas, vídeo (precargado en silencio) y `HakureiGameOver`.
  `objects/HakureiHUD.hx` (estrellas de vida y de bomba, puntuación), `substates/HakureiPauseSubState.hx`.
- Vida "Lunatic" (decisión del usuario): **5 estrellas** al empezar, como en el mod (él, 29/12/2026; del 16/12 al 30/12,
  7; `START_STARS`), cada fallo quita una (5 fallos = muerte) y, al perderla, suena el golpe de Touhou (`danmaku/death`, de
  Touhou 10) y hay **2 s de invulnerabilidad** (`INVULN_TIME`: las estrellas parpadean y los fallos y balas no quitan
  otra). Cartas (`CardLife`): la azul hace que tocar una `danmaku_NOTE` no quite nada y la café salva la última estrella
  una vez; la verde y la roja, por `healthGain`/`healthLoss`. Las notas
  normales no curan; `danmaku_NOTE` hay que evitarla (tocarla quita una estrella), `power_NOTE` da una. Una nota
  larga fallada cuenta una sola vez (el escenario cobra el daño: Psych con "Guitar Hero sustains" no lo hacía).
- **Bomba con ESPACIO** (acción `dodge`), 3 usos: ola blanca, borra las balas y durante 3 s no salen nuevas ni los fallos
  quitan vida (las estrellas laten). Desde el 30/12/2026 (él, 29/12):
  - Entra **como las tarjetas de Flandre**: el dibujo de Reimu, por la izquierda, y el nombre, `Spirit Sign "Fantasy Seal"`
    (`hakurei_bomb` en `game_lines.json`), en el marco y en el HUD.
  - Dura 3 s y, al acabar, **5 más hasta poder tirar otra** (`BOMB_TIME`, `BOMB_WAIT`): mientras, las estrellas verdes están apagadas.
  - **Deathbomb**: tirarla en los 0,3 s de después de perder una estrella la devuelve (`DEATHBOMB`), también la última.
  - Fuera el `[SPACE]`. Lo explica el cartel de antes de empezar, `HakureiNotice` (`docs/specs/mechanics-notices.md`).
- Diálogos: el retrato que no habla queda gris y al 0,6 de alfa (16/12/2026). `FlxTween.color` también pone en el sprite
  el alfa del color, y `sprite.color` no lleva alfa: con los dos tweens a la vez el retrato acababa opaco. Ahora el alfa va
  dentro de los colores (`HakureiStage.tintPortrait`, como el `doTweenColor` de Psych). El mismo fallo dejaba opacas las
  opciones no elegidas de la pausa de Bikini Horrors (`BikiniPauseSubState`), arreglado igual.
- Diferencias a propósito: "High Score" empieza en el récord guardado; con todo fallado Accuracy ya no marca 100 %;
  el botplay dice "SKILL ISSUE" (lo del `songs/botplay.hx` del mod); no se portan los menús del mod.
- Probada con `run_songtest.ps1`: entera en botplay a 144 FPS sin errores (capturas de cada fase, tarjetas y vídeo),
  bomba con `-Press "dodge@24,dodge@40"`, notas de poder (`-Hit "power_NOTE"`: suben las estrellas), danmaku
  (`-Hit "danmaku_NOTE"`: muere a los 23,6 s), pausa y game over con reintentar.

### Ultra Field y Mondaylovania (Gorefield)

Origen: `field/mods/gorefield` (Gorefield V2, Codename Engine 0.1.0). `tools/ports/gorefield.py` importa las canciones y las
piezas comunes del mod (`images/gorefield/`, `data/gorefield/icons.json` y `gameover.json`). Semana `fp_gorefield`. Lo que
hacían los scripts globales del mod está en Haxe:

| Archivo | Qué hace |
|---|---|
| `states/stages/GorefieldStage.hx` | Lo común (hereda de `CodenameStage`): la cámara se asoma 15 px hacia la flecha; zoom por lado con "Change Stage Zoom"; bops de "Camera Bop"; notas Blue (no tocar: −0,25 y sonido) y Orange (tocar con media ventana; si pasan, −0,25 sin contar fallo); flechas tintadas antes de esas notas; rótulo de imagen al empezar; eventos de Gorefield; botplay forzado; shaders sobre `FlxG.game`; game over `GorefieldGameOver` con cámara, zoom y sonido por personaje. |
| `objects/GorefieldHUD.hx` | Barra `healthbar_gray`, iconos animados (idle/losing) y Score / Misses / Accuracy de Codename. |
| `objects/GorefieldTrail.hx` | Estela (el FlxTrail con caché del mod). |
| `substates/GorefieldPauseSubState.hx` | Pausa con botones de imagen, Garfield y `Harbinger_Caps.otf`. |
| `UltraFieldStage.hx` | Las flechas y notas del rival en una cámara girada 90° por debajo de camGame (cruzan la pantalla hacia la derecha), glow, warp y aberración, viñeta tintada, zooms del modchart. Blue y Orange quitan el doble (−0,5: `specialDamageMult = 2`, revisión del usuario del 16/12/2026; Mondaylovania sigue con −0,25). |
| `MondaylovaniaStage.hx` | Bloom y aberración en todo el juego, estelas de colores, botplay forzado (pasos 1172–1200), piel de guitarra, la GF canta desde su strumline oculta (`ExtraSingers`), fundido a blanco. |

Diferencias a propósito: sin cuenta atrás, sin pantalla de carga ni el minijuego tras tres muertes; los aciertos del botplay
forzado no suman puntuación; las texturas solo se recortan (zoom hasta 1,75: no se pueden reducir sin perder calidad);
`end-cutscene.mp4` (solo historia) está en Pendientes. Probadas: enteras en botplay sin errores (Mondaylovania tiene algún
bajón corto: peor segundo 50 FPS), `-Hit "Blue Note"` y `-Skip "Orange Note"` matan, pausa y game over con reintentar.
Con el doble daño de Ultra Field (16/12/2026): `-Hit "Blue Note"` muere a los 36,2 s y `-Skip "Orange Note"` a los 34,1 s.

### Gorefield: cómo se juega, motor contra motor (29/12/2026)

Vale para las cuatro (Ultra Field, Mondaylovania, Cat Patella y Cataclysm). Escenarios, charts, eventos, cámara y personajes se han repasado guion a guion y ya coincidían; lo que él notaba distinto en
Ultra Field era el motor. El mod corre sobre **Codename Engine 0.1.0** (la versión va dentro de su exe), sin tocar sus reglas. Los números, en `GorefieldStage.RULES`; el código, en
`objects/CodenameFeel.hx`, compartido con Bikini Horrors. `-oldfeel` vuelve a lo de antes, para comparar.

| Qué | En el mod | Antes, aquí | Ahora |
|---|---|---|---|
| Hasta cuándo se puede tocar una nota | 125 ms antes, 250 después | 167 y 167 | Como el mod |
| Sick / Good / Bad (ms) | 50 / 187,5 / 225 | 45 / 90 / 135 | Como el mod |
| Precisión por nota | 1 / 0,75 / 0,45 / 0,25 | 1 / 0,67 / 0,34 / 0 | Como el mod |
| Vida por acierto y por fallo (de 0 a 2) | +0,023 / −0,0475 | +0,02 / −0,1 | Como el mod |
| Largas | Cada trozo cura; se sueltan y se vuelven a coger; sin la cabeza, el resto vale | Una sola nota: soltarla o fallar la cabeza la perdía entera | Como el mod (`looseHolds`), con un solo fallo por soltada |
| Notas contra la música cuando bajan los FPS | Siguen a la música | Se quedaban atrás | Siguen a la música (`musicClock`) |
| Vuelta al reposo | Solo en el pulso, y bailan en cada uno | En cuanto pasaba su tiempo, y cada dos pulsos | Como el mod (`CodenameFeel.beat`) |
| Flecha del rival encendida | Medio pulso | Un paso y cuarto | Como el mod |
| Carteles de acierto | «Lasagna!!», «Pooky», «Nermal» y «Jon», con COMBO y cifras, **en el mundo** (les afectan la cámara y los shaders) | Los de Psych, en el HUD | Como el mod (`objects/CodenameRatings.hx`; el sitio lo da cada escenario con `addRatings`) |
| Chispas | Las de fábrica del motor, a 0,6 de opacidad | Las de Psych | Como el mod (`gorefield/splashes/default`) |
| Filas de flechas | Centradas en 1/4 y 3/4 de la pantalla | 4 px a la izquierda | Como el mod |

Distinto a propósito: lo que él decidió (Blue y Orange de Ultra Field quitan el doble; la larga que se deja pasar entera no cuenta, y soltarla es un solo fallo), sin cuenta atrás, y nuestras mecánicas, cartas y objetos encima. El **paso fijo** de flixel
(cámara lenta si no se llega a los FPS puestos) está quitado, como en su mod, desde el 30/12/2026 (él): antes solo en las diez de Dustin' (28/12/2026).

**Vídeos con los que comparar** (YouTube, vídeo = canción + desfase): Ultra Field, `EqrUGBtUUr4` (+2,1); Mondaylovania, `TSkVNf6tYsY` (+2,4); Cat Patella, `xugZQPwHjvE` (+2,55); Cataclysm, `n1vfaio6ZjA` (+0,38).

### Friday Night Dustin': cómo se juega, motor contra motor (28/12/2026)

Él las notaba distintas al jugarlas. El mod corre sobre **Codename Engine 1.0.1** (la versión va dentro de su exe; leer siempre esa etiqueta y no `main`,
que ha cambiado) con sus guiones globales (`songs/*.hx`). Lo de aquí vale para las diez canciones de `DustinStage`; Swing's Hell Tequilla, que hereda de ella
pero es de otro mod, sigue como estaba (`modFeel`). Ordenado por lo que más se nota. «Antes» es nuestro juego hasta el 28/12/2026; `-dustinold` vuelve a ello en pruebas.

| Qué | En el mod | Antes, aquí | Ahora |
|---|---|---|---|
| Notas contra la música cuando bajan los FPS | Siguen a la música | Por detrás: 26-591 ms de media, hasta 989 (Broken Reality, 50-70 FPS) | Siguen a la música: −5 a +2 ms de media, 28 el peor (`musicClock`) |
| Vida por fallo (de 0 a 2) | −0,095 | −0,2 | −0,095 |
| Largas: soltar | Se vuelve a coger; cada trozo suelto quita 0,095 | Muerta entera, un fallo | Como el mod (`looseHolds`), con un solo fallo por soltada |
| Largas: vida mientras se aguantan | +0,01725 por trozo | Nada | Como el mod |
| Largas: fallar la cabeza | El resto se puede coger | Muerta | Como el mod |
| Hasta cuándo se puede tocar una nota | 87,5 ms antes, 175 después | 166,7 antes; se borraba a los 125 (Broken Reality) | Como el mod |
| Sick / Good / Bad (ms) | 35 / 70 / 87,5 | 45 / 90 / 135 | Como el mod |
| Precisión por nota | 1 / 0,75 / 0,45 / 0,25 | 1 / 0,67 / 0,34 / 0 | Como el mod |
| Vida por acierto | +0,01725 | +0,015 | Como el mod |
| Golpes de zoom por pulso | Solo si el zoom no pasa de 0,015 sobre el suyo | Hasta 1,35: 182 s de más en Broken Reality, 70 en Kinemorto, 36 en Perseverance, 34 en Heatwave | Como el mod |
| Vida que quitan las notas del rival (Broken Reality) | 0,12 s de bajada por nota y por trozo de larga; las largas se parten con el BPM **del principio** (120: trozos de 125 ms) aunque a los 16 s pase a 180 | Trozos de 83 ms: 3072 en vez de 2559. No dejaba de bajar en toda la fase, y en el mod para, por ejemplo, de 122 a 130 s (la barra se pone azul) | Como el mod (`modPieces`, `pieceShare`) |
| Flecha del rival encendida | Medio pulso | Un paso y cuarto | Como el mod |
| Largas de los que cantan aparte (Undyne en Cornered, los fantasmas de The Uprising...) | Cada trozo vuelve a empezar la pose, como en BF y el rival | Se quedaban en el último dibujo | Como el mod (`singers.repeats`, 30/12/2026) |
| Pose de fallo | Dura lo mismo que la de una nota (`holdTime`) | Hasta que acababa su animación | Como el mod (`Character.holdMiss`, 30/12/2026) |
| Velocidad de la cámara al cambiarla | Al instante | Un fotograma tarde: si a la vez cambiaba el foco, la cámara daba un salto con la velocidad vieja (The Uprising a los 36,9, 113,2, 118,2, 128 y 132,9 s; a los 128 se perdía el paneo entero) | Como el mod |
| Cambio de sentido (Broken Reality) | Las flechas dan un respingo a mitad | Seguido | Como el mod (`tweenNotes`) |

Iguales ya antes, comprobado número a número: velocidad y BPM de los diez charts, tamaño (0,65), separación y altura de las flechas, opacidad de las largas (0,6), asomo de
la cámara (15 px y 0,3°), suavizado de cámara y de zoom, calificaciones junto a la flecha, voz a cero al fallar y pulsar sin nota (no pasa nada).
**La vuelta al reposo también** (30/12/2026, leído en `Character.hx` de la etiqueta v1.0.1 y en los XML del mod): en este motor un personaje vuelve en cuanto pasa su `holdTime`, sin esperar al pulso, y baila
cada dos pulsos. Volver solo en el pulso es de Codename 0.1.0, el de Gorefield; aquí se había dado por hecho que era igual y no lo es.

Distinto a propósito:
- **Una larga que se deja pasar entera no cuenta** (él, 24/12/2026): en el mod quita vida y suma un fallo por trozo. Y soltarla cuenta un fallo, no uno por trozo: si no, las
  misiones de fallos no se podrían cumplir.
- Las flechas negras (SOUL) y las notas con vida propia conservan la suya.
- Velocidad, downscroll, retraso y ghost tapping son los de sus ajustes. Sin cuenta atrás, con su rótulo (14/11/2026).
- Las notas aparecen a 2000 ms y en el mod a 1500: ya están fuera de la pantalla.

**Sin cámara lenta en estas diez** (él, 28/12/2026). El paso fijo de flixel ponía la cámara, los fundidos y los ataques a un 70-87 % de su velocidad en cuanto no se llegaba a los 144 FPS puestos (Broken Reality da 101-125 a 1080p en la
compilación de depuración; en la release no está medido). `DustinStage` lo quita al entrar y `destroy()` lo vuelve a poner: en las demás canciones, Tequilla incluida, y en los menús sigue como siempre (él, 27/12/2026). Como en el motor del mod,
el reloj se pone a cero al acabar de cargar, y un tirón nunca adelanta más de una décima de golpe. Pruebas: `-dustinstep` apunta en `dustin_paso.txt` cómo está el paso en cada pantalla; `-dustinreal` deja que un tirón se recupere entero, para las capturas.

Medido en marcha (Broken Reality desde el segundo 76, el bot dejando pasar una de cada seis notas): antes moría a los 91 s con cinco fallos; ahora sigue viva a los 105 con veinte
(vida 1,05 de 2). En las dos versiones, sin fallos, no baja de 1,84. Soltando todas las largas a la mitad muere a los 85 s con seis fallos: como en el mod, soltar es lo caro.

Medirlo: `-synclog <archivo>` apunta cada segundo los FPS, el retraso de las notas, la vida, los fallos y el zoom; con `-missevery` y `-letgo`, fallos y largas soltadas.

**Vídeos con los que comparar.** En YouTube, vídeo = canción + desfase, medido con los cortes a negro. En `fKlKKBq0GA0` (efectos de fábrica): Perseverance (+245,76), Kinemorto (+595,71),
Cornered (+903,80), Heatwave (+1385,55), Avulsion (+1790,18), **Broken Reality (+2321,28)**, You Are (+3896,49), Thermal Shock (+4782,57) y Bonetravaganza (+5718,10). The Uprising, `W-EM63Ueqn0` (−0,52).
`9qUNEY_cMzc` (+0,78) es Broken Reality **con el brillo y los rayos apagados**: vale para tiempos y sitios, no para luces ni colores.

**Los vídeos son de la 1.2.0 a la 1.2.2 y su copia del mod es la 1.2.5** (los de antes de agosto de 2026, de otra versión: no valen). Lo que cambió en medio, sacado del código público del mod
(`lunarcleint/dustin-mod`, `c76430740` contra `35b38bf43`) y de sus notas de versión, así que en estas cosas el vídeo no manda y nosotros vamos con la 1.2.5:
- Broken Reality: flechas y barra de Papyrus claras (en el vídeo, granate casi negro); otros sonidos y volúmenes al cambiar de sentido y al atacar; la barra de ataque se juzga por la distancia al centro.
- Bonetravaganza: franja negra al 25 % detrás de las flechas durante la guitarra (pasos 3112 a 3412). No la llevábamos: puesta el 28/12/2026 (`BonetravaganzaStage.showShades`).
- Cornered: pasos del botón ATTACK y dibujos de Sans. Avulsion: Papyrus oscuro con shader y sin estelas. Perseverance: el Gaster Blaster se esquiva a tiempo (paso 2281).

**Un filtro puesto antes de tiempo no hace nada** (28/12/2026, visto comparando con el vídeo). En Codename el `create()` del escenario corre antes que el de los eventos, así que un `addShader(saturation)`
o `addShader(bloom)` de ahí mete un filtro vacío. Dos seguidos no cambian nada; uno solo **anula además el filtro anterior**. Nosotros sí los poníamos, y se notaba:
- **Perseverance** (`ruins_exit.hx`): Sans y BF siguen **en color** cuando el fondo se queda gris (82, 92, 106, 111-114, 150-184 s) y el degradado que aclaraba sus negros no se ve nunca.
- **Kinemorto** (`snowdin_river.hx`): lo mismo con los personajes (33, 37, 72 s, y sin color de más desde el 93).
- **Bonetravaganza** (`stage_closeup.hx`): la pantalla de la tele, sin saturación ni contraste.
En los otros siete escenarios se ponen en `postCreate()` y sí valen. Al portar algo de Codename, mirar siempre en qué función está.

**Efectos que se quedaban puestos cuando el juego no llegaba a sus FPS** (28/12/2026). Los sucesos del mod van por parejas: «funde el contraste a 2 en 1,09 s» y, 0,36 s después de acabar, «ponlo a 1 de golpe».
Con el paso fijo de flixel (quitado después en estas canciones) o con un tirón, los fundidos van más despacio que la canción si no se llega a los FPS puestos (o si hay un tirón): el fundido terminaba **después** del golpe, lo pisaba, y la pantalla se quedaba así hasta
el siguiente. En el mod no pasa porque usa el tiempo real. Ahora cada suceso mira **la hora de la canción** y, si el fundido anterior ya tenía que haber acabado, lo da por acabado
(`DustinStage.eventTime`, `startFade`, `endLateFade`): brillo, contraste, saturación, viñeta, zoom, velocidad de las notas y tapado. Dónde se notaba, con 144 puestos:
- **Avulsion**, del 18,9 al 58 s: contraste a 2, personajes y flechas en silueta (por debajo de 108 FPS).
- **Perseverance**, del 185 al 203 s: la escena, en negro (por debajo de 135), y otros 40 sucesos de color y de cámara.
- **Bonetravaganza** (243,6 y 312,4 s, en cuanto bajaba de 144), **Thermal Shock** (72 s, y el vídeo de los 174,9 entero en negro; 218 sucesos en total), **Heatwave** (44, 145 y 152 s), **You Are** (236 y 249 s), **Kinemorto** (113 s) y **Broken Reality** (280 s).
- En Perseverance y Kinemorto, además, dos impactos en el mismo fotograma dejaban ocultos marcador y personajes hasta el final (`hideAllCameras`).

**Fogonazos de Avulsion** (28/12/2026). Los siete «Camera Flash» de la escena (seis rojos: 18,9, 77,1, 80, 88,7, 164,7 y 191,7 s; uno
blanco: 202,3 s) no tapaban la pantalla: solo la teñían. Flixel 5.6.1 pinta el destello de una cámara con la mezcla de lo último que ha
dibujado, y ahí lo último es `drakOVER`, en MULTIPLY. `DustinStage.watchFlash` dibuja al final, mientras dura un destello o un fundido, un
punto casi invisible con mezcla normal; solo en estas diez. El de 191,7 s sigue suavizado (45 % y 0,3 s, decisión suya).

**Broken Reality, el salón rojo (144 a 281 s) es más apagado que en los vídeos de YouTube, y está bien así** (28/12/2026). Medido en el vidrio de los ventanales: 250 en los vídeos (1.2.0 a 1.2.2), unos 195 aquí; en lo morado,
iguales. El `song_events.hx` de la 1.2.5 pone `lightShader.bright = .2` en el paso 1664 y ningún ataque lo vuelve a subir hasta el 286,6. Ojo al hacer capturas: empezando más allá del 144 (`-at`), el ataque del 135 acaba
después y deja la luz en 1, así que esas fotos salen más vivas que la canción de verdad.

**Vídeos cortos y cargas largas** (28/12/2026). Los vídeos se precargan mudos y se paran en cuanto tienen imagen, pero eso no se atiende hasta que acaba la carga. `br-letsgo` (Broken Reality, 74 s) dura 1,83 s: si
cargar tardaba más, llegaba a su hora ya gastado, `resume()` no hacía nada y la escena se quedaba escondida. Ahora `playVideo` lo vuelve a empezar y `watchVideo` devuelve la escena a su hora pase lo que pase con el
vídeo. Para probarlo, `-dustinslow` (solo debug) añade cuatro segundos a la carga.

Al revisarlo salieron dos zooms que cortábamos y el mod no: fijar un zoom no para el fundido que va (**Kinemorto** a los 107,1 s, **Heatwave** a los 139,4).
**Para comparar, pocas fotos y separadas** (de 8 en 8 segundos, repartidas en varias partidas): cada una para el juego hasta un segundo, y con eso el rótulo se retrasa, los destellos salen apagados y el bot falla ataques.
`-selfshots-size 1280x720` no sirve aquí: si en las opciones está la pantalla completa, el juego vuelve a 1080p.

**Bonetravaganza en el vídeo**: el dibujo animado de Papyrus y Sans (140,6 s) va allí 17 s adelantado y se acaba antes. El nuestro empieza cuando toca y va con las letras. El de la calavera en blanco y negro (`special_attack.mp4`, de 298 a 312 s) no llega a verse en esa grabación: se ve
el escenario. La partitura del mod lo lanza a los 298,0 s, que es donde sale el nuestro.

**Los vídeos entran a su hora** (28/12/2026): buscando a qué fotograma del `.mp4` corresponde cada foto, los nuestros van entre 0,02 y 0,10 s por detrás de su suceso y los del mod entre 0 y 0,07. Se precargan y se quedan en pausa, así que lo que VLC lee por delante ya está leído cuando toca (el mod hace lo mismo y también carga sin opciones).

### Thermal Shock y Cornered (Friday Night Dustin')

Origen: `dustin/mods/dustin` (Codename Engine), `charts/hard.json` (sin "Final Hours"). `tools/ports/dustin.py [--only=...]`
(Pillow + el ffmpeg de Krita). Semana `fp_dustin`. Base común en `DustinStage` (hereda de `CodenameStage`): cámara que se
asoma 15 px y se inclina 0,3°, zoom por strumline, "bops" por pulso, flechas a 0,65, aciertos ×0,75 y fallos ×2, eventos
del mod (HUD Alpha, Screen Coverer, Cinematic Bars, Bloom/Contrast/Saturation/Vignette, Change Stage Zoom, Camera Speed,
Lyrics, Video Cutscene…), HUD `DustinHUD` (barra con piel, tiempo, Score/Misses/Accuracy en DTM-Mono, calificaciones junto a
la flecha, rótulo Undertale letra a letra), pausa `DustinPauseSubState` (la UndertalePause) y game over `DustinGameOver`
(alma que se rompe, frase con la voz del personaje, música propia). Configuración en `data/<canción>/dustin.json`.
- **Thermal Shock** (`core`, `ThermalShockStage`): Papyrus a la izquierda contra Chara; barra volteada; la strumline oculta
  (copia de Papyrus y Phantom Sans) canta sola; fase homicida, aviso "rotate", vídeo a los 174,9 s, letras en japonés,
  plataforma que sube con temblor. Los eventos basura de después del final se descartan.
  Las chispas (`bg_spark`, sin `<anim>` en el XML) van en bucle a 24 fps con todos sus fotogramas: es lo que hace Codename
  con un `<sprite>` sin animaciones (`XMLUtil.loadSpriteFromXML`, comprobado en su código el 18/12; antes se quedaban en el
  primero; comprobado en capturas a 104, 104,2 y 104,4 s, con la canción entera a 720 MB y 144 FPS). Igual los atlas
  del núcleo y la lava de Heatwave. Un `<box>` es un `makeGraphic` del tamaño pedido.
- **Cornered** (`waterfall`, `CorneredStage`): Undyne (strumline oculta) es la GF; iconos de Sans y Undyne juntos;
  partículas de agua, sección de Papyrus fantasma con ola de flechas, botón ATTACK de adorno, Undyne blanca y luego la
  Inmortal (rayo del ojo, nieve azul, barra de tiempo de 3:19 a 5:35); notas NOTE_undyne que llegan girando.
  **Hueso de la barra de vida** (16/12/2026, `boneHealth.hx` del mod, que ninguna canción carga): en la fase de Undyne la Inmortal
  (pasos 1543-2156, hasta que el HUD se esconde) un hueso sale sobre el corte de la barra y la vida baja 0,1 por segundo (de 2) hasta
  el 55 %; mientras está, los aciertos curan ×0,75 (se suma al ×0,75 de las notas). Cartas: la bajada pasa por `healthLoss` (roja y
  opción de vida perdida; no por `drainHealth`: no es el rival cantando) y nunca mata (se para en el 55 %), así que la café no
  interviene. `DustinHUD.createBone/setBone/updateBone` (dibujo, junto a la barra) y `CorneredStage.setBone` (vida); el atlas
  `bone_assets` sale de `dustin.py` (`stage_waterfall`).
- Diferencias a propósito (las ventanas de acierto ya son las del mod, 28/12/2026): vídeo centrado; botón ATTACK animado; la Undyne blanca es la
  normal teñida (sin la copia de 176 MB); texturas reducidas sin bajar de la resolución a la que se ven (Thermal Shock
  ~710 → ~468 MB, Cornered ~1000 → ~766 MB).
- Probadas: enteras en botplay sin errores, pausa y game over con reintentar.
- **Cornered, repasada con un vídeo del mod** (apuntado por el usuario, 28/12/2026), sin cambios porque el mod hace lo
  mismo: las flechas amarillas de Undyne salen de la columna contraria y cambian a ~340 ms de la línea, también las
  últimas (medido en el vídeo; `CorneredStage.updateUndyneNotes` es `NOTE_undyne.hx`); y en la transición a Papyrus
  (1:32-1:39) el mod apaga escenario y huesos (paso 740) y los devuelve con Papyrus (paso 762).
- **Distinto del mod, por decisión suya** (28/12/2026): esas flechas empiezan a cambiar 0,5 s antes de la línea y no 0,34 (`UNDYNE_EARLY`,
  160 ms); el giro dura lo mismo. El chart y la dificultad (6) no cambian.

### Found You (Vs Sonic.exe, NORMALCD)

Normal CD (`found-you-normal`) contra Metal Sonic (`found-you-metal`), con Amy como GF (`found-you-amy`); los tres son atlas
de Animate convertidos como los de chaos. Escenario `ncd` (`NCDStage.hx`); `sonic_exe.py --only=found-you`. Todo lo que el
mod tenía en scripts va en Haxe: el cuarto (puerta, tele, robot, sombras), la oscuridad de "fadeBG", las flechas fuera de
pantalla hasta "showNotes", la barra de vida con el marco de siempre (`hud_general`), viñeta que late, barras de cine,
seis shaders en las cámaras del juego y del HUD con sus eventos `*Flash`, el icono de Amy desde el pulso 648, el rótulo de
Sonic CD en el pulso 40, las notas "BF Sing" y "BF and GF Sing", splashes de sangre (`SonicSplashes` con estilos `classic`
y `blood`), letras (`SonicLyrics`). Game over `NCDGameOver`: Normal se ríe, RETRY? y una de 7 frases con subtítulo en
inglés. El símbolo `idle` de Metal se renombra (`idle-symbol`) para que flxanimate no se llame a sí mismo. Probada entera
(peor segundo 43 FPS), pausa y game over.
- **Revisión del usuario** ("errores menores al principio y al final: cámara y sprite", 16/12/2026), comparada fotograma a
  fotograma con un vídeo del mod en YouTube ("FNF | Vs. Sonic.exe Unofficial | Found You (FC)", canal Kyoko):
  - Principio: la puerta (`doorbangin`) iba ~0,35 s tarde porque su animación corría por reloj y el juego da un tirón al
    empezar; el zoom de los 8,4 s, que en el mod cae justo en el golpe de la puerta, enfocaba el suelo vacío. Ahora la puerta
    sigue la posición de la canción (`NCDStage.updatePost`).
  - Robot (`characters/robot`, lo pone el `makeBackground` de `ncd.hx`, dentro del exe): salía ~284 px más arriba que en el
    mod, con la garra encima de Amy y el cuerpo fuera de plano. Se bajó a ojo (`ROBOT_SHIFT`) hasta el 28/12, cuando se vio que la
    causa era el eje compartido de los atlas (`docs/specs/engine-changes.md`, «Trampas conocidas»): con el eje bueno cae en su sitio, y
    además ~50 px más a la derecha, como en el vídeo del mod. Sin ajuste a mano.
  - Lo que no cambia: la bola de Metal que se ve alargada es un fotograma de estiramiento de su `outro` (igual en el mod).
- **Cámara mirando al suelo en 1:57** (apuntado por el usuario, 28/12/2026): el `cameracenter true` del mod no lleva la
  cámara al punto de `cameraSettings.json` (900, 760 a 1,2) sino a otro mucho más abierto, **(950, 570) a 0,75**, en sus tres
  tramos (1:49-2:00, 4:19-4:29 y 5:44-final). Está compilado en el exe: medido en el vídeo con las luces y los tubos del
  fondo. Los `Tweening Camera` de 1:57 parten de ahí; con el punto de `cameraSettings` quedábamos 190 px más abajo. El
  arranque (`MiddleCamera`, 0:00-0:13) sí usa el de `cameraSettings`. `NCDStage.eventCalled` (`WIDE_X/Y/ZOOM`), que
  sustituye al parche del 16/12 (solo el último tramo, a 0,8 y sin mover el centro).
- **Metal quieto cuando canta Amy** (apuntado por el usuario, 28/12/2026), sin cambios: comparado con el vídeo, el mod hace lo mismo.
- **Comparada otra vez (28/12/2026)** con `l5huOGmkUqo` (vídeo = canción − 0,1 s): las letras verdes de la tele se salían y tapaban la pared (el atlas lleva una máscara que flxanimate no aplica: va recortado);
  las calificaciones y los números son los del mod (`SonicRatings`, en todas las de Vs Sonic.exe); el plano abierto, en (950, 570) a 0,75. Tras `sonic_exe.py --only=found-you` hay que
  pasar `found_you_extras.py`. El rótulo del segundo 13,3 está en el guion de nuestra copia; el vídeo es de otra versión. El tamaño del pixelado final no se puede comparar: depende de la resolución de quien grabó.

### No Party (Mario's Madness V2)

`no-party-bf` contra `no-party-hallyboo` (DJ Hallyboo), escenario `piracy` (`PiracyStage.hx`, hereda de `MarioStage`).
`mario_madness.py --only=no-party`.
- El mod encogía la ventana a 512x768 (una DS en vertical). **Aquí la ventana no se toca** (decisión del usuario): la vista va
  en una columna de 480x720 en el centro y una cámara más (`bandCam`) dibuja encima el marco de una DS
  (`images/no-party/ds_frame.png`, lo genera el script). Upscroll: arriba la pantalla de dibujar; downscroll, al revés.
- Flechas DS pixel a ×2.6 (`PlayState.daPixelZoom`, vuelve a 6 al salir); las notas largas se alargan ×6/2.6.
- HUD del mod: barra de imagen, puntuación BIOS en mayúsculas, sin iconos ni tiempo, calificaciones a 0.3 sin números.
- **"Write DS" mejorado** (`objects/DSWriting.hx`; decisión del usuario: mismo daño, mejor sistema): se calca la palabra
  con el ratón mientras se tocan las notas. Trazo continuo (el pincel se estampa cada 1,5 px entre lecturas del ratón),
  ratón leído en la cámara donde se dibuja, guía hecha con la misma máscara que puntúa, y nota justa: cobertura del
  "alma" de las letras (con 5 px de margen) × penalización por la tinta fuera de la palabra; garabatear todo o calcar
  solo un trozo puntúan bajo. Al acabar cada palabra sale la nota ("87.4%  GREAT!"). Daño sin cambios: (100 − nota)/30
  ("criminal" /20); con botplay no quita vida. Constantes de ajuste arriba en `DSWriting`.
- Game over `PiracyGameOver`: cárcel y aviso antipiratería, 6 frases de Hallyboo; reintentar con un clic en la cárcel o con
  aceptar.
- Pruebas: `run_songtest.ps1 -AutoDraw 100` (calca solo, nota ~100, no pierde vida) y `-AutoDraw 0` (muere tras "pirate"),
  lo anota en `no_party_autodraw.txt`; `-Downscroll` prueba con las flechas abajo sin tocar las opciones guardadas.

### Prey (Vs Sonic.exe, STARVED)

`python tools/ports/prey.py [carpeta sanic] [--debug-floors=<carpeta>]`. Runner por Stardust Speedway en pixel ×6. Lógica en
`PreyStage.hx` y `objects/Prey*.hx` (Floors, Hazards, HUD, Splashes, Lights, SkyParade).
- La pista: el `SongFloors` del mod solo está compilado en el exe. **El script deduce de los píxeles de cada suelo la altura
  de la pista** (`data/prey/floors.json`: niveles a 64 px y rampas de 131 px) y BF la sigue (decisión del usuario: probar
  así; según quede, decide él; está en Pendientes). `--debug-floors` guarda imágenes con el perfil dibujado.
- Saltar con Esquivar (ESPACIO). Los anillos son la vida: empiezas con 10; un fallo quita 1; un golpe, todos (2 s de
  invulnerabilidad); sin anillos, fallar o un golpe mata. Cartas (16/12/2026, `CardLife`): la verde da un anillo más de
  cada 20 cogidos, la roja salva uno de cada 20 perdidos (de un golpe con 40, se quedan 2) y la café, sin anillos, salva
  una vez del fallo o golpe que mataría (con 2 s de invulnerabilidad). La azul no hace nada aquí (no hay veneno ni rival que quite vida). Peligros al azar: pinchos, badnik que embiste, pájaro con
  gancho, abeja con caja de fuego. En botplay salta solo.
- HUD de Sonic (SCORE, TIME, RINGS), rótulo, barras de cine, letras palabra a palabra (en inglés). Las luces de la pista
  (`MapLights`) y el shader del desfile del cielo se sacaron del exe; el desfile (`SkyParade`) es una versión mínima.
- Arreglos sobre el mod: la calidad baja ya no revienta; el ghost tapping forzado no se guarda en las opciones.
- **Revisión de los suelos** (16/12/2026): los seis perfiles (`--debug-floors`, y ampliados a x4 en varias rampas) siguen
  la pista dibujada: tramos llanos en la fila exacta de su nivel (416, 352, 480), rampas de 131 px que salen de la imagen
  (el mod movía a BF con tweens lineales de 142 px por rampa: la diferencia es de unos 5 px por borde, de la curva en S de
  los pies de la rampa), todos empiezan y acaban en el nivel 0 (se encadenan) y no hay huecos ni plataformas por las que
  corra Sonic (las piezas que flotan encima son adorno). El mod no trae datos: `SongFloors` está compilado y las imágenes
  de los suelos van sueltas (el minijuego de Prey del mod tiene su propio mapa con `hitbox.webp`, pero es otro nivel, de
  8817x1373, que no coincide con los suelos de la canción). No se cambió `prey.py` ni `floors.json`.
- Probada entera en botplay sin morir, salto con `-Press "dodge@40"`, pausa y game over (?CONTINUE?).

### Perseverance y Broken Reality (Friday Night Dustin')

Mismo origen y script (`dustin.py --only=perseverance` / `--only=broken-reality`); van sobre la base `DustinStage`. Nuevo en la
base: "Change Strum Skin" pixel (17x17 a x6, las largas `_ENDs` 7x6), `DustinZoomSprite` (el zoomFactor de Codename),
`DustinFollowCamera` (capas con sus propios shaders que copian la cámara del juego) y filtros que solo se ponen cuando hacen
algo (`setFiltersIfChanged`).
- **Perseverance** (`ruins_exit`, `PerseveranceStage`): Sans contra BF/Frisk; cinco cámaras como el mod. Siluetas y gris con
  ruido al principio, el color vuelve hacia los 75 s; sección pixel 113,4-153 s (la cámara gira -120°, solo PILLARS y Sans
  pixel, BF invisible, flechas y notas pixel); niebla, degradado y nieve que siguen a la cámara; GF fantasma flotando desde
  203 s; flechas que ondulan. **Gaster Blaster**: se esquiva con Esquivar (ESPACIO) entre 193,4 y 203,27 s (0,8 s de
  esquive); si no, la vida baja a 0.05. El botplay esquiva solo (salvo que se pulse a mano).
- **Broken Reality** (`hall`, `BrokenRealityStage`): BF a la izquierda contra Sans; Papyrus fantasma (strumline oculta)
  canta solo; reflejos en el suelo; Papyrus rojo con estelas y la cabeza en órbita; almas sin escenario; imágenes "cine".
  Vídeo de entrada (se salta con `HoldToSkip`, manteniendo Esquivar 1 s: salta a 32,9 s) y "let's go" (74 s, de 4K a 1080p). **Ataques**: 23
  barras de Undertale; Esquivar en el centro: PERFECT/GOOD/BAD curan; BF se teletransporta junto a Sans. **Drenaje** por las
  notas de Sans y Papyrus. **Flechas que cambian de sentido** (49 veces) con transición, tinte azul y el HUD arriba. El
  botplay ataca solo (PERFECT) salvo que se pulse en ese ataque.
- Diferencias a propósito: un solo `epicimpact` (el mod lo ejecutaba dos veces); `goLeftScroll` (no existe en el mod) no hace
  nada; sin destellos no hay parpadeo ni destello del HUD. Texturas: solo recortes (los zooms no dejan reducir), salvo el
  alma de GF y, desde el 16/12/2026, `ground` y `light` (x0,85, ver la segunda revisión).
- Probadas: enteras en botplay sin errores; Blaster con `-Press "dodge@202.9"` (se libra) y `"dodge@195"` (vida 0.05);
  ataque con `-Press "dodge@44.85"` (cura) y `"dodge@44.2"` (fallo); pausa y game over con reintentar.
- **Revisión del 16/12/2026** (las tres de Dustin' sobre `DustinStage`; Thermal Shock no cambia de aspecto):
  - **Orden de los eventos**: Codename ordena los eventos de mayor a menor tiempo (orden estable) y los saca del final, así
    que los del mismo tiempo van al revés que en el chart. `DustinStage.codenameEventOrder` les da la vuelta al empezar.
    Arreglaba en Perseverance el Bloom, la saturación y la velocidad que se quedaban mal tras la fase pixel y Sans pixel
    descentrado (el desplazamiento de cámara caía en él y no en el Sans de antes); en Broken Reality, la cámara de la escena
    de las almas (el -100 va al alma de BF).
  - **"Fijar" no para el tween que va** (Bloom, Contrast, Saturation, Vignette, Change Scroll Speed, Change Character
    Offset), como en el mod; la velocidad y el Screen Coverer toman el valor de partida en su primer fotograma.
  - **Screen Coverer**: un solo sprite que cambia de cámara (antes uno por cámara: el negro de camGame del paso 1776 de
    Perseverance se quedaba puesto y el fondo desaparecía desde la fase pixel).
    Desde el 23/12/2026, un valor fijo para el tween que ya tenía que haber acabado (`covererEnd`): va unos milisegundos por detrás de la
    canción y, si terminaba después, pisaba el valor. En Perseverance dejaba la escena en negro de 185,4 a 203,2 s, con el Blaster y su
    cartel de ESPACIO tapados.
  - **Rendimiento**: la inclinación de 0,3° se hace dentro del recorte de cada cámara (`applyTilt`); girando la cámara
    entera OpenFL agrandaba la textura de los filtros (1722x1137 en vez de 1281x721, y no la encogía) y descuadraba la
    viñeta, la niebla y la nieve. Los giros de más de 5° (Perseverance) siguen siendo de flixel y al volver se libera la
    textura grande. En Cornered y Thermal Shock los filtros de los eventos solo se ponen cuando cambian algo (Bloom,
    saturación o contraste a 1, viñeta a 0) y la distorsión de agua de Cornered solo en la sección fantasma. Con el
    probador, `dustin_perf.txt` (junto al exe) apunta cada 5 s las pasadas de filtro y sus megapíxeles; `-dustinold`
    vuelve al giro de flixel y a todos los filtros puestos, para comparar.
  - **Broken Reality**: el alma de la GF va detrás de la de BF (revisión del usuario; en el mod quedaba delante, donde el
    paso 3311 dejó al rival); en la fase de la cabeza el cuerpo de Papyrus también se balancea (en el mod
    `lock24FPS[papsBODY]` vale `lock24FPS[0]`); la cámara compensa a Papyrus siempre que es el rival, como el mod.
  - **Cornered**: el desplazamiento de cámara del paso 1543 ya cae en Undyne la Inmortal. "Undyne quita media barra":
    en el mod nada toca la vida en esa fase; el único "media barra" es `data/scripts/boneHealth.hx` (un hueso que baja la
    vida hasta el 55 %), que ninguna canción carga. Decidido después: ponerlo en esa fase (ver Cornered, arriba).

- **Segunda revisión del 16/12/2026** (el usuario las probó):
  - **Perseverance, flechas tras la fase pixel**: `changeStrumSkin` (al volver a la piel normal) medía el hitbox de cada flecha con el
    fotograma de la animación que tuviera puesta (`reloadNote` la deja): con "confirm" o "pressed" (de 233-251 px, frente a 167 de la
    estática) el hitbox salía ~40 px más ancho, `strum.x` se corría la mitad y las notas (que siguen a `strum.x`) dejaban de casar con las
    flechas. Ahora pone "static" antes de medir y vuelve a la animación. Además las notas que vuelven de pixel recuperan su escala y su
    `offsetX` de antes (el cabo de las largas salía 1/0,7 más alto).
  - **Broken Reality, cámara a los 143-144 s**: con la pantalla en negro la cámara bajaba mucho y volvía al aclararse. En el mod, desde
    que entra Papyrus (paso 1652, 143 s) la cámara lo compensa con `dadBody.start`, que hasta el paso 1664 (144 s) vale (5000, 5000):
    la compensación salía enorme y volvía a 0 al fijarse. Fallo del mod; ahora no se compensa hasta el 1664 (`bodyStartSet`).
  - **Los parones al cambiar de flechas (28/12/2026)**: «Change Strum Skin» leía la piel nueva y recargaba de golpe todas las notas que faltaban: 0,7 s parados a los 144 s de
  Broken Reality y 0,4 s a los 281. Ahora `DustinStage` lee la piel al cargar la canción y cambia al momento solo las notas cercanas (5 s); las demás, 120 por fotograma.
- **Broken Reality, texturas**: `ground` y `light` (7111x4000, 109 MB de gráfica cada una) a 6044x3400 (x0,85; 78 MB): el zoom
    más alto de camGame con ellas a la vista es ~0,82 (ataques: +0,35 sobre ~0,43), así que a x0,85 se ven 1:1. Más no se puede
    reducir sin que se note (la mitad habría quedado a 0,5 de lo que se ve). `dustin.py` (`HALL_MAX_ZOOM`) lo repite igual y
    `dustin.json` lleva el factor en `textures`.

### Bonetravaganza, Kinemorto y Avulsion (Friday Night Dustin', 17/12/2026)

Mismo script (`dustin.py --only=bonetravaganza|kinemorto|avulsion`), cada una con su clase sobre `DustinStage`, `dustin.json` y la
semana `fp_dustin`. Sin las variantes "Final Hours" ni los diálogos. Los atlas de los personajes se reempaquetan sin pérdida
(`atlas_tools.repack_sparrow`, `repack: True`); los fondos, con `texture_fit` (solo se reducen si se ven más pequeños).
- **Bonetravaganza** (`bone_stage`, `BonetravaganzaStage`): Papyrus contra BF; Sans (1404) y Undyne (2408) cantan ocultos hasta salir;
  la GF del escenario cambia entre tres atlas (sin fuego, rojo, azul; precargados). La tele de `stage_closeup.hx`: una cámara
  (`tvScreen`) debajo de camGame que vuelve a dibujar el escenario con otro encuadre según a quién enfoca la cámara, con bloom,
  saturación, contraste, ruido y cinta. Notas de Undyne (`NOTE_undyne`): llegan antes y con la ventana del mod. Guitarra desde
  3112 (otro fondo, flechas "guitar"). Vídeo de entrada saltable con `HoldToSkip` (salta a 25,6 s).
- **Kinemorto** (`snowdin_river`, `KinemortoStage`): Papyrus contra BF/Frisk; a 89 s Papyrus explota y entra Sans con su escenario.
  Cámara de personajes (`camCharacters`, copia la del juego) con sus propios shaders. Mecánicas siempre puestas: 15 notas STOLEN
  (llegan deslizándose y siempre cuentan como "bad": `overrideRating` en `extraData`), huesos que tapan las flechas, saltos y onda
  de las flechas con el alma azul y la "mecánica de Sans" (las notas llegan tarde desde abajo y aceleran). Con la carta morada las
  flechas no se mueven.
- **Avulsion** (`lab`, `AvulsionStage`): Sans contra BF en el laboratorio, delante del extractor de DT. Papyrus (strumline sin notas)
  es un atlas de Animate que canta la letra (141-190 s) en su propia cámara (`camPaps`, encima del HUD, con su viñeta y su ruido);
  la cámara va al centro de su primer fotograma, medido al dibujarlo (21/12/2026: Codename suma el punto medio del personaje y nuestro
  punto fijo no, y salía a la derecha con el brazo cortado), más los «Change Character Offset» del mod. De 91 a 141 s todo va en gris
  (saturación 0,01) y vuelve al color justo cuando entra Papyrus: el rojo es ese regreso, con `g_OVER` restando y `drakOVER` multiplicando;
  su voz (`Voices-Papyrus`) suena aparte y se resincroniza con la canción (pausa, reintentar). Sombras rojas (`DropShadow`) en Sans
  y BF, polvo (`lab_dust`), dos ruidos, bloom de las luces del suelo y ojos del extractor con resplandor rojo. **Mecánica del final**
  (191,7-202,4 s): la vida (de 0 a 2) empieza llena y baja 0,29 por segundo, y desde 192,2 s de 0,44 a 0,63 en 10 s; Esquivar
  (ESPACIO) sube 0,053 por pulsación; el bot pulsa solo (10 por segundo). Sin shaders, Sans y BF salen en negro hasta el paso 64
  y Papyrus se oscurece con un tinte (como el mod). La letra de Papyrus (8183x5074, 158 MB) va a x0,331 (18 MB; `atlas_tools.fit_animate`): se dibuja a 2,2
  (escala) x 1,28 (su símbolo mayor) x 0,178 (su pieza mayor) x 0,65 (zoom más alto de `camPaps` con él a la vista: 0,40 mientras
  canta). Con el mismo criterio, `dtOVER` a x0,78 (se ve hasta 0,70) y `wireBACK` a x0,61 (hasta 0,59).
- **Optimización** (como la revisión del 16/12): filtros solo cuando cambian algo y nunca en una cámara vacía o que no se ve; la
  inclinación con `applyTilt`; la tele de Bonetravaganza solo se dibuja cuando se ve; la niebla (también en Perseverance) y el polvo
  de Avulsion no calculan nada fuera de su franja (mismo resultado). Texturas al tamaño al que se ven, medido con el probador: en
  pruebas `DustinStage` apunta en `dustin_perf.txt` ("escala", por tramos de 5 s) el zoom de cámara x escala más alto de cada
  personaje y de los sprites que vigila cada escenario (`zoomWatch`), también dentro de la tele de Bonetravaganza. Bonetravaganza
  (la tele los amplía hasta 1,76; Tenna se ve a 0,75 como mucho fuera, pero mientras se desvanece entra en la tele, así que se
  deja entera) y Kinemorto (Papyrus a 0,97 de su textura, ya a x0,86; Sans 1,05; BF 1,2) no tienen nada que reducir; en
  Avulsion, la letra de Papyrus, `dtOVER` y `wireBACK` (36 MB menos). Los filtros que quedan ya son los que cambian algo; juntar
  contraste y saturación en un solo shader ahorraría una pasada por cámara, pero toca la base de las siete y no se ha hecho.
- **El principio de Kinemorto en negro (28/12/2026)**: `stageSprite` arranca la primera animación; la explosión de Papyrus se reproducía sola e invisible al crear el escenario y, al acabar, dejaba
  puesto el telón negro (detrás del HUD) hasta el segundo 5. Ahora se para nada más crearla. Ojo con `stageSprite` y animaciones con `finishCallback`.
- Diferencias a propósito:
  - Bonetravaganza: no fuerza el ghost tapping ni pone el `strumOverlay`; la tele no se dibuja cuando no se ve. Se conserva la
    cuenta atrás del mod a mitad de canción (144-156), que es parte de la canción (la del principio no sale).
  - Kinemorto: en el mod el segundo `function update` de `song_events.hx` sustituía al primero, así que el temblor de los impactos y
    de la explosión de Papyrus no se veía; aquí tampoco (fiel). La mecánica de Sans, en downscroll, llega desde arriba. En el 1592
    el corazón vuelve a su color sin la transición. El velo negro del HUD solo parpadea con los destellos encendidos (en el mod,
    siempre).
  - Las dos (Kinemorto y Avulsion): el velo negro del HUD tapa la pantalla entera aunque el HUD se aleje (`screenVeil`, el
    `zoomFactor` 0 del mod; antes, a 0,9 dejaba un marco sin velo). En Avulsion, como el mod, solo parpadea con antiFlash (aquí,
    con los destellos apagados).
  - Avulsion: la sombra roja respeta la transparencia del personaje (en el mod la emulación de `charColor` no llegaba a ejecutarse
    por un error de su script y el `DropShadow` sumaba el color sin mirar el alfa); la sombra del extractor no se pone (con
    `curZoom` 0 no hace nada); lowerGLOW y g_OVER2 no se traen (el mod los deja siempre a alfa 0); sin el final de muerte del modo
    historia; la voz de Papyrus es una pista aparte sincronizada; el bot pulsa ESPACIO solo; el drenaje pasa por `healthLoss` (las
    cartas lo cambian).
- Probadas (botplay entera sin errores, 144 FPS de media; pausa; game over con reintentar; capturas internas `-shots` con
  `-nogpucache`), a pantalla completa 1920x1080 (la partida la tiene guardada; filtros de 1921x1081 por pasada):
  - Bonetravaganza: peor segundo 111 FPS, 5-13 pasadas de filtro; en la canción 0,75-1,12 GB en uso, pero la carga tiene un
    pico de un segundo de 1,09-1,53 GB según la vez (5 medidas). Probado un GC entre los personajes que se cargan: no lo baja
    de forma fiable (1,16-1,50 GB), quitado. El pico está en la subida de los atlas a la GPU con "GPU Caching".
  - Kinemorto: peor segundo 90 FPS, 4-21 pasadas; pico 851-947 MB en uso.
  - Avulsion: peor segundo 113 FPS, 3-11 pasadas (casi siempre 4-8); pico 737 MB en uso, 1.460 MB privados; pausa (690 MB),
    game over forzado a 150 s con reintentar, y muerte por el drenaje sin bot a 196,3 s. Con el bot, la vida no llega a 0 en
    el drenaje (pulsa ESPACIO).
  - Las cuatro anteriores, otra vez enteras tras tocar la base (niebla, rótulo, `overrideRating`, medidor): sin errores y con las
    mismas pasadas de filtro que el 16/12 (Perseverance 21 = 43,6 Mpx, los 19,4 de entonces x 2,25 por la pantalla completa).
    Pico en uso (16/12, en ventana): Thermal Shock 762 (742), Cornered 1.104 en la carga y 670-715 en la canción (888),
    Perseverance 942 (791), Broken Reality 1.202 (1.186).
  Pendientes las capturas de ventana con shaders y vídeo (pantalla apagada esa noche).
- Revisión del 18/12 por la tarde: las notas de Undyne de Cornered caen a 0,35 × velocidad, como en su `NOTE_undyne.hx`
  (antes a la velocidad normal: llegaban igual, pero se veían más lejos). Probado hasta 3:51 (849 MB), capturas de la fase
  de Undyne.
- **Revisión contra el mod (18/12 por la tarde)**: notas idénticas una a una (Bonetravaganza 1.652, Kinemorto 985,
  Avulsion 753), con sus eventos, personajes y escenarios. Arreglado: en Kinemorto, las notas STOLEN llegaban antes de
  tiempo (ventana de 525 ms en vez de 367,5 de final y 955,5 de inicio) y el corazón del alma azul iba 310 px más abajo;
  el game over suena también "umano" 1 de cada 10 veces, como el mod. En Bonetravaganza, las 32 notas de Undyne caen a
  0,35 × velocidad, no a 0,45 (`NOTE_undyne.hx`; también en Cornered). En Avulsion, `dtOVER` salía aplastado al 78 %
  de alto, y desde el paso 2084 el ghost tapping va forzado (su `player.ghostTapping = true`; la pausa ve la opción de
  verdad). Dudosos: el "mantén para saltar" dura 1 s (el mod, 2), el `introLength` de 400 ms de Bonetravaganza, el
  cliff de Papyrus tras Sans en Kinemorto (89 s) y el color del corazón al irse (170,6 s).
  Probado tras la revisión (bot y capturas): Kinemorto hasta 2:01 (812 MB), Avulsion hasta 3:20 (701) y Bonetravaganza
  hasta 4:31 (1.492: el pico de carga de siempre), sin errores y a 97 FPS o más.

### You Are y The Uprising (Friday Night Dustin', 17/12/2026, de día)

Mismo script (`dustin.py --only=you-are,the-uprising`), clases sobre `DustinStage`, `dustin.json` y la semana `fp_dustin`. Sin las
variantes "Final Hours" ni los diálogos. Atlas de personajes reempaquetados sin pérdida; fondos con `texture_fit` (solo se
reducen si se ven más pequeños; zoom de cada tramo en `YOUARE_ZOOMS`). Pieles de flechas `youare` y `uprising` y barra
`uprising` (no trae relleno de la vida: el HUD usa el genérico, como con las pieles del mod sin `healthbar_fill`).
- **You Are** (`youare`, `YouAreStage`): BF (strumline 1) contra su reflejo (0, flechas y notas ocultas). Sin cuenta atrás; vídeo
  de entrada (0-22 s) y de final (201,4-232,4 s) saltables con `HoldToSkip` (saltan a 21,8 y 232,1 s; no hay notas en medio).
  El rótulo es `YOUAREtitlecard` (paso 258), no el de la base. Tramos: habitación de BF (cámara `bgCam` debajo de camGame, que
  pasa a fondo transparente; copia zoom, scroll y giro en el `preDraw`, antes de `applyTilt`), Kinemorto (768-1024, con cinta y
  las flechas +250 px), la puerta (1033-1311, Papyrus flota con estela rosa y warp), corazones de monstruo que suben (1311-1600),
  los cinco estilos (flores, Waterfall, Hotland, el laboratorio y pixel con "THE END", 1600-2764) y Sans (2764-3456) con su
  reflejo boca abajo a 0,3, el corazón flotando con estela y la barra de vida, los iconos y el tiempo, que hasta ahí no se ven.
  Glitch en BF desde 3328. 13 cambios de personaje con `LazyCharacters` (el chart trae "Bikini Change Character"): el nuevo
  sale opaco, como el "Change Character" del mod.
- **Memoria de You Are** (todo junto pasaba de 1,5 GB): fondos al zoom al que se ven y cada tramo cargado en otro hilo ~10 s
  antes (`BackgroundImageLoader`) y soltado al acabar; los sprites están en su sitio desde el principio, sin imagen
  (`exists = false`) hasta su tramo. El rótulo (8192² en el mod) se recorta a 5680x5696 (sus 59 fotogramas ya iban juntos:
  reempaquetarlo no ahorra) y solo está cargado de 240 a 330. Papyrus corrupto 140 → 58 MB, Papyrus final 187 → 21 MB.
- **The Uprising** (`surface`, `UprisingStage`): Tankman (0) contra BF (1) en la superficie. Pico (2, aparece en el paso 1336), tres
  fantasmas (3-5) y Steve (6) cantan con `ExtraSingers`; `player_uprising` (de Codename, sin strumline) repite detrás de BF lo
  que acierta el jugador. Como el `createSpriteBuffer` del mod, el fondo (sol, montañas, ciudad, hierba y los dos rótulos) y los
  fantasmas se dibujan en dos cámaras aparte cuya imagen va a una textura de la gráfica (`BitmapData.draw` con OpenGL, antes de
  que se pinte el fotograma: sin retraso) y se pinta en camGame con calor (`heatwave`) y agua (`waterDistortion`); sin
  fantasmas a la vista esa capa no se dibuja. Sombras de Tankman, BF y Pico con `shadowProcess` (triángulos en MULTIPLY, como el
  mod). La voz de Pico (`Voices-Pico`) suena aparte y se resincroniza (pausa, saltos). Iconos de `song_ui.hx`: desde 1336 el de
  Pico va junto al de Tankman (`DustinIconGroup`).
- **Shader `shadowProcess`**: usa `applyFlixelEffects`, que es de la cabecera de Codename: se añade al portarlo (`SHADER_FIXES`).
  Las pasadas de "engordar" (`floor(skewWidth / 8 + 0,5)`) salen ahora de un uniforme (`boldPasses`, 11 y 14): con las
  texturas reducidas `skewWidth` llega en sus píxeles y daría menos pasadas.
- Optimización: filtros solo cuando cambian algo (agua y cinta de `bgCam` solo a más de 0 y la cámara solo si tiene algo;
  `warp2` solo con Papyrus flotando; `darkenbutlights` solo con fuerza; el bloom del HUD desde el paso 240).
- Diferencias a propósito:
  - You Are: el aviso de epilepsia (`safetyCam`) no se trae (cae entero debajo del vídeo de entrada y no se veía); no se fuerza
    el ghost tapping antes del paso 258 (solo hay una nota). El bloom de camHUD del mod no se ponía nunca (`FlxG.save.bloom`,
    sin `.data`): aquí tampoco. Las partículas que quedan al acabar su tramo se borran en el paso 1700 (ya tapadas por los
    estilos), para soltar su imagen.
  - The Uprising: los vídeos `the-uprising-cutscene` y `end-cutscene` no están en el chart (solo historia): no se traen. Sin
    shaders no hay capas aparte (como el mod sin "gameplayShaders").
  - Fieles aunque parezcan raros: en el paso 400 el umbral del bloom sube desde 0,105 (el del oscurecido) hasta 0,7; el
    batería pasa en 1600 detrás del suelo en la lista pero sigue en la capa de los fantasmas; Pico no pierde en su icono (pone
    el fotograma de perder solo cuando va detrás); las partículas de You Are suben al doble (velocidad de flixel y a mano).
- Probadas con el bot (17/12/2026, en ventana 1280x720):
  - You Are: entera sin errores, 144 FPS de media (peor segundo 103), 0-8 pasadas de filtro (casi siempre 4-6; ninguna en el
    tramo pixel); pico 840-903 MB en uso (1.073-1.195 MB privados). Saltos de los dos vídeos con `-holdskip`: el de entrada deja
    la canción en 21,8 s y el del final en 232,1 s (empezando en 195 s: también prueba la carga de tramos a mitad de canción).
    Medidor de escala: todo a ≤ 1 de su textura salvo Kinemorto, la puerta y la luz (sin reducir, como en el mod) y Papyrus
    final a 1,6 durante ~0,3 s al entrar (el zoom de 1,2 baja a 0,5 en 4 pasos, debajo del destello blanco del cambio).
    `pixel_bg` se ve a 0,36 pero no se reduce (pixel art sin suavizado). Capturas: rótulo, Kinemorto, la puerta, corazones,
    flores, pixel con "THE END" y Sans, como en el mod. Tras saltar el vídeo de entrada había un tirón (76 FPS): el rótulo se
    decodifica ahora durante el vídeo. Repetida con el salto (debug de las 23:18): pico 817 MB, peor segundo 83 FPS (a los
    55,4 s, no tras el salto). Los saltos de cámara grandes (hasta 485 px) son los cortes de escena.
  - The Uprising: la primera prueba cerró el juego en el primer fotograma de las sombras (`UprisingShadow`: lote de
    triángulos con colores por vértice y sin colores → Null Object en `addTriangles`); arreglado (sin colores por vértice; el
    color va en el ColorTransform). Entera después (debug de las 23:18): sin errores, pico 872 MB en uso (1.330 MB privados),
    144 FPS de media y peor segundo 74 (a los 133,6 s), ninguno por debajo de 60. Capturas a 6, 35, 90, 106, 130, 185, 225 y
    255 s: rótulo, banda de fantasmas, distorsión de calor y sombras bajo Tankman, BF y Pico. A los 32 s la cámara hace un
    barrido rápido (de 56 px por fotograma bajando poco a poco): es su tween, no un salto.
- **Revisión contra el mod (18/12 por la tarde)**: notas idénticas (You Are 1.531, The Uprising 580 + 668 y las
  líneas extra). Arreglado en The Uprising: Pico y los fantasmas, a scroll 1 (no 0,95), y el orden de los iconos de
  Tankman y Pico (`UprisingIcons`). Las flechas de BF en You Are van a 134 px, como en el mod (`strumScale` 1,2 de su strumline; 28/12,
  antes a 112). Dudosos: si `player_uprising` se queda quieto tras cantar y el icono de Pico, que sale de golpe en el 1336.
  Probado tras la revisión: The Uprising hasta 3:01 (822 MB), capturas con Pico y los fantasmas y los iconos juntos.

### Heatwave (Friday Night Dustin', 18/12/2026)

`dustin.py --only=heatwave` (`stage_hotland`), `HeatwaveStage` sobre `DustinStage`, escenario `hotland`, semana `fp_dustin`. Port de
`data/stages/hotland.xml` y `hotland.hx` y de los scripts de la canción (`song_events.hx`, `song_mechanics.hx`,
`song_attack.hx` y `song_ui.hx`). Sans (strumline 0) contra BF (1); Mettaton (2) es la GF del escenario y canta su línea oculta.
- **Escenario**: fondo, montañas, lava (dos capas), núcleo (entero y roto), primer plano y sombras de Sans y BF (MULTIPLY,
  repiten las animaciones; la de Sans solo con el Sans normal). El núcleo y la lava son atlas sin `<anim>`: en bucle a 24 fps,
  como hace Codename. Chispas, humo y llamas son cajas transparentes de su tamaño con los shaders `coresparks`, `firething`
  y `roaring_flame` (las dos últimas también se ajustan al tamaño de la ventana, como el mod).
- **Cámaras**: camCharacters (Sans, BF, los impactos del núcleo y, de 1088 a 1216, Mettaton y la silueta del primer plano)
  copia la del juego; camUndertale y camBones (la batalla) van encima del HUD.
- **Eventos** (`song_events.hx`): rótulo en el paso 128; estática, agua, aberración, radial, glitch, warp, cinta y `wi` con sus
  tweens; parpadeo negro del HUD cada 0,04 s (solo con destellos); impacto del núcleo en 1024 (todo en negro 0,06 s, dos
  fotogramas de impacto y temblor); de 1088 a 1216 Mettaton baja con rayos de luz (`heatlight`) y la silueta negra delante,
  sin el fondo, con cuenta atrás 3-2-1-GO; estela rosa de Mettaton desde 1600 (cada copia late a su ritmo); flechas que
  ondulan desde 1728 (no con la carta morada); fundido de las flechas en 1984 y final en negro en 2607. Mettaton se mueve a
  saltos, solo al cambiar de fotograma, y la cámara no le sigue del todo (`targetPoint`). Iconos de Sans y Mettaton juntos de
  1214 a 2262 (`DustinIconGroup`, Sans delante).
- **Batalla de Undertale** (`song_mechanics.hx` y `song_attack.hx`; el mod la pone siempre que haya mecánicas): caja que se abre
  girando, alma (16x16) que se mueve con las flechas a 5,89 px por tic (30 tics por segundo) y el HUD oscurecido detrás.
  - Tutorial (0,5-13 s): "BE PREPARED TO PROTECT YOUR SOUL.", indicador de flechas hasta pulsar una y, a los 7 s, alma
    amarilla, "PRESS Z" y una bomba de Mettaton: el disparo (Z, cada 1/3 s) la hace explotar (cruz hasta los bordes).
  - Ataque (229-254 s): muros de huesos a los lados que suben y ondulan; cada 1,5 s un racimo de 2-4 bombas que baja por la
    ola del muro izquierdo; un Gaster Blaster cada ~3,7 s (entra girando, dispara y sale despedido, como en Undertale).
  - Golpes: bomba 0,1, explosión 0,1, rayo 0,3 y hueso 0,1, con 0,7 s de invulnerabilidad (el alma parpadea). Cartas: la
    azul los anula (cuenta como nota que no hay que tocar), la roja los reduce y la café salva el que mataría. Ghost tapping
    forzado mientras está la caja (la pausa ve el de verdad). Con el bot no quitan vida (no mueve el alma).
- Diferencias a propósito: el temblor de las explosiones y los rayos va y vuelve en el HUD (el mod lo sumaba sin
  devolverlo); el alma se mueve con las teclas de las flechas del juego (incluyen las flechas, como el mod); la cámara de
  los huesos se recoloca en cada tic igual que el mod, sin el giro de sprites de Codename (`rotateSprite`, la caja ya está
  derecha cuando aparecen). Los atlas de Mettaton (205 MB) no se reducen: se ve a su tamaño.
- Probada con el bot (18/12/2026): entera sin errores, 144 FPS de media (un tirón al cargar, a -2 s), pico 793 MB en uso
  (1.373 privados). Capturas: tutorial (caja, flechas, alma amarilla, bomba y explosión), rótulo, la parte oscura (761),
  negro del chart de 1024 a 1088 (Screen Coverer), Mettaton con los rayos de luz, la batalla con huesos, racimos y rayos.
  Muerte en el tutorial (9 s): game over de Sans con su frase, bien. Sin shaders (`-noshaders`), hasta la batalla y muerte
  en ella (245 s): sin errores, 144 FPS (peor segundo 139), pico 651 MB; Mettaton, batalla y game over bien.
- Con abajo (18/12, `-Downscroll`, una captura): Heatwave a 70 s (el HUD de Dustin arriba), bien; sin errores.
- **Revisión contra el mod (18/12 por la tarde)**: notas idénticas (1.081 + 236). Arreglado: la niebla (`applyY`) iba
  310 px desplazada; `camCharacters` lleva su saturación; en los iconos juntos (pasos 1214-2262) va delante Mettaton; el
  origen de los Gaster Blaster se recentra en cada fotograma (`HeatwaveBlasterSprite`). Dudoso, común a todas las de
  Dustin: el mod pone primero bloom, contraste, saturación y viñeta y luego los filtros del escenario; aquí, al revés (se
  nota en Heatwave de 1:28 a 1:43). Sin tocar porque cambia las ya revisadas. Probado tras la revisión: hasta 3:56 (677 MB),
  capturas del tutorial, la parte en blanco y negro, Mettaton y la batalla.
- **27/12/2026, lo que apuntó él**: iba lenta desde que sale Mettaton. Era `heatlight`, con 130 lecturas por píxel a pantalla completa (de la 30 en adelante no cambian nada: ahora hace 30), y después las llamas, la niebla y las ascuas, que calculaban de más. Medido a 1080p y sin tope (`-fpslog`):
  la subida, de 196 a 307 FPS; la batalla, de 113 a 156. **Lo que tarda en subir Mettaton es del mod** (116 pasos, 13 s). Las tiras de fuego con la pantalla a oscuras eran la última columna y la última fila de la cámara, vacías, que `heatwave` y `waterDistortion` enseñaban al ondular: ahora no pasan de ahí.

### Cataclysm (Gorefield)

`gorefield.py --only=cataclysm`. Escenario `gorefield-god` (`CataclysmStage.hx`, hereda de `GorefieldStage`). 7:55 a
150/180/130/195 BPM y cinco fases: cielo (Jon flota con estela → godfield-alto a los 105,8 s), castigo (164 s), lasaña
(209,3 s), Undertale (254,7 s) y rayo (371,6 s; crucifixión a los 407,5 s y BF pegado fotograma a fotograma a la mano de
ultragodfield desde los 411 s). Cada cambio de fase lleva zoom, aberración y fundido a negro. Sin cuenta atrás: el vídeo de
entrada se abre al empezar y la canción arranca cuando ya avanza (como yararara); los otros dos vídeos se precargan quietos y
van por encima del HUD.
- **Memoria** (decisión del usuario): nada se precarga con el "Change Character" de Psych; cada fase se carga en segundo plano
  (`objects/BackgroundImageLoader.hx`: decodifica en otro hilo y sube una textura por fotograma) en un hueco sin notas, y la
  anterior se libera. Pico ~640 MB en vez de ~1,9 GB. Atlas recortados; reducidos solo los que se ven pequeños (nermal-fall y
  la crucifixión x0,75, el cielo x0,77).
- Los 4 ángeles cantan con `ExtraSingers`. Shaders glow, drunk, chromaticWarp, warp y partículas (`particles.frag` arreglado
  para GLSL estricto); flechas `god` y chispazos de Godfield. Game over: godnermaldeath con la música de Godfield.
- **Transformación de godfield-alto** (revisión del usuario, 16/12/2026): en el mod el "Play Animation [0, transition]"
  iba antes del cambio de personaje y no se veía. Ahora `CataclysmStage.TRANSFORMS` la pone al nuevo personaje al
  cambiar (`specialAnim`, 1,5 s; las notas del rival vuelven a los 107,2 s). Visto en captura a los 106,3 s.
- **Cinemática a la fase final y ángeles** (revisión: "algo extraña" y "no tienen las animaciones correctas"): repasado
  contra el mod sin encontrar diferencias: mismo vídeo (`GODFIELD_CINEMATIC_2`, a pantalla completa encima del HUD,
  346,4-371,6 s; fotogramas de 5, 15 y 24 s iguales al archivo), mismos eventos de `song_events.hx` paso a paso, y los
  cuatro ángeles con las animaciones, desfases, apariciones (pasos 4868-4880) y notas del chart del mod. Falta que el
  usuario diga qué ve distinto. Segunda revisión (16/12/2026, "los ángeles también cantan; la cinemática no es igual"),
  solo leyendo código (sin compilar): comprobado de nuevo, uno a uno, el `song_events.hx` (pasos 3504, 3533, 3850, 3856,
  4312-4376 y 4868-5137), `VideoHandler.hx` (vídeo sin audio, 24,54 s, a pantalla completa en `camVideos` encima del HUD,
  destello blanco al acabar), los eventos del chart de 340 a 372 s (`Change Scroll Speed` sin tween a 4,15, cambios de
  personaje a 371,36 s), la tabla de BF pegado a la mano (`glueOffset`, 25 valores iguales), los 4 XML de los ángeles
  (animaciones, offsets, el canje izquierda/derecha de los volteados), la imagen y el XML del atlas (idénticos píxel a
  píxel) y las 56 notas de cada ángel (451,7-459 s, direcciones 0-2) contra `extra-singers.json`: todo igual. La única
  diferencia posible que queda es de latencia: el mod abre el tercer vídeo en `playNext` (VLC tarda en arrancarlo) y aquí
  está ya abierto y pausado en su primer fotograma. Para ver qué ve distinto: `-WinShots` a 346,3 / 347 / 358 / 370,8 / 371,3
  (vídeo) y 449,8 / 452 / 453,5 / 455 / 458 s con `-AnimLog` (ángeles); con `-Extra "-start 440"` basta para los ángeles. Comparado también con un vídeo del mod en YouTube ("Friday Night Funkin': Gorefield V2 -
  Cataclysm", canal Jloor): la cinemática (346-371 s), la caída, la cruz, la mano y el destello (407-412 s) y los ángeles
  (449-456 s: dormidos al esperar, ojos negros al cantar) van igual y a su tiempo. Ojo al probar: con `-start` a mitad
  de canción los shaders de la fase 5 salen quemados (no pasan los pasos que los ajustan); hay que jugarla desde el principio.
- Game over (25/12/2026, suyo: «usa al principio uno de vanilla»): el sonido de Godfield (`sounds/gorefield/gameover_god`, el mismo
  archivo del mod) suena al morir en **todas** las fases. Antes, de la segunda en adelante sonaba `fnf_loss_sfx`: `stage_gameovers.hx` solo
  nombra al primer BF, pero `lossSFX` es de `PlayState` y se queda puesto el resto de la canción.
- Sección de alma invisible (25/12/2026): la del hueco de 347 a 361 s (verde) quedaba debajo del vídeo `cinematic-2`, que está en `camOther`
  y se carga a mitad de canción. `SoulPhase.open` sube ahora la caja por encima de lo que haya (vale para cualquier canción).
- **Velocidad con tope 3,5** (él, 29/12/2026: «bajar un poco la velocidad, o al menos en las partes más rápidas»). El mod: 3,1, 3,7, 2,7, 3, 3,74, 4,1, 3,4,
  3,75 y 4,15; aquí: 2,9, 3,3, 2,7, 3, 3,35, 3,5, 3,4, 3,35 y 3,5. Las notas no se tocan. **Reejecutar el port los deja como en el mod.**
- **Lasañas negras** con el borde claro (`build_mechanics_art.charred`), las de las notas y las que distraen, y el alma roja solo con Gaster Blasters (30/12/2026, él).
- Probada entera en botplay sin errores (peor segundo 60 FPS), pausa y game over con reintentar. 16/12/2026, con la
  caché en GPU: 144 FPS (peor segundo 127), pico 1.099 MB en uso y 1.663 MB privados.

### Correcciones tras la primera prueba del usuario (18/11/2026)

- **Cámara en Gorefield y Dustin'** (y cualquier escenario sobre `CodenameStage`): los charts traen "Camera Movement"
  con un solo parámetro (`[1]`). En hxcpp, leer más allá del final del array de `haxe.Json.parse` no da `null` sino 0,
  así que el evento parecía pedir un salto o un tween de cámara, y el tween le quitaba el objetivo a la cámara, que dejaba
  de seguir a los personajes. `CodenameStage.parseParams` rellena los parámetros que faltan con `null`: ahora la cámara
  se desliza hacia quien canta como en vanilla (followLerp de Psych) y solo salta o hace tween si el evento lo pide.
- **Icono de Sans en Cornered**: `dustin.py` guardaba el icono `genocides-sans` (el del rayo del ojo) con el mismo
  nombre que `cornered-sans` y lo pisaba. Ahora son `cornered-sans` (el Sans con capucha) y `cornered-genocides-sans`.
- **Metal Sonic en Found You**: su símbolo de reposo tiene 14 fotogramas y el JSON del mod pedía 0-14 para `idle` y
  15-29 para `idle-loop`; los que sobran volvían al principio del rebote y se colaba un segundo golpe a destiempo.
  `sonic_exe.py` (`fix_indices_out_of_range`) quita los índices que se salen del símbolo: `idle` = 0-13 y sin
  `idle-loop`. Lo mismo en el `endinganim-loop` de Amy.
- **Vídeos precargados** (Cataclysm, Hakurei II y el evento de vídeo de Dustin'): pausar o mover el vídeo dentro de
  `onFormatSetup` (hxvlc lo lanza con su `textureMutex` cogido) podía bloquear el juego; se hace al final del fotograma.
- **Pantalla de carga** (`LoadingState`, fallo de Psych): los hilos sumaban `loaded++` sin candado y la cuenta podía
  no llegar nunca al total; sin pantalla de carga el juego se quedaba esperando para siempre ("no responde"). Lo
  destapó Cataclysm en la release; ahora la suma va con `loadedLock`.
- Pruebas nuevas en `run_songtest.ps1`: `-AnimLog "a,b"` (animación y fotograma de BF y del rival, y posición y
  objetivo de la cámara, en `anim_log.txt`), el resumen dice los saltos de cámara y los FPS reales por segundo.
  `-Downscroll` y, en `Main`, `-botplay` (con `-song`) y `-freeplay`.

## Pantalla de códigos (Gorefield, 05/12/2026)

Opción *codes* del menú principal (`states/CodesState.hx`), rehecha a partir del menú de códigos de Gorefield
(`data/states/gorefield/StoryMenuScreen.hx`): el panel con su pestaña, el cuadro de texto con cursor, el botón ENTER,
el temblor en rojo al fallar, la hoja con los códigos conseguidos, la tele y el fondo con glow y warp son como en el mod.
Lo que hace cada código es nuestro y está en `assets/base_game/shared/data/codes.json` (formato en la cabecera de
`CodesState.hx`): `exp` (EXP de las tiendas), `key` (llaves del mapa), `song` (desbloquea una canción oculta de Freeplay;
`CodesState.lockedCodeSongs()` la esconde hasta entonces), `image` (una o una lista seguida),
`video` (pantalla completa con la música callada; ENTER/ESC lo cortan) y `message`; `warning` = aviso antes (OK / ESC). Partida:
`gottenCodes` y `codeSongs`. Los archivos los copia `tools/ports/gorefield_codes.py` (no sobrescribe `codes.json` sin
`--force`).
Música propia: *Flower Viewing Mound ~ Higan Retour* de Touhou 9 (`music/codes.ogg`, en fundido; al salir vuelve la del
menú). La saca `tools/ports/touhou_music.py` (ver `docs/OVERWORLD.md`, "Música de Touhou").
**Los códigos de hasta el 19/12/2026, quitados todos ese día** (los de ahora se ganan con notas: `docs/specs/codes.md`). Nuestros: LASAGNA (+500 EXP),
CATNIP (llave `catnip_key`; en el mod abría Breaking Cat), TEST (canción `test`), MONDAY (mensaje). Del mod, tal cual: imágenes HUMUNGOSAURIO, PERUFIELD, PIJURRO, BUFFIELD y PENKARU (sus 4 seguidas, sin el
estado Penkaru del final) y los 23 vídeos de `CodesFunctions.meme` en `assets/videos/gorefield_codes/<código>.mp4`
(~240 MB): TANUKI, CABROS, CANDEL, MAGO, SOY NOCHE, DASITO, PEDAZO, TAEYAI, NIFFIRG, CASSETTE, ESTOY (con su aviso de
copyright), RECIPE, GOKU BLACK, CHART, RETURN, MANIAS, FREE DIAMOND, SPIDERS, SANS, JLOOR, FNF, TOP 5, PUEBLO MARRON.
Sin portar: los de canciones (TAKE ME, LYMAN, CATNIP: canciones que no tenemos), FULLCAT/RESET (progreso del mod),
CATBOT, MOUSTACHE, el código secreto de Laughter and Cries y la tele con vídeos. Pruebas (debug): `-codes [-codes-try <código>]` (lo escribe y envía solo, sin tocar la
partida) y `-mainmenu`.

## Tercera tanda (solo Freeplay, 15/12/2026)

Vs Ourple Guy (línea A) y Bikini Horrors (línea B), en semanas propias ocultas en el modo historia (p_ourple, ...).

### Ourple Guy (Vs Ourple Guy: Lore, Midnight, Dismantle, Terminated, Bite)

`python tools/ports/ourple.py [carpeta ourple] [canciones...]` (sin nombres, las 5). Semana `fp_ourple`. El mod es Psych 0.6
compilado en `VsOurpleGuy.exe` y su código no es público: lo que hacía el exe se rehízo en `OurpleStage.hx` (base de los
cinco escenarios `ourple-lore`, `ourple-jrs`, `ourple-dismantle`, `ourple-terminated`, `ourple-bite`) a partir de sus
imágenes y de las cadenas del exe; el resto son los Lua del mod adaptados a Psych 1.0 (`stages/ourple-*.lua` y, los eventos
y scripts de cada canción, en `data/<canción>/`).
- **HUD, comparado con el exe desmontado (30/12/2026, él: «las barras de vida de Ourple Guy no son fieles»)**. El mod lleva dos: el pixel (`pixelHUD`), solo si el escenario pide
  `isPixelStage`, y el normal. **Los cinco escenarios lo llevan a `false`**, así que lo que se ve en el mod es siempre el normal; aquí cuatro canciones salían con el pixel. Ahora (`OurpleStage.styleHud`):
  contorno a mano de 550×30 con el relleno de los colores de cada uno, una pizza detrás de cada icono, **iconos fijos en las puntas** (no siguen a la vida), cinco estrellas que se encienden según el
  `starCheck` del exe, «Score:» y el número arriba, y la barra de tiempo de cada canción con su marco encima. Flechas y notas a precisión normal (`images/ourple/NOTE_assets`), con sus chispas
  (`ourple/noteSplashes`); la calificación sale junto al icono de la derecha, sin números de combo, y es dorada (`ourpleUI/sick100`) mientras todo sean SICK. La cámara se inclina 5 px hacia la nota.
  Presentación, la de por defecto (`songcard.json`, `jukebox`; él, 30/12/2026), también en Bite.
- **Eventos del exe**: `tweenZoom` ("zoom,tiempo[,se queda]"), `setNotePosition` (`swap`/`middle`; no con la carta morada),
  `PlayVideoSprite` (precargado y quieto en el segundo 0, encima de todo), `dismantledShader` (`crtmatrix.frag`), mosaico
  (`mosaic.frag`, ligado al sprite `pixel` del Lua) y `beatsPerZoom` (golpe de cámara cada N pulsos; lo cambian los charts
  con "Set Property"). Para los Lua del mod, `hudAssets` y `stars` como en el exe.
- **Personajes** con prefijo `ourple-` (`ourple-bf`, `ourple-freddy`, `ourple-mark`...: `freddy` o `foxy` chocarían con otro port), cambiados también en los charts, los "Change Character" y los Lua (`rename_characters`: solo donde son personajes; los sprites de Dismantle y los valores de los eventos `'` de Bite siguen igual). Los iconos, `icon-ourple-*`.
- **Adaptación de los Lua** (`fix_lua`): clases de Psych 1.0, `camFollowPos` → `camFollow` (+ evento `ourpleSnapCamera`
  donde el mod fijaba la cámara de golpe, en Terminated), rutas `ourple/...`, fuentes renombradas.
- **Lore**: el game over de Ourple Guy (resorte) va fijo en pantalla a zoom 0.8 como en el mod.
- **Dismantle**: vídeo de entrada (32 s) con el HUD fundiéndose después; niños, animatrónicos que caminan y mueren, mosaico,
  CRT y resorte con "liveleak". Desde el 29/12/2026 (él), flechas que se mueven, suaves y a compás (`OurpleStage.danceDismantle`, `ArrowMods`): ondulan en las estrofas, la fila se mece en el estribillo y
  en el último, y botan con cada animatrónico. La carta y el bloque morados las dejan quietas.
- **Terminated**: intro de la tele, tres puntos de vista (pov1-3, con cambios de personaje), fuego, cutscene, susto con CRT
  y el bebé; game over falso del mod (fuego, 1 s) antes del de verdad. `terminated.mp4` (solo historia) no se usa.
- **Bite**: oficina de FNAF con puertas y luces con el ratón (decorativas, como en el mod), nariz de Freddy, interfaz de
  YouTube (barra roja hecha con dos sprites, tiempo, puntos, estrellas, anotación con créditos), "Power left" = vida,
  intro (portada, periódico, "12:00 AM") que se salta con Esquivar (ESPACIO) o el botón de saltar (**solo la intro**: sin el "+10 s"
  del mod; probado con `-Press "dodge@3"`: sigue en el segundo 11), 6 AM al final. El ratón solo se ve en Bite
  (`OurpleStage.destroy` lo oculta al salir).
- **Game over**: el de Psych 1.0 llevaba la cámara a `cameraPosition` del muerto; aquí, al centro del personaje, como en 0.6.
  En Psych 1.0 los Lua siguen corriendo en el game over con PlayState de fondo: el script pone `if inGameOver then return
  end` al principio de cada `onUpdate`/`onUpdatePost` de los escenarios y del evento Cinema (si no, errores en cada
  fotograma), y en Bite el muerto (`bf-dead`) se oculta con `setPropertyFromClass('substates.GameOverSubstate',
  'instance.boyfriend.visible', false)` (en 1.0 `setProperty('boyfriend...')` toca al de PlayState).
- **Memoria**: los atlas grandes se recortan a lo dibujado sin perder calidad (`texture_fit.fit_sparrow`, factor 1:
  animatronics 8192² → 7884×7045, guy, DJbonnie, DJfoxy, die). El CRT de Dismantle se compila al empezar (tapado por el
  vídeo) para no dar un tirón a los 99 s.
- Diferencias a propósito: sin la pausa propia del mod (`newpause`), sin las versiones `-png`, sin el shader VHS de
  Terminated (no se usaba), avisos del Lua de Terminated arreglados (`'empty'` → `'emptytv'`, fuera el tween del fuego ya
  borrado), "Power left" en enteros.
- Probadas enteras en botplay sin errores, con pausa y game over con reintentar (peor segundo / pico de memoria en uso):
  Lore 123 FPS / 789 MB, Midnight 134 / 497 MB, Dismantle 41 (a los -2,2 s, el CRT tapado por el vídeo) / 1.006 MB,
  Terminated 54 (al empezar) / 644 MB, Bite 99 / 1.339 MB. El game over de verdad de Terminated sale en negro, como en el
  mod (su game over falso deja `camGame` a alpha 0).
- Pendiente de prueba a mano: el ratón de Bite (puertas, luces, nariz, pausa, saltar y sonido).
- **Revisión del usuario (16/12/2026)**:
  - Barra de vida: los rellenos de `objects/Bar` se hacían al tamaño de la barra de Psych (601×19) y, escalados al marco del mod, su recorte (en píxeles de la imagen) solo pintaba 2/3;
    `OurpleStage.styleHud` los rehace a su tamaño.
  - Terminated: mientras canta GF (notas del jugador con `gfNote`: sus secciones y "GF Sing") las flechas del jugador y
    las del rival cambian de lado (0,35 s, desde 0,6 s antes de su primera nota hasta medio camino a la siguiente de BF).
    No con la carta morada ni con middlescroll.
  - Bite: Markiplier va en su propia cámara entre el HUD y camOther (copia la de juego): encima de las flechas y del negro de
    las 6 AM, que ya no lo tapa.
  - Probadas enteras en botplay sin errores: Terminated 63 FPS el peor segundo (al empezar) / 481 MB; Bite 139 / 682 MB.

### Bikini Horrors (Powerscaling, Paracetamol, Rempalago, Trick or Trouble, SteamUnlocked, Barnacles, Miles de Likes, Pop-a-Corn, Sorry Missclick, Flintstone)

`python -I tools/ports/bikini_horrors.py [--only=a,b] [--register]` (mod de Codename Engine en `sponge/mods/bikini-horrors`).
Semana `fp_bikini_horrors`. Base común `BikiniStage.hx` (hereda de `CodenameStage`) para todas las canciones del mod; cada
escenario es una clase propia: `PowerscalingStage` (`bikini-bob-cave`), `ParacetamolStage` (`bikini-paracetamol`),
`RempalagoStage` (`bikini-karate`), `TrickOrTroubleStage` (`bikini-tot`), `SteamUnlockedStage` (`bikini-basement`), `BarnaclesStage` (`bikini-gacha`), `MilesDeLikesStage` (`bikini-bite`),
`PopACornStage` (`bikini-circus`), `SorryMissclickStage` (`bikini-missclick`) y `FlintstoneStage` (`bikini-flintstone`). Configuración de cada canción en `data/<canción>/bikini.json` (la escribe el script).
- **Lo común del mod** (`BikiniStage`): HUD (`objects/BikiniHUD.hx`: textos "Score/Misses/Accuracy" con KrabbyPatty, letra
  de nota coloreada y calificaciones con la animación del mod, sin las de Psych), pausa propia (`substates/BikiniPauseSubState.hx`:
  Bob en el sillón, la libreta con la descripción de la canción que se escribe palabra a palabra y su música), game over con
  sus sonidos (o un vídeo: `BikiniVideoGameOver`, Paracetamol), cámara que se asoma 15 px y se inclina hacia quien canta,
  título de ventana de cada canción (se restaura al salir), letras ("Lyrics", en inglés; mientras hay una en pantalla el
  "BOTPLAY" de Psych, que cae en el mismo sitio, se oculta), vídeos precargados ("VideoSprite"),
  y los eventos del mod: Change HUD Alpha, Screen Coverer, Cinematic Bars, Bloom/Contrast/Saturation Effect (shaders
  `bikini-*.frag`), Screen Vignette, Set Default Cam Zoom, CameraSpeed, Stop Play Tweens y HScript Call. "Change Character"
  pone al nuevo donde estaba el viejo (como el evento del mod). Sin cuenta atrás: rótulo (`songcard.json`).
- **Para portar otra canción del mod**: basta una entrada en `SONGS` del script con su `stage_func` (imágenes del
  escenario) y una clase `<X>Stage extends BikiniStage` con `songStep` y, si el mod llama funciones del escenario con
  "HScript Call", `scriptCall`. Las strumlines extra se declaran con `extra_lines` (gf o un hueco con su pool de personajes).
- **Personajes sin precarga** (`lazy_chars` en el script; `objects/LazyCharacters.hx`): el "Change Character" de Psych crea
  al empezar todos sus personajes y no suelta ninguno (Trick or Trouble lleva 14 y SteamUnlocked 20). Con `lazy_chars` el
  script los escribe como "Bikini Change Character": 12 s antes de cada cambio las imágenes del personaje se decodifican en
  otro hilo (`BackgroundImageLoader`, como Cataclysm) y suben a la gráfica solo en huecos sin notas del jugador; en el
  evento, el "Change Character" de Psych (ya con las imágenes en caché) y fuera los personajes que no vuelven en 20 s
  (`KEEP_MS`; si vuelven más tarde, se cargan otra vez 12 s antes).
- **Poses** (`<char name="...">` del XML del escenario): el script usa su escala y su `camxoffset`/`camyoffset` para el
  personaje y guarda su sitio en bikini.json ("poses"); al cambiar de personaje va ahí en vez de donde estaba el viejo
  (como `applyCharStuff` del mod). "cnScales" guarda la escala de Codename para `setCnScale` (`scale.set` del mod).
- **Screen Coverer**: un solo rectángulo que cada evento cambia de cámara, como el script del mod (Trick or Trouble lo pone
  en negro sobre camGame y lo quita con un evento sobre camHUD).
- **Memoria**: `BikiniStage` enciende `Paths.forceGPUCaching` mientras existe: cada imagen va solo a la gráfica aunque la
  opción "GPU Caching" esté apagada (con ella apagada ocupaba dos veces). SteamUnlocked pasó así de 2,05 a 1,44 GB en uso.
- **Texturas**: imágenes sueltas recortadas a lo dibujado y reducidas solo hasta la resolución a la que se ven (bikini.json
  "textures"; `BikiniStage.setFitScale` las coloca igual), atlas con `texture_fit.py`.
- **Powerscaling**: cueva con Bob volando, viñetas de cómic en su cámara, el espacio con capas que se mueven (setSpaceSpeed),
  pelea final; vídeo `tortilla_de_overdue`. El `FlxTween.quadOut` del mod (no existe) va lineal. **Patricio, el del fondo, se mueve** (él, 30/12/2026: salía quieto en su primer dibujo; su atlas se llama `idle` y no se le estaba dando esa animación).
  Desde el 30/12/2026 ya no hay puñetazos ni nada con ESPACIO (él): en su lugar, tramos sin cura y tramos en los que la vida baja sola (`docs/specs/songs.md`).
- **Paracetamol**: bloom al ritmo, Perlita, el portátil rojo, los antibióticos al azar (`antibioticos.json`), letras de
  apendicitis, pilares, pantalla partida, susto, pilares que se mueven con la cámara temblando; 1 de cada 12 veces, si ya
  hay puntuación, "shiny" (shader yellow). Game over: el vídeo de créditos (reintentar lo corta). Diferencias a propósito:
  la ventana no se pone sin bordes ni a pantalla completa (pasos 1168-1640) y el portátil enseña siempre su imagen (el mod
  enseñaba el fondo de escritorio del jugador).
- **Rempalago (6 teclas)**: desde el paso 1841 el jugador pasa a 6 flechas (piel `bikini/notes/rempalago`, sin chispazos) y
  a los controles `note6k_*` (Opciones > Controles > "6 KEYS": S D F J K L, y las flechas para las 4 de siempre); salen
  los rótulos con las teclas y, si no se ha pasado la canción, "SET YOUR KEYBINDS". Las 107 notas de los carriles 4 y 5
  llegan en el 0 y el 1 con el tipo "Extra Lane" y el escenario las devuelve a su carril (StrumNote nuevas para la 4 y la
  5; ver `docs/specs/engine-changes.md`). El bot las toca como las demás. Las filas de flechas van en cámaras propias como
  en el mod. Zarrior de noche y El Espíritu cantan con Zarrior. Mattpants (GF de Psych) tiene en el mod su propia fila que
  se turna con la de Shaggy: aquí, en esos ratos (pasos 443-737, 890-1057, 1585-1841), sus notas van a la fila del rival
  ("GF Sing") y las de Shaggy a cantante extra; fuera, Mattpants canta con `ExtraSingers`. Icono y color del rival cambian
  como en `health_bar.hx`. Desde el 1825 las notas del rival tiemblan la cámara y quitan vida (`drainHealth`, nunca por
  debajo de 0,32). Carta morada: las 6 flechas del jugador en su sitio desde el principio y sin deslizarse, y las del rival a los lados
  (como el middlescroll de Psych) para no pisarlas. Diferencias a propósito: una sola fila para Shaggy y Mattpants
  (se turnan saliendo y entrando), siempre con las 6 teclas (sin la opción "sin mecánicas" del mod), y la coletilla en
  español de la descripción de la pausa, en inglés ("Fernando, open up Tenkaichi!", `description_fix` del script).
- **Trick or Trouble**: Slendy Bob, Horror Bob, Dumped, Squidward, Plankton y Horror Bob final contra SpongeWarlord (14
  personajes, sin precarga). Tres actos con sus rótulos, la casa en azul, la luz, el reloj, Plankton cruzando y el final en
  el cielo con Horror Bob volando ("yo soy el elegido", el alma de Bob). HUD propio en su cámara: barra de vida recortada,
  barra "ulti" que se llena en 396 s desde el paso 448 (llena: marco con fuego) y textos con Unutterable. Semáforo (pasos
  3536-4416): rojo, amarillo y una ventana de 0,75 s para esquivar con la acción `dodge` (ESPACIO) desde 2 pasos antes del verde; si no,
  −1,4. Con botplay esquiva solo a mitad de la ventana, salvo que se pulse a mano durante ese semáforo (manda lo pulsado).
  GhostNote (−0,3) y HorrorNote (−0,5), con su piel: no hay que tocarlas, el bot las deja pasar, dejarlas pasar no es fallo
  y con la carta azul no quitan vida. Ojos en el HUD, contador de víctimas, letras, vídeo de entrada
  (`helados_y_gacelas`) y game over con el vídeo de créditos. Título "selected room: a". La descripción de la pausa dice
  "henchmen" (el mod, "kasekuaces").
- **SteamUnlocked**: Cristobal contra Isaac. El mod carga 3,7 GB de imágenes; aquí cada imagen va reducida al zoom de su
  parte (`BASEMENT_IMAGES` y el zoom de cada personaje) y `SteamUnlockedStage` carga cada parte del escenario en otro hilo
  un rato antes y la suelta al acabar (`PHASES`: sótano, glitch, transición, lluvia, POV, pixel, vacío y lluvia otra vez).
  5 corazones en vez de la barra y las flechas del rival ocultas (como el mod). Batalla (pasos 1752-2264): Isaac se mueve
  con las acciones de nota (Controles) cuando no canta; filas y columnas con aviso de 0,75 s y golpe de 0,3 s, −0,5 por
  golpe y 0,5 s de invulnerabilidad; mientras se mueve, las flechas no son notas (sin "ghost tapping" no cuentan como
  fallo). Con botplay se aparta solo al punto libre más cercano al que llega sin cruzar una fila o columna a punto de
  golpear, salvo que se pulse a mano; `-nododge` (pruebas) lo deja quieto. Notas decorativas por el fondo (pasos 700-940)
  en una cámara con fishEye, glitch y pixelado (shaders `bikini-glitching`, `bikini-isaacPixelate`, `bikini-fishEye`),
  POV con columnas en bucle, vacío con Meat Boy, el castillo y Galaga cantando (`ExtraSingers`), "steam"
  con el vídeo de fondo y 4 vídeos. Título "isaac-ng". Diferencias a propósito: la lluvia al 5 % de los primeros minutos
  (era para precargarla) no está, y el vídeo de fondo solo suena en su parte.
- **Barnacles** (18/12/2026): Barnacles contra Rainbow Dash, con Sans de GF de Psych (su strumline oculta canta con
  `extra-singers.json`). Escenario "a" del mod (`bikini-gacha`, `BarnaclesStage`). Vídeo de entrada de 24,5 s (evento
  VideoSprite en el 0) bajo el HUD oculto y una pantalla en negro que se funde en el paso 8; el HUD vuelve con un flash a los
  24,5 s. La habitación gacha hasta el paso 445; después la biblioteca (tres capas de 6236x4060 reducidas a 0,78:
  `bg_barnacles1` detrás de los personajes, `bg_barnacles2` y `fg_barnacles` delante), vacía en 1226-1769 (la de delante
  desde el 1230) y otra vez desde el 2277; Sans se esconde en el 1226 hasta su cambio a blanco y negro. 20 personajes
  (Barnacles y Sans "crashout" son de 8192x8192: 256 MB cada uno sin reducir), sin precarga (`lazy_chars`). Fuego del final
  (paso 3469): `roaring_flame_cut.frag` (`bikini-roaringFlame.frag`) en una caja de 5520x1700 con `intensitiy` 6 y `zoom` =
  1 / (ancho de la ventana / ancho del juego), como `a.hx`; sin shaders no sale. **Final**: en el paso 3820 (a 3,7 s del fin
  de la música) el mod cambia a `BarnaclesCutscenesState`, que pone al azar uno de 14 vídeos a pantalla completa y vuelve al
  menú. Aquí `BarnaclesStage.endCutscene` (`setEndCallback`; el paso 3820 llama a `finishSong`) pone el vídeo con
  `play.startVideo` (`assets/videos/barnacles/end/<1-14>.mp4`, se salta manteniendo ESPACIO) y, al acabar o saltarlo, el
  final normal de Psych (guarda la puntuación, EXP, vuelta al mapa o a Freeplay). Los 16 vídeos (1920x1016 y 1920x1080) pasan
  a 1280x720 con los mismos fps a como mucho el 80 % del bitrate original (`reencode_if_big`); el de entrada, de 0,7 Mb/s,
  no crece. Game over: el vídeo de créditos (`credits`, como Paracetamol). Título de ventana "DO NOT OPEN!!!!!!!!!!".
  Diferencias a propósito: el vídeo del final se puede saltar y la puntuación se guarda después del vídeo (en el mod, en el
  paso 3816, antes). Sin mecánicas de juego.
  El fuego, corregido el 29/12/2026: el shader mide con el tamaño de la imagen de su caja (5520x1700) y la nuestra es de 1x1 estirada, así que desde el 277,7 salía un ruido pardo por toda la pantalla. Las
  medidas van ahora escritas en el shader (`FLAME_BOX` en `tools/ports/bikini_horrors.py`).
  La viñeta («Screen Vignette») va **por delante de las flechas** y por detrás de la barra de vida (`create` de los scripts, entre `strumLines` y `healthBar` en el `PlayState` de Codename): sin eso, el contraste y el brillo
  del HUD las dejan casi blancas desde el 47,5. Medido con la V4 del mod.
- **Las cuatro del 18/12/2026 por la noche** (Miles de Likes, Pop-a-Corn, Sorry Missclick y Flintstone) estrenan en el script
  opciones que las de antes no llevan (así no cambian):
  - `reverse_ties`: los eventos del mismo instante, del último al primero del chart, que es como los lanza Codename (ordena de
    mayor a menor tiempo sin mover los iguales y los saca por el final con `pop()`). Se nota en Flintstone (a los 21,9 s el
    chart pone la saturación a 1 y a 0,1 a la vez) y en las letras de Sorry Missclick. Las canciones viejas siguen con el
    orden del chart y "Change Character" delante. Desde el 29/12/2026 la llevan también Barnacles, Powerscaling y Pool-Parti (en Barnacles, un subtítulo salía blanco en vez de amarillo: su color llegaba después
    que él). Es del motor (`PlayState.hx` de Codename: `events.sort` descendente y `events.pop()`), así que vale para **todas** las canciones de Codename (las que van sobre `DustinStage` ya lo hacen al empezar, `codenameEventOrder`). Desde el mismo día la llevan
    también las otras tres donde se notaba: Trick or Trouble (0,8 s: la primera letra salía blanca y es cian), Mondaylovania (de 81,3 a 104,5 s, el bote de la cámara iba a 2,6 y es 1,4) y Paracetamol (de 13,2 a 19,7 s, la cámara apunta al personaje 2,
    no al 0). Miradas las demás de Bikini Horrors y las cuatro de Gorefield, ninguna otra tiene dos eventos a la vez que se pisen.
  - `start_pose`: el personaje del principio también va a su `<char name>` del XML (antes, solo tras un "Change Character").
  - `posed` en `extra_lines`: cada personaje de una strumline extra va a su pose, el que entra lo hace con su propio alfa (el
    evento del mod cambia de instancia, no copia el alfa) y las strumlines sin notas también bailan; las notas cortan sus
    animaciones especiales salvo las LOCK (`ExtraSingers.isLocked`).
  - `note_skin`: piel propia de las flechas (Flintstone).
- **Miles de Likes** (`bikini-bite`, `MilesDeLikesStage`): Jose Juan grabándose en un FNAF contra Bobby, Bobnie, Piss Bobby y
  Gary (cuatro strumlines con las flechas ocultas). Cámara fija; el jugador va solo, en el centro y con las flechas a 1,2 de
  separación. Sin barra de vida, iconos ni textos (la vida cuenta igual): en su lugar, la barra de YouTube (cámara propia por
  encima del HUD) con el tiempo de la canción. Puertas que bajan en 4 pasos, monitor de las cámaras, "josejuanlike" en el HUD,
  susto de Bobby (`bobscare`) en 34 pasos sueltos, los de Piss Bobby y Gary y el "win" del final. Ocho atlas de 8192 o 4096 px
  reducidos a lo que se ve a zoom 0,56. Game over: `CALLATEMIERDA`. La descripción de la pausa y el título de la ventana, en
  español como en el mod.
  El letrero de acierto va **por detrás de las flechas** (29/12/2026): Codename añade el `comboGroup` antes que las filas. Lo hace `BikiniHUD` para todas; se nota aquí y en el tramo centrado de Sorry Missclick, donde caen en el mismo sitio.
- **Pop-a-Corn** (`bikini-circus`, `PopACornStage`): Popbob contra Pomni en el circo digital; entre los pasos 800 y 1474, la
  escena de Banshi (siete capas "luther"). Cainephanes (strumline sin notas, solo "Play Animation") baja en el 664 y flota;
  Cathy canta al 70 % al final; Kevin, Temubob, Bobdoll y Bashiro entran por pasos. Shaders: `crt` en el juego y el HUD
  (`bikini-crt.frag`, con `iView` como `bikini-splitScreen.frag`: si no, el televisor se descolocaba con la cámara inclinada) y
  `glitching` en las ocho capas del circo y Cainephanes (pasos 1888-2319, fuerza al azar cada 0,1 s; por eso esas capas van
  reducidas pero sin recortar: el shader las corta en franjas de la imagen entera). Reloj con la fecha y la hora de verdad del
  ordenador, como el mod (que tenía una opción de privacidad para poner una fija). Game over: `credits`.
  Los filtros de la cámara van por orden de aparición en el chart (Bloom, Contrast, Saturation), no al revés: con la saturación delante, el tramo apagado (232 a 266 s) salía oscuro y verdoso en vez de pálido
  (29/12/2026). El desdoble de color de `glitching` sale verde y magenta aquí y rojo y celeste en el vídeo: es la misma cuenta, y depende de la tarjeta gráfica.
- **Sorry Missclick** (`bikini-missclick`, `SorryMissclickStage`): Among Bob contra Among Boy, con Among Girl de GF de Psych.
  La tripulación con sus recorridos (`missclick.hx`; el capitán, con la segunda de sus dos definiciones, que es la que
  valía), reunión con chat entre los pasos 976 y 1406 (sin HUD; el vaso de Bob sube con cada nota a la izquierda), vuelta de 360°
  de la cámara en el 1252, sabotaje (rojo en MULTIPLY cada 16 pasos) y DEFEAT. Al azar, Smallbob y Holabob o Josuke y el demonio
  (pruebas: `-missclick hola` o `-missclick demon`). `notechart.hx`: las flechas del jugador al 75 % del ancho y cada 116 px;
  desde el 1406 botan cada 4 pasos y en los 1766-1774 pasan al centro mientras las del rival se van (con la carta morada,
  quietas). Las notas largas, opacas como en el mod, y 8 notas `InvisNote` del rival que no se ven. Tres vídeos
  (`brovoteoutskull`, `amongusviralscene`, `stabkiller`). Game over normal del mod.
- **Flintstone** (`bikini-flintstone`, `FlintstoneStage`): pixel art a zoom 2 sin suavizar ni reducir. Patchy contra SpongeBob
  (0), Gargar y Burbuja (3) y el Holandés (5); la tele (2) cae del cielo en el paso 1217, se vuelve DVD en el 1372 y canta las
  255 notas `dvdSings` del jugador. Piel `bikini/notes/flintstone` a escala 2, cada 110 px desde x 32, dentro de un marco con la
  barra de vida (relleno recortado de 0,5 % en 0,5 %); la barra y los iconos normales no se ven. El decorado va en `bgCam`, una
  cámara debajo de `camGame` (transparente), para ondularlo en verde con `holandesShader` (paso 3344); `greenPixel` ("modo Game
  Boy", HScript Call) va en las tres cámaras. Barro (`createMud`, tres veces: manchas en el HUD al 0,9 que tapan media pantalla, 5 s enteras y
  4 s escurriéndose). El pitido de poca vida (`Voicesbeep.ogg`) va como
  `Voices-Opponent.ogg` y suena al 0,7 por debajo de media vida. En el paso 4520 el mod cambia a `AfterFlintstoneState` (el
  vídeo "ME VOY"): aquí `endCutscene`, como Barnacles.
- Barnacles probada entera en botplay sin errores (18/12/2026): 144 FPS de media, peor segundo 96 FPS (en la carga), pico de
  memoria 733 MB en uso (1.144 MB privados); con el final (`-start 296`: vídeo al azar y vuelta a Freeplay) 849 MB; muerte en
  el segundo 60 con el vídeo de créditos y reintento; downscroll bien; 22 capturas de ventana mirando cada fase (intro,
  gacha, biblioteca, fondo vacío, blanco y negro, crashout, fuego del final).
- Esas cuatro, probadas enteras en botplay sin errores ni fallos (18/12/2026), a 144 FPS de media. Pico en uso (privados) y
  peor segundo: Miles de Likes 659 MB (1.010) y 139 FPS; Pop-a-Corn 625 (1.166) y 89, en la carga; Sorry Missclick 904 (1.519)
  y 83 (en la primera pasada, un bajón suelto a 32 en el 138 que no se repitió); Flintstone 821 (1.015) y 119. Unas 175 capturas de ventana mirando cada fase, las dos ramas de Sorry Missclick, la carta
  morada, downscroll, el game over en vídeo con reintento, la pausa y el vídeo final. Con `-start` por en medio, Sorry Missclick y
  Flintstone pueden enseñar cosas de antes fuera de sitio (los pasos saltados corren de golpe): mirarlas desde el principio.
- Las cinco primeras, probadas enteras en botplay sin errores (peor segundo: Powerscaling 62 FPS, Paracetamol 74 y SteamUnlocked 56, en la
  carga; Rempalago 111, sin fallos en los carriles 4 y 5; Trick or Trouble 101), pausa y game over con reintentar. Pico de
  memoria en uso: Paracetamol 948 MB (antes 2,2 GB: lleva también `lazy_chars`), Trick or Trouble 903 MB y SteamUnlocked
  1.444 MB. Título de ventana "postroff" en Rempalago.
- **Revisión del usuario (16/12/2026)**:
  - Rempalago: con "Alt Animation Toggle" la nota canta su "-alt" solo si quien canta la tiene (`CodenameStage.hasAltSing`,
    como Codename): Shaggy y Mattpants de noche (ronda 2, desde el paso 3035) no tienen "-alt" y se quedaban quietos. Las
    largas de los carriles 5 y 6 (amarillo y rosa de la piel, cuyo trozo mide 5 px de alto y no 58) se reescalan a la
    altura del trozo original: antes eran rayitas sueltas. Sigue apuntada como futuro jefe de W8, sin ponerla en el mapa.
  - Trick or Trouble: la ventana para esquivar se abre 2 pasos antes del verde y dura 0,75 s (en el mod, 1 paso y 0,45 s).
    Avisos en inglés la primera vez de cada cosa en cada intento: en el primer rojo, junto al semáforo, "WHEN THE LIGHT
    TURNS GREEN / PRESS <tecla> TO DODGE!" (la tecla de la acción `dodge` en Controles), que pasa a "PRESS <tecla> NOW!" al
    abrirse la ventana y se va al esquivar o fallar; y "DON'T HIT THESE!" junto a la primera GhostNote y la primera
    HorrorNote que entran en pantalla. El vídeo de entrada (`helados_y_gacelas`, 38,6 s) suena con la canción y es parte de
    ella: no se puede saltar.
  - SteamUnlocked: en la sala, `moveleft`/`moveright` al derecho (el mod los pone al revés porque allí Isaac sale volteado).
    Corazones con las cartas (`CardLife`, ver `docs/specs/cards.md`). Isaac ángel (`su-isaac-sad2`) canta con el jugador
    en los pasos 2788-2908 (el mod lo mete en su strumline) y no se oculta después. `setCnScale` emula el `updateHitbox` de
    Codename (la cámara se mueve (s − 1) × fotograma / 2; el dibujo no, corregido el 29/12/2026) y, con `persistentChars` (solo esta canción), cada
    personaje vuelve con la escala, el sitio y la cámara con que se fue, como las instancias precargadas del evento del
    mod: Cristobal en el epílogo (normal y glitch a 1,25 en 1666,1300) y Bob gigante al final (escala 4 y su cámara).
    Con `persistentChars` el nuevo sale además con su propio alfa (1 la primera vez, o el que tenía al irse), como en el
    evento del mod: el "Change Character" de Psych le pasaba el del anterior y por eso Isaac steam (269 s) y aura-monster
    (322 s), los dos con alas, heredaban el 0 del fundido del paso 2799 y no se veían.
  - Paracetamol: las pantallas múltiples (pasos 2160-2390) salían más grandes que la vista y con franjas negras entre
    ellas. OpenFL agranda un 25 % la textura del filtro de la cámara en cuanto la cámara ocupa un poco más (al girarse
    0,3° hacia quien canta) y ya no la encoge, así que el shader repartía más que la pantalla. `bikini-splitScreen.frag`
    recibe ahora el tamaño de la vista (`iView`, que `ParacetamolStage.update` pone en cada fotograma) y reparte solo
    esa parte. Otros shaders de cámara que usen coordenadas de 0 a 1 se descuadran igual si la
    cámara se inclina: la tele de Pop-a-Corn (`bikini-crt`) y el ojo de pez de Pool-Parti (`bikini-fishEye`, 462,5 a 463,7 s,
    arreglado el 29/12/2026: salía descentrado, con arcos negros y la roca cortada) reciben también `iView`. SteamUnlocked usa el
    mismo ojo de pez en una cámara que no se inclina: sin `iView` hace la cuenta de siempre.
  - Pruebas (con el bot, capturas, pausa y game over con reintentar en las seis): Paracetamol entera, peor segundo
    88 FPS, pico 1.002 MB en uso; SteamUnlocked entera (antes del arreglo del alfa), 70 FPS y 1.463 MB (con `-start` y
    reintentar sube a 2.041 MB: se carga todo de golpe); Rempalago 136 FPS y 771 MB; Trick or Trouble 992 MB.

### Bikini Horrors: cómo se juega, motor contra motor (29/12/2026)

Vale para las once, porque está en `BikiniStage` y `BikiniHUD`. El mod corre sobre **Codename Engine 1.1.0-rc1 con API_VERSION 3**, que juega distinto del de Gorefield y del de Dustin'. Los números, en `BikiniStage.RULES`; `-oldfeel`, lo de antes.

| Qué | En el mod | Antes, aquí | Ahora |
|---|---|---|---|
| Sick / Good / Bad / Shit (ms) | 37,8 / 75,6 / 113,4 / 180 | 45 / 90 / 135 / 167 | Como el mod |
| Precisión por nota | 1 / 0,75 / 0,45 / 0,25 | 1 / 0,67 / 0,34 / 0 | Como el mod |
| Vida por acierto (de 0 a 2) | Sick +0,023; Good +0,015; Bad, nada | +0,02, todas | Como el mod |
| «Shit» | Es un fallo: −0,05 y rompe el combo | Curaba | Como el mod |
| Vida por fallo | −0,0475 | −0,1 | Como el mod |
| Largas: soltar | Se pierde lo que quede: un fallo de −0,1425 | Un fallo de −0,1 | Como el mod; aguantarlas cura |
| Notas contra la música cuando bajan los FPS | Siguen a la música | Se quedaban atrás | Siguen a la música |
| Golpes de zoom | Multiplican el zoom sin moverlo, sin tope | Se sumaban y dejaban de verse con zoom de más de 1,35: en Trick or Trouble y Flintstone no había ninguno | Como el mod (`bopOn`, `bopOff`; `bopCams`, las cámaras que lo llevan) |
| Cifras del combo | No salen, ni «combo» | Salían | Como el mod |
| Texto de fallos | «Combo Breaks» | «Misses» | Como el mod |
| Barra de vida | Al 90 % del alto (648), con los iconos centrados en el relleno | 7 px más arriba | Como el mod |
| Chispas | Las de fábrica del motor, a 0,6 | Las de Psych | Como el mod (`bikini/splashes/default`; las que traen piel propia, la suya) |
| Filas de flechas | Centradas en 1/4 y 3/4 de la pantalla | 4 px a la izquierda | Como el mod |
| Velocidad de la cámara («CameraSpeed») | Cambia al instante | Un fotograma tarde: si a la vez cambiaba el foco, saltaba con la velocidad vieja | Como el mod |
| Notas largas | A 0,6 hasta el primer «Change HUD Alpha»; desde ahí, opacas | Siempre a 0,6 | Como el mod (`CodenameStage.solidHolds`) |
| Cara de los iconos | Por la vida de cada fotograma (`HealthIcon.update`) | Solo al cambiar la vida: tras un cambio de personaje, quien iba perdiendo sonreía hasta la siguiente nota | Como el mod (`BikiniHUD.updateFaces`; Gorefield ya lo hacía) |
| Capas del HUD | Letrero, flechas y notas, viñeta y letras, y encima la barra de vida, los iconos y los textos | La barra debajo de las notas, y el letrero y la viñeta fuera de su sitio (la viñeta, detrás de las flechas) | Como el mod |

**Capas del HUD.** En `PlayState.create` de Codename el `comboGroup` va antes que las filas; luego llega el `create()` de los guiones (la viñeta de «Screen Vignette», las letras) y al final la barra, los iconos y los textos. Aquí lo ponen `BikiniHUD` (el letrero),
`BikiniStage.raiseHud` (sube `uiGroup` por encima de `noteGroup`) y `addUnderHud` (lo que en el mod crea un `create()`: queda por debajo de la viñeta o, si no hay, de la barra). Se nota donde hay viñeta: las flechas de los lados salen oscurecidas, como en el
vídeo (Barnacles, Paracetamol, SteamUnlocked). Los corazones de SteamUnlocked también quedan bajo la viñeta, y así están en su vídeo. En **Rempalago** las notas sí pasan por encima de la barra: sus filas van en cámaras propias sobre el HUD, como en `karate.hx`.

**El letrero con 6 teclas** (Pop-a-Corn desde 134,2 s, Paracetamol desde 130,4) es cosa nuestra, porque en el mod no las hay: la fila ancha tapaba medio «SICK!!». Mientras están las seis, `BikiniHUD.sixGap` da el hueco entre las dos filas, y el letrero va centrado en él y encogido lo justo (unos 60 px a la
izquierda y a un 72 %). Rempalago, que trae las suyas, se queda con el sitio de su guion.

**Largas opacas.** «Change HUD Alpha» da a todas las notas, colas incluidas, la opacidad que pide, y con eso se pierde el 0,6 de fábrica para lo que queda de canción. En el vídeo de SteamUnlocked la cola se transparenta a los 14 y 30 s, y a los 45 y 126 tiene
el mismo rojo sobre fondos distintos. Desde qué segundo: Barnacles, Paracetamol y Pool-Parti, el principio; Trick or Trouble, 0,8; SteamUnlocked, 30,2; Pop-a-Corn, 104,7; Powerscaling, 105,1. En Sorry Missclick ya lo hacía su guion, y las otras tres no usan el evento.
En Friday Night Dustin' no pasa: `util_coolshit.hx` las devuelve a 0,6 en cada fotograma.

De cada canción, comparando guion y XML:
- **Trick or Trouble**: los textos del HUD van abajo a la izquierda (x 80; salían 400 px a la derecha, encima de la barra) y la fila del rival no se ve (asomaba detrás de la barra).
- **Rempalago**: por debajo de 0,32 de vida, cada nota del rival la deja en 0,32 (`max(0,32, vida − golpe)` del guion): apura, pero sola no mata.
  Su vídeo `bombacha` (245,6 s) dura 1 s: si la canción tardaba más en cargar, se gastaba en la precarga y se quedaba quieto tapando la escena. Ahora vuelve a empezar, y todo vídeo se retira a su hora aunque
  no avise (`BikiniStage.playVideo`, `watchVideo`; el mismo fallo de Broken Reality). Vale para `stabkiller` de Sorry Missclick y `AAAAAAAA` de Pool-Parti. Pruebas: `-slowvideo`, carga lenta.
  Las filas de Shaggy y Mattpants son dos cámaras (`oppCam`, `mttCam`, como `camStrumOpp` y `camStrumMtt`): al cambiar, una sale en 0,25 s mientras la otra entra en 0,5, y las notas del que
  aún no canta no se ven venir. Antes era una sola fila que salía y después volvía, y durante medio segundo no se veía ninguna.
- **Largas de los personajes extra** (los que cantan con `ExtraSingers`): en Codename cada trozo de una larga, uno por paso, vuelve a empezar la animación. Psych ya lo hace con BF y el rival, pero ellos se quedaban en
  el último dibujo: a Mattpants (Rempalago) no se le veían el rayo ni el portal. Lo enciende `ExtraSingers.repeats`, en Bikini Horrors (menos los `holdNoteAnim`) y en Gorefield; desde el 30/12/2026, también en Friday Night Dustin'.
- **SteamUnlocked** y **Flintstone**: el fondo lleva el mismo golpe de zoom que la escena; en SteamUnlocked, el zoom por pulso se enciende en los pasos 328, 3077 y 3587, como en su guion.
- **SteamUnlocked**: el Cristobal grande del sótano (92 a 135 s) salía 775 px del mundo a la derecha y 708 más abajo, y el del epílogo, algo corrido. `setCnScale` daba por hecho que en Codename el
  desplazamiento de `updateHitbox` se queda; `Character.playAnim` lo vuelve a poner en cada animación, así que solo cuenta para la cámara. Los desplazamientos de cada animación crecen ahora con la escala.
  En los turnos del monstruo, el vídeo V3 lo enseña (a él y a la vista) unos 270 px más a la izquierda y 115 más abajo: aquí se queda el 750,720 del guion que tenemos.
- **SteamUnlocked**: cada personaje conserva su efecto de interferencia al irse y volver (`charShaders`). El Cristobal grande vuelve con ella a los 343 s, y en el paso 3880 le toca al Bob roto (`su-cristobal2glitch`), no al
  normal: en Codename los pasos van antes que los eventos del mismo instante.
- **SteamUnlocked**, memoria: sus cuatro vídeos de 1080p se abrían al empezar y se quedaban en pausa toda la canción. Con `BikiniStage.videoLead` (10 s) cada uno se abre poco antes de salir y se suelta al acabar: de
  1.654 a 1.478 MB de pico (entera, a triple velocidad). Lo que no está: la lluvia del sótano al 5 % de los primeros 92 s (hasta el paso 971), que en el vídeo del mod no se distingue y obligaría a cargar sus texturas (unos 140 MB) desde el principio.
- **Paracetamol**: de su guion, nada que corregir; lo que se veía distinto (las flechas de los lados, blancas en vez de oscurecidas por la viñeta) era el orden de las capas del HUD, de arriba. En los vídeos del mod, el fondo de 126 a 167 s es el escritorio de quien graba, con la ventana a pantalla completa (aquí, siempre el portátil del mod).

Vídeos de comparación (segundo del vídeo = segundo de la canción + desfase): Trick or Trouble `9zaGlIiKcgg` +16,66; SteamUnlocked `dr0hd3xNIEw` +40,42; Flintstone `nApLQULkWA4` +0,87; Paracetamol `-JXA7G9gD84` +1,67
(ventana dentro del escritorio); Rempalago `41EyoFYEhOY` +16,42. Barnacles `TtwsH5hi6nU` +15,83; Sorry Missclick `UzxI8wLktQk` +1,55;
Powerscaling `CULxktRb1js` +22,2; Pop-a-Corn `T4fSWnTuSz8` +17,48; Miles de Likes `Nq3FWvnMqMc` +16,8; Pool-Parti `HV3sDlxhOl4` +53,1 (estas seis, comparadas enteras el 29/12/2026: entre 39 y 46 momentos cada una).
**El mejor para comparar es `XFfqWNk56QI`** (23/11/2026, 5 h): la V4 entera, que es la versión de nuestros archivos. Desfases medidos con la entrada y la salida del HUD (segundo del vídeo menos segundo de la canción):
Powerscaling 3431,5; Barnacles 3694,3; Pool-Parti 5370,5 y Pop-a-Corn 9601,5. Sin medir, dónde empieza cada una más o menos: Paracetamol 2028, SteamUnlocked 4520 (su capítulo empieza en 4497), Flintstone 4907 y Trick or Trouble 15674.
Los sueltos de Barnacles, Powerscaling, Pop-a-Corn y Pool-Parti son de la V3 (junio): en ella, el agua del final de Pool-Parti era otra (remolinos oscuros) y no tenía subtítulos, y los de Barnacles iban 50 px más arriba. No comparar con fotos hechas con `-rate`: los vídeos, los tweens y los temporizadores van a su velocidad normal y salen tarde. Al comparar con `-at`, empezar antes del cambio de personaje de la fase: al ponerse al día, los pasos van antes que los eventos y los «Camera Zoom»
multiplicativos se aplican de golpe, y salen sitios y zooms que jugando no se dan.

Distinto a propósito: ventana de esquivar de Trick or Trouble (0,75 s; él, 16/12/2026), la presentación que se puede saltar y lo que ya se dice en cada canción. **El paso fijo, fuera desde el 30/12/2026** (él; también en Gorefield): si el equipo no llega a los FPS puestos, la cámara y los fundidos ya no van a cámara lenta (`CodenameStage.ownClock`).

### Gorefield (extra): Cat Patella

`python tools/ports/gorefield.py --only=cat-patella` (hay que portar antes Mondaylovania: usa sus atlas). Semana `fp_gorefield`.
Escenario `gorefield-patella` (`CatPatellaStage.hx`, hereda de `GorefieldStage`): port de `data/stages/patella.xml/.hx`,
`songs/cat patella/scripts/change_stage.hx`, `jon-black.hx` y el evento "Cineamatic Bars".
- sansfield (`cat-patella-sansfield`) contra bf-sb (`cat-patella-bf`); Jon (`cat-patella-jon`, la strumline oculta 2) es la
  GF de Psych y canta con `ExtraSingers` (pasos 694-965). Rótulo de imagen del mod; sin cuenta atrás.
- A los 80 s (paso 640) el negro parpadea, el escenario pasa a ser el de Mondaylovania (marco y huesos) y el chart cambia a
  sansfield-black y bf-black: sus JSON (`cat-patella-sansfield-black`, `cat-patella-bf-black`) llevan la cámara del hueco
  de patella (como el "Change Character" del mod) y usan los atlas de `images/characters/mondaylovania/` (opción
  `image_from` del script: no se duplican). Game over: siempre bf-black (gameOverChar de bf-sb), música de Sansfield.
- Saturación de "HScript Call" `set_sat` (shader `gorefield-saturation`, con los enteros pasados a float) en camGame y
  camHUD; el filtro solo está puesto mientras la saturación no es 1. Barras de cine negras en camHUD sin zoom, hielo que
  cruza el fondo, tormenta de nieve en camHUD, flechas que entran girando en el paso 120 (con la carta morada se quedan
  quietas), temblores, zoom de Jon y BF y fundido a negro final.
- Diferencias a propósito: el hielo, si vuelve a salir mientras cruza, empieza de nuevo sin solaparse (en el mod se
  solapaban dos tweens; se ve igual); los huesos quietos (patella.xml no les da animación); las calificaciones, desde el 29/12/2026, las del mod y en su sitio.
  bf-sb (8192x8192) reducido a x0,75: solo se ve hasta los 80 s con la cámara
  a ≤ 0,72. Fuera: `cutscene.mp4` (solo historia), pantalla de carga y el easter egg de los cuadros.
- Probada entera en botplay sin errores (peor segundo 97 FPS; pico 1.104 MB en uso, 1.521 MB privados), pausa, game over
  a los 40 s y a los 100 s (ya en el escenario de Sans) con reintentar, y `-card purple`.

### Sonic.exe (extras): You Can't Run, Fight or Flight y Fatality

`python -I tools/ports/sonic_exe_extras.py [--only=you-cant-run,fight-or-flight,fatality]` (lee de dentro de `Vs
Sonic.exe` como `sonic_exe.py`). Semana `fp_sonic_exe`. Las tres heredan de `SonicStage` (cámaras de cameraSettings.json,
letras, splashes, pausa de Sonic, HUD con marco). You Can't Run y Fight or Flight llevan la pantalla de inicio del mod
(`objects/SonicStartScreen.hx`, StartScreen.lua tipo slide); Fatality no, como en el mod. Personajes con el prefijo de la canción (`ycr-`,
`fight-or-flight-`, `fatality-`) para no chocar con los de chaos/endless.
- **You Can't Run** (`you-cant-run`, `YouCantRunStage`): rocas normales, parte pixel (pasos 528-800: cueva a ×4, GF
  flotando, flechas `pixelUI/sonic_exe/NOTE_assets`, HUD pixel de sonicHUD.lua) y cristal (desde el 800: el rival se
  enfada, sus flechas tiemblan y en 1192-1418 giran; no con la carta morada). Phantom Note (textura de Dani): el bot no la
  toca y dejarla pasar no es fallo; tocarla quita 0,3 de golpe (`PHANTOM_HIT`, más que el mod por la revisión del
  16/12/2026) y luego vida 10 s (se acumula; nada con la carta azul). Viñeta, aberración y
  glitch de shaders.hx, FlashCamera. Vídeo YRC la primera vez antes de la canción y Triple Trouble al acabar, los dos
  saltables manteniendo ESPACIO (`HoldToSkip`). Game over
  propio (pixel: CONTINUE con cuenta atrás de 10 s; al llegar a 0 vuelve al menú, el mod cerraba el juego).
  **La risa de 2:19 es la enfadada** (`laugh-alt`; él, 30/12/2026: «comparar la risa, el dibujo»). En el exe, `Character.playAnim` empieza por `nombre + animSuffix`, y desde 1:25 `dad.animSuffix` vale `-alt`: vale
  también para el evento «Play Animation» (por eso el chart lo quita justo antes de `grito2` y de `die`). Y las cuatro notas «Alt Animation» que caen con ella piden `singDOWN-alt-alt`, que no existe, y no hacen
  nada; aquí ponían la pose de abajo y tapaban la risa. Las risas de 0:13 y 0:35 ya eran iguales.
- **Fight or Flight** (`starved`, `FightOrFlightStage`): plató de Starved con los animales y Tails delante, cuatro
  sombreadores (`shaderTween`), zoom 0.9/0.65 por sección, temblores, segunda fase (negro, rojo, Starved -alt). Barra de
  vida vertical con "Sacrifices" y el miedo de mech.lua (sube con las notas del rival y los fallos, baja al acertar;
  mientras hay miedo se pierde vida, nada con la carta azul). Flechas del rival fuera y las del jugador en medio (no con
  la carta morada). Game over: vídeo de la muerte y otro en bucle. El vídeo de entrada (solo historia) no se usa.
- **Fatality** (`fatal`, `FatalityStage`): hecha como la versión de móvil del mod (`fatalEventsMobile.hx`): **la ventana
  del juego no se mueve ni cambia de tamaño**. Escritorio de Linux Mint en la pantalla (vídeo de fondo sin sonido,
  iconos, barra de tareas con reloj) y el juego dentro de una "ventana" de 720x540 en el centro (`camGame` y `camHUD` a
  960x720 a 0,75); `Fatal Window Float`/`Roam` mueven esa ventana (no con la carta morada) y `Fatal Hand` la agarra con
  las manos. Barra de vida del mod (ventana con M y X), tres fondos (launchbase, dominio con las víctimas, final) con
  lluvia, pseudo-3D, matriz y decimate. Ventanas de error (PopProgram, 9 variantes con sus botones) que se cierran con
  el ratón (cursor del mod; el ratón solo se ve en esta canción); en botplay las cierra el bot. La barra de corrupción se
  llena con las ventanas abiertas: con 15 durante 2 s, avalancha y muerte (con la carta marrón o el modo práctica se
  cierran todas). Pantalla final "fatal" y game over con BF quieto y una de las nueve frases de Fatal con subtítulos.
- Diferencias a propósito: nuestra pausa también en Fatality (el mod no dejaba pausar), el game over de Fatality no pone
  pantalla completa ni cierra el juego (el mod hacía `Sys.exit` al llenarse la corrupción), su frase suena una vez (el
  mod la repetía), sin la cuenta atrás de Fatality (`intro*-fatal`), sin logros del mod (tumbalacasamami), el HUD de
  Fatality centrado en la ventana y el vídeo final de You Can't Run siempre.
- **Trampa**: el `Inst.ogg` de Fatality, tal cual sale del exe, cerraba el juego al cargarlo (acceso inválido en
  `lime.ndll`); el script le rehace el contenedor sin recodificar (`remux_ogg`). La fuente Ubuntu Sans es variable: se
  guarda su instancia Regular (fontTools).
- Probadas enteras en botplay sin errores, con pausa y game over (peor segundo / pico en uso / privados): You Can't Run
  128 FPS / 1.065 MB / 1.873 MB (con los dos vídeos; game over normal y pixel con su cuenta atrás; tocando la Phantom
  Note con `-Hit "Phantom Note"` muere a los 33 s), Fight or Flight 69 FPS (a los 37 s, al entrar la segunda fase) /
  864 MB / 1.182 MB (game over con sus vídeos y reintentar) y Fatality 127 FPS / 716 MB / 914 MB (game over con frase y
  reintentar). La avalancha de Fatality (15 ventanas 2 s) no se ha visto: el bot las cierra antes.

### Mario's Madness (extras): Dictator y Demise

`python tools/ports/mario_madness.py --only=dictator`. Semana `fp_mario_madness`. La lógica del mod está en su código
(PlayState.hx, Note.hx, NoteSplash.hx y GameOverSubstate.hx del repo público), no en scripts.
- **Dictator** (`secretbg`, `SecretStage.hx`, hereda de `MarioStage`, con su pausa): `dictator-bf` contra
  `dictator-mario-dialogue` (Mario de espaldas, solo para el diálogo) que en el paso 128 pasa a `dictator-mario`;
  `dictator-gf` en el banco. Sin cuenta atrás ni HUD: fundido desde negro, la cámara baja del cielo y Mario habla con
  subtítulos (evento "Add Subtitle", en inglés en el chart); el HUD sale en el paso 124 y el rótulo "Show Song" en el 128.
- **Balas Bill**: pares "Bullet Bill" + "Bullet2" en carriles vecinos, con el atlas `dictator/BulletBillMario_NOTE_assets`
  y dibujadas una encima de otra (se ven como una sola bala; en downscroll, del revés). Hay que pulsar las dos: si se
  escapa alguna, **muerte en el acto** (revisión del usuario, 16/12/2026; el mod quitaba 1 de vida en 0,2 s, que es lo que
  queda en modo práctica, con el parpadeo del icono); con las dos, la bala estalla
  ("notesplash" del mismo atlas, debajo de las notas) y suena SHbullethit. BF no canta al pulsarlas. Con la carta café,
  la primera bala que se escapa no hace nada (`cardSavesLife`). Un cartel "HIT BOTH" cae en el paso 148 y sale volando en el 176.
- Disparadores 5 y 6 (GFSINGBF / GFSINGDAD del mod): la cámara va al punto de la GF con su zoom ("Set Cam Zoom" sin
  personaje también lo cambia) y el 10 lo acerca poco a poco. Final: Mario pulsa el botón, la cámara sube, explosión y negro.
- Game over (`SecretGameOver`): BF cae, a 1 s Mario le habla (SHtalk), a los 4,1 s BF cae otra vez (SHdeath) y a los 3 s
  la música (SHgameover); se puede reintentar en cualquier momento. El BF del game over (atlas de 8192x8192) se coloca
  donde lo ponía el mod (opción `char_fix` del script: `position` [-600, -10]).
- `Paths.forceGPUCaching` mientras existe el escenario (fondos de 3840x2160 y dos atlas de 8192x8192): con el game over el
  pico bajaba de 1.472 a 1.147 MB en uso.
- Diferencias a propósito: la explosión de la bala es un sprite propio (los chispazos de Psych 1.0 van por JSON) y solo
  sale si los chispazos no están a 0; el parpadeo blanco del icono, solo con "Flashing Lights". Fuera: nada (Dictator no
  tenía nada solo de historia).
- Probada entera en botplay sin errores (peor segundo 121 FPS; pico 1.095 MB en uso antes de forceGPUCaching), pausa,
  game over con reintentar (pico 1.147 MB), balas falladas sin bot (`-Extra -nobot -Hit ","`: muere en el primer par a
  los 24,3 s; con `-card brown`, en el segundo a los 24,7 s) y `-downscroll`. Con la muerte en el acto (16/12/2026):
  `-Extra -nobot` muere en la primera bala a los 24,1 s y con `-card brown` en la segunda a los 24,7 s.

`python tools/ports/mario_madness.py --only=demise`. Semana `fp_mario_madness`. Su lógica está en el PlayState.hx y el
GameOverSubstate.hx del mod y en los scripts de sus personajes (`bf_demise.lua`, `mx_demise.lua` y los `*UG.lua`).
- **Demise** (`demiseport`, `DemiseStage.hx`, hereda de `MarioStage`, con su pausa): `demise-bf` contra `demise-mx`, sin
  GF; 190 BPM y 2.371 notas. Sin cuenta atrás (el mod la empezaba en 0). **Vídeo de entrada** del mod
  (`videos/demise/demise_cutscene.mp4`, 16 s, sin sonido; revisión del usuario, 16/12/2026): la primera vez, sobre todo
  en `camOther`, mientras la canción ya avanza por debajo como en el mod (sus primeros 16 s son la intro); no se puede
  saltar (él, 29/12/2026) y al acabar destella en rojo. No vuelve a salir al reintentar. BF huye y MX le persigue: fondos que se repiten en
  horizontal (`FlxBackdrop`) a distintas velocidades, suelo animado a 60 fps y objetos que cruzan por delante al azar
  (startFore del mod). Cielo negro que destella en rojo en cada pulso con el disparador 11 (solo con "Flashing Lights").
- **Personajes en tres piezas**: cuerpo (el personaje), piernas y brazo derecho del mismo atlas, detrás de los personajes.
  Quietos, el cuerpo toma el fotograma de las piernas; cantando, se mece con ellas (BF sube y baja, MX se inclina sobre
  (833, 1003)). BF va y viene 200 px (el vaivén de MX el mod lo anulaba cada fotograma y no está).
- **Disparadores**: 0 "HA!" de MX; 1 y 2, barrido negro y al subterráneo (techo y suelo de roca) o de vuelta arriba; 3 y 4,
  todo rojo con los dos en negro y la cámara alejándose; 5 a 8, la cinemática (MX atrapa a BF; subtítulos de "Add
  Subtitle", que ahora lleva `MarioStage` para Dictator y Demise); 9 y 10, seguir y zoom de la cámara. Los cambios de
  personaje (`demise-*-ug`) los añade el script 2 pulsos después de los disparadores 1 y 2 como "Bikini Change Character"
  (opción `lazy_changes`; `objects/LazyCharacters.hx`). "Camera Zoom Chain" con cuatro valores y "Screen Shake Chain"
  hacen temblar la pantalla como en el mod; "setProperty camGame.alpha" funde a negro al final.
- **Barra de tiempo trucada** ("Timebar Gimmick", minustime del mod): marca 20,1 s menos hasta el final de la cinemática
  (193,3 s); entonces tiembla y los recupera en 20,22 s.
- **HUD** (flipchar del mod): flechas del jugador a la izquierda y del rival a la derecha (salvo con middlescroll; con la
  carta morada también, porque es su sitio desde el principio y no se mueven durante la canción), icono de MX fijo al final
  de la barra y el de BF en la división, los dos mirándose; vida llena al empezar. Efecto de televisor
  (`shaders/VCRMario85Shader.hx`, nuevo, + `VCRBorderShader`) en las cámaras del juego, del HUD y de encima, con shaders.
- **Memoria** (`Paths.forceGPUCaching`; la memoria gráfica cuenta como memoria en uso en este equipo): el script recorta lo
  vacío de los atlas grandes (opción `crop_atlases`: el suelo pasa de 8192x8192 a 8161x4119, sin tocar los fotogramas). El
  subterráneo y sus personajes se cargan de imagen en imagen a partir del segundo 64, en el único hueco largo sin notas del
  jugador (65,7 a 75,8 s), y se sueltan al volver arriba; los de arriba se quedan (vuelven 53 s después). La cinemática
  (cuatro atlas, ~600 MB de gráfica) se carga al volver arriba (no hay notas del jugador de 178,1 a 193,4 s) y se suelta al
  acabar. Recogida de basura tras cada imagen. Cargándolo todo a la vez el pico pasaba de 1,9 GB; así, 1.170 MB.
  16/12/2026: además, `repack_atlases` recorta el borde transparente de cada fotograma de los cuatro atlas de la
  cinemática y los reempaqueta (frameX/frameY guardan su sitio; comprobado fotograma a fotograma, idénticos): de 555 a
  236 MB de gráfica (Cutscene3, de 8046x7418 a 3432x3702). Con la caché en GPU: pico 936 MB en uso y 2.373 MB
  privados (antes 2.554); el pico está ahora en el subterráneo (sube ~850 MB al aparecer, aunque sus imágenes ya
  estaban subidas desde los 75 s: sin explicar) y la cinemática queda en ~2,0 GB.
- Game over (`DemiseGameOver`): `demise-bf-dead` (MX lo aplasta) con MXdeathdemise, MXgameover y MXconfirm; deathLoop cada
  2 s (106 BPM). Colocado donde lo ponía el mod con `char_fix` (`position` [-630, 80]).
- Diferencias a propósito: sin el vaivén de MX (ver arriba); sin la cuenta atrás.
- Probada entera en botplay sin errores (peor segundo 112 FPS, al cargar; pico 1.170 MB en uso), pausa (840 MB) y game over
  en el subterráneo (130 s) con reintentar (1.220 MB). Dictator, otra vez tras mover "Add Subtitle": subtítulos bien.
- **Memoria (17/12/2026)**: desde el primer barrido negro (125,6 s) hasta el final, la memoria privada oscilaba entre 1,5 y
  2,4-3,1 GB. La causa: la transición acababa fuera de pantalla y `camEst`, con los filtros VCR, se quedaba vacía; OpenFL le
  rehacía entonces las texturas de filtros (1281x721, 3,7 MB) unas 25 veces por segundo (~90 MB/s de basura). Ahora la
  transición vuelve a su sitio de reposo al acabar el barrido (asoma solo su parte transparente, como antes del primero).
  Entera: pico 905 MB en uso y 1.599 MB privados (antes 896-1.230 y 2.364-3.112); el GC se queda en ~185 MB de bloques grandes.

## Cuarta tanda (solo Freeplay, 17/12/2026)

Plan y orden: `docs/PLAN_CUARTA_TANDA.md`.

### Pack Vocaloid V10: 43 canciones de vídeo (línea V, 17/12/2026)

`python tools/ports/vocaloid.py`. Semana `fp_vocaloid` ("Vocaloid Pack"), en el orden de la semana del mod. Fuera:
YARARARA (ya está, del pack de Teto). Laughing Fit e Ievan Polkka (BF Mix), sin vídeo, entraron la noche del 18/12/2026
(apartado siguiente).
- En el mod cada canción es su chart (ya en formato Psych 1.0), su Inst y un vídeo detrás de todo
  (`data/<canción>/script_video_cam_game.lua`, igual en todas). Aquí lo hace **`VocaloidVideoStage`** (escenario
  `vocaloid-video`): el vídeo (`videos/vocaloid/<carpeta>.mp4`; desde el 18/12/2026, los originales en mejor calidad:
  ver "Vídeos en mejor calidad" más abajo) es lo primero de `camGame`, fijo en pantalla pero con el zoom de la cámara (1,05 del
  escenario y los golpes de sección), al ancho de la pantalla y centrado como `VideoSprite` (los de 4:3 y los cuadrados se
  recortan por arriba y por abajo, igual que en el mod). Ocultos, como en el Lua: la barra de vida de Psych, iconos y
  puntuación (la barra de tiempo se ve). Personajes: `vocaloid-blank` (atlas propio de 2x2 transparente, con animaciones de muerte para
  que el game over funcione; el del game over es `vocaloid-dead`, abajo); icono transparente del mod (`icon-vocaloid`).
- **Game over** (revisión del 18/12 por la tarde): `vocaloid-dead`, el mismo atlas vacío con la muerte de 21 fotogramas
  del `BOYFRIEND_DEAD.xml` del pack (0,875 s; con los 58 de antes la música entraba 1,5 s tarde).
- **Desde el 25/12/2026, flechas y chispazos de siempre en todas** (él): lo de M1KU de aquí abajo es historia.
- **HUD propio** (no está en el mod; decisión suya del 17/12/2026, elegido con maquetas): midscroll siempre (tus flechas
  al centro aunque la opción esté apagada; las del rival y su única nota, ocultas), flechas y chispazos **M1KU** y barra
  de vida sin iconos de *Hatsune Miku: Project Funkin* (pack de Teto, `qsych-teto-pack/mods/HatsuneMiku-ProjectFunkin`),
  copiados a `images/vocaloid/`. La barra es su borde (`healthbarBorder`, con los adornos de color de los extremos pasados
  a blanco y negro por el script) y su relleno (`healthbarWhite`) dos veces, teñido con los colores de
  `data/<canción>/vocaloid.json`: el del rival a la izquierda y el tuyo a la derecha, recortados donde va la vida, como la
  barra de Psych. Los colores, dos por canción (`HUD_COLORS` del script), salen de 8 fotogramas de cada vídeo y los aprobó
  él tal cual; los vídeos sin color (Bad Apple y su Sekai, Bake no Hana, Human, Hito Mania y Medicine)
  van en blanco y casi negro. Va donde Psych pone su barra (también con downscroll), con su transparencia y oculta con
  "Hide HUD". Lo monta `objects/VocaloidHUD.hx` (desde el 18/12/2026; antes estaba dentro de `VocaloidVideoStage`), que
  usan también las dos de Miku; la piel va en el chart (`arrowSkin`,
  `splashSkin`, `disableNoteRGB`). Los chispazos de Miku tienen fotogramas de 168x200 y Psych, sin configuración, los
  coloca como los suyos de ~300 px: salían 90 px a la izquierda y 80 por encima de la flecha. Se centran con
  `images/vocaloid/noteSplashes.txt` (formato de 0.7 que el motor sigue leyendo), que escribe el script. Un archivo
  nuevo en `assets/` solo lo ve el juego después de compilar (`Paths.fileExists` mira la lista de la build).
  Pruebas (bot, `-mute`): Mesmerizer entera (332 MB en uso, peor segundo a 141 FPS) y Bad Apple con downscroll desde
  25 s (342 MB); con el `.txt`, los chispazos de los cuatro colores salen centrados en su flecha (Bad Apple, ráfaga de
  capturas).
- Charts: `stage` nuevo, `needsVoices: false`, nombres con mayúsculas y sin paréntesis ("Bad Apple Sekai", "So Sorry").
  Solo Hard (la única dificultad del juego; la easy de Birdbrain venía vacía).
- No se copian los PNG de relleno de 1x1, `BOYFRIEND.png`, `dad.json`/`gf.json` ni `bakanohana.mp4` (no lo usa ninguna).
- **Sincronía** (`objects/SyncedVideo.hx`, también de OEEA y Ghost Train): el vídeo se abre al crear el escenario y se
  queda quieto en su primer fotograma; arranca con la música (su 0 es el 0 de la canción) y la sigue: pausa y vuelta,
  empezar a mitad (`-start`, editor de charts), y si se va más de 0,7 s (un tirón largo) se recoloca. VLC da el tiempo del
  vídeo a saltos de 250-500 ms: el desfase se mide solo cuando cambia (si no, parecía de -220 ms y se recolocaba de más).
  Medido: -23 ms de media y -39 ms como mucho, sin recolocar. `file-caching=30` (VLC lee 300 ms por delante al arrancar).
  `:no-audio` (21/12/2026): no se decodifica el sonido del vídeo (ya iba a volumen 0). El audio de hxvlc 2.0.1 (`amem`)
  crea arrays de Haxe desde el hilo de VLC. De los diez cierres del juego del 15 al 20/12 (`%LOCALAPPDATA%\CrashDumps`), los
  seis con un vídeo abierto fallaron en el hilo principal al crear un array normal (Machine Love: `PlayState.update` →
  `callOnLuas` → `hx::ArrayBase::__SetSizeExact`, leyendo la dirección -1): la memoria del GC ya estaba rota. Los otros cuatro,
  sin vídeo, fallaron dentro de `lime.ndll`. Es la causa más probable, no está demostrada: si vuelve a pasar con `:no-audio`,
  mirar el volcado con `python tools/crash_dump.py`.
- **Rabbit Hole Metal**: su vídeo (otro, la actuación de YABOiMATOi) dura 3,8 s más que la música y no acaba en negro;
  los dos Inst empiezan con ~0,39 s de silencio. Como en el mod: vídeo y canción empiezan juntos y los 3,8 s del final no
  se ven. **Mesmerizer**: el vídeo dura 0,81 s más, pero sus últimos ~2,5 s son negro: empezando juntos va a la par.
- **Dificultad y corazones rotos de Rabbit Hole** (él, 29/12/2026): 8 y, el Metal, 9 (antes, 9 y 10), y cada corazón roto quita el doble, un 30 % de la barra (`RabbitHoleExtra.DAMAGE`).
- Diferencias a propósito: el vídeo se precarga y arranca con la música, a la par (en el mod se abría al empezar la
  canción y no se resincronizaba); **se puede pausar** (en el mod el vídeo se abría como cinemática y la pausa quedaba
  bloqueada); al acabar se queda en su último fotograma en vez de volver a empezar (el mod lo ponía en bucle y algunos
  duran unas décimas menos que la música).
- Pruebas (botplay, `-mute`; todas sin recolocar el vídeo y con el peor segundo a 140 FPS o más): enteras Bad Apple
  (335 MB en uso; -13 ms), Bake no Hana (334 MB; vídeo +17 ms de media), Rabbit Hole Metal (326 MB; -23 ms), Mesmerizer
  (323 MB; -20 ms) y Bake no Hana Sekai (304 MB; -13 ms); PoPiPo con pausa (327 MB) y con game over y reintentar
  (301 MB). Las otras 38, desde 25 s antes del final (`-Extra "-start N"`): todas abren el vídeo y acaban con él, sin
  recolocar, con desfase medio de -10 a -76 ms (el vídeo, unas centésimas por detrás tras buscar a mitad) y picos de
  296-356 MB en uso. Después, esas 38 también enteras (6:17-8:11): 36 abren el vídeo, acaban con él y llegan al final, sin
  recolocar y con desfase medio de 0 a -26 ms (máximo -40 ms, Tetoris). Static y World is Mine cerraron el juego al cargar
  (0xc0000005): era un fallo de hxvlc 2.0.1 que podía pasar con cualquier vídeo (`engine-changes.md`, "Trampas conocidas"),
  arreglado esa misma mañana con una copia de su `Video.hx` en `source/`. Static, 25 cargas sin el arreglo: 1 cierre; 80 con
  él: ninguno. Con el arreglo, enteras y con la misma memoria que antes: OEEA (343 MB), Teto the 31st (311), Ghost Train (342)
  y Cataclysm (1.100 MB, 144 FPS). Sin capturas (pantalla apagada esa noche): pendiente mirarlas a mano.

### Vídeos en mejor calidad (noche del 18/12/2026)

Los 43 vídeos del mod eran copias de YouTube a 360p (167 MB). Los originales los bajó `tools/vocaloid_hq.py` a
`D:/fnf-mods/vocaloid-hq/` y se comprobaron contra los del mod fotograma a fotograma (`docs/VIDEOS_VOCALOID_HQ.md`).
`vocaloid.py` (`hq_video`) los pasa al juego: solo la imagen, cortada a lo que dura el del mod (+0,5 s). Los que empiezan
igual se copian sin recodificar; los desfasados (`HQ_OFFSETS`: Machine Love +31 s, Ievan Polkka +4 s, World Is Mine
-0,067 s y Kyu-kurarin -0,033 s) se recodifican en H.264 (CRF 18, con el ffmpeg suyo de `mp3Converter`: el de Krita no
trae libx264) sin pasar de 1,3 veces el bitrate del original para que empiecen en el mismo fotograma. Se quedan con el del
mod Bake no Hana (ya venía a 720p), Bad Apple y PoPiPo (el original no existe en más resolución y no ganaban).
- Decisión suya (18/12/2026): a 60 fps los que lo traen si van bien. World Is Mine e Ievan Polkka van a 59,94 fps.
- `assets/videos/vocaloid`: 821 MB (antes 191).
- Pruebas (bot, `-mute`): World Is Mine entera, 413 MB en uso, peor segundo 139 FPS, desfase medio -2 ms (máximo -26),
  sin recolocar; Ievan Polkka entera, 370 MB, 140 FPS, -5 ms (máximo -25). Capturas: imagen nítida y el HUD del pack igual.
- Revisión del 18/12 por la tarde: Ievan Polkka y Machine Love estaban codificados de una descarga anterior (tope de
  650 kb/s, a bloques en los primeros planos): `hq_video` no los rehacía porque el original bueno tenía una fecha más
  vieja. Recodificados del original: Ievan Polkka a 3,9 Mb/s (73 MB) y Machine Love a 0,6 (su original no da más), a la
  par que antes. Probado: Ievan Polkka hasta 2:01 (411 MB, 138 FPS); Mesmerizer con game over a los 30 s y reintentar
  (364 MB), sin personaje a la vista.

### Laughing Fit e Ievan Polkka BF Mix (pack Vocaloid, noche del 18/12/2026; escenario nuevo, 18/12/2026)

Las dos del pack sin vídeo, y las únicas que usaban el escenario de serie (comprobado en todos los charts). Las hace el
mismo `vocaloid.py` (`MIKU_SONGS`) y van en la semana `fp_vocaloid`; en Freeplay, en **Extras** (decisión suya, 18/12/2026).
- El pack las pone en los escenarios `mainStage` y `mainStageErect` de V-Slice con un personaje "miku" que no trae.
  **Decisión suya** (18/12/2026): el concierto de *Hatsune Miku: Project Funkin* con su Miku y su BF (`pf-miku`, `pf-bf`,
  de `project_funkin.py`, que va antes que `vocaloid.py`). Primero se puso la Miku sola en el escenario de serie; ese
  personaje (`vocaloid-miku`), su atlas y su icono ya no existen.
- Escenario `vocaloid-miku`: copia de `pf-concert.json`; `VocaloidMikuStage` hereda de `ConcertStage` (fondo, altavoces,
  público y luz, con el filtro de color y las franjas negras del mod) y le pone el HUD del pack (`VocaloidHUD`: midscroll,
  flechas M1KU, barra sin iconos), que es lo que él eligió el 17/12 para todo el pack. La puntuación se ve (en las de
  vídeo la oculta el script del mod; estas no lo llevan). Game over, el de `pf-bf`.
- Charts del pack tal cual (formato Psych 1.0) con `needsVoices: false` (piden voces que no vienen).
  En Ievan Polkka BF Mix canta solo BF (el chart no trae notas del rival).
- Pruebas (bot, `-mute`): las dos enteras, 144 FPS; Laughing Fit 407 MB en uso, Ievan Polkka BF Mix 464 MB (solo baja de
  60 FPS un segundo de la cuenta atrás, al cargar). Capturas: Miku y BF cantan y vuelven al idle, el HUD y los colores bien.

### OEEA (Vs OEEA Cat, 17/12/2026)

`python tools/ports/oeea.py` (después de `vocaloid.py`: usa su personaje vacío). Semana `fp_oeea` ("Vs OEEA Cat").
Escenario `oeea`, **`OeeaStage`**. Sin "Lulu's Scoring Systems" (el `pack.json` de `My-Mod`) ni `data.rar`.
- El vídeo del mod (1080p a 60 fps) pasa a 1280x720 sin audio (`videos/oeea/cat.mp4`, OpenH264 a 1,5 Mb/s:
  17,3 MB) y tapa todo en `camGame` a escala 1,125 (como el 0,75 del mod a 1080p); sale con el evento "Video Player" del
  chart (segundo 0) y desde ahí va a la par de la música (`SyncedVideo`). Como tapa la pantalla con zoom ≥ 0,9, no se cargan
  escenario ni personajes (el vacío de Vocaloid); el game over es el de BF (`bf-dead`), como en el mod.
- Sin cuenta atrás (`skipCountdown` del script de la canción). Los eventos Lua del mod, en Haxe en `OeeaStage`:
  - **Camera Zoom** (zoom de 0,1 a 2, al instante o en N s con `quadOut`, también el `defaultCamZoom`).
  - **HideSongInfo** (texto y barra de tiempo) y **HideScoreInfo** (puntuación); barra de vida e iconos, siempre ocultos.
  - **StrumControl**: `off` (oculta el HUD), `dad`/`bf` (solo las de uno, centradas), `mix left|right|middle`, `dad pos X,Y,tamaño`.
  - **DadStrumTransform**: mover y escalar las del rival (y sus notas), o `reset`.
  - **StrumBounce**: las del jugador rebotan por la pantalla (`on N`), se centran (`on 0`), aterrizan en 1,2 s (`off 0`) o
    vuelven de golpe (`off`).
  - Screen Shake, Change Scroll Speed y Add Camera Zoom son los de Psych.
- Pruebas: entera en botplay (343 MB en uso, 396 MB privados; vídeo -40 ms de media, -57 como mucho, sin recolocar) y
  game over con reintentar (379 MB). Con trazas de depuración: llegan todos los eventos y las flechas van de y -128 a 305
  (rebote); HUD oculto ~65 s.
  Sin capturas (esa noche la pantalla estaba apagada y salían negras): pendiente mirarla a mano.
- Revisión del 18/12 por la tarde: los 7 Lua y el chart coinciden. El mod trae también `data/OEEA/events.json`, igual
  que los 118 eventos del chart, y Psych carga los dos: en el mod cada evento ocurre dos veces, y se nota en los 84 "Add
  Camera Zoom" (el golpe, el doble de fuerte). Se copia igual (`data/oeea/events.json`). El vídeo del mod no trae audio.
  Probado hasta 1:16 (377 MB, 132 FPS o más).

### Ghost Train (V-Slice, 17/12/2026)

`python tools/ports/ghost_train.py` (después de `vocaloid.py`). Semana `fp_ghost_train`. Escenario `ghost-train`,
**`GhostTrainStage`**.
- **Chart**: V-Slice a 80 BPM en compás de x/8 (un pulso dura 60/80 x 4/8 s = 375 ms) = **160 BPM** en Psych, secciones de
  4 pulsos (1,5 s); los tiempos de notas y eventos ya estaban en ms y no cambian. 660 notas, todas del jugador; tipos
  "Miku" (562) y "Teto" (98). Velocidad 2,7. Los eventos pasan como "SetCameraBop" (valor 1 = cada cuántos pulsos, valor 2 =
  intensidad), "ArrowsControl" y "ControlHUD" (valor 1 = apply/reset, valor 2 = JSON con lo que usa el chart). El script
  falla si el chart usa algo más de esos eventos (posiciones, giros, lado del rival...).
- **Vídeo** (`videos/ghost-train/ghost-train.mp4`, de 1080p con audio a 720p sin audio, 27,2 MB) encima de todo en
  `camGame`, a pantalla completa y fijo, a la par de la música desde el 0 de la canción.
- **Notas de Miku y Teto** (`images/notes/ghost-train/{miku,teto}`): un atlas por cantante con los nombres de Psych, hecho
  con sus cabezas (`Notes Miku`/`Notes Teto`, a escala 0,75 y centradas en su flecha, como en el mod) y sus notas largas
  (`Hold Notes`, el trozo a 50x44 y el final a 50x64, el tamaño de las de Psych).
- **HUD como en el escenario del mod**: flechas del jugador centradas, las del rival ocultas; barra de vida, iconos,
  puntuación y barra de tiempo ocultos (V-Slice no tiene barra de tiempo; el chart no trae personajes).
- **Cámara de V-Slice** (SetCameraBop): cada N pulsos, `camGame` x intensidad (1 + 0,015 x valor) y `camHUD` + 0,03 x valor,
  y vuelven con 0,95 por fotograma a 60 FPS. El golpe de sección de Psych no se usa.
- **ArrowsControl** (lo que usa el chart): transparencia de las flechas del jugador (todas o una, en N pulsos con
  suavizado; las notas la copian) y temblor de las flechas (cada 1/60 s, las notas no tiemblan), y `reset`.
- **ControlHUD** (lo que usa el chart): salto del HUD en cada pulso (seco o suave), zoom del HUD en cada pulso, golpe de
  zoom suelto (`flashBop`), vaivén del HUD (estilo "bop", 1 pulso) y `reset`.
- **Mecánica: las flechas que se apagan** (`ArrowsControl`, del mod): a ratos se quedan invisibles, enteras o de una en una, y hay que darle de oído o de memoria a las notas, que se apagan con ellas.
  Con la carta o el bloque **verdes** no se apagan (`PlayState.distractionsHidden`), y las moradas no hacen nada aquí. Su ficha es *Vanishing arrows* desde el 30/12/2026 (antes, *Invisible arrows*). Dificultad 6 (él; antes, 8).
- Diferencias a propósito: el vídeo se recoloca si se va de la música (el del mod solo se ponía en su sitio al empezar).
- Sin "sick" ni números de combo: su estilo de nota los apunta a `no.png`, transparente (revisión del 18/12 por la tarde).
  Probado hasta 0:21 (375 MB): sin valoración ni combo.
- Pruebas: entera en botplay (341 MB en uso, 418 MB privados; vídeo -10 ms de media, -28 como mucho, sin recolocar) y
  game over con reintentar (351 MB). Con trazas: llegan los 68 eventos; vaivén hasta 7°, salto de 12 px, zoom del HUD hasta
  1,138 y del juego 1,016, flechas hasta alfa 0 y temblor hasta 10 px.
  Sin capturas (pantalla apagada esa noche): pendiente mirarla a mano.

### Atrocity (Atrocity Fan Sprites, Psych 0.5.2+, 18/12/2026)

`python tools/ports/skeletons.py`. Semana `fp_skeletons` ("Atrocity Fan Sprites", solo Freeplay; id de la canción `atrocity`).
Escenario `atrocity` (el `jelly` del mod), **`AtrocityStage`**. **Sustituye** al port viejo (el mod "Skeletons vs JellyBean": Atrocity y
Atrocity Showdown, su `SkeletonsStage`, sus siete personajes y el efecto "Blammed Lights"): Showdown desapareció por completo (chart,
audio, escenario, imágenes, personajes e iconos, también de `export/`); `skeletons.py` borra lo viejo al ejecutarse.
- **Qué es el mod nuevo**: una carpeta de mod de Psych (sin exe) con una sola canción, la Atrocity de Saster, a la que añade sprites y
  animaciones a mitad de canción. Charts distintos al viejo (BPM 190, velocidad 3,3, 1.071 notas); sin tinte de luces, sin
  Showdown. Créditos del mod: canción Saster, código CanadianGoose y The Pickled One, chart The Pickled One, diseño de personajes
  Sajiarts, animación Tossler.
- **Chart y eventos**: el "hard" (el juego solo tiene Hard), con los eventos de `data/atrocity/events.json` metidos dentro (Psych los
  suma a los del chart; el campo basura `null, "Alt Animation"` de uno de ellos se quita). Son de Psych: `Play Animation` (Jellybean
  "reading" y el esqueleto "ah" al empezar; "watch", "hold", "brokeld" y "braim" más tarde), `Change Character` (a 10, 119, 123, 131,
  143 y 146 s: de las versiones de animación a las normales y a las "E", las transformadas), `Alt Idle Animation`, `Camera Follow Pos`
  (250, 500 a los 119,6 s) y el propio **`defaultCamZoom`** (`custom_events/defaultCamZoom.lua`: cambia el zoom por defecto; en
  `AtrocityStage.eventCalled`).
- **Personajes**: seis (`atrocity-jellybean`, `-jellybean-e`, `-jellybean-anims`, `-skeleton`, `-skeleton-e`, `-skeleton-anims`) sobre
  cuatro atlas (los normales y los "E" comparten atlas), reempaquetados sin pérdida con `atlas_tools` (solo las animaciones que usan):
  de 352 a 226 MB decodificados. No se reducen más: a zoom 1,6 se ven a su tamaño o más. Iconos del mod.
- **Escenario** (`stages/jelly.lua` y `data/atrocity/script.lua`): `ourple.png` en (-850, -770); delante, los esqueletos de fondo
  (`skelliebros`, reempaquetado a 14 MB) en (0, 460), que bailan en cada beat (`idle` hasta el paso 1530, `idle-alt` desde el 1535) y
  se transforman en el 1529 (con -20, -15 de desplazamiento hasta el 1536). HUD invisible (alfa 0,001) hasta el paso 128, donde entra
  en 1 s y la cámara pasa de saltar (velocidad 100 del escenario) a velocidad 1; flash blanco del HUD en el 1536 (si los destellos
  están activos); en el 1856 la cámara vuelve a saltar y en el 1921 Jellybean desaparece (`boyfriendGroup.alpha = false`, que aquí es 0).
  La capa blanca (`white.png`) que crea el Lua nunca se usa (alfa 0,001 siempre): no se porta.
- **Game over**: el mod no trae scripts, así que es el normal del juego (el BF de siempre), sin `gameOverChar`.
- Suposiciones: `boyfriendGroup.alpha = false` como 0 (Jellybean desaparece al final); la GF no se carga (`hide_girlfriend`, como en el mod).
- Pruebas (18/12): entera en botplay (444 MB en uso, 690 MB privados; 144 FPS, peor segundo 127, sin errores) con capturas del
  arranque, el HUD que entra, los cambios de personaje, la transformación de los esqueletos (flash blanco), la cámara siguiendo el
  punto de los 119 s, Jellybean roto y los esqueletos en 'braim', y que Jellybean desaparezca al final; game over a los 30 s con
  reintentar (460 MB; 822 privados, con el reintento). Los saltos de cámara de 2,5 a 7,6 s y de 147,8 s son los de la velocidad 100.
- **Game over, desde el 27/12/2026 (él): el de Cat Patella**, como el de Mew4Mew Cutie (`GorefieldStage.sansfieldGameOver`).

### Space Girl, Mortal Dash y Red Terror (Funky Murder Night, Codename 1.0.1, noche del 18/12/2026)

`python tools/ports/funky_murder_night.py`. Semana `fp_funky_murder_night` ("Funky Murder Night"), en el orden de la semana
del mod. Escenarios `fmn-murder-drones` (Space Girl), `fmn-vground` (Mortal Dash) y `fmn-doll-house` (Red Terror),
**`FunkyMurderStage`** (sobre `CodenameStage`); lo de cada canción en `data/<canción>/fmn.json`.
- **Charts**: el "hard" de cada una con `codename.convert_chart` (Uzi, V o Doll contra BF-Drone); voces `Voices-Player` y
  `Voices-Opponent`. Eventos de Codename (cámara, zoom, flash) con los de `CodenameStage`; los del mod, en Haxe:
  - **Cinematic Bars** (de trferret): cuatro barras negras en una cámara propia entre la del juego y el HUD, con tween o
    al instante. **Middle Focus** (de JDaniel Aleatorio): la cámara al punto medio entre los dos, con tween.
  - **blackwhite**: el shader de gris del mod (`shaders/fmn-grayscale.frag`) en `camGame` y `camHUD`. **Shake Camera** y
    **Camera Fade** (siempre en `camGame`).
  - Los scripts globales del mod: zoom de entrada (empieza en 1,05 y baja al del escenario en 8-10 pasos con
    smootherStepInOut, `intro_zoom.hx`), sin popups de calificación ni combo (`HideCombo.hx`), y las notas largas
    **congelan** la animación del personaje y su flecha mientras se mantienen (`HoldCode.hx`; en Space Girl no, como en el mod).
  - Golpes de cámara **cada compás**, con los compases de "Time Signature Change" del chart.
- **Personajes**: un atlas por personaje en `images/characters/fmn/` (los dos BF-Drone comparten dibujo pero no tamaño),
  reducidos a lo que se ven y reempaquetados sin pérdida. Doll y Uzi no traen color en su XML: barra roja, como Codename.
  BF-Drone muerto (`fmn-bf-drone-dead`) en el game over, con la música, el sonido y el final del mod.
- **Notas y chispazos del mod** (`images/fmn/notes`, `noteSplashes`), sin el color RGB de Psych 1.0.
- **Fondos**: una imagen por escenario, reducida a lo que se ve (de 0,5 a 0,63) y escalada para que ocupe lo mismo.
- Diferencias a propósito: sin cuenta atrás (la SongCard, como todas). Dos cosas de Codename que no están documentadas y
  se han supuesto: "Camera Bop" suma 0,015 x fuerza a `camGame` y 0,03 x fuerza a `camHUD` (el mod usa fuerzas de 2 a 8), y la
  cámara de las barras de cine va a zoom 1,05.
- Pruebas: las tres enteras en botplay (Space Girl 572 MB en uso, 720 privados; Mortal Dash 554 y 807; Red Terror 572 y 872
  con game over y reintentar); 144 FPS, peor segundo 130. Capturas: zoom de entrada, notas y chispazos del mod, barras de
  cine, blanco y negro en juego y HUD, Middle Focus, fundido a negro, el game over del BF-Drone. El `anim_log` de Mortal
  Dash muestra a BF y a V quietos en su fotograma mientras dura la nota larga. Falta: la pausa.
- Con abajo (18/12, `-Downscroll`, una captura): Space Girl a 40 s, bien; sin errores.
- **Red Terror, retocada** (19/12/2026, petición del usuario; nada de esto es del mod): **`RedTerrorStage`**, sobre `FunkyMurderStage`, con una tabla por partes de la
  canción (`PARTS`, en pasos, medida sobre su música):
  - **Cámara**: se asoma hacia la flecha que se canta, cambia de zoom en cada turno y se inclina con los golpes; en el parón (2:12 a 2:24) se acerca despacio a Doll.
  - **Oscuridad**: un negro detrás de los personajes y una viñeta, por debajo del HUD. La intro y la parte tranquila, las más negras; en el parón late en rojo con el bombo,
    y en los redobles del final de cada frase las luces fallan. Pavesas en los estribillos.
  - **Doll quita vida al cantar** (de 0,012 a 0,02 por nota), sin bajar del 15 %: no mata sola. Con la carta azul, nada.
  - **Flechas**: balanceo, saltos por carril y olas, y en el parón los dos lados se cambian el sitio hasta los 3:11. Con la carta morada, quietas.
  - Entera con el bot: 599 MB en uso, sin errores.
- **Notas largas** (20/12/2026, lo vio el usuario en las tres): el cuerpo salía 8 px a la izquierda de su flecha, porque el motor lo centraba con el ancho de la cola.
  Arreglado en `Note.hx` para todas las pieles; también descuadraba la de Ourple Guy (10 px).
- **Game over centrado** (27/12/2026, lo vio el usuario en Red Terror; en las tres): la cámara salía de la esquina de la pantalla y tardaba en llegar, a un punto que ni siquiera era BF, y
  se quedaba con el giro y el zoom que llevara la canción al morir. `FunkyMurderStage` pone `GameOverSubstate.centeredZoom` (0,7): en mitad de su dibujo, derecho y siempre igual.

### Lo-Fight, Overhead, Ballistic, Lo-Fight Erect y Overhead Erect (V.S. Whitty: X-PANSION, V-Slice 0.8, noche del 18/12/2026)

`python tools/ports/whitty.py [clave...]`. Semana `fp_whitty` ("V.S. Whitty"). Escenarios `whitty-alley` (Lo-Fight y
Overhead), `whitty-alley-ballistic` y `whitty-alley-erect` (las dos Erect), **`WhittyStage`** sobre **`VSliceStage`**.
De las Erect se porta la dificultad "nightmare" (desde el 26/12/2026; antes, "erect"; las de V-Slice se llaman "Lo-Fight (Erect)"; aquí sin paréntesis, que
Psych los deja en la carpeta).
- **Conversor de V-Slice** (`tools/ports/vslice.py`, nuevo; lo usarán VS VAMP y Mid-Fight Masses). Desde el 18/12 por
  la tarde, la caja del personaje sale de su primer baile (`start_frame_size`) y la cámara suma sus offsets globales: en
  Whitty solo cambia la cámara de Whitty (10 px más abajo).
  - Charts: notas en ms con sus notas largas; cada `FocusCamera` marca de quién es la sección; los eventos pasan como
    `VS <nombre>` con su JSON y los hace `VSliceStage`: `FocusCamera` (CLASSIC sigue al punto, INSTANT salta, el resto es
    un tween del scroll con su curva y sus pasos), `ZoomCamera` (directo o por el zoom del escenario), `SetCameraBop`
    (golpe cada N pulsos de 0,015 × intensidad en el juego y 0,03 × intensidad en el HUD, que baja con exp(-3,125 t)),
    `PlayAnimation`, `ScrollSpeed` (una sola línea con `multSpeed`) y `SetTargetBopSpeed`. Tipos de nota: `alt` → Alt
    Animation, `noanim` → No Animation; los demás conservan su nombre. GF: `combo50` y `drop70` como en V-Slice.
  - Personajes Sparrow, Animate y "multianimateatlas" (varias animaciones en otros atlas: campo `atlas` de la animación).
    Sitio: el punto del escenario es el centro de abajo del personaje; en Animate, V-Slice dibuja en x,y los límites de
    toda la línea de tiempo (comprobado con los offsets de los atlas de Whitty). Las animaciones `-hold` pasan a `-loop`.
  - Escenarios: props con zIndex, scroll, blend, alpha, escala, color y animaciones en el campo `vslice` del JSON; los
    personajes se ordenan con ellos. Una capa "overlay" (OpenFL no tiene ese blend) va como filtro de cámara
    (`shaders/vslice-overlay.frag`).
  - **Los atlas BTA 1.3 de V-Slice 0.8 traen las matrices como "MX"** y el flxanimate de Psych solo lee "M3D" (los
    personajes salían invisibles): `copy_animate` las pasa a M3D al copiarlos.
  - BF: el nuestro, colocado como el de V-Slice (`vs-bf`; `vs-bf-dead` en el game over), y la barra roja y verde de V-Slice.
- **Lo de cada canción** (scripts del mod):
  - Overhead: las flechas aparecen en los pulsos 12-15 y Whitty y BF reinician el "idle" en cada pulso en dos tramos;
    notas `xplode`: el grito de Whitty (otro atlas).
  - Ballistic: la bomba del HUD con su mecha (pasos 32-2078), pánico desde el paso 1312 (Whitty y la GF cambian de
    "idle"), oscuridad entre los pasos 1568 y 1823, tic-tac y, al acabarse la mecha, explosión: destello, BF y la GF en
    humo y el HUD fuera. Cada nota de Whitty sacude la pantalla (opción del mod, activada de serie); "thefunnyeffect"
    en el HUD en multiply.
  - Callejón Erect: farola y luz del suelo que parpadean y se apagan cuando la cámara va a BF o a la GF, ventanas de la
    ciudad cada 4 pulsos, un coche que cruza (10 % por pulso, con sonido), filtro de color de los personajes (el
    AdjustColor de V-Slice, `woc-adjustColor`) y la capa overlay (reducida a la mitad).
  - Overhead Erect: flechas e "idle" como Overhead (otros pulsos), "idle" de Whitty `-alt`/`-embarrassed` en sus pulsos,
    notas `opponentMiss` (Whitty no las toca y pasan de largo; su animación de fallo suena con Badnoise) y el evento
    **CameraPanel**: una segunda cámara de media pantalla que entra por la izquierda con un primer plano (se dibuja
    solo mientras se ve).
- Diferencias a propósito y supuestos:
  - Sin cuenta atrás (la SongCard), sin escenas ni diálogos de modo historia y nada de Pico (las Pico Mix no se portan).
    El chart alternativo "-stairs" de Ballistic (solo si es favorita) tampoco.
  - BF de Overhead Erect: V-Slice usa su BF de Animate de la 0.8, que no viene en el mod; aquí el nuestro con las cuatro
    poses "alt" del mod (`bfWhittyAlts`), colocadas alineando los pies con las de nuestro BF. La GF de Overhead Erect es
    en V-Slice una copia Sparrow (por el filtro de color); aquí la de Animate en las cinco (el filtro funciona igual).
  - La muerte falsa del juego base (1 entre 4096) se rehace con nuestro BF (decisión suya, 18/12): empieza a morir,
    vuelve atrás hasta ponerse en pie, medio segundo y muere de verdad. `-fakeout` la fuerza para probarla.
  - `PlayAnimation` sin "force": se supone que la animación se termina (no la corta el baile del pulso; una nota sí).
    Así se ven enteras la patada, "calmDown", la explosión de Whitty y la transición de la GF. La entrada de la bomba
    también se termina antes del primer "bombIdle".
  - El coche del callejón Erect va a la velocidad que tendría a 60 FPS (en V-Slice depende de los FPS).
- Pruebas (las cinco enteras en botplay, 144 FPS, peor segundo 135): Lo-Fight 353 MB en uso (425 y 623 privados con game
  over y reintentar; pausa OK), Overhead 370 (flechas que aparecen, "hey" de los dos, grito xplode; pausa OK), Ballistic
  468 y 825 privados (bomba, mecha, pánico con el viento de la GF, oscuridad, destello, humo y HUD fuera; pausa OK),
  Lo-Fight Erect 528 y 723 (luces, filtro de color), Overhead Erect 476 y 774 (CameraPanel, poses alt de BF, "idle" -alt de
  Whitty, su fallo con Badnoise en el `anim_log`); con la muerte falsa forzada (`-fakeout`) y reintentar, 582 y 946.
  Falta: la pausa de las dos Erect y mirar a mano el sitio de las poses alt de BF y la muerte falsa.

### Vamp, Violent y Vivacious (VS VAMP, V-Slice 0.8, noche del 18/12/2026)

`python tools/ports/vamp.py [clave...]`. Semana `fp_vamp` ("VS VAMP"). Escenarios `vamp-castle` (Vamp y Violent) y
`vamp-castle-evil` (Vivacious), **`VampStage`** sobre **`VSliceStage`**. Dificultad "hard" de la variación normal (las
Erect, en otro escenario, y las Pico Mix no se portan).
- Personajes: Vamp y Vamp con viento (Animate; la animación "balenci" de otro atlas no sale en estas tres y no se carga).
  BF y GF son los del juego base, que el mod no trae: los nuestros con la posición de V-Slice (`vs-gf`, `vs-gf-car` y
  `vs-bf-car`, con la nueva `vslice_psych` del conversor). La GF y BF del coche (de Psych, con el pelo al viento) vienen
  de un mod de Psych que los trae tal cual (`touhou-funkin`; hasta el 18/12/2026, del `skeletons-vs-jellybean` viejo). Lo que el mod añade a BF (`_merge`: "fuckyouu",
  "cheer" con viento y la muerte "combust") son atlas de Animate aparte (`vs-bf-vamp`, `vs-bf-car-vamp`); su offset se
  midió pintando los fotogramas y alineando los pies con el idle (corrección fija de (7, 72) sobre BOYFRIEND y (12, 72)
  sobre bfCar).
- Conversor: las capas con blend "hue" y "color" (V-Slice las pinta con sus shaders de mezcla) van como el "overlay", de
  filtro de cámara (`vslice-overlay.frag` con `blendMode`: fórmulas de W3C) y en orden de zIndex; los props con alpha 0
  que ningún script toca no se cargan (`skip_hidden`). En el game over, `VSliceStage` quita los filtros de la cámara y
  vuelve al zoom del escenario (en V-Slice un fondo negro tapa el escenario).
- **Lo de cada canción** (scripts del mod):
  - Castillo: filtro AdjustColor en la cámara (0, 3, 14, 5; en el Evil -5, 0, 22, 10) y otro en los personajes (3, 6, 0,
    -40; en el Evil -2, 4, 0, -40), nubes y polvo que se mueven (FlxBackdrop) y bandadas de 5 a 15 murciélagos cada 15-30 s
    con su sonido. Vivacious: láseres, polvo rápido y sin nubes.
  - **Notas de espacio** (Violent 21, Vivacious 45; eventos "SpaceBarNote"): receptor en medio de las flechas del jugador,
    que se separan 52 px; se tocan con la tecla de esquivar (ESPACIO), con las ventanas de las notas normales. Acertar
    da vida como en V-Slice, cuenta en la precisión y BF dice "hey" o "cheer" (al azar; sin "cheer", "hey"). Fallar
    resta el doble que una nota, salpica sangre en el HUD (cámara propia) con un destello rojo; tres seguidas antes de
    que se seque (5 s) quitan vida poco a poco 3,5 s (6 si ya va por debajo de la mitad). Pulsar sin nota también resta.
  - Nota `vampHeyNote` (Violent): Vamp dice "hey" y las notas no lo cortan.
  - Game over contra Vamp: a los 2,5 s (Vamp) o 4,5 s (Violent y Vivacious) dice una frase al azar (un 8 %, una de las
    "streamer"), la música baja y no se puede reintentar hasta que acaba. Violent y Vivacious: muerte "combust" (BF
    explota; personajes `vs-bf-combust` y `vs-bf-car-combust`, con su sonido).
- Diferencias a propósito y supuestos:
  - Sin cuenta atrás (la SongCard), sin escenas ni vídeos de modo historia (intro de Vamp, vídeos de Violent y
    Vivacious, final de Vivacious) y sin la opción de idioma de las frases (en inglés, el de serie; el mod trae también
    español y japonés).
  - En botplay el bot toca las notas de espacio (en V-Slice el bot no las toca). `-spacemiss` (pruebas) lo quita.
  - El destello de sangre: el mod le pone blend overlay, pero va en una FlxCamera normal y se supone que se pinta normal
    (rojo oscuro que se va en 1 s). El sonido de los murciélagos del Evil, una vez por bandada a 0,25, como el mod.
    Con BACK se puede salir del game over mientras habla Vamp (en el mod, no).
  - **Revisión contra el mod (18/12 por la tarde)**: la GF (`vs-gf`) gana "combo50" y "drop70" de V-Slice (también en
    Casanova); en Violent, BF dice "hey" cuando le tocaba "cheer" y no lo tiene (antes, 1 de cada 3 aciertos de espacio no
    hacía nada); los murciélagos suenan una vez por bandada (se multiplicaban); la GF de siempre y el BF del coche, con la
    caja de su primer baile (9 y 50 px más abajo). Dudoso: los "-loop" de Vamp con viento en las notas largas.
    Probado tras la revisión (bot y capturas, 18/12 por la tarde): Violent (527 MB en uso) y Vivacious (533), 120 FPS
    o más, sin errores.
  - El receptor de espacio, 22 px por debajo del centro de las flechas (como en V-Slice); las notas llegan a su centro.
- Pruebas (las tres enteras en botplay, 144 FPS): Vamp 671 MB en uso (1.129 privados; muerte y reintentar 730),
  Violent 751 y 1.274 (notas de espacio, "fuckyouu", "hey" de Vamp; muerte combust y reintentar 728; con `-spacemiss`:
  sangre, destello, fallos y vida que baja), Vivacious 558 y 955 (láseres, GF y BF con viento, "cheer"; pausa OK).
  Falta: oír las frases del game over y mirar a mano la sangre y el receptor de espacio jugando sin bot.
- Con abajo (18/12, `-Downscroll`, una captura): Vamp a 30 s, bien; sin errores.

### Glitcher y Glitcher 2026 Ver. (Hex V3, V-Slice, noche del 18/12/2026)

`python tools/ports/hex.py`. Semana `fp_hex` ("VS Hex"). Escenarios `hex-glitcher` (Glitcher) y `hex-glitcher-2026`
(Glitcher 2026 Ver., la variación "new" del mod: su chart, su instrumental, sus voces y sus texturas del escenario),
**`HexStage`** sobre **`VSliceStage`**, con el HUD de Hex en `objects/HexHUD.hx`. Dificultad "hard". "Glitcher (Remix)"
(otra canción) no se porta.
- El mod (API 0.9.0) no sigue la estructura de V-Slice: todo va por `hex/gameplay/<tipo>/<id>/` y las texturas son DDS
  (DXT5). `hex.py` las pasa a PNG y escribe los personajes con las mismas cuentas que `vslice.py` (centro de abajo del
  primer fotograma del atlas entero), reempaquetando cada atlas solo con lo que sale: bf-old y wirebf, 269 de 496
  fotogramas (128 y 88 MB de textura a 15 cada uno), gf-old 64 de 252 (180 a 52 MB). El chart pasa por
  `vslice.convert_chart` (su `song_files` apunta a `gameplay/songs/`).
- Personajes: Hex "glitcher" y Hex de cable, BF y GF viejos del mod (bf-old, gf-old) y BF de cable. Los
  "SwitchCharacters" del chart pasan a "Change Character" de Psych (pulsos 144-208 y 272-336); como en el mod, el nuevo
  sigue con la animación y el fotograma del de antes. Barra de vida con los colores de `KE_QOL.hx` (Hex rojo, BF azul).
  BF viejo y BF de cable llevan `flip_x: true` (21/12/2026): su hoja mira a la izquierda y el json de V-Slice tiene dos `flipX`, el del
  icono (false) antes que el del personaje (true); el port cogía el primero y BF salía volteado. Revisados los 513 personajes portados
  contra sus fuentes: solo estos dos.
- **Lo de la canción** (`glitcher.hxc`): con los de cable sale el fondo de cable (encima del fondo, con scroll 1 como un
  StageProp nuevo), se van el suelo y GF, y la cámara destella en rojo al entrar y al salir.
- **Borde de luz** (`CharacterRim.hx`, look "glitcher"): BF y GF viejos llevan el shader del mod
  (`hex-character-rim.frag`) con sus tablas de color (oscurece a azul y aclara el borde) y sus valores (ganancia 6 y 4
  por 0,5, 32 muestras). Los de cable y Hex no tienen look.
- **HUD de Hex y Kade Engine** (`HEX-HUD.hxc`, `KE_QOL.hx`): franjas negras arriba y abajo y dos círculos abajo (cámara
  entre la del juego y la del HUD), marco de barra propio al 0,9 de la pantalla, "Score: X • Accuracy: Y%" de Kade en
  AristaLight y el tiempo que queda en Arista arriba (sin la barra de tiempo de Psych). Notas "hex" (flechas, notas y
  colas del mod, en un atlas de Psych a 0,65 como en el mod; sin el color RGB de Psych).
- **Game over de pantalla azul** (`HexGameOverMenu.hx`, `HexGameOver`): parpadeo negro y azul cada vez más rápido, la
  pantalla con el "% complete", su sonido y luego la música, y "Retry" y "Quit" con la selección que tiembla e invierte
  los colores (`hex-persona-quad.frag`, el `personaQuad.frag` del mod con las esquinas en píxeles del juego). Reintentar:
  el botón se encoge, sale la pantalla "Keep going" y a los 2,6 s se funde a negro.
- Diferencias a propósito y supuestos:
  - Sin cuenta atrás (la SongCard), sin diálogos del modo historia ni sus transiciones, y con el menú de pausa de Psych
    (el mod tiene el suyo). Las flechas, donde las pone Psych (el mod las junta un poco hacia el centro, al estilo
    Kade) y los iconos a su tamaño (el mod, a 0,9).
  - El destello rojo y el parpadeo del game over respetan la opción de destellos (sin ella, el azul entra poco a poco,
    como hace el mod). Sin shaders, la opción no elegida del game over sale en gris. "Quit" y ATRÁS salen como siempre
    (el mod vuelve a su Freeplay con una transición).
  - El personaje del game over es uno vacío (`vocaloid-blank`): el mod no tiene animación de muerte.
  - El BF de cable sale 64 px más abajo que bf-old porque el primer fotograma de su atlas mide distinto: es lo que hace
    V-Slice con estos atlas, y se deja igual.
- Pruebas (144 FPS): Glitcher entera en botplay 469 MB en uso (657 privados; tramos de cable, destello, fondo y
  borde de luz en capturas), Glitcher 2026 Ver. con muerte y reintentar 514 MB (pantalla azul, selección, "Keep going",
  vuelta a la canción); pausa a los 30 s, 451 MB.
- **Revisión contra el mod (18/12 por la tarde)**: el motor de Hex también coloca a los personajes con la caja de su primer
  baile (BF viejo y BF de cable tienen los mismos offsets e idle, 411x412, pero su primer fotograma mide 499 y 435 de alto:
  con esa medida el de cable bajaba 64 px al cambiar; con la del baile, los pies de BF caen en y = 885, el del BF de
  V-Slice). Recolocados BF, BF de cable, GF, Hex y Hex de cable (`hex.py` con `vs.start_frame_size`).
  Probado tras la revisión (bot y capturas, 18/12 por la tarde): Glitcher hasta 1:13 (451 MB): BF normal y de cable a
  la misma altura.

### Casanova, Parish, Worship, Zavodila y Gospel (Mid-Fight Masses: Repented, V-Slice 0.6.3, noche del 18/12/2026)

`python tools/ports/mid_fight_masses.py [clave...]`. Semana `fp_mfm` ("Mid-Fight Masses"). Escenarios `mfm-void`
(Casanova), `mfm-church` (Parish), `mfm-church-rainy` (Worship), `mfm-church-stormy` (Zavodila) y `mfm-church-death`
(Gospel), **`MFMStage`** sobre **`VSliceStage`**. Dificultad "hard" de la variación normal (ni la "alt" de Casanova, ni
las Pico Mix, ni los escenarios Erect).
- Personajes: Selever, Sarvente, Sarvente enfadada, Ruv y Sarvente demonio, y el BF y la GF del mod (Parish), con la
  posición de V-Slice. Sus atlas (hasta 8192x8192, con las escenas del modo historia dentro) se reempaquetan con solo
  los fotogramas de lo que sale en la canción: GF de 256 a 52 MB, BF (con sus muertes) de 128 a 64, Sarvente enfadada
  de 256 a 135. Las animaciones de escenas (hojear la Biblia, caer, llamar por teléfono, el micrófono de Ruv...) no se
  cargan. GF sin "sad" (en V-Slice no llora al fallar, solo "drop70" al romper un combo de 70).
- BF y GF del coche (Worship, Zavodila, Gospel): el mod usa los del juego base; aquí, las texturas de Psych que ya hay
  (de `vamp.py`) con los JSON del mod (`mfm-bf-car`, `mfm-gf-car`: "idle" de BF a (-5, 0), bucles "-hold" de los
  fotogramas 10-13, cámara de GF 200 px más arriba). Su muerte (`mfm-bf-car-dead`) usa el BOYFRIEND del mod con el
  origen del coche y los offsets del JSON del coche, como hace V-Slice con un multisparrow. Casanova lleva nuestro BF
  y nuestra GF (`vs-bf`, `vs-gf`).
- Escenarios: los atlas animados (árbol de sakura, matorrales, caminos y fuego del infierno) se reempaquetan, y las
  capas se reducen según el zoom máximo de su canción (`texture_fit.fit_factor`; en la iglesia de Parish y en el
  vacío, a 0,79). La paloma (alpha 0, ningún script la usa) no se carga. Las capas a las que los scripts ponen
  `blend = 0` (degradados, luna, llamas) van en ADD.
- **Lo de cada canción** (scripts `.hxc`):
  - Casanova: fondo blanco; en los pulsos -1 y 0 de la cuenta atrás Selever hace "EYP", la cámara se acerca a él (zoom
    1,3) y vuelve (0,6), y el pentagrama gira y se va. Selever lleva una estela (`FunkTrail` de 12) y su "idle" vuelve
    a empezar en cada pulso si no canta.
  - Parish: 500 pétalos de sakura (uno al azar, 1 de cada 10 pasos, con una curva de viento).
  - Worship y Zavodila: lluvia en la cámara (`RuntimeRainShader` de V-Slice = `shaders/RainShader.hx`, escala
    altura/200; Worship de 0 a 0,24 a lo largo de la canción, Zavodila de 1 a 0,5), seis capas de niebla que suben y
    bajan, filtro AdjustColor en los personajes (tono -15 y saturación -5; en la tormenta -11 y -25) y, en Worship,
    900 pétalos. Worship: "tired" de Sarvente con su evento. Zavodila: la cámara tiembla (0,01 durante 0,1 s) con cada
    nota de Ruv.
  - Gospel: borde rojo en los tres personajes (DropShadowShader de V-Slice: `endless-us-DropShadowShader.frag`, el
    mismo; 45 grados en BF y GF, 135 y umbral 0,3 en el rival; #FF4040, brillo -45 y saturación 15). Sarvente demonio
    flota (y = -1000 + sen(t) x 100) y cada nota suya quita 0,018 de vida si queda más de 0,1.
- Diferencias a propósito y supuestos:
  - Sin cuenta atrás (la SongCard: el "EYP" de Casanova va con ella), sin diálogos, sin las escenas de modo historia
    (Parish, Worship, Zavodila y Gospel) ni el vídeo de créditos de Gospel.
  - Sin shaders (la opción "disableShaders" del mod): sin lluvia, ni pétalos de Worship, ni niebla (en la tormenta
    queda la primera capa, como en el mod); el borde rojo de Gospel y el filtro de color también se quitan (en el mod
    no dependen de la opción).
  - El "idle" del resto de personajes no se reinicia en cada pulso (lo de siempre en los ports de V-Slice); el de
    Selever sí, porque lo pide su script.
  - Los pétalos con el prefijo "00" (uno de cada seis) no tienen animación y se quedan en su primer fotograma, como en
    el mod.
- Pruebas (las cinco enteras en botplay, 144 FPS, sin saltos de cámara salvo los tres FocusCamera INSTANT de Gospel a
  los 66-67 s, que son del chart): Casanova 572 MB en uso (674 privados), Parish 492 (728; pausa OK; muerte con el BF
  del mod y reintentar 478), Worship 726 (1.296), Zavodila 624 (1.008; pausa OK), Gospel 607 (1.300; sin shaders,
  muerte con `mfm-bf-car-dead` y reintentar 681). Capturas: estela y pentagrama de Selever, pétalos, lluvia, niebla,
  filtro de color, borde rojo (comparado con y sin shaders). Falta mirar a mano el "EYP" del principio con la
  SongCard y la lluvia y los pétalos en movimiento.
- Con abajo (18/12, `-Downscroll`, una captura): Casanova a 40 s, bien; sin errores.
- **Revisión contra el mod (18/12, de día)**:
  - La barra del rival, roja para los cinco (V-Slice no la colorea por personaje; el port ponía un color a cada uno).
  - **La caja de cada personaje** (con la que V-Slice lo coloca: centro de abajo) sale del primer fotograma de su primer
    baile ('idle', o 'danceLeft' en las GF), porque V-Slice hace `dance(true)` y luego `updateHitbox()`; el port usaba el
    primer fotograma del atlas, que en este mod es otra pose: Sarvente enfadada estaba 123 px a la derecha, BF 87 px más
    arriba, el demonio 80, Ruv 62, Selever 58, Sarvente 47 (`vslice.start_frame_size`; lo encontró la revisión de Akage,
    donde cuatro Tetos con los mismos offsets solo pisan el mismo suelo así).
  - El punto de cámara suma los `offsets` globales del personaje, como V-Slice: Selever y el demonio, 50 px más arriba.
    El mismo arreglo, en `vslice.py` para todos (de los otros ports solo cambia Whitty, 10 px).
  - Gospel: la cámara no sube y baja con el demonio que flota (en V-Slice el punto se calcula al colocarlo); dudoso.
  - La estela de Selever: su retraso está en fotogramas de 60 FPS; a 144 FPS se escala para que dure lo mismo.
  - Sin tocar, dudoso: si las poses del demonio deberían quedarse a la misma altura (su script pisa la y en cada
    fotograma).
  - Worship (25/12/2026, lo vio el usuario): Sarvente se quedaba en «tired» desde el segundo 40 hasta el final, porque es un bucle y con `force` las notas esperaban
    a que acabara. Ahora la corta su siguiente nota (42,4 s). `VSliceStage.playAnimation`; ninguna otra canción tiene un bucle forzado.
  - Probado tras la revisión (bot y capturas, 18/12 por la tarde): Parish (543 MB), Gospel (662; los saltos de cámara
    de 1:06-1:07 son cortes del mod, ya estaban) y Casanova (876): pies en el suelo, GF en los altavoces, la estela.
- **BF dado la vuelta** (19/12/2026, lo vio el usuario): en las cinco, BF salía en espejo. En V-Slice el `flipX` del JSON ya cuenta con que el escenario gira al jugador,
  y aquí lo gira también `Character`: el script lo giraba una vez de más.

### Promenade, Shotgun Shell, Parasite y Godrays (Entity, demo final, Psych 0.4.2, noche del 18/12/2026)

`python tools/ports/entity.py`. Semana `fp_entity` ("Entity"). Escenarios `entity-hall` (Promenade), `entity-market`
(Shotgun Shell), `entity-void` (Parasite) y `entity-city` (Godrays), **`EntityStage`**. Charts de Kade ("KE1", los que
leía Psych 0.4.2) pasados a Psych 1.0: solo notas (no traen tipos ni eventos).
- El mod lleva la lógica dentro de `Entity.exe` (Psych 0.4.2 modificado, sin código publicado; no se ejecuta). Lo que
  se ve sale de sus archivos: los JSON de personajes y escenarios y los `stages/*.lua`. Del exe solo se sacan nombres:
  Godrays (su chart no dice escenario) va en 'city' y el escenario 'void' lleva de fondo `videos/agoti.mp4`
  ('videoBackground', con VLC).
- Personajes: Nikusa, Aldryx, AGOTI y Solazar, el BF y la GF con luz de Nikusa y de Solazar, y las GF del mercado y de
  la roca. Atlas reempaquetados con solo lo que sale: de 1.291 a 570 MB entre todos (la GF de la roca de 256 a 86, los
  BF con luz de 128 a 15-16; Nikusa, que lo usa casi todo, de 219 a 179). Shotgun Shell y Parasite llevan `entity-bf`:
  el atlas de nuestro BF con los offsets del `bf.json` del mod (el de Psych 1.0 difería hasta 17 px en algunas poses).
  Los tres BF usan el icono del mod (`icon-entity-bf`, de 3 cuadros).
- Escenarios: las capas de los Lua, con lo transparente recortado y reducidas al zoom de su escenario (`texture_fit`,
  de 0,58 a 0,74; la limusina se queda entera); los dos atlas animados de Godrays, igual. La roca de Parasite y AGOTI y
  Aldryx de Godrays solo salen sin "Low Quality", como en el Lua.
- Lo de cada canción:
  - Promenade: el salón de Nikusa. Su GF está en y = -2000 (fuera de pantalla): no se carga.
  - Shotgun Shell: el mercado de Aldryx, con la GF a la derecha de BF.
  - Parasite: la torre, la roca que flota (`onUpdate` del Lua) y el suelo, y detrás de todo el vídeo en bucle (10 s,
    sin sonido).
  - Godrays: la ciudad, la GF encima de la limusina, y AGOTI y Aldryx de fondo, cada uno a su ritmo (`onBeatHit` del
    Lua: AGOTI en cada pulso, desde el fotograma 15 en los impares; Aldryx en los pares).
- Diferencias a propósito y supuestos:
  - Escenarios con prefijo `entity-` (`hall` ya es el de Broken Reality).
  - Sin cuenta atrás (la SongCard) y sin diálogos ni escenas de modo historia.
  - El vídeo de Parasite: no se sabe dónde lo ponía el exe (en el Lua hay una línea comentada que lo movía con la
    roca); aquí tapa toda la pantalla, quieto con la cámara.
  - Game over: el BF de siempre (aquí `bf-dead`), también con los BF con luz, con la música de game over del mod
    (`music/entity/gameOver` y `gameOverEnd`, en los charts).
  - Flechas y chispazos del mod (`images/entity/Arrows` y `NOTESPLASHES`, sin colores RGB de Psych). Sus flechas miden
    como las de Psych (154x157; notas largas 50x44 y 50x64) dentro de fotogramas de 310x315 con margen casi invisible
    (alfa 2): se recorta el margen, igual en toda la animación y centrado como en el mod. Los chispazos (630x543 dentro
    de 674x587) van a 0,5 (supuesto: su escala solo está en el exe; `SPLASH_SCALE` en `entity.py` y `--only=notes`).
  - Si el exe hacía algo más en estas canciones, no se ve en sus archivos y no está.
  - Fuera: el escenario 'void-crazy', 'agoti-crazy' y Ridge (sin audio en la demo), Tutorial y lo de la base.
- Pruebas (bot, debug, 144 FPS, 0 saltos de cámara): Promenade 476 MB en uso (muerte a los 34 s y reintento, 514),
  Shotgun Shell 358, Parasite 540 (pausa a los 20 s, 449) y Godrays 367. Capturas: Nikusa a la izquierda del salón, el
  mercado con Aldryx, el vídeo y la roca que flota de Parasite, y AGOTI y Aldryx detrás de la limusina.
- Con abajo (18/12, `-Downscroll`, una captura): Promenade a 40 s, bien; sin errores.
- **Revisión contra el mod (18/12 por la tarde)**: BF con los offsets del mod, sus flechas, chispazos, icono y música de
  game over (antes, los de Psych); el salto de AGOTI en la cuenta atrás (el `%` de Haxe da negativo y el de Lua no).
  `entity.py --only=bf,notes,gameover,charts` rehace solo eso.
  Probado tras la revisión (bot y capturas, 18/12 por la tarde): Promenade (570 MB) y Shotgun Shell (431): flechas del
  mod a su tamaño (las estáticas son grises y medio transparentes en su dibujo).

### Akage Reimagined (AKAGE: Reimagined, port a V-Slice 0.8 de Scooby2372, noche del 18/12/2026)

`python tools/ports/akage.py`. Semana `fp_akage` ("Akage Reimagined"). Escenario `akage-blanco` (el `blanco` del mod),
**`AkageStage`** sobre `VSliceStage`. El chart 'hard' con el conversor de V-Slice (`vslice.py`); el título va sin los dos
puntos de "AKAGE: Reimagined" (la carpeta sale del título).
- **Personajes**: los 28 que pone el chart (123 cambios: Tetos, BF, las Mikus de un solo baile de 80-95 s, el 'bgthing'
  de fondo y 'nothing', un rectángulo blanco que no se ve sobre el fondo blanco). Su ChangeCharacter (módulo del mod, que
  los precarga todos) es aquí el 'Change Character' de Psych, que también los precarga. Las cuentas de sitio, las de
  `vslice.py`; los atlas a escala 0,7-0,8 (las siete Mikus, 'bgthing', las sombras) se reducen a lo que se ven con el zoom
  0,9 del escenario (`texture_fit`, 0,66-0,85) y todos se recortan sin pérdida: de 994 a 474 MB. Un PlayAnimation que
  cae a la vez que un cambio va 1 ms después, para que lo haga el personaje nuevo.
- **Escenario** (`blanco.hxc`): tetobg y whitebg; otherbg y la palabra transparente salen con "stage test" y "colorbg";
  la palabra AKAGE flota (12 px arriba y abajo); el meme entra deslizándose; el fantasma de Miku crece sobre la columna roja, por detrás de los
  personajes. Sin flechas del rival ni ratings.
- **Eventos del mod**: camBetter ('other': la cámara va a un punto), "Flash Camera" (con la opción de destellos),
  "White Screen", "Screen Shake", "Bounce Characters" (+40 px en cada pulso), "Float Characters", "Ghost Echo" (tres
  copias del rival detrás, con su animación y fotograma, y el rival desplazado), "Jump Image" (las caras de BF y Teto
  que saltan desde abajo), los rótulos A/AK/AKA/AKAGE/AHH/DROP IT/YEP (cámara de escenas, encima de todo) y las caras
  de Teto y de BF asustado (detrás del HUD), y NoteSwapEvent: las notas de BF (las que hay y las que faltan) pasan a las
  de Miku a 1:20 y vuelven a 1:54, con sus salpicaduras.
- **Barra de vida** (`AkageHealthbar.hxc`): la del mod (fondo, color de Teto o de Miku, Life Bar animada) con los
  iconos animados de BF, Teto (llora si BF va ganando), Miku y Teto que da miedo; la vida se mueve con retraso como en
  el mod; "Hurt Player" quita lo que diga hasta 0,25 sin bajar de 0,05, y con la Teto que da miedo (60-70 s) la vida no
  puede subir. Sin la barra, los iconos ni la puntuación de Psych.
- **Game over** (`AkageGameOver.hxc`): el BF pera centrado sobre blanco ('akage-bf-pear'), la música a los 2 s o al
  acabar su primera animación, y al reintentar 0,7 s y fundido de 1,5 s. Sonidos, los de siempre (los mismos del mod).
- **Comparada con el juego original, no con el port (28/12/2026)**: el port a V-Slice que tenemos se aparta del original (de Psych) en la cámara, los sitios, las estelas y la barra; manda el original,
  vídeo `bDaqAFWd0WM` (vídeo = canción + 1,46 s).
  - La cámara va a **tres puntos fijos** (0, −490 y 550) y no sigue a las notas. El del dibujo final (133,8 s) también es fijo: `FocusCamera` llega antes que el cambio de personaje y medía desde el BF anterior.
  - Los sitios de los personajes y de la columna roja están en `SITIOS` de `akage.py`; para rehacer solo eso, `python tools/ports/akage.py --sitios`.
  - «Move Characters», que el port no trae: tras Miku, los dos se apartan y vuelven. Las estelas, a su distancia; los rótulos, un 20 % más grandes.
  - Los iconos corren 442 px por toda la barra, sin tope; los del rival, a 0,9. El recorrido entre media vida y vida llena se supone recto: los extremos sí están medidos.
  - El degradado del segundo 138 del vídeo es la salida de Psych, no de la canción.
  - Con la Teto que da miedo (60 a 70 s) la pantalla tiembla y por los bordes se ve **negro**: detrás de una cara que tapa la pantalla no se dibuja el escenario (`AkageStage.faces`).
- **El tramo de Miku (28/12/2026; los números de ahora, en `SITIOS`)**: las nueve Miku (80-114 s) salían hasta 300 px arriba y a la izquierda del vídeo. V-Slice suma los `offsets` del personaje dos veces (sin
  escalar al colocarlo y escalados al pintar) y el 23/12 el escenario se ajustó a ojo solo para Teto y BF. `MIKU_SHIFT` en `akage.py` añade lo que falta a las Miku y a
  `tetohappy`. El game over (la pera abajo a la derecha del centro) es así también en el mod: el dibujo del bucle va en la esquina de su fotograma.
- Diferencias a propósito y supuestos:
  - Sin cuenta atrás (la SongCard), sin el menú, el modo historia ni las dificultades fácil y normal del mod.
  - Las voces: el mod carga `Voices-nothing` para los dos; aquí una sola vez como voz del rival (no se calla al fallar,
    como la copia del rival en el mod).
  - La cámara de escenas del mod (camCutscene) es aquí camOther.
  - Las flechas con el sitio de Psych; las salpicaduras, con los offsets de las de Psych del mismo tamaño (243x257).
  - Rótulos y caras a pantalla completa (2178x720), recortados a lo que se ve; las caras que saltan, reducidas a su
    tamaño en pantalla (de 4093x2894 a ~880x620).
  - "move dad" y "Camera Follow Pos" no tienen script en el mod (no hacen nada): fuera del chart.
  - La caja de cada personaje sale del fotograma del "idle" (V-Slice la mide con la animación de inicio), no del primero
    del atlas: cuatro Tetos y una Miku estaban hasta 39 px más arriba o más abajo (los pies de las Tetos saltaban al
      Probado tras la revisión (bot y capturas, 18/12 por la tarde): hasta 1:59 (575 MB), sin barra de tiempo.
    cambiar de ropa). Sin barra ni texto de tiempo (el mod no los tiene).
- Pruebas (bot, debug, 144 FPS): entera 474 MB en uso (1.057 privados), 1 salto de cámara a 2:13 (el FocusCamera
  INSTANT del chart); muerte a los 45 s y reintento, 552; pausa a los 40 s, 530. Capturas: Teto y BF sobre blanco y la
  columna roja, la estela, el rótulo AKA, la cara de Teto que salta, la Teto que da miedo con la barra, el fundido a
  blanco con el fantasma de Miku, las Mikus con las notas de Miku, el final y el game over de la pera.

### Touhou Funkin' (Psych 0.5.2h, noche del 18/12/2026)

`python tools/ports/touhou_funkin.py`. Semana `fp_touhou_funkin` ("Touhou Funkin'"): Lunadial, Flowering Night, Night of
Nights y Scarlet. Escenario `touhou-mansion` (la `mansion` del mod), **`TouhouStage`**. Sin danmaku (el mod no lo tiene).
- **Charts**: el "lunatic" del mod (el único que trae) como Hard, tal cual salvo el escenario y los nombres de personaje
  (`touhou-sakuya`, `touhou-flandre`; también en el Change Character de Night of Nights, de 1:28 a 1:46).
- **Escenario**, entero en el JSON (`objects` de Psych 1.0, como `mansion.lua`): la mansión, detrás los tres que bailan
  (Patchouli, Koakuma y Meiling, a escala 0,25-0,3 y scroll 0,95) y delante la barandilla y Cirno. Los tres de detrás
  se reducen a lo que se ven (de 8192x4096 a ~800x350: de 320 a 3 MB); la mansión, a 0,78.
- **Personajes**: Flandre recortada sin pérdida y reducida a 0,65 (zoom 0,6 del escenario), con los offsets corregidos.
  **Sakuya, desde el 19/12/2026, es la de FNF 2024 Copy-Paste** (decisión suya; `copy_paste.write_sakuya`): a su escala (1,2) mide
  800 px, por 796 de la del mod, y va con los pies y el centro en el mismo sitio. Cambian también su icono y el color de la barra. **BF es el del juego**: el `modifiedBF` del mod es el mismo dibujo (diferencia media < 1/255
  por píxel) con las animaciones de muerte dentro. GF, la de siempre.
- **Notas del mod** (con sus texturas, sin el color RGB de Psych 1.0 porque ya vienen pintadas):
  - **Knife**: fallarla quita 0,85 y BF se duele; acertarla da +0,16 y 100 puntos, y BF esquiva.
  - **Red**: igual pero sin animación de BF (las canta él).
  - **Clock**: fallarla para el tiempo (en el mod: destello, temblor y velocidad ×0,6 en 2 s); acertarla la devuelve a ×1 en 1 s.
  - **El tiempo parado, desde el 26/12/2026** (nuestro, sobre una maqueta que eligió el usuario; `objects/SakuyaNotes.hx` y `shaders/TimeStopShader.hx`, iguales en las cuatro canciones de Sakuya). Al fallar un reloj:
    - De ella sale una esfera con los colores del revés (0,55 s), vuelve (0,35 s), todo queda gris (1,2 s) y el color regresa desde ella (0,4 s). Solo en `camGame`: las flechas siguen moviéndose, a color.
    - BF, GF y los que bailan se quedan quietos (`Character.frozen`) y la música suena apagada. Solo se mueve Sakuya.
    - **Coloca cuatro cuchillos** alrededor de BF: son las cuatro siguientes flechas normales y sueltas, desde 2,2 s después, con 0,17 s o más entre dos. Se ven ya como cuchillos al bajar y cada uno sale hacia BF al llegar su nota.
      Quitan lo mismo que los del chart y cuentan para «Don't miss a single knife».
    - **Los cuchillos se ven (él, 28/12/2026)**: con cada `Knife Note` de BF, Sakuya hace el gesto de lanzar (`singRIGHT`, el más parecido) y le tira un cuchillo, que pasa de largo cuando esquiva. En las tres canciones que las
      llevan (Scarlet no tiene; Night of Nights (Classic), desde el 30/12/2026).
    - Las flechas siguen a ×0,6 hasta que se le da a otro reloj, como en el mod. Darle a uno con el tiempo parado lo echa a andar.
    - Con la carta roja, los relojes no hacen nada. Sin destellos en Opciones, pasa al gris sin invertir los colores; sin shaders, el escenario solo se oscurece.
  - **El dibujo del reloj**: desde el 26/12/2026, el de Trick or Trouble (Bikini Horrors), que eligió el usuario (`tools/clock_note.py`; el azul del mod, en su carpeta).
  - **Flandre**: no tocarla. Si se toca, cuenta un fallo, quita 700 puntos y 0,85 de vida, y destello rojo.
- **Night of Nights** (él, 29/12/2026): velocidad 3,3 (el mod, 3,6); destello largo, de 0,9 s, cuando entra Flandre (1:28, rojo y con temblor) y cuando vuelve Sakuya (1:46,8, blanco); y barras negras con el escenario casi en gris (`CinemaBars`)
  en los tres tramos tranquilos: 0:48 a 1:04, 1:49 a 2:00 y 2:12 a 2:20 (`TouhouStage.CINEMA`, en pulsos, ajustados con el volumen de la canción).
- **Evento Invert** (Flowering Night y Night of Nights): los tres personajes en modo ADD y BF congelado (su idle pasa a
  `idle-frozen`, que no existe) hasta el siguiente. El destello del mod es `fffff` (5 cifras), que Psych 0.5 leía como
  0x0FFFFFFF: casi transparente; se deja igual.
  Desde el 28/12/2026 (él), en ese parón se ve además el efecto del tiempo parado de los relojes (`SakuyaNotes.look`): solo a la vista, sin tocar flechas ni a BF.
- **Reintentar** (él, 28/12/2026): sonaba el `gameOverEnd` del FNF de siempre; ahora, el sonido del tiempo parado (`music/touhou-funkin/retry.ogg`), en las cuatro canciones de Sakuya.
- **Su `script.lua`**:
  - middlescroll forzado solo durante la canción: se pone en `create()` y se devuelve en `destroy()`, sin guardarse nunca;
  - cámara fija en un punto por personaje que se asoma 20 px hacia la flecha que canta;
  - los dos textos de abajo a la izquierda (arriba con downscroll): la frase de cada canción y "<nombre>" (el mod añadía
    "(Psych Engine 0.5.2h)"; quitado el 26/12/2026: ninguna canción enseña el nombre de un motor);
  - el sonido `death` a 0,7 al morir (no en modo práctica).
- **UI**: sus calificaciones (`touhou-funkinUI/`: "Phantasmal!" etc.); números y combo, los del juego. Su `gameOver.ogg`
  y su `tea-time.ogg` (pausa), que en el mod pisaban la música del juego, aquí solo en estas canciones.
- Fuera: diálogos (solo de historia), Seal Note y el evento Switch Scroll (ninguna canción los usa).
- Pruebas: las cuatro enteras en botplay, 144 FPS (peor segundo 140) y sin saltos de cámara. Picos: Lunadial 332 MB en uso,
  Flowering Night 382, Night of Nights 384, Scarlet 448; game over con reintentar, 646. Pausa con su música. Capturas: el
  middlescroll, los cuchillos, el cambio a Flandre, el Invert, los textos y la pausa.

### Ursed (Hit Single, motor propio derivado de Psych, noche del 18/12/2026)

`python tools/ports/hit_single.py`. Semana `fp_hit_single` ("Hit Single"): Ursed (semana ISAAC del mod) y Let There Be Light
(semana LTBL, más abajo; Silly Billy está anotada). Escenario `hit-single-isaac` (su `stages/isaac.hx`),
**`UrsedStage`**.
- **Chart**: el único que trae ("Normal") como Hard, con sus eventos dentro. Dos eventos de su motor que Psych 1.0 no
  tiene, renombrados: `Set Property beatsPerZoom N` → **"Hit Single Bop"** (bote de cámara cada N pulsos; 1111111111 =
  nunca) y el `cutDie` → **"Hit Single Cut"** (la cámara del juego se queda en negro al final). Los `Set Property` de
  `defaultCamZoom` y los `Add Camera Zoom` son los de Psych.
- **Vida de 3 corazones**: cada fallo (no las notas largas) quita medio, con 1 s de invulnerabilidad en la que BF parpadea
  y se duele; con el sexto, Isaac muere. La barra de vida de Psych no cuenta (ganancia y pérdida a 0).
- **HUD de papel**: el nombre de la canción arriba sobre un brochazo; abajo la puntuación sobre un papel (SCORE, RATING y
  ACC, con sus dos fuentes); el marco de corazones con los iconos de Isaac y BF; una base de pergamino detrás de las
  flechas. Sin calificaciones ni combo ni el resto del HUD de Psych; las flechas del rival no se ven.
- **Flechas y chispazos** del mod (sin RGB), 50 px a la derecha y 15 hacia dentro como en el mod; notas largas opacas.
- **Cámara**: el `cameraOffset` de cada animación (su motor) asoma la cámara 30 px al cantar.
- **Personajes**: BF, GF e Isaac ("the Ursed") de la semana, a su tamaño (~40 MB), con sus sombras.
- **Muerte** (su `substates/death.hx`, aquí `UrsedGameOver`): suena la muerte de Isaac, la música se calla, la canción se
  congela, BF hace su animación y 0,5 s después sale el diario ("Dear Diary...") encima de la escena: ACEPTAR reintenta,
  ATRÁS sale. El sonido de muerte no suena en modo práctica.
- Pruebas: entera en botplay, 144 FPS (peor segundo 141), sin saltos de cámara, pico 358 MB en uso (456 privados);
  muerte con `-Die 20` y sin bot (los corazones caen de medio en medio; a los 12,5 s muere): diario, reintentar y salir
  bien. Capturas del rótulo, los corazones, el pergamino, el papel de la puntuación y las sombras.

### Let There Be Light (Hit Single, motor propio derivado de Psych, noche del 18/12/2026)

`python tools/ports/hit_single.py` (`write_ltbl`; la semana `fp_hit_single` pasa a llevar Ursed y esta). Escenario
`hit-single-ltbl` (su `stages/ltbl.hx`), **`LetThereBeLightStage`**; el game over, su `scripts/menus/substates/VideoGO.hx`.
- **Chart**: el único ("Normal") como Hard. Sus eventos: "Change Scroll Speed" (el de Psych) y "vid" (la escena).
- **Personajes**: Mega Man y Dust Man de las dos fases, tal cual (~90 MB); los de la fase 2 se precargan al empezar (su
  `addCharacterToList`). Sin animaciones de fallo: al fallar, BF hace la de la dirección y parpadea en blanco 1 s (su
  `useMissColoring` con color blanco y su `missShit`).
- **Fase 1**: el fondo de luz. Las flechas del jugador a la izquierda y las del rival a la derecha (su `opponentSwap`) y la
  barra de vida dada la vuelta (su `flipBar`: la parte y el icono de BF a la izquierda).
- **Pasos 824-832**: todas las flechas se desvanecen y van al centro. El evento "vid" funde el HUD en 0,75 s y pone la
  **escena** (`videos/hit-single/ltbl/scene.mp4`, 49,5 s con la letra, sin sonido: la música es la del Inst) a pantalla
  completa en camHUD, a la par de la música (`SyncedVideo`: pausa y desfases). **Pasos 1081-1086**: vuelven las flechas del
  jugador, ya en el centro, y se toca encima de la escena (con abajo, 50 px más arriba, como en el mod, para no tapar la
  letra). Paso 1090: las voces, a tope.
- **Fase 2** (al acabar la escena, su `p2`): destello naranja, el desguace con el fuego (ADD) y la chatarra entre Dust Man
  y BF, los dos en el centro; la cámara de 2,3 de zoom sobre Dust Man a 1,0625 en 2 s, y luego 1,0625 con el rival y 0,93
  con BF; el logo de la canción abajo (arriba con abajo) que se va en 8 s; del HUD, solo la puntuación.
- **Cámara**: la de Psych con el `cameraOffset` de cada animación (su motor), como en Ursed.
- **Muerte** (`LTBLGameOver`): la escena se congela, el HUD se funde, la cámara se acerca a BF y la música se ralentiza
  hasta apagarse (0,625 s); golpe, BF se deshace (la animación de su fase, 2 s; suena la muerte) y, a la vez que la
  escena funde a negro, los vídeos del game over (entrada; a los 4,05 s el bucle). ACEPTAR, ya en el bucle, pone el del
  final y reintenta.
- Diferencias a propósito y supuestos:
  - La escena va detrás de las flechas y del HUD (el mod la añade la última en camHUD, pero las flechas del jugador
    vuelven a mitad de ella para tocarlas).
  - Con la carta morada o con middlescroll, las flechas no cambian de lado ni se mueven (solo se desvanecen y vuelven).
  - ATRÁS sale del game over (en el mod no se podía).
  - Las dos muertes se cargan en segundo plano: la de la fase 1 al empezar y la de la fase 2 durante la escena, y la de
    la fase 1 se libera al acabar ésta (el mod cargaba las dos al empezar). La de la fase 1 solo se ve con la cámara a
    0,775 (la del game over) y va reducida a eso (194 → 116 MB, `LTBL_PRE_DEATH`); la de la fase 2 (183 MB), entera.
  - El destello naranja respeta la opción de destellos.
  - La imagen `LetThereBeRemaster-downscroll.png` de la semana no la usa ningún script: no se copia.
- Pruebas (18/12): entera en botplay 822 MB en uso (1.423 privados), 144 FPS, un salto de cámara a los 138,7 s (el corte
  a la fase 2); muerte en la fase 1 (60 s y, ya con la muerte reducida, 30 s: 688 MB) y en la fase 2 (160 s: 884 MB),
  con los vídeos del game over y reintento bien; pausa a mitad de la escena bien. Con abajo (capturas a 40 y 150 s, 823 MB):
  barra y puntuación arriba y flechas abajo en las dos fases. Sin probar a mano.
- **Retocada el 19/12/2026** (petición del usuario; nada de esto es del mod):
  - **Flechas**: las del jugador empiezan a la izquierda también con la carta morada. Cuando se van las del rival, en vez de esconderse van una tras otra al centro, dando
    una vuelta (pasos 832 a 856), y vuelven ahí encima de la escena.
  - **Rayos de Dust Man** (`objects/RayAttacks.hx`): la mecánica de las sierras de QT, con su aviso y sus sonidos. Dos avisos, a dos pulsos y a uno, y el rayo; se
    esquiva con ESPACIO (0,22 s a salvo) y que te dé cuesta media barra de vida. Son 39, en once tandas, en pulsos sin notas cerca; dos van dobles. Los dos primeros
    enseñan la tecla y no matan.
  - `PlayState.attackHits` cuenta los golpes: la estrella «Dodge every attack» pide cero. Con las dos estrellas, la nota de PIPIPI CRIES (`specs/codes.md`).
  - Para probar: `-nododge` (no esquiva ninguno).
  - Entera con el bot (20/12): 870 MB en uso, 144 FPS (peor segundo 124), sin errores.

### Silly Billy (Hit Single, motor propio derivado de Nightmare Vision, noche del 18/12/2026)

`python tools/ports/hit_single.py` (`write_silly_billy`; la semana `fp_hit_single` pasa a llevar las tres). Escenario
`hit-single-billy` (su `stages/billy.hxs` y `songs/silly-billy/healthbar.hxs`), **`SillyBillyStage`**. El motor es el de
Nightmare Vision (en el exe, el paquete `modchart.modifiers`); la referencia para el modchart es su código público
(NMVTeam/NightmareVision, commit `c3f33ee`, diciembre de 2024: `ModManager`, los modificadores y su `PlayState`).
- **Chart**: el único como Hard. Sus eventos sin nombre (`zoomin`, `hurt`, `setZoom`, `removeLock`) pasan a "Silly Billy";
  su "Set Zoom" (multiplica el zoom de la cámara) a "Hit Single Set Zoom"; `beatsPerZoom` a "Hit Single Bop"; "ill make" e
  "icon switch" se quedan; "Add Camera Zoom", "Play Animation", "Change Character" y `cameraSpeed`, los de Psych.
- **Personajes**: BF y los cinco Lookalike (el grande, el pequeño y las dos transformaciones), reempaquetados sin pérdida
  (~290 MB); el `cameraOffset` de cada animación sigue en su JSON. p2exe no sale (y su imagen no está en el mod).
- **Capas**: en su motor, los `add` de un escenario van a su grupo y se ordenan por `zIndex`: espejo, flechas y notas del
  rival, suelo, marco, rival, letra animada, BF, esquina y negro. En el HUD: viñeta, vídeo, franjas, letra de texto, la
  barra y las flechas de BF (encima del vídeo: se toca durante él).
- **Flechas del rival** (su modchart): en la cámara del juego, dentro del espejo. `transformX` 730, `transformY` 400,
  `transformZ` 0,25 (perspectiva: ×1,333 desde el centro), `flip` −0,25, `boost` 1 (las notas salen de detrás del suelo y
  aceleran al llegar), `sudden` 0,9 con `suddenOffset` 1 y `alpha` 0,5. `BillyStrumDrawer` las pinta en su capa con esas
  cuentas y deja la geometría de Psych intacta (aciertos y recortes de notas largas siguen igual).
- **BF**: `opponentSwap` y `alpha` de su modchart. "pre" (289 s) apaga las flechas de los dos y el HUD; "vid" (303 s) pone
  `SO_STAY_FINAL.mp4` en el HUD; "hud in" (314 s) trae las de BF al centro encima del vídeo; al acabar el vídeo, filtro
  azul (`blue.frag`) en el juego y el HUD, y las flechas vuelven a la derecha en 2 s; "die" (362 s), negro y se apagan.
- **Inicio**: `open.mp4` (camOther, ×1,5) al empezar, sin sonido; al acabar, el juego aparece con zoom 1,125 y destello.
- **Cámara**: zoom 0,625 en el rival y 0,5 en BF, cada fotograma (su `onMoveCamera`), salvo con el zoom bloqueado
  (`setZoom`, "pre"); más `zoomin`; bote cada 4 pulsos (1 entre los pasos 2064 y 2192), sin el tope de 1,35.
- **Final**: "anim" (291 s) esconde al rival y pone la letra animada (`lyric`, atlas de Animate); "txt" la letra de abajo
  (Times New Roman); "break mirror" rompe el espejo con destello, temblor y sonido; "black" funde a negro.
- **Barra de vida** (su `healthbar.hxs`): marco, la barra de BF (azul a blanco) y la de Billy (rojo oscuro), el icono de BF
  (otra cara con menos del 20 %) y el de Billy con 5 caras ("icon switch"); la puntuación debajo, a la izquierda.
- **Las notas largas curan por trozos** (`PlayState.sustainsHeal`, 25/12/2026), como en su motor: el rival también quita por cada trozo.
- **Vida**: el rival quita la mitad de la vida de la nota al cantar (con 0,1 o más: no mata) y "hurt" quita 0,05 con más
  de 0,5; los dos con `drainHealth` (la carta azul los quita).
- Diferencias a propósito y supuestos:
  - El brillo blanco del `sudden` no se hace: le toca a notas a más de 1,5 s, que están fuera de la pantalla.
  - Su motor deja los vídeos y la letra en su último fotograma al acabar; aquí se esconden (si no, taparían el final).
  - La `y` de su barra de vida es la de su HUD (la de Psych 0.6: barra de fondo a 0,89 de la pantalla + 4).
  - Las cifras del combo se ven (su script solo quita la calificación y el texto del combo).
  - Su game over es el normal del motor: aquí, el de Psych.
- Pruebas (18/12): entera en botplay 673 MB en uso (1.211 privados), 144 FPS (peor segundo 131), sin saltos de cámara ni
  errores; capturas de todo lo de arriba bien. Muerte a los 30 s y reintento (673 MB); sin shaders con muerte a los
  345 s, tras el filtro azul, y reintento (690 MB); pausa a mitad del vídeo bien. Con abajo (capturas a 20 y 45 s, 667 MB):
  la barra arriba, las flechas de BF abajo y las del rival en el espejo, del revés. Sin probar a mano.

### Termination (QT, Psyched Up Edition v2.2, port a Psych 0.5 de Hazard24; noche del 18/12/2026)

`python tools/ports/qt.py`. Escenario `qt-street-termination` (su `street-termination`), **`TerminationStage`** y
`TerminationGameOver`. El mod lleva la lógica dentro de `QT.exe`: sale de su código público
(github.com/Hazardous2468/QT-mod, carpeta `PSYCH ENGINE`: `source/PlayState.hx`, `GameOverSubstate.hx` y `Note.hx`).
- **Chart**: `termination.json`, el "Very Hard" (el `-hard` es "Classic", la versión vieja), como Hard. "Change Character
  OPTIONAL" pasa a "Change Character"; "Alt Idle Animation", "Screen Shake" y "Set GF Speed" son los de Psych; los demás
  eventos los hace el escenario.
- **Personajes** `qt-*`: KB, BF y GF y sus versiones "404" (pantallazo azul, 190-225 s), reducidos al zoom de la calle
  (0,86, el del game over) y reempaquetados sin pérdida con solo las animaciones de la canción (BF sin hey, ataque ni
  susto; GF sin cheer, notas ni pelo): de 1,15 GB a 264 MB.
- **Calle**: normal, con error (glitch, `streetBG state` 1, con temblor) y pantallazo azul (2); la tele de la izquierda
  con sus pantallas (`streetTV state`: instrucciones, "good luck", aviso, "watch out", los símbolos, error y pantallazo).
- **Sierras de KB**: KB_Alert / KB_AlertDouble (sonido, cartel en camHUD y viñeta roja si hay destellos), KB_AttackPrepare
  (prepara la sierra y avisa) y KB_AttackFire / KB_AttackFireDOUBLE (dispara: temblor de cámara y HUD). Se esquiva con la
  tecla de **esquivar (ESPACIO)**: 0,222 s a salvo, 0,102 s de recarga; en botplay se esquivan todas. Si no, a los 0,09 s
  quita 0,265 de vida, BF queda aturdido 0,495 s (no puede pulsar, los fallos quitan el 19,5 %, ni canta ni falla encima)
  y, si tenía vida de sobra, sube el **suelo** de la vida 0,51125 (la barra se acorta por la derecha y por debajo del
  suelo se muere); si cae por debajo del suelo, o es la cuarta, mata.
- **Pinzas** (KB_Pincer 0-24, 86-173 s): agarran flechas del jugador y las mueven, cruzan y giran como en el mod; las
  dos últimas agarran las flechas de los lados y el HUD tiembla (138-173 s, con "Alarm Gradient" a los lados).
- **Vida "Very Hard"**: +28,8 % de vida perdida y +5,1 % ganada (los eventos `newLossMultiplier` y
  `newHealthGainMultiplier` lo cambian en la canción); las flechas que hacen daño quitan lo de Psych 0.5 (0,3; 0,1 las
  largas) y BF pone la cara de golpe; KB quita vida al cantar (`newDadDrainHealthValue`, con los tramos del mod según la
  vida y las sierras recibidas; nunca mata).
- **Entrada y salida**: las flechas empiezan escondidas y entran una a una con temblor (TerminationIntro); al final se
  van (TerminationOutro). GF asustada de 190 a 225 s (gfScared).
- **BF y GF, los de Mario's Madness** (él, 30/12/2026): `bf` tiene todo lo que pide la canción (esquivar, golpe y fallos). `gf-mm` no tiene susto: está triste el medio segundo de antes y de después del pantallazo
  azul; dentro siguen `qt-bf-404` y `qt-gf-404`, con sus poses. Muere la calavera, con su música (`GameOverCustom.skullSounds`). `qt-bf` y `qt-gf` ya no los usa ninguna canción.
- **Game over** (`TerminationGameOver`): al empezar el bucle la cámara se aleja (0,86) y sale el motivo
  ("Died due to missing a sawblade. (Press Space to dodge!)", con la tecla que tenga; "Died to a hurt note. (Health)";
  "Died to missing a note. (Health)") y, si fue la sierra, la sierra clavada a la izquierda.
- Diferencias a propósito y supuestos:
  - Con la carta morada no salen las pinzas ni tiembla el HUD (las flechas no se mueven), y la entrada solo funde.
  - La barra más corta es nuestra barra con menos ancho y el resto en negro (el mod hacía otra barra).
  - Sin la dificultad "Classic", el logro de las sierras ni la opción del mod que cambia el golpe de la sierra por un "bonk".
- Pruebas (18/12): entera en botplay 564 MB en uso (994 privados), 144 FPS, sin saltos de cámara; sin bot, la primera
  sierra (8,1 s, de las que matan, como en el mod) mata y sale su texto; con `-nododge` (pruebas: en botplay solo
  esquiva las que matan) las sierras de 35 y 37 s acortan la barra y la tercera mata (602 MB); muerte por las flechas
  que hacen daño (`-Hit "Hurt Note"`) con su texto; pausa a mitad de las pinzas; reintentos bien. Con `-animlog`, los
  tres "404" entran a los 190,3 s y vuelven los normales a los 224,9 s (568 MB, peor segundo 137 FPS). Con abajo
  (captura a 40 s, 583 MB): barra y puntuación arriba, flechas abajo. Sin probar a mano.
- **Revisión contra el mod (18/12 por la tarde)**: GF asustada ya no baila en cada pulso (vuelve al acabar el susto);
  fallar una flecha normal quita 0,125, como el `Note.hx` del mod (Psych quitaba 0,1); las notas largas no dan vida ("no
  health gain on sustain notes"); las flechas de KB rebotan 22 px al cantar (0,125 s); RESET dice "Reset button pressed."
  en el game over. Dudosos: el hitsound del mod y el `noteOffset` de la alerta y la sierra (preferencias del jugador).
  Probado tras la revisión (bot y capturas, 18/12 por la tarde): hasta 3:21 (585 MB), 111 FPS o más.

### Doki Doki Takeover Plus: el colegio (motor propio derivado de Kade, noche del 18/12/2026)

`python tools/ports/ddto.py`. Semana `fp_ddto` ("Doki Doki Takeover"): High School Conflict, Your Reality (Takeover Mix),
Poems n' Thorns y Your Demise. Escenarios `ddto-school` (su `school`) y `ddto-school-evil` (su `schoolEvilEX`),
**`DDTOStage`**. La lógica sale de su `source/PlayState.hx` (código público, Apache 2.0).
- **Charts** (Kade, con el envoltorio `song`): la columna pasa a la de Psych según `mustHitSection`; tipo 1 → "Alt
  Animation", tipo 2 → **"DDTO Markov"**; `centeredcamera`, `milfZoom` y `noteSwap` se copian a la sección y los lee el
  escenario. Las secciones `altAnim` de un rival con `idle-alt` llevan "Alt Idle Animation" (Kade bailaba con
  `dance(altAnim)`). El `offset` del chart (5 ms en Your Demise) es el mismo que el de Psych.
- **Personajes** `ddto-*`: BF, BF enfadado, GF, GF sin GF (solo altavoces), Monika pixel, Monika grande, Senpai jugable y el
  dúo, reempaquetados sin pérdida (solo sus animaciones; a escala 6, como en el mod). Los desplazamientos que el mod suma
  en código van en el JSON del escenario (BF +200/+220, GF +180/+300) o del personaje (Monika grande +300/−69).
- **Colegio** (`ddto-school`): el de la semana 6 a ×6; en Poems n' Thorns, las chicas del fondo asustadas ("BG fangirls
  dissuaded") bailando a cada pulso.
- **Colegio maldito** (`ddto-school-evil`), con el `evilswap` del mod: versión 0 (colegio rojo animado, Monika pixel), 1
  (espacio que se desliza, Monika grande, zoom 0,9, BF 40 px más abajo) y 2 (pétalos). El cambio de Monika va en el chart
  ("Change Character"); el fondo, el zoom, el ruido rojo (`HomeStatic` reducido a 2/3, en el HUD) y BF, en el escenario.
  Your Demise: pantalla negra a los pasos 1, 264 y 1864, cambios a los 328, 585, 840 y 1640 y zoom 1/1,3 alternando.
- **Cámara del mod**: en cada paso mira a quien canta la sección con los puntos propios de cada personaje (Monika −25/−430,
  Senpai −100/−430, el dúo 0/−400, Monika grande −250/−300; BF −400/−300 en el colegio, fijo en el maldito), o al centro
  en las secciones `centeredcamera`. En las `milfZoom`, golpe de zoom en cada pulso.
- **Poems n' Thorns, drenaje** (24/12/2026, petición del usuario; el mod no lo tiene): cada nota del rival quita 0,028 de vida (de 2), sin bajar de 0,2 (`DDTOStage.DRAIN`). Va por `PlayState.drainHealth`: la carta azul lo quita.
- **Vida como el mod**: Sick +0,1, Good +0,04, Bad −0,06, Shit −0,1 (las notas largas no dan); fallo −0,04.
- **Notas markov**: sus dibujos (la sexta fila de sus flechas pixel, `pixelUI/ddto/NOTE_assets-markov.png`). Tocarlas
  mata; el bot no las toca, dejarlas pasar no es fallo y su ventana es más estrecha (lateHitMult 0,3, earlyHitMult 0,2).
  Las del rival no hacen cantar a Monika (en el mod solo cuentan en modo espejo).
- **Revisión contra el mod (18/12 por la tarde)**: Monika va donde la pone el código del mod al colocar al rival (pixel
  +150/+10, grande +15/+10 y, en la versión 1 del colegio maldito, +300/−69 más); la precisión del HUD es la del mod
  (1 / 0,9 / 0,7 / 0,4 por rating y −1 por fallo, no la de Psych).
- **Comparada otra vez con su código (30/12/2026)**: la cámara **no mira a nadie hasta el primer paso**; está desde antes de la cuenta atrás en el centro de la escena (`moveCamera('centered')` y `focusOn` en su
  `create`). Aquí empezaba en el sitio de GF y viajaba hasta su punto: él lo vio en Epiphany (`DDTOStage.centerCamera`; vale para todas). La calificación sale donde en el mod ((569, 540), y (519 + 45·i, 640) los
  números, que no salen por debajo de 2 y se van a la vez) y Poems n' Thorns se salta media sección al empezar, como allí.
  Probado tras la revisión (bot y capturas, 18/12 por la tarde): High School Conflict (379 MB) y Your Demise entera
  (414), sin errores.
- **HUD** (`objects/DDTOHUD.hx`): su barra de vida (marco opaco debajo del relleno), "Score | Breaks | Rating" con sus
  letras de Wife3 y su FC en Aller, iconos de tres caras (normal, perdiendo, ganando), rótulo arriba a la derecha (nombre,
  artista y la pluma; VCR en las pixel) que entra al empezar y sale a los 3 s, barra de tiempo con degradado de los
  colores de BF al rival y "Nombre (m:ss)", BOTPLAY en Riffic. Sus flechas pixel y chispazos (volteo al azar, donde los
  ponía el mod), sin el RGB de Psych.
- **Pausa** (`DDTOPauseSubState`): el dibujo de la canción entra por la derecha, el panel y el logo del mod por la
  izquierda con rebote, música `disco`, nombre y "Blue balled" ("Pastad" si juega Senpai) en Aller, opciones en Riffic
  con borde rosa. Sin los textos de desfase por canción (el juego no lo tiene).
- **Game over**: el BF pixel muerto del mod o Senpai (Your Reality), con sus sonidos y su música (`-pixel` con Senpai). Con Senpai la cámara va 50 px más abajo y se aleja 0,15 en 0,35 s (`SenpaiGameOver`, 30/12/2026).
- Fuera: diálogos (solo de historia), costumes y el huevo de pascua de O+P (fondo viejo del espacio).
- Pruebas: las cuatro con el bot, 144 FPS (peor segundo 141) y sin saltos de cámara. Picos: High School Conflict 311 MB en
  uso, Your Demise 354, Poems n' Thorns 389 (con la pausa), Your Reality 393 (con game over y reintentar); muerte y
  reintentar de BF en High School Conflict, 338. Capturas: cámara a los dos lados, el dúo con la cámara al centro, las
  chicas del fondo, los tres cambios del colegio maldito, las markov, la pausa y los dos game over.

### Doki Doki Takeover Plus: el festival (noche del 18/12/2026)

Mismo `ddto.py` y `DDTOStage`, en `fp_ddto`: Beathoven (Natsuki Mix), It's Complicated (Sayori Mix), Crucify (Yuri Mix) y
Glitcher (Monika Mix). Escenarios `ddto-festival` (su `dokifestival`) y `ddto-glitcher` (su `dokiglitcher`).
- **Personajes**: BF, GF, Natsuki, Sayori, Yuri y Monika del mod (`ddto-bf`, `ddto-gf`...), reempaquetados sin pérdida
  y sin las animaciones que estas canciones no usan (la cuenta atrás y el cuello roto de GF, el "hmph" de Natsuki...).
- **Festival**: el club de noche a ×1,6 (fondo lejano, sala, luces del fondo animadas, pancarta), las Dokis que no cantan
  bailando cada dos pulsos donde las pone el mod según el rival, y delante las mesas y las luces (reempaquetadas sin
  pérdida; las Dokis del fondo, reducidas a 0,7, el tamaño al que las ponía el mod). GF sin parallax, como en el mod.
- **Oscuridad del festival**: personajes y Dokis del fondo teñidos de 0x828282 (`Character.isFestival` del mod).
- **Bloom del mod** (`shaders/DDTOBloomShader.hx`, su `BloomShader`) en la cámara del juego: rango 0,1, paso 0,005,
  umbral 0,8, brillo 7. Solo con los shaders activados en las opciones.
- **Cámara**: el rival a +150/−100 de su centro (Monika 50 más abajo), BF a −100/−200; al centro según el zoom.
- **Rótulo y barra de tiempo**: entran en su paso, como en el mod ("playManually"): Beathoven 192-252, It's Complicated
  260-320, Crucify 128-192, Glitcher 64-128.
- **Calificaciones "Doki!!"** del mod (`ddtoUI/`, `stageUI` `ddto`) y sus flechas normales (`ddto/NOTE_assets`) con el
  chispazo de las Dokis.
- **Glitcher**: pasa al colegio pixel y vuelve (`gopixel` y `becomefumo` del mod) a los pasos 576/832, 1088/1343 y cuatro
  veces seguidas entre 1360 y 1472. En el cambio: el colegio a ×7, los tres personajes pixel ("Change Character" en el
  chart, con sus desplazamientos del festival sumados: `ddto-*-pixel-glitcher`), flechas y calificaciones pixel
  (`stageUI` `ddto-pixel`), puntuación y BOTPLAY en VCR, zoom 1,05, sin Dokis del fondo ni tinte, y el bloom con umbral
  1. Las notas de las secciones `noteSwap` ya vienen pixel (se recargan al empezar con la escala de Psych para sus notas
  largas). Antes de cada cambio, el pixelado del mod (`shaders/DDTOPixelShader.hx`, su `PixelShader`) sube en una
  sección y baja en 0,7 secciones.
- **Game over**: nuestro BF de siempre (el "bf" del mod es el mismo) con la música de game over del mod.
- Pruebas: las cuatro con el bot, 144 FPS (peor segundo 133) y sin saltos de cámara. Picos: Beathoven 426 MB en uso,
  Crucify 389, Glitcher 455, It's Complicated 455 (con game over y reintentar). Capturas: el festival con cada rival y sus
  Dokis del fondo, los tramos pixel de Glitcher (fondo, personajes, flechas, fuentes) y la vuelta al festival.

### Doki Doki Takeover Plus: Epiphany (noche del 18/12/2026)

Mismo `ddto.py` y `DDTOStage`, en `fp_ddto`: **Epiphany** y **Epiphany (Lyrics)** (su dificultad "hard": otro chart, Monika
con vestido, las voces con letra y la letra en pantalla). Escenario `ddto-epiphany` (su `clubroomevil`).
- **Personajes**: Monika grande, con vestido y la de su game over, reempaquetadas sin pérdida (8192² → 144, 192 y 108 MB de
  textura). BF y GF no se ven (el mod los quitaba); BF sigue ahí para el icono.
- **Escenario**: el cielo y las nubes que se deslizan, la sala y la luz de la ventana en la cámara del juego, con el bloom
  del mod (umbral 0,95, brillo 8). Encima, una **segunda cámara** (su `camGame2`, con el mismo encuadre y un zoom de
  `defecto + 0,95 × (el de la del juego − defecto)`): el fondo de corazones (`DDTOColorMaskShader`, su `ColorMaskShader`),
  la mesa, Monika, las luces en modo SCREEN y el popup de "borrar" (844 fotogramas). Las nubes, la ventana y las luces
  se encienden y apagan con su `floatshit` (pasado a segundos). Con "calidad baja", sin nubes, luces ni corazones, como el
  `lowEnd` del mod. La cámara, siempre en (600, 300).
- **Por pulso** (su `beatHit`): zooms a 0,94/0,8/1/0,9 en los pulsos 4, 72, 580 y 648; corazones del 585 al 648; el popup en
  el 648; la última nota de Monika (776-783); iconos quietos (785: BF gana si la barra pasa de 90 o pierde si baja de
  20, y Monika sale perdiendo); se van el icono y las flechas de Monika (788); fundido
  a negro (790).
- **Letra** (Lyrics): `lyrics.txt` del mod ("paso::frase") en HK Grotesk, en el HUD a 0,72 de la altura.
- **Markov**: 248 en la normal (las del jugador) y 114 del rival; 27 del rival en la versión con letra, y desde el 30/12/2026 (él) también las 248 del jugador, en los mismos segundos y carriles
  (`tools/epiphany_markov.py`): ninguna cae encima de una nota suya, y la más cercana está a 57 ms, como en la normal. Las del rival
  no hacen cantar a Monika (el mod solo las usa en modo espejo). Sus
  flechas markov normales: `ddto/NOTE_assets-markov` (sus fotogramas "markov ..." con el nombre de los normales).
- **Game over** (`EpiphanyGameOver`, un `GameOverCustom`): muere Monika grande (la de su game over o, en la de la letra,
  ella misma) donde estaba (la normal, en (190, −135), como en el mod: 30/12/2026), sin voltear ni mover la cámara, con su sonido y sin bloom. El susto del 5 % al tocar una
  markov: su animación y `JarringMonikaSound`; el mod cerraba el juego después, **aquí vuelve al menú** (a propósito).
- Fuera: los diálogos, y el final distinto de cuando ya la habías ganado (el encogimiento de hombros).
- Pruebas: las dos con el bot, 144 FPS (peor segundo 128 al empezar) y sin saltos de cámara. Picos: Epiphany 528 MB en uso
  (560 con game over y reintentar), Lyrics 586. Capturas: Monika en la sala, los corazones, el popup, las markov, la letra,
  el final, el fundido y los dos game over.
- Con abajo (18/12, `-Downscroll`, una captura): Epiphany a 40 s (barra arriba, tiempo abajo), bien; sin errores.
- Pausa a 60 s: la de DDTO, bien (477 MB).

### Markov (Doki Doki Takeover BAD ENDING, Psych 0.5.1 modificado, noche del 18/12/2026)

`tools/ports/ddto_bad_ending.py` y `states/stages/BadEndingStage.hx`, en su propia semana de Freeplay (`fp_ddto_bad_ending`).
Manda el build de disco (01/07/2022); la lógica sale de su `PlayState.hx` de esa fecha (commit `15c19da` del repositorio
público de Team TBD, Apache 2.0). Escenario `be-markov` (su `markov`), stageUI `badending` (sus "Doki!!" y números).
- **Personajes**: BF triste, Yuri en el armario, de cerca, loca y con sangre, la GF de siempre y la de Markov (con sus
  glitches dibujados) y el BF del game over (esqueleto con el micro en el suelo), reempaquetados sin pérdida (de 960 a
  480 MB de textura). Sus flechas rosas de 2022 y sus chispazos (dos por color).
- **Escenario**: el cielo de Monika grande que se desliza, la sala del vacío a ×1,3, el boceto animado, el papel del
  poema y el armario de cerca. "Change Stagnant Stage" cambia entre ellos con su zoom (armario 1, sala 0,8, poema 0,9).
- **Sus eventos** (el tercer valor del mod va detrás de una coma en el segundo; renombrados con "BE "): visibilidad de
  personajes y flechas, oscuridad sobre el juego, la pantalla negra del principio (6,5 s), viñeta, zoom con tween lineal,
  los ojos de Markov (ventanas en el HUD durante 4,61 s) y el "Glitch Effect": su estática (`BadEndingStaticShader`, su
  `StaticShader` tal cual) en la cámara del juego. Como en su build, `iTime` nunca cambia y la estática, tras el primer
  glitch, se queda casi transparente (su `staticAlpha` no vuelve a 0).
- **Game over**: su BF esqueleto, `ddto_loss_sfx` y su música.
- Fuera: la cuenta atrás (este juego no la tiene) y los diálogos.
- Barras de vida y de tiempo: las del mod (`healthBar.png`, `timeBar.png`) tienen el interior blanco, que en su motor tapa
  el relleno; se ven como las de Psych 1.0, así que no se copian (aquí el marco va encima y saldrían blancas).
- Pruebas: entera con el bot, 682 MB en uso, 144 FPS (peor segundo 80 en los cambios rápidos de Yuri del final, 222 s,
  ninguno por debajo de 60) y sin saltos de cámara. Muerte y reintentar, 671 MB. Capturas del armario, la sala, los ojos,
  la GF de Markov, la estática y el poema.
- Con abajo (18/12, `-Downscroll`, una captura): Markov a 40 s, bien; sin errores. Pausa a 60 s bien (680 MB).
- **Chispazos** (19/12): en su `.json` las segundas variantes llevaban el número de las primeras, y la mitad de las veces el
  chispazo se quedaba quieto en la pantalla. Corregido aquí y en las tres de Pibby (`noteData` de 4 a 7).

### Suffering Siblings (Pibby: Apocalypse, carpeta de mod de Psych 0.7, noche del 18/12/2026)

`tools/ports/pibby.py` y `states/stages/PibbyStage.hx`, en su propia semana de Freeplay (`fp_pibby`). Toda la lógica del
mod está en Lua (unos 20 scripts entre `scripts/`, `stages/lab.lua`, `custom_notetypes/` y `data/Suffering-Siblings/`);
el escenario los junta respetando el orden en que Psych 0.7 los carga (gana el último `onUpdate` en el zoom, y el
seguimiento de cámara de `camMovement` pisa los "Camera Follow Pos" en cuanto empieza). Escenario `pibby-lab` (su `lab`).
- **Personajes**: BF y Finn del mod, Pibby (normal, enfadada y la de la intro), el BF de la intro, Finn con espada, Finn
  herido y el BF con espada para la pelea, y **Jake** detrás de Finn (canta las "Second Char Sing/Glitch" y a dúo las
  "Both Char Sing") y `glitchhit`.
- **Escenario**: el laboratorio con la luz de la lámpara que parpadea y se balancea (delante de los personajes), franjas
  de cine, pantalla negra y la marca de agua de [adult swim].
- **HUD**: su barra de iconos (tres caras según quién va ganando) con cuatro iconos (Finn, Jake, BF y Pibby, estos
  con su glitch al ir perdiendo), fuente Thunderman, puntuación que se ladea y cambia de color, su cuenta atrás con
  sonidos propios (este juego no tiene la de Psych; se hace en `countdownTick`).
- **Las notas largas curan por trozos** (`PlayState.sustainsHeal`, 25/12/2026, en las tres canciones), como en el motor del mod: el rival también quita por cada trozo.
- **Mecánicas**: el rival quita vida al cantar (0,015 por nota mientras quede más de 0,2; más en las de dúo),
  **espadas** ("Dodge Note": fallar una quita 0,25 y a la tercera mata; cada cinco balas "Attack Note" acertadas se
  perdona una), "Glitch Note" que mueve las flechas del rival y sacude las cámaras, flechas del rival que tiemblan con
  `NewGlitch2` y zoom y temblor con notas dobles.
- **Sombreadores**: aberración cromática (`vcr`) en las dos cámaras y desenfoque en la del HUD, que suben con las notas
  del rival y bajan solos; aquí las pasadas solo se ponen cuando se notan (en reposo no hacen nada y cuestan FPS).
- **Eventos**: sus "Ansfoxy" (la intro con la cámara fija, la letra, los cambios a negro, las siluetas blancas, el
  "WAAAAAAAAAAAH!" y el final) y "Cinema", renombrados "Pibby Ansfoxy" y "Pibby Cinema"; sus zooms por pulso.
- Cambio: en "black4" el mod apaga la cámara del juego; aquí eso dejaba ver gris, así que la tapa un negro.
- Pruebas: entera con el bot, 532 MB en uso, 144 FPS de media; peor segundo 51 FPS (279 s, con las dos pasadas de
  sombreador y la pelea), 13 segundos por debajo de 60; sin saltos de cámara y sin cierre al acabar. Muerte y reintentar,
  519 MB. Capturas de la intro, el HUD, las franjas, la pelea sobre negro, el grito y las siluetas.
- Con abajo (18/12, `-Downscroll`, una captura): Suffering Siblings a 45 s (la barra de iconos arriba y la puntuación debajo), bien; sin errores.
- **BF pegado en los disparos y las espadas (30/12/2026, duda suya; también en la V3)**: `pibby-bf-sword` no tiene animaciones de cantar, solo disparo, esquive, reposo y fallo, pero con la espada en la mano solo hay notas de disparo y
  de espada, así que no se queda. Donde se veía mal era en los cambios de BF (2:52,6, 2:58,3, 2:58,7 y 3:14,7): el que vuelve salía con la postura con la que se fue. `PibbyStage.freshBf` lo pone en reposo y `unstickBf` suelta cualquier postura de
  disparo o de espada ya acabada (en debug lo escribe en la traza: «BF pegado en…»).
- **Finn a bloques en sus «Glitch Note» (mirado el 28/12/2026)**: de 3:34 al final canta tantas seguidas que casi siempre está distorsionado. No es del reempaquetado: con la hoja original del mod sale igual, y la
  posición coincide con el vídeo. En el vídeo del mod se nota mucho menos; suavizarlo sería decisión suya.
- **Revisión contra el mod (18/12, de día)**: las franjas de cine (`Move1`/`Move2`) iban encima de las flechas, los
  iconos y la puntuación; en el mod (`addLuaSprite(..., false)`) van detrás de todo el HUD. El resto coincide (personajes,
  charts, notas, escenario y lógica); el gris de los 175 s es el destello blanco de "black1" apagándose.
  Probado tras la revisión (bot y capturas, 18/12 por la tarde): hasta 2:21 (580 MB): las franjas, detrás del HUD.
- **Pibby: Apocalypse, comparada con el mod (28/12/2026)**: la carpeta es un port en Lua del juego original, que es un exe. Suffering Siblings se compara con el juego original (vídeo `FeBJbLzjARg`, vídeo = canción + 6,3 s);
  No Hero (`qfdY74Oo2Xg`, + 3,3 s) y V3 (`sbSdsRVatlc`, + 3,1 s), con el port.
  - El fondo del port es un 15 % grande para sus personajes: fondo, lámpara, sitios y cámara están medidos en vídeo (`PibbyStage.labOriginal`, y `STAGE_FIXES` en `tools/ports/pibby.py`).
  - La pelea (173 a 195 s) va en siluetas blancas con la cámara quieta; la Pibby enfadada, solo de 198 a 200 s; el negro del 280 tapa el juego y no el HUD.
  - La lámpara sube y baja cada cuarto de segundo: una captura suelta puede salir un 30 % más oscura o más clara que la del mod sin que haya fallo. En No Hero, de 76,8 a 84,8 s, el vídeo mira a Finn y
    el chart de la carpeta, a BF: es otra versión del chart, y aquí manda la carpeta.
  - **Trampa**: `camMovement()` y los golpes del HUD los comparten las tres canciones. Lo propio de una va en `camBf`, `camDad`, `hudBump`, `doubleHud` y `doubleShake`, no en constantes: los números de Suffering Siblings se
    habían colado en No Hero.
  - **Game over** (`PibbyGameOver`, medido en vídeo; la carpeta del mod es de otra versión y no lo dice): la cámara va siempre a 0,7, recta y quieta, con el dibujo en el mismo sitio se muera donde se muera. La hoja verde sale entera
    desde el primer fotograma y Pibby se da la vuelta y se queda llorando delante; al reintentar se rompen las dos. Antes la hoja salía a trozos y del tamaño que llevara la cámara.
  - Pendiente: la marca de agua original es la de Cartoon Network, que no viene en la carpeta del mod; se queda la de [adult swim].
  - No Hero, del 46 al 51 (el Finn malo): en el vídeo la cámara va unos 145 px más a la izquierda y 170 más arriba. No sale de nada de su carpeta (el vídeo es de otra versión); se queda como dice la carpeta, que encuadra enteros a los dos.

### No Hero Remix (Pibby: Apocalypse, noche del 18/12/2026)

`states/stages/PibbyNoHeroStage.hx`, subclase de `PibbyStage` (lo común: scripts globales, `camMovement`, sombreadores de
cámara, vida que quita el rival, glitch de flechas e iconos). Escenario `pibby-lab-nh` (su `lab-nh`), en `fp_pibby`.
- **Personajes**: el Finn falso del principio (con su risa), el Finn de No Hero, el Finn malo con el laboratorio de antes
  (pasos 464-592, con el BF de siempre: el mod no trae `bf` y Psych usaba el suyo), el BF herido y su game over (los dos
  sacan la misma imagen del mod: un solo atlas), `slice` y `gfrevival`.
- **Escenario**: la escena dibujada del principio encima de todo (se quita en el paso 32), fondo blanco con siluetas
  negras ("badapplelol"), el azul de los pasos 848-880 sobre negro y el fundido del final.
- **HUD**: la barra de vida animada del mod (40 niveles, cambia con cada nota) con su verde cambiado por el color de BF
  (`GreenReplacementShader`), el icono del rival a su izquierda, la puntuación a la izquierda y la fuente Gumball.
- **Notas**: espadas ("Sword": esquivar; fallarla quita 3 de vida), "Glitch" (las del jugador no se tocan: tocarlas
  quita 0,7) y "GlitchAltSing" (el rival canta con -alt).
- **Eventos**: Cam Boom Speed, badapplelol, Cinematics (UnderLap) (franjas en el HUD que bajan las flechas y apagan el
  HUD), Flash Camera, Cinematics (franjas en una cámara entre el juego y el HUD), CamaraZoom y CamaraZoom1, con "Pibby "
  delante. Fuera los que en el mod no tenían script (noHeroEvents, setChrom, setDefaultCameraZoom, Blammed Lights).
- **Cámara**: se desplaza 10 px hacia la flecha (`cameratilt.lua`) y vuelve al reposo.
- La cuenta atrás se queda: el mod ponía `skipCountdown` en `onCreatePost`, cuando ya había empezado.
- Pruebas: entera con el bot, 545 MB en uso, 144 FPS (peor segundo 125), sin saltos de cámara. Muerte y reintentar,
  437 MB. Capturas de la escena del principio, las siluetas, el laboratorio de antes con la aberración, el azul y el final.
- Con abajo (18/12, `-Downscroll`, una captura): No Hero Remix a 40 s, bien; sin errores.
- **Dos Finn y dos BF a la vez** (23/12/2026): desde el segundo 19, los personajes del principio se quedaban a la vista detrás de los nuevos. El
  evento de las siluetas devuelve el color en el mismo instante en que se cambian los personajes, y `FlxTween.color` también pone la opacidad a 1. Por
  cómo es su script, en el mod seguramente también pasa. Ahora el color va aparte (`PibbyStage.tweenColor`, también para Suffering Siblings V3).
- **Comparada con el mod (28/12/2026)**: la cámara, el zoom del HUD y su temblor eran los de Suffering Siblings (ver allí); vuelven a ser los del script. Faltaba la marca de [adult swim].
  Su **game over** (`PibbyHeadlessGameOver`): BF sin cabeza a 0,7 y en su sitio de la pantalla, con la cucaracha estirada que cruza un instante.

### Suffering Siblings V3 (Pibby: Apocalypse, noche del 18/12/2026)

`states/stages/PibbyV3Stage.hx`, subclase de `PibbyStage` (que se parte en trozos: `preloadIntro`, `addLabFront`,
`makeJake`, `makeCountdown`, `makeLogo`, `introCharacters`, `countdownEnd`, `songStartCommon`, `camMovement`).
Escenario `pibby-lab5` (su `lab5`), en `fp_pibby`.
- **Escenario** (`stages/lab5.lua`): fondo `ss/bg`, oscuridad, luz y bombilla delante que parpadean (cada tween lanza el
  siguiente; entre los pasos 4658 y 4900, más deprisa) y se balancean con la canción; las luces de "badapplelol".
- **Cámara**, en el orden de sus `onUpdatePost`: `camMovement` y, encima, `events.lua` (el "cmon" de Pibby enfadada en
  el paso 2374 y los cortes rápidos "op" de los pasos 1390-1535, con velocidad 50) y `script.lua` ("mid": 1850,1150 con
  zoom 0,7 al principio, de 2080 a 2336 y de 3294 a 5375). Lo de `effect.lua` iba en `onUpdate`: `camMovement` lo pisaba
  (solo queda su velocidad de cámara, 7 en el paso 4988).
- **Recuerdos** (`FLASHBACKS.lua`): 19 imágenes detrás de Finn entre los pasos 1600 y 1800; el negro de 4632-4660.
- **Partes a oscuras** (`test shoot.lua`): negro encima de todo en 3264, focos sobre Finn (3296) y BF (3480), la sombra
  que se aparta con cada nota (dos tweens que se pisan, como en el mod), la que parpadea desde 4658 y el negro del final.
- **HUD** (`scorefont.lua`): el correo del principio, y flechas, iconos, puntuación y barra de iconos escondidos hasta
  el paso 128 y en 1536-1856 y 4651-4924. Su `songLength` no existía: el tiempo se queda.
- **Eventos**, con "Pibby " delante: chat (la letra, en Thunderman, borrada a los 1,2 s), Flashing Camera, Bitto's zoom
  event, Set Cam Zoom, Better Cinematics (sin `StrumY` en el mod solo movía las franjas), WhiteFlash, BlackFlash y
  badapplelol. Lo que tocaba `blackOther`, `blackGame` y las franjas `cinematicBorder` no existe en la canción.
- Su "dont miss" es una imagen vacía de 1×1 en el mod: no se porta.
- Pruebas (18/12): entera con el bot 790-812 MB en uso (1.400 privados), sin errores. En la build debug baja a ~40 FPS de
  344 a 364 s y de 385 s al final (cada fotograma: update ~2 ms, draw ~6 ms y el render ~10 ms; con la pantalla a 144 Hz,
  pasar de 6,9 ms ya la deja en 72 o 48 FPS). En la **release va a 144 FPS toda la canción** (contador capturado cada 20 s):
  es el código sin optimizar de la debug, no la canción.
- Con abajo (18/12, `-Downscroll`, una captura): Suffering Siblings V3 a 60 s, bien; sin errores.
- Muerte a los 70 y a los 390 s (en la pelea): su pantalla verde y reintentar bien (785 y 836 MB); la pantalla sale
  del tamaño del zoom de la cámara en ese momento (a los 70 s, más grande), como en Psych. Pausa a 100 s bien (766 MB).
- **Revisión contra el mod (18/12, de día)**: los fundidos de las flechas separan las del jugador y las del rival, como
  `scorefont.lua`: en el 1848 vuelven las del jugador y en el 1856 las del rival; en el 4924 solo las del jugador (las
  del rival siguen escondidas hasta el 5312).
  Probado tras la revisión (bot y capturas, 18/12 por la tarde): hasta 6:31 (788 MB): a las 2:22 vuelven primero las
  del jugador; en la debug, los mismos FPS que antes.
- **Comparada con el mod (28/12/2026)**: la cámara de Finn estaba unos 330 px a la derecha; va como en su script, y 65 px más alta con el primer Finn. Los vídeos que hay son de otra versión del chart: las notas no se pueden comparar.
  Game over, el de Suffering Siblings.

### Paranoia (Mario's Madness V2, noche del 18/12/2026)

`python tools/ports/mario_madness.py --only=paranoia --fonts=<assets/fonts del repo público>` (ModernDOS para el game
over). Escenario `virtual` (`ParanoiaStage.hx`, hereda de `MarioStage`), en `fp_mario_madness`. La lógica está en el código
del repo público (PlayState.hx, Note.hx, NoteSplash.hx, GameOverSubstate.hx, AngelShader.hx, CamDupeShader.hx) y en el
`script.lua` de la canción. La opción `noVirtual` del mod viene **puesta** de fábrica (`ClientPrefs.hx`; hasta el 29/12/2026 aquí se
daba por apagada): con ella mueve la ventana por el escritorio, la hace transparente, esconde los iconos y cambia el fondo. Nada de eso se toca en su PC. Lo que sí
está desde el 29/12 es lo que se ve entre los 105,9 y los 134,1 s, dibujado dentro del juego (`showTooLate`): el fondo «TOO LATE» quieto detrás de todo, la plataforma
con sus rocas, la cámara que cae y se queda meciéndose, el tiempo y el marcador escondidos (desde el paso 1008) y el icono triste de BF, que ya se queda. Comparar con
`sXQYLEG0n64` (flechas arriba y luces puestas); en `L2bc-6fXhTA` el autor quitó las luces y no se ve la pantalla repetida del final.
- **Personajes**: `paranoia-bf` (vBF), `paranoia-mrv` (mrv2), `paranoia-mrv-dialogue` (vDialog2, a los 99,5 s) y
  `paranoia-mrv-gf` (vGF2, la GF poseída, a los 107,6 s; vuelve a mrv2 con "transform" a los 139,4 s). La GF de verdad
  no se crea (el mod la tenía invisible). Los cambios son "Bikini Change Character" (`LazyCharacters`): el diálogo (atlas
  de 8000 px) se carga 12 s antes y se suelta al acabar; mrv2 y vGF2 comparten atlas.
- **Escenario**: fondo negro, la cabeza de fondo (`headbg` a ×2, fija, late cada 4 pulsos o cada 2 según la parte, como
  el mod), pared, tuberías y plataformas (recortadas de 3840x2160 a lo que tienen dibujado; `ParanoiaStage.CROPS` suma la
  esquina), dos koopas que entran con glitch (disparador 3) y la GF que se lleva Mr. Virtual (disparador 6).
- **Entrada**: sin cuenta atrás; 1 s en negro, "virtualintro", mosaico de 40 a 1 en 0,7 s y zoom de 1 a 0,5 (la cuenta
  atrás invisible da los 5 pulsos que el mod esperaba). En cada intento, como el mod; no empezando a mitad.
- **Filtros** (con shaders): cámara del juego con mosaico (`MosaicShader`), duplicado (`shaders/CamDupeShader.hx`,
  nuevo) y descomposición (`shaders/AngelShader.hx`, nuevo); la del HUD, con este último. Solo se ponen mientras hacen
  algo (con fuerza 0 el mod los dejaba puestos: medio píxel de desenfoque y coste en la gráfica). Duplicado de 182 a
  208 s (disparadores 7, 8 y 9, solo con luces intermitentes): 2-3 copias cada 4 pulsos y luego hasta 6 cada pulso, en
  espejo al bajar, con pixelado y descomposición en cada cambio.
- **Disparadores** ("Triggers Paranoia" y "Triggers Universal"): 1 vuelve todo, 2 negro y cabeza de fondo, 3 koopas,
  4 quita el negro, 6 la cámara va a la GF (zoom 1,4 en 4 s) y se va la pared. Pulso 256: negro (la parte de la GF poseída
  se ve solo con la cabeza de fondo, como en el mod).
- **script.lua**: "Add Camera Zoom" en los pulsos 48-112, 112-176 (cada 2), 258-324 y 372-500, y "Screen Shake" cada 8
  pulsos en 112-175. Sus `defaultCamZoom` y "Camera Follow Pos" no se portan: el seguimiento de cámara del mod los pisaba
  en el mismo fotograma.
- **Notas**: pixel de Virtual Boy (`pixelUI/paranoia/Virtual_NOTE_assets`) a ×3.5 (`PlayState.daPixelZoom`, vuelve a 6
  al salir); las largas se alargan como con 6 y van a 4 px del borde de su flecha, centradas (Note.hx del mod con upscroll;
  con downscroll el mod las movía 100 px a la izquierda, fuera de la flecha: aquí no).
  Chispazo rojo para las cuatro (`paranoia/noteSplashes`). Calificaciones y números normales del mod, a 0,7 y 0,5 y en rojo.
- **Botplay**: el logo de Luigi de Virtual Boy (`luigiV`) a ×3.5 donde las flechas, parpadeando, en vez del texto.
- **Game over** (`ParanoiaGameOver`): BF no se ve; cuenta atrás de 24 s: a los 20 "CONTINUE?" con el número (ModernDOS)
  y la música `mrvover`, y una de las 5 frases de Mr. Virtual 1,5 s después (la música baja a la mitad); a los 15 su cabeza
  y su mano; a los 4 BF sufriendo y la pantalla tiembla cada vez más; a 1, zoom. A 0 el mod **cerraba el juego**: aquí se
  vuelve al menú. Reintentar reinicia al momento, sin sonido ni fundido, como el mod.
- **Memoria**: los atlas de BF, Mr. Virtual, la GF y los koopas, reempaquetados (`repack_atlases`: Mr. Virtual de
  8192x8192 a 7220x7089); el del diálogo no cabe reempaquetado en 8192 y solo se recorta (`crop_atlases`, 7999x7805).
  Caché en la gráfica (`Paths.forceGPUCaching`) mientras dura la canción.
- Pruebas (18/12, recomprobada tras sus dos arreglos de esa noche): entera con el bot 808 MB en uso (1.383 privados),
  144 FPS (peor segundo 125), sin saltos de cámara ni errores; el texto BOTPLAY ya no sale (el logo de Luigi sí) y las
  notas largas pixel se ven bien (capturas a 61, 62 y 90 s). Pausa a 60 s: la de Mario's Madness, bien (503 MB).
- **Revisión contra el mod (18/12 por la tarde)**: sin diferencias claras (1.410 notas y 26 eventos idénticos, personajes,
  fondos, koopas, disparadores, notas pixel y game over iguales; el repositorio público, leído). Menor: el game over no
  repite la frase de la vez anterior (el mod la elige al azar cada vez).
- **Los caparazones** son nuestros (23/12); desde el 27/12/2026 van de tubería a tubería: `docs/specs/songs.md`, `SpaceAttacks`.

### MARIO SING AND GAME RYTHM 9, Abandoned y Unbeatable (Mario's Madness V2, 19/12/2026)

`python tools/ports/mario_madness_extra.py --only=mario-sing-and-game-rythm-9` (y `--only=abandoned`, `--only=unbeatable`;
usan `tools/ports/mario_madness.py` y su `port_chart`, que ahora también junta los eventos de un `events_file` aparte).
Las tres van a `fp_mario_madness`. La lógica está en el `PlayState.hx` público del mod (Psych 0.4.2) y en el `script.lua`
de cada canción; el repositorio se leyó, no se ejecutó nada. Sin mapa (solo Freeplay), sin cuenta atrás y sin tocar
la ventana, como el resto de las de Mario's Madness. Créditos del mod: ver cada canción.

**MARIO SING AND GAME RYTHM 9** (3:20, escenario `somari`, `SomariStage.hx` + `SomariGameOver`). Música de TaeSkull; arte
de GP, chart de Thales, código de Dewott.
- **Vista**: el mod encogía la ventana a 800x600 y la escalaba x1,8 con las cámaras corridas: se veía un recuadro de 4:3
  del centro. Aquí la ventana no cambia: las cuatro cámaras se escalan (`VIEW_SCALE`) y se corren para que ese recuadro
  ocupe 960x720 del centro, con una cámara de dos franjas negras a los lados (barras de pantalla ancha). Las coordenadas
  del mod no cambian. La primera flecha del rival sale medio cortada por la izquierda: con esas cuentas, en el mod también.
- **Escenario**: cielo de estrellas que se desliza, edificios y fondo fijos a la cámara, plataforma y focos
  ("Triggers Universal": full, left, right, double, none). Flechas NES y "Ring Note" (flecha de anillo).
- **Vida por anillos** (en vez de barra, tiempo e iconos): cada anillo acertado suma, un fallo quita la mitad (todos si
  hay 5 o menos), un fallo sin anillos mata, y tras un golpe BF parpadea 3 s sin poder recibir otro; una tecla pulsada
  en vacío quita todos (sin ghost tapping). Cartas (`CardLife`): la verde da un anillo más de cada 20, la roja conserva el 5 % de lo perdido y la que salva la vida
  perdona el golpe mortal. Marcador de 6 cifras abajo a la izquierda y de anillos abajo a la derecha (con downscroll, arriba); las
  calificaciones son un sprite de 24x8 sobre BF y puntúan más (sick 800, good 400, bad 110, shit 100).
- **Rótulo**: el título NES ("Show Song"). **Botplay**: el logo de Luigi de NES, subiendo y bajando en onda, en vez del texto.
- **Game over** (`SomariGameOver`): el del mod, sin pantalla propia: suena "ringout", las notas desaparecen, BF y la GF dan un salto y caen
  fuera de la pantalla con el escenario quieto y la canción sonando sin voces, y a 1,5 s se reinicia sola, sin menú.
- **Focos de cuando hablan** (28/12/2026): el chart solo apaga la luz; en el mod publicado el foco va alternando quién habla (pulsos 224 a 256 y 361 a 384). Medidos en el vídeo `4LvyiLJh5pA` (vídeo = canción + 4,3 s):
  `SomariStage.TALK_SPOTS`.
- **Memoria**: 423 MB en uso (422 privados) entera con el bot; 435 MB tras morir y reintentar. 144 FPS.
- Pruebas (19/12): entera con el bot y 12 capturas (1,5, 5, 9, 20, 60, 116, 132, 144, 147, 181, 186 y 197 s: vista 4:3,
  título, anillos 00 a 18, 1UP, focos y cambios de luz), muerte (captura a 0,5, 3 y 8 s y reintento), downscroll (20, 60
  y 132 s) y pausa a 30 s (la de Mario's Madness con su `desc.txt`), sin errores en consola.
- **Diferencias a propósito**: ventana intacta (franjas negras en vez de encoger la ventana); sin cuenta atrás; menú de
  pausa normal en vez de uno propio.
- **«Todo mal acomodado»** (apuntado por el usuario, 28/12/2026; comparada con el código público y un vídeo): la cámara
  del mod está en el centro de la GF sin escalar más su `camera_position`, (766,5, 459) y no (810, 507); y las flechas las
  mueve `modchart/Modcharts.hx` del mod (BF 24 px a la izquierda, rival 76 a la derecha, 10 arriba con upscroll; con
  middlescroll, el rival escondido). `SomariStage.CAM_X/CAM_Y` y `placeStrums`.

**Abandoned** (3:39, escenario `wetworld`, `WetWorldStage.hx` + `WetWorldGameOver`, shaders `OldTVShader`,
`BrightnessContrastShader`). Música de TheWAHBox ft. FriedFrick; sprites de NateTDOM y Marco Antonio, fondos de NateTDOM
y VanScotch, chart de Lemon aid, código de Dewott y NateTDOM. Basada en SM64: Classified (Greenio).
- **Personajes**: `abandoned-bf` y `abandoned-luigi`; a los 106,7 s (disparador 10) pasan a `abandoned-bf3d` y
  `abandoned-luigi3d` con `LazyCharacters` (se cargan antes en otro hilo y no hay tirón). La GF no se crea (el mod la
  tenía invisible).
- **Escenario**: el patio de un castillo en 2D (tres capas) que a los 106,7 s pasa a 3D (otras tres); en el turno de BF
  se ve la capa de delante y BF; en el de Luigi se funden (0,13 s, `sectionHit` del mod). Luigi flota (disparador 17).
- **Intro** (camEst, hasta los 11,7 s): negro, el televisor rojo "IT'S ALL OVER" con estática que se acerca (zoom 0,5 a 1)
  y el HUD oculto hasta los 12,8 s. **La primera vez** de cada partida va antes el vídeo `abandoncut` (19,1 s; la cuenta
  empieza a los 18,4 s), saltable manteniendo Esquivar (`HoldToSkip`).
- **Inundación** (disparadores 0, 1 y 2; 38-52, 64-78, 119-127, 129-145 y 158-183 s): el agua (camEst) sube 90 px/s y,
  por encima de y = 660, quita vida (misma fórmula del mod, por la carta roja `healthLoss`); la música baja y entra
  `instALT` (la pista ahogada). Cada Water Note acertada la baja 60 px (`waterswitch`). Es la mecánica de la canción:
  hay que acertar las Water Note (flecha con gota, `waterMario_NOTE_assets`).
- **Colores y shaders**: BrightnessContrast siempre en la cámara del juego (los disparadores 5 y 6 la oscurecen y suben el
  contraste); con shaders activados, VCRMario85 + OldTV + VCRBorder en las tres cámaras (el orden del mod). Luigi se ríe
  (9), parpadeos rojos (15 y 16, solo con luces intermitentes), niebla, aviso (7 y 8) y, en los pulsos 228 a 248, el vídeo
  `luigifuckingdies` encima, multiplicado.
- **Game over** (`WetWorldGameOver`): el de Greenio: BF no sale; un Mario sin rostro crece despacio durante 35 s con
  "greenioover" y a 1 s da el susto y reinicia solo (ENTER reintenta antes), con el brillo a 1.
- **OldTVShader**: copia del mod con el ruido cambiado (el mod usaba un hash de enteros sin signo, `uvec3` y `>>`, que el
  GLSL 1.10 de OpenFL en Windows no tiene; aquí un hash de flotantes sobre las mismas celdas) y el desenfoque con
  constantes. **Ojo: el GLSL no admite acentos, ni en los comentarios**: con una "á" el shader no compilaba y las tres
  cámaras salían negras (sin ningún mensaje en consola); está avisado en su cabecera.
- **Memoria**: 772-982 MB en uso (1,5-1,7 GB privados) según la prueba, de los atlas 3D; 144 FPS, sin saltos de cámara.
- Pruebas (19/12): con shaders, capturas a 2, 10, 14, 20, 39, 45, 52, 77, 104, 107, 119, 128, 146 y 157 s (intro, título,
  2D, agua, cambio a 3D con los iconos, Luigi), 135-165 s con las Water Note acertadas, final desde el 183 (fundido a
  negro, 186-218 s), muerte (capturas a 1, 5, 15 y 30 s), downscroll (108 y 120 s), sin errores en consola.
- **La vida, como en el mod** (`PlayState.useModHealth`, también en Unbeatable y en Night of Nights (Classic)): 0,023 por
  acierto, 0,0475 por fallo, y cada trozo de nota larga también cura. En Psych 1.0 las largas no curan, y con eso la inundación mataba a los 141 s aunque se acertara
  todo (el bot moría ahí). Con la regla del mod se supera hasta con un 90 % de aciertos (simulado con el chart); el bot la acaba.
- **Diferencias a propósito**: el vídeo de entrada solo se ve la primera vez; la GF no se crea; el 3D con
  `LazyCharacters` (el mod lo cargaba en el momento); el contraste va siempre (el mod lo quitaba sin shaders);
  los parpadeos rojos solo con "Flashing lights".

**Unbeatable** (10:36, escenario `nesbeat`, `NesBeatBase.hx` + `NesBeatStage.hx` + `objects/NesBeatParts.hx`). Es "You
Cannot Beat Us": cuatro niveles con un rival y un fondo distinto cada uno. Música de RedTV53 (con Ironik, scrumbo_,
theWAHbox y FriedFrick en cada nivel); sprites de Marco Antonio, fondos de Dewott y GP, chart de Decoy y Lemon aid,
código de todos los programadores del mod. Se usa `unbeatable.json` (el `-oldchart` no).
- **Personajes**: `unbeatable-bf`, `unbeatable-sys` (Mr. SYS, `mrSYS`), `unbeatable-sys-wb` (blanco y negro),
  `unbeatable-hunter` (Duck Hunt), `unbeatable-koopa` (Bowser) y la GF y Bowser de fondo como sprites sueltos (`starmanGF`,
  `funnylayer0`). Se cargan **todos al empezar** (el mod los cargaba al vuelo y daba tirones): atlas reempaquetados
  (`repack_atlases`, el de BF de 8192x8192 a 5547x4935).
- **Niveles** ("Triggers Unbeatable", `unbeatable()`; 'Triggers Universal' del chart va al mismo `switch`; el rótulo
  "Unbeatable (Level N)" marca cada uno): 1, barras de colores y Mr. SYS (hasta los 175 s); 2, Duck Hunt (desde los 175 s;
  patos, mira, disparos); 3, Bowser en su castillo con la barra de fuego (desde los 333 s); 4, mezcla de los tres con
  "hardstyle" y las cabezas laterales (desde los 497 s). Los cambios de turno parpadean la estática; en el turno de BF se
  ven BF y su GF, en el del rival solo él.
- **"ycbu text"**: las palabras de "you cannot beat us" a pantalla completa, con su propio estilo por nivel.
- **Notas**: 'Yoshi Note' (invisible; solo canta Bowser de fondo), 'AS Bud Note' (Bowser + GF + rival), 'GF Duet' (la GF
  canta con quien toca), 'GF Sing' (nativa), 'Alt Animation' y 'Hey!'. Todas son del rival salvo las dos últimas.
- **Del 142,7 al 173,6 s fallar una nota mata** (disparadores 9 y 10; el HUD se funde): vale con el bot y se perdona con la
  carta que salva la vida (`cardSavesLife`). Hay que mirarlo a mano.
- **Filtros** (con shaders): VCRMario85 + borde VCR en las tres cámaras y `AngelShader` (la descomposición) en la del
  juego y camEst solo mientras dura (con los golpes y glitches, se apaga sola).
- **Barra de fuego** (`NesBeatFireBar`): gira 90° en cada vuelta de su animación y quema la vida por tramos
  (`BURN`, escalado por `healthLoss`); tres iconos (Mr. SYS, el cazador, Bowser) en la barra (`NesBeatIcons`).
- **Memoria**: 808 MB en uso entera con el bot (1,35 GB privados; picos de 1,04-1,2 GB tras morir y reintentar o al
  saltar con `-start`); el contador del juego marca 350-440 MB. 144 FPS de media sin ningún segundo por debajo de 60
  después de la carga (los 29-63 FPS que se ven en algunas capturas son de la propia captura de ventana). Repetida entera con la
  vida del mod y el combo que ya no se acumula: 869 MB, peor segundo 127 FPS.
- Pruebas (19/12): entera con el bot (10:36) y **47 capturas** (3, 11,5, 14, 17,5, 30, 100, 143, 150, 160, 174, 177,5, 181,
  190, 222, 245, 275, 298,5, 300,5, 327, 329, 335, 347, 380, 402, 450, 460,5, 462, 470, 489, 491, 493,5, 495,5, 497, 499, 522,
  546, 570, 593, 599, 605, 610, 618, 621, 624, 626, 628 y 631 s: los cuatro niveles, la mira, el "YOU CANNOT BEAT US", los
  glitches y el final blanco), muerte a 30 s (la calavera de BF y "RETRY") con reintento, downscroll (178-190 y 335-360 s),
  y desde el 141 sin bot (muere en la parte de no fallar), sin errores en consola.
- **Diferencias a propósito**: el evento 8 (el final falso con `YCBUEndingShader`) no está en el chart y no se porta;
  personajes precargados (sin carga durante la canción); sin cuenta atrás; la ventana no cambia de título; los
  fogonazos blancos solo con "Flashing lights" activado.
- **24/12/2026, comparada con un vídeo de la original**: faltaba **todo el movimiento de flechas** del mod (`modchart/Modcharts.hx`), que ya está (`ArrowMods` por fila, `#0`/`#1`): las del rival se apagan y las tuyas van al
  centro en los tramos sin fallos, ondulan, se cambian los papeles y al final quedan solo izquierda y arriba. Además: en el nivel 4 ya no salen los tres rivales a la vez, el final sigue cantando sobre negro, las cabezas de los lados van
  separadas media pantalla y los letreros son los de píxel del mod (también en Abandoned). Se quitó el movimiento que le había puesto yo. Comprobada en scroll normal, abajo, al centro y con la carta morada.
- **29/12/2026, la vida del nivel 4**: en los disparadores 6 (1 y 2) y 7 (0) el mod llama también al 30 (baja 1) y a la vez baja 0,5; son dos tweens sobre la misma vida y manda el último, así que solo se pierde 0,5. Con `smoothHealth`, que
  suma, se perdía 1,5 y se moría sin fallar (pasaba desde el 26/12): el 30 ya no se llama desde ahí. El 23 sí lo llama, y baja 0,5 (se leía sin decimales y bajaba 1). Ojo con esto al traer cualquier canción que lance dos bajadas de vida en el mismo momento.
- **Sonido al morir** (25/12/2026): el `UBdeath` del mod (`unbeatable/UBdeath`; su `GameOverSubstate` lo pone para este escenario). Antes sonaba el normal. En ese mismo trozo del
  código público la música del bucle y del final son `UBgameover` y `UBconfirm`, no `gameOverUB` y `gameOverEndUB`.
- **Game over propio** (`NesBeatGameOver`, 28/12/2026; hasta entonces salía la calavera de BF con «RETRY»): sin BF, la carta de ajuste de una tele con un rótulo que se estropea («NO SIGNAL», «GAME OVER», «YOU CANNOT BEAT US», al azar),
  `UBdeath` al morir y `UBgameover` a los 1,5 s; al reintentar, la imagen se apaga como una tele vieja con `UBconfirm`. Comparado con vídeo.
- **Comparada otra vez (28/12/2026). Los vídeos de 2023 no valen** (`kmUw-WLBjDc`, `EeA0XIaP2Uw`): son de la versión 2.0, sin los zooms por pulso y con BF hasta el final; el primero, además, con los destellos quitados. Nuestra
  copia es de enero de 2024: comparar con `RvQrMB_27lI` (vídeo = canción + 346 s, desde el 464). Corregido:
  - Las calificaciones van en el escenario, no en el marcador, y la puntuación lleva su nota (de F a SS+).
  - Empieza con cinco pulsos en negro. Las barras de colores iban 2,1 s atrasadas: ahora salen del segundo de la canción.
  - En el tramo de no fallar se apaga todo el marcador, y desde el 627,4 no vuelve. En el 630,3 BF y su GF desaparecen y quedan solo las dos notas largas sobre negro.
- **A mano**: el tramo de no fallar (142,7-173,6 s) y que las notas de BF y la GF y las de Bowser coincidan en el
  nivel 3; el sonido de los glitches; el game over con música (el bot siempre va en silencio).

### Vs Sonic.exe: Triple Trouble

`python -I tools/ports/sonic_exe_extras.py --only=triple-trouble` (carpeta STORY MODE de dentro del exe). Escenario
`triple-trouble`, `TripleTroubleStage` (base `SonicStage`) y `TripleTroubleGameOver`. Port de `stages/triple-trouble.hx`,
`data/triple-trouble/` (cutscene, ringstrum, shaders y gameOver), las notas Ring, Static y Phantom y sus eventos.
- **Fases** ("tripletroublebgchange" y "flashbackstt"): Tails en el bosque (recuerdo naranja a los 54 s), Xeno (106 s),
  Knuckles en el bosque al revés (133 s; recuerdo a los 172 s), Xeno a la derecha (238 s), el bosque de Xeno ardiendo
  (264 s, "ttfirestart": destello morado, fuegos que suben, viñeta roja que late y polvo), Eggman en el bosque quemado
  (290 s; recuerdo a los 348 s) y Xeno en llamas hasta el final (406 s). Cada fase cambia rival, BF (el de perspectiva con
  Xeno), sus posiciones, el BF del game over y la miniatura de la pausa (siete, como el mod).
- **Memoria**: el mod creaba los cinco fondos al empezar (~900 MB). Aquí cada grupo se decodifica en otro hilo una o dos
  fases antes (`BackgroundImageLoader`) y se libera cuando el mod lo destruía; caché en la gráfica mientras dura.
- **Anillos** (ringstrum.lua): las flechas del jugador se abren 56 px y en medio va el anillo, que se toca con ESPACIO;
  las 92 Ring Note van a él y dan un anillo (sonido "Ringer"); contador abajo a la derecha (arriba con downscroll) con la
  fuente EurostileTBla. Con anillos un fallo no quita vida y gasta uno. El letrero y el combo van abajo a la
  izquierda, encima del icono del rival (el mod mueve su `comboGroup` (-502, 520); hasta el 28/12/2026 se quedaban donde los de Psych).
  El bot toca todos.
- **Notas**: Static Note (textura de estática; fallarla gasta otro anillo o, sin anillos, estática 0,35 s con su
  sonido), Phantom Note (como en You Can't Run, con el golpe en el acto: con anillos gasta uno en vez de envenenar; el
  veneno se para mientras haya anillos y cada anillo le quita 2 s; con la carta azul no hace nada).
- **"Knux"** (con Knuckles y Eggman): las flechas cambian de lado con un saltito en ola y la barra de vida se da la vuelta
  (`SonicHUD.flip`, nuevo); con Knuckles y en la fase Xeno 2, BF canta con sus animaciones `-knux`. Con la carta morada o
  midscroll las flechas no se mueven (el mod tampoco las movía con midscroll).
- **Shaders** (con shaders): ondas de calor (`HeatwaveShader`, textura `heatwave`) y aberración cromática desde que arde el
  bosque, solo la aberración en el recuerdo de Eggman; glitch con "glitchtween" (238-251 s). Niebla ondulante en los
  recuerdos (sin calidad baja). Cuando el Xeno canta en llamas, la cámara tiembla y las notas se tuercen.
- **Eventos**: TripleTStatic (estática, con luces intermitentes), Jumpscare (Tails, Knuckles y Eggman con su grito),
  FlashCamera, yayfun (el HUD se mece), fadeHUD, cameracenter, Tween Camera Zoom, Tweening Camera y Flash.
- **Polvo**: una mota cada medio segundo desde que arde (el mod, cada 30 fotogramas y sin quitarlas nunca); fuera al
  salir por arriba y como mucho 48.
- **Entrada** (cutscene.lua, la primera vez): BF quieto, la cámara encima; a los 2 s su animación `ttintro` y la cámara se
  aleja; al acabar, la pantalla de inicio y la canción. Reintentando, nada de eso y sin cuenta atrás.
- **Game over** (`TripleTroubleGameOver`): BF muerto de Tails, Knuckles, Eggman o el de You Can't Run (Xeno), con su
  sonido; música `gameOverXeno`, que baja a la mitad mientras Xeno dice su frase (subtítulos en inglés: Tails, Knuckles,
  Eggman o una de las tres suyas); al reintentar, destello rojo y `gameOverEndXeno`.
- Sin el logro de no tocar anillos ni el de morir en cuatro fases (el juego no tiene los logros de Vs Sonic.exe).
- **Prueba** (bot, 18/12): entera, 144 FPS (peor segundo 110 al pasar a Xeno, 133 s), pico 1.155 MB en uso (2.070
  privados); saltos de cámara solo en los cortes del propio chart (133, 238 y 327-334 s). Entrada, anillo entre las flechas y
  contador (92 al final) en las capturas. Muerte con Tails (30 s) y con Xeno (112 s): BF de cada fase, frase y reintento bien
  (pico 1.223 MB).
- Con abajo (18/12, `-Downscroll`, una captura): Triple Trouble a 40 s (barra y anillos arriba), bien; sin errores.
- **Revisión contra el mod (18/12 por la tarde)**: sin diferencias claras (327 secciones, 4.000 notas y 302 eventos
  idénticos; fondos, fases, anillos, notas Ring/Static/Phantom, sombreadores, barra y game over, contra los scripts del
  exe). La duda de la cámara, resuelta el 30/12/2026: empieza en el centro (`MiddleCamera`) hasta su primer `cameracenter false`, a 1,64 s.
- **30/12/2026**: el título sale antes de la entrada de BF y no después (`postOnlySongs` de StartScreen.lua), y el último Xeno va sin ondas de calor
  (`shaders.lua` las enciende y el `flashbackstt` de su escenario las apaga justo después).

### Vs Sonic.exe: Godspeed, Vanilla Milk y Chocolate Milk (19/12/2026)

`python -I tools/ports/sonic_exe_extras.py --only=godspeed,vanilla-milk,chocolate-milk` (carpetas EXE y SUNKY de dentro del exe;
la fuente `voidspeak.ttf` no está en el exe: se lee de la carpeta del mod). Semana `fp_sonic_exe`. Los tres escenarios
heredan de `SonicStage` y se registran en `PlayState` (`god`, `sunky`, `sunkeh`). Los charts van sin los extras `gameOver*` del
mod (usa el BF muerto de siempre y su propio script de game over, que va en Haxe).

**Godspeed** (6:04, escenario `god`, **`GodspeedStage`**; 2.597 notas, 1.221 del jugador; créditos del mod: música Sanko y Kiv.FLP).
- **Fondo**: eclipse y montañas con `FlxBackdrop` (cielo, tres montañas, degradado, fuegos, tótems, árboles y tres suelos que
  corren a distinta velocidad); BF y GF vuelan en la moto y el rival y Metal flotan en seno. Eventos del mod: `fireappear`,
  `godBye`, `godAPPEAR`, `cinematic`/`cinematicend` (el fondo se para y los personajes pasan corriendo), `goacceleration`,
  `bright zoom` (resplandor que se apaga en un pulso), `exeSpeak`/`exeSpeakShort` (texto rojo en la fuente voidspeak),
  `cinematica` (el vídeo `good speed.mp4`, mudo, a los 249,5 s; 720p), `cpuAssist` (el bot toca solo un rato) y `camSnapToTarget`.
- **Barra de vida propia** (`healthBar.hx`): empieza llena (2) y nunca sube: no se cura con las notas, los fallos quitan
  x0,7 de lo normal (más con la carta roja; unos 28 fallos de margen en toda la canción) y baja sola 0,0015 por segundo; cadena, colores y marcas como el mod. Tentáculos y viñeta negra en el borde que se cierran con la vida baja,
  y GOD se acerca. `healthDamage` en 0.
- **Shaders**: resplandor y aberración cromática en el juego, resplandor en el HUD, ondas de calor desde `fireappear` y sombra
  proyectada en rival y BF. Cámara que se ladea 3° cuando enfoca a GOD (`DADAngle` del `cameraSettings.json` del mod) y HUD que se mece.
  Las notas del rival van entre 1,2 y 2 veces más rápidas (las sueltas).
- **Game over** (`GodspeedGameOver`): sin sonido, BF oculto y una pantalla negra con la cara de GOD que se acerca y aparece en 5 s;
  a los 10 s, grito y su animación; al acabar, el mod cerraba el juego (`System.exit`) y aquí vuelve al menú. Reintentar
  silencia todo.
- **El vídeo de en medio no se salta** (él, 29/12/2026; antes, manteniendo ESPACIO), como en el mod. Es un `SyncedVideo`: se abre 5 s antes, quieto, y arranca con la canción (`VIDEO_AT` 249,474 s, 16,89 s).
  Va por debajo del HUD (`camVideo`), como en el mod: las flechas vuelven encima del último medio segundo del vídeo.
  Su final tapaba las primeras notas de después (desde los 266,368 s): desde que empieza hasta los 267,26 s **las toca el bot**, y las que vienen hasta los 267,5 s son suyas aunque ya mande el jugador. No cuentan como fallo; la
  siguiente nota del jugador llega a los 268,1 s, con 0,84 s de margen.
- **Pruebas** (bot, 19/12): entera 144 FPS (peor segundo 59, a los 314 s), pico 860 MB en uso (1.388 privados), sin errores de
  scripts; 26 capturas (entrada con el título, pantalla negra con el texto en voidspeak a 43 s y a 326 s, tótems, texto de
  subtítulos, bosque en llamas del final). Vídeo comprobado con capturas a 251-262 s (Metal, BF y GF, el puño, GOD). Muerte a 30 s:
  cara a los 0,5 s, a pleno a los 6 s, vuelta al menú a los 13 s (pico 1.144 MB en uso, 2.335 privados al volver al Freeplay).
  Con abajo (`-Downscroll`, desde 90 s): barra y marcador bien (barra arriba), pico 981 MB. Sin probar a mano.

**Vanilla Milk** (3:14, escenario `sunky`, **`VanillaMilkStage`**, base **`SunkyStage`**; 1.084 notas, 528 del jugador; música del mod:
MeDicenKay, más una lista de bromas).
- **4:3** (como Fatality): las canciones de Sunky se juegan en 960x720; las cámaras de juego, HUD y otra se reducen a 960x720
  y van centradas (franjas negras a los lados), todo se coloca en ese espacio (HUD, calificaciones, flechas, flechas del medio
  con midscroll). Es lo que pide el mod (`isLetterboxedAspectRatio` en `cleanResolution.hx`).
- **Intro** (primera vez): pantalla negra con el cartel de la canción que rebota (`SonicStartScreen.bounce`) y suena el `flatBONK`
  al enganchar la cámara; reintentando, sin cuenta atrás.
- **`SunkyStage`** (común): flechas de Sunky (NOTE_assets propias y chispas `sunky_splash`/`sunky_splashHOLD`, con
  `SonicSplashStyle.indices`), barra de vida sin marco, seis colores por sección que cambian la barra, el separador y el borde del
  marcador, BF y Sunky que bailan a izquierda y derecha, altavoces y bola de discoteca cada dos pulsos.
- **Eventos** (`sunkyEvent`): `graphShit`, `crazy`/`stopcrazy` (sacudida y fondo blanco), `ahh` y `bestday` (vídeos en la tele; el
  segundo en bucle), `fadeday`/`destroyday`, `gato`, `disk` (el disco gigante, `diskbye`, `diskdestroy`), `sans` (ocho Sans con el
  filtro blanco y negro), `majin` (Majin canta todas las notas), `jumpscare`, `zoomtotv` (zoom 30 a la tele) y `arin`/`arinbye`
  (el vídeo del final, en `camOther`, estrechado a 960x720).
- **Game over** (`SunkyGameOver`): BF bailando en medio con la música `sunky/gameOver`; reintentar, destello rojo y `gameOverEnd`.
  Miniatura de pausa `vanilla-milk-1` (cambia a `-2` mientras dura `crazy`: **suposición**).
- **Pruebas** (bot, 19/12): entera 144 FPS (peor segundo 71), pico 582 MB en uso (855 privados), sin errores; 24 capturas de todos
  los eventos (tele, vídeos de `ahh` y `bestday`, disco, Sans, Majin, final con el vídeo de Arin). Muerte a 40 s y reintento bien
  (pico 546 MB); con abajo (desde 30 s) bien (pico 519 MB). Sin probar a mano.

**Chocolate Milk** (2:40, escenario `sunkeh`, **`ChocolateMilkStage`**, base `SunkyStage`; 665 notas, 286 del jugador; música del mod: Squeak).
- Discoteca con GF encima del altavoz y la bola que baja al `bolita`; segundos fondos y sus iconos (a escala inversa del zoom),
  el suelo, la **transición de leche** (`tras`, en `camHUD`) con `transIn` (84,3 s) y `transOut` (86,3 s) que llevan al fondo
  amarillo con puntos, el vaso y el cuenco; el cartel `sonido` en `camOther` (`sunkympeg`, 21,7 s), pantalla negra con Bob Esponja
  (`blackscreen` a 129,3 s y `bobrisa`), `back` (vuelta con `Change Character` a `chocolate-milk-sunky`, BF y GF otra vez),
  foco `spotlight` y `lightspot`, `endsongg`.
- **Renders**: 22 renders de Sunky que cruzan la pantalla cada sección `% 8 == 1` mientras `canRendersAppear` (el 35 % rectos,
  el resto en diagonal, `crochet*16/1000` s). Otras versiones de personaje precargadas (`classic`, `special`).
- Game over: el de Sunky con su BF (prefijo `Dance`). Introducción `intro-chocolate`; miniatura de pausa `chocolate-milk`.
- **Pruebas** (bot, 19/12): entera 144 FPS (peor segundo 77), pico 666 MB (1.296 privados), sin errores; 24 capturas, incluida
  la transición y el fondo amarillo, Bob Esponja, los renders y el foco. Muerte y reintento a 30 s bien (pico 954 MB), con abajo
  (desde 10 s, barra arriba, flechas abajo) bien. Sin probar a mano.
- **No replicado**: el efecto interno del motor del mod al cerrar la separación de flechas del rival (`closeOpponentStrumGap`).

Con la carta verde (o su bloque «!») no salen los renders que cruzan ni, desde el 26/12/2026, lo que el mod pone por encima de las flechas: el cartel `sonido`, el negro de `blackscreen` y la imagen de `bobrisa`.

### Crossed Out y Choma (Indie Cross: Crossed Out, fork del motor de Indie Cross, 18/12/2026)

**Desde el 29/12/2026, Crossed Out y Crossed Out Nightmare están fuera del juego** (él: «quitalos de ambas, fuera del game»); en su nodo de W2X está Choma. Sus archivos y sus dos escenarios quedan en `art/crossed_out/`, con las mismas rutas: lo que sigue sobre ellas vale para volver a meterlas.

`python tools/ports/crossed_out.py` (`--chars`, `--stage`, `--hud`, `--sfx`, `--week`, `--chart` para rehacer solo una parte).
Semana `fp_crossed_out` ("Indie Cross: Crossed Out", solo Freeplay): Crossed Out, Crossed Out Nightmare y Choma. El mod (GameBanana 633697) va en
un fork del motor de Indie Cross **sin código publicado**: todo sale de leer su exe sin ejecutarlo (desensamblado, con el
`PlayState.hx` público de Indie Cross, `brightfyregit/Indie-Cross-Public`, de guía). Los charts, sus eventos
(`bumprates.json`), los personajes de Choma y las imágenes de las cajas están en una biblioteca escondida dentro del exe
("hidden"), que el script saca (como con Sonic.exe). Los personajes están escritos en el código del exe: sus datos ya
descifrados (animaciones, offsets, zoom, flipX) van en `tools/ports/crossed_out/chardefs.json`.
- **Variante**: la de por defecto. Crossed Out normal (`songType` 0, mecánicas "standard", ruta normal), Nightmare
  (`songType` 1, que pidió aparte) y Choma en modo "Choma based" (`chomaStageType` 0, las cajas). Fuera: Choma "Stage
  based", la ruta genocida (atacar a Sans en los pasos 1025-1273: aquí atacar en esa parte no hace nada) y los carniceros
  de Bendy (Striker y Piper, pasos 2306-3055).
- **Eventos**: `setBumpRate` (bote de cámara cada N pulsos; los raros como `42323` = sin bote; el segundo valor, la fuerza)
  lo lleva el escenario; el bote de cada sección de Psych, apagado.
- **Tecla de ataque** nueva (`attack`, Mayús / gatillo izquierdo; en Controles, "Attack"): dispara a Cuphead con la carta
  cargada. Esquivar, la tecla de esquivar que ya había (`dodge`, Espacio).

**Crossed Out** (escenario `crossed-out`, **`CrossedOutStage`**; chart de 2.403 notas de 19 tipos, bpm 162, Hard).
- **Ocho actos por pasos**: Cuphead (y desde el 766 Cuphead enfadado con lluvia), el pasillo de Sans (1024), la batalla
  (1278), el pasillo otra vez (1535), la cascada con Cuphead (1786), la guitarra (2046), Bendy (2306, con Sammy y la
  banda al fondo) y el final (3075) con los tres en versión pesadilla y los portales. Los cambios de personaje, con
  `LazyCharacters` (lista propia: `fromList`); los fondos de cada acto se cargan en otro hilo ~12 s antes
  (`BackgroundImageLoader`) y se sueltan al acabar.
- **Mecánicas**: disparos de Cuphead (se paran con la carta del parry y la tecla de ataque), balas verdes, hadoken y huesos
  que se esquivan con Espacio, notas azules (no tocar) y naranjas (tocar), tinta de Bendy (cinco seguidas matan), recortes
  de Bendy de susto y los portales del final, que se encienden con quien canta.
- **HUD**: barras con su marco por acto (la de Sans con KR), iconos de ataque y esquiva, la carta de Cuphead y su medidor;
  las flechas y chispazos del mod (sin RGB). Vídeos `doubleDown` (con el subtítulo "I Double Down!"), `finaleOne` y `finalScream`.
  El SICK, el «NNN x COMBO» y la letra Bronx del marcador y del tiempo, en las tres canciones: `states/stages/extras/IndieHud.hx`.
- **Comparada con el mod (25/12/2026)**, con su exe y un vídeo del original, segundo a segundo. Lo que se arregló:
  - **Las poses al cantar** de 33 personajes de las tres canciones tenían la x y la y cambiadas entre sí: `addOffset(anim, x, y)` se leyó
    del revés en diciembre (`chardefs.json`, corregido; los que leen sus poses de un XML del mod estaban bien). Se nota sobre todo en Choma.
  - La **cámara**: puntos fijos de BF por personaje (`BF_CAMERA`), `nightmareFocus` en el final, y las esquivas ya no la mueven.
  - La caja de Undertale y la de la guitarra van en (-600, -200); el icono de esquiva, más arriba; los de ataque y esquiva, los dos a la vista
    en los actos de Sans y desde Bendy hasta el final, como en el fork (atacar a Sans aquí no hace nada).
  - El **final**: sin barra de vida ni iconos, con la niebla gris (`states/stages/extras/FogShader.hx`) y el vídeo del grito.
  - Fuera las **flechas oscuras** del 2816: en el fork solo salen en la ruta genocida.
- **Los game over del mod** (28/12/2026, `objects/IndieGameOvers.hx`; hasta entonces salía el de Psych en las tres). El mod elige uno según el acto en que se muere (`PlayState::doDeathCheck` de su exe); tiempos y sitios, de su exe
  (leído, sin ejecutarlo) y de vídeo:
  - **Cuphead** (`CupheadGameOver`): la canción queda detrás, oscura y más lenta, el fantasma de BF sube y, tras «YOU DIED!», sale la carta con lo que se había avanzado; RETRY y EXIT TO MENU se eligen con arriba y abajo. Con Cuphead
    enfadado, su frase. También en Choma, donde sale más grande porque allí la cámara está a 0,9 (en su exe, igual).
  - **Pasillo, cascada y guitarra** (`HallGameOver`): el esqueleto de siempre con la música del mod; la cámara entra de 0,5 a 1 con un rebote y el fundido espera un segundo.
  - **Batalla** (`SoulGameOver`): el alma se parte, «GAME OVER» y una frase de Sans letra a letra; azul con el Sans pesadilla, que tiene sus propias frases (`indie_sans` e `indie_sans_nightmare`, en `game_lines.json`).
  - **Bendy** (`BendyGameOver`): el susto en negro y, a los 2 s, «REANIMATE» con el latido; al reintentar, el vídeo del portal antes de la canción.
  - **Pesadillas y final** (`BlackGameOver`): el susto y la pantalla en negro.
- **Comparadas otra vez (28/12/2026)** con vídeos de la misma versión que el exe: `fAnvunUrhyw` (Crossed Out, vídeo = canción + 13,4 s), `XHM0dRAulx0` (Nightmare, + 1,05 s) y `wt9ozQC6ZNo` (Choma, + 12,9 s). El orden de colores de la
  guitarra es bueno. **`fAnvunUrhyw` juega la ruta genocida**: su desfase pasa a +15,7 s desde Bendy, y de 236 a 285 s no vale para comparar. La carrera por el pasillo (paso 2561), el tramo a oscuras (2818) y
  las notas «Sin» doradas son solo de esa ruta (en su exe, los pasos 2545 a 2818 empiezan con `if (geno)`); en la normal, Bendy no sale de su sala, como aquí. `wt9ozQC6ZNo` está grabado con el brillo subido: los
  colores, con `_8NHRvHMhGE`. Hay vídeos de otras versiones con viñeta en la guitarra y sin niebla al final: no valen para comparar. De la muerte de Choma no hay vídeo.
- Supuestos: cómo se revelan los círculos del final; el medidor de la carta sale vacío;
  el KR, simplificado; el alma y los huesos de la batalla no están; los eventos azul y naranja del final no; la banda de Bendy no se va al rugir.
- Tras el arreglo de las claves del cargador (18/12 por la tarde): entera, pico 1.091-1.192 MB en uso; un segundo a 36 FPS
  a las 2:56 (sube las texturas del acto de la cascada); los saltos de cámara, los de los cortes de acto.
- Pruebas (18/12): entera con el bot 144 FPS (peor segundo 64-67 en un cambio de acto), 8 saltos de cámara, todos en los
  cortes de acto; pico 1.079-1.207 MB en uso (2.017 privados). Con abajo (barras, iconos y flechas bien) y muerte a 80 s
  (game over y reintento bien). Sin probar a mano.
- **Arreglo (18/12, al portar Nightmare)**: las claves de los fondos que se cargan en otro hilo y se sueltan iban sin la
  carpeta `crossedout/`, así que no se cargaban antes ni se soltaban nunca (por eso el pico de 1,2 GB). Ahora sí
  (`img()`), y al pasar a Sans se borran antes las balas que quedan en el aire, que usaban esas imágenes.

**Crossed Out Nightmare** (escenario `crossed-out-nightmare`, **`CrossedOutNightmareStage`**, subclase de
`CrossedOutStage`; en el fork es la misma canción, con el mismo chart y audio, en `songType` 1: todo lo que cambia está en
sus pasos). Semana `fp_crossed_out`, color gris oscuro, icono de Cuphead pesadilla.
- **Actos por pasos**: Cuphead enfadado con lluvia desde el principio; vídeo `doubleDownMad` (501, "I Double Down!");
  cuatro láseres que caen (741-756, la cámara mira a Cuphead y se acerca); **Cuphead pesadilla** (766) con el fondo del
  diablo, sin lluvia; el pasillo de Sans (1024) y la batalla (1278); el **pasillo pesadilla** (1537, `hallNM`) con Sans
  pesadilla; la batalla con el Sans pesadilla de Undertale (1663); la **cascada** pesadilla (1786, el fondo BG2 del final
  con lluvia) con Sans a la derecha y Cuphead pesadilla a la izquierda (en 1918-1935 y 1950-1966 la cámara va a Cuphead);
  la guitarra en la caja de la batalla (2046); Bendy (2305, el escenario de la normal sin Sammy ni la banda); el vídeo
  `bendyScream` (2510); **Bendy pesadilla** (2561, con el fuego y el abismo de tinta); el final con los tres gigantes
  (3075, Cuphead hace de rival y Sans y Bendy cantan al lado) y el BF pesadilla (3331); el zoom que se acerca 15 s (3523)
  y se aleja al acabar (3587).
- **Mecánicas** (Espacio para esquivar):
  - Cuphead: hadoken (516-675), DeathBlast (836 y 965, con aviso), **bumerán** (802, 913 y 1936, que vuelve por delante:
    hay que esquivar dos veces) y los disparos de Cuphead pesadilla (rayos en vez de guisantes).
  - Sans: alarma de huesos (512 con Cuphead, 1031-1255) y, en el pasillo pesadilla y la cascada, **huesos azules o naranjas
    al azar** (azul: no pulsar, pulsar quita 1 de vida; naranja: pulsar).
  - **El alma** en la batalla: roja (se mueve con las flechas; Gaster Blasters cada 10 pasos en 1285-1335 y 1413-1463) y
    azul (gravedad y salto con arriba; huesos desde el suelo en 1673-1713 y 2060-2100; el tercero, tres pasos más tarde que en el mod desde el 26/12/2026: allí caía encima de quien saltaba el segundo). Un golpe quita 1 de vida y da 1,5 s
    sin daño. En la guitarra (2044-2174) la canción pone el bot para las notas y el jugador mueve el alma (roja desde el
    2110, con Gaster Blasters). Mientras hay alma, las flechas no se tocan (en el chart no hay notas de BF ahí).
  - **Bendy pesadilla** salta (2631, 2760, 2883 y 3015), avisa con una flecha del lado donde caerá y cae a los 1,95 s:
    mientras el icono de correr está encendido, Espacio hace que BF corra al otro lado; si cae donde está BF, muerte. Con
    el bot, BF se aparta solo.
- **Memoria**: los personajes y fondos de cada acto se cargan en otro hilo antes y se sueltan al acabar, como en la normal;
  `LazyCharacters.KEEP_MS` a 12,5 s para que el Sans pesadilla (222 MB) no se suelte entre el 1537 y el 1786. Las texturas
  grandes, reducidas a lo que se ven (Gaster Blaster a 0,45; DeathBlast a 0,8).
- Supuestos: dónde va la alarma de huesos del 512 (en BF); la caja del alma, la del fork (`battleBoundaries`); el choque
  del alma con los rayos y los huesos, por rectángulos (el fork usa una caja del sprite que no se pudo descifrar entera); el
  Bendy pesadilla escondido del final (el fork lo deja como rival invisible) aquí es Cuphead gigante, con la cámara donde
  la ponía el escondido; quien no tiene poses "-alt" (los pesadilla) canta con las normales (`plainAlts`).
- **Comparada con el mod (25/12/2026)**: además de lo de la normal, la lluvia se va con la cascada (se quedaba en la guitarra, en Bendy y en el
  final), Sans pesadilla ya canta en 2:25-2:28 (se quedaba quieto, buscando poses "-alt"), el BF naranja que esquiva sale solo en el pasillo
  normal, y el final va sin barra y con niebla.
- Pruebas (18/12 por la tarde, bot, debug): entera dos veces, 144 FPS de media (peor segundo 38-50 al cambiar al acto de
  la cascada, 2:45), saltos de cámara solo en los cortes de acto; pico 1.067-1.338 MB en uso, sin errores. Capturas: los
  Gaster Blasters y el alma con la caja entera (2:01-2:03), el alma azul y la alarma de huesos (2:36-2:38), la guitarra
  (3:15), Bendy pesadilla (4:05-4:10) y el final con los tres gigantes. Con abajo y muerte en el acto de Bendy (4:03):
  game over y reintento bien, 1.051 MB. En la release (17:07), 144 FPS en las capturas de 0:30 a 2:30. Sin probar a mano.

- **Parón de la cascada en Crossed Out Nightmare (28/12/2026)**: en el paso 1786 cambian BF y Sans a la vez; al cambiar BF, `LazyCharacters` soltaba al Sans pesadilla (todavía no puesto)
  y había que volver a leer su imagen: 1,3 s parado. Ahora cuenta como necesarios los cambios de ese mismo instante.

**Choma** (escenario `choma`, **`ChomaStage`**; chart `choma.json` de 2.335 notas, bpm 156, Hard; solo Inst: el
`Voices.ogg` del mod es el mismo audio).
- **Las cuatro cajas** en una cámara propia (`camChoma`, entre camGame y camHUD, sin zoom): Sans arriba a la izquierda,
  Cuphead arriba a la derecha, BF abajo a la izquierda y Bendy abajo a la derecha, cada una con su fondo y un velo negro
  encima que se aclara o se aparta cuando canta su personaje. El BF y el rival del chart, escondidos como en el fork.
- **Quién canta**: sin tipo, Cuphead; `nmSSing`, Sans; `nmBSing`, Bendy; `chomaDuet`, Cuphead y Sans; las del jugador, BF
  (del paso 2048 al 2304, el BF con guitarra). En los pasos 764 y 766, BF se ríe.
- **Pasos**: el texto "Crossed Out" troceado (257-1020), "Chomastered" y otro "Crossed Out" (1274-2300), "Guitar Solo"
  (2080-2300); entra Sans (1024), Cuphead se queda a la vista (1792), solo de guitarra con las otras cajas en penumbra
  (2048-2285), entra Bendy (2304), las palabras del final entran (2560); en el **3062** los tres pasan a pesadilla (fondos
  NM, iconos NM) y en el **3328** salen los NM nuevos, más grandes, con un destello blanco (respeta
  la opción de destellos); en el 3580 las cajas de los tres se apagan y en el 3590 la pantalla destella a negro. Desde el
  3583 no se puede pausar.
- **HUD**: ni la barra de vida ni sus iconos se ven (el fork los esconde); la puntuación, donde en Crossed Out. Flechas
  `NOTE_assetsCHOMA` del mod.
- **Comparada con el mod (25/12/2026)**: las poses de BF, Cuphead, Sans y Bendy (ver Crossed Out), los iconos fuera, el SICK y el combo del fork,
  Sans mirando al lado bueno (el fork lo crea con un quinto dato, «girado»; en `chardefs.json` ya va aplicado) y los pesadilla **recortados por
  su caja** (el `add` del fork cae en el hueco que deja su `remove`; aquí iban encima del marco).
- **Memoria**: BF con guitarra y los NM se cargan en otro hilo ~12-16 s antes de salir y los que ya no salen se sueltan
  (el Cuphead normal no: lo sigue usando el rival escondido del chart).
- Fiel al fork aunque parezca raro: en el paso 1792 el velo de Cuphead se mueve en x hasta "su y + 1000" (se va por la
  derecha).
- **Lleva mecánicas que su mod no tiene** (29/12/2026, él: «ahí ponerla las notas naranjas y azules de Sans, las distracciones de Bendy, y batallas de alma de todos los colores»); primero solo en el mapa y, desde el 30/12/2026, también en Freeplay (él: «Sí, también ahí»).
  Está en `ChomaMechanics` (`states/stages/extras/`), con dibujos y sonidos de Crossed Out, que es el mismo mod. Dónde cae cada cosa: `data/choma_mechanics.json`, de `tools/choma_mechanics.py`.
  - **Huesos de Sans**, desde que entra (paso 1024): 51 azules, que no se tocan (un cuarto de la barra), y 34 notas de BF que pasan a naranjas y no se fallan (un quinto). El chart no cambia.
  - **Tinta de Bendy** (`objects/InkSplats`), desde que entra (paso 2304): 53 notas que manchan la pantalla cada vez más; la quinta sin dejar que se limpie (2 s) mata.
  - **Carteles de Bendy**, seis: solo en tus descansos, tapando la caja al abrirse; los ataques empiezan cuando se van, 1 s después (él, 30/12/2026: antes caían sobre las notas y no daba tiempo a leerlas). Duran 1,1 s: se les quita el trozo de en medio.
  - **Dieciséis batallas de alma** (`ChomaSoul`, hija de `SoulPhase`), con las cinco almas de Undertale: seis en los turnos del rival y, desde que están los tres (3:41), **una en cada descanso**, diez (él, 30/12/2026). Fuera la celeste y la naranja, que eran nuestras.
  - **Los golpes que venían de la nada** (él, 30/12/2026) eran las estrellas de Cuphead: **no se pintaban nunca**, solo al romperse. `SoulPhase.add` esconde lo que se mueve hasta su primer recorte, y a ellas, que no se recortan (`clips = false`), no les llegaba. Y aun pintadas habrían salido corridas: su hoja lleva el recorrido dibujado
    (un cuadro de 922 px por el que la estrella va de un lado a otro, hasta 150 px lejos de donde hace daño), y al hadoken le pasaba con la cabeza de la bola. Ahora se ven, y salen de una hoja centrada (`SoulStar`, `tools/choma_mechanics.py --estrella`). Además, lo que da se pone rojo un momento, la vida se ve debajo de la caja (en Choma la barra está escondida) y la regla de los colores se recuerda en cada roja.
  - **La amarilla explica qué hacer cada vez** (`choma_yellow`): disparar dejando ESPACIO pulsado, una fila entera de estrellas, sin sitio claro para pasar hasta que se rompe alguna, una línea por donde sale el disparo y la franja azul de la que hay que salir.
  - La primera vez, un aviso con el dibujo de cada nota antes de que lleguen (`choma_notes` en `game_lines.json`); el de la tinta, debajo de la primera batalla de los tres.
- **Chispazos en su sitio** (29/12/2026): los `.txt` de `splashes/` llevaban los desplazamientos de otro tamaño y en las cuatro cajas salían corridos. Medidos en `wt9ozQC6ZNo`.
- Supuestos: en el 2304 el BF con guitarra se esconde (el fork solo enseña el normal); sin el aura (`doTheAura`) ni la
  viñeta (`vigShit`), que el modo de cajas no parece usar.

## Canciones sueltas pedidas el 18/12/2026

Miles de Likes, Pop-a-Corn, Sorry Missclick y Flintstone, en la sección de Bikini Horrors. Estas tres, aquí.

### Future Sound y Fantasy Girl 01 (Hatsune Miku: Project Funkin, Psych 0.7.2, 18/12/2026)

`python -I tools/ports/project_funkin.py` (carpeta `hatsune-miku-project-funkin`: las dos únicas canciones del mod). Semana
`fp_project_funkin`. Los Lua `stages/concert.lua` y `concert2.lua`, pasados a Haxe:

| Clase | Qué hace |
|---|---|
| `ProjectFunkinStage` | Lo común: imágenes reducidas (`data/project-funkin/textures.json`), filtro de color (`project-funkin-color.frag`) en el juego y el HUD, franjas negras, degradado (`blend.frag`), destellos y fundido final (eventos `Flash` y `ending`) |
| `ConcertStage` | El concierto: fondo, altavoces, suelo, público y luz. También para las dos del pack Vocaloid |
| `FantasyGirlStage` | Fantasy Girl 01 |
| `FutureSoundStage` | Future Sound |

- **Fantasy Girl 01** (3:22, 560 notas, 200 BPM): empieza y acaba en el concierto, y por el medio pasa por tres canciones de
  Miku, cada una con su Miku y su fondo: *The World Is Mine* (78,3 s, tras el grito de Miku en el HUD), *Rolling Girl*
  (107,4 s, con el piano delante) y *Triple Baka* (155,6 s, con Teto y Neru). El público sale con `Crowd-Appears`. Con el evento
  `camera`, el zoom cambia en medio segundo según quién canta; si se solapan los dos cambios manda el del rival, como en el Lua.
  Intro en vídeo (24 fps, de 4K a 720p), que se salta manteniendo ESPACIO; en el mod solo sale en modo historia, aquí la primera
  vez, como en los demás ports.
- **Future Sound** (3:25, 570 notas, 180 BPM): Miku de espaldas ante el público; canta solo el jugador, sin barra de vida ni iconos
  y con las flechas a la izquierda (con middlescroll o la carta morada, en el centro). Tres pantallas con Miku entran en el HUD por
  los lados (19,5 s; de 86 a 100 s; de 128 a 150 s). No trae voces aparte.
- **Las palmas de Future Sound, en la caja** (él, 29/12/2026: «colocar mejor los aplausos, así como en Fantasy Girl»): una por compás en los cuatro estribillos (`backbeat` en `tools/song_extras.py`), en el cuarto pulso, y medio antes en el último compás de cada cuatro,
  que lleva redoble. Medido en el audio: de las 39 de antes, cada 2 s, 20 caían donde no suena la caja; de las 55 de ahora, ninguna. Dificultad 4 (antes, 3).
- Flechas y chispazos: desde el 25/12/2026, los de siempre (antes, los M1KU del mod, los mismos del pack Vocaloid).

Diferencias a propósito: el game over de Future Sound usa `pf-miku-fs` (la que canta, que sí tiene animaciones de "Retry");
el Lua pide `M1KU_TB`, que no las tiene y se quedaba quieta. En Fantasy Girl, `Voices.ogg` (la que carga su motor); las voces
separadas del mod no suman lo mismo. Fuera: `thx4playingmockup.mp4` (el "gracias por jugar" de su semana) y
`mikumodcutscene_2.mp4` (la misma intro con otro brillo, que nadie usa). Texturas recortadas y reducidas a lo que se ve.

Pruebas (bot, `-mute`): las dos enteras, 144 FPS de media y sin errores. Fantasy Girl 01, 522 MB en uso y peor segundo a 72 FPS
(al cambiar de escena); Future Sound, 605 MB y solo baja de 60 en la cuenta atrás. 23 y 12 capturas: todas las escenas, el vídeo,
los destellos y el final, como en el mod.
Game over de las dos (el esqueleto de su BF con el puerro; Miku con "Retry") y flechas abajo, bien.

### Launch Sequence (Evil B01-K1LL3R, FPS Plus 1.9, 18/12/2026)

`python -I tools/ports/evil_bk.py`. De las cuatro canciones del mod, la única que pidió (es *Launch Sequence-R*, en Hard). Semana
`fp_evil_bk`. Escenario `bk-garage`, `LaunchSequenceStage` (`BkGarageSolo.hxc`, `LaunchSequenceRScript.hxc` y el motor, del
código público de FPS Plus).
- 1:54, 452 notas, 114 BPM. BK ensaya solo en el garaje del Dr. Einhoff ante un muñeco de BF: es el jugador aunque esté en el sitio
  del rival, y las flechas van siempre en el centro (`forceCenteredNotes`; la opción de él se restaura al salir).
- Suelo, techo y paredes en perspectiva: `objects/PerspectiveSkewSprite.hx`, pasado de FPS Plus. Cada borde tiene su scroll (lejos
  0,8, cerca 1,2) y la imagen se inclina al moverse la cámara; lo apoyado toma el scroll del punto que pisa (`scrollAt`).
- Cámara de FPS Plus: la mueven solo los eventos del chart (`camFocus`, `camZoom`, con su duración y su curva), se asoma 10 px
  hacia cada nota y da un golpe de zoom cada 4 pulsos. Al final, el HUD se va a negro (`fadeOutHud`).
- BK, su muerte y Einhoff son atlas de Animate, colocados como los coloca FPS Plus (los pies centrados en el punto del escenario,
  con la caja de toda su línea de tiempo: `vslice.animate_info`).

Diferencias a propósito: la música del game over es la nuestra (la suya es de FPS Plus y no viene en la carpeta del mod); sin
el icono de ganar ("EZ"), que no cabe en los de Psych; fuera BF, el rival y las escenas de su semana, que esta canción no usa.

Pruebas (bot, `-mute`): entera, 144 FPS (peor segundo 140), 326 MB en uso, sin errores. 14 capturas: el garaje, la cámara de cada
evento y el fundido final. Ojo: en la captura del fundido salen manchas blancas en las paredes; es la captura (píxeles negros
que guarda transparentes), no el juego.
Game over, bien (BK explota y queda humeando bajo el "Retry?"): en Psych un atlas de Animate no tiene ancho ni alto, así que la
cámara se apunta al centro de su caja con `camera_position` (más los 90 px de `deathOffset` del mod). Flechas abajo, bien.

### Night of Nights (Classic) (FNF 2024 Copy-Paste, Psych 0.7.2h, 19/12/2026)

`python -I tools/ports/copy_paste.py` (después de `project_funkin.py`). De la build `fnf-2024-copy-paste` (el antiguo `ogmod`), solo
esta canción del pack `mods/Miku` y su Sakuya (otras cuatro, al final de este archivo). Semana `fp_copy_paste`. Escenario `wiik4`, **`Wiik4Stage`**. No es la Night of
Nights de Touhou Funkin' (otra mezcla, otro chart): por eso «(Classic)», que sale de su propio rótulo, «A classic - Night Of Nights».
- 3:10 (la última nota, a 2:49), 664 notas, 260 BPM. Chart tal cual; los eventos venían dos veces (chart y `events.json`, iguales).
  `Voices.ogg` dura 0 segundos: sin voces.
- **Escenario** en el JSON (`objects`): las diez capas, recortadas sin pérdida (de 230 a 75 MB). Las dos rocas sueltas suben y bajan
  100 px con la canción (`wiik4.lua`).
- **Vida**: cada nota de Sakuya quita 0,009 con más de 0,1 (`wiik4.lua`) y otros 0,003 con más de 0,4 (`aaa.lua`); no mata
  sola. Va con la vida por nota del mod (`PlayState.useModHealth`): con la de Psych 1.0, acertando el 95 % se moría a mitad de
  canción (simulado con el chart).
- **Eventos**: `Set Cam Zoom` (siempre con el valor 2 vacío: cambia el zoom por defecto), `badapplelol` (fondo blanco y todos en
  negro) y `Cinematics` (dos barras negras de 120 px, flechas 80 px hacia dentro y fuera barra de vida, iconos, puntos y tiempo). El
  mod relanza sus tweens en cada fotograma desde donde están, así que se acercan cada vez más despacio: aquí, la misma curva
  (`1 - exp(-t / velocidad)`); con velocidad 16, las barras tardan veinte segundos en entrar.
- Rótulo de `INTRO.lua` (entra al empezar y se va a los 5 s; sin el nuestro) y el combo en texto de `combo_counter_v110.lua`.
- **BF** es el de Project Funkin (el mismo archivo), con los offsets de aquel: el pack lo movía con los del BF normal y al cantar
  abajo se hundía 40 px. GF y el esqueleto del game over, los del pack.
- Otra diferencia a propósito: al acabar las siluetas, la barra de vida recupera sus dos colores (en el mod se quedaba blanca entera).

- **Relojes de Sakuya** (26/12/2026, pedidos por el usuario; en el mod no los hay): diez de sus flechas sueltas son ahora `Clock Note` (las elige `copy_paste.put_clocks`: a 12 s o más, fuera de las siluetas negras; mismo número de
  notas), con la parada del tiempo de las otras tres (más arriba, en Touhou Funkin'). Aquí un cuchillo quita 0,4 y acertarlo da 0,08, porque la vida ya anda baja por lo que quita ella. Las rocas también se paran.

- **Cuchillos** (30/12/2026, él): en las partes fuertes, una de cada ocho notas sueltas del jugador es un `Knife Note` (38 de 664; `python tools/classic_knives.py`, que se puede repetir). Nunca una larga, ni en acorde, ni pegado a un reloj.
- **GF** es la de Mario's Madness (`gf-mm`), también suyo.

Pruebas (bot, `-mute`): entera, 144 FPS, menos de 440 MB en uso, sin errores. 13 capturas: el rótulo, las siluetas, las barras de cine,
el HUD que vuelve al final y el combo. Game over (el esqueleto, centrado) y flechas abajo, bien.

### Perfect Math (Cirno's Funky Rappin', Psych 0.6.2 con la lógica en el exe, 19/12/2026)

`python -I tools/ports/cirno_funky.py`. Del mod, la única que pidió, en Hard («lunatic» es el mismo chart a 3,1 y sin barra de vida, y
«baka» no lleva hielos). Semana `fp_cirno_funky`. Escenario `pmath`, **`PerfectMathStage`**. El mod no trae código: los eventos, las
capas, las velocidades y las cámaras se leyeron desensamblando su exe, sin ejecutarlo.
- 2:06, 343 notas (71 de hielo), 175 BPM. Tres fases, por el evento `Cirno Change BG` (valor 2, de 1 a 11):
  - **Clase** (0 a 11 s): todo negro y sin HUD; Cirno sube desde abajo, se aclara, cae un cartel (camOther) y la cámara se aleja de
    1,4 a 0,9. BF no está todavía.
  - **Autobús** (11 y 44 s): zoom 1,5, el fondo corre a 4.500 px/s, y el viento se lleva hacia la izquierda las calificaciones y los
    números del combo.
  - **Tormenta** (22 y 99 s): cielo de hielo, rayos a 5.500 px/s, hielo en dos capas (XY) y niebla; Cirno y BF suben y bajan 75 px. En
    la segunda, el HUD se ladea 5° en cada pulso, a un lado y a otro.
- `Camera Zoom Freq/Depth`: golpe de zoom cada N pulsos y su fuerza, en lugar del de cada compás (`camZoomingMult` a 0); `Camera
  Change Zoom`, lo que se suma al zoom de la fase. La cámara se asoma 20 px hacia la flecha del que canta.
- **Notas de hielo** (Hurt Note con su dibujo): tocarlas es un fallo y −0,3 (−0,1 las largas), lo de Psych 0.6. Sin chispazo: en el mod
  su hoja de chispazos está vacía.
- Nombres de la calificación, los del mod: Baka!, OK!, Confident!, The Strongest! y Lunatic!.
- Cinco personajes en hojas de 8192x4096 casi vacías: reempaquetados, de 640 a 260 MB.
- **Game over** según la fase: BF de siempre en el autobús, BF congelado que estalla en la tormenta (con su sonido). Que vaya así es
  deducido. El segundo solo tenía la primera animación: se queda en el último fotograma.

- **BF del autobús**: Psych mide al personaje (sitio y cámara) con el primer fotograma de su hoja, y el suyo es uno de la muerte, que
  esta canción no usa. Al reempaquetar hay que guardarlo: sin él, BF flotaba 95 px sobre el autobús y la cámara se iba al borde del
  fondo. La cámara de su game over va centrada en el hielo (`camera_position`): la del mod lo dejaba en una esquina.

Pruebas (bot, `-mute`): entera, 144 FPS (peor segundo 87), 522 MB en uso, sin errores. 25 capturas: las tres fases, el cartel, el
viento, los hielos y el HUD ladeado. Los dos game over (el de la tormenta estalla en medio segundo y se queda en negro, como su
dibujo) y flechas abajo, bien.

### Su Vecindad, Blackened, Power Hour y Daisuki (FNF 2024 Copy-Paste, Psych 0.7.2h, 19/12/2026)

`python -I tools/ports/copy_paste_songs.py [canción ...]`. Tres de `mods/Zmemes` y Power Hour, de `mods/Main`; con Night of Nights (Classic), semana `fp_copy_paste` y
grupo propio en Freeplay. Solo Hard, la que tenían. Lo que el pack repetía en todas (Set Cam Zoom, Cam Boom Speed, Cinematics, combo en texto, asomarse a la flecha)
está en **`CopyPasteStage`**, que ahora también usa `Wiik4Stage`. La vida por nota es la del mod (`useModHealth`).

- **Su Vecindad** (2:48, `cp-vecindad`, **`VecindadStage`**): Chavo y, desde el paso 895, Quico; el patio, o el primer plano del barril. Cada nota de los rivales quita
  0,014 con más de 0,4. Final a oscuras.
- **Blackened** (4:33, `cp-trialgrounds`, **`TrialgroundsStage`**; el pack la sacó de *FNF: Non-Stop Debate*): el juicio de Danganronpa V3 con Kokichi y Shuichi, los dos
  «mass panic debate» en rojo, los ojos que cruzan la pantalla, Monokuma, el duelo de cerca y los subtítulos. Una de cada cien veces sale Nagito.
  - **Los errores de script que se veían en el mod** eran de Lua: `luaDebugMode` encendido y scripts que usaban un texto, un sprite y funciones que no existían, y el del
    combo, que fallaba en cada nota. Aquí todo va en el escenario, sin Lua: no hay ninguno.
- **Power Hour** (2:59, `cp-bedroom`, **`BedroomPowerStage`**): el dormitorio, la pantalla que se ladea en cada pulso (`Kaboom`), el velo marrón y la barra de vida con
  marco rojo.
- **Daisuki** (3:27, `cp-sakura`, **`SakuraStage`**): el bosque de cerezos. Empieza en negro, sin HUD hasta los 23 s y **casi sin vida** (0,01 de 2), como en el mod, así
  que los primeros fallos matan. Al final, la carta de los dos en cinco pantallas.
- Personajes reempaquetados sin pérdida (`cp-*`). El del game over de Blackened solo traía la entrada: el bucle y el final son la misma imagen.
- **Sonido al morir** (25/12/2026): Blackened suena con el bocinazo de su `script.lua` (`copy-paste/horn`, que se copiaba y nadie ponía) y Power Hour con el
  `fnf_loss_sfx` que `mods/Main` pone en lugar del normal (`copy-paste/loss-power-hour`). Su música de game over también es otra en el mod (`Main/music/gameOver` y `gameOverEnd`) y no está puesta.

Pruebas (bot, `-mute`, 20/12): las cuatro enteras, sin errores, a 144 FPS (peor segundo 133, en Blackened). Pico en uso: Su Vecindad
619 MB, Blackened 505 MB, Power Hour 775 MB, Daisuki 582 MB. Night of Nights (Classic), que comparte el escenario de base, repetida entera:
456 MB.

## Mew4Mew y dos de Vs Sonic.exe (23/12/2026)

Cinco canciones más, solo en Freeplay: **Cutie Mew Mew Magic** (`cutie-mew-mew-magic`), **Mew 4 Mew** (`mew-4-mew`) y su **Meaner Mix**
(`mew-4-mew-(meaner-mix)`), de `D:/fnf-mods/mew-mew` (grupo «Mew4Mew»; Suki y la Legacy Mix no), y **Too Slow** (`too-slow`) y
**Hellbent** (`hellbent`), de `vs-sonic-exe` (grupo «Vs Sonic.exe»). Portadas: `python -I tools/build_covers_lote_2312.py`.

### Mew4Mew

`python -I tools/ports/mew_mew.py`. El mod es de NightmareVision (charts de Psych, scripts en `.hx` y un gestor de modchart propio).

| Canción | Escenario (`curStage`) | Clase |
|---|---|---|
| Cutie Mew Mew Magic | `mewCutie` (el café) | `MewCutieStage` |
| Mew 4 Mew | `mewSchool` (el colegio de día) | `Mew4MewStage` |
| Meaner Mix | `mewNight` (de noche, con un tramo de día) | `MewMeanerStage` |

- Lo común está en `MewStage`: la barra de vida con su marco de corazones, el borde de la pantalla, `Song Credit`, `White Camera Flash`,
  `Lyrics`, `Lyric Seperation`, `Chants`, las sombras, los colores de flecha por cantante, el tono rosa y la aberración cromática
  (`shaders/mew-blue.frag` y `mew-chromatic.frag`) y las frases de Pink al morir.
- Los modcharts van en `states/stages/objects/MewMods.hx` (sobre `ArrowMods`): los mismos pasos, valores y curvas que sus
  `modchart.hx`. Con la carta morada o su bloqueo las flechas se quedan quietas (y no se cruzan de lado).
- **Cambio de lado en Cutie:** en dos tramos (pasos 512-848 y 1648-1984) se tocan las flechas de Pink. El chart ya viene con las notas
  cambiadas de dueño (tipo `Mew Swap`) y el modchart cruza los dos campos (`cross`); un «You» con una flecha dice dónde. Maddie tiene un
  tercer carril pequeño encima de ella que se toca solo (`data/cutie-mew-mew-magic/maddie.json`). Con middlescroll se cambia de
  flechas pero no de sitio (los del rival están partidos a los lados), y con la carta morada no hay cambio ni «You» (23/12/2026).
- **Las notas que se encienden** (`sudden`), con la cuenta del mod desde el 30/12/2026 (él: «llegan muy tarde»). Se encienden entre 480 y 360 px de su flecha, más 360 por cada `suddenOffset`, y a medio camino ya se ven del todo. Aquí iba al revés, y a más `suddenOffset`, más tarde:

  | Tramo (pasos) | Antes | El mod | Ahora |
  |---|---|---|---|
  | Mew 4 Mew, 540 a 800 | 93 ms | 817 ms | 817 ms |
  | Mew 4 Mew, 928 a 1184 | 57 ms | 946 ms | 946 ms |
  | Meaner Mix, 152 a 316 | 194 ms | 417 ms | 500 ms |
  | Meaner Mix, 572 a 824 | 177 ms | 479 ms | 500 ms |
  | Meaner Mix, 1216 a 1344 | 174 ms | 492 ms | 500 ms |

  Es lo que falta para darles cuando ya se ven enteras, sin contar `boost`. En Mew 4 Mew están encendidas desde que entran en pantalla, como en el mod. En Meaner Mix, nunca menos de medio segundo (`MewMods.SEEN`), algo más que en el mod.
- El mod pone las flechas al fondo (`transformZ -0.35`): `MewMods` encoge todo el campo hacia el centro (×0,74). Se hace también
  con la carta morada, porque sin eso el borde tapa las de fuera.
- **No portado:** el selector de personaje (se juega con Maddie/Kris como en el original por defecto), el menú de pausa propio, el
  visualizador de audio y los sombreadores de deformación, radial, desenfoque y *glitch*. La barra de vida es una versión simplificada.

### Too Slow y Hellbent

`python -I tools/ports/sonic_exe_extras.py <carpeta de vs-sonic-exe> --only=too-slow,hellbent` (charts y scripts, de dentro de su exe).
Clases `TooSlowStage` (`tooslow`) y `HellbentStage` (`hellbent`), las dos sobre `SonicStage`.

- Too Slow: flashback, vídeo de entrada (se salta), sustos, pantalla partida y **Static Note** (al fallarla, estática y temblor).
- **La pantalla partida del final** (3:21 y 3:26; 30/12/2026): en la mitad de BF se veía a GF. El mod centra cada mitad en el centro del personaje, y en su motor (flixel-animate) un personaje de atlas mide lo que su dibujo; en el nuestro mide 0, y la cámara apuntaba a la esquina de BF. `TooSlowStage.middle` le suma medio cuerpo (517 × 480, de `AnimateBounds`). Comparado con `uD-jvJvCpq8` (canción + 85,6 s).
  **Lo mismo en un paso de Yourself** (1344 a 1472, sobre 1:57): la cámara de BF iba 258 px a la izquierda. En cualquier guion del mod que use `getMidpoint()` con un personaje de atlas, sumar medio cuerpo.
- **Su GF** (`too-slow-gf`, `unofficialGF` en el mod; 30/12/2026): el port llevaba la de siempre, más grande.
- **Comparada con un vídeo del mod (25/12/2026)**: la cámara de la segunda mitad la pone el motor dentro de su exe (`hellCamera`), y sin eventos el
  zoom vuelve al del plano (`SonicStage.restZoom`, para todas las de Sonic.exe). El sol del vídeo del infierno salía arriba a la izquierda y un
  tercio más grande: ahora, a escala 3 y con el centro en (340, 560), que es donde lo dibuja el mod aunque su script diga (-3500, -1600).
- Hellbent: tres escenas, vídeo de fondo en bucle, plataformas que flotan, flechas del rival dentro del escenario (no con la carta
  morada ni en calidad baja) y un tramo en que el juego toca solo. Hasta el infierno esas flechas **no se ven**: van detrás de la escalera, como en
  el mod (30/12/2026; hasta entonces se veían encima).

### Gotta Go, Fate y Yourself (Vs Sonic.exe, 27/12/2026)

Las tres del **Star Road** (las pidió él): Yourself, en su nodo 1, y Fate y Gotta Go, seguidas en el 5 (`nextSong`; `docs/specs/raymond.md`, «Entre Fate y Gotta Go»), como en el mod, donde el pantallazo del final de Fate es una broma para empezar Gotta Go. `python -X utf8 tools/ports/sonic_exe_extras.py --only=gotta-go,fate,yourself` (charts, guiones y atlas, de dentro de su exe).
Clases `GottaGoStage` (`gottago`), `FateStage` (`fate`) y `YourselfStage` (`yourself`), las tres sobre `SonicStage`, cada una con su game over. Cada una solo trae un chart (hard).
Autores: Gotta Go, MeDicenKay; Fate, Juno, Vania y MarStarBro; Yourself, Rogtary, Saster y MarStarBro.

| Canción | Duración | BPM | Notas de BF | Carpeta del mod |
|---|---|---|---|---|
| Gotta Go | 3:17 | 200 | 736 (y 24 `FakeNote`) | LORD X |
| Fate | 4:35 | 200 (195, 172 y 175 en medio) | 544 | LORD X |
| Yourself | 3:48 | 220 | 536 | STORY MODE |

- **Gotta Go**: Sonic en el anillo de su portada. Las flechas del rival giran por el fondo, en una cámara de detrás; BF no sale, y las suyas van repartidas a lo ancho. Los dos anillos (el suyo y el del game over) se guardan sin el margen de `image_trims.json`: el mod los rebajó a la mitad y su motor ya no se lo pone (medido con un vídeo). `FakeNote`: no hay
  que tocarlas. La canción se cuelga a mitad (el dibujo y la música se paran juntos) y vuelve. La primera vez, antes de empezar, el pantallazo azul del mod.
- **Fate**: Lord X en cuatro partes. El del centro de las celdas (`lord x m`) es la «GF» de la canción, y su guion de personaje le pone la cara y los ojos aparte, que miran a quien canta (`makeFace`). En la segunda cuenta atrás (`fateDodge`: 4 o 3 pulsos) y hay que **esquivar en el NOW** (±240 ms); si no, −0,7 de vida. Pulsar antes de tiempo gasta el
  intento. Los golpes van en `PlayState.attackHits`. Al acabar la letra, el grito, que va por fotogramas del atlas (`FateStage.screamAt`), y otro pantallazo azul.
- **Yourself**: al cambiar a Look-Alike, el rival anterior se esconde del todo (`visible`): el sombreado (`DropShadowShader`) no respeta la transparencia con la que lo esconde el motor y se quedaba en pantalla toda la canción (él, 28/12/2026).
- **Yourself**: BF ante un espejo. Hasta el compás 191 el reflejo copia cada fotograma de BF (`SonicStage.copyAnim`) y sus flechas no se ven; luego se suelta, rompe el cristal y sale. Pantalla
  partida con dos cámaras que siguen al objeto con `follow` a la mitad del ancho, como el mod (al ensancharlas, el encuadre se desplaza: es así). Dos vídeos mudos a la par de la música
  (`assets/videos/yourself/`), las flechas de los dos se cruzan y, con los focos, las de BF van de lado a lado.
- **Piezas nuevas para todas**: `FilterBank` (filtros de cámara que solo están puestos mientras hacen algo) y, en `SonicStage`, `useStartPlan`, `rememberStrums`, `moveStrum`, `SPREAD_X`,
  `copyAnim`, `customCameraPosition`, `customCameraZoom`, `cinematics`, `flashCamera`, `fullBlock` y `cpuAssist`.
- **Atlas con las claves largas** (`ANIMATION`, `SYMBOL_DICTIONARY`...): dos de Fate. El juego ya los leía; el importador, no (`sonic_exe.read_animation`).
- Con la carta morada o su bloqueo, las flechas entran y salen igual, pero no se cruzan, ni se mecen, ni se pasean.
- **Las muertes de Sonic.exe, rehechas con el vídeo delante (28/12/2026, tarde)**: las de la noche anterior no estaban bien (lo vio él). Estas notas mandan sobre
  lo que diga cada canción más arriba. Se han comparado fotograma a fotograma con dos vídeos de todas las muertes del mod (`q-UcdN_p63w` y `2kiQgozgg7s`) y con sus guiones
  (`scripts/raimbow death screens.hx` y el `gameOver.hx` de cada canción): Too Slow, You Can't Run, Triple Trouble (sus cuatro partes), Yourself, Gotta Go, Fate, Hellbent,
  Endless (US y JP), Chaos, Fatality, Godspeed, Found You, Fight or Flight, Prey y las dos Milk, muriendo en varios momentos de cada una. Las parejas (mod y nuestra), en
  `.claude/paralelo/revision/` (local). Lo que estaba mal:
  - **Fate y Hellbent**: la cabeza salía baja y las manos, descolocadas, saltaban de sitio al caer y al reintentar. Cada animación de la cabeza va por la esquina de su
    recuadro (`HEAD_IN`, `HEAD_LOOP`) y las manos se reflejan con la escala, no con `flipX`. La frase se dice **una vez** (el guion la carga en bucle, pero en sus vídeos no
    se repite), con su subtítulo.
  - **Al reintentar**, en Too Slow, You Can't Run, Triple Trouble, Fate y Hellbent: la música sigue hasta que acaba la animación de confirmar, y entonces salta el destello
    rojo con `gameOverEnd` (`GameOverCustom.lateEnd`). Antes se cortaba al pulsar.
  - **El último fotograma, entero** (`wholeLastFrame`): flxanimate da por acabada una animación nada más llegar a su último dibujo, y las manos de X no llegaban a cerrarse.
  - **Yourself, segunda mitad**: BF acababa a un lado, porque la cámara de la canción estaba desplazada (`targetOffset`). Se quita al abrir cualquier game over.
  - **Endless**: el BF y los majins, a su altura, y la risa del final sin medio segundo de parón (sus sonidos se cargan antes).
  - **Brillos**: los filtros de desenfoque de estos atlas salen aquí mucho más grandes que en el mod (`flixel-animate`). Rebajados en siete atlas (`soften_glow`, en
    `tools/ports/sonic_exe.py`), porque el esqueleto salía envuelto en una nube azul.
  Diferencias que quedan, a propósito: el Majin del final de Endless US va siempre centrado (en el mod sale centrado o cortado por la derecha según dónde estuviera BF en
  pantalla); cuando se acaba el tiempo en Endless, You Can't Run y Godspeed se vuelve al mapa (el mod cierra el juego); en Prey no están las tres vidas ni su minijuego. No hay
  vídeo de la muerte de Prey ni de la parte de píxeles de You Can't Run: siguen los números de su guion.
  Yourself: al reintentar, la cámara se aleja a 0,5 y sube 90 px mientras la imagen se pixela, con un fundido de 4 s. Gotta Go: al reintentar, corta a negro a 1,7 s.
- Si un atlas de Animate sale descolocado, brilla de más o acaba antes de tiempo, ver «Trampas conocidas» de `docs/specs/engine-changes.md`.
- **Imágenes que el mod guarda encogidas (28/12/2026)**: en `image_trims.json`, el séptimo número dice cuántas veces más pequeña está guardada la imagen. No se leía, y salían pequeñas el suelo oscuro de
  Fate, el suelo y dos montañas de Godspeed y el recuerdo de Too Slow. `Mod.image()` ya lo devuelve, y las tres clases dibujan cada una a su tamaño sin guardar la textura entera.
  Comprobado en su exe (escala el dibujo por ese número y luego lo mueve en píxeles del original) y, en Too Slow, con un vídeo.
- **Los vídeos de principios de noviembre son de una versión anterior del mod**: su exe es del 5/11/2026. En el recuerdo de Too Slow no se ven las montañas, y el suelo y las púas van en otro sitio. Para comparar
  Too Slow, You Can't Run y Triple Trouble, `uD-jvJvCpq8` (diciembre), que ya es la suya.
- **Desenfoques de los atlas de Sonic.exe (28/12/2026)**: los de sus personajes salían unas 4,5 veces más grandes que en el mod (Lord X al gritar en Fate, Xenophane en You Can't Run, Tails en Triple Trouble,
  BF y Fleetway en Chaos, y el Sonic de su fondo). El port los rebaja con `mod_blur` (`tools/ports/sonic_exe.py`).
- **El grito de Fate va atado a la canción** (`FateStage.updateScream`): si el juego da un tirón, el dibujo salta hasta donde va la música en vez de quedarse atrás.
- **Los letreros de acierto de Sonic.exe** (`states/stages/objects/SonicRatings.hx`): los del mod, en las canciones que los llevan y en el sitio que les pone cada una. Hasta el 28/12 salían los de Psych.
- **Los zarpazos de Fate (él, 28/12/2026)**: se veía a BF esquivar pero no el ataque. La nota de Lord X que cae en el mismo pulso le pisaba la animación en ese fotograma, porque el bloqueo se ponía después (en `updatePost`). Ahora se pone al empezar el ataque (`FateStage.holdAnims`).
- **El principio de Fate (28/12/2026)**: el mod arranca con la aberración de color puesta (0,1), que da los bordes rojos y verdes; aquí empezaba en 0.
- **Lo que la cámara hace por pasos (29/12/2026)**: además de su guion, cada canción de Sonic.exe mueve la cámara desde dentro del exe (`onStepHit` y `onSectionHit`), y eso no estaba. Va en `SonicStage`: `cueAt(paso, …)` cambia
  un punto o un zoom, `stepSpeed` da la velocidad de cada paso (10000 o más es un corte seco) y `sectionZoom`, el zoom del compás según quién canta. Lo usan Yourself, Triple Trouble, Chaos, Endless US, Found You y Godspeed.
- **Los golpes de zoom vuelven el doble de rápido que en Psych (29/12/2026)**: medido en sus vídeos, unos 6,3 por segundo en el juego (Chaos y Endless JP) y 6,5 en el HUD (Endless US); Psych, 3,125. Es de todo el
  mod: `SonicStage.updatePost` da un segundo paso igual al de `PlayState`, y `zoomDecay` sirve para las cámaras propias (la pantalla partida de Too Slow).
- **Desfases de sus vídeos** (segundo del vídeo = segundo de la canción + desfase): Chaos `PyZU0t_egEQ` +6,47; Endless US `vCsHsW4-l-Q` +0,4; Found You `l5huOGmkUqo` −0,1; Godspeed `vCpxAfAQwlQ` 0. En Chaos, el vídeo lleva
  las siete esmeraldas: para comparar, empezar la canción desde el principio.
- **Las diecisiete, repasadas otra vez contra su mod (30/12/2026, pedido 284)**: guion a guion y evento a evento, con sus vídeos delante donde los hay (de Chocolate Milk no hay). Lo que estaba distinto y ya no:
  - **El plano del principio** (`SonicStage.useStartPlan`, ahora desde `createPost` y para todas): Too Slow va centrada hasta 85,8 s, You Can't Run hasta 13,7 y Triple Trouble hasta 1,64.
  - **Al reintentar**, ni título ni cuenta atrás en las que llevan pantalla de inicio (`StartScreen.lua`, `seenCutscene`). Yourself y Prey no tienen espera nunca.
  - **Capas**: en el mod, lo que un guion añade sin `true` va detrás de los personajes y, si es del HUD, detrás de la barra, las flechas y las notas; y con `true` o con `game.add`, por delante de todo lo que ya
    hay. Así van ahora el velo rojo de Too Slow (tiñe el fondo, no a los personajes, y también con la pantalla partida), la estática de sus Static Note y la de Triple Trouble, la viñeta de Fight or Flight (delante de
    la barra), la barra de Godspeed (delante de las notas), los suelos y la barandilla de Prey (delante de los pies de Sonic), y los telones y la niebla de Fate (delante de la barra).
  - **Too Slow**: hasta 109,9 s las flechas solo suben y bajan, la barra aparece en 0,5 s y fallar una Static Note solo tiembla en el juego.
  - **You Can't Run**: a 15,4 s la cámara suelta el 1,2 y vuelve a 0,65 (faltaba un «Set Property» de su `events.json`); con el cristal descansa en 0,7, y la Phantom Note suena a 0,35.
  - **Hellbent**: la estática se corta con su dibujo (se acumulaban 36 ruidos de 16 s), Lord X sentado se mueve al compás (`fixedidle.lua`) y en el infierno sus notas son opacas y pasan por detrás de la barra.
  - **Fate**: el NOW es el pulso en que se lee, no el siguiente (pulsar justo en él contaba como demasiado pronto); a 188,5 s las flechas vuelven sin dar otra vuelta; el «GO!» y la barra espaciadora, en su sitio; sin temblor al
    fallar el esquive.
  - **Yourself**: con las franjas de los focos el letrero y el combo bajan 80 px (`comboBarInset`; la franja tapaba el número), las flechas de BF suben y bajan en 0,45 s y hay una aberración de color de 0,05 en toda la canción.
  - **Gotta Go**: las flechas caen opacas sobre el pantallazo azul. **Vanilla Milk**: el baile de Arin, entero y estrechado a 960x720. **Prey**: los golpes de zoom vuelven al doble de velocidad, como en las demás.
  - **Fight or Flight**: en la parte de «fight», Starved se queda en la última pose al dejar de cantar. **Found You**: sin segundo destello al reintentar pronto. **Chaos**: el zoom del plano, tras la entrada.
  - **El letrero de acierto en las de 4:3** (Fatality y las dos Milk) baja 100 px, como dice su `cleanResolution.hx`; iba a 80 y 90.
  - **Sin más diferencias**: Fatality y Chocolate Milk. **Ninguna**: Endless US y Endless JP.
  - **Distinto a sabiendas**: en Gotta Go se puede pausar durante la letra (136,8 a 175,2 s; el mod no deja) y, al morir, no se quedan las notas del rival congeladas en azul detrás del anillo (no hay vídeo con que
    comprobarlo). El reposo de Xeno en You Can't Run desde 1:25 quizá se queda quieto en el mod: su último fotograma es casi el mismo.
- **La fila de esmeraldas de Chaos (29/12/2026)**: se queda puesta hasta el final. Su script (`emeralds.hx`, dentro del exe) la apaga al coger la séptima si no se ha fallado ninguna, pero en el juego no ocurre: en su vídeo
  sigue ahí con las siete cogidas.
- **El vídeo de la ruptura de Yourself (29/12/2026)**: no salía nunca. A los 59 s el guion pone a 0 la transparencia de su cámara, y se tomaba por el final del vídeo; ahora solo lo quita si ya había empezado (`YourselfStage`).
- **El segundo Xeno de Triple Trouble (29/12/2026)**: es el mismo dibujo del revés, y flxanimate le da la vuelta con el ancho del dibujo anterior: saltaba de sitio al cambiar de animación. Ahora se dibuja con `scale.x` negativo y
  los desplazamientos de `triple-trouble-xeno-right.json` salen de `convert_atlas_offsets(..., mirrored=True)` (`tools/ports/sonic_exe_extras.py`).

Diferencias a propósito: los pantallazos azules se quedan **dentro de la ventana** (el mod ponía el juego a pantalla completa); sin el vídeo de después de Yourself (los códigos del mod); en el móvil,
otra colocación de flechas, que no se ha traído. La dificultad (Yourself 2, Fate 3, Gotta Go 5) sale de la fórmula: la decide él.

### Killbind (Evil B01-K1LL3R, FPS Plus 1.9, 24/12/2026)

`python -I tools/ports/evil_bk_killbind.py` (después de `evil_bk.py`). La segunda de la semana *tuesday1*, en Hard. Se juega en la
historia (`docs/specs/raymond.md`) y, después de perderla, en Freeplay (`fp_evil_bk`); no está en el mapa. Pruebas: `-song killbind`. Escenario
`killbind-garage`, `KillbindStage` (`BkGarage.hxc`, `BKNotes.hxc`, `BKEvents.hxc` y el motor, del código público de FPS Plus).
- 1:42, 138 BPM, velocidad 2,6; 349 notas de BF y 426 del robot. Tres pistas (`Inst`, `Voices-Player`, `Voices-Opponent`).
- Personajes: `bf-bk` (atlas propio: preocupado desde 0:55, «Fuck dude...» a los 0:13 y el calambrazo), `bk-rival` (cantos alternativos
  con una palabra en la cara, risas y el modo naranja), `gf-mm` y los muñecos de Dad y Einhoff.
- **Notas** (por su tipo en el chart): `damagePlayer;X` quita un X % (sin número, 1 %) y deja como mínimo 0,001; `noHeal` no cura;
  `forceMiss` (la X azul) no se puede acertar y no cuenta como fallo; `animSet;palabra`, el canto alternativo.
- **Vida, la de FPS Plus** (`Scoring.hx`): SICK +1,5 %, GOOD +0,75 %, BAD 0, SHIT −1 %, largas 6 % por segundo, fallo −4 %. Con la de Psych
  las notas del robot quitaban mucho más de lo que se curaba.
- **Eventos**: `KB <nombre>`, con los de serie del mod ya puestos. Cámara como en Launch Sequence (fija por personaje, la mueven solo los
  eventos, se asoma 10 px hacia cada nota y da golpes cada `camBopFreq` pulsos).
- **Final** (96,5 a 102,6 s): `PlayState.noDeath` (nuevo) impide el game over, la vida cae a cero en 0,65 s, BF queda `stunned` (sin teclas),
  desaparecen HUD, garaje y GF, BF se electrocuta, el robot se ríe cuatro veces y la tele se apaga. Acaba con el `endSong` de siempre.
- Game over de antes del final: el del BF de Mario's Madness (`bf-bk-dead`; el del mod es el de FPS Plus, que no viene en la carpeta).

Diferencias a propósito: los dos muñecos se ríen cuando fallas (en el mod solo Dad); la barra del robot, del color de su icono; el
apagado de la tele se monta ya centrado (en el atlas la raya se cierra hacia un lado: `write_turn_off` centra el blanco de
cada fotograma en la pantalla, sobre un negro); el set «worried» no tiene fallos propios (usa los normales). Sin portar: `bf-ee`/`bk-ee` (la
tecla 9) y la música de pausa del mod.

### TR-BK (Evil B01-K1LL3R, FPS Plus 1.9, 24/12/2026)

El mismo importador, escenario y personajes que Killbind. La primera de la semana *tuesday1*, en Hard; la primera de las dos de la historia
de Raymond y **se puede ganar**. Se juega en la historia y, después de ganarla, en Freeplay (`fp_evil_bk`); no está en el mapa. Pruebas: `-song tr-bk`.
- 2:11, 133 BPM, velocidad 2,1; 286 notas de BF y 279 del robot (`damagePlayer;1.5`). Sin X ni cantos alternativos.
- Eventos que Killbind no usa: `camBop` (golpe de cámara suelto; intensidad, duración y curva) y `camBopIntensity` (multiplica todos).
- **Entrada** (`TRBKIntro.hxc`): el robot se enciende (`startUp`, `evil-bk/start-up`), a los 7 s se ríen los muñecos y a los 7,5 s empieza. Solo
  la primera vez (ni en reintentos ni con `-start`); se salta manteniendo Esquivar (`HoldToSkip`).
- Muerte y final, los normales (`bf-bk-dead` y el `endSong` de siempre). Sin el final obligado ni el apagado de Killbind.

### Swing's Hell Tequilla (Goddess Reflux Funkin, Codename Engine, 24/12/2026)

Las notas largas curan por trozos (`sustainsHeal`, 25/12/2026), como en Codename: el rival quita 0,015 por cada trozo de las suyas.

`tools/ports/goddess_femme.py`; escenario `pandemonium`, **`TequillaStage`** sobre `DustinStage` (sus guiones de cámara, zoom y barras son los de Friday Night Dustin'). Es el duelo de Femme
(`docs/specs/shops.md`); en Freeplay, grupo propio (`goddess_femme`), al ganarla. Pruebas: `-song swings-hell-tequilla`.
- 2:32, 128 BPM, velocidad 2,8; 488 notas tuyas.
- **Tres cámaras**: el bar, las flechas de ella (enormes, detrás de la barra) y el juego. La mesa se inclina y se estira con la cámara (`DustinZoomSprite.skewX`, nuevo).
- **Flechas**: las de los dos se mecen y frenan al llegar; desde el paso 832 las de ella vuelan por el bar (`ArrowMods` con `sway`, `brake`, `boost`, `ripple`, `pull()` y `stretch()`, nuevos).
- Luces que laten, fogonazo del ventanal cada 16, 8 o 4 pasos, pantalla de borracho y más distorsión en el final (paso 1104), polvo en el aire. Todo eso, solo con shaders.
- **Vida**: cada nota de ella quita un 0,75 % sin bajar del 10 %; tus fallos quitan el doble. Barra y marcador, los del mod. BF no sale: la cámara mira a un punto.

Diferencias a propósito: sin su cuenta atrás (ninguna canción la lleva); sin los rótulos de SICK, como el mod. **No hay vídeo público de la canción** con el que compararla: se ha comparado con su código, guion a guion.

### Star Gamble (Petrifying Plumbers, 25/12/2026)

`python tools/ports/star_gamble.py` (`power-star-archives`, NightmareVision; sin su vídeo `poststargamble.mp4`); escenario `star-gamble`, **`StarGambleStage`**; pantalla de fallo, `substates/StarGambleOver`; la puerta con la historia, **`backend/StarGamble`**.
Es la canción de Buggy, la mascota de Raymond, en la caída del puente de W12 (`docs/PLAN_BUGGY.md`); en Freeplay, cerrada con «? ? ?» hasta empezarla allí (`starGambleSeen`), como las de Raymond. Pruebas: `-song star-gamble`, `-star-gamble <estrellas>` (`docs/guides/testing.md`).
- 4:07, 145 BPM, velocidad 2,6; 735 notas tuyas: 515 normales, 209 de Buggy (`SG Buggy`, pasos 832-1248), 8 de estrella y 3 sin animación.
- **Tres fases, las del mod** (`data/stages/hallway.hx`, con sus pasos): el pasillo, BF corriendo en cinco piezas (`runner`: el tronco y las piernas van por separado) y la mano que hay que saltar; a oscuras, escondido, con tus flechas en
  el centro; y la arena, donde se le ataca. Avisos, manos, cámaras, zooms y sombras, los suyos. Las flechas del rival aparecen una a una en el paso 112.
- **Las estrellas (nuestro)**: el contador (`sgfont`) está desde el principio. Son una **parte** de las que se llevaban, así que cuesta igual con 20 que con 400. En Freeplay, 100, como en el mod. Se pierde con la vida o con las estrellas a cero.

| Qué | Estrellas (de las del principio) |
|---|---|
| Goteo de toda la canción (`DRIP`) | −18 % en la fase 1, −10 % en la 2 y −22 % en la 3 |
| La mano, si no se salta (pasos 288, 564, 660 y 772; se cierra a 1,08 s) | −18 %, y 0,8 de vida (de 2) |
| Mientras aspira (`SUCKS`: 1600-1728, 1856-1931, 2048-2100 y 2176-2249) | −0,29 % por paso (−2,8 % por segundo) |
| Un fallo · un fallo con las notas de Buggy | −0,5 % · −0,8 % |
| Cada nota de estrella (dejarla pasar no es un fallo) | +2,5 %, sin pasar del 100 % |

- **ESPACIO** (acción `dodge`): en la fase 1, salta (0,62 s en el aire, espera 2,5 s); en la 3, ataca (espera 10 s): le corta el chorro a los 0,4 s y vuelve a los 5 s si el tramo sigue. El rótulo «PRESS SPACEBAR!!» sale la primera vez de cada cosa.
- **Flechas** (`ArrowMods`): las dos entradas del mod (la fila en el centro hasta el paso 110 y de 830 a 1248) y, nuestro, se mecen corriendo y tiemblan con cada mano; a oscuras se balancean y las notas salen tarde; en la arena dan patadas y ondulan, y **mientras
  aspira se van hacia él, se balancean y las notas llegan en espiral**, hasta que se le da.
- La vida: cada nota de Buggy quita 0,01 (de 2) hasta 0,30, como su `healthdrain.hx`; las colas largas no (en este motor tampoco curan).
- **Medido** con jugadores de prueba (`-beta-lab`, con las 100 de Freeplay): el bot acaba con el 37 %; uno bueno (18 a 22 fallos), con el 20 a 26 %; uno normal (28 a 35), con el 15 % o la pierde en el último chorro si lo ha cogido una mano; uno flojo muere en la fase 1.
- **Atlas**: los personajes del mod son de Adobe Animate; `tools/ports/animate_bake.py` los dibuja en atlas normales, ya al tamaño al que se ven (`hallwayanimated` era de 7304x5817), y `data/star-gamble/layout.json` dice dónde va cada uno. Todo junto, sin cargar por tramos: 625 MB en uso.
- **Shaders**: el tubo (`star-gamble-crt`) en juego y HUD toda la canción, y el contorno de colores desde el paso 1600 (con los destellos quitados, no sale). En las flechas, al 35 %: entero se comía sus colores.

Diferencias a propósito con el mod: el contador, el goteo y el robo; un chorro más (2048); la mano quita vida pero no mata sola; su `poststargamble.mp4` no sale al acabar (lo de después es de la historia): el trozo de la risa va antes de la canción. Comparada con su código, no con un vídeo del original.

### Pool-Parti (Bikini Horrors, 24/12/2026)

`python tools/ports/bikini_horrors.py <carpeta del mod> --only=pool-parti --no-common` (y lo mismo con `--register`); escenario `bikini-pool-parti`, **`PoolPartiStage`** sobre `BikiniStage`. Es el duelo de
Spongephanes; en Freeplay, con los demás de Bikini Horrors, al ganarla. Pruebas: `-song pool-parti` y, con los puntos de control, `-checkpoints`.
- 8:49, de 108 a 210 BPM, velocidad 3; 2.499 notas (1.435 tuyas), 422 eventos, 19 personajes (`pp-*`) y ocho vídeos, además del de entrada.
- **Vídeo de entrada** (`videos/pool-parti/intro.mp4`, 32 s): el `pizza_tower.mp4` que el mod pone antes de la canción desde su Freeplay (`songCutscenes`). Sale la primera vez, en el
  duelo y en Freeplay, y se salta manteniendo ESPACIO; no se repite al reintentar.
- **Cuatro fases** (`PoolPartiStage.PHASES` y `STARTS`): la piscina; Jellyfield, con Satanpants, Barnacles y la isla flotante; la persecución en moto de José Juan; y las cadenas, Plankton y el final
  con Spongephanes volando sobre un agua hecha con un shader, donde tus tres amigos cantan contigo (tipos de nota `Pool ...`).
- **Memoria**: el mod abre 1,9 GB de fondos de golpe. Aquí se han reducido a lo que se ve (unos 370 MB entre todos), cada tramo se carga antes en otro hilo (`BackgroundImageLoader`) y se suelta al
  pasar, y los personajes van por `LazyCharacters`. Se queda entre 300 y 400 MB en el contador del juego (1,15 GB el proceso).
- **Puntos de control** (`backend/Checkpoints`): solo en el duelo. En Freeplay, la canción entera de una vez (decisión del usuario: con el vídeo de entrada y sin puntos).
- La fila de flechas del rival va oculta, como en el mod (`visible: false` en su chart; 29/12/2026). Hasta entonces se veía.

## Happy Ending (mod `vocaloid-cover`, 27/12/2026)

`python -I tools/ports/happy_ending.py`. Semana `fp_vocaloid_cover`; en Freeplay, en **Extras**. Sin nodo. Del mod solo se trae esta canción
(decisión suya, 27/12/2026; la revisión del mod, en `PROPUESTA_VOCALOID_COVER.md`).
- Escenario `happy-ending` (`HappyEndingStage.hx`): fondo, cinco del público que se mueven al ritmo, tinte naranja, BF y GF.
  La GF es la del primer acto de *All-Stars* (`gf-allstars`, de Mario's Madness: de pie, con micro, sus poses de canto, fallo y esquivar), con los pies donde apoyaban los altavoces de la de siempre (él, 28/12/2026).
- **Cantan**: Teto (`one-teto`, el rival) y Miku (`one-miku`, detrás de ella). `MIKU` = solo Miku, `Duo Character Sing` = las dos,
  `GFBF Character Sing` = la toca el jugador y cantan BF y GF. El icono y el color de la barra siguen a quien canta (`ong-teto`, `ong-miku`, `gf`).
- **Quién canta, comprobado en `Voices-Player.ogg`** (él, 28/12/2026): en 0:21–0:26 (secciones 13 a 15) suenan BF y GF a la vez y el chart del mod se lo daba solo a GF; el script del port las pasa a `GFBF Character Sing` (la cámara
  sigue en GF). El resto suena como lo reparte el chart: BF hasta 0:14 y en 0:34–0:40, GF sola en 0:46–0:56, y las `GF Sing` sueltas de 0:56–1:02 son de GF. Se midió por el volumen (dos voces suenan 3 dB más fuerte) y el timbre nota a nota.
- Del mod global *Tyrannosaurus-Warrior*, lo que le llega a esta canción: empieza en negro (5 s), franjas, y los eventos de cámara
  `Zoom Camera`, `Set Cam Zoom` y `cameraSetTarget`. Al final (paso 1184), fundido a negro de 10 s, ya sin notas.
- **No se porta**: `videos/end.mp4` (ninguna parte del mod lo usa), su HUD (barra suavizada, iconos de tres caras, contador de combo movido),
  la transición de pegatinas y la tecla 9 (otro icono de BF).

## Dad Battle y Winter Horrorland (ANIMANIA!, 27/12/2026)

`python -I tools/ports/animania.py` (con `charts`, solo charts y audio). Mod `animania060` (ANIMANIA! 0.6 de KerSive, un V-Slice propio; su revisión,
en `MODS_ORIGEN.md`). Semana `fp_animania`; en Freeplay, en **ANIMANIA!**; en el mapa, en los nodos 2 y 4 del Star Road. Solo hard. Las otras ocho
canciones del mod no se traen.
- **Lo común** (`AnimaniaStage`, sobre `VSliceStage`): su HUD «AMTake» (barra curva, iconos que cambian con la vida, marcador de carteles, «FC» y las
  calificaciones sobre un borrón), la cámara que sigue la flecha que canta, sus eventos (barras negras, giro, golpe de cámara, temblor y aberración
  cromática) y **la vida como en V-Slice**: una «sick» da un 1,5 %, un fallo quita un 4 % y las largas suman un 6 % por segundo. Sin GF: el mod la
  deja tapada detrás del fondo.
  BF mira como en el mod: V-Slice le da la vuelta (`flipX = !data.flipX`), así que el `flip_x` de Psych es el `flipX` del mod tal cual
  (`vslice.convert_character`; antes lo invertía y salía en espejo).
- **El reposo va cada pulso** para BF y su padre, como en el mod (V-Slice, `danceEvery` 1; el monstruo, 2). Con el de Psych, cada dos, BF llegaba a
  los tres últimos fotogramas del reposo, con la boca abierta, y parecía roto (él, 28/12/2026, Winter Horrorland).
- **Dad Battle** (`AnimaniaDadStage`, `animania-alley`): el callejón con cielo, ciudad, niebla, lluvia (shader), coches que cruzan con su sonido y el
  reflejo de los dos. Las flechas del padre están en el escenario, detrás de él, y se balancean; las del jugador entran en el pulso 37. Las notas del
  padre quitan vida sin llegar a matar. En el pulso 223, el vídeo del solo (`videos/animania/dadbattle-solo.mp4`) con sus notas «solotime»: aparecen
  cerca, no restan si se fallan y dan 800 puntos.
- **Winter Horrorland** (`AnimaniaWinterStage`, `animania-mall`): entrada propia la primera vez (se salta manteniendo ESPACIO). Se empieza con **media
  barra** y cada ataque acertado devuelve un trozo. «dodge» y «attack»: mira, cuenta y ESPACIO en el último pulso; sin pulsar, se pierde vida o no se
  recupera. Va uno a la vez: el que llega con otro puesto se pierde, como en el mod. Las flechas del rival **no se ven nunca**. Nieve, teles,
  colgados, calavera, risas, barras y subtítulos con sus colores (`data/winter-horrorland/lyrics.json`). La café y el Task Manager salvan el fallo.
- **Decidido por mí:** sin el borde de luz de los personajes ni la capa «holygrad» (en su vídeo no se notan; el 28/12 quité las dos imitaciones, un halo amarillo y una luz de más tras el solo); el reflejo va sin inclinar ni
  desenfocar; el modchart de las flechas del padre, aproximado; la estela al esquivar son siluetas azules; el aviso de la tecla sale siempre (en el mod, solo
  con las ayudas puestas); texturas reducidas sin bajar de lo que se ve con el zoom máximo, y en calidad baja 12 capas de nieve. El desplazamiento de
  los iconos que declara el mod no se aplica: en sus vídeos no se nota. Al morir: en *Dad Battle*, BF en el centro (el punto de cámara
  del mod no vale aquí); en *Winter Horrorland*, el zoom de la muerte del mod y un punto de cámara medido en el juego (BF cae en la olla).
- **Comparadas** con dos FC de YouTube (`4UQ8VlNowNg`, vídeo = canción + 17,15 s; `tD5DOtezj0Q`, vídeo = canción + 1,9 s): cámara, sitio de las
  flechas, vídeo del solo, subtítulos, avisos de esquivar y final. Con el bot, menos de 0,8 GB en uso en las dos.
- **Comparadas otra vez (28/12/2026)**, con sus dos vídeos:
  - Los **atlas de Animate del fondo** (ciudad, columna, cajas, lluvia y techo) iban corridos: el mod los coloca por la esquina del dibujo entero, y el nuestro, por el origen del símbolo (`AnimaniaStage.fromCorner`).
  - El **zoom «classicLerp»** no llevaba a ninguna parte: en su exe va solo hasta el zoom nuevo, sin duración (`VSliceStage.lerpZoom`). Y el plano de los créditos mira a un punto del escenario (`cameraPoints`), no al personaje.
  - Algunas piezas llevan un **tinte** (`tint`) que no se leía.
  - **Las mezclas de los atlas** (`"B"` en BTA 1.3): flxanimate no las lee. El port marca los símbolos en modo «sumar» y `PsychFlxAnimate` los pinta así (fuego de la olla, teles, ciudad).
  - **Los desenfoques** (`"F": BLF`) y las capas en modo «superponer» tampoco: la ciudad de Dad Battle va horneada (`city_far` y su brillo `city_glow`, en modo sumar; `animania.py`, `alley_fix`), y la columna, sin las dos capas de luz que aquí salían como un foco duro.
  - **El marcador** de Dad Battle no está desde el principio: entra en el pulso 31, se quita durante el vídeo del solo y se va en el 384 (`AnimaniaDadStage.hudGroup`).
  - **El cartel del acierto**: el mod mide el borrón y la palabra con el primer dibujo de la hoja (`updateHitbox` antes de `play`); midiendo el suyo, las cifras del combo caían detrás de los pies de BF. En las dos canciones.
  - **Dónde sale ese cartel (29/12/2026)**: al alejarse la cámara encoge la mitad que el fondo, pero se mueve lo mismo que él. El guion del mod le pone un scroll de 0,85 que no llega a valer, porque el grupo donde lo mete le pone el
    suyo. Aquí sí valía, y en Winter Horrorland salía hasta 200 px a la derecha y 150 más abajo. `AnimaniaPopup`, medido en su vídeo a los 60, 62, 64 y 75 s.
  - Las gotas de la lluvia y de las cajas empiezan cada una en un dibujo distinto.
  - **La línea del tiempo**: el mod no lleva barra ni reloj, sino una raya de 7 px pegada arriba, a 0,4 de opacidad, que crece con la canción (`AnimaniaStage.buildSongLine`) y toma el color de cada
    borrón. En Dad Battle se va durante el vídeo del solo. Ese color no tiene tope: a partir de cierto combo, el borrón acaba en verde (0, 255, 153).
  - **Los subtítulos** de Winter Horrorland: la letra «Ruthless Sketch» del mod (`fonts/ruthless.ttf`, sacada de su exe por `animania.subtitle_font`), sin borde, con su caja negra redondeada a media
    opacidad y un tamaño por palabra.
  - **La cámara cuando canta GF**, en Winter Horrorland, no iba a su sitio: ahora mira a su punto del escenario (`camera.gf` de `animania-mall.json`, `AnimaniaStage.charFocus`).
  - **El vídeo del solo** de Dad Battle va en el mod de 74,50 a 95,13 s y aquí de 74,55 a 95,15, con `SyncedVideo` (29/12/2026). Los primeros 0,2 s se ve quieto su primer dibujo, blanco; en el mod, uno algo posterior.
  - **La nieve de las teles**: el cristal va en modo «superponer», que flxanimate no pinta, y se veía gris. Va horneado sobre los dibujos de la nieve (`animania.tv_noise`).
- **La muerte de Winter Horrorland** (`WinterGameOver`), comparada con `6EWMrOeWak8` (muere en 174,3 s; reintenta en 181,05): BF conserva el filtro de color del escenario (sin él, el humo salía verde puro y la olla, verdosa), y el
  fundido empieza a los dos segundos de reintentar, no a los 0,7. La cámara baja el doble de deprisa que la de Psych, y al reintentar ya no sale una mancha negra sobre la olla (una máscara del atlas). De la muerte de Dad Battle no hay ningún vídeo: no se puede comparar.

## Ochame Kinou (pack de Teto, 30/12/2026)

Origen: `qsych-teto-pack/mods/Ochame-Kinou` (Psych 1.0.4, el mismo motor que Yararara). La pidió para el nodo de World Is Mine: **dificultad 3, sin misiones ni mecánicas**, y con el Super Mushroom. `tools/ports/ochame_kinou.py`; escenario, `OchameKinouStage`.

- Chart del mod tal cual (150 BPM, 790 notas tuyas y 652 de Teto; 4:11), con sus 445 eventos. BF, el de siempre, con sus otras poses en una frase de cada tres; Teto, `ochame-teto`; GF, la invisible del pack (`yararara-gf`), que solo sirve para que la cámara mire al centro.
- El fondo rosa de Tetos y panes corre a 160 px por segundo hacia la izquierda, quieto respecto a la cámara. Encima, el marco de tele 4:3, y las flechas 75 px más adentro.
- La cámara se asoma 20 px hacia la nota de quien tiene la sección, y se queda asomada; con `cameraSetTarget` y 'true', fija en el centro.
- El HUD entra en el paso 50; en el 192 todo se va a negro cuatro pasos; en el 219 vuelven los dos, más cerca. Barras negras y estela blanca de BF en la última vuelta (2:40 a 3:11) y negro final en el paso 2460.
- Comparada con un vídeo del mod (youtu.be/95q4zHBNcU0, que empieza 5,6 s antes que la canción) en 24 momentos: iguales el fondo, los cortes, la cámara, las barras y las poses. La estela va por el reloj, una copia cada 0,05 s: `FlxTrail` cuenta fotogramas.
- Al probarla con `-start` pasado el 2:35, la cámara y el HUD se quedan cerca: hasta que Teto canta (3:11) el juego no los devuelve. Jugándola desde el principio no pasa.
- **No está en el mod aunque lo parezca**: `Shader2.lua` (gris, rayas, espejo, brillo) pide `scripts/shader`, que el pack no trae, así que allí no se ve nada de eso. Tampoco se trae.

## Los game over, contra sus mods (30/12/2026)

Pedidos 94, 123 y 236: comparadas 55 canciones (Bikini Horrors, Doki Doki, Mario's Madness, Ourple Guy y las que salían con el de por defecto). Lo que cambió:
- **Las que salían con el esqueleto de siempre mueren con la calavera de Mario's Madness**, con su música y su cuchillo: Silly Billy, Su Vecindad, Daisuki, las dos Mew 4 Mew (con sus frases encima) y Godrays y Promenade, estas dos con la música de su mod
  (`GameOverSubstate.resetVariables` la pone siempre que la canción no traiga la suya), y OEEA, Gospel, Parish, Worship, Zavodila y Termination (en su `gameOverChar`). `mfm-bf-dead` y `mfm-bf-car-dead` ya no los usa nadie.
- **Happy Ending**, con los vídeos de Miku y de Teto, como Ghost Train (`VocaloidGameOver.BOTH`).
- **Bikini Horrors sin vídeo** (Powerscaling, Sorry Missclick y Rempalago): la música entra a los 2,40 s, la cámara va a 0,04 y el fundido dura 4,23 s (`BikiniGameOver`), como en su motor.
- **Unbeatable**: la cámara da un golpe de zoom (1,1 a 1 en 0,4 s) cada dos segundos (`NesBeatGameOver`, su `coolStartDeath`).
- **Epiphany y Your Reality**: sus sitios y su cámara (arriba, en Doki Doki).
- **Launch Sequence** espera los dos audios de su mod (`gameOver-pico.ogg` y `gameOverEnd-pico.ogg`), que no están en la carpeta: hasta entonces, como estaba. Al dejarlos en `D:/fnf-mods/`, `python -I tools/ports/evil_bk.py --musica` los pone sin tocar nada más.
- Iguales ya antes: las de Ourple Guy, las demás de Mario's Madness y las de Bikini Horrors con vídeo. Beathoven, Crucify, Glitcher e It's Complicated se quedan con la papelera (él).
