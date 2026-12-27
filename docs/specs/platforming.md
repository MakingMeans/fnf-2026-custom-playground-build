# Los niveles de plataformas

> Estado: programado, pendiente de la prueba del usuario · Última revisión: 26/12/2026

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
| `wl` | Negro | Bloques de casete; cristales | 2 |
| `uprising` | The Uprising (W1X, `x1-4`) | Llaves y puertas; suelo que se rompe, salto en la pared, dos pilares con púas y pinchos | 2 |
| `cataclysm` | Cataclysm (W2X, `castillo`) | Bloques que caen y que arrancan; casetes y, al final, dos bloques con cara | 2 |
| `chaos` | World of Chaos (W3X, `castillo`) | La pluma; viento y nubes | 2 |
| `hakurei` | Hakurei II (Lost World, `castillo`) | Repaso de varias, con un pilar y pinchos; camino final con la escena de Raymond y, detrás, la carrera contra Marisa | 2 |

En los ocho de interruptor, al final está el botón (los bloques de ese color se llenan y sale su carta); en los cuatro de castillo, la puerta (se abre el menú de la canción). **Cataclysm es imposible sin el
interruptor negro**: dos huecos que solo se cruzan sobre sus bloques. Cada uno enseña su pieza sin peligro, la usa en serio, le da una vuelta y acaba con un tramo que lo junta (él, 26/12/2026).

## Reglas (invariantes)

- **Morir no cuesta nada**: fundido y otra vez al último punto de control (o al principio). No hay vidas, enemigos ni tiempo.
- **De qué se muere** (él, 26/12/2026): de caerse, de **pinchos**, de un **pilar con púas**, **aplastado** entre un bloque que se mueve y algo sólido, y de tocar los tentáculos del suelo que solo se pisa una vez. Lo que
  se mueve empuja a BF, y solo lo aplasta si no tiene adónde ir; si le pilla por el borde (5 píxeles), se escurre. Los pinchos matan por dentro del dibujo, no por la punta.
- **Puntos de control**: la bandera (casilla `C`) se enciende al pasar, también saltando o volando por encima (hasta diez casillas sobre su suelo): no se puede dejar atrás sin él. Al volver, las llaves, puertas e interruptores quedan como estaban en ese momento; lo demás, como al empezar.
- **Se puede salir cuando se quiera** (ESC: seguir, volver al principio o salir) y dejarlo para otro día.
- **Los interruptores pulsados ayudan**: los bloques de su color son de verdad en todos los niveles; los demás, solo su contorno. Ningún nivel, menos Cataclysm, necesita uno.
- **A las puertas se entra pulsando arriba** delante de ellas (él, 26/12/2026): pasar por delante no hace nada. Sale una flecha, y la primera vez, la tecla. **Entrar es corto** (él, 26/12/2026): BF se pone de
  espaldas, en medio de la puerta, y la pantalla se cierra con los cuadros de SMW, los mismos con los que se entra en un nivel desde el mapa (`PlatformState.mosaic`; al empezar se abren igual). Sin los shaders, solo el fundido.
- Hasta pasar el nivel no se llega a la canción del castillo. Si el castillo ya estaba ganado (partidas de antes), no sale.
- En Cataclysm, tras dos caídas, una frase dice que falta algo.
- Las teclas son suyas, en Opciones → Controles → PLATFORMING: mover (A y D, o flechas), **arriba** (W o flecha arriba), abajo (S), saltar (ESPACIO o Z) y correr (SHIFT o X). También con mando.
  Hasta el 26/12, arriba y abajo movían la cámara para mirar; con BF siempre en el centro, ya no.

## La escena de Hakurei II

En el tramo final, un camino en el que no se puede morir: BF se para, entran barras negras arriba y abajo y, tras un instante de silencio, **Raymond aparece de golpe delante de él** (él, 26/12/2026), dibujada como en
SMW, sin luces ni parpadeos: no estaba y está, con el sonido de aparición de Sonic 3 (él, 26/12/2026). Dice cuánto le molesta que él siga en pie, se va andando por la derecha y salta al vacío. Las frases, `platform_hakurei` en `raymond/script.json`; cada una puede llevar una postura (`idle`, `front`, `back`, `up`).

## La carrera contra Marisa, detrás de esa escena (él, 26/12/2026)

`objects/platform/PlatformRace.hx`. Al llegar a la puerta, tiembla, le salen las alas de SMW y se va volando por la derecha. Cae Marisa del cielo (su hoja de SMW, la misma de Raymond) y reta a BF: el primero que entre.

