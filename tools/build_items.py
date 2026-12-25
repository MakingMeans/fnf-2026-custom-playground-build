"""Dibujos de los objetos del inventario, las estrellas de los niveles y las piezas del menu previo (19/12/2026).

Uso:  python tools/build_items.py

Escribe en assets/shared/images/items/: `items` (un fotograma por objeto, con el nombre de su id en backend/Items.hx, y `note`, la nota con un codigo), `stars`
(map_* para la cabecera del mapa y menu_* para los cuadros negros), `lock`, `arrow`, `secret_path` y `key` (la llave de Bad Day).

Los objetos, al estilo de Super Mario World (maqueta 05d, aprobada el 20/12/2026): 16x16, contorno negro y la paleta de SMW (blanco y tres
tonos por color). Las monedas, la estrella partida, las alas del Skip Ticket y el hongo del 1-Up (pasado a verde) salen de los recortes de las
hojas de SMW que dio el usuario (art/overworld_source/sprites/smw_objects/, indice en su LEEME.md); lo demas esta dibujado aqui. Los catorce
objetos de SMW (maqueta 05e), la nota (el bloque de mensaje) y la llave son sus sprites tal cual. El nodo rojo de
`secret_path` es el del mapa (images/overworld/level_dot). El juego los amplia sin suavizar.
"""
import os

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IMAGES = os.path.join(ROOT, 'assets', 'shared', 'images')
OUT = os.path.join(IMAGES, 'items')
SMW = os.path.join(ROOT, 'art', 'overworld_source', 'sprites', 'smw_objects')
ART = os.path.join(ROOT, 'art', 'items')

STAR = '''.....O.....
....OFO....
....OFO....
OOOOFFFOOOO
OFFFEFEFFFO
.OFFEFEFFO.
..OFFFFFO..
..OFFFFFO..
.OFFFOFFFO.
.OFOO.OOFO.
.OO.....OO.'''.split('\n')

LOCK = '''..####..
.#....#.
.#....#.
########
########
###..###
###..###
########
########'''
ARROW = '''......###......
....###.###....
..###.....###..
###.........###'''


def draw(text, palette, size=None):
    rows = text.split('\n') if isinstance(text, str) else text
    img = Image.new('RGBA', size or (max(map(len, rows)), len(rows)))
    for y, row in enumerate(rows):
        for x, char in enumerate(row):
            if char in palette:
                img.putpixel((x, y), palette[char] + (255,))
    return img

# la paleta de SMW: blanco, negro y tres tonos de cada color (sacados de sus hojas)
PAL = {
    'k': (0, 0, 0), 'W': (248, 248, 248),
    'Y': (248, 248, 0), 'y': (248, 192, 0), 'o': (248, 136, 0), 'O': (248, 120, 0),       # oro (la moneda)
    '1': (192, 192, 192), '2': (160, 160, 160), '3': (112, 112, 112),                    # plata (la moneda de plata)
    'B': (136, 136, 248), 'b': (104, 104, 216), 'n': (64, 64, 216),                      # azul (las alas, la P)
    'T': (248, 216, 112), 't': (216, 160, 56), 'D': (136, 88, 24),                       # el bloque usado
    'G': (0, 248, 0), 'g': (0, 184, 0), 'v': (0, 112, 0),                                # la flor de fuego
    'R': (248, 56, 56), 'r': (184, 40, 0), 'm': (120, 0, 0),                             # rojos
    'p': (248, 192, 216), 'P': (240, 128, 176), 'q': (184, 64, 120),                     # rosa (la goma)
    'L': (248, 216, 176), 's': (224, 160, 112), 'd': (168, 104, 64),                     # la tirita
}
# el rojo del hongo de SMW -> el verde del 1-Up
ONE_UP_GREEN = {(136, 0, 0): (0, 104, 24), (184, 0, 0): (0, 160, 40), (248, 0, 0): (56, 216, 72)}
# el oro de la moneda -> cobre (Lucky Penny)
COBRE = {(248, 248, 0): (248, 184, 120), (248, 192, 0): (224, 136, 72), (248, 136, 0): (176, 88, 40), (248, 120, 0): (136, 64, 24)}

