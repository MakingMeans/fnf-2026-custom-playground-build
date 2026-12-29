# Verificación de lo pedido (29/12/2026, de madrugada)

Lo que él ha pedido, buscado en el código y en los datos, sin fiarse de lo que digan los documentos.

- **Fuentes**: su Word (`pNN` = número de párrafo en `.claude/tmp_n/word_29.txt`), `docs/history/DECISIONS.md` del 24 al 28/12, los planes del 27 y del 28/12 y sus notas de `docs/REVISION_DIALOGOS.json`. Si algo cambió después, vale lo último que dijo.
- **No entra** lo de esta noche (`LISTA_DE_PEDIDOS.md`).
- **Cómo**: solo leyendo. Ni se ha compilado ni se ha abierto el juego: «bien» quiere decir que el código o los datos lo hacen, no que se haya visto en pantalla.
- Las líneas son las de las 04:36 del 29/12. Otras sesiones están editando: si una no cuadra, buscar por el nombre de la función.

## 1. Sin hacer, a medias o distinto

| # | Qué pidió | Qué hay hoy | Qué falta |
|---|---|---|---|
| 1 | Todos los diálogos, editables en `dialogos.bat` (p67 y 28/12) | **A medias.** La página tiene 903 escenas, todas editables, pero quedan frases escritas en el código: `InventorySubState.hx:80` («Someone was here before you») y `:683` («Raymond sewed your pockets shut»), `Shops.hx:188-189` (quién quita la maldición), `StarGambleErrorState.hx:120` y `:162`, `CodesState.hx:110`, `DmGlitch.hx:14` | Pasarlas a `game_lines.json`. Preguntarle si también quiere los avisos de juego: `DmTricks.hx:135-136`, `MapRoute.hx:203-208`, `SoulPhase.hx:82-88`, `PlatformPrompts.hx:23-34`, `OverworldState.hx:380-382` |
| 2 | Logro de la primera batalla de alma, al ganar la canción que la tenga (p48) | **En unas sí y en otras no.** Solo lo da `SoulPhase.hx:301`. **Heatwave** lleva su propia batalla de Undertale (`HeatwaveStage.hx:1147`, `attackStep`) y no avisa | `sawMechanic('soul')` en Heatwave. Dudas del mismo tipo: SteamUnlocked (batalla de esquivar con corazones, `SteamUnlockedStage.hx`) y, para el logro de dibujar, **No Party**, que se calca con el ratón y tampoco avisa (`PiracyStage.hx`; ese solo lo da `SketchPages.hx:153`) |
| 3 | «Debe ser un secreto que son 2 canciones» (Fate - Gotta Go, p383) | **En unos sitios sí y en otros no.** Bien en el menú previo, el cartel, la lista y el mapa. **Freeplay** abre Gotta Go con solo llegar al nodo (`OverworldData.hx:1320-1325`, `lockedSongs`) y **los créditos** ponen el nombre doble (`StaffRollState.hx:296`, `node.name`) | Que los dos miren `SecondSong.known`. Freeplay y créditos no estaban en la lista de sitios del plan del 28/12 |
| 4 | Al abrirse una tienda, el sonido de Golden Land de Mario's Madness (p38) | **En cuatro de cinco.** W3, W5, W6 y W8 suenan así (`OverworldState.hx:1992`). La de **Gaster en W0** suena a otra cosa (`GasterArrives.hx:68-83`: `gaster_shop/vanish` y el de abrir camino) | Decidir si esa también, o si se queda porque es una escena aparte |
| 5 | Escenas que marcó «quitar» en `dialogos.bat` (26 y 28/12) | **Siguen en los datos**, sin salir en el juego: `gaster_shop/gaster_w1.json`, `gaster_w2.json` y `gaster_w4.json` (primera visita y vuelta) y `engine` de `raymond/castles.json`, que solo saldría en un nivel de prueba sin carrera (`PlatformEvent.hx:198`) | Borrarlas de los datos y de la página |
| 6 | Que la carta verde quite las imágenes de Chocolate Milk (p104) | Chocolate Milk, bien. **Duda: su remix, Vanilla Milk, no la mira.** El susto (`VanillaMilkStage.hx`, `jumpscare`) y el vídeo a media transparencia (`arin`) salen por encima de todo igualmente | Preguntarle si también en el remix |
| 7 | Vídeos de muerte en las canciones de Vocaloid (24/12) | **Duda: Happy Ending**, que cantan Miku y Teto, muere con el game over normal: ni es del escenario de vídeo ni está en `VocaloidGameOver.hx:26` (`OTHERS`) | Preguntarle; es de otro mod y entró después |
| 8 | La imagen de la MariSAD triste, «de vez en cuando» (28/12) | Sale al conocerla y, la mitad de las veces, al ganarle la pelea (`PlatformState.hx:2576-2596`). **Al perder una carrera, no** (`marisa.json`, `race_lost`), que era uno de los ejemplos del plan | Es un matiz. `race_lost` lo revisó él: habría que añadir la imagen sin tocar sus frases |
| 9 | Los fallos que apunta con `canciones.bat` | **No se puede comprobar**: `docs/AUDITORIA_CANCIONES.json` no existe, ni en git, y la herramienta da 0 pendientes | Preguntarle si llegó a apuntar algo ahí |

