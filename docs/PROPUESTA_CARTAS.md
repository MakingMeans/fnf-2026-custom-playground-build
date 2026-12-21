# Cartas reformadas y flechas de bloque

> Estado: **programado el 20/12/2026** (lo que hay hoy, en `specs/cards.md`). Las cartas y los efectos de los bloques son **diseño del usuario**; los detalles que decidí yo, en `PLAN_SIGUIENTE.md` («Decidido por mí al programar»). Faltan los dibujos de la verde, la azul, la naranja y la café (maqueta 02b).

## 1. Las cartas (las suyas)

Cada carta **anula un tipo de mecánica y cobra algo a cambio**. Sustituyen a las de hoy y a las dos propuestas mías de este documento, que quedan descartadas.

| Carta | Anula | A cambio | Canciones de hoy donde actuaría |
|---|---|---|---|
| **Azul** J | El *health drain*: inmune | Acumular fallos reduce poco a poco lo que cura cada nota; con muchos, las notas dejan de curar | 16: Red Terror, Last Course, Triple Trouble, Cornered, Avulsion, Rempalago, Gospel, las tres de Pibby, Silly Billy, Night of Nights (Classic), Su Vecindad, Termination, y de otra forma Abandoned (agua) y Fight or Flight (miedo) |
| **Café** A | Los ataques que se esquivan con ESPACIO: se esquivan solos | La vida no puede pasar de la mitad de la barra, como en la fase final de Cornered | 8: Let There Be Light, Last Course, Perseverance, Trick or Trouble, Chaos, Crossed Out y su Nightmare, Termination. Dudosas: Broken Reality, Prey, Violent y Vivacious (usan ESPACIO para otra cosa) |
| **Morada** K | Las flechas no se mueven | Al acabar el jugador su turno, las teclas se bloquean: hay que machacar ESPACIO para volver a poder tocar las notas | Unas 16: Red Terror, Endless, Kinemorto, Heatwave, Sorry Missclick, OEEA, Broken Reality, Cornered, Silly Billy, Terminated, Paranoia, Power Hour... |
| **Roja** 10 | Las notas malas para el jugador: ni tocarlas ni dejarlas pasar hace nada | Los fallos de las notas normales quitan **el triple** | 23: Bad Day, Abandoned, las tres de Pibby, Dictator, Trick or Trouble, las dos Crossed Out, las de Touhou Funkin', Termination, Hakurei II, Your Demise, Epiphany... |
| **Verde** 9 | Los dibujos que distraen o tapan las notas: no salen | Cada nota cura **la mitad** | 10: Kinemorto, Trick or Trouble, Ghost Train, OEEA, Flintstone, Fatality, Bonetravaganza, Epiphany, Suffering Siblings V3, Paranoia |
| **Amarilla** 8 | Cuando la vida es un **contador**: cada golpe tiene un **50 %** de no quitar nada | Y un **5 %** de quitar el doble. Un sonido leve dice qué ha tocado | 7: Ursed, SteamUnlocked, Hakurei II, Prey, Mario Sing and Game Rythm 9, Unbeatable y Akage |
| **Naranja** Q | Cuando el jugador **no se puede curar**: los fallos quitan **la mitad** | Con un 10 % de vida o menos suena sin parar el aviso de tiempo de Touhou 11, solo para distraer | 3: Godspeed, Thermal Shock (cura poco) y Akage (a ratos) |
| **Negra** JOKER | — | — | **No se toca** |

**Por qué encaja**: en la canción que pide una carta, llevarla cambia cómo se juega en vez de hacerla más fácil sin más; en las demás, solo estorba. El menú previo ya enseña las
mecánicas: ahí se puede señalar qué carta responde a cada una.

### Dudas al programarlas

1. **Roja**: dejar pasar una nota **larga** ya quita un 5 % por cada trozo; al triple, una de cuatro trozos se lleva un 75 % de la barra. *Propongo* que el triple cuente por nota y no
   por trozo: un 15 %, larga o corta.
2. **Café y la misión de Let There Be Light** (que te peguen 5 veces o menos): esquivando sola, la estrella sale regalada. *Propongo* que esa misión no cuente con la café puesta, o que
   el precio de media barra baste.
3. **Morada**: en las canciones que ya usan ESPACIO (Broken Reality, Termination, Let There Be Light) machacarlo también esquiva. *Propongo* ocho pulsaciones, un medidor encima de las
   flechas, y que se pueda hacer durante todo el turno del rival.
4. **Azul**: cuántos fallos. *Propongo* que cada cinco quiten un 10 % de la cura y, con 50, nada.
5. **Amarilla**: el susurro de Gaster que avisa de los secretos desaparece, porque no está en la lista nueva. Confirmarlo.
6. **Naranja**: es la que menos canciones tiene. Se puede arreglar eligiendo canciones así al repartir los mundos.
7. Los **dibujos** de las cartas cuentan el poder de antes (corazón en la verde, escudo en la roja, calavera en la café...): habrá que rehacerlos. La baraja y los colores se quedan.

