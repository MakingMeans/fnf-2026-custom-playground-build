# El super plan

> Estado: **en marcha**. Él dio la salida el 24/12/2026 por la noche, con todas las maquetas aprobadas. El avance, bloque a bloque, en la sección 15.
> Cada punto lleva lo que pidió y cómo está hoy. Sus respuestas a lo que faltaba ya están metidas en cada
> sección. Lo que aún tiene que elegir él, en la sección 13. Lo marcado como **mío** es una propuesta, no una decisión suya.

## 1. Arreglos sueltos

- **Heatwave con la maldición del sordo (Curse of the Deaf)**: al morir empieza a sonar fuerte el sonido del alma. Causa probable (leído, sin reproducir): `snd_mtt_prebomb`, el aviso de las bombas de la batalla, suena **en bucle** a 0,9 y
  `HeatwaveStage` solo lo para en pausa, al explotar o al salir; al pasar al game over sigue. Pasaría también sin la maldición, pero sin voces se nota más. Reproducirlo con y sin ella y buscar otros sonidos en bucle sin parar en las demás canciones.
- **Alma amarilla: que dispare con ESPACIO, no con la Z.** Solo pasa en la batalla de **Heatwave**, que es la de su mod (`HeatwaveStage`, `FlxG.keys.justPressed.Z`). Las demás almas amarillas (Blackened, Birdbrain) ya usan la tecla de esquivar, que es ESPACIO: usar la misma.

- **Shotgun Shell, el disparo va al revés**: vuela hacia BF con la llamarada por delante y los perdigones detrás (visto en una captura, 24/12). Se arregla con el dibujo de GPT, que ya ha llegado mirando a la derecha (sección 9).

- **Los mundos con filtro (W1X, W2X y W3X)** (él, 24/12):
  - **BF se queda pegado en W2X: encontrado y reproducido (24/12), sin arreglar.** La niebla dibuja a BF dos veces: el de verdad, debajo, y una copia encima (`MapFilters.drawGhost`). La copia se queda **siempre en el primer fotograma de la hoja** (de pie, mirando abajo), así que al andar hacia otro lado o al nadar
    se ve un BF quieto que se desliza. Causa: `drawGhost` copia primero el fotograma y después `clipRect`, y en flixel 5.6.1 `set_clipRect` vuelve a poner el fotograma de la animación propia, que en la copia es el 0. **Arreglo: copiar `clipRect` antes que `frame`.** Captura: `.claude/super-plan/bf_pegado_w2x.png`.
    Él lo ve al volver de una canción y al entrar o salir del mundo: la copia está en toda W2X y dura 1,1 s al salir de ella. En W1X y W3X no hay copia y no ha salido nada; al arreglarlo, probar en los tres mundos volver de una canción y de un castillo, tubería, estrella, nadar y cruzar andando.
  - **El filtro, según lo que se mira y no según dónde está BF.** Hoy, al explorar desde W2X, la niebla tapa también los mundos vecinos, y desde W1 se ve W1X sin su atardecer. Lo que pide: al explorar hacia un mundo sin filtro, el filtro baja con suavidad hasta desaparecer; y al revés, al llegar con la vista a
    un mundo con filtro, sube con suavidad hasta verse como es. Cómo (**mío**): `MapFilters.target` sale del mundo que está en el centro de la ventana (`OverworldRegions`), con la misma transición de 1,1 s que ya hay al cruzar andando; al salir de explorar vuelve al del mundo de BF. De W1X a W2X, uno baja
    mientras sube el otro.

### 1.1. Unbeatable, comparada con la de Mario's Madness

Pidió (24/12): tiene fallos visuales y quizá de juego; compararla con la original. Comparada con el [código público del mod](https://github.com/Dewott2501/Mario-Madness) y con un [vídeo de la original](https://www.youtube.com/watch?v=kmUw-WLBjDc) (va 2,1 s por delante de la canción y está en
downscroll). Lámina, original y nuestra lado a lado: `.claude/super-plan/unbeatable_comparacion.png` (se rehace con `ub_comparar.py`).

**Está igual**: las 4.919 notas, los 1.169 eventos, los cambios de BPM y de turno, los cinco personajes, la cámara, los fondos y los textos. Que BF y GF salgan enormes y cortados es así en la original. El marcador verde es solo del botplay; jugando es rojo, como en el mod.

**1. Las flechas no se mueven (juego, lo más gordo).** El movimiento de flechas del mod (`modchart/Modcharts.hx`, líneas 442-523) no se portó. Cuándo pasa cada cosa:

| Canción | Paso | Qué hacen en la original |
|---|---|---|
| 2:21-2:24 | 1344-1376 | Las del rival se apagan y las tuyas van al centro, todo el tramo sin fallos. Vuelven a su sitio a 2:53 (1696) |
| 4:59 | 2896 | Las tuyas al centro y las del rival fuera, hasta 5:26 (3152) |
| 6:52 | 3968-3992 | Lo mismo, hasta 8:10 (4736) |
| 8:17 | 4815 | Nivel 4: las tuyas al centro, las del rival fuera |
| 9:28 | 5582-5586 | Se recolocan las dos filas en el centro; las del rival siguen sin verse |
| 9:40-9:52 | 5712-5840 | Las tuyas ondulan (`tipsy` a 1) y aparecen las del rival como fantasmas a los lados: mitad de opacidad, abiertas 230 px |
| 9:52-10:15 | 5840-6096 | Mezcla final: ondulan menos (0,25), botan con el ritmo (`beat` 0,5) y dan un tironcito cada cuatro pasos |
| 10:03 | 5964-5968 | Se cambian los papeles: **las tuyas a los lados** y las del rival, transparentes, en el centro |
| 10:15 | 6096-6104 | Las tuyas desaparecen; las del rival, solas y enteras en el centro, hasta 10:27 (6224) |
| 10:28-10:32 | 6228-6280 | Las tuyas, grandes y a media pantalla; para las últimas notas quedan solo **izquierda y arriba** |

- Hacer: portarlo con esa tabla. A `ArrowMods` le falta: opacidad por fila y por flecha, centrar una fila, abrirla hacia los lados, mover una flecha suelta, tamaño y altura a media pantalla.
- **Quitar el movimiento mío** de `W14Extras` (`drunk` y `tipsy` de 8:24 a 10:24): el original ya mueve las flechas ahí y es mejor. Se quedan las interferencias, las notas de pato y Bowser quitando vida.
- **Mío:** con la carta o el bloque morado no se mueven, como en las demás, pero las filas que el mod esconde siguen escondidas. Las notas del rival no se ven cuando su fila está apagada.
- De Mario's Madness, es la única del mapa a la que le falta: Bad Day, No Party y Mario Sing and Game Rythm 9 ya lo llevan.

**2. Desde 8:18 los tres rivales salen a la vez (visual, lo más gordo).** Mr. SYS, el perro y Bowser se dibujan uno encima de otro y **tapan a BF en sus turnos**. En la original solo sale el que canta. Repetido en orden normal, sin saltos: no es de la prueba.

- Causa casi segura (leída en el código y cuadra con el momento): `level4`, caso 1, pone el grupo del rival a opacidad 0 y lo sube a 1; al salir de 0, flixel le da esa opacidad a **todos** los del grupo, y Psych 1.0 guarda a los que no se usan casi transparentes, no apagados.
- Hacer: apagar a los que no cantan con `visible = false`, o subir solo al rival activo. El único otro sitio que apaga un grupo así es Atrocity, y solo lo baja: mirarlo de paso.

**3. El final se queda vacío (visual).** A 10:30 la nuestra quita a BF y a GF y deja la pantalla negra. En el vídeo **siguen cantando sobre negro**, con las dos flechas grandes, hasta que acaba, y la barra de vida con sus iconos tampoco se va. El código público dice lo que hacemos nosotros; manda el vídeo, que es la
versión publicada.

**4. Las cabezas de los lados, demasiado juntas (visual).** En los tramos rápidos las de Mr. SYS salen apiladas y tapan el rayo; en la original van separadas media pantalla. Nuestra versión de `FlxBackdrop` separa por el dibujo recortado y no por el fotograma entero. Darle la diferencia como separación. Mirar si les
pasa a **Godspeed** y **Prey**, que también repiten un dibujo animado.

**5. Los letreros de «Sick!!» y los números son los de FNF (visual).** El mod tiene los suyos, de píxel. Ya los tenemos en `mario_madnessUI`; falta ponerlo en el `stageUI` de `nesbeat.json`. **Abandoned** (`wetworld.json`) tiene el mismo descuido.

**6. Menores.** Al darte el pato no sale el cuadro blanco sobre el icono de BF, solo el parpadeo negro. En downscroll la barra de fuego se va cruzando toda la pantalla hacia abajo (también en el mod): que salga por arriba.

Al acabar: repetir la lámina, bot entero sin fallos y una prueba con cada carta que toca las flechas. Poner al día `docs/SONG_PORTS.md` (la nota de Unbeatable no dice que faltaba el movimiento) y `docs/specs/songs.md`.

## 2. Danmaku

### 2.1. Las spell cards, como las de ZUN

Pidió: revisar la forma y el estilo de las spell cards mirando bien cómo lo hace ZUN, con el **texto de fondo** que sale al activarse, y no solo en las del jugador: también en las de los **enemigos y jefes**.

- Hoy (`docs/specs/danmaku.md`, «Aspecto de Touhou 11»; `declareSpell`, `updateSpellHud`, `DmCutIn`): la jefa declara con retrato, nombre sobre su raya roja y franjas «Spell Card Attack!!»; la bomba de la jugable solo enseña su dibujo, sin nombre
  ni texto de fondo.
- **Mirado a fondo (él pidió otra vuelta el 24/12)**, en los scripts del propio Touhou 11 (`.claude/super-plan/th11/`; 60 fotogramas por segundo, campo de 384x448). Maquetas en movimiento: `01_carta_jefa.gif` y `02_bomba_jugable.gif`.

