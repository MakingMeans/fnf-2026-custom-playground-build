# El mapa y las pistas

> Estado: hecho, pendiente de la prueba del usuario · Última revisión: 30/12/2026
> Diseño: `docs/PLAN_MAPA_Y_EVENTOS.md` §2 y §3; maquetas 20 a 24 en `.claude/mapa-hollow/` (local)

En el overworld, M (mando: gatillo derecho) abre un mapa de todo lo que se conoce. Enseña lo andado y cómo llegar a cualquier sitio conocido; el resto
de la tierra está bajo nubes. La lista de niveles (`level-list.md`) sigue siendo la de estrellas, récords y premios: el mapa no los repite.

## Archivos

| Archivo | Papel |
|---|---|
| `source/substates/WorldMapSubState.hx` | La pantalla: carta, mundo por dentro, cursor, columna de texto y banderita |
| `source/backend/MapRoute.hx` | A qué nodos se llega, qué se conoce, la ruta más corta y lo que falta para abrirla |
| `source/backend/MapHints.hx` | Las pistas de los tenderos: cuál toca, cuáles están dadas y sin cumplir |
| `source/objects/map/WorldPicture.hx` | Pinta cada mundo en una imagen con las piezas de `OverworldState`, y dice dónde hay tierra y qué se ha visto |
| `source/objects/map/MapFog.hx` | Las nubes |
| `source/objects/map/MapMarks.hx` | Las marcas y las líneas a trazos, pintadas píxel a píxel |
| `assets/shared/data/overworld_chart.json` | Dónde va cada recuadro y cada rótulo de la carta |
| `assets/shared/data/overworld_hints.json` | Las 31 pistas: `lines` (la frase corta, la del mapa) y `clear` (la explicación entera). **Los textos se cambian en `dialogos.bat`**: `tools/build_map_hints.py` escribiría encima, no ejecutarlo |
| `source/states/ShopState.hx` | La fila de pistas de `TALK` |

## Dos vistas

- **Carta**: se abre aquí, con el cursor en el mundo de BF. Los ocho mundos del mapa principal, en su sitio; los otros doce, en recuadros alrededor,
  unidos por líneas de trazos de puerta a puerta. Con poco visto se acerca sola (×1,5, ×1, ×0,75 o ×0,5).
- **Mundo por dentro** (confirmar sobre uno): al mayor aumento que quepa (×3 como mucho), con el cursor de nodo en nodo.

Teclas (las que tenga puestas el jugador; el pie las dice): flechas, moverse; `ow_accept`, mirar de cerca o la ruta; `ow_back`, volver a la carta,
quitar la ruta o cerrar; `ow_explore` (C), la banderita; `ow_levels` (L), la lista de ese mundo; `ow_map` (M), cerrar. BF no se mueve.

## Qué se ve

- **Nada** de un mundo que no se sabe que existe.
- **Una nube con su forma y `???`** si solo se ha visto una puerta que lleva a él.
- **Un mundo visitado**: 30 px alrededor de los caminos abiertos y los nodos alcanzados; el resto, bajo nubes. Los nodos sin alcanzar no se dibujan.
- **Un mundo entero**: sin nubes, cuando se ha llegado a todos sus niveles y tiendas (palacios incluidos).

**La dificultad media de un mundo visitado** (él, 28/12/2026) sale en la columna con su barra de colores, y también en la cabecera de la lista de niveles (`level-list.md`): `OverworldData.worldDifficulty`, la media de sus canciones normales, sin los remixes.

No se guarda nada de esto: sale de los caminos abiertos, lo superado y `isWorldVisited`. «Alcanzado» es poder ir andando desde donde está BF, o desde el
nodo en que empieza la partida.

Marcas: torre (castillo), bolsa del color del tendero (tienda), `!` del color de su carta (interruptor), tubería o estrella (puerta), candado (camino
cerrado), estrella pequeña (camino que pide todas las estrellas), un aro con un «?» del color del tendero (pista) y la cabeza de BF.

## La ruta

La más corta por lo abierto; si no la hay, la que menos caminos cerrados cruza. Amarilla lo abierto y roja lo cerrado; una puerta, en arco. La columna
dice hasta tres pasos, uno por mundo, y las canciones que hay que ganar. Solo pasa por mundos visitados.

**El camino que marca Raymond** (él, 30/12/2026; `raymond.md`, «Su página no la apaga»): si no hay otra ruta puesta, el mapa se abre con la suya a Broken Reality o a Unbeatable. Es la única que cruza mundos sin visitar: ahí se corta en la puerta, su nombre sale como `???` y la columna dice que el resto está más adelante, donde no se ha estado (`map_road`). BACK la quita del todo.

## Las pistas

Cada tienda tiene una fila en `TALK`: `SECRETS` (Gaster), `Rumors` (Infemme), `Gossip!` (Tetoling) y `Spoilers` (Spongephanes). Da gratis la siguiente que
aplique: mundo visitado, secreto sin hacer y sin contar. Contarla pone su marca, que se quita sola al conseguirlo. Cuando ya las ha contado todas,
repite las que faltan por hacer.

