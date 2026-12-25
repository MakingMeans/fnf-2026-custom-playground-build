# Noche de pruebas del 25/12/2026

> Lo que pidió en `docs/PLAN_NOCHE.md`: UX, sinergias, caza de fallos y pasarse el juego entero jugando regular. Todo con `-mute` y en partidas de
> prueba; la suya no se ha tocado. Nada está comprobado de oído.

## Fallos encontrados y arreglados

### Cierre del juego
32. **«Null Object Reference» al entrar en una canción:** el aviso de «ha acabado la música» de una canción que ya se había dejado podía llegar tarde, con la siguiente a medio cargar, y cerraba el juego. Lo encontró la prueba de objetos, que cambia de canción a mitad cientos de veces.

39. **El juego se cerraba al morir en Found You** (el castillo de W5), 2 de cada 7 veces, y alguna vez en Chaos: siete sonidos traían más audio del que dicen y, al cargarlos, el motor escribía fuera de su memoria. También estaban así los instrumentales de Chocolate Milk, Endless US y Fatality y una música de Raymond. Corregidos sin tocar el sonido, y revisados los 1062 del juego con una herramienta nueva (`tools/check_sounds.py`).

### Tiendas, objetos, cartas y maldiciones
1. **Duelo abandonado por el editor de charts:** la tienda seguía creyendo que había duelo y la siguiente canción de Freeplay contaba como ganarlo.
2. **Stale Popcorn no hacía nada en los duelos:** se miraba la vida del final después de repartir la EXP.
3. **Return by Death y puntos de control:** la jeringa gastada antes de un punto de control no volvía al reintentar desde él, aunque los demás objetos sí.
4. **Tema THE PLAN:** los capítulos se repetían o se saltaban cuando se abría uno de en medio. Ahora se apunta cuáles se han contado.
5. **Two-Faced Coin:** en los duelos no sonaba.
6. **Bolsa llena:** la pregunta del premio volvía a salir al abrir el inventario.
7. **Curse of the Robbed:** el inventario decía «Infemme» antes de conocerla.
8. **Retar a un tendero:** ESC durante su frase cerraba la tienda en vez de saltarla.
9. **Carta más usada:** contaba otra vez en cada reinicio desde la pausa. Ahora cuenta al ganar.

### Mecánicas de las canciones
10. **Hoja de dibujo con mando:** no se podía entregar; se acababa el tiempo y contaba 0 %.
11. **Curse of the Wicked y las notas de ESPACIO:** tras la vuelta aparecían arriba, cruzaban la pantalla al revés y saltaban al final. Ahora van en espejo con las flechas (también las de VS Vamp).
12. **6 teclas con mando:** el aviso enseñaba S D F J K L; ahora, los botones.
13. **6 teclas con Curse of the Wicked:** las letras salían en el lado contrario al de las flechas.
14. **Tecla mantenida en el cambio a 6 teclas:** la flecha se quedaba pulsada.
15. **Perseverance:** un roce en la fase del alma quitaba la estrella de «Dodge the blaster».
16. **Volver a mitad de un alma** (jeringa o punto de control): salían de golpe todos los ataques atrasados.
17. **Toxic Gossip Train:** con 30/30 rumores no se perdía; hacía falta el 31.
18. **Risa de Raymond sin dispositivo de sonido:** la canción no llegaba a empezar.
33. **Aviso «6 KEYS IN 3…» con Curse of the Wicked:** quedaba pegado a las letras de las teclas. Ahora, al otro lado de las flechas.

34. **Notas malas que se comían la pulsación de una buena:** si una nota mala acababa de pasar por un carril y detrás venía una buena, al tocar la buena el motor de Psych elegía la mala. En **Termination** eran 38 golpes imposibles de evitar (el 19 % de la vida cada uno): ni una partida perfecta la acababa. Ahora la pulsación va a la que esté más cerca, en todo el juego (`PlayState.nearestGood`). Comprobado: tocada perfecta da 1.513 notas sin un fallo y sus tres estrellas; antes moría a los 48 s. **Termination queda más fácil de como la recordaba.**

