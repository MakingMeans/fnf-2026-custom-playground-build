"""Las piezas de los niveles de plataformas (docs/specs/platforming.md), de las hojas de SMW que paso el usuario (25/12/2026): images/platform/things (tablas, muelle,
puertas y lo del fondo de los precipicios), bf (el BF de Power Star), raymond (la Reimu de Hartflip0218, con los colores de Raymond) y marisa (la suya); y sus sonidos de siempre. Lo de
Celeste, tools/build_platform_celeste.py.

    python tools/build_platform_art.py      (los suelos, build_platform_tiles.py; los fondos, build_platform_backs.py)
"""
import os
import re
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
    # los pinchos de los castillos, con el nombre de su casilla, y el pilar con puas: el cuerpo y sus dos puntas
    for name, x in (('A', 208), ('V', 232), ('R', 256), ('L', 280)): frames.append(('spike_' + name, castle.crop((x, 24, x + 16, 40))))
    skewer = sheet(os.path.join(SRC, 'smw_pillar_skewer.png'))
    frames.append(('skewer_body', skewer.crop((160, 16, 208, 48))))
    frames.append(('skewer_down', skewer.crop((160, 56, 208, 72))))
    frames.append(('skewer_up', skewer.crop((160, 80, 208, 96))))
    frames.append(('door_uprising', castle.crop((248, 88, 280, 136))))
    frames.append(('door_cataclysm', castle.crop((312, 88, 344, 136))))
    frames.append(('door_hakurei', moving.crop((24, 688, 56, 736))))  # desde x = 8 sobraban 16 pixeles vacios y la puerta salia corrida
    frames.append(('door_chaos', Image.open(os.path.join(mod_dir('power-star-archives'), 'assets', 'images', 'hub', 'Door.png')).convert('RGBA')))
    # las piezas de Raymond en los castillos (26/12/2026): el motor con su cuerda, la antorcha de la sala de Ludwig, una tabla del puente y el cuchillo de la tienda
    raw = sheet(os.path.join(OLD, 'smw_animated_sprite_objects.png'), [(0, 160, 0), (255, 0, 255), (248, 0, 248)])
    for k in range(4): frames.append(('engine%04d' % k, raw.crop((216 + k * 24, 512, 232 + k * 24, 592))))
    for k in range(2): frames.append(('torch%04d' % k, raw.crop((368 + k * 24, 24, 384 + k * 24, 40))))
    frames.append(('bridge', objects.crop((8, 576, 16, 592))))
    frames.append(('knife', Image.open(os.path.join(ROOT, 'art', 'items', 'butcher_knife.png')).convert('RGBA')))
    return pack(frames, 'things')


CHEST = {'idle': (6, 18), 'walk0000': (6, 18), 'walk0001': (6, 18), 'walk0002': (6, 18), 'up': (7, 18), 'front': (7, 18), 'jump': (8, 18), 'fall': (9, 19)}


def raymond():
    """La Reimu de SMW de Hartflip0218 («please give credit if used»). La copia que tengo ha pasado por una compresion con perdida: se lleva a sus colores."""
    src = np.array(Image.open(os.path.join(SRC, 'smw_reimu_marisa.png')).convert('RGB')).astype(int)
    inks = {(0, 96, 184): None, (0, 0, 0): (0, 0, 0), (248, 248, 248): (206, 198, 240), (216, 40, 40): (78, 64, 112), (136, 16, 32): (46, 36, 70), (248, 192, 160): (248, 208, 184),
            (208, 136, 96): (212, 150, 130), (128, 96, 40): (70, 58, 92), (88, 64, 24): (40, 32, 56), (240, 200, 80): (248, 208, 72)}
    keys = np.array(list(inks))
    spots = {'idle': (8, 138, 24, 167), 'walk0000': (8, 138, 24, 167), 'walk0001': (32, 138, 48, 167), 'walk0002': (56, 138, 72, 167), 'up': (80, 138, 96, 167),
             'front': (296, 138, 313, 167), 'back': (320, 138, 337, 167), 'jump': (128, 137, 144, 167), 'fall': (152, 137, 169, 168), 'duck': (104, 151, 121, 167),
             **{'run%04d' % k: (171 + 24 * k, 138, 192 + 24 * k, 167) for k in range(3)}}  # corriendo, con el brazo atras (el, 26/12/2026)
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


