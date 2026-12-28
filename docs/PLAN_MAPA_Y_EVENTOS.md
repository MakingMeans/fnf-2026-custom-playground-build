# Mapa y eventos del overworld

**Aprobado por él el 25/12, para meterlo al final del súper plan antes de compilar:** los eventos **1 a 9** y el mapa, con
la **forma A (carta) y las nubes de D sobre lo no visto**. La luz de casa, que estaba aplazada, se hizo el 25/12.

Maquetas y vídeos en `.claude/mapa-hollow/` (local), montados con los dibujos, los sonidos y los JSON del juego; no son
capturas. Se rehacen con `python maqueta_mapa.py`, `maqueta_mapa_b.py`, `maqueta_mapa_opciones.py`, `maqueta_mapa_final.py`, `maqueta_eventos.py`, `videos.py <carpeta temporal>`
y `maqueta_eventos_nuevos.py`.

No se toca el grafo: ni caminos nuevos, ni islas, ni mundos rediseñados.

## 1. Eventos

El puente de W12 sigue siendo el grande. Estos son cortos y de tono distinto. Todos los vídeos seguidos:
[todos_los_eventos.mp4](../.claude/mapa-hollow/videos/todos_los_eventos.mp4) (2:30).

### Reglas de todos

- Una sola vez. Salta al andar un camino normal, como `fallDue()`.
- No abre, cierra ni cuesta nada. No enseña nada que un tendero esconda ni da pistas de Raymond.
- Los silenciosos duran 11 s como mucho; los que hablan, unos 22 s. Sus cuadros se pasan como cualquier diálogo.
- Nunca dos en el mismo paseo. No saltan al explorar con `C`, en el editor ni en las pruebas.

### Los 19 mundos

| Mundo | Evento | Si no lleva, por qué |
|---|---|---|
| W0 Warp Zone | — | Es el sitio de paso y se cruza muchas veces |
| W1 Meadow of Harmony | La luz de casa | |
| W2 Ripped Cliffs | — | Muy pronto en la partida y ya tiene rocas que se rompen |
| W3 Iron Blue | — | Su escena es la tienda de Gaster |
| W4 Paths of Ruin | — | Ya tiene derrumbes |
| W5 Metallic Madness | 5 | |
| W6 Mad Forest | 4 | |
| W7 Lament of Innocence | 1 | |
| W8 Tropic of LARPing | 2 | |
| W9 Niagara Falls | 6 | |
| W10 Dwelling of Doom | 8 | |
| W11 Sky Sanctuary | 7 | |
| W12 Circle of the Moon | El puente | |
| W13 Valley of Despair | 9 | |
| W14 Abyss of Sorrow | 9, si no saltó en W13 | |
| W1X Twilight Pass | — | Es un cruce y ya tiene su atardecer |
| W2X Belmont Pass | — | Ya tiene su terremoto y su niebla |
| W3X Rondo of Return | — | Ya tiene su terremoto y su nieve |
| Lost World | 3 | |

### Aprobados (24/12)

| # | Evento | Camino (id) | Qué pasa | Qué queda | Usa | Lámina |
|---|---|---|---|---|---|---|
| 1 | El bosque te mira | `world7`: `w7-6` → `w7-7` | Se apaga la música, los ojos de los árboles se encienden de lejos a cerca y BF mira atrás. Sin texto | Un árbol que parpadea | Casillas de W7, `sounds/w7/powercut` | [10](../.claude/mapa-hollow/10_evento_w7_bosque.png) |
| 2 | Era un decorado | `world8`: `w8-2` → `w8-3` | Palmeras y árboles caen como cartón, con listones; Spongephanes grita y todo se levanta | Una palmera torcida | Casillas de W8, `shops/phanes`, `sounds/w8/door` | [11](../.claude/mapa-hollow/11_evento_w8_decorado.png) |
| 3 | GOOD LUCK | `worldl`: `wl-4` → `castillo` | Las estrellas de LOST WORLD se sueltan y escriben GOOD LUCK antes de Hakurei II | Vuelve a LOST WORLD al ganarla | `overworld/worldl/stars`, `sounds/danmaku/letter` | [12](../.claude/mapa-hollow/12_evento_lw_good_luck.png) |

Frases del 2: `CUT! CUT!! Who leaned on the scenery?!` · `...It was YOU. Marvelous. Very natural.` · `Places, everyone!`

### Aprobados (25/12)

