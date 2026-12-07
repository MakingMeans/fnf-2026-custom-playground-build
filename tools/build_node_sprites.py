"""Sprites de nodo sacados de los tiles de nivel de Super Mario World (og_mario/level_tiles 16x16 y level_blocks
32x32), cada uno en su propio atlas como los de Mario's Madness (overworld/castle, star, pipe...), para elegirlos
como aspecto de un nodo en el editor.

Uso:  python tools/build_node_sprites.py
Escribe assets/shared/images/overworld/nodes/<nombre>.png/.xml y los copia a las builds (export/*/.../bin).
Cada animacion es "<anim>0000", "<anim>0001"...: el nodo usa `anim` y, si tiene, `animDone` al superarlo
(castillos y fortalezas derrumbados, interruptores pulsados, puerta abierta). Ojo con los prefijos: una animacion
no puede empezar como otra ("yellow" y "yellow_pressed" chocarian), por eso las pulsadas son "pressed_<color>".
"""
import os
import shutil
import xml.etree.ElementTree as ET

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IMAGES = os.path.join(ROOT, 'assets', 'shared', 'images', 'overworld')
OUT = os.path.join(IMAGES, 'nodes')

# nombre -> {animacion: [(atlas, tile), ...]}; 'T' = level_tiles (16x16), 'B' = level_blocks (32x32)
NODES = {
    'smw_yoshi_house': {'idle': [('T', 7)]},                       # la casa de Yoshi azul (punto de partida)
    'smw_house': {'idle': [('T', 42)]},                            # la casa marron (como la del Top Secret Area)
    # smw_castle (torre con cartel) y smw_bowser_castle se componen de varios tiles: ver build_castles()
    # la fortaleza (tile 8) no va aqui: es el mismo dibujo que overworld/castle (el castillo del mapa de Mario's Madness,
    # derrumbado = bandera), que es el unico castillo pequeno (el usuario los unifico el 05/12/2026)
    'smw_switch': {                                                # palacios de los interruptores; superado, pulsado
        'yellow': [('T', 68)], 'pressed_yellow': [('T', 69)],
        'green': [('T', 77)], 'pressed_green': [('T', 78)],
        'red': [('T', 86)], 'pressed_red': [('T', 87)],
        'blue': [('T', 75)], 'pressed_blue': [('T', 76)],
    },
    'smw_star': {'idle': [('T', 6), ('T', 40), ('T', 48), ('T', 40)]},   # estrella que brilla
    'smw_pipe': {'idle': [('T', 24)]},
    'smw_door': {'closed': [('T', 57)], 'open': [('T', 58)]},     # puerta azul (cerrada / abierta)
    'smw_dirt_level': {                                            # nivel en un hoyo de tierra (Vanilla Dome)
        'yellow': [('T', 4), ('T', 20), ('T', 38), ('T', 59)],
        'red': [('T', 5), ('T', 21), ('T', 39), ('T', 60)],
    },
}


def load_atlas(name):
    base = os.path.join(IMAGES, 'og_mario', name)
    img = Image.open(base + '.png').convert('RGBA')
    tiles = {}
    for sub in ET.parse(base + '.xml').getroot().iter('SubTexture'):
        x, y, w, h = (int(sub.get(k)) for k in ('x', 'y', 'width', 'height'))
        tiles[int(sub.get('name')[-4:])] = img.crop((x, y, x + w, y + h))
    return tiles


def write_atlas(name, frames):
    """Atlas Sparrow en fila: frames = [(nombre, imagen)], todas del mismo tamano."""
    fw, fh = frames[0][1].size
    atlas = Image.new('RGBA', (fw * len(frames), fh), (0, 0, 0, 0))
    xml = ['<?xml version="1.0" encoding="utf-8"?>', '<TextureAtlas imagePath="%s.png">' % name]
    for i, (frame_name, img) in enumerate(frames):
        atlas.paste(img, (i * fw, 0))
        xml.append('\t<SubTexture name="%s" x="%d" y="0" width="%d" height="%d"/>' % (frame_name, i * fw, fw, fh))
    xml.append('</TextureAtlas>')
    atlas.save(os.path.join(OUT, name + '.png'))
    with open(os.path.join(OUT, name + '.xml'), 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(xml) + '\n')


