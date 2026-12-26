"""Baldosas de los niveles de plataformas (docs/specs/platforming.md), sacadas de los tilesets de SMW que paso el usuario
(art/platform_source/, 25/12/2026). Cada tema sale como una imagen de 96x48:
  - 0..47: el suelo SOLIDO, un cuadro de 48x48 (seis por seis trozos de 8 px: esquinas, bordes y relleno), con borde grueso por los cuatro lados;
  - 48..63: sus cuatro esquinas interiores (donde un escalon se une a otro), en trozos de 8;
  - 64..95: la colina ATRAVESABLE de los temas de tierra (32x32: borde solo arriba y una linea fina a los lados). Los demas temas la dejan vacia.
Regla (26/12/2026): borde grueso, choca; linea fina, se cruza.

    python tools/build_platform_tiles.py
"""
import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, 'art', 'platform_source')
OUT = os.path.join(ROOT, 'assets', 'shared', 'images', 'platform')
_cache = {}

def sheet(name):
    if name not in _cache:
        im = Image.open(os.path.join(SRC, name + '.png')).convert('RGBA')
        px = im.load(); paper = px[0, 0]
        for y in range(im.height):
            for x in range(im.width):
                r, g, b, a = px[x, y]
                if px[x, y] == paper or r > 235 and b > 235 and g < 10: px[x, y] = (0, 0, 0, 0)
        _cache[name] = im
    return _cache[name]

def cut(name, x, y, w, h): return sheet(name).crop((x, y, x + w, y + h))

def closed(top, mid):
    """Un cuadro que solo trae la parte de arriba y el relleno: se cierra por abajo con una linea negra."""
    im = Image.new('RGBA', (48, 48)); im.paste(top, (0, 0)); im.paste(mid, (0, 16)); im.paste(mid, (0, 32))
    ImageDraw.Draw(im).line((0, 47, 47, 47), fill=(0, 0, 0, 255)); return im

def ground(col, row):
    """El suelo solido de los temas de tierra: la pieza de 48 de ancho con sus dos lados, y la de abajo (con las esquinas redondeadas)."""
    x, y = col * 272, row * 360
    im = Image.new('RGBA', (48, 48))
    im.paste(cut('smw_ground', x + 16, y + 24, 48, 32), (0, 0))
    im.paste(cut('smw_ground', x + 224, y + 184, 48, 16), (0, 32))
    return im

def hill(col, row): return cut('smw_ground', 72 + col * 272, 24 + row * 360, 32, 32)

def corners(solid):
    """Las esquinas interiores, a inglete con los bordes del propio cuadro: arriba izquierda, arriba derecha, abajo izquierda y abajo derecha."""
    top, bottom = solid.crop((16, 0, 24, 8)).load(), solid.crop((16, 40, 24, 48)).load()
    left, right = solid.crop((0, 16, 8, 24)).load(), solid.crop((40, 16, 48, 24)).load()
    out = Image.new('RGBA', (16, 16)); px = out.load()
    for dy in range(8):
        for dx in range(8):
            px[dx, dy] = top[dx, dy] if dy >= dx else left[dx, dy]
            px[8 + dx, dy] = top[dx, dy] if dy >= 7 - dx else right[dx, dy]
            px[dx, 8 + dy] = bottom[dx, dy] if 7 - dy >= dx else left[dx, dy]
            px[8 + dx, 8 + dy] = bottom[dx, dy] if 7 - dy >= 7 - dx else right[dx, dy]
    return out

def underground(col, row): return cut('smw_underground', 8 + col * 272, 24 + row * 304, 48, 48)
def castle(col, row): return cut('smw_castle', 8 + col * 120, 200 + row * 416, 48, 48)
def forest(): return closed(cut('smw_forest', 200, 96, 48, 16), cut('smw_forest', 200, 112, 48, 16))

def stripes(table=None):
    im = cut('smw_switch_palace', 232, 304, 48, 48); px = im.load()
    for y in range(48):
        for x in range(48):
            if px[x, y][:3] == (255, 128, 255): px[x, y] = (0, 0, 0, 0)
    return recolor(im, table) if table else im

def ghost():
    top = cut('smw_ghost_house', 128, 80, 48, 16); mid = Image.new('RGBA', (48, 16)); brick = cut('smw_ghost_house', 224, 80, 32, 16)
    mid.paste(brick, (0, 0)); mid.paste(brick.crop((1, 0, 17, 16)), (32, 0))
    im = closed(top, mid); d = ImageDraw.Draw(im); d.rectangle((0, 0, 1, 47), fill=(0, 0, 0, 255)); d.rectangle((46, 0, 47, 47), fill=(0, 0, 0, 255)); return im

def clouds():
    im = Image.new('RGBA', (48, 48), (232, 240, 248, 255))
    for j in range(3):
        for i in range(3):
            if (i, j) != (1, 2): im.paste(cut('smw_clouds', 160 + i * 24, 8 + j * 24, 16, 16), (i * 16, j * 16))
    im.paste(im.crop((16, 0, 32, 16)).transpose(Image.FLIP_TOP_BOTTOM), (16, 32)); return im

def recolor(im, table):
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            c = '%02X%02X%02X' % px[x, y][:3]
            if px[x, y][3] and c in table: px[x, y] = tuple(int(table[c][i:i + 2], 16) for i in (0, 2, 4)) + (255,)
    return im

# tema -> suelo. Los ocho interruptores llevan el terreno de su mundo; los cuatro castillos, uno propio.
THEMES = {
    'w1': lambda: ground(0, 0), 'w2': lambda: ground(0, 1), 'w4': lambda: castle(2, 0), 'w5': lambda: castle(1, 0),
    'w8': lambda: underground(0, 2), 'w9': lambda: underground(0, 1), 'w10': lambda: ground(2, 0), 'wl': lambda: stripes(BLACK),
    'uprising': lambda: castle(0, 0), 'cataclysm': lambda: underground(2, 1), 'chaos': lambda: ground(2, 1), 'hakurei': ghost,
}
HILLS = {'w1': (0, 0), 'w2': (0, 1), 'w10': (2, 0), 'chaos': (2, 1)}
BLACK = {'E8F0F8': 'B8B8C8', '8080C8': '3C3C4C', '6868B0': '2C2C3A', '484888': '1C1C28'}

if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    for name, make in THEMES.items():
        solid = make()
        out = Image.new('RGBA', (96, 48)); out.paste(solid, (0, 0)); out.paste(corners(solid), (48, 0))
        if name in HILLS: out.paste(hill(*HILLS[name]), (64, 0))
        out.save(os.path.join(OUT, name + '.png'))
    print('temas:', len(THEMES))