35. **Volver a mitad de una nota larga:** al rebobinar, volver a un punto de control o empezar desde un segundo concreto, si caía dentro de una nota larga ya empezada, cada trozo que quedaba de ella contaba como un fallo. En Golden Land, desde el segundo 40, eran 16 seguidos. Ahora la nota entera se va.

36. **La canción se quedaba congelada al salir algo nuevo:** los shaders no se compilaban al cargar, sino la primera vez que se veían. Fantasy Girl se paraba 1,08 s al pasar a Rolling Girl, con dos notas llegando, y Kinemorto medio segundo en el 0:32. Ahora se compilan todos durante la carga, en todas las canciones; medido otra vez, sin parones.

37. **Casi muerto tocando perfecto, en seis canciones** (Suffering Siblings, su V3, No Hero Remix, **Silly Billy**, **Last Course** y Hell Tequilla): el rival quita vida por cada trozo de sus notas largas, y en los motores de esos mods las tuyas curaban igual, por trozos. Aquí solo curaba la cabeza. Sin fallar una nota, No Hero Remix acababa con un 5 % de vida, y Silly Billy (puesta como «Normal») te tenía más de dos minutos y medio por debajo del 15 %; el jugador regular moría allí en el segundo 26 con cinco fallos. Ahora curan por trozos, como ya hacía Abandoned. **Estas seis son ahora más fáciles que antes**: mirar si la dificultad que les puso sigue valiendo.

38. **Parón al volver al personaje del principio** (Triple Trouble en el 2:13, Terminated, Bite, Chocolate Milk y la cuenta atrás de las de Pibby): Psych precarga los personajes que entran, pero no el inicial, así que al volver a él lo cargaba otra vez con la canción en marcha (280 ms en Triple Trouble). Ahora se precarga.

### Mandos y teclas cambiadas
19. **Bloqueo de teclas** (carta café y canciones que lo piden): el rótulo decía la tecla de esquivar elegida, pero solo valía ESPACIO; con mando no había forma de soltarse.
20. **Anillos de Triple Trouble:** lo mismo, solo ESPACIO.

### Mapa y eventos
21. **«La luz de casa» no salía nunca** en una partida de verdad: el evento está en el camino de llegada y ahí no se miraba.
22. **Las dos pistas de Spongephanes no se podían conseguir:** en los datos su tienda tenía otro nombre.
23. **P-Balloon:** dejaba volar a niveles a los que aún no se había llegado; en W13 se podía quedar atrapado en la isla de Hellbent.
24. **Yoshi Egg y premio del nivel en la misma victoria:** BF se iba andando sin recoger el segundo.
25. **Ruta a Lost World:** pedía una canción ya ganada; ahora, lo acordado («The road behind the big castle is not open yet.»).
26. **Tormenta de W14:** la música volvía a subir al salir del mapa justo después de un trueno.
27. **Ganar un nivel saltado con el Skip Ticket:** su camino se borraba y se volvía a construir.

### Interfaz
28. **Sala del interruptor:** con cartas de tres líneas de texto, la nota de abajo se montaba encima.
29. **Letra del mapa:** el punto flotaba a media altura y faltaba el apóstrofo («Gaster's Shop», «You Can't Run»).
31. **Mapa (M):** se volvía a pintar entero cada vez que se abría, casi un segundo en la debug. Ahora, solo si ha cambiado algo.

### Danmaku
30. **Logros de castillo «sin golpes» y «sin bombas»:** se sacaban siguiendo solo desde la jefa (Spell Bookmark). Ahora hace falta el danmaku entero, como dice su texto.

## Revisión de UX y UI

Miradas con capturas: portada, menú principal, Freeplay, opciones, logros, códigos, selección de danmaku, las cuatro tiendas, menú previo a la canción, mapa (M) entero y por dentro, lista de niveles, inventario, cabecera del
mapa, sala del interruptor y los once tutoriales. Lo que estaba mal son los puntos 28, 29 y 31. Lo demás se lee, cabe en su cuadro y no se monta.

