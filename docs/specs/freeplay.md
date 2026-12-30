# Freeplay

> Estado: hecho, pendiente de la prueba del usuario · Última revisión: 24/12/2026
> Maquetas: `.claude/maquetas-freeplay/` (local; las elegidas, `capturas/hk_1b.png` sin la lista de abajo y `hk_2a.png`)

El Freeplay al estilo del mod Hakurei II (pedido el 18/12/2026). Primero se elige el mod de origen en un carrusel de
portadas oficiales y luego la canción en una tabla con su portada, duración, dificultad (1-10, en estrellas), récord y
mecánicas. Arriba, cuántas canciones hay desbloqueadas de cuántas. Lo aún cerrado en el mapa sale como «? ? ?».

## Archivos

| Archivo | Papel |
|---|---|
| `source/states/FreeplayState.hx` | Las dos pantallas, el buscador, escuchar (MusicPlayer) y la salida al jugar |
| `source/objects/HakureiStyle.hx`, `source/objects/HakureiBackground.hx` | Colores, letras, barras y fondo de Hakurei II, comunes con el menú principal y los logros (18/12/2026) |
| `source/objects/MusicPlayer.hx` | El panel de «escuchando» (ESPACIO), abajo de la tabla |
| `assets/shared/data/freeplay.json` | Grupos, su orden y los datos de cada canción (lo genera `tools/song_difficulty.py`) |
| `assets/shared/images/freeplay/covers/<grupo>.png` | Portada de cada mod (400×400): logo oficial sobre arte del mod, o su álbum |
| `tools/freeplay_mod_covers.py` | Portada de los mods que no traen ninguna: el dibujo de su canción y su nombre debajo (30/12/2026) |
| `assets/shared/images/freeplay/covers/extras/<mod>.png` | De donde salen las de Hex, QT, Akage, Hakurei II, OEEA, Ghost Train y Atrocity (copiadas a `covers/<grupo>.png`) |
| `assets/shared/images/freeplay/songs/<id>.png` | Portada de cada canción (300×300): arte oficial o captura de su escenario, siempre llenando el cuadro entero |
| `assets/shared/images/freeplay/ui/locked.png` | La portada «?» de lo cerrado (`covers/stacks239` de Hakurei II) |
| `assets/base_game/shared/shaders/hakurei-menu.frag` | El fondo de Hakurei II (luna, niebla, pétalos), sin cambios |
| `assets/shared/sounds/touhou/menu_*.ogg` | Mover, aceptar, volver y «no se puede» (Touhou 11, `tools/ports/touhou_menu_sfx.py`) |
| `tools/build_freeplay_art.py` | Rehace las portadas desde los mods (`--no-copy`, `--sheets DIR`) |
| `tools/freeplay_stage_shots.ps1`, `tools/freeplay_stage_covers.py` | Portadas de las canciones sin arte oficial: un cuadrado de una captura de su escenario sin HUD. Capturas en `.claude/capturas-freeplay/` (local); el encuadre de cada una, en `CROPS` |
| `assets/fonts/Airnt.otf`, `tools/build_menu_font.py` | La letra de Hakurei II, sin ligaduras y con los signos que no traía |

## Datos

`data/freeplay.json`:

```json
{
  "groups": [{"id": "dustin", "name": "Friday Night Dustin'", "songs": ["thermal-shock", "cornered"]}],
  "hidden": ["tutorial", "tutorial1"],
  "songs": {"cornered": {"mod": "Friday Night Dustin'", "difficulty": 5, "length": 307, "mechanics": ["Misses x2"]}}
}
```

- `groups`: en el orden del carrusel. `id` = nombre de su portada; `songs` = ids de canción (`Paths.formatToSongPath`).
- Una canción de las semanas que no esté en ningún grupo ni en `hidden` va a un grupo «Extras» que sale solo entonces (así no se pierde una nueva).
- `songs.<id>`: `difficulty` 1-10 (0 o sin poner = sin estrellas), `length` en segundos (con la dificultad, también da la EXP del mapa,
  `SongRewards.firstXP`), `mechanics` (en inglés, lo ve el jugador) y `mod` (el mod de origen, el «from» del panel).
- Sin `freeplay.json`, un grupo por semana (su `storyName`).
- No escribe nada en la partida.

## Orden (24/12/2026, pedido por el usuario)

