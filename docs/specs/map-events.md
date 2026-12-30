# Eventos del mapa

> Estado: hecho, pendiente de la prueba del usuario · Última revisión: 30/12/2026
> Diseño: `docs/PLAN_MAPA_Y_EVENTOS.md` §1, con sus vídeos y láminas en `.claude/mapa-hollow/` (local)

Nueve escenas cortas que saltan una sola vez al andar por un camino normal, como la caída del puente de W12 (`shops.md` y `raymond.md`).

## Reglas (invariantes)

- Una vez cada una. No abren, cierran ni cuestan nada; no enseñan lo que esconde un tendero ni dan pistas de Raymond (ella sí habla en tres, `w1`, `w10` y `ray`).
- **Todos hablan** (él, 29/12/2026: había cinco sin diálogo). Lo dice quien toca, en dos o tres cuadros y cuando la escena ya se ha visto; las frases, en `game_lines.json` (`event_*`).
- **La excepción es `w14-show`** (él, 28/12/2026): corta el paso a Mesmerizer y salta cada vez que se pisa ese camino, hasta ganar el teatro (`drawing-show.md`). Tampoco da nada.
- Duran unos 22 s como mucho. Sus cuadros se pasan como cualquier diálogo.
- Nunca dos en el mismo paseo. No saltan al explorar con C, al probar desde el editor ni en las pruebas automáticas.
- Infemme sale solo con su mano y su cuadro de texto, sin sus dibujos (decisión del usuario: desentonan con el pixel art).

## Los nueve, y el de W14

| id | Mundo y camino | Clase | Qué pasa | Qué deja |
|---|---|---|---|---|
| `w1` | `world1` `salida-sur` → `w1-2` | `HouseLight` | De vuelta de W3X atardece, se enciende la ventana de la casa y habla Raymond, sin dibujo ni nombre | La ventana encendida |
| `w1-souls` | El mismo camino que `w1` | `HouseLight` con `souls` | Solo si la carta negra se gana después de haber visto `w1`: la segunda vez que se vuelve a la casa, Raymond cuenta qué canciones llevan flechas negras (`house_souls`) | Nada |
| `w7` | `world7` `w7-6` → `w7-7` | `ForestEyes` | Se apaga la música y los ojos de los árboles se encienden de lejos a cerca. Al volver la luz, habla Tetoling (`event_forest`) | Un árbol que parpadea |
| `w8` | `world8` `w8-2` → `w8-3` | `CardboardSet` | Las palmeras caen como cartón; Spongephanes grita y todo se levanta | Una palmera torcida |
| `lw` | `worldl` `wl-4` → `castillo` | `GoodLuckStars` | Las estrellas de LOST WORLD escriben GOOD LUCK, y MariSAD dice que ha sido ella (`event_luck`; solo si ya se la conoce) | El letrero, hasta ganar a Hakurei II |
| `w6` | `world6` `w6-4` → `tienda` | `DressCode` | Tetoling pone taladros a los árboles, al castillo y a BF | Los de BF, hasta salir de W6 (`w6-wig`); los de un árbol, siempre |
| `w5` | `world5` `w5-7` → `tienda` | `CherryHand` | El mundo se emborracha y la mano de Infemme levanta a BF creyendo que es una cereza | Una moneda dando vueltas |
| `w11` | `world11` `w11-4` → `w11-5` | `SnowSteps` | Unas huellas descalzas siguen a BF y lo adelantan. Habla Gaster (`event_snow`) | El rastro, hasta salir del mundo |
| `w10` | `world10` `w10-3` → `w10-4` | `SwampTremor` | Un temblor pequeño y el agua burbujea un poco. Raymond le dice que nade más deprisa (`event_tremor`), sin dibujo ni nombre como en `w1`, y BF acaba el paseo más rápido. Si aún no ha aparecido en la historia, el temblor va sin palabras | Nada |
| `ray` | `world13` `w13-4` → `w13-5`, o el primer paseo por W13 (con ese camino ya hecho) o W14; también entre `estrella` y `castillo-isla` (Fate - Gotta Go; Hellbent hasta el 29/12/2026) | `WorldFire` | Raymond, sin dibujo ni nombre: el jugador va muy bien y ya se está hartando. Prende una hoguera y W13 arde como Angel Island en Sonic 3 | W13 ardiendo, para siempre |
| `w14-show` | `world14` `w14-6` → `w14-7` | `MariSurprise` | MariSAD cae del cielo, le dice a BF dónde ponerse y le cae un rayo: despierta en su teatro (`DrawingShowState`) | Nada |

