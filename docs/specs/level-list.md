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
- Columnas: nombre con su icono, estrellas (llenas o vacías), mejor puntuación, precisión, menos fallos y premio. Con cinco estrellas (Silly Billy, 23/12/2026) van más juntas, y abajo los huecos entre misiones se encogen para que quepan.
- **Iconos** (corrección del usuario, 20/12/2026): los de la barra de vida del rival, los que usaba el Freeplay antes de las portadas
  (`HealthIcon`). Las de Vocaloid sin rival propio, el de Miku (`ong-miku`). **Sin icono, o con uno que no se ve** (`face`, el vacío de SteamUnlocked y Rempalago, y el Finn en negro de No Hero Remix): el BF de Mario's Madness **perdiendo** (`bf-mm`, él, 29/12/2026). Las canciones de Teto (`akage-teto` en su semana: las de `TETO_SONGS` de `tools/ports/vocaloid.py` y Akage) llevan `ong-teto`, y las de `pf-miku`, `ong-miku`: los dos iconos son de «Happy Ending», del mod `vocaloid-cover`, y solo cambian en esta lista (la barra de vida sigue igual; usuario, 27/12/2026). Yararara conserva el suyo. Los interruptores, su dibujo del mapa.
- **Interruptores** (corrección del usuario): una estrella, la de pulsarlo («Press the switch»), y PRESSED o `---`.
- **Para el P-Balloon** (decisión del usuario, 20/12/2026; `items.md`): la misma pantalla con `onPick`. En la cabecera de la lista, a la izquierda, «PICK A LEVEL TO FLY TO»;
  el nodo donde está BF lleva «(HERE)». Aceptar en un nivel abierto que no sea ese lo elige (BF vuela allí sin entrar); en uno cerrado o en el
  suyo, el sonido de error. Volver la cierra sin elegir y el globo se queda. Solo se puede elegir un nivel al que BF ya puede llegar andando (`MapRoute.reached`, 25/12).
- **Premio** (corrección del usuario): la carta, el objeto, la nota o el camino secreto, con su color si ya se tiene y oscurecido si no; sin «GOT!». Si un nivel da algo **y** abre un camino (*Crucify*, *Scarlet*, *The Uprising*), salen los dos dibujos, y el renglón de abajo nombra los dos (27/12/2026). Los key items también salen, y la nota dice «Beat it», que es cuando se da.
- Un nivel que no está abierto ni superado sale como `? ? ?`.
- **ENTER sobre un nivel** (21/12/2026) lo abre en el menú previo, solo para mirarlo (`pre-song-menu.md`, `viewOnly`): sin PLAY, con su récord y precisión. Sobre un
  `? ? ?` suena el «no se puede»; sobre un interruptor no hace nada (no tienen menú previo). Volver o la tecla L cierran la lista. En la cabecera, a la izquierda, `[ENTER] VIEW LEVEL`.
  Con el P-Balloon (`onPick`) ENTER sigue siendo elegir adónde volar.
- **Los interruptores van siempre al final** de la lista del mundo (21/12/2026), después de los niveles con canción, en su orden.
- **W0 (la Warp Zone)** (21/12/2026): la lista son sus tuberías abiertas (`type: warp` hacia otro mundo y abiertas con `isUnlocked`): una fila por tubería con su icono de tubería
  de color (`PIPE_COLORS`: `smw_pipe` verde, `smw_pipe_gold`, `smw_pipe_ice`, `smw_pipe_purple`, `smw_pipe_dark`), `World N  Nombre`, sus estrellas, lo superado (`CLEARED`) y las salidas
  secretas del mundo al que lleva (`SECRETS`). **Solo consulta** (respuesta del usuario: ENTER no hace nada). La cabecera dice `WARPS abiertas/todas` en lugar de CLEARED y
  no enseña el contador de estrellas del mundo (no tiene). Con el P-Balloon, W0 sigue vacía: no se vuela a una tubería. El color de cada mundo lo elegí yo: el de su tema
  (verde, W1 y W6; dorada, W2, W8 y W13; hielo, W3, W9 y W11; oscura, W4, W7 y W10; morada, W5, W12 y W14).
  Todas se dibujan a la misma escala, ×1,5 (23/12/2026; antes las verdes iban a ×1,875).
- Arriba y abajo cambian de nivel; izquierda y derecha, de mundo (entre los visitados, en el orden W0, W1... W14, los X y Lost World; en los extremos
  suena «no se puede»). Volver, confirmar o la misma tecla cierran. Recuerda el último mundo y fila.

## Invariantes (no romper)

- **Ninguna tecla por defecto puede ser `NONE`** en sus binds: Flixel la toma como «recién pulsada» cuando no se pulsa nada, y la lista se abría
  en cada fotograma hasta romper el juego (20/12/2026).

## Cómo se prueba

- `-overworld <copia zz_> -shot -shotat 30 -levels -mute` (abre la lista sola; con `-press "ow_accept@3"`, el menú previo de la fila elegida) con `-stars`, `-record` y `-items` para tener algo, y capturar la
  ventana con PrintWindow: la captura interna del mapa pinta mal lo que ya está en la GPU.

## Historial

| Fecha | Cambio |
|---|---|
| 30/12/2026 | Los niveles sin icono, con el de BF de Mario's Madness perdiendo (él) |
| 28/12/2026 | La dificultad media del mundo, en la cabecera, con su barra de colores (él). Comprobado que no tapa nada, tampoco en W1 y W13, las listas más largas |
| 27/12/2026 | Miku y Teto, con los iconos de «Happy Ending» |
| 25/12/2026 | La letra pequeña pasa de 16 a 24 px donde cabe (`SMALL`); se abre también desde el mapa (`world-map.md`), con L sobre un mundo |
| 22/12/2026 | Cuenta la estrella «Beat the danmaku» de los castillos sin cambios en el código (primera de sus estrellas, `describe` y `hasStar` la leen solos) |
| 21/12/2026 | ENTER mira el nivel (menú previo sin PLAY), los interruptores al final y la lista de tuberías de W0, solo de consulta |
| 21/12/2026 | La cabecera ya no repite el mundo: «WORLD 3» y debajo «IRON BLUE» (se quita el prefijo `Wn ` del nombre guardado) |
| 20/12/2026 | Hecha, con sus correcciones a la maqueta: iconos de la barra de vida, interruptores con una estrella y premios sin «GOT!» |
| 20/12/2026 | Modo de elegir destino para el P-Balloon (`onPick`) |
