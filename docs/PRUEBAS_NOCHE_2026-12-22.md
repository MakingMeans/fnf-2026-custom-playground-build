# Pruebas de usuario de la noche del 22/12/2026 (caza de bugs)

Pruebas automáticas con el bot y capturas de ventana (PrintWindow), **siempre con `-mute`**, sobre la build debug de las 02:51
(`export/debug/windows/bin/FNF2026Playground.exe`, más nueva que todo el código y los assets). No se ha tocado código ni datos, ni
la partida (`funkin.sol`): todo con `-mute` (copia en memoria) o `-fresh`. Evidencias en `.claude/pruebas-noche/` (local).

**Resultado corto: ningún bug de gravedad alta ni media confirmado.** Dos detalles de interfaz (baja) y dos sospechas reales (S1, S2). Lo demás
funcionó. El bug de Ursed que contó el usuario (las flechas del rival visibles al principio) **no se reproduce** en esta build.

## Qué se ha probado

**Comprobaciones estáticas** (scripts en el scratchpad, solo lectura):
- Los 19 mundos (`assets/shared/overworlds/*.json`): ids, caminos, warps, canciones, remixes, objetos, notas (contra `codes.json`),
  danmakus, tiendas, imágenes, músicas, `opensWith/closesWith` y tipos/ids de misión: sin referencias colgadas. Los nodos sin
  entrada por camino (world13, world1x, world2x, world5) son islas unidas por warps (a propósito).
- `song_blocks.json` (cinco canciones: canciones, carriles 0-3, colores, tiempos ordenados), `block_arrows(.pixel).xml` (8 colores ×
  4 direcciones × normal/`empty_` = 64 fotogramas), `loops.json` y sus `.ogg`, `freeplay.json` (19 grupos, 159 canciones, sin duplicados,
  portadas), `codes.json` (3 códigos, sus 3 notas), los 35 logros con su PNG, los 14 castillos del danmaku (patrones, enemigos, músicas,
  campos, fotogramas, hechizos, retratos, `bar` creciente), 749 JSON válidos y sin BOM, XML modificados válidos, atlas nuevos sin
  fotogramas fuera de la imagen.
- Builds: la debug tiene todos los assets. La release (02:00) está desfasada (16 archivos del danmaku: castillos, `patterns.json`,
  sprites, `pause/th11*` y los cambios de DanmakuState/DanmakuData/Main/DmPlayer/ExtrasState): esperado, hay que recompilar si se
  quiere probar el danmaku en release. Los 13 «faltantes» (`BBBump`, `PessyBump`, `JingleBB`… y `shared/readme.txt`) son assets condicionales
  (`assets/secrets`, `TITLE_SCREEN_EASTER_EGG`): falso positivo.
- Sin texto en español para el jugador en el diff de `source/`, sin TODO/FIXME nuevos.

**Canciones con el bot** (`tools/run_songtest.ps1`, FPS, memoria, saltos de cámara, errores de consola):
- W1 completo: Parish, Lo-Fight y su Erect, Poems n Thorns, Miku, Chocolate Milk, Vanilla Milk, World Is Mine, Let There Be Light, Bad Day,
  High School Conflict.
- W2 completo: Vamp, Your Reality, Promenade, Paracetamol, Violent, Vivacious, Godrays, Flintstone.
- W3 completo: Glitcher, Glitcher 2026 Ver., Weathergirl, Cat Patella, Mortal Dash, Machine Love, Space Girl, Butcher Vanity, Birdbrain, Avulsion.
- Todas terminan («Cancion terminada»), 0 errores de scripts, peor segundo ≥ 77 FPS salvo lo anotado abajo.
- Cartas: amarilla/morada/verde/marrón/roja/azul/naranja en Ursed, Red Terror, Butcher Vanity, Flintstone, Let There Be Light, Bad Day, Vamp
  (con `-missevery`, `-blast`, dos cartas con `-slots 2`). Bloques «!» con `-blocks` en Ursed, Butcher Vanity, Flintstone, Let There Be Light.
- Objetos (`-item`) con `-missevery`/`-letgo`/`-spacemiss`/`-nobot`: Skull, Note Block, Two-Faced Coin, Eraser, Butcher Knife, Safety
  Goggles, Cape Feather, Starman, P-Switch, Yoshi Egg, Fire Flower, monedas, bayas, Pocket Watch, etc.
