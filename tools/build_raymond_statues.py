"""Las estatuas de Raymond de W13 y W14 (docs/specs/worlds.md): su dibujo pequeno del mapa, en piedra y sin pedestal. Maqueta aprobada por el usuario el
30/12/2026 (docs/maqueta_estatuas_*.png). Escribe images/overworld/raymond_statue: `raymond_off` (W13 dormido), `raymond_lit` (ardiendo) y `raymond_blue` (W14).

    python tools/build_raymond_statues.py

Cada fotograma mide 18 x 19: en el mundo va en (centro x - 9, pies y - 17). Los sitios estan en los JSON de los mundos, con `depth: ysort`.
"""
import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHEET = Image.open(os.path.join(ROOT, 'art', 'platform_source', 'hartflip', 'mapa_raymond.png')).convert('RGBA')
OUT = os.path.join(ROOT, 'assets', 'shared', 'images', 'overworld', 'raymond_statue')
FRONT = SHEET.crop((32, 0, 48, 16))
W, H = 18, 19
STONE13 = [(12, 10, 16), (44, 40, 52), (92, 86, 102), (128, 122, 138), (176, 170, 182), (232, 230, 238)]
STONE14 = [(8, 12, 26), (28, 34, 62), (70, 80, 118), (104, 118, 158), (150, 166, 204), (222, 232, 252)]
FIRE = [(255, 244, 170), (255, 140, 24), (255, 70, 10)]
BLUE = [(232, 255, 255), (90, 200, 255), (30, 110, 255)]
# sus ojos (los rodeo el usuario): dos de 2 x 2, blancos con la pupila negra arriba y hacia dentro
WHITES = [(5, 5), (5, 6), (6, 6), (10, 5), (9, 6), (10, 6)]
PUPILS = [(6, 5), (9, 5)]
TONE = {(240, 238, 252): 5, (56, 44, 86): 2, (92, 76, 134): 3, (6, 4, 10): 1, (222, 158, 136): 3, (248, 208, 184): 4, (252, 212, 72): 4, (216, 152, 32): 3}
# la llama de cada ojo, hacia arriba y hacia fuera (`d`): los puntos y su color. El primero es el de la maqueta, y se repite entre los demas
FLAMES = [lambda d: ((0, -1, 1), (d, -2, 1), (d, -3, 2)), lambda d: ((0, -1, 1), (d, -2, 1), (2 * d, -3, 2)),
          lambda d: ((0, -1, 1), (d, -2, 1), (d, -3, 2)), lambda d: ((0, -1, 1), (d, -2, 1), (d, -3, 1), (d, -4, 2))]


def stone(ramp):
    out = Image.new('RGBA', (W, H))
    for y in range(16):
        for x in range(16):
            p = FRONT.getpixel((x, y))
            if p[3] < 128: continue
            tone = TONE[p[:3]]
            if y >= 10 and p[:3] == (92, 76, 134): tone = 2  # el vestido, mas oscuro que el lazo
            if p[:3] == (252, 212, 72): tone = 5  # el panuelo, claro, y el cuello en sombra: si no, parecia una trompa
            if y == 9 and p[:3] == (248, 208, 184): tone = 2
            if (x, y) in WHITES: tone = 5
            if (x, y) in PUPILS: tone = 0
            out.putpixel((x + 1, y + 1), ramp[tone] + (255,))
    return out


def statue(ramp, eye=None, flame=None):
    out = Image.new('RGBA', (W, H))
    ImageDraw.Draw(out).ellipse((2, 14, 15, 18), fill=(0, 0, 0, 90))
    out.alpha_composite(stone(ramp))
    if eye is None: return out
    glow = Image.new('RGBA', (W, H))
    draw = ImageDraw.Draw(glow)
    for r, a in ((6, 20), (4, 26)): draw.ellipse((9 - r, 8 - r, 9 + r, 6 + r), fill=eye[2] + (a,))
    # el resplandor se suma encima; en lo transparente se queda flojito, como en la maqueta
    out.alpha_composite(glow)
    for x, y in WHITES: out.putpixel((x + 1, y + 1), eye[1] + (255,))
    for x, y in PUPILS: out.putpixel((x + 1, y + 1), eye[0] + (255,))
    if flame is not None:
        for x, d in ((5, -1), (10, 1)):
            for dx, dy, c in flame(d): out.putpixel((x + dx + 1, 6 + dy), eye[c] + (255,))
    return out


if __name__ == '__main__':
    frames = [('raymond_off0000', statue(STONE13)), ('raymond_lit0000', statue(STONE13, FIRE))]
    frames += [('raymond_blue%04d' % i, statue(STONE14, BLUE, flame)) for i, flame in enumerate(FLAMES)]
    sheet = Image.new('RGBA', ((W + 2) * len(frames), H))
    lines = ['<?xml version="1.0" encoding="utf-8"?>', '<TextureAtlas imagePath="raymond_statue.png">']
    for i, (name, frame) in enumerate(frames):
        sheet.paste(frame, (i * (W + 2), 0))
        lines.append('\t<SubTexture name="%s" x="%d" y="0" width="%d" height="%d" frameX="0" frameY="0" frameWidth="%d" frameHeight="%d"/>' % (name, i * (W + 2), W, H, W, H))
    sheet.save(OUT + '.png')
    with open(OUT + '.xml', 'w', encoding='utf-8', newline='\n') as file: file.write('\n'.join(lines + ['</TextureAtlas>']) + '\n')
    print('hecho', sheet.size)
