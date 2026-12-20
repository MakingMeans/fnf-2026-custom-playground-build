# Propuesta: qué canción va en cada nodo

> Estado: **propuesta para revisar, sin aplicar** · Rehecha el 19/12/2026 con las 155 canciones (la anterior, del 18/12, era de 140)
> **W1 ya no es como se dice aquí** (19/12/2026): lo diseñó el usuario y está hecho (`PLAN_W1.md`). Parish y Bad Day, que aquí van en W2 y W10, están en W1.
> Láminas con el mapa numerado y las portadas: `.claude/propuesta-mundos/01_W1.png` a `18_W3X.png` (local)
> Datos: `.claude/propuesta-mundos/reparto.py` (lo comprueba) y `reparto.json`; este documento lo escribe `tablas.py`

## En corto

1. El mapa tiene **137 nodos de canción** y hay 155 canciones. De ellas, **18 son otra versión** de una que ya está (Sekai, Erect, Metal,
   Nightmare...), así que sale exacto: **una canción por nodo, y la otra versión se abre en Freeplay** al superar la suya.
2. La dificultad sube de W1 (media 1,2) a W14 (8,5) y al Lost World (9,4). Los bosques, el trópico, las cataratas y las tuberías (W4 a W10)
   se quedan entre 3,8 y 4,7, porque casi la mitad de las canciones son de 3 a 5.
3. **22 de los 28 castillos duran 4:30 o más.** El último del juego es Unbeatable (10:36).
4. Van donde las pediste o donde encajan solas: Rempalago, jefe de W8; Bad Day, en W10 con su llave; Chaos, en W13 con sus esmeraldas.
5. Para aplicarla hay que tocar antes el Freeplay: hoy enseñaría unas 48 canciones desde una partida nueva (ver «Antes de aplicarla»).

## Lo que tienes que decidir

| | Pregunta | Lo que propongo |
|---|---|---|
| 1 | ¿Vale el reparto? | Dime cambios por mundo y número («W7-3 por W9-3») y lo rehago |
| 2 | ¿Cómo se abren las 18 versiones? | Al superar su canción en el mapa. La otra opción es venderlas en la tienda de Gaster: da más trabajo, pero le daría uso a la EXP |
| 3 | ¿W14 pide los tres brazos de W2X? | Sí: hoy se llega al mundo final con unas 38 canciones; así serían 68 |
| 4 | ¿Cambian las cartas verde y roja? | Sí: de 5 % a 10 %, porque un 5 % no se nota |
| 5 | ¿Cambian los precios de la tienda? | Sí: 5.000 la segunda ranura de cartas, y una tercera por 12.000 |

## Reparto por mundo

| Mundo | Nodos | Media | Rango | Castillos | EXP acumulada |
|---|---|---|---|---|---|
| W1 Meadow of Harmony | 11 | 1,2 | 1-2 | Let There Be Light (5:07), Red Terror (4:22) | 2.175 |
| W2 Ripped Cliffs | 8 | 1,6 | 1-3 | Human (4:28), Paracetamol (4:55) | 3.447 |
| W3 Iron Blue | 9 | 1,9 | 1-3 | Mortal Dash (4:39) | 5.375 |
| W1X Twilight Pass | 4 | 2,5 | 2-3 | (no tiene) | 6.163 |
| W4 Paths of Ruin | 10 | 4,0 | 3-6 | Cornered (5:08), Heatwave (5:10) | 7.919 |
| W5 Metallic Madness | 8 | 4,2 | 3-7 | SteamUnlocked (6:08) | 9.712 |
| W6 Mad Forest | 6 | 3,8 | 3-5 | Silly Billy (6:15) | 10.895 |
| W7 Lament of Innocence | 8 | 4,4 | 3-6 | Choma (5:50) | 12.734 |
| W8 Tropic of LARPing | 5 | 4,4 | 3-6 | Rempalago (5:05) | 13.945 |
| W9 Niagara Falls | 9 | 4,0 | 3-6 | Perseverance (4:09), Miles de Likes (5:05) | 15.878 |
| W10 Dwelling of Doom | 7 | 4,7 | 3-6 | No Party (2:33), Abandoned (3:39) | 17.167 |
| W11 Sky Sanctuary | 7 | 5,3 | 3-8 | You Are (4:34), Bonetravaganza (5:49) | 18.578 |
| W12 Circle of the Moon | 6 | 7,0 | 5-9 | Godspeed (6:04) | 19.731 |
| W13 Valley of Despair | 11 | 7,4 | 6-9 | Cataclysm (7:55), Broken Reality (7:35), Crossed Out (5:44), Suffering Siblings V3 (8:14) | 22.655 |
| W2X Belmont Pass | 7 | 6,7 | 5-8 | Found You (5:57) | 24.471 |
| W14 Abyss of Sorrow | 12 | 8,5 | 7-9 | Termination (5:16), Triple Trouble (8:28), Unbeatable (10:36) | 27.445 |
| WL Lost World REFLUX | 5 | 9,4 | 8-10 | Hakurei II (8:01) | 28.552 |
| W3X Rondo of Return | 4 | 3,0 | 3-3 | Static (4:04) | 29.354 |

