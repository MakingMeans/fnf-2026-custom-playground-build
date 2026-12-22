# Revisión independiente de la auditoría de UX del danmaku (22/12/2026)

> Revisa `docs/AUDITORIA_UX_DANMAKU.md` y las maquetas `.claude/maquetas-ux-danmaku/ux-00…ux-11`. Hecha leyendo código y capturas, **sin lanzar ni compilar el juego**.
> Las líneas de `DanmakuState.hx` son aproximadas (el archivo se está tocando). Medidas de contraste recalculadas con Python (WCAG 2.x) sobre los colores del código
> y sobre los píxeles de `capturas-bloque6b/pausa.png` y `game-over.png`.
>
> **Veredicto corto:** la auditoría acierta en lo gordo (EXTRAS no escala, diálogo repetido, STAGE CLEAR que se va solo, pausa/leyendas incoherentes) y las
> medidas de contraste son correctas, pero **tiene afirmaciones falsas que sostienen maquetas enteras**, pasa por alto todo lo de **mando** y lo de **primera vez**,
> y varias maquetas **contradicen o reabren decisiones del usuario** sin decirlo. Estado de cada crítica: F = afirmación falsa o exagerada · P = problema que falta ·
> M = maqueta que no resuelve · D = contradice una decisión · C = coste mal calculado.

---

## A. Afirmaciones falsas o exageradas (comprobadas en código)

**1. [F · alta] «1,5–2,5 min de oleadas» antes de la jefa (§1) y «repetir 60-100 s» (ux-07-C).**
Prueba: en los 14 `castleN.json`, la última oleada sale entre el segundo 33 y el 52 y `bossAt` es 38–58 s (castillo 1: 51; 3: 56; 12: 40; 14: 38). Un reintento repite
**40-60 s de oleadas + 3-6 s de texto tecleado**, no 90-150 s. El diálogo entero son 110-217 letras a 35 letras/s (`TALK_SPEED`, línea 292): **3-6 s de máquina de escribir**
(medias 4,6 s) más 5-7 pulsaciones. ux-05 dice «minutos de lectura repetida»: son **unos 10-20 s por reintento**. U05 sigue siendo real, pero **de gravedad media, no alta**, y el
argumento de U21/ux-07-C («quita 60-100 s») se cae a la mitad.
Cambiar: reescribir §1 y U05/U21 con 40-60 s + ~15 s; recalibrar la gravedad.

**2. [F · alta] ux-06 «un doble ENTER pierde 65-321 s» y U17 «un ENTER de más lleva a perder todo el intento».**
Prueba: `openMenu('pause')` pone `menuSel = 0` = `RESUME` (`DanmakuState` ~2720). ENTER abre la pausa; el segundo ENTER **reanuda**. Para perder el intento hay que bajar (↓/S) y aceptar
en RESTART/BACK. Además, los «65-321 s» son la **suma de `time` de las fases** (tiempos *límite*), no lo que dura un intento fallado (se cae antes). El riesgo es **menor** que el pintado:
hace falta una pulsación de dirección deliberada. Sigue valiendo una confirmación, pero no es «alta» (U17 baja a media) y la maqueta B no «evita perder 5 minutos por un ENTER de más».
Cambiar: reformular U17 («↓+ENTER sin confirmar») y subir la prioridad del **game over** (donde RESTART *sí* está elegido de entrada, ver crítica 14).

**3. [F · media] B-02: «el bono de vidas por reintento se borra al ganar o salir».**
Prueba: `losses` (estático, línea 143) solo se borra en `win()` (línea ~3129). `grep losses` = 4 líneas; **`finish()` (volver al mapa/EXTRAS) no lo toca**. Y solo sube con RESTART *desde el game over*
(`wasOver`, ~3093), no desde la pausa. Consecuencia no vista: perder 2 veces, salir y volver da **5 vidas** en otra sesión del menú. No es solo «silencioso»: es un **resquicio**.
Cambiar: decidir si `finish()` debe borrarlo; si no, documentar que persiste todo el proceso.

