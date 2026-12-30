# El programa de Raymond (`OfferingBox.exe`)

> Estado: programado, pendiente de la prueba del usuario · Última revisión: 30/12/2026

Un exe de verdad que el juego deja en `VERY_IMPORTANT_STUFF`: la tienda de Raymond, los ocho candados del TASK KILLER y la página de apagarla, en una sola ventana (decisión suya). Desde el 29/12/2026, también la **guía de objetos** del juego.

## Archivos

| Archivo | Papel |
|---|---|
| `tools/offering_box/OfferingBox.cpp`, `.rc`, `icon.ico`, `build.bat` | El programa (C++, WebView2 dentro, sin DLL) y cómo se compila |
| `assets/shared/data/raymond/OfferingBox.exe` | El compilado, que va con el juego |
| `source/backend/OfferingBox.hx` | Lo copia, escribe sus páginas, lo abre y habla con él |
| `art/raymond/shop.html` (`tools/build_raymond.py pagina`), `art/raymond/arg.html` (`tools/build_task_killer.py`) | Las dos páginas |

Para recompilarlo hace falta Visual Studio 2019 y el SDK `Microsoft.Web.WebView2` (nuget.org) en `.claude/webview2/sdk`, que no va al repositorio.

## La guía de objetos (él, 29/12/2026)

«Que la utilidad de esa tienda también sea para dar una explicación más técnica de todos los ítems existentes». Es la página *Item guide* de la tienda (`shop.html#items`), desde que acaba la primera sesión con Raymond.
A la izquierda, todos los objetos; a la derecha, el que se pulse: dibujo, si es común o único, si se usa en el mapa, qué hace con números, uno o dos consejos, qué nivel lo da, qué tiendas lo venden, a cuánto y con qué star power, y lo que pagan por él.

| Pieza | Qué lleva |
|---|---|
| `source/backend/ItemGuide.hx` | Decide qué conoce el jugador y prepara los datos (`json`), que entran en la página por `{{ITEMS}}` como los demás (`Raymond.shopPage`). Nombres, descripciones, precios, tiendas y lo que paga cada tendero los lee en el momento de donde los lee el juego |
| `assets/shared/data/raymond/item_guide.json` | Qué objetos hay, su dibujo y qué nivel lo da. **Lo escribe `python tools/offering_box/guia.py`**: ejecutarlo al añadir un objeto, cambiarle el dibujo o moverlo de nivel |
| `assets/shared/data/raymond/item_guide_text.json` | Lo escrito a mano, en inglés: qué hace, consejos, reglas y rótulos. **Textos de ejemplo**; se cambian en `dialogos.bat` («Guía de objetos»). `{hot_tea}` o `{red_card}` pone ese nombre |

- **Sin destripar**: lo que no se ha tenido ni visto a la venta sale en silueta y «???», y ni su nombre ni su texto llegan a la página. Un consejo que nombra algo que no se conoce sale cerrado; una tienda sin visitar, sin nombre. Lo visto se guarda en `itemsSeen` de la partida.
- Los cuatro key items del secreto salen en silueta, como en el inventario; el Spell Bookmark, solo cuando se conoce. La Shutdown Note, el objeto glitcheado y el TASK KILLER **no salen nunca**: Raymond no debe saber que se tienen.
- `guia.py --comprobar` avisa si falta el texto de un objeto, si `item_guide.json` se ha quedado viejo o si un texto ya no dice el número que hay en `Items.hx`.
- La página se reescribe al cambiar de pantalla si se ha conocido algo nuevo, y si está abierta se le avisa (`items`).
- Ella lo cuenta una vez en el mapa (`item_guide` en `acts.json`), cuando ya se conocen tres objetos.

- **Se abre también desde el inventario** (él, 30/12/2026): el botón GUIDE, en ITEMS (al lado de USE y DROP, y lleva a la ficha de ese objeto: `shop#items-<id>`), en KEY ITEMS y en HELP. Solo desde que la guía existe.

## Mechanics (él, 30/12/2026)

La página de las mecánicas de las canciones, al lado de *Item guide*: `mechanics-notices.md`.

