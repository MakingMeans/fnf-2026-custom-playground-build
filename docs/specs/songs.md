# Catálogo de canciones portadas

> Estado: las 19 jugables; world1 probado, la segunda tanda pendiente de la prueba del usuario · Última revisión: 05/12/2026
> Qué canciones hay, sus secretos y en qué nodo están (hoy, ninguna): `docs/CANCIONES.md`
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
| Golden Land | `fp_mario_madness` | `mamami` | `LandStage` | `mario_madness.py` |
| No Party | `fp_mario_madness` | `mamami` | `PiracyStage` | `mario_madness.py` |
| Hakurei II | `fp_hakurei` | `hakurei` (Codename) | `HakureiStage` (base `CodenameStage`) | `hakurei.py` |
| Ultra Field | `fp_gorefield` | `field` (Gorefield) | `UltraFieldStage` (base `GorefieldStage`) | `gorefield.py` |
| Mondaylovania | `fp_gorefield` | `field` | `MondaylovaniaStage` (base `GorefieldStage`) | `gorefield.py` |
| Cataclysm | `fp_gorefield` | `field` | `CataclysmStage` | `gorefield.py` |
| Thermal Shock | `fp_dustin` | `dustin` (Codename) | `ThermalShockStage` (base `DustinStage`) | `dustin.py` |
| Cornered | `fp_dustin` | `dustin` | `CorneredStage` (base `DustinStage`) | `dustin.py` |
| Perseverance | `fp_dustin` | `dustin` | `PerseveranceStage` (base `DustinStage`) | `dustin.py` |
| Broken Reality | `fp_dustin` | `dustin` | `BrokenRealityStage` (base `DustinStage`) | `dustin.py` |
| Test | `fp_codes` | Psych | — (se desbloquea con el código TEST) | — |

Además: `tutorial` (semana `tutorial`) y `tutorial1..5` (semana `test_levels`, niveles de prueba de 3 s). Las clases
están en `source/states/stages/` y se registran en el `switch (curStage)` de `PlayState`.

## Mecánicas propias (resumen)

- Esquivar con ESPACIO (acción `dodge`): lenguas de Last Course, láser de Chaos, bomba de Hakurei, Blaster de
  Perseverance, salto de Prey.
- Notas especiales: veneno de Bad Day (`Bad Poison`), esmeraldas de Chaos (salida secreta del mapa), Blue/Orange de
  Mondaylovania, danmaku/power de Hakurei, ataques de Broken Reality.
- Llave escondida en Bad Day (`SuperBad.spawnKey`, `world1_key`).
- No Party: dibujo con el ratón (`DSWriting`), vista vertical con bandas.

## Fuente de los mods

`C:/Users/david/Downloads/QsychEngine2.0/QsychEngine2.0/` (**solo lectura**). Repos públicos: Mario's Madness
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