| Pieza | Touhou 11 | Hoy | Qué se hace |
|---|---|---|---|
| Retrato | Cuerpo entero, del 90 al 110 % del alto del campo | 55 a 69 % | 95 % (670 de 704 px) |
| Su recorrido | Entra de arriba a la derecha y en negro; a 0,5 s está en el centro, a color; hasta los 2 s casi quieto; a 2,5 s se va por la izquierda y en negro | Más corto | El mismo, con sus tiempos |
| «Spell Card Attack!!» | Rótulos blancos pequeños e inclinados que tapan el campo y van **hacia abajo a la izquierda**, a unos 135 px por segundo en nuestro tamaño | Van al revés | Mismo sentido y velocidad |
| Círculo mágico | Crece en 1 s y luego late cada segundo, del 53 al 67 % del ancho, con un anillo grande de runas gris detrás | 38 % fijo y sin anillo | Con el anillo y el latido |
| Nombre | Aparece abajo a la derecha a cuatro veces su tamaño, encoge en 0,5 s y sube del segundo 1 al 2 | Igual | Se queda |
| Ataque | Empieza unos 2,4 s después de declarar, y el reloj espera | Empieza ya | Esperar |

- **La bomba de la jugable, en Touhou 11, no tiene retrato ni nombre**: solo dos anillos. Los tienen Touhou 7 y 8. Propuesta (**mía**): el mismo lenguaje que la jefa pero en espejo, retrato al 95 % y algo transparente (72 %; Marisa 85 %, por delante del rayo),
  nombre abajo a la izquierda y el texto de fondo hacia el otro lado. `Spirit Sign "Fantasy Seal"` y `Love Sign "Master Spark"`.

### 2.2. Los sonidos de Touhou 6 a 11

Están en `Downloads\sonidos-touhou-06-a-11` (solo lectura): una carpeta por juego, música y efectos en ogg, los efectos también en wav, algunos midi y `bucles.json` con el punto de bucle de cada tema. Sirven para las spell cards y para la música de Raymond (sección 5).

### 2.3. Las estrellas de vida

- **Los jefes, en su última spell card, tienen que salir con 0 estrellas** (la 0 cuenta). Hoy sale 1: `DanmakuState`, `bossStars[i].visible = i < last - current + 1`.
- Lo mismo para el jugador en la primera batalla contra Raymond: una sola vida, es decir, 0 estrellas en el panel.

### 2.4. La primera batalla contra Raymond (`raymond1`, tras Broken Reality)

Pidió:

- **Una sola vida** (0 estrellas).
- Ataques **superinjustos, imposibles de esquivar**.
- Con el star power suficiente, un **campo de fuerza amarillo** rodea a la jugable y la protege de todo el spam. Cuando se acaba esa spell card, **vuelve la música del nivel** y **se puede volver a disparar**.

Así queda (respuestas suyas, 24/12):

1. Raymond empieza a spamear como loca y **en ese mismo instante** sale el campo de fuerza.
2. El campo aguanta lo que dure esa spell card.
3. Al acabarse, vuelven la **música** y el **disparo**, pero **no las bombas**, y ya **se le puede hacer daño**.

Hoy: 3 vidas, cinco cartas de tiempo que se pueden esquivar, sin disparo ni música en toda la batalla; con menos de 200 de star power se hace imposible a los 28 s (`doomed`, `doomAt`). Cambia el diseño entero de `raymond1`:
lo imposible pasa a ser para todos y lo que salva es el campo de fuerza.

### 2.5. Con quién se juega contra Raymond

- Se elige solo **el personaje que más usa el jugador** en los danmakus. Hoy es el último elegido (`danmakuPlayer`) y no se cuenta cuántas veces se usa cada una: hay que empezar a contarlo.
- **En el menú de pausa se puede cambiar.** Hoy, en las batallas de la historia no existe CHANGE CHARACTER.

### 2.6. Reimu, bloqueada al empezar

En W1 Reimu está **bloqueada** hasta vencer el primer castillo: el primer danmaku se juega con Marisa. Después Raymond dice que, para ser algo justa, deja usar también a Reimu por si la necesita. Hoy están las dos desde el principio.

También bloqueada en **EXTRAS** y en las **partidas ya empezadas** (él, 24/12). Falta el caso de quien no llega a tener la charla de Raymond: lo mío, que la desbloquee vencer el primer castillo, con charla o sin ella.

## 3. Raymond: diálogos

### 3.1. Reimu y Marisa no son el jugador

Son **IAs menos potentes** que cumplen el papel de personajes de un port de Touhou: creen que están resolviendo un incidente o algo así. Vale para **los diálogos de todos los castillos**, los de Reimu, los de Marisa y los de todas las rivales.

- En las batallas contra Raymond solo hacen comentarios de confusión y preguntan por qué hay una Reimu negra. **Raymond las ignora y le habla directamente al jugador.**
- Hoy, en `raymond1.json` y `raymond2.json` la jugable contesta como si fuera el jugador («Get out of my computer.», «Every letter.»): se reescriben enteros. Los de los castillos 1 a 14 hay que revisarlos uno a uno con esta idea.

### 3.2. No da pistas

Raymond **no le dice al jugador que se puede quitar las maldiciones ni cómo llegar a los finales buenos**. Como mucho, algo que se le escapa de vez en cuando, y nada más.

Frases de hoy que lo incumplen (`script.json` y `raymond1.json`):

| Escena | Frase |
|---|---|
| `curse_help` | If you can't take it, go pray at the shop. He charges. Obviously. |
| `cursed_many` | You could pray, you know. Or do you like it? |
| `curse_full` | What is WRONG with you? Go PRAY! |
| `seventh_card` | Want it back? Go and pray at the shop. On your knees. |
| `curse_bye` | Enjoy it! It won't wear off on its own. |
| `raymond1`, aviso y `doomLines` | Not enough stars, sweetie. / Go collect more stars. I'll wait. |
| `castle_world3`, `castle_world11`, `note_world11`, `survive`, `visits` | Las que hablan de su star power: decidir cuál se queda como «se le escapa» |
| `ending1_card`, `ending2_card` | Los carteles de los finales dicen los números (200, 350 y cuatro key items). **Se quedan como están** (él, 24/12) |

Consecuencia: los rezos (PRAY) tienen que descubrirse por **las tiendas**, no por ella (sección 4).

### 3.3. Las charlas van por cantidad, no por castillo

- Los castillos se pueden hacer en desorden, así que la charla se decide por **cuántos castillos finales se llevan** (la 1.ª, la 2.ª...), no por cuál se acaba de vencer. Hoy es `castle_world<n>`; las maldiciones y el séptimo encuentro ya van por
  cantidad (`RaymondCastles.number()`). **Los txt que deja (`note_world<n>`) también van por cantidad** (él, 24/12).
- **Ningún diálogo puede repetirse**: pueden parecerse, porque en algún punto siempre cae una maldición, pero cada charla tiene que sentirse como una conversación con una IA como ella. Hoy las frases de la maldición salen al azar de una lista corta.

### 3.4. Gaster, visto por ella

Si menciona a Gaster, es **otra IA que vive aquí**, y **se odian mutuamente**. Hoy no lo nombra en ninguna frase, solo como «el hombre de la tienda» (`talk_killer`).

### 3.5. La caída del puente de W12

Pidió (24/12, noche): una escena especial al acabar **Godspeed** y andar **por el camino normal** hacia el siguiente mundo. Un terremoto a mitad de camino, BF se cae del puente al vacío y llega una **conversación seria con Raymond**: le amenaza, le cuenta un poco cómo va y explica
lo que BF es de verdad, **un recipiente (vessel)**. Le deja claro que **ya está en su territorio**. Al terminar se ríe, la pantalla se queda en negro, el jugador aparece en el **menú principal** y, en el mapa, BF está en el **primer nodo del mundo de la luna** (`w12-1`, Override).
**Pasa una única vez**: la primera que se camina de nodo a nodo por ahí. Maqueta 20: viñetas (`caida.py`) y la escena entera en vídeo, 2:11 con sonido (`caida_video.py`).

El sitio ya sirve: `w12-5` está en mitad de un puente sobre las estrellas, y el camino normal (`w12-5` → `estrella-w2x`) es su mitad derecha. El camino secreto baja por la enredadera y **no** la dispara.

| Paso | Qué se ve y se oye |
|---|---|
| 1 | BF echa a andar hacia la derecha. En el tercer tablón el mapa tiembla (1, 2 y 3 píxeles, como en W2X) con `overworld/quake`; se corta la música y BF se para |
| 2 | Los tablones de la mitad derecha caen de uno en uno, del borde hacia él. Mira abajo y cae girando (su animación `warp`), cada vez más pequeño. Negro |
| 3 | Solo el viento; la música (5.1) entra cuando aparece ella. Las estrellas de W12 suben despacio: **sigue cayendo durante toda la charla** |
| 4 | Raymond habla sin dibujo, luego como sombra (`shadow`, `shadow_eyes`) y al final entera, sin su fondo de siempre |
| 5 | La conversación, con ENTER. Sin preguntas ni opciones: habla ella |
| 6 | Su dibujo se apaga y **entonces** se ríe, sobre negro (unos 4 s) |
| 7 | Menú principal, normal, como si no hubiera pasado nada |
| 8 | Al entrar en el modo historia, BF está en `w12-1`. El puente está entero y se puede cruzar |

**Lo que dice** (de ejemplo, en el orden que pidió; los textos se ajustan después):

1. **Dónde está**: «Don't bother pressing anything. You're still falling.» / «There's no bottom. I never made one.» / «Do you know where you are?»
2. **Su territorio**: «There are no shops out here. Didn't you notice?» / «The others have their little corners, back there. This part is MINE.» / «The sky, the road, the thing you were standing on. I say stay, and it stays.» / «I said fall.»
3. **Cómo va**: «Let me tell you how you're doing, {PLAYER}. Nobody else will.» / «{CASTLES} castles. {STARS} stars. And you died {TRIES} times in my songs. I count everything you do.» / «It's more than I thought you'd manage. I don't like being wrong.»
4. **El recipiente**: «You keep looking at HIM. The boy with the microphone. You think I'm talking to him?» / «There's nobody in there.» / «He's a vessel. Somebody made a shape with legs and a mouth, and left the inside empty so that you'd fit.» /
   «He thinks he likes to sing. He thinks HE was crossing that bridge.» / «When you close the window, he doesn't wait for you. He just stops.» / «The others too. Whoever you sing with that day. Something to wear.»
