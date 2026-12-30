# Los avisos de las mecánicas

> Estado: programado entero (el sistema, la página y 95 avisos, que explican 141 fichas), pendiente de la prueba del usuario · Última revisión: 30/12/2026

Al entrar en una canción con mecánicas, un cuadro las explica antes de la cuenta atrás: su dibujo, qué hay que hacer y qué pasa si no. **Siempre o solo la primera vez, según OPTIONS; de fábrica, siempre** (él, 30/12/2026, por la noche; antes, una sola vez por partida).
Después se vuelve a leer en la página *Mechanics* de `OfferingBox.exe`, junto con los tutoriales del mapa y las piezas de las plataformas. Maqueta aprobada: `docs/maquetas_avisos.png`.

## Archivos

| Archivo | Papel |
|---|---|
| `source/backend/MechanicsGuide.hx` | Qué mecánicas lleva una canción, cuáles faltan por explicar, lo visto y los datos de la página |
| `source/substates/MechanicsNotice.hx` | El cuadro |
| `source/states/PlayState.hx` | `startCountdown` pregunta (`notices`) y `openNotices` lo abre con la canción quieta |
| `assets/shared/data/mechanics.json` | Los avisos: qué fichas junta cada uno, su filtro, su color y qué ayuda |
| `assets/shared/data/game_lines.json` | `mech_<id>` (nombre, etiqueta y frase), `mechanics_notice` (el título) y `mechanics_page` (la página). **Textos de ejemplo**: se cambian en `dialogos.bat`, «Mecánicas: el aviso de cada una» |
| `assets/shared/images/mechanics/` | Los dibujos, de `python tools/build_mechanics_icons.py` (con `--hoja <png>`, todos juntos) |
| `art/raymond/shop.html` | La página (`#mechanics`); entra por `{{MECHANICS}}` como la guía de objetos (`offering-box.md`) |
| `tools/check_mechanics.py` | Comprueba que todo cuadre; con `--faltan`, las fichas que aún no tienen aviso y en qué canciones |

## Datos

Cada aviso de `mechanics.json`:

| Campo | Qué es |
|---|---|
| `id` | El de su texto (`mech_<id>`), su dibujo y la partida. No cambiarlo: quien ya lo vio lo volvería a ver |
| `labels` | Las fichas que son lo mismo: las `mechanics` de `freeplay.json` y las de los nodos del mapa. Una ficha, en un solo aviso |
| `kind` | El filtro de la página: `arrows`, `meters`, `health` o `space` |
| `tag` | El color de la etiqueta: `good` (hay que darle), `bad` (no tocar), `keep` (mantener un medidor), `space` y `move` (esquivar, seguir) |
| `helps` | Las cartas y los objetos que ayudan. `null`: no ayuda nada, y la página lo dice. `[]`: no se dice nada |
| `off` | La carta con la que esa mecánica no sale |
| `not` | Canciones donde esa ficha es otra cosa y no se avisa. Hoy, *Mirrored arrows* en Silly Billy: allí son las del rival, dentro del espejo |

`without`, en el mismo archivo: las fichas que no llevan aviso, con su porqué. Son los secretos (la llave de Bad Day y las esmeraldas de Chaos: **no contarlos**), lo que solo cambia el dibujo o el fondo, y el final amañado de
Killbind, que solo sale en la historia de Raymond.

Partida: `mechanicsSeen`, cada id con la canción y el mundo donde salió (`''`, en Freeplay). `mechanicsCount`, cuántos avisos había al mirar por última vez lo ya ganado. Los dos, en `ProgressSetter.STORY_FIELDS`.

La opción: `ClientPrefs.data.mechanicNotices`, `'Always'` o `'First Time'`. Una partida de antes, que no la tiene, sale en *Always*.

## Comportamiento

- **«Mechanic Notices»** (OPTIONS → Gameplay, debajo de «Disable Reset Button»):
  - *Always*: cada vez que se entra en la canción, con todas sus mecánicas, las haya visto o no.
  - *First Time*: solo las que no se hayan visto nunca.
  - Con las dos, **ni al reintentar tras morir ni al reiniciar desde la pausa**, aunque se pase por las opciones: `MechanicsGuide.told` guarda las canciones ya leídas y se vacía al salir a otra pantalla.
  - Lo visto se guarda igual con las dos: es lo que enseña la página, y lo que vale si se cambia la opción.
  - Los tutoriales del mapa y los cuadros de las plataformas no dependen de esto: una vez, como siempre.
- Sale en el mapa y en Freeplay. En un nodo cuentan también sus `mechanics` propias, si las lleva.
- Las fichas que son lo mismo comparten aviso: *Moving arrows* y *Circling arrows* dicen lo mismo, y con *First Time* la segunda ya no sale. Los que más juntan:
  - `badnotes`: siete clases de notas malas que solo cambian de dibujo (del 15 al 45 %). Las que hacen algo más (Markov, fantasma, veneno, lasaña...) tienen el suyo.
  - `covers`: lo que cruza por delante de las notas (pétalos, ojos, nubes, huesos y avisos del móvil).
  - `meter`: los contadores que se vacían con los fallos y se recuperan con rachas; `rising`, los que además suben solos.
