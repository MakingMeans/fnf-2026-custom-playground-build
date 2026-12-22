# Auditoría de UX del danmaku (22/12/2026)

> Estado: **solo auditoría y maquetas; no se ha programado nada.** Hecha por la noche, a petición del usuario («debes corregir muchas cosas de UX y coherencia
> de estilo en UX de lo que es el danmaku… necesito más maquetas con revisión intensa de UX»). Las maquetas con opciones, en `.claude/maquetas-ux-danmaku/`
> (local; índice en `ux-00-indice.png`). Las líneas de código son aproximadas (`DanmakuState.hx` se está tocando mientras se escribe esto): donde importa va el nombre de la función.
>
> **Respeta lo ya decidido** (`DECISIONS.md`, 19-22/12): pausa y game over como la maqueta 12 (más pequeños, dentro del campo), STAGE CLEAR como la 17-07 con los records
> «History» y Captured/Tries/Best, retratos de elegir personaje los de hoy, y **de las maquetas 17 solo la 17-07**. Nada de esto se vuelve a proponer como cambio:
> cuando una idea toca esas pantallas, va como **pulido** y justificada. Tampoco se usa nada de los juegos de ZUN (ni logo ni kanji «東方…»).

## Sus respuestas (22/12/2026, checklist en cuatro rondas)

> **Nada programado todavía**: antes quiere ver maquetas de lo decidido (`.claude/maquetas-ux-danmaku/decidido/`) y decir sí o no.

| Tema | Elegido | No elegido |
|---|---|---|
| Bloqueo de entrada (ux-11) | 0,5 s en el game over y la pausa con la barra fina, **pero el menú se ve igual que hoy**: sin apagar las opciones ni poner ningún cuadro de fondo (la maqueta ux-11-A le pareció fea por eso) | 0,3 s, nada |
| START en el diálogo con mando (ux-11) | START pasa la línea; se pausa con SELECT o manteniendo START 0,5 s | START pausa, como hoy |
| Leyendas (ux-03) | A + B: teclas que funcionan en cada momento, leídas del dispositivo (teclado o mando) | solo teclado |
| EXTRAS (ux-08) | **Solo scroll**, con el aspecto de hoy (8 filas, contador, flechas, banda arreglada, comas en el Hi) | salto por páginas, tabla o cuadrícula |
| Carta (ux-02) | A: placa oscura detrás del nombre, el bono y la History | franja a 32 px |
| Ayudas (ux-12) | **Las cuatro**: línea en la tarjeta de entrada la primera vez, pista en el primer golpe, aviso LAST LIFE y muescas con «SPELL CARD» en la barra | — |
| Diálogo (ux-04) | A: mantener ESPACIO para saltarlo | saltar lo ya visto |
| STAGE CLEAR (ux-07) | B: sigue saliendo solo, a los 12-15 s, con barra y «ENTER Continue» parpadeando | esperar a ENTER, como hoy |
| Game over (ux-06) | A: misma tabla y palabras que el STAGE CLEAR y subtítulos legibles. Además, **que «Choose Another Heroine» funcione de verdad** (cambiar entre Reimu y Marisa al reintentar) | dónde caíste, ocultar las apagadas, Retry from the Boss |
| Pausa (ux-05) | A: línea de contexto y subtítulos legibles; C: cuenta atrás de 1 s al reanudar y al volver del alt-tab | confirmaciones (doble pulsación o «Is This Truly Alright?») |
| Vidas por reintento (U44) | **Ninguna vida extra**: se reintenta siempre con las de serie (se quita `losses`) | avisar del extra |
| Guía de estilo (ux-01) | **En todo el danmaku**: colores con significado y contraste, una leyenda y un cursor en todas sus pantallas. La pausa y el game over conservan su aspecto de la maqueta 12 | solo en lo que se toque |
| Balas (ux-13) | Ajuste «Background dim» 0 / 25 / 50 %, por defecto 0 | — |
| Invulnerabilidad (ux-14) | A: parpadeo más rápido en el último medio segundo y un aro al acabar | aro todo el rato |
| Selección y menú previo (ux-09, ux-10) | Ninguno de los dos. En su lugar: **vencer el danmaku es la primera misión de cada castillo y da una estrella de star power**, que **se suma** a las misiones de hoy; las partidas que ya lo ganaron la reciben al cargar | — |

Tras ver las maquetas de lo decidido (`.claude/maquetas-ux-danmaku/decidido/`, 22/12/2026):
- **«Choose Another Heroine» también en la pausa** (una fila más; hay que regenerar el atlas `th11_danmaku`). En el game over el cambio ya funciona.
- **«Beat the danmaku» va en la primera fila** del menú previo, encima de «Beat the song normally», pero **no abre caminos**: los caminos siguen dependiendo de la canción. Si eso fuera difícil sin romper los caminos, va en la segunda.
- La estrella del danmaku **solo se gana desde el mapa** (ganarlo en EXTRAS no la da).
- **La R del mapa no existe** y no debe volver (se quitó el 21/12): la estrella del danmaku no se borra con nada.

## Segunda pasada (22/12/2026, con la crítica de `AUDITORIA_UX_DANMAKU_REVISION.md`)

Cada cambio respecto a la primera versión lleva la marca **[Rev]**. Resumen:

| Qué | Antes | Ahora |
|---|---|---|
| Tiempos de un reintento | 1,5-2,5 min de oleadas + «minutos» de diálogo | **40-60 s** de oleadas (`bossAt` 38-58 s) + **~4,6 s** de texto tecleado (110-217 letras a 35/s) y 5-7 pulsaciones: **~10-20 s de diálogo** |
| «Doble ENTER pierde 65-321 s» | U17 alta | **Falso**: la pausa empieza en RESUME; hace falta ↓ + ENTER. 65-321 s son los tiempos *límite* de las fases. U17 → media |
| B-02 (vidas por reintento) | «se borra al ganar o salir» | `losses` solo se borra en `win()`; **`finish()` no lo toca**: persiste todo el proceso (resquicio). Pasa a U44 |
| U01 | el remix se salta el danmaku | El remix está bloqueado hasta ganar la normal: **no hay caso**. U01 → media, sin la frase del remix |
| Contrastes | «suspende» con 4,5 : 1 en todo | **3 : 1 desde 24 px (o 18,7 px en negrita)**: `4854FF` (3,2) y las frases de la pausa (3,4-4,0) **no suspenden**; Continue apagado (1,4) está exento y lo pidió el usuario. Sí fallan los **subtítulos pequeños no elegidos**: 3,15 : 1 (game over), 3,8 (pausa) |
| «Music 6E6E8C» y controles `5A5A72` | fallaban 3,5 y 2,5 | Eran de ExtrasState. En el panel son `8C8CAA` (5,1 : 1) y `B4B4D2` (8,3 : 1): **correctos**. Atenuarlos los **empeora** |
| FPS en EXTRAS | defecto | Es el ajuste del usuario (`showFPS`): **quitado** |
| Familias y colores | 5 familias, ≈60 literales | **3 familias** dentro del danmaku (Sburbits, Press Start 2P, atlas TH11); **54 literales únicos** (DanmakuState 40, Select 15, Extras 10) |
| U07 (diálogo desborda) | media | **Verificado que no desborda** (1 de 153 líneas llena 3 y cabe): baja |
| «Last used» en el selector | +1 campo | **Ya existe** (`lastCharacter` / `saveChoice` preselecciona) |
| B-01 (banda en EXTRAS) | bug confirmado | Es el contorno negro de 2 px del texto sobre el borde: **cosmético** |
| Problemas que faltaban | — | **U35-U44**: mando, entrada sin bloqueo, ayuda de la 1.ª vez, LAST LIFE, balas/daltonismo, invulnerabilidad, aviso normal → carta, alt-tab, leyendas que dicen teclas que no funcionan |
| Maquetas | opciones B/C que reabrían 17-01…17-06 | Cada opción lleva `[funcional]`, `[pulido]` o `[reabre 17-0X]`; las que reabren van al **anexo** (`ux-99`) |

