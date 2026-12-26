# Plan en paralelo (25/12/2026)

> Estado: en marcha · Lo pidió él la noche del 25/12/2026: repartir sus correcciones en varias sesiones mientras él juega y revisa.

## Cómo trabaja cada uno

| Quién | Qué hace | Dónde lo deja |
|---|---|---|
| Él | Juega la **release** con la partida limpia, apunta en la página de correcciones (`herramientas.bat`, 12) y edita textos en `dialogos.bat` | `docs/AUDITORIA_CANCIONES.json`, los JSON de los textos y `docs/REVISION_DIALOGOS.json` |
| Principal | Junta lo de todas, lee su auditoría, compila debug y release cuando él cierra el juego, y lleva `CHANGELOG`, `BACKLOG`, `DECISIONS`, `CLAUDE.md` y el commit | este documento |
| Cada sesión | Lo suyo de la tabla de abajo, con su spec al día | `.claude/paralelo/<nombre>.md` |

La release no cambia mientras él juega. Las versiones nuevas salen por tandas: cuando una sesión acaba, la principal lo prueba todo junto y le avisa de que puede cerrar para compilar.

## Reparto

### Primera tanda

| Sesión | Puntos suyos | Archivos que son solo suyos |
|---|---|---|
| `canciones` | Sección de alma invisible de Cataclysm (después de Sansfield, imposible) y su game over; intro de Trick or Trouble que no se salta; quitar el «Psych Engine 0.5.2h» de las de Touhou Funkin'; misión de Godspeed de 10 a 20 fallos; icono de BF de siempre → el de Mario's Madness; barras verde y roja → color de los iconos. Añadido suyo del 26/12: el corazón del alma azul se gira con la gravedad | `PlayState`, `source/states/stages/`, `HealthBar`, `HealthIcon`, personajes (`characters/*.json`), los charts, `song_extras.json` y la misión de `w12-5` en `world12.json` |
| `mapa` | Evento de Lost World que choca con la tubería y los nodos; tienda de Gaster en W0 sobre terreno, sin puente; al echarte Raymond, seguir en el nodo de W3; quitar siempre la pantalla completa antes de abrir el otro programa; incendio de W13 como el de Angel Island (Sonic 3) | `OverworldState`, `source/objects/events/`, `MapEvents`, `TaskKiller`, `OfferingBox`, `ScreenGrip`, `world0.json`, `worldl.json`, `overworld_events.json` |
| `plataformas` | Cámara cómoda, sonidos, partículas, mecánicas nuevas con ideas de Celeste, y puertas que se abren pulsando arriba. Suyo del 26/12: revisar los sprites y los vídeos en `.claude/plataformas/revision.html` (se rehace con `hoja.py`), donde también elige las mecánicas nuevas | `PlatformState`, `source/backend/platform/`, `platform/` (datos, imágenes, sonidos), `tools/platform_check/`, `tools/build_platform_*.py`, las teclas de PLATFORMING |
| `menus` | Mismos sonidos de moverse, aceptar y volver en todos los menús y pausas; nota del código (sonidos y «Copied!» que se sale); los 33 códigos libres con su vídeo o imagen en la tele | `source/options/`, `source/substates/` (menos los game over), `CodesState`, `codes.json`, `assets/videos/` |

### Segunda tanda (al acabar una de las de arriba)

| Sesión | Qué |
|---|---|
| `danmaku` | Segundo tipo de disparo de Reimu y de Marisa, cada uno con su spell card. **Hecho el 26/12** (`docs/specs/danmaku.md`) |
| `finales` | Los finales, con lo que él elija en `.claude/finales-gemini/ideas.html` (once variantes; se guarda en `respuestas.json`, al lado, y se sirve con `python -I hacer_ideas.py --abrir 8791`). **Ya eligió (26/12)**; y dio el visto bueno a los bocetos: la lista, en `docs/specs/raymond.md`, «Los dibujos que vienen». Encargo para Gemini, hecho (`encargo.py`, `finales-gemini-2.zip`). Empieza cuando él pase los dibujos |
| `auditoria` | Sus correcciones de canciones, según las vaya escribiendo |

## Reglas para no pisarse

1. **Misma carpeta para todas, sin worktrees ni commits.** Commitea él.
2. Cada archivo tiene un solo dueño (tabla). Si hace falta tocar uno ajeno, se le pide a su sesión, o a la principal si aún no hay. `Main.hx`, `Paths`, `ClientPrefs` y `Controls` son comunes: cambios pequeños, releyendo el trozo justo antes y sin reformatear.
3. **Los textos de los personajes no se tocan**: él los está editando en `dialogos.bat` (`raymond/script.json`, tiendas, pistas, notas, danmaku). Una frase nueva se apunta en `.claude/paralelo/<nombre>.md`.
4. El código, siempre en estado de compilar: cambios cortos y comprobación de tipos (`bash .claude/tc.sh`) al acabar cada uno. Si falla un archivo ajeno, esperar tres minutos y repetir; si sigue, avisar a su sesión.
5. **Memoria**: el portátil tiene 16 GB y él está jugando. Se compila de uno en uno con el candado, y una sola prueba del juego a la vez. Mirar antes la RAM libre: con menos de 2 GB, esperar.
6. Compilar: `HXCPP_COMPILE_THREADS=2 nice -n 15 bash .claude/lineas/aparte.sh`, solo cuando haya un bloque entero que probar. Tiene que decir «aparte: salida 0». Lleva lo de todas las sesiones, así que si otra acaba de compilar con lo tuyo dentro, no hace falta repetir.
7. Nunca se compila sobre `export/debug` ni `export/release`, ni se cierra un juego que no se haya abierto. Los assets nuevos se copian a `export/debug/windows/bin/assets` (nunca a la release: esa la está jugando él).
8. Pruebas sin ventanas ni sonido: `bash .claude/lineas/carriles.sh "nombre|argumentos|segundos"`, con `-mute` y `-raymond-pc Sam`. Las capturas quedan en `.claude/pruebas/<nombre>/`; el nombre empieza por el de la sesión.
9. Su partida (`funkin.sol`) no se toca, y las travesuras de Raymond no se prueban de verdad.
10. Al acabar: `.claude/paralelo/<nombre>.md` con lo hecho, lo que falta, las líneas para el `CHANGELOG` y para el commit, y lo que tiene que probar o decidir él.
