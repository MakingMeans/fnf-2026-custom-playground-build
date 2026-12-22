# Correcciones de W1 a W3 (plan)

> Estado: **propuesta del 21/12/2026, sin programar.** Nada de esto está implementado: se leyó el documento de correcciones del usuario
> (`Correccionese w1-w3.docx`, 31 puntos y 12 imágenes), se comprobó cada punto en el código, los datos y el juego, y se prepararon maquetas.
> Las maquetas están en `.claude/maquetas-correcciones-w1-w3/` (local). Los números de cada punto siguen el orden del documento.
> Lo que decide el usuario, al final («Lo que tienes que decidir»). Lo que decidí yo, también al final.

Cómo leer cada punto: **qué pide** · **qué hay hoy** (archivo:línea) · **estado** (*confirmado* / *no se reproduce* / *por ver a mano*) · **arreglo** · **esfuerzo** (S = un rato, M = una
sesión corta, L = varias piezas) y riesgos · **maqueta**.

## Cómo se comprobó

Capturas del juego con el bot, siempre con `-mute`, sin tocar `funkin.sol` y sin teclado ni ratón: Violent (VS Vamp), Avulsion (146-207 s), Promenade (22-60 s),
el nodo de Cat Patella (`-overworld world3 -node w3-3`, sin escribir partida) y el danmaku (castillo 3: juego, pausa, game over, victoria, EXTRAS, elegir jugable).
Lo que no se puede ver con el bot (pulsar sin nota, colores de partículas al pulsar, el parpadeo de un fotograma) queda como *por ver a mano*.

---

## A. Canciones de W2

### 1. VS Vamp: la animación del botón de espacio (el del medio) al pulsarlo, mal alineada
- **Pide:** «la animación de presionar el botón del medio (el espacio) está desalineada; la idle está bien» (imágenes 1 y 2). Lo atribuye a W3, pero **son las canciones de VS Vamp (W2)**.
- **Hoy:** `source/states/stages/VampStage.hx:205-232, 302-313`: la tecla espacio es un sprite a escala 0,7; `strumAnim(name)` hace `animation.play` y luego `centerOffsets()` (deja la `y` y re-centra la `x`). En el atlas
  `assets/base_game/shared/images/vamp/game/space-note/strum.xml` el fotograma estático mide 146x69 y los `confirm` 217x132 con `frameX=37, frameY=30` dentro de un lienzo de 224x138.
  El mod original (`vs-vamp/scripts/modules/MiddleNote.hxc`) llama a `updateHitbox()` cada fotograma, anclado arriba a la izquierda y **sin** `centerOffsets`.
- **Estado:** *confirmado por lectura del código* (`centerOffsets` re-centra el lienzo de 224 px y corre el contenido del `confirm` unos 26-28 px a la izquierda, lo que coincide con la imagen 2). La captura de Violent no
  pilla el botón pulsado (el bot pulsa a ráfagas): verlo a mano.
- **Arreglo (S):** en `strumAnim` usar `updateHitbox()` y un `offset` fijo por animación (el `frameX/frameY` del XML) en vez de `centerOffsets()`; probar con las tres animaciones (`press`, `confirm`, `static`). Toca solo `VampStage.hx`.
- **Riesgo:** bajo; se ve en las ocho canciones de VS Vamp (Vamp, Your Reality, Paracetamol, Violent, Vivacious, Flintstone…).

### 2. Vivacious: la misión de precisión pasa del 80 % al 90 %
- **Hoy:** `world2.json`, nodo `w2-5`: `[{'type':'space'}, {'type':'accuracy','value':80}]`.
- **Arreglo (S):** cambiar `value` a 90. La lista de niveles y el menú previo salen solos (`PreSongSubState.describe`).
- **Riesgo:** el mundo es del usuario (guardado desde el editor): se cambia **a mano en el editor** o con un parche mínimo de ese número, nunca regenerando.

### 3. Carta morada «spam space»: más desarrollada, con candados y cuenta dinámica
- **Pide:** quitar la barra morada fea sobre el HUD (se solapa con el reloj), candados en las flechas, aviso más visible, **pulsaciones dinámicas según el tiempo hasta el turno de BF** («sobrado, no exacto»), maqueta y, si hay, barras de otros mods.
- **Hoy:** `PlayState.hx:1851-1965`: `PURPLE_PRESSES = 8` (fijo), `PURPLE_GAP = 2000` ms, medidor `purpleMeter/purpleFill` a `strum.y - 16` (10 px) sin aviso ni candados.
- **Estado:** *confirmado* (se ve en la maqueta 01 «hoy»).
- **Arreglo (M):** (a) pulsaciones = `clamp(floor(hueco_en_segundos × 3), 6, 24)`, calculadas en `startPurpleLock()` (ya conoce `next - end`); (b) candado (`items/lock.png`, 8x9, ampliado) sobre cada una de las 4 flechas del jugador, que vibra
  al pulsar; (c) aviso arriba como el «!! SPAM SPACE !!» de Avulsion (barra con borde morado y la cuenta en grande) o cuadritos (opción B); (d) el medidor fino sigue bajo las flechas.
  La barra del «Cuphead»/Avulsion es de este mismo proyecto, así que no hace falta copiar de otros mods.
- **HECHO (21/12/2026, bloque 3):** opción B. `startPurpleLock` calcula N, `purpleLayout` pone candados, cuadritos y rótulo `SPACE xN` (debajo de las flechas con el scroll arriba, encima con downscroll). Probado con `-card purple -purplebot` en Promenade, scroll arriba y abajo. Ver `specs/cards.md`.
- **Maqueta:** `01-carta-morada-candados.png` (hoy, A recomendada, B). **Riesgo:** el reloj en downscroll; la carta no debe salir en canciones sin hueco (ya no sale).

### 4. Carta «x» (naranja): el tic a más vida (20 %)
- **Hoy:** `PlayState.hx:1839-1841`: `updateOrangeClock` solo suena con `health <= 0.2` (el 10 % de la barra, que va de 0 a 2). Sonido `danmaku/timeout`.
- **Arreglo (S):** subir el umbral a `health <= 0.4` (20 % de la barra). Una constante nueva (`ORANGE_TICK_HEALTH`) con comentario.
- **Riesgo:** ninguno; cambia la sensación del límite, no la mecánica (ver pregunta si quiere que también el efecto empiece ahí).

### 5. GENERAL: tienda con cantidad según el hueco, bolsa llena y premio con bolsa llena
- **Pide:** en la tienda, elegir cuántos comprar limitado por el espacio libre; con la bolsa llena Gaster se niega y propone vender/tirar; si un premio de nivel llega con la bolsa llena, elegir qué tirar (de la bolsa o el premio) con confirmación.
- **Hoy:** `GasterShopState.hx:423-429`: `buy()` ya comprueba `OverworldData.getXP() < price || (bagItem && !Items.hasRoom())` y dice `YOU CANNOT CARRY MORE` (`items.json: full`); `askBuy` (l.459) solo pregunta SÍ/NO, una unidad. `Items.giveFromNode`
  deja el premio en el nodo si no hay sitio (`ItemGetSubState`: «Your pockets are full!»).
- **Estado:** *confirmado* (falta cantidad, oferta de vender y menú de tirar).
- **Arreglo (M-L):** `Items.freeSlots()`; en `askBuy` una fila «< N >» (máx = `min(hueco, XP/precio, 8)`); con 0 huecos, Gaster ofrece «SELL / BACK»; en `ItemGetSubState` con la bolsa llena, una cuadrícula con los 8 objetos y el premio,
  elegir uno para tirar y confirmar (o «dejar el premio en el nodo»). Cuidado con los objetos «de un uso» ya equipados y las cartas (no son de la bolsa).
