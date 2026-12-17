# Herramientas (tools/)

Scripts que generan los mapas del overworld, el arte del minijuego danmaku y la música, e importan canciones de otros mods.
Se ejecutan desde la raíz del repo (`python tools/<script>.py`); casi todos son idempotentes. Detalle de cada port en `docs/SONG_PORTS.md`.

## Reglas

- La carpeta de mods (abajo `QE/`; en los docstrings, `<MODS>`) es **de solo lectura**: los scripts solo leen de ella. Sale de
  `tools/mods_root.py`: `D:/fnf-mods` (desde el 17/12/2026, una carpeta por mod; también vale con la carpeta `QsychEngine2.0`
  movida entera dentro), o la de antes, `C:/Users/david/Downloads/QsychEngine2.0/QsychEngine2.0`, mientras los mods sigan ahí.
  La variable de entorno `FNF_MODS` la cambia. `python tools/mods_root.py` dice cuál está usando.
- Un mundo editado a mano o guardado desde el editor no se regenera: los generadores lo detectan (`edited_by_hand()`: el JSON no es idéntico al que escribirían) y se niegan salvo con `--force`.
- Compilar no borra archivos viejos de `export/`: al borrar o renombrar un asset, borrarlo también de `export/{debug,release}/windows/bin/assets/`.
- La build no lee atlas **nuevos** de `assets/` sin recompilar. Los scripts que copian a `export/*/windows/bin/assets` sirven para probar sin compilar lo que ya existía (JSON, sonidos, atlas reemplazados).
- ffmpeg: solo existe el de Krita, `C:/Program Files/Krita (x64)/bin/ffmpeg.exe` (codificador Vorbis nativo: solo estéreo). No se pueden instalar paquetes de Python nuevos.
- Dependencias de Python ya instaladas: Pillow, numpy, scipy.

## Mapas del overworld

Todos escriben en `assets/shared/...`. "Copia a builds" = copia lo generado a `export/{debug,release}/windows/bin/assets/shared` si existen.

