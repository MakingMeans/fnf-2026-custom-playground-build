# Pendientes

Lo que falta o está aparcado. **No empezar nada de aquí por iniciativa propia**: esperar a que el usuario lo pida.
Al cerrar algo, borrarlo de aquí y anotarlo en `CHANGELOG.md`.

## Antes de dar el juego por acabado

- **Quitar las teclas de prueba** (CTRL + R, T, Y, U e I): `source/backend/TestKeys.hx` y donde lo nombran PlayState, OverworldState y OverworldData. Son solo para que él pruebe (27/12/2026).

## Lo que va a dar él

- **La bola de fuego de SMW** (27/12/2026), si quiere cambiar la de la flor de MariSAD: hoy es la bola naranja de los fuegos artificiales. Va en `marisad` de `tools/build_platform_art.py`.

## Pendiente de la prueba del usuario

- **Su página de decisiones**: `docs/DECISIONES_30-12.html` (sustituye a `MAQUETAS_30-12.html`). La batalla de You Are, los códigos de Twitter y lo que seguía abierto no se programan hasta que conteste.
- **La cuarta tanda del 30/12/2026** (pedidos 351 a 368), en la release de las 15:55. **A mano y con sonido:**
  - **Morir en un danmaku**: que se sienta como en Touhou 11. La bomba salvadora tiene ahora 8 fotogramas (0,13 s; antes 0,15), y ya no sale el anillo blanco ni el parpadeo rápido del final (`docs/specs/danmaku.md`).
  - **Ievan Polkka y su remix**: el anillo de la tecla del medio. **Too Slow**: la pantalla partida de 3:21 y 3:26, con Sonic.exe a la izquierda y BF a la derecha. **Yourself**, sobre 1:57 a 2:07: BF, más centrado.
  - **Prey** (y Somari, Hakurei II, SteamUnlocked o Ursed) con Curse of the Injured: el tajo quita la mitad del contador.
  - **El tema de W5** al entrar, y las otras músicas que tardaban: W2X, el Star Road, W1X y W13.
- **La tercera tanda del 30/12/2026** (pedidos 327 a 350), en la release de las 15:55. **A mano y con sonido:**
  - **Los trajes del danmaku**: uno de cada clase; sobre todo, el de más tiempo para la bomba (Reimu verde, Marisa morada): si 0,6 s con el aro dan para reaccionar.
  - **Los danmakus sin bombas**: si con los tiempos nuevos se ganan todas las cartas.
  - **Lo último del final bueno** (MariSAD y Buggy, tras los créditos) y los tres finales con trampa: `raymond-escenas.bat`. Las frases son de ejemplo.
  - **Los avisos antes de los vídeos**: Pool-Parti, Demise, Abandoned y Winter Horrorland.
  - **Abandoned** con Luigi quitando vida, y **Hito Mania** con la barra verde.
  - **En 2027**: comparar las diez de Friday Night Dustin' con la velocidad de antes (`tools/bat/dustin-comparar.bat`; `herramientas.bat`, 16).
- **Sus correcciones del 30/12/2026** (`docs/PLAN_CORRECCIONES_2026-12-30.md`; pedidos 300 a 326), en la release de las 15:55. **A mano y con sonido:**
  - **Unbeatable, el último minuto**: si da tiempo a leer a Raymond mientras se toca, si el drenaje y los diez patos de más aprietan lo justo (con el bot no se nota), y las interferencias. Repetirla para ver otra frase. Las cinco tandas de frases son de ejemplo (`dialogos.bat`).
  - **El código del final, con el exe delante**: pegar en el juego y mirar la página; escribir en la página y mirar el juego; un código mal puesto; y que el juego vuelva a su sitio al cerrarse el exe. En su pantalla, si caben los dos.
  - **Las dos músicas nuevas** de Raymond (después de Broken Reality y después de Unbeatable): no se han oído, solo medido.
  - **Lo que ahora entra con transición**: Rempalago (candados), Machine Love, Mesmerizer, Lore, Blackened, Atrocity, Split Dance y cualquier canción con bloques «!». Ninguna ventana de acierto ha cambiado.
  - De la primera tanda: el desfile de W14 (el fogonazo entre rivales), una ofrenda común y una legendaria, entrar maldito en Unbeatable, llegar al final sin haber conocido a los cuatro tenderos, Demise y Triple Trouble con sus misiones nuevas.
- **El superplan del 30/12/2026** (`docs/PLAN_SUPER_2026-12-29.md`; pedido a pedido, en `docs/LISTA_DE_PEDIDOS.md`). **A mano y con sonido, por orden:**
  - **Los avisos de mecánicas**: si molestan, si se leen bien y si sobra alguno. Salen siempre; en OPTIONS se pone que salgan solo la primera vez. Los tutoriales del mapa siguen saliendo una sola vez: que diga si también quiere que salgan siempre.
  - **Las barras de Toxic Gossip Train y Thermal Shock**: si aprietan lo justo (`W14Extras` y `W13Extras`, tres números cada una).
  - **Oír los 45 sonidos nuevos** de las mecánicas en sus canciones (no se han oído, solo medido), abrir una tienda (solo el último golpe, también la de Gaster en W0) y la risa de Buggy, más fuerte. Tres quedan algo flojos porque su original no da más: la mirilla que se abre, el P-Switch y la Super Mushroom.
  - **Castigos nuevos**: en Lore, cada cuerda sin dar quita media barra; en Blackened, cada mentira sin objetar, un 40 %; la tecla del medio, un 12 %.
  - **Choma**, en el mapa y en Freeplay: si se puede con la fase final. **Barnacles**: si da tiempo a esconderse. **Rempalago**: nueve pulsaciones de ESPACIO por candado. **Larping y Looping the Rooms**: si la tinta tapa demasiado. **Shotgun Shell**: si se oye el disparo.
  - **Chaos**: si con la tecla antes ya da tiempo (a los 20 s y a los 2:06). **Konton Boogie** y su remix: si se leen las azules y las naranjas. **Fantasy Girl 01**: las notas del medio. **The Uprising**: los dos ratos nuevos de alma. **Ochame Kinou**, entera, y su dificultad (3).
  - **Demise**, en el mapa: si da tiempo a cambiar de lado en los cuatro pisotones. **Epiphany (Lyrics)**: las notas de Markov. **Mesmerizer**: si da tiempo a leer las dos preguntas. **El teatro de MariSAD** (`raymond-escenas.bat`, `s1`): si la nota es justa.
  - **Sonic.exe**: en Fate, esquivar justo en el NOW (1:51, 1:55, 1:59, 2:04 y 2:07); You Can't Run de 0:15 a 0:25 y la risa de 2:19; Hellbent, el primer minuto y la estática de 1:35; reintentar una vez Too Slow y Triple Trouble. El icono de BF en Hellbent y Godspeed vuelve a ser el del mod y no el de Mario's Madness que se les puso el 26/12: que diga si lo prefiere así.
  - **Friday Night Dustin'**: la barra en Lore, Midnight o Dismantle; BF y GF nuevos en Termination. **Terminated**: si el negro al morir se queda. **Launch Sequence**: dejar `gameOver-pico.ogg` y `gameOverEnd-pico.ogg` en `D:/fnf-mods/`.
  - **Los catorce danmakus**: la dureza con sus manos (del 1 al 4 apenas bajan para el jugador de prueba), el volumen de los efectos, la charla de después de ganar y la oferta de Raymond tras cinco derrotas.
  - **Hakurei II**: tirar la bomba antes de tiempo y salvar una estrella con el deathbomb (0,3 s). **Mew 4 Mew** y **Meaner Mix**: si ya da tiempo a leer. **Cataclysm**: la velocidad nueva. **Future Sound**: las palmas. **Night of Nights (Classic)**: si 38 cuchillos son muchos.
  - **Mapa**: las estatuas de W13 encendiendo los ojos y las de W14; las cuatro llaves (la de Thermal Shock, de 2:14 a 2:55); las pistas con su «?» en el mapa (M); insistir con una pista en cada tienda; los cinco eventos que ahora hablan, y volver a la casa de W1 con la carta negra.
  - **Plataformas**: Raymond tirándose al foso en Hakurei II, el cartel de Cataclysm, World of Chaos después del puente (la repetición grabada no llega) y los dibujos de fondo en la pelea contra MariSAD (cinco de sus ocho cartas no se han visto en captura; usan el mismo código que las otras tres). **SteamUnlocked** en la lista de niveles: su icono nuevo, sin ver.
  - **Objetos**: el sonido del Lemon al hacerle clic; los ocho charts de 4 teclas; la Tarnished Oil y las Cat Ears, si se notan; llevar un key item a su dueño y usarlo; los precios. El P-Switch cuesta 350 y en Scarlet puede dar 2120 EXP (`Items.P_SWITCH_EXP`).
  - **Raymond, en su PC**: el icono en la barra de tareas después de un final, el fondo de pantalla al caer del puente de W12, y escribir el código en `OfferingBox.exe` antes de Unbeatable.
  - Que decida: con el **Rosary** en uso las maldiciones no hacen nada, pero Broken Reality sigue tratándole como maldito y lleva al final secreto (`RaymondFinale.cursedAt`; sería añadir `&& !Curses.quiet()`).
  - Que decida: las llaves escondidas también se guardan ganando la canción en Freeplay, sin practice ni bot, como siempre; la estrella la da después el nodo. Y quien ya había ganado World Is Mine en su nodo la conserva en Freeplay sin el código (lo puse yo, para que nadie pierda nada).
  - Si él quiere: borrar los pinchos de Konton Boogie (`w9/spike`), que ya no se usan.
  - Que decida: dejar pasar entera una nota larga ya no sube las barras de Toxic Gossip Train ni de Thermal Shock (no es un fallo, suyo del 24/12). En **Hito Mania** (batería), **Ego Renegade Boy**, **Ballistic** (mecha) y **Fight or Flight** (miedo) sigue contando como un fallo, como él lo dejó «por ahora».
- **La noche del 29/12/2026** (`docs/PLAN_NOCHE_2026-12-29.md`), vista en capturas y vídeos. **A mano y con sonido:**
  - **Mario's Madness, Gorefield y Bikini Horrors**: cómo se sienten al tocar; las largas ya no se pierden al soltarlas, y un fallo quita lo del mod. Paranoia, de 1:44 a 2:16.
  - **Worship, Zavodila y Gospel**: si las barras y el gris entran donde quiere (`MFMStage`, mapa `CINEMA`). **Dismantle**: si el movimiento de las flechas es lo bastante ligero.
  - **Las carreras contra MariSAD** (`plataformas.bat` 20 y 14) y su menú de trajes.
  - **Los cinco objetos nuevos, las tiendas y la carta sin pegas** de Freeplay; las 13 frases nuevas de los tenderos son de ejemplo.
  - **Las maldiciones**: que caiga una en cada castillo desde el cuarto, y el robo de la carta en el siguiente, porque el séptimo ya lo pasó sin robo.
  - **Wallpaper Engine**: que se pare al cambiar Raymond el fondo y vuelva con `UNDO_EVERYTHING.bat`. No se ha probado en su PC.
  - **La guía de objetos** de `OfferingBox.exe`; sus textos, de ejemplo, en `dialogos.bat`.
- **El mapa de la noche del 29/12/2026** (`docs/specs/worlds.md`, `world-graph.md`). A mano: los siete nodos rojos nuevos y el camino secreto que abre cada uno con todas sus estrellas; Hellbent en el Star Road y Fate - Gotta Go en la isla de W13, con el diálogo de Raymond entre las dos y el fuego de la isla;
  Choma en W2X; las notas de error de Override (25 %) y las de Monitoring (la mitad de la vida); las 6 teclas de Butcher Vanity desde los 130 s y Scarlet con cuatro. Al abrir su partida, lo ganado en Hellbent y en Fate se ha ido con su canción, y los caminos que ya tuviera abiertos siguen abiertos.
- **Si él quiere**: pistas de los tenderos para los siete secretos nuevos; hoy no hay ninguna (`overworld_hints.json`).
- **Las canciones repasadas con el mod delante** (29/12/2026). Morir y reintentar en Fate, Hellbent, Too Slow, Yourself (segunda mitad), Endless, Unbeatable y Suffering Siblings; Akage entera (la cámara es bastante distinta); los subtítulos y las teles de Winter Horrorland; el marcador de Dad Battle.
- **Que decida, de esas canciones** (29/12/2026): Finn a bloques en Suffering Siblings desde 3:34, que es así en el mod.
- **Friday Night Dustin'** (29/12/2026): Broken Reality entera; si se siente como la del mod, las otras nueve van igual. Lo que notará: un fallo suelto quita la mitad que antes, y soltar una larga a la mitad quita más. Las misiones de precisión de Perseverance (90 %), Kinemorto (82 %) y Bonetravaganza (85 %) cuestan algo más. Decide él, si quiere: el brillo del salón rojo de Broken Reality y los 17 vídeos de historia del mod, que no están.
- **Los textos de los finales** (28/12/2026): las segundas frases de cada imagen son de ejemplo. Se cambian, se añaden y se quitan en `dialogos.bat`, «Los finales». De paso, mirar en los créditos los mundos sin ver y, en el mapa, el cuadro amarillo.
- **El teatro de MariSAD, en W14** (28/12/2026; `docs/specs/drawing-show.md`; `raymond-escenas.bat`, `s1` a `s6`, o `eventos.bat teatro`). A mano, con ratón y con mando: si la nota nueva es justa (90 % o más, sin perder estrellas; por debajo, de diez a cuarenta) y si el tiempo de cada dibujo da. Lo elegí yo y se puede cambiar: ganar no da premio ni estrella, salir desde la pausa devuelve a Ballistic, sin cartas, objetos ni maldiciones, un 50 % más de tiempo con mando, y perder ahí también da el logro Last Drop. Los textos, de ejemplo. Falta el autor de *CACO_PHONY*, para los créditos.
- **Las hojas de dibujo con el lápiz fino** (28/12/2026): si en las canciones cuesta demasiado o poco (`NEAR` y `FAR` en `SketchSheet.hx`).
- **Si él quiere**: pasar a MariSAD, Marisa y Raymond de las plataformas a las hojas limpias que pasó (`art/platform_source/hartflip/`); las de hoy vienen de una imagen comprimida.
- **La pelea contra MariSAD, nueva** (28/12/2026 por la tarde; `plataformas.bat` 21 y 8). A mano y con sonido: si con la cámara quieta se ve todo cómodo; si los dos Master Spark que funcionan avisan con tiempo; si el corte de la música y la avería del último quedan bien; si el retrato molesta. Y los textos nuevos de Raymond y MariSAD y los nombres de carta, de ejemplo, en `dialogos.bat`.
- **Las llaves de las carreras contra MariSAD** (28/12/2026): si se entiende que hay que cogerla, si la espera ante la puerta (0,7 s) no corta la carrera, y si está bien que la puerta que abre ella te quede abierta. Y **el trueno de W14**, siempre el de Super Mario World.
- **Cornered** (28/12/2026): si las flechas amarillas de Undyne avisan ya con tiempo (0,5 s antes de tocarlas; en el mod, 0,34 s).
- **La noche del 28/12/2026** (`docs/PLAN_NOCHE_2026-12-28.md`), vista en capturas. **A mano y con sonido:**
  - **Yourself**: que las grietas del espejo se vean sin estorbar y que siete fallos sean los justos para romperlo. **Happy Ending**: si las notas doradas se distinguen bien.
  - **Las ocho misiones nuevas del Star Road** (nodos 1 a 4): los números los propuse yo.
  - **Fate - Gotta Go**: el secreto antes y después de llegar a la segunda, y lo que dice Raymond al cerrar a mitad, al perder y al volver a ganar.
  - **Raymond al irse**: si ella y el cuadro van ahora bien de tiempo (0,25 s y 0,1 s después; `RaymondState`).
  - **Ofrendas** con un objeto único: que quede claro que no vuelve.
  - **Fondos de los danmakus**: los once nuevos (EXTRAS). Se rehacen de uno en uno con `tools/danmaku_fields.py`.
  - **OPTIONS → Language**, con Raymond ya conocida.
  - **Sus textos** nuevos, de ejemplo, en `dialogos.bat`: «Lo que dice de cada castillo», «Entre Fate y Gotta Go», la segunda versión de «El incendio de W13», los idiomas, las ocho pistas y las dos notas de almas.