La EXP es la suma de los segundos de cada canción la primera vez, yendo en el orden de la tabla. En total, 29.354.

**Cómo está hecho**

- Dentro de un mundo la dificultad no baja, salvo en las **casas** (cortas o de respiro), en algún castillo largo o justo después de uno, y en W8,
  donde Powerscaling va antes que Rempalago porque es lo que pasa antes en la historia.
- Los castillos llevan las largas. Hay dos cortos a propósito, los de W10: No Party, la del ratón, y Abandoned, la que se inunda, en el
  castillo que ya se llamaba «Sunken Castle».
- Los vídeos de Vocaloid, que no tienen personajes, van separados: como mucho dos seguidos. W3X lleva tres, como paseo de despedida.
- Los mods van juntos donde el tema ayuda: VAMP entera en W2, Ourple Guy en W7, Bikini Horrors en W8 y W9, Mario's Madness en W10,
  Dustin' en W11, y Touhou en W12 y el Lost World.

## Por mundo y nodo

En el orden en el que se juega. El número es el de la lámina.

### W1 · Meadow of Harmony (`world1`)

La pradera del principio. Todo 1 y 2: lo más tranquilo de cada mod, sin dos vídeos de Vocaloid seguidos.

| N.º | Nodo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| 1 | `w1-2` (casa) | Lo-Fight | 1 | 1:53 | abre la partida: corta y fácil |
| 2 | `w1-1` | Your Reality | 1 | 3:01 | rama al interruptor amarillo |
| 3 | `w1-3` | Poems n' Thorns | 1 | 2:19 | Doki Doki tranquila |
| 4 | `w1-4` | Miku | 1 | 3:39 | primera de Vocaloid |
| 5 | `w1-5` | Chocolate Milk | 1 | 2:40 | Sunky: la broma del primer mundo |
| 6 | `w1-6` | World Is Mine | 1 | 4:18 | Vocaloid larga |
| 7 | `castillo-final` | Let There Be Light | 1 | 5:07 | castillo largo y muy fácil |
| 8 | `w1-7` (casa) | Ursed | 1 | 2:46 | primera mecánica: la vida va en corazones |
| 9 | `w1-8` | Spoken For | 1 | 4:14 | abre W2 |
| 10 | `w1-9` | High School Conflict | 2 | 1:56 | la primera con algo de ritmo |
| 11 | `castillo-islote` | Red Terror | 2 | 4:22 | castillo largo; abre W6 |

### W2 · Ripped Cliffs (`world2`)

Los acantilados: VAMP entera (las notas de ESPACIO), Mid-Fight Masses y Entity.

| N.º | Nodo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| 1 | `w2-1` | Vamp | 1 | 1:36 | la primera de VAMP |
| 2 | `w2-2` | Parish | 1 | 1:49 | Sarvente, tranquila |
| 3 | `w2-3` | Promenade | 1 | 2:26 | Entity, tranquila |
| 4 | `castillo` | Human | 1 | 4:28 | castillo largo y tranquilo |
| 5 | `w2-4` | Violent | 2 | 1:35 | VAMP: primeras notas de ESPACIO |
| 6 | `w2-5` | Vivacious | 2 | 2:13 | VAMP: más ESPACIO; interruptor verde |
| 7 | `w2-6` | Godrays | 2 | 2:10 | Entity |
| 8 | `castillo-final` | Paracetamol | 3 | 4:55 | primer castillo de Bikini Horrors |

### W3 · Iron Blue (`world3`)

El subterráneo: cierran las fáciles.

