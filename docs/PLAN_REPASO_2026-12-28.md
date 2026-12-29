# Repaso de la noche del 28/12, con Opus

> Estado: en marcha desde la tarde del 28/12/2026 · Lo pidió él tras probar la release.

## 1. Sus palabras

- «Veo que algunas de las tareas que dejé de la última noche del plan que se ejecutó no se resolvieron de la forma más adecuada. Por ejemplo, los game overs de las canciones de Sonic X [Sonic.exe] y hacer que Broken Reality sea casi igual a su mod original.»
- «Me gustaría ver si repites el plan de noche de la misma forma, con las mismas sesiones, pero usando Opus en esas sesiones, no Sonnet.»
- «Sigo sintiendo que jugar las canciones de Friday Night Dustin se siente diferente en esta build que en el modo original. Entonces quiero que también analices eso.»
- «Súbele a Broken Reality más una dificultad» (9 → **10**).
- «Quiero que hagas tus niveles de plataformeo, los que son enteramente diseñados por ti, más largos todavía, con más dinámicas, que se sienta rico y fluido pasarlos, que todo tenga un propósito de ser, que no sean chiseables, es decir, que no se pueda saltar una cosa porque sí, que todo tenga una razón de ser, que esta plataforma tenga una razón de ser.»
- El mapa: el mundo elegido, también con su cuadro amarillo si es de la región principal.
- Los créditos: los mundos que no se han visto, sin imagen ni título (bloqueados o con interrogación).
- Los finales: que cada imagen pueda llevar dos textos o más, no uno por imagen.
- Lo que ya ha visto él en la release (28/12, tarde): Broken Reality «no se siente igual que en su modo original», y los game over de Sonic.exe **con Lord X** (Fate y Hellbent) «tienen una pequeña transición al principio que está mal acomodada».

Lo que hay que repetir es `PLAN_NOCHE_2026-12-28.md` (secciones 2 a 8, 10b y 10c). **Que algo esté ahí como hecho, en `SONG_PORTS.md` o subrayado en su Word no vale como prueba**: se vuelve a mirar desde cero contra el mod.

## 2. Reparto

Todas en esta carpeta y **todas con Opus**. Como mucho tres a la vez, más la principal.

| Sesión | Qué lleva | Archivos que son solo suyos |
|---|---|---|
| **Principal** | Mapa, créditos, dificultad de Broken Reality; repaso de las secciones 3 (secreto, misiones y mecánicas), 4, 5, 7, 8 y 10b de aquella noche y de los fondos de los danmakus; la release | `states/OverworldState`, `StaffRollState`, `substates/` (menos los game over), `backend/` (menos `platform/`), `objects/danmaku/`, `data/raymond/`, `overworlds/*.json`, `freeplay.json`, `CLAUDE.md`, `CHANGELOG`, `BACKLOG`, `DECISIONS` |
| **`dustin`** (nueva) | Broken Reality casi igual que en su mod, y por qué las de Friday Night Dustin' se sienten distintas al jugar (las once) | `DustinStage`, `CodenameStage`, `BrokenRealityStage` y los escenarios de esas canciones; `dustin.json`, `tools/ports/dustin.py` |
| **`revision-release`** | Los game over de todas las canciones de Sonic.exe y, después, las demás canciones comparadas aquella noche | `FateStage`, `GottaGoStage`, `YourselfStage`, `HellbentStage`, `SonicStage` y los demás escenarios que no son de Dustin'; `GameOverSubstate`, `GameOverCustom`; su Word |
| **`plataformas-fisicas`** | The Uprising, Cataclysm, World of Chaos, Hakurei II y el Black Switch: más largos, sin atajos y con todo por una razón | `source/**/platform/`, `PlatformState`, `data/platform/` (solo los cinco), `tools/platform_check/`, `tools/build_platform_*.py` |

`PlayState`, `Note`, `StrumNote`, `Conductor`, `ClientPrefs`, `Paths` y `Main` son de todos: cambios pequeños, releyendo el trozo justo antes. **Si un arreglo de Dustin' toca `PlayState` o las notas, solo puede afectar a las canciones que lo pidan**, nunca a las demás.

## 3. Reglas