- **Castillos y Black Switch nuevos (28/12/2026)**, probados por el buscador y, a trozos o enteros, por los jugadores de prueba (`docs/PRUEBAS_NOCHE_2026-12-28.md`). **A mano** (`plataformas.bat` 9 a 12, 8 y 21):
  - Si las salas se sienten vivas y se corre a gusto, y si la dificultad sube bien de una a otra.
  - Las carreras (20, 14 y 15): si MariSAD tropieza de forma creíble y se le puede ganar sin ir perfecto (los sitios, `slips` en `build_platform_levels.py`; cuántos y cuánto aturde, en `marisa.py`).
  - La pelea (21): la sala de 16 columnas y el interruptor en sus manos; que al vencerla se abra y se pise el botón. Desde el 28/12 son **diez pisotones** con tres corazones: si se hace larga o dura, subir los corazones o bajar a ocho (`PlatformBoss.HEARTS` y `LIFE`).
  - El puente (23 en `plataformas.bat`): el pisotón, si la puerta se ve bien al frente y si la torre tiene la dificultad que quería. **La frase de Raymond sigue diciendo que lo va a cortar** («Corta el puente», en `dialogos.bat`): es texto suyo, sin tocar.
  - El incendio (22): si la huida es lo bastante larga y no hay que esperar en ningún sitio.
  - Lo que él vio el 28/12 (colinas invisibles en los castillos; la pelea sin diálogo y con paredes invisibles al llegar corriendo), arreglado y **sin ver en el juego**.
  - Cerrar y abrir `niveles.bat` para que coja los topes nuevos.
  - **Su W10**: morir en el primer punto de control y volver a coger carrera en la loma, que es corta, para llegar al segundo círculo. Es lo único suyo que no se ha probado (28/12/2026); se pasa entero sin morir.
- **Plataformas, lo que pidió el 27/12 por la noche** (`docs/specs/platforming.md`). A mano, con el mando o el teclado:
  - Si el **borde verde** del salto extra se ve bien en todos los fondos, o lo prefiere azul (`PlatformRim.hx`, los dos colores de arriba).
  - La **carrera guardada**: darse la vuelta a toda carrera y saltar en la pared. Dura medio segundo (`KEEP`) y vuelve a 64 por paso (`REGAIN`), los dos en `PlatformWorld.hx`: si se siente corto o resbaladizo, se cambia ahí.
  - El **bloque con flecha** (W10, W4...): si los 6 píxeles de margen (`SNUG`) son los justos. Ahora, empujado contra un suelo o un techo, se desliza en vez de romperse: mirar que ningún sitio de sus niveles se vuelva demasiado fácil.
  - La carrera contra **MariSAD**, regrabada con las físicas nuevas (`plataformas.bat` 20 y 14): si sigue igual de ganable.
- **Happy Ending** (27/12/2026; Star Road 3, y Freeplay, Extras): jugarla; solo probada con el bot. Su portada es la del mod, con un cartel en chino («feliz primer aniversario»): decir si se cambia.
- **Dad Battle y Winter Horrorland** (27/12/2026; Star Road 2 y 4, y Freeplay): jugarlas a mano, solo están probadas con el bot. En *Dad Battle*, si
  las notas del padre quitan demasiada vida y si las flechas que se balancean se leen bien. En *Winter*, la entrada (ESPACIO para saltarla), la tecla
  de esquivar en la cuenta, la media barra y el game over. Dificultades: 8 y 5 (decididas por él, 28/12).

- **Repasar el Star Road y cómo queda todo el mapa (27/12/2026)**: `tools/bat/mapa.bat` (o `herramientas.bat`, 15) abre la página con todo dibujado, cuándo se abre cada cosa y un hueco para notas, que se copian y se pegan en el chat. Para andarlo en el juego sin tocar su partida, `eventos.bat`.
- **Lo que apuntó de W4, corregido el 27/12/2026** (sus palabras, en su Word):
  - **Atrocity**: morir una vez (game over de Cat Patella) y reintentar.
  - **Rot for Clout**: cambiar los avisos en `dialogos.bat`, «Avisos del móvil».
  - **Heatwave**: si va bien jugando desde que sale Mettaton (medido sin tope a 1080p, la batalla pasó de 113 a 156 FPS), y la pantalla a oscuras. Que tarde en subir es del mod. El alma sí recibe golpes sin el bot.
  - **Gospel**: que no queden líneas alrededor de las llamas.
  - **Paranoia**: el caparazón de tubería a tubería, la señal roja y si da tiempo a esquivar.
- **Las seis hojas de dibujo nuevas y sus sonidos (27/12/2026)**: Weathergirl, Teto the 31st, Ievan BF Mix y Terminated. A mano y con sonido: el de dibujar, que suena solo mientras se traza.
- **MariSAD (27/12/2026)**: `plataformas.bat` 20 (se presenta en The Uprising), 14 (Hakurei II) y 21 (la pelea del Black Switch), o `eventos.bat`, `uprising` y `negro`. **A mano y con sonido:**
  - Si la pelea es fácil o difícil para él, y si se entiende cada aviso. Lo que dura cada cosa está arriba del todo en `PlatformBoss.hx`.
  - Las dos carreras: en The Uprising le saca unos seis segundos a quien no falle.
  - Lo que dicen ella y Raymond, en `dialogos.bat` (son de ejemplo).
- **Sus pruebas de W1 a W3 y W1X (27/12/2026, `docs/PLAN_RELEASE_W1_W1X.md`)**, vistas en capturas. **A mano y con sonido:**
  - **Bikini Horrors**: la presentación, saltarla y que la canción entre bien después. **Glitcher 2026**, la luz de BF. **Cutie**, las flechas largas y el game over. **Su Vecindad**, el game over.
  - **Overhead y su Erect**: si el aviso da tiempo, si −65 % es justo y si la cámara ayuda o marea (`SpaceAttacks.peek`).
  - **Danmaku**: la transición de ida y de vuelta, la muerte de la jefa, el brillo del Master Spark, la fluidez en esos dos momentos (no medida) y si con las velocidades de Touhou 11 sigue costando lo mismo.
  - **Sonidos del mapa**: misión cumplida y tienda abierta. Y la despedida de Raymond, en silencio.

- **Los catorce danmakus, rehechos al estilo Touhou (27/12/2026)**: vistos en capturas y con el bot. **A mano:** si cada castillo cuesta lo justo (todos en Normal), si alguna carta aburre o agobia, y si los diálogos y los nombres de carta le gustan
  (se cambian en `assets/shared/data/danmaku/castleN.json`).
- **Star Road (27/12/2026)**: visto en capturas. **A mano:** entrar por las cinco puntas (W2X dos, W1X, W12 y W9), que cada una abra solo su camino, ganar los cinco nodos, el paso de Fate a Gotta Go con Raymond (y que perder en Gotta Go repita solo esa) y subir a la montaña con todas las estrellas del nodo 5; que las estrellas de W2X, W1X y W12 salgan con todas las de su canción; y la música.
- **Tubería naranja de W4 a W1X (27/12/2026)**: ganar todas las estrellas de Crucify, ir a la izquierda entre las rocas y salir en la isla roja de W1X; de ahí, a nado a W8. Y la liana de Overhead al islote de la estrella.
- **Yourself, Fate y Gotta Go (27/12/2026)**: con el bot y comparadas con vídeos del mod. **A mano y con sonido:** en Fate, si el NOW da tiempo; en Gotta Go, el cuelgue de la mitad (imagen y música a la vez) y las notas falsas; en Yourself, las flechas que cambian de lado en los focos; y los tres game over. Dificultades, propuestas: 2, 3 y 5.
- **Disparos y bombas de Reimu y Marisa (27/12/2026)**: vistos en capturas y con el bot. **A mano:** si se sienten como en Touhou, si con FOCUS se nota la diferencia y si las estrellas y los orbes tapan demasiado.
- **Movimiento y daño de las dos, y mecánicas de las jefas (27/12/2026)**: vistos en capturas y con el bot. **A mano:** si el tiempo parado de Sakuya, la cámara lenta de Youmu y la helada de Cirno dejan reaccionar; si la carta de aguantar de Yuyuko (castillo 11) dura lo justo;
  si el tirón de Utsuho se nota sin agobiar, las cuatro versiones de la última de Satori (una por jugable y disparo), si las pasadas de Aya (castillo 9, carta nueva) avisan a tiempo, y si el Last Spell de Kaguya (sin bombas, un golpe la acaba sin quitar vida) se entiende.
- **Sonido de estrella y alarma de Atrocity (27/12/2026)**: con sonido, si el de *Super Mario 64* queda bien de volumen y cuando se llenan varias estrellas seguidas.

- **Lo de la noche del 26 al 27/12/2026**, visto en capturas. **A mano:** bajar por las plataformas agachado y saltando, la tabla de los controles (la pone él desde su editor), las cartas en Freeplay (C) y las tres teclas de prueba.
- **Lo corregido de sus pruebas de la release (26/12/2026)**. **A mano:**
  - **`OfferingBox.exe`**: que se cierre al meter la key card y antes de la intro, que no se deje cerrar mientras ella la espera y que, abierto a mano sin motivo, dé el error (su texto es de ejemplo).
  - **Las hojas de dibujo**: el «DRAW!», repasar lo rojo con el ratón (y con mando), si el lápiz es bastante gordo, si le da tiempo y si la nota le parece justa.
- **Interruptor negro, programa de Raymond y travesuras (25/12/2026)**: probado en silencio y en carpetas de prueba; **nada de lo que toca el PC se ha probado de verdad**. Los textos son de ejemplo. **A mano:**
  - **El aviso del principio** y si las travesuras hacen gracia o cansan. Después, ejecutar `UNDO_EVERYTHING.bat` y ver que vuelven el fondo y el escritorio.
  - **Un antivirus** puede desconfiar de `OfferingBox.exe`: si lo aparta, el juego sigue con la página en el navegador.
  - **`SOUL`** en las seis canciones y las flechas negras de W3X: si 5 fallos es lo justo.
  - **El TASK KILLER entero**, con el programa abierto: los anillos, el tajo, Iron Blue y la tienda de W0.
  - **Mover y borrar los archivos** de los personajes con el Explorador, con el juego abierto y cerrado.
  - **La pantalla completa a la fuerza**: si molesta con dos pantallas.
  - **Cerrar el juego a mitad** de una canción, una tienda, una escena de Raymond o su final, y **tocar sus archivos** (escribir dentro, copiarla, tirar la carpeta): si hace gracia y si no se hace pesado. En `raymond-escenas.bat`, `x1` a `x9` y `d1` a `d13`.
  - **La voz lenta**: si queda bien donde la he dejado (48 frases).
- **Buggy, el incendio y las plataformas (25/12/2026, `docs/PLAN_BUGGY.md`)**: programado y probado en silencio, sin ventanas. Los textos son de ejemplo. **A mano y con sonido** (`eventos.bat`):
  - **Star Gamble** (`puente`, `buggy`): si Buggy roba lo justo, si las flechas marean y si se entiende GIVE UP?.
  - **Los doce niveles, rehechos el 26/12** (`boton`, `negro`, `muro`, `cataclysm`, `hakurei`; sueltos, `herramientas.bat`, 3): cámara, puertas con arriba, salto en la pared, las mecánicas de Celeste, si los saltos quedan justos, los puntos de control y el volumen de pasos y ambiente. Si «el piso que no se toca dos veces» es el suelo de tentáculos.
  - **Sus seis correcciones de las plataformas (26/12)**: la aparición de Raymond, las puertas, la bola de la pluma, el sonido del salto en la pared, y los pinchos, pilares y bloques con cara de W4, W10, The Uprising, Cataclysm y Hakurei II (`herramientas.bat`, 3): si son justos. Y **su editor**, `herramientas.bat`, 13.
  - **Tras su primer nivel (26/12)**: la cámara centrada y lejos (se ve bastante suelo por debajo de BF: es lo que pide tenerlo en el centro), si las monedas guían o sobran, su sonido, y si las teclas encima de BF se entienden y no molestan.
  - **El impulso de Celeste (26/12)** en el final de su W2: si el momento de saltar sale solo o cuesta, y si el vuelo largo hasta el bloque de la derecha queda a su gusto (`LIFT_SIDE` y `LIFT_UP`). Y el tictac, que solo suene al llegar.
  - **Su W4 (26/12)**: el tronco, bajar por la corriente con abajo y la pluma, que va al doble (World of Chaos y Hakurei II, que ya la usaban). Si se le va de las manos, `FLY_SPEED` y `FLY_ACCEL`.
  - **Los bordes de los niveles (26/12)**: que cerrados por arriba y por los lados se vean bien en todos, sobre todo en los de cielo abierto (W8, W9 y World of Chaos).
  - **Las burbujas en ocho direcciones (26/12)**, en W8: si da tiempo a apuntar en diagonal (`BUBBLE_HOLD`).
  - **Overhead Erect en nightmare (26/12)**: jugarla y confirmar su 9 «por ahora» (él). Lo-Fight Erect, jugada y lista.
  - **Sus decisiones del 26/12**: Broken Reality con la morada, Abandoned con la azul, Bite (un tercio menos por fallo), Teto the 31st con la naranja, y Ursed, Somari y Prey con la Skull. Probadas con capturas; ninguna jugada entera.
  - **La ofrenda contra las maldiciones (26/12)**: con sonido, si se entiende sola y si el 15 % de fallo es lo justo.
  - **El tiempo parado de Sakuya (26/12)** en Lunadial, Flowering Night, Night of Nights y la Classic: jugando sin bot, si cuatro cuchillos por reloj fallado es demasiado (`SakuyaNotes.KNIVES`; en la Classic quitan 0,4 en vez de 0,85), y si el reloj de Trick or Trouble se distingue bien.
  - **El incendio de W13** (`incendio`), el final maldito (`maldito`), el de rendirse y EXIT (`salir`).
  - **La palmada de los anillos** (Execution Clap, Future Sound y Fantasy Girl 01), **las flechas de siempre** en las canciones de Miku, **el temblor de W10** (`eventos.bat temblor`) y **el incendio camino de Hellbent** (`eventos.bat isla`).
  - **Los anillos** de la tecla del medio y **los trajes** de las tiendas: si le gustan, se borran los dibujos de antes (`images/w4/clap*`, `w9/clap*`, `w3x/hands*`).