| N.º | Nodo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| 1 | `w3-1` | Glitcher | 1 | 2:46 | Hex |
| 2 | `w3-2` | Weathergirl | 1 | 4:21 | Vocaloid larga |
| 3 | `w3-3` | Cat Patella | 2 | 2:28 | Gorefield, la suave |
| 4 | `w3-4` | Butcher Vanity | 2 | 3:06 | Vocaloid; abre la tienda de Gaster |
| 5 | `w3-5` | Space Girl | 2 | 3:21 | Funky Murder Night |
| 6 | `w3-6` | Machine Love | 2 | 3:41 | Vocaloid |
| 7 | `w3-7` (casa) | Avulsion | 2 | 3:30 | el laboratorio de Dustin', con los fallos dobles |
| 8 | `w3-8` | Birdbrain | 2 | 4:16 | Vocaloid larga |
| 9 | `castillo-final` | Mortal Dash | 3 | 4:39 | castillo largo de Funky Murder Night |

### W1X · Twilight Pass (`world1x`)

El cruce: cuatro canciones de paso.

| N.º | Nodo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| 1 | `x1-1` | Shotgun Shell | 2 | 2:11 | Entity, al salir de W3 |
| 2 | `x1-2` | World of Chaos | 2 | 4:15 | la ciudad, al salir de W10 |
| 3 | `x1-4` | Retry Now | 3 | 2:03 | Vocaloid corta; abre W4 |
| 4 | `x1-3` | The Uprising | 3 | 4:39 | Dustin', larga y suave; abre el hueco de W13 |

### W4 · Paths of Ruin (`world4`)

El infierno: Hotland (Cornered y Heatwave), el rojo de Scarlet y las Doki Doki oscuras.

| N.º | Nodo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| 1 | `w4-1` | Teto the 31st | 3 | 2:19 | Halloween para entrar al infierno |
| 2 | `w4-8` | Zavodila | 3 | 2:15 | Ruv y su tormenta; rama al interruptor rojo |
| 3 | `w4-2` | It's Complicated (Sayori Mix) | 3 | 2:28 | Doki Doki |
| 4 | `w4-3` | Your Demise | 4 | 2:42 | primeras notas que matan |
| 5 | `w4-4` (casa) | PoPiPo | 3 | 1:45 | casa: la más corta |
| 6 | `w4-5` | Crucify (Yuri Mix) | 4 | 2:54 | Doki Doki, Yuri |
| 7 | `castillo` | Cornered | 4 | 5:08 | Undyne: castillo largo |
| 8 | `w4-6` | Atrocity | 4 | 2:34 | Jellybean |
| 9 | `w4-7` | Scarlet | 6 | 2:01 | Flandre: rojo sobre rojo |
| 10 | `castillo-final` | Heatwave | 6 | 5:10 | Hotland: castillo largo, cierra el infierno |

### W5 · Metallic Madness (`world5`)

La fortaleza de metal: Sonic.exe, la parodia de Sonic de Mario's Madness y SteamUnlocked.

| N.º | Nodo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| 1 | `w5-1` | Fight or Flight | 3 | 3:38 | Sonic.exe: la barra de miedo |
| 2 | `w5-2` | MARIO SING AND GAME RYTHM 9 | 4 | 3:20 | Somari: los anillos son la vida |
| 3 | `w5-3` (casa) | Kyu-kurarin | 3 | 3:36 | casa: Vocaloid |
| 4 | `w5-4` | Prey | 4 | 4:54 | Sonic.exe, también con anillos; interruptor azul |
| 5 | `w5-5` | Execution Clap | 4 | 3:14 | Vocaloid |
| 6 | `w5-6` | Override | 5 | 2:19 | Vocaloid |
| 7 | `castillo` | SteamUnlocked | 4 | 6:08 | castillo muy largo, con batalla |
| 8 | `w5-7` | Fatality | 7 | 2:44 | el trozo aislado, al que se llega tarde desde W2X: ventanas de error |

### W6 · Mad Forest (`world6`)

El primer bosque: Entity, Ourple, Selever y Gorefield.

