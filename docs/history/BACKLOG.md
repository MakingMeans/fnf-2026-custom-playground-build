# Pendientes

Lo que falta o está aparcado. **No empezar nada de aquí por iniciativa propia**: esperar a que el usuario lo pida.
Al cerrar algo, borrarlo de aquí y anotarlo en `CHANGELOG.md`.

## Pendiente de la prueba del usuario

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
- Tercera tanda, para que decida el usuario:
  - Rempalago va siempre con 6 teclas: ¿quiere también una opción de 4?
  - El game over de verdad de Terminated sale en negro, como en el mod (su game over falso deja la cámara del juego
    invisible): ¿así o se arregla?
  - Bite llega a ~1,3 GB en uso y Dismantle a ~1 GB (atlas de los DJ y los animatrónicos): ¿se reduce?
  - Las canciones de Bikini Horrors encienden "GPU Caching" mientras se juegan (`Paths.forceGPUCaching`, en
    `BikiniStage.create()`), aunque en sus opciones esté apagado: así Paracetamol bajó de 2,2 a 0,95 GB. ¿Se deja?
  - Los subtítulos de Dictator y Demise llevan las palabrotas del mod («you tried to FUCK ME!», «HOLY FUCK!»): ¿se
    quedan o se suavizan?
  - Demise llega a 1,2 GB en uso, pero a 2,9 GB privados (las demás, por debajo de 2 GB privados).
  - Lo que decidí yo: Shaggy y Mattpants comparten fila en Rempalago; la ventana no se toca en Paracetamol;
    Ourple sin la pausa propia del mod ni el shader VHS; la cámara del game over de Ourple va al centro del muerto;
    Demise sin el vaivén de MX (el mod lo anulaba en cada fotograma).
- Tercera tanda, solo del modo historia (fuera de Freeplay): el vídeo `cutscene.mp4`, la pantalla de carga y el easter
  egg de los cuadros de Cat Patella; el vídeo de entrada de Demise (`demise_cutscene`); el de Fight or Flight.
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

- Prey: los suelos deducidos (`python tools/ports/prey.py --debug-floors=<carpeta>`).
- ¿Borrar los mundos de prueba (`test_graph`, `test_subworld`, `test_world2`, `test_hub`)?
- Sustituto para `key_door`/`gaster_door` (Mario's Madness no tiene puertas).
- Salida de W14 (hoy solo se vuelve por donde se entra o por la tubería gris).
- Cuál de los prototipos de `art/world_prototypes/` se convierte en mundo.
- Montañas en cresta y las paletas de nieve/desierto/cueva en tiles de SMW.

## Aparcado (cuando él lo diga)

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
- El rótulo BOTPLAY a veces sale jugando él: sin causa encontrada.
- Suposiciones sin confirmar: anuncio de Endless JP en la tele, game over de Golden Land centrado, Amy de Found You,
  Undyne de Cornered sin reducir (~766 MB).
