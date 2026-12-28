# Plan: MariSAD (carrera, carrera y jefe)

Idea del usuario, 27/12/2026, con sus respuestas del mismo día. **Aprobado con la seta incluida y programado el 27/12/2026**: cómo está hecho, en `docs/specs/platforming.md`; aquí queda la idea. Maqueta de la pelea: `.claude/maquetas-marisad/pelea.png` (local; se rehace con `hacer.py`, al lado).

## 1. Lo que pidió

- La Marisa de los niveles de plataformas se llama **MariSAD**. Es una IA que Raymond está creando a partir de Marisa porque **se ha quedado sin «amigos»**. Está en pleno entrenamiento, pero Raymond confía en que fastidie al jugador un rato.
- Tres encuentros: **carrera** en The Uprising (W1X), donde se cuenta quién es; **carrera** en Hakurei II; y **jefe** en el Black Switch.
- En el Black Switch, al llegar, ella coge el interruptor, lo carga y lo tira. Luego es un jefe como los de Super Mario World: se la vence saltándole encima, y tiene distintos ataques.
- Cataclysm (fuego) y World of Chaos (puente), como están.

**Sus respuestas:**

- Se escribe **MariSAD**, y **no puede teletransportarse**: eso es solo de Raymond. Ella llega corriendo, cayendo o volando, y se va igual.
- The Uprising: el motor y la carrera, **juntos**.
- **Cuando aparece Raymond, primero aparece y después BF deja de andar.** Hoy es al revés en las cuatro escenas: BF frena y ella sale entre 0,75 y 2 segundos después (`PlatformEvent.meet`, `PlatformState.meetRaymond`). Se cambia en todas.
- En la pelea, BF **aguanta tres golpes**.
- Ataques: cosas prestadas, capa en picado, lluvia de estrellas, Master Spark fallido y **la flor de fuego**. Como los jefes «contra otro personaje» de los hacks de Mario World, pero **más fácil**.
- Al vencerla, **vuelve a entrenar**: se va quemada y no se la ve más.

## 2. Cómo está hoy

| Nivel | Lo que hay | Con el plan |
|---|---|---|
| The Uprising (W1X) | Raymond tira de la cuerda del motor y se encienden las trampas (`event: engine`) | Presentación, motor y carrera 1, todo en una escena |
| Cataclysm (W2X) | El fuego que persigue, en el nivel de prueba | Igual |
| World of Chaos (W3X) | El puente cortado, en el nivel de prueba | Igual |
| Hakurei II (Lost World) | Escena de Raymond y carrera contra Marisa | Carrera 2: cambian el nombre y lo que dice |
| Black Switch (Lost World) | Botón al final, sin nada más | Jefe |

**El orden** (comprobado con `tools/world_graph.py`): el Black Switch está siempre detrás de Hakurei II, pero **a Hakurei II se puede llegar sin haber pasado The Uprising**. Por eso lo que dice va por
**encuentro** y no por nivel: la presentación sale en la primera carrera que se corra, sea cual sea, y la segunda ya la conoce. Si The Uprising se juega después de vencerla, corre la carrera sabiendo que ya perdió la pelea.

**Vencerla es obligatorio para el final bueno**: pide los cuatro key items, y el de Cataclysm y el de World of Chaos están detrás del Black Switch. Por eso tiene que poder pasarla un jugador normal: se prueba también con el jugador de prueba (`-beta`), no solo con el bot.

## 3. Quién es (para `docs/HISTORIA.md`, cuando él lo apruebe)

- Una IA menor, como Buggy: **no es una de las cinco**, no vota, no guarda ningún key item y no cambia ningún final.
- Sale de lo que Tetoling le enseñó a Raymond de Touhou: ella se quedó con la cara de Reimu, y le faltaba la amiga de Reimu.
- De Marisa ha aprendido una sola cosa bien: **coge lo de los demás y dice que se lo prestan**. De ahí salen sus ataques.
- No es la Marisa del danmaku, que sigue siendo una jugadora y se llama Marisa.