| Script | Qué genera | Entradas | Salidas | Flags | Deps | Copia a builds | Cuidado |
|---|---|---|---|---|---|---|---|
| `build_world1.py` | **No ejecutar** (escribiría el W1 de antes encima del nuevo). Se usa como módulo: paleta de SMW, troceado en tiles, lectura de atlas | `art/overworld_source/smw_overworld_tiles.png`, `QE/mamami/assets` | (si se ejecutara con `--force`: `world1.json`, `images/overworld/world1/`, mar, atlas de nodos, sonidos) | `[preview.png]`, `--dry-run`, `--force` | Pillow, numpy | sí | Lo importan `world_kit`, `build_drawn_worlds`, `build_star_world` y `build_prototypes`. |
| `build_main_map.py` | Dónde cae cada mundo en el mapa principal (`ORIGINS`) | `overworlds/*.json` | `data/overworld_regions.json` | — | — | sí | Comprueba que donde se cruza andando la salida de los dos mundos cae en el mismo punto de la región. |
| `build_drawn_worlds.py` | Los mundos cuyo terreno es un dibujo aprobado por el usuario: W0-W14, W1X, W2X, W3X y Lost World | `art/overworld_source/terrain/<mundo>.png` (y `<mundo>_bg.png`: 4 fotogramas de lo que hay detrás), `art/overworld_source/sprites/` | `overworlds/<mundo>.json`, `images/overworld/<mundo>/` | `[mundos]`, `--preview <carpeta>`, `--dry-run`, `--force` | Pillow, numpy | sí | El dibujo va sin caminos, nodos, puentes ni agarres. Los colores de pared y contorno, en `terrain`; los de los caminos, en `roads`. **W5 se queda como está** (decisión del usuario). El agua que cae (color `WATERFALL`) pasa a un sprite animado (`falls()`, W2), del mismo azul que el mar, con puntitos que bajan y espuma al pie, como la lava de SMW; las estrellas del Lost World, a otro que las hace parpadear (`twinkle()`). Con una imagen nueva hay que recompilar. |
| `build_worlds.py` | **Obsoleto, no ejecutar** (escribiría world3-7 encima de los nuevos): los mundos 3 a 7 de antes (nieve, desierto, subterráneo, fortaleza, lava) | `world_kit.py`, `props/`, `QE/mamami/assets/music/warpzone/{2B,1,0,4,5}.ogg` | `overworlds/worldN.json`, `images/overworld/worldN/tiles.*`, `music/overworld/worldN.ogg` (solo si falta) | `[world3 ...]` (sin nombres = los cinco), `--preview=<carpeta>`, `--dry-run`, `--force` | Pillow, numpy | sí (JSON, tiles, fondo, música) | Salta (con aviso) los mundos editados salvo `--force`. |
| `world_kit.py` | Módulo (no se ejecuta): clase de mundo con terreno por capas (el alto del acantilado puede ser una función de x; una tierra que sigue fuera del mapa no lleva contorno en el borde), formas `rect()`, `trapezoid()` (se estrecha de arriba abajo) y `capsule()` (franja en diagonal), decorados de `props/`, sprites ya hechos y archivos extra (`extra_sprites`, `extra_files`: p. ej. lo que va delante de BF), grafo, `edited_by_hand()`, `write()` | `build_world1` | — | — | Pillow, numpy (scipy para `trapezoid()`) | (lo hace `write()`) | `PALETTES` debe coincidir con `GROUND_COLORS`/`CLIFF_COLORS` de `source/backend/OverworldTerrain.hx` (carreteras automáticas). |
| `world_graph.py` | No genera nada: comprueba el grafo del juego (se llega a todo, siempre hay vuelta, ninguna puerta da a un sitio cerrado) y dice quién abre cada unión y cada camino (`specs/world-graph.md`) | `overworlds/*.json` | (consola) | `--caminos` | — | no | Tarda un minuto y medio. Ejecutarlo al cambiar caminos, desbloqueos o uniones. |
| `build_cards.py` | Cartas, botones y salas de los interruptores, cuadro del tutorial y flechas negras (`specs/cards.md`) | `art/overworld_source/smw_switch_palace.png` (botón, bloques y sala), `QE/mamami/assets/`, `QE/dustin/mods/dustin/` (BF y ENTER del cuadro, corazón y sonidos) | `images/cards/`, `images/overworld/tutorial/`, `images/noteSkins/BLACK_NOTE_assets.*`, `sounds/cards/` | `--preview` (lámina en `%TEMP%`) | Pillow | sí | Las cartas están dibujadas en el script; `ROOM_MARGIN` y las medidas de la sala, también en `SwitchRoomState`. |
| `build_quake_sound.py` | El ruido del terremoto de W2X, sintetizado | — | `sounds/overworld/quake.ogg` | — | numpy, ffmpeg de Krita | sí | Sus tiempos son los de `QUAKE_*` de `OverworldState`: si cambian, cambiar los dos. |
| `world_preview.py` | Vista previa de un mundo tal como se ve en el juego (todo abierto, sin llaves, escala x3) | el juego compilado en debug | `art/world_previews/<mundo>.png`, `region_<región>.png` (x2) | `<mundo> [...]`, `--region main`, `--all` | Pillow | no (usa copias `zz_<mundo>.json` en la build y las borra) | Tras regenerar un mundo no hace falta recompilar si sus atlas ya existían en la build. |
| `build_star_world.py` | **Obsoleto, no ejecutar** (star_world se borró el 07/12/2026): mundo de las estrellas (`star_world`, Star Road de MM) | `QE/mamami/assets/images/warpzone/3`, `.../music/warpzone/3.ogg` | `overworlds/star_world.json`, `images/overworld/star_world/` (tiles, props), `backgrounds/star_sky`, `music/overworld/star_world.ogg` (solo si falta) | `[preview.png]`, `--dry-run`, `--force` | Pillow, numpy | sí | Música real = Touhou (`touhou_music.py`). |
| `build_props.py` | Biblioteca de decorados enteros para el editor (paleta) | hoja SMW del repo, `QE/mamami/assets/images/warpzone` | `images/overworld/props/<tema>.png/.xml` (smw_green/forest/snow/desert/cave, mm_forest/star/fortress/castle/pipes) | `[hoja_de_contactos.png]` | Pillow, numpy, scipy | no | Atlas nuevos: hay que recompilar para verlos. |
| `build_prototypes.py` | Solo imágenes de prototipos de mundos (no jugables) | `build_world1`, `props/`, `QE/mamami/.../warpzone` | `<carpeta>/<prototipo>.png` y `prototipos.png` (la carpeta usada fue `art/world_prototypes/`) | `<carpeta_de_salida>` (por defecto `.`) | Pillow, numpy | no | |
| `build_node_sprites.py` | Atlas de nodos SMW: casa de Yoshi, casa, `smw_castle` (torre con cartel `lN`/`rN`, del 1 al 9 y de `_10` a `_14`: los que no trae SMW los dibuja sobre el del 3; `SIGN_DROP`, cuánto baja cada cartel), `smw_bowser_castle` (y `_dark`, el de W14), `smw_lost_castle` (su torre suelta: el castillo del Lost World, de W2X y de W3X), `smw_mushrooms` (las setas azules de W3X), `smw_sign` (los carteles de W0, del 1 al 14; los de dos cifras, con `two_digits()`), las tuberías de otros colores (`PIPES`: `smw_pipe_dark`, entre W5 y WA; `smw_pipe_purple`, entre W9 y W2X; `smw_pipe_ice`, entre W7 y W1X, y `smw_pipe_gold`, entre el Lost World y W3X), interruptores (los cuatro de SMW y, pintados sobre el amarillo, naranja, morado, café y negro: `SWITCHES`), estrella, tubería, puerta, niveles de tierra... | atlas `og_mario/level_tiles` y `level_blocks`, `art/overworld_source/smw_level_tiles.png` | `images/overworld/nodes/<nombre>.png/.xml` | — | Pillow | sí (reemplaza `nodes/` entero) | Ninguna animación puede ser prefijo de otra (el script lo comprueba). Borra `smw_boss_castle`. |
| `build_road_sprites.py` | Piezas de SMW que pinta el juego en los caminos: puentes, escaleras y agarres | — (calcadas de las capturas del usuario, dentro del script) | `images/overworld/smw_bridge_h.png` (8x16), `smw_bridge_v.png` (14x6), `smw_ladder.png` (14x8), `smw_holds.png` (10x8), y `smw_bridge_h_<mundo>.png` y `smw_holds_<mundo>.png` con los colores de cada mundo (campo `roads`) | — | Pillow | sí | Lo transparente deja ver el agua, la lava o la pared. Una imagen nueva necesita recompilar. |
| `slice_tileset.py` | Trocea una hoja ripeada en atlas Sparrow limpio y sin duplicados (`tileNNNN`) | cualquier PNG (`art/overworld_source/`) | `<out>/<nombre>.png/.xml` (p. ej. `images/overworld/og_mario`) | `--tile N`, `--block N`, `--spacing N`, `--margin N`, `--bg RRGGBB`, `--keep-bg`, `--crop x,y,w,h`, `--exclude x,y,w,h` (repetible), `--columns N`, `--ground`, `--out DIR` | Pillow | no | Uso: `python tools/slice_tileset.py <in.png> <nombre> [opciones]`. |

