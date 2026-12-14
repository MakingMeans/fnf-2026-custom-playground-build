# Documentación del proyecto

Índice de todo lo documentado. Organizado para ASDD: cada funcionalidad tiene una **spec** corta en `docs/specs/` que
es la fuente de verdad técnica; las **guías** explican cómo trabajar; el **historial** guarda fechas, decisiones y
pendientes. Leer solo lo que pida la tarea.

## Qué leer según la tarea

| Si vas a... | Lee |
|---|---|
| Tocar el mapa en juego (movimiento, desbloqueos, revelado, warps, salidas, cámara) | `specs/overworld-map.md` |
| Cambiar el formato de un mundo, la partida o los avisos de validación | `specs/overworld-data.md` |
| Tocar el editor de mundos | `specs/overworld-editor.md` (+ manual `OVERWORLD.md` §1-3) |
| Cambiar qué abre un camino o unir dos mundos; saber cómo funciona el grafo | `specs/world-graph.md` |
| Crear o cambiar un mundo concreto | `specs/worlds.md` (+ `OVERWORLD.md`, sección de ese mundo) |
| La tienda de Gaster, llaves o EXP | `specs/gaster-shop.md` |
| Las cartas, el inventario, los interruptores o el tutorial del mapa | `specs/cards.md` |
| El minijuego danmaku o Extras | `specs/danmaku.md` |
| La pantalla de códigos | `specs/codes.md` |
| La intro, la portada, el menú principal o los logros | `specs/title-and-menu.md` |
| Flujo entre pantallas, Freeplay, opciones, música y bucles | `specs/menus-and-flow.md` |
| Saber qué canciones hay hechas, sus secretos y en qué nodo están | `CANCIONES.md` |
| Portar o arreglar una canción | `specs/songs.md` → `SONG_PORTS.md` (sección de la canción) |
| Tocar PlayState, pausa, game over, controles u otro archivo original de Psych | `specs/engine-changes.md` |
| Compilar, probar, capturar o arrancar directo en algo | `guides/testing.md` |
| Usar o cambiar un script de `tools/` | `guides/tools.md` |
| Saber qué decidió el usuario | `history/DECISIONS.md` |
| Saber qué falta | `history/BACKLOG.md` |
| Saber cuándo se hizo algo | `history/CHANGELOG.md` |

## Estructura

```
docs/
  README.md            este índice
  specs/               una spec por funcionalidad (plantilla: specs/_TEMPLATE.md)
    overworld-map.md   overworld-data.md   overworld-editor.md   worlds.md   world-graph.md
    gaster-shop.md     cards.md            danmaku.md            codes.md
    title-and-menu.md  menus-and-flow.md   songs.md              engine-changes.md
  guides/
    testing.md         arranques de depuración, scripts de prueba, reglas de las pruebas
    tools.md           scripts de tools/ (generadores de mapas, ports, música)
  history/
    CHANGELOG.md       qué se hizo y cuándo
    DECISIONS.md       decisiones del usuario
    BACKLOG.md         pendientes y problemas conocidos
  OVERWORLD.md         manual largo del overworld y del editor (tutorial, controles, cada mundo)
  CANCIONES.md         lista de canciones hechas: secretos y mundo y nodo de cada una
  SONG_PORTS.md        detalle de cada canción portada
  CREDITS.md           créditos de canciones, mods, arte, fuentes y música
  BUILDING.md          guía de compilación original de Psych
  PSYCH_ENGINE_README.md
  scripts/             plantillas Lua/HScript de Psych
```

## Cómo mantenerla (ASDD)

1. **Antes de cambiar una funcionalidad**, leer su spec. Si el cambio contradice una invariante o una decisión del
   usuario, preguntar antes.
2. **Al terminar**, actualizar en el mismo cambio:
   - la spec (comportamiento, archivos, invariantes; una línea en su Historial);
   - `history/CHANGELOG.md` (una línea);
   - `history/BACKLOG.md` (quitar lo hecho, añadir lo que quede);
   - `history/DECISIONS.md` si el usuario decidió algo;
   - `CREDITS.md` si entra contenido de otro autor.
3. **Funcionalidad nueva** = spec nueva desde `specs/_TEMPLATE.md` y una fila en la tabla de arriba.
4. Las specs son cortas y se refieren a nombres de código reales (clases, funciones, claves). El detalle narrativo
   largo va en `OVERWORLD.md` o `SONG_PORTS.md`, no en la spec.
5. Fechas en dd/mm/aaaa. Docs en español; lo que ve el jugador, en inglés.
