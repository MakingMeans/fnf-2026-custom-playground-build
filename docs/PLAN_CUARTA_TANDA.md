# Plan de la cuarta tanda

> Estado: **las 102 hechas** (48 la primera noche y You Are y The Uprising esa mañana, 17/12/2026; otras 50 la noche del 18/12/2026, más Epiphany (Lyrics) y Glitcher 2026 Ver.; Crossed Out y Choma el 18/12/2026 de día, sacadas del exe) · Última revisión: 18/12/2026
> Canciones elegidas: `CANCIONES.md` ("Anotadas, sin programar") · Mods, motores y código publicado: `MODS_ORIGEN.md`

Sale de un análisis de solo lectura de cada mod: charts, scripts e imágenes medidas. La memoria que se da es la de las
texturas decodificadas (ancho × alto × 4): es una estimación, y se mide de verdad con `run_songtest.ps1` al portar.

## Lo que pide él: fieles y optimizadas, como Dustin

**Fiel** quiere decir que se ve y se juega como el original: escenario, personajes, eventos, cámara, mecánicas, y el HUD, la
pausa y el game over propios cuando el mod los tiene. Lo que se cambie a propósito se apunta en `SONG_PORTS.md`
("Diferencias a propósito"), como en Dustin.

**Optimizada** quiere decir menos de ~1,5 GB en uso (su portátil va justo de RAM) y ninguna pasada de filtro de más. Lo
aprendido con Dustin y Demise vale para todas:

1. **Recorte sin pérdida**: cada atlas se corta al área que usa su XML. En pantalla no cambia nada.
2. **Reempaquetar** los atlas con solo las animaciones que usa la canción.
3. **Reducir** las texturas solo hasta la resolución a la que se ven (el zoom máximo de la canción). El factor queda en los
   datos de la canción, como `textures` en `dustin.json`.
4. **Cargar por fases** lo que no sale a la vez, como `BackgroundImageLoader` en Cataclysm. Lo que se alterna rápido se
   precarga en un tramo tranquilo.
5. **No cargar lo que no se ve**: capas ocultas, imágenes de relleno, lo que solo sale en modo historia y el game over hasta
   que se muere.
6. **Filtros**: uno por cámara (con los shaders juntos), puesto solo mientras cambia algo y nunca en una cámara vacía. La
   inclinación se hace dentro de cada cámara, no girando una cámara con filtros.
7. **Vídeos** a 720p y sin pista de audio (con el ffmpeg de Krita).
8. **Medir**: el pico con `run_songtest.ps1`, y las pasadas de filtro con el contador de `dustin_perf.txt`, que se
   generaliza a cualquier escenario.

## Resumen

| Dificultad | Cuántas | Qué quiere decir |
|---|---|---|
| Fácil | 66 | Todo está a la vista y hay poca lógica nueva, o se reutiliza una base ya hecha |
| Media | 24 | Mecánicas o eventos nuevos, o memoria que hay que trabajar |
| Difícil | 12 | Un sistema nuevo entero, lógica escondida en un exe o memoria muy por encima del límite |

| Fase | Qué | Canciones | Fácil / Media / Difícil |
|---|---|---|---|
| 0 | Herramientas comunes | — | — |
| 1 | Vídeo: pack Vocaloid, OEEA, Ghost Train | 47 | 44 / 3 / 0 |
| 2 | Fáciles de Psych y Codename | 10 | 10 / 0 / 0 |
| 3 | Friday Night Dustin' | 6 | 0 / 3 / 3 |
| 4 | Doki Doki Takeover | 10 | 5 / 3 / 2 |
| 5 | V-Slice: Vamp, Whitty, Hex, Mid-Fight Masses | 14 | 5 / 9 / 0 |
| 6 | Pibby y Entity | 7 | 2 / 4 / 1 |
| 7 | Sonic.exe y Mario's Madness | 2 | 0 / 1 / 1 |
| 8 | Las más difíciles | 6 | 0 / 1 / 5 |

El orden va de lo que más canciones da con menos trabajo hacia lo que más cuesta. Las canciones de un mismo mod van juntas,
porque comparten escenario, personajes y script de importación. Dentro de cada mod, de la más fácil a la más difícil. Si él
prefiere otra prioridad (por ejemplo, Dustin primero), las fases se pueden reordenar: cada una solo depende de la fase 0.