| N.º | Nodo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| 1 | `w6-1` | Parasite | 3 | 2:06 | Entity |
| 2 | `w6-2` | Terminated | 3 | 4:17 | Ourple: las flechas cambian de lado |
| 3 | `w6-3` | Casanova | 4 | 2:01 | Selever |
| 4 | `w6-4` | Bake no Hana | 4 | 1:56 | Vocaloid corta; abre la tienda |
| 5 | `w6-5` | Mondaylovania | 4 | 3:08 | Gorefield: notas azules y naranjas |
| 6 | `castillo` | Silly Billy | 5 | 6:15 | castillo muy largo: el rival quita vida |

### W7 · Lament of Innocence (`world7`)

El bosque oscuro: de noche con Ourple Guy (tres seguidas) y Choma de castillo.

| N.º | Nodo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| 1 | `w7-1` | Worship | 3 | 1:52 | Sarvente, gótica |
| 2 | `w7-2` | Bad Apple | 3 | 3:39 | sombras en blanco y negro |
| 3 | `w7-3` | Pop-a-Corn | 3 | 4:57 | el circo de Bikini Horrors |
| 4 | `w7-4` | Ego Renegade Boy | 4 | 3:18 | Vocaloid |
| 5 | `w7-5` | Dismantle | 5 | 3:17 | Ourple |
| 6 | `w7-6` | Bite | 5 | 4:25 | Ourple: puertas y luces; abre la tubería a W10 |
| 7 | `w7-7` | Midnight | 6 | 3:21 | Ourple: ráfagas muy densas |
| 8 | `castillo` | Choma | 6 | 5:50 | castillo largo |

### W8 · Tropic of LARPing (`world8`)

El trópico es de Bikini Horrors, con Rempalago de jefe (lo decidiste tú) y su historia en orden: Powerscaling y luego su secuela.

| N.º | Nodo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| 1 | `w8-1` | Sorry Missclick | 3 | 3:13 | Bikini; interruptor naranja y tienda |
| 2 | `w8-2` | Larping the Rooms | 4 | 2:30 | la que da nombre al mundo |
| 3 | `w8-3` | Powerscaling | 6 | 3:42 | Bikini: lo que pasa antes de Rempalago |
| 4 | `castillo-final` | Rempalago | 5 | 5:05 | el jefe que pediste: 6 teclas |
| 5 | `w8-4` | Flintstone | 4 | 5:41 | Bikini, larga y más suave; abre W9 |

### W9 · Niagara Falls (`world9`)

Las cataratas: un mundo largo y llano que acaba fuerte.

| N.º | Nodo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| 1 | `w9-1` | Barnacles | 3 | 5:08 | percebes: sigue el hilo de Bikini desde W8 |
| 2 | `w9-2` | Looping the Rooms | 3 | 2:14 | Vocaloid; interruptor morado |
| 3 | `w9-3` | Young Girl A | 3 | 4:02 | Vocaloid |
| 4 | `castillo` | Perseverance | 4 | 4:09 | Undyne en la cascada: el sitio exacto |
| 5 | `w9-4` | I'm Talking to You | 4 | 2:18 | Vocaloid |
| 6 | `w9-5` | Fantasy Girl 01 | 4 | 3:22 | el concierto de Project Funkin |
| 7 | `w9-6` | Rot for Clout | 4 | 3:48 | Vocaloid |
| 8 | `w9-7` | Hito Mania | 5 | 2:07 | Vocaloid corta |
| 9 | `castillo-final` | Miles de Likes | 6 | 5:05 | castillo largo, con sustos |

### W10 · Dwelling of Doom (`world10`)

Las tuberías viejas: siete seguidas de Mario's Madness. Las dos más duras (Demise y Unbeatable) se guardan para el final del juego.

| N.º | Nodo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| 1 | `w10-1` | Paranoia | 3 | 3:52 | Virtual Boy, la más suave |
| 2 | `w10-2` | Golden Land | 4 | 2:20 | Game Boy |
| 3 | `castillo` | No Party | 4 | 2:33 | la del ratón: calcar palabras |
| 4 | `w10-3` | Bad Day | 5 | 3:22 | secreto: la llave escondida |
| 5 | `w10-4` | Last Course | 6 | 2:56 | esquivar lenguas; interruptor café |
| 6 | `w10-5` | Dictator | 6 | 2:47 | las balas Bill matan: recién sacada la carta café |
| 7 | `castillo-final` | Abandoned | 5 | 3:39 | Wet World: la canción que se inunda, en el «Sunken Castle» |

### W11 · Sky Sanctuary (`world11`)

La nieve: Snowdin y Sans de Dustin', y Cirno con su hielo.

