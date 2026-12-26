"""Las piezas de los niveles de plataformas (docs/specs/platforming.md), de las hojas de SMW que paso el usuario (25/12/2026): images/platform/things (tablas, muelle,
puertas y lo del fondo de los precipicios), bf (el BF de Power Star) y raymond (la Reimu de Hartflip0218, con los colores de Raymond).

    python tools/build_platform_art.py      (los suelos, build_platform_tiles.py; los fondos, build_platform_backs.py)
"""
import os
import shutil
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mods_root import mod_dir  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, 'art', 'platform_source')
OLD = os.path.join(ROOT, 'art', 'overworld_source')
OUT = os.path.join(ROOT, 'assets', 'shared', 'images', 'platform')


def sheet(path, papers=()):
    art = np.array(Image.open(path).convert('RGBA'))
    r, g, b = art[..., 0].astype(int), art[..., 1].astype(int), art[..., 2].astype(int)
    gone = (r > 235) & (b > 235) & (g < 10)
    for paper in papers: gone |= (abs(r - paper[0]) + abs(g - paper[1]) + abs(b - paper[2])) < 12
    art[gone] = 0
    return Image.fromarray(art)


def pack(frames, file, width=512):
    """frames: [(nombre, imagen, dx, dy, ancho, alto)] -> un atlas Sparrow."""
    x = y = row = 0
    spots = []
    for name, im, *box in frames:
        if x + im.width > width: x, y, row = 0, y + row + 1, 0
        spots.append((x, y))
        x += im.width + 1
        row = max(row, im.height)
    out = Image.new('RGBA', (width, y + row))
    text = ['<?xml version="1.0" encoding="utf-8"?>', '<TextureAtlas imagePath="%s.png">' % file]
    for (name, im, *box), (x, y) in zip(frames, spots):
        out.paste(im, (x, y))
        more = ' frameX="%d" frameY="%d" frameWidth="%d" frameHeight="%d"' % tuple(box) if box else ''
        text.append('\t<SubTexture name="%s0000" x="%d" y="%d" width="%d" height="%d"%s/>' % (name, x, y, im.width, im.height, more) if name[-4:].isdigit() is False
                    else '\t<SubTexture name="%s" x="%d" y="%d" width="%d" height="%d"%s/>' % (name, x, y, im.width, im.height, more))
    out.save(os.path.join(OUT, file + '.png'), optimize=True)
    with open(os.path.join(OUT, file + '.xml'), 'w', encoding='utf-8', newline='\n') as f: f.write('\n'.join(text + ['</TextureAtlas>', '']))
    return out


def tint(im, dark, light):
    art = np.array(im).astype(float)
    k = (art[..., :3] @ np.array([.3, .59, .11]) / 255)[..., None]
    art[..., :3] = np.array(dark) * (1 - k) + np.array(light) * k
    return Image.fromarray(art.clip(0, 255).astype(np.uint8))


def things():
    objects = sheet(os.path.join(OLD, 'smw_static_sprite_objects.png'), [(0, 160, 0), (0, 152, 0)])
    moving = sheet(os.path.join(OLD, 'smw_animated_sprite_objects.png'), [(0, 128, 0), (0, 136, 0), (0, 144, 0), (0, 160, 0)])
    castle = sheet(os.path.join(SRC, 'smw_castle_fortress.png'), [(8, 152, 8), (0, 152, 0), (8, 144, 8)])
    athletic = sheet(os.path.join(SRC, 'smw_athletic.png'), [Image.open(os.path.join(SRC, 'smw_athletic.png')).convert('RGB').getpixel((0, 0))])
    grey = objects.crop((64, 464, 112, 475))
    checks = Image.new('RGBA', (48, 11))  # la de cuadros es mas larga: su punta izquierda, un trozo de en medio y la derecha
    for k, x in enumerate((120, 136, 184)): checks.paste(objects.crop((x, 464, x + 16, 475)), (k * 16, 0))
    strips = {'wood': objects.crop((64, 416, 112, 427)), 'grey': grey, 'mush': athletic.crop((184, 24, 232, 40)), 'log': objects.crop((64, 440, 112, 456)),
              'crumble': tint(grey, (30, 6, 4), (236, 150, 96)), 'blinka': tint(checks, (40, 26, 4), (255, 232, 120)), 'blinkb': tint(checks, (8, 20, 60), (140, 220, 255))}
    frames = []
    for name, strip in strips.items():
        for wide in range(2, 6):
            im = Image.new('RGBA', (wide * 16, strip.height))
            im.paste(strip.crop((0, 0, 16, strip.height)), (0, 0))
            for k in range(1, wide - 1): im.paste(strip.crop((16, 0, 32, strip.height)), (k * 16, 0))
            im.paste(strip.crop((32, 0, 48, strip.height)), ((wide - 1) * 16, 0))
            frames.append(('%s_%d' % (name, wide), im))
    for k, x in enumerate((216, 240, 264)): frames.append(('spring%04d' % k, moving.crop((x, 384, x + 16, 400))))
    frames.append(('door_uprising', castle.crop((248, 88, 280, 136))))
    frames.append(('door_cataclysm', castle.crop((312, 88, 344, 136))))
    frames.append(('door_hakurei', moving.crop((8, 688, 56, 736))))
    frames.append(('door_chaos', Image.open(os.path.join(mod_dir('power-star-archives'), 'assets', 'images', 'hub', 'Door.png')).convert('RGBA')))
    return pack(frames, 'things')


CHEST = {'idle': (6, 18), 'walk0000': (6, 18), 'walk0001': (6, 18), 'walk0002': (6, 18), 'up': (7, 18), 'front': (7, 18), 'jump': (8, 18), 'fall': (9, 19)}


