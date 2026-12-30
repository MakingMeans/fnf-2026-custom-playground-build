# Catálogo de canciones portadas

> Estado: las 169 jugables en Freeplay; 27 completamente listas, 18 arregladas que falta jugar y 124 sin revisar (`docs/CANCIONES.md`) · Última revisión: 25/12/2026
> Registro (estado de revisión, duración, dificultad, mecánicas, secretos y mundo; hoy ninguna en el mapa): `docs/CANCIONES.md`
> Detalle por canción (decisiones, trampas, pruebas): `docs/SONG_PORTS.md` · Créditos: `docs/CREDITS.md`

Canciones de otros mods traídas **de forma nativa**: los archivos van en `assets/` (nunca en `mods/`), la lógica en
clases Haxe de escenario y se compila todo. Cada una tiene su script de importación en `tools/ports/`.

## Canciones

| Canción | Semana | Mod de origen (carpeta) | Escenario (clase) | Script |
|---|---|---|---|---|
| YARARARA | `world1` | `teto1/mods/YARARARA` | scripts Lua/HScript en `data/yararara/` | `yararara.py` |
| Ochame Kinou | `fp_teto` | `qsych-teto-pack/mods/Ochame-Kinou` | `OchameKinouStage` (`ochame-kinou`) | `ochame_kinou.py` |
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
| Too Slow | `fp_sonic_exe` | `vs-sonic-exe` STORY MODE | `TooSlowStage` (`tooslow`, base `SonicStage`) | `sonic_exe_extras.py --only=too-slow` |
| Hellbent | `fp_sonic_exe` | `vs-sonic-exe` LORD X | `HellbentStage` (`hellbent`, base `SonicStage`) | `sonic_exe_extras.py --only=hellbent` |
| Gotta Go | `fp_sonic_exe` | `vs-sonic-exe` LORD X | `GottaGoStage` (`gottago`, base `SonicStage`) | `sonic_exe_extras.py --only=gotta-go` |
| Fate | `fp_sonic_exe` | `vs-sonic-exe` LORD X | `FateStage` (`fate`, base `SonicStage`) | `sonic_exe_extras.py --only=fate` |
| Yourself | `fp_sonic_exe` | `vs-sonic-exe` STORY MODE | `YourselfStage` (`yourself`, base `SonicStage`) | `sonic_exe_extras.py --only=yourself` |
| Cutie Mew Mew Magic | `fp_mew_mew` | `mew-mew` | `MewCutieStage` (`mewCutie`, base `MewStage`) | `mew_mew.py` |
| Mew 4 Mew | `fp_mew_mew` | `mew-mew` | `Mew4MewStage` (`mewSchool`, base `MewStage`) | `mew_mew.py` |
| Mew 4 Mew (Meaner Mix) | `fp_mew_mew` | `mew-mew` | `MewMeanerStage` (`mewNight`, base `MewStage`) | `mew_mew.py` |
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
| Pool-Parti | `fp_bikini_horrors` (cerrada hasta ganar a Spongephanes) | `sponge` | `PoolPartiStage` (`bikini-pool-parti`, base `BikiniStage`) | `bikini_horrors.py` (`--only=pool-parti --no-common`) |
| Star Gamble | `fp_power_star` (cerrada hasta jugarla en la historia) | `power-star-archives` (Petrifying Plumbers, NightmareVision) | `StarGambleStage` (`star-gamble`) | `star_gamble.py` |
| Swing's Hell Tequilla | `fp_goddess_femme` (cerrada hasta ganar a Femme) | `goddess-femme` (Codename Engine) | `TequillaStage` (`pandemonium`, base `DustinStage`) | `goddess_femme.py` |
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
| Choma (y, hasta el 29/12/2026, Crossed Out y su Nightmare: fuera del juego por decisión de él; en `art/crossed_out/`) | `fp_crossed_out` | `indie-cross-crossed-out` (fork del motor de Indie Cross, todo en el exe; sin código publicado) | `ChomaStage` (`choma`) y `extras/ChomaMechanics` | `crossed_out.py` |
| Laughing Fit, Ievan Polkka BF Mix | `fp_vocaloid` | `vocaloid-pack` (escenario y personajes, de `hatsune-miku-project-funkin`) | `VocaloidMikuStage` (`vocaloid-miku`, base `ConcertStage`) | `vocaloid.py` (después de `project_funkin.py`) |
| Future Sound, Fantasy Girl 01 | `fp_project_funkin` | `hatsune-miku-project-funkin` (Psych 0.7.2) | `FutureSoundStage` (`pf-concert2`), `FantasyGirlStage` (`pf-concert`, base `ConcertStage`); las dos sobre `ProjectFunkinStage` | `project_funkin.py` |
| Launch Sequence | `fp_evil_bk` | `evil-b01-k1ll3r` (FPS Plus 1.9) | `LaunchSequenceStage` (`bk-garage`; paredes con `objects/PerspectiveSkewSprite.hx`) | `evil_bk.py` (con `vslice.py`) |
| TR-BK | `fp_evil_bk` (cerrada hasta ganarla con Raymond) | `evil-b01-k1ll3r` (FPS Plus 1.9) | `KillbindStage` (`killbind-garage`) | `evil_bk_killbind.py` (después de `evil_bk.py`) |
| Killbind | `fp_evil_bk` (cerrada hasta jugarla con Raymond) | `evil-b01-k1ll3r` (FPS Plus 1.9) | `KillbindStage` (`killbind-garage`) | `evil_bk_killbind.py` (después de `evil_bk.py`) |
| Night of Nights (Classic) | `fp_copy_paste` | `fnf-2024-copy-paste` (Psych 0.7.2h, `mods/Miku`) | `Wiik4Stage` (`wiik4`, base `CopyPasteStage`) | `copy_paste.py` (después de `project_funkin.py`: usa su BF) |
| Su Vecindad, Blackened, Daisuki, Power Hour | `fp_copy_paste` | `fnf-2024-copy-paste` (`mods/Zmemes`; Power Hour, `mods/Main`) | `VecindadStage` (`cp-vecindad`), `TrialgroundsStage` (`cp-trialgrounds`), `SakuraStage` (`cp-sakura`), `BedroomPowerStage` (`cp-bedroom`); base `CopyPasteStage` | `copy_paste_songs.py` |
| Perfect Math | `fp_cirno_funky` | `cirno-funky` (Psych 0.6.2, la lógica en el exe) | `PerfectMathStage` (`pmath`) | `cirno_funky.py` |
| High School Conflict, Your Reality, Poems n' Thorns, Your Demise, Beathoven, It's Complicated, Crucify, Glitcher, Epiphany (y Lyrics) | `fp_ddto` | `doki-doki-takeover-plus` (motor propio, Kade) | `DDTOStage` (`ddto-school`, `ddto-school-evil`, `ddto-festival`, `ddto-glitcher`, `ddto-epiphany`) | `ddto.py` |
| Dad Battle | `fp_animania` | `animania060` (ANIMANIA!, V-Slice propio) | `AnimaniaDadStage` (`animania-alley`, base `AnimaniaStage` sobre `VSliceStage`) | `animania.py` |
| Winter Horrorland | `fp_animania` | `animania060` | `AnimaniaWinterStage` (`animania-mall`, base `AnimaniaStage`) | `animania.py` |

