# Catálogo de mundos

> Estado: W0-W10, W-1, WA, WB y WX hechos; pendiente de la prueba del usuario · Última revisión: 13/12/2026
> Manual del mapa y del editor: `docs/OVERWORLD.md`

Qué mapas existen, cómo se unen y quién los genera. Story Mode abre `OverworldData.DEFAULT_WORLD` = **`world1`**.
Imágenes de cada mapa con todo abierto, sacadas del juego: `art/world_previews/<mundo>.png` (y `region_main.png`, el
mapa principal entero). Las maquetas comentadas que aprueba el usuario están en `art/world_sketches/`.

## Mapa de mundos

```
world0 (Warp Zone) tuberia-N ◀──▶ tubería gris de worldN      (W1 a W10; una por mundo)
world1 ──salida-norte (a nado)──▶ world2 ──tubería verde──▶ world3 ──tubería verde──▶ worldx ──tubería verde──▶ world8 ──estrella──▶ world9 ──estrella──▶ worldm1
world1 ──salida-este (a nado)──▶ world4 ──salida-norte (puente)──▶ world5 ──estrella──▶ world6 ──estrella──▶ world7 ──estrella──▶ worldm1
world5 ──tubería verde oscuro──▶ worlda ──camino (ciudad)──▶ worldx ──hueco──▶ worldb ──escalera (hueco)──▶ worldm1
worldm1 ◀──dos tuberías moradas──▶ world9 (el trozo de la izquierda)
worldm1 ──cueva──▶ world10 (final; sin salida a otro mundo)
worldb (isla de Bowser) ──estrella──▶ world0, provisional
```

Todas las uniones valen en los dos sentidos. El mismo mapa, dibujado y con lo que tiene cada mundo (castillos, palacio del "!",
tienda, jefe de danmaku): `art/world_sketches/2_CONEXIONES.png`.

Cada mundo de W1 a W10 tiene **exactamente una tubería gris**, la que va a W0, abierta nada más llegar (W-1, WA, WB y WX no
tienen). La excepción es
W2: solo se llega a la suya desde el castillo de la derecha y se abre con él (y entonces también la de W0). Las verdes y las
estrellas llevan a otros mundos. El castillo final de cada mundo es la torre de SMW con el cartel de su número; los
demás, el castillo clásico gris.

## El mapa principal (región `main`)

W1, W2, W4, W5, W-1 y WX comparten el mismo mar: son archivos aparte, cada uno con su progreso, pero
se dibujan juntos en su sitio y el modo explorar los recorre todos. Dónde cae cada uno lo dice
`assets/shared/data/overworld_regions.json` (768x1016 px), que escribe `tools/build_main_map.py` (`ORIGINS`). Cómo
funciona: `overworld-map.md`, "Regiones".

- **De W1 se sale a nado a W2 y a W4** (dibujo del usuario, 13/12/2026). Del castillo se cruza un puente al islote de la
  casa (`w1-7`); después, en el nivel del agua (`w1-8`), al norte está W2 y al este el anillo de rocas (`w1-9`), el
  castillo del islote y W4. Pasar `w1-8` abre las dos rutas.
- **De W4 se sube a W5 por un puente** (13/12/2026, el usuario): W5 está justo encima de W4 y la mitad de abajo del puente
  es de W4 (`salida-norte`, la abre el castillo) y la de arriba, de W5 (`salida-sur`).
- Donde se cruza de un mundo a otro, la salida de los dos cae en el mismo punto de la región: si se mueve un mundo en
  `ORIGINS`, hay que mover también su pareja. En un puente partido entre dos mundos, además, la distancia vertical
  entre los dos tiene que ser múltiplo de 6 (lo que mide un tramo), o se ve el corte. `build_main_map.py` lo comprueba.
- W-1 va debajo de W4, y WX, encima de W2 y a la izquierda de W5 (13/12/2026, el usuario). Los dos están sueltos: se llega a
  ellos por sus puertas, no por el mar. W0, WA y WB no están en el mapa principal.
- Ideas para el mar entre las islas, sin programar: `art/world_sketches/1_IDEAS_MAR.png`.

