# Objetos del inventario

> Estado: hecho, pendiente de la prueba del usuario · Última revisión: 19/12/2026
> Diseño aprobado: `docs/PLAN_W1.md` (maquetas 12 a 15, locales)

Objetos de un solo uso al estilo de Undertale: caben ocho, se usan **antes** de una canción y duran hasta que se gana una. Puede haber **tres en uso a la
vez**, también iguales; las cartas van aparte (`cards.md`). Solo valen en las canciones que se abren desde el mapa: ni en Freeplay ni en el danmaku.

| Objeto | Qué hace | De dónde sale | Se vende por |
|---|---|---|---|
| **1-Up** (`one_up`) | Al ir a perder, sigue con media vida y 2 s sin poder perderla. Una vez | Tienda de Gaster, 450 EXP | 75 |
| **Sunky's Cereal** (`sunky_cereal`) | Cura el 2 % de la vida cada segundo | Todas las estrellas de Chocolate Milk (W1). Único | 540 |
| **Tarnished Oil** (`tarnished_oil`) | Cada nota cura un 35 % más | Todas las estrellas de Red Terror (W1). Único | 390 |

Un objeto **único** sale una vez en la partida: su nodo no lo repite aunque se gaste, se tire, se venda o se reinicie el mundo.

## Archivos

| Archivo | Papel |
|---|---|
| `source/backend/Items.hx` | La lista (`ALL`), el inventario (`bag`, `give`, `use`, `remove`), el objeto de cada nodo y los de la canción (`startSong`, `spendLife`, `songWon`) |
| `source/backend/ItemLife.hx` | Los que curan en las canciones con vida propia contada en enteros |
| `source/states/PlayState.hx` | `updateItems` (cereal), `healthGain` (aceite) e `itemSavesLife` (1-Up) |
| `source/substates/InventorySubState.hx` | Inventario: páginas ITEMS y CARDS, usar y tirar |
| `source/substates/ItemGetSubState.hx` | El cuadro que sale en el mapa al conseguir uno |
| `source/objects/CardHud.hx` | En la canción, los que están en uso, abajo a la izquierda junto a las cartas |
| `assets/shared/images/items/` | `items`, `stars`, `lock`, `arrow`, `chevron` y `secret_path`; los dibuja `tools/build_items.py` |

## Datos

- Partida: `items` (`[{id, on}]`, `on` = en uso) e `itemsGiven` (`"mundo::nodo"` que ya dieron el suyo).
- Nodo: campo `item`. Lo da con **todas** sus estrellas (`overworld-data.md`).

**Un objeto nuevo**: su ficha en `Items.ALL`, su dibujo de 16x15 en `tools/build_items.py` y lo que haga en `PlayState`. Si lo vende Gaster, en `STOCK` de
`tools/ports/gaster_shop.py`.

## Comportamiento

- **Usar** pregunta (el corazón empieza en YES). Uno en uso no se puede guardar otra vez: solo tirar. Con tres en uso avisa y no hace nada.
- **Tirar** pregunta con el corazón en NO, esté en uso o no.
- **Al ganar** una canción se gastan los que estaban en uso, menos los 1-Up que no hayan hecho falta, que siguen en uso. **Al perder** no se gasta nada.
- Al sacar la última estrella de un nodo con objeto, al volver al mapa sale el cuadro. Si el inventario está lleno, el cuadro lo dice una vez y el objeto
  espera: se da al pisar el nodo con sitio.
- El 1-Up no salva si se pulsa RESET ni hace nada en modo práctica. Si se lleva la carta café, actúa ella antes y el 1-Up se guarda. Suena el `extend` de
  Touhou 11.
- El cereal y el aceite iguales se suman; los 1-Up salvan de uno en uno.

### En las canciones con vida propia

| Canción | Su vida | 1-Up | Sunky's Cereal | Tarnished Oil |
|---|---|---|---|---|
| SteamUnlocked | 5 corazones; las notas curan | 2,5 corazones | 1 corazón cada 10 s | Cada nota cura más |
| Ursed | 3 corazones; no se cura | 1,5 corazones | Medio cada 28 s | Medio cada 110 aciertos |
| Hakurei II | 7 estrellas | 5 estrellas | 1 cada 69 s | 1 cada 535 aciertos |
| Godspeed | Barra que solo baja | La mitad | 0,27 % por segundo | 1 % cada 24 aciertos |
| Prey, Mario Sing and Game Rythm 9 | Anillos | 10 anillos | 1 cada 5 s | Un 35 % más por nota |

- Los ataques que matan de un golpe también los para el 1-Up. Los sostenidos no cuentan como aciertos para el aceite «cada N».
- Donde la vida no puede subir (Akage, de 60 a 70 s), el cereal se para.
- En un escenario nuevo con vida propia: `play.itemHealRate = 0`, un `ItemLife` con cada cuánto cura allí y `play.itemRevive` con lo que devuelve el 1-Up.

## Invariantes (no romper)

- **Tres en uso como mucho** y las cartas no cuentan (decisión del usuario, 19/12/2026).
- El Freeplay no cambia: sin objetos, cartas ni EXP.
- Un único que se vende o se tira no vuelve: siempre se pregunta antes.

## Cómo se prueba

- `-items one_up,sunky_cereal+on` (la partida de la prueba empieza con ellos; `+on`, en uso), `-overworld world1 -shot -inventory 0`.
- En una canción: `-item one_up,tarnished_oil` (como si estuvieran en uso; no toca la partida).

## Historial

| Fecha | Cambio |
|---|---|
| 19/12/2026 | Hecho: tres objetos, inventario con dos páginas, objetos en canciones con vida propia |
