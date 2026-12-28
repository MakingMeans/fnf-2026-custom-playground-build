# Plan de la noche del 28/12/2026

**Estado: hecho y en la release desde las 7:07 del 28/12.** Empezó a las 2:47, con todas las maquetas aprobadas y su sí. La auditoría del final (sección 11), también hecha: `PRUEBAS_NOCHE_2026-12-28.md`. Se levanta a las 10. Se hace entero: lo de aquí y lo de `history/BACKLOG.md`, «Apuntado el 28/12/2026». Sus palabras, tal cual, en su Word (`REVISION RELEASE DEF.docx`), debajo de cada canción.

## 1. Lo que ha decidido (28/12, por preguntas)

| Tema | Decisión |
|---|---|
| Misiones del Star Road | **Dos por canción** en los nodos 1 a 4: de 429 a **437 estrellas** |
| Mecánicas nuevas | A las dos que no tienen: **Yourself** (el espejo que se agrieta) y **Happy Ending** (las notas de dúo) |
| Fate - Gotta Go | **6** mientras solo se ve Fate; **8** cuando ya se sabe que son dos |
| Otras dificultades | Flowering Night 9 → **10**, Winter Horrorland 4 → **5**, Yourself 2 → **4**. Dad Battle se queda en 8 |

| Dificultad de cada mundo | **En los dos sitios**, lista de niveles y mapa (maquetas 1A y 1B), siempre que no tape ni descoloque nada: mirar sobre todo la lista entera de W1 |
| Notas de dúo de Happy Ending | **Doradas enteras** (maqueta 5B) |
| Primera vez de cada mecánica | **Un cuadro que la explica**, con su nombre y su dibujo (maqueta 6B) |
| Pistas de los tenderos | Sí, nuevas para los secretos nuevos |

**Aprobadas todas** (él, 28/12): 1 (con su condición), 2 (ofrenda), 3 (Fate y Gotta Go), 4 (espejo), 5B, 6B, 8 (cámara en los bordes), 10 (MariSAD sin borde) y, de la 7 y la 9, los cinco trajes con la piel de Raymond.

Maquetas: `.claude/maquetas-noche-28-12/` (local); se rehacen con `.claude/tmp_n/maquetas28.py`, `trajes.py` y `camara28.py`.

## 2. Flowering Night (W2X, `TouhouStage`, `SakuyaNotes`)

1. **Cuchillos hacia BF** cuando se toca una flecha de cuchillo y esquiva: que vuelen hacia él y pasen de largo. El dibujo del cuchillo y su vuelo ya existen (`SakuyaNotes.place` y `fly`, los del tiempo parado).
   Las notas de cuchillo son las mismas en las cuatro canciones de Sakuya: ponerlo en las cuatro.
2. **Sakuya los lanza**: ni su atlas (`Sakuya.xml`) ni el de la vieja (`Sakyua.xml`) traen animación de lanzar, solo idle y las cuatro de canto. Usar una de canto, la que más parezca un lanzamiento (verlas antes).
3. **El parón de la mitad** (evento `Invert`, de 1:17 a 1:39): con el efecto visual del tiempo parado de los relojes, el de JoJo («yoyos»). Solo lo visual: `SakuyaNotes.stop` además frena las flechas y coloca cuchillos, y aquí no.
   El mismo evento está en Night of Nights: mirar si también le va.
4. **Al reintentar suena el efecto de FNF Vanilla** (`gameOverEnd`, el de serie). La carpeta del mod solo trae `gameOver.ogg`, así que el suyo también caía en el de serie. Quitarlo o cambiarlo por uno de Touhou que ya tengamos; para las cuatro.

## 3. Star Road

**Dad Battle** (`ws-2`, lista salvo esto): el icono de BF, del revés. Causa vista: `AnimaniaStage` lo crea con `makeIcon(iconKeys[0], true)` y su dibujo ya mira a la izquierda. Sin voltear. Arregla también el de Winter Horrorland.

**Happy Ending** (`ws-3`, `HappyEndingStage`):
1. Quién canta: comparar, sección a sección, lo que suena en `Voices-Player.ogg` con quien se mueve. Zonas dudosas: las secciones de GF (0:20 a 0:26 y 0:46 a 0:56), las notas sueltas `GF Sing` (0:56 a 1:02) y las de los dos (`GFBF Character Sing`, desde 0:57). Separar las voces por su altura, y si el chart del mod
   ya está mal, corregirlo en el nuestro con el script del port, no a mano.
2. **GF, la de All-Stars** (primer acto, donde canta): `AllStars_Girlfriend_Assets_v2` de Mario's Madness (`gfplayable.json`: idle, las cuatro de canto, fallos y esquivar). Citarla en `CREDITS.md`.

**Winter Horrorland** (`ws-4`, `AnimaniaWinterStage`): BF abre la boca sin parar en su idle. Ver en qué momento y compararlo con el vídeo del mod (`tD5DOtezj0Q`, canción + 1,9 s). Si en el mod es igual, se le dice y se queda.

**Yourself** (`ws-1`, `YourselfStage`): el personaje de su imagen (`.claude/laminas/notas_28/yourself_bf.png`) se queda pegado toda la canción. Causa probable: es el cuarto reflejo (`yourself-mirrorbg`), que copia a Look-Alike con `copyClones` pidiendo `<pose>-alt`; en la segunda parte las poses acaban en
`-phase2`, él no tiene esas y `copyAnim` no hace nada. Comprobar también si en el mod sigue en pantalla todo ese tiempo.

