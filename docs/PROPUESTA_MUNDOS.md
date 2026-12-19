# Propuesta: canciones por mundo y nodo, dificultad 1-10 y balance de las cartas

> Estado: **propuesta para revisar** (18/12/2026). No se ha tocado ningún mundo ni el código del juego: solo `tools/song_difficulty.py`
> y `assets/shared/data/freeplay.json` (que ya lee el Freeplay nuevo). Todo lo que sigue se cambia si no te gusta.

## Resumen en cinco líneas

1. Cada canción tiene una **dificultad 1-10** calculada del chart Hard (`tools/song_difficulty.py`, reproducible; fórmula abajo).
2. Hay **137 nodos de canción y 140 canciones** (con Atrocity única y Barnacles): propongo que **3 no lleven nodo** y se desbloqueen en
   Freeplay con su gemela (mismo chart, solo cambia la voz). Alternativas abajo.
3. La curva sube **W1 (1,2) → W14 (8,5) → Lost World (9,4)**, con castillos largos (20 de 28 duran 4:30 o más) y casas cortas.
   El reparto está limitado por la bolsa: solo hay 29 canciones de dificultad 1-2 y 14 de 9-10.
4. **Riesgo de atajos** del grafo (W5 → W2X → W14, el hueco de W13, la estrella W9 → isla de Bowser): sección "Atajos".
5. **Cartas**: casi todas tienen sentido; la verde y la roja (±5 %) son demasiado pequeñas, la amarilla casi no se nota y la negra no tiene
   nada que hacer sin canciones con flechas negras. Y con EXP = segundos, la tienda de 3000 EXP queda **regalada** (sección "EXP").

## Cómo se calcula la dificultad

`python tools/song_difficulty.py` imprime la tabla y la comprobación; con `--write` escribe `assets/shared/data/freeplay.json`
y con `--csv ruta` un CSV. Todo sale del chart Hard (o del único chart sin sufijo de Crossed Out, su Nightmare y Choma) y del `Inst.ogg`:

| Medida | Qué es |
|---|---|
| `dens` | Notas del jugador por segundo entre la primera y la última nota (sin las que no hay que tocar: veneno, fantasma, Markov, Flandre...) |
| `pico5` | Máximo de notas por segundo en una ventana de 5 s |
| `rapidas`, `jacks` | Proporción de notas a menos de 170 ms de la anterior (streams) y de notas repetidas en la misma columna a menos de 200 ms |
| `sostenidas` | Proporción de notas largas (≥ 200 ms): aflojan |
| duración | Segundos del `Inst.ogg` (también será la EXP) |
| mecánicas | Tabla `MECANICAS` del script, sacada de `CANCIONES.md` (fallos x2, esquivar, vida que baja, teclas extra, ratón...) |

```
base   = 1 + 1,5·(dens − 1,7)  si dens < 3  |  3 + 2·(dens − 3)  si 3 ≤ dens < 5  |  7 + 1,5·(dens − 5)  si dens ≥ 5
bruta  = base + clip(0,35·(pico5 − 8,5), −0,8, +1,5) + clip(2·(rapidas − 0,30) + (jacks − 0,10), ±0,6)
       − 0,6·sostenidas + clip(0,4·(minutos − 4), 0, 1,5) + 1,4·(suma de penalizaciones de mecánicas, tope 3)
final  = bruta si ≤ 8; si no, 8 + 2·(1 − e^(−(bruta − 8)/3,5))   → se redondea y se recorta a 1-10
```

Calibrada contra las etiquetas de `CANCIONES.md` (media de la dificultad por etiqueta): Fácil 1,8 · Normal 3,7 · Difícil 6,0 ·
Muy difícil 7,6 · Extrema 9,0. Reparto de las 140: **1: 16 · 2: 13 · 3: 23 · 4: 23 · 5: 14 · 6: 13 · 7: 9 · 8: 15 · 9: 11 · 10: 3.**

Cosas a saber: el jugador son las notas de columna < 4 si el chart es `psych_v1` (como hace `PlayState`), y con `mustHitSection` en los
demás. Las notas que no hay que tocar no cuentan, así que en unas pocas (Hakurei II, Termination, Crossed Out...) la cifra de notas es menor que la
de la tabla de `CANCIONES.md` (`--check` las lista). **Atrocity** se mide con el chart y el audio del mod nuevo
(`skeletons-vs-jellybean`, 441 notas, 2:34, dificultad 4; la de hoy, la vieja, no cuenta). **Barnacles** no está portada: se mide con el chart de Codename
de Bikini Horrors (726 notas, 5:08) y **no incluye sus mecánicas** (sin ver el escenario no sé si las tiene): dificultad 3 provisional.

