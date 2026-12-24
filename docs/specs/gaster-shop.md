# Tienda de Gaster, llaves y EXP

> Estado: hecho, pendiente de la prueba del usuario · Última revisión: 23/12/2026
> Detalle largo: `docs/OVERWORLD.md`, secciones "Puertas con llave y tiendas" y "EXP"

Las canciones dan **llaves** que abren caminos del mapa, y superar niveles da **EXP**, la moneda de las tiendas. La
tienda es la de Gaster de Friday Night Dustin' (diálogos nuestros, en inglés). En el mapa hay cuatro, en **W3**, **W5**,
**W6** y **W8** (`gaster_w3`, `gaster_w5`, `gaster_w6`, `gaster_w8`), que abre superar un nivel (decisión del usuario, 13/12/2026: las de W1 y W2 pasaron a ser
los palacios amarillo y verde). Los diálogos de `gaster_w1`, `gaster_w2` y `gaster_w4` siguen en
su carpeta, sin usar. En el mapa la tienda es el vacío de Gaster (`overworld/gb_void`, encima de todo menos de BF).
Tras el saludo sale el menú **BUY, SELL, TALK y LEAVE** (23/12/2026); los objetos solo se ven al elegir BUY o SELL:

| Qué | Precio | Dónde |
|---|---|---|
| 1-Up (`items.md`) | 450, siempre | Todas |
| Trajes del danmaku (`danmaku.md`): Reimu azul y Marisa azul / Marisa morada y Reimu negra / Marisa verde / Reimu verde | 750 cada uno, una vez | W3 / W5 / W6 / W8 |
| El objeto glitcheado (`task-killer.md`): 6767, una vez, con la nota de Hellbent | 6767 | W5 |
| **Compra**: 1-Up, Sunky's Cereal, Tarnished Oil | Paga 75, 540 y 390 | Todas |

## Archivos

