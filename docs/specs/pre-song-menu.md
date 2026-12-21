# Menú previo y estrellas

> Estado: hecho, pendiente de la prueba del usuario · Última revisión: 20/12/2026
> Diseño aprobado: `docs/PLAN_W1.md` (maquetas 04 a 11 y 16, locales)

Al entrar en un nivel del mapa sale un cuadro de Undertale con su portada, los datos del Freeplay, sus **estrellas** y cómo se saca cada una, lo que dan todas,
y PLAY o BACK. Cada nodo tiene una o más estrellas: la primera es siempre superar la canción normal.

## Archivos

| Archivo | Papel |
|---|---|
| `source/substates/PreSongSubState.hx` | El menú |
| `source/states/OverworldState.hx` | `openPreSong`, `startLevel(nodo, remix)`, las estrellas junto al título del mapa y su aviso al volver (`PreSong` no guarda nada) |
| `source/backend/OverworldData.hx` | `stars`, `hasStar`, `allStars`, `takeStars`, `waitingItem`, `starsText`/`setStarsText` (editor) |
| `source/backend/SongRewards.hx` | EXP por canción |
| `assets/shared/data/freeplay.json` | Dificultad, duración y mecánicas de cada canción |

## Datos

- Nodo: `remix` (la otra versión), `missions` (las estrellas que no son la primera), `item`, `note` (un código: `codes.md`) y `secretUnlocks` (lo que dan todas). Formato en `overworld-data.md`.
- Misiones: `remix` (superarlo), `accuracy` (pasar de `value` %), `misses` (menos de `value` fallos), `key` (tener la llave `key` al acabar),
  `dodge` (que no le dé ningún ataque del rival: `PlayState.attackHits` a 0; su escenario los cuenta y, si la canción no tiene, vale -1 y no se gana).
- Partida: `mundo::nodo` (la primera estrella) y `mundo::nodo#star-<misión>`. `songMisses`, el mejor número de fallos de cada canción.

## Comportamiento

- **Arriba y abajo** cambian entre NORMAL y REMIX, en el mismo hueco, con las flechas encima y debajo. **Izquierda y derecha** pasan a BACK. ESC sale siempre.
- El remix está en gris con candado hasta superar la normal, pero se ven su portada y sus datos.
- Las misiones que no son el remix solo cuentan jugando la **normal**. Se pueden sacar en intentos distintos y nunca se pierden.
- Con todas las estrellas, el nodo abre su camino secreto o da su objeto. Un nodo sin misiones sigue con la salida secreta de antes (`secretMode`).
- La dificultad son cuadritos de un solo color según el nivel, de verde (1) a rojo (10).
- **EXP** = segundos × multiplicador por dificultad (×0,5 con 1, ×1 con 5, ×1,5 con 10), por canción: el remix da la suya. Repetir da el 20 %, y entonces la de la primera vez
  sale tachada.
- Abajo a la derecha, sin texto, de 0 a 3 objetos en uso y de 0 a 2 cartas.
- En un castillo con `danmaku` pendiente, PLAY lleva a elegir jugable (`danmaku.md`).
- Los nodos de otros mundos tienen el mismo menú con una sola estrella y sin premio. Los interruptores no lo tienen.
- Con el título del mundo y CLEARED escritos en el marco del mapa, SECRETS solo sale si cabe (en W1 no cabe).

## Invariantes (no romper)

- Los iconos de abajo a la derecha van **sin texto** y las cartas y los objetos no se prestan los huecos (decisión del usuario, 19/12/2026).
- Nada de BACK en el sitio de NORMAL/REMIX: BACK se elige con los lados.

## Cómo se prueba

`-overworld world1 -shot -presong` abre el del nodo donde está BF; con `-press "ow_down@3"`, el remix. `-node <id>` lo pone en otro nodo, `-stars world1::w1-2,...` da estrellas
y `-record lo-fight=<puntos>:<%>:<fallos>`, un récord. Con `-check-worlds` se avisa de misiones mal puestas.

## Historial

| Fecha | Cambio |
|---|---|
| 19/12/2026 | Hecho: menú, estrellas, misiones, remixes y EXP con multiplicador |
| 19/12/2026 | Misión `dodge` y premio `note` (Let There Be Light); con tres mecánicas, la letra encoge para que quepan |