Además: `tutorial` (semana `tutorial`) y `tutorial1..5` (semana `test_levels`, niveles de prueba de 3 s). Las clases
están en `source/states/stages/` y se registran en el `switch (curStage)` de `PlayState`.

## Mecánicas propias (resumen)

- Esquivar con ESPACIO (acción `dodge`): lenguas de Last Course, láser de Chaos (30/12/2026: dispara donde en el mod, 0,95 s después de su evento y con el reloj de la canción, y la tecla sale dos pulsos antes que allí, 0,63 s: `FleetwayStage.EARLY`), bomba de Hakurei, Blaster de
  Perseverance, salto de Prey (con la carta azul un golpe quita la mitad de los anillos: `cards.md`); en Avulsion (191,7-202,4 s) cada pulsación sube la vida mientras baja sola.
- **W4 y W5** (23/12/2026, elegidas con el usuario; `docs/PLAN_W4_EN_ADELANTE.md`). Las piezas, en `source/states/stages/objects/`:
  - `SpaceAttacks`: algo que vuela hacia BF y se esquiva con ESPACIO, con aviso dos pulsos antes. **Atrocity**: 15 huesos, en los turnos del rival (`AtrocityStage.BONES`, en pulsos). Desde el 24/12: `flight` (vuela más rápido sin mover el aviso ni el golpe), `lean`
    (se esquiva echándose atrás, más pequeño, en vez de saltar) y avisos propios de cada canción si están en su carpeta: `images/<carpeta>/alert.png` y `sounds/<carpeta>/warn|dodge|hit.ogg`
    (**Atrocity lleva desde el 27/12/2026 los de Last Course**, con tres avisos, uno por pulso, y el golpe en el cuarto: `warns` y el último argumento de `SpaceAttacks`). El hueso de Atrocity es el de sus esqueletos y cambia con ellos en el paso 1529.
    **Paranoia**: 7 caparazones entre 1:12 y 1:33 (`ParanoiaStage.SHELLS`). Desde el 27/12/2026 (él), con la señal y los sonidos de Last Course, la señal y el caparazón en el rojo del escenario (`reddened` en `tools/build_mechanics_art.py`), y **van de tubería a tubería**: salen de la izquierda y entran
    en la derecha, rectos, a ras de suelo y sin rebotar (`SpaceAttacks.lane`, unos 4.000 px por segundo); BF los salta con su pose de arriba (`jumpPose`) y, si le da, el caparazón sigue. Cuentan en `attackHits`; prueba, `-nododge`.
  - `SpaceNotes`: notas de ESPACIO sueltas. **Execution Clap** (`ExecutionClapStage.CLAPS`): solo donde la canción da palmas (medidas en el audio) y nunca pegadas a una nota del jugador: entrada, antes de cada estribillo, segunda estrofa y final. Desde el 25/12/2026 (él) se ven como los **anillos de Triple Trouble**, sin su efecto, en Execution Clap, Fantasy Girl 01 y Future Sound; los puerros de Ievan Polkka siguen siendo puerros. Los tres suenan a `sounds/ring_note.ogg`, una palmada fuerte hecha por código, que él eligió entre ocho (25/12; `tools/build_ring_note_sound.py`), y no el del anillo. Los dibujos de palmas de antes se guardan hasta que él lo apruebe.
    Fallarla cuenta también como fallo y en `spaceMisses`; prueba, `-spacemiss <n>`. Desde el 30/12/2026 (él) **quita un 12 % de la barra**, el doble que antes, y acertarla lleva **salpicadura**, como las demás flechas (`objects/RingSplash`, con la opacidad de las opciones; `tools/build_ring_splash.py` la saca de la de Vs Sonic.exe,
    en dorado): en Execution Clap, Fantasy Girl 01, Future Sound y el anillo de Triple Trouble. También en Ievan Polkka desde el 30/12/2026 (él: «debería ser el ring»): antes, un puerro, que además se quedó sin dibujo al cambiar los sonidos esa noche; el sonido del puerro que eligió se queda. En las misiones se llaman «middle notes», no «claps».
  - `ArrowEraser`: **Your Demise**, Monika borra una flecha 8 s al empezar cada turno tuyo (`DDTOStage.ERASED`); las notas siguen llegando y se pueden tocar.
  - `GhostNotes`: **Crucify**, una de cada tres notas (nunca las largas) se hace transparente a mitad de camino. Además, pulsar sin nota quita un 2,5 % de la barra (`DDTOStage.ghostTap`). Cuatro tramos en penumbra (`objects/Gloom`, `DDTOStage.GLOOM`), sin tapar las flechas.
    Desde el 29/12/2026 (él), las mismas notas fantasma, una de cada tres, en **Bad Apple** y su Sekai (`BadAppleStage`), además de las siluetas; nunca una nota mala ni la de un bloque.
  - `CinemaBars` (29/12/2026, él): **Worship**, **Zavodila** y **Gospel**, dos barras negras arriba y abajo y el escenario casi en gris (queda el 30 % del color), como en la parte de Plankton de Trick or Trouble, en los momentos de
    `MFMStage.CINEMA` (en pulsos). Entran en dos pulsos y salen en dos; van por detrás de las flechas y de la barra de vida, que conservan su color. Sin sombreadores, solo las barras.
    Desde el 30/12/2026, también **Night of Nights** (`TouhouStage.CINEMA`), en sus tres tramos tranquilos. Fuera de `MFMStage` se le da `put`: dónde ponerla.
  - `ClosingDark`: **Paranoia**, cada fallo cierra la oscuridad y el combo la abre. `PhoneNotices`: **Rot for Clout**, notificaciones que nunca tapan las flechas; sus mensajes los cambia él en `dialogos.bat` («Avisos del móvil»; están en `data/rot_notices.json`). `BorderFlames`:
    **Gospel**, llamas en los bordes, más altas con menos vida; por detrás de las notas y sin quitar nada.
  - **Teto the 31st** (`Teto31Stage`): solo curan las largas (la cabeza, un 1 %; cada trozo, un 0,55 %). Dejar pasar una larga entera **no es un fallo en ninguna canción**, como en el engine (decisión del usuario, 24/12/2026): `PlayState.ignoredLong(note)` lo dice a los escenarios que cobran algo propio.
  - **Rot for Clout** (`RotForCloutStage`): seguidores, de 10 a más por acierto según el combo, −250 por fallo. Con 10.000 al final hay estrella (salen con unos 7 fallos o menos).
  - **Bite**: se empieza con la vida llena, nada cura y baja un 0,21 % de la barra por segundo (`OurpleStage.BITE_POWER`): sin fallar se acaba cerca del 50 %. Los toques a la nariz de Freddy cuentan en `ownScore`.
  - **Kyu-kurarin** y su Sekai (`KyuKurarinStage`): en los estribillos las flechas se juntan y se separan con el pulso (`ArrowMods` `spread`).
  - **Launch Sequence**: calor de 0 a 100 (fallo +12, shit +8, bad +4, SICK −1); a 100 se pierde. Pita desde 70. El 1-Up lo deja en 50.
  - **TR-BK**: las notas del robot quitan vida sin matar; entrada saltable la primera vez.
  - **Killbind**: las notas del robot quitan vida sin matar, hay X que no se pueden pulsar y desde 96,5 s no se puede morir (final obligado, `PlayState.noDeath`).
  - **Fight or Flight**: acertar baja el miedo 0,14 (en el mod, 0,1; él, 28/12/2026; antes 0,3) y nunca pasa por debajo de 0. La primera vez, desde el mapa, sale su vídeo de entrada (`OverworldData.firstScene`, `scenesSeen`; ESPACIO mantenido lo salta).
  - **Split Dance** (`SplitDanceStage`): tramos con dos flechas a cada lado (`ArrowMods` `split`) y otros en espejo (`mirror`), con aviso un compás antes; soltar una larga quita el doble.
  - **Found You**: no se cura. Empieza con toda la vida; +25 % a los 3:36 y a los 4:40; cada fallo quita el 5 % y el rival no quita nada (`NCDStage`, `noHealing`).
  - **Somari** y **Prey**: los anillos al acabar son su misión (`ownScore`). La amarilla también salva a Somari con cero anillos.
