# Registro de canciones

Última revisión: 16/12/2026

Todas las canciones del juego (sin contar los tutoriales ni la canción "Test" del código): en qué estado están, cuánto duran, lo
difíciles que son, qué mecánicas tienen y en qué mundo y nodo del mapa van. Hoy son **35**, y todas se juegan desde Freeplay,
abiertas desde el principio.

## Estados

| Estado | Qué quiere decir | Cuántas |
|---|---|---|
| **Anotada, sin programar** | El usuario la quiere, pero aún no está en el código | 0 |
| **Programada, sin revisar** | Está en el juego y probada con el bot, pero el usuario aún no la ha revisado | 1 |
| **Revisada, falta jugarla más** | El usuario la revisó y le dio el visto bueno, pero tiene que volver a jugarla | 18 |
| **Completamente lista** | Revisada y jugada: no hay que tocarla | 16 |

Una canción nueva entra como *programada, sin revisar*. Solo el usuario la pasa de un estado a otro.

## Mundo y nodo

**Ahora mismo ninguna está en ningún mundo.** Las que estaban en W1 ya no cuentan: el usuario va a reorganizar todo el mapa.
Todos los niveles usan las canciones de prueba (`tutorial1` a `tutorial5`, de 3 segundos). La semana `world1` de Freeplay
(YARARARA, Last Course, Bad Day, Chaos, Endless US y World of Chaos) es solo un grupo de Freeplay con un nombre viejo: no las
pone en el mapa.

## Programadas, sin revisar

Fatality no salía en su revisión del 16/12/2026.

| Canción | Archivos | Mod | Duración | Dificultad | Mecánicas | Mundo y nodo |
|---|---|---|---|---|---|---|
| Fatality | `fatality` | Vs Sonic.exe | 2:43 · corta | Muy difícil | Ventanas de error que se cierran con el ratón (15 abiertas = muerte); la ventana del juego se mueve por la pantalla | Ninguno |

## Revisadas, falta jugarlas más (arreglos del 16/12/2026)

Las que tenían algo que cambiar en su revisión (`plan/review.txt`): ya están arregladas y falta que las juegue. Prey entra por las
cartas, que ahora funcionan con sus anillos. Qué se cambió en cada una: `docs/history/CHANGELOG.md` (16/12/2026).

