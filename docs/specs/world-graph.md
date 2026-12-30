# El grafo de los mundos

> Estado: descrito y comprobado con `tools/world_graph.py`; pendiente de que el usuario lo dé por bueno · Última revisión: 30/12/2026 («Siempre hacia delante»; los recuentos de las uniones entre mundos son de antes: los de hoy los dice el script)
> Qué mundos hay y cómo se unen: `worlds.md` · Las reglas en el código: `overworld-data.md`, "Reglas de apertura"

Cómo funciona el mapa visto como un grafo: por dónde se anda, quién abre cada camino y qué tiene que cumplirse siempre.
Dibujado, con una flecha en cada unión: `art/world_sketches/2_CONEXIONES.png`.

## Son dos grafos sobre los mismos nodos

| | Grafo para andar | Grafo para abrir |
|---|---|---|
| Qué une | Dos nodos por un camino, o dos puertas de mundos distintos | Un nivel con lo que se abre al ganarlo |
| Sentido | **No dirigido**: abierto un camino, BF lo anda en los dos sentidos | **Dirigido**: del nivel ganado a lo que abre |
| Cambia al jugar | Sí: empieza casi vacío y solo crece | No: es siempre el mismo |
| En el JSON | `paths`, y `world` (con `pair`) en las puertas | `unlocks`, `unlocked` y `unlockedBy` |

Por eso el mapa no es ni dirigido ni no dirigido a secas. **Andar no tiene sentido; abrir, sí.** No hay ningún camino que solo se
pueda andar hacia un lado.

El ejemplo de la casa azul (`w1-2`, donde empieza la partida). Las flechas son «al ganar esto se abre esto»:

```
w1-1 (rojo) ◀── w1-2 (casa azul) ──▶ w1-3
                      ▲
                      │  solo desde abajo
               x3-3 (el islote de W3X)
```

Al ganar la casa se abren los dos lados. La bajada no la abre ella, sino `x3-3`, el nivel del islote, al que se llega dando toda
la vuelta por el Lost World. Una vez abierta, se sube y se baja como por cualquier otro camino.

## Quién abre cada camino

Hay 234 caminos dentro de los mundos (30/12/2026). Cada uno es de una de estas cinco clases:

| Clase | Cuántos | Cómo se abre | Ejemplo |
|---|---|---|---|
| De un solo sentido | 169 | Al ganar el nivel de una punta se abre la otra | `w1-2` → `w1-3` |
| De dos sentidos | 1 | Al ganar el nivel de cualquiera de las dos puntas (`unlockedBy: "*"`) | `w8-3` ↔ `w8-5` |
| A distancia | 18 | Lo abre un nivel que no está en ninguna de las puntas | La tubería gris, que abre el castillo |
| De llegada | 39 | Se abre desde el otro mundo (14 son las tuberías de W0) | La bajada de la casa azul |
| De entrada | 7 | Ya está abierto | Los cruces de W0 y su tienda provisional |

Los de un solo sentido son la regla, no la excepción: dentro de un mundo no se notan, porque se llega siempre por el lado que
abre. Se notan en las puertas que se ven cerradas desde dentro.

**Los de dos sentidos** hacían falta donde a un mundo se entra por más de un sitio. Estaban en W3, W6, W7, W8, W11 y W1X, entre la entrada normal y el nivel rojo del atajo.

### Siempre hacia delante (él, 29/12/2026)

Llegó a Kinemorto por el secreto de The Uprising, ganó sin todas las estrellas y se le abrieron dos caminos. La regla, en todo el juego: **ganar una canción con dos salidas normales abre solo la que va hacia delante**, se llegue por donde se llegue; la de atrás la abre su propio nivel, y los secretos,
todas las estrellas. Aplicada en Cat Patella (`w3-3`), Beathoven (`w6-3`), Worship (`w6-5`), I'm Talking to You (`w7-3`), Endless (`w7-4`), Powerscaling (`w8-3`) y Kinemorto (`w11-3`), y, por decisión mía, en The Uprising (`x1-4`).

- Entrando por el atajo se sigue hacia delante hasta el castillo; lo de atrás se hace desde la entrada normal. Para que desde la tubería gris siempre haya por dónde seguir, los castillos de W3, W6 y W8 abren además el nodo que tiene al lado (`w3-2`, `w6-2`, `w8-2`).
- Las llegadas, los secretos y el Star Road, como estaban. Static (`w8-5`), también: desde la orilla de W8 solo hay un camino.
- **Nadie pierde nada**: al abrir una partida de antes, cada camino que ya estaba abierto se apunta y se queda abierto (`OverworldData.keepOpen`, `overworld-data.md`).

