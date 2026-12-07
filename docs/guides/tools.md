# Herramientas (tools/)

Scripts que generan los mapas del overworld, el arte del minijuego danmaku y la música, e importan canciones de otros mods.
Se ejecutan desde la raíz del repo (`python tools/<script>.py`); casi todos son idempotentes. Detalle de cada port en `docs/SONG_PORTS.md`.

## Reglas

- La carpeta de mods `C:/Users/david/Downloads/QsychEngine2.0/QsychEngine2.0/` (abajo `QE/`) es **de solo lectura**: los scripts solo leen de ella.
- Un mundo editado a mano o guardado desde el editor no se regenera: los generadores lo detectan (`edited_by_hand()`: el JSON no es idéntico al que escribirían) y se niegan salvo con `--force`. **`world1.json` lo editó el usuario: no regenerarlo nunca**, ni con `--force`; se cambia a mano o en el editor.
- Compilar no borra archivos viejos de `export/`: al borrar o renombrar un asset, borrarlo también de `export/{debug,release}/windows/bin/assets/`.
- La build no lee atlas **nuevos** de `assets/` sin recompilar. Los scripts que copian a `export/*/windows/bin/assets` sirven para probar sin compilar lo que ya existía (JSON, sonidos, atlas reemplazados).
- ffmpeg: solo existe el de Krita, `C:/Program Files/Krita (x64)/bin/ffmpeg.exe` (codificador Vorbis nativo: solo estéreo). No se pueden instalar paquetes de Python nuevos.
- Dependencias de Python ya instaladas: Pillow, numpy, scipy.

## Mapas del overworld

Todos escriben en `assets/shared/...`. "Copia a builds" = copia lo generado a `export/{debug,release}/windows/bin/assets/shared` si existen.

