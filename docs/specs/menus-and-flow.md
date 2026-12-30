# Flujo de pantallas, menús y música

> Estado: hecho, pendiente de la prueba del usuario · Última revisión: 14/12/2026

Cómo se pasa de una pantalla a otra y qué música suena en cada una. La portada, el menú principal y los logros por dentro: `title-and-menu.md`.

## Flujo

```
TitleState ──▶ MainMenuState ─┬─ Story Mode ──▶ OverworldState (DEFAULT_WORLD o la posición guardada)
                              │                    ├─ nivel ──▶ PreSongSubState ──▶ (DanmakuSelectState ──▶ DanmakuState, la primera vez, si lo tiene) ──▶ PlayState ──▶ mapa
                              │                    ├─ interruptor, o castillo de un key item la primera vez ──▶ PlatformState ──▶ mapa (y el menú de ese castillo)
                              │                    ├─ tienda ──▶ ShopState (──▶ el duelo, en PlayState, o TetoQuizState ──▶ tienda) ──▶ mapa
                              │                    ├─ inventario y tutorial: encima del mapa (InventorySubState, OverworldTutorialSubState)
                              │                    └─ ESC ──▶ MainMenuState (menuFromMap: BACK/Story vuelven al mapa)
                              ├─ Freeplay ──▶ PlayState ──▶ Freeplay
                              ├─ Codes ──▶ CodesState
                              ├─ Extras ──▶ ExtrasState ──▶ DanmakuSelectState ──▶ DanmakuState ──▶ Extras
                              ├─ Achievements ──▶ AchievementsMenuState (sin fundido, como la portada)
                              └─ Mods, Credits, Options y, con la tecla de depuración, los editores (MasterEditorMenu: Overworld Editor)
```

- Sin `world1.json` Story Mode abriría el `StoryMenuState` de Psych.
- ESC en el menú principal hace lo mismo que la opción EXIT; ya no repite la intro (salvo `menuFromMap`, que vuelve al mapa). EXIT pregunta y cierra el juego: `title-and-menu.md`.
- La primera vez que se entra al mapa sale el tutorial (`overworldTutorial`; `cards.md`).
- Recién abierto el juego, BF sale del nodo guardado (`overworldPosition`) o del inicial.
- Desde una canción del mapa: fin, pausa (Exit) y game over vuelven al mapa (`backToOverworld`), no a Freeplay.
  `OverworldState.fromOverworld` marca que se vino del mapa; Freeplay, Story, editores y ChartingState lo limpian.

## Freeplay

Desde el 18/12/2026, al estilo de Hakurei II: primero el mod (carrusel), luego la canción (tabla). Todo, en
`specs/freeplay.md`.
- Las canciones de niveles aún cerrados en la partida, los remixes sin superar su normal (`OverworldData.lockedSongs()`) y las de códigos sin conseguir
  (`CodesState.lockedCodeSongs()`) salen como «? ? ?». Las que no son de ningún nivel salen siempre.
- Una sola dificultad: Hard (`Difficulty.defaultList = ['Hard']`; carga `<song>-hard.json` o el chart base).
- Sonidos de Touhou 11 al moverse y salida de Mario's Madness al elegir (`sounds/freeplay/start`): destello, zoom y fundido en 3 s.
- Semanas ocultas en Story (`hideStoryMode`) solo para Freeplay: `world1`, `test_levels`, `fp_*`.

## Canciones: entrada y pausa

- Sin cuenta atrás en ninguna canción (se conserva su tiempo y `onCountdownTick`); en su lugar, rótulo `SongCard`
  con estilo por canción en `data/<canción>/songcard.json` (ver `docs/SONG_PORTS.md`).
- Pausas propias por canción vía `PlayState.pauseMenuFactory` (Mario, Sonic, World of Chaos, Undertale, Gorefield).
- Game over propios vía `GameOverSubstate.custom`.
- Opciones > Controles: además de NOTES, la sección 6 KEYS (`note6k_*`, S D F J K L por defecto) para las canciones de 6
  teclas (Rempalago); las 4 de siempre siguen con sus teclas. Detalle: `engine-changes.md` (Controles).

## Música

| Pantalla | Música | Archivo |
|---|---|---|
| Título y menús | *Awakening of the Earth Spirits* (TH11) | `music/freakyMenu.ogg` (154 BPM desde el milisegundo 0, en compases de 3: `MenuBeat`) |
| Mapas | Por mundo (ver `worlds.md`) | `music/overworld/<mundo>.ogg` |
| Códigos | *Higan Retour* (TH09) | `music/codes.ogg` |
| Opciones | *The Sky Where Cherry Blossoms Flutter Down* (TH16) | `music/options.ogg` |
| Danmaku | La de cada nivel (hoy, *Lunate Elf*, TH06) | `music/danmaku/<id>.ogg` |
| Tienda de Gaster | La del mod | `music/gaster_shop` |

- Toda la música de Touhou sale de los juegos del usuario (`touhou_music.py`). Nunca descargar música.
- Bucles: `music/loops.json` (punto de bucle en ms) y `backend/MusicLoops.hx` lo aplica a cualquier música. `music/starts.json` es el silencio de delante que se salta al empezar un tema del mapa (él, 30/12/2026: el de W5 llevaba 2,8 s); lo mide `python tools/music_starts.py`, que hay que repetir al cambiar una de esas músicas.
- `MainMenuState.ensureMenuMusic()` vuelve a poner `freakyMenu` al volver al menú si sonaba otra.
- `OptionsState.ensureMusic()` pone la de las opciones al entrar (desde el menú, la pausa o la pantalla de retardo) y al acabar la muestra de
  «Pause Music». En la pantalla de retardo sigue sonando `offsetSong`. Al volver a una canción desde la pausa, la canción empieza de nuevo.
- Al volver al mapa no suena `freakyMenu`: el mapa pone la suya en fundido.

## Invariantes

- Lo que ve el jugador, en inglés.
- `-mute` solo vale en arranques directos y no se guarda.
