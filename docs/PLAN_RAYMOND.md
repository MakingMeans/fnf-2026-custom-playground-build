# Raymond: la primera sesión, el código y los finales

> Estado: **programado entero el 24/12/2026** (`docs/specs/raymond.md`, `docs/specs/task-killer.md` y, sus dos batallas, `docs/specs/danmaku.md`); falta su prueba a mano y que él defina los finales y los créditos, que son provisionales. Las maquetas están en
> `.claude/maquetas-raymond/` (local): cinco hojas, `guion.md` (el texto entero), `tecnico.md` (cómo se hace cada cosa en Windows), `killbind.md` (qué trae la canción) y la plantilla de la página. Lo que decidí yo va marcado como **mío**. Los créditos y qué se ve en cada final los define él más adelante.

**Raymond** es una entidad que vive dentro de esta copia de FNF: la Reimu negra (recolor de sus retratos de Touhou 12.3), con el carácter de Reimu Hakurei pero más engreída, egocéntrica y burlona.
Todo lo que dice va en inglés. **El objetivo del juego pasa a ser conseguir el código que la apaga.**

## 1. La primera sesión (partida sin datos)

1. El juego se llama **FNF 2026 Custom Playground** y lleva el icono de FNF vanilla. En vez de la intro sale el fondo de Gaster con Raymond, amable: se presenta y pregunta el nombre de forma incómoda.
2. El jugador lo escribe; ella pregunta si está seguro. **Reimu, Raymond o Gaster cierran el juego.** Después comenta que creía que se llamaba como el usuario del ordenador; si coincide, que es alguien muy honesto.
3. Pide la **key card**, que se «compra» en una página HTML local que se abre en el navegador. Los datos de tarjeta están en `Documentos/VERY_IMPORTANT_STUFF`: son falsos y los genera la build. **Desde el 24/12/2026 ella no los sabe**: es un archivo protegido que no puede leer, y por eso quiere que se escriban en su página. En el
   juego solo quedan dos opciones, meter la key card o abrir la página. Si es incorrecta, se burla.
4. La página, con los datos generados, da la key card para copiar. Al meterla: es válida... y no pasa nada. Raymond se ríe (*baka*): si la key card es buena, es que ha escrito sus datos, y ahora sí los tiene; luego propone una **apuesta**: una canción que
   elige ella. Si gana, no toca nada; si pierde, se queda con la tarjeta, la RAM para minar y el alma. Salen las opciones y las hace desaparecer: no hay elección.
5. **Desde el 24/12/2026 son dos canciones** (lo pidió él): primero **TR-BK**, la que va antes en ese mod y que sí se puede ganar. Raymond sigue hablando de una sola; al ganarla, felicita, hace como que cumple y
   propone un **todo o nada** a cambio de dejar el PC. Tampoco deja elegir, y ahí empieza Killbind. Al acabar TR-BK, ataca con un tajo el icono de BF y luego lo niega; con full combo dice algo especial. Al irse, desaparece sin animación.
   Suena **Killbind** (EVIL B01-K1LL3R). Hacia 1:36 la propia canción quita el control y la vida: no se puede ganar. Perder antes de ese punto da intentos infinitos, con sus burlas en el game over, sin dibujo.
6. En el final obligado se ríe, hay un susto corto, pantalla negra, y el título y el icono pasan a ser los de siempre en adelante: **FNF 2027 Raymonds Revenge** y el icono actual.
7. Ya sin dibujo, dice que aún puede arreglarlo: en la página hay un botón para apagarla, que pide un **código de 32 caracteres**, y tendrá que ir a su mundo a quitárselo. Empieza la intro de siempre, la que
   saldrá cada vez que se abra el juego, a veces con una visita corta de Raymond y el «girls are playing» abajo.

8. Desde el 24/12/2026, al superar el castillo final de cada mundo hay una **charla corta** con ella y deja un txt en su carpeta (él lo pidió; ya programado, `docs/specs/raymond.md`). No adelantan nada de lo que falta por programar; solo que el star
   power le molesta.

**Lo que eligió él sobre las maquetas (23/12/2026):**

| Tema | Decisión |
|---|---|
| Guion | Más cruel, engreída e inquietante, y con más texto |
| Página de la key card | La **web casera de 2003** |
| Killbind | Se porta, sabiendo que su mod dice «no ai okay alright buddy» en la licencia. La primera vez, en **Hard**; se corta a la risa cuando la «tele» se apaga (102,6 s) |
| Susto | La cara de **«El fallo»** (ojos rojos e imagen rota) con el golpe de Too Slow |
| Icono del `.exe` | Que el juego se cierre, se cambie el icono y **se abra solo**. Probado con un programa aparte (71 ms); dentro del juego, por probar |
| Portada tras el susto | Cambia a **«Raymonds Revenge 2027»** |
| Voz y risa | El pitido y la risa que dio él; tres tonos (normal, riéndose, inquietante). **La risa solo suena cuando no se la ve** |
| El botón de apagado de la página | Es un engaño: se pega el código, carga un rato y sale un mensaje tonto que manda a meterlo dentro del juego |