## Portada y menú principal

| Script | Qué genera | Entradas | Salidas | Flags | Deps | Copia a builds |
|---|---|---|---|---|---|---|
| `build_menu_art.py` | Las capas de la portada, el menú y los logros, y las visiones del menú (`specs/title-and-menu.md`) | `tools/menu_art/art.html` (el dibujo, en canvas y SVG, con semillas fijas); para las visiones, capturas de 1280x720 en `.claude/maquetas-menus/visiones/` (local) | `images/nightmenu/`, `images/nightmenu/visions/` | `[capa ...]`, `--visions [vision ...]` | Edge sin ventana, KaiTi (viene con Windows), Pillow | sí |

## Minijuego danmaku

| Script | Qué genera | Entradas | Salidas | Deps | Copia a builds | Cuidado |
|---|---|---|---|---|---|---|
| `build_danmaku.py` | Atlas del minijuego (balas, objetos, micrófono, hitbox, jefes, enemigos, HUD), sonidos sintetizados de reserva | por código (jefes y enemigos antiguos en `danmaku_pixel.py`, con el estilo de ToD; hitbox y aspas como las de ToD); las balas, los objetos, los disparos de BF y los enemigos de ToD, de `art/tales_of_danmaku/bullets/`, `items/` y `enemies/` (recoloreando los colores que faltan) | `images/danmaku/sprites.*`; `sounds/danmaku/*.ogg` (solo si faltan) | Pillow, numpy, ffmpeg de Krita | sí | Los jefes (`data/danmaku/<jefe>.json`) se escriben a mano, no aquí. |
| `ports/tales_of_danmaku.py` | Marco, fondos de campo y de cartas por castillo, viñeta, gemas, fuentes (diseño de Touhou Tales of Danmaku, MIT) | `art/tales_of_danmaku/` (copia de las piezas + LICENSE; no hace falta el repo) | `images/danmaku/frame.png`, `fields/<campo>.png`, `spells/<campo>.png`, `spell_vignette.png`, `gems/{life,bomb}.png`; `assets/fonts/sburbits.ttf`, `PressStart2P-Regular.ttf`; `sounds/danmaku/menu_pause, menu_move, menu_select, gameover.ogg` | Pillow, numpy, ffmpeg de Krita | sí | Campos sin fondo propio se recolorean con un degradado (`stars`, el de W6, también). `--fields`: solo los fondos de los campos y de las cartas. |
| `ports/touhou_sfx.py` | Efectos del danmaku sacados de Touhou 10 | `~/Documents/Touhou Lib/Touhou Danmakus/TH10 ~ Mountain of Faith/th10.dat` (copia del usuario) | `sounds/danmaku/<nombre>.ogg` (14: shot, graze, bomb, spell...; los de los menús son de ToD) | `thdat.py`, ffmpeg de Krita | sí | Sustituye a los sintetizados de `build_danmaku.py`. |