## 2. Las flechas de bloque

**Conceptos suyos** (20/12/2026, quedan por seguir definiendo). **No están puestos en ninguna canción**: «no las metas en ningún lado aún, solo definamos conceptos».

- Salen en canciones con cierta mecánica, para **contrarrestarla un momento**: el mismo tipo que anula la carta de su color (la tabla de arriba dice en cuáles podrían ir).
- Conservan el **dibujo de bloque con la admiración**, sin flecha dibujada. El carril dice qué tecla es.
- Siguen siendo notas que se tocan. Con el interruptor sin pulsar se ven punteadas, no se tocan y no cuentan. Pulsado, son bloques y hacen su efecto.

| Color | Al tocarlo |
|---|---|
| **Amarillo** (W1) | +1 de vida donde la vida es un contador |
| **Verde** (W2) | Los dibujos que distraen desaparecen durante 10 s |
| **Rojo** (W4) | Las 5 notas malas siguientes no hacen nada si se pisan, contando desde que se tocó el bloque |
| **Azul** (W5) | Durante 10 s el *health drain* va al revés: el rival se quita vida a sí mismo |
| **Naranja** (W8) | Donde no se puede curar, el jugador se cura durante 10 s |
| **Morado** (W9) | Las flechas vuelven a su sitio durante 10 s, como si no hubiera lua; luego vuelven a moverse |
| **Café** (W10) | El siguiente ataque que se esquiva con ESPACIO se esquiva solo. Uno nada más, el primero desde que se tocó el bloque |
| **Negro** (Lost World) | La pantalla se llena de *glitch* durante 1 s |

### Decidido el 20/12/2026

- **Negro**: es malo, «solo para joder». No da nada a cambio.
- **Dejar pasar un bloque no es un fallo**, ni con el interruptor pulsado ni sin pulsar.
- **Tocar otro igual con el efecto activo**: los de tiempo vuelven a 10 s; el rojo y el café se suman. No debería pasar, porque habrá pocos bloques, pero se programa igual.
- **Rojo**: las notas malas que castigan al **dejarlas pasar** también gastan una de las cinco, y tampoco hacen nada.
- **Amarillo**: la vida no pasa del máximo.
- **Morado**: las flechas vuelven a su sitio poco a poco, y al acabar los 10 s vuelven a moverse también poco a poco, para no hacer fallar.
- Con la carta del mismo color puesta, el bloque no añade nada (verde, rojo, morado, café): ayuda a quien no quiere pagar el precio de la carta.

### Dónde van (los primeros)

Por ahora solo en tres canciones, las tres de W1. Anotado: **todavía no se ponen en los charts**.

| Canción | Bloques | Su interruptor |
|---|---|---|
| Ursed (`w1-7`) | Unos **4 amarillos** | W1: se pueden usar enseguida |
| Red Terror (castillo de la isla) | Unos **2 morados** | W9: hasta entonces se ven punteados y no hacen nada |
| Let There Be Light (castillo final) | Unos **3 café** | W10: igual |

- Así los de Red Terror y Let There Be Light dan un motivo para volver a W1 más adelante, como los bloques de SMW.
- *Propongo* que en Ursed el +1 sea lo que quita un golpe, **medio corazón** (la vida son 6 medios), y que cada bloque vaya justo antes de un trozo difícil.
- *Propongo* que los tres café de Let There Be Light caigan justo antes de tres rayos de los más difíciles, y que los rayos que esquivan no cuenten como golpes para la misión
  (que te peguen 5 veces o menos): son pocos y hay que ganárselos.
- Al ponerlos, los sitios exactos se eligen mirando el chart y se enseñan con capturas.

## 3. Lo medido, por si sirve para los números

Simulando 152 canciones con sus notas (`.claude/maquetas-bloques/simulacion/`, local) y un jugador que sin carta pasa 5 de cada 10 intentos:

| Efecto | Pasa |
|---|---|
| Perder la mitad de vida por fallo | 9,5 |
| Perder un 5 % menos (la roja de hoy) | 5,9 |
| Curar un 5 % más (la verde de hoy) | 5,4 |
| Curar un 35 % más (Tarnished Oil) | 6,1 |
| La vida no pasa del 75 % de la barra | 3,2 |
| La vida no pasa de la mitad | 1,5 |
| Seis bloques que curan un 15 % | 5,8 |
| El rival no quita vida, en ocho de las canciones en que la quita | 9,3 |

El tope de media barra de la café es **muy caro**: compensa porque donde se usa los ataques quitan mucho, pero es lo primero que hay que probar a mano.