**Fate** (`ws-5`, `FateStage`), comparada con vídeo del mod segundo a segundo:
1. El glitch del principio no se ve como en el mod.
2. En los cinco tajos (1:50 a 2:07) se ve a BF esquivar, pero no el ataque. El código pide `hey` al rival solo si la tiene, y la tiene `fate-lordx2`: ver quién es el rival en ese momento y qué lo tapa o lo corta.

**Gotta Go** (`GottaGoStage`): el mismo problema con su glitch. Lo demás, bien.

**Game over de Fate, Gotta Go, Yourself y Hellbent**: iguales que los del mod original; compararlos con vídeo, con reintentar incluido.

### El secreto de las dos canciones

- Hasta llegar una vez a Gotta Go, **todo enseña solo Fate**, con dificultad 6: el menú previo, el cartel del nodo, la lista de niveles y el mapa. Ojo con lo que lo destripa: el nombre del nodo («Fate - Gotta Go»), la misión «Finish both songs with 10 misses or fewer», la duración y la portada, la EXP (la de Fate sola), la mecánica «Fake notes» si es de Gotta Go, la misión «Dodge every slash in Fate» (hasta entonces, «Dodge every slash»), las pistas de los
  tenderos y los logros. La misión se enseña como «???» hasta entonces.
- Se da por descubierto al salir el cuadro de Raymond, y se guarda en ese momento (vale aunque se cierre el juego). Desde ahí, como ahora: dos canciones y dificultad 8.
- **Raymond se acuerda** (`fate_troll` y nuevos, en `data/raymond/script.json`). Textos de ejemplo, que él revisará en `dialogos.bat`; su frase no se toca:
  - *Primera vez*, más larga, con un meme de Sonic y riéndose de Sonic.exe: «Oh hell nah! You aren't gonna avoid this one!» · «"I am God." That's what he says. A blue hedgehog with red eyes and a scratched CD.» · «I know what a god complex looks like. His is the cheap one.» ·
    «What was it he used to say? Gotta go...» · «...nowhere. You're staying.»
  - *Si la última vez cerró el juego ahí*: «You closed the game last time. On this exact screen. Cute.»
  - *Si perdió o se fue de Gotta Go*: «Back again? He told everyone he won, you know.»
  - *Si ya la ganó*: «You know the drill. Pretend to be surprised.»

### Misiones nuevas (en inglés, como las ve el jugador)

| Nodo | Misión 1 | Misión 2 |
|---|---|---|
| `ws-1` Yourself | «Don't crack the mirror» (ni un fallo ante el espejo) | Combo de 150 |
| `ws-2` Dad Battle | Acabar con más del 50 % de vida | «Hit almost every note of the solo» (cuántas, midiéndolo) |
| `ws-3` Happy Ending | «Never miss a duet note» | 95 % de precisión |
| `ws-4` Winter Horrorland | «Dodge and hit back every time» | Menos de 10 fallos |

Los topes se ajustan midiendo, sin que ninguna sea imposible con lo que la canción quita. Total nuevo: 437; cambiar los contadores, `worlds.md`, `DECISIONS.md`, los logros que cuenten estrellas y la página del mapa.

### Mecánicas nuevas

- **Yourself, el espejo**: mientras BF canta ante él (hasta el compás 191), cada fallo lo agrieta un poco más (imagen y sonido). Con siete grietas, siete años de mala suerte: las notas curan la mitad el resto de la canción. Las grietas, con piezas del propio mod; el espejo entero o roto ya tiene sus dibujos (`norm*`, `broken*`).
- **Happy Ending, el dúo**: las notas `GFBF Character Sing` curan el doble y, si se fallan, quitan el doble. **Doradas enteras** (maqueta 5B), también su cola, y que se siga viendo hacia dónde apuntan.
- Las dos, con su línea en el menú previo y mirando qué cartas y objetos les sirven (`card_use.py`).

## 4. W1X: Overhead (`x1-2`)

- El camino con Su Vecindad pasa a abrirlo **solo Overhead** (`unlockedBy`: de `*` a `x1-2`); se llega a Overhead desde la ciudad, saliendo de W10. El nodo, **rojo** (`mid_red`), por su secreto al Star Road.
- Comprobado el 28/12 en una copia con `tools/world_graph.py`: se llega a los 257 nodos, 300 partidas al azar acaban los 151 niveles y siempre hay vuelta atrás. Aparece una puerta más «que lleva a un sitio cerrado» (la tubería gris de W0 a W4), del mismo tipo que la de W6: no atrapa a nadie, se vuelve por ella. Verla bien antes de darla por buena.
- Actualizar `world-graph.md` (camino más corto al primer final), `worlds.md` y la página del mapa. Quien ya ganó Overhead conserva el camino.

## 5. W13: el camino a Hellbent sin el incendio

Si se entra a W13 por la estrella (Star Road) sin que haya pasado el incendio y se va hacia Hellbent, hoy dice lo mismo que por el camino normal (`world_fire`). Diálogo propio (`world_fire_isle`), más agresivo, que crea que está haciendo trampa. Ejemplo:
«Wait. How did you get in here?» · «The bridge is still up. I checked. Twice.» · «So either you found a hole in my map, or you're cheating.» · «And don't tell me it was a star. Nobody gets THAT many stars.» · «You want to skip my valley? Fine. Then nobody gets a valley.» (voz lenta).