## Avance

| Fase | Hecho | Falta |
|---|---|---|
| 0 | `tools/ports/atlas_tools.py` (recorte y reempaquetado sin pérdida, reducción con factor, también de Animate) y el medidor de escala de `dustin_perf.txt` (17/12/2026) El conversor de V-Slice ya está (`vslice.py` y `VSliceStage`, 18/12/2026; el de Kade va dentro de `ddto.py`). Falta el contador de pasadas para cualquier escenario |
| 1 | Las 47: las 43 de vídeo del pack Vocaloid, OEEA y Ghost Train (17/12/2026); Laughing Fit e Ievan Polkka (BF Mix), con la Miku normal (18/12/2026) | — |
| 2 | Las 10: Touhou Funkin' (4), Ursed, Atrocity y Atrocity Showdown, y Funky Murder Night (3) (18/12/2026) | — |
| 3 | Bonetravaganza, Kinemorto y Avulsion (la primera noche), You Are y The Uprising (esa mañana; 17/12/2026) y Heatwave (18/12/2026) | — |
| 4 | Las 10, más Epiphany (Lyrics): el colegio, el festival, Epiphany y Markov (18/12/2026) | — |
| 5 | Las 14, más Glitcher 2026 Ver.: Whitty (5), VS VAMP (3), Hex (2) y Mid-Fight Masses (5) (18/12/2026; conversor de V-Slice `vslice.py`) | — |
| 6 | Las 7: Suffering Siblings, No Hero Remix y Suffering Siblings V3, y Entity (4) (18/12/2026) | — (el tirón de la V3 solo pasa en la build debug) |
| 7 | Paranoia y Triple Trouble (18/12/2026) | — |
| 8 | Termination, Akage Reimagined, Let There Be Light y Silly Billy (noche del 18/12/2026); Crossed Out y Choma (18/12/2026 de día: `CrossedOutStage` y `ChomaStage`, descifrando el exe) | — (de Crossed Out, la variante normal; de Choma, la de las cajas: ver `SONG_PORTS.md`) |

## Fase 0: herramientas comunes

Antes de la primera canción:

- **`tools/ports/atlas_tools.py`** (sobre `texture_fit.py`): recorte sin pérdida, reempaquetado con las animaciones usadas
  y reducción con factor. Dice los MB de antes y de después.
- **Conversor de V-Slice fiel**: el de `VSlice.hx` pasa `FocusCamera` a `mustHitSection` y pierde la posición, la duración
  y la curva. Este los guarda como eventos, igual que `ZoomCamera`, `SetCameraBop`, las variaciones (erect) y los compases
  que no son de 4 (Ghost Train).
- **Conversor de charts de Kade** (DDTO y Entity): el tipo de nota que va en `notes[n][3]` y las banderas de sección
  (`noteSwap`, `centeredcamera`, `milfZoom`, `altAnim`).
- **Contador de pasadas de filtro** para cualquier escenario. Hoy solo lo tiene `DustinStage`.

## Fase 1: vídeo (47)

La base nueva es `VocaloidVideoStage`, hecha como los vídeos de `BikiniStage` y `DustinStage`:
- el vídeo va en `camGame`, sincronizado con la canción (pausa, reinicio) y se libera al acabar;
- el HUD se oculta como en el Lua del mod;
- los personajes van vacíos.