**4. [F · media] U01 «elegir el remix se salta el danmaku sin decirlo».**
Prueba: `PreSongSubState`: `remixOpen = OverworldData.isCompleted(world, node.id)`; el remix está **bloqueado (candado) hasta superar la normal**, y la normal exige haber ganado el danmaku.
`pendingFor(node) && remix` solo puede darse en un guardado ya avanzado cuando se añade un danmaku a un castillo viejo (W2/W3, que se programaron hoy): caso de borde, no flujo normal.
Consecuencia: la línea «(skips the danmaku)» de ux-11 no tiene dónde caer. El resto de U01 (el menú no dice que es un danmaku) sí es real.
Cambiar: quitar la frase del remix; U01 pasa a media.

**5. [F · media] ux-11-A enseña datos que no pueden existir.**
Prueba: el danmaku sale desde el mapa **«solo la primera vez»** (`docs/specs/danmaku.md`) y `markSeen` se llama al empezar (`DanmakuState` línea 372). En la primera entrada **no hay récord**:
«Best CARDS 1/2 03:07» es imposible; sería siempre «No record yet». Además se repite poco: es una pantalla que el jugador ve **una vez por castillo**.
Cambiar: mostrar longitud/dificultad/«Type: Danmaku» y dejar Best vacío; bajar U01 de prioridad.

**6. [F · media] ux-01 «Hoy fallan: Music 6E6E8C (3,5), controles 5A5A72 (2,5)».**
Prueba: en `DanmakuState` esos colores **no existen** (`grep 6E6E8C|5A5A72` vacío). La línea «Music:» y los rótulos de controles son `8C8CAA` (5,1 : 1) y los valores `B4B4D2` (8,3 : 1);
`6E6E8C`/`5A5A72` son de las filas no elegidas de **ExtrasState**. Consecuencia: **ux-04-A («controles al 50 %») baja de 5,1 a ~2,4 : 1** y viola la regla de la propia guía («texto ≥ 4,5 : 1 sobre cualquier fondo previsto»).
Cambiar: quitar esa línea de la guía; si se atenúan los controles, hacerlo hasta 4,5 : 1 como mínimo.

**7. [F · baja-media] Umbral de contraste mal aplicado (U12, U19).**
Las cifras son correctas (recalculadas: `4854FF` 3,2; `707070` 3,4; `383838` 1,4; `7C8CFF` 5,6; etc.), pero WCAG pide **3 : 1 para texto grande** (≥ 24 pt ≈ 32 px): «Point» a 32 px **no suspende**
(3,2 ≥ 3) y las frases de la pausa (30-39 px, `707070` = 3,4-4,0) **tampoco**. Y `MENU_OFF` 1,4 : 1 está exento por ser *deshabilitado*, **y el usuario lo pidió**: «las apagadas mucho más oscuras» (DECISIONS 22/12, fila «más pequeños, como en TH11»).
Lo que sí falla de verdad (**no medido por la auditoría**): los **subtítulos pequeños** de cada opción (16 px): en el game over, los no elegidos son olivas `~(105,97,18)` sobre `~(13,6,19)` = **3,15 : 1** y «Continue» **1,5 : 1**; en la pausa, 3,8 : 1.
Cambiar: sustituir U19 por «subtítulos pequeños no elegidos < 4,5 : 1»; dejar `4854FF → 7C8CFF` como pulido, no como «suspenso».

**8. [F · baja] U04(a) «se ve el contador de FPS en EXTRAS».**
Prueba: `Main.fpsVar.visible = ClientPrefs.data.showFPS` es **el ajuste del usuario**; `DanmakuState`/`Select` lo ocultan a propósito durante el juego, pero EXTRAS (como el menú principal) respeta la opción. No es un defecto;
ux-09-A «FPS fuera» cambiaría un ajuste suyo. (La 17-05 que el usuario vio también lo enseña y no dijo nada.)
Cambiar: eliminar U04(a) y la nota de la maqueta.

