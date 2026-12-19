"""La letra de los menus (assets/fonts/Airnt.otf): la de Hakurei II (Airnt, de Sesohq) con dos arreglos.

1. Sin ligaduras: la original junta las letras repetidas (AA, CC, DD, EE, FF, GG, HH, OO, PP, RR y UU) en un solo dibujo, y
   "Freeplay" se leia raro.
2. Con los signos que no trae y usan nuestros textos ( : ; , - _ ( ) < > + % " | y el punto medio), dibujados con su mismo
   trazo. Sin ellos, el texto que los llevaba salia en otra letra.

Las letras no se tocan. La pausa y el game over de Hakurei II usan el mismo archivo: sus textos no llevan ni letras repetidas
ni esos signos, asi que se ven igual que en su mod.

Uso:  python tools/build_menu_font.py      (lo copia tambien a las builds que existan; lo llama tools/ports/hakurei.py)
"""
import os
import shutil
import sys

from fontTools.misc.psCharStrings import T2CharString
from fontTools.pens.t2CharStringPen import T2CharStringPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(REPO, 'assets', 'fonts', 'Airnt.otf')

# medidas de la letra: alto de las mayusculas, hueco a los lados, grosor de lo horizontal y de lo vertical
CAP, SIDE, BAR, STEM = 700, 35, 143, 175
K = 0.5523  # tiradores de un cuarto de circulo


def poly(pen, points):
    """Un contorno de rectas. Siempre hacia el mismo lado: los que se pisan se suman."""
    area = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(points, points[1:] + points[:1]))
    if area > 0:
        points = points[::-1]
    pen.moveTo(points[0])
    for p in points[1:]:
        pen.lineTo(p)
    pen.closePath()


def box(pen, x0, y0, x1, y1):
    poly(pen, [(x0, y0), (x0, y1), (x1, y1), (x1, y0)])


def round_box(pen, x0, y0, x1, y1, r, hole=False):
    """Cuadro de esquinas redondas; `hole`, al reves: hace el hueco."""
    k = r * (1 - K)
    pts = [('m', (x0, y0 + r)), ('l', (x0, y1 - r)), ('c', (x0, y1 - k), (x0 + k, y1), (x0 + r, y1)), ('l', (x1 - r, y1)),
           ('c', (x1 - k, y1), (x1, y1 - k), (x1, y1 - r)), ('l', (x1, y0 + r)), ('c', (x1, y0 + k), (x1 - k, y0), (x1 - r, y0)),
           ('l', (x0 + r, y0)), ('c', (x0 + k, y0), (x0, y0 + k), (x0, y0 + r))]
    if not hole:
        for p in pts:
            {'m': pen.moveTo, 'l': pen.lineTo, 'c': pen.curveTo}[p[0]](*p[1:])
        pen.closePath()
        return
    ends = [p[-1] for p in pts]
    pen.moveTo(ends[-1])
    for i in range(len(pts) - 1, 0, -1):
        if pts[i][0] == 'c':
            pen.curveTo(pts[i][2], pts[i][1], ends[i - 1])
        else:
            pen.lineTo(ends[i - 1])
    pen.closePath()


def paren(pen, flip):
    """Como el corchete, con las esquinas de fuera redondas."""
    w, r, q = 300, 190, 60
    k, kq = r * (1 - K), q * (1 - K)
    x = SIDE
    inner = x + BAR
    if flip:
        pen = TransformPen(pen, (-1, 0, 0, 1, 2 * SIDE + w - SIDE, 0))
    pen.moveTo((w, 0))
    pen.lineTo((x + r, 0))
    pen.curveTo((x + k, 0), (x, k), (x, r))
    pen.lineTo((x, CAP - r))
    pen.curveTo((x, CAP - k), (x + k, CAP), (x + r, CAP))
    pen.lineTo((w, CAP))
    pen.lineTo((w, CAP - BAR))
    pen.lineTo((inner + q, CAP - BAR))
    pen.curveTo((inner + kq, CAP - BAR), (inner, CAP - BAR - kq), (inner, CAP - BAR - q))
    pen.lineTo((inner, BAR + q))
    pen.curveTo((inner, BAR + kq), (inner + kq, BAR), (inner + q, BAR))
    pen.lineTo((w, BAR))
    pen.closePath()


