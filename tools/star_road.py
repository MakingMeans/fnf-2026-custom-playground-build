"""Las estrellas que llevan al Star Road (WS) en los otros mundos (el usuario, 27/12/2026): W2X (dos, con su terreno), W9, W10, W12 y W13.

Uso:  python tools/star_road.py [--a carpeta]     sin carpeta, sobre assets/ y las builds que haya
Es para una sola vez, y repetirlo no cambia nada: si la estrella ya esta, la deja. El mundo lo hace tools/build_drawn_worlds.py (worlds).
Los mundos llevan cambios a mano, asi que aqui solo se toca lo que hace falta: nunca se regeneran.
"""
import json
import os
import shutil
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_world1 as w1  # noqa: E402
import world_kit as k  # noqa: E402

T = 8
NAME = 'Star Road'


def load(world):
    with open(os.path.join(k.WORLDS_DIR, world + '.json'), encoding='utf-8') as f:
        return json.load(f)


def node(data, node_id):
    return next((n for n in data['nodes'] if n['id'] == node_id), None)


def star(node_id, x, y, pair):
    return dict(k.STAR, id=node_id, x=x, y=y, type='warp', name=NAME, song='', week='', difficulty='', world='worlds', unlocked=False, unlocks=[],
                needLevels=0, secretUnlocks=[], secretMode='fc', secretMisses=0, secretAccuracy=95, key='', shop='', pair=pair)


def road(a, b, points=(), move='walk'):
    return {'a': a, 'b': b, 'points': [list(map(float, p)) for p in points], 'dots': 'overworld/dot', 'dotAnim': 'idle', 'dotSpacing': 16,
            'unlockedBy': '', 'secret': False, 'road': True, 'move': move}


def secret_star(data, level, new, path):
    """`new`, la salida secreta de `level`: se abre con todas las estrellas de su cancion. El camino, tambien, aunque a la estrella ya se haya llegado
    por el Star Road (regla del usuario: llegar por la estrella no abre nada del otro mundo)."""
    if node(data, new['id']):
        return False
    path.update(unlockedBy=level, secret=True)
    data['nodes'].append(new)
    node(data, level)['secretUnlocks'].append(new['id'])
    data['paths'].append(path)
    return True


def retarget(data, node_id, pair):
    n = node(data, node_id)
    n['name'], n['world'], n['pair'] = NAME, 'worlds', pair


# ------------------------------------------------------------------------------------------------ W2X
LEFT, TOP = 80, 24


def canvas_of(data, atlas):
    """El terreno de W2X, tile a tile, con sitio a la izquierda y arriba para el islote."""
    sheet, frames = Image.open(os.path.join(k.IMAGES, *atlas.split('/')) + '.png').convert('RGBA'), {}
    import xml.etree.ElementTree as ET
    for s in ET.parse(os.path.join(k.IMAGES, *atlas.split('/')) + '.xml').getroot().iter('SubTexture'):
        x, y, w, h = (int(s.get(v)) for v in ('x', 'y', 'width', 'height'))
        frames[s.get('name')[:-4]] = frames.get(s.get('name')[:-4]) or sheet.crop((x, y, x + w, y + h))
        frames[s.get('name')] = sheet.crop((x, y, x + w, y + h))
    out = Image.new('RGBA', (400 + LEFT, 336 + TOP))
    for s in data['sprites']:
        if s['image'] == atlas:
            out.paste(frames[s['anim']], (LEFT + s['x'], TOP + s['y']))
    return out


