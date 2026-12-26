# Las cuatro tiendas, llaves y EXP

> Estado: hecho, pendiente de la prueba del usuario · Última revisión: 25/12/2026
> Detalle largo: `docs/OVERWORLD.md`, secciones "Puertas con llave y tiendas" y "EXP" · Maldiciones: `curses.md` · Objetos: `items.md`

Las canciones dan **llaves** que abren caminos del mapa, y superar niveles da **EXP**, la moneda de las tiendas. Hay cuatro tiendas, y desde el 24/12/2026 cada una es
de alguien (decisión del usuario; antes las cuatro eran de Gaster). Los nodos del mapa siguen con su dibujo de siempre (`overworld/gb_void`); solo cambió su nombre.

| Mundo | Dueño y tienda | La abre | Música | Maldiciones que quita | Para ganarse su ayuda |
|---|---|---|---|---|---|
| W3 (`gaster_w3`) | **Gaster**, «Gaster's Shop» | `w3-4` | `gaster_shop` | Blind | Nada: coopera desde el principio |
| W0 (`gaster_w0`) | **Gaster**, tienda provisional desde que Raymond le quita la de W3 (`task-killer.md`) | sola | `gaster_shop` | Blind | Hereda todo lo de W3 (`base` en su JSON); la de W3 queda desierta y se llama «Dead Shop» |
| W5 (`gaster_w5`) | **Infemme**, «Infemme's Bar» (la Femme de Goddess Reflux Funkin; id `femme`) | `w5-7` | `shops/femme` | Sick, Hasty, Injured, Indebted, Robbed | Ganarle **Swing's Hell Tequilla** |
| W6 (`gaster_w6`) | **Tetoling**, «Tetoling's Closet» (99 trajes) | `w6-4` | `shops/tetoling` | Beggar, Deaf | 8 canciones de Vocaloid ganadas y su **quiz** |
| W8 (`gaster_w8`) | **Spongephanes**, «Spongephanes' Stand» (Bikini Horrors) | `w8-5` | `shops/spongephanes` | Wicked | Ganarle **Pool-Parti** |

Los diálogos de `gaster_w1`, `gaster_w2` y `gaster_w4` siguen en su carpeta, sin usar.

## Los dueños (`source/backend/Shops.hx`)

- **Precios**: a cada uno le gustan unas cosas (un 15 % menos, con el precio de antes tachado) y le disgustan otras (un 20 % más). Al comprarte, paga un 50 % más por lo
  que quiere y la mitad por lo que no. Las listas, en `Shops.OWNERS` (`cheap`, `dear`, `wants`, `dislikes`).
- **Si se borra su archivo** (`character-files.md`), Infemme, Tetoling y Spongephanes suben sus precios un 25 % hasta que se supera una canción.
- **Qué vende cada uno**: `items.json` (`shop`). El objeto glitcheado (6767) lo tiene Gaster, en W3. El hueco de carta (600), todos hasta que se compra.
- **Rezar** (`PRAY`): sale en todas las tiendas tras la **primera maldición**. Cuesta 400 EXP. Cada uno quita solo las suyas; las demás salen en gris («not mine») y dicen
  quién puede. Rezar a alguien cuya ayuda no te has ganado lleva a su reto. Raymond solo reparte maldiciones de quien ya puedas pagar (`Shops.healers`), para que nadie se
  quede atrapado.
- **El reto** (`offerChallenge`): lo propone solo la segunda vez que se entra, o antes si llevas una maldición de las suyas; después, desde TALK. Se puede decir que no.
  - **Duelos**: la canción se juega como una del mapa (carta, objetos, maldiciones y EXP, la primera vez entera), pero no es de ningún nodo (`Shops.prepareDuel`, `dueling`).
    Perder o salir devuelve a la tienda sin castigo. Pool-Parti (8:48) tiene **puntos de control**: al perder se vuelve al principio de la fase, con los puntos y fallos de
    entonces y media vida por lo menos (`source/backend/Checkpoints.hx`, que usa lo de la jeringa); reiniciar desde la pausa empieza de cero.
  - **Quiz** (`source/states/TetoQuizState.hx`): cinco preguntas al azar de las 18 de `quiz.json`, como mucho una de broma; cuatro bien para ganar. ESC se va, como si perdiera.
  - Las dos canciones salen en el **Freeplay** con candado («beat a shopkeeper to unlock it») hasta ganarlas; allí Pool-Parti no tiene puntos de
    control. Su **vídeo de intro** sale antes de la canción en los dos sitios, la primera vez. Cómo se portaron: `songs.md` y `docs/SONG_PORTS.md`.
