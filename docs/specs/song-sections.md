# Secciones especiales de una canción: almas, hojas de dibujo y 6 teclas

> Estado: hecho, pendiente de la prueba del usuario · Última revisión: 29/12/2026
> De dónde sale: `PLAN_CORRECCIONES_24-12.md`, secciones 6, 7 y 8

Tres cosas que cambian por un rato cómo se juega una canción. Las tres se colocan en huecos sin notas del jugador (las 6 teclas empiezan en uno y siguen hasta el final).

## Archivos

| Archivo | Papel |
|---|---|
| `source/states/stages/objects/SoulPhase.hx` | La caja y el alma: modos, patrones, bot. Lo de cada canción, en `forSong` |
| `source/states/stages/objects/SoulAttack.hx` | Un ataque: dibujo, velocidad, zona que hace daño y regla de color |
| `source/states/stages/objects/SoulBlaster.hx` | El Gaster Blaster: entra, abre la boca, dispara y sale despedido, como en Undertale |
| `source/states/stages/objects/SketchPages.hx` | La hoja que se completa, dentro de una canción: cuándo cae, el «DRAW!» y lo que cobra |
| `source/states/stages/objects/SketchSheet.hx` | La hoja en sí: el papel, el lápiz, el tiempo y la nota. También la usa el teatro de W14 (`drawing-show.md`) |
| `source/states/stages/objects/SixKeys.hx` | El paso a 6 teclas |
| `source/states/stages/extras/` | `SoulExtra`, `SketchExtra` y `SixKeysExtra`, que los crean (`SongExtras.make`) |
| `assets/shared/data/song_extras.json` | Los segundos de cada alma y de cada hoja (`soul`, `sketch`), de `tools/song_extras.py` |
| `assets/shared/data/sketches.json` | Los dibujos: `image`, lo que se ve en la hoja; `done` y `todo`, sus trazos, para puntuar y para el bot. De `tools/build_sketches.py`, que los saca de `art/raymond/sketch/` (los de su Gemini) a `images/sketch/` |
| `assets/shared/data/six_keys.json` | Cuándo cambia cada canción y qué notas pasan a los carriles nuevos, de `tools/six_keys.py` |
| `tools/build_soul_art.py` | Dibujos y sonidos de las almas |

## Almas

| Modo | Cómo se juega | Canciones |
|---|---|---|
| Roja | Libre. Los ataques **celestes** no dan si no te mueves; los **naranjas**, si no te paras | Cat Patella, Thermal Shock, Cataclysm, Perseverance, Mondaylovania, Choma |
| Azul | Con gravedad: se salta, más alto si se mantiene. El suelo puede cambiar de pared, y el corazón se gira de golpe con él (la punta al suelo). Mientras vuela hacia la pared no se maneja, y ahí no le dan | The Uprising, Cataclysm, Kinemorto, Choma |
| Verde | Quieta, con un escudo hacia cuatro lados. Las lanzas amarillas cambian de lado al final | Cornered, Cataclysm, Choma |
| Amarilla | Boca abajo; dispara con ESPACIO | Blackened (mentiras), Birdbrain (pájaros), Choma (estrellas) |
| Morada | Por tres hilos | World of Chaos, Choma (corredores de tinta) |

