"""Las mecanicas de Choma en el mapa (29/12/2026): donde caen las notas azules y naranjas de Sans, las de tinta y los recortes de Bendy, y en que turno del
rival sale cada batalla de alma. Se mide en su chart, que no se toca. Escribe assets/shared/data/choma_mechanics.json (lo lee ChomaMechanics).

    python -B tools/choma_mechanics.py [--ver]
    python -B tools/choma_mechanics.py --tinta    solo el dibujo de las notas de tinta (INKNOTE_choma)

En Choma cantan por turnos de unos 6 s: las notas malas van en los de BF y las almas en los del rival.
"""
import json
import os
import random
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import song_extras as X  # noqa: E402

SONG = 'choma'
OUT = os.path.join(X.DATA, 'choma_mechanics.json')
#: turnos de BF (segundos) con notas de Sans, con tinta y con las dos cosas (la pesadilla)
BONES = [(116.9, 123), (129.4, 135.4), (141.7, 148.4), (153.8, 160), (166.2, 172.8), (178.5, 184.6)]
INK = [(227.7, 234.6), (240, 246.8), (252.3, 259), (264.8, 271.2), (276.3, 283.5), (289.2, 295.3)]
BOTH = [(301.5, 307.7), (313.8, 321.3), (326.2, 332.3), (338.5, 345.5)]
#: el turno del rival (un segundo de dentro) de cada batalla, y su alma
SOULS = [(52, 'yellow'), (77, 'green'), (114, 'red'), (138, 'blue'), (163, 'cyan'), (187, 'orange'), (262, 'purple'), (311, 'red')]
#: lo que se deja antes y despues de las notas de BF (s)
BEFORE, AFTER = 0.45, 1.1
CUTOUTS = [230.2, 242.6, 254.4, 267.3, 279.0, 291.6, 316.3, 341.2]


def windows():
    notes = X.mine(SONG)
    out = []
    for at, soul in SOULS:
        start = max(n[0] + n[2] for n in notes if n[0] < at * 1000)
        end = min(n[0] for n in notes if n[0] > at * 1000)
        out.append([round(start + BEFORE * 1000), round(end - AFTER * 1000), soul])
    return out


def bad(zones, gap, seed):
    return X.traps(SONG, gap, seed, only=zones, dense=10, free=170)


def orange(zones, each, seed, blues):
    """Notas de BF que pasan a naranjas: sueltas, cortas y sin una azul encima."""
    notes = X.mine(SONG)
    rnd = random.Random(seed)
    out = []
    for a, b in zones:
        free = [n for n in notes if a * 1000 <= n[0] <= b * 1000 and n[2] == 0 and sum(1 for o in notes if abs(o[0] - n[0]) < 60) == 1
                and not any(abs(t - n[0]) < 120 for t, _ in blues)]
        part = (b - a) * 1000 / each
        for k in range(each):
            here = [n for n in free if a * 1000 + k * part <= n[0] < a * 1000 + (k + 1) * part]
            if here:
                n = rnd.choice(here)
                out.append([round(n[0], 3), n[3]])
    return out


def main():
    blue = bad(BONES, 800, 41)
    ink = bad(INK, 700, 42)
    both = bad(BOTH, 700, 43)
    blue += both[::2]
    ink += both[1::2]
    data = {'blue': sorted(blue), 'orange': orange(BONES, 4, 44, blue) + orange(BOTH, 3, 45, both), 'ink': sorted(ink),
            'cutouts': [round(t * 1000) for t in CUTOUTS], 'soul': windows()}
    for key, value in data.items():
        print(key, len(value), value if '--ver' in sys.argv or key == 'soul' else '')
    if '--ver' in sys.argv:
        return
    text = json.dumps(data)
    with open(OUT, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text + '\n')


def ink():
    """INKNOTE_choma: las notas de tinta del mod con un reborde ambar. Las suyas son negras con un hilo amarillo, y en Choma casi todo el fondo es negro:
    no se veian (tampoco corriendo por los hilos del alma morada). El recuadro de cada una no cambia: el reborde queda por fuera."""
    from PIL import Image, ImageChops, ImageFilter
    folder = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'assets', 'base_game', 'shared', 'images', 'crossedout', 'UI', 'noteData', 'notes')
    sheet = Image.open(os.path.join(folder, 'INKNOTE_assets.png')).convert('RGBA')
    xml = open(os.path.join(folder, 'INKNOTE_assets.xml'), encoding='utf-8-sig').read()
    pad, cells, y = 14, [], 0
    for name, body in re.findall(r'<SubTexture name="([^"]*)"([^>]*)/>', xml):
        at = {k: int(v) for k, v in re.findall(r'(\w+)="(-?\d+)"', body)}
        art = Image.new('RGBA', (at['width'] + pad * 2, at['height'] + pad * 2))
        art.paste(sheet.crop((at['x'], at['y'], at['x'] + at['width'], at['y'] + at['height'])), (pad, pad))
        alpha = art.getchannel('A')
        rim = alpha.filter(ImageFilter.MaxFilter(13)).filter(ImageFilter.GaussianBlur(1.2))
        glow = alpha.filter(ImageFilter.MaxFilter(13)).filter(ImageFilter.GaussianBlur(5)).point(lambda v: v * 5 // 10)
        cell = Image.new('RGBA', art.size, (255, 190, 40, 0))
        cell.putalpha(ImageChops.lighter(rim, glow))
        cell.alpha_composite(art)
        cells.append((cell, y, '\t<SubTexture name="%s" x="0" y="%d" width="%d" height="%d" frameX="%d" frameY="%d" frameWidth="%d" frameHeight="%d"/>' % (
            name, y, cell.width, cell.height, at.get('frameX', 0) + pad, at.get('frameY', 0) + pad, at.get('frameWidth', at['width']), at.get('frameHeight', at['height']))))
        y += cell.height + 2
    out = Image.new('RGBA', (max(c.width for c, _, _ in cells), y))
    for cell, top, _ in cells:
        out.paste(cell, (0, top))
    out.save(os.path.join(folder, 'INKNOTE_choma.png'))
    with open(os.path.join(folder, 'INKNOTE_choma.xml'), 'w', encoding='utf-8', newline='\n') as f:
        f.write('<?xml version="1.0" encoding="utf-8"?>\n<TextureAtlas imagePath="INKNOTE_choma.png">\n%s\n</TextureAtlas>\n' % '\n'.join(c[2] for c in cells))


if __name__ == '__main__':
    ink() if '--tinta' in sys.argv else main()