Los demás (W0, W3, W6-W8, W10, WA y WB) son **una pantalla fija** de 222x166 px (campo `camera`). W9 es igual de alto y algo
más ancho (262 px) y la cámara sigue a BF.

## Puertas que solo abre el otro lado

- **Las salidas de llegada** (la `ciudad` de WX y el `hueco` de W-1) no las abre ningún nivel de su mundo:
  se abren al llegar desde el otro (`overworld-data.md`, "Reglas de apertura").
- **Las tuberías moradas** van por parejas con nombre (`pair`), porque entre W-1 y W9 hay además una estrella: la derecha de W-1
  (`morada-ida`, la abre `m1-6`) sale por la izquierda de W9 (`morada-llegada`), y la derecha de W9 (`morada-ida`, la abre
  `w9-7`) sale por la izquierda de W-1 (`morada-llegada`).

## Mundos de juego

| Mundo | Nombre y tema | Orden de los niveles | Castillos (danmaku) | Especial |
|---|---|---|---|---|
| `world0` | Warp Zone: meseta roja con 10 tuberías grises y sus carteles, impares arriba y pares abajo | — | — | `tuberia-1`..`tuberia-10` |
| `world1` | Pradera, con tres islotes en el mar | `w1-1` → `w1-2` (casa) → ... → `w1-6` → castillo final → puente → `w1-7` (casa, en el islote) → `w1-8` (en el agua) → W2, o `w1-9` (rojo, en el anillo de rocas) → castillo del islote → W4 | Grass Castle (`conch`), Islet Castle (sin jefe) | Yellow Switch (`palacio`), lo abre `w1-1` |
| `world2` | Volcán marrón con agua: una cascada baja del cráter al mar | `w2-1` → `w2-2` (en el puente) → `w2-3` → castillo → tubería gris, y `w2-4` (en el lago) → `w2-5` (rojo) → `w2-6` → castillo final → tubería verde | Falls Castle (sin jefe), Cliff Castle (`turntable`) | Green Switch (`palacio`), justo encima de `w2-5`, que lo abre. Los caminos cerrados están tapados por rocas, menos en el agua |
| `world3` | Subterráneo con cristales de hielo | `w3-1` → ... → `w3-8` (`w3-4` rojo, `w3-7` casa) → castillo | Crystal Castle (`crystal`) | Tienda `gaster_w3`, la abre `w3-4` |
| `world4` | Bosque con un entrante de mar en medio, que se cruza por el puente | `w4-1` → `w4-2` → `w4-3` (rojo) → `w4-4` (abre la tienda) y `w4-5` (abre el castillo) | Forest Castle (`sentinel`) | Tienda `gaster_w4`, en su islote. Del castillo sale el camino a W5 |
| `world5` | Bosque oscuro | `w5-1` (nada más cruzar el puente) → ... → `w5-4` (rojo) → `w5-5` → `w5-6` (rojo) → `w5-7` → castillo → puente → estrella | Dark Forest Castle (**sin jefe**: hay 8 jefes) | El puente del castillo pasa por encima de otro camino. Tubería verde oscuro (`tuberia-oscura`) a WA, la abre `w5-6`. Los caminos cerrados están tapados por árboles, menos al pie del castillo y a su derecha (los dos que tachó el usuario) |
| `world6` | Cielo de estrellas morado | `w6-1` → `w6-3` → castillo → enredadera → `w6-4` (la luna) → `w6-5` (en el puente) → estrella | Star Castle (`metronome`) | La enredadera se trepa. La luna es el nivel: su nodo no lleva punto |
| `world7` | Nieve | `w7-1` → `w7-3` → castillo → `w7-4` (casa) → `w7-5` → castillo final | Frost Castle (sin jefe), Snow Tower (`maestro`) | |
| `world8` | Infierno. Desde WX se llega por la tubería verde `tuberia-wx` | `w8-1` (rojo) abre dos ramas: `w8-2` → ... → castillo → `w8-6`, `w8-7` → castillo final; y `w8-8` → palacio | Ash Castle (sin jefe), Inferno Castle (`drum`) | Red Switch. Los caminos cerrados están tapados por rocas, solo en el suelo |
| `world9` | Fortaleza sobre veneno morado | `w9-1` → ... → `w9-4` → palacio y `w9-5` → `w9-6` → castillo. Aparte, a la izquierda: tubería morada → `w9-7` (rojo) → tienda y la otra tubería morada | Iron Fortress (`amp`) | Blue Switch. El trozo de la izquierda solo se alcanza por las tuberías moradas de W-1. Tienda `gaster_w9`, la abre `w9-7` |
| `world10` | Noche del castillo de Bowser | `w10-1` → ... → `w10-5` → castillo → `w10-6` → ... → `w10-9` → castillo con el 10 (`castillo-10`) → castillo final | Black Keep, Dread Castle, Bowser's Castle (sin jefes) | Mundo final |
| `worldm1` | W-1: mesetas rojas y la cueva de Bowser en el mar | desde W9: `m1-1` → `m1-2`; desde W7: `m1-3` → `m1-4`; desde WB (el hueco): `m1-6` → tubería morada → W9 → la otra morada → castillo con el -1; las tres → `m1-5` → cueva | Minus Castle (sin jefe) | Dos estrellas de llegada; la cueva es un `exit` a W10. La isla de abajo es simétrica y un desprendimiento de rocas separa las dos tuberías moradas. La de las calaveras, del color de la de WX |
| `worlda` | WA: pantano de tuberías viejas. Se llega desde W5 por la tubería verde oscuro | `wa-1` → `wa-4` → castillo → `wa-5` → `wa-8` → castillo final → salida a la ciudad de WX | Rusty Castle, Sunken Castle (sin jefes) | `wa-6` está dentro de la ciénaga, a nado |
| `worldb` | WB: valle de lava con el castillo de Bowser en su isla | `wb-1` → `wb-2` → `wb-3` (casa) → ... → castillo → `wb-6` → castillo → castillo final → escalera a W-1. En la isla: estrella → castillo → castillo de Bowser | Ember Keep, Cinder Keep, Skull Castle, Gate Castle, Bowser's Castle (sin jefes) | Se entra por el camino de la derecha, desde WX. A la isla solo se llega por la estrella, que de momento lleva a W0 (y W0 no tiene vuelta) |
| `worldx` | WX: cinco islas en el mar, con los colores del volcán rojo que fue W2; la de la ciudad en ruinas, con los de WA | desde W3: `wx-1` → a nado → `wx-3` → tubería a W8 y hueco a WB. Desde WA: ciudad → `wx-2` (en el puente) → `wx-1` | — | Calcado del dibujo del usuario, con las islas retocadas para que sean simétricas. El camino del puente lo abre cualquiera de sus dos niveles (`unlockedBy: "*"`) |

