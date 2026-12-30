# Buggy y Star Gamble: el final de la caída del puente

> Estado: programado, pendiente de la prueba del usuario · Última revisión: 26/12/2026

Lo que pasa al caer del puente de W12 (él, 25/12/2026): Raymond ya no deja ir al jugador. El star power es lo único que tiene contra ella y nadie puede quitárselo, salvo **Buggy**, una IA pequeña que hizo solo
para eso. Es su mascota. La canción por dentro (fases, manos, robo), en `songs.md`; el port, en `docs/SONG_PORTS.md`.

## Qué pasa

1. BF cae del puente (`BridgeFall`): recto, por debajo de los dibujos del mapa y sin hacerse pequeño, con el sonido de caída de DELTARUNE. Después, a oscuras, la charla de `RaymondFallState` (`fall_dark`, `fall`, `fall_plan`).
2. Se apaga todo. Solo su voz: le dice a Buggy que acabe rápido (`fall_buggy`).
   Y aparece **Buggy** (él, 26/12): la primera vez, un trozo del vídeo final del mod desde «You haven't seen ANYTHING yet!», con su risa, hasta que la tele se apaga (25 s; se salta manteniendo ESPACIO). Lo de
   antes en ese vídeo no se usa: habla de una canción ya ganada. Las demás veces (al volver a cruzar el puente o abrir el juego a mitad), solo la risa a oscuras, 4 s.
3. **Star Gamble**, sin nodo en el mapa. El contador empieza en el star power del jugador y se ve desde el principio. Sin cartas, objetos, maldiciones, botplay ni modificadores; no apunta récord ni logros.
4. **Se pierde con la vida o con las estrellas a cero.** La pantalla de ERROR pregunta **GIVE UP?**, empezando en NO:
   - **NO**: otra vez desde el principio, con todas las estrellas. Las veces que haga falta.
   - **YES**: el **final secreto de Buggy** (`ending4`): se queda sin una sola estrella y Raymond le quita el alma. Sus viñetas y los créditos la primera vez. BF vuelve al nodo de Godspeed, antes del puente, con todo como estaba.
5. **Ganar**: un error de Windows dibujado dentro del juego (`StarGambleErrorState`) dice que va a recargar lo robado, y se vuelve al menú principal, como acababa antes este evento. Vuelve todo el star power **menos el de los Star
   Shards**, que se pierden de verdad («robados por errores del exe»).

## Reglas (invariantes)

- El robo va en partes de las estrellas del principio: cuesta lo mismo con 20 que con 400.
- Nunca se puede acabar con todas: el goteo no se para.
- Salir desde la pausa es como no haber cruzado el puente: BF, en Godspeed. Al volver a cruzarlo, sin repetir la charla larga (`fall_again`).
- Cerrar el juego a mitad: al abrirlo, ella lo dice (`fall_buggy_back`) y Star Gamble empieza otra vez.
- En Freeplay sale cerrada («? ? ?») hasta haberla jugado contra Buggy (`starGambleSeen`); allí se empieza con 100 estrellas, como en el mod, y no pregunta.

## Archivos

| Archivo | Papel |
|---|---|
| `source/objects/BridgeFall.hx`, `source/states/RaymondFallState.hx` | La caída y la charla; qué hacer al ganar, rendirse o salir |
| `tools/ports/star_gamble_intro.py` | Saca `assets/videos/star-gamble/intro.mp4` y la risa (`sounds/star-gamble/laugh.ogg`) de `poststargamble.mp4`. El mod no trae la risa suelta: lleva la música del vídeo por debajo |
| `source/backend/StarGamble.hx` | La canción en la historia: `begin(estrellas)`, `onEnd`, `onQuit` |
| `source/states/stages/StarGambleStage.hx` | Las tres fases, el contador, las manos, el robo y el movimiento de las flechas |
| `source/substates/StarGambleOver.hx` | La pantalla de ERROR y GIVE UP? |
| `source/states/StarGambleErrorState.hx` | El error de Windows |
| `source/backend/RaymondFinale.hx`, `source/states/RaymondFinaleState.hx` | El final secreto (`ending4`) |

Partida: `raymondFall` (0 sin pasar, 1 cayendo, 3 en la canción, 2 hecha), `raymondBad4` y `starGambleSeen`.

## Cómo se prueba

- `eventos.bat puente` (desde el mapa) y `eventos.bat buggy` (la partida que se cerró a mitad). Suelto, `herramientas.bat`, 3, `f13` a `f16` y `f19`.
- `-star-gamble <estrellas>` la abre como en la historia; `-sg-bot`, con el bot; `-sg-ignore`, el bot no salta ni ataca; `-sg-stars <n>`, otras estrellas; `-sg-win <s>` y `-sg-lose <s>`, ganada o perdida a esos segundos. Con `-raymond fall -fall-gamble`, derecho a la canción con los finales de verdad; con `-fall-again`, como al volver a cruzar el puente (la risa a oscuras).

## Historial

- 30/12/2026: la risa de Buggy, 7 dB más fuerte, en el sonido suelto y en el vídeo de su entrada (`LOUDER`, en `tools/ports/star_gamble_intro.py`).
- 26/12/2026: Buggy y su risa antes de la canción.
- 25/12/2026: hecho. Ese mismo día, él cambió lo de perder: antes llevaba directo al final secreto.
