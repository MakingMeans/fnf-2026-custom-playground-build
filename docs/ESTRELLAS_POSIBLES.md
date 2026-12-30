# ¿Se pueden conseguir todas las estrellas? (30/12/2026)

Auditoría sin abrir el juego. Foto del mapa: 30/12, 14:20, con Abandoned (menos de 10 fallos) y Dictator (full combo) ya cambiadas. Si cambia una misión, su fila se queda vieja.

**432 estrellas. 363 probadas y 69 posibles por números.** No he encontrado ninguna imposible.

## De dónde sale el total

| Tipo | Estrellas | Probadas | Por números | Dudosas |
|---|---|---|---|---|
| Superar la canción | 143 | 141 | 2 | 0 |
| Superar el remix | 17 | 17 | 0 | 0 |
| Pulsar un interruptor | 8 | 8 | 0 | 0 |
| Menos de N fallos | 53 | 53 | 0 | 0 |
| Full combo | 11 | 11 | 0 | 0 |
| Bads, shits y fallos | 3 | 3 | 0 | 0 |
| Precisión | 29 | 0 | 29 | 0 |
| Combo | 16 | 16 | 0 | 0 |
| Esquivar o recibir pocos golpes | 30 | 24 | 6 | 0 |
| ESPACIO | 8 | 8 | 0 | 0 |
| Notas malas | 22 | 22 | 0 | 0 |
| Medidor | 13 | 12 | 1 | 0 |
| Marca propia de la canción | 10 | 8 | 2 | 0 |
| No bajar de X vida | 11 | 11 | 0 | 0 |
| Acabar con X vida | 8 | 8 | 0 | 0 |
| Medio corazón | 1 | 0 | 1 | 0 |
| Sin cartas ni objetos | 12 | 11 | 1 | 0 |
| Con una carta u objeto | 10 | 4 | 6 | 0 |
| Danmaku | 14 | 0 | 14 | 0 |
| Plataformas | 4 | 4 | 0 | 0 |
| Llave escondida | 4 | 0 | 4 | 0 |
| Largas soltadas | 1 | 0 | 1 | 0 |
| Teclas al aire | 1 | 0 | 1 | 0 |
| Secreto de la canción | 1 | 1 | 0 | 0 |
| Tras un 1-Up | 1 | 0 | 1 | 0 |
| Raymond | 1 | 1 | 0 | 0 |
| **Total** | **432** | **363** | **69** | **0** |

Por mundo: W1 27, W2 18, W3 25, W4 29, W5 24, W6 18, W7 24, W8 18, W9 30, W10 23, W11 19, W12 21, W13 35, W14 38, W1X 14, W2X 24, W3X 13, Lost World 17, Star Road 15. W0 no tiene. Cuadra con `python tools/map_page.py` (432).

- Las da `OverworldData.stars`: una por superar cada canción y una por misión; un interruptor da una.
- **Cada estrella se guarda por separado y para siempre** (`takeStars`). Dos misiones que no caben en la misma partida, como «con la roja» y «sin cartas» en Your Demise, se sacan en dos.
- Las misiones valen en la normal y en el remix.

## Qué quiere decir cada veredicto

- **Probada**: el bot o un tester cumplió el umbral en algo que el juego cuenta de verdad. El bot toca perfecto: prueba que se puede, no que sea fácil.
- **Posible por números**: el bot no lo mide, o sale mal por ir a 4x. Lo demuestran el código, el chart o una cuenta.
- **Dudosa**: falta una prueba en el juego.
- La precisión va siempre por números: al bot el juego no se la calcula. Pongo la que sale de sus notas; todo SICK es 100 %.

Ojo con los golpes al alma: en las canciones con alma el bot apunta los suyos aparte, así que su «0 golpes» no prueba nada y no lo uso.

## Dudosas

Ninguna. La última era la de **Choma** (W2X, 6 golpes al alma o menos): el bot, que en las almas solo esquiva a medias, recibe **6 en la canción entera** a velocidad normal (30/12/2026). Llega justo; una persona atenta, con margen.

### No son dudosas, pero conviene verlas una vez

- **Abandoned** (W10): desde las 14:02 Luigi quita vida al cantar. El robo para en el 20 % de la barra. Una pasada entera con el bot.
- **Power Hour** (W9): entera a velocidad normal. A 4x el bot se duerme a 1:04. Mirar que el contador no pase de 50.
- **Lore** (W13): las siete cuerdas a velocidad normal: 0:36, 1:11, 1:46, 2:02, 2:21, 2:47 y 3:14.
- **Bite** (W4): cinco clics en la nariz (cartel CELEBRATE), con ratón de verdad. Hay descansos a 0:55, 1:13, 1:32, 2:38, 3:07 y 3:35.
- **No Party** (W1): `-autodraw 85` puntúa las palabras. Lo que no dice es si da tiempo a calcar «stop» (1:17 a 1:32) mientras se tocan 56 notas; eso, a mano.
- **The Uprising** (0:54, 1:56, 2:15 y 4:14; pide 1 golpe o menos y desde hoy son cuatro almas), **Thermal Shock** (0:46 y 2:58), **Blackened** (1:25, 2:19 y 2:48) y **Cat Patella**: las mismas líneas `ALMA`, a velocidad normal.
- **Danmakus 1, 2, 7, 9 y 12**: el jugador de prueba, que no tira bombas, se lleva hoy 5, 5, 8, 5 y 7 golpes, y se aguantan 3 (4 en el 9). Falta una partida ganada con las 2 vidas de ahora en cada uno.

## Las que no alivia ninguna carta ni objeto

Quito las que no necesitan ayuda (interruptores, llaves, la nariz de Freddy y el medio corazón de Ursed).

| Estrella | Cuántas | Lo que más ayuda |
|---|---|---|
| Golpes al alma o de la batalla: SteamUnlocked, Thermal Shock, Blackened, The Uprising, Choma, Cataclysm, Cat Patella | 7 | Real Like: un golpe |
| Cuchillos de Sakuya: Lunadial, Flowering Night | 2 | Bloques rojos (3 cuchillos cada uno), Real Like (uno), Moon Dial. Eraser y Old Ring no valen |
| Static Notes: Too Slow | 1 | Moon Dial (ventana un 20 % más ancha) |
| Palabras: No Party | 1 | Real Like: una palabra |
| Preguntas: Mesmerizer | 1 | Real Like: una pregunta |
| Hojas de dibujo: Weathergirl | 1 | Nada |
| Solo de BF: Dad Battle | 1 | Moon Dial |
| Sin bombas: Hakurei II | 1 | Carta amarilla: menos golpes, menos falta hacen |
| Largas soltadas: Teto the 31st | 1 | Nada; la Cape Feather no cuenta para la misión |
| Teclas al aire: Crucify (Yuri Mix) | 1 | Nada |
| Esmeraldas: Chaos | 1 | Moon Dial |
| Sin cartas ni objetos: Miles de Likes, Akage Reimagined, Unbeatable, Space Girl, Your Demise, Found You, Bake no Hana, Midnight, Larping the Rooms, Fatality, Power Hour, Ghost Train | 12 | Solo los bloques «!» de la canción |
| Danmaku, los catorce castillos | 14 | Spell Bookmark: reintentar desde la jefa |
| Plataformas: The Uprising, Cataclysm, World of Chaos, Hakurei II | 4 | Nada; Cataclysm pide el Black Switch |
| Raymond: Broken Reality | 1 | Llegar con 200 estrellas |

- **La precisión sí tiene ayuda**: Pink Berry (+2 %), Dark Emerald (+5 % al llegar a 200 de combo) y Green Berry (15 bads o shits pasan a sick).
- **Fallos y full combo también**: Eraser borra 10 y Old Ring, hasta 3 a la vez.
- Canciones del mapa sin ninguna carta útil: Lo-Fight (y Erect), Parish, Ochame Kinou, No Party, High School Conflict, Your Reality y Happy Ending. Los objetos sí valen.

## Posibles, pero desproporcionadas

De más a menos. No propongo quitar ninguna.