## Reparto por mundo (visión general)

| Mundo | Nodos | Dif. media | Rango | EXP (suma de segundos) | EXP acumulada en el orden recomendado* |
|---|---|---|---|---|---|
| W1 Meadow of Harmony | 11 | 1.2 | 1-2 | 2.180 | 2.180 |
| W2 Ripped Cliffs | 8 | 1.6 | 1-3 | 1.272 | 3.452 |
| W3 Iron Blue | 9 | 1.9 | 1-3 | 1.928 | 5.380 |
| W1X Twilight Pass | 4 | 2.5 | 2-3 | 788 | 6.168 |
| W4 Paths of Ruin | 10 | 4.0 | 3-6 | 1.756 | 7.924 |
| W5 Metallic Madness | 8 | 3.8 | 3-5 | 1.839 | 9.763 |
| W6 Mad Forest | 6 | 3.8 | 3-5 | 1.183 | 10.946 |
| W7 Lament of Innocence | 8 | 4.4 | 3-6 | 1.560 | 12.506 |
| W8 Tropic of LARPing | 5 | 4.2 | 3-6 | 1.119 | 13.625 |
| W9 Niagara Falls | 9 | 4.4 | 4-5 | 1.613 | 15.238 |
| W10 Dwelling of Doom | 7 | 5.3 | 3-9 | 1.287 | 16.525 |
| W11 Sky Sanctuary | 7 | 5.7 | 5-8 | 1.413 | 17.938 |
| W12 Circle of the Moon | 6 | 7.3 | 6-9 | 1.115 | 19.053 |
| W13 Valley of Despair | 11 | 7.6 | 7-9 | 2.896 | 21.949 |
| W2X Belmont Pass | 7 | 6.7 | 5-8 | 1.886 | 23.835 |
| W14 Abyss of Sorrow | 12 | 8.5 | 8-9 | 3.122 | 26.957 |
| WL Lost World REFLUX | 5 | 9.4 | 8-10 | 782 | 27.739 |
| W3X Rondo of Return | 4 | 3.0 | 3-3 | 816 | 28.555 |
| **Total** | **137** | 4.8 | 1-10 | **28.555** | |

\* El orden recomendado es el del número del mundo (W1, W2, W3, W1X, W4 ... W14, WL, W3X); los jugadores pueden ir por otras rutas (ver "Atajos").
EXP = segundos de la canción, la primera vez (el 20 % al repetir).

**Criterios**

- Dificultad no decreciente a lo largo del recorrido de cada mundo; la excepción son las **casas** (canciones cortas o calmadas, pueden bajar) y las
  ramas con interruptor.
- **Castillo final = la canción más larga o más difícil del mundo**: de los 28 castillos, 20 duran 4:30 o más. Los más largos quedan para el final del juego
  (Hakurei II 8:01, Triple Trouble 8:28, Suffering Siblings V3 8:14, Broken Reality, Cataclysm, Trick or Trouble).
- **Temas** cuando no chocan con la curva: infierno = Hotland/Scarlet (W4), fortaleza metálica = Sonic.exe y Vocaloid de máquinas (W5),
  bosques = Entity y Ourple (W6, W7), tropical = Bikini Horrors y las «Rooms» (W8), cataratas = Perseverance (W9), tuberías viejas =
  todo Mario's Madness (W10), nieve = Snowdin y Sans (W11), luna = Lunadial (W12), lava y desesperación = Sonic.exe, Pibby y Crossed Out (W13),
  Lost World = lo más raro (OEEA, Ghost Train) y lo más denso.
- Variantes de una misma canción (Sekai, Erect, Metal, Lyrics, Nightmare...) nunca van en el mismo mundo que su gemela.
- Las canciones con secreto: **Bad Day** (llave) en `w10-3`, **Chaos** (7 esmeraldas) en `w13-6`: los dos son mundos secretos, y el aviso de la carta
  amarilla (de W1) llega a tiempo.

## Por mundo y nodo

Los nodos van en el **orden en el que se juegan** (no el de ID); `w1-1` y `w4-8` son ramas hacia un interruptor. «Tipo» sale de la imagen del nodo.

### W1 · Meadow of Harmony (`world1`)

Pradera de inicio. Todo Fácil (1-2): Vocaloid tranquilas, Doki Doki y Lo-Fight. Es el tutorial del juego.