- **W6 y W7** (23/12/2026, elegidas con el usuario; mismas tablas del plan). Los momentos salen del chart y de la música, y el arte y los sonidos son propios (`tools/build_w6_w7_art.py`):
  - **Bake no Hana** y su Sekai (`BakeNoHanaStage`, `objects/EyePetals`): pétalos con ojos que cruzan por encima de las notas, siempre los mismos; uno cada 2,3 s en las estrofas y cada
    1,15 s en los estribillos. Nunca tapan tus flechas ni la puntuación. La de Sekai se cuadra con su primera nota.
  - **Bad Apple** y su Sekai (`BadAppleStage`): en los estribillos y parte de los puentes las notas pasan a silueta (`w6/silhouette-white` y `-black`, de las flechas de siempre, con borde del color contrario; el bloque verde les devuelve el color de su carril).
  - **Beathoven** (`DDTOStage.CUPCAKES`): 24 cupcakes quemados (tipo `Cupcake`), notas malas en un carril libre a más de 230 ms de las tuyas y nunca en una ráfaga. Tocar uno es un fallo que
    quita un 30 % (él, 29/12/2026; antes, un 15 %). Prueba, `-hit Cupcake`.
  - **Worship** (`MFMStage`): cada nota de Sarvente quita un 0,45 % de la barra y, desde los 20,5 s, un 0,75 %, sin bajar del 10 %. **Endless US** (`MajinStage`): 0,35 % y, desde los 13,3 s,
    0,6 %, sin bajar del 25 % (él, 25/12/2026; antes, del 10 %); Endless JP sigue como en su mod.
  - **I'm Talking to You** (`TalkingStage`): a los 0,45 s sin acertar, la vida baja un 8 % por segundo hasta la siguiente. Se para en el 5 % y, en los dos descansos largos, en el 45 %.
  - **Rolling Girl** (`RollingGirlStage`): en los tres estribillos no se cura (`objects/NoHealZones`: aviso al empezar y al acabar, y un corazón tachado junto a la barra) y las flechas
    ruedan (`ArrowMods` `circle`, `circleTurn` y `spin`).
  - **Midnight** (`OurpleStage.BLACKOUTS`, `objects/Blackouts`): nueve apagones en compases con menos de siete notas por segundo; solo se ve alrededor de tus flechas (`ClosingDark.force`) hasta que
    cae un relámpago (sin destellos, solo el trueno).
  - **Silly Billy** (`SillyBillyStage`): desde que acaba el segundo vídeo (5:37) no se cura; vuelve la barra de vida, llena, y Billy solo baja hasta el 40 %. Al romperse el espejo (4:58) cae la
    **llave escondida** (`world7_key`, no abre nada) en la base de la columna, que se recoge con un clic como la de Bad Day. Prueba, `-takekey`.
  - **Last Course**: las lenguas que dan se cuentan en `attackHits`. **Mondaylovania**: con la carta morada las flechas no suben ni cambian de lado.
- **W8 y W9** (23/12/2026, elegidas con el usuario; mismas tablas del plan). Arte y sonidos propios (`tools/build_w8_w9_art.py`):
  - **Larping the Rooms, Static, Looping the Rooms** y **Konton Boogie** (y su Sekai) (`TrapVideoStage`, `objects/TrapNotes`): notas malas puestas a mano en tablas, siempre las mismas y en
    un carril libre. **Static**, 43 flechas de estática (`NoSignal`): tocar una es un fallo que quita un 30 % (él, 30/12/2026; antes, un 15 %). Prueba, `-hit <tipo>`.
    **Konton Boogie** y su Sekai llevan desde el 30/12/2026 (él) **las notas azules y naranjas de Mondaylovania** en vez de los pinchos, medidas en `song_extras.json` (`tools/song_extras.py`): 37 azules (`Blue Bone`), que no se tocan, y 31 naranjas (28 en el Sekai; `Orange Bone`), que son notas tuyas que no se pueden
    dejar pasar. Cada una quita un 25 %, y los fallos de siempre, el doble (`TrapNotes.turn` y `harder`). Las dos, con dificultad 4.
    **Las dos Rooms llevan desde el 30/12/2026 (él) la tinta de Bendy** en vez de puertas y ecos: 65 notas cada una (`objects/InkSplats`, la misma pieza que Choma). No quitan vida: manchan la pantalla cada vez más, se limpia a los 2 s de la última y
    la quinta sin limpiarse mata. Prueba, `-hit "Ink Drop"`.
  - **Tetoris** (`TetorisStage`): tablero de 12 filas a la izquierda. Cada fallo mete una fila gris, 20 notas seguidas borran una y con 12 se pierde. `gaugePeak` es la fila más alta y `ownScore`
    vale 1 si acaba vacío. La carta amarilla tira su dado por fila; el bloque borra tres; el 1-Up la deja en seis.
  - **Barnacles**, **Sorry Missclick** y **Terminated**: no se cura (`objects/NoHealZones`, con aviso y corazón tachado) mientras arde (pasos 3469 a 3820), mientras dura el sabotaje (1406 a 2038)
    y mientras hay fuego (1:40 a 2:04 y desde 2:51).
  - **Sorry Missclick**: la **llave escondida** (`world9_key`, no abre nada) cae al suelo de los pasillos del vídeo de la persecución (2:52 a 3:00; dos personajes la tapan un segundo).
    Se coge con un clic, o con el stick y el botón de esquivar (`objects/PadCursor`). Prueba, `-takekey` y `-padclick`.
  - **Powerscaling** (30/12/2026, él; antes, puñetazos con ESPACIO): sin cura de 0:45 a 1:00 (`NoHealZones`), la vida baja sola de 1:08 a 1:23 (`objects/DrainZones`: un 1,5 % de la barra por segundo, hasta el 10 %) y las dos cosas de 2:40 a 2:55, con su aviso y su corazón junto a la barra.
    La carta y el bloque azules paran la bajada; la naranja ayuda sin cura.
  - **Rempalago** (30/12/2026, él; antes, golpes de karate): seis veces (1:25, 1:49, 2:08, 2:18, 3:46 y 4:06), al acabar tu turno (en la segunda y la quinta, cuando el mod vuelve a encender las flechas), tus flechas quedan con candado y hay que pulsar ESPACIO nueve veces antes del siguiente (`RempalagoStage.LOCKS`, el candado de la carta café: `PlayState.forceKeyLock`).
    Si no da tiempo siguen puestos, y cuenta como fallo en la misión. Con la carta café (o su bloque, o el Task Manager) no salen, pero los de la propia carta sí. Prueba, `-lockbot`.
  - **Barnacles** (30/12/2026, él): **los ojos de Monitoring**, ocho y del color de los tentáculos, seis veces en tus descansos: 1,35 s para esconderse con ESPACIO y media barra si te ven (`objects/PeepingEyes`, la misma pieza en las dos).
  - **Fantasy Girl 01** (`song_extras.json`, `claps`; `objects/SpaceNotes`): 40 notas de la tecla del medio en los estribillos. Desde el 30/12/2026 (él) caen en la caja de verdad (pasos 2, 6, 10 y 14 del compás, medida en el audio; antes, en el 5 y el 13) y en huecos de tus notas. El texto de la puntuación, centrado bajo la barra.
  - **Zavodila** (`MFMStage`): cada nota de Ruv quita un 0,25 % de la barra y, desde los 21,9 s, un 0,8 %, sin bajar del 10 %. Desde el 30/12/2026 (él), también lo de Crucify: una de cada tres notas es fantasma (`GhostNotes`; con la verde se ven) y pulsar sin nota quita un 2,5 %.
  - **Fatality**: con la carta amarilla, la mitad de las ventanas no llega a abrirse; el bloque cierra tres. `gaugePeak` cuenta las que llevan más de 0,6 s abiertas, sin la avalancha del final. Con
    mando, un cursor (`PadCursor`).
  - **Power Hour** (`BedroomPowerStage.SLEEPY`, `objects/Drowsiness`): nueve veces entra el sueño. La pantalla y el audio se apagan en 7 a 9 s y se despierta machacando ESPACIO; dormirse del
    todo es perder. El audio baja con un grupo de sonido propio que se suelta al acabar, morir o salir. La carta café (o su bloque) despierta sola. Con la morada, el HUD ni se ladea ni sube y baja (solo late con el pulso).
    Prueba, `-spacemiss`.
