"""La letra, los rotulos y los adornos del danmaku, sacados del Touhou 11 del usuario (decision suya, 23/12/2026: «haciendolo parecido al touhou 11,
usando sus fuentes de texto»). Solo lee su copia; escribe en assets/.

    python tools/ports/th11_hud.py

  assets/fonts/touhou-biolinum.otf   la letra de su parche ingles (Linux Biolinum con retoques de thpatch, licencia OFL/GPL con excepcion de fuentes)
  assets/fonts/touhou-digits.ttf     las cifras grandes (HiScore, Score, reloj): 0-9 / . , s        se usa a 32 = cada pixel del juego a 2
  assets/fonts/touhou-thin.ttf       las finas del bono y la History: 0-9 / . , + - x %             igual, a 16
  assets/fonts/touhou-small.ttf      la ASCII pequena, para el nombre de la jefa y las teclas        a 16
  images/danmaku/hud/*.png           rotulos, mensajes y adornos, al doble y suavizados

«Bomb» y «Point» no existen en Touhou 11: estan compuestos aqui con las mismas letras de sus rotulos (BOMB, POINT).
"""
import os
import struct
import sys

import numpy as np
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont
from PIL import Image, ImageDraw, ImageFilter, ImageFont

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import thdat  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GAMES = os.path.expanduser('~/Documents/Touhou Lib/Touhou Danmakus')
TH11 = os.path.join(GAMES, 'TH11 ~ Subterranean Animism', 'th11.dat')
BIOLINUM = os.path.join(GAMES, 'THCRAP', 'repos', 'nmlgc', 'script_latin', 'THBiolinum.otf')
FONTS = os.path.join(ROOT, 'assets', 'fonts')
OUT = os.path.join(ROOT, 'assets', 'shared', 'images', 'danmaku', 'hud')

# las letras que faltan, dibujadas con el trazo de los rotulos (3 px los postes, 2 las barras): # blanco, + medio
BOMB = [
    '##########+                              ###        ',
    '###########                              ###        ',
    '###     ###                              ###        ',
    '###     ### +########+ ################+ #########+ ',
    '########### ########## ################# ########## ',
    '##########+ ###    ### ###   ###    #### ###    ### ',
    '########### ###    ### ###   ###     ### ###    ### ',
    '###     ### ###    ### ###   ###     ### ###    ### ',
    '###     ### ###    ### ###   ###     ### ###    ### ',
    '########### ########## ###   ###     ### ########## ',
    '##########+ +########+ ###   ###     ### #########+ ',
]
POINT = [
    '##########+            ###            ###   ',
    '###########            ###            ###   ',
    '###     ###                           ###   ',
    '###     ### +########+ ### #########+ ######',
    '###     ### ########## ### ########## ######',
    '########### ###    ### ### ###    ### ###   ',
    '##########+ ###    ### ### ###    ### ###   ',
    '###         ###    ### ### ###    ### ###   ',
    '###         ###    ### ### ###    ### ###   ',
    '###         ########## ### ###    ### ######',
    '###         +########+ ### ###    ### +#####',
]


def anm(data):
    """nombre -> (textura, sprites) de un .anm de TH11"""
    out, p = {}, 0
    while True:
        _, ns, _, _, _, _, _, no, _, _, _, thtx, has, _, nxt = struct.unpack_from('<IHHHHHHIHHIIHHI', data, p)
        name = data[p + no:data.index(b'\0', p + no)].decode('latin1')
        sprites = {}
        for i in range(ns):
            o = struct.unpack_from('<I', data, p + 64 + 4 * i)[0]
            s = struct.unpack_from('<I4f', data, p + o)
            sprites[s[0]] = tuple(round(v) for v in s[1:])
        if has and thtx:
            q = p + thtx
            fmt, w, h, size = struct.unpack_from('<HHHI', data, q + 6)
            raw = data[q + 16:q + 16 + size]
            if fmt == 1:
                img = Image.frombytes('RGBA', (w, h), raw, 'raw', 'BGRA')
            else:
                v = np.frombuffer(raw[:w * h * 2], '<u2').reshape(h, w).astype('uint32')
                img = Image.fromarray(np.dstack([((v >> 8) & 15) * 17, ((v >> 4) & 15) * 17, (v & 15) * 17, ((v >> 12) & 15) * 17]).astype('uint8'), 'RGBA')
            out[os.path.basename(name)] = (img, sprites)
        if not nxt:
            return out
        p += nxt


def cut(img, box):
    x, y, w, h = box
    return img.crop((x, y, x + w, y + h))


def steep(channel, k=5.0):
    """Endurece un borde suavizado por la mitad: al ampliar, el trazo queda redondeado y nitido en vez de borroso o a cuadros."""
    a = np.asarray(channel).astype('float32') / 255
    return Image.fromarray((np.clip((a - 0.5) * k + 0.5, 0, 1) * 255).round().astype('uint8'), 'L')


