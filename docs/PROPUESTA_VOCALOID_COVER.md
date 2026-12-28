# Propuesta: canciones del mod Vocaloid Cover (2.2.5)

**Decidido (27/12/2026):** de este mod solo entran los iconos de Miku y Teto de «Happy Ending» (lista de niveles) y la canción Happy Ending, ya portada y, desde esa misma noche, en el nodo 3 del Star Road (organización de él). Las canciones que se proponen abajo para sus nodos, descartadas.

Revisado el 27/12/2026. Carpeta `vocaloid-cover` de los mods de origen (solo lectura: no se ha tocado nada dentro ni se ha ejecutado nada suyo).
No se ha portado ninguna canción.

## Seguridad: no se ha encontrado nada

Con las comprobaciones de abajo no sale nada. **No equivale a «100 % limpio»**: son análisis sin ejecutar el mod, y el `.exe` no va firmado.
Para portar canciones no hace falta abrirlo.

- **Windows Defender**, solo esa carpeta y sin remediar: 0 amenazas. Motor 1.1.26110.10, firmas 1.467.203.0 del 27/12/2026.
  Ver las exclusiones pide permisos de administrador, así que no se han podido comprobar; en el registro de Defender (desde el 30/10) no hay ningún cambio de exclusiones.
- **Ejecutables y librerías** (no hay `.bat`, `.cmd`, `.ps1`, `.vbs`, `.js`, `.scr`, `.msi` ni `.lnk`):

| Archivo | Qué es | Firma | Comparación |
|---|---|---|---|
| `VocaloidCover.exe` (29 MB, compilado el 26/12/2026) | El juego: Psych Engine recompilado por los autores | **Sin firmar** | Único: no hay otro igual |
| `lime.ndll` | Motor habitual de Psych | Sin firmar | Idéntico al del pack de Teto y al de Vs OEEA Cat |
| `libvlc.dll`, `libvlccore.dll` | Reproductor de vídeo (hxvlc) | VideoLAN, válida | Idénticos a los de otros 6 mods |
| `plugins/` (355 DLL y 2 `.jar`) | Complementos de VLC | Las 355 DLL, válidas | Todos idénticos a los de otros mods |

SHA-256:

```
131a70af716896460944ba7bd24429e02374f61140e1d0e3bdf5b7e5c1936aa4  VocaloidCover.exe
2c1d1c6cc6fea441623d1cdc663656f171fa66d92809a157915c2ada06a121cf  lime.ndll
095d164633af53ac015dcd76540e8523744f57d506db111f19b3fdd9d6180833  libvlc.dll
2ddb85b36650f85b5a09724c5b17428b1b1b76bd3e3dd85b643933659d5e333d  libvlccore.dll
```

- **Dentro del `.exe`**: solo 4 direcciones (licencia de fuentes OFL, web de una fuente, comprobación de versión de Psych en GitHub y bilibili en los créditos).
  Sin webhooks ni rutas raras. Frente a tu build y a otros dos Psych, lo único de más son funciones para manejar la ventana.
- **Scripts** (`.lua`, `.hx`, textos y JSON): ninguna llamada a `os.execute`, `io.popen`, `os.remove`, `Sys.command`, `Process`, `Http` ni `openURL`.
  Lo único que escribe en disco es `sticker_transition.hx` (mod Tyrannosaurus-Warrior, que se aplica a todo): un registro `sticker_debug.log` dentro del mod.
- Sin dobles extensiones, sin ejecutables disfrazados de imagen o audio, sin scripts ofuscados. Los dos comprimidos (plantilla de Psych y arte viejo) solo se han listado.
- El `.exe` lleva la marca de descargado de internet: salió de `VocaloidCover2.2.5.zip`.

## Qué es

