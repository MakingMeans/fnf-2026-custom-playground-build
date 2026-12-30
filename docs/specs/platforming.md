# Los niveles de plataformas

> Estado: programado, pendiente de la prueba del usuario · Última revisión: 28/12/2026

Doce niveles cortos, al estilo de Super Mario World (él, 25/12/2026): **ocho llevan al botón de cada interruptor** (sustituyen a la sala con el botón delante) y **cuatro están a la entrada de los castillos
amarillos con un key item**. Cada uno se pasa una vez y ya no vuelve a salir. No dan estrellas.

| Nivel | Dónde | Mecánica principal y de apoyo | Puntos de control |
|---|---|---|---|
| `w1` | Interruptor amarillo | Nubes azules; muelle y salto en la pared | 2 |
| `w2` | Verde | Suelo que no se toca dos veces; bloques que caen | 1 |
| `w4` | Rojo | Bloques que arrancan; los que se rompen, salto en la pared y los primeros pinchos | 2 |
| `w5` (torre) | Azul | Interruptores y compuertas, en tres pisos; muelle de pared | 2 |
| `w8` | Naranja | Burbujas; nubes rosas | 2 |
| `w9` | Morado | Viento; cristales | 2 |
| `w10` | Marrón | Bloque con flecha; troncos, suelo de tentáculos y pinchos | 2 |
| `wl` | Negro | Al compás: bloques de casete, y cristales para saltar a contratiempo; la escalera, el pasillo y las cortinas de colores. Luego MariSAD en su sala aparte y, detrás, el botón | 9 |
| `uprising` | The Uprising (W1X, `x1-4`) | El castillo por dentro, en tres plantas: llaves y puertas, pilares, montacargas, interruptores, suelo que muerde y bloques que arrancan. En el patio, MariSAD, el motor de las trampas y la primera carrera | 14 |
| `cataclysm` | Cataclysm (W2X, `castillo`) | Nada se queda quieto: lo que se cae, los dos huecos del negro, tirones, casetes, el bloque con flecha, el horno y las prensas; y al final, la huida del fuego (nueve tramos, 471 casillas), que lo vuelve a pedir todo sin pararse | 21 |
| `chaos` | World of Chaos (W3X, `castillo`) | El camino es el aire: el puente que se corta y una torre de nueve pisos con nubes, rosas, corrientes, rachas, burbujas y plumas, hasta caer sobre la puerta | 10 |
| `hakurei` | Hakurei II (Lost World, `castillo`) | De dos en dos: cada sala junta dos piezas que se necesitan. Camino con la escena de Raymond y, detrás, la carrera contra MariSAD | 12 |

En los ocho de interruptor, al final está el botón (los bloques de ese color se llenan y sale su carta); en los cuatro de castillo, la puerta (se abre el menú de la canción). **Cataclysm es imposible sin el
interruptor negro**: dos huecos que solo se cruzan sobre sus bloques. Cada uno enseña su pieza sin peligro, la usa en serio, le da una vuelta y acaba con un tramo que lo junta (él, 26/12/2026).

## Reglas (invariantes)

- **Morir no cuesta nada**: fundido y otra vez al último punto de control (o al principio). No hay vidas, enemigos ni tiempo.
- **De qué se muere** (él, 26/12/2026): de caerse, de **pinchos**, de un **pilar con púas**, **aplastado** entre un bloque que se mueve y algo sólido, y de tocar los tentáculos del suelo que solo se pisa una vez. Lo que
  se mueve empuja a BF, y solo lo aplasta si no tiene adónde ir; si le pilla por el borde (5 píxeles), se escurre. Los pinchos matan por dentro del dibujo, no por la punta.
- **Puntos de control**: la bandera (casilla `C`) se enciende al pasar, también saltando o volando por encima (hasta diez casillas sobre su suelo): no se puede dejar atrás sin él. Al volver, las llaves, puertas e interruptores quedan como estaban en ese momento; lo demás, como al empezar. Cuentan en el orden en que se tocan y cada uno una vez (28/12/2026): antes solo si quedaba más a la derecha que el anterior, y en una torre se sube en zigzag.
- **Se puede salir cuando se quiera** (ESC: seguir, volver al principio o salir) y dejarlo para otro día.
- **Los interruptores pulsados ayudan**: los bloques de su color son de verdad en todos los niveles; los demás, solo su contorno. Ningún nivel, menos Cataclysm, necesita uno.
- **A las puertas se entra pulsando arriba** delante de ellas (él, 26/12/2026): pasar por delante no hace nada. Sale una flecha, y la primera vez, la tecla. **Entrar es corto** (él, 26/12/2026): BF se pone de
  espaldas, en medio de la puerta, y la pantalla se cierra con los cuadros de SMW, los mismos con los que se entra en un nivel desde el mapa (`PlatformState.mosaic`; al empezar se abren igual). Sin los shaders, solo el fundido.
- **En los castillos, primero el menú de la canción**, luego el nivel (una vez) y la canción (él, 27/12/2026; `pre-song-menu.md`). Hasta pasar el nivel no se llega a la canción. Si el castillo ya estaba ganado (partidas de antes), no sale.
- **Sueltos, desde el menú principal**: PLATFORMING, debajo de DANMAKUS (él, 27/12/2026; `states/PlatformListState.hx`). Salen los ya pasados; no dan nada. Arrancarla sola: `-platform-list [-platform-list-all]`.
- **En Cataclysm, un cartel** antes de los primeros bloques negros (él, 29/12/2026), con el marco de la tabla de los controles: el interruptor negro, una flecha y su bloque. Al ponerse delante sale una frase (`platform_notice`): sin el interruptor negro no se pasa. Solo está mientras no se haya pulsado
  (`PlatformState.makeNotice`; el dibujo, `tools/build_platform_notice.py`). Además, tras dos caídas, la frase de antes.
- **Volver a entrar en un interruptor ya pulsado** (él, 29/12/2026): BF no sale; solo la vista del botón hundido, centrada, y el cuadro que lo dice. Cualquier tecla devuelve al mapa.
- Las teclas son suyas, en Opciones → Controles → PLATFORMING: mover (A y D, o flechas), **arriba** (W o flecha arriba), abajo (S), saltar (ESPACIO o Z) y correr (SHIFT o X). También con mando.
  Hasta el 26/12, arriba y abajo movían la cámara para mirar; con BF siempre en el centro, ya no.

## Los castillos y el Black Switch, por salas (él, 28/12/2026)

Los cinco que no son suyos (`uprising`, `cataclysm`, `chaos`, `hakurei`, `wl`) se han vuelto a hacer, con sus palabras delante: «más largos todavía, con más dinámicas, que se sienta rico y fluido pasarlos, que no se pueda saltar una cosa porque sí, que
todo tenga una razón de ser». Cada uno tiene su constructor (`tools/build_platform_<nivel>.py`) y su papel, con la idea y las salas en orden (`.claude/paralelo/plataformas/`, local):

- **Una idea por nivel**: el asalto a un castillo (The Uprising), nada se queda quieto (Cataclysm), el camino es el aire (World of Chaos), de dos en dos (Hakurei II) y al compás (Black Switch).
- **Son salas talladas en roca**, por plantas, unas encima de otras: no hay techo por el que saltárselas. Cada sala pide una cosa, la siguiente le da la vuelta, y la última lo junta.
- **Cada pieza lleva escrito su porqué** al ponerla (`por`, `por_suelo`), y hay una prueba que quita las piezas una a una: si la sala se pasa igual, está mal hecha (`atajos.py`, en «Cómo se prueba»). Las que empiezan por `libre:` sobran a propósito
  (el muelle para salir de un foso), las de `estorbo:` son lo que hay que esquivar y las de `cortina:` cierran el paso.
- **Medidas que salen de ahí**: huecos de siete casillas y tres de suelo (saltarse uno pide diecisiete, y un salto a tope da doce); el borde de la orilla lleva un pincho de lado para que quedarse corto y patear no valga; y las paredes por las que no se sube, forradas.
- **Quien lo conoce, no se para**: lo que va con reloj está puesto para que, llegando corriendo, toque pasar.
- **Un punto de control por sala.** El constructor no deja guardar el nivel si una bandera queda tapada.
- Si él hace o toca uno en el editor, pasa a ser `edited` y el generador lo respeta.
- **Los sucesos de Raymond, en sus castillos**: el motor en The Uprising, el fuego en Cataclysm (con su huida al final) y el puente en World of Chaos. Los niveles `test_*` siguen para probarlos sueltos.

**Antes de cada suceso hay un paseo corto y un punto de control** (él, 28/12/2026: «no tiene que ser apenas uno llegue»). Se prueban en su castillo con `plataformas.bat`, 22 (el incendio) y 23 (el puente).

**Morir devuelve cerca** (él, 28/12/2026): al principio de la sala. También hay punto de control a la puerta de la sala de MariSAD y a media huida de Cataclysm; las carreras llevan tres cada una.

## La escena de Hakurei II

En el tramo final, un camino en el que no se puede morir: BF va andando y **Raymond aparece de golpe delante de él** (él, 26/12/2026); **entonces frena, no antes** (él, 27/12/2026, en las cuatro escenas), y entran las barras negras. Va dibujada como en
SMW, sin luces ni parpadeos: no estaba y está, con el sonido de aparición de Sonic 3 (él, 26/12/2026). Dice cuánto le molesta que él siga en pie, se va andando por la derecha y salta al vacío. Las frases, `platform_hakurei` en `raymond/script.json`; cada una puede llevar una postura (`idle`, `front`, `back`, `up`).