def ink(img):
    """Lo blanco de un rotulo (el resto es su contorno negro)."""
    a = np.asarray(img.convert('RGBA')).astype('float32')
    return Image.fromarray((a[..., :3].mean(axis=2) * a[..., 3] / 255).round().astype('uint8'), 'L')


def crisp(img, k=2):
    """Un rotulo blanco con contorno negro, a `k` veces su tamano."""
    big = (img.width * 8, img.height * 8)
    white = steep(ink(img).resize(big, Image.BICUBIC), 6)
    alpha = steep(img.getchannel('A').resize(big, Image.BICUBIC), 3)
    small = (img.width * k, img.height * k)
    white, alpha = white.resize(small, Image.BOX), alpha.resize(small, Image.BOX)
    alpha = Image.fromarray(np.maximum(np.asarray(alpha), np.asarray(white)))
    return Image.merge('RGBA', (white, white, white, alpha))


def smooth(img, k=2):
    """Lo que tiene color y degradados: ampliado sin cuadros."""
    return img.convert('RGBa').resize((round(img.width * k), round(img.height * k)), Image.BICUBIC).convert('RGBA')


def label(rows):
    """Un rotulo dibujado aqui, con el contorno de los de Touhou 11 (2 px)."""
    w, h = max(map(len, rows)) + 6, 18
    white = Image.new('L', (w, h))
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            white.putpixel((x + 3, y + 3), {'#': 255, '+': 130}.get(c, 0))
    edge = white.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(0.6))
    return Image.merge('RGBA', (white, white, white, edge.point(lambda v: min(255, round(v * 1.15)))))


def contours(a):
    """Los contornos de una mascara, como poligonos con lo lleno a la derecha (el sentido de TrueType). Coordenadas de esquina de pixel, y hacia abajo."""
    h, w = a.shape
    full = np.pad(a, 1)
    nexts = {}
    for y in range(h):
        for x in range(w):
            if not a[y, x]:
                continue
            if not full[y, x + 1]:
                nexts.setdefault((x, y), []).append((x + 1, y))
            if not full[y + 1, x + 2]:
                nexts.setdefault((x + 1, y), []).append((x + 1, y + 1))
            if not full[y + 2, x + 1]:
                nexts.setdefault((x + 1, y + 1), []).append((x, y + 1))
            if not full[y + 1, x]:
                nexts.setdefault((x, y + 1), []).append((x, y))
    loops = []
    while nexts:
        start = next(iter(nexts))
        path, at, came = [start], start, None
        while True:
            ways = nexts[at]
            if len(ways) > 1 and came:  # dos pixeles que se tocan por la esquina: cada uno por su lado (se gira a la derecha)
                ways.sort(key=lambda q: -((came[0]) * (q[1] - at[1]) - (came[1]) * (q[0] - at[0])))
            to = ways.pop(0)
            if not ways:
                del nexts[at]
            came, at = (to[0] - at[0], to[1] - at[1]), to
            if at == start:
                break
            path.append(at)
        loops.append(path)
    return loops


def simple(path, eps):
    """Quita los puntos que no hacen falta (Douglas-Peucker en un poligono cerrado)."""
    def cut_line(pts):
        if len(pts) < 3:
            return pts
        p, q = np.array(pts[0], float), np.array(pts[-1], float)
        d = q - p
        n = np.hypot(*d) or 1
        far = [abs(d[0] * (r[1] - p[1]) - d[1] * (r[0] - p[0])) / n for r in pts[1:-1]]
        i = int(np.argmax(far)) + 1
        if far[i - 1] <= eps:
            return [pts[0], pts[-1]]
        return cut_line(pts[:i + 1])[:-1] + cut_line(pts[i:])
    k = max(range(len(path)), key=lambda i: (path[i][0] - path[0][0]) ** 2 + (path[i][1] - path[0][1]) ** 2)
    return cut_line(path[:k + 1])[:-1] + cut_line(path[k:] + [path[0]])[:-1]


def glyph(mask, px, base):
    """El trazo de una letra, con el contorno redondeado: los grises del original dicen por donde pasa el borde."""
    k = 8
    room = Image.new('L', (mask.width + 2, mask.height + 2))
    room.paste(mask, (1, 1))
    a = np.asarray(room.resize((room.width * k, room.height * k), Image.BICUBIC)) > 112
    pen = TTGlyphPen(None)
    for path in contours(a):
        path = simple(path, 0.8)
        if len(path) < 3:
            continue
        pts = [(round((x / k - 1) * px), round((base - (y / k - 1)) * px)) for x, y in path]
        pen.moveTo(pts[0])
        for pt in pts[1:]:
            pen.lineTo(pt)
        pen.closePath()
    return pen.glyph()


