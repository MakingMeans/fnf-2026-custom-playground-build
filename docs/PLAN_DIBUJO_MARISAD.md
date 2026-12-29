# Plan: la función de MariSAD (W14)

> Estado: **aprobado por él el 28/12/2026 y programado**. Cómo funciona y cómo se prueba: `docs/specs/drawing-show.md`.
> Maquetas y música: `.claude/maquetas-dibujo/maquetas.html` (local; se rehacen con `teatro.py`, `evento.py`, `musica.py` y `pagina.py`, al lado). Los números salen de `persona.py` y `desafio.py`.
> La primera versión (pasillo, nodo y dibujos colgados) está en `.claude/maquetas-dibujo/v1/`, solo como recuerdo.

## 1. Lo que ha decidido (28/12/2026)

| Tema | Decisión suya |
|---|---|
| Qué es | Otro encuentro con Raymond y MariSAD: atrapan a BF en una cápsula que absorbe su Star Power, porque MariSAD no vale para correr, ni para el danmaku, ni para pegarse, pero **se le da bien dibujar** |
| Desafío | **Todos** los dibujos de la mecánica, seguidos, con un **90 % o más** en cada uno |
| Dónde | **No es un nodo, es un evento** en el camino entre Ballistic y Mesmerizer |
| Cómo empieza | MariSAD (su dibujo del mapa, recoloreado) cae del cielo, dice que tiene una sorpresa y le hace moverse: izquierda, abajo, un poco arriba, un poco al frente. **Le cae un rayo** y se despierta en la cápsula |
| Cápsula | La B, el tubo de cristal |
| Por fallo | **40** estrellas menos en el contador |
| Al llegar a cero | Raymond llama a **Buggy**, que ataca a BF **con sus sprites de Super Mario World**, y sale **el mismo final que al perder Star Gamble** |
| Repetir | **Desde el principio**, y ellas comentan que ya lo está reintentando |
| Dibujos | **No decoran el castillo**, porque no son pixel y desentonan: solo salen al dibujar |
| Quién absorbe | **Buggy**: es la única IA capaz de succionar Star Power, y la máquina funciona con su poder. Se tiene que ver, y la cuerda, **bien unida a la cápsula**, sin huecos |
| Música | Antes de empezar, la del hub de *Power Star Archives*; dibujando, *CACO_PHONY* (él, 29/12; antes, *Suwa Foughten Field*) |
| Mover a BF en las órdenes | El jugador, con las flechas |
| La abuela | Solo aquí, la última |
| Los tres dibujos viejos que iban justos | Más nítidos en la hoja (**ya hecho**) |
| Sala | El castillo es **un escenario, con público**, y **música épica** de la que ya hay a mano |

Con el rayo, el pasillo de la primera idea desaparece: BF se despierta directamente en la sala.

## 2. Cómo va

1. **En el mapa.** Al andar de Ballistic a Mesmerizer, BF se para a mitad de camino y MariSAD cae del cielo. Las cuatro órdenes, y el rayo de la tormenta de W14 (`MapStorm`).
2. **El teatro.** Se encienden los focos y MariSAD presenta la función. De la cápsula sale una cuerda que se pierde en lo oscuro. Raymond aparece de golpe y se ilumina el otro extremo: **la boca de Buggy**.
   La sala ocupa todo el ancho: Buggy a la izquierda, la cápsula a su lado, el centro libre para la hoja y ellas a la derecha.
3. **Los 38 dibujos**, en cuatro actos, de fácil a difícil. La hoja aparece para dibujar y se va. El público salta con cada 90 %. Con cada fallo, 40 estrellas salen de la cápsula, van por la cuerda y **Buggy se las traga**; si no hay fallo, tira de la cuerda con la boca abierta y no le llega nada.
4. **Si llega a cero**: «Buggy! Dessert!», se apagan los focos, suelta la cuerda, abre la boca del todo y va a por la cápsula. Final `ending4`, igual que en Star Gamble, y BF vuelve al mapa antes del evento.
5. **Si los acaba**: Buggy no puede con tanto Star Power, lo suelta todo y la cápsula revienta. BF vuelve al mapa, el camino queda libre y no se repite.

**Qué ha hecho MariSAD cuando se llega** (comprobado con `tools/world_graph.py`): a W14 solo se entra por Cataclysm, imposible sin el interruptor negro. Así que **siempre** ha perdido la carrera de Hakurei II y la pelea.
The Uprising puede no estar hecho: la frase de las carreras cambia. Lo del danmaku son sus cartas de la pelea. Y **puede no haber visto nunca a Buggy** (sale en W12): por eso Raymond lo presenta siempre, con una frase u otra.

## 3. De dónde sale cada pieza