## Música

| Script | Qué hace | Entradas | Salidas | Flags | Deps | Copia a builds |
|---|---|---|---|---|---|---|
| `ports/touhou_music.py` | Saca pistas (intro + bucle) de los Touhou del usuario, normaliza a -16 dB de media (pico máx. -0,5 dB) y escribe el punto de bucle | `~/Documents/Touhou Lib/Touhou Danmakus/TH06..TH16` (`thbgm.dat` + `thbgm.fmt`/`musiccmt.txt` dentro del `.dat`; TH06, `bgm/*.wav` + sus `.pos`) | `music/overworld/<mundo>.ogg` (los 19), `music/freakyMenu.ogg`, `music/codes.ogg`, `music/options.ogg`, `music/danmaku/<jefe>.ogg` (conch, sentinel, metronome, turntable, crystal, amp, drum, maestro); `music/loops.json` (lo lee `backend/MusicLoops.hx`) | `[clave ...]` (rehace solo esas, p. ej. `overworld/world4`), `--force` (todas; sin él no rehace las que ya están en `loops.json`) | `thdat.py`, ffmpeg de Krita | sí (+ `loops.json`) |
| `ports/thdat.py` | Módulo: lector de `.dat` de Touhou 6-16 (PBG3, PBG4, PBGZ, THA1; formato de thtk) | — | — | — | ninguna | — |

`freakyMenu` es TH11 n.º 1 a 154 BPM, en compases de 3 golpes: si se cambia, hay que volver a medirlo y rehacer `BEAT`, `beatAt` y `PHRASE` de `source/objects/NightScene.hx` y los golpes de la intro (`TitleState`).

## Ports de canciones

Todos: primer argumento opcional = carpeta del mod (por defecto la indicada); escriben en `assets/base_game/shared/...` (chart en `data/<canción>/`, `characters/`, `stages/`, `images/`) y audio en `assets/base_game/songs/<canción>/`; ninguno copia a `export/` (hay que recompilar). La lógica va en Haxe (`source/states/stages/...`), no la escriben ellos. Columna "Listas": qué registra en `assets/shared/{weeks/weekList.txt, data/stageList.txt, data/characterList.txt}`.

