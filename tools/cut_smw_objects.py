"""Recorta los sprites de las hojas de Super Mario World que dio el usuario (20/12/2026) en art/overworld_source/sprites/smw_objects/,
uno por archivo y con fondo transparente (el magenta y el verde de la hoja). Sirven para dibujar objetos, logros y lo que haga falta:
el indice, con lo que es cada uno, esta en art/overworld_source/sprites/smw_objects/LEEME.md.

Las hojas, en art/overworld_source/: smw_animated_sprite_objects.png ("Animated Sprite Objects") y smw_static_sprite_objects.png
("Static Sprite Objects"), las dos recortadas por Barack Obama (firma de las hojas), y smw_yoshi.png (Yoshi y sus huevos, de Sonikku).

uso: python -I tools/cut_smw_objects.py        (un sprite nuevo: su recuadro x, y, ancho, alto en la tabla de su hoja)"""
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, 'art', 'overworld_source')
OUT = os.path.join(SRC, 'sprites', 'smw_objects')
FONDO = {(248, 0, 248), (0, 158, 0), (96, 208, 224)}  # el magenta de los sprites, el verde de la hoja y el celeste de la de Yoshi

HOJAS = {
    'smw_animated_sprite_objects.png': {
        'beanstalk_piranha_1': (416, 64, 16, 16),
        'beanstalk_piranha_2': (440, 64, 16, 16),
        'beanstalk_pumpkin_1': (368, 64, 16, 16),
        'beanstalk_pumpkin_2': (392, 64, 16, 16),
        'bubble_mushroom_1': (8, 488, 32, 32),
        'bubble_mushroom_2': (48, 488, 32, 32),
        'bubble_mushroom_3': (88, 488, 32, 32),
        'coin_1': (216, 224, 16, 16),
        'coin_2': (240, 224, 16, 16),
        'coin_3': (264, 224, 16, 16),
        'coin_cloud': (368, 648, 16, 16),
        'disco_light_inactive': (144, 160, 16, 16),
        'fire_flower_1': (216, 304, 16, 16),
        'fire_flower_2': (240, 304, 16, 16),
        'gray_p_switch': (368, 584, 16, 16),
        'gray_p_switch_pressed': (392, 592, 16, 8),
        'key_flap': (404, 407, 22, 17),
        'mushroom': (8, 528, 16, 16),
        'mushroom_flap': (404, 375, 22, 17),
        'p_switch': (368, 544, 16, 16),
        'p_switch_pressed': (392, 552, 16, 8),
        'question_block_flap': (404, 439, 22, 17),
        'red_coin_flap': (404, 343, 22, 17),
        'reserve_starman_1': (8, 608, 16, 16),
        'reserve_starman_2': (32, 608, 16, 16),
        'reserve_starman_3': (56, 608, 16, 16),
        'reserve_starman_4': (80, 608, 16, 16),
        'silver_coin_1': (216, 184, 16, 16),
        'silver_coin_2': (240, 184, 16, 16),
        'silver_coin_3': (264, 184, 16, 16),
        'skull_raft_1': (216, 344, 16, 16),
        'skull_raft_2': (240, 344, 16, 16),
        'starman_1': (8, 568, 16, 16),
        'starman_2': (32, 568, 16, 16),
        'starman_3': (56, 568, 16, 16),
        'starman_4': (80, 568, 16, 16),
        'used_block': (432, 440, 16, 16),
        'wing_1': (368, 464, 13, 16),
        'wing_2': (387, 464, 13, 16),
        'wing_3': (404, 472, 8, 8),
        'wing_4': (418, 472, 8, 8),
        'winged_key': (368, 399, 32, 25),
        'winged_mushroom': (368, 367, 32, 25),
        'winged_question_block': (368, 431, 32, 25),
        'winged_red_coin': (368, 335, 32, 25),
        'yoshi_cloud_1': (368, 624, 16, 16),
        'yoshi_cloud_2': (392, 624, 16, 16),
        'yoshi_cloud_3': (416, 624, 16, 16),
        'yoshi_cloud_4': (440, 624, 16, 16),
    },
    'smw_yoshi.png': {
        'yoshi_egg': (0, 51, 16, 16),
        'yoshi_egg_cracked': (17, 51, 16, 16),
        'yoshi_egg_shell_1': (34, 51, 8, 8),
        'yoshi_egg_shell_2': (43, 51, 8, 8),
        'yoshi_egg_tan': (52, 51, 16, 16),
        'yoshi_egg_tan_2': (102, 51, 16, 16),
        'thank_you_bubble': (69, 51, 32, 24),
    },
    'smw_static_sprite_objects.png': {
        'arrow_sign': (32, 272, 16, 32),
        'brown_ball': (8, 32, 16, 16),
        'brown_double_block': (216, 32, 16, 16),
        'cape_feather': (184, 128, 16, 16),
        'checker_platform_tan': (112, 32, 32, 16),
        'exit_sign': (184, 176, 32, 16),
        'glass_block': (240, 32, 16, 16),
        'gray_ball': (80, 176, 16, 16),
        'green_balls': (73, 488, 40, 8),
        'green_berry': (136, 384, 16, 16),
        'green_berry_small': (288, 224, 8, 8),
        'green_pipe_short': (184, 224, 32, 16),
        'green_question_bubble': (136, 224, 16, 16),
        'green_smile_block': (264, 224, 16, 16),
        'green_spotted_platform': (8, 488, 32, 16),
        'key': (168, 32, 16, 16),
        'keyhole': (152, 32, 8, 16),
        'log_long': (72, 32, 32, 16),
        'log_short': (32, 32, 32, 16),
        'mesh_ball': (104, 64, 16, 16),
        'message_block': (288, 32, 16, 16),
        'no_sign': (8, 272, 16, 32),
        'no_yoshi_sign': (208, 416, 32, 80),
        'note_block': (224, 176, 16, 16),
        'one_up_mushroom': (160, 224, 16, 16),
        'p_balloon': (192, 32, 16, 16),
        'pink_berry': (72, 384, 16, 16),
        'red_berry': (8, 384, 16, 16),
        'red_question_block': (80, 272, 16, 16),
        'super_mushroom': (56, 272, 16, 16),
        'text_1up': (240, 272, 16, 8),
        'text_2up': (232, 128, 16, 8),
        'text_3up': (152, 64, 16, 8),
        'text_5up': (200, 384, 16, 8),
        'used_block_static': (264, 32, 16, 16),
        'yellow_smile_block': (208, 128, 16, 16),
        'yellow_turn_block': (312, 32, 16, 16),
        'green_mushroom_tile': (88, 224, 16, 16),
        'yoshi_icon': (112, 224, 16, 16),
    },
}


def main():
    os.makedirs(OUT, exist_ok=True)
    n = 0
    for hoja, sprites in HOJAS.items():
        im = Image.open(os.path.join(SRC, hoja)).convert('RGBA')
        for nombre, (x, y, w, h) in sprites.items():
            sp = im.crop((x, y, x + w, y + h))
            px = sp.load()
            for yy in range(h):
                for xx in range(w):
                    if px[xx, yy][:3] in FONDO: px[xx, yy] = (0, 0, 0, 0)
            sp.crop(sp.getbbox()).save(os.path.join(OUT, nombre + '.png'))
            n += 1
    print(n, 'sprites en', OUT)


if __name__ == '__main__':
    main()
