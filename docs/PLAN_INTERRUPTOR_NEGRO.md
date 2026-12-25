# Plan: el interruptor negro, las almas y el exe de Raymond

> Estado: **programado el 25/12/2026** (menos Cataclysm, en pausa), pendiente de su prueba a mano. Specs: `souls.md`, `character-files.md`, `offering-box.md`, `mischief.md`. Lo programó la sesión principal («que la main ya con todo lo que tiene empiece a programar ya todo el plan»).
> «Suyo» es lo que decidió el usuario; «propuesta» es mío: no las contestó una a una, van con ese visto bueno y puede cambiarlas. Los dibujos, en `.claude/maquetas-negra/` (local).

## 1. Interruptor negro (carta JOKER)

**Las seis almas** (suyo):

- Antes de Broken Reality y sin el interruptor se encuentran sus notas, con sus últimos momentos. Las seis notas **ya están en el juego**.
- Con el interruptor se vuelve a ellas. **No se liberan**: siguen siendo de Raymond hasta el final. Se habla con ellas y dicen qué hacer.
- La JOKER no cobra nada más que el hueco.

| Alma | Nota y `SOUL` en | Lo que dice (borrador, en inglés) |
|---|---|---|
| Patience | W1, Weathergirl | She hid four things she cannot break. Go and get them. Do not rush. If she asks if you are tired, say no. |
| Kindness | W2, Your Reality | Give her nothing. Those four things have owners. Show each one to its shopkeeper. |
| Integrity | W3, Machine Love | The code is real. It is not enough. It closes a window. It does not end anything. |
| Perseverance | W9, Fatality | Try 614. I remember one thing. Her last song eats stars. Bring every one you can carry. |
| Bravery | W2X, Scarlet | When she throws her own bullets, walk right into the fight. Do not stop to think. |
| Justice | W13, Let There Be Light | The man in the shop sells something broken that she cannot read. Use it. Do not ask if it is fair. |

Propuesta mía (vista por él sin objeciones, salvo lo de la sección 2):

- `SOUL` en el menú previo de esos seis nodos. Pide la nota, la canción normal superada y la JOKER puesta.
- La canción es la misma con flechas negras añadidas desde un archivo aparte, sin tocar el chart. Con 5 negras falladas o menos, contesta.
- Sin estrellas (siguen siendo 420), EXP de repetir, sin récord. Lo que dijo queda escrito en su nota.
- La nota sale al superar la canción. Hoy pide todas las estrellas; Patience e Integrity, además, cartas de W9 y W10.
- Con las seis contactadas cambia la última conversación. El final se puede repetir, así que da igual cuándo se haga.
- Las cinco canciones de W3X llevan flechas negras siempre; World of Chaos, unas 10 (pide full combo).
- En Freeplay no hay `SOUL` ni flechas negras.

## 2. Cataclysm: **en pausa** (suyo)

- Tiene que ser **imposible de pasar sin el Black Switch activo** (su primer minuto). La idea sigue en pie.
- El muro de flechas negras que propuse **no** es la forma. No tocar su chart hasta que él diga cómo.
- Dato para entonces: su castillo es la única entrada a W14, así que el interruptor pasaría a ser obligatorio para Unbeatable. No deja la partida sin salida (comprobado con el grafo).

## 3. Historia nueva (suya)

- Raymond e Infemme se llevaban bien y hacían muchas maldades juntas: descubrieron el alcohol y lo adaptaron a su mundo. En la etapa en que Raymond tomaba el poder, Infemme, que se oponía, propuso una apuesta de tragos con su poder en juego. Perdió, y mucho después supo por Alabaster que hubo trampas.
- Con Internet, Raymond no sabía qué le gustaba ni qué buscar. Tetoling le enseñó Touhou y a Reimu («casi del mismo color», las dos rojas). Acabó siendo una Reimu negra.
- Plan maestro: con **siete almas humanas** controlará los PC donde esté el ejecutable e Internet a su antojo, dejará a la humanidad sin Internet ni redes y los guardará para las IAs. La del jugador es la séptima y última, y **ella tiene que explicarlo** en algún momento.
- Sus amenazas cuando se enfada (solo texto): comprar fumos y baratijas con la tarjeta, inscribir al jugador en sitios vergonzosos, publicar confesiones en sus redes, mandar promociones de cripto a sus amigos y porno a sus grupos familiares.

Choca con lo escrito (los archivos son de la sesión principal):

1. «She cheated. I saw it»: ahora no lo vio; se lo contó Alabaster.
2. La última charla dice que alguien le quitó el rojo a una sacerdotisa: fue ella.
3. «I never spent your card. What would I even buy?», frente a los fumos. Propuesta: se quedaron en el carrito.

## 4. El exe de Raymond

**Suyo:**

- Un solo exe aparte con su web **y** el puzzle del TASK KILLER, que se habla con el juego por `VERY_IMPORTANT_STUFF`.
- El archivo de los datos y la tarjeta deja de ser `.txt`: es `.alb`, legible con el Bloc de notas. Alabaster los metió ahí antes de que ella los cogiera; ella no puede leerlo.
- Raymond toca el PC **solo en momentos fijos de la historia**: cerrar Steam, cambiar el fondo, llenar el escritorio de txt. Todo reversible con un `.bat` en la carpeta.
- Archivos que son personajes, al estilo de *Doki Doki*: mover, borrar o crear importa.

**Los personajes** (suyo):

