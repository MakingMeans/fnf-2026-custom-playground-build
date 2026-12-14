# Canciones hechas a mano

Última revisión: 14/12/2026

Las 19 canciones que ya están portadas, si tienen algún secreto programado y en qué mundo y nodo están puestas.

**Ahora mismo ninguna está asignada a ningún nodo.** Todos los niveles del mapa usan las canciones de prueba
(`tutorial1` a `tutorial5`, de 3 segundos). Las 19 se juegan desde Freeplay, abiertas desde el principio.

## Lista

| Canción | Nombre en los archivos | Viene de | Secreto programado | Mundo y nodo |
|---|---|---|---|---|
| YARARARA | `yararara` | Teto (YARARARA) | No | Ninguno |
| Bad Day | `bad-day` | Mario's Madness V2 | **Sí: llave escondida** | Ninguno |
| Chaos | `chaos` | Sonic.EXE | **Sí: 7 esmeraldas** | Ninguno |
| Last Course | `last-course` | Mario's Madness V2 | No | Ninguno |
| Endless US | `endless-us` | Sonic.EXE | No | Ninguno |
| World of Chaos | `world-of-chaos` | ClubP Literature | No | Ninguno |
| Endless JP | `endless-jp` | Sonic.EXE | No | Ninguno |
| Found You | `found-you` | Sonic.EXE | No | Ninguno |
| Prey | `prey` | Sonic.EXE | No | Ninguno |
| Golden Land | `golden-land` | Mario's Madness V2 | No | Ninguno |
| No Party | `no-party` | Mario's Madness V2 | No | Ninguno |
| Hakurei II | `hakurei-ii` | Hakurei | No | Ninguno |
| Ultra Field | `ultra-field` | Gorefield | No | Ninguno |
| Mondaylovania | `mondaylovania` | Gorefield | No | Ninguno |
| Cataclysm | `cataclysm` | Gorefield | No | Ninguno |
| Thermal Shock | `thermal-shock` | Friday Night Dustin' | No | Ninguno |
| Cornered | `cornered` | Friday Night Dustin' | No | Ninguno |
| Perseverance | `perseverance` | Friday Night Dustin' | No | Ninguno |
| Broken Reality | `broken-reality` | Friday Night Dustin' | No | Ninguno |

## Los dos secretos

### Chaos: las 7 esmeraldas

- **Cómo se consigue:** durante la canción salen 7 notas de esmeralda opcionales. Hay que acertar las 7.
- **Qué pasa:** BF se vuelve Super y el nivel cuenta como superado por su **salida secreta**, que puede abrir un camino
  distinto del normal.
- **Al ponerla en un nodo:** en el editor, pestaña *Nodo*, la salida secreta va en modo `cancion` y se elige qué nodo
  abre. Sin eso, reunir las esmeraldas no abre nada en el mapa.
- **Antes:** estaba en W1 y su secreto abría el camino a Endless y al bosque (hoy W6).

### Bad Day: la llave escondida

- **Cómo se consigue:** cuando el Mario pixel rompe la barra de vida, salta una llave dorada que cae al pie del jarrón de
  la cómoda. Hay que hacerle clic y terminar la canción. Solo sale mientras no se tenga.
- **Qué pasa:** se gana la llave `world1_key`, que se guarda en la partida aunque se juegue desde Freeplay.
- **Al ponerla en un nodo:** la llave abre cualquier nodo que tenga `world1_key` en su campo *Llave*, en el mundo que sea.
  Hoy no la pide ninguno.
- **Antes:** estaba en W1 y la llave abría el palacio amarillo, que ahora se abre al superar el primer nivel.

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