1. Sin worktrees ni commits: commitea él. Las reglas de `CLAUDE.md` mandan; las de `PLAN_PARALELO.md` («Reglas para no pisarse»), también.
2. **Un solo juego o compilador a la vez entre todas**, por el candado: `aparte.sh` para compilar (nunca sobre `export/debug` ni la release) y `ocultas.sh` para abrir el juego sin ventana, siempre con `-mute` y `-raymond-pc Sam`. Antes, `bash .claude/tc.sh` sin errores. La release la compila solo la principal.
3. Menos de 1,5 GB libres: esperar. Él puede estar jugando: su juego no se cierra nunca.
4. **Verificar es mirar**: cada cosa se da por hecha con una captura o un vídeo de nuestro juego puesto al lado del mod en el mismo segundo, y mirando los dos. «Compila», «el código dice lo mismo» o «el bot la acaba» no valen. Lo que no se pueda comprobar, se dice.
5. No se ejecutan los programas de los mods. Se comparan con su código, sus datos y vídeos (YouTube en el navegador integrado, sin sonido y sin descargar nada).
6. Ni textos de personajes, ni dificultades, ni charts, ni estrellas, sin su sí. Sus siete niveles de plataformas no se tocan.
7. Al acabar: `.claude/paralelo/<nombre>_repaso.md` con lo que estaba mal, lo que se ha cambiado y cómo se ha visto, lo que queda distinto y por qué, las líneas del `CHANGELOG` y lo que tiene que probar o decidir él. Y su spec al día.

## 4. Encargos

### `dustin`

1. **Cómo se siente al jugar** (lo primero, porque vale para las once: Thermal Shock, Cornered, Perseverance, Broken Reality, Bonetravaganza, Kinemorto, Heatwave, Avulsion, The Uprising y You Are, y las que haya en `fp_dustin`). Tabla motor contra motor, con el número de cada uno sacado del código (el del mod, sus guiones globales y Codename Engine) y medido en el nuestro:
   ventana de acierto y de cada nota (Sick, Good...), con cuánto adelanto y retraso; pulsar sin nota; dobles y notas seguidas en la misma columna; **notas largas** (cuándo se pierden, si se pueden volver a coger, cuánta vida dan y quitan, dónde se cortan); velocidad de caída y a qué distancia se ven venir; tamaño, separación y altura de las flechas; downscroll;
   vida por acierto y por fallo; animación de la flecha y de BF al acertar y al fallar, y cuánto dura; volumen de la voz al fallar; retraso de audio y de imagen; cámara (suavizado, desplazamiento con la nota, zoom y golpes); cuenta atrás; pausa y vuelta.
   Las diferencias que se noten se corrigen **solo en esas canciones**. Lo que dependa de sus ajustes (velocidad, downscroll, retraso) se respeta y se explica.
2. **Broken Reality** (7:35), de principio a fin contra un vídeo del mod: una pareja de capturas cada pocos segundos y en cada evento. Sitio y tamaño de personajes, fondo, luces, efectos, letras, colores, momentos en negro, HUD y barra de ataque, entrada con vídeo, muerte y final; y también lo que se oye y el rendimiento.
3. Después, la misma pasada en las otras, empezando por las que él más ha jugado.

### `revision-release`

1. **Los game over de Sonic.exe**: Fate, Gotta Go, Yourself y Hellbent, y también los de Too Slow, You Can't Run, Triple Trouble, Endless, Chaos, Fatality, Prey y las demás del mismo mod o de sus versiones. De principio a fin: el corte, el dibujo en su sitio y a su tamaño, los tiempos, el sonido y la música, las frases, y qué pasa al reintentar y al salir.
   Se dieron por buenos la noche del 28/12 y él los ve mal: no fiarse de aquello. Morir en varios momentos de cada canción (en una parte normal, en una con la cámara lejos y en una con otro escenario), que es donde se descolocan.
2. Lo demás que comparó aquella noche (secciones 2, 3 y 10c): Flowering Night, Mario Sing, Found You, Winter Horrorland, Dad Battle, las voces de Happy Ending, Akage, Unbeatable, Crossed Out y su Nightmare, Choma y las de Pibby.
3. En su Word, quitar el subrayado de lo que se dio por corregido y no lo estaba, y volver a ponerlo cuando esté de verdad en la release.

