# Vídeos del pack Vocaloid en mejor calidad

Lista para buscar los vídeos originales de las 43 canciones del pack Vocaloid (17/12/2026). Los que trae el mod son copias de
YouTube a 360p y muy baja calidad (AV1, de 56 a 440 kb/s; 167 MB entre todos). El juego los estira al ancho de la ventana
(1280x720) y por eso se ven borrosos. Solo Bake no Hana viene a 720p.

## Qué hacer

1. **Él** lanza `tools/vocaloid_hq.bat` (doble clic). Usa su `yt-dlp` y su ffmpeg (`Documents/Playlist/mp3Converter`):
   - busca cada canción en YouTube y se queda con hasta 4 candidatos que duren como el vídeo del mod (fuera covers,
     nightcore, versiones de FNF, chiptune...);
   - prueba los candidatos uno a uno en 240p y los compara con el vídeo del mod fotograma a fotograma; del primero que sea
     el mismo vídeo baja **solo la imagen** (nunca el audio) a 720p, como `D:/fnf-mods/vocaloid-hq/<Archivo>.<ext>`;
   - apunta en `descarga.txt` qué bajó, con qué desfase y cuánto se parece, y cuáles no encontró.
   Necesita un `yt-dlp.exe` reciente: con el suyo del 17/03/2026, YouTube daba error 403 en todas las descargas (la
   búsqueda sí funcionaba). El 18/12 se cambió por el 2026.12.12 de https://github.com/yt-dlp/yt-dlp/releases/latest
   (huella SHA-256 comprobada; el viejo quedó como `yt-dlp-2026.03.17.exe` en la misma carpeta). Si vuelve el 403, el
   script lo dice: se cambia otra vez por el último. También usa Node (ya lo tiene) para el reto en JavaScript de YouTube.
   Probado el 18/12 con Mesmerizer: el primer candidato era el mismo vídeo (parecido 1,00, sin desfase) y bajó en
   H.264 1280x720 a 24 fps, sin audio, 27 MB.
   Se puede repetir: lo ya bajado no se vuelve a bajar. Si una canción no aparece, se busca a mano y se pone su enlace en
   `elegidos.txt` ("carpeta URL", una por línea): se comprueba igual. También se puede guardar un vídeo a mano con el
   nombre de la columna "Archivo"; `python tools/vocaloid_hq.py comprobar` dice si es el mismo que el del mod.
   No hace falta tenerlos todos: se cambian solo los que estén.
2. **Calidad**: 720p basta (la ventana es de 1280x720). Si solo hay 1080p, también vale: lo bajo a 720p.
3. **Versión**: la misma que la del mod (columna "Qué vídeo"); el script lo comprueba solo. Probado sin descargar (vídeo del
   mod reescalado a 720p y adelantado 3,4 s: lo reconoce con +3,4 s y 0,98 de parecido; otro vídeo distinto da 0,16).
   Algunos del mod no son el MV oficial (ver "Resultado"). Las coincidencias buenas dan 0,92-1,00; otras grabaciones del
   mismo PV de Project DIVA (misma cámara, otro traje) dan 0,5-0,7: por eso el mínimo es 0,85 y que cubra el 90 %.
4. **Después** (lo hago yo): un script compara cada vídeo nuevo con el de 360p fotograma a fotograma para sacar el desfase,
   le quita el audio, lo deja en 720p y lo pone en `assets/videos/vocaloid/`. El desfase va en `data/<canción>/vocaloid.json`.
   Si un vídeo no cuadra (otra edición, otro montaje), aviso en vez de forzarlo. Luego, pruebas con el bot (memoria y
   sincronía) y las dos builds.

## Resultado (18/12/2026)

Las 43 bajadas y comprobadas en `D:/fnf-mods/vocaloid-hq/` (yo lancé el script con su permiso): 866 MB, todas "OK" en
`comprobar`. Ya en el juego (punto 4, noche del 18/12/2026: `SONG_PORTS.md`, "Vídeos en mejor calidad"). Los enlaces quedaron en
`KNOWN` de `tools/vocaloid_hq.py` (se prueban antes que la búsqueda) y el detalle en `descarga.txt` y `comprobacion.txt`.
- **720p** (1280x720) casi todas; I'm Talking to You 732x720, Rot for Clout 720x720 y Rabbit Hole Metal 960x720 (sus
  formatos). **Bad Apple y PoPiPo**, a 480x360 como las del mod (el original no existe en más): solo menos compresión.
- **Desfase** 0 en casi todas. Ievan Polkka +4,0 s, PoPiPo +0,2 s y **Machine Love +31,0 s**: el del mod es el MV oficial
  (4:47) sin los primeros 31 s.
