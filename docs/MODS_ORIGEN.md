# Mods de origen (`D:/fnf-mods`)

Inventario de la carpeta de donde salen las canciones portadas: qué mod hay en cada carpeta, en qué motor va, dónde
está su código y qué canciones trae. Sirve para elegir canciones y, al portar, para saber si hay que leer el código de
GitHub o basta con los scripts del propio mod. Hecho el 17/12/2026 para la cuarta tanda.

Reglas:
- La carpeta es **de solo lectura** para Claude; los scripts de `tools/` la sacan de `tools/mods_root.py`.
- Los mods los descarga el usuario, uno por carpeta. Claude no descarga mods.
- Los comprimidos se descomprimen con `tools/unpack_mods.ps1`: cada uno va a su carpeta, con el nombre de la tabla de
  abajo, y el comprimido original se mueve a `_descargas` (con `-Delete`, se borra si se descomprimió bien). Con
  `-RenameOld` renombra también las carpetas viejas. Todo de una vez: `powershell -ExecutionPolicy Bypass -File tools\unpack_mods.ps1 -RenameOld -Delete`. Con `-DryRun` solo dice lo que haría.
- Ninguna canción se porta hasta que él diga cuáles (`CANCIONES.md`, estado "Anotada, sin programar").

"Dónde está el código":
- **Mod a la vista**: los scripts (Lua, HScript, `.hxc`) están en la carpeta del mod y se leen tal cual.
- **En el exe**: lo propio del mod está compilado. Hace falta el código publicado o, si no lo hay, rehacerlo a partir de
  imágenes, charts y cadenas del exe, como se hizo con Ourple y Sonic.exe.

## Carpetas que ya estaban (portadas antes)

**Renombradas el 17/12/2026** (aprobado por él; lo hizo `tools/unpack_mods.ps1 -RenameOld`). Las notas, commits y docs
anteriores usan el nombre viejo. Los scripts de `tools/` piden cada mod con `mod_dir()` de `tools/mods_root.py` (tabla
`RENAMED`), que vale con los dos nombres. Comprobado después: los mismos 26.719 archivos y 17,0 GB que antes de moverlas.

| Nombre viejo | Carpeta | Mod | Motor | Dónde está el código | Código publicado |
|---|---|---|---|---|---|
| `mamami` | `marios-madness-v2` | Mario's Madness V2 | Psych 0.4.2 (`Mario.exe`) | En el exe | Sí: https://github.com/Dewott2501/Mario-Madness (Apache-2.0) |
| `sanic` | `vs-sonic-exe` | Vs Sonic.EXE (restauración) | Psych 1.0.4 compilado | En el exe (charts y scripts metidos dentro) | No oficial |
| `field` | `gorefield` | Gorefield | Codename | Mod a la vista (`mods/gorefield`) | Sí: https://github.com/lunarcleint/gorefield |
| `dustin` | `friday-night-dustin` | Friday Night Dustin' | Codename | Mod a la vista (`mods/dustin`) | No hace falta |
| `sponge` | `bikini-horrors` | Bikini Horrors | Codename | Mod a la vista (`mods/bikini-horrors`) | No hace falta |
| (nuevo, 25/12) | `power-star-archives` | Petrifying Plumbers 1.0.0 (Star Gamble, la única portada; trae también Overseer, Pesky Plumbers, Mirrorside y Version Control) | NightmareVision (Psych con HScript; `PP.exe`) | A la vista: `assets/data/stages/*.hx`, `assets/scripts` y `assets/data/notetypes`. Los créditos por canción, en cadenas del exe | No hace falta |
| (nuevo, 24/12) | `goddess-femme` | Goddess Reflux Funkin (demo) | Codename | Mod a la vista (`mods/Drunkness`) | No hace falta |
| `ourple` | `vs-ourple-guy` | Vs Ourple Guy | Psych 0.6 (`VsOurpleGuy.exe`) | En el exe y en sus Lua | No |
| `teto1` | `qsych-teto-pack` | Pack del Qsych Engine (YARARARA y otros de Teto y Miku) | Qsych (Psych 1.0.4) | Mod a la vista | No hace falta |
| `clubpe` | `clubp-literature` | ClubP Literature (World of Chaos) | Codename | Mod a la vista | No hace falta |
| `hakurei` | `hakurei-ii` | Amazing!Oneshots (Hakurei II) | Codename | Mod a la vista | No hace falta |
| `ogmod` | `fnf-2024-copy-paste` | Build de Psych con los packs Main, Miku, Trollge, Xeno y Zmemes (recreaciones). De aquí, por decisión del 19/12/2026, solo Night of Nights (pack Miku) y su Sakuya | Psych 0.7.2h | Mod a la vista | No |

