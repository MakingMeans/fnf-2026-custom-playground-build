# Correcciones del 30/12/2026 (probando la release de las 07:45)

> Estado: apuntado a las 12:42; en marcha. Pedido a pedido, en `docs/LISTA_DE_PEDIDOS.md` (300 en adelante).

## 1. Sus palabras, tal cual

### Primera tanda (12:40, con dos capturas de los avisos: Epiphany, con dos etiquetas naranjas, y los pisotones de Demise, con la suya morada)

> que ahora plan C se gane en el nodo de Suffering Siblings.
>
> También quiero ver cómo corregimos un poco el minijuego del dibujo, porque pues ahora está como muy apretado. Más bien, estaba pensando en que sea de 85 para arriba, que no te quite nada, que sea entre 85 y 70, que te quite 10, y pues así de 70 a 60 que te quite 20, y que de 60 a 50 30, y que de 50 para abajo te quite 50. Y pues también quiero revisar todos los dibujos, porque pues hay algunos que pues las líneas no están muy claras o están como muy delgadas, y pues entiendo que esa es como la naturaleza original del dibujo, pero pues en ese caso pues ver cómo se simplifica un poco más poniendo menos líneas rojas.
>
> Quisiera más bien quitar la risa de la risa de buggy que está ahorita y más bien poner la risa de lord X.
> que diplopia ahora se gane en Cornered.
>
> En Epiphany, cuando se gana, se supone que Mónica es borrada, en teoría, pero pues hay un frame en el que vuelve a aparecer su sprite al final de Epiphany normal. en el de lyricas esta bien, no toques nad ade ahi
>
> Yo tengo una pregunta. Al iniciar cada nivel, pues veo que sale el recuadro de tutorial, y pues está bien, y veo pues que hay unos cuadros de colores. ¿Esos cuadros de colores representan con qué tipo de carta se puede hcaer contra Por ejemplo, veo la vaina de stump de maíz y pues veo que eso tiene un cuadrado morado y pues tiene sentido porque el morado es la morada es la que evita el cambio de lua. Entonces yo quiero saber si todas las demás tienen eso. Aunque igual luego voy a el recuadro de Epiphany y pues veo que todos son naranja. O sea, realmente me confunde. Yo quisiera que realmente el color fuera coherente con el tipo de mecánica que es y con qué carta se puede hacer contra. Y si pues no se puede hacer contra con ninguna carta, pues entonces haga con un color genérico, como con blanco, por ejemplo. da maqueta
>
> demise, Subieron la misión de la accuracy del 82 a 90. La misión de los Mises es de 26 a 18. Y que no haya flechas de bloque morado en el nivel. Ya con eso estaría listo.
>
> En el Danmaku del mundo 14 me gustaría pues que entre que cada vez que se cambie el personaje del rival, pues que haya una transición, un tipo de flash, pues para que simplemente no popeen de la nada los personajes encima. Y también quiero saber qué personajes no tienen portrait de Spellcard, pues porque veo que Mailing sí tiene, pero pues veo que otros personajes no. Necesito saber es eso. Porque al menos decir no, pues entiendo que ella sí debería tener. y ver la posibilidad de agregar a Patchouli. Pues a ver, se supone que igual ya tienes los sprites a mano, entonces pues no debería ser ningún inconveniente, solo sería que viera sus patrones.
>
> triple troubnle cambiar la misión de 110 mises por una misión de tener 50 menos mises. Y la otra misión de no tocar las Phantom Notes, cambiarla por completo por terminar la canción con 30 o más anillos.
>
> Entrar a un unBeatable con una curse tiene la misma implicación que entrar a Broken Reality con una curse. Eso también hay que programarlo. Evidentemente, pues el diálogo cambia un poco, pues porque el lugar no es el mismo, pero pues la idea sí. También quiero que levantar las cursos ahora, pues la probabilidad depende del tipo de rareza del ítem, pues porque pues ahora podemos aprovechar ese factor. Es que evidentemente los más raros, los legendarios, sea 100%, pues, pero ya bajando la rareza baja la probabilidad de quitarse la maldición.
>
> También veo que un beatable tiene, cuando ya se termina el juego, creo, cuando se desbloquea la parte de Raymond, pues se puede elegir entre la canción y Raymond. La idea es que en Broken Reality se puede hacer eso mismo. O bueno, a lo mejor me tienes que ayudar a pensar esto, pues porque, claro, después de pasarse Broken Reality y seguir a los Word, pues a lo mejor ya volver a jugar con Raymond en Broken Reality no tendría sentido narrativo. O a lo mejor puedes programarlo, pero pues para que tenga sentido narrativo incluso si se vuelve después.
>
> También estoy viendo que en el tutorial pues aparece, cuando yo tengo una carta puesta, por ejemplo la roja, pues digamos que yo pues ni vi que cuando me puse la roja ya la información de las flechas de Markov no me aparecía. O sea, sería bueno que pues incluso si la mecánica ya está contereada por la carta, pues que aún así aparezca, pero yo que sé, a lo mejor tachada o marcada, pues indicando que pues se le está haciendo counter.
>
> Mientras tanto te dejo estas tareas, voy a seguir revisando, pues por ahora dame las maquetas que necesito, recuérdame las decisiones que no he tomado aún, por favor, para que las tomemos de una vez.