- Muerte y Game Over (`-die` + capturas) en Parish, Avulsion, Cat Patella, Birdbrain, Mortal Dash, Let There Be Light, Ursed, Flintstone;
  pausa en Ursed, Vamp, Avulsion, Cat Patella; pantalla de EXP (`-exp`) en Parish y Birdbrain.
- Ursed por el camino real (`-song ursed -botplay`, y `-test`, con y sin `-downscroll`) con capturas cada 0,4 s, para el bug del usuario.

**Danmaku**: los 14 castillos con `-dm-bot` (todos llegan a «bot: victoria», 243-430 MB), Reimu (default/blue/green) y Marisa
(default/purple), foco y bomba con `-dm-god`, `-dm-menu clear|over|pause`, EXTRAS (`-extras`, `-extras-records`, `-extras-all`) y elegir
personaje.

**Mapa**: W0, W1, W2, W3 con `partidas/todo.txt` y con `-fresh`; lista de niveles (W0/W1/W3); menú previo (varios nodos); inventario
(cartas, objetos, ayuda); bolsa llena (`-itemfull`); tutoriales; paseos (`-walk`) y warp (`-warp`); revelado (`-reveal`); tienda de Gaster
(menú, venta, compra); título, menú principal, Freeplay, logros, códigos y opciones.

## Bugs confirmados

### Baja (2)

**B1. EXTRAS: la segunda línea de la fila elegida roza el borde de abajo del recuadro.**
- Dónde: `ExtrasState`, la lista de castillos.
- Repro: `FNF2026Playground.exe -extras -extras-all -extras-records -mute`.
- Pasa: en la fila resaltada, «CLEARED   HI 3046110» queda pegada a la línea inferior del recuadro azul y parece subrayada. Debería tener un margen.
- Evidencia: `.claude/pruebas-noche/extras_fila_seleccionada.png`.
- Pista: la altura del recuadro de selección es de una línea y media; ver cómo se dimensiona en `ExtrasState`.

**B2. Pausa de Ursed: la etiqueta «Pause Menu» pisa el borde de los iconos/corazones de arriba a la izquierda.**
- Repro: `FNF2026Playground.exe -song ursed -test -mute -pause 25` (en `run_songtest.ps1`: `-Pause 25`).
- Pasa: el texto amarillo «Pause Menu» queda justo bajo la fila de corazones/iconos y se solapa unos píxeles con el icono de Isaac. Es solo estético.
- Evidencia: `.claude/pruebas-noche/ursed_pausa_etiqueta_sobre_corazones.png`.

## Sospechas (no confirmadas)

**S1. Paracetamol, memoria alta: 1,09 GB en uso y 1,97 GB privados** (`tools/run_songtest.ps1 paracetamol`).
`docs/SONG_PORTS.md` anotó 948 MB en uso (línea ~1057) después de `lazy_chars`; hoy sale un 15 % más. Sigue por debajo del límite de 1,5 GB
en uso, pero con el portátil justo de RAM es la canción más pesada de W1-W3. Otras cifras de esta noche: Let There Be Light 790-900 MB en uso
(1,33-1,40 GB privados), Flintstone 742 MB, Violent 677-765 MB, Avulsion 650-690 MB. Merece mirar si hay algo nuevo que se cargue de más desde
`lazy_chars`.

**S2. Flintstone con la carta verde: un tramo a 45 FPS (segundos 158-162 de la canción).** `flintstone -card green -lifelog` → «peor
segundo 45 FPS, 4 segundos por debajo de 60», 18,9 ms por fotograma (update 1,9, draw 3,3, **resto 13,7 ms**, 85 tweens). La misma canción sin
carta (`w2_flintstone`) y con bloques (`b9`) no baja de 129-136 FPS. Esa tanda empezó con solo 1,74 GB de RAM libre, así que lo más probable es
que fuera el sistema paginando (el «resto» no es dibujo ni update). No lo he repetido con más RAM libre: conviene repetirlo antes de darlo por malo.

**S3. Con `-missevery`/`-letgo` en botplay, la precisión sigue en 100 % y «Perfect!!»** (por ejemplo Ursed: «ACC: 100 % - CLEAR» con 14 fallos;
Parish: «Misses: 3 | Rating: Perfect!! (100%)»). Es Psych de serie: en botplay los aciertos suman `totalNotesHit` pero no `totalPlayed`
(`PlayState.hx` ~3660), así que el cociente se queda ≥ 1. Solo se ve con las pruebas del bot; con teclado sí cuenta `totalPlayed`. No es bug del juego.