## Descargas del 17/12/2026 (ya descomprimidas)

18 comprimidos, descomprimidos el 17/12/2026 con `tools/unpack_mods.ps1 -RenameOld -Delete` (los comprimidos ya no
están). Comprobado después: cada carpeta tiene todos los archivos de su comprimido, con el mismo tamaño.

| Comprimido | Carpeta | Mod | Motor | Dónde está el código | Código publicado |
|---|---|---|---|---|---|
| `Doki.Doki.Takeover.Windows.zip` (1,2 GB) | `doki-doki-takeover-plus` | Doki Doki Takeover Plus | Propio (`DokiTakeover.exe`) | En el exe | Sí: https://github.com/Team-TBD-Studio/Doki-Doki-Takeover (fuente entera, Apache-2.0, archivado) |
| `preview4-hexdesktop-1-1_.zip` | `hex-v3` | Hex V3 (`mods/hex` + `mods/modchart-engine`) | V-Slice "Preview #4", texturas `.dds` | Mod a la vista (`.hxc`) | Sí: https://github.com/Kade-github/Hex-V3 (scripts y herramientas de Hex V3) |
| `qt_psyched-up-edition_v22_0832a.zip` | `qt-psyched-up` | QT, Psyched Up Edition v2.2 (port a Psych) | Psych (`QT.exe` + `mods/`) | En el exe y en `mods/` | Original: https://github.com/Hazardous2468/QT-mod (trae carpeta `PSYCH ENGINE`) |
| `entity-demo-final.zip` | `entity-demo` | Entity (demo final) | Psych (`Entity.exe`; canciones en `assets/`) | En el exe | No encontrado |
| `floweringfnf_9212a.rar` | `touhou-funkin` | Touhou Funkin' | Psych (`PsychEngine.exe` + `mods/`) | Mod a la vista | No encontrado |
| `funky_murder_night.zip` | `funky-murder-night` | Funky Murder Night (Murder Drones; demo cancelada) | Codename | Mod a la vista | No encontrado |
| `mid-fight-masses.rar` | `mid-fight-masses` | Mid-Fight Masses (port a V-Slice; no el HD de Psych) | V-Slice | Mod a la vista | No oficial (el original se retiró) |
| `x-pansion-demo_50302.zip` | `whitty-x-pansion` | Whitty X-PANSION (demo) | V-Slice | Mod a la vista | No encontrado |
| `vsvamp_427f3.zip` | `vs-vamp` | VS VAMP | V-Slice | Mod a la vista | No encontrado |
| `akage_reimagined_v-slice_b4ba1.zip` | `akage-reimagined` | Akage Reimagined (port a V-Slice) | V-Slice | Mod a la vista | No encontrado |
| `ghost_train_1080p.zip` | `ghost-train` | Ghost Train (Miku y Teto) | V-Slice | Mod a la vista | No encontrado |
| `vocaloid_pack_v10_psych_104_.zip` | `vocaloid-pack` | Pack Vocaloid V10 | Psych 1.0.4 (carpeta de mod) | Mod a la vista | No hace falta |
| `vs_oeea_cat.rar` | `vs-oeea-cat` | Vs OEEA Cat | Psych (`PsychEngine.exe` + `mods/My-Mod`) | Mod a la vista | No hace falta |
| `pibby_apocalypse_7837d.zip` | `pibby-apocalypse` | Pibby: Apocalypse (carpeta de mod; `mod_url.txt` apunta a `gamebanana.com/dl/1707241`) | Psych (carpeta de mod, sin exe) | Mod a la vista | No oficial |
| `carti dropped.rar` (672 MB) | `hit-single` | Hit Single (build "carti dropped"; `content/<semana>/`) | Motor propio (`Friday n Fnightfunkin.exe`) | Scripts `.hxs` a la vista; el motor, en el exe | No |
| `ddto-bad-ending-_101_.zip` | `doki-doki-takeover-bad-ending` | Doki Doki Takeover: BAD ENDING 1.0.1 | Psych 0.5.1 (`DokiTakeover.exe`) | En el exe | Sí: https://github.com/Team-TBD-Studio/Doki-Doki-Takeover-BAD-ENDING (Apache-2.0) |
| `skeletons_vs_jellybean_8f79f.zip` (sustituida el 18/12/2026) | `skeletons-vs-jellybean` | **Atrocity Fan Sprites** (`pack.json`; antes aquí estaba Skeletons vs JellyBean, con Atrocity Showdown) | Psych 0.5.2+ (carpeta de mod, sin exe) | Mod a la vista (Lua) | No hace falta |
| (ya descomprimida por él, 18/12/2026) | `hatsune-miku-project-funkin` | Hatsune Miku: Project Funkin | Psych 0.7.2 (exe + `mods/HatsuneMiku-ProjectFunkin`) | Mod a la vista (Lua) | No hace falta |
| (ya descomprimida por él, 18/12/2026) | `evil-b01-k1ll3r` | Evil B01-K1LL3R | FPS Plus 1.9 (carpeta de mod, sin exe) | Mod a la vista (`.hxc`) | El motor, sí: https://github.com/ThatRozebudDude/FPS-Plus-Public |
| (ya descomprimida por él, 19/12/2026) | `cirno-funky` | Cirno's Funky Rappin' | Psych 0.6.2 (`Cirno's Funky Rappin'.exe`) | En el exe | No encontrado |
| `indie_cross_-_crossed_out_aafc0.zip` (596 MB) | `indie-cross-crossed-out` | Indie Cross: Crossed Out (GameBanana 633697) | Motor de Indie Cross (`Indie Cross - Crossed Out.exe`) | En el exe, **charts incluidos** (no hay `.json` de canciones) | No encontrado |

