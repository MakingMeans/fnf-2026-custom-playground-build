"""El teatro de MariSAD en W14 (28/12/2026, docs/PLAN_DIBUJO_MARISAD.md): los dibujos y los dos ruidos de `states/DrawingShowState` y del evento del mapa que lleva hasta alli.

Uso:  python tools/build_show.py [--sin-sonidos]

Sale de lo que ya hay en el juego y de `art/`:
  - art/raymond/show/             Buggy (recuperado de los videos de Star Gamble, seis posturas), los Toads del publico (sus dos posturas, de su hoja), la butaca, el telon y Raymond
  - art/platform_source/smw_publico/  la hoja de Koopas: los del publico se recortan de ahi
  - art/platform_source/hartflip/ las hojas limpias de MariSAD, una por traje: las posturas (POSES) se recortan de ahi
  - images/platform/              el muro y el suelo del castillo, las barras grises y el motor de la capsula, y BF
Y deja:
  - images/raymond/show/          hall_back, hall_front, rope_*, beam_*, `crowd` (el publico, pieza a pieza: lo coloca y lo mueve `ShowCrowd`), `pieces` y `marisad[_traje]`
  - images/overworld/events/marisad_map[_traje].png   su dibujo de mapa, diez casillas de 16 x 16
  - sounds/raymond/show/          clap (el publico) y gulp (Buggy traga), hechos aqui
Todo a 1 px por punto del dibujo: la camara de la sala va a x3. Las medidas son las de las maquetas (`.claude/maquetas-dibujo/sala.py`, local) y las mismas de `objects/show/ShowStage`.
La musica, con `python tools/story_music.py raymond/show`."""
import math
import os
import re
import shutil
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import binary_dilation

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHARED = os.path.join(ROOT, 'assets', 'shared')
PLAT = os.path.join(SHARED, 'images', 'platform')
ART = os.path.join(ROOT, 'art', 'raymond', 'show')
CLEAN = os.path.join(ROOT, 'art', 'platform_source', 'hartflip')
KOOPAS = os.path.join(ROOT, 'art', 'platform_source', 'smw_publico', 'koopas.png')
STARS = os.path.join(ROOT, 'art', 'overworld_source', 'sprites', 'smw_objects')
OUT = os.path.join(SHARED, 'images', 'raymond', 'show')
MAP_OUT = os.path.join(SHARED, 'images', 'overworld', 'events')
SOUNDS = os.path.join(SHARED, 'sounds', 'raymond', 'show')
BUILD = os.path.join(ROOT, 'export', 'debug', 'windows', 'bin', 'assets', 'shared')
FFMPEG = 'C:/Program Files/Krita (x64)/bin/ffmpeg.exe'

W, H = 432, 300  # la vista son 427 x 240; lo de abajo es suelo, para cuando sube al hablar
FLOOR = 208  # fila del suelo
CX = 113  # el centro de la capsula
LID = FLOOR - 62  # su tapa
CROWD_TOP = 198 - 74
MOUTH = {'0': (62, 146), '1': (56, 143), 'dark': (-6, 158)}  # por donde le entra la cuerda a Buggy en cada postura; a oscuras se pierde por la izquierda
ROPE = [(238, 200, 104), (176, 120, 48), (96, 60, 28)]
# postura -> x, y, ancho y alto en la hoja limpia, sin el borde
# De pie todas menos `fall` y las tres de correr, que solo salen cuando se va (el, 28/12/2026: que no se viera tanto corriendo)
POSES = {'front': (296, 137, 16, 30), 'point': (161, 169, 16, 30), 'fall': (152, 136, 16, 32), 'gasp': (200, 233, 16, 30), 'wave': (152, 201, 16, 30), 'lift': (208, 513, 16, 30), 'burnt': (224, 232, 16, 31),
         'run0': (171, 137, 21, 30), 'run1': (195, 137, 21, 30), 'run2': (219, 137, 21, 30), 'idle': (8, 137, 16, 30)}
SUITS = ['', '_white', '_green', '_purple', '_blue']


def rgba(path):
    return Image.open(path).convert('RGBA')


def atlas(name):
    im, out = rgba(os.path.join(PLAT, name + '.png')), {}
    with open(os.path.join(PLAT, name + '.xml'), encoding='utf-8') as f:
        for m in re.finditer(r'<SubTexture ([^>]*)/>', f.read()):
            a = dict(re.findall(r'(\w+)="([^"]*)"', m.group(1)))
            x, y, w, h = (int(float(a[k])) for k in ('x', 'y', 'width', 'height'))
            out[a['name']] = im.crop((x, y, x + w, y + h))
    return out