CEREAL = ['............kk..', '...........kW1k.', '..........k12k..', '....kkkkkk12k...', '..kkYRWGYk2kkk..', '.kYWGRoYWGRYGRk.',
          'kkkkkkkkkkkkkkkk', 'kWBBBBBBBBBBBBbk', 'kBBBBBBBBBBBBbbk', '.kBBBBBBBBBBbbk.', '.kbBBBBBBBBbbnk.', '..kbbBBBBbbbnk..',
          '...kbbbbbbnnk...', '....kkkkkkkk....']
ACEITE = ['...kkkkkk..kkk..', '...kTTTTkkkTtk..', '...kTkkTktttk...', '..kkkkkkkkkkkk..', '..kWTTTTTTTTtk..', '..kTDTTTT3TDtk..',
          '..kTtDTTTTDTtk..', '..kTTtDTTDTTtk..', '..kT3TtDDTTTtk..', '..kTTTtDDTTttk..', '..kTTtDTtDT3tk..', '..kTtDttttDttk..',
          '..kttttttttDDk..', '..kkkkkkkkkkkk..']
TAZA = ['.....s..s.......', '....s..s........', '.....s..s.......', '..kkkkkkkkkk....', '..kTTTTTTtTkkkk.', '..kWWWWWWW1k..k.',
        '..kWWWWWWW1k..k.', '..kWWWWWWW1kkkk.', '...kWWWWW11k....', '...k1WWWW12k....', '....kk1112k.....', '.kkkkkkkkkkkkk..',
        '.kWWWWWWW1112k..', '..kkkkkkkkkkk...']
TIRITA = ['..kkkkkkkkkkkk..', '.kLLLkWWW1kLLsk.', 'kLdLLkW1W1kLdLsk', 'kLLLLkWW11kLLLsk', 'kLdLLk1W11kLdLsk', 'ksLLLk1111kLLssk',
          '.ksssk1122ksssk.', '..kkkkkkkkkkkk..']
PLACA = ['..kkkkkkkkkkkk..', '..kW3WWWWWW31k..', '..kWW11111112k..', '..kW111111112k..', '..kW111111112k..', '..kW111111122k..',
         '..k11111111 22k..'.replace(' ', '')[:16], '...k11111122k...', '...k13111132k...', '....k111122k....', '.....k1122k.....',
         '......k22k......', '.......kk.......']
RELOJ = ['......kkkk......', '......kyyk......', '.....kkkkkk.....', '....kYYYYYyk....', '...kYWWWWWWyk...', '..kYWWWWkWW1yk..',
         '..kYWWWWkWW1ok..', '..kYWWWWkkk1ok..', '..kYWWWWWWW1ok..', '..kyWWWWWW11ok..', '...kyW11111ok...', '....kyooooOk....',
         '.....kkkkkk.....']
GOMA = ['.kkkkkkkkkkkkkk.', '.kWppppkBBBBBbk.', '.kpPPPPkBbbbbnk.', '.kpPPPPkBWbbbnk.', '.kpPPPPkBbbbbnk.', '.kPqqqqkbnnnnnk.',
        '.kkkkkkkkkkkkkk.']
LATA = ['....kkkkkkkk....', '....k1W1112k....', '....kkkkkkkk....', '....kRWRYYrk....', '....kRWYYRrk....', '....kRYYYYrk....',
        '....kRWRYYrk....', '....kRWYYRrk....', '....kRWYRRrk....', '....kRWRRRrk....', '....kRRRRmrk....', '....kkkkkkkk....',
        '....k111112k....', '....kkkkkkkk....']
# Paracetamol (21/12/2026): un blister de cuatro pastillas blancas con la franja roja de la caja
PARACETAMOL = ['.kkkkkkkkkkkkkk.', 'kRRRRRRRRRRRRRrk', 'k11kkk1111kkk12k', 'k1kWWWk11kWWWk2k', 'k1kWW1k11kWW1k2k', 'k1k112k11k112k2k',
               'k11kkk1111kkk12k', 'k11111111111112k', 'k11kkk1111kkk12k', 'k1kWWWk11kWWWk2k', 'k1kWW1k11kWW1k2k', 'k1k112k11k112k2k',
               'k11kkk1111kkk12k', 'k12222222222222k', '.kkkkkkkkkkkkkk.']
# Safety Goggles (W3, casa de Avulsion; 21/12/2026): gafas de laboratorio con cristales azules y la goma naranja
GAFAS = ['.kkkkkkkkkkkkkk.', 'k11111111111112k', 'k1kkkkk11kkkkk2k', 'okWCCck11kWCCcko', 'okCCcck11kCCccko', 'okCccck22kCcccko',
         'okcccck22kccccko', 'k2kkkkk22kkkkk2k', '.k222222222222k.', '..kkkkkkkkkkkk..']