| Nodo | Tipo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| `w1-2` | casa | Lo-Fight | 1 | 1:53 | la más corta y floja: abre la partida |
| `w1-1` | nivel | Your Reality | 1 | 3:01 | Doki Doki suave |
| `w1-3` | nivel | Poems n' Thorns | 1 | 2:19 | Doki Doki suave |
| `w1-4` | nivel | Miku | 1 | 3:39 | Vocaloid tranquila |
| `w1-5` | nivel | Spoken For | 1 | 4:14 | Vocaloid larga y tranquila |
| `w1-6` | nivel | World Is Mine | 1 | 4:18 | Vocaloid larga y tranquila |
| `castillo-final` | castillo | Let There Be Light | 1 | 5:07 | castillo largo (5:07) pero Fácil |
| `w1-7` | casa | Ursed | 1 | 2:46 | corazones: casa, fácil |
| `w1-8` | nivel | Glitcher (Monika Mix) | 1 | 2:45 | Doki Doki, cambia de escenario |
| `w1-9` | nivel | High School Conflict | 2 | 1:56 | primera con algo de ritmo (2) |
| `castillo-islote` | castillo | Red Terror | 2 | 4:22 | castillo largo (4:22), el techo de W1 |

### W2 · Ripped Cliffs (`world2`)

Acantilados con cascada. Fáciles; Mid-Fight Masses (lluvia, tormenta), VAMP y Entity.

| Nodo | Tipo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| `w2-1` | nivel | Vamp | 1 | 1:36 | VS VAMP, la más corta del juego |
| `w2-2` | nivel | Parish | 1 | 1:49 | sakura/lluvia, Mid-Fight Masses |
| `w2-3` | nivel | Promenade | 1 | 2:26 | Entity, calmada |
| `castillo` | castillo | Human | 1 | 4:28 | castillo largo y tranquilo (4:28) |
| `w2-4` | nivel | Violent | 2 | 1:35 | VAMP: notas de ESPACIO (primera mecánica nueva) |
| `w2-5` | nivel | Vivacious | 2 | 2:13 | VAMP, ESPACIO |
| `w2-6` | nivel | Godrays | 2 | 2:10 | Entity |
| `castillo-final` | castillo | Paracetamol | 3 | 4:55 | castillo largo (4:55) de Bikini, Fácil |

### W3 · Iron Blue (`world3`)

Subterráneo con cristales. Fáciles-normales: Gorefield, Funky Murder Night y las canciones tranquilas de Entity y Vocaloid.

| Nodo | Tipo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| `w3-1` | nivel | Glitcher | 1 | 2:46 | Hex, fácil |
| `w3-2` | nivel | Weathergirl | 1 | 4:21 | Vocaloid larga, Fácil |
| `w3-3` | nivel | Cat Patella | 2 | 2:28 | Gorefield, la suave |
| `w3-4` | nivel | Butcher Vanity | 2 | 3:06 | Vocaloid |
| `w3-5` | nivel | Space Girl | 2 | 3:21 | Funky Murder Night, barras de cine |
| `w3-6` | nivel | Machine Love | 2 | 3:41 | Vocaloid |
| `w3-7` | casa | Avulsion | 2 | 3:30 | casa: Dustin', fallos x2 pero pocas notas |
| `w3-8` | nivel | Birdbrain | 2 | 4:16 | Vocaloid larga |
| `castillo-final` | castillo | Mortal Dash | 3 | 4:39 | castillo largo (4:39) de FMN |

### W1X · Twilight Pass (`world1x`)

El cruce. Cuatro nodos de paso, Fácil-Normal. `x1-3` lleva al hueco de W13.

| Nodo | Tipo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| `x1-1` | nivel | Shotgun Shell | 2 | 2:11 | Entity |
| `x1-2` | nivel | World of Chaos | 2 | 4:15 | Fácil larga |
| `x1-4` | nivel | Retry Now | 3 | 2:03 | Vocaloid corta |
| `x1-3` | nivel | The Uprising | 3 | 4:39 | Dustin', larga (4:39) y suave; abre el hueco a W13 |

### W4 · Paths of Ruin (`world4`)

Infierno: las dos de Hotland/Core de Dustin' (Heatwave cierra el mundo), Scarlet (rojo) y canciones oscuras de Doki Doki.

