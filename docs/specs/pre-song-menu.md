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
  `dodge` (que no le dé ningún ataque del rival: `PlayState.attackHits` a 0; su escenario los cuenta y, si la canción no tiene, vale -1 y no se gana),
  `space` (fallar `value` notas de ESPACIO o menos, o ninguna sin `value`: `PlayState.spaceMisses`, que cuenta `VampStage`; las que tocan solas la
  carta o el bloque café valen, desde el 27/12/2026). `misses` con `value` 1 se lee «Don't miss a single note».
  **Desde el 21/12/2026** (`OverworldData.takeStars`, que recibe además un `SongStats` que arma `PlayState.songStats()`):
  `fc` (combo completo: 0 fallos, sin contar los que borra la primera Eraser o se come el Old Ring, desde el 27/12/2026, igual que en `misses`, `sloppy` y `nohit`; «Get a full combo»), `hearts` (acabar con `value` corazones o menos; `PlayState.heartsLeft`, que lleva
  `UrsedStage`: 0,5 = medio corazón, 3 = los tres; «Win with only half a heart left»), `sloppy` (bad + shit + fallos ≤ `value`),
  `danmaku` (**«Beat the danmaku»**, 22/12/2026: la estrella de un castillo con `danmaku`; la da `DanmakuState.win` al ganarlo **desde el mapa**, no `takeStars`; ver `danmaku.md`; va en la **primera fila**, encima de «Beat the song normally»), `nogear` (ningún objeto ni carta en uso: `Items.active`/`Cards.active` vacíos al acabar) y `health` (vida al acabar, de 0 a 100 %, por
  encima de `value`; la barra va de 0 a 2). `dodge` habla de **rayos** («Take 5 lightning hits or less» / «Dodge every lightning bolt»): hoy
  solo lo usa Let There Be Light. **Cat Patella** (21/12/2026): `nohit` (ni un fallo ni un golpe del alma).
  **Nueve más el 23/12/2026** (W4 en adelante): `combo` (el mejor combo llega a `value`), `bad` (tocar `value` notas malas o menos, con la carta roja también; `PlayState.badHits`),
  `steady` (la vida no baja nunca del `value` %; `lowestHealth`), `gauge` (el contador de la canción no pasa de `value`: miedo, calor...; el escenario lo da con
  `PlayState.trackGauge(v)`), `own` (acabar con `value` o más de lo que cuente el escenario en `PlayState.ownScore`: anillos, seguidores, toques a la nariz), `secret`
  (encontrar el secreto de la canción), `with` (ganar con la carta o el objeto `key` en uso), `holds` (soltar `value` notas largas o menos; `holdsLost`) y `ghost` (pulsar en
  vacío `value` veces o menos; `ghostTaps`). Y una más ese día, por Zavodila: `revive` («Win after a 1-Up saves you»), ganar en la misma partida en que un 1-Up te ha salvado
  (`PlayState.livesSpent`, que suma `itemSavesLife`); en el editor, `salvado`.
  **`platform`** (27/12/2026, él): «Beat the platform level», en los cuatro castillos amarillos con nivel (The Uprising, Cataclysm, World of Chaos y Hakurei II). La da pasar el nivel **desde el mapa**; va la primera, como la del danmaku.
  El orden es el mismo que con el danmaku: **menú de la canción → nivel, solo si no se ha pasado nunca → canción** (antes salía el nivel sin avisar). Quien ya lo tenía pasado la recibe al entrar en el mapa.
  **`raymond`** (24/12/2026, solo Broken Reality): «Survive Raymond». Como `danmaku`, no la da `takeStars`: la da `RaymondFinale.survive()` al aguantar su batalla (`raymond.md`). Mientras falte, superar la canción no abre `unlocks`.
- **Texto propio** (23/12/2026): `text`, opcional, cambia lo que se lee (en inglés): los huesos de Atrocity, los caparazones de Paranoia, las palmadas, los anillos...
  Sin él, sale el texto general del tipo.