## Los dibujos de MariSAD (él, 30/12/2026)

La página *MariSAD's drawings* (`shop.html#drawings`), con los 38 dibujos del teatro ya terminados y su título. Existe **solo después de ganar el teatro de W14**; hasta entonces ni el botón ni las imágenes llegan a la página (`DrawingGallery.on`).
Las imágenes, en `data/raymond/drawings.json`, las hace `python tools/offering_box/dibujos.py` con las hojas de `images/sketch/`: **volver a ejecutarlo si cambia o se añade un dibujo**. Los títulos, en `game_lines.json` (`gallery_titles`), en el mismo orden.

## Cómo hablan

- Dos archivos en `VERY_IMPORTANT_STUFF/offering_box/`: `in.txt` (del juego a la página) y `out.txt` (al revés), un mensaje por línea.
- Del juego: `page <página>`, `front`, `quit` y, para la página, `code_on`, `code_bad`, `code_off`, `tasks`, `help`, `stop`, `items`, `open <seis números>`.
- De la página: `typing <lo escrito>`, `code <código>`, `held <n>`, `cut`, `opened`, `closed`, `nowebview`, `fooled` (el escaneo del código ha fallado: `raymond.md`, «Su página no la apaga»).
- El juego sabe si está abierto por un mutex. Mientras lo está va en **ventana** (`ScreenGrip.release('box')`) y no se para al perder el foco.
- **El orden al abrirlo, siempre** (él, 26/12/2026; antes a veces se abría con el juego a pantalla completa): `OfferingBox.open` sale de la pantalla completa, `ScreenGrip.inWindow` comprueba que la ventana ya tiene su barra de título (dos fotogramas; como mucho 3 s) y entonces `launch` lo abre. Vale también para ponerlo delante si ya estaba. Si la pantalla no era aún de Raymond, al cerrarlo vuelve a como estaba. La ventana que se mira es la de SDL (`Native.getHandle`): antes era la primera del proceso, que podía ser un indicador de Windows, y entonces nunca tenía barra de título. Con `-grip`, las pruebas sin `-box` hacen todo eso y lo apuntan en el `.txt` de `-selfshots` sin abrir nada.

## Cuándo existe (él, 26/12/2026)

El juego pone tres mutex y el programa los mira. Si el juego se cierra o se cae, Windows los suelta solo.

| Señal | Cuándo la pone el juego | Qué hace el programa |
|---|---|---|
| `…_OfferingBox_Wanted` | La pantalla de ahora lo ha abierto; Raymond está pidiendo la key card; o el TASK KILLER está a medias (sus notas mandan abrirlo a mano) | Sin ella no se abre: a mano, un error («Nobody is asking for an offering right now. Open the game first…», **texto de ejemplo**); lanzado por el juego y ya fuera de sitio, nada. Abierto y sin ella, se cierra solo |
| `…_OfferingBox_Held` | Se está esperando algo de él: la key card (escena de Raymond), el código del final, los cinco procesos y el anillo de Gaster | No se deja cerrar: ni la X, ni Alt+F4, ni la barra de tareas, ni el botón de la página. Tiembla |
| `…_OfferingBox_Guide` | El juego está abierto y la primera sesión con Raymond, acabada (29/12/2026) | Se puede abrir **a mano** (doble clic), en la guía de objetos, y se queda hasta que se cierre o se cierre el juego. El que lanza el juego no la mira |

- **Se cierra solo** al meter la key card buena, al entrar en la intro (lo abre una frase de la escena del susto y antes se quedaba), y en general al salir de la pantalla que lo abrió.
- Durante el TASK KILLER se puede abrir y cerrar a mano: no se está esperando nada.
- En la escena del susto, mientras ella enseña el botón nuevo, se puede cerrar (no se le pide nada todavía).
- Nunca se toca Alt+Tab, la tecla Windows, el Administrador de tareas (matar el proceso siempre funciona), apagar el PC ni cerrar el juego.

## Comportamiento

