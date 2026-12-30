# Danmaku de los castillos

> Estado: hechos los catorce, cada uno con su jefa dibujada por GPT, en EXTRAS y en la torre de su mundo · Última revisión: 29/12/2026 (**escenarios en 3D de la fase de cada jefa, sin jefas intermedias, una carta más en diez castillos, tres bombas y una dificultad más baja**; antes, **jefas de los castillos 6 a 14**; antes, **HUD, letra y cartas como en Touhou 11**: ver «Aspecto de Touhou 11»; antes, retratos de pie y arte de carta, fondos de Touhou y cuatro colores por jugable; antes, dibujos de GPT: jugadoras de 48 con trajes nuevos, jefas Suwako, Satori, Rin y Sakuya en los castillos 1, 2, 4 y 5, y 76 balas animadas; antes, UX bloque 3: STAGE CLEAR que se va solo a los 13 s con barra y «ENTER Continue» parpadeando, EXTRAS con la lista desplazable, la paleta de la guía de estilo en todo el danmaku, «Hold SPACE to skip» dentro del campo y el ajuste «Danmaku Background Dim»; antes, UX bloque 2: placa de la carta, muescas y «SPELL CARD», LAST LIFE, parpadeo y aro de la invulnerabilidad, ayudas de la primera vez y saltar el diálogo manteniendo ESPACIO; antes, UX bloque 1: bloqueo de 0,5 s, cuenta atrás, START en el diálogo, leyendas de teclado y mando, «Change Character» en la pausa y tabla del game over; antes, bloque 6: música en dos pistas, barra de jefa y reloj a la TH11, última fase siempre carta, bonos; y ese mismo día, a petición del usuario: orbes de Reimu que giran, hitbox exacta de ToD y pausa y game over como la maqueta 12)
> Los once últimos los hice yo («que los hagas tú y yo luego corrijo», 21/12/2026), siguiendo `docs/PLAN_DANMAKUS.md`: se juegan con `-danmaku castleN`
> y se enganchan a su castillo cuando se diseñe su mundo
> Diseño aprobado: `docs/PLAN_W1.md` y `.claude/maquetas-w1/` (local, 20 a 35)

Un nivel corto de balas en vertical antes de la canción de un castillo, **con Reimu o Marisa** (ya no se juega con BF). Las jugables, los
enemigos, los jefes, los patrones, los fondos y los efectos son de *Touhou ～ Tales of Danmaku* (ToD; Nyux, MIT), por decisión del usuario.
Desde el 23/12/2026, las jugadoras, las jefas de los catorce castillos, Meiling y sus balas tienen **dibujos propios hechos con GPT** (ver «Dibujos de GPT»); los que se ven al jugar se eligen en «Dos juegos de dibujos para el combate».

- Sale en los nodos con `danmaku`, **hasta ganarlo desde el mapa**, después de PLAY en el menú previo. Hay que
  **ganarlo** o, tras perderlo cinco veces, **pagar a Raymond** (30/12/2026; ver «Pagar por saltárselo»). Al ganar empieza la canción. No da EXP, y los objetos y las cartas no hacen nada en él.
- **Estrella de star power** (22/12/2026, decisión del usuario): vencerlo es la misión `danmaku` («Beat the danmaku») del castillo, la primera fila de su menú previo, y da **una estrella más**
  que se suma a las de siempre (W1, W2 y W3). **Solo se gana desde el mapa** (`DanmakuState.win`, `fromMap`); ganarlo en EXTRAS no la da ni apaga el danmaku del castillo, así que
  quien lo gane antes en EXTRAS lo juega otra vez al entrar desde el mapa (`DanmakuData.pendingFor` mira `danmakuDone` y la estrella, no `danmakuCleared`). **No abre caminos**: ganar el
  danmaku no supera el nivel; los caminos siguen dependiendo de la canción. La estrella se llena a la vista al volver de la canción del castillo. Las partidas que ya lo habían ganado
  desde el mapa la reciben al abrir el juego (`OverworldData.migrateDanmakuStars`). Nada la borra (la R del mapa no existe).
- Después se puede repetir siempre desde **EXTRAS**, en el menú principal, donde cada nivel sale al llegar a su castillo (antes, `???`).
- En el menú principal, EXTRAS se llama **DANMAKUS** desde el 25/12/2026; aquí y en el código sigue siendo EXTRAS (`ExtrasState`).
- **Reimu empieza bloqueada** (24/12/2026): el primer danmaku se juega con Marisa, y ella se abre al vencer el primer castillo; también en las partidas ya empezadas.
- Los jefes, en su última carta, salen con cero estrellas.
- Los catorce están en EXTRAS (`DanmakuData.LIST`) y en el mapa. Los cinco primeros:

| Nivel | Lugar | Jefa | Castillo |
|---|---|---|---|
| `castle1` | *Meadow of Harmony* | **Suwako** (antes, Daiyousei) | Let There Be Light, W1 |
| `castle2` | *Smoldering Falls* | **Satori** | Cliff Castle (Flintstone), W2 |
| `castle3` | *Crystal Hollow* | **Cirno** | Crystal Castle (Avulsion), W3 |
| `castle4` | *Lantern Inferno* | **Rin**, a oscuras en su última carta | Inferno Castle (Paranoia), W4 |
| `castle5` | *Iron Gate* | **Sakuya** | Iron Fortress (Found You), W5 |

**Desde el 27/12/2026 los catorce tienen ataques, oleadas, diálogos y nombres de carta nuevos**, todos al estilo Touhou en su dificultad Normal: abajo, en «Los disparos al estilo Touhou». Lo de antes (los patrones de
ToD y los `DM_<JEFA>_...`) sigue en `patterns.json`, pero los castillos ya no lo piden: solo las dos batallas de Raymond usan 41 de ellos.

- **Sin jefas intermedias** desde el 29/12/2026 (él: «no me sirven y más bien ese tiempo utilizarlo para una fase más, una spell card más, en lo que son los bosses como tal»). Los diez castillos que la tenían (el 2 y del 5 al 13) tienen en su lugar
  **una carta más de la jefa**, justo antes de la última, que ahora va sola en su barra; el camino sigue de un tirón. En la tabla, la nueva va en negrita. «Poder» es con el que se empieza.

| Nivel | Lugar | Jefa | Ataques de la jefa (en cursiva, las cartas) | Castillo | Poder |
|---|---|---|---|---|---|
| `castle1` | *Meadow of Harmony* | **Suwako** | Tejido de dos manos · *Puddle Jumping Season* · ondas de dos charcos · *Choir Under the Lily Pads* | W1 | 1 |
| `castle2` | *Smoldering Falls* | **Satori** | Dos ojos que barren al revés y un latido de corazones · *Draft Folder of the Heart* (se paran: unas van a donde estás y otras a donde ibas) · corazones enteros y remolinos · ***The Thing You Said Years Ago*** (un corro que sale de donde estás y se va de lado: quien se queda quieta no lo toca) · *You Were About to Go Left* (ojos que flotan, pestañean anillos y miran con un láser) | W2 | 1 |
| `castle3` | *Crystal Hollow* | **Cirno** | Dos manos de carámbanos y granizo · *Nobody Leaves Without an Icicle* (sus alas se quedan en el aire y salen de una en una) · cubos que rebotan · *Window With a Terrible View* (la celosía) | W3 | 1 |
| `castle4` | *Lantern Inferno* | **Rin** | Lenguas de fuego y el carro · *The Long Way Round the Bowl* (espíritus en zigzag) · ruedas que caen y ruedan · *Last Run of the Night Shift* (a oscuras) | W4 | 1 |
| `castle5` | *Iron Gate* | **Sakuya** | Abanicos de cuchillos y un corro que marca los segundos · *Tea Is Served at No O'Clock* (tiempo parado) · cuchillos por los lados · ***Dusting the Same Shelf Twice*** (los cuchillos se paran y vuelven a pasar por donde pasaron) · *Silver Service for Two Hundred* | W5 | 2 |
| `castle6` | *Night Sparrow's Woods* | **Youmu** | Pétalos y el tajo que llega detrás · *The Cut Arrives Before the Sword* · pétalos que doblan · ***Practice Swings Before Breakfast*** (medias lunas de pétalos, una de cada mano, y fantasmas despacio) · *One Gardener, Two Shifts* (su mitad fantasma, en espejo) | W6 | 2 |
| `castle7` | *Forest of No Light* | **Alice** | Muñecas con lanzas · *Small Lights on Long Strings* (a oscuras) · muñecas con láser · ***Tea for Five Porcelain Guests*** (cinco muñecas van a su sitio y sirven tres veces) · *Two Giants, One Pair of Hands* | W7 | 2 |
| `castle8` | *Fairy Lagoon* | **Nitori** | Dos mangueras y pompas · *Do Not Turn This Valve* · surtidores que se cruzan · ***Garden Sprinkler, Military Grade*** (dos aspersores que barren el campo y charcos que estallan) · *Warranty Void If Submerged* (cortinas de agua con sus carriles) | W8 | 2 |
| `castle9` | *Frozen Cascade* | **Aya** | Plumas y hojas entre carreras · *Extra Edition From the Eye of the Storm* · viento que cambia de lado · *Nobody Blinks on the Front Page* (la foto lo para todo) · ***Every Leaf Is a Witness*** (hojas que giran desde los dos lados y plumas) · *Tomorrow's News, Delivered Yesterday* (cruza la pantalla) | W9 | 3 |
| `castle10` | *Sunken Chorus* | **Sanae** | Estrellas en dos manos · *Rated Five Stars by the Local Frogs* · serpientes y ranas · ***Wish Upon Something Closer*** (estrellas de cinco puntas que crecen) · *Forecast: Frogs, Then Faith* (pilares) | W10 | 3 |
| `castle11` | *White Tower* | **Yuyuko** | Alas de mariposas · *An Evening Walk, One Way* · el vals · *The Tree That Blooms for Nobody* · ***Paper Lanterns Downstream*** (faroles en filas y dos remolinos de mariposas) · *Stay Until the Last Petal* (aguantar) | W11 | 3 |
| `castle12` | *Starless Sky* | **Kaguya** | Joyas de cinco colores y bambú · *Bamboo, but Upside Down* · joyas que cambian de color · *Five Gifts and One Refund* · ***One Moon, Slightly Used*** (corros de joyas que se paran a medio camino y se abren otra vez) · *One More Minute of Moonlight* (corros que vuelven por donde vinieron) | W12 | 4 |
| `castle13` | *Dragon's Furnace* | **Utsuho** | Chispas y un sol · *Somebody Fed the Sun* · brasas · *Please Do Not Lean on the Rods* (láseres) · *Every Road Ends at the Chimney* (todo cae hacia dentro) · ***Warm-Up Laps for a Small Star*** (soles pequeños que dan vueltas) · *The Day Nobody Turned Off* (soles que rebotan) | W13 | 4 |
| `castle14` | *Dread Gate* | **Remilia**, detrás de sus invitadas | *First on the Guest List* (Daiyousei) · *Arriving With the Lights Off* (Rumia) · *Fashionably Cold* (Cirno) · *House Band at Midnight* (Mystia) · *The Gatekeeper's Night Off* (Meiling) · murciélagos y gotas · *A Toast to Whoever Is Left* · *The Hostess Bows Last* | W14 | 4 |

## Música (22/12/2026, punto 28 y P11)

Cada castillo lleva **dos pistas**, como los Touhou: la del nivel suena mientras dura el nivel, también durante la entrada y el diálogo de la jefa, y **al acabar el diálogo**
(él, 27/12/2026; antes sonaba desde que entraba) la suya la sustituye con **1 s de fundido** (`startFight` → `startBossMusic`: la vieja baja mientras la nueva sube). **Regla del usuario (25/12/2026): las dos pistas son siempre las de la fase
de Touhou donde sale esa jefa**, la del nivel y la suya, según los comentarios de música de cada juego (`musiccmt.txt`). Claves `danmaku/castleN_stage` y `danmaku/castleN_boss` en
`assets/shared/music/` y `loops.json`, sacadas de las copias del usuario con `tools/ports/touhou_music.py` (`TRACKS`). En el JSON: `music` (nivel), `musicBoss`, `musicTitle` y `bossTitle`
(el panel de la derecha cambia de título; EXTRAS enseña el de la jefa). Las de Raymond, en su sección. Game over: `danmaku/game_over` (ver «Pantallas»).

| Castillo | Jefa | Fase | Música del nivel | Música de la jefa |
|---|---|---|---|---|
| `castle1` | Suwako | TH10, Extra | *Tomorrow Will Be Special, Yesterday Was Not* | *Native Faith* |
| `castle2` | Satori | TH11, 4 | *Heartfelt Fancy* | *Satori Maiden ~ 3rd Eye* |
| `castle3` | Cirno | TH06, 2 | *Lunate Elf* | *Tomboyish Girl in Love* |
| `castle4` | Rin | TH11, 5 | *Lullaby of Deserted Hell* | *Corpse Voyage ~ Be of good cheer!* |
| `castle5` | Sakuya | TH06, 5 | *The Maid and the Pocket Watch of Blood* | *Lunar Clock ~ Luna Dial* |
| `castle6` | Youmu | TH07, 5 | *Eastern Ghostly Dream ~ Ancient Temple* | *Hiroari Shoots a Strange Bird ~ Till When?* |
| `castle7` | Alice | TH07, 3 | *The Doll Maker of Bucuresti* | *Doll Judgment ~ The Girl who Played with People's Shapes* |
| `castle8` | Nitori | TH10, 3 | *The Gensokyo the Gods Loved* | *Akutagawa Ryuunosuke's "Kappa" ~ Candid Friend* |
| `castle9` | Aya | TH10, 4 | *Fall of Fall ~ Autumnal Waterfall* | *Youkai Mountain ~ Mysterious Mountain* |
| `castle10` | Sanae | TH10, 5 | *The Primal Scene of Japan the Girl Saw* | *Faith is for the Transient People* |
| `castle11` | Yuyuko | TH07, 6 | *Ultimate Truth* | *Bloom Nobly, Ink-Black Cherry Blossom ~ Border of Life* |
| `castle12` | Kaguya | TH08, 6 | *Voyage 1969* | *Flight of the Bamboo Cutter ~ Lunatic Princess* y, en su última carta, ***Voyage 1970*** |
| `castle13` | Utsuho | TH11, 6 | *Hellfire Mantle* | *Solar Sect of Mystic Wisdom ~ Nuclear Fusion* |
| `castle14` | Remilia | TH06, 6 | *The Young Descendant of Tepes* (también en W2X) | *Septette for the Dead Princess* |

## Archivos

