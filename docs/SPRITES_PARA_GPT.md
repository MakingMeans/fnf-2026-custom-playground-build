# Dibujos hechos por código que siguen en el juego, para que GPT los rehaga (24/12/2026)

- **Comprobado:** cada PNG existe, su tamaño está leído del archivo y algo de `source/` o de los mapas lo carga.
- **Elegidos por él (24/12):** ver «Elegidos para GPT», al final. El resto se queda como está.
- **Rutas:** `S/` = `assets/shared/images/` y `B/` = `assets/base_game/shared/images/`. Los scripts están en `tools/`.
- **Fotogramas:** si no se indica, es 1.

## Mapa
| Dibujo | PNG | Tamaño · fotogramas | Script | Qué es |
|---|---|---|---|---|
| Caja del tutorial | `S/overworld/tutorial/box.png` | 214x213 | build_cards.py | caja malva con simbolitos, imitando a Mario's Madness |
| Prado del tutorial | `S/overworld/tutorial/meadow.png` | 196x84 | build_cards.py | prado, nubes y colinas; el BF de encima es de Mario's Madness |
| Puerta de Gaster | `S/overworld/gaster_door.png` | 16x20 | build_world1.py | puerta gris de dos hojas; solo sale en el tutorial del mapa |
| Flecha de explorar | sin PNG (`OverworldState.hx`, `buildExploreArrows`) | 15x10, girada a 4 lados | Haxe | flecha blanca con borde negro |
| Copos de W3X | sin PNG (`MapFilters.hx`, `flakeSprite`) | 1x1, 2x2 y 4x4 | Haxe | nieve del filtro del mapa |

## Objetos / tienda
| Dibujo | PNG | Tamaño · fotogramas | Script | Qué es |
|---|---|---|---|---|
| Spell Bookmark | `art/items/spell_bookmark.png`, dentro de `S/items/items.png` | 16x16 | build_items.py | marcapáginas de cartas de hechizo. Es mío (comprobado): no está entre los 35 que se le pidieron a GPT y su PNG es posterior a los suyos |
| Skip Ticket (el papel) | fotograma `skip_ticket` de `S/items/items.png` | 16x16 | build_items.py | billete; las alas son de SMW |
| Gato de Catnip | `S/items/catnip_cat.png` | 16x16 | build_w4_w5_art.py | gato naranja que gira en el HUD |
| Estrellas de nivel | `S/items/stars.png` | 52x11 · 4 de 11x11 | build_items.py | llena y vacía, para el mapa y para el menú |
| Candado | `S/items/lock.png` | 8x9 | build_items.py | candado blanco: menú previo, danmaku y bloqueo de flechas |
| Flecha de menú | `S/items/arrow.png` | 15x4 | build_items.py | punta blanca del menú previo |
| Camino secreto | `S/items/secret_path.png` | 20x18 | build_items.py | círculo crema con el nodo rojo del mapa encima |

## Cartas
| Dibujo | PNG | Tamaño · fotogramas | Script | Qué es |
|---|---|---|---|---|
| Las 8 cartas y sus 4 piezas | `S/cards/cards.png` | 456x54 · 12 de 38x54 | build_cards.py | ver debajo |

- **Cartas:** amarilla 8 (dado), verde 9 (ojo en triángulo), roja 10 (nota mala tachada), azul J (escudo con corazón), naranja Q (corazón roto), morada K (flecha con candado), café A (tecla SPACE) y negra JOKER (flecha con glitch).
- **Piezas:** reverso, «?», hueco vacío y candado con cadena.