- **Al cerrar el juego se cierra también** (él, 25/12/2026).
- La ventana se escapa las **tres** primeras veces que se pulsa la X con el ratón, si la necesita el juego (abierta a mano para leer la guía, no). Después, y con Alt+F4, la barra de tareas o el menú, se cierra salvo que se esté esperando algo de él.
- Ella comenta cada página que se abre y escribe sola en el libro de visitas.
- Tras Unbeatable, el código de la Shutdown Note se escribe en el cuadro del juego **o** en su web; lo de su web va saliendo también en el juego. Antes de eso, su web se ríe.
  Desde el 30/12/2026 (él), van **a la vez en los dos sentidos**: lo que se escribe o se pega en el juego sale en la página («Synced with the game.»), el código lo decide siempre el juego y, con el bueno, la página dice que se sincroniza y su barra carga con el tanto por ciento **de verdad**. Mensajes del juego: `sync <letras>`, `code_ok`, `load <n>` y `code_bad`.
  Con `dock` se ponen uno al lado del otro (el juego a la izquierda y con el teclado) y al cerrarse la ventana del juego vuelve a su sitio. Si no caben, el juego queda delante.
- Con el TASK KILLER se ven los cinco procesos en su ventana a la vez que en el juego.
- Abajo del todo de su web asoma algo raro (`##:::#:`) cuando ya hay candados: lleva a ellos.
- Sin WebView2, o si un antivirus lo aparta, la página se abre en el navegador y todo se puede acabar desde el juego.

## Invariantes (no romper)

- **Sin red**: resolución de nombres cortada, solo se navega a las dos páginas y las dos llevan `default-src 'none'`. Las comprobaciones de `tools/build_task_killer.py` no se quitan.
- La tarjeta sigue siendo **inventada**: empieza por 0000, no cumple Luhn y la página rechaza cualquier otra cosa sin guardarla.
- No lee ni toca ningún otro archivo ni programa. Su única otra función es `undo` (reponer el fondo de pantalla y mandar seguir a Wallpaper Engine si lo paró ella: `mischief.md`).
- Un antivirus puede desconfiar de él: es un exe sin firmar.

## Cómo se prueba

Las pruebas del juego no lo abren salvo con `-box` (y solo entonces ponen los mutex). Sus reglas, con un «juego» de mentira en un escritorio oculto: `.claude/lineas/caja_reglas.ps1 -Exe <exe> -Work <carpeta>` (local), con el exe compilado con `/DPRUEBA` (no abre el navegador ni suena el error). `.claude/lineas/caja.ps1` es el de antes: abre la ventana en la pantalla, no usarlo.
El orden de la pantalla: `-raymond code -raymond-phase 9 -grip -mute` y `-press` para pasar los cuadros; en el `.txt` de las capturas tiene que salir «pantalla completa false, con barra de titulo true».

## Historial

| Fecha | Cambio |
|---|---|
| 30/12/2026 | La página y el programa llaman al juego FNF 2027 Raymond's Revenge (`Raymond.shownExe`); el archivo sigue siendo `FNF2026Playground.exe` |
| 30/12/2026 | El código, sincronizado con el juego; las dos ventanas, una al lado de la otra (`dock`) |
| 30/12/2026 | Páginas *Mechanics* y *MariSAD's drawings*; la guía se abre desde el inventario; al fallar el código, avisa al juego |
| 29/12/2026 | Guía de objetos, y el programa se puede abrir a mano con el juego abierto desde que acaba la primera sesión |
| 26/12/2026 | Solo existe mientras hace falta y, mientras se le espera, no se deja cerrar; se cierra solo con la key card buena y antes de la intro (antes se cerraba siempre con Alt+F4 y se podía abrir a mano cuando fuera) |
| 26/12/2026 | Se abre siempre fuera de la pantalla completa y con la ventana ya comprobada |
| 25/12/2026 | Si se cierra su ventana mientras ella espera la tarjeta o el código, lo dice; y si falta el `.exe`, lo vuelve a poner al abrir la tienda y lo comenta en el mapa (`player-acts.md`) |
| 25/12/2026 | Primera versión |