### Añadido a los avisos (mientras se hacían las maquetas)

> Pero lo que te dije, la sugerencia de los tutoriales, que pues los recuadros sean de los colores de las cartas que sirven. También quiero que pues, claro, te dije lo del genérico blanco, pero pues quiero que se diferencie pues otra cosa, que es claro, pues las mecánicas genéricas. Y luego están las mecánicas que a lo mejor se pueden contrear con un ítem específico quer no se acarta?, o no sé si eso exista. Piénsalo bien.

### El final bueno y los vendedores (mientras se hacían las maquetas)

> También me di cuenta de otra cosa, y es que al final, bueno, no tiene sentido si básicamente no has conocido al menos a todos los vendedores. Entonces, pues por lo tanto, entonces más bien que al final, bueno, solo sea posible que los ítems al llevarlos al final solo sirvan si realmente han sido bendecidos por los vendedores, que pues hayan dado su voto o algo así.

## 2. Lo que se hace con cada una

**Programado sin preguntar** (en la release de las 15:55):

| Pedido | Cómo queda |
|---|---|
| 300, 304 | El Plan C, en Suffering Siblings, y la Diplopia, en Cornered. Quien ya los tuviera no los gana otra vez (`OverworldData.migrateSwaps`, `itemsMoved`) |
| 301 | `tiers` de `drawing_show.json`: 85, 70, 60 y 50, con 0, 10, 20, 30 y 50. Los comentarios, en los mismos cortes (`SketchSheet.GRADES`). En las canciones, pasar la hoja sigue siendo 60 |
| 305 | La animación en que la borran acaba en un dibujo vacío y, al terminar, el personaje volvía solo a su postura normal, a mitad del fundido. `skipDance` desde la última nota; la de Lyrics, igual que estaba |
| 307 | Menos de 18 fallos, más del 90 % y sin sus dos bloques morados. Pasa a «Completamente lista» |
| 308 | `DanmakuState.guestEnters`: la que se va se desvanece, fogonazo, dos aros y hojas, y la nueva sale de dentro |
| 309 | En todo el juego, sin dibujo de carta: Daiyousei, Rumia y Mystia. Cirno sí lo tiene y sale (visto en captura) |
| 311 | «50 menos» lo leí como menos de 50 fallos. Los anillos: hay 92 en la canción, cada fallo cuesta uno (dos si es de estática) y cada Phantom Note, otro |
| 312 | `RaymondFinale.cursedAt` y `cursedScene`: mismo aviso en el menú previo y mismo final, con `cursed_last` y `cursed_last_again`. Frases de ejemplo |
| 313 | 50, 70, 85 y 100 % (`Curses.OFFER_WORKS`), a falta de su sí a los números. Los únicos que no son legendarios ahora pueden fallar |
| 318 | Un key item solo cuenta al final si su dueño ya lo ha visto (`Items.keyWorks`). Con los cuatro y algún voto de menos, frases propias (`code_unblessed`, de ejemplo). Sirve la escena que ya había, sin visita nueva, a falta de su respuesta |