| Archivo | Papel |
|---|---|
| `source/states/GasterShopState.hx` | La tienda: Gaster (idle, talk, focus, surprised, scary, goofy), diálogo letra a letra con wingdings, cuadro "EXP:", entrada y salida con fundidos. `forgetVisit(tienda)` |
| `source/backend/OverworldData.hx` | Llaves (`hasKey/giveKey/takeKey`, `isKeyed`), EXP (`getXP/addXP`, `awardLevelXP`) |
| `source/backend/SongRewards.hx` | Cuánta EXP da cada canción (`assets/shared/data/overworld_songs.json`) |
| `source/states/OverworldState.hx` | `syncKeyNodes`, `syncDoorNodes`, `keyedOpen`, `playArrivalUnlocks`, `backFromShop`, ENTER en un nodo `shop` |
| `source/states/stages/SuperBad.hx` | Bad Day: `spawnKey` deja la llave dorada en el disparador 14 (62,4 s); clic = `songKeys` |
| `source/states/PlayState.hx` | `endSong` entrega las llaves de la canción (no con `chartingMode`); `showExpGain` (pantalla de EXP de Dustin') |
| `assets/shared/data/gaster_shop/<tienda>.json` | Diálogos: `first` (primera visita) y `return` |
| `assets/shared/data/gaster_shop/items.json` | Lo que vende: `id`, `name`, `text`, `price`, `shop` (la tienda o la lista de tiendas que lo tienen; sin él, todas) y `stars` (el star power que pide); y lo que dice Gaster (ofrecer, sin EXP, sin sitio, comprado, nada que vender, vendido, irse). Lo que paga por cada objeto está en `Items.ALL` |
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

- **W3**: la abre `w3-4`. **W5**: `w5-7`, en el trozo de la izquierda. **W6**: `w6-4`, en su islote. **W8**: `w8-5`. Sin llave, hasta que el usuario decida el método de cada
  una.
- La llave de Bad Day (`world1_key`) no abre hoy ningún nodo: desde el 13/12/2026 W1 va con niveles de prueba y su palacio
  amarillo se abre al superar `w1-1`. Vale para cualquier nodo que la pida en su campo `key`. Un nivel con llave no cambia de aspecto al abrirse, solo al superarlo (`showsWhenOpen`).
- La llave sale en Bad Day (cae junto al jarrón; ratón visible; clic para cogerla, con sonido `key_get`). No vuelve a
  salir si ya se tiene.
- Al volver al mapa con una llave, el camino que abre crece hasta su nodo. Al abrirse una tienda, cuando la oleada llega,
  el vacío GB hace `unlock` (parpadea y la estática se junta en un punto) y queda `open`. Sin camino visible hasta ella, sigue blanca.
- ENTER en la tienda: se entra como a un nivel (mosaico y fundido), la sala se aclara desde negro con su música. Al
  salir: se va Gaster, luego el cuadro, negro, y el mapa se aclara a saltos.
- Al acabar el diálogo sale el menú BUY, SELL, TALK, LEAVE. BUY enseña lo que aún no se ha comprado y BACK (vuelve al menú), con un corazón de
  cursor y el dibujo de lo elegido a la derecha. Se
  elige con las teclas del mapa (`ow_*`). Sin EXP suficiente o sin sitio en el inventario, Gaster lo dice y no pasa nada. Si se puede, **pregunta**
  (20/12/2026, petición del usuario): «THE X. / FOR N EXP. / ARE YOU SURE?», con YES y NO al acabar de escribirlo y el corazón en NO; izquierda y
  derecha cambian, YES compra (resta la EXP), NO o BACK vuelven al menú (`askBuy`, `pay`).
- **Cantidad** (21/12/2026, respuesta del usuario): lo que se puede repetir (los objetos del inventario y la Star Shard) pregunta antes **cuántos**, con una fila `< N >` que se
  cambia con las cuatro flechas (a la derecha, `FREE SPACE` y `TOTAL: N EXP`). Máximo = `min(huecos libres de la bolsa, EXP / precio, 8)` (`maxQuantity`; la Star Shard no
  usa la bolsa). Con máximo 1, o con lo que se compra una vez, salta directa a YES/NO. ENTER lleva a «N x THE X. FOR T EXP. ARE YOU SURE?» y BACK sale al menú.
- **Bolsa llena** (21/12/2026): con la EXP justa pero sin huecos, Gaster se niega («YOUR POCKETS ARE FULL, KID. SELL OR DROP SOMETHING.», `items.json: full`) y ofrece
  `SELL` (lleva a la lista de vender) o `BACK` (`askFull`). Sin EXP sigue diciendo «THAT IS NOT ENOUGH».
- **Star power** (20/12/2026): a la izquierda de la EXP, una estrella con el star power de la partida. Lo que pide más del que se tiene (`stars` en su
  ficha de `items.json`) sale como «? ? ?», con el precio en estrellas vacías, «NEEDS N STAR POWER.» y una «?» de dibujo; elegirlo, Gaster dice
  «NOT YET. COME BACK WITH N STAR POWER.». Qué pide cada tienda y qué hay en cada una: `.claude/plan-w4/items.py` y la sección 16 de `docs/PLAN_W4_EN_ADELANTE.md` (diecisiete cosas por
  tienda). (`-shop-need <n>` pone ese requisito a lo de 1500 EXP o más.)
- **TALK** (23/12/2026): cuatro temas por tienda (THIS PLACE, THE CARDS, STAR POWER, YOU) y BACK. Cada tema es `talk` en el JSON de la tienda:
  `name` y `variants` (`lines` y, si pide progreso, `beaten` `"mundo::nodo"`, `stars` o `cards`); sale la última variante que se cumple.
- Vende los doce genéricos (`items.md`): Green Tea, Hot Tea, Plaster, Iron Plate, Lucky Penny, Gold Coin, Pocket Watch, Eraser, Energy Drink,
  Two-Faced Coin, Skip Ticket y la Star Shard, que da 1 de star power y no va al inventario.
- SELL enseña el inventario, con lo que paga por cada objeto. Vender pide ENTER dos veces: no hay vuelta atrás. Volver (ESC o BACK) deja en el menú principal.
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

`-gaster-shop <tienda> [-forget] [-shop-leave | -shop-main [fila] | -shop-menu [fila] | -shop-sell [fila] | -shop-talk [fila]] [-shop-buy [fila]]` (con `-press "ow_accept@4,ow_right@5"` se recorre la cantidad sin teclas; `-xp <n>` la EXP de la prueba, `-items` el inventario y `-bought` lo ya comprado), `-overworld <mundo> -test-key <llave>` (la llave solo en esa
ejecución), `run_songtest.ps1 -Song <canción> -Exp <s>` (pantalla de EXP sin sumarla).

## Historial

| Fecha | Cambio |
|---|---|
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
| 23/12/2026 | Menú BUY/SELL/TALK/LEAVE, cuatro temas de charla por tienda, `shop` en lista y el reparto por tienda con star power |
| 23/12/2026 | Dos trajes más: Marisa azul (W3) y Reimu negra (W5) |
| 21/12/2026 | Cantidad (`< N >`, tope 8) y bolsa llena (SELL o BACK) al comprar |
