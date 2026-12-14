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
- Del editor, de tandas antiguas: rectángulo de selección, arrastrar grupos, SHIFT en modo L, L como interruptor, ESC
  con cambios sin guardar. Del juego: iris, R dos veces, música.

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
- **Uniones de un solo sentido**: la lista está en `specs/world-graph.md`. Si quiere que alguna se abra desde los dos lados, hay que
  poner un nivel en cada orilla.
- En W9 (antes WC) vio «un error» sin decir cuál (13/12/2026). Se arreglaron los tres que se encontraron: la lápida que tapaba la tubería, el camino
  que se cortaba antes de la estrella y la línea rota debajo del cuadro de hierba. Falta que confirme si era alguno.
- Ideas para el mar, sin elegir (`art/world_sketches/1_IDEAS_MAR.png`): barco hundido (nivel bajo el agua), isla del
  tesoro (llave o EXP), remolino (atajo) e isla de los cuatro palacios (se abre con los cuatro "!").
- Minijefe de danmaku en el anillo de rocas de W1 (`w1-9`, hoy un nivel normal).
- Poner las 19 canciones en nodos, con sus secretos (`docs/CANCIONES.md`).
- El jefe de W2 (Dune Turntable) y su campo siguen siendo de desierto, y W2 ya no lo es.
- **Poderes de los interruptores** (13/12/2026, idea del usuario; solo pensarlo): serán ocho, uno por color. Antes de empezar
  un nivel se eligen hasta dos de los desbloqueados (uno o ninguno si no hay más). Se inclina por que **todos sean pasivos**, sin
  teclas. Propuesta: amarillo, cura 50% al bajar del 20% (una vez); verde, 10 s invencible al fallar 3 seguidas (una vez);
  rojo, desde 50 de combo las notas curan el doble; azul, aguanta un golpe mortal; naranja, los golpes y el drenaje del
  rival quitan la mitad; morado, los 5 primeros fallos no cuentan; café, cada fallo quita un 30% menos; negro, media vida
  máxima y EXP doble. En Hakurei II (estrellas) y Prey (anillos) habría que adaptarlos. Falta que diga cuáles le gustan y
  si con ellos cuentan el FC y las salidas secretas. Los ocho interruptores ya están en el mapa.

## Por decidir (él)

- Prey: los suelos deducidos (`python tools/ports/prey.py --debug-floors=<carpeta>`).
- ¿Borrar los mundos de prueba (`test_graph`, `test_subworld`, `test_world2`, `test_hub`)?
- Sustituto para `key_door`/`gaster_door` (Mario's Madness no tiene puertas).
- Música propia de todos menos W0, W1, W6 y W2X (de momento, la de los mapas de Mario's Madness o la de otro
  mundo: `worlds.md`).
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
