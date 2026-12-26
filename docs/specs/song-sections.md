# Secciones especiales de una canción: almas, hojas de dibujo y 6 teclas

> Estado: hecho, pendiente de la prueba del usuario · Última revisión: 24/12/2026
> De dónde sale: `PLAN_CORRECCIONES_24-12.md`, secciones 6, 7 y 8

Tres cosas que cambian por un rato cómo se juega una canción. Las tres se colocan en huecos sin notas del jugador (las 6 teclas empiezan en uno y siguen hasta el final).

## Archivos

| Archivo | Papel |
|---|---|
| `source/states/stages/objects/SoulPhase.hx` | La caja y el alma: modos, patrones, bot. Lo de cada canción, en `forSong` |
| `source/states/stages/objects/SoulAttack.hx` | Un ataque: dibujo, velocidad, zona que hace daño y regla de color |
| `source/states/stages/objects/SketchPages.hx` | La hoja que se calca |
| `source/states/stages/objects/SixKeys.hx` | El paso a 6 teclas |
| `source/states/stages/extras/` | `SoulExtra`, `SketchExtra` y `SixKeysExtra`, que los crean (`SongExtras.make`) |
| `assets/shared/data/song_extras.json` | Los segundos de cada alma y de cada hoja (`soul`, `sketch`), de `tools/song_extras.py` |
| `assets/shared/data/sketches.json` | Los trazos de los dibujos, de `tools/build_sketches.py` |
| `assets/shared/data/six_keys.json` | Cuándo cambia cada canción y qué notas pasan a los carriles nuevos, de `tools/six_keys.py` |
| `tools/build_soul_art.py` | Dibujos y sonidos de las almas |

## Almas

| Modo | Cómo se juega | Canciones |
|---|---|---|
| Roja | Libre. Los ataques **celestes** no dan si no te mueves; los **naranjas**, si no te paras | Cat Patella, Thermal Shock, Cataclysm, Perseverance, Mondaylovania |
| Azul | Con gravedad: se salta, más alto si se mantiene. El suelo puede cambiar de pared, y el corazón se gira de golpe con él (la punta al suelo). Mientras vuela hacia la pared no se maneja, y ahí no le dan | The Uprising, Cataclysm, Kinemorto |
| Verde | Quieta, con un escudo hacia cuatro lados. Las lanzas amarillas cambian de lado al final | Cornered, Cataclysm |
| Amarilla | Boca abajo; dispara con ESPACIO | Blackened (mentiras), Birdbrain (pájaros) |
| Morada | Por tres hilos | World of Chaos |

- **Teclas propias** (él, 25/12/2026): Options > Controls, **SOUL** (`soul_up/left/down/right`, flechas o WASD, y `soul_shoot`, ESPACIO o Z). Valen también para el alma de Heatwave y Crossed Out Nightmare y para Isaac en SteamUnlocked. Encima de la caja se explica cada modo la primera vez que sale, con las teclas que haya puestas.
- Un golpe quita **un 25 % de la barra** (30 % en Thermal Shock, Blackened y Cataclysm; 20 % en Cat Patella), cuenta en `attackHits` y deja 0,7 s sin daño. Era la mitad hasta el 25/12/2026: él pidió que castigara más. **Ninguna carta ayuda**, tampoco en Cat Patella.
- Heatwave lleva la suya, la del mod, con golpes más fuertes desde el 25/12/2026: 15 % (antes 5 %) y los Gaster Blasters, 25 % (antes 15 %); ahí las cartas sí valen. En Crossed Out Nightmare un golpe ya quitaba el 50 % y en SteamUnlocked el 25 %: siguen igual.

## Hojas de dibujo

- Cae una hoja con un dibujo en línea de puntos. Se calca con el ratón (o con la tableta), el botón derecho empieza de nuevo y ESPACIO la entrega (con mando, el botón de aceptar; el aviso dice el que toque). Una hoja sin ningún trazo no se puede entregar; si se acaba el tiempo, cuenta como 0.
- La nota sale en porcentaje con un comentario. Menos del 60 % quita algo de vida, sin matar; más del 85 % cura. No cambia ninguna misión. El trazo cuenta si pasa a menos de 9 px de la línea, y a más de 13,5 px es tinta fuera (`COVER`, `STRAY`, `PASS`; más exigente desde el 25/12, lo pidió él). El papel es blanco.
- Weathergirl (dos hojas), Teto the 31st, Bake no Hana, Ievan Polkka BF Mix (dos) y Terminated. En Ievan, los puerros que caían en esos segundos se quitaron.

## 6 teclas

- Scarlet, Paracetamol, Casanova, Pop-a-Corn y Miku, además de Rempalago, que ya las traía. **Solo en canciones fáciles o relativamente fáciles** (regla del usuario, 24/12/2026: al
  jugarla se quitaron de Rabbit Hole, Night of Nights, OEEA y Lunadial). El modelo es Rempalago: unas 3 notas por segundo y un descanso antes del cambio. Los controles son los de Rempalago (S D F J K L; Opciones > Controles, 6 KEYS).
- **El chart no se toca.** Son las mismas notas en el mismo momento; `six_keys.json` solo dice cuáles pasan a los dos carriles del centro, y nunca más de una de cada cuatro.
- Cuatro segundos antes sale la cuenta atrás con la tecla de cada flecha. Las cuatro de siempre se abren y aparecen las dos nuevas.
- Las dos del centro son las de Rempalago: el carril 4, una flecha **a la derecha** amarilla, y el 5, una **a la izquierda** azul violeta (`← ↓ → ← ↑ →`). En las pieles que no admiten colores se gira el tono de la roja y de la morada (`ColorSwap`).
- Con la carta morada las seis están puestas desde el principio y nada se mueve.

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

## Historial

| Fecha | Cambio |
|---|---|
| 25/12/2026 | Con mando: la hoja se entrega con aceptar y las 6 teclas enseñan sus botones. Con Curse of the Wicked, las letras van en espejo con las flechas. Al volver a mitad de un alma (jeringa o punto de control) se empieza desde ese segundo. En Perseverance, un roce no quita la estrella |
| 25/12/2026 | Las dos flechas del centro ya no van en diagonal: son las de Rempalago |
| 24/12/2026 | Las 6 teclas pasan a canciones más fáciles: entran Paracetamol, Casanova, Pop-a-Corn y Miku |
| 25/12/2026 | Hoja blanca y calco más exigente (también en No Party); las flechas centrales de las 6 teclas, → amarilla y ← azul, como en Rempalago |
| 24/12/2026 | Cinco modos de alma en once canciones, hojas de dibujo en cinco y 6 teclas en otras cinco |
| 25/12/2026 | El alma tiene sus teclas (SOUL, en Controles) y sus golpes quitan el doble |
| 26/12/2026 | Lanzada contra una pared, el alma azul no recibe golpes hasta que llega: el jugador no la maneja y podía cruzar un hueso |
