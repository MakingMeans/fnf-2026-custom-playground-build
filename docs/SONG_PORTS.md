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
- Vida "Lunatic" (decisión del usuario): 5 estrellas al empezar, cada fallo quita una (5 fallos = muerte), las notas
  normales no curan; `danmaku_NOTE` hay que evitarla (tocarla quita una estrella), `power_NOTE` da una. Una nota
  larga fallada cuenta una sola vez (el escenario cobra el daño: Psych con "Guitar Hero sustains" no lo hacía).
- **Bomba con ESPACIO** (acción `dodge`), 3 usos: tarjeta de Reimu y ola blanca, borra las balas, no salen nuevas en
  3 s y **mientras dura los fallos no quitan vida** (las estrellas laten). Junto a las bombas sale `[SPACE]`.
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
| `UltraFieldStage.hx` | Las flechas y notas del rival en una cámara girada 90° por debajo de camGame (cruzan la pantalla hacia la derecha), glow, warp y aberración, viñeta tintada, zooms del modchart. |
| `MondaylovaniaStage.hx` | Bloom y aberración en todo el juego, estelas de colores, botplay forzado (pasos 1172–1200), piel de guitarra, la GF canta desde su strumline oculta (`ExtraSingers`), fundido a blanco. |

Diferencias a propósito: sin cuenta atrás, sin pantalla de carga ni el minijuego tras tres muertes; los aciertos del botplay
forzado no suman puntuación; las texturas solo se recortan (zoom hasta 1,75: no se pueden reducir sin perder calidad);
`end-cutscene.mp4` (solo historia) está en Pendientes. Probadas: enteras en botplay sin errores (Mondaylovania tiene algún
bajón corto: peor segundo 50 FPS), `-Hit "Blue Note"` y `-Skip "Orange Note"` matan, pausa y game over con reintentar.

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
  invulnerabilidad); sin anillos, fallar o un golpe mata. Peligros al azar: pinchos, badnik que embiste, pájaro con
  gancho, abeja con caja de fuego. En botplay salta solo.
- HUD de Sonic (SCORE, TIME, RINGS), rótulo, barras de cine, letras palabra a palabra (en inglés). Las luces de la pista
  (`MapLights`) y el shader del desfile del cielo se sacaron del exe; el desfile (`SkyParade`) es una versión mínima.
- Arreglos sobre el mod: la calidad baja ya no revienta; el ghost tapping forzado no se guarda en las opciones.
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
  Vídeo de entrada (se salta manteniendo ESPACIO 2 s: salta a 32,9 s) y "let's go" (74 s, de 4K a 1080p). **Ataques**: 23
  barras de Undertale; Esquivar en el centro: PERFECT/GOOD/BAD curan; BF se teletransporta junto a Sans. **Drenaje** por las
  notas de Sans y Papyrus. **Flechas que cambian de sentido** (49 veces) con transición, tinte azul y el HUD arriba. El
  botplay ataca solo (PERFECT) salvo que se pulse en ese ataque.
- Diferencias a propósito: un solo `epicimpact` (el mod lo ejecutaba dos veces); `goLeftScroll` (no existe en el mod) no hace
  nada; sin destellos no hay parpadeo ni destello del HUD. Texturas: solo recortes (los zooms no dejan reducir), salvo el
  alma de GF.
- Probadas: enteras en botplay sin errores; Blaster con `-Press "dodge@202.9"` (se libra) y `"dodge@195"` (vida 0.05);
  ataque con `-Press "dodge@44.85"` (cura) y `"dodge@44.2"` (fallo); pausa y game over con reintentar.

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
- Fallos del mod que se mantienen: la transición de godfield-alto no se ve y el sonido de Godfield solo suena con el primer
  BF (`CataclysmStage.GODFIELD_SOUND_FIRST_BF_ONLY`). `cutscene.mp4` y los créditos (solo historia) están en Pendientes.
- Probada entera en botplay sin errores (peor segundo 60 FPS), pausa y game over con reintentar.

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
`--force`); también dibuja el botón `images/mainmenu/menu_codes` con la fuente papercuts-2.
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

