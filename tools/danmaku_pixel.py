"""Pixel art de los jefes y de los enemigos antiguos del minijuego danmaku con el estilo de Touhou Tales of Danmaku
(06/12/2026): figuras pequenas y cabezonas, contorno de color (el tono oscuro de cada zona, no negro), luz arriba a la
izquierda con 3 tonos por zona y lineas oscuras entre piezas. Diseno nuestro: solo se imita el estilo.

Lo usa tools/build_danmaku.py:
    BOSSES[id](f) -> imagen de 40x40, fotograma f de BOSS_FRAMES
    ENEMIES[tipo](f) -> imagen de 32x32, fotograma f de ENEMY_FRAMES
"""
import math

import numpy as np
from PIL import Image, ImageDraw

BOSS_SIZE = 40
BOSS_FRAMES = 4
ENEMY_SIZE = 32
ENEMY_FRAMES = 4


def hx(h):
    h = h.lstrip('#')
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


def mix(a, b, k):
    return tuple(int(round(a[i] + (b[i] - a[i]) * k)) for i in range(3)) + (255,)


def lit(c, k=0.42):
    return mix(c, (255, 255, 255), k)


def shadow(c, k=0.3):
    """Sombra algo azulada, como las de ToD."""
    return (int(c[0] * (1 - k) * 0.92), int(c[1] * (1 - k) * 0.95), int(min(255, c[2] * (1 - k) + 18)), 255)


def edge(c, k=0.42):
    return (int(c[0] * k), int(c[1] * k), int(c[2] * k), 255)


