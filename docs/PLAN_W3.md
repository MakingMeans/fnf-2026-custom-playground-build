# W3 · Iron Blue

> Estado: **programado el 21/12/2026** (lo pidió el usuario: «ve avanzando con el W3 [...] revisando bugs, acomodando, revisando misiones, items,
> sinergias, interacciones»), sin diseñarlo antes con él: lo que decidí yo va en `history/DECISIONS.md` y en «Lo que tienes que decidir».
> **Corregido con sus respuestas el 21/12/2026** (sección «Sus respuestas», al final): canciones recolocadas, Mortal Dash en el nodo de la tienda,
> Avulsion en el castillo y el **danmaku de Cirno** en Crystal Castle.
> Parte de `PROPUESTA_MUNDOS.md` (W3) y de las reglas de `PLAN_W1.md` (estrellas, menú previo, premios).

## El mundo tal como está dibujado

Nueve nodos de canción, la tienda de Gaster, el río a W6 y tres tuberías. No tiene interruptor. Se entra por la tubería verde de W2 (`tuberia-w2`,
la abre Cliff Castle) o por el río desde W6.

`tuberia-w2` → `w3-1` → `w3-2` → `w3-3` (**rojo**: abre el río a W6, `rio`) → `w3-4` (**rojo**: abre la **tienda de Gaster**) → `w3-5` → `w3-6` →
`w3-7` (**casa**) → `w3-8` → **Crystal Castle** (`castillo-final`, la torre con número 3) → tubería verde a W1X y tubería gris a la Warp Zone.

- `w3-2` ↔ `w3-3` es de dos sentidos: entrando por el río se llega a `w3-3` sin pasar por `w3-1` (`world-graph.md`). No lo he tocado.
- Crystal Castle es la torre del **danmaku 3** de `PLAN_DANMAKUS.md` (Cirno), la primera vez, antes de la canción. Cirno **sí** está en `touhou-tales`
  (la jefa del nivel 2, con sus seis fases): lo que puse aquí antes, que no estaba, era un error mío.

## Las canciones

Las de `PROPUESTA_MUNDOS.md`, en su orden: es el mundo que cierra las fáciles, con el primer castillo de dificultad 3.

| # | Nodo | Canción | Mod | Dif.* | Dur. | EXP 1.ª vez | Por qué |
|---|---|---|---|---|---|---|---|
| 1 | `w3-1` | Glitcher (Monika Mix) | Doki Doki Takeover Plus | 1 | 2:45 | 165 | la entrada; su remix, Glitcher 2026 Ver. (VS Hex) |
| 2 | `w3-2` | Weathergirl | Vocaloid Pack (vídeo) | 1 | 4:21 | 261 | vídeo largo y tranquilo |
| 3 | `w3-3` (rojo, río) | Cat Patella | Gorefield | 2 | 2:28 | 148 | la suave de Gorefield; la del río porque es corta |
| 4 | `w3-4` (rojo, tienda) | Mortal Dash | Funky Murder Night | 3 | 4:39 | 279 | **la eligió él** para el secreto de la tienda |
| 5 | `w3-5` | Machine Love | Vocaloid Pack (vídeo) | 2 | 3:41 | 221 | |
| 6 | `w3-6` | Space Girl | Funky Murder Night | 2 | 3:21 | 201 | |
| 7 | `w3-7` (casa) | Butcher Vanity | Vocaloid Pack (vídeo) | 2 | 3:06 | 186 | |
| 8 | `w3-8` | Birdbrain | Vocaloid Pack (vídeo) | 2 | 4:16 | 256 | |
| 9 | Crystal Castle | Avulsion | Friday Night Dustin' | 2 | 3:30 | 210 | **la eligió él** para el castillo; antes, el danmaku de Cirno |

**Regla suya (21/12/2026): las canciones de Vocaloid nunca van en un nodo con secreto (los rojos) ni en un castillo.** Con cuatro vídeos y esos
tres nodos fuera, no cabían sin dos seguidos: eligió este orden (Butcher Vanity y Birdbrain, seguidas). W3 da **1.927 EXP** sin el remix
(W1, 1.726; W2, 953).

\* Dificultad del cálculo (`freeplay.json`): estas nueve están sin rellenar en `REVISION_CANCIONES.md`.

**Human**, que se quedó sin castillo en W2 (opción B), pasa a ser el premio de Machine Love: una nota con un código, como Spoken For en W2.
**Glitcher** (la de VS Hex) sale del mapa y sigue en Freeplay: en `w3-1` van las otras dos, la de Monika de normal y la 2026 de remix (lo pidió él).

## Las misiones

Sin misiones nuevas: las de W1 y W2 bastan. Muchas de precisión, porque cuatro son vídeos sin personajes y sin ataques.

