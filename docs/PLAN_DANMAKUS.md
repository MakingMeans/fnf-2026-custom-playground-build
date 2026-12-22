# Plan: los 14 danmakus de los castillos

> Estado: plan del 20/12/2026. **Hechos los catorce**: el 1, el 2 (Rumia) y el 3 (Cirno), en sus castillos de W1, W2 y W3; del 4 al 14, el
> 21/12/2026 («que los hagas tú y yo luego corrijo»), que se juegan con `-danmaku castleN` y se enganchan al mapa cuando se diseñe su mundo.
> Cómo quedó cada uno y lo que decidí yo: `specs/danmaku.md` y `history/DECISIONS.md` (21/12/2026).
> Lámina con los catorce: `.claude/maquetas-danmaku14/01-los-catorce.png` (local). Cómo está hecho el motor: `specs/danmaku.md`.

Uno por cada castillo con número (W1 a W14). Todo sale de *Touhou ～ Tales of Danmaku* (Nyux, MIT): jefes, enemigos, patrones y fondos, con el color de cada mundo y oscuros.

## Con qué contamos

- **Siete formas de jefe**: Daiyousei, Rumia, la sombra de Rumia, Rumia con farol, Cirno, Mystia y Meiling. Y una **mariposa de hielo** gigante con carta propia.
- **29 ataques**, de ellos 15 cartas. Cada uno trae cuatro dificultades ya hechas (fácil, normal, difícil y lunático). Ahí está la mayor parte de la subida.
- **Enemigos sin usar todavía**: espíritus azules, rojos y morados, mini espíritus, nenúfares, hadas con cañón y discos giratorios azules y rojos.

Como hay catorce castillos, los jefes vuelven: la primera vez con su mitad sencilla y después con la difícil, en pareja o con otra forma.

## Los catorce

«Balas» es lo que suelta por segundo el ataque más cargado, medido con los números del mod en diez segundos. La letra es su dificultad: F, N, D o L.

| | Castillo | Nombre (en el juego) | Jefe | Ataques, en orden | Balas | Lo nuevo |
|---|---|---|---|---|---|---|
| 1 | Let There Be Light | Meadow of Harmony | **Daiyousei** | Hélices N · *Vernal Storm* N | 58 | Hecho |
| 2 | Cliff Castle | Smoldering Falls | **Rumia** | Su sombra a mitad de nivel D · Ruedas de estrellas N · *Demarcation* L | 52 | Hecho (21/12/2026) |
| 3 | Crystal Castle | Crystal Hollow | Mariposa de hielo y **Cirno** | Mariposa D, dos · Hélice de hielo D · *Icicle Homing Missile* D · Cubitos que rebotan D | 59 | Hecho (21/12/2026) |
| 4 | Inferno Castle | Lantern Inferno | **Rumia con farol** | Anillos que se paran D · Estelas N · *Boundary of Jet-Black* F | 75 | Solo se ve bien cerca del farol |
| 5 | Iron Fortress | Iron Gate | **Meiling** | Remolinos de color D · Anillos en abanico D · *Vibrant Flower* N | 88 | La puerta de hierro como fondo; hadas con cañón |
| 6 | Forest Castle | Night Sparrow's Woods | **Mystia** | Lluvia de plumas L · *Hooting in the Night* D · Plumas en ráfaga F | 116 | Balas que caen desde arriba |
| 7 | Dark Forest Castle | Forest of No Light | **Rumia y su sombra** | *Night Fog Miasma* L · Estelas D · *Abyssal Veil* D · Las dos a la vez L | 116 | Oscuridad en todo el campo; **dos jefes** |
| 8 | Lagoon Castle | Fairy Lagoon | **Daiyousei y Cirno** | Hélices D · Cubitos D · *Perfect Freeze* D · Las dos cartas juntas D | 118 | Balas que se congelan y vuelven a moverse |
| 9 | Glacier Castle | Frozen Cascade | **Cirno** | Hélice L · Cubitos L · *Perfect Freeze* D · Granizo D · *Frozen Eternity* D | 123 | Láseres de hielo en círculo |
| 10 | Sunken Castle | Sunken Chorus | **Mystia** | Lluvia L · *Hooting in the Night* L · Plumas D · *Mystia Lullaby* D | 157 | Láseres que siguen la nana |
| 11 | Snow Tower | White Tower | Mariposa y **Cirno** | Mariposa L, dos · Carámbanos L · *Perfect Freeze* L · *Frozen Eternity* L | 168 | Ventisca que empuja un poco |
| 12 | Star Castle | Starless Sky | **Las tres Rumias** | Estrellas L · Estelas L · *Jet-Black* L · *Abyssal Veil* L · Las tres a la vez L | 197 | Tres jefes |
| 13 | Skull Castle | Dragon's Furnace | **Meiling** | Remolinos L · *Vibrant Flower* L · Abanicos L · *Seven-Colored Qi Wall* D · *Aromatic Flowing Clouds* D · Arcoíris F | 235 | Paredes de balas con un hueco |
| 14 | Dread Castle | Dread Gate | **Todas** | Una de cada jefa L, sin descanso · Meiling: *Qi Wall* L, Arcoíris L y *Five Elements Eight Trigrams Palm* L | 295 | Desfile de jefas |

