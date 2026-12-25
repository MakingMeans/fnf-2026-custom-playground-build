# El súper plan que sigue: una noche de pruebas

> 25/12/2026 · **Hecho** la mañana del 25/12. Vio los nueve vídeos y dio el visto bueno la madrugada del 25/12, con nueve añadidos y sus respuestas (abajo). Avance, al final.

## Lo que pidió, en su orden

1. Dejar programado todo lo que ya se ha acordado.
2. Dejar programada toda la historia acordada hasta ahora.
3. Revisión y pruebas de calidad de UX y UI.
4. Pruebas de sinergias: qué pasa con las cartas, los objetos, las maldiciones y demás, juntos.
5. Búsqueda de bugs.
6. Pasarse el juego entero, con todos los logros y todas las estrellas, **como un beta tester al que le gustan los juegos de ritmo pero es «medianamente bueno tirando para malo»**.
7. Corregir todo lo encontrado.

## Sus añadidos (25/12)

1. **W14:** el trueno tiene que oírse. (Ya sonaba, pero la música lo tapaba.)
2. **6 teclas:** las flechas del centro, iguales que en Rempalago; nunca diagonales.
3. **Tetoling** es la única a la que le gusta de verdad el nombre «the six seven guy».
4. **Puente de W12:** no desaparece de golpe; el terremoto va tirando tronco a tronco hasta que cae también BF.
5. **Infemme:** en bucle la espera, la risa, la reverencia y las manos que rezan; **una sola vez** ofrecer y asentir (lo eligió viendo los GIF). Al acabar se quedan en el último dibujo, no vuelven a la espera (lo aclaró por la mañana).
6. **Tutorial del mapa:** uno que explique bien cómo se usa y todas sus funciones.
7. **Hoja de dibujo:** el papel, más blanco.
8. **Precisión de los dibujos,** No Party incluida: un poco más exigente. De 12 a 9 px de margen y se pierde vida por debajo del 60 % (antes, 50 %).
9. **W13:** «ver cómo poner la interacción donde Raymond jodía con la pantalla de la build»: que el evento de la ventana funcione bien y se vea.

## Sus respuestas (25/12)

- La nota de Alex se queda **tal cual**.
- Si algo está mal equilibrado puedo cambiar **precios, EXP y premios**. Dificultades y textos, no: a la lista.
- En lo de Raymond, **solo fallos claros**. Sus dibujos, frases y ritmo no se tocan.
- Canciones: **la mezcla** (enteras las de los castillos y una de cada mecánica; del resto, un minuto de la parte más difícil).
- Un solo commit, por la mañana. Copia de antes de empezar en `.claude/copias-noche/antes/` (local).

## Cómo lo haría (mío)

**1 y 2. Lo acordado.** Repasar `docs/history/BACKLOG.md`, `docs/HISTORIA.md` y las decisiones del día. La historia está programada desde el 25/12; quedaría lo que él cambie de las
frases y de la nota de Alex.

**3. UX y UI.** Recorrer todas las pantallas con capturas y vídeo (`tools/video/`), con la lista de `docs/AUDITORIA_UX.md` y lo que haya cambiado desde entonces: textos que se salen, letra
pequeña, pasos de más, avisos que faltan y cosas que no se entienden sin explicarlas.

**4. Sinergias.** Las ocho cartas, los objetos y las nueve maldiciones contra las secciones especiales (almas, hojas, 6 teclas, notas largas, vida al mínimo). La base es
`docs/AUDITORIA_SINERGIAS.md`; esta vez, jugadas de verdad en canciones cortas, no solo leídas en el código.

**5 y 6. El beta tester.** Sin tocar teclado ni ratón (regla del proyecto) y sobre una copia de la partida en memoria:

- **Un bot que se equivoca** (`-beta <habilidad>`, solo debug): pulsa con retraso variable, falla más en notas dobles, en flechas negras y en tramos rápidos, y se cansa en las canciones largas. Tres niveles: malo, medio y él mismo. Se ajusta con las notas que ya hay en su partida.
- **La partida entera en orden**, de W1 a W14, a los secretos y al Lost World: compra, gasta la EXP, se equivoca de camino, le caen maldiciones, reza y pierde. Todo lo que hace queda en un diario.
- **Qué mirar:** cuántas veces muere en cada canción, cuánto tarda en entender qué toca, si la EXP le llega, si algún logro no se puede sacar, si algo se queda sin salida y dónde lo dejaría.
- De cada mundo, un resumen corto con lo que disfrutó, lo que le molestó y lo que no entendió.

Las canciones no caben enteras las 168: suman casi diez horas seguidas (medido). Enteras, las de los castillos y una de cada mecánica; del resto, un minuto de la parte más difícil.

**7. Corregir.** Los fallos claros, en el momento y con su prueba. Lo que sea cambiar una decisión suya (dificultad, precios, textos), a una lista para él, sin tocarlo.

## Avance

| Paso | Estado |
|---|---|
| Sus nueve añadidos | Hechos |
| Bot que juega regular (`BetaTester`) | Hecho |
| Búsqueda de fallos | Hecha: 39, arreglados (`docs/PRUEBAS_NOCHE_2026-12-25.md`) |
| Revisión de UX y UI | Hecha |
| Sinergias (cartas, objetos y maldiciones) | Hecho: 401 pruebas, sin cierres ni combinaciones imposibles |
| Pasarse el juego | Hecho: ocho partidas repartidas por los mundos y una de mano perfecta para las estrellas; W12, W3X y Lost World, solo con la perfecta. Lo que atasca, en el informe |
| Escenas de Raymond, de principio a fin | Hecho: 18, sin fallos |
| Todas las canciones del mapa tocadas perfectas, con teclas y no con el bot | Hecho: todas se acaban y sus estrellas salen (las que no se han podido comprobar, en el informe) |
| Dificultades y textos | Sin tocar: diecisiete canciones esperan su decisión, con números |

## Para terminar

Release compilada, documentación al día, un resumen con lo encontrado y lo corregido, y el mensaje del commit.