| Canción | Archivos | Mod | Duración | Dificultad | Mecánicas | Mundo y nodo |
|---|---|---|---|---|---|---|
| Endless JP | `endless-jp` | Vs Sonic.exe | 3:23 · media | Muy difícil | Flechas que cambian de sentido y barren la pantalla | Ninguno |
| Found You | `found-you` | Vs Sonic.exe | 5:57 · larga | Difícil | Ninguna (también se tocan las notas de Amy) | Ninguno |
| Prey | `prey` | Vs Sonic.exe | 4:53 · media | Normal | Saltar con ESPACIO; los anillos son la vida y hay peligros en la pista | Ninguno |
| You Can't Run | `you-cant-run` | Vs Sonic.exe | 2:41 · corta | Muy difícil | Phantom Note (no tocarla: quita 0,3 de golpe y vida 10 s); parte pixel | Ninguno |
| Dictator | `dictator` | Mario's Madness V2 | 2:47 · corta | Muy difícil | Balas Bill: pulsar las dos notas (si se escapa una, muerte; la carta café salva una vez) | Ninguno |
| Demise | `demise` | Mario's Madness V2 | 3:37 · media | Extrema | Ninguna (la más densa: 5,7 notas/s de media); vídeo de entrada saltable | Ninguno |
| Ultra Field | `ultra-field` | Gorefield | 3:12 · media | Muy difícil | Notas Blue (no tocarlas) y Orange (tocarlas), con el doble de daño | Ninguno |
| Cataclysm | `cataclysm` | Gorefield | 7:54 · muy larga | Difícil | Ninguna (cinco fases) | Ninguno |
| Hakurei II | `hakurei-ii` | Hakurei | 8:01 · muy larga | Extrema | 7 estrellas de vida (cada fallo quita una, con 2 s de invulnerabilidad después), notas danmaku (no tocarlas) y de poder, bomba con ESPACIO | Ninguno |
| Perseverance | `perseverance` | Friday Night Dustin' | 4:08 · media | Normal | Fallos ×2; esquivar el Gaster Blaster con ESPACIO; parte pixel | Ninguno |
| Broken Reality | `broken-reality` | Friday Night Dustin' | 7:35 · muy larga | Extrema | Fallos ×2; ataques con ESPACIO que curan; el rival quita vida; flechas que cambian de sentido (49 veces) | Ninguno |
| Cornered | `cornered` | Friday Night Dustin' | 5:07 · larga | Normal | Fallos ×2; notas de Undyne que llegan girando; en la fase final, un hueso baja la vida hasta el 55 % | Ninguno |
| Terminated | `terminated` | Vs Ourple Guy | 4:16 · media | Normal | Las flechas cambian de lado mientras canta GF (no con la carta morada); game over falso de adorno | Ninguno |
| Bite | `bite` | Vs Ourple Guy | 4:25 · media | Normal | Puertas y luces con el ratón, de adorno; la intro se salta con ESPACIO | Ninguno |
| Paracetamol | `paracetamol` | Bikini Horrors | 4:55 · media | Fácil | Ninguna (la cámara tiembla al final) | Ninguno |
| Rempalago | `rempalago` | Bikini Horrors | 5:05 · larga | Difícil | 6 teclas desde la mitad (S D F J K L); al final el rival quita vida al cantar | Ninguno (más adelante, jefe de W8: aún no ponerla) |
| Trick or Trouble | `trick-or-trouble` | Bikini Horrors | 8:38 · muy larga | Extrema | Semáforo: esquivar con ESPACIO al ponerse verde (−1,4; aviso la primera vez); notas trampa Ghost y Horror (no tocarlas; aviso la primera vez) | Ninguno |
| SteamUnlocked | `steamunlocked` | Bikini Horrors | 6:08 · larga | Normal | Batalla: mover a Isaac con las flechas y esquivar filas y columnas (−0,5 por golpe); 5 corazones de vida | Ninguno |

## Anotadas, sin programar

Ninguna por ahora.

## Completamente listas

Las que marcó "listo" o "todo bien" sin pedir nada en su revisión del 16/12/2026.

| Canción | Archivos | Mod | Duración | Dificultad | Mecánicas | Mundo y nodo |
|---|---|---|---|---|---|---|
| YARARARA | `yararara` | Teto (YARARARA) | 2:33 · corta | Difícil | Ninguna | Ninguno |
| Last Course | `last-course` | Mario's Madness V2 | 2:56 · corta | Difícil | Esquivar las lenguas con ESPACIO (−1,2); el rival quita vida al cantar | Ninguno |
| Bad Day | `bad-day` | Mario's Madness V2 | 3:22 · media | Difícil | Notas de veneno (no tocarlas), caparazones, flechas hundidas. **Secreto: llave escondida** | Ninguno |
| Chaos | `chaos` | Vs Sonic.exe | 2:43 · corta | Muy difícil | Esquivar el láser con ESPACIO (si pilla, muerte). **Secreto: 7 esmeraldas** | Ninguno |
| Endless US | `endless-us` | Vs Sonic.exe | 4:19 · media | Normal | Ninguna (giros suaves de las flechas) | Ninguno |
| World of Chaos | `world-of-chaos` | ClubP Literature | 4:14 · media | Fácil | Ninguna | Ninguno |
| Golden Land | `golden-land` | Mario's Madness V2 | 2:20 · corta | Normal | Ninguna (la barra de tiempo engaña) | Ninguno |
| No Party | `no-party` | Mario's Madness V2 | 2:32 · corta | Difícil | Calcar palabras con el ratón (quita vida según la nota) | Ninguno |
| Mondaylovania | `mondaylovania` | Gorefield | 3:07 · media | Difícil | Notas Blue y Orange; un tramo en botplay forzado | Ninguno |
| Thermal Shock | `thermal-shock` | Friday Night Dustin' | 4:30 · media | Difícil | Fallos ×2 y aciertos que curan menos | Ninguno |
| Lore | `lore` | Vs Ourple Guy | 3:33 · media | Difícil | Ninguna | Ninguno |
| Midnight | `midnight` | Vs Ourple Guy | 3:20 · media | Difícil | Ninguna (ráfagas muy densas) | Ninguno |
| Dismantle | `dismantle` | Vs Ourple Guy | 3:17 · media | Normal | Ninguna (vídeo de entrada de 32 s) | Ninguno |
| Powerscaling | `powerscaling` | Bikini Horrors | 3:41 · media | Difícil | Ninguna | Ninguno |
| Fight or Flight | `fight-or-flight` | Vs Sonic.exe | 3:38 · media | Normal | Barra de miedo: sube con las notas del rival y los fallos, y mientras hay miedo se pierde vida | Ninguno |
| Cat Patella | `cat-patella` | Gorefield | 2:28 · corta | Fácil | Ninguna (cambia de escenario a mitad) | Ninguno |