## 6. Plataformas: para la sesión que las lleva

Encargo suyo: estas las corrige **la sesión «Físicas de SMW en las plataformas»** (`local_de998938-e1d4-4f49-96ae-7e5e0cfe1bef`), que ya conoce los niveles, no una nueva. **Al empezar el plan, mandárselas a ella.** Tampoco ahora: esperan al mismo aviso. Sus palabras, tal cual, en su Word (cada una en «Mapa y plataformas» de su mundo).

1. **Carreras contra MariSAD** (The Uprising y Hakurei II): más largas, más dinámicas y con todas las mecánicas (llaves y puertas, compuertas que se mueven al tocar todos los círculos, trampolines, agacharse, burbujas, inercias...). Que ella también las use, si se puede: que se sientan carreras de verdad.
2. **Pelea del Black Switch**: más vida, sonidos de Super Mario World y **ataques suyos, de Marisa, aparte de los que ya tiene**. Referencia: la pelea kaizo contra el Mario de SMB3 (`PLAN_MARISAD.md`, sección 5). Ni tan difícil ni tan fácil.
   Sonidos (él, 28/12): los de Super Mario World, de los originales que dejó en su carpeta de Descargas, «SNES - Super Mario World - Miscellaneous - Sound Effects» (`.wav`, solo lectura); y **sus ataques propios, con los sonidos que les corresponden en Touhou**.
   Después (él, 28/12): **cada ataque prestado, con su efecto de Mario** (las bolas de fuego, con el de tirar bolas de fuego), **más variedad de ataques** y el sitio de la pelea **un poquito más ancho** (hoy, 16 casillas en `wl`).
3. **Escenas**: sin errores visuales ni cosas sin sentido; revisarlas todas con capturas.
4. **Puente de World of Chaos**: Raymond lo rompe de un pisotón, y debajo no hay plataformas hasta muy abajo.

**Ya hecho por esa sesión, sin compilar ni ver en el juego** (él probó la versión anterior): el pisotón y el nivel `chaos` nuevo (todo el punto 4); del punto 2, diez pisotones, la seta que le cae encima y los sonidos de Super Mario World (faltan los ataques suyos y equilibrar); y la huida del incendio, más del doble de larga.
Faltan por pasar `check.py` con los últimos cambios: `uprising`, `hakurei`, `wl`, `cataclysm` y `chaos` tras su último retoque.

### Los niveles, uno a uno (él, 28/12)

**Los suyos no se tocan más**: W1, W2, W4, W5, W8, W9 y W10, los que llevan `edited`. Ni un arreglo pequeño: si se ve un fallo, se le apunta. Hay copia del 28/12 en `.claude/lineas/copias/niveles_suyos_28-12/`; al empezar, otra copia (puede haberlos cambiado) y, al acabar, comprobar que son idénticos byte a byte.

**Los nuestros, otra revisión a fondo**: The Uprising (W1X), Cataclysm (W2X), World of Chaos (W3X), Hakurei II y el Black Switch (Lost World). Que sean **dinámicos, divertidos y fluidos de jugar con los controles**, con referencias de Celeste, Super Mario World y otros, pero con lo propio nuestro (sus reglas de `specs/platforming.md` mandan).

1. **Mirar antes de tocar**: vídeos de niveles enteros de Celeste, de Super Mario World y de algún hack suyo, apuntando qué los hace fluidos (cómo se enseña una pieza, cuánto se espera, dónde se corre, dónde se respira). Inspirarse, nunca copiar una sala.
2. **Jugarlos y medirlos**, sala a sala, con las partidas grabadas y vídeo: segundos parado esperando algo, veces que se pierde la carrera, saltos a ciegas (BF va centrado: lo que viene se tiene que ver a tiempo), tiempo entre puntos de control y salas que repiten la misma idea.
3. **Lo que tiene que cumplir cada sala**: enseña una cosa, la usa en serio y le da una vuelta; se puede pasar sin parar cuando ya se conoce; quien lleva velocidad tiene premio (un camino más rápido); morir devuelve cerca; y dos salas seguidas no piden lo mismo.
4. **Mezclar las piezas**, no ponerlas en fila: burbuja a nube, bloque de inercia a muelle de pared, pluma entre pilares, llave que se lleva corriendo...
5. Después, `check.py` entero, los jugadores de prueba y capturas de todo el nivel.

### La primera vez que se ve cada mecánica (él, 28/12)

Que la primera vez que sale una pluma, una burbuja, un bloque de inercia, etc., haya **un texto corto que la explique o, al menos, los controles**. La base ya existe (`PlatformPrompts`: la tecla sobre la cabeza de BF, una vez por partida), y hoy explica la burbuja, la pluma, el bloque con flecha, las corrientes, la puerta y bajar por una plataforma (y el salto en la pared, solo donde el nivel lo marca). **Falta todo lo demás**:

