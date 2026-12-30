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
| Las cuatro tiendas, sus duelos, llaves o EXP | `specs/shops.md` |
| Las cartas, sus bloques «!», el inventario, los interruptores o los tutoriales del mapa | `specs/cards.md` (la propuesta del usuario, en `PROPUESTA_CARTAS.md`) |
| La lista de niveles del mundo (tecla L en el mapa) | `specs/level-list.md` |
| Si una estrella se puede conseguir de verdad, y con qué ayuda | `ESTRELLAS_POSIBLES.md` (repaso de las 432, 30/12) |
| **Lo que tiene que decidir él** (30/12) | `DECISIONES_30-12.html`; sus palabras, en `PLAN_CORRECCIONES_2026-12-30.md` |
| El danmaku de los castillos o Extras | `specs/danmaku.md`; los trece que faltan, en `PLAN_DANMAKUS.md` |
| El arte nuevo del danmaku hecho con GPT (Remilia, Reimu, Marisa, jefas, fondos) | `PLAN_ARTE_GPT.md` |
| Los objetos de un solo uso del inventario | `specs/items.md`; la página para que él los repase, `OBJETOS.html` (la hace `tools/items_page.py`) |
| El menú previo a una canción, las estrellas de los niveles o cuánta EXP da cada una | `specs/pre-song-menu.md` |
| La pantalla de códigos | `specs/codes.md` |
| La intro, la portada, el menú principal o los logros | `specs/title-and-menu.md` |
| Las seis almas, `SOUL` y las flechas negras | `specs/souls.md` |
| Los archivos que son personajes en `VERY_IMPORTANT_STUFF` | `specs/character-files.md` |
| Qué pasa si el jugador cierra el juego a mitad de algo o toca los archivos | `specs/player-acts.md` |
| Abrir una partida justo antes de un evento, y la página para revisar los diálogos | `specs/event-saves.md` |
| El programa de Raymond (`OfferingBox.exe`), su web y los candados | `specs/offering-box.md` |
| Los niveles de plataformas de los interruptores y de cuatro castillos | `specs/platforming.md` |
| Star Gamble: Buggy, la caída del puente y su final secreto | `specs/star-gamble.md` |
| Lo que Raymond toca del PC, el aviso del principio y `UNDO_EVERYTHING.bat` | `specs/mischief.md` |
| El aviso de las mecánicas al entrar en una canción, su opción, y su página en el programa de Raymond | `specs/mechanics-notices.md` |
| El interruptor negro y el exe de Raymond: qué decidió él y qué propuse yo (programado el 25/12/2026) | `PLAN_INTERRUPTOR_NEGRO.md` |
| Raymond: la primera sesión, la key card, el susto, el cambio de icono, sus visitas o las charlas de los castillos | `specs/raymond.md` (el reparto de su historia, en `PLAN_RAYMOND.md`) |
| La historia de las cinco IAs, los key items y dónde se cuenta cada cosa | `HISTORIA.md` |
| La noche de pruebas que ha pedido (sin empezar) | `PLAN_NOCHE.md` |
| El Star Road: el mundo con forma de estrella que dibujó él, por qué está así y qué falta (27/12/2026) | `PLAN_STAR_WORLD.md` |
| Lo que apuntó el 28/12/2026 para hacerlo de una vez, de noche (Star Road, Flowering Night, W5, Overhead, W13...) | `PLAN_NOCHE_2026-12-28.md` |
| **Todo lo que él va pidiendo, con casillas** (se tacha al hacerlo y verlo) | `LISTA_DE_PEDIDOS.md` |
| **El superplan del 30/12** (dictado el 29/12, programado esa noche): sus palabras, lo mirado y lo que queda | `PLAN_SUPER_2026-12-29.md`; sus respuestas, `SUPER_RESPUESTAS.md`; las páginas, `SUPER_DECISIONES.html`, `SUPER_HISTORIA.html`, `SUPER_SONIDOS.html` y `OBJETOS.html`; las maquetas, `maquetas_estatuas.png` y `maquetas_avisos.png` (aprobada); las estatuas en sus sitios, `maqueta_estatuas_*.png` (aprobadas); sus frases con menos puntos, por aprobar, `DIALOGOS_ANTES_DESPUES.html` |
| **El plan de la noche del 29/12/2026**: sus palabras, las tareas, quién lleva cada una y las reglas | `PLAN_NOCHE_2026-12-29.md` |
| MariSAD: las dos carreras y el jefe del Black Switch (27/12/2026) | `specs/platforming.md`; la idea y de dónde sale, en `PLAN_MARISAD.md` |
| Las maldiciones de Raymond, los rezos de la tienda, su séptimo encuentro y el hueco de carta que se compra | `specs/curses.md` |
| Las secciones propias dentro de una canción: almas, hojas de dibujo y 6 teclas | `specs/song-sections.md` |
| El TASK KILLER: el objeto glitcheado de Gaster, sus dos códigos y los ocho candados | `specs/task-killer.md` |
| El dibujo de un logro nuevo (pixel art, colores, chapa del mundo) | `specs/achievement-art.md` |
| Flujo entre pantallas, opciones, música y bucles | `specs/menus-and-flow.md` |
| El menú de pausa de siempre (al estilo de Touhou 11) | `specs/pause-menu.md` |
| El Freeplay (carrusel de mods, tabla de canciones, portadas, buscador) | `specs/freeplay.md` |
| Saber qué canciones hay hechas, sus secretos y en qué nodo están | `CANCIONES.md` |
| Ver la propuesta antigua (19/12) de qué canción va en qué mundo, la dificultad 1-10 y el balance de las cartas; de W4 en adelante manda `PLAN_W4_EN_ADELANTE.md` | `PROPUESTA_MUNDOS.md` (datos: `tools/song_difficulty.py`, `assets/shared/data/freeplay.json`) |
| Saber cómo se diseñó el W1 nuevo y qué decidió Claude por su cuenta al programarlo | `PLAN_W1.md`, `PLAN_W1_TRABAJO.md` y `DECISIONES_W1.md` |
| W2 (canciones, misiones y premios), programado y por corregir; la auditoría de W1 y W2 | `PLAN_W2.md` |
| W3 (canciones, misiones, premios y sinergias), programado y por corregir | `PLAN_W3.md` |
| El plan del 24/12: correcciones de W4, dibujos nuevos, maldiciones, almas, dibujo, 6 teclas y canciones que no se parecen a su original (programado el 24/12/2026) | `PLAN_CORRECCIONES_24-12.md` |
| De W4 en adelante (canción de cada nodo, mecánicas, misiones, premios, objetos, bloques y danmakus): todos programados (24/12/2026) | `PLAN_W4_EN_ADELANTE.md` |
| La historia: Raymond, la primera sesión, el código de 32 caracteres, los finales y el TASK KILLER (programada el 24/12/2026) | `PLAN_RAYMOND.md` |
| **El super plan** (danmaku, Raymond, las cuatro tiendas, música, 6 teclas, créditos), programado la noche del 24 al 25/12 | `PLAN_SUPER.md` |
| Combinaciones de cartas, objetos y maldiciones, y problemas de interfaz: decididos por él el 25/12 y programados | `AUDITORIA_SINERGIAS.md`, `AUDITORIA_UX.md` |
| El mapa (tecla M), sus rutas, sus nubes o las pistas de los tenderos | `specs/world-map.md` |
| El teatro de MariSAD de W14: los 38 dibujos seguidos | `specs/drawing-show.md` |
| Los eventos cortos del mapa (uno por mundo, una sola vez) | `specs/map-events.md` (diseño, en `PLAN_MAPA_Y_EVENTOS.md`) |
| Portar o arreglar una canción | `specs/songs.md` → `SONG_PORTS.md` (sección de la canción) |
| Saber qué mod hay en cada carpeta de `D:/fnf-mods`, su motor, sus canciones y si su código es público | `MODS_ORIGEN.md` |
| Portar una canción de la cuarta tanda: orden, dificultad, memoria y decisiones | `PLAN_CUARTA_TANDA.md` |
| Cambiar los vídeos del pack Vocaloid por otros de mejor calidad: qué buscar y cómo se ponen | `VIDEOS_VOCALOID_HQ.md` |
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
    shops.md     cards.md            danmaku.md            codes.md
    items.md           pre-song-menu.md    freeplay.md
    raymond.md         task-killer.md      curses.md             song-sections.md
    title-and-menu.md  menus-and-flow.md   songs.md              engine-changes.md
    achievement-art.md credits.md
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
  MODS_ORIGEN.md       mods de origen: carpeta, motor, canciones y código publicado de cada uno
  PLAN_RAYMOND.md      la historia: primera sesión, código, finales y TASK KILLER
  PLAN_SUPER.md        el plan grande del 24/12, programado (avance en su sección 15)
  PLAN_MAPA_Y_EVENTOS.md  mapa con pistas y eventos en el mapa; programado el 25/12
  AUDITORIA_SINERGIAS.md  cartas, objetos y maldiciones combinados (25/12); decidida y programada
  AUDITORIA_UX.md      problemas de interfaz de todo menos el danmaku (25/12); decidida y programada
  SPRITES_PARA_GPT.md  los dibujos hechos por código que siguen en el juego, para que GPT los rehaga
  PLAN_ARTE_GPT.md     el arte del danmaku que dibuja GPT: qué pedirle de cada personaje y en qué orden
  PLAN_DANMAKUS.md     plan de los catorce danmakus (hecho solo el 1)
  PLAN_PARALELO.md     el reparto de ahora: qué sesión hace qué, de quién es cada archivo y las reglas
  PLAN_SIGUIENTE.md    lo que pidió el 20/12 para el siguiente plan, anotado sin programar
  PROPUESTA_CARTAS.md  las cartas reformadas y las flechas de bloque (diseño suyo), sin programar
  PLAN_CUARTA_TANDA.md orden de la cuarta tanda (102), por fases, con dificultad y memoria
  VIDEOS_VOCALOID_HQ.md lista de los 43 vídeos originales del pack Vocaloid para buscarlos en mejor calidad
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
