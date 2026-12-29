"""Las piezas de los niveles de plataformas (docs/specs/platforming.md), de las hojas de SMW que paso el usuario (25/12/2026): images/platform/things (tablas, muelle,
puertas y lo del fondo de los precipicios), bf (el BF de Power Star), raymond (la Reimu de Hartflip0218, con los colores de Raymond), marisa (la suya) y marisad (la de la pelea); y sus sonidos de siempre. Lo de
Celeste, tools/build_platform_celeste.py.

    python tools/build_platform_art.py [marisa marisad ...]      (sin nada, todas; los suelos, build_platform_tiles.py; los fondos, build_platform_backs.py)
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


# MariSAD (el, 28/12/2026): su piel es la de Raymond, y el jugador le elige el traje en el primer encuentro. De cada hoja suya salen la del negro (el de siempre) y
# las otras cuatro, con la tela teñida: (lo negro de la tela, su brillo). El azul, del tono del de la Marisa del danmaku. Ver objects/platform/PlatformRace.sheet.
SUITS = {'white': ((150, 158, 190), (232, 236, 250)), 'green': ((18, 84, 48), (52, 160, 88)), 'purple': ((74, 34, 112), (140, 80, 196)), 'blue': ((10, 24, 78), (22, 48, 116))}
SKIN = {(248, 192, 160): (248, 208, 184), (208, 136, 96): (212, 150, 130)}


def suit(im, cloth):
    """Solo cambia la ropa: el negro que es tela (dentro del cuerpo, junto a su brillo y lejos de la cara) y el brillo; el pelo, la piel, el contorno y el delantal, como estan."""
    art = np.array(im.convert('RGBA'))
    body, rgb = art[..., 3] > 0, art[..., :3]
    pad = np.pad(body, 1)
    inside = pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:]
    black = (rgb == 0).all(2) & body
    shine = (rgb == (48, 48, 64)).all(2) & body
    near = np.zeros_like(shine)
    around = np.pad(shine, 1)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1): near |= around[1 + dy:around.shape[0] - 1 + dy, 1 + dx:around.shape[1] - 1 + dx]
    skin = np.pad((rgb == (248, 192, 160)).all(2) & body, 1)
    face = skin[:-2, 1:-1] | skin[2:, 1:-1] | skin[1:-1, :-2] | skin[1:-1, 2:]
    art[black & inside & near & ~face, :3] = cloth[0]
    art[shine & inside, :3] = cloth[1]
    art[shine & ~inside, :3] = 0  # el borde, negro como en el original
    return Image.fromarray(art)


def pale(im):
    art = np.array(im.convert('RGBA'))
    old = art.copy()
    for a, b in SKIN.items(): art[(old[..., :3] == a).all(2) & (old[..., 3] > 0), :3] = b
    return Image.fromarray(art)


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
    frames.append(('lift0000', girl(620, 511, 644, 545), -1, 0, 26, 34))  # con los brazos en alto: colgada de la cuerda del motor (27/12/2026)
    wings = [('wing%04d' % k, Image.open(os.path.join(OLD, 'sprites', 'smw_objects', 'wing_%d.png' % n)).convert('RGBA')) for k, n in enumerate((1, 3))]
    for colour, cloth in [('', None), *SUITS.items()]:
        dressed = [(name, pale(suit(im, cloth) if cloth else im), *box) for name, im, *box in frames] + wings
        for name, im, tall in (('head_marisa', dressed[0][1], 15), ('head_bf', bf_idle(), 13)):
            im = im.crop(im.getbbox())
            im = im.crop((0, 0, im.width, tall))
            dressed.append((name, im.crop(im.getbbox())))
        out = pack(dressed, 'marisa_' + colour if colour else 'marisa', 128)
        if not colour: first = out
    return first


GREENS = [(0, 0, 0), (0, 200, 0), (0, 128, 0), (0, 248, 0), (232, 240, 248), (184, 168, 96)]
# los arbustos de su hoja, con los colores del suelo de cada mundo (como cambia SMW de paleta): contorno, claro, oscuro, vivo, brillo y mota
PLANTS = {'w1': GREENS, 'w10': [(16, 20, 8), (74, 98, 44), (44, 62, 26), (104, 128, 60), (184, 168, 96), (136, 120, 56)]}
PATCHES = {'w1': (224, 160), 'w10': (768, 160), 'w2': (224, 520), 'chaos': (768, 520)}


def marisad():
    """MariSAD en la pelea del Black Switch (27/12/2026, docs/PLAN_MARISAD.md): las posturas de `marisa`, las de llevar algo en alto, tirar, el sombrero, la capa, quemada y el
    traje de la flor de fuego, de la misma hoja; y lo que tira, de SMW. Sin borde claro (el, 28/12/2026: «ese bordeado no me gusta»)."""
    src = np.array(Image.open(os.path.join(SRC, 'smw_reimu_marisa.png')).convert('RGB')).astype(int)
    black = [(0, 96, 184), (0, 0, 0), (248, 248, 248), (160, 168, 200), (48, 48, 64), (248, 192, 160), (208, 136, 96), (248, 216, 120), (208, 152, 56), (136, 88, 40), (88, 64, 24)]
    # el traje de la flor de fuego: en la hoja son los mismos dibujos, pero la compresion les ha comido el rojo; los suyos de siempre, con esos colores
    red = {(48, 48, 64): (216, 40, 48), (160, 168, 200): (248, 184, 192)}
    cape = black + [(248, 248, 0), (240, 136, 40)]

    def girl(x0, y0, x1, y1, inks=black):
        """Recortada a lo que ocupa, con los pies abajo; `x0` y `x1` marcan su centro."""
        ink = np.array(inks)
        part = src[y0:y1, x0:x1]
        near = np.abs(part[:, :, None] - ink[None, None]).sum(3).argmin(2)
        near[(part[..., 0] > 150) & (part[..., 1] < 90) & (part[..., 2] > 120)] = 0  # unas motas moradas que trae la hoja
        left = near > 0  # y las sueltas de la compresion: todo lo que no este pegado a ella
        while left.any():
            spots, stack = set(), [tuple(np.argwhere(left)[0])]
            while stack:
                y, x = stack.pop()
                if not (0 <= y < left.shape[0] and 0 <= x < left.shape[1]) or not left[y, x]: continue
                left[y, x] = False
                spots.add((y, x))
                stack += [(y + dy, x + dx) for dy in (-1, 0, 1) for dx in (-1, 0, 1)]
            if len(spots) < 20:
                for y, x in spots: near[y, x] = 0
        out = np.zeros(part.shape[:2] + (4,), np.uint8)
        out[near > 0] = np.concatenate([ink[near[near > 0]], np.full(((near > 0).sum(), 1), 255)], 1)
        for y, x in np.argwhere(near > 0):
            if (near[max(0, y - 1):y + 2, max(0, x - 1):x + 2] > 0).sum() < 3: out[y, x] = 0
        return Image.fromarray(out)

    WIDE, HIGH = 44, 48
    frames = []

    def add(name, im):
        box = im.getbbox()
        cut = im.crop(box)
        left = (WIDE - im.width) // 2 + box[0]
        frames.append((name, cut, -left, -(HIGH - cut.height), WIDE, HIGH))  # los pies, en el suelo

    cell = lambda k, y0, y1: girl(419 + 24 * k, y0, 443 + 24 * k, y1)
    for name, k in {'idle': 0, 'walk0000': 0, 'walk0001': 1, 'walk0002': 2, 'duck': 4, 'jump': 5, 'fall': 6, 'run0000': 7, 'run0001': 8, 'run0002': 9, 'leap': 10, 'skid': 11, 'front': 12, 'back': 13}.items():
        add(name, cell(k, 134, 168 if name in ('jump', 'fall') else 167))
    add('point', girl(636, 201, 662, 231))
    for k in range(4): add('lift%04d' % k, girl(620 + 24 * k, 511, 644 + 24 * k, 545))
    add('throw', girl(741, 511, 765, 545))
    add('puff', girl(441, 231, 471, 265))
    for k in range(2):
        add('hat%04d' % k, girl(564 + 24 * k, 231, 588 + 24 * k, 265))
        add('burnt%04d' % k, girl(636 + 24 * k, 231, 660 + 24 * k, 265))
    add('soar', girl(420, 269, 444, 313, cape))
    add('dive', girl(446, 277, 474, 313, cape))
    add('glide0000', girl(551, 277, 585, 311, cape))
    add('glide0001', girl(592, 277, 626, 311, cape))
    def dye(im):
        art = np.array(im.crop(im.getbbox()))
        full = np.pad(art[..., 3] > 0, 1)
        inside = full[:-2, 1:-1] & full[2:, 1:-1] & full[1:-1, :-2] & full[1:-1, 2:]
        art[(art[..., :3] == (48, 48, 64)).all(2) & ~inside & (np.arange(len(art))[:, None] > 11)] = (0, 0, 0, 255)  # el borde, negro
        dress = (art[..., :3] == 0).all(2) & inside & (np.arange(len(art))[:, None] > 17) & (np.arange(len(art))[:, None] < 28)
        art[dress] = (168, 24, 36, 255)
        for a, b in red.items(): art[(art[..., :3] == a).all(2) & (art[..., 3] > 0)] = b + (255,)
        out = Image.new('RGBA', im.size)
        out.paste(Image.fromarray(art), im.getbbox()[:2])
        return out
    add('red', dye(cell(0, 134, 167)))
    add('redthrow', dye(girl(636, 201, 662, 231)))
    # lo que tira y lo que le sale encima
    old = os.path.join(OLD, 'sprites', 'smw_objects')
    worn = len(frames)  # hasta aqui es ella: lo que cambia de traje
    for name, file in (('egg', 'yoshi_egg'), ('pumpkin', 'beanstalk_pumpkin_1'), ('key', 'key'), ('ball', 'gray_ball'), ('mushroom', 'mushroom'), ('flower', 'fire_flower_1'),
                       ('feather', 'cape_feather'), *(('star%04d' % k, 'starman_%d' % (k + 1)) for k in range(4))):
        im = Image.open(os.path.join(old, file + '.png')).convert('RGBA')
        frames.append((name, im.crop(im.getbbox())))
    # la bola de fuego: la bola naranja de los fuegos artificiales del final de SMW (la de la flor no la tenemos)
    fire = Image.open(os.path.join(OLD, 'smw_animated_sprite_objects.png')).convert('RGBA')
    for name, box in (('flame0000', (408, 104, 416, 112)), ('flame0001', (408, 113, 416, 120))):
        art = np.array(fire.crop(box))
        art[(art[..., 0] > 200) & (art[..., 1] < 60) & (art[..., 2] > 200)] = 0
        im = Image.fromarray(art)
        frames.append((name, im.crop(im.getbbox())))
    for colour, cloth in [('', None), *SUITS.items()]:
        dressed = []
        for i, (name, im, *box) in enumerate(frames):
            if i < worn: im = pale(suit(im, cloth) if cloth and not name.startswith(('burnt', 'red')) else im)
            dressed.append((name, im, *box))
        out = pack(dressed, 'marisad_' + colour if colour else 'marisad', 256)
        if not colour: first = out
    return first


def marisa_shots():
    """Lo suyo de Touhou en la pelea (28/12/2026), de las hojas de Touhou 11 y a su tamano, sin suavizar: las estrellas de colores y los orbes de Marisa. Y sus Master Spark, de lado y
    de arriba abajo: la textura del danmaku (`danmaku/masterspark`), hecha pixeles de los del nivel."""
    from_ = lambda n: Image.open(os.path.join(ROOT, 'art', 'touhou_combate', 'th11', n + '.png')).convert('RGBA')
    big, hers = from_('etama6_balas'), from_('pl01_marisa')
    frames = []
    for k, x in enumerate((6, 1, 5, 3, 2, 4)):  # amarilla, roja, verde, azul, rosa y celeste
        im = big.crop((x * 32, 0, x * 32 + 32, 32)).resize((20, 20), Image.LANCZOS)
        frames.append(('star%d_0000' % k, crisp(im), 0, 0, 20, 20))
    for k, (x, y) in enumerate(((64, 160), (80, 160), (96, 160), (112, 160))):
        frames.append(('orb%d_0000' % k, crisp(hers.crop((x, y, x + 16, y + 16))), 0, 0, 16, 16))
    out = pack(frames, 'marisa_shots', 128)
    spark = Image.open(os.path.join(ROOT, 'assets', 'shared', 'images', 'danmaku', 'masterspark.png')).convert('RGBA')
    wide = spark.width // 4
    for name, thick, long in (('marisa_spark', 46, 300), ('marisa_spark_down', 50, 150)):
        strip = Image.new('RGBA', (long, thick * 4))
        for k in range(4):
            ray = Image.new('RGBA', (thick, long))  # la punta, encogida: a dos dedos de ella ya quema todo su ancho
            ray.paste(spark.crop((k * wide + 6, 0, (k + 1) * wide - 8, 236)).resize((thick, long - 26), Image.LANCZOS), (0, 0))
            ray.paste(spark.crop((k * wide + 6, 236, (k + 1) * wide - 8, spark.height)).resize((thick, 26), Image.LANCZOS), (0, long - 26))
            strip.paste(ray.rotate(90, expand=True).transpose(Image.FLIP_LEFT_RIGHT), (0, k * thick))  # la punta, a la izquierda
        art = np.array(strip).astype(int)
        art[..., :3] = (art[..., :3] // 24) * 24 + 12  # pocos tonos, como el resto del nivel
        art[..., 3] = np.where(art[..., 3] > 110, 255, 0)
        strip = Image.fromarray(art.clip(0, 255).astype(np.uint8))
        if name.endswith('down'):
            tall = Image.new('RGBA', (thick * 4, long))
            for k in range(4): tall.paste(strip.crop((0, k * thick, long, (k + 1) * thick)).rotate(-90, expand=True), (k * thick, 0))
            strip = tall
        strip.save(os.path.join(OUT, name + '.png'), optimize=True)
    return out


def crisp(im):
    """Sin bordes a medio transparentar: o se ve o no."""
    art = np.array(im)
    art[..., 3] = np.where(art[..., 3] > 96, 255, 0)
    return Image.fromarray(art)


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
    if sys.argv[1:]:  # solo esas hojas
        for name in sys.argv[1:]: print(name, globals()[name]().size)
        sys.exit()
    fronts()
    to = os.path.join(ROOT, 'assets', 'shared', 'sounds', 'platform')
    os.makedirs(to, exist_ok=True)
    for name, source in SOUNDS.items(): shutil.copy(os.path.join(mod_dir('power-star-archives'), 'assets', 'sounds', source + '.ogg'), os.path.join(to, name + '.ogg'))
    from late_sounds import cut
    cut(os.path.join(to, 'jump.ogg'))  # el del mod empieza con 234 ms de silencio
    shutil.copy(os.path.join(ROOT, 'assets', 'shared', 'sounds', 'events', 'snow_step.ogg'), os.path.join(to, 'step.ogg'))
    a, c = things(), raymond()
    marisa()
    marisad()
    marisa_shots()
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