## Sinergias de cartas, objetos y maldiciones

**401 pruebas** de unos 50 segundos con un jugador medio, en doce canciones de mecánicas distintas: las 216 de cartas y maldiciones (cada una por separado, y robado con la roja) y 185 de objetos (cada uno por separado, y mezclas de tres objetos, carta y hasta
ocho maldiciones a la vez). Ninguna cerró el juego ni lo dejó parado. Es una sola pasada por combinación: sirve para ver lo que se sale de la fila, no para afinar números.

| Lleva | Canciones en las que muere (de 11) | Lo que se ve |
|---|---|---|
| Nada | 3 | La referencia |
| Carta café | 0 | La que más ayuda a un jugador regular: esquiva sola |
| Amarilla, azul, naranja | 1 | Ayudan siempre |
| Morada, negra | 3 | La morada deja la vida hacia la mitad y ya no sube, como dice su texto |
| Roja, verde | 5 | Cuestan más de lo que dan a quien falla mucho: el triple por fallo y menos cura. Son para jugar bien |
| Roja con Curse of the Robbed | 7 | La peor de todas: se queda el castigo sin la carta |
| Las demás maldiciones, de una en una | 1 o 2 | Molestan sin hacer imposible ninguna. Las que son de ver (Blind, Deaf) no se notan aquí: el jugador de prueba no mira la pantalla |

- **Objetos:** en Kinemorto y Casanova, ninguno cambia por sí solo quién gana. Los que más se notan para mal son Skull y Two-Faced Coin, que es lo suyo.
- **Ninguna combinación** hace inmortal ni mata al empezar. Termination no entra en la cuenta: desde el segundo 60 son 15 a 17 notas por segundo y un jugador medio muere lleve lo que lleve.
- La carta azul también para lo que el rival quita en las canciones que lo restan por su cuenta (Suffering Siblings, Hell Tequilla, Termination, Vamp): se comprueba después de cada nota suya.

## Logros y estrellas

- Los 96 logros tienen quien los dé: castillo, danmaku sin golpes y sin bombas y mundo completo salen del nombre de cada mundo, y todos los que los piden tienen su castillo y su danmaku.
- Las 408 estrellas cuadran con las misiones, y las 86 misiones especiales tienen su código.
- Una mano perfecta (todas las notas, ninguna mala) recorre las canciones del mapa enteras para ver que ninguna estrella ni mecánica sea imposible.

- **Las que piden llevar algo**, comprobadas con ello puesto: calavera (Atrocity y Dismantle), moneda de oro (Golden Land), carta roja (Your Demise), azul o Rosary (Gospel). Los remixes, jugados desde el menú de antes de la canción.
- Sin comprobar, porque el probador no llega: Heatwave («3 golpes o menos» en la batalla final), Cat Patella (el 70 % de veneno), The Uprising (sin golpes al corazón) y lo que se hace con el ratón (la nariz de Freddy).

## Pasarse el juego entero

Ocho partidas distintas: cuatro desde cero (habilidad 0,3) y otras que empiezan en W4, W6, W9 y W10 (0,4 a 0,45). A las doce muertes seguidas se les da la canción por superada para que sigan. Aparte, uno con mano perfecta y el mapa ya hecho recoge las estrellas que faltan. W12, W3X y Lost World no los ha pisado ninguno de los que juegan regular: solo la mano perfecta.

