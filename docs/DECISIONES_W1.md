# Decisiones que tomó Claude al programar el W1 nuevo

> 19/12/2026, trabajando solo. Todo lo de aquí **lo decidí yo, sin preguntarte**: si algo no te gusta, dime el número y lo cambio. Lo que decidiste tú está en
> `history/DECISIONS.md`.

Las marcadas con **★** son las que más se notan al jugar: mira esas primero.

## Danmaku

| # | Qué decidí | Por qué | Si lo quieres de otra forma |
|---|---|---|---|
| 1 ★ | El nivel dura **unos 2 minutos**: 51 s de oleadas, un diálogo y Daiyousei con dos fases (30 s y 35 s). La segunda es su carta, «Daiyousei's Vernal Storm» | Es lo que cabe antes de una canción de 5 minutos | Oleadas y fases, en `data/danmaku/castle1.json` |
| 2 ★ | Daiyousei tiene **420 y 380 de vida**. Si se acaba el tiempo de una fase, pasa a la siguiente sin dar el bono | En su juego tiene 325, pero aquí disparas más. Con más vida, el bot siempre acababa por tiempo | `hp` y `time` en el mismo archivo |
| 3 ★ | Empiezas con **3 vidas y 3 bombas** (5 como mucho). Al perderlas todas se repite el nivel **entero**, sin continuar desde la jefa | Es lo que hacía el danmaku de antes | Se puede poner un punto de control en la jefa |
| 4 | Sale una vida extra al acabar la primera fase, y cada hada verde suelta una bomba | Para que la carta no se haga cuesta arriba | `drops` en `castle1.json` y `DROPS` en `DmEnemy` |
| 5 | El diálogo espera a que pulses disparar o ENTER en cada línea (la primera vez completa el texto) | Así se puede leer. Los textos los escribí yo | `dialogue` en `castle1.json` |
| 6 | En el game over hay tres opciones: RESTART, **CHANGE CHARACTER** y BACK TO MAP | Para probar con la otra sin salir al mapa | — |
| 7 | Chocar con un enemigo también quita una vida | Como en Touhou | — |
| 8 | Reimu empieza elegida la primera vez; después, la última que usaste, con su traje | — | — |
| 9 | Al volver de la pantalla de elegir se abre otra vez el menú previo de la canción | Para no perderte si solo querías mirar | — |
| 10 | **Borré del juego** los ocho jefes viejos con sus dibujos, músicas y el script que los pintaba, y sus récords se quedan sin usar | Pediste quitarlos | Están en git, commit `1d36b3b` |
| 11 | Las tres visiones de EXTRAS en el menú principal son ahora del danmaku nuevo | Enseñaban a los jefes borrados | `tools/build_menu_art.py --visions` |

## Estrellas y menú previo

| # | Qué decidí | Por qué | Si lo quieres de otra forma |
|---|---|---|---|
| 12 ★ | Las misiones que no son el remix (precisión, fallos, llave) **solo cuentan en la versión normal** | Si no, el remix más fácil serviría de atajo | Una línea en `takeStars` · **Cambiada el 21/12/2026: valen también en el remix.** |
| 13 | La estrella de la llave de Bad Day vale si tienes la llave **al acabar** la canción, aunque la sacaras en otro intento | Dijiste que no hace falta sacarlas en el mismo intento | — |
| 14 | «Menos de 30 fallos» es 29 o menos, y «más del 80 %» es estrictamente más | Es lo que dicen los textos | — |
| 15 | La EXP va **por canción**, no por nodo: si una canción estuviera en dos nodos, solo da la entera una vez | El remix tenía que contar aparte | — |
| 16 | Una canción sin dificultad puesta multiplica por 1 | — | `data/freeplay.json` |
| 17 | Las estrellas nuevas salen una a una con el sonido de la pluma, **antes** de que crezcan los caminos | Para que se vea por qué se abre | — |
| 18 | En el marco de abajo de W1 solo pone CLEARED: el contador SECRETS no cabe con el nombre del mundo | Se montaba encima | Acortar el nombre del mundo |
| 19 | El nombre de los castillos de W1 pasa a ser el de su canción (antes, Grass Castle e Islet Castle) | Te lo dije en el plan y no pusiste pegas | Campo Nombre del editor |
| 20 | Pulsar **R dos veces** en el mapa borra las estrellas del mundo, pero **no** vuelve a dar los objetos únicos ni la EXP entera | Si no, se podrían vender sin fin | — · **Cambiada el 21/12/2026: el R dos veces ya no existe.** |