| # | Estrella | Nodo | Los números | Lo que amortigua |
|---|---|---|---|---|
| 1 | **Flowering Night**: ni un cuchillo fallado | W2X, dificultad 10 | 413 cuchillos en 1.361 notas, a 6,6 por segundo y con picos de 12. Un solo fallo la pierde | 2 bloques rojos, y no antes de 1:19 |
| 2 | **Too Slow**: ni una Static fallada (desde el 30/12, **3 o menos**: él) | W2X, dificultad 5 | 143 Static en una canción de dificultad 4, con 11 notas por segundo durante 5 s | Nada |
| 3 | **Lunadial**: ni un cuchillo fallado | W12, dificultad 9 | 159 cuchillos en 975 notas, a 6,1 por segundo | 2 bloques rojos |
| 4 | **Epiphany**: full combo | W14, dificultad 9 | 874 notas sin un fallo y 248 notas de Markov que matan, a 113 ms de una buena la más pegada | Eraser, Old Ring |
| 5 | **Silly Billy**: full combo | W7, dificultad 7 | 1.027 notas: el full combo más largo del juego | Eraser, Old Ring |
| 6 | **Demise**: menos de 18 fallos | W14, dificultad 9 | 1.088 notas a 6,6 por segundo: hay que acertar el 98,4 % | Eraser, Old Ring |
| 7 | **Akage Reimagined**: menos de 18 fallos | W14, dificultad 7 | 546 notas a 7,2 por segundo, con un pico de 19: el 96,9 % | Eraser, Old Ring |
| 8 | **Scarlet**: ninguna Flandre | W2X, dificultad 8 | 552 notas malas entre 408 buenas | Carta roja, tres bloques rojos |
| 9 | **Happy Ending**: ni un dúo fallado | Star Road, dificultad 3 | 219 dúos en 336 notas, en una canción de dificultad 3 | Eraser, Old Ring |
| 10 | **Laughing Fit**: más del 95 % | W13, dificultad 5 | Las flechas tiemblan; 5,8 notas por segundo y picos de 14 | Pink Berry, Dark Emerald, carta morada |
| 11 | **The Uprising**: no bajar del 50 % de vida | W1X, dificultad 6 | Se empieza justo al 50 %: un fallo antes de curarse la pierde. El bot no baja del 51 % | Energy Drink (se empieza llena) |
| 12 | **Termination**: menos de 50 fallos | W14, dificultad 10 | 1.513 notas a 7,7 por segundo, con un pico de 30: el 96,8 % | Eraser, Old Ring |

El combo de 1.000 de Unbeatable no está: con el Note Block los fallos no lo rompen.

## Orden y cosas que chocan

- **Todo lo que piden las misiones se puede tener.** Simulado con el grafo del juego: se llega a los 151 niveles y a las 25 salidas secretas sin quedarse atrapado.
- Hay que **volver con la carta después** en Your Demise (roja), Machine Love (café), Retry Now (naranja) y en las plataformas de Cataclysm (Black Switch).
- Con la **carta morada** no se sacan las de acabar con X vida: hay que quitársela.
- La **Curse of the Injured** rompe las de no bajar de X vida. El menú lo avisa.
- Con el **Heart Locket** (4 teclas) no se pueden sacar las misiones de notas de ESPACIO: hay que quitárselo.
- En los cuchillos, **Eraser y Old Ring borran el fallo pero no salvan la estrella** (`SakuyaNotes.miss` cuenta antes de mirarlos).

## Todas, mundo por mundo

### W1 (27)

| Nodo | Canción | Estrella | Umbral | En qué me baso | Veredicto |
|---|---|---|---|---|---|
| w1-2 | Lo-Fight | Superarla | — | bot: entera, 0 fallos | probada |
| w1-2 | Lo-Fight | Superar el remix: Lo-Fight Erect | — | bot: entero, 0 fallos | probada |
| w1-1 | Parish | Superarla | — | bot: entera, 0 fallos | probada |
| w1-1 | Parish | Full combo | 0 | bot: 0 fallos en 194 notas | probada |
| palacio | — | Pulsar el interruptor: carta amarilla (W1) | — | tester 2, 26/12: llega a todos | probada |
| w1-3 | Poems n' Thorns | Superarla | — | bot: entera, 0 fallos | probada |
| w1-4 | Weathergirl | Superarla | — | bot: entera, 0 fallos | probada |
| w1-4 | Weathergirl | Más del 90 % de precisión | > 90 | bot: todo SICK, 100 % | posible por números |
| w1-4 | Weathergirl | Las dos hojas de dibujo, a 60 o más | ≥ 60 | personas simuladas: 93 de media, 79 una regular. El bot calca por encima de la línea: no vale | posible por números |
| w1-5 | Chocolate Milk | Superarla | — | bot: entera, 0 fallos | probada |
| w1-5 | Chocolate Milk | Superar el remix: Vanilla Milk | — | bot: entero, 0 fallos | probada |
| w1-5 | Chocolate Milk | Más del 95 % de precisión | > 95 | bot: todo SICK, 100 % | posible por números |
| w1-6 | Ochame Kinou | Superarla | — | bot: entera, 0 fallos | probada |
| castillo-final | No Party | Superarla | — | bot: entera, 0 fallos | probada |
| castillo-final | No Party | Ganar el danmaku (castillo 1) | — | el jugador de prueba, hoy, llega al final con 5 golpes y sin tirar una bomba. Se aguantan 3 y hay 5 bombas | posible por números |
| castillo-final | No Party | Todas las palabras, a 80 o más | ≤ 0 | nota = cobertura menos tinta fuera: calcar entera da 95 o más. 8,6 a 21,6 s por palabra, con más de 7 s sin notas en todas menos «stop» (56 notas en 15,6 s; 5,3 s libres) | posible por números |
| castillo-final | No Party | Menos de 15 fallos | < 15 | bot: 0 fallos | probada |
| w1-7 | Ursed | Superarla | — | bot: entera, 0 fallos | probada |
| w1-7 | Ursed | Acabar con medio corazón | 0,5 | se empieza con 3 y cada golpe quita medio: fallar 5 veces a propósito y parar ahí | posible por números |
| w1-8 | Bad Day | Superarla | — | bot: entera, 0 fallos | probada |
| w1-8 | Bad Day | Encontrar la llave escondida | — | sale a 1:02; un clic o el mando. Vista con -takekey | posible por números |
| w1-8 | Bad Day | Más del 80 % de precisión | > 80 | bot: todo SICK, 100 % | posible por números |
| w1-9 | High School Conflict | Superarla | — | bot: entera, 0 fallos | probada |
| w1-9 | High School Conflict | Bads, shits y fallos: 10 o menos | ≤ 10 | bot: 0 | probada |
| castillo-islote | Red Terror | Superarla | — | bot: entera, 0 fallos | probada |
| castillo-islote | Red Terror | Menos de 15 fallos | < 15 | bot: 0 fallos | probada |
| castillo-islote | Red Terror | Full combo | 0 | bot: 0 fallos en 565 notas | probada |

### W2 (18)

| Nodo | Canción | Estrella | Umbral | En qué me baso | Veredicto |
|---|---|---|---|---|---|
| w2-1 | Vamp | Superarla | — | bot: entera, 0 fallos | probada |
| w2-2 | Your Reality | Superarla | — | bot: entera, 0 fallos | probada |
| w2-2 | Your Reality | Más del 85 % de precisión | > 85 | bot: todo SICK, 100 % | posible por números |
| w2-3 | Promenade | Superarla | — | bot: entera, 0 fallos | probada |
| w2-3 | Promenade | Combo de 100 | ≥ 100 | bot: 221 | probada |
| castillo | Paracetamol | Superarla | — | bot: entera, 0 fallos | probada |
| castillo | Paracetamol | Menos de 25 fallos | < 25 | bot: 0 fallos | probada |
| w2-4 | Violent | Superarla | — | bot: entera, 0 fallos | probada |
| w2-4 | Violent | Fallar 3 de ESPACIO o menos | ≤ 3 | bot: 0 | probada |
| w2-5 | Vivacious | Superarla | — | bot: entera, 0 fallos | probada |
| w2-5 | Vivacious | Fallar 1 de ESPACIO o menos | ≤ 1 | bot: 0 | probada |
| w2-5 | Vivacious | Más del 90 % de precisión | > 90 | bot: todo SICK, 100 % | posible por números |
| palacio | — | Pulsar el interruptor: carta verde (W2) | — | tester 2, 26/12: llega a todos | probada |
| w2-6 | Godrays | Superarla | — | bot: entera, 0 fallos | probada |
| w2-6 | Godrays | Ni un fallo | < 1 | bot: 0 fallos | probada |
| castillo-final | Flintstone | Superarla | — | bot: entera, 0 fallos | probada |
| castillo-final | Flintstone | Ganar el danmaku (castillo 2) | — | el jugador de prueba, hoy, llega al final con 5 golpes y sin tirar una bomba. Se aguantan 3 y hay 5 bombas | posible por números |
| castillo-final | Flintstone | Menos de 30 fallos | < 30 | bot: 0 fallos | probada |