| Pieza | Tecla | Texto de ejemplo (en inglés, él los corrige) |
|---|---|---|
| Bloque de inercia (`zip`) | Saltar | «Jump as it stops to fly off» |
| Cristal (salto extra) | Saltar | «Jump again in the air» |
| Nube azul y nube rosa | Saltar | «Jump as it rises» / «This one only holds once» |
| Salto en la pared | Saltar | «Kick off the wall» (hoy solo en W1: que salga en la primera pared que lo pida) |
| Agacharse en un hueco bajo | Abajo | «Duck» |
| Llave y puerta | | «Take the key to its door» |
| Círculos y compuerta | | «Touch them all to move the gate» |
| Suelo que cae o se rompe | | «Don't stand still» |
| Suelo que no se pisa dos veces | | «Never step on it twice» |
| Bloques que van con la música | | «They swap with the beat» |
| Pilares y bloques con cara | | «It shakes before it drops» |
| Muelle de pared | Correr | «Run into it» |

- **Como la maqueta 6B** (él, 28/12): un cuadro abajo, con el nombre de la pieza, su dibujo, una frase y las teclas. Se va solo. Que no tape a BF ni por dónde se cae: si lo que viene está abajo, el cuadro va arriba.
- Sale **al acercarse a la primera de cada una**, en el nivel que sea, y se va al usarla bien (no solo al pasar al lado). Sin parar el juego ni tapar lo que viene. Si se cae tres veces en ella, vuelve a salir.
- Se decide por la pieza que hay cerca, **sin escribir nada en los niveles**: así funciona también en los suyos sin tocarlos.
- La lista entera, también en la pausa. Los textos, en un JSON, para que salgan en `dialogos.bat` (sección 7).

**El trueno de Super Mario World en W14** (él, 28/12: «si es que no lo está utilizando ya»): ya se usa, es uno de los tres truenos cercanos (`thunder_near1`), que salen al azar. No hay nada que hacer, salvo que lo quiera siempre.

### La cámara en los bordes (él, 28/12)

«La cámara funciona perfecto, está bien centrada», pero al empezar un nivel más de media pantalla es tierra: BF sale en la columna 3, con cuatro o cinco filas macizas debajo, y la vista no se para en los límites. **Solo cambia cerca de los bordes**; en el resto del nivel BF sigue en el centro exacto, como hasta ahora (su regla del 26/12). Maqueta 8:

- **Abajo**: la vista se para cuando ya se ven **tres filas de suelo macizo**. Cuenta lo que hay de verdad en esas columnas, no el fondo del archivo: si debajo hay un hueco, un túnel o un precipicio, se ve como hoy, que hay que saber dónde se cae.
- **A los lados**: con **dos columnas de la pared** del límite. **Arriba**, dos filas del techo del nivel.
- **Que no se note el cambio**: al alejarse del borde vuelve al centro poco a poco, sin tirones ni saltos al pasar por una esquina. El tope se calcula una vez por nivel y se suaviza a lo ancho; `reset` sale ya en su sitio.
- Nunca puede dejar a BF a menos de cinco casillas del borde hacia el que va, ni tapar lo siguiente que tiene que pisar.
- **Sus siete niveles no se tocan**: es la cámara, no el nivel. Repasar todos con `camera.py` (hay que enseñarle la regla nueva) y con capturas del principio y del final de cada uno, y las escenas de Raymond, que mueven la vista (`hold`, `holdFeet`).
- Al acabar, `specs/platforming.md` («La cámara») y la regla de `CLAUDE.md` tienen que decir lo mismo.

### MariSAD: su traje y su carácter (él, 28/12)

Dónde se la puede ver por primera vez, comprobado en el grafo el 28/12 (`.claude/tmp_n/marisad_orden.py`): **The Uprising**, lo normal, porque es la entrada a W4 y W5; o **Hakurei II**, si se va por el Star Road (Overhead con todas sus estrellas, Happy Ending, Winter Horrorland, Fate con las suyas, Hellbent, Broken Reality y la Lost World). El **Black Switch, nunca**: está detrás de Hakurei II.
**Si el primer encuentro es en Hakurei II, Raymond lo comenta** (él, 28/12: «es raro que se vayan a conocer en este lugar. Pienso que sería en otro lado. Algo así»). Borrador: «Huh. You two haven't met yet?» · «That's weird. I had it all planned. There was a castle. And an entrance!» · «You weren't supposed to meet her HERE.»

**1. El jugador le elige el traje.** En el primer encuentro, el que toque primero (The Uprising o Hakurei II):

1. Raymond aparece, BF frena y ella explica lo que ya cuenta hoy: que es una IA y que está en entrenamiento.
2. Le da al jugador «el lujo» de elegir: **negro (el original), blanco, verde, morado o azul oscuro** (este, del mismo tono que el del danmaku), con el dibujo de los cinco y el corazón.
3. Raymond pregunta si está seguro (YES / NO, con el corazón en NO; con NO se vuelve a elegir). Con YES **se queda para toda la partida**.
4. Cae MariSAD ya con ese traje.