- **HECHO (21/12/2026, bloque 3):** `< N >` con tope 8 (`maxQuantity`), `askFull` (SELL o BACK) y la cuadrícula de `ItemGetSubState` con confirmación (empieza en NO) y «dejar el premio». `Items.freeSlots` y `swapFromNode`. Ver `specs/gaster-shop.md` y `specs/items.md`.
- **Maqueta:** `05-tienda-cantidad-y-bolsa-llena.png`. **Riesgo:** el premio tirado es irrecuperable: la confirmación es obligatoria.

### 6. Avulsion: BF muy rojo un fotograma, Papyrus mal colocado y la cámara del spam-space rota
- **Pide:** (a) BF se pone muy rojo un fotograma; (b) Papyrus debe aparecer en el centro de la máquina en la que BF será absorbido, con la cámara centrada en él; (c) en el spam space la cámara (que enfocaba a BF) «se rompe» y mira al suelo, a la derecha y abajo; debe centrarse en BF (imagen 4).
- **Hoy:** `AvulsionStage.hx`: `PAPS_X 1780, PAPS_Y 1100, PAPS_SCALE 2.2`, centro medido en el primer dibujo (`papsCenter`), `targetPoint(line)` para la línea 2; sección de spam entre los pasos 2109-2238 (191,7-202,4 s);
  `hud.hurtColor = 0xFFFF0000; hud.setHurtTint(1,0,0)` en el 2109; `redOverlay`; la cara de la máquina `dtEyes` en (1769, 950).
- **Estado:** (c) **confirmado con captura**: a los 198 y 201 s BF está recortado arriba a la izquierda y la cámara mira al suelo (`avulsion-198.png`). (b) *por ver a mano*: Papyrus sale centrado en pantalla a los 146-180 s; no se puede probar que
  «no sea el centro de la máquina» sin su referencia. (a) *no se reproduce* (0 saltos de cámara >30 px y sin errores): hipótesis, el tinte rojo del icono (`setHurtTint`) y `redOverlay`, o un brillo de los ojos.
- **Arreglo (c, M):** en los pasos 2109-2238 fijar la cámara con `camFollow` en el punto de BF absorbido (no en `targetPoint`), con zoom propio; salir de ahí al 2238. (b, S): colocar a Papyrus en el centro de `dtEyes` (la cara de la máquina) y hacer que `targetPoint(1)` apunte a él.
  (a, S): limitar el tinte a un fundido de 3 fotogramas y comprobar si el fotograma rojo coincide con el paso 2109.
- **Maqueta:** capturas reales en `base/avulsion_160.png` y `base/avulsion_198.png`. **Riesgo:** la cámara de Avulsion tiene muchas pistas (eventos del chart): cambiarla a mano puede romper otros tramos.
- **HECHO (21/12/2026, bloque 4):** (c) desde el paso 2108 hasta el final la cámara va al punto de BF (`super.targetPoint(1)`, con los desplazamientos de su personaje: sin ellos caía abajo a la derecha); (b) Papyrus se mueve al centro de `dtEyes` y la cámara de la línea 2 apunta a ese centro («`targetPoint(1)`» del plan = la línea de Papyrus, que es la 2); (a) el destello rojo del 2108 entra al 45 % y dura 0,3 s (`flashTweak`, gancho nuevo en `CodenameStage`). Capturas: `b4-av3` (150 s Papyrus en la máquina; 198 y 201 s BF centrado). (a) no se ve con el bot: a mano. Ver `specs/songs.md`.

### 7. Dificultades de W2 y la mecánica de «cubrir» en Promenade y «Entity»
- **Pide:** Vamp 2, Your Reality 1, Promenade 3, Paracetamol 4, Violent 3, Vivacious 4, «Entity» 3, Flintstone 5; Promenade y «Entity» tienen una mecánica de **cubrir** para que el interruptor verde la anule; el nodo de Promenade pasa a **casa fantasma** (la marrón).
- **Hoy:** `freeplay.json`: vamp 1, your-reality 1, promenade 1, paracetamol 3, violent 2, vivacious 2, flintstone 4, godrays 2. (Otros sitios que guardan la dificultad: `tools/song_difficulty.py`, `docs/CANCIONES.md`.) Nodo `w2-3` Promenade es `level_dot mid_yellow`.
  La carta verde se comprueba con `play.distractionsHidden()` (`Cards.hx`).
- **Estado:** «Entity 3» = **Godrays** (suposición mía: es la otra del mod Entity; ver pregunta P1). Dificultades *confirmadas* (valores actuales arriba).
- **Arreglo:** dificultades (S): cambiar los ocho valores en `freeplay.json` y en `song_difficulty.py` (EXP = segundos × (0,5 a 1,5) según dificultad: la EXP de cada canción cambia; también los precios si dependen de ella). Nodo (S): `smw_house` `idle`. **Cubrir (M por canción):** una capa
  (niebla o tinta) en el HUD, controlada por `PromenadeStage`/`EntityStage`, que tapa partes de las flechas del jugador a ratos y no se dibuja con `distractionsHidden()`. Qué efecto exacto es una duda suya (P1).
- **Maqueta:** `09-promenade-entity.png` (b: con y sin carta verde) y `08-nodos-w2-w3.png` (casa fantasma). **Riesgo:** el nodo de W2 es de un mundo guardado por el usuario: a mano.
- **HECHO (21/12/2026, bloque 4):** cubrir = niebla oscura (`StrumFog`) en Promenade y Godrays, ciclos de 12 s desde el segundo 20, fuera con la verde. Capturas `b4-fog` y `b4-fog-green`. Ver `specs/songs.md`.

### 8. Duda: cómo funcionan las notas largas para la vida y los fallos (en general y en canciones concretas)
- **Hoy (leído en `PlayState.hx`, no probado):** `guitarHeroSustains` está activado por defecto (`ClientPrefs.hx:81`). En `noteMissCommon` (~l.3827):
  - **Fallar la cabeza** de una larga: la vida baja `subtract × (cola + 1)` y toda la cola se marca como fallada (`songMisses++` **una sola vez**).
  - **Soltar antes** de tiempo tras acertar la cabeza: un fallo de «hijo» (`missHealth` 0,1 = 5 % de la barra, que va de 0 a 2) y el resto de la cola se da por fallado.
  - **Carta roja:** la cabeza cuenta ×3 y los trozos 0. **Flecha negra larga:** 5 % una sola vez. **Cape Feather (objeto):** soltar antes no es fallo.
- **Estado:** explicado; solo falta decir cuáles canciones cambian esto (mecánicas propias: Heatwave, Red Terror, Crossed Out…). Lo apunto como **documento** `docs/specs/sustains.md` (no pedido): una tabla corta con estas reglas y las excepciones por canción.
- **Esfuerzo:** S (solo documentar). Si prefiere cambiar la regla («cada trozo soltado = un fallo» o «nunca baja más del 5 %»), es otra tarea (M) y toca el equilibrio de todas las canciones.

### 9. Caminos que acaban en otro lugar: sin ENTER, teletransporte, sin volverse de frente
- **Pide:** al llegar al final de un camino que conecta con otro lugar (por ejemplo el secreto de Cat Patella a «W4» y la vuelta), teletransporte instantáneo al tocar el final; que no se vea a BF girar de frente hasta salir del agujero.
- **Hoy:** el código ya pisa los nodos `exit` sin ENTER (`OverworldState.leaveWorld` l.3733, `crossTo` l.3811). `crossTo` salta `idleAnim()` y el iris solo si es la misma región; si no, hace `idleAnim()` (BF de frente) y `irisClose`. El «W4» del usuario es el
  `rio` de W3, que lleva a **world6** (numeración antigua).
