# Plan de W4 en adelante: canciones, misiones, premios e interacciones

> Estado: plan terminado el 22/12/2026 y **bloque grande programado en la noche del 23/12** (sección 13): W4 y W5 enteros, los mapas, los filtros, las tiendas, las cinco canciones portadas,
> las correcciones de la sección 16 y la canción de cada nodo. W6 a W9, programados ese mismo día, y **W1X y W10 a W3X, el 24/12**: están todos. Lo que decidí yo va marcado; lo que tiene que decidir él, en la sección 2.
> **Definido con él el 23 y 24/12/2026:** mecánicas, misiones y objetos de W1X y de W10 a W3X, canción por canción (sección 5). **Programado el 24/12/2026**, cuando dio el sí; lo que elegí yo, al final de la sección 14.
> La historia (Raymond, el código, los finales y el TASK KILLER), en `docs/PLAN_RAYMOND.md`.
> **Segunda versión, el mismo día:** el reparto se rehízo por temática, con los cambios que él fijó (sección 4). La primera, en `.claude/plan-w4/v1/`.
> **Correcciones del 23/12:** canciones que cambian de sitio (también en W1 y W3), mecánicas nuevas, tiendas y skins, en la **sección 16**. Las tablas de abajo ya las llevan.
> **Reparto del 23/12, por la noche:** él movió las canciones de W1X y de W6 en adelante y **todos los nodos tienen ya la suya**. Las tablas ya lo llevan.
> Sustituye a `PROPUESTA_MUNDOS.md` de W4 en adelante (de ahí sale la primera versión). Las tablas salen de `.claude/plan-w4/` (local).

## 1. En resumen

- **110 nodos, 125 canciones** en quince mundos: una por nodo y 15 remixes. Con las 31 de W1 a W3 y las que se abren con código, se quedan
  sin nodo ni nota solo Daisuki y You Are; Choma y Miku se abren con nota (él, 23/12). Las cinco que faltaban (tres de Mew4Mew y, de VS Sonic.exe, Too Slow y Hellbent), portadas el 23/12.
- **342 estrellas nuevas** (408 en todo el juego, con la de cada interruptor; W1 a W9 suman 208) y 29.227 de EXP la primera vez.
- **20 objetos únicos** (todos programados el 23/12 menos la Return by Death Syringe, que va con W14; el Tsundere Cupcake son las Safety Goggles de antes con otro nombre y dibujo), **4 key items**, **3 notas nuevas** con código y **6 caminos** que pasan a pedir todas las
  estrellas: cinco interruptores y un atajo.
- Los **danmakus 4 a 14** van en la torre numerada de cada mundo, como primera estrella.
- El mapa solo cambia en W8, W2X y W3X, como él lo dibujó (sección 13). En los demás, solo el color de algunos puntos.
- Hay un mapa numerado de cada mundo en `.claude/plan-w4/laminas/` (local).

| Mundo | Canciones | Remixes | Dif. media | Estrellas | Acumulado | EXP | Tiempo |
|---|---|---|---|---|---|---|---|
| W1 a W3 (ya hechos, con los cambios del 23/12) | 28 | 3 | | 66 | 66 | 4.610 | |
| W1X Twilight Pass | 4 | 1 | 4,0 (3-6) | 12 | 78 | 846 | 12 min |
| W4 Paths of Ruin | 10 | — | 5,3 (4-7) | 28 | 106 | 2.057 | 33 min |
| W5 Metallic Madness | 8 | 1 | 5,5 (3-8) | 23 | 129 | 2.091 | 31 min |
| W6 Mad Forest | 6 | 2 | 3,8 (3-5) | 18 | 147 | 1.006 | 14 min |
| W7 Lament of Innocence | 8 | 1 | 5,5 (4-8) | 24 | 171 | 2.033 | 28 min |
| W8 Tropic of LARPing | 6 | — | 4,0 (3-6) | 19 | 190 | 1.317 | 25 min |
| W9 Niagara Falls | 9 | 1 | 4,0 (3-7) | 30 | 220 | 1.443 | 26 min |
| W10 Dwelling of Doom | 7 | — | 4,9 (4-6) | 23 | 243 | 1.528 | 26 min |
| W11 Sky Sanctuary | 7 | — | 4,3 (3-8) | 22 | 265 | 1.274 | 22 min |
| W12 Circle of the Moon | 6 | 2 | 7,0 (5-9) | 21 | 286 | 2.212 | 26 min |
| W2X Belmont Pass | 7 | 2 | 6,6 (4-9) | 23 | 309 | 2.617 | 29 min |
| W13 Valley of Despair | 11 | 1 | 6,5 (2-8) | 34 | 343 | 3.725 | 43 min |
| W14 Abyss of Sorrow | 12 | 1 | 8,2 (7-9) | 37 | 380 | 4.301 | 50 min |
| WL Lost World REFLUX | 5 | 2 | 9,2 (8-10) | 16 | 396 | 1.998 | 18 min |
| W3X Rondo of Return | 4 | 1 | 3,5 (2-6) | 12 | 408 | 779 | 13 min |
| **Total de W4 en adelante** | **110** | **15** | | **342** | **408** | **29.227** | **6,6 h** |

**Cómo leer las tablas.** La dificultad de W4 y W5 la puso él (22/12); la de los demás es la del cálculo (`freeplay.json`), con «normal / remix» cuando hay dos. La EXP es la de la primera vez, con el
remix. «Superarla» siempre es la primera estrella y no se repite en la tabla. Los números de las misiones están ajustados a las notas de cada canción,
pero **sin jugar**: se afinan con el bot y contigo al programar cada mundo.

## 2. Lo que tienes que decidir

Si no dices nada, se hace lo de la columna «Mi propuesta».

| # | Pregunta | Mi propuesta | La otra opción |
|---|---|---|---|
| 1 | ¿Te vale el reparto por temática? | Sí, el de las secciones 4 y 5 | Dime «cambia X por Y»: el script comprueba que no se rompa nada |
| 2 | **Rojo, contestado (22/12)**: lo abre superar Your Demise; el secreto está en Atrocity. **Azul, contestado (22/12)**: todas las estrellas de Fight or Flight. ¿Y el naranja, el morado y el café? ¿Piden **todas las estrellas** de su canción? | Sí, como el verde en W2 | Superarla y ya, como hoy |
| 3 | ¿Y la tubería a W10, que ahora sale de Chaos? | **No**: con superarla basta. Es un mundo entero, con la carta café dentro | Todas las estrellas, como un mundo secreto |
| 4 | ¿Glitcher (VS Hex) pasa a abrirse con la nota BLUE SCREEN de Fatality? | Sí. Deja de estar abierta en Freeplay hasta encontrarla | Se queda como hoy y Fatality da un objeto |
| 5 | **Contestada (22/12)**: Static va en un nodo nuevo de W8 (`w8-5`), en la isla de la tienda. La nota NO SIGNAL desaparece (Choma, que la daba, se quedó sin nodo el 23/12) | — | — |
| 6 | **Contestada (23/12)**: la Love Letter es un **key item**, sin efecto (sección 6) | — | — |
| 7 | **Contestada en parte (24/12)**: 200 para sobrevivir a Raymond en Broken Reality y 350 para ganar You Are (`docs/PLAN_RAYMOND.md`), de 408. Si además se piden 200 para entrar en Unbeatable, por confirmar | — | — |
| 8 | **Contestada (24/12)**: Unbeatable lleva al final: ahí se mete el código (`docs/PLAN_RAYMOND.md`) | — | — |
| 9 | ¿Logros nuevos de star power? | 200, 300, 350 y las 408 | Se quedan los siete de hoy (hasta 120) |
| 10 | Koishi era la jefa sorpresa «del castillo de W1X», pero **W1X no tiene castillo**. ¿Dónde sale? | En `x1-2` (Overhead), sin castillo | Dibujar un castillo en W1X |
| 11 | ¿La cueva a W14 pide los **tres brazos** de W2X? | No: uno basta, como hoy | Sí, los otros seis niveles |
| 12 | ¿Qué hago con las notas trampa de Trick or Trouble? Hoy las anula la carta **azul** | Pasarlas a la **roja**, que es la de las notas malas | Dejarlo |
| 13 | **Contestada (22/12)**: lo siguiente es **programar el bloque grande** (sección 13), cuando él lo diga. **Contestada (23/12)**: qué canción va en cada nodo, en todos los mundos. Las misiones y mecánicas de W1X y de W6 en adelante se diseñan después con él | — | — |
| 14 | **Contestada (22/12)**: Paranoia cierra W4 en **Inferno Castle** y **Bite** es Ash Castle. Las misiones, las mecánicas nuevas y la dificultad de W4 también las eligió él | — | — |
| 15 | **Contestada (22/12)**: Found You es el **castillo** de W5, con el danmaku; Prey, en `w5-7`; Cornered entra en `w5-6` y Fatality pasa al primer castillo de W9. Las misiones, las mecánicas, la dificultad y los objetos de W5 también los eligió él | — | — |
| 16 | W6 es el mundo con menos temática. ¿Lo dejo? | Sí: no hay más canciones de bosque de día | Dime qué te imaginas para él y busco entre las 125 |
| 17 | **Contestada (23/12)**: **Miles de Likes** va en **Rusty Castle** y Abandoned, en `w10-4` | — | — |
| 18 | **Contestada (23/12)**: qué objetos van en todas las tiendas, en dos y en una. Star power en 12 de los 28, a petición suya y con los números aprobados | Sección 16 | — |
| 19 | Dificultad de las cinco portadas: Cutie Mew Mew Magic, Mew 4 Mew, Meaner Mix, Too Slow y Hellbent | 6, 6 y 7, por notas por segundo; 4 y 6, a ojo | La que diga él al jugarlas |
| 20 | ¿Qué se ve en los diálogos del danmaku mientras no haya retrato de Satori, Rin y Sakuya? | Su sprite de combate ampliado, y se cambia cuando lleguen los retratos | Esperar a los retratos y dejar hasta entonces las jefas de hoy |

Sobre la 10: `PLAN_ARTE_GPT.md` dice que el que no tiene castillo es W2X, y es al revés. W2X (Fossil Castle) y W3X (Homeward Castle) sí tienen: Mokou y
Flandre van ahí sin tocar el mapa.

## 3. Reglas que seguí

**Tuyas:**

- **La temática del mundo manda sobre la dificultad** (22/12). Paranoia es el castillo de W4 y Bite va en W4; Found You, en W5; Last Course y Endless, en W7;
  Zavodila e It's Complicated salen de W4.
- Ninguna de Vocaloid en un nodo rojo ni en un castillo. Rempalago es el jefe de W8.
- El nodo se llama como su canción, nunca como el castillo.
- El grafo no se toca y W6 y W7 no se rediseñan.
- El danmaku va primero en la lista de estrellas y no abre caminos.
- Lo que esquiva un bloque café cuenta como esquivado; lo que esquiva la carta, como golpe.

**Mías, para que todo encaje:**

- Tampoco hay ninguna de Vocaloid en un nodo que abra una tienda o un interruptor, salvo Static (`w8-5`) y Bad Apple (`w6-4`), que puso él ahí.
- Una canción por nodo; el remix es la versión difícil. Hay dos al revés, porque la original es la difícil: **Ievan Polkka** (BF Mix) y **Night of
  Nights** (Classic).
- La temática sale de mirar el **escenario** de cada canción, no de su nombre: capturas del juego y fondos.
- Los vídeos de Vocaloid no tienen escenario: van **por color**. Rojos en W4 y W13, azules en W9, celestes en W11, amarillos en W12 y oscuros en W7 y W2X.
- A igual temática, la dificultad: de W4 a W11 la media de cada mundo queda entre 3,8 y 5,5 (W4 y W5 son las más altas, con las dificultades que puso él), y de W12 al Lost World sube de 6 a 9. W3X baja a 2: es el paseo final.
- Cuando una canción difícil cae en un mundo temprano, va en el sitio al que se llega más tarde o de remix (Endless JP, Overhead Erect). Found You es la excepción: la quiso él de castillo de W5.
- Cuatro estrellas como mucho por nodo (es lo que cabe en el menú previo) y **un solo premio**, por todas.
- Los objetos únicos salen antes de la canción donde más ayudan.
- Ningún objeto es obligatorio para una estrella, salvo Skull y Gold Coin en las dos misiones que los piden; los dos se compran.

## 4. Lo que se movió por temática

48 canciones cambian de mundo respecto a la primera versión. W14 y el Lost World se quedan igual, y W8 gana un nodo con Static.

| Canción | Estaba en | Va a | Por qué |
|---|---|---|---|
| **Su Vecindad** | W2X `x2-2` | W1X `x1-1` | la pusiste aquí (23/12): la vecindad al atardecer, al salir de W3 |
| **Retry Now** | W4 `w4-4` | W1X `x1-3` | vídeo: la chica de la barandilla, con la ciudad detrás |
| **Overhead** | W9 `w9-7` | W1X `x1-2` | el callejón de Whitty, en la ciudad en ruinas; al salir de W10 |
| **Execution Clap** | W5 `w5-5` | W4 `w4-3` | vídeo rojo y negro, una ejecución |
| **Rot for Clout** | W9 `w9-6` | W4 `w4-5` | vídeo rojo de arriba abajo |
| **Bite** | W7 `w7-6` | W4 `castillo` | la oficina de Freddy, de noche, en el castillo de ceniza |
| **Gospel** | W13 `w13-1` | W4 `w4-7` | casa fantasma: Sarvente demonio entre llamas, el infierno de verdad |
| **Paranoia** | W10 `w10-1` | W4 `castillo-final` | el castillo que pediste: todo rojo y negro |
| **Launch Sequence** | W12 `w12-2` | W5 `w5-3` | casa: un robot solo en su garaje |
| **Split Dance** | W11 `w11-5` | W5 `w5-5` | vídeo dentro de un ordenador |
| **Cornered** | W4 `castillo` | W5 `w5-6` | la pusiste aquí en lugar de Fatality: Undyne, con armadura de metal |
| **Found You** | W2X `castillo` | W5 `castillo` | la pusiste de castillo: Metal Sonic y Amy, de Sonic CD |
| **Beathoven (Natsuki Mix)** | W11 `w11-1` | W6 `w6-3` | Doki Doki, corta y con ritmo |
| **Bad Apple** | W7 `w7-1` | W6 `w6-4` | la pusiste aquí (23/12): siluetas en blanco y negro; abre la tienda |
| **Worship** | W7 `w7-2` | W6 `w6-5` | la pusiste aquí (23/12): Sarvente bajo la lluvia, junto al río a W3 |
| **Last Course** | W10 `w10-4` | W7 `w7-1` | la pusiste aquí (23/12): Turmoil entre matorrales, con lenguas que se esquivan |
| **I'm Talking to You** | W9 `w9-4` | W7 `w7-3` | la pusiste aquí (23/12): vídeo azul |
| **Endless US** | W5 `w5-6` | W7 `w7-4` | la pusiste aquí (23/12): Majin Sonic en su bosque, de noche; a nado hacia W8 |
| **Rolling Girl** | W2X `x2-1` | W7 `w7-5` | vídeo casi a oscuras |
| **Chaos** | W13 `w13-7` | W7 `w7-6` | la pusiste aquí (23/12): las siete esmeraldas; la tubería a W10 |
| **Silly Billy** | W6 `castillo` | W7 `castillo` | la pusiste de castillo (23/12): muy largo, y el rival quita vida |
| **Tetoris** | W12 `w12-3` | W9 `w9-3` | viene de W12, en lugar de So Sorry (él, 23/12): cada fallo mete una fila gris en un tablero |
| **Fatality** | W5 `w5-7` | W9 `castillo` | cambiada por Cornered: el ordenador se rompe, Sonic y sus ventanas de error |
| **Zavodila** | W4 `w4-1` | W9 `w9-4` | la pusiste aquí (23/12): Ruv en la iglesia, con tormenta |
| **Konton Boogie** | W3X `x3-1` | W9 `w9-6` | vídeo azul |
| **Power Hour** | W1X `x1-3` | W9 `w9-7` | el dormitorio de noche que se ladea: un respiro antes del castillo |
| **Terminated** | W6 `w6-3` | W9 `castillo-final` | la pusiste de castillo final (23/12): Ourple, y las flechas cambian de lado |
| **Perseverance** | W9 `castillo` | W10 `w10-2` | la pusiste aquí (23/12): Sans en el bosque, a la salida de las ruinas |
| **Miles de Likes** | W9 `castillo-final` | W10 `castillo` | la pusiste aquí (23/12): un juego grabado en vídeo, en el castillo oxidado |
| **SteamUnlocked** | W5 `castillo` | W10 `castillo-final` | la pusiste de castillo final (23/12): el juego pirata, con su batalla de esquivar |
| **Parasite** | W6 `w6-1` | W11 `w11-1` | la pusiste aquí (23/12): el vacío, a la llegada |
| **It's Complicated (Sayori Mix)** | W4 `w4-3` | W11 `castillo` | la pusiste de castillo (23/12): Sayori en el club de Doki Doki |
| **Young Girl A** | W9 `w9-3` | W11 `w11-5` | vídeo celeste |
| **Monitoring** | W2X `x2-3` | W12 `w12-2` | la pusiste aquí (23/12): vídeo, ojos en la oscuridad |
| **Ultra Field** | W2X `x2-4` | W12 `w12-3` | la pusiste aquí (23/12): el Sans gigante de huesos |
| **Trick or Trouble** | W2X `x2-5` | W12 `castillo` | la pusiste de castillo (23/12): Halloween, de noche |
| **Ego Renegade Boy** | W7 `w7-3` | W2X `x2-1` | brazo de W5: vídeo naranja y negro |
| **Flowering Night** | W12 `w12-5` | W2X `x2-2` | suelta (mío): Sakuya en la mansión roja, la casa de las vampiras |
| **Crossed Out** | W13 `castillo-isla` | W2X `x2-3` | la pusiste aquí (23/12): el enfrentamiento de Indie Cross, en el brazo de W12 |
| **Scarlet** | W4 `w4-7` | W2X `x2-4` | brazo de W12, viene de W4: Flandre, la vampira, en su mansión |
| **Ievan Polkka** | W14 `w14-3` | W2X `x2-6` | la pusiste aquí (23/12): brazo de W13 |
| **Cataclysm** | W13 `castillo` | W2X `castillo` | la pusiste de castillo (23/12): larguísimo, cinco fases, delante de la cueva a W14 |
| **YARARARA** | W7 `w7-5` | W13 `w13-1` | viene de W7: Teto bajo un cielo rojo, sobre las ruinas |
| **Laughing Fit** | W14 `w14-2` | W13 `w13-4` | la pusiste aquí (23/12): el concierto de Miku, corta y densa |
| **Shotgun Shell** | W1X `x1-1` | W13 `w13-7` | suelta (mío): sobraba de W1X; es la que peor encaja |
| **No Hero Remix** | W13 `w13-4` | W14 `w14-2` | la pusiste aquí (23/12): Pibby, una espada fallada mata |
| **Toxic Gossip Train** | W2X `x2-6` | W14 `w14-3` | la pusiste aquí (23/12): vídeo, en la casa |
| **So Sorry** | W1X `x1-2` | W3X `x3-1` | la pusiste aquí (23/12): vídeo azul, de vuelta a casa |

**Las que siguen sin encajar del todo**, por si se te ocurre un sitio mejor: Power Hour y Sorry Missclick (en las cataratas de W9), Casanova y Beathoven
(en W6), y Lore, Laughing Fit y Shotgun Shell (en la lava de W13).

## 5. Los mundos, uno a uno

En el orden en que se suelen jugar. Los nodos rojos son los que abren algo aparte del camino.

### W1X · Twilight Pass

**Mecánicas y misiones elegidas por él canción por canción (23 y 24/12/2026). Sin programar: no se empieza hasta que lo diga.** Los bloques son míos.