**9. [F · baja] «Cinco familias en una misma partida» (§2.1) y «≈60 literales de color».**
Dentro del danmaku hay **tres** (Sburbits, Press Start 2P, atlas TH11 de la pausa); Undertale y Airnt son del mapa y del menú *anteriores*. Cuenta real de literales `0xFF……`: **DanmakuState 40, Select 15, Extras 10, únicos entre los tres = 54** (la auditoría dice 48/15/11/≈60).
No cambia la conclusión (hay once grises), pero es inflar para vender «5 → 3».

**10. [F · baja] U07 sigue en la lista de problemas (media) cuando §6 lo desmiente.**
§6: «verificado… la caja de 158 px cabe 3 líneas, **no se desborda**». Aun así U07 está en el resumen por gravedad y ux-05 propone «una línea más de caja». Quitar U07 o dejarlo en «pulido».

**11. [F · media] ux-10-B / U03: «guardar el último personaje (+1 campo)» y «Last used».**
Prueba: `DanmakuSelectState` línea ~114: `pick = DanmakuData.CHARACTERS.indexOf(DanmakuData.lastCharacter())` y `saveChoice(card.who, card.outfit)` al aceptar: **ya se guarda y ya se preselecciona**. «Last used» es redundante (la tarjeta ya viene elegida) y el coste no es +25 líneas sino la línea de récord.

**12. [F · baja] B-01 «BUG confirmado: la banda atraviesa la 2.ª línea».**
Prueba: la banda es de 62 px en y=124+60·sel y la sub-fila de PS2P 16 en y=168+60·i → solo el contorno negro de 2 px del texto pisa el borde inferior (en el recorte al 200 % el «subrayado» son esas huellas del contorno, no el texto cortado). Es **cosmético**, no un bug de comportamiento. Mantener, pero como pulido.

---

## B. Problemas que la auditoría no vio

**13. [P · alta] Mando: nada de lo auditado funciona igual con gamepad.**
Prueba (`ClientPrefs.hx` 160-182): `accept` = `[A, START]`, `pause` = `[START]`, `dm_shoot` = `[A, RIGHT_TRIGGER]`, `back` = `[B]`.
(a) **START es «aceptar» y «pausa»**: en el diálogo la condición `!(phase == 'talk' && controls.ACCEPT)` (`DanmakuState` ~945) hace que **con mando no se pueda pausar durante el diálogo** (no existe ESC); B-03/U06 hablan solo de teclado.
(b) **A es disparar y aceptar**: el game over abre su menú **1 s después de morir sin bloqueo de entrada** y con RESTART ya elegido; quien machaca A para disparar **reinicia sin ver el menú** (ni el resumen). En teclado no ocurre (Z no es `accept`).
(c) La leyenda del HUD (`keyNames`, ~646) lee solo `ClientPrefs.keyBinds`: con mando muestra teclas que no usa. La «leyenda única leída de las opciones» de ux-01 hereda el fallo.
Cambiar: añadir a la auditoría un apartado de mando; bloqueo de entrada de ~0,5 s al abrir el game over (y la pausa); leyenda que dependa del dispositivo activo; en el diálogo, decidir qué hace START.

**14. [P · media] Leyendas «Z/ENTER Select» de ux-06 y ux-07 son falsas.**
Prueba: `updateMenu` usa solo `controls.ACCEPT` (= ESPACIO/ENTER); **Z no acepta en los menús** (sí en el diálogo, `updateTalk`: `dm_shoot || ACCEPT`). Las tres maquetas del game over y dos de la pausa dibujan «Z/ENTER Select».
Cambiar: o la leyenda dice «ENTER/SPACE Select», o se añade Z (entonces, con mando, ver crítica 13b). Decidirlo y ponerlo en la guía.