- **Star Gamble** (`StarGambleStage`, 25/12/2026): **un contador de estrellas que Buggy roba toda la canción**. Se pierde con la vida o con las estrellas a cero. Cuenta en partes de las del principio, así que da igual llevar 20 que 400: goteo de fondo, cuatro
  manos que se saltan con ESPACIO, cuatro chorros que se cortan atacando con ESPACIO, y cada fallo; ocho notas de estrella devuelven un 2,5 %. Los números, en `docs/SONG_PORTS.md`. **En la historia** (`backend/StarGamble`): `begin(estrellas)` la empieza con las del jugador, sin cartas,
  objetos, maldiciones, botplay ni modificadores, y no apunta récord ni logros. **Se reintenta sin límite, siempre con todas las estrellas** (pedido por el usuario, 25/12/2026): desde la pausa, o al perder, donde la pantalla de ERROR (`StarGambleOver`) pregunta «GIVE UP?», empezando
  en NO; BACK no hace nada. YES es rendirse. Al ganar o rendirse llama a `onEnd(ganada)`, y al salir desde la pausa, a `onQuit`: lo que pase después no es cosa suya. Al ganar se queda en pantalla el último fotograma.
- **W10 a W3X, y W1X** (24/12/2026, elegidas con el usuario; mismas tablas del plan). Cada canción lleva su mecánica en un **`SongExtra`** (`source/states/stages/extras/`, una clase por canción en `W10Extras` a `WXExtras`), que convive con
  el escenario portado sin tocarlo: lo crea `SongExtras.make` justo después. Los momentos (notas malas, avisos, tramos) están medidos en el chart y en la música y viven en `data/song_extras.json`, que escribe `tools/song_extras.py`; el arte y
  los sonidos, propios (`tools/build_w10_w3x_art.py`). Piezas nuevas en `objects/`: `SongMeter` (medidor vertical, **con la barra de rabia de Whitty** desde el 24/12: `RageBar`), `SongCounter` (vidas sueltas), `Covers` (cosas que tapan notas y nunca las flechas), `SpaceCues` (ESPACIO a tiempo) y
  `MashPhase` (ESPACIO varias veces). Que el rival quite vida nunca mata: cada una tiene su suelo.
  - **No se cura a ratos** (`NoHealZones`): Golden Land (4 tramos), Baumkuchen End Credits (en las partes grises, con lluvia; en las de color, los créditos suben por encima de las notas; y los fallos quitan el doble; él, 30/12/2026), The Uprising (al ponerse el sol), Retry Now (las
    escenas negras; en las de la Miku mágica se cura el doble) y Hellbent (3 tramos, y Lord X quita vida siempre).
  - **El rival quita vida** (azul): Parasite, Yararara (estribillos), Hellbent, Unbeatable (mezcla final) y Cataclysm (castigo y rayo).
  - **Medidores**: Hito Mania, la batería (fallo −7 %, 12 seguidas +4 %, a 0 se pierde); Thermal Shock, el termómetro, como el miedo de Fight or Flight (él, 30/12/2026: +0,18 por nota del rival, −0,16 por acierto, +4 por fallo, y a 100 se pierde; sin las flechas de hielo de antes; una larga dejada pasar entera no lo sube, `PlayState.ignoredLong`: preguntarlo en todo medidor nuevo); Toxic Gossip Train, los rumores, igual (él, 30/12/2026: +1,5 por segundo de tu primera nota a la última, −0,3 por acierto, +5 por fallo, y a 100 se pierde; sin fallar no pasa de 30, con siete fallos pasa de los 67 de su misión y con catorce descarrila); Ballistic, la
    mecha (fallo 4, bomba 18, 15 seguidas la alargan 4); Ego Renegade Boy, el ego (fallo −6, 14 seguidas +5; por debajo de la mitad, estática); Future Sound, los aplausos. Lo peor que ha llegado, en `gaugePeak`.
  - **Vidas propias**: Shotgun Shell, 6 cartuchos (25 seguidas devuelven uno; 8 escopetazos con ESPACIO: la señal y el sonido de Last Course, BF con su animación de esquivar y sin saltar, y el disparo, que se oye siempre; él, 30/12/2026); So Sorry, 12 HP (fallo −1, 20 seguidas +1, corazón roto −3).
  - **Notas malas** (`TrapNotes`, siempre las mismas): Young Girl A 46 (quitan un 45 %, el triple; él, 30/12/2026), Override 34 (27 en su Sekai), Medicine 25, Markov 43 (quitan casi media barra), Unbeatable 27, Cataclysm 13, Rabbit Hole 30 (25 en Metal), So Sorry 39 y World of Chaos 37.
  - **Tapan** (verde): It's Complicated, 11 nubes; Markov, sus ventanas (las del mod, `badending/MarkovEyes`, enteras y con su abrir y cerrar: 14 veces, de dos en dos); World of Chaos, el HUD roto; Toxic Gossip Train, los mensajes; Hito Mania con poca batería.
  - **ESPACIO**: Monitoring, la mirilla (11, esconderse); Lore, dar cuerda (7; no llegar quita media barra); Blackened, 8 mentiras que objetar (callarse quita un 40 %) y 3 cajas del corazón, con memes de Among Us (`blackened_soul`); Shotgun Shell; Ballistic (12) y Overhead (8, 9 en Erect), bombas que se esquivan (−65 %, él, 27/12/2026); Ievan Polkka,
    30 puerros; Future Sound, 55 palmas (30/12/2026: una por compás en los estribillos y siempre en la caja, como en Fantasy Girl 01; antes, 39 cada 2 s, y 20 caían donde no suena).
  - **Flechas que se mueven** (morada): Laughing Fit (6 risas), Mesmerizer (3 espirales), Rabbit Hole, Ievan Polkka, Cataclysm y Unbeatable.
  - **Medicine**: las notas de siempre no curan; curan 38 pastillas rojas y blancas (8 % de la barra cada una). Los fallos quitan el doble (él, 30/12/2026).
  - **Mesmerizer**, Quiz Time (1:09 a 1:18): dos preguntas de 4,5 s (él, 29/12/2026: no daba tiempo; eran tres de 2,3); por tres carriles bajan A, B y C, y se ve en cuál va cada una casi dos segundos antes. Fallar quita el 90 % de la vida que haya. Ninguna carta ayuda. La primera sale de las tres que valen con el sombrero y la goma del vídeo; la segunda, de las tres del limón y la molécula. **Las preguntas son provisionales.**
  - **Demise**, los pisotones (él, 29/12/2026; antes, 14 que se esquivaban con ESPACIO): cuatro veces (0:26,5, 1:07,6, 1:51,8 y 2:30,3) MX salta fuera de la pantalla y al caer quita un 10 % de la barra, sin matar, y **las flechas cambian de lado**, de arriba abajo o al revés, en 0,35 s (`PlayState.stageTurn`, `objects/ArrowTurn`). La morada las deja quietas y la azul para el golpe. Con Curse of the Wicked, una cosa deshace la otra. El salto es el dibujo de MX de la cinemática del mod (`w14/mx-jump`).
  - **Epiphany** y su versión con letra (él, 29/12/2026): cada nota de Monika quita un 1,4 % de la barra, sin bajar del 10 %, desde tu primera nota; y las dos llevan las mismas 248 notas de Markov (`tools/epiphany_markov.py`).
  - **Cataclysm**, una cosa por fase: flechas, ángeles que quitan vida, trozos de lasaña que tapan (y notas de lasaña mala), la caja del corazón y, en el rayo, todas por turnos.
  - **Abandoned**: la misión mide lo más alto que ha llegado el agua (`gaugePeak`, 0 a 100 de la pantalla). Por cómo sube en el mod, no se puede quedar por debajo de la mitad: pide 80.
  - Escenas de entrada (`objects/MapScene`): **Golden Land** (`golden-land/intro`) y **Cataclysm** (`cataclysm/cutscene`), los vídeos de historia de sus mods; solo la primera vez, desde el mapa. Prueba, `-scene`.
