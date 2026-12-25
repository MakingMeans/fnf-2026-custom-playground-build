# Créditos

> Estado: hecho, pendiente de la prueba del usuario · Última revisión: 25/12/2026

Dos estilos de créditos y el menú para elegirlos. Los **largos** son los de *Vs Sonic.exe Unofficial* con nuestro texto y nuestras capturas; los
**cortos** son los de Raymond, los primeros que hubo. Los de Psych Engine ya no están: sus autores salen en los largos.

## Archivos

| Archivo | Papel |
|---|---|
| `source/states/StaffRollState.hx` | Los largos |
| `source/states/RaymondCreditsState.hx` | Los cortos; las líneas, en `assets/shared/data/raymond/credits.json` (`tools/build_raymond_credits.py`) |
| `source/states/CreditsMenuState.hx` | CREDITS del menú principal: elegir estilo. Otro más es una línea en `options` |
| `assets/shared/data/staff_roll.json` | Los textos de los largos: principio, grupos de fuera del mapa y de Raymond, y sus cartas. **Se escribe a mano** |
| `assets/shared/data/staff_roll_beats.json` | Capturas de cada mundo y golpes de graves de la canción (`tools/build_staff_roll.py`) |
| `assets/shared/images/staffroll/`, `music/staff-roll.ogg`, `fonts/staff-roll.ttf` | Resplandor, capturas, música y letra (las dos últimas, del mod) |

## Comportamiento

### Los largos

- Salen al acabar **cualquiera de los cuatro finales** (el bueno, después de Daisuki) y desde CREDITS, con los del último final visto.
- Duran su canción entera, 3:20, y van a su reloj: a 0:02 empieza a subir el rodillo; a 2:33 la música se calma y se posa la **carta de Raymond**; a 3:10
  se apaga y sale «The End.» con «Thanks for playing!». En los finales malos, debajo, «See you soon.» en su rojo.
- El rodillo: nuestro logo, «STAFF ROLL», quién lo hace, sobre qué está hecho y los mundos **en orden de viaje** (1 a 13, W1X, W2X, Lost World, W3X y, el
  último, W14), cada uno con sus canciones y su mod. Después, «Off the map» y «Raymond's songs». Mundos y canciones salen de los mapas y de
  `freeplay.json`: si cambian, cambian solos.
- **Lo que no se ha desbloqueado sale con «???»** en el nombre y en el mod: lo mismo que está cerrado en Freeplay. Su captura sale igual. Las de You Are y
  Daisuki, solo en el final bueno.
- El rojo de abajo late con los graves (con «Flashing Lights» apagado, no). En el final bueno se va apagando mientras se lee la carta, y Raymond no se cuela
  entre los nombres.
- ENTER o ESC salen, pero la primera pulsación a mitad solo enseña «PRESS ENTER TO LEAVE»: la que cierra un cuadro de antes no se come los créditos.
  Abajo o derecha, mantenido, va a x3; arriba o izquierda, a x0,4. Desde entonces el rodillo ya no va con la música.
- `{WORLDS}` es el número de mundos a los que se ha llegado, en letras, y `{DIED}`, las veces que se ha perdido contra ella. Los demás huecos, los de sus
  diálogos (`Raymond.fill`).

### El menú

- **CREDITS no sale en el menú principal, ni deja hueco, hasta ver un final** (`CreditsMenuState.unlocked`).
- «Staff Roll» y «Raymond's Credits», con el aspecto del menú principal. Al acabar cualquiera se vuelve aquí.

## Pruebas

`-credits <1 a 4|short|menu> [-credits-at <segundo>]`: los de ese final (4, el bueno), los cortos o el menú. Ver `docs/guides/testing.md`.

## Historial

- 24/12/2026: los cortos, con los finales de Raymond.
- 25/12/2026: los largos, el menú para elegir, CREDITS escondido y fuera los de Psych.
