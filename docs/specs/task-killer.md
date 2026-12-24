# TASK KILLER: el objeto glitcheado, los dos códigos y los ocho candados

> Estado: hecho, pendiente de la prueba del usuario · Última revisión: 24/12/2026
> Qué pidió: `docs/PLAN_RAYMOND.md`, sección 5.

El key item que decide el final bueno. Gaster vende en W5 un objeto glitcheado; su descripción manda escribir un código, que deja en `VERY_IMPORTANT_STUFF` una página con ocho
candados de criptografía y un `.env` que rellenar. Un segundo código comprueba las ocho palabras y da el **TASK KILLER**. No confundirlo con el objeto Task Manager.
Quien deja los archivos no es Raymond ni ella sabe que existen (se intuye que es Gaster, sin decirlo).

## Archivos

| Archivo | Papel |
|---|---|
| `source/backend/TaskKiller.hx` | Todo: semilla, respuestas, los dos códigos, los archivos, la lectura del `.env` y las pruebas |
| `art/raymond/arg.html` | La página de los candados (se edita aquí): web de 2003, imágenes y audio hechos en la propia página |
| `assets/shared/data/raymond/arg.html` | La copia que lee el juego (`python -B tools/build_task_killer.py`, que además comprueba las reglas de seguridad). Huecos: `{{SEED}}`, `{{WORDS}}`, `{{WARDEN}}` |
| `source/states/CodesState.hx` | Manda lo escrito a `TaskKiller.submit` antes que a `codes.json`; la palabra de la tele apagada |
| `source/states/GasterShopState.hx`, `data/gaster_shop/items.json` | El objeto (`glitched_item`, 6767 EXP, `gaster_w5`), su nombre que parpadea y lo que dice Gaster (`bought_glitched`) |

Partida: `taskKillerNumber` (los cuatro dígitos, fijos) y `taskKillerSeed` (ocho cifras hexadecimales, cambia al regenerar). Las dos en `ProgressSetter.STORY_FIELDS`. Los key items,
`glitched_item` y `task_killer` (`keyItems`).

## Comportamiento

- El objeto solo sale en la tienda con la nota de Hellbent (`Items.NOTE_OF_CODE`) y sin el TASK KILLER. Se compra una vez.
- Su descripción en el inventario: `ARG_SYBER_` y el número de la partida (`TaskKiller.describe`).
- **`ARG_SYBER_XXXX`** (con el objeto): semilla nueva y se (re)escriben `eight_locks.html`, `build_ritual.txt`, `.env` (vacío) y `torn_page_1.txt` a `4`. Se puede repetir las veces que haga falta.
- **`VERIFY_BUILD_XXXX`** (después del primero): el número es el de ARG leído al revés y, cada cifra, 9 menos ella. La pista, en `build_ritual.txt`.
- Lee `.env`, `.env.txt`, `env`, `env.txt` y `.env.env`, y se queda con el que menos fallos tenga. Da igual BOM, UTF-16, CRLF, comillas, espacios, mayúsculas, `export` y comentarios.
- Mal: «N of 8 values are wrong.» (no dice cuáles). Bien: «TASK KILLER added to key items»; el glitcheado desaparece de los key items.
- Con el TASK KILLER, los dos códigos se comportan como códigos que no existen.
- La pantalla no abre la página sola: la abre el jugador desde la carpeta.

## Los ocho candados

Las palabras salen de la semilla (`rnd` = FNV-1a de `semilla|qué|i`, sin los 8 bits bajos), igual en el juego y en la página.

| `.env` | Candado | Cómo se resuelve |
|---|---|---|
| `TK_SEAL` | César (3 a 22 pasos) | Girar el anillo hasta leer «THE FIRST SEAL IS …» |
| `TK_HANDLE` | Binario en columnas de bombillas | Cada columna es una letra ASCII, el bit alto arriba (trae la tabla) |
| `TK_PULSE` | Morse que solo se oye (una vela parpadea) | Escuchar, o la versión lenta; trae el alfabeto |
| `TK_WARDEN` | Vigenère | **La clave está en la tele apagada de la pantalla de códigos**: con el objeto comprado, cada 5,5 s asoma una palabra |
| `TK_GLASS` | Palabra en un solo bit (1 o 2) de un solo color, en espejo | Probar color y profundidad de la lente hasta verla y leerla al revés |
| `TK_ECHO` | Espectrograma; la palabra está entre 3 y 8,3 kHz | Play y subir la ventana (deslizador) por encima del zumbido |
| `TK_ORDER` | Cuatro `torn_page_*.txt` | Juntar las líneas por hora y leer sus iniciales: «THE ORDER IS …» |
| `TK_LASTWORD` | Final | De cada una de las siete, la letra que diga la tabla, adelantada en el abecedario; en el orden I a VII |

La clave del Vigenère está en la pantalla de códigos porque es el sitio al que el jugador va sí o sí en ese momento y porque no cambia con el progreso. La página solo lleva el mensaje ya cifrado.

## Invariantes (no romper)

- Todo local. La página, con `default-src 'none'`, sin peticiones, formularios ni campos de texto, y con el pie de que es de un videojuego. **No publicarla.**
- Los «comandos» de `build_ritual.txt` son de un programa que no existe (`nullshrine`); toda línea empieza por `#` o por él y no lleva `& | < > ; $ % ` `` ` ``. Las líneas de las hojas empiezan por `[hora]`.
- El juego solo escribe en `VERY_IMPORTANT_STUFF` (con `Raymond.leave`) y en la partida. Nada personal en esos archivos. Ninguna imagen de Raymond.
- `rnd`, las respuestas y el último candado están en dos sitios (`TaskKiller.hx` y `arg.html`): se cambian a la vez.
- `WORDS` solo lleva letras inglesas; cada letra de `A` a `Z` tiene frases en `LINES`.

## Cómo se prueba

Siempre con `-mute` (partida en memoria, archivos en `raymond_test/Documents/` junto al `.exe`). Argumentos, en `guides/testing.md`: `-codes -tk-route`, `-tk-seed`, `-tk-number`.

## Historial

| Fecha | Cambio |
|---|---|
| 24/12/2026 | Programado entero |