| Pieza | De dónde |
|---|---|
| Buggy (sano y podrido, tres posturas de cada uno) | **El de `assets/videos/poststargamble.mp4`, recuperado tal cual y con los retoques justos** (él, 28/12): dientes, hilos de la boca, ojo, emblema, bordes y contorno, repasados mirando el vídeo (`buggy_px.py`, sobre las etiquetas de `recuperar/`). El vídeo es del mod de Petrifying Plumbers (`power-star-archives`), que no trae el dibujo suelto. Sano mientras bebe; podrido cuando ataca. En el vídeo, sano solo sale con la boca cerrada: las otras dos son las podridas con los colores de sano y sin agujeros |
| Público (Toads y Koopas de cuatro colores, dos posturas) | **De las dos hojas que pasó él** (28/12), en `art/platform_source/smw_publico/`: Koopas de Super Mario World, píxel a píxel, y Toads de GlacialSiren484, de frente y con la mano en alto (`publico_px.py`). La de Toads llegó encogida y comprimida por el chat: los píxeles se dedujeron (`recuperar/toads.py`) y se repasaron a mano. Con el archivo original (1536 px de ancho) saldrían exactos. En los créditos: GlacialSiren484 pide que se le cite |
| Telón y butacas | Dibujados en `publico_px.py`, con la forma y los colores del teatro del vídeo |
| MariSAD y Raymond, en el mapa y en la sala | Las dos hojas limpias de Hartflip0218 que pasó él el 28/12 (`art/platform_source/hartflip/`), recoloreadas por `tools/recolor_hartflip.py`: MariSAD con sus cinco trajes, y Raymond |
| Muro y suelo | Los del castillo de las plataformas |
| Cuerda y boquilla de la cápsula | La cuerda, dibujada por código con los colores de la del motor de The Uprising; la boquilla es ese motor |
| Focos | Dibujados por código, con los colores del vídeo |
| MariSAD en el mapa | Fila de Marisa de `art/platform_source/smw_reimu_marisa.png`, en los **cinco trajes** que se eligen en el primer encuentro |
| Rayo y truenos | `MapStorm`, los de W14 |
| Risa de Buggy | `star-gamble/laugh.ogg` |

**Sonido del público:** no he encontrado ninguno a mano (ni aplausos ni gritos). Iría solo con el movimiento, o con las palmas de `w9/clap.ogg`.

## 4. Los números

### Cuánto dura

- **Tiempo por hoja: el de cada dibujo**, un 20 % más de lo que tarda en llegar al 90 % alguien que calca con cuidado, y nunca menos de 8 s.
- **Suma: 12 min 40 s** como máximo; entregando antes con ESPACIO, unos 10 u 11 en total. Al perder se repite entero.

| Acto | Hojas | Tiempo | Cuáles (segundos) |
|---|---|---|---|
| 1 | 10 | 1:40 | ciervo_chibi 8, vbuck 8, id_card 9, lol 9, interview 10, number 10, carried_away_4 11, wifi_sakuya 11, office 12, valorant 12 |
| 2 | 10 | 2:34 | reimu 14, ciervo_saludo 14, 3_forms 15, carried_away_5 15, crima_again 15, gohei 16, sombrero_ojos 16, tele_abrazo 16, terraria 16, cirno 17 |
| 3 | 9 | 3:05 | best_movie 18, carried_away_3 19, classic 19, fatherson 20, standing 20, happy_crima 21, troll 22, circus 22, evolution 24 |
| 4 | 9 | 5:21 | kart 25, carried_away_2 31, platino 31, carried_away_1 32, kitasan 35, good_end 37, fernfern 38, fusion 40 y, la última, **la abuela, 52** |

### Si el 90 % es posible

**Sí, en los 38**, con pulso y sin prisa, y con el lápiz fino y el margen nuevo del 28/12. Medido con la misma cuenta del juego y personas simuladas; falta que lo pruebe una de verdad.

| Quién | Velocidad y temblor | Fallos de media en los 38 |
|---|---|---|
| Buen pulso | 260 px/s, 3,5 px | 0 |
| Normal | 290 px/s, 5 px | 1 |
| Regular | 300 px/s, 6,5 px | 5 |
| Torpe | 320 px/s, 9 px | 14 |

**Tres viejos iban justos** (`code_3_forms`, `code_crima_again` y `code_good_end`, de 85 a 93), porque en la hoja el negro tapaba parte del rojo que puntúa. Desde el 28/12 se ve su imagen original encogida, como en los `meme_` (`SHARP` en `tools/build_sketches.py`): ahora, entre 98 y 100 quien calca con cuidado y entre 94 y 98 alguien normal. El dibujo y los trazos no cambian.
Los que más se fallan no son los largos, sino los de **líneas rectas y gordas** (Reimu, Valorant, troll, LoL): ahí el temblor se nota más.

### Cuántos fallos aguanta, a 40 por fallo

| Estrellas | 110 | 150 | 200 | 226 | 256 | 300 | 350 | 386 | 437 |
|---|---|---|---|---|---|---|---|---|---|
| Pierde al fallo número | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 |
| *Lo pasa alguien regular* | 5 % | 15 % | 33 % | 55 % | 75 % | 89 % | 96 % | 99 % | 100 % |

