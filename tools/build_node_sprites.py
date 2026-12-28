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
# las cifras de los carteles de dos, como las del 19 de la captura del usuario (13/12/2026): de 6x7 con trazo de 2 px, y
# el 1, de 3 de ancho
NARROW_DIGITS = {
    0: ['.XXXX.', 'XX..XX', 'XX..XX', 'XX..XX', 'XX..XX', 'XX..XX', '.XXXX.'],
    1: ['.XX', 'XXX', '.XX', '.XX', '.XX', '.XX', '.XX'],
    2: ['XXXXX.', '....XX', '....XX', '.XXXX.', 'XX....', 'XX....', 'XXXXXX'],
    3: ['XXXXX.', '....XX', '....XX', '.XXXX.', '....XX', '....XX', 'XXXXX.'],
    4: ['XX..XX', 'XX..XX', 'XX..XX', 'XXXXXX', '....XX', '....XX', '....XX'],
    5: ['XXXXXX', 'XX....', 'XX....', 'XXXXX.', '....XX', '....XX', 'XXXXX.'],
    6: ['.XXXX.', 'XX....', 'XX....', 'XXXXX.', 'XX..XX', 'XX..XX', '.XXXX.'],
    7: ['XXXXXX', '....XX', '...XX.', '...XX.', '..XX..', '..XX..', '..XX..'],
    8: ['.XXXX.', 'XX..XX', 'XX..XX', '.XXXX.', 'XX..XX', 'XX..XX', '.XXXX.'],
    9: ['.XXXX.', 'XX..XX', 'XX..XX', '.XXXXX', '....XX', '....XX', '.XXXX.'],
}
# los castillos con cartel (W1 a W14): cual lleva y como se llama en las animaciones ("r7", "l_12"...). Los de dos cifras
# llevan "_": una animacion "r10" empezaria como la "r1"
CASTLE_SIGNS = [(n, str(n) if n < 10 else '_%d' % n) for n in range(1, 15)]
# cuanto baja el cartel en algunos mundos (px), donde lo marco el usuario (13/12/2026)
SIGN_DROP = {4: 6, 5: 7, 8: 5, 9: 7, 10: 7, 11: 8, 14: 7}