def marisa():
    """Marisa, de la misma hoja y del mismo autor (26/12/2026, la carrera de Hakurei II), con sus colores. Sus posturas van cada 24 pixeles. Y lo demas de la carrera: las
    alas de SMW para la puerta (abierta y plegada, la izquierda) y las dos cabezas del marcador."""
    src = np.array(Image.open(os.path.join(SRC, 'smw_reimu_marisa.png')).convert('RGB')).astype(int)
    inks = np.array([(0, 96, 184), (0, 0, 0), (248, 248, 248), (160, 168, 200), (48, 48, 64), (248, 192, 160), (208, 136, 96), (248, 216, 120), (208, 152, 56), (136, 88, 40), (88, 64, 24)])
    def girl(x0, y0, x1, y1):
        part = src[y0:y1, x0:x1]
        near = np.abs(part[:, :, None] - inks[None, None]).sum(3).argmin(2)
        out = np.zeros(part.shape[:2] + (4,), np.uint8)
        out[near > 0] = np.concatenate([inks[near[near > 0]], np.full(((near > 0).sum(), 1), 255)], 1)
        for y, x in np.argwhere(near > 0):  # las motas sueltas de la compresion
            if (near[max(0, y - 1):y + 2, max(0, x - 1):x + 2] > 0).sum() < 3: out[y, x] = 0
        return Image.fromarray(out)
    poses = {'idle': 0, 'walk0000': 0, 'walk0001': 1, 'walk0002': 2, 'up': 3, 'duck': 4, 'jump': 5, 'fall': 6, 'run0000': 7, 'run0001': 8, 'run0002': 9, 'leap': 10, 'skid': 11, 'front': 12, 'back': 13}
    low = ('jump', 'fall')  # la punta del pie llega una fila mas abajo (26/12/2026: salia cortada)
    frames = [(name, girl(419 + 24 * k, 134, 443 + 24 * k, 168 if name in low else 167), -1, 0 if name in low else -1, 26, 34) for name, k in poses.items()]
    frames.append(('point', girl(636, 201, 662, 231), 0, -4, 26, 34))
    for k, n in enumerate((1, 3)): frames.append(('wing%04d' % k, Image.open(os.path.join(OLD, 'sprites', 'smw_objects', 'wing_%d.png' % n)).convert('RGBA')))
    for name, im, tall in (('head_marisa', frames[0][1], 15), ('head_bf', bf_idle(), 13)):
        im = im.crop(im.getbbox())
        im = im.crop((0, 0, im.width, tall))
        frames.append((name, im.crop(im.getbbox())))
    return pack(frames, 'marisa', 128)


GREENS = [(0, 0, 0), (0, 200, 0), (0, 128, 0), (0, 248, 0), (232, 240, 248), (184, 168, 96)]
# los arbustos de su hoja, con los colores del suelo de cada mundo (como cambia SMW de paleta): contorno, claro, oscuro, vivo, brillo y mota
PLANTS = {'w1': GREENS, 'w10': [(16, 20, 8), (74, 98, 44), (44, 62, 26), (104, 128, 60), (184, 168, 96), (136, 120, 56)]}
PATCHES = {'w1': (224, 160), 'w10': (768, 160), 'w2': (224, 520), 'chaos': (768, 520)}


def plants():
    """Lo que crece en el suelo (26/12/2026), de su hoja de suelos de SMW: los arbustos, detras de la tierra, y los trozos de hierba que van dentro de ella."""
    art = sheet(os.path.join(SRC, 'smw_ground.png'), [(53, 171, 253)])
    frames = []
    for theme, inks in PLANTS.items():
        for name, box in (('small', (16, 800, 64, 816)), ('mid', (72, 752, 168, 816)), ('big', (176, 736, 320, 816)), ('pair', (328, 736, 520, 816))):
            im = np.array(art.crop(box))
            out = im.copy()
            for a, b in zip(GREENS, inks): out[(im[..., :3] == a).all(2) & (im[..., 3] > 0)] = b + (255,)
            frames.append(('%s_%s' % (theme, name), Image.fromarray(out)))
    for theme, (x, y) in PATCHES.items(): frames.append(('patch_' + theme, art.crop((x, y, x + 48, y + 16))))
    return pack(frames, 'plants')


def bf_idle():
    folder = os.path.join(mod_dir('power-star-archives'), 'assets', 'images', 'characters')
    with open(os.path.join(folder, 'bfsmwpixel.xml'), encoding='utf-8') as f:
        spot = re.search(r'name="MarioIdle0000"\s+x="(\d+)"\s+y="(\d+)"\s+width="(\d+)"\s+height="(\d+)"', f.read())
    x, y, w, h = (int(v) for v in spot.groups())
    return Image.open(os.path.join(folder, 'bfsmwpixel.png')).convert('RGBA').crop((x, y, x + w, y + h))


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
    clouds()


def clouds():
    """El mar de nubes, de 128: la cuesta que sube de la hoja y, detras, la que baja (con una sola se veia un escalon en cada repeticion). Sin los papeles de la
    hoja (el de fuera y el magenta, como en sheet); el cuerpo, del blanco de la hoja, solo rellena por debajo."""
    path = os.path.join(SRC, 'smw_clouds.png')
    art = sheet(path, [Image.open(path).convert('RGB').getpixel((0, 0))])
    puffs = np.concatenate([np.array(art.crop((x, 72, x + 64, 96))) for x in (8, 80)], axis=1)
    sea = np.zeros((30, 128, 4), np.uint8)
    sea[16:] = (232, 240, 248, 255)  # el blanco de la hoja: con otro tono se veia el borde
    solid = puffs[..., 3] > 0
    sea[:24][solid] = puffs[solid]
    Image.fromarray(sea).save(os.path.join(OUT, 'front_clouds.png'), optimize=True)


SOUNDS = {'jump': 'smw_jump', 'spring': 'smw_spring', 'bump': 'smw_kick', 'door': 'smw_door', 'crack': 'smw_thud'}


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    fronts()
    to = os.path.join(ROOT, 'assets', 'shared', 'sounds', 'platform')
    os.makedirs(to, exist_ok=True)
    for name, source in SOUNDS.items(): shutil.copy(os.path.join(mod_dir('power-star-archives'), 'assets', 'sounds', source + '.ogg'), os.path.join(to, name + '.ogg'))
    from late_sounds import cut
    cut(os.path.join(to, 'jump.ogg'))  # el del mod empieza con 234 ms de silencio
    shutil.copy(os.path.join(ROOT, 'assets', 'shared', 'sounds', 'events', 'snow_step.ogg'), os.path.join(to, 'step.ogg'))
    a, c = things(), raymond()
    marisa()
    plants()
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
