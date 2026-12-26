# Noche de pruebas del 26/12/2026

> Lo que pidió: dos beta testers por caminos distintos, caza de fallos, UX/UI, sinergias de cartas, objetos y maldiciones, y uno o dos vídeos largos. Todo con `-mute`, en un escritorio
> aparte y en partidas de prueba: la suya y la release no se han tocado. Nada está comprobado de oído.

## Los dos testers

| | Tester 1, «directo» | Tester 2, «todo» |
|---|---|---|
| Cómo juega | Regular (habilidad 0,6), derecho al final | Sin fallos (habilidad 1), lo explora todo |
| Ruta | 73 niveles, la más corta que abre W13 y W14 (con el secreto de W1 y el Lost World). Al perder con Raymond por falta de estrellas, vuelve a por más | Todos los niveles, misiones con carta, tiendas, interruptores, plataformas, almas y TASK KILLER |
| Empieza | De cero, con la primera sesión de Raymond | De cero, con la primera sesión ya hecha |
| Hasta dónde llega | **Hasta Unbeatable, con ayuda**: 136 niveles, 226 estrellas, 50 logros y 410 muertes. Hubo que darle por superadas 24 canciones, también Unbeatable | **Hasta el final**: 144 niveles, 386 estrellas, 51 logros, los cuatro key items y el TASK KILLER. Pasa 11 de los 12 niveles de plataformas (le faltó el de W4) y ningún cierre del juego |
| Finales | **Uno**: el Bad Ending 1, al llegar a Raymond con 88 estrellas. Volvió con 201 y le ganó; sin pasar Unbeatable por sus manos no hay más | **Los cuatro**: Bad Ending 1 (llegó con 164 estrellas y hacen falta 200), 2 y 3, y el bueno con Daisuki y los créditos |
| Vídeo | `.claude/videos/noche_26-12/tester1_directo_al_final.mp4`, 79 min, con índice en `tester1_indice.txt` | `.claude/videos/noche_26-12/tester2_lo_explora_todo.mp4`, 91 min, con índice de minutos en `tester2_indice.txt` |

Un tercero, de ensayo, empezó en W13 con todo lo demás hecho para ver el final antes de que llegaran los otros dos: `los_cuatro_finales.mp4`, en la misma carpeta, solo con los finales. Los vídeos llevan un trozo de
cada cosa, no la canción entera, y lo que pasa fuera del juego (la carpeta y los candados) sale como cartel.

## Fallos encontrados y arreglados

1. **Título largo en el menú previo:** «It's Complicated (Sayori Mix)» se partía en dos líneas y pisaba el nombre del mod. Ahora cabe en un renglón. También las misiones: la
   tercera de Perfect Math («9 or less in total») se salía por debajo del cuadro.