**Espera sus respuestas** en `docs/DECISIONES_30-12.html` (al mediodía eran 25 preguntas en `MAQUETAS_30-12.html`, ya sustituida; hoy, 37): 302 (los 38 dibujos), 303 (la risa), 306, 315 y 317 (los avisos), 310 (Patchouli), 314 (la revancha en Broken Reality) y las decisiones que ya venían de antes (316).

**Encontrado al preparar los avisos** (las 95 mecánicas comprobadas contra el código; el detalle, en `.claude/maquetas-30-12/auditoria_mecanicas.md`, local):

- El «Jump scares» del aviso de Epiphany era falso: ese susto es solo una pantalla de muerte distinta, una de cada veinte veces que se muere por una nota de Markov. Quitado. En Choma sí existe, y lo tapa la carta verde.
- En Cornered, Avulsion, Star Gamble, Pool-Parti y Demise el aviso se esconde con una carta puesta que allí no anula la mecánica del todo. Se arregla con el cambio de los avisos: la carta tiene que poder cambiar según la canción.
- Hay más mecánicas que solo contrarresta un objeto de las dos que dice la página: doce en total, contando los fallos y las largas (hojas de dibujo, flechas doradas, notas robadas, vida vacía, tramos sin fallos, el espejo, etc.).

## 3. Segunda tanda (30/12, por la tarde): sus palabras

> En un unbeatable, cambiar la misión de los mises por una misión de 1000 de combo.
> También quiero que te fijes en la imagen, esa distracción me gusta, pero me gustaría que tuviera una animación, que simplemente no popee. O sea, creo que hemos tenido problemas por esto, que pones cosas pero que no tienen animación y solo aparecen y ya. O sea, la idea es que popeen y al desaparecer también tengan un tipo de transición.
> También me gustaría ver que alrededor del minuto restante, el último minuto restante, creo que en la parte donde hay un solo, que Raymond incluso empieza a hablar, que parezca un cuadro de texto, que pues que you are getting cocky o algo así, como Orange, y pues como que le pone las mecánicas encima, Y pues claramente, pues si repite la canción hay diálogos diferentes para ese momento.
>
> También para los momentos con Raymond, después de un beatable y después también de Broken Reality, pues necesito soundtracks diferentes al soundtrack por defecto. Por otro lado, también después de ganar un beatable y encontrarme con Raymond, encontré ciertos errores en la UX de la pantalla para pegar el código. También me di cuenta que, pues, que si ahora la página del exe no tiene sentido, en la parte después de un beatable no tiene sentido, pues porque igual se pega directamente el código en el juego. O bueno, sí tendría sentido, pero solo si cuando yo le doy paste, en el exe también se ponga el código y se haga también la animación de intentar borrar. Y diga que se está sincronizando con el juego y esta vez sí está cargando bien, algo así.
>
> perseverance, cambiar la misión de 90 a 85 de accuracy.
>
> de miles de likes, por favor, quita las flechas de carta verde.

(Con una imagen: la barra negra de glitch que cruza la cara de SMG4 en Unbeatable.)

### Resultado de la segunda tanda (programado el 30/12 por la tarde; en la release de las 15:55, sin commitear)

