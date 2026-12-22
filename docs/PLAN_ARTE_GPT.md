# Plan del arte con GPT (21/12/2026)

GPT le hizo a Remilia unos sprites y unos retratos que le gustaron. Con eso cambia el plan: **GPT dibuja los personajes del danmaku** y yo los
reduzco, limpio y meto en el juego. Sustituye a los dibujos míos del punto 30 de `PLAN_CORRECCIONES_W1_W3.md` (maquetas 16b y 16c). Las
referencias que tiene que mirar GPT salen de sus copias de Touhou (scripts en `.claude/maquetas-correcciones-w1-w3/jefas/`), y los resultados van a
`.claude/prompt-gpt-jefas/resultados/`.

**Orden (decisión suya):** 1) Remilia, completa; 2) Reimu y Marisa, todo lo suyo; 3) las jefas que él elija de la lista de abajo; 4) **después**, y
solo después de los personajes, los fondos; 5) un zip nuevo con todo para GPT. Programarlo en el juego va aparte, cuando él lo diga.

## Reglas para todo lo que dibuje GPT

- **Tamaño 48** (decisión suya): las jefas y las jugadoras caben en 48x48 píxeles. Remilia ya salió de ese tamaño (unos 48x46).
- **El estilo a imitar es la Remilia de GPT**, no Tales of Danmaku. Así todos los personajes salen iguales entre sí. ToD sigue de referencia para el
  contorno y la luz.