El crepúsculo: la ciudad en ruinas y el atardecer, cuatro canciones de paso.

**Recorrido.** Cuatro niveles sueltos en el mapa principal, cada uno a la salida de otro mundo; no tiene castillo, interruptor ni tienda. `tuberia-w3` → `x1-1` → `x1-3` → el hueco a W13. En el agua, `x1-4` (**rojo**) abre las tuberías a W4 y a W11. En la otra orilla, `x1-2`, al salir de W10 por la ciudad.

| # | Nodo | Canción | Mod | Dif. | Dur. | EXP | Por qué aquí |
|---|---|---|---|---|---|---|---|
| 1 | `x1-1` | **Su Vecindad** | FNF 2024 Copy-Paste | 6 | 2:48 | 185 | la pusiste aquí (23/12): la vecindad al atardecer, al salir de W3 |
| 2 | `x1-3` | **Retry Now** | Vocaloid Pack | 3 | 2:03 | 92 | vídeo: la chica de la barandilla, con la ciudad detrás |
| 3 | `x1-4` | **The Uprising** | Friday Night Dustin' | 3 | 4:39 | 209 | el atardecer de Dustin', como el nombre del mundo; en el agua, abre W4 |
| 4 | `x1-2` | **Overhead** · remix **Overhead Erect** | V.S. Whitty X-PANSION | 4 / 8 | 2:08 | 360 | el callejón de Whitty, en la ciudad en ruinas; al salir de W10 |

| # | Canción | Estrellas (además de superarla) | Premio por todas | Bloques |
|---|---|---|---|---|
| 1 | Su Vecindad | acabar con más del 75 % de vida · menos de 13 fallos | **Ham Sandwich** | 2 azules |
| 2 | Retry Now | combo completo | — | 1 naranja |
| 3 | The Uprising | no bajar nunca del 50 % de vida · que no te den en el corazón | Key item **Heart Locket** | 1 naranja |
| 4 | Overhead | el remix · devolver todas las bombas · menos de 5 fallos | — | 1 café |

| # | Canción | Mecánicas que tiene hoy | Lo que se le agrega | Cartas |
|---|---|---|---|---|
| 1 | Su Vecindad | El rival quita vida | nada | azul |
| 2 | Retry Now | — | **A oscuras**: en las escenas negras nada cura y las notas casi no se ven hasta acercarse; con la Miku mágica, curan el doble | naranja · verde |
| 3 | The Uprising | Fallos ×2 | **Fase corta de corazón**, donde no haya notas · **atardecer sin cura**: cuando el sol se pone, nada cura | naranja |
| 4 | Overhead | — | **Bombas de Whitty**: avisan y se devuelven con ESPACIO (la versión fácil de Ballistic) · **farola que parpadea**: a ratos casi no se ven las notas. También en Erect | café · verde |

- **Filtro de atardecer (pedido por él, 22/12):** al entrar en W1X, el mar azul y las islas pasan a la paleta de The Uprising (la maqueta A, «mar de atardecer»), con una transición que se vea; al salir, se quita igual. Programado el 23/12.
- **Reparto (23/12, él):** **Su Vecindad**, la vecindad al atardecer, entra en `x1-1` por Shotgun Shell y trae el Ham Sandwich y sus 2 bloques azules: este mundo de paso ya tiene un objeto. El remix de **Overhead** es de 8 y espera a que vuelvas de W10.
- The Uprising tiene fallos dobles: el Plaster y la Iron Plate se notan aquí más que en ninguna de las fáciles.
- Aspecto de los nodos: `x1-2` tierra amarilla.

### W4 · Paths of Ruin

El infierno: Hotland, Sarvente demonio, esqueletos y todo lo que es rojo. Paranoia, de castillo.

**Recorrido.** `tuberia-w1x` → `w4-1` → `w4-2` → `w4-3` → `w4-4` (**casa**) → `w4-5` → **Ash Castle** → `w4-6` → `w4-7` (**casa**, hoy es un punto) → **Inferno Castle** (torre 4) → la estrella a W5. `w4-1` (**rojo**), con todas sus estrellas, abre el ramal de `w4-8`; superar `w4-8` abre el **Red Switch**.

| # | Nodo | Canción | Mod | Dif. | Dur. | EXP | Por qué aquí |
|---|---|---|---|---|---|---|---|
| 1 | `w4-1` | **Atrocity** | Atrocity Fan Sprites | 5 | 2:34 | 154 | Jellybean y sus esqueletos abren el infierno; con todas sus estrellas, el camino al interruptor |
| 2 | `w4-8` | **Your Demise** | Doki Doki Takeover Plus | 7 | 2:42 | 194 | Monika maldita: sus notas matan; superarla abre el Red Switch, que da la carta que las anula |
| 3 | `w4-2` | **Teto the 31st** | Vocaloid Pack | 4 | 2:19 | 122 | Halloween: el vídeo corto |
| 4 | `w4-3` | **Execution Clap** | Vocaloid Pack | 5 | 3:14 | 194 | vídeo rojo y negro, una ejecución |
| 5 | `w4-4` | **Crucify (Yuri Mix)** | Doki Doki Takeover Plus | 5 | 2:54 | 174 | casa fantasma: Yuri, la rara del club |
| 6 | `w4-5` | **Rot for Clout** | Vocaloid Pack | 4 | 3:48 | 200 | vídeo rojo de arriba abajo |
| 7 | `castillo` | **Bite** | Vs Ourple Guy | 6 | 4:25 | 292 | la oficina de Freddy, de noche, en el castillo de ceniza |
| 8 | `w4-6` | **Heatwave** | Friday Night Dustin' | 6 | 5:10 | 341 | Hotland: lava, ceniza y la batalla con el alma |
| 9 | `w4-7` | **Gospel** | Mid-Fight Masses | 6 | 2:20 | 154 | casa fantasma: Sarvente demonio entre llamas, el infierno de verdad |
| 10 | `castillo-final` | **Paranoia** | Mario's Madness V2 | 5 | 3:52 | 232 | el castillo que pediste: todo rojo y negro |

| # | Canción | Estrellas (además de superarla) | Premio por todas | Bloques |
|---|---|---|---|---|
| 1 | Atrocity | combo de 200 · que te den 3 huesos o menos · ganar con la Skull en uso | **Abre el camino a Your Demise** | — |
| 2 | Your Demise | ganar con la carta roja puesta · sin cartas ni objetos | — | 2 rojos |
| 3 | Teto the 31st | no soltar antes de tiempo más de 5 notas largas | — | — |
| 4 | Execution Clap | fallar 3 palmadas o menos | — | — |
| 5 | Crucify (Yuri Mix) | 10 teclas al aire o menos · menos de 15 fallos | **Bible** | — |
| 6 | Rot for Clout | acabar con 10.000 seguidores | — | 2 amarillos |
| 7 | Bite | no bajar nunca del 30 % de vida · tocarle la nariz a Freddy 5 veces | — | — |
| 8 | Heatwave | 3 golpes o menos en la batalla final | — | 2 morados |
| 9 | Gospel | no bajar nunca del 30 % de vida | **Rosary** | 2 azules |
| 10 | Paranoia | el danmaku · más del 90 % · 2 golpes de koopa o menos | — | 1 verde |

| # | Canción | Mecánicas que tiene hoy | Lo que se le agrega | Cartas |
|---|---|---|---|---|
| 1 | Atrocity | — | **Huesos**: los esqueletos te los lanzan y se esquivan con ESPACIO, con aviso | café: se esquivan solos |
| 2 | Your Demise | 167 notas de Markov que matan | **Monika borra flechas**: una de tus flechas desaparece 8 s y las notas siguen llegando ahí | verde: no las borra · roja: Markov no mata |
| 3 | Teto the 31st | — | **Solo curan las notas largas** | — |
| 4 | Execution Clap | — | **Palmadas**: notas de ESPACIO en el estribillo, como las de VS Vamp | café: las toca sola |
| 5 | Crucify (Yuri Mix) | — | **Notas fantasma**, que se vuelven transparentes a mitad de camino, y **teclas al aire**: pulsar sin nota quita vida | verde: las notas se ven |
| 6 | Rot for Clout | — | **Notificaciones** que tapan parte de la pantalla y un contador de **seguidores**: sube con el combo y baja al fallar | verde: sin notificaciones · amarilla: la mitad de los fallos no quita seguidores |
| 7 | Bite | Puertas y luces con el ratón, de adorno | **La energía se gasta**: la vida baja sola, poco a poco | — |
| 8 | Heatwave | Fallos ×2, tutorial y batalla con el alma, flechas que ondulan | nada: ya es la que más tiene | morada: flechas quietas · roja: la batalla quita menos |
| 9 | Gospel | Cada nota de Sarvente quita vida | **La pantalla arde**: llamas en los bordes, más altas cuanto menos vida; solo se ve | azul: no quita vida · verde: sin llamas |
| 10 | Paranoia | Pantalla repetida y en espejo, de 3:02 a 3:28 | **Paranoia**: cada fallo cierra la pantalla y el combo la abre · **Koopas**: atacan de 1:00 a 1:42 y se saltan con ESPACIO | verde: la pantalla no se cierra · café: salta sola |

- **Lo que pediste:** Paranoia de castillo y Bite dentro. Zavodila se va a W9 e It's Complicated a W11; sus huecos los llenan **Bite** y **Gospel**.
- **Paranoia** va en Inferno Castle, la torre 4, y lleva su danmaku. **Bite** es Ash Castle, el primer castillo (orden de él, 22/12). El único cambio del mapa: `w4-7` pasa a ser casa fantasma café (`nodes/smw_house`).
- **El secreto lo tiene Atrocity**: sus estrellas abren el camino a Your Demise, y Your Demise abre el Red Switch con solo superarla. La tubería gris del Warp Zone está en esa misma isla: si acabas W4 sin el secreto, se entra a la isla por la tubería pero no se puede salir andando, igual que hoy en W1.
- **Your Demise** antes del Red Switch y **Heatwave** después: primero sufres las notas malas y luego estrenas la carta, que en Heatwave ya funciona (`SoulPhase`). En Your Demise **hoy no hace nada** (ver «Cartas»): es lo primero que hay que programar.
- **Misiones, mecánicas y dificultades las eligió él** (22/12), canción por canción, y repasó las misiones con las mecánicas delante. **Atrocity** pide una Skull (300 EXP en la tienda; perder no la gasta), así que el camino al Red Switch también; la Skull dobla además el daño de los huesos. **Your Demise** pide dos vueltas: una sin cartas ni objetos y otra con la carta roja, que la da el interruptor de al lado.
- **Gospel** quita vida por su cuenta: aun sin fallar una nota, baja al 5 % (calculado con su chart). «No bajar nunca del 30 %» solo sale con la carta azul, así que el **Rosary** llega después de W5; sirve ya en Silly Billy, Last Course y Rempalago. Sus bloques azules salen a trazos hasta entonces.
- **Al programarlas, decidido por mí** (números que se ajustan jugando): los huesos de Atrocity caen en los turnos del rival, donde tienes ocho huecos de 2 a 11 s; los koopas de Paranoia atacan entre 1:12 y 1:33, también en huecos; la energía de Bite se gasta un 1,5 % por segundo (simulado: con 40 fallos nunca baja del 30 %; con 60, el 92 % de las veces); una palmada fallada cuenta también como fallo, igual que en VS Vamp; y los 10.000 seguidores dependen de cómo suba el contador.
- **Bible** (idea de él, 22/12): sale de Crucify, así que se consigue la primera vez que pasas por W4. Quita lo que cobran todas las cartas en uso: el 5 % de golpe doble de la amarilla, la media cura de la verde, el triple de la roja, la cura que baja de la azul, el bloqueo de la naranja, el reloj de la morada y el tope de media vida de la café. Se gasta al ganar, como los demás. Decidido por mí: lo que esquiva la café sigue contando como golpe para las estrellas, porque eso es una regla de las misiones.
- Por programar además: contar los golpes de la batalla de Heatwave (hoy solo quitan vida), los toques a la nariz de Freddy (ya suena) y la carta roja en las notas de Markov.
- Aspecto de los nodos: `w4-2` tierra amarilla, `w4-7` casa fantasma café.

### W5 · Metallic Madness

La fortaleza de Sonic CD: cuatro de Sonic, dos de máquinas, Undyne y un vídeo.

**Recorrido.** `estrella-w4` → `w5-1` → `w5-2` → `w5-3` (**casa**) → `w5-4`, con el **Blue Switch** al lado → `w5-5` → `w5-6` → **Iron Fortress** (torre 5) → la estrella a W2X. Aparte, llegando de W2X por la tubería morada, `w5-7` abre la **tienda** y la morada de vuelta.

| # | Nodo | Canción | Mod | Dif. | Dur. | EXP | Por qué aquí |
|---|---|---|---|---|---|---|---|
| 1 | `w5-1` | **MARIO SING AND GAME RYTHM 9** | Mario's Madness V2 | 4 | 3:20 | 175 | Somari, el cartucho pirata de Sonic: los anillos son la vida |
| 2 | `w5-2` | **Kyu-kurarin** · remix **Kyu-kurarin Sekai** | Vocaloid Pack | 3 / 3 | 3:36 | 325 | el vídeo del dormitorio |
| 3 | `w5-3` | **Launch Sequence** | Evil B01-K1LL3R | 6 | 1:54 | 125 | casa: un robot solo en su garaje |
| 4 | `w5-4` | **Fight or Flight** | Vs Sonic.exe | 7 | 3:38 | 262 | el plató rojo de Starved; el miedo quita vida y enseña la carta azul |
| 5 | `w5-5` | **Split Dance** | Vocaloid Pack | 7 | 2:27 | 176 | vídeo dentro de un ordenador |
| 6 | `w5-6` | **Cornered** | Friday Night Dustin' | 4 | 5:08 | 270 | la pusiste aquí en lugar de Fatality: Undyne, con armadura de metal |
| 7 | `castillo` | **Found You** | Vs Sonic.exe | 8 | 5:57 | 464 | la pusiste de castillo: Metal Sonic y Amy, de Sonic CD |
| 8 | `w5-7` | **Prey** | Vs Sonic.exe | 5 | 4:54 | 294 | Stardust Speedway, de Sonic CD, corriendo con Furnace detrás; en el trozo aislado |

| # | Canción | Estrellas (además de superarla) | Premio por todas | Bloques |
|---|---|---|---|---|
| 1 | MARIO SING AND GAME RYTHM 9 | acabar con 8 anillos | **Old Ring** | 5 amarillos |
| 2 | Kyu-kurarin | el remix · más del 92 % | — | — |
| 3 | Launch Sequence | que el calor no pase del 50 % | — | 2 amarillos |
| 4 | Fight or Flight | que el miedo no pase del 67 % (25 % hasta el 28/12) | **Abre el Blue Switch** | 2 azules y 2 amarillos |
| 5 | Split Dance | combo de 150 · menos de 67 fallos | **Task Manager** | — |
| 6 | Cornered | no bajar nunca del 30 % de vida · menos de 15 fallos | — | — |
| 7 | Found You | el danmaku · acabar con más del 50 % de vida · sin cartas ni objetos | — | — |
| 8 | Prey | acabar con 20 anillos · menos de 25 fallos | — | 3 amarillos |

| # | Canción | Mecánicas que tiene hoy | Lo que se le agrega | Cartas |
|---|---|---|---|---|
| 1 | MARIO SING AND GAME RYTHM 9 | Los anillos son la vida: un fallo quita la mitad y sin anillos mueres | nada; la ayuda la da la carta amarilla | amarilla: la mitad de los golpes no cuesta nada, **también con cero anillos** (hoy ahí mueres igual) |
| 2 | Kyu-kurarin | — | **Latido**: en los estribillos tus flechas se juntan y se separan al pulso | morada: flechas quietas |
| 3 | Launch Sequence | Flechas en el centro | **Sobrecalentamiento**: fallos, bad y shit calientan a BK y los SICK lo enfrían; si llega arriba, **mueres** | amarilla: la mitad de los fallos no calienta |
| 4 | Fight or Flight | El miedo quita vida: sube con los fallos y con las notas del rival | **Miedo más justo**: acertar lo baja el triple | azul: el miedo no quita vida · amarilla: la mitad de los fallos no lo sube |
| 5 | Split Dance | — | **Pantalla partida**: a ratos, dos flechas a cada lado · **Espejo**: a ratos, y con aviso, cambian de orden · **Largas que pesan**: soltarlas quita el doble | morada: flechas quietas |
| 6 | Cornered | Fallos ×2, notas que giran y un hueso que baja la vida al 55 % | nada | — |
| 7 | Found You | — | **Sin cura**: empiezas con toda la vida y solo sube a los 3:36, cuando Amy empieza a cantar, y a los 4:40, cuando cambian los colores | naranja: los fallos quitan la mitad |
| 8 | Prey | Correr y saltar con ESPACIO; los anillos son la vida | nada: ya es la que más tiene | amarilla: la mitad de los golpes no cuesta nada |

- **Orden y dibujos, elegidos por él** (22/12): Kyu-kurarin y Launch Sequence cambian de sitio, **Found You es el castillo** y Prey pasa al trozo aislado, y **Cornered** sustituye a Fatality, que ocupa su castillo en W9. `w5-1` es el punto amarillo grande y `w5-4`, tierra roja.
- **Mecánicas, dificultades, misiones y objetos, elegidos por él** (22/12), canción por canción. El Blue Switch pide **todas las estrellas** de Fight or Flight.
- **Somari**: la carta amarilla pasa a valer también con cero anillos, y cinco bloques amarillos dan un anillo cada uno. Los primeros van antes del segundo 12, cuando aún no ha salido ningún anillo. Simulado con 8 fallos: sin nada se acaba el 49 % de las veces; con los bloques, el 73 %; con la carta, el 88 %. Con la carta puesta, sus bloques no dan nada, como en las demás.
- **Fight or Flight** hoy es mucho más dura de lo que parece: con 10 fallos solo se acaba 1 de cada 10 veces. Con el miedo más justo (acertar baja 0,3 en vez de 0,1; el fallo sigue subiendo 5) se acaba con 20 fallos y no con 30. «Miedo ≤ 25 %» sale el 91 % de las veces con 10 fallos y el 28 % con 15. **28/12: él lo rebaja a 0,14** y la estrella pasa a «≤ 67 %»: sale en todas las partidas que se acaban hasta con 6 fallos, en el 17 % con 7 y nunca con 8.
- **Launch Sequence**: el calor va de 0 a 100. Números míos, para ajustar jugando: fallo +12, shit +8, bad +4, SICK −1. Simulado: con unos 13 fallos se acaba el 96 % de las veces; con 23, el 6 %. Con la carta amarilla, el 93 %.
- **Found You**, de castillo, lleva el danmaku y hay que ganarla para salir de W5. Cada fallo quita el 5 % y cada una de las dos subidas da el 25 %: aguanta unos 26 fallos de 1.485 notas, y «más del 50 %» sale hasta con 18. Las notas largas no curan, y lo que cura de los objetos se decide al programarla.
- **Prey**: con 40 anillos, un solo golpe perdía la estrella 2 de cada 3 veces; con 20, la mitad.
- **Split Dance** da el Task Manager, que sirve en Last Course (W7) y Perseverance (W10), antes de tener la carta café.
- **Cornered** se queda sin premio: él quitó del plan el objeto Undyne's Eyepatch. Su hueso baja la vida hasta el 55 %, así que el 30 % de la misión solo se pierde fallando.
- Aspecto de los nodos: `w5-1` amarillo, `w5-4` tierra roja.

### W6 · Mad Forest

**Programado el 23/12/2026**, pendiente de su prueba a mano.

El primer bosque: girasoles con ojos, sombras en blanco y negro y, en el castillo, un Sans con cara de Garfield.