def widen(old):
    """La isla alta crece 40 px a la derecha, de y 120 abajo, y sale un islote a la izquierda de Scarlet. Todo con trozos de la isla alta."""
    c = old.copy()

    def bit(sx, sy):
        return old.crop((LEFT + sx, TOP + sy, LEFT + sx + T, TOP + sy + T))

    def blk(sx, sy, dx, dy):
        c.paste(bit(sx, sy), (LEFT + dx, TOP + dy))

    floor = Image.new('RGBA', (T, T), (216, 136, 104, 255))

    def fill(x0, y0, x1, y1):
        for y in range(y0, y1, T):
            for x in range(x0, x1, T):
                c.paste(floor, (LEFT + x, TOP + y))

    fill(240, 128, 288, 184)
    for x in range(256, 280, T):
        blk(208, 64, x, 120)
    for sx in (240, 248, 256):
        for sy in range(64, 88, T):
            blk(sx, sy, sx + 40, sy + 56)
        for sy in range(144, 216, T):
            blk(sx, sy, sx + 40, sy)
    for x in range(240, 280, T):
        for sy in range(184, 216, T):
            blk(216 if (x // 8) % 2 else 224, sy, x, sy)
    fill(240, 176, 280, 184)
    for x, y in ((232, 160), (280, 128), (280, 136), (280, 160)):  # piedras y briznas cortadas
        fill(x, y, x + T, y + T)
    ix, iy = -64, -16  # el islote: la punta de la isla alta y su pie, y lo mismo en espejo
    for i, sx in enumerate((192, 200, 208)):
        for j, sy in enumerate((64, 72, 80, 88, 160, 184, 192, 200, 208)):
            blk(sx, sy, ix + i * T, iy + j * T)
            c.paste(bit(sx, sy).transpose(Image.FLIP_LEFT_RIGHT), (LEFT + ix + 40 - i * T, TOP + iy + j * T))
    fill(ix + 16, iy + 8, ix + 32, iy + 40)
    for x in (ix + 8, ix + 32):  # el borde del pico, sin la piedra
        fill(x, iy + 16, x + T, iy + 24)
    for x in (ix + 15, ix + 32):  # y lo que asomaba de esa piedra por arriba
        c.paste((216, 136, 104, 255), (LEFT + x, TOP + iy + 12, LEFT + x + 1, TOP + iy + 16))
    return c


def world2x(data, images):
    if node(data, 'estrella-ws'):
        return
    atlas = 'overworld/world2x/tiles'
    old = canvas_of(data, atlas)
    new = widen(old)
    a, b = np.array(old), np.array(new)
    changed, frames, sprites = set(), {}, []
    for y in range(0, a.shape[0], T):
        for x in range(0, a.shape[1], T):
            one = b[y:y + T, x:x + T]
            if (a[y:y + T, x:x + T] == one).all():
                continue
            changed.add((x - LEFT, y - TOP))
            if one[:, :, 3].any():
                name = frames.setdefault(one.tobytes(), 's%04d' % len(frames))
                sprites.append({'image': 'overworld/world2x/star', 'anim': name, 'fps': 0, 'x': x - LEFT, 'y': y - TOP, 'flipX': False, 'flipY': False,
                                'scale': 1, 'alpha': 1, 'front': False})
    kept = [s for s in data['sprites'] if not (s['image'] == atlas and (s['x'], s['y']) in changed)]
    at = next(i for i, s in enumerate(kept) if s['image'] != atlas)  # con el terreno, debajo de los adornos
    data['sprites'] = kept[:at] + sprites + kept[at:]
    w1.write_atlas('star', sorted((n, Image.fromarray(np.frombuffer(raw, np.uint8).reshape(T, T, 4).copy(), 'RGBA')) for raw, n in frames.items()),
                   folder=os.path.join(images, 'overworld', 'world2x'))
    secret_star(data, 'x2-2', star('estrella-ws-b', 266, 148, 'estrella-w2x-b'), road('x2-2', 'estrella-ws-b', k.rounded([(226, 174), (266, 174), (266, 148)], r=6)[1:-1]))
    secret_star(data, 'x2-4', star('estrella-ws', -40, 4, 'estrella-w2x'), road('x2-4', 'estrella-ws', k.rounded([(34, 65), (-40, 65), (-40, 4)], r=6)[1:-1], move='swim'))
    print('W2X: %d tiles nuevos (%d distintos), %d quitados' % (len(sprites), len(frames), len(changed) - len(sprites)))
    return new


# ------------------------------------------------------------------------------------------------ los demas
def world10(data):
    """La tuberia de adorno que estaba encima de Dictator deja su sitio a la estrella."""
    if secret_star(data, 'w10-5', star('estrella-ws', 104, 130, 'estrella-w10'), road('w10-5', 'estrella-ws')):
        data['sprites'] = [s for s in data['sprites'] if not (s['image'].endswith('world10/props') and s['anim'] == 'pipe' and (s['x'], s['y']) == (112, 112))]


def main(args):
    out = args[args.index('--a') + 1] if '--a' in args else None
    folders = [out] if out else [os.path.join(k.ROOT, 'assets', 'shared')] + [
        p for p in (os.path.join(k.ROOT, 'export', b, 'windows', 'bin', 'assets', 'shared') for b in ('debug', 'release')) if os.path.isdir(p)]
    data = {w: load(w) for w in ('world2x', 'world9', 'world10', 'world12', 'world13')}
    first = os.path.join(folders[0], 'images')
    picture = world2x(data['world2x'], first)
    world10(data['world10'])
    retarget(data['world9'], 'estrella-w13', 'estrella-w9')
    retarget(data['world12'], 'estrella-w1x', 'estrella-w12')
    next(p for p in data['world12']['paths'] if p['b'] == 'estrella-w1x').update(unlockedBy='w12-5', secret=True)
    retarget(data['world13'], 'estrella', 'estrella-w13')
    for folder in folders:
        os.makedirs(os.path.join(folder, 'overworlds'), exist_ok=True)
        for w, d in data.items():
            with open(os.path.join(folder, 'overworlds', w + '.json'), 'w', encoding='utf-8', newline='\n') as f:
                f.write(w1.world_json(d))
        if folder != folders[0]:
            for ext in ('.png', '.xml'):
                shutil.copyfile(os.path.join(first, 'overworld', 'world2x', 'star' + ext), os.path.join(folder, 'images', 'overworld', 'world2x', 'star' + ext))
    return picture


if __name__ == '__main__':
    main(sys.argv[1:])
