# Propuesta: W2 · Ripped Cliffs

> Estado: **programado el 21/12/2026 con la opción B** (lo pidió el usuario: «implementa directamente el w2, ya luego yo daré mis correcciones y
> reemplazos»). Lo que decidí yo, en `history/DECISIONS.md`. **Sus respuestas del 21/12/2026**, al final: B, drenaje en VS Vamp y el danmaku de Rumia.
> Parte de `PROPUESTA_MUNDOS.md` (W2) y de las reglas de `PLAN_W1.md` (estrellas, menú previo, premios).

## El mundo tal como está dibujado

Ocho nodos de canción, el interruptor verde y dos tuberías. Se llega a nado desde Bad Day (`w1-8`).

`salida-sur` → `w2-1` → `w2-2` (en el puente) → `w2-3` → **Falls Castle** (`castillo`, el gris) → tubería gris a la Warp Zone y, a nado, `w2-4` (en el
lago) → `w2-5` (**rojo**) → `w2-6` → **Cliff Castle** (`castillo-final`, la torre con número) → tubería verde a W3.

- `w2-5` es rojo: con todas sus estrellas abre el camino secreto al **Green Switch** (`palacio`), como `w1-1` con el amarillo.
- El castillo con número es Cliff Castle: le toca el **danmaku 2** de `PLAN_DANMAKUS.md` (Rumia, «Smoldering Falls»), la primera vez, antes de la
  canción. Falls Castle es un castillo normal, sin danmaku.

## Las canciones

La base es la de `PROPUESTA_MUNDOS.md`: VAMP entera, Entity y el primer castillo de Bikini Horrors. Hay un hueco: Parish se fue a W1. Además,
Your Reality y Spoken For se quedaron sin nodo al rehacer W1.

### Opción A (la de la propuesta, con el hueco tapado)

| # | Nodo | Canción | Mod | Dif.* | Dur. | EXP 1.ª vez | Por qué |
|---|---|---|---|---|---|---|---|
| 1 | `w2-1` | Vamp | VS VAMP | 1 | 1:36 | 48 | la entrada: corta |
| 2 | `w2-2` (puente) | **Your Reality** | Doki Doki Takeover Plus | 1 | 3:01 | 90 | tapa el hueco de Parish; se quedó sin nodo en W1 |
| 3 | `w2-3` | Promenade | Entity | 1 | 2:26 | 73 | Entity tranquila |
| 4 | Falls Castle | Human | Vocaloid Pack (vídeo) | 1 | 4:28 | 134 | castillo largo y tranquilo |
| 5 | `w2-4` (lago) | Violent | VS VAMP | 2 | 1:35 | 59 | primeras notas de ESPACIO |
| 6 | `w2-5` (rojo) | Vivacious | VS VAMP | 2 | 2:13 | 83 | más ESPACIO (45); abre el interruptor verde |
| 7 | `w2-6` | Godrays | Entity | 2 | 2:10 | 81 | Entity |
| 8 | Cliff Castle | Paracetamol | Bikini Horrors | 3 | 4:55 | 221 | castillo largo; la cámara tiembla al final |

### Opción B (la que recomiendo): los bloques verdes en su mundo

Igual que A, pero:

- **Cliff Castle**: Flintstone (Bikini Horrors, dificultad 4, 5:41, 298 EXP).
- **Falls Castle**: Paracetamol.
- **Human** pasa a W3 o a otro castillo tranquilo.

El motivo es Flintstone. Su mecánica es el barro que Gargar escupe al centro de la pantalla tres veces. Eso es justo lo que anulan la carta verde y los
bloques verdes («los dibujos que distraen desaparecen 10 s»). Así, el interruptor verde serviría en su propio mundo, como el amarillo con Ursed
en W1. Además, `w2-5` va antes que Cliff Castle: se puede pulsar el interruptor y llegar al castillo con los bloques ya activos.

Lo que cuesta:
- **Bloques**: tres bloques verdes en el chart, antes de cada barro.
- **Escenario**: que `FlintstoneStage` esconda el barro con la carta o el bloque. Hoy la verde solo quita el veneno de Bad Day.
- **Propuesta de mundos**: Flintstone deja libre `w8-4` en la propuesta. Allí podría ir Human, o Barnacles si sube de W9.

\* La dificultad es la del cálculo (`freeplay.json`), no la tuya: estas ocho están sin rellenar en `REVISION_CANCIONES.md`. Con ella, W2 da
**789 EXP** (A) o **953** (B), menos que W1 (1.726). Tus notas de W1 salieron más altas que el cálculo (Ursed 1 → 3, Let There Be Light 1 → 3),
así que con las tuyas W2 seguramente subiría.

## Las misiones

