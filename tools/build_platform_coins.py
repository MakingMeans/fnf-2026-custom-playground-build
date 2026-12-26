"""Las monedas de los niveles de plataformas (docs/specs/platforming.md): solo senalan el camino. De la hoja de SMW que paso el usuario, la moneda girando y sus
destellos amarillos; el sonido, el de la moneda de SMW que trae Mario's Madness.

    python -I tools/build_platform_coins.py

Salida: images/platform/coin.png y .xml, y sounds/platform/coin.ogg."""
import os
import shutil
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
from mods_root import mod_dir

SHEET = os.path.join(ROOT, 'art', 'overworld_source', 'smw_animated_sprite_objects.png')
COIN = os.path.join(ROOT, 'art', 'overworld_source', 'sprites', 'smw_objects', 'coin_%d.png')
SOUND = os.path.join(mod_dir('marios-madness-v2'), 'assets', 'sounds', 'smw_coin.ogg')
PAPER = (248, 0, 248)
GLINT = (424, 104)  # cinco destellos seguidos de 8 x 8, del punto a la estrella

if __name__ == '__main__':
    out = Image.new('RGBA', (3 * 16 + 5 * 8, 16), (0, 0, 0, 0))
    names = []
    for i in range(3):
        out.paste(Image.open(COIN % (i + 1)).convert('RGBA'), (i * 16, 0))
        names.append(('coin%04d' % i, i * 16, 16))
    sheet = Image.open(SHEET).convert('RGBA')
    for i in range(5):
        art = sheet.crop((GLINT[0] + i * 8, GLINT[1], GLINT[0] + i * 8 + 8, GLINT[1] + 8))
        art.putdata([(0, 0, 0, 0) if p[:3] == PAPER else p for p in art.getdata()])
        out.paste(art, (48 + i * 8, 0))
        names.append(('glint%04d' % i, 48 + i * 8, 8))
    images = os.path.join(ROOT, 'assets', 'shared', 'images', 'platform')
    out.save(os.path.join(images, 'coin.png'), optimize=True)
    with open(os.path.join(images, 'coin.xml'), 'w', encoding='utf-8', newline='\n') as file:
        file.write('<?xml version="1.0" encoding="utf-8"?>\n<TextureAtlas imagePath="coin.png">\n')
        for name, x, size in names: file.write('\t<SubTexture name="%s" x="%d" y="0" width="%d" height="%d"/>\n' % (name, x, size, size))
        file.write('</TextureAtlas>\n')
    shutil.copyfile(SOUND, os.path.join(ROOT, 'assets', 'shared', 'sounds', 'platform', 'coin.ogg'))
    print('monedas: 3 dibujos, 5 destellos y su sonido')
