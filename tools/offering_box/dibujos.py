"""La galeria de dibujos de MariSAD de la tienda de Raymond (el usuario, 30/12/2026; docs/specs/offering-box.md): los 38 de su teatro, ya terminados.

    python tools/offering_box/dibujos.py [lamina.png]

Coge la hoja de cada uno (assets/shared/images/sketch/, de tools/build_sketches.py), pone en tinta tambien lo rojo y la deja, recortada y en 8 grises, dentro
de assets/shared/data/raymond/drawings.json, por el orden del teatro (data/drawing_show.json). El juego la mete en la pagina cuando se gana (backend/ItemGuide).
Los titulos, por el mismo orden, en `gallery_titles` de data/game_lines.json. Volver a pasarlo si se cambia un dibujo. Con un .png, una lamina para verlos."""
import base64
import io
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SHARED = os.path.join(ROOT, 'assets', 'shared')
INK = 58


def finished(name):
    alpha = np.asarray(Image.open(os.path.join(SHARED, 'images', 'sketch', name + '.png')).convert('RGBA').getchannel('A')).astype(float) / 255
    ys, xs = np.nonzero(alpha > .1)
    alpha = alpha[max(0, ys.min() - 8):ys.max() + 9, max(0, xs.min() - 8):xs.max() + 9]
    gray = 255 - alpha * (255 - INK)
    levels = np.round((gray - INK) / (255 - INK) * 7).astype(np.uint8)
    im = Image.fromarray(levels, 'P')
    im.putpalette([v for i in range(8) for v in [round(INK + (255 - INK) * i / 7)] * 3])
    return im


def main():
    with open(os.path.join(SHARED, 'data', 'drawing_show.json'), encoding='utf-8') as f:
        names = [one[0] for act in json.load(f)['acts'] for one in act]
    with open(os.path.join(SHARED, 'data', 'game_lines.json'), encoding='utf-8') as f:
        titles = json.load(f).get('gallery_titles', [])
    if len(titles) != len(names):
        print('OJO: %d dibujos y %d titulos en game_lines.json (gallery_titles)' % (len(names), len(titles)))
    pictures, out = [finished(name) for name in names], []
    for im in pictures:
        raw = io.BytesIO()
        im.save(raw, 'PNG', optimize=True, bits=4)
        out.append('data:image/png;base64,' + base64.b64encode(raw.getvalue()).decode('ascii'))
    path = os.path.join(SHARED, 'data', 'raymond', 'drawings.json')
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write('[\n' + ',\n'.join('\t[%s, %s]' % (json.dumps(name), json.dumps(url)) for name, url in zip(names, out)) + '\n]\n')
    print('hecho: %d dibujos, %d KB' % (len(names), os.path.getsize(path) // 1024))
    if len(sys.argv) > 1:
        board = Image.new('RGB', (8 * 240, ((len(names) + 7) // 8) * 330), (212, 208, 200))
        draw = ImageDraw.Draw(board)
        for i, im in enumerate(pictures):
            im = im.convert('RGB')
            im.thumbnail((230, 295), Image.LANCZOS)
            x, y = i % 8 * 240 + 5, i // 8 * 330 + 5
            board.paste(im, (x, y))
            draw.text((x, y + 300), '%d %s' % (i + 1, names[i]), fill=(0, 0, 0))
        board.save(sys.argv[1])


if __name__ == '__main__':
    main()
