# El teatro de MariSAD (W14)

> Estado: hecho y en el mapa, pendiente de la prueba del usuario · Última revisión: 30/12/2026
> Diseño, números y lo que decidió él: `docs/PLAN_DIBUJO_MARISAD.md`

De Ballistic a Mesmerizer, MariSAD cae del cielo, le dice a BF dónde ponerse y le cae un rayo. Despierta en una cápsula de cristal, en un teatro con público, y tiene que acabar **los 38 dibujos** de la
mecánica. Con un 85 % o más no pasa nada; por debajo, cuanto peor la nota, más estrellas del contador se bebe Buggy por una cuerda.

## Archivos

| Archivo | Papel |
|---|---|
| `source/objects/events/MariSurprise.hx` | El evento del mapa: ella cae, las cuatro órdenes (BF lo mueve el jugador) y el rayo de `MapStorm` |
| `source/backend/DrawingShow.hx` | Dónde está, cuántas veces se ha intentado, las estrellas con las que se entra, las frases y adónde se va después |
| `source/states/DrawingShowState.hx` | El teatro entero: presentación, desafío, perder y ganar |
| `source/substates/ShowPauseSubState.hx` | Su pausa: seguir o irse |
| `source/objects/show/ShowStage.hx`, `ShowHud.hx` | La sala (a ×3) con todos los personajes; el contador, la nota y las frases cortas |
| `source/objects/show/ShowCrowd.hx` | El público: cada uno con su ritmo y sus posturas, todos de un solo atlas (`crowd`) |
| `source/states/stages/objects/SketchSheet.hx` | La hoja, el lápiz y la nota: **la misma pieza que usan las canciones** (`SketchPages`) |
| `assets/shared/data/drawing_show.json` | `tiers` (lo que quita cada nota), `pad` (1,5: lo que se alarga el tiempo con mando) y `acts`: los dibujos de cada acto, con sus segundos, de menos a más que dibujar |
| `assets/shared/data/raymond/drawing.json` | Todo lo que dicen. Se edita en `dialogos.bat` |
| `tools/build_show.py` | Hace `images/raymond/show/`, `images/overworld/events/marisad_map*.png` y los sonidos `raymond/show/` desde `art/raymond/show/` |
| `tools/story_music.py` | Sus músicas, con el bucle cosido (`SEAMS`): `raymond/show_before` (la del hub de *Power Star Archives*, `Floor1`) y `raymond/show` (*CACO_PHONY*, de su carpeta `musica-caco-phony-y-2much2bear`), con su parte final aparte, `raymond/show_end` |

## Datos

- `showTries`: las veces que se ha empezado. Está en `ProgressSetter.STORY_FIELDS`.
- `mapEvents` lleva `w14-show` **solo al ganar**: hasta entonces el evento vuelve a saltar en ese camino.

## Comportamiento

- **Las órdenes**: izquierda, abajo, un poco arriba y un poco al frente, con las teclas del mapa. A los tres segundos sin moverse, una flecha dice hacia dónde. Desde la segunda vez, solo hay que llegar a la cruz.
- **El desafío**: cuatro actos (10, 10, 9 y 9 dibujos). Cada hoja tiene su tiempo; ESPACIO la entrega antes y, al acabarse, se entrega sola. La nota es la de las canciones.
- **Lo que quita cada nota** (él, 30/12/2026: estaba «muy apretado»): 85 o más, nada; de 70 a 85, **10**; de 60 a 70, **20**; de 50 a 60, **30**; menos de 50, **50**. Del 29 al 30/12 eran 90, 80, 70 y 60, con 40 de tope. **Solo del contador** (él, 28/12): las estrellas de verdad no cambian. La tabla está a la derecha mientras se dibuja, y la nota cae en su fila.
- Buggy bebe un trago por cada 5 estrellas. Con 10 suena más flojo, nadie da un bote y no hay comentario; con 50, como siempre.
- **La nota mide la precisión** (él, 29/12: «en el 90 % de los casos no te sale por encima de 90 a menos que lo hagas regular»): las reglas, en `song-sections.md`, «Hojas de dibujo». Es la misma en las canciones; allí lo que cuesta fallar no cambió (se aprueba con 60).
- Los comentarios van con la nota, en los mismos cortes: menos de 50, tres; 50, 60, 70 y 85, uno cada uno, y otro desde 97 (`drawing_grade`).
- **A cero**: Raymond llama a Buggy, que ataca, y sale `ending4`, el final de perder Star Gamble. BF vuelve a Ballistic con el camino por pasar. **Se repite desde el principio** y ellas lo comentan.
- **Al ganar**: Buggy no puede con tanto Star Power y la cápsula revienta. BF aparece ya en Mesmerizer, con el camino libre para siempre.
- **El público no para nunca** (él, 28/12): 63 Toads y Koopas, cada uno con su desfase, su ritmo y su orden de posturas, y un botecito de un píxel en cada tiempo. Van más tranquilos mientras se dibuja (`calm`) y saltan al acertar, al fallar, entre actos y al ganar (`cheer`, que se contagia de uno a otro). Solo los para la pausa.
- **La pausa** tapa la hoja y para el tiempo. Irse devuelve a Ballistic, sin final.
- Cartas, objetos y maldiciones no cuentan. Sin premio ni estrella: el total no cambia (436 desde el 29/12/2026).
- Lo que dicen cambia si nunca se ha visto a Buggy (`starGambleSeen`) y si se ha pasado The Uprising.