- Colores: hechos y vistos en las maquetas 7 y 9 (`.claude/tmp_n/trajes.py` y `pieles.py`, que tiene los cinco): cambia la tela del vestido y del sombrero; pelo, piel, contorno, delantal y objetos, iguales. Pasarlos a `tools/build_platform_art.py`, en sus dos hojas (`marisa` y `marisad`) y en la cabeza del marcador. El traje rojo de la flor de fuego y la quemada, los de ahora.
- **La piel**: la suya es más anaranjada, `(248,192,160)` y `(208,136,96)`, que la de Raymond, `(248,208,184)` y `(212,150,130)`; son del mismo autor y de la misma hoja, pero a Raymond se la aclaramos nosotros. Él quiso verlas juntas (maqueta 9). **Elegida la de Raymond** (él, 28/12). Vale para las dos hojas y la cabeza del marcador; la quemada, igual.
- **Fuera el borde azul** (él, 28/12: «ese bordeado no me gusta, eliminarlo por completo si es posible»), en ella y en lo que tira (huevo, calabaza, llave y bola). Lo puse yo (`outline`, en `build_platform_art.marisad`) porque su vestido negro se perdía en el cielo negro del Black Switch. Maqueta 10 (`.claude/tmp_n/borde.py`), sobre ese cielo: sin él se la distingue con los cinco trajes. Al quitarlo, cada dibujo mide un píxel menos por lado: revisar dónde apoya los pies y dónde lleva las cosas.
- Se guarda en la partida (y se va con RESET). Quien ya la conocía sin haber elegido, elige en el siguiente encuentro. Sin nada guardado, el negro. En las pruebas, una opción para fijarlo.
- La Marisa jugable del danmaku no cambia: es otra.

**2. El chiste del nombre.** Al presentarse dice que es una Marisa triste, y sale **la imagen que mandó él** (`.claude/laminas/notas_28/marisad_llora.png`); acto seguido se ve que es todo lo contrario. La imagen vuelve **de vez en cuando**, como gag: por ejemplo, al perder una carrera o al caer vencida, pero no siempre. Tal cual, en un cuadro, sin redibujarla; apuntar en `CREDITS.md` que la imagen la puso él y su origen si se confirma.