- **Reglas**: ya no hay puntos de control. Caer, o que llegue ella antes, devuelve a la salida, sin repetir la escena. Si gana ella, entra, un pilar con púas aplasta la puerta, suelta una frase (que pasa sola; no repite
  hasta que las ha dicho todas) y se vuelve a empezar. Si llegan a la vez, gana BF. Arriba, una barra con las dos cabezas.
- **Ella corre de verdad**: es otro `PlatformWorld` del mismo nivel con las teclas de una solución grabada (`data/platform/race/hakurei.json`), con cuatro descansos (`RESTS` en `tools/platform_check/marisa.py`: más largos, más
  fácil). No choca con BF. **Al cambiar ese tramo hay que volver a buscarle el camino**: `python tools/platform_check/marisa.py`, o el botón del editor. Si se quedara sin camino, no estorba: BF gana igual.
- **En ese tramo, solo piezas que van con el reloj o que no se gastan** (pinchos, muelles, pilares, tablas que van y vienen, paredes, cristales): ella y BF no comparten nivel, y un tranvía o un bloque que se cae estaría en un
  sitio para cada uno. Los casetes se callan.
- **Marisa derrapa** (él, 26/12/2026) con el cuadro de su hoja, los pies por delante, y con polvo: al frenar para sus descansos, al cambiar de lado y al llegar a la puerta (`PlatformRace.skid`).
- En el JSON, `race` es la casilla de la puerta que se va; la `D` es donde aterriza. Hasta que empieza, la cámara no pasa del precipicio en el que salta Raymond.
- **Música**: *Love-Colored Master Spark*, la suya (Touhou 8). Las frases, en `raymond/marisa.json` (se cambian en `dialogos.bat`, «La entrada de Hakurei II»). Su voz, `sounds/platform/marisa_1..4`: la de Badeline burlona, un poco más aguda (la eligió él entre cuatro, 26/12).
- Verlo: `plataformas.bat` 14 (desde la puerta) y 15 (directo a correr); `-platform-race [scene]`.

## Lo que hace Raymond en los otros tres castillos (él, 26/12/2026)

`objects/platform/PlatformEvent.hx`. **Hecho y probado, pero solo en tres niveles de prueba** (`test_engine`, `test_fire`, `test_bridge`): sus niveles los diseña él, y se pone desde el editor, «Lo que hace Raymond». Nada de
interruptores «!»: ella hace algo y desde ahí el nivel cambia.

| Nivel | `event.kind` | Qué pasa |
|---|---|---|
| The Uprising | `engine` | Aparece colgada de la cuerda del motor de SMW, tira y las trampas (pinchos, pilares y bloques con cara), que hasta entonces no hacen nada, se encienden |
| Cataclysm | `fire` | Tira una antorcha de SMW y detrás de BF nace el fuego de W13 (`overworld/events/firewall`), que lo persigue **hasta la meta y no se apaga**. Al morir se vuelve al punto de control con el fuego otra vez detrás. Música propia: `platform/cataclysm_fire` |
| World of Chaos | `bridge` | BF cruza un puente de tablas (cosa `bridge`, `w`); ella lo corta por la otra punta con el cuchillo de carnicero (el sprite del objeto) y se cae tabla a tabla hacia él. **No mata**: debajo tiene que haber otro trozo del nivel por el que volver a subir. BF no manda desde que pisa la columna hasta que cae: si no, saltaba a tierra firme y se libraba. Si pasa la columna saltando, cae a plomo en el puente |

- En el JSON: `event: {kind, at, speed}`; `at` es la columna en la que empieza y `speed`, la del fuego (**420** = 1,64 píxeles por paso desde el 26/12/2026, él: «más rápido»; antes, 290. BF andando va a 1,25, corriendo a 2,25 y a toda carrera a 3: andando lo alcanza). Hasta 500 el nivel de prueba se pasa; a 580 ya no.
- **El fuego se oye mientras persigue** (él, 26/12/2026): `events/fire_chase`, el mismo bucle de Sonic 3 que el del mapa, pero 10 dB más alto, porque la música lo tapaba. Más fuerte cuanto más cerca; con la pausa, baja.
- **Cuando aparece Raymond, BF derrapa** (él, 26/12/2026; antes se llevaba las manos a la cabeza): `PlatformState.brake()`, con el polvo del derrape hasta pararse. También en Hakurei II, donde ella, al irse, anda unos pasos y **corre hacia el precipicio** con sus cuadros de correr (`run`, él, 26/12/2026). La hoja de BF no trae un derrape propio: es `MarioThrow`, el mismo que al girar corriendo. **El susto** (él, 26/12/2026): cuando ella aparece, cuando cae Marisa del cielo y en los golpes, BF se queda en el cuadro de caer (`MarioJumpRight0001`), que eligió él. Las manos a la cabeza (`MarioOh`) ya no se usan.
- **La escena, una vez por partida** (`platformEvents`; en las pruebas, solo en memoria): unos 3 s y una frase (`raymond/castles.json`, de ejemplo; se cambian en `dialogos.bat`). **La trampa se queda puesta** en las visitas siguientes.
- Al morir después de la escena no se repite: `PlatformWorld.again` guarda que ya pasó.
- Las puntas del puente son el terreno del nivel (él), no un bloque aparte.
- Durante las escenas la vista baja un poco para que el cuadro de texto no tape a BF (`PlatformState.lift`).
- `check.py` prueba cada nivel con el suceso: sin él, con él ya hecho y volviendo desde cada punto de control. Cataclysm tiene que seguir siendo imposible sin el negro.
- Probarlos: `plataformas.bat`, 17, 18 y 19.