**15. [P · alta] Primera vez: nadie explica foco, hitbox, bomba, poder ni roce.**
Prueba: no hay tutorial ni pista (`grep -i tutorial|hint` vacío); la hitbox **solo se dibuja con FOCUS pulsado** (`DmPlayer` línea 125: `ring.visible = hitbox.visible = focused && visible`); la única explicación en pantalla es la palabra
«(HITBOX)» al lado de la tecla. «Power 1.00/4.00», «Graze» y «Point» no se explican; no se dice que al morir se pierde poder y **sale en objetos recogibles** (`die()`), ni que hay 0,15 s de deathbomb, ni que **el 0 de «Life» significa última vida**.
En un juego donde el danmaku es «el castillo» que bloquea una canción, la primera partida es la más importante y la auditoría ni la menciona (U13 toca solo el feedback).
Cambiar: una línea de ayuda en la tarjeta de entrada la primera vez («Hold SHIFT: slow + show hitbox · X: bomb»), y un «LAST LIFE» visible. Coste bajo, valor alto.

**16. [P · media] Legibilidad de balas frente al fondo y leyenda de colores (lo que pidió el usuario: oleada densa).**
Solo se audita texto. Sin medir: balas verdes sobre fondos verdes (castillo 1, `fields/castle1`; el usuario decidió «tonos no claros», pero el verde de hoja `~82FF58` sobre bosque sigue dependiendo de su brillo),
balas del mismo matiz que el jugador/disparos, y que **vidas (rosa) y bombas (verde) usan la misma estrella** y solo se distinguen por el tono (hay rótulo, bien, pero en la partida el panel está a 600 px de la vista). Para daltonismo faltan: forma/borde distintos para balas **enemigas vs disparos propios**,
y un modo de **balas con contorno claro**. No hay ni una captura analizada para esto.
Cambiar: añadir apartado «legibilidad de balas» con capturas de castillos 1, 4 (a oscuras), 12 y 14; proponer opción «bullet outline».

**17. [P · media] Mini-feedback de muerte/invulnerabilidad sin analizar.**
Tras morir: `invuln = 3` s (línea 1286) con parpadeo a 8 Hz y limpieza de balas; la auditoría lo ignora y solo dice «las estrellas no animan». Falta decidir: ¿se ve cuándo **acaba** la invulnerabilidad (el parpadeo se corta sin aviso)? ¿Se avisa de que `clearBullets` ocurrió?
También: tras el último golpe, el game over tarda 1 s con el campo aún vivo (ver crítica 13b).

**18. [P · media] Cambio de fase de la jefa: lectura de «normal → carta».**
La barra blanca/roja indica el tramo, pero no hay aviso al pasar de un ataque normal a una carta ni cuántas fases quedan; U10 pide muescas, pero no el momento de transición. Con `bar` ya agrupando ataque+carta (spec), lo barato es un destello/sonido **de transición** (respetando «Flashing Lights», ver 22).

**19. [P · baja] Pausa por foco (B-04) y música:** `onFocusLost` abre la pausa también en el diálogo y en la tarjeta de entrada; con `Resume` instantáneo (sin la cuenta de ux-06-C) el jugador vuelve con las balas en movimiento. La auditoría lo deja «sin arreglo urgente»: es **el caso más común de reanudar** (alt-tab), más que Resume manual.

**20. [P · baja] El flash de cada carta sí es real pero está subestimado como «Flashing Lights».** Confirmado: `declareSpell` pone `spellFlashAlpha = 0.7` sin mirar `ClientPrefs.data.flashing` (solo lo mira el Master Spark, línea 1173). Un destello por carta (>1 s entre ellos) no viola «3 por segundo» pero sí la opción del usuario. Lo correcto es lo que propone U15. Sin cambios.

---

## C. Maquetas que no resuelven, o que no son lo que dicen

**21. [M] ux-07-A (game over «mínimo») no es mínimo y contradice dos decisiones.**
Oculta Continue y Save Replay (maqueta 12 elegida: «las cinco… con Continue y Save Replay **apagadas**»; fila 314 de DECISIONS) **y** las deja «legibles al 60 %» en la variante A2, cuando el usuario pidió «las apagadas **mucho más oscuras**» (fila 315).
Además reescribe el resumen (etiquetas, mayúsculas, alfa). Son ~15 líneas más cambios de texto; no es la opción segura.
Cambiar: la A debe ser solo «resumen en la misma tabla que STAGE CLEAR + subtítulos legibles», **manteniendo las cinco filas**.