| Canción | Dif. | Qué lleva | Memoria |
|---|---|---|---|
| Pack Vocaloid, las 43 de vídeo: Bad Apple (+Sekai), Bake no Hana (+Sekai), Baumkuchen End Credits, Birdbrain, Butcher Vanity, Ego Renegade Boy, Execution Clap, Hito Mania, Human, Ievan Polkka, I'm Talking to You, Konton Boogie (+Sekai), Kyu-kurarin (+Sekai), Larping the Rooms, Looping the Rooms, Machine Love, Medicine, Mesmerizer, Miku, Monitoring (+Best Friend Remix), Override (+Sekai), PoPiPo, Rabbit Hole (+Metal), Retry Now, Rolling Girl, Rot for Clout, So Sorry, Split Dance, Spoken For, Static, Teto the 31st, Tetoris, Toxic Gossip Train, Weathergirl, World Is Mine, Young Girl A | Fácil | El mismo Lua en todas (solo cambia el vídeo); solo traen Inst (poner `needsVoices: false`). Primero se prueban Bad Apple (480p), Bake no Hana (720p) y Rabbit Hole (Metal), cuyo vídeo dura 3,8 s más que la música; Mesmerizer también va desfasado. Birdbrain se queda sin easy (viene vacío) | < 200 MB cada una |
| OEEA | Fácil | Un vídeo 1080p que tapa todo: pasarlo a 720p sin audio. Los eventos de flechas (StrumControl...) son Lua de Psych 1.0 y van casi tal cual. No se carga ni escenario ni personajes | poca |
| Ghost Train | Media | Vídeo 1080p a 720p, flechas de Miku y Teto, y el modchart del HUD (`ControlHUD`: transparencia y temblor de flechas) en Haxe. El chart va a 80 BPM en compás de x/8, que en negras son 160 | ~3 MB más el vídeo |
| Laughing Fit, Ievan Polkka (BF Mix) | Media | El pack no trae a Miku ni los escenarios que piden (`mainStage`, `mainStageErect`): **decisión suya** | — |

Ojo al copiar: los PNG de relleno de 1×1 del pack (`BOYFRIEND.png`, `GF_assets.png`...) y `dad.json`/`gf.json` no se
copian, porque pisarían los del juego.

## Fase 2: fáciles de Psych y Codename (10)

| Canción | Mod | Dif. | Qué lleva | Memoria |
|---|---|---|---|---|
| Atrocity | Skeletons vs JellyBean (sustituida el 18/12/2026 por Atrocity Fan Sprites) | Fácil | Psych 0.5.2h. Blammed Lights (66 veces) se rehace desde el código de Psych 0.5.2h, más Change Character. **Falta `purple.png`**: en el original el fondo sale vacío | ~80 MB |
| ~~Atrocity Showdown~~ (quitada el 18/12/2026) | Skeletons vs JellyBean | Fácil | Replace stage layer y zoom out | ~380 → ~180 MB (skele y bw son de 8192×4096) |
| Flowering Night, Lunadial, Scarlet, Night of Nights | Touhou Funkin' | Fácil | Sin danmaku: notas Knife, Red, Clock (fallarla para el tiempo: scroll ×0,6) y Flandre (no tocarla), más el evento Invert. El middlescroll se fuerza por canción, **sin tocar las opciones guardadas**. En Night of Nights entra Flandre en lugar de Sakuya y las dos están en memoria | 560-690 → ~200-300 MB (los personajes de fondo se ven a 0,25-0,3: se reducen a ¼) |
| Mortal Dash, Red Terror, Space Girl | Funky Murder Night | Fácil | Codename, sobre `CodenameStage`: Shake Camera, barras de cine propias, Camera Fade, blanco y negro, Middle Focus y animación congelada en las notas largas. Sin mecánicas | fondo 112 → ~25 MB; V (256) y Doll (208), recortados |
| Ursed | Hit Single | Fácil | Vida de 3 corazones (medio por fallo, 1 s de invulnerabilidad), HUD de papel, flechas y muerte propias | ~82 MB |

## Fase 3: Friday Night Dustin' (6)

La base es `DustinStage`, que ya hace todos los eventos de sus charts. Lo nuevo está en los scripts de cada canción y cada
escenario. Además faltan 13 shaders del mod sin su `dustin-*.frag`: radial, coresparks, firething, roaring_flame,
heatlight, wi, avulsion_dark, coloredVignette_clip, static2, lab_dust, DropShadow, shadowProcess y darkenbutlights. Las
variantes "Final Hours" se quedan fuera, como antes.