| Nodo | Tipo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| `w4-1` | nivel | Teto the 31st | 3 | 2:19 | Vocaloid |
| `w4-8` | nivel | Zavodila | 3 | 2:15 | tormenta (Mid-Fight Masses) |
| `w4-2` | nivel | It's Complicated (Sayori Mix) | 3 | 2:28 | Doki Doki |
| `w4-3` | nivel | Your Demise | 4 | 2:42 | Markov: notas que matan (primer vistazo a una mecánica seria) |
| `w4-4` | casa | PoPiPo | 3 | 1:45 | casa: la más corta |
| `w4-5` | nivel | Crucify (Yuri Mix) | 4 | 2:54 | Doki Doki, Yuri |
| `castillo` | castillo | Cornered | 4 | 5:08 | castillo medio largo (5:08), Undyne |
| `w4-6` | nivel | Atrocity | 4 | 2:34 | Atrocity Fan Sprites |
| `w4-7` | nivel | Scarlet | 6 | 2:01 | rojo = infierno; middlescroll y Flandre |
| `castillo-final` | castillo | Heatwave | 6 | 5:10 | Hotland: castillo largo (5:10) y cierre del infierno |

### W5 · Metallic Madness (`world5`)

Fortaleza metálica: Sonic.exe (Fight or Flight, Prey) y Vocaloid de máquinas (Override, Execution Clap). Un castillo largo: SteamUnlocked.

| Nodo | Tipo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| `w5-1` | nivel | Fight or Flight | 3 | 3:38 | Sonic.exe: barra de miedo |
| `w5-2` | nivel | Young Girl A | 3 | 4:02 | Vocaloid |
| `w5-3` | casa | Kyu-kurarin | 3 | 3:36 | casa: Vocaloid |
| `w5-4` | nivel | Override Sekai | 4 | 1:58 | Vocaloid (máquinas) |
| `w5-5` | nivel | Execution Clap | 4 | 3:14 | Vocaloid |
| `w5-6` | nivel | Prey | 4 | 4:54 | Sonic.exe: saltar con ESPACIO |
| `castillo` | castillo | SteamUnlocked | 4 | 6:08 | castillo larguísimo (6:08): batalla de corazones |
| `w5-7` | nivel | Rolling Girl | 5 | 3:09 | trozo aislado de la izquierda, al que se llega tarde por las tuberías moradas de W2X |

### W6 · Mad Forest (`world6`)

Bosque: Entity (Parasite), Terminated, Casanova y Silly Billy como castillo largo.

| Nodo | Tipo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| `w6-1` | nivel | Parasite | 3 | 2:06 | Entity en el bosque |
| `w6-2` | nivel | Terminated | 3 | 4:17 | Ourple, larga y Fácil-Normal |
| `w6-3` | nivel | Casanova | 4 | 2:01 | Mid-Fight Masses |
| `w6-4` | nivel | Bake no Hana | 4 | 1:56 | Vocaloid corta |
| `w6-5` | nivel | Mondaylovania | 4 | 3:08 | Gorefield |
| `castillo` | castillo | Silly Billy | 5 | 6:15 | castillo largo (6:15): el rival quita vida |

### W7 · Lament of Innocence (`world7`)

Bosque oscuro / gótico (Lament of Innocence): la noche de Ourple Guy (Dismantle, Midnight) y Choma, de castillo.

| Nodo | Tipo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| `w7-1` | nivel | Worship | 3 | 1:52 | Mid-Fight Masses, gótica |
| `w7-2` | nivel | Bad Apple Sekai | 3 | 3:51 | Touhou en el bosque oscuro |
| `w7-3` | nivel | Lo-Fight Erect | 4 | 3:14 | Whitty |
| `w7-4` | nivel | Ievan Polkka BF Mix | 4 | 2:27 | Vocaloid |
| `w7-5` | nivel | Overhead | 4 | 2:08 | Whitty |
| `w7-6` | nivel | Dismantle | 5 | 3:17 | Ourple, de noche |
| `w7-7` | nivel | Midnight | 6 | 3:21 | Ourple, ráfagas densas |
| `castillo` | castillo | Choma | 6 | 5:50 | castillo largo (5:50), Normal-Difícil |

### W8 · Tropic of LARPing (`world8`)

Secreto tropical: Bikini Horrors (Barnacles, Rempalago, Powerscaling) y las dos «Rooms» (LARPing).

| Nodo | Tipo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| `w8-1` | nivel | Looping the Rooms | 3 | 2:14 | las «Rooms» van con LARPing |
| `w8-2` | nivel | Barnacles | 3 | 5:08 | Bikini (5:08); dificultad estimada, ver nota |
| `w8-3` | nivel | Larping the Rooms | 4 | 2:30 | LARPing |
| `castillo-final` | castillo | Rempalago | 5 | 5:05 | castillo largo (5:05): 6 teclas |
| `w8-4` | nivel | Powerscaling | 6 | 3:42 | Bikini; sale hacia W9 |