Es **una versión más nueva del pack de Teto** (`qsych-teto-pack`): 13 canciones tienen exactamente el mismo audio (y las dos pistas de vídeo «miku» y «teto»).
Trae cinco que el pack no tenía (Character T, Dummy Romance, Happy Ending, Playback e I'm Talking to You) y un chart sobre el tema del menú
(`girlfriends-song-hq`, 2:00, no es una canción de nivel). Le falta Usotsuki Macaron.

## Repetidas y casi repetidas

Comprobado por título y comparando los instrumentales con los 172 del juego: solo estas cuatro coinciden.

| En el mod | Ya en el juego | Nodo | Diferencia del chart del mod |
|---|---|---|---|
| BF-31world | Teto the 31st | `w4-2` | Otro chart, con normal, hard y **Expert** (609 notas, 8/10) |
| Execution Clap | Execution Clap | `w4-3` | Otro chart, 5 vídeos |
| I'm Talking to You | I'm Talking to You | `w7-3` | Otro chart (357 notas frente a 466) |
| YARARARA | YARARARA | `w13-1` | Ninguna apreciable: audio idéntico y las mismas 523 notas |

## No repetidas (14)

Todas a 4 teclas. La **dificultad** (1-10) sale de la fórmula de `tools/song_difficulty.py` sin sumar mecánicas y sin contar las notas
automáticas invisibles; es orientativa y la decides tú. **Img.** = todas las imágenes de su carpeta descomprimidas: un tope orientativo, no la
memoria medida en juego.

| Canción | Canta · autor | Dur. | BPM | Difs. | Vel. | Notas BF | Dif. | Mecánicas | Vídeo | Img. |
|---|---|---|---|---|---|---|---|---|---|---|
| Hate Hate Hate | Miku · sin identificar | 2:38 | 130 | hard, Expert | 3,2 | 578 / 816 | **6 / 9** | Ninguna | Solo un bucle pequeño; concierto | 736 MB |
| This is Fiction | Teto · ¿Chenomio? (logo del vídeo) | 2:37 | 162 | hard | 3,1 | 499 | **5** | Vida al 1 % unos 3 s (hacia 2:00); las flechas se apagan y se mueven | Sí (148 s) | 278 MB |
| Character T | Teto y Teto SV · Atena | 2:59 | 168 | hard | 3,2 | 538 | 4 | El rival oculta sus flechas | Sí (37 s) | **1.426 MB** |
| TETO VS JEFF («IDOL») | Teto · concepto de SaGa | 1:55 | 160 | hard | 3,5 | 366 | 4 | Flechas que se mueven; susto de Jeff the Killer | Sí (corto) | 150 MB |
| Don't Let Me Down | GUMI · sin identificar | 2:00 | 145 | hard | 3,2 | 377 | 3 | Las flechas se apagan a ratos | Sí (123 s) | 447 MB |
| Dummy Romance | Miku · DECO*27 | 2:36 | 155 | hard | 3,2 | 459 | 3 | Flechas que se mueven y se apagan | Sí (21 s) | **1.479 MB** |
| Happy Ending | Miku y Teto · tema del primer aniversario del mod | 2:09 | 150 | hard | 3,1 | 335 | 3 | Dúos | Sí (créditos, 201 s) | 191 MB |
| Ochame Kinou | Teto · ゴジマジP | 4:10 | 150 | hard | 3,2 | 790 | 3 | Flechas que se apagan | No | 37 MB |
| Q&A | Teto · sin identificar | 3:58 | 158 | hard | 3,2 | 578 | 3 | Flechas que se apagan; ráfagas de 10,6 notas/s | Sí (cortos) | 674 MB |
| Unknown Mother Goose | Miku · wowaka | 4:32 | 222 | hard | 3,3 | 676 | 2 (muchas largas) | Las flechas del rival se mueven | Sí (17 y 26 s) | 367 MB |
| cocktail | Miku · sin identificar | 2:11 | 140 | hard | 3,2 | 231 | 2 | Las flechas se apagan a ratos; filtros de imagen rota | Sí (11 s) | 559 MB |
| Brain Rot | Teto · Tokyo Manaka | 2:01 | 135 | hard | 3,2 | 173 | 1 | Ninguna | Sí (cortos) | 446 MB |
| Playback | Miku y 雨衣 · うちのボカロは様子がおかしい | 2:22 | 164 | hard | 3,2 | 346 | 1 | Ninguna | Sí (3) | 224 MB |
| Signaling | Miku y Teto · sin identificar | 2:56 | 150 | hard | 3,2 | 360 | 1 | Cambia la velocidad | Sí (5) | 1.219 MB |

**Quién hizo cada chart:** el mod no lo dice. Solo da el equipo entero (dirección Cwy; programación Baka y EmberScar; arreglos StrandedCARP,
Lys_Chestnut y Qi-Mao-Qi; dibujo woofwolf, Molly, tianyin y BELE JAMBO, entre otros). Character T cierra con «FNF COVER: director CWY,
código EmberScar, voz StrandedCARP».

## Los nodos que faltan

- Solo quedan sin canción los del **Star Road**: `ws-1` a `ws-3` los están llenando Yourself, Fate y Gotta Go; faltan **`ws-4`** (abajo) y **`ws-5`** (izquierda).
  Los `palacio` con tutorial de otros mundos son los de los interruptores, a propósito.
- **`ws-4` y `ws-5` son nodos rojos** (`mid_red`, como todo el anillo) y cada uno abre una estrella.
- Tu regla del 21/12: **Vocaloid no va en nodos rojos ni en castillos**. Todo lo de este mod es Vocaloid o UTAU, así que **con la regla no puede
  entrar ninguna**. Haría falta una excepción, como la de Retry Now (27/12). Si la regla se mantiene, hay que buscar las dos en otro mod.

## Propuesta (si haces la excepción)

| Nodo | Canción | Por qué |
|---|---|---|
| `ws-4` | **Hate Hate Hate** | La única difícil de verdad (Expert 9, hard 6), y su concierto ya está portado (mismas imágenes que Fantasy Girl 01) |
| `ws-5` | **This is Fiction** | La más vistosa: vídeo casi entero, flechas que se mueven, susto de vida al 1 % y pesa poco |

Suplentes, por orden:

1. **Character T**: colorida y con dúo de Teto (4/10), pero pesa 1,4 GB en imágenes y habría que reducirlas.
2. **Unknown Mother Goose**: un clásico de wowaka a 222 BPM y 4:32; la fórmula le da poco (2) porque son muchas notas largas.
3. **TETO VS JEFF**: 4/10, ligera y corta, con susto.

## Sin comprobar

- Ninguna se ha jugado ni escuchado: dificultad, mecánicas y vistosidad salen de los charts, los scripts y fotogramas de los vídeos.
- Los autores marcados «sin identificar» no salen en el mod. `docs/MODS_ORIGEN.md` todavía no recoge esta carpeta.

Fuentes de los autores que no vienen en el mod: [Character T](https://utaten.com/lyric/mi26051417/),
[Dummy Romance](https://zh.moegirl.org.cn/Dummy_Romance), Playback ([1](https://utaten.com/lyricReview/sz26110908/),
[2](https://utaten.com/lyricReview/sz26081003/)). HalloCel, TRAP CHICK y ABM, de `docs/CANCIONES.md`; el resto, de los vídeos e imágenes del mod.