| Canción | Dif. | Qué lleva | Memoria y cómo bajarla |
|---|---|---|---|
| Bonetravaganza | Media | Una tele que muestra otra cámara (`stage_closeup`), 3 vídeos (se saltan manteniendo ESPACIO), flechas de guitarra, Sans y Undyne cantando ocultos, NOTE_undyne (ya existe) y 38 letras. Sus shaders ya existen | escenario 258 + Undyne 220 + la GF en 3 atlas que se alternan 20 veces (99 + 99 + 54): unirlos o precargarlos, y recortar a Undyne |
| Kinemorto | Media | 15 notas STOLEN (entran desde la izquierda y cuentan como "bad"), huesos que tapan las flechas, flechas que rebotan y ondulan con el alma azul, la "mecánica de Sans" (notas que salen tarde desde abajo y aceleran), un corazón que sigue a BF, y Papyrus muere y entra Sans. 11 shaders | Papyrus son 6 hojas que suman **1.280 MB**: recortarlas y reempaquetarlas como en Demise, y vigilar las 6-8 pasadas en `camGame` |
| Avulsion | Media | Un tramo en el que la vida baja sola y ESPACIO cura (+0,053), Papyrus cantando la letra en su propia cámara (24 fps), destello rojo, estelas y sombra proyectada. 6 shaders nuevos. Los eventos de después de los 3:30 son basura | escenario 297 + BF 119 + la letra de Papyrus (Animate) 158 |
| You Are | Difícil | Popurrí de escenarios (Snowdin, la puerta, las flores, Waterfall, Hotland, el laboratorio, Sans y pixel), cámara de fondo extra, clones del rival, estelas, partículas, vídeos de entrada y de final, flechas "uprising", avisos de epilepsia y 13 cambios de personaje | escenario 826 (el rótulo es de 8192²: 256) + ~650 de personajes. **Pasa de 1,5 GB**: cargar por fases y recortar el rótulo |
| The Uprising | Difícil | 5 cantantes ocultos (`ExtraSingers`), fantasmas que flotan, sombras proyectadas con `shadowProcess` en cada personaje, fondo y fantasmas dibujados aparte con distorsión de calor y de agua, y un bloom de 16 direcciones en el juego y en el HUD | ~460 MB. Lo que cuesta es dibujar: medir las pasadas y juntar shaders |
| Heatwave | Difícil | **Una batalla de Undertale de verdad, sin notas** (tutorial de 0,5 a 13 s y ataque de 229 a 254 s): el alma se mueve con las flechas y la amarilla dispara; muros de huesos, bombas de Mettaton y Gaster Blasters, dentro de una caja de batalla con su cámara. 13 shaders (6 nuevos). Mettaton canta oculto | escenario 227 + Mettaton 205 + Sans 60 |

## Fase 4: Doki Doki Takeover (10)

DDTO+ tiene su propio motor, derivado de Kade. La lógica (escenarios, cambios por paso, los shaders Bloom, Pixel, Glitch y
ColorMask, y el diálogo) está en `source/PlayState.hx` de su GitHub. Se hace una sola vez:
- el conversor de charts (fase 0);
- las notas markov (tocarla quita toda la vida; sus imágenes ya vienen en `NOTE_assets`);
- el rótulo de título y artista (`MetadataDisplay`);
- el diálogo, que es solo de modo historia: ver las decisiones.

| # | Canción | Dif. | Qué lleva | Memoria |
|---|---|---|---|---|
| 1 | High School Conflict | Fácil | `school` pixel, sin mecánicas | ~45 MB. No se cargan `animatedEvilSchool` ni `HomeStatic` (128 MB que el original carga ocultos) |
| 2 | Your Reality | Fácil | Senpai jugable contra Monika, sin cuenta atrás | ~60 MB |
| 3 | Poems n' Thorns | Fácil | Monika y Senpai a dúo. El Inst va a 48 kHz y las voces a 44,1: comprobar que no se desfasan | ~50 MB |
| 4 | Your Demise | Media | `schoolEvilEX` con sus variantes por paso, pantallas negras, zooms y 202 notas markov | ~115 MB. No se copia `End1` (128 MB), que el exe no usa |
| 5 | Beathoven (Natsuki Mix) | Media | Monta el festival: el escenario, las Dokis de fondo bailando y el bloom (1 pasada) | ~365 MB |
| 6 | It's Complicated (Sayori Mix) | Fácil | Reutiliza el festival | ~365 MB |
| 7 | Crucify (Yuri Mix) | Fácil | Reutiliza el festival | ~365 MB |
| 8 | Glitcher (Monika Mix) | Difícil | El festival y `school` a la vez: pasa a pixel y vuelve (pasos 576-1472), con notas pixel y normales mezcladas (`noteSwap` en 40 secciones), cambios de personaje sincronizados y glitch | ~470 MB. Pixel y Glitch en un solo shader, que se quita cuando su intensidad es 0 |
| 9 | Markov | Media | El BAD ENDING ya es Psych 0.5.1: `events.json` va casi tal cual. Hay 8 eventos propios que pasar a Haxe (Change Stagnant Stage, visibilidad, oscuridad, viñeta, Glitch Effect, Eye Popup). Yuri alterna dos atlas cada 0,3 s (van precargados). Manda lo que hay en disco (2022), no el GitHub de hoy, que es posterior | ~1,0 GB → ~650 MB con el recorte sin pérdida |
| 10 | Epiphany | Difícil | Big Monika (8192²), `clubroomevil` con una segunda cámara en modo SCREEN, un popup de 844 fotogramas y 362 notas markov con un "crash" falso (5 %). El chart está vacío desde los 177 s y hay que recortarlo. Versión normal o "Lyrics": **decisión suya** | ~370 MB + 128 al morir. Se carga una sola Monika y el popup justo antes del beat 648 |