**Recorrido.** Desde W1: `w6-1` → `w6-2` → `w6-3` (**rojo**), con el ramal de `w6-4` y la **tienda** → `w6-5` (**rojo**, junto al río a W3) → **Forest Castle** (torre 6) → W7. Se puede entrar también por el río, por `w6-5`.

| # | Nodo | Canción | Mod | Dif. | Dur. | EXP | Por qué aquí |
|---|---|---|---|---|---|---|---|
| 1 | `w6-1` | **Casanova** | Mid-Fight Masses | 4 | 2:01 | 106 | suelta (mío): Selever se queda en W6, abriendo el mundo |
| 2 | `w6-2` | **Bake no Hana** · remix **Bake no Hana Sekai** | Vocaloid Pack | 4 / 4 | 1:56 | 206 | el único vídeo: girasoles con ojos |
| 3 | `w6-3` | **Beathoven (Natsuki Mix)** | Doki Doki Takeover Plus | 5 | 1:49 | 109 | Doki Doki, corta y con ritmo |
| 4 | `w6-4` | **Bad Apple** · remix **Bad Apple Sekai** | Vocaloid Pack | 3 / 3 | 3:39 | 337 | la pusiste aquí (23/12): siluetas en blanco y negro; abre la tienda |
| 5 | `w6-5` | **Worship** | Mid-Fight Masses | 3 | 1:52 | 84 | la pusiste aquí (23/12): Sarvente bajo la lluvia, junto al río a W3 |
| 6 | `castillo` | **Mondaylovania** | Gorefield | 4 | 3:08 | 164 | la pusiste de castillo (23/12): Garfield hecho Sans |

| # | Canción | Estrellas (además de superarla) | Premio por todas | Bloques |
|---|---|---|---|---|
| 1 | Casanova | bad + shit + fallos ≤ 15 | — | — |
| 2 | Bake no Hana | el remix · sin cartas ni objetos | — | — |
| 3 | Beathoven (Natsuki Mix) | no tocar ningún cupcake quemado · menos de 12 fallos | **Tsundere Cupcake** | 2 rojos |
| 4 | Bad Apple | el remix · combo de 350 | — | 2 verdes |
| 5 | Worship | no bajar nunca del 30 % de vida · combo completo | — | 2 azules |
| 6 | Mondaylovania | el danmaku · no tocar ni una nota azul · menos de 18 fallos | **Cold Lasagna** | 2 rojos |

| # | Canción | Mecánicas que tiene hoy | Lo que se le agrega | Cartas |
|---|---|---|---|---|
| 1 | Casanova | — | nada (él) | — |
| 2 | Bake no Hana (y el remix) | — | **Pétalos**: a ratos caen pétalos con ojos que tapan las notas | verde |
| 3 | Beathoven (Natsuki Mix) | — | **Cupcakes quemados**: notas malas que quitan vida al tocarlas | roja |
| 4 | Bad Apple (y el remix) | — | **Notas en silueta**: a ratos pierden el color y se quedan del blanco o el negro del vídeo | verde |
| 5 | Worship | — | **Sarvente quita vida**: cada nota suya baja un poco la barra, sin matar | azul |
| 6 | Mondaylovania | Notas azules que no se tocan y naranjas que sí; las flechas bailan | nada | roja · morada |

- **Reparto suyo (23/12):** **Mondaylovania** es el castillo, **Bad Apple** va en `w6-4` y **Worship** en `w6-5`. Silly Billy pasa a W7. Casanova se queda en W6, en `w6-1` (mío).
- **Mecánicas, misiones y objetos, elegidos por él** (23/12), canción por canción. Los bloques son míos: donde la carta sirve.
- Aspecto de los nodos: `w6-2` tierra amarilla, `w6-4` tierra amarilla.

### W7 · Lament of Innocence

**Programado el 23/12/2026**, pendiente de su prueba a mano.

El bosque oscuro: de noche, con Majin Sonic en un nodo rojo y Silly Billy de castillo.

**Recorrido.** Desde W6: `w7-1` → `w7-2` → `w7-3` → `w7-4` (**rojo**, a nado hacia W8) → `w7-5` → `w7-6` (**rojo**, la tubería oscura a W10) → `w7-7` → **Dark Forest Castle** (torre 7) → la estrella a W11.

| # | Nodo | Canción | Mod | Dif. | Dur. | EXP | Por qué aquí |
|---|---|---|---|---|---|---|---|
| 1 | `w7-1` | **Last Course** | Mario's Madness V2 | 6 | 2:56 | 194 | la pusiste aquí (23/12): Turmoil entre matorrales, con lenguas que se esquivan |
| 2 | `w7-2` | **Dismantle** | Vs Ourple Guy | 5 | 3:17 | 197 | suelta (mío): la pizzería cerrada se queda en W7 |
| 3 | `w7-3` | **I'm Talking to You** | Vocaloid Pack | 4 | 2:18 | 121 | la pusiste aquí (23/12): vídeo azul |
| 4 | `w7-4` | **Endless US** · remix **Endless JP** | Vs Sonic.exe | 5 / 8 | 4:19 | 523 | la pusiste aquí (23/12): Majin Sonic en su bosque, de noche; a nado hacia W8 |
| 5 | `w7-5` | **Rolling Girl** | Vocaloid Pack | 5 | 3:09 | 189 | vídeo casi a oscuras |
| 6 | `w7-6` | **Chaos** | Vs Sonic.exe | 8 | 2:44 | 213 | la pusiste aquí (23/12): las siete esmeraldas; la tubería a W10 |
| 7 | `w7-7` | **Midnight** | Vs Ourple Guy | 6 | 3:21 | 221 | Ourple: la noche, la luna y la lluvia |
| 8 | `castillo` | **Silly Billy** | Hit Single | 5 | 6:15 | 375 | la pusiste de castillo (23/12): muy largo, y el rival quita vida |

| # | Canción | Estrellas (además de superarla) | Premio por todas | Bloques |
|---|---|---|---|---|
| 1 | Last Course | esquivar todas las lenguas · menos de 30 fallos | — | 2 cafés |
| 2 | Dismantle | con una Skull puesta | — | — |
| 3 | I'm Talking to You | no bajar nunca del 30 % de vida | — | 2 azules |
| 4 | Endless US | el remix · más del 90 % | — | 2 morados en Endless JP |
| 5 | Rolling Girl | no bajar nunca del 30 % de vida | — | 2 naranjas |
| 6 | Chaos | reunir las 7 esmeraldas · menos de 30 fallos · más del 90 % | **Dark Emerald** | 2 cafés |
| 7 | Midnight | combo de 200 · sin cartas ni objetos | **Security Badge** | 2 verdes |
| 8 | Silly Billy | el danmaku · menos de 30 fallos · combo de 300 · encontrar la **llave escondida**, como en Bad Day | — | 3 azules |

| # | Canción | Mecánicas que tiene hoy | Lo que se le agrega | Cartas |
|---|---|---|---|---|
| 1 | Last Course | Lenguas con ESPACIO; el rival quita vida | nada | café · azul |
| 2 | Dismantle | Flechas que se mueven | nada (él) | morada |
| 3 | I'm Talking to You | — | **Si callas, pierdes vida**: la barra baja sola y solo acertar la recupera | azul |
| 4 | Endless US | Giros suaves de las flechas | **Majin quita vida**: cada nota suya baja la barra, sin matar. El remix JP no se toca | azul · morada |
| 5 | Rolling Girl | — | **Aguantar la respiración**: en los estribillos nada cura, con aviso al empezar y al acabar · **flechas que ruedan** en círculo en los estribillos. Dificultad **6** | naranja · morada |
| 6 | Chaos | Láser con ESPACIO, que mata | nada | café |
| 7 | Midnight | Flechas que se mueven | **Apagones**: a ratos se va la luz y solo se ve la zona de tus flechas; un relámpago la devuelve. Nunca en las ráfagas densas | morada · verde |
| 8 | Silly Billy | El rival quita vida; flechas en perspectiva | **Última parte sin cura** · **llave escondida** en algún momento de la canción | azul · morada · naranja |

- **Reparto suyo (23/12):** **Last Course** abre el mundo, **Endless** va en `w7-4`, un nodo rojo, con Endless JP de remix, **Chaos** llega de W13 a `w7-6` y **Silly Billy** es el castillo. **I'm Talking to You** entra en `w7-3` y Zavodila se va a W9. Dismantle se queda en `w7-2`.
- **Mecánicas, misiones y objetos, elegidos por él** (23/12), canción por canción. Los bloques son míos: donde la carta sirve.
- Con W6 y W7, las cartas sirven en: morada 23, verde 14, azul 11, café 9, amarilla 6, roja 6 y naranja 5. Lo pidió él: que las siete acaben repartidas en una cantidad parecida de canciones (la morada puede pasarse). Para W8 en adelante hacen falta **naranjas, rojas y amarillas**.
- Aspecto de los nodos: `w7-6` tierra roja.

### W8 · Tropic of LARPing

**Programado el 23/12/2026**, pendiente de su prueba a mano.

El trópico de Bikini Horrors, con Rempalago de jefe (lo elegiste tú).

**Recorrido.** Desde W1X: `w8-1` (**rojo**), con el **Orange Switch** → `w8-2` → `w8-3` (**rojo**; a nado, `w8-5`) → **Lagoon Castle** (torre 8) → `w8-4` → el puente a W9. Desde W7 se nada recto a `w8-5` (nuevo), que abre la **tienda** y el paso a `w8-3`.

| # | Nodo | Canción | Mod | Dif. | Dur. | EXP | Por qué aquí |
|---|---|---|---|---|---|---|---|
| 1 | `w8-1` | **Barnacles** | Bikini Horrors | 3 | 5:08 | 231 | percebes en la orilla |
| 2 | `w8-2` | **Larping the Rooms** | Vocaloid Pack | 4 | 2:30 | 131 | la que da nombre al mundo |
| 3 | `w8-3` | **Powerscaling** | Bikini Horrors | 6 | 3:42 | 244 | lo que pasa antes de Rempalago |
| 4 | `castillo-final` | **Rempalago** | Bikini Horrors | 5 | 5:05 | 305 | el jefe: 6 teclas y drenaje al final |
| 5 | `w8-4` | **Pop-a-Corn** | Bikini Horrors | 3 | 4:57 | 223 | el circo despide el trópico; abre W9 |
| 6 | `w8-5` | **Static** | Vocaloid Pack | 3 | 4:04 | 183 | nodo nuevo en la isla de la tienda (lo dibujaste tú): el vídeo que se quedaba sin sitio; abre la tienda y el mar a W7 |

| # | Canción | Estrellas (además de superarla) | Premio por todas | Bloques |
|---|---|---|---|---|
| 1 | Barnacles | menos de 20 fallos · acabar con más del 50 % de vida | **Abre el Orange Switch** | 2 naranjas |
| 2 | Larping the Rooms | no tocar ninguna puerta falsa · sin cartas ni objetos | — | 2 rojos |
| 3 | Powerscaling | ganar con una Skull puesta · que te den 3 puñetazos o menos | — | 2 cafés |
| 4 | Rempalago | el danmaku · esquivar todos los golpes · más del 85 % | — | 2 azules |
| 5 | Pop-a-Corn | menos de 15 fallos | **Stale Popcorn** | — |
| 6 | Static | no tocar ninguna nota sin señal · menos de 40 fallos | — | 2 rojos |

| # | Canción | Mecánicas que tiene hoy | Lo que se le agrega | Cartas |
|---|---|---|---|---|
| 1 | Barnacles | — | **Fuego sin cura**: desde que sale el fuego, al final (paso 3469), nada cura | naranja |
| 2 | Larping the Rooms | — | **Notas trampa**: malas, con forma de puerta falsa, que no se tocan | roja |
| 3 | Powerscaling | — | **Puñetazos** con aviso que se esquivan con ESPACIO | café |
| 4 | Rempalago | 6 teclas desde la mitad; al final el rival quita vida | **Golpes de kárate** con ESPACIO, solo en la primera mitad, antes de las 6 teclas | azul · café |
| 5 | Pop-a-Corn | — | nada (él) | — |
| 6 | Static | — | **Notas sin señal**: malas, hechas de estática, que no se tocan | roja |

- **Mecánicas, misiones y objetos, elegidos por él** (23/12, noche), canción por canción. Los bloques son míos: donde la carta sirve. **Se programa después de las maquetas** del audio, la piel y los diálogos.
- **El mapa cambia (dibujo suyo, 22/12):** fuera el puente de `w8-1` a la tienda y nodo nuevo, `w8-5`, en su isla. Es **amarillo** porque lleva **Static**, de Vocaloid. La maqueta, con `mapa_w8.py`; al programarlo, la salida de W7 se endereza para caer en el mismo punto.
- **Static** no enseña la barra de vida: sus misiones son de notas y fallos. Quien llega desde W7 tiene la tienda enseguida; desde W1X hay que pasar antes por `w8-1`, `w8-2` y `w8-3`.
- **Powerscaling** se gana con la Skull puesta (fallos dobles, EXP doble): se compra en la tienda de este mismo mundo.
- **Rempalago** quita vida al cantar pero para en el 16 %.
- El drenaje llega al final, ya con 6 teclas: los bloques azules van ahí y salen bien (comprobado al programarlo).
- Aspecto de los nodos: `w8-1` tierra roja.

### W9 · Niagara Falls

**Programado el 23/12/2026**, pendiente de su prueba a mano.

Las cataratas: los vídeos azules, y Fatality en el primer castillo.

**Recorrido.** Desde W8: `w9-1` → `w9-2` (**rojo**), con el **Purple Switch** → `w9-3` → **Cascade Keep** → `w9-4` → `w9-5` → `w9-6` → `w9-7` → **Glacier Castle** (torre 9) → la estrella a W13.

| # | Nodo | Canción | Mod | Dif. | Dur. | EXP | Por qué aquí |
|---|---|---|---|---|---|---|---|
| 1 | `w9-1` | **Looping the Rooms** | Vocaloid Pack | 3 | 2:14 | 100 | la hermana de Larping the Rooms |
| 2 | `w9-2` | **Sorry Missclick** | Bikini Horrors | 3 | 3:13 | 145 | las flechas botan: enseña la carta morada |
| 3 | `w9-3` | **Tetoris** | Vocaloid Pack | 7 | 2:23 | 172 | viene de W12, en lugar de So Sorry (él, 23/12): cada fallo mete una fila gris en un tablero |
| 4 | `castillo` | **Fatality** | Vs Sonic.exe | 7 | 2:44 | 197 | cambiada por Cornered: el ordenador se rompe, Sonic y sus ventanas de error |
| 5 | `w9-4` | **Zavodila** | Mid-Fight Masses | 3 | 2:15 | 101 | la pusiste aquí (23/12): Ruv en la iglesia, con tormenta |
| 6 | `w9-5` | **Fantasy Girl 01** | Project Funkin | 4 | 3:22 | 177 | el concierto azul de Project Funkin |
| 7 | `w9-6` | **Konton Boogie** · remix **Konton Boogie Sekai** | Vocaloid Pack | 3 / 4 | 2:35 | 224 | vídeo azul |
| 8 | `w9-7` | **Power Hour** | FNF 2024 Copy-Paste | 3 | 2:59 | 134 | el dormitorio de noche que se ladea: un respiro antes del castillo |
| 9 | `castillo-final` | **Terminated** | Vs Ourple Guy | 3 | 4:17 | 193 | la pusiste de castillo final (23/12): Ourple, y las flechas cambian de lado |

| # | Canción | Estrellas (además de superarla) | Premio por todas | Bloques |
|---|---|---|---|---|
| 1 | Looping the Rooms | tocar 5 ecos o menos · no tocar ninguno | — | 2 rojos |
| 2 | Sorry Missclick | combo de 150 · encontrar la **llave escondida**, en la persecución por los pasillos | **Abre el Purple Switch** | 3 morados |
| 3 | Tetoris | que el tablero no pase de 6 filas · acabar con el tablero vacío | — | 2 amarillos |
| 4 | Fatality | nunca más de 8 ventanas de error abiertas · sin cartas ni objetos | Nota **BLUE SCREEN** (abre Glitcher) | 2 amarillos |
| 5 | Zavodila | no bajar nunca del 40 % de vida · morir una vez y ganar: que te salve un 1-Up | — | 2 azules |
| 6 | Fantasy Girl 01 | fallar 3 palmas o menos · acertarlas todas | **Glow Stick** | 2 cafés |
| 7 | Konton Boogie | el remix · no tocar ningún pincho · combo de 200 | — | 2 rojos |
| 8 | Power Hour | que la oscuridad no pase de la mitad · sin cartas ni objetos | — | 2 cafés |
| 9 | Terminated | el danmaku · menos de 25 fallos · más del 94 % | — | 2 morados |

| # | Canción | Mecánicas que tiene hoy | Lo que se le agrega | Cartas |
|---|---|---|---|---|
| 1 | Looping the Rooms | — | **Notas repetidas**: algunas dejan detrás un eco falso, malo, que no se toca | roja |
| 2 | Sorry Missclick | Las flechas botan en la segunda mitad y acaban en el centro | **Sabotaje sin cura**: mientras la pantalla parpadea en rojo nada cura · **llave escondida** en la persecución | morada · naranja |
| 3 | Tetoris | — | **Tablero que se llena**: cada fallo mete una fila gris, 20 notas seguidas borran una y con 12 pierdes (números míos, le valen) | amarilla |
| 4 | Fatality | Ventanas de error que se cierran con el ratón; con 15 abiertas mueres | Se **conecta la amarilla**: la mitad de las ventanas no llega a abrirse | amarilla |
| 5 | Zavodila | — | **Ruv quita vida**: cada nota suya baja un poco la barra, sin matar | azul |
| 6 | Fantasy Girl 01 | — | **Palmas**: notas de ESPACIO en el estribillo, como las de Execution Clap | café |
| 7 | Konton Boogie (y el remix) | — | **Notas con pinchos**, como los de su pelo: malas, que no se tocan | roja |
| 8 | Power Hour | La pantalla se ladea en cada pulso | **Te duermes** (idea suya): cada cierto rato la pantalla y el audio se van apagando y hay que pulsar ESPACIO muchas veces para despertar; **si te duermes del todo, pierdes** | morada · café: te despierta sola |
| 9 | Terminated | Las flechas cambian de lado mientras canta GF | **Fuego sin cura**: mientras arde la pantalla nada cura | morada · naranja |

- **Mecánicas, misiones y objetos, elegidos por él** (23/12, noche), canción por canción. Los bloques son míos: donde la carta sirve. **Se programa después de las maquetas** del audio, la piel y los diálogos.
- **Looping the Rooms** y **Fantasy Girl 01** tienen la misma misión en dos niveles, fácil y perfecta: el que la hace perfecta gana las dos de una vez.
- **Zavodila**: la del 1-Up y la del 40 % no salen en la misma partida; las estrellas se suman entre partidas. Lleva un tipo de misión nuevo, `revive` («Win after a 1-Up saves you»).
- La **llave** de Sorry Missclick solo da su estrella, como la de Silly Billy. Sale en la persecución por los pasillos con puertas, que es la segunda mitad del vídeo `amongusviralscene`: de 2:50 a 3:01 (el vídeo empieza en 2:38).
- Con W8 y W9 las cartas sirven en: morada 26, verde 14, azul 13, café 13, roja 10, amarilla 8 y naranja 8. Para W10 en adelante hacen falta **naranjas y amarillas**. W9 pasa de 24 a 30 estrellas, contando la del interruptor.
- **Fatality** viene de W5, cambiada por Cornered (22/12): es el pico de W9, un 7. Cierra ventanas con el ratón y al acabar sale una nota con BLUE SCREEN. No pega con las cataratas; se revisa al llegar a W9.
- **Las cuatro de Vocaloid**: dos azules, Looping the Rooms, por ser la hermana de Larping the Rooms (W8), y **Tetoris**, amarilla, que entró por So Sorry (cambio de él, 23/12). So Sorry vuelve al mapa en W3X.
- **Tetoris** (un 7, el segundo pico de W9) lleva la mecánica elegida por él: el **tablero que se llena**. Cada fallo mete una fila gris, cada 20 notas seguidas borran una y con 12 filas pierdes; la carta amarilla deja fuera la mitad de las filas y cada bloque amarillo borra 3. Los números son míos y le valen (23/12); se ajustan jugando.
- **Sorry Missclick** hace botar las flechas y abre el Purple Switch: con la morada, vuelves y se quedan quietas.
- **Terminated** es el castillo final (él, 23/12), con el danmaku. Miles de Likes pasa a W10.
- **Zavodila** entra en `w9-4` (él, 23/12), a cambio de I'm Talking to You.
- **Fantasy Girl 01** da el Glow Stick, para Konton Boogie, Power Hour y Terminated.
- Aspecto de los nodos: `w9-6` tierra amarilla.

