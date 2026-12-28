# La partida de los eventos y la página de diálogos

> Estado: programado, pendiente de la prueba del usuario · Última revisión: 25/12/2026

Dos herramientas para revisar la historia, que pidió él (25/12/2026): «un bat para cargar una save que está en un evento o antes de este, según amerite» y «la forma más fácil en la que puedo revisar los
diálogos de todos los personajes, saber en qué contexto lo dicen y ver si lo elimino, modifico o agrego algo nuevo».

## `eventos.bat`: una partida justo antes de cada evento

Un menú con 72 eventos (el principio, los catorce castillos, tiendas, duelos, eventos del mapa, almas, TASK KILLER, finales y archivos). Cada uno prepara una partida y dice qué hay que hacer. También suelto:
`eventos.bat puente`. Funciona con la debug y con la release.

- **No es una prueba** (`Main.isTestRun` es false): suena, se juega con las teclas y se guarda. Pero en **otro archivo**, `funkin_eventos.sol`, con las opciones y los récords copiados del suyo. `funkin.sol` no se escribe:
  tras copiarlo, su objeto queda vacío, y uno vacío no se guarda (como en `TestSave`).
- **R** reabre esa partida como se dejó (para ver qué pasa al cerrar a mitad o al tocar los archivos). **C** abre su carpeta.
- La carpeta de Raymond va en `eventos/Documents/VERY_IMPORTANT_STUFF`, junto al exe, y se vacía al elegir otro evento (lo de antes, una vez, en `eventos/anterior`).
- **Travesuras de mentira, salvo que él elija T** (o `-de-verdad`): las notas van a `eventos/Desktop`, el fondo no cambia y Steam sigue abierto, aunque ella diga lo contrario. Con T, tocan el PC de verdad. **U** lo deshace.
  Con el fondo cambiado de verdad, elegir otro evento conserva la copia del suyo. De mentira no se escribe `undo.txt`: al deshacer, dejaría el fondo de verdad en blanco.
- El icono del exe no se toca (es el de su partida); el de la ventana y el título, sí.
- Los logros que la partida ya cumple se dan sin aviso la primera vez que se abre el mapa.

| Argumento | Qué hace |
|---|---|
| `-evento <id>` | Prepara esa partida y abre el juego ahí |
| `-evento seguir` | La abre como se dejó. Es también lo que usa Raymond al cerrar y abrir el juego tras el susto |
| `-de-verdad` | Las travesuras, en el PC |
| `-callado` | Sin sonido, en ventana y sin pausa al perder el foco: para capturas |
| `-evento comprobar -callado` | Solo debug: prepara todos, mira que cada uno esté justo antes de lo suyo y lo escribe en `eventos/comprobacion.txt` y se cierra. Tarda unos 45 s y **no lleva `-mute`** (con él, `-evento` no hace nada) |

### Archivos

| Archivo | Papel |
|---|---|
| `tools/build_eventos.py` | La lista: título, qué hacer y datos. Escribe el JSON (también en las builds) y `eventos.bat` |
| `assets/shared/data/save_events.json` | Los eventos, generado |
| `source/backend/EventSave.hx` | Copia la partida, la prepara y elige la primera pantalla. Los campos, en `EventSpec` |
| `backend/Raymond.sandbox` | La carpeta que hace de PC: `raymond_test` en las pruebas, `eventos` aquí, null en la partida de verdad |

Para añadir uno: una línea `event(...)` en `build_eventos.py`, ejecutarlo y `-evento comprobar -callado`. Solo hay que compilar si hace falta un campo nuevo.

Los mundos de atrás van enteros: estrellas, premios, cartas, notas, charlas, eventos vistos y duelos ganados. Por eso el star power es más alto que el de una partida normal a esa altura.

## `dialogos.bat`: la página de los diálogos

Abre `http://127.0.0.1:8765` en el navegador (Python 3.9 o más). Cada escena dice **cuándo** sale y con qué condición, y se puede ver en el juego. Se cambia, añade, borra y mueve cada frase, con su cara y su
voz, y avisa si no cabe en su cuadro. Guarda en los JSON de `assets/` y en las builds, con copia en `partidas/copias_dialogos/`: no hace falta compilar.

- **Lo que no se puede hacer en la página** (que salga en otro momento, una escena nueva o quitar una entera) se pide en «Nota para Claude». Las notas y lo revisado, en `docs/REVISION_DIALOGOS.json`.
- Las 30 escenas escritas en el código (tutoriales, avisos y casi todos los eventos del mapa) son de solo lectura: se dejan con una nota.
- Cuándo sale cada escena: `tools/dialogos/contexto.py`. Al añadir una sección a un JSON hay que ponerla ahí; `dialogos.bat --comprobar` falla si falta.
- **Generadores que pisarían sus cambios**: `build_raymond_credits.py` (`credits.json`) y `build_map_hints.py` (`overworld_hints.json`). No ejecutarlos sin mirar antes lo que haya cambiado él.
- `-acts-check` compara alguna frase exacta de `acts.json` y `script.json`: puede fallar si él la cambia, y no es un fallo del juego.
