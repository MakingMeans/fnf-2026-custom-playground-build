# Cómo maneja ZUN el audio, y qué hacemos nosotros

> Análisis del 23/12/2026, pedido por el usuario («el sonido de proyectiles es muy saturante», «desnivel en qué se escucha y qué no»). **Programado el mismo día** con su visto bueno («Sí, como ZUN»): `docs/specs/danmaku.md`, «Sonido, como ZUN».
> Leído de su copia de Touhou 11 (`th11.exe`, `th11.dat`, `thbgm.dat`) y medido con la sonoridad de la norma BS.1770 (LUFS).

## Lo que hace ZUN

1. **Un solo canal por efecto.** Cada sonido tiene su hueco. Si vuelve a pedirse mientras suena, **se corta y empieza otra vez**: nunca se suma consigo mismo.
2. **Una vez por fotograma.** Si cincuenta balas piden el mismo sonido en el mismo fotograma, suena una vez. Como mucho, 12 sonidos distintos por fotograma.
3. **Volumen propio de cada efecto**, en una tabla del programa. Lo que se repite sin parar va casi escondido, y lo que avisa de algo va fuerte:

| Efecto | Tabla |
|---|---|
| Tu disparo | -19 y -21 dB |
| Balas enemigas (tres sonidos, según el ataque) | -19, -22 y -24 dB |
| Objeto recogido | -15 dB |
| Enemigo derribado | -12 y -15 dB |
| Rozar una bala | -11 y -12 dB |
| Te dan | -11 dB |
| Carta de hechizo | -10 dB |
| Dar a la jefa | -8,8 dB; con poca vida, -5 dB |
| Reloj de los últimos segundos | -5 dB; los tres últimos, -3 dB |
| Vida extra, carta capturada | -1 y 0 dB |

4. **Suena del lado donde pasa**: el efecto se reparte entre los dos altavoces según su sitio en el campo (la media, si lo piden varios a la vez).
5. **La música manda**: va sin rebajar y muy alta, unos -8 LUFS.

## Lo que hacemos nosotros

- Cada efecto se lanza en un canal nuevo (`FlxG.sound.play`), así que **se suma a los anteriores**. El de las balas dura 0,65 s y puede salir cada 0,09 s: hasta siete copias a la vez.
- La música va a -13 LUFS y además al 80 %: unos **7 dB por debajo** de la de ZUN.
- No hay reparto entre altavoces.

El mismo combate simulado con las dos reglas (mismos disparos, golpes y balas; la cadencia de las balas la puse yo):

| Respecto a la música | Hoy | ZUN |
|---|---|---|
| Todos los efectos juntos | **+5,5 dB** | **-4 dB** |
| Balas enemigas | **+3,4 dB** | **-16 dB** |
| Dar a la jefa | -0,3 dB | -5 dB |
| Tu disparo | -13,6 dB | -20,5 dB |

## Propuesta

1. Un canal por efecto, que vuelve a empezar al repetirse, y una vez por fotograma.
2. Los volúmenes de su tabla, 5 dB más bajos, porque nuestra música es 5 dB más floja que la suya (se conserva la proporción).
3. La música, del 80 al 100 %.
4. Los otros dos sonidos de bala (`se_tan01`, `se_tan02`), para que no suene siempre el mismo, el más fuerte de los tres.
5. El reparto entre altavoces según la posición.

Muestra: `.claude/lineas/audio/` (local), el mismo combate de las dos maneras.