## Fase 5: V-Slice (14)

Van con el conversor de V-Slice fiel (fase 0); sus scripts `.hxc` se reescriben en Haxe.

| Canción | Mod | Dif. | Qué lleva | Memoria |
|---|---|---|---|---|
| Vamp | VS VAMP | Fácil | `vampireCastle` con murciélagos, nubes y polvo; filtro AdjustColor (se hornea en la imagen) y la muerte `bf-combust` | ~320 MB |
| Violent | VS VAMP | Media | **Quinta flecha en el centro, con ESPACIO** (`SpaceBarNote`, 21 notas): si se falla, sangre en pantalla y daño ×2; al tercer fallo, la vida baja sola un rato | como Vamp |
| Vivacious | VS VAMP | Media | `vampireCastleEvil` y 45 notas de espacio. La intro y el final son solo de modo historia | castillo 227 |
| Lo-Fight | Whitty | Fácil | `whittyAlley`. No se precargan las animaciones de enfado ni la cinemática de Ballistic (106 MB), que el mod carga en todas | ~60 MB |
| Overhead | Whitty | Fácil | Flechas que aparecen en los beats 12-15 y notas `xplode` (grito) | ~65 MB |
| Lo-Fight (Erect) | Whitty | Fácil | `whittyAlleyErect`: ventanas, farolas que se apagan cuando la cámara va a BF, coche, y una capa en modo overlay (con el shader que ya hay, o horneada) | ~137 MB |
| Overhead (Erect) | Whitty | Media | 71 `CameraPanel` (una segunda cámara de media pantalla con un primer plano) e idles alternativos. La muerte falsa usa sprites del juego base de V-Slice que no vienen en el mod: **decisión suya** | ~290 MB. La segunda cámara solo existe mientras se ve |
| Ballistic | Whitty | Media | Temporizador de bomba (mecha y fuego) del paso 32 al 2078, pánico, oscurecimiento y final con humo. Si la canción está en favoritos, usa el chart `-stairs` | ~370 MB (el zoom llega a 1,48: no se reduce) |
| Glitcher | Hex V3 | Media | La clásica o la "2026 Ver.": **decisión suya**. Cambio a wirehex y wirebf con destello (beats 144-208 y 272-336), HUD de Hex y un "look" por personaje (shader de sprite, barato). No usa el motor de modcharts. Las 139 texturas DDS (DXT5) se pasan a PNG | ~510 → ~300 MB (bf-old trae 496 fotogramas que no usa) |
| Casanova | Mid-Fight Masses | Fácil | Selever y un pentagrama que gira | ~150 MB |
| Parish | Mid-Fight Masses | Media | `church` | ~950 → ~450 MB (hojas de 8192² con relleno; el zoom máximo es 0,7) |
| Worship | Mid-Fight Masses | Media | `churchRainy` con lluvia (`RainShader` ya existe; se quita en el game over) | ~640 → ~400 MB |
| Zavodila | Mid-Fight Masses | Media | `churchStormy`, lluvia, 6 nieblas y Ruv | ~520 MB |
| Gospel | Mid-Fight Masses | Media | `churchDeath` y una sombra de borde por personaje (`DropShadowShader`) | escenario de **916 MB** → ~400 MB recortado y a ~0,8 |