| # | Evento | Camino (id) | Qué pasa | Qué queda | Nuevo (lo demás ya está) | Lámina |
|---|---|---|---|---|---|---|
| 4 | Código de vestimenta (Tetoling) | `world6`: `w6-4` → `tienda` | Árboles, matas, castillo y BF acaban con taladros de Teto; ella cambia de traje en cada cuadro | BF los lleva hasta salir de W6; un árbol, para siempre | El taladro (7×11 px) | [14](../.claude/mapa-hollow/14_evento_w6_tetoling.png) |
| 5 | Una cereza en mi mundo (Femme) | `world5`: `w5-7` → `tienda` | El mundo se emborracha, su mano levanta a BF creyendo que es una cereza y lo devuelve donde estaba. **Solo su mano y su cuadro de texto, sin sus dibujos** (desentonan con el pixel art) | Una moneda dando vueltas | La moneda y el vaivén | [15](../.claude/mapa-hollow/15_evento_w5_femme.png) |
| 6 | La cascada sube (**quitado por él el 25/12**) | `world9`: `w9-2` → `w9-3` | El río se para, sube deshecho en gotas y cae de golpe. Sin texto | De vez en cuando sube una gota | Las gotas y el ruido del agua | [16](../.claude/mapa-hollow/16_evento_w9_cascada.png) |
| 7 | No estás andando solo | `world11`: `w11-4` → `w11-5` | Unas huellas descalzas salen de la colina, siguen a BF, se paran con él y lo adelantan. Sin texto | El rastro hasta salir del mundo | Huellas, crujido y acercamiento de cámara | [17](../.claude/mapa-hollow/17_evento_w11_huellas.png) |
| 8 | Algo en el pantano | `world10`: `w10-3` → `w10-4` | Una sombra enorme nada bajo BF y asoman dos ojos. Sin texto | Burbujas sueltas | Sombra, ojos, retumbo y burbujas | [18](../.claude/mapa-hollow/18_evento_w10_pantano.png) |
| 9 | Ahora te agarra a ti (Raymond) | `world13`: `w13-4` → `w13-5`, o el primer paseo por W13 o W14 | El juego se hace ventana y ella la agarra, la sacude y la pone del revés; la devuelve 8 píxeles corrida y dice `Almost.` | Nada | Nada: sus caras y sonidos | [19](../.claude/mapa-hollow/19_evento_raymond_ventana.png) |

- **4**: `EXCUSE ME. You walked into MY forest wearing THAT?` · `Don't move. Don't breathe... TADA!` ·
  `Dress code, bestie. Trees included.` · `You look like a happy fella!` (nota suya)
- **5**: `Mmh... there's a cherry in my world.` · `*hic* ...Wait. Cherries don't have legs.` ·
  `My mistake. Back you go.` (nota suya)
- **9**: `There you are.` · `Not him. YOU. On your side of the glass.` · `...Relax. I put it back.` · `Almost.`
  Solo después de la caída del puente (`raymondFall` hecha, de `PLAN_SUPER.md`) y antes del final bueno. Con el juego en
  ventana se mueve la de verdad y vuelve a su sitio; a pantalla completa se dibuja como en el vídeo.
- **7**: W11 va justo antes del puente. Si el puente debe seguir siendo el primer susto, se pasa a después o se quita.

Dibujos y sonidos nuevos, listos para copiar: `.claude/mapa-hollow/arte/` y `sonidos/` (`python exportar.py`). Los tiempos
de cada evento, en su función de `videos.py`.

### La luz de casa

`world1`: `salida-sur` → `w1-2`. Atardece y GF habla desde dentro; desde el 25/12 por la tarde habla Raymond ([13](../.claude/mapa-hollow/13_evento_w1_casa.png)). Se
aplazó porque rozaba la historia; programado el 25/12, con la historia ya aprobada (`docs/specs/map-events.md`).

## 2. El mapa

**Elegido por él (25/12):** «Me gusta el A, pero me gustaría que uses el A implementando lo de la niebla para lo no visto».
Maquetas: [empezando](../.claude/mapa-hollow/20_mapa_empezando.png), [a medias, con ruta](../.claude/mapa-hollow/21_mapa_a_medias_ruta.png),
[casi completo](../.claude/mapa-hollow/22_mapa_casi_completo.png), [dentro de un mundo](../.claude/mapa-hollow/23_mapa_dentro_de_un_mundo.png),
[una marca](../.claude/mapa-hollow/24_mapa_marca_de_femme.png). Las otras formas que vio, en la
[comparativa](../.claude/mapa-hollow/00_las_cuatro_formas.png).

### Las nubes

- Cubren la tierra que no se ha visto, en la carta y dentro de un mundo. No hay boceto azul ni contornos de puntos.
- Se ve 30 px de mapa alrededor de los caminos abiertos y los nodos alcanzados; con el mundo entero recorrido, ninguna.
- Un mundo que solo se conoce de oídas es una nube con su forma y `???`.
- Rutas, marcas e iconos van por encima de las nubes.
- Son de píxel, hechas con bolas (sombra, medio y luz) y bultos en las zonas grandes: `clouds` en
  `maqueta_mapa_opciones.py`, `fog_over` y `bumps` en `maqueta_mapa_final.py`.