- Notas especiales: veneno de Bad Day (`Bad Poison`), esmeraldas de Chaos (salida secreta del mapa), Blue/Orange de
  Mondaylovania y de Ultra Field (en Ultra Field quitan el doble: `specialDamageMult` de `GorefieldStage`, revisión del
  16/12/2026), danmaku/power de Hakurei, ataques de Broken Reality.
- Kinemorto: notas STOLEN (siempre "bad"), huesos que tapan las flechas y flechas que saltan y ondulan (alma azul).
- Heatwave: batalla de Undertale (mover el alma con las flechas; el alma amarilla dispara con Z): tutorial al empezar y
  ataque a los 229-254 s con muros de huesos, bombas y Gaster Blasters. Ghost tapping forzado mientras está la caja; con el
  bot no quita vida; cartas: azul anula, roja reduce, café salva.
- Cat Patella (`CatPatellaStage`, 21/12/2026): **fase del alma** (`objects/SoulPhase`, `song-sections.md`). El karma que tenía, y su misión, se quitaron el 25/12/2026 (él). En los
  huecos de más de 6,5 s sin notas del jugador pasado el segundo 80 (la parte de Sans: unos 21 s hacia el 83 s y 7 s hacia el
  112 s) sale una caja de Undertale en el centro (en `camOther`, que no se apaga con el HUD) con el alma roja, que se mueve con
  las cuatro flechas entre huesos que cruzan con un hueco (un patrón cada dos pulsos, seis formas, el último
  segundo y medio sin ninguno). **Desde el 23/12/2026**: caja de 460×320 con borde 8 y alma de 24 px (como Heatwave), el juego de detrás se oscurece a la mitad
  (`camHUD.bgColor`), la caja entra creciendo y girando y sale igual (`HeatwaveBattleBox`), y los huesos son los de Undertale
  (`gorefield/stages/patella/soul/`, `spr_s_bonewall_tall_0` y `_wide_0` de Giaxeri/Determination-Battle-Simulator; se dibujan al doble y la caña se repite a la
  medida). Velocidades (alma 210 px/s y huesos) y huecos (82 px) crecen lo que creció la caja: ×1,345 a lo ancho y ×1,6 a lo alto. Un golpe (zona de 12x12) quita un 20 % de la barra, deja 0,7 s de invulnerabilidad y cuenta en
  `attackHits` (misiones `nohit`, ni un fallo ni un golpe, y `dodge`, dos golpes o menos). Ninguna carta ayuda; con el bot el alma no se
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
  - **Space Girl** (`SpaceGirlStage`, sobre `DroneFxStage`; 240 BPM, 62,5 ms): calma larga en 768-1344 (balanceo en órbita), subida en 1344, partes fuertes
    en 1512-1800 y 1832-2368, momento limpio en blanco y negro en **2368-2408 (todo quieto)**, calma de salida y final desde 2896. Viñeta azul. **Sin rayas de «velocidad de
    la luz»** (23/12/2026; el efecto sigue en `DroneFxStage`). El blanco y negro también gris en la capa de la viñeta y las barras, y `ScreenFx` ya no borra
    el filtro al poner los suyos. Final (2896-3136): solo una ola lenta que se apaga con la música, sin giros, saltos ni cortes. Flechas: onda y vaivén en el verso,
    espiral en las dos partes fuertes, cambio de sitio con Uzi en el dueto del 1530-1606 y giros cada cuatro compases. 3 bloques morados (38, 102 y 135 s).
  - **Bird Brain** (`BirdBrainStage`, subclase solo de esta canción de `VocaloidVideoStage`, elegida por nombre en `PlayState`; 160 BPM, 93,75 ms): **ojos de Trick or Trouble**
    (`objects/TotEye`, compartido con `TrickOrTroubleStage`) pegados a los lados de la pantalla que se abren en 448, 640, 896, 1152, 1504 (cierran), 1680, 1960 (cierran),
    2096 y 2704 (cierran); **pájaros de SMW** (`birdbrain/birds`, 40 en total, 30 por detrás de las notas y 10 por delante) en bandadas que cruzan; y las **flechas que bailan como
    en Sorry Missclick** (`hop`: cuatro saltos, uno por pulso) al final de cada cuatro compases del estribillo y más seguidos en las caídas (448, 1680, 2096, 2352),
    más suaves desde el 23/12/2026 (0,6).
    **Hueco sin notas** (pasos 1880-2348, segundos 176-220; es el único hueco largo del chart: el audio dura 255,7 s y el vídeo 255,6 s, así que no hay un «último minuto»
    sin notas): bailan las receptoras (saltos, giros, ondas y aperturas, según la energía de la música) y la cámara se mueve (zoom en cada pulso, inclinación de ±2,8° del
    vídeo y ±5,5° del HUD, con un zoom de +0,1 que tapa las esquinas). **Carta verde o bloque verde** (`play.distractionsHidden()`): sin ojos ni pájaros. **Morada**:
    flechas quietas (tampoco se inclina el HUD).
  - **Bird Brain, desde el 23/12/2026** (`updateArrows`): las flechas del jugador se mueven un poco **toda la canción**; **un salto por nota del silbido**
    (`WHISTLE`: 73 pasos entre 1967 y 2350, la flecha según lo agudo, medido en el audio); **temblor** de 157,5 a 180 s que crece (máximo 172-177); y
    **quietas en seco en los cortes** de la música (`SILENCES`). El baile del hueco empieza en el paso 1920 (180 s, al parar el temblor) y se calla en los silbidos.
