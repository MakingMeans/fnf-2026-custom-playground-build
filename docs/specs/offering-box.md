# El programa de Raymond (`OfferingBox.exe`)

> Estado: programado, pendiente de la prueba del usuario · Última revisión: 25/12/2026

Un exe de verdad que el juego deja en `VERY_IMPORTANT_STUFF`: la tienda de Raymond, los ocho candados del TASK KILLER y la página de apagarla, en una sola ventana (decisión suya).

## Archivos

| Archivo | Papel |
|---|---|
| `tools/offering_box/OfferingBox.cpp`, `.rc`, `icon.ico`, `build.bat` | El programa (C++, WebView2 dentro, sin DLL) y cómo se compila |
| `assets/shared/data/raymond/OfferingBox.exe` | El compilado, que va con el juego |
| `source/backend/OfferingBox.hx` | Lo copia, escribe sus páginas, lo abre y habla con él |
| `art/raymond/shop.html` (`tools/build_raymond.py pagina`), `art/raymond/arg.html` (`tools/build_task_killer.py`) | Las dos páginas |

Para recompilarlo hace falta Visual Studio 2019 y el SDK `Microsoft.Web.WebView2` (nuget.org) en `.claude/webview2/sdk`, que no va al repositorio.

## Cómo hablan

- Dos archivos en `VERY_IMPORTANT_STUFF/offering_box/`: `in.txt` (del juego a la página) y `out.txt` (al revés), un mensaje por línea.
- Del juego: `page <página>`, `front`, `quit` y, para la página, `code_on`, `code_bad`, `code_off`, `tasks`, `help`, `stop`, `open <seis números>`.
- De la página: `typing <lo escrito>`, `code <código>`, `held <n>`, `cut`, `opened`, `closed`, `nowebview`.
- El juego sabe si está abierto por un mutex. Mientras lo está va en **ventana** (`ScreenGrip.release('box')`) y no se para al perder el foco.

## Comportamiento

- **Al cerrar el juego se cierra también** (él, 25/12/2026).
- La ventana se escapa las **tres** primeras veces que se pulsa la X con el ratón. Alt+F4, la barra de tareas y el menú de la ventana la cierran siempre.
- Ella comenta cada página que se abre y escribe sola en el libro de visitas.
- Tras Unbeatable, el código de la Shutdown Note se escribe en el cuadro del juego **o** en su web; lo de su web va saliendo también en el juego. Antes de eso, su web se ríe.
- Con el TASK KILLER se ven los cinco procesos en su ventana a la vez que en el juego.
- Abajo del todo de su web asoma algo raro (`##:::#:`) cuando ya hay candados: lleva a ellos.
- Sin WebView2, o si un antivirus lo aparta, la página se abre en el navegador y todo se puede acabar desde el juego.

## Invariantes (no romper)

- **Sin red**: resolución de nombres cortada, solo se navega a las dos páginas y las dos llevan `default-src 'none'`. Las comprobaciones de `tools/build_task_killer.py` no se quitan.
- La tarjeta sigue siendo **inventada**: empieza por 0000, no cumple Luhn y la página rechaza cualquier otra cosa sin guardarla.
- No lee ni toca ningún otro archivo ni programa. Su única otra función es `undo` (reponer el fondo de pantalla: `mischief.md`).
- Un antivirus puede desconfiar de él: es un exe sin firmar.

## Cómo se prueba

Las pruebas del juego no lo abren salvo con `-box`. Solo, con mensajes y capturas: `.claude/lineas/caja.ps1` (local), sobre una carpeta temporal.

## Historial

| Fecha | Cambio |
|---|---|
| 25/12/2026 | Si se cierra su ventana mientras ella espera la tarjeta o el código, lo dice; y si falta el `.exe`, lo vuelve a poner al abrir la tienda y lo comenta en el mapa (`player-acts.md`) |
| 25/12/2026 | Primera versión |
