# Plan: estrellas, menú previo, objetos y el nuevo W1

> Estado: **programado el 19/12/2026**. Esto es el diseño que aprobó el usuario; cómo funciona cada cosa, en `specs/items.md`, `specs/pre-song-menu.md`,
> `specs/danmaku.md` y `specs/gaster-shop.md`, y lo que se decidió al programarlo, en `DECISIONES_W1.md`. Maquetas en `.claude/maquetas-w1/` (local;
> `menus.py` y `mapas.py` las dibujan sobre capturas reales; `danmaku_run.py`, `personajes.py` y `lamina_danmaku.py`, las del castillo). En qué orden se programa: `PLAN_W1_TRABAJO.md`. Se empieza por W1; los demás mundos, después, con las mismas reglas.

## Lo que pidió el usuario

**Estrellas**
- Cada nodo tiene una o más. La primera es siempre superar la canción normal, y abre el camino normal.
- Con todas, el nodo da **una** de dos cosas: el camino secreto o un objeto. No hace falta sacarlas en el mismo intento.
- Las misiones pueden ser el remix, la precisión, los misses, una llave... Los remixes se aprovechan para nodos con secreto o con objeto.
- Salen vacías o llenas junto al título del mapa y, en el menú previo, como viñetas de la lista de misiones.

**Menú previo** (al entrar en un nodo, al estilo del inventario): la imagen y los datos del Freeplay, cómo se consigue cada estrella y la
elección entre NORMAL y REMIX. El remix está bloqueado hasta superar la normal. Correcciones del 19/12:
- La versión se cambia con **arriba y abajo**: las flechas van encima y debajo de NORMAL o REMIX, siempre en el mismo hueco. Con izquierda y derecha se
  pasa a BACK, y ESC sale siempre. Bloqueado, el remix va en gris con el candado encima del texto. Sin remix, solo PLAY y BACK.
- Abajo a la derecha, los iconos **sin texto**: de 0 a 3 objetos en uso y, aparte, de 0 a 2 cartas. Cada cosa tiene sus huecos y no se los prestan.
- La barra de dificultad es de un solo color según el nivel, de verde (1) a rojo (10).
- En una canción ya superada, la EXP de la primera vez sale tachada y en gris y, al lado, en blanco, la de ahora.
- El premio «camino secreto» es solo el nodo rojo con su círculo, sin camino.

**Objetos** (al estilo de Undertale)
- El inventario tiene un límite y ya no es solo para cartas: se ve qué hace cada objeto, se elige usarlo y pregunta si está seguro.
- Valen para la siguiente canción y duran hasta una victoria. Se pueden usar varios a la vez, también iguales.
- Siguen en el inventario, marcados «en uso», hasta que se aprovecha su efecto.
- **Tres en uso a la vez, como mucho** (las cartas no cuentan).
- Se puede tirar un objeto, también en uso: se pierde su efecto, y pregunta antes.
- Los de los nodos son únicos: no vuelven a salir. Por eso deben venderse a buen precio.
- Se guarda todo al cerrar: los que se tienen, los usados y los que están en uso. Gaster los comprará y venderá más adelante.

**EXP** = segundos × multiplicador: ×0,5 con dificultad 1, ×1 con 5 y ×1,5 con 10. Repetir da menos, y el remix cuenta aparte.

| Dificultad | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|
| Multiplicador | 0,5 | 0,625 | 0,75 | 0,875 | 1 | 1,1 | 1,2 | 1,3 | 1,4 | 1,5 |

**Al abrir el juego**, BF empieza en el nodo donde se quedó.

**El Freeplay no cambia**: ni cartas, ni EXP, ni objetos.

## W1

| # | Nodo | Canción | Dif. | EXP | Estrellas | Premio por todas |
|---|---|---|---|---|---|---|
| 1 | `w1-2` (casa) | Lo-Fight | 1 | 57 | 2: normal · remix | Camino secreto a Parish |
| | | + Lo-Fight Erect (remix) | 3 | 146 | | |
| 2 | `w1-1` (amarillo) | Parish | 2 | 68 | 1: normal | - |
| 3 | `w1-3` (amarillo) | Poems n' Thorns | 2 | 87 | 1: normal | - |
| 4 | `w1-4` (amarillo) | Miku | 1 | 110 | 1: normal | - |
| 5 | `w1-5` (amarillo con tierra) | Chocolate Milk | 2 | 100 | 2: normal · remix | Objeto: Sunky's Cereal |
| | | + Vanilla Milk (remix) | 4 | 170 | | |
| 6 | `w1-6` (amarillo) | World Is Mine | 2 | 161 | 1: normal | - |
| 7 | `castillo-final` (castillo) | Let There Be Light | 3 | 230 | 1: normal | - |
| 8 | `w1-7` (casa) | Ursed | 3 | 125 | 1: normal | - |
| 9 | `w1-8` (rojo) | Bad Day | 5 | 202 | 3: normal · encontrar la llave · más del 80 % | Camino secreto a High School Conflict; superarla abre W2 |
| 10 | `w1-9` (amarillo) | High School Conflict | 2 | 73 | 1: normal | - |
| 11 | `castillo-islote` (castillo) | Red Terror | 3 | 197 | 2: normal · menos de 30 misses | Objeto: Tarnished Oil |