## La cámara (él, 26/12/2026)

**BF va siempre en el centro. Es innegociable** (suyo): ni adelantos, ni zonas muertas, ni pararse en los bordes del nivel.

- **De lado**, clavado. **De arriba abajo**, con un pelo de retraso (`FOLLOW`) para que el salto no arranque de golpe, y nunca a más de 9 píxeles de juego (`SLACK`).
- **Tan lejos como en Super Mario World**: un píxel de juego son tres de pantalla (`ZOOM`), y se ven 20 × 15 casillas (en SMW, 16 × 14).
- **Los límites del nivel, cubiertos con su terreno** (él, 26/12): todo lo que queda fuera por los lados y por arriba es tierra del tema del nivel, y se comporta como tal: BF choca, y en las paredes de los lados puede saltar (`PlatformDecor.earth`, `PlatformWorld.blocks`). Se dibujan 15 casillas a cada lado y 12 por arriba. **Por abajo no**: sigue la última fila, que los huecos son para caerse. En el editor se ven tres casillas de ese borde, que no se editan.
- **Con piezas que se mueven**, sigue su posición sin redondear, y a BF se le dibuja con la misma cuenta que a la vista: no tiembla.
- Solo se aparta de BF en una **escena**, con él quieto, si Raymond queda a más de 116 píxeles.
- **Los temblores mueven la vista, no la pantalla** (`PlatformState.shake`).

**Barras negras a los lados** (él, 26/12/2026): la ventana es de 4:3 (960 × 720) y se ven 20 × 15 casillas, de lado casi como en SMW (16). Cada barra mide 160 píxeles (`PlatformCamera.BAR`); las del mapa, 256: con esas, en un salto a toda carrera no se vería dónde se cae.

**Marcador** (él, 26 y 27/12/2026; `PlatformHud`): el de *Petrifying Plumbers*. A la izquierda, `BF` y debajo `x ∞`, porque las vidas no se acaban; a la derecha, la moneda, las que se llevan y sus puntos (diez cada una).
Sin GF ni los corazones. A las cien monedas no pasa nada. En las escenas se esconde. El mod no trae esos dibujos sueltos, solo grabados en sus vídeos: `tools/build_platform_hud.py` los tiene recuperados píxel a píxel.

Se comprueba con `python tools/platform_check/camera.py`: en los quince niveles, 0 píxeles de lado y 9 como mucho de arriba abajo.

## Las monedas (él, 26/12/2026)

**No dan nada: dicen por dónde se va.** Son las de SMW, con su giro, sus cuatro destellos al cogerlas y su sonido. Las cuenta el marcador; al morir vuelven las cogidas desde el último punto de control, y la cuenta, a como estaba ahí.

- En la rejilla, `$`. Para `PlatformWorld` es aire: no cambian por dónde se pasa. Las dibuja `PlatformCoins`.
- Van **en grupos**, porque una suelta no dice nada: tres en arco sobre un salto, tres en fila por el suelo, en columna hacia arriba, y el rastro entero en un vuelo. Al menos ocho casillas entre un grupo y otro.
- `tools/platform_coins.py --proponer` las saca del recorrido de la solución de cada nivel y las apunta en `tools/platform_coins.json`; `--poner` las pasa a los niveles, y `build_platform_levels.py` las vuelve a poner al generar.
  A un nivel suyo (`edited`), solo si se le nombra, con copia antes y sin tocar nada más. Él las pone en su editor, grupo «Para señalar el camino».

## Cómo se explican las teclas (él, 26/12/2026)