Ella corre hasta **el borde del foso que tiene delante** (`edgeAhead`: donde se acaba el suelo que pisa BF) y salta ahí. Al crecer el nivel, el borde se tomaba del suelo de la carrera, al otro lado, y ella cruzaba el foso por el aire (él, 29/12/2026).

## MariSAD (él, 27/12/2026)

La Marisa de estos niveles es **MariSAD**, una IA que Raymond está creando a partir de Marisa porque se quedó sin «amigos», y que aún entrena (`docs/HISTORIA.md`; la idea, en `docs/PLAN_MARISAD.md`). Se la ve tres veces: carrera en The Uprising, carrera en Hakurei II y pelea en el Black Switch.

- **El traje** (él, 28/12/2026): en el primer encuentro, Raymond deja elegir entre cinco (negro, blanco, verde, morado y azul oscuro; `PlatformSuit`), pregunta si estás seguro y vale para toda la partida. Si el primer encuentro es en Hakurei II, Raymond comenta que ahí no tocaba conocerse (`suit_hakurei`). Probarlo: `-suit <black | white | green | purple | blue>`.
  El menú es **el escaparate**, su maqueta A (él, 29/12/2026): ella en grande y de frente, respirando, sobre el color del traje, y al cambiar da una vuelta; a la derecha, el nombre en su color y los cinco en casillas con el corazón debajo. Al preguntar, YES y NO con el corazón en NO, y la frase de Raymond sigue debajo hasta que se contesta (`asked`). Acaba por encima de la etiqueta de Raymond. Los nombres, en `suit_names` (`game_lines.json`). `-suit-tour`, con `-platform-demo`, pasa solo por los cinco.
- **Sin contorno azul**, ni ella ni lo que tira; la piel, la de Raymond (él, 28/12).
- **Personalidad** (él, 28/12): la de Marisa de verdad, directa y coloquial. Se presenta con la broma de la Marisa triste (con la foto que él puso, `platform/marisad_cry`). **Lleva la cuenta** de las carreras ganadas y perdidas y de las veces que BF cae ante ella (`PlatformLevels.count`), y lo suelta antes y durante la pelea, con frases cortas encima de ella que no paran nada.

- **No se teletransporta**: eso es solo de Raymond. Llega cayendo o corriendo, y se va igual.
- **Lo que dice al verte va por encuentros, no por niveles** (`PlatformLevels.marisad`: 0, no la has visto en ningún otro; 1, ya os conocéis; 2, ya la has vencido), porque a Hakurei II se puede llegar sin pasar por The Uprising. Se guarda en `platformEvents` (`marisad_uprising`, `marisad_hakurei`, `marisad_wl`). Probarlo: `-marisad <0 | 1 | 2>`.
- Todo lo que dice, en `raymond/marisa.json`; lo de Raymond con ella, en `raymond/castles.json` (`engine_race`, `engine_race_again`, `engine_order`). Se cambian en `dialogos.bat`.

### La pelea del Black Switch

`backend/platform/PlatformBoss.hx`, las reglas, paso a paso y sin dibujo, como `PlatformWorld`; `objects/platform/PlatformDuel.hx`, lo que se ve y se oye. En el JSON, `boss: {x, y, w}`: desde qué columna, la fila del botón y cuánto mide.

**En su sala** (él, 27/12/2026, por la noche): si el botón está **fuera** de `boss.x … boss.x + w`, la pelea va aparte (`PlatformBoss.apart`). La sala del Black Switch mide 18 casillas (la primera, 13; y por cada casilla de más ella descansa un poco más, `REACH`, para que no sea más difícil), con muros, techo alto y sin las siluetas del botón; los pilares tapan sus dos puertas. Ella espera dentro, a la derecha, con el interruptor en las manos (un dibujo de atrezo), y lo tira hacia la explanada; al vencerla, se le oye caer a lo lejos y BF sale a pisarlo. Con el botón dentro, como antes.

- **Empieza** a cuatro casillas del borde: BF se para, ella coge el interruptor (o ya lo tiene, en su sala), lo levanta, dice algo y lo tira fuera de la vista. **No es un cuarto** (él): caen del cielo **dos pilares** del mismo terreno, y al irse ella se levantan. Se vuelve ahí si se pierde, sin repetir la escena.
- **Ella, diez pisotones** (él, 28/12/2026: cinco se quedaban cortos); **BF, tres golpes** (él). Los tres corazones van en el centro del marcador, con el dibujo de Power Star (él), y las diez cabezas de ella, bajo los puntos, en dos filas. Solo se ven en la pelea: fuera, BF cae de un golpe, como siempre.
- **Aviso, ataque, descanso, siempre en ese orden**: 0,8 s con lo que va a usar encima de la cabeza, el ataque, y de 2 a 4 s quieta. Se la pisa cuando se quiera, menos con algo en alto o volando: entonces BF solo rebota. Tocarla no hace daño, salvo cuando cae en picado.
- **Cada pisotón trae su ataque** (`PlatformBoss.ORDER`): cosas prestadas, flor de fuego, Blazing Star, **Master Spark**, estrellas; capa, Asteroid Belt o Earthlight Ray (según el intento), Master Spark desde el aire, los orbes o Stardust Reverie, y el Master Spark que se le estropea. Si no consigue pisarla, el siguiente es otro al azar, para que no se repita.
  - **Lo prestado**, de Super Mario World: huevo, calabaza, llave y bola que caen donde está BF y botan cada una a su manera; flor de fuego (tres bolas bajas); capa (su sombra la sigue y dice dónde cae; se queda clavada); estrellas (tres que rebotan).
  - **Lo suyo, de Touhou** (él, 28/12/2026), con sonidos de Touhou: **Blazing Star** (embiste dos veces de lado a lado: la primera por el suelo, se salta; la segunda por alto, se queda uno abajo), **Stardust Reverie** (desde arriba le llueven estrellas), **Earthlight Ray** (columnas de luz con su aviso, hechas con la textura del Master Spark), **Asteroid Belt** (filas de estrellas de colores que cruzan la sala y dejan un hueco) y **los cuatro orbes** (le dan vueltas y los va lanzando).
  - **Los Master Spark** (él, 28/12/2026: los primeros, de verdad; solo se le estropea el último). El de lado sale de sus manos hasta la pared: apunta 2,2 s sin cambiar de lado, con una franja que parpadea cada vez más deprisa, y hay que ponerse detrás o saltarla antes. El de arriba lo dispara desde el aire hacia el suelo, después de seguir a BF y pararse. **El último**, con un solo pisotón por dar: sale a tirones y sin quemar, y a los 0,4 s se corta el rayo, **su sonido y la música, en seco**. Suena cómo se queda sin corriente (`spark_dies`), ella lo sacude y tose dos veces (`spark_sputter`), y a los tres segundos le explota en la cara. La música vuelve al rato (`PlatformDuel.hush`).
  - **La capa, con la pluma y en Blazing Star** (él, 29/12/2026). Stardust Reverie, **de un salto y señalando**, y el Master Spark desde arriba, **girando** como en SMW: despacio mientras sigue a BF, y deprisa al subir, al disparar y al bajar (`PlatformDuel.whirl`). La embestida se probó tumbada y sin capa, y al verla en vídeo prefirió la de siempre: no volver a proponerlo. Solo cambia el dibujo: ni tiempos ni daño. Maqueta: `.claude/maquetas-pelea/` (local).
- **Sus cartas** (él, 28/12/2026: «así como sale en los danmakus»): los ocho ataques de Touhou llevan su nombre abajo a la derecha, con la misma letra, raya y movimiento que en los danmakus. Con todas (él, 29/12/2026; antes, solo con los tres Master Spark y Stardust Reverie) cruza además el **retrato de Marisa**, el de la carta de los danmakus con el traje que lleve, y las franjas de «Spell Card Attack». Todo eso va **detrás del nivel**, para que no tape nada que haga daño. Los nombres, en `marisad_cards` (`game_lines.json`).
- **La cámara, quieta con la sala entera a la vista** (él, 28/12/2026: «para que la batalla sea visualmente más cómoda»), como con los jefes de Super Mario World. Es la única excepción a BF en el centro. Va desde que MariSAD habla hasta que la escena acaba, llega y se va en 0,8 s, y al perder ya se empieza con ella puesta. Peleando se ven tres filas de suelo y el resto es sala; hablando sube un poco, para que el cuadro no tape a nadie (`PlatformDuel.frame`).
- **Raymond la mira desde una nube** (él, 28/12/2026: más piques entre las dos), arriba a la izquierda. Aparece de golpe al empezar, se ríe de ella, **le tira las setas**, se da la vuelta cuando el Spark se estropea y, al acabar, le echa la bronca y desaparece. Lo que se dicen peleando sale encima de cada una, en su color y sin parar nada, y cada conversación una vez por intento (`PlatformDuet`, `raymond/duet.json`).
- **La seta** (aprobada por él): la tira Raymond desde su nube, **justo encima de ella** (él, 28/12/2026: que tenga más fácil cogerla), después de las estrellas y después del Master Spark desde el aire: dos en total. Si le llega, recupera un pisotón; si BF la coge antes (saltando, o quitándosela mientras está bajo el sombrero), recupera un corazón.
- **Los efectos de la pelea son de Super Mario World** (él, 28/12/2026): `sounds/platform/smw_*.ogg`, copiados de los mods que él descargó.
- Tras un golpe, BF sale empujado, parpadea y no le pueden dar otra vez durante segundo y medio. Tras un pisotón, ella se mete bajo el sombrero y corre al otro lado.
- **El cielo cambia con la pelea**: sus mismas estrellas, de azul a amarillo y a rojo (`ColorSwap`).
- **Al vencerla** se queda quemada, dice su frase, se sacude y se va corriendo a entrenar. El interruptor cae otra vez del cielo y BF lo pisa como siempre. Volviendo con él ya pulsado, ella no está; desde PLATFORMING, en el menú, sí.
- En las escenas el nivel está parado (`PlatformDuel.frozen`): por eso valen las soluciones de `check.py`.
- **Dificultad**: `tools/platform_check/Duel.hx` la juega sin un golpe (`check.py`) y también como tres clases de jugador, con reflejos y puntería peores (`python tools/platform_check/duel.py`). El 28/12 por la tarde, con los Master Spark de verdad, sale igual que antes: el bueno casi nunca pierde, el normal casi siempre gana antes del sexto intento y el torpe pierde hasta treinta veces. Dura unos 75 s. `duel.py --grabar` deja una partida entera para verla en el juego con `-platform-demo` (en el Black Switch, con `-platform-solid none`).
- Dibujos: `marisad` en `build_platform_art.py`, todos de la hoja de siempre y de SMW. **La bola de fuego de la flor no la tenemos**: es la bola naranja de los fuegos artificiales de SMW. El rojo del traje de fuego está puesto por ese programa, que en la hoja se lo había comido la compresión.
- Verla: `plataformas.bat` 21, o `-platform test_boss`.