Las que ya existen: superar la normal, el remix, precisión (`accuracy`), fallos (`misses`), la llave (`key`) y esquivar (`dodge`). En W2 no hay remixes:
ninguna de estas canciones tiene otra versión.

**Nuevas** (habría que programarlas; el texto es el que vería el jugador):

| Misión | Texto | Para qué |
|---|---|---|
| `space` | «Miss N SPACE notes or less» / «Don't miss a single SPACE note» | Las notas de ESPACIO de VAMP; las cuenta `VampStage` |
| Sin fallos | «Don't miss a single note» | Es `misses` con 0, pero hoy el texto diría «fewer than 1 misses» |
| `nocards` | «Beat it without cards» | Para canciones que se vuelven fáciles con su carta |

### Por nodo (opción B; en A cambia solo el castillo)

| # | Canción | Estrellas | Premio por todas |
|---|---|---|---|
| 1 | Vamp | 1: normal | — |
| 2 | Your Reality | 2: normal · más del 85 % | **Nota con un código**: abre Spoken For en Freeplay (así no se pierde) |
| 3 | Promenade | 1: normal | — |
| 4 | Paracetamol (Falls Castle) | 2: normal · menos de 25 fallos | **Objeto único: Paracetamol** |
| 5 | Violent | 2: normal · `space`: 3 o menos | — |
| 6 | Vivacious | 3: normal · `space`: ninguna · más del 80 % | Camino secreto al **Green Switch** |
| 7 | Godrays | 2: normal · «Don't miss a single note» | — |
| 8 | Flintstone (Cliff Castle) | 2: normal · menos de 30 fallos | — (el danmaku ya es el premio del castillo) |

En total, **15 estrellas** (W1 tiene 16).

En A, el castillo 4 es Human (2: normal · más del 90 %, con su vídeo sin barra de vida). El 8 es Paracetamol, con «menos de 25 fallos» y el objeto.

Si no quieres misiones nuevas: en Violent y Vivacious, `space` pasa a `misses` (menos de 15 y menos de 10). Godrays se queda con una estrella.

**Paracetamol** (idea; el efecto lo decides tú): «una vez, cuando la vida baja del 20 %, sube al 60 %». No se parece al Starman, que la sujeta en el 30 %
8 s, ni al 1-Up, que salva de morir. Como los únicos de W1, se vendería por el doble de la EXP de su nodo.

## Lo que tienes que decidir

Programado el 21/12/2026 con lo que propongo en la columna de la derecha, salvo el danmaku: Cliff Castle va **sin danmaku** por ahora. El de Rumia
necesita balas que giran alrededor del jefe (`orbit`), las de su carta (`rose`) y un minijefe (la sombra), que el motor no tiene. Lo que digas
aquí se cambia en `assets/shared/overworlds/world2.json` (a mano o en el editor).

| | Pregunta | Lo que propongo |
|---|---|---|
| 1 | ¿Qué va en el hueco de Parish (`w2-2`)? | Your Reality. Spoken For, a Freeplay con la nota de código |
| 2 | ¿Castillos A (Human + Paracetamol) o B (Paracetamol + Flintstone con bloques verdes)? | B |
| 3 | ¿Qué misiones nuevas? | `space` para VAMP y «sin fallos»; `nocards`, más adelante |
| 4 | ¿Premios? | La nota (el texto del código lo eliges tú) y el objeto Paracetamol, con su efecto |
| 5 | ¿Danmaku de Cliff Castle (Rumia) ya, con W2? | Sí, que es lo que da sentido a la torre con número (**hecho**, ver «Sus respuestas») |
| 6 | ¿Rellenas antes tu dificultad de estas ocho? | Si puedes, sí: con ella se recalcula la EXP y los precios |

## Auditoría (21/12/2026)

Con el bot (`run_songtest.ps1`), cada canción de W1 y W2 jugada por un «jugador» distinto: con cartas, objetos, fallos cada N notas (`-missevery`),
sin pulsar ESPACIO (`-spacemiss`) o con la morada respetando su bloqueo (`-purplebot`; desde el 22/12, `-lockbot` y con la naranja). 21 partidas y 9 repeticiones, más el mapa de W2 (los ocho
menús previos y tres victorias desde el mapa con `-win`).