## Menús / HUD
| Dibujo | PNG | Tamaño · fotogramas | Script | Qué es |
|---|---|---|---|---|
| Anillo del menú | `S/nightmenu/ring.png` | 620x620 | menu_art/art.html + build_menu_art.py | luna en anillo con letras alrededor |
| Kanji del título | `S/nightmenu/kanji0.png` a `kanji3.png` | 200x190 cada uno | los mismos | 金曜夜奏; la letra es KaiTi, los efectos son míos |
| Marco de los logros | `S/achievements/*.png` (unos 58) y 2 en `B/achievements/` | 150x150 (30x30 a x5) | build_achievements.py | marco, fondo tramado y chapa W‹n› míos; el dibujo central es del juego |
| Tarjetas de canción | sin PNG (`SongCard.hx`) | según el texto | Haxe | barra inclinada, círculos y panel de puntos |
| Adornos sueltos | sin PNG (`HakureiStyle.hx`, `RaymondDialogue.hx`, `DanmakuState.hx`) | pequeños | Haxe | brillo rosa, marcador y flechitas de diálogo |

## Danmaku
| Dibujo | PNG | Tamaño · fotogramas | Script | Qué es |
|---|---|---|---|---|
| Estrellas de EXTRAS | `S/danmaku/menu/star_on.png`, `star_off.png` | 32x32 cada una | ports/th11_menus.py | conseguida y vacía |
| Banda y sombras | `S/danmaku/menu/row.png`, `talk_shade.png`, `shade_player/outfit/title/info.png` | 190x48, 640x174, varias | ports/th11_menus.py | fondos difuminados; poco que rediseñar |
| Onda del grito | `S/danmaku/wave.png` y `S/danmaku/original/wave.png` | 336x336 | danmaku_touhou.py, build_danmaku.py | anillo blanco de la mandrágora |
| Efectos del atlas | `spark`, `traildot`, `shadow` en `S/danmaku/sprites.png` | 14x14, 38x38, 192x192 | los mismos | chispa, estela y bola negra con halo morado |

## Canciones
| Dibujo | PNG | Tamaño · fotogramas | Script | Qué es |
|---|---|---|---|---|
| Palmas (Execution Clap) | `S/w4/clap.png`, `clap-strum.png`, `clap-burst.png` | 120x120, 120x120, 180x180 | build_w4_w5_art.py | nota de ESPACIO, receptor y destello |
| Seguidores (Rot for Clout) | `S/w4/followers.png` | 250x60 | build_w4_w5_art.py | panel del contador |
| Notificación de móvil | `S/w4/notice.png` | 500x104 | build_w4_w5_art.py | aviso que tapa la pantalla |
| Llamas (Gospel) | `S/w4/flames.png` | 640x1200 · 8 de 640x150 | build_w4_w5_art.py | fuego del borde |
| Aviso MIRROR! (Split Dance) | `S/w5/mirror.png` | 420x150 | build_w4_w5_art.py | rótulo de aviso |
| Termómetro (Launch Sequence) | ya no existe | — | build_mechanics_art.py | medidor HEAT: desde el 25/12/2026 es la barra de Whitty (`SongMeter`) |
| Hueso (Atrocity) | `S/atrocity/bone.png` | 190x84 | build_w4_w5_art.py | hueso que te lanzan |
| Caparazón (Paranoia) | `S/paranoia/shell.png` | 194x140 | build_w4_w5_art.py | rojo y negro con glitch |
| Pétalo (Bake no Hana) | `S/w6/petal.png` | 510x230 · 3 de 170x230 | build_w6_w7_art.py | pétalo con un ojo que se abre |
| Cupcake quemado (Beathoven, Natsuki Mix) | `S/w6/cupcake.png` | 766x190 · 4 de 190x190 | build_w6_w7_art.py | nota mala |
| Sin cura / cura (Rolling Girl, Silly Billy, Barnacles, Ourple, Sorry Missclick) | `S/w7/no-heal.png`, `heal.png` | 96x96 cada uno | build_w6_w7_art.py | corazón tachado y entero |
| Puerta falsa (Larping the Rooms) | `S/w8/door.png` | 768x190 · 4 de 190x190 | build_w8_w9_art.py | nota trampa con ojos |
| Sin señal (Static) | `S/w8/nosignal.png` | 2968x191 · 16 | build_w8_w9_art.py | estática; la silueta es de la flecha M1KU |
| Puño (Powerscaling) | `S/w8/punch.png` | 210x140 | build_w8_w9_art.py | puño amarillo |
| Golpe de kárate (Rempalago) | `S/w8/chop.png` | 200x160 | build_w8_w9_art.py | mano de canto |
| Eco (Looping the Rooms) | `S/w9/echo.png` | 2968x191 · 16 | build_w8_w9_art.py | flecha descolorida con ondas; silueta M1KU |
| Bola de pinchos (Konton Boogie) | `S/w9/spike.png` | 768x190 · 4 de 190x190 | build_w8_w9_art.py | nota trampa con una X |
| Tablero (Tetoris) | `S/w9/board.png`, `board-danger.png` | 256x304 cada uno | build_w8_w9_art.py | tablero y borde rojo de peligro |
| Filas (Tetoris) | `S/w9/row.png` | 2400x24 · 10 de 240x24 | build_w8_w9_art.py | filas grises |
| Cursor del mando | `S/w9/cursor.png` | 11x17 | build_w8_w9_art.py | puntero (Fatality, Sorry Missclick) |
| Palmas (Fantasy Girl 01) | `S/w9/clap.png`, `clap-strum.png`, `clap-burst.png` | 120x120, 120x120, 180x180 | build_w8_w9_art.py | las de W4 en turquesa |
| Sueño (Power Hour) | `S/w9/sleep.png` | 640x360 | build_w8_w9_art.py | oscuridad de los bordes |
| Ojo (Power Hour) | `S/w9/eye.png` | 750x96 · 5 de 150x96 | build_w8_w9_art.py | ojo que se cierra |
| Corona (World is Mine) | `B/world-is-mine/crown.png` | 17x12 | sin script localizado; `docs/specs/songs.md` la llama «dibujo propio» | va sobre las notas que curan |
| Consola DS (No Party) | `B/no-party/ds_frame.png` | 1280x720 | ports/mario_madness.py (`port_ds_frame`) | cuerpo de la consola, a los lados toda la canción |