- **Teclas propias** (él, 25/12/2026): Options > Controls, **SOUL** (`soul_up/left/down/right`, flechas o WASD, y `soul_shoot`, ESPACIO o Z). Valen también para el alma de Heatwave y las de Choma, y para Isaac en SteamUnlocked. Encima de la caja se explica cada modo la primera vez que sale, con las teclas que haya puestas.
- Un golpe quita **un 25 % de la barra** (30 % en Thermal Shock, Blackened y Cataclysm; 20 % en Cat Patella), cuenta en `attackHits` y deja 0,7 s sin daño. Era la mitad hasta el 25/12/2026: él pidió que castigara más. **Ninguna carta ayuda**, tampoco en Cat Patella.
- **Gaster Blasters como en Undertale** (él, 29/12/2026, por Mondaylovania: «que la animación de los disparos se vea igual que la de Undertale»): los pasos y los números de su `obj_gasterblaster`, del repositorio que pasó él (`Giaxeri/Determination-Battle-Simulator`, `src/sans_bullets.js`), a 30 fotogramas por segundo. Entra girando desde fuera de la pantalla, un tercio de lo que le falta cada fotograma; abre la boca en los cuatro de antes de disparar; el rayo crece en cuatro, late y cruza la pantalla entera mientras la cabeza sale despedida hacia atrás; y se afina hasta apagarse.
  Dispara a los 0,8 s de salir (0,95 el del alma azul), como antes, y daña de 0,03 a 0,32 s después. Los de color, que cogen la caja entera, son varios en fila. Vale para todas las que los usan, Choma incluida; los de Heatwave son los de su mod.
  El carril marcado antes del disparo es nuestro: en Undertale no lo hay. Se ha dejado muy flojo.
- **Los empujones del alma azul** (`slam`: The Uprising, Cataclysm y Choma, y en la lista de Kinemorto, donde no llega a salir: es el séptimo y su hueco da para cinco; él, 30/12/2026: que no den golpes injustos, que hay misiones de no recibirlos). Van por pasos:
  1. Medio segundo antes (`PUSH_WARN`) la pared a la que va se marca en azul, con flechas hacia ella y el «!» de Undertale (`snd_b`). El alma se sigue manejando.
  2. Al empujar, lo que estuviera cruzando se apaga y ya no hace daño. Lanzada no le dan, ni en los 0,35 s de después de caer (`LANDING`).
  3. Los pinchos de la pared asoman 0,8 s después del empujón, con su franja roja, como antes: esos sí se saltan.
  4. El patrón siguiente espera lo que dura el aviso (en pulsos enteros), para no llegar con los pinchos fuera.
- **The Uprising, cuatro ratos** (él, 30/12/2026; antes, dos): 0:55, 1:56, 2:15 y 4:14, siempre en turnos del rival, con patrones más separados y un 15 % más lentos (`paces`, `speed` en `SoulPhase`). La lista de patrones sigue donde se quedó al cambiar de rato (`carriesOn`), para que no empiecen todos igual.
- **La roja de Cataclysm, solo Gaster Blasters** (él, 30/12/2026): blancos, en cruz, celestes y naranjas, sin huesos.
- Heatwave lleva la suya, la del mod (desde el 29/12/2026 también da el logro *Heart to Heart*), con golpes más fuertes desde el 25/12/2026: 15 % (antes 5 %) y los Gaster Blasters, 25 % (antes 15 %); ahí las cartas sí valen. En SteamUnlocked un golpe ya quitaba el 25 %: sigue igual.

- **Choma** (29/12/2026) es la única con las cinco almas, en dieciséis batallas desde el 30/12/2026: seis en turnos del rival y, desde que están los tres, una en cada descanso (él). No sale de `song_extras.json`: la crea su escenario (`ChomaSoul`, en `ChomaMechanics.hx`) y
  dónde cae cada una, con qué patrones y si la tapa un cartel de Bendy va en `data/choma_mechanics.json` (`tools/choma_mechanics.py`). Tuvo dos almas inventadas aquí, la celeste y la naranja, que él quitó: no son del juego original. **Los ataques celestes y naranjas de la roja sí lo son, y se quedan.**
  Para que se entienda de dónde viene cada golpe (él, 30/12/2026): lo que da se pone rojo un momento, la vida va debajo de la caja, la regla de los colores se dice cada vez y la amarilla explica qué hacer siempre que sale. Las estrellas de la amarilla, además, **no se pintaban**: `add` esconde lo que se mueve hasta su primer recorte, así que un ataque que se mueve con `clips = false` necesita `spr.visible = true` después. **La zona que hace daño tiene que ir donde se ve el dibujo**: comprobarlo, con una captura, en cualquier ataque nuevo sacado del atlas de un mod.