| Mundo | Pasan | A la primera | No las pasa ninguno (su mejor precisión) |
|---|---|---|---|
| W1 | 8 de 8 | 6 | — |
| W2 | 8 de 8 | 5 | — |
| W3 | 8 de 9 | 6 | Mortal Dash (88 %) |
| W4 | 6 de 9 | 6 | Bite (95 %), Heatwave (91 %), Gospel (75 %) |
| W5 | 3 de 7 | 3 | Mario Sing and Game Rythm 9 (94 %), Fight or Flight (94 %), Cornered (93 %), Found You (90 %) |
| W6 | 6 de 6 | 3 | — |
| W7 | 6 de 8 | 3 | Endless US (94 %), Silly Billy (84 %) |
| W8 | 3 de 7 | 3 | Powerscaling (81 %), Pool-Parti (82 %), Barnacles (82 %), Rempalago (84 %) |
| W9 | 2 de 3 | 2 | Tetoris (86 %) |
| W10 | 7 de 7 | 2 | — |
| W11 | 6 de 7 | 5 | Bonetravaganza (74 %) |
| W13 | 1 de 3 | 1 | Lore (82 %), Hellbent (91 %) |
| W14 | 2 de 12 | 1 | Akage Reimagined (89 %), No Hero Remix (98 %), You Can't Run (85 %), Markov (86 %), Termination (67 %), Ballistic (88 %), Mesmerizer (86 %), Demise (81 %), Triple Trouble (88 %), Unbeatable (82 %) |
| W1X | 3 de 4 | 2 | The Uprising (89 %) |
| W2X | 2 de 3 | 1 | Cataclysm (84 %) |
| **En total** | **71 de 101** | **49** | |

**Lo que más importa: Bad Day.** Es el octavo nivel del juego y el único paso a W2: detrás están **136 de las 146 canciones**. El jugador desde cero murió doce veces, diez en el mismo punto (los cinco caparazones del 2:38), llegando con un 85 a 88 % de precisión.
Antes de Bad Day no hay tienda ni forma de tener un objeto que ayude, y el Skip Ticket se vende en W3, detrás.

**Lo que he cambiado:** Poems n' Thorns (`w1-3`) y World Is Mine (`w1-6`), los dos antes, dan un **1-Up** al ganarlas: uno por si se gasta en Ursed, que va justo delante y también cuesta (5, 8 y 14 muertes hasta pasarla), y otro para Bad Day. Son solo premios, no tocan las canciones, y si no hacen falta no se gastan. Medido con el mismo jugador, ya entrenado en la canción (84 a 87 % de precisión): sin él la pierde las 6 veces, con él
la pasa las 6. A quien la toca por primera vez le ayuda menos: 1 de 3. En tres partidas enteras desde cero, los tres murieron cuatro veces en Bad Day y a la quinta, con el 1-Up, pasaron; uno de ellos gastó el otro en Ursed. Se quitan borrando `"item": "one_up"` de esos dos nodos en `world1.json`.

**Las demás que atascan** tapan mucho menos y ya hay tienda antes: Powerscaling (24 canciones detrás), Rempalago (23), The Uprising (21), Tetoris (18), Bite (13), Heatwave, Endless US y Cataclysm (12), Gospel, Hellbent y Akage (11). El Skip Ticket (1.500 EXP, en W3) vale en todas menos en los castillos: Bite, Found You, Silly Billy, Rempalago,
Bonetravaganza, Hellbent, Cataclysm, Termination, Triple Trouble y Unbeatable. Pasado Bad Day, un jugador así ve 33 canciones por sus manos y 85 de las 146 con Skip Tickets. Son doce muertes seguidas de un jugador de prueba, no un límite: una persona sigue aprendiendo.

**EXP y precios:** no los he tocado. El de cero llega a W10 con 4.234 EXP después de gastar 1.452 (Energy Drink, Red Berry, el hueco de carta y un Super Mushroom): puede pagar dos Skip Tickets de 1.500. Las canciones dan unos 32.600 EXP la primera vez, y comprar uno de cada cosa cuesta 24.757.

## Raymond: solo fallos claros

Recorridas de principio a fin 18 escenas, pasando los textos solas: la primera sesión (presentación, PC, tienda, risa, apuesta, flechas, ganar, perder y el susto), las visitas, la caída de W12, la batalla superada, el código, la charla
final y los cuatro finales. Ninguna se queda parada y ningún texto se sale de su cuadro. No se ha tocado nada suyo: dibujos, frases y ritmo, para cuando él la revise.

## Los dibujos, más exigentes