## 0. Cómo se ha hecho

- Código leído: `DanmakuState.hx` (HUD, diálogo, barra, cartas, menús, STAGE CLEAR), `DanmakuSelectState.hx`, `ExtrasState.hx`, `DanmakuData.hx`, `DmPlayer.hx`,
  `HakureiStyle.hx`, `PauseSubState.hx` y `OverworldState.openPreSong`; los 14 `castleN.json` (diálogos, fases, nombres de carta).
- Capturas ya hechas: `.claude/maquetas-correcciones-w1-w3/base/`, maquetas 11a-17 y `scratchpad/shots/` (las de las 02:42 del 22/12 son las más actuales). **Las
  capturas nuevas (fase 2) esperan al archivo `.claude/ux-go.txt`**; lo que falte por ver en vivo está marcado «verificar» y en la sección 6.
- Medidas hechas con Python sobre los valores del código y sobre los píxeles de las capturas (contraste = relación WCAG sobre el fondo del panel, `#122026`, o el velo de la pausa).
- Criterio: diseñador de UX de videojuegos a 1280x720, mando o teclado, sesiones repetidas (un danmaku se juega muchas veces: reintentos, EXTRAS).

## 1. El flujo y lo que cuesta (pulsaciones)

```
MAPA (castillo) ──ENTER── menú previo (Undertale) ──PLAY── Elegir personaje (ToD) ──ENTER── [fundido 0,5 s] ── NIVEL ── STAGE CLEAR ── canción
MENÚ PRINCIPAL (Hakurei II) ── EXTRAS (↓×3, ENTER) ── lista (ToD) ── ENTER ── Elegir personaje ── ENTER ── [fundido] ── NIVEL ── STAGE CLEAR ── EXTRAS
NIVEL: tarjeta de entrada 2,2 s ─ oleadas ─ jefa entra (música nueva) ─ diálogo (5-7 líneas) ─ fases/cartas ─ muerte → (0 vidas) GAME OVER → RESTART (1 pulsación) → NIVEL otra vez desde el segundo 0
PAUSA: ENTER/ESC → [Resume | Restart | Back]  (Restart y Back: **1 pulsación, sin confirmar**)
```

| Camino | Pulsaciones hasta jugar | Lo que se repite en cada reintento |
|---|---|---|
| Mapa → danmaku | 3 (ENTER en el nodo, PLAY, ENTER «Fight») + 0,5 s de fundido | — |
| EXTRAS → danmaku | ~6 (menú: 3 abajo + ENTER; lista: ENTER; elegir: ENTER) | — |
| Tras un game over | **1** (RESTART viene elegido) | tarjeta de entrada (2,2 s), **todas las oleadas, todo el diálogo (5-7 líneas, sin saltar) y la jefa entera** |
| Reiniciar desde la pausa | 3 (ENTER abre, ↓, ENTER acepta: **la pausa empieza en RESUME**) sin confirmación | lo mismo |

Duración de un intento fallado **[Rev]**: la última oleada sale entre el s 33 y el 52 y la jefa entra (`bossAt`) entre el s 38 y el 58 (castillo 1: 51; 3: 56; 12: 40; 14: 38). Un reintento repite
**40-60 s de oleadas + ~4,6 s de texto tecleado + 5-7 pulsaciones (≈ 10-20 s de diálogo)**. Los «65-321 s» de las fases son los tiempos *límite* de la jefa (lo que dura el intento si no se cae), no lo que dura un intento fallado.

## 2. Medidas

### 2.1 Tipografías en el recorrido mapa → danmaku → victoria

> **[Rev]** Dentro del danmaku hay **tres** familias; las otras dos (Undertale, Airnt) son del mapa y del menú principal.

| Pantalla | Fuente(s) | Tamaños (px de ventana) |
|---|---|---|
| Menú previo a la canción (mapa) | DTM-Mono / Undertale (`UndertaleUI`) | 32 |
| Elegir personaje | Sburbits + Press Start 2P (PS2P) | 48, 32, 16 |
| EXTRAS (entrada desde el menú **rosa Airnt**) | Sburbits + PS2P | 48, 32, 16 |
| HUD del nivel | Sburbits + PS2P | 48 (título, reloj), 32 (rótulos, diálogo), 16 (carta, bono, historia, jefa, música, valores) |
| Pausa y game over | **Gabriola + Bahnschrift dibujadas en el atlas** (`pause/th11_danmaku`) y, en el resumen, Sburbits 16 | frases ≈ 30-39 px de alto a escala 0,65-0,72; nombres ≈ 18-21 |
| STAGE CLEAR | Sburbits + PS2P | 64, 32, 16 |

→ **Cinco familias en una misma partida** (Undertale, Sburbits/PS2P, Gabriola/Bahnschrift, Airnt/Eurostile del menú que lleva a EXTRAS, y Sburbits a 16 como «letra pequeña» de todo). Las
fuentes nítidas solo a múltiplos (Sburbits 16/32/48, PS2P 8/16/24): **no existe 24 en Sburbits ni 8 legible**, de ahí que casi todo lo secundario caiga en 16.

**Textos de 16 px (8 px de fuente a x2) en pantalla:** nombre de la jefa, nombre de la carta, bono, historia, línea de música (dos líneas), valores de la tabla de resultados,
etiquetas de resultados, línea RECORD, «NEW HI SCORE!», filas secundarias de EXTRAS, datos de la jefa en EXTRAS, «Sold by Gaster», contador «1 / 3» de trajes y los resultados del
game over. Son **≥ 25 textos**; el 70 % de ellos se lee en reposo, pero **cuatro** (carta, bono, historia, jefa) se leen en mitad de una lluvia de balas (U11).

### 2.2 Colores (literales en el código)

> **[Rev]** Cuenta real: DanmakuState 40, Select 15, Extras 10, **54 únicos** (antes 48/15/11/≈60). Regla de contraste: **4,5 : 1** para texto normal y **3 : 1 desde 24 px (18,7 px en negrita)**; lo deshabilitado está exento. Base de las medidas: el panel real (`#122026`) para el HUD y el velo de la pausa/game over para sus menús; sobre negro puro salen cifras más altas (ver ux-01).

`DanmakuState` 48 colores distintos, `ExtrasState` 11, `DanmakuSelectState` 15 → **≈ 60 literales** para tres pantallas. Solo de **gris/lavanda** hay **once** casi iguales:
`B8B8B8, 9A9A9A, 888888, 707070, C8C8C8, C8C8DC, D2D2E1, B4B4D2, AAAABE, 8C8CAA, 9A9AB4`. Los acentos de significado sí son pocos y claros (oro `FFD700` = título/jefa; amarillo
`FFF200` = Hi-Score; violeta `D561FF` = vidas; verde `82FF58` = bombas; rojo `FF3838` = poder; azul `4854FF` = puntos; cian `9CEBFF` = jefa/bonus conseguido) pero el **rojo** significa
cuatro cosas (poder, reloj en peligro, carta en la barra, STAGE CLEAR) y el **azul** otras tres (puntos, títulos de EXTRAS/elegir, historial).

