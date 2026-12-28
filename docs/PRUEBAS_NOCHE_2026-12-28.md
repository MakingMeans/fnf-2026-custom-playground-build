# Auditoría de pruebas del 28/12/2026

La que pidió él al acostarse: «En búsqueda de bugs, de flujos, de diferentes formas de pasarse el juego y demás». Se hace **después** de la release, sobre la compilación
de pruebas y sin tocar su partida. Los jugadores de prueba (`backend/BetaTester`) juegan con teclas, como una persona; cómo se lanzan, en `.claude/noche3/LEEME.md` (local).

**Hecha** (28/12, de 7:10 a 10:15). No ha salido ningún fallo del juego que obligue a otra release: los que aparecieron eran de los jugadores de prueba. (La release de las 11:16 es por lo que contestó él esa mañana, no por fallos.) Las tres rutas completas llegan a Unbeatable; la última acabó a las 11:40.

## Formas de pasarse el juego

| Ruta | Cómo juega | Hasta dónde llegó | Resultado |
|---|---|---|---|
| Por el Star Road | Con carta y maldición, sin fallar | **Hasta Unbeatable**, de principio a fin: 98 niveles, 256 estrellas, 42 logros. Star Road entero, la montaña a W13, Broken Reality, Lost World, interruptor negro, Cataclysm y W14 | Sin atascos y con dos muertes en total (batalla de Raymond) |
| Normal, sin cartas | Sin fallar, por el camino corriente (W1, W6, W7, W11, W12, W2X y W13) | **Hasta Unbeatable**: 97 niveles, 255 estrellas, 41 logros. Llegó a Raymond (W13) con 111 estrellas; como le faltaban para las 200, volvió a por más por el Star Road y siguió. El final (Lost World, interruptor negro, Cataclysm y W14), ya con la versión de las 11:16 | Sin atascos y sin morir en el tramo final |
| Haciendo cosas raras | Pausas, reintentar, salir a mitad, objetos y ofrendas a voleo, partida cerrada y vuelta a abrir | **Hasta Unbeatable**: 96 niveles, 255 estrellas, 40 logros. Vio el primer final malo (Broken Reality con 112 estrellas) y siguió | Sin atascos |

## Fallos encontrados y arreglados

- **El jugador de prueba se quedaba quieto entre Fate y Gotta Go**: el cuadro de Raymond espera ACCEPT, y él no lo pulsaba. No era del juego.
- **«No le queda nada que hacer» con dos maldiciones encima**: había fallado el quiz de Tetoling (contesta al azar) y no lo repetía. No era del juego: el quiz se repite las veces que se quiera, y también vale ofrecer un objeto.
- **The Uprising se cerraba al jugador de prueba**: su copia llevaba la lista de archivos del día anterior, sin los trajes de MariSAD. No era del juego; en la release se comprueba que la lista los lleva.

## Comprobado, y está bien

- **El Star Road entero**, con todas sus estrellas: «no romper el espejo» en Yourself, el dúo de Happy Ending, las dos seguidas de Fate y Gotta Go con la charla en medio, y el secreto del quinto nodo, que abre la montaña a W13.
- La carrera de MariSAD en The Uprising.
- **9 danmakus de castillo** (W1, W2, W3, W4, W5, W6, W7, W11, W12) y la primera batalla de Raymond, sin quedarse atascado.
- **Rezar**: Gaster quita la suya por 400 EXP; Tetoling, antes, pide su quiz.
- **Con una maldición, Raymond no canta** en Broken Reality, y con 202 estrellas el jugador del Star Road se quedó esperando ahí. No es un callejón: con la bolsa llena, ofrecer un 1-Up le quitó The Beggar a la primera.
- **Ningún orden deja el mapa sin salida**: 300 partidas simuladas en orden al azar acaban todas con los 151 niveles (`python tools/world_graph.py`). A W14 se llega por Broken Reality, el Lost World, el interruptor negro y Cataclysm.
- **Memoria**: entre canciones vuelve siempre a unos 650 MB, con más de un cuarto de hora seguido. El pico, 1,5 GB, en el castillo de W11.