- **Las relaciones entre ellos y con Raymond** (IAs mayores y menores) salen en sus temas de TALK: `docs/PLAN_SUPER.md`, sección 4.
- **Partida**: `shopWon`, `shopVisits`, `shopAsked` y `shopKeepsake`, por dueño, y `shopChapters` (en `STORY_FIELDS`: `partida-limpia.bat` los borra). La primera visita a Gaster cuenta la de antes (`gasterShops`).

## Cómo se ve cada una (`source/objects/shops/`)

`ShopState` lleva la lógica y le pasa a su «piel» (`ShopSkin`) qué hay que enseñar (`ShopView`: pantalla, filas, precios, pregunta); cada piel lo dibuja a su manera.

| Piel | Qué hace |
|---|---|
| `GasterSkin` | La de siempre, en cuadros de Undertale. El detalle de lo elegido alterna cada 2,6 s la descripción y lo que opina del precio |
| `FemmeSkin` | El bar de su mod: ella en grande, listas con brocha rosa, manos para aceptar o negar y un marco para rezar. En bucle van la espera, la risa, la reverencia, las manos de rezar, barajar, balancearse, derretirse y acercarse; ofrecer, asentir, brindar y quedarse satisfecha se ven una vez y **se quedan en el último dibujo** hasta la siguiente cara (él, 25/12). Su voz al hablar |
| `TetolingSkin` | El puesto con toldo y un cartel de precios. La barra de pan elegida lleva cerco crema y rojo, es más grande y sube; las demás, apagadas (también en el quiz). **Cambia de traje una vez por cuadro de diálogo**, al azar y sin repetir el anterior |
| `PhanesSkin` | Su caballete con la lista y el cuadro del fondo con lo elegido, manchas de pintura |

**Caras de Infemme** (25/12/2026). Van en `face` de cada frase de `gaster_w5.json`; `after` es la que usa cuando ya le has ganado su duelo (sin ella, `face`).

| Nombre | Qué es |
|---|---|
| `idle` | La espera, con parpadeo. Ganado el duelo, es `sly` |
| `smile`, `sly`, `wicked`, `shut`, `sad`, `shock`, `tired`, `serious`, `dark`, `aside`, `dizzy`, `tears`, `scared`, `glad` | La espera con otra cara. Solo se guarda la cara (`faces.png`), pegada sobre el mismo cuerpo. Las cuatro que faltaban se usan desde el 25/12: `wicked` (la debilidad de Raymond), `tears` (cómo perdió su sitio), `scared` (hablando de GF) y `glad` (la costurera) |
| `suggest`, `yes` | Ofrecer y asentir. Tranquila antes del duelo, achispada después y borracha en las frases con `voice: "c"` |
| `win`, `bow` | Risa y reverencia, en bucle |
| `shuffle` | Baraja, en bucle: al hablar de cartas. En `more.png`, que se carga siempre |
| `pleased`, `purr` | Satisfecha (una vez y se queda): al comprarle o venderle algo. `purr` es el mismo cuerpo con la cara de hablar |
| `sway`, `melted`, `close` | Se balancea, se derrite y se acerca mucho, en bucle. Solo tras ganarle (`loose.png`): en las frases del menú; `melted`, también al aceptar que ha perdido |
| `cheers`, `party`, `dance` | Brindis tranquilo, brindis a lo grande y baile. Solo tras ganarle: van en `won.png`, que no se carga antes. Saluda con `cheers`, celebra con `party` que te has quedado sin maldiciones y baila nada más perder |

Prueba: `-gaster-shop gaster_w5 -shop-pose <nombre>` la deja en esa (con `-shop-won`, las de después).