Contraste sobre el fondo del panel (`#122026`) y sobre la pausa (velo negro, `#08080C`):

| Color | Uso | Contraste |
|---|---|---|
| `4854FF` | etiqueta «Point» | **3,2 : 1** (suspende; los demás rótulos de color ≥ 4,7) |
| `6E6E8C` / `5A5A72` | filas no elegidas / cerradas en EXTRAS | **3,5 : 1 / 2,5 : 1** |
| `5A5A60` | «Fight» apagado al no tener el traje | 2,5 : 1 |
| `707070` (`MENU_DIM`) | opción no elegida de pausa y game over | 3,4 : 1 (4,0 sobre el velo) |
| `383838` (`MENU_OFF`) | opción que no existe (Continue, Save Replay) | **1,4 : 1 (1,7 sobre el velo)** — casi invisible |
| el resto (`FFD700`, `FFF200`, `82FF58`, `8C8CAA`, `B4B4D2`, `9CEBFF`…) | rótulos y valores | 5,2-14,5 : 1 (bien) |

La diferencia entre «no elegida» y «no existe» en la pausa es de solo **2,4 : 1** entre sí.

### 2.3 Tiempos (código)

| Qué | Tiempo | Forma |
|---|---|---|
| Entrada de pausa / salida | 0,20 s / 0,15 s | **a saltos** (6 / 4 pasos, de ToD) |
| Entrada del game over / salida | 0,40 s / 0,25 s | a saltos (12 / 8 pasos) |
| Pausa de las canciones (TH11) | 0,25 s | **suave** (`quartOut`) |
| Tarjeta de entrada del nivel | 0,25 in, 2,2 s, 0,5 out | fundido |
| Declarar carta | 0,5 s aparece, 2 s fija, 0,8 s sube; en la esquina a los 2,5 s | tween |
| Destello blanco de carta | alfa 0,7, decae 3/s (≈ 0,23 s) | **no respeta «Flashing Lights»** (U20) |
| Golpe: sacudida | 0,3 s (0,01); bomba 0,6 s; muerte de jefa 1,6 s (0,012) | sin opción |
| Deathbomb | 0,15 s | — |
| STAGE CLEAR | rótulo 0,36 s; tarjeta **+1,4 s**; espera **5,5 s**; sale 0,5 s; negro 0,5 s | ENTER salta la espera pero no antes de 1,8 s |
| Elegir personaje: apertura / cierre | 0,55 s; fundido a negro 0,5 s | — |
| EXTRAS ↔ elegir | 0,35 s | por los lados |

### 2.4 Sonidos de menú (¿qué suena en cada sitio?)

| Pantalla | Mover | Aceptar | Volver / reanudar | Abrir |
|---|---|---|---|---|
| Menú principal, EXTRAS, elegir personaje | `touhou/menu_select` | `touhou/menu_ok` | `touhou/menu_cancel` | — |
| Pausa de las canciones | `touhou/menu_select` | `touhou/menu_ok` | `touhou/menu_cancel` (también Resume) | `touhou/pause` |
| **Pausa y game over del danmaku** | **`danmaku/menu_move`** (ToD) | **`danmaku/menu_select`** (ToD) | **`danmaku/menu_select`** (hasta para Resume y ESC) | **`danmaku/menu_pause`** (ToD) |

→ La pausa del danmaku **se ve** como la TH11 y **suena** como ToD, y es la única pantalla del danmaku sin el juego de sonidos del resto (U23).

### 2.5 Indicaciones de controles (cinco formatos)

| Dónde | Formato | Ejemplo |
|---|---|---|
| HUD (panel derecho) | rótulo gris 32 + teclas PS2P 16, leídas de las opciones | `Move  ARROWS / WASD` |
| Elegir personaje | tecla oro PS2P 16 + verbo blanco 32, **escritas a mano** (no leen las opciones) | `ENTER Fight` |
| EXTRAS | **nombres de acción, no teclas**, gris 32 | `ACCEPT play     BACK return` |
| STAGE CLEAR | verbo con tecla, oro 32 | `ENTER  Continue` |
| Menús Hakurei II (resto del juego) | tecla rosa + verbo, Airnt | `ESC BACK` |

## 3. Problemas

Gravedad: **A**lta (bloquea, frustra o rompe una promesa de UX) · **M**edia (empeora la experiencia o la coherencia) · **B**aja (pulido). Entre paréntesis, la maqueta
que ofrece soluciones (`ux-NN` en `.claude/maquetas-ux-danmaku/`).

### 3.1 Antes del nivel

**U01 · M · Menú previo del mapa: no avisa del danmaku.** **[Rev]** baja de A a M: el remix está bloqueado hasta ganar la normal (no hay «salto» del danmaku), y el castillo se ve **una vez** («solo la primera vez», `markSeen` al empezar): el récord de la 17-07 aún no existe en esa pantalla.
Pantalla: menú previo a la canción del castillo (Undertale) → PLAY.
Falla: el menú enseña Length / Difficulty / EXP / Best / Mechanics de la **canción**; PLAY lleva, sin ninguna palabra, a un nivel de balas que **hay que ganar** para llegar a esa
canción. Un jugador que quería la canción se encuentra otro juego (y 2-5 min de jefa) por sorpresa.
Prueba: `OverworldState.openPreSong` (`if (!remix && DanmakuData.pendingFor(node)) startDanmaku`); `PreSongSubState` no menciona «danmaku» (grep vacío); captura `maquetas-plan-siguiente/base/presong-ursed.png`.
Propuesta: una fila «Castle danmaku — win it first / Cleared» y el botón «PLAY» con su sub-rótulo; (sin «skips»; sin «Best»: la primera vez no hay récord). **ux-10.**

**U02 · A · EXTRAS no escala: tres filas hoy, catorce en el plan.**
Pantalla: EXTRAS (lista).
Falla: filas de 60 px desde y=134 → la fila 10 ya cae fuera de los 720 px, y no hay desplazamiento, barra ni páginas. Está apuntado en `BACKLOG.md` pero no resuelto, y el plan es de 14 niveles.
Prueba: `ExtrasState.create` (`134 + i * 60`, `band.y = 124 + selected * 60`), `DanmakuData.LIST` con 3; `docs/specs/danmaku.md` «más de tres necesitan que la lista se desplace».
Propuesta: lista con ventana de 6-7 filas y barra, o agrupada por mundo/castillo, o cuadrícula de fichas. **ux-09.**

**U03 · B · Elegir personaje: tarjeta no elegida apagada y una leyenda escrita a mano.** **[Rev]** «Last used» ya existe (`lastCharacter`/`saveChoice` preselecciona); el récord en la selección reabre la 17-06 y se retira.
Falla: «Speed» en estrellas (3 / 4 de 5) sin decir que existe FOCUS (la velocidad cae a 60/70), ni cuánto pega cada disparo; nada del nivel que se va a jugar (record, jefa, cartas, tiempo
mejor) aunque sobra sitio bajo las fichas; la leyenda `<> Character · ^v Outfit · ENTER Fight · ESC Back` está **fija en el código**, no lee las opciones, y no dice cómo se compra
un traje cerrado (solo «Sold by Gaster»; ENTER suena `invalid` sin más).
Prueba: `DanmakuSelectState.create` (`legend(72, '<>', …)`), `DmCard` (`SPEEDS`, `SHOTS`), captura `dm_select.png`.
Propuesta: línea con los records del nivel (misma de EXTRAS), «Focus 60 / 70» y leyenda leída de las opciones. **ux-10.**

