# Lista de niveles del mundo

> Estado: hecho, pendiente de la prueba del usuario · Última revisión: 20/12/2026
> Diseño: `docs/PLAN_SIGUIENTE.md` §8 y su maqueta 03 (`.claude/maquetas-plan-siguiente/`, local), con sus correcciones del 20/12/2026

En el mapa, la tecla de la lista (L; con mando, el gatillo izquierdo) abre los niveles del mundo en el que se está, como la «Course List» de
*Super Mario 3D World* pero al estilo de Undertale del inventario: estrellas, récord y premio de cada uno, y abajo lo que pide cada estrella.

## Archivos

| Archivo | Papel |
|---|---|
| `source/substates/LevelListSubState.hx` | La pantalla entera |
| `source/states/OverworldState.hx` | La abre con `ow_levels` (y `-levels` en las pruebas); para el P-Balloon, `chooseBalloonTarget()` |
| `source/backend/ClientPrefs.hx`, `source/options/ControlsSubState.hx` | La tecla `ow_levels` (L / gatillo izquierdo), en Controles → OVERWORLD → Level List |
| `source/substates/PreSongSubState.hx` | `describe(star)`: el texto de cada estrella, el mismo que en el menú previo |

## Datos

No escribe nada en la partida. Lee el mundo (`OverworldData.loadCached`), lo superado y las estrellas (`isUnlocked`, `isCompleted`, `stars`,
`hasStar`), los récords (`Highscore`: puntos, precisión y fallos) y las semanas (`WeekData`) para el icono de cada canción.

## Comportamiento

- Tres cuadros: arriba el mundo (número, nombre, estrellas conseguidas / todas, STAR POWER, CLEARED y SECRETS, y `< W0` / `W2 >` con los mundos
  vecinos ya visitados); en medio, los niveles (12 filas, se desplaza); abajo, lo que pide cada estrella del elegido, su premio y el récord del remix.
- Columnas: nombre con su icono, estrellas (llenas o vacías), mejor puntuación, precisión, menos fallos y premio.
- **Iconos** (corrección del usuario, 20/12/2026): los de la barra de vida del rival, los que usaba el Freeplay antes de las portadas
  (`HealthIcon`). Sin icono propio (las de Vocaloid, `face` o ninguno): el de Miku de Project Funkin' (`pf-miku`). Los interruptores, su dibujo del mapa.
- **Interruptores** (corrección del usuario): una estrella, la de pulsarlo («Press the switch»), y PRESSED o `---`.
- **Para el P-Balloon** (decisión del usuario, 20/12/2026; `items.md`): la misma pantalla con `onPick`. En la cabecera de la lista, a la izquierda, «[aceptar] FLY HERE [volver] BACK»;
  el nodo donde está BF lleva «(HERE)». Aceptar en un nivel abierto que no sea ese lo elige (BF vuela allí sin entrar); en uno cerrado o en el
  suyo, el sonido de error. Volver la cierra sin elegir y el globo se queda.
- **Premio** (corrección del usuario): la carta, el objeto, la nota o el camino secreto, con su color si ya se tiene y oscurecido si no; sin «GOT!».
- Un nivel que no está abierto ni superado sale como `? ? ?`.
- Arriba y abajo cambian de nivel; izquierda y derecha, de mundo (entre los visitados, en el orden W0, W1... W14, los X y Lost World; en los extremos
  suena «no se puede»). Volver, confirmar o la misma tecla cierran. Recuerda el último mundo y fila.

## Invariantes (no romper)

- **Ninguna tecla por defecto puede ser `NONE`** en sus binds: Flixel la toma como «recién pulsada» cuando no se pulsa nada, y la lista se abría
  en cada fotograma hasta romper el juego (20/12/2026).

## Cómo se prueba

- `-overworld <copia zz_> -shot -shotat 30 -levels -mute` (abre la lista sola) con `-stars`, `-record` y `-items` para tener algo, y capturar la
  ventana con PrintWindow: la captura interna del mapa pinta mal lo que ya está en la GPU.

## Historial

| Fecha | Cambio |
|---|---|
| 20/12/2026 | Hecha, con sus correcciones a la maqueta: iconos de la barra de vida, interruptores con una estrella y premios sin «GOT!» |
| 20/12/2026 | Modo de elegir destino para el P-Balloon (`onPick`) |
