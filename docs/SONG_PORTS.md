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
de canción en que sale). Sin ese archivo sale la franja por defecto con el nombre de la canción. Va en
una cámara propia creada al aparecer, por encima de todo, también de un vídeo que ya esté sonando.
Un escenario también puede crear el rótulo por su cuenta (`new objects.SongCard(...)`) en otro
momento: así lo hace chaos.

| Canción | Rótulo |
|---|---|
| yararara | franja roja de Kasane Teto, en el segundo 1 (sobre el vídeo de entrada) |
| chaos | pantalla de inicio como la de endless pero en amarillo (`slide`, fondo negro), antes de la intro y solo la primera vez: la crea `FleetwayStage`, y la intro de la estatua empieza al fundirse. Las imágenes (`chaos/StartScreen/`) las hace `tools/ports/sonic_exe.py`: el círculo de endless con el tono girado al oro y CHAOS ACT 1 con letras de otras pantallas del mod (C y S de CYCLES, H y A de HAZE, O de TOO SLOW) en el sitio del título de HEDGE |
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
| `source/states/stages/TurmoilSweep.hx` | Last Course (escenario `turmoilsweep`). |
| `source/states/stages/SuperBad.hx` | Bad Day (escenario `superbad`). |
| `source/shaders/RippleShader.hx` | La distorsión del veneno de Bad Day (copia del mod). |
| `source/substates/GameOverCustom.hx` | Base para game over propios de un escenario (`GameOverSubstate.custom`). |

Las dos usan las flechas, chispazos y calificaciones de Mario's Madness
(`images/mario_madness/` y `"stageUI": "mario_madness"` → `images/mario_madnessUI/`), y 0.023 de vida
por acierto / 0.0475 por fallo, como el mod.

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
- Láser ("Eat this!"): se esquiva con la tecla de esquivar en el último segundo; si pilla, BF muere.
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
- Vida "Lunatic" (decisión del usuario), suavizada el 16/12/2026 tras su revisión: **7 estrellas** al empezar (el mod, 5;
  `START_STARS`), cada fallo quita una (7 fallos = muerte) y, al perderla, suena el golpe de Touhou (`danmaku/death`, de
  Touhou 10) y hay **2 s de invulnerabilidad** (`INVULN_TIME`: las estrellas parpadean y los fallos y balas no quitan
  otra). Cartas (`CardLife`): la azul hace que tocar una `danmaku_NOTE` no quite nada y la café salva la última estrella
  una vez; la verde y la roja, por `healthGain`/`healthLoss`. Las notas
  normales no curan; `danmaku_NOTE` hay que evitarla (tocarla quita una estrella), `power_NOTE` da una. Una nota
  larga fallada cuenta una sola vez (el escenario cobra el daño: Psych con "Guitar Hero sustains" no lo hacía).
- **Bomba con ESPACIO** (acción `dodge`), 3 usos: tarjeta de Reimu y ola blanca, borra las balas, no salen nuevas en
  3 s y **mientras dura los fallos no quitan vida** (las estrellas laten). Junto a las bombas sale `[SPACE]`.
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
- **Cornered** (`waterfall`, `CorneredStage`): Undyne (strumline oculta) es la GF; iconos de Sans y Undyne juntos;
  partículas de agua, sección de Papyrus fantasma con ola de flechas, botón ATTACK de adorno, Undyne blanca y luego la
  Inmortal (rayo del ojo, nieve azul, barra de tiempo de 3:19 a 5:35); notas NOTE_undyne que llegan girando.
  **Hueso de la barra de vida** (16/12/2026, `boneHealth.hx` del mod, que ninguna canción carga): en la fase de Undyne la Inmortal
  (pasos 1543-2156, hasta que el HUD se esconde) un hueso sale sobre el corte de la barra y la vida baja 0,1 por segundo (de 2) hasta
  el 55 %; mientras está, los aciertos curan ×0,75 (se suma al ×0,75 de las notas). Cartas: la bajada pasa por `healthLoss` (roja y
  opción de vida perdida; no por `drainHealth`: no es el rival cantando) y nunca mata (se para en el 55 %), así que la café no
  interviene. `DustinHUD.createBone/setBone/updateBone` (dibujo, junto a la barra) y `CorneredStage.setBone` (vida); el atlas
  `bone_assets` sale de `dustin.py` (`stage_waterfall`).
