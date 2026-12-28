# Plan del 24/12/2026: correcciones, dibujos nuevos, almas, dibujo, 6 teclas y maldiciones

> Estado: **programado el 24/12/2026**, salvo lo que espera algo suyo (sección 11). **Lo de Raymond está puesto, pero lo va a revisar él** (dibujos, ojo cerrado, maldiciones y encuentro 7).
> Lo suyo va tal cual; lo que propongo yo va marcado **(mío)**. Lo que decidió después, en la sección 10.
> Láminas (local): `.claude/raymond-gpt-24-12/`, de la 1 a la 5.

## 1. Orden de trabajo

| Bloque | Qué | Depende de él |
|---|---|---|
| 1 | Notas largas como en el engine (`PLAN_W4_EN_ADELANTE.md`, sección 17) y las cinco canciones de la sección 2 | Alertas y sonidos de Atrocity y Powerscaling; mientras, los de ahora |
| 2 | Dibujos nuevos de Raymond y de los objetos (sección 3) | — |
| 3 | Hueco de carta comprado, rezos, maldiciones y el encuentro 7 (secciones 4 y 5) | — |
| 4 | Almas: los modos y las doce canciones (sección 6) | — |
| 5 | Secciones de dibujo (sección 7) | Frickbears 3, si quiere su arte |
| 6 | 6 teclas (sección 8) | — |
| 7 | La base de las canciones frente a su original (sección 9) | Los mods originales, si los encuentra |
| 8 | Release, specs, `CHANGELOG` y mensaje de commit | — |

Cada bloque se compila y se prueba antes de pasar al siguiente. El 7 no depende de los demás.

## 2. Correcciones de canciones

### Execution Clap
- **Pide:** palmas solo cuando se oyen en la canción o donde pida dar al espacio; que no estorben al chart.
- **Hoy:** una palma en el cuarto pulso de cada compás y dos cada cuatro compases, en cuatro tramos (`ExecutionClapStage`, `PARTS`): van por cuenta, no por lo que suena.
- **Hacer:** buscar las palmas en el audio y poner ESPACIO solo ahí. **(mío)** Se quita la que caiga pegada a una ráfaga del jugador, y donde haya dudas, no se pone.

### Atrocity
- **Pide:** que Jellybean no salte, sino que se eche hacia atrás (más lejos y más pequeño); el hueso, del color y el dibujo de los esqueletos, también al cambiar de fase; que vuele más deprisa; alerta y sonidos propios.
- **Hacer:** encogerlo y subirlo un poco hacia el fondo, y que vuelva; dos huesos, uno por fase (cambian en el paso 1529, con los esqueletos); el hueso sale más tarde y va más rápido, **sin cambiar el momento de pulsar**.
- **Pendiente de él:** imagen de alerta y sonidos (aviso, esquivar y golpe). `SpaceAttacks` los buscará en la carpeta de cada canción y, si no están, usará los de ahora: bastará con dejar los archivos.

### Powerscaling
- Lo mismo: alerta y sonidos propios, **pendientes de él**. El resto no cambia.

### Crucify
- **Pide:** de vez en cuando, un efecto tétrico u oscuro en ciertas partes.
- **Hacer (mío):** cuatro tramos de 6 a 10 s en los que baja la luz, se cierran los bordes y se apagan los colores al pulso. Nunca tapa las flechas.

### Rot for Clout
- **Pide:** ver los comentarios para saber cuáles puede cambiar. **Se pueden cambiar los doce.** Salen en este orden y vuelven a empezar:

| # | Título | Texto |
|---|---|---|
| 1 | ClipClop | someone_you_blocked liked your video |
| 2 | ClipClop | Your video is going viral! |
| 3 | ClipClop | xx_rot_xx: do a backflip |
| 4 | Bank | Your balance is -4.20 |
| 5 | ClipClop | user8814: fell off + ratio |
| 6 | Mom | are you eating well? |
| 7 | ClipClop | 1 new follower: a bot |
| 8 | ClipClop | Post again in 5 minutes or lose your streak |
| 9 | ClipClop | top comment: "who asked" |
| 10 | Alarm | Go to sleep (snoozed 14 times) |
| 11 | ClipClop | You have been mentioned in 99+ comments |
| 12 | Mom | saw your video. call me |