- **Id de misión** (21/12/2026): un campo `id` opcional en la misión (`{"type":"dodge","id":"0","value":0}`) deja tener dos del mismo tipo en un
  nodo. Su clave de progreso es `mundo::nodo#star-<tipo>#<id>`; sin `id` sigue siendo `#star-<tipo>`, así que **las claves de las misiones que ya
  existían no cambian** (la partida las conserva). En el editor se escribe `tipo#id valor` (`esquivar#0 0`). `OverworldData.starName`/`starKey`
  construyen el nombre y la clave; borrar o renombrar un nodo arrastra todas sus claves `#star-`.
- Partida: `mundo::nodo` (la primera estrella) y `mundo::nodo#star-<misión>` (o `#star-<tipo>#<id>`). `songMisses`, el mejor número de fallos de cada canción.

## Comportamiento

- **Broken Reality con una maldición encima** (él, 30/12/2026): en el sitio de las estrellas, un aviso con la maldición, que aconseja quitársela «a menos que se quiera ver un final distinto». Cada vez que se abre, mientras se lleve (`PreSongSubState.buildCursed`, `RaymondFinale.cursedAt`; textos, `cursed_castle` en `game_lines.json`). Las estrellas no se ven entonces: con una maldición no se llega a su batalla. Al confirmar empieza su escena (`OverworldState.meetCursed`), no la canción.

- **Arriba y abajo** cambian entre NORMAL y REMIX, en el mismo hueco, con las flechas encima y debajo. **Izquierda y derecha** pasan a BACK. ESC sale siempre.
- El remix está en gris con candado hasta superar la normal, pero se ven su portada y sus datos.
- Las misiones que no son el remix valen jugando **cualquiera de las dos** (21/12/2026; antes, solo la normal). Se pueden sacar en intentos
  distintos y nunca se pierden.
- **Orden de las filas** (`OverworldData.stars`): «Beat the danmaku», si el nodo la tiene, va la primera; luego la canción normal y las demás misiones. Es solo el orden en que se ven
  (también junto al nombre en el mapa y en la lista de niveles): **los caminos y todo lo que depende de «superar el nivel» siguen mirando la clave del nodo** (la canción), nunca la
  estrella del danmaku. Con 4 filas ya cabía (`buildStars`, paso 46); con 5 (Silly Billy, 23/12/2026), paso 38.
- Con todas las estrellas, el nodo abre su camino secreto o da su objeto o su key item (`keyItem`, `items.md`; 23/12/2026). Un nodo sin misiones sigue con la salida secreta de antes (`secretMode`).
- **Si da las dos cosas, se ven las dos**, una encima de la otra (él, 27/12/2026; antes solo el camino): *The Uprising* (Heart Locket) y *Crucify* (Bible), con «ALL STARS» arriba; *Scarlet*, la nota con «BEAT IT» y el camino con «ALL STARS» (`buildBothPrizes`).
- **Que ya se llegue desde el otro lado no quita el secreto** (él, 29/12/2026: el menú decía «Road already open!» en Godspeed sin haberla jugado, porque su estrella se había abierto desde el Star Road): el menú y la lista de niveles dicen siempre «Opens a secret path», y el mapa explica que solo se ha usado desde el otro lado (`OverworldData.secretOpenAlready`).
- **Lo que una canción solo lleva en el mapa** va en su nodo (29/12/2026; lo usaba Choma, que desde el 30/12 lo lleva también en Freeplay: hoy, ninguna): `mechanics`, que el menú suma a las de `freeplay.json`, y `together`, su dificultad ahí.
- La dificultad son cuadritos de un solo color según el nivel, de verde (1) a rojo (10).
- **La segunda, escondida en todas partes** hasta descubrirla (`SecondSong.known`): también en Freeplay (sale como cerrada) y en los créditos largos (solo el nombre de la primera), desde el 29/12/2026.
- **Un nodo con dos canciones** (`nextSong`; Fate y Gotta Go, 27/12/2026, en W13 desde el 29/12): el menú suma la duración y la EXP, enseña la dificultad del conjunto (`together`; si no, la mayor), las mecánicas de las dos y la precisión de cada una. Las misiones miran las dos juntas. **Hasta que se llega a la segunda, no se dice** (28/12/2026; `backend/SecondSong`, partida `secondSongs`): el menú es el de la primera, y las misiones enseñan su texto `before` («???» la que hablaría de las dos).
- **EXP** = segundos × multiplicador por dificultad (×0,5 con 1, ×1 con 5, ×1,5 con 10), por canción: el remix da la suya. Repetir da el 20 %, y entonces la de la primera vez
  sale tachada.