### `plataformas-fisicas`

Los cinco niveles nuestros, **más largos**, con más dinámicas y sin atajos. La pelea contra MariSAD acaba de rehacerse y la está probando él: ni sus reglas, ni su cámara, ni su sala se tocan.

1. **Cada pieza, por algo.** Una lista por sala: qué pide, qué enseña, por qué está cada plataforma, pincho, moneda y muelle. Lo que no tenga respuesta se quita o se cambia.
2. **Que no se pueda saltar nada**, demostrado con los jugadores simulados y no a ojo: por cada sala, buscar si se pasa **sin su mecánica** (quitando esa pieza, por encima del techo, con salto en la pared, con la velocidad de antes, con el salto extra guardado, volviendo atrás). Si se pasa, está mal hecha. Un atajo solo puede quedarse si es a propósito, difícil y premia ir rápido.
3. **Fluidos**: quien ya lo conoce lo pasa sin pararse; nada de esperar parado; se ve venir lo que hay; dos salas seguidas no piden lo mismo; las piezas se mezclan y el nivel acaba juntándolo todo. Morir devuelve cerca.
4. Con las reglas de siempre (`docs/specs/platforming.md`): BF en el centro, piezas y dibujos que ya existen, físicas de Celeste en lo de Celeste, monedas solo de camino.
5. `check.py` entero, partidas grabadas y un vídeo de cada nivel.

### Principal: cómo va (28/12, 15:40)

- Hecho y visto en capturas: el cuadro amarillo del mapa, Broken Reality en 10, los créditos sin enseñar lo no visto y los textos de los finales (también la página de diálogos).
- Su parte de la noche, mirada otra vez en el juego: menús previos del Star Road y el secreto de Fate, dificultad por mundo (lista de W1 incluida), los catorce fondos de danmaku, el incendio visto desde Hellbent, la charla de un castillo, las ofrendas con objetos únicos, las notas de dúo y el grafo (257 nodos, 300 partidas).
- **Fallo encontrado**: las grietas del espejo de Yourself eran azul oscuro sobre azul oscuro y no se veían; aclaradas.

### `dibujo-marisad` (añadida el 28/12, 16:40; con Opus)

- Pedido suyo: ocho dibujos nuevos para las hojas (`.claude/laminas/dibujos_28-12/`) y **planear, con maquetas antes de programar**, un encuentro con Raymond y MariSAD en W14: pasillo, sala, cápsula que absorbe el Star Power y todos los dibujos seguidos al 90 % (`docs/PLAN_DIBUJO_MARISAD.md`).
- Suyo: `SketchPages.hx`, `tools/build_sketches.py`, `sketches.json`, `images/sketch/`, `art/raymond/sketch/`.
- **28/12, 18:50: maquetas aprobadas; se programa.** Para eso lleva también `OverworldState`, `RaymondFinale`, `data/raymond/drawing.json`, `contexto.py` y `eventos.bat`, solo en lo del evento. Hasta que esté entero, se abre solo con un argumento de prueba, para que la release no lleve nada a medias.

### Lo que decidió el 28/12 a las 18:50

- `dustin`: fuera el paso fijo en sus diez canciones, y solo en ellas.
- La release espera a los cinco niveles de plataformas.

### Lo que decidió el 28/12 por la noche

- Los cinco niveles, probados: «me encantaron». Las dos carreras (The Uprising y Hakurei II), con la misma filosofía. La release iba a esperarlas («Que espere»), pero el 29/12 pidió **sacarla ya** para poder jugar: las carreras y la animación de la pelea van en la siguiente.
- Pelea contra MariSAD: la capa con la pluma, solo al usar la pluma; en sus ataques de Touhou, otra animación. Maqueta antes.
- Teatro de W14: el público, siempre en movimiento. Entra en esta release.
- Los logros de los finales, al empezar los créditos (hecho). Paranoia, como está: su BF no tiene dibujo de esquivar.

## 5. Final

La principal junta todo, lo prueba, compila debug y release cuando él tenga el juego cerrado, y le manda un vídeo de las comparaciones con el mod.
