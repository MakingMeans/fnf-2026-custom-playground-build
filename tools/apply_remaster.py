"""Mete en el juego los objetos redibujados por GPT (entrega del 24/12/2026), que sustituyen a los que habia hecho yo por codigo: las cartas, los objetos de las
canciones de W4 a W9, la puerta de Gaster del mapa, lo que se apuesta con Raymond y los nueve iconos de sus maldiciones.

    python tools/apply_remaster.py

Los originales estan en tools/remaster/ (las siete cartas de color, el dorso y los cinco ojos, ya ajustados: la crema y el borde blanco). Los guiones que
dibujaban los de antes (build_cards, build_items, build_w4_w5_art, build_w6_w7_art, build_w8_w9_art, build_raymond) lo llaman al acabar, para que no vuelvan
los viejos. `lock` y `skip_ticket` no estan: los de la entrega no se reconocian y se quedan los de siempre.
"""
import os
import re
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
HERE = os.path.join(ROOT, 'tools', 'remaster')
IMAGES = os.path.join(ROOT, 'assets', 'shared', 'images')


def art(name):
    return Image.open(os.path.join(HERE, name + '.png')).convert('RGBA')


def save(image, name, base=IMAGES):
    image.save(os.path.join(base, name + '.png'), optimize=True)


def strip(names, step, width=None):
    """Los fotogramas en fila, cada `step` pixeles."""
    frames = [art(name) for name in names]
    sheet = Image.new('RGBA', (width or step * len(frames), frames[0].height))
    for i, frame in enumerate(frames):
        sheet.paste(frame, (i * step, 0))
    return sheet


def into_atlas(atlas, parts):
    """Cambia en un atlas de Sparrow las celdas de esos nombres, sin mover nada."""
    path = os.path.join(IMAGES, atlas)
    sheet = Image.open(path + '.png').convert('RGBA')
    xml = open(path + '.xml', encoding='utf-8').read()
    for cell, name in parts.items():
        found = re.search(r'name="%s0000" x="(\d+)" y="(\d+)" width="(\d+)" height="(\d+)"' % cell, xml)
        x, y, w, h = map(int, found.groups())
        image = art(name)
        assert image.size == (w, h), (cell, image.size, (w, h))
        sheet.paste(image, (x, y))
    sheet.save(path + '.png', optimize=True)


def main():
    into_atlas('cards/cards', {c: 'cartas/' + c for c in ('yellow green red blue orange purple brown black back locked slot chain').split()})
    into_atlas('items/items', {'catnip': 'objetos/catnip_cat', 'spell_bookmark': 'objetos/spell_bookmark'})
    save(art('objetos/catnip_cat'), 'items/catnip_cat')
    save(art('mapa/arrow'), 'items/arrow')
    save(art('mapa/gaster_door'), 'overworld/gaster_door')
    for name in ('stake_card', 'stake_door', 'stake_ram'):
        save(art('raymond/' + name), 'raymond/' + name)
    save(strip(['maldiciones/' + c for c in '1_blind 2_robbed 3_sick 4_hasty 5_beggar 6_injured 7_indebted 8_wicked 9_deaf'.split()], 16), 'raymond/curses')
    for name, where in {'followers': 'w4', 'notice': 'w4', 'punch': 'w8'}.items():
        save(art('canciones/' + name), where + '/' + name)
    save(strip(['canciones/petal_%d' % i for i in range(1, 4)], 170), 'w6/petal')
    save(art('canciones/ds_frame'), 'no-party/ds_frame', os.path.join(ROOT, 'assets', 'base_game', 'shared', 'images'))
    print('objetos redibujados: puestos')
    import build_mechanics_art  # y encima, los que el usuario eligio de otros mods o simplificados (24/12)
    build_mechanics_art.main()


if __name__ == '__main__':
    main()