def tint(im, dark, light):
    """la misma pieza con otra paleta, de oscuro a claro"""
    a = np.asarray(im).astype(float)
    k = a[..., :3].mean(2, keepdims=True)
    k = (k - k.min()) / max(1, k.max() - k.min())
    return Image.fromarray(np.dstack([np.array(dark) * (1 - k) + np.array(light) * k, a[..., 3]]).astype(np.uint8), 'RGBA')


def pack(folder, name, frames):
    """un atlas de una fila, con un px de aire"""
    width, height = sum(f.width + 2 for f in frames.values()), max(f.height for f in frames.values())
    sheet, x, lines = Image.new('RGBA', (width, height)), 0, []
    for key, f in frames.items():
        sheet.paste(f, (x, 0))
        lines.append('\t<SubTexture name="%s0000" x="%d" y="0" width="%d" height="%d"/>' % (key, x, f.width, f.height))
        x += f.width + 2
    save(sheet, folder, name)
    with open(os.path.join(folder, name + '.xml'), 'w', encoding='utf-8', newline='\n') as f:
        f.write('<?xml version="1.0" encoding="utf-8"?>\n<TextureAtlas imagePath="%s.png">\n%s\n</TextureAtlas>\n' % (name, '\n'.join(lines)))


def save(im, folder, name):
    im.save(os.path.join(folder, name + '.png'), optimize=True)


# ---------------------------------------------------------------- la sala
def hall():
    wall = tint(rgba(os.path.join(PLAT, 'backs', 'uprising.png')), (6, 6, 16), (78, 78, 112))
    sky = rgba(os.path.join(PLAT, 'backs', 'wl_sky.png'))
    tile = tint(rgba(os.path.join(PLAT, 'uprising.png')), (16, 16, 26), (172, 176, 196))
    back, front = Image.new('RGBA', (W, H), (4, 4, 10, 255)), Image.new('RGBA', (W, H))
    for x in range(0, W, sky.width):
        back.paste(sky.crop((0, 0, min(sky.width, W - x), min(sky.height, 240))), (x, 0))
    for x in range(0, W, 512):
        back.alpha_composite(wall.crop((0, 176 - 122, min(512, W - x), 176 - 122 + 240)), (x, 0))
    fade = np.zeros((26, W, 4), np.uint8)
    fade[..., 3] = np.linspace(0, 235, 26)[:, None]
    back.alpha_composite(Image.fromarray(fade, 'RGBA'), (0, CROWD_TOP - 26))
    d = ImageDraw.Draw(front)
    d.rectangle([0, 196, W, FLOOR], fill=(24, 22, 34, 255))
    d.line([0, 196, W, 196], fill=(92, 90, 112, 255))
    drape = rgba(os.path.join(ART, 'telon.png'))
    for x in range(-6, W, 33):
        front.paste(drape, (x, 13), drape)
    for x in range(0, W, 16):
        front.paste(tile.crop((16, 32, 32, 48)), (x, 0))
        front.paste(tile.crop((16, 0, 32, 16)), (x, FLOOR))
        for y in range(FLOOR + 16, H, 16):
            front.paste(tile.crop((16, 16, 32, 32)), (x, y))
    for j in range(2):  # la tarima de ellas: 9 x 2 bloques
        for i in range(9):
            c, r = 0 if i == 0 else 2 if i == 8 else 1, 0 if j == 0 else 2
            front.alpha_composite(tile.crop((c * 16, r * 16, c * 16 + 16, r * 16 + 16)), (299 + i * 16, 176 + j * 16))
    save(back, OUT, 'hall_back')
    save(front, OUT, 'hall_front')


def crowd():
    """el publico, una vez cada uno, en casillas de 20 x 32 con el cuerpo en el centro y los pies abajo (asi el espejo no lo mueve): toad_<color>_0 (de pie) y _1 (la uve), koopa_<color>_0 (agarrado a la
    valla, de frente) y _1 («Turning»). Y una fila de butacas de lado a lado"""
    toads, sheet, seat = rgba(os.path.join(ART, 'publico_toads.png')), np.asarray(Image.open(KOOPAS).convert('RGB')), rgba(os.path.join(ART, 'publico_butaca.png'))
    frames = {'seats': Image.new('RGBA', (22 * 21, seat.height))}
    for i in range(21):
        frames['seats'].paste(seat, (i * 22 + 2, 0))
    for i, color in enumerate('rgby'):
        for pose in (0, 1):
            frames['toad_%s_%d' % (color, pose)] = toads.crop((i * 20, pose * 32, i * 20 + 20, pose * 32 + 32))
    for color, col in (('r', 0), ('g', 1), ('y', 2), ('b', 3)):
        for pose, y in ((0, 80), (1, 176)):
            cut = sheet[y:y + 32, 32 + 96 * col:48 + 96 * col]
            on = (cut != cut[0, 0]).any(2)
            ys = np.nonzero(on.any(1))[0]
            im = Image.new('RGBA', (20, 32))
            im.paste(Image.fromarray(np.dstack([cut, on * 255]).astype(np.uint8), 'RGBA'), (2, 31 - ys.max()))
            frames['koopa_%s_%d' % (color, pose)] = im
    pack(OUT, 'crowd', frames)