- **Fate - Gotta Go, a trompicones**: con una partida cerrada justo en el cuadro de Raymond, un jugador torpe murió 13 veces en Fate y 3 en Gotta Go. Al morir en la segunda se repite solo la segunda, y al ganar cuentan los fallos de las dos.
- **74 combinaciones de canción, carta, objeto y maldición** (26 canciones enteras y 48 tramos: verde, morada, azul con Eraser, marrón con Pocket Watch, Return by Death con Injured, Blind con Wicked, Hasty con Sick), sin un cierre ni un aviso. El jugador era de nivel medio: acaba las de dificultad 4 a 6 y se queda por el camino en las de 8 a 10, como toca.
- **El espejo de Yourself** solo está los primeros 52 segundos: los fallos de después no lo agrietan, así que su estrella no depende de ellos.
- **Las canciones comparadas con sus mods** (Indie Cross, Pibby, Akage, Unbeatable y Friday Night Dustin'), con sus game over: la lista, en su Word.

- **Sus siete niveles de plataformas**, tal como los dejó (ni un byte cambiado): pasados enteros por el comprobador y en el juego de verdad, sin una caída. W1 en 22 s, W2 en 27, W4 en 36, W5 en 42, W8 en 31, W9 en 32 y W10 en 59. En W10, lo más exigente es el segundo círculo: solo se ha encontrado llegar con la carrera llena, cargándola antes en la loma, y tras morir en su primer punto de control hay que cargarla otra vez.

- **Los tirones no estropean las plataformas**: con doce parones seguidos en W4, BF va por el mismo sitio, paso a paso, que sin ninguno.
- **Un jugador de prueba se saltó W5 y Hakurei II** diciendo que no se podían pasar. No era de los niveles: en W5 llevaba una solución vieja, de antes de su último cambio; en Hakurei II, la escena de Raymond frena a BF y la solución grabada se quedaba a tres pasos de la primera puerta, donde empieza la carrera (ahora esos pasos los anda). La carrera, jugada en el juego, se gana sin caer.
- **Hakurei II entero, conociendo allí a MariSAD**: el nivel, la escena de Raymond, la puerta que se va volando, lo que comenta Raymond de verse en ese sitio, el traje, la carrera ganada y la vuelta al mapa, de una sola vez y sin caer.
- **World of Chaos**: hasta el pisotón de Raymond y la caída del puente, en el juego; lo de abajo, con el comprobador, desde sus siete puntos de control.
- **Los tres niveles de prueba viejos** (`plataformas.bat`, 17 a 19, no están en el mapa): los de las trampas y el fuego se pasan. El del puente, con el puente ya roto; rompiéndolo Raymond en ese momento, el buscador se quedó sin tiempo antes de encontrar por dónde.
- **Menús del mapa a deshora**: el mapa (M) y el inventario (I) en el mismo instante, «atrás» tres veces seguidas, abrir y cerrar el menú de la canción al momento, M dentro de él y aceptar mientras BF camina. Nada se queda abierto ni a medias.

## Para decidir (él)

- **Fight or Flight**: aun sin fallar ni una nota se acaba con un 5 % de vida (con la cura de antes, un 15 %). El miedo solo no mata, pero queda muy justo. **Decidido (28/12): la cura ×1,4 se queda.**
- **Por el camino corriente se llega a Raymond con unas 110 estrellas de las 200**, aun sin fallar: lo normal será ver antes el primer final malo. Es como él lo quiso; queda dicho.

## Explicado, y se queda como está

- **Tirones sueltos en Perseverance (2:33 a 2:35) y en Fate (hacia 1:02 o 1:07)**: es la limpieza de memoria del motor (hxcpp), que para el juego mientras la hace; ahora el jugador de prueba las cuenta. En Perseverance hay diez en 18 segundos, la mayor de 93 ms;
  en Fate, una de 0,4 s en un hueco de diez segundos sin notas. Medido en la compilación de pruebas, que lleva el motor sin optimizar; en la release (con `-O2`) tiene que ser menos, pero ahí no se ha medido.
