# Pantalla de códigos

> Estado: hecho, pendiente de la prueba del usuario · Última revisión: 26/12/2026
> Detalle de la pantalla: `docs/SONG_PORTS.md`, sección "Pantalla de códigos"

Opción **codes** del menú principal: se escribe un código y, si existe, hace algo (dar EXP, una llave, desbloquear
una canción, enseñar imágenes o vídeos, un mensaje). La presentación es la del menú de códigos de Gorefield; los
efectos son nuestros y están en un JSON.

Desde el 26/12/2026 hay además **28 códigos libres** que encienden la tele (más abajo).

Desde el 19/12/2026, los códigos de canciones se consiguen con **notas** que se ganan en el mapa, y los de antes se quitaron (decisión del usuario).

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
| `assets/videos/codes_tv/`, `assets/base_game/shared/images/codes_tv/` | Los vídeos (h264/aac, 30 fps, 720 de alto como mucho) y las imágenes (PNG) de los códigos de la tele |
| `assets/videos/gorefield_codes/`, `assets/base_game/shared/images/gorefield_codes/easter/` | Los 23 vídeos (~240 MB) y las imágenes de los códigos del mod: solo se usa `spiders.mp4` (SPIDERS) |
| `assets/shared/music/codes.ogg` | *Flower Viewing Mound ~ Higan Retour* (TH09), en fundido |
| `tools/ports/gorefield_codes.py` | Copia del mod los archivos; no sobrescribe `codes.json` sin `--force` |

## Datos

`soul` y `text`: de quién es la nota (`backend/Souls`) y lo que cuenta, en siete renglones de 41 letras como mucho; `says`, lo que contesta esa alma con la carta JOKER (`souls.md`). Acciones de un código: `exp`, `key`, `song`, `image` (una o una lista seguida), `video` (pantalla completa, música
callada, ENTER/ESC lo cortan), `tv` (uno o varios archivos en la tele, con extensión: `.mp4` de `videos/`, `.png` de `images/`), `message`; `warning` = aviso antes (OK / ESC). Con `song`, `play: true` la abre en el momento.
`note: true`: el código solo vale con su nota. Partida: `gottenCodes`, `codeSongs`, `codeNotes` (notas encontradas).

## Códigos

| Código | Alma | Nota | Qué hace |
|---|---|---|---|
| PIPIPI CRIES | Justice | Superar Let There Be Light (W13, `castillo-final`) | Abre PoPiPo en Freeplay y empieza a jugarla |
| ALREADY TAKEN | Kindness | Superar Your Reality (W2, `w2-2`) | Abre Spoken For en Freeplay y empieza a jugarla (se quedó sin nodo al rehacer W1) |
| NOT A ROBOT | Integrity | Superar Machine Love (W3, `w3-5`) | Abre Human en Freeplay y empieza a jugarla (se quedó sin castillo en W2) |
| BLUE SCREEN | Perseverance | Superar Fatality (W9, `castillo`) | Abre Glitcher (VS Hex) |
| NUMBER ONE | Bravery | Superar Scarlet (W2X, `x2-3`) | Abre World Is Mine, que hasta el 30/12/2026 estaba en W1 (él). Antes era CHOMASTERED y abría Choma, que ya tiene su nodo: quien ya la tenía ve el código nuevo (`CodesState.notes`). El texto de la nota es el mismo |
| TEAL TWINTAILS | Patience | Superar Weathergirl (W1, `w1-4`) | Abre Miku, que estaba en ese nodo. Texto mío |

## Códigos de la tele (libres, 26/12/2026)

Los suyos: valen sin nota, se repiten y **no salen en la hoja ni en ningún otro sitio del juego** (él decidirá cómo se descubren). Al escribir uno, la
tele del decorado crece en el centro y enseña dentro su vídeo (una vez, con la música callada; al acabar se apaga sola) o sus imágenes (se quedan hasta
apagarla). ENTER, clic o ESC la apagan; con varias imágenes, ENTER, clic y las flechas las pasan. De quién es cada archivo: `docs/CREDITS.md`.