def beams():
    """los focos: un cono de luz blanca que se tine en el juego"""
    yy, xx = np.mgrid[0:240, 0:W]
    for name, (x, y), (tx, ty) in (('left', (176, 40), (CX, 200)), ('right', (268, 40), (346, 176)), ('centre', (268, 40), (220, 200))):
        dx, dy = tx - x, ty - y
        n = math.hypot(dx, dy)
        along, side = ((xx - x) * dx + (yy - y) * dy) / n / n, np.abs((xx - x) * -dy + (yy - y) * dx) / n
        k = (side < 5 + 25 * along) * (along > 0) * (along < 1.05) * np.clip(1.15 - along * .85, 0, 1) * 110
        save(Image.fromarray(np.dstack([np.full((240, W, 3), 255), k]).astype(np.uint8), 'RGBA'), OUT, 'beam_' + name)


def bez(p, t):
    u = 1 - t
    return tuple(u ** 3 * p[0][i] + 3 * u * u * t * p[1][i] + 3 * u * t * t * p[2][i] + t ** 3 * p[3][i] for i in (0, 1))


def ropes(engine):
    """de la tapa de la capsula a la boca de Buggy, sin un solo hueco; `loose`, caida en el suelo. Con el motor de The Uprising encima, que es de donde sale"""
    ways = {k: [(CX, LID - 9), (CX - 4, LID - 34), (CX - 26, LID + 10), m] for k, m in MOUTH.items()}
    ways['loose'] = [(CX, LID - 9), (CX - 6, LID - 30), (CX - 30, LID + 10), (CX - 34, FLOOR - 2)]
    for name, p in ways.items():
        im = Image.new('RGBA', (160, 240))
        d = ImageDraw.Draw(im)
        for col, r in ((ROPE[2], 2.6), (ROPE[1], 1.7)):
            for i in range(161):
                x, y = bez(p, i / 160)
                d.ellipse([x - r, y - r, x + r, y + r], fill=col + (255,))
        for i in range(0, 160, 8):
            x, y = bez(p, i / 160)
            d.rectangle([x - 1, y - 1, x + 1, y], fill=ROPE[0] + (255,))
        im.alpha_composite(engine, (CX - engine.width // 2, LID + 3 - engine.height))
        save(im, OUT, 'rope_' + name)


def glass(bar):
    """el tubo: lo oscuro de dentro (sin el, el publico de detras se come a BF) y, delante, el cristal con sus dos tapas"""
    inside = Image.new('RGBA', (44, 50), (22, 24, 54, 255))
    t = Image.new('RGBA', (44, 50), (150, 215, 255, 70))
    d = ImageDraw.Draw(t)
    d.rectangle([0, 0, 43, 49], outline=(220, 245, 255, 230))
    d.line([5, 5, 5, 42], fill=(255, 255, 255, 170), width=2)
    d.line([9, 5, 9, 31], fill=(255, 255, 255, 110))
    tube = Image.new('RGBA', (bar.width, 62))
    tube.alpha_composite(t, (bar.width // 2 - 22, 6))
    tube.alpha_composite(bar, (0, 0))
    tube.alpha_composite(bar, (0, 62 - bar.height))
    return inside, tube


def lamp():
    im = Image.new('RGBA', (13, 32))
    d = ImageDraw.Draw(im)
    d.line([6, 0, 6, 22], fill=(120, 120, 136, 255), width=3)
    d.line([6, 0, 6, 22], fill=(210, 210, 220, 255))
    d.ellipse([1, 20, 11, 30], fill=(230, 230, 238, 255), outline=(20, 20, 30, 255))
    return im


def shard(points):
    im = Image.new('RGBA', (7, 7))
    ImageDraw.Draw(im).polygon(points, fill=(190, 230, 255, 220))
    return im


# ---------------------------------------------------------------- ellas
def marisad():
    for suit in SUITS:
        sheet = np.asarray(rgba(os.path.join(CLEAN, 'marisad%s.png' % suit)))
        frames = {}
        for name, (x, y, w, h) in POSES.items():
            p = sheet[y - 1:y + h + 1, x - 1:x + w + 1].copy()
            on = p[..., 3] > 0
            seed = np.zeros_like(on)
            seed[1:-1, 1:-1] = on[1:-1, 1:-1]
            p[~(on & binary_dilation(seed, np.ones((3, 3))))] = 0
            im = Image.fromarray(p)
            frames[name] = im.crop(im.getbbox())
        pack(OUT, 'marisad' + suit, frames)
        save(rgba(os.path.join(CLEAN, 'mapa_marisad%s.png' % suit)), MAP_OUT, 'marisad_map' + suit)


# ---------------------------------------------------------------- los ruidos
def sounds():
    os.makedirs(SOUNDS, exist_ok=True)
    rate = 44100
    rnd = np.random.default_rng(14)
    clap = np.zeros(int(rate * 2.2))
    for _ in range(260):  # muchas palmas sueltas, que van a menos
        at = int(rnd.beta(1.3, 2.4) * rate * 1.9)
        n = int(rate * rnd.uniform(.018, .04))
        tone = np.cumsum(rnd.normal(size=n)) * .05 + rnd.normal(size=n)
        t = np.arange(n) / rate
        tone = tone * np.sin(2 * math.pi * rnd.uniform(900, 1900) * t + rnd.uniform(0, 6)) * np.exp(-t * rnd.uniform(110, 220))
        clap[at:at + n] += tone * rnd.uniform(.25, 1)
    t = np.arange(int(rate * .34)) / rate
    pitch = 330 * np.exp(-t * 7) + 70 + 60 * np.sin(2 * math.pi * 11 * t)
    gulp = np.sin(2 * math.pi * np.cumsum(pitch) / rate) * np.minimum(1, t / .015) * np.exp(-t * 7)
    for name, wave, top in (('clap', clap, .55), ('gulp', gulp, .8)):
        data = (wave / np.abs(wave).max() * top * 32767).astype('<i2').tobytes()
        subprocess.run([FFMPEG, '-hide_banner', '-loglevel', 'error', '-y', '-f', 's16le', '-ar', str(rate), '-ac', '1', '-i', '-', '-ac', '2', '-c:a', 'vorbis', '-strict', '-2', '-b:a', '128k',
                        os.path.join(SOUNDS, name + '.ogg')], input=data, check=True)


def main():
    os.makedirs(OUT, exist_ok=True)
    things, bf = atlas('things'), atlas('bf')
    engine = things['engine0000'].crop((0, 0, things['engine0000'].width, 15))
    engine = engine.crop(engine.getbbox())
    bar = things['grey_30000']
    hall()
    crowd()
    beams()
    ropes(engine)
    inside, tube = glass(bar)
    pieces = {}
    for look, tag in (('sano', 's'), ('podrido', 'p')):
        for i in range(3):
            pieces['buggy_%s%d' % (tag, i)] = rgba(os.path.join(ART, 'buggy_%s_%d.png' % (look, i)))
    for name in ('Hiiya', 'Oh', 'Victory', 'Front', 'Duck', 'Idle'):
        pieces['bf_' + name.lower()] = bf['Mario%s0000' % name]
    for name in ('front', 'idle', 'back', 'up'):
        pieces['raymond_' + name] = rgba(os.path.join(ART, 'raymond_%s.png' % name))
    burnt = rgba(os.path.join(CLEAN, 'raymond.png')).crop((223, 233, 241, 264))  # quemada, de su hoja: va con la de MariSAD cuando revienta la capsula
    pieces['raymond_burnt'] = burnt.crop(burnt.getbbox())
    for i in range(1, 5):
        pieces['star%d' % i] = rgba(os.path.join(STARS, 'starman_%d.png' % i))
    pieces.update(inside=inside, tube=tube, bar=bar, lamp=lamp(), shard1=shard([(0, 0), (4, 2), (1, 5)]), shard2=shard([(0, 1), (6, 0), (3, 6)]), shard3=shard([(1, 0), (3, 2), (0, 3)]))
    pack(OUT, 'pieces', pieces)
    marisad()
    if '--sin-sonidos' not in sys.argv:
        sounds()
    if os.path.isdir(BUILD):
        for folder in (OUT, MAP_OUT, SOUNDS):
            dest = os.path.join(BUILD, os.path.relpath(folder, SHARED))
            os.makedirs(dest, exist_ok=True)
            for f in os.listdir(folder):
                if folder != MAP_OUT or f.startswith('marisad_map'):
                    shutil.copyfile(os.path.join(folder, f), os.path.join(dest, f))
    print('hecho en', os.path.relpath(OUT, ROOT), len(os.listdir(OUT)), 'archivos;', {k: v.size for k, v in pieces.items()})


if __name__ == '__main__':
    main()