Simulado con los siete dibujos y una mano que tiembla (el bot traza por encima de la línea y no sirve para esto). La nota de antes y la de ahora:

| Mano | Se va de la línea | Antes | Ahora |
|---|---|---|---|
| Con cuidado | 3 px | 100 % | 100 % |
| Normal | 6 px | 100 % | 95 a 98 % |
| Floja | 9 px | 95 a 98 % | 87 a 91 % |
| Muy floja | 13 px | 81 a 91 % | 65 a 79 % |

Con cuidado se sigue curando (más de 85 %) y solo se pierde vida (menos de 60 %) si se deja a medias. Falta su mano de verdad.

En **No Party** duele más: cada palabra quita según lo que le falte (la cuenta del mod), y al principio, con media barra, una a medias (52 % o menos) ya mata. A un jugador de prueba le pasó en el segundo 18, sin haber fallado casi ninguna nota.

## Para decidir (él)

**Vuelta a probar el 25/12 a mediodía, ya suavizadas.** Tocando perfecto, la vida no baja del 20 % en Gospel, No Hero Remix y Suffering Siblings (tampoco en su V3), ni del 28 % en Endless US; con la carta azul, Gospel no baja del 50 % y da su estrella. Un jugador bueno (0,65) pasó Gospel una de
dos veces y Mario Sing la única que la jugó, y llegó las dos veces al segundo 249 de los 259 de Endless US. Otro (0,75) llegó al minuto 3:05 de Suffering Siblings en su mejor intento y al segundo 81 de No Hero Remix, donde le mató una espada. El jugador flojo (0,5) no
pasa ninguna: siguen siendo canciones difíciles, pero ya no se pierden por un solo fallo tras un solo del rival.