- **Estado:** *por ver a mano* (el bot no recorre caminos); la causa del giro de frente es `idleAnim()` en el cruce entre regiones distintas.
- **Arreglo (M):** en `crossTo`, para nodos `exit`, no llamar a `idleAnim()`, cortar directo (o un fundido de 0,2 s en vez del iris), y al aparecer en el mundo de destino ponerlo caminando saliendo del agujero hacia el siguiente nodo.
- **Maqueta:** parte de `08-nodos-w2-w3.png`. **Riesgo:** tocar `crossTo` afecta a todas las tuberías del juego.
- **HECHO (21/12/2026, bloque 4):** en `OverworldState`, un `exit` con mundo destino ya no llama a `idleAnim()`, cruza de región con un fundido de dos saltos (0,2 s, `quickFade`) en vez del iris y al llegar BF entra andando (`updateFacing`). Probado con `-walk up` desde `w3-3` (BF nada hasta `rio`, sin pasar por `idle`, y sale nadando en W6 hasta su primer nodo; `world_shot_anims.txt`) y `-from world3` en W6. Ver `specs/overworld-map.md`.

---

## B. Canciones de W3

### 10. Dificultades de W3 (parte 1) y Glitcher
- **Pide:** Glitcher (Monika Mix) 3 con **nodo de tierra amarilla**; Glitcher 2026 Ver. 5 «con un lua algo complicado»; Weathergirl 2.
- **Hoy:** glitcher-(monika-mix) 1, glitcher-2026-ver 1, weathergirl 1; nodo `w3-1` es `level_dot mid_yellow`, con la misión `remix` (la 2026 es el remix de ese nodo).
- **Arreglo:** dificultades (S). Nodo (S): `smw_dirt_level` `yellow0000`. **Efectos de Glitcher 2026 (M-L):** por el estilo de Red Terror (stage `HexStage.hx` con pulsos de cámara, temblor y destellos sincronizados con los pasos). Ya hay ritmos de cámara y filtros en el
  stage; harían falta eventos nuevos en el chart o una tabla de pasos (como `HeatwaveStage`). Esfuerzo mío de diseño: proponer 5-6 efectos y pedirle que elija.
- **Maqueta:** `08-nodos-w3`. **Riesgo:** Glitcher es del pack Vocaloid: **no puede estar en un nodo con secreto (rojo) ni en un castillo** (decisión del 21/12), y el nodo amarillo cumple.
- **HECHO (22/12/2026, bloque 5):** Glitcher 2026 Ver. con `Glitcher2026Stage` (sobre `HexStage`, elegido por el nombre `hex-glitcher-2026`; el Glitcher viejo sigue con `HexStage`): tabla `PARTS` de cámara (zoom, inclinación, balanceo, respiración, cromática y cortes de imagen) y modchart de flechas con `ArrowMods` (onda en las frases de BF, espiral que gira en los dos tramos de cable, cambio de sitio con Hex en el clima), destellos en 1024 y 1408. Detalle y segundos en `docs/specs/songs.md`; decisiones en `DECISIONS.md`. Probado con el bot y capturas (pico 560 MB); con la carta morada las flechas no se mueven.

### 11. Cat Patella: dificultad 4 y karma tipo Undertale
- **Pide:** dificultad 4; los fallos acumulan karma (la vida baja despacio y se ve **morada** en la barra); misión extra «karma que cubre el 70 % de la barra en algún momento», o bien mover el alma de Undertale cuando no es el turno de BF
  y esquivar ataques (como Heatwave, pero el arma roja); misión sin fallos.
- **Hoy:** `CatPatellaStage` (extiende `GorefieldStage`); nodo `w3-3` con `misses 10`, rojo (`mid_red`). La batalla del alma ya existe en `HeatwaveStage` + `DustinHUD` (30 tics/s, golpes 0,1 y 0,3, invulnerabilidad 0,7 s; con el bot no quita vida).
- **Arreglo:** karma (M): `karma` (0-1) en `PlayState`; cada fallo +8 % de la barra, mientras hay karma la vida baja 1 %/s, se cura acertando 8 seguidas; en la barra de vida un tramo morado entre el relleno de cada lado.
  Misiones nuevas (M): `karma` y `nohit`, que necesitan **id de misión** o tipos nuevos (la clave de progreso es `mundo::nodo#star-<tipo>`, así que dos del mismo tipo chocan). Alma (L): reutilizar `HeatwaveStage`; segunda fase.
- **Maqueta:** `06-karma-cat-patella.png`. **Riesgo:** la barra de vida ya la dibujan stages con HUD propio (Gorefield): el tramo morado tiene que ir en `GorefieldHUD`.
- **HECHO (21/12/2026, bloque 4):** karma (`PlayState.addKarma`, `GorefieldHUD.showKarma`, morado en la barra), fase del alma propia (`SoulPhase`) en los huecos del jugador, misiones `karma 70` y `nohit` en `w3-3` (más `misses 10`). Capturas `b4-cat`. Ver `specs/songs.md`.

### 12. Mortal Dash: dificultad 6, sin curación, efectos
- **Pide:** dificultad 6; mecánica de «no curarse» empezando con la vida llena; como Red Terror, con buenos efectos y cámara (lua complicado); sustituir la misión actual (`misses 20`) por acabar con **más de la mitad de la vida** y añadir precisión 85 %; nodo de tierra roja.
- **Hoy:** mortal-dash 3; nodo `w3-4`, `level_dot mid_red`, `misses 20`.
- **Arreglo:** dificultad (S); nodo rojo con tierra (S, `smw_dirt_level` `red0000`); curación (M): `PlayState.healthGain = 0` para este chart (o un flag `noHeal` del chart, que ya existe para otras mecánicas), vida inicial 2,0; misiones nuevas `health` (vida al terminar > 50 %) y `accuracy 85` (M, por el id de misión);
  efectos (L): `MortalDashStage` con pulsos y cámara por pasos. Hay que **definir qué quiere ver** (P8).
- **Riesgo:** sin curación y con vida llena, los fallos son definitivos: probar con el bot.
- **HECHO (21/12/2026, bloque 4):** sin curación (`noHeal` en `fmn.json`, vida inicial 2); los efectos tipo Red Terror son del bloque 5. Comprobado con `-lifelog`: la vida solo baja.
- **HECHO (22/12/2026, bloque 5):** `MortalDashStage` sobre `DroneFxStage` (base común con Space Girl): cámara por partes, viñeta naranja que late, escáner de dron, cortes de imagen en los golpes del chart y modchart (onda/vaivén, espiral que gira, cambio de sitio en los dos duetos 890-1026 y 1466-1540, espiral fuerte al final). Pico 626 MB.

### 13. Machine Love: dificultad 2 y la misión pasa a 92 %
- **Hoy:** machine-love 2 (ya); `w3-5`: `accuracy 85` + nota `NOT A ROBOT`. **Arreglo (S):** `value` a 92; en la ficha de dificultad ya es 2 (no hay cambio).

### 14. Space Girl: dificultad 4, efectos y misión «sin objetos ni cartas»
- **Pide:** dificultad 4; efectos de cámara como Red Terror (lua complicado); misión extra: no usar objetos ni cartas; nodo de tierra amarilla.
- **Hoy:** space-girl 2; `w3-6`: `misses 5`; `level_dot mid_yellow`.
- **Arreglo:** dificultad (S), nodo (S); misión `nogear` (M): el motor sabe qué cartas se llevan y qué objeto se usa (`Cards.on`, `Items`): contar `cardsUsed + itemUsed == 0` al terminar; efectos (L, como el 12).
- **HECHO (22/12/2026, bloque 5):** `SpaceGirlStage` sobre `DroneFxStage`: doce partes, viñeta azul, rayas de «velocidad de la luz», balanceo en órbita en la calma, blanco y negro limpio y quieto en 2368-2408, modchart con espiral en las dos partes fuertes y cambio de sitio con Uzi. Pico 603 MB.