### W10 · Dwelling of Doom

**Mecánicas y misiones elegidas por él canción por canción (23 y 24/12/2026). Sin programar: no se empieza hasta que lo diga.** Los bloques son míos.

Las tuberías viejas: consolas antiguas, juegos piratas y sitios abandonados.

**Recorrido.** Desde W7, por la tubería oscura: `w10-1` → `w10-2` → **Rusty Castle** → `w10-3` → `w10-4` (**rojo**), con el **Brown Switch** → `w10-5` → **Sunken Castle** (torre 10) → la salida a la ciudad de W1X.

| # | Nodo | Canción | Mod | Dif. | Dur. | EXP | Por qué aquí |
|---|---|---|---|---|---|---|---|
| 1 | `w10-1` | **Golden Land** | Mario's Madness V2 | 4 | 2:20 | 122 | Game Boy |
| 2 | `w10-2` | **Perseverance** | Friday Night Dustin' | 4 | 4:09 | 218 | la pusiste aquí (23/12): Sans en el bosque, a la salida de las ruinas |
| 3 | `castillo` | **Miles de Likes** | Bikini Horrors | 6 | 5:05 | 336 | la pusiste aquí (23/12): un juego grabado en vídeo, en el castillo oxidado |
| 4 | `w10-3` | **Hito Mania** | Vocaloid Pack | 5 | 2:07 | 127 | vídeo corto: el descanso |
| 5 | `w10-4` | **Abandoned** | Mario's Madness V2 | 5 | 3:39 | 219 | la pusiste aquí (23/12): Wet World, la que se inunda, en la ciénaga |
| 6 | `w10-5` | **Dictator** | Mario's Madness V2 | 6 | 2:47 | 184 | las balas Bill matan |
| 7 | `castillo-final` | **SteamUnlocked** | Bikini Horrors | 4 | 6:08 | 322 | la pusiste de castillo final (23/12): el juego pirata, con su batalla de esquivar |

| # | Canción | Estrellas (además de superarla) | Premio por todas | Bloques |
|---|---|---|---|---|
| 1 | Golden Land | menos de 10 fallos · ganar con una Gold Coin en uso | — | 1 naranja |
| 2 | Perseverance | esquivar el Gaster Blaster · más del 90 % | — | 1 café |
| 3 | Miles de Likes | menos de 27 fallos · sin cartas ni objetos | **Real Like** | 2 verdes |
| 4 | Hito Mania | que la batería no baje del 30 % · combo de 240 | — | 2 amarillos |
| 5 | Abandoned | que el agua no cubra media pantalla · menos de 17 fallos | **Abre el Brown Switch** | 1 amarillo |
| 6 | Dictator | menos de 17 fallos · combo de 270 | — | 2 rojos |
| 7 | SteamUnlocked | el danmaku · 3 golpes en la batalla o menos · menos de 20 fallos | — | 2 amarillos |

| # | Canción | Mecánicas que tiene hoy | Lo que se le agrega | Cartas |
|---|---|---|---|---|
| 1 | Golden Land | — | **Mario .EXE no deja curarte**: desde que se vuelve malo (0:45), ratos en los que nada cura | naranja |
| 2 | Perseverance | Fallos ×2; el Gaster Blaster con ESPACIO | nada | café |
| 3 | Miles de Likes | Sustos a pantalla completa; la barra de vida no se ve | nada | verde |
| 4 | Hito Mania | — | **Batería del móvil**: cada fallo la baja, las rachas la cargan y a 0 % se apaga y pierdes; con menos del 20 %, la pantalla se oscurece | amarilla · verde |
| 5 | Abandoned | Inundación cinco veces; las Water Notes la bajan | **El agua es un contador**: con la amarilla, la mitad de las Water Notes que falles la bajan igual | amarilla |
| 6 | Dictator | Balas Bill: si se escapa una, mueres | Con la **roja**, dejar pasar una bala no mata | roja |
| 7 | SteamUnlocked | Batalla de esquivar; 5 corazones | nada | amarilla · roja |

- El hilo es **lo viejo y lo pirata**: Game Boy, Nintendo 64, una DS, un juego grabado en vídeo y otro descargado.
- **Reparto suyo (23/12):** **SteamUnlocked** es el castillo final, **Miles de Likes** va en Rusty Castle y **Abandoned** en `w10-4`. **Perseverance** llega de W11 a `w10-2` y **Choma** se queda sin nodo.
- **Por revisar:** los premios se quedan en el nodo: el Brown Switch lo abre ahora Abandoned. Miles de Likes da un Real Like (él, 23/12; antes, la Air Bubble).
- **Perseverance** tiene un solo Gaster Blaster, que deja la vida casi a cero: su bloque café lo esquiva y da la estrella; la carta café y el Task Manager también lo esquivan, pero cuenta como golpe (la regla de W2). La carta café se consigue en este mundo, así que hay que volver a por ella.
- **Golden Land** pide una Gold Coin en uso: sale por 500 y devuelve el 25 % de la EXP.
- **Dictator** mata si fallas una bala Bill: el 1-Up te salva una vez.

### W11 · Sky Sanctuary

**Mecánicas y misiones elegidas por él canción por canción (23 y 24/12/2026). Sin programar: no se empieza hasta que lo diga.** Los bloques son míos.

La nieve: Papyrus y sus huesos, Cirno con su hielo y los vídeos celestes.

**Recorrido.** Desde W7, por la estrella: `w11-1` → `w11-2` → `w11-3` (**rojo**, la tubería helada a W1X) → **Frost Castle** → `w11-4` (**casa**) → `w11-5` → **Snow Tower** (torre 11) → la estrella a W12.

| # | Nodo | Canción | Mod | Dif. | Dur. | EXP | Por qué aquí |
|---|---|---|---|---|---|---|---|
| 1 | `w11-1` | **Parasite** | Entity | 3 | 2:06 | 94 | la pusiste aquí (23/12): el vacío, a la llegada |
| 2 | `w11-2` | **Baumkuchen End Credits** | Vocaloid Pack | 5 | 2:26 | 146 | vídeo celeste, entre nubes |
| 3 | `w11-3` | **Kinemorto** | Friday Night Dustin' | 5 | 3:13 | 193 | Papyrus en el río de Snowdin; la tubería helada a W1X |
| 4 | `castillo` | **It's Complicated (Sayori Mix)** | Doki Doki Takeover Plus | 3 | 2:28 | 111 | la pusiste de castillo (23/12): Sayori en el club de Doki Doki |
| 5 | `w11-4` | **Perfect Math** | Cirno's Funky Rappin' | 3 | 2:06 | 94 | casa: Cirno y sus notas de hielo; respiro |
| 6 | `w11-5` | **Young Girl A** | Vocaloid Pack | 3 | 4:02 | 182 | vídeo celeste |
| 7 | `castillo-final` | **Bonetravaganza** | Friday Night Dustin' | 8 | 5:49 | 454 | Papyrus, con Sans y Undyne: castillo largo |

| # | Canción | Estrellas (además de superarla) | Premio por todas | Bloques |
|---|---|---|---|---|
| 1 | Parasite | acabar con más del 60 % de vida · menos de 10 fallos | — | 1 azul |
| 2 | Baumkuchen End Credits | menos de 25 fallos · combo de 250 | — | 1 naranja |
| 3 | Kinemorto | más del 82 % · menos de 25 fallos | **Papyrus' Spaghetti** | 2 morados y 1 verde |
| 4 | It's Complicated (Sayori Mix) | más del 92 % · menos de 8 fallos | — | 1 verde |
| 5 | Perfect Math | no tocar ni una nota de hielo · bad + shit + fallos ≤ 9 | **Cirno's 9** | 1 rojo |
| 6 | Young Girl A | no tocar ninguna nota tachada · combo de 300 | — | 1 rojo |
| 7 | Bonetravaganza | el danmaku · menos de 45 fallos · más del 85 % | — | 3 verdes |

| # | Canción | Mecánicas que tiene hoy | Lo que se le agrega | Cartas |
|---|---|---|---|---|
| 1 | Parasite | — | **El parásito te chupa vida**: cada nota del rival baja un poco la barra, sin matar | azul |
| 2 | Baumkuchen End Credits | — | **Lluvia sin cura** en las partes grises · **títulos de crédito** que suben por encima de las notas | naranja · verde |
| 3 | Kinemorto | Fallos ×2; notas STOLEN; huesos que tapan; flechas que rebotan | nada | verde · morada |
| 4 | It's Complicated (Sayori Mix) | — | **Nubes de lluvia** que tapan parte de las flechas a ratos | verde |
| 5 | Perfect Math | Notas de hielo que no se tocan | nada | roja |
| 6 | Young Girl A | — | **Notas tachadas**: malas, con el tachón negro del vídeo | roja |
| 7 | Bonetravaganza | Fallos ×2; huesos y barras que tapan | nada | verde |

- **Reparto suyo (23/12):** **It's Complicated** es el castillo y **Parasite** abre el mundo, en `w11-1`. Perseverance se va a W10 y You Are se queda sin nodo, solo en Freeplay.
- **Kinemorto** tiene 15 notas que cuentan siempre como BAD: ahí sirve el Tsundere Cupcake de W6. Da los Papyrus' Spaghetti.
- **Perfect Math** da el Cirno's 9 y enseña las notas de hielo en una canción fácil.
- Los huesos de **Bonetravaganza** y **Kinemorto** tapan la pantalla: es donde más luce la carta verde. Falta programarla ahí.

### W12 · Circle of the Moon

**Mecánicas y misiones elegidas por él canción por canción (23 y 24/12/2026). Sin programar: no se empieza hasta que lo diga.** Los bloques son míos.

El cielo: un eclipse, un esqueleto gigante y la luna de Sakuya.

**Recorrido.** Desde W11: `w12-1` → `w12-2` → `w12-3` → **Star Castle** (torre 12) → `w12-4`, que es la luna → `w12-5` (**rojo**), con dos estrellas: a W2X y a la isla de W1X.

| # | Nodo | Canción | Mod | Dif. | Dur. | EXP | Por qué aquí |
|---|---|---|---|---|---|---|---|
| 1 | `w12-1` | **Override** · remix **Override Sekai** | Vocaloid Pack | 5 / 4 | 2:19 | 242 | vídeo amarillo |
| 2 | `w12-2` | **Monitoring** · remix **Monitoring Best Friend Remix** | Vocaloid Pack | 6 / 6 | 3:01 | 400 | la pusiste aquí (23/12): vídeo, ojos en la oscuridad |
| 3 | `w12-3` | **Ultra Field** | Gorefield | 7 | 3:12 | 230 | la pusiste aquí (23/12): el Sans gigante de huesos |
| 4 | `castillo` | **Trick or Trouble** | Bikini Horrors | 8 | 8:39 | 675 | la pusiste de castillo (23/12): Halloween, de noche |
| 5 | `w12-4` | **Lunadial** | Touhou Funkin' | 9 | 2:43 | 228 | el nivel que es la luna |
| 6 | `w12-5` | **Godspeed** | Vs Sonic.exe | 7 | 6:04 | 437 | la pusiste aquí (23/12): el eclipse cierra la luna; no se cura |

| # | Canción | Estrellas (además de superarla) | Premio por todas | Bloques |
|---|---|---|---|---|
| 1 | Override | el remix · no tocar ninguna nota con error · más del 93 % | — | 1 rojo |
| 2 | Monitoring | el remix · que el ojo no te pille nunca · más del 91 % | — | 2 cafés |
| 3 | Ultra Field | no tocar ni una nota azul · menos de 17 fallos | — | 2 rojos |
| 4 | Trick or Trouble | el danmaku · esquivar todos los semáforos · 3 notas trampa o menos | — | 2 cafés y 2 rojos |
| 5 | Lunadial | no fallar ningún cuchillo · más del 88 % | **Moon Dial** | 2 rojos |
| 6 | Godspeed | acabar con más del 50 % de vida · menos de 10 fallos | **Abre la estrella a W1X** | 3 naranjas |

| # | Canción | Mecánicas que tiene hoy | Lo que se le agrega | Cartas |
|---|---|---|---|---|
| 1 | Override | — | **Notas con error**: malas, con una X. También en Sekai | roja |
| 2 | Monitoring | — | **Esconderse**: se abre el ojo, avisa y hay que pulsar ESPACIO; si no, quita vida. También en el remix | café |
| 3 | Ultra Field | Notas azules que no se tocan y naranjas que sí, con el doble de daño | nada | roja · morada |
| 4 | Trick or Trouble | Semáforos con ESPACIO; notas trampa | nada | café · roja |
| 5 | Lunadial | Cuchillos (fallar uno quita casi media barra) y relojes (frenan) | Con la **roja**, el cuchillo fallado cuenta como uno normal y los relojes no frenan | roja |
| 6 | Godspeed | Nada cura | nada | naranja |

- **Reparto suyo (23/12):** **Monitoring** va en `w12-2`, con su remix, **Ultra Field** en `w12-3`, **Trick or Trouble** es el castillo y **Godspeed** pasa a `w12-5`.
- **Godspeed** no cura: la carta naranja ya funciona y sus tres bloques abren ratos en los que sí. **Por revisar:** ahora sus estrellas abren la estrella a W1X, así que para ir por ahí hay que sacarlas todas.
- **Trick or Trouble** junta semáforos y notas trampa: café y roja a la vez.
- **Ultra Field** es para la carta roja: las notas azules no se tocan y el daño es doble.
- **Lunadial** es la luna del mapa: da el Moon Dial, que ensancha los aciertos.
- Aspecto de los nodos: `w12-1` tierra amarilla, `w12-2` tierra amarilla.

### W2X · Belmont Pass

**Mecánicas y misiones elegidas por él canción por canción (23 y 24/12/2026). Sin programar: no se empieza hasta que lo diga.** Los bloques son míos.

El paso de los Belmont: las vampiras de la mansión roja, Sonic.exe y el castillo hundido. Tres brazos: el de W5, el de W12 y el de W13.

**Recorrido.** Tres brazos que se juntan en **Fossil Castle**, el castillo hundido, que es la puerta de la cueva a W14. De W5: `x2-1` → `x2-2`. De W12: `x2-3` → `x2-4`. De W13: `x2-6` → la tubería morada (con el ramal de W5) → `x2-5`. Hoy basta acabar un brazo para abrir el castillo.

| # | Nodo | Canción | Mod | Dif. | Dur. | EXP | Por qué aquí |
|---|---|---|---|---|---|---|---|
| 1 | `x2-1` | **Ego Renegade Boy** | Vocaloid Pack | 4 | 3:18 | 173 | brazo de W5: vídeo naranja y negro |
| 2 | `x2-2` | **Flowering Night** | Touhou Funkin' | 9 | 3:35 | 301 | suelta (mío): Sakuya en la mansión roja, la casa de las vampiras |
| 3 | `x2-3` | **Crossed Out** · remix **Crossed Out Nightmare** | Indie Cross: Crossed Out | 8 / 8 | 5:44 | 894 | la pusiste aquí (23/12): el enfrentamiento de Indie Cross, en el brazo de W12 |
| 4 | `x2-4` | **Scarlet** | Touhou Funkin' | 6 | 2:01 | 133 | brazo de W12, viene de W4: Flandre, la vampira, en su mansión |
| 5 | `x2-6` | **Ievan Polkka** · remix **Ievan Polkka BF Mix** | Vocaloid Pack | 7 / 4 | 2:29 | 308 | la pusiste aquí (23/12): brazo de W13 |
| 6 | `x2-5` | **Too Slow** | Vs Sonic.exe | 4 | 3:37 | 190 | la pediste aquí (23/12): Sonic.exe en la isla de abajo; portada el 23/12 |
| 7 | `castillo` | **Cataclysm** | Gorefield | 8 | 7:55 | 618 | la pusiste de castillo (23/12): larguísimo, cinco fases, delante de la cueva a W14 |

| # | Canción | Estrellas (además de superarla) | Premio por todas | Bloques |
|---|---|---|---|---|
| 1 | Ego Renegade Boy | que el ego no baje de la mitad · más del 92 % | — | 1 amarillo |
| 2 | Flowering Night | no fallar ningún cuchillo · menos de 60 fallos | — | 2 rojos |
| 3 | Crossed Out | el remix · 5 golpes o menos | **Pet Rock** | 3 cafés |
| 4 | Scarlet | no tocar ni una nota de Flandre · menos de 25 fallos | Nota **CHOMASTERED** (abre Choma) | 3 rojos |
| 5 | Ievan Polkka | el remix · acertar todas las vueltas del puerro · menos de 25 fallos | **Leek** | 1 café y 1 morado |
| 6 | Too Slow | no fallar ninguna Static Note · menos de 20 fallos | — | 1 morado |
| 7 | Cataclysm | más del 85 % · no bajar nunca del 20 % de vida · 3 golpes o menos al corazón | Key item **Garfield's Plush** | 1 morado, 1 azul, 1 verde y 1 rojo |

| # | Canción | Mecánicas que tiene hoy | Lo que se le agrega | Cartas |
|---|---|---|---|---|
| 1 | Ego Renegade Boy | — | **Ego**: los fallos lo bajan, las rachas lo suben y a cero pierdes; con el ego bajo, la **estática** de la tele tapa las flechas | amarilla · verde |
| 2 | Flowering Night | Cuchillos y relojes | Los cuchillos, con la **roja**, como en Lunadial | roja |
| 3 | Crossed Out | Ocho actos con ataques, notas malas y tinta | nada | café · roja · verde |
| 4 | Scarlet | Notas de Flandre | nada | roja |
| 5 | Ievan Polkka | — | **Girar el puerro**: notas de ESPACIO, como las palmas de Fantasy Girl 01 · **flechas que giran** en el estribillo | café · morada |
| 6 | Too Slow | Static Notes; flechas que ondulan; sustos | Se conectan la **verde** (estática y sustos) y la **morada** | verde · morada |
| 7 | Cataclysm | — | Una cosa por fase: **cielo**, flechas que se mueven · **castigo**, los ángeles quitan vida · **lasaña**, trozos que tapan y notas de lasaña mala · **Undertale**, corazón · **rayo**, las cuatro a ratos | roja · verde · azul · morada |

- **Niebla escarlata (pedido por él, 22/12):** filtro rojo con bancos de niebla, como en *Touhou 6*. **El castillo se cambia por `x2-5`**, el nodo del agua, y pasa a ser un **castillo hundido** (dibujo aprobado: `.claude/maquetas-filtros/castillo.py`). El terreno, con los bordes que trazó él: más achaflanado, y las islas del centro y de abajo, en espejo consigo mismas (`.claude/maquetas-filtros/terreno_w2x.py`).
- **Reparto suyo (23/12):** **Crossed Out**, con Nightmare, llega de W13 a `x2-3`; **Ievan Polkka** va en `x2-6`, con la Leek; **Too Slow**, de VS Sonic.exe, en `x2-5` (portada el 23/12), y **Cataclysm** es el castillo. Flowering Night se queda en `x2-2`.
- **Scarlet** es para la carta roja.
- Aspecto de los nodos: `x2-3` tierra amarilla, `x2-6` tierra amarilla.