## Cómo se miden la duración y la dificultad

Salen de los archivos de cada canción, no de jugarlas a mano: si al jugarla te parece otra, se corrige aquí.

**Duración**, la del audio. *Corta*: menos de 3 minutos. *Media*: de 3 a 5. *Larga*: de 5 a 7. *Muy larga*: 7 o más.

**Dificultad**, del chart de la canción:
1. Primero, las notas del jugador por segundo de media: menos de 3 es Fácil; de 3 a 3,9, Normal; de 4 a 4,9, Difícil; 5 o más,
   Muy difícil.
2. Después sube un nivel por cada una de estas: una ráfaga de 11,5 notas/s o más (en 5 s), una mecánica que quita vida o mata,
   flechas o ventana que se mueven mucho, y durar 7 minutos o más. El tope es *Extrema*.

| Canción | Notas del jugador | Notas/s de media | Ráfaga máxima (notas/s) | BPM |
|---|---|---|---|---|
| YARARARA | 523 | 4,2 | 7,0 | 125 |
| Last Course | 562 | 3,7 | 8,2 | 150 |
| Bad Day | 678 | 3,9 | 8,8 | 140 |
| Golden Land | 390 | 3,3 | 9,0 | 148 |
| No Party | 402 | 3,0 | 6,8 | 125 |
| Dictator | 543 | 4,1 | 7,0 | 115 |
| Demise | 1.094 | 5,7 | 12,6 | 190 |
| Chaos | 654 | 4,3 | 8,8 | 190 |
| Endless US | 854 | 3,6 | 10,6 | 162 |
| Endless JP | 784 | 4,3 | 11,0 | 150 |
| Found You | 1.485 | 4,6 | 10,8 | 180 |
| Prey | 696 | 2,7 | 7,8 | 176 |
| You Can't Run | 658 | 4,9 | 11,4 | 140 |
| Fight or Flight | 605 | 2,9 | 7,8 | 123 |
| Fatality | 582 | 3,8 | 7,6 | 240 |
| World of Chaos | 599 | 2,4 | 7,4 | 100 |
| Hakurei II | 1.876 | 4,3 | 11,8 | 140 |
| Ultra Field | 537 | 3,8 | 11,6 | 145 |
| Mondaylovania | 439 | 3,2 | 9,8 | 124 |
| Cataclysm | 1.746 | 3,9 | 10,8 | 150 |
| Cat Patella | 340 | 2,8 | 6,4 | 120 |
| Thermal Shock | 753 | 3,4 | 10,8 | 140 |
| Cornered | 643 | 2,2 | 8,6 | 120 |
| Perseverance | 517 | 2,7 | 9,0 | 120 |
| Broken Reality | 1.283 | 3,2 | 10,8 | 120 |
| Lore | 832 | 4,2 | 9,0 | 110 |
| Midnight | 652 | 3,6 | 14,0 | 110 |
| Dismantle | 510 | 3,8 | 6,8 | 120 |
| Terminated | 667 | 3,0 | 7,4 | 170 |
| Bite | 859 | 3,6 | 8,4 | 210 |
| Powerscaling | 853 | 4,3 | 9,4 | 185 |
| Paracetamol | 791 | 2,8 | 7,8 | 146 |
| Rempalago | 932 | 3,4 | 8,2 | 185 |
| Trick or Trouble | 1.922 | 4,2 | 9,6 | 148 |
| SteamUnlocked | 802 | 2,3 | 8,0 | 145 |