### W9 · Niagara Falls (`world9`)

Secreto, cataratas: Perseverance (Undyne), Bite y Vocaloid medianas. Plano y largo: 4-5.

| Nodo | Tipo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| `w9-1` | nivel | Konton Boogie Sekai | 4 | 2:03 | Vocaloid |
| `w9-2` | nivel | I'm Talking to You | 4 | 2:18 | Vocaloid |
| `w9-3` | nivel | Rot for Clout | 4 | 3:48 | Vocaloid |
| `castillo` | castillo | Perseverance | 4 | 4:09 | castillo: Undyne/cascadas |
| `w9-4` | nivel | Ego Renegade Boy | 4 | 3:18 | Vocaloid |
| `w9-5` | nivel | Hito Mania | 5 | 2:07 | Vocaloid |
| `w9-6` | nivel | Override | 5 | 2:19 | Vocaloid |
| `w9-7` | nivel | Baumkuchen End Credits | 5 | 2:26 | Vocaloid |
| `castillo-final` | castillo | Bite | 5 | 4:25 | castillo largo-medio (4:25) de Ourple |

### W10 · Dwelling of Doom (`world10`)

Secreto, tuberías viejas: **las seis de Mario's Madness que quedan** y Demise de jefe (el salto 6 → 9 es a propósito: es opcional).

| Nodo | Tipo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| `w10-1` | nivel | Paranoia | 3 | 3:52 | Mario's Madness, la más suave |
| `w10-2` | nivel | Golden Land | 4 | 2:20 | Mario's Madness |
| `castillo` | castillo | No Party | 4 | 2:33 | ratón: calcar palabras |
| `w10-3` | nivel | Bad Day | 5 | 3:22 | **secreto: llave escondida** |
| `w10-4` | nivel | Last Course | 6 | 2:56 | esquivar lenguas con ESPACIO |
| `w10-5` | nivel | Dictator | 6 | 2:47 | Bills: pulsar las dos notas (la café lo salva) |
| `castillo-final` | castillo | Demise | 9 | 3:37 | jefe del mundo y de Mario's Madness: la más densa |

### W11 · Sky Sanctuary (`world11`)

Nieve: Kinemorto (Snowdin) y Bonetravaganza (Sans) de castillo final, con Lore y Vocaloid medias.

| Nodo | Tipo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| `w11-1` | nivel | Beathoven (Natsuki Mix) | 5 | 1:49 | corta |
| `w11-2` | nivel | YARARARA | 5 | 2:34 | Teto |
| `w11-3` | nivel | Kinemorto | 5 | 3:13 | Snowdin (nieve) |
| `castillo` | castillo | You Are | 5 | 4:34 | Dustin' |
| `w11-4` | casa | Medicine | 6 | 2:00 | casa: Vocaloid corta |
| `w11-5` | nivel | Lore | 6 | 3:34 | Ourple |
| `castillo-final` | castillo | Bonetravaganza | 8 | 5:49 | Sans: castillo largo (5:49), cierre de la nieve |

### W12 · Circle of the Moon (`world12`)

Cielo de estrellas y luna: la luna (`w12-4`) es Lunadial; el resto sube de 6 a 9. Hay un escalón fuerte (7 → 9) al llegar a la luna.

| Nodo | Tipo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| `w12-1` | nivel | Gospel | 6 | 2:20 | demonio de Sarvente |
| `w12-2` | nivel | Monitoring Best Friend Remix | 6 | 3:03 | Vocaloid |
| `w12-3` | nivel | Tetoris | 7 | 2:23 | Vocaloid |
| `castillo` | castillo | Thermal Shock | 7 | 4:31 | castillo (4:31): Core |
| `w12-4` | luna | Lunadial | 9 | 2:43 | la luna de W12 (el nivel *es* la luna) |
| `w12-5` | nivel | Flowering Night | 9 | 3:35 | Touhou, cierra la luna |

### W13 · Valley of Despair (`world13`)