## Las uniones entre mundos

Son 42: las 14 tuberías grises de W0 y otras 28. De esas 28:

- **3 se abren desde los dos lados**, porque tienen un nivel en cada orilla: W3 ↔ W6 (el río), W7 ↔ W8 (a nado) y W11 ↔ W1X (la
  tubería helada). Desde el 27/12/2026, por el lado de W1X, la tubería helada pide todas las estrellas de The Uprising (`x1-4`). **El río pide todas las estrellas de una de sus dos orillas** (Cat Patella o Worship; él, 25/12/2026): basta con una, y queda abierto en los dos sentidos. Desde el
  29/12/2026, los nodos rojos de las otras dos también piden sus estrellas: Endless (`w7-4`) el mar, que desde W8 se sigue abriendo al ganar `w8-5`, y Kinemorto (`w11-3`) la tubería helada.
- **25 se abren desde un solo lado.** Da igual que sean una tubería, una estrella o una salida a pie: la abre un nivel de su mundo, y
  la puerta del otro se abre sola a la vez. En 17 no se nota, porque al otro lado no se llega de otra forma. En estas **8 se puede
  estar al otro lado con la puerta aún cerrada**:

| Puerta cerrada | Se abre desde | Cómo se llega a verla cerrada |
|---|---|---|
| W1: la bajada de la casa azul | W3X (`x3-3`) | Es donde empieza la partida |
| W3: la tubería verde de W2 | W2 (castillo final) | Entrando a W3 por el río, desde W6 |
| W6: la orilla del sur | W1 (castillo del islote) | Entrando a W6 por el río, desde W3 |
| W7: el puente del sur | W6 (castillo) | Entrando a W7 a nado, desde W8 |
| W8: la orilla del oeste | W12 (`w12-5`, que abre la isla de W1X) | Entrando a W8 a nado, desde W7 |
| W11: la estrella de W7 | W7 (castillo) | Entrando a W11 por la tubería helada, desde W1X |
| W1X: la tubería verde de W3 | W3 (castillo) | Entrando a W1X desde W10 o W11 |
| W1X: la ciudad | W10 (castillo final) | Entrando a W1X desde W3 o W11 |

Una puerta cerrada se ve sin camino. Si es una salida a pie o a nado no se ve nada, ni tampoco un nivel que esté en medio de un
puente sin abrir: el mapa no enseña un camino que aún no se puede usar.

## Lo que se cumple siempre

1. **Nunca se pierde nada**: ganar un nivel solo abre. Nada cierra un camino (salvo reiniciar un mundo con R).
2. **Se llega a todo** desde la casa azul: los 241 nodos y los 146 niveles.
3. **Siempre hay vuelta**: en cualquier orden, se puede volver a todos los sitios por los que se ha pasado. No hay callejones sin
   salida.
4. **Ninguna puerta lleva a un sitio cerrado**: donde se llega hay siempre un camino abierto. Una excepción, vista el 19/12/2026 y que ya estaba: si se entra a W6 por el río
   y se gana su castillo sin pasar por `w6-2` ni `w6-3`, la tubería gris de W0 deja en la de W6 sin camino abierto. Se vuelve por ella, así que nadie se queda atrapado. Otras dos desde que `w1-1`
   y `w4-8` son secretos (19 y 23/12/2026): las tuberías de W0 a W1 y a W4 dan en ese trozo; sin el secreto solo se puede volver. Se quedan así (decisión del usuario, 23/12/2026).
5. Cada tubería gris la abre un castillo de su mundo, y cada salida, el nivel que tiene al lado.

### El Star Road (27/12/2026)

- Se entra por cualquiera de sus cinco puntas, pero cada una se abre **desde su mundo**: W9, al ganar su castillo final; W2X (dos), W1X y W12, con todas las estrellas de la canción que tienen al lado.
- **El camino de cada estrella a su nodo está siempre abierto**, y ganar un nodo abre el camino a la estrella siguiente en el sentido del reloj (él, 27/12/2026; al principio el anillo estaba abierto entero). Se puede salir por cualquier punta a la que se llegue.
- En el otro mundo se aparece en la estrella y **no se abre nada**: el camino a su nivel pide ganar ese nivel (`unlockedBy`, con `secret` si pide sus estrellas), así que solo se puede volver. Por eso el script
  dice que esas cinco puertas «llevan a un sitio cerrado»: es lo que pidió él, y se suman a las tres excepciones del punto 4.