**Cada tecla sale encima de BF cuando hace falta, y no antes**: moverse, saltar, correr, el salto en la pared (en la zona `tip` del nivel), apuntar en la burbuja, volar, bajar por una corriente, el bloque con flecha y la puerta. Es la tecla de verdad (la que
tenga puesta, con teclado o mando), dibujada como una tecla que **se hunde y se pone amarilla al pulsarla** (`KeyCap`). Al hacerlo, se va y no vuelve en toda la partida (`platformKeys`; con una partida nueva, otra vez).

**La tabla de los controles** (él, 27/12/2026; pieza `board` del editor, en «Para señalar el camino»): la del vestíbulo de *Power Star Archives*, con las teclas que tenga puestas el jugador. En blanco, la primera de cada
acción; en oscuro, la segunda; con mando, los botones (cambia sola al cogerlo). Ocupa 15 por 6 casillas, se ve detrás de todo y no se toca. `PlatformBoard` (en debug, `-dm-pad` finge el mando); sus dibujos, de `tools/build_platform_board.py`. En qué niveles va lo decide él.

La lista entera está en la pausa. `PlatformPrompts`; en pruebas, con `-platform-demo` no salen si no se añade `-platform-keys`.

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

- **La carrera** se gana corriendo seguido por el suelo poco más de un segundo (`meter`, el «P-meter» de SMW, de 0 a 112): son unas once casillas. Saltando con todo puesto no se pierde; al soltar correr, chocar o darse la vuelta, baja.
  BF abre los brazos solo entonces, y las piernas van según lo que corre.
- **Cuanto más corre, más alto salta**: 4,8 casillas andando, 5,4 corriendo y 5,7 a toda carrera. De largo, 7,7, 8,8 y 12,1.
- De dónde salen: las velocidades, el P-meter y la salida desde parado, de la página de SMW de [TASVideos](https://tasvideos.org/GameResources/SNES/SuperMarioWorld), y la idea de andar, correr y carrera, igual en [Super Mario Bros. 3](https://tasvideos.org/GameResources/NES/SuperMarioBros3).
  Lo que resbala, lo que frena al girar y la gravedad son de memoria: no encontré una página que los dé. Que una caída larga siga acelerando es mío, porque lo pidió incremental y en SMW se queda en 64.


`PlatformWorld` va a 60 pasos por segundo y en enteros (1/256 de píxel): el mismo botón en el mismo paso da siempre lo mismo, y por eso se puede comprobar solo. Aguanta el salto unos pasos después del borde
(`LATE`) y lo recuerda si se pulsa un poco antes de tocar el suelo (`EARLY`). Se dibuja **como en SMW**: solo los cuadros de su hoja, sin aplastarse ni estirarse (él, 26/12/2026).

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
- Las colinas están en los temas de tierra (W1, W2, W10 y World of Chaos), solapadas, para dar caminos por arriba y por abajo; donde antes flotaba una isla, hay una colina. Los suelos de castillo, cueva, casa
  encantada y rayas son bloques cerrados.

El tema es una imagen de 96×48 (`tools/build_platform_tiles.py`): el suelo sólido (48×48), sus cuatro esquinas interiores y la colina (32×32).

## Las piezas

De siempre: suelo, tablas, bloques de color, muelles, plataformas que van y vienen (`slide`), suelo que se rompe (`crumble`) y troncos (`log`). Con las ideas de Celeste (él, 26/12/2026):

| Pieza | En el JSON | Qué hace |
|---|---|---|
| Cristal | cosa `crystal` | Da un salto más en el aire (BF se ve verdoso). Vuelve a los 2,5 s |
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
| Bloque con flecha | cosa `mover` (`dx`) | Al montarlo avanza; arriba y abajo lo dirigen, y la flecha apunta a lo que se pulsa. Contra algo se rompe y vuelve |
| Puente de tablas | cosa `bridge` (`w`) | Se pisa como el suelo, por arriba. Con el suceso `bridge` se cae tabla a tabla |
| Pinchos | casillas `A` (arriba), `V` (cuelgan), `L` y `R` | Tocarlos mata. Los de los castillos de SMW |
| Pilar con púas | cosa `skewer` (`w` 3, `h`, `dy`, `period`, `phase`) | Tiembla, cae de golpe `dy` casillas y vuelve despacio (con `dy` negativo, sale del suelo). Tocarlo mata. Va por detrás del suelo, y entre su sitio y la punta siempre se ve entero, y pincha (él, 27/12/2026) |
| Bloque con cara | cosa `press` (`w`, `h`, `dx`, `dy`, `period`, `phase`) | Lo mismo, de Celeste, pero sólido: se puede pisar y tocar, y solo mata si aplasta |

`tools/build_platform_levels.py` las pone por su nombre (`crystal`, `bubble`, `falling`, `zip`, `wall`, `wind`, `cas`, `cloud`, `puff`, `creep`, `feather`, `key`, `lock`, `touch`, `gate`, `mover`, `check`, `spikes`, `skewer`, `press`).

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
  Raymond). **Excepción, también suya: al caer al vacío ya no suena la tubería de SMW, sino la misma muerte de Celeste que con un golpe** (`death`). Son de Celeste lo que antes no sonaba: pasos y caídas de BF según el suelo, agacharse y levantarse, chapoteo, vuelta, las piezas nuevas y **un ambiente por nivel en bucle bajo la música**. La música solo cambia en la
  carrera de Hakurei II y, cuando esté, en el incendio de Cataclysm. El menú de pausa usa los sonidos de Hakurei II (`MenuSfx`). El punto de control y la aparición de Raymond suenan a **Sonic 3** (él, 26/12/2026).