Los V-Slice y los Codename se portan como Gorefield y Dustin: chart, eventos y scripts del mod, adaptados. Hex V3 trae
texturas `.dds` que hay que pasar a PNG.

## Descargas del 21/12/2026

| Carpeta | Mod | Motor | Dónde está el código | Código publicado |
|---|---|---|---|---|
| `mew-mew` (333 MB) | **Mew4Mew** (`meta.json`: «Friday Night Funkin mod about the infamous Deltarune character "Pink"»; fuente por defecto `Deltarune.ttf`) | Build de FNF con `content/Mew-Mew/` y redirección de estados (`stateRedirects`: Splash, Title, MainMenu, Freeplay, Credits) y scripts `.hx` de tipo V-Slice/Troll; modcharts con un `modManager` (como el modchart-engine de Hex V3) | Mod a la vista (`content/Mew-Mew/`); el exe no se ejecuta | No se ha buscado |

**Canciones** (`content/Mew-Mew/songs/`, cada una con `data/hard.json` y sus scripts): **Mew-4-Mew** (y sus variantes `mew-4-mew-legacy` y
`mew-4-mew-meaner`), **Cutie-MewMew-Magic** y **suki**. Ninguna está elegida ni portada; no están en `CANCIONES.md`.

**Qué son los «luas»** (no son Lua de Psych: son **HScript `.hx` de canción**, unas 7.900 líneas): `modchart.hx` (los efectos de flechas con
`modManager.queueSet/queueEase(paso, paso, "modificador", valor, 'ease', jugador)`: `tipsy`, `drunk`, `squish`, `opponentSwap`…; de 300 a 683 líneas
por canción), `camera movements.hx` y `cam transitions.hx` (la cámara por pasos; el de Cutie-MewMew-Magic tiene 1.006 líneas), `shaders.hx`,
`shadows.hx`, `notes.hx`, `death.hx`, `character select.hx`, `window.hx` (suki mueve la ventana), `visualiser.hx` y `maddie.hx`; en `scripts/`
están los globales (`Events.hx`, `Chant.hx`, `Lyrics.hx`, `Black Bars.hx`, `ui.hx` y los estados `Mew*.hx`) y en `scripts/modifiers/` el
modificador propio **`SpiralModifier.hx`** (`spiralX/Y/Z` con `Offset` y `Period` por eje: las flechas en espiral según su distancia visual a la
receptora; `pos.x += visualDiff * spiralX * 0.1 * cos(phase)`).