| N.º | Nodo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| 1 | `w11-1` | Beathoven (Natsuki Mix) | 5 | 1:49 | corta |
| 2 | `w11-2` | Baumkuchen End Credits | 5 | 2:26 | Vocaloid |
| 3 | `w11-3` | Kinemorto | 5 | 3:13 | Snowdin |
| 4 | `castillo` | You Are | 5 | 4:34 | Dustin': castillo largo |
| 5 | `w11-4` (casa) | Perfect Math | 3 | 2:06 | casa: Cirno, con las notas de hielo; respiro |
| 6 | `w11-5` | Lore | 6 | 3:34 | Ourple |
| 7 | `castillo-final` | Bonetravaganza | 8 | 5:49 | Sans: castillo largo |

### W12 · Circle of the Moon (`world12`)

El cielo: el despegue, un eclipse y la luna, con la Sakuya nueva en las dos últimas.

| N.º | Nodo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| 1 | `w12-1` | Launch Sequence | 5 | 1:54 | el despegue |
| 2 | `w12-2` | YARARARA | 5 | 2:34 | Teto |
| 3 | `w12-3` | Tetoris | 7 | 2:23 | Vocaloid |
| 4 | `castillo` | Godspeed | 7 | 6:04 | castillo largo bajo un eclipse |
| 5 | `w12-4` | Lunadial | 9 | 2:43 | el nivel que es la luna |
| 6 | `w12-5` | Flowering Night | 9 | 3:35 | Touhou: cierra la luna |

### W13 · Valley of Despair (`world13`)

El valle de lava, con cuatro castillos. En la isla de Bowser, la puerta al Lost World.

| N.º | Nodo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| 1 | `w13-1` | Gospel | 6 | 2:20 | el demonio de Sarvente |
| 2 | `w13-2` | You Can't Run | 7 | 2:41 | Sonic.exe |
| 3 | `w13-3` (casa) | Medicine | 6 | 2:00 | casa: corta |
| 4 | `w13-4` | Toxic Gossip Train | 7 | 2:52 | Vocaloid |
| 5 | `w13-5` | Thermal Shock | 7 | 4:31 | el Core de Dustin': lava |
| 6 | `castillo` | Cataclysm | 8 | 7:55 | castillo larguísimo, cinco fases |
| 7 | `w13-6` | No Hero Remix | 7 | 2:08 | Pibby: una espada fallada mata |
| 8 | `w13-7` | Chaos | 8 | 2:44 | secreto: las siete esmeraldas |
| 9 | `castillo-final` | Broken Reality | 8 | 7:35 | castillo larguísimo |
| 10 | `castillo-isla` | Crossed Out | 8 | 5:44 | isla: castillo de la puerta |
| 11 | `castillo-bowser` | Suffering Siblings V3 | 9 | 8:14 | isla: castillo de Bowser; abre el Lost World |

### W2X · Belmont Pass (`world2x`)

La meseta de Belmont. Cada brazo sigue la dificultad del mundo del que se llega: W5, W12 y W13.

| N.º | Nodo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| 1 | `x2-1` | Rolling Girl | 5 | 3:09 | brazo de W5 |
| 2 | `x2-2` | Split Dance | 6 | 2:27 | brazo de W5 |
| 3 | `x2-3` | Monitoring | 6 | 3:01 | brazo de W12 |
| 4 | `x2-4` | Ultra Field | 7 | 3:12 | brazo de W12: Gorefield |
| 5 | `x2-6` | Markov | 7 | 3:51 | brazo de W13: Bad Ending |
| 6 | `castillo` | Found You | 8 | 5:57 | brazo de W13: castillo largo |
| 7 | `x2-5` | Trick or Trouble | 8 | 8:39 | la cueva a W14: la más larga de Bikini |

### W14 · Abyss of Sorrow (`world14`)

El final: de 7 a 9, y los tres castillos más duros. Demise y Unbeatable cierran Mario's Madness.