- Abajo a la derecha, sin texto, de 0 a 3 objetos en uso y de 0 a 2 cartas.
- En un castillo con `danmaku` pendiente, PLAY lleva a elegir jugable (`danmaku.md`).
- Los nodos de otros mundos tienen el mismo menú con una sola estrella y sin premio. Los interruptores no lo tienen.
- Con el título del mundo y CLEARED escritos en el marco del mapa, SECRETS solo sale si cabe (en W1 no cabe).
- **Solo mirar** (21/12/2026, la lista de niveles con L; `PreSongSubState(..., viewOnly = true)`): ENTER sobre un nivel de la lista (`level-list.md`) abre este mismo menú
  sin PLAY: solo BACK (con el corazón puesto), con el récord y la precisión de la fila «Best». Sin remix, BACK ocupa el sitio de PLAY; con remix, arriba y abajo siguen
  cambiando entre NORMAL y REMIX (en blanco, sin poder jugarlo). No escribe nada en la partida.

- **SONG y DANMAKU** (30/12/2026): en un castillo cuyo danmaku se pagó a Raymond, y mientras falte su estrella, el selector dice SONG y tiene la vuelta DANMAKU, con la jefa en vez de la portada, su lugar, la mejor puntuación, las cartas capturadas y las veces jugado
  (`choosing` y `danmaku` en `PreSongSubState`; `danmaku.md`, «Pagar por saltárselo»). SOUL, si lo hay, va detrás.
- **4 KEYS** (30/12/2026, él): con el Heart Locket ya reconocido por Gaster (`FourKeys.offered`), las canciones de 5 y 6 teclas tienen una vuelta más, «4 KEYS», y su remix, «4K REMIX»: el mismo nodo y las mismas estrellas, en 4 teclas (`song-sections.md`). Hasta tener el medallón no sale.
  La estrella de la tecla del medio (`space`) no se puede sacar así: sale en gris con «Not in 4 keys». `versions()` da la lista de vueltas del nodo.
- **RAYMOND** (24/12/2026): si se salió de una de sus batallas a medias, el nodo de Broken Reality o de Unbeatable tiene una opción más en el hueco de NORMAL/REMIX, y PLAY vuelve a la batalla sin jugar la canción (`RaymondFinale.waiting`).

## Invariantes (no romper)

- Los iconos de abajo a la derecha van **sin texto** y las cartas y los objetos no se prestan los huecos (decisión del usuario, 19/12/2026).
- Nada de BACK en el sitio de NORMAL/REMIX: BACK se elige con los lados.

## Cómo se prueba

`-overworld world1 -shot -presong` abre el del nodo donde está BF; con `-press "ow_down@3"`, el remix. `-node <id>` lo pone en otro nodo, `-stars world1::w1-2,...` da estrellas
y `-record lo-fight=<puntos>:<%>:<fallos>`, un récord. `-presong 4k` o `4kremix`, con `-key-on heart_locket`, en esa vuelta. Con `-check-worlds` se avisa de misiones mal puestas.

## Historial

