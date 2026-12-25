"""Dibujos y sonidos propios de las mecanicas de W8 y W9 (23/12/2026). Escribe:
  assets/shared/images/w8/  door (puerta falsa entreabierta, atlas; Larping the Rooms), nosignal (flechas M1KU de estatica, atlas; Static), punch (el
                            punetazo de Powerscaling) y chop (el golpe de karate de Rempalago)
  assets/shared/images/w9/  echo (flechas M1KU descoloridas, atlas; Looping the Rooms), spike (bola con pinchos, atlas; Konton Boogie), board, board-danger
                            y row (el tablero de Tetoris y sus filas grises), cursor (el del mando, PadCursor), clap, clap-strum y clap-burst (Fantasy Girl 01),
                            sleep (la oscuridad por los bordes) y eye (el ojo que se cierra, cinco fotogramas; Power Hour)
  assets/shared/sounds/w8/  door, nosignal    assets/shared/sounds/w9/  echo, spike, row, clear, topout, clap, yawn, wake
Uso: python -B tools/build_w8_w9_art.py   (los sonidos, con el ffmpeg de Krita)
"""
import math
import os
import re

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

from build_w4_w5_art import INK, IMG, ROOT, S, capsule, hand, save, sound

SKIN = os.path.join(ROOT, 'assets', 'base_game', 'shared', 'images', 'vocaloid', 'NOTE_assets-M1KU')
COLORS = ('purple', 'blue', 'green', 'red')
HOLD = 4  # cada dibujo dura cuatro fotogramas de los 24 por segundo