- **Hacer (mío):** pasarlos a un archivo aparte que pueda editar él, con los que quiera. Caben unos 45 caracteres.

### Bite
- **Pide:** empezar con la vida al 100 %, sin cura, y que baje sola muy poco: jugando perfecto, acabar cerca del 50 %. Las misiones se mantienen.
- **Hacer:** quitar la cura y bajar el drenaje del 1,5 % al **0,21 % por segundo** (la canción dura 242 s). Quedan unos diez fallos de margen al 5 % cada uno. La carta naranja pasa a servir, porque no se cura.

## 3. Dibujos nuevos

> **Cómo quedó (elección suya con láminas, 24/12/2026):** tal como llegaron de GPT, la 1, 2, 3, 5, 6, 9 y 13; con mis retoques, la 7, 8, 10, 11, 12, 14 y 15; la 4, descartada: en su lugar, la 1 mirando al jugador. Amplían los nueve de siempre, no los sustituyen. El hartazgo:
> ojo cerrado y pelo hechos con trozos de sus dibujos originales, con el ceño de ahora; las versiones, en `versiones_ojo/`. La de ahora es la 5: la 4 con el párpado tan grueso como la pestaña de su ojo abierto.

### Raymond (`Reimu_expresiones.zip` y `Reimu_poses_02_03_v2.zip`)
Mis caras quedan descartadas. Los suyos **se añaden** a los nueve de ahora, no los sustituyen: 6 caras y 10 poses. Las caras están bien. Lo que no casa con los originales y lo que ya está corregido en las láminas:

| Qué | Original | Nuevos | Arreglo |
|---|---|---|---|
| Grosor del trazo | 2,4-2,95 px | 3,05-3,36 px | Afinado |
| Proporciones | Lazo de 177-203 px | Hasta 231 px en el lote 3 (cabeza un 6-14 % mayor) | Cabeza a su tamaño |
| Colores | — | Piel, amarillo y violeta algo desviados | Pasados a los originales |
| Fondo | Transparente | Morado opaco | Quitado |

- **Las seis caras** van injertadas en el cuerpo del dibujo neutro: mismo trazo, mismo color y mismo sitio. Tras su revisión: ojos y boca 6 px más arriba, y la piel de entre el flequillo también oscura en las dos en sombra. Las finales, en `.claude/raymond-gpt-24-12/final/`.
- En las poses: rehecho el ojo de detrás de la mano (hartazgo) y el gohei de la enojada, ahora con sus tiras de papel; iris azul marino en la sonrisa maníaca.
- **Las diez poses** se pueden usar ya, pero hay que retocarlas (por GPT o a mano):

| Pose | Qué le falta |
|---|---|
| Todo el lote 3 | Volantes del chaleco, cinta blanca a trazos y lacitos negros de las mangas |
| 01 mano amenazante, 03 sorpresa | Dedos demasiado redondos y gruesos |
| 02 sonrisa inocente | Puños acabados en pico; unos 50 px más de falda |
| 05 sonrisa maníaca | Unos 50 px más de falda |
| Lote 2, 01 engreída | Trazos blancos del chaleco y líneas finas del pelo |
| Lote 2, 02 burlona | Volantes del chaleco; pañuelo liso |
| Lote 2, 04 tenebrosa | Hombros algo anchos; el pelo es un bloque hasta el borde |

- **(mío)** Se reparten por sus frases de ahora: las oscuras y la desquiciada, para el encuentro 7 y las maldiciones; la de fumo, para alguna visita.

### Objetos (`entrega-remaster.zip`)
**Sustituyen** a los de ahora. De los 45, casi todos valen tal cual. Se ajustan estos:
- **Las siete cartas de color**: la crema venía más oscura; ya está en el marfil de ahora. También el borde del dorso.
- **Los cinco ojos**: habían perdido el borde blanco y sobre negro no se veían. Hecho.
- **`lock` y `skip_ticket`** ya no se reconocen (un cuadro con una cruz y un bicho amarillo): **se quedan los de ahora** hasta que los rehaga.

## 4. El hueco de carta se compra