**22. [D] ux-08-A («esperar a ENTER, sin salida automática») contradice la 17-07 aprobada.**
La 17-07 dice expresamente: «Hoy se avanza solo tras unos segundos (**se mantiene también: ENTER solo acelera**)». La A quita la salida automática; la B (12 s con barra) **sí** la respeta pero se recomienda «si quiere conservar la salida automática»,
como si fuera una duda. Es una decisión suya ya tomada. Además A cambia textos aprobados («Spell Cards Captured» → «Cards captured», «Stage Score» → «Stage score») sin anunciarlo.
Cambiar: presentar **B** como la opción base (respeta 17-07) y A solo como variante que reabre la decisión; no renombrar filas sin avisar.

**23. [D] Varias opciones «B/C» son las pantallas rechazadas (17-01, 17-05, 17-06) con otra ropa.**
El usuario: «solo me gusta el cambio del anuncio del stage clear y ya nada más», y DECISIONS 316 lista «ni HUD nuevo… ni diálogo… ni EXTRAS ni selección nuevos».
- **ux-09-A/B/C**: lista que **se desplaza** con banda azul y filas por castillo = 17-05 (rechazada), solo con 8 filas en vez de 5. B (tabla) y C (cuadrícula 2×7) son rediseños completos.
- **ux-04-B** (bloque «BOSS Cirno / Attack 3/4 / Record / Time» en el panel) y **C** (puntuación grande, medidor de poder) = «HUD nuevo» (17-01).
- **ux-05-C** (caja de diálogo con contador y puntos) y **ux-10-B** (récord del castillo en la selección) = «diálogo / selección nuevos».
Lo defendible: el **scroll** es funcional (sin él no se pueden enganchar los castillos 4-14, BACKLOG) y debe presentarse **como requisito técnico con el aspecto de hoy**, no como restyle; el resto debe marcarse «reabre una decisión tuya».
Cambiar: etiquetar cada opción con `[funcional]`, `[pulido]` o `[reabre 17-0X]`; retirar B/C de EXTRAS y de selección hasta que él lo pida.

**24. [M] ux-05-A «la pieza HoldToSkip del resto del juego» no es esa pieza.**
Prueba: `HoldToSkip` mantiene **`dodge` (ESPACIO)** (opcionalmente `accept`), usa `vcr.ttf` 20 px, se coloca en la **esquina inferior derecha de la ventana** (sobre el texto «Music:» del panel) y no sabe de Z.
La maqueta dibuja «Hold **Z** to skip» pequeño dentro de la caja. Dos problemas: (a) no es reutilizable tal cual (acción, fuente y posición hay que parametrizarlas: más de ~25 líneas); (b) **Z es el disparo**: en una pelea con la jefa a punto de hablar, machacar Z pasa líneas y mantener Z saltaría todo.
Cambiar: usar **ESPACIO mantenido** (coherente con «Hold SPACE to skip» del resto del juego), reubicar donde cabe, y decir que tocar Z/ENTER sigue pasando línea.

**25. [M] ux-05-B (saltar solo lo ya visto) apoya el estado en `losses`, que no sirve.**
`losses` cuenta game overs (no «diálogo visto»), no se borra al salir (crítica 3) y el diálogo es **por jugable** (Reimu/Marisa tienen líneas distintas). Necesita un conjunto «(nivel, jugable) visto» propio, y decidir si persiste (partida) o es de sesión. «~30 líneas» queda corto (~50-60 con aviso y vuelta atrás).

**26. [M] ux-06-B (confirmación) promete reutilizar «la misma pieza del atlas»; no está.**
Prueba: `confirm`/`yes`/`no` existen en `pause/th11` (escala 1), pero `pause/th11_danmaku.xml` solo tiene `dp_*`, `go_*`, `over_castleN`, `oval_red`: **hay que añadirlas a `tools/build_pause_th11.py` a escala 0,72 y regenerar el atlas**, que necesita `th11.dat` del usuario (línea 34 del script). «You will lose this run» y «Retry from the Boss / Practice, no score» (ux-07-C) también son texto nuevo en Gabriola. La maqueta 12 ya avisaba: «cada texto nuevo = regenerar el atlas».
Alternativa barata: confirmar con **doble pulsación y «Restart? ENTER again»** en Sburbits dentro del propio menú (sin atlas).