def raymond():
    """La Reimu de SMW de Hartflip0218 («please give credit if used»). La copia que tengo ha pasado por una compresion con perdida: se lleva a sus colores."""
    src = np.array(Image.open(os.path.join(SRC, 'smw_reimu_marisa.png')).convert('RGB')).astype(int)
    inks = {(0, 96, 184): None, (0, 0, 0): (0, 0, 0), (248, 248, 248): (206, 198, 240), (216, 40, 40): (78, 64, 112), (136, 16, 32): (46, 36, 70), (248, 192, 160): (248, 208, 184),
            (208, 136, 96): (212, 150, 130), (128, 96, 40): (70, 58, 92), (88, 64, 24): (40, 32, 56), (240, 200, 80): (248, 208, 72)}
    keys = np.array(list(inks))
    spots = {'idle': (8, 138, 24, 167), 'walk0000': (8, 138, 24, 167), 'walk0001': (32, 138, 48, 167), 'walk0002': (56, 138, 72, 167), 'up': (80, 138, 96, 167),
             'front': (296, 138, 313, 167), 'back': (320, 138, 337, 167), 'jump': (271, 137, 289, 167), 'fall': (152, 137, 169, 167), 'duck': (104, 151, 121, 167)}
    frames = []
    for name, (x0, y0, x1, y1) in spots.items():
        part = src[y0:y1, x0:x1]
        near = np.abs(part[:, :, None, :] - keys[None, None]).sum(3).argmin(2)
        out = np.zeros(part.shape[:2] + (4,), np.uint8)
        for i, key in enumerate(inks):
            if inks[key]: out[near == i] = inks[key] + (255,)
        if name in CHEST: # el panuelo amarillo, que Reimu no lleva
            x, y = CHEST[name]
            for dx, dy in ((0, 0), (1, 0), (2, 0), (1, 1)): out[y + dy, x + dx] = (248, 208, 72, 255)
        im = Image.fromarray(out)
        wide, high = 20, 30
        frames.append((name, im, -((wide - im.width) // 2), -(high - im.height), wide, high))
    return pack(frames, 'raymond', 128)


def fronts():
    """Lo que hay al fondo de los precipicios: 64 de ancho, se repite."""
    def strip(name, high, body, crest, deep, alpha=255):
        out = np.zeros((high, 64, 4), np.uint8)
        for x in range(64):
            top = int(round(3 + 1.6 * np.sin(x * np.pi / 16) + .8 * np.sin(x * np.pi / 8 + 1)))
            out[top:, x] = body + (alpha,)
            out[top, x] = crest + (255,)
            out[top + 1, x] = tuple((a + b) // 2 for a, b in zip(body, crest)) + (min(255, alpha + 40),)
            for y in range(top + 5, high):
                if (x + 2 * (y // 3)) % 16 < 5 and y % 3 == 0: out[y, x] = deep + (alpha,)
        Image.fromarray(out).save(os.path.join(OUT, 'front_%s.png' % name), optimize=True)
    strip('lava', 26, (216, 48, 8), (255, 208, 96), (255, 128, 24))
    strip('water', 26, (40, 96, 200), (208, 236, 255), (96, 160, 240), 176)
    strip('swamp', 24, (52, 70, 24), (150, 176, 72), (82, 104, 36), 225)
    puffs = np.array(Image.open(os.path.join(SRC, 'smw_clouds.png')).convert('RGBA').crop((8, 72, 72, 88)))
    paper = np.array(Image.open(os.path.join(SRC, 'smw_clouds.png')).convert('RGB').getpixel((0, 0)))
    puffs[np.abs(puffs[..., :3].astype(int) - paper).sum(2) < 20] = 0
    sea = np.zeros((30, 64, 4), np.uint8)
    sea[12:] = (224, 236, 255, 255)
    sea[:16][puffs[..., 3] > 0] = puffs[puffs[..., 3] > 0]
    Image.fromarray(sea).save(os.path.join(OUT, 'front_clouds.png'), optimize=True)


SOUNDS = {'jump': 'smw_jump', 'spring': 'smw_spring', 'bump': 'smw_kick', 'door': 'smw_door', 'fall': 'smw_pipe', 'crack': 'smw_thud'}


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    fronts()
    to = os.path.join(ROOT, 'assets', 'shared', 'sounds', 'platform')
    os.makedirs(to, exist_ok=True)
    for name, source in SOUNDS.items(): shutil.copy(os.path.join(mod_dir('power-star-archives'), 'assets', 'sounds', source + '.ogg'), os.path.join(to, name + '.ogg'))
    shutil.copy(os.path.join(ROOT, 'assets', 'shared', 'sounds', 'events', 'snow_step.ogg'), os.path.join(to, 'step.ogg'))
    a, c = things(), raymond()
    folder = os.path.join(mod_dir('power-star-archives'), 'assets', 'images', 'characters')
    for end in ('png', 'xml'): shutil.copy(os.path.join(folder, 'bfsmwpixel.' + end), os.path.join(OUT, 'bf.' + end))
    b = Image.open(os.path.join(OUT, 'bf.png')).convert('RGBA')
    shot = Image.new('RGBA', (512, a.height + b.height + c.height + 20), (90, 110, 130, 255))
    y = 0
    for im in (a, b, c):
        shot.alpha_composite(im.crop((0, 0, 512, im.height)), (0, y))
        y += im.height + 10
    shot.resize((shot.width * 3, shot.height * 3), 0).convert('RGB').save(os.path.join(ROOT, '.claude', 'plataformas', 'piezas.png'))
    print('piezas:', a.size, b.size, c.size)