### W3 (25)

| Nodo | Canción | Estrella | Umbral | En qué me baso | Veredicto |
|---|---|---|---|---|---|
| w3-1 | Glitcher (Monika Mix) | Superarla | — | bot: entera, 0 fallos | probada |
| w3-1 | Glitcher (Monika Mix) | Superar el remix: Glitcher 2026 Ver. | — | bot: entero, 0 fallos | probada |
| w3-2 | Cutie Mew Mew Magic | Superarla | — | bot: entera, 0 fallos | probada |
| w3-2 | Cutie Mew Mew Magic | Menos de 35 fallos | < 35 | bot: 0 fallos | probada |
| w3-3 | Cat Patella | Superarla | — | bot: entera, 0 fallos | probada |
| w3-3 | Cat Patella | Menos de 10 fallos | < 10 | bot: 0 fallos | probada |
| w3-3 | Cat Patella | 2 golpes al alma o menos | ≤ 2 | alma roja en 2 huecos, con los mismos ataques que el tester pasa en otras canciones con 0 o 1 golpe por alma | posible por números |
| w3-3 | Cat Patella | Full combo | 0 | bot: 0 fallos en 340 notas | probada |
| w3-4 | Mortal Dash | Superarla | — | bot: entera, 0 fallos | probada |
| w3-4 | Mortal Dash | Acabar con más del 50 % de vida | > 50 | bot: 100 % | probada |
| w3-4 | Mortal Dash | Más del 85 % de precisión | > 85 | bot: todo SICK, 100 % | posible por números |
| w3-5 | Machine Love | Superarla | — | bot: entera, 0 fallos | probada |
| w3-5 | Machine Love | Más del 92 % de precisión | > 92 | bot: todo SICK, 100 % | posible por números |
| w3-5 | Machine Love | Ganar con la carta café | — | bot sin fallos; la café (W10) llega después: se vuelve | posible por números |
| w3-6 | Space Girl | Superarla | — | bot: entera, 0 fallos | probada |
| w3-6 | Space Girl | Menos de 13 fallos | < 13 | bot: 0 fallos | probada |
| w3-6 | Space Girl | Ganar sin cartas ni objetos | — | bot: entera sin nada puesto | probada |
| w3-7 | Butcher Vanity | Superarla | — | bot: entera, 0 fallos | probada |
| w3-7 | Butcher Vanity | Full combo | 0 | bot: 0 fallos en 615 notas | probada |
| w3-8 | Birdbrain | Superarla | — | bot: entera, 0 fallos | probada |
| w3-8 | Birdbrain | Menos de 8 fallos | < 8 | bot: 0 fallos | probada |
| w3-8 | Birdbrain | Ganar con la carta verde | — | bot sin fallos; la verde (W2) se tiene antes | posible por números |
| castillo-final | Avulsion | Superarla | — | bot: entera, 0 fallos | probada |
| castillo-final | Avulsion | Ganar el danmaku (castillo 3) | — | el jugador de prueba, hoy, llega al final con 1 golpe y sin tirar una bomba. Se aguantan 3 y hay 5 bombas | posible por números |
| castillo-final | Avulsion | Menos de 10 fallos | < 10 | bot: 0 fallos | probada |

### W4 (29)

| Nodo | Canción | Estrella | Umbral | En qué me baso | Veredicto |
|---|---|---|---|---|---|
| w4-1 | Atrocity | Superarla | — | bot: entera, 0 fallos | probada |
| w4-1 | Atrocity | Combo de 200 | ≥ 200 | bot: 441 | probada |
| w4-1 | Atrocity | 3 golpes o menos | ≤ 3 | bot: 0 | probada |
| w4-1 | Atrocity | Ganar con Skull | — | comprobada con ella puesta, 25/12 | probada |
| w4-2 | Teto the 31st | Superarla | — | bot: entera, 0 fallos | probada |
| w4-2 | Teto the 31st | Soltar 5 largas o menos | ≤ 5 | 408 notas a 4,3 por segundo; ninguna larga pisa a otra nota de su carril | posible por números |
| w4-3 | Execution Clap | Superarla | — | bot: entera, 0 fallos | probada |
| w4-3 | Execution Clap | Fallar 3 de ESPACIO o menos | ≤ 3 | bot: 0 | probada |
| w4-4 | Crucify (Yuri Mix) | Superarla | — | bot: entera, 0 fallos | probada |
| w4-4 | Crucify (Yuri Mix) | 10 teclas al aire o menos | ≤ 10 | depende solo de quien juega; ninguna mecánica obliga | posible por números |
| w4-4 | Crucify (Yuri Mix) | Menos de 15 fallos | < 15 | bot: 0 fallos | probada |
| w4-5 | Rot for Clout | Superarla | — | bot: entera, 0 fallos | probada |
| w4-5 | Rot for Clout | 10.000 seguidores | ≥ 10000 | bot: 15705 | probada |
| w4-5 | Rot for Clout | Ganar con la carta amarilla | — | bot sin fallos; la amarilla es de W1, de las primeras | posible por números |
| castillo | Bite | Superarla | — | bot: entera, 0 fallos | probada |
| castillo | Bite | No bajar del 30 % de vida | ≥ 30 | bot: 86 % | probada |
| castillo | Bite | Tocarle la nariz a Freddy 5 veces | ≥ 5 | la zona del clic cae justo en la nariz del cartel, vale en cualquier momento y hay ocho descansos de 7 a 12 s. El bot no usa el ratón | posible por números |
| w4-6 | Heatwave | Superarla | — | bot: entera, 0 fallos | probada |
| w4-6 | Heatwave | 3 golpes al alma o menos | ≤ 3 | tester del 26/12: 1 o 2 golpes en cinco de seis intentos; una vez, 3 | probada |
| w4-7 | Gospel | Superarla | — | bot: entera, 0 fallos | probada |
| w4-7 | Gospel | No bajar del 30 % de vida | ≥ 30 | sin nada, el bot baja al 20 %. Con la azul o el Rosary, comprobada el 25/12 (y el menú lo dice) | probada |
| castillo-final | Paranoia | Superarla | — | bot: entera, 0 fallos | probada |
| castillo-final | Paranoia | Ganar el danmaku (castillo 4) | — | el jugador de prueba, hoy, llega al final con 3 golpes y sin tirar una bomba. Se aguantan 3 y hay 5 bombas | posible por números |
| castillo-final | Paranoia | Más del 90 % de precisión | > 90 | bot: 99,7 % (lo que baja es por ir a 4x) | posible por números |
| castillo-final | Paranoia | 2 golpes o menos | ≤ 2 | bot: 0 | probada |
| w4-8 | Your Demise | Superarla | — | bot: entera, 0 fallos | probada |
| w4-8 | Your Demise | Ganar con la carta roja | — | comprobada con ella puesta, 25/12 | probada |
| w4-8 | Your Demise | Ganar sin cartas ni objetos | — | bot: entera sin nada puesto | probada |
| palacio | — | Pulsar el interruptor: carta roja (W4) | — | tester 2, 26/12: llega a todos | probada |

### W5 (24)