- Todos los niveles son de prueba, también los de W1 desde el 13/12/2026 (`tutorialN` con `quick-end.lua`: acaban solos a
  los 3 s y cuentan sin fallos). Qué canciones hay hechas y dónde están puestas: `docs/CANCIONES.md`. IDs neutros para cambiar las canciones sin renombrar nada.
- **Palacios del "!"** (amarillo W1, verde W2, rojo W8, azul W9): niveles normales con el aspecto del interruptor de
  SMW; no hacen nada más. Hay otros cuatro dibujados y sin sitio: naranja, morado, café y negro (`smw_switch`). Para qué
  servirán los ocho está por decidir (`BACKLOG.md`).
- **Tiendas de Gaster**: W3, W4 y W9 (`gaster-shop.md`).
- Música: W0, la del hub de MM; W1, TH07 n.º 1; W4, TH10 n.º 1; W-1, TH08 n.º 1 (la de `star_world`). Provisionales
  (de los mapas de MM): W2, W3 y W5-W9. W10 usa la de W7; WA, la de W3; WB, la de W8, y WX, la de W2.

## Quién genera cada uno

| Generador | Mundos | Cómo es el terreno |
|---|---|---|
| `tools/build_main_map.py` | El sitio de cada mundo en la región | — |
| `tools/build_drawn_worlds.py` | `world0`-`world10`, `worldm1`, `worlda`, `worldb`, `worldx` | Dibujo aprobado por el usuario (`art/overworld_source/terrain/<mundo>.png`). W1, W2, WA y WB, calcados tile a tile de sus capturas |

