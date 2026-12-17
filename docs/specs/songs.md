# Catálogo de canciones portadas

> Estado: las 35 jugables en Freeplay; tras su revisión del 16/12, 16 completamente listas, 18 arregladas que falta jugar y Fatality sin revisar (`docs/CANCIONES.md`) · Última revisión: 16/12/2026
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
| Fatality | `fp_sonic_exe` | `sanic` FATAL | `FatalityStage` (base `SonicStage`) | `sonic_exe_extras.py` |
| Golden Land | `fp_mario_madness` | `mamami` | `LandStage` | `mario_madness.py` |
| No Party | `fp_mario_madness` | `mamami` | `PiracyStage` | `mario_madness.py` |
| Dictator | `fp_mario_madness` | `mamami` | `SecretStage` (base `MarioStage`) | `mario_madness.py --only=dictator` |
| Demise | `fp_mario_madness` | `mamami` | `DemiseStage` (base `MarioStage`) | `mario_madness.py --only=demise` |
| Hakurei II | `fp_hakurei` | `hakurei` (Codename) | `HakureiStage` (base `CodenameStage`) | `hakurei.py` |
| Ultra Field | `fp_gorefield` | `field` (Gorefield) | `UltraFieldStage` (base `GorefieldStage`) | `gorefield.py` |
| Mondaylovania | `fp_gorefield` | `field` | `MondaylovaniaStage` (base `GorefieldStage`) | `gorefield.py` |
| Cataclysm | `fp_gorefield` | `field` | `CataclysmStage` | `gorefield.py` |
| Cat Patella | `fp_gorefield` | `field` | `CatPatellaStage` (base `GorefieldStage`) | `gorefield.py --only=cat-patella` |
| Thermal Shock | `fp_dustin` | `dustin` (Codename) | `ThermalShockStage` (base `DustinStage`) | `dustin.py` |
| Cornered | `fp_dustin` | `dustin` | `CorneredStage` (base `DustinStage`) | `dustin.py` |
| Perseverance | `fp_dustin` | `dustin` | `PerseveranceStage` (base `DustinStage`) | `dustin.py` |
| Broken Reality | `fp_dustin` | `dustin` | `BrokenRealityStage` (base `DustinStage`) | `dustin.py` |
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
| Test | `fp_codes` | Psych | — (se desbloquea con el código TEST) | — |

Además: `tutorial` (semana `tutorial`) y `tutorial1..5` (semana `test_levels`, niveles de prueba de 3 s). Las clases
están en `source/states/stages/` y se registran en el `switch (curStage)` de `PlayState`.

## Mecánicas propias (resumen)

- Esquivar con ESPACIO (acción `dodge`): lenguas de Last Course, láser de Chaos, bomba de Hakurei, Blaster de
  Perseverance, salto de Prey.
- Notas especiales: veneno de Bad Day (`Bad Poison`), esmeraldas de Chaos (salida secreta del mapa), Blue/Orange de
  Mondaylovania y de Ultra Field (en Ultra Field quitan el doble: `specialDamageMult` de `GorefieldStage`, revisión del
  16/12/2026), danmaku/power de Hakurei, ataques de Broken Reality.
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
- You Can't Run: Phantom Note (no tocarla: si se toca quita 0,3 de golpe y luego vida durante 10 s) y parte pixel con su
  HUD. Sus vídeos (YRC al empezar, Triple Trouble al acabar) se saltan manteniendo ESPACIO.
- Fight or Flight: barra de miedo (sube con las notas del rival y los fallos, baja al acertar; mientras hay miedo se pierde vida).
- Fatality: ventanas de error que se cierran con el ratón (15 abiertas 2 s = muerte) y la ventana del juego que se mueve.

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