- Una sola mecánica, cuadro más bajo y dibujo más grande; varias, una fila cada una; más de cuatro, en otra hoja.
- Una canción puede llevar su propio cuadro: `PlayState.noticeFactory`, que pone el escenario. Hoy solo Hakurei II (`substates/HakureiNotice.hx`): «BEFORE YOU START», rosa, encima del marco, con las cuatro cosas de su danmaku (maqueta 3). Es el mismo sistema, y le vale la misma opción.
- Se quita con ENTER o con ESPACIO (él, 30/12/2026; con mando, el botón de aceptar), y no antes de 0,6 s: el ENTER con el que se entra en la canción no lo salta.
- Se apunta al quitarlo; si se cierra el juego con él delante, no.
- **Con la carta puesta que quita la mecánica (`off`), su aviso no sale**, con ninguna de las dos: contaría algo que no se ve.
- **En una partida ya empezada, con *First Time***, las mecánicas de las canciones ganadas se dan por vistas la primera vez que se mira (con el mundo donde se ganaron), y otra vez si el juego trae avisos nuevos: repetir algo ya ganado no enseña nada.
- No sale en las canciones de la historia de Raymond, en el duelo de Buggy, desde el editor de charts ni al empezar a mitad.
- Las teclas de los textos son las que tenga puestas el jugador: `SPACE` cambia por la de esquivar y `{KEYS}`, por las seis.

## La página

- *Mechanics*, al lado de *Item guide*, desde que acaba la primera sesión con Raymond. A la izquierda, todas, con filtros; a la derecha, la que se pulse: qué hace, qué ayuda y en qué canción salió.
- Lo que no se conoce es «???», y ni su nombre ni su texto llegan a la página. Una carta o un objeto que ayuda y aún no se tiene sale cerrado, sin decir cuál.
- Los once tutoriales del mapa y las 23 piezas de las plataformas salen aquí también, pero sus avisos son los de siempre (`cards.md`, `platforming.md`).

## Invariantes (no romper)

- La cuenta atrás **se empieza de verdad** y se deja en pausa en el acto: las flechas ya existen cuando los escenarios las buscan en `createPost`. Retrasar `startCountdown` entero las dejaría sin ellas.
- El cuadro va en una cámara suya: las de la canción pueden ir torcidas o con un sombreador.
- `mechanicsSeen` no se borra ni se renombra un `id`.
- Los números de los textos salen del código: si se cambia el daño de algo, mirar su aviso. Y los colores y las formas, del dibujo del juego, no de la documentación.

## Cómo se prueba

`-song <canción> -notices -mute`, los de esa canción; `-notices knife,clock`, esos; `-notices-go <s>`, pasa las hojas solo; `-fresh`, sin ninguno visto; `-notices-once`, como con *First Time*. El `.txt` de las capturas apunta con qué opción se miró y cuáles estaban ya vistas. El cuadro solo atiende al ENTER de verdad, así que `-press accept` no lo quita: con `-press`, añadir `-notices-go`. En una canción suelta (`-song`), `-press` solo cuenta con `-test`; para el reinicio y el reintento, `-freeplay -fp-group <grupo>`.
**Sin `-notices` no salen en ninguna prueba** (`Main.isTestRun` o `-test`): el bot se quedaría esperando un ENTER.
`python tools/check_mechanics.py` después de tocar una ficha, un aviso o un texto.

## Historial

| Fecha | Cambio |
|---|---|
| 30/12/2026 | Primera versión: el sistema, la página y quince avisos generales |
| 30/12/2026 | Los pisotones de Demise (`flip`): sin la morada, porque con ella las flechas no cambian de lado |
| 30/12/2026 | Opción *Mechanic Notices* en OPTIONS: siempre (de fábrica) o la primera vez (él) |
| 30/12/2026 | Siete más, de tres canciones: las flechas que se apagan de Ghost Train, los 12 HP y los corazones rotos (So Sorry y Rabbit Hole) y los cuatro de Hakurei II, con su cuadro propio |
| 30/12/2026 | Los 61 de las demás canciones, `not` y `without`: ya no queda ninguna ficha sin explicar o sin su porqué |
| 30/12/2026 | Once más, de Bikini Horrors, Choma y las Rooms: tinta, huesos azules y naranjas, sustos, ojos (Monitoring y Barnacles), candados, vida que baja por tramos, los 5 corazones y la batalla de SteamUnlocked, barro, semáforo y notas trampa |
| 30/12/2026 | En 4 teclas (Heart Locket) no salen el de las 6 teclas ni el de la tecla del medio. El vídeo que va con la canción (la entrada de YARARARA) espera a que se cierre el aviso, y también en la pausa (`PlayState.holdVideo`) |
| 30/12/2026 | **Primero el aviso y después el vídeo de entrada** (él): ni la presentación de los capítulos de Bikini Horrors ni los vídeos de Mario's Madness y demás empiezan hasta cerrarlo (`PlayState.afterNotices`, `EpisodeIntro.hold`) |