### 15. Butcher Vanity: dificultad 4, flechas que se desplazan al centro, cuchillo de carnicero y bloques morados
- **Pide:** dificultad 4; lua: las flechas se van moviendo hacia el centro de la pantalla con el tiempo; objeto **cuchillo de carnicero** (cada 10 fallos la vida se rellena al 50 %); las gafas de seguridad se guardan para otra ocasión; misión extra: combo completo; unos 3 bloques morados en el chart.
- **Hoy:** butcher-vanity 2; `w3-7` es `smw_house` sin misiones, con el objeto `safety_goggles`.
- **Arreglo:** dificultad (S); flechas (M): `ButcherVanityStage` con un `strumDrift` por paso (las dos filas interpoladas hacia el centro; con la carta morada no se mueven, como en Sorry Missclick); objeto (M): `knife` en `Items`/`items.json` con su dibujo (no está en la hoja de SMW: lo dibujo en pixel art; ver P9) y
  un contador de fallos en `PlayState` (cada 10: `health = max(health, 1.0)`); misión `fc` (S-M) por el id de misión; bloques morados (S): en `song_blocks.json` añadir 3 entradas (`purple`); mover `safety_goggles` a otro nodo o dejarlo sin colocar.
- **Riesgo:** el objeto de un uso encaja con las reglas actuales (`docs/specs/items.md`); la mecánica del drift cambia dónde se pulsan las flechas: probar con el bot que no rompa los charts.
- **HECHO (21/12/2026, bloque 4):** `ButcherVanityStage` (flechas al centro, no con la morada), objeto Butcher's Knife (`Items.KNIFE`, en `w3-7`), la misión `fc` y los 3 bloques morados ya estaban (bloque 1). Capturas `b4-bv`, `b4-bv-purple`; con `-item butcher_knife -missevery 5` la vida sube a 1,0 cada 10 fallos. Ver `specs/items.md`.

### 16. Bird Brain: dificultad 3 y distracciones
- **Pide:** dificultad 3; distracciones: **ojos de Trick or Trouble**, pájaros de la hoja de SMW, flechas que bailan como en Sorry Missclick «cuando la música lo pida»; en el último minuto (solo vídeo de pájaros, sin flechas) el lua «se vuelve loco».
- **Hoy:** birdbrain 2; `w3-8` `misses 8`. Es del pack Vocaloid (`VocaloidVideoStage`): vídeo y `VocaloidHUD`. Los ojos de ToT están en `TrickOrTroubleStage` (HUD, pasos 1976-3256); el baile de flechas, en `SorryMissclickStage` (`JUMP_STEPS = 4`).
- **Arreglo:** dificultad (S); distracciones (L): extraer ambas piezas a `objects/` para compartirlas (hoy van dentro de cada stage), añadir un `BirdbrainStage` que las active por pasos y un enjambre de pájaros (sprite de SMW); último minuto: bailar las flechas **ocultas** no tiene sentido, así que bailar los *iconos* y la cámara
  (a decidir con él). **Riesgo:** el stage Vocaloid es compartido por 43 canciones: no meter nada allí; hacer un stage propio solo para esta.
- **HECHO (22/12/2026, bloque 5):** `BirdBrainStage` (subclase solo de esta canción, elegida por nombre dentro de `vocaloid-video` en `PlayState`: las otras 42 no cambian): ojos de ToT (`objects/TotEye`, compartido con `TrickOrTroubleStage`, que se ve igual), 40 pájaros de SMW (`tools/build_birdbrain_birds.py`), baile de flechas con `hop` y, en el hueco sin notas (176-220 s, el único del chart), receptoras que bailan y cámara que se mueve. Carta verde: sin ojos, pájaros ni baile durante las notas. Pico 401 MB. Ojo: no hay un «último minuto» sin notas (el audio dura 255,7 s y las notas siguen hasta el final), así que el hueco de 44 s hace de ello.

### 17. TODAS las canciones de Vocaloid deben mostrar los datos habituales (puntuación, fallos, nota)
- **Pide:** que se vean score/misses/rank como en cualquier canción (imagen 8: se ve en Promenade).
- **Hoy:** `VocaloidVideoStage.hx:57`: `game.scoreTxt.visible = false;` («lo que oculta el Lua del mod: ... puntuación»). Decisión suya del 17/12: HUD propio del pack, sin iconos.
- **Estado:** *confirmado* (es intencionado, copiado del Lua del mod).
- **Arreglo (S):** quitar esa línea y recolocar `scoreTxt` bajo la barra de `VocaloidHUD`; comprobar que el SICK!!/combo (que el 20/12 salió de las flechas) no se solapa. Toca solo el stage y `VocaloidHUD.hx`. Va para las 43 canciones y Weathergirl, Birdbrain y las dos Glitcher.
- **Choca con una decisión anterior:** sí, la del 17/12 (HUD del Vocaloid sin puntuación). Lo revierte **él** («TODAS las canciones de Vocaloid»), así que va en las 47 sin preguntar; se anota en `DECISIONS.md` al hacerlo.

### 18. Los nodos con canción se llaman como la canción, nunca como el castillo (todos los mundos)
- **Hoy:** en W1-W3 solo discrepa `world3.json` `castillo-final` («Crystal Castle», canción `avulsion`). `tools/build_drawn_worlds.py:446` también lo fija (no se ejecuta). W1 y W2 ya coinciden. De W4 en adelante los castillos tienen canciones de prueba (tutorialN): se renombran cuando tengan canción.
- **Estado:** *confirmado*. **Arreglo (S):** cambiar `name` a «Avulsion» (a mano, mundo del usuario) y añadir la regla a `docs/specs/worlds.md`. El danmaku de Cirno sigue con su propio título dentro («Crystal Hollow»): lo que cambia es el nombre del nodo. Lo pidió él para todos los mundos, así que no es pregunta.
- **Maqueta:** nota en `08-nodos-w2-w3.png`.

### 19. Glitcher 2026: las partículas al pulsar no coinciden con los colores de las flechas
- **Pide:** imagen 5: las splashes no se corresponden con los colores de las notas.
- **Hoy:** el chart (`assets/base_game/shared/data/glitcher-2026-ver/glitcher-2026-ver-hard.json`) lleva `arrowSkin 'hex/notes/hex'`, `splashSkin ''` y `disableNoteRGB: true`: las notas de Hex no usan el shader RGB, pero la splash por defecto de Psych sí lleva su color propio (`NoteSplash.hx:225`: con `disableNoteRGB` no se tiñe),
  así que sale con el color base del dibujo, no con el de la flecha. Pasa igual en Glitcher (Monika Mix).
- **Estado:** causa *probable por lectura*; no se pudo ver con el bot (no pulsa con splash visible en mis capturas).
- **Arreglo (S):** definir el `splashSkin` de las dos Glitcher con un atlas teñido por dirección, o activar la splash teñida con los colores de `hex.png` (se copian de la nota). **Riesgo:** ninguno.

### 20. Cat Patella: BF nada sobre el puente
- **Hoy:** `OverworldState.inWater` (l.4112) = el nodo tiene un camino `swim` y `!isLandAt`, sin mirar puentes (`onBridgeAt` l.1852 y `nodeOnBridgeH` existen).
- **Estado:** **confirmado con captura** (`base/w3_catpatella_nodo.png`: BF en pose de nadar sobre el puente del nodo `w3-3`).
- **Arreglo (S):** en `inWater`, devolver `false` si `onBridgeAt(...)`. Probar también en W12/W13 si hay puentes con nodo. **Maqueta:** `08-nodos-w2-w3.png`.

---

## C. Mapa, lista y logros