| Nodo | Canción | Estrella | Umbral | En qué me baso | Veredicto |
|---|---|---|---|---|---|
| w5-1 | Mario Sing and Game Rythm 9 | Superarla | — | bot: entera, 0 fallos | probada |
| w5-1 | Mario Sing and Game Rythm 9 | Acabar con 8 o más | ≥ 8 | bot: 19 | probada |
| w5-2 | Kyu-kurarin | Superarla | — | bot: entera, 0 fallos | probada |
| w5-2 | Kyu-kurarin | Superar el remix: Kyu-kurarin Sekai | — | bot: entero, 0 fallos | probada |
| w5-2 | Kyu-kurarin | Más del 92 % de precisión | > 92 | bot: todo SICK, 100 % | posible por números |
| w5-3 | Launch Sequence | Superarla | — | bot: entera, 0 fallos | probada |
| w5-3 | Launch Sequence | El medidor, 50 % o menos | ≤ 50 | bot: 0 | probada |
| w5-3 | Launch Sequence | Ganar con la carta amarilla | — | bot sin fallos; la amarilla es de W1, de las primeras | posible por números |
| w5-4 | Fight or Flight | Superarla | — | bot: entera, 0 fallos | probada |
| w5-4 | Fight or Flight | El medidor, 67 % o menos | ≤ 67 | bot: 31,9 | probada |
| palacio | — | Pulsar el interruptor: carta azul (W5) | — | tester 2, 26/12: llega a todos | probada |
| w5-5 | Split Dance | Superarla | — | bot: entera, 0 fallos | probada |
| w5-5 | Split Dance | Combo de 150 | ≥ 150 | bot: 667 | probada |
| w5-5 | Split Dance | Menos de 67 fallos | < 67 | bot: 0 fallos | probada |
| w5-6 | Cornered | Superarla | — | bot: entera, 0 fallos | probada |
| w5-6 | Cornered | No bajar del 30 % de vida | ≥ 30 | bot: 51 % | probada |
| w5-6 | Cornered | Menos de 15 fallos | < 15 | bot: 0 fallos | probada |
| castillo | Found You | Superarla | — | bot: entera, 0 fallos | probada |
| castillo | Found You | Ganar el danmaku (castillo 5) | — | el jugador de prueba, hoy, llega al final con 3 golpes y sin tirar una bomba. Se aguantan 3 y hay 5 bombas | posible por números |
| castillo | Found You | Acabar con más del 50 % de vida | > 50 | bot: 100 % | probada |
| castillo | Found You | Ganar sin cartas ni objetos | — | bot: entera sin nada puesto | probada |
| w5-7 | Prey | Superarla | — | bot: entera, 0 fallos | probada |
| w5-7 | Prey | Acabar con 20 o más | ≥ 20 | bot: 38 | probada |
| w5-7 | Prey | Menos de 25 fallos | < 25 | bot: 0 fallos | probada |

### W6 (18)

| Nodo | Canción | Estrella | Umbral | En qué me baso | Veredicto |
|---|---|---|---|---|---|
| w6-1 | Casanova | Superarla | — | bot: entera, 0 fallos | probada |
| w6-1 | Casanova | Bads, shits y fallos: 40 o menos | ≤ 40 | bot: 0 | probada |
| w6-2 | Bake no Hana | Superarla | — | bot: entera, 0 fallos | probada |
| w6-2 | Bake no Hana | Superar el remix: Bake no Hana Sekai | — | bot: entero, 0 fallos | probada |
| w6-2 | Bake no Hana | Ganar sin cartas ni objetos | — | bot: entera sin nada puesto | probada |
| w6-3 | Beathoven (Natsuki Mix) | Superarla | — | bot: entera, 0 fallos | probada |
| w6-3 | Beathoven (Natsuki Mix) | No tocar ninguna mala | ≤ 0 | bot: 0 | probada |
| w6-3 | Beathoven (Natsuki Mix) | Full combo | 0 | bot: 0 fallos en 290 notas | probada |
| w6-4 | Bad Apple | Superarla | — | bot: entera, 0 fallos | probada |
| w6-4 | Bad Apple | Superar el remix: Bad Apple Sekai | — | bot: entero, 0 fallos | probada |
| w6-4 | Bad Apple | Combo de 350 | ≥ 350 | bot: 780 | probada |
| w6-5 | Worship | Superarla | — | bot: entera, 0 fallos | probada |
| w6-5 | Worship | No bajar del 30 % de vida | ≥ 30 | bot: 41 % | probada |
| w6-5 | Worship | Full combo | 0 | bot: 0 fallos en 295 notas | probada |
| castillo | Mondaylovania | Superarla | — | bot: entera, 0 fallos | probada |
| castillo | Mondaylovania | Ganar el danmaku (castillo 6) | — | el jugador de prueba, hoy, llega al final con 3 golpes y sin tirar una bomba. Se aguantan 3 y hay 5 bombas | posible por números |
| castillo | Mondaylovania | No tocar ninguna mala | ≤ 0 | bot: 0. La más pegada, 181 ms | probada |
| castillo | Mondaylovania | Menos de 18 fallos | < 18 | bot: 0 fallos | probada |

### W7 (24)

| Nodo | Canción | Estrella | Umbral | En qué me baso | Veredicto |
|---|---|---|---|---|---|
| w7-1 | Last Course | Superarla | — | bot: entera, 0 fallos | probada |
| w7-1 | Last Course | Ningún ataque | ≤ 0 | bot: 0 | probada |
| w7-1 | Last Course | Menos de 10 fallos | < 10 | bot: 0 fallos | probada |
| w7-2 | Dismantle | Superarla | — | bot: entera, 0 fallos | probada |
| w7-2 | Dismantle | Ganar con Skull | — | comprobada con ella puesta, 25/12 | probada |
| w7-3 | I'm Talking to You | Superarla | — | bot: entera, 0 fallos | probada |
| w7-3 | I'm Talking to You | No bajar del 30 % de vida | ≥ 30 | bot: 51 % | probada |
| w7-4 | Endless US | Superarla | — | bot: entera, 0 fallos | probada |
| w7-4 | Endless US | Superar el remix: Endless JP | — | bot: entero, 0 fallos | probada |
| w7-4 | Endless US | Más del 90 % de precisión | > 90 | bot: todo SICK, 100 % | posible por números |
| w7-5 | Rolling Girl | Superarla | — | bot: entera, 0 fallos | probada |
| w7-5 | Rolling Girl | No bajar del 30 % de vida | ≥ 30 | bot: 51 % | probada |
| w7-6 | Chaos | Superarla | — | bot: entera, 0 fallos | probada |
| w7-6 | Chaos | Las 7 esmeraldas | 7 | bot: las coge | probada |
| w7-6 | Chaos | Menos de 10 fallos | < 10 | bot: 0 fallos | probada |
| w7-6 | Chaos | Más del 90 % de precisión | > 90 | bot: todo SICK, 100 % | posible por números |
| w7-7 | Midnight | Superarla | — | bot: entera, 0 fallos | probada |
| w7-7 | Midnight | Combo de 200 | ≥ 200 | bot: 614 | probada |
| w7-7 | Midnight | Ganar sin cartas ni objetos | — | bot: entera sin nada puesto | probada |
| castillo | Silly Billy | Superarla | — | bot: entera, 0 fallos | probada |
| castillo | Silly Billy | Ganar el danmaku (castillo 7) | — | el jugador de prueba, hoy, llega al final con 8 golpes y sin tirar una bomba. Se aguantan 3 y hay 5 bombas | posible por números |
| castillo | Silly Billy | Menos de 10 fallos | < 10 | bot: 0 fallos | probada |
| castillo | Silly Billy | Full combo | 0 | bot: 0 fallos en 1027 notas | probada |
| castillo | Silly Billy | Encontrar la llave escondida | — | en la base de la columna; un clic o el mando. Vista con -takekey | posible por números |

### W8 (18)