Además, **la mudanza de Gaster** (`GasterArrives`, id `w0-gaster`), que no va por un camino: salta una vez al quedarse BF parado en W0 cuando Gaster ya se ha mudado (`task-killer.md`), y acaba hablando él (`event_gaster`). No está en la lista de `MapEvents`.

- `ray` solo salta después de la caída del puente (`raymondFall` hecha) y antes del final bueno, **salvo entre la estrella y ese castillo** (él, 25/12/2026): ese camino se puede pisar sin pasar por abajo, y si W13 sigue dormido salta a la mitad aunque no se haya
  caído del puente. Salta el que llegue primero, una sola vez. El fuego sale de la hoguera más cercana a BF. Sustituye al evento en que ella agarraba la ventana (él, 25/12/2026) y guarda el mismo id: quien ya lo
  hubiera visto tiene W13 ardiendo.
- **El incendio** (él, 26/12/2026: «como en Angel Island», y luego «quiero usar estos sprites», presentes mientras ella habla): prende la hoguera; la paleta cambia de golpe a naranja, el calor ondula línea a línea (`HeatShader`, se quita con «Shaders») y el **muro de fuego de Sonic 3** sube rugiendo y tapa la pantalla entera (marco incluido, `camHUD`). Ahí se queda, corriendo hacia arriba en bucle, mientras ella dice `world_fire_end`, con su cuadro por encima del fuego; al acabar su última frase se va por arriba, todavía ondulando, y W13 ya está ardiendo. **No quedan llamas sueltas**: arde lo de siempre (lava, hogueras y castillo). El muro son columnas de 16 px que se voltean y suben o bajan cada una por su lado, como dice la hoja, a píxeles enteros y a ×4 (`WorldFire.drawWall`).
- **Las estatuas de Raymond** (él, 29/12/2026): seis en W13, de piedra. Cuando prende la hoguera se les encienden los ojos, de la más cercana a la más lejana, y así se quedan (`WorldFire.wake`; `worlds.md`).
- **La música de W13** (él, 26/12/2026): dos. Apagado, `music/overworld/world13_cold` (mientras el archivo no esté, la de siempre); ardiendo, la del mundo (`overworld/world13`). Lo pregunta `WorldFire.music`, tanto al montar el mapa como al irse hacia otro mundo (`OverworldState`). **El incendio va sin música**: se apaga antes de la primera frase (solo su voz y los sonidos del fuego, también sin el retumbo del temblor) y al devolver el control entra la de ardiendo desde el principio y en fundido. Si se sale a medias, W13 sigue dormido y al volver suena la suya.
- **Material del incendio** (lo mandó él, en `.claude/s3k/`, local): la hoja del muro y los sonidos de Sonic 3 & Knuckles. `tools/build_world13_fire.py` saca `images/overworld/events/firewall.png` y `sounds/events/fire_catch` (43, prende), `fire_wall` (CC_sus con C2_sus, el muro que sube), `fire_loop` (C2_sus en bucle), `fire_chase` (el mismo, 10 dB más alto: el que persigue en Cataclysm, `platforming.md`) y `fire_burst` (48, se va). Los números se eligieron por medidas; para cambiar uno basta con cambiar su archivo.
- **W13 antes del fuego**: un volcán dormido, azulado, con las hogueras y el castillo de Bowser apagados. Es una lámina fría encima del suelo de siempre (`images/overworld/world13_cold/`, de
  `tools/build_world13_cold.py`: repetirlo si se cambia el suelo de W13). Se quita de golpe mientras el muro la tapa y debajo está el W13 de siempre, con el crepitar de fondo. El mapa de la tecla M también enseña el que toque.
- `w1` es «La luz de casa»: sale al llegar andando a W1 desde W3X (los eventos también se miran en el camino de llegada; el de Raymond, no). Habla **Raymond** (él, 25/12/2026; antes, GF): ni dibujo ni
  pestaña con su nombre, se la reconoce por el color de su letra (`RaymondDialogue.hideName`) y su voz. Ha vuelto al principio y, en cierto modo, todo se acaba: uno de los dos acabará con el otro. Las frases, `house_light` en `raymond/script.json`.
- **Con la carta negra** (él, 30/12/2026; pedido 260), detrás de las suyas van las de `house_souls`: las seis canciones donde perdió cada alma, y que ahí, con la carta puesta, está `SOUL` con sus flechas negras. Si al ver `w1` aún no se tenía la carta, lo cuenta en otro paseo por el mismo camino (`MapEvents.HOUSE_SOULS`, id `w1-souls`). Se dice una sola vez. Al mover un alma de canción, cambiar esa frase.

