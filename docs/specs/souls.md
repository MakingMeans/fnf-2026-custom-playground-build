# Las seis almas: SOUL y las flechas negras

> Estado: programado, pendiente de la prueba del usuario · Última revisión: 27/12/2026
> Diseño: `docs/PLAN_INTERRUPTOR_NEGRO.md`, sección 1. Historia: `docs/HISTORIA.md`.

Con la carta JOKER (interruptor negro) se vuelve a las seis canciones donde cedió cada alma. `SOUL`, en el menú previo, es la misma canción con flechas negras añadidas;
si se fallan pocas, el alma contesta qué hacer.

## Dónde están

Las seis, en canciones **difíciles**: son donde cada una cedió (él, 27/12/2026). Las tres primeras estaban en Weathergirl, Your Reality y Machine Love; las notas de Paciencia e Integridad, reescritas el 28/12 para su canción de ahora. Dónde va cada una de esas tres, mío, sin confirmar.

| Alma | Nota (código) | Canción | Nodo | Dificultad |
|---|---|---|---|---|
| Bondad (verde) | ALREADY TAKEN | Your Demise: «la chica del piano» es Monika | W4 `w4-8` | 7 |
| Paciencia (celeste) | TEAL TWINTAILS | Found You: esperó escondida y la encontraron | W5 `castillo` | 7 |
| Perseverancia (morada) | BLUE SCREEN | Fatality | W9 `castillo` | 7 |
| Integridad (azul) | NOT A ROBOT | Tetoris | W9 `w9-3` | 7 |
| Valentía (naranja) | NUMBER ONE | Scarlet | W2X `x2-3` | 6 |
| Justicia (amarilla) | PIPIPI CRIES | Let There Be Light | W13 `castillo-final` | 7 |

El nodo lleva la nota (`note` en su mundo) y `tools/black_notes.py` sus flechas negras: al mover una, cambiar los dos, `tools/build_eventos.py` y `tools/bat/raymond-escenas.bat`. También la frase de `house_souls` (`raymond/script.json`), que dice las seis canciones por su nombre.

## Archivos

| Archivo | Papel |
|---|---|
| `source/backend/Souls.hx` | Las seis, su color, su nota, quién ha contestado |
| `source/backend/BlackNotes.hx`, `assets/shared/data/black_notes.json` | Las flechas negras por canción (el chart no se toca) |
| `tools/black_notes.py` | Genera ese JSON a partir de los charts |
| `source/objects/SoulHud.hx` | El borde del color del alma y los cinco corazones |
| `source/substates/SoulTalkSubState.hx`, `SoulNoteSubState.hx` | Lo que contesta al volver al mapa y su nota (con lo que dijo, debajo) |
| `assets/base_game/shared/data/codes.json` | `soul`, `text` (la nota) y `says` (lo que contesta) |

## Datos

- `black_notes.json`: `{"<canción>": [[ms, carril], ...]}`, solo las seis canciones de las almas.
- Partida: `soulsHeard`, los ids de las que han contestado.

## Comportamiento

- `SOUL` pide la nota de ese nodo, la canción normal superada y la JOKER **puesta**. Con la JOKER ganada pero sin poner, sale cerrado.
- Hasta 5 negras falladas (`BlackNotes.LIMIT`), contesta. Con más se gana igual, pero la voz se corta.
- No da estrellas (el total sigue en 420), da la EXP de repetir y no guarda récord.
- La nota sale al **superar** la canción, sin pedir todas sus estrellas (como los demás key items de canción que dan `note`).
- Con las seis contestadas cambia la última charla de Raymond (`talk_souls`). El final se puede repetir: da igual cuándo se haga.
- **Solo hay flechas negras con `SOUL`** (él, 29/12/2026: fuera las de W3X, que salían siempre en So Sorry, Mew 4 Mew, Future Sound y World of Chaos). En Freeplay no hay ni `SOUL` ni flechas negras.

## Invariantes (no romper)

- **Las almas no se liberan**: siguen siendo de Raymond hasta el final (decisión suya).
- **Cataclysm está en pausa** (suyo): no tocar su chart ni hacerla imposible hasta que diga cómo.
- Ninguna flecha negra cae encima de otra nota del mismo carril ni a menos de lo que marca `tools/black_notes.py`.

## Cómo se prueba

`-black-notes` pone las negras aunque no se venga del mapa; `-souls-heard all` (o ids) da por contestadas las que diga. Ver `docs/guides/testing.md`.

## Historial

| Fecha | Cambio |
|---|---|
| 30/12/2026 | Raymond dice cuáles son las seis al volver a la casa de W1 con la carta negra (`map-events.md`, `w1-souls`). La ayuda de la nota y el aviso del papel, en `game_lines.json` (`soul_help`, `soul_paper`) |
| 30/12/2026 | Fuera las flechas negras de W3X: quedan las de las seis almas |
| 27/12/2026 | Tres almas pasan de canciones fáciles a difíciles (Your Demise, Found You y Tetoris) |
| 25/12/2026 | Primera versión |