## Fase 6: Pibby y Entity (7)

| Canción | Mod | Dif. | Qué lleva | Memoria |
|---|---|---|---|---|
| Suffering Siblings | Pibby: Apocalypse | Media | Psych 0.7, todo en Lua visible. Jake y Pibby cantan según el tipo de nota; Dodge Note (BF esquiva; 3 falladas = muerte), Attack Note, barra de 3 estados y Glitch Note. `events.json` se junta con el chart | ~270 MB. Los shaders bajan de 7 pasadas a 2 |
| No Hero Remix | Pibby: Apocalypse | Media | Glitch (no tocarla: −0,7), Sword (fallarla = muerte), cámara que se inclina con cada nota y barra de vida animada | ~140 MB |
| Suffering Siblings (V3) | Pibby: Apocalypse | Difícil | 8:14 y unos 15 scripts que se pisan (el orden importa): flashbacks, apagones, 1.400 zooms, el "chat" (88 textos) y siluetas tipo Bad Apple | ~300 MB |
| Promenade | Entity | Fácil | Psych 0.4.2 con la lógica en el exe, sin código publicado. Escenario `hall` | ~630 → ~160 MB (sprites HD en escenarios a 0,55-0,7: a la mitad) |
| Shotgun Shell | Entity | Fácil | `market` | ~290 MB |
| Parasite | Entity | Media | `void` con una roca que flota y un vídeo de fondo en bucle | ~600 MB |
| Godrays | Entity | Media | `city`, con la GF encima del coche. El exe decide su escenario | ~580 MB |

## Fase 7: Sonic.exe y Mario's Madness (2)