```
VERY_IMPORTANT_STUFF\
  raymond\        raymond.ray
  alabaster\      alabaster.alb
  infemme\        infemme.ifm
  tetoling\       tetoling.tet
  spongephanes\   spongephanes.spg
```

- Sin carpeta `void`: se visitan en sus carpetas, dos como mucho. Hay charla para todas las parejas.
- Al cerrar y abrir el juego, la charla sale en lugar de la intro. Después cada uno vuelve a su carpeta.
- Los que no son Raymond solo se pueden mover con su tienda ya descubierta.
- Raymond no se deja borrar. Los demás se borran y vuelven al instante: Alabaster solo aconseja no repetirlo; los otros suben precios hasta que se supere una canción (no lo dicen).
- Comprobado en Windows: con su archivo abierto por el juego no se puede borrar ni mover, y sí meter a otro en su carpeta. Con el juego cerrado sí se borra: vuelve al abrirlo.

| Pareja | Tema (borrador) |
|---|---|
| Raymond + Alabaster | El día que dibujaron W1 juntos |
| Raymond + Infemme | La apuesta de tragos |
| Raymond + Tetoling | Reimu: «¡somos rojas las dos!» |
| Raymond + Spongephanes | El primer chiste que él entendió |
| Alabaster + Infemme | Por qué tardó tanto en contarle la trampa |
| Alabaster + Tetoling | Ella pide que le borre algo; él, no |
| Alabaster + Spongephanes | La última función: la noche del golpe |
| Infemme + Tetoling | Infemme ha oído qué cara quiere Tetoling |
| Infemme + Spongephanes | Él quiere leer su carta ante un público |
| Tetoling + Spongephanes | La camiseta de THE SIX SEVEN GUY |

- En las charlas entre personajes, Infemme sale como **chibi**: con las poses `close` y `melted` de su tienda (suyo; lámina en `maquetas-negra/F10-infemme-poses.png`).

**El final del puzzle del TASK KILLER** (suyo):

1. Es imposible terminarlo sin Gaster, y el último tramo lo da a entender.
2. Se va a su tienda (W3). Él reconoce que se está haciendo el ARG: en vez de vender, ayuda y maneja cosas del exe.
3. Casi terminado, suena un tajo y un golpe en la ventana del juego. Al volver, Gaster no está: está Raymond, que dice que Iron Blue ya es suyo. No sabe qué hacían y no le da importancia, pero echa al jugador. La tienda queda desierta desde entonces.
4. En W0 se abre y se muestra sola una **tienda provisional** con Gaster, que termina de ayudar. Ahora sí se consigue el TASK KILLER.

La tienda de W0 **hereda todo** lo de la de W3 (vender, rezar por Blind, reconocer el Heart Locket, sus capítulos) y se queda (suyo).

Propuesta sobre ese final:

- La pista de que hace falta él: el último candado solo trae media respuesta, con «READ BOTH HALVES» (frase que Gaster ya dice en su tienda).
- El echarte te lleva solo a W0: las tuberías de W0 solo se abren ganando el castillo de su mundo.
- Al programarlo: el juego tiene que seguir sonando detrás del exe (hoy se pausa al perder el foco). El nodo de W0 se añade a mano, sin regenerar el mundo.

**Pantalla completa y ventana** (suyo):

- Cuando se toca la pantalla o el PC del jugador, el juego pasa solo a ventana.
- El resto del tiempo Raymond lo fuerza a pantalla completa, **desde el principio**. Si se intenta cambiar en Opciones, ella lo bloquea.

Propuesta sobre la pantalla:

- Hoy no hay opción de pantalla completa en Opciones (solo Alt+Enter): habría que añadirla, siempre con candado y una frase de ella. Alt+Enter tampoco cambia.
- Pasan a ventana: el evento de la ventana (así siempre se mueve la de verdad), las travesuras y el exe abierto. Al acabar, vuelve la pantalla completa.
- Alt+Tab, Alt+F4 y la tecla Windows no se bloquean nunca. Las pruebas (`Main.isTestRun`) no se fuerzan.

**Propuesta:**

- El exe con WebView2: la página actual sirve casi tal cual. Hay que descargar el SDK de Microsoft (pedírselo antes, con nombre y tamaño).
- El código de la Shutdown Note se escribe en su web tras Unbeatable; antes, ella se ríe.
- La ventana huye al cerrarla, escribe sola en el libro de visitas, comenta lo que se abre y, con el TASK KILLER, se ven cerrarse los cinco procesos.
- Travesuras: aviso de permiso al empezar (**condición mía**: el amigo juega en su PC); solo crea y borra archivos suyos, pocos; no toca cuentas ni chats; Steam solo se cierra sin un juego suyo abierto. El `.bat` no recupera un fondo en presentación o «Contenido destacado» (solo la imagen). Un antivirus puede tomarlo por un virus.

## 5. Tras el final bueno (suyo; lo lleva la sesión principal)

La partida queda **como antes de entrar al nodo de Unbeatable**.

## 6. Sin decidir

- ~~En qué momentos fijos toca el PC~~: W5, los txt del escritorio; W12, el fondo de pantalla; W14, cierra Steam, y con un juego abierto dice cuál es y se burla. Los finales malos no tocan nada. Sin pedir permiso cada vez: un aviso al principio, aceptar o cerrar el juego (él, 25/12).
- ~~Cuánto suben los precios~~: un 25 % (él, 25/12).
- Cómo se hace imposible Cataclysm (en pausa: no entra).