- Diferencias a propósito: ventanas de acierto de Psych; vídeo centrado; botón ATTACK animado; la Undyne blanca es la
  normal teñida (sin la copia de 176 MB); texturas reducidas sin bajar de la resolución a la que se ven (Thermal Shock
  ~710 → ~468 MB, Cornered ~1000 → ~766 MB).
- Probadas: enteras en botplay sin errores, pausa y game over con reintentar.

### Found You (Vs Sonic.exe, NORMALCD)

Normal CD (`found-you-normal`) contra Metal Sonic (`found-you-metal`), con Amy como GF (`found-you-amy`); los tres son atlas
de Animate convertidos como los de chaos. Escenario `ncd` (`NCDStage.hx`); `sonic_exe.py --only=found-you`. Todo lo que el
mod tenía en scripts va en Haxe: el cuarto (puerta, tele, robot, sombras), la oscuridad de "fadeBG", las flechas fuera de
pantalla hasta "showNotes", la barra de vida sin marco (`SonicHUD` con `hudFrame = ''`), viñeta que late, barras de cine,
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
    mod, con la garra encima de Amy y el cuerpo fuera de plano. Bajado lo medido (`ROBOT_SHIFT`).
  - Lo que no cambia: la bola de Metal que se ve alargada es un fotograma de estiramiento de su `outro` (igual en el mod).
    Lo que quedaba: tras el `cameracenter true` de los 344 s el mod abre mucho más el plano (~0,63 del nuestro). La regla
    está dentro del exe (PlayState compilado: ni `ncd.hx`, ni `events.json`, ni `cameraSettings.json` ponen ahí un zoom;
    el último del chart es 1,6 a los 342,7 s y `MiddleZoom` vale 1,2), así que el valor es **medido, no sacado del mod**:
    `NCDStage.eventCalled` pone `END_ZOOM` = 0,8 como zoom por defecto en el último `cameracenter true` (>= 340 s) y la
    cámara llega con el suavizado de Psych (~1 s; el mod no mostraba tween ninguno). Sin probar (16/12/2026, sin compilar):
    si el plano no coincide, es solo `END_ZOOM` (y, si hace falta subir el centro, `MiddleY` de `cameraSettings.json`).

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
  - **Broken Reality, texturas**: `ground` y `light` (7111x4000, 109 MB de gráfica cada una) a 6044x3400 (x0,85; 78 MB): el zoom
    más alto de camGame con ellas a la vista es ~0,82 (ataques: +0,35 sobre ~0,43), así que a x0,85 se ven 1:1. Más no se puede
    reducir sin que se note (la mitad habría quedado a 0,5 de lo que se ve). `dustin.py` (`HALL_MAX_ZOOM`) lo repite igual y
    `dustin.json` lleva el factor en `textures`.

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
- Fallo del mod que se mantiene: el sonido de Godfield solo suena con el primer BF
  (`CataclysmStage.GODFIELD_SOUND_FIRST_BF_ONLY`). `cutscene.mp4` y los créditos (solo historia) están en Pendientes.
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
`CodesState.hx`): `exp` (EXP de las tiendas), `key` (llaves del mapa), `song` (desbloquea una canción oculta de Freeplay,
semana `fp_codes`; `CodesState.lockedCodeSongs()` la esconde hasta entonces), `image` (una o una lista seguida),
`video` (pantalla completa con la música callada; ENTER/ESC lo cortan) y `message`; `warning` = aviso antes (OK / ESC). Partida:
`gottenCodes` y `codeSongs`. Los archivos los copia `tools/ports/gorefield_codes.py` (no sobrescribe `codes.json` sin
`--force`).
Música propia: *Flower Viewing Mound ~ Higan Retour* de Touhou 9 (`music/codes.ogg`, en fundido; al salir vuelve la del
menú). La saca `tools/ports/touhou_music.py` (ver `docs/OVERWORLD.md`, "Música de Touhou").
Nuestros: LASAGNA (+500 EXP), CATNIP (llave `catnip_key`; en el mod abría Breaking Cat), TEST (canción `test`), MONDAY
(mensaje). Del mod, tal cual: imágenes HUMUNGOSAURIO, PERUFIELD, PIJURRO, BUFFIELD y PENKARU (sus 4 seguidas, sin el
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
- **HUD pixel** (`pixelHUD` y `timeBars` del mod): flechas de 14 px a ×8 (`daPixelZoom` 8 mientras dura la canción; las
  calificaciones se dejan a ×6), barra de tiempo con las cabezas de cada canción y relleno del color del rival, barra de
  vida pixel con dos pizzas, puntuación con `DIGILF__.TTF` ("Score: X | Misses: Y") y 5 estrellas (más del 50, 60, 70, 80 y
  90 %). Sin salpicaduras ni cuenta atrás: rótulo con la música de cada canción.
- **Eventos del exe**: `tweenZoom` ("zoom,tiempo[,se queda]"), `setNotePosition` (`swap`/`middle`; no con la carta morada),
  `PlayVideoSprite` (precargado y quieto en el segundo 0, encima de todo), `dismantledShader` (`crtmatrix.frag`), mosaico
  (`mosaic.frag`, ligado al sprite `pixel` del Lua) y `beatsPerZoom` (golpe de cámara cada N pulsos; lo cambian los charts
  con "Set Property"). Para los Lua del mod, `hudAssets` y `stars` como en el exe.
- **Personajes** con prefijo `ourple-` (`ourple-bf`, `ourple-freddy`, `ourple-mark`...: `freddy` o `foxy` chocarían con otro port), cambiados también en los charts, los "Change Character" y los Lua (`rename_characters`: solo donde son personajes; los sprites de Dismantle y los valores de los eventos `'` de Bite siguen igual). Los iconos, `icon-ourple-*`.
- **Adaptación de los Lua** (`fix_lua`): clases de Psych 1.0, `camFollowPos` → `camFollow` (+ evento `ourpleSnapCamera`
  donde el mod fijaba la cámara de golpe, en Terminated), rutas `ourple/...`, fuentes renombradas.
- **Lore**: el game over de Ourple Guy (resorte) va fijo en pantalla a zoom 0.8 como en el mod.
- **Dismantle**: vídeo de entrada (32 s) con el HUD fundiéndose después; niños, animatrónicos que caminan y mueren, mosaico,
  CRT y resorte con "liveleak".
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
  - Barra de vida pixel: los rellenos de `objects/Bar` se hacían al tamaño de la barra de Psych (601×19) y, escalados al
    marco del mod, su recorte (en píxeles de la imagen) solo pintaba 2/3; `OurpleStage.styleHud` los rehace al tamaño del
    marco (vale para Lore, Midnight, Dismantle y Terminated).
  - Terminated: mientras canta GF (notas del jugador con `gfNote`: sus secciones y "GF Sing") las flechas del jugador y
    las del rival cambian de lado (0,35 s, desde 0,6 s antes de su primera nota hasta medio camino a la siguiente de BF).
    No con la carta morada ni con middlescroll.
  - Bite: en el mod no es pixel (`bite.json`, `isPixelStage: false`): `stageUI` "ourple" con las flechas normales del mod
    (`images/ourple/NOTE_assets`) y sus calificaciones ("YEAH!") y números (`images/ourpleUI/`), a precisión normal.
    Markiplier va en su propia cámara entre el HUD y camOther (copia la de juego): encima de las flechas y del negro de
    las 6 AM, que ya no lo tapa.
  - Probadas enteras en botplay sin errores: Terminated 63 FPS el peor segundo (al empezar) / 481 MB; Bite 139 / 682 MB.

### Bikini Horrors (Powerscaling, Paracetamol, Rempalago, Trick or Trouble, SteamUnlocked)

`python -I tools/ports/bikini_horrors.py [--only=a,b] [--register]` (mod de Codename Engine en `sponge/mods/bikini-horrors`).
Semana `fp_bikini_horrors`. Base común `BikiniStage.hx` (hereda de `CodenameStage`) para todas las canciones del mod; cada
escenario es una clase propia: `PowerscalingStage` (`bikini-bob-cave`), `ParacetamolStage` (`bikini-paracetamol`),
`RempalagoStage` (`bikini-karate`), `TrickOrTroubleStage` (`bikini-tot`) y `SteamUnlockedStage` (`bikini-basement`). Configuración de cada canción en `data/<canción>/bikini.json` (la escribe el script).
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
  pelea final; vídeo `tortilla_de_overdue`. El `FlxTween.quadOut` del mod (no existe) va lineal.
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
- Probadas enteras en botplay sin errores (peor segundo: Powerscaling 62 FPS, Paracetamol 74 y SteamUnlocked 56, en la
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
    Codename (dibujo y cámara se mueven (s − 1) × fotograma / 2) y, con `persistentChars` (solo esta canción), cada
    personaje vuelve con la escala, el sitio y la cámara con que se fue, como las instancias precargadas del evento del
    mod: Cristobal en el epílogo (normal y glitch a 1,25 en 1666,1300) y Bob gigante al final (escala 4 y su cámara).
    Con `persistentChars` el nuevo sale además con su propio alfa (1 la primera vez, o el que tenía al irse), como en el
    evento del mod: el "Change Character" de Psych le pasaba el del anterior y por eso Isaac steam (269 s) y aura-monster
    (322 s), los dos con alas, heredaban el 0 del fundido del paso 2799 y no se veían.
  - Paracetamol: las pantallas múltiples (pasos 2160-2390) salían más grandes que la vista y con franjas negras entre
    ellas. OpenFL agranda un 25 % la textura del filtro de la cámara en cuanto la cámara ocupa un poco más (al girarse
    0,3° hacia quien canta) y ya no la encoge, así que el shader repartía más que la pantalla. `bikini-splitScreen.frag`
    recibe ahora el tamaño de la vista (`iView`, que `ParacetamolStage.update` pone en cada fotograma) y reparte solo
    esa parte. Otros shaders de cámara que usen coordenadas de 0 a 1 podrían descuadrarse igual: no se ha visto en
    ninguna otra canción.
  - Pruebas (con el bot, capturas, pausa y game over con reintentar en las seis): Paracetamol entera, peor segundo
    88 FPS, pico 1.002 MB en uso; SteamUnlocked entera (antes del arreglo del alfa), 70 FPS y 1.463 MB (con `-start` y
    reintentar sube a 2.041 MB: se carga todo de golpe); Rempalago 136 FPS y 771 MB; Trick or Trouble 992 MB.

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
  solapaban dos tweens; se ve igual); los huesos quietos (patella.xml no les da animación); las calificaciones de Psych
  en su sitio (el mod movía el `comboGroup`). bf-sb (8192x8192) reducido a x0,75: solo se ve hasta los 80 s con la cámara
  a ≤ 0,72. Fuera: `cutscene.mp4` (solo historia), pantalla de carga y el easter egg de los cuadros.
- Probada entera en botplay sin errores (peor segundo 97 FPS; pico 1.104 MB en uso, 1.521 MB privados), pausa, game over
  a los 40 s y a los 100 s (ya en el escenario de Sans) con reintentar, y `-card purple`.

### Sonic.exe (extras): You Can't Run, Fight or Flight y Fatality

`python -I tools/ports/sonic_exe_extras.py [--only=you-cant-run,fight-or-flight,fatality]` (lee de dentro de `Vs
Sonic.exe` como `sonic_exe.py`). Semana `fp_sonic_exe`. Las tres heredan de `SonicStage` (cámaras de cameraSettings.json,
letras, splashes, pausa de Sonic, HUD con marco) y llevan la pantalla de inicio del mod (`objects/SonicStartScreen.hx`,
StartScreen.lua tipo slide) en lugar de la cuenta atrás. Personajes con el prefijo de la canción (`ycr-`,
`fight-or-flight-`, `fatality-`) para no chocar con los de chaos/endless.
- **You Can't Run** (`you-cant-run`, `YouCantRunStage`): rocas normales, parte pixel (pasos 528-800: cueva a ×4, GF
  flotando, flechas `pixelUI/sonic_exe/NOTE_assets`, HUD pixel de sonicHUD.lua) y cristal (desde el 800: el rival se
  enfada, sus flechas tiemblan y en 1192-1418 giran; no con la carta morada). Phantom Note (textura de Dani): el bot no la
  toca y dejarla pasar no es fallo; tocarla quita 0,3 de golpe (`PHANTOM_HIT`, más que el mod por la revisión del
  16/12/2026) y luego vida 10 s (se acumula; nada con la carta azul). Viñeta, aberración y
  glitch de shaders.hx, FlashCamera. Vídeo YRC la primera vez antes de la canción y Triple Trouble al acabar, los dos
  saltables manteniendo ESPACIO (`HoldToSkip`). Game over
  propio (pixel: CONTINUE con cuenta atrás de 10 s; al llegar a 0 vuelve al menú, el mod cerraba el juego).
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
  en `camOther`, mientras la canción ya avanza por debajo como en el mod (sus primeros 16 s son la intro); se salta
  manteniendo ESPACIO (`HoldToSkip`) y al acabar o saltarlo destella en rojo. No vuelve a salir al reintentar. BF huye y MX le persigue: fondos que se repiten en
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