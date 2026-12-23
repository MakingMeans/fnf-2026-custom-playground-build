# Plan del arte con GPT (21/12/2026)

GPT le hizo a Remilia unos sprites y unos retratos que le gustaron. Con eso cambia el plan: **GPT dibuja los personajes del danmaku** y yo los
reduzco, limpio y meto en el juego. Sustituye a los dibujos míos del punto 30 de `PLAN_CORRECCIONES_W1_W3.md` (maquetas 16b y 16c). Las
referencias que tiene que mirar GPT salen de sus copias de Touhou (scripts en `.claude/maquetas-correcciones-w1-w3/jefas/`), y los resultados van a
`.claude/prompt-gpt-personajes/resultados/` (local).

**Orden (decisión suya):** 1) Remilia, completa; 2) Reimu y Marisa, todo lo suyo; 3) las jefas que él elija de la lista de abajo; 4) **después**, y
solo después de los personajes, los fondos; 5) un zip nuevo con todo para GPT. Programarlo en el juego va aparte, cuando él lo diga.

## Estado (22/12/2026): lo que ha llegado

**Por ahora se usan solo los sprites de combate y los proyectiles** (decisión suya, 22/12/2026). Los retratos y el arte de spell card **los debe él**.
Combate y proyectiles **ya están limpios y reducidos a 1x** (22/12) y **los proyectiles tienen ya su animación** (23/12, vista y aprobada por él); nada está metido en el juego.

Sus originales, en `C:\Users\david\Downloads\spr` (no se tocan). Copias ordenadas en `.claude/prompt-gpt-personajes/resultados/`: una carpeta por
personaje (`01_remilia` … `20_meiling`) con `combate/`, `proyectiles/` y `aparte/` (retratos y spells); `LEEME.md` dice de qué archivo sale cada
copia. **Lo que se meterá en el juego es `limpio/`**: las mismas hojas a tamaño real, con fondo transparente y la misma colocación (jefas 384x48,
jugadoras 384x96). Láminas en `resultados/_laminas/` (`lamina-combate.png`, `lamina-proyectiles.png`, `lamina-combate-fotogramas.png` y
`lamina-antes-despues.png`), y el antes y después de cada personaje en `_laminas/fichas/`.

| Personaje | Combate | Proyectiles | Retratos | Spell card |
|---|---|---|---|---|
| Remilia | sí | sí | sí (sin limpiar) | sí |
| Reimu, normal | sí | sí (valen para todos sus trajes) | sí (8 caras) | sí |
| Reimu, Kourindou | sí | | sí (8 caras) | sí |
| Reimu, PC-98 | sí | | falta | falta |
| Marisa, normal | sí | sí (valen para todos sus trajes) | sí (8 caras) | sí |
| Marisa, PC-98 | sí | | falta | falta |
| Marisa, Kourindou | falta | | falta | falta |
| Guerra lunar (las dos) | falta | | falta | falta |
| Sanae, Cirno | sí | sí | sí | sí |
| Suwako | sí | sí | sí | falta |
| Koishi, Satori, Sakuya, Flandre, Mokou, Youmu, Utsuho, Rin, Yuyuko, Kaguya, Aya, Nitori, Alice, Meiling | sí | sí | faltan | faltan |

**Técnica (combate y proyectiles).** Menos Remilia, todo está en bloques exactos, con magenta `#FF00FF` puro, sin suavizado ni halos, y se reduce sin
perder un píxel:

- Combate: bloques de 6x6 (no los 8x8 pedidos, da igual), en celdas de 48x48 que ningún fotograma pisa. Jefas, 8 fotogramas (4 quieta de frente y
  4 moviéndose a la derecha); jugadoras, 12 (8 quieta de espaldas y 4 inclinadas a la izquierda). El dibujo mide de 39 a 45 px de alto en todos.
- Proyectiles: bloques de 10x10 (8x8 los de Reimu y Marisa). Están todas las piezas pedidas, a su tamaño. El Master Spark sale 94x48, 82x32 y 94x48
  (se pidió 96 de ancho) y las tres piezas encajan sin costura. La burbuja de Nitori es la única pieza semitransparente: conservar su alfa al limpiar.
- **Remilia** llegó borrosa (RGB, unos 180.000 colores y fondo casi magenta), pero tiene una rejilla de 9 px: reducida con ella sale a unos 43 px de
  alto, como las demás.

**Sus respuestas (22/12):** la Reimu normal es la de siempre y la de volantes es su traje de Kourindou; los trajes de PC-98, **por ahora con lo que
hay** (son casi un cambio de color); las imperfecciones de píxel **las limpio yo**, dejándolo todo uniforme y sin cambios grandes; y los tres detalles
flojos también, porque a GPT no le quedan tokens.

**Arreglado y decidido por mí:**

- Remilia: reducida a 48, ojos simétricos, contorno de 1 px, zapatos; las cuatro poses quietas comparten cabeza y cuerpo
  (cambian las alas), las cuatro de movimiento igual, y lleva el mismo balanceo que las otras jefas (el original no lo tenía).
- **Su revisión (22/12):** se queda con este estilo y pidió que la mano de Remilia se notara (ahora es un puño con pulgar y contorno) y **quitar la
  boca a todos los sprites de combate**: hecho en Remilia y en las otras 17 jefas, en sus ocho fotogramas; las jugadoras van de espaldas. Vio las
  dos pruebas con el segundo ojo de Remilia al moverse y **se queda sin él**: **Remilia está aprobada** como está.
- Reimu (22/12): **sin mano en el gohei**, como la dibujó GPT. En el traje de PC-98 pidió definir mejor las líneas de la falda: redibujados los
  pliegues en las 12 poses, sin tocar la silueta (`_laminas/reimu-falda.png`). Los trajes normal y de Kourindou, sin cambios. **Reimu está aprobada.**
- Marisa (22/12): todo bien menos una raya amarilla bajo el pelo en el traje de PC-98. Quitada en las 12 poses: debajo va lo que lleva el traje
  normal (vestido, mangas y delantal), en los colores de PC-98 (`_laminas/marisa-raya.png`). El traje normal, sin cambios. **Marisa está aprobada.**
- Sanae (22/12): **aprobada** tal como estaba (sin boca, lo demás de GPT). Le enseñé que en las poses quietas el palo del gohei no llega a la
  mano (`_laminas/sanae-gohei.png`) y prefirió dejarlo.
- Cirno (22/12): quieta se la veía «muy frentona». En las cuatro poses quietas, cada ojo entra 1 px hacia el centro (quedan 4 px de piel
  entre ellos en vez de 6); las poses en movimiento, sin cambios (`_laminas/cirno-ojos.png`). Después pidió el ojo derecho igual que el izquierdo: rehecho en
  espejo (brillo y párpado incluidos) en las cuatro poses quietas. **Cirno está aprobada**; si luego ve algo, habrá una segunda revisión.
- Suwako (22/12): en la segunda pose quieta la línea de la cintura salía cortada (un trazo suelto en mitad del morado). Cerrada de lado a
  lado, como en las otras (`_laminas/suwako-cintura.png`). El sombrero con los ojos cerrados en la tercera pose es su parpadeo. **Suwako está aprobada.**
- Koishi (22/12): en las poses quietas, los dos ojos iguales (el izquierdo, como el derecho, que se veía más abierto) y rubor en las dos
  mejillas; en la pose 6, fuera un píxel amarillo suelto de la falda (`_laminas/koishi-arreglos.png`). **Koishi está aprobada.**
- Satori (22/12): en las poses quietas, la cintura era un revoltijo de colores sueltos; ahora es blusa azul claro, el cordón amarillo seguido
  bajo el tercer ojo y la falda. En las poses en movimiento, tapado un agujero de un píxel en el pelo (`_laminas/satori-arreglos.png`). **Satori está aprobada.**
- Sakuya (22/12): los cuchillos de la mano tenían los mismos lilas que el pelo y parecían un mechón; ahora van en blanco y azul acero, los
  colores de los que lanza, en las ocho poses. En las quietas 2 y 3 las piernas se juntaban en una mancha: cada pierna va entera y separada,
  con la misma postura (`_laminas/sakuya-arreglos.png`). **Sakuya está aprobada.**
- Flandre (22/12): pidió corregir solo la cintura, que cambiaba de una pose a otra (línea cortada, sin línea, raya rosa). Ahora es igual en
  las ocho: chaleco, una línea oscura de lado a lado y la falda (`_laminas/flandre-cintura.png`). La varita oscura de la mano y el punto
  naranja del flequillo, que le enseñé, se quedan como están. **Flandre está aprobada.**
- Mokou (22/12): pidió el lazo, el ojo y los brazos. Lazo derecho sin el píxel hueco (poses quietas) y blanco del ojo derecho de dos
  píxeles, como el izquierdo (poses en movimiento). Brazos: los rehíce a mi manera (un solo brazo con manga hasta el hombro y sin el
  bulto blanco de la cadera) y **no lo quiso: los brazos se quedan como los de GPT**. Sí pidió revisar la animación del brazo derecho
  en movimiento: el antebrazo no cambiaba, pero la manga y el trozo que cuelga debajo eran distintos en cada pose (blanco, más pequeño,
  color piel, casi nada) y parpadeaban; ahora son los de la pose 5 en las cuatro (`_laminas/mokou-arreglos.png`,
  `_laminas/mokou-brazo-mov.gif`). Sin tocar: en las quietas el brazo cambia de forma en la pose 2, y los talismanes del pantalón y los
  pies tiemblan entre poses. **Mokou está aprobada.**
- Youmu (22/12): de las tres cosas que le enseñé solo quiso los pies. En las poses quietas los zapatos cambiaban (tres brillos blancos
  en la 1 y la 3, descolocados en la 2, lisos en la 4); ahora las cuatro llevan las piernas, los calcetines y los zapatos de la 1
  (`_laminas/youmu-pies.png`, `_laminas/youmu-pies.gif`). Después pidió también los de las poses en movimiento: las piernas cambiaban
  de sitio y de forma en cada pose (en la 6, tres píxeles más adelante), y ahora las cuatro llevan las de la pose 8; para que encajaran
  bajé una fila el borde de la falda en la 6 y dos píxeles en la 7. Se quedan como están la raya oscura del pelo que engorda en la
  pose 8 y los dos píxeles lilas de la manga de la pose 6. Con los pies dijo «y listo»: **Youmu está aprobada**, aunque esos pies en
  movimiento los vio después de decirlo.
- **Utsuho**: le enseñé cuatro dudas (`_laminas/utsuho-detalles.png`): las piernas y el anillo amarillo del pie cambian de una pose
  quieta a otra, la cintura y el borde de la falda bailan un píxel, el pie gris cambia de forma en las poses en movimiento (y en la
  última es más corto) y hay un hueco de un píxel en el ala derecha de la pose 3. Eligió **dejarla como está**: solo sin boca, y
  **aprobada**.
- **Rin**: la más limpia hasta ahora (en las poses quietas solo se mueven las colas, las trenzas y los espíritus). Única duda
  (`_laminas/rin-detalles.png`): el ojo derecho no es el espejo del izquierdo. Eligió **dejarla como está**: solo sin boca, y **aprobada**.
- **Yuyuko**: el kimono ondea entero en cada pose (animación). Tres dudas (`_laminas/yuyuko-detalles.png`): los pies de las poses
  quietas 2 y 3 quedan torcidos, la raya malva del borde de las mangas aparece y desaparece y los pies cambian también en movimiento.
  Eligió **dejarla como está** (sin boca y sin la mancha morada del gorro, que ya estaba quitada): **aprobada**.
- **Kaguya**: el cuerpo se mueve entero (la falda sube y baja). Arregladas las dos dudas, 14 píxeles (`_laminas/kaguya-arreglos.png`
  y `.gif`): el tercer lazo de la blusa de la pose quieta 2, que era una «∩», es una barra como en las otras tres; y el dibujo dorado
  de la izquierda de la falda en la pose 6, que eran rayas sueltas, es el mismo símbolo que en las otras tres en movimiento. Lo pidió
  a prueba («si no me gusta dejo el de ahora») y le gustó: **aprobada**. La hoja de antes sigue en
  `_laminas/respaldo/kaguya_combate_antes.png`.
- **Aya**: quieta, muy limpia. Tres dudas (`_laminas/aya-detalles.png`): las piernas y los zapatos cambian de forma en cada pose
  en movimiento, un píxel de piel suelto junto a la cámara (quieta) y tres píxeles de la correa que cambian de color (en movimiento).
  Eligió **dejarla como está**: solo sin boca, y **aprobada**.
- **Nitori**: quieta, muy limpia; la llave del pecho se balancea a propósito. Pidió arreglar las dos dudas
  (`_laminas/nitori-arreglos.png` y `.gif`): las piernas cambiaban de forma en cada pose en movimiento y ahora las cuatro llevan las
  de la pose 7 (93 píxeles en las poses 5, 6 y 8), y quitado un píxel azul claro suelto junto a la llave en las poses quietas 2 y 4.
  La hoja de antes, en `_laminas/respaldo/nitori_combate_antes.png`. Le vale: **aprobada**.
- **Alice**: quieta, limpia, y la muñeca es idéntica en las ocho poses (solo flota). Le enseñé dos dudas al moverse
  (`_laminas/alice-detalles.png`): las piernas cambian de forma en cada pose y el contorno de debajo de la falda es una fila más gordo
  en las poses 5 y 8. Dijo que está bien: **se queda como está**, solo sin boca, y **aprobada**.
- **Meiling** (la última): bastante limpia; el pelo y la falda ondean. Pidió arreglar las dos dudas (`_laminas/meiling-arreglos.png`),
  cinco píxeles en total y sin cambiar la silueta: en movimiento, el azul del borde del pantalón (pose 6) pasa a blanco y el azul y el
  dorado del vestido (pose 7) pasan a lila y verde, como los lleva la pose 5; quieta, los dos verdes de debajo del borde blanco de la
  falda (pose 3) pasan a blanco, como en la pose 2. La hoja de antes, en `_laminas/respaldo/meiling_combate_antes.png`.
- **Ojos de Kaguya, Nitori y Meiling** (22/12, lo pidió al ver a Meiling: «muy separados», «frentonas»; `_laminas/ojos-juntos.png`): como en
  Cirno, en las cuatro poses quietas cada ojo entra 1 px hacia el centro (quedan 3 px de piel entre ellos en vez de 5) y la columna que
  deja libre es pelo; en Nitori y Meiling la mejilla de debajo entra también 1 px para seguir al ojo. Las poses en movimiento no cambian
  de separación. Sin tocar la silueta. Las hojas de antes, en `_laminas/respaldo/*_combate_antes_ojos.png`.
- **Ojos de Meiling al estilo de los demás** (lo pidió: «que sea igual al de los demás diseños»): eran de un solo tono, con un párpado
  fino y largo. Ahora llevan lo mismo que Nitori y Alice: iris de dos tonos (la fila de arriba, en el azul oscuro `#353676` de Alice; la
  de abajo, su azul grisáceo de siempre) y pestaña de dos filas justo encima del ojo, iguales en espejo. También en las cuatro poses en
  movimiento (8 px en cada una).
- Vio los ojos de las tres y le valen: **Kaguya, Nitori y Meiling, aprobadas**. Con Meiling quedan **vistos y aprobados los 20 personajes**,
  uno a uno (22/12); una segunda revisión, solo si la pide. Siguen sin meterse en el juego.
- **Ojos al estilo de Sanae y Cirno, con la misma distancia en todas** (lo pidió el 22-23/12). Antes pidió comprobar si todas usaban el mismo
  estilo, en espejo: 16 de las 18 jefas tenían el ojo plano de Utsuho y Remilia y solo 9 los llevaban en espejo exacto; vio las maquetas de los dos
  estilos (`_laminas/ojos-estilos-*.png`) y eligió el de Sanae. Aplicado a las 18, en las ocho poses: ojo alto de cuatro filas con brillo arriba,
  blanco fuera, pupila negra dentro y el color debajo (el ojo de Cirno, que ya había corregido él); en las cuatro poses quietas el derecho es el
  espejo del izquierdo; **3 px de piel entre los ojos**, quieta y al moverse.
  - Diez tenían 4 px y la cara de 10 px de ancho (Remilia, Sanae, Cirno, Suwako, Satori, Sakuya, Flandre, Mokou, Rin y Aya): se les quitó una
    columna a la derecha de la cara (ojo, mejilla y barbilla), que queda de 9 px como la de las otras ocho. A Koishi, solo en las mejillas.
  - Al moverse, el ojo lejano es más estrecho, como el de Cirno, salvo en las que ya los llevaban casi de frente (Sanae, Suwako, Satori, Sakuya,
    Mokou, Youmu, Utsuho y Nitori). Para dejar 3 px se movió el ojo cercano 1 px en Suwako, Satori, Sakuya, Aya, Nitori y Meiling, y los dos en
    Kaguya (tenía 5). Remilia sigue con un solo ojo y las poses en movimiento de Cirno no cambian.
  - Satori pierde los párpados entrecerrados. Sin colores nuevos ni cambios fuera de la cara; la silueta solo cambia en la barbilla de Rin (1 px).
  - Antes y después: `_laminas/ojos-aplicados-1.png` a `-3.png`. Copia de cada hoja anterior: `_laminas/respaldo/<nombre>_combate_antes_estilo_ojos.png`.
    Motor: `_laminas/herramientas/aplica_ojos.py` (ya está aplicado: no volver a pasarlo sobre `limpio`). **Lo vio y le valen (23/12).**