- **Pide:** el único hueco empieza cerrado y se compra en la primera tienda.
- **Hacer:** hueco con candado en el inventario; las cartas se consiguen igual, pero no se pueden poner hasta comprarlo.
- **(mío)** 600 EXP. A W6 se puede llegar antes que a W3, así que «la primera tienda» es **la primera que pise**: lo venden todas hasta que lo compra.
- **Trampa:** no reutilizar el id `card_slot`: `Cards.refundSlot` lo borra al abrir el juego y devuelve 3.000 EXP.
- Cambian también el tutorial «Cards and Blocks» y lo que cuenta Gaster en THE CARDS.

## 5. Raymond: encuentros y maldiciones

### Cómo está el flujo hoy (repasado en el código)
1. Primera sesión, con sus dos canciones y el susto. 2. Una charla al superar por primera vez el castillo final de cada mundo, de W1 a W14: **son catorce encuentros**. 3. Una visita suelta en una de cada cuatro veces que se abre el
juego. 4. Broken Reality, Unbeatable y los finales.

- No hay choques: en W13 y W14, la charla y el final salen de castillos distintos.
- **Falta todo lo que pide ahora**: nadie pone maldiciones, no hay rezos y no se cuenta qué carta se usa más.
- Los mundos no se hacen siempre en orden (de W1 se puede ir a W6). **(mío)** Los encuentros se cuentan por **castillos superados**, no por el número del mundo; la charla propia de cada mundo se queda.

### Los encuentros especiales
| Encuentro | Qué pasa |
|---|---|
| 3 | Nada especial: la charla de ese mundo, como hoy |
| 4 en adelante | Deja una maldición, siempre. Se acumulan |
| 7 | Se pone agresiva, **susto**, pantallazo negro y **bloquea la carta más usada**, siempre. Hay que pagar un rezo |

Decidido por él el 24/12/2026: el susto, el pantallazo y el bloqueo, los tres en el 7.

### Maldiciones
Desde el cuarto encuentro, **todas las charlas dejan una**, y **se acumulan** si no se quitan (decidido por él). Si llega a la siguiente charla con alguna encima, Raymond lo comenta.

| Maldición | Qué hace | Detalles (míos) |
|---|---|---|
| Curse of the Blind | Sin HUD, solo flechas | Los avisos de ESPACIO se siguen viendo |
| Curse of the Robbed | Bloquea la carta más usada | Siempre en el séptimo encuentro. En una partida de antes, la que lleve puesta |
| Curse of the Sick | Veneno siempre activo | Baja un 0,4 % por segundo y no mata: se para en el 5 % |
| Curse of the Hasty | Las notas bajan un 15 % más rápido | — |
| Curse of the Beggar | No se pueden usar objetos | Se ven en el inventario, con un candado |
| Curse of the Injured | El tajo de TR-BK, al menos una vez por canción (idea suya) | Como allí: vida al mínimo, sin matar. Entre el 30 y el 80 % de la canción, nunca en mitad de una ráfaga. Donde no se cura, quita la mitad de la que quede |
| Curse of the Indebted | Cada fallo cuesta EXP | 5 EXP por fallo; nunca baja de cero |
| Curse of the Wicked | A mitad de la canción, el upscroll pasa a downscroll o al revés (idea suya) | Con un aviso y en un hueco sin notas |
| Curse of the Deaf | No se oyen las voces, solo la instrumental (idea suya) | — |

- Los nombres siguen su forma: «Curse of the» y una persona.
- **Rezos:** opción PRAY en la tienda de Gaster, uno por maldición. **(mío)** 400 EXP cada uno.
- **(mío)** Solo en canciones jugadas desde el mapa: ni Freeplay, ni danmaku, ni las canciones de su final. La de veneno no vale donde la vida va por contador.
- **(mío)** Si no hay ninguna tienda abierta, no pone maldición: nadie se queda sin poder quitársela.

## 6. Secciones de alma

Hoy `SoulPhase` solo tiene alma roja y seis patrones de huesos, iguales en las cinco canciones que la usan. Heatwave lleva la suya, con roja y amarilla.

**Modos:** roja (libre), azul (con gravedad: se salta), verde (quieta, con escudo hacia cuatro lados), amarilla (dispara) y morada (por tres hilos). Además, ataques **celestes** (no moverse) y **naranjas** (no pararse).
**Dibujos:** los corazones de todos los modos y los ataques (huesos, blásters, lanzas, fuego, bombas, arañas) están en el repositorio de Undertale que pasó él, y hay más en Dustin, Gorefield y Crossed Out. Los patrones, propios.

