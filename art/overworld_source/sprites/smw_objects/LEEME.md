# Sprites de Super Mario World (recortes)

Recortes de las dos hojas de SMW que dio el usuario el 20/12/2026, uno por archivo y con fondo transparente. Para usarlos en objetos,
logros o lo que haga falta. Los vuelve a sacar `python -I tools/cut_smw_objects.py`; uno nuevo se añade allí con su recuadro (x, y, ancho, alto).

| Hoja (`art/overworld_source/`) | Qué es |
|---|---|
| `smw_animated_sprite_objects.png` | "Animated Sprite Objects": monedas, estrella, P, alas, flor de fuego, nubes, lianas... |
| `smw_static_sprite_objects.png` | "Static Sprite Objects": hongos, pluma, bloques, bayas, carteles, plataformas... |
| `smw_yoshi.png` | Yoshi: sus poses, los bebés de colores y los huevos (de aquí, solo los huevos recortados) |

Las dos primeras las recortó **Barack Obama** y la de Yoshi, **Sonikku** (firma de las hojas; ver `docs/CREDITS.md`). Nintendo es dueña de Super Mario World.

## Lo que hay

| Grupo | Archivos |
|---|---|
| Hongos | `mushroom` (rojo, el de la burbuja), `super_mushroom`, `one_up_mushroom`, `bubble_mushroom_1-3`, `winged_mushroom`, `mushroom_flap` |
| Poderes | `fire_flower_1-2`, `cape_feather`, `starman_1-4` (4 colores), `reserve_starman_1-4` |
| P y bloques | `p_switch`, `p_switch_pressed`, `gray_p_switch`, `gray_p_switch_pressed`, `p_balloon`, `red_question_block`, `message_block`, `note_block`, `used_block`, `used_block_static`, `yellow_turn_block`, `yellow_smile_block`, `green_smile_block`, `brown_double_block`, `glass_block`, `winged_question_block`, `question_block_flap` |
| Monedas y llaves | `coin_1-3`, `silver_coin_1-3`, `winged_red_coin`, `red_coin_flap`, `key`, `winged_key`, `key_flap`, `keyhole` |
| Alas y nubes | `wing_1-4` (las dos grandes y las dos pequeñas), `yoshi_cloud_1-4`, `coin_cloud` |
| Yoshi | `yoshi_egg` (el huevo de verdad, de la hoja de Yoshi), `yoshi_egg_cracked`, `yoshi_egg_shell_1-2`, `yoshi_egg_tan`, `yoshi_egg_tan_2`, `thank_you_bubble`, `yoshi_icon`, `green_question_bubble`, `red_berry`, `pink_berry`, `green_berry`, `green_berry_small` |
| Otros | `skull_raft_1-2`, `beanstalk_pumpkin_1-2`, `beanstalk_piranha_1-2`, `disco_light_inactive`, `brown_ball`, `gray_ball`, `mesh_ball`, `green_pipe_short`, `green_balls`, `green_spotted_platform`, `green_mushroom_tile` (un trozo del hongo verde gigante; **no** es el huevo) |
| Carteles y textos | `exit_sign`, `arrow_sign`, `no_sign`, `no_yoshi_sign`, `text_1up`, `text_2up`, `text_3up`, `text_5up` |
| Plataformas | `log_short`, `log_long`, `checker_platform_tan` |

Usados hoy, en `tools/build_items.py` (los objetos de la maqueta 05d, 20/12/2026): `mushroom` (el 1-Up, pasado a verde), `coin_1` y
`silver_coin_1` (Gold Coin, Lucky Penny en cobre, Two-Faced Coin), `starman_1` (Star Shard, partida) y `wing_3`/`wing_4` (Skip Ticket). Los
objetos nuevos propuestos (maqueta 05e), de las dos hojas.