**3. Su carácter: el de la Marisa de verdad.** Súper alegre y retadora; le encanta fastidiar al jugador. Lo mirado el 28/12 ([Wikiquote](https://en.wikiquote.org/wiki/Touhou_Project), [MyAnimeList](https://myanimelist.net/character/5458)) y cómo habla ya en nuestros danmakus:
- Directa, frases cortas, coloquial: «ya», «ain't», «kinda», sin la g final (*practicin'*), y un «ze» de vez en cuando, no en cada frase.
- «Coge prestado» sin devolver, y lo cuenta como un favor. Lo suyo es lo vistoso y la potencia.
- Ha llegado a fuerza de trabajo, y eso le importa: entrena más que nadie, pero **no lo reconoce** (se le escapa).
- Pica, no humilla: se ríe contigo. Perder no la hunde: pide la revancha y le pone una excusa.
- No es dulce, ni educada, ni triste, ni cruel, ni habla como Raymond.

**4. Con quién habla.** Con **Raymond**, sin miedo: le discute, le coge cosas y la trata como a una casera; Raymond, entre harta y orgullosa. Con el **jugador**, lleva la cuenta: en la pelea del Black Switch se tiene que notar **que le escuecen sus derrotas y las ganas que tiene de ponerlo por fin en su sitio**, con sus números de verdad (carreras ganadas y perdidas, veces que él ha caído ahí). También durante la pelea y al reintentar: frases sueltas, cortas, que no tapen.

**5. Textos.** `race_challenge` y `race_lost` los revisó él: **no se tocan**. Los demás de `marisa.json` y los de Raymond de `castles.json` (`engine_race`, `engine_race_again`, `engine_order`) no están revisados y se rehacen con esto. Borradores en inglés; los corrige él en `dialogos.bat`, con su contexto:
- *Raymond, al darle a elegir*: «She's an AI. I'm still training her.» · «She doesn't have a dress yet. You can pick one. See? I can be nice.» · «That one? You're stuck with it until the end. Sure?»
- *Se presenta*: «Name's MariSAD! It's like Marisa, but sad.» · (la imagen) · «...Pfft, just kiddin'! I ain't been sad a day in my life, ze!» · «Well, I've only been alive for three days.»
- *Con Raymond*: «Hey, landlady! I borrowed your remote.» · «That's not how borrowing works.» · «I'll give it back when I die!»
- *Segundo encuentro*: «You again! I've been practicin'.» · «N-not that I needed to. I just had a free night.»
- *Pelea, si nunca le ha ganado ella*: «Ya beat me at the castle. Ya beat me at the shrine.» · «I ain't mad! I just wrote it down. Twice. In red.» · «Today I'm puttin' ya in your place, ze!»
- *Pelea, si le ganó alguna*: «{N} races, and I won {M}. I counted.» · «Now let's see how ya do when the finish line hits back!»
- *Al reintentar*: «Back already? I didn't even finish my mushroom.» · «That's {N} for me. Want me to go easy? ...Too bad!»
- *Vencida*: «...Okay. That one was practice.» · (la imagen, a veces) · «Best two outta three? Hey! Where are ya goin'?!»

## 7. Todos los diálogos, en `dialogos.bat`

Pedido suyo (28/12): que pueda **editar, auditar y revisar desde ahí todos los diálogos**, también los nuevos desde que se hizo la página, y que **los que ya revisó o creó sigan intactos**. Única excepción: los de las almas que dejaron de valer al cambiarlas de sitio.

**Cómo está hoy** (mirado el 28/12, sin tocar nada): 701 escenas, 217 revisadas por él y 484 sin revisar (la página ya las separa con su filtro). `--comprobar` sale bien, y ya trae MariSAD, los tres sucesos de castillo, Fate, los avisos de Rot for Clout y los diálogos nuevos de los catorce danmakus. Falta:

1. **29 escenas (112 frases) salen, pero solo para leer**, porque están escritas en el código o en páginas: las 21 de los tutoriales del mapa, `CherryHand`, `DressCode`, `CardboardSet`, la voz del alma que se corta (`SoulTalkSubState`), `NoticeState`, `TaskKiller`, `shop.html` y `arg.html`. Pasarlas a JSON (o dejar que la página cambie esos dos HTML sin tocar sus protecciones) para que se puedan editar.
2. **Frases que hablan y no salen en la página**, vistas en el código: la escena de Reimu en Hakurei II (`HakureiStage`), el reto de Spongephanes (`PhanesSkin`), el examen de Tetoling (`TetoQuizState`), lo que Raymond escribe en sus archivos (`backend/Raymond`), su «Offer it an item to lift it» (`RaymondState`), «This task is being used by 4 other programs» (`RaymondFinaleState`),
   el final de sus créditos (`RaymondCreditsState`), las mentiras y preguntas de W13 y W14 (`W13Extras`, `W14Extras`), los cuadros del interruptor de las plataformas (`PlatformState`) y los de encontrar notas y objetos (`ItemGetSubState`, `InventorySubState`, `PreSongSubState`). Repasar la lista entera, no solo esta.
   Las frases que ya venían escritas en un mod (Fatality, Fleetway, Triple Trouble, NCD...) son del mod: se quedan. Descripciones de cartas, objetos y logros no son diálogos: preguntarle si también las quiere ahí.
3. **Los nuevos de esta noche** (Gotta Go, W13 hacia Hellbent, lo que diga MariSAD), con su contexto en `tools/dialogos/contexto.py` desde el primer momento.
4. **Red de seguridad para lo suyo**: antes de empezar, copia de todos los textos y de `REVISION_DIALOGOS.json`; al acabar, comparar las 217 revisadas una a una. Y que `--comprobar` avise si una revisada ha cambiado fuera de la página. Hoy hay dos así, las dos por una errata corregida: `script/after` («something in it that...» → «something in that...») y `script/castle_2` («the shit of everyone» → «the shit out of everyone»). Decírselo.

**Las almas que se movieron** (27/12: de Weathergirl, Your Reality y Machine Love a Found You, Your Demise y Tetoris). Las seis notas, releídas en su sitio de ahora:

- *Bondad* (Your Demise): vale, la chica del piano sigue siendo Monika. *Perseverancia*, *Valentía* y *Justicia* no se movieron.
- ***Paciencia* (Found You): no vale**, habla de esperar a que pare la lluvia de Weathergirl. Borrador, con el escondite: «I hid. I'm good at hiding! I thought if I stayed quiet, she'd get bored. She didn't even look for me. She sat outside the door and counted to ten. Over and over. For days! I was so tired. I said I give up, out loud. If you're reading this, don't hide here. GO!»
- ***Integridad* (Tetoris): encaja a medias**, la puerta que pregunta si eres humano era de Machine Love. Borrador: «The way out is at the top. I swear it's real! I climbed everything she dropped on me. The door up there asked if I was human. I said yes forty times. She told me to say no. Just once. There was no outside. It's HER door. Never tell her what she wants to hear.»
- Lo que contestan (`says`), que él revisó, no depende del sitio: **no se toca**. Tampoco los códigos. Él pidió que las notas no suenen a poema, sino a gente real con prisa por escapar.
- Poner al día la tabla de `HISTORIA.md` (sección 5b), que aún dice Weathergirl, y `souls.md`.

## 8. Mapa, dificultad por mundo, castillos y ofrendas (él, 28/12)

**El mapa de la M**: comprobado el 28/12 con todo abierto (capturas en `.claude/pruebas/m_todo` y `m_x`): salen los 20 mundos, la tubería naranja de W4 a W1X, la liana de Overhead y las seis estrellas del Star Road, y la ruta ya pasa por ellas. Usa las reglas del mapa de verdad, así que lo de Overhead (sección 4) entrará solo. Solo falta:
- el recuadro del Star Road (`SR`) se sale un poco por la izquierda y el de W4 por la derecha: moverlos en `overworld_chart.json`;
- que el nodo 5 del Star Road diga solo «Fate» hasta descubrir la segunda (sección 3);
- `world-map.md` aún habla de once recuadros: son doce. Las pistas de los tenderos no dicen nada de los secretos nuevos (Crucify, Overhead, Terminated, el Star Road): **quiere pistas nuevas** (él, 28/12): en inglés, en `overworld_hints.json`, y las corrige él en `dialogos.bat`.

**La dificultad media de cada mundo** no sale en ningún sitio del juego. Se añade **en la lista de niveles y en el mapa** (maquetas 1A y 1B), con la barra de colores del menú previo y calculada sola con la dificultad de las canciones de sus nodos (sin remixes ni interruptores; Fate - Gotta Go cuenta lo que enseñe). Hoy: W1 3,2 · W2 3,4 · W3 4,3 · W4 5,3 · W5 5,5 · W6 4,2 · W7 5,4 · W8 4,0 · W9 4,1 · W10 5,1 · W11 4,7 · W12 7,0 · W13 6,7 · W14 8,2 · W1X 4,8 · W2X 6,6 · Star Road 4,0 · W3X 3,5 · Lost World 9,2.
Solo de mundos ya visitados; de los demás, nada.
**Su condición**: que no tape ni descoloque nada de lo que ya hay. En la lista va en la fila de las cabeceras, sin gastar línea: probarlo con capturas en los veinte mundos, con W1 (la lista más larga) y con los nombres más largos. Si en alguno estorba, buscarle otro sitio.

**Raymond, sobre el castillo que se acaba de ganar**: su charla sigue siendo la de **cuántos castillos se llevan** (`castle_1` a `castle_14`, revisadas por él: no se tocan) y dentro entra **una frase o dos del castillo en concreto**, según el mundo. Se juntan así: su primera frase, lo del castillo, y el resto. En `castle_2`, `4`, `6`, `7` y `8` va tras la segunda, para no cortarle la idea.
Claves nuevas `castle_at_world1` a `castle_at_world14` en `script.json`, con su contexto en `dialogos.bat`. Borradores, los corrige él:

| Mundo | Jefa y canción | Lo que dice |
|---|---|---|
| W1 | Suwako, No Party | «The frog goddess thinks that shrine is hers. I painted it on a Tuesday.» |
| W2 | Satori, Flintstone | «Satori read my mind once. She asked to be moved to another world.» |
| W3 | Cirno, Avulsion | «You beat Cirno. CIRNO. Do you want a diploma?» · «She's telling everyone she won, by the way.» |
| W4 | Rin, Paranoia | «The cat with the cart asked if she could keep you. I told her to get in line.» |
| W5 | Sakuya, Found You | «The maid stopped time to clean before you got there. You still left footprints.» |
| W6 | Youmu, Mondaylovania | «The girl with the two swords is scared of ghosts. She's HALF ghost. I didn't even write that.» |
| W7 | Alice, Silly Billy | «Alice makes her own dolls so she never has to be alone.» · «...What? Why are you looking at me like that?» |
| W8 | Nitori, Rempalago | «The kappa offered to fix your computer. I told her it's not broken. It's occupied.» |
| W9 | Aya, Terminated | «Aya took pictures of the whole fight. You're on the front page tomorrow. Bad angle.» |
| W10 | Sanae, SteamUnlocked | «That one says miracles are her job. So where was hers?» |
| W11 | Yuyuko, Bonetravaganza | «You're lucky the pink ghost had lunch first.» |
| W12 | Kaguya, Trick or Trouble | «The princess never leaves her room and hates visitors. ...I respect that.» |
| W13 | Utsuho, Let There Be Light | «You turned off a nuclear bird. In MY valley. Do you know how cold it's going to get in here?» |
| W14 | Remilia, Triple Trouble | «The little vampire says she saw your fate. She wouldn't tell me what it was. She just laughed.» |

**Las ofrendas contra las maldiciones** (`Curses`, `InventorySubState`):
- se pueden ofrecer también los **objetos únicos** (Sunky's Cereal, Cold Lasagna...). Con uno, **funciona siempre** (100 %);
- que quede claro que es único: marca en la lista, y en la pregunta, que no se vuelve a conseguir nunca. El corazón, en NO;
- con los corrientes, el fallo sube del 15 al **20 %** (`OFFER_FAIL`). Los textos ya sacan el número de ahí; añadirles lo de los únicos (pie de CURSES, pregunta, tutorial y `curses.md`, `items.md`).
- Comprobado: ningún logro ni camino pide tener un objeto único; los key items no están en la bolsa y siguen sin poder ofrecerse.

## 9. Orden de la noche

1. Mandar la sección 6 a la sesión de plataformas, que trabaja a la vez: sus niveles y arreglos entran en la misma release. Avisarla antes y después de cada compilación.
2. Lo rápido y seguro: iconos, reflejo de Yourself, dificultades, Fight or Flight, portadas, rocas de W0, salida de Raymond, sonido de reintentar, Overhead.
3. Lo que se compara con el original: Mario Sing, Cornered, Found You, Fate, Gotta Go, los cuatro game over, Winter Horrorland y las voces de Happy Ending.
4. Lo nuevo: cuchillos y parón de Flowering Night, secreto de las dos canciones, misiones, mecánicas y diálogo de W13.
5. Los fondos de los danmakus, según el escenario de cada personaje en Touhou; y la sección 8.
6. Los diálogos (sección 7), al final, cuando ya estén escritos los nuevos.
7. Pruebas (bot, capturas sin ventanas, tipos, grafo, sonidos), documentación, release y subrayar en su Word lo que ya esté.

Nada de esto toca su partida, y si tiene el juego abierto no se compila sobre `export/debug`.

## 10. Reparto de la noche (él: «que manejes esto en diferentes sesiones», «que verifiques bien» y «que tampoco te acabes la RAM»)

De 2:40 a 10:00. **Como mucho tres sesiones a la vez**, todas en esta carpeta, cada una con sus archivos:

| Sesión | Qué lleva | Sus archivos |
|---|---|---|
| **Principal** (esta) | Star Road y su secreto, misiones y mecánicas, Overhead, W13, mapa, dificultad por mundo, castillos de Raymond, ofrendas, fondos de los danmakus, diálogos (sección 7), documentación y la compilación final | `states/OverworldState`, `substates/*`, `backend/` (menos `platform/`), `YourselfStage`, `HappyEndingStage` (dúo), `data/raymond/script.json`, `overworlds/*.json` |
| **Plataformas** (`plataformas-fisicas`) | La sección 6 entera, con la cámara en los bordes y MariSAD | `source/**/platform/`, `PlatformState`, `data/platform/` (los cinco nuestros), `data/raymond/marisa.json` y `castles.json`, `build_platform_*.py` |
| **Canciones** (`revision-release`) | Lo que se compara con el original: Mario Sing, Cornered, Found You, Flowering Night, Fate, Gotta Go, los cuatro game over, Winter Horrorland, voces y GF de Happy Ending, Fight or Flight y portadas | Los escenarios de esas canciones, sus datos y sus scripts de port |

- **RAM** (libre: 1 a 1,7 GB): **un solo juego o compilador a la vez entre todas**, siempre por el candado (`ocultas.sh` y `aparte.sh` ya lo usan). Dos capturas a la vez solo con más de 1,5 GB libres. Compilar, solo la principal, cada hora u hora y media, con lo que las tres tengan listo; antes, comprobar los tipos.
- **Cada cosa, verificada** antes de darla por hecha: captura o vídeo mirado, no solo «compila». Lo que no se pueda ver, se dice.
- **Paradas de control**: 4:30, 6:00 y 7:00: qué está, qué falla y qué falta. **A las 7:00 no entra nada nuevo**; de 7:00 a 9:30, pruebas y release (dicho a él así). Si algo no llega, se deja como estaba y se apunta: mejor menos y bien.

## 10b. Añadido por él con la noche en marcha (28/12)

- **Ortografía de los diálogos que él ya ha revisado y editado**: repasarlos y **solo apuntar** los fallos de inglés, sin cambiar ninguno. La lista, en `docs/ORTOGRAFIA_DIALOGOS.md`, con lo que pone y lo que propongo; decide él.
- **OPTIONS, el idioma**: en vez de inglés y portugués, el inglés arriba y **un montón de idiomas cualesquiera**. Por defecto, inglés; si se intenta elegir otro, **Raymond no deja**, como con la pantalla completa (su cuadro, sus frases, y se queda en inglés). El menú, con el aspecto de siempre de Psych. Las frases, de ejemplo y en `dialogos.bat`. Con **una referencia a la polémica de Toby Fox** y las traducciones de sus juegos: que Raymond no es tan diferente de él (él, después).

## 10c. Más canciones frente a su mod (él, 28/12, antes de dormirse)

Compararlas con el mod original, también con vídeos de YouTube, como se hizo con Cornered y Heatwave: **sitio de los dibujos, game over, rendimiento y jugabilidad**. Las lleva `revision-release`, detrás de lo que ya tiene, en este orden:

1. **Broken Reality y You Are** (Friday Night Dustin'): rendimiento y jugabilidad, y comparadas con el mod.
2. **Akage** (`akage-reimagined`) y **Unbeatable**: otra revisión.
3. **Crossed Out**, **Crossed Out Nightmare** (su remix) y **Choma** (Indie Cross).
4. Las de **Pibby**: Suffering Siblings, Suffering Siblings V3 y No Hero (remix).
5. Si da tiempo, **las demás de Friday Night Dustin'**: Thermal Shock, Perseverance, Bonetravaganza, Kinemorto, Avulsion y The Uprising (Cornered y Heatwave ya se miraron).

Lo que se arregle antes de las 7:00 entra en la release; lo que venga después, en la compilación de después del beta testing (sección 11). Dificultades y charts, sin tocar; el chart de Cataclysm, tampoco.

## 11. Al final del todo: auditoría de beta testing (él, 28/12, ya con la noche en marcha)

«Cuando ya termines todo eso, empieza con una prueba de beta testing. De nuevo, en búsqueda de bugs, de flujos, de diferentes formas de pasarse el juego y demás. [...] hazte videos, etc. No importa la hora que sea, haces todo el beta testing al final.» Si le interrumpe en algo, él dirá que pare.

- **Después** de la release (sección 9, punto 7), nunca antes: con la release hecha, sobre la compilación de pruebas y sin tocar la suya.
- Como la de la noche del 26/12 (`PRUEBAS_NOCHE_2026-12-26.md`): jugadores de prueba (`backend/BetaTester`), vídeos con `tools/video/`, capturas, y además:
  - **formas distintas de pasarse el juego**: la ruta normal, por el Star Road, sin The Uprising (MariSAD en Hakurei II), con maldiciones y ofrendas de objetos únicos, con carta y sin carta, mirando siempre si hay donde quedarse atascado;
  - **todo lo nuevo de esta noche**, en su sitio y en momentos raros (cerrar a mitad, volver atrás, reintentar);
  - **flujos de menús**: del mapa a la canción, pausa, morir, volver, listas y ofrendas.
- Informe en `PRUEBAS_NOCHE_2026-12-28.md`: qué se probó, qué falló y se arregló, y qué tiene que decidir él. Lo que se arregle después de la release, apuntado aparte y con su propia compilación al final.
- Las dificultades y los textos no se tocan sin su sí.