- Píxeles duros, sin suavizado ni degradados. Fondo magenta plano (#FF00FF) y cada píxel dibujado como un bloque exacto de 8x8 (4x4 en los retratos).
- Que lo baje en **PNG**, no en webp. La de Remilia llegó en webp comprimido y tiene los bordes sucios.
- Las jugadoras se ven **de espaldas**, como ahora y como en Touhou; las jefas, de frente.
- Los rasgos se sacan de la referencia, pero el dibujo es nuevo. Ni se calca ni se copia nada de los juegos de ZUN (regla del 21/12).

## 1. Remilia (castillo 14)

| Pieza | Estado |
|---|---|
| Quieta (4 fotogramas) y moviéndose (4, hacia la derecha; el juego la voltea) | Hecho, pero **rehacer la quieta**: los cuatro están en pose de T, rígidos; brazos más naturales |
| 5 caras de diálogo (neutral, sonrisa, enfadada, chulita, débil) | Hecho |
| PNG original de las dos imágenes | Falta |
| Sus balas: una **lanza roja de luz** larga (para *Crimson Spear*) y un **murciélago** de bala de 2 fotogramas aleteando | Falta |
| **Arte de spell card**: un dibujo grande de medio cuerpo que entra en pantalla al declarar una spell card, como en Touhou 11 | Falta |

## 2. Reimu y Marisa (las jugadoras)

Lo que tienen ahora (de Tales of Danmaku): sprites de 32x32 de espaldas (Reimu 19 fotogramas, Marisa 6), tres trajes que solo cambian de color,
4 caras por traje, el disparo, los orbes que las acompañan y una bomba cada una. Todo se rehace:

| Pieza | Reimu | Marisa |
|---|---|---|
| Sprite de espaldas, 48x48 | Quieta (8 fotogramas, lazo y mangas al viento) y **inclinada al moverse** (4, hacia la izquierda; yo la volteo para la derecha). Hoy no se inclina: es nuevo | Igual, con el sombrero y la escoba |
| Caras de diálogo (también salen en la pantalla de elegir personaje) | neutral, sonrisa, enfadada, chulita | neutral, contenta, juguetona, dura |
| Disparo | amuleto, amuleto que persigue | estrella o misil, y el láser cuando va concentrada |
| Orbe que la acompaña | yin-yang (que gire: 4 fotogramas) | orbe mágico (4 fotogramas) |
| Spell card de la bomba | **Fantasy Seal**: los orbes grandes de colores, redibujados | **Master Spark**: el rayo (principio, tramo que se repite y brillo) y el mini-hakkero |
| Arte de spell card | Dibujo grande que entra al usar la bomba | Igual |

**Trajes (decisión suya): trajes nuevos de verdad, no recoloreados.** GPT investiga y diseña, para cada una, sus versiones de **Kourindou**
(*Curiosities of Lotus Asia*), de **PC-98** y de la **guerra lunar** (*Silent Sinner in Blue*). Con el traje normal son **cuatro trajes por
personaje**: la pantalla de elegir tiene hoy tres, así que habrá que añadir uno. Cada traje lleva sus sprites, sus 4 caras y su arte de spell card.
Los disparos, los orbes y las bombas son los mismos para todos los trajes.

## 3. Jefas (elegidas por él el 21/12)

Cada jefa lleva lo mismo que Remilia: quieta (4) y moviéndose (4) a 48, 5 caras, las balas propias de sus ataques y su arte de spell card.

**Orden de trabajo (su prioridad):** 1 Remilia (terminarla) · 2 Reimu y Marisa (todo) · 3 Sanae · 4 Cirno · 5 Suwako · 6 Koishi · 7 Satori ·
8 Sakuya · 9 Flandre · 10 Mokou · 11 Youmu · 12 Utsuho · 13 Rin · 14 Yuyuko · 15 Kaguya · 16 Aya · 17 Nitori · 18 Alice · 19 Meiling (remasterizada, la última).

| Jefa | Dónde va | Cambia a |
|---|---|---|
| Suwako Moriya | castillo de W1 | Daiyousei, que sale |
| Satori Komeiji | castillo de W2 | Rumia, que sale |
| Cirno | castillo de W3 y donde sale hoy | se remasteriza |
| Rin Kaenbyou | castillo de W4 | |
| Sakuya Izayoi | castillo de W5 | |
| Youmu Konpaku | castillo de W6 | Wriggle, que sale |
| Alice Margatroid | castillo de W7 | |
| Nitori Kawashiro | castillo de W8 | |
| Aya Shameimaru | castillo de W9 | |
| Sanae Kochiya | castillo de W10 | Medicine, que sale |
| Yuyuko Saigyouji | castillo de W11 | |
| Kaguya Houraisan | castillo de W12 | |
| Utsuho Reiuji | castillo de W13 | |
| Remilia Scarlet | castillo de W14 | |
| Koishi Komeiji | jefa sorpresa del castillo de W1X | |
| Mokou | jefa sorpresa del castillo de W2X | W2X no tiene castillo: se hará |
| Flandre Scarlet | jefa sorpresa del castillo de W3X | |

Mystia no está en su lista: se queda como hoy (Tales of Danmaku). **Meiling** se remasteriza, la última (lo confirmó el 21/12); con el reparto nuevo pasa a jefa intermedia de los castillos 5, 13 y 14. Al programarlo habrá que ver qué pasa con las Rumias de los
castillos 4, 7 y 12 (hoy jefas o jefas intermedias) y con Daiyousei en el 8, ya que Rumia y Daiyousei salen.

Lo que le pido a GPT de cada una (rasgos, tamaños y balas), en `.claude/prompt-gpt-personajes/PROMPT_MAESTRO.md`: un solo prompt que se pega una vez; GPT va pieza a pieza por la cola, espera «ok» o correcciones y sigue solo (lo pidió el 21/12). El mismo contenido, prompt por prompt, en `PROMPT_POR_PASOS.md`.

## 4. Fondos (después de los personajes)

Se planean cuando estén los personajes. Huecos que hay hoy: el campo de cada castillo (`danmaku/fields/castleN`, 14), el fondo de sus spell cards
(`danmaku/spells/castleN`, 14) y el marco de la pantalla (`danmaku/frames/castleN`, 14).

## 5. Zip para GPT

Hecho el 21/12: `.claude/personajes-gpt.zip` (carpeta `.claude/prompt-gpt-personajes/`). Lleva la Remilia de GPT como estilo (en webp
convertido; los PNG originales los tiene él), el estilo de ToD de apoyo, una lámina de referencia por personaje sacada de sus copias de Touhou (las de Reimu, Marisa, Cirno y Meiling, con las dos versiones: la de Tales of Danmaku y la de los Touhou originales, como pidió)
(scripts `dump_refs.py`, `ref_sheets2.py`, `current_sheets.py` y `make_prompt_md2.py` en `.claude/maquetas-correcciones-w1-w3/jefas/`), lo que
hay hoy en el juego de Reimu, Marisa y Cirno, y los prompts (`PROMPT_MAESTRO.md`, el que trabaja solo, y `PROMPT_POR_PASOS.md`). Los fondos irán en otro zip, después.

## Lo que habrá que programar (más adelante, cuando él lo diga)

- Sprites de 48: colocar de nuevo los orbes y las balas de las jugadoras y la caja de la jefa. El punto de impacto no cambia.
- Jugadoras inclinadas al moverse; un cuarto traje en la pantalla de elegir personaje.
- El arte de spell card: al usar una bomba y cuando una jefa declara una spell card.
- Las balas nuevas de cada jefa en el atlas del danmaku.
