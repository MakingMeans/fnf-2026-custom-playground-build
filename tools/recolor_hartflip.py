"""MariSAD (cinco trajes) y Raymond, de las dos hojas buenas de Hartflip0218 que paso el usuario (28/12/2026): `art/platform_source/hartflip/marisa.png` y `reimu.png`, sin compresion.

    python tools/recolor_hartflip.py

Deja en esa carpeta la hoja entera de cada una (marisad, marisad_white, _green, _purple, _blue y raymond), con fondo transparente y cada postura en su sitio de siempre, y las diez del mapa
aparte (mapa_*.png, casillas de 16 x 16). El autor usa un color para cada cosa (la tela, su brillo, las lineas, la piel y su sombra), asi que se cambia color por color, sin adivinar.
La hoja pide que se le cite: esta en los creditos."""
import os
import numpy as np
from PIL import Image
from scipy.ndimage import label

DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'art', 'platform_source', 'hartflip')
BACK = (3, 94, 181)
MAP = (64, 672, 224, 688)  # las diez del mapa
WORDS = [(20, 459, 110, 477), (10, 588, 62, 601), (12, 676, 62, 692), (236, 664, 464, 704)]  # lo escrito en la hoja
SKIN = {(248, 208, 192): (248, 208, 184), (248, 208, 191): (248, 208, 184), (248, 144, 40): (222, 158, 136), (255, 112, 111): (222, 158, 136), (232, 112, 88): (222, 158, 136)}
# cada traje: el borde de la tela, la tela en sombra y la tela; los tonos, los de `SUITS` en build_platform_art.py
SUITS = {'': None, 'white': ((74, 80, 112), (150, 158, 190), (232, 236, 250)), 'green': ((6, 38, 22), (18, 84, 48), (52, 160, 88)),
         'purple': ((34, 12, 56), (74, 34, 112), (140, 80, 196)), 'blue': ((4, 10, 38), (12, 28, 88), (32, 64, 150))}
SAME = [(0, 325, 464, 459), (0, 549, 464, 590), (56, 102, 104, 131), (222, 232, 272, 266), (222, 424, 272, 459)]  # el traje de fuego y las quemadas: sin teñir
RAYMOND = {(255, 34, 34): (92, 76, 134), (146, 37, 37): (62, 50, 94), (80, 0, 0): (30, 22, 50), (248, 0, 0): (92, 76, 134), (176, 0, 0): (56, 44, 86),
           (247, 247, 246): (240, 238, 252), (246, 247, 246): (240, 238, 252), (128, 216, 200): (178, 168, 230), (136, 88, 24): (72, 60, 94), (13, 13, 14): (6, 4, 10), (13, 12, 13): (6, 4, 10),
           (215, 160, 57): (216, 152, 32), (248, 216, 111): (252, 212, 72)}
# el pañuelo amarillo en el mapa, que ahi Reimu no lleva: por casilla, (x, y, claro u oscuro)
SCARF = {0: ((5, 9, 1), (6, 9, 1), (5, 10, 0)), 1: ((6, 9, 1), (7, 9, 1), (7, 10, 0)), 2: ((7, 10, 1), (8, 10, 1), (7, 11, 1), (8, 11, 0)), 3: ((7, 9, 1), (8, 9, 1), (8, 10, 0)),
         6: ((7, 10, 1), (8, 10, 1), (7, 11, 1), (8, 11, 0)), 8: ((7, 9, 1), (8, 9, 1), (7, 10, 0))}
MARK = (232, 0, 176)  # motas que trae la hoja: en la cara del susto son los ojos y la boca; en la capa, nada


def load(name):
    art = np.array(Image.open(os.path.join(DIR, name + '.png')).convert('RGB'))
    for x0, y0, x1, y1 in WORDS: art[y0:y1, x0:x1] = BACK
    return art, ~(art == BACK).all(2)


def swap(out, art, table, where=True):
    for old, new in table.items(): out[(art == old).all(2) & where] = new


def edge(body):
    pad = np.pad(body, 1)
    return body & ~(pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:])


def clean(out, art, body, shade):
    """Las motas, y el reves de la capa naranja: es del mismo color que la sombra de la piel, pero en manchas grandes."""
    mark = (art == MARK).all(2)
    out[mark] = (13, 13, 14)
    body = body & ~(mark & (np.arange(len(art))[:, None] > 200))
    lot = (art == shade).all(2)
    lot[:268] = lot[314:] = False
    spots, many = label(lot)
    for k in range(1, many + 1):
        if (spots == k).sum() > 24: out[spots == k] = (240, 136, 40)
    return body


def save(rgb, body, name):
    im = Image.fromarray(np.dstack([rgb, body.astype(np.uint8) * 255]) * body[..., None].astype(np.uint8))
    im.save(os.path.join(DIR, name + '.png'), optimize=True)
    im.crop(MAP).save(os.path.join(DIR, 'mapa_' + name + '.png'), optimize=True)


def marisad():
    art, body = load('marisa')
    rim = edge(body)
    free = np.ones_like(body)
    for x0, y0, x1, y1 in SAME: free[y0:y1, x0:x1] = False
    for name, cloth in SUITS.items():
        out = art.copy()
        swap(out, art, SKIN)
        if cloth:
            for ink in ((0, 0, 0), (40, 40, 48)):
                swap(out, art, {ink: cloth[0]}, free & rim)
                swap(out, art, {ink: cloth[1]}, free & ~rim)
            swap(out, art, {(64, 64, 64): cloth[2], (80, 88, 96): cloth[2]}, free)
        save(out, clean(out, art, body, (248, 144, 40)), 'marisad' + ('_' + name if name else ''))


def raymond():
    art, body = load('reimu')
    out = art.copy()
    swap(out, art, SKIN)
    swap(out, art, RAYMOND)
    for k, spots in SCARF.items():
        for x, y, lit in spots: out[MAP[1] + y, MAP[0] + 16 * k + x] = RAYMOND[(248, 216, 111) if lit else (215, 160, 57)]
    save(out, clean(out, art, body, (255, 112, 111)), 'raymond')


if __name__ == '__main__':
    marisad()
    raymond()
    print('hechas en', DIR)