- **Trajes de Reimu y Marisa**: en las tiendas se ven siempre con nuestro pixel art (`danmaku/sprites`), aunque en el combate salgan los de Touhou (él, 25/12/2026; `ShopSkin.pictureOf`).

Los dibujos, letras y sonidos salen de sus mods con `tools/build_shops.py [femme|tetoling|tetos|phanes|quiz|letras|sonidos]` (se puede repetir). El traje 9_8 de Tetoling
queda fuera. Los textos y el reparto, con `.claude/lineas/s8_tiendas.py` (local; reescribe los JSON a partir de los de antes).

## Archivos

| Archivo | Papel |
|---|---|
| `source/states/ShopState.hx` | La tienda, de quien sea: saludo, menú, comprar, vender, rezar, charla, reto, entrada y salida |
| `source/objects/shops/` | Cómo se ve cada una: `ShopSkin` (lo común) y `GasterSkin`, `FemmeSkin`, `TetolingSkin`, `PhanesSkin` |
| `source/backend/Shops.hx` | Los dueños: precios, maldiciones, retos ganados, duelo en marcha |
| `source/states/TetoQuizState.hx` | El quiz de Tetoling |
| `source/backend/Checkpoints.hx` | Puntos de control de Pool-Parti |
| `source/backend/OverworldData.hx` | Llaves (`hasKey/giveKey/takeKey`, `isKeyed`), EXP (`getXP/addXP`, `awardLevelXP`) |
| `source/backend/SongRewards.hx` | Cuánta EXP da cada canción (`assets/shared/data/overworld_songs.json`) |
| `source/states/OverworldState.hx` | `syncKeyNodes`, `syncDoorNodes`, `keyedOpen`, `playArrivalUnlocks`, `backFromShop`, ENTER en un nodo `shop` |
| `source/states/stages/SuperBad.hx` | Bad Day: `spawnKey` deja la llave dorada en el disparador 14 (62,4 s); clic = `songKeys` |
| `source/states/PlayState.hx` | `endSong` entrega las llaves de la canción (no con `chartingMode`); `showExpGain` (pantalla de EXP de Dustin') |
| `assets/shared/data/gaster_shop/<tienda>.json` | `owner`, `music`, `volume`, los diálogos (`first`, `return`), los temas (`talk`), sus frases (`lines`) y los letreros (`words`) |
| `assets/shared/data/gaster_shop/quiz.json` | Las preguntas y lo que dice en el quiz |
| `assets/shared/data/gaster_shop/items.json` | Lo que vende: `id`, `name`, `text`, `price`, `shop` (la tienda o la lista de tiendas que lo tienen; sin él, todas) y `stars` (el star power que pide); y `help`. Lo que dice cada dueño, en su archivo. Lo que paga por cada objeto está en `Items.ALL` |
| `assets/shared/images/gaster_shop/` | Gaster, fondo, luz, llaves; `sounds/gaster_shop/` (`key_get`, `levelup`...) |
| `tools/ports/gaster_shop.py` | Copia lo del mod (`dustin`) y escribe el JSON de diálogos (`--dialogues`: solo los diálogos). Desde el 23/12/2026 no pisa un JSON que ya exista: los `talk` se editan a mano |

## Datos

- Nodo `shop`: campo `shop` (id de la tienda). Aspecto por defecto `overworld/gb_void`. Sin `key`, se abre como
  cualquier nodo (`unlocks` de otro) y se ve igual que uno con llave: blanco hasta que se ve su camino, `unlock` y
  `open` (`OverworldState.buildMap`, desde el 07/12/2026).
- Nodo con `key` (cualquier tipo salvo `door`): cerrado, con sus caminos ocultos, hasta tener esa llave.
- Nodo `door` (ya no se usa en ningún mundo): paso cerrado con `key`; se completa solo al volver con la llave.
- Partida: `overworldKeys` (inventario de llaves), `overworldXP`, `overworldXPGiven` (`"mundo::nodo"` que ya dieron
  EXP), visitas de tiendas, y en `overworldProgress` la marca `"mundo::nodo#key"` (nodo con llave ya abierto).

## Comportamiento

- La llave de Bad Day (`world1_key`) no abre hoy ningún nodo: desde el 13/12/2026 W1 va con niveles de prueba y su palacio
  amarillo se abre al superar `w1-1`. Vale para cualquier nodo que la pida en su campo `key`. Pero cogerla es una misión de Bad Day («Find the secret key»), y con todas las suyas se abre el camino secreto de W1. Un nivel con llave no cambia de aspecto al abrirse, solo al superarlo (`showsWhenOpen`).
- La llave sale en Bad Day (cae junto al jarrón; ratón visible; clic para cogerla o, con mando, el stick y el botón de esquivar (`PadCursor`, 26/12/2026), con sonido `key_get`). No vuelve a
  salir si ya se tiene.
- Al volver al mapa con una llave, el camino que abre crece hasta su nodo. Al abrirse una tienda, cuando la oleada llega,
  el vacío GB hace `unlock` (parpadea y la estática se junta en un punto) y queda `open`. Sin camino visible hasta ella, sigue blanca.
- ENTER en la tienda: se entra como a un nivel (mosaico y fundido), la sala se aclara desde negro con su música. Al
  salir: se va Gaster, luego el cuadro, negro, y el mapa se aclara a saltos.
- Al acabar el diálogo sale el menú BUY, SELL, (PRAY), TALK, LEAVE. BUY enseña lo que aún no se ha comprado y BACK (vuelve al menú), con un corazón de
  cursor y el dibujo de lo elegido a la derecha. Se
  elige con las teclas del mapa (`ow_*`). Sin EXP suficiente o sin sitio en el inventario, Gaster lo dice y no pasa nada. Si se puede, **pregunta**
  (20/12/2026, petición del usuario): «THE X. / FOR N EXP. / ARE YOU SURE?», con YES y NO al acabar de escribirlo y el corazón en NO; izquierda y
  derecha cambian, YES compra (resta la EXP), NO o BACK vuelven al menú (`askBuy`, `pay`).
- **De uno en uno y con explicación** (25/12/2026, petición del usuario; antes se elegía cuántos): al elegir algo se pregunta directamente YES/NO por una unidad, y el dueño cuenta **qué hace** a su
  manera. Las frases, en `items` del JSON de cada tienda (`"<id>": {"text": …}`), una por cada cosa que vende esa tienda (75 entre las cuatro); el nombre y el precio van al lado. `python tools/dialogos.py --comprobar`
  avisa si falta alguna, y se cambian en `dialogos.bat`. En SELL, la ayuda dice también qué hace cada objeto.
- **Bolsa llena** (21/12/2026): con la EXP justa pero sin huecos, Gaster se niega («YOUR POCKETS ARE FULL, KID. SELL OR DROP SOMETHING.», `items.json: full`) y ofrece
  `SELL` (lleva a la lista de vender) o `BACK` (`askFull`). Sin EXP sigue diciendo «THAT IS NOT ENOUGH».
- **Star power** (20/12/2026): a la izquierda de la EXP, una estrella con el star power de la partida. Lo que pide más del que se tiene (`stars` en su
  ficha de `items.json`) sale como «? ? ?», con el precio en estrellas vacías, «NEEDS N STAR POWER.» y una «?» de dibujo; elegirlo, Gaster dice
  «NOT YET. COME BACK WITH N STAR POWER.». Qué pide cada tienda y qué hay en cada una: `.claude/plan-w4/items.py` y la sección 16 de `docs/PLAN_W4_EN_ADELANTE.md` (diecisiete cosas por
  tienda). (`-shop-need <n>` pone ese requisito a lo de 1500 EXP o más.)
- **TALK** (23/12/2026): cuatro temas por tienda (THIS PLACE, THE CARDS, STAR POWER, YOU) y BACK. Cada tema es `talk` en el JSON de la tienda:
  `name` y `variants` (`lines` y, si pide progreso, `beaten` `"mundo::nodo"`, `stars`, `cards`, `won` (ganada su ayuda), `cursed` (ya ha caído una maldición) o `fell` (ya se ha caído del
  puente de W12)); sale la última variante que se cumple, y el tema no sale si no se cumple ninguna: «The bridge», con Gaster y con Infemme.
- **THE PLAN** (25/12/2026, `docs/HISTORIA.md`): un tema con `chapters: true`. No dice la última variante que se cumple, sino **la siguiente** de las que se cumplen, una
  cada vez que se pregunta; al acabarlas vuelve a la primera. Los ya contados, por su sitio en `variants`, en `shopChapters` (`dueño:tema`): si se abre uno de en medio, sale ese y no se repite ninguno. Dos condiciones nuevas: `keepsake` (ya ha
  reconocido su key item) y `all` (los cuatro lo han hecho).
- **Su key item** (25/12/2026): cada dueño tiene uno (`ShopOwner.keepsake`). Al entrar llevándolo lo reconoce, con sus frases de `lines.keepsake` y el objeto a la vista (`ShopSkin.keepsakeSpot`), en vez del saludo; en la
  primera visita, después de presentarse. Una sola vez (`shopKeepsake`), y se apunta al acabar: si se cierra a medias, lo repite. No se lo queda.
- **Pistas** (25/12/2026): la primera fila de TALK, después del reto. Gratis, una cada vez, y quedan marcadas en el mapa (`MapHints`, `world-map.md`).
- Entre las cuatro venden los doce genéricos (`items.md`): Green Tea, Hot Tea, Plaster, Iron Plate, Lucky Penny, Gold Coin, Pocket Watch, Eraser, Energy Drink,
  Two-Faced Coin, Skip Ticket y la Star Shard, que da 1 de star power y no va al inventario.
- SELL enseña el inventario, con lo que paga por cada objeto. Gaster pide ENTER dos veces; los demás preguntan sí o no. No hay vuelta atrás. Volver (ESC o BACK) deja en el menú principal.
- Mientras habla, ESC se salta lo que dice y va a lo que tocara después (el menú, los temas o la lista). Solo durante el saludo de entrada ESC es irse de la tienda (23/12/2026; antes se iba siempre).
- Caben cinco filas; con más, la lista se desplaza.
- Gaster habla un wingding por letra a volumen 0,7.
- **EXP** (14/12/2026, petición del usuario): la primera vez que se supera una canción desde el mapa se gana su EXP (sus segundos por el
  multiplicador de su dificultad: `pre-song-menu.md`) y, cada vez que se repite, el 20 %. La Lucky Penny, la Gold Coin y la Two-Faced Coin la cambian (`items.md`). Sale la pantalla
  "+ N EXP" (2,6 s) y luego el mapa. Los interruptores y Freeplay no dan. R no borra la EXP ni la lista de los que ya la dieron.
- (Hasta el 21/12/2026, R dos veces en un mundo quitaba sus llaves y olvidaba sus tiendas; ya no existe.)

## Invariantes (no romper)

- Lo que ve el jugador va en inglés ("YOU HAVE FOUND A PATH").
- Probar la tienda sin `remember=false` apunta la visita en la partida del usuario: usar `-gaster-shop <t>` (no
  apunta) y `-forget` para borrar la marca.
- Capturar con `-test-key` reinicia el progreso del mundo capturado: usar una copia `zz_`, nunca `world1`. No
  capturar `world1` mientras el usuario tenga la llave sin haber vuelto al mapa (se perdería la animación).

## Cómo se prueba

`-gaster-shop <tienda> [-forget] [-shop-leave | -shop-main [fila] | -shop-menu [fila] | -shop-sell [fila] | -shop-pray [fila] | -shop-talk [fila] | -shop-duel] [-shop-visits <n>] [-shop-won] [-shop-keepsake] [-shop-chapter <n>] [-teto-songs <n>] [-cursed a,b] [-shop-buy [fila]]` (con `-press "ow_accept@4,ow_right@5"` se recorre la cantidad sin teclas; `-xp <n>` la EXP de la prueba, `-items` el inventario y `-bought` lo ya comprado), `-overworld <mundo> -test-key <llave>` (la llave solo en esa
ejecución), `run_songtest.ps1 -Song <canción> -Exp <s>` (pantalla de EXP sin sumarla).

## Historial

| Fecha | Cambio |
|---|---|
| 25/12/2026 | Se compra de uno en uno, sin elegir cantidad, y cada dueño explica el objeto al confirmar (`items` en su JSON). En la de Tetoling, lo elegido lleva cerco rojo, es más grande y sube; lo demás, apagado |
| 25/12/2026 | La primera visita se apunta al acabar la presentación: si se cierra el juego antes, el tendero se presenta otra vez. Al volver de cerrar el juego dentro, o de huir de su duelo, lo dice (`player-acts.md`) |
| 25/12/2026 | Tienda provisional de Gaster en W0, la de W3 desierta y el rencor si se borra un archivo |
| 25/12/2026 | Infemme: las seis animaciones que faltaban de su mod (`shuffle`, `pleased`, `purr`, `sway`, `melted`, `close`) y las cuatro caras sin usar. En el menú de la tienda, la pose de la frase se queda mientras se mueve el cursor |
| 25/12/2026 | Infemme se queda en el último dibujo al ofrecer y asentir, tiene catorce caras más y cambia cuando le ganas el duelo |
| 25/12/2026 | La historia: el key item de cada dueño y el tema THE PLAN por capítulos |
| 25/12/2026 | Fila de pistas en TALK (`SECRETS`, `Rumors`, `Gossip!`, `Spoilers`): cuenta un camino secreto y lo marca en el mapa (`world-map.md`) |
| 25/12/2026 | Femme pasa a llamarse **Infemme** para el jugador (`Shops.OWNERS`, el cuadro del mapa y el nombre del bar); Gaster dice en «YOU» que se llama Alabaster. Los dos, decisión del usuario |
| 24/12/2026 | Cuatro dueños (Gaster, Femme, Tetoling, Spongephanes) con sus precios, maldiciones, duelos y quiz. Antes, `gaster-shop.md` y `GasterShopState` |
| 15/11/2026 | Nodos `door` y `shop`, llave en Bad Day, tienda de Gaster |
| 16/11/2026 | Diálogos en inglés; sin puerta: la llave abre el camino (`isKeyed`, vacío GB); EXP |
| 05/12/2026 | Entrada y salida de la tienda al estilo Mario's Madness |
| 07/12/2026 | Tienda de W2 (`gaster_w2`); las tiendas sin llave se abren con su animación |
| 07/12/2026 | Tienda de W3 (`gaster_w3`) |
| 07/12/2026 | Tiendas de W4, W8 y W9 (`gaster_w4`, `gaster_w8`, `gaster_w9`) |
| 13/12/2026 | Tiendas solo en W3 y W4; la llave de Bad Day deja de usarse en el mapa |
| 13/12/2026 | Tienda de WD (`gaster_wd`) |
| 13/12/2026 | Números nuevos: las del mapa son `gaster_w3`, `w5` (antes `w9`), `w6` (antes `w4`) y `w8` (antes `wd`); `gaster_w4` es la de antes de W8, sin usar |
| 14/12/2026 | Vende la segunda ranura de cartas; EXP por canción, y un 20 % al repetir |
| 19/12/2026 | Vende 1-Up y un traje del danmaku en cada tienda; compra objetos (SELL); dibujo de lo elegido |
| 24/12/2026 | Fuera la segunda ranura de cartas (W8); quien la tuviera recupera sus 3.000 EXP. Gaster cambia una charla en W5 y dos en W8 |
| 24/12/2026 | Opción **PRAY** (quitar una maldición, 400 EXP) y el hueco de carta (`card_pocket`, 600 EXP), que venden todas hasta que se compra: `curses.md` |
| 23/12/2026 | Menú BUY/SELL/TALK/LEAVE, cuatro temas de charla por tienda, `shop` en lista y el reparto por tienda con star power |
| 23/12/2026 | Dos trajes más: Marisa azul (W3) y Reimu negra (W5) |
| 21/12/2026 | Cantidad (`< N >`, tope 8) y bolsa llena (SELL o BACK) al comprar |