- **Proyectiles animados** (lo pidió el 23/12: «desarrolla las animaciones de todos los proyectiles que tenemos»). Las 76 piezas de las 20 hojas
  tienen animación: 373 fotogramas, sin un color que no estuviera ya en la pieza de GPT. Las hojas `limpio/<nombre>_proyectiles.png` no se tocan: las
  animadas son hojas nuevas, `limpio/<nombre>_proyectiles_anim.png` (una fila por pieza, los fotogramas en horizontal), y `resultados/proyectiles_anim.json`
  dice de cada pieza dónde está, cuántos fotogramas tiene, en qué orden se pasan y cuánto dura cada uno (pasos de 0,08 s; todo cierra en 3,84 s).
  Pensado para `DmBullet`, que ya pasa fotogramas por nombre (`anim`), orienta la bala (`TURNING`) y la gira (`spin`). Decidido por mí, qué lleva cada una:
  - **Las 12 que GPT ya dio con varios fotogramas se quedan con ellos**: murciélago, yin-yang, orbe de Marisa, las dos ranas, serpiente, fénix, fantasma,
    espíritu, las dos mariposas y muñeca. El yin-yang y el orbe son giros exactos de 90°, o sea, un bucle completo.
  - **Giran**: sellos y sol (16 pasos), rueda de Rin (12), rosa, pétalo, hoja y flor (8), copo (de 22,5° en 22,5°) y, de 90 en 90 y sin perder un píxel,
    las estrellas de Sanae, el Mini-Hakkero y el aro de Suwako. Los pasos intermedios se calculan (ampliar 8x, girar y quedarse con el color más repetido
    de cada bloque); salen bien en lo grande u orgánico y mal en lo pequeño con detalle, por eso el Hakkero y el aro no los llevan. En los sellos, el
    destello en cruz gira con el remolino pero se dibuja siempre derecho. Las celdas de lo que gira crecen 2 px (48→50, 24→26, 16→18) para no cortar puntas.
  - **Pulso de brillo**: lanza y bala de Remilia y los siete orbes de chi. **Destello que recorre la pieza**: carámbano, cubito, cuchillos, cristales, tajo,
    joyas, bambú y lanza de Alice. **Latido**: los tres corazones (crecen 1 px; celda de 18).
  - **Llama u ondeo** (las filas se mueven 1 px): fuego de Mokou, espada de Flandre (solo la llama), hitodama, pluma y los tres papeles. **Bamboleo**: gota
    y burbuja (conserva su transparencia).
  - **A medida**: el reloj mueve la manecilla larga, el tercer ojo parpadea, la chispa de Utsuho titila (en cruz y en aspa), la estrella de Marisa suelta
    sus tres chispas una detrás de otra, por el láser suben cuentas de luz (se repite cada 8 filas: vale para alargarlo) y el Master Spark destella en sus
    tres piezas a la vez.
  - Comprobado releyendo lo guardado: los 373 fotogramas coinciden, ninguno trae colores nuevos, nada se sale de su celda y, en las 66 piezas donde
    procede, el primer fotograma es el dibujo de GPT tal cual. Para verlas: `_laminas/proyectiles-animados-1.gif` a `-4.gif` y
    `proyectiles-animados-fotogramas.png`. Motor: `_laminas/herramientas/proy_anim.py` y `proy_guarda.py` (se pueden volver a pasar: solo leen las hojas
    limpias). **Las vio en los gifs y le valen (23/12)**; nada está en el juego.