- Butcher Vanity (`ButcherVanityStage`, subclase de `VocaloidVideoStage`, 21/12/2026): las flechas del jugador **se van al centro
  de la pantalla**: el pack ya las pone en el centro en horizontal (midscroll), así que el desplazamiento es vertical, desde su
  borde (arriba, o abajo con downscroll) hacia el centro, entre el segundo 20 y el 85 % de la canción, hasta el 62 % del camino.
  Las notas siguen a su flecha. Con la carta morada o el bloque morado no se mueven (como Sorry Missclick). Objeto único
  **Butcher's Knife** (`items.md`): cada 10 fallos la vida sube hasta la mitad.
- Avulsion (21/12/2026): en el final de ESPACIO (paso 2108 en adelante) la cámara enfoca a BF, no el punto de Papyrus, y el
  destello rojo del 2108 entra al 45 % y dura 0,3 s (antes un fotograma entero en rojo); Papyrus sale centrado en la cara de la
  máquina (`dtEyes`) y la cámara que le enfoca va a ese centro. Desde el 23/12/2026 la onda de las flechas (`arrowSine`) respeta la carta y el bloque morados.
- **Glitcher (Monika Mix)** (`DDTOStage.buildGlitcherMods`, 23/12/2026; el mod no mueve las flechas): vaivén y golpes de lado con el ritmo; en los trozos de píxel
  (576-832 y 1088-1343), cambio de sitio con Monika y espiral ligera (0,45; el 2026 Ver. llega a 1). Con la morada, quietas.
- **Weathergirl** (`WeathergirlStage`, 23/12/2026): lluvia en `camHUD`, por delante de las notas, y viento que empuja las flechas de lado (28 px en el verso, 85 en
  los estribillos 51-70, 116-135 y 207-245 s; cambia de lado cada ocho compases). Verde: sin lluvia. Morada: sin viento.
- **World is Mine** (`WorldIsMineStage`, 23/12/2026): notas con **corona** (`world-is-mine/crown`, dibujo propio): curan el triple y fallarlas quita el doble. Se eligen
  sin azar (1/8 por nota en los estribillos 65-90, 145-183 y 207-231 s; 1/12 fuera).
- **Machine Love** (`MachineLoveStage`, 23/12/2026): **captcha** «I'm not a robot» a la izquierda de las flechas, diez veces (cinco hasta el 27/12/2026): 25,6; 37; 50,7; 64,4; 94,2; 108,35; 137,1; 152,2; 178,2 y 195 s; 4 s para ESPACIO
  (o la tecla de esquivar) y, si no, `PlayState.forceKeyLock(1)` (los candados de la naranja) hasta pulsarlo. Café: se marca sola. `attackHits`: los pasados de
  tiempo y los de la carta café. Bot: la marca al 1,2 s (`-nododge`: deja que bloquee y lo quita a los 3 s).
- **Las cuatro llaves escondidas** (él, 29/12/2026), cada una con una llave distinta de Friday Night Dustin' (`gaster_shop/keys`): Bad Day, *guilty* (`SuperBad.spawnKey`, `world1_key`); Silly Billy, *mirror* (`world7_key`); Sorry Missclick, *virus* (`world9_key`), y Thermal Shock, *wrath* (`world13_key`,
  nueva: `ThermalShockStage.dropKey`): cae del Core a los 133,7 s y se queda colgada de un cable hasta el vídeo (174,9 s). Se cogen con un clic o con el mando (`PadCursor`); en las pruebas, `-takekey`.
- No Party: dibujo con el ratón (`DSWriting`), vista vertical con bandas. **Con mando** (23/12/2026, decisión del usuario): el stick izquierdo mueve el lápiz
  (430 px/s a tope, `PAD_SPEED`, con zona muerta y curva) y se pinta manteniendo un botón de Esquivar (LB o RB; si ahí hay una nota, el primer botón de atrás libre).
  El lápiz sale a la izquierda de la palabra, no se sale de la hoja y debajo pone qué botón es. Sale solo si lo último usado es un mando o al mover el
  stick; al usar el ratón vuelve el cursor de siempre. Prueba sin mando: `-ds-pad`.
- Dictator: balas Bill (pares de notas en carriles vecinos: si se escapa alguna, muerte en el acto; la carta café salva
  una vez y en modo práctica quita 1 de vida como el mod).
- Demise: vídeo de entrada del mod (`demise_cutscene`, la primera vez; no se puede saltar: él, 29/12/2026); sin mecánicas de
  notas; flechas del jugador a la izquierda (sin middlescroll) y la barra de tiempo marca 20 s menos hasta el final de la
  cinemática.
- Terminated: mientras canta GF las flechas del jugador y las del rival cambian de lado (revisión del 16/12/2026; no con
  la carta morada ni con middlescroll).
- Rempalago: 6 teclas desde la mitad (controles `note6k_*`, ver `docs/specs/engine-changes.md`).
- Trick or Trouble: esquivar con `dodge` (ESPACIO) en el semáforo, desde un poco antes del verde y durante 0,75 s (−1,4 si
  no), y notas trampa GhostNote/HorrorNote. La primera vez de cada cosa sale un aviso en inglés (revisión del 16/12/2026).