- **Otro vídeo que el MV oficial** (el script los encontró con búsquedas a mano): Retry Now (*いますぐ輪廻*, otra subida de
  NAKISO), Rabbit Hole y Miku (vídeos con la letra del canal Shiro Gami), Ievan Polkka (PV de Project DIVA Future Tone),
  Rolling Girl (el de RADART, Project DIVA Arcade Future Tone), World Is Mine (PV de Project DIVA con letra, googoo888).
- Rolling Girl, World Is Mine e Ievan Polkka salieron mal la primera vez (otra grabación del mismo PV, y un trozo de 10 s
  que se parecía): de ahí el umbral nuevo.

En el juego: 40 cambiados (Bake no Hana, Bad Apple y PoPiPo se quedan con el del mod), a 60 fps los que lo traen
(decisión suya); `assets/videos/vocaloid` pasa de 191 a 821 MB. World Is Mine e Ievan Polkka (59,94 fps), enteras con el
bot: ~400 MB en uso, 144 FPS, desfase medio de 2 a 5 ms.

Coste previsto: de 167 MB a algo más de 1 GB en `assets/` (y otra copia en cada build); algo más de memoria por canción, pero lejos del
límite de 1,5 GB (ahora usan ~335 MB). 1080p no compensa en su portátil.

**Formato distinto al del mod**: Bad Apple y PoPiPo son 4:3; I'm Talking to You y Rot for Clout, casi cuadrados; Rabbit Hole
Metal, 4:3. El juego estira el vídeo al ancho y recorta arriba y abajo (como el mod). Si se encuentran en otro formato (por
ejemplo 16:9), el encuadre cambia: se ve más de la imagen. Se puede dejar así o recortarlo como el del mod; se decide al verlo.

## Lista

Autor y voz, del campo `artist` de cada chart. "Mod" = duración del vídeo del mod.