**Qué técnicas hay** (estudio del 22/12/2026, bloque 5; solo lectura):
- **Modcharts de flechas por tabla de pasos** (`modchart.hx`, 300 a 682 líneas por canción): `modManager.queueSet(paso, "modificador", valor, jugador)` y
  `queueEase(paso, paso, "modificador", valor, 'curva', jugador)` (`-1` = las dos filas), `queueFuncOnce` (una vez) y `queueFunc` (cada fotograma entre dos
  pasos: un seno que mueve `transformX` y `localrotateZ`). Los más usados: `transformX/Y` (y `transform0X..3X` por carril), `tipsy`, `drunk`, `opponentSwap`
  (las dos filas cambian de sitio), `confusion` (giro de la receptora, de 360 a 0 en cuatro pasos), `localrotateX/Y/Z` (gira toda la fila en 3D), `beat`,
  `squish`, `mini`, `sudden` (las notas aparecen tarde), `boost`, `receptorScroll` (la fila se pasa al otro lado) y los `spiral`. Casi todo son **pulsos**:
  `set` al valor máximo en el paso del golpe y `ease` hasta 0 en 4 u 8 pasos (cada compás o cada cuatro pasos en las partes fuertes).
- **Espiral** (`SpiralModifier.hx`): el desvío de cada nota **crece con su distancia a la receptora** (`distancia × valor × 0,1 × cos/sin(distancia × (periodo + 1) × 0,01 + desfase)`),
  así que en la flecha vale 0 y la espiral solo se ve en las notas que vienen. El `Offset` se anima por pasos para que la espiral gire. Solo la usan
  `mew-4-mew` (un `spiralZ` en el 928) y, sobre todo, `mew-4-mew-meaner` (`spiralY/Z` con el valor negativo del periodo, y `spiralXPeriod`).
- **Cámara** (`camera movements.hx`, `cam transitions.hx`): booleanos de efecto (`camDynamicZoom`, `cameraBounce`, `bfAgain`) que se encienden por pasos
  y que, en cada pulso (`onBeatHit`), mueven con `FlxTween` el zoom de `camGame` (+0,05 en los impares, vuelta en los pares) o el `camFollow` a derecha e
  izquierda (±250 px). Una cámara aparte para los personajes (`characterCam`) y un negro que funde (`black`, `blackBack`).
- **Shaders** (`shaders.hx`, por canción): bloom, `DropShadowShader`, `ChromaticAbberationShader`, `warp` (distorsión), `radial` (desenfoque radial), `HSLColorSwap`,
  `WiggleEffect`; en `camGame` y `camHUD`, a más o menos según `shaderIntensity` (Light / Heavy); `blur`, `distortion` y `hue` se animan con tweens.
- **Cosas de otro tipo**: `suki/window.hx` mueve la ventana del sistema (círculos, infinito, caída; **no se porta**: toca el escritorio), `Lyrics.hx` / `Chant.hx`
  (letras y coro), `notes.hx`, `shadows.hx` (sombras de personaje), `visualiser.hx`.

**Para qué sirven aquí** (punto 0 y 1 del bloque 5 de `PLAN_CORRECCIONES_W1_W3.md`): se portan como un `Stage.hx` con tabla de pasos, igual que `RedTerrorStage`
o `HeatwaveStage`; nunca se copia el código tal cual ni se ejecuta el exe. Lo que se ha aprovechado:
- **`backend/ArrowMods.hx`** (22/12/2026): nuestra versión pequeña del `modManager`: tabla `set` / `ease` / `pulse` por paso evaluada sobre el paso de la canción (no
  acumula: saltar a mitad de canción da lo mismo), con `x`, `y`, `spread`, `swap` (el `opponentSwap`), `drunk`, `tipsy`, `beat`, `bounce`, `spin` (el `confusion`),
  `hop` (el baile de Sorry Missclick) y `spiralX/Y` con `Period` y `Offset` (el `SpiralModifier`: lo pide cada nota en `Note.followStrumNote` por la distancia
  a su flecha). Lo usan Glitcher 2026 Ver., Mortal Dash, Space Girl y Bird Brain, y Butcher Vanity sigue con su desplazamiento propio.