## Invariantes (no romper)

- **Los dibujos no decoran la sala** (él, 28/12): no son pixel art y desentonan. Solo salen al dibujar.
- **Buggy es el del vídeo, con los retoques justos**, y el público, el de sus dos hojas de Toads y Koopas (él, 28/12): dos posturas de cada uno y sus espejos, nada dibujado ni estirado.
- **Dos músicas** (él, 28/12): `raymond/show_before` hasta que cae la primera hoja, también al reintentar, y `raymond/show` desde ahí hasta el final. Entre acto y acto sigue la misma, más baja. *CACO_PHONY* la eligió él el 29/12, tras oír también *2MUCH2BEAR*. Arranca con la primera hoja y da la vuelta cada 1:35, del último estribillo al mismo compás del primero, sin parar.
- **La canción acaba con el desafío** (él, 29/12): al entregar el último dibujo, o al quedarse sin estrellas, `endMusic` pasa a `raymond/show_end` en el siguiente compás, y la escena va con esa música (`cue`), no con temporizadores. Ganando, Buggy tiembla, se atraganta en el parón (`HUSH`) y la cápsula revienta en el golpe (`HIT`); perdiendo, la música se corta mientras bebe y el remate es su risa. Si se cambia el archivo, medir otra vez `HUSH` y `HIT`.
- **Buggy se ríe cada vez que se pierde Star Power** (él, 28/12), en cuanto se lo traga, con `star-gamble/laugh`.
- **MariSAD, de pie** (él, 28/12: que no se la viera tanto corriendo). Los fotogramas de correr solo salen cuando se va. Al reventar la cápsula se queman **las dos**.
- La cuerda va de la cápsula a la boca de Buggy, sin huecos: quien se bebe el Star Power es él, y se tiene que ver.
- `SketchSheet` es de las dos cosas: al cambiarla, probar también una canción con hoja.
- Raymond aparece de golpe y, al irse, primero se va su dibujo y después el cuadro. MariSAD nunca se teletransporta.
- El evento no se da por visto en el mapa, sino al ganar (`DrawingShow.won`).

## Cómo se prueba

- `-raymond show -mute`, con los `-show-…` de `docs/guides/testing.md`. Con el bot: `-show-auto -show-fast`, y `-show-fail 3:85,7` para que saque un 85 en la tercera y suspenda la séptima.
- El evento: `-overworld world14 -event w14-show -mute`; BF anda y obedece solo.
- A mano: `raymond-escenas.bat`, `s1` a `s6`, o `eventos.bat teatro`. No tocan su partida.

## Historial

| Fecha | Cambio |
|---|---|
| 28/12/2026 | Hecho, con las maquetas aprobadas por él |
| 28/12/2026 | El público, siempre en movimiento y cada uno a su ritmo |
| 28/12/2026 | Dos músicas, la risa de Buggy en cada fallo, Raymond quemada al ganar y MariSAD de pie |
| 29/12/2026 | *CACO_PHONY* en el desafío (él), con el bucle de estribillo a estribillo y su parte final en el cierre |
| 30/12/2026 | Los mismos 38 dibujos, cada uno con una sola zona roja, grande y seguida (él); nota más exigente; de 10 a 40 estrellas según la nota; BF pisa el suelo al ganar |
| 30/12/2026 | Notas más amables: desde 85 no quita nada; menos de 50, 50 estrellas |
