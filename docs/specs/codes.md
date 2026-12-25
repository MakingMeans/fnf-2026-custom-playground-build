# Pantalla de códigos

> Estado: hecho, pendiente de la prueba del usuario · Última revisión: 20/12/2026
> Detalle de la pantalla: `docs/SONG_PORTS.md`, sección "Pantalla de códigos"

Opción **codes** del menú principal: se escribe un código y, si existe, hace algo (dar EXP, una llave, desbloquear
una canción, enseñar imágenes o vídeos, un mensaje). La presentación es la del menú de códigos de Gorefield; los
efectos son nuestros y están en un JSON.

Desde el 19/12/2026, los códigos se consiguen con **notas** que se ganan en el mapa, y los de antes se quitaron (decisión del usuario).

**Cada nota es de una de las seis almas humanas que Raymond ya tenía** (decisión suya, 25/12/2026): cuenta sus últimos momentos, en el sitio donde perdió y cedió, y lleva el código al dorso. Tienen que
ser seis como mínimo, una por color. Los textos (`text` de `codes.json`) son míos, de ejemplo. Quién era cada una: `docs/HISTORIA.md`, sección 5b.

## Archivos

| Archivo | Papel |
|---|---|
| `source/states/CodesState.hx` | La pantalla (panel con pestaña, cuadro con cursor, ENTER, temblor rojo al fallar, hoja de códigos, tele, fondo con glow y warp). Formato del JSON en su cabecera. `lockedCodeSongs()`, `unlockCodeSong()`, `gottenCodes()`, `codeSongs()`, `notes()`, `findNote()` |
| `source/states/OverworldState.hx`, `source/substates/ItemGetSubState.hx` | Al volver de una canción con todas las estrellas, dan la nota del nodo (`OverworldData.waitingNote`) y enseñan su cuadro |
| `source/states/MainMenuState.hx` | Opción `codes` |
| `source/states/FreeplayState.hx` | Esconde las canciones de `CodesState.lockedCodeSongs()` |
| `assets/base_game/shared/data/codes.json` | Los códigos y su acción |
| `assets/videos/gorefield_codes/`, `assets/base_game/shared/images/gorefield_codes/easter/` | Los 23 vídeos (~240 MB) y las imágenes de los códigos del mod: **ya no los usa ninguno** |
| `assets/shared/music/codes.ogg` | *Flower Viewing Mound ~ Higan Retour* (TH09), en fundido |
| `tools/ports/gorefield_codes.py` | Copia del mod los archivos; no sobrescribe `codes.json` sin `--force` |

## Datos

`soul` y `text`: de quién es la nota (`backend/Souls`) y lo que cuenta, en siete renglones de 41 letras como mucho; `says`, lo que contesta esa alma con la carta JOKER (`souls.md`). Acciones de un código: `exp`, `key`, `song`, `image` (una o una lista seguida), `video` (pantalla completa, música
callada, ENTER/ESC lo cortan), `message`; `warning` = aviso antes (OK / ESC). Con `song`, `play: true` la abre en el momento.
`note: true`: el código solo vale con su nota. Partida: `gottenCodes`, `codeSongs`, `codeNotes` (notas encontradas).

## Códigos

| Código | Alma | Nota | Qué hace |
|---|---|---|---|
| PIPIPI CRIES | Justice | Superar Let There Be Light (W13, `castillo-final`) | Abre PoPiPo en Freeplay y empieza a jugarla |
| ALREADY TAKEN | Kindness | Superar Your Reality (W2, `w2-2`) | Abre Spoken For en Freeplay y empieza a jugarla (se quedó sin nodo al rehacer W1) |
| NOT A ROBOT | Integrity | Superar Machine Love (W3, `w3-5`) | Abre Human en Freeplay y empieza a jugarla (se quedó sin castillo en W2) |
| BLUE SCREEN | Perseverance | Superar Fatality (W9, `castillo`) | Abre Glitcher (VS Hex) |
| CHOMASTERED | Bravery | Superar Scarlet (W2X, `x2-4`) | Abre Choma (Indie Cross). Texto mío |
| TEAL TWINTAILS | Patience | Superar Weathergirl (W1, `w1-4`) | Abre Miku, que estaba en ese nodo. Texto mío |

## Comportamiento

- Los dos códigos del TASK KILLER (`ARG_SYBER_XXXX` y `VERIFY_BUILD_XXXX`) no están en `codes.json`: salen de la partida y no se apuntan en la hoja (`specs/task-killer.md`).
- La nota **no es un objeto**: no ocupa sitio en el inventario. En el menú previo del nodo sale como "A strange note" y, al ganarla, se abre en el mapa (`substates/SoulNoteSubState`).
- Se releen en el inventario: KEY ITEMS, «Soul Notes (n/6)», READ; con izquierda y derecha se pasa de una a otra. Una nota sin `soul` sale en el cuadro de antes (`ItemGetSubState`).
- Desde ese momento el código está escrito en la hoja de la pantalla de códigos; después de usarlo se ve más claro.
- Escribirlo **sin tener la nota** no hace nada: sale "You, as a player, shouldn't know about that...".
- La canción de un código no sale en Freeplay ("? ? ?") hasta usarlo una vez; después se queda abierta.

**Un código nuevo**: su entrada en `codes.json` con `note: true` y el campo `note` del nodo (en el editor, casilla «Estrellas»: `nota PIPIPI CRIES`). `-check-worlds` avisa si no casan.

## Cómo se prueba

`-codes [-codes-try <código>]`: lo escribe y envía solo. Sin `-mute` no toca la partida (`CodesState.dryRun`); con `-mute`, que ya juega con una copia, lo hace
todo, también entrar en la canción. `-codes-try -` abre la hoja y `-notes "PIPIPI CRIES"` da la nota. También, `-mainmenu`.

## Historial

| Fecha | Cambio |
|---|---|
| 25/12/2026 | La nota sale al superar la canción, sin pedir sus estrellas; debajo queda lo que contestó el alma |
| 25/12/2026 | Cada nota, de una de las seis almas, con lo que le pasó |
| 05/12/2026 | Pantalla de códigos; después, códigos de vídeo e imagen del mod y CHART = vídeo |
| 23/12/2026 | BLUE SCREEN (W9), CHOMASTERED (W2X) y TEAL TWINTAILS (W1); PIPIPI CRIES pasa a W13 |
| 21/12/2026 | ALREADY TAKEN (W2) y NOT A ROBOT (W3) |
| 19/12/2026 | Fuera todos los códigos de antes (4 nuestros y 28 del mod) y `fp_codes`; notas que se ganan en el mapa, PIPIPI CRIES y el mensaje de no tenerla |