**U04 · B · Pulido de EXTRAS.**
(a) ~~contador de FPS~~ **[Rev]** quitado: es el ajuste `showFPS` del usuario y EXTRAS lo respeta a propósito; (b) `HI 3046110` sin comas, mientras
el HUD y el STAGE CLEAR escriben `3,046,110`; (c) «Reach this castle to unlock it» a 16 px en gris 3,5 : 1; (d) no hay ratón ni rueda (el menú principal sí los tiene); (e) el nombre de la jefa en la tarjeta (48 px, oro) se parece más a un título que a un dato.
Prueba: `ExtrasState.refresh` (`Std.string(Std.int(hi))`), `ExtrasState.create` (no toca `Main.fpsVar`), captura `extras_9.png`.
Propuesta: arreglar a mano en la misma pasada que U02 (ux-09).

### 3.2 Entrada al nivel y diálogo

**U05 · M · El diálogo se repite entero en cada reintento y no se puede saltar.** **[Rev]** baja de A a M: son ~10-20 s por reintento, no «minutos».
Pantalla: justo antes de la jefa, cada intento.
Falla: 5-7 líneas de 37-61 caracteres a 35 letras/s (ENTER/Z solo pasa línea a línea). Perder repite el nivel entero **con** el diálogo. Tras el tercer reintento es puro castigo,
y el resto del juego ya tiene el patrón de solución: **`objects.HoldToSkip`** («Hold SPACE to skip», círculo que se rellena en la esquina de abajo a la derecha de la ventana, `vcr.ttf` 20 px, acción `dodge`) en los vídeos y cutscenes. **[Rev]** No es Z (Z es disparar) y hay que parametrizar su posición/acción (~40 líneas).
Prueba: `DanmakuState.updateTalk/nextLine` (sin salto); `HoldToSkip.hx`; JSON (`dialogue`: 5-7 líneas por jugable).
Propuesta: mantener ESPACIO para saltar todo, y/o saltar lo «ya visto» por (nivel, jugable) (no por `losses`). **ux-04.**

**U06 · M · Leyenda «Pause ENTER / ESCAPE» falsa durante el diálogo.**
Falla: en el diálogo ENTER **avanza el texto** y no pausa (`!(phase == 'talk' && controls.ACCEPT)`); solo ESC pausa. La leyenda del panel sigue diciendo ENTER. Y Z (disparo) también pasa línea.
Prueba: `DanmakuState.update` (condición de pausa), `buildHUD` (`keyNames('pause')`).
Propuesta: durante el diálogo la leyenda dice lo que funciona (ver U35: con mando START es aceptar *y* pausa). **ux-03.**

**U07 · B · Cuadro de diálogo: una línea de 3 líneas llena la caja.** **[Rev]** Verificado: 1 de 153 líneas ocupa 3 y la caja de 158 px la aguanta; solo roza el borde. Pulido, no defecto.
Falla: el texto va a 32 px en 466 px de ancho (≈ 29 caracteres por línea con Sburbits 32) desde y=608; una línea de 61 caracteres ocupa 3 líneas (~36-38 px cada una) → termina hacia
y≈716-720 mientras la caja acaba en 712 y la ventana en 720. En `castle1`, `castle2` y `castle3` hay líneas de 55-61 caracteres.
Prueba: `buildTalk` (caja `16, 554, 640x158`; `talkText` en `182, 608, 466`), `castle1/2/3.json`. **Verificar** con captura (fase 2).
Propuesta: caja 8-12 px más alta o texto con salto equilibrado (ux-05).

**U08 · B · La tarjeta de entrada cubre la zona donde ya pueden entrar enemigos.**
Falla: banda negra al 70 % de ancho de campo y 2,2 s en el centro; si la primera oleada llega antes de que se desvanezca, aparece bajo la banda. Además el rótulo pequeño
(PS2P 16, «CASTLE 3») apenas se distingue. **Verificar** en vivo. *(No es la maqueta 17-04: no pide título nuevo, solo comprobar el solapamiento.)*

### 3.3 HUD en partida

**U09 · A · El nombre de la carta, el bono y la historia: 16 px, sin placa, en la esquina de arriba a la derecha, sobre las balas.**
Falla: es **el único texto que cambia de significado durante el ataque** (qué carta es, cuánto vale, si se ha perdido) y está en el sitio y tamaño peores: 16 px (la mitad del nombre al declararla,
32), contorno de 1 px, sin placa, justo donde pasan balas y fondos claros (el campo de Daiyousei es verde y amarillo). En las capturas de `cap_sheet.png` se pierde. «Bonus Failed» pasa a gris `888888`
(4,8 : 1) sobre un fondo cambiante. El historial («History 3 / 5») se lee peor aún. Esto **no** es la declaración de la 17-02 (que no gustó): es el estado en reposo.
Prueba: `buildHUD` (`spellText`, `bonusText`, `historyText` a 16, `hudText(... border 1)`), capturas `c3card_18.png`, `cap_sheet.png`.
Propuesta: placa semitransparente tras las tres líneas (mínima); o nombre a 32 en una franja bajo la barra; o mover todo al panel. **ux-03.**

**U10 · M · Barra de la jefa: 6 px de alto, nombre a 16 px.**
Falla: la única información de «cuánto le queda» es una línea de 6 px blanca/roja de 440 px sobre un campo cambiante (placa al 75 %). El nombre de la jefa (16 px, cian) y las estrellas
de barras (gemas de 22 px de paso) están pegadas a ella. Los segmentos blanco y rojo se distinguen por color y no por forma (daltonismo rojo/blanco: se distinguen por luminosidad, pero sin marca de «aquí empieza la carta»).
Prueba: `buildBossBar` (`BAR_H = 6`), `updateBossBar`.
Propuesta: barra 8-10 px con muesca entre tramos y nombre a 32 con la jefa; opcional. **ux-03 (variante) / ux-04.**

**U11 · M · El panel derecho: 170 px permanentes para unos controles que ya se saben y ritmo vertical irregular.**
Falla: «Move / Shoot / Bomb / Focus / Pause» ocupa **y=470-630** siempre (en la 1.ª vez útil, en la 20.ª ruido) mientras lo que cambia (carta, bono, historia, tiempo, jefa, records) se amontona
dentro del campo. Los pasos verticales son 36 px (Hi-Score, Score, Power…), 32 (controles) y 54 (entre grupos), y los valores PS2P 16 se alinean a ojo (+8 y +4 px respecto a su rótulo).
La línea «Music:» (16, 2 líneas) cambia sin aviso al entrar la jefa y los títulos largos se cortan a la derecha.
Prueba: `buildHUD` (filas `146/182/236/272/326/362/398`; `470 + i * 32`; `valueText` `+8`; `musicText` en `662`).
Propuesta: los controles se atenúan tras unos segundos o salen a la pausa; el hueco lo usa la carta/records. **ux-04.**

**U12 · B · Color con varios significados y un azul justo.** **[Rev]** `4854FF` = 3,2 : 1 en texto de 32 px **cumple** el 3 : 1 de «texto grande»; sigue siendo poco cómodo y el rojo/gris repetidos siguen siendo ruido.
Falla: ver 2.2. «Point» a `4854FF` es 3,2 : 1; el rojo es poder, peligro, carta y STAGE CLEAR; once grises.
Propuesta: paleta con significado (guía de estilo, ux-01), azul de puntos `7C8CFF` (5,7 : 1).