| Script | Canciones / qué importa | Origen por defecto | Flags | Deps | Listas y semana | Notas |
|---|---|---|---|---|---|---|
| `yararara.py` | yararara (3 vídeos, zombis, eventos como scripts de la canción) | `QE/teto1/mods/YARARARA` | — | ninguna | weekList (`world1`), stageList, characterList | Vídeos a `assets/videos/yararara/`. Escribe `intro-sync.hx` y quita el `playVideo` del segundo 0. |
| `mario_madness.py` | Last Course, Bad Day, Golden Land, No Party, Dictator, Demise + pausa de MM, sonidos de Freeplay | `QE/mamami/assets` | `--only=<canción>`, `--pause` (solo la pausa), `--fonts=<carpeta>` | Pillow, red | stageList, characterList; semanas `world1.json` y `fp_mario_madness.json` (la crea si falta); weekList a mano | Descarga las fuentes (mariones, mario2...) del repo GitHub del mod si no las da `--fonts`. También `assets/shared/sounds/freeplay/`. |
| `sonic_exe.py` | chaos, endless-us, endless-jp, found-you + pausa Sonic | `QE/sanic` (lee recursos de dentro de `Vs Sonic.exe` y rehace `.webp` recortadas con `image_trims.json`) | `--only=a,b`, `--pause` | Pillow, numpy | stageList, characterList; `world1.json` (chaos, endless-us), `fp_sonic_exe.json` (la crea); weekList a mano | Convierte offsets de flixel-animate a flxanimate (`convert_atlas_offsets`). Lo importa `prey.py`. |
| `prey.py` | Prey (runner): deduce los suelos de las imágenes (`data/prey/floors.json`), extrae 2 shaders del exe | `QE/sanic` (carpeta `STARVED`) | `--debug-floors=<carpeta>` (dibuja el perfil sobre cada suelo) | Pillow, numpy, `sonic_exe.py` | **no toca ninguna lista**: imprime al final lo que hay que añadir | |
| `sonic_exe_extras.py` | You Can't Run, Fight or Flight, Fatality (personajes con prefijo de la canción, fondos, HUD, vídeos, shaders, sonidos; Fatality: escritorio, ventanas de error y la fuente `fatality-ubuntusans.ttf`) | `QE/sanic` (carpetas `STORY MODE`, `STARVED`, `FATAL` de dentro del exe) | `--only=you-cant-run,fight-or-flight,fatality` | Pillow, numpy, `sonic_exe.py` | stageList, characterList; `fp_sonic_exe.json` | Idempotente. Vídeos a `assets/videos/<canción>/`. You Can't Run convierte los "Set Property dad.animSuffix" a `ycrEvents dadAnimSuffix`. Sin la cuenta atrás de Fatality (`intro*-fatal`): el juego no tiene. |
| `world_of_chaos.py` | world of chaos (Codename -> psych_v1, eventos `WoC <nombre>`, personajes XML -> JSON) | `QE/clubpe` | — | Pillow | stageList, characterList; añade a `world1.json` | Independiente de `codename.py` (no se toca). |
| `hakurei.py` | Hakurei II (texturas reducidas, vídeo a 720p60, fuente Airnt) | `QE/hakurei` | `--screen-scale <f>` (1 = 1280x720; 1.5 = 1080p) | Pillow, ffmpeg, `codename`, `texture_fit` | stageList, characterList; `fp_hakurei.json`; weekList no | Escribe `data/hakurei-ii/textures.json` (lo lee el escenario). |
| `gorefield.py` | Ultra Field, Mondaylovania, Cataclysm, Cat Patella + piezas comunes Gorefield | `QE/field/mods/gorefield` | `--only=ultra-field\|mondaylovania\|cataclysm\|cat-patella`, `--screen-scale <f>` | Pillow, ffmpeg, `codename`, `texture_fit` | stageList, characterList; `fp_gorefield.json`; weekList no | Cataclysm: personajes vía `CNE Change Character` (carga por fases). Cat Patella usa los atlas de Mondaylovania (`image_from`): portar antes Mondaylovania. |
| `gorefield_codes.py` | Pantalla de códigos de Gorefield + vídeos de los códigos de broma | `QE/field/mods/gorefield` | `--force` (rehace `codes.json` y `fp_codes.json`) | — | `fp_codes.json` (canción Test); weekList no | `data/codes.json` solo se crea si falta: **lo edita el usuario**. Vídeos (~240 MB) a `assets/videos/gorefield_codes/`. |
| `dustin.py` | Thermal Shock, Cornered, Perseverance, Broken Reality + comunes de Dustin' | `QE/dustin/mods/dustin` | `--only=a,b`, `--screen-scale <f>` | Pillow, ffmpeg, `codename`, `texture_fit` | stageList, characterList; `fp_dustin.json`; weekList no | Usa `charts/hard.json`, no las variantes "Final Hours". |
| `gaster_shop.py` | Tienda de Gaster (imágenes, música, sonidos, fuentes) y diálogos de nuestras tiendas | `QE/dustin/mods/dustin` | `--dialogues` (solo escribe los diálogos) | ffmpeg de Krita | — | Salidas en `assets/shared/` (`images/gaster_shop/`, `sounds/gaster_shop/` con `key_get` montado aquí, `data/gaster_shop/<tienda>.json`) y `assets/fonts/`. Diálogos en inglés, dentro del script (`DIALOGUES`). |
| `ourple.py` | Lore, Midnight, Dismantle, Terminated, Bite (Vs Ourple Guy) + HUD pixel común (flechas 14 px a 4×5, calificaciones `ourpleUI/`, barras, fuentes, shaders `ourple-mosaic` y `ourple-crtmatrix`) | `QE/ourple` | nombres de canción sueltos (`python tools/ports/ourple.py lore bite`); sin nombres, las 5 | Pillow | weekList (`fp_ourple`), stageList, characterList; `fp_ourple.json` (conserva las que ya tenía) | Idempotente. Personajes con prefijo `ourple-` (borra los JSON viejos sin prefijo de `assets/` y de `export/`). Adapta los Lua del mod a Psych 1.0 (clases, `camFollowPos`, rutas `ourple/`); arreglos por canción en `STAGE_FIXES`/`SCRIPT_FIXES`. Sin las versiones `-png`. |
| `bikini_horrors.py` | Powerscaling, Paracetamol, Rempalago, Trick or Trouble, SteamUnlocked (Bikini Horrors, Codename) + comunes del mod (HUD, pausa, game over, fuentes, shaders, piel `rempalago`) | `QE/sponge/mods/bikini-horrors` | `--only=a,b`, `--register` (listas y semana) | Pillow, ffmpeg, `codename`, `texture_fit` | con `--register`: weekList (`fp_bikini_horrors`), stageList, characterList | Configuración de cada canción en `data/<canción>/bikini.json`. Atlas en carpeta (`sprite="x/y"` con `1.xml`, `2.xml`...) → `y_1`, `y_2`... `chart_pre` por canción (Rempalago: notas de 6 teclas como "Extra Lane", Mattpants como "GF Sing"). `lazy_chars`: "Change Character" como "Bikini Change Character" (sin precarga, `LazyCharacters`). Poses `<char name>` del escenario → bikini.json "poses" y "cnScales". Para portar otra canción del mod, ver `docs/SONG_PORTS.md`. |
| `codename.py` | Módulo: conversor común Codename -> Psych 1.0 (charts con varios BPM y strumlines, escenarios y personajes XML, cantantes extra, audio a OGG Vorbis, vídeo a 720p60) | — | variables de entorno `FFMPEG` / `FFPROBE` para otro ffmpeg | `texture_fit` | `add_to_list` | Lo usan hakurei, gorefield y dustin. |
| `texture_fit.py` | Módulo: reduce atlas hasta la resolución a la que se ven (nunca por debajo; regla del 17/11/2026), Lanczos por fotograma, recorta lo no usado | — | — | Pillow | — | Quien lo usa divide la escala del sprite entre el factor. |