**27. [M] ux-07-C «Retry from the Boss: reutiliza `-dm-from`, ~60 líneas» está mal calculado.**
`startAt` / `-dm-from` está dentro de `#if debug` (`DanmakuState` ~410): **no existe en el build release**. Hay que implementar de verdad: saltar oleadas y diálogo, poder/bombas de partida, música del jefe, bloquear récords/`losses`/`win()` en modo práctica, marca «PRACTICE» en el HUD. Más cerca de **120-180 líneas** y toca la regla de «hay que ganarlo» (DECISIONS 19/12: ya no se salta). El texto de la maqueta lo admite («decisión de diseño») pero la cifra no.

**28. [M] ux-11-A no es fiel al menú real.**
En la imagen, HOY usa DTM-Mono en minúsculas («Length», «Difficulty»…); la A usa una fuente negrita **en mayúsculas** («TYPE», «DANMAKU», «CASTLE 3»), el botón «FIGHT» queda desalineado (rompe el borde de la caja) y «CARDS 1/2 03:07» y «REIMU OR MARISA» **desbordan** a la derecha. Se vende como «la misma cabecera» y no lo es. Además la nota dice «Hakurei II del selector»: el selector es **ToD/Sburbits**, no Hakurei II.

**29. [M] ux-09-A tiene un fallo visible y no cuenta lo que cuesta llegar.**
La flecha ▲ pisa «Castle danmaku» (se ve sobre la «d»); muestra el 3.º elemento arriba con «3 / 14» sin aclarar que la lista empieza en el castillo elegido; 14 filas con `showAll=false` deberían mostrar `???` salvo 1-2 (los nombres de A salen todos desbloqueados). Y «13 pulsaciones» para llegar al 14.º es una crítica a la propia A; falta **AvPág/AvPág o salto por grupos** (una opción más barata que B y C).

**30. [M] La guía ux-01 se contradice con la auditoría.**
Marcos: la guía dibuja «FFD700, **3 px**»; §5.3 dice «**2 px**». Contrastes: la lámina los calcula sobre **negro** (15,0 / 18,0 / 21,0…) y §5.2 sobre `#122026` (12,1 / 14,5 / 17); el «3,2 : 1» de «Point» es sobre el panel y sobre negro sería 4,0. «5 familias → 3, ~60 colores → 14»: la tabla de §5.2 lista ~15 roles y «once grises → cuatro» deja `8A8A8A`, `7A7A98` y `5A5A72`, o sea siete. Mismo tema que la crítica 9: cifras de venta, no medidas homogéneas.
Cambiar: elegir **una** base de contraste (la del panel real) y regenerar la lámina.

**31. [M] ux-04-A: «mínima» cambia cosas que no anuncia.**
Quita «(HITBOX)» del Focus (precisamente lo que la crítica 15 necesita), cambia «ESCAPE» por «ESC», parte la música en dos líneas y atenúa controles al 50 % (crítica 6). Es el panel entero reescrito con tres cambios silenciosos.

**32. [M] ux-06-A/ux-07 ponen la leyenda dentro del campo, en el sitio del jugador.**
La barra «Z/ENTER Select · ESC Resume» está a y≈700 de ventana, dentro del campo y bajo el menú, justo donde queda congelada la jugadora; con la maqueta 12 el menú ya vive dentro del campo. Cabe, pero no hay comprobación de que no tape la jugadora ni balas cercanas al reanudar. Mejor en el panel de la derecha, donde ya están los controles.

---

## D. Coste y riesgo