**U13 · M · Golpe, poder, bomba y vida: casi todo el feedback es sonido.**
Falla: al ser golpeada hay 14 chispas, 0,3 s de sacudida y el sonido `death`; **las estrellas de vida no animan** y el panel está a 600 px del personaje; con 0 vidas no hay aviso de «última vida»
(el siguiente golpe es el game over y la pantalla no lo dice, salvo no tener estrellas). Subir de nivel de poder suena (`danmaku/power`) pero no se ve (ni «MAX» al llegar a 4.00); una vida o bomba
extra suena y se enciende una estrella sin destello; los puntos de los objetos suman en silencio (en el género salen cifras). Mientras, la deathbomb (0,15 s) tiñe el cuerpo `FF8080` apenas.
Prueba: `die()` (`burst(...14)`, `camField.shake(0.01, 0.3)`), `collect()` (solo `FlxG.sound.play`), `updateHUD()` (sin animación).
Propuesta: tres niveles (mínimo: parpadeo de la estrella; medio: + aviso «POWER UP / MAX» y «Extend» en el campo; alto: + borde del campo que pulsa y cifras de puntos). **ux-12.**

**U14 · B · Roce (graze) y bonos: solo contador.**
Falla: el roce suena (tic cada 0,05 s) y suma 1 al contador del panel, pero no se ve nada alrededor del personaje; el bono de la carta cae del 100 al 30 % sin ninguna marca de ritmo. Nada de esto es grave; en TH
se ve la chispa del roce.
Propuesta: chispa pequeña en el roce (mínima de ux-12).

**U15 · M · «Flashing Lights» y sacudidas.**
Falla: el destello blanco al declarar cada carta (`spellFlashAlpha = 0.7`) **no mira `ClientPrefs.data.flashing`** (solo el Master Spark lo hace); las sacudidas (0,006-0,012; hasta 1,6 s en la muerte de la jefa)
no tienen opción. En los 14 niveles hay 34 cartas declaradas.
Prueba: `declareSpell` (`spellFlashAlpha = 0.7`), `updateSpellBg`; `grep flashing DanmakuState.hx` → solo en `updateSpark`.
Propuesta: con la opción apagada, destello al 25 % (como la intro) y sacudida a la mitad.

**U16 · B · Aviso de jefa y cambio de música sin marca.**
Falla: al entrar la jefa cambia la música (fundido de 1 s) y la línea «Music:» del panel, sin ninguna señal; solo se sabe que empieza porque se mueve. (No pide el título del nivel de la 17-04.)
Propuesta: toast pequeño «♪ título» 3 s en la esquina del campo en cada cambio (ux-12, opción C), y la línea del panel pasa a ser lo que cambia.

### 3.4 Pausa

**U17 · M · Reiniciar y salir sin confirmación; reanudar sin margen.** **[Rev]** baja de A a M: `openMenu('pause')` pone `menuSel = 0` (RESUME), así que un ENTER de más **reanuda**; para perder el intento hay que pulsar ↓ y aceptar. Donde el riesgo sí es real es el **game over** (RESTART elegido de entrada), ver U36.
Falla: `RESTART` y `BACK TO MAP / EXTRAS` ejecutan al aceptar (↓ + ENTER). La pausa de las canciones sí pregunta
(«Is This Truly Alright?»). Y **Resume** devuelve el juego al instante, con balas en pantalla: sin cuenta atrás ni invulnerabilidad (`resume()` solo quita `paused`).
Prueba: `updateMenu` (`closeMenu(function() { switch (choice) … })`), `resume()`.
Propuesta: confirmar. **[Rev]** `confirm/yes/no` están en `pause/th11` pero **no** en `pause/th11_danmaku`: hay que regenerar el atlas (`tools/build_pause_th11.py`, necesita `th11.dat` del usuario) a escala 0,72, o confirmar con doble pulsación en Sburbits («Restart? ENTER again») sin atlas; y 1 s de reanudación. **ux-05.**

**U18 · M · La pausa se ve TH11 y suena ToD.**
Ver 2.4. «Resume» suena como «aceptar» y no como «cancelar»; el sonido de abrir es otro que el de las canciones. **Propuesta:** `touhou/pause`, `touhou/menu_select/ok/cancel`.

**U19 · M · Subtítulos pequeños no elegidos < 4,5 : 1.** **[Rev]** Antes decía «lo apagado casi no se ve»; lo apagado (`MENU_OFF` 1,4 : 1) está exento por ser *deshabilitado* **y el usuario pidió «las apagadas mucho más oscuras»**. Lo que sí falla, medido sobre `pausa.png` y `game-over.png`: los subtítulos de 16 px de las opciones **no elegidas** son 3,15 : 1 (game over, olivas `~(105,97,18)` sobre `~(13,6,19)`) y 3,8 : 1 (pausa); «Continue» apagado 1,5 : 1 (se deja).
Frases grandes de la pausa (30-39 px, `707070` = 3,4-4,0 : 1): cumplen 3 : 1. Propuesta: subir solo los **subtítulos** no elegidos a ≥ 4,5 : 1 y dejar las apagadas como están. **ux-06.**

**U20 · B · En la pausa no hay contexto.**
Falla: la pausa de las canciones enseña canción, dificultad y fallos arriba a la derecha; la del danmaku no enseña nada del nivel (ni tiempo, ni carta, ni vidas), y no se puede cambiar de personaje
(solo desde el game over). Animación a saltos de 6-12 pasos frente al fundido suave de la pausa de las canciones (0,25 s `quartOut`): se nota al pasar de una a otra.
Propuesta: línea fina «Castle 3 · Cirno · 01:12» bajo el título; mantener los saltos solo si se decide que el danmaku es «ToD».

### 3.5 Game over

**U21 · M · Perder repite el nivel entero.** **[Rev]** baja de A a M: son 40-60 s de oleadas + ~15 s de diálogo, no 90-150 s.
Falla: con 0 vidas, el siguiente golpe es el game over, y RESTART vuelve a empezar **desde la primera hada** y con diálogo. La jefa sola tiene un tiempo límite de 65-321 s según el castillo. La red de seguridad (+1 vida por intento)
alivia pero no resuelve; «reintentar desde la jefa» está apuntado en `DECISIONS.md` como **no hecho**. Es una decisión de diseño, no solo de UX; se presenta como opción en la maqueta del game over.
Propuesta: «Retry from the boss» **solo si ya llegaste a la jefa**, sin guardar nada más. **[Rev]** `-dm-from` es solo `#if debug`: hay que implementarlo (120-180 líneas). **ux-06 (opción marcada como decisión de diseño).**

**U22 · M · Resumen: etiquetas, mayúsculas y alfa distintos a los del STAGE CLEAR.**
Falla: el game over dice `OBTAINED SCORE · PLAYING TIME · NO OF MISSES · NO OF BOMBS USED` (mayúsculas, orden de ToD) y el STAGE CLEAR `Stage Score · … · Misses · Bombs Used · Playing Time`: **mismos datos, distinto
orden y distinta redacción**; además 16 px al 50-80 % de alfa. Se conserva el resumen (decisión del usuario), solo se unifica.
Prueba: `resultRows()` y `buildStageClear()`; capturas `over_16.png`, `clear_18.png`.
Propuesta: la misma tabla en las dos pantallas (ux-07/ux-08).

**U23 · B · ESC no hace nada en el game over.**
Falla: en la pausa ESC reanuda; en el game over ESC no responde (solo ENTER), y las cinco opciones piden recorrerlas. Propuesta: ESC = «Back to Extras/Map» con la misma confirmación (ux-06).

### 3.6 STAGE CLEAR