### Las que ya la tienen
| Canción | Mundo | Pasa a |
|---|---|---|
| Cat Patella | W3 | Roja, con huesos celestes y naranjas |
| The Uprising | W1X | Azul, saltando entre huesos, y la gravedad cambia de lado |
| Thermal Shock | W13 | Roja, con **hielo celeste y fuego naranja** |
| Blackened | W13 | Amarilla: se disparan las mentiras |
| Cataclysm | W2X | Una de cada, por turnos: roja, azul y verde |
| Heatwave | W4 | Se queda como está: es la del mod |

### Nuevas (propuestas mías; aprobadas las seis el 24/12/2026)
Los segundos son huecos en los que el jugador no tiene notas.
| Canción | Mundo | Cuándo | Modo y ataques |
|---|---|---|---|
| **Cornered** | W5 | 2:43-2:58 y 3:10-3:19 | **Verde**: las lanzas de Undyne |
| **Kinemorto** | W11 | 1:27-1:40 | **Azul**: huesos y blásters |
| **World of Chaos** | W3X | 1:34-1:46 y 2:48-3:01 | **Morada**: tres hilos |
| **Birdbrain** | W3 | 2:58-3:40 | **Amarilla**: disparar a los pájaros, en dos tandas |
| **Perseverance** | W10 | 1:06-1:25 | Roja: fuego |
| **Mondaylovania** | W6 | 0:50-1:06 | Roja: blásters celestes y naranjas, como sus notas |

En las cuatro que no son Cornered ni Birdbrain hay que mirar antes que la caja no tape nada que importe: en World of Chaos, Perseverance y Mondaylovania el rival sigue cantando.

## 7. Secciones de dibujo

Como en No Party (`DSWriting`), pero **calcando un dibujo**: hoja que cae, líneas de puntos, «Press SPACE to submit!», contador 1/2 y nota con porcentaje («Good Enough! 23.69%»).

- **Frickbears 3** apareció en sus descargas (24/12/2026). Se miró cómo lo hace, pero su arte no se usa: la hoja, el lápiz y los dibujos son propios.
- **(mío)** Menos del 50 % quita algo de vida, más del 85 % cura, y sin entregar cuenta como 0. No cambia ninguna misión.

| Canción (aprobadas el 24/12/2026) | Mundo | Cuándo | Qué se dibuja |
|---|---|---|---|
| **Weathergirl** | W1 | 2:16-3:07 | 1/2 un teru teru bozu, 2/2 un sol |
| **Teto the 31st** | W4 | 0:59-1:23 | Una baguette |
| **Bake no Hana** | W6 | 0:53-1:06 | Una flor |
| **Ievan Polkka BF Mix** | Remix | 0:49-1:21 | 1/2 un puerro, 2/2 dos notas con cara (en vez de la cara de Miku: dibujos propios) |
| **Terminated** | W9 | 2:04-2:17 | Un oso de peluche mecánico, por la imagen que mandó |

## 8. Más canciones de 6 teclas

Hoy solo Rempalago (S D F J K L). Reglas:
- **El chart original no se toca.** Qué notas pasan a los carriles nuevos va en otro archivo, `data/six_keys.json` (`tools/six_keys.py`).
- Mismas notas, en el mismo momento y en la misma cantidad. Solo pasan a los dos carriles nuevos las repetidas y las de ráfaga: **(mío)** como mucho una de cada cuatro.
- Se entra en 6 teclas a mitad de canción, con aviso, como en Rempalago (decidido por él).

| Canción (aprobadas el 24/12/2026) | Mundo | Notas por segundo, cuando se toca |
|---|---|---|
| **Scarlet** | W2X | 8,8 |
| **OEEA** | Lost World | 8,7 |
| **Night of Nights** | Lost World | 7,9 |
| **Rabbit Hole** | Lost World | 6,8 |
| **Lunadial** | W12 | 6,1 |

Fuera Termination y Ballistic, que ya usan ESPACIO con mucha frecuencia.

## 9. Canciones cuya base no se parece a la original

Comparadas con un vídeo del juego original, en el mismo segundo (lámina 5). Tiene razón en las dos que miré:

