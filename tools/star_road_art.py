"""El dibujo del Star Road (WS): del que mando el usuario (27/12/2026) saca el terreno, sin caminos, nodos ni estrellas, y el cielo animado.

Uso:  python tools/star_road_art.py
Lee art/overworld_source/star_road/star_road_suyo.png y escribe art/overworld_source/terrain/worlds.png y worlds_bg.png (4 fotogramas, uno
debajo de otro), que son lo que lee tools/build_drawn_worlds.py. Los caminos, las estrellas y los puntos los pinta el juego.
"""
import os

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCE = os.path.join(ROOT, 'art', 'overworld_source')
SKY, GRASS, CLOUD = (37, 31, 66), (150, 236, 187), (246, 246, 246)
EDGE, DARK, LIGHT, SHADE = (106, 98, 197), (74, 51, 106), (141, 115, 187), (124, 150, 187)
ISLAND = (EDGE, DARK, LIGHT, SHADE)  # colores que solo tiene la isla
PAINTED = ((236, 236, 141), (246, 246, 51), (246, 207, 0), (246, 246, 115), (98, 59, 31), (178, 132, 98), (207, 0, 0),
           (0, 0, 0))  # caminos, estrellas y nodos
HILL = (118, 54, 154, 95)            # la montana: sus ojos negros se quedan
HORIZON = 88                         # de aqui abajo, nubes
MOON = (22, 6, 50, 34)
SKY_STARS = ((168, 8), (80, 24), (224, 32), (24, 56))      # las grandes, por su centro


def same(a, color):
    return (a[:, :, :3] == color).all(2)


def near(mask):
    out = mask.copy()
    out[1:] |= mask[:-1]
    out[:-1] |= mask[1:]
    out[:, 1:] |= mask[:, :-1]
    out[:, :-1] |= mask[:, 1:]
    return out


def outside(a):
    """Lo que no es isla: se llega desde el borde del dibujo sin cruzar su contorno."""
    wall = np.zeros(a.shape[:2], bool)
    for color in ISLAND:
        wall |= same(a, color)
    wall |= same(a, SKY) & near(wall)  # la linea oscura del acantilado
    seen = np.zeros_like(wall)
    seen[0, :] = seen[:, 0] = seen[:, -1] = True
    seen &= ~wall
    while True:
        more = near(seen) & ~wall
        if (more == seen).all():
            return seen
        seen = more


def build():
    a = np.array(Image.open(os.path.join(SOURCE, 'star_road', 'star_road_suyo.png')).convert('RGB'))
    H, W = a.shape[:2]
    out = outside(a)
    out &= ~(same(a, SKY) & (np.arange(H)[:, None] >= HORIZON + 8))  # el contorno contra las nubes
    land = np.dstack([a, np.where(out, 0, 255).astype(np.uint8)])
    paint = np.zeros((H, W), bool)
    for color in PAINTED:
        paint |= same(a, color)
    x0, y0, x1, y1 = HILL
    paint[y0:y1, x0:x1] &= ~same(a, (0, 0, 0))[y0:y1, x0:x1]
    land[paint & ~out, :3] = GRASS
    land[out] = 0
    Image.fromarray(land, 'RGBA').save(os.path.join(SOURCE, 'terrain', 'worlds.png'))

    # el cielo, sin la isla: noche arriba y nubes abajo; las estrellas grandes se encogen y vuelven, cada una a su ritmo
    base = np.where(out[:, :, None], a, 0).astype(np.uint8)
    for y in range(H):
        base[y][~out[y]] = SKY if y < HORIZON else CLOUD
    frames = []
    yy, xx = np.mgrid[0:H, 0:W]
    mx0, my0, mx1, my1 = MOON
    small = same(a, (0, 66, 115)) & out & (yy < HORIZON)
    small[my0:my1, mx0:mx1] = False
    for cx, cy in SKY_STARS:
        small &= ~((abs(xx - cx + .5) < 9) & (abs(yy - cy + .5) < 9))
    for i in range(4):
        f = base.copy()
        for n, (cx, cy) in enumerate(SKY_STARS):
            reach = (9, 5, 3, 5)[(i + n) % 4]
            box = (abs(xx - cx + .5) < 9) & (abs(yy - cy + .5) < 9)
            far = np.maximum(abs(xx - cx + .5), abs(yy - cy + .5)) >= reach
            f[box & far & out] = SKY
        f[small & ((xx // 8 + yy // 8 + i) % 4 == 0)] = SKY
        frames.append(f)
    Image.fromarray(np.concatenate(frames)).save(os.path.join(SOURCE, 'terrain', 'worlds_bg.png'))
    return land, frames


if __name__ == '__main__':
    build()