| Script | Qué genera | Entradas | Salidas | Flags | Deps | Copia a builds | Cuidado |
|---|---|---|---|---|---|---|---|
| `build_world1.py` | Mundo 1 (`world1`): grafo + terreno en tiles 8x8 + decorados | `art/overworld_source/smw_overworld_tiles.png`, `QE/mamami/assets` (`warpzone/1/bg1.png`, peces, sonidos) | `overworlds/world1.json`; `images/overworld/world1/` (tiles, props, ladder, fish); `backgrounds/world1_sea`; `overworld/level_dot`, `key_door`, `gaster_door`, `gb_void`; `sounds/overworld/{move,unlock,enter,wrong,back}` | `[preview.png]`, `--dry-run` (solo vista previa), `--force` | Pillow, numpy | sí (JSON, `world1/`, mar, atlas de nodos) | **No ejecutar sin `--dry-run`**: world1 está editado por el usuario. No toca `smw_feather_get.ogg` (ajustado a mano) ni la música (es de Touhou). Lo importan como módulo `build_world2`, `world_kit`, `build_star_world` y `build_prototypes` (eso no regenera nada). |
| `build_world0.py` | Mundo principal (`world0`): el hub de MM alargado con 10 tuberías grises | `QE/mamami/assets/images/warpzone/0` (`world.png`, `water_hub`), `.../music/warpzone/0.ogg` | `overworlds/world0.json`, `images/overworld/world0/tiles.*`, `backgrounds/hub_water.*`, `music/overworld/world0.ogg` (solo si falta) | `[preview.png]`, `--dry-run`, `--force` | Pillow, numpy, scipy | sí | Borra las 4 tuberías dibujadas del mod y los decorados que pisan tuberías y caminos (con sus trozos sueltos). Meseta alargada con dos tramos repetidos (`REPEAT`, `EXTRA`). Respeta un world0.json editado salvo `--force`. |
| `build_world2.py` | W2, el desierto (`world2`), según el boceto del usuario | `world_kit.py` (paleta `desert`), `props/smw_desert`, `QE/mamami/.../music/warpzone/1.ogg` | `overworlds/world2.json`, `images/overworld/world2/tiles.*`, `music/overworld/world2.ogg` (solo si falta) | `[preview.png]`, `--dry-run`, `--force` | Pillow, numpy | sí | Respeta un world2.json editado salvo `--force`. Curvas del anillo con `corner()`; el puente de tablones lo dibuja `World.bridge`. |
| `build_world4.py` | W4, el bosque (`world4`; antes `build_world2.py`/`world2`) | lo de world1 + `images/overworld/props/` (`mm_forest`, `smw_forest`), `QE/mamami/.../warpzone/2.ogg` | `overworlds/world4.json`, `images/overworld/world4/tiles.*`, `music/overworld/world4.ogg` (solo si falta) | `[preview.png]`, `--dry-run`, `--force` | Pillow, numpy | sí (JSON, `world4/`, música) | Respeta un world4.json editado salvo `--force`. La música buena es la de Touhou. |
| `build_world3.py` | W3, el subterráneo (`world3`), según el boceto del usuario | `world_kit.py` (paleta `cave`), `props/smw_cave`, `props/mm_pipes`, `QE/mamami/.../music/warpzone/4.ogg` | `overworlds/world3.json`, `images/overworld/world3/tiles.*`, `backgrounds/cave_dark.*`, `music/overworld/world3.ogg` (solo si falta) | `[preview.png]`, `--dry-run`, `--force` | Pillow, numpy, scipy | sí | Respeta un world3.json editado salvo `--force`. Puentes de tablones con `World.bridge`; caminos de la columna derecha con `rounded()`. Un fondo o tiles nuevos necesitan recompilar (manifiesto de assets). |
| `build_worlds.py` | **Obsoleto, no ejecutar** (escribiría world3-7 encima de los nuevos): los mundos 3 a 7 de antes (nieve, desierto, subterráneo, fortaleza, lava) | `world_kit.py`, `props/`, `QE/mamami/assets/music/warpzone/{2B,1,0,4,5}.ogg` | `overworlds/worldN.json`, `images/overworld/worldN/tiles.*`, `music/overworld/worldN.ogg` (solo si falta) | `[world3 ...]` (sin nombres = los cinco), `--preview=<carpeta>`, `--dry-run`, `--force` | Pillow, numpy | sí (JSON, tiles, fondo, música) | Salta (con aviso) los mundos editados salvo `--force`. |
| `world_kit.py` | Módulo (no se ejecuta): clase de mundo con terreno por capas (el alto del acantilado puede ser una función de x; una tierra que sigue fuera del mapa no lleva contorno en el borde), puentes de tablones en cualquier línea (`bridge()`; sus colores `WOOD_*` son el terreno `BRIDGE` de `OverworldTerrain.hx`), decorados de `props/`, grafo, `edited_by_hand()`, `write()` | `build_world1` | — | — | Pillow, numpy (scipy para `bridge()`) | (lo hace `write()`) | `PALETTES` debe coincidir con `GROUND_COLORS`/`CLIFF_COLORS` de `source/backend/OverworldTerrain.hx` (carreteras automáticas). |
| `world_preview.py` | Vista previa de un mundo tal como se ve en el juego (todo abierto, sin llaves, escala x3) | el juego compilado en debug | `art/world_previews/<mundo>.png` | `<mundo> [...]` | Pillow | no (usa una copia `zz_<mundo>.json` en la build y la borra) | Las vistas previas de los `build_worldN.py` son aproximadas (caminos en línea); las de `art/world_previews/` salen de aquí. |
| `build_star_world.py` | **Obsoleto, no ejecutar** (star_world se borró el 07/12/2026): mundo de las estrellas (`star_world`, Star Road de MM) | `QE/mamami/assets/images/warpzone/3`, `.../music/warpzone/3.ogg` | `overworlds/star_world.json`, `images/overworld/star_world/` (tiles, props), `backgrounds/star_sky`, `music/overworld/star_world.ogg` (solo si falta) | `[preview.png]`, `--dry-run`, `--force` | Pillow, numpy | sí | Música real = Touhou (`touhou_music.py`). |
| `build_pilot_island.py` | Isla de muestra `pilot_island` (836 tiles SMW, sin niveles) | `art/overworld_source/smw_overworld_tiles.png`, atlas `og_mario/overworld_tiles` | `overworlds/pilot_island.json`, `backgrounds/smw_sea` | `[preview.png]` | Pillow | no | Sin protección contra ediciones: sobrescribe siempre. |
| `build_props.py` | Biblioteca de decorados enteros para el editor (paleta) | hoja SMW del repo, `QE/mamami/assets/images/warpzone` | `images/overworld/props/<tema>.png/.xml` (smw_green/forest/snow/desert/cave, mm_forest/star/fortress/castle/pipes) | `[hoja_de_contactos.png]` | Pillow, numpy, scipy | no | Atlas nuevos: hay que recompilar para verlos. |
| `build_prototypes.py` | Solo imágenes de prototipos de mundos (no jugables) | `build_world1`, `props/`, `QE/mamami/.../warpzone` | `<carpeta>/<prototipo>.png` y `prototipos.png` (la carpeta usada fue `art/world_prototypes/`) | `<carpeta_de_salida>` (por defecto `.`) | Pillow, numpy | no | |
| `build_node_sprites.py` | Atlas de nodos SMW: casa de Yoshi, casa, `smw_castle` (torre con cartel `lN`/`rN`), `smw_bowser_castle`, interruptores, estrella, tubería, puerta, niveles de tierra... | atlas `og_mario/level_tiles` y `level_blocks`, `art/overworld_source/smw_level_tiles.png` | `images/overworld/nodes/<nombre>.png/.xml` | — | Pillow | sí (reemplaza `nodes/` entero) | Ninguna animación puede ser prefijo de otra (el script lo comprueba). Borra `smw_boss_castle`. |
| `slice_tileset.py` | Trocea una hoja ripeada en atlas Sparrow limpio y sin duplicados (`tileNNNN`) | cualquier PNG (`art/overworld_source/`) | `<out>/<nombre>.png/.xml` (p. ej. `images/overworld/og_mario`) | `--tile N`, `--block N`, `--spacing N`, `--margin N`, `--bg RRGGBB`, `--keep-bg`, `--crop x,y,w,h`, `--exclude x,y,w,h` (repetible), `--columns N`, `--ground`, `--out DIR` | Pillow | no | Uso: `python tools/slice_tileset.py <in.png> <nombre> [opciones]`. |