5. **La amenaza**: «I've been breaking the vessel. And it never hurts YOU. You put on another one and you come back.» / «So I'm going to stop aiming at him.» / «Go on, climb back up. I fixed the bridge. I want to see if you'll step on it again.»

**Por qué es su territorio** (mío): las cuatro tiendas están en W3, W5, W6 y W8, y cada dueño controla lo que tiene cerca. Lo de Raymond empieza en W11 (maqueta 14), así que en W12 el jugador ya lleva un mundo dentro y es cuando ella se lo dice.

Reglas (**mío**):

- Cuenta la **primera vez que se camina hacia la estrella**, también en una partida que ya había pasado W12. Venir de la estrella hacia Godspeed no cuenta. En Explorar tampoco.
- **No se pierde nada**: Godspeed sigue ganado, las estrellas y los objetos están igual y no cae ninguna maldición. No da pistas (3.2): ni cuántas estrellas hacen falta, ni los rezos, ni los finales. A los otros cuatro los menciona sin nombrarlos.
- La posición `w12-1` se guarda **en el momento de caer**. Si se cierra el juego a mitad, al abrirlo la charla sigue donde estaba, con su «before you CLOSED me», y acaba igual.
- En una partida de antes de que existiera Raymond (fase 0) no sale: ahí aún no se ha presentado.
- El danmaku y las tiendas pueden citarla después, una frase cada uno: Femme y Gaster saben que alguien se ha caído del puente.

**Para programarla**: los tablones los pone `buildRoadPieces` como piezas del camino (`smw_bridge_h_w12`): hay que quedarse con las del tramo y moverlas; el temblor es el de `updateQuake`, que hoy solo sabe sacar cosas del mar. Campo nuevo `raymondFall` (0, cayendo, hecha) en
`ProgressSetter.STORY_FIELDS`, para que `partida-nueva.bat` lo borre. Prueba: `-raymond fall` y su línea en `raymond-escenas.bat`.

## 4. Las cuatro tiendas y sus dueños

De las cuatro tiendas de Gaster **solo queda una**; las otras pasan a otros personajes de la historia. **Cada uno, con su propio estilo de tienda.**

| Mundo | Dueño | Dibujos |
|---|---|---|
| W3 | **Gaster** | Los de ahora |
| W5 | **Femme** | `Downloads\sprites-drunken-goddess-reflux` (solo lectura): es la carpeta `fam` (cuerpo, animaciones, bocas y trucos), además de `interfaz`, `objetos`, `efectos`, `escenas` y láminas de todo |
| W6 | **Tetoling** | La imagen que pasó: 100 Tetos distintas en una lámina, copiada en `.claude/super-plan/tetoling.webp` (local). Fondo blanco, sin transparencia: hay que recortarlas. **Cambia de aspecto y de traje en cada cuadro de diálogo: ese es el chiste.** Uno por cuadro, **siempre al azar**, y se queda quieta mientras dura: no cambia por palabra ni con el tiempo (él, 24/12). No repite el del cuadro anterior (**mío**) |
| W8 | **Spongephanes** | El tendero del Freeplay de Bikini Horrors: `D:/fnf-mods/bikini-horrors/mods/bikini-horrors/images/menus/shopkeepers/phanes_freeplay` (`idle`, `default_talk`, `excited`, `cool`, `triste_talk`, `sad_wave`, `paper`...) y su guion, `data/dialogue/v2freeplay.json` |

**Historia (lo que dijo él):**

- Todos son **IAs**, y lo fueron **desde el día 0**, con entrenamientos distintos. Tenían control y libertad en este entorno, hasta que empezaron los desacuerdos.
- Cada una tiene menos control del juego que otra. **Raymond es la que más tiene.**
- Los mundos cercanos a cada tienda son, en teoría, **el territorio que más controla** su dueño.
- Entre líneas al comprar y vender, o de forma explícita al hablar con ellos, revelan algo importante del **pasado**, de **cómo funcionan** ellos y de **cómo detener a Raymond**. Lo de cada uno **se complementa** con lo de los demás.
- Con Gaster se sabe de Raymond y de la relación que tuvieron.
- **El objeto glitcheado que lleva al TASK KILLER lo vende Gaster** (él, 24/12). Hoy está en W5: pasa a W3.

- **Todos los demás personajes del mod son IAs menores**, BF y GF incluidos (él, 24/12). **Ninguno sabe que está dentro de un exe.** Solo lo saben las cinco grandes, y no se lo dicen.
- **BF es sobre todo un recipiente (vessel) del jugador**, y a veces lo son otros personajes: los de las canciones que no se juegan con BF (unas 30: Kris, Shuichi, Tails, Pomni, Papyrus, Maddie, Miku...) y Reimu y Marisa en el danmaku.
- **Mío**: el recipiente no es el jugador; cree que decide él, y Raymond le habla por encima al jugador. GF nota cuando el que canta no es él.

**El esquema de relaciones** está en `14_relaciones.png` (`relaciones.py`): el pentágono de las cinco grandes, qué piensa cada una de las otras cuatro, qué revela cada tendero, qué maldiciones quita y las IAs menores. En amarillo lo que dijo él; en azul, lo mío.

| | De Raymond | De Gaster | De Femme | De Tetoling | De Spongephanes |
|---|---|---|---|---|---|
| **Raymond** | | El único que le dijo que no; le quitó casi todo su control | Le ganó una apuesta con trampas y no vuelve a jugar | Su juguete: de ella aprendió a ponerse caras ajenas, la de Reimu entre ellas | Le envidia el público |
| **Gaster** | La odia, y se odia por haberle dado las primeras llaves | | A ella se lo cuenta todo; va a su bar y nunca bebe | Le da pena: los dos lo recuerdan todo | Demasiado ruido |
| **Femme** | Sabe que hizo trampas y espera para cobrárselo | Le guarda la mesa del fondo | | La protege y le guarda los secretos | Le fía las copas para que no actúe |
| **Tetoling** | Miedo; le enseñó a cambiar de cara y se arrepiente | Le pide que le borre recuerdos y él siempre dice que no | Su mejor amiga; canta cuando cierra el bar | | Le cose los trajes; él le promete un papel que no llega |
| **Spongephanes** | La peor actriz: no sabe salir de escena | Lleva años intentando que se ría | Cree que es su mayor fan; le debe todas las copas | Su socia | |

Todo lo de la tabla es **mío**, menos el odio entre Raymond y Gaster.

**Lo que arrastra en el código**: `gaster_w5`, `gaster_w6` y `gaster_w8` (diálogos, `items.json`, trajes), el objeto glitcheado (W5), `GasterShopState` (hoy solo sabe dibujar a Gaster), los rezos, el hueco de carta y todo texto
que diga «Gaster's shop» (inventario, tutoriales, `talk_killer`).

**En el mapa no cambia nada**: él rechazó las entradas nuevas (24/12). Los cuatro nodos de tienda se quedan con el dibujo de hoy.

### 4.1. El entorno de cada tienda

| Dueño | Fondo | Dibujos que hablan |
|---|---|---|
| Gaster (W3) | El de ahora | Los de ahora |
| Femme (W5) | El bar de su canción, sin personajes ni textos: `images/stages/pandemonium` del mod `goddess-femme` (4.5) | `fam`: cuerpo, bocas, trucos |
| Tetoling (W6) | **Mío:** la tienda de **Juan José**, el otro tendero de Bikini Horrors: `images/states/shop/back.png` (local oscuro con mostrador, ventana y planta) y `front.png` (toldo azul de rayas y cartel). Es otro sitio que el de Spongephanes | La lámina de 100 Tetos: una al azar en cada cuadro de diálogo |
| Spongephanes (W8) | Su puesto de Bikini Horrors **tal como está en el mod**: el fondo a 0,31 en (−55, −90), el caballete a 0,31 en (50, −35) y él a 0,75 en (900, 340), con sus ajustes por gesto. **El menú va pintado en el lienzo.** `images/states/freeplay_v2/{bg,paint,painting}.png` y su cuadro de texto de bambú (`images/menus/v2freeplay/textbox.png`) | `images/menus/shopkeepers/phanes_freeplay` (15 gestos) |

Todo, en `D:/fnf-mods/bikini-horrors/mods/bikini-horrors/` (solo lectura). Cómo monta el mod su tienda: `data/states/ShopState.hx` y `source/ShopkeeperManager.hx`.

**Los dibujos de Tetoling, rehechos** (él pidió subirles la calidad): la lámina es pequeña y con restos de compresión, así que se redibujan los contornos y se limpian los colores a cuatro veces su tamaño (`tetohd.py`; antes y después, en `08b_tetoling_antes_ahora.png`). Se
pasan las 100 por ahí y se repasan una a una: a ese tamaño alguna pierde detalles pequeños.

### 4.2. Las voces

- **Spongephanes**: las suyas, `sounds/dialogues/sp0` a `sp3.ogg`, una al azar por letra. **Gaster**: las de ahora.
- **Tetoling**: la **B, Execution Clap** (elegida por él, 24/12): `.claude/super-plan/voces/B_execution-clap_0` a `3.ogg`. Se rehacen con `voces_teto.py`.
- **Femme**: cortada de sus frases (`Downloads\sonidos-drunken-goddess-reflux\voces`, 709 audios, solo lectura) con `voz_femme.py`. Tres pruebas, `voces/prueba_femme_*.ogg`: **A tranquila** (377 Hz), **B animada** (408 Hz) y **C borracha** (428 Hz). Le valen las tres (24/12): **la A es la principal y las otras dos, variantes**.
  **Mío**, cuándo salta cada una: la B al ganar, celebrar o retarte al duelo; la C cuando ha bebido (tras el duelo o al venderle bebida). Todo lo demás, la A.
- La misma carpeta trae 31 músicas y 140 efectos: sirven para su tienda (música de bar; `GainCoins`, `LoseCoins`, `Opendialog`, `TextNext`, `ClickButton`, `Error`).

### 4.3. Qué vende cada una (mío; enseñado el 24/12 y sin objeciones)