### W13 · Valley of Despair

**Mecánicas y misiones elegidas por él canción por canción (23 y 24/12/2026). Sin programar: no se empieza hasta que lo diga.** Los bloques son míos.

El valle de lava, con cuatro castillos. En la isla de Bowser, la puerta al Lost World.

**Recorrido.** Desde W1X: `w13-1` → `w13-2` → `w13-3` (**casa**) → `w13-4` → `w13-5` → **Ember Keep** → `w13-6` → `w13-7` → **Skull Castle** (torre 13) → la escalera a W2X. En la isla, llegando de W9 por la estrella: **Gate Castle** → **Bowser's Castle** → el Lost World.

| # | Nodo | Canción | Mod | Dif. | Dur. | EXP | Por qué aquí |
|---|---|---|---|---|---|---|---|
| 1 | `w13-1` | **YARARARA** | Vocaloid (Teto) | 5 | 2:34 | 154 | viene de W7: Teto bajo un cielo rojo, sobre las ruinas |
| 2 | `w13-2` | **Lore** | Vs Ourple Guy | 6 | 3:34 | 235 | Ourple |
| 3 | `w13-3` | **Medicine** | Vocaloid Pack | 6 | 2:00 | 132 | casa: vídeo corto |
| 4 | `w13-4` | **Laughing Fit** | Vocaloid Pack | 8 | 1:57 | 152 | la pusiste aquí (23/12): el concierto de Miku, corta y densa |
| 5 | `w13-5` | **Thermal Shock** | Friday Night Dustin' | 7 | 4:31 | 325 | el Core de Dustin': lava, y las notas curan menos |
| 6 | `castillo` | **Suffering Siblings** · remix **Suffering Siblings V3** | Pibby: Apocalypse | 8 / 9 | 5:19 | 1107 | suelta (mío): el apocalipsis de Pibby vuelve, en el valle de la desesperación |
| 7 | `w13-6` | **Blackened** | FNF 2024 Copy-Paste | 8 | 4:33 | 355 | nueva en el mapa: el juicio de Danganronpa, en el valle de la desesperación |
| 8 | `w13-7` | **Shotgun Shell** | Entity | 2 | 2:11 | 82 | suelta (mío): sobraba de W1X; es la que peor encaja |
| 9 | `castillo-final` | **Let There Be Light** | Hit Single | 7 | 5:07 | 368 | viene del castillo de W1, ya como un 7 (él, 23/12): los rayos del jefe |
| 10 | `castillo-isla` | **Hellbent** | Vs Sonic.exe | 6 | 3:23 | 223 | la pediste aquí (23/12): Lord X en el castillo de la puerta; portada el 23/12 |
| 11 | `castillo-bowser` | **Broken Reality** | Friday Night Dustin' | 8 | 7:35 | 592 | isla: el castillo grande, el de Bowser, larguísimo; abre el Lost World |

| # | Canción | Estrellas (además de superarla) | Premio por todas | Bloques |
|---|---|---|---|---|
| 1 | YARARARA | no bajar nunca del 30 % de vida · más del 93 % | — | 1 azul |
| 2 | Lore | dar cuerda siempre a tiempo · combo de 400 | **Wind-up Key** | 2 cafés |
| 3 | Medicine | no tocar ninguna pastilla mala · más del 93 % | — | 1 naranja y 1 rojo |
| 4 | Laughing Fit | más del 91 % | — | 1 morado |
| 5 | Thermal Shock | que la temperatura no pase del 70 % · 2 golpes o menos al corazón | **Ice Flower** | 2 amarillos y 1 naranja |
| 6 | Suffering Siblings | el remix · menos de 40 fallos | — | 2 azules |
| 7 | Blackened | rebatir todas las mentiras · 2 golpes o menos al corazón | — | 2 cafés |
| 8 | Shotgun Shell | esquivar todos los escopetazos · combo completo | — | 1 amarillo y 1 café |
| 9 | Let There Be Light | el danmaku · recibir 5 rayos o menos · esquivar todos los rayos | Nota **PIPIPI CRIES** (abre PoPiPo) | 3 cafés |
| 10 | Hellbent | acabar con más del 50 % de vida · menos de 17 fallos | Key item: **la nota con el código** de Raymond (`docs/PLAN_RAYMOND.md`) | 2 azules y 1 naranja |
| 11 | Broken Reality | fallar 2 ataques o menos · menos de 33 fallos · **Survive Raymond** | Abre el Lost World **al sobrevivir a Raymond** | 2 azules y 2 morados |

| # | Canción | Mecánicas que tiene hoy | Lo que se le agrega | Cartas |
|---|---|---|---|---|
| 1 | YARARARA | — | **Teto te quita vida** en los estribillos, sin matar | azul |
| 2 | Lore | — | **Dar cuerda** al traje de resorte: cada cierto rato, ESPACIO varias veces; si no llegas, quita vida | café |
| 3 | Medicine | — | **Pastillas**: las notas normales no curan, solo unas pastillas, y bastante; otras, de otro color, hacen daño | naranja · roja |
| 4 | Laughing Fit | — | **Ataque de risa**: Miku se ríe y las flechas tiemblan unos segundos | morada |
| 5 | Thermal Shock | Fallos ×2; las notas curan menos | **Termómetro**: sube con los fallos y al máximo pierdes; lo bajan unas **flechas de hielo** (las de Perfect Math) al pulsarlas · **fase homicida sin cura** · **fase de corazón** | amarilla · naranja |
| 6 | Suffering Siblings | Espadas; el rival quita vida | nada | azul |
| 7 | Blackened | — | **¡Protesto!**: en los tramos en rojo salen mentiras y hay que pulsar ESPACIO a tiempo; si no, quitan vida · a ratos, **fase de corazón** | café |
| 8 | Shotgun Shell | — | **Cartuchos**: 6; cada fallo gasta uno, las rachas recargan y sin ninguno pierdes · **escopetazos** con aviso y ESPACIO | amarilla · café |
| 9 | Let There Be Light | Rayos con ESPACIO | nada | café |
| 10 | Hellbent | Las flechas del rival se mueven | **Lord X te quita vida** toda la canción, sin matar · **en el infierno nada cura** | azul · naranja |
| 11 | Broken Reality | Fallos ×2; ataques con ESPACIO; el rival quita vida; flechas que cambian de sentido | Al ganarla, la **batalla secreta contra Raymond** (`docs/PLAN_RAYMOND.md`) | café · azul · morada |

- Casi todo lleva drenaje, ataques o notas que no se tocan: es el mundo donde más hay que elegir las cartas.
- **Reparto (23/12):** Cataclysm se va a W2X y Chaos a W7 (él), y **Laughing Fit** entra en `w13-4` a cambio de No Hero (él). En Ember Keep, **Suffering Siblings** con la V3 de remix, y en `w13-7`, **Shotgun Shell** (las dos, mías y sin confirmar). Shotgun Shell es la que peor encaja en la lava. En la isla, **Hellbent**, de VS Sonic.exe (**por portar**), ocupa **Gate Castle**, donde estaba Crossed Out (él).
- **Let There Be Light** es el castillo final, **Skull Castle**, con dificultad 7 y su nota PIPIPI CRIES, que ahora sale aquí (él, 23/12). El danmaku se queda en el castillo. Se llega ya con la carta café de W10, que esquiva los rayos, pero cuentan como golpes para la estrella; los de los bloques cafés, no.
- **Broken Reality** pasa al castillo grande, **Bowser's Castle**, y ahora el Lost World lo abre **sobrevivir a Raymond** al ganarla (él, 24/12; antes bastaba con superarla).

### W14 · Abyss of Sorrow

**Mecánicas y misiones elegidas por él canción por canción (23 y 24/12/2026). Sin programar: no se empieza hasta que lo diga.** Los bloques son míos.

El final: de 7 a 9, y los tres castillos más duros.

**Recorrido.** Desde la cueva de W2X: `w14-1` → `w14-2` → `w14-3` (**casa**) → `w14-4` → `w14-5` → **Black Keep** → `w14-6` → `w14-7` → `w14-8` (**casa**) → `w14-9` → **Dread Castle** (torre 14) → **Bowser's Castle**, el final.

| # | Nodo | Canción | Mod | Dif. | Dur. | EXP | Por qué aquí |
|---|---|---|---|---|---|---|---|
| 1 | `w14-1` | **Akage Reimagined** | Akage Reimagined | 8 | 2:18 | 179 | golpes de vida a tiempo fijo |
| 2 | `w14-2` | **No Hero Remix** | Pibby: Apocalypse | 7 | 2:08 | 154 | la pusiste aquí (23/12): Pibby, una espada fallada mata |
| 3 | `w14-3` | **Toxic Gossip Train** | Vocaloid Pack | 7 | 2:52 | 206 | la pusiste aquí (23/12): vídeo, en la casa |
| 4 | `w14-4` | **You Can't Run** | Vs Sonic.exe | 7 | 2:41 | 193 | Sonic.exe: su vídeo final anuncia Triple Trouble |
| 5 | `w14-5` | **Markov** | Doki Doki Takeover: Bad Ending | 7 | 3:51 | 277 | el final malo de Doki Doki |
| 6 | `castillo` | **Termination** | QT | 9 | 5:16 | 442 | QT: sierras, castillo largo |
| 7 | `w14-6` | **Ballistic** | V.S. Whitty X-PANSION | 9 | 2:33 | 214 | Whitty, la última |
| 8 | `w14-7` | **Mesmerizer** | Vocaloid Pack | 9 | 2:36 | 218 | vídeo |
| 9 | `w14-8` | **Epiphany (Lyrics)** · remix **Epiphany** | Doki Doki Takeover Plus | 8 / 9 | 3:10 | 513 | casa: Monika; el remix es la de las notas que matan |
| 10 | `w14-9` | **Demise** | Mario's Madness V2 | 9 | 3:37 | 304 | la más densa de Mario's Madness |
| 11 | `castillo-14` | **Triple Trouble** | Vs Sonic.exe | 9 | 8:28 | 711 | castillo larguísimo: Sonic.exe |
| 12 | `castillo-final` | **Unbeatable** | Mario's Madness V2 | 9 | 10:36 | 890 | el último castillo: la más larga del juego |

| # | Canción | Estrellas (además de superarla) | Premio por todas | Bloques |
|---|---|---|---|---|
| 1 | Akage Reimagined | menos de 28 fallos · sin cartas ni objetos | — | 2 azules y 1 naranja |
| 2 | No Hero Remix | no tocar ni una nota Glitch · menos de 25 fallos | — | 1 rojo y 1 azul |
| 3 | Toxic Gossip Train | no pasar nunca de 15 rumores · combo de 250 | — | 2 amarillos |
| 4 | You Can't Run | 3 Phantom Notes o menos · menos de 30 fallos | — | 2 rojos |
| 5 | Markov | no tocar ninguna nota de Markov · menos de 40 fallos | — | 2 rojos |
| 6 | Termination | 1 sierra o menos · menos de 80 fallos | **Return by Death Syringe** | 2 cafés y 2 morados |
| 7 | Ballistic | devolver todas las bombas · más del 82 % | — | 2 amarillos y 1 café |
| 8 | Mesmerizer | acertar todo el Quiz Time · combo de 250 | **Lemon** | 2 morados |
| 9 | Epiphany (Lyrics) | el remix · menos de 45 fallos | — | 2 rojos en Epiphany |
| 10 | Demise | esquivar todos los pisotones · más del 82 % | — | 2 cafés |
| 11 | Triple Trouble | el danmaku · 10 Phantom Notes o menos · menos de 110 fallos | — | 3 rojos y 2 azules |
| 12 | Unbeatable | menos de 120 fallos · sin cartas ni objetos | El final: **meter el código** (`docs/PLAN_RAYMOND.md`) | 1 verde, 1 rojo, 1 azul y 1 morado |

| # | Canción | Mecánicas que tiene hoy | Lo que se le agrega | Cartas |
|---|---|---|---|---|
| 1 | Akage Reimagined | 39 golpes a tiempo fijo; de 60 a 70 s no se cura | La **azul** evita los golpes; la naranja, como está | azul · naranja |
| 2 | No Hero Remix | Espadas que matan; notas Glitch; el rival quita vida | nada | roja · azul |
| 3 | Toxic Gossip Train | — | **Rumores**: los fallos suman, las rachas bajan y con 30 el tren descarrila y pierdes; cuantos más, más **burbujas de chat** que tapan | amarilla · verde |
| 4 | You Can't Run | Phantom Notes | nada | roja · azul |
| 5 | Markov | — | **Notas de Markov**: malas; aquí quitan mucha vida, no matan · los **ojos** tapan | roja · verde |
| 6 | Termination | Sierras con ESPACIO; KB quita vida; pinzas | nada | café · azul · morada |
| 7 | Ballistic | La bomba, de decorado | **La mecha cuenta**: los fallos la acortan, las rachas la alargan y al final explota · **bombas** que se devuelven con ESPACIO; cada una que se escapa acorta la mecha | amarilla · café |
| 8 | Mesmerizer | — | **Hipnosis**: en los estribillos las flechas giran en espiral · **Quiz Time**: pregunta con 3 opciones y una sola buena; fallar quita el 90 % de la vida. Sin carta que ayude. Las preguntas, provisionales: las ajusta él | morada |
| 9 | Epiphany (Lyrics) | En el remix, notas de Markov que matan | nada | roja (remix) |
| 10 | Demise | — | **Pisotones** de MX: avisan y se esquivan con ESPACIO; si no, quitan vida | café |
| 11 | Triple Trouble | Phantom, Static y Ring Notes; el rival quita vida | nada | roja · azul |
| 12 | Unbeatable | Golpes que quitan vida; un tramo en que fallar mata | Los tres primeros niveles, como en el mod; en la **mezcla final**, las cuatro a la vez: interferencias que tapan, notas de pato malas, Bowser quita vida y flechas que se mueven | verde · roja · azul · morada |

- **Reparto suyo (23/12):** **No Hero** entra en `w14-2` y **Toxic Gossip Train** en la casa, `w14-3`. Unbeatable sigue de castillo final.
- **Akage** tiene un tramo (60-70 s) sin curar: un bloque naranja justo ahí.
- **Triple Trouble** y **Termination** llevan cinco y cuatro bloques: son las dos que más mecánicas mezclan.
- **Epiphany** (el remix) tiene las mismas notas de Markov que Your Demise: matan de un toque.

### WL · Lost World REFLUX

**Mecánicas y misiones elegidas por él canción por canción (23 y 24/12/2026). Sin programar: no se empieza hasta que lo diga.** Los bloques son míos.

Lo más raro y lo más difícil, con Hakurei II de castillo.

**Recorrido.** Desde W13: `wl-1` → `wl-2` → `wl-3` → `wl-4` → **Lost Castle** → el **Black Switch** → la tubería dorada a W3X.

| # | Nodo | Canción | Mod | Dif. | Dur. | EXP | Por qué aquí |
|---|---|---|---|---|---|---|---|
| 1 | `wl-1` | **Ghost Train** | Ghost Train | 8 | 2:34 | 200 | el vídeo lo tapa todo |
| 2 | `wl-2` | **OEEA** | Vs OEEA Cat | 10 | 1:47 | 160 | el gato |
| 3 | `wl-3` | **Night of Nights** · remix **Night of Nights (Classic)** | Touhou Funkin' | 10 / 5 | 3:23 | 495 | Touhou: la más difícil del juego |
| 4 | `wl-4` | **Rabbit Hole** · remix **Rabbit Hole Metal** | Vocaloid Pack | 9 / 10 | 2:42 | 470 | la más densa de Vocaloid |
| 5 | `castillo` | **Hakurei II** | Hakurei II | 9 | 8:01 | 673 | castillo larguísimo: Reimu y sus balas |

| # | Canción | Estrellas (además de superarla) | Premio por todas | Bloques |
|---|---|---|---|---|
| 1 | Ghost Train | menos de 40 fallos · sin cartas ni objetos | — | 2 verdes |
| 2 | OEEA | más del 75 % | **Catnip** | 2 morados |
| 3 | Night of Nights | el remix · 3 notas de Flandre o menos | — | 3 rojos |
| 4 | Rabbit Hole | el remix · 3 corazones trampa o menos · menos de 60 fallos | — | 2 rojos |
| 5 | Hakurei II | acabar con 4 estrellas de vida · ganar sin gastar ni una bomba | Key item **Yin-Yang Orb** | 2 rojos |

| # | Canción | Mecánicas que tiene hoy | Lo que se le agrega | Cartas |
|---|---|---|---|---|
| 1 | Ghost Train | Vídeo que lo tapa todo; flechas que se esconden | nada | verde · morada |
| 2 | OEEA | Flechas que se mueven y rebotan | nada | morada |
| 3 | Night of Nights | Cuchillos, relojes y notas de Flandre | Los cuchillos, con la **roja**, como en Lunadial | roja |
| 4 | Rabbit Hole | — | **Corazones trampa**: rotos, malos · **caída**: en los estribillos las flechas dan vueltas despacio. También en Metal | roja · morada |
| 5 | Hakurei II | 7 estrellas de vida, notas danmaku y bombas | nada | roja |

- No cambia.
- **Ghost Train** y **OEEA** son vídeos o efectos que tapan todo: hoy la carta verde no quita nada en ellas.
- **Hakurei II** no tiene barra: son 7 estrellas de vida y 3 bombas, y sus misiones van con eso.
- Aspecto de los nodos: `wl-3` tierra amarilla, `wl-4` tierra amarilla.

### W3X · Rondo of Return

**Mecánicas y misiones elegidas por él canción por canción (23 y 24/12/2026). Sin programar: no se empieza hasta que lo diga.** Los bloques son míos.

La vuelta a casa: el club de literatura y el concierto de despedida.

**Recorrido.** Desde el Lost World: `x3-1` → `x3-2` (el bosque de setas) → **Homeward Castle** → `x3-3` → la salida a W1.

| # | Nodo | Canción | Mod | Dif. | Dur. | EXP | Por qué aquí |
|---|---|---|---|---|---|---|---|
| 1 | `x3-1` | **So Sorry** | Vocaloid Pack | 3 | 3:18 | 148 | la pusiste aquí (23/12): vídeo azul, de vuelta a casa |
| 2 | `x3-2` | **Mew 4 Mew** · remix **Mew 4 Mew (Meaner Mix)** | Mew4Mew | 6 / 7 | 2:05 | 318 | la pusiste aquí (23/12): en lugar de Miku |
| 3 | `castillo` | **World of Chaos** | ClubP Literature | 2 | 4:15 | 159 | la pusiste de castillo (23/12): el club de literatura, en broma |
| 4 | `x3-3` | **Future Sound** | Project Funkin | 3 | 3:25 | 154 | el concierto de despedida, a la puerta de casa |

| # | Canción | Estrellas (además de superarla) | Premio por todas | Bloques |
|---|---|---|---|---|
| 1 | So Sorry | acabar con 8 HP o más · no tocar ningún corazón roto | — | — |
| 2 | Mew 4 Mew | el remix · menos de 25 fallos | **Cat Ears** | — |
| 3 | World of Chaos | combo completo · no tocar notas de Markov | Key item **Love Letter** | — |
| 4 | Future Sound | acertar todas las palmas · combo de 300 | — | — |

| # | Canción | Mecánicas que tiene hoy | Lo que se le agrega | Cartas |
|---|---|---|---|---|
| 1 | So Sorry | — | **12 HP** en vez de barra: cada fallo quita 1 y las rachas devuelven 1 · **corazones rotos**: notas malas, −3 HP | amarilla · roja |
| 2 | Mew 4 Mew | Flechas que giran y se esconden | nada | morada |
| 3 | World of Chaos | — | **Notas de Markov**, malas · **HUD roto**: a ratos falla, con letras cambiadas y trozos que tapan | roja · verde |
| 4 | Future Sound | — | **Aplausos**: los fallos los bajan, las rachas los suben y a cero se acaba el concierto · **palmas** con ESPACIO en los estribillos, que los suben | amarilla · café |