### 21. Información de mundo con L: «W3» sobra bajo «WORLD 3»; en W0, tuberías de colores
- **Pide:** imagen 7: «WORLD 3 / W3 IRON BLUE» repite el W3 (W2 y W4 de los lados están bien). Por ahora, en el menú del W0, enseñar las tuberías desbloqueadas con un icono de tubería de color según el mundo.
- **Hoy:** `LevelListSubState.hx:155-156`: `label(world,false)` ("WORLD 3") y `file.displayName.toUpperCase()` ("W3 IRON BLUE", el nombre guardado con el prefijo). La lista de W0 sale vacía (solo se listan nodos con estrellas).
- **Arreglo (S):** quitar de `displayName` el prefijo `Wn ` al pintar la cabecera (una expresión regular). W0 (M): lista con una fila por tubería abierta (`smw_pipe` verde, `pipe_gold`, `pipe_ice`, `pipe_purple`, `pipe_dark`), con nombre, «CLEARED» y estrellas; solo lectura (a no ser que decida lo contrario).
- **HECHO (21/12/2026):** el título, en el bloque 1; la lista de W0 (una fila por tubería abierta, con su color, solo consulta) en el bloque 3. Ver `specs/level-list.md`.
- **Maqueta:** `03-lista-de-niveles-titulo-y-w0.png`.

### 22. Logros por mundo y de star power
- **Pide:** cada mundo: ganar el castillo, danmaku sin que te den, danmaku sin bomba, 100 % del mundo; además, de star power: 1, 8, 30, 50, 67, 70, 120.
- **Hoy:** `Achievements.hx:47-51` tiene los de W1 (`world1_castle/_complete/_nohit/_nobomb`); la spec `docs/specs/achievement-art.md` ya dice que cada mundo nuevo trae 4 con la chapa `W<n>` (W1 verde, W2 naranja); W2 y W3 **no los tienen todavía**. Estrellas hoy: W1 18 + W2 15 + W3 17 = 50 (120 aún inalcanzable).
- **Arreglo (M):** `build_achievements.py` genera 4 por mundo con la chapa del color (W2 naranja, W3 azul violáceo, de prueba) y 7 de star power (grupo nuevo, rosa); los dispara el mismo código del W1 con el mundo como parámetro; los 7 comprueban `OverworldData.starPower()` al volver al mapa.
- **HECHO (21/12/2026, bloque 3):** `world2_*`, `world3_*` y `star_power_<n>` en `Achievements.hx`; el mismo `checkAchievements` (con `STAR_POWER_STEPS`) y `DanmakuState` (que ya usaba `world<N>_nohit`); arte con `build_achievements.py`. Ver `specs/achievement-art.md`.
- **Maqueta:** `07-logros-por-mundo-y-star-power.png`. **Riesgo:** 72 + 7 logros más en el menú: la cuadrícula ya soporta el scroll; el de 120 no se podrá conseguir con 50 estrellas.

### 23. Ver un nivel desde la lista (L) como el menú previo, sin poder jugarlo; interruptores al final
- **Hoy:** `LevelListSubState` solo selecciona fila y cierra; `PreSongSubState` es reutilizable (`describe(star)`). `nodes` en la lista = solo nodos con estrellas.
- **Arreglo (M):** ENTER sobre una fila abre `PreSongSubState` en modo `view` (sin PLAY, solo BACK, con récord y precisión); ordenar la lista con los interruptores siempre al final.
- **HECHO (21/12/2026, bloque 3):** `LevelListSubState.view` abre `PreSongSubState` con `viewOnly`; los interruptores, al final. Ver `specs/level-list.md`.
- **Maqueta:** `04-lista-ver-nivel-sin-jugar.png`. **Riesgo:** pocos; no escribe partida.

### 24. W1: Let There Be Light, tres misiones y que se vea que son «rayos»
- **Pide:** ganar; ≤5 impactos de rayo; 0 impactos de rayo. Aclarar que son rayos (en el documento «tayo»; lo leo como «rayo»).
- **Hoy:** `castillo-final` (W1): `dodge 5`. Una misión `dodge` con un `value` por nodo; dos con el mismo `value`/tipo chocan en el progreso (`OverworldData`).
- **Arreglo (M):** nuevos tipos `dodge` con id de misión (`dodge#5` y `dodge#0`) y el texto de `STAR_WORDS`: «Get hit by lightning at most N times» / «Dodge every lightning bolt». Ver el apartado de misiones nuevas.

### 25. Misiones nuevas de W1
- **Pide:** Parish + combo completo; los nodos Sunky + 95 % de precisión; Ursed + ganar con medio corazón; High School Conflict + ≤10 entre bad, shit y fallos; Red Terror + combo completo y bajar el actual (`misses 30`) a menos de 15.
- **Hoy:** Parish y High School Conflict sin misión; Sunky (nodos de la carta/cereal) con la remix; Ursed sin misión; Red Terror `misses 30`.
- **Arreglo (M, todo junto):** tipos nuevos en `MISSION_TYPES` (`OverworldData.hx:686`): `fc` (combo completo), `hearts` (acabar con ≤ N corazones: «medio corazón» = 0,5 de 10 de la barra de Ursed «Heart health»), `sloppy` (bad + shit + fallos ≤ N); con **id de misión** opcional (`type#1`) para poder poner dos del mismo tipo en un nodo (Red Terror: `fc` y `misses 15`); cambiar `takeStars` (l.849) y `describe` (PreSongSubState l.330) y la
  clave de progreso. Datos de los mundos: a mano.

---

## D. Maquetas de juego

### 26. Promenade: línea negra abajo y flechas pulsadas «sin nota» mal puestas (todas las de Entity / AGOTI)
- **Pide:** imagen 8: línea negra abajo (cámara demasiado baja) y las flechas pulsadas sin nota se ven mal colocadas (con nota, bien).
- **Hoy:** escenario `entity-hall.json` (`defaultZoom 0.55`); capa `NikusaBG` en (-1000, -425) de 3834x1860, fondo hasta y=1435; BF en [1300, 400]. `entity/Arrows.xml`: los fotogramas `press` (p. ej. down 168x185) son más grandes que los estáticos (`arrowDOWN` 162x175) y **no llevan `frameX/frameY`**, así que
  `StrumNote.centerOffsets` los descuadra.
- **Estado:** franja negra **confirmada con captura** (20-28 px abajo, `base/promenade.png`). Flechas sin nota: *no se pudo reproducir con el bot* (no pulsa sin nota); causa probable la de arriba; *por ver a mano*.
- **Arreglo:** franja (S): subir ~40 px las cámaras del escenario (o alargar la capa); flechas (S): `frameX/frameY` en los `press` del atlas (copiando el del mod) o `updateHitbox` con offset fijo.
- **Maqueta:** `09-promenade-entity.png` (arriba).

### 27. GENERAL: las flechas de bloque se ven mal; definirlas no pixel (encendida y apagada) y también las pixel
- **Pide:** maqueta de la flecha de bloque con forma de flecha, en versión no pixel y en pixel, encendida y no encendida, con ejemplos de varios estilos.
- **Hoy:** `cards/blocks.png` (16x16): el dibujo del bloque «!» de SMW, ocho colores, encendido y `empty_<color>` punteado.
- **Choca con una decisión:** `DECISIONS.md` 20/12/2026: «Las flechas de bloque conservan el dibujo del bloque con la admiración, sin flecha dibujada». Esta corrección la sustituye: lo apunto como cambio de decisión (P2).
- **Arreglo (M):** nuevos atlas `cards/block_arrows.png` (no pixel, 96x96 con 4 direcciones) y `cards/block_arrows_pixel.png` (14x13); `Note`/`song_blocks.json` escogen el atlas por tipo de canción (pixel: las de SMW). Probar con las ocho cartas.
- **Maqueta:** `02a-flechas-bloque-no-pixel.png` y `02b-flechas-bloque-pixel.png` (con el bloque de hoy), y **`02c-flechas-bloque-vanilla-y-bloque-retocado.png`**, hecha con su idea: las flechas vanilla (`noteSkins/NOTE_assets.png`) y las vanilla pixel (`pixelUI/noteSkins/NOTE_assets.png`) con la paleta de cada bloque (el shader RGB de Psych, sin dibujos nuevos) y la «!» encima; y, como alternativa, el bloque retocado (suave, con relieve) con el pixel de hoy en las canciones pixel.