| Fecha | Cambio |
|---|---|
| 30/12/2026 | La vuelta 4 KEYS, con el Heart Locket. Un objeto que presta una carta sale en gris donde esa carta no hace nada («No effect here») |
| 28/12/2026 | El secreto de los nodos con dos canciones (`before` y `together` en el nodo) y ocho misiones en los nodos 1 a 4 del Star Road: 437 estrellas |
| 25/12/2026 | `SOUL`, detrás de NORMAL, en los seis nodos de las almas (`souls.md`) |
| 25/12/2026 | Doce misiones `with` de carta: 420 estrellas en total (`worlds.md`) |
| 25/12/2026 | Gospel: bajo «Never drop below 30% health», mientras falte, «Needs the Blue Card or the Rosary» (`note(star)`). Tocando perfecto, Sarvente la baja al 20 % |
| 25/12/2026 | Las maldiciones, en su propia fila «Curses», debajo de Mechanics; bajo una misión de «no bajar de X %», un aviso si llevas Curse of the Injured; las misiones y mecánicas de ESPACIO dicen la tecla que se tenga puesta (`InputFormatter.withDodge`) |
| 24/12/2026 | Abajo, las maldiciones de Raymond que van a la canción (hasta tres dibujos y cuántas más); con «Beggar», los objetos salen apagados |
| 24/12/2026 | Misión `raymond` y la opción RAYMOND; misiones de W1X y W10 a W3X (408 estrellas en total) |
| 23/12/2026 | Misión `revive` (Zavodila), y la llave escondida de Sorry Missclick (`world9_key`) |
| 23/12/2026 | Nueve misiones nuevas (`combo`, `bad`, `steady`, `gauge`, `own`, `secret`, `with`, `holds`, `ghost`) y el texto propio de cada misión |
| 19/12/2026 | Hecho: menú, estrellas, misiones, remixes y EXP con multiplicador |
| 21/12/2026 | Las misiones valen también jugando el remix (lo pidió él) |
| 19/12/2026 | Misión `dodge` y premio `note` (Let There Be Light); con tres mecánicas, la letra encoge para que quepan |
| 21/12/2026 | Misión `space` (Violent y Vivacious, W2) y el texto de `misses` 1 |
| 21/12/2026 | Misiones `fc`, `hearts`, `sloppy`, `nogear` y `health`, id de misión (`tipo#id`) y textos de rayos para `dodge` (bloque 2 de `PLAN_CORRECCIONES_W1_W3.md`) |
| 25/12/2026 | Fuera la misión `karma` y la mecánica entera; Cat Patella tiene en su lugar «Let the soul get hit 2 times or less» (`dodge`, con `text`) |
| 21/12/2026 | Misiones `karma` (que el karma cubra `value` % de la vida que queda; `PlayState.karmaPeak`, solo Cat Patella: «Let karma poison 70% of your remaining health») y `nohit` (ni un fallo ni un golpe del alma: `misses == 0` y `attackHits <= 0`; «Don't miss a note or get hit by the soul's attacks») |
| 22/12/2026 | Misión `danmaku` («Beat the danmaku») en los castillos de W1, W2 y W3: primera fila, +1 de star power, no abre caminos |
| 21/12/2026 | Modo «solo mirar» (`viewOnly`) para la lista de niveles: sin PLAY, solo BACK |
| 27/12/2026 | Misión `platform` y el menú antes del nivel de plataformas en los castillos amarillos |
| 27/12/2026 | Weathergirl: `own` 60, la peor de sus dos hojas de dibujo (`PlayState.ownScore`, de `SketchPages`). Promenade: `combo` 100. La café, la roja y el Task Manager ya no gastan la estrella |
| 29/12/2026 | Fuera «Road already open!»: el secreto se anuncia siempre. Misiones cambiadas por él: Beathoven (`fc`), Last Course (`misses` 10), Casanova (`sloppy` 40) e I'm Talking to You (sin la carta azul): 436 estrellas |