| Nodo | Canción | Estrella | Umbral | En qué me baso | Veredicto |
|---|---|---|---|---|---|
| w8-1 | Barnacles | Superarla | — | bot: entera, 0 fallos | probada |
| w8-1 | Barnacles | Menos de 20 fallos | < 20 | bot: 0 fallos | probada |
| w8-1 | Barnacles | Acabar con más del 50 % de vida | > 50 | bot: 100 % | probada |
| w8-1 | Barnacles | Esconderse siempre | ≤ 0 | bot: 0 | probada |
| palacio | — | Pulsar el interruptor: carta naranja (W8) | — | tester 2, 26/12: llega a todos | probada |
| w8-2 | Larping the Rooms | Superarla | — | bot: entera, 0 fallos | probada |
| w8-2 | Larping the Rooms | No tocar ninguna mala | ≤ 0 | bot: 0 | probada |
| w8-2 | Larping the Rooms | Ganar sin cartas ni objetos | — | bot: entera sin nada puesto | probada |
| w8-3 | Powerscaling | Superarla | — | bot: entera, 0 fallos | probada |
| w8-3 | Powerscaling | Ganar con Skull | — | bot sin fallos; el Skull cuesta 200 EXP en la tienda de W3 | posible por números |
| castillo-final | Rempalago | Superarla | — | bot: entera, 0 fallos | probada |
| castillo-final | Rempalago | Ganar el danmaku (castillo 8) | — | el jugador de prueba, hoy, llega al final con 2 golpes y sin tirar una bomba. Se aguantan 3 y hay 5 bombas | posible por números |
| castillo-final | Rempalago | Romper los seis candados | ≤ 0 | 30/12, entera pulsando como una persona: los seis candados rotos a tiempo. El bot a 4x falla 5 | probada |
| castillo-final | Rempalago | Más del 85 % de precisión | > 85 | bot: 99,1 % (lo que baja es por ir a 4x) | posible por números |
| w8-4 | Pop-a-Corn | Superarla | — | bot: entera, 0 fallos | probada |
| w8-4 | Pop-a-Corn | Menos de 15 fallos | < 15 | bot: 0 fallos | probada |
| w8-5 | Static | Superarla | — | bot: entera, 0 fallos | probada |
| w8-5 | Static | No tocar ninguna mala | ≤ 0 | bot: 0 | probada |

### W9 (30)

| Nodo | Canción | Estrella | Umbral | En qué me baso | Veredicto |
|---|---|---|---|---|---|
| w9-1 | Looping the Rooms | Superarla | — | bot: entera, 0 fallos | probada |
| w9-1 | Looping the Rooms | Tocar 5 malas o menos | ≤ 5 | bot: 0 | probada |
| w9-1 | Looping the Rooms | No tocar ninguna mala | ≤ 0 | bot: 0 | probada |
| w9-2 | Sorry Missclick | Superarla | — | bot: entera, 0 fallos | probada |
| w9-2 | Sorry Missclick | Combo de 150 | ≥ 150 | bot: 514 | probada |
| w9-2 | Sorry Missclick | Encontrar la llave escondida | — | de 2:52 a 3:00; un clic o el mando. Vista con -takekey | posible por números |
| palacio | — | Pulsar el interruptor: carta morada (W9) | — | tester 2, 26/12: llega a todos | probada |
| w9-3 | Tetoris | Superarla | — | bot: entera, 0 fallos | probada |
| w9-3 | Tetoris | El montón, 6 filas o menos | ≤ 6 | bot: 0 | probada |
| w9-3 | Tetoris | Acabar con el tablero vacío | ≥ 1 | bot: 1 | probada |
| castillo | Fatality | Superarla | — | bot: entera, 0 fallos | probada |
| castillo | Fatality | Más del 92 % de precisión | > 92 | bot: todo SICK, 100 % | posible por números |
| castillo | Fatality | Ganar sin cartas ni objetos | — | bot: entera sin nada puesto | probada |
| w9-4 | Zavodila | Superarla | — | bot: entera, 0 fallos | probada |
| w9-4 | Zavodila | No bajar del 40 % de vida | ≥ 40 | bot: 47 % | probada |
| w9-4 | Zavodila | Ganar después de que te salve un 1-Up | — | el 1-Up cuesta 500 EXP en las cuatro tiendas; Ruv quita vida, dejarse caer es fácil | posible por números |
| w9-5 | Fantasy Girl 01 | Superarla | — | bot: entera, 0 fallos | probada |
| w9-5 | Fantasy Girl 01 | Fallar 3 de ESPACIO o menos | ≤ 3 | bot: 0 | probada |
| w9-5 | Fantasy Girl 01 | No fallar ninguna de ESPACIO | ≤ 0 | bot: 0 | probada |
| w9-6 | Konton Boogie | Superarla | — | bot: entera, 0 fallos | probada |
| w9-6 | Konton Boogie | Superar el remix: Konton Boogie Sekai | — | bot: entero, 0 fallos | probada |
| w9-6 | Konton Boogie | No tocar ninguna mala | ≤ 0 | bot: 0 | probada |
| w9-6 | Konton Boogie | Combo de 200 | ≥ 200 | bot: 481 | probada |
| w9-7 | Power Hour | Superarla | — | el bot se duerme a 4x (pulsa 6/s reales y el sueño sube 4 veces más deprisa). A velocidad normal sube 11 a 15 por segundo y cada ESPACIO baja 6,5: bastan 3 por segundo | posible por números |
| w9-7 | Power Hour | El medidor, 50 % o menos | ≤ 50 | de 4 a 50 tarda 4,2 s sin tocar nada; reaccionando en 1 s y con 3 pulsaciones por segundo no pasa de 20. A 4x el bot se duerme | posible por números |
| w9-7 | Power Hour | Ganar sin cartas ni objetos | — | igual que superarla | posible por números |
| castillo-final | Terminated | Superarla | — | bot: entera, 0 fallos | probada |
| castillo-final | Terminated | Ganar el danmaku (castillo 9) | — | el jugador de prueba, hoy, llega al final con 5 golpes y sin tirar una bomba. Se aguantan 4 y hay 5 bombas | posible por números |
| castillo-final | Terminated | Menos de 25 fallos | < 25 | bot: 0 fallos | probada |
| castillo-final | Terminated | Más del 94 % de precisión | > 94 | bot: todo SICK, 100 % | posible por números |

### W10 (23)

| Nodo | Canción | Estrella | Umbral | En qué me baso | Veredicto |
|---|---|---|---|---|---|
| w10-1 | Golden Land | Superarla | — | bot: entera, 0 fallos | probada |
| w10-1 | Golden Land | Menos de 10 fallos | < 10 | bot: 0 fallos | probada |
| w10-1 | Golden Land | Ganar con Gold Coin | — | comprobada con ella puesta, 25/12 | probada |
| w10-2 | Perseverance | Superarla | — | bot: entera, 0 fallos | probada |
| w10-2 | Perseverance | Esquivar el Blaster | ≤ 0 | bot: 0 | probada |
| w10-2 | Perseverance | Más del 85 % de precisión | > 85 | bot: 99,8 % (lo que baja es por ir a 4x) | posible por números |
| castillo | Miles de Likes | Superarla | — | bot: entera, 0 fallos | probada |
| castillo | Miles de Likes | Menos de 27 fallos | < 27 | bot: 0 fallos | probada |
| castillo | Miles de Likes | Ganar sin cartas ni objetos | — | bot: entera sin nada puesto | probada |
| w10-3 | Hito Mania | Superarla | — | bot: entera, 0 fallos | probada |
| w10-3 | Hito Mania | El medidor, 70 % o menos | ≤ 70 | bot: 0 | probada |
| w10-3 | Hito Mania | Combo de 240 | ≥ 240 | bot: 359 | probada |
| w10-4 | Abandoned | Superarla | — | bot: entera, 0 fallos, pero antes de que Luigi quitara vida (cambio de hoy, 14:02). Ese robo para en el 20 % de la barra: solo no mata | posible por números |
| w10-4 | Abandoned | El medidor, 80 % o menos | ≤ 80 | bot: 48,9 (antes del cambio de hoy, que no toca el agua) | probada |
| w10-4 | Abandoned | Menos de 10 fallos | < 10 | bot: 0 fallos (antes del cambio de hoy) | probada |
| w10-5 | Dictator | Superarla | — | bot: entera, 0 fallos | probada |
| w10-5 | Dictator | Full combo | 0 | bot: 0 fallos en 542 notas | probada |
| w10-5 | Dictator | Combo de 270 | ≥ 270 | bot: 542 | probada |
| castillo-final | SteamUnlocked | Superarla | — | bot: entera, 0 fallos | probada |
| castillo-final | SteamUnlocked | Ganar el danmaku (castillo 10) | — | el jugador de prueba, hoy, llega al final con 3 golpes y sin tirar una bomba. Se aguantan 3 y hay 5 bombas | posible por números |
| castillo-final | SteamUnlocked | 3 golpes o menos | ≤ 3 | bot: 1 | probada |
| castillo-final | SteamUnlocked | Menos de 20 fallos | < 20 | bot: 0 fallos | probada |
| palacio | — | Pulsar el interruptor: carta café (W10) | — | tester 2, 26/12: llega a todos | probada |

