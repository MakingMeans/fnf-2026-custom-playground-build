# Lo que Raymond toca del PC

> Estado: programado, **sin probar en un PC de verdad** (solo en carpetas temporales) · Última revisión: 29/12/2026

Tres travesuras en tres momentos fijos de la historia (decisión suya), una vez por partida. Todo se deshace con un `.bat`.

| Momento | Qué hace |
|---|---|
| Tras su charla del castillo de W5 | Diez txt suyos en el escritorio, uno detrás de otro, con el juego en ventana |
| Al caer del puente de W12 | Cambia el fondo de pantalla por uno suyo. Con Wallpaper Engine abierto, antes le manda parar |
| La primera vez que se entra en W14 | Cierra Steam. **Con un juego de Steam abierto no**: dice cuál es y se burla |

Los finales malos no tocan nada (decisión suya).

## Archivos

| Archivo | Papel |
|---|---|
| `source/backend/Mischief.hx` | Las tres y el `.bat` |
| `source/states/NoticeState.hx` | El aviso del principio: aceptar o cerrar el juego |
| `source/backend/Native.hx` | Fondo, Steam, registro (lo del usuario, `HKCU`) y desde qué archivo está abierto un programa (`programPath`) |
| `source/substates/RaymondInterrupt.hx` | Ella, asomando por la derecha en cualquier pantalla |
| `assets/shared/data/raymond/mischief.json` | Los txt y lo que dice (**textos de ejemplo**) |
| `assets/shared/images/raymond/wallpaper.jpg` | El fondo: **su foto, entera y centrada sobre ella misma ampliada y desenfocada**, a 1920×1080 (él, 30/12/2026). Para cambiarla basta con cambiar la foto y ejecutar `python tools/build_raymond_wallpaper.py`; no hay que tocar nada más |

## Datos

Partida: `pcNotice` (aviso aceptado; no se borra con una partida nueva), `prankDesktop`, `prankWallpaper` y `prankSteam`.

## Comportamiento

- El aviso sale una vez, antes que nada, y dice qué va a tocar y dónde está `UNDO_EVERYTHING.bat`. No se vuelve a pedir permiso (suyo). El `.bat` existe desde que se acepta.
- `UNDO_EVERYTHING.bat`: borra del escritorio solo los txt que lleven su firma y repone el fondo (con `OfferingBox.exe undo`; sin él, por el registro). Steam solo hay que volver a abrirlo.
- Antes de cambiar el fondo guarda una copia del que había y cómo estaba ajustado, en `offering_box/undo.txt`.
- **Wallpaper Engine** (él, 29/12/2026) dibuja encima del fondo de Windows y tapaba la broma. Si `wallpaper32.exe` o `wallpaper64.exe` está abierto, se le manda parar con su propia orden, la oficial: `-control stop`. Nunca se cierra ni se toca otro programa. En la quinta línea de `offering_box/undo.txt` queda la ruta del que paró ella; sin esa línea, nadie lo reanuda.
  `UNDO_EVERYTHING.bat` y `OfferingBox.exe undo` reponen el fondo y le mandan seguir (`-control play`), solo si sigue abierto y desde ese mismo archivo. Cerrado, nada: esa orden no lo abre.
- Steam se cierra con su propia orden (`-shutdown`), no a la fuerza.

## Invariantes (no romper)

- No abre, mueve ni borra ningún archivo del jugador. Si en el escritorio ya hay un archivo con ese nombre, no lo pisa.
- El nombre del juego de Steam solo se ve en pantalla: ni se guarda, ni sale del PC, ni va a Discord.
- El `.bat` repone la **imagen** del fondo: si era una presentación o «Contenido destacado de Windows», hay que volver a elegirlo.
- **Las pruebas no tocan el PC**: con `Main.isTestRun()` todo va a `raymond_test/`. No probarlo de verdad en el PC del usuario sin que lo pida.

## Cómo se prueba

`-pranks` (escribe en `raymond_test/Desktop`, `raymond_test/wallpaper.txt` y `raymond_test/steam.txt`); `-steam off`, `on` o `"<nombre de un juego>"` finge cómo está Steam; `-notice` abre el aviso.
Wallpaper Engine, **nunca contra el de verdad**: en las pruebas no existe salvo con `-live-wallpaper <ruta entera>` (solo debug), que da la ruta de un exe de mentira llamado `wallpaper64.exe` que apunte los argumentos que recibe; si el que está abierto no es exactamente ese, no se hace nada. `OfferingBox.exe undo check` solo escribe en `undo_check.txt` lo que haría.

## Historial

| Fecha | Cambio |
|---|---|
| 30/12/2026 | El fondo es la foto que eligió él |
| 29/12/2026 | Para Wallpaper Engine mientras está su fondo y lo reanuda al deshacer; el aviso del principio lo dice |
| 25/12/2026 | `UNDO_EVERYTHING.bat` deja `offering_box/undone.txt`: Raymond sabe que se ha usado. También nota si se quitan sus notas o su fondo, o si vuelve Steam (`player-acts.md`) |
| 25/12/2026 | Primera versión |