# ------------------------------------------------------------------ castillos compuestos (17/11/2026)
# En SMW un castillo del mapa no es un tile: es la torre gris (dos tiles: almenas + cuerpo con la base verde) con su
# cartel de numero al lado, y el de Bowser es un decorado de 5x4 tiles con el cartel BOWSER encima. Se componen en un
# solo fotograma. El punto donde se pone BF (el nodo) no es el centro del dibujo: va en OverworldState.NODE_ANCHORS.
SIGN_TILES = {1: 72, 2: 82, 3: 83, 4: 73, 5: 74, 6: 84, 7: 85}
# SMW no trae carteles del 8 ni del 9 (07/12/2026, mundos 8 y 9): se dibujan sobre el del 3 con el mismo trazo (cifras de
# 8x7 en las columnas 4-11 y filas 4-10 del tile, en el negro del cartel)
DRAWN_DIGITS = {
    8: ['.XXXXXX.', 'XXX..XXX', 'XXX..XXX', '.XXXXXX.', 'XXX..XXX', 'XXX..XXX', '.XXXXXX.'],
    9: ['.XXXXXX.', 'XXX..XXX', 'XXX..XXX', '.XXXXXXX', '.....XXX', '.....XXX', '.XXXXXX.'],
}
SIGN_NUMBERS = sorted(SIGN_TILES) + sorted(DRAWN_DIGITS)


def sign_tile(tiles, sign):
    if sign in SIGN_TILES:
        return tiles[SIGN_TILES[sign]]
    img = tiles[SIGN_TILES[3]].copy()
    px = img.load()
    ink, board = px[4, 4], px[4, 3]  # el negro de la cifra y el blanco del cartel
    for row, line in enumerate(DRAWN_DIGITS[sign]):
        for col, ch in enumerate(line):
            px[4 + col, 4 + row] = ink if ch == 'X' else board
    return img
TOWER_W, SIGN_GAP = 16, 2
CASTLE_W, CASTLE_H = 16 * 2 + SIGN_GAP * 2 + TOWER_W, 32     # cartel | hueco | torre | hueco | cartel (52x32)
TOWER_X = 16 + SIGN_GAP                                         # la torre siempre en el centro: x 18..34


def koopa_castle(tiles, sign=None, left=False, dead=False):
    """Torre de castillo de SMW (tiles 23 + 41; derrumbada = 49) con el cartel `sign` (1..9) a la derecha o a la
    izquierda. El cartel va con su parte de arriba a la altura de la del tile de las almenas (8 px por encima de lo
    que se ve de la torre), como en el mapa de SMW."""
    img = Image.new('RGBA', (CASTLE_W, CASTLE_H), (0, 0, 0, 0))
    if dead:
        img.alpha_composite(tiles[49], (TOWER_X, 16))
    else:
        img.alpha_composite(tiles[23], (TOWER_X, 0))
        img.alpha_composite(tiles[41], (TOWER_X, 16))
    if sign is not None:
        img.alpha_composite(sign_tile(tiles, sign), (0 if left else TOWER_X + TOWER_W + SIGN_GAP, 0))
    return img


SHEET = os.path.join(ROOT, 'art', 'overworld_source', 'smw_level_tiles.png')
# el castillo de Bowser en la hoja original: tiles de 16 px con separadores de 1 px; la primera columna es de 8 px
BOWSER_COLS = [(0, 8), (9, 16), (26, 16), (43, 16), (60, 16)]   # (x relativa al origen, ancho) -> destino 0, 8, 24...
BOWSER_TOP = (161, 0)                                            # filas 0-1: las torres
BOWSER_BOTTOMS = [(161, 34), (161, 68), (161, 102), (246, 0), (246, 34), (246, 68), (246, 102)]   # filas 2-3 (lava)

FONT5 = {
    'B': ['11110', '10001', '11110', '10001', '11110'],
    'O': ['01110', '10001', '10001', '10001', '01110'],
    'W': ['10001', '10001', '10101', '10101', '01010'],
    'S': ['01111', '10000', '01110', '00001', '11110'],
    'E': ['11111', '10000', '11110', '10000', '11111'],
    'R': ['11110', '10001', '11110', '10010', '10001'],
}


def sheet_rows(sheet, ox, oy, rows):
    """Junta `rows` filas de 16 px de la hoja desde (ox, oy) quitando los separadores; 72 px de ancho."""
    img = Image.new('RGBA', (72, 16 * rows), (0, 0, 0, 0))
    dest_x = 0
    for cx, w in BOWSER_COLS:
        for r in range(rows):
            img.alpha_composite(sheet.crop((ox + cx, oy + 17 * r, ox + cx + w, oy + 17 * r + 16)), (dest_x, 16 * r))
        dest_x += w
    return img