## Las carreras contra MariSAD (él, 26 y 27/12/2026)

**La de The Uprising** va con lo del motor, en este orden (él): Raymond aparece, BF frena, ella presenta a MariSAD, que cae del cielo; MariSAD se cuelga de la cuerda y enciende las trampas; Raymond se va y se corre hasta la puerta con las trampas en marcha. Lleva `event` y `race` en el JSON, y `race` es la salida: la puerta no se mueve. Como Hakurei II, la escena sale en cada visita. Su camino, `race/uprising.json`: de 67 a 71 s con sus tropiezos (49 sin fallar).

**La de Hakurei II**: al llegar a la puerta, tiembla, le salen las alas de SMW y se va volando por la derecha. Cae MariSAD del cielo (su hoja de SMW, la misma de Raymond) y reta a BF: el primero que entre.

- **Reglas** (28/12/2026, él: «morir devuelve cerca»): cada carrera lleva **tres puntos de control**. Caer antes del primero devuelve a la salida y la carrera empieza de nuevo; después, se vuelve a la bandera y **ella sigue corriendo**: caerse cuesta tiempo (`PlatformWorld.raceChecked`, `raceAgain`). Que llegue ella antes devuelve a la salida, sin repetir la escena. Si gana ella, entra, un pilar con púas aplasta la puerta, suelta una frase (que pasa sola; no repite
  hasta que las ha dicho todas) y se vuelve a empezar. Si llegan a la vez, gana BF. Arriba, una barra con las dos cabezas.
`objects/platform/PlatformRace.hx`, las dos:

- **Ella corre de verdad**: es otro `PlatformWorld` del mismo nivel con las teclas de una solución grabada (`data/platform/race/<nivel>.json`). No choca con BF. **No espera a nadie, pero se equivoca** (él, 27/12/2026): en el nivel van los sitios donde puede meter la pata (`slips`: nueve por carrera, uno por sala), y
  `tools/platform_check/marisa.py` graba tres carreras, cada una con sus tropiezos (`RUNS`: siete en The Uprising, de 67 a 71 s; seis o siete en Hakurei II, de 77 a 80 s) y quedándose aturdida hasta tres segundos (`DAZED`). La medida: que el jugador normal simulado le gane más o menos una de cada dos en la primera y una de cada tres en la segunda. En cada intento sale una distinta de la anterior (`PlatformRace`). **Al cambiar ese tramo hay que volver a buscarle el camino**: `python tools/platform_check/marisa.py <nivel>`, o el botón del editor. Si se quedara sin camino, no estorba: BF gana igual.
- **Rehechas el 29/12/2026 con la filosofía de los niveles** (él: «que bajo esa misma filosofía en la que diseñó los niveles, aplicase esa misma filosofía también a las carreras»). Una sala de nivel pregunta si sabes pasar; una de carrera, **por dónde**. Cada una lleva una pieza ya conocida del nivel y casi todas dos caminos que la usan: el
  *llano*, seguro, y el *fino*, que ahorra hasta un par de segundos y castiga el fallo con tiempo (los fosos tienen suelo). No se enseña nada nuevo, y hay techo para que no se rodee por arriba.
  - **The Uprising** (`tools/build_platform_race_uprising.py`), el mismo castillo con el motor encendido: la salida (tres parejas de zanjas), los pinchos del techo, los montacargas, la torre (escalera a la izquierda o chimenea a patadas a la derecha), las prensas, la llave entre burbujas, la puerta y las almenas. 50 s de una punta a otra jugando perfecto (antes, 36).
  - **Hakurei II** (`tools/build_platform_race_hakurei.py`), de dos en dos y en dos pisos: el precipicio y la carrera, pinchos y cristal, pared y pilar, tabla y viento, trampolines y llave, puerta y pinchos, prensa y pared, burbujas y pared, todo a la vez, y la recta de la puerta que se va. 54 s (antes, 41,5).
- **En ese tramo, solo piezas que van con el reloj o que no se gastan** (pinchos, muelles, pilares, tablas que van y vienen, paredes, cristales): ella y BF no comparten nivel, y un tranvía o un bloque que se cae estaría en un
  sitio para cada uno. Los casetes se callan.
- **Una llave y una puerta cerrada en cada una** (él, 28/12/2026). En The Uprising, la llave está entre las burbujas (desde el foso hay un escalón para alcanzarla); en Hakurei II, encima del segundo pilar de los trampolines. La puerta, en la sala siguiente.
  **Ella no cruza puertas cerradas**: coge su llave (la de BF sigue en su sitio), se le ve llevarla y espera a que se abra, como BF. **La puerta que abre ella queda abierta para BF** (`PlatformWorld.openFor`): quien va detrás se ahorra la llave. La que abre BF, ella la abre igualmente con la suya, porque corre lo que lleva grabado: se la ve pararse un momento.
- **Al volver a la salida, las dos partidas con `raceAgain`** (no `restart`: ella también toca los puntos de control). Al volver BF a su bandera con la carrera en marcha, las piezas siguen por donde las lleva ella (`PlatformRace.pace`).
- **Derrapa** (él, 26/12/2026) con el cuadro de su hoja, los pies por delante, y con polvo: al pararse tras un tropiezo, al cambiar de lado y al llegar a la puerta (`PlatformRace.skid`).
- En el JSON de Hakurei II, `race` es la casilla de la puerta que se va; la `D` es donde aterriza. Hasta que empieza, la cámara no pasa del precipicio en el que salta Raymond.
- **Música**: *Love-Colored Master Spark*, la suya (Touhou 8). Las frases, en `raymond/marisa.json` (se cambian en `dialogos.bat`, «La entrada de Hakurei II»). Su voz, `sounds/platform/marisa_1..4`: la de Badeline burlona, un poco más aguda (la eligió él entre cuatro, 26/12).
- Verlo: `plataformas.bat` 14 (desde la puerta) y 15 (directo a correr); `-platform-race [scene]`.

## Lo que hace Raymond en los otros tres castillos (él, 26/12/2026)

`objects/platform/PlatformEvent.hx`. Cada castillo lleva el suyo (27/12/2026), hasta que él haga su nivel; sueltos, `test_engine`, `test_fire` y `test_bridge`. Se ponen desde el editor, «Lo que hace Raymond». Nada de
interruptores «!»: ella hace algo y desde ahí el nivel cambia.

| Nivel | `event.kind` | Qué pasa |
|---|---|---|
| The Uprising | `engine` | Las trampas de detrás de `at` (pinchos, pilares y bloques con cara) no hacen nada hasta que alguien tira de la cuerda del motor de SMW: ella, o MariSAD si detrás hay carrera |
| Cataclysm | `fire` | Tira una antorcha de SMW y detrás de BF nace el fuego de W13 (`overworld/events/firewall`), que lo persigue **hasta la meta y no se apaga**. Al morir se vuelve al punto de control con el fuego otra vez detrás. Música propia: `platform/cataclysm_fire` |
| World of Chaos | `bridge` | La puerta se ve al otro lado. BF empieza a cruzar, ella **pisa con fuerza** la otra punta (él, 28/12/2026; antes lo cortaba con un cuchillo) y el puente se cae tabla a tabla hacia él. **No mata**: cae hasta el fondo (sin peligro) y vuelve **escalando una torre larga** por detrás del castillo. BF no manda desde que pisa la columna hasta que cae: si no, saltaba a tierra firme y se libraba. Si pasa la columna saltando, cae a plomo en el puente |

