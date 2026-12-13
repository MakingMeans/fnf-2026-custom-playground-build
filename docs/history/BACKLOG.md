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

- Mundos del 13/12/2026 (W0-W10, W-1, WA, WB, WX y mapa principal): vistos en capturas, sin jugar a mano. Lo que más
  conviene mirar: los cruces W1 ↔ W2 y W1 ↔ W4 a nado y W4 ↔ W5 por el puente, sin transición, cómo se funde la música al cambiar de mundo, el modo explorar por todo el mapa principal, el puente de W5
  por el que se pasa por debajo, la enredadera de W6, los tres caminos de llegada a W-1 y la vuelta
  W-1 → W9 → W-1 por las tuberías moradas. También, las islas retocadas de W-1 y WX, y las rocas de W8.
- En su imagen de WX no se veían las islas tachadas en morado: se retocaron las irregulares (ciudad, la de `wx-3` y la de la
  tubería a W8) y las demás se dejaron. Si alguna de esas era de las tachadas, la versión de antes está en
  `.claude/maquetas-2026-12-13/v1/`.
- Lo que decidí yo y él tiene que revisar: pasar el nivel del agua (`w1-8`) abre a la vez W2 y el anillo de rocas; el
  palacio amarillo se abre con `w1-1`; en W2, la tubería gris se abre con el castillo de la derecha y la verde, con el final; sin
  lava, el humo del cráter sobra y se quitó; en W3, la mancha morada de su imagen es el vacío de la tienda de Gaster; en WA y WB
  los carteles dicen A y B (en sus capturas, 19 y 7). En W4 se apartaron dos árboles para el camino a W5. En WX, los colores
  del «mundo del volcán» de antes son los rojos del primer volcán (no los del desierto) y la ciudad es la isla de la
  izquierda de su dibujo; el nivel del puente se puede pasar viniendo de cualquiera de los dos lados.

## Mapa principal (cuando él lo diga)

- La estrella de la isla de WB lleva a W0, provisional: falta que diga su destino. Mientras, a los dos castillos de la isla no
  se llega jugando. Su mensaje sobre WB se cortó en «por otro lado el nodo con un camino»: falta que lo acabe.
- El mar de encima de W5 queda vacío al entrar WX, y también el de debajo de W1: sitio para las ideas de abajo.
- **Conexiones por decidir** (propuestas en `art/world_sketches/3_IDEAS_CONEXIONES.png`): W3 ↔ W4 (por el río), W7 ↔ WX (isla
  nevada en el hueco de WX) y la isla de WB (estrella desde W6 y, por el camino de detrás del castillo, a W10).
- Ideas para el mar, sin elegir (`art/world_sketches/1_IDEAS_MAR.png`): barco hundido (nivel bajo el agua), isla del
  tesoro (llave o EXP), remolino (atajo) e isla de los cuatro palacios (se abre con los cuatro "!").
- Minijefe de danmaku en el anillo de rocas de W1 (`w1-9`, hoy un nivel normal).
- Poner las 19 canciones en nodos, con sus secretos (`docs/CANCIONES.md`).
- El jefe de W2 (Dune Turntable) y su campo siguen siendo de desierto, y W2 ya no lo es.
- **Poderes de los interruptores** (13/12/2026, idea del usuario; solo pensarlo): serán ocho, uno por color. Antes de empezar
  un nivel se eligen hasta dos de los desbloqueados (uno o ninguno si no hay más) y en la canción se usan con una tecla:
  recuperar media vida, invencible 10 s, aguantar el siguiente golpe mortal... Falta que elija poderes, teclas y si cuentan
  para FC y salidas secretas. Los cuatro nuevos (naranja, morado, café y negro) no tienen mundo.

## Por decidir (él)

- Prey: los suelos deducidos (`python tools/ports/prey.py --debug-floors=<carpeta>`).
- ¿Borrar los mundos de prueba (`test_graph`, `test_subworld`, `test_world2`, `test_hub`)?
- Sustituto para `key_door`/`gaster_door` (Mario's Madness no tiene puertas).
- Música de W2, W3, W5-W10, WA, WB y WX (de momento, la de los mapas de Mario's Madness; W10 usa la de W7; WA, la de W3; WB,
  la de W8, y WX, la de W2).
- Salida de W10 (hoy solo se vuelve por donde se entra o por la tubería gris).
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
