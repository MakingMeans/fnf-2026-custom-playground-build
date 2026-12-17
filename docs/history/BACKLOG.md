# Pendientes

Lo que falta o está aparcado. **No empezar nada de aquí por iniciativa propia**: esperar a que el usuario lo pida.
Al cerrar algo, borrarlo de aquí y anotarlo en `CHANGELOG.md`.

## Pendiente de la prueba del usuario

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

- Todo lo del 05-06/12/2026 (commit `e62ce8c`): mundos 2-7, star_world, música de Touhou, minijuego danmaku y su
  interfaz, balas y menús de ToD, victoria con STAGE CLEAR, Extras, castillos con cartel. La hitbox ya es la de ToD
  (radio 1, mucho más pequeña que el punto de antes): puede que ahora haya que apretar algún ataque.
  Deathbomb (0,15 s) sin probar a mano. Los terceros
  ataques nuevos (rayos, rebotes, gravedad, partirse) están sin equilibrar: solo vistos en capturas. El reequilibrio
  del 06/12/2026 (densidad por castillo, vida de los ataques, poder) solo está probado con el bot: falta su prueba a
  mano, sobre todo si los ataques se derriban a tiempo y si los jefes nuevos le gustan.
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

- Intro, menú principal y logros (14/12/2026): vistos en capturas. Lo que más conviene mirar a mano:
  - la intro a ritmo con la música: está medida (10 a 25 ms), pero nadie la ha oído;
  - el ratón en el menú (pasar por encima, pulsar y la rueda), que no se puede probar sin simularlo;
  - lo que decidí yo: qué visiones salen en cada opción y el orden del menú. La de Mods enseña seis mods inventados, porque no hay ninguno instalado.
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

- **Jefes de danmaku, guardados** (13/12/2026, el usuario): ningún castillo los lleva. Cuando los quiera de vuelta: en qué castillos (los de
  antes, en `specs/danmaku.md`), si se reequilibran Magma Drum e Iron Amplifier para W4 y W5, y los rótulos «Castle N» y «Reach this castle to
  unlock it» de EXTRAS, que hoy no llevan a ningún castillo.
- En W9 (antes WC) vio «un error» sin decir cuál (13/12/2026). Se arreglaron los tres que se encontraron: la lápida que tapaba la tubería, el camino
  que se cortaba antes de la estrella y la línea rota debajo del cuadro de hierba. Falta que confirme si era alguno.
- Ideas para el mar, sin elegir (`art/world_sketches/1_IDEAS_MAR.png`): barco hundido (nivel bajo el agua), isla del
  tesoro (llave o EXP), remolino (atajo) e isla de los cuatro palacios (se abre con los cuatro "!").
- Minijefe de danmaku en el anillo de rocas de W1 (`w1-9`, hoy un nivel normal).
- **Canciones de cada mundo**: aún no las ha definido (14/12/2026). Al decidirlas, ponerlas en sus nodos con sus secretos (`docs/CANCIONES.md`) y,
  con ellas, lo que depende de eso:
  - **qué canciones llevan flechas negras**: el tipo de nota está (editor de charts, `Black Note`), pero hoy no las lleva ninguna;
  - **cuánta EXP da cada una**, según su dificultad, y sus momentos con secreto (`assets/shared/data/overworld_songs.json`): hoy todas dan 500.
- El jefe de W2 (Dune Turntable) y su campo siguen siendo de desierto, y W2 ya no lo es.

## Por decidir (él)

- **Canciones nuevas** (la cuarta tanda, más adelante: 16/12/2026): cuáles de sus sugerencias (`plan/sugerencias1-3.txt`) se portan.
  Lo que se averiguó de cada una y dónde descargarla (sección 4b), en `.claude/plan-revision-y-sugerencias.md` (local). Nada de
  `ogmod` por ahora. Paso a paso: él las descarga y descomprime en una carpeta de solo lectura y dice cuáles portar.
- Sustituto para `key_door`/`gaster_door` (Mario's Madness no tiene puertas).
- Salida de W14 (hoy solo se vuelve por donde se entra o por la tubería gris).
- Cuál de los prototipos de `art/world_prototypes/` se convierte en mundo.
- Montañas en cresta y las paletas de nieve/desierto/cueva en tiles de SMW.

## Aparcado (cuando él lo diga)

- Efectos propios de las cartas en cada canción (`specs/cards.md`): primero, una forma de que el jugador los vea; después, la azul en
  Prey (un golpe quita la mitad de los anillos).
- Logros por canción: precisión, menos de 10 fallos y uno especial (p. ej. 7 esmeraldas, esquivar todas las lenguas).
- Hakurei II: balas con colisión de verdad.
- Escenas solo de historia: final de Mondaylovania, Cataclysm (vídeo y créditos), Golden Land (`cutscene2.mp4`).
- Condiciones de salida secreta dentro de la canción (hoy: fallos, precisión o la canción).
- Dificultad por nodo (el campo `difficulty` existe pero no se usa).
- Elegir el mundo inicial desde el editor.
- Contenido: canciones de verdad para todos los mundos (hoy, niveles de prueba).

## Problemas conocidos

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