- En el JSON: `event: {kind, at, speed}`; `at` es la columna en la que empieza y `speed`, la del fuego (**420** = 1,64 píxeles por paso desde el 26/12/2026, él: «más rápido»; antes, 290. BF andando va a 1,25, corriendo a 2,25 y a toda carrera a 3: andando lo alcanza). Hasta 500 el nivel de prueba se pasa; a 580 ya no.
- **El fuego se oye mientras persigue** (él, 26/12/2026): `events/fire_chase`, el mismo bucle de Sonic 3 que el del mapa, pero 10 dB más alto, porque la música lo tapaba. Más fuerte cuanto más cerca; con la pausa, baja.
- **Raymond aparece primero, con BF todavía andando, y entonces él frena** (él, 27/12/2026; antes era al revés): anda `PlatformWorld.REACT` pasos más y derrapa (él, 26/12/2026; antes se llevaba las manos a la cabeza): `PlatformState.brake()`, con el polvo del derrape hasta pararse. También en Hakurei II, donde ella, al irse, anda unos pasos y **corre hacia el precipicio** con sus cuadros de correr (`run`, él, 26/12/2026). La hoja de BF no trae un derrape propio: es `MarioThrow`, el mismo que al girar corriendo. **El susto** (él, 26/12/2026): al pararse delante de ella, cuando cae MariSAD del cielo y en los golpes, BF se queda en el cuadro de caer (`MarioJumpRight0001`), que eligió él. Las manos a la cabeza (`MarioOh`) ya no se usan.
- **La escena, una vez por partida** (`platformEvents`; en las pruebas, solo en memoria): unos 3 s y una frase (`raymond/castles.json`, de ejemplo; se cambian en `dialogos.bat`). **La trampa se queda puesta** en las visitas siguientes.
- Al morir después de la escena no se repite: `PlatformWorld.again` guarda que ya pasó. Desde el 28/12/2026 el puente roto **sigue roto** al volver, y en el incendio el fuego sale otra vez **detrás, con la distancia y el respiro del principio** (antes volvía donde estaba al tocar el punto: si lo tocabas con él encima, morías sin parar).
- **Raymond, siempre con suelo debajo** (él, 29/12/2026): en Cataclysm y en Hakurei II sale como mucho a un paso del borde (`edgeAhead`). En Cataclysm la escena empieza en la columna 255 (antes, 258): el suelo se acaba en la 265 y ella hablaba en el aire.
- Las puntas del puente son el terreno del nivel (él), no un bloque aparte.
- Durante las escenas la vista baja un poco para que el cuadro de texto no tape a BF (`PlatformState.lift`).
- `check.py` prueba cada nivel con el suceso: sin él, con él ya hecho (menos donde luego hay carrera: allí la escena sale siempre) y volviendo desde cada punto de control. Cataclysm tiene que seguir siendo imposible sin el negro.
- Probarlos: `plataformas.bat`, 17, 18 y 19.

## La cámara (él, 26 y 28/12/2026)

**BF va en el centro** (suyo, innegociable): ni adelantos ni zonas muertas. La única excepción la pidió él el 28/12: **en la pelea contra MariSAD la vista se queda quieta con la sala entera** (`PlatformDuel.frame`). **Desde el 28/12, solo cerca de los límites del nivel la vista se para** (él aprobó la maqueta 8), para no enseñar pantallas enteras de tierra:

- **Abajo**, cuando ya se ven tres filas de suelo macizo. **A los lados**, con dos columnas de la pared del límite. **Arriba**, dos filas del techo del nivel. Nunca queda BF a menos de cinco casillas del borde hacia el que va.
- El tope se calcula una vez por nivel y se suaviza a lo ancho (`PlatformCamera.fence`): al alejarse, BF vuelve al centro poco a poco.
- **De lado**, fuera de los límites, clavado. **De arriba abajo**, con un pelo de retraso (`FOLLOW`) y nunca a más de 9 píxeles de juego (`SLACK`).
- **Tan lejos como en Super Mario World**: un píxel de juego son tres de pantalla (`ZOOM`), y se ven 20 × 15 casillas (en SMW, 16 × 14).
- **Los límites del nivel, cubiertos con su terreno** (él, 26/12): todo lo que queda fuera por los lados y por arriba es tierra del tema del nivel, y se comporta como tal: BF choca, y en las paredes de los lados puede saltar (`PlatformDecor.earth`, `PlatformWorld.blocks`). Se dibujan 15 casillas a cada lado y 12 por arriba. **Por abajo no**: sigue la última fila, que los huecos son para caerse. En el editor se ven tres casillas de ese borde, que no se editan.
- **Con piezas que se mueven**, sigue su posición sin redondear, y a BF se le dibuja con la misma cuenta que a la vista: no tiembla.
- En una **escena**, con él quieto, se aparta si Raymond queda a más de 116 píxeles.
- **Los temblores mueven la vista, no la pantalla** (`PlatformState.shake`).

**Barras negras a los lados** (él, 26/12/2026): la ventana es de 4:3 (960 × 720) y se ven 20 × 15 casillas, de lado casi como en SMW (16). Cada barra mide 160 píxeles (`PlatformCamera.BAR`); las del mapa, 256: con esas, en un salto a toda carrera no se vería dónde se cae.

**Marcador** (él, 26 y 27/12/2026; `PlatformHud`): el de *Petrifying Plumbers*. A la izquierda, `BF` y debajo `x ∞`, porque las vidas no se acaban; a la derecha, la moneda, las que se llevan y sus puntos (diez cada una).
Sin GF. **Sus tres corazones, en el centro, solo en la pelea contra MariSAD** (él, 27/12/2026). A las cien monedas no pasa nada. En las escenas se esconde. El mod no trae esos dibujos sueltos, solo grabados en sus vídeos: `tools/build_platform_hud.py` los tiene recuperados píxel a píxel.

Se comprueba con `python tools/platform_check/camera.py`: fuera de los límites, 0 píxeles de lado y 9 como mucho de arriba abajo; dice además cuánto tiempo va centrado en cada nivel y lo más cerca que queda de un borde.

## Las monedas (él, 26/12/2026)

**No dan nada: dicen por dónde se va.** Son las de SMW, con su giro, sus cuatro destellos al cogerlas y su sonido. Las cuenta el marcador; al morir vuelven las cogidas desde el último punto de control, y la cuenta, a como estaba ahí.

- En la rejilla, `$`. Para `PlatformWorld` es aire: no cambian por dónde se pasa. Las dibuja `PlatformCoins`.
- Van **en grupos**, porque una suelta no dice nada: tres en arco sobre un salto, tres en fila por el suelo, en columna hacia arriba, y el rastro entero en un vuelo. Al menos ocho casillas entre un grupo y otro.
- `tools/platform_coins.py --proponer` las saca del recorrido de la solución de cada nivel y las apunta en `tools/platform_coins.json`; `--poner` las pasa a los niveles, y `build_platform_levels.py` las vuelve a poner al generar.
  Los cinco niveles largos las llevan desde el 29/12/2026, con `--separadas 14`: así salen tan juntas como en los suyos.
  A un nivel suyo (`edited`), solo si se le nombra, con copia antes y sin tocar nada más. Él las pone en su editor, grupo «Para señalar el camino».
- **Ninguna en una escena ni en la sala de la pelea** (29/12/2026): quedaban encima de Raymond o alrededor de MariSAD. `platform_coins.py` no lo sabe: si se vuelve a pasar, quitarlas a mano en `platform_coins.json`.

## Cómo se explican las teclas (él, 26/12/2026)

**Cada tecla sale encima de BF cuando hace falta, y no antes**: moverse, saltar, correr, el salto en la pared (en la zona `tip` del nivel), apuntar en la burbuja, volar, bajar por una corriente, el bloque con flecha y la puerta. Es la tecla de verdad (la que
tenga puesta, con teclado o mando), dibujada como una tecla que **se hunde y se pone amarilla al pulsarla** (`KeyCap`). Al hacerlo, se va y no vuelve en toda la partida (`platformKeys`; con una partida nueva, otra vez).

**La tabla de los controles** (él, 27/12/2026; pieza `board` del editor, en «Para señalar el camino»): la del vestíbulo de *Power Star Archives*, con las teclas que tenga puestas el jugador. En blanco, la primera de cada
acción; en oscuro, la segunda; con mando, los botones (cambia sola al cogerlo). Ocupa 15 por 6 casillas, se ve detrás de todo y no se toca. `PlatformBoard` (en debug, `-dm-pad` finge el mando); sus dibujos, de `tools/build_platform_board.py`. En qué niveles va lo decide él.

La lista entera está en la pausa. `PlatformPrompts`; en pruebas, con `-platform-demo` no salen si no se añade `-platform-keys`.

**El cuadro de cada mecánica** (él, 28/12/2026, maqueta 6B; `PlatformLearn`): la primera vez que BF se acerca a una pieza sale abajo un cuadro con su nombre, su dibujo, una frase y las teclas (arriba, si abajo taparía a BF o lo que viene). Se decide por la pieza cercana: no se escribe nada en los niveles. Se va al usarla bien; sin usarla, a los 9 s, y a la segunda se da por leído. Tres caídas junto a la misma pieza lo vuelven a sacar. Sustituye a las teclas sobre BF de la burbuja, el vuelo, el bloque con flecha, el viento, las tablas y la pared. Los textos, en `data/game_lines.json` (`piece_*`; los del interruptor, `switch_*` y `platform_black`), y se cambian en `dialogos.bat`. En la pausa, **How things work** los enseña todos.

Agacharse no tiene cuadro: BF mide lo mismo agachado, así que no sirve para pasar por ningún sitio; solo para bajar de una tabla (abajo y saltar).

## Cómo se mueve BF

**Como Mario en Super Mario World: todo es incremental** (él, 26/12/2026). Nada pasa de cero a tope ni se para en seco:

| | Aquí (1/256 de píxel por paso) | En SMW (1/16) |
|---|---|---|
| Andar / correr | 320 / 576 | 20 / 36 |
| **A toda carrera** (`SPRINT`) | 768 | 48 |
| Coger velocidad (`ACCEL`) | 24 por paso | 1,5 |
| Soltar la tecla: **resbala** (`STOP`) | 16 por paso | 1 |
| Darse la vuelta (`TURN`, `TURN_RUN`) | 40 andando, 80 con la tecla de correr | 2,5 y 5 |
| Gravedad con SALTAR puesto / soltado | 48 / 96 | 3 / 6 |
| Caída | hasta 1024; en las largas sigue subiendo despacio hasta 1408 (`HEAVY`, `PLUNGE`) | hasta 64 |

