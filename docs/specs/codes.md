# Pantalla de códigos

> Estado: hecho, pendiente de la prueba del usuario · Última revisión: 05/12/2026
> Detalle largo: `docs/SONG_PORTS.md`, sección "Pantalla de códigos"

Opción **codes** del menú principal: se escribe un código y, si existe, hace algo (dar EXP, una llave, desbloquear
una canción, enseñar imágenes o vídeos, un mensaje). La presentación es la del menú de códigos de Gorefield; los
efectos son nuestros y están en un JSON.

## Archivos

| Archivo | Papel |
|---|---|
| `source/states/CodesState.hx` | La pantalla (panel con pestaña, cuadro con cursor, ENTER, temblor rojo al fallar, hoja de conseguidos, tele, fondo con glow y warp). Formato del JSON en su cabecera. `lockedCodeSongs()`, `unlockCodeSong()`, `gottenCodes()`, `codeSongs()` |
| `source/states/MainMenuState.hx` | Opción `codes` |
| `source/states/FreeplayState.hx` | Esconde las canciones de `CodesState.lockedCodeSongs()` |
| `assets/base_game/shared/data/codes.json` | Los códigos y su acción |
| `assets/base_game/shared/weeks/fp_codes.json` | Semana de las canciones que se desbloquean con código |
| `assets/videos/gorefield_codes/<código>.mp4` | 23 vídeos del mod (~240 MB) |
| `assets/shared/music/codes.ogg` | *Flower Viewing Mound ~ Higan Retour* (TH09), en fundido |
| `tools/ports/gorefield_codes.py` | Copia del mod los archivos y dibuja `mainmenu/menu_codes`; no sobrescribe `codes.json` sin `--force` |

## Datos

Acciones de un código: `exp`, `key`, `song`, `image` (una o una lista seguida), `video` (pantalla completa, música
callada, ENTER/ESC lo cortan), `message`; `warning` = aviso antes (OK / ESC). Partida: `gottenCodes`, `codeSongs`.

## Códigos

- Nuestros: LASAGNA (+500 EXP), CATNIP (llave `catnip_key`), TEST (canción `test`), MONDAY (mensaje).
- Del mod: imágenes HUMUNGOSAURIO, PERUFIELD, PIJURRO, BUFFIELD, PENKARU; vídeos TANUKI, CABROS, CANDEL, MAGO,
  SOY NOCHE, DASITO, PEDAZO, TAEYAI, NIFFIRG, CASSETTE, ESTOY (con aviso), RECIPE, GOKU BLACK, CHART, RETURN, MANIAS,
  FREE DIAMOND, SPIDERS, SANS, JLOOR, FNF, TOP 5, PUEBLO MARRON.
- Sin portar: los de canciones que no tenemos, FULLCAT/RESET, CATBOT, MOUSTACHE, el secreto de Laughter and Cries y
  la tele con vídeos.

## Cómo se prueba

`-codes [-codes-try <código>]` (lo escribe y envía solo, sin tocar la partida: `CodesState.dryRun`), `-mainmenu`.

## Historial

| Fecha | Cambio |
|---|---|
| 05/12/2026 | Pantalla de códigos; después, códigos de vídeo e imagen del mod y CHART = vídeo |