class Px:
    """Lienzo de pixeles: cada pieza se rellena con su luz y su sombra; `outline()` pone el contorno al final."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.c = {}

    # ------------------------------------------------------------------ mascaras
    def _mask(self, fn):
        m = Image.new('L', (self.w, self.h), 0)
        fn(ImageDraw.Draw(m))
        return np.asarray(m) > 0

    def fill(self, m, col, hi=None, lo=None, light=True, sep=False, lo_at=0.3):
        """Rellena la mascara. Con `light`, la parte de abajo a la derecha va en sombra y el borde de arriba a la
        izquierda en luz. Con `sep`, lo que ya habia alrededor se marca con el tono oscuro de la pieza nueva."""
        ys, xs = np.nonzero(m)
        if len(xs) == 0:
            return
        hi = hi or lit(col)
        lo = lo or shadow(col)
        if sep:
            line = edge(col)
            for x, y in zip(xs, ys):
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    p = (x + dx, y + dy)
                    if 0 <= p[0] < self.w and 0 <= p[1] < self.h and not m[p[1], p[0]] and p in self.c:
                        self.c[p] = line
        cx, cy = xs.mean(), ys.mean()
        r = max(xs.max() - xs.min(), ys.max() - ys.min(), 1) / 2

        def inside(x, y):
            return 0 <= x < self.w and 0 <= y < self.h and m[y, x]

        for x, y in zip(xs, ys):
            c = col
            if light:
                t = ((x - cx) * 0.55 + (y - cy) * 0.85) / r
                if t > lo_at:
                    c = lo
                elif not inside(x - 1, y) or not inside(x, y - 1):
                    c = hi
            self.c[(int(x), int(y))] = c

    # ------------------------------------------------------------------ formas
    def ell(self, box, col, **kw):
        self.fill(self._mask(lambda d: d.ellipse(box, fill=255)), col, **kw)

    def poly(self, pts, col, **kw):
        self.fill(self._mask(lambda d: d.polygon(pts, fill=255)), col, **kw)

    def rect(self, box, col, **kw):
        self.fill(self._mask(lambda d: d.rectangle(box, fill=255)), col, **kw)

    def rrect(self, box, r, col, **kw):
        self.fill(self._mask(lambda d: d.rounded_rectangle(box, r, fill=255)), col, **kw)

    def line(self, pts, col, width=1, **kw):
        kw.setdefault('light', False)
        self.fill(self._mask(lambda d: d.line(pts, fill=255, width=width)), col, **kw)

    def ring(self, box, col, **kw):
        kw.setdefault('light', False)
        self.fill(self._mask(lambda d: d.ellipse(box, outline=255)), col, **kw)

    def arc(self, box, a0, a1, col, **kw):
        kw.setdefault('light', False)
        self.fill(self._mask(lambda d: d.arc(box, a0, a1, fill=255)), col, **kw)

    def dots(self, pts, col):
        for x, y in pts:
            if 0 <= x < self.w and 0 <= y < self.h:
                self.c[(int(x), int(y))] = col

    def erase(self, pts):
        for p in pts:
            self.c.pop(p, None)

    # ------------------------------------------------------------------ final
    def outline(self):
        """Contorno de ToD: cada hueco junto al dibujo toma el tono oscuro del vecino mas oscuro."""
        add = {}
        for (x, y), c in self.c.items():
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                p = (x + dx, y + dy)
                if p in self.c or not (0 <= p[0] < self.w and 0 <= p[1] < self.h):
                    continue
                e = edge(c)
                if p not in add or sum(e[:3]) < sum(add[p][:3]):
                    add[p] = e
        self.c.update(add)

    def image(self):
        self.outline()
        im = Image.new('RGBA', (self.w, self.h))
        for (x, y), c in self.c.items():
            im.putpixel((x, y), c)
        return im


WHITE = hx('#ffffff')
INK = hx('#1a1028')


def eyes(s, xs, y, iris, h=3, look=0, blink=False, angry=False):
    """Ojos de ToD: blanco con iris de 2 de ancho y brillo arriba."""
    for x in xs:
        if blink:
            s.dots([(x, y + h - 1), (x + 1, y + h - 1)], edge(iris, 0.6))
            continue
        s.rect((x, y, x + 1, y + h - 1), iris, light=False)
        s.dots([(x + (1 if look > 0 else 0), y)], WHITE)
        s.dots([(x + (0 if look > 0 else 1), y + h - 1)], lit(iris, 0.35))
    if angry:
        for i, x in enumerate(xs):
            if i == 0:
                s.dots([(x - 1, y - 2), (x, y - 1), (x + 1, y - 1)], INK)
            else:
                s.dots([(x + 2, y - 2), (x + 1, y - 1), (x, y - 1)], INK)


# =============================================================================================== jefes (40x40)
def boss_conch(f):
    """Caracola de la isla: concha en espiral de nacar y la cara asomando por la boca; burbujas que suben."""
    s = Px(40, 40)
    bob = (0, 1, 1, 0)[f]
    shell, nacre, skin = hx('#f4cfa6'), hx('#f68fb0'), hx('#ffe2e6')
    spiral = hx('#c27a5c')
    # puntas de la concha
    for x0, y0 in ((22, 6), (29, 8), (34, 13)):
        s.poly([(x0, y0 + 6 + bob), (x0 + 3, y0 - 3 + bob), (x0 + 6, y0 + 6 + bob)], shell)
    s.ell((12, 6 + bob, 38, 33 + bob), shell, sep=True)
    # espiral de verdad: el radio crece con el angulo (dos vueltas y media)
    pts = []
    for i in range(160):
        a = i / 160 * 5 * math.pi
        r = 1 + a * 0.68
        pts.append((round(27 + r * math.cos(a + 2.4)), round(19 + bob + r * 0.9 * math.sin(a + 2.4))))
    s.line(pts, spiral)
    s.dots([(27, 19 + bob)], lit(shell, 0.6))
    # boca de nacar y cara
    s.ell((3, 15 + bob, 25, 37 + bob), nacre, sep=True)
    s.ell((6, 18 + bob, 22, 34 + bob), skin, lo=hx('#f2b6c2'), sep=True)
    eyes(s, (9, 16), 23 + bob, hx('#2a5ab0'), h=4, look=1 if f >= 2 else 0, blink=f == 3)
    s.dots([(8, 28 + bob), (19, 28 + bob)], hx('#ff9aae'))  # mejillas
    s.dots([(13, 29 + bob), (14, 30 + bob), (15, 29 + bob)], hx('#c0405a'))  # sonrisa
    # tentaculos que asoman abajo
    wig = (0, 1, 0, -1)[f]
    for x in (8, 16):
        s.line([(x, 34 + bob), (x - 1 + wig, 37 + bob), (x + 1 + wig, 39)], nacre, width=2)
    # burbujas
    for i, (bx, by0) in enumerate(((3, 12), (35, 34), (8, 6))):
        by = (by0 - f * 3 - i * 4) % 36 + 2
        r = 2 if i != 1 else 1
        s.ring((bx - r, by - r, bx + r, by + r), hx('#aef0ff'))
        s.dots([(bx - r + 1, by - r + 1)], WHITE)
    return s.image()


def boss_sentinel(f):
    """Altavoz guardian: caja con dos conos, corona de oro, ojos rojos en el de arriba y brazos de pie de micro."""
    s = Px(40, 40)
    box, cone, gold = hx('#5a4e78'), hx('#2c2638'), hx('#f2c23c')
    pulse = (0, 1, 2, 1)[f]
    # brazos: pies de micro que suben y bajan
    for side in (-1, 1):
        hand = 9 + (0 if (f + (side > 0)) % 2 else 3)
        sx = 20 + side * 11
        s.line([(sx, 24), (sx + side * 5, hand + 4)], hx('#a8a8c0'), width=2)
        s.ell((sx + side * 5 - 3, hand - 2, sx + side * 5 + 3, hand + 4), hx('#6a6a88'), sep=True)
        s.line([(sx + side * 5 - 2, hand), (sx + side * 5 + 2, hand)], hx('#a8a8c0'))
    s.rrect((10, 8, 30, 38), 3, box, sep=True)
    s.rect((12, 10, 28, 36), hx('#6e6290'), lo=hx('#4a4068'), lo_at=0.5)
    # cono de arriba con los ojos, cono grande abajo que late
    s.ell((14, 11, 26, 21), cone, light=False)
    s.ell((15, 12, 25, 20), hx('#3e3650'), light=False)
    eyes(s, (16, 22), 14, hx('#ff3a6a'), h=3, angry=True, blink=f == 3)
    r = 6 + pulse // 2
    s.ell((20 - r, 29 - r, 20 + r, 29 + r), cone, light=False)
    s.ell((20 - r + 2, 29 - r + 2, 20 + r - 2, 29 + r - 2), hx('#4a4260'), light=False)
    s.ell((18, 27, 22, 31), hx('#ff5a8a'), light=False)
    s.dots([(18, 27)], hx('#ffc0d4'))
    # corona
    s.rect((12, 4, 28, 7), gold, sep=True)
    for x in (12, 18, 24):
        s.poly([(x, 4), (x + 2, 0), (x + 4, 4)], gold)
    s.dots([(14, 5), (20, 5), (26, 5)], hx('#ff3a6a'))
    return s.image()


def boss_metronome(f):
    """Metronomo de hielo: piramide azul con cara, escala de tempo y un pendulo que va y viene; carambanos debajo."""
    s = Px(40, 40)
    ice, deep, gold = hx('#9cd4ff'), hx('#3e78c0'), hx('#ffd24a')
    s.poly([(20, 1), (34, 35), (6, 35)], ice, sep=True)
    s.poly([(20, 6), (29, 31), (11, 31)], hx('#d4eeff'), lo=hx('#a8d0f0'), lo_at=0.5)
    s.rect((17, 13, 23, 24), deep, light=False)
    for y in range(15, 24, 3):
        s.line([(18, y), (19, y)], hx('#bfe4ff'))
    # pendulo (4 posiciones)
    swing = (-7, -3, 7, 3)[f]
    tip = (20 + swing, 8)
    s.line([(20, 24), tip], hx('#f4fbff'), width=1)
    wx = 20 + swing * 0.45
    s.rect((wx - 2, 13, wx + 2, 16), gold, sep=True)
    # cara, debajo de la escala
    eyes(s, (14, 24), 26, hx('#1c2a6a'), h=3, look=1 if swing > 0 else -1, blink=f == 1)
    s.dots([(16, 27), (27, 27)], hx('#ffb8d0'))
    s.dots([(19, 30), (20, 31), (21, 30)], hx('#1c2a6a'))
    # base y carambanos
    s.rect((4, 34, 36, 36), hx('#6aa8e0'), sep=True)
    for i, x in enumerate((8, 15, 25, 32)):
        ln = 3 + (i + f) % 2
        s.poly([(x - 2, 37), (x + 2, 37), (x, 37 + ln)], hx('#cdefff'))
    # copos
    for i, (x, y) in enumerate(((3, 8), (36, 14), (5, 24))):
        if (i + f) % 2 == 0:
            s.dots([(x, y), (x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)], hx('#e8f8ff'))
    return s.image()


def boss_turntable(f):
    """Tocadiscos del desierto con gafas de sol: el disco gira encima y el brazo de la aguja se mueve."""
    s = Px(40, 40)
    wood, wood_d = hx('#d9a060'), hx('#a8703a')
    # caja con la cara
    s.rrect((3, 20, 37, 37), 3, wood, sep=True)
    s.rect((5, 22, 35, 35), hx('#e8b876'), lo=wood_d, lo_at=0.45)
    s.rect((9, 26, 31, 29), hx('#1c1820'), light=False)  # gafas
    s.rect((10, 26, 17, 29), hx('#40b8f0'), hi=hx('#a8e8ff'))
    s.rect((23, 26, 30, 29), hx('#40b8f0'), hi=hx('#a8e8ff'))
    s.dots([(18, 33), (19, 34), (20, 34), (21, 34), (22, 33)], hx('#6a3010'))  # sonrisa
    for x in (7, 33):
        s.ell((x - 2, 31, x + 2, 35), hx('#8a5a2a'), light=False)  # botones
    # disco
    s.ell((5, 2, 31, 24), hx('#2a2430'), sep=True, hi=hx('#4a4458'), lo=hx('#18141c'))
    for r in (10, 7):
        s.ring((18 - r, 13 - r * 0.85, 18 + r, 13 + r * 0.85), hx('#4a4458'))
    s.ell((15, 10, 21, 16), hx('#ff6a4a'), light=False)
    a = f * math.pi / 2 + 0.4
    s.dots([(18 + round(4 * math.cos(a)), 13 + round(3 * math.sin(a)))], WHITE)
    s.dots([(18 + round(9 * math.cos(a + 2)), 13 + round(7.5 * math.sin(a + 2)))], hx('#8a84a0'))
    # brazo de la aguja
    arm = (0, 1, 2, 1)[f]
    s.ell((32, 3, 37, 8), hx('#b0b0c0'), sep=True)
    s.line([(34, 6), (28 - arm, 15 + arm)], hx('#e0e0ea'), width=2)
    s.dots([(27 - arm, 16 + arm)], hx('#ff6a4a'))
    # notas que salen
    nx, ny = 37, 18 - f * 2
    s.dots([(nx, ny), (nx - 1, ny + 1), (nx, ny + 1), (nx, ny - 1), (nx, ny - 2), (nx + 1, ny - 2)], hx('#ffd24a'))
    return s.image()


def boss_crystal(f):
    """Cristal de la cueva: cuerpo morado con un ojo, dos puntas de diapason que flotan a los lados."""
    s = Px(40, 40)
    body, prong = hx('#9a5ae0'), hx('#5ad8f0')
    fl = (0, -1, 0, 1)[f]
    for side in (-1, 1):
        x = 20 + side * 14
        y0 = 6 + (fl if side < 0 else -fl)
        s.poly([(x, y0), (x + side * 4, y0 + 14), (x, y0 + 26), (x - side * 4, y0 + 13)], prong)
        s.line([(x, y0 + 3), (x, y0 + 20)], hx('#d8faff'))
    s.poly([(20, 1), (28, 13), (25, 37), (15, 37), (12, 13)], body, sep=True)
    s.poly([(20, 5), (24, 13), (22, 33), (18, 33), (16, 13)], hx('#c49af8'), lo=hx('#8a4ad0'), lo_at=0.5)
    # ojo
    s.ell((14, 14, 26, 23), WHITE, lo=hx('#d8d0f0'), sep=True)
    look = (0, 1, 0, -1)[f]
    s.rect((19 + look, 16, 21 + look, 21), hx('#e0307a'), light=False)
    s.dots([(19 + look, 16)], WHITE)
    # brillos
    if f % 2 == 0:
        s.dots([(17, 7), (17, 8), (16, 8), (18, 8), (17, 9)], WHITE)
    else:
        s.dots([(22, 29), (22, 30), (21, 30), (23, 30), (22, 31)], WHITE)
    return s.image()


def boss_amp(f):
    """Amplificador de hierro: caja con remaches, botones, rejilla que late y una cara roja enfadada; dos patitas."""
    s = Px(40, 40)
    iron = hx('#7a7c8c')
    pad = (0, 1, 1, 0)[f]
    for x in (9, 27):  # patas
        s.rect((x, 34, x + 4, 38), hx('#3a3a44'), sep=True)
    s.rrect((3, 3, 37, 35), 2, iron, sep=True)
    s.rect((5, 5, 35, 10), hx('#44444e'), light=False)
    for x in (8, 14, 20):
        s.ell((x, 6, x + 3, 9), hx('#e8c850'), light=False)
        s.dots([(x + 1, 7)], hx('#fff4b0'))
    s.ell((30, 6, 33, 9), hx('#ff4040') if f % 2 else hx('#8a2020'), light=False)
    s.rect((6 - pad, 12 - pad, 34 + pad, 32 + pad), hx('#2a2a32'), light=False)
    for y in range(14, 31, 2):
        s.line([(7, y), (33, y)], hx('#3c3c48'))
    s.poly([(10, 17), (16, 20), (10, 22)], hx('#ff3a3a'), light=False)  # ojos
    s.poly([(30, 17), (24, 20), (30, 22)], hx('#ff3a3a'), light=False)
    s.dots([(11, 19), (29, 19)], hx('#ffc0a0'))
    mouth = (26, 27, 28, 27)[f]
    s.rect((13, mouth, 27, mouth + 1), hx('#ff3a3a'), light=False)
    for x in range(14, 27, 3):
        s.dots([(x, mouth)], hx('#ffc0a0'))
    for x, y in ((4, 4), (35, 4), (4, 33), (35, 33)):
        s.dots([(x, y)], hx('#d8d8e4'))
    # rayitos de sonido
    if f % 2:
        for side in (-1, 1):
            x = 20 + side * 19
            s.dots([(x, 14), (x, 15), (x + side, 17), (x, 19), (x, 20)], hx('#ffb0a0'))
    return s.image()


def boss_drum(f):
    """Tambor de magma: parche claro, cuerpo rojo con tensores y grietas de lava; dos palillos que golpean."""
    s = Px(40, 40)
    red, skin = hx('#d03c24'), hx('#ffe0b0')
    hit = (0, 1, 2, 1)[f]
    # palillos (detras de la cara cuando bajan)
    for side in (-1, 1):
        up = hit if side < 0 else 2 - hit
        x0 = 20 + side * 17
        y0 = 22
        tip = (20 + side * 7, 2 + up * 4)
        s.line([(x0, y0), tip], hx('#e8c890'), width=2)
        s.ell((tip[0] - 2, tip[1] - 2, tip[0] + 2, tip[1] + 2), hx('#fff0d0'), sep=True)
    s.ell((4, 27, 36, 38), hx('#8a2414'), sep=True)
    s.rect((4, 15, 36, 32), red, sep=True, lo_at=0.4)
    s.ell((4, 9, 36, 21), skin, lo=hx('#f0c090'), sep=True)
    for x in (7, 14, 26, 33):  # tensores en zigzag
        s.line([(x, 21), (x + 2, 27), (x, 33)], hx('#e8b840'))
    for x, y in ((20, 25), (11, 29)):  # grietas de lava
        s.dots([(x, y), (x - 1, y + 1), (x, y + 2), (x + 1, y + 3)], hx('#ffa020') if f % 2 else hx('#ffd060'))
    eyes(s, (13, 25), 13, hx('#a01a10'), h=3, angry=True, blink=f == 2)
    s.dots([(18, 18), (19, 17), (20, 17), (21, 17), (22, 18)], hx('#a01a10'))
    # chispas
    if f in (1, 3):
        for x, y in ((6, 6), (34, 8)):
            s.dots([(x, y), (x + 1, y - 1)], hx('#ffc040'))
    return s.image()


def boss_maestro(f):
    """El director oscuro: sombrero de copa, mascara blanca, capa morada con forro rojo y la batuta que marca el compas."""
    s = Px(40, 40)
    cape, lining, mask = hx('#4a2070'), hx('#c0204a'), hx('#f0ecf8')
    # capa que ondea
    w = (0, 1, 2, 1)[f]
    s.poly([(20, 14), (36 + w, 38), (4 - w, 38)], cape, sep=True)
    s.poly([(20, 18), (29, 38), (11, 38)], lining, lo=hx('#8a1034'))
    s.rect((16, 20, 24, 30), hx('#2a1440'), light=False)  # chaleco
    s.dots([(20, 22), (20, 25), (20, 28)], hx('#ffd24a'))
    s.poly([(17, 19), (20, 22), (23, 19)], WHITE, light=False)  # pajarita
    s.dots([(19, 19), (20, 20), (21, 19)], hx('#c0204a'))
    # cabeza
    s.ell((12, 6, 28, 21), mask, lo=hx('#c8c0e0'), sep=True)
    s.poly([(14, 12), (18, 14), (14, 15)], INK, light=False)
    s.poly([(26, 12), (22, 14), (26, 15)], INK, light=False)
    s.dots([(15, 13), (25, 13)], hx('#ff40c0'))
    s.arc((15, 13, 25, 19), 20, 160, INK)
    # sombrero de copa
    s.rect((14, 0, 26, 7), hx('#241434'), sep=True)
    s.rect((11, 6, 29, 8), hx('#241434'), sep=True)
    s.rect((14, 4, 26, 5), hx('#c83cff'), light=False)
    # manos y batuta (cuatro tiempos)
    s.ell((5, 25, 9, 29), mask, sep=True)
    beat = [((31, 26), (38, 12)), ((31, 25), (39, 20)), ((31, 27), (37, 34)), ((30, 26), (35, 16))][f]
    s.line([beat[0], beat[1]], WHITE)
    s.dots([beat[1]], hx('#ffe060'))
    s.ell((beat[0][0] - 2, beat[0][1] - 2, beat[0][0] + 2, beat[0][1] + 2), mask, sep=True)
    return s.image()


BOSSES = {
    'conch': boss_conch, 'sentinel': boss_sentinel, 'metronome': boss_metronome, 'turntable': boss_turntable,
    'crystal': boss_crystal, 'amp': boss_amp, 'drum': boss_drum, 'maestro': boss_maestro,
}


# =============================================================================================== enemigos (32x32)
def enemy_eighth(f):
    """Corchea con alas: cabeza de nota con cara, plica y bandera; las alas baten."""
    s = Px(32, 32)
    note, wing = hx('#5a3a9a'), hx('#d8e4ff')
    flap = (0, 3, 6, 3)[f]
    for side in (-1, 1):
        x = 15 + side * 4
        s.poly([(x, 17), (x + side * 13, 9 + flap), (x + side * 11, 18 + flap // 2), (x + side * 3, 21)], wing,
               lo=hx('#a8b8e8'), lo_at=0.45)
        s.line([(x + side * 2, 18), (x + side * 10, 12 + flap)], hx('#ffffff'))
    s.line([(20, 5), (20, 20)], note, width=2)
    s.poly([(21, 5), (27, 9), (26, 13), (21, 9)], note)  # bandera
    s.ell((8, 16, 21, 27), note, sep=True, hi=hx('#9a7ad8'))
    eyes(s, (11, 16), 19, hx('#ff5a9a'), h=3, blink=f == 3)
    s.dots([(13, 24), (14, 24)], hx('#ffb0d0'))
    return s.image()


def enemy_drone(f):
    """Altavoz volador: caja con helice que gira, ojos rojos en el tweeter y el cono que late."""
    s = Px(32, 32)
    box = hx('#4e4a68')
    blade = [(5, 27), (9, 23), (13, 19), (9, 23)][f]
    s.line([(16, 4), (16, 8)], hx('#b8b8d0'))
    s.line([(16 - blade[0] // 2 - 3, 3), (16 + blade[0] // 2 + 3, 3)] if f % 2 == 0 else [(10, 3), (22, 3)],
           hx('#e0e0f0'), width=1)
    s.rrect((7, 7, 25, 28), 2, box, sep=True)
    s.rect((9, 9, 23, 26), hx('#625c80'), lo=hx('#3c3854'), lo_at=0.5)
    s.ell((12, 10, 20, 16), hx('#24202e'), light=False)
    eyes(s, (13, 17), 12, hx('#ff3a6a'), h=2, angry=True)
    r = 4 + (f % 2)
    s.ell((16 - r, 21 - r, 16 + r, 21 + r), hx('#24202e'), light=False)
    s.ell((14, 19, 18, 23), hx('#4a4462'), light=False)
    s.dots([(15, 20)], hx('#8a84a8'))
    return s.image()


def enemy_bat(f):
    """Murcielago morado: alas que baten en cuatro tiempos, ojos amarillos y colmillos."""
    s = Px(32, 32)
    fur, wing = hx('#7a48b0'), hx('#5a2c8a')
    lift = (-6, -1, 4, -1)[f]
    for side in (-1, 1):
        x = 16 + side * 4
        tip = (16 + side * 15, 12 + lift)
        s.poly([(x, 13), tip, (16 + side * 13, 19 + lift // 2), (16 + side * 9, 17), (16 + side * 6, 21)], wing,
               lo=hx('#3e1c64'), lo_at=0.4)
    s.ell((10, 10, 22, 23), fur, sep=True)
    s.poly([(11, 11), (12, 5), (15, 11)], fur)  # orejas
    s.poly([(17, 11), (20, 5), (21, 11)], fur)
    eyes(s, (13, 18), 14, hx('#ffd040'), h=2, angry=True)
    s.dots([(14, 19), (18, 19)], WHITE)
    s.dots([(14, 20), (18, 20)], hx('#e8e0f0'))
    return s.image()


def enemy_wisp(f):
    """Fuego fatuo: llama azul y blanca con cara; la punta tiembla."""
    s = Px(32, 32)
    flame, core = hx('#3a8af0'), hx('#bfeaff')
    sway = (0, 1, 0, -1)[f]
    tips = [(16 + sway * 2, 2 + (f % 2)), (10 + sway, 9), (22 + sway, 8)]
    s.poly([(16, 29), (6, 21), (7, 13), tips[1], (12, 11), tips[0], (19, 10), tips[2], (25, 13), (26, 21)], flame,
           hi=hx('#8ac8ff'), lo=hx('#2050b8'), lo_at=0.4)
    s.poly([(16, 27), (10, 21), (11, 15), (16 + sway, 9), (21, 15), (22, 21)], core, lo=hx('#80c8f8'), lo_at=0.55)
    eyes(s, (12, 19), 18, hx('#1c2c6a'), h=3, blink=f == 2)
    s.dots([(15, 23), (16, 24), (17, 23)], hx('#1c2c6a'))
    for i, (x, y) in enumerate(((5, 7), (27, 4), (24, 27))):
        if (i + f) % 3 != 0:
            s.dots([(x, (y - f * 2) % 30 + 1)], hx('#8ac8ff'))
    return s.image()


ENEMIES = {'eighth': enemy_eighth, 'drone': enemy_drone, 'bat': enemy_bat, 'wisp': enemy_wisp}