- **Dentro de una colección**, el orden de su mod de origen: su lista de semanas, su Freeplay o su menú de historia. Un remix va siempre pegado a la canción de la que sale.
- **Las colecciones**, por lo lejos que está del primer nodo de W1 la primera de sus canciones que se encuentra: cuántos niveles hay que pasar para llegar (el grafo de `tools/world_graph.py`) y, a igualdad, los pasos andando.
  Evil B01-K1LL3R va la primera, porque TR-BK se juega con Raymond antes que el mapa.
- El orden de cada colección está escrito en `GROUPS` de `tools/song_difficulty.py`; el de las colecciones se calcula solo. Tras mover canciones de nodo: `python tools/song_difficulty.py --orden` (solo cambia el orden, ni dificultades ni datos).
- Hit Single va por carpetas, que su mod no trae una lista.

## Comportamiento

- Pantalla de mods: carrusel infinito (izquierda/derecha, rueda); la elegida grande con marco y brillo rosa, las demás
  más pequeñas, inclinadas y oscurecidas. Debajo, el nombre y «X / Y songs unlocked» con su barra. ENTER abre el mod;
  un mod sin ninguna canción abierta sale como «? ? ?» con la portada «?» y no se abre (sonido de «no se puede»).
- Pantalla de canciones: tabla de 10 filas con barra de desplazamiento; la elegida, en rosa con fondo y un rombo.
  El nombre que no cabe encoge la letra (nunca se corta).
  Panel izquierdo: nombre, «from» (el mod de origen), portada (la de la canción o, si no tiene, la del mod), duración,
  récord (acierto y letra: S ≥ 95, A ≥ 90, B ≥ 80, C ≥ 70, D), dificultad de Psych si hay más de una y mecánicas.
  Todo tiene su sitio fijo: el nombre y el mod van centrados en huecos de dos líneas (si no caben, encoge la letra:
  `HakureiStyle.fitBox`), así que la portada y lo de debajo no se mueven de una canción a otra.
- Una canción cerrada: «? ? ?», portada «?» y «unlock it on the map» (o «enter its code to unlock it» si es de código, o «only Raymond can unlock it» en TR-BK, Killbind y, desde el 24/12/2026, You Are y Daisuki: `Raymond.lockedSongs()`).
- Teclas: flechas, ENTER jugar, ESPACIO escuchar, CTRL modificadores, C cartas (si se tiene alguna; `cards.md`), RESET borrar récord (vacío por defecto), ESC volver.
- En esa pantalla, arriba y abajo eligen si la carta va con sus pegas o sin ellas; sin ellas, la barra de arriba añade «no drawbacks» (29/12/2026; `cards.md`).
- La carta que se lleva sale en la barra de arriba, pegada a «songs unlocked»; si el título de la colección es largo, solo su dibujo.
- F abre el buscador (en las dos pantallas): lo que se escribe filtra por nombre de canción o de mod entre las abiertas
  de todos los mods; con el buscador abierto, las letras escriben (y las teclas de volumen no suenan); flechas, ENTER y ESC.
- Al volver de una canción se vuelve a la misma lista (mod o búsqueda) con esa canción elegida.
- Letra Airnt (la de Hakurei II) para todo, también las mecánicas; las duraciones y los récords, en Eurostile, porque los números de Airnt se leen
  peor. Si un texto lleva un signo que Airnt no tiene (`&`, `♪`...), solo ese signo va en Eurostile, nunca el texto entero.
- Salida al jugar, la de Mario's Madness: destello, su sonido, la fila elegida se queda, zoom y fundido en 3 s.

## Invariantes (no romper)

- Solo salen abiertas las canciones de niveles ya superados, o abiertos en un mundo al que ya se ha llegado (un nodo que empieza abierto no basta: 23/12/2026), y los remixes cuya normal ya se ha superado (`OverworldData.lockedSongs()`) y las de códigos
  conseguidos (`CodesState.lockedCodeSongs()`); las demás cuentan en el total y se ven como «? ? ?» (decisión del 18/12).
- **Un grupo por cada mod de verdad, aunque sea de una canción** (él, 30/12/2026; cambia lo del 18/12): fuera «FNF 2024 Copy-Paste», que era una recopilación sin créditos, y «Extras». Son 39. De dónde sale cada canción, en `docs/CREDITS.md`; Night of Nights (Classic) y Laughing Fit son probables, no seguras. Markov va con Doki Doki Takeover e Ievan Polkka BF Mix con Ievan Polkka.
- Las portadas de canción llenan el cuadro: ni franjas desenfocadas ni márgenes (pedido el 18/12).
- La letra no junta las repetidas (EE, OO...): `Airnt.otf` se hace con `build_menu_font.py`, no se copia del mod.
- MusicPlayer usa `songs`, `curSelected` y `holdTime` del estado: si se renombran, cambiarlo también allí.