- **Filtro de nieve (elegido por él, 22/12)**, y el **montículo** de `x3-3`, el que sale del mar junto a W1, pasa de hierba a nieve, con su camino lila. Programado el 23/12 (`docs/specs/overworld-map.md`).
- **Reparto suyo (23/12):** **So Sorry** en `x3-1`, **Mew 4 Mew**, con Meaner Mix, en `x3-2`, y **World of Chaos** de castillo. Daisuki y Miku quedan fuera.
- **Mew 4 Mew** y su remix son del mod Mew4Mew (portadas el 23/12): las flechas van en espiral, así que la carta morada las deja quietas. Su dificultad (6 y 7) es a ojo.
- Paseo final: sin bloques. **World of Chaos** da la **Love Letter**, el último de los cuatro key items (sección 6).


## 6. Objetos únicos

Cada uno sale una vez y se vende por el doble de la EXP de su nodo, como los de W1 a W3.

| Objeto | Sale de | Qué hace | Va bien con | Se vende por |
|---|---|---|---|---|
| **Ham Sandwich** | W1X, Su Vecindad | Por debajo de media barra, cura un 3 % por segundo | Con el Starman: remontas mientras dura | 370 |
| **Bible** | W4, Crucify (Yuri Mix) | Las cartas que lleves puestas no cobran nada: solo su parte buena | Con la morada, la vida pasa de la mitad | 348 |
| **Rosary** | W4, Gospel | El rival no puede bajarte del 40 %: los fallos sí | Silly Billy, Last Course, Rempalago, Broken Reality | 308 |
| **Old Ring** | W5, MARIO SING AND GAME RYTHM 9 | Cada 50 notas da un anillo (3 como mucho); cada anillo se come un fallo | Con el Note Block no pierdes ni el combo | 350 |
| **Task Manager** | W5, Split Dance | Los 3 primeros ataques de ESPACIO se esquivan solos | Last Course, Perseverance, Broken Reality; para la misión de esquivar siguen contando como golpe | 352 |
| **Tsundere Cupcake** | W6, Beathoven (Natsuki Mix) | Los BAD y los SHIT cuentan como GOOD | Misiones de precisión; en Kinemorto, las notas STOLEN (siempre BAD) | 218 |
| **Cold Lasagna** | W6, Mondaylovania | La vida puede pasar del 100 %: hasta un 25 % de reserva, en naranja | Drenajes largos: Rempalago, Su Vecindad, Broken Reality | 328 |
| **Dark Emerald** | W7, Chaos | Al llegar a 100 de combo, 10 s de cura doble y sin perder vida. Una vez | La guardas para una parte difícil | 426 |
| **Security Badge** | W7, Midnight | En los últimos 20 s nada quita vida | Con el Pocket Watch, que marca justo esos 20 s | 442 |
| **Stale Popcorn** | W8, Pop-a-Corn | Si acabas con el 90 % de vida o más, un 50 % más de EXP | Con los tés; se multiplica con la Gold Coin | 446 |
| **Glow Stick** | W9, Fantasy Girl 01 | Cuanto más combo, más cura cada nota: hasta un 50 % más con 200 | Con el Note Block, que guarda el combo | 354 |
| **Real Like** | W10, Miles de Likes | Una vez: el primer golpe que quitaría más del 20 % de la barra no quita nada | Notas de Flandre (42 %) y trampas de Trick or Trouble | 672 |
| **Papyrus' Spaghetti** | W11, Kinemorto | Mientras canta el rival, cura un 3 % por segundo | Drenajes y canciones de turnos largos: Silly Billy, Rempalago | 386 |
| **Cirno's 9** | W11, Perfect Math | Las 9 primeras notas malas que toques no hacen nada | Como un bloque rojo, para cualquier canción | 188 |
| **Moon Dial** | W12, Lunadial | Las ventanas de acierto son un 20 % más anchas | Con la Fire Flower (más SICK!) y el Gray P-Switch | 456 |
| **Pet Rock** | W2X, Crossed Out | Nada. Se queda en el HUD mirándote | Es la broma de Sans: solo sirve para venderla o presumir | 1788 |
| **Leek** | W2X, Ievan Polkka | Las notas largas curan el doble | Con la Cape Feather | 616 |
| **Return by Death Syringe** | W14, Termination | Una vez: al morir, la canción vuelve 15 s atrás con la vida que tenías entonces | Castillos largos; con el 1-Up, primero gasta el 1-Up | 884 |
| **Catnip** | WL, OEEA | Nada. Un gato da vueltas en el HUD al ritmo de la canción | Es la broma del Lost World: solo sirve para venderla o presumir | 320 |
| **Cat Ears** | W3X, Mew 4 Mew | Los avisos de los ataques de ESPACIO salen medio segundo antes | Last Course, Crossed Out, Termination | 636 |
| **Wind-up Key** (24/12) | W13, Lore | Los contadores de la canción (batería, rumores, temperatura, mecha, cordura...) empiezan un 25 % a tu favor | Con la amarilla | por poner |
| **Ice Flower** (24/12) | W13, Thermal Shock | Donde no se puede curar, las notas curan la mitad de lo normal | Con la naranja; en Godspeed, Hellbent, The Uprising | por poner |
| **Lemon** (24/12) | W14, Mesmerizer | En el Quiz Time tacha una respuesta mala; en las demás canciones es una broma | Solo sirve para venderlo | por poner |