**U24 · M · Se va solo a los 5,5 s, y la tarjeta solo está 4 s a la vista.** **[Rev]** La 17-07 aprobada **sale sola y ENTER acelera**: eso se mantiene; el problema es solo la duración (A → M).
Falla: `CLEAR_SHOW = 5.5` desde que cae la jefa, pero la tarjeta (12 cifras, 3 filas de récords, total) entra a **+1,4 s**; son ~4 s para leer 15 números y no hay forma de pausar. En el camino desde el mapa, además, salta
directo a la canción. TH11 espera una tecla en los resultados.
Prueba: `CLEAR_SHOW`, `CLEAR_CARD_AT`, `updateOutro` (`outroTime >= CLEAR_SHOW && player.y < -40`).
Propuesta: salida automática a 12-15 s **con barra visible** y «ENTER Continue» que **parpadee** al poder pulsarse; sin renombrar filas. «Esperar a ENTER» solo como variante que cambia lo aprobado. **ux-07.**

**U25 · M · Dos «cartas capturadas» distintas en la misma tarjeta.**
Falla: «Spell Cards Captured 1 / 2» (esta partida) y «RECORD Captured 1 / 2» (histórico) casi iguales, a 16 px, en dos zonas. Se entiende mal cuál es cuál.
Propuesta: renombrar («This run» / «Best ever») y poner el récord al lado del dato. **ux-08.**

**U26 · B · Jerarquía de la tarjeta.**
Falla: «CLEAR BONUS» (arriba, 16 px en PS2P) y «Total Score» (32 + 16) compiten; el récord (una línea de 6 trozos) no tiene columnas. Pulido, sin cambiar la 17-07 (ux-08).

### 3.7 Coherencia global (lo que pidió)

**U27 · A · Cinco leyendas de controles distintas (ver 2.5).**
EXTRAS enseña **«ACCEPT / BACK»**, que no son teclas del teclado; elegir las escribe a mano; el HUD lee las opciones; el STAGE CLEAR otra. **Propuesta:** un único componente de leyenda
(`tecla` dorada PS2P 16 + verbo Sburbits 32 blanco, leídas de las opciones, `ENTER/ESC` en pantallas de menú) usado en las cinco pantallas. **ux-01 / ux-09 / ux-10.**

**U28 · M · Tres familias y 16 px como «letra para todo» (ver 2.1).** **[Rev]** dentro del danmaku hay **tres** (Sburbits, Press Start 2P, atlas TH11); Undertale y Airnt son del mapa y menús anteriores. Baja de A a M.
**Propuesta:** escala de cuatro pasos (guía) y regla «nada que se lea en pleno ataque, a menos de 32 px o con placa». Una familia por función: Sburbits (texto), PS2P (cifras y teclas),
atlas TH11 (solo pausa y game over), Airnt/Eurostile (solo fuera del danmaku). **ux-01.**

**U29 · M · Cinco indicadores de selección distintos.**
Undertale (corazón rojo + texto amarillo), Hakurei (rosa + sangría), EXTRAS (banda azul oscura con borde celeste), elegir (marco dorado de 5 px), pausa (velo claro + barra amarilla). Propuesta: en el danmaku, **un solo
cursor**: velo blanco al 17 % + barra dorada de 4 px a la izquierda (ya existe en la pausa) en EXTRAS, y marco dorado 2 px en tarjetas. **ux-09 / ux-10.**

**U30 · M · Títulos: dorado, azul, rosa y rojo según la pantalla.**
HUD «CASTLE 3» dorado; «EXTRAS» y «CHOOSE YOUR CHARACTER» azul con borde blanco; menú principal rosa; «STAGE CLEAR» rojo; pausa verde + blanco. Propuesta: azul = título de **menú** del danmaku, dorado = **identidad del nivel**,
rojo = **evento** (STAGE CLEAR, peligro). Está en la guía.

**U31 · M · Tres juegos de sonido (ver 2.4)** y dos de **aceptar** (`touhou/menu_ok` / `danmaku/menu_select`). Propuesta: los de Touhou 11 en todas las pantallas de menú del danmaku; los de ToD solo para el combate.

**U32 · B · Redacción.**
`NO OF MISSES`, `Hi-Score` / `HiScore` / `HI`, `Life` (HUD) frente a «Player» del género, `ACCEPT play`, «CLEARED / NOT CLEARED» a 16 px, «Castle 3 - Crystal Hollow» (elegir) frente a «CASTLE 3 / Crystal Hollow» (HUD) frente a «CASTLE 3  Crystal Hollow» (EXTRAS),
«You were hit or used a bomb» (pasivo largo). Propuesta: tabla de textos en la guía.

**U33 · B · Números de nivel y de puntuación.** Con y sin comas (U04), «01:52» y «38.52s» y «00:07».

**U34 · B · El estilo no cambia al entrar en EXTRAS** desde un menú rosa de Hakurei II: salta de «luna rosa» a «bosque de ToD» sin transición (EXTRAS ya existe con un ring de visiones en la entrada del menú rosa).
Propuesta: opción A (la isla ToD, unificada) u opción B (menús Hakurei II con marco ToD). **ux-09 (A/B).**

### 3.8 Lo que faltaba: mando, primera vez y legibilidad **[Rev]** (U35-U44, añadidos por la crítica)

**U35 · A · Mando: START es «aceptar» *y* «pausa»; durante el diálogo no se puede pausar.**
Prueba: `ClientPrefs.hx` 160-182: `accept = [A, START]`, `pause = [START]`, `dm_shoot = [A, RIGHT_TRIGGER]`, `back = [B]`. La condición `!(phase == 'talk' && controls.ACCEPT)` (`DanmakuState` ~945) impide pausar con ENTER
durante el diálogo (porque ENTER avanza); con mando START cuenta como `ACCEPT`, así que **no hay forma de pausar en el diálogo** (en teclado queda ESC). Propuesta: decidir qué hace START en el diálogo (recomendado: avanzar la línea; pausar con START mantenido 0,5 s o con SELECT). **ux-11.**

**U36 · A · Game over sin bloqueo de entrada: machacar A reinicia sin ver el menú.**
Prueba: el menú del game over se abre 1 s tras el último golpe (`FlxTimer … openMenu('over')`, línea ~1272) con `menuSel = 3` (RESTART) y sin bloqueo. Con mando, A es **disparar y aceptar**: quien machaca A reinicia sin ver el resumen. En teclado no pasa (Z no acepta en los menús). Lo mismo, en menor grado, en la pausa. Propuesta: bloqueo de 0,5 s (las opciones se «encienden» al acabar). **ux-11.**

**U37 · M · Leyendas que dicen teclas que no funcionan o ignoran el dispositivo.**
Prueba: `updateMenu` solo mira `controls.ACCEPT` (ESPACIO/ENTER, A/START): **Z no acepta en los menús** (sí en el diálogo, `updateTalk`: `dm_shoot || ACCEPT`). Mis maquetas anteriores ponían «Z/ENTER Select»: **era falso** (corregido). La leyenda del HUD (`keyNames`, ~646) lee `ClientPrefs.keyBinds` (teclado): con mando enseña teclas que no usa; `backend.InputFormatter.actionName('dodge')` (lo usa `HoldToSkip`) sí sabe del mando. Propuesta: leyendas leídas del dispositivo activo. **ux-03 / ux-11.**

