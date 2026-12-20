"""Dibujos de los objetos del inventario, las estrellas de los niveles y las piezas del menu previo (19/12/2026).

Uso:  python tools/build_items.py

Escribe en assets/shared/images/items/: `items` (un fotograma por objeto, con el nombre de su id en backend/Items.hx), `stars`
(map_* para la cabecera del mapa y menu_* para los cuadros negros), `lock`, `arrow`, `chevron` y `secret_path`. Todo esta dibujado aqui,
menos el nodo rojo de `secret_path`, que es el del mapa (images/overworld/level_dot). El juego los amplia sin suavizar.
"""
import os

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IMAGES = os.path.join(ROOT, 'assets', 'shared', 'images')
OUT = os.path.join(IMAGES, 'items')

STAR = '''.....O.....
....OFO....
....OFO....
OOOOFFFOOOO
OFFFEFEFFFO
.OFFEFEFFO.
..OFFFFFO..
..OFFFFFO..
.OFFFOFFFO.
.OFOO.OOFO.
.OO.....OO.'''.split('\n')

PALETTE = dict(k=(38, 34, 48), w=(255, 255, 255), g=(40, 190, 60), r=(235, 50, 60), b=(70, 130, 255), G=(70, 200, 80),
               B=(128, 138, 170), h=(190, 200, 225), y=(176, 128, 58), D=(96, 62, 30), l=(214, 170, 92), s=(200, 205, 220))

ITEMS = {
    'one_up': '''....kkkkkkkk....
..kkggwwwwggkk..
.kgggwwwwwwgggk.
.kgggwwwwwwgggk.
kwwggwwwwwwggwwk
kwwwggwwwwggwwwk
kwwwggggggggwwwk
kwwggggggggggwwk
kgggkkkkkkkkgggk
.kkkwwkwwkwwkkk.
...kwwkwwkwwk...
...kwwkwwkwwk...
...kwwwwwwwwk...
....kwwwwwwk....
.....kkkkkk.....''',
    'sunky_cereal': '''.............kk.
............ksk.
...........ksk..
...kkkkkkkkskk..
..kwwrwwGwwswwk.
.kwbwwwwwrwwbwwk
.kwwwGwwbwwwwrwk
.kkkkkkkkkkkkkkk
.khBBBBBBBBBBBBk
.khBBBBBBBBBBBBk
..khBBBBBBBBBBk.
..khBBBBBBBBBBk.
...kBBBBBBBBBk..
....kkBBBBBkk...
......kkkkk.....''',
    'tarnished_oil': '''...kkkkkk..kkk..
...kllllkkklyk..
...klkklkyyyk...
..kkkkkkkkkkkk..
..klllllllllyk..
..klDyyyyyyDyk..
..klyDyyyyDyyk..
..klyyDyyDyyyk..
..klyyyDDyyyyk..
..klyyyDDyyyyk..
..klyyDyyDyyyk..
..klyDyyyyDyyk..
..klyyyyyyyyDk..
..kkkkkkkkkkkk..''',
}
LOCK = '''..####..
.#....#.
.#....#.
########
########
###..###
###..###
########
########'''
ARROW = '''......###......
....###.###....
..###.....###..
###.........###'''
# la de la pantalla de elegir jugable del danmaku, a 45 grados
CHEVRON = '''....#....
...###...
..##.##..
.##...##.
##.....##'''


def draw(text, palette, size=None):
    rows = text.split('\n') if isinstance(text, str) else text
    img = Image.new('RGBA', size or (max(map(len, rows)), len(rows)))
    for y, row in enumerate(rows):
        for x, char in enumerate(row):
            if char in palette:
                img.putpixel((x, y), palette[char] + (255,))
    return img


def atlas(name, frames):
    """Una tira con un fotograma por dibujo y su xml de Sparrow."""
    width = sum(f.width + 2 for f in frames.values())
    sheet = Image.new('RGBA', (width, max(f.height for f in frames.values())))
    lines = ['<?xml version="1.0" encoding="utf-8"?>', '<TextureAtlas imagePath="%s.png">' % name]
    x = 0
    for key, frame in frames.items():
        sheet.paste(frame, (x, 0))
        lines.append('\t<SubTexture name="%s0000" x="%d" y="0" width="%d" height="%d"/>' % (key, x, frame.width, frame.height))
        x += frame.width + 2
    sheet.save(os.path.join(OUT, name + '.png'), optimize=True)
    with open(os.path.join(OUT, name + '.xml'), 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(lines + ['</TextureAtlas>', '']))


def main():
    os.makedirs(OUT, exist_ok=True)
    atlas('items', {key: draw(text, PALETTE, (16, 15)) for key, text in ITEMS.items()})
    no_eyes = [row.replace('E', 'F') for row in STAR]
    atlas('stars', {
        'map_full': draw(STAR, dict(O=(0, 0, 0), F=(255, 208, 32), E=(0, 0, 0))),
        'map_empty': draw(no_eyes, dict(O=(0, 0, 0), F=(206, 188, 152))),
        'menu_full': draw(STAR, dict(O=(200, 120, 0), F=(255, 232, 64), E=(60, 30, 0))),
        'menu_empty': draw(no_eyes, dict(O=(140, 140, 154), F=(22, 22, 30))),
    })
    draw(LOCK, {'#': (255, 255, 255)}).save(os.path.join(OUT, 'lock.png'))
    draw(ARROW, {'#': (255, 255, 255)}).save(os.path.join(OUT, 'arrow.png'))
    draw(CHEVRON, {'#': (255, 255, 255)}).save(os.path.join(OUT, 'chevron.png'))
    dots = Image.open(os.path.join(IMAGES, 'overworld', 'level_dot.png')).convert('RGBA')
    path = Image.new('RGBA', (20, 18))
    ImageDraw.Draw(path).ellipse((0, 0, 19, 17), (250, 226, 170, 255))
    path.alpha_composite(dots.crop((0, 48, 16, 64)), (2, 1))
    path.save(os.path.join(OUT, 'secret_path.png'))
    print('images/items:', ', '.join(sorted(os.listdir(OUT))))


main()
