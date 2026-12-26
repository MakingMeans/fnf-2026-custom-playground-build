# Plan: Buggy, el incendio, las plataformas y los finales secretos (25/12/2026)

> Estado: en marcha. Lo suyo, entre comillas o marcado (él); lo que no lo lleva lo decidí yo.

## 1. Arreglos

- Al cerrar el juego se cierra también `OfferingBox.exe` (él). Con ese programa abierto, el juego va en ventana (él).
- Caída del puente de W12: suena la caída de DELTARUNE (`snd_closet_fall`, de su copia de Steam) y BF **no se hace pequeño**: cae recto, por debajo de los dibujos del mapa (él).
- El dibujo de Raymond en la caída salía cortado por abajo: más grande o más abajo (él).
- Menú principal: opción de salir; ESC ya no repite la intro. Al salir pregunta si está seguro y Raymond, sin dibujo, dice que lo estará esperando (él).

## 2. W12: Buggy y Star Gamble (él)

1. La charla de la caída no acaba con Raymond dejándolo ir. Confiesa cuánto se resiste y que está en su camino. El star power es la única ventaja del jugador contra ella; nadie puede quitárselo... salvo una IA pequeña que hizo ella solo para eso.
2. Se apaga la pantalla. Solo su texto: le dice a su mascota **Buggy** que acabe rápido y chupe hasta la última gota.
3. **Star Gamble** (`power-star-archives`). Sin nodo. Las cartas no sirven. El contador empieza en el star power del jugador y se ve desde el principio; Buggy roba más que en el mod, y hay mecánicas de flechas (modchart).
4. Se pierde con la vida **o** las estrellas a cero (él, checklist).
5. **Perder**: final malo secreto. Pierde todo el star power y Raymond le roba el alma. Después se vuelve al nodo de Godspeed, antes de cruzar el puente, con todo como estaba.
6. **Ganar**: un error de Windows dentro de la ventana del juego dice que va a recargar unas cosas, y así vuelve el menú principal y se acaba el evento como antes. Se recupera todo el star power **menos el de los Star Shards**, «robados por errores del exe».

En partida: `raymondFall` 0 sin pasar, 1 cayendo, 3 en la canción, 2 hecha.

## 3. W13: el incendio (él)

Sustituye al evento de la ventana. Raymond le dice que va muy bien, pero que se está hartando de que llegue tan lejos, y empieza un incendio **permanente**. Antes: volcán dormido, lava fría y hogueras apagadas (lámina A). Después: el W13 de siempre (lámina B). Maqueta: `.claude/star-gamble/maquetas/01_w13.png`.

## 4. Final secreto: maldito en Broken Reality (él)

Llegar a Broken Reality con una maldición: Raymond toma su alma sin dejarle cantar. Lámina y créditos la primera vez; se vuelve al mapa **con la maldición** y, mientras no se la quite, lo repite en corto (él, checklist).

## 5. Plataformas (él)

- Entrar en un interruptor o en uno de los **cuatro castillos con key item** (The Uprising, Cataclysm, World of Chaos y Hakurei II) lleva a un nivel corto de plataformas. Al pulsar el botón se ven activarse los bloques y sale la carta. En los castillos, la puerta deja jugar la canción, y no vuelve a salir una vez pasado.
- Solo hay precipicios; morir lleva al principio. Se puede salir cuando se quiera.
- Los bloques «!» de los interruptores ya pulsados son sólidos y lo hacen más fácil. **Cataclysm es imposible sin el negro.**
- Teclas propias en Opciones.
- Aspecto: elegido sobre maquetas (abajo). La música de cada nivel, en `docs/specs/platforming.md`.

## 6. Otros

- Star Gamble queda en Freeplay, cerrada («? ? ?») hasta jugarla contra Buggy, como You Are.

### Aspecto de las plataformas (él, 25/12)

- Terreno: sus tilesets de SMW (`art/platform_source/`, `tools/build_platform_tiles.py`), cada nivel con el de su mundo (`.claude/star-gamble/maquetas/04_plataformas_smw.png`, «vamos por buen camino»).
- Fondos: con más libertad, de sus láminas de fondos de SMW, uno por nivel. Las dos llegaron reducidas por el chat: pedidos los originales.
- Los niveles, **largos**: el recorrido de la maqueta era solo para comparar aspectos.

## Hakurei II: Raymond al final (él, 25/12)

En la plataforma del castillo de Hakurei II (Lost World), la parte final es un camino largo entre BF y la puerta en el que no se puede morir. Salen barras
negras arriba y abajo y llega Raymond andando, dibujada al estilo de Super Mario World: habla de que el jugador se ha vuelto una molestia, de que ha hecho de
todo para que no llegara hasta ahí y aun así sigue en pie. Luego se va andando por donde vino y salta al vacío.

- Su dibujo sale de la Reimu SMW de Hartflip0218 (`art/platform_source/smw_reimu_marisa.png`), recoloreada. **La hoja pide crédito**: en `CREDITS.md` y en los créditos largos.
- Las puertas, de `art/platform_source/smw_castle_fortress.png` (Barack Obama).

Y de W13 dormido: los leños, apagados del todo, sin naranja.

## Seis cosas mas (el, 25/12, a mitad del trabajo)

1. **Musica en los niveles de plataformas**: la elige el en un HTML, como siempre.
2. **La nota de la tecla del medio** (las palmadas de varias canciones): ver si se cambia por los anillos de Triple Trouble, **sin** el efecto de anillo.
3. **Los `.bat` de la raiz**: limpiar. Los que de verdad necesita: partida limpia, partida al 100 %, ver eventos y dialogos. Lo demas util, centralizarlo.
4. **Las pantallas de los finales**: ver como cambiarlas (la presentacion o el diseno); nombra Undertale y Drunken Goddess Reflux. Maquetas primero.
   **Elegida por el (25/12): la de Undertale**, con una paleta de pocos colores y dibujos sencillos o siluetas. Un dibujo por frase, el rotulo debajo del ultimo. Maquetas `06_finales_dibujos.png` y
   `07_finales_pantalla.png` (`.claude/star-gamble/maquetas/finales_dibujos.py`); el, despues: le gusta el enfoque, faltaba
   retocar los disenos para que fueran coherentes entre si y que salieran las otras seis almas. **Hecho** (18 vinetas, `docs/specs/raymond.md`, «Cómo se ven los finales»). Pidio tambien un encargo para redibujarlas con otra IA: primero GPT y, al final, Gemini, sin ningun dibujo mio como base (`.claude/finales-gemini/`).
5. **Los trajes de Reimu y Marisa en las tiendas**, con el pixel art que hicimos nosotros, aunque en el combate sean los recolores de los de Touhou.
6. **Al terminar todo esto**: ajustar con el los dialogos de todos los personajes, mientras yo hago pruebas de calidad y busco errores de fondo, **sin que le salga ninguna ventana en la cara**.

**Musica de los niveles, elegida por el (25/12):** W1 Sunny Milk (camino), W2 Koishi (camino), W4 fabrica kappa, W5 Basement (Power Star), W8 Suika, W9 Doremy, W10 bosque de la magia, Lost World parallax (Sonic.exe), The Uprising avulsion (Dustin; es tambien la de morir en Avulsion), Cataclysm persecucion segunda parte, World of Chaos hollow (Sonic.exe), Hakurei II petal_drift. Puesta con `tools/story_music.py`.