- **Pulsos con `queueSet` + `queueEase`** como patrón de todos los efectos: golpe en el paso, vuelta a 0 en N pasos (`ArrowMods.pulse`).
- **La espiral que gira** (el `Offset` que sube en cada compás) y los **cambios de sitio de las filas** en los duetos (`opponentSwap`).
- **Golpes de cámara por pulso** (zoom y balanceo), que son los de las partes de `PARTS` de `Glitcher2026Stage` y `DroneFxStage`.
- **No se ha tomado**: `localrotateX/Y/Z` (girar la fila en 3D: las notas largas se deforman y el recorte de las largas de Psych no lo aguanta), `sudden`/`receptorScroll`
  (cambian de qué lado vienen las notas), el movimiento de la ventana y los shaders de bloom y `warp` (ya hay cromática y cortes de imagen en `ScreenFx`).

## Descargas del 27/12/2026

| Carpeta | Mod | Qué se usa |
|---|---|---|
| `vocaloid-cover` | Vocaloid Cover 2.2.5 (Psych recompilado, sin firmar; revisado sin abrirlo: `PROPUESTA_VOCALOID_COVER.md`) | La canción *Happy Ending* (nodo 3 del Star Road) y sus iconos de Miku y Teto. Lo demás, descartado por él |
| `animania060` | ANIMANIA! 0.6 de KerSive (GameBanana 563168; V-Slice propio, sin firmar; revisado sin abrirlo) | *Dad Battle* y *Winter Horrorland* (nodos 2 y 4 del Star Road) |

**`animania060`** (843 MB): diez canciones (Tutorial, Bopeebo, Fresh, Dad Battle, Cocoa, Eggnog, Winter Horrorland, Manager, Phone Call y Test) en
formato de V-Slice (`chart` y `metadata` aparte), con guiones por canción, personaje, escenario y módulo. Revisión ligera (27/12/2026): Defender no
encontró nada (sin quitar nada); `Animania.exe` y `lime.ndll`, sin firma; `libvlc.dll` y `libvlccore.dll`, firmadas por VideoLAN e iguales a las de
otros mods, como las 360 DLL de `plugins/`; sin guiones de sistema ni dobles extensiones; sus guiones no hacen nada peligroso. El exe lleva las
direcciones de su repositorio (mira versión y noticias) y de GameJolt; **no se ha ejecutado**. No se subió nada a ninguna web. SHA-256 del exe:
`6f17e89af5b734e9f0a0edac5814a9c63b422f195d6d5c38182db27390bf5314`.

## Canciones de cada mod descargado

Sacado del listado de cada comprimido, sin descomprimir. ✔ = ya portada. ★ = estaba en sus sugerencias. Lo que eligió el
17/12/2026 está en `CANCIONES.md` ("Anotadas, sin programar").

- **Doki Doki Takeover Plus** (34): Baka, Bara no Yume, Beathoven (Natsuki Mix) ★, Catfight, Constricted, Crucify (Yuri
  Mix) ★, Deep Breaths, Drinks on Me, Dual Demise, Epiphany, ERB, Glitcher (Monika Mix) ★, High School Conflict, Hot Air
  Balloon, It's Complicated (Sayori Mix) ★, Joyride, Libitina, Love n' Funkin', My Confession, My Sweets, NEET, Obsession,
  Our Harmony, Poems n' Thorns, Rain Clouds, Reconciliation, Shrinking Violet, Takeover Medley, Titular (MC Mix), Wilted,
  You and Me, Your Demise ★, Your Reality (y variantes "-alt" de Baka, Love n' Funkin' y Shrinking Violet). **No trae
  Markov**: Markov es de la *Bad Ending*, otro mod (abajo).
- **Hex V3** (20): B.I.T., Bombs n' Combs, Cooling, Detected, Dunk, Encore, Eye2Eye, Glitcher ★, Glitcher (Remix),
  Headbasher, Hello World, Hexcript, Java, Jumpin, LAN, LCD, RAM, Rightpace, Tangerine, That Retro Song.
- **QT Psyched Up** (7): Carefree, Careless, Censory Overload, Cessation, Interlope, Terminate, Termination ★.
- **Entity** (4): Promenade ★, Shotgun Shell ★, Parasite ★, Godrays ★.
- **Touhou Funkin'** (4): Flowering Night ★, Lunadial, Night of Nights, Scarlet. Su música son arreglos de Touhou sacados
  de un mod: choca con la regla de "música de sus propios juegos"; lo decide él.