def font(name, title, chars, em, base):
    """`chars`: caracter -> (mascara, ancho de avance en pixeles). `em`: pixeles de alto del cuadro; `base`: los que quedan por encima de la linea."""
    px = 128
    names, cmap, widths = ['.notdef'], {}, {'.notdef': (em // 2 * px, 0)}
    glyphs = {'.notdef': TTGlyphPen(None).glyph()}
    for c, (mask, adv) in chars.items():
        n = 'u%04X' % ord(c)
        names.append(n)
        cmap[ord(c)] = n
        glyphs[n] = glyph(mask, px, base) if mask else TTGlyphPen(None).glyph()
        widths[n] = (round(adv * px), 0)
    fb = FontBuilder(em * px, isTTF=True)
    fb.setupGlyphOrder(names)
    fb.setupCharacterMap(cmap)
    fb.setupGlyf(glyphs)
    fb.setupHorizontalMetrics({n: (w, getattr(glyphs[n], 'xMin', 0) or 0) for n, (w, _) in widths.items()})
    fb.setupHorizontalHeader(ascent=base * px, descent=-(em - base) * px)
    # con todos los nombres: lime se cierra sin decir nada al compilar si a una fuente le falta el completo
    fb.setupNameTable({'familyName': title, 'styleName': 'Regular', 'uniqueFontIdentifier': title, 'fullName': title,
                       'psName': title.replace(' ', ''), 'version': 'Version 1.0'})
    fb.setupOS2(sTypoAscender=base * px, sTypoDescender=-(em - base) * px, sTypoLineGap=0, usWinAscent=base * px, usWinDescent=(em - base) * px)
    fb.setupPost()
    fb.save(os.path.join(FONTS, name))


def biolinum():
    """La letra de las frases. Solo se le quita el interletraje con el espacio: arrima tanto lo de detras de una coma o de una A que en el juego el espacio
    desaparecia («Ooh,a witch»)."""
    f = TTFont(BIOLINUM)
    for lookup in f['GPOS'].table.LookupList.Lookup:
        for sub in lookup.SubTable:
            sub = getattr(sub, 'ExtSubTable', sub)
            if sub.LookupType != 2:
                continue
            first = sub.Coverage.glyphs
            if sub.Format == 1:
                if 'space' in first:
                    del sub.PairSet[first.index('space')]
                for pairs in sub.PairSet:
                    pairs.PairValueRecord = [v for v in pairs.PairValueRecord if v.SecondGlyph != 'space']
            else:
                sub.ClassDef1.classDefs.pop('space', None)
                sub.ClassDef2.classDefs.pop('space', None)
            if 'space' in first:
                first.remove('space')
    if 'kern' in f:
        del f['kern']
    f.save(os.path.join(FONTS, 'touhou-biolinum.otf'))


def save(img, name):
    os.makedirs(OUT, exist_ok=True)
    img.save(os.path.join(OUT, name + '.png'), optimize=True)


def banner():
    """Las franjas «Spell Card Attack!!» del fondo al declarar: un cuadro que se repite sin costuras (la letra va sobre la recta (2, -1), que en un
    cuadro de lado L vuelve a caer en el mismo sitio)."""
    side, rows, copies = 512, 6, 4
    text = ImageFont.truetype('times.ttf', 27)
    t = Image.new('L', (400, 60))
    ImageDraw.Draw(t).text((200, 30), 'Spell Card Attack!!', font=text, fill=255, anchor='mm')
    t = t.crop(t.getbbox()).resize((206, 21), Image.LANCZOS)
    pad = Image.new('L', (t.width + 40, t.width + 40))
    pad.paste(t, (20, (pad.height - t.height) // 2))
    turned = pad.rotate(26.565, Image.BICUBIC)
    a = np.zeros((side, side), 'float32')
    piece = np.asarray(turned).astype('float32')
    line = 5 ** 0.5 * side
    for r in range(rows):
        for c in range(copies):
            along = (c + (r % 2) * 0.5) * line / copies
            cx = along * 2 / 5 ** 0.5 + r * side / 5 / rows
            cy = -along / 5 ** 0.5 + r * side * 2 / 5 / rows
            for y in range(piece.shape[0]):
                ys = int(cy + y) % side
                xs = (int(cx) + np.arange(piece.shape[1])) % side
                np.maximum.at(a[ys], xs, piece[y])
    alpha = Image.fromarray(a.astype('uint8'), 'L')
    white = Image.new('L', alpha.size, 255)
    return Image.merge('RGBA', (white, white, white, alpha))


def main():
    raw = open(TH11, 'rb').read()
    entries = {e[0]: e for e in thdat.th95_entries(raw)}
    front = anm(thdat.th95_read(raw, entries['front.anm']))
    main_, fs = front['front00.png']
    clear, _ = front['front01.png']
    asc, sp = anm(thdat.th95_read(raw, entries['ascii.anm']))['ascii.png']

    for name, i in (('hiscore', 4), ('score', 5), ('player', 6), ('power', 7), ('graze', 8)):
        img = cut(main_, fs[i])
        save(crisp(img.crop(img.getbbox())), 'label_' + name)
    save(crisp(label(BOMB)), 'label_bomb')
    save(crisp(label(POINT)), 'label_point')
    for name, i in (('get_bonus', 40), ('bonus_failed', 41), ('full_power', 42), ('hiscore', 43), ('extend', 44)):
        img = cut(main_, fs[i])
        save(smooth(img.crop(img.getbbox())), 'msg_' + name)
    for name, box in (('stage_clear', (0, 0, 256, 48)), ('clear_bonus', (0, 60, 256, 40))):
        img = cut(clear, box)
        save(smooth(img.crop(img.getbbox())), name)
    save(smooth(cut(asc, sp[257])), 'spell_line')
    save(smooth(cut(asc, sp[258])), 'bomb_line')
    save(smooth(cut(asc, sp[256]), 1.5), 'enemy')
    star = cut(main_, (464, 0, 16, 20))  # una vida; las bombas son la misma en verde (en TH11 no hay)
    save(crisp(star.crop(star.getbbox())), 'star')
    words = cut(asc, sp[259])
    save(smooth(words.crop((0, 0, 36, 10))), 'bonus')
    save(smooth(words.crop((100, 0, 136, 10))), 'history')
    save(smooth(words.crop((144, 0, 176, 10)) if words.width > 150 else cut(asc, (144, 192, 32, 10))), 'failed')
    save(banner(), 'spell_attack')

    # cifras grandes: casillas de 16x16 que avanzan 12
    digits = {}
    for i, c in enumerate('0123456789/.'):
        x, y, _, _ = sp[243 + i]
        digits[c] = (ink(asc.crop((x + 2, y, x + 16, y + 16))), 12)
    dot = digits['.'][0]
    x0, _, x1, _ = dot.getbbox()
    digits['.'] = (dot.crop((x0 - 1, 0, x1 + 1, 16)), 6)
    comma = digits['.'][0].copy()
    comma.paste(200, (1, 14, 2, 16))
    digits[','] = (comma, 6)
    x, y, _, _ = sp[255]
    digits['s'] = (ink(asc.crop((x + 2, y, x + 16, y + 16))), 12)
    digits[' '] = (None, 7)
    for c, boxes in (('-', [(2, 7, 9, 9)]), ('+', [(2, 7, 10, 9), (5, 4, 7, 12)]), (':', [(1, 5, 3, 7), (1, 10, 3, 12)])):
        mask = Image.new('L', (12, 16))
        for box in boxes:
            mask.paste(255, box)
        digits[c] = (mask, 6 if c == ':' else 12)
    font('touhou-digits.ttf', 'Touhou Digits', digits, 16, 14)

    thin = {}
    for i, c in enumerate('0123456789/+-x%.'):
        x, y, w, h = sp[227 + i]
        thin[c] = (ink(asc.crop((x, y, x + w, y + h))), 7)
    comma = Image.new('L', (8, 10))
    comma.paste(255, (1, 7, 2, 10))
    thin[','] = (comma, 3)
    dot = Image.new('L', (8, 10))
    dot.paste(255, (1, 7, 2, 9))
    thin['.'] = (dot, 3)
    thin[' '] = (None, 5)
    font('touhou-thin.ttf', 'Touhou Thin', thin, 10, 9)

    small = {}
    for code in range(0x20, 0x7f):
        x, y = (code - 0x20) % 32 * 8, 128 + (code - 0x20) // 32 * 8
        mask = ink(asc.crop((x, y, x + 8, y + 8)))
        box = mask.point(lambda v: 255 if v > 60 else 0).getbbox()
        # en el juego todas avanzan 7; aqui, lo que ocupa cada una y un pixel, que los nombres se leen mejor
        if not box:
            small[chr(code)] = (None, 4)
            continue
        low = 2 if chr(code) in 'gjpqy' else 0  # en su casilla de 8x8 no les cabe el rabo y salen subidas
        letter = Image.new('L', (8 - box[0], 8 + low))
        letter.paste(mask.crop((box[0], 0, 8, 8)), (0, low))
        small[chr(code)] = (letter, box[2] - box[0] + 1)
    font('touhou-small.ttf', 'Touhou Small', small, 10, 8)

    biolinum()
    print('hud:', len(os.listdir(OUT)), 'imagenes,', sum(os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT)) // 1024, 'KB')


main()