- **Bad Day** (W1): entre los segundos 158 y 161 Mario patea cinco caparazones que no se pueden esquivar y quitan un 62 % de la vida (es del mod original). El jugador regular murió ahí diez de sus doce veces, con entre 77 % y 89 % de precisión. He puesto dos 1-Up de premio en W1 («Pasarse el juego entero»); si aun así le parece un muro, que los caparazones quiten la mitad.
- **Ursed** (W1): tres corazones y medio por fallo. El jugador regular murió catorce veces, con entre 86 % y 95 %.
- **Mortal Dash** (W3, «Fácil»): nada cura en 4:38 y a los 20 fallos se acaba. El jugador regular los gastó en 41 a 49 segundos, las cuatro veces, con un 73 a 81 %. Él la acabó con 4 fallos (94,9 %). Si quiere que un jugador regular la pase: que las notas largas curen un poco, o subirle la dificultad que pone el menú. **Decidido (él, 25/12): se queda como está, en 6.**
- **Last Course** (W7): cada lengua sin esquivar quita un 60 % de la vida. El jugador regular murió doce veces, varias con 93 a 100 % de precisión, por una sola lengua; fue antes de arreglar la cura de las largas (fallo 37), con la que tocando perfecto se acaba con un 88 % en vez de un 49 %. La lengua es del mod original; si aun así le parece mucho, que quite un 40 %.
- **Ego Renegade Boy** (W2X, dificultad 4): cada fallo quita 6 de ego y cada racha de 14 devuelve 5 (regla nuestra). El jugador que empieza en W6 murió con 19 a 29 fallos y entre 88 % y 92 %. Si le parece mucho: 4 por fallo y rachas de 10.
- **Bite** (W4, castillo): como nada cura (lo eligió así el 24/12), se acaba con 14 a 16 fallos en 4 minutos. El jugador medio murió doce veces con un 90 a 97 % de precisión y no pasó. Solo para que lo sepa: si lo quiere igual de tenso pero pasable, que cada fallo quite un poco menos.
- **Gospel** (W4): Sarvente deja la vida al 5 % antes de la primera nota del jugador (es del mod). El jugador medio murió doce veces, diez de ellas en los dos segundos siguientes con 2 a 4 fallos. Si lo quiere más justo, que Sarvente pare en el 20 %. Además, su estrella «Never drop below 30% health», tocando perfecto, es imposible. Solo sale con la **carta azul** o con el **Rosary** (que es justo el premio de ese nodo), y nada lo dice. O lo dice el menú de antes de la canción, o se cambia por otra (por ejemplo, menos de 15 fallos). **Hecho el 25/12 (él): Sarvente para en el 20 % y el menú previo dice qué hace falta para la estrella.**
- **Hito Mania** (W10, «Normal»): cada fallo gasta un 7 % de batería y cada 12 notas seguidas devuelven un 4 % (regla nuestra). El jugador regular la pierde siempre hacia el segundo 93, con 15 fallos y un 92 % de precisión. Si le parece mucho para una «Normal», que cada fallo gaste un 5 %.
- **Endless US** (W7, «Normal»): Majin baja la vida hasta el 10 % (regla nuestra) y justo después vienen tramos de 10 y 11 notas por segundo. El jugador regular murió doce veces, casi siempre entre 0:55 y 1:00, con un 86 a 91 %. Si le parece mucho, que Majin pare en el 25 %. **Hecho el 25/12 (él): Majin para en el 25 %.**
- **Mario Sing and Game Rythm 9** (W5): sin anillos un fallo mata, y las ocho primeras notas (0:10 a 0:12) llegan antes que el primer anillo. Cinco de las doce muertes del jugador medio fueron ahí, con un solo fallo cada una. Él la dejó como está el 22/12; si quiere suavizarlo, que se empiece con un anillo. **Hecho el 25/12 (él): se empieza con un anillo.**
- **Cornered** (W5, dificultad 4): de 2:10 a 2:15 hay de 7 a 10 notas por segundo después de un rato muy tranquilo. Siete de las doce muertes del jugador medio fueron en el 2:13, con 18 a 27 fallos. Para una canción de 4 es mucho: o un 5 o un 6 en el menú, o nada. **Decidido (él, 25/12): 5.**
- **SteamUnlocked** (W10): el jugador medio muere siempre en la batalla de esquivar (3:15). Como en Perseverance, ahí el probador a ratos se queda quieto: no vale como prueba. **Él, 25/12: su dificultad pasa a 6; la batalla no se ha tocado.**
- **Perseverance** (W10, «Normal»): cada golpe al alma (1:06 a 1:23) quita un 12,5 %, y nada más acabar vienen 9 notas por segundo con fallos dobles. Diez de sus doce muertes fueron ahí, en el 1:28, con 5 a 8 fallos. Aquí el probador es peor que una persona: a ratos deja el alma quieta. Probarla a mano antes de tocar nada.
- **Unbeatable** (W14, la última del juego): de 2:23 a 2:54 un solo fallo mata, con unas 10 notas por segundo (es del mod). Los dos jugadores que han llegado mueren siempre entre 2:30 y 2:31. Quien no sea bueno no verá el final. Si lo quiere más abierto: que en ese tramo se pueda fallar dos o tres veces. **Decidido el 25/12 (él): se queda como está.**
- **No Hero Remix** (W14): sin fallar ni una nota, la vida baja hasta el 3 % y acaba en un 17 %, así que al principio de cada solo suyo un fallo mata. Dos jugadores murieron doce veces cada uno, con un 95 a 98 % de precisión. Si lo quiere más llevadero, que el rival pare en el 20 %. **Hecho el 25/12 (él): el rival para en el 20 %.**
- **Suffering Siblings y su V3** (W13): aun con la cura arreglada (fallo 37), el rival baja la vida hasta el 2 % tocando perfecto y te tiene más de minuto y medio por debajo del 15 %. Es la cuenta del mod: nunca mata él, pero un fallo sí. Si le parece mucho, que el rival pare en un 20 % en vez de en un 2 %. **Hecho el 25/12 (él): el rival para en el 20 %.**
- **Abandoned** (W10), estrella «Keep the water below 80% of the screen»: tocando todo perfecto, el agua llega al 77 %. Se puede sacar, pero no admite perder una nota de agua.