def chevron(pen, flip):
    w, mid, t = 430, CAP / 2, 190
    pts = [(SIDE, mid - t / 2 + 10), (SIDE, mid + t / 2 - 10), (SIDE + w, 620), (SIDE + w, 620 - t + 20), (SIDE + t + 5, mid),
           (SIDE + w, 80 + t - 20), (SIDE + w, 80)]
    poly(pen, [(2 * SIDE + w - x, y) for x, y in pts] if flip else pts)


def glyphs(base):
    """nombre -> (codigos, ancho, dibujo). `base` son las letras que ya hay, para reutilizar las suyas."""
    def place(name, pen, dx, dy, scale=1.0):
        base[name].draw(TransformPen(pen, (scale, 0, 0, scale, dx, dy)))

    def colon(pen):
        place('period', pen, 0, 70)
        place('period', pen, 0, 435)

    def semicolon(pen):
        comma(pen)
        place('period', pen, 0, 435)

    def comma(pen):  # el apostrofo, mas grande y abajo
        place('quotesingle', pen, -12, 194 - 728 * 1.35, 1.35)

    def percent(pen):
        for x, y in ((SIDE, 360), (620, 0)):
            round_box(pen, x, y, x + 330, y + 340, 110)
            round_box(pen, x + 115, y + 110, x + 215, y + 230, 40, hole=True)
        poly(pen, [(285, 0), (425, 0), (700, CAP), (560, CAP)])

    def plus(pen):
        box(pen, SIDE, 279, SIDE + 520, 279 + BAR)
        box(pen, SIDE + 172, 90, SIDE + 172 + STEM, 610)

    return {
        'colon': ((0x3A,), 289, colon),
        'semicolon': ((0x3B,), 289, semicolon),
        'comma': ((0x2C,), 270, comma),
        'hyphen': ((0x2D, 0x2013), 2 * SIDE + 400, lambda pen: box(pen, SIDE, 279, SIDE + 400, 279 + BAR)),
        'underscore': ((0x5F,), 2 * SIDE + 520, lambda pen: box(pen, SIDE, 0, SIDE + 520, 110)),
        'bar': ((0x7C,), 2 * SIDE + 130, lambda pen: box(pen, SIDE, -60, SIDE + 130, 760)),
        'periodcentered': ((0xB7,), 289, lambda pen: place('period', pen, 0, 253)),
        'quotedbl': ((0x22,), 395, lambda pen: (place('quotesingle', pen, 0, 0), place('quotesingle', pen, 180, 0))),
        'parenleft': ((0x28,), SIDE + 300, lambda pen: paren(pen, False)),
        'parenright': ((0x29,), SIDE + 300, lambda pen: paren(pen, True)),
        'less': ((0x3C,), 2 * SIDE + 430, lambda pen: chevron(pen, False)),
        'greater': ((0x3E,), 2 * SIDE + 430, lambda pen: chevron(pen, True)),
        'plus': ((0x2B,), 2 * SIDE + 520, plus),
        'percent': ((0x25,), 985, percent),
    }


def build(source, out=OUT):
    font = TTFont(source)
    if 'GSUB' in font:
        del font['GSUB']  # solo lleva las ligaduras
    cff = font['CFF '].cff
    top = cff.topDictIndex[0]
    strings = top.CharStrings
    order = font.getGlyphOrder()
    base = font.getGlyphSet()
    for name, (codes, width, draw) in glyphs(base).items():
        if any(c in font.getBestCmap() for c in codes):
            continue
        pen = T2CharStringPen(width, base)
        draw(pen)
        glyph = pen.getCharString(private=top.Private, globalSubrs=cff.GlobalSubrs)
        assert isinstance(glyph, T2CharString)
        strings.charStringsIndex.append(glyph)
        strings.charStrings[name] = len(strings.charStringsIndex) - 1
        if name not in top.charset:
            top.charset.append(name)
        if name not in order:
            order.append(name)
        font['hmtx'][name] = (width, SIDE)
        for table in font['cmap'].tables:
            if table.isUnicode():
                for c in codes:
                    table.cmap[c] = name
    font.setGlyphOrder(order)
    font['maxp'].numGlyphs = len(order)
    font.save(out)
    for build_name in ('debug', 'release'):
        dst = os.path.join(REPO, 'export', build_name, 'windows', 'bin', 'assets', 'fonts')
        if os.path.isdir(dst) and out == OUT:
            shutil.copy2(out, dst)


def main():
    sys.path.insert(0, os.path.join(REPO, 'tools', 'ports'))
    from hakurei import src  # la carpeta del mod, solo lectura
    build(src('fonts', 'Airnt.otf'))
    print('hecha', OUT)


if __name__ == '__main__':
    main()