| Canción | Qué cambia |
|---|---|
| **Suffering Siblings** | La cámara va mucho más cerca y centrada en el rival: en el original se ven los dos lados. La imagen sale más apagada y el HUD crece hasta sacar de la pantalla el tiempo y la puntuación. BF tapa a Pibby |
| **Akage** | La escena coincide, pero la barra de vida va más abajo y corta los iconos, y la cámara queda algo corrida |

**La causa:** se portaron desde **ports no oficiales**, no desde el juego original. Nuestra copia es fiel al port; el port no lo es al original. Por eso la revisión del 18/12 contra la carpeta del mod no encontró nada.

**Las demás en ese caso:**
- Pibby: No Hero Remix y Suffering Siblings V3.
- Mid-Fight Masses (port a V-Slice): Casanova, Parish, Worship, Zavodila y Gospel.
- QT (port a Psych): Termination.
- Vs Sonic.exe (restauración): sus catorce canciones.
- FNF 2024 Copy-Paste (recreaciones): Night of Nights (Classic), Su Vecindad, Blackened, Power Hour y Daisuki.
- Atrocity no: lleva los dibujos de fans que eligió él.

**Cómo se ha hecho (24/12/2026):** dos o tres momentos de cada canción, con nuestra captura al lado del vídeo del juego original en el mismo segundo. Solo lo de la base: cámara, posiciones, tamaños, luz y HUD.

| Canción | Resultado |
|---|---|
| **Suffering Siblings** | Corregida: la cámara enseña los dos lados, la luz ya no apaga la imagen, el HUD no crece hasta salirse y BF no tapa a Pibby |
| **Suffering Siblings V3** | Igual que el original; BF, 90 px a la derecha para no tapar a Pibby |
| **No Hero Remix** | Igual que el original |
| **Akage** | Corregida: BF y Teto en su sitio, la cámara más quieta y hacia la flecha que suena, y la barra más arriba, con los iconos enteros |
| **Daisuki** | Corregida; era un fallo nuestro. La GF que canta estaba fuera de cuadro y en su sitio había otra que no cantaba. También, las flechas negras y las notas en colores apagados del original (*Blueball's Incident*) |
| **Termination**, **Su Vecindad**, **Blackened**, **Power Hour** | Igual que el original (Power Hour es de *Twinsomnia*) |
| **Las catorce de Vs Sonic.exe** | Igual que el original: vienen del mismo mod que se ve en los vídeos |
| **Night of Nights (Classic)** | Sin cambios. Los vídeos que hay son de la *Vs. Sakuya* antigua, que dura lo mismo pero lleva otro escenario (cielo rojo con hadas), otra Sakuya y otra GF. La nuestra es la versión de *FNF 2024 Copy-Paste*, con su escenario y sus dibujos. Para la otra haría falta ese mod en `D:/fnf-mods` |
| **Casanova, Parish, Worship, Zavodila y Gospel** | **No es la cámara.** Nuestra carpeta es de *Repented*, que redibujó los escenarios de Mid-Fight Masses (los pasillos de la iglesia, por ejemplo, son otros). Para que se parezcan hace falta el mod original en `D:/fnf-mods`. **Se quedan como están** (él, 24/12) |

## 10. Decidido el 24/12/2026

1. **Encuentro 7:** susto, pantallazo negro y bloqueo de la carta más usada, todo ahí. El 3 no cambia.
2. **Maldiciones:** las nueve de la sección 5, una en cada charla desde la cuarta, y se acumulan.
3. **Almas:** las seis nuevas, y las de ahora cambian de modo.
4. **6 teclas y dibujo:** las diez canciones; las de 6 teclas, a mitad de canción.

## 11. Lo que espera algo suyo

- **Revisar lo de Raymond**: los dibujos, el ojo cerrado del hartazgo, las maldiciones, los rezos y el séptimo encuentro.
- **Atrocity y Powerscaling**: imagen de alerta y sonidos. Basta con dejarlos en `assets/shared/images/<atrocity|powerscaling>/alert.png` y `assets/shared/sounds/<atrocity|powerscaling>/warn.ogg`, `dodge.ogg` y `hit.ogg`.
- **Rot for Clout**: los textos que quiera cambiar, en `dialogos.bat`, «Avisos del móvil» (desde el 27/12/2026).
- **`lock` y `skip_ticket`** rehechos: siguen los de antes.