| Canción | Jugador | Resultado |
|---|---|---|
| Vamp | falla 1 de cada 5, roja, Fire Flower y Plaster | Muere a los 41 s (10 fallos): la roja triplica el daño, como debe |
| Your Reality | falla 1 de 8, amarilla y azul, 1-Up y Eraser | La termina |
| Promenade | falla 1 de 4, naranja, Super Mushroom y Starman | Muere a los 119 s; el Starman salta |
| Paracetamol | falla 1 de 2, Paracetamol y Cape Feather | Muere a los 17 s; el Paracetamol salta al 20 % y sube al 60 % |
| Violent | no pulsa ESPACIO, morada | Muere a los 33 s (la sangre de VAMP); dos bloqueos, sin notas encima |
| Violent | no pulsa ESPACIO, café | La termina: la café toca sola las notas de ESPACIO |
| Vivacious | morada y café, Red Berry | La termina; 12 bloqueos sin notas encima; media barra (la café) |
| Vivacious | no pulsa ESPACIO | Muere a los 27 s; la estrella cuenta bien las 6 notas de ESPACIO falladas |
| Godrays | falla 1 de 10, negra, Note Block y Skull | La termina con media barra |
| Flintstone | todas las cartas, roja | La termina; con el bloque verde no sale el barro (capturas a 203, 226 y 242 s) |
| Lo-Fight | falla 1 de 7, amarilla, Two-Faced Coin y Green Tea | La termina (el salto de cámara a 106 s es del chart) |
| Parish | azul y naranja, Energy Drink | La termina con la barra llena |
| Poems n' Thorns | falla 1 de 5, roja, Hot Tea e Iron Plate | La termina |
| Miku | falla 1 de 9, verde, Pocket Watch y Eraser | La primera vez se cerró sola al cargar, sin log; repetida dos veces, bien |
| Chocolate Milk | falla 1 de 6, café, Sunky's Cereal | La termina a media barra |
| World Is Mine | morada, Lucky Penny y Gold Coin | La termina; 7 bloqueos sin notas encima |
| Let There Be Light | falla 1 de 10, morada y café | La termina; 5 bloqueos sin notas encima; en la fase 2 ya no queda el Mega Man de la 1 |
| Ursed | todas las cartas, negra, 1-Up | La primera vez se quedó cargando 15 min; repetida, bien: el 1-Up devuelve corazón y medio |
| Bad Day | falla 1 de 4, verde, 1-Up | Muere a los 94 s, con el 1-Up gastado a los 50 |
| High School Conflict | falla 1 de 6, roja y azul, Skull | La termina (en DDTO los fallos quitan poco) |
| Red Terror | todas las cartas, morada | La termina; **el bloqueo se comía los dos bloques morados** (arreglado) |
| Vanilla Milk | falla 1 de 8, naranja y verde, bayas | **Muere a los 34 s** con 9 fallos; sin la verde, la termina (ver abajo) |
| Lo-Fight Erect | suelta las largas, Cape Feather y Starman | La termina sin fallos |

**Arreglado** (compilado y probado otra vez):
- La morada no dejaba tocar los bloques «!» durante el bloqueo (Red Terror, 84 s y 192 s).
- Con la morada, las pulsaciones que quitan el bloqueo contaban en VAMP como ESPACIO sin nota (cada una, un 4 % de vida).
- El premio de un nivel (objeto o nota) no salía si la primera victoria daba todas las estrellas y abría un camino: BF se iba andando. Pasaba en el
  castillo de Paracetamol y en Your Reality (y pasaría en Machine Love y Avulsion de W3).

**Para ti** (no son fallos del código):
- **Vanilla Milk con la verde**: Sunky quita vida con cada nota suya (como en el mod) y con la verde tus notas curan la mitad. Un jugador que falla
  1 de cada 8 muere a los 34 s; sin la verde llega al final. Si te parece demasiado, la verde podría no reducir la curación en las canciones con
  drenaje del rival.
- **Miku y Ursed** se colgaron una vez al cargar (una se cerró, la otra se quedó en la pantalla de carga) y no ha vuelto a pasar. Si te pasa
  jugando, dímelo con la hora.
- El menú previo de los ocho niveles de W2 sale bien: misiones, premios («A strange note», el Paracetamol, «Opens a secret path») y mecánicas.

## Sus respuestas (21/12/2026)

- **Castillos**: B (Paracetamol en Falls Castle; Flintstone, con los bloques verdes, en Cliff Castle). El efecto del Paracetamol, bien.
- **VS Vamp con drenaje** (las tres): cada nota de Vamp quita 0,012 de vida (de 2), hasta que quede el 10 % (`VampStage.DRAIN_PER_NOTE`,
  `DRAIN_FLOOR`). El mod original no lo tiene: solo la sangre de las notas de ESPACIO. Con la Skull no se dobla (como en Avulsion) y Plaster e Iron
  Plate lo bajan, porque va por `healthLoss`.
- **Danmaku de Rumia en Cliff Castle**: hecho (`data/danmaku/castle2.json`, «Smoldering Falls»): oleadas del nivel 1 y 3 de `touhou-tales`, la
  sombra de Rumia de jefa intermedia a mitad del nivel y Rumia con *Dark Sign «Demarcation»*, con su música (*Apparitions Stalk the Night*, TH06).
  Ver `specs/danmaku.md`.
- **Dificultades**: las pone él cuando pueda jugar el mundo.