Sigue sin hacer, pero ya está en la lista de esta noche: las dos carreras contra MariSAD (p407) y el letrero «Sick!» de Winter Horrorland (p381).

## 2. Solo se puede confirmar jugando o mirando

1. Transición del castillo al danmaku, sin cortes (p80).
2. Muerte de las jefas y paso entre cartas, al lado de los de Touhou (p84).
3. Amuletos que persiguen, misiles y bombas de Reimu y Marisa (p85). **Los documentos no dicen lo mismo**: la nota del Word (p86) dice que no se pudieron comprobar con el original; `specs/danmaku.md` dice que salen de Touhou 7, 10 y 11.
4. Los catorce fondos de danmaku (p88): son catorce dibujos distintos; que se parezcan al escenario de cada jefa hay que verlo.
5. Los game over de Sonic.exe, uno a uno y con el reintentar (p332 y p386).
6. Fluidez de Heatwave cuando sube Mettaton, y la pantalla a oscuras (p211).
7. Mario Sing: colocación de todo (p227).
8. Found You: la cámara cerca del minuto 4 (p247).
9. Fate y Gotta Go: el fallo de imagen del principio y el brazo de Lord X (p384).
10. Cornered: si el medio segundo de aviso le basta (p244).
11. Retry Now: si da tiempo a reaccionar a las notas escondidas (p190).
12. Birdbrain: los pájaros, por delante de las flechas (p172).
13. Overhead: el puente entero en el mapa (p184).
14. Flowering Night: los cuchillos, el parón y el sonido al reintentar (p356).
15. Happy Ending: que se mueva quien canta, sobre todo de 0:21 a 0:26 (p377).
16. Winter Horrorland: el reposo de BF (p380).
17. Las de Friday Night Dustin', Pibby, Akage, Unbeatable y Choma, frente a sus mods (28/12).
18. La cámara de las plataformas en los bordes del nivel (p21).
19. La pelea contra MariSAD: dificultad, sonidos y espacio (p408 a p413).
20. El encuentro de los dibujos de W14, entero.
21. El cuadro de cada mecánica: que no tape lo que viene (p14).
22. La dificultad media en la lista de niveles, sobre todo en la de W1, que es la más larga (p16).
23. Raymond al irse: que el cuadro tape siempre el corte (p77).
24. `OfferingBox.exe` y las travesuras, en un PC de verdad.
25. El volumen y el carácter de los sonidos nuevos: estrella, tienda, trueno, palmada y hojas de dibujo.

## 3. Comprobado y bien