- Koishi: el aro del pecho, que parecía una hebilla, es ahora un ojo cerrado con pestañas unido al cordón, en los ocho fotogramas.
- Cirno: carámbano facetado y con punta. Marisa: Mini-Hakkero octogonal con trigramas y yin-yang.
- Dos píxeles sueltos: el color de la boca de Youmu en el pelo (al moverse) y una mancha morada en el gorro de Yuyuko (quieta).
- Los huecos de 1-2 px que quedan dentro de algunos dibujos se dejan: son separaciones entre piezas (mechones, cordones, cristales).

## Reglas para todo lo que dibuje GPT

- **Tamaño 48** (decisión suya): las jefas y las jugadoras caben en 48x48 píxeles. Remilia ya salió de ese tamaño (unos 48x46).
- **Sin boca en los sprites de combate** (lo pidió el 22/12), tampoco en los que lleguen después: la quito yo si vienen con ella.
- **El estilo a imitar es la Remilia de GPT**, no Tales of Danmaku. Así todos los personajes salen iguales entre sí. ToD sigue de referencia para el
  contorno y la luz.
- Píxeles duros, sin suavizado ni degradados. Fondo magenta plano (#FF00FF) y cada píxel dibujado como un bloque exacto de 8x8 (4x4 en los retratos).
- Que lo baje en **PNG**, no en webp. La de Remilia llegó en webp comprimido y tiene los bordes sucios.
- Las jugadoras se ven **de espaldas**, como ahora y como en Touhou; las jefas, de frente.
- Los rasgos se sacan de la referencia, pero el dibujo es nuevo. Ni se calca ni se copia nada de los juegos de ZUN (regla del 21/12).

## 1. Remilia (castillo 14)

| Pieza | Estado |
|---|---|
| Quieta (4 fotogramas) y moviéndose (4, hacia la derecha; el juego la voltea) | Hecho, con la quieta ya sin la pose de T |
| 5 caras de diálogo (neutral, sonrisa, enfadada, chulita, débil) | Hecho |
| PNG original de las dos imágenes | Los que hay son borrosos; el de combate ya está reducido y limpio, las caras no |
| Sus balas: una **lanza roja de luz** larga (para *Crimson Spear*) y un **murciélago** de bala de 2 fotogramas aleteando | Hecho, con la bala roja grande |
| **Arte de spell card**: un dibujo grande de medio cuerpo que entra en pantalla al declarar una spell card, como en Touhou 11 | Hecho |

## 2. Reimu y Marisa (las jugadoras)

Lo que tienen ahora (de Tales of Danmaku): sprites de 32x32 de espaldas (Reimu 19 fotogramas, Marisa 6), tres trajes que solo cambian de color,
4 caras por traje, el disparo, los orbes que las acompañan y una bomba cada una. Todo se rehace:

| Pieza | Reimu | Marisa |
|---|---|---|
| Sprite de espaldas, 48x48 | Quieta (8 fotogramas, lazo y mangas al viento) y **inclinada al moverse** (4, hacia la izquierda; yo la volteo para la derecha). Hoy no se inclina: es nuevo | Igual, con el sombrero y la escoba |
| Caras de diálogo (también salen en la pantalla de elegir personaje) | neutral, sonrisa, enfadada, chulita | neutral, contenta, juguetona, dura |
| Disparo | amuleto, amuleto que persigue | estrella o misil, y el láser cuando va concentrada |
| Orbe que la acompaña | yin-yang (que gire: 4 fotogramas) | orbe mágico (4 fotogramas) |
| Spell card de la bomba | **Fantasy Seal**: los orbes grandes de colores, redibujados | **Master Spark**: el rayo (principio, tramo que se repite y brillo) y el mini-hakkero |
| Arte de spell card | Dibujo grande que entra al usar la bomba | Igual |

**Trajes (decisión suya): trajes nuevos de verdad, no recoloreados.** GPT investiga y diseña, para cada una, sus versiones de **Kourindou**
(*Curiosities of Lotus Asia*), de **PC-98** y de la **guerra lunar** (*Silent Sinner in Blue*). Con el traje normal son **cuatro trajes por
personaje**: la pantalla de elegir tiene hoy tres, así que habrá que añadir uno. Cada traje lleva sus sprites, sus 4 caras y su arte de spell card.
Los disparos, los orbes y las bombas son los mismos para todos los trajes.

## 3. Jefas (elegidas por él el 21/12)

Cada jefa lleva lo mismo que Remilia: quieta (4) y moviéndose (4) a 48, 5 caras, las balas propias de sus ataques y su arte de spell card.

**Orden de trabajo (su prioridad):** 1 Remilia (terminarla) · 2 Reimu y Marisa (todo) · 3 Sanae · 4 Cirno · 5 Suwako · 6 Koishi · 7 Satori ·
8 Sakuya · 9 Flandre · 10 Mokou · 11 Youmu · 12 Utsuho · 13 Rin · 14 Yuyuko · 15 Kaguya · 16 Aya · 17 Nitori · 18 Alice · 19 Meiling (remasterizada, la última).

| Jefa | Dónde va | Cambia a |
|---|---|---|
| Suwako Moriya | castillo de W1 | Daiyousei, que sale |
| Satori Komeiji | castillo de W2 | Rumia, que sale |
| Cirno | castillo de W3 y donde sale hoy | se remasteriza |
| Rin Kaenbyou | castillo de W4 | |
| Sakuya Izayoi | castillo de W5 | |
| Youmu Konpaku | castillo de W6 | Wriggle, que sale |
| Alice Margatroid | castillo de W7 | |
| Nitori Kawashiro | castillo de W8 | |
| Aya Shameimaru | castillo de W9 | |
| Sanae Kochiya | castillo de W10 | Medicine, que sale |
| Yuyuko Saigyouji | castillo de W11 | |
| Kaguya Houraisan | castillo de W12 | |
| Utsuho Reiuji | castillo de W13 | |
| Remilia Scarlet | castillo de W14 | |
| Koishi Komeiji | jefa sorpresa del castillo de W1X | |
| Mokou | jefa sorpresa del castillo de W2X | W2X no tiene castillo: se hará |
| Flandre Scarlet | jefa sorpresa del castillo de W3X | |

Mystia no está en su lista: se queda como hoy (Tales of Danmaku). **Meiling** se remasteriza, la última (lo confirmó el 21/12); con el reparto nuevo pasa a jefa intermedia de los castillos 5, 13 y 14. Al programarlo habrá que ver qué pasa con las Rumias de los
castillos 4, 7 y 12 (hoy jefas o jefas intermedias) y con Daiyousei en el 8, ya que Rumia y Daiyousei salen.

Lo que le pido a GPT de cada una (rasgos, tamaños y balas), en `.claude/prompt-gpt-personajes/PROMPT_MAESTRO.md`: un solo prompt que se pega una vez; GPT va pieza a pieza por la cola, espera «ok» o correcciones y sigue solo (lo pidió el 21/12). El mismo contenido, prompt por prompt, en `PROMPT_POR_PASOS.md`.

## 4. Fondos (después de los personajes)

Se planean cuando estén los personajes. Huecos que hay hoy: el campo de cada castillo (`danmaku/fields/castleN`, 14), el fondo de sus spell cards
(`danmaku/spells/castleN`, 14) y el marco de la pantalla (`danmaku/frames/castleN`, 14).

## 5. Zip para GPT

Hecho el 21/12: `.claude/personajes-gpt.zip` (carpeta `.claude/prompt-gpt-personajes/`). Lleva la Remilia de GPT como estilo (en webp
convertido; los PNG originales los tiene él), el estilo de ToD de apoyo, una lámina de referencia por personaje sacada de sus copias de Touhou (las de Reimu, Marisa, Cirno y Meiling, con las dos versiones: la de Tales of Danmaku y la de los Touhou originales, como pidió)
(scripts `dump_refs.py`, `ref_sheets2.py`, `current_sheets.py` y `make_prompt_md2.py` en `.claude/maquetas-correcciones-w1-w3/jefas/`), lo que
hay hoy en el juego de Reimu, Marisa y Cirno, y los prompts (`PROMPT_MAESTRO.md`, el que trabaja solo, y `PROMPT_POR_PASOS.md`). Los fondos irán en otro zip, después.

## Lo que habrá que programar (más adelante, cuando él lo diga)

- Sprites de 48: colocar de nuevo los orbes y las balas de las jugadoras y la caja de la jefa. El punto de impacto no cambia.
- Jugadoras inclinadas al moverse; un cuarto traje en la pantalla de elegir personaje.
- El arte de spell card: al usar una bomba y cuando una jefa declara una spell card.
- Las balas nuevas de cada jefa en el atlas del danmaku.