| Canción | Dif. | Qué lleva | Memoria |
|---|---|---|---|
| Paranoia | Media | Código público: SMWPixelBlur, CamDupe (pantalla duplicada), Angel y los disparadores 1-9. `MarioStage` ya pone subtítulos, rótulo y HUD. **No** se copia lo de cambiar el fondo de escritorio, ocultar ventanas o mover la ventana (el mod tiene un modo sin eso) | ~1,0 GB (7 fondos 4K y 3 atlas de 8192²): recortar |
| Triple Trouble | Difícil | 8:28 y 5.064 notas; `sonic_exe.py` ya saca chart y scripts del exe. Fases: Tails, Xeno, Knuckles, Xeno, Eggman, Xeno. Notas Phantom (ya hechas en You Can't Run), Static y **Ring: quinta flecha con ESPACIO**, con contador de anillos. Sustos, estática, shaders de calor y game over con 3 atlas | fondos ~760 MB: cargar por fase |

## Fase 8: las más difíciles (6)

| Canción | Mod | Dif. | Qué lleva | Memoria |
|---|---|---|---|---|
| Termination | QT Psyched Up | Difícil | Toda la lógica está en el exe (no hay Lua). La referencia es el código del QT original (Kade) en GitHub, con otros nombres de eventos. La sierra se esquiva con ESPACIO (si no, muerte), pinzas que mueven las flechas, alarma, una tele con 8 estados y las variantes "404" | **~1,9 GB** → reempaquetar (los atlas de 8192 se usan al 40-60 %) y cargar las "404" cuando salen |
| Akage Reimagined | Akage | Difícil | V-Slice: 28 personajes con 123 cambios, 8 Mikus animadas que cambian cada 1-2 s (80-95 s), Ghost Echo, Hurt Player, textos y cambio de estilo de notas; 2.850 líneas de `.hxc`. No tiene vídeo (el registro decía "chart y vídeo") | **1,37 GB** → ~400-500 MB (Mikus a 0,75, recorte, y el tramo de 80-95 s precargado y liberado después) |
| Let There Be Light | Hit Single | Media | Motor propio con scripts `.hxs` a la vista (parece Troll Engine, sin confirmar): dos fases unidas por un vídeo, flechas de lado cambiado, parpadeo al fallar y game over con animación y 3 vídeos | las animaciones de muerte (377 MB) solo al morir |
| Silly Billy (**hecha** 18/12: `SillyBillyStage`, 673 MB) | Hit Single | Difícil | 6:15. Las flechas del rival están dentro del escenario y en perspectiva; dos barras de vida, iconos de 5 caras, 2 vídeos, letra y un espejo que se rompe. Hay que rehacer el gestor de modcharts del motor (`transformZ`, `flip`, `boost`...) | ~520 MB |
| Crossed Out (**hecha** 18/12: `CrossedOutStage`, 1.207 MB) | Indie Cross: Crossed Out | Difícil | Código cerrado: los charts y 122 recursos escondidos están dentro del exe (se sacan como con Sonic.exe). Popurrí de Cuphead, Sans y Bendy con sus pesadillas y 19 tipos de nota (disparo, parry, azul y naranja, tinta...). Los cambios de escenario y los ataques están compilados | `shared` 4,3 GB decodificados + `sans` 1 GB: por fases sí o sí |
| Choma (**hecha** 18/12: `ChomaStage`, 592 MB) | Indie Cross: Crossed Out | Difícil | Versiones Choma de BF, Cuphead, Sans y Bendy, con fondos normales y de pesadilla. Los personajes `Choma*` solo están dentro del exe | por fases |

## Decisiones suyas (antes de la fase que toca)

1. **Miku** para Laughing Fit e Ievan Polkka (BF Mix) (fase 1). El pack no la trae. En disco hay otras Mikus: en
   `qsych-teto-pack/mods/HatsuneMiku-ProjectFunkin` y en `fnf-2024-copy-paste/mods/Miku` (este es `ogmod`). Otra opción es
   descargar el mod del que salen, o dejarlas fuera.
2. **Epiphany** (fase 4): la normal, la "Lyrics" (otra voz y la letra en pantalla) o las dos como dificultades.
3. **Glitcher de Hex** (fase 5): la clásica o la "2026 Ver." (otro audio y otro escenario).
4. **Overhead (Erect)** (fase 5): la muerte falsa usa sprites del juego base de V-Slice que no están. Rehacerla con el BF
   del juego, o quitarla.
5. **Escenas y diálogos solo de modo historia** (DDTO, Whitty, Mid-Fight Masses, Vamp, Touhou Funkin', los créditos de
   Gospel). Hasta ahora se dejan para cuando la canción vaya a un mundo, como el final de Mondaylovania o Cataclysm.
6. **Atrocity** (versión vieja, ya sustituida por la de Atrocity Fan Sprites): faltaba su fondo (`purple.png`). Lo fiel es dejarlo vacío, como sale en el original; él puede comprobarlo
   abriendo el juego original.
7. **Theorizing V2**: sigue sin localizar.

## Fidelidad: lo que no está en los archivos

- **Lógica dentro de un exe**: Entity entero, Termination (la versión Psyched Up), Crossed Out y Choma, y el motor de Hit
  Single. Yo no puedo ver vídeos ni ejecutar esos exe. Él las compara jugando el original (están en `D:/fnf-mods`) y me
  dice qué cambia.
- **Código publicado que sirve de referencia**: el QT original (Kade), DDTO y Mario's Madness, todos en GitHub, y el de
  Nightmare Vision, el motor del que sale el de Hit Single. **Crossed Out** no tiene el suyo (búsqueda del 18/12/2026), pero su motor es
  un fork del de **Indie Cross**, cuyo código es público (`brightfyregit/Indie-Cross-Public`, Apache 2.0): de ahí salen
  las mecánicas de las notas (huesos azules y naranjas, parry, tinta, notas de muerte, ataques de Cuphead y Sans) y sus
  game over. Lo propio de Crossed Out (cuándo cambia de acto, el final con los tres y el escenario de Choma) se sacó
  desensamblando su exe (18/12/2026; sin ejecutarlo); lo que quedó supuesto está en `SONG_PORTS.md`. El port a Psych que
  usó el de NovaFlare no está publicado.
- **Markov**: su GitHub es posterior al build que tiene él; manda lo que hay en disco.

## Cómo se prueba cada una

Como las anteriores:
- con `run_songtest.ps1`: entera en botplay, pausa, y game over con reintentar;
- pico de memoria por debajo de 1,5 GB, y pasadas de filtro medidas;
- capturas con PrintWindow en los momentos clave.

Al acabar cada mod se actualizan `SONG_PORTS.md`, `CANCIONES.md`, `CREDITS.md` y `specs/songs.md`. Luego él las juega a mano
y las pasa de estado.
