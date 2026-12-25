# Las seis almas: SOUL y las flechas negras

> Estado: programado, pendiente de la prueba del usuario · Última revisión: 25/12/2026
> Diseño: `docs/PLAN_INTERRUPTOR_NEGRO.md`, sección 1. Historia: `docs/HISTORIA.md`.

Con la carta JOKER (interruptor negro) se vuelve a las seis canciones donde cedió cada alma. `SOUL`, en el menú previo, es la misma canción con flechas negras añadidas;
si se fallan pocas, el alma contesta qué hacer.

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

- `black_notes.json`: `{"<canción>": {"always": bool, "notes": [[ms, carril], ...]}}`. `always`: las de W3X, cada vez que se juegan desde el mapa.
- Partida: `soulsHeard`, los ids de las que han contestado.

## Comportamiento

- `SOUL` pide la nota de ese nodo, la canción normal superada y la JOKER **puesta**. Con la JOKER ganada pero sin poner, sale cerrado.
- Hasta 5 negras falladas (`BlackNotes.LIMIT`), contesta. Con más se gana igual, pero la voz se corta.
- No da estrellas (el total sigue en 420), da la EXP de repetir y no guarda récord.
- La nota sale al **superar** la canción, sin pedir todas sus estrellas (como los demás key items de canción que dan `note`).
- Con las seis contestadas cambia la última charla de Raymond (`talk_souls`). El final se puede repetir: da igual cuándo se haga.
- W3X lleva flechas negras siempre: So Sorry 24, Mew 4 Mew 20 (Meaner Mix 24), Future Sound 24 y World of Chaos 10. En Freeplay no hay ni `SOUL` ni flechas negras.

## Invariantes (no romper)

- **Las almas no se liberan**: siguen siendo de Raymond hasta el final (decisión suya).
- **Cataclysm está en pausa** (suyo): no tocar su chart ni hacerla imposible hasta que diga cómo.
- Ninguna flecha negra cae encima de otra nota del mismo carril ni a menos de lo que marca `tools/black_notes.py`.

## Cómo se prueba

`-black-notes` pone las negras aunque no se venga del mapa; `-souls-heard all` (o ids) da por contestadas las que diga. Ver `docs/guides/testing.md`.

## Historial

| Fecha | Cambio |
|---|---|
| 25/12/2026 | Primera versión |