## Pruebas

| Script | Qué es |
|---|---|
| `run_songtest.ps1` | Juega una canción entera en botplay con la build debug, con capturas, muerte forzada, pausa, etc. Ver `docs/guides/testing.md`. |
| `run_playtest.ps1` | Prueba jugable automática del overworld (`-playtest`, mundos `zz_demo*`). Ver `docs/guides/testing.md`. No ejecutarla sin permiso del usuario. |

## Lanzadores .bat (raíz)

Ejecutarlos con ruta absoluta desde cmd/PowerShell (desde Git Bash fallan los nombres relativos).

| Archivo | Qué hace |
|---|---|
| `check-dependencies.bat` | Comprueba/instala Git, Haxe y VS C++ y crea/rellena `.haxelib/` con versiones exactas. |
| `run.bat` | Compila en debug y abre el juego (`lime test windows -debug`, con `HAXELIB_PATH` local). |
| `build-release.bat` | Compila release (`export/release/windows/bin/`). |
| `clean.bat` | Borra `export/` (pide confirmación). |
| `play.bat [args]` | Abre el exe ya compilado (debug, si no release) con `start /D` en su carpeta. No compila. |
| `play-song.bat <canción>` | `play.bat -song <canción>`: directo a una canción; al acabar, Freeplay. |
| `run-world.bat [mundo]` | `play.bat -overworld [mundo]`: directo a un mapa. |
| `run-editor.bat [mundo]` | `play.bat -overworld-editor [mundo]`: directo al editor del overworld. |
| `sync-overworlds.bat` | Copia los mundos de `export/*/.../overworlds/` al repo (respaldo del doble guardado del editor). |
| `sync-overworld-art.bat` | Copia `assets/shared/images/overworld/` a las builds (probar arte sin recompilar). |

`tests/*.bat` son atajos de doble clic sobre estos lanzadores (`test-<canción>.bat`, `test-world1.bat`, `edit-world1.bat`, `test-danmaku.bat`, `test-extras.bat`...).