**U38 · A · Primera vez: nadie explica foco, hitbox, bomba, poder ni roce.**
Prueba: sin tutorial ni pista (`grep -i tutorial|hint` vacío); la hitbox solo se dibuja con FOCUS (`DmPlayer` 125); «Power 1.00/4.00», «Graze», «Point» no se explican; al morir se pierde poder y sale como objetos recogibles; deathbomb de 0,15 s; el panel no dice que `Life 0` es la última vida. La primera partida es la que decide si el castillo se vive como juego o como muro. Propuesta: una línea de ayuda la primera vez en la tarjeta de entrada. **ux-12.**

**U39 · M · No hay aviso de «última vida».** Con 0 estrellas rosa el panel solo se queda sin estrellas. Propuesta: «LAST LIFE» (texto y un marco rojo suave del campo, sin parpadeo, respetando «Flashing Lights»). **ux-12.**

**U40 · M · Legibilidad de las balas sobre fondos claros y daltonismo.** Balas verdes sobre fondos verdes (castillo 1), balas enemigas y disparos propios del mismo matiz, y vidas/bombas con la misma estrella a 600 px de la vista; no hay opción de contorno. Con deuteranopía las balas verde-amarillo del castillo 1 caen sobre el bosque. Propuesta (sin cambiar el estilo): ajuste «Background dim» en Opciones. **ux-13.**

**U41 · B · Invulnerabilidad tras morir: 3 s con parpadeo a 8 Hz que se corta sin aviso** (`invuln = 3`, ~1286) y limpieza de balas sin marca. Propuesta: en el último 0,5 s el parpadeo se acelera. **ux-14.**

**U42 · M · Sin aviso al pasar de ataque normal a carta.** La barra cambia de blanco a rojo y el nombre de la carta entra, pero no hay una marca de la transición ni cuántas fases quedan. Propuesta: sonido/destello breve de transición (`ClientPrefs.data.flashing` respetado) y muescas en la barra. **ux-12.**

**U43 · B · Alt-tab:** `onFocusLost` abre la pausa también en el diálogo y en la tarjeta de entrada; al volver, Resume es instantáneo con las balas en movimiento: el caso **más común** de reanudar. La cuenta atrás de 1 s de la pausa (ux-05-C) sirve aquí sobre todo.

**U44 · B · Vidas por reintento (antes B-02): invisible y persistente.** `losses` (+1 vida por RESTART desde el game over, tope `MAX_LIVES`) no se borra al salir (`finish()`), solo en `win()`: perder 2 veces, salir y volver da 5 vidas. Decidir si `finish()` lo borra y, si se queda, decirlo («Retry bonus +1 life»).

## 4. Lo que está bien (no tocar)

- Jerarquía del panel (oro > amarillo > blanco), rótulos de colores con **etiqueta además de color** (Life/Bomb no dependen solo del color).
- Pausa automática al perder el foco, red de seguridad de vidas, deathbomb, «Bonus Failed» explicado, el sonido de tic en los últimos 10 s, la barra en dos colores y el reloj con decimales.
- Se pierde al instante un intento (RESTART elegido por defecto en el game over) y se entra al nivel con una sola pulsación en reintentos.
- El flujo EXTRAS ↔ elegir sin fundido (0,35 s por los lados) es buen ejemplo de transición con sentido.

## 5. Guía de estilo propuesta para la UI del danmaku

(Lámina: `ux-01-guia-de-estilo.png`.) Pensada para que **toda la UI del danmaku sea una isla coherente** (ToD + piezas TH11 solo en pausa/game over) y para que **la frontera con el resto del juego sea
clara y única** (menú Hakurei II → isla danmaku → mapa Undertale).

### 5.1 Tipografía

| Rol | Fuente / tamaño | Uso |
|---|---|---|
| Héroe | Sburbits 64 + borde 4 | solo «STAGE CLEAR» |
| Título | Sburbits 48 | título de pantalla (EXTRAS, CHOOSE YOUR CHARACTER), «CASTLE n», reloj |
| Texto | Sburbits 32 | rótulos, opciones, nombre de jefa en EXTRAS, diálogo, leyenda de teclas (verbo) |
| Cifra | PS2P 16 (o 24 en cifras clave) | puntuaciones, tiempos, teclas |
| Letra pequeña | Sburbits 16 | **solo en reposo** (créditos de música, «1 / 3», ayuda): nunca nombre/bono de carta ni nada que se lea en pleno ataque sin placa |
| Pausa y game over | atlas TH11 (Gabriola + Bahnschrift) | solo ahí |
| Fuera del danmaku | Airnt / Eurostile (menú principal); DTM-Mono (menú previo, tienda) | no mezclar dentro |

### 5.2 Paleta con significado

| Rol | Color | Contraste | Regla |
|---|---|---|---|
| Identidad del nivel, elegido | oro `FFD700` | 12,1 | «CASTLE n», cursor, tecla de la leyenda |
| Récord | amarillo `FFF200` | 14,5 | solo Hi-Score |
| Vidas | violeta `D561FF` | 5,6 | estrellas y rótulo |
| Bombas | verde `82FF58` | 13,2 | estrellas y rótulo |
| Poder y peligro | rojo `FF5050` | 5,3 | poder, reloj ≤ 10 s, «POWER UP» (no STAGE CLEAR: ese es «evento») |
| Puntos | azul `7C8CFF` | 5,7 | (era `4854FF`, 3,2) |
| Jefa / bono conseguido | cian `9CEBFF` | 12,7 | nombre de jefa, «Get Spell Card Bonus» |
| Evento | rojo `FF4838` | 5,0 | «STAGE CLEAR», «NEW HI SCORE» |
| Texto principal | blanco `FFFFFF` | 17 | |
| Texto secundario | `B4B4D2` | 8,4 | valores |
| Rótulo / mudo | `8C8CAA` | 5,2 | etiquetas |
| Apagado (**legible**) | `7A7A98` | 4,1 | filas no elegidas |
| No disponible | `5A5A72` + marca «—» | 2,5 | solo con marca y ayuda |
| Título de menú (EXTRAS, elegir) | azul `58A8FF` con borde blanco | 6,6 | sin más usos |

De once grises a **cuatro** (`FFFFFF`, `B4B4D2`, `8C8CAA`, `7A7A98`).

### 5.3 Espaciado, marcos y paneles

- **Rejilla de 8 px de ventana** (1 px de arte = 2 px): márgenes del panel 32 izquierda y derecha (hoy 32 / 28), paso de fila de **36** en todo lo que sea lista (HUD, EXTRAS 60 = 36 + 24 de sub-fila), 12 de separación entre grupos.
- **Placa** (cualquier texto sobre el campo): negro al 60-70 %, sin borde, esquinas rectas; texto con contorno de 2 px.
- **Marco**: borde de **2 px** en `C8A060` (TOD_GOLD) normal y `FFD700` elegido; fondo `060A08` al 85 %. Ni marcos blancos de 3 px ni dorados de 5.
- **Cursor** (único): velo blanco 17 % + barra de 4 px a la izquierda en `F0DE28`; en tarjetas, marco dorado.
- **Ayuda de teclas**: una barra inferior, `KEY` dorada PS2P + verbo blanco Sburbits 32, leída de las opciones; en pausa, abajo.

### 5.4 Estados

| Estado | Aspecto |
|---|---|
| Normal | color de rol, alfa 100 % |
| Elegido | blanco/oro + cursor, sonido `touhou/menu_select` al llegar |
| No elegido | `7A7A98` / `8A8A8A` en pausa (4,9 : 1) |
| No disponible | `5A5A72` + marca «—» o raya + línea de ayuda al elegirlo; **sonido `touhou/menu_invalid`** |
| Bloqueado | silueta + «???» + cómo conseguirlo |
| Nuevo / mejor | `NEW` dorado junto al dato |