### W11 (19)

| Nodo | Canción | Estrella | Umbral | En qué me baso | Veredicto |
|---|---|---|---|---|---|
| w11-1 | Parasite | Superarla | — | bot: entera, 0 fallos | probada |
| w11-1 | Parasite | Acabar con más del 60 % de vida | > 60 | bot: 100 % | probada |
| w11-2 | Baumkuchen End Credits | Superarla | — | bot: entera, 0 fallos | probada |
| w11-2 | Baumkuchen End Credits | Menos de 25 fallos | < 25 | bot: 0 fallos | probada |
| w11-2 | Baumkuchen End Credits | Combo de 250 | ≥ 250 | bot: 587 | probada |
| w11-3 | Kinemorto | Superarla | — | bot: entera, 0 fallos | probada |
| w11-3 | Kinemorto | Más del 82 % de precisión | > 82 | bot: 96,3 % (lo que baja es por ir a 4x) | posible por números |
| w11-3 | Kinemorto | Menos de 25 fallos | < 25 | bot: 0 fallos | probada |
| castillo | It's Complicated (Sayori Mix) | Superarla | — | bot: entera, 0 fallos | probada |
| castillo | It's Complicated (Sayori Mix) | Menos de 3 fallos | < 3 | bot: 0 fallos | probada |
| w11-4 | Perfect Math | Superarla | — | bot: entera, 0 fallos | probada |
| w11-4 | Perfect Math | No tocar ninguna mala | ≤ 0 | bot: 0. La más pegada, 171 ms | probada |
| w11-4 | Perfect Math | Bads, shits y fallos: 9 o menos | ≤ 9 | bot: 0 | probada |
| w11-5 | Young Girl A | Superarla | — | bot: entera, 0 fallos | probada |
| w11-5 | Young Girl A | No tocar ninguna mala | ≤ 0 | bot: 0 | probada |
| castillo-final | Bonetravaganza | Superarla | — | bot: entera, 0 fallos | probada |
| castillo-final | Bonetravaganza | Ganar el danmaku (castillo 11) | — | el jugador de prueba, hoy, llega al final con 3 golpes y sin tirar una bomba. Se aguantan 3 y hay 5 bombas | posible por números |
| castillo-final | Bonetravaganza | Menos de 45 fallos | < 45 | bot: 0 fallos | probada |
| castillo-final | Bonetravaganza | Más del 85 % de precisión | > 85 | bot: 99,8 % (lo que baja es por ir a 4x) | posible por números |

### W12 (21)

| Nodo | Canción | Estrella | Umbral | En qué me baso | Veredicto |
|---|---|---|---|---|---|
| w12-1 | Override | Superarla | — | bot: entera, 0 fallos | probada |
| w12-1 | Override | Superar el remix: Override Sekai | — | bot: entero, 0 fallos | probada |
| w12-1 | Override | No tocar ninguna mala | ≤ 0 | bot: 0 | probada |
| w12-1 | Override | Más del 93 % de precisión | > 93 | bot: todo SICK, 100 % | posible por números |
| w12-2 | Monitoring | Superarla | — | bot: entera, 0 fallos | probada |
| w12-2 | Monitoring | Superar el remix: Monitoring Best Friend Remix | — | bot: entero, 0 fallos | probada |
| w12-2 | Monitoring | Contestar a todas las miradas | ≤ 0 | bot: 0 | probada |
| w12-2 | Monitoring | Más del 91 % de precisión | > 91 | bot: todo SICK, 100 % | posible por números |
| w12-3 | Ultra Field | Superarla | — | bot: entera, 0 fallos | probada |
| w12-3 | Ultra Field | No tocar ninguna mala | ≤ 0 | bot: 0. La más pegada, 207 ms | probada |
| w12-3 | Ultra Field | Menos de 17 fallos | < 17 | bot: 0 fallos | probada |
| castillo | Trick or Trouble | Superarla | — | bot: entera, 0 fallos | probada |
| castillo | Trick or Trouble | Ganar el danmaku (castillo 12) | — | el jugador de prueba, hoy, llega al final con 7 golpes y sin tirar una bomba. Se aguantan 3 y hay 5 bombas | posible por números |
| castillo | Trick or Trouble | Los diez semáforos | ≤ 0 | bot: 0 | probada |
| castillo | Trick or Trouble | Tocar 3 malas o menos | ≤ 3 | bot: 0. La más pegada, 101 ms | probada |
| w12-4 | Lunadial | Superarla | — | bot: entera, 0 fallos | probada |
| w12-4 | Lunadial | No fallar ningún cuchillo | ≤ 0 | bot: 0 | probada |
| w12-4 | Lunadial | Más del 88 % de precisión | > 88 | bot: todo SICK, 100 % | posible por números |
| w12-5 | Godspeed | Superarla | — | bot: entera, 0 fallos | probada |
| w12-5 | Godspeed | Acabar con más del 50 % de vida | > 50 | bot: 94 % | probada |
| w12-5 | Godspeed | Menos de 20 fallos | < 20 | bot: 0 fallos | probada |

### W13 (35)

| Nodo | Canción | Estrella | Umbral | En qué me baso | Veredicto |
|---|---|---|---|---|---|
| w13-1 | YARARARA | Superarla | — | bot: entera, 0 fallos | probada |
| w13-1 | YARARARA | No bajar del 30 % de vida | ≥ 30 | bot: 51 % | probada |
| w13-1 | YARARARA | Más del 93 % de precisión | > 93 | bot: todo SICK, 100 % | posible por números |
| w13-2 | Lore | Superarla | — | bot: entera, 0 fallos | probada |
| w13-2 | Lore | Dar cuerda siempre a tiempo | ≤ 0 | 7 cuerdas; 7 pulsaciones en 2,6 s y ni una nota encima. El bot falla las 7 porque va a 4x | posible por números |
| w13-2 | Lore | Combo de 400 | ≥ 400 | bot: 832 | probada |
| w13-3 | Medicine | Superarla | — | bot: entera, 0 fallos | probada |
| w13-3 | Medicine | No tocar ninguna mala | ≤ 0 | bot: 0 | probada |
| w13-3 | Medicine | Más del 93 % de precisión | > 93 | bot: todo SICK, 100 % | posible por números |
| w13-4 | Laughing Fit | Superarla | — | bot: entera, 0 fallos | probada |
| w13-4 | Laughing Fit | Más del 95 % de precisión | > 95 | bot: todo SICK, 100 % | posible por números |
| w13-5 | Thermal Shock | Superarla | — | bot: entera, 0 fallos | probada |
| w13-5 | Thermal Shock | El medidor, 70 % o menos | ≤ 70 | bot: 33,1 | probada |
| w13-5 | Thermal Shock | 2 golpes al alma o menos | ≤ 2 | 2 almas; el tester del 26/12 pasa cada alma con 0 o 1 golpe | posible por números |
| w13-5 | Thermal Shock | Encontrar la llave escondida | — | cuelga de 2:14 a 2:55; un clic o el mando. Vista con -takekey | posible por números |
| castillo | Suffering Siblings | Superarla | — | bot: entera, 0 fallos | probada |
| castillo | Suffering Siblings | Superar el remix: Suffering Siblings V3 | — | bot: entero, 0 fallos | probada |
| castillo | Suffering Siblings | Menos de 30 fallos | < 30 | bot: 0 fallos | probada |
| w13-6 | Blackened | Superarla | — | bot: entera, 0 fallos | probada |
| w13-6 | Blackened | No fallar ninguna de ESPACIO | ≤ 0 | bot: 0 | probada |
| w13-6 | Blackened | 2 golpes al alma o menos | ≤ 2 | 3 almas; el tester del 26/12 pasa cada alma con 0 o 1 golpe | posible por números |
| w13-7 | Shotgun Shell | Superarla | — | bot: entera, 0 fallos | probada |
| w13-7 | Shotgun Shell | Ningún ataque | ≤ 0 | bot: 0 | probada |
| w13-7 | Shotgun Shell | Full combo | 0 | bot: 0 fallos en 321 notas | probada |
| castillo-final | Let There Be Light | Superarla | — | bot: entera, 0 fallos | probada |
| castillo-final | Let There Be Light | Ganar el danmaku (castillo 13) | — | el jugador de prueba, hoy, llega al final con 4 golpes y sin tirar una bomba. Se aguantan 4 y hay 5 bombas | posible por números |
| castillo-final | Let There Be Light | 5 golpes o menos | ≤ 5 | bot: 0 | probada |
| castillo-final | Let There Be Light | Ningún ataque | ≤ 0 | bot: 0 | probada |
| castillo-isla | Fate | Superarla | — | bot: entera, 0 fallos | probada |
| castillo-isla | Fate | Esquivar todos los tajos | ≤ 0 | bot: 0 | probada |
| castillo-isla | Fate | Menos de 11 fallos | < 11 | bot: 0 fallos | probada |
| castillo-bowser | Broken Reality | Superarla | — | bot: entera, 0 fallos | probada |
| castillo-bowser | Broken Reality | 2 golpes o menos | ≤ 2 | bot: 0 | probada |
| castillo-bowser | Broken Reality | Menos de 33 fallos | < 33 | bot: 0 fallos | probada |
| castillo-bowser | Broken Reality | Sobrevivir a Raymond | 200 estrellas | tester del 26/12, con 201. Sin pasar de aquí se pueden juntar 398 | probada |

