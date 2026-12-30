# Lo que el jugador hace por su cuenta

> Estado: programado, pendiente de la prueba del usuario · Última revisión: 25/12/2026

Idea suya (25/12/2026): «pensar en las interacciones, cerrar en medio de un evento o borrar un file. Hay que pensar en las libertades que tiene el usuario y qué eventos nuevos produce».
El juego nunca impide cerrar ni castiga por hacerlo: alguien se da cuenta y lo dice.

## Archivos

| Archivo | Papel |
|---|---|
| `source/backend/PlayerActs.hx` | Apunta qué había al cerrar, y mira en el mapa lo que ha cambiado fuera del juego |
| `source/backend/CharacterFiles.hx` | Los archivos de personaje: borrar, mover, escribir, copiar (`character-files.md`) |
| `assets/shared/data/raymond/acts.json` | Todos los textos de esta página (**de ejemplo**: los ajusta él) |
| `source/backend/PlayerActsCheck.hx` | La prueba automática |

## Cerrar el juego a mitad

| Dónde se cierra | Qué pasa al volver | Escena de `acts.json` |
|---|---|---|
| Una escena de Raymond | Sigue donde iba. La 1.ª, 2.ª y 3.ª vez dice algo distinto; después, una de cuatro | `closed` (en `script.json`), `closed_2`, `closed_3`, `closed_more` |
| Cuando ya anuncia una maldición | Cae igual: «la he guardado calentita» | `closed_curse` |
| En el séptimo castillo, antes de que coja la carta | La coge igual | `closed_seventh` |
| En su tramo final | «Aquí no. Siéntate» | `finale_closed`, `talk_closed` |
| En una canción o un danmaku | Viene de visita a decirlo: la primera vez siempre, después una de cada tres | `left_song`, `left_fight` |
| Durante una visita suya | Vuelve a hacerla | `left_visit`, `left_visit_again` |
| Durante el incendio de W13 (evento `ray`) | Se queja, y el evento se repite | `left_fire` |
| Durante la caída del puente, o en Star Gamble | Sigue cayendo, o Star Gamble empieza otra vez | `fall_closed`, `fall_buggy_back` (en `script.json`) |
| Dentro de una tienda, o en mitad de su duelo o del quiz | Lo dice el tendero, una vez cada cosa | `shop_left`, `shop_ran` |
| Mientras un tendero se presenta | Se presenta otra vez desde el principio (antes se perdía) | — |
| En una charla entre archivos | Se repite desde el principio, y quien recibe lo dice | `chat_again` |
| Si se apagó de golpe (corte, fallo, Administrador de tareas) | No le echa la culpa a nadie | `cut` |
| Se cierra su programa mientras ella espera algo | Lo dice en el momento | `box_closed_shop`, `box_closed_code` |

## Escribir el código en su página

`OfferingBox.exe` deja escribir el código antes de tiempo, y su barra falla. Unos 5 s después, si se está en el mapa, sale ella y marca el camino en el mapa (`PlayerActs`, `raymond/acts.json`):

- `code_page`: antes de aguantar su batalla de Broken Reality. El camino lleva allí.
- `code_page_late`: después. El camino lleva a Unbeatable.

Una vez cada una. Se prueba con `-act code_page` y `-overworld` (a partir de los 9 s).

## Tocar los archivos

| Qué hace el jugador | Qué pasa | Escena |
|---|---|---|
| Borra la carpeta entera | Escena al abrir; vuelve todo menos las cartas. No suben los precios | `folder_deleted` |
| Borra a los demás y a ella no | Escena al abrir: no entiende por qué la ha dejado | `all_deleted` |
| Borra a Raymond más de una vez | Otra escena, con la cuenta | `raymond_deleted_again` |
| Borra a un tendero más de una vez | Otra frase en su tienda | `shop_again` |
| Escribe en el archivo de Raymond | Lee lo escrito en voz alta y lo deja como estaba | `file_edited`, `file_erased` |
| Escribe en el de un tendero | Lo dice en su tienda. No suben los precios | `shop_edited` |
| Hace una copia de `raymond.ray` | «Dice que la de verdad es ella» | `copied` |
| Deja otra cosa en su carpeta | Pregunta si es un regalo. No la abre ni la nombra | `gift` |
| Tira las cartas de los castillos | Dice cuántas faltan | `letters_gone` |
| Tira su programa (o lo aparta el antivirus) | Tiene otro | `shop_gone` |
| (Nada: con tres objetos ya vistos) | Cuenta que su tienda explica los objetos y dónde está (`offering-box.md`) | `item_guide` |
| Quita sus notas del escritorio o su fondo | Una queja por cada cosa, una vez | `desk_clean`, `picture_gone` |
| Usa `UNDO_EVERYTHING.bat` | Lo sabe (el `.bat` deja una marca) | `undone`, `undone_early` |
| Vuelve a abrir Steam otro día | Lo nota, una vez | `steam_back` |
| Empieza otra partida con su carpeta todavía ahí | Se acuerda y finge que no | `intro_before` |

Las del mapa salen con BF parado, de una en una y con un minuto entre ellas como poco.

## Datos

Partida: `leftAt` (qué había al cerrar), `openNow` (si sigue a `true` al abrir, se apagó de golpe), `leftShop`, `raymondClosed`, `leftSongs`, `leftVisits`, `raymondLetters`, `raymondCopies`, `raymondGifts`,
`deskSeen`/`deskGone`, `pictureSeen`/`pictureGone`, `boxSeen`/`boxGone`, `steamShut`/`steamBack` y `deleted_<quién>`.

## Invariantes (no romper)

- **Nunca se bloquea el cierre del juego** (ni Alt+F4) ni se quita nada por cerrar. La única ventana que no se deja cerrar es la del programa de Raymond, y solo mientras se le espera (él, 26/12/2026; `offering-box.md`): `box_closed_shop` y `box_closed_code` solo salen ya si se mata con el Administrador de tareas.
- De lo que el jugador deje en la carpeta solo se cuenta cuántos archivos hay: no se abren, no se nombran y no se borran. Lo que escriba en el archivo de ella sale en pantalla; ni se guarda ni se envía.
- Una queja por algo que falta solo sale si ese algo llegó a verse puesto.
- La condición escondida de los finales no se menciona.

## Cómo se prueba

- `-mute -acts -files -acts-check`: hace cada cosa en `raymond_test/` y comprueba que se note, y una sola vez. Resultado en `acts_check.txt`, junto al exe.
- `-act <escena>` con `-overworld`: esa frase en el mapa. `-left "<qué>"`: como si la última vez se hubiera cerrado ahí (`song|Weathergirl`, `shop|femme`, `duel|phanes`, `curse`, `seventh`, `visit`, `grab`, `cut`...).

## Historial

| Fecha | Cambio |
|---|---|
| 30/12/2026 | Escribir el código en su web antes de tiempo (`code_page` y `code_page_late`): la escena y el camino a su castillo en el mapa; el detalle, en `offering-box.md` |
| 25/12/2026 | Primera versión |