### Abrir y cerrar

`M` (mando: gatillo derecho), acción nueva `ow_map`. Se cierra con `M` o volver. BF no se mueve. Se abre en la carta, con
el cursor en el mundo de BF.

### Dos vistas

- **Carta**: los ocho mundos del mapa principal en su sitio real y los otros once en recuadros alrededor, unidos por líneas
  de puerta. Con poco visto se acerca sola (x1,5, x1, x0,75 o x0,5).
- **Mundo** (`ENTER` sobre uno): a pantalla completa, con sus nodos.

### Qué se ve

| Nivel | Cuándo | Cómo sale |
|---|---|---|
| Nada | No se sabe que existe | No sale |
| De oídas | Se ha visto su puerta o hay una pista | Nube con su forma y `???` |
| A medias | Visitado | El dibujo del juego alrededor de lo andado; el resto, bajo nubes |
| Entero | Alcanzados todos sus niveles y tiendas, palacios incluidos | Sin nubes |

Al recorrer un mundo entero, su dibujo se rellena del todo (pedido por él, 24/12). No hace falta guardar niebla: sale de
los caminos abiertos, los nodos alcanzados y `isWorldVisited`.

| Marca | Significa |
|---|---|
| Torre | Castillo |
| Bolsa del color del tendero | Tienda (Gaster blanco, Femme rosa, Tetoling rojo, Spongephanes amarillo) |
| `!` del color de su carta | Interruptor |
| Tubería o estrella | Puerta a otro mundo |
| Candado | Camino cerrado |
| Estrella pequeña | Camino que pide todas las estrellas |
| Chincheta | Pista de un tendero |
| Cabeza de BF | Estás aquí |

### Cursor y texto

Las flechas saltan al mundo (en la carta) o al nodo (en el mundo) conocido más cercano en esa dirección. La columna derecha
dice:

- **Mundo**: nombre, castillos, puertas, caminos cerrados, interruptores `n/8` y marcas.
- **Canción**: nombre, mundo, `OPEN`, `BEATEN` o lo que falta para abrirla. Si da un camino secreto,
  `All stars open a secret road`.
- **Camino cerrado**: `Beat <song> to open it`, o `It opens from the other side`.
- **Tienda o interruptor**: su nombre y cómo se llega.

### Cómo llegar

`ENTER` sobre un nodo dibuja la ruta desde BF: línea amarilla (en arco si cruza una puerta) y, en la columna, tres pasos
como mucho, uno por mundo. Si está cerrado, el tramo que falta sale en rojo con las canciones que hay que ganar. No mueve
a BF.

### Con la lista de niveles

El mapa dice **dónde y por dónde**; la lista (`L`), **qué canciones, estrellas y récords**. El mapa no repite ni récords ni
premios. `L` sobre un mundo abre su lista.

### Lo que el mapa calla

Raymond, las llaves, la Shutdown Note y todo lo que esconden los tenderos. La salida de W13 al Lost World solo dice
`The road behind the big castle is not open yet.` Con el puente de W12 roto, el mapa aplica la misma regla que el mundo.

### Banderita

Una sola, puesta por el jugador sobre cualquier nodo conocido (aprobada). No está en las maquetas.

## 3. Pistas

Cada tienda tiene en su `TALK` una fila propia: Gaster `SECRETS`, Femme `Rumors`, Tetoling `Gossip!`, Spongephanes
`Spoilers`. Da la siguiente pista que aplique, gratis y sin duelo ni quiz: solo si el mundo del destino está visitado, el
secreto sigue sin hacer y no está marcado. La frase pone la marca
([en la tienda](../.claude/mapa-hollow/04a_pista_en_la_tienda.png), [en el mapa](../.claude/mapa-hollow/04_marca_de_femme.png)).
La marca se quita sola al conseguirlo.

Aunque no se pida ninguna, todo nodo alcanzado que dé un camino secreto ya sale con su estrella en el mapa.