- **Funky Murder Night** (3): Mortal Dash ★, Red Terror ★, Space Girl.
- **Mid-Fight Masses** (5): Casanova, Gospel ★, Parish, Worship, Zavodila ★.
- **Whitty X-PANSION** (3): Ballistic ★, Lo-Fight, Overhead.
- **VS VAMP** (3): Vamp ★, Violent, Vivacious.
- **Akage Reimagined** (1): Akage Reimagined ★.
- **Ghost Train** (1): Ghost Train ★.
- **Vs OEEA Cat** (1): OEEA ★.
- **Pack Vocaloid** (46): Bad Apple (y Sekai), Bake no Hana (y Sekai), Baumkuchen End Credits, Birdbrain, Butcher Vanity,
  Ego Renegade Boy, Execution Clap, Hito Mania, Human, Ievan Polkka (y BF Mix), I'm Talking to You, Konton Boogie (y
  Sekai), Kyu-kurarin (y Sekai), Larping the Rooms, Laughing Fit, Looping the Rooms, Machine Love, Medicine, Mesmerizer,
  Miku, Monitoring (y Best Friend Remix), Override (y Sekai), **PoPiPo ★**, Rabbit Hole (y Metal), Retry Now, Rolling Girl,
  Rot for Clout, So Sorry, Split Dance, Spoken For, Static, Teto the 31st, Tetoris, Toxic Gossip Train, Weathergirl, World
  Is Mine, YARARARA (✔, la del pack de Teto), Young Girl A.
- **Pibby: Apocalypse** (20): Blessed by Swords (y V2), Brotherly Love, Child's Play, Come Along With Me (y la vieja),
  Corrupted Hero (Remix), Fallen Hero (V2), Forgotten World, Help Wahoo, Mindless (y V2), My Amazing World, **No Hero
  Remix**, Retcon, **Suffering Siblings** (y V3), Unnamed Steven, Woooaah, You'll Make the Change.
- **Hit Single** (10, por semana de `content/`): **Silly Billy** (Yourself), **Let There Be Light** (LTBL), The Power of
  Pig (Conan), Ursed (Isaac), Joyous y Trichael (Lord X), Fakebaby (NMI), So Retro (Retro), Darnell Wet Fart (Squidward),
  Tri-torial (Voltex).
- **Doki Doki Takeover: BAD ENDING** (4): **Markov** (y Markov Old), Stagnant, Home.
- **Atrocity Fan Sprites** (1, en `skeletons-vs-jellybean`): **Atrocity**. Sustituye a Skeletons vs JellyBean (Atrocity y Atrocity Showdown, ya fuera del juego).
- **Hatsune Miku: Project Funkin** (2): **Future Sound** ✔, **Fantasy Girl 01** ✔.
- **Evil B01-K1LL3R** (4): **Launch Sequence** ✔ (la única que pidió) y las tres de su semana.
- **Cirno's Funky Rappin'** (2): **Perfect Math** ✔ (la única que pidió) y Chirumiru.
- **FNF 2024 Copy-Paste** (una recopilación sin créditos; el mod de verdad de cada una, en `CREDITS.md`, y así van en Freeplay desde el 30/12/2026): **Night of Nights** ✔ (pack Miku), **Su Vecindad** ✔, **Blackened** ✔, **Daisuki** ✔ (`Zmemes`) y **Power Hour** ✔ (`Main`).
- **Indie Cross: Crossed Out** (2): **Crossed Out**, Choma.

## Pedidas el 17/12/2026

### De mods que ya están en la carpeta

| Canción | Mod | Dónde | Código publicado |
|---|---|---|---|
| Triple Trouble | Vs Sonic.EXE | `vs-sonic-exe/contents/STORY MODE/songs/triple-trouble` (también una recreación en `fnf-2024-copy-paste/mods/Xeno`) | No oficial |
| Paranoia | Mario's Madness V2 | `marios-madness-v2/assets/songs/paranoia` y `assets/data/songData/paranoia` | Sí (Mario-Madness) |
| Bonetravaganza | Friday Night Dustin' (Dustbelief, semana "The Rhapsody") | `friday-night-dustin/mods/dustin/songs/bonetravaganza` | A la vista |
| Historia principal de Dustin (Dusttale) | Friday Night Dustin' | `friday-night-dustin/mods/dustin/songs/` | A la vista |