def bowser_sign():
    """El cartel luminoso BOWSER (no esta en las hojas): letras verdes de 5x5 en un tablero oscuro con bombillas."""
    text = 'BOWSER'
    w = len(text) * 6 - 1 + 4
    img = Image.new('RGBA', (w, 9), (0, 0, 0, 0))
    px = img.load()
    for x in range(w):
        for y in range(9):
            px[x, y] = (16, 24, 56, 255)
        bulb = (248, 248, 248, 255) if x % 4 == 1 else ((96, 144, 248, 255) if x % 2 == 1 else (16, 24, 56, 255))
        px[x, 0] = bulb
        px[x, 8] = bulb
    for i, ch in enumerate(text):
        for row, bits in enumerate(FONT5[ch]):
            for col, bit in enumerate(bits):
                if bit == '1':
                    px[2 + i * 6 + col, 2 + row] = (80, 208, 64, 255) if row < 3 else (40, 152, 40, 255)
    return img


def bowser_frames():
    sheet = Image.open(SHEET).convert('RGBA')
    bg = sheet.getpixel((0, 0))
    data = [(0, 0, 0, 0) if p == bg else p for p in sheet.getdata()]
    sheet.putdata(data)
    top = sheet_rows(sheet, BOWSER_TOP[0], BOWSER_TOP[1], 2)
    bottoms = []
    for ox, oy in BOWSER_BOTTOMS:
        b = sheet_rows(sheet, ox, oy, 2)
        if not any(b.tobytes() == other.tobytes() for other in bottoms):
            bottoms.append(b)
    sign = bowser_sign()
    plain, signed = [], []
    for b in bottoms:
        img = Image.new('RGBA', (72, 64), (0, 0, 0, 0))
        img.alpha_composite(top, (0, 0))
        img.alpha_composite(b, (0, 32))
        plain.append(img)
        withsign = img.copy()
        withsign.alpha_composite(sign, (22, 26))
        signed.append(withsign)
    return signed, plain


def build_castles(tiles):
    frames = [('plain0000', koopa_castle(tiles)), ('dead_plain0000', koopa_castle(tiles, dead=True))]
    for n in SIGN_NUMBERS:
        frames.append(('r%d0000' % n, koopa_castle(tiles, n)))
        frames.append(('l%d0000' % n, koopa_castle(tiles, n, left=True)))
        frames.append(('dead_r%d0000' % n, koopa_castle(tiles, n, dead=True)))
        frames.append(('dead_l%d0000' % n, koopa_castle(tiles, n, left=True, dead=True)))
    write_atlas('smw_castle', frames)
    print('-> overworld/nodes/smw_castle (plain, r1..r9, l1..l9 y sus dead_*)')
    signed, plain = bowser_frames()
    frames = [('idle%04d' % i, img) for i, img in enumerate(signed)] + [('nosign%04d' % i, img) for i, img in enumerate(plain)]
    write_atlas('smw_bowser_castle', frames)
    print('-> overworld/nodes/smw_bowser_castle (idle con cartel, nosign; %d fotogramas de lava)' % len(signed))


def main():
    sources = {'T': load_atlas('level_tiles'), 'B': load_atlas('level_blocks')}
    os.makedirs(OUT, exist_ok=True)
    for stale in ('smw_boss_castle',):   # sustituido por el castillo de Bowser completo
        for ext in ('.png', '.xml'):
            if os.path.exists(os.path.join(OUT, stale + ext)):
                os.remove(os.path.join(OUT, stale + ext))
    build_castles(sources['T'])
    for name, anims in NODES.items():
        names = list(anims)
        for a in names:
            clash = [b for b in names if b != a and b.startswith(a)]
            if clash:
                raise SystemExit('%s: la animacion "%s" es prefijo de %s' % (name, a, clash))
        frames = [('%s%04d' % (anim, i), sources[kind][tile]) for anim, tiles in anims.items() for i, (kind, tile) in enumerate(tiles)]
        write_atlas(name, frames)
        print('-> overworld/nodes/%s (%s)' % (name, ', '.join(names)))
    for kind in ('debug', 'release'):
        build = os.path.join(ROOT, 'export', kind, 'windows', 'bin', 'assets', 'shared', 'images', 'overworld')
        if os.path.isdir(build):
            dest = os.path.join(build, 'nodes')
            if os.path.isdir(dest):
                shutil.rmtree(dest)
            shutil.copytree(OUT, dest)


if __name__ == '__main__':
    main()
