"""La casita de W1 de noche, para lo ultimo del final bueno (30/12/2026): MariSAD y Buggy, tras los creditos. Sale de la captura del mapa
(`art/world_previews/world1.png`, de tools/world_preview.py) y de la cabeza de Buggy del teatro (raymond/show/pieces).

    python -I tools/build_home_scene.py   ->  images/raymond/home.png, home_lit.png y buggy_small.png
"""
import os
from PIL import Image, ImageChops
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IMG = os.path.join(ROOT, 'assets', 'shared', 'images')
X, Y, W, H = 40, 186, 160, 90      # el trozo del mapa; se ve a x8
HOUSE = (120 - X, 232 - Y)         # como en objects/events/HouseLight
NIGHT, PANE, HALO = (78, 70, 132), (255, 232, 112), (255, 208, 96)

big = Image.open(os.path.join(ROOT, 'art', 'world_previews', 'world1.png')).convert('RGB')
day = big.resize((big.width // 3, big.height // 3), Image.NEAREST).crop((X, Y, X + W, Y + H))
night = ImageChops.multiply(day, Image.new('RGB', day.size, NIGHT))
night.save(os.path.join(IMG, 'raymond', 'home.png'), optimize=True)
lit = night.copy()
hx, hy = HOUSE
for y in range(H):
    for x in range(W):
        far = ((x - hx) ** 2 + (y - hy + 7) ** 2) ** .5
        k = .5 if far <= 9.5 else .28 if far <= 15.5 else .13 if far <= 24.5 else 0
        if k:
            a, b = night.getpixel((x, y)), day.getpixel((x, y))
            if b[2] > b[0] + 30 and b[2] > b[1]:  # el tejado azul sigue azul: la luz calida lo volvia verde
                lit.putpixel((x, y), tuple(q * h // 255 for q, h in zip(b, (150, 140, 190))))
                continue
            lit.putpixel((x, y), tuple(round(p + (min(255, q * h // 255) - p) * min(1, k * 1.7)) for p, q, h in zip(a, b, HALO)))
for ox in (-5, 3):
    for y in range(4):
        for x in range(3): lit.putpixel((hx + ox + x, hy - 5 + y), PANE)
lit.save(os.path.join(IMG, 'raymond', 'home_lit.png'), optimize=True)
head = Image.open(os.path.join(IMG, 'raymond', 'show', 'pieces.png')).convert('RGBA').crop((0, 0, 104, 104))
head = head.crop(head.getbbox())
k = 17 / head.height
small = head.resize((round(head.width * k), 17), Image.BOX)
small.putalpha(small.getchannel('A').point(lambda v: 255 if v > 110 else 0))
small.save(os.path.join(IMG, 'raymond', 'buggy_small.png'), optimize=True)