**Reglas de la página y de los archivos (mías, para que la broma no pueda hacer daño):** todo en local, sin una sola petición a la red; los números falsos no cumplen Luhn ni usan el prefijo de ningún banco; los campos no
dejan que el navegador ofrezca tarjetas guardadas; cualquier otra cosa que se escriba se rechaza y se borra, sin guardarla. La build solo escribe dentro de `VERY_IMPORTANT_STUFF`.

## 2. El código

- **Hellbent** (W13) da por todas sus estrellas un **key item nuevo**: una nota especial, distinta de las notas de código que ya hay. Al abrirla se ve el código y se puede copiar; una nota al margen revela que
  **desde la página no se puede desactivar a Raymond**. En las maquetas (mío) se llama «Shutdown Note», tiene un botón `COPY` y se mete en una pantalla propia con `PASTE`, así con mando no hay que teclear 32 caracteres.
- El código se mete **dentro del juego**, al ganar Unbeatable (sección 4).

## 3. Broken Reality: Survive Raymond

Al ganar **Broken Reality** (castillo de Bowser, W13) empieza una **batalla danmaku secreta** contra Raymond, con el sprite de Reimu de Touhou 8 o 9 de rival y **sin música**. No se puede disparar ni tirar bombas: se
aguantan sus cartas hasta que se acaba el tiempo. Es la última misión del nodo, «Survive Raymond».

| Star power | Qué pasa |
|---|---|
| Menos de **200** | Imposible de sobrevivir → **BAD ENDING 1** → créditos. No se abre el Lost World |
| **200** o más | Se puede sobrevivir. Se abre el Lost World |

Mío: una vez superada, no vuelve a salir al repetir la canción.

## 4. El final: Unbeatable

```
Ganar Unbeatable (W14) → se puede meter el código
  Raymond se resiste
  ├─ faltan key items (Heart Locket, Garfield's Plush, Yin-Yang Orb, Love Letter) → recupera su poder → BAD ENDING 2 → créditos
  └─ están los cuatro → segundo danmaku contra ella, ya con disparo y bombas
       → se juega YOU ARE
         ├─ menos de 350 de star power: le quita vida sin parar en la última parte, como Killbind → BAD ENDING 2 → créditos
         └─ 350 o más: se puede ganar, con intentos infinitos
              → última conversación, sin dibujos, solo texto
                ├─ sin TASK KILLER → BAD ENDING 3 → créditos
                └─ con TASK KILLER → GOOD ENDING → se juega DAISUKI → créditos
```

- Tras un final malo se vuelve al mapa **sin perder nada**. Para reintentarlo hay que ganar otra vez esa canción, y Raymond se burla de que vuelvas.
- **You Are y Daisuki se cierran en Freeplay** («? ? ?»): You Are se abre al jugarla contra Raymond; Daisuki, al ver el final bueno.
- El juego tendrá 408 estrellas con lo definido en `PLAN_W4_EN_ADELANTE.md`; la Star Shard de Gaster también suma star power.

## 5. TASK KILLER

El key item que decide el final bueno. No confundirlo con el objeto **Task Manager** (Split Dance).

1. **Gaster**, en la tienda de **W5**, vende un objeto **glitcheado** por **6.767 EXP**. Mío: solo aparece cuando ya se tiene la nota de Hellbent.
2. Es un key item cuya descripción manda escribir **`ARG_SYBER_XXXX`** (cuatro dígitos de esa partida) en la pantalla de códigos.
3. Al escribirlo, en `VERY_IMPORTANT_STUFF` aparecen:
   - un txt con comandos que simulan servir para la build, pero a los que les faltan atributos;
   - un `.env` con esos atributos vacíos, que hay que rellenar;
   - una página HTML con el estilo de la de la key card y **ocho minijuegos** de criptografía. Cada uno da la clave de un atributo.
4. Con todo puesto, se escribe **`VERIFY_BUILD_XXXX`** en la pantalla de códigos (los cuatro dígitos se deducen de una pista en los archivos). La build lee el `.env` y, si los valores son correctos, avisa de que el
   **TASK KILLER** está en los key items.
5. Los dos códigos dejan de servir al conseguirlo. Hasta entonces, volver a escribir `ARG_SYBER_XXXX` **lo regenera todo con otra semilla** y sobreescribe los archivos; los propios documentos lo explican, por si algo se rompe.

**Los ocho minijuegos** (mi propuesta; él eligió ocho, «para sufrir»): César, binario, morse que se oye, Vigenère con la clave escondida en el juego, una imagen con texto oculto, un espectrograma de audio, un mensaje partido entre
varios archivos de la carpeta y un puzle final que junta los demás.

## 6. Por definir con él

> Mientras no lo diga, está puesto lo que elegí yo (24/12/2026): cuatro láminas de pixel art con sus frases, créditos con los mods de origen, tras el final bueno ella no vuelve y el juego sigue igual, y el secreto de los cuatro
> key items es que la sujetan mientras se apaga. A quien se salte la página del botón no se le empuja a probarla.

- Qué se ve en cada final malo, en el bueno y en los créditos.
- Los dos danmakus de Raymond: cartas, nombres y duración.
- El «secreto propio» de los cuatro key items.
- Si el juego cambia algo (título, intro, visitas de Raymond) después del final bueno.
- Si quien lea la nota de Hellbent se salta la página (la nota ya avisa de que no sirve) y se pierde la falsa carga, si hay que empujarle a probarla.