| Opción | Dice | Realista | Por qué |
|---|---|---|---|
| ux-03-A (placa) | ~12 líneas | **~20-25** | tres textos con tweens de entrada/salida (`declareSpell`), placa que se muestra/oculta con ellos, y mover «History» a la izquierda en la misma línea |
| ux-05-A | ~25 | **~40** | parametrizar `HoldToSkip` (acción, posición, fuente) |
| ux-05-B | ~30 | **~55** | estado «visto» por (nivel, jugable) + aviso + vuelta atrás |
| ux-06-B | «reutiliza el atlas» | **+ regenerar atlas** o ~30 líneas en Sburbits | crítica 26 |
| ux-06-C | ~20 | **~40** | hay que parar/continuar música, tweens, Master Spark y `sparkSound`, y manejar `onFocusLost` durante la cuenta |
| ux-07-C | ~60 | **120-180** | `-dm-from` es solo debug (crítica 27) |
| ux-09-A | ~50 | ~50-60 | razonable; olvida los 11 niveles por enganchar (`LIST`, frames, fondos, sprites en `build_danmaku.py`) |
| ux-09-B / C | 70 / 90 | **90-120 / 130-170** | reescritura entera + navegación 2D |
| ux-04-C | ~80 | **~120** | medidor de poder continuo (1,00-4,00) en 4 segmentos sin definir; y «Press ENTER for controls» choca con ENTER = pausa (lo admite) |

El texto «Tamaño real» de las capturas es honesto, pero **no hay ninguna estimación de pruebas** (mando, resoluciones, `-dm-god`).

---

## E. Cosas que están bien (para no tirarlas)

- Los contrastes numéricos de la auditoría son correctos (recalculados) y el diagnóstico de once grises casi iguales es real.
- U05 (diálogo sin saltar), U09 (nombre/bono de carta a 16 px sin placa), U24 (tarjeta del STAGE CLEAR ~4 s legibles y salida automática de 5,5 s), U27 (cinco leyendas), U18/U31 (la pausa se ve TH11 y suena ToD, verificado en 2722-3081) y U02 (EXTRAS no escala, `LIST` = 3) están bien fundados.
- B-03 (leyenda «Pause ENTER/ESC» falsa en el diálogo) es cierto, y peor con mando (crítica 13).
- ux-03-A, ux-08-B, ux-09-A (con arreglos) y ux-10-A (brillo de tarjeta no elegida a más contraste) son las opciones más sensatas.

---

## F. Top 5 (si solo se pueden hacer cinco cosas)

1. **Mando y entradas (críticas 13, 14, 19) + leyenda leída del dispositivo.** Bloqueo de entrada de 0,5 s al abrir el game over/la pausa, decidir qué hace START en el diálogo, y que las leyendas digan lo que de verdad funciona. Es el único grupo con **bugs reales** y casi nada de coste; lo demás son preferencias.
2. **EXTRAS desplazable con el aspecto de hoy (ux-09-A corregida: banda de 66 px, sin FPS, comas) como requisito para enganchar los castillos 4-14.** Funcional, ya apuntado en BACKLOG, y sin ella el resto del plan de niveles no entra. Presentarlo como *requisito*, no como la 17-05 rechazada.
3. **STAGE CLEAR: «ENTER Continue» parpadeante y salida automática larga con barra (ux-08-B, ~12-15 s)** en lugar de 5,5 s. Respeta la 17-07 que el usuario eligió, es una pantalla que sí le gustó y cuesta ~8 líneas.
4. **Placa tras nombre/bono/historia de la carta (ux-03-A)** + subtítulos de la pausa/game over a ≥ 4,5 : 1 (crítica 7). Es lo que se lee a media oleada y lo único medido que falla de verdad.
5. **Ayuda de primera vez (crítica 15): una línea en la tarjeta de entrada con foco/hitbox/bomba y un aviso «LAST LIFE»,** más «hold SPACE to skip» el diálogo (ux-05-A con ESPACIO, crítica 24) para que el reintento no castigue. Es lo que más cambia lo que siente alguien que juega el castillo 1 por primera vez, y la auditoría no lo contempla.

*Dejar para después / pedirlo antes:* confirmaciones de pausa (menor riesgo del pintado, crítica 2), cuenta atrás de 1 s, «Retry from the Boss» (decisión de diseño suya, 120-180 líneas), panel con bloque de jefa y medidor de poder (reabre la 17-01), tabla/cuadrícula de EXTRAS, y todo lo de ux-10-B.