## Minijuego danmaku

| Script | Qué genera | Entradas | Salidas | Deps | Copia a builds | Cuidado |
|---|---|---|---|---|---|---|
| `build_danmaku.py` | Atlas del minijuego (balas, objetos, micrófono, hitbox, jefes, enemigos, HUD), botón EXTRAS del menú, sonidos sintetizados de reserva | por código (jefes y enemigos antiguos en `danmaku_pixel.py`, con el estilo de ToD; hitbox y aspas como las de ToD); las balas, los objetos, los disparos de BF y los enemigos de ToD, de `art/tales_of_danmaku/bullets/`, `items/` y `enemies/` (recoloreando los colores que faltan) | `images/danmaku/sprites.*`; `assets/base_game/shared/images/mainmenu/menu_extras.*`; `sounds/danmaku/*.ogg` (solo si faltan) | Pillow, numpy, ffmpeg de Krita | sí | Los jefes (`data/danmaku/<jefe>.json`) se escriben a mano, no aquí. |
| `ports/tales_of_danmaku.py` | Marco, fondos de campo y de cartas por castillo, viñeta, gemas, fuentes (diseño de Touhou Tales of Danmaku, MIT) | `art/tales_of_danmaku/` (copia de las piezas + LICENSE; no hace falta el repo) | `images/danmaku/frame.png`, `fields/<campo>.png`, `spells/<campo>.png`, `spell_vignette.png`, `gems/{life,bomb}.png`; `assets/fonts/sburbits.ttf`, `PressStart2P-Regular.ttf`; `sounds/danmaku/menu_pause, menu_move, menu_select, gameover.ogg` | Pillow, numpy, ffmpeg de Krita | sí | Campos sin fondo propio se recolorean con un degradado. |
| `ports/touhou_sfx.py` | Efectos del danmaku sacados de Touhou 10 | `~/Documents/Touhou Lib/Touhou Danmakus/TH10 ~ Mountain of Faith/th10.dat` (copia del usuario) | `sounds/danmaku/<nombre>.ogg` (14: shot, graze, bomb, spell...; los de los menús son de ToD) | `thdat.py`, ffmpeg de Krita | sí | Sustituye a los sintetizados de `build_danmaku.py`. |

## Música

| Script | Qué hace | Entradas | Salidas | Flags | Deps | Copia a builds |
|---|---|---|---|---|---|---|
| `ports/touhou_music.py` | Saca pistas (intro + bucle) de los Touhou del usuario, normaliza a -16 dB de media (pico máx. -0,5 dB) y escribe el punto de bucle | `~/Documents/Touhou Lib/Touhou Danmakus/TH07..TH11` (`thbgm.dat` + `thbgm.fmt`/`musiccmt.txt` dentro del `.dat`) | `music/overworld/{world1,world2,star_world}.ogg`, `music/freakyMenu.ogg`, `music/codes.ogg`, `music/danmaku/<jefe>.ogg` (conch, sentinel, metronome, turntable, crystal, amp, drum, maestro); `music/loops.json` (lo lee `backend/MusicLoops.hx`) | `--force` (sin él no rehace las que ya están en `loops.json`) | `thdat.py`, ffmpeg de Krita | sí (+ `loops.json`) |
| `ports/thdat.py` | Módulo: lector de `.dat` de Touhou 7-11 (PBG4, PBGZ, THA1; formato de thtk) | — | — | — | ninguna | — |

`freakyMenu` es TH11 n.º 1 a 77 BPM: si se cambia, revisar el offset de `assets/shared/images/gfDanceTitle.json`.

## Ports de canciones

Todos: primer argumento opcional = carpeta del mod (por defecto la indicada); escriben en `assets/base_game/shared/...` (chart en `data/<canción>/`, `characters/`, `stages/`, `images/`) y audio en `assets/base_game/songs/<canción>/`; ninguno copia a `export/` (hay que recompilar). La lógica va en Haxe (`source/states/stages/...`), no la escriben ellos. Columna "Listas": qué registra en `assets/shared/{weeks/weekList.txt, data/stageList.txt, data/characterList.txt}`.