| Pedido | Qué se ha hecho |
|---|---|
| 319 | Unbeatable: la misión de 120 fallos como mucho es ahora de **1000 de combo**. |
| 320 | La barra de glitch se abre como una línea, tiembla y se cierra (`GlitchBar`). Y lo demás que salía de golpe en las canciones entra y sale con transición (`SoftShow`): candados, cuadros de bloques, carta de Mesmerizer, ventana de Machine Love, cartel de Blackened, avisos de ESPACIO, ojos, sueño, hojas de dibujo, ataques al alma y señales de maldiciones. |
| 321 | Raymond habla en el solo del último minuto (`RaymondTaunt`): cuatro frases, y con tres de ellas añade interferencias, patos y robo de vida. Cinco grupos de frases: primera vez, repetición, dos de haber perdido y uno de haber ganado. |
| 322 | Música propia: tras Broken Reality, *Dark Road* (Touhou 10); tras Unbeatable, *Higan Retour ~ Riverside View* (Touhou 9). |
| 323 | Pantalla del código: botones centrados, SHUT DOWN en gris hasta tener los 32, casilla siguiente parpadeando, pegado letra a letra, consejo debajo, aviso de cuántos faltan y su lazo entero en pantalla. |
| 324 | La página del exe se pone al lado del juego, escribe el código a la vez y su barra sigue el porcentaje del juego («Syncing with the game... This time it's real.»). Al acabar, el juego vuelve a pantalla completa. |
| 325 | Perseverance: 85 de precisión. |
| 326 | *Miles de Likes*: sin flechas de bloque verde. |

Las frases de Raymond son de ejemplo y se cambian en `dialogos.bat`. Sin transición, a propósito: los cuchillos parados de Sakuya, las manchas de tinta y los marcadores que son de su mod.

## 4. Tercera tanda (30/12, después de las 14:00): sus palabras

> hito mania, listo Aquí pues algo para todas las que usan esa barra con el corazón rojo naranja. La idea es que ese corazón rojo naranja se adapte pues al color de la barra y también el fondo de la barra. O sea, pues claro, el original tiene ese color, pero pues por ejemplo yo estoy viendo el de Hitomanía que tiene el corazón rojo naranja y pues el fondo también es como un color rojo cuando la barra no está llena. Pues la idea es adaptarlo al color principal que ahora es verde. Lo mismo aplica para todos los que usan esa barra. Por ejemplo, he visto barras azules que también tienen ese mismo problema, etcétera.
>
> abandoned listo, cambiar missiond e misses a 10 misses, añadir mecanica de health drain, al principio tambien el icono de luigi no esta centrado en el eje y como el de bf
> dictator listo, cambiar missiond e misses a full combo
> steamunlcoked, diff+2
>
> He visto lados en los que se sigue refiriendo al nombre del ejecutable como fnf 2026 playground, lo cual está mal. O sea, hay que tener en cuenta que el verdadero nombre de esta cosa es fnf 2027 Raymond's Revenge. Por ejemplo, en la pantalla de error de carga de Bobby aparece el de 2026. Verificar eso también.
>
> En los de Macus hay que hacer pruebas y asegurarse de que pasar todo no hit sea posible. Y también que sin bombas también sea posible. pero específicamente que sea posible obtener todas las spell cards y terminarlas antes de que se acabe el tiempo. Por eso pues necesito ver así, a lo mejor hay que extender un poco el tiempo de los ataques de los enemigos. También otra cosa que quiero ver es que a lo mejor las skins pueden ser de más utilidad. Por ejemplo, que cada skin tenga una habilidad especial, pues que evidentemente las que están por defecto funcionen tal como funcionan ahorita, pero por ejemplo que de cada uno tiene 4, ¿no? Entonces digamos que de cada heroína, es decir, tanto de Ritmo como Marisa, hay una skin que comience con 1 más de vida, que haya otra skin que haga más ataque y más daño, y haya otra skin que tenga más tiempo de reacción para usar el death bombing, así tipo como en Toho 8, que pues cuando tienes como 2 o más bombas, como que hay un tiempo de reacción para hacer death bombing más sencillo, pero pues consume 2 bombas, o sea, hay que basarse en Toho 8 para esta parte. Y pues que evidentemente esta utilidad de las skins pues se describa a la hora de la compra de estas.
>
> Veo también pues que la cosa de las explicaciones de las mecánicas al principio no está evitando que se reproduzcan videos como las intros de Bob Esponja o de Mario Mates. La idea es que pues estas intros no se reproduzcan, no pase nada de las intros, primero que se vea lo que es la información de las mecánicas y ahí sí pues cuando les enter se vean pues los videos intro.
>
> En cuanto a los ajustes de velocidad de Broken Reality, me gustaría que se los apliques a todas las canciones de Friday Night Dustin, pero que guardes también las versiones con la velocidad original, porque pues yo ya el siguiente año voy a probarlas y comprarlas, entonces para que eso también lo tengas apuntado. Entonces sé que ahorita tienes que prepararme, me hiciste ahorita un Excel de una maqueta, no lo he llenado para nada, pero entonces la idea es que ya con todo lo que hemos reunido ahí me armes el HTML definitivo para que ahora sí yo seleccione todas las cosas, pues porque no he decidido nada de lo que me has pasado, pero pues ya sería que ahora sí, ya con toda esta información, ahora sí me puedes hacer HTML definitivo. Digamos, una última cosa, ahora sí, antes de, es que pues yo que quiero que la batalla contra Raymond sea, dramática, entonces digamos yo en you are que pensaba, pues que en you are yo pensaba que pues a lo mejor hubiera una mecánica de slashes, esa misma mecánica que hay en TKBR, por ejemplo, de slashes, que salgan mechs que poen raymond y etc
>
> Y pues también por último agregar al plan lo que es básicamente probar que cada estrella ahora sigue siendo posible. Necesito saber cuál es la cantidad actual y que todas son posibles de conseguir. En especial esas que, digamos, no se pueden counterear con cartas. Por ejemplo, las de no obtener tantos hits en una soul barrel, la de accuracy, etcétera, etcétera.
>
> Y también no sé si al final lo tuviste en cuenta, pero los ajustes de los diálogos, pues que hayan menos frases con puro punto y pues hablen más como personas reales. O sea, pues que básicamente parezcan IA súper avanzadas que hablan de forma natural, sin tanto punto, usan coma, hablan de forma casual, pero con su personalidad marcada y su carisma. Entonces, pues hay que retocar ciertos diálogos. Si llegas a retocar diálogos míos, que yo ya había retocado, me tienes que avisar explícitamente, pero puedes hacerlo. Y también que todo sea coherente con el lore, que todo tenga sentido, que no haya huecos, etc.
>
> (después) Que me acabo de acordar, una forma de conseguir los códigos de Twitter, esos no he visto una forma en que se puedan conseguir, a lo mejor que estén en la página del exe secundario puede ser.
>
> (después) y ver las canciones que son de extras y de fnf 2024 copy-paste, ponerlas con su categoría de demos de verdad en el freeplay. Por ejemplo, hay unas de Miku que no son de fnf 2024, sino más bien de Miku Project Funkin. Entonces intentar hacer esa organización, investigar qué canciones, cuáles son sus verdaderos mods originales y acomodarlas en el freeplay.
>
> (después) Y también hay que dejar claro pues que en esos finales donde Raymond hace trampa, pues dejarle claro al jugador que pues intente volver otra vez. Ya tiene la cantidad de star power suficiente.
>
> También sería bueno saber de alguna mención de Marisa pues, o Boogie pues, en los últimos finales también. O saber algo de ellos.

### Lo hecho y lo que elegí yo

| Pedido | Qué hay |
|---|---|
| 328 | Cada barra de mecánica, con su corazón y su fondo del color de la barra (`images/meters/`: verde, azul, naranja y turquesa) |
| 330 | Luigi quita 0,015 por nota y no baja del 20 % de la barra. El aviso lo cuenta («Health drain») |
| 334 | Buggy, la página de Raymond, su programa y las travesuras dicen FNF 2027 Raymond's Revenge. El menú sigue en «Playground 2026» hasta que ella le cambia el nombre, que es de la historia: preguntado |
| 335 y 336 | Medidos los catorce castillos sin bombas, con los dos personajes y sus dos disparos. Más tiempo en 52 ataques (hasta 90 s) y menos vida en 10 donde el tiempo solo no bastaba. De los 75 ataques, 72 tienen en el juego alguna pasada sin un golpe, y los otros tres, solo en el simulador (`docs/specs/danmaku.md`) |
| 337 y 338 | Una vida más: Reimu azul y Marisa verde. Disparos un 20 % más fuertes: Reimu negra y Marisa azul oscuro. Más tiempo para la bomba (0,6 s, gasta dos): Reimu verde y Marisa morada. El reparto es mío |
| 339 | Primero el aviso; el vídeo o la presentación esperan a que se cierre. Visto en Pool-Parti, Demise, Abandoned, Paranoia, Cataclysm y Golden Land |
| 340 y 341 | Las diez ya llevaban esos ajustes desde el 28/12. La versión de antes se abre con `tools/bat/dustin-comparar.bat` |
| 344 | 432 estrellas, ninguna imposible: `docs/ESTRELLAS_POSIBLES.md` |
| 345 y 346 | 562 frases; 78 eran suyas (de cinco no es seguro), en la página con lo de antes al lado. Doce huecos de la historia cerrados |
| 348 | 39 grupos, uno por mod de verdad. Dos orígenes son solo probables: Night of Nights (Classic) y Laughing Fit |
| 349 | Una línea amarilla en el rótulo de los tres finales con trampa |
| 350 | Raymond los nombra al despedirse y en sus cartas de los créditos, y tras los del final bueno esperan los dos delante de la casa de W1 |

**Espera sus respuestas**: 343 (la batalla de You Are, con maqueta) y 347 (los códigos de la tele, con maqueta), en `docs/DECISIONES_30-12.html`.

## 5. Cuarta tanda (30/12, 14:52): sus palabras

> También anotar que pues para aceptar el aviso de las mecánicas, pues que se pueda presionar enter o espacio, ¿sabes?
> Y en los Danmakus, quisiera que analices cómo funciona la muerte y el respawn de las heroínas en Touhou, pues porque pues ahí parece que en el Touhou original, por lo menos en el 11, es que pues a ver, te pegan y pues reapareces desde abajo o algo parecido, y pues quiero que funcione exactamente igual para que sea fiel. Y también que los ataques de todos los bosses de aquí sean básicamente casi iguales a los de Touhou, ¿sabes? Entonces necesito como ataques más característicos como los de utsuho, que pues ella usa como que bolas grandes, unas bolas de cierto color en específico, o sea, no es solo como basarse en la paleta de color de fuego y ya no, es como algo más complejo. Entonces por eso tienes que analizar cada boss de Touhou de los que estamos utilizando para ver que realmente qué patrones utilizar y que sean muy fieles al juego original de su origen.
>
> Y si acaso, pues en términos de lore, pues que en algún momento Raymond o cualquier otro personaje, o ambos, puede ser, que se explique por qué de cierta forma los personajes de todos los castillos están de alguna forma nerfeados. Y también los diálogos que hace Raymond sobre cada personaje de Toho en los castillos, pues que sea más en cuanto hablando de estos, pero tiene que ser más coherente, a eso me refiero, porque es que está un poco incoherente esa conexión de los diálogos de los personajes de Toho y luego pues los diálogos que tiene sobre lo demás. Entonces como que sea más conectado, más coherente, que si acaso que sea una burla o hablando de por qué lo puso aquí o ese tipo de cosas. Aunque, por ejemplo, digamos, justamente el diálogo de Raymond sobre Utsuho que apagó su ave nuclear está increíble. O sea, como ese tipo de diálogos los necesito.
>
> ievan polkka y su remix, Ahorita pues la probé y parece que la tecla del medio no aparece, no tiene sprite. Se supone que debería ser el ring, si no estoy mal, pero pues ahorita no tiene sprite. No sé si es porque ahorita estoy viendo en el medio una compilación o es que siempre he estado con ese error. Por favor, revísalo. De resto pues ya está. ambos diff-1
>
> También necesito que revises cómo funciona Curse of the Injured en las canciones que tienen contador como vida. por ejemplo, Prey. que por cierot a prey diff+3
>
> En el mundo 5, el tema del overboard tarda en empezar, entonces arregla eso. Pues que hay como un vacío al principio.
>
> too slow diff+1, En la parte final en la que se ve la pantalla, deberían verse sonic.exe y boyfriend, no sonic.exe y girlfriend. Mira eso, acorde al modo original, pues porque en el modo original, en esa parte de la pantalla de 10 aparece Sonic y boyfriend al final. De resto ya está listo. Y la misión de no fallar ninguna nota estática, pues que pase a fallar 3 o menos.
>
> Si algo revisar, he visto algunas canciones de Nico Project Funkin que a lo mejor la cámara empieza desde muy arriba, pues evitar eso también, que pues la cámara empiece donde sí debe empezar. Y parece que ahora sí ya es todo. Y si acaso pues en Cataclysm quiero quitar los ojos de las flechas de la seña, simplemente que sea lasaña y ya.
>
> Y también que los vendedores puedan darte información sobre, pues, sobre Marisad o sobre buggy. y sia caso estia moneda del w5 no me gusta poner otro sprite o quitarla
>
> Añade pues todo esto al HTML de decisiones definitivo. La idea es que pues yo tome todas las decisiones a cada una vez para yo poder salir.

### Lo hecho de la cuarta tanda, y lo que elegí yo

| Pedido | Qué se hizo |
|---|---|
| 351 | Los avisos se aceptan con ENTER o con ESPACIO, y lo dicen abajo |
| 352 | Morir como en Touhou 11: estalla, las balas se deshacen, caen siete objetos de fuerza y se vuelve a entrar desde abajo, parpadeando en azul. Tiempos, en `docs/specs/danmaku.md`. Fuera el anillo blanco y el parpadeo rápido del 22/12. **Elegido por mí**: las bombas siguen contando aparte y vuelven a 3, y se pierde 0,5 de fuerza, no toda |
| 353 | Investigadas las jefas una a una (`.claude/super/jefas_touhou.md`, local). **Espera su respuesta**: hasta dónde se parecen (`fiel`), qué jefas y los nombres de carta |
| 354, 355 y 366 | Textos escritos en la página. **Esperan su sí**. De MariSAD ya hablaban los cuatro tenderos después de The Uprising; lo nuevo es Buggy y lo de después del Black Switch |
| 356 | Era un fallo de verdad, no la compilación: el anillo se pedía con dos datos cambiados de orden (`WXExtras`) |
| 357, 359 y 361 | Ievan Polkka 6 y su remix 3, Prey 8 y Too Slow 5. Las dos de Ievan y Too Slow, listas |
| 358 | La maldición no hacía nada en las canciones con contador. Ahora el tajo quita la mitad (`PlayState.cutCounter`). En la página puede cambiarlo |
| 360 | El tema de W5 traía 2,8 s de silencio; se saltan, y también los de las otras músicas del mapa que lo tenían (`music/starts.json`, `tools/music_starts.py`) |
| 362 | La mitad derecha apuntaba a la esquina de BF y se veía a GF: en nuestro motor, un personaje de Animate mide 0. Corregido como en el vídeo del mod, con la GF de su mod; y el mismo fallo, en un tramo de Yourself (1:57 a 2:07) |
| 363 | La misión de las estáticas, 3 o menos |
| 364 | Las canciones de Miku: Project Funkin' empiezan con la cámara en su sitio |
| 365 | Las flechas de Cataclysm, solo lasaña |
| 367 | La moneda es la que deja la mano de Infemme. **Espera su respuesta**: la de SMW o ninguna |
| 368 | `docs/DECISIONES_30-12.html`, con 45 preguntas |