## Cómo se prueba

- `-freeplay -mute` (debug): abre el Freeplay y escribe `freeplay_songs.txt` (grupo, canción, id, abierta, dificultad,
  duración, mod). Con `-fp-group <id>`, `-fp-song <id>` o `-fp-search <texto>` (guion bajo = espacio) abre esa pantalla.
- Capturas: `-snap 2,4` (internas); con `-press "ui_right@2,accept@3"` se mueve sin teclas simuladas.
  Las internas no pintan el fondo (shader): para verlo, capturar la ventana (PrintWindow). `-fp-lockdemo` (solo debug) cierra
  los grupos impares y una de cada tres canciones de los demás, para ver «? ? ?» sin tocar la partida. `-fp-listen` (con `-fp-group`) pone
  a sonar la canción elegida a los 1,5 s, para ver el panel del MusicPlayer. `-fp-card <color>` empieza con esa carta puesta, `-fp-card-free`, sin sus pegas, y `-fp-cards` (con `-fp-group`) abre la pantalla de las cartas.
- La partida de las pruebas es una copia aislada (`-mute`): ahí casi todo sale cerrado salvo lo que no está en el mapa.

## Historial

| Fecha | Cambio |
|---|---|
| 27/12/2026 | Tecla C: llevar una carta en Freeplay |
| 29/12/2026 | La carta, con sus pegas o sin ellas |
| 18/12/2026 | Freeplay nuevo al estilo de Hakurei II: carrusel de mods, tabla de canciones, buscador, portadas oficiales |
| 19/12/2026 | Las trece canciones de W1 se abren al llegar a su nodo, y los remixes al superar la normal; dificultad de las trece, la que decidió el usuario |
| 18/12/2026 | Corregido tras su revisión: letras repetidas, ficha con sitios fijos, 76 portadas que no llenaban el cuadro y las mecánicas en la misma letra |
| 19/12/2026 | Portadas de Poems n' Thorns, Ursed, Bad Day, High School Conflict y Red Terror con el rival centrado; grupo FNF 2024 Copy-Paste y sus cinco portadas (`RIVALS`, `pack_cover`) |
| 20/12/2026 | **Corrección del usuario**: las de `AUTO` estaban mal (fondo de la captura muy desenfocado, con BF detrás, y el rival entero y pequeño). Las buenas son Poems n' Thorns y High School Conflict. Método nuevo para todas las de captura (`RETRATO`, `portrait_cover`): el escenario sin personajes (`-nochars`) alrededor del rival, poco desenfocado, y el rival grande, cortado por abajo si es alto. Pendiente de sacar las capturas limpias |
| 20/12/2026 | 40 portadas más con el rival del chart encajado sobre su captura muy desenfocada (`AUTO`) y las 17 del Vocaloid Pack de vídeo, un fotograma del vídeo centrado en la cara (`VIDEO`). Siguen con la captura: Atrocity, Termination, Test, Future Sound, Glitcher (las dos) y World of Chaos |
| 20/12/2026 | Las 51 de retrato hechas con las capturas limpias (`-NoChars`): el escenario sin personajes y el rival grande. World of Chaos con `woc-monica` (la del chart sale de espaldas); Termination y Atrocity, recortadas de la captura. Test se queda con la de antes (su rival no existe en la build) |
| 21/12/2026 | Eligió «el rival de la partida» para las siete que quedaban: Test (con el BF pixel rival, que se había borrado con el juego base y vuelve: `bf-pixel-opponent`, `bfPixel`, su icono), Atrocity (`ah`) y Termination (`singUP`) desde su atlas, Future Sound con Miku (su rival es invisible), World of Chaos entera (`zoom`) y las dos Glitcher más claras, enteras y con un halo celeste (`brillo`, `halo`, `luz`; la 2026 con otra pose) |
| 23/12/2026 | Las canciones de los nodos que empiezan abiertos en su mundo ya no salen abiertas sin haber llegado a él |
| 24/12/2026 | Canciones en el orden de su mod, remixes pegados y colecciones por lo pronto que se llega a su primera canción |
| 30/12/2026 | Un grupo por cada mod de verdad: diecisiete grupos nuevos con su portada, y fuera FNF 2024 Copy-Paste y Extras |