def two_digits(number):
    """Las 7 filas de un numero de dos cifras, con 1 px entre ellas."""
    tens, ones = NARROW_DIGITS[number // 10], NARROW_DIGITS[number % 10]
    return [a + '.' + b for a, b in zip(tens, ones)]


def sign_tile(tiles, sign):
    """El cartel de un mundo: los de SMW (1 a 7), los dibujados con su trazo (8 y 9) y los de dos cifras."""
    if sign in SIGN_TILES:
        return tiles[SIGN_TILES[sign]]
    img = tiles[SIGN_TILES[3]].copy()
    px = img.load()
    ink, board = px[4, 4], px[4, 3]  # el negro de la cifra y el blanco del cartel
    rows = DRAWN_DIGITS.get(sign) or two_digits(sign)
    left = 1 + (14 - len(rows[0])) // 2  # centrado en el tablero (columnas 1 a 14)
    for row in range(7):
        for x in range(2, 14):  # borra el 3
            px[x, 4 + row] = board
        for col, ch in enumerate(rows[row]):
            if ch == 'X':
                px[left + col, 4 + row] = ink
    return img
TOWER_W, SIGN_GAP = 16, 2
CASTLE_W, CASTLE_H = 16 * 2 + SIGN_GAP * 2 + TOWER_W, 32     # cartel | hueco | torre | hueco | cartel (52x32)
TOWER_X = 16 + SIGN_GAP                                         # la torre siempre en el centro: x 18..34


def koopa_castle(tiles, sign=None, left=False, dead=False):
    """Torre de castillo de SMW (tiles 23 + 41; derrumbada = 49) con el cartel `sign` (CASTLE_SIGNS) a la derecha o a la
    izquierda. El cartel va con su parte de arriba a la altura de la del tile de las almenas (8 px por encima de lo
    que se ve de la torre), como en el mapa de SMW, o mas abajo si lo dice SIGN_DROP."""
    img = Image.new('RGBA', (CASTLE_W, CASTLE_H), (0, 0, 0, 0))
    if dead:
        img.alpha_composite(tiles[49], (TOWER_X, 16))
    else:
        img.alpha_composite(tiles[23], (TOWER_X, 0))
        img.alpha_composite(tiles[41], (TOWER_X, 16))
    if sign is not None:
        img.alpha_composite(sign_tile(tiles, sign), (0 if left else TOWER_X + TOWER_W + SIGN_GAP, SIGN_DROP.get(sign, 0)))
    return img


SHEET = os.path.join(ROOT, 'art', 'overworld_source', 'smw_level_tiles.png')
# la tuberia verde de siempre con otros colores: los dos tonos del verde y los que los sustituyen
PIPES = {
    'smw_pipe_dark': ((48, 136, 64), (8, 72, 32)),        # verde oscuro: de W7 a W10
    'smw_pipe_purple': ((192, 112, 240), (112, 40, 176)),  # morada: entre W5 y W2X
    'smw_pipe_ice': ((152, 216, 248), (64, 136, 208)),     # azul hielo: entre W11 y W1X
    'smw_pipe_gold': ((248, 216, 72), (208, 144, 16)),     # dorada: entre el Lost World y W3X
    'smw_pipe_orange': ((248, 160, 56), (208, 80, 8)),     # naranja: entre W4 y W1X, por donde se nada a W8 (27/12/2026)
}
PIPE_GREENS = ((140, 214, 0), (16, 148, 0))
# los interruptores que no trae SMW (13/12/2026, a peticion del usuario; con los cuatro de SMW, ocho): el amarillo con otro
# color de cupula. El negro es un gris muy oscuro, para que se distinga del contorno
SWITCH_YELLOW = (248, 216, 0)
SWITCHES = {'orange': (248, 136, 24), 'purple': (168, 80, 232), 'brown': (152, 92, 48), 'black': (64, 64, 76)}
# el castillo de Bowser en la hoja original: tiles de 16 px con separadores de 1 px; la primera columna es de 8 px
BOWSER_COLS = [(0, 8), (9, 16), (26, 16), (43, 16), (60, 16)]   # (x relativa al origen, ancho) -> destino 0, 8, 24...
BOWSER_TOP = (161, 0)                                            # filas 0-1: las torres
BOWSER_BOTTOMS = [(161, 34), (161, 68), (161, 102), (246, 0), (246, 34), (246, 68), (246, 102)]   # filas 2-3 (lava)

# las setas azules de W3X, como en la captura del usuario (13/12/2026): k contorno, b/l/d azul normal, claro y oscuro, w tallo
MUSHROOMS = [
    '...kkkk.........',
    '..klbbbk........',
    '.klbbbbdk.......',
    '.kkkkkkkkkkkk...',
    '...kwwk.kllbbk..',
    '...kwwkkllbbbbk.',
    '...kkkkklbbbbbdk',
    '..kllbbkbbbbbddk',
    '.kllbbbbkkkkkkkk',
    'kllbbbbbbkkwwk..',
    'klbbbbbbdkkwwk..',
    'kbbbbbbddkkwwk..',
    'kkkkkkkkkkkkkk..',
    '..kwwwwk........',
    '..kwwwwk........',
    '..kkkkkk........',
]
MUSHROOM_INK = {'k': (13, 12, 13), 'b': (0, 148, 232), 'l': (136, 224, 255), 'd': (0, 88, 160), 'w': (240, 232, 216)}

LOST_CASTLE = (56, 32, 72, 56)                                   # la torre suelta de la derecha: el castillo del Lost World y de W2X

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


def dark_castle(img):
    """El castillo de Bowser de W14 (13/12/2026): de piedra gris, con las ventanas encendidas, sin la lava del pie ni el
    cartel. Los dos trozos de madera (la puerta y la tabla de la derecha) se quedan de su color."""
    out = img.copy()
    src, px = img.load(), out.load()
    stone = {(192, 152, 120): (80, 80, 80), (240, 200, 168): (128, 128, 120), (120, 80, 48): (48, 48, 48)}
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = src[x, y]
            door = 24 <= x < 40 and y >= 48
            plank = 49 <= x <= 56 and 41 <= y <= 47
            if a == 0 or (y >= 48 and not door and x < 54):
                px[x, y] = (0, 0, 0, 0)
            elif door or plank:
                continue
            elif (r, g, b) in stone:
                px[x, y] = stone[(r, g, b)] + (a,)
            elif r > 200 and g > 170 and b < 140:
                px[x, y] = (248, 232, 88, a)
            elif r > 150 and g < 130 and b < 90:
                px[x, y] = (0, 0, 0, 0)
            elif g > r + 40 and g > b + 40:
                px[x, y] = (80, 80, 80, a)
    return out


def switch_frames(tiles):
    """Los interruptores nuevos, sueltos y pulsados."""
    frames = []
    for name, color in SWITCHES.items():
        for anim, (_, tile) in ((name, NODES['smw_switch']['yellow'][0]), ('pressed_' + name, NODES['smw_switch']['pressed_yellow'][0])):
            img = tiles[tile].copy()
            for y in range(img.height):
                for x in range(img.width):
                    if img.getpixel((x, y))[:3] == SWITCH_YELLOW:
                        img.putpixel((x, y), color + (255,))
            frames.append((anim + '0000', img))
    return frames


def build_castles(tiles):
    frames = [('plain0000', koopa_castle(tiles)), ('dead_plain0000', koopa_castle(tiles, dead=True))]
    for sign, name in CASTLE_SIGNS:
        frames.append(('r%s0000' % name, koopa_castle(tiles, sign)))
        frames.append(('l%s0000' % name, koopa_castle(tiles, sign, left=True)))
        frames.append(('dead_r%s0000' % name, koopa_castle(tiles, sign, dead=True)))
        frames.append(('dead_l%s0000' % name, koopa_castle(tiles, sign, left=True, dead=True)))
    write_atlas('smw_castle', frames)
    print('-> overworld/nodes/smw_castle (plain y, con r o l delante, %s, y sus dead_*)' % ', '.join(n for _, n in CASTLE_SIGNS))
    signed, plain = bowser_frames()
    frames = [('idle%04d' % i, img) for i, img in enumerate(signed)] + [('nosign%04d' % i, img) for i, img in enumerate(plain)]
    write_atlas('smw_bowser_castle', frames)
    print('-> overworld/nodes/smw_bowser_castle (idle con cartel, nosign; %d fotogramas de lava)' % len(signed))
    write_atlas('smw_bowser_castle_dark', [('idle0000', dark_castle(plain[0]))])
    write_atlas('smw_sign', [('n%02d0000' % n, sign_tile(tiles, n)) for n in range(1, 15)])
    mushrooms = Image.new('RGBA', (16, 16), (0, 0, 0, 0))
    for y, row in enumerate(MUSHROOMS):
        for x, ink in enumerate(row):
            if ink != '.':
                mushrooms.putpixel((x, y), MUSHROOM_INK[ink] + (255,))
    write_atlas('smw_mushrooms', [('idle0000', mushrooms)])
    print('-> overworld/nodes/smw_mushrooms (W3X)')
    write_atlas('smw_lost_castle', [('idle0000', plain[0].crop(LOST_CASTLE))])
    print('-> overworld/nodes/smw_bowser_castle_dark (W14), smw_lost_castle y smw_sign (n01..n14, los carteles de W0)')
    for name, colors in PIPES.items():
        pipe = Image.open(os.path.join(IMAGES, 'pipe.png')).convert('RGBA').crop((0, 0, 20, 20))
        for y in range(20):
            for x in range(20):
                color = pipe.getpixel((x, y))
                if color[:3] in PIPE_GREENS:
                    pipe.putpixel((x, y), colors[PIPE_GREENS.index(color[:3])] + (color[3],))
        write_atlas(name, [('idle0000', pipe)])
        print('-> overworld/nodes/%s' % name)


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
        if name == 'smw_switch':
            frames += switch_frames(sources['T'])
            names += SWITCHES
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
