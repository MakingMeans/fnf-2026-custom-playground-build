"""El marcador de los niveles de plataformas (assets/shared/images/platform/hud.png y .xml), el de Petrifying Plumbers (el usuario, 27/12/2026):

    python tools/build_platform_hud.py

El mod no trae sus dibujos sueltos: solo salen grabados en sus videos (assets/videos/poststargamble.mp4), con el efecto de cinta vieja. Aqui estan
recuperados pixel a pixel de ahi (256x240, media de 96 fotogramas, con el color devuelto a su sitio): el nombre de BF, sin el de GF, la moneda y el
corazon de los golpes que aguanta (el, 27/12/2026: solo en la pelea contra MariSAD, tres en el centro), con el mismo apagado para los perdidos. La
«x» si la trae, en images/hub/hud/topHUD.png. Los numeros son los de la letra del mapa (smwWORLDS.ttf), que es la misma.
"""
import os

from PIL import Image

from mods_root import mod_dir

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'assets', 'shared', 'images', 'platform', 'hud')
BF = ('..####...####',
      '.##.##..###..',
      '.#####..##...',
      '##..##.#####.',
      '##..##.##....',
      '#####..##....')
COIN = ('.##.#.',
        '##.#.#',
        '##.#.#',
        '##.#.#',
        '#..#.#',
        '.##.#.')

HEART = ('..OO...OO..',
         '.OBBOOOBBO.',
         'OBBBBOLLSBO',
         'OBBBBBBLSBO',
         'OBBBBBBBSBO',
         'OBBBBBBBSSO',
         'OBBBBBBBSBO',
         '.OBBBBBSSO.',
         '.OBBBBBSSO.',
         '..OBBBSSO..',
         '..OBBBSSO..',
         '...OBBSO...',
         '....OBO....',
         '.....O.....')
FULL = {'O': (24, 0, 16), 'B': (248, 96, 152), 'L': (255, 160, 200), 'S': (208, 40, 104)}
EMPTY = {'O': (24, 0, 16), 'B': (72, 56, 72), 'L': (72, 56, 72), 'S': (48, 36, 52)}


def drawn(rows, inks):
    out = Image.new('RGBA', (len(rows[0]), len(rows)), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c in inks:
                out.putpixel((x, y), inks[c] + (255,))
    return out


def piece(rows, colors, edge):
    """Las filas con su borde de un pixel, tambien por dentro de los huecos. `colors`: de arriba abajo."""
    wide, tall = len(rows[0]) + 2, len(rows) + 2
    out = Image.new('RGBA', (wide, tall), (0, 0, 0, 0))
    full = {(x + 1, y + 1) for y, row in enumerate(rows) for x, c in enumerate(row) if c == '#'}
    for x in range(wide):
        for y in range(tall):
            if (x, y) in full:
                out.putpixel((x, y), colors[y - 1] + (255,))
            elif any((x + dx, y + dy) in full for dx in (-1, 0, 1) for dy in (-1, 0, 1)):
                out.putpixel((x, y), edge + (255,))
    return out


def main():
    blue, coin = [(216, 224, 255)] * 2 + [(184, 200, 255)] * 2 + [(152, 176, 248)] * 2, [(255, 248, 208)] * 3 + [(248, 224, 144)] * 3
    top = Image.open(os.path.join(mod_dir('power-star-archives'), 'assets', 'images', 'hub', 'hud', 'topHUD.png')).convert('RGBA')
    parts = [('bf', piece(BF, blue, (0, 8, 72))), ('coin', piece(COIN, coin, (56, 24, 0))), ('x', top.crop((16, 15, 23, 22))),
             ('heart', drawn(HEART, FULL)), ('empty', drawn(HEART, EMPTY))]
    sheet = Image.new('RGBA', (sum(im.width + 1 for _, im in parts), max(im.height for _, im in parts)), (0, 0, 0, 0))
    lines, x = [], 0
    for name, im in parts:
        sheet.paste(im, (x, 0))
        lines.append('\t<SubTexture name="%s0000" x="%d" y="0" width="%d" height="%d"/>' % (name, x, im.width, im.height))
        x += im.width + 1
    sheet.save(OUT + '.png')
    with open(OUT + '.xml', 'w', encoding='utf-8', newline='\n') as file:
        file.write('<?xml version="1.0" encoding="utf-8"?>\n<TextureAtlas imagePath="hud.png">\n%s\n</TextureAtlas>\n' % '\n'.join(lines))


if __name__ == '__main__':
    main()