| Archivo | Papel |
|---|---|
| `source/states/DanmakuSelectState.hx` | Elegir jugable y, después, traje (dos pasos); enseña cómo dispara cada una |
| `source/states/DanmakuState.hx` | El nivel: oleadas, diálogo, jefe, bombas, objetos, HUD, pausa, game over y STAGE CLEAR |
| `source/objects/danmaku/DmPlayer.hx` | Reimu y Marisa: velocidad, orbes (los de Reimu giran), hitbox, disparos (`STYLES`) |
| `source/objects/danmaku/DmPattern.hx` | Los patrones de ToD (`DmPattern`) y quién los dispara paso a paso (`DmEngine`) |
| `source/objects/danmaku/DmBullet.hx`, `DmEnemy.hx`, `DmSprite.hx` | Balas, enemigos con sus rutas y lo que se puede disparar (`DmTarget`) |
| `source/objects/danmaku/DmStage.hx` | El escenario en 3D de la fase de cada jefa y el fondo de sus cartas (ver «Fondos», en «Invariantes») |
| `source/objects/danmaku/DmTricks.hx` | Lo que cada jefa le hace al juego y no solo a sus balas |
| `source/objects/danmaku/DmTour.hx` | Solo debug: mide la dificultad de los castillos (ver «Dificultad») |
| `source/objects/danmaku/DmSound.hx` | Los efectos del combate al estilo de ZUN: un canal por sonido, una vez por fotograma, volumen propio y lado |
| `source/objects/danmaku/DmPortrait.hx` | `DmTalker`, el personaje de pie del diálogo, y `DmCutIn`, el arte que cruza el campo con una carta o una bomba |
| `source/backend/DanmakuData.hx` | Carga de los JSON, jugables, trajes y lo que se guarda en la partida |
| `source/backend/DanmakuKeys.hx` | Las leyendas de teclas: qué teclas o botones funcionan ahora (teclado o mando) en el panel, elegir jugable y EXTRAS; `one(acción)` da solo la primera, para las frases de ayuda |
| `source/objects/HoldToSkip.hx` | «Hold SPACE to skip» (la pieza de las canciones): aquí salta el diálogo de la jefa; con `dialX`/`dialY` se pone en otro sitio que la esquina de la ventana |
| `source/states/ExtrasState.hx` | Menú EXTRAS: el «Stage Select» con una tarjeta por nivel de `DanmakuData.LIST`, cinco a la vista y desplazamiento |
| `source/objects/danmaku/DmMenu.hx` | Piezas de esas dos pantallas y del rótulo de fase: tela (`DmCloth`), retrato con sombra (`DmFigure`), leyenda (`DmLegend`), textos y estrellas |
| `source/states/OverworldState.hx` | `startDanmaku`, `prepareSong`, `goToSong`, `reopenMenu` (volver sin jugar reabre el menú previo) |
| `assets/shared/data/danmaku/<nivel>.json` | Un nivel por archivo; se edita a mano |
| `assets/shared/data/danmaku/patterns.json` | Los patrones, por su nombre. Los de los castillos (`SH_`, `SH2_` a `SH14_`) se cambian **a mano aquí** desde el 29/12/2026 |
| `assets/shared/data/danmaku/stages/`, `images/danmaku/stages/` | El escenario de cada fase. Los genera `tools/danmaku_stages.py` |
| `assets/shared/data/danmaku/bullets.json` | Cómo se pasa cada bala de GPT (fotogramas, ritmo, hacia dónde apunta). Lo genera `tools/danmaku_gpt.py` |
| `art/gpt_personajes/`, `tools/danmaku_gpt.py` | Las hojas limpias de GPT que usa el juego y cómo entran en el atlas |
| `assets/shared/images/danmaku/` | `sprites` (atlas), `masterspark`, `wave`, `portraits/`, `fields/`, `spells/`, `frames/`, `menu/`, `effects/`, `gems/` |
| `tools/danmaku_boss_patterns.py` | Los ataques de las jefas de los castillos 6 a 14 (`DM_YOUMU_...` a `DM_REMILIA_...`), con su dibujo puesto; los lee `tools/danmaku_custom_patterns.py` |
| `tools/build_danmaku.py` | Copia de ToD a `art/tales_of_danmaku/` lo que se usa y monta atlas, marcos, los retratos de Mystia, Rumia y Daiyousei, patrones y sonidos |
| `tools/danmaku_touhou.py` | Las dos hojas de combate que usa el juego (Touhou y las de antes, al doble) y sus efectos |
| `tools/danmaku_skin.py` | El tono de piel de los cuatro retratos de Touhou 13.5 |
| `tools/danmaku_portraits.py` | De la entrega del 23/12 saca los retratos de diálogo y el arte de carta (ver «Retratos y arte de carta») |
| `tools/danmaku_hitbox_canvas.html` | La hitbox de ToD rasterizada con su propio código de canvas (ver «Comportamiento», Choque) |
| `tools/build_pause_th11.py` | Genera `pause/th11` (canciones) y `pause/th11_danmaku` (pausa y game over del danmaku) |
| `tools/ports/th11_hud.py` | Las letras y las piezas del HUD, sacadas del Touhou 11 del usuario (ver «Aspecto de Touhou 11») |
| `tools/ports/th11_menus.py` | `images/danmaku/menu/`, los marcos con alas de `frames/` y `data/danmaku/menu.json` (ver «Pantallas de Touhou 11»). Volver a ejecutarlo al cambiar el nombre, el lema, el color, la jefa o la cara de un castillo |
| `tools/ports/tales_of_danmaku.py` | Marco de antes, viñeta, gemas, y fuentes (también de ToD) |

## Un nivel (JSON)

- `castle`, `place`, `intro`: el rótulo de entrada. `subtitle` (22/12/2026): el subtítulo del nivel («The Frozen Gate»); **los 14 los escribí yo y son provisionales**: el usuario los cambiará.
  Hoy no se enseñan en ninguna pantalla (iban en la maqueta 17-04, el título del nivel, que no eligió), solo están guardados para cuando haya donde ponerlos. `name`, `boss`, `color`: el jefe. `music` (la pista del nivel) y `musicBoss` (la de la jefa), con sus
  títulos `musicTitle` y `bossTitle` (ver «Música»).
- `waves`: cada oleada lleva `at` (segundo), `enemy`, `path`, `x` e `y`, `count`, `gap`, `hp` y `patterns`. `x: [desde, hasta]` se reparte entre
  los enemigos; `y` puede ser una lista, que se alterna. Las posiciones son **las de ToD (campo de 256x280)**: el juego las pasa al nuestro
  (320x352) multiplicando por `DmPlayer.K` = 1,25, igual que todas las velocidades. Los tiempos no cambian.
- `bossAt`: cuándo entra el jefe (espera hasta 8 s a que no queden enemigos).
- `dialogue`: por jugable, líneas con `who` (`boss` o `player`), `face` y `text`. **Diálogos de Touhou sin nada que ver con BF ni con la canción**,
  absurdos y con memes (lo pidió él, 21/12/2026): Rumia y «Is that so~?», Cirno y el nueve, Reimu y las donaciones, Marisa y lo que «toma prestado».
  `face`: `neutral`, `happy`, `confident`, `determined`, `angry`, `confused`, `worried`, `surprised` o `defeated`; si falta el dibujo, `neutral`. Sin saltos de línea a mano: el cuadro parte el texto.
- `phases`: los ataques. `hp`, `time`, `drift` y `every` (cada `every` s se va a un lado o vuelve), `drops` (por nombre de objeto), `patterns` y,
  si es una carta de hechizo, `name`. **`bar`** (22/12/2026): a qué barra de la jefa pertenece. Un ataque normal y la carta que le sigue comparten barra (el tramo
  blanco es el normal; el rojo, la carta); una carta sin normal delante lleva su barra entera. La **última fase de cada nivel es siempre una carta**.
- Campos del 21/12/2026 (castillos 4-14), todos opcionales:
  - Nivel: `power` (con el que se empieza; 1 por defecto). La ventisca del 11 (`wind`), que empujaba a la jugable de lado a lado, **fuera desde el 30/12/2026** (él: «si es mecánica de viento, quítala»).
  - Nivel: **`win`** (30/12/2026): como `dialogue`, lo que se dicen **después de ganarle** (ver «Comportamiento», «Jefe»).
  - Fase: **`music`** y `musicTitle` (30/12/2026): esa carta trae su propia música, con el mismo cruce de 1 s que la de la jefa (`swapMusic`), y el título cambia en el panel. La última de Kaguya, *Voyage 1970* (`danmaku/castle12_last`), como en su juego.
  - Patrón: **`appear`** (30/12/2026): segundos que tarda en aparecer cada bala, para las que salen en mitad del campo (ver «Balas que aparecen»).
  - Fase: `move` (cómo se mueve el jefe): `drift` (lo de siempre), `sides` (de un lado al otro cada `every` s), `stops` (por la lista `stops`, en
    `moveTime` s), `ellipse` (vuelta lenta, `center` y `radii`) y `charge` (**embiste** hacia donde está la jugable a `speed`, sin bajar de `low`; al llegar
    dispara, espera `pause` s y vuelve a embestir). `at` lo pone en un sitio al empezar. Al moverse (`drift`, `sides`, `stops`) los patrones empiezan otra vez, como en ToD:
    sin moverse, uno con `maxShots` se acaba y no vuelve. Con `afterDone: true`, en cuanto acaban todos se mueve (o, en la elipse, sigue) y empiezan otra
    vez, como RumiaLantern en ToD.
  - Fase: `cycle` (grupos de patrones) y `cycleTime` (segundos, uno para todos o uno por grupo): los grupos **se turnan**, como los estados
    de Meiling y la fase 3 de Mystia en ToD. `patterns` lleva todos (lo usa `build_danmaku.py`). Moverse no los reinicia.
  - Fase: `boss` y `who` cambian el dibujo y el nombre del jefe en ese ataque (Daiyousei antes de Cirno, la sombra de Rumia, el desfile del 14).
  - Fase: `partners`: **otras jefas a la vez**, cada una con `boss`, `x`/`y` (respecto a la jefa), `spin` (radianes por segundo, girando a su alrededor) y sus
    `patterns`. Se les puede disparar y el daño va a la vida de la fase.
  - Fase: `veil`: **a oscuras**. Un velo crece desde la jefa (`grow` px/s) y solo se ve cerca de los faroles (`lanterns`, 0 = ninguno), de la jugable y,
    si hay `bossLight`, de la jefa. Los faroles caen y sueltan un anillo de `ring` balas a `ringSpeed`; `balls` y `rise`, bolas moradas que suben.
  - Oleada: `stop [x, y]`, dónde se para en las rutas nuevas.
  - Oleada: `gift`: lo que suelta **además** el primero de ella que cae (`bomb`: la única bomba del camino).
- El reloj de las oleadas (`stageTime`) y «Playing Time», la pausa y el mejor tiempo (`playTime`) son dos distintos (23/12/2026). `midboss` ya no existe (29/12/2026).

**Un nivel nuevo**: su JSON, su id en `DanmakuData.LIST` (la lista de EXTRAS ya se desplaza: 8 filas visibles), sus sprites y su marco en `tools/build_danmaku.py`, su escenario en `STAGES` de `tools/danmaku_stages.py` (y `fields/castleN.png`, para la ventana
de «Outfit Select»), sus retratos con `tools/danmaku_portraits.py`, su música en `tools/ports/touhou_music.py` y el campo `danmaku` del nodo.

## Los disparos al estilo Touhou: `shot` y `moves` (27/12/2026)

Él, el 27/12: «no me gusta el diseño de patrones […] cómo son los de los Touhou originales, ya que se sienten muy flojos los que tenemos ahora», para todos los danmakus.
**Los catorce están hechos** (él vio la muestra de `castle1` y pidió los demás). Los diseños de partida, en `tools/danmaku_shots.py` (motor, hadas de cualquier castillo y `castle1`) y `tools/danmaku_shots_castles.py` (del 2 al 14), con nombres `SH_`.
**Desde el 29/12/2026 ya no se escriben desde ahí** (`--poner` se niega): las cartas nuevas y la dificultad de hoy están solo en `patterns.json` y en el JSON de cada castillo, y es ahí donde se cambian.

Lo que se aprendió leyendo los ataques de sus Touhou 10 y 11 en Normal (solo para aprender: **ninguno se calca**), comparados con los nuestros:

| | Touhou 10 y 11 | Los nuestros de antes |
|---|---|---|
| Balas por disparo | de 30 a 130, en 2 a 8 capas | de 1 a 30, casi siempre en una capa |
| Balas en pantalla | de 150 a 500, y 900 en las más densas | de 50 a 110 en los castillos 6 a 14 |
| Forma | figura entera, torcida, y su espejo encima | anillos sueltos |
| Ritmo | ráfaga, descanso y otra vez al revés | un goteo seguido |
| Camino de la bala | frena, curva, cae, se para y vuelve a apuntar | casi siempre recta |
| Papeles | una capa fija que hace las paredes y otra apuntada que obliga a moverse | una cosa o la otra |

- **`shot`** (`DmVolley`): `ways` caminos por `layers` capas, de `speed` (la primera) a `speedEnd` (la última), cada capa torcida `twist`. `aim` apunta (si no, el centro es hacia abajo);
  `arc` lo hace abanico (0 = anillo entero); `half` lo corre medio hueco. `rotStep`, lo que gira en cada disparo. `mirror`: `both` (las dos manos a la vez), `shots` o `groups` (por turnos).
  `group` disparos seguidos, uno cada `cooldown`, y `rest` de descanso; `groupStep`, lo que gira de un grupo al siguiente. `origins`: desde otros sitios (`x`, `y` respecto a quien dispara, o del
  campo con `abs`, y `hand` -1 para el espejo). `colors` por capa, `mirrorColors` y `mirrorSkin` para la otra mano. `jitter`, `speedJitter`, `speedStep` y `radius`, para afinar.
  **Figuras** (27/12): `poly` (polígono de tantos lados), `petals` con `depth` (flor), `heart` (corazón), `skew` (la inclina), `scatterX` y `scatterY` (nace repartida), `skins` (un dibujo por capa) y `lock` (toda la ráfaga apunta a donde ella estaba al empezar).
  `bounces`: cuántas veces rebota en los bordes. Un `shot` con láser avisa, quema y se deshace.
- **`moves`** (`DmMove`), lo que hace cada bala después, por orden: `time` (lo que dura; 0 = al momento), `to` o `mul` (la velocidad a la que llega, en píxeles o en veces la suya), `set` o `setMul`
  (la que coge de golpe), `curve` (radianes por segundo), `turn`, `head` o `aim` (gira, mira a un ángulo o vuelve a apuntar), `pull` y `force` (cae hacia un lado; `max`, su tope), `emit` (suelta
  otro `shot`), `sync` (espera a ese segundo de la ráfaga: todas a la vez, hayan salido cuando hayan salido), `color` y `skin` (cambia de aspecto) y `end` (desaparece). En la mano del espejo, curvas y giros van al revés.
- **Fase:** `keep: true` hace que la jefa se mueva cada `every` s **sin empezar otra vez los patrones**, y `moveAt`, cuándo es la primera: así se mueve en el descanso y el dibujo no se rompe.

## Dificultad (29/12/2026)

Él: «están muy difíciles. La idea es que […] sea para personas que jueguen normalmente Touhou entre dificultad fácil y normal, tirando para normal y un poco difícil, pero poquísimo».

- **La medida**: golpes por minuto de un jugador simulado que ve las balas con 0,2 s de retraso. Meta: de 1 a 2,4 según el castillo (el 1, el más fácil; el 14, el que más), un tercio más en la última carta, y de media no más de 130 a 210 balas en el campo.
- **Cómo se ha bajado**: cada nivel de suavizado son un 9 % menos de balas y un 3,5 % más lentas; de 1 a 5 niveles según la fase, los justos para llegar a la meta. No cambian ni la figura ni **la duración de cada vuelta de disparos**, que es con la que cuadra
  lo que hace la jefa (`every`, `moveAt`, `DmTricks`): en los chorros se sueltan menos disparos sobre la misma curva. En el camino, dos niveles (tres en los castillos 1 a 3), y además un solo anillo por disparo en las hadas que cruzan en fila (`*_RING`) y en los espíritus (`*_WISP`): dos filas seguidas llegaban a más de 400 balas a la vez. El bambú y los cinco regalos de Kaguya, el río de Nitori y los pétalos de Youmu, además, a mano.