---
- **HECHO (22/12/2026):** `Note.makeBlock` usa `cards/block_arrows` (vanilla) o `cards/block_arrows_pixel` (canciones pixel), frames `<color>_<dir>` y `empty_<color>_<dir>`, al tamaño de una nota normal; el tutorial «BLOCKS», las pixel. Captura en Ursed y Butcher Vanity (encendidas). Ver `specs/cards.md`.

## E. Danmaku

### 28. Música (primero la del stage, luego la del jefe), último ataque siempre carta, barra de jefe como TH11 y reloj
- **Pide:** música de nivel primero y música de jefa cuando llega la jefa (como en Touhou); el último ataque de cada nivel siempre una **carta** (en W3 es un ataque normal); barra de arriba a la TH11 (blanca = vida del ataque normal, roja = vida de la carta, nombre debajo y debajo estrellas = barras que quedan), temporizador a la derecha: al acabarse salta al siguiente ataque, se pierde el bono y, en los últimos segundos, suena el tic de Touhou 11.
- **Hoy:** `DanmakuState.hx`: una sola música por castillo (`music/danmaku/castleN.ogg`, mezcla de stage y jefe); HUD en ~l.660-720 y `updateHUD` ~l.2495 (barra de 4 px, reloj arriba a la izquierda, `bossName`); fases en `assets/shared/data/danmaku/castleN.json`.
  Secuencias (n = normal, S = carta): castillo 3 **nSn**, 6 **nSn**, 13 **nSnSSn** acaban en ataque normal; los demás ya acaban en carta (1 nS, 2 nS, 4 nnS, 5 nnS, 7 SnSS, 8 nnSS, 9 nnSnS, 10 nSnS, 11 SSS, 12 nnSSS, 14 SSSSSSnS). La música se saca de las copias del usuario de Touhou 6-16 (`tools/ports/touhou_music.py`).
- **Estado:** *confirmado* (lectura de datos y capturas del castillo 3).
- **Arreglo:**
  - Música (M): `music` pasa a `{stage, boss}` por castillo; la del jefe arranca con la primera fase de la jefa (mezcla con 1 s de fundido); extraer más pistas (jefes de TH6 a TH11) con `touhou_music.py`; el tic del reloj (`timeout` de TH11) y la música del game over de TH11 salen de `th11.dat` (pista y fmt localizados: `th11_16/th11_17...`).
  - Última carta (S-M): añadir una carta final a los castillos 3, 6 y 13 (nuevos patrones con los existentes, nombres en inglés); pide **crear 3 ataques** (cuento como diseño mío, a revisar).
  - Barra TH11 (M-L): agrupar «normal + carta» por barra en los JSON (campo `bar`), dibujar el tramo blanco y el rojo, nombre, estrellas (gemas de ToD), reloj grande con decimales pequeños (rojo y tic en los últimos 10 s), y al acabarse el tiempo saltar al siguiente y marcar «Bonus Failed».
- **Maqueta:** `11a-danmaku-hud-th11.png` (antes/después) y `11b-danmaku-barra-jefe-secuencia.png` (la barra en 6 momentos; incluye una barra simple alternativa).
- **Riesgo:** el diseño de fases de los castillos 4-14 está hecho por mí sin engancharlos al mapa; cambiar `bar` toca los 14 JSON.
- **HECHO (22/12/2026, bloque 6):** música en dos pistas (`castleN_stage` y `castleN_boss`, fundido de 1 s al entrar la jefa en `DanmakuState.startBossMusic`; fuera la pista única); campo `bar` en los 14 JSON y barra con tramo blanco/rojo, nombre, estrellas y reloj con centésimas, rojo y con el tic de TH11 (`timeout`/`timeout2`, sacados de `th11.dat` con `tools/ports/touhou_danmaku_th11.py`) en los últimos 10 s; carta final nueva en los castillos 3, 6 y 13 (`tools/danmaku_custom_patterns.py`, `tools/danmaku_bloque6.py`); «Bonus Failed» al acabarse el tiempo. Ver `specs/danmaku.md`.

### 29. Danmaku: orbes de Reimu, hitbox, pausa, victoria, game over, carta y estilo TH11
- **Pide:** orbes yin-yang de Reimu quietos (como los de Marisa) tanto en preview como en juego; sprite de hitbox como en Tales of Danmaku; pausa, victoria, game over y «Get Spell Card Bonus / Bonus Failed» como TH11 (imágenes 10-12); game over con la música de TH11; maquetas del HUD/interfaz, EXTRAS y selección de personaje a la TH11.
- **Hoy:** orbes: `DmPlayer.hx:145`: `if (who == 'reimu') orb.angle += 103 * dt;` (giran 103°/s; los de Marisa no). Es lo que ToD hace, pero a nuestra escala (campo ×1,25 respecto a ToD; los dibujos no se escalan, `DmBullet.hx:8`) el redondeo de la posición hace temblar el borde (la simulación de la maqueta 14: 34 a 56 px de variación entre fotogramas).
  Hitbox: `tools/build_danmaku.py` ya generó `hitbox` y `focus_ring` imitando ToD (la comparación pixel a pixel da ≤20/255 de diferencia). Pantallas: pausa (`TH11`, `docs/specs/pause-menu.md`), game over y victoria con el estilo de ToD.
- **Estado:** orbes *confirmado por código*; hitbox: **ya es el de ToD** (lo que cambia es la escala; si lo ve distinto, es eso: ver P12); pantallas *confirmado*.
- **Arreglo:** orbes (S): quitar el giro o girar solo el dibujo sin mover el punto de anclaje y redondear la posición con el resto del jugador; pantallas (L): pausa TH11 dentro del campo (óvalo de hojas, «Pause Menu / Suspension»), «Get Spell Card Bonus!!» con Clear Time / Actual Time (**no existen**: fórmula a definir), «Bonus Failed», STAGE CLEAR con CLEAR BONUS (tampoco existe), GAME OVER con las 4 opciones de TH11 («Continue» y «Store a Replay» apagadas: no existen), música del game over de TH11 (de su `th11.dat`); frases nuevas dibujadas en el atlas `pause/th11` (`tools/build_pause_th11.py`);
  EXTRAS y elegir jugable (M): panel derecho y lista con el aire de TH11, con las animaciones `slide` ajustadas.
- **Maquetas:** `12-danmaku-pantallas-th11.png`, `13-danmaku-extras-seleccion-th11.png`, `14-danmaku-orbes-y-hitbox.png`.
- **Contradicciones:** quitar el resumen del game over (TH11 no lo trae) cambia `docs/specs/danmaku.md`; la puntuación va sin ceros delante (decisión del 21/12).
- **HECHO (22/12/2026, bloque 6):** orbes de Reimu quietos (`DmPlayer.place`, también en la vista previa); punto y aspas de ToD a ×1,25 (P12; el choque no cambia); pausa dentro del campo; «Get Spell Card Bonus!!» (con CLEAR TIME) y «Bonus Failed» al acabar cada carta; STAGE CLEAR con CLEAR BONUS; GAME OVER con CONTINUE/SAVE REPLAY apagados y **con el resumen** (P14), con la música de la pantalla de puntuación de TH11 (`danmaku/game_over`; TH11 no trae otra); EXTRAS y elegir jugable con banda azul, títulos azules y estrellas. Fórmulas de los bonos en `specs/danmaku.md` y en `DECISIONS.md`. Sin el kanji ni los textos de TH11, y la pausa TH11 de las canciones intacta.
- **Retocado el 22/12/2026 (tras verlo el usuario):** (a) los **yin-yang de Reimu giran** otra vez, como en ToD, con el centro redondeado junto a la jugable y el dibujo girando sobre él (sustituye a «quietos»); (b) la **hitbox exacta de ToD**: su código de canvas ejecutado en el navegador a ×1,25 y metido en el atlas sin escalar (sustituye a la imitación escalada); (c) **pausa y game over como la maqueta 12**: óvalo de hojas, frases de TH11 y, en el game over, óvalo rojo, las cinco opciones en su orden y el resumen arriba a la derecha (atlas `pause/th11_danmaku`; sustituyen a las de ToD del bloque 6; sin el kanji). Spec: `specs/danmaku.md`.
- **Límite (revisión del 21/12):** de TH11 se toma **qué hacen** las pantallas y la barra (tramos de vida, reloj, bonos, cambio de música, carta final), no sus dibujos ni sus textos: las pantallas nuevas del danmaku se dibujan con el estilo de ToD y del juego. El kanji vertical «東方城» de las maquetas 11a, 12 y 13 imita el logo de Touhou y **no va**. La pausa TH11 que ya existe en las canciones (20/12) no se toca.