**Si se insiste, lo explican del todo** (él, 30/12/2026; pedido 103): preguntar otra vez cuando la última sigue sin hacer no da una nueva, sino la misma con todas las letras (`clear`: qué nivel, qué hay que hacer y qué se abre), en palabras del tendero. Primero se explican las ya dichas y sin explicar; con todas explicadas, vuelven las nuevas y, sin nuevas, las repite explicadas (`MapHints.next`, `words`, `give`). Las explicadas, en `mapHintsClear`.

En el mapa, el nodo dice de quién es la pista (`HINT - INFEMME`, de su color), su frase, qué abre y qué pide. Si no cabe todo en la columna (dos pistas en el mismo nivel, o el camino cerrado), primero se quitan los rótulos (`OPENS`, `NEEDS` y «L: see its stars») y, si aún no cabe, las frases, de la última a la primera (`writeHints`).

Desde el 30/12/2026 (él) hay **31 pistas**: las 18 de caminos secretos y 13 de **cosas que les interesan**, los objetos por los que cada uno paga bien y su key item. En `data/overworld_hints.json`, las de camino llevan `to` (el nodo que abre) y las de cosas, `item`: el objeto que da ese nivel al ganarlo
(`item` del nodo) o con todas sus estrellas (`keyItem`). Esas se quitan al conseguirlo (`MapHints.done`) y en la columna sale su dibujo con su nombre. Las nuevas van **siempre al final del archivo**, con `after` (el id de la que va delante en su turno): `dialogos.bat` guarda por número cuáles ha revisado él. Si dos tenderos marcan el mismo nivel, un aro dentro de otro y cada «?» a un lado.

## Invariantes (no romper)

- Quitando el camino que marca ella misma, el mapa **no dice nada** de Raymond, las llaves, la Shutdown Note ni lo que esconden los tenderos. Un cierre con llave dice solo `It is not open
  yet`; la salida de W13 a Lost World, `The road behind the big castle is not open yet.` Una tienda sin alcanzar es `???`.
- Usa las reglas de `OverworldData`; si cambian, el mapa cambia solo. No copiar condiciones aquí.
- `ow_map` no puede llevar `NONE` en sus teclas por defecto (ver `level-list.md`).
- Los mundos `zz_` no salen, y en ellos la tecla no hace nada.
- **Abre al momento** (25/12/2026; antes se quedaba parado): sale la ventana con «Drawing the map...» y una barra, y los mundos se pintan de uno en uno, sin parar el juego; mientras, solo se puede cerrar.
  Los mundos pintados se guardan (unos 6 MB) y solo se repintan los que han cambiado (`WorldPicture.signature`: caminos, nodos y decorados de ese mundo). Medido en la debug: la ventana, 33 ms;
  los 20 mundos la primera vez, 1,8 s; al volver sin cambios, nada. El editor los olvida (`forget`).

## Su tutorial

Cuatro hojas (`OverworldTutorialSubState`, `atlas` a `atlas-marks`; 25/12): qué se ve y las nubes, todas las teclas, la ruta con sus dos colores y qué es cada marca. Si cambia una función del mapa, cambia ahí.

## Datos

`mapHints` (ids contados), `mapHintsClear` (los que ya se han explicado del todo) y `mapFlag` (`{world, node}` o nada), en `ProgressSetter.STORY_FIELDS`.

## Cómo se prueba

`-overworld <mundo> -practice -map -mute` lo abre solo. Con `-map-in <mundo> [nodo]` se abre dentro de ese mundo, con la ruta a ese nodo, y con
`-map-out` además, en la carta. `-hints all` (o sus ids, con comas) da esas pistas por contadas. `-fresh -stars <claves>` prepara cuánto se conoce. En la consola dice cuánto ha tardado en pintar.

## Historial

- 30/12/2026 (él): llevando un key item que aún no se ha enseñado, la tienda de su dueño, si ya se la conoce, sale con un aro dorado y un «!» (`MapMarks`, `call`; `WorldMapSubState.keyFor`), y con el corazón encima dice «Bring the Heart Locket here.» (`key_shop`). Al reconocerlo él, se quita.
- 30/12/2026 (él): el camino que marca Raymond.
- 30/12/2026 (él): al insistir, cada pista se explica del todo (`clear`).
- 30/12/2026 (él): las pistas marcan también objetos y key items, y la marca es un aro con un «?» del color del tendero (su maqueta) en vez de una chincheta.
- 28/12/2026 (tarde): el mundo elegido lleva su cuadro amarillo también cuando es de los ocho del mapa principal (antes solo los de los recuadros). Ahí rodea su tierra, no su dibujo entero, que pisa el de los vecinos (`WorldPicture.shore`).
- 28/12/2026: la dificultad media de cada mundo; ocho pistas nuevas para los secretos de Crucify, Overhead, W2X, el Star Road y W13 (dieciocho en total); los recuadros del Star Road y de W4, que asomaban por fuera, en su sitio.
- 25/12/2026: hecho. Forma elegida por el usuario: la carta (A) con las nubes de la D sobre lo no visto.
- 25/12/2026: abre al momento, con aviso mientras dibuja, y solo repinta lo que ha cambiado.
