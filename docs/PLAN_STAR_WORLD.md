# Plan: el Star World, que se llama **Star Road**

> Estado: **programado el 27/12/2026** con sus respuestas; pendiente de su prueba a mano. Cómo quedó: `docs/specs/worlds.md` y `docs/specs/world-graph.md`
> Idea y dibujos suyos. Maquetas: `.claude/laminas/caminos_w13/` (local; las monta `maqueta.py`, `maqueta2.py` y `maqueta3.py`)

## Lo que decidió al ver las maquetas (27/12/2026)

- Nombre en el mapa: **Star Road** (archivo `worlds.json`, número WS).
- Las cinco puntas: **W2X (Scarlet), W2X (Flowering Night), W9, W12 (la estrella secreta de Godspeed) y W10 (junto a Dictator)**.
- La estrella de la montaña se abre con **los cinco nodos**, y acepta la distancia al primer final que sale de ahí.
- Las estrellas de W2X, W10 y W12, con **todas las estrellas de su canción**.
- El islote morado de W1X y la orilla del oeste de W8, a los que llegaba la estrella de W12, **se quedan como están** («dejarlo ahí ya decido luego»): hoy no se llega a ellos.
- Llegar a otro mundo por su estrella **no abre su nivel ni el camino que los une**: eso se gana por donde toca.

## Cambio pedido la noche del 27/12/2026: programado

Lo puso `tools/map_links.py` (de una sola vez: si se repite, dice «Ya estaba hecho»).

| Punta | Mundo y canción | Su camino lleva a | Ganarlo abre |
|---|---|---|---|
| Arriba a la izquierda | W2X, Flowering Night | `ws-2`, **Dad Battle** | la punta de Overhead |
| Arriba | W1X, Overhead (con todas sus estrellas, una liana baja del puente a un islote plano) | `ws-3`, **Happy Ending** | la de Scarlet |
| Arriba a la derecha | W2X, Scarlet | `ws-4`, **Winter Horrorland** | la de Godspeed |
| Abajo a la derecha | W12, Godspeed | `ws-5` (rojo), **Fate - Gotta Go** | la de W9 y, con todas sus estrellas, la montaña (W13) |
| Abajo a la izquierda | **W9, Terminated** (el sitio que tenía W10) | `ws-1`, **Yourself** | la de Flowering Night |

- **La organización es suya** (27/12/2026, sobre una captura con las flechas pintadas): números, canciones, qué abre cada nodo y colores. Solo el 5 tiene secreto, y por eso solo él es rojo; los otros cuatro, amarillos.
- **Un camino por estrella**: el que va de cada punta a su nodo está siempre abierto; llegar por una estrella no abre nada en el otro mundo.
- **La montaña es el secreto del nodo 5** (antes pedía los cinco nodos): se abre con sus tres estrellas. Las dos nuevas, con su sí: esquivar los cinco tajos de Fate, y acabar las dos canciones con 10 fallos o menos. **429 estrellas**.
- **Fate y Gotta Go van seguidas** en ese nodo, sin volver al mapa, con Raymond entre medias (`docs/specs/raymond.md`). Si se pierde en Gotta Go, se repite solo Gotta Go; al salir al mapa, se empieza desde Fate.
- **Música: la del menú principal de Touhou 8** (*Eternal Night Vignette ~ Eastern Night*).
- **Dictator (W10) ya no tiene secreto ni camino alternativo**: solo su canción. En el sitio de su estrella vuelve a haber una tubería de adorno.
- **W4 y W1X, unidos por una tubería naranja**, no por una estrella: con todas las de Crucify se abre un camino a la izquierda (W4 crece 32 px por ahí, con catorce rocas) hasta la tubería, que sale en el islote de W1X, ahora rojo, y de ahí a Barnacles.
- **W1X**: los dos islotes señalados bajan 40 px (primero fueron 64: «quedó muy abajo»).
- De `vocaloid-cover` solo viene *Happy Ending* (nodo 3), con los iconos de Miku y Teto; *Dad Battle* y *Winter Horrorland* son las de Animania.

Lo de abajo es el plan de antes de esas respuestas.

## Lo que ha pedido

- Un mundo nuevo con el dibujo del Star Road de Super Mario World: cinco estrellas en las puntas y cinco nodos rojos en un **anillo cerrado**; cada nodo une dos estrellas. En los nodos, de momento, el tutorial.
- **Una estrella en la punta de la montaña, que lleva a W13** (a la estrella que está junto a Hellbent). Se sube desde el nodo de abajo y **no se ven escaleras**: igual que la tubería gris de la montaña de W9 (`terrain.zones`, clase `vine`).
- **La estrella de W9 que hoy lleva a W13 lleva al Star World.**
- W2X tiene dos estrellas nuevas, las dos hacia allí, cada una en **un islote bajo como el de W1X**, a nado y a la altura de su nodo: a la izquierda de Scarlet, separado de W1, y a la derecha de Flowering Night (él, 27/12/2026, `tools/w2x_islets.py`; antes, un islote alto pegado a W1 y la isla de Flowering Night ensanchada, que vuelve a ser la suya).
- Las otras dos puntas, por decidir: que unan mejor los mundos, equilibradas con el primer final (Broken Reality, en W13) y con secretos.

## Cuánto falta hasta el primer final

Niveles que hay que ganar, como poco, antes de Broken Reality (`tools/world_graph.py`, quitando niveles hasta que no se puede quitar ninguno). Hoy son **33**, por W9. La montaña, si pide ganar los cinco nodos del anillo, suma cinco.

| Estrella | Se gana con | Broken Reality, desde el nivel |
|---|---|---|
| W9 (la de hoy) | El castillo final | 38 |
| **W10, junto a Dictator** | Todas sus estrellas | **33: igual que hoy** |
| W11, encima de Kinemorto | Todas sus estrellas | 32 |
| **W4, junto a Crucify** | Todas sus estrellas | **37** (quita una roca) |
| W8, junto a Pop-a-Corn | Todas sus estrellas | 29 |
| W2X, Scarlet y Flowering Night | Todas sus estrellas | 44 y 51 |
| W3 (Butcher Vanity), W6 (Bad Apple) y W7 (Midnight) | | 29, 20 y 28: demasiado pronto |

**Propuesta: W10 y W4.** Son dos de los mundos con menos uniones (W10 solo toca W7 y W1X; W4, W1X y W5) y ninguna acorta el camino. Así hay tres rutas al primer final: la de siempre (W8 y W9), la del pantano (W10) y la del infierno (W4).

## Por decidir (él)

1. Las dos puntas que faltan.
2. Qué abre la montaña: los cinco nodos del anillo (propuesta) o solo el de abajo.
3. Si las estrellas de W2X se abren con todas las estrellas de su canción (propuesta) o al ganarla.

## Cómo se haría

- `overworlds/worlds.json`, con el mapa en baldosas como los demás; su nombre y su música, de él (el Star World viejo usaba música de Touhou).
- Cada estrella se abre **solo desde su mundo**: el anillo no regala la entrada a W9, W2X, W4 ni W10. Desde el Star World se llega a la otra estrella, pero sus niveles siguen cerrados hasta llegar por su camino.
- Sin misiones nuevas en los nodos: el total no cambia hasta que él ponga canciones.
- Al terminar, `python tools/world_graph.py`: que se llegue a todo y que siempre haya vuelta (ya simulado con las tres parejas: se cumple).