### Mapa y menús
- Dificultad media por mundo (p16): `OverworldData.hx:1734`, `LevelListSubState.hx:193`, `WorldMapSubState.hx:754`.
- Tuberías grises, solo con el castillo final (p37): los catorce mundos de `overworlds/*.json`.
- Sonido de estrella (p39): `OverworldState.hx:3742`.
- Rocas en W0 hasta que llega la tienda de Gaster (p42): `GasterArrives.hx:30`, `:61-72`.
- Puente de Overhead con el pilar entero (p184): `OverworldState.hx:3250`.
- Overhead, nodo rojo que abre Su Vecindad (p180): `world1x.json`, `x1-2` y su camino.
- Retry Now, nodo rojo (p190): `world1x.json`, `x1-3`.
- PLATFORMING en el menú principal, y castillo amarillo en orden menú, nivel y canción (p192): `MainMenuState.hx:36`, `OverworldState.hx:5140-5156`.
- El mapa se recorre entero: `world_graph.py`, 257 nodos, 151 niveles y 20 nodos rojos, todos con secreto; cuatro partidas al azar acaban.
- Río de W3 a W6 con todas las estrellas de una orilla: `world3.json` `w3-3` y `world6.json` `w6-5` (`secretUnlocks`).
- Al abrirse un camino, la cámara se queda con BF: `OverworldState.hx:2788`.
- Cuadro amarillo en los mundos del mapa principal: `WorldMapSubState.hx:358`, `WorldPicture.hx:121`.
- 18 pistas de tenderos, también para los secretos nuevos: `overworld_hints.json`.
- W13 con dos músicas: `WorldFire.hx:46`.
- Trueno de W14, siempre el mismo (p411): `MapStorm.hx:62`.

### Misiones, logros, cartas y objetos
- Misiones de llevar carta quitadas en Weathergirl, Promenade y Vamp (p46): `world1.json` y `world2.json`.
- Un fallo de ESPACIO en Vivacious (él lo apuntó en Violent, pero la misión era de esta), la de no fallar de Cat Patella ya no mira el alma, 13 fallos en Space Girl y un golpe en The Uprising (p137, p161, p168, p195): `world2.json` `w2-5`, `world3.json` `w3-3` y `w3-6`, `world1x.json` `x1-4`.
- Heatwave sin la misión de la carta roja (p211): `world4.json`.
- Primeros logros de 5 y 6 teclas, dibujo y alma, y dificultades 7 a 10 (p48; ver la fila 2): `Achievements.hx:43-50`, `PlayState.hx:5397`.
- Logro de conocer a Raymond, con su dibujo centrado (p49): `images/achievements/raymond_met.png`.
- 106 logros, todos con imagen: `build_achievements.py --comprobar`.
- Eraser y Old Ring no cuentan para las estrellas (p60-62): `PlayState.hx:226-229`, `:4566`.
- Café y Task Manager ayudan con las estrellas: `PlayState.hx:2090`.
- Ofrendas: 20 % de fallo y 0 con objetos únicos, avisando (p17): `Curses.hx:34`, `:83`; `game_lines.json`, `offer_ask` y `offer_item`.
- Nunca la misma maldición dos veces seguidas: `Curses.hx:178`.
- Carta verde en Chocolate Milk (p104): `ChocolateMilkStage.hx:188`, `:242`, `:267`, `:270`.
- Carta azul en Abandoned: `WetWorldStage.hx:341`. Morada en Broken Reality: `BrokenRealityStage.hx:1144`.
- Skull en Ursed, Somari y Prey: `UrsedStage.hx:287`, `SomariStage.hx:439`, `PreyStage.hx:719`.
- Wind-up Key avisa donde no hace nada: `Items.hx:276-284`.
- Bite, un tercio menos por fallo: `OurpleStage.hx:148`.

### Raymond, almas e historia
- Una frase por cada castillo (p65): `raymond/script.json`, `castle_at_world1` a `castle_at_world14`.
- Su programa se cierra con la key card buena y no se abre dos veces (p70, p73): `RaymondState.hx:636`, `OfferingBox.hx:58`.
- Frases corregidas (p71, p75): `script.json`, `after` y `castle_2`.
- Fumo enfadado, el original con cejas (p72): `art/raymond/fumos/angry.jpg`.
- Sale en cada arranque, la música calla al salir y la bola de Touhou al cargar (p76): `Raymond.hx:178`, `ExitSubState.hx:112`, `RaymondState.hx:1048`.
- Se va antes que su cuadro (p77): `RaymondState.hx:406`, `RaymondInterrupt.hx:97`, `FileChatState.hx:114`.
- Idiomas en OPTIONS y su negativa, con Toby Fox (p32, p33): `LanguageSubState.hx:85`, `script.json`, `lang_first`.
- Nombres prohibidos de los cinco (su nota): `Raymond.hx:342`.
- Variantes de `curse_help`, una al azar (su nota): `RaymondCastles.hx:116`, `:138`.
- `event_cherry` y `event_dress`, como los pidió: `game_lines.json`.
- Notas de las almas en canciones difíciles y sin tono de poema (p51, p52): `overworlds/*.json` y `codes.json`.
- Diálogo propio de W13 sin incendio (p334): `script.json`, `world_fire_isle`.
- Finales con varios textos por imagen, el bueno mudo y el logro al empezar los créditos: `script.json`, `ending1` a `ending5`; `RaymondFinaleState.hx:728`, `:842`.
- Créditos enteros la primera vez y con «???» lo no visto (ver la fila 3): `StaffRollState.hx:109`, `:260-300`.
- Travesuras en W5, W12 y W14: `Mischief.hx:12-14`. Precios un 25 % más caros: `CharacterFiles.hx:25`.
- Infemme: en bucle, salvo ofrecer, asentir y otras tres: `FemmeSkin.hx:32`.
- Encuentro de W14: 40 estrellas por fallo y 90 %: `DrawingShowState.hx:58-59`. Autor del público, citado: `staff_roll.json`.
- Ninguna escena revisada por él ha cambiado fuera de la página: `dialogos.py --comprobar`. Sus cinco fallos son de textos de esta noche.