Historia principal de Dustin, por semanas (`data/weeks/weeks/dusttale-*.xml`):
1. **The Murder**: Perseverance ✔, **Kinemorto**, Cornered ✔.
2. **Softlock**: **Heatwave**, **Avulsion**.
3. **Injustice**: Broken Reality ✔, **The Uprising**, **You Are**.

Faltan Kinemorto, Heatwave, Avulsion, The Uprising y You Are (más Bonetravaganza). El resto de Dustin, por si acaso:
semanas de los AU (Dustbelief: Haunted y Bonetravaganza; Dustfell: Overthrone; Dustshift: Redscreen; Dustswap:
Homie-cide y Thermal Shock ✔) y canciones sueltas (Bargain, Genocides, Inopia, Lorem Ipsum, Psychopath, Red Demon O,
Uncreate, Vindication, YOLO).

### Las que se descargaron después (ya en la carpeta)

| Canción | Mod | Carpeta | Nota |
|---|---|---|---|
| Suffering Siblings, No Hero Remix | Pibby: Apocalypse | `pibby-apocalypse` | Port en carpeta de Psych |
| Silly Billy, Let There Be Light | Hit Single | `hit-single` | "There Is No Light" era Let There Be Light |
| Markov | Doki Doki Takeover: BAD ENDING | `doki-doki-takeover-bad-ending` | Código en GitHub |
| Atrocity | Atrocity Fan Sprites (antes Skeletons vs JellyBean) | `skeletons-vs-jellybean` | Sustituida el 18/12/2026 por el mod nuevo, que añade sprites y animaciones a mitad de canción; Atrocity Showdown, fuera |
| Crossed Out | Indie Cross: Crossed Out | `indie-cross-crossed-out` | GameBanana 633697; charts dentro del exe (sacados leyéndolo: Crossed Out, 2.403 notas de 19 tipos, más su archivo de eventos, con 9 `setBumpRate`; Choma, `choma.json` con 2.335; su `bumprates.json` trae otro chart de 1.693 del que el fork solo usa los eventos). El motor es un fork del de **Indie Cross**: en el exe están `SansGameover`, `GameOverCuphead` y `CupBullet`. El código de Indie Cross sí es público, `brightfyregit/Indie-Cross-Public` (Apache 2.0); el de Crossed Out, no (búsqueda del 18/12/2026). Ports de terceros: uno a Psych, "Indie Cross Crossed Out PE" (con eventos de cambio de escenario y personaje rehechos por su autor), que no aparece publicado ni en GameBanana ni en GitHub (solo se sabe de él por el de NovaFlare); otro a NovaFlare (`DFJK117/fnf-mods-collection`, MIT), que junta los charts del exe, los eventos de ese port y los scripts de Indie Cross v15; y el de GameBanana 411640 (fox132014, 2022), que es de la versión vieja de 2022, recharteado y sin mecánicas. **Portadas** el 18/12/2026 desensamblando el exe (sin ejecutarlo): `tools/ports/crossed_out.py`, `CrossedOutStage` y `ChomaStage` (`SONG_PORTS.md`) |
| Theorizing V2 | ? | — | **Sin localizar** (una wiki la atribuye a Blantados) |

## Comprobación de los comprimidos (17/12/2026)

Los 18, antes de descomprimirlos:
- **Integridad** (`7z t`): los 18 bien; ninguno cortado ni con errores de CRC.
- **Windows Defender** (`MpCmdRun -Scan -ScanType 3 -File <comprimido> -DisableRemediation`, solo informa): ninguna amenaza
  en los 18.
- **Contenido**: ninguno cifrado; ninguna ruta absoluta ni con `..`; ningún archivo con doble extensión (`.png.exe`);
  ningún script de Windows (`.bat`, `.ps1`, `.vbs`, `.lnk`...). Las DLL son las de siempre (`lime.ndll`, `libvlc` y sus
  plugins); los `.jar` son plugins de VLC (libbluray). Hex V3 trae `generate_looks.py`, una herramienta del autor: no se
  ejecuta.
- Los `.exe` de los mods (DokiTakeover, Entity, QT, PsychEngine, Hit Single, Crossed Out) no se ejecutan: de ellos solo
  se leen assets y, si hace falta, cadenas del binario.

## Siguiente paso

Orden planificado el 17/12/2026 en `PLAN_CUARTA_TANDA.md` (fases, dificultad, memoria y decisiones suyas). Se empieza
cuando él lo diga.