- **Tsundere Cupcake** son las Safety Goggles, que ya están programadas pero no las da ningún nivel: cambian de nombre, de texto y de dibujo. Se venden hoy por 420; con la regla pasan a 218.
- **Lo que pidió él el 23/12:** los cuatro nuevos (Pet Rock, Papyrus' Spaghetti, Return by Death Syringe y Cat Ears), con el efecto que eligió, y los seis cambiados: Safety Goggles por Tsundere Cupcake,
  Chaos Emerald por Dark Emerald, Ice Cube por Cirno's 9, Air Bubble por Real Like, Spinning Cat por Catnip y un 67 en la Security Badge. Cambian de nombre y de dibujo, no de efecto; solo Cirno's 9
  pasa de 5 notas malas a 9 (mío).
- **Return by Death Syringe** es el más difícil de programar: rebobinar pide volver a colocar las notas, los fallos, el combo y lo que lleve hecho el escenario. Va con W14 y se prueba en todas las canciones;
  donde el escenario no se pueda rebobinar bien, vuelve al principio del tramo (mío).
- Los que curan o protegen la barra no hacen nada donde la vida es propia (Prey, Somari, SteamUnlocked, Hakurei II), como los de hoy.
- El dibujo de cada uno, 16x16 al estilo de Super Mario World, ya está hecho y visto por él (23/12): `.claude/plan-w4/items_ronda2.py`, función `finales()`, y las láminas `laminas/objetos_especiales_*.png`.

Los tres últimos los eligió él el 24/12/2026, sin programar. Sus dibujos: la llave, tal cual de SMW; la flor, la Fire Flower recoloreada; el limón, un sprite de SMW recoloreado.

### Key items

Idea suya (23/12). Son importantes y **no ocupan espacio del inventario**; tampoco se ponen en uso, se venden ni se tiran.

| Key item | Sale de |
|---|---|
| **Heart Locket** | W1X, The Uprising, con todas sus estrellas |
| **Garfield's Plush** | W2X, Cataclysm, con todas sus estrellas |
| **Yin-Yang Orb** | WL, Hakurei II, con todas sus estrellas |
| **Love Letter** | W3X, World of Chaos, con todas sus estrellas |

- **Por separado no hacen nada.** Hacen falta los cuatro para que el código funcione contra Raymond (él, 24/12); además tienen «su secreto propio», sin definir. Salen de los tres mundos X y del Lost World.
- Se suman dos key items de la historia: **la nota de Hellbent**, con el código, y el **TASK KILLER** (`docs/PLAN_RAYMOND.md`).
- El peluche es Pooky, el osito de Garfield (lo eligió él).
- Se ven en una página propia del inventario, KEY ITEMS, entre CARDS y HELP, con el hueco vacío de los que faltan (mío).
- La Love Letter pide un FC de World of Chaos, que es una canción de dificultad 2.

## 7. Códigos

| Nota | Sale de | Abre |
|---|---|---|
| **BLUE SCREEN** | Fatality (W9): todas las estrellas | Glitcher, de VS Hex |
| **CHOMASTERED** | Scarlet (W2X, `x2-4`): todas las estrellas (nodo suyo, 23/12: Crossed Out da la Pet Rock) | Choma, de Indie Cross (texto mío) |
| **TEAL TWINTAILS** | W1 `w1-4`, donde estaba Miku: todas las estrellas | Miku (texto y nodo, míos) |

Con las tres de W1 a W3 (PIPIPI CRIES, ALREADY TAKEN y NOT A ROBOT) son seis. PIPIPI CRIES pasa a salir en W13, con Let There Be Light (23/12).

## 8. Misiones nuevas

Las que ya existen cubren casi todo. Hacen falta nueve tipos más, todos pequeños:

| Tipo | Lo que lee el jugador | Usos | De dónde sale el dato |
|---|---|---|---|
| `combo` | Reach a 150 combo | 14 | el mejor combo, que ya se guarda (`Items.bestCombo`) |
| `bad` | Don't hit any Flandre note · Hit 3 Phantom Notes or fewer | 9 | un contador nuevo junto a `cardIgnoresBadNote`, con la carta roja también |
| `steady` | Never drop below 30% health | 6 | el mínimo de vida de la canción |
| `gauge` | Keep the fear under 67% · Keep the heat under 50% · Never let 9 error windows open · Never let the board pass 6 rows | 5 | el máximo del contador de la canción (miedo, calor, ventanas, agua, filas) |
| `own` | Finish with 8 rings · Boop Freddy's nose 5 times · Finish with 10,000 followers | 6 | un número que da el escenario al acabar |
| `secret` | Collect the 7 Chaos Emeralds | 1 | ya se guarda (`OverworldState.songSecret`) |
| `with` | Win with a Skull in use · Win with the Red Card on | 4 | `Items.active` y `Cards.active` |
| `holds` | Let go of 5 long notes or fewer | 1 | un contador donde se pierde el resto de una nota larga (`noteMissCommon`) |
| `ghost` | Press nothing but notes: 10 empty presses or fewer | 1 | un contador donde ya se avisa de `onGhostTap` |

- La de esquivar (`dodge`) solo sabe hablar de rayos: necesita un texto por canción («Get hit by 3 bones or fewer», «Get hit 4 times or fewer», «Dodge every tongue», «Trace every word at
  80 or more»).
- Cuentan en la versión normal y en el remix, menos la del remix. Una nota mala tocada cuenta aunque lleves la carta roja; con un bloque rojo, no.

## 9. Cartas: lo que falta en las canciones

> **En cuántas canciones sirve cada carta** cuando esté todo (24/12/2026, contando W10 en adelante como en la sección 5): amarilla 18 (hoy 8), naranja 17 (8), azul 26 (13), café 28 (13),
> verde 31 (14), roja 34 (10) y morada 40 (26). La negra espera a que se repartan las flechas negras. **Desde el 24/12/2026 solo se lleva una carta**: el segundo hueco ya no existe.

Mirado en el código canción por canción. Sin esto, la carta se puede llevar pero no hace nada en esas canciones.

> **Programado el 23/12/2026** en las canciones que ya existían (`docs/specs/cards.md`). No hacen nada, porque no hay qué anular: café en Hakurei II (ESPACIO es la bomba) y verde en OEEA y Heatwave. La naranja en Akage está
> conectada y casi no se nota. Tetoris va con W9, y en Fatality la amarilla sí se conecta (lo eligió él al diseñar W9).

| Carta | Ya funciona en | Hay que programarla en |
|---|---|---|
| **Roja** (notas malas) | Heatwave, SteamUnlocked, Hakurei II, Perfect Math, Crossed Out | **Your Demise y Epiphany** (Markov), **Scarlet y Night of Nights** (Flandre), **Mondaylovania y Ultra Field** (azules), **You Can't Run y Triple Trouble** (Phantom), **No Hero** (Glitch) y Trick or Trouble (hoy, con la azul) |
| **Azul** (drenaje) | Fight or Flight, Silly Billy, Rempalago, Su Vecindad, Last Course, Broken Reality, You Can't Run, Triple Trouble; y también No Hero, **Gospel** y Termination (22/12, leído en el código: quitan vida en la nota del rival y `PlayState.opponentNoteHit` la devuelve) | — |
| **Café** (esquivar) | Let There Be Light, Perseverance, Chaos, Trick or Trouble, Termination | **Atrocity, Execution Clap y Paranoia** (las mecánicas nuevas de W4), **Last Course** (la razón para volver a W7 con ella), Prey, Broken Reality, Crossed Out y Nightmare, Hakurei II |
| **Morada** (flechas quietas) | Sorry Missclick, Terminated, Bite, Dismantle, Midnight, Kinemorto, Heatwave, Termination, Broken Reality | **Kyu-kurarin y Split Dance** (las mecánicas nuevas de W5), **Mew 4 Mew y Meaner Mix**, Endless, OEEA, Ghost Train, Silly Billy, Mondaylovania, Ultra Field, Nightmare |
| **Verde** (lo que tapa) | Ninguna de este plan | **Your Demise, Crucify, Rot for Clout y Gospel** (las mecánicas nuevas de W4), Paranoia, Kinemorto, Bonetravaganza, Miles de Likes, Crossed Out, OEEA y Ghost Train |
| **Naranja** (sin cura) | Godspeed | **Found You** (la mecánica nueva de W5) y Akage, de 60 a 70 s |
| **Amarilla** (contadores) | Prey y Somari (visto otra vez en el código el 23/12: en SteamUnlocked, Hakurei II y Heatwave no hace nada, solo la roja) | **Fight or Flight** (miedo), **Launch Sequence** (calor), **Rot for Clout** (seguidores), **Tetoris** (filas), SteamUnlocked y Hakurei II; en Somari, también con cero anillos; y sus **bloques** en todas |

**La amarilla, para contadores en general** (idea de él, 22/12). Hoy solo mira la vida contada en corazones, anillos o estrellas. Pasa a valer en **todo lo que una canción
cuente en pantalla** que no sea la barra de vida normal: cada fallo o golpe que lo empeora tiene un 50 % de no costar nada y un 5 % de costar el doble. En Fatality, no: las ventanas de
error se quedan como están, porque él no la eligió. Sus bloques dan +1 donde el contador es la vida y, en los demás, un empujón a favor: **miedo −15, calor −25, +500 seguidores, −3 filas**. Las canciones
con contador que vengan después siguen la misma regla. Se programa con `CardLife.lose`, que ya tira el dado.

De la morada, las que faltan son canciones donde el código mueve las flechas y no mira la carta; al programar cada una se ve si estorba de verdad.

**Bloques «!».** En la tabla de cada mundo. Antes de tener su interruptor salen a trazos, así que son la razón para volver. Los sitios exactos se eligen
al programar, con `tools/song_blocks.py`, en la parte difícil de cada canción.

## 10. Danmakus

Los once ya están hechos (`-danmaku castle4` a `castle14`), pendientes de tus correcciones. Al programar su mundo se enganchan a la torre, entran en EXTRAS y dan la
primera estrella.

| # | Castillo | Nivel del danmaku | Jefa hoy | Con el arte de GPT |
|---|---|---|---|---|
| 4 | W4, Inferno Castle | Lantern Inferno | Rumia con farol | Rin |
| 5 | W5, Iron Fortress | Iron Gate | Meiling | Sakuya |
| 6 | W6, Forest Castle | Night Sparrow's Woods | Mystia | Youmu |
| 7 | W7, Dark Forest Castle | Forest of No Light | Rumia | Alice |
| 8 | W8, Lagoon Castle | Fairy Lagoon | Cirno y Daiyousei | Nitori |
| 9 | W9, Glacier Castle | Frozen Cascade | Cirno | Aya |
| 10 | W10, Sunken Castle | Sunken Chorus | Mystia | Sanae |
| 11 | W11, Snow Tower | White Tower | Cirno | Yuyuko |
| 12 | W12, Star Castle | Starless Sky | Rumia | Kaguya |
| 13 | W13, Skull Castle | Dragon's Furnace | Meiling | Utsuho |
| 14 | W14, Dread Castle | Dread Gate | Meiling, tras un desfile | Remilia |

Las jefas de GPT tienen ya sprite y balas aprobados: Rin y Sakuya entran con el bloque grande (sección 13) y las demás, con su mundo; el mapa no depende de eso. Jefas sorpresa: **Mokou** en Fossil Castle (W2X), **Flandre**
en Homeward Castle (W3X) y **Koishi** en W1X (decisión 10).

## 11. Star power, logros y EXP

- **Star power**: el requisito ya está programado (`needStars`) y no lo usa ningún nodo. De las 408, hacen falta **200** para sobrevivir a
  Raymond en Broken Reality y **350** para ganar You Are (`PLAN_RAYMOND.md`). La Star Shard de Gaster también suma.
- **Logros por mundo**, los cuatro que pediste: su castillo, el danmaku sin golpes, el danmaku sin bombas y el 100 %. Son 44 en los once mundos con danmaku y 7
  en los demás (el castillo y el 100 %; W1X, solo el 100 %).
- **EXP**: 29.227 la primera vez. Da para los trajes (750) y muchos objetos sin repetir canciones; repetir da el 20 %.

## 12. Escenas de entrada

Tres canciones tienen una escena que dejamos para cuando estuvieran en el mapa: **Fight or Flight** (W5), **Golden Land** (W10) y **Cataclysm** (W2X).
Salen solo la primera vez, desde el mapa, y se saltan manteniendo ESPACIO. Lo mismo, si las quieres, con las de historia de Doki Doki, Whitty,
Mid-Fight Masses y Touhou: esas no las he contado.

## 13. En qué orden se programa

**El bloque grande: W4, W5, los mapas, los portados y las canciones de todos los nodos. Programado en la noche del 23/12/2026**, cuando él dio el sí. Lo que hay que mirar a mano, en `docs/history/BACKLOG.md`; lo que elegí yo, en la sección 14. Entró:

- **W4 y W5 enteros**: canciones, orden, misiones, mecánicas nuevas, dificultad, objetos, interruptores y sus danmakus. Antes, lo común del punto 1.
- **W8**: sin el puente entre `w8-1` y la tienda, y con el nodo nuevo `w8-5` (Static, amarillo) unido a la tienda, a la escalera y a W7. Maqueta: `.claude/plan-w4/mapa_w8.py`.
- **W2X**: el terreno corregido por él, el castillo hundido en el agua y `x2-5` en la isla de abajo. Maqueta: `.claude/maquetas-filtros/mapas_nuevos.py`, `terreno_w2x.py` y `castillo.py`.
- **W3X**: el montículo de `x3-3`, de nieve y con el camino lila. Mismo script.
- **Filtros del mapa**: atardecer en W1X (con transición al entrar y al salir), niebla escarlata en W2X y nieve en W3X. Maqueta: `.claude/maquetas-filtros/filtros.py`. No tapan el marco del mapa.
- **Cartas naranja y morada**: el cambio de desventajas ya está escrito, sin compilar ni probar; se prueba en ese mismo bloque.
- **Las correcciones del 23/12** (sección 16): las canciones que cambian de sitio en W1 y W3, las mecánicas de Weathergirl, World is Mine y Machine Love, Space Girl, Birdbrain, Cat Patella, Glitcher, la
  lista de W0, las tiendas, las skins de BF y GF. Retry Now y Tetoris llevan su mecánica cuando se diseñen W1X y W9.
- **Portar las cinco canciones que faltan**, de forma nativa como las demás y por debajo de 1,5 GB:

  | Canción | Sale de | Va en |
  |---|---|---|
  | Cutie Mew Mew Magic | `D:/fnf-mods/mew-mew` | W3 `w3-2` |
  | Mew 4 Mew, con Meaner Mix de remix | `D:/fnf-mods/mew-mew` | W3X `x3-2` |
  | Too Slow | `D:/fnf-mods/vs-sonic-exe`, `STORY MODE` (notas dentro del exe, como Prey) | W2X `x2-5` |
  | Hellbent | `D:/fnf-mods/vs-sonic-exe`, `LORD X` (notas dentro del exe, como Prey) | W13 `castillo-isla` |

  Al portar cada una se quita su entrada provisional de `NUEVAS_CANCIONES` (`plan.py`) y se cuentan sus notas de verdad. Con ellas son 164 canciones.
- **Colocar las canciones de W1X y de W6 a W3X** en sus nodos, según las tablas de la sección 5 (él, 23/12). Solo la canción, su remix y el color del nodo: superarla es su estrella.
  Las misiones, los premios, los bloques y las mecánicas que salen en esas tablas **siguen siendo propuesta mía** hasta verlas con él mundo a mundo.
- **Las notas nuevas** (sección 7): TEAL TWINTAILS en W1 `w1-4` (abre Miku), CHOMASTERED en W2X `x2-4`, Scarlet (abre Choma) y BLUE SCREEN en Fatality (abre Glitcher); PIPIPI CRIES pasa a Let There Be Light, en W13.
  Daisuki y You Are, solo en Freeplay.
- **Los personajes de GPT en los danmakus** (lo pidió el 23/12). Los 20 tienen ya sprite de combate y sus 76 balas animadas, aprobados por él uno a uno. Están en
  `.claude/prompt-gpt-personajes/resultados/`: lo que va al juego es la carpeta `limpio/` de cada uno y la ficha `proyectiles_anim.json` (celda, fotogramas, ritmo y hacia dónde viaja cada bala).
  - **Una vez, para todos**: sprites de 48 (recolocar los orbes y las balas de las jugadoras y la caja de la jefa; el punto de impacto no cambia), jugadoras que se inclinan al moverse, un cuarto
    traje al elegir personaje y las 76 balas en el atlas del danmaku. `DmBullet` ya sabe pasar fotogramas, orientar y girar.
  - **Jefas nuevas en los castillos de este bloque**: Suwako (W1), Satori (W2), Cirno (W3), Rin (W4) y Sakuya (W5), con el reparto de la sección 3 de `PLAN_ARTE_GPT.md`. Las demás, cuando toque su mundo (mío).
  - **Con lo que no hay que contar todavía**: los retratos y el arte de spell card los debe él (de Satori, Rin y Sakuya no hay ninguno), y faltan Marisa de Kourindou, las dos de la guerra lunar y los fondos.
  - No rehacer las hojas de `limpio/` desde los originales: llevan retoques a mano.
- **El arreglo del Freeplay** del final de esta sección va **antes** de colocar nada: si no, las canciones de los nodos que empiezan abiertos saldrían desbloqueadas desde el principio.

Los mapas se cambian a mano en su archivo, con una copia antes. Después de ese bloque, lo que sigue:

1. **Lo común**: los nueve tipos de misión, el texto de esquivar, la carta roja en todas las notas malas y los objetos nuevos (con su maqueta antes).
2. **Un mundo cada vez**, diseñándolo antes con él: W1X, W6, W7, W8, W9, W10, W11, W12, W2X, W13, W14, Lost World y W3X. En cada uno:
   misiones y premios en el mapa, su danmaku, sus bloques, las cartas que le faltan, sus logros y su escena si la tiene.
3. **Al final**: el requisito de Unbeatable y su premio, y los logros de star power.

En cada mundo se cambia solo el contenido de los nodos en su archivo, con una copia antes: **no se regenera ninguno**. Después, el bot juega todas sus canciones, se
ajustan los números de las misiones y lo pruebas tú.

Antes de todo, un arreglo del Freeplay: las canciones de los 26 nodos que empiezan abiertos saldrían desbloqueadas desde el principio, aunque no hayas
llegado a ese mundo (leído en el código, sin probar). Tienen que abrirse al llegar o al superarlas.

## 14. Decidido por mí

- Las dificultades de W4 y W5 pasan a `freeplay.json` **al programar el mundo**, no antes: cuentan con mecánicas que todavía no existen.
- Las misiones, los premios, los nombres y efectos de los objetos y los dos códigos.
- **Fight or Flight** (`w5-4`) pasa a rojo, porque ahora esconde su interruptor; es de tierra roja; `w5-1` pasa a amarillo grande. En W4, `w4-2` pasa a tierra amarilla y `w4-7`, a casa fantasma café; el rojo sigue en `w4-1`, que abre el ramal del interruptor.
- Los nodos con remix llevan la tierra amarilla, como `w1-5` y `w3-1`; los que abren una tienda, o Chaos con su secreto, la roja, como `w3-4`.
- Hay sitios con dos canciones de Vocaloid seguidas (W4, W9, W12 y W13); en W9 y W13, una de las dos es un concierto de Project Funkin y no un vídeo.
- Los reemplazos de Zavodila e It's Complicated en W4 (Bite y Gospel) y sus sitios nuevos (`w7-3` y `x3-1`; Worship pasó después a W6).
- Las que puse yo al recolocar (23/12) y se quedaron: Casanova en `w6-1`, Dismantle en `w7-2`, Flowering Night en `x2-2`, Suffering Siblings (con la V3) en Ember Keep y Shotgun Shell en `w13-7`.
- Powerscaling va después de Larping the Rooms y es más difícil (6) que Rempalago (5): es un pico corto antes del castillo, que además lleva danmaku.
- `x1-4` y los demás nodos que abren otro mundo se quedan como están: nadie se queda sin un mundo por no sacar una misión.

### Al programar W4 y W5 (23/12/2026)

Números y detalles que elegí yo mientras dormías; todos se ajustan jugando.

1. **Atrocity**: 15 huesos, cada uno con aviso dos pulsos antes; un golpe quita el 20 % de la barra.
2. **Your Demise**: Monika borra una flecha al empezar cada turno tuyo (siete veces), con su línea de consola `os.remove("arrows/down.chr")`.
3. **Teto the 31st**: no tocar una larga entera cuenta como fallo (Psych no lo cuenta). Lo mismo en Split Dance y Found You. **Se quita** (él, 24/12: sección 17).
4. **Execution Clap**: palmada en el cuarto pulso de cada compás de los estribillos y una más cada cuatro compases. Fallarla cuenta también como fallo.
5. **Crucify**: una de cada tres notas es fantasma, nunca las largas; pulsar sin nota quita el 2,5 %.
6. **Rot for Clout**: 10 seguidores o más por acierto, según el combo; −250 por fallo. Los 10.000 salen con unos 7 fallos o menos.
7. **Bite**: ninguna carta para la energía que se gasta.
8. **Paranoia**: siete caparazones entre 1:12 y 1:33.
9. **Fight or Flight**: el miedo nunca baja de 0. Su vídeo de entrada se da por visto en cuanto empieza.
10. **Launch Sequence**: el medidor de calor va a un lado, pita desde 70 y, con un 1-Up, vuelve a 50.
11. **Split Dance**: tres tramos partidos y cuatro en espejo, con aviso un compás antes.
12. **Bloques** de W4 y W5: el sitio de los 23, siempre en un turno tuyo.
13. El logro «castillo» de cada mundo lo da la torre, la que lleva danmaku (W2 y W4 tienen otro castillo antes). Los nombres de los ocho logros nuevos, míos.
14. **BF nuevo**: su «Hey!» y el gesto de Violent son su otro «arriba»; en Overhead Erect usa sus cuatro poses especiales.
15. Los cuatro key items ya están en sus nodos y, como esos nodos aún no tienen misiones, **los da superar la canción**. Cuando se diseñe su mundo pedirán todas las estrellas.

En las correcciones de W1 y W3 (sección 16):

16. **Birdbrain**: el baile de los huecos sin notas empieza a los 180 s, cuando para el temblor, y se calla durante los dos silbidos, para que se vean los saltos. La carta verde quita los ojos y los pájaros, pero no los
    saltos (eso es de la morada). El trozo de silbido de 1:25 se quedó fuera.
17. **Weathergirl**: el viento empuja 28 px en el verso y 85 px en el estribillo, y cambia de lado cada ocho compases.
18. **World is Mine**: 63 coronas, siempre en las mismas notas; estribillos en 1:05, 2:25 y 3:27.
19. **Machine Love**: el captcha sale en 0:37, 1:04, 1:48, 2:32 y 3:15, con 4 segundos para pulsar ESPACIO. Si no, los candados se quitan con una pulsación.
20. **Glitcher (Monika Mix)**: cambio de sitio con Monika y espiral suave solo en los dos trozos de píxel.
21. **Cat Patella**: los huesos son los del repositorio que pasaste; los de otros tamaños se montan con esos dos. El fondo sigue oscuro aunque la canción apague el HUD.
22. **Las cinco portadas**: de Mew4Mew no traje el selector de personaje, su menú de pausa ni cuatro filtros de pantalla. En Hellbent, con la morada o en calidad baja, las flechas del rival se quedan en su sitio de siempre.
23. **Carga de canciones**: de paso apareció un cuelgue viejo de la pantalla de carga (1 de unas 50 veces, con cualquier canción). Arreglado.

### Al programar W8 y W9 (23/12/2026)

Las mecánicas, las misiones y los premios son suyos; estos números y detalles, míos. Todos se ajustan jugando.

1. **Notas malas** (Larping 32, Static 43, Looping 33, Konton 37 en cada versión): siempre en los mismos sitios, en un carril libre; tocar una es un fallo y quita el 15 %. El eco de Looping sale tres octavos después de
   una nota tuya, en su mismo carril. Con la carta roja no hacen nada, pero tocarlas sigue contando para la misión, como en las demás canciones.
2. **Barnacles**: sin cura de 4:38 a 5:04. **Sorry Missclick**: de 2:07 a 3:01. **Terminated**: de 1:40 a 2:04 y desde 2:51.
3. **Powerscaling**: 13 puñetazos. **Rempalago**: 11 golpes, el último antes de las 6 teclas. Cada uno quita el 20 % y nunca llega con una viñeta delante.
4. **La llave de Sorry Missclick** está en el suelo de 2:52 a 3:00; dos personajes la tapan un segundo.
5. **Tetoris**: la carta amarilla tira su dado en cada fila; un 1-Up deja el tablero en seis.
6. **Fatality**: para la misión, una ventana cuenta si lleva más de 0,6 s abierta, y la avalancha del final no cuenta. El bloque amarillo cierra tres.
7. **Zavodila**: cada nota de Ruv quita el 0,25 % y, desde los 22 s, el 0,8 %; nunca baja del 10 %.
8. **Fantasy Girl 01**: 40 palmas, solo en los estribillos.
9. **Power Hour**: el sueño entra nueve veces y tarda de 7 a 9 s en dormirte del todo. La café despierta cuando empieza a oscurecer. La **morada** no hacía nada aquí: ahora deja quieto el HUD.
10. **Terminated**: con el bloque morado las flechas vuelven a su lado, y no cambian si a GF le quedan menos de 2 s.
11. **Con mando**: un cursor que se mueve con el stick izquierdo y hace clic con el botón de esquivar, en Fatality y en las llaves de Sorry Missclick y Silly Billy.
12. **Bloques** de W8 y W9: el sitio de los 31, siempre en un turno tuyo.
13. Los nombres de los ocho logros nuevos y los textos en inglés de las misiones.

### Al programar W1X y W10 a W3X (24/12/2026)

Las mecánicas, las misiones y los premios son suyos; estos números y detalles, míos. Todos se ajustan jugando.

1. **Abandoned**: la misión decidida («que el agua no cubra media pantalla») no se puede cumplir: el agua del mod sube hasta el 73 % aunque se toquen todas las notas de agua. Pide que no pase del **80 %**.
2. **Hellbent**: que nada cure en toda la canción la hacía imposible con Lord X quitando vida. Nada cura en **tres tramos**, y él quita vida siempre, hasta el 15 % como mucho (el 0,6 % por nota suya; sustituye a la del mod, que bajaba hasta el 2 %).
3. **Mesmerizer**: tres preguntas, sobre el dibujo que se ve en el vídeo (goma, limón y molécula), con tres versiones de cada una. Son provisionales.
4. **Medidores**: Hito Mania pierde un 7 % por fallo y gana un 4 % cada 12 notas; Thermal Shock sube 7 por fallo y baja 9 por flecha de hielo; Toxic Gossip Train, 30 rumores; Ballistic, 4 por fallo y 18 por bomba; Ego Renegade Boy, 6 por fallo;
   So Sorry, 12 HP; Shotgun Shell, 6 cartuchos.
5. **Que el rival quite vida** nunca mata: cada canción tiene su suelo (entre el 12 % y el 21 % de la barra).
6. **Notas malas**, siempre en los mismos sitios y en un carril libre; los avisos y las palmas, en compases con pocas notas tuyas.
7. **Blackened** (las mentiras) y **Baumkuchen** (los créditos): los textos son míos.
8. **Rabbit Hole** pasa a tener corazones rotos y flechas que giran también en su Metal.
9. **Los bloques** de estos mundos: el sitio de cada uno, siempre en un turno tuyo.
10. **Wind-up Key**: el 25 % de lo malo del contador no cuenta. En Power Hour, que no tiene contador, el sueño tarda un 25 % más. **Ice Flower** también vale en el final de Akage.
11. **Return by Death Syringe**: actúa después de los 1-Up, vuelve con la vida de entonces y deja 2,5 s sin poder perder.
12. Los nombres de los 34 logros nuevos (27 de estos mundos, tres de star power y los cuatro finales de Raymond) y los textos en inglés de las misiones.
13. **Escenas de entrada**: Golden Land lleva `cutscene2.mp4` de Mario's Madness (16 s) y Cataclysm, la escena de su semana (11 s). Las de Doki Doki, Whitty, Mid-Fight Masses y Touhou, sin poner.

## 15. Cómo está comprobado

`python -X utf8 .claude/plan-w4/plan.py` (local, no toca el juego) comprueba que:

- cada nodo de los quince mundos tiene su canción, ninguna se repite y no sobra ninguna;
- ninguna de Vocaloid cae donde no debe, y dice cuáles van seguidas;
- no hay más de cuatro estrellas por nodo, ni premios repetidos, ni misiones sin sentido para las notas que tiene la canción;
- con los caminos nuevos se llega a los 146 niveles del juego (145 de hoy y `w8-5`), y 60 partidas al azar acaban sin quedarse atrapadas.

**Sin comprobar:** los números de las misiones jugando, las mecánicas nuevas de W4 y W5 (programadas y vistas con el bot, no jugadas), si las flechas que faltan en la morada molestan de verdad, y los bloques con 6 teclas (Rempalago).

## 16. Correcciones del 23/12: W1, W3, W0, tiendas y skins

Las pidió él el 23/12 y entraron en el bloque grande de la sección 13, **programado esa misma noche**. Donde pone «mío», el número o el detalle lo elegí yo y se ajusta jugando.

### Canciones que se mueven

| Sitio | Estaba | Entra | Dif. | Estrellas (además de superarla) |
|---|---|---|---|---|
| W1 `w1-4` | Miku | **Weathergirl** | 2 | más del 90 % · con todas, la nota TEAL TWINTAILS (abre Miku) |
| W1 `castillo-final` | Let There Be Light | **No Party** | 4 | el danmaku · todas las palabras con 80 o más · menos de 15 fallos |
| W3 `w3-2` | Weathergirl | **Cutie Mew Mew Magic** | 6 (mío) | menos de 35 fallos |
| W9 `w9-3` | So Sorry | **Tetoris** | 7 | que el tablero no pase de 6 filas |
| W10 `castillo` (Rusty Castle) | No Party | **Miles de Likes** | 6 | menos de 40 fallos · sin cartas ni objetos |
| W12 `w12-3` | Tetoris | **Ultra Field** (Mew 4 Mew se fue después a W3X) | 7 | no tocar ni una nota azul · menos de 25 fallos |
| W13 `castillo-final` (Skull Castle) | Broken Reality | **Let There Be Light** | 7 | el danmaku · 5 rayos o menos · ningún rayo |
| W13 `castillo-bowser` | Suffering Siblings y V3 | **Broken Reality** | 8 | fallar 3 ataques o menos · menos de 50 fallos |

- **Sin nodo, solo en Freeplay:** Daisuki y You Are. Choma y Miku se abren con nota (sección 7). Suffering Siblings (con la V3) vuelve al mapa en W13.
- El danmaku del castillo de W1 no cambia. La nota PIPIPI CRIES se va con Let There Be Light, así que PoPiPo se abre en W13 y no en W1.
- No Party se juega con el ratón: al programarla hay que mirar qué pasa si se llega con mando.
- **Tu partida**: lo superado se guarda por nodo, no por canción. Los nodos que cambian saldrán ya superados y no se te cierra ningún camino; las estrellas nuevas llevarán otro nombre
  para que no salgan ganadas con la canción de antes (mío).
- Cutie Mew Mew Magic es un 6 en el segundo nodo de W3, donde había un 2: por notas (4,1 por segundo, ráfagas de 11), no por haberla jugado.
- Las tres de Mew4Mew, **Too Slow** y **Hellbent** están portadas desde el 23/12 (`docs/SONG_PORTS.md`). Suki y Legacy Mix no las eligió. Sus dificultades (6, 6, 7, 4 y 6) son mías, a ojo: dime las tuyas al jugarlas.

### Mecánicas para las de Vocaloid que no tenían

| Canción | Mecánica (elegida por él) | Cartas |
|---|---|---|
| **Weathergirl** (W1) | **Lluvia y viento**: la lluvia cae por delante y el viento empuja las flechas a un lado, más fuerte en los estribillos | verde: sin lluvia · morada: sin viento |
| **World is Mine** (W1) | **Notas con corona**: acertarlas cura el triple y fallarlas quita el doble. Una de cada diez, más en los estribillos (mío) | — |
| **Machine Love** (W3) | **Captcha**: unas 5 veces sale la ventana «I'm not a robot»; si no pulsas ESPACIO a tiempo, **se bloquean tus flechas** hasta que lo hagas. 4 segundos para pulsar y los candados de la carta naranja (mío) | café: lo marca sola |
| **Retry Now** (W1X) | **Rebobinado**: en cuatro momentos la imagen se rebobina y las flechas van hacia atrás medio segundo. Solo en huecos sin notas (mío) | morada: flechas quietas |
| **Tetoris** (W9) | **Tablero que se llena**: cada fallo mete una fila gris, 20 notas seguidas borran una y si se llena pierdes | amarilla: la mitad de las filas no entra |

Con eso no queda ninguna de Vocaloid sin mecánica de W1 a W5. A Miku le tocaban flechas de concierto, que se guardan por si vuelve a un nodo.

### Space Girl (W3)

- **Rayas blancas del centro**: fuera de esta canción. El efecto se queda en `DroneFxStage` para usarlo en otra.
- **Gris (2:28 a 2:30), causa encontrada**: el filtro sí se pone en todo el juego, pero mis efectos de cámara cambian los filtros en ese mismo instante (pasos 2368 y 2408) y lo borran; por eso solo
  quedan grises las flechas. Se arregla para que los respeten, y la capa de la viñeta también se pone gris.
- **Final**: la última nota cae en 3:02 y la música baja a la mitad, pero hoy las flechas hacen lo contrario (espiral fuerte y giros hasta 3:16). Pasa a una ola lenta y suave que se
  apaga con la música, sin giros, botes ni cortes de cámara.
- **3 bloques morados**, uno por minuto: hacia 0:38, 1:42 y 2:15, en las partes fuertes. El sitio exacto, con `tools/song_blocks.py`.

### Birdbrain (W3)

Medido en su audio y en su vídeo. Las flechas se mueven **un poco toda la canción** y encima van tres cosas:

- **Silbidos de pájaro**: un salto por nota del silbido, y la flecha la elige lo agudo que sea. Hay dos melodías claras, de 3:04 a 3:16 (unas 36 notas) y de 3:26 a 3:40 (unas 41), y un trocito en 1:25.
  En los estribillos el silbido no se separa de la voz: ahí siguen los saltos al pulso, más suaves.
- **Teto grita, herida**: de 2:38 a 2:57 las flechas tiemblan, cada vez más, con el máximo en el grito (2:52 a 2:57), y paran en 3:00, cuando la pantalla se queda en negro.
- **Silencios**: en los cortes de la música las flechas se paran en seco.
- La carta verde y sus bloques quitan los ojos y los pájaros; la morada deja las flechas quietas.

### Cat Patella (W3), la sección del corazón

| | Hoy | Heatwave | Cómo quedará (mío) |
|---|---|---|---|
| Cuadro | 340×200, borde 5 | 270×240, borde 8 | **460×320, borde 8** |
| Corazón | 16 px | 24 px | 24 px |
| Fondo | igual que la canción | se oscurece a la mitad | **se oscurece a la mitad** |
| Entrada | aparece | crece girando | crece girando |
| Lo que se esquiva | rectángulos blancos | huesos | **huesos de Undertale** |

La velocidad y los huecos crecen igual que el cuadro, para que cueste lo mismo. Los huesos salen del repositorio que pasó él (`Giaxeri/Determination-Battle-Simulator`): 21 dibujos de huesos en
`assets/sprites/`, y se bajan solo los que se usen (`spr_s_bonewall_*`, `spr_s_bonebul_*`, `spr_s_boneloop_*`). El repositorio no pone licencia y los dibujos son de Undertale: vale para este mod privado.

### Glitcher (Monika Mix) (W3)

Hoy no mueve las flechas; su remix 2026, sí. Tendrá su propio modchart al estilo de Mew4Mew: vaivén y golpes con el ritmo, cambio de sitio con Monika y espiral en los trozos de píxel (desde
los pasos 576, 832, 1088 y 1343). Más suave que el remix, que es el difícil. La carta morada las deja quietas.

### Lista de W0

Las dos tuberías verdes (W1 y W6) se dibujan a otra escala (×1,875) que las demás (×1,5). Es una línea en `LevelListSubState.hx`: todas a ×1,5.

### Tiendas de Gaster

**Reparto (él, 23/12, con los números de la lista).** Los tres grupos son suyos; en qué tienda cae cada uno de los que van en una o en dos lo propuse yo y le gustó. Pidió más bloqueos de star power (★), dejando una cantidad decente sin ellos: son 12 de 28.

**Siempre, en las cuatro:** Energy Drink (5), Super Mushroom (8), Starman (9) ★25, Skull (21), ? Block (23) ★35, Yoshi Egg (24), P-Balloon (25), Skip Ticket (26) ★70, Star Shard (27) ★90.

| Tienda | Solo aquí | En dos tiendas | Traje | Total |
|---|---|---|---|---|
| **W3** | Plaster (6), Lucky Penny (14), P-Switch (17) | Green Tea (1), Red Berry (3), Iron Plate (7) ★20, 1-Up (10) ★30 | Blue Reimu, Blue Marisa | 18 |
| **W5** | Two-Faced Coin (16), Pocket Watch (22) | Hot Tea (2) ★45, Fire Flower (4) ★60, Iron Plate (7) ★20, Eraser (11) ★55, Note Block (12) ★50 | Purple Marisa, Black Reimu | 18 |
| **W6** | Gray P-Switch (18) ★75, Green Berry (20) | Green Tea (1), Red Berry (3), 1-Up (10) ★30, Eraser (11) ★55, Cape Feather (13) | Green Marisa | 17 |
| **W8** | Gold Coin (15), Pink Berry (19) | Hot Tea (2) ★45, Fire Flower (4) ★60, Note Block (12) ★50, Cape Feather (13) | Green Reimu | 16 |

| Tienda | Star power al llegar (solo superando niveles / con todo) | Objetos libres | Con bloqueo |
|---|---|---|---|
| **W3** | 25 / 54 | 10 | Iron Plate ★20 · Starman ★25 · 1-Up ★30 · ? Block ★35 · Skip Ticket ★70 · Star Shard ★90 |
| **W5** | 45 / 104 | 7 | Iron Plate ★20 · Starman ★25 · ? Block ★35 · Hot Tea ★45 · Note Block ★50 · Eraser ★55 · Fire Flower ★60 · Skip Ticket ★70 · Star Shard ★90 |
| **W6** | 54 / 127 | 9 | Starman ★25 · 1-Up ★30 · ? Block ★35 · Eraser ★55 · Skip Ticket ★70 · Gray P-Switch ★75 · Star Shard ★90 |
| **W8** | 68 / 166 | 8 | Starman ★25 · ? Block ★35 · Hot Tea ★45 · Note Block ★50 · Fire Flower ★60 · Skip Ticket ★70 · Star Shard ★90 |

- El **Card Slot (28)** iba solo en W8, a 100 estrellas; **se quitó el 24/12/2026** (una sola carta siempre) y ya no cuenta en estas tablas.
- La **Skull** está en las cuatro, así que hay una en W3 para la misión de Atrocity (W4). La **Gold Coin**, en W8, llega antes que Golden Land (W10).
- **Star power** (números míos, aprobados por él el 23/12): cada tienda tiene objetos que ya puedes comprar al llegar, otros que piden algunas misiones y otros a los que se vuelve más tarde. Lo cerrado sale como «? ? ?» con su estrella, que ya está programado.
- **Sin bloqueo a propósito**: la Skull y la Gold Coin, porque las piden misiones; y el Yoshi Egg, que es la vía lenta al 1-Up.
- **? Block**: solo da objetos que ya podrías comprar por star power, para que no regale un Skip Ticket antes de tiempo (aprobado; hoy sale 1 de cada 11 veces).
- En `items.json`, `shop` admite hoy una sola tienda: pasa a admitir una lista.

Lámina por tiendas: `laminas/tiendas.png`. Hoy se vende todo en las cuatro (`gaster_w3`, `gaster_w5`, `gaster_w6` y `gaster_w8`) menos los trajes, uno por tienda (750). Pedir star power ya está programado y no
lo usa ningún objeto. La lista con números (lámina: `laminas/objetos_tienda.png`):

| # | Objeto | Grupo | Qué hace | Precio (EXP) |
|---|---|---|---|---|
| 1 | **GREEN TEA** | Curan | cantar cura un 10 % más | 300 |
| 2 | **HOT TEA** | Curan | cantar cura un 25 % más | 600 |
| 3 | **RED BERRY** | Curan | cada 10 notas seguidas, un 3 % | 120 |
| 4 | **FIRE FLOWER** | Curan | los SICK! curan el doble | 350 |
| 5 | **ENERGY DRINK** | Curan | empiezas con toda la vida | 350 |
| 6 | **PLASTER** | Protegen | los fallos quitan un 10 % menos | 300 |
| 7 | **IRON PLATE** | Protegen | los fallos quitan un 25 % menos | 600 |
| 8 | **SUPER MUSHROOM** | Protegen | para el primer 25 % de vida que pierdas | 400 |
| 9 | **STARMAN** | Protegen | con un 15 % de vida, 8 s sin que nada te dañe | 500 |
| 10 | **1-UP** | Protegen | si pierdes, vuelves con media vida | 450 |
| 11 | **ERASER** | Combo y fallos | borra tus 10 primeros fallos | 400 |
| 12 | **NOTE BLOCK** | Combo y fallos | los fallos no rompen el combo | 250 |
| 13 | **CAPE FEATHER** | Combo y fallos | soltar una larga antes no es fallo | 300 |
| 14 | **LUCKY PENNY** | EXP | 10 % más | 250 |
| 15 | **GOLD COIN** | EXP | 25 % más | 500 |
| 16 | **TWO-FACED COIN** | EXP | el doble o nada | 300 |
| 17 | **P-SWITCH** | EXP | tras el primer fallo, 10 s a 3 EXP por nota | 250 |
| 18 | **GRAY P-SWITCH** | EXP | 5 EXP por cada SICK! de los últimos 30 s | 500 |
| 19 | **PINK BERRY** | EXP | 1 EXP por cada 20 notas del mejor combo | 120 |
| 20 | **GREEN BERRY** | EXP | 20 EXP más | 150 |
| 21 | **SKULL** | EXP | los fallos quitan el doble y da el doble | 300 |
| 22 | **POCKET WATCH** | Otros | avisa cuando quedan 20 s | 100 |
| 23 | **? BLOCK** | Otros | da un objeto al azar | 200 |
| 24 | **YOSHI EGG** | Otros | gana 3 canciones y sale un 1-Up | 300 |
| 25 | **P-BALLOON** | Mapa y mejoras | vuela a cualquier nivel abierto | 300 |
| 26 | **SKIP TICKET** | Mapa y mejoras | abre el camino de un nivel sin jugarlo | 1.500 |
| 27 | **STAR SHARD** | Mapa y mejoras | 1 de star power | 2.000 |
| 28 | ~~CARD SLOT~~ | Mapa y mejoras | quitado el 24/12/2026 | — |

**Los especiales**, que no se venden (láminas: `laminas/objetos_especiales_1.png`, `_2.png` y, con los key items, `_key.png`):

| Objeto | Sale de | Qué hace | Estado |
|---|---|---|---|
| **Sunky's Cereal** | W1, Chocolate Milk | cura un 2 % por segundo | hecho |
| **Tarnished Oil** | W1, Red Terror | cantar cura un 35 % más | hecho |
| **Paracetamol** | W2, Paracetamol | con un 20 % de vida, cura hasta el 60 % | hecho |
| **Butcher's Knife** | W3, Butcher Vanity | cada 10 fallos, te sube la vida al 50 % | hecho |
| **Ham Sandwich** | W1X, Su Vecindad | Por debajo de media barra, cura un 3 % por segundo | hecho el 23/12 |
| **Bible** | W4, Crucify (Yuri Mix) | Las cartas que lleves puestas no cobran nada: solo su parte buena | hecho el 23/12 |
| **Rosary** | W4, Gospel | El rival no puede bajarte del 40 %: los fallos sí | hecho el 23/12 |
| **Old Ring** | W5, MARIO SING AND GAME RYTHM 9 | Cada 50 notas da un anillo (3 como mucho); cada anillo se come un fallo | hecho el 23/12 |
| **Task Manager** | W5, Split Dance | Los 3 primeros ataques de ESPACIO se esquivan solos | hecho el 23/12 |
| **Tsundere Cupcake** | W6, Beathoven (Natsuki Mix) | Los BAD y los SHIT cuentan como GOOD | hecho el 23/12 |
| **Cold Lasagna** | W6, Mondaylovania | La vida puede pasar del 100 %: hasta un 25 % de reserva, en naranja | hecho el 23/12 |
| **Dark Emerald** | W7, Chaos | Al llegar a 100 de combo, 10 s de cura doble y sin perder vida. Una vez | hecho el 23/12 |
| **Security Badge** | W7, Midnight | En los últimos 20 s nada quita vida | hecho el 23/12 |
| **Stale Popcorn** | W8, Pop-a-Corn | Si acabas con el 90 % de vida o más, un 50 % más de EXP | hecho el 23/12 |
| **Glow Stick** | W9, Fantasy Girl 01 | Cuanto más combo, más cura cada nota: hasta un 50 % más con 200 | hecho el 23/12 |
| **Real Like** | W10, Miles de Likes | Una vez: el primer golpe que quitaría más del 20 % de la barra no quita nada | hecho el 23/12 |
| **Papyrus' Spaghetti** | W11, Kinemorto | Mientras canta el rival, cura un 3 % por segundo | hecho el 23/12 |
| **Cirno's 9** | W11, Perfect Math | Las 9 primeras notas malas que toques no hacen nada | hecho el 23/12 |
| **Moon Dial** | W12, Lunadial | Las ventanas de acierto son un 20 % más anchas | hecho el 23/12 |
| **Pet Rock** | W2X, Crossed Out | Nada. Se queda en el HUD mirándote | hecho el 23/12 |
| **Leek** | W2X, Ievan Polkka | Las notas largas curan el doble | hecho el 23/12 |
| **Return by Death Syringe** | W14, Termination | Una vez: al morir, la canción vuelve 15 s atrás con la vida que tenías entonces | con W14 |
| **Catnip** | WL, OEEA | Nada. Un gato da vueltas en el HUD al ritmo de la canción | hecho el 23/12 |
| **Cat Ears** | W3X, Mew 4 Mew | Los avisos de los ataques de ESPACIO salen medio segundo antes | hecho el 23/12 |

**Menú al entrar.** Después del saludo salen **BUY, SELL, TALK y LEAVE**, y solo al elegir uno se ven los objetos. BUY y SELL son las listas de hoy, con BACK para volver a ese menú. TALK abre
unos temas por tienda, en inglés y con el tono de Gaster (mío, 4 por tienda): el mundo donde está, las cartas, el star power y él mismo; alguno cambia según lo que lleves hecho.

### Skins de BF y GF por defecto

Láminas en `.claude/plan-w4/skins/` (el BF de hoy contra el de Mario's Madness, y 50 skins de GF).

- **BF de Mario's Madness, con su game over** (la calavera del cuchillo): en las 15 canciones y los 6 tutoriales que llevan el BF por defecto. Son Lo-Fight, Overhead y sus Erect, Ballistic, Casanova, Vamp, Violent,
  Parasite, Shotgun Shell, las cuatro de Touhou y el final de No Hero. Tiene quieto, cantar, fallar, esquivar, golpe y asustado. **No tiene «Hey!»**, que será su otro «arriba», ni atacar, que ninguna
  de esas canciones usa. El BF del coche (Vivacious, Gospel, Worship y Zavodila) es otro dibujo y no cambia.
- Su hoja ocupa 134 MB en memoria y la de hoy 46: se recorta lo que no se use. Los sitios se ajustan canción por canción con capturas.
- **GF, la 12 de la lámina** (`gf-promo`, de Mario's Madness): en las 7 canciones donde se ve la de siempre (Casanova, Vamp, Violent y las cuatro de Touhou). No canta, así que en los tutoriales, donde GF es la
  rival, sigue la de hoy.
- Falta en la lámina la GF de pie de Whitty: su dibujo está en otro formato. No cambia.

### Para qué sirve cada carta y cada bloque hasta W5

El dato que pidió (lámina: `laminas/cartas_w5.png`). Hoy hay 31 canciones en el mapa; con el bloque grande serán 50, contando 4 remixes.

| Carta | Se consigue en | Canciones hoy (W1-W3) | Canciones tras el bloque (W1-W5) | Bloques hoy | Bloques tras el bloque |
|---|---|---|---|---|---|
| **Amarilla** (contadores: la mitad de los golpes no cuesta) | W1 | **1**: Ursed | **6**: Ursed, Rot for Clout, Somari, Launch Sequence, Fight or Flight, Prey | 4, en Ursed (4) | 18, en Ursed (4) · Rot for Clout (2) · Somari (5) · Launch Sequence (2) · Fight or Flight (2) · Prey (3) |
| **Verde** (lo que tapa la pantalla) | W2 | **5**: Bad Day, Promenade, Godrays, Flintstone, Birdbrain | **11**: Bad Day, Promenade, Godrays, Flintstone, Birdbrain, Weathergirl, Your Demise, Crucify, Rot for Clout, Gospel, Paranoia | 3, en Flintstone (3) | 4, en Flintstone (3) · Paranoia (1) |
| **Roja** (las notas malas) | W4 | **2**: Bad Day, Cat Patella | **4**: Bad Day, Cat Patella, Your Demise, Heatwave | 0 | 2, en Your Demise (2) |
| **Azul** (la vida que quita el rival) | W5 | **4**: Red Terror, Vamp, Violent, Vivacious | **6**: Red Terror, Vamp, Violent, Vivacious, Gospel, Fight or Flight | 0 | 4, en Gospel (2) · Fight or Flight (2) |
| **Naranja** (donde no se cura, los fallos quitan la mitad) | W8 | **2**: Ursed, Mortal Dash | **3**: Ursed, Mortal Dash, Found You | 0 | 0 |
| **Morada** (flechas que se mueven) | W9 | **8**: Let There Be Light, Red Terror, Glitcher 2026, Cat Patella, Mortal Dash, Space Girl, Butcher Vanity, Birdbrain | **17**: Red Terror, Weathergirl, Glitcher (Monika Mix), Glitcher 2026, Cutie Mew Mew Magic, Cat Patella, Mortal Dash, Space Girl, Butcher Vanity, Birdbrain, Avulsion, Bite, Heatwave, Kyu-kurarin, Fight or Flight, Split Dance, Cornered | 5, en Red Terror (2) · Butcher Vanity (3) | 10, en Red Terror (2) · Butcher Vanity (3) · Space Girl (3) · Heatwave (2) |
| **Café** (ataques que se esquivan con ESPACIO) | W10 | **4**: Let There Be Light, Violent, Vivacious, Avulsion | **7**: Violent, Vivacious, Machine Love, Avulsion, Atrocity, Execution Clap, Paranoia | 3, en Let There Be Light (3) | 0 |
| **Negra** (las flechas negras (sin repartir)) | WL | **0** | **0** | 0 | 0 |

- **La naranja y la negra** son las que menos hacen: 3 y 0 canciones. La negra espera a que se repartan las flechas negras.
- **La café se queda sin bloques** hasta W5, porque los tres que había eran de Let There Be Light. Se podrían poner en Violent, Vivacious o Atrocity.
- Mirando esto salieron dos fallos: en **Avulsion** las flechas ondulan aunque lleves la morada, y la amarilla **no hace nada** en Heatwave, SteamUnlocked ni Hakurei II, aunque este plan decía que sí
  (sección 9, ya corregida). El primero se arregla en el bloque; los otros, con su mundo.

## 17. Notas largas sin tocar: como en el engine (24/12/2026, hecho)

**Decidido por él:** dejar pasar una nota larga entera no cuenta como fallo en ninguna canción, como hace Psych. Hay que quitarlo de las seis donde lo puse yo.
Lo demás sigue igual: soltar una larga antes de tiempo es un fallo (−5 % y combo roto), y dejar pasar una nota normal, también.

| Canción | Tus largas | Qué se quita |
|---|---|---|
| Teto the 31st | 249 de 408 | `play.longMissCounts` en `Teto31Stage` |
| Split Dance | 397 de 667 | lo mismo en `SplitDanceStage` (soltarla antes sigue quitando el doble) |
| Found You | 620 de 1.485 | lo mismo en `NCDStage` |
| Killbind | 80 de 349 | lo mismo en `KillbindStage` |
| So Sorry | 426 de 684 | lo mismo en `SongCounter`, y que ignorarla no gaste un HP |
| Shotgun Shell | 40 de 321 | lo mismo en `SongCounter`, y que ignorarla no gaste un cartucho |

- Hecho el 24/12/2026: `PlayState.longMissCounts` ya no existe, y `ignoredLong(note)` se lo dice al escenario que cobre algo propio.
- **Las que tienen medidor propio se quedan como están por ahora** (él, 24/12). En estas, ignorar una larga no es un fallo, pero el escenario sí lo cobra, porque recibe el aviso de `noteMiss` igual: Ursed (un corazón), Rot for Clout (seguidores), Paranoia (oscuridad),
  Launch Sequence (calor), Fight or Flight (miedo), Prey y Mario Sing (anillos), Hito Mania, Thermal Shock, Toxic Gossip Train, Ballistic, Ego Renegade Boy, Future Sound y Unbeatable (de 2:23 a 2:54 mata).
- **Fallo de Triple Trouble (corregido):** con anillos, ignorar una larga gasta uno y además **cura** un 5 %, porque devuelve una vida que no se había quitado. En Termination pasa lo mismo si BF está aturdido.