- **No usar `build_world1.py`**: es el módulo del que salen la paleta y los troceadores, y escribiría encima el W1 de
  antes. Los decorados de `images/overworld/world1/` (`props`, `fish`, `ladder`) los usan otros mundos: el generador de W1
  los conserva (`keep`).
- **W4 y W5 no se rediseñan**: W4 se queda con su forma de siempre y el mar en medio con su puente; W5, como lo aprobó.
- **Mundos desechados el 13/12/2026**: el W1 de antes (la isla con las canciones), el desierto de W2 y el primer pantano
  (`isle_swamp`, de terreno irregular). Hay una copia local
  en `.claude/mundos-desechados-2026-12-13/`, y el W1 también está en git (`fcf3224`).
- Un mundo con imágenes **nuevas** no se ve en una build ya hecha hasta recompilar (el juego se cierra al abrirlo).
- Ningún generador sobrescribe un mundo guardado desde el editor, salvo con `--force`.

## Avisos esperados de `-check-worlds`

Los mundos de prueba: "nunca se llega a este mundo". WB: la estrella de la isla no tiene pareja en W0 y sus dos castillos salen
como inalcanzables, hasta que el usuario diga a dónde lleva. Los demás, ninguno.

## Mundos de prueba (no borrar por separado)

| Mundo | Para qué |
|---|---|
| `test_graph` | Grafo de pruebas del editor (autoprueba) |
| `test_subworld` | Interior del castillo de `test_graph` |
| `test_world2` | Vecino lateral por la meta de `test_graph` |
| `test_hub` | Mundo central con warps (pareja de estrellas con `test_world2`) |
| `pilot_island` | Isla de muestra con tiles de SMW, sin niveles |

Falta decidir si se borran (también de `export/*/...`: compilar no borra archivos viejos).

## Reglas

- Al borrar un mundo, borrarlo también de `export/*/windows/bin/assets/shared/overworlds/`.
- Qué es pared y qué es suelo: los colores de W1 y W4 los reconoce `OverworldTerrain.classify`; un mundo con otra
  paleta lo dice en su campo `terrain` y el aspecto de sus caminos en `roads` (`overworld-data.md`).
- Un fondo en mosaico necesita fotogramas sin recortar y de tamaño múltiplo del periodo de su patrón.
- Prototipos de mundos futuros (solo imágenes): `art/world_prototypes/` (`build_prototypes.py`). Conservarlos.

## Historial

| Fecha | Cambio |
|---|---|
| 07/12/2026 | Reestructuración W0-W9 |
| 13/12/2026 | Rediseño de todos los mundos según las imágenes del usuario, W10 y W-1; mapa principal con W1, W2, W4, W5 y W-1 |
| 13/12/2026 | Pantano suelto; W4, con el mar y el puente en medio; a W8 se llega por una tubería verde |
| 13/12/2026 | W1 pasa a ser la pradera y W2, el volcán con agua (se desechan el W1 de antes y el desierto); ruta nueva por el mar a W2 y a W4; mapa principal reorganizado; W1, con niveles de prueba |
| 13/12/2026 | El pantano sale del mapa principal y pasa a ser WA, calcado de su captura; WB nuevo, también aparte; W5 encima de W4, unidos por un puente; en W1, puente del castillo a la casa, nivel en el agua en vez de cruce e islote cuadrado de esquinas redondeadas; tuberías de W2 con los colores cambiados |
| 13/12/2026 | WX nuevo, entre W3 y W8; WA, WB y WX unidos al resto; W9 alargado por la izquierda; W-1 más grande, con dos islas más; castillos del -1 y del 10; árboles sobre los caminos cerrados de W5 |
| 13/12/2026 | WX entra en el mapa principal; islas de W-1 y WX, simétricas; rocas sobre los caminos cerrados de W8; cartel del 10 a la derecha de su castillo |
