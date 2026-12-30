# Menú de pausa (al estilo de Touhou 11)

> Estado: hecho, pendiente de la prueba del usuario · Última revisión: 22/12/2026 (la pausa del danmaku reutiliza este atlas)

La pausa de siempre (la de Psych, la de las canciones que no traen pausa propia) con el aspecto de la de *Touhou 11 ~
Subterranean Animism* con el parche en inglés, que el usuario mandó en una captura. Tiene las mismas opciones que la de
Psych, y los sonidos son los de Touhou 11. Se pidió el 20/12/2026 para antes de la release.

## Archivos

| Archivo | Papel |
|---|---|
| `source/substates/PauseSubState.hx` | La pausa: opciones de Psych, dibujos de `pause/th11` y sonidos `touhou/*` |
| `assets/shared/images/pause/th11.png` / `.xml` | Atlas Sparrow: el óvalo, el título y cada opción (frase y nombre pequeño) |
| `assets/shared/images/pause/th11_danmaku.png` / `.xml` | Segundo atlas, **solo del danmaku** (`DanmakuState`, 22/12/2026): la pausa del danmaku **a escala 0,72** (`dp_oval`, `dp_title`, `dp_resume`, `dp_restart`, `dp_exit`, «Back to Extras» / «Back to the Map»; las letras, dibujadas a ese tamaño), el óvalo rojo, las cinco opciones del game over (a 32 y 16), «Game Over / Severely Wounded» y el nombre de cada nivel. Las canciones no lo cargan y el danmaku ya no necesita `th11`. Desde el 22/12/2026 lleva también `dp_change` / `dp_change_sub` (la fila «Choose Another Heroine / Change Character» de la pausa del danmaku). Para regenerar **solo** este atlas: `python tools/build_pause_th11.py --solo-danmaku` (`pause/th11`, el de las canciones, no cambia). Ver `specs/danmaku.md`, «Pantallas» |
| `assets/shared/sounds/touhou/pause.ogg` | Sonido al abrir la pausa (`se_pause.wav` de Touhou 11) |
| `tools/build_pause_th11.py` | Genera el atlas (y lo copia a las builds). El óvalo, de `front.anm` de la copia del usuario de `th11.dat` |
| `tools/ports/touhou_menu_sfx.py` | Saca `pause` junto a los demás sonidos de menú de Touhou 11 |

## Comportamiento

- **Aspecto**: el juego se oscurece (negro al 82 %). A la izquierda, el óvalo de hojas de arce de Touhou 11 en su azul.
  Arriba, «Pause Menu» (verde, pequeño) sobre «Suspension». Debajo, cada opción: una frase larga en blanco y su nombre
  de verdad en amarillo pequeño, debajo y un poco a la derecha. Lo elegido se ve claro y lo demás, gris oscuro. Al
  abrirse, todo entra desde un poco a la izquierda.
- **Letras**: las frases y el título van en Gabriola, la letra del parche inglés. Los nombres pequeños van en
  Bahnschrift SemiBold. Las dos son de Windows y van ya dibujadas en el atlas: el juego no lleva esas letras. Si una
  opción no tiene dibujo (una dificultad que no sea Hard), sale en Airnt, la letra de los menús Hakurei II.
- **Opciones**: las de Psych, con las mismas condiciones. Siempre: Resume, Restart Song, Options y Exit to menu (con
  una sola dificultad no sale Change Difficulty). En modo charting se añaden Leave Charting Mode, Skip Time, End Song,
  Toggle Practice Mode y Toggle Botplay. En modo práctica, Skip Time. Con más de cinco, la lista se junta y se encoge.
- **Frases**: las de Touhou 11 tal cual las traduce el parche:
  - Resume = *Cancel this Moratorium* / Return to Game;
  - Restart Song = *Redo from the Beginning* / Give up and Retry;
  - el «Really?» = *Is This Truly Alright?* / Really?, Yes, No.

  Las demás son mías, en el mismo tono:
  - Options = *Adjust the Settings*;
  - Exit to menu = *Leave this Performance* / Exit to Menu (desde el mapa, «Return to the Map»);
  - el resto, en `LINES` de la herramienta.
- **«Really?»**: Restart Song y Exit to menu preguntan antes, como Touhou 11 al reintentar o al volver al título. El
  cursor empieza en Yes, y Esc o No vuelven a la lista.
- **Teclas**: Esc en la lista sigue jugando. Esc en «Really?» o en las dificultades vuelve a la lista. F5 recarga, como
  en Psych.
- **Sonidos** (Touhou 11): `pause` al abrir, `menu_select` al mover, `menu_ok` al aceptar, `menu_cancel` al seguir
  jugando o volver y `menu_invalid` si falla el chart de otra dificultad. La música de pausa es la de las opciones,
  como en Psych.
- **Información**: arriba a la derecha, como en Psych, la canción (Airnt), la dificultad y «Blueballed: N» (Eurostile,
  amarillo). Si toca, «PRACTICE MODE» y, abajo, «CHARTING MODE».

## Invariantes (no romper)

- Las pausas propias de cada mod (`pauseMenuFactory`: Mario, Sonic, WoC, Gorefield, Dustin, Hakurei, DDTO, Bikini) no se tocan. A la de Mario's Madness se le quitó su «Botplay», que salía en Freeplay (él, 29/12/2026): en ninguna pausa hay ya nada que pase la canción solo (Toggle Practice Mode y Toggle Botplay de Psych, solo en modo charting). A la de DDTO se le quitó su «Practice Mode» (él, 27/12/2026): era la única que lo tenía y, desde el mapa, dejaba ganar el nodo con sus estrellas sin poder morir.
- `openOptions()`, `exitToMenu()`, `restartSong()` y `songName` siguen estáticos: los usan las pausas propias, los
  escenarios, Lua y `SongTester`.
- Lo que ve el jugador, en inglés. Los dibujos se rehacen con `tools/build_pause_th11.py`, nunca a mano.

## Cómo se prueba

- `powershell -File tools/run_songtest.ps1 -Song lo-fight -Out <carpeta> -Extra "-pause 8"`: captura de la pausa abierta.
- Con `-Extra "-pause 8 -pauseconfirm"`: la captura de «Really?» (la de Restart Song).

## Historial

| Fecha | Cambio |
|---|---|
| 22/12/2026 | `th11_danmaku` gana `dp_change`; `build_pause_th11.py --solo-danmaku` regenera solo ese atlas (el de las canciones no se toca) |
| 22/12/2026 | `tools/build_pause_th11.py` genera también `pause/th11_danmaku` para la pausa y el game over del danmaku; el atlas de las canciones no cambia |
| 20/12/2026 | Hecha sobre la captura del usuario (Touhou 11 con el parche inglés), en alta, con las opciones de Psych y los sonidos de Touhou 11 |