| # | Canción | Estrellas | Premio por todas |
|---|---|---|---|
| 1 | Glitcher (Monika Mix) | 2: normal · el remix (Glitcher 2026 Ver.) | — |
| 2 | Weathergirl | 2: normal · más del 90 % | — |
| 3 | Cat Patella | 2: normal · menos de 10 fallos | — |
| 4 | Mortal Dash | 2: normal · menos de 20 fallos | — |
| 5 | Machine Love | 2: normal · más del 85 % | **Nota con un código** («NOT A ROBOT»): abre Human en Freeplay |
| 6 | Space Girl | 2: normal · menos de 5 fallos | — |
| 7 | Butcher Vanity (casa) | 1: normal | **Objeto único: Safety Goggles** |
| 8 | Birdbrain | 2: normal · menos de 8 fallos | — |
| 9 | Avulsion (Crystal Castle) | 2: normal · menos de 10 fallos | — (el danmaku de Cirno es el premio del castillo) |

En total, **17 estrellas** (W1, 16; W2, 15).

**Safety Goggles** (las del laboratorio de Avulsion, ahora en la casa; único, se vende por 420): los BAD y los SHIT cuentan como GOOD
(calificación, puntos y precisión). Ayuda justo con las misiones de precisión, que en W3 son muchas, sin regalarlas: un GOOD vale un 67 %.

## Sinergias e interacciones

Lo que pasa en estas canciones con las cartas y los objetos (comprobado en el código; lo que dice «probado», con el bot):

- **Avulsion**, el final (pasos 2109-2238, unos 11 s después de la última nota): la vida se llena, baja sola y cada ESPACIO cura. Hay que
  machacar ESPACIO: el bot (10 por segundo) llega sobrado; a 6-7 por segundo se llega justo. Con las cartas y los objetos (arreglado en la
  auditoría, abajo):
  - Green Tea, Hot Tea y Tarnished Oil curan más con cada ESPACIO. La carta verde ya no lo parte: cobra «cada nota», y un ESPACIO no es una nota.
  - Plaster e Iron Plate bajan el drenaje. La Skull ya no lo dobla: con ella se moría hasta sin fallar (su texto dice «los fallos»).
  - Super Mushroom, Starman y Paracetamol actúan también sobre el drenaje (van por `set_health`).
  - Con la café (o su bloque), ESPACIO se pulsa solo, a 10 por segundo; a cambio, la barra no pasa de la mitad y el final empieza a media barra.
- **Avulsion**, fallos dobles: el Eraser borra los 10 primeros (no quitan vida), el Note Block no deja que rompan el combo.
- **Mortal Dash** (y Red Terror): las notas largas congelan al personaje. Con la Cape Feather, soltar antes la nota no es fallo.
- **Cat Patella**: las flechas suben girando en el paso 120; con la carta morada se quedan en su sitio.
- **Vídeos de Vocaloid**: su barra de vida es la de `VocaloidHUD`, así que los objetos que curan y protegen funcionan.
- **Bloques «!»**: ninguno en W3. Ninguna de estas canciones tiene algo que tape las notas (la tormenta de Cat Patella va por debajo de las flechas
  y el rojo del final de Avulsion sale cuando ya no hay notas), ni vida por contador, ni ataques que esquivar.

## Lo que tienes que decidir

| | Pregunta | Lo que puse |
|---|---|---|
| 1 | ¿Canciones? | Las de la propuesta, en su orden |
| 2 | ¿Premios? | Nota «NOT A ROBOT» (abre Human) en Machine Love; Safety Goggles en la casa de Avulsion |
| 3 | ¿Danmaku de Crystal Castle (Cirno)? | ~~Sin él por ahora~~: **sí** (ver «Sus respuestas») |
| 4 | ¿Bloques en W3? | Ninguno: no hay nada que anulen |
| 5 | ¿Rellenas tu dificultad de estas nueve? | Con ella se recalculan la EXP y los precios |

## Auditoría (21/12/2026)

Con el bot, cada canción de W3 jugada por un «jugador» distinto (cartas, objetos, fallos cada N notas), más el mapa de W3 (los nueve menús previos,
tres victorias desde el mapa y la lista de niveles). Para las Safety Goggles, `-ratebad` (todos los aciertos del bot salen BAD) y la línea
«Calificaciones» del registro.