- `python -B tools/danmaku_sim.py assets/shared/data/danmaku 12:1 5` mide una carta o un castillo **sin abrir el juego**, en segundos (`--foto <carpeta>` la dibuja). No sabe de `DmTricks` ni de las oleadas del camino: donde haya un truco que retiene las balas (las que congela Cirno en el castillo 14 pasaban de 400), medir en el juego.
- En el juego, `-danmaku castle1 -dm-bot -mute -dm-tour castle1,castle2 -dm-seeds 2 -dm-fast 20 -dm-out <archivo>` juega los castillos seguidos y apunta golpes, muertes, bombas y balas de cada trozo (`DmTour`); con `-dm-data <carpeta>`, los datos de otra carpeta (para comparar dos versiones), y con `-dm-photos <carpeta>`, fotos. **El castillo de `-danmaku` tiene que ser el primero de `-dm-tour`**: si no, la primera partida juega uno y se apunta con el nombre del otro.
- **Medido en el juego, de antes a ahora** (castillo entero, una partida con cada jugable): de 191 golpes a 128 en los catorce, de 2,2 a 1,4 por minuto; lo más cargado, de 527 balas a la vez a 342. Con dos partidas hay mucho azar: para decidir sobre un castillo, al menos seis (`-dm-seeds 6`).
- El suavizado se aplicó una vez, sobre los datos: **no volver a pasarlo**. Para tocar una carta, su patrón en `patterns.json`, y medirla.
- **30/12/2026, otra bajada, encima de esa y también una sola vez** (él: más fácil todavía, «entre dificultad normal y fácil, tirando para normal. Pero pues recuerda también la parte fácil»): **un cuarto menos de balas y un 10 % más lentas** en las jefas y en el camino de los catorce
  castillos; las dos batallas de Raymond no se tocan. La figura de cada carta se conserva (el sello de Youmu perdía un pétalo con un camino menos y se quedó con los cinco).
  Con el simulador, seis partidas en cada una de las 75 fases de jefa: de 1,15 a **0,57 golpes por minuto** y de 131 a 107 balas de media en el campo; lo más cargado, de 285 a 239. **Quitar balas no siempre lo hace más fácil**: seis fases salían igual o más duras (los huecos caían encima de quien juega) y se rehicieron a mano: el nenúfar de Suwako (`SH_SUWAKO_LILY`, cinco pétalos), las chispas de Orin (`SH4_SPARKS`, cinco puntas), los pétalos de Youmu (`SH6_DRAFT`, una sola fila), los gigantes de Alice (`SH7_GIANT_*`, dos filas), las mangueras de Nitori (`SH8_HOSES`, abiertas 0,6) y las joyas de Kaguya (`SH12_TRADE_*`, tres anillos). Para comparar una fase, 18 partidas o más: con seis hay azar. En el juego (`DmTour`): del castillo 5 al 14, cuatro partidas de cada uno, de 221 a **149 golpes**; del 1 al 4, que ya eran los más suaves, ocho de cada uno, igual (94 a 88), con un 20 % menos de balas a la vista. El pico de todos, de 365 balas a 332. El jugador de prueba no ve los avisos de los láseres: por eso el tercer ataque de Alice le da lo mismo que antes. Los dibujos en espejo (`mirror: both`) son los que peor llevan perder disparos: ahí es mejor quitar un pétalo o una fila que espaciar la tanda.
- **30/12/2026, sin bombas y con todas las cartas** (él: «que sea posible obtener todas las spell cards y terminarlas antes de que se acabe el tiempo»). Medido con el jugador de prueba sin tirar ni una bomba y sin morir (`-dm-pure`), con los dos personajes y sus dos disparos, el poder del nivel y el
  reloj quitado: **los 74 ataques que se vacían a tiros se pueden vaciar**, pero 40 podían quedarse sin tiempo. Cada reloj es ahora el del peor de los cuatro recorridos más un 10 %, sin bajar nunca del que tenía y con tope en 75 s: **52 ataques tienen más tiempo**. Donde ni con 75 s bastaba, la jefa tiene además menos vida (**10 ataques**,
  de un 10 a un 25 %): el primero del 11, *Third Eye* (2), *Cart Sign* (4), *Sword Sign "Practice Swings"* (6), *Puppet Sign* (7), *Kappa Sign* (8), *Gale Sign* (9), *Reactor Sign* (13), y *Dark Sign* y *Blood Sign* (14). La carta de aguantar del castillo 11 no cambia: acaba sola.
  **Repetido con otras cuatro semillas**, cinco llegaban a los 75 s justos con el primer disparo de Marisa y tienen ahora 90: el primero del 11, *Gale Sign*, *Reactor Sign*, *Blood Sign* y *Scarlet Sign*. *Puppet Sign* (7) se agotaba en la mitad de los intentos, porque el jugador de prueba se arrincona lejos de Alice; debajo de ella la vacía en 19 a 40 s. Tiene ahora 90 s y otro poco menos de vida (250).
- **30/12/2026, sin recibir ni un golpe** (él: «probar que se puedan pasar enteros sin recibir golpes»): de los 75 ataques, el jugador de prueba tiene alguna pasada limpia en 72. En los otros tres nunca la ha tenido: el tercero del 7 (mínimo, 2 golpes), *Bamboo, but Upside Down* (12; mínimo, 3 en 27 intentos) y *Scarlet Sign* (14; mínimo, 2 en 25). Ninguno lleva trucos de `DmTricks`, y en el simulador salen limpios 21, 10 y 26 veces de cada 30 (`.claude/super/dm3/limpias.py`, local). El más duro, el del 12: si él lo ve imposible, es el primero que hay que aflojar.
- Se aplicó una vez, sobre los datos. **No volver a pasar `pone.py`**: bajaría la vida otra vez.
- **Vidas** (30/12/2026): se empieza con **2** en vez de 3, y con **una vida extra por castillo** (dos en el 9 y el 13): antes, entre una y cuatro. Con menos balas y más lentas, el margen sale de ahí y no de acumular vidas.

## Balas que aparecen (30/12/2026)

Él, de Satori: «quiero que esas balas que aparecen de la nada tengan una animación de aparición». Con `appear` en el patrón, la bala no sale ya hecha: durante esos segundos es una niebla de su color que se encoge de 2,8 a 1 vez su tamaño mientras se vuelve
sólida (`DmBullet.appearing`, como la nube de las balas de Touhou), y mientras tanto **ni da ni se roza**. Lo llevan los corros de Satori alrededor de quien juega (0,6 s, `SH2_ECHO`), los tajos de Youmu (0,3 s) y los cuchillos que Sakuya deja puestos (0,22 s). No atrasa
el patrón: la bala se mueve igual por debajo.

## Pagar por saltárselo (30/12/2026)

Él: «si se pierde 5 veces, la idea es que salga un cuadro de texto de Raymond ofreciéndote saltarte el danmaku a cambio de un buen precio».

- Se cuentan las veces que se pierde cada castillo **desde el mapa** sin haberlo ganado (`danmakuLosses`). A la quinta, 1 s después de abrirse el game over, se mete Raymond (`substates/DanmakuOffer`, sobre `RaymondInterrupt`) y ofrece saltárselo por **800 EXP**, siempre lo mismo
  (`DanmakuData.SKIP_PRICE`). A quien aún no la conoce le habla sin nombre ni cara. Desde entonces la oferta se queda en el game over, en el hueco de «Save Replay»: *Take the Offer & Move On* / Pay 800 EXP.
- Pagar cobra los 800, lo apunta en `danmakuPaid` y sigue a la canción del castillo. Sin EXP bastante, lo dice y no pasa nada. **Pagar no es ganar**: ni da la estrella (`migrateDanmakuStars` mira `danmakuDone`, no esta lista), ni sale como vencido en DANMAKUS, ni abre a Reimu.
- **La estrella se puede sacar después**: mientras falte, el menú previo de ese castillo tiene una vuelta más, **SONG o DANMAKU** (`DanmakuData.choosable`, `PreSongSubState.danmaku`), con la jefa en vez de la portada y lo que se lleva hecho en él. Al ganarlo se va de `danmakuPaid`,
  da su estrella y, si el castillo ya estaba superado, vuelve al mapa a llenarla sin repetir la canción (`OverworldState.gateStarHome`; si era la última, abre su camino secreto).
- Las frases, en `game_lines.json` (`danmaku_offer` y `danmaku_choice`), de ejemplo. Para verlo: `-dm-losses`, `-dm-offer` y `-dm-paid` (`docs/guides/testing.md`).

## Lo que cada jefa le hace al juego: `DmTricks` (27/12/2026)

Él, el 27/12: «sobre las mecánicas de ciertos jefes, tipos Youmu o Sakuya, ¿ya están? La idea es hacer los danmakus muy fieles». Hasta entonces solo lo imitaban sus balas. `source/objects/danmaku/DmTricks.hx` lo hace de verdad, según lo que diga la fase
(solo en pleno ataque, nunca durante la declaración de la carta). Las mecánicas son las de Touhou; los patrones, nuestros.

| Jefa | Dónde | En la fase | Qué pasa |
|---|---|---|---|
| **Sakuya** | castillo 5, sus dos cartas | `stop` {`every`, `at`, `time`, `hop`, `patterns`} | Para el tiempo: se queda quieto **todo**, también quien juega, sus disparos y el reloj, en gris. Solo ella sigue: coloca cuchillos (alrededor de quien juega, con `near` en `origins`, o a los lados), que arrancan despacio al volver |
| **Youmu** | castillo 6, sus dos cartas | `slow` {`every`, `at`, `time`, `to`, `dash`, `cut`} | Al cortar, todo va a cámara lenta (`to`). Con `dash` cruza el campo en un parpadeo y con `cut` parte las balas grandes, que se abren en ese patrón |
| **Cirno** | castillo 3, última carta; castillo 14 | `frost` {`every`, `at`, `time`, `to`} | Congela todas las balas: blancas y quietas; al rato se van cada una por su lado, cada vez más deprisa |
| **Rin** | castillo 4, última carta | `partners` con `hp`, `revive`, `last` y `spirit` | Cuatro hadas con vida propia: caen, sueltan un corro de almas y a los 3,2 s se levantan. Sustituye al velo de esa carta |
| **Satori** | castillo 2, última carta | `recall` {`reimu0`, `reimu1`, `marisa0`, `marisa1`} | Recuerda a otra jefa según quién juega y con qué disparo: Aya, Sanae, Alice o Nitori (sale «Recollection: ...») |
| **Yuyuko** | castillo 11, **carta nueva**: «Stay Until the Last Petal» | `survive` | Después del cerezo, una última carta en la que no se le puede dar: aguantar 34 s es ganarla. La barra baja con el tiempo |
| **Utsuho** | castillo 13, última carta | `pull` {`force`} | Su sol tira de quien juega (34 px de ToD por segundo) |
| **Aya** | castillo 9, **carta nueva**, la última: «Tomorrow's News, Delivered Yesterday» | `rush` {`at`, `every`, `step`, `times`, `high`, `low`, `patterns`} | Sale por un lado y cruza el campo ocho veces, de 0,83 s a 0,27 s cada pasada (en su Touhou 10 van de 0,83 a 0,17). Una raya de viento avisa de la altura. Las hojas se quedan donde ha pasado y luego caen. Sus otros patrones, solo entre tandas |
| **Sanae** | castillo 10, su primera carta | `stars` {`at`, `every`, `time`, `size`, `steps`, `spots`, `pattern`} | Dibuja dos estrellas de cinco puntas línea a línea; acabadas, crecen sin perder la forma |
| **Kaguya** | castillo 12, última carta | `last` | **Last Spell**: no se pueden usar bombas y un golpe no quita vida, pero acaba la carta (y el castillo se da por ganado, como allí). Al empezar lo dice un aviso |
| **Remilia** | castillo 14, última carta | patrón `SH14_ENCORE` | Balas grandes que dejan una estela de gotas quietas que, al rato, echan a andar de lado |
| **Mystia** | castillo 14 | `veil` con `light` | Ceguera nocturna: solo se ve alrededor de quien juega |
| **Nitori** | castillo 8, tercer ataque | `cloak` {`every`, `at`, `time`} | Camuflaje: ella y su círculo casi no se ven |
| **Daiyousei** | castillo 14 | `move: "warp"` | Desaparece y sale en otro sitio |

Meiling, Rumia y Suwako no tienen mecánica propia: en los juegos lo suyo son los patrones. Alice lleva sus muñecas en los patrones y como acompañantes (`partners`).

En el 14, Rumia llega también a oscuras. Los segundos de `every` y `at` son del juego: con el tiempo parado no corren, y así cuadran con las ráfagas. Sakuya y Youmu no lo usan si quien juega acaba de caer o está en plena bomba.
El gris es `TimeStopShader`, el de las canciones de Sakuya, sobre la cámara del campo (sin los colores del revés de las canciones: aquí pasa cada pocos segundos y deslumbraba); sin «Shaders» no hay gris, pero todo se para igual.

## Dibujos de GPT (23/12/2026)

- **Fuentes** en `art/gpt_personajes/`, copias de las carpetas `limpio/` (llevan retoques a mano: no rehacerlas desde los originales).
- **Combate**: celdas de 48 (antes 32). Jefas: 4 fotogramas quieta y 4 moviéndose a la derecha, volteados hacia la izquierda. Jugadoras: quietas de espaldas y
  **se inclinan al moverse de lado** (`lean_<quién>_<traje>_N`, volteado a la derecha). El punto de impacto no cambia; los orbes, el nacimiento de los disparos y la
  caja de la jefa (`DmTarget.half`: 19 con 48 px, 15 con 32) sí se recolocaron.
- **Balas**: las 76 están en el atlas como `<personaje>_<pieza>_<n>`. Un patrón lleva `skin` y `skinScale`: **solo cambia el dibujo** (el tipo de bala, y con él el
  giro, el rebote y el choque, sigue siendo el de `bullet`; si el dibujo es más pequeño que el círculo de las balas grandes, el círculo encoge con él). Qué lleva
  cada jefa lo dicen las reglas de `tools/danmaku_gpt.py`; un nombre de patrón con `SW_`, `SA_`, `RN_` o `SK_` es la copia para Suwako, Satori, Rin o Sakuya del de ToD
  que queda al quitar el prefijo (`YM_`, las de Youmu). Los de las demás, en `tools/danmaku_boss_patterns.py`, llevan el `skin` escrito. Las jugadoras disparan sus balas (amuletos y yin-yang de Reimu, estrellas y láser de Marisa, sellos y Master Spark).
- **Contorno claro** (`RIM`): la pluma de Aya y el murciélago de Remilia, de borde oscuro, se perdían sobre el fondo de su castillo; llevan un píxel claro alrededor, que no cuenta para el choque. El murciélago de Touhou 8, que es el que se usa, también lo lleva desde el 27/12/2026 (`rim` en `tools/danmaku_touhou.py`).
- **Fases con `cycle`**: al cambiar de grupo sus patrones empiezan de cero. Un patrón que está en dos grupos seguidos no debe repetirse justo antes del cambio (salen dos tandas pegadas, como el muro
  de soles que hacía Utsuho): su `cooldown`, mayor que el `cycleTime`, o que el último tiro quede lejos.