## Archivos

| Archivo | Papel |
|---|---|
| `source/backend/platform/PlatformWorld.hx` | El movimiento, las piezas y las caídas. Sin nada de dibujo |
| `source/backend/platform/PlatformCamera.hx` | La cámara: BF, en el centro |
| `source/objects/platform/PlatformCoins.hx`, `tools/platform_coins.py`, `tools/platform_coins.json` | Las monedas y dónde van |
| `source/objects/platform/PlatformPrompts.hx`, `source/objects/KeyCap.hx` | Las teclas sobre BF y la lista de la pausa |
| `source/backend/platform/PlatformLevels.hx` | Qué nivel toca en cada sitio, cuáles se han pasado y qué colores están puestos |
| `source/states/PlatformState.hx` | La pantalla: fondo, suelo, piezas, BF, menú, botón y carta, puerta y la escena de Raymond |
| `source/objects/platform/PlatformRace.hx` | La puerta con alas, Marisa, la carrera y lo que pasa si gana ella |
| `source/objects/platform/PlatformEvent.hx` | El motor, el incendio y el puente que se corta |
| `source/objects/platform/PlatformFx.hx`, `PlatformDecor.hx`, `PlatformSounds.hx` | Polvo, muerte y partículas; hierba y cadenas; qué suena |
| `source/states/OverworldState.hx` | `enterPlatform`, `backFromPlatform` y la puerta de los castillos, antes del menú de la canción |
| `assets/shared/data/platform/*.json` | Los niveles, de `tools/build_platform_levels.py`. Los que llevan `edited` los ha cambiado él y ese programa no los toca |
| `tools/niveles.py`, `tools/niveles/index.html`, `tools/bat/niveles.bat` | **Su editor de niveles** |
| `tools/platform_check/check.py` | Busca solo, con el mismo `PlatformWorld`, cómo pasar cada nivel, y comprueba que Cataclysm no se puede sin el negro |
| `tools/platform_check/marisa.py` | Por dónde corre Marisa: busca la solución más rápida y le pone descansos |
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
| la carrera (`hakurei_race`) | Love-Colored Master Spark | Touhou 8 |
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
- En Hakurei II, el panel lleva la **carrera**: la casilla de la puerta que se va (el cuadro de rayas amarillas) y «Buscarle el camino a Marisa», que hay que pulsar después de cambiar ese tramo.
- Guardar también escribe en las compilaciones que ya entiendan todas las piezas (las hechas después del último cambio de `PlatformWorld.hx`).

## Cómo se prueba

- Jugarlos: **`tools/bat/plataformas.bat`** (`herramientas.bat`, 14), con el número o el nombre del nivel (`w1`, `cataclysm all`...); 13, la escena de Hakurei II; 14 y 15, la carrera. Abre el juego de debug más nuevo, el normal o el de pruebas, como `raymond-escenas.bat`
  y `eventos.bat`. O `eventos.bat`, grupo PLATAFORMAS, desde el mapa.
- `python tools/platform_check/check.py`: todos se pasan (también volviendo desde cada punto de control, y entrando en cualquier momento del turno de los casetes), y Cataclysm solo con el negro. Repetirlo al tocar un
  nivel o el movimiento (`FNF_CHECK_JOBS=1` si él está jugando; con los casetes tarda más de diez minutos).
- **Por dónde se pasa** (`route` en el JSON): en los niveles largos la búsqueda va de sitio en sitio. Se ponen en `build_platform_levels.py` con `.w()` (en la última pieza), `through` (en el aire) y `air` (saliendo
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