En total, 16 estrellas y 1.726 EXP la primera vez. El interruptor amarillo no lleva canción ni estrella.

Objetos: **Sunky's Cereal** (un uso; cura el 2 % de la vida cada segundo), **Tarnished Oil** (un uso; +35 % de vida ganada al cantar) y
**1-Up** (su ejemplo: al morir, sigue con media vida).

## Los objetos en canciones especiales

Un objeto usado siempre hace algo, pero no borra la gracia de la canción. Donde uno no se cura, se reparte así: el **cereal** devuelve **una vida
entera** a lo largo de la canción (hasta el doble de margen) y el **aceite**, **media vida** si se acierta todo.

| Canción | Cómo es su vida | 1-Up | Sunky's Cereal | Tarnished Oil |
|---|---|---|---|---|
| Normales | Barra | Vuelve a la mitad | 2 % por segundo | Cada nota cura más |
| SteamUnlocked | 5 corazones; las notas curan | 2,5 corazones | 1 corazón cada 10 s (el mismo 2 %) | Cada nota cura más |
| Ursed | 3 corazones; no se cura | 1,5 corazones | Medio corazón cada 28 s | Medio corazón cada 110 aciertos |
| Hakurei II | 7 estrellas; solo curan las notas de poder | 5 estrellas | 1 estrella cada 69 s | 1 estrella cada 535 aciertos |
| Godspeed | Barra que solo baja (unos 28 fallos) | Vuelve a la mitad | 0,27 % por segundo (unos 28 fallos más) | 1 % cada 24 aciertos |
| Prey, Mario Sing and Game Rythm 9 | Anillos | 10 anillos | 1 anillo cada 5 s | Más anillos por nota |

- **Ataques que matan de un golpe** (láseres, balas de Dictator, las 15 ventanas de Fatality): el 1-Up también salva, con 2 s de invulnerabilidad.
  Si se lleva la carta café, actúa ella antes y el 1-Up se guarda.
- **Tramos en los que la vida no puede subir** (Akage, de 60 a 70 s): se respetan; el cereal se para ese rato.
- **Varios iguales**: los que curan se suman; los 1-Up salvan de uno en uno.

## Precios

- **Únicos** (de los nodos): se venden por **el doble de la EXP que da su nodo** la primera vez, con el remix. Cuanto más difícil el nodo, más vale.
  Sunky's Cereal, **540**; Tarnished Oil, **390**. Los dos juntos son más de la mitad de la EXP de W1 (1.726).
- **De tienda** (1-Up): comprar, **450**; vender, **75** (para que no se gane dinero revendiendo).
- Vender un único es para siempre: Gaster no lo revende, y pregunta antes.
- Para comparar: la segunda ranura de cartas cuesta 3.000. Con la fórmula nueva, las 155 canciones dan unos 32.250 EXP la primera vez
  (`.claude/maquetas-w1/economia.py`, con sus dificultades de W1 y las de hoy en las demás).

## El castillo de W1: el danmaku

Lo que pidió (19/12): fuera los jefes nuestros. Las jugables, los enemigos, los jefes y los patrones salen de **`touhou-tales`** (*Touhou ～ Tales of
Danmaku*, de Nyux, MIT; en `D:/fnf-mods/touhou-tales`). Ya no se juega con BF: al entrar se elige entre **Reimu y Marisa**, cada una con su velocidad, su
disparo en cada nivel de poder y su bomba. Los fondos, también los suyos, con su dibujo tal cual y **el color del mundo, siempre oscuro**. Las skins se
compran en la tienda de Gaster.

**Cuándo sale**: al darle a PLAY en el menú previo, solo la primera vez. Al ganar empieza Let There Be Light. Después se repite desde EXTRAS.
Hay que ganarlo: no se puede saltar. No da estrella, y los objetos y las cartas no cuentan en él. Los ocho jefes viejos salen del juego.

**El nivel**, «Meadow of Harmony», unos 2 minutos:

| Parte | Dura | Qué sale |
|---|---|---|
| 1 | 9 s | Hadas que bajan y giran hacia dentro, con abanicos apuntados; una verde suelta una bomba |
| 2 | 12 s | Mandrágoras (a los 3 s gritan: anillo de 20 balas y onda) y hadas en diagonal con ráfagas |
| 3 | 12 s | Polillas que entran por abajo y sueltan un anillo, y un hada de burbujas |
| 4 | 12 s | Todas a la vez, con los anillos de puntas |
| Diálogo | 9 s | Tres frases con retratos, distintas con Reimu y con Marisa |
| **Daiyousei** | hasta 30 s | Dobles espirales verdes y amarillas, y girasoles |
| Su carta | hasta 35 s | Fairy Sign «Daiyousei's Vernal Storm»: girasoles que rebotan, anillos verdes y orbes que se paran y apuntan |