- SteamUnlocked: batalla en la que Isaac se mueve con las acciones de nota y esquiva filas y columnas (−0,5 por golpe; las
  cartas valen en los corazones con `CardLife`).
- Barnacles: los ojos y el final sin cura (arriba); vídeo de entrada de 24,5 s (se salta manteniendo ESPACIO, como los que abren Trick or Trouble, Pool-Parti, Silly
  Billy y Dismantle; 26/12/2026) y, en el paso 3820, uno de 14 vídeos al azar que acaba la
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
- Godspeed: la vida empieza llena y no se cura; baja con los fallos (x0,7) y un poco sola. En las frases en rojo juega el bot un momento, y también en el vídeo de en medio, que no se salta (29/12/2026).
- Vanilla Milk y Chocolate Milk: sin mecánicas; se juegan en 4:3 (`SunkyStage`). En Vanilla Milk, la carta o el bloque verde quitan el Arin que cruza y los destellos (30/12/2026); los dibujos de la tele se quedan.
- Ochame Kinou (30/12/2026): sin mecánicas (él). Con marco de tele 4:3 y las flechas 75 px más adentro (`OchameKinouStage`).
- HUD del pack Vocaloid (las 43): midscroll siempre, flechas y chispazos de siempre (él, 25/12/2026; antes, los M1KU) y barra de vida sin iconos de Hatsune Miku:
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
  y Sarvente demonio que quita vida con cada nota, sin bajarla del 20 % (Gospel; él, 25/12/2026: en el mod, del 5 %), la cámara que tiembla con Ruv (Zavodila) y la estela y el
  "EYP" del principio de Selever (Casanova).
- Entity: Parasite lleva de fondo un vídeo en bucle y una roca que flota; Godrays, a AGOTI y Aldryx bailando detrás de la
  limusina. **Cubrir** (21/12/2026, W2; `EntityStage` + `objects/StrumFog`): en **Promenade** y **Godrays** una niebla oscura
  tapa a ratos las flechas del jugador y las notas que llegan (ciclos de 12 s desde el segundo 20: entra en 0,8 s, ~3,5 s al
  máximo y se va en 1 s; nunca pasa del 86 % de opacidad, así que se adivinan las notas). Con la carta o el bloque verde no sale
  (`play.distractionsHidden()`). Shotgun Shell y Parasite no la llevan.