## 4. Las dos carreras

- **The Uprising**, en este orden: BF va andando → Raymond aparece de golpe delante → BF derrapa y se para → Raymond presenta a MariSAD, que cae del cielo → MariSAD tira de la cuerda del motor y se encienden las trampas → Raymond se va → carrera hasta la puerta, con las trampas en marcha. Las reglas, las de Hakurei II (`PlatformRace`): sin puntos de control, y si gana ella se repite sin la escena.
- **Hakurei II**: la carrera de ahora. Sus frases (las que él ya corrigió) se quedan; delante va una de que ya se conocen.
- Hace falta que `PlatformRace` y `PlatformEvent` puedan ir en el mismo nivel. En el tramo de carrera solo valen piezas que van con el reloj, y las del motor (pinchos, pilares y bloques con cara) lo son.
- El camino de ella se busca con `tools/platform_check/marisa.py` cuando el tramo esté dibujado.

## 5. El jefe

### Lo que he mirado

| Hack | Qué hace bien | Qué cambio aquí |
|---|---|---|
| [*Perchance*, jefe final](https://www.youtube.com/watch?v=1sch31y26dM) (kaizo): contra el Mario de Super Mario Bros. 3 | Antes de cada ataque le sale encima el objeto que va a usar. Los ataques salen como de una baraja: no repite hasta gastarlos todos. La luna del fondo cambia de color con las fases. Al final intenta coger una seta para curarse | Encadena un ataque cada 3 segundos, sin descanso, y hay que devolverle un caparazón. Aquí se la pisa, y hay un descanso después de cada ataque |
| [*I Hate You*, jefe](https://www.youtube.com/watch?v=png3P0eVzws): contra Luigi | Los dos llevan su barra de vida. Fuego a ras de suelo, llamas y saltos en una sala cerrada; minuto y medio | Dispara casi cada segundo. Aquí, tres bolas y para |

Es la idea, no la copia: los ataques, los dibujos y la sala son los nuestros.

### Cómo empieza

BF llega al botón. Ella está delante, se lo echa a la cabeza, dice algo y lo tira fuera de la pantalla. **No es un cuarto** (él, 27/12/2026): al llegar a ese sitio caen del cielo dos pilares, uno a cada lado, y al irse ella se levantan. Empieza la música. Si se pierde, se vuelve ahí.

### Reglas

- Ella, **cinco pisotones** (cinco cabezas arriba a la derecha). BF, **tres corazones** (arriba, en el centro, con el dibujo del marcador de Power Star: él, 27/12/2026; solo en la pelea). Al tercer golpe se repite la pelea entera, sin la escena.
- **El aviso**: un segundo antes de cada ataque le sale encima de la cabeza lo que va a usar (llave, flor, pluma, estrella).
- **El descanso**: después de cada ataque se queda quieta unos dos segundos. Ahí se la pisa.
- También se la puede pisar en mitad de un ataque, **menos cuando lleva algo en alto o va volando**.
- Tras cada pisotón se esconde bajo el sombrero, no se le puede dar un momento y corre al otro lado.
- Al recibir un golpe, BF sale empujado, parpadea y no le pueden dar otra vez durante segundo y medio. Su cuadro, el de caer, como siempre.

| Pisotón | Ataque | Con qué dibujos |
|---|---|---|
| 1 | **Cosas prestadas**: tira de una en una un huevo, una calabaza, una llave y una bola; cada una bota distinto | Lanzar (hoja suya) y objetos de SMW que ya tenemos |
| 2 | **Flor de fuego**: cambia al traje rojo y blanco y suelta tres bolas que botan bajitas; se saltan | Su traje de fuego, que viene entero en la hoja |
| 3 | **Capa**: sube volando, su sombra dice dónde va a caer, y baja en picado. Se queda clavada | Sus seis cuadros de capa |
| 4 | **Estrellas**: se hincha y suelta cuatro que rebotan. Entre medias, otro de los de antes. Y cae **una seta**: si la coge BF, recupera un corazón; si la coge ella, un pisotón | El cuadro hinchada, las cuatro estrellas y la seta de SMW |
| 5 | **Master Spark**: lo carga con las estrellas dando vueltas a su alrededor, y **le explota en la cara**. Quemada y quieta: el último | El cuadro quemada |

La seta es una propuesta mía, sacada de *Perchance* y suavizada (allí devuelve la pelea a la segunda fase). Sin fallar, la pelea debería durar alrededor de un minuto.

### Cómo acaba

Se queda quemada, dice su frase y se va corriendo. El interruptor vuelve a caer del cielo y BF lo pisa como siempre (bloques negros y carta JOKER). Volviendo al nivel con el interruptor ya pulsado, ella no está. En la lista de plataformas del menú, sí.

### Lo demás

- **Cámara.** BF va siempre en el centro (innegociable), y se ven diez casillas a cada lado. En los dos hacks la cámara está quieta y se ve toda la sala; aquí el sitio mide 13 casillas y ella no ataca nunca desde fuera de la vista.
- **Que se vea.** Su sombrero negro se pierde en el fondo negro de ese nivel: lleva un contorno claro fino, solo ahí.
- **El fondo cambia con las fases**: las estrellas del cielo, de azul a amarillo y a rojo. Es su mismo fondo, recoloreado.
- **Música.** *Oriental Dark Flight*, el tema de Marisa en Touhou 9 (está en su carpeta). Las carreras siguen con *Love-Colored Master Spark*. **Voz**: la que él eligió para ella.
- **Falta un dibujo**: la bola de fuego pequeña de SMW. En la maqueta es la llama de la antorcha, que se ve oscura.

## 6. Frases de ejemplo (las corrige él en `dialogos.bat`)

- **Presentación, The Uprising.** Raymond: `This level seems kinda easy you know?` (la suya de ahora) · `I'm busy, so I made someone to keep you company.` · MariSAD: `MariSAD! She ran out of friends, so she built one.` · Raymond: `...She's still in training. Go on, turn it on for them.`
- **Si la primera es Hakurei II**: `Name's MariSAD. Raymond made me. She ran out of friends.`
- **Segunda carrera, delante de las de ahora**: `You again! I practiced, you know.`
- **Jefe.** `Oh, this? I'm borrowing it.` · (lo tira) · `No more racing. I'm bad at racing.`
- **Al perder.** `...I told her I wasn't ready.`

## 7. Lo que falta por decidir

1. La bola de fuego de SMW: que mande la hoja, o se queda la bola naranja de los fuegos artificiales de SMW, que es la que lleva.

## 8. Cómo se ha hecho

1. **El orden de Raymond**: aparece y luego frena BF, en las cuatro escenas.
2. **MariSAD por encuentros**: nombre, frases y cuenta de encuentros en la partida (`marisad_<nivel>` en `platformEvents`, que ya estaba en `ProgressSetter.STORY_FIELDS`). Entradas en `dialogos.bat` y en `eventos.bat`.
3. **Carrera en The Uprising**: carrera y motor en el mismo nivel, y el tramo final.
4. **El jefe**: sus reglas, en `backend/platform/PlatformBoss.hx`, sin dibujo y paso a paso, como `PlatformWorld`, para que `check.py` compruebe que se puede vencer sin un golpe; el dibujo, en `objects/platform/PlatformDuel.hx`. Primero en un nivel de prueba (`test_boss`) y después en `wl`.
5. **Editor de niveles**: el sitio de la pelea (`boss: {x, w}`), para que él dibuje su Black Switch alrededor.
6. Música, sonidos, créditos, documentación y partidas de prueba.

**Sus niveles.** The Uprising, Hakurei II y el Black Switch siguen siendo los míos hasta que él dibuje los suyos. Se programa sobre los de ahora, y al hacer él los suyos se pasa la carrera o la sala. Las estrellas no cambian: siguen siendo 423.