2. **El juego se cerraba al saltar un vídeo que aún se estaba abriendo** («Null Object Reference», al acabar You Can't Run). El aviso del tamaño del vídeo llegaba con el vídeo ya borrado. Provocado
   a propósito, fallaba al primer intento. Afectaba a cualquier vídeo del juego, sobre todo con el PC lento. Arreglado en un solo sitio, `source/hxvlc/openfl/Video.hx`.
3. **La llave de Bad Day no se podía coger con mando**, solo con el ratón, y es la que abre el camino secreto de W1. Las de Silly Billy y Sorry Missclick ya iban con los dos. Ahora también: el stick mueve
   un cursor y el botón de esquivar hace clic.
4. **Alma azul: golpes que no se podían evitar.** Cuando el suelo cambia de pared, el corazón sale lanzado y no se maneja; si cruzaba un hueso, quitaba vida y se perdía la misión «Never get hit in the
   heart» de The Uprising. Ahora, en ese vuelo no le dan. Afecta a The Uprising, Cataclysm y Kinemorto.
5. **Las canciones con vídeo no soltaban la memoria.** Unas treinta. En Broken Reality eran 23 MB cada vez que se empezaba: unos 250 MB si se repite once veces. Ahora no sube nada. Era un
   fallo de la librería de vídeo; arreglado en un solo sitio, `source/hxvlc/flixel/FlxVideoSprite.hx`.

## Sin explicar

- **Un cierre que no he podido repetir** («Null Object Reference», 05:51): al pulsar PLAY en Heatwave con la Red Card, tras 23 minutos de partida seguidos. Al volver a entrar cargó bien, y repitiendo
  Bite y Heatwave diez veces seguidas, también. El registro de esa vez se perdió; desde entonces se guardan todos.

## Comprobado, y está bien

- **Dieciséis secciones de alma, de diez canciones**, a velocidad normal: el tester las pasa sin golpes o con uno.
- **Heatwave, «3 golpes o menos»:** jugando bien (buscar el hueco y disparar a las bombas en cuanto asoman) salen 1 o 2 en cinco de seis intentos, y una vez 3 (los golpes se contaban, sin quitar vida). **Parado, mata en unos diez segundos aunque
  llegues con toda la vida:** es dura para quien no caiga en disparar.
- **Crossed Out Nightmare, las secciones de corazón** (rayos, huesos y la de la guitarra): las cinco se pueden pasar sin un golpe.
- **Cataclysm sin el interruptor negro:** sus plataformas paran, y el aviso («Hollow black blocks. Somewhere there is a switch for them.») dice por qué. No bloquea la partida: al Lost World se llega
  desde Broken Reality. Por eso **el camino más corto al final pasa por el Lost World**: 73 niveles.
- **Memoria:** quitado lo de los vídeos (punto 5), no crece al repetir una canción. Comprobado con 36 canciones con vídeo, cargadas al menos tres veces cada una, sin que fallara ninguna. Los picos (2,4 a 2,8 GB reservados, de 1,3 a 1,8 en uso) son de Kinemorto y de Crossed Out Nightmare. SteamUnlocked es la más
  pesada: 1,46 GB en uso a velocidad normal, y 2,1 con el tester a cuatro veces la velocidad.
  Los saltos más grandes de la noche (4,4 y 5,5 GB, al volver al mapa) **no eran del juego**: eran de mi tester, que contaba las estrellas de toda la partida cientos de veces para decidir adónde ir. Corregido. Abrir el mapa principal,
  con sus ocho mundos, deja el juego en unos 280 MB, y el camino del mapa de la M se calcula en 8 milésimas.

## Para decidir (él)

1. **Killbind puede cerrar el paso a la historia.** «Siempre se pierde», pero solo si aguantas hasta el segundo 96, y antes de eso los intentos son infinitos (así lo planeamos). El tester regular
   ha muerto cuatro veces seguidas entre los segundos 39 y 52, sin otra salida que repetir: es lo segundo que se juega. Propuesta: a la tercera muerte, que también cuente como perdida y Raymond se ría.
2. **Dónde se atasca un jugador regular** (habilidad 0,6), camino del final y sin otra ruta. En estas murió muchas veces y hubo que darle la canción por superada para que siguiera:

   | Canción | Dónde muere | Por qué |
   |---|---|---|
   | **Broken Reality** (W13) | Lo mejor, el segundo 223 de 448 | Cada fallo quita el doble y la vida baja sola |
   | **Bonetravaganza** (W11) | Segundos 37 a 41 | Nueve fallos bastan |
   | **Ultra Field** (W12) | Segundos 73 a 78 | Muchas notas naranjas seguidas, con la mitad de margen y el doble de daño (lo pediste tú el 16/12) |
   | **Trick or Trouble** (W12) | Segundos 351 a 355 | Una tanda de unas diez notas por segundo que dura casi veinte |
   | **Godspeed** (W12) | Segundos 212 a 218 de 348 | La vida no se cura: caben 32 fallos en 1.221 notas, y él acierta el 95 % |

   Al volver a por estrellas se atascó igual, doce muertes en cada una, en otras once. Dónde muere más:
   Crossed Out (56 a 69 de 332), Thermal Shock (64 a 68 y 208 a 217 de 250), Mortal Dash (178 a 182 de 275), Scarlet (8 a 28 de 116), Suffering Siblings (19 a 42 y 184 de 315),
   Prey (61 a 86 de 284), Bite (134 a 141 y 168 de 242), Gospel (90 a 94 de 136), Heatwave (61 a 81 de 293), Flowering Night (82 a 93 de 210) y Found You (142 a 170 de 344: se acaba a los 20 fallos).
   Y en el último tramo: Night of Nights, Rabbit Hole, Hakurei II y Cataclysm, y en W14 Termination, Ballistic, Triple Trouble y Unbeatable. En esta muere siempre hacia el 150 con la vida casi llena: de 2:23 a 2:54 un solo
   fallo mata (es del mod, y la dejaste así).
   Las que pasó a la quinta o a la octava, justo por encima: Dictator, Cornered, Silly Billy, Hellbent, Perseverance, Too Slow y Endless (US).

   Son tuyas: no las he tocado. Una persona aprende al repetir y el tester no, así que es un aviso, no una medida.
3. **Las estrellas que hacen falta.** Yendo derecho, a W13 se llega con unas 90 estrellas, y para sobrevivir a Raymond hacen falta 200: sale el Bad Ending 1 y hay que volver a por más de cien. Si
   es lo que buscabas, está bien; si no, se puede bajar el 200.
4. **El final bueno pide un «full combo».** Uno de sus cuatro objetos, la Love Letter, solo sale con todas las estrellas de World of Chaos (W3X), y una es no fallar ni una nota. Sus flechas
   negras solo se pueden pulsar con la carta JOKER puesta: sin ella, ese full combo es imposible, y con ella sigue siendo una canción entera sin un fallo. Si es demasiado, se puede cambiar esa misión.
5. **Crossed Out Nightmare, los tres huesos del segundo 155.** El tercero sale 1,57 s después del segundo y un salto dura 1,72: si saltas el segundo más de 0,3 s después del aviso, el tercero te da
   seguro, y cada golpe quita media vida. Es el ritmo del mod original: se puede dejar así o retrasar un poco el tercero.

## Cartas, objetos y maldiciones

Cada combinación, tocada 50 segundos en la parte difícil de siete canciones (Hellbent, Crossed Out Nightmare, Choma, Cat Patella, Godspeed, Unbeatable y Cataclysm): las ocho cartas, las nueve
maldiciones, cuatro grupos de tres objetos y cuatro mezclas (la peor, con las nueve maldiciones a la vez).

**182 combinaciones, sin un solo cierre.** Cada una se tocó una sola vez: las diferencias pequeñas son azar. Lo que se ve:

- **Las reglas entre ellas funcionan:** con Curse of the Robbed no se lleva carta aunque esté puesta, y con Beggar no valen los objetos. En Freeplay (Choma), ni objetos ni maldiciones, como estaba decidido.
- **Las nueve maldiciones a la vez** se aguantan en las seis canciones del mapa.
- **Las maldiciones se repiten si no te ganas a los tenderos.** Solo caen las que ya te puedan quitar: con Gaster y Spongephanes de tu parte, siempre es Blind o Wicked. Al tester 2 le cayó Wicked tres
  castillos seguidos. Es lo que decidimos; si se hace repetitivo, se puede pedir que no salga la misma dos veces seguidas.
- **Curse of the Injured en Cat Patella** es la pareja más peligrosa: la vida baja al 5 % con solo cinco fallos, y sin maldición no pasa del 49 %.
- **Las cartas verde y roja** son las que más vida cuestan en Hellbent (29 y 22 % al acabar, contra 89 % sin carta). La roja fue la única que perdió en Cataclysm.
- **Starman, Cape Feather y Note Block** es el mejor trío: de los cuatro, el que menos fallos deja en cinco de las siete canciones.
- **Crossed Out Nightmare castiga las esquivas:** cada una que se falla quita media vida, y por eso caen 11 de las 26 combinaciones, sin que tenga que ver la carta. La primera tanda decía que era
  imposible pasar del segundo 68: era un error de la prueba, que empezaba después de la nota rosa que carga la carta contra Cuphead. Repetida desde el segundo 44, sale.

## UX: para decidir (él)

1. (OPTIONS, decidido: se queda como en Psych.) (La **pantalla de carga**, hecha: opción C.) Seguían con el fondo morado de garabatos de Psych; el resto de menús va al estilo de Hakurei II.
2. El menú principal dice todavía «Psych Engine v1.0.4» abajo.
3. **Letra tapada en los vídeos de Vocaloid:** en siete canciones (World Is Mine, So Sorry, Spoken For, Static, Toxic Gossip Train, Machine Love y Popipo) la letra en inglés que lleva el
   vídeo cae justo detrás de la barra de vida y de la puntuación, y no se lee. La puntuación debajo de la barra la pediste tú el 21/12: se podría subir la barra en esas siete, o dejarlo.
4. **El contador de FPS y memoria** (arriba a la izquierda) pisa los títulos de FREEPLAY, ACHIEVEMENTS y del menú principal. Se quita en OPTIONS, pero viene encendido: se podría apagar de fábrica.

## Lo que se arregló después (él dio el visto bueno el 26/12)

| Lo que decía el informe | Qué se ha hecho |
|---|---|
| Killbind puede cerrar el paso | A la **tercera muerte** cuenta como perdida: Raymond se ríe y sigue la historia. Su frase del game over «Infinite tries…» ya no es del todo verdad: es suya, sin tocar |
| World of Chaos pide un full combo | La misión pasa a **menos de 6 fallos** |
| Crossed Out Nightmare, el tercer hueso | Sale tres pasos más tarde (1713) |
| La misma maldición dos veces seguidas | Ya no, salvo que sea la única que se pueda quitar |
| Letra tapada en siete canciones de vídeo | La barra y la puntuación suben por encima de la letra (`lift` en `vocaloid.json`) |
| «Psych Engine v1.0.4» en el menú | Fuera; el motor sigue en los créditos |
| El contador de FPS | Apagado de fábrica, y una vez también en su partida; en OPTIONS se vuelve a poner |
| OPTIONS | **Se queda con el estilo original de Psych Engine**: decisión suya, cerrada |
| Pantalla de carga | **Hecha**: eligió la opción C (26/12) |
| Las 200 estrellas y las canciones muy duras | **Sin tocar**: decisión suya |

## Cartas y objetos, canción a canción (26/12)

Leídas las 156 canciones del mapa contra lo que dice cada carta y cada objeto. Lo que fallaba, arreglado: `docs/specs/cards.md` («Cuánto sirve cada una») y `docs/specs/items.md` («Donde la vida es del escenario»).

Después, 32 combinaciones jugadas por el tester (las 30 canciones tocadas, cada una con la carta y los tres objetos que le tocaban): **ningún cierre**. De ahí salió que la goma y el anillo no cubrían las notas
naranjas de Gorefield que se escapan: arreglado.

**Mirado después en el juego (26/12, por la tarde), y no hace falta decidirlo:** las ventanas de Fatality ya las parte la amarilla, y los sueños de Power Hour, el café; los cambios de vista de Violent y
Vivacious no tapan las flechas; la barra de fuego de Unbeatable nunca deja por debajo de la mitad; las franjas negras de The Uprising y Thermal Shock van por detrás de las flechas, y en la parte roja de
Suffering Siblings (v3) no hay ninguna nota suya.

**Para que decida él**, porque es gusto y no fallo, en su página (`.claude/decisiones/decisiones.html`, local). **Decidido y puesto el 26/12 por la tarde** (`docs/history/DECISIONS.md`), menos el punto 6, que preguntó qué hace cada cosa:

1. **Abandoned**: ¿la verde quita que el agua tape, o la azul que quite vida? Hoy solo ayuda la amarilla.
2. **La morada** no evita que las flechas cambien de sitio en Bonetravaganza (hacia 5:10 pasan al centro), No Hero Remix (0:03 a 0:19) y Broken Reality. **Corregido:** aquí ponía «el cambio a morado de
   Bonetravaganza», y no hay ninguno: era este cambio de sitio, que no quita la carta morada.
3. **La naranja en Teto the 31st** no hace nada.
4. **La Wind-up Key no hace nada** en Tetoris, Abandoned, Rot for Clout, Fatality, Ursed, Somari, Prey, SteamUnlocked ni Hakurei II: su vida es otra. ¿Avisarlo en el menú previo?
5. **La Skull en Ursed, Somari y Prey** da doble EXP sin riesgo: esas canciones no usan la barra.
6. **Paracetamol y Starman** no reaccionan si un golpe va directo a cero, y la **Moon Dial** no ensancha las ventanas propias de un escenario.
7. **Diez canciones sin ninguna carta útil**: Lo-Fight (y Erect), Parish, World Is Mine, No Party, High School Conflict, Your Reality, Teto the 31st, Dismantle y Epiphany (Lyrics).

## Código de las otras sesiones, revisado

Leído entero lo de almas, finales, incendio de W13, códigos y tele, tienda de Gaster, ventana de la tienda de Raymond, vídeos que se saltan y plataformas: sin fallos.