| id | Tendero | Chincheta en | Destino (cómo se abre) | Frase |
|---|---|---|---|---|
| `yellow` | Gaster | `world1` `w1-2` | `palacio` (estrellas de Lo-Fight, luego Parish) | `THE BLUE HOUSE.` / `YOU LEFT IT HALF DONE.` / `TAKE EVERY STAR.` / `THEN WALK WEST.` |
| `bad-day` | Gaster | `world1` `w1-8` | `w1-9` (estrellas de Bad Day) | `THE WATER UP NORTH.` / `BAD DAY. ALL OF IT.` / `A SWIM OPENS. EAST.` |
| `green` | Gaster | `world2` `w2-5` | `palacio` (estrellas de Vivacious) | `GREEN. ON THE CLIFFS.` / `RIGHT ABOVE VIVACIOUS.` / `IT WANTS EVERY STAR.` |
| `red` | Tetoling | `world4` `w4-1` | `palacio` (estrellas de Atrocity, luego Your Demise) | `Red! MY color!` / `It's in the hot place.` / `Do EVERYTHING in the` / `first song there!` |
| `brown` | Tetoling | `world10` `w10-4` | `palacio` (estrellas de Abandoned) | `Brown is SO in!` / `The swamp has one.` / `That left-behind song?` / `Don't leave it half done!` |
| `orange` | Spongephanes | `world8` `w8-1` | `palacio` (estrellas de Barnacles) | `Ladies and gentlemen!` / `An ORANGE button!` / `Right on my island!` / `Act one, every star!` |
| `purple` | Spongephanes | `world9` `w9-2` | `palacio` (estrellas de Sorry Missclick) | `Behind the waterfall` / `show, the second act!` / `Miss nothing.` / `Not one star, darling!` |
| `blue` | Femme | `world5` `w5-4` | `palacio` (estrellas de Fight or Flight) | `My own backyard, sugar.` / `Fight, or fly.` / `All of it. The blue one` / `sits right below.` |
| `twin-exit` | Femme | `world12` `w12-5` | `estrella-w1x` (estrellas de Godspeed) | `Up among the moons,` / `the fastest song.` / `Give it everything and` / `a second door shows up.` |
| `black` | Femme | `worldl` `castillo` | `palacio` (ganar Hakurei II) | `The lost place has a black` / `one. Win at the end of` / `the road. That's all.` |

Cada trozo es una línea; van de dos en dos por globo, como el resto de sus frases. Si una estrella del destino pide una
llave escondida, la pista no la menciona.

Cuando no queda ninguna: `NOTHING LEFT. STOP ASKING.` · `Dry, sugar. You drank it all.` ·
`Nothing left! I checked every pocket!` · `That's all, folks! No more secrets tonight!`
Si quedan, pero en mundos sin ver: `GO FURTHER. THEN ASK.` · `Come back better travelled, sugar.` ·
`Go see more places first!` · `Stay tuned! Explore more!`

## 4. Para programarlo

### Datos nuevos de la partida

| Campo | Qué es |
|---|---|
| `mapHints` | Ids de las pistas ya dadas |
| `mapFlag` | `{world, node}` de la banderita, o nada |
| `mapEvents` | Ids de los eventos ya vistos |

Los tres van en `ProgressSetter.STORY_FIELDS` (partida nueva los borra).

### Archivos

| Archivo | Cambio |
|---|---|
| `source/substates/WorldMapSubState.hx` | Nuevo: la pantalla. Se abre como `LevelListSubState` |
| `source/backend/MapRoute.hx` | Nuevo: grafo y búsqueda, con las reglas de `OverworldData` (`tools/world_graph.py` las resume) |
| `source/backend/MapHints.hx` | Nuevo: qué pista toca y qué marcas hay |
| `source/objects/events/` | Nuevo: un archivo por evento, al modo de `BridgeFall` |
| `assets/shared/sounds/events/` | Nuevo: agua, retumbo, burbujas, crujido y chasquidos (en los vídeos están sintetizados) |
| `assets/shared/data/overworld_hints.json` | Nuevo: `id`, tendero, `world`, `node`, destino, frases |
| `assets/shared/data/overworld_chart.json` | Nuevo: dónde va cada recuadro en la carta |
| `source/states/OverworldState.hx` | Abrir el mapa; disparar eventos junto a `fallDue()` |
| `source/states/ShopState.hx` | La fila de pistas en `TALK` |
| `source/backend/ClientPrefs.hx`, `options/ControlsSubState.hx` | `ow_map`: `M` y `RIGHT_TRIGGER`, sin `NONE` |
| `source/backend/ProgressSetter.hx` | Los tres campos |

### Notas

- El dibujo de cada mundo sale de sus `sprites` y `paths`: el recorte y las nubes se hacen por código, sin arte nuevo.
- Posiciones de los recuadros de las maquetas (px de pantalla a x0,5): ver `CPOS` en `.claude/mapa-hollow/maqueta_mapa.py`.
- Memoria: hornear cada mundo a una sola imagen al abrir el mapa y soltarlas al cerrar.
- Para probar sin teclado: argumentos `-map` y `-event <id>` en debug, como `-bridge-fall`.
- Orden: mapa (carta y mundo), ruta, pistas, eventos.
