# Plan de trabajo: programar el nuevo W1

> Estado: **hecho** (19/12/2026, con su visto bueno). Lo que se decidió por el camino: `DECISIONES_W1.md`. Lo que falta por probar a
> mano: `history/BACKLOG.md`. Qué es cada cosa y sus reglas: `PLAN_W1.md`. Aquí, en qué orden se hace, cómo se
> comprueba y qué está decidido. Se trabaja sin él delante: ninguna fase espera una respuesta suya.

## Decidido antes de empezar

| Tema | Decisión del usuario (19/12/2026) |
|---|---|
| Jefa del castillo 1 | Daiyousei, con el nivel de las maquetas |
| Tarnished Oil | +35 % de vida por nota |
| Precios | Comprar: 1-Up 450, skins 750. Vender: 1-Up 75, Sunky's Cereal 540, Tarnished Oil 390 |
| Tienda de Gaster | Entera ya: skins, 1-Up y vender objetos |
| Su partida | Se empieza de cero, con un `.bat` para guardar la actual y cargarla cuando quiera |
| Los 8 jefes viejos | Fuera del juego. EXTRAS lleva los niveles nuevos, empezando por Castle 1 |
| Canciones de W1 en Freeplay | Se abren al llegar a su nodo; los remixes, al superar la normal |
| Perder en el danmaku | Hay que ganarlo: no se puede saltar |
| Decisiones imprevistas | Las tomo yo, sigo, y quedan todas en `docs/DECISIONES_W1.md`, muy claras |

## Fases

| # | Fase | Qué queda hecho | Cómo se comprueba |
|---|---|---|---|
| 0 | Partida | `partida-guardar.bat <nombre>`, `partida-cargar.bat <nombre>` y `partida-nueva.bat` (esta guarda antes una copia sola) | Sobre una carpeta de prueba, nunca sobre la suya |
| 1 | Reglas | Estrellas, misiones, premio y remix de cada nodo en el JSON del mundo; misses guardados; EXP con multiplicador y por canción; objetos en la partida | `-check-worlds`, `world_graph.py` y casos con la partida en memoria |
| 2 | Mapa de W1 | Las 13 canciones, los nodos con su color, camino secreto, estrellas junto al título, aviso de estrella y de objeto, y BF donde se quedó | Capturas con copias `zz_` contra las maquetas 01 a 03 |
| 3 | Menú previo | Datos, misiones, premio, NORMAL/REMIX con arriba y abajo, BACK, huecos de objetos y cartas | Capturas contra las maquetas 04 a 11 y 16 |
| 4 | Objetos | Inventario con ITEMS y CARDS, usar, tirar, tres en uso, y los efectos en la barra normal y en las seis canciones con vida propia | Capturas contra 12 a 15; partidas con el bot y muertes forzadas con cada objeto |
| 5 | Danmaku | Elección, Reimu y Marisa, enemigos, Daiyousei, diálogos, bombas, fondo, música y sonidos; fuera los jefes viejos; EXTRAS | El nivel entero con el bot y cada una; capturas contra 20 a 33 |
| 6 | Tienda | Una skin por tienda, 1-Up y vender, con sus frases | Capturas contra la 24; comprar y vender en memoria |
| 7 | Freeplay y editor | Apertura por nodo y por remix; dificultades nuevas de W1; misiones, premio y remix en el editor de mundos | Captura del Freeplay; guardar una copia `zz_` desde el editor y compararla |
| 8 | Repaso | Las 13 canciones enteras con el bot desde el mapa, memoria, build debug y release | `run_songtest.ps1`, menos de 1,5 GB, y su partida sin tocar |
| 9 | Cierre | Specs, CHANGELOG, DECISIONS, BACKLOG, créditos de Nyux, `DECISIONES_W1.md` y el mensaje de commit | Lista corta de lo que tiene que probar a mano |

Cada fase acaba compilando. Si una se atasca, se apunta, se deja el juego funcionando y se pasa a la siguiente.

## Lo que doy por hecho

1. El danmaku sale **solo en el castillo de Let There Be Light**, no en el de Red Terror, y solo la primera vez. No da estrella.
2. Los objetos y las cartas no actúan en el danmaku. Desde la pausa se puede volver al mapa.
3. El láser de Marisa, a 0,4 de daño en lugar de 0,25.
4. Una skin por tienda: Reimu azul en W3, Marisa morada en W5, Marisa verde en W6 y Reimu verde en W8.
5. En W1 cada nodo lleva el nombre de su canción.
6. Los demás mundos siguen con sus canciones de prueba: tienen el menú previo y una estrella por nodo, sin premio.
7. Al ganar un objeto, el mapa lo dice en un cuadro de Undertale. Sin sitio en el inventario, espera en su nodo.
8. Las estrellas ganadas no se pierden al repetir mal una canción.
9. En las seis canciones con vida propia, los objetos hacen lo de la tabla de `PLAN_W1.md`.
10. La música del nivel es Lunate Elf de principio a fin.

## Límites mientras trabajo solo

- No toco su partida, no simulo teclado ni ratón, y el juego va siempre en silencio.
- No hago commit ni subo nada. No descargo nada: `touhou-tales` y Touhou 6 ya están en su disco, y solo se leen.
- `world1.json` se cambia a mano, nodo a nodo, sin regenerarlo. No toco el mapa de los demás mundos.
- No ejecuto `partida-nueva.bat`: eso es suyo.