TICKET = ['................', '................', '................', '................', '................', '................',
          '................', '.kkkkkkkkkkkkkk.', '.kWTTTTTTTTTTtk.', '.kTTkTTTkTTTTtk.', '.kTTkkTTkkTTTtk.', '.kTTkTTTkTTTTtk.',
          '.kttttttttttDDk.', '.kkkkkkkkkkkkkk.', '................', '................']


def dibu(filas, extra=None):
    """Unas filas de 16 de ancho con la paleta PAL (y `extra`), centradas en alto en un cuadro de 16x16."""
    pal = dict(PAL, **(extra or {}))
    assert all(len(f) == 16 for f in filas), [len(f) for f in filas]
    im = Image.new('RGBA', (16, 16))
    top = (16 - len(filas)) // 2
    for y, f in enumerate(filas):
        for x, c in enumerate(f):
            if c in pal: im.putpixel((x, y + top), pal[c] + (255,))
    return im


def smw(nombre):
    return Image.open(os.path.join(SMW, nombre + '.png')).convert('RGBA')


def centrar(sp):
    im = Image.new('RGBA', (16, 16))
    im.alpha_composite(sp, ((16 - sp.width) // 2, (16 - sp.height) // 2))
    return im


def recolor(sp, mapa):
    sp = sp.copy()
    px = sp.load()
    for y in range(sp.height):
        for x in range(sp.width):
            if px[x, y][3] and px[x, y][:3] in mapa: px[x, y] = mapa[px[x, y][:3]] + (255,)
    return sp


def dos_caras():
    """Media moneda de oro y media de plata, con una raya negra en medio."""
    oro, plata = smw('coin_1'), recolor(smw('silver_coin_1'), {(248, 16, 88): (160, 160, 160)})
    im = oro.copy()
    im.paste(plata.crop((5, 0, 10, 16)), (5, 0))
    for y in range(1, 15):
        if im.getpixel((5, y))[3]: im.putpixel((5, y), (0, 0, 0, 255))
    return centrar(im)


def esquirla():
    """La estrella de SMW con el brazo y la pierna de la derecha partidos y separados un pixel."""
    st = smw('starman_1')
    w, h = st.size
    corte = [99] * 5 + [10, 10, 11, 10, 10, 11, 10, 11, 11, 11, 11]
    a, b = Image.new('RGBA', (w, h)), Image.new('RGBA', (w, h))
    for y in range(h):
        for x in range(w):
            p = st.getpixel((x, y))
            if p[3]: (a if x < corte[y] else b).putpixel((x, y), p)
    for y in range(h):
        if corte[y] >= w: continue
        for img, x in ((a, corte[y] - 1), (b, corte[y])):
            if img.getpixel((x, y))[3]: img.putpixel((x, y), (0, 0, 0, 255))
    im = Image.new('RGBA', (16, 16))
    im.alpha_composite(a, (0, 0))
    im.alpha_composite(b, (1, 1))
    for p in ((7, 3), (7, 4)):
        im.putpixel(p, (248, 248, 248, 255))  # el brillo
    return im


def ticket():
    """El ticket con las alas de SMW: se salta el nivel volando, como los objetos con alas."""
    im = Image.new('RGBA', (16, 16))
    im.alpha_composite(smw('wing_4').crop((2, 0, 8, 8)), (0, 1))
    im.alpha_composite(smw('wing_3').crop((0, 0, 6, 8)), (10, 1))
    im.alpha_composite(dibu(TICKET), (0, 1))
    return im


# los objetos nuevos (maqueta 05e, aprobados el 20/12/2026): el sprite de SMW tal cual, centrado. El id es el de backend/Items.hx
NUEVOS = {
    'super_mushroom': 'super_mushroom', 'fire_flower': 'fire_flower_1', 'cape_feather': 'cape_feather', 'starman': 'starman_1',
    'p_switch': 'p_switch', 'note_block': 'note_block', 'yoshi_egg': 'yoshi_egg', 'question_block': 'red_question_block',
    'red_berry': 'red_berry', 'pink_berry': 'pink_berry', 'green_berry': 'green_berry', 'skull': 'skull_raft_1',
    'gray_p_switch': 'gray_p_switch', 'p_balloon': 'p_balloon',
}


def items():
    """Todos, en el orden del atlas: la nota (el bloque de mensaje de SMW), los especiales, los genericos y los de SMW."""
    return {
        'note': centrar(smw('message_block')),
        'one_up': centrar(recolor(smw('mushroom'), ONE_UP_GREEN)),
        'sunky_cereal': dibu(CEREAL),
        'tarnished_oil': dibu(ACEITE),
        'paracetamol': dibu(PARACETAMOL),
        'safety_goggles': dibu(GAFAS, {'C': (160, 232, 248), 'c': (88, 184, 232)}),
        'green_tea': dibu(TAZA, {'T': (0, 248, 0), 't': (0, 184, 0), 's': (192, 192, 192)}),
        'hot_tea': dibu(TAZA, {'T': (248, 136, 0), 't': (184, 40, 0), 's': (248, 160, 160)}),
        'plaster': dibu(TIRITA),
        'iron_plate': dibu(PLACA),
        'lucky_penny': centrar(recolor(smw('coin_1'), COBRE)),
        'gold_coin': centrar(smw('coin_1')),
        'pocket_watch': dibu(RELOJ),
        'eraser': dibu(GOMA),
        'energy_drink': dibu(LATA),
        'skip_ticket': ticket(),
        'star_shard': esquirla(),
        'two_faced_coin': dos_caras(),
        **{key: centrar(smw(sprite)) for key, sprite in NUEVOS.items()},
        # los dibujos propios en pixel art 16x16 de art/items/ (no salen de las hojas de SMW): el cuchillo de carnicero (21/12/2026),
        # los especiales de W4 en adelante y los cuatro key items (23/12/2026). El archivo se llama como el id; para cambiar un dibujo,
        # se cambia su png (16x16) y se vuelve a ejecutar esto
        **{f[:-4]: Image.open(os.path.join(ART, f)).convert('RGBA') for f in sorted(os.listdir(ART)) if f.endswith('.png')},
    }


def atlas(name, frames):
    """Una tira con un fotograma por dibujo y su xml de Sparrow."""
    width = sum(f.width + 2 for f in frames.values())
    sheet = Image.new('RGBA', (width, max(f.height for f in frames.values())))
    lines = ['<?xml version="1.0" encoding="utf-8"?>', '<TextureAtlas imagePath="%s.png">' % name]
    x = 0
    for key, frame in frames.items():
        sheet.paste(frame, (x, 0))
        lines.append('\t<SubTexture name="%s0000" x="%d" y="0" width="%d" height="%d"/>' % (key, x, frame.width, frame.height))
        x += frame.width + 2
    sheet.save(os.path.join(OUT, name + '.png'), optimize=True)
    with open(os.path.join(OUT, name + '.xml'), 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(lines + ['</TextureAtlas>', '']))


def main():
    os.makedirs(OUT, exist_ok=True)
    atlas('items', items())
    no_eyes = [row.replace('E', 'F') for row in STAR]
    atlas('stars', {
        'map_full': draw(STAR, dict(O=(0, 0, 0), F=(255, 208, 32), E=(0, 0, 0))),
        'map_empty': draw(no_eyes, dict(O=(0, 0, 0), F=(206, 188, 152))),
        'menu_full': draw(STAR, dict(O=(200, 120, 0), F=(255, 232, 64), E=(60, 30, 0))),
        'menu_empty': draw(no_eyes, dict(O=(140, 140, 154), F=(22, 22, 30))),
    })
    draw(LOCK, {'#': (255, 255, 255)}).save(os.path.join(OUT, 'lock.png'))
    smw('key').save(os.path.join(OUT, 'key.png'))  # la llave de Bad Day (stages/SuperBad), la de SMW
    draw(ARROW, {'#': (255, 255, 255)}).save(os.path.join(OUT, 'arrow.png'))
    dots = Image.open(os.path.join(IMAGES, 'overworld', 'level_dot.png')).convert('RGBA')
    path = Image.new('RGBA', (20, 18))
    ImageDraw.Draw(path).ellipse((0, 0, 19, 17), (250, 226, 170, 255))
    path.alpha_composite(dots.crop((0, 48, 16, 64)), (2, 1))
    path.save(os.path.join(OUT, 'secret_path.png'))
    print('images/items:', ', '.join(sorted(os.listdir(OUT))))


main()
import apply_remaster  # los objetos redibujados por GPT, encima de los de aqui
apply_remaster.main()