Alguien normal lo pasa entre el 97 y el 100 % de las veces; alguien torpe, casi nunca. Los jugadores de prueba llegaron a Unbeatable con 226, 255 y 256 estrellas; el que lo explora todo, con 386.

## 5. Lo aprobado y lo que puse yo

**Suyo (28/12)**: las maquetas, tal cual, con los diálogos de ejemplo, que cambiará en `dialogos.bat`; y que las estrellas se pierden **solo en el contador**, no de verdad.

Lo que puse yo y él puede cambiar:

- **Salir** en la pausa: vuelve a Ballistic, como si no hubiera andado ese camino, y sin final.
- **Cartas, objetos y maldiciones no cuentan**, como en Star Gamble. Sin premio ni estrella: **siguen siendo 437** y ningún final cambia.
- **Mando**: un 50 % más de tiempo por hoja. Hay que medirlo al programarlo; si no basta, 80 % solo con mando. La tableta va como el ratón.

## 6. Diálogos de ejemplo (los cambia él)

Los que valen son los de `data/raymond/drawing.json`, que se editan en `dialogos.bat`; aquí quedan los de la maqueta. Las cortas del desafío salen encima de cada una, sin parar nada.

**En el mapa**

- MariSAD: Hey! Perfect timing! I got a surprise for ya, ze!
- MariSAD: But ya gotta stand in the right spot.
- MariSAD: To the left! / Down! More down! / Up a bit. / Now a bit forward...
- MariSAD: Perfect. Don't move.
- *(Rayo.)*

**En el teatro**

- MariSAD: Ladies and gentlemen! Tonight's surprise... YOU, ze!
- *(Raymond aparece de golpe.)*
- Raymond: I'll admit it. This is a good plan.
- MariSAD: Did ya hear that?! She said GOOD!
- Raymond: Don't get used to it.
- *(Se ilumina el otro extremo de la cuerda.)*
- Raymond: That's Buggy. The only one of us who can drink Star Power. *(si ya lo conoce: «You remember Buggy. He remembers you.»)*
- MariSAD: The capsule's just the cup, ze!

**Por qué dibujar**

- Raymond: We made a list. She can't outrun you.
- MariSAD: I let ya win! *(con dos carreras perdidas: «I let ya win! Twice!»)*
- Raymond: Her danmaku blew up in her face.
- MariSAD: It worked the first two times!
- Raymond: And in a fair fight, you jumped on her head. A lot.
- MariSAD: So she asked what I'm actually good at.
- MariSAD: I can draw, ze!
- Raymond: She can draw.
- MariSAD: I just never finish 'em. I get bored at the red parts.

**Las reglas**

- Raymond: Finish her drawings. All thirty-eight.
- Raymond: Anything under ninety percent, and Buggy takes a sip.
- Raymond *(voz lenta)*: Let's see what you are without your stars.

**Entre actos**

- 2: MariSAD: Act two! / Raymond: There are acts? / MariSAD: Four, ze.
- 3: MariSAD: Halfway! My hand hurts just from watchin'. / Raymond: You're sitting down.
- 4: MariSAD: Final act! I saved my best one for the end. / Raymond: Please don't say the grandmother. / MariSAD: THE GRANDMOTHER, ze!

**Mientras se dibuja**

- Fallo: Raymond: Sloppy. He loves it. · Raymond: That was an eye. I think. · MariSAD: Hey! I worked hard on half of that!
- Bien: MariSAD: Hey! That's better than mine! · MariSAD: So THAT'S what goes there! · Raymond: Hmm.
- Queda un fallo: Raymond: One more sip.

**Perder**

- Raymond: Empty. Not a drop.
- MariSAD: We won?! WE WON!
- Raymond: Empty stage. Buggy! Dessert!
- *(Buggy ataca y sale el final de Star Gamble.)*

**Volver a intentarlo** (según las veces)

- 2.ª, en el mapa: MariSAD: Oh! You're back! Same surprise, ze! · en el teatro: Raymond: Again? Buggy just ate.
- 3.ª y siguientes: MariSAD: Try number 3! Ya remember where to stand, ze? · Raymond: The audience knows it by heart.
- Ya no se repite «Por qué dibujar», solo las reglas en una línea.

**Ganar** (Buggy no puede más y la cápsula revienta)

- *(Buggy lo suelta todo.)*
- MariSAD: Buggy's FULL?! Buggy's never full, ze!
- Raymond: You had one good plan.
- MariSAD: Landlady, look! They're all done! I never seen 'em done!
- Raymond: ...Put them on the fridge.
- MariSAD: We have a FRIDGE?!
- *(Raymond se va: primero su dibujo, luego el cuadro.)*
- MariSAD: Gotta go practice hands. See ya, ze!