| Script | Canciones / qué importa | Origen por defecto | Flags | Deps | Listas y semana | Notas |
|---|---|---|---|---|---|---|
| `yararara.py` | yararara (3 vídeos, zombis, eventos como scripts de la canción) | `QE/teto1/mods/YARARARA` | — | ninguna | weekList (`world1`), stageList, characterList | Vídeos a `assets/videos/yararara/`. Escribe `intro-sync.hx` y quita el `playVideo` del segundo 0. |
| `mario_madness.py` | Last Course, Bad Day, Golden Land, No Party + pausa de MM, sonidos de Freeplay | `QE/mamami/assets` | `--only=<canción>`, `--pause` (solo la pausa), `--fonts=<carpeta>` | Pillow, red | stageList, characterList; semanas `world1.json` y `fp_mario_madness.json` (la crea si falta); weekList a mano | Descarga las fuentes (mariones, mario2...) del repo GitHub del mod si no las da `--fonts`. También `assets/shared/sounds/freeplay/`. |
| `sonic_exe.py` | chaos, endless-us, endless-jp, found-you + pausa Sonic | `QE/sanic` (lee recursos de dentro de `Vs Sonic.exe` y rehace `.webp` recortadas con `image_trims.json`) | `--only=a,b`, `--pause` | Pillow, numpy | stageList, characterList; `world1.json` (chaos, endless-us), `fp_sonic_exe.json` (la crea); weekList a mano | Convierte offsets de flixel-animate a flxanimate (`convert_atlas_offsets`). Lo importa `prey.py`. |
| `prey.py` | Prey (runner): deduce los suelos de las imágenes (`data/prey/floors.json`), extrae 2 shaders del exe | `QE/sanic` (carpeta `STARVED`) | `--debug-floors=<carpeta>` (dibuja el perfil sobre cada suelo) | Pillow, numpy, `sonic_exe.py` | **no toca ninguna lista**: imprime al final lo que hay que añadir | |
| `world_of_chaos.py` | world of chaos (Codename -> psych_v1, eventos `WoC <nombre>`, personajes XML -> JSON) | `QE/clubpe` | — | Pillow | stageList, characterList; añade a `world1.json` | Independiente de `codename.py` (no se toca). |
| `hakurei.py` | Hakurei II (texturas reducidas, vídeo a 720p60, fuente Airnt) | `QE/hakurei` | `--screen-scale <f>` (1 = 1280x720; 1.5 = 1080p) | Pillow, ffmpeg, `codename`, `texture_fit` | stageList, characterList; `fp_hakurei.json`; weekList no | Escribe `data/hakurei-ii/textures.json` (lo lee el escenario). |
| `gorefield.py` | Ultra Field, Mondaylovania, Cataclysm + piezas comunes Gorefield | `QE/field/mods/gorefield` | `--only=ultra-field\|mondaylovania\|cataclysm`, `--screen-scale <f>` | Pillow, ffmpeg, `codename`, `texture_fit` | stageList, characterList; `fp_gorefield.json`; weekList no | Cataclysm: personajes vía `CNE Change Character` (carga por fases). |
| `gorefield_codes.py` | Pantalla de códigos de Gorefield + botón `codes` del menú + vídeos de los códigos de broma | `QE/field/mods/gorefield` | `--force` (rehace `codes.json` y `fp_codes.json`) | Pillow | `fp_codes.json` (canción Test); weekList no | `data/codes.json` solo se crea si falta: **lo edita el usuario**. Vídeos (~240 MB) a `assets/videos/gorefield_codes/`. |
| `dustin.py` | Thermal Shock, Cornered, Perseverance, Broken Reality + comunes de Dustin' | `QE/dustin/mods/dustin` | `--only=a,b`, `--screen-scale <f>` | Pillow, ffmpeg, `codename`, `texture_fit` | stageList, characterList; `fp_dustin.json`; weekList no | Usa `charts/hard.json`, no las variantes "Final Hours". |
| `gaster_shop.py` | Tienda de Gaster (imágenes, música, sonidos, fuentes) y diálogos de nuestras tiendas | `QE/dustin/mods/dustin` | `--dialogues` (solo escribe los diálogos) | ffmpeg de Krita | — | Salidas en `assets/shared/` (`images/gaster_shop/`, `sounds/gaster_shop/` con `key_get` montado aquí, `data/gaster_shop/<tienda>.json`) y `assets/fonts/`. Diálogos en inglés, dentro del script (`DIALOGUES`). |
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

`tests/*.bat` son atajos de doble clic sobre estos lanzadores (`test-<canción>.bat`, `test-world1.bat`, `edit-world1.bat`, `test-danmaku.bat`, `test-extras.bat`, `test-pilot-island.bat`...).