- **Tiendas de uno en uno (25/12/2026)**: las 75 explicaciones de los objetos son de ejemplo; se cambian en `dialogos.bat`, cada una en su tienda («Al confirmar la compra»). Y si la opción elegida de Tetoling ya se distingue.
- **Danmaku, mapa y alma (25/12/2026)**: los sonidos y la música nuevos, si cada batalla de Raymond se repite bien, si los golpes al alma castigan lo justo y si se entiende el río de Cat Patella y Worship.
- **Viñetas de los finales**: todas dentro del juego, también la 26 (`good_silent`, 26/12). Falta su prueba a mano.
- **Raymond en los castillos de plataformas (26/12), programado en tres niveles de prueba** (`plataformas.bat`, 17, 18 y 19; `docs/specs/platforming.md`): el motor y las trampas (The Uprising), el incendio (Cataclysm) y el puente que se corta
  (World of Chaos). **Falta ponerlos en sus niveles** cuando los tenga (editor, «Lo que hace Raymond»), y con Cataclysm, repetir `check.py`. A mano: la velocidad del fuego, los 3 s de cada escena y las tres frases (de ejemplo).
- **La carrera contra Marisa (Hakurei II), hecha el 26/12**: probada sola y sin sonido. **A mano** (`plataformas.bat`, 14 y 15): si es justa (los descansos de ella, en `tools/platform_check/marisa.py`), si el tramo gusta, y las frases (son de ejemplo). Su voz, elegida: la de Badeline.
- **Plataformas, a mano (26/12 por la noche)**: cómo se siente la carrera, el resbalón y la caída; el ancho de las barras negras (`PlatformCamera.BAR`), el marcador y los fondos nuevos.
- **La tarde del 26/12 (arreglos de los testers, segundo disparo, cartas y objetos)**, a mano: el **derrape** de BF; **las agujas de Reimu y los misiles de Marisa** con sus cartas (*Evil-Sealing Circle*, *Stardust Reverie*), si pegan lo justo
  (izquierda y derecha en Outfit Select); **la barra de las siete canciones de vídeo**, más arriba; la tercera muerte en Killbind; y las cartas y objetos donde antes no valían (Triple Trouble con la marrón, Fatality con la Super Mushroom,
  la goma o el Old Ring con las naranjas de Gorefield que se escapan). Y **Buggy antes de Star Gamble**, con sonido: el vídeo la primera vez y, al repetirla, solo la risa.
- **Sus decisiones pendientes, en una página** (26/12, `.claude/decisiones/decisiones.html`, local; se rehace con `hacer.py`): cartas y objetos, canciones muy duras, las 200 estrellas, créditos por final, tres frases de Raymond (`banned_femme`, `banned_teto`, `banned_sponge`),
  su dibujo del salto y los dibujos del danmaku. Marca, copia y pega el texto; lo que no toque se queda como está. **No tocar nada de eso antes.**
- **Créditos largos, la primera vez enteros** (26/12): si se hacen largos (3:20) al no poder saltarlos.
- **Oír en su nivel las seis músicas nuevas de las plataformas** (W1, W4, W5, W8, W10 y el incendio de Cataclysm, 26/12): volumen y vuelta del bucle.
- **A mano, del 26/12**: la pantalla de carga (en el PC dura muy poco), el derrape al aparecer Raymond, el fuego de Cataclysm (velocidad y volumen) y las otras poses de BF en las trece canciones (`docs/SONG_PORTS.md`).
- **Pantallas de los finales**: con sus viñetas de Gemini desde el 26/12 (`f8` a `f11` y `f19` a `f22` de `raymond-escenas.bat`); falta su prueba, con sonido y el paso de Daisuki al lazo (`f12`).
- **Canciones, 26/12**: Cataclysm entre 347 y 361 (la caja del alma va ahora sobre el vídeo: dejarla, moverla o quitarla), los sonidos al morir de Cataclysm, Unbeatable, Blackened y Power Hour, y los colores de barra puestos a ojo (Whitty, Vamp, Yararara, Mark, Cirno de Perfect Math, Sol y el BF de Entity).
- **Códigos libres (26/12)**: ver KEYSKEYS, STEAM SALE y BEST MOVIE, por si no los quiere; y oír los vídeos, que nadie ha oído.
- **Mapa (26/12)**: que Raymond te eche jugando y ver la mudanza al volver a W0; abrir su tienda a pantalla completa en su PC; y si quiere de vuelta el retumbo del temblor en el incendio de W13.
- **Códigos en espera**: `docs/onHoldCodes.txt`. XMAS FINALE necesita que él baje el archivo; THINK MARK THINK y REMILIA?, otra imagen.

- **Almas, notas y finales (25/12/2026)**: con `raymond-escenas.bat`, `14` (las seis almas), `n1` a `n6` y `notas` (sus notas), `t1` a `t3` (las trampas de los finales malos) y `v1` a `v3` (la vuelta). Tras el final bueno (`f15`), RAYMOND espera en el nodo de Unbeatable, detrás de NORMAL.
  Los textos son de ejemplo.