### 30. Recrear ataques y sprites de personajes de Touhou 6 a 11
- **Pide:** maquetas para ver si se pueden recrear, al menos, ataques y sprites de personajes de Touhou 6-11 en nuestro estilo.
- **Hoy:** el danmaku tiene Reimu, Marisa, Daiyousei, Rumia, Cirno, Mystia, Meiling y fondos de `touhou-tales` (Nyux, MIT), con su licencia y citado.
- **Decidido con él (21/12):** al principio lo descarté por la regla de no recrear juegos ajenos. Él aclaró que quiere **dibujos nuevos míos** de los personajes (las obras de fans de Touhou están permitidas y el proyecto no tiene ánimo de lucro) y **patrones inspirados, no iguales**. Así sí: sprites dibujados de nuevo al estilo de ToD (o repintando siluetas de ToD, que son MIT), cartas con ataques propios inspirados en las de cada personaje y con nombre propio. **Nunca** sprites, dibujos ni patrones copiados de los juegos de ZUN. Regla actualizada en `CLAUDE.md`.
- **Maqueta:** `15-touhou-6-11-catalogo.png` (28 candidatos, esfuerzo S 9 · M 14 · L 5) y `16-jefas-touhou-por-castillo.png` (una por castillo del 4 al 14, por el tema de su mundo, con ataques y música). **Riesgo:** retratos y diálogos aparte; cada personaje nuevo pide maqueta de su sprite antes.

---

## F. Antes de empezar: documentar el mod de Mew-Mew (punto 0 del documento)

- **Pide:** apuntar en la documentación qué es el mod **mew-mew** (en `D:/fnf-mods/mew-mew`) y estudiar sus «luas».
- **Hoy:** `D:/fnf-mods/mew-mew` es **Mew4Mew** (motor tipo Troll/V-Slice, Deltarune «Pink»; canciones Mew-4-Mew, Cutie-MewMew-Magic, suki, `legacy/meaner`; ~7.300 líneas de scripts de canción: `modchart.hx` con `modManager` y un modificador **espiral** (`scripts/modifiers/SpiralModifier.hx`), `camera movements.hx`, `cam transitions.hx`, `shaders.hx`, `window.hx`, Events, Chant, Lyrics, ui).
  **No está en `docs/MODS_ORIGEN.md` todavía.**
- **Arreglo (S):** una entrada en `MODS_ORIGEN.md` con eso; el estudio de los luas sirve para el drift de Butcher Vanity (el modificador espiral/el `modManager` de las flechas) y los efectos de cámara de Mortal Dash/Space Girl. Esos luas son **modcharts** (no «Lua» de Psych): se portan como `Stage.hx`, igual que `RedTerrorStage` o `HeatwaveStage`.
- **HECHO (22/12/2026, bloque 5):** `docs/MODS_ORIGEN.md` ya tiene la entrada de Mew4Mew con lo que hay y qué técnicas sirven (modchart por tabla de pasos, espiral por distancia, cámara por pulso, shaders); se han portado como `backend/ArrowMods.hx` y las tablas de `Glitcher2026Stage`, `DroneFxStage` y `BirdBrainStage`.

---

## Orden de trabajo sugerido

1. **Rápidos y sin riesgo (S):** 2, 4, 13, 18, 20, 21 (título), 17, 19, 26 (franja y offsets), 1, 10/12/14/15/16 (solo las dificultades), mundos a mano (nodos y nombres), 0 (documentar Mew-Mew).
2. **Base común de misiones (M):** tipos `fc`, `hearts`, `sloppy`, `nogear`, `karma`, `health`, `nohit` e **id de misión** → luego 24, 25 y las de 11, 12, 14, 15.
3. **Interfaz (M):** 3 (carta morada), 22 (logros), 23 (ver nivel), 21 (W0), 5 (tienda y premio).
4. **Mecánicas de canción (M-L):** 7 (cubrir), 11 (karma), 12 (no curar), 15 (drift y cuchillo), 6 (Avulsion).
5. **Efectos y distracciones (L):** 10 (Glitcher 2026), 12 y 14 (Red Terror-like), 16 (Bird Brain).
6. **Danmaku (L, por fases):** 29 (orbes, luego pantallas), 28 (cartas finales y música), después la barra de jefa; el 30, eligiendo antes los personajes con él.
7. **Estética de las flechas de bloque (M):** 27, cuando decida el estilo.
8. **Documentos** al terminar cada bloque: spec correspondiente, `CHANGELOG.md`, `BACKLOG.md`, `DECISIONS.md` (ver `docs/README.md`).

## Lo que tienes que decidir

> Respondido el 21/12/2026: ver «Sus respuestas», al final.

P1. **«Entity» y cubrir:** ¿«Entity 3» = **Godrays**, y qué efecto quieres para cubrir? Recomendada: Godrays y una niebla oscura a ratos sobre las flechas (con la carta verde, no sale) · «Parpadeo» de las flechas (se apagan a destellos) · Otra canción / otro efecto (dime cuál).
P2. **Estilo de las flechas de bloque:** Recomendada: suave no pixel (02a) en las canciones normales y pixel (02b) en las pixel (sustituye la decisión del 20/12) · Solo pixel en todas · Mantener el bloque de hoy y retocar solo el dibujo.
P3. **Carta morada:** Recomendada: A (aviso arriba, candados y cuenta grande; ≈3 pulsaciones por segundo de hueco, mín. 6, máx. 24) · B (un cuadrito por pulsación) · Dejar 8 fijas y solo mejorar el dibujo.
P4. **Cat Patella:** Recomendada: karma en la barra y la misión del 70 %, sin alma · Karma y el alma de Undertale como segunda fase · Solo el alma de Undertale (L).
P5. **Karma 70 %:** Recomendada: 70 % **de la vida que queda** · 70 % de la barra entera.
P7. **Efectos de Glitcher 2026, Mortal Dash y Space Girl:** Recomendada: nivel Red Terror (temblor, zoom y destellos por pasos, cámara; yo propongo 5-6 efectos por canción y tú eliges) · Además, modcharts de las flechas como los de Mew4Mew (espirales, desplazamientos) · Solo dificultad y mecánica, sin efectos.
P8. **Qué baila en el último minuto de Bird Brain:** Recomendada: iconos y cámara (las flechas no existen) · Un enjambre de pájaros que baila en la pantalla · Nada: solo el vídeo.
P9. **Dibujo del cuchillo de carnicero:** Recomendada: lo dibujo yo en pixel art 16x16 (te enseño una maqueta antes) · Tú lo eliges de la hoja de SMW (no hay cuchillo) · Usar un objeto existente como sustituto.
P10. **W0 (lista de tuberías):** Recomendada: solo lectura (una lista con color por mundo) · ENTER viaja al mundo · Sin lista hasta que tenga estrellas.
P11. **Música del danmaku:** Recomendada: yo elijo para cada castillo la pista de stage y la de jefe de los Touhou 6-11 (de tus copias) según la jefa y te dejo una tabla para cambiar · Tú escoges una por una · Solo la de stage y la de jefe quedan en cada fase de un mismo archivo.
P12. **Hitbox del danmaku:** ya es el dibujo de ToD, pero no se escala con el campo (×1,25). Recomendada: dejarla como en ToD · Agrandar el dibujo ×1,25 (el choque no cambia).
P14. **Game over y victoria del danmaku:** Recomendada: como TH11 (sin resumen en el game over; el bono de nivel se define) · TH11 pero conservando el resumen de resultados.

