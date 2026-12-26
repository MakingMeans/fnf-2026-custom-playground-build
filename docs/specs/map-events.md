# Eventos del mapa

> Estado: hecho, pendiente de la prueba del usuario · Última revisión: 25/12/2026
> Diseño: `docs/PLAN_MAPA_Y_EVENTOS.md` §1, con sus vídeos y láminas en `.claude/mapa-hollow/` (local)

Nueve escenas cortas que saltan una sola vez al andar por un camino normal, como la caída del puente de W12 (`shops.md` y `raymond.md`).

## Reglas (invariantes)

- Una vez cada una. No abren, cierran ni cuestan nada; no enseñan lo que esconde un tendero ni dan pistas de Raymond (ella sí sale en dos, `w1` y `ray`).
- Las que no hablan duran 11 s como mucho; las que hablan, unos 22. Sus cuadros se pasan como cualquier diálogo.
- Nunca dos en el mismo paseo. No saltan al explorar con C, al probar desde el editor ni en las pruebas automáticas.
- Infemme sale solo con su mano y su cuadro de texto, sin sus dibujos (decisión del usuario: desentonan con el pixel art).

## Los nueve

| id | Mundo y camino | Clase | Qué pasa | Qué deja |
|---|---|---|---|---|
| `w1` | `world1` `salida-sur` → `w1-2` | `HouseLight` | De vuelta de W3X atardece, se enciende la ventana de la casa y habla Raymond, sin dibujo ni nombre | La ventana encendida |
| `w7` | `world7` `w7-6` → `w7-7` | `ForestEyes` | Se apaga la música y los ojos de los árboles se encienden de lejos a cerca | Un árbol que parpadea |
| `w8` | `world8` `w8-2` → `w8-3` | `CardboardSet` | Las palmeras caen como cartón; Spongephanes grita y todo se levanta | Una palmera torcida |
| `lw` | `worldl` `wl-4` → `castillo` | `GoodLuckStars` | Las estrellas de LOST WORLD escriben GOOD LUCK | El letrero, hasta ganar a Hakurei II |
| `w6` | `world6` `w6-4` → `tienda` | `DressCode` | Tetoling pone taladros a los árboles, al castillo y a BF | Los de BF, hasta salir de W6 (`w6-wig`); los de un árbol, siempre |
| `w5` | `world5` `w5-7` → `tienda` | `CherryHand` | El mundo se emborracha y la mano de Infemme levanta a BF creyendo que es una cereza | Una moneda dando vueltas |
| `w11` | `world11` `w11-4` → `w11-5` | `SnowSteps` | Unas huellas descalzas siguen a BF y lo adelantan | El rastro, hasta salir del mundo |
| `w10` | `world10` `w10-3` → `w10-4` | `SwampTremor` | Un temblor pequeño y el agua burbujea un poco. Nada más | Nada |
| `ray` | `world13` `w13-4` → `w13-5`, o el primer paseo por W13 (con ese camino ya hecho) o W14; también entre `estrella` y `castillo-isla` (Hellbent) | `WorldFire` | Raymond, sin dibujo ni nombre: el jugador va muy bien y ya se está hartando. Prende una hoguera y el fuego se come W13 | W13 ardiendo, para siempre |

- `ray` solo salta después de la caída del puente (`raymondFall` hecha) y antes del final bueno, **salvo entre la estrella de W9 y Hellbent** (él, 25/12/2026): ese camino se puede pisar sin pasar por abajo, y si W13 sigue dormido salta a la mitad aunque no se haya
  caído del puente. Salta el que llegue primero, una sola vez. El fuego sale de la hoguera más cercana a BF. Sustituye al evento en que ella agarraba la ventana (él, 25/12/2026) y guarda el mismo id: quien ya lo
  hubiera visto tiene W13 ardiendo.
- **W13 antes del fuego**: un volcán dormido, azulado, con las hogueras y el castillo de Bowser apagados. Es una lámina fría encima del suelo de siempre (`images/overworld/world13_cold/`, de
  `tools/build_world13_cold.py`: repetirlo si se cambia el suelo de W13). El fuego la borra a trozos desde la hoguera del camino y se queda el W13 de siempre, con el crepitar de fondo. El mapa de la tecla M también enseña el que toque.
- `w1` es «La luz de casa»: sale al llegar andando a W1 desde W3X (los eventos también se miran en el camino de llegada; el de Raymond, no). Habla **Raymond** (él, 25/12/2026; antes, GF): ni dibujo ni
  pestaña con su nombre, se la reconoce por el color de su letra (`RaymondDialogue.hideName`) y su voz. Ha vuelto al principio y, en cierto modo, todo se acaba: uno de los dos acabará con el otro. Las frases, `house_light` en `raymond/script.json`.

## Archivos

| Archivo | Papel |
|---|---|
| `source/backend/MapEvents.hx` | La lista, qué evento toca en cada paseo, lo ya visto y lo que dejó |
| `source/objects/events/MapEvent.hx` | La base: tiempos, bloqueo de BF, música, sonidos y `remains()` (lo que queda) |
| `source/objects/events/EventSpeech.hx` | El cuadro de texto sobre el mapa |
| `source/objects/events/*.hx` | Una clase por evento |
| `source/shaders/SwayShader.hx` | El vaivén del mundo en el de Infemme |
| `assets/shared/data/overworld_events.json` | Los árboles de W7, las estrellas de Lost World y los decorados de W8 |
| `assets/shared/images/events/`, `sounds/events/` | El taladro, la moneda, los decorados recortados y los ruidos (hechos por mí) |
| `tools/build_map_events.py` | Hace esos datos, dibujos y sonidos; se puede repetir |
| `source/states/OverworldState.hx` | Los dispara al empezar un paseo, junto a la caída del puente |

## Datos

`mapEvents` (lista de ids, más `w6-wig` mientras BF lleva los taladros). Está en `ProgressSetter.STORY_FIELDS`: una partida nueva lo borra.

## Cómo se prueba

- `-overworld <mundo> -event <id> -mute`: BF echa a andar solo por ese camino y salta el evento, aunque ya se haya visto.
- `-events-seen <id,id>`: como si ya se hubieran visto, para ver lo que dejan.
- W13 ya ardiendo: `-events-seen ray`. El incendio por el lado de Hellbent: `-overworld world13 -event ray -event-isle -mute`.

## Historial

- 25/12/2026: el de W10 pasa de la sombra que nadaba (`SwampShadow`) a un temblor y burbujas, y el de W13 salta también camino de Hellbent (los dos, del usuario).
- 25/12/2026: fuera el de W9, `RisingFalls` (la cascada que subía), a petición del usuario.
- 25/12/2026: el de W13 pasa de agarrar la ventana al incendio permanente (él: «no me termina de convencer»).
- 25/12/2026: hechos los nueve y, después, «La luz de casa» (lo pidió el usuario al cerrar la historia).