- La montaña es el secreto del nodo 5 (Hellbent desde el 29/12/2026; antes, Fate - Gotta Go): se abre con todas sus estrellas (él, 27/12/2026; antes pedía los cinco nodos).
- El primer final (Broken Reality) pide como poco **33 niveles** (27 hasta el 28/12/2026, que Su Vecindad también abría Overhead; ahora se llega saliendo de W10): el camino más corto entra por la estrella de Overhead, en W1X, y pasa por los nodos 3, 4 y 5, este con todas sus estrellas.
- Se llega a los 257 nodos: la isla roja de W1X, por la tubería naranja de W4, y de ahí, a nado, a la orilla del oeste de W8.

Las cuatro primeras las comprueba `python tools/world_graph.py` (un minuto y medio): juega 300 partidas ganando los niveles en un
orden al azar y, además, una sin cada uno de los niveles. La salida secreta de un nivel (todas sus estrellas) cuenta como un paso aparte. Se ejecuta al cambiar un camino, un desbloqueo o una unión.

## Con palabras de grafos

- **Andar**: grafo no dirigido. BF puede recorrer la componente conexa en la que está, que solo crece.
- **Abrir**: grafo dirigido con condiciones «o»: un nodo con varios que lo abren se abre con el primero que se gane. Hoy no hay
  ninguna condición «y»; para eso está `needLevels` (abrirse con N niveles ganados), que hoy no usa ningún nodo.
- **Ciclos**: los atajos. El más largo es el de la vuelta: W1 → W6 → W7 → W11 → W12 → W1X (isla) → W8 → W9 → W13 (isla) → WL →
  W3X → W1.
- **Pasos obligados**: los mundos con una sola entrada son W2, W4, W9, W10, W12, W14, WL y W3X. W5 y W13 tienen dos, pero cada una da
  a una parte distinta del mundo.

## Al añadir una unión

| Se quiere... | Se hace |
|---|---|
| Que se abra al avanzar | La abre el nivel de al lado. La puerta del otro mundo, sin `unlocked` y sin nadie que la abra |
| Un atajo de vuelta, solo desde el lado lejano | Lo mismo, con el nivel que la abre en el lado lejano |
| Que se abra desde los dos lados | Un nivel rojo en cada orilla, cada uno abre la suya, y los caminos hasta la entrada normal con `unlockedBy: "*"` |

`unlocked` en una puerta la deja abierta desde el principio, también para quien llega por otro lado: solo lo lleva `salida-w8`, en
la isla de W1X, a la que no se llega hasta que se abre su estrella.

## Historial

| Fecha | Cambio |
|---|---|
| 13/12/2026 | Primera versión, con los mundos ya numerados |
| 19/12/2026 | `w1-1` y `w1-9` se abren con todas las estrellas de `w1-2` y `w1-8`; `world_graph.py` cuenta esas salidas secretas como un paso más |
| 23/12/2026 | Los interruptores de W8 y W9 (`palacio`) se abren con todas las estrellas de `w8-1` y `w9-2`: siete salidas secretas. Lo demás, igual |
| 25/12/2026 | Nodo `tienda` de W0: no abre ni cierra ningún camino |
| 25/12/2026 | El río de W3 a W6 pasa a ser secreto por las dos orillas: once salidas secretas. Comprobado con `world_graph.py`: se llega a todo y siempre hay vuelta. Probado también, en copias, con el mar y la tubería helada: tampoco encierran a nadie |
| 27/12/2026 | La tubería gris de W2 la abre el castillo final; el hueco a W13 y la isla de W11 pasan a ser secretos de `x1-3` y `x1-4`: trece salidas secretas. Comprobado con `world_graph.py`: se llega a todo y las 300 partidas al azar acaban |
| 29/12/2026 | **Todo nodo rojo tiene un camino normal y otro secreto** (regla suya): siete más con secreto (`w3-4`, `w5-7`, `w6-3`, `w7-4`, `w7-6`, `w8-3` y `w11-3`), veinticinco en total. `world_graph.py` lo comprueba, y con `--corto --partidas n` acaba en segundos. Se llega a todo y nadie se queda encerrado; sin el de Chaos no se llega a W10, y sin el de Prey, a `x2-5` ni a la tubería morada de W2X |
