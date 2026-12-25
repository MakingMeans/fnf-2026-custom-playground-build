"""Dibujos y sonidos propios de las mecanicas de W10 en adelante (24/12/2026). Todo hecho por codigo, a 4x y reducido. Escribe en assets/shared/images/:
  w10/battery, w14/rumors, w14/fuse, w13/thermometer, w2x/ego, w3x/applause   los marcos de los contadores (84x320; el tubo, en 31,88 de 22x224)
  w11/cloud, w11/rain   nubes y lluvia          w11/scribble   notas tachadas (Young Girl A)      w12/error   notas con error (Override)
  w12/eye               el ojo de Monitoring    w13/key        la llave de cuerda (Lore)          w13/pill, w13/pill-bad   pastillas (Medicine)
  w13/shells, w13/shot  cartuchos y escopetazo (Shotgun Shell)                                    w13/lie     el cartel de las mentiras (Blackened)
  w13/objection         el sello OBJECTION!     w13/laugh      los JA de Laughing Fit             w14/eye     los ojos de Markov
  w14/chat              burbujas de chat        w14/quiz-*     las fichas del Quiz Time           w14/glitch  las interferencias de Unbeatable
  w14/duck              la nota de pato         w14/stomp      el pisoton de MX                   w1x/bomb    la bomba que devuelve Whitty
  w2x/leek, -strum, -burst   el puerro          w2x/lasagna, w2x/lasagna-note                     wl/heart    el corazon roto
  w3x/hp                los HP de So Sorry      w3x/hands, -strum, -burst   las palmas            w3x/hud     los trozos del HUD roto
Uso: python -B tools/build_w10_w3x_art.py [nombre...]   (los sonidos, con el ffmpeg de Krita)
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

from build_w4_w5_art import INK, IMG, ROOT, S, VCR, capsule, hand, save, sound
from build_w8_w9_art import arrows, outline, same_for_all, shaped, write_atlas

FONTS = os.path.join(ROOT, 'assets', 'fonts')
WHITE = (255, 255, 255, 255)


def canvas(w, h):
    img = Image.new('RGBA', (w * S, h * S), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img), lambda x, y: (x * S, y * S)


def poly(d, p, points, fill, width=4, ink=INK):
    pts = [p(*q) for q in points]
    d.polygon(pts, fill=fill)
    if width:
        d.line(pts + [pts[0], pts[1]], fill=ink, width=int(width * S), joint='curve')


def star(cx, cy, r0, r1, n, turn=-math.pi / 2):
    return [(cx + math.cos(turn + i * math.pi / n) * (r1 if i % 2 else r0), cy + math.sin(turn + i * math.pi / n) * (r1 if i % 2 else r0)) for i in range(n * 2)]


def text(d, xy, s, size, fill=WHITE, stroke=0, ink=INK, font=VCR, anchor='mm'):
    d.text((xy[0] * S, xy[1] * S), s, font=ImageFont.truetype(font, int(size * S)), fill=fill, stroke_width=int(stroke * S), stroke_fill=ink, anchor=anchor)


# ---------------------------------------------------------------- contadores
def meter(name, icon, accent, marks=True, goal=None):
    """El marco comun: el tubo por dentro es transparente (el relleno va debajo). `goal`: raya de la mision, de 0 (abajo) a 1."""
    img, d, p = canvas(84, 320)
    d.rounded_rectangle([*p(18, 75), *p(66, 318)], 17 * S, fill=(255, 255, 255, 235))
    d.rounded_rectangle([*p(20, 77), *p(64, 316)], 15 * S, fill=INK)
    d.rounded_rectangle([*p(24, 81), *p(60, 312 + .5)], 12 * S, fill=accent)
    d.rectangle([*p(28, 85), *p(56, 315 - .5)], fill=INK)
    hole = Image.new('L', img.size, 255)
    ImageDraw.Draw(hole).rectangle([31 * S, 88 * S, 53 * S - 1, 312 * S - 1], fill=0)
    img.putalpha(ImageChops.multiply(img.getchannel('A'), hole))
    glass = Image.new('RGBA', img.size, (0, 0, 0, 0))
    g = ImageDraw.Draw(glass)
    g.rectangle([33 * S, 88 * S, 37 * S, 312 * S], fill=(255, 255, 255, 70))
    for k in range(1, 10):
        y = 88 + 224 * k / 10
        g.line([*p(46 if k != 5 else 40, y), *p(53, y)], fill=(255, 255, 255, 120), width=2 * S)
    if goal is not None:
        y = 88 + 224 * (1 - goal)
        g.line([*p(31, y), *p(53, y)], fill=(255, 214, 60, 255), width=3 * S)
    img = Image.alpha_composite(img, glass)
    top, d, p = canvas(84, 320)
    icon(d, p)
    top = top.resize((84, 320), Image.LANCZOS)
    out = img.resize((84, 320), Image.LANCZOS)
    out.alpha_composite(outline(top, (255, 255, 255), 5))
    save(out, name + '.png')


def battery():
    def icon(d, p):  # un movil
        d.rounded_rectangle([*p(24, 6), *p(60, 70)], 7 * S, fill=INK)
        d.rounded_rectangle([*p(28, 12), *p(56, 62)], 3 * S, fill=(120, 226, 255, 255))
        poly(d, p, [(45, 16), (32, 40), (41, 40), (38, 58), (53, 32), (43, 32)], (255, 226, 70, 255), 2)
        d.ellipse([*p(39, 63.5), *p(45, 68.5)], fill=(200, 200, 210, 255))
    meter('w10/battery', icon, (74, 84, 110, 255), goal=.3)


def ego():
    def icon(d, p):  # una tele con una corona
        d.rounded_rectangle([*p(12, 26), *p(72, 72)], 8 * S, fill=INK)
        d.rounded_rectangle([*p(18, 32), *p(56, 66)], 5 * S, fill=(255, 122, 24, 255))
        d.ellipse([*p(29, 41), *p(35, 50)], fill=INK)
        d.ellipse([*p(40, 41), *p(46, 50)], fill=INK)
        d.arc([*p(28, 44), *p(47, 61)], 20, 160, fill=INK, width=3 * S)
        for y in (38, 50):
            d.ellipse([*p(60, y), *p(67, y + 7)], fill=(230, 230, 236, 255))
        poly(d, p, [(26, 26), (23, 6), (34, 15), (42, 3), (50, 15), (61, 6), (58, 26)], (255, 210, 50, 255), 3)
    meter('w2x/ego', icon, (255, 96, 30, 255), goal=.5)


def rumors():
    def icon(d, p):  # un tren que cotillea
        d.rounded_rectangle([*p(8, 22), *p(76, 60)], 10 * S, fill=INK)
        d.rounded_rectangle([*p(12, 26), *p(72, 56)], 7 * S, fill=(206, 34, 46, 255))
        d.rectangle([*p(46, 6), *p(60, 26)], fill=INK)
        d.rectangle([*p(49, 9), *p(57, 26)], fill=(90, 90, 104, 255))
        for x in (17, 34):
            d.rounded_rectangle([*p(x, 30), *p(x + 13, 43)], 3 * S, fill=(255, 238, 170, 255))
        for x in (22, 42, 62):
            d.ellipse([*p(x - 9, 52), *p(x + 9, 70)], fill=INK)
            d.ellipse([*p(x - 5, 56), *p(x + 5, 66)], fill=(190, 190, 204, 255))
        poly(d, p, [(56, 34), (70, 38), (70, 50), (56, 48)], (255, 238, 170, 255), 0)
    meter('w14/rumors', icon, (52, 146, 246, 255), goal=.5)


def fuse():
    def icon(d, p):  # la bomba de Whitty
        d.ellipse([*p(16, 22), *p(66, 72)], fill=INK)
        d.ellipse([*p(24, 29), *p(38, 43)], fill=(112, 112, 132, 255))
        d.line([p(56, 28), p(62, 18), p(70, 16)], fill=(210, 180, 120, 255), width=5 * S, joint='curve')
        poly(d, p, star(71, 13, 12, 5, 6), (255, 190, 40, 255), 0)
        poly(d, p, star(71, 13, 7, 3, 6), (255, 250, 210, 255), 0)
    meter('w14/fuse', icon, (232, 116, 26, 255))


def thermometer():
    def icon(d, p):  # una llama y un copo
        flame = [(30, 72), (12, 56), (16, 38), (26, 30), (26, 14), (40, 24), (46, 40), (48, 58)]
        poly(d, p, flame, (255, 96, 26, 255), 4)
        poly(d, p, [(30, 70), (22, 58), (27, 44), (35, 40), (40, 56)], (255, 224, 90, 255), 0)
        for a in range(3):
            x, y = math.cos(a * math.pi / 3 + math.pi / 6) * 17, math.sin(a * math.pi / 3 + math.pi / 6) * 17
            capsule(d, p(61 - x, 28 - y), p(61 + x, 28 + y), 4.6 * S, INK)
        for a in range(3):
            x, y = math.cos(a * math.pi / 3 + math.pi / 6) * 17, math.sin(a * math.pi / 3 + math.pi / 6) * 17
            capsule(d, p(61 - x, 28 - y), p(61 + x, 28 + y), 2.4 * S, (150, 230, 255, 255))
    meter('w13/thermometer', icon, (150, 60, 40, 255), goal=.7)


def applause():
    def icon(d, p):
        pass
    meter('w3x/applause', icon, (40, 170, 190, 255))
    img = Image.open(os.path.join(IMG, 'w3x', 'applause.png')).convert('RGBA')
    n = 84 * S
    top = Image.new('RGBA', (n, n), (0, 0, 0, 0))
    for flip in (False, True):
        top.alpha_composite(hand(int(n * .92), (255, 226, 200, 255), (200, 140, 126, 255), 24 if flip else -24, flip), (max(0, int(n * .04 + (9 if flip else -9) * S)), -2 * S))
    img.alpha_composite(outline(top.resize((78, 78), Image.LANCZOS), (255, 255, 255), 5), (3, 0))
    save(img, 'w3x/applause.png')


# ---------------------------------------------------------------- W11
def clouds():
    for k, (color, shade) in enumerate((((126, 138, 168, 255), (92, 102, 134, 255)), ((104, 116, 150, 255), (74, 84, 118, 255)))):
        img, d, p = canvas(420, 250)
        puffs = [(90, 124, 58), (160, 96, 70), (246, 92, 74), (322, 122, 62), (206, 134, 68), (130, 144, 50), (286, 148, 50)]
        for grow, c in ((6, INK), (0, color)):
            for x, y, r in puffs:
                d.ellipse([*p(x - r - grow, y - r - grow), *p(x + r + grow, y + r + grow)], fill=c)
        for x, y, r in puffs[4:] + puffs[:1] + puffs[3:4]:  # la barriga, mas oscura
            d.chord([*p(x - r, y - r), *p(x + r, y + r)], 35, 145, fill=shade)
        for x, y, r in puffs[1:3]:
            d.arc([*p(x - r + 12, y - r + 12), *p(x + r - 12, y + r - 12)], 200, 275, fill=(206, 214, 234, 255), width=7 * S)
        for x, y in ((92, 206), (142, 222), (198, 214), (254, 226), (308, 208)):  # gotas
            poly(d, p, [(x, y - 17), (x + 8, y + 3), (x + 4, y + 11), (x - 4, y + 11), (x - 8, y + 3)], (112, 196, 255, 255), 3)
        # la cara triste de Sayori: dos ojos y la boca
        for x in (180, 232):
            d.ellipse([*p(x - 6, 92), *p(x + 6, 110)], fill=INK)
        d.arc([*p(190, 116), *p(222, 140)], 200, 340, fill=INK, width=4 * S)
        save(outline(img.resize((420, 250), Image.LANCZOS), (232, 238, 250), 5), 'w11/cloud%s.png' % ('' if k == 0 else '2'))
    # una cortina de lluvia que se repite
    rng = np.random.default_rng(11)
    img = Image.new('RGBA', (256 * 2, 256 * 2), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for _ in range(46):
        x, y, n = rng.integers(0, 512), rng.integers(0, 512), rng.integers(30, 74)
        a = int(rng.integers(70, 190))
        for ox in (-512, 0, 512):
            for oy in (-512, 0, 512):
                d.line([(x + ox, y + oy), (x + ox - n * .22, y + oy + n)], fill=(196, 222, 255, a), width=3)
    save(img, 'w11/rain.png', (256, 256))


def scribble():
    """Blanca, con el tachon negro del video de Young Girl A."""
    rng = np.random.default_rng(5)

    def paint(w, h, f, color):
        img = Image.new('RGBA', (w, h), (236, 240, 244, 255))
        return img

    shaped('w11/scribble', paint, (255, 255, 255), (10, 10, 14))
    path = os.path.join(IMG, 'w11', 'scribble.png')
    sheet = Image.open(path).convert('RGBA')
    import re
    xml = open(path[:-3] + 'xml', encoding='utf-8').read()
    seen = {}
    for x, y, w, h in {tuple(map(int, m)) for m in re.findall(r'x="(\d+)" y="(\d+)" width="(\d+)" height="(\d+)"', xml)}:
        n = 3
        mark = Image.new('RGBA', (w * n, h * n), (0, 0, 0, 0))
        d = ImageDraw.Draw(mark)
        pts = []
        rows = 9
        for r in range(rows + 1):
            t = r / rows
            yy = h * n * (.30 + .40 * t)
            pts.append((w * n * (.05 if r % 2 else .95) + rng.integers(-16, 16), yy + rng.integers(-12, 12)))
        d.line(pts, fill=(8, 8, 12, 255), width=11 * n // 2, joint='curve')
        d.line([(a + 9, b + 8) for a, b in pts[::-1]], fill=(8, 8, 12, 255), width=4 * n, joint='curve')
        sheet.alpha_composite(mark.resize((w, h), Image.LANCZOS), (x, y))
    sheet.save(path)


def error():
    """La flecha roja con una X, como un aviso de error, que se descuadra."""
    rng = np.random.default_rng(12)

    def paint(w, h, f, color):
        yy, xx = np.mgrid[0:h, 0:w]
        base = np.zeros((h, w, 3), np.float32)
        base[...] = (226, 26, 52)
        base[(yy // 4 + f) % 3 == 0] *= .72
        for _ in range(5):
            a = rng.integers(0, h - 10)
            base[a:a + rng.integers(4, 12)] = ((255, 236, 60), (30, 240, 250), (255, 60, 200))[rng.integers(0, 3)]
        return Image.fromarray(np.clip(base, 0, 255).astype(np.uint8), 'RGB')

    shaped('w12/error', paint, (255, 255, 255), (255, 20, 40))
    path = os.path.join(IMG, 'w12', 'error.png')
    sheet = Image.open(path).convert('RGBA')
    import re
    xml = open(path[:-3] + 'xml', encoding='utf-8').read()
    for x, y, w, h in {tuple(map(int, m)) for m in re.findall(r'x="(\d+)" y="(\d+)" width="(\d+)" height="(\d+)"', xml)}:
        mark = Image.new('RGBA', (w * S, h * S), (0, 0, 0, 0))
        d = ImageDraw.Draw(mark)
        c, m, r = w * S / 2, h * S / 2, 27 * S
        for width, col in ((15, INK), (9, WHITE)):
            capsule(d, (c - r, m - r), (c + r, m + r), width * S / 1.6, col)
            capsule(d, (c + r, m - r), (c - r, m + r), width * S / 1.6, col)
        sheet.alpha_composite(mark.resize((w, h), Image.LANCZOS), (x, y))
    sheet.save(path)


# ---------------------------------------------------------------- W12
def eye():
    """El ojo de la mirilla de Monitoring: cinco fotogramas de cerrado a abierto y uno rojo (te ha visto)."""
    ew, eh = 300, 190
    sheet = Image.new('RGBA', (ew * 6, eh), (0, 0, 0, 0))
    for f, (open_, seen) in enumerate(((0, 0), (.3, 0), (.62, 0), (.85, 0), (1, 0), (1, 1))):
        img, d, p = canvas(ew, eh)
        cx, cy, ex, ey = 150, 96, 128, 74
        almond = lambda k, m: [(cx - ex, cy)] + [(cx + math.cos(a) * ex, cy - math.sin(a) ** .8 * ey * k) for a in np.linspace(math.pi * .98, math.pi * .02, 50)] + \
            [(cx + ex, cy)] + [(cx + math.cos(a) * ex, cy + math.sin(a) ** .8 * ey * m) for a in np.linspace(math.pi * .02, math.pi * .98, 50)]
        poly(d, p, almond(1, .8), (64, 40, 108, 255), 7)
        if open_ > 0:
            mask = Image.new('L', img.size, 0)
            ImageDraw.Draw(mask).polygon([p(*q) for q in almond(open_, .8 * open_)], fill=255)
            ball = Image.new('RGBA', img.size, (255, 214, 214, 255) if seen else (246, 240, 255, 255))
            b = ImageDraw.Draw(ball)
            if seen:
                for a in np.linspace(0, math.tau, 15)[:-1]:
                    b.line([p(cx + math.cos(a) * 120, cy + math.sin(a) * 84), p(cx + math.cos(a + .1) * 78, cy + math.sin(a + .1) * 62),
                            p(cx + math.cos(a - .06) * 62, cy + math.sin(a - .06) * 56)], fill=(226, 30, 50, 255), width=3 * S)
            iris = ((226, 20, 50, 255), (255, 96, 110, 255)) if seen else ((40, 58, 190, 255), (92, 150, 255, 255))
            for r, c in ((56, INK), (52, iris[0]), (38, iris[1]), (12 if seen else 25, INK)):
                b.ellipse([*p(cx - r, cy - r), *p(cx + r, cy + r)], fill=c)
            b.ellipse([*p(cx - 34, cy - 36), *p(cx - 14, cy - 16)], fill=WHITE)
            b.ellipse([*p(cx + 14, cy + 14), *p(cx + 23, cy + 23)], fill=(255, 255, 255, 220))
            img.paste(ball, (0, 0), mask)
            d.line([p(*q) for q in almond(open_, .8 * open_)] + [p(cx - ex, cy)], fill=INK, width=6 * S, joint='curve')
        for a in (.5, .85, 1.2, 1.57, 1.94, 2.3, 2.65):
            k = max(open_, .0)
            x, y = cx + math.cos(a) * ex, cy - math.sin(a) ** .8 * ey * (k if k > 0 else -.8)
            capsule(d, p(x, y), p(x + math.cos(a) * 16, y - math.sin(a) * 17 * (1 if k > 0 else -1)), 4 * S, INK)
        sheet.paste(outline(img.resize((ew, eh), Image.LANCZOS), (255, 70, 190) if not seen else (255, 40, 60), 7), (ew * f, 0))
    save(sheet, 'w12/eye.png')


# ---------------------------------------------------------------- W13
def key():
    img, d, p = canvas(190, 190)
    brass, dark, light = (226, 176, 66, 255), (160, 112, 30, 255), (255, 232, 150, 255)
    for grow, c in ((6, INK), (0, brass)):
        for s in (-1, 1):
            d.ellipse([*p(95 + s * 48 - 40 - grow, 95 - 34 - grow), *p(95 + s * 48 + 40 + grow, 95 + 34 + grow)], fill=c)
        d.ellipse([*p(95 - 24 - grow, 95 - 24 - grow), *p(95 + 24 + grow, 95 + 24 + grow)], fill=c)
    for s in (-1, 1):
        d.ellipse([*p(95 + s * 52 - 20, 95 - 16), *p(95 + s * 52 + 20, 95 + 16)], fill=INK)
        d.arc([*p(95 + s * 48 - 35, 95 - 29), *p(95 + s * 48 + 35, 95 + 29)], 190, 290, fill=light, width=5 * S)
        d.arc([*p(95 + s * 48 - 35, 95 - 29), *p(95 + s * 48 + 35, 95 + 29)], 20, 110, fill=dark, width=5 * S)
    d.ellipse([*p(95 - 13, 95 - 13), *p(95 + 13, 95 + 13)], fill=dark, outline=INK, width=4 * S)
    d.ellipse([*p(95 - 5, 95 - 5), *p(95 + 5, 95 + 5)], fill=INK)
    save(outline(img.resize((190, 190), Image.LANCZOS), (255, 246, 210), 7), 'w13/key.png')


def pills():
    for name, top, low, ring in (('w13/pill', (236, 66, 66, 255), (250, 246, 240, 255), (255, 255, 255)), ('w13/pill-bad', (92, 30, 128, 255), (150, 226, 60, 255), (200, 255, 90))):
        frames = []
        for f in range(4):
            n = 150
            img, d, p = canvas(n, n)
            tilt = math.radians(-38 + (0, 5, 0, -5)[f])
            ax, ay = math.cos(tilt) * 32, math.sin(tilt) * 32
            c = n / 2
            capsule(d, p(c - ax, c - ay), p(c + ax, c + ay), 33 * S, INK)
            capsule(d, p(c - ax, c - ay), p(c + ax, c + ay), 28 * S, low)
            half = Image.new('RGBA', img.size, (0, 0, 0, 0))
            capsule(ImageDraw.Draw(half), p(c - ax, c - ay), p(c + ax, c + ay), 28 * S, top)
            mask = Image.new('L', img.size, 0)
            nx, ny = -math.sin(tilt) * 90, math.cos(tilt) * 90
            ImageDraw.Draw(mask).polygon([p(c + nx, c + ny), p(c - nx, c - ny), p(c - nx - ax * 4, c - ny - ay * 4), p(c + nx - ax * 4, c + ny - ay * 4)], fill=255)
            img.paste(half, (0, 0), ImageChops.multiply(mask, half.getchannel('A')))
            d = ImageDraw.Draw(img)
            d.line([p(c - math.sin(tilt) * 28, c + math.cos(tilt) * 28), p(c + math.sin(tilt) * 28, c - math.cos(tilt) * 28)], fill=INK, width=4 * S)
            capsule(d, p(c - ax * 1.1 + math.sin(tilt) * 15, c - ay * 1.1 - math.cos(tilt) * 15), p(c - ax * .3 + math.sin(tilt) * 15, c - ay * .3 - math.cos(tilt) * 15), 4 * S, (255, 255, 255, 210))
            if 'bad' in name:
                x, y = c + ax * .62, c + ay * .62  # una calavera chica
                d.ellipse([*p(x - 12, y - 13), *p(x + 12, y + 8)], fill=INK)
                d.rectangle([*p(x - 7, y + 4), *p(x + 7, y + 13)], fill=INK)
                for s in (-1, 1):
                    d.ellipse([*p(x + s * 5 - 3.4, y - 6), *p(x + s * 5 + 3.4, y + 1)], fill=low)
            frames.append(outline(img.resize((n, n), Image.LANCZOS), ring, 7, (170, 40, 220) if 'bad' in name else (80, 255, 140)))
        same_for_all(name, frames)


def shells():
    img = Image.new('RGBA', (92, 72), (0, 0, 0, 0))
    for k, (red, brass, shine) in enumerate((((214, 40, 40, 255), (236, 190, 70, 255), (255, 150, 140, 255)), ((66, 62, 72, 200), (92, 88, 98, 200), (100, 96, 108, 200)))):
        one, d, p = canvas(46, 72)
        d.rounded_rectangle([*p(8, 5), *p(38, 66)], 6 * S, fill=INK)
        d.rounded_rectangle([*p(11, 8), *p(35, 50)], 4 * S, fill=red)
        d.rectangle([*p(11, 46), *p(35, 63)], fill=brass)
        d.rectangle([*p(8, 44), *p(38, 47)], fill=INK)
        d.rectangle([*p(15, 12), *p(19, 42)], fill=shine)
        if k:
            for a, b in (((13, 14), (33, 58)), ((33, 14), (13, 58))):
                capsule(d, p(*a), p(*b), 2 * S, INK)
        img.paste(outline(one.resize((46, 72), Image.LANCZOS), (255, 255, 255) if not k else (120, 116, 128), 3), (46 * k, 0))
    save(img, 'w13/shells.png')
    # el escopetazo: un punado de perdigones con fuego
    img, d, p = canvas(150, 110)
    rng = np.random.default_rng(3)
    glow = Image.new('RGBA', img.size, (0, 0, 0, 0))
    g = ImageDraw.Draw(glow)
    for _ in range(11):
        x, y, r = 40 + rng.random() * 78, 24 + rng.random() * 62, 6 + rng.random() * 4
        capsule(g, p(x + 26, y), p(x, y), r * 1.5 * S, (255, 150, 30, 200))
        d.ellipse([*p(x - r - 2, y - r - 2), *p(x + r + 2, y + r + 2)], fill=INK)
        d.ellipse([*p(x - r, y - r), *p(x + r, y + r)], fill=(120, 116, 128, 255))
        d.ellipse([*p(x - r * .6, y - r * .7), *p(x, y - r * .1)], fill=(240, 240, 250, 255))
    glow = glow.filter(ImageFilter.GaussianBlur(3 * S))
    glow.alpha_composite(img)
    save(glow, 'w13/shot.png', (150, 110))


def trial():
    # el cartel de una mentira y el sello
    img, d, p = canvas(560, 130)
    poly(d, p, [(20, 24), (544, 10), (556, 104), (8, 122)], (16, 10, 18, 255), 0)
    poly(d, p, [(28, 31), (537, 18), (548, 97), (17, 114)], (196, 20, 44, 255), 0)
    poly(d, p, [(34, 37), (531, 25), (541, 91), (24, 107)], (26, 14, 22, 255), 0)
    save(img, 'w13/lie.png', (560, 130))
    img, d, p = canvas(560, 300)
    pts = []
    rng = np.random.default_rng(6)
    for i in range(34):
        a = i / 34 * math.tau
        r = 1 if i % 2 == 0 else .74 + rng.random() * .08
        pts.append((280 + math.cos(a) * 266 * r, 150 + math.sin(a) * 138 * r))
    poly(d, p, pts, (255, 255, 255, 255), 9)
    font = os.path.join(FONTS, 'copypaste-despair.ttf')
    d.text(p(280, 150), 'OBJECTION!', font=ImageFont.truetype(font, 72 * S), fill=(224, 22, 44, 255), stroke_width=5 * S, stroke_fill=INK, anchor='mm')
    save(img.rotate(6, Image.BICUBIC), 'w13/objection.png', (560, 300))


def laugh():
    for k, (word, color) in enumerate((('HA', (57, 224, 210, 255)), ('HAHA', (255, 110, 190, 255)))):
        w = 170 if k == 0 else 300
        img, d, p = canvas(w, 130)
        d.text(p(w / 2, 66), word, font=ImageFont.truetype(os.path.join(FONTS, 'ddto-riffic.ttf'), 92 * S), fill=color, stroke_width=6 * S, stroke_fill=INK, anchor='mm')
        save(outline(img.resize((w, 130), Image.LANCZOS), (255, 255, 255), 7), 'w13/laugh%s.png' % ('' if k == 0 else '2'))


# ---------------------------------------------------------------- W14
def markov_eyes():
    rng = np.random.default_rng(14)
    n = 230
    img, d, p = canvas(n, 170)
    halo = Image.new('RGBA', img.size, (0, 0, 0, 0))
    ImageDraw.Draw(halo).ellipse([*p(4, 6), *p(226, 164)], fill=(20, 0, 6, 235))
    halo = halo.filter(ImageFilter.GaussianBlur(8 * S))
    halo.alpha_composite(img)
    d = ImageDraw.Draw(halo)
    almond = [(115 + math.cos(a) * 96, 85 + math.sin(a) * (56 if math.sin(a) < 0 else 46)) for a in np.linspace(0, math.tau, 80)]
    poly(d, p, almond, (246, 232, 226, 255), 6)
    for a in np.linspace(0, math.tau, 19)[:-1]:
        q = a + rng.random() * .2
        d.line([p(115 + math.cos(q) * 90, 85 + math.sin(q) * 46), p(115 + math.cos(q + .12) * 66, 85 + math.sin(q + .12) * 36), p(115 + math.cos(q) * 46, 85 + math.sin(q) * 34)],
               fill=(200, 16, 30, 255), width=3 * S, joint='curve')
    for r, c in ((40, INK), (36, (24, 116, 60, 255)), (26, (60, 200, 96, 255)), (10, INK)):
        d.ellipse([*p(115 - r, 85 - r), *p(115 + r, 85 + r)], fill=c)
    d.ellipse([*p(94, 60), *p(108, 74)], fill=WHITE)
    save(halo, 'w14/eye.png', (n, 170))


def chat():
    lines = (('Did you hear?', 0), ('No way!!', 1), ('Oh Miku!', 1), ('Pass it on', 0), ("That's not true!", 1), ('GOSSIP!', 0))
    font = os.path.join(FONTS, 'arial-rounded-mt-bold.ttf')
    for k, (words, gray) in enumerate(lines):
        w = int(ImageFont.truetype(font, 46).getlength(words)) + 74
        img, d, p = canvas(w, 112)
        color = (72, 74, 84, 255) if gray else (30, 140, 255, 255)
        d.polygon([p(w - 52, 74), p(w - 14, 106), p(w - 26, 62)] if not gray else [p(52, 74), p(14, 106), p(26, 62)], fill=color)
        d.rounded_rectangle([*p(8, 8), *p(w - 8, 84)], 36 * S, fill=color)
        d.text(p(w / 2, 45), words, font=ImageFont.truetype(font, 46 * S), fill=WHITE, anchor='mm')
        save(outline(img.resize((w, 112), Image.LANCZOS), (10, 10, 16), 7), 'w14/chat%d.png' % k)


def quiz():
    """La tarjeta del Quiz Time y las tres letras."""
    img, d, p = canvas(560, 250)
    d.rounded_rectangle([*p(4, 4), *p(556, 246)], 18 * S, fill=INK)
    d.rounded_rectangle([*p(12, 12), *p(548, 238)], 12 * S, fill=(255, 252, 240, 255))
    d.rounded_rectangle([*p(12, 12), *p(548, 66)], 12 * S, fill=(232, 20, 48, 255))
    d.rectangle([*p(12, 44), *p(548, 66)], fill=(232, 20, 48, 255))
    d.line([*p(12, 67), *p(548, 67)], fill=INK, width=5 * S)
    text(d, (280, 40), 'QUIZ TIME!', 42, (255, 232, 70, 255), 3)
    save(img, 'w14/quiz.png', (560, 250))
    for k, color in enumerate(((58, 150, 255, 255), (255, 190, 30, 255), (60, 206, 110, 255))):
        img, d, p = canvas(150, 150)
        d.ellipse([*p(6, 6), *p(144, 144)], fill=INK)
        d.ellipse([*p(13, 13), *p(137, 137)], fill=color)
        d.arc([*p(24, 24), *p(126, 126)], 195, 260, fill=(255, 255, 255, 220), width=8 * S)
        text(d, (76, 78), 'ABC'[k], 92, WHITE, 5)
        same = outline(img.resize((150, 150), Image.LANCZOS), (255, 255, 255), 7)
        same_for_all('w14/quiz-' + 'abc'[k], [same, same])


def interference():
    rng = np.random.default_rng(99)
    for k in range(3):
        w, h = 460, 120
        cell = 8
        grain = rng.integers(0, 255, (h // cell, w // cell, 3)).astype(np.uint8)
        a = np.asarray(Image.fromarray(grain, 'RGB').resize((w, h), Image.NEAREST)).copy()
        for _ in range(5):
            y = rng.integers(0, h // 12) * 12
            a[y:y + 12] = ((250, 250, 250), (20, 20, 24), (230, 40, 60), (40, 120, 255))[rng.integers(0, 4)]
        a[::4] = (a[::4] * .5).astype(np.uint8)
        alpha = np.full((h, w), 235, np.uint8)
        for y in range(0, h, 12):
            cut = rng.integers(0, 60)
            alpha[y:y + 12, :cut] = 0
            alpha[y:y + 12, w - rng.integers(1, 60):] = 0
        save(Image.fromarray(np.dstack([a, alpha]), 'RGBA'), 'w14/glitch%d.png' % k)


def duck():
    """El pato de Duck Hunt visto de lado, en pixeles, con su mira tachada: no se toca."""
    rows = ['................', '.....kkkk.......', '....kggggk......', '....kgwkgk......', '....kggggkoo....', '.....kwwkkoook..', '..k..kbbbk......', '.kbkkbbbbbk.....',
            '.kbbbbddbbbk....', '..kbbdddbbbk....', '..kkbbddbbk.....', '....kkbbbk......', '......kkk.......', '......o.o.......', '.....oo.oo......', '................']
    pal = {'k': INK, 'g': (30, 130, 70, 255), 'w': WHITE, 'o': (255, 150, 30, 255), 'b': (150, 96, 60, 255), 'd': (96, 56, 36, 255)}
    im = Image.new('RGBA', (16, 16), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c != '.':
                im.putpixel((x, y), pal[c])
    frames = []
    for f in range(2):
        big = Image.new('RGBA', (160, 160), (0, 0, 0, 0))
        big.paste(im.resize((144, 144), Image.NEAREST), (8, 8 + f * 6))
        d = ImageDraw.Draw(big)
        for w, c in ((13, INK), (7, (255, 40, 56, 255))):
            d.line([(122, 122), (154, 154)], fill=c, width=w)
            d.line([(154, 122), (122, 154)], fill=c, width=w)
        frames.append(outline(big, (255, 255, 255), 7, (255, 30, 50)))
    same_for_all('w14/duck', frames)


def stomp():
    """La bota de MX, que cae de punta (se dibuja mirando a la izquierda)."""
    img, d, p = canvas(230, 210)
    boot = [(84, 4), (164, 4), (168, 110), (214, 128), (220, 176), (38, 176), (12, 160), (22, 124), (78, 108)]
    poly(d, p, boot, (118, 58, 26, 255), 9)
    poly(d, p, [(92, 12), (112, 12), (106, 112), (42, 134), (34, 146), (28, 142), (34, 130), (84, 114)], (176, 96, 48, 255), 0)
    poly(d, p, [(14, 170), (220, 170), (216, 200), (22, 200)], (52, 30, 24, 255), 8)
    for x in range(34, 210, 28):
        d.rectangle([*p(x, 184), *p(x + 14, 198)], fill=INK)
    poly(d, p, [(80, 2), (168, 2), (166, 34), (82, 34)], (30, 60, 170, 255), 8)
    save(outline(img.resize((230, 210), Image.LANCZOS), (255, 60, 40), 7, (255, 30, 20)), 'w14/stomp.png')


# ---------------------------------------------------------------- W1X
def bomb():
    img, d, p = canvas(130, 140)
    d.line([p(78, 40), p(88, 20), p(104, 18)], fill=INK, width=13 * S, joint='curve')
    d.line([p(78, 40), p(88, 20), p(104, 18)], fill=(222, 190, 130, 255), width=6 * S, joint='curve')
    d.ellipse([*p(12, 36), *p(106, 130)], fill=INK)
    d.ellipse([*p(18, 42), *p(100, 124)], fill=(44, 42, 58, 255))
    d.chord([*p(18, 42), *p(100, 124)], 20, 150, fill=(26, 24, 36, 255))
    d.ellipse([*p(32, 54), *p(52, 72)], fill=(210, 210, 226, 255))
    d.polygon([p(64, 36), p(88, 46), p(82, 58), p(60, 48)], fill=(90, 88, 108, 255), outline=INK, width=4 * S)
    for r0, r1, c in ((21, 9, (255, 120, 24, 255)), (13, 5, (255, 236, 130, 255))):
        poly(d, p, star(108, 17, r0, r1, 7), c, 0)
    save(outline(img.resize((130, 140), Image.LANCZOS), (255, 255, 255), 5, (255, 90, 20)), 'w1x/bomb.png')


# ---------------------------------------------------------------- W2X
def badge(ring, inside, alpha=255):
    img, d, p = canvas(120, 120)
    d.ellipse([*p(4, 4), *p(116, 116)], fill=INK)
    d.ellipse([*p(9, 9), *p(111, 111)], fill=ring)
    d.ellipse([*p(18, 18), *p(102, 102)], fill=inside + (alpha,))
    return img


def burst(name, colors):
    img, d, p = canvas(180, 180)
    for i in range(12):
        a = i / 12 * math.tau + .13
        r0, r1 = (56, 84) if i % 2 else (58, 74)
        capsule(d, p(90 + math.cos(a) * r0, 90 + math.sin(a) * r0), p(90 + math.cos(a) * r1, 90 + math.sin(a) * r1), 3.4 * S, colors[i % 2])
    save(img, name, (180, 180))


def leek():
    def draw(img, white, green, dark):
        d = ImageDraw.Draw(img)
        p = lambda x, y: (x * S, y * S)
        for grow, on in ((4, True), (0, False)):
            capsule(d, p(33, 88), p(62, 58), (9 + grow) * S, INK if on else white)
            for tip in ((92, 20), (102, 38), (78, 20)):
                poly(d, p, [(56, 58), (tip[0] - 5, tip[1] - 3), (tip[0] + 5, tip[1] + 6), (68, 66)], INK if on else green, 0)
        for tip in ((90, 24), (98, 40)):
            d.line([p(62, 60), p(*tip)], fill=dark, width=3 * S)
        for x, y in ((24, 92), (28, 98), (34, 100)):
            d.line([p(32, 90), p(x, y)], fill=INK, width=int(2.4 * S))
        return img
    save(draw(badge((57, 224, 150, 255), (16, 70, 60)), (244, 250, 236, 255), (96, 206, 82, 255), (44, 140, 50, 255)), 'w2x/leek.png', (120, 120))
    save(draw(badge((150, 160, 170, 255), (40, 48, 58), 230), (190, 198, 204, 255), (130, 140, 146, 255), (90, 100, 108, 255)), 'w2x/leek-strum.png', (120, 120))
    burst('w2x/leek-burst.png', ((255, 255, 255, 255), (120, 255, 140, 255)))


def lasagna():
    layers = ((196, 60, 26, 255), (246, 206, 96, 255), (168, 40, 22, 255), (250, 222, 130, 255), (190, 54, 26, 255))

    def slab(w, h, face):
        img, d, p = canvas(w, h)
        top = h * .26
        poly(d, p, [(w * .10, top), (w * .30, 8), (w * .96, 8), (w * .90, top)], (252, 210, 92, 255), 6)
        n = len(layers)
        for k, c in enumerate(layers):
            y0, y1 = top + (h - 12 - top) * k / n, top + (h - 12 - top) * (k + 1) / n
            wave = [(w * .06 + (w * .84) * i / 14, y0 + (3.4 if i % 2 else -3.4) * (1 if k else 0)) for i in range(15)]
            d.polygon([p(*q) for q in wave + [(w * .90, y1), (w * .06, y1)]], fill=c)
        d.line([p(w * .06, top), p(w * .06, h - 12), p(w * .90, h - 12), p(w * .90, top), p(w * .06, top)], fill=INK, width=6 * S, joint='curve')
        d.polygon([p(w * .90, top), p(w * .96, 8), p(w * .96, h - 12 - top * .6), p(w * .90, h - 12)], fill=(140, 34, 18, 255), outline=INK, width=5 * S)
        for x, n_ in ((.2, 26), (.45, 40), (.7, 30)):  # queso que chorrea
            capsule(d, p(w * x, top), p(w * x, top + h * .012 * n_), w * .025 * S, (252, 210, 92, 255))
        if face:  # los ojos de Gorefield
            for x in (.34, .62):
                d.ellipse([*p(w * x - w * .085, h * .44), *p(w * x + w * .085, h * .44 + w * .20)], fill=INK)
                d.ellipse([*p(w * x - w * .028, h * .50), *p(w * x + w * .028, h * .50 + w * .056)], fill=(255, 60, 40, 255))
        return img
    save(outline(slab(330, 220, False).resize((330, 220), Image.LANCZOS), (255, 236, 190), 5), 'w2x/lasagna.png')
    frames = [outline(slab(150, 132, True).rotate(a, Image.BICUBIC).resize((150, 132), Image.LANCZOS), (255, 255, 255), 7, (255, 40, 30)) for a in (0, 3, 0, -3)]
    same_for_all('w2x/lasagna-note', frames)


# ---------------------------------------------------------------- WL y W3X
def heart_points(cx, cy, r):
    pts = []
    for i in range(60):
        t = i / 60 * math.tau
        pts.append((cx + r * 16 * math.sin(t) ** 3 / 17, cy - r * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) / 17))
    return pts


def hearts():
    crack = [(75, 28), (64, 56), (84, 72), (66, 94), (78, 130)]
    frames = []
    for f in range(4):
        img = Image.new('RGBA', (150 * S, 150 * S), (0, 0, 0, 0))
        gap = (4, 6, 8, 6)[f]
        for side in (-1, 1):
            half, d, p = canvas(150, 150)
            poly(d, p, heart_points(75, 74, 58), (255, 40, 140, 255), 6)
            d.arc([*p(32, 34), *p(66, 66)], 180, 270, fill=(255, 190, 226, 255), width=6 * S)
            mask = Image.new('L', half.size, 0)
            edge = [p(*q) for q in crack]
            ImageDraw.Draw(mask).polygon(([p(-10, 0)] + [p(75, 0)] + edge + [p(75, 150), p(-10, 150)]) if side < 0 else ([p(160, 0)] + [p(75, 0)] + edge + [p(75, 150), p(160, 150)]), fill=255)
            half.putalpha(ImageChops.multiply(half.getchannel('A'), mask))
            ImageDraw.Draw(half).line(edge, fill=INK, width=5 * S, joint='curve')
            half = half.rotate(side * -4, Image.BICUBIC)
            img.alpha_composite(half, (max(0, side * gap * S), 0), (max(0, -side * gap * S), 0))
        frames.append(outline(img.resize((150, 150), Image.LANCZOS), (255, 255, 255), 7, (30, 10, 20)))
    same_for_all('wl/heart', frames)
    # So Sorry: el mismo, azul y triste
    blue = []
    for im in frames:
        a = np.asarray(im).astype(np.int16)
        rgb = a[..., :3].copy()
        rgb = np.stack([a[..., 0] * .25 + a[..., 1] * .5, a[..., 0] * .45 + a[..., 1] * .4, a[..., 2] * .4 + a[..., 0] * .75], -1)
        blue.append(Image.fromarray(np.dstack([np.clip(rgb, 0, 255), a[..., 3]]).astype(np.uint8), 'RGBA'))
    same_for_all('w3x/heart', blue)
    img = Image.new('RGBA', (88, 44), (0, 0, 0, 0))
    for k, color in enumerate(((70, 226, 200, 255), (52, 54, 74, 220))):
        one, d, p = canvas(44, 44)
        poly(d, p, heart_points(22, 21, 17), color, 4)
        if not k:
            d.ellipse([*p(10, 11), *p(17, 18)], fill=(230, 255, 250, 255))
        img.paste(outline(one.resize((44, 44), Image.LANCZOS), (255, 255, 255) if not k else (110, 112, 134), 3), (44 * k, 0))
    save(img, 'w3x/hp.png')


def hands():
    def both(img, skin, shade):
        size = int(img.width * .86)
        for flip in (False, True):
            img.alpha_composite(hand(size, skin, shade, 24 if flip else -24, flip), (max(0, int(img.width / 2 - size / 2 + (11 if flip else -11) * S)), int(img.width / 2 - size / 2 - S)))
        return img
    save(both(badge((255, 120, 200, 255), (74, 20, 84)), (255, 228, 205, 255), (196, 140, 130, 255)), 'w3x/hands.png', (120, 120))
    save(both(badge((150, 160, 170, 255), (40, 48, 58), 230), (170, 178, 186, 255), (110, 118, 128, 255)), 'w3x/hands-strum.png', (120, 120))
    burst('w3x/hands-burst.png', ((255, 240, 130, 255), (255, 130, 210, 255)))


def broken_hud():
    """Los trozos del HUD roto de World of Chaos: ventanas grises con letras que no dicen nada."""
    rng = np.random.default_rng(31)
    for k, words in enumerate(('Sc0re: ????', 'M1sses: -1', 'NULL', 'just monika')):
        w, h = (330, 96) if k < 3 else (380, 96)
        img, d, p = canvas(w, h)
        d.rectangle([*p(3, 3), *p(w - 3, h - 3)], fill=(192, 192, 200, 255), outline=INK, width=3 * S)
        d.rectangle([*p(8, 8), *p(w - 8, 32)], fill=(16, 30, 150, 255))
        d.text(p(15, 20), 'hud.exe', font=ImageFont.truetype(VCR, 18 * S), fill=WHITE, anchor='lm')
        d.rectangle([*p(w - 30, 11), *p(w - 12, 29)], fill=(192, 192, 200, 255), outline=INK, width=2 * S)
        d.text(p(w - 21, 20), 'x', font=ImageFont.truetype(VCR, 18 * S), fill=INK, anchor='mm')
        d.text(p(w / 2, 64), words, font=ImageFont.truetype(VCR, 34 * S), fill=INK, anchor='mm')
        img = np.asarray(img.resize((w, h), Image.LANCZOS)).copy()
        for _ in range(4):  # trozos corridos
            y = int(rng.integers(0, h - 12))
            img[y:y + int(rng.integers(5, 12))] = np.roll(img[y:y + 1], int(rng.integers(-26, 26)), 1)
        save(Image.fromarray(img, 'RGBA'), 'w3x/hud%d.png' % k)


# ---------------------------------------------------------------- sonidos
def sounds():
    rate = 44100
    rng = np.random.default_rng(1013)
    time = lambda s: np.arange(int(rate * s)) / rate
    peak = lambda x, v: x / np.abs(x).max() * v
    sweep = lambda f: np.sin(math.tau * np.cumsum(f) / rate)

    def band(n, mid, width):
        spec = np.fft.rfft(rng.normal(0, 1, n))
        f = np.fft.rfftfreq(n, 1 / rate)
        x = np.fft.irfft(spec * np.exp(-((np.log(f + 1) - math.log(mid)) / width) ** 2), n)
        return x / np.abs(x).max()

    def notes(t, list_, decay=13, wave=np.sin):
        return sum(np.where(t > d, wave(math.tau * f * np.maximum(0, t - d)) * np.exp(-np.maximum(0, t - d) * decay), 0) for f, d in list_)

    square = lambda x: np.sign(np.sin(x)) * .5
    t = time(.28); sound('w10/recharge.ogg', peak(notes(t, ((988, 0), (1319, .07))), .4))
    t = time(1.1); sound('w10/shutdown.ogg', peak(notes(t, ((880, 0), (659, .16), (440, .32), (220, .5)), 5), .5))
    # la llave de cuerda: un trinquete
    t = time(.16); sound('w13/wind.ogg', peak(sum(np.where(t > d, np.exp(-np.maximum(0, t - d) * 210), 0) for d in (0, .035, .07, .1)) * band(len(t), 3000, .5), .7))
    t = time(.7); sound('w13/spring.ogg', peak(sweep(240 + 200 * np.sin(math.tau * 17 * t) * np.exp(-t * 3)) * np.exp(-t * 5) + .4 * band(len(t), 900, .5) * np.exp(-t * 20), .7))
    # la pastilla buena y la mala
    t = time(.4); sound('w13/pill.ogg', peak(notes(t, ((784, 0), (1047, .05), (1568, .1))), .45))
    t = time(.6); sound('w13/pill-bad.ogg', peak(sweep(300 * np.exp(-t * 3) + 60) * np.exp(-t * 6) * (.6 + .4 * np.sign(np.sin(math.tau * 22 * t))), .6))
    # la escopeta: cargar, tiro
    t = time(.42); sound('w13/pump.ogg', peak(sum(np.where(t > d, np.exp(-np.maximum(0, t - d) * 60), 0) * g for d, g in ((0, .8), (.17, 1))) * band(len(t), 1500, .5), .75))
    t = time(.9); sound('w13/shot.ogg', peak(band(len(t), 500, 1.1) * np.exp(-t * 7) + sweep(90 * np.exp(-t * 8) + 34) * np.exp(-t * 6), .9))
    # protesto: golpe de mazo con brillo
    t = time(.8); sound('w13/objection.ogg', peak(band(len(t), 340, .6) * np.exp(-t * 18) + .5 * notes(t, ((440, .02), (554, .02), (659, .02), (880, .02)), 5, square), .7))
    t = time(.5); sound('w13/lie.ogg', peak(notes(t, ((311, 0), (294, .11)), 9, square), .45))
    # risa: seis sílabas que bajan
    t = time(1.3)
    x = sum(np.where((t > d) & (t < d + .13), sweep(np.full(len(t), f)) * np.sin(np.clip((t - d) / .13, 0, 1) * math.pi) + .3 * np.where((t > d) & (t < d + .04), band(len(t), 3000, .7), 0), 0)
            for f, d in ((1175, 0), (1109, .19), (1047, .38), (988, .57), (932, .76), (880, .95)))
    sound('w13/laugh.ogg', peak(x, .5))
    # el hielo que enfria y el termometro
    t = time(.45); sound('w13/chill.ogg', peak(notes(t, ((2093, 0), (2637, .04), (3136, .08)), 11) + .2 * band(len(t), 6000, .4) * np.exp(-t * 10), .4))
    # la bomba: mecha, golpe de vuelta, explosion
    t = time(.18); sound('w1x/return.ogg', peak(band(len(t), 700, .5) * np.exp(-t * 40) + sweep(700 * np.exp(-t * 14) + 200) * np.exp(-t * 22), .8))
    t = time(1.0); sound('w1x/boom.ogg', peak(band(len(t), 130, .9) * np.exp(-t * 5) + sweep(80 * np.exp(-t * 5) + 28) * np.exp(-t * 4), .9))
    # el ojo que se abre, esconderse y pillado
    t = time(.55); sound('w12/open.ogg', peak(sweep(180 + 520 * t) * np.sin(np.clip(t / .55, 0, 1) * math.pi) + .3 * band(len(t), 2200, .5) * np.exp(-t * 9), .5))
    t = time(.3); sound('w12/hide.ogg', peak(band(len(t), 1100, .7) * np.sin(np.clip(t / .3, 0, 1) * math.pi) ** 2, .55))
    t = time(.6); sound('w12/caught.ogg', peak(notes(t, ((740, 0), (698, .02), (1480, .0)), 6, square) + .3 * band(len(t), 3000, .6) * np.exp(-t * 12), .55))
    t = time(.26); sound('w12/error.ogg', peak(notes(t, ((220, 0), (233, 0)), 10, square), .45))
    # el quiz
    t = time(.6); sound('w14/quiz.ogg', peak(notes(t, ((523, 0), (659, .09), (784, .18), (1047, .27)), 9), .5))
    t = time(.6); sound('w14/right.ogg', peak(notes(t, ((988, 0), (1319, .12)), 7), .5))
    t = time(.8); sound('w14/wrong.ogg', peak(square(math.tau * 131 * t) * np.exp(-t * 3) * (t < .7), .5))
    t = time(.5); sound('w14/message.ogg', peak(notes(t, ((1175, 0), (880, .1)), 12), .35))
    t = time(1.6); sound('w14/derail.ogg', peak(band(len(t), 420, 1.2) * np.exp(-t * 2.4) * (.6 + .4 * np.sign(np.sin(math.tau * 12 * t))) + sweep(160 * np.exp(-t * 2) + 30) * np.exp(-t * 2), .85))
    t = time(.8); sound('w14/stomp.ogg', peak(band(len(t), 90, .8) * np.exp(-t * 8) + sweep(110 * np.exp(-t * 11) + 30) * np.exp(-t * 7), .95))
    # el puerro, el corazon roto, la lasana y los aplausos
    t = time(.3); sound('w2x/leek.ogg', peak(sweep(500 + 900 * t / .3) * np.exp(-t * 9) + .3 * band(len(t), 1800, .5) * np.exp(-t * 26), .5))
    t = time(.5); sound('w2x/splat.ogg', peak(band(len(t), 420, .7) * np.exp(-t * 14) + .5 * band(len(t), 1500, .6) * np.exp(-t * 30), .8))
    t = time(.5); sound('wl/break.ogg', peak(band(len(t), 4200, .5) * sum(np.where(t > d, np.exp(-np.maximum(0, t - d) * 40), 0) for d in (0, .05, .09, .17)) + .4 * sweep(500 * np.exp(-t * 6) + 90) * np.exp(-t * 9), .6))
    t = time(.3); hit = sum(np.where(t > d, np.exp(-np.maximum(0, t - d) * k), 0) * g for d, k, g in ((0, 170, .7), (.010, 170, .8), (.019, 42, 1)))
    sound('w3x/clap.ogg', peak(band(len(t), 1500, .55) * hit, .85))

    # Return by Death: la cinta que rebobina (chirridos que suben y bajan muy deprisa, con soplido)
    t = time(1.5)
    x = sweep(900 + 700 * np.sin(math.tau * 9 * t) + 900 * t) * (.55 + .45 * np.sin(math.tau * 23 * t)) + .5 * band(len(t), 3200, .5)
    sound('items/rewind.ogg', peak(x * np.clip(t / .08, 0, 1) * np.clip((1.5 - t) / .25, 0, 1), .45))


# battery, ego, rumors, fuse, thermometer y applause ya no se dibujan: los contadores son la barra de Whitty (tools/build_mechanics_art.py)
ALL = (clouds, scribble, error, eye, key, pills, shells, trial, laugh, markov_eyes, chat, quiz, interference, duck, stomp, bomb,
       leek, lasagna, hearts, hands, broken_hud, sounds)
if __name__ == '__main__':
    for f in ALL:
        if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]:
            f()
    print('hecho')
    import build_mechanics_art  # los dibujos que el usuario eligio de otros mods o simplificados, encima de los de aqui (24/12)
    build_mechanics_art.main()