Secreto, valle de lava: Sonic.exe (You Can't Run, Fatality, Chaos), Cataclysm y Broken Reality de castillos largos (7:55 y 7:35) y, en la isla de Bowser, Crossed Out y Suffering Siblings V3 (la puerta al Lost World).

| Nodo | Tipo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| `w13-1` | nivel | You Can't Run | 7 | 2:41 | Sonic.exe: Phantom Note |
| `w13-2` | nivel | No Hero Remix | 7 | 2:08 | espadas: fallar una mata |
| `w13-3` | casa | Ievan Polkka | 7 | 2:29 | casa: Vocaloid corta |
| `w13-4` | nivel | Toxic Gossip Train | 7 | 2:52 | Vocaloid |
| `w13-5` | nivel | Fatality | 7 | 2:44 | ventanas con ratón |
| `castillo` | castillo | Cataclysm | 8 | 7:55 | castillo larguísimo (7:55), 5 fases |
| `w13-6` | nivel | Chaos | 8 | 2:44 | **secreto: 7 esmeraldas**; esquivar el láser |
| `w13-7` | nivel | Epiphany (Lyrics) | 8 | 3:10 | Doki Doki, sin las Markov mortales |
| `castillo-final` | castillo | Broken Reality | 8 | 7:35 | castillo larguísimo (7:35) |
| `castillo-isla` | castillo | Crossed Out | 8 | 5:44 | puerta de la isla de Bowser (5:44) |
| `castillo-bowser` | castillo | Suffering Siblings V3 | 9 | 8:14 | castillo de Bowser (8:14): el paso al Lost World |

### W2X · Belmont Pass (`world2x`)

Meseta de Belmont: punto de unión de tres rutas, así que cada brazo sigue la dificultad del mundo del que se llega (`x2-1`, `x2-2` desde W5; `x2-3`, `x2-4` desde W12; `x2-6` desde W13). La cueva a W14 (`x2-5`) es Trick or Trouble.

| Nodo | Tipo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| `x2-1` | nivel | Endless US | 5 | 4:19 | brazo de W5 |
| `x2-2` | nivel | Split Dance | 6 | 2:27 | brazo de W5 |
| `x2-3` | nivel | Monitoring | 6 | 3:01 | brazo de W12 |
| `x2-4` | nivel | Ultra Field | 7 | 3:12 | brazo de W12 |
| `x2-6` | nivel | Markov | 7 | 3:51 | brazo de W13 (Bad Ending) |
| `castillo` | castillo | Found You | 8 | 5:57 | castillo largo (5:57) |
| `x2-5` | nivel | Trick or Trouble | 8 | 8:39 | cueva a W14: larguísima (8:39); hoy se abre con cualquiera de los tres brazos (ver riesgos) |

### W14 · Abyss of Sorrow (`world14`)

Mundo final: todo 8-9, con las canciones más largas de castillos (Crossed Out Nightmare, Hakurei II) y Triple Trouble de último castillo.

| Nodo | Tipo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| `w14-1` | nivel | Laughing Fit | 8 | 1:57 | Vocaloid corta, densa |
| `w14-2` | nivel | Akage Reimagined | 8 | 2:18 | Teto asustada, vida en pulsos |
| `w14-3` | casa | Endless JP | 8 | 3:23 | casa: corta-media |
| `w14-4` | nivel | Overhead Erect | 8 | 3:11 | Whitty |
| `w14-5` | nivel | Suffering Siblings | 8 | 5:19 | Pibby |
| `castillo` | castillo | Crossed Out Nightmare | 8 | 5:44 | castillo largo (5:44): la versión pesadilla |
| `w14-6` | nivel | Ballistic | 9 | 2:33 | Whitty, muy densa |
| `w14-7` | nivel | Rabbit Hole | 9 | 2:42 | Vocaloid |
| `w14-8` | casa | Epiphany | 9 | 3:10 | markov que sacan al menú |
| `w14-9` | nivel | Termination | 9 | 5:16 | QT: sierras |
| `castillo-14` | castillo | Hakurei II | 9 | 8:01 | castillo 8:01: danmaku (y estrellas de vida) |
| `castillo-final` | castillo | Triple Trouble | 9 | 8:28 | último castillo (8:28): el jefe final |

### WL · Lost World REFLUX (`worldl`)

Lost World (secreto, lo más raro y difícil): los 10 del juego (OEEA, Rabbit Hole Metal, Night of Nights), Ghost Train y Mesmerizer.

| Nodo | Tipo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| `wl-1` | nivel | Ghost Train | 8 | 2:34 | vídeo que lo tapa todo: rareza |
| `wl-2` | nivel | Mesmerizer | 9 | 2:36 | Vocaloid densa |
| `wl-3` | nivel | OEEA | 10 | 1:47 | la rareza por excelencia: el gato (1:47, 8,7 notas/s) |
| `wl-4` | nivel | Rabbit Hole Metal | 10 | 2:42 | la más densa de Vocaloid |
| `castillo` | castillo | Night of Nights | 10 | 3:23 | Touhou, la más difícil: castillo del Lost World |

### W3X · Rondo of Return (`world3x`)

La vuelta a casa: cuatro Vocaloid normales y largas, como paseo de despedida tras el Lost World (D3 a propósito).

| Nodo | Tipo | Canción | Dif. | Dur. | Por qué |
|---|---|---|---|---|---|
| `x3-1` | nivel | Konton Boogie | 3 | 2:35 | Vocaloid |
| `x3-2` | setas | So Sorry | 3 | 3:18 | Vocaloid |
| `castillo` | castillo | Static | 3 | 4:04 | castillo largo (4:04) y tranquilo |
| `x3-3` | nivel | Bad Apple | 3 | 3:39 | Touhou: despedida |

## Atajos del grafo que rompen el orden (para decidir tú)

La dificultad sigue el número del mundo, pero el grafo (que se queda como está) deja saltarse partes:

| Atajo | Qué pasa | Qué propongo |
|---|---|---|
| **W5 → W2X → W14** | `x2-5` (la cueva a W14) la abre cualquiera de sus tres brazos (`x2-2`, `x2-4`, `castillo`): se llega a W14 (8,5) con solo W1-W5 hechos (dificultad media 3,8) | Que `x2-5` pida **los tres** (`needLevels` o `unlockedBy` en cadena). Con esto, W14 llega de verdad después de W12 y W13 |
| W1X `x1-3` → hueco → **W13** | W13 (7,6) se puede pisar justo tras W3 (profundidad 4) | Dejarlo (es secreto y opcional) o pedir `needLevels` en el hueco |
| **W9 → isla de Bowser** (W13) | `castillo-isla` (8) y `castillo-bowser` (9) quedan a profundidad 4 | Igual: opcional; o que `castillo-isla` pida una llave |
| **W7 → W10** (tubería) | Demise (9) a profundidad 3 | Lo mismo: es opcional y el jefe de su mundo |
| **W1 → W6 → W7** | Los bosques están a un paso de W1; W6 (3,8) y W7 (4,4) siguen a W3 (1,9) y W1X (2,5) con salto de ~2 | Aceptable; los primeros nodos de W6 son 3 |

## Las 3 canciones que sobran (140 canciones, 137 nodos)

Una canción que no está en ningún nodo no se desbloquea nunca en Freeplay, así que hay que decidir cuáles. **Recomendado: no llevan nodo y se
desbloquean en Freeplay al superar su gemela** (campo opcional `"unlocksWith"` en `freeplay.json`; hay que programarlo en el Freeplay). Son las tres de
**chart idéntico al de su gemela** (mismas notas, solo cambia la voz o la mezcla), así que no pierdes un reto distinto:

| Canción | Se desbloquea con | Por qué |
|---|---|---|
| Glitcher 2026 Ver. | Glitcher | 373 notas, mismo chart (otro arreglo y fondo) |
| Kyu-kurarin Sekai | Kyu-kurarin | 645 notas, mismo chart (otro cantante) |
| Bake no Hana Sekai | Bake no Hana | 317 notas, mismo chart (otro cantante) |

Bad Apple Sekai también es idéntica a Bad Apple: es la cuarta candidata y se queda en el mapa (`w7-2`), por si prefieres cambiarla.
Alternativas: **(B)** tres nodos nuevos (un «bonus» por mundo, tuberías sin mundo); **(C)** venderlas en la tienda de Gaster (hace falta un tipo de
objeto «canción»); **(D)** un nodo con dos canciones seguidas (el juego hoy solo guarda una por nodo).

## Cartas (balance de los 8 interruptores)

Cada interruptor, dónde cae en esta propuesta (la canción por la que se llega) y mi lectura. Efectos de `specs/cards.md`.

| Carta | Interruptor (tras...) | Efecto actual | Lectura |
|---|---|---|---|
| Amarilla (8) | W1, tras `w1-1` (Your Reality, 1) | Susurro de Gaster en los secretos | Solo vale en **Bad Day** (W10) y **Chaos** (W13): casi sin efecto. Es la carta «tutorial»; vale tal cual |
| Verde (9) | W2, tras `w2-5` (Vivacious, 2) | +5 % de vida ganada | **Demasiado pequeña**: en canciones de 1-4 no se nota y en las de 8-10 son décimas de barra. Propongo **+10 %** |
| Roja (10) | W4, tras `w4-8` (Zavodila, 3) | −5 % de vida perdida | Igual: **−10 %**. (Con las dos verde y roja a 10 %, pasan a ser la pareja «de resistencia» con 2 ranuras) |
| Azul (J) | W5, tras `w5-4` (Override Sekai, 4) | Veneno inofensivo y el rival no quita vida | Bien situada: llega antes de Bad Day (W10) y de todas las que drenan (Silly Billy W6, Rempalago W8, Last Course W10, Pibby W13-14, Termination). Se queda |
| Naranja (Q) | W8, tras `w8-1` (Looping the Rooms, 3) | +20 % de EXP | **Sin función**: la tienda solo vende 3000 EXP. Ver "EXP": o se añaden objetos caros o se cambia el efecto |
| Morada (K) | W9, tras `w9-2` (I'm Talking to You, 4) | Las flechas de arriba no se mueven | **La más fuerte**: anula Kinemorto (W11), Broken Reality (W13), Endless JP y Termination (W14), OEEA y Ghost Train (WL) justo cuando empiezan a aparecer. Quita ~0,5-0,8 de dificultad a esas. Se queda, pero **no ponerla antes de W9** |
| Café (A) | W10, tras `w10-4` (Last Course, 6) | Salva el primer golpe mortal de la canción | Excelente colocación: llega antes de Dictator (`w10-5`), y de Chaos, No Hero, Crossed Out, Triple Trouble y Termination. Se queda; con dos ranuras es la mejor |
| Negra (JOKER) | Lost World, tras su castillo (Night of Nights, 10) | Se pueden pulsar las flechas negras | **Llega al final del juego**: si algún día se ponen flechas negras en canciones de W1-W14 la carta no la tendrá nadie. Solo pueden llevarlas canciones del Lost World o **W3X** (después del castillo); si no, mover el interruptor negro antes |

Sugerencias concretas, por prioridad: **(1)** verde +10 % y roja −10 %; **(2)** que `x2-5` pida los tres brazos; **(3)** dar uso a la naranja: o la tienda vende objetos caros (ver "EXP") o se cambia el efecto; **(4)** flechas negras solo en W3X y
en el Lost World, o mover el interruptor negro antes.

## EXP

Decisión tuya: **EXP de una canción = su duración en segundos** (la primera vez; el 20 % al repetir; la carta naranja suma otro 20 %).
Con esta propuesta el total por primera vez son **28.555 EXP**; por mundo, la columna de la tabla de arriba (W14 3.122, W13 2.896, W1 2.180...).

La tienda de Gaster vende **una sola cosa, la segunda ranura de cartas, por 3000 EXP**. Con las duraciones, la tienda de W3 (se abre en `w3-4`) se
visita con unos **4.200 EXP** en la mano (W1 + W2 + los cuatro primeros nodos de W3) y la ranura está pagada **antes de pisarla**. En una partida entera
sobran ~25.000 EXP sin nada que comprar, y la carta naranja no sirve para nada.

La economía no funciona sin cambiarla. Propuesta:

| Objeto | Precio | Dónde |
|---|---|---|
| Segunda ranura de cartas | **5000** (hoy 3000) | Las cuatro tiendas; se paga al acabar W3 (5.380 EXP) o en la de W6 (~11.000) |
| **Tercera** ranura de cartas | **12000** | tienda de W8 (llegas con ~13.600 EXP) |
| Algo cosmético o de utilidad (pista de Gaster, ficha de EXP...) | 1000-3000 | tiendas repartidas |

Con precios así, la naranja (+20 %) pasa a ser útil de verdad (+5.700 EXP en una partida completa).

## Cosas raras que he visto

- Los charts de Crossed Out, su Nightmare y Choma se llaman `<canción>.json` (sin `-hard`); el script los lee igual.
- La carpeta `data/gorefield/` no es una canción (solo `gameover.json` e `icons.json`).
- `data/atrocity/` y `data/atrocity-showdown/` siguen en el repositorio con las de hoy (viejas); el script mide la nueva desde el mod. La tabla de
  medidas de `CANCIONES.md` (543 notas, 95 BPM) es la vieja.
- Mods sin grupo en tu lista que van a **Extras**: *YARARARA* (mod «Teto (YARARARA)») y *World of Chaos* (ClubP Literature). Y la canción de código **TEST** va a
  Extras con dificultad 2 (no está en ningún nodo).
- La dificultad sale del chart y de una tabla de mecánicas escrita a mano: las que quizá quieras corregir tú son Terminated (3; en `CANCIONES.md`
  es Normal) y Mondaylovania (4; allí es Difícil, por el tramo en botplay forzado). Se cambian en `MECANICAS` o con un ajuste en el script.