## Hojas de dibujo

- **Antes de cada hoja, «DRAW!» en grande** (él, 26/12/2026), con el sonido de «Go», y debajo «TRACE THE RED LINES» (que se calca lo rojo; también es el título de la hoja): entra 0,45 s antes del hueco (siempre hay al menos eso sin notas) y la hoja cae 0,5 s después de su hora.
- **Los dibujos son suyos, hechos con su Gemini** (26 a 28/12/2026): 38 hojas (siete fumos, doce imágenes de los códigos, cinco iconos y catorce `meme_*`), sus imágenes sin tocar en `art/raymond/sketch/`; la de los iconos (`icons.jpg`) la parte en cinco `build_sketches.py` (`PARTS`). La hoja los enseña tal cual, lo hecho en negro y lo que en su imagen va de color, en rojo, **para repasarlo encima**. Cada hueco tiene cinco o seis y sale uno al azar, sin repetir en la canción: Weathergirl 1 (`carried_away_1`, `carried_away_2`, el de pie o `good_end`), Weathergirl 2 (el clásico, `fatherson`, `fernfern` o `happy_crima`), Teto the 31st (el kart, `carried_away_3` o la troll face), Ievan BF Mix 1 (la entrevista, `best_movie` o Valorant), Ievan 2 (el carné, `3_forms` o la cabeza de fumo), Bake no Hana (el gohei, `carried_away_4` o el V-Buck) y Terminated (la oficina, `crima_again`, LoL o `carried_away_5`). Las que más hay que dibujar van en los huecos largos, y en `-sketch <nombre>` vale cualquiera, esté o no en ese hueco. Se cambia en `song_extras.py` y `song_extras.json`.
- **El cursor es el ratón de Windows** (él, 26/12/2026: nada de lápiz). Con mando o con el bot, que no tienen ratón que seguir, la flecha roja de No Party.
- **Castigo y premio** (la barra entera es 2; él, 26/12/2026): una hoja en blanco quita el **55 %** de la barra, así que **dos sin dibujar matan** (y una sola, si se llega con menos del 55 %); 30 %, −27,5 %; 59 %, casi nada; de 60 a 85 %, nada (**se aprueba con 60**); de 85 a 100 %, cura hasta un 17,5 %. No cuenta como fallo y no toca las misiones; los objetos que salvan la vida valen.
- Cae una hoja con un calco **a medio hacer** (él, 26/12/2026: como el minijuego de «Blank» en *Frickbear's 3*): una parte ya está en tinta y **se completa lo que falta**, que va en rojo. Se hace con el ratón (o con la tableta) y el botón derecho empieza de nuevo. **Al acabarse el tiempo se entrega sola con lo que lleve** (él, 26/12/2026); ESPACIO la entrega antes (con mando, el botón de aceptar; el aviso dice el que toque), pero no si está en blanco.
- **Lo que falta es una sola zona grande y seguida** (él, 29/12/2026: antes eran trozos sueltos por toda la hoja). La elige `build_sketches.py`: crece desde un trazo por lo que tiene al lado hasta 1.500 px de línea, y 850, 950 o 1.200 en Bake no Hana, Terminated e Ievan, que tienen huecos cortos (`BUDGET`, `SMALL`). Salen de 500 a 2.200 px y de 16 a 19 trazos, según el dibujo.
- **La nota es la precisión de verdad** (él, 29/12/2026: que con un calco regular no se pase de 90): cuánto de lo rojo lleva tinta encima, por cuánto de la tinta va por lo rojo. Cada punto vale entero hasta **3,5 px** de su línea y nada a partir de **11** (`NEAR`, `FAR` en `SketchSheet`); repasar lo negro a menos de 4 px ni suma ni resta (`BESIDE`). Sale en porcentaje, con un comentario. No cambia ninguna misión. El papel es blanco.
  Medido con personas simuladas en los 38: con cuidado, 99 de media; normal, 93 (31 de los 38 pasan de 90); regular, 79 (solo dos); con prisa, 62; a lo loco, 52. Garabatear la hoja entera, 5. Con las reglas de antes daban 100, 98, 93, 81 y 73.
- **Cambió la exigencia, no lo que cuesta fallar** (él, 29/12/2026): se sigue aprobando con 60 y curando desde 85.
- El lápiz es de 9 px de grueso (él, 28/12/2026: «que el trazo se vuelva un poco menos grueso»; antes, 12). La nota no mira el grosor, sino lo lejos que va de la línea.
- **Los ocho del 28/12**: `meme_ciervo_chibi` y `meme_ciervo_saludo` en Bake no Hana, `meme_wifi_sakuya` en Terminated, `meme_tele_abrazo` en Ievan BF Mix 1, `meme_sombrero_ojos` en Ievan 2, `meme_terraria` y `meme_platino_undertale` en Teto the 31st. **`meme_abuela` no sale en ninguna canción**: solo en el teatro de MariSAD, la última (él, 28/12; `drawing-show.md`).
- **Las seis del 27/12**: `meme_kitasan` en Weathergirl 1 y `meme_fusion` en Weathergirl 2, `meme_evolution` en Teto the 31st, `meme_circus` y `meme_cirno` en Ievan BF Mix y `meme_number` en Terminated. Salen al azar con las que ya había en ese hueco; para ver una, `-sketch <nombre>`.
- **Los sonidos son los de «Blank» de *Frickbear's 3*, que trajo él** (27/12/2026; sin tocar en `art/raymond/sketch/sonidos/`): `page` al caer el papel, `draw` en bucle solo mientras se dibuja, y al entregar `bad`, `good` o `great`. Su tabla tenía los cortes en 20, 40 y 60 %;
  aquí van con los que ya cobran o curan: menos de 60, mal; de 60 a 85, bien; más de 85, increíble.
- La peor nota de las hojas va a `PlayState.ownScore`: la misión `own` de Weathergirl (las dos con un 60 % o más; 27/12/2026).
- Weathergirl (dos hojas), Teto the 31st, Bake no Hana, Ievan Polkka BF Mix (dos) y Terminated. En Ievan, los puerros que caían en esos segundos se quitaron.

## El espejo de Yourself y las notas de dúo (28/12/2026, ideas mías aprobadas por él)

- En `source/states/stages/extras/StarRoadExtras.hx`; sus dibujos y sonidos, con `tools/build_star_road_songs.py` (del espejo de *Hit Single*).
- **Yourself, el espejo**: mientras la pantalla está partida (hasta `YourselfStage.MIRROR_UNTIL`), cada fallo abre una grieta más en el cristal (los trozos del dibujo roto del mod, aclarados: en su azul oscuro no se veían). Con siete se rompe («SEVEN YEARS OF BAD LUCK») y, hasta el final, acertar cura la mitad; un corazón partido junto a la barra lo recuerda.
  Las grietas se quedan puestas hasta que el cristal se rompe del todo (`brokenStage`, 81,6 s), aunque desde `MIRROR_UNTIL` (52 s) ya no salgan más.
  Las cuenta la misión «Don't crack the mirror» (`gauge` 0). Un fallo que tapa un objeto o una carta tampoco agrieta.
- **Happy Ending, el dúo**: las notas en que BF y GF cantan a la vez (`GFBF Character Sing`) van **doradas enteras** (5B, él), curan el doble y quitan el doble. Las falladas las cuenta «Never miss a duet note».
- Ninguna carta quita ninguna de las dos.

## 6 teclas

- Butcher Vanity (desde 2:10; 29/12/2026, las de Scarlet, que vuelve a su chart), Paracetamol, Casanova, Pop-a-Corn y Miku, además de Rempalago, que ya las traía. **Solo en canciones fáciles o relativamente fáciles** (regla del usuario, 24/12/2026: al
  jugarla se quitaron de Rabbit Hole, Night of Nights, OEEA y Lunadial). El modelo es Rempalago: unas 3 notas por segundo y un descanso antes del cambio. Los controles son los de Rempalago (S D F J K L; Opciones > Controles, 6 KEYS).
- **El chart no se toca.** Son las mismas notas en el mismo momento; `six_keys.json` solo dice cuáles pasan a los dos carriles del centro, y nunca más de una de cada cuatro.
- Cuatro segundos antes sale la cuenta atrás con la tecla de cada flecha. Las cuatro de siempre se abren y aparecen las dos nuevas.
- Las dos del centro son las de Rempalago: el carril 4, una flecha **a la derecha** amarilla, y el 5, una **a la izquierda** azul violeta (`← ↓ → ← ↑ →`). En las pieles que no admiten colores se gira el tono de la roja y de la morada (`ColorSwap`).
- Con la carta morada las seis están puestas desde el principio y nada se mueve.

## Las mismas canciones en 4 teclas (30/12/2026, él)

El efecto del Heart Locket (`items.md`, «Key items»): se elige en el menú previo (`4 KEYS`) o en las cartas del Freeplay. `source/backend/FourKeys.hx`; datos, `four_keys.json`, de `tools/four_keys.py`.

- **El chart no se toca.** Las cinco que pasan a 6 a mitad (Butcher Vanity, Paracetamol, Casanova, Pop-a-Corn y Miku) ya tienen debajo su chart de 4: basta con no crear su `SixKeysExtra`.
- Violent, Vivacious, Execution Clap, Fantasy Girl 01, Future Sound e Ievan Polkka (las dos): las notas de la tecla del medio pasan a ser una flecha normal en un carril libre (`add`); si en ese momento ya hay dos flechas a la vez, no se pone (`-1`: una en Fantasy Girl 01).
- Rempalago: las de los dos carriles del centro pasan a uno de los cuatro (`swap`).
- **Nunca una encima de otra**: ni a menos de 110 ms en el mismo carril, ni dentro de una larga, ni un tercer dedo. El programa lo comprueba al acabar.
- La misión `space` de esas canciones no se puede sacar así (`PlayState.spaceMisses` se queda en -1); las demás, igual. Para probar: `-song <canción> -4k`.

## Invariantes (no romper)

- `SixKeys.update` va después de quien mueva las flechas (ArrowMods).
- Las notas de los carriles 4 y 5 no llevan chispazos: solo hay cuatro colores.
- Mientras hay un alma o una hoja, `PlayState.phase` es verdadero.
- La caja del alma (`camOther`) se crea al empezar la canción, así que al abrirse se vuelve a poner encima de todo (`SoulPhase.raise`): un vídeo cargado
  después (el segundo de Cataclysm) la tapaba entera y la sección de 347 a 361 s era invisible (26/12/2026).

## Cómo se prueba

Con el bot, el alma esquiva sola y en el registro sale `ALMA <modo>: patrones, golpes, del bot`; `-nododge` la deja quieta. El bot calca solo; `-autodraw <0-100>` elige con cuánto acierto, y sale
`DIBUJO <hoja>: %`. Las 6 teclas las toca el bot de siempre.

El bot del alma azul no es perfecto (solo prueba cuatro saltos), pero desde el 26/12/2026 ve los pinchos de la pared antes de que asomen y pasa The Uprising entera sin un golpe; en Cataclysm y Kinemorto, 0 o 1. Que sus ataques se pueden esquivar siempre está comprobado con un cálculo (24/12/2026): la misma física, todos los movimientos posibles cada 0,05 s
y 35 secuencias al azar de saltos, puertas, dobles y golpes de pared; ninguna se queda sin salida. Los rayos de Kinemorto no entraban en ese cálculo: avisan 0,95 s antes y se sale de ellos andando 0,2 s, y el bot pasa Kinemorto entera sin un golpe.

Los Gaster Blasters del alma roja (Cataclysm, 30/12/2026): salen como poco cada 1,4 s y cada disparo ha acabado a los 1,12, así que nunca hay dos a la vez. Simulados con las mismas reglas, un jugador que tarda 0,5 s en reaccionar los esquiva todos en 400 secciones.
Mirando por delante, el bot cuenta el rayo ya con todo su ancho (`SoulAttack.growX` y `growY`): antes se arrimaba en los cuatro fotogramas en que crece y se llevaba de 1 a 3 golpes que no eran culpa del ataque; ahora, ninguno en los dos huecos.

## Historial

| Fecha | Cambio |
|---|---|
| 28/12/2026 | Ocho hojas nuevas (38), lápiz más fino y menos margen |
| 28/12/2026 | `code_3_forms`, `code_crima_again` y `code_good_end`, más nítidas: enseñan su imagen original encogida, como los `meme_` |
| 28/12/2026 | El espejo que se agrieta en Yourself y las notas de dúo en Happy Ending |
| 26/12/2026 | «DRAW!» en grande antes de cada hoja |
| 30/12/2026 | Las canciones de 5 y 6 teclas se pueden jugar en 4, con el Heart Locket |
| 26/12/2026 | Los dibujos son los de su Gemini (fumos y códigos), se repasan encima con un lápiz gordo y hay varios por hueco (antes: calcos míos en puntos) |
| 26/12/2026 | Los dibujos son calcos de las imágenes de fumo, con la imagen debajo, y el cursor es el ratón (antes: fumos dibujados a mano y un lápiz) |
| 26/12/2026 | La hoja llega a medio hacer y se completa; los dibujos pasan a ser fumos (antes: se calcaba entero un muñeco, un sol, una baguette, una flor, un puerro, unas notas y un oso) |
| 25/12/2026 | Con mando: la hoja se entrega con aceptar y las 6 teclas enseñan sus botones. Con Curse of the Wicked, las letras van en espejo con las flechas. Al volver a mitad de un alma (jeringa o punto de control) se empieza desde ese segundo. En Perseverance, un roce no quita la estrella |
| 25/12/2026 | Las dos flechas del centro ya no van en diagonal: son las de Rempalago |
| 24/12/2026 | Las 6 teclas pasan a canciones más fáciles: entran Paracetamol, Casanova, Pop-a-Corn y Miku |
| 25/12/2026 | Hoja blanca y calco más exigente (también en No Party); las flechas centrales de las 6 teclas, → amarilla y ← azul, como en Rempalago |
| 24/12/2026 | Cinco modos de alma en once canciones, hojas de dibujo en cinco y 6 teclas en otras cinco |
| 25/12/2026 | El alma tiene sus teclas (SOUL, en Controles) y sus golpes quitan el doble |
| 26/12/2026 | Lanzada contra una pared, el alma azul no recibe golpes hasta que llega: el jugador no la maneja y podía cruzar un hueso |
| 30/12/2026 | Los empujones del alma azul avisan medio segundo antes, apagan lo que cruza y no dan golpes al caer; la roja de Cataclysm, solo con Gaster Blasters |
| 27/12/2026 | Seis hojas nuevas (30) y los sonidos de «Blank», traídos por él |
| 30/12/2026 | Los mismos dibujos, con una sola zona roja, grande y seguida, y la nota mide la precisión (antes, ocho píxeles de margen y todo lo de dentro valía igual) |
| 29/12/2026 | Choma: siete almas, con dos modos nuevos (celeste y naranja) |
| 30/12/2026 | Choma: fuera la celeste y la naranja; una batalla en cada descanso de la fase final; los golpes, donde se ven |
| 29/12/2026 | Las 6 teclas de Scarlet pasan a Butcher Vanity (W3), con el sí de él |