- **La noche de pruebas** (25/12, `docs/PRUEBAS_NOCHE_2026-12-25.md`): cerrada. Las canciones obligatorias muy duras se quedan como están (él, 26/12).
  - **Los dos 1-Up de W1** (premio de Poems n' Thorns y de World Is Mine), nuevos: si le parecen bien como ayuda para Ursed y Bad Day.
  - **Cat Patella** (el 70 % de veneno): el probador no lo comprueba. Heatwave («3 golpes o menos»: jugando bien, 1 o 2), The Uprising (sin golpes al corazón) y el alma de Perseverance, comprobadas el 26/12: se pueden cumplir.
  - **Suffering Siblings, su V3, No Hero Remix, Silly Billy, Last Course y Hell Tequilla** son ahora más fáciles: las notas largas curan como en el mod.
  - **Gospel, No Hero Remix, Suffering Siblings (y V3), Endless US y Mario Sing**, suavizadas el 25/12: si ahora están en su punto. Mario Sing sigue siendo de fallar muy poco.
  - **Las 12 misiones de carta** (25/12): si alguna carta estorba demasiado en su canción (`docs/specs/worlds.md`).
  - **Termination**: ya se puede pasar limpia (había 38 notas malas imposibles de evitar). Ver si la dificultad que le puso sigue valiendo.
  - **Con mando**: entregar una hoja de dibujo, soltar las flechas bloqueadas y los anillos de Triple Trouble. Solo está comprobado en el código.
  - **Hojas de dibujo**: si el papel más blanco y la precisión nueva son lo que quería.
  - **La caída del puente de W12**, tronco a tronco: con sonido.
- **El súper plan** (`docs/PLAN_SUPER.md`): programado la noche del 24 al 25/12, probado con el bot, en silencio. **A mano y con sonido:**
  - **Tiendas**: las voces de Femme, la música de cada una, los dos duelos (si se pueden ganar), el quiz de Tetoling y si se entiende que hay que rezar.
  - **Danmaku**: la spell card con retrato, la bomba con nombre, la primera batalla contra Raymond (una vida y el campo de fuerza) y sus sonidos.
  - **Raymond**: su música escena a escena, las charlas por cantidad de castillos y la caída del puente de W12.
  - **Unbeatable** entera, y Heatwave si se muere con el alma amarilla: el sonido que se quedaba pegado no he podido reproducirlo.
  - **6 teclas** en Paracetamol, Casanova, Pop-a-Corn y Miku.
  - **Créditos** enteros (3:20) y los textos, que son de ejemplo: roll, cartas, preguntas del quiz y la caída.
  - **Pool-Parti y Swing's Hell Tequilla**: dificultad (6 y 7, estimadas). De la segunda no hay vídeo público: comparada con el código de su mod.
- **Repaso de la historia** (25/12, `docs/specs/event-saves.md`): `eventos.bat` abre una partida justo antes de cada evento y `dialogos.bat`, la página para cambiar los textos. **Al acabar él, leer `docs/REVISION_DIALOGOS.json`**: sus notas y las escenas que pide quitar.
- **Mapa y eventos del overworld** (25/12): programados y probados con capturas, en silencio. **A mano y con sonido:**
  - **El mapa** (tecla M; mando, gatillo derecho): si se entiende, si las rutas llevan por donde esperas y si las nubes tapan lo justo.
  - **Las pistas** de los cuatro tenderos: los textos son de ejemplo (`tools/build_map_hints.py`).
  - **Los nueve eventos** (`docs/specs/map-events.md`): el ritmo, los sonidos (los hice yo) y si alguno molesta.
  - **Los truenos de W14**: si el ritmo (cada 9 a 16 s) y el volumen están bien. Ahora suenan más fuertes y la música no baja (25/12).
  - **Infemme**: qué cara va con cada frase (las elegí yo) y cómo cambia al ganarle el duelo. Desde el 25/12 están todas las animaciones y caras de su mod (`docs/specs/shops.md`).
  - **La luz de casa** (W1, al volver de W3X; `eventos.bat luz`): ahora habla Raymond, sin dibujo ni nombre. Si se la reconoce por la letra y la voz, y si las cinco frases (mías) gustan.
- **Historia** (25/12, `docs/HISTORIA.md`): programada, con frases de ejemplo. **A mano y para él:**
  - Entrar en cada tienda con el key item de su dueño: The Uprising (Gaster), World of Chaos (Infemme), Hakurei II (Tetoling) y Cataclysm (Spongephanes).
  - El tema THE PLAN entero, en las cuatro. La nota de Alex (sección 4b), aprobada.
- **Combinaciones e interfaz** (25/12): lo que él eligió de `docs/AUDITORIA_SINERGIAS.md` y `docs/AUDITORIA_UX.md`, programado. **A mano:** si el cuchillo con tres salvadas se queda corto y si Deaf con la música apagada se nota lo justo.

- **Plan de correcciones del 24/12** (`docs/PLAN_CORRECCIONES_24-12.md`): programado y probado con el bot y capturas, en silencio. **A mano y con sonido:**
  - **Raymond: está implementado y lo va a revisar él.** Los dibujos ya están elegidos (24/12/2026); quedan los textos de las maldiciones, lo que quita cada una, el precio de los rezos (400 EXP) y del hueco de carta (600) y el séptimo encuentro.
  - **Maldiciones**: si «Injured» y «Wicked» caen en un buen momento, y si «Hasty» (un 15 % más rápido) se nota lo justo.
  - **Almas** (`docs/specs/song-sections.md`): manejar las cinco, sobre todo la azul (salto) y la verde (escudo), y si los golpes quitan lo justo. En las seis canciones nuevas, si la caja tapa algo que importe.
  - **Hojas de dibujo**: calcar con el ratón de verdad y si las notas en porcentaje son justas.
  - **6 teclas**: si el cambio a mitad se entiende y si alguna ráfaga queda incómoda.
  - **Correcciones**: las palmas de Execution Clap, Jellybean echándose atrás, la penumbra de Crucify y Bite sin cura.
  - **Suffering Siblings, Akage y Daisuki**, cambiadas para parecerse a su original.
- **Lo que espera algo suyo** (sección 11 del plan): alertas y sonidos de Powerscaling (Atrocity ya lleva los de Last Course, 27/12/2026), textos de Rot for Clout y `lock` y `skip_ticket` rehechos.
- **Freeplay, game over y escenas de Raymond (24/12/2026)**: probado en silencio. **Con sonido:** que el cuchillo de la calavera se oiga y no tape la música, el volumen de los diez vídeos de Vocaloid (ya elegidos por él; otro más se deja en `assets/videos/vocaloid-gameover/`), y si algún orden del Freeplay no es el que esperaba. Para revisar lo de Raymond, `raymond-escenas.bat`.
- **Dibujos provisionales míos**: el hielo y el huevo de las almas, y las hojas y los dibujos que se calcan.
- **W1X y W10 a W3X (24/12/2026)**: probado con capturas y con el bot, que ha jugado enteras las 168 canciones del juego sin que ninguna se cierre; en silencio, y ninguna jugada entera a mano. **A mano y con sonido:**
  - **Si se puede ganar** y si las misiones salen: lo que más dudas me deja son Hellbent (Lord X quita vida y tres tramos sin cura), Thermal Shock (el termómetro), Shotgun Shell (seis cartuchos), Toxic Gossip Train (30 rumores), Ballistic (la mecha),
    So Sorry (12 HP) y la mezcla final de Unbeatable. Los números se cambian arriba de cada clase, en `source/states/stages/extras/`.
  - **Los tiempos de ESPACIO**: la mirilla de Monitoring, las mentiras de Blackened, los pisotones de Demise, las bombas de Ballistic y Overhead, los puerros de Ievan Polkka y las palmas de Future Sound.
  - **Lo que tapa** (nubes de It's Complicated, ojos de Markov, mensajes de Toxic Gossip Train, HUD roto de World of Chaos): que moleste sin ser injusto. Con la carta verde, nada.
  - **La jeringa** (Return by Death): morir con ella en una canción con vídeo y en una con muchos personajes.
  - **Las escenas de Golden Land y Cataclysm**, la primera vez, y saltarlas con ESPACIO.
- **El final de Raymond (24/12/2026)**: probado por escenas. **A mano:** las dos batallas (dificultad y si se lee todo), el paso de Broken Reality a su batalla y al Lost World, meter el código con `PASTE` y tecleándolo, You Are entera con 350
  de star power, y los créditos. Para verlo sin jugar tanto: las escenas de `docs/specs/raymond.md`, «Pruebas».
  En las batallas: si la de aguantar resulta floja (el bot la pasa sin un golpe), si la imposible parece una pelea antes de subir (a los 28 s), la dificultad de «Last Resort», si sus ventanas de error molestan, y el sonido de las dos.
- **Notas largas ignoradas (24/12/2026)**: ya no cuentan como fallo en ninguna canción. Las que tienen medidor propio lo siguen cobrando por ahora (él, 24/12): `docs/PLAN_W4_EN_ADELANTE.md`, sección 17.
- **TASK KILLER (24/12/2026)**: los ocho candados con tu navegador y con sonido (el morse y el espectrograma no los he podido oír), y rellenar el `.env` con el Bloc de notas.
- **Las 14 correcciones de Raymond (24/12/2026)**: a mano y con sonido, empezando una partida con `partida-nueva.bat`: volumen de su voz, los sonidos de Undertale, la página en su navegador, que el juego se vuelva a abrir solo tras el susto con
  `play.bat`, que en TR-BK y Killbind con ella no salte ningún logro pero el récord se vea luego en Freeplay, el tajo del final de TR-BK (y con full combo) y, en el mapa, la charla y el txt de los castillos finales. En Poems n' Thorns, si el drenaje se nota lo justo (`DDTOStage.DRAIN`).
- **Raymond, la primera sesión (24/12/2026)**: probada por escenas con capturas y en silencio. Para verla hace falta una partida nueva (guardar antes la tuya con `partida-guardar.bat`). **A mano y con sonido:** el pitido de su
  voz y las risas, el ritmo de los textos, copiar la key card de la página y pegarla, el nombre del PC, TR-BK y Killbind con sus burlas en el game over, si TR-BK resulta difícil para ser lo primero que se juega, el volumen del susto, y que el juego se cierre y se abra solo con el
  icono y el título nuevos (si el antivirus se queja, decirlo). Windows puede tardar en enseñar el icono nuevo en un acceso directo.
- **Pegas de tres cartas (24/12/2026):** café, bloqueo de teclas; morada, media barra; naranja, el reloj con poca vida.
- **Una sola carta y sprites de ZUN (24/12/2026):** el inventario enseña un solo hueco, centrado; ponerse una carta quita la otra; el Card Slot ya no está en la tienda de W8 (si lo tenías, 3.000 EXP de vuelta; el único hueco que hay se compra por 600 EXP en cualquier tienda). Reimu de pelo
  negro y Marisa rubia en el danmaku, con cada traje.
- **Bloque grande (23/12/2026)**: programado de noche y probado con el bot y capturas, siempre en silencio. Lo que elegí yo, en `PLAN_W4_EN_ADELANTE.md`, sección 14. **A mano y con sonido:**
  - **W4 y W5 desde el mapa**: jugarlos en orden. Las estrellas nunca se han sacado a mano: si una sale imposible o regalada, se cambia su número en el nodo. Lo que más hay que mirar: los huesos de Atrocity y los
    caparazones de Paranoia (si da tiempo a saltar), las palmadas de Execution Clap, si con una flecha borrada en Your Demise se sigue leyendo, los avisos del móvil en Rot for Clout, que solo curen las largas en Teto
    the 31st, el miedo de Fight or Flight, el calor de Launch Sequence y que Found You, sin curarse, se pueda acabar.
  - **La escena de entrada de Fight or Flight**: solo sale la primera vez, entrando desde el mapa.
  - **BF y GF nuevos**: que te gusten en las canciones donde salen y el game over con su sonido.
  - **Danmakus de W1 a W5 con los personajes de GPT**: si se leen bien (los cuchillos de Sakuya y las ranas de Suwako se ven más densos que las balas de antes, aunque el choque es el mismo), la inclinación al moverse, los
    orbes con FOCUS, la música de cada jefa, los diálogos enteros y los trajes en la tienda.
  - **Los objetos especiales y los key items**: ver la página KEY ITEMS del inventario y usar alguno en una canción (Bible con una carta puesta, Old Ring, Task Manager en Atrocity).
  - **Mapas y filtros**: andar por W1X, W2X, W3X y el cruce con W8 en los dos sentidos (que la niebla y la nieve no molesten), entrar en un nivel desde un mundo con filtro, recorrer el castillo hundido y `x2-5` en W2X y `w8-5` en W8.
  - **Tiendas de Gaster**: comprar, vender y los cuatro temas de TALK en las cuatro.
  - **Las cinco portadas** (Cutie Mew Mew Magic, Mew 4 Mew, Meaner Mix, Too Slow y Hellbent): si se entienden las dos ventanas de Cutie en que tocas las flechas del rival, si los modcharts de las de Mew se pueden jugar,
    BF a ratos medio fuera por la derecha en Mew 4 Mew (así en el mod), fallar una Static Note y saltar el vídeo en Too Slow, y que las flechas del rival dentro del escenario se lean en Hellbent. Falta también calidad baja.
  - **Correcciones de W1 y W3**: Weathergirl (que la lluvia y el viento gusten y se pueda jugar), el captcha de Machine Love con ESPACIO de verdad y el bloqueo si lo dejas pasar, el cuadro de Cat Patella jugando las flechas (el bot no
    esquiva), los saltos de Birdbrain con los silbidos y la fuerza del temblor, que la corona de World is Mine se lea y se note, que el cambio de sitio de Glitcher (Monika Mix) no maree y el final en calma de Space Girl.
- **Retratos, arte de carta, fondos, trajes y dibujos de GPT (23/12/2026)**: probado con capturas en los castillos 1 a 7, sin tocar el teclado. **A mano:** los diálogos enteros con Reimu y con Marisa (qué cara lleva cada
  línea lo elegí yo; se cambia en `face`, en `data/danmaku/castleN.json`), que los fondos no cansen, las bombas, los trajes nuevos en la tienda, y los
  objetos y castillos en ruinas en su sitio.
- **Danmaku: dibujos, diálogos y sonido como en Touhou (23/12/2026)**: hechos. **A mano:** que los diálogos se lean bien encima de los retratos; el sonido **con altavoces**: que las balas no tapen la música, que el golpe y el roce se oigan y si los lados se notan de más.
- **Danmakus de los castillos 6 a 14, con su jefa de GPT (23/12/2026)**: en la torre de su mundo y en EXTRAS, probados con el bot. **A mano:** la dificultad de Yuyuko con viento, la última carta de Utsuho (entran chispas
  también por abajo) y las tres fases de Remilia; la carta a oscuras de Alice, que las muñecas se vean a tiempo; el choque de los tajos, el bambú y las lanzas; la música y sus bucles; y ganar uno desde el mapa. Los nombres de
  los ataques, los diálogos, la música y qué jefa vieja queda de intermedia los elegí yo. **Sin hacer:** los logros de sus castillos (sin golpes, sin bombas), que van con cada mundo cuando se diseñe.
- **W6 y W7 enteros (23/12/2026)**: mecánicas, cartas, misiones, bloques «!», objetos y logros, probados con el bot y capturas; ninguna canción jugada entera. **A mano:** coger con el **clic** la llave de Silly Billy (sale al
  romperse el espejo, en 4:58) y si da tiempo a verla; la dificultad de Rolling Girl (estribillos sin cura con las flechas rodando), I'm Talking to You (callarse baja la vida), Worship y Endless US (el rival quita vida) y los
  nueve apagones de Midnight, que tapan también el HUD; que las siluetas de Bad Apple se lean y que los pétalos de Bake no Hana no molesten de más; el volumen de los sonidos nuevos (trueno, apagón, cupcake, avisos de cura).
  Los números y los tramos los elegí yo (`docs/specs/songs.md`).
- **Cartas que no hacían nada, Prey, Cat Ears, Akage y No Party (23/12/2026)**: hecho y probado con el bot. **A mano:** No Party con un **mando de verdad** (velocidad del stick, dibujar con LB o RB mientras se tocan notas, volver al
  ratón); Prey con la azul, y con la azul y la amarilla; los avisos de las Cat Ears **con sonido**; Perseverance de 185 a 204 s, esquivando el Blaster (estaba en negro y ya se ve); la morada en Ghost
  Train y la verde en Kinemorto. **Por decidir él:** la naranja en Akage casi no se nota (la vida la baja el guion, con carta o sin ella).
- **W8 y W9 enteros (23/12/2026)**: mecánicas, cartas, misiones, bloques «!», objetos y logros, probados con el bot y capturas; enteras, solo Power Hour y Fatality. **A mano:** la dificultad de **Power Hour** (si da tiempo a
  despertarse machacando ESPACIO sin perder notas, y si el audio que se apaga gusta); coger con el **clic** la llave de Sorry Missclick (en el suelo de los pasillos, de 2:52 a 3:00); los puñetazos de Powerscaling y los golpes
  de Rempalago mientras se tocan notas; las 40 palmas de Fantasy Girl 01; que los ecos de Looping se distingan de una nota de verdad y las puertas, la estática y los pinchos se lean a tiempo; Tetoris (12 filas y 20 seguidas);
  el final sin cura de Barnacles, el sabotaje de Sorry Missclick y el fuego de Terminated; Zavodila, el 40 % de vida y ganar con un 1-Up; y, con un **mando de verdad**, el cursor de Fatality y el de las dos llaves. Los números
  los elegí yo (`PLAN_W4_EN_ADELANTE.md`, sección 14). **Visto de paso, sin tocar:** en Fantasy Girl 01 el texto de puntos se sale por la izquierda cuando se alarga; la llave de Bad Day y el ratón de Piracy y SuperBad siguen sin mando.
  **Powerscaling**, vista entera con el bot el 24/12/2026: sin errores, las viñetas se van a su hora y las flechas se ven siempre (lo raro de antes era por empezar a mitad). Memoria: 700 MB en uso.
- **Pantallas del danmaku como en Touhou 11 (23/12/2026)**: hechas. **A mano:** recorrer EXTRAS arriba y abajo (que la tela cambie de color sin saltos y la lista se desplace bien con los catorce castillos), elegir jugable y traje con teclado
  y con mando (BACK vuelve un paso), entrar desde el castillo del mapa y volver a su menú previo, que el rótulo de fase dé tiempo a leerse (3,2 s) y que las alas del panel no distraigan. Los **kanji** de cada castillo y los
  **apodos de las jefas** los puse yo: tablas `KANJI` y `BOSSES` de `tools/ports/th11_menus.py`.
- **Reintentar desde la jefa, con el Spell Bookmark (23/12/2026)**: **a mano:** comprarlo a Gaster en W3, verlo en KEY ITEMS, perder contra una jefa y elegir «Keep at it & Rechallenge». Nombre, dibujo, precio (1200 EXP), tienda y
  que ganar así dé la estrella pero no el mejor tiempo los elegí yo.
- **HUD y cartas como en Touhou 11 (23/12/2026)**: probado con capturas, sin tocar el teclado. **A mano:** que el retrato de la carta, que ahora es opaco pero pequeño, no estorbe al esquivar en los primeros 2,5 s; que el nombre
  de la carta se lea abajo mientras se declara; el tamaño de las cifras y de la leyenda de teclas; y los mensajes «Full PowerUp!», «Extend!!» y «Hiscore!» jugando de verdad.
- **Auditoría del bloque grande (23/12/2026)**: lo corregido está en `CHANGELOG.md`, comprobado con el bot. **A mano:** la frase de Pink al morir (en silencio no se oye), ESC en la tienda mientras Gaster habla, y las notas de
  ESPACIO de Execution Clap, Violent y Vivacious con Note Block o Eraser. Tu mejor tiempo del danmaku del castillo 2 se guardó con el reloj corto (sin la jefa intermedia): el próximo saldrá más largo y no lo batirá.
  También en No Hero Remix: que te parezca bien sin los dos personajes del principio detrás (en el mod seguramente se quedan; si lo prefieres así, se vuelve atrás).
- **Lo que cobran la café, la morada y la naranja (24/12/2026)**: café, el bloqueo de teclas al acabar tu turno; morada, la vida nunca pasa de media barra; naranja, el reloj con un 20 % de vida o menos. **A mano:** si con la café da tiempo a quitar el bloqueo en las canciones de esquivar.
- **Danmaku, UX bloque 4 (22/12/2026), la estrella «Beat the danmaku»**: probado con capturas de ventana (`.claude/maquetas-ux-danmaku/decidido/capturas-bloque4/`) sobre copias `zz_` y la partida en memoria (`-dm-done`, `-dm-save`, `-presong`, `-levels`), sin teclado ni ratón ni mando: el menú previo con y sin la estrella, la migración, la lista de niveles y el recorrido danmaku → canción → mapa en W1; los caminos (`world_graph.py`) salen iguales con y sin la misión. **A mano:** (1) en el castillo de W1, W2 y W3, el menú previo trae **«Beat the danmaku» en la primera fila** (4 filas en W1, 3 en W2 y W3); (2) **juega el danmaku desde el mapa y gánalo**: la estrella se queda llena en el menú previo y, al volver de la canción, **se llena a la vista** junto al nombre del castillo con las demás; ganarlo **no** abre ningún camino (solo la canción lo hace); (3) **gana el danmaku desde EXTRAS** antes que en el mapa: al entrar desde el mapa te lo vuelve a pedir y es ahí donde da la estrella; (4) **tu partida de hoy**: si ya ganaste el danmaku de algún castillo desde el mapa, al abrir el juego debe aparecer su estrella llena (y el star power subir en 1 por castillo); (5) en el mapa, las **cuatro estrellas de Let There Be Light** se salen unos 40 px por la derecha de la ventana del mapa (dentro del marco, sin tapar nada): dime si te molesta; (6) que los logros y la tienda que piden star power cuenten la nueva. La R del mapa sigue sin existir. **Ojo:** la migración corre una sola vez, la primera vez que abres el juego tras compilar; si ya la corriste y quieres repetirla, borra `danmakuStarsMigrated` de la partida (no hay opción en el juego).
- **Danmaku, UX bloque 3 (22/12/2026)**: probado con capturas de ventana (`.claude/maquetas-ux-danmaku/decidido/capturas-bloque3/`) y las opciones `-dm-menu clear`, `-extras-14`, `-extras-records`, `-dm-dim` y `-press`, sin teclado, ratón ni mando reales. **A mano:** (1) el **STAGE CLEAR**: que 13 s te parezcan bien (cámbialo en `CLEAR_SHOW`), que la barra y el parpadeo de «ENTER Continue» se vean, y que ENTER acelere; (2) **EXTRAS con la lista desplazable**: hoy solo hay 3 niveles, así que no hay scroll en el juego normal; para verlo con 14 hay que lanzar `play.bat -extras -extras-14` (con `-mute`, y `-extras-all` abre todos): comprobar que la elegida baja y sube sin saltos, el contador, las flechas, la banda y las comas del Hi; con mando, que la leyenda diga «A Play / B Back»; (3) la **paleta nueva**: Point (azul más claro) y Power (rojo algo más claro) en el panel, el rojo de la carta, los grises, EXTRAS y elegir jugable; (4) con mando, el rótulo **«Hold … to skip»** del diálogo (ahora en el campo, sobre el cuadro); (5) **Opciones → Visuals → «Danmaku Background Dim»** (0, 25 y 50 %; tarda en verse en juego: ponlo al 50 % y mira el castillo 1) y que se **guarda** al salir de Opciones. No se probó con un mando real ni el guardado del ajuste (las pruebas van siempre en memoria).
- **Danmaku, UX bloque 2 (22/12/2026)**: HUD, ayudas y diálogo, probado con capturas de ventana y las opciones `-dm-lives`, `-dm-die`, `-dm-help-seen`, `-dm-from`, `-dm-god` y `-dm-pad`, sin teclado, ratón ni mando reales. **A mano:** (1) la **placa de la carta** sobre el castillo 1 (fondo claro): que se lea y no moleste a las balas; (2) las **muescas** y el aviso **SPELL CARD** en una carta que sigue a un ataque normal (castillo 1, ataque 2), y que con «Flashing Lights» apagado no haya destello; (3) **LAST LIFE** al perder la tercera vida: rótulo, marco rojo fijo (sin parpadeo) y que se quita al coger una vida; (4) tras morir, el **parpadeo** que se acelera el último medio segundo y el **aro** al acabar; (5) la **línea de ayuda** de la tarjeta de entrada la **primera vez** (¿se lee en 3,5 s?; con mando, los botones) y que ya no vuelva a salir; (6) la **pista del primer golpe** (una sola vez; sin FOCUS usado dice cómo verlo); (7) **mantener ESPACIO** en el diálogo de la jefa salta a la pelea (con mando, mantener LB o RB); tocar ESPACIO ya **no** pasa la línea (ENTER o Z sí), y la leyenda dice «Next line: ENTER / Z»; (8) con mando, que el rótulo de la esquina diga tu botón. Como las ayudas se guardan, para verlas otra vez hay que borrar `danmakuHelp` de la partida (no hay opción en el juego).
- **Danmaku, UX bloque 1 (22/12/2026)**: probado con capturas de ventana y las opciones `-dm-menu`, `-press`, `-dm-lock`, `-dm-count` y `-dm-pad`, sin teclado, ratón ni mando reales. **A mano:** (1) **con mando**: que las leyendas del panel, de elegir jugable y de EXTRAS digan los botones de tu mando (en las capturas salen con los nombres de un mando desconocido), que START pase la línea del diálogo, que SELECT pause y que **mantener START 0,5 s** pause también en el diálogo (el primer toque pasa una línea; hay que soltarlo para repetir); (2) el **bloqueo de 0,5 s**: machacar A al morir ya no reinicia el nivel sin ver el menú y la barra fina se ve y no «estorba»; (3) la **cuenta atrás** al reanudar (1 s, ENTER la salta; música, balas y Master Spark parados y vuelven a la vez) y, sobre todo, tras **alt-tab** (se abre la pausa, y RESUME hace la cuenta; si vuelves a perder el foco durante ella, vuelve la pausa); (4) la fila nueva **Choose Another Heroine** de la pausa (lleva al selector; ESC allí te saca del nivel, igual que desde el game over); (5) que **no se den vidas extra** al reintentar (siempre 3).
- **Pruebas de la noche del 22/12/2026 (caza de bugs con el bot)**: informe en `docs/PRUEBAS_NOCHE_2026-12-22.md` (evidencias en `.claude/pruebas-noche/`): ningún bug alto ni medio; 2 detalles de interfaz (EXTRAS, pausa de Ursed) y 2 sospechas (memoria de Paracetamol, un tramo a 45 FPS en Flintstone con la carta verde). El bug de Ursed de las flechas del rival no se reproduce en la build de las 02:51: recompilar y comprobar a mano.
- **Correcciones de W1 a W3, bloque 6 (danmaku, 22/12/2026)**: probado con el bot y capturas de ventana, siempre en silencio; a mano y **con sonido**: (1) la **música**: que el cambio de la del nivel a la de la jefa (1 s de fundido) suene bien y que las pistas elegidas por mí te gusten (tabla en `specs/danmaku.md`; se cambian en `TRACKS` de `tools/ports/touhou_music.py`); (2) el **tic** (TH11: `timeout` de 10 a 4 s y `timeout2` en los 3 últimos) y la **música del game over**: Touhou 11 no tiene pista propia para ella, puse la de la pantalla de puntuación (`th10_17`, «Player's Score») — si no es lo que esperabas, dime cuál; (3) las **tres cartas nuevas** (castillos 3, 6 y 13: *Lattice of Winter*, *Nocturne of Falling Feathers* y *Ember Mandala*) en dificultad y en cómo se leen; (4) la **barra de la jefa** (blanco/rojo, estrellas, reloj) y las fórmulas de los bonos (carta y CLEAR BONUS, en la spec); (5) los menús de EXTRAS y elegir jugable con el aire de TH11; (6) lo que pediste después de verlo (22/12): la **pausa** y el **game over** como la maqueta 12 (óvalo de hojas, frases de TH11, game over con las cinco opciones y el resumen arriba a la derecha), los **yin-yang de Reimu girando** (en juego y en la vista previa; el borde de 12 px parpadea un poco al girar porque no se suaviza: si molesta, se suaviza el sprite de los orbes) y la **hitbox exacta de ToD** (el punto y las aspas con foco, a su tamaño). (7) lo que pidió tras ver las maquetas 17 (22/12): el **anuncio de STAGE CLEAR** nuevo (17-07: tabla, línea de records, Total Score, «ENTER Continue»), los **records** («History n / m» bajo el bono de la carta, `CAPTURED / TRIES / BEST` en EXTRAS y en el STAGE CLEAR; se guardan en la partida al jugar de verdad) y los **14 subtítulos provisionales** de `subtitle` (están escritos por mí, no se enseñan todavía: cámbialos cuando quieras). Queda sin hacer: enganchar los castillos 4-14 (la lista de EXTRAS ya se desplaza) y que las jefas nuevas del punto 30 (`PLAN_ARTE_GPT.md`) cambien los nombres de la barra.
- **Flechas de bloque y Ursed (22/12/2026)**: las flechas de bloque encendidas, probadas con captura en Ursed (amarilla) y Butcher Vanity (morada); a mano, **las apagadas** (borde a trazos; tu partida tiene esas cartas, así que el bot las vio encendidas) y alguna canción **pixel** con bloques (hoy ninguna de `song_blocks.json` es pixel). En Ursed, que las flechas del rival no se vean nunca, tampoco durante la cuenta atrás (capturas a 0,5, 1,5, 3 y 5 s: no salen).
- **Correcciones de W1 a W3, bloque 5 (efectos, 22/12/2026)**: probado con el bot y capturas; a mano: (1) **Glitcher 2026 Ver., Mortal Dash y Space Girl**: si las flechas se leen bien con la espiral, la onda y el cambio de sitio (Glitcher 49-71 s y 93-115 s; Mortal Dash los duetos de 116-136 s y 192-201 s; Space Girl 95-112 s y 115-148 s), si el temblor, el zoom y los cortes de imagen cansan, y el blanco y negro quieto de Space Girl (148-150 s); si quieres más o menos cromática, golpes de zoom o rayas (`PARTS` de cada stage, un número por parte). (2) **Bird Brain**: si los ojos y los pájaros distraen lo justo, el baile de flechas «cuando la música lo pide» (¿en otros sitios?) y el **hueco de 176 a 220 s** (receptoras que bailan y cámara que se inclina; el audio no tiene un último minuto sin notas, así que lo he puesto ahí; si prefieres otro tramo, `danceBars`/`GAP_*`); con la carta verde no deben verse ojos ni pájaros. (3) Con la **carta morada** las flechas deben quedarse quietas en las cuatro. Sin probar con el bot: el bloque morado de mitad de canción sobre estos efectos (PlayState las lleva a su sitio; `ArrowMods` se aparta) y el cambio de calidad baja (menos rayas).
- **Correcciones de W1 a W3, bloque 4 (mecánicas de canción, 21/12/2026)**: probado con el bot y capturas; a mano: la **niebla** de Promenade y Godrays (si se leen las notas con ella puesta y si el ciclo de 12 s te parece bien: `FOG_PERIOD`, `FOG_START` y `MAX_ALPHA` de `EntityStage`/`StrumFog`; con la carta o el bloque verde no sale); **Cat Patella**: el alma de Undertale en los dos huecos (≈81-104 s y ≈112-120 s: moverla con las flechas, la dificultad de los huesos, el parpadeo al golpe, que al acabar vuelvan tus teclas) y las misiones `dodge` y `nohit` (cuatro estrellas con `misses 10`); **Mortal Dash** sin curación (¿se puede acabar con más del 50 %?); **Butcher Vanity**: el desplazamiento de las flechas hacia el centro (`DRIFT_MAX` 0,62: si estorba), sin moverse con la carta o el bloque morado, y el **cuchillo** (cada 10 fallos, vida a la mitad; está en `w3-7`); **Avulsion**: el final de ESPACIO (cámara en BF, a mano machacando), Papyrus en la cara de la máquina y el destello rojo suave del 191,7 s; los **caminos que acaban en otro lugar** (tuberías y salidas con otro mundo: BF no se vuelve de frente, fundido corto y sale andando): probar varios, sobre todo el río de W3 → W6, las tuberías de W0 y las salidas del mismo mapa.

- **Correcciones de W1 a W3, bloque 3 (interfaz, 21/12/2026)**: a mano, el bloqueo de teclas (desde el 22/12, de la **carta naranja**) en una canción de verdad (que los candados y los cuadritos se vean bien en tu pantalla y con tu scroll, que vibren al pulsar y que N sea "de sobra"); los **logros** nuevos en el menú (W2, W3 y los siete de star power: al entrar al mapa con tu partida, saltarán de golpe los de star power que ya cumplas —1, 8, 30, 50—, apilados) y que el de 120 no se pueda conseguir aún; en el mapa, **L → ENTER** sobre un nivel (menú previo sin PLAY, con tu récord) y la lista de **W0**; en la tienda de Gaster, comprar **varios** y la **bolsa llena** (SELL o BACK); y un premio de nivel con la **bolsa llena** (la cuadrícula, tirar uno con confirmación o dejarlo en el nodo). Falta de elegir: si los colores de tubería de cada mundo en W0 te valen.
- **Correcciones de W1 a W3, bloques 1 y 2 (21/12/2026)**: lo que el bot no ve y hay que mirar a mano: el botón de ESPACIO de VS Vamp al pulsarlo (antes desalineado: ahora `updateHitbox`); las flechas `press` de Promenade (`entity/Arrows.xml`) al pulsar **sin nota** y que ya no haya franja negra abajo; las chispas de color de Glitcher y Glitcher 2026 Ver. (`splashRGB`; la Monika Mix ya llevaba las suyas); en las canciones de Vocaloid, la puntuación bajo la barra sin chocar con SICK!! ni el combo; las misiones nuevas desde el mapa: `fc` (Parish, Red Terror, Butcher Vanity), `hearts` (Ursed con solo medio corazón al acabar), `sloppy` (High School Conflict), `nogear` (Space Girl: ni objetos ni cartas), `health` (Mortal Dash > 50 %), los dos rayos de Let There Be Light (≤ 5 golpes y ninguno) y el 95 % de Sunky; los tres morados de Butcher Vanity (34 s, 84 s y 126 s); la carta naranja con el tic desde el 20 %; BF en un nodo sobre un puente (no debe nadar); la lista de niveles con la cabecera sin repetir «W3»; los nodos nuevos de W2 y W3 (casa fantasma, tierra amarilla y roja). Con una partida vieja, las estrellas ya sacadas deben seguir (las claves no cambian). El EXP de las 17 canciones con dificultad nueva cambia (W2: 1.144; W3: 1.524 la primera vez) y el Paracetamol se vende por 516 (el doble de su EXP).
- **W2 y arreglos del 21/12/2026** (`docs/PLAN_W2.md`): jugar W2 entero desde el mapa (estrellas de ESPACIO en Violent y Vivacious, el camino secreto
  al Green Switch, la nota de Your Reality, el Paracetamol al 20 %, el barro de Flintstone escondido con el bloque verde). En Let There Be Light, la
  naranja y la café juntas (el bloqueo, que desde el 22/12 es de la naranja, ya no cae con notas encima) y que el Mega Man de la fase 1 no se quede al cambiar de fase. Resultado de la
  auditoría con el bot, en `PLAN_W2.md` («Auditoría»).
- **W3 del 21/12/2026** (`docs/PLAN_W3.md`): jugarlo entero desde el mapa (el remix de Glitcher, la nota NOT A ROBOT que abre Human, las Safety
  Goggles en una canción de precisión, el final de ESPACIO de Avulsion machacando a mano: sin nada, con la Skull, con la verde y con la café,
  que lo pulsa sola). Si a mano no llegas, se baja `drainAmount` (0,46-0,66 por segundo). Resultado de la auditoría con el bot, en `PLAN_W3.md`
  («Auditoría»). Que no se cierre en los vídeos de Vocaloid (Miku, Machine Love): ahora van sin sonido; si se cierra, `python tools/crash_dump.py`.
- **Sus respuestas del 21/12/2026**: W3 recolocado (Glitcher (Monika Mix) y su remix 2026 en `w3-1`, Mortal Dash en el rojo de la tienda,
  Avulsion en el castillo); el **drenaje de VS Vamp** (que no mate solo: para en el 10 %); los **danmakus de Rumia y Cirno** antes de Flintstone y
  Avulsion (la primera vez) y en EXTRAS: si se ven bien la sombra de Rumia, las mariposas de hielo (frenan dentro del círculo) y las sombras que tapan;
  las **cartas sombreadas** en el inventario; una misión de precisión jugando el remix; que R dos veces ya no borre nada; `partida-nueva.bat` sobre
  una copia (deja solo las opciones).
- **Los danmakus 4 a 14** (21/12/2026, `-danmaku castle4` ... `castle14`): jugarlos y corregirlos («y yo luego corrijo»): la dificultad de cada uno, el poder con el que se empieza, los diálogos y los nombres de los dúos. Lo que más hay que mirar: lo oscuro de *Jet-Black* (castillos 4 y 12) y de *Abyssal Veil* (7 y 12), las dos o tres jefas a la vez (7, 8 y 12), la ventisca del 11, los láseres de *Mystia Lullaby* (10 y 14), las embestidas de Meiling (5 y 13) y las balas de cañón. Con el bot, muchas fases se acaban por tiempo y el 14 dura unos 5 min de jefa: si se hacen largos, se baja `hp` en sus JSON.
- **Lo que vio al volver** (21/12/2026): BF mirando a la izquierda en Glitcher, Glitcher 2026 Ver. y las de BF con cables; Papyrus centrado en
  Avulsion (de 2:21 a 3:30) y el fondo en rojo como en el mod; los logros en cuadrícula (arriba y abajo cambian de fila; la rueda también) y los
  ocho de Psych con el dibujo nuevo.

- **El plan siguiente** (20/12/2026, `docs/PLAN_SIGUIENTE.md`): probado con el bot y con capturas de la ventana, en silencio, sobre copias `zz_` y la
  partida en memoria. Lo que decidí yo, en «Decidido por mí al programar» del plan. Mirar a mano:
  - **Cartas** en canciones, una a una: la amarilla en Ursed (50 %/5 %, con sonido), la verde (mitad de cura; el veneno de Bad Day no se ve), la roja
    en Bad Day (el veneno no hace nada y un fallo quita el triple), la azul en Red Terror (sin drenaje; cura menos al fallar), la naranja en Godspeed y
    Ursed (fallos a la mitad; al acabar tu turno, el bloqueo con ESPACIO: si se ve y si molesta), la **morada** (flechas quietas; el reloj con un 20 % de
    vida o menos) y la café en Let There Be Light (esquiva sola, cuenta como golpe; vida a media barra).
  - **Bloques**: tocarlos con el teclado (el bot sí los toca), los punteados sin el interruptor, el indicador de abajo a la izquierda, el morado de Red Terror
    (que entren y salgan poco a poco) y el café antes del rayo. Si los sitios elegidos (`tools/song_blocks.py`) están bien.
  - **Tienda**: comprar con la pregunta (YES/NO), la Star Shard y algún objeto genérico; luego usarlos (goma, reloj, bebida, monedas) en canciones.
  - **Skip Ticket** en un nivel cerrado del todo y en un castillo (no deja).
  - **Objetos de SMW** (`docs/specs/items.md`): comprarlos; la barra gris del Super Mushroom y su ruptura, el Starman al 15 % (icono de colores), la
    pluma soltando una larga, el Note Block, las bayas y los P-Switch (la EXP de la pantalla del final), el Yoshi Egg tras 3 victorias (el aviso del
    mapa), abrir un ? Block y el vuelo del P-Balloon a un nivel elegido en la lista (también a otro mundo). La llave de Bad Day y la nota con código, con los dibujos de SMW.
  - **Pausa al estilo de Touhou 11** (`docs/specs/pause-menu.md`): en una canción sin pausa propia; moverse, el «Really?» de Restart Song y Exit to menu, los
    sonidos y Options. Si las frases mías (Options, Exit, modo charting) le valen.
  - **Lista de niveles** (L) en W1 y cambiando de mundo; **HELP** del inventario; los **tutoriales** 2 a 4 cuando toquen (primera estrella, carta, objeto).
  - **Logros**: que salgan al entrar al mapa con la partida de verdad (Warp Zone, Click!, castillo de W1...) y al morir. Los dibujos nuevos.
  - **SICK!! al lado** en varias de vídeo de Vocaloid (a la derecha: World Is Mine, Rabbit Hole...; a la izquierda: Miku...) y en Let There Be Light.
  - Las **portadas** nuevas del Freeplay, ya como Poems n' Thorns (51 de retrato y las 17 de vídeo) y el icono del ejecutable. Las siete que quedaban
    (Test, Atrocity, Termination, Future Sound, las dos Glitcher y World of Chaos), rehechas el 21/12/2026 con el rival de su atlas; **Test**, con su
    rival de vuelta (el BF pixel, que faltaba desde que se quitó el juego base: en la canción salía «ERROR»).

- **Correcciones del W1** (19 y 20/12/2026): probadas con el bot y con capturas, en silencio. Mirar a mano:
  - **Let There Be Light**: si los 39 rayos se esquivan bien (aviso a dos pulsos y a uno, 0,22 s a salvo), si caen donde tocan con la música y si cuesta demasiado
    la misión. Los momentos, en `SHOTS` de `RayAttacks.hx`.
  - Ganar la nota de verdad, ver el código en la hoja, escribirlo y que cargue PoPiPo; y escribirlo antes, sin la nota.
  - El danmaku **con sonido**: que los disparos y los golpes sigan oyéndose en Daiyousei.
  - EXTRAS: la transición a elegir personaje, y volver con ESC.
  - Las dos de Sunky, con y sin la carta morada, y su pausa.
  - Su Vecindad, Blackened, Power Hour y Daisuki: jugarlas. Daisuki empieza casi sin vida, como en el mod: decir si se le pone la vida normal.
  - El rótulo nuevo, en varias canciones (los títulos largos alargan la barra).

- **El W1 nuevo** (19/12/2026; qué decidí yo, en `docs/DECISIONES_W1.md`): probado con el bot y con capturas, nunca con teclado. Mirar a mano:
  - `partida-guardar.bat` y `partida-nueva.bat` sobre la partida de verdad (solo probados en carpetas aparte), y que al abrir se empiece en la casa azul.
  - El **danmaku**: cómo se mueven Reimu y Marisa, si las bombas y el láser se notan, la dificultad de Daiyousei (el bot la pasa sin golpes; una persona no), el
    diálogo, y el sonido de todo (se probó en silencio).
  - El **menú previo** con las teclas: arriba y abajo entre NORMAL y REMIX, a los lados hasta BACK, ESC.
  - Usar, tirar y vender objetos, y morir con un 1-Up puesto en una canción normal y en una con vida propia.
  - Ganar una estrella y volver al mapa: la estrella, el camino secreto que crece y el cuadro del objeto.
  - Comprar un traje en la tienda de W3 y verlo en la pantalla de elegir.
- **Freeplay nuevo** (18/12/2026, `specs/freeplay.md`): probado con capturas de la ventana (carrusel, tabla, buscador, cerrado
  con `-fp-lockdemo`, efecto al empezar y entrada en la canción). Mirar a mano:
  - Moverse por el carrusel (mantener izquierda/derecha, rueda del ratón), abrir un mod, volver con ESC y que recuerde dónde estaba
    al volver de una canción.
  - El buscador (F, escribir, BORRAR, ESC) y que no suba ni baje el volumen al escribir.
  - ESPACIO para escuchar: el panel de abajo (nombre, tiempo, barra, velocidad con CTRL) y volver a la tabla.
  - Que las portadas de canción hechas con capturas del escenario (las que no tienen arte oficial) se entiendan; si alguna sobra
    o está mal encuadrada, se cambia en `assets/shared/images/freeplay/songs/<id>.png`.
  - La portada de Mario's Madness es el logo de neón rojo de su v2 (`MMv2LogoFINAL`): decir si se quiere otra.
  - La dificultad 1-10 de cada canción (`data/freeplay.json`, con `tools/song_difficulty.py`): Terminated sale con 3 y
    Mondaylovania con 4; corregir a mano las que no cuadren.
- **EXP = segundos de la canción** (18/12/2026): ver que al acabar una canción por primera vez da tantos puntos como segundos
  dura (Golden Land, 140) y la quinta parte al repetirla.
- **RESET** (18/12/2026): en Controles debe salir vacío (también si antes estaba en R) y poderse poner otra vez.
- **Sonidos de Touhou 11** (18/12/2026) en la portada, el menú principal, los logros y el Freeplay: que no suenen fuertes.
- **Intro, portada, menú principal y logros al estilo de Hakurei II** (18/12/2026): vistos en capturas. Mirar a mano:
  - la intro con sonido: los letreros a máquina (rápidos; palabra por palabra no gustó el 14/12) y el título, que ahora sale en dos segundos;
  - de la portada al menú y de vuelta (el logo viaja de una a otra) y del menú a los logros, sin fundido;
  - el ratón en el menú y los logros (pasar por encima, pulsar y la rueda).
- **Barnacles** (Bikini Horrors, 18/12/2026): probada entera con el bot y con capturas (`SONG_PORTS.md`). Mirar a mano:
  - El **fuego del final** (desde 277,8 s): sale como ruido de píxeles rojos y amarillos sobre la mitad de abajo; viene del
    shader `roaring_flame_cut` del mod tal cual (con `intensitiy` 6 y `zoom` = 1/(ventana/juego)); si en el mod se ve como llamas
    de verdad, avisar (apuesto a que allí también sale así: dibuja sobre un sprite de 1x1, y el shader cuenta píxeles de ventana).
  - El **vídeo del final** (uno de 14 al azar, 1280x720, sale a los 304,5 s y se salta manteniendo ESPACIO) y que después vuelva al
    mapa o a Freeplay con su puntuación y EXP; el vídeo de entrada (24,5 s, negro de 8 a 20 s por el propio vídeo) y el de 217 s.
  - Decisiones mías: el vídeo del final se puede saltar (en el mod no) y la puntuación se guarda al acabar el vídeo (en el mod,
    antes); el cambio de estado del paso 3820 pasa por `finishSong` y el final normal de Psych; los vídeos van a 720p.
  - Dificultad puesta en el registro: Fácil (726 notas, 2,7 notas/s, ráfaga 7,8; sin mecánicas); la dificultad 1-10 de
    `tools/song_difficulty.py` le da 3.
- **Game over por defecto** (24/12/2026): oír la música de Mario's Madness (el volumen y cuando vuelve a empezar) en Lo-Fight, Vamp o Casanova.
- **TR-BK** (24/12/2026): probada con el bot y con capturas. Mirar a mano: la dificultad, oír la entrada (encendido y risas) y saltarla con la tecla.
- **Killbind** (24/12/2026): probada con el bot y con capturas. Mirar a mano: jugarla de verdad (dificultad, las X del final y que las teclas
  se quedan muertas), los muñecos riéndose al fallar, el game over de antes del final y el apagado de la tele con el sonido.
- **Hatsune Miku: Project Funkin y Launch Sequence** (18/12/2026): probadas enteras con el bot y con capturas. Mirar a mano:
  - Fantasy Girl 01: los cambios de zoom según quién canta (sobre todo en Triple Baka) y saltar la intro manteniendo ESPACIO.
  - Future Sound: si molesta no ver la barra de vida (en el mod tampoco está) y las flechas a la izquierda.
  - Launch Sequence: la cámara, que solo la mueven los eventos, y el game over de BK (explosión y «Retry?»), con nuestra música.
  - Laughing Fit e Ievan Polkka BF Mix, ya en el concierto: si se quedan con el HUD del pack (sin iconos) o mejor con los de
    Miku y BF.
- **Miles de Likes, Pop-a-Corn, Sorry Missclick y Flintstone** (Bikini Horrors, 18/12/2026): probadas enteras con el bot y con
  capturas. Mirar a mano:
  - Con sonido (se probaron en silencio): los sustos de Miles de Likes y el pitido de poca vida de Flintstone.
  - Que se lean las notas con el barro (Flintstone) y con las flechas que botan (Sorry Missclick).
  - El vídeo final de Flintstone, saltándolo con ESPACIO, y el game over de Pop-a-Corn (el mismo vídeo de créditos).
  - Flintstone, desde los 251 s: el borde derecho del fondo se ve negro al ondular (el shader del mod, sin cambios; debería pasar
    también allí).
- **Godspeed, Vanilla Milk y Chocolate Milk** (Vs Sonic.exe, 19/12/2026): probadas enteras con el bot y con capturas. Mirar a mano:
  - Godspeed: si la vida sin cura se lleva bien, la inclinación de la cámara y el vídeo a los 249 s (desde el 29/12 no se puede saltar).
  - Las dos de Sunky: cómo se ven en 4:3, los vídeos de la tele con sonido y el game over.
  - La miniatura de la pausa de Vanilla Milk cambia mientras Sunky da vueltas: es una suposición.
- **Mario Sing and Game Rythm 9, Abandoned y Unbeatable** (Mario's Madness, 19/12/2026): probadas con el bot y con capturas. Mirar a mano:
  - Mario Sing: perder y recuperar anillos, y que pulsar en vacío los quite.
  - Abandoned: si la inundación se aguanta jugando (con las Water Note), el sonido bajo el agua y el game over.
  - Unbeatable: el tramo en que fallar mata (2:23 a 2:54), los golpes que quitan vida y las notas de GF y Bowser del nivel 3.
- **Night of Nights (Classic), Perfect Math y la Sakuya nueva** (19/12/2026): probadas enteras con el bot y con capturas. Mirar a mano:
  - Night of Nights (Classic): si el nombre y el sitio (Extras, o mejor en Touhou Funkin') valen, y cuánto cuesta la vida que quita Sakuya.
  - Perfect Math: que se distingan las notas de hielo en la tormenta, y el HUD ladeándose en la segunda.
  - Lunadial, Flowering Night y Night of Nights con la Sakuya de `fnf-2024-copy-paste`: si el tamaño y el sitio convencen.
- **`partida.bat`** (18/12/2026): probado solo con `-mute` (copia en memoria) y capturas del mapa, nunca sobre `funkin.sol`. Mirar a mano:
  cerrar el juego, poner por ejemplo `mundos = 1, 2` e `interruptores = 1` en `partida.txt`, ejecutar `partida.bat` y abrir el juego: W1 y W2
  superados, las tuberías 1 y 2 de W0 abiertas, solo la carta 8 en el inventario. Después `partida.bat nada` debe dejar el mapa como recién empezado.
  Que la ventana que se abre un instante no moleste. Si se quiere en la release, recompilarla (`build-release.bat`).
- **Primera noche de la cuarta tanda** (17/12/2026): 48 canciones nuevas, compiladas (debug y release) y probadas con el bot
  (todas enteras). La pantalla estaba apagada y **no hay ninguna captura**:
  mirar a mano:
  - Bonetravaganza: la tele (3, 45 y 100 s), la grieta (~208 s), Undyne (245-262 s), la guitarra (318 s) y el final (343 s).
  - Kinemorto: 10,9, 19, 60, 86,6, 95, 100, 133, 178 y 190 s.
  - Avulsion (con shaders): 3, 64, 90, 145, 160, 192, 197 y 202 s, y el encuadre de Papyrus de 145 a 160 s.
  - Perseverance: la niebla (se tocó el shader `dustin-fog`; debe verse igual).
  - Pack Vocaloid: que el vídeo vaya a la par (Bad Apple, una Sekai, Rabbit Hole (Metal), Mesmerizer). OEEA: las flechas
    rebotando. Ghost Train: vaivén, temblor y notas de Miku y Teto.
  - Decisiones tomadas por él, a confirmar: Rabbit Hole (Metal) acaba 3,8 s antes que su vídeo (ese final no se ve); las del
    pack se pueden pausar (en el mod no); al acabar, el vídeo se queda en su último fotograma; OEEA y Ghost Train sin escenario
    ni personajes (el vídeo los tapa) y sus vídeos a 720p; Ghost Train sin iconos ni barra de tiempo; Tenna (Bonetravaganza)
    sin reducir. Las diferencias a propósito de cada una, en `SONG_PORTS.md`.
  - **Arreglo de hxvlc** (él lo dejó el 17/12): el juego se cerraba a veces al cargar una canción con vídeo (fallo de hxvlc
    2.0.1; 3 de 63 cargas del pack Vocaloid). Arreglado con una copia de su `Video.hx` en `source/hxvlc/openfl/` y una línea
    en `Project.xml` (`engine-changes.md`, "Trampas conocidas"); afecta a todos los vídeos. Si un vídeo vuelve a cerrar el
    juego, avisar.
  - **HUD del pack Vocaloid** (17/12, elegido por él con maquetas): jugar alguna con midscroll apagado y con downscroll, y
    mirar la barra y sus colores. Un color se cambia en `HUD_COLORS` de `tools/ports/vocaloid.py`
    (y volver a ejecutarlo).
  - **Vídeos del pack Vocaloid en mejor calidad** (noche del 18/12): 40 de los 43 cambiados por los originales a 720p (60 fps
    los que lo traen, decisión suya). Probados con el bot World Is Mine e Ievan Polkka (~400 MB, 144 FPS, desfase de 2-5 ms).
    Mirar a mano que van a la par de la música, sobre todo Machine Love e Ievan Polkka (empiezan 31 y 4 s más tarde que el
    original). Un vídeo se puede volver al del mod con `HQ_KEEP_MOD` de `tools/ports/vocaloid.py`.
- **Noche del 18/12/2026, línea A** (probadas con el bot y con capturas: `SONG_PORTS.md`). Mirar a mano:
  - Touhou Funkin' (Lunadial, Flowering Night, Night of Nights, Scarlet): las notas cuchillo, rojas, reloj y de Flandre
    jugando sin bot; el Invert de Flowering Night; la música de la pausa y del game over.
  - Ursed: perder los corazones (medio por fallo, 1 s sin poder perder otro), la muerte de BF y el diario del game over;
    la cámara que asoma según la animación.
  - Doki Doki Takeover Plus (High School Conflict, Your Reality, Poems n' Thorns, Your Demise): tocar una nota markov
    (Your Demise) tiene que matar; la vida por calificación del mod; el tamaño y la posición de las calificaciones pixel
    (son las de Psych); el rótulo y la barra de tiempo; la pausa del mod con su música.
  - Doki Doki Takeover Plus, festival (Beathoven, It's Complicated, Crucify, Glitcher): cuánto oscurece el tinte y cuánto
    brilla el bloom; las Dokis del fondo; en Glitcher, el pixelado antes de cada cambio y que las notas largas pixel de
    las secciones `noteSwap` se vean bien (se recargan al empezar).
  - Epiphany y Epiphany (Lyrics): tocar una markov mata (y una de cada veinte, el susto, que vuelve al menú en vez de
    cerrar el juego como el mod); dónde sale Monika en el game over de la normal (su animación lleva −102 px, del mod);
    el parpadeo de las nubes y las luces; la letra.
  - Markov (Bad Ending): cuánto se ve la estática en los glitches (su build la deja casi transparente después del primero);
    los ojos de Markov; la viñeta y la oscuridad; el BF del game over.
  - Suffering Siblings (Pibby): la aberración cromática de la pelea (186-215 s) es muy fuerte, como la lógica del mod
    (sube con cada nota del rival); si molesta, se baja. Las espadas (la tercera mata) y el perdón por cada cinco balas;
    el negro del final (el mod apaga la cámara del juego; aquí la tapa un negro).
  - No Hero Remix (Pibby): la cuenta atrás se queda (el mod la quitaba tarde, en onCreatePost, y no llegaba a quitarla);
    los zooms tan cerrados del final (sus CamaraZoom1 llegan a 1,6); la barra de vida animada y su color.
  - Suffering Siblings V3 (Pibby): los destellos blancos y negros son muchos y fuertes (con luces intermitentes apagadas
    se quitan los de "Flashing Camera"); los últimos ~45 s se ven en negro con solo la música (el mod apaga la cámara del
    juego en el paso 5795); el HUD que se agranda en la pelea de espadas (cada nota doble del rival le suma 0,06 de zoom,
    como en el mod). Rendimiento: en la release va a 144 FPS toda la canción (comprobado el 18/12 con capturas del
    contador cada 20 s); los ~40 FPS de 344-367 s y de 385 s al final solo pasan en la build debug, que va sin optimizar.
    Su game over verde sale del tamaño del zoom de ese momento (al morir a los 70 s, más grande que a los 390 s), como
    en Psych: ver si se queda así.
  - Heatwave (Friday Night Dustin'): la batalla a mano (mover el alma, disparar con Z a la bomba del tutorial, esquivar
    huesos, bombas y rayos; que los golpes quiten lo que dice SONG_PORTS) y que la parte de Mettaton (125-140 s) se vea como
    en el mod. Las chispas de Thermal Shock ahora se animan (antes, quietas).
  - Silly Billy (Hit Single): las flechas del rival dentro del espejo (sitio, tamaño, cómo salen de detrás del suelo y
    las notas largas) comparadas con el mod, y con abajo (como en su motor, quedan detrás del suelo); la letra animada del
    final (dónde sale), las flechas de BF en el centro encima del vídeo y la barra de vida con abajo. Jugarla sin bot.
  - Triple Trouble (Sonic.exe): los anillos con ESPACIO (ventana, contador, que perdonen fallos), el cambio de lado de
    las flechas y la barra al revés, la entrada de BF la primera vez y el game over de cada fase con su frase. Decidido
    por él: la Phantom Note quita 0,3 de golpe como en You Can't Run (sin anillos) y el polvo se limita a 48 motas.
  - Paranoia (Mario's Madness): las notas largas pixel con downscroll (el mod las ponía 100 px a la izquierda, seguramente
    por error; aquí van centradas como con upscroll); el logo de Luigi del botplay; la pantalla repetida y en espejo de
    182-208 s; el game over (a 0 vuelve al menú en vez de cerrar el juego).
- **Noche del 18/12/2026, línea B** (probadas con el bot y con capturas: `SONG_PORTS.md`). Mirar a mano:
  - Atrocity (ahora la de Atrocity Fan Sprites, que sustituyó a la vieja y a Showdown el 18/12/2026): mirar a mano las animaciones
    de mitad de canción (Jellybean leyendo y los eventos de personaje a 10, 119, 123, 131, 143 y 146 s), los esqueletos de fondo
    que se transforman en el paso 1529, el HUD que entra en el paso 128, la cámara (salta hasta el 128 y desde el 1856) y que
    Jellybean desaparezca en el paso 1921. El game over es el de BF de siempre (el mod no trae scripts de muerte).
  - Space Girl, Mortal Dash y Red Terror (Funky Murder Night): lo supuesto del "Camera Bop" (fuerza del golpe) y la
    cámara de las barras de cine a 1,05.
  - Whitty X-PANSION (Lo-Fight, Overhead, Ballistic y sus Erect): el sitio de BF y GF (cuentas de V-Slice), las poses alt
    de BF en las Erect y la muerte falsa de Overhead Erect con nuestro BF (decisión suya).
  - VS VAMP (Vamp, Violent, Vivacious): oír las frases de Vamp en el game over; jugar sin bot las notas de espacio
    (ESPACIO), la sangre del HUD y el receptor de en medio.
  - Glitcher y Glitcher 2026 Ver. (Hex V3): el borde de luz de BF y GF, la pantalla azul del game over con las teclas de
    verdad (izquierda y derecha, "Retry" y "Quit"), el sitio de las flechas (las de Psych) y el BF de cable, 64 px más
    abajo (es lo que hace V-Slice con su atlas).
  - Mid-Fight Masses (Casanova, Parish, Worship, Zavodila, Gospel): el "EYP" de Selever con la cámara al empezar (va con la
    SongCard), la lluvia, la niebla y los pétalos en movimiento, el borde rojo de Gospel y la vida que quita Sarvente
    demonio jugando sin bot.
  - Entity (Promenade, Shotgun Shell, Parasite, Godrays): lo supuesto del exe (sin código publicado): el vídeo de fondo
    de Parasite tapando toda la pantalla, el game over con el BF de siempre y si en el mod pasa algo más en estas canciones.
  - Akage Reimagined: jugarla sin bot (los golpes de vida y el tramo de 60-70 s en que la vida no sube), el sitio de las
    flechas y de las salpicaduras de Teto y de Miku, la barra con los iconos (abajo del todo, como en el mod), el fantasma
    de Miku arriba a la izquierda (como en el mod), la estela y el game over de la pera.
  - Let There Be Light: jugarla sin bot (al fallar, BF parpadea en blanco), las flechas encima de la escena (y con abajo,
    50 px más arriba para no tapar la letra), dónde quedan Mega Man y Dust Man y la cámara en la fase 2, las dos muertes
    (dónde sale la explosión de la fase 1) y los vídeos del game over con sonido, y ATRÁS en el game over.
  - Termination: jugarla sin bot (esquivar con ESPACIO: el aviso, el momento de la sierra, el aturdido y la barra que se
    acorta; las flechas que hacen daño y lo que quita KB al cantar), las pinzas y el HUD que tiembla (y con abajo), cómo se
    ven los "404" del pantallazo azul (entran a los 190,3 s y salen a los 224,9 s: comprobado con `-animlog`), la sierra
    del game over y su texto.
- **Choma** (Indie Cross: Crossed Out), sola desde el 29/12/2026: Crossed Out y su Nightmare están fuera del juego (`art/crossed_out/`). Mirar a mano: los velos de cada caja y los textos, que se correspondan con el original; la risa de BF (1:13); el BF con
  guitarra (3:17-3:41: supuse que se esconde al volver el normal); el paso a pesadilla (4:54) y los NM nuevos (5:20). En el mapa (W2X), además, los huesos azules y naranjas, la tinta, los sustos y las almas: si se entienden y si son justos. La variante «Stage based» no está portada.
- **Revisión contra los mods originales** (18/12/2026 por la tarde, `SONG_PORTS.md` de cada uno). Mirar a mano:
  - Suffering Siblings (1:04-1:25 y 1:57-2:42): las franjas de cine, ahora detrás de flechas, iconos y puntuación.
  - Suffering Siblings V3: a los 2:22 vuelven primero las flechas del jugador y medio segundo después las del rival; de
    6:19 a 6:49, solo las del jugador.
  - Mid-Fight Masses: los personajes, recolocados con la caja de su primer baile (Sarvente enfadada, 123 px; BF, 87;
    el demonio, 80): que pisen el suelo y queden donde en el original; barra del rival roja; Gospel (0:03-0:12,
    0:27-0:40, 1:20) con la cámara quieta aunque el demonio flote; la estela de Selever en Casanova.
  - Akage Reimagined: sin barra de tiempo; las Tetos con los pies a la misma altura al cambiar de ropa (0:30-0:40,
    1:54-2:04); la Miku final, más arriba (1:34-1:53).
  - Glitcher y Glitcher 2026 Ver. (0:49, 1:11, 1:33, 1:55): BF no salta de altura al cambiar al de cable; pies en el suelo.
  - Vamp/Violent: GF anima con combo 50 y al romper uno de 70; en Violent, BF dice "hey" en las notas de espacio;
    Vivacious: murciélagos suaves y Vamp con viento en las notas largas (sus "-loop", dudoso).
  - Ghost Train: sin "sick" ni números de combo.
  - Termination: GF asustada (3:10-3:45) quieta; fallos y notas largas (la barra no sube al mantener); las flechas de KB
    saltan al cantar; RESET dice "Reset button pressed.".
  - DDTO: Monika en su sitio (pixel, grande y colegio maldito versión 1); las markov del rival no la mueven (Your Demise,
    Epiphany); la precisión del HUD; Epiphany desde el pulso 785, iconos según la barra. Dudoso: Poems n' Thorns empieza
    ~0,87 s más tarde que en el mod; el sitio del rating y el combo.
  - Entity: las flechas del mod (Promenade) y el tamaño de sus chispazos (supuesto a 0,5), las poses de BF (Shotgun
    Shell y Parasite), la música de game over.
  - Kinemorto: las STOLEN llegan más tarde (10-13 s); el corazón del alma azul sobre el pecho de BF (58-86 s, 107-168 s).
  - Bonetravaganza (4:09-4:54) y Cornered: las notas de Undyne caen más despacio.
  - Avulsion: `dtOVER` tapa el extractor (2:44, 3:09-3:22); desde el paso 2084 pulsar sin nota no es fallo.
  - The Uprising: Pico delante de Tankman en los iconos; Pico y los fantasmas se mueven con el suelo.
  - Heatwave: la niebla a ras de suelo (0-13 s), la saturación de los personajes (1:28-1:43), Mettaton delante en los
    iconos (2:20-4:22) y los Gaster Blasters al entrar (3:49-4:14). Dudoso, para todas las de Dustin: el orden de los
    filtros (el mod pone bloom, contraste, saturación y viñeta antes que los del escenario; aquí, al revés).
  - Pack Vocaloid: el game over (la música entra a ~0,9 s); Ievan Polkka (1:10, 2:00) y Machine Love nítidos.
  - OEEA: los golpes de cámara, ahora dobles como en el mod (0:56-1:32; si se ven exagerados, borrar
    `data/oeea/events.json`).
  - Let There Be Light: si el original tiene cuenta atrás (su script la quita en `onCreatePost`, que en los motores de
    Psych llega tarde, como en Pibby No Hero; aquí sale).
- **You Are y The Uprising** (Dustin, 17/12/2026 de día), probadas con el bot (`SONG_PORTS.md`). Mirar a mano:
  - You Are: el rótulo tras saltar el vídeo de entrada (22 s), Kinemorto (66-89 s), la puerta con Papyrus flotando (89-113 s),
    los corazones (113-138 s), los cinco estilos (138-201 s), saltar el vídeo final y la parte de Sans (232 s) con su reflejo
    boca abajo debajo de él, y el glitch de BF (271 s).
  - The Uprising: el rótulo (3-14 s), el oscurecido del principio y los fantasmas (31 s), Pico y su rótulo (103-110 s), el
    batería (123 s), las sombras de Tankman, BF y Pico, y el calor del fondo y el agua de los fantasmas.
  - Decisiones tomadas por él, a confirmar: sin el aviso de epilepsia de You Are (caía debajo del vídeo); los dos vídeos de
    The Uprising, fuera (solo historia); `pixel_bg` sin reducir (se ve a 0,36).
- Sus respuestas del 16/12/2026 (noche), compiladas y probadas con el bot y capturas el mismo día. Falta a mano:
  - Perseverance: tras la fase pixel, que las notas caigan sobre sus flechas (también las largas).
  - Cornered: el hueso sobre la barra en la fase de Undyne la Inmortal (192,9-269,5 s): la vida baja sola hasta el 55 % y
    curas menos; el icono de BF tiembla en rojo mientras baja (como en el mod).
  - Broken Reality: que la cámara no se mueva al aparecer Papyrus (143-146 s) y que el suelo y la luz del salón, ahora al
    85 %, se vean igual de nítidos.
  - Found You: el plano abierto del final (desde los 344 s, zoom 0,8). Si no se parece al del mod, se ajusta `END_ZOOM`.
  - Hakurei II con 2 s de invulnerabilidad.
  - Demise (17/12/2026): los dos barridos negros (125,6 y 178,4 s) se ven igual; la memoria privada ya no pasa de ~1,6 GB.
  - Rempalago: cambiar una tecla de "6 KEYS" en Opciones → Controles y jugarla con ella.
  - Cataclysm y Prey, sin cambios: si sigue viendo algo distinto del mod, que diga el segundo (Cataclysm: ¿el vídeo de
    346-371 s o la cruz de 407-411 s?; Prey: ¿dónde flota o se hunde Sonic?).

- Arreglos de su revisión (16/12/2026), probados con el bot y con capturas (qué cambió: `CHANGELOG.md`). La release
  (`export/release`) está rehecha con todo (16/12/2026, noche). Falta a mano:
  - Memoria y "GPU Caching" encendida por defecto: el mapa (andar, cruzar de mundo, entrar en niveles), el editor del mapa y
    el de personajes (color de la barra desde el icono), y cuánta RAM marca el administrador de tareas en su portátil. Si algo
    sale en blanco o raro, apagar la opción en Graphics y avisar.
  - Mantener ESPACIO para saltar las cinemáticas de entrada (Demise, You Can't Run, Broken Reality y demás vídeos saltables):
    que el círculo se llene, que se vacíe al soltar y que la tecla con la que se entra no salte nada.
  - Castigos nuevos: la Phantom Note de You Can't Run, las balas de Dictator (y la carta café), las Blue/Orange de Ultra Field.
  - Hakurei II: 7 estrellas, 2 s de invulnerabilidad y el golpe de Touhou (`danmaku/death`, de Touhou 10) al perder una.
  - Cartas en Prey (verde, roja, café), Hakurei II (azul con las balas, café) y los corazones de SteamUnlocked.
  - Endless JP (carteles Past/Future y el final), Cataclysm (transformación de godfield-alto a los 106 s) y Found You (la
    puerta del principio y el robot detrás de Amy).
  - Terminated: el cambio de lado de las flechas cuando canta GF (¿se lee bien a tiempo?). Bite con las flechas normales.
    Trick or Trouble: el esquive con la ventana nueva y los avisos. SteamUnlocked: la sala (izquierda y derecha), Isaac
    ángel y el epílogo. Rempalago: Shaggy en la ronda 2 y las largas en 6 teclas.
  - Paracetamol: las pantallas múltiples con la ventana maximizada o a pantalla completa (probadas solo a 1280x720).
  - Perseverance (colores, velocidad de las flechas, cámara, Sans pixel centrado, fondo y flechas pixel), Broken Reality (GF
    fantasma, escena de BF, Papyrus), Cornered (cámara en Undyne la Inmortal) y Thermal Shock, que comparte el motor y debería
    verse igual que antes.
  - Lo que decidí yo: en Trick or Trouble el vídeo de entrada no se salta (suena con la canción); en SteamUnlocked la carta azul anula los golpes de la sala, como las balas de Hakurei II; las flechas de
    Terminated no cambian de lado con la carta morada ni con middlescroll; en Broken Reality la GF fantasma va detrás de BF
    (el código del mod la deja delante); Markiplier va encima del HUD y tapa la parte de las flechas que cae bajo su recuadro.

- Del 05-06/12/2026 (commit `e62ce8c`): música de Touhou y castillos con cartel.
- Segunda tanda de canciones (17-18/11/2026): probar a mano el dibujo de No Party, la bomba de Hakurei, el salto de
  Prey, el Blaster de Perseverance, la barra de ataque y saltar el vídeo de Broken Reality.
- Sonic.exe extras (15/12/2026), probadas con el bot: falta a mano cerrar con el ratón las ventanas de error de Fatality
  (y la avalancha con 15 abiertas, que el bot no deja llegar), los botones M/X de su barra de vida y tocar la Phantom
  Note de You Can't Run. Lo que decidí yo: en Fatality se puede pausar, al llenarse la corrupción BF muere (el mod
  cerraba el juego), la frase del game over suena una vez y el HUD va centrado en la ventana.
- Tercera tanda (15/12/2026), probadas enteras con el bot (pausa, game over y reintentar). Falta a mano:
  - Rempalago: las 6 teclas (S D F J K L) desde el paso 1841 y la sección "6 KEYS" de Controles;
  - Trick or Trouble: esquivar el semáforo con ESPACIO; SteamUnlocked: la batalla moviendo a Isaac con las flechas;
  - Bite: el ratón (puertas, luces, nariz, pausa, saltar la intro y sonido);
  - Dictator: las notas de bala (Bullet Bill), que matan si se fallan.
- Tercera tanda, lo que decidí yo: Shaggy y Mattpants comparten fila en Rempalago; la ventana no se toca en Paracetamol;
  Ourple sin la pausa propia del mod ni el shader VHS; la cámara del game over de Ourple va al centro del muerto;
  Demise sin el vaivén de MX (el mod lo anulaba en cada fotograma).
- Cinemáticas solo del modo historia: se ponen cuando la canción vaya a un mundo, no en Freeplay (decisión del 16/12/2026). De Cat
  Patella, el vídeo `cutscene.mp4`, la pantalla de carga y el easter egg de los cuadros; de Fight or Flight, su vídeo; las de Golden
  Land y Cataclysm, en "Aparcado". La de Demise ya sale en Freeplay (16/12/2026).
- Tercera tanda, técnico: el salto de la intro y el botón de pausa de Bite usan `runHaxeCode` (necesitan HScript);
  traza `SU golpe al bot` en SteamUnlocked (solo consola, para las pruebas).
- Del editor, de tandas antiguas: rectángulo de selección, arrastrar grupos, SHIFT en modo L, L como interruptor, ESC
  con cambios sin guardar. Del juego: iris, R dos veces, música.

- Menú principal: lo que decidí yo (14/12/2026), qué visiones salen en cada opción y el orden del menú.
- Cartas, inventario, interruptores, tutorial y EXP (14/12/2026): vistos en capturas y probados con el bot. Lo que más conviene mirar a mano:
  - pulsar un botón con el ratón, equipar la carta y notar su efecto en una canción del mapa; cambiar las teclas en Controles → OVERWORLD;
  - el tutorial, que le saldrá una vez la próxima vez que entre al mapa;
  - lo que decidí yo: los interruptores no dan EXP; los que ya tenía superados se pueden volver a pulsar para llevarse la carta; R no las quita;
    en Freeplay no hay cartas (pero las flechas negras se pueden pulsar si se tiene la negra); con la azul, el veneno cuenta como fallo pero no hace
    daño; la café para también el láser de Chaos y el Blaster de Perseverance, pero no los anillos de Prey; la segunda ranura cuesta 3000 EXP;
  - el montículo de W3X, que sale con un terremoto al superar el castillo.
- Música de los 19 mundos (14/12/2026): comprobado que cada uno carga la suya y su bucle, pero nadie la ha oído dentro del juego: volumen, vueltas y
  fundidos al cruzar de un mundo a otro.
- Mundos del 13/12/2026: vistos en capturas, sin jugar a mano. Lo que más conviene mirar:
  - al abrir el juego por primera vez, que su partida se haya convertido bien a los números nuevos;
  - el terremoto de W2X (al superar `x2-5`): si dura lo justo (unos 12 s) y si el ruido le gusta;
  - los cruces sin transición: W1 ↔ W2, W1 ↔ W6, W6 ↔ W7, W7 ↔ W8 (nuevo), W1X ↔ W8 y W3X ↔ W1;
  - la cadena secreta entera: W12 → W1X (isla) → W8 → W9 → W13 (isla) → Lost World → W3X → casa azul de W1;
  - los pasos con un nivel en cada orilla, desde los dos lados: W3 ↔ W6, W7 ↔ W8 y W11 ↔ W1X;
  - la vuelta W2X → W5 → W2X por las tuberías moradas, el puente de W7 por el que se pasa por debajo y las enredaderas de W12.
- Las tuberías grises se abren con el castillo: en su partida, algunas vuelven a estar cerradas hasta que gane el suyo.
- Lo que decidí yo y él tiene que revisar: en su comentario, «la isla de Bowser» es la de W2X con la cara y la cueva a W14, y la
  estrella final de W12 pasa a llevar a W2X (antes lo hacía W11); el nombre de W7 es «Innocence» (escribió «Innocenc»); el nombre del mundo en el
  marco; los nombres de los castillos; que `w8-1` abra a la vez el interruptor, la tienda y el camino; la música repetida de otros mundos; y que pasar `w1-8` abra a la vez W2 y el anillo de rocas.
- En su imagen de W1X no se veían las islas tachadas en morado: se retocaron las irregulares (ciudad, la de `x1-3` y la de la
  tubería a W4) y las demás se dejaron. La versión de antes está en `.claude/maquetas-2026-12-13/v1/`.

## Mapa principal (cuando él lo diga)

- En W9 (antes WC) vio «un error» sin decir cuál (13/12/2026). Se arreglaron los tres que se encontraron: la lápida que tapaba la tubería, el camino
  que se cortaba antes de la estrella y la línea rota debajo del cuadro de hierba. Falta que confirme si era alguno.
- Ideas para el mar, sin elegir (`art/world_sketches/1_IDEAS_MAR.png`): barco hundido (nivel bajo el agua), isla del
  tesoro (llave o EXP), remolino (atajo) e isla de los cuatro palacios (se abre con los cuatro "!").
- **Canciones de cada mundo**: W1 está hecho (19/12/2026). Los demás siguen con los niveles de prueba: se diseñan uno a uno con él, con sus estrellas, premios
  y dificultades, y entonces se decide **qué canciones llevan flechas negras** (el tipo de nota está, `Black Note`, pero no las lleva ninguna).
- **W6 por la tubería gris** (19/12/2026, `world_graph.py`; ya pasaba antes): entrando por el río y superando el castillo sin `w6-2` ni `w6-3`, la tubería
  de vuelta puede quedar sin camino a esos dos niveles. Nadie se queda encerrado. No se ha tocado: el grafo se queda como está.
- **Captura interna (`-shot`, `-shots`, `-snap`) en el mapa y en las canciones** (19/12/2026): el exe se cierra a los 5 s, dentro de `lime.ndll`. En los menús va
  bien. Se usan capturas de la ventana (`docs/guides/testing.md`).

## Siguiente plan (cuando él lo diga)


- **`docs/PLAN_SIGUIENTE.md`**: hecho el 20/12/2026 (arriba, en su prueba a mano). Queda: las cartas en las canciones de los demás mundos al
  repartirlas (los ataques con ESPACIO que faltan para la café, lo que tapa la pantalla para la verde, `noHealing` para la naranja: `cards.md`).

## Por decidir (él)

- **De sus pruebas de la release** (26/12/2026, `REVISION RELEASE DEF.docx`):
  - El danmaku de W1: era el diseño de los patrones, y vale para todos (él, 27/12). Hecha la muestra en `castle1` (`docs/specs/danmaku.md`, «Los disparos al estilo Touhou»); hechos los catorce el 27/12.
- **SteamUnlocked** tiene además una escena propia en el mod (`cinematicaintrosirope`), sin traer.
- **Danmaku, sin comprobar con el original**: amuletos que persiguen, misiles, bombas y tamaño de la hitbox (son de Touhou 6, con los datos dentro del exe).
- **Dónde va el star power**: qué nodos lo piden (`needStars`); hoy, ninguno. Lo que vende Gaster con él ya está (23/12/2026).

- **Los finales de Raymond** (24/12/2026): qué se ve en cada uno, sus frases y los créditos. Las viñetas ya tienen su visto bueno en el enfoque; los textos son míos y provisionales (`script.json`, `tools/build_raymond_credits.py`).
- **Las preguntas del Quiz Time** de Mesmerizer: las de ahora son mías (`MesmerizerExtra.QUESTIONS`).
- **Las notas de las seis almas**, reescritas el 26/12 como pidió (personas con prisa, no poemas): revisarlas en `dialogos.bat`.
- **Los trajes de color nuevos del danmaku** (Reimu negra y Marisa azul oscuro): por ahora los vende Gaster (lo dijo él), en W5 y W3 (las tiendas las elegí yo). Idea suya para más adelante: desbloquearlos con canciones de tema Touhou (23/12/2026).
- **Cinco dibujos de objetos sin uso** (diplopia, plan_c, r_key, steam_sale y twitter_old) que venían con los 35: decir para qué son. En `entrega-2026-12-23/objetos/provisionales_no_implementar/`.
- **Mystia, Rumia y Daiyousei** no tienen retrato grande: sale su cara de pixel de ToD. Buscarles uno o dejarlas así.
- **«Let There Be Victory»**, el logro del castillo de W1, era un guiño a la canción que ahora está en W13: decidir si cambia de nombre.
- **Cuarta tanda** (17/12/2026): eligió 102 canciones y están todas (la última, Crossed Out y Choma, el 18/12/2026 de día);
  mods en `docs/MODS_ORIGEN.md`, orden en `docs/PLAN_CUARTA_TANDA.md`. Falta: las escenas solo de historia (DDTO, Whitty,
  Mid-Fight Masses, Vamp, Touhou Funkin') para cuando cada canción vaya a un mundo, y saber de dónde sale Theorizing V2 (sin
  localizar). De `ogmod`, cinco canciones y su Sakuya (19/12/2026).
- Sustituto para `key_door`/`gaster_door` (Mario's Madness no tiene puertas).
- Salida de W14 (hoy solo se vuelve por donde se entra o por la tubería gris).
- Cuál de los prototipos de `art/world_prototypes/` se convierte en mundo.
- Montañas en cresta y las paletas de nieve/desierto/cueva en tiles de SMW.

## Aparcado (cuando él lo diga)

- Logros por canción: precisión, menos de 10 fallos y uno especial (p. ej. 7 esmeraldas, esquivar todas las lenguas).
- Hakurei II: balas con colisión de verdad.
- Escenas solo de historia: final de Mondaylovania y créditos de Cataclysm (las de entrada de Cataclysm y Golden Land, puestas el 24/12/2026).
- Condiciones de salida secreta dentro de la canción (hoy: fallos, precisión o la canción).
- Dificultad por nodo (el campo `difficulty` existe pero no se usa).
- Elegir el mundo inicial desde el editor.

## Problemas conocidos

- Bonetravaganza: al cargar, el pico llega un segundo a ~1,5 GB en uso (2 de 5 medidas); en la canción, 0,75-1,12 GB. Parece
  la subida de los atlas a la gráfica con "GPU Caching"; arreglarlo sería un cambio del motor (17/12/2026).
- Cornered: pico de carga de 1.104 MB (el 16/12, 888), sin aclarar; en la canción, 670-715 MB. Puede ser la pantalla completa:
  las pruebas del 17/12 fueron a 1920×1080 porque leen `fullscreen` de su partida (sin escribirla).
- Perseverance y Broken Reality: el velo del HUD se encoge con el zoom del HUD (en Kinemorto y Avulsion ya cubre toda la pantalla).
- Con la pantalla apagada, las capturas de ventana y las internas (`-shots`) salen negras; y `-shots` con "GPU Caching" cierra el
  juego (hay que pasar `-nogpucache`).
- Bajones cortos de FPS en Mondaylovania (peor segundo 50) y Found You (43).
- En la release, capturar con PrintWindow durante Cataclysm la llegó a colgar.
- La captura interna `-snap` en Opciones → Controles pinta en negro las casillas de las teclas y, con `-press` moviéndose por el
  menú, el juego se cerró dos veces en `lime.ndll` (16/12/2026). Sin `-snap` no pasa: capturar la ventana (PrintWindow).
- Cataclysm se cerró dos veces nada más empezar (16/12/2026, 16:41 y 16:43, en la debug: acceso a memoria `0xc0000005` en una
  llamada dinámica, `Dynamic::operator()`). No se pudo reproducir: con el mismo ejecutable arrancó bien cuatro veces y, antes,
  la jugaron entera las líneas B y E. Si a él le pasa, apuntar qué hizo justo antes. Con `-start` a mitad de canción, los
  shaders de la fase 5 salen quemados (solo en la prueba).
- El rótulo BOTPLAY a veces sale jugando él: sin causa encontrada.
- Suposiciones sin confirmar: anuncio de Endless JP en la tele, game over de Golden Land centrado, Amy de Found You,
  Undyne de Cornered sin reducir (~766 MB).