- **Piezas alargadas** (`LONG` en `tools/danmaku_gpt.py`): el tajo de Youmu, el bambú de Kaguya y la lanza de Remilia chocan como un palo (`DmBullet.capsule`, de la media
  longitud `half` de `bullets.json`), a lo largo de la marcha o, el tajo, de través (`across`). Las demás, como un punto con su radio.
- Las **dos muñecas gigantes** de Alice (`boss_alicedoll_N`) son su bala al doble; la otra mitad de Youmu, su bala de espíritu, con `frames` en `partners`.
- **Sin usar todavía**: las piezas que ningún patrón pide y Koishi, Mokou y Flandre.

## Caída de la jefa y fin de cada ataque (27/12/2026, como Touhou 11)

- **Se rompe un ataque o una carta** (`endAttack`): cada bala se deshace en un humo (`DmFx`) y una de cada cuatro en una estrella verde que va a la jugable (`item_cancel`; son puntos, como antes); dos aros que se abren,
  hojas de arce, temblor corto y su sonido.
- **Cae la jefa** (`'dying'`, 1,6 s): herida, se va a la deriva soltando hojas y aros; estalla con su sonido (`boss_die`), fogonazo (con «Flashing Lights»), tres aros, 56 hojas, la explosión y temblor fuerte.
- Para capturarlo: `-dm-attack <n> -dm-kill <s>` rompe el ataque a esos segundos (solo debug).
- Al llegar **desde el mapa**, la pantalla de elegir sale del negro en 0,8 s mientras entra lo suyo, y al volver se va a negro en 0,45 s (`curtain` de `DanmakuSelectState`).

## Los dibujos del combate: solo los de Touhou (él, 26/12/2026)

El 23/12 eligió pasar el combate a los sprites de Touhou 6 a 11 sin tirar los de GPT y Tales of Danmaku, con un ajuste para cambiarlos («Danmaku Sprites»). El 26/12 decidió: **solo los de Touhou**. El ajuste, la
tecla en «Outfit Select» y `-dm-art` ya no existen. Los de antes están guardados fuera del juego, en `art/danmaku_original/` (y los de GPT, en `art/gpt_personajes/`): no borrarlos.

- `DanmakuData.art(nombre)` da la imagen de combate: `images/danmaku/`, con `sprites.png/.xml`, `effects/`, `masterspark.png` y `wave.png`.
- La hoja va **al doble del campo** y `DmSprite.UNIT` (0,5) las pinta a un píxel de pantalla cada uno. Las de Touhou, suavizadas; las de antes, a píxel. Un píxel de Touhou son 0,8333 del campo (el suyo mide 384).
- Los hace `tools/danmaku_touhou.py`. Las hojas originales, en `art/touhou_combate/` (de la carpeta que preparó el usuario); la de pixel art, en `art/danmaku_pixel/` (la escribe `build_danmaku.py`). **No queda pixel art en la hoja**
  (él, 27/12/2026): lo que faltaba tiene pareja de Touhou (`twins`: faroles = llamas de TH06, ranas = la de Suwako de TH10, reloj = emblema de TH11, piezas de Flandre, Koishi y Mokou), las balas de Raymond son
  piezas de Touhou teñidas (`raymond_balas`), el hakkero ya no se dibuja y el aviso de enemigo por abajo es la marca **«Enemy»** (`hud/enemy.png`). El pixel art solo sale en las tiendas, en los trajes.
- **Reimu y Marisa**, en el juego de Touhou, son **las de Touhou 11** (decisión del usuario, 23/12/2026 por la noche, después de probar las de GPT): Reimu de pelo negro y Marisa rubia (`hair`), con los trajes recoloreados
  (`REIMU`, `MARISA`; `PLAYERS = 'zun'`). Con `PLAYERS = 'gpt'` salen las de GPT con el acabado de ZUN (maqueta E, la de antes): hay que volver a ejecutar el script. En «Original» siguen las de GPT.
- Solo en los de Touhou: el **círculo mágico** que gira detrás de la jefa mientras ataca, y el engranaje de FOCUS, que gira.

## Sonido, como ZUN (23/12/2026)

Análisis en `docs/ANALISIS_AUDIO_DANMAKU.md`. Lo lleva `source/objects/danmaku/DmSound.hx`: cada efecto tiene **un solo canal** (si se repite, se corta y empieza), suena **una vez por fotograma** aunque lo pidan
cincuenta balas, con **su volumen** (`GAIN`, sacado de la tabla de ZUN respecto a la música; desde el 30/12/2026, todos un 25 % más altos, +2 dB, con `BOOST`) y **del lado del campo** donde pasa (`PLACED`, `MAX_PAN` 0,3; esos se pasan a mono al cargarlos). La música va a 1.
Las balas tienen tres sonidos (`bullet`, la jefa; `bullet_small`, las hadas; `bullet_ring`, 16 o más a la vez): los dos nuevos los saca `tools/ports/touhou_bullet_sounds.py` de Touhou 11.
**Todos son de Touhou 11 desde el 25/12/2026** (lo pidió él): los que faltaban (cargar, láser, cañón, Master Spark, sellos, vidas, menús...) los copia `tools/ports/touhou_sounds.py` de su carpeta
`sonidos-touhou-06-a-11`, con el volumen que les pone ZUN.

## Retratos y arte de carta (23/12/2026)

Los dibujos son de Touhou 12.3, 13.5 y Soku2 (decisión del usuario; `docs/PLAN_ARTE_GPT.md`, `docs/CREDITS.md`).

- **Diálogo** (`DmTalker`; desde el 23/12/2026, **como en Touhou 11**, maqueta B elegida por el usuario): la jugable de pie a la izquierda y la jefa a la derecha, volteada, hasta el pie del campo; **sin cuadro**:
  el texto va encima, letra a letra, sobre una sombra suave (`menu/talk_shade`, de `tools/ports/th11_menus.py talk`). No pone quién habla: lo dicen el retrato encendido (la otra, oscurecida y algo apartada) y el
  tono de la letra. Con la segunda frase de la jefa (27/12/2026; antes, la primera) entra desde la derecha su **rótulo** (apodo, nombre y tema; `talkLabel`), a la vez que empieza a sonar su tema, y se va cuando contesta la jugable. El apodo está en `BOSSES`, en `th11_menus.py`, que
  lo pasa a `data/danmaku/menu.json`. Los retratos van en `camTalk` (640x704, a resolución de pantalla), a 1,07; los cuatro de Touhou 13.5 (`BIG_PORTRAITS`), a 0,8 de eso para que las cabezas casen.
  Se cargan al empezar a hablar y se sueltan al acabar (`Paths.freeImage`): son unos 25 MB.
- **Archivos**: `portraits/<id>/<cara>.png`; `<cara>_r.png`, la que se voltea si va a la derecha (trae la luz y los símbolos ya preparados). Mystia, Rumia y Daiyousei no tienen y sale su
  cara de pixel de ToD a x4; quien no tenga nada, su sprite de combate.
- **Tono de piel** (`tools/danmaku_skin.py`, que usa `danmaku_portraits.py`): los cuatro de Touhou 13.5 eran más amarillos que los de 12.3 y van **a medio camino** (`AMOUNT` 0,5; decisión del usuario, 23/12/2026),
  en todas las caras, los trajes de color y el arte de carta.
- **Retrato de carta** (`DmPortrait`, 24/12/2026; antes, un recorte: `DmCutIn`): al declarar una carta, la jefa entera al 95 % del alto del campo entra de arriba a la derecha y en negro, a 0,5 s está en el centro y a color, casi quieta hasta los 2 s, y se va
  por la izquierda. Detrás, un anillo de runas (`hud/rune_ring.png`) y los rótulos «Spell Card Attack!!» hacia abajo a la izquierda. El ataque y su reloj esperan a que acabe. Las medidas son las de los guiones de Touhou 11.
- **La bomba de la jugable**, lo mismo en espejo y algo transparente, con su nombre abajo a la izquierda (`Spirit Sign "Fantasy Seal"`, `Love Sign "Master Spark"`). Allí no lo lleva: es como en Touhou 7 y 8 (él aprobó la maqueta 02).
- **Bordes y tamaño** (`melt` y `fit` en `tools/danmaku_portraits.py`): el arte de carta ya no va pegado a una esquina, así que cada lado cortado en seco se funde (16 % de su tamaño; abajo, 32 %) y todos
  se escalan para cubrir el **20 % del campo** (`SPELL_COVER`), sin pasar del 72 % de ancho. Los PNG salen a su tamaño de pantalla: en el campo van a 0,5.
- **Con cada traje**: los de color tienen sus retratos, su ilustración y su arte (`portraits/<quien>_<traje>/`, `cutins/<quien>_<traje>.png`). Lo resuelve `DanmakuData.portrait`.

## Aspecto de Touhou 11 (23/12/2026)

Pedido del usuario: las cartas «más del estilo ZUN, con sus transiciones y sus proporciones», y el HUD «parecido al Touhou 11, usando sus fuentes de texto, colores y forma en la que muestra la info». Medido en
los guiones de animación (`.anm`) de Touhou 8, 11, 14 y 16 y en capturas de la demo de Touhou 11. Las piezas las saca `tools/ports/th11_hud.py` de su copia del juego.

- **Letras**: `touhou-biolinum.otf` (la de su parche inglés) para las frases; `touhou-digits.ttf`, `touhou-thin.ttf` y `touhou-small.ttf`, hechas con los dibujos de sus cifras grandes, sus cifras finas y su letra
  pequeña (teclas y nombre de la jefa). Las dos de cifras **solo traen cifras** y `, . / : + - s`: una palabra en ellas sale vacía. Todas suavizadas, a cualquier tamaño. Sburbits y Press Start 2P ya no se usan en el danmaku.
- **Panel** (`buildHUD`): el castillo y su nombre donde el suyo pone la dificultad, con el borde del color de la jefa; rótulos blancos arrimados a la derecha (`LABEL_X`) y cifras y estrellas al lado (`VALUE_X`): HiScore, Score,
  Player, Bomb, Power, Point y Graze. «Bomb» y «Point» no existen allí: están compuestos con las letras de los otros. Vidas, estrellas blancas; bombas, la misma en verde. El poder, con los decimales pequeños. Las
  puntuaciones siguen con comas y sin ceros delante (decisión del 21/12).
- **Declarar una carta** (`declareSpell`, `updateSpellHud`; todo por tiempo, así que un menú lo para):

  | Segundo | Qué pasa |
  |---|---|
  | 0 a 0,5 | El **retrato** entra en negro por arriba a la derecha y coge su color. El **nombre** aparece abajo a la derecha encogiendo de ×4 a ×1 sobre su raya roja con mariposas (la raya, en 1 s). Salen las **franjas** «Spell Card Attack!!» (hasta 2,4 s) y el fondo de la carta (1 s, **sin destello blanco**) |
  | 0,5 a 2 | El retrato cruza despacio el centro |
  | 1 a 2 | El nombre y su raya suben a la esquina de arriba, bajo el reloj |
  | 1,5 a 2 | Debajo aparece «Bonus … History n/m» |
  | 2 a 2,5 | El retrato sale por abajo a la izquierda volviendo al negro |

  Con la jugable por encima de `SPELL_NEAR` el nombre se queda a media luz; al acabar la carta se va por la derecha en 0,5 s. El fallo cambia la cifra por «Failed».
- **Bomba** (`DmCutIn`, la de Touhou 8; desde el 10 ya no sale nadie): la jugable a la izquierda, al 50 % de opacidad, subiendo del 86 % al 38 % del alto en 2,5 s.
- **Mensajes** (`showMessage`): «Get Spell Card Bonus!!» (centellea al salir solo con Flashing Lights) con la cifra y «Clear Time», «Bonus Failed...» con el motivo y, de paso, «Full PowerUp!», «Extend!!» y «Hiscore!»
  (una vez, si ya había récord). Se abren y se cierran en vertical.
- **«ENEMY»** al pie del campo, debajo de la jefa. El aviso «SPELL CARD» y la placa oscura de detrás de la carta **se quitaron**: las franjas dicen lo mismo, y la letra lleva su borde negro.
- **STAGE CLEAR**: los rótulos «STAGE CLEAR» y «CLEAR BONUS» son los suyos.

## Pantallas de Touhou 11 (23/12/2026)