### Danmaku
- Mosaico y fundido hasta elegir personaje (p80): `OverworldState.hx:5261`, `DanmakuSelectState.hx:108`.
- Música de la jefa con su segunda frase (p81): `DanmakuState.hx:3073`.
- Avisos con piezas de Touhou (p83): `DanmakuState.hx:2822`.
- Muerte de la jefa con deriva, hojas, aros y estallido (p84): `DanmakuState.hx:2739`.
- Velocidad de Reimu y Marisa, la de Touhou 11 a escala (p85): `DmPlayer.hx:75`, `:90`.
- Master Spark con dibujo de Touhou (p87): `DanmakuState.hx:164`, `:993`.
- Catorce fondos distintos (p88): `images/danmaku/fields/castle1` a `castle14`.
- Trajes de GPT en las tiendas (p41): `ShopSkin.hx:240`. Sin el ajuste «Danmaku Sprites»: cero resultados.

### Plataformas
- Sus siete niveles, idénticos byte a byte a la copia del 28/12 (p13).
- Cuadro la primera vez de cada mecánica (p14): `PlatformLearn.hx:50`. Agacharse va sin cuadro a propósito.
- Trajes de MariSAD, su piel y sin borde azul (p19, p22 a p24): `PlatformState.hx:2401`, `images/platform/marisad_*.png`.
- Comentario de Raymond si se conocen en Hakurei II (p25): `PlatformRace.hx:271`.
- Cámara con tope en los bordes (p21): `PlatformCamera.hx`, `fence`.
- Raymond aparece y luego BF frena: `PlatformEvent.hx:156-158`. Suceso en The Uprising (p194): `uprising.json`, `event`.
- World of Chaos: el puente se rompe y debajo no hay nada hasta muy abajo (p396): `chaos.json`.
- Pelea: diez pisotones, tres corazones y sonidos de Mario y de Touhou (p408 a p413): `PlatformBoss.hx:109-110`, `PlatformDuel.hx:370-378`.
- Cataclysm pide el interruptor negro: `cataclysm.json`, `PlatformState.hx:1661`.
- Música elegida por él: `docs/specs/platforming.md:371-380`. Aquí solo he mirado la tabla, no los archivos.

