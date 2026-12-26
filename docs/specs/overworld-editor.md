# Overworld: el editor

> Estado: probado y commiteado (último bloque grande, 16/11/2026) · Última revisión: 19/12/2026
> Manual completo con teclas y tutorial: `docs/OVERWORLD.md`, secciones 1-4

Editor visual de mundos (`source/states/editors/OverworldEditorState.hx`). El editor y sus avisos van **en
español** (lo del jugador, en inglés). Se abre desde el menú de editores o con `play.bat -overworld-editor [mundo]`
(`-overworld-editor`).

## Modos y capas

| Tecla | Modo |
|---|---|
| V | Seleccionar y mover (arrastre a partir de 4 px: `DRAG_THRESHOLD`) |
| N | Crear nodos |
| B | Crear caminos (SHIFT = en L vertical primero) |
| C | Puntos de curva |
| L | Enlazar desbloqueos (interruptor; SHIFT = salida secreta; también sobre caminos) |
| T | Pintar tiles (paleta en su propia cámara; CTRL+clic = cuentagotas) |
| A | Paleta de aspectos de nodo (`NODE_LOOKS`) |

- Capas GRAFO (F2), TILES (F3) y DECORADOS (F4): bloquear u ocultar (SHIFT); oculta = bloqueada.
- Selección: clic, SHIFT+clic, rectángulo. Barra *Mover · Copiar · Borrar · Unir pieza* encima de lo elegido.
- CTRL+C/X/V (también entre mundos), CTRL+D duplicar, M mover de verdad (conserva IDs), CTRL+flechas empujar,
  CTRL+G / CTRL+SHIFT+G unir o separar pieza, ALT+clic un trozo de pieza, SUPR borrar.
- CTRL+Z/Y deshacer y rehacer: incluye progreso de nodos borrados, tiles y submundos creados.
- E salta al siguiente aviso; U muestra las flechas de desbloqueo; F resalta lo de delante de BF.
- CTRL+T prueba el mundo; CTRL+SHIFT+T prueba desde el nodo elegido.
- Pestañas: Nodo, Camino, Deco, Mundo, Capas. Botones "Crear submundo", "Crear pareja", "Ir al destino".
- **Estrellas** (19/12/2026, pestaña Nodo): una línea con `remix <canción>`, `precision <%>`, `fallos <n>`, `llave <id>` y `objeto <id>`, separados por comas
  (`OverworldData.starsText` y `setStarsText`). Lo que no entienda, lo dice y no lo guarda. Con alguna, "Su salida secreta desbloquea" se abre al tenerlas todas.
  En un `warp` o un `exit`, "Pareja (id allí)" es su campo `pair`. En un camino, "Lo abre" tiene además `*` (cualquiera de las
  dos puntas).

## Reglas de implementación

- `reloadMap(graphOnly)` y recargas incrementales (`addDecorSprite`, `refreshDecorSprite`, `patchDecor`): no
  recargar todo por un cambio pequeño (2000 tiles = 620 ms la completa).
- `recordUIChange()` toma la foto antes del clic; `trackFocusEdits()`/`commitFocusEdit` hacen un paso de deshacer por
  campo editado; `pushUndo` no apila dos estados iguales.
- La paleta usa `getScreenPosition(camPalette)`, no `FlxG.mouse.screenX` (con zoom el clic caía al mapa).
- Los desplegables de PsychUI no dejan pasar el clic a lo de debajo (`PsychUIDropDownMenu.mouseOnOpenList`).
- Guardar con el nombre de otro mundo pide confirmación (`loadedName`); cargar otro mundo con cambios sin guardar,
  también. "Mundo nuevo" usa un nombre libre.
- Los submundos creados y luego deshechos se borran al guardar si nada los usa (`cleanupOrphanWorlds`).
- La semana del nodo filtra la lista de canciones (`OverworldData.listSongsOfWeek`).

## Invariantes (no romper)

- `camera`, `terrain`, `roads`, `rocks`, `opensWith` (decorados) y las regiones no tienen botones: se cambian en el JSON. El editor los conserva al guardar
  y los usa al dibujar los caminos y al marcar lo que se ve (`viewArea`). Solo enseña el mundo abierto, no los vecinos.
- Renombrar un nodo cambia también los `opensWith` que lo nombran.
- Un mundo que el usuario guarda desde el editor ya no se regenera. W1 nunca con `build_world1.py` (es el de antes).
- La autoprueba (`-selftest`, 83 comprobaciones sobre `test_graph`) no se ejecuta salvo que el usuario lo pida. `test_graph` se borró el
  16/12/2026 con los demás mundos de prueba: para volver a usarla, recuperarlo de git (commit `96792dc`).
- Debug: `-select <nodo>`, `-tab <Pestaña>`, `-palette <atlas>` para capturar el editor.