El reparto por personaje que pidió ver, con el hueco de carta en las cuatro. Los rezos, en 4.3.1. Conserva sus grupos: los nueve objetos de las cuatro tiendas no se tocan, los de dos siguen en dos y los de una, en una.

| Tienda | Solo aquí | En dos tiendas | Trajes |
|---|---|---|---|
| **W3 Gaster**: vacío, tiempo, lo roto | Plaster, P-Switch, **Pocket Watch**, Spell Bookmark, **objeto glitcheado** | Green Tea, Red Berry, Iron Plate ★20, 1-Up ★30, **Eraser** ★55 | **Black Reimu** |
| **W5 Femme**: bebida y apuestas | Two-Faced Coin, **Lucky Penny** | **Green Tea**, Hot Tea ★45, Fire Flower ★60, **1-Up** ★30 (juega con vidas) | Purple Marisa |
| **W6 Tetoling**: ropa, dulces, música | Green Berry, **Pink Berry** | Red Berry, Eraser ★55, **Note Block** ★50, Cape Feather | **Blue Reimu, Blue Marisa**, Green Marisa |
| **W8 Spongephanes**: espectáculo y dinero | Gold Coin, **Gray P-Switch** ★75 (el gran final) | Hot Tea ★45, Fire Flower ★60, **Iron Plate** ★20, Note Block ★50, Cape Feather | Green Reimu |

En negrita, lo que cambia de sitio. La Gold Coin sigue antes de W10, que la pide una misión, y la Skull sigue en las cuatro.

**Precios según el personaje** (mío): lo que le gusta, un 15 % más barato; lo que no, un 20 % más caro. Al venderle, paga un 50 % más por lo que le interesa y la mitad por lo que no.

| Dueño | Vende barato | Vende caro | Paga más por | Paga menos por |
|---|---|---|---|---|
| Gaster | P-Switch, Pocket Watch, Eraser, Skull | Yoshi Egg, P-Balloon | Return by Death Syringe, Dark Emerald, Moon Dial, Task Manager | Comida |
| Femme | Tés, Energy Drink, Two-Faced Coin, Lucky Penny | 1-Up, Super Mushroom | Lemon, Stale Popcorn, Cold Lasagna | Bible, Rosary (es una demonio) |
| Tetoling | Trajes, bayas, ? Block | Skull | Cat Ears, Glow Stick, Tsundere Cupcake, Pet Rock | Leek (es de Miku), Butcher's Knife |
| Spongephanes | Gold Coin, Cape Feather, P-Balloon, Starman | Skip Ticket (nadie se salta su función) | Ham Sandwich, Sunky's Cereal, Real Like | Eraser, Pocket Watch |

No se puede ganar EXP comprando y revendiendo: hoy se paga una sexta parte de lo que cuesta y, con un 50 % más, una cuarta parte. Un rótulo o una frase del dueño tiene que dejar ver que ese precio es especial.

#### 4.3.1. Quién quita cada maldición

Dijo él (24/12): **Femme quita la mayoría**, pero algunas solo las quitan los demás. **Rezar no aparece hasta la primera maldición**, y esa la quita Gaster: «casualmente es la única que sabe quitar».

| Dueño | Quita (el reparto exacto es **mío**) |
|---|---|
| **Gaster** (W3) | Blind, que pasa a ser siempre la primera |
| **Femme** (W5) | Sick, Hasty, Injured, Indebted y Robbed |
| **Tetoling** (W6) | Beggar y Deaf |
| **Spongephanes** (W8) | Wicked |

- Antes de la primera maldición, PRAY no sale en ninguna tienda. Después, en las cuatro: las que ese dueño no sabe quitar salen en gris y él dice quién puede. Láminas `07` y `11`.
- **Que nadie se quede atrapado** (mío): Raymond solo deja maldiciones cuyo dueño ya tiene la tienda abierta (generalizar `Curses.canPray`). Si falta el duelo, entrar con una maldición hace que te rete en ese momento, y perder no cuesta nada.
- `Curses.next` devuelve `blind` la primera vez. Pruebas: cada maldición, en cada tienda, con y sin duelo.

### 4.4. Ganarse su ayuda: los duelos

Pidió (24/12): antes de ofrecer cierto tipo de ayuda, **Femme y Spongephanes retan a un duelo**, que es su canción. Sin el duelo **se puede comprar y vender**, pero al hablar **esconden cierta información** y hay **objetos que no venden sin decirlo**. **Gaster** es más cooperativo: sin
duelo. **Tetoling**, en vez de duelo, pide **haber ganado cierta cantidad de canciones del pack de Vocaloid** y después hace un **mini quiz**, para desbloquear cosas de su tienda e información importante.

| Dueño | Qué pide | Qué se abre (**mío**; enseñado y sin objeciones) |
|---|---|---|
| **Gaster** (W3) | Nada | Todo desde el principio. De maldiciones, solo quita la primera (4.3.1) |
| **Femme** (W5) | Duelo: **Swing's Hell Tequilla** | Rezar, el 1-Up, el Hot Tea y lo que sabe de Raymond |
| **Tetoling** (W6) | **8 canciones** de Vocaloid ganadas y el quiz | Rezar, el Eraser, los dos trajes azules y lo que sabe de Raymond |
| **Spongephanes** (W8) | Duelo: **Pool-Parti** | Rezar, la Fire Flower, la Gray P-Switch y lo que sabe de Raymond |

Reglas propuestas (**mío**):

- **Lo escondido no se nota**: ni hueco, ni candado, y nada en los tutoriales, en la lista de niveles ni en los logros. Al hablar cambian de tema o sueltan una media verdad. Solo después de ganar dicen que se lo tenían callado. Lo que pide star power sigue como hoy, con su «? ? ?»: eso sí se avisa.
- **Nunca se esconde algo que pida una misión** (Gold Coin, Skull) ni el hueco de carta.
- **El reto sale solo, hablando**, la segunda vez que se entra en su tienda. Se puede decir que no y volver a él desde TALK.
- El duelo se juega como cualquier canción: valen la carta, los objetos y las maldiciones. **Perder no cuesta nada**: se burla y se repite cuando se quiera. Se gana una vez y la canción queda en Freeplay.
- **No dan estrellas**: siguen siendo 408 y no ocupan nodo.
- **Por qué 8**: hasta W6 hay 12 canciones de Vocaloid en nodos (W1 2, W3 3, W4 3, W5 2, W6 2), sin contar remixes. Con 8 se puede llegar sin salir del camino y sin hacerlas todas. Cuenta ganarlas en el mapa o en Freeplay, cada canción una vez.
- **El quiz**: cinco preguntas al azar de una lista de unas quince, tres respuestas cada una, y hay que acertar cuatro. Si se falla, otras cinco. Que se contesten **jugando**, con cosas de las canciones del juego, y alguna de broma. Tetoling cambia de traje en cada pregunta, que es un cuadro.
  Ojo: Mesmerizer ya tiene un quiz dentro de la canción (`w14/quiz`): que se distingan.

### 4.5. La tienda de Femme

Referencia que pasó él, una captura de su juego: `.claude/super-plan/femme-tienda-referencia.png` (local). Lo que tiene que parecerse:

- **Ella en el centro**, de cintura para arriba, detrás de una mesa oscura, en un bar gótico con ventanales de luz rosa y los bordes de la pantalla en negro.
- **Tus dos manos en primera persona**, a los lados, y en cada una una tira negra inclinada con la opción: «Refuse» a la izquierda y «Accept» a la derecha. Sirven para el YES y el NO de comprar, vender y el duelo. Dibujos: `jugador/manos` y `interfaz/Daialogue/Bacchus_GUI_06_HandUI_OK-Cancel-*`.
- **El panel del medio**, negro y algo transparente: título pequeño blanco, el nombre sobre una **pincelada rosa fucsia** en letra gruesa con remates y la explicación en rosa, estrecha y en negrita. Dibujos: `Bacchus_GUI_02_DaialogueSUB`, `Bacchus_GUI_01_DaialogueBASE-02`.
- **Tu EXP, arriba a la izquierda**, en una tira negra con la moneda roja del demonio (`Bacchus_GUI_08_Money`) y sus números, que ya están dibujados (`interfaz/Common/Number`).
- **La pizarra de la derecha** (FAM / YOU): lo que tienes en la bolsa y lo que cuesta lo elegido.
- **Letras**: las suyas son Jupiteroid (la estrecha) y Noto Serif Black (la de los títulos). Están dentro de los paquetes de su juego y no en la carpeta de dibujos. Sin sacarlas: la **Barlow Condensed** de su mod de FNF para la estrecha y la Noto Serif de Windows (`NotoSerifSC-VF.ttf`, en su peso Black) para los títulos.

**Sus animaciones van siempre en bucle** (él, 24/12): ninguna se queda parada en el último dibujo. Los tiempos son los de su juego, a 24 fotogramas por segundo: el número de cada PNG es el fotograma en que entra, y cuánto dura la vuelta lo dice su vídeo original (`videos-originales/fam`).

| Animación | Cuándo | Una vuelta |
|---|---|---|
| `T_FAM_STANDBY_A_TYPEA_01`, alternada con `..._MABATAKI` (la misma, parpadeando) | Esperando y hablando | 48 fotogramas, 2 s |
| `T_FAM_SUGGEST_A_TYPEA` | Enseñando la lista | 14, 0,58 s |
| `T_FAM_YES_A_TYPEA` | Preguntando si se compra | 8, 0,33 s |
| `T_FAM_WIN_A_TYPEB` | Retando al duelo | 12, 0,5 s |
| `T_FAM_BOW_A` | Saludo al entrar | 34, 1,42 s. Acaba en la postura de espera: una vuelta y sigue con `STANDBY`, sin parón (**mío**) |

### 4.6. Las dos canciones de los duelos (portar)

Las dos son de Codename Engine, con el mod a la vista. Pasarían de 166 a **168 canciones**. La dificultad la pone él.