### W14 (38)

| Nodo | Canción | Estrella | Umbral | En qué me baso | Veredicto |
|---|---|---|---|---|---|
| w14-1 | Akage Reimagined | Superarla | — | bot: entera, 0 fallos | probada |
| w14-1 | Akage Reimagined | Menos de 18 fallos | < 18 | bot: 0 fallos | probada |
| w14-1 | Akage Reimagined | Ganar sin cartas ni objetos | — | bot: entera sin nada puesto | probada |
| w14-2 | No Hero Remix | Superarla | — | bot: entera, 0 fallos | probada |
| w14-2 | No Hero Remix | No tocar ninguna mala | ≤ 0 | bot: 0. La más pegada, 200 ms | probada |
| w14-2 | No Hero Remix | Menos de 25 fallos | < 25 | bot: 0 fallos | probada |
| w14-3 | Toxic Gossip Train | Superarla | — | bot: entera, 0 fallos | probada |
| w14-3 | Toxic Gossip Train | El medidor, 67 % o menos | ≤ 67 | bot: 18,2 | probada |
| w14-3 | Toxic Gossip Train | Combo de 250 | ≥ 250 | bot: 752 | probada |
| w14-4 | You Can't Run | Superarla | — | bot, 30/12: entera, 0 fallos | probada |
| w14-4 | You Can't Run | No tocar ninguna Phantom | 0 | bot, 30/12: 0. 142 Phantom, la más cercana a 214 ms de una buena | probada |
| w14-4 | You Can't Run | Menos de 11 fallos | < 11 | bot, 30/12: 0 fallos, combo 516 | probada |
| w14-5 | Markov | Superarla | — | bot: entera, 0 fallos | probada |
| w14-5 | Markov | No tocar ninguna mala | ≤ 0 | bot: 0 | probada |
| w14-5 | Markov | Menos de 15 fallos | < 15 | bot: 0 fallos | probada |
| castillo | Termination | Superarla | — | bot: entera, 0 fallos | probada |
| castillo | Termination | 1 sierra o menos | ≤ 1 | bot: 0 | probada |
| castillo | Termination | Menos de 50 fallos | < 50 | bot: 0 fallos | probada |
| w14-6 | Ballistic | Superarla | — | bot: entera, 0 fallos | probada |
| w14-6 | Ballistic | Ningún ataque | ≤ 0 | bot: 0 | probada |
| w14-6 | Ballistic | Más del 82 % de precisión | > 82 | bot: todo SICK, 100 % | posible por números |
| w14-7 | Mesmerizer | Superarla | — | bot: entera, 0 fallos | probada |
| w14-7 | Mesmerizer | Acertar las dos preguntas | ≤ 0 | bot: 0 | probada |
| w14-7 | Mesmerizer | Combo de 250 | ≥ 250 | bot: 848 | probada |
| w14-8 | Epiphany | Superarla | — | bot: entera, 0 fallos | probada |
| w14-8 | Epiphany | Superar el remix: Epiphany (Lyrics) | — | bot: entero, 0 fallos | probada |
| w14-8 | Epiphany | Full combo | 0 | bot: 0 fallos en 874 notas | probada |
| w14-8 | Epiphany | No bajar del 25 % de vida | ≥ 25 | bot: 48 % | probada |
| w14-9 | Demise | Superarla | — | bot: entera, 0 fallos | probada |
| w14-9 | Demise | Menos de 18 fallos | < 18 | bot: 0 fallos | probada |
| w14-9 | Demise | Más del 90 % de precisión | > 90 | bot: 99,4 % (lo que baja es por ir a 4x) | posible por números |
| castillo-14 | Triple Trouble | Superarla | — | bot: entera, 0 fallos | probada |
| castillo-14 | Triple Trouble | Ganar el danmaku (castillo 14) | — | medido el 30/12 junto a los castillos 5 a 14: 3,7 golpes de media. Se aguantan 3 y hay 5 bombas | posible por números |
| castillo-14 | Triple Trouble | Acabar con 30 anillos | ≥ 30 | bot: 92 | probada |
| castillo-14 | Triple Trouble | Menos de 50 fallos | < 50 | bot: 0 fallos | probada |
| castillo-final | Unbeatable | Superarla | — | bot: entera, 0 fallos | probada |
| castillo-final | Unbeatable | Combo de 1000 | ≥ 1000 | bot: 2480 | probada |
| castillo-final | Unbeatable | Ganar sin cartas ni objetos | — | bot: entera sin nada puesto | probada |

### W1X (14)

| Nodo | Canción | Estrella | Umbral | En qué me baso | Veredicto |
|---|---|---|---|---|---|
| x1-1 | Su Vecindad | Superarla | — | bot: entera, 0 fallos | probada |
| x1-1 | Su Vecindad | Acabar con más del 75 % de vida | > 75 | bot: 100 % | probada |
| x1-1 | Su Vecindad | Menos de 13 fallos | < 13 | bot: 0 fallos | probada |
| x1-2 | Overhead | Superarla | — | bot: entera, 0 fallos | probada |
| x1-2 | Overhead | Superar el remix: Overhead Erect | — | bot: entero, 0 fallos | probada |
| x1-2 | Overhead | Ningún ataque | ≤ 0 | bot: 0 | probada |
| x1-2 | Overhead | Menos de 5 fallos | < 5 | bot: 0 fallos | probada |
| x1-3 | Retry Now | Superarla | — | bot: entera, 0 fallos | probada |
| x1-3 | Retry Now | Full combo | 0 | bot: 0 fallos en 396 notas | probada |
| x1-3 | Retry Now | Ganar con la carta naranja | — | bot sin fallos; la naranja (W8) llega después: se vuelve | posible por números |
| x1-4 | The Uprising | Superarla | — | bot: entera, 0 fallos | probada |
| x1-4 | The Uprising | Pasar el nivel de plataformas | — | solución jugada con la física del juego, 29/12 | probada |
| x1-4 | The Uprising | No bajar del 50 % de vida | ≥ 50 | bot: 51 % | probada |
| x1-4 | The Uprising | 1 golpe al alma o menos | ≤ 1 | desde hoy son 4 almas (antes 2). El tester del 26/12 pasó las dos sin golpes; ahora van un 15 % más lentas y, por cálculo, siempre hay salida | posible por números |

### W2X (24)

