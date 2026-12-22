# Catálogo de canciones portadas

> Estado: las 159 jugables en Freeplay; 16 completamente listas, 18 arregladas que falta jugar y 125 sin revisar (`docs/CANCIONES.md`) · Última revisión: 20/12/2026
> Registro (estado de revisión, duración, dificultad, mecánicas, secretos y mundo; hoy ninguna en el mapa): `docs/CANCIONES.md`
> Detalle por canción (decisiones, trampas, pruebas): `docs/SONG_PORTS.md` · Créditos: `docs/CREDITS.md`

Canciones de otros mods traídas **de forma nativa**: los archivos van en `assets/` (nunca en `mods/`), la lógica en
clases Haxe de escenario y se compila todo. Cada una tiene su script de importación en `tools/ports/`.

## Canciones

| Canción | Semana | Mod de origen (carpeta) | Escenario (clase) | Script |
|---|---|---|---|---|
| YARARARA | `world1` | `teto1/mods/YARARARA` | scripts Lua/HScript en `data/yararara/` | `yararara.py` |
| Last Course | `world1` | `mamami` (Mario's Madness V2) | `TurmoilSweep` (base `MarioStage`) | `mario_madness.py` |
| Bad Day | `world1` | `mamami` | `SuperBad` (base `MarioStage`) | `mario_madness.py` |
| Chaos | `world1` | `sanic` FLEETWAY | `FleetwayStage` (base `SonicStage`) | `sonic_exe.py` |
| Endless US | `world1` | `sanic` MAJIN | `MajinStage` (base `SonicStage`) | `sonic_exe.py` |
| World of Chaos | `world1` | `clubpe` (Codename) | `ClubStage` | `world_of_chaos.py` |
| Endless JP | `fp_sonic_exe` | `sanic` MAJIN | `MazinStage` | `sonic_exe.py --only=endless-jp` |
| Found You | `fp_sonic_exe` | `sanic` NORMALCD | `NCDStage` | `sonic_exe.py` |
| Prey | `fp_sonic_exe` | `sanic` STARVED | `PreyStage` | `prey.py` |
| You Can't Run | `fp_sonic_exe` | `sanic` STORY MODE | `YouCantRunStage` (base `SonicStage`) | `sonic_exe_extras.py` |
| Fight or Flight | `fp_sonic_exe` | `sanic` STARVED | `FightOrFlightStage` (base `SonicStage`) | `sonic_exe_extras.py` |
| Triple Trouble | `fp_sonic_exe` | `vs-sonic-exe` STORY MODE | `TripleTroubleStage` (base `SonicStage`) | `sonic_exe_extras.py --only=triple-trouble` |
| Fatality | `fp_sonic_exe` | `sanic` FATAL | `FatalityStage` (base `SonicStage`) | `sonic_exe_extras.py` |
| Godspeed | `fp_sonic_exe` | `sanic` EXE | `GodspeedStage` (`god`, base `SonicStage`) | `sonic_exe_extras.py` |
| Vanilla Milk | `fp_sonic_exe` | `sanic` SUNKY | `VanillaMilkStage` (`sunky`, base `SunkyStage`) | `sonic_exe_extras.py` |
| Chocolate Milk | `fp_sonic_exe` | `sanic` SUNKY | `ChocolateMilkStage` (`sunkeh`, base `SunkyStage`) | `sonic_exe_extras.py` |
| Golden Land | `fp_mario_madness` | `mamami` | `LandStage` | `mario_madness.py` |
| No Party | `fp_mario_madness` | `mamami` | `PiracyStage` | `mario_madness.py` |
| Dictator | `fp_mario_madness` | `mamami` | `SecretStage` (base `MarioStage`) | `mario_madness.py --only=dictator` |
| Demise | `fp_mario_madness` | `mamami` | `DemiseStage` (base `MarioStage`) | `mario_madness.py --only=demise` |
| Paranoia | `fp_mario_madness` | `marios-madness-v2` | `ParanoiaStage` (base `MarioStage`) | `mario_madness.py --only=paranoia` |
| Mario Sing and Game Rythm 9 | `fp_mario_madness` | `marios-madness-v2` | `SomariStage` (`somari`, base `MarioStage`) | `mario_madness_extra.py` |
| Abandoned | `fp_mario_madness` | `marios-madness-v2` | `WetWorldStage` (`wetworld`, base `MarioStage`) | `mario_madness_extra.py` |
| Unbeatable | `fp_mario_madness` | `marios-madness-v2` | `NesBeatStage` (`nesbeat`, base `NesBeatBase`, sobre `MarioStage`) | `mario_madness_extra.py` |
| Hakurei II | `fp_hakurei` | `hakurei` (Codename) | `HakureiStage` (base `CodenameStage`) | `hakurei.py` |
| Ultra Field | `fp_gorefield` | `field` (Gorefield) | `UltraFieldStage` (base `GorefieldStage`) | `gorefield.py` |
| Mondaylovania | `fp_gorefield` | `field` | `MondaylovaniaStage` (base `GorefieldStage`) | `gorefield.py` |
| Cataclysm | `fp_gorefield` | `field` | `CataclysmStage` | `gorefield.py` |
| Cat Patella | `fp_gorefield` | `field` | `CatPatellaStage` (base `GorefieldStage`) | `gorefield.py --only=cat-patella` |
| Thermal Shock | `fp_dustin` | `dustin` (Codename) | `ThermalShockStage` (base `DustinStage`) | `dustin.py` |
| Cornered | `fp_dustin` | `dustin` | `CorneredStage` (base `DustinStage`) | `dustin.py` |
| Perseverance | `fp_dustin` | `dustin` | `PerseveranceStage` (base `DustinStage`) | `dustin.py` |
| Broken Reality | `fp_dustin` | `dustin` | `BrokenRealityStage` (base `DustinStage`) | `dustin.py` |
| Bonetravaganza | `fp_dustin` | `dustin` | `BonetravaganzaStage` (base `DustinStage`) | `dustin.py` |
| Kinemorto | `fp_dustin` | `dustin` | `KinemortoStage` (base `DustinStage`) | `dustin.py` |
| Avulsion | `fp_dustin` | `dustin` | `AvulsionStage` (base `DustinStage`) | `dustin.py` |
| You Are | `fp_dustin` | `dustin` | `YouAreStage` (base `DustinStage`) | `dustin.py` |
| The Uprising | `fp_dustin` | `dustin` | `UprisingStage` (base `DustinStage`) | `dustin.py` |
| Heatwave | `fp_dustin` | `hotland` | `HeatwaveStage` (base `DustinStage`) | `dustin.py` |
| Lore | `fp_ourple` | `ourple` (Vs Ourple Guy) | `ourple-lore` (`OurpleStage` + Lua del mod) | `ourple.py` |
| Midnight | `fp_ourple` | `ourple` | `ourple-jrs` (`OurpleStage` + Lua del mod) | `ourple.py` |
| Dismantle | `fp_ourple` | `ourple` | `ourple-dismantle` (`OurpleStage` + Lua del mod) | `ourple.py` |
| Terminated | `fp_ourple` | `ourple` | `ourple-terminated` (`OurpleStage` + Lua del mod) | `ourple.py` |
| Bite | `fp_ourple` | `ourple` | `ourple-bite` (`OurpleStage` + Lua del mod) | `ourple.py` |
| Powerscaling | `fp_bikini_horrors` | `sponge` (Bikini Horrors, Codename) | `PowerscalingStage` (base `BikiniStage`) | `bikini_horrors.py` |
| Paracetamol | `fp_bikini_horrors` | `sponge` | `ParacetamolStage` (base `BikiniStage`) | `bikini_horrors.py` |
| Rempalago | `fp_bikini_horrors` | `sponge` | `RempalagoStage` (base `BikiniStage`; 6 teclas) | `bikini_horrors.py` |
| Trick or Trouble | `fp_bikini_horrors` | `sponge` | `TrickOrTroubleStage` (base `BikiniStage`) | `bikini_horrors.py` |
| SteamUnlocked | `fp_bikini_horrors` | `sponge` | `SteamUnlockedStage` (base `BikiniStage`) | `bikini_horrors.py` |
| Barnacles | `fp_bikini_horrors` | `sponge` | `BarnaclesStage` (`bikini-gacha`, base `BikiniStage`) | `bikini_horrors.py` |
| Miles de Likes | `fp_bikini_horrors` | `sponge` | `MilesDeLikesStage` (`bikini-bite`, base `BikiniStage`) | `bikini_horrors.py` |
| Pop-a-Corn | `fp_bikini_horrors` | `sponge` | `PopACornStage` (`bikini-circus`, base `BikiniStage`) | `bikini_horrors.py` |
| Sorry Missclick | `fp_bikini_horrors` | `sponge` | `SorryMissclickStage` (`bikini-missclick`, base `BikiniStage`) | `bikini_horrors.py` |
| Flintstone | `fp_bikini_horrors` | `sponge` | `FlintstoneStage` (`bikini-flintstone`, base `BikiniStage`) | `bikini_horrors.py` |
| Vocaloid Pack (43 canciones de vídeo: Bad Apple, Mesmerizer, Rabbit Hole Metal, las Sekai...) | `fp_vocaloid` | `vocaloid-pack` (Psych 1.0.4) | `VocaloidVideoStage` (`vocaloid-video`; Butcher Vanity con `ButcherVanityStage` y Bird Brain con `BirdBrainStage`, elegidas por nombre en `PlayState`) | `vocaloid.py` |
| OEEA | `fp_oeea` | `vs-oeea-cat` (Psych, `mods/My-Mod`) | `OeeaStage` | `oeea.py` |
| Ghost Train | `fp_ghost_train` | `ghost-train` (V-Slice 0.8.6) | `GhostTrainStage` | `ghost_train.py` |
| Atrocity | `fp_skeletons` | `skeletons-vs-jellybean` ("Atrocity Fan Sprites", carpeta de mod de Psych 0.5.2+) | `AtrocityStage` (`atrocity`) | `skeletons.py` |
| Space Girl, Mortal Dash, Red Terror | `fp_funky_murder_night` | `funky-murder-night` (Codename 1.0.1) | `FunkyMurderStage` (base `CodenameStage`; `fmn-murder-drones`, `fmn-vground`; Space Girl y Mortal Dash con `SpaceGirlStage` y `MortalDashStage`, sobre `DroneFxStage`) y `RedTerrorStage` (`fmn-doll-house`) | `funky_murder_night.py` |
| Lo-Fight, Overhead, Ballistic, Lo-Fight Erect, Overhead Erect | `fp_whitty` | `whitty-x-pansion` (V-Slice 0.8) | `WhittyStage` (base `VSliceStage`; `whitty-alley`, `whitty-alley-ballistic`, `whitty-alley-erect`) | `whitty.py` (con `vslice.py`) |
| Vamp, Violent, Vivacious | `fp_vamp` | `vs-vamp` (V-Slice 0.8) | `VampStage` (base `VSliceStage`; `vamp-castle`, `vamp-castle-evil`) | `vamp.py` (con `vslice.py`) |
| Glitcher, Glitcher 2026 Ver. | `fp_hex` | `hex-v3` (V-Slice, API 0.9.0) | `HexStage` (base `VSliceStage`; `hex-glitcher`, `hex-glitcher-2026` con `Glitcher2026Stage`; HUD en `objects/HexHUD.hx`) | `hex.py` (con `vslice.py` y `atlas_tools.py`) |
| Casanova, Parish, Worship, Zavodila, Gospel | `fp_mfm` | `mid-fight-masses` (V-Slice, API 0.6.3) | `MFMStage` (base `VSliceStage`; `mfm-void`, `mfm-church`, `mfm-church-rainy`, `mfm-church-stormy`, `mfm-church-death`) | `mid_fight_masses.py` (con `vslice.py` y `atlas_tools.py`) |
| Promenade, Shotgun Shell, Parasite, Godrays | `fp_entity` | `entity-demo` (Psych 0.4.2, lógica en el exe) | `EntityStage` (`entity-hall`, `entity-market`, `entity-void`, `entity-city`) | `entity.py` (con `atlas_tools.py` y `texture_fit.py`) |
| Akage Reimagined | `fp_akage` | `akage-reimagined` (V-Slice 0.8) | `AkageStage` (base `VSliceStage`; `akage-blanco`) | `akage.py` (con `vslice.py`, `atlas_tools.py` y `texture_fit.py`) |
| Lunadial, Flowering Night, Night of Nights, Scarlet | `fp_touhou_funkin` | `touhou-funkin` (Psych 0.5.2h, `mods/flowering`; Sakuya, de `fnf-2024-copy-paste`) | `TouhouStage` (`touhou-mansion`) | `touhou_funkin.py` (con `copy_paste.write_sakuya`) |
| Ursed | `fp_hit_single` | `hit-single` (motor propio, `content/ISAAC`) | `UrsedStage` (`hit-single-isaac`) | `hit_single.py` |
| Let There Be Light | `fp_hit_single` | `hit-single` (motor propio, `content/LTBL`) | `LetThereBeLightStage` (`hit-single-ltbl`) | `hit_single.py` (`write_ltbl`) |
| Silly Billy | `fp_hit_single` | `hit-single` (motor propio, `content/YOURSELF`) | `SillyBillyStage` (`hit-single-billy`) | `hit_single.py` (`write_silly_billy`) |
| Termination | `fp_qt` | `qt-psyched-up` (Psych 0.5, lógica en el exe; código público) | `TerminationStage` (`qt-street-termination`) | `qt.py` (con `atlas_tools.py` y `texture_fit.py`) |
| Crossed Out, Crossed Out Nightmare, Choma | `fp_crossed_out` | `indie-cross-crossed-out` (fork del motor de Indie Cross, todo en el exe; sin código publicado) | `CrossedOutStage` (`crossed-out`), `CrossedOutNightmareStage` (`crossed-out-nightmare`), `ChomaStage` (`choma`) | `crossed_out.py` |
| Laughing Fit, Ievan Polkka BF Mix | `fp_vocaloid` | `vocaloid-pack` (escenario y personajes, de `hatsune-miku-project-funkin`) | `VocaloidMikuStage` (`vocaloid-miku`, base `ConcertStage`) | `vocaloid.py` (después de `project_funkin.py`) |
| Future Sound, Fantasy Girl 01 | `fp_project_funkin` | `hatsune-miku-project-funkin` (Psych 0.7.2) | `FutureSoundStage` (`pf-concert2`), `FantasyGirlStage` (`pf-concert`, base `ConcertStage`); las dos sobre `ProjectFunkinStage` | `project_funkin.py` |
| Launch Sequence | `fp_evil_bk` | `evil-b01-k1ll3r` (FPS Plus 1.9) | `LaunchSequenceStage` (`bk-garage`; paredes con `objects/PerspectiveSkewSprite.hx`) | `evil_bk.py` (con `vslice.py`) |
| Night of Nights (Classic) | `fp_copy_paste` | `fnf-2024-copy-paste` (Psych 0.7.2h, `mods/Miku`) | `Wiik4Stage` (`wiik4`, base `CopyPasteStage`) | `copy_paste.py` (después de `project_funkin.py`: usa su BF) |
| Su Vecindad, Blackened, Daisuki, Power Hour | `fp_copy_paste` | `fnf-2024-copy-paste` (`mods/Zmemes`; Power Hour, `mods/Main`) | `VecindadStage` (`cp-vecindad`), `TrialgroundsStage` (`cp-trialgrounds`), `SakuraStage` (`cp-sakura`), `BedroomPowerStage` (`cp-bedroom`); base `CopyPasteStage` | `copy_paste_songs.py` |
| Perfect Math | `fp_cirno_funky` | `cirno-funky` (Psych 0.6.2, la lógica en el exe) | `PerfectMathStage` (`pmath`) | `cirno_funky.py` |
| High School Conflict, Your Reality, Poems n' Thorns, Your Demise, Beathoven, It's Complicated, Crucify, Glitcher, Epiphany (y Lyrics) | `fp_ddto` | `doki-doki-takeover-plus` (motor propio, Kade) | `DDTOStage` (`ddto-school`, `ddto-school-evil`, `ddto-festival`, `ddto-glitcher`, `ddto-epiphany`) | `ddto.py` |

Además: `tutorial` (semana `tutorial`) y `tutorial1..5` (semana `test_levels`, niveles de prueba de 3 s). Las clases
están en `source/states/stages/` y se registran en el `switch (curStage)` de `PlayState`.

## Mecánicas propias (resumen)

- Esquivar con ESPACIO (acción `dodge`): lenguas de Last Course, láser de Chaos, bomba de Hakurei, Blaster de
  Perseverance, salto de Prey; en Avulsion (191,7-202,4 s) cada pulsación sube la vida mientras baja sola.
- Notas especiales: veneno de Bad Day (`Bad Poison`), esmeraldas de Chaos (salida secreta del mapa), Blue/Orange de
  Mondaylovania y de Ultra Field (en Ultra Field quitan el doble: `specialDamageMult` de `GorefieldStage`, revisión del
  16/12/2026), danmaku/power de Hakurei, ataques de Broken Reality.
- Kinemorto: notas STOLEN (siempre "bad"), huesos que tapan las flechas y flechas que saltan y ondulan (alma azul).
- Heatwave: batalla de Undertale (mover el alma con las flechas; el alma amarilla dispara con Z): tutorial al empezar y
  ataque a los 229-254 s con muros de huesos, bombas y Gaster Blasters. Ghost tapping forzado mientras está la caja; con el
  bot no quita vida; cartas: azul anula, roja reduce, café salva.
- Cat Patella (`CatPatellaStage`, 21/12/2026): **karma** de Undertale. Un fallo no quita vida de golpe: suma karma
  (`PlayState.addKarma`, el 8 % de la barra: 1,6 × lo que quitaría) que se ve **morado** en el borde de la vida del jugador
  (`GorefieldHUD.showKarma`, con el rótulo «KR») y se cobra a 1 % de la barra por segundo; **8 notas seguidas** lo borran
  entero (`graze`). El karma nunca pasa de la vida que queda. La misión `karma` pide que alguna vez cubra el 70 % **de la
  vida que queda** (`PlayState.karmaPeak`, el mayor cociente karma / vida; respuesta P5). **Fase del alma** (`objects/SoulPhase`): en los
  huecos de más de 6,5 s sin notas del jugador pasado el segundo 80 (la parte de Sans: unos 21 s hacia el 83 s y 7 s hacia el
  112 s) sale una caja de Undertale en el centro (en `camOther`, que no se apaga con el HUD) con el alma roja, que se mueve con
  las cuatro flechas (210 px/s) entre huesos que cruzan con un hueco de 82 px (un patrón cada dos pulsos, seis formas, el último
  segundo y medio sin ninguno). Un golpe (zona de 8x8) da 0,12 de karma, deja 0,7 s de invulnerabilidad y cuenta en
  `attackHits` (misión `nohit`: ni un fallo ni un golpe). La carta roja los anula (`CardLife.poison`); con el bot el alma no se
  mueve y los golpes no dan nada. Se fuerza el ghost tapping mientras la caja está (como Heatwave) y se restaura al acabar,
  al pausar y al salir.
- Mortal Dash (`FunkyMurderStage`, `fmn.json` → `noHeal`, 21/12/2026): sin curación. La barra empieza llena y las notas (ni las
  largas) no curan (`healthGain` = 0); con la carta naranja los fallos quitan la mitad (`noHealing`). Los objetos que curan siguen
  valiendo. La misión `health` (acabar con más del 50 %) se hizo pensando en esto.
- **Efectos del bloque 5 (22/12/2026)** (`PLAN_CORRECCIONES_W1_W3.md`, puntos 10, 12, 14 y 16; no son de los mods). Los cuatro tienen **flechas con
  modchart** (`backend/ArrowMods.hx`: tabla de `set` / `ease` / `pulse` por paso, al estilo del `modManager` de Mew4Mew) y cámara por pasos. Con la **carta morada
  o el bloque morado las flechas no se mueven** (`ArrowMods.strength` = 0); nunca tapan las notas (espiral de 1,0 como mucho, ola de 52 px, tope de 330 px).
  - **Glitcher 2026 Ver.** (`Glitcher2026Stage`, sobre `HexStage`; 175 BPM, paso = 85,7 ms): tabla `PARTS` (golpe de zoom, inclinación que cambia de lado cada pulso,
    balanceo, respiración, cromática y cortes de imagen) con cortes en 0, 64, 320, 576, 832, 1024, 1088, 1344, 1408, 1536 y 1760. Flechas: onda y balanceo en las frases de
    BF, golpes de lado en 320-576, **espiral que gira** en los dos tramos de cable (576-832 y 1088-1344: segundos 49-71 y 93-115), **cambio de sitio con Hex** en el clima
    (1020-1090) y giros de las receptoras. Destello blanco (solo con «flashing» encendido), sacudida, corte y golpe de zoom en el 1024 y el 1408; bajada final en 1700-1740.
  - **Mortal Dash** (`MortalDashStage`, sobre `DroneFxStage`; 115 BPM, 130 ms): seis partes (`PARTS`), viñeta naranja que late con el bombo y un «escáner de dron» (barra
    de luz que baja por la pantalla cada dos compases). Los golpes de cámara del chart (505, 1273 y los zooms secos del 1608-1712) llevan su corte y su pulso de viñeta.
    Flechas: onda y vaivén en la parte A, suspense con las filas abiertas en 496-522, espiral que gira en la B y la C, balanceo de lado en 768-896, **cambio de sitio en
    los dos duetos** (890-1026 y 1466-1540) y espiral fuerte al final.
  - **Space Girl** (`SpaceGirlStage`, sobre `DroneFxStage`; 240 BPM, 62,5 ms): doce partes; calma larga en 768-1344 (balanceo en órbita), subida en 1344, partes fuertes
    en 1512-1800 y 1832-2368, momento limpio en blanco y negro en **2368-2408 (todo quieto)**, calma de salida y final desde 2896. Viñeta azul y **rayas de «velocidad de
    la luz»** que salen del centro (28 sprites; ninguna con la calidad baja). Flechas: onda y vaivén en el verso, espiral en las dos partes fuertes y en el final, cambio de
    sitio con Uzi en el dueto del 1530-1606 y giros cada cuatro compases.
  - **Bird Brain** (`BirdBrainStage`, subclase solo de esta canción de `VocaloidVideoStage`, elegida por nombre en `PlayState`; 160 BPM, 93,75 ms): **ojos de Trick or Trouble**
    (`objects/TotEye`, compartido con `TrickOrTroubleStage`) pegados a los lados de la pantalla que se abren en 448, 640, 896, 1152, 1504 (cierran), 1680, 1960 (cierran),
    2096 y 2704 (cierran); **pájaros de SMW** (`birdbrain/birds`, 40 en total, 30 por detrás de las notas y 10 por delante) en bandadas que cruzan; y las **flechas que bailan como
    en Sorry Missclick** (`hop`: cuatro saltos, uno por pulso) al final de cada cuatro compases del estribillo y más seguidos en las caídas (448, 1680, 2096, 2352).
    **Hueco sin notas** (pasos 1880-2348, segundos 176-220; es el único hueco largo del chart: el audio dura 255,7 s y el vídeo 255,6 s, así que no hay un «último minuto»
    sin notas): bailan las receptoras (saltos, giros, ondas y aperturas, según la energía de la música) y la cámara se mueve (zoom en cada pulso, inclinación de ±2,8° del
    vídeo y ±5,5° del HUD, con un zoom de +0,1 que tapa las esquinas). **Carta verde o bloque verde** (`play.distractionsHidden()`): sin ojos, pájaros ni baile durante las notas;
    en el hueco las receptoras y la cámara siguen, porque no hay notas que estorben.
- Butcher Vanity (`ButcherVanityStage`, subclase de `VocaloidVideoStage`, 21/12/2026): las flechas del jugador **se van al centro
  de la pantalla**: el pack ya las pone en el centro en horizontal (midscroll), así que el desplazamiento es vertical, desde su
  borde (arriba, o abajo con downscroll) hacia el centro, entre el segundo 20 y el 85 % de la canción, hasta el 62 % del camino.
  Las notas siguen a su flecha. Con la carta morada o el bloque morado no se mueven (como Sorry Missclick). Objeto único
  **Butcher's Knife** (`items.md`): cada 10 fallos la vida sube hasta la mitad.
- Avulsion (21/12/2026): en el final de ESPACIO (paso 2108 en adelante) la cámara enfoca a BF, no el punto de Papyrus, y el
  destello rojo del 2108 entra al 45 % y dura 0,3 s (antes un fotograma entero en rojo); Papyrus sale centrado en la cara de la
  máquina (`dtEyes`) y la cámara que le enfoca va a ese centro.
- Llave escondida en Bad Day (`SuperBad.spawnKey`, `world1_key`).
- No Party: dibujo con el ratón (`DSWriting`), vista vertical con bandas.
- Dictator: balas Bill (pares de notas en carriles vecinos: si se escapa alguna, muerte en el acto; la carta café salva
  una vez y en modo práctica quita 1 de vida como el mod).
- Demise: vídeo de entrada del mod (`demise_cutscene`, la primera vez; se salta manteniendo ESPACIO); sin mecánicas de
  notas; flechas del jugador a la izquierda (sin middlescroll) y la barra de tiempo marca 20 s menos hasta el final de la
  cinemática.
- Terminated: mientras canta GF las flechas del jugador y las del rival cambian de lado (revisión del 16/12/2026; no con
  la carta morada ni con middlescroll).
- Rempalago: 6 teclas desde la mitad (controles `note6k_*`, ver `docs/specs/engine-changes.md`).
- Trick or Trouble: esquivar con `dodge` (ESPACIO) en el semáforo, desde un poco antes del verde y durante 0,75 s (−1,4 si
  no), y notas trampa GhostNote/HorrorNote. La primera vez de cada cosa sale un aviso en inglés (revisión del 16/12/2026).
- SteamUnlocked: batalla en la que Isaac se mueve con las acciones de nota y esquiva filas y columnas (−0,5 por golpe; las
  cartas valen en los corazones con `CardLife`).
- Barnacles: sin mecánicas de juego; vídeo de entrada de 24,5 s y, en el paso 3820, uno de 14 vídeos al azar que acaba la
  canción (se salta manteniendo ESPACIO, `BarnaclesStage.endCutscene`).
- Miles de Likes y Pop-a-Corn: sin mecánicas (sustos a pantalla completa en la primera; sin barra de vida a la vista, pero la
  vida cuenta igual).
- Sorry Missclick: las flechas botan desde el paso 1406 y las del jugador pasan al centro en los 1766-1774 (con la carta
  morada, quietas en su sitio); 8 notas del rival son invisibles.
- Flintstone: el barro tapa media pantalla tres veces, unos 9 s cada una (`createMud`); pitido con menos
  de media vida; en el paso 4520, vídeo final que se salta manteniendo ESPACIO.
- You Can't Run: Phantom Note (no tocarla: si se toca quita 0,3 de golpe y luego vida durante 10 s) y parte pixel con su
  HUD. Sus vídeos (YRC al empezar, Triple Trouble al acabar) se saltan manteniendo ESPACIO.
- Triple Trouble: anillos (quinta flecha con ESPACIO; perdonan fallos), Static Note, Phantom Note con anillos, flechas que
  cambian de lado y barra al revés con Knuckles y Eggman; fondos cargados por fase en otro hilo.
- Fight or Flight: barra de miedo (sube con las notas del rival y los fallos, baja al acertar; mientras hay miedo se pierde vida).
- Fatality: ventanas de error que se cierran con el ratón (15 abiertas 2 s = muerte) y la ventana del juego que se mueve.
- Godspeed: la vida empieza llena y no se cura; baja con los fallos (x0,7) y un poco sola. En las frases en rojo juega el bot un momento.
- Vanilla Milk y Chocolate Milk: sin mecánicas; se juegan en 4:3 (`SunkyStage`).
- HUD del pack Vocaloid (las 43): midscroll siempre, flechas y chispazos M1KU y barra de vida sin iconos de Hatsune Miku:
  Project Funkin, con dos colores propios en cada canción (`data/<canción>/vocaloid.json`). **La puntuación, los fallos y la nota se ven en
  todas** (21/12/2026, lo pidió él; antes se ocultaban como en el Lua del mod): `VocaloidHUD` pone `scoreTxt` justo debajo del borde de la barra.
- Vídeos a la par de la música (`objects/SyncedVideo.hx`): las 43 de Vocaloid (detrás de todo, con el zoom de la cámara),
  OEEA y Ghost Train (encima de todo). Se pueden pausar; al acabar se quedan en su último fotograma. Se abren sin sonido
  (`:no-audio`, 21/12/2026): la música es la del Inst, y el audio de hxvlc 2.0.1, en el hilo de VLC, cerraba el juego a veces.
- OEEA: eventos del mod en Haxe (StrumControl, DadStrumTransform, StrumBounce: flechas que rebotan por la pantalla).
- Ghost Train: notas de Miku y Teto, golpe de cámara de V-Slice (SetCameraBop) y modchart del HUD (ControlHUD: salto,
  zoom, vaivén; ArrowsControl: transparencia y temblor de las flechas).
- Atrocity (Atrocity Fan Sprites): animaciones a mitad de canción con `Play Animation` y `Change Character` de Psych, evento
  propio `defaultCamZoom`, esqueletos de fondo que se transforman y velocidad de cámara y HUD por pasos (`AtrocityStage`).
- Funky Murder Night: barras de cine, blanco y negro, Middle Focus, zoom de entrada, golpes de cámara por compás y notas
  largas que congelan al personaje y su flecha (scripts del mod en `FunkyMurderStage`).
- V.S. Whitty: flechas que aparecen (Overhead), bomba con mecha, pánico, oscuridad y explosión (Ballistic), luces, coche y
  filtro de color del callejón Erect, CameraPanel (segunda cámara de media pantalla) y notas `opponentMiss` (Overhead Erect).
- VS VAMP: notas de espacio (ESPACIO) en medio de las flechas en Violent y Vivacious, con sangre en el HUD y vida que
  baja tras tres fallos seguidos; murciélagos, filtros de color, frases de Vamp en el game over y muerte "combust".
- Hex V3 (Glitcher y su 2026 Ver.): Hex y BF de cable en dos tramos (fondo de cable y destello rojo), borde de luz en BF
  y GF, HUD de Hex (franjas, barra, puntuación de Kade y tiempo) y game over de pantalla azul con "Retry" y "Quit".
- Mid-Fight Masses: lluvia, niebla y pétalos en la iglesia (Worship, Zavodila; pétalos también en Parish), borde rojo
  y Sarvente demonio que quita vida con cada nota (Gospel), la cámara que tiembla con Ruv (Zavodila) y la estela y el
  "EYP" del principio de Selever (Casanova).
- Entity: Parasite lleva de fondo un vídeo en bucle y una roca que flota; Godrays, a AGOTI y Aldryx bailando detrás de la
  limusina. **Cubrir** (21/12/2026, W2; `EntityStage` + `objects/StrumFog`): en **Promenade** y **Godrays** una niebla oscura
  tapa a ratos las flechas del jugador y las notas que llegan (ciclos de 12 s desde el segundo 20: entra en 0,8 s, ~3,5 s al
  máximo y se va en 1 s; nunca pasa del 86 % de opacidad, así que se adivinan las notas). Con la carta o el bloque verde no sale
  (`play.distractionsHidden()`). Shotgun Shell y Parasite no la llevan.
- Akage Reimagined: "Hurt Player" (golpes de vida a tiempo fijo que no matan) y un tramo en que la vida no sube; barra de
  vida propia con iconos animados, sin flechas del rival ni ratings, 28 personajes que cambian (Mikus de un solo baile),
  estela del rival, rótulos y caras a pantalla completa, notas de Teto que pasan a las de Miku y vuelven, y game over
  del BF pera sobre blanco.
- Touhou Funkin': middlescroll solo durante la canción (sin tocar las opciones guardadas), notas Knife, Red, Clock y Flandre,
  evento Invert (personajes en ADD y BF congelado), cámara que se asoma hacia la flecha y sus textos de abajo.
- Ursed: vida en 3 corazones (cada fallo quita medio, 1 s de invulnerabilidad; al sexto, muerte con animación), HUD de
  papel, cámara que asoma según la animación, eventos "Hit Single Bop" y "Hit Single Cut", game over con el diario encima.
- Let There Be Light: 39 rayos que se esquivan con ESPACIO (`RayAttacks`, nuestros); lados cambiados y barra dada la vuelta; a mitad, una escena de vídeo de 50 s con las flechas del
  jugador encima, en el centro; fase 2 en el desguace (middlescroll, solo la puntuación); parpadeo blanco al fallar y
  game over con la muerte de su fase y tres vídeos.
- Silly Billy: las flechas del rival dentro del espejo, en la cámara del juego, con el modchart de su motor (Nightmare
  Vision: perspectiva, `flip`, `boost`, `sudden`); el rival quita vida al cantar (no baja de 0,1) y "hurt" (−0,05);
  vídeo al empezar y otro al final con las flechas de BF encima, en el centro; letra animada, espejo que se rompe, filtro
  azul y barra de vida propia con los iconos de 5 caras.
- Termination: sierras de KB con aviso que se esquivan con la tecla de esquivar (las que dan quitan vida, aturden y suben
  un suelo de la vida que acorta la barra; la cuarta mata), flechas que hacen daño, KB que quita vida al cantar, pinzas
  que mueven las flechas (no con la carta morada), HUD que tiembla y game over con el motivo de la muerte.
- Laughing Fit e Ievan Polkka BF Mix: Miku de Project Funkin en el escenario base con el HUD del pack (`VocaloidHUD`).
- Doki Doki Takeover Plus: cámara del mod (puntos por personaje, `centeredcamera`, `milfZoom`), vida por calificación, notas
  markov (tocarlas mata), cambios del colegio maldito por paso, HUD (`DDTOHUD`: barra, puntuación con Breaks y letras de
  Wife3, iconos de tres caras, rótulo, barra de tiempo) y pausa propia (`DDTOPauseSubState`). Festival: Dokis del fondo,
  tinte oscuro, bloom del mod (`DDTOBloomShader`) y rótulo en su paso; Glitcher pasa al colegio pixel y vuelve (fondo,
  personajes, flechas, calificaciones y fuentes) con el pixelado del mod (`DDTOPixelShader`). Epiphany: segunda cámara
  encima de la del juego, eventos por pulso, letra (Lyrics) y game over propio (`EpiphanyGameOver`) con el susto del 5 %.
- Markov (Doki Doki Takeover BAD ENDING, `BadEndingStage`): cambios de fondo (armario, sala del vacío, poema), visibilidad
  de personajes y flechas, oscuridad, pantalla negra, viñeta, zoom, ojos de Markov y la estática del mod en los glitches.
- Suffering Siblings (Pibby: Apocalypse, `PibbyStage`): Jake canta a dúo, espadas (tres fallos matan; cinco balas perdonan una),
  el rival quita vida, flechas del rival con glitch, barra de iconos del mod, cuenta atrás propia, cámara que se ladea y se
  asoma, sombreadores de cámara (solo cuando se notan) y sus eventos "Pibby Ansfoxy" y "Pibby Cinema".
- No Hero Remix (`PibbyNoHeroStage`, subclase de `PibbyStage`): escena del principio, fondo blanco con siluetas, franjas en
  el HUD que bajan las flechas y en su propia cámara, barra de vida animada tintada con el color de BF, espadas (fallar
  mata), notas Glitch (tocarlas quita 0,7) y la cámara que se desplaza hacia la flecha.
- Suffering Siblings V3 (`PibbyV3Stage`, subclase de `PibbyStage`): laboratorio `lab5` con la luz que parpadea y se
  balancea, encuadres fijos y cortes rápidos de cámara, 19 recuerdos, partes a oscuras con focos, la letra ("chat"),
  destellos de color y el correo del principio.
- Crossed Out (`CrossedOutStage`): ocho actos por pasos; balas, hadoken y huesos que se esquivan con `dodge` (ESPACIO), la carta del parry dispara a Cuphead con `attack` (Mayús), notas azules y Sin (no tocarlas), naranjas, Ink (manchan: cinco seguidas matan) y recortes de Bendy; HUD del mod por acto (barra de Sans con KR).
- Crossed Out Nightmare (`CrossedOutNightmareStage`, subclase de `CrossedOutStage`): láseres, Cuphead pesadilla con DeathBlast y bumerán, huesos azules y naranjas (`dodge`), el alma de Undertale (se mueve con las flechas; Gaster Blasters y huesos; en la guitarra las notas las toca el bot) y Bendy pesadilla, que salta (`dodge` para correr al otro lado mientras el icono RUN está encendido).
- Choma (`ChomaStage`): las cuatro cajas en su propia cámara (`camChoma`), quién canta según el tipo de nota, BF con guitarra y los cambios a pesadilla; sin barra de vida, como el mod.
- Mario Sing and Game Rythm 9 (`SomariStage`): la vida son los anillos (notas Ring Note); un fallo quita la mitad, o todos con 5
  o menos, y sin anillos mata. Pantalla 4:3 de NES, sin barra de vida.
- Abandoned (`WetWorldStage`): el agua sube en cinco tramos y quita vida; cada Water Note la baja.
- Unbeatable (`NesBeatStage`): de 142,7 a 173,6 s fallar mata; los golpes de cada nivel quitan vida. Con Abandoned, usa la vida por
  nota del mod (`PlayState.useModHealth`).
- Night of Nights (Classic) (`Wiik4Stage`): cada nota de Sakuya quita vida, también con la vida por nota del mod; siluetas negras sobre
  blanco (`badapplelol`), barras de cine que esconden el HUD y meten las flechas hacia dentro (`Cinematics`) y combo en texto.
- Red Terror (`RedTerrorStage`, nuestro): oscuridad por partes, cámara que se asoma y se inclina, Doll quita vida al cantar y flechas que se mueven y cambian de lado.
- Su Vecindad: los rivales quitan vida al cantar. Power Hour: la pantalla se ladea en cada pulso. Daisuki: se empieza casi sin vida y sin HUD.
- Perfect Math (`PerfectMathStage`): tres fases (`Cirno Change BG`), notas de hielo que no hay que tocar, viento que se lleva las
  calificaciones en el autobús y HUD que se ladea en la segunda tormenta. Nombres de calificación propios, que se devuelven al salir.
- Paranoia (`ParanoiaStage`, base `MarioStage`): flechas pixel de Virtual Boy a ×3.5, entrada con mosaico sin cuenta
  atrás, koopas y GF que se lleva Mr. Virtual, cabeza de fondo que late, pantalla repetida y en espejo (CamDupe y Angel, solo con
  luces intermitentes) y game over con cuenta atrás de 24 s que vuelve al menú (el mod cerraba el juego).

## Fuente de los mods

`D:/fnf-mods/` (**solo lectura**; hasta el 17/12/2026 en `C:/Users/david/Downloads/QsychEngine2.0/QsychEngine2.0/`;
los scripts la sacan de `tools/mods_root.py`). Los mods nuevos los descarga él ahí, uno por carpeta. Repos públicos: Mario's Madness
(`Dewott2501/Mario-Madness`) y Gorefield (`lunarcleint/gorefield`). Sonic.EXE lleva charts y scripts dentro del exe
(se buscan en el manifiesto).

## Cómo se añade una canción

1. Script en `tools/ports/<mod>.py` que copie del mod a `assets/base_game/...` con nombres propios.
2. Clase de escenario en `source/states/stages/` (ver `Template.hx`); registrarla en `PlayState`.
3. Semana en `assets/base_game/shared/weeks/` + `weekList.txt`; personajes y escenarios en sus listas.
4. Probar con `tools/run_songtest.ps1` (entera en botplay, pausa, game over). Ver `docs/guides/testing.md`.
5. Añadirla a `docs/SONG_PORTS.md`, a esta tabla y a `docs/CREDITS.md`.

Trampas de los escenarios: `docs/specs/engine-changes.md` ("Trampas conocidas").

## Pendientes

- Prey: decidir los suelos deducidos de las imágenes.
- Probar a mano lo que el código no siente: dibujo de No Party, bomba de Hakurei, salto de Prey, Blaster, barra de
  ataque y saltar el vídeo de Broken Reality.
- Escenas solo de historia (final de Mondaylovania, Cataclysm, Golden Land): al ponerlas en un mundo.
- Logros por canción (precisión, <10 fallos, uno especial): aparcado.
- Hakurei II con balas de colisión real: a estudiar.