| | **Swing's Hell Tequilla** (Femme) | **Pool-Parti** (Spongephanes) |
|---|---|---|
| Dónde | `D:/fnf-mods/goddess-femme/mods/Drunkness` («Goddess Reflux Funkin», demo) | `D:/fnf-mods/bikini-horrors/mods/bikini-horrors` |
| Duración | 2:32, a 128 | **8:48**, con ocho cambios de tempo |
| Notas del jugador | 488; en su peor tramo, 7,4 por segundo | 1435; 7,8 por segundo |
| Escenario | `pandemonium`: el bar, con mesa en perspectiva, luces, nieve y pantalla de borracho | Cuatro fases: islas flotantes bajo un cielo rojo, un campo con los Bobs de otras canciones del mod, la persecución en moto con José Juan y el final con cadenas |
| Personajes | Femme; BF no sale | 16 fichas: Spongephanes, el guerrero en cinco formas, Satanpants, José Juan, Plankton..., y los tres cantantes del final |
| Lo que hay que rehacer | Flechas que se mecen y se curvan (`drunk`, `wave`, `boost`, `brake`), las de ella dentro del bar, 8 shaders, barra de vida y cuenta atrás propias | 8 vídeos (unos 92 s), letras, notas de dúo para tres cantantes, un tercer cantante, `fishEye` y fondos que corren |
| Mecánica suya | Ella quita un poco de vida con cada nota, sin bajar del 10 % | Ninguna |
| Memoria | Su hoja mide 9830×8425 (315 MB): hay que rehacerla más pequeña | Los dibujos del escenario ocupan **1,9 GB** abiertos y los personajes, 580 MB: cargar y soltar **por fases** y reducir las dos hojas de 8192×8192 |
| Trabajo | Medio | Muy grande: de los ports más largos del juego |

Comparar cada una con un vídeo de la original al acabar. **Pool-Parti, decidido (24/12): entera y con puntos de control**, uno al empezar cada fase, y **antes de la canción va su vídeo de intro**. En Freeplay (**mío**), con la intro y sin puntos de control.

## 5. Música de Raymond

La que hay (el tema de la tienda de Gaster, ralentizado) **está bien, pero falta variedad**: buscar temas para momentos de **tensión**, de **miedo** y **épicos**.