- Campo: `stage3_bg` de touhou-tales en verde oscuro (tono 112, saturación 0,62, su misma luz). En la carta, las flores de Daiyousei sin tocar. El marco
  del panel, también en verde.
- Música: Lunate Elf, de su copia de Touhou 6 (es el nivel de Daiyousei allí).
- touhou-tales tiene hechos cinco jefes: Rumia, Daiyousei, Cirno, Mystia y Meiling. Los otros cuatro quedan libres para los demás mundos.

**Reimu y Marisa** (posiciones y números de touhou-tales, salvo los láseres):

| | Reimu | Marisa |
|---|---|---|
| Velocidad (con FOCUS) | 150 (60) | 180 (70) |
| De frente | Dos amuletos, 25 de daño por segundo | Dos estrellas, 25 por segundo |
| Por punto de poder (hasta 4) | Un orbe yin-yang con amuletos que persiguen | Un hakkero con un láser recto |
| Con FOCUS | Los orbes se juntan y persiguen más | Los láseres se ponen en fila delante |
| Daño por segundo, de 1.00 a 4.00 | De 27,5 a 35 | De 30 a 45 (láser a 0,4; allí es 0,25 y apenas se notaría) |
| Bomba | Fantasy Seal: 12 sellos que giran y buscan solos, 240 de daño | Master Spark: 4 s de rayo, hasta 200 si se apunta; la frena a 0,3 |

**Elegir personaje**: izquierda y derecha cambian de personaje; arriba y abajo, de skin; ESC vuelve al menú previo. Se ve cómo dispara. Recuerda la
última elección, y sale también al jugar desde EXTRAS. Una skin bloqueada va en gris con candado y «Sold by Gaster», y no deja empezar.

**Skins**: solo cambian el aspecto. touhou-tales trae dos más para cada una; los retratos se recolorean a juego (los suyos no cambian). Cada
tienda de Gaster vende una, a **750 EXP**, comprada para siempre: Reimu azul en W3, Marisa morada en W5, Marisa verde en W6 y Reimu verde en W8. Con una por
tienda caben en el cuadro de hoy, junto a CARD SLOT y 1-UP.

## Lo que he supuesto en las maquetas

- Inventario de 8 objetos, como en Undertale, con USE y DROP. Con tres en uso, USE avisa y no hace nada.
- Un 1-Up que no ha hecho falta al ganar sigue en uso para la siguiente canción. Si se pierde, vuelve entero para el reintento.
- Si el inventario está lleno, el objeto del nodo espera allí.
- La dificultad va en cuadritos y no en las estrellas del Freeplay, para no confundirlas con las de las misiones.
- Con el remix bloqueado se ven su portada y sus datos, en gris.
- En una canción de una estrella, el cuadro de misiones solo lleva esa, centrada.

## Decidido el 19/12

Tarnished Oil a **+35 %**, los precios de arriba, la tienda entera ya (skins, 1-Up y vender), su partida de cero con copia de la de ahora, los ocho jefes
viejos fuera, el danmaku sin saltar y las canciones de W1 en Freeplay al llegar a su nodo (los remixes, al superar la normal).

## Consecuencias que hay que tener en cuenta

- **La tubería de la Warp Zone y el interruptor amarillo** solo se alcanzan andando por Parish: quedan detrás del remix de Lo-Fight.
- **Canciones movidas**: Parish estaba en W2 (`w2-2`) y Bad Day en W10 (`w10-3`) en `PROPUESTA_MUNDOS.md`; quedan dos huecos allí, y sin
  nodo Your Reality y Spoken-For, que estaban en W1.

## Qué había que programar (hecho)

- Estrellas por nodo en el JSON del mundo (misiones y premio), su progreso en la partida y el editor. Hoy `unlocks` abre todo al ganar.
- Guardar los misses: hoy la partida solo tiene puntuación y precisión.
- El menú previo, entre `enterNode` y `startLevel`, y la canción remix del nodo.
- Objetos: datos, partida, pestaña del inventario y efectos. Las canciones con vida propia (Ursed, en corazones) van por la tabla de arriba, como las
  cartas (`backend/CardLife.hx`).
- EXP: `SongRewards.firstXP` por el multiplicador, y la lista de las ya dadas por canción y no por nodo.
- Danmaku: el campo, las balas, las pausas y el final ya están (`DanmakuState`, que ya usa lo de touhou-tales). Faltan Reimu y Marisa con sus opciones y
  bombas, la elección, los retratos con diálogo, la onda de las mandrágoras, Daiyousei con sus patrones y las skins en `items.json`.
- Posición: ya se guarda (`savePosition`), pero `MainMenuState.open` llama a `OverworldState.reset()` sin `restorePosition()`.
- Freeplay: `lockedSongs` para los remixes (ver `PROPUESTA_MUNDOS.md`), y las dificultades nuevas de W1 en `data/freeplay.json`.
