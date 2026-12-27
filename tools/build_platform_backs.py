"""Fondos de los niveles de plataformas (docs/specs/platforming.md): un cielo propio con estrellas y, delante, una pieza de las hojas de fondos de SMW que paso
el usuario (25/12/2026). Salida: images/platform/backs/<tema>_sky.png (428x240, quieto) y <tema>.png (se repite hacia los lados, y en `both` tambien hacia arriba).

    python tools/build_platform_backs.py [--cielos]      (con --cielos, solo los cielos: las piezas no se tocan)

La hoja es la original, a su tamano (smw_backgrounds.png, 2070x4188, que trajo el usuario el 26/12/2026): cada casilla mide 512x432 y se repite sola, sin cortes.
Hasta entonces habia una copia reducida a menos de la mitad (smw_backgrounds_reduced.png), reescalada y recoloreada: por eso se veian borrosos.
"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHEET = os.path.join(ROOT, 'art', 'platform_source', 'smw_backgrounds.png')
OUT = os.path.join(ROOT, 'assets', 'shared', 'images', 'platform', 'backs')
W, H = 428, 240  # lo que se ve de una vez (PlatformCamera), y un pixel de sobra
LEFT, TOPS = (8, 522, 1036, 1550), {'hills': 28, 'bushes': 468, 'peaks': 908, 'rocks': 1348, 'mountains': 1788, 'walls': 2228}
BACK = (0, 132, 132)  # el papel de cada casilla


def cell(row, col):
    """Una casilla tal cual esta en la hoja, sin el papel ni las nubecillas."""
    x, y = LEFT[col], TOPS[row]
    rgb = np.asarray(Image.open(SHEET).convert('RGB').crop((x, y, x + 512, y + 432)))
    out = np.dstack([rgb, np.where((rgb == BACK).all(2), 0, 255).astype(np.uint8)])
    return out if row == 'walls' else drop_specks(out)


def drop_specks(art, least=1300):
    """Fuera las nubecillas con ojos y las motas: todo lo suelto y pequeno."""
    alpha = art[..., 3] > 0
    seen = np.zeros(alpha.shape, bool)
    h, w = alpha.shape
    for y0 in range(0, h, 3):
        for x0 in range(0, w, 3):
            if not alpha[y0, x0] or seen[y0, x0]: continue
            stack, spot = [(y0, x0)], []
            seen[y0, x0] = True
            while stack:
                y, x = stack.pop()
                spot.append((y, x))
                for a, b in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
                    if 0 <= a < h and 0 <= b < w and alpha[a, b] and not seen[a, b]:
                        seen[a, b] = True
                        stack.append((a, b))
            if len(spot) < least:
                for y, x in spot: art[y, x] = 0
    art[alpha & ~seen] = 0
    return art


def cut(art, top, bottom=432):
    """Solo esa franja: lo de arriba son nubecillas, que de noche sobran."""
    return art[top:bottom].copy()


def tone(art, dark, light, keep=0.25):
    """Lleva sus tonos a los de la noche del nivel: de `dark` a `light` segun lo claro que era, con un poco de su color."""
    rgb = art[..., :3].astype(float)
    k = (rgb @ np.array([.3, .59, .11]) / 255)[..., None]
    low, high = k[art[..., 3] > 0].min(), k[art[..., 3] > 0].max()
    k = (k - low) / max(.01, high - low)
    mixed = np.array(dark) * (1 - k) + np.array(light) * k
    art[..., :3] = np.clip(mixed * (1 - keep) + rgb * keep * np.array(light) / 255, 0, 255)
    return art


def sky(seed, top, bottom, glow, stars=125):
    r = random.Random(seed)
    waves = [(r.uniform(.006, .03), r.uniform(.01, .05), r.uniform(0, 6.3), r.uniform(.4, 1)) for _ in range(6)]
    im = Image.new('RGB', (W, H))
    px = im.load()
    for y in range(0, H, 2):
        for x in range(0, W, 2):
            n = sum(a * math.sin(x * fx + y * fy * (1 if i % 2 else -1) + p) for i, (fx, fy, p, a) in enumerate(waves)) / 4
            k = y / H
            n = max(0, min(1, (n + .15) * 1.3))
            n = int(n * 5) / 5 * (1 - abs(k - .45))
            c = tuple(int((top[i] * (1 - k) + bottom[i] * k) * (1 - n * .8) + glow[i] * n * .8) for i in range(3))
            for dx in (0, 1):
                for dy in (0, 1): px[x + dx, y + dy] = c
    for _ in range(stars):
        x, y = r.randrange(W), int(r.random() ** 1.3 * H * .85)
        px[x, y] = r.choice([(150, 170, 200), (255, 255, 255), (110, 130, 170)])
    small, big = (Image.open(os.path.join(ROOT, 'assets', 'shared', 'images', 'raymond', 'fall_star_%s.png' % n)).convert('RGBA') for n in ('small', 'big'))
    im = im.convert('RGBA')
    for _ in range(stars // 4):
        star = small.resize((6, 6), 0) if r.random() < .8 else big.resize((14, 14), 0)
        im.alpha_composite(star, (r.randrange(W - 14), r.randrange(int(H * .7))))
    return im.convert('RGB')


# tema -> cielo (arriba, abajo, resplandor), pieza
BACKS = {
    'w1': (sky, (1, (2, 6, 22), (20, 44, 76), (32, 70, 116)), lambda: tone(cut(cell('hills', 0), 285), (4, 26, 34), (34, 92, 78))),
    'w2': (sky, (2, (10, 4, 8), (52, 24, 26), (110, 48, 34)), lambda: tone(cut(cell('rocks', 1), 220), (14, 8, 14), (88, 56, 58))),
    'w4': (sky, (3, (8, 0, 0), (84, 16, 4), (150, 34, 6)), lambda: tone(cut(cell('peaks', 2), 200), (18, 2, 4), (120, 34, 22))),
    'w5': (sky, (4, (2, 4, 14), (10, 20, 52), (20, 40, 90)), lambda: tone(cell('walls', 0), (6, 12, 34), (42, 66, 112))),
    'w8': (sky, (5, (22, 6, 40), (170, 74, 44), (226, 120, 60)), lambda: tone(cut(cell('mountains', 1), 90), (48, 16, 40), (176, 92, 70))),
    'w9': (sky, (6, (8, 4, 28), (48, 32, 112), (96, 66, 190)), lambda: tone(cut(cell('mountains', 2), 130), (28, 18, 74), (126, 104, 214))),
    'w10': (sky, (7, (3, 7, 5), (24, 34, 16), (46, 66, 26)), lambda: tone(cut(cell('bushes', 2), 20), (4, 8, 4), (52, 66, 28))),
    'wl': (sky, (8, (0, 0, 0), (2, 2, 6), (10, 10, 22)), None),
    'uprising': (sky, (9, (18, 6, 20), (84, 36, 26), (150, 74, 34)), lambda: tone(cell('walls', 2), (12, 8, 12), (92, 74, 44))),
    'cataclysm': (sky, (10, (8, 0, 4), (72, 8, 14), (140, 18, 24)), lambda: tone(cut(cell('rocks', 2), 220), (6, 0, 2), (92, 32, 20))),
    'chaos': (sky, (11, (6, 12, 40), (74, 106, 170), (124, 156, 232)), lambda: tone(cut(cell('mountains', 3), 130), (58, 74, 136), (150, 168, 222))),
    'hakurei': (sky, (12, (4, 2, 14), (34, 14, 44), (70, 26, 72)), lambda: tone(cell('walls', 3), (8, 5, 12), (72, 50, 62))),
}
BOTH = ('w5', 'uprising', 'hakurei')

if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    shots = []
    for name, (make, args, piece) in BACKS.items():
        base = make(*args)
        base.save(os.path.join(OUT, name + '_sky.png'))
        shot = base.convert('RGBA')
        if piece:
            file = os.path.join(OUT, name + '.png')
            if '--cielos' in sys.argv: art = Image.open(file).convert('RGBA')
            else:
                art = Image.fromarray(piece())
                art.save(file, optimize=True)
            shot.alpha_composite(art.crop((0, 0, W, min(H, art.height))), (0, 0 if name in BOTH else max(0, H - art.height)))
        shots.append(shot.convert('RGB'))
    sheet = Image.new('RGB', (4 * (W + 10), 3 * (H + 10)), (60, 60, 60))
    for i, shot in enumerate(shots): sheet.paste(shot, ((i % 4) * (W + 10), (i // 4) * (H + 10)))
    os.makedirs(os.path.join(ROOT, '.claude', 'plataformas'), exist_ok=True)
    sheet.save(os.path.join(ROOT, '.claude', 'plataformas', 'fondos.png'))
    print('fondos:', len(shots))