- Akage Reimagined: "Hurt Player" (golpes de vida a tiempo fijo que no matan) y un tramo en que la vida no sube (60-70 s, `noHealing`: los golpes la dejan al mínimo en dos segundos y ahí nada mata); barra de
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
- Termination (BF y GF, los de Mario's Madness desde el 30/12/2026, menos en el pantallazo azul): sierras de KB con aviso que se esquivan con la tecla de esquivar (las que dan quitan vida, aturden y suben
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
  el rival quita vida sin bajarla del 20 % (él, 25/12/2026; en el mod, del 2 %; vale también para su V3 y No Hero Remix: `PibbyStage.RIVAL_FLOOR`), flechas del rival con glitch, barra de iconos del mod, cuenta atrás propia, cámara que se ladea y se
  asoma, sombreadores de cámara (solo cuando se notan) y sus eventos "Pibby Ansfoxy" y "Pibby Cinema".
- No Hero Remix (`PibbyNoHeroStage`, subclase de `PibbyStage`): escena del principio, fondo blanco con siluetas, franjas en
  el HUD que bajan las flechas y en su propia cámara, barra de vida animada tintada con el color de BF, espadas (fallar
  mata), notas Glitch (tocarlas quita 0,7) y la cámara que se desplaza hacia la flecha.
- Suffering Siblings V3 (`PibbyV3Stage`, subclase de `PibbyStage`): laboratorio `lab5` con la luz que parpadea y se
  balancea, encuadres fijos y cortes rápidos de cámara, 19 recuerdos, partes a oscuras con focos, la letra ("chat"),
  destellos de color y el correo del principio.
- Choma (`ChomaStage`): las cuatro cajas en su propia cámara (`camChoma`), quién canta según el tipo de nota, BF con guitarra y los cambios a pesadilla; sin barra de vida, como el mod. Con mecánicas nuestras (`ChomaMechanics`), en el mapa y en Freeplay: huesos azules y naranjas, tinta, carteles de Bendy en los descansos y dieciséis batallas de alma.
- Mario Sing and Game Rythm 9 (`SomariStage`): la vida son los anillos (notas Ring Note); se empieza con uno (él, 25/12/2026); un fallo quita la mitad, o todos con 5
  o menos, y sin anillos mata. Pantalla 4:3 de NES, sin barra de vida.
- Abandoned (`WetWorldStage`): el agua sube en cinco tramos y quita vida; cada Water Note la baja. Desde el 30/12/2026 (él), Luigi también quita vida al cantar: 0,015 por nota, sin bajar del 20 % de la barra.
- Unbeatable (`NesBeatStage`): de 142,7 a 173,6 s fallar mata; los golpes de cada nivel quitan vida. Con Abandoned, usa la vida por
  nota del mod (`PlayState.useModHealth`).
- Las cuatro de Sakuya (Lunadial, Flowering Night, Night of Nights y la Classic; `objects/SakuyaNotes.hx`): fallar un reloj para el tiempo y convierte las cuatro siguientes flechas normales en cuchillos (`docs/SONG_PORTS.md`, Touhou Funkin').
- Night of Nights (Classic) (`Wiik4Stage`): diez relojes; cada nota de Sakuya quita vida, también con la vida por nota del mod; siluetas negras sobre
  blanco (`badapplelol`), barras de cine que esconden el HUD y meten las flechas hacia dentro (`Cinematics`) y combo en texto.
- Red Terror (`RedTerrorStage`, nuestro): oscuridad por partes, cámara que se asoma y se inclina, Doll quita vida al cantar y flechas que se mueven y cambian de lado.
- Su Vecindad: los rivales quitan vida al cantar. Power Hour: la pantalla se ladea en cada pulso. Daisuki: se empieza casi sin vida y sin HUD.
- Perfect Math (`PerfectMathStage`): tres fases (`Cirno Change BG`), notas de hielo que no hay que tocar, viento que se lleva las
  calificaciones en el autobús y HUD que se ladea en la segunda tormenta. Nombres de calificación propios, que se devuelven al salir.
- Paranoia (`ParanoiaStage`, base `MarioStage`): flechas pixel de Virtual Boy a ×3.5, entrada con mosaico sin cuenta
  atrás, koopas y GF que se lleva Mr. Virtual, cabeza de fondo que late, pantalla repetida y en espejo (CamDupe y Angel, solo con
  luces intermitentes) y game over con cuenta atrás de 24 s que vuelve al menú (el mod cerraba el juego).
- Too Slow (`TooSlowStage`): flashback, vídeo de entrada, sustos, pantalla partida y Static Note (al fallarla, estática y temblor).
- Hellbent (`HellbentStage`): tres escenas con vídeo de fondo, plataformas, flechas del rival dentro del escenario (no con la carta
  morada ni en calidad baja) y un tramo que toca el juego.
- Mew4Mew (`MewStage` y sus tres subclases): HUD propio, rótulo, letra y coros, sombras, sombreadores de tono y aberración, frases al
  morir y modcharts (`MewMods`, quietos con la carta morada). Cutie: dos tramos tocando las flechas de Pink (`Mew Swap`, campos
  cruzados y aviso «You») y el tercer carril de Maddie.
- Dad Battle (`AnimaniaDadStage`): las notas del padre quitan vida sin matar, sus flechas están en el escenario y el solo es un vídeo con notas que
  no restan. Winter Horrorland (`AnimaniaWinterStage`): media barra al empezar, «dodge» y «attack» con ESPACIO en el último pulso de la cuenta y las
  flechas del rival nunca a la vista. En las dos, la vida va como en V-Slice (`AnimaniaStage.modHealth`).

## El BF y la GF por defecto (23/12/2026)

Los de *Mario's Madness* V2 (decisión del usuario), en las canciones que llevaban el de siempre. Los hace `tools/ports/default_skins.py`.

- **BF**: `bf`, `vs-bf`, `vs-bf-vamp`, `vs-bf-whitty` y `entity-bf` usan `characters/bf-mm`. No tiene «Hey!»: es su otro «arriba». Las poses COOL son las `-alt` de Overhead Erect y el gesto de Violent.
- **Game over**: `bf-mm-dead` (la calavera del cuchillo). Lo pone `GameOverSubstate.resetVariables` siempre que el chart o el escenario no pidan otro (desde el 30/12/2026, sea quien sea el jugador: ninguna canción sale ya con el esqueleto de siempre).
  Su música es la de ese mismo dibujo en el mod (24/12/2026): `mario_madness/mario_gameovernew` y, al reintentar, `mario_retry`, sin las voces de Mario; «RETRY?» late cada 3 s, como en el mod. La pone
  `GameOverSubstate.useMarioSounds()` solo si la canción no trae la suya (Entity y Touhou Funkin' la traen). El golpe es `fnf_loss_sfx`, el mismo archivo en el mod y en Psych, que no suena a cuchillo.
  Por eso, cuando sale la calavera, se oye además `knife_death` desde el primer fotograma (el cuchillo ya entra clavándose) y el golpe baja al 45 % (24/12/2026). Lo hace `default_skins.py --knife` con sonidos de Entity y de Vs Sonic.exe.
- **GF**: `gf-mm` y `vs-gf`, solo donde está de fondo (Casanova, Vamp, Violent y las cuatro de Touhou). No canta, así que en los tutoriales sigue la de siempre. El BF del coche (Vivacious, Gospel,
  Worship y Zavodila) y la GF de Whitty tampoco cambian.
- Sus hojas, en memoria: 58, 47 y 42 MB, solo con lo que se usa.

## Game over de Vocaloid (24/12/2026)

Las canciones de Vocaloid que llevaban el game over por defecto mueren con un vídeo meme en bucle y con su propio sonido, sin el golpe, la música ni el «retry» de siempre (pedido por el usuario). `substates/VocaloidGameOver`.

- Son las 43 del escenario `vocaloid-video`, Yararara, Ochame Kinou, Laughing Fit, Ievan Polkka BF Mix, Fantasy Girl 01, Future Sound y Ghost Train. Akage no: tiene el suyo.
- Los vídeos, en `assets/videos/vocaloid-gameover/`: `miku_*.mp4` para las suyas, `teto_*.mp4` para las que canta sobre todo Teto (`TETO`, la misma lista que su icono en el mapa) y `both_*.mp4` para todas. Sale uno al azar, sin repetir el anterior. **Cinco de cada una** (pedidos por el usuario).
- **Dos logros**: Number One Princess (`vocaloid_miku`) y Teto Territory (`vocaloid_teto`), por ver todos los de cada una. Los vistos se guardan en `FlxG.save.data.vocaloidDeaths`; el total es el de archivos que haya en la carpeta al abrir el juego (un `both_` no cuenta para ninguno).
- No dice qué tecla reintenta ni cuál sale: confirmar y volver, como en todo.
- **Para añadir uno basta con dejarlo en esa carpeta** con uno de esos tres nombres (la carpeta se lee al morir). Con la carpeta vacía vuelve el game over normal.
- Los monta `tools/ports/vocaloid_gameover.py` a 1280x720: tres con lo que ya había en el disco y siete de YouTube que pasó el usuario con su enlace (él los eligió; los bajados, en `.claude/memes-gameover/`, local). Los verticales y los cuadrados van enteros, con el mismo vídeo borroso a los lados.

| Vídeo | Qué es |
|---|---|
| `miku_1` | Miku en *GTA San Andreas* (pack de Teto) |
| `miku_5` | La mascota de Miku que se cae, con el primer verso de World is Mine y repetida a cámara lenta |
| `miku_fortnite` | «Hatsune Miku is FINALLY in Fortnite» |
| `miku_gatito` | «Eres como Miku?»: sus cambios de humor con un gatito |
| `miku_tulio` | «Tulio no quiere a Miku» |
| `teto_1` | «Teto word of the day» (pack de Teto) |
| `teto_leccion` | «Teto da una valiosa lección...» |
| `teto_jockey` | «Teto jockey animation meme» |
| `teto_67` | «S-S-Six Seven...» |
| `teto_banco` | «The bench is wet...» |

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

## La base frente al juego original (24/12/2026)

Las de ports no oficiales se comparan con un vídeo del original, solo la base (cámara, sitios, tamaños, luz y HUD), sin tocar charts ni mecánicas. Resultado por canción, en `PLAN_CORRECCIONES_24-12.md`, sección 9.

- **Suffering Siblings** (`PibbyStage`): cámara más lejos y con los dos lados a la vista (`ZOOM_BF`, `ZOOM_DAD`), la sombra que tapaba el cono de la lámpara casi quitada (`LAMP_ON`), el HUD crece la mitad con cada pulso y BF ya no tapa a Pibby.
- **Akage** (`AkageStage`): la cámara va a 500 px de cada lado y no a 625 (`CAMERA_REACH`), se corre 30 px hacia la nota que se canta, la barra sube 36 px (`BAR_UP`) y BF y Teto van más separados.
- **Daisuki** (`SakuraStage`): la rival, en el sitio de GF, y GF, escondida. Psych lo hace solo si el rival se llama `gf...`, y aquí es `cp-gf-post`: **ojo al renombrar un rival así al portarlo**. Flechas negras (`DARK`) y notas en cuatro colores apagados (`COLORS`), como en *Blueball's Incident*.

## Pendientes

- Prey: decidir los suelos deducidos de las imágenes.
- Probar a mano lo que el código no siente: dibujo de No Party, bomba de Hakurei, salto de Prey, Blaster, barra de
  ataque y saltar el vídeo de Broken Reality.
- Escenas solo de historia (final de Mondaylovania, Cataclysm, Golden Land): al ponerlas en un mundo.
- Logros por canción (precisión, <10 fallos, uno especial): aparcado.
- Hakurei II con balas de colisión real: a estudiar.