Resumen: 3 fáciles (World of Chaos, Paracetamol, Cat Patella), 10 normales, 12 difíciles, 6 muy difíciles (Chaos, Endless JP,
Ultra Field, You Can't Run, Fatality y Dictator) y 4 extremas (Hakurei II, Broken Reality, Trick or Trouble y Demise).

## Los dos secretos

### Chaos: las 7 esmeraldas

- **Cómo se consigue:** durante la canción salen 7 notas de esmeralda opcionales. Hay que acertar las 7.
- **Qué pasa:** BF se vuelve Super y el nivel cuenta como superado por su **salida secreta**, que puede abrir un camino
  distinto del normal.
- **Al ponerla en un nodo:** en el editor, pestaña *Nodo*, la salida secreta va en modo `cancion` y se elige qué nodo
  abre. Sin eso, reunir las esmeraldas no abre nada en el mapa.

### Bad Day: la llave escondida

- **Cómo se consigue:** cuando el Mario pixel rompe la barra de vida, salta una llave dorada que cae al pie del jarrón de
  la cómoda. Hay que hacerle clic y terminar la canción. Solo sale mientras no se tenga.
- **Qué pasa:** se gana la llave `world1_key`, que se guarda en la partida aunque se juegue desde Freeplay.
- **Al ponerla en un nodo:** la llave abre cualquier nodo que tenga `world1_key` en su campo *Llave*, en el mundo que sea.
  Hoy no la pide ninguno.

### El aviso de la carta amarilla

Con la carta amarilla puesta, suena el susurro de Gaster al llegar el momento del secreto, solo si aún no se ha sacado. En Bad Day (la
llave) y Chaos (cada esmeralda) ya está. Para otra canción, el momento se apunta en `assets/shared/data/overworld_songs.json`:
`"secrets": [{"time": 62400, "key": "world1_key"}]` (`time` en milisegundos; `key` solo si el secreto es una llave).

## EXP de cada canción

La primera vez que se supera en el mapa da su EXP; al repetirla, el 20 %. Se pone en el mismo archivo: `"songs": {"chaos": {"xp": 1200}}`.
**Hoy ninguna la tiene puesta: todas dan 500.**

## Salidas secretas que no dependen de la canción

Cualquier nivel puede tener una salida secreta por **pocos fallos** o por **precisión mínima**. Se elige en el editor
(pestaña *Nodo*) y vale para todas las canciones, sin programar nada.

## Cómo asignar una canción a un nodo

1. Abre el mundo en el editor (por ejemplo, `tests\edit-world1.bat`) y elige el nodo.
2. En la pestaña *Nodo*, pon el nombre de los archivos en *Canción* y la semana en *Semana* (están en
   [specs/songs.md](specs/songs.md)).
3. Guarda con CTRL+S y apunta aquí el mundo y el nodo.

Una canción puesta en un nodo deja de salir en Freeplay hasta que ese nivel se abra en el mapa.

Detalle de cada canción: [SONG_PORTS.md](SONG_PORTS.md). Créditos: [CREDITS.md](CREDITS.md).