## Archivos

| Archivo | Papel |
|---|---|
| `source/backend/MapEvents.hx` | La lista, qué evento toca en cada paseo, lo ya visto y lo que dejó |
| `source/objects/events/MapEvent.hx` | La base: tiempos, bloqueo de BF, música, sonidos y `remains()` (lo que queda) |
| `source/objects/events/EventSpeech.hx` | El cuadro de texto sobre el mapa: el de Spongephanes, el de Infemme, el de Tetoling y, desde el 30/12/2026, el de Gaster (caja negra de borde blanco, sus símbolos y su voz) |
| `assets/shared/data/game_lines.json` | Lo que dicen todos menos la luz de casa y el incendio (`event_*`); esos dos, en `raymond/script.json`. Se editan en `dialogos.bat` |
| `source/objects/events/*.hx` | Una clase por evento (y `HeatShader`, el calor de W13) |
| `source/shaders/SwayShader.hx` | El vaivén del mundo en el de Infemme |
| `assets/shared/data/overworld_events.json` | Los árboles de W7, las estrellas de Lost World y los decorados de W8 |
| `assets/shared/images/events/`, `sounds/events/` | El taladro, la moneda, los decorados recortados y los ruidos (hechos por mí) |
| `tools/build_map_events.py` | Hace esos datos, dibujos y sonidos; se puede repetir |
| `tools/build_world13_fire.py` | El muro de fuego (`images/overworld/events/firewall`) y los cuatro sonidos del fuego |
| `source/states/OverworldState.hx` | Los dispara al empezar un paseo, junto a la caída del puente |

## Datos

`mapEvents` (lista de ids, más `w6-wig` mientras BF lleva los taladros). Está en `ProgressSetter.STORY_FIELDS`: una partida nueva lo borra.

## Cómo se prueba

- `-overworld <mundo> -event <id> -mute`: BF echa a andar solo por ese camino y salta el evento, aunque ya se haya visto.
- La lista de las flechas negras: `-practice -overworld world1 -event w1-souls -cards black -mute`.
- `-events-seen <id,id>`: como si ya se hubieran visto, para ver lo que dejan. El de MariSAD, con `-marisad 1` (ya se la conoce); la mudanza de Gaster, `-overworld world0 -tk-step 1`.
- W13 ya ardiendo: `-events-seen ray`. El incendio por el lado de la isla: `-overworld world13 -event ray -event-isle -mute`.

## Historial

- 30/12/2026 (él): en la casa de W1, con la carta negra, Raymond dice qué niveles llevan flechas negras (`house_souls`, `w1-souls`).
- 30/12/2026 (él): los cinco que no decían nada, con diálogo (Raymond en el temblor de W10, Tetoling en W7, Gaster en W11 y en su mudanza, y MariSAD en el Lost World), y las estatuas de W13.
- 28/12/2026: el incendio de W13 habla distinto si se llega por el islote de Hellbent (por la estrella de la montaña) sin haber pasado por el valle: más agresiva, como si se hiciera trampa (`world_fire_isle`; él). «Código de vestimenta» acaba con una frase más y la cereza pierde el «sugar» (sus notas del 26/12).
- 26/12/2026: el muro del incendio pasa a ser el de Sonic 3 y se queda mientras ella habla; fuera las llamas sueltas (él).
- 26/12/2026: el de W13, con la paleta, el calor y el muro de llamas de Angel Island (él); el de `lw` mueve el letrero abajo a la izquierda, sin pisar la tubería, los nodos ni los caminos (`GoodLuckStars.SIGN_X`, `GOOD_Y`, `LUCK_Y`).
- 25/12/2026: el de W10 pasa de la sombra que nadaba (`SwampShadow`) a un temblor y burbujas, y el de W13 salta también camino de Hellbent (los dos, del usuario).
- 25/12/2026: fuera el de W9, `RisingFalls` (la cascada que subía), a petición del usuario.
- 25/12/2026: el de W13 pasa de agarrar la ventana al incendio permanente (él: «no me termina de convencer»).
- 25/12/2026: hechos los nueve y, después, «La luz de casa» (lo pidió el usuario al cerrar la historia).
- 30/12/2026: lo de las almas de «La luz de casa» se da por visto al acabar de oírlo, no al empezar.