### 5.5 Sonidos y tiempos

- Menús del danmaku (EXTRAS, elegir, **pausa, game over, STAGE CLEAR**): `touhou/pause` (abrir), `menu_select` (mover), `menu_ok` (aceptar), `menu_cancel` (volver y **Resume**), `menu_invalid`. ToD solo en combate.
- Tiempos: transición de pantalla **0,25 s** (entrada) y **0,15 s** (salida) en todo; pausa y game over: fundido suave con **un solo estilo** (a saltos solo si se decide que el danmaku es «ToD» entero); reanudar: 1 s de aro/parpadeo; STAGE CLEAR: espera a ENTER.
- Nada de sonidos de menos de 0,15 s (invariante ya existente).

### 5.6 Textos (inglés natural)

| Hoy | Propuesta |
|---|---|
| `NO OF MISSES`, `NO OF BOMBS USED`, `OBTAINED SCORE` | `Misses`, `Bombs Used`, `Stage Score` (iguales que en STAGE CLEAR) |
| `ACCEPT play · BACK return` | `ENTER Play · ESC Back` (teclas leídas de las opciones) |
| `Hi-Score` / `HiScore` / `HI` | `Hi-Score` en todas |
| `CASTLE 3  Crystal Hollow` / `Castle 3 - Crystal Hollow` | `Castle 3 · Crystal Hollow` |
| `You were hit or used a bomb` | `Hit or bombed` (corto, a 16 px) |
| `CLEARED / NOT CLEARED` | `Cleared` / `—` con medalla |

## 6. Verificado en vivo (fase 2) y bugs hallados

Capturas hechas con `-mute` y PrintWindow, en `.claude/maquetas-ux-danmaku/capturas/` (intro, diálogo, carta, selector, EXTRAS, pausa) y las del bloque 6b (game over, STAGE CLEAR).

**B-01 · cosmético · EXTRAS: el borde inferior de la banda azul toca la 2.ª línea.** **[Rev]** no es un bug de comportamiento: es el contorno negro de 2 px del texto sobre el borde (en el recorte al 200 % parece «subrayado»). La fila elegida lleva una banda de 62 px (`9CC4FF` de borde) y la 2.ª línea
(PS2P 16, `y = 168 + 60 i`) cae sobre el borde inferior: los espacios dejan ver el borde y sale «CLEARED___HI_3046110». Solo en la fila elegida. Captura: `capturas/extras_rec_13.png`.
Arreglo: banda de 66 px, o la 2.ª línea 4 px más arriba (ver ux-08).

**Verificado:** (U07) el diálogo de 153 mide 1 línea (94), 2 (58) o 3 (1: castillo 1, Reimu, «I'm not visiting…», 61 letras) a Sburbits 32 con 466 px de ancho; la caja
de 158 px cabe 3 líneas, así que **no se desborda**; es el único que roza el borde. (U09) el nombre de carta más largo («Gate Sign "Five Elements Eight Trigrams Palm"») mide 654 px a 32 px: una franja a 32 px (ux-03-B) tiene que bajar a 16 px solo con ese. (U08) en la tarjeta de
entrada, los 3 primeros segundos (carga y fundido) son negros; el texto sale a los ~9 s del arranque, con el juego ya corriendo. (U13) la subida de poder y el golpe no cambian nada en el panel salvo el número.
Pausa y game over nuevos: la pausa no dice dónde estás (ataque, tiempo) ni enseña teclas; el game over todavía muestra «Continue» y «Store a Replay» apagados (que nunca funcionan) y el resumen en mayúsculas 16 px al ~40 % de alfa.


**B-02 · Comportamiento sin avisar · cada game over regala una vida** (ahora U44). **[Rev]** `losses` solo sube con RESTART *desde el game over* y solo se borra en `win()`; **`finish()` (salir) no lo toca**: perder 2 veces, salir y volver da 5 vidas. Es un resquicio, no solo «silencioso». `DanmakuState.losses` (estático) suma 1 por cada «Redo» desde el game over y `lives = min(MAX_LIVES, START_LIVES + losses)`: la 2.ª vez empiezas con 4 vidas, la 3.ª con 5…
hasta el tope, y se borra solo al ganar (`win()`; **[Rev]** salir con `finish()` no lo borra). Es una ayuda razonable, pero el jugador no la ve (el panel solo enseña las estrellas). Propuesta: una línea en el panel o en la tarjeta de entrada, «Retry bonus +1 life».
**B-03 · Leyenda del panel falsa durante el diálogo** (U06; peor con mando, U35). En `phase == 'talk'`, ENTER avanza la línea y no abre la pausa (`!(phase == 'talk' && controls.ACCEPT)`), pero el panel dice «Pause ENTER / ESCAPE»: solo ESC pausa. Ver ux-05 (la leyenda corregida).
**B-04 · La pausa por perder el foco no se avisa.** `onFocusLost` abre la pausa en cualquier fase menos `clear`/`over`: correcto, pero en el diálogo y en la tarjeta de entrada (antes de la 1.ª oleada) la pausa corta la música de la tarjeta sin que el jugador haya hecho nada. Sin arreglo urgente.
**Limitación de las pruebas en vivo:** otra línea de pruebas («bughunt») tenía el juego abierto con el candado `.claude/build.lock` durante el resto de la noche; las pruebas dinámicas de este tramo se limitaron a las capturas ya hechas (intro, diálogo, carta, selector, EXTRAS con records, pausa) y a lectura del código.

## 7. Resumen por gravedad **[Rev]** (44 problemas, recalculado con los tiempos reales)

| Gravedad | Problemas |
|---|---|
| Alta (6) | U02 EXTRAS no escala · U09 carta/bono ilegibles · U27 cinco leyendas · **U35 mando: START hace de aceptar y de pausa** · **U36 game over sin bloqueo (A reinicia)** · **U38 primera vez sin ayuda** |
| Media (22) | U01 · U05 · U06 · U10 · U11 · U13 · U15 · U17 · U18 · U19 · U21 · U22 · U24 · U25 · U28 · U29 · U30 · U31 · U37 · U39 · U40 · U42 |
| Baja (16) | U03 · U04 · U07 · U08 · U12 · U14 · U16 · U20 · U23 · U26 · U32 · U33 · U34 · U41 · U43 · U44 |

Subieron o bajaron: U01, U05, U17, U21, U24, U28 (de A a M, tiempos reales o decisiones ya tomadas); U07, U12 (a B, verificado / cumple 3 : 1).

## 8. Maquetas **[Rev]** (`.claude/maquetas-ux-danmaku/`, local; numeradas sin saltos)

Etiquetas: `[funcional]` arregla algo que no funciona o no escala · `[pulido]` mejora sin tocar lo decidido · `[reabre 17-0X]` / `[cambia tu maqueta 12]` / `[cambia 17-07]` vuelve sobre algo que ya eligió el usuario.
`ux-00-indice` · `ux-01-guia-de-estilo` · `ux-02-carta` · `ux-03-panel` · `ux-04-dialogo` · `ux-05-pausa` · `ux-06-gameover` · `ux-07-clear` · `ux-08-extras` · `ux-09-seleccion` · `ux-10-entrada` · `ux-11-mando` · `ux-12-primera-vez` · `ux-13-balas` · `ux-14-invulnerabilidad` · `ux-99-anexo-reabre`.
Se regeneran con `python -I run_all.py [NN…]` (capturas en `capturas.json`; piezas comunes en `ux_lib.py` y `ux_pausa_lib.py`).