## Objetos

| # | Qué decidí | Por qué | Si lo quieres de otra forma |
|---|---|---|---|
| 21 ★ | Un objeto **en uso no se puede guardar** otra vez: solo tirar | Dijiste «se puede tirar, también en uso», y así la elección pesa | Se puede añadir «quitar» |
| 22 ★ | **Al perder no se gasta nada.** Al ganar se gastan el cereal y el aceite; el 1-Up solo si te salvó (si no, sigue en uso) | «Duran hasta una victoria» y «siguen hasta que se aprovecha su efecto» | `Items.songWon` |
| 23 ★ | El **1-Up** deja con media vida y 2 segundos sin poder morir. Suena el «extend» de Touhou 11 | Sin esos 2 s, muchas canciones te mataban otra vez al momento | `ITEM_SHIELD` en `PlayState` |
| 24 | El 1-Up no salva si pulsas RESET ni hace nada en modo práctica. Si llevas la carta café, actúa ella primero y el 1-Up se guarda | Para no malgastarlo | — |
| 25 | Sunky's Cereal cura un 2 % de la barra cada segundo | Es lento: no salva de una mala racha, pero se nota | `CEREAL_HEAL` en `Items` |
| 26 | Dos iguales en uso se suman | Pediste poder usar varios iguales | — |
| 27 | Al usar pregunta con el corazón en YES; al tirar, en NO | Tirar no tiene vuelta atrás | — |
| 28 | Si el inventario está lleno al ganar un objeto, avisa una vez («Your pockets are full!») y te lo da al volver a pisar su nodo con sitio | No se puede perder un objeto único por eso | — |
| 29 | Durante la canción, los objetos en uso salen abajo a la izquierda junto a las cartas, 4 s al empezar y otra vez cuando actúan | Igual que las cartas | — |
| 30 | El inventario tiene dos páginas, ITEMS y CARDS. No se puede abrir desde el menú previo | Ya se ven ahí los que llevas | — |
| 31 | En las canciones con vida propia, el aceite cuenta los aciertos de flechas sueltas, no las largas | Con las largas se llenaba solo | — |
| 32 | Con el modo práctica o botplay desde el mapa no se gana ninguna estrella **ni se gasta ningún objeto**, y los fallos no se apuntan | Es lo que ya pasaba con el nivel y la EXP | — |

## Tienda de Gaster

| # | Qué decidí | Por qué | Si lo quieres de otra forma |
|---|---|---|---|
| 33 | El 1-Up está siempre a la venta, en las cuatro tiendas. Si no hay sitio, Gaster lo dice y no cobra | — | `STOCK` en `tools/ports/gaster_shop.py` |
| 34 ★ | Un traje por tienda: Reimu azul en **W3**, Marisa morada en **W5**, Marisa verde en **W6** y Reimu verde en **W8** | Así hay un motivo para visitar cada una | `shop` en `data/gaster_shop/items.json` |
| 35 | Vender pide ENTER dos veces, y se puede vender un objeto en uso | No hay vuelta atrás | — |
| 36 | La caja crece un poco con la lista abierta y lo elegido se ve dibujado a la derecha | No cabían cinco filas | — |
| 37 | Las frases nuevas de Gaster (sin sitio, nada que vender, vendido) las escribí yo | — | `items.json` |

## Partida, Freeplay y editor

| # | Qué decidí | Por qué | Si lo quieres de otra forma |
|---|---|---|---|
| 38 ★ | `partida-nueva.bat` **no borra** los récords, los logros, los códigos, las opciones ni que ya viste la intro. Sí borra mapa, estrellas, EXP, cartas, objetos, tienda, tutorial y danmaku. **No lo he ejecutado yo**: tu partida sigue como la dejaste | Empezar de cero es del modo historia | `STORY_FIELDS` en `ProgressSetter` · **Cambiada el 21/12/2026: ahora lo borra todo menos las opciones.** |
| 39 | Con una partida nueva, en Freeplay salen como «? ? ?» doce de las trece canciones de W1 (Lo-Fight, la primera, está abierta). Un nodo cuenta como alcanzado cuando su camino está abierto, aunque no lo hayas pisado | Lo pediste así | — |
| 40 | En el editor, las estrellas se escriben en una línea: `remix vanilla-milk, objeto sunky_cereal` | Ocupa poco y se copia fácil | — |
| 41 | Los demás mundos siguen con sus canciones de prueba: menú previo con una estrella y sin premio | Se diseñan después | — |