### Canciones
- Dificultades: las 161 del Word coinciden con `freeplay.json`, menos las seis que cambió esta noche.
- «DRAW!», nota mínima y golpe de las hojas (p54, p55): `SketchPages.hx:18-20`, `:74`. Sin cursor de lápiz: `SketchSheet.hx:175`.
- Portadas de Too Slow y Hellbent (p56): `images/freeplay/songs/`.
- Tutorial STAR POWER con Raymond de SMW, si ya se la conoce (p125): `OverworldTutorialSubState.hx:255-267`.
- Murder Drones, game over centrado en las tres (p120): `FunkyMurderStage.hx:71`; las tres heredan de ahí.
- World Is Mine da el Super Mushroom (p108): `world1.json`, `w1-6`. Promenade, combo de 100 (p133): `world2.json`.
- Bikini Horrors: presentaciones que se saltan y rótulo de siempre (p135): `EpisodeIntro.hx`, `BikiniStage.hx:162`.
- Doki Doki: papelera en las cuatro mixes (p144, p148): `DDTOStage.hx:409` y sus charts. Sin Practice Mode en su pausa: `DDTOPauseSubState.hx:11`.
- Glitcher 2026: BF recupera el filtro (p153): `HexStage.hx:57-59`.
- Cutie Mew Mew Magic: notas largas rectas y game over (p156, p158): `MewMods.hx:274`, `MewCutieStage.hx:102`.
- Machine Love, diez captchas (p165): `MachineLoveStage.hx:19`.
- Birdbrain, pájaros por delante (p172): `BirdBrainStage.hx:108-126`.
- Su Vecindad, game over centrado (p178): `GameOverSubstate.hx:118`.
- Overhead y su remix: se esquiva, 65 % y barras negras (p182, p187): `W14Extras.hx:117-170`.
- Retry Now, notas escondidas con más tiempo (p190): `WXExtras.hx:23-25`.
- Atrocity: alarma de Last Course y game over de Cat Patella (p199): `AtrocityStage.hx:54`.
- Rot for Clout, doce avisos editables (p206, p207): `rot_notices.json`.
- Heatwave, sin tiras de fuego (p211): `dustin-heatwave.frag:33`, `dustin-waterDistortion.frag:28`. El alma sí quita vida jugando; con el bot no, a propósito: `HeatwaveStage.hx:1470`.
- Gospel, llamas de los bordes (p216): `BorderFlames.hx`. Paranoia, caparazones (p219): `ParanoiaStage.hx:217-222`.
- Mario Sing: cámara a quien habla y su game over (p227): `SomariStage.hx:91`, `:345`.
- Fight or Flight, 1,4 veces la cura del mod (p238 a p240): `FightOrFlightStage.hx:306`.
- Cornered, flechas amarillas medio segundo antes (p244): `CorneredStage.hx:43`.
- Found You: cámara abierta y marco en la barra (p247): `NCDStage.hx:52-56`, `:133`.
- Game over propios en Fate, Gotta Go, Yourself, Hellbent y las demás de Sonic.exe (p332, p386): `GameOverSubstate.custom` en cada escenario.
- Flowering Night: cuchillos lanzados, parón y reintentar (p356): `SakuyaNotes.hx:417-464`, `TouhouStage.hx:64`, `:131`.
- Star Road: misiones, espejo y dúo (p367): `StarRoadExtras.hx:15`, `:117`.
- Yourself: el reflejo se va antes de la segunda fase (p370): `events.json` a los 173,4 s, `YourselfStage.hx:428`.
- Iconos de Dad Battle y Winter Horrorland (p374, p380): `AnimaniaStage.hx:257-258`. Reposo de BF cada pulso (p380): `AnimaniaStage.hx:146-152`.
- Happy Ending: se mueven los dos, y GF es la de All-Stars (p377): `HappyEndingStage.hx:197-206`, `happy-ending-hard.json`.
- Fate - Gotta Go: secreto, dificultad 6 u 8 y Raymond que se acuerda (p383, p386; ver la fila 3): `SecondSong.hx`, `FateStage.hx:1010`.
- Fate: bordes de color y ataque de Lord X (p384): `FateStage.hx:409`, `:1100`.
- Vídeos de muerte en las 43 de Vocaloid (ver la fila 7): `VocaloidGameOver.hx:22-26`.
- Paso fijo quitado solo en las de Friday Night Dustin': `DustinStage.hx:283-284`, `:2064`.
- BF canta a ratos con sus otras poses en 14 canciones: `alt_phrases.json`.
- Teclas de prueba CTRL + R, T, Y, U e I: `TestKeys.hx:45-47`. Hay que quitarlas al final.
- Anillos con palmada fuerte: `SpaceNotes.hx:49`, `:185`. Vocaloid, sin las flechas M1KU: cero resultados.
- Sonidos de `overworld`, `platform`, `danmaku`, `raymond` y `gaster_shop`: 234, ninguno mal cortado (`check_sounds.py`).

Las rocas de W4 que tapan la casa fantasma (p223) están como antes porque él mismo lo revirtió el 27/12. «W1 danmaku (revisar)» (p122) es una nota suya, sin nada que corregir.