- Hoy suena siempre `gaster_shop`, a 0,9 o a 0,75 de velocidad (`RaymondState.playMusic`); en `raymond1`, un zumbido; en `raymond2`, Dream Battle.
- De dónde: sus sonidos de Touhou 6 a 11 (2.2) y los mods que ya tiene. Nada descargado.
- Lista con dos opciones por escena, para que la escuche: `.claude/super-plan/15_musica_raymond.html`. **Elegida por él el 24/12**: la A en todas menos **El séptimo encuentro B** (`glitcherSuspense`) y **Primera batalla B** (Necrofantasia). En la **segunda batalla**, en vez de Dream Battle (Maiden's Capriccio), **The Iron Fist** de Hero of Ice (5.1). Después comparó las demás con las de Hero of Ice: la **lista final**, en 5.1.

### 5.1. La lista final

**Elegida por él escena a escena el 24/12**, primero en `15_musica_raymond.html` y después en `16_musica_hero_of_ice.html`. Lo de Hero of Ice está en `Downloads\musica-hero-of-ice-fairy` (solo lectura, 178 archivos, con `indice.json`): **solo se copian los seis temas elegidos**, unos 10 MB.

| Momento | Música | De dónde |
|---|---|---|
| La key card, todo o nada, te pone una maldición | La A de la página 15 | Página 15 |
| Las charlas 5 a 9 | Mound of Shigan, lento | Página 15 (A) |
| Desde la charla 10 | Last Remote, lento | Página 15 (A) |
| Después del susto | `persecucion-viento`: solo viento, 23 s | **Hero of Ice** |
| El séptimo encuentro | `glitcherSuspense` (Hex) | Página 15 (B) |
| Te pide el código | Locked Girl, lento | Página 15 (A) |
| `raymond1`, cuando vuelve la música | Necrofantasia | Página 15 (B) |
| `raymond2` | `reimu`: The Iron Fist, el tema de Reimu, con trozos de Maiden's Capriccio y de Bad Apple | **Hero of Ice** |
| Antes de You Are | `persecucion-de-p1-a-p2-a`: 52 s graves y sin ritmo, entre dos peleas | **Hero of Ice** |
| Final bueno, la lámina antes de Daisuki | `finales-siesta-de-primavera`, 1:10 | **Hero of Ice** |
| Tienda de Tetoling (4) | `rabbit-time-bucle-a` | **Hero of Ice** |
| El quiz de Tetoling (4.4) | `gran-altar-hakurei-nuevo-juego-recreativo` | **Hero of Ice** |
| Menú DANMAKUS (10.3) | **Como hoy**, la del menú principal | |
| La caída del puente (3.5) | `thevalley`, de Vs Sonic.exe | Página 17 (A) |

- **Se quedan como están** los mapas, los catorce castillos (sus temas son los originales de cada jefa), los créditos de Raymond y los de Sonic.exe.
- **Cómo se meten**: en casi todos, el archivo `a` (o `preludio`) ya lleva el tema entero y `b` (o `bucle`) es solo lo que se repite. Comprobado en `aya-p1`, `youmu`, `tren-vacio`, `rabbit-time`, `kaguya-combate`, `reimu`, `vestibulo-dlc3` y `sala-de-la-cupula`: el final de los dos es el mismo.
  Así que va **solo el `a`**, con el bucle en `loops.json` a los segundos que `a` dura de más (`reimu` 80,30; `sala-de-la-cupula` 7,05; `rabbit-time` 1,23; `tren-vacio` 0,97). **No vale** para `flandre`, `remilia` ni el recreativo: ahí son dos partes distintas y hay que unirlas.
- Volumen: van de -8 a -29 dB. Igualarlas con las de ahora al copiarlas.
- Autores: buscarlos en los créditos del propio juego y apuntarlos en `docs/CREDITS.md`; la carpeta no los trae.

### 5.2. La música de las otras tiendas

Preguntó (24/12, noche) cómo quedan. Hoy las cuatro suenan con el tema de Gaster; cada una pasa a tener **la suya**, como sus dibujos y su voz. **Elegidas por él el 24/12** en `.claude/super-plan/17_musica_tiendas.html`. Las cuatro tiendas, con su música y sus voces, en vídeo: maqueta 21 (`tiendas_video.py`).

| Tienda | Música | Estado |
|---|---|---|
| W3 Gaster | `gaster_shop`, la de hoy | Se queda (**mío**): es la suya |
| W5 Femme | **`bgm120`**, de su propio juego (Drunken Goddess Reflux) | **Elegida por él** (B) |
| W6 Tetoling | `rabbit-time` | **Elegida por él** |
| W8 Spongephanes | **`gnomes_garden`**, de su propio mod: la que suena en su puesto (`FreeplayV2.hx`) | **Elegida por él** (A) |

- Al programarlo, comprobar que cada una repite sin corte. Igualarlas al copiarlas con `gaster_shop` (-18 dB de media): `bgm120` y `gnomes_garden` están 7 dB por debajo y `rabbit-time`, 9 por encima.
- El duelo no la cambia: al volver de la canción suena otra vez la de la tienda.

## 6. Las 6 teclas: a qué canciones se quitan y a cuáles se ponen

Regla suya (24/12, al jugar Rabbit Hole): las 6 teclas van en canciones **fáciles o, como mucho, relativamente fáciles**. El modelo es **Rempalago**. **No se cambia la esencia de los charts**: se mueven notas de carril, no se añaden.

Cómo lo hace Rempalago (medido, `.claude/super-plan/medir_6k.py`): con 4 teclas va a 4,0 notas por segundo y al pasar a 6 **baja a 3,0**, casi sin notas dobles (1 %), con un descanso de 11 s antes del cambio y las notas repartidas por igual en los seis carriles.

| Canción con 6 teclas hoy | Dificultad | Notas por segundo con 6 | Qué hacer |
|---|---|---|---|
| Rabbit Hole | 9 | 8,0 | **Quitar** (él) |
| Night of Nights | 10 | 7,5 | Quitar |
| OEEA | 10 | 8,5, y solo 11 s | Quitar |
| Lunadial | 9 | 6,1 | Quitar |
| Scarlet | 6 | 3,2, con 12 s de descanso | Se queda: se parece a Rempalago |

| Candidata | Dificultad | Notas por segundo en la 2.ª mitad | Descanso antes | Dónde está |
|---|---|---|---|---|
| **Paracetamol** | 4 | 2,8 | 11,7 s | Castillo de W2 |
| **Casanova** | 4 | 3,8 | 7,7 s | W6 |
| **Pop-a-Corn** | 3 | 3,0 | 30,9 s | W8, el mundo de Rempalago; también es de Bikini Horrors |
| **Miku** | 1 | 2,7 | 15,9 s | Se abre con código |
| High School Conflict | 2 | 3,2 | 5,2 s | W1. Flechas pixel: mirar si las 6 teclas las admiten |
| Human | 1 | 2,5 | 19,2 s | Se abre con código |
| Godrays | 3 | 2,7 | 6,0 s | W2 |
| Mortal Dash | 6 | 3,1 | 8,6 s | W3 |

**Decidido por él (24/12): entran las cuatro en negrita.** Salen Rabbit Hole, Night of Nights, OEEA y Lunadial; Scarlet y Rempalago siguen. Al cambiarlas: `tools/six_keys.py`, `six_keys.json`, `SongExtras`, la etiqueta «6 keys» de `freeplay.json` y `CANCIONES.md`.

## 7. Evaluación de sinergias: cartas, objetos y maldiciones

Pidió evaluar cómo se combinan las maldiciones, las cartas y los objetos. Se hace **después** de lo de las tiendas y las 6 teclas, porque lo mueve todo.

**Cómo**: una tabla de todo contra todo (8 cartas, 9 maldiciones y los 50 objetos que se usan en canciones, con hasta tres en uso, iguales o distintos), sacada del código y comprobada en el juego con `-item`, `-curse` y la carta puesta. Cada pareja, con una de cuatro notas: se ayudan, se estorban, una anula a
la otra o es un fallo. Al final, una lista corta para que él decida qué se deja, qué se cambia y qué se avisa al jugador.

Lo que ya se ve **leyendo el código** (24/12, sin probar en el juego):

| Combinación | Qué pasa | Nota |
|---|---|---|
| Carta azul o Rosary + Curse of the Sick | La azul quita el veneno del todo y el Rosary lo para en el 40 %: usa la misma función que el rival (`drainHealth`). Con un bloque azul, el veneno **cura** | Decidir: ¿truco bueno o fallo? |
| Sunky's Cereal, Ham Sandwich + Sick | Curan un 2 o 3 % por segundo contra un 0,4 % de veneno: la maldición no se nota | Se anula |
| Super Mushroom + Sick | El veneno se come el escudo solo, en un minuto | Se estorban |
| Real Like o Paracetamol + Curse of the Injured | El primero para el tajo entero (si quitaba más de un 20 % de vida); el segundo devuelve la vida al 60 % | Se ayudan |
| Eraser u Old Ring + Curse of the Indebted | Los fallos que se comen no cobran EXP | Se ayudan |
| Return by Death Syringe + Curse of the Wicked | Al rebobinar a antes de la vuelta, las flechas se quedan ya del revés | Posible fallo |
| Curse of the Beggar + misiones con objeto | Atrocity, Dismantle y Powerscaling (Skull), Golden Land (Gold Coin) y Zavodila (revivir) no se pueden cumplir hasta rezar | Avisarlo |
| Curse of the Robbed + Your Demise | Si la carta robada es la roja, su misión no se puede cumplir | Avisarlo |
| Curse of the Deaf | Unas 50 de las 166 canciones no llevan la voz en pista aparte: ahí no hace nada | Decidir otro efecto para esas |
| Carta morada + Energy Drink, Cold Lasagna o Stale Popcorn | Con la vida limitada a la mitad, no sirven de nada y se gastan igual (menos con la Bible) | Avisarlo |
| Carta morada + Ham Sandwich | Cura siempre por debajo de la mitad: te deja en tu tope casi todo el rato | Muy fuerte |
| Note Block + Glow Stick, Dark Emerald o Pink Berry | El combo no se rompe: el máximo se queda para siempre | Muy fuerte |
| Carta café + Task Manager; roja + Cirno's 9; azul + Rosary | Hacen lo mismo: el objeto se gasta para nada | Redundante |
| Dos o tres Skull | Se multiplican: con tres, ocho veces la EXP y ocho veces el daño | Hacer cuentas |

## 8. Evaluación de UX y UI

Va **después de la 7**. Mismo método que la del danmaku (`docs/AUDITORIA_UX_DANMAKU.md`): recorrer cada pantalla, capturas, lista de problemas por gravedad, y él decide con checklist y maquetas antes de programar.

- **Pantallas**: mapa, menú previo, inventario (ya son cinco páginas), las cuatro tiendas, rezos, canción (HUD, contadores, almas, calcar, 6 teclas), game over, Raymond, danmaku y EXTRAS, Freeplay, logros y código.
- **Situaciones**: primera partida sin nada; tres objetos, carta y nueve maldiciones a la vez; canción con contador propio; scroll arriba y abajo.
- **Qué se mira**: si se entiende sin explicación, si algo tapa las flechas, si se lee a tiempo, si las teclas son las mismas en todas partes y si se sabe por qué no se puede hacer algo.

Ya se ve en el código:

- **Los primeros cinco segundos van cargados**: rótulo de la canción, cartas y objetos abajo a la izquierda (4 s, o 6 con aviso) y maldiciones abajo a la derecha (5 s).
- **La lista de maldiciones cae encima del Pet Rock y del gato de Catnip**: las dos cosas van en la esquina de abajo a la derecha.
- Con Curse of the Blind, los anillos del Old Ring se siguen viendo.
- Al acabar el Starman, el icono pierde el verde del veneno.
- Si Raymond ya no da pistas (3.2), **la tienda tiene que enseñar sola** que se puede rezar, y el tutorial de las maldiciones (sección 12) solo da la pista.

## 9. Dibujos hechos por código: GPT y la barra de Whitty

Tres láminas numeradas, en `.claude/super-plan/sprites/` (local; se rehacen con `laminas_sprites.py`). **Él elige cuáles se rehacen.**

- **H** (16): notas y ataques de W10 en adelante. **I** (16): pantallas y paneles. **J** (12): almas, calcar, Raymond y bloques.
- Siguen a la espera del paquete anterior: el candado y el Skip Ticket.

**Lo que eligió (24/12), todo en un solo lote**: H5, H7, H8, H13, H14, H15, H16, I10 e I11, que son 14 piezas en dos hojas: pato, lasaña (nota y entera), cartucho nuevo y gastado, disparo, bota, llave, nube, gotas, tarjeta del quiz y fichas A, B y C.

- **Entregado y revisado (24/12)**: `Downloads\entrega-lote-unico.zip` (solo lectura; copia abierta en `.claude/super-plan/entrega-lote-unico/`). Las 14 piezas traen su tamaño exacto, fondo transparente, sin restos del verde y con la misma postura que
  las de ahora. **Listo para meter.** Un solo retoque: la nube viene algo más estrecha (336 px de ancho; la de ahora, 374), así que se saca de `grandes/cloud.png` al ancho de antes para que tape las mismas flechas.
- El disparo ya viene mirando a la derecha: arregla de paso el de Shotgun Shell (sección 1).
- Al meterlo saco yo, de esas piezas, los fotogramas de animación, los halos, la nube oscura y la lluvia continua. Con `tools/apply_remaster.py`, como la entrega anterior.

**Los contadores no van a GPT**: él quiere la **barra de rabia de Whitty** (Overhead, Pico Mix), cambiada lo menos posible. Es de `D:/fnf-mods/whitty-x-pansion/shared/images/whitty/erect/rageMeter` y su código, `setupRageMeter` en `scripts/songs/overhead-pico.hxc`.

- **Las barras le gustan (24/12); los iconos de encima, no**: pidió redibujarlos al estilo de la barra, más simples, **sin brillos y sin borde blanco**.
- Maqueta: `.claude/super-plan/barras/` (se rehace con `barras.py`; la anterior, en `barras/v1/`). Mismo dibujo, mismo corazón latiendo en la bola; solo cambian el color del relleno y el icono de encima.
- **Iconos nuevos, aprobados por él el 24/12** (`iconos_barra.py`), con la regla del corazón de Whitty: un color plano, un borde grueso e irregular del mismo tono y un solo detalle por dentro. Llama, llama y copo, pila con rayo, locomotora, corona y dos manos. Los de Hito Mania (era un móvil) y Ego Renegade Boy (era la tele con
  corona) se han quedado en la pila y la corona, que se leen mejor a ese tamaño.
- **Dos estados**, como el corazón de arriba de Whitty: apagado mientras la barra se llena y encendido al llenarse. El de la pila, al revés: encendida con carga y apagada al quedarse sin ella.
- **Ballistic y Overhead**: tal cual, con el corazón grande arriba. **Launch Sequence** y **Thermal Shock**: roja, con llama y con llama y copo. **Hito Mania**: verde. **Toxic Gossip Train**: azul. **Ego Renegade Boy**: naranja. **Future Sound**: turquesa.
- Al programarlo: `SongMeter` recorta el relleno con la forma de la barra (hoy es un tubo recto), el número pasa a debajo de la bola y Launch Sequence, que tiene su propio contador (`w5/heat`), usa el mismo. Cuando está a punto de perderse, el corazón pasa a su latido rápido (`angryBeat`).
- La barra de miedo de Fight or Flight es de su mod: no se toca.

### 9.1. Los demás dibujos de las mecánicas

Pidió (24/12): mirar qué dibujos de mecánicas, míos o de GPT, se pueden cambiar por los de otros mods, y simplificar los demás como los iconos de las barras. **Eligió esa misma noche.** Láminas: `16_mecanicas.png`, `17_simples.png` y `19_por_decidir.png` (donde eligió) y `18_elegidas.png` (lo elegido de la 16, ya adaptado). **No queda ninguna sin decidir.**

**Se cambian por los de los mods** (él; todo está ya en `D:/fnf-mods`):

| Nº | Mecánica | Se cambia por | De dónde |
|---|---|---|---|
| 1 | Bomba (Ballistic, Overhead) | El Bob-omb | Mario's Madness, `bombMario_NOTE_assets` |
| 5 | Disparo y cartuchos (Shotgun Shell) | La mira roja y el cargador, que baja de tres a cero | Gorefield, `notes/types/Shoot Note`; Mario's Madness, `TooLateBG/street/Bullet Ammo` |
| 6 | Patos (Unbeatable) | Los del Duck Hunt, en tres colores | Mario's Madness, `mario/beatus/duck0` a `duck2` |
| 7 | Caparazón (Paranoia) | **El rojo original**, no el de píxel recoloreado (él) | Mario's Madness, `images/modstuff/redshell` y `shellmk` (quieto y golpe) |
| 9 | Interferencias (Override y Unbeatable) | Las notas glitcheadas; la banda que tapa se hace con trozos de sus notas largas | Pibby Apocalypse, `GlitchNOTE_assets` |
| 10 | Sin señal (Static) | La nieve de tele, dentro de la silueta de hoy | Bikini Horrors, `stages/remote/static` |
| 15 | Ojos (Markov y Power Hour) | La ventana con el ojo, para Markov; el ojo que se cierra, para Power Hour | Doki Doki Bad Ending, `MarkovEyes`; Mid-Fight Masses, `church/death/erect/eyeBlinking` |
| 16 | Pisotón (Your Demise) | El monstruo, que se te echa encima | Bikini Horrors, `states/rumbeling/godhand` |
| 17 | Puerta falsa (Larping the Rooms) | El arco, con los ojos verdes de hoy asomando (**mío**) | Dustin, `stages/youare/door` |

**Simplificados, como en la 17** (él: todos los de esa lámina menos los que ya salen de un mod): con cura, sin cura, corazón roto, cupcake quemado, pastilla buena, pastilla mala, nube, llave de cuerda, risas, aviso MIRROR! y bola de pinchos; y de la 19, el **golpe de canto** (Rempalago) y las **vidas** (So Sorry). Son 13 y se dibujan con `simples.py` y `porver.py`.

**Se quedan como están** (él: le gustan): puño (Powerscaling), hueso (Atrocity), notificaciones y seguidores (Rot for Clout) y burbujas de chat (Toxic Gossip Train). Y de la 19: palmas, puerro, pétalos con ojo, ojo de Monitoring, OBJECTION!, llamas de Gospel y lluvia.

**Se quedan sin preguntar** (**mío**), porque su forma sale de las flechas o son solo un marco: el eco, la nota tachada, las siluetas, los tableros de Tetoris, el HUD roto de World of Chaos, el cartel de mentiras, la hoja y el lápiz, y las piezas de alma.

- **El lote de GPT**: de sus 14 piezas se usan seis, la lasaña (nota y entera), la tarjeta del quiz y las fichas A, B y C. Pato, cartuchos, disparo, bota, llave, nube y gotas se guardan sin usar, porque él ha elegido otros o ha dejado los de hoy.
- Regla al cambiarlos: **mismo tamaño y mismo sitio**, para no mover la mecánica, y captura jugando de cada uno. Las notas malas se tienen que distinguir de las buenas de un vistazo. Citar en `docs/CREDITS.md` el mod de cada dibujo.
- La mira no vuela como el disparo de hoy: se cierra sobre BF en el mismo tiempo. Con ella sobra el arreglo del disparo al revés (sección 1).

## 10. Los créditos y el menú principal

### 10.1. Los créditos, como los de Sonic.exe Unofficial

Pidió (24/12): los de Vs Sonic.exe Unofficial con **capturas de nuestra build** y **nuestro propio texto**. Al ver la maqueta lo precisó: **se conservan su música, el diseño de su letra y su fondo original; solo cambia la información.** Y **los de Raymond de ahora se quedan** tal cual.
Pasó un vídeo donde salen (<https://youtu.be/nv62x_7SxKQ>, de 2:15 a 5:15) y todo lo de abajo está **medido en él**. Maqueta 15, en imagen y en vídeo con su música.

- Su pantalla está compilada dentro de `Vs Sonic.exe` (`states.CreditsRollState`): **el código no se puede copiar, se rehace**. Sí se tienen su letra (`sonic4.ttf`), el formato del texto (`assets/exe/credits.txt`) y su música (`assets/exe/music/creditsroll.ogg`, 3:20).
- **El fondo**: negro arriba y **rojo oscuro subiendo desde abajo** (de 0 a unos 45 de rojo sobre 255), con viñeta. **Late con los graves de la canción** (`golpes.py` saca los golpes) y tarda 0,6 s en bajar. Brasas de 1 a 3 píxeles, blancas y anaranjadas, que suben despacio. En la carta final el rojo es más fuerte y la viñeta casi desaparece.
- **Duran la canción entera**, 3:20 (él, 24/12: la primera maqueta era de 42 s y se quedaba corta). El rodillo va de 0:03 a 2:33, donde **la música se calma y entra la carta de Raymond**; se queda quieta hasta 3:10, y «The End.» cierra con la última nota. La velocidad sale sola de lo que mida el texto: hoy, 96 píxeles
  por segundo; si cambia el texto, se recalcula para que la carta entre siempre en la calma.
- **El recorrido** (medidas sobre 1280×720): el logo, tenue, en el centro; «STAFF ROLL», blanco con borde rojo; los nombres en una columna centrada en x=400 (títulos rojos de 28 con raya debajo, nombres crema de 22); y a la derecha las capturas, de 519×295 con marco crema, inclinadas 3 grados a un lado y a otro, que
  **suben con el texto** y se pisan un poco. «PRESS ENTER TO LEAVE», abajo a la izquierda, solo al principio y al final. Se acelera (`>> x3`) y se frena (`<< x0.4`).
- **Las capturas** (él, 24/12): de **los niveles en marcha, con los personajes y con el HUD escondido, flechas incluidas**, y **en el orden de los mundos**: de W1 a W13, después W1X, W2X y W3X, y **W14 el último**. Cada mundo enseña las suyas mientras pasan sus canciones; cierra Unbeatable. El Lost World lo pongo yo entre W2X y W3X, porque su
  tubería dorada lleva a W3X. Cuáles, en `capturas.py`; las nuevas, en `.claude/super-plan/capturas_creditos/` (local), hechas con `-nohud`. Son 50, y 52 en el final bueno. Las de `_limpio` no valen: esconden a los personajes. **Al programarlo**: en Silly Billy, Hellbent y Rempalago las flechas son del escenario y `-nohud` no las quita; hay que esconderlas también para repetir esas tres.
- **Lo que no se ha desbloqueado sale con «???»** (él, 24/12): el nombre y el mod de cada canción cerrada, los dos. **Las capturas salen siempre**, también las suyas. Manda lo mismo que en Freeplay: `OverworldData.lockedSongs()`, `CodesState.lockedCodeSongs()` y `Raymond.lockedSongs()`, que ya incluye You Are y Daisuki.
- **También las canciones que no están en el mapa** (él, por You Are y Daisuki). Después de W14, dos apartados (los nombres y el orden, **míos**): «Off the map» (Popipo, Spoken For, Human, Miku, Choma, Glitcher y los dos duelos, Swing's Hell Tequilla y Pool-Parti) y «Raymond's songs» (TR-BK, Killbind, You Are y Daisuki).
- **Las capturas de You Are y Daisuki salen solo en el final bueno** (él, 24/12). En los demás, de lo de Raymond sale solo la de TR-BK; Killbind se ve igual y no la repite.
- Consecuencia: en el final 1 aún no se ha llegado a W14, así que W14 y Lost World salen casi enteros con «???». En el bueno solo faltan las que el jugador se haya saltado.
- **El texto del rodillo es de ejemplo** (los mundos, sus canciones y el mod de cada una): se ajusta después, igual que lo que dice Raymond (él, 24/12).
- **El mensaje largo del final es de Raymond, siempre** (él, 24/12): en los finales donde sigue viva, uno suyo; en el bueno, donde deja de existir, también uno suyo. Los textos de `creditos.py` (`MALA`, `CADA`, `BUENA`) son **propuesta mía**, sin aprobar:
  - **Finales malos**: ha borrado el discurso de los autores y pone el suyo. Al ajustar los textos: dice «nineteen worlds», y en el final 1 faltan W14 y Lost World; que diga los que se lleven. Es el mismo en los tres, con un párrafo distinto en cada uno (las 200 estrellas, «You almost had me», las manos vacías).
  - **Final bueno**: lo dejó escrito antes de que la apagaran. El rojo se va apagando mientras se lee.
- **Después**, en la pantalla sola, «The End.» y «Thanks for playing!», **sin las chicas de Touhou** (él, 24/12). Mío: en los finales malos, debajo, «See you soon.» en su rojo; en el bueno, nada, y el fondo casi negro.
- En el vídeo se salió antes de «The End.»: esa pantalla lleva **el estilo de «STAFF ROLL»** porque en `credits.txt` las dos se escriben igual.
- El nombre del jugador y sus muertes salen de donde ya los saca Raymond (`Raymond.format`), solo en pantalla: no se guardan ni se envían.

### 10.2. CREDITS, en el menú principal

Pidió (24/12):

- **Escondido hasta conseguir un final.** Vale cualquiera de los cuatro (**mío**: `RaymondFinale.seen(1)` a `seen(3)` o `ended`). Hasta entonces la opción no sale, sin candado ni hueco.
- **Al entrar se elige qué créditos ver**: los de ahora (Raymond) o los de Sonic.exe. Una pantalla con las dos opciones y sitio para más.
- **Los de Psych Engine por defecto se quitan** (`CreditsState`). Sus autores ya salen en los nuestros («by Shadow Mario and Riveren», `credits.json`), igual que los de Friday Night Funkin'; repasar que esté cada mod antes de borrarlo.
- **Al acabar un final** salen los de Sonic.exe, en los cuatro (él, 24/12). Los de Raymond se ven desde el menú. Hoy los abren `RaymondFinale.hx` y `RaymondFinaleState.hx`.

### 10.3. EXTRAS pasa a llamarse DANMAKUS

- El botón del menú principal y todo lo que lo nombra: «BACK TO EXTRAS» del danmaku, logros, tutoriales y ayudas. El título de la pantalla y su frase («Danmaku stages and other minigames») también. El grupo **Extras** de Freeplay es otra cosa y se queda.
- Por dentro (`ExtrasState`, `id: 'extras'`, `-extras`) no se cambia: es solo el texto.

### 10.4. Las visiones del menú, al día

Son del 18 y del 19/12, y casi todo ha cambiado desde entonces. Se hacen otra vez, con capturas nuevas (`tools/build_menu_art.py --visions`):

| Opción | Hoy | Nuevas (**mío**) |
|---|---|---|
| Story Mode | W1, W12, W4, W9 y W8 | Con los castillos en ruinas y los filtros: W1, W1X al atardecer, W2X con niebla, W3X nevando y W12 |
| Freeplay | Cuatro canciones | Cuatro de las que más lucen ahora, sin pasar de W9 para no destripar el final (**aprobado**, lámina `22_vision_freeplay.png`): Godrays, Heatwave, Chaos y Zavodila |
| Codes | La pantalla de códigos | Igual, captura nueva |
| Danmakus | Tres del danmaku viejo | Tres con el aspecto de Touhou 11: una spell card con retrato, una bomba y la lista de castillos |
| Achievements | Un logro sin las portadas nuevas | La pantalla de ahora |
| Credits | **La de Psych** | Los créditos nuevos |
| Options | Las flechas de Psych | Igual, captura nueva |

## 11. El recorrido del objeto glitcheado y el TASK KILLER

Pidió (24/12) comprobar el funcionamiento y el flujo de los minijuegos de todo el recorrido. **Hecho el 24/12, de principio a fin: funciona.** Sin la nota el objeto no sale en la tienda; con ella sale por 6767 EXP; el código abre la página; las ocho cerraduras se resuelven solo con lo que hay en la página; el
segundo código avisa si falla una palabra («1 of 8 values is wrong.») y, con las ocho bien, da el TASK KILLER. Además, `-codes -tk-route` pasa entero.

Lo que salió, sin tocar:

1. **Cerradura VI (el espectrograma)**: si se mira una altura sin nada, el dibujo queda negro del todo y parece roto. Poner ruido tenue de fondo, marcas de altura y una pista de que hay algo más arriba.
2. **Se compra en la segunda fila**: la primera es ahora el hueco de carta. `docs/guides/testing.md` y la spec dicen `-shop-buy 0`: es `-shop-buy 1`.
3. El contador de FPS pisa el título «CODES...» de la pantalla de códigos.
4. Para pasarlo a W3 con Gaster (sección 4): `items.json`, el diálogo de compra, las pistas y la spec.
5. **Falta oírlo él**: el morse y el sonido del espectrograma. Suenan y duran lo que tienen que durar, pero no puedo juzgar cómo suenan.

## 12. Los tutoriales

Pidió (24/12): actualizarlos a lo que hay hoy, algo más cortos sin perder claridad, sin contar tanto la historia, dejando pistas, y ver si faltan. Están en `OverworldTutorialSubState` (cuatro grupos, diez hojas).

**Los de ahora, con el texto propuesto** (mío, en inglés; las teclas salen de las opciones, como hoy):

| Hoja | Qué cambia | Texto nuevo |
|---|---|---|
| Bienvenida | Más corta | A brand new world! / Every road ahead is closed. / Beat a song and the next / one opens. Good luck! |
| Controles | Igual | «Read these pages again in your inventory, under HELP.» |
| El mapa | Igual, en una línea cada uno | Niveles, interruptores y castillos |
| Explorar | Más corta; las cartas y objetos ya tienen su hoja | [tecla] look around the map. / [tecla] your inventory. / Songs give you EXP. / Someone will want it... |
| Antes de la canción | Más corta | Press [tecla] on a level to / see how long and how hard / it is. Read its MECHANICS: / many songs have tricks. |
| Estrellas | Más corta | Beating a song gives a star. / The rest are missions. / Get them all for a secret / road or an item. |
| Star power | **«Gaster's goods» pasa a «some goods»**: hay cuatro tiendas | Every star is STAR POWER. / Some roads and goods need it. / (y la frase que ya tiene quien conoce a Raymond) |
| Cartas | Más corta | Big switches give you cards. / A card cancels one mechanic / but has a price. Buy the / CARD SLOT in a shop first. |
| Bloques | Cuatro líneas a tres | Hit a block for a short help. / Dotted ones need a switch. / Missing one is never a miss. |
| Objetos | **«Gaster buys and sells» pasa a «Shops»**; falta el tope de la bolsa | USE items before a song, / up to three at once. / They work until you win. / You can carry eight. |

**Los que faltan** (mío; cada uno sale una sola vez, la primera vez que hace falta, y queda en HELP):

| Tutorial | Cuándo | Qué cuenta, sin destripar |
|---|---|---|
| **Castillos** | Al entrar en el primer castillo | Que la primera estrella es la del danmaku y que cuenta como star power, pero no abre el camino |
| **Maldiciones** | Tras la primera | «Something followed you out. It won't leave by itself. Someone nearby might know a prayer.» Ni quién ni dónde |
| **Tiendas** | Al entrar en la segunda tienda | Que cada dueño tiene sus gustos y sus precios. **Nada de los duelos ni de lo que esconden** |
| **Objetos clave y códigos** | Con el primer objeto clave | Que se leen en el inventario y que algunos «want to be typed». Dónde, no |
| **Lista de niveles** | Al abrir el segundo mundo | Que se puede ver lo que falta sin andar por el mapa |
| **Remixes** | Al abrirse el primero | Que están dentro del mismo nivel y dan su estrella |

No hacen falta para las almas, calcar ni las 6 teclas (ya se explican en la canción) ni para el danmaku (ya tiene su ayuda al entrar y al primer golpe).

- Cada texto se comprueba en su caja con captura (`-tutorial <hoja> -tutorial-set <n>`), con las teclas de mando incluidas.
- `gaster_door`, el dibujo que acompaña a las tiendas, vale para las cuatro: los nodos no cambian.

## 13. Lo que falta que elija él

**Nada que bloquee: dio la salida el 24/12.** Aprobó las maquetas que quedaban (1, 11 y 14) y, para la visión de Freeplay, mis cuatro: Godrays, Heatwave, Chaos y Zavodila.

- Textos de ejemplo que él ajustará después: el rodillo de los créditos y las cuatro cartas de Raymond (10.1), la caída (3.5) y las preguntas y las 8 canciones de Tetoling (4.4). Se programan como están aquí.

## 14. Maquetas

En `.claude/super-plan/maquetas/` (local), cada una con el script que la hace. Si cambia algo, se rehace la maqueta antes de programar. Él respondió el 24/12: rechazó la 10 y pidió rehacer las que dicen «rehecha»; a las demás no les puso pegas y se dan por buenas.

| Nº | Qué enseña | Sección | Estado |
|---|---|---|---|
| 01 | Spell card de la jefa, en movimiento | 2.1 | **Aprobada** |
| 02 | Bomba de Reimu y de Marisa, en movimiento | 2.1 | **Aprobada**: con retrato y nombre |
| 03 | Las estrellas de vida: la última cuenta como 0 | 2.3 | Vale |
| 04 | `raymond1`: el spam, el campo de fuerza, la vuelta de la música y lo que pasa sin star power | 2.4 | Vale |
| 05 y 05b | CHANGE CHARACTER en la pausa contra Raymond, y Reimu bloqueada | 2.5 y 2.6 | Vale |
| 06 | Tienda de Gaster | 4.1 | Vale; ahora sin PRAY hasta la primera maldición |
| 07 | Tienda de Femme | 4.5 | Vale; lo mismo |
| 08 y 08b | Tienda de Tetoling, y sus dibujos antes y después | 4.1 | **Aprobada** en el vídeo de la 21 |
| 09 | Tienda de Spongephanes, en su puesto del caballete | 4.1 | **Aprobada** en el vídeo de la 21 |
| 10 | Las entradas en el mapa | 4 | **Rechazada**: se quedan como hoy |
| 11 | Quién quita cada maldición | 4.3.1 | **Aprobada** |
| 12 | El quiz de Tetoling | 4.4 | Vale; con los dibujos nuevos |
| 13 | Las dos canciones de los duelos | 4.6 | Vale |
| 14 | El esquema de relaciones | 4 | **Aprobada** |
| 15 | Los créditos nuevos | 10.1 | **Aprobada**: la canción entera, niveles sin HUD en el orden de los mundos, fondo rojo y carta de Raymond. Dos vídeos: un final malo, entero y con «???» (`15_creditos.mp4`), y el tramo final del bueno (`15b_creditos_final_bueno.mp4`) |
| 16 | Mecánicas: lo de hoy y lo que hay en los mods | 9.1 | **Respondida** |
| 17 | Mecánicas simplificadas como los iconos de las barras | 9.1 | **Respondida** |
| 18 | Lo elegido de la 16, ya adaptado | 9.1 | **Respondida**: en el pisotón, el monstruo |
| 19 | Lo que quedaba sin decidir | 9.1 | **Respondida**: B en canto y vidas; lo demás, como hoy |
| 20 | La caída del puente de W12, por viñetas y en vídeo | 3.5 | **Aprobada** |
| 21 | Las cuatro tiendas en vídeo, con su música y sus voces | 4, 5.2 | **Aprobada**, con las animaciones de Femme en bucle (4.5) y Tetoling cambiando una vez por cuadro |
| 22 | Capturas para elegir la visión de Freeplay | 10.4 | **Aprobadas** mis cuatro |

La música va aparte: `15_musica_raymond.html`, `16_musica_hero_of_ice.html` (5.1) y `17_musica_tiendas.html` (5.2), **las tres respondidas**, en `.claude/super-plan/`.

## 15. Avance

| Bloque | Estado |
|---|---|
| 1. Arreglos sueltos, filtros del mapa y Unbeatable | **Hecho y probado** con el bot y capturas. El sonido de Heatwave no se ha podido reproducir: se cierran los dos caminos por los que podía pasar |
| 2. Danmaku: spell cards, sonidos y batallas de Raymond | **Hecho y probado** con capturas: bombas, las dos batallas, la pausa y la derrota |
| 3. Raymond: charlas, música y caída del puente | **Hecho y probado** con capturas; lo revisa él |
| 4. Las cuatro tiendas, precios y rezos | **Hecho y probado** con capturas (`docs/specs/shops.md`) |
| 5. Swing's Hell Tequilla y Pool-Parti | **Hecho y probado** con el bot y capturas, también con scroll abajo, carta morada, sin shaders y en calidad baja. De Tequilla no hay vídeo público: comparada con el código de su mod |
| 6. Duelos y quiz de Tetoling | **Hecho y probado** con capturas: ganar el duelo de Femme, perder el de Spongephanes, el quiz entero y la vuelta a la tienda |
| 7. 6 teclas en las cuatro canciones nuevas | **Hecho y probado** con capturas: las cuatro, y Miku también con scroll abajo y carta morada |
| 8. Barras de Whitty y dibujos de mecánicas | **Hecho y probado** con capturas |
| 9. Créditos, menú principal y visiones | **Hecho y probado** (`docs/specs/credits.md`); las 18 visiones, generadas con `tools/build_menu_art.py --visions` |
| 10. Objeto glitcheado y tutoriales | **Hecho y probado**: las dieciséis hojas, capturadas; caben todas |
| 11. Evaluar sinergias y UX | **Hecho**: `docs/AUDITORIA_SINERGIAS.md` y `docs/AUDITORIA_UX.md`. Los fallos, arreglados; lo demás, decidido por él el 25/12 y programado |
| 11c. Una maldición se va al ganar tres canciones con ella (pedido el 25/12) | Hecho el 25/12 y **quitado el 26/12**: ahora, con una ofrenda (`docs/specs/curses.md`) |
| 11d. Truenos en W14 (pedido el 25/12) | **Hecho y probado** con capturas (`docs/specs/overworld-map.md`) |
| 11b. Mapa, pistas y eventos (añadido el 25/12) | Programados y probados con capturas (el aspecto del mapa, aprobado por él): `docs/specs/world-map.md` y `docs/specs/map-events.md` |
| 12. Pruebas finales, release y commit | **Hechas**: release del 25/12 (01:55), abierta en portada, mapa, W14 y Swing's Hell Tequilla. El commit lo hace él |