def write_atlas(name, sheet, parts):
    """`parts`: (color, [(x, y, w, h), ...]), un rectangulo por dibujo."""
    save(sheet, name + '.png')
    xml = ['<?xml version="1.0" encoding="utf-8"?>', '<TextureAtlas imagePath="%s.png">' % name.split('/')[-1]]
    for color, rects in parts:
        for k in range(len(rects) * HOLD):
            xml.append('\t<SubTexture name="%s%04d" x="%d" y="%d" width="%d" height="%d"/>' % ((color, k) + tuple(rects[k // HOLD])))
    xml.append('</TextureAtlas>')
    with open(os.path.join(IMG, name + '.xml'), 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(xml) + '\n')


def same_for_all(name, frames):
    """Un atlas con el mismo dibujo para los cuatro carriles."""
    n = frames[0].width
    sheet = Image.new('RGBA', ((n + 2) * len(frames), frames[0].height), (0, 0, 0, 0))
    for i, im in enumerate(frames):
        sheet.paste(im, (i * (n + 2), 0))
    rects = [(i * (n + 2), 0, n, frames[0].height) for i in range(len(frames))]
    write_atlas(name, sheet, [(c, rects) for c in COLORS])


def outline(img, ring=(255, 255, 255), size=9, glow=None):
    """Borde claro alrededor (y un resplandor): las notas malas tienen que verse sobre cualquier fondo."""
    n = img.size
    alpha = img.getchannel('A')
    wide = alpha.filter(ImageFilter.MaxFilter(size)).filter(ImageFilter.GaussianBlur(0.8))
    out = Image.new('RGBA', n, (0, 0, 0, 0))
    if glow:
        halo = Image.new('RGBA', n, glow + (0,))
        halo.putalpha(wide.filter(ImageFilter.GaussianBlur(6)).point(lambda v: int(v * 0.75)))
        out.alpha_composite(halo)
    edge = Image.new('RGBA', n, ring + (255,))
    edge.putalpha(wide)
    out.alpha_composite(edge)
    out.alpha_composite(img)
    return out


def arrows():
    """Las cuatro flechas de M1KU: {color: alfa}."""
    src = Image.open(SKIN + '.png').convert('RGBA')
    text = open(SKIN + '.xml', encoding='utf-8').read()
    out = {}
    for color in COLORS:
        m = re.search(r'<SubTexture name="%s0000" x="(\d+)" y="(\d+)" width="(\d+)" height="(\d+)"' % color, text)
        x, y, w, h = map(int, m.groups())
        out[color] = src.crop((x, y, x + w, y + h)).getchannel('A').point(lambda v: 255 if v > 110 else 0)
    return out


# ---------------------------------------------------------------- W8
def door():
    n = 190
    N = n * S
    frames = []
    for f in range(4):
        img = Image.new('RGBA', (N, N), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        p = lambda x, y: (x * S, y * S)
        # el marco y lo negro de dentro
        d.rectangle([*p(30, 14), *p(160, 178)], fill=(118, 98, 40, 255), outline=INK, width=5 * S)
        d.rectangle([*p(42, 26), *p(148, 178)], fill=(8, 5, 10, 255), outline=INK, width=4 * S)
        # los ojos, que parpadean (uno de cada cuatro dibujos) y miran a un lado y a otro
        look = (-3, 0, 3, 0)[f]
        for x in (112, 134):
            if f == 3:
                d.line([p(x - 8, 76), p(x + 8, 76)], fill=(255, 70, 60, 255), width=3 * S)
                continue
            d.ellipse([*p(x - 9, 66), *p(x + 9, 86)], fill=(255, 70, 60, 255))
            d.ellipse([*p(x - 3 + look, 70), *p(x + 3 + look, 82)], fill=(30, 0, 6, 255))
        teeth = [p(101 + i * 5.6, 104 + (9 if i % 2 else 0)) for i in range(9)]
        d.line(teeth, fill=(255, 70, 60, 255), width=int(2.6 * S), joint='curve')
        # la hoja, entreabierta hacia la izquierda
        leaf = [p(42, 26), p(96, 38), p(96, 172), p(42, 178)]
        d.polygon(leaf, fill=(232, 196, 84, 255))
        d.polygon([p(42, 26), p(50, 28), p(50, 177), p(42, 178)], fill=(190, 152, 54, 255))
        for a, b in ((44, 88), (104, 160)):
            d.polygon([p(56, a), p(88, a + 5), p(88, b - 2), p(56, b)], fill=(204, 166, 62, 255), outline=(140, 108, 34, 255), width=int(2.6 * S))
        d.line(leaf + [leaf[0]], fill=INK, width=5 * S, joint='curve')
        d.ellipse([*p(82, 92), *p(93, 103)], fill=(250, 244, 210, 255), outline=INK, width=int(2.4 * S))
        frames.append(outline(img.resize((n, n), Image.LANCZOS), (255, 246, 200), 9, (200, 20, 20)))
    same_for_all('w8/door', frames)


def shaped(name, paint, ring, glow, frames=4):
    """Las flechas de M1KU rellenas con `paint(w, h, cuadro, color)`, con borde y resplandor."""
    pad = 12
    parts, tiles = [], []
    x = 0
    shapes = arrows()
    height = max(a.height for a in shapes.values()) + pad * 2
    for color, alpha in shapes.items():
        rects = []
        w, h = alpha.width + pad * 2, alpha.height + pad * 2
        for f in range(frames):
            full = Image.new('L', (w, h), 0)
            full.paste(alpha, (pad, pad))
            body = paint(w, h, f, color).convert('RGBA')
            body.putalpha(full.filter(ImageFilter.GaussianBlur(0.8)))
            inner = full.filter(ImageFilter.MinFilter(9)).filter(ImageFilter.GaussianBlur(0.8))
            dark = Image.new('RGBA', (w, h), INK)
            dark.putalpha(full.filter(ImageFilter.GaussianBlur(0.8)))
            body = Image.composite(body, dark, inner)
            tiles.append((outline(body, ring, 9, glow), x))
            rects.append((x, 0, w, h))
            x += w + 2
        parts.append((color, rects))
    sheet = Image.new('RGBA', (x, height), (0, 0, 0, 0))
    for im, at in tiles:
        sheet.paste(im, (at, 0))
    write_atlas(name, sheet, parts)


def nosignal():
    rng = np.random.default_rng(8)

    def paint(w, h, f, color):
        cell = 6
        grain = rng.integers(20, 256, (h // cell + 2, w // cell + 2)).astype(np.uint8)
        img = Image.fromarray(grain, 'L').resize(((w // cell + 2) * cell, (h // cell + 2) * cell), Image.NEAREST).crop((0, 0, w, h))
        a = np.asarray(img).astype(np.float32)
        a[::6] *= 0.55
        a[1::6] *= 0.55
        roll = int((f / 4) * h)
        band = np.zeros(h, np.float32)
        band[roll:roll + 26] = 70
        a = np.clip(a + band[:, None], 0, 255).astype(np.uint8)
        return Image.fromarray(a, 'L').convert('RGB')

    shaped('w8/nosignal', paint, (240, 240, 240), (255, 30, 30))


def punch():
    n, m = 210 * S, 140 * S
    p = lambda x, y: (x * S, y * S)
    # el puno amarillo de Bob, hacia la derecha
    img = Image.new('RGBA', (n, m), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    skin, shade, light = (255, 214, 62, 255), (214, 154, 30, 255), (255, 240, 150, 255)
    shapes = [((60, 70), (104, 70), 24), ((116, 54), (130, 54), 36), ((116, 84), (130, 84), 36)]
    knuckles = [(156, 38, 19), (162, 60, 19), (161, 82, 19), (154, 103, 18)]
    for grow, color in ((5, INK), (0, skin)):
        for a, b, r in shapes:
            capsule(d, p(*a), p(*b), (r + grow) * S, color)
        for x, y, r in knuckles:
            d.ellipse([*p(x - r - grow, y - r - grow), *p(x + r + grow, y + r + grow)], fill=color)
    for x, y in ((156, 49), (161, 71), (158, 93)):
        d.line([p(x - 24, y), p(x + 14, y)], fill=shade, width=int(3.4 * S))
    capsule(d, p(112, 88), p(140, 74), 13.5 * S, INK)
    capsule(d, p(112, 88), p(140, 74), 9.5 * S, skin)
    for x, y in ((162, 30), (169, 53), (168, 75)):
        d.ellipse([*p(x - 5, y - 4), *p(x + 3, y + 3)], fill=light)
    # el aura de Fleetway y las rayas de velocidad
    aura = Image.new('RGBA', (n, m), (255, 120, 20, 0))
    aura.putalpha(img.getchannel('A').filter(ImageFilter.GaussianBlur(8 * S)).point(lambda v: min(255, int(v * 1.1))))
    speed = ImageDraw.Draw(aura)
    for y, x0 in ((44, 14), (62, 4), (80, 10), (98, 20)):
        capsule(speed, p(x0, y), p(x0 + 34, y), 2.4 * S, (255, 244, 180, 255))
    aura.alpha_composite(img)
    save(aura, 'w8/punch.png', (210, 140))

    # el canto de la mano, con su arco blanco
    n, m = 200 * S, 160 * S
    arc = Image.new('RGBA', (n, m), (0, 0, 0, 0))
    a = ImageDraw.Draw(arc)
    for k in range(26):
        t = k / 25
        ang = math.radians(-118 + t * 150)
        x, y = 74 + math.cos(ang) * 92, 92 + math.sin(ang) * 66
        r = 3 + 13 * math.sin(t * math.pi) ** 0.8
        a.ellipse([*p(x - r, y - r), *p(x + r, y + r)], fill=(170, 226, 255, int(40 + 190 * t)))
    arc = arc.filter(ImageFilter.GaussianBlur(1.5 * S))
    img = Image.new('RGBA', (n, m), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    skin, shade = (246, 200, 150, 255), (196, 138, 96, 255)
    fingers = [((86, 82), (146, 74), 11), ((86, 96), (152, 94), 11), ((86, 109), (144, 112), 10)]
    for grow, color in ((4.6, INK), (0, skin)):
        capsule(d, p(38, 96), p(80, 95), (15 + grow) * S, color)
        capsule(d, p(78, 88), p(94, 102), (21 + grow) * S, color)
        for q, b, r in fingers:
            capsule(d, p(*q), p(*b), (r + grow) * S, color)
        capsule(d, p(84, 78), p(108, 60), (8 + grow) * S, color)
    for y in (86, 103):
        d.line([p(100, y), p(140, y - 1)], fill=shade, width=int(3 * S))
    # la muneca del gi, blanca con su cinta
    d.polygon([p(16, 72), p(54, 76), p(54, 118), p(16, 122)], fill=(244, 246, 250, 255), outline=INK, width=int(4.6 * S))
    d.line([p(46, 78), p(46, 116)], fill=(200, 40, 44, 255), width=5 * S)
    arc.alpha_composite(img)
    save(arc, 'w8/chop.png', (200, 160))


# ---------------------------------------------------------------- W9
def echo():
    def paint(w, h, f, color):
        yy, xx = np.mgrid[0:h, 0:w]
        t = yy / h
        wave = 0.5 + 0.5 * np.sin((np.hypot(xx - w / 2, yy - h / 2) / 9.0) - f * math.pi / 2)  # ondas que salen del centro
        a, b = np.array([246, 230, 182]), np.array([196, 160, 96])
        col = a[None, None] * (1 - t[..., None]) + b[None, None] * t[..., None]
        col = col * (0.72 + 0.28 * wave[..., None])
        return Image.fromarray(np.clip(col, 0, 255).astype(np.uint8), 'RGB')

    shaped('w9/echo', paint, (255, 250, 226), (120, 84, 30))


def spike():
    n = 190
    N = n * S
    frames = []
    for f in range(4):
        img = Image.new('RGBA', (N, N), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        c = N / 2
        turn = f / 4 * math.tau / 8
        for ring, (count, r0, r1, wide) in enumerate(((8, 40, 88, 0.30), (8, 34, 72, 0.26))):
            for i in range(count):
                a = turn + (i + ring * 0.5) / count * math.tau
                tip = (c + math.cos(a) * r1 * S, c + math.sin(a) * r1 * S)
                l = (c + math.cos(a - wide) * r0 * S, c + math.sin(a - wide) * r0 * S)
                r = (c + math.cos(a + wide) * r0 * S, c + math.sin(a + wide) * r0 * S)
                mid = (c + math.cos(a) * r0 * S, c + math.sin(a) * r0 * S)
                d.polygon([l, tip, r], fill=(238, 240, 248, 255))
                d.polygon([mid, tip, r], fill=(164, 168, 190, 255))
                d.line([l, tip, r], fill=INK, width=4 * S, joint='curve')
        d.ellipse([c - 50 * S, c - 50 * S, c + 50 * S, c + 50 * S], fill=(26, 24, 34, 255), outline=INK, width=4 * S)
        d.ellipse([c - 45 * S, c - 45 * S, c + 20 * S, c + 18 * S], fill=(48, 45, 62, 255))
        d.ellipse([c - 32 * S, c - 34 * S, c - 14 * S, c - 20 * S], fill=(170, 170, 196, 255))
        # una X roja: es de las que no se tocan
        for a, b in (((-19, -14), (21, 26)), ((21, -14), (-19, 26))):
            capsule(d, (c + a[0] * S, c + a[1] * S), (c + b[0] * S, c + b[1] * S), 6.5 * S, (255, 44, 60, 255))
        frames.append(outline(img.resize((n, n), Image.LANCZOS), (255, 255, 255), 7, (255, 30, 50)))
    same_for_all('w9/spike', frames)


def tetoris():
    cell, cols, rows, edge = 24, 10, 12, 8
    w, h = cell * cols + edge * 2, cell * rows + edge * 2
    board = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(board)
    d.rectangle([0, 0, w - 1, h - 1], fill=(20, 18, 26, 255))
    d.rectangle([2, 2, w - 3, h - 3], fill=(206, 206, 214, 255))
    d.rectangle([5, 5, w - 3, h - 3], fill=(134, 134, 148, 255))
    d.rectangle([edge - 2, edge - 2, w - edge + 1, h - edge + 1], fill=(20, 18, 26, 255))
    inside = Image.new('RGBA', (cell * cols, cell * rows), (14, 12, 20, 216))
    g = ImageDraw.Draw(inside)
    for x in range(cols):
        g.line([(x * cell, 0), (x * cell, h)], fill=(70, 66, 88, 110))
    for y in range(rows):
        g.line([(0, y * cell), (w, y * cell)], fill=(70, 66, 88, 110))
    # la raya de la mision: no pasar de seis filas
    for x in range(0, cell * cols, 12):
        g.line([(x, cell * 6), (x + 5, cell * 6)], fill=(255, 206, 70, 200), width=2)
    board.paste(inside, (edge, edge))
    save(board, 'w9/board.png')
    danger = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(danger)
    for i in range(edge):
        d.rectangle([i, i, w - 1 - i, h - 1 - i], outline=(255, 54, 60, 255))
    for i in range(26):
        d.rectangle([edge + i, edge + i, w - 1 - edge - i, h - 1 - edge - i], outline=(255, 40, 50, int(120 * (1 - i / 26) ** 1.5)))
    save(danger, 'w9/board-danger.png')
    # una fila gris por cada hueco posible
    block = Image.new('RGBA', (cell, cell), (20, 18, 26, 255))
    b = ImageDraw.Draw(block)
    b.rectangle([1, 1, cell - 2, cell - 2], fill=(138, 138, 152, 255))
    b.polygon([(1, 1), (cell - 2, 1), (cell - 6, 5), (5, 5), (5, cell - 6), (1, cell - 2)], fill=(206, 206, 216, 255))
    b.polygon([(cell - 2, cell - 2), (1, cell - 2), (5, cell - 6), (cell - 6, cell - 6), (cell - 6, 5), (cell - 2, 1)], fill=(84, 82, 98, 255))
    sheet = Image.new('RGBA', (cell * cols * cols, cell), (0, 0, 0, 0))
    for hole in range(cols):
        for x in range(cols):
            if x != hole:
                sheet.paste(block, (hole * cell * cols + x * cell, 0))
    save(sheet, 'w9/row.png')


def cursor():
    rows = ['X..........', 'XX.........', 'XoX........', 'XooX.......', 'XoooX......', 'XooooX.....', 'XoooooX....', 'XooooooX...', 'XoooooooX..', 'XooooooooX.',
            'XoooooXXXXX', 'XooXooX....', 'XoX.XooX...', 'XX..XooX...', 'X....XooX..', '.....XooX..', '......XX...']
    img = Image.new('RGBA', (11, 17), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c != '.':
                img.putpixel((x, y), INK if c == 'X' else (255, 255, 255, 255))
    save(img, 'w9/cursor.png')


def clap():
    def badge(ring, inside, alpha):
        n = 120 * S
        img = Image.new('RGBA', (n, n), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        d.ellipse([4 * S, 4 * S, n - 4 * S, n - 4 * S], fill=INK)
        d.ellipse([9 * S, 9 * S, n - 9 * S, n - 9 * S], fill=ring)
        d.ellipse([18 * S, 18 * S, n - 18 * S, n - 18 * S], fill=inside + (alpha,))
        return img

    def hands(img, skin, shade, gap):
        n = img.width
        size = int(n * 0.86)
        for flip in (False, True):
            h = hand(size, skin, shade, 24 if flip else -24, flip)
            img.alpha_composite(h, (max(0, int(n / 2 - size / 2 + (gap if flip else -gap) * S)), int(n / 2 - size / 2 - 1 * S)))
        return img

    save(hands(badge((57, 224, 210, 255), (18, 74, 98), 255), (255, 228, 205, 255), (196, 140, 130, 255), 11), 'w9/clap.png', (120, 120))
    save(hands(badge((150, 160, 170, 255), (40, 48, 58), 230), (170, 178, 186, 255), (110, 118, 128, 255), 11), 'w9/clap-strum.png', (120, 120))
    n = 180 * S
    burst = Image.new('RGBA', (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(burst)
    for i in range(12):
        a = i / 12 * math.tau + 0.13
        r0, r1 = (56, 84) if i % 2 else (58, 74)
        color = (120, 255, 240, 255) if i % 2 else (255, 130, 200, 255)
        capsule(d, (n / 2 + math.cos(a) * r0 * S, n / 2 + math.sin(a) * r0 * S), (n / 2 + math.cos(a) * r1 * S, n / 2 + math.sin(a) * r1 * S), 3.4 * S, color)
    save(burst, 'w9/clap-burst.png', (180, 180))


def sleep():
    w, h = 640, 360
    yy, xx = np.mgrid[0:h, 0:w]
    r = np.hypot((xx - w / 2) / (w * 0.56), (yy - h / 2) / (h * 0.60))
    a = np.clip((r - 0.28) / 0.72, 0, 1) ** 1.35
    img = np.zeros((h, w, 4), np.uint8)
    img[..., 3] = (a * 255).astype(np.uint8)
    img[..., 2] = 10
    save(Image.fromarray(img, 'RGBA'), 'w9/sleep.png')
    # el ojo: de abierto del todo a cerrado
    ew, eh = 150, 96
    sheet = Image.new('RGBA', (ew * 5, eh), (0, 0, 0, 0))
    for f, open_ in enumerate((1.0, 0.74, 0.5, 0.26, 0.0)):
        W, H = ew * S, eh * S
        img = Image.new('RGBA', (W, H), (0, 0, 0, 0))
        cx, cy, ex, ey = W / 2, H * 0.52, 62 * S, 34 * S
        full = [(cx + math.cos(a) * ex, cy + math.sin(a) * ey) for a in np.linspace(0, math.tau, 120)]
        lid = [(cx + math.cos(a) * ex, cy + math.sin(a) * ey * (open_ * 1.9 - 0.9 if math.sin(a) < 0 else 1)) for a in np.linspace(0, math.tau, 120)]
        mask = Image.new('L', (W, H), 0)
        ImageDraw.Draw(mask).polygon(full, fill=255)
        seen = Image.new('L', (W, H), 0)
        ImageDraw.Draw(seen).polygon(lid, fill=255 if open_ > 0 else 0)
        # el parpado, y por debajo el globo
        img.paste(Image.new('RGBA', (W, H), (132, 112, 178, 255)), (0, 0), mask)
        ball = Image.new('RGBA', (W, H), (246, 246, 252, 255))
        b = ImageDraw.Draw(ball)
        for r_, c in ((27, (50, 44, 96, 255)), (22, (112, 96, 214, 255)), (12, (14, 10, 28, 255))):
            b.ellipse([cx - r_ * S, cy + 3 * S - r_ * S, cx + r_ * S, cy + 3 * S + r_ * S], fill=c)
        b.ellipse([cx - 14 * S, cy - 13 * S, cx - 4 * S, cy - 3 * S], fill=(255, 255, 255, 255))
        img.paste(ball, (0, 0), ImageChops.multiply(seen, mask))
        d = ImageDraw.Draw(img)
        d.line(full + [full[0]], fill=INK, width=6 * S, joint='curve')
        edge = [(cx + math.cos(a) * ex, cy + math.sin(a) * ey * (open_ * 1.9 - 0.9 if open_ > 0 else -1)) for a in np.linspace(math.pi, math.tau, 60)]
        d.line(edge, fill=INK, width=6 * S, joint='curve')
        for a in ((0.55, 0.95, 1.3, 1.57, 1.84, 2.2, 2.6) if open_ < 0.3 else (-0.6, -1.1, -1.57, -2.04, -2.54)):  # pestanas
            x, y = cx + math.cos(a) * ex, cy + math.sin(a) * ey
            capsule(d, (x, y), (x + math.cos(a) * 8 * S, y + math.sin(a) * 9 * S), 2 * S, INK)
        sheet.paste(outline(img.resize((ew, eh), Image.LANCZOS), (255, 255, 255), 5), (ew * f, 0))
    save(sheet, 'w9/eye.png')


# ---------------------------------------------------------------- sonidos
def sounds():
    rate = 44100
    rng = np.random.default_rng(89)
    time = lambda s: np.arange(int(rate * s)) / rate

    def band(n, mid, width):
        spec = np.fft.rfft(rng.normal(0, 1, n))
        f = np.fft.rfftfreq(n, 1 / rate)
        x = np.fft.irfft(spec * np.exp(-((np.log(f + 1) - math.log(mid)) / width) ** 2), n)
        return x / np.abs(x).max()

    peak = lambda x, v: x / np.abs(x).max() * v
    sweep = lambda f: np.sin(math.tau * np.cumsum(f) / rate)
    # portazo: el golpe de madera y el cuarto que retumba
    t = time(0.6)
    sound('w8/door.ogg', peak(band(len(t), 180, 0.6) * np.exp(-t * 11) + 0.6 * band(len(t), 1100, 0.5) * np.exp(-t * 60) + 0.5 * sweep(70 + 60 * np.exp(-t * 30)) * np.exp(-t * 9), 0.8))
    # la tele sin senal
    t = time(0.4)
    gate = 0.55 + 0.45 * np.sign(np.sin(math.tau * 31 * t))
    sound('w8/nosignal.ogg', peak(band(len(t), 4200, 0.9) * gate * np.exp(-t * 6) + 0.25 * np.sign(np.sin(math.tau * 118 * t)) * np.exp(-t * 9), 0.5))
    # el eco: una nota que se repite cada vez mas floja y desafinada
    t = time(0.9)
    x = sum(np.where(t > k * 0.17, np.sin(math.tau * 392 * 0.965 ** k * np.maximum(0, t - k * 0.17)) * np.exp(-np.maximum(0, t - k * 0.17) * 13), 0) * 0.62 ** k for k in range(5))
    sound('w9/echo.ogg', peak(x, 0.5))
    # el pinchazo
    t = time(0.3)
    sound('w9/spike.ogg', peak(sweep(2600 * np.exp(-t * 22) + 240) * np.exp(-t * 18) + 0.5 * band(len(t), 5200, 0.4) * np.exp(-t * 60), 0.6))
    # cae una fila / se borra / tablero lleno
    t = time(0.22)
    sound('w9/row.ogg', peak(np.sign(sweep(150 * np.exp(-t * 9) + 48)) * np.exp(-t * 17) * 0.6 + band(len(t), 260, 0.6) * np.exp(-t * 26), 0.55))
    t = time(0.42)
    x = sum(np.where(t > k * 0.055, np.sign(np.sin(math.tau * f * np.maximum(0, t - k * 0.055))) * np.exp(-np.maximum(0, t - k * 0.055) * 12), 0) for k, f in enumerate((523, 659, 784, 1047)))
    sound('w9/clear.ogg', peak(x, 0.34))
    t = time(1.1)
    sound('w9/topout.ogg', peak(np.sign(sweep(330 * np.exp(-t * 1.9) + 40)) * np.minimum(1, (t[-1] - t) / 0.3) * (0.7 + 0.3 * np.sign(np.sin(math.tau * 14 * t))), 0.42))
    # palmada, con un brillo encima
    t = time(0.3)
    hit = sum(np.where(t > d, np.exp(-np.maximum(0, t - d) * k), 0) * g for d, k, g in ((0, 170, .7), (.010, 170, .8), (.019, 42, 1)))
    sound('w9/clap.ogg', peak(band(len(t), 1700, 0.55) * hit + 0.10 * np.sin(math.tau * 2093 * t) * np.exp(-t * 14), 0.85))
    # el sueno que entra (dos notas de nana que se hunden) y el despertar
    t = time(1.2)
    x = sum(np.where(t > d, np.sin(math.tau * np.cumsum(f * (1 - 0.05 * np.maximum(0, t - d))) / rate) * np.exp(-np.maximum(0, t - d) * 3.4) * np.minimum(1, np.maximum(0, t - d) / 0.05), 0) for f, d in ((523, 0), (392, 0.28), (330, 0.56)))
    sound('w9/yawn.ogg', peak(x, 0.42))
    t = time(0.35)
    x = sum(np.where(t > d, np.sin(math.tau * f * np.maximum(0, t - d)) * np.exp(-np.maximum(0, t - d) * 15), 0) for f, d in ((880, 0), (1319, 0.07), (1760, 0.14)))
    sound('w9/wake.ogg', peak(x, 0.4))


if __name__ == '__main__':
    door()
    nosignal()
    punch()
    echo()
    spike()
    tetoris()
    cursor()
    clap()
    sleep()
    sounds()
    print('hecho')
    import apply_remaster  # los objetos redibujados por GPT, encima de los de aqui
    apply_remaster.main()