| # | Canción | Archivo | Autor (voz) | Qué vídeo | Mod |
|---|---|---|---|---|---|
| 1 | Mesmerizer | `mesmerizer` | 32ki (Hatsune Miku, Kasane Teto) | MV oficial | 2:37 |
| 2 | Teto the 31st | `teto-the-31st` | HalloCel (Kasane Teto, Ui) | MV oficial (el pack de Teto trae la misma canción como BF-31world) | 2:19 |
| 3 | Looping the Rooms | `looping-the-rooms` | rusion (Hatsune Miku) | MV oficial | 2:14 |
| 4 | Young Girl A | `young-girl-a` | siinamota (Kagamine Rin) | MV oficial de "少女A" (fondo cian, Rin con los ojos tapados) | 4:02 |
| 5 | Baumkuchen End Credits | `baumkuchen-end-credits` | Amala (Miku, Teto, Neru) | MV oficial | 2:26 |
| 6 | Kyu-kurarin | `kyu-kurarin` | iyowa (KAFU) | MV oficial de "きゅうくらりん" (cuarto rosa) | 3:36 |
| 7 | Retry Now | `retry-now` | NAKISO (Hatsune Miku) | MV oficial | 2:02 |
| 8 | Butcher Vanity | `butcher-vanity` | FLAVOR FOLEY (Yi Xi) | MV oficial | 3:06 |
| 9 | Bake no Hana | `bake-no-hana` | NAKISO (Hatsune Miku) | Ya está a 720p: solo si aparece a mejor bitrate | 1:56 |
| 10 | Bad Apple | `bad-apple` | Alstroemeria Records, ZUN (nomico) | El PV de sombras ("影絵"), 4:3 | 3:39 |
| 11 | PoPiPo | `popipo` | Lamaze-P (Hatsune Miku) | El PV original, 4:3 | 1:45 |
| 12 | Monitoring | `monitoring` | DECO*27 (Hatsune Miku) | MV oficial | 3:01 |
| 13 | Weathergirl | `weathergirl` | FLAVOR FOLEY (Eleanor Forte) | MV oficial | 4:21 |
| 14 | Static | `static` | FLAVOR FOLEY (Hatsune Miku) | MV oficial | 4:04 |
| 15 | Spoken For | `spoken-for` | FLAVOR FOLEY (Kasane Teto) | MV oficial | 4:14 |
| 16 | Human | `human` | FLAVOR FOLEY (Miki) | MV oficial | 4:28 |
| 17 | Ego Renegade Boy | `ego-renegade-boy` | FLAVOR FOLEY (Kagamine Len) | MV oficial | 3:18 |
| 18 | Tetoris | `tetoris` | Hiiragi Magnetite (Kasane Teto) | MV oficial de "テトリス" (fondo amarillo) | 2:23 |
| 19 | Hito Mania | `hito-mania` | Haraguchi Sasuke (Kasane Teto) | MV oficial de "人マニア" | 2:07 |
| 20 | Medicine | `medicine` | Haraguchi Sasuke (Kasane Teto) | MV oficial | 2:00 |
| 21 | Birdbrain | `birdbrain` | JamieP, OKGlass (Kasane Teto) | MV oficial (mezcla imagen real y dibujo) | 4:16 |
| 22 | Machine Love | `machine-love` | JamieP (Kasane Teto) | MV oficial | 3:41 |
| 23 | So Sorry | `so-sorry` | ePiaeon | MV oficial | 3:18 |
| 24 | Ievan Polkka | `ievan-polkka` | Otomania (Hatsune Miku) | **Versión 3D**: Miku en un prado y luego en un campo de flores amarillas (no el vídeo del puerro) | 2:29 |
| 25 | Toxic Gossip Train | `toxic-gossip-train` | Snappydoodle (Kasane Teto) | MV oficial | 2:52 |
| 26 | Split Dance | `split-dance` | Epiu (Hatsune Miku, Kasane Teto) | MV oficial (pantalla de ordenador y cuarto en 3D) | 2:27 |
| 27 | Rabbit Hole | `rabbit-hole` | DECO*27 (Hatsune Miku) | MV oficial | 2:42 |
| 28 | Miku | `miku` | Anamanaguchi (Hatsune Miku) | MV oficial (fondo blanco) | 3:39 |
| 29 | Rolling Girl | `rolling-girl` | wowaka (Hatsune Miku) | **Versión 3D** (parece de Project DIVA o MMD), no el vídeo de ilustraciones de wowaka | 3:09 |
| 30 | World Is Mine | `world-is-mine` | ryo (Hatsune Miku) | **Versión 3D**: sala roja con vidrieras (parece el PV de Project DIVA) | 4:17 |
| 31 | Konton Boogie | `konton-boogie` | jon-YAKITORY (Hatsune Miku) | MV oficial de "混沌ブギ" | 2:35 |
| 32 | I'm Talking to You | `im-talking-to-you` | Pinata (Kasane Teto) | MV oficial (en el mod, casi cuadrado y azul) | 2:18 |
| 33 | Rot for Clout | `rot-for-clout` | JamieP (Kasane Teto) | MV oficial (en el mod, cuadrado, fondo naranja) | 3:47 |
| 34 | Execution Clap | `execution-clap` | TRAP CHICK (Kasane Teto) | MV oficial | 3:14 |
| 35 | Override | `override` | Yoshida Yasei (Kasane Teto) | MV oficial de "オーバーライド" (fondo amarillo) | 2:19 |
| 36 | Larping the Rooms | `larping-the-rooms` | The Larping Tombstone, rusion | Parodia de Looping the Rooms en 3D (pasillos dorados) | 2:30 |
| 37 | Kyu-kurarin Sekai | `kyu-kurarin-sekai` | iyowa (MORE MORE JUMP!) | Project Sekai, **2DMV** (cuarto rosa con las de MMJ) | 3:37 |
| 38 | Bake no Hana Sekai | `bake-no-hana-sekai` | NAKISO (25-ji, Nightcord de.) | Project Sekai, MV de esa versión (tonos rojos) | 1:59 |
| 39 | Bad Apple Sekai | `bad-apple-sekai` | Alstroemeria Records, ZUN (25-ji, Nightcord de.) | Project Sekai, MV de esa versión (sombras, texto en japonés) | 3:51 |
| 40 | Konton Boogie Sekai | `konton-boogie-sekai` | jon-YAKITORY (Wonderlands x Showtime) | Project Sekai, **3DMV** | 2:03 |
| 41 | Override Sekai | `override-sekai` | Yoshida Yasei (MORE MORE JUMP!) | Project Sekai, **3DMV** (fondo amarillo y croma verde) | 1:58 |
| 42 | Monitoring Best Friend Remix | `monitoring-best-friend-remix` | DECO*27 (Hatsune Miku) | MV oficial de "Monitoring (Best Friend Remix)" | 3:03 |
| 43 | Rabbit Hole Metal | `rabbit-hole-metal` | YABOiMATOi | Su vídeo tocando la versión metal (en el mod, 4:3) | 2:46 |

Los 2DMV y 3DMV de Project Sekai suelen estar enteros en el canal oficial del juego; las versiones del juego son más
cortas que las originales (por eso duran menos). Las de "Versión 3D" no son el MV original de la canción: hay que buscar
justo esa (Project DIVA, MMD...). Si no aparece, mejor dejar el vídeo del mod que poner otro distinto.