| Canción | Jugador | Resultado |
|---|---|---|
| Glitcher | falla 1 de 6, amarilla y verde, Eraser y Note Block | Muere a los 103 s (40 fallos); sin la verde, ver abajo |
| Glitcher 2026 Ver. | sin nada | La termina |
| Weathergirl | todo BAD, Safety Goggles | La termina: los 524 aciertos cuentan como GOOD |
| Butcher Vanity | todo BAD, sin objetos (control) | La termina: 615 BAD |
| Cat Patella | todas las cartas, morada | La termina; las flechas no giran al empezar; 4 bloqueos sin notas encima |
| Space Girl | falla 1 de 5, roja, Skull e Iron Plate | Muere a los 9,5 s con 3 fallos: roja ×3, Skull ×2 e Iron Plate ×0,75 son un 20 % de la barra por fallo |
| Machine Love | falla 1 de 10, azul, Super Mushroom y Starman | **El juego se cerró a los 100 s** (ver abajo). Repetida con el arreglo: muere a los 200 s, como debe (con 50 fallos la azul ya no deja curar); el Starman salta a los 180 s y aguanta tres fallos sin bajar |
| Avulsion | falla 1 de 12, verde, Hot Tea | Muere a los 72 s (11 fallos), antes del final de ESPACIO |
| Avulsion | falla 1 de 12, Skull | Muere a los 40 s (5 fallos) |
| Avulsion | falla 1 de 9, café, Eraser | Muere a los 107 s (22 fallos): con media barra, los fallos dobles pesan más |
| Avulsion | sin fallos, Skull | Antes del arreglo, muere a los 197,3 s en el final de ESPACIO (la Skull doblaba el drenaje). Después: la termina con 1,95 de 2 |
| Avulsion | sin fallos, verde | Antes del arreglo, muere a los 201,1 s (la verde reducía lo que cura ESPACIO). Después: la termina con 1,84 de 2 |
| Avulsion | sin nada (repetida tras centrar a Papyrus) | La termina; Papyrus centrado de 141 a 190 s |
| Birdbrain | falla 1 de 7, Paracetamol y 1-Up | La termina casi con la barra llena (101 fallos): seis aciertos dan más vida de la que quita un fallo |
| Mortal Dash | suelta las largas, Cape Feather, falla 1 de 15 | La termina; soltar antes las largas no es fallo |
| Mortal Dash | todas las cartas, morada y naranja | La termina; 31 bloqueos, todos sin notas encima |

En el mapa (con una copia `zz_` del mundo, sin tocar tu partida):

- Los nueve menús previos salen bien: misiones, la nota de Machine Love («A strange note»), las Safety Goggles de Avulsion, NORMAL o REMIX en
  Glitcher y «Misses x2 / Health drain» en Avulsion.
- Ganando Machine Love (con la estrella de precisión ya dada), sale «You found a NOTE! It says: NOT A ROBOT»; ganando Avulsion, «You got SAFETY
  GOGGLES!». Los dos, antes de que BF se vaya andando al camino nuevo (el arreglo de abajo).
- Ganando Butcher Vanity se abre el camino a la tienda y BF va andando hasta ella.
- La lista de niveles (9/17 estrellas con las nueve primeras) enseña los premios en su columna y el remix de Glitcher abajo.

### Lo que salió y cómo quedó

- **El premio no salía** (también en W2: el Paracetamol del castillo y la nota de Your Reality) si la primera victoria daba todas las estrellas
  y abría un camino: BF se iba andando antes de mirar el premio. Ahora sale el premio, lo cierras y después anda. Probado en W2 y W3.
- **Machine Love cerró el juego** a los 100 s (con la azul, Super Mushroom y Starman). Windows guardó el volcado: el fallo salta en el hilo
  principal al crear un array normal, con la memoria ya rota. De los diez cierres del 15 al 20/12, los seis con un vídeo abierto (Miku dos veces
  en estas pruebas) tienen lo mismo, con el audio de hxvlc cargado; el audio de los vídeos trabaja con memoria del juego desde otro hilo. Los
  vídeos de fondo ya se abren **sin sonido** (`:no-audio`; ya sonaban a volumen 0, la música es la del Inst). Es la causa más probable, no está
  demostrada: si te vuelve a pasar, `python tools/crash_dump.py` lee el último volcado. Comprobado en Miku (21/12/2026): el vídeo abre con 0 pistas de audio y ninguna sonando, y la canción acaba.

## Sus respuestas (21/12/2026)

- **Canciones**: Mortal Dash en el nodo del secreto de la tienda (`w3-4`), Avulsion en el castillo y, **regla general, ninguna de Vocaloid en un nodo
  con secreto ni en un castillo**. Para que entre Birdbrain, en `w3-1` van Glitcher (Monika Mix) de normal y Glitcher 2026 Ver. de remix, con la
  misión del remix como Lo-Fight o las de Sunky. Glitcher (VS Hex) sale del mapa. Misiones: bien como estaban.
- **Danmaku de Cirno**: hecho (`data/danmaku/castle3.json`, «Crystal Hollow»): dos mariposas de hielo, la hélice de hielo, *Icicle Homing
  Missile* y los cubitos que rebotan, todo en difícil, con su música (*Beloved Tomboyish Daughter*, TH06). Ver `specs/danmaku.md`.
- **Dificultades**: las pone él cuando pueda jugar el mundo.

