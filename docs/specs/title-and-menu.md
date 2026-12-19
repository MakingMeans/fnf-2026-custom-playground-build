# Intro, portada, menú principal y logros

> Estado: hecho, pendiente de la prueba del usuario · Última revisión: 14/12/2026

Las tres pantallas propias del juego, al estilo de Touhou: una noche de cerezos con la luna llena. Comparten el mismo fondo y se pasa de una a
otra sin fundido. La lista del menú va a la izquierda y, a la derecha, sobre la luna, una «visión» (vista previa) de lo que hay en cada opción.

## Archivos

| Archivo | Papel |
|---|---|
| `source/states/TitleState.hx` | Intro y portada |
| `source/states/MainMenuState.hx` | Menú principal (`OPTIONS`: id, nombre, descripción y visiones de cada opción) |
| `source/states/AchievementsMenuState.hx` | Logros: lista numerada y carta del elegido; `ResetAchievementSubstate` borra uno |
| `source/objects/NightScene.hx` | El fondo de las tres: cielo, luna, montes, círculo mágico, rama, pétalos y velo |
| `source/objects/Visions.hx`, `source/shaders/VisionShader.hx` | Las visiones del menú y su ondulación |
| `source/objects/NightText.hx` | Texto en Palatino (P052) con resplandor suave, que `FlxText` no sabe hacer |
| `tools/build_menu_art.py`, `tools/menu_art/art.html` | Dibuja las capas y prepara las visiones |
| `assets/shared/images/nightmenu/` | Capas, los cuatro kanjis, la carta de los logros y `visions/` |
| `assets/fonts/P052-*.ttf` | Las letras |
| `assets/shared/sounds/touhou/menu_*.ogg` | Sonidos de mover, aceptar y volver: los del menú de Touhou 11 (18/12/2026, `tools/ports/touhou_menu_sfx.py`) |

## Datos

- `FlxG.save.data.introSeen`: la intro ya se vio entera una vez. Se guarda al llegar a «Press Enter».

## Comportamiento

### Intro

- Dura 24,5 s y va contada en **golpes** de `freakyMenu`: 154 por minuto desde el milisegundo 0 (`NightScene.BEAT`, `beatAt`). El golpe 1 cae en
  1,169 s; cada frase de la música son 12 golpes (4,675 s), con cambio de acorde en el 1, el 4, el 7 y el 10.

| Segundo | Golpe | Qué pasa |
|---|---|---|
| 1,17 | 1 | «Friday Night Funkin' / by the Funkin' Crew»; se encienden las estrellas |
| 5,84 | 13 | «Music from the Touhou Project / by ZUN»; con «ZUN», una estrella fugaz |
| 10,52 | 25 | «They say that on Friday nights / the moon comes down to listen»; al final asoma la luna |
| 15,20 | 37 | «And whoever holds the microphone / must sing until it goes down»; llegan los montes |
| 19,87 | 49, 50, 51 y 52 | Entra la melodía: caen los cuatro kanjis, **uno por golpe**, y llega la rama |
| 22,21 | 55, 58 y 61 | El título, la fecha y «Press Enter» |

- **La cámara cae sin parar desde el principio**, cada vez más rápido (`plunge`), y frena en el último 12 % para tocar suelo cuando entra la melodía.
  Baja tres pantallas (`NightScene.SKY`, 2160 px); los pétalos suben al caer, y la luna se mueve menos que los montes para asomar antes.
- Cada letrero (`CARDS`) dura una frase. Sus líneas aparecen enteras con un fundido: la primera en el golpe 1 y la segunda en el 4.
- Los kanjis empiezan a caer 0,6 golpes antes y tocan justo en el suyo. Solo destellan el primero y el último.
- Manda la música. Su posición avanza a saltos de 20 ms, así que el reloj es el del sistema, anclado a ella (`anchor`): medido, cada cosa sale de 10 a
  25 ms después de su golpe. Cuenta también el retraso de audio de las opciones (`noteOffset`).
- **La primera vez no se puede saltar.** Una vez vista entera, ENTER la salta (aviso «Enter to skip» abajo a la derecha).
- Todo sale de `show(golpe)`: saltarla es ponerlo en `END`. No hay animaciones sueltas que se puedan quedar a medias.
- Solo sale al abrir el juego (`initialized`) o al recargar los mods. Volviendo del menú, la portada está ya montada.
- `金曜夜奏` quiere decir «concierto del viernes por la noche».

### Menú principal

- Opciones: Story Mode, Freeplay, Codes, Extras, Achievements, Mods, Credits y Options. Arriba y abajo, la rueda o el ratón las cambian.
- Las opciones con varias visiones se turnan solas cada 4,2 s; izquierda y derecha las pasan a mano.
- Al elegir, la visión se acerca hasta envolver la pantalla y se entra con el fundido de siempre. Los logros entran sin fundido.

### Logros

- Salen los no ocultos y los ocultos ya conseguidos, por orden. Los que faltan, como `???`, con su descripción.
- Caben 9 filas; con más, la lista se desplaza. Los que tienen contador llevan barra en la carta.
- RESET pregunta y borra el elegido.

### Fondo

- Los pétalos, el giro del círculo y el encuadre son estáticos: la pantalla siguiente los pinta donde los dejó la anterior. `menu` y `aside`
  dicen hacia dónde va el encuadre (en los logros, la luna se aparta para quedar detrás de la carta).
- El círculo y la franja de la opción elegida laten con la música, una vez por compás (3 golpes: `NightScene.pulse`). `NightScene.gust` es una racha de viento.
- Con «Flashing Lights» apagado, los destellos quedan al 25 %. Con «Low Quality», menos pétalos. Sin «Shaders», las visiones no ondulan.

## Invariantes (no romper)

- **Ni BF, ni GF, ni altavoces, ni notas** en la portada (decisión del usuario). Las visiones son capturas del juego y ahí sí puede salir BF en el mapa.
- La primera vez, la intro no se salta (decisión del usuario).
- Nada de la intro se coloca a ojo: todo en un golpe de la música, y los textos, en inglés.
- Los letreros no salen palabra por palabra (se probó y no le gustó).
- Entre estas pantallas no se llama a `Paths.clearStoredMemory()`: habría que volver a cargar el fondo y se notaría el corte. `TitleState` solo
  limpia al abrir el juego.
- La pantalla de opciones se queda como está (`menus-and-flow.md`).

## Cómo añadir o cambiar una visión

1. Captura de 1280x720 en `.claude/maquetas-menus/visiones/<nombre>.png` (local).
2. Su trozo en `VISIONS` de `tools/build_menu_art.py`, y `python tools/build_menu_art.py --visions <nombre>`.
3. El nombre, en la opción que toque de `OPTIONS` (`MainMenuState`). Una imagen nueva se copia también a las builds.

## Cómo se prueba

- `-title [-intro-at <s>] [-intro-seen]`, `-mainmenu` y `-achievements`, siempre con `-mute`; se recorren con `-press` (`guides/testing.md`).

## Historial

| Fecha | Cambio |
|---|---|
| 14/12/2026 | Primera versión, elegida entre cuatro maquetas (`.claude/maquetas-menus/`, local) |
| 14/12/2026 | La intro, sincronizada de verdad con la música (el compás estaba mal medido: 72 ms y cruzado con las frases) y con textos nuevos: cuatro letreros en vez de seis |
| 14/12/2026 | Los letreros vuelven a salir por líneas, los kanjis van uno por golpe y la cámara empieza tres pantallas más arriba y cae acelerando. Borradas las imágenes del menú de Psych |