| Código | Qué | Archivo (`codes_tv/`) |
|---|---|---|
| HAPPY CRIMA | imagen | `happy_crima.png` |
| CARRIED AWAY | 5 imágenes | `carried_away_1…5.png` |
| CRIMA AGAIN | imagen | `crima_again.png` |
| GARF GARF | imagen | `garf_garf.png` |
| REIMUS SPURT | imagen | `reimus_spurt.png` |
| JUSTICE | imagen | `justice.png` |
| PTSD TEIOSAN | imagen | `ptsd_teiosan.png` |
| RESURRECTION F | imagen | `resurrection_f.png` |
| GOOD END | imagen | `good_end.png` |
| FATHERSON | imagen | `fatherson.png` |
| KEYSKEYS | vídeo | `keyskeys.mp4` |
| TOKEN | imagen | `token.png` |
| FRIENDLY FISH | imagen | `friendly_fish.png` |
| REMILIA NOT EMILIA | vídeo | `remilia_not_emilia.mp4` |
| TSUNDERE | vídeo | `tsundere.mp4` |
| PLUSH ARMY | vídeo | `plush_army.mp4` |
| DISCARDED | vídeo | `discarded.mp4` |
| SUBA CIRNO BAKA 4000 | imagen | `suba_cirno_baka_4000.png` |
| BEST MOVIE | imagen | `best_movie.png` |
| HELIOS | vídeo | `helios.mp4` |
| FERNFERN | imagen | `fernfern.png` |
| THIS MOD? | vídeo | `this_mod_q.mp4` |
| 3 FORMS | imagen | `3_forms.png` |
| NUMBER | imagen | `number.png` |
| STEAM SALE | imagen | `steam_sale.png` |
| POOR JAPAN | vídeo | `poor_japan.mp4` |
| DINGDONG | vídeo | `dingdong.mp4` (nombre suyo, 26/12) |
| SPIDERS | vídeo | `gorefield_codes/spiders.mp4` (el original de Gorefield) |

**Fuera** (no están en el juego; apuntados en `docs/onHoldCodes.txt`):

| Código pedido | Por qué |
|---|---|
| THINK MARK THINK | Sexual, con personajes que parecen menores |
| STEAM DILEMA | Sexual (nombra una violación) |
| REMILIA? | Dibujo sugerente de personajes de Re:Zero; Rem tiene 17 años |
| SE MURIO | Chiste de genitales |
| XMAS FINALE | X solo deja verlo con cuenta (contenido delicado); él decidió dejarlo fuera (26/12/2026) |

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
todo, también entrar en la canción. `-codes-try "*"` escribe uno tras otro todos los de la tele (desde el segundo 6, cada 3 s; con `-selfshots`, deja en
su `.txt` si cada archivo está). `-codes-try -` abre la hoja y `-notes "PIPIPI CRIES"` da la nota. También, `-mainmenu`.

## Historial

| Fecha | Cambio |
|---|---|
| 30/12/2026 | Los 28 códigos de la tele no salen en ningún sitio: la idea es una pestaña nueva en el programa de Raymond, a falta de que él diga cómo se abren (`docs/DECISIONES_30-12.html`, pregunta 6) |
| 26/12/2026 | DINGDONG, el número 28, y `docs/onHoldCodes.txt` con los que esperan |
| 26/12/2026 | 27 códigos libres en la tele, que se agranda en el centro (acción `tv`) |
| 25/12/2026 | La nota sale al superar la canción, sin pedir sus estrellas; debajo queda lo que contestó el alma |
| 25/12/2026 | Cada nota, de una de las seis almas, con lo que le pasó |
| 05/12/2026 | Pantalla de códigos; después, códigos de vídeo e imagen del mod y CHART = vídeo |
| 30/12/2026 | NUMBER ONE (World Is Mine) en el sitio de CHOMASTERED |
| 23/12/2026 | BLUE SCREEN (W9), CHOMASTERED (W2X) y TEAL TWINTAILS (W1); PIPIPI CRIES pasa a W13 |
| 21/12/2026 | ALREADY TAKEN (W2) y NOT A ROBOT (W3) |
| 19/12/2026 | Fuera todos los códigos de antes (4 nuestros y 28 del mod) y `fp_codes`; notas que se ganan en el mapa, PIPIPI CRIES y el mensaje de no tenerla |
