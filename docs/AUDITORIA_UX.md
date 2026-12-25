# Auditoría de UX y UI del juego (25/12/2026)

> Estado: **decidida por él y programada el 25/12/2026** (qué eligió, bajo la tabla de la sección 1). Pedida en `PLAN_SUPER.md`, sección 8. Mismo método que la del danmaku (`AUDITORIA_UX_DANMAKU.md`): recorrer las pantallas con capturas, y
> los problemas por gravedad. El danmaku no se repite: ya tiene la suya, hecha y programada. Lo que cambie dibujos lleva maqueta antes.

Pantallas miradas: mapa, menú previo, inventario con sus cinco páginas, lista de niveles, las dieciséis hojas de los tutoriales, las cuatro tiendas, canciones con tres objetos, carta y maldiciones (scroll arriba, abajo y al centro), Freeplay,
logros, códigos, créditos, opciones y menú principal.

## 1. Para decidir

Gravedad: **A**lta (frustra o engaña) · **M**edia (confunde o desentona) · **B**aja (pulido).

| # | Gravedad | Qué pasa | Qué propongo |
|---|---|---|---|
| U1 | A | **Hay misiones imposibles con lo que llevas y nadie lo dice.** Con la carta morada, «acabar con más del 50 % de vida» (7 canciones); con Curse of the Beggar, las que piden un objeto (5); con la carta roja robada, la de Your Demise; con Curse of the Injured, «no bajar de X %» | En el menú previo, bajo la misión, un renglón pequeño: «Not with the Purple Card on.», «Not with your pockets sewn shut.». No cambia ninguna regla |
| U2 | A | **Objetos que se gastan sin hacer nada**: Energy Drink, Lasagna o Popcorn con la carta morada; Task Manager con la café; Cirno's 9 con la roja; Rosary con la azul | Al ponerlos en el inventario, un aviso: «Your card already does this.» o «Your health can't go that high.». Se pueden poner igual |
| U3 | M | **Los primeros cinco segundos van cargados**: rótulo de la canción (derecha), carta y objetos (abajo a la izquierda) y nombres de las maldiciones (abajo a la derecha), con notas ya cayendo en algunas | Las maldiciones, solo con su dibujo y en la misma fila que la carta y los objetos. Sus nombres ya están en el menú previo y en el inventario |
| U4 | M | **Esquina de abajo a la derecha**: la lista de maldiciones, el Pet Rock, el gato de Catnip y, en algunas canciones, el dibujo del propio mod caen en el mismo sitio (en Hito Mania la piedra tapa los ojos) | Con U3 se va la lista. La piedra y el gato, encima de la fila de objetos, a la izquierda |
| U5 | M | **Opciones es la única pantalla principal con el aspecto de Psych** (fondo morado y letra de siempre), entre un menú, un Freeplay, unos logros y unos créditos propios | Pasarla al estilo de Hakurei II, como el Freeplay. Con maqueta antes |
| U6 | M | En el menú previo, los dibujos de las maldiciones salen **pegados a BACK**, sin nada que diga qué son | Una fila más arriba, «Curses», junto a Mechanics, con sus dibujos |
| U7 | M | **Curse of the Blind dice «No HUD. Only the arrows.»**, pero se siguen viendo la carta, los objetos, los anillos del Old Ring y la piedra | Esconderlos también. O cambiar el texto: «No health bar.» |
| U8 | B | La lista de niveles usa letra de 16 px en cabeceras, notas y resumen: en su portátil se lee justa | Subirla a 20 o 24 donde quepa |
| U9 | B | Los avisos de Machine Love, Broken Reality, las hojas de dibujo y el alma amarilla dicen SPACE aunque se haya cambiado la tecla de esquivar o se juegue con mando | Que lean la tecla puesta, como ya hacen Termination, Trick or Trouble y Rempalago |
| U10 | B | En HELP, los tutoriales que no han salido son «- - -» y «You haven't seen this one yet.»: no se sabe qué hay que hacer para verlos | Dejarlo (es un secreto) o una pista de una frase |

**Lo que eligió (25/12/2026).** Programado: U2 (avisar, sin prohibir), U4 (a la izquierda), U6 (fila «Curses»), U7 (Blind lo esconde todo), U8 (letra a 24 donde cabe) y U9 (la tecla puesta). Se quedan como están: U1 (que lo descubra el jugador), U3, U5 y U10.

## 2. Arreglado de paso (eran fallos, no decisiones)

- La página CURSES decía que **Gaster quita cualquier maldición**; desde las cuatro tiendas solo quita una. Ahora nombra a quien la quita solo si ya se le conoce, y si no, «Someone out there can lift it.».
- Los avisos de los bolsillos cosidos mandaban a «la tienda», y hay cuatro.
- Las letras de las 6 teclas salían a distinta altura.
- Al acabar el Starman, el icono de BF perdía el verde del veneno.

## 3. Lo que está bien y no hace falta tocar

- Las teclas son las mismas en todas las pantallas del mapa y en los menús (SPACE o ENTER, y BACKSPACE o ESC), y los tutoriales las leen de Opciones.
- Cuando no se puede hacer algo, casi siempre se dice por qué: hueco de carta, bolsillos llenos, star power que falta, quién quita cada maldición.
- La tienda enseña sola que se puede rezar: PRAY aparece con la primera maldición, y al entrar el dueño lo comenta.
- Las barras de mecánicas se leen igual en scroll arriba, abajo y al centro, y no tapan las flechas.
