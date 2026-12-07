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

- Reestructuración de mundos (07/12/2026): W0 a W9 hechos, sin probar (W4-W9 hechos de noche, sin él). Lo que
  decidí yo y él tiene que revisar: en W5-W7 dónde van la tubería gris y la salida (el mod no las tiene); W5 sin jefe
  (8 jefes para 9 castillos); metronome adaptado a W6 (Star Metronome, campo de estrellas); en W8 la gris junto a la
  verde de llegada; en W9 la columna de la tienda solo se alcanza por la gris; los palacios del "!" son niveles
  normales; W7 sin el Bowser volador ni los rayos del mod. Puentes de SMW: el arco de W3 se apoya en pilares de la
  fortaleza (esquinas y w3-1); orillas de W3 y W8 movidas para que los pilares no se corten;
  escalera de peldaños en paredes marrones y agarres en las de piedra (lo decide el color). Él irá mundo por mundo
  con sus ajustes.

## Por decidir (él)

- Prey: los suelos deducidos (`python tools/ports/prey.py --debug-floors=<carpeta>`).
- ¿Borrar los mundos de prueba (`test_graph`, `test_subworld`, `test_world2`, `test_hub`)?
- Sustituto para `key_door`/`gaster_door` (Mario's Madness no tiene puertas).
- Música de W2, W3 y W5-W9 (W2 y W3 llevan de momento la de los mundos 1 y 4 de Mario's Madness).
- Cuál de los prototipos de `art/world_prototypes/` se convierte en mundo.
- Montañas en cresta y las paletas de nieve/desierto/cueva en tiles de SMW.

## Aparcado (cuando él lo diga)

- Logros por canción: precisión, menos de 10 fallos y uno especial (p. ej. 7 esmeraldas, esquivar todas las lenguas).
- Hakurei II: balas con colisión de verdad.
- Escenas solo de historia: final de Mondaylovania, Cataclysm (vídeo y créditos), Golden Land (`cutscene2.mp4`).
- Condiciones de salida secreta dentro de la canción (hoy: fallos, precisión o la canción).
- Dificultad por nodo (el campo `difficulty` existe pero no se usa).
- Elegir el mundo inicial desde el editor.
- Contenido: canciones de verdad para W2-W9 y el mundo final W10.

## Problemas conocidos

- Bajones cortos de FPS en Mondaylovania (peor segundo 50) y Found You (43).
- En la release, capturar con PrintWindow durante Cataclysm la llegó a colgar.
- El rótulo BOTPLAY a veces sale jugando él: sin causa encontrada.
- Suposiciones sin confirmar: anuncio de Endless JP en la tele, game over de Golden Land centrado, Amy de Found You,
  Undyne de Cornered sin reducir (~766 MB).