Los nombres de los sitios son propuesta. El 2 no suelta más balas que el 1, pero tiene un ataque más y balas que giran; desde ahí no baja nunca.

## Cómo sube la dificultad

| | Castillos 1-4 | 5-8 | 9-11 | 12-14 |
|---|---|---|---|---|
| Dificultad de los patrones | Normal, con algo difícil | Difícil | Difícil y lunático | Lunático |
| Duración | 2 min | 2,5 a 3 min | 3 a 3,5 min | 4 min |
| Oleadas antes del jefe | Hadas, mandrágoras, polillas, espíritus | Cañones, discos, nenúfares | Todo lo anterior mezclado | Cortas: manda el jefe |
| Poder al empezar | 0 | 1 | 2 | 3 |
| Vidas y bombas que suelta | Una vida y una o dos bombas | Una y dos | Dos y dos | Dos y tres |

Empezar con poder evita que las primeras oleadas de los últimos se hagan eternas, y compensa que cada vez se pierde más lejos.

**Propongo una red de seguridad**, porque hay que ganarlos para llegar a la canción: cada derrota seguida en el mismo nivel da una vida más de salida, hasta cinco. No cambia
el récord y quien juegue bien no la ve. Y desde el 5, RESTART dejaría volver a empezar desde el jefe.

## Música

De tus juegos, con su bucle. La de cada jefa es la suya; las repeticiones llevan otra versión cuando la hay. Es propuesta: la eliges tú.

| | Pista | | Pista |
|---|---|---|---|
| 1 | Lunate Elf (TH06), puesta | 8 | おてんば恋娘の冒険, la de Cirno en TH09 |
| 2 | Apparitions Stalk the Night (TH06) | 9 | クリスタライズシルバー, *Crystallized Silver* (TH07) |
| 3 | Beloved Tomboyish Daughter (TH06) | 10 | もう歌しか聞こえない ～ Flower Mix (TH09) |
| 4 | A Soul as Red as a Ground Cherry (TH06) | 11 | 無何有の郷 ～ Deep Mountain (TH07) |
| 5 | Shanghai Teahouse ~ Chinese Tea (TH06) | 12 | 夜空のユーフォーロマンス o オリエンタルダークフライト (TH12, TH09) |
| 6 | もう歌しか聞こえない, la de Mystia (TH08) | 13 | Shanghai Alice of Meiji 17 (TH06) |
| 7 | 夜雀の歌声 ～ Night Bird (TH08) | 14 | U.N. Owen was her? (TH06) |

La primera opción del 12 ya suena en el Lost World: mejor la de TH09.

## Qué le falta al motor

Hoy dispara 8 clases de patrón. Para los catorce hacen falta otras 16 de ToD, y conviene repartirlas para que cada castillo traiga una o dos:

| Castillo | Piezas nuevas |
|---|---|
| 2 | Órbitas, rosa de balas, minijefe a mitad de nivel, espíritus |
| 3 | Ráfagas en círculo, cubitos que rebotan, mariposa |
| 4 | Estelas que sueltan balas, el farol |
| 5 | Balas con varias velocidades seguidas, cañones |
| 6 | Lluvia y espirales que se abren |
| 7 | Dos jefes con la misma barra, oscuridad |
| 8-9 | Congelar balas, láser en círculo |
| 10 | Láser de la nana, gravedad |
| 11-12 | Viento, tres jefes |
| 13-14 | Pared con hueco, hilos de arroz, enjambre por los bordes, desfile de jefas |

El 2 es el que más trabajo tiene, porque estrena el minijefe. Del 8 en adelante casi todo es combinar lo ya hecho.

**Rendimiento**: en ToD, los últimos llegan a unas 800 balas en pantalla. Antes del 10 hay que medirlo en tu portátil.

## Lo que tendrías que decidir

1. **Los jefes de cada castillo**: si te vale el reparto o cambiarías alguno.
2. **El 14**: el desfile de jefas, como está, o que al final salga **la que no elegiste**: si juegas con Reimu, Marisa, y al revés. Sus sprites y retratos están, pero
   sus patrones habría que montarlos con piezas de ToD. A mí me gusta más como final.
3. **La red de seguridad** de vidas y el reintento desde el jefe.
4. **La música** de la tabla.