## Lo que decidí sin preguntar

1. Los números de dificultad de W2 y W3 son los tuyos; no los cambio ni los discuto. Cambian la EXP (segundos × ×0,5-1,5) y todo lo que dependa de ella.
2. «Tayo» = «rayo»; «w4» del Cat Patella = `rio` → `world6` (numeración antigua); «Entity» = Godrays (P1).
3. El punto 8 (sustains) se resuelve **documentando**: no cambio ninguna regla de fallos.
4. Las misiones dobles del mismo tipo usan un **id de misión** opcional (`tipo#n`) y los tipos nuevos `fc`, `hearts`, `sloppy`, `nogear`, `karma`, `health`.
5. Pulsaciones de la carta morada: ≈3 por segundo del hueco, mínimo 6, máximo 24.
6. Karma: +8 % de la barra por fallo, −1 %/s de vida mientras haya, se cura acertando 8 seguidas (ajustable).
7. Colores nuevos de logros: naranja W2 y azul W3 (de prueba) y rosa para el star power.
8. Los mundos del usuario se tocan **a mano** (nodos, misiones, nombres): ningún regenerado.
9. No se programa nada de esto hasta que él lo diga; las maquetas son locales (`.claude/maquetas-correcciones-w1-w3/`).
10. Hay un hueco que no pude cerrar con capturas: pulsar sin nota (26), el botón de VS Vamp pulsado (1), el rojo de un fotograma (6a), las splashes (19) y el cruce de caminos (9). Quedan como *por ver a mano*.

## Sus respuestas (21/12/2026)

Con lista de opciones, tras ver las maquetas:

- **P1 (cubrir):** niebla oscura a ratos sobre sus flechas en Promenade y en «Entity» (Godrays, mientras no diga otra cosa); con la carta verde no sale.
- **P2 (flechas de bloque):** las **vanilla con la «!»** (su idea): la flecha de `noteSkins/NOTE_assets.png` en las canciones normales y la de `pixelUI/noteSkins/NOTE_assets.png` en las pixel, con la paleta del bloque. La «!» va **centrada**: en las de arriba y abajo, en el centro del relleno de color del palo (el contorno de la vanilla es más grueso por un lado), y en las pixel, en la columna 8 de 17. **Apagadas como el bloque vacío de SMW**: solo el borde, fino, a trazos de 2 encendidos y 1 apagado, en el color claro del bloque vacío, **sin relleno y sin «!»** (en las pixel, por la flecha de color, por dentro del borde oscuro). El punteado es **simétrico**: empieza en la punta, sobre el eje de la flecha (la punta queda en medio de un trazo, como las esquinas del bloque vacío), y la otra mitad es su espejo. Maqueta final, **aprobada por él el 21/12**: **`02e-flechas-bloque-final.png`** (la 02c y la 02d fueron pasos intermedios). Sustituye lo del 20/12.
- **P3 (carta morada):** la **B**, un cuadrito por pulsación que desaparece al pulsar; las pulsaciones, según el hueco (≈3 por segundo, entre 6 y 24).
- **P4 (Cat Patella):** **karma y alma**: el karma morado en la barra y, como segunda fase, el alma de Undertale (esquivar cuando no canta BF, como en Heatwave).
- **P5 (karma 70 %):** el 70 % **de la vida que queda**.
- **P7 (efectos de Glitcher 2026, Mortal Dash y Space Girl):** nivel Red Terror **y además modcharts** de las flechas como Mew4Mew (espirales, desplazamientos); se estudian sus scripts (punto F) antes.
- **P8 (Bird Brain):** en el último minuto, sin notas, **bailan las flechas fijas del jugador** (los receptores); la cámara también se puede mover.
- **P9 (cuchillo):** lo dibujo yo en pixel art de 16x16, con maqueta antes.
- **P10 (W0):** la lista de tuberías, **solo consulta**.
- **P11 (música del danmaku):** la elijo yo **siguiendo a Touhou**: la del stage donde sale esa jefa y su tema de jefa. Ejemplo suyo: Cirno en W3, el tema del stage 2 de TH6 y luego «Tomboyish Girl in Love». Tabla en la spec al hacerlo.
- **P12 (hitbox):** el dibujo de ToD **×1,25** (la zona de choque no cambia).
- **P14 (game over del danmaku):** al estilo TH11 pero **con el resumen** de hoy.
- **Punto 30:** personajes de Touhou 6-11 con dibujos nuevos y patrones inspirados, no copiados (ver el punto 30).
- **Al dar el visto bueno al plan (21/12):** «Entity» **es Godrays** (el mod Entity trae Promenade, Shotgun Shell, Parasite y Godrays; en W2 solo están Promenade y Godrays). El **cuchillo** lo diseño yo. La **música** de los danmakus (de nivel y de jefa) la elijo yo y la meto ya; él la revisa después. Pidió ver las maquetas de las jefas de Touhou 6-11 para decidir si entran ya: propuesta de una por castillo en **`16-jefas-touhou-por-castillo.png`** (Rin, Sakuya, Wriggle, Alice, Nitori, Aya, Medicine, Yuyuko, Kaguya, Utsuho y Remilia; la de ToD que tiene hoy cada castillo pasa a jefa intermedia).
- **Sprites de las jefas nuevas (21/12):** los recoloreados de las láminas 15 y 16 no le valen («wakala»). Se dibujan **de cero**, a la escala y con el estilo de ToD, sacando los rasgos de **sus copias de Touhou** (texturas de los `.anm`/`.dat`, solo para mirarlas, con `jefas/anm_ref.py`) y de **fan arts de internet**; él lo validó. Prueba de estilo: **`16b-remilia-utsuho-dibujo-propio.png`** (scripts en `jefas/`). El reparto por castillo, los ataques y la música de la lámina 16 siguen en pie.
- **Retoque pedido (21/12):** «lo más parecido al estilo de Touhou Tales, con varios estilos para elegir», al tamaño de las jefas de ToD. Reglas de ToD sacadas de sus sprites (contorno casi negro teñido, de color en las alas; ojos de 2x2 con blanco por fuera; piel pálida; brazos y piernas de 2 px; sombra lisa a la derecha). Tres versiones de cada una en **`16c-remilia-utsuho-versiones.png`** (scripts `jefas/rem_var.py` y `jefas/uts_var.py`); la que elija marca el estilo de las otras nueve.
- **Pausado (21/12):** no eligió ninguna de las seis. Va a probar a generarlas con GPT: prompt y láminas en **`.claude/prompt-gpt-jefas/`** (`PROMPT.md`, estilo de ToD, referencias de TH6 y TH11; los resultados, en `resultados/`). El punto 30 queda fuera de esta tanda; el resto del plan se hace ya.
  Luego pidió las referencias de las once: `.claude/jefas-gpt.zip` lleva las 14 láminas (estilo de ToD y una referencia por jefa, sacada de sus copias de TH6-TH11) y un `PROMPT.md` con un prompt completo por jefa (tamaño, rasgos y animación). Los scripts, en `.claude/maquetas-correcciones-w1-w3/jefas/` (`dump_refs.py`, `ref_sheets.py`, `make_prompt_md.py`).
- **Después (21/12):** la Remilia de GPT le gustó y el punto 30 pasa a `docs/PLAN_ARTE_GPT.md` (GPT dibuja los personajes; yo los meto).