Elegidas por el usuario en las maquetas (01A tarjetas, 02A dos pasos, 03A alas, y además nombre en kanji, franjas, rótulo de fase y «Clear'd!»). Los rótulos con letra especial son imágenes que hace
`tools/ports/th11_menus.py` con piezas de su menú (`art/th11_menus/`): las fuentes de Windows no van al repositorio. Los kanji y los apodos de las jefas están en las tablas `KANJI` y `BOSSES` del script.

- **Stage Select** (`ExtrasState`): la tela del menú de TH11 con el tono del castillo elegido (`DmCloth.tint`: el tono gira despacio de uno a otro). Una tarjeta por nivel: la elegida en color, más grande y con borde amarillo;
  las demás, en gris. Una **estrella por carta de hechizo**, llena si se ha capturado; el cartel **«Clear'd!»** si se ha ganado. A la derecha, la jefa, su apodo, HiScore, Best Time, Spell Cards, Tries y su música. Un castillo sin
  visitar sale como «? ? ? ? ?» y su jefa, en negro. Caben cinco (`VISIBLE`); con más, la lista se desplaza de una en una, con el contador «n / 14» y triángulos.
- **El disparo se elige en Outfit Select**, con izquierda y derecha (`< Persuasion Needles >`), y la ventana de prueba lo enseña. Se guarda por jugable (`danmakuPlayer.<quien>Shot`, `DanmakuData.shotOf`/`pickShot`).
- **Player Select y Outfit Select** (`DanmakuSelectState`): primero la jugable (izquierda y derecha), con su ficha, velocidad, disparo y bomba; luego su traje (arriba y abajo), con el retrato en ese color y una ventana donde dispara
  de verdad. Un traje sin comprar sale gris, con candado y «Sold by <dueño> in World N» (sale de `shop` en `gaster_shop/items.json`). BACK vuelve un paso; desde el primero, a EXTRAS o al menú previo del mapa.
  Orden de los trajes: el de siempre y los tres de color. **Kourindou y PC-98, fuera desde el 29/12/2026** (él: «eliminarlos por completo»); sus dibujos, en `art/danmaku_trajes_fuera/`. Quien llevara uno pasa al de siempre (`DanmakuData.lastOutfit`).
- **Panel**: `frames/castleN.png` mide ahora 1280×720 (se dibuja a la mitad en una cámara a ×2): las alas del marco de TH11 del color del castillo, su nombre en kanji y su nombre en las franjas del pie. Los textos no se han movido.
- **Rótulo de fase** (`buildTitle`, `showTitle`): el lema en grande, una raya, «Castle N» y su sitio, y al pie del campo «BGM.» con la música y su juego. Entra desde la derecha y se va a los 3,2 s. Sustituye al rótulo del centro
  (la frase `intro` del JSON ya no sale).
- **Reintentar desde la jefa**: con el **Spell Bookmark** (key item de la tienda de W3, 1200 EXP; `Items.BOOKMARK`) y habiendo llegado a ella, el game over enciende «Keep at it & Rechallenge» («Retry from the Boss») y empieza en esa
  opción. Vuelve a la jefa sin oleadas, **desde su diálogo** (él, 29/12/2026; antes, directo a la pelea), con el poder con el que se llegó, las vidas y bombas de serie y la puntuación a cero (`DanmakuState.fromBoss`). Ganar así cuenta como victoria y da la estrella del castillo,
  pero **no** apunta el mejor tiempo.

## Las dos jugables

| | Reimu | Marisa |
|---|---|---|
| Velocidad (con FOCUS), px del campo por segundo | 225 (100) | 250 (100): las de Touhou 11 (4,5 y 5 px por fotograma, 2 con FOCUS) x 320/384 |
| Punto de impacto | Radio 1 | Radio 1,5 (el suyo es mayor, como allí) |
| Disparo de frente | Amuletos, dos cada 0,05 s (los 3 fotogramas de Touhou) | La llama verde de Touhou 10 y 11, igual. Los dos a 1200 px/s |
| **Disparo 1** (orbes: uno por nivel de poder, hasta 4) | **Homing Amulets**. Los yin-yang van **detrás** de ella y giran (103°/s). Cada 5 fotogramas, un amuleto cada uno, a 500 px/s: sin FOCUS salen en abanico (20, 40 y 60 grados, por turnos) y persiguen; con FOCUS, rectos y girando más | **Illusion Lasers**. Un **rayo seguido** desde cada hakkero hasta arriba: da cada 5 fotogramas a **todo** lo que cruza. Dos a los lados y dos delante; con FOCUS, juntos |
| **Disparo 2** (él, 26/12/2026) | **Persuasion Needles**. Los yin-yang, a los lados y delante; dos agujas cada uno cada 0,05 s, a 1400 px/s. Más daño que los amuletos, pero hay que ponerse debajo | **Magic Missiles**. Un misil por hakkero cada 8 fotogramas, la segunda pareja 4 después y 4 grados abiertos (rectos con FOCUS): salen despacio, aceleran, y al estallar dan 0,35 a lo que haya a 34 px |
| Bomba del disparo 2 | **Evil-Sealing Circle** (la de Touhou 6): de donde se usa salen **cuatro muros de luz** hacia los bordes, tres veces en 3,4 s; por donde han pasado no queda una bala, 55 de daño por segundo. En medio, su sello girando | **Stardust Reverie** (la de Touhou 6): tres rondas de **ocho estrellas enormes** que se abren girando, cada ronda al revés; 80 por segundo la que toca. No la frena y sigue disparando |
| Bomba del disparo 1 | **Fantasy Seal**: **ocho orbes de colores** (el dibujo, de Touhou 8) que salen de ella en espiral y se lanzan de uno en uno, acelerando, a por lo más cercano; 30 de daño, y al estallar se llevan las balas a 75 px | **Master Spark**: 4 s de rayo, 50 de daño por segundo a todo lo que tenga delante; la frena al 30 %. El rayo arcoíris de Touhou 6 con la textura del de Touhou 8, tres en abanico, con ondas y la pantalla temblando |
| Trajes | Rojo (gratis); negro (Gaster, W3), azul (Tetoling, W6) y verde (Spongephanes, W8) | Negro (gratis); morado (Infemme, W5), azul oscuro y verde (Tetoling, W6) |
| Una vida más | Azul | Verde |
| Disparos un 20 % más fuertes | Negro | Azul oscuro |
| Más tiempo para la bomba al morir | Verde | Morado |

**Como en Touhou (27/12/2026, pedido suyo: «ajustar los tipos de disparos y spell cards de ellas de forma fiel»)**. Qué se tomó de sus juegos (sus copias, solo lectura): cada cuánto y a qué velocidad dispara cada tipo, y dónde van los orbes
con y sin FOCUS (Touhou 10 y 11; el abanico de los amuletos y los misiles, de Touhou 7). `STYLES` lleva esos huecos en píxeles de Touhou (`DmPlayer.TH` = 320/384). El total de cada bomba no ha cambiado. Al acertar, el disparo se deshace en tres fotogramas (`broken`), y los rectos cuentan todo lo que recorren en un fotograma: van tan rápido que se podían saltar un hada. Los dibujos nuevos salen de sus hojas con
`python -B tools/danmaku_touhou.py hoja` (llama y restos, orbe, estrella grande, destello y `effects/sealwall`); orbes, estrellas y muros van en gris y el juego les da el color.

**Movimiento y daño (27/12/2026, pedido suyo: «que el movimiento se sienta igual, también el daño y propiedades y visual de sus disparos»)**, con los números de sus Touhou 10 y 11:

- **Daño** (`DmPlayer.STYLES`: `main` y `orbs`, en puntos de Touhou; 24 suyos son 1 nuestro, `TD`). Con más poder, las balas de frente pegan algo menos y los orbes suman más; cada orbe tiene el suyo. Total de Touhou por segundo, de 0 a 4 de poder:
  amuletos 600 a 792, agujas 600 a 1040, láseres 600 a 896 y misiles 640 a 1020. Sin poder, lo mismo que antes; con todo, algo distinto según el disparo.
- **Inclinarse**: 4 dibujos de un fotograma al empezar a ir de lado, 4 inclinada a 12 por segundo y los primeros al revés al soltar (`turn_`, `turnr_`, `lean_` y `leanr_` en la hoja; los de la derecha son dibujos propios, no el espejo). Solo por
  las teclas: el viento y el sol de Utsuho no la inclinan (`steer`). La velocidad ya era la suya: instantánea, sin inercia.
- **Hasta dónde llega**: 8 píxeles de Touhou a los lados, 32 arriba y 16 abajo (`EDGE_*`).

**Giro de los yin-yang** (22/12/2026, vuelve a petición del usuario; sustituye al «quietos» del mismo día): `DmPlayer.spin` suma `SPIN_SPEED` (103) × `dt` en
`place` y se lo pone a `angle` de los cuatro a la vez; también en la vista previa de elegir jugable. Se perdió sin querer el 23/12, al meter los dibujos de Touhou 11, y volvió el 26/12/2026. Para que no tiemblen: el origen es el centro del dibujo y la
posición (el centro del orbe) se redondea a pixel entero junto con la de la jugable, así el centro no se mueve y solo gira el dibujo. Los orbes de Marisa no giran (pasan sus cuatro fotogramas).
Al girar sin suavizar, el borde de 12 px cambia de píxel entre fotogramas (es lo que ToD tiene con su canvas, solo que allí lo suaviza).

Las dos bombas borran todas las balas al salir y la hacen invulnerable mientras duran. Los trajes llevan desde el 30/12/2026 una habilidad cada uno (él; tabla de arriba, `DanmakuData.PERKS`); los de siempre no tienen ninguna. Sale al elegir el traje («Perk») y en la tienda antes de comprarlo. En la primera batalla de Raymond, la de aguantar, no hay vidas ni bombas: ahí solo sirve la de disparos, cuando ya se puede atacar. En la segunda cuentan las tres. Los recolores son un cambio de paleta
sobre el dibujo nuevo (`PLAYERS` en `tools/danmaku_gpt.py`; lo ya comprado sigue valiendo) y los venden las tiendas
(`docs/specs/shops.md`) y, sin comprar, se ven en gris y no se puede empezar con ellos.

## Comportamiento

- **De EXTRAS a elegir jugable, y de vuelta, sin fundido** (petición del usuario): la lista se va por la izquierda y la jefa por la derecha, sobre la misma tela, y entra la otra pantalla
  (`ExtrasState.slide`, `DanmakuSelectState.slide`). Las dos suenan con los sonidos del menú principal (Touhou 11, `ExtrasState.SFX_*`).
- Pantalla interna de 640x360 a x2. Campo de 320x352 en (8, 4); a la derecha, el panel. Cámaras: `camBack`, `camField` y `camHUD`.
- **Los patrones van a pasos fijos de 1/60 s** (`DmEngine.STEP`), como en ToD, y las balas de un paso salen ya adelantadas lo que tocaba: el
  dibujo es igual a 30, 60 o 144 fps. Los enemigos solo disparan dentro del campo y por encima de su 80 %.
- **2 vidas** (3 hasta el 30/12/2026) y 3 bombas (máximo 5), que en el panel son **estrellas** blancas y verdes, como en los Touhou. Con 0 vidas se sigue jugando: el siguiente golpe es el game over. Perder **repite el nivel entero**, salvo con el Spell Bookmark («Pantallas de Touhou 11»).
- **Objetos**: poder y puntos (pequeños y grandes), bomba (**una en el camino y una con la jefa**, 29/12/2026: ver «Bombas») y vida (**una por castillo**, dos en el 9 y el 13: `drops` de la fase; 30/12/2026). Poder
  pequeño +0,05 y grande +0,25. Por encima de `COLLECT_LINE` van solos hacia ella. Morir cuesta 0,5 de poder, que se puede recuperar («Morir y volver a salir»).
- **Choque**: círculo de radio 1 (`HITBOX_RADIUS`) contra el de la bala, desde una esquina de píxel en su centro; con FOCUS se ven el punto y las
  aspas. Con los dibujos de Touhou son su engranaje y su punto rojo; con los de antes, **la hitbox de ToD tal cual la dibuja su canvas** (22/12/2026; `Player.ts`, `render` y `renderHitbox`: cuatro púas cian de 12 por 1,2 con `shadowBlur` 4 y un
  círculo de radio 1 relleno `rgb(0,129,180)`, con trazo blanco de 3 y `shadowBlur` 6 cian). Se rasteriza ejecutando **ese mismo código** en el navegador
  (`tools/danmaku_hitbox_canvas.html`, que guarda `art/tales_of_danmaku/hitbox_canvas/*.png`) con `ctx.scale(1,25)` y `shadowBlur` ×1,25, así sale ya a
  nuestro tamaño (campo 320×352 frente a 256×280) y entra en el atlas **sin escalar**: `focus_ring` 48×48 y `hitbox` 32×32, centro en una esquina de píxel
  (`DmPlayer.place` los pone por la mitad de su tamaño). Ya no hay imitación en PIL. La zona de choque (`HITBOX_RADIUS`) no cambia. Tocar a un enemigo también es un golpe.
- **Bombas** (29/12/2026; él: «una cantidad decente, moderada, tirando para poca»): 3 al empezar, **una en el camino** (la oleada con `gift`, a mitad) y **una con la jefa** (la fase de antes de su última carta; Kaguya, una
  antes, porque en su Last Spell no se pueden usar). Las hadas verdes y los espíritus rojos daban una cada uno (hasta 14 en el castillo 6) y ahora dan poder o puntos. Al perder una vida vuelven a 3, como en Touhou 6 a 8.
- **Deathbomb**: 0,15 s tras el golpe para salvarse con una bomba. Con el traje que lo alarga, y dos bombas o más, 0,6 s y gasta dos (`BORDER_TIME`, `BORDER_BOMBS`), como en Touhou 8: el tiempo se frena y un aro se va cerrando.
- **Mariposas de hielo** (`icebutterfly`): suben, se paran arriba 3,5 s disparando y se van acelerando. Llevan un **aura fría** de radio 64 que
  frena a la jugable al 32 % mientras está dentro (y 0,12 s después); los **copos gigantes** (`giantsnowflake`), igual con radio 48. El aura se
  dibuja en el propio sprite (`build_danmaku.py`, `AURAS`).
- **Balas de ToD que hay** (`DmBullet`): orbe, girasol, bola, arroz, **estrella** (gira), **cubito de hielo** (el que rebota cae con gravedad y
  rebota en los bordes), **copo gigante** (crece) y **sombra** (no hace daño: crece de 4 a 96 px en 3 s y tapa la vista; va por encima de las
  balas, en su propio grupo). Una bala puede **convertirse** en otras (`morph`: círculo, fija, hélice, apuntada, al azar, ráfaga en círculo), girar
  alrededor del jefe (`orbit`), caer (`gravity`) o llover desde arriba (`rain`). Patrones nuevos: `rose`, `volley`, `volley-spread`, `volley-circle`,
  `circle-fan`, `orbit`, `gravity` y `rain`, además de los de antes.
- **Balas nuevas del 21/12/2026**: plumas (giran con su rumbo), notas (zigzag), flores moradas (se paran, barren y avanzan a saltos), farol (cae
  y suelta anillos), roca, bala de cañón (estalla en láseres ovalados y una onda como la de la mandrágora), *chi* de seis colores, estela (va dejando
  puntos de su color que se apagan) y estrellas que sueltan orbes. **Láseres** (`DmLaser`): los de círculo (aviso 1,5 s y luego dañan 0,5 s) y los
  de *Mystia Lullaby* (apuntan 2 s, se fijan parpadeando y sueltan plumas). Patrones nuevos: `star-shed-orbit`, `sweep-shed-orbit`, `orbiting-spiral`,
  `lullaby-laser`, `laser-circle`, `cannonball`, `rice-thread-spray`, `qi-wall` y `edge-swarm`.
- **Enemigos nuevos**: espíritus (blanco, rojo, azul y morado; bajan despacio, esperan 2,5 s y se van), miniespíritus, hadas cañón (caen y disparan
  balas de cañón), nenúfares y hadas que giran (suben a su sitio, esperan 1,5 s y se van en diagonal). Rutas `pass-left`, `pass-right`, `stop-descend`,
  `nenuphar`, `spin` y `cannon`.
- **Sin vidas extra al reintentar** (decisión del usuario, 22/12/2026): se empieza siempre con las de serie (`START_LIVES`, 2). La «red de seguridad» del 21/12 (una vida más por cada game over, `losses`) **se quitó**.
- **Mandrágoras**: salen del suelo y gritan; la onda crece hasta 162,5 px en 0,7 s y golpea al pasar. **Polillas**: suben desde abajo, con un aviso
  parpadeando 1,5 s antes. **Burbujas**: se parten a disparos (grande, medianas, pequeñas).
- **Jefe**: entra, hablan (el texto va letra a letra; disparar o ENTER lo completa y pasa) y empieza. Es invulnerable el primer segundo de cada ataque. Cada
  `every` s se mueve y sus patrones empiezan otra vez. Si se acaba el tiempo, pasa al siguiente ataque, solo suelta poder y, si era una carta, sale «Bonus Failed».
  **Al ganarle dice lo suyo** (30/12/2026; él: «diálogos al final del danmaku antes de continuar, como en Touhou»): 1,6 s después de caer, una charla corta con la jugable que sea (`win` del JSON, de 3 a 5 frases, de ejemplo) y luego el STAGE CLEAR (`startWinTalk`, `afterWinTalk`).
  Sale también en EXTRAS y al reintentar; se pasa y se salta como la de antes de pelear.
- **Barra de la jefa y reloj** (22/12/2026, punto 28; lo que hace la de Touhou 11, con los dibujos del juego; `buildBossBar`, `updateBossBar`, `setClock`):
  arriba del campo, una barra de 500 px (`BAR_X`, `BAR_W`) hecha con las fases de una misma `bar`: la **última va a la izquierda** y la primera a la derecha,
  y se gasta de derecha a izquierda; **blanco = ataque normal, rojo = carta**, cada tramo del largo de su `hp`. Debajo, el nombre de la jefa y **una estrella
  por cada barra que queda**, la actual incluida; en la última, una. A la derecha, el **reloj**: segundos grandes
  y centésimas pequeñas, **rojo en los últimos 10 s**. Entre dos ataques se ve ya la barra del siguiente, llena, con su reloj entero.
  **Tic** en cada segundo de los últimos 10 (`danmaku/timeout`) y otro más agudo en los 3 últimos (`danmaku/timeout2`), los dos de Touhou 11.
  Al acabarse el reloj salta al siguiente ataque, sin matarla.
- **Cartas**: cómo se declaran, en «Aspecto de Touhou 11». **Bono** (decisión mía, 22/12/2026, `baseBonus`):
  1.000.000 + 100.000 por número de castillo + 250.000 por cada carta anterior de la jefa; baja del 100 % al 30 % a lo largo del tiempo de la carta.
  Capturar sin morir ni bombear (`captured`) = **«Get Spell Card Bonus!!»** con el bono y «Clear Time»; si no, **«Bonus Failed...»** («You were hit or used a bomb»
  o «Time over»). El fondo de las cartas gira en dos capas, con viñeta.
- Perder el foco pausa. El contador de FPS se esconde.
- **Pantallas** (22/12/2026, puntos 28-29; de Touhou 11 solo se toma **qué hacen**, los dibujos y textos son los de ToD y del juego):
  - **Pausa dentro del campo, como la de Touhou 11 de las canciones** (22/12/2026, maqueta `12-danmaku-pantallas-th11.png`; sustituye a la «PAUSED» de ToD del bloque 6):
    oscurece solo el campo (78 %, parado, para que se vea que el juego está en pausa; el panel de la derecha se queda) y lleva el óvalo de hojas, «Pause Menu / Suspension» y cuatro opciones (la de cambiar de heroína, desde el 22/12), cada una con su frase y su nombre
    pequeño amarillo: *Cancel this Moratorium* / Return to Game, *Redo from the Beginning* / Give up and Retry, *Choose Another Heroine* / Change Character y *Leave this Performance* / **Back to Extras** (o
    **Back to the Map** si se viene del mapa). **Más pequeña que la de las canciones, como en TH11** (corrección del usuario, 22/12/2026): el menú va a 0,72 (el óvalo de 55×445, las frases a 35 px y los nombres a
    17) y deja holgura alrededor; las letras están dibujadas ya a ese tamaño (`dp_*` en `pause/th11_danmaku`, `tools/build_pause_th11.py`), no reducidas, y el atlas de las
    canciones no cambia. **Usabilidad**: la opción elegida va en blanco con una banda clara y una barra amarilla a la izquierda (`addCursor`); las demás, en gris
    (`MENU_DIM`); las apagadas, bastante más oscuras (`MENU_OFF`); entra deslizándose desde la izquierda. Los sitios están en `DanmakuState.buildPause`.
  - **Game over como el de TH11** (maqueta 12): el campo en púrpura oscuro, óvalo **rojo**, «Game Over / Severely Wounded», el nombre del nivel (`place`, y su `castle` debajo)
    al fondo (sin el «Castle N» de la maqueta), y las cinco opciones, **a 0,65 de la escala de las canciones** (frases a 32 px, nombres a 16), en este orden: *Keep at it & Rechallenge* / Continue (**apagada**: perder repite el nivel entero) · *Return to Title Screen* /
    Back to Extras o Back to the Map · *Store a Replay* / Save Replay (**apagada**: no hay repeticiones) · *Redo from the Beginning* / Give up and Retry (la elegida al
    abrirse; es RESTART) · *Choose Another Heroine* / Change Character (nuestra). El cursor se salta las apagadas. **Conserva el resumen** de resultados (P14, decisión
    del usuario), arriba a la derecha y sin tapar nada, ahora **con la misma tabla y palabras que el STAGE CLEAR** (22/12/2026: `statRows`, la misma función que usa
    la tarjeta de la victoria: Stage Score, Spell Cards Captured n / m, Graze, Misses, Bombs Used y Playing Time; etiquetas Sburbits 16 `D2D2E1` y cifras Press Start 2P 16 `A0F0B8`, como allí).
    Misma banda de cursor y mismos tonos que la pausa. Suena `danmaku/game_over`
    (la pista de la pantalla de puntuación de Touhou 11, «Player's Score»; TH11 no tiene otra para el game over), con su bucle desde 10,65 s. Los textos nuevos están
    dibujados en `pause/th11_danmaku` (`tools/build_pause_th11.py`: `DP_*`, `DM_SUBS`, `GO_LINES`, nombres de nivel); **sin el kanji vertical «東方城» de la maqueta**.
  - **Bloqueo de entrada** (22/12/2026, decisión del usuario; `openMenu`, `updateMenu`, `buildLockBar`): al abrir la pausa y el game over se ignoran ACCEPT y el movimiento del cursor
    durante `LOCK_TIME` = 0,5 s (machacar A al morir reiniciaba el nivel sin verlo). **Solo se ve una barra de 4 px** (gris tenue con relleno dorado `F0DE28`, del ancho de la banda del
    cursor) bajo la última opción que se llena y desaparece; **el menú se ve exactamente igual que antes**: las opciones no se apagan y no hay cuadro, fondo ni tinte nuevo
    (lo pidió expresamente). En la pausa, ESC / el botón de pausa sí dejan volver a jugar durante el bloqueo.
  - **Pausa, lo añadido el 22/12/2026** (sobre la maqueta 12): una **línea de contexto** pequeña bajo el título (`pauseContext`: «Cirno · Attack 3 of 4 · 00:41»; con oleadas, «Crystal Hollow · Stage · 00:41»;
    en el diálogo, «… · Dialogue · …»; datos del HUD) y los **subtítulos no elegidos legibles** (`MENU_SUB` `B0B0B0` sobre el amarillo del dibujo, ≥ 4,5 : 1; en el game over también). Una **cuarta fila**,
    *Choose Another Heroine* / Change Character (`dp_change`; va entre RESTART y volver), que lleva a `DanmakuSelectState` como la del game over. Restart y Back siguen a una pulsación, sin confirmaciones.
  - **Cuenta atrás al reanudar** (22/12/2026; `resume`, `startCountdown`, `updateCountdown`, `endCountdown`): al elegir RESUME, 1 s con **todo parado** (balas, jefa, tweens, temporizadores, música y Master Spark con su sonido siguen en pausa
    y se reanudan **juntos** al acabar, para que no se desincronice nada): un aro que se llena alrededor de la jugable, el número (2, 1) encima y «Get ready» en medio del campo. ACCEPT la salta. Tras perder el foco (alt-tab) se abre la pausa
    como siempre y el RESUME hace la cuenta; si el foco se pierde otra vez durante la cuenta, se cancela y vuelve la pausa. Volver a pausar durante la cuenta también la cancela.
    `clearCountdown` mira si hay aro, no si `countdown` es negativo: al acabar sola ya lo es, y hasta el 23/12 el aro y el rótulo se quedaban en pantalla.
  - **STAGE CLEAR** como el de la maqueta `17-07-resultados-stage-clear.png` (22/12/2026; sustituye al de ToD del bloque 6; el usuario aprobó **solo** esta de las
    maquetas 17): «STAGE CLEAR» rojo grande y una raya, **CLEAR BONUS** con su cifra, la tabla (Stage Score = la puntuación antes del bono, Spell Cards Captured
    n / m **de esta partida**, Graze, Misses, Bombs Used, Playing Time), una línea con los **records del nivel** (`RECORD  Captured n / m  Tries t  Best 01:52`, y
    `NEW` en dorado si este tiempo es el mejor), «Total Score» con el bono ya sumado, «NEW HI SCORE!» si supera el récord y «ENTER Continue». El rótulo y el bono entran
    primero y la tarjeta, 1,4 s después; **ENTER sigue sin esperar** (si no, se va solo a los 13 s, desde el bloque 3). El bono se suma a la puntuación antes de comprobar el récord.
    Fórmula del bono (decisión mía, `clearBonusFor`, no cambia): 500.000 + 100.000 por número de castillo + 300.000 por cada vida y 150.000 por cada bomba que sobran +
    1.000 por cada roce, y +1.000.000 si no te dieron nunca y +500.000 si no usaste ninguna bomba. Luego, a la canción o a EXTRAS.
    **Nada más de las maquetas 17**: ni HUD nuevo, ni declaración de carta, ni diálogo, ni título del nivel, ni EXTRAS ni selección nuevos.
- `DanmakuData.forgetDone` olvida los castillos de un mundo; desde el 21/12/2026 solo lo llama `OverworldPlaytest` (fuera el R dos veces del mapa).

## Partida (`FlxG.save.data`)

`danmakuDone` (castillos que ya no lo piden: ganado desde el mapa), `danmakuPaid` (los que no lo piden porque se pagó) y `danmakuLosses` (veces perdidas desde el mapa, por castillo), los dos del 30/12/2026, `danmakuStarsMigrated` (ya se dio la estrella del danmaku a los ganados antes), `danmakuCleared` (niveles ganados), `danmakuSeen` (niveles a los que se ha entrado), `danmakuHiScore` (récord),
`danmakuPlayer` (última jugable y último traje de cada una), `danmakuHelp` (ayudas de la primera vez ya vistas: `entry`, `hit`; 22/12/2026, bloque 2; no se borra al empezar partida nueva, es de interfaz) y, desde el 22/12/2026, dos **records nuevos** (decisión del usuario: los dos):
`danmakuCards` (`nivel -> carta -> [capturas, intentos]`, la **«History»** de cada carta) y `danmakuStats` (`nivel -> {tries, best}`: intentos del nivel, que cuenta cada
vez que se empieza —también tras un game over o un RESTART—, y mejor tiempo de victoria en segundos). **Captured** del nivel no se guarda: sale de contar las cartas del
nivel con alguna captura (`DanmakuData.cardsCaptured`). En las pruebas directas (`-danmaku`, `noSave`) los records van a un objeto suelto que no se guarda nunca
(`DanmakuData.scratch`); con `-mute`, además, la partida entera es una copia en memoria (`TestSave`). Dónde se ven: «History n / m» pequeño bajo el «Bonus» de la carta
(en el HUD de siempre), `CAPTURED n / m   TRIES t   BEST mm:ss` en el panel de EXTRAS y la línea `RECORD` del STAGE CLEAR. `-dm-forget` también los borra (no usarlo). Los trajes comprados, en `gasterItems` (`outfit_<jugable>_<traje>`).

## Controles

Sección DANMAKU en Opciones > Controles (`dm_up/left/down/right`, `dm_shoot`, `dm_bomb`, `dm_focus`). Por defecto: flechas o WASD, Z/J disparar, X/K bomba,
SHIFT/L FOCUS; con mando, cruceta o palanca izquierda, A/RT disparar, X/Y bomba, RB/LB FOCUS. En la pantalla de elegir: izquierda y derecha, la jugable; arriba y abajo, el traje.

**Pausa** (22/12/2026, `pauseRequested`): la tecla `pause` (ENTER o ESC) y, con mando, START o **SELECT** (`FlxGamepadInputID.BACK`). **En el diálogo** la tecla o el botón que a la vez acepta pasa la línea
en vez de pausar: con teclado, ENTER pasa la línea y ESC pausa; con mando, START pasa la línea y se pausa con **SELECT o manteniendo START 0,5 s** (hay que soltarlo antes de poder repetir; el primer toque
también pasa una línea).

**Leyendas** (`DanmakuKeys`): el panel de la derecha (Move, Shoot, Bomb, Focus, Pause), la leyenda de abajo de elegir jugable y la de EXTRAS dicen **las teclas que funcionan en ese momento**,
leídas de lo que tiene puesto el jugador, y **cambian a los botones del mando si lo último usado fue un mando** (`Controls.controllerMode`), con los nombres de Psych (`InputFormatter.getGamepadName`:
LB/RB en Xbox, L1/R1 en PlayStation; los grupos «D-PAD», «L STICK», «ARROWS» y «WASD» son de aquí). En el diálogo, la fila Pause muestra solo lo que pausa ahí (`ESCAPE`, o `SELECT / HOLD START`) y una línea dorada
«Next line: ENTER / Z» (con mando, «A / START»). Los menús aceptan con ENTER y vuelven con ESC (con mando, A y B): ya no dicen Z ni «ACCEPT / BACK». Formato de la guía `ux-01`: tecla en dorado y verbo en blanco.

## Avisos y ayudas del HUD (UX bloque 2, 22/12/2026)

Lo que el usuario eligió en la auditoría (`docs/AUDITORIA_UX_DANMAKU.md`) y vio en las maquetas `decidido/d01` y `d02`. Todo va en `DanmakuState` (`buildHUD`, `buildBossBar`, `buildHelp`, `updateExtras`), con las letras de «Aspecto de Touhou 11». Los temporizadores van **a mano en `update`**, no con tweens: los menús y la cuenta atrás paran `update` (y los tweens) y así todo se congela a la vez.

- **Muescas** (`barNotches`, en `updateBossBar`): una muesca (negra con el centro blanco) en cada punto donde acaba un ataque y empieza el siguiente **de la misma barra** (hoy, el paso de un ataque normal a su
  carta). Con **Flashing Lights** (`ClientPrefs.data.flashing`), al llegar a la carta su tramo da un destello blanco de 0,35 s.
- **LAST LIFE** (`lastLifeText`, `lastLifeFrame`): con 0 vidas de reserva, el rótulo rojo «LAST LIFE» ocupa el sitio de las estrellas de Player y un marco rojo suave (raya de 3 px al 85 % y otra de 3 px al 30 % por dentro) rodea el campo.
  **Fijo, sin parpadeo**. Se quita si se recupera una vida y con el game over, la victoria o la muerte de la jefa.
- **Morir y volver a salir, como en Touhou 11** (él, 30/12/2026: «quiero que funcione exactamente igual»; `hitPlayer`, `die`, `comeBack`, `sweepBullets`, `safeTint`). Los tiempos son los de ese juego (ficha en `.claude/super/jefas_touhou.md`, local):
  1. Golpe: explosión, 32 chispas y ella clavada. 8 fotogramas para salvarse con una bomba (0,6 s con el traje de ese don).
  2. Muerte: pierde la vida y 0,5 de poder, y salen **siete objetos** en abanico hacia arriba y hacia el centro. Medio segundo sin ella, con las balas en marcha; de donde murió sale una onda que hace 6,25 de daño a los enemigos que alcanza.
  3. Vuelve a entrar **por el centro y desde debajo del campo**, subiendo 1 s hasta 40 px del borde (48 de Touhou), sin poder moverla, disparar ni tirar bombas. Mientras, un círculo que crece desde donde murió se lleva balas y láseres, y hasta medio segundo después de recuperarla no queda ninguna.
  4. **3,67 s intocable** ya con control: uno de cada tres fotogramas en azul, siempre al mismo ritmo. El parpadeo rápido del final y el aro blanco del 22/12 se quitaron: allí no están.
  - Al quedarse sin vidas de reserva, el objeto del medio da **todo el poder** (`DmItem.full`), como allí. Sin más vidas, el game over sale a los 0,5 s.
  - Lo que sigue siendo nuestro: las bombas se cuentan aparte (allí son el poder) y vuelven a tres, y se pierde 0,5 de poder y no todo.
- **Ayuda de la primera vez** (`showEntryHelp`): **la primera vez que se juega cualquier danmaku**, bajo la tarjeta de entrada, una placa negra con la raya dorada de la tarjeta y dos líneas con las teclas reales (`DanmakuKeys.one`): «Hold SHIFT: slow down, see your hitbox» (32 px) y «X: bomb · graze bullets for points» (16 px); con mando, los botones. Se ve 3,5 s (algo más que la tarjeta, que se va a los 2,2 s: son dos líneas que leer).
- **Pista del primer golpe** (`showHitHint`): la primera vez que te dan en un danmaku (al empezar el golpe, aunque luego una bomba te salve), una placa con borde dorado, centrada y a 460 px de la ventana, 4 s: «Only the small dot can be hit» y, debajo, «Hold SHIFT to show
  it at the center of your character» o, si ya se usó FOCUS en este nivel (`usedFocus`), «It sits at the center of your character». Sale **una sola vez** en toda la partida.
- **Lo visto** se guarda en `danmakuHelp` (`DanmakuData.helpSeen` / `markHelp`, claves `entry` y `hit`): ver «Partida». Abrir la pausa o el game over esconde las dos ayudas y el aro.
- **Saltar el diálogo** (`startTalk`, `skipTalk`, `endTalk`): al empezar el diálogo se crea un `HoldToSkip` (la pieza de las canciones, en `camHUD`, arriba a la derecha del campo): mantener Esquivar 1 s (**ESPACIO**; con mando, el botón de `dodge`, LB/RB por defecto, y sale en su rótulo
  «Hold LB to skip») cierra el cuadro y va **directo a la jefa**. La pieza solo cuenta durante el diálogo (con un menú, la cuenta atrás o al salir se para). Como ESPACIO también es ACCEPT, **tocarlo ya no pasa la línea** ni pausa en el diálogo (la leyenda del panel dice «Next line: ENTER / Z»);
  la leyenda del diálogo es, a la vez, esa línea y el «Hold SPACE to skip» de la esquina. Con mando, LB/RB siguen siendo FOCUS y saltar (decisión del usuario: no chocan, uno es del diálogo y otro del juego).

## Pulido de UX, bloque 3 (22/12/2026)

Lo que el usuario eligió en la auditoría y vio en las maquetas `decidido/d05`, `d06` y `d09`. Capturas en `.claude/maquetas-ux-danmaku/decidido/capturas-bloque3/`.

- **STAGE CLEAR sale solo a los 13 s** (`CLEAR_SHOW`; antes 5,5; decisión: 12-15 s). Mientras ENTER ya sirve (`CLEAR_CARD_AT` + 0,4 s) hay una **barra fina de 6 px** bajo la leyenda (`clearBarFill`, amarilla `F0DE28` sobre una pista `3C4858`) que se **llena hasta que se va sola**
  (el tiempo transcurrido, no el que queda: es lo que aprobó la maqueta) y la leyenda **«ENTER Continue» parpadea** (alfa 100 % ↔ 50 %, 1 Hz, `CLEAR_BLINK`; solo alfa, no cuenta como destello). La leyenda
  es la de la guía: la tecla real (`DanmakuKeys.accept()`; con mando, su botón) en dorado y «Continue» en blanco. ENTER sigue acelerando
  (a partir de `CLEAR_CARD_AT + 0,4`). La música se apaga en 14 s (`CLEAR_SHOW + CLEAR_LEAVE + CLEAR_BLACKOUT`) en vez de 6,5. Las filas no se renombran.
- **EXTRAS desplazable**: solo scroll, de una en una y siguiendo a lo elegido (sin salto por páginas). Desde el 23/12 lo hacen las tarjetas de «Pantallas de Touhou 11».
- **Guía de estilo en todo el danmaku** (decisión del usuario: «en todo el danmaku»; `docs/AUDITORIA_UX_DANMAKU.md` 5.2). (**Desde el 23/12/2026 el HUD lleva los colores de Touhou 11 y de esta paleta solo le quedan el rojo del reloj, el verde de las bombas y el azul de la jefa; EXTRAS y elegir jugable, desde el mismo día, tampoco la usan: queda como historia.**) Constantes `PAL_*` en `DanmakuState`: Point **`4854FF` → `7C8CFF`** (3,2 → 5,7 : 1), Power **`FF3838` → `FF5050`**, los grises de rótulos y valores
  (`B8B8B8`, `C8C8DC`, `C8C8C8`, `AAAABE`) → **`B4B4D2`** (secundario), tramo de la carta en la barra **`FF3030` → `FF4040`** (el mismo rojo que el reloj y LAST LIFE), «Bonus Failed» y el bono fallido **`9A9A9A` / `888888` → `8A8A8A`** (inactivo),
  «NEW HI SCORE!» **`FF7878` → `FF4838`** (evento, como «STAGE CLEAR»), la línea RECORD en `B4B4D2` y, con `NEW`, en dorado `FFD700` (antes `FFE066`). Sin cambio: `FFF200` Hi-Score, `D561FF` vidas, `82FF58` bombas, `9CEBFF` jefa / bono conseguido,
  `FFE066` bono, `B4DCFF` History, `8C8CAA` rótulos. **EXTRAS**: elegida en blanco, abiertas `B4B4D2` (antes `9A9AB4`), cerradas «???» `7A7A98` (antes `5A5A72`), subtítulos `8C8CAA` (`B4B4D2` sobre la banda; antes `6E6E8C` / `C8D8FF`), «Castle danmaku» y la música
  `B4B4D2`, la línea de records `B4DCFF`. **Elegir jugable**: subtítulo y títulos de ficha `C8C8DC` → `B4B4D2`, «Fight» no disponible `5A5A60` → `5A5A72`, traje no comprado `9696A0` → `8A8A8A`. **Sin tocar** por decisión: la pausa y el game over (maqueta 12), las piezas del mapa
  (menú previo, tienda), el marco dorado de 5 px del selector (el usuario pidió los retratos de elegir personaje «como estaban» y la guía dice que las pantallas ya decididas conservan su cursor) y el cursor azul de EXTRAS (d06).
- **«Hold SPACE to skip» en el campo** (`startTalk`): `HoldToSkip` recibe `dialX` y `dialY` y en el diálogo se pone **dentro del campo, en su esquina de arriba a la derecha** (desde el 23/12/2026, con el diálogo sin cuadro) (antes, abajo a la derecha de la ventana, pisaba la línea «Music:» del panel). Las canciones lo siguen
  poniendo donde siempre.
- **«Danmaku Background Dim»** (Opciones → Visuals, justo después de «Flashing Lights»; `ClientPrefs.data.danmakuDim`, 0 / 0,25 / 0,5, por defecto 0; en `VisualsSettingsSubState` como un `PERCENT` con `changeValue` 0,25): `DanmakuState.buildField` pone un velo negro (`dimVeil`) **sobre el fondo, las capas de las
  cartas y la viñeta, y por debajo de las balas, la jugable, la jefa y el HUD**. No cambia nada en la pausa ni el game over.


## Invariantes (no romper)

- De ToD se usa lo que hay en `art/tales_of_danmaku/` con su LICENSE y siempre citando a **Nyux** (`docs/CREDITS.md`). De los juegos de Touhou, solo música y
  sonidos de las copias del usuario y, desde el 23/12/2026 y por decisión suya, los retratos, el arte de carta, las texturas de los fondos, las letras y piezas del HUD y **los sprites de combate y las balas** (los patrones siguen siendo propios). De ningún otro juego se recrean niveles, personajes ni patrones.
- **Fondos: la fase de verdad de cada jefa, en 3D** (29/12/2026; él: «utilizar esos mismos fondos»). Ya no es un dibujo que baja: es el escenario de su juego, con sus piezas, su cámara, su niebla y su ritmo, y cambia con la jefa como allí
  (Kaguya: el pasillo de Eientei, la luna al entrar ella y el cielo que se pone rojo en las últimas barras). Las cartas llevan también el fondo de las suyas.
  - Los saca `python -B tools/danmaku_stages.py [castle12 ...]` de sus copias de Touhou 6, 7, 8, 10 y 11 (solo lectura): el `.std` (piezas, cámara y niebla) y el `.anm` (texturas y cómo se mueven) de cada fase → `data/danmaku/stages/castleN.json` y
    `images/danmaku/stages/castleN_<n>.png`. `STAGES` dice de qué segundo sale el camino, dónde entra la jefa (`boss`) y a dónde salta con cada barra (`acts`). Con `--ver castle12 <carpeta> 1,20,b2,a1.10,s6` lo pinta sin abrir el juego.
  - Los dibuja `objects/danmaku/DmStage` (perspectiva de verdad, niebla por píxel y las luces bajadas para que se lean las balas: `gain`, `top`).
    Las capas que **suman luz** las hace el sombreado (salen con el alfa a cero): los triángulos de Flixel 5.6 no guardan el modo de mezcla y saldrían opacas, tapando lo de detrás (pasó en el cielo de Aya).
  - La luz la calcula la herramienta capa a capa, como el juego, así que su `--ver` y el juego tienen que verse iguales: si no, el fallo está en `DmStage`. `lift` da más luz a una sola capa (el atardecer de Aya, que con la luz de su camino se quedaba casi negro), `gone` quita las piezas que sobran desde un momento (la mansión de Kaguya al salir el cielo) y `seam` deshace los cortes rectos de los cerezos de Yuyuko (entre trozos y en los dos finales del bosque).
  - **Ningún escenario cambia de golpe** (30/12/2026; él: «no pueden popear y ya»). Al entrar la jefa y con cada barra, el escenario viejo y el nuevo corren a la vez y se funden en 1,4 s (`DmStage.BLEND`; antes, un bajón de luz de 0,45 s), y el nuevo se coge **ya colocado**: `enter` en `STAGES`
    suma los segundos de su entrada (los cerezos de Yuyuko, que brotaban en medio segundo, un corte a negro en Aya, un fogonazo en Utsuho y las puertas y el rato a oscuras de Kaguya). Tapado del todo por el fondo de una carta, salta sin fundir. Repasados los catorce.
  - Las dos de Raymond, sin fase propia, siguen con el dibujo que baja (`fields/` y `spells/`). `fields/castleN.png` solo sale ya en la ventana de «Outfit Select»; los de las cartas de los castillos están en `art/danmaku_cartas_fuera/`.
- Las pruebas directas (`-danmaku`) no escriben en la partida (`DanmakuState.noSave`). **No usar `-dm-forget`**.
- **Ningún sonido de menos de 0,15 s**: uno de 20 ms se queda en cero muestras al comprimirlo, no acaba nunca y gasta uno de los 32 canales. Con el de las letras del
  diálogo, al empezar la pelea ya no sonaba nada más (`build_sounds` los alarga con silencio).
- En los retratos, el pañuelo del cuello de Reimu es **amarillo con todos los trajes** (decisión del usuario, 23/12/2026).

## Cómo se prueba

- `-danmaku castle1` (también release) y `-extras`; `tests/test-danmaku.bat`, `tests/test-extras.bat`. Con `-dm-select` empieza en la pantalla de elegir y
  con `-dm-player marisa:purple` se elige sin pasar por ella.
- **UX bloque 1** (22/12/2026), solo debug: `-dm-lock <s>` y `-dm-count <s>` alargan el bloqueo de 0,5 s y la cuenta atrás de 1 s para capturarlos (con la duración normal no da tiempo); `-dm-pad` pone las leyendas
  como si lo último usado fuera un mando (sin mando real, los nombres salen como los de un mando desconocido: «ACTION DOWN»…). Con `-dm-menu pause|over <s>` y `-press "ui_down@7,accept@9"` se ve cada menú.
- **UX bloque 2** (22/12/2026), solo debug: `-dm-lives <n>` empieza con `n` vidas de reserva (con `0`, LAST LIFE ya desde el principio), `-dm-die <s>` pierde una vida a ese segundo del nivel (con `-dm-lives 1`: LAST LIFE y todo el poder en un objeto; con `-dm-god`, que no te maten antes),
  `-dm-help-seen` da por vistas las ayudas de la primera vez (para comprobar que no salen), `-dm-skip <s>` salta el diálogo a esos segundos de empezar (la ruta de `skipTalk`), `-dm-pad` pone también el rótulo de «Hold ... to skip» como el de un mando. Las ayudas de la primera vez salen siempre en una prueba directa (los records de `noSave` son un objeto suelto y empiezan vacíos).
  El diálogo de la jefa se ve con `-dm-talk <n>`, desde la línea `n`.
- **UX bloque 3** (22/12/2026), solo debug: `-extras-at <n>` (23/12; antes `-extras-14`) empieza EXTRAS en ese castillo (los no vistos salen como «? ? ?», con `-extras-all` abiertos); `-dm-dim <0|0.25|0.5>` pone el «Danmaku Background Dim» solo en esa ejecución (sin tocar las opciones). EXTRAS con `-extras -extras-all -extras-records -mute -press "ui_down@5.5,..."`.
- Solo debug: `-dm-god` (los golpes no matan), `-dm-focus` (FOCUS siempre puesto), `-dm-bot` (juega solo y escribe en la consola el poder, los golpes y la victoria), `-dm-attack <n>`, `-dm-from <s>`
  (empieza en ese segundo), `-dm-power <p>`, `-dm-bomb <s>` (tira una bomba en ese segundo), `-dm-map <mundo> <nodo>`, `-extras-all`, `-dm-menu <pause|over|clear> <s>`, `-extras-records` (con `-mute`: records inventados en la copia en memoria para capturar EXTRAS).
- **Jefas de GPT de los castillos 6 a 14** (23/12/2026), con el bot, `-dm-god` y capturas de la ventana: cada nivel entero (`-danmaku castleN -dm-bot -dm-god`), del rótulo a STAGE CLEAR,
  con Reimu o con Marisa, de 2,5 a 6 minutos y 400-540 MB; cada ataque, con `-dm-attack n`; y el diálogo con las dos, con `-dm-talk`. El bot no ve las órbitas, los láseres, las piezas
  alargadas ni el viento, así que sus golpes solo valen para comparar: con ellos se aflojaron las cartas de Yuyuko (de 42 golpes a 3), la última de Remilia (de 35 a 4) y las dos últimas de Utsuho (de 51 a 14). No abrir dos juegos de
  depuración a la vez: el segundo se cierra solo (chocan en el puerto del depurador).
- `castle4` a `castle14`: `-danmaku castleN` (se pueden jugar sin haber llegado). Comprobado el 21/12/2026, con las jefas de antes, con el bot y capturas: las oleadas
  de los once con Marisa (y su diálogo), y cada jefa entera con `-dm-attack 0 -dm-god` (Reimu; el 7 y la última fase del 14, con Marisa): el bot
  gana todas. La jefa dura de 1,5 min (castillo 4) a 5 (castillo 14). El bot no esquiva láseres (recibe muchos golpes en *Frozen Eternity*) y a
  muchas fases se les acaba el tiempo antes de bajarles la vida: la proporción vida/tiempo es la de los castillos 1-3.
- Bloque 6 (22/12/2026), comprobado con capturas de la ventana: las cartas nuevas de los castillos 3, 6 y 13 (el bot las pasa con 0 o 1 golpe), la barra con
  el reloj, el cambio de música (en el registro: `MusicLoops: danmaku/castleN_stage` y luego `_boss`; con `-mute` no se oye), pausa, bono, bono fallido, victoria con CLEAR BONUS
  y game over. `-dm-menu clear 5` con `-dm-attack 1` enseña «Get Spell Card Bonus!!» y luego STAGE CLEAR; `-dm-bomb 9`, «Bonus Failed».
- `castle1` dura unos 2 minutos; el bot lo termina con las dos sin recibir golpes. `castle2` y `castle3`, unos 2,5: el bot los termina, con algún
  golpe (comprobado el 21/12/2026 con capturas: jefa intermedia, diálogo de Marisa, mariposas con su aura, hélice de hielo e *Icicle Homing Missile*).

## Las dos batallas de Raymond (24/12/2026)

En la historia no apuntan intentos, récords ni cartas, y no dan estrella ni logros: solo que se han ganado. **Una vez ganadas se repiten desde DANMAKUS** (él, 25/12/2026), al final de la
lista (`DanmakuData.menuList`); antes no se enseñan, ni como «? ? ?». Repetidas (`DanmakuState.replay`) son como un castillo: eligen jugable, llevan récords, cartas y tiempo, acaban con STAGE
CLEAR y vuelven al menú; no hace falta star power. En las partidas de antes salen si ya se tiene la misión de Broken Reality (la primera) o You Are (la segunda). Sus tarjetas, de
`tools/ports/th11_menus.py cards data` (`EXTRA`). Las abre su
historia con `DanmakuState.startStory(level, doomed, onEnd)`; `onEnd(ganada)` se llama al acabar y quien llama decide a qué pantalla se va. Se juega con **la que
más se usa** en los danmakus (`DanmakuData.mostUsed`), sin pantalla de elegir, y se puede cambiar en la pausa (CHANGE CHARACTER). Son de la historia los niveles que
empiezan por `raymond`. Reimu y Marisa no entienden nada y Raymond no les contesta: le habla al jugador.

| | `raymond1`, «Survive Raymond» | `raymond2`, «Last Resort» |
|---|---|---|
| Vidas | **Una**, sin estrellas en el panel | Las de siempre |
| Disparo y bombas | Sin disparo al empezar (aviso «Your shots don't come out.»); vuelve a mitad. Bombas, nunca | Sí |
| Música | Un zumbido grave (`raymond_ambient`) y, cuando vuelve el disparo, Necrofantasia (`raymond1_boss`) | The Iron Fist, de Hero of Ice Fairy (`raymond2_boss`) |
| Ataques | Balas imposibles de esquivar desde el principio, para todos; después, sus cartas, y ya tiene vida | 6 fases, 4 cartas, sin oleadas, poder 4 |
| Extras | `survival`, `doom`, `doomLines`, `rearmed` | `glitch`: `DmGlitch` (tiras, ceros y unos y ventanas de error bajo las balas) |
| Game over | RESTART o salir (`onEnd(false)`) | Igual; reintentos infinitos |

- **El campo de fuerza** (`raiseShield`, `updateShield`; `hud/shield.png` y `shield_ring.png`): con star power suficiente, en el mismo instante en que empieza lo imposible sale un campo
  amarillo alrededor de la jugable, que deshace lo que lo toca. Dura esa carta. Al acabarse vuelven la música y el disparo («Your shots are back.») y ya se le puede hacer daño.
- **Reintento** (RESTART): sin el diálogo. En sus menús no existen CONTINUE ni SAVE REPLAY.
- **Ganada**: sin STAGE CLEAR; sus frases (`win`), fundido a negro y `onEnd(true)`.
- **La imposible** (`doomed`, solo `raymond1`): sin star power bastante no hay campo de fuerza, y el primer golpe la acaba. Sin menú: negro, su risa, sus frases (`doomLines`, sin
  decir qué falta; avanzan con ENTER, nunca solas) y `onEnd(false)`. Si en vez de caer se sale desde la pausa, `DanmakuState.storyQuit` es true y no cuenta como derrota: la batalla espera en su nodo.
- **Ella**: la Reimu rival de Touhou 8 recoloreada en negro, en los dos juegos de dibujos; retratos y arte de carta, de `images/raymond/`; balas propias
  (amuletos, agujas, orbes y yin-yang en negro, morado y rojo, `data/danmaku/bullets_raymond.json`). Los ataques son nuestros.
- **Se genera** con `python -B tools/danmaku_raymond.py` (patrones `PATTERNS`, retratos, fondos, marcos, ambiente), después `tools/danmaku_touhou.py` (atlas) y
  `build_patterns()` de `tools/build_danmaku.py`. Niveles a mano: `data/danmaku/raymond1.json` y `raymond2.json` (los huecos `{STARS}`... de sus frases son los de `Raymond.fill`).
- **Pruebas**: `-danmaku raymond1` (`-dm-doomed`) y `-danmaku raymond2`; sin historia detrás son como desde el menú.

## Antes (hasta el 19/12/2026)

Minijuego propio con BF y ocho jefes inventados (Tidal Conch, Dune Turntable, Echo Crystal, Magma Drum, Iron Amplifier, Speaker Sentinel, The Dark Maestro y Star
Metronome), quitados del juego por decisión del usuario junto con su música, su arte y `tools/danmaku_pixel.py`. Están en git (`1d36b3b`).

## Historial

| Fecha | Cambio |
|---|---|
| 30/12/2026 | Los avisos de la partida, la ayuda, los resultados y los de la lista, en `game_lines.json` (`danmaku_play`, `danmaku_help`, `danmaku_results`, `danmaku_select`), para cambiarlos en `dialogos.bat`. Siguen en el código los botones del menú, «Attack N of M» y «RECORD» |
| 05/12/2026 | Minijuego, 8 jefes, Extras, controles propios, choque por píxeles |
| 05/12/2026 | Interfaz y fondos de Touhou Tales of Danmaku; fuentes Sburbits y Press Start 2P |
| 05/12/2026 | Campo agrandado de 260x336 a 320x352; FPS oculto |
| 05/12/2026 | Victoria sin menú: resultados, BF sale por arriba y fundido |
| 06/12/2026 | Balas, pausa, game over, STAGE CLEAR y sonidos de menú de ToD; `-dm-menu` |
| 06/12/2026 | Con 0 vidas se sigue jugando; BF no reaparece en el game over; disparos de BF de ToD |
| 06/12/2026 | Enemigos de ToD recombinados, balas `bean`/`dart`/`star`/`laser`, gravedad, rebote y partirse; tercer ataque nuevo en cada jefe; efectos del jefe de ToD |
| 06/12/2026 | Objetos de ToD (poder y puntos, pequeños y grandes) y 4/4 de poder alcanzable; jefes, enemigos antiguos y BF redibujados con el estilo de ToD; enemigos mezclados y rutas `sine`/`swoop`; ataques reequilibrados |
| 06/12/2026 | Hitbox de ToD (radio 1, punto y aspas como las suyas) en vez del choque por píxeles; deathbomb de 0,15 s; maquetas de los sprites nuevos y de tres propuestas de BF |
| 06/12/2026 | Vuelven el BF del mapa trepando y los micrófonos de siempre, que suben con él al ganar; hitbox centrada en una esquina de píxel en medio de BF, exacta |
| 07/12/2026 | Jefes repartidos por los castillos de los mundos nuevos (W1-W4, W6-W9); el metrónomo pasa a W6 como Star Metronome, con el campo `stars` |
| 13/12/2026 | Los jefes de W6, W7 y W9 pasan a los castillos de los mundos rediseñados (Star Castle, Snow Tower, Iron Fortress) |
| 13/12/2026 | Números nuevos: cambian el orden de Extras y los "Castle N". `drum` y `amp`, equilibrados como los penúltimos, caen ahora en W4 y W5 |
| 13/12/2026 | Ningún castillo lleva ya jefe: se guardan para más adelante |
| 19/12/2026 | Motor nuevo con las piezas y los patrones de ToD: Reimu y Marisa, trajes, pantalla de elegir, diálogo, `castle1` con Daiyousei. Fuera BF y los ocho jefes |
| 19/12/2026 | Sonidos que desaparecían al llegar a Daiyousei, vidas y bombas en estrellas, pañuelo de Reimu del color del traje, paso de EXTRAS a elegir sin fundido y con los sonidos del menú |
| 21/12/2026 | `castle2` (Rumia, con su sombra de jefa intermedia) y `castle3` (Cirno), en los castillos de W2 y W3; balas que se convierten, giran, caen o llueven; mariposas y copos que frenan; sombras; caras de la jefa en el diálogo; diálogos nuevos en `castle1`; la puntuación sin ceros delante |
| 22/12/2026 | Bloque 6: música en dos pistas (nivel y jefa, fundido de 1 s), barra de la jefa y reloj a la TH11 (`bar`), tic de TH11, cartas finales nuevas en los castillos 3, 6 y 13, «Get Spell Card Bonus!!» / «Bonus Failed», pausa dentro del campo, game over con las opciones de TH11 y su música, CLEAR BONUS, orbes de Reimu quietos, hitbox ×1,25, EXTRAS y elegir jugable con el aire de TH11 |
| 22/12/2026 | Tras ver las maquetas 17, el usuario aprobó **solo la 17-07** (anuncio de STAGE CLEAR nuevo, el CLEAR BONUS de hoy se queda) y pidió dos records nuevos: «History» por carta y, por nivel, Captured / Tries / Best time; subtítulos provisionales en los JSON; retratos de elegir personaje, como estaban |
| 22/12/2026 | A petición del usuario tras verlo: los yin-yang de Reimu **vuelven a girar** (sin que tiemble el centro), la hitbox es la **exacta de ToD** (canvas rasterizado en el navegador, sin escalar) y la **pausa y el game over** pasan a ser como la maqueta 12 (óvalo de hojas, frases de Touhou 11, game over con las cinco opciones y el resumen) |
| 22/12/2026 | UX bloque 1 (mando y entradas, pausa y game over): bloqueo de 0,5 s con barra fina, START pasa línea en el diálogo (pausa con SELECT o manteniendo START), leyendas de teclado y mando (`DanmakuKeys`), pausa con contexto, subtítulos legibles, cuenta atrás de 1 s y «Change Character»; game over con la tabla del STAGE CLEAR; sin vidas extra al reintentar |
| 22/12/2026 | UX bloque 2 (HUD, ayudas y diálogo): placa negra detrás de la carta, muescas y «SPELL CARD» en la barra de la jefa, aviso LAST LIFE (rótulo y marco rojo fijo), parpadeo rápido y aro al acabar la invulnerabilidad de después de morir, línea de ayuda en la tarjeta de entrada (primera vez) y pista del primer golpe (una vez), guardadas en `danmakuHelp`; el diálogo de la jefa se salta manteniendo ESPACIO (`HoldToSkip`) |
| 21/12/2026 | `castle4` a `castle14`, sin enganchar al mapa: láseres, plumas, notas, flores, faroles, balas de cañón, estelas; espíritus, hadas cañón, nenúfares y hadas que giran; jefas que embisten o paran en sitios, varias a la vez, a oscuras y con ventisca; poder inicial; red de seguridad |
| 23/12/2026 | HUD, letra, mensajes y declaración de cartas como en Touhou 11, con sus letras y piezas; el arte de carta pasa de cubrir hasta el 59 % del campo al 20 % y hace el recorrido de ZUN. Fuera el destello blanco, la placa oscura y el aviso «SPELL CARD» |
| 23/12/2026 | Diálogo con los personajes de pie, arte de carta en cartas y bombas, fondos de texturas de Touhou, Kourindou de Marisa, Reimu negra y Marisa azul oscuro, y retratos por traje de color. Arreglado: el aro de «Get ready» se quedaba en pantalla al reanudar |
| 23/12/2026 | Dibujos de GPT: jugadoras de 48 que se inclinan, trajes Kourindou y PC-98, Suwako, Satori, Rin y Sakuya en los castillos 1, 2, 4 y 5 (con su música), Rumia y Meiling de jefas intermedias, 76 balas animadas, Master Spark nuevo; `castle4` y `castle5` en EXTRAS con sus logros |
| 23/12/2026 | Pantallas de Touhou 11: Stage Select con tarjetas, elegir jugable y traje en dos pasos, panel con alas y kanji, rótulo de fase; Spell Bookmark para reintentar desde la jefa |
| 22/12/2026 | UX bloque 3 (STAGE CLEAR, EXTRAS, guía de estilo, ajustes): el STAGE CLEAR se va solo a los 13 s con barra fina y «ENTER Continue» parpadeando (tecla real); EXTRAS se desplaza (8 filas, contador, flechas, banda arreglada, Hi con comas); paleta de la guía (`PAL_*`) en el HUD, la tarjeta de entrada, EXTRAS, elegir jugable y el STAGE CLEAR; «Hold SPACE to skip» dentro del campo; ajuste «Danmaku Background Dim» 0 / 25 / 50 % |
| 23/12/2026 | Castillos 6 a 14 con jefa de GPT (Youmu, Alice, Nitori, Aya, Sanae, Yuyuko, Kaguya, Utsuho y Remilia): ataques, diálogos y música nuevos, la jefa de antes de intermedia, piezas alargadas que chocan enteras, los catorce en EXTRAS y en la torre de su mundo con la estrella «Beat the danmaku» |
| 23/12/2026 | Reimu y Marisa vuelven a ser las de Touhou 11 (Reimu de pelo negro, Marisa rubia) con sus trajes recoloreados; las de GPT, en «Original» |
| 25/12/2026 | Los logros de castillo «sin golpes» (`_nohit`) y «sin bombas» (`_nobomb`) piden el danmaku entero: siguiendo desde la jefa (Spell Bookmark) no se dan |
| 25/12/2026 | La música de cada castillo, la de la fase de su jefa; todos los sonidos, de Touhou 11; las dos batallas de Raymond, repetibles desde DANMAKUS |
| 27/12/2026 | El tema de la jefa entra a mitad de su charla (él, 27/12/2026), con su segunda frase, como en las fases 4 y 5 de Touhou 11; saltando la charla, al empezar el combate |
| 27/12/2026 | Los otros trece castillos, rehechos igual, en Normal: oleadas, jefas intermedias, 59 ataques de jefa, 34 nombres de carta y los diálogos con Reimu y con Marisa |
| 27/12/2026 | Disparos al estilo Touhou (`shot` y `moves`): capas torcidas, espejo, ráfagas con descanso y balas que curvan, frenan, caen o vuelven a apuntar. Muestra en `castle1`: Suwako, de 2 a 4 ataques, y las hadas de su camino |
| 29/12/2026 | Escenarios en 3D sacados de la fase de cada jefa (`DmStage`), con el fondo de sus cartas; fuera las jefas intermedias y una carta nueva en los castillos 2 y 5 a 13; 3 bombas, una en el camino y otra con la jefa, y ninguna en las hadas verdes; menos balas y más lentas; fuera los trajes Kourindou y PC-98 |
| 30/12/2026 | Más fáciles los catorce (un cuarto menos de balas, un 10 % más lentas), 2 vidas y una extra por castillo; balas que aparecen con una niebla (`appear`); charla después de ganar (`win`); reintentar desde la jefa empieza por su diálogo; fuera la ventisca del 11; fondos que se funden; *Voyage 1970* en la última carta de Kaguya; efectos +2 dB; Raymond ofrece saltárselo por 800 EXP a la quinta derrota, y la estrella se puede sacar luego desde el menú previo; los logros «sin bombas» (`_nobomb`) son ahora «todas las cartas capturadas» (`_spells`) |
| 30/12/2026 | Con Raymond haciendo su oferta, el game over de debajo no oye las teclas (`openedOffer`); en la charla de después de ganar no se pausa (se perdía lo ganado); la música que se va se corta al pausar o salir (`dropOldMusic`) |
| 30/12/2026 | En el desfile de W14, cada rival se desvanece y la siguiente entra con un fogonazo, dos aros y hojas (`guestEnters`); sin «Flashing Lights», un parpadeo a oscuras |
| 30/12/2026 | Trajes con habilidad (vida, daño o tiempo para la bomba) y relojes medidos sin bombas: 52 ataques con más tiempo y 10 con menos vida |
| 30/12/2026 | Morir y volver a salir como en Touhou 11: estalla, medio segundo sin ella, entra desde debajo del campo y un círculo se lleva las balas; siete objetos y todo el poder con la última vida |