| N.º | Nodo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| 1 | `w14-1` | Akage Reimagined | 8 | 2:18 | golpes de vida a tiempo fijo |
| 2 | `w14-2` | Laughing Fit | 8 | 1:57 | el concierto de Miku, corta y densa |
| 3 | `w14-3` (casa) | Ievan Polkka | 7 | 2:29 | casa: corta |
| 4 | `w14-4` | Overhead Erect | 8 | 3:11 | Whitty |
| 5 | `w14-5` | Endless JP | 8 | 3:23 | Majin: las flechas barren la pantalla |
| 6 | `castillo` | Termination | 9 | 5:16 | QT: sierras, castillo largo |
| 7 | `w14-6` | Ballistic | 9 | 2:33 | Whitty, la última |
| 8 | `w14-7` | Mesmerizer | 9 | 2:36 | Vocaloid |
| 9 | `w14-8` (casa) | Epiphany | 9 | 3:10 | casa: Monika y sus notas que matan |
| 10 | `w14-9` | Demise | 9 | 3:37 | la más densa de Mario's Madness |
| 11 | `castillo-14` | Triple Trouble | 9 | 8:28 | castillo larguísimo: Sonic.exe |
| 12 | `castillo-final` | Unbeatable | 9 | 10:36 | el último castillo: la más larga del juego |

### WL · Lost World REFLUX (`worldl`)

Lo más raro y lo más difícil: las tres canciones de 10 y Hakurei II de castillo.

| N.º | Nodo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| 1 | `wl-1` | Ghost Train | 8 | 2:34 | el vídeo lo tapa todo |
| 2 | `wl-2` | OEEA | 10 | 1:47 | el gato |
| 3 | `wl-3` | Rabbit Hole Metal | 10 | 2:42 | la más densa de Vocaloid |
| 4 | `wl-4` | Night of Nights | 10 | 3:23 | Touhou: la más difícil del juego |
| 5 | `castillo` | Hakurei II | 9 | 8:01 | castillo larguísimo: Reimu y sus balas |

### W3X · Rondo of Return (`world3x`)

La vuelta a casa: un paseo tranquilo que acaba en el concierto de Miku.

| N.º | Nodo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| 1 | `x3-1` | Konton Boogie | 3 | 2:35 | Vocaloid |
| 2 | `x3-2` | So Sorry | 3 | 3:18 | Vocaloid |
| 3 | `castillo` | Static | 3 | 4:04 | castillo largo y tranquilo |
| 4 | `x3-3` | Future Sound | 3 | 3:25 | el concierto de despedida |

## Las 18 versiones que no llevan nodo

| En el mapa | Mundo | Se abre en Freeplay |
|---|---|---|
| Lo-Fight (1) | W1 | Lo-Fight Erect (4) |
| Chocolate Milk (1) | W1 | Vanilla Milk (5) |
| Glitcher (1) | W3 | Glitcher 2026 Ver. (1) |
| Glitcher (1) | W3 | Glitcher (Monika Mix) (1) |
| Kyu-kurarin (3) | W5 | Kyu-kurarin Sekai (3) |
| Override (5) | W5 | Override Sekai (4) |
| Bake no Hana (4) | W6 | Bake no Hana Sekai (4) |
| Bad Apple (3) | W7 | Bad Apple Sekai (3) |
| Crossed Out (8) | W13 | Crossed Out Nightmare (8) |
| Suffering Siblings V3 (9) | W13 | Suffering Siblings (8) |
| Monitoring (6) | W2X | Monitoring Best Friend Remix (6) |
| Ievan Polkka (7) | W14 | Ievan Polkka BF Mix (4) |
| Overhead Erect (8) | W14 | Overhead (4) |
| Endless JP (8) | W14 | Endless US (5) |
| Epiphany (9) | W14 | Epiphany (Lyrics) (8) |
| Rabbit Hole Metal (10) | WL | Rabbit Hole (9) |
| Night of Nights (10) | WL | Night of Nights (Classic) (5) |
| Konton Boogie (3) | W3X | Konton Boogie Sekai (4) |

En cada pareja va al mapa la que mejor le viene a la curva. Por eso Overhead Erect y Endless JP están en W14 y sus versiones normales se abren
con ellas. Si prefieres tener **Night of Nights (Classic)** en el mapa, que es la última que pediste, su sitio es W12 (por ejemplo, en
`w12-2`), y YARARARA, que es la que está ahí, se quedaría sin nodo.

## Antes de aplicarla

Leído en el código (`OverworldData.lockedSongs`), no probado:

- **Una canción que no está en ningún nodo sale siempre abierta en Freeplay.** La propuesta anterior decía lo contrario. Las 18 versiones se
  verían desde el principio: hay que programar `unlocksWith` (ya está escrito en `freeplay.json` para tres, pero el juego no lo lee).