**Efectos sin PNG, hechos en Haxe** (luces y sombras, casi nada que rediseñar):
- Rayo de Let There Be Light (`RayAttacks.hx`).
- Niebla de Promenade y Godrays (`StrumFog.hx`).
- Viñetas (`PulseVignette.hx`, `ClosingDark.hx`, `RedTerrorStage.hx`).
- Lluvia de Weathergirl y captcha de Machine Love, hechos con rectángulos.

## Raymond
| Dibujo | PNG | Tamaño · fotogramas | Script | Qué es |
|---|---|---|---|---|
| Apuestas | `S/raymond/stake_card.png`, `stake_ram.png`, `stake_door.png` | 40x30 cada una | build_raymond.py | tarjeta, módulo de RAM y puerta con luz |
| Halo | `S/raymond/girls_glow.png` | 190x170 | build_raymond.py | brillo morado difuminado |
| Caja de ofrendas | SVG dentro de `assets/shared/data/raymond/shop.html` | viewBox 66x58 | a mano en el HTML | logo de la página de la tienda |

## Iconos
| Dibujo | Archivo | Tamaño · fotogramas | Script | Qué es |
|---|---|---|---|---|
| Icono 夜 | `S/raymond/icon_after.png`, `assets/shared/data/raymond/icon_after.ico`, `art/icons/night/icon16/32/64/OG.png` | 64x64; .ico de 7 tamaños (16-256); 16, 32, 64 y 600 | build_exe_icon.py | kanji blanco con brillo rosa; queda en la ventana y el exe tras el susto |