- **La carrera** se gana corriendo seguido por el suelo poco más de un segundo (`meter`, el «P-meter» de SMW, de 0 a 112): son unas once casillas. Saltando con todo puesto no se pierde; al soltar correr, baja. Al chocar o darse la vuelta, aguanta medio segundo (abajo, «La carrera guardada»).
  BF abre los brazos solo entonces, y las piernas van según lo que corre.
- **Cuanto más corre, más alto salta**: 4,8 casillas andando, 5,4 corriendo y 5,7 a toda carrera. De largo, 7,7, 8,8 y 12,1.
- De dónde salen: las velocidades, el P-meter y la salida desde parado, de la página de SMW de [TASVideos](https://tasvideos.org/GameResources/SNES/SuperMarioWorld), y la idea de andar, correr y carrera, igual en [Super Mario Bros. 3](https://tasvideos.org/GameResources/NES/SuperMarioBros3).
  Lo que resbala, lo que frena al girar y el medidor, comprobados el 27/12/2026 en el [desensamblado de SMW](https://github.com/IsoFrieze/SMWDisX) (`bank_00.asm`): son los de la tabla. La gravedad sigue siendo de memoria. Que una caída larga siga acelerando es mío, porque lo pidió incremental y en SMW se queda en 64.


`PlatformWorld` va a 60 pasos por segundo y en enteros (1/256 de píxel): el mismo botón en el mismo paso da siempre lo mismo, y por eso se puede comprobar solo. Aguanta el salto unos pasos después del borde
(`LATE`) y lo recuerda si se pulsa un poco antes de tocar el suelo (`EARLY`). Se dibuja **como en SMW**: solo los cuadros de su hoja, sin aplastarse ni estirarse (él, 26/12/2026).

### La carrera guardada (él, 27/12/2026)

«Que la velocidad acumulada al correr no se pierda de la nada al hacer walljump o cambiar de dirección, por un corto tiempo.» Corriendo **por el suelo** (con la tecla de correr, hacia donde se pulsa y a 576 o más) se apunta lo que BF lleva (`kept`, hasta 768) y, al
perderlo de golpe, aguanta **medio segundo** (`KEEP`, 30 pasos). En el aire no se gana: una burbuja, un muelle o un impulso no cuentan como carrera. El medio segundo corre también volando y dentro de una burbuja. Mientras tanto:

- el medidor de carrera **no baja** mientras no vaya corriendo hacia algún lado (contra una pared, frenando, con la dirección suelta);
- al volver a moverse con correr puesto, recupera a 64 por paso (`REGAIN`), no a 24, hasta lo que llevaba;
- **el salto en la pared sale con esa velocidad**, no con los 576 de siempre.

La frenada no cambia: se sigue parando en la misma distancia. Un golpe de MariSAD sí corta la carrera. No pasa nunca de 768, así que no llega a ningún sitio al que antes no se llegara con un salto a toda carrera.

| A toda carrera (768) | Antes | Ahora |
|---|---|---|
| Darse la vuelta: frenar | 10 pasos, 13 píxeles | igual |
| Volver a correr (576) hacia el otro lado | 33 pasos (0,55 s) | 19 (0,32 s) |
| Volver a toda carrera (768) | 57 pasos (0,95 s) | 22 (0,37 s) |
| Soltar la dirección 0,25 s y volver a pulsar | 18 pasos | 4 |
| Salto en la pared (antes de medio segundo) | sale a 576 | sale a 768 |

**Lo que se miró.** En SMW no se guarda nada: hay una sola velocidad y el medidor (112; sube de 2 en 2 corriendo y baja de 1 en 1). Al pulsar hacia el otro lado frena a 2,5 andando y 5 corriendo (dieciseisavos por paso), también en
el aire; en el aire, sin pulsar nada, conserva lo que lleva ([desensamblado](https://github.com/IsoFrieze/SMWDisX), [TASVideos](https://tasvideos.org/GameResources/SNES/SuperMarioWorld)). Lo de guardar es de Celeste
([Player.cs](https://github.com/NoelFB/Celeste/blob/master/Source/Player/Player.cs): `WallSpeedRetentionTime`, 0,06 s en los que, si la pared se acaba, devuelve la velocidad) y de la idea que repite su autora en
[«Celeste & Forgiveness»](https://maddymakesgames.com/articles/celeste_and_forgiveness/index.html): ensanchar un poco cada ventana de tiempo y de sitio a favor del jugador (saltar justo al dejar el borde, pedir el salto antes de
tocar el suelo, correr unos píxeles en las esquinas, el impulso de los bloques). La carrera cuesta más de un segundo ganarla: perderla en un instante por un choque o un giro se siente como un castigo, no como inercia.

**Salto en la pared** (él, 26/12/2026). En el aire, empujando contra una pared, BF **resbala** (cae despacio, `GRIP`), y con SALTAR **sale hacia el otro lado y arriba** (`KICK_SIDE`, `KICK_UP`; unos pasos sin poder volver,
`KICK_LOCK`), con margen de unos fotogramas tras soltar la pared (`KICK_LATE`). No se repite sobre la misma pared del mismo lado sin tocar el suelo, patear una del otro o salir de un muelle, una burbuja o una pluma: con una sola
pared se sube una casilla más de lo que se salta; con dos enfrentadas, todo lo que haga falta. Agarran el suelo sólido, los bloques de color puestos y el casete del turno; también la tierra de los bordes del nivel; las colinas y lo que se mueve, no.
Lo más alto que da no supera un salto desde el suelo de arriba, así que Cataclysm sigue sin pasarse sin el interruptor negro.

**Bajar por una plataforma** (él, 27/12/2026). Agachado y saltando a la vez, BF se suelta y cae por ella. **Solo por las que también se suben desde abajo**: las tablas, las colinas, las que van y vienen, el suelo que cede, los troncos y las
nubes. En el suelo macizo, agachado y saltando sigue saltando; el bloque con flecha no, porque abajo lo dirige, ni el puente que corta Raymond. Si un pie está sobre algo macizo, tampoco. `PlatformWorld.loose`; el comprobador lo usa al buscar.
La primera vez que se agacha en una sale el aviso «Drop down».

Dónde está en los niveles: **W1**, un pozo con suelo (ahí sale la pista, `tip` en el JSON; no se puede morir); **W4**, una chimenea sobre la lava; **The Uprising**, un hueco sobre el vacío en vez del ascensor de la vuelta;
**Hakurei II**, en el repaso, antes del camino final. En los demás no hace falta, aunque se puede.

## El suelo: borde grueso, choca; línea fina, se cruza

Regla suya (26/12/2026, sobre capturas de SMW): **por el dibujo se sabe siempre qué es cada cosa**.

- **Suelo sólido** (`#`): borde grueso por los cuatro lados, con las esquinas redondeadas y también las interiores, donde un escalón se une a otro. Choca por todos lados.
- **Cómo se apoyan las cosas** (él, 26/12/2026, mirando Celeste y SMW; `tools/build_platform_levels.py`): las islas tienen la raíz más estrecha que lo de arriba, los muros que cuelgan salen de un techo o de una
  colina y no del aire, y ningún nivel empieza en un llano pelado: en los primeros pasos hay un escalón o una colina.
- **Colina atravesable** (`hills` en el JSON: `x`, `y`, `w`; en el constructor, `hill` y `mound`): borde solo arriba y una línea fina a los lados, bajando hasta el fondo. Se pinta detrás de BF y del suelo sólido, las
  últimas por delante. Se cruza andando y saltando desde abajo; solo para su borde de arriba al caer sobre él. **No se baja** con abajo + saltar: en SMW no se puede.
- Las colinas tienen dibujo propio en los temas de tierra (W1, W2, W10 y World of Chaos), solapadas, para dar caminos por arriba y por abajo; donde antes flotaba una isla, hay una colina. En los demás
  (The Uprising, Cataclysm, Hakurei II...), el juego las pinta con la tierra del tema oscurecida y el borde de arriba claro (`hillArt`): antes se pisaban sin verse (él, 28/12/2026). Su editor sigue ofreciéndolas solo en los cuatro primeros.
- Una tabla de más de cinco casillas se dibuja a trozos (`longPlank`): antes salían cinco y el resto se pisaba sin verse.

El tema es una imagen de 96×48 (`tools/build_platform_tiles.py`): el suelo sólido (48×48), sus cuatro esquinas interiores y la colina (32×32).

## Las piezas

De siempre: suelo, tablas, bloques de color, muelles, plataformas que van y vienen (`slide`), suelo que se rompe (`crumble`) y troncos (`log`). Con las ideas de Celeste (él, 26/12/2026):

| Pieza | En el JSON | Qué hace |
|---|---|---|
| Cristal | cosa `crystal` | Da un salto más en el aire; mientras lo tiene, **BF lleva un borde verde** (él, 27/12/2026; antes solo se veía verdoso). Vuelve a los 2,5 s |
| Burbuja | cosa `bubble` | Mete a BF dentro y lo dispara hacia donde se pulse, **en ocho direcciones** (sin pulsar nada, arriba); con SALTAR, antes. En su editor, al elegirla se ven las ocho salidas |
| Muelle de pared | casilla `<` o `>` (hacia dónde empuja) | Se toca corriendo: sale despedido hacia el otro lado y un poco arriba |
| Bloque que cae | cosa `fall` (`w`, `h`) | Al pisarlo tiembla 0,6 s (0,2 si BF se baja antes) y cae; vuelve a los 3,5 s. Si debajo hay suelo, se queda ahí, entero |
| Bloque que arranca | cosa `zip` (`dx`, `dy`) | Al pisarlo sale disparado por su raíl y vuelve despacio. Macizo por todos lados. Saltar mientras va, o justo al llegar, **lanza con su velocidad** (abajo). Varios pegados con el mismo recorrido son un solo bloque |
| Corrientes de aire | `winds` (`x`,`y`,`w`,`h`,`vx`,`vy`, con `period` y `on` si van a ratos) | Empujan de lado o suben. En una que sube, **pulsando abajo se baja** (él, 26/12/2026): BF cae como siempre, pero el aire no le deja pasar de cierta velocidad. La primera vez sale la tecla |
| Bloques de casete | casillas `1` y `2`; `tempo` y `beat` del nivel | Los dos colores se turnan cada cuatro pulsos de la música, con tictac antes, que **solo se oye con uno a la vista** (él, 26/12/2026). El que no está se ve hueco, con un borde de su color |
| Nube azul | cosa `cloud` | Se hunde y sube; saltando justo al subir se llega mucho más alto |
| Nube rosa | cosa `puff` | Lo mismo, pero una vez: se deshace y vuelve a los 3 s |
| Suelo que no se toca dos veces | cosa `creep` (`w`) | Al dejarlo le salen tentáculos; tocarlo otra vez es caer |
| Pluma | cosa `feather` | BF se para un tercio de segundo en el aire volviéndose dorado y sale disparado hacia donde se pulse (o arriba). Vuela casi 3 s, en ocho direcciones y **a una vez y media lo que corre**, la proporción de Celeste (él, 26/12/2026; antes, más despacio que corriendo), **hecho la bola de Madeline**; parpadea y suena antes de acabarse. Otra pluma volando da más tiempo, sin pararse |
| Llave y puerta | cosas `key` y `lock` | La llave sigue a BF; la puerta cerrada se abre al tocarla con ella |
| Interruptores y compuerta | cosas `touch` y `gate` (`group`, `dx`, `dy`) | Al tocar todos los de un grupo, su compuerta se desliza |
| Bloque con flecha | cosa `mover` (`dx`) | Al montarlo avanza; arriba y abajo lo dirigen, y la flecha apunta a lo que se pulsa. Contra una pared se rompe y vuelve; **en un hueco entra aunque vaya desviado** (abajo) |
| Puente de tablas | cosa `bridge` (`w`) | Se pisa como el suelo, por arriba. Con el suceso `bridge` se cae tabla a tabla |
| Pinchos | casillas `A` (arriba), `V` (cuelgan), `L` y `R` | Tocarlos mata. Los de los castillos de SMW |
| Pilar con púas | cosa `skewer` (`w` 3, `h`, `dy`, `period`, `phase`) | Tiembla, cae de golpe `dy` casillas y vuelve despacio (con `dy` negativo, sale del suelo). Tocarlo mata. Va por detrás del suelo, y entre su sitio y la punta siempre se ve entero, y pincha (él, 27/12/2026) |
| Bloque con cara | cosa `press` (`w`, `h`, `dx`, `dy`, `period`, `phase`) | Lo mismo, de Celeste, pero sólido: se puede pisar y tocar, y solo mata si aplasta |

`tools/build_platform_levels.py` las pone por su nombre (`crystal`, `bubble`, `falling`, `zip`, `wall`, `wind`, `cas`, `cloud`, `puff`, `creep`, `feather`, `key`, `lock`, `touch`, `gate`, `mover`, `check`, `spikes`, `skewer`, `press`).

**Entrar en un hueco con el bloque con flecha** (él, 27/12/2026: «que no sea tan exacto»). Antes, para un hueco de una casilla había que ir cuadrado al píxel: cualquier toque arriba o abajo lo rompía contra el borde. Ahora:

- con hasta **6 píxeles** de desvío (`SNUG`) se cuadra solo con la casilla: es la corrección de esquina de Celeste, aplicada al bloque;
- con el hueco a una casilla por delante ya se va arrimando y **aguanta ahí aunque se siga pulsando** (`LOOK`, `EASE`): no se pasa de largo;
- **empujado contra un suelo o un techo se desliza** por él, en vez de romperse (antes, el primero de W10 se rompía con un toque hacia abajo);
- no sube si eso metería la cabeza de BF en el techo;
- acomodarse **no da impulso**: saltar justo en ese momento es como saltar de un bloque dirigido;
- contra una pared de verdad, o desviado más de 6 píxeles, se rompe como siempre.

**El impulso, como en Celeste** (él, 26/12/2026: «las mismas físicas»). Al saltar de un bloque en marcha (`zip`, `mover`, `press`, `gate`), BF sale con la velocidad del bloque sumada a la suya; vale hasta 10 pasos
(0,16 s) después de pararse (`LIFT_KEEP`), que es cuando más corre, así que el momento es **justo al llegar**. Los topes (`LIFT_SIDE`, `LIFT_UP`) son los de allí en proporción a lo que corre y salta BF: con todo, casi el
triple de lejos y de alto. Los tiempos del `zip` son los suyos: tiembla 0,1 s, va en 0,5, para 0,5, vuelve en 2 y descansa 0,5. Dos cosas a la medida de BF:
- Hacia donde va el bloque, sale ya a toda carrera: Madeline alcanza su velocidad en 5 pasos y él en 22, y en tres casillas no le da tiempo.
- En el aire no va frenando, como ella; por eso el tope de lado es más bajo, para llegar igual de lejos.

Suena el salto asistido de Celeste (`launched`), con una estela. En su editor, al elegir un `zip` se ve hasta dónde se vuela. Las plataformas de Mario (`slide`) no dan impulso; las nubes y las burbujas tienen el suyo.

**Los casetes van con la música**: el reloj de los casetes no se reinicia al caer y se va ajustando al compás del tema (`PlatformState.keepTempo`). `check.py` los prueba entrando en cuatro momentos distintos del turno.

La fruta de Celeste **no está en el juego** (él, 26/12/2026). El *dash* y lo que lo necesita, tampoco.

## Cómo se ve y cómo suena (26/12/2026)

- **Los fondos son los de su hoja, a su tamaño** (26/12/2026; `art/platform_source/smw_backgrounds.png`, 2070 × 4188): cada uno es una casilla entera, de 512 × 432, que se repite sola. Solo se recolorean para la noche. Antes salían de una copia a menos de la mitad y se veían borrosos.
- **Un cabezazo suena una vez**: si una corriente lo deja pegado al techo, no vuelve a sonar (`KNOCKS`; él, 26/12/2026: «sonidos infinitos»).

- **BF** deja polvo del color del suelo al andar, saltar, caer y patinar.
- **Derrape, como en SMW** (él, 26/12/2026; `PlatformState.braking`): al pulsar hacia el otro lado yendo deprisa, BF clava los pies mirando hacia donde quiere ir (el cuadro `MarioThrow` de su hoja), con polvo, hasta que frena. Es solo
  el dibujo: lo que frena, en «Cómo se mueve BF».
- **Arbustos y matas** (`plants.png`): los de la hoja de SMW, detrás de BF, en los temas de tierra. No se tocan y no caen encima de nada que sí.
- **Las piezas reaccionan**: las tablas y las plataformas se hunden un pelo, los muelles se encogen, los bloques de color dan un bote al darles con la cabeza.
- **Ambiente** (`PlatformDecor`, `PlatformFx.breathe`): hierba que se mece y se aparta al pasar (W1, W2 y W10), cadenas colgando (castillos, W4, W5, Hakurei) y partículas por tema.
- **Muerte y vuelta** como en Celeste: ocho bolas que salen y vuelven, con chapoteo si debajo hay agua, lava o pantano. De un golpe (pinchos, aplastado, tentáculos), antes BF salta hacia atrás en blanco, con los dos
  sonidos de muerte de Celeste: ni su hoja tiene un cuadro de muerte ni Power Star un sonido de morir (lo pidió así él, 26/12/2026). Caerse suena igual que un golpe (ver «Sonidos»).
- **La pluma** (`PlatformState.drawBall`): BF se encoge con sus propios cuadros mientras se tiñe de dorado (16 pasos), es una bola blanca (6) y vuela como bola dorada. La bola, el círculo del pelo, cómo se encogen los siete
  trozos (de 8 a 3 píxeles), que cuelguen un poco y que no se separen más de tres píxeles son de Celeste; el parpadeo final, con el azul del pelo de BF, como allí con el rojo del de ella.
  **Sin pulsar ninguna dirección**, la cola se recoge y cuelga, corta, detrás de él; estirada parecía que iba a algún sitio (él, 27/12/2026). Él sigue avanzando con lo que llevaba, como en Celeste.
- **El salto en la pared se distingue**: el salto de siempre más agudo, la patada de Celeste a tope y lo que suena esa pared (26/12/2026; antes era el mismo salto y no se notaba).
- **Sonidos** (`PlatformSounds`). Regla suya (26/12/2026): **donde ya sonaba algo, sigue sonando lo de antes** (salto, muelle, suelo que se rompe, cabezazo, caída, puerta, botón, bloques que se llenan, pasos y salto de
  Raymond). **Excepción, también suya: al caer al vacío ya no suena la tubería de SMW, sino la misma muerte de Celeste que con un golpe** (`death`). Son de Celeste lo que antes no sonaba: pasos y caídas de BF según el suelo, agacharse y levantarse, chapoteo, vuelta, las piezas nuevas y **un ambiente por nivel en bucle bajo la música**. La música solo cambia en las
  carreras y en la pelea contra MariSAD y, cuando esté, en el incendio de Cataclysm. El menú de pausa usa los sonidos de Hakurei II (`MenuSfx`). El punto de control y la aparición de Raymond suenan a **Sonic 3** (él, 26/12/2026).

## Archivos

| Archivo | Papel |
|---|---|
| `source/backend/platform/PlatformWorld.hx` | El movimiento, las piezas y las caídas. Sin nada de dibujo |
| `source/backend/platform/PlatformCamera.hx` | La cámara: BF, en el centro |
| `source/objects/platform/PlatformRim.hx` | El borde verde de BF con un salto en el aire guardado: su propio cuadro, teñido, un píxel hacia cada lado. Se quita mientras BF parpadea tras un golpe |
| `source/objects/platform/PlatformCoins.hx`, `tools/platform_coins.py`, `tools/platform_coins.json` | Las monedas y dónde van |
| `source/objects/platform/PlatformPrompts.hx`, `source/objects/KeyCap.hx` | Las teclas sobre BF y la lista de la pausa |
| `source/backend/platform/PlatformLevels.hx` | Qué nivel toca en cada sitio, cuáles se han pasado y qué colores están puestos |
| `source/states/PlatformState.hx` | La pantalla: fondo, suelo, piezas, BF, menú, botón y carta, puerta y la escena de Raymond |
| `source/objects/platform/PlatformRace.hx` | MariSAD, sus dos carreras, la puerta con alas y lo que pasa si gana ella |
| `source/backend/platform/PlatformBoss.hx`, `source/objects/platform/PlatformDuel.hx` | La pelea contra MariSAD: las reglas, y lo que se ve y se oye |
| `source/objects/platform/PlatformDuet.hx`, `data/raymond/duet.json` | Lo que se dicen Raymond y MariSAD, en las carreras y en la pelea |
| `tools/build_marisad_sounds.py` | Los dos sonidos del Master Spark roto, hechos con los de Touhou y Super Mario World |
| `source/objects/platform/PlatformEvent.hx` | El motor, el incendio y el puente que se corta |
| `source/objects/platform/PlatformFx.hx`, `PlatformDecor.hx`, `PlatformSounds.hx` | Polvo, muerte y partículas; hierba y cadenas; qué suena |
| `source/states/OverworldState.hx` | `enterPlatform`, `backFromPlatform` y la puerta de los castillos, antes del menú de la canción |
| `assets/shared/data/platform/*.json` | Los niveles, de `tools/build_platform_levels.py`. Los que llevan `edited` los ha cambiado él y ese programa no los toca |
| `tools/niveles.py`, `tools/niveles/index.html`, `tools/bat/niveles.bat` | **Su editor de niveles** |
| `tools/platform_check/check.py` | Busca solo, con el mismo `PlatformWorld`, cómo pasar cada nivel, y comprueba que Cataclysm no se puede sin el negro |
| `tools/build_platform_uprising.py`, `_cataclysm.py`, `_chaos.py`, `_hakurei.py`, `_lost.py` | Las salas de los cinco que no son suyos. Los llama `build_platform_levels.py` |
| `tools/platform_check/atajos.py`, `Rooms.hx`, `salas/<nivel>.json` | La prueba de atajos, sala por sala, y lo que mide de cada una. Las salas las apunta el constructor (`sala`) |
| `tools/platform_check/lamina.py` | Junta en una imagen los dibujos de las salas (`.claude/plataformas/salas/`), con el camino y los atajos |
| `tools/build_platform_race_uprising.py`, `tools/build_platform_race_hakurei.py` | Las salas de las dos carreras |
| `tools/platform_check/marisa.py` | Por dónde corre MariSAD en cada carrera: busca la solución más rápida y le mete los tropiezos |
| `tools/platform_check/Duel.hx`, `duel.py` | La pelea, jugada sin un golpe y por jugadores de mentira más o menos torpes |
| `tools/platform_check/camera.py`, `CameraCheck.hx` | Repite esas soluciones, comprueba que BF no se va del centro y apunta por dónde pasa (`.claude/plataformas/camara/`) |
| `tools/build_platform_tiles.py`, `build_platform_backs.py`, `build_platform_art.py`, `build_platform_celeste.py` | El suelo de cada tema, los fondos, las piezas, BF y Raymond; y lo de Celeste (sonidos, `celeste.png` y `celeste_tiles.png`) |
| `assets/shared/images/platform/`, `sounds/platform/`, `music/platform/` | Lo que generan. La música la eligió él; `tools/story_music.py`, `PLATFORMS` |

Música (él, 25/12/2026; W1, W4, W5, W8, W10 y el incendio, elegidos otra vez el 26/12):

| Nivel | Tema | De |
|---|---|---|
| `w1`, `w8` | Spring Lane ~ Colorful Path, White Flag of Usa Shrine | Touhou 9 |
| `w4`, `w10` | Walking the Streets of a Former Hell, Green-Eyed Jealousy | Touhou 11 |
| `w2`, `w5`, `w9` | Koishi (camino), Remilia, Doremy | Hero of Ice Fairy |
| `wl`, `chaos` | parallax, hollow | Vs Sonic.exe |
| `uprising` | avulsion (también es la del game over de Avulsion) | Friday Night Dustin' |
| `cataclysm` | Persecución, parte 2 | Hero of Ice Fairy |
| `hakurei` | petal_drift | Hakurei II |
| las carreras (`hakurei_race`) | Love-Colored Master Spark | Touhou 8 |
| la pelea contra MariSAD (`marisad_boss`) | Oriental Dark Flight | Touhou 9 |
| el incendio de Cataclysm (`cataclysm_fire`; de momento, en `test_fire`) | Solar Sect of Mystic Wisdom ~ Nuclear Fusion (también la del danmaku 13) | Touhou 11 |

Partida: `platformsDone` (los cuatro de los castillos; los de los interruptores se saben por la carta). En `ProgressSetter.STORY_FIELDS`.

## El editor de niveles (él, 26/12/2026)

`herramientas.bat`, 13 (o `tools/bat/niveles.bat`): una página en su navegador que lee y guarda los mismos JSON del juego, dibujados con sus piezas de verdad. Se pueden cambiar los doce y hacer niveles nuevos.

- **Pintar y mover**: la paleta de la izquierda pone suelo, piezas, viento, colinas y lo que mata; en «Elegir y mover» se arrastran, se les cambia el tamaño y hasta dónde llegan (el cuadrito azul). Una zona entera se
  mueve, se copia, y abre o quita columnas en medio del nivel. Deshacer y rehacer. Al lado del ratón, hasta dónde salta BF andando y corriendo.
- **Probar**: guarda y abre el juego de debug en una ventana, con ese nivel, desde el principio o desde la columna que se elija, sin tocar la partida (`-practice -platform-edit`, `PlatformState.EDITING`). El juego
  **se recarga solo al guardar**, con BF donde estaba; F5, desde el principio. Usa el exe más nuevo de `export/debug` y `export/pruebas`, y avisa si es más viejo que las piezas.
- **Monedas**, en «Para señalar el camino» (arriba, «Las monedas»).
- **Copias** en `partidas/copias_niveles/`: `original.json`, como era antes de tocarlo, y otra como mucho cada cinco minutos.
- **Un nivel nuevo sale en el mapa** poniéndolo en el sitio de uno de los doce («Copias y mapa»). En un interruptor tiene que acabar en su botón, y en un castillo, en la puerta.
- Al guardar se quita `route` (por dónde se pasa, para `check.py`): al mover cosas deja de valer. **Lo que él cambie hay que pasarlo por `check.py`**, sobre todo Cataclysm, que tiene que seguir sin poderse sin el negro.
- En Hakurei II y The Uprising, el panel lleva la **carrera**: la casilla de la puerta que se va, o la de la salida (el cuadro de rayas amarillas), y «Buscarle el camino a MariSAD», que hay que pulsar después de cambiar ese tramo.
- En los de interruptor, «**Pelea contra MariSAD**»: sí o no, desde qué columna y cuánto mide. Las franjas amarillas son donde caen los pilares. Al guardar avisa si el suelo no es llano o falta sitio.
- Guardar también escribe en las compilaciones que ya entiendan todas las piezas (las hechas después del último cambio de `PlatformWorld.hx`).

## Cómo se prueba

- Jugarlos: **`tools/bat/plataformas.bat`** (`herramientas.bat`, 14), con el número o el nombre del nivel (`w1`, `cataclysm all`...); 13, la escena de Hakurei II; 14 y 15, la carrera; 20, MariSAD en The Uprising; 24, su carrera, sin escena; 21, la pelea; 22 y 23, el incendio y el puente. **Al cambiar de sitio un suceso, cambiar ahí su casilla (`-platform-at`) y en `tools/dialogos/contexto.py`**: el 29/12 seguían en los recorridos viejos. Abre el juego de debug más nuevo, el normal o el de pruebas, como `raymond-escenas.bat`
  y `eventos.bat`. O `eventos.bat`, grupo PLATAFORMAS, desde el mapa.
- `python tools/platform_check/check.py`: todos se pasan (también volviendo desde cada punto de control, y entrando en cualquier momento del turno de los casetes), y Cataclysm solo con el negro. Repetirlo al tocar un
  nivel o el movimiento (`FNF_CHECK_JOBS=1` si él está jugando; con los casetes tarda más de diez minutos).
- **Por dónde se pasa** (`route` en el JSON): en los niveles largos la búsqueda va de sitio en sitio. Se ponen en `build_platform_levels.py` con `.w()` (en la última pieza), `through` (en el aire) y `air` (saliendo
- **`python tools/platform_check/atajos.py <nivel> [sala…] [--ver]`**: por cada sala, si se pasa (con el BF de verdad y con uno un 6 % peor), cuánto tarda, cuánto se está parado, cuánto se corre y los saltos a ciegas; y **la prueba de atajos**: quita cada pieza,
  y además prueba por encima del techo, pateando, con la velocidad y el salto extra que se traen de la sala de antes, y volviendo atrás. `MAL … se pasa sin X` es que X sobra. `~` es que solo lo haría un BF un 6 % mejor que el que hay; `-`, que sobra a propósito; `?`, que no
  sale en un millón y medio de intentos pero no se ha mirado todo. `--cadena`: el nivel entero, sala tras sala y desde cada bandera (es lo que usa `check.py` con estos cinco). `--gente`: tres jugadores de mentira, de torpe a bueno; corrigen tras cada patada en la pared, y dice aparte cuándo no han muerto sino que se les ha ido el minuto y medio. `--fondo`: los `?`, con mucho más tiempo.
  de un muelle). Al mover algo de sitio, revisar que sigan teniendo sentido; el fallo dice en qué número de sitio se queda (`stuck`).
- A cada solución se le quitan **las esperas** que nadie haría (se salta cada trozo en el que BF no se mueve, si sin él sigue llegando): es la que se ve en los vídeos. `check.py --recortar` lo hace con las ya
  guardadas.
- `python tools/platform_check/check.py --repasar [nivel…]`: en vez de buscar, vuelve a jugar las soluciones guardadas. Tarda segundos: es lo que hay que pasar al tocar el movimiento sin tocar los niveles.
- `python tools/platform_check/camera.py`: que BF no se va del centro, después de `check.py`.
- `-platform <nivel> -platform-demo <solución>`: BF lo juega solo con lo que encontró ese programa (`docs/guides/testing.md`). `-platform-file <json>`: un nivel de pruebas.
- `python tools/platform_check/video.py [nivel ...]`: un vídeo por nivel, jugado solo, sin ventanas (`.claude/pruebas/plataformas_videos/`). El juego graba sus fotogramas con `-platform-record <carpeta> <segundos>`
  (`objects/platform/PlatformRecorder`, solo debug).

- **Un nivel suyo, sin ruta**, que el buscador no acaba: por tramos, con las opciones `start` y `got` de `Check.hx` (empieza de pie en un sitio, con esos interruptores ya tocados, y vale con llegar al último de la ruta).

## Historial

- 30/12/2026 (él): los avisos y las teclas que salen en pantalla, en `game_lines.json` (`platform_keys`, `platform_list`), para cambiarlos en `dialogos.bat`.
- 28/12/2026 (él, por la tarde): los cinco niveles que no son suyos, hechos otra vez por salas, más largos y sin atajos, con una prueba que los busca. La sala de la pelea contra MariSAD, la misma casilla a casilla.
- 30/12/2026 (él): Raymond ya no se queda en el aire (Hakurei II y Cataclysm), cartel de los bloques negros en Cataclysm, el retrato de MariSAD en sus ocho cartas, y al volver a un interruptor pulsado solo se ve el botón.
- 29/12/2026 (él): las dos carreras contra MariSAD, con la filosofía de los niveles y más largas; el menú de trajes, como su maqueta A; monedas en los cinco niveles largos.
- 28/12/2026 (él, por la tarde, tras probarlos): en la pelea contra MariSAD, cámara quieta, Master Spark que funcionan, el último que se estropea con su sonido, cartas con retrato y nombre, y Raymond mirando desde una nube; más piques entre las dos también en las carreras.
- 29/12/2026 (él): MariSAD ya no lleva la capa en Stardust Reverie (salta y señala) ni en el Master Spark desde arriba (gira). En la embestida, sí: la original le gusta más.
- 27/12/2026 (él, de madrugada): los cuatro castillos y el Black Switch, rehechos y más largos; MariSAD corre sin descansos y con tropiezos, y la pelea, en su sala.
- 27/12/2026 (él, por la noche): borde verde con el salto extra, la carrera guardada al girar y en el salto en la pared, y el bloque con flecha, que entra en los huecos sin ir cuadrado al píxel.
- 27/12/2026 (él): MariSAD, sus dos carreras y la pelea del Black Switch; Raymond aparece antes de que BF frene; The Uprising crece con el motor y la carrera.
- 27/12/2026 (él): se baja por las plataformas agachado y saltando, y la tabla de los controles, con las teclas del jugador.
- 26/12/2026 (él): las físicas de Mario (carrera, resbalón y caída que crece), barras negras a los lados, marcador con vidas infinitas, los fondos desde su hoja original y otra pose para el susto. Al volver a un interruptor ya pulsado, BF sale donde haya sitio y con las puertas abiertas
  (`standByButton`): en su W4 aparecía dentro del muro. Todas las soluciones, buscadas otra vez, sus W1, W2 y W4 incluidos, sin cambiar ningún nivel; Cataclysm sigue sin pasarse sin el negro. Marisa, con los descansos más cortos (35,5 s), porque BF sin fallar tarda ahora 27,3 (antes, 38,9 y 30,9).
- 26/12/2026 (él, al final de su W4): los límites de todos los niveles, cubiertos con su terreno. Antes, fuera del nivel solo se dibujaba un precipicio donde había suelo: al final de W4 se veía el cielo, con sus pinchos colgados de una pared invisible, y por arriba se podía salir.
- 26/12/2026 (él, haciendo W4): el tronco ya no se atraviesa al volver a caer en él, se baja por las corrientes pulsando abajo y la pluma va al doble de rápido. El tronco fallaba en 1 de cada 17 saltos: subía un píxel justo cuando BF llegaba y se le quedaba por encima
  de los pies; ahora se mira dónde estaba cada pieza antes del paso (`PlatformWorld.tall`). Su W4 se pasa entero, sin cambiarle nada; antes, el hueco de la corriente (columnas 199 a 201) no se podía bajar.
- 26/12/2026 (él): las burbujas disparan en las ocho direcciones de Celeste. Antes, solo a los lados y arriba, aunque el aviso ya enseñaba también la flecha de abajo. Y una burbuja pegada al suelo, al techo o a una pared ya no corta el disparo (`PlatformWorld.free`).
- 26/12/2026 (él, tras hacer W2): el impulso de Celeste en los bloques en marcha, el `zip` macizo y con sus tiempos, y el tictac de los casetes solo cuando se ven. Su W2 se pasa entero, sin cambiarle nada (comprobado por tramos).
- 26/12/2026 (él, tras hacer su primer nivel): BF siempre en el centro, la cámara tan lejos como en SMW, monedas que señalan el camino, las teclas encima de BF cuando hacen falta, y el dibujo de Raymond al saltar, el del salto (era el de derrapar).
  Su W1 se puede pasar entero (lo encontró `check.py`, sin margen): lo más justo es el salto de la compuerta a la colina de la llave, que pide llegar corriendo a tope y volver a saltar al pisar.
- 26/12/2026 (él): Marisa derrapa y Raymond corre hacia el precipicio, con los cuadros de su hoja que faltaban por usar (`tools/build_platform_art.py`).
- 26/12/2026 (él): BF derrapa cuando aparece Raymond, el fuego va a 420 y se oye al perseguir, y seis músicas nuevas, elegidas por él en una página (`.claude/musica-plataformas/`, local).
- 26/12/2026 (él): derrape, arbustos, niveles mejor apoyados, el último renglón de píxeles de cuatro dibujos (el pie de Raymond al caer y tres de Marisa salían cortados) y los tres sucesos de castillo, en niveles de prueba.
- 26/12/2026 (él): la carrera contra Marisa al final de Hakurei II, con su música; al caer suena la muerte de Celeste y no la tubería.
- 26/12/2026 (él): sonidos de la llave, su puerta y la compuerta, cuadrados con la imagen. Son los de Celeste recolocados (`SCENES` en `tools/build_platform_celeste.py`): allí acompañan a escenas más largas. La llave vuela 12 pasos a la cerradura (`LOCK_KEY`) y la puerta revienta al dejar pasar (`LOCK_OPEN`).
- 26/12/2026 (él): el salto sonaba 0,23 s tarde: `jump.ogg` venía de su mod con ese silencio delante. Recortado (`tools/late_sounds.py`); los vídeos iban bien, a menos de un fotograma.
- 26/12/2026 (él, tras ver el vídeo): la pluma, con las piezas, tiempos y colores de Celeste (`starFly`, `hair`); la primera bola la había dibujado yo.
- 26/12/2026 (él): Raymond aparece sin luces, puertas cortas con los cuadros de SMW, la bola de la pluma, sonido propio del salto en la pared, muertes por pinchos y aplastamiento, y su editor de niveles.
- 26/12/2026 (él): salto en la pared, con pozos en W1, W4, The Uprising y Hakurei II; el bloque con flecha de W10 y los casetes apagados, que casi no se veían, con color y borde.
- 26/12/2026 (él, tras probarlo): vuelven los sonidos de antes, BF sin aplastarse, **los doce niveles rehechos con las mecánicas** y puntos de control.
- 26/12/2026 (él: la cámara errática, las puertas, que se sienta vivo): cámara nueva, puertas con arriba, polvo, sonidos de Celeste, ambiente, muerte nueva y las piezas nuevas.
- 25/12/2026: la escena de Raymond en Hakurei II se quedaba parada con las barras puestas (nadie movía a Raymond); y en `w2`, una tabla pasaba por encima de dos bloques amarillos.
- 25/12/2026: hechos los doce. Los temas, los fondos y la música, elegidos por él sobre maquetas.
- 27/12/2026 (él): menú de la canción antes del nivel en los castillos, su estrella, la lista en el menú principal y el suceso del motor en The Uprising.
- 30/12/2026: en Cataclysm, quien pasa de un salto a toda carrera seis bloques más allá de donde salta el fuego se queda en seco en el aire y cae ahí (`PlatformWorld.LEAP`): aterrizaba junto al borde y se iba al foso con la escena puesta.