- **Una canción se abre cuando su nodo está abierto, no cuando se supera**, y 30 nodos empiezan con `unlocked` (las entradas de los mundos).
  Lo propuesto: que se abra al superar el nivel.
- Las cinemáticas de entrada de Cat Patella, Fight or Flight, Golden Land y Cataclysm van cuando esas canciones estén en el mapa (decidido
  el 16/12/2026).
- Las llaves y los secretos de Bad Day y Chaos se ponen en sus nodos.
- **Test**, la canción del código, no va en ningún nodo.

## Atajos del mapa

Con cuántas canciones se llega, como poco, a la puerta de cada mundo (`.claude/propuesta-mundos/atajos.py`, aproximado):

| A dónde | Canciones | La más dura por el camino | Al llegar te espera | Propongo |
|---|---|---|---|---|
| **W14**, el final | 38 | 9 | 8 | **Cerrarlo**: que la cueva (`x2-5`) pida los otros seis niveles de W2X |
| W13, por el hueco de W1X | 23 | 4 | 6 | Dejarlo: es un mundo secreto |
| W13, la isla de Bowser | 31 | 6 | 8 | Dejarlo |
| Lost World | 33 | 9 | 8 | Dejarlo |
| W10, por la tubería de W7 | 21 | 5 | 3 | Nada: ya no acaba en Demise |

El cierre de W14 está simulado: se sigue llegando a todo, 60 partidas al azar acaban completas y hacen falta 68 canciones. Es quitar `x2-5`
de lo que abren `x2-2`, `x2-4` y el castillo, y ponerle `needLevels: 6`. Falta verlo en el juego.

## Cartas

| Carta | Cae en | Lectura |
|---|---|---|
| Amarilla (8): avisa de los secretos | W1, tras Your Reality | Solo hay dos secretos, Bad Day y Chaos. Vale como carta de aprendizaje |
| Verde (9): +5 % de vida ganada | W2, tras Vivacious | No se nota: **+10 %** |
| Roja (10): −5 % de vida perdida | W4, tras Zavodila | No se nota: **−10 %** |
| Azul (J): ni veneno ni rival que quite vida | W5, tras Prey | Buen sitio: justo antes de Silly Billy (W6), Rempalago (W8) y Last Course (W10) |
| Naranja (Q): +20 % de EXP | W8, tras Sorry Missclick | No sirve mientras no haya nada caro que comprar |
| Morada (K): las flechas no se mueven | W9, tras Looping the Rooms | La más fuerte: quita la gracia a Kinemorto, Broken Reality, Endless JP y OEEA. No ponerla antes |
| Café (A): salva un golpe mortal | W10, tras Last Course | El mejor sitio: la canción siguiente es Dictator, la de las balas que matan |
| Negra (JOKER): pulsar flechas negras | Lost World, tras su castillo | Llega al final del todo: las flechas negras solo tendrían sentido en W3X o al repetir canciones |

## EXP y tienda

La tienda de Gaster solo vende la segunda ranura de cartas, por 3.000, y a la primera tienda (W3) se llega ya con unos 4.200. Después sobran más de
26.000 sin nada que comprar.

| Objeto | Precio | Cuándo se puede pagar |
|---|---|---|
| Segunda ranura de cartas | **5.000** (hoy 3.000) | Al acabar W3 |
| Tercera ranura de cartas | **12.000** | En la tienda de W8 (se llega con unos 12.900) |
| Las 18 versiones, si eliges venderlas | unos 500 cada una | Desde la primera tienda |

## La dificultad (1-10)

Sale de `python tools/song_difficulty.py`, que mide el chart en Hard: notas por segundo, la ráfaga más densa, repetidas y seguidas, notas largas,
duración y una tabla de mecánicas escrita a mano. La fórmula está en el propio script. Las 155 quedan así:

| 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|
| 17 | 13 | 27 | 26 | 18 | 14 | 10 | 15 | 12 | 3 |

Donde más se separa de la etiqueta de `CANCIONES.md`, por si al jugarlas no te cuadra: **Laughing Fit** (8, etiqueta Normal), **Markov** (7, Normal),
**Beathoven (Natsuki Mix)** (5, Fácil), **Flintstone** (4, Fácil) y **Ursed** (1, Normal). Se corrigen en la tabla `MECANICAS` del script o con un ajuste.