## Lista aparte: arte ajeno retocado o montado por mí
- `S/raymond/scare.png` (1280x720): susto; cara de Touhou 12.3 con ojos rojos, boca y glitch míos.
- `S/raymond/stake_soul.png` (40x30): corazón de Undertale ampliado.
- `S/cards/block_arrows.png` (1272x1272, 64 fotogramas) y `block_arrows_pixel.png` (144x144, 64): flecha de FNF repintada, con «!» y contorno punteado míos.
- `S/noteSkins/BLACK_NOTE_assets.png`: flechas de FNF en negro con glitch.
- `S/cards/switch.png`, `blocks.png`, `room.png`: Switch Palace de SMW recoloreado.
- `S/w6/silhouette-white.png` y `silhouette-black.png` (1086x167, 12 piezas): flechas M1KU en silueta (Bad Apple).
- `S/overworld/nodes/smw_sunk_castle.png` (176x30, 4 fotogramas): castillo de SMW roto e inclinado; agua y espuma mías (W2X).
- `S/overworld/nodes/smw_mushrooms.png` (16x16): setas azules de W3X, calcadas de una captura.
- `S/overworld/nodes/smw_bridge_*`, `smw_ladder`, `smw_holds*`, `smw_vine_w12`: calcos de capturas de SMW.
- `S/overworld/nodes/smw_sign.png`: carteles de SMW; las cifras 8 a 14 son mías.
- Calavera y hoguera de W13 (`art/overworld_source/sprites/skull.png`, `campfire.png`): calcos de una captura.
- `S/overworld/world2/falls.png`, `world9/falls.png`, `worldl/stars.png`: cascadas y estrellas animadas por código sobre estilo SMW.
- Tuberías e interruptores de colores, `smw_bowser_castle_dark` y terrenos `world*`: recolores o montajes de SMW.
- `S/overworld/gb_void.png`: Mario's Madness, con el nodo en blanco.
- `S/pause/th11*.png`, títulos y cartas del danmaku, `danmaku/hud/label_*`: piezas de Touhou 11 con letras.
- Portadas de Freeplay y `S/nightmenu/visions/`: montajes y capturas.

## Están en disco pero no se ven (no hace falta rehacerlos)
- `S/danmaku/gems/life.png` y `bomb.png` (13x13): ninguna referencia en `source/`.
- `S/overworld/key_door.png` (32x20, 2 fotogramas): solo es la puerta por defecto del editor; ningún mapa la usa.
- `safety_goggles` en `items.png`: objeto retirado.
- Cartel BOWSER de `smw_bowser_castle.png`: W13 usa la versión sin cartel.

## Ya son de GPT (fuera de la lista)
Los 35 objetos, las ruinas de W1X, los sprites y balas del combate, y las caras de Raymond.

## Avisos
- **Riesgo al sustituir:** estos scripts escriben el PNG en `assets/`. Si se vuelve a ejecutar uno, pisará lo que haga GPT. La excepción son los objetos: `build_items.py` usa lo que haya en `art/items/`.
- **Tamaño:** conviene que GPT respete tamaño y número de fotogramas, porque varias hojas llevan XML o corte fijo.

**Las que más se notan, en mi opinión:** las 8 cartas, el anillo del menú y los kanji del título, la consola DS de No Party, las llamas de Gospel, el pétalo con ojo, el cupcake, la puerta falsa y la bola de pinchos, el puño y el golpe de kárate, las palmas, el hueso y el caparazón, el tablero de Tetoris, el ojo de Power Hour, las estrellas de nivel y la caja y el prado del tutorial.

## Elegidos para GPT (24/12/2026)

| Grupo | Qué | Estilo |
|---|---|---|
| Cartas | las 8 y sus 4 piezas | Super Mario World |
| Objetos y mapa | Spell Bookmark, Skip Ticket, gato de Catnip, candado, flecha de menú, puerta de Gaster | Super Mario World |
| Raymond | las tres apuestas | Super Mario World |
| Canciones | cupcake, puerta falsa, pétalo, puño, golpe de kárate, corazones sin cura / cura, aviso MIRROR!, notificación, seguidores, ojo, consola DS | FNF y el mod de cada canción |

- Paquete: `.claude/sprites-codigo-gpt.zip` (local), con `PROMPT.md`, 16 láminas y los PNG actuales. Va al chat de GPT que hizo los objetos.
- Vuelve como `entrega-remaster.zip` (45 archivos, mismos tamaños). **Todavía no está integrado nada**, y puede que, según salga, no cambie nada.
- Al integrar, las tiras se vuelven a montar desde los fotogramas sueltos (posiciones de su XML) y `cards.png` desde las 12 cartas.