| Nodo | Canción | Estrella | Umbral | En qué me baso | Veredicto |
|---|---|---|---|---|---|
| x2-1 | Ego Renegade Boy | Superarla | — | bot: entera, 0 fallos | probada |
| x2-1 | Ego Renegade Boy | El medidor, 50 % o menos | ≤ 50 | bot: 0 | probada |
| x2-1 | Ego Renegade Boy | Más del 92 % de precisión | > 92 | bot: todo SICK, 100 % | posible por números |
| x2-2 | Flowering Night | Superarla | — | bot: entera, 0 fallos | probada |
| x2-2 | Flowering Night | No fallar ningún cuchillo | ≤ 0 | bot: 0 | probada |
| x2-2 | Flowering Night | Menos de 60 fallos | < 60 | bot: 0 fallos | probada |
| x2-3 | Scarlet | Superarla | — | bot: entera, 0 fallos | probada |
| x2-3 | Scarlet | No tocar ninguna mala | ≤ 0 | bot: 0. 552 Flandre; la más pegada deja 125 ms | probada |
| x2-3 | Scarlet | Menos de 25 fallos | < 25 | bot: 0 fallos | probada |
| x2-4 | Choma | Superarla | — | bot: entera, 0 fallos | probada |
| x2-4 | Choma | No tocar ninguna mala | ≤ 0 | bot: 0. La más pegada, 192 ms | probada |
| x2-4 | Choma | 6 golpes al alma o menos | ≤ 6 | bot, a velocidad normal: 6 en las 16 almas (`SoulPhase.botTotal`) | probada |
| x2-5 | Too Slow | Superarla | — | bot: entera, 0 fallos | probada |
| x2-5 | Too Slow | Fallar 3 Static Notes o menos | ≤ 3 | bot: 0 | probada |
| x2-5 | Too Slow | Menos de 20 fallos | < 20 | bot: 0 fallos | probada |
| x2-6 | Ievan Polkka | Superarla | — | bot: entera, 0 fallos | probada |
| x2-6 | Ievan Polkka | Superar el remix: Ievan Polkka BF Mix | — | bot: entero, 0 fallos | probada |
| x2-6 | Ievan Polkka | No fallar ninguna de ESPACIO | ≤ 0 | bot: 0 | probada |
| x2-6 | Ievan Polkka | Menos de 25 fallos | < 25 | bot: 0 fallos | probada |
| castillo | Cataclysm | Superarla | — | bot: entera, 0 fallos | probada |
| castillo | Cataclysm | Pasar el nivel de plataformas | — | solución jugada con la física del juego, 30/12, con el Black Switch | probada |
| castillo | Cataclysm | Más del 85 % de precisión | > 85 | bot: 99,7 % (lo que baja es por ir a 4x) | posible por números |
| castillo | Cataclysm | No bajar del 20 % de vida | ≥ 20 | bot: 50 % | probada |
| castillo | Cataclysm | 3 golpes al alma o menos | ≤ 3 | el bot, en su registro de alma: 0 golpes en las rojas y 0 o 1 en las azules | probada |

### W3X (13)

| Nodo | Canción | Estrella | Umbral | En qué me baso | Veredicto |
|---|---|---|---|---|---|
| x3-1 | So Sorry | Superarla | — | bot: entera, 0 fallos | probada |
| x3-1 | So Sorry | Acabar con 8 o más | ≥ 8 | bot: 12 | probada |
| x3-1 | So Sorry | No tocar ninguna mala | ≤ 0 | bot: 0 | probada |
| x3-2 | Mew 4 Mew | Superarla | — | bot: entera, 0 fallos | probada |
| x3-2 | Mew 4 Mew | Superar el remix: Mew 4 Mew (Meaner Mix) | — | bot: entero, 0 fallos | probada |
| x3-2 | Mew 4 Mew | Menos de 25 fallos | < 25 | bot: 0 fallos | probada |
| castillo | World of Chaos | Superarla | — | bot: entera, 0 fallos | probada |
| castillo | World of Chaos | Pasar el nivel de plataformas | — | solución jugada con la física del juego, 29/12 | probada |
| castillo | World of Chaos | Menos de 6 fallos | < 6 | bot: 0 fallos | probada |
| castillo | World of Chaos | No tocar ninguna mala | ≤ 0 | bot: 0 | probada |
| x3-3 | Future Sound | Superarla | — | bot: entera, 0 fallos | probada |
| x3-3 | Future Sound | No fallar ninguna de ESPACIO | ≤ 0 | bot: 0 | probada |
| x3-3 | Future Sound | Combo de 300 | ≥ 300 | bot: 625 | probada |

### Lost World (17)

| Nodo | Canción | Estrella | Umbral | En qué me baso | Veredicto |
|---|---|---|---|---|---|
| wl-1 | Ghost Train | Superarla | — | bot: entera, 0 fallos | probada |
| wl-1 | Ghost Train | Menos de 40 fallos | < 40 | bot: 0 fallos | probada |
| wl-1 | Ghost Train | Ganar sin cartas ni objetos | — | bot: entera sin nada puesto | probada |
| wl-2 | OEEA | Superarla | — | bot: entera, 0 fallos | probada |
| wl-2 | OEEA | Más del 75 % de precisión | > 75 | bot: todo SICK, 100 % | posible por números |
| wl-3 | Night of Nights | Superarla | — | bot: entera, 0 fallos | probada |
| wl-3 | Night of Nights | Superar el remix: Night of Nights (Classic) | — | bot: entero, 0 fallos | probada |
| wl-3 | Night of Nights | Tocar 3 malas o menos | ≤ 3 | bot: 0. La más pegada, 167 ms | probada |
| wl-4 | Rabbit Hole | Superarla | — | bot: entera, 0 fallos | probada |
| wl-4 | Rabbit Hole | Superar el remix: Rabbit Hole Metal | — | bot: entero, 0 fallos | probada |
| wl-4 | Rabbit Hole | Tocar 3 malas o menos | ≤ 3 | bot: 0 | probada |
| wl-4 | Rabbit Hole | Menos de 60 fallos | < 60 | bot: 0 fallos | probada |
| castillo | Hakurei II | Superarla | — | bot: entera, 0 fallos | probada |
| castillo | Hakurei II | Pasar el nivel de plataformas | — | solución jugada con la física del juego, 29/12 | probada |
| castillo | Hakurei II | Acabar con 4 estrellas de vida | ≥ 4 | bot: 5 | probada |
| castillo | Hakurei II | Sin bombas | ≤ 0 | bot: 0 | probada |
| palacio | — | Pulsar el interruptor: carta negra (Lost World) | — | tester 2, 26/12: llega a todos | probada |

### Star Road (15)

| Nodo | Canción | Estrella | Umbral | En qué me baso | Veredicto |
|---|---|---|---|---|---|
| ws-1 | Yourself | Superarla | — | bot: entera, 0 fallos | probada |
| ws-1 | Yourself | Ni una grieta | ≤ 0 | bot: 0 | probada |
| ws-1 | Yourself | Combo de 150 | ≥ 150 | bot: 536 | probada |
| ws-2 | Dad Battle | Superarla | — | bot: entera, 0 fallos | probada |
| ws-2 | Dad Battle | Acabar con más del 50 % de vida | > 50 | bot: 100 % | probada |
| ws-2 | Dad Battle | 12 de las 15 notas del solo | ≥ 12 | bot: 15 | probada |
| ws-3 | Happy Ending | Superarla | — | bot: entera, 0 fallos | probada |
| ws-3 | Happy Ending | Ni un dúo fallado | ≤ 0 | bot: 0 | probada |
| ws-3 | Happy Ending | Más del 95 % de precisión | > 95 | bot: todo SICK, 100 % | posible por números |
| ws-4 | Winter Horrorland | Superarla | — | bot: entera, 0 fallos | probada |
| ws-4 | Winter Horrorland | Ningún ESPACIO fallado | ≤ 0 | bot: 0 | probada |
| ws-4 | Winter Horrorland | Menos de 10 fallos | < 10 | bot: 0 fallos | probada |
| ws-5 | Hellbent | Superarla | — | bot: entera, 0 fallos | probada |
| ws-5 | Hellbent | Acabar con más del 50 % de vida | > 50 | bot: 100 % | probada |
| ws-5 | Hellbent | Menos de 17 fallos | < 17 | bot: 0 fallos | probada |