## Descartado (no son bugs)

- **El bug de Ursed del usuario (flechas del rival visibles los primeros segundos): no se reproduce.** `UrsedStage.updatePost` ya pone a 0 el alfa de las
  flechas del rival y de sus notas cada fotograma (el código es de las 00:27 y la build debug de las 02:51 lo incluye). Comprobado a 0,4 s,
  desde que aparece la escena (≈3,8 s tras arrancar) hasta los 24 s, con `-song ursed -botplay`, `-test` y `-test -downscroll`: en el
  campo del rival no sale ninguna flecha ni receptor, solo el fundido de entrada de los receptores del jugador. Si lo vio en su build, es de antes de ese arreglo: recompilar.
  Evidencia: `.claude/pruebas-noche/ursed_primeros_segundos_test.png` y `..._downscroll.png`.
- «CARDS 0/8 / ITEMS 0/8 / IN USE 0/3» en el inventario: era mi lectura errónea del «8» de la fuente pixelada; es **8/8, 8/8, 0/3** (evidencia
  `.claude/pruebas-noche/inventario_contadores_8_8.png`, ampliada).
- `-node w1-5 -presong` con `todo.txt` no abre el menú previo: la prueba pulsa ENTER a los 1,5 s y se lo come el cuadro del premio («You got SUNKY'S
  CEREAL!»), que sale primero porque el nodo tiene `item` y todas las estrellas. Comportamiento a propósito (harness; con `-fresh` abre el menú). Evidencia
  `harness_premio_se_come_ENTER.png`.
- «This warp does not lead anywhere» con `-warp` en el mapa W0: el arranque de W0 es un cruce (`cruce-1`, tipo `empty`), no un warp. Evidencia `harness_warp_en_cruce.png`.
- `-shot` (captura interna con `BitmapData.draw(FlxG.stage)`) cierra el juego con acceso inválido en `lime.ndll` con el «GPU Caching» activo (~10 volcados en
  `%LOCALAPPDATA%\CrashDumps` entre 04:45 y 04:48): es la limitación conocida del arnés, no del juego. Con `-shotat 60` y PrintWindow no ocurre.
- Brown (café) ya no salva del ataque mortal (`cardSavesLife` siempre `false`, decidido): `-card brown -blast 40` acaba en Game Over a propósito.
- Los saltos de cámara (> 30 px) de Space Girl (52, un solo momento a los 99 s), Red Terror (79 a los 239-247 s), Flintstone (8) y Vivacious (7)
  son efectos de las propias canciones.
- El aviso `Could not create animation: "purpleholdend"` de Ursed en la consola es el de Psych de serie (el atlas solo trae la errata `pruple end hold`).
- Con `partidas/todo.txt` salta `star_power_120` (177 de poder de estrella) y los logros apilados a la izquierda tapan ~1/4 del mapa en las capturas: ya está en BACKLOG («apilados») y es de la partida de prueba.
- El depurador de HaxeFlixel sale abierto en la build debug con `-song X -botplay` (sin `-test`): es de debug.
- Safety Goggles sin nodo en el mapa: a propósito desde el 21/12 (`specs/items.md`). `EXTRAS` solo lista 3 castillos: `DanmakuData.LIST = castle1..3`, a propósito.
- Cosas raras pero válidas: `world1::castillo-final` tiene `dodge 5` y `dodge 0` a la vez (redundante); las canciones de tutorial se repiten en muchos nodos de W4+
  (marcadores de posición).

## No se ha podido probar

- **Sonido** (todo con `-mute`): música, fundidos, efectos, volumen. Es lo que más conviene probar a mano.
- **Teclado y ratón reales**: nada de simulación (regla). Los menús que se manejan con teclas solo se vieron con las pruebas de arranque
  (`-presong`, `-inventory`, `-shop-*`, `-dm-menu`, `-press`).
- **Release**: la build está desfasada; no se probó el danmaku en release ni se compiló.
- **Rendimiento real**: solo debug, y con la RAM libre variando de 0,7 a 5,3 GB según lo que tuviera abierto el resto del equipo.
- **Animación fina del danmaku** (patrones de jefes, hechizos): solo con el bot y capturas cada 45-60 s; el bot gana los 14, pero no dice si
  son justos o se ven bien.
- **El cambio de música de W1 al jefe**, y los tiempos de los fundidos (necesitan oído).
