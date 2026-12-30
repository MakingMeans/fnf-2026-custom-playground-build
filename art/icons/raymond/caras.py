"""Las caras del icono de Raymond (29/12/2026). Parte del icono de Reimu que mando el (original_reimu.png), con sus colores y girado,
y solo cambia ojos y boca: los de Gemini (gemini_1.jpg y gemini_2.jpg, hechas por el), sacados y limpiados. Mis cuatro dibujadas a mano, en dibujadas/.
OJO: los iconos buenos los hace montar.py, con la cabeza nueva (gemini_cabeza.jpg). Esto solo le da las caras y el ovalo; si se ejecuta suelto,
hace los de antes, que estan en anteriores/: darle siempre esa carpeta.
Uso: python -B art/icons/raymond/caras.py [carpeta de salida] [--solo=cara] [--giro] [--dibujadas]"""
import math, os, sys
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
FILL, EDGE = (0x4d, 0x49, 0x60), (235, 232, 250)
SMALL = (0x60, 0x5d, 0x72)  # para 32 px o menos: un poco mas claro, que si no la cara no se distingue de la cabeza
K = 2  # se dibuja a 2048 en coordenadas de 1024


def layers():
    """Silueta, tinta y blanco del original, ampliados por separado y recortados otra vez para que queden limpios."""
    p = Image.open(os.path.join(HERE, 'original_reimu.png')).convert('RGBA')
    a = np.asarray(p).astype(float)
    alpha, red = a[..., 3] / 255, np.clip(a[..., 0] / 244, 0, 1)
    white = np.clip((a[..., 1] - 80) / 175, 0, 1) * (red > 0.5)

    def up(m):
        im = Image.fromarray((np.clip(m, 0, 1) * 255).astype('uint8')).resize((p.width * 8, p.height * 8), Image.BICUBIC).filter(ImageFilter.GaussianBlur(3.4))
        return np.clip((np.asarray(im) / 255.0 - 0.5) * 7.2 + 0.5, 0, 1)
    al = up(alpha)
    ink = np.clip(al - up(red * alpha), 0, 1)
    out = []
    for x in (0, 1200):  # la seria y la K.O., cada una girada y en su cuadro
        box = Image.fromarray((al[:, x:x + 1200] * 255).astype('uint8')).transpose(Image.FLIP_LEFT_RIGHT).getbbox()
        s = max(box[2] - box[0], box[3] - box[1]) + 60
        at = (box[0] - (s - box[2] + box[0]) // 2, box[1] - (s - box[3] + box[1]) // 2)
        out.append([Image.fromarray((m[:, x:x + 1200] * 255).astype('uint8')).transpose(Image.FLIP_LEFT_RIGHT).crop((at[0], at[1], at[0] + s, at[1] + s)).resize((1024 * K, 1024 * K), Image.LANCZOS)
                    for m in (al, ink, up(white * alpha))])
    return out


def curve(points, n=26):
    """Catmull-Rom por los puntos (x, y) o (x, y, grosor)."""
    p = [tuple(q) for q in points]
    p = [p[0]] + p + [p[-1]]
    out = []
    for i in range(1, len(p) - 2):
        for t in np.linspace(0, 1, n, endpoint=False):
            out.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)
                             for a, b, c, d in zip(p[i - 1], p[i], p[i + 1], p[i + 2])))
    return out + [p[-1]]


class Face:
    def __init__(self, base):
        self.alpha, self.ink, self.white = [m.copy() for m in base]

    def blank(self):
        """Fuera los dos ojos: son manchas de tinta sueltas, no tocan las lineas de la cabeza."""
        hard = self.ink.point(lambda v: 255 if v > 90 else 0)
        for x, y in ((330, 650), (537, 650)):
            ImageDraw.floodfill(hard, (x * K, y * K), 128)
        gone = hard.point(lambda v: 255 if v == 128 else 0).filter(ImageFilter.MaxFilter(13))
        self.ink = ImageChops.subtract(self.ink, gone)
        return self

    def _wobble(self, pts, seed):
        """El pulso de la mano: un par de pixeles, despacio."""
        r = np.random.RandomState(seed)
        a, b = r.rand(2) * 6.28, 0.012 + r.rand(2) * 0.01
        d, out, last = 0, [], None
        for q in pts:
            if last: d += math.hypot(q[0] - last[0], q[1] - last[1])
            last = q
            out.append((q[0] + 1.8 * math.sin(d * b[0] + a[0]), q[1] + 1.8 * math.sin(d * b[1] + a[1])) + tuple(q[2:]))
        return out

    def line(self, points, w=34, seed=1, on='ink', value=255, smooth=True):
        pts = [(q[0], q[1], q[2] if len(q) > 2 else w) for q in points]
        pts = self._wobble(curve(pts) if smooth else [tuple(np.array(a) + (np.array(b) - np.array(a)) * t) for a, b in zip(pts, pts[1:]) for t in np.linspace(0, 1, 30)], seed)
        d = ImageDraw.Draw(getattr(self, on))
        for (x0, y0, w0), (x1, y1, w1) in zip(pts, pts[1:]):
            n = max(1, int(math.hypot(x1 - x0, y1 - y0) * K / max(1, w0 * K / 20)))
            for i in range(n + 1):
                t = i / n
                x, y, r = (x0 + (x1 - x0) * t) * K, (y0 + (y1 - y0) * t) * K, (w0 + (w1 - w0) * t) * K / 2
                d.ellipse((x - r, y - r, x + r, y + r), fill=value)

    def shape(self, points, inside='white', w=30, seed=1, smooth=True):
        """Una forma cerrada: linea negra y dentro blanco ('white'), negro ('ink') o el color de la cabeza ('fill')."""
        pts = [tuple(q) for q in points]
        c = self._wobble(curve(pts + [pts[0], pts[1]]) if smooth else pts + [pts[0]], seed)
        if smooth: c = c[:26 * len(pts) + 1]
        poly = [(x * K, y * K) for x, y in [q[:2] for q in c]]
        ImageDraw.Draw(self.ink).polygon(poly, fill=255 if inside == 'ink' else 0)
        ImageDraw.Draw(self.white).polygon(poly, fill=255 if inside == 'white' else 0)
        self._outline(c, w)

    def _outline(self, c, w):
        d = ImageDraw.Draw(self.ink)
        e = ImageDraw.Draw(self.white)
        r = w * K / 2
        for a, b in zip(c, c[1:] + c[:1]):
            n = max(1, int(math.hypot(b[0] - a[0], b[1] - a[1]) * K / max(1, r / 10)))
            for i in range(n):
                x, y = (a[0] + (b[0] - a[0]) * i / n) * K, (a[1] + (b[1] - a[1]) * i / n) * K
                d.ellipse((x - r, y - r, x + r, y + r), fill=255)
                e.ellipse((x - r, y - r, x + r, y + r), fill=0)

    def ring(self, x, y, rx, ry, w=30, seed=1, tilt=0):
        pts = []
        for i in range(10):
            t = i / 10 * 2 * math.pi
            px, py = rx * math.cos(t), ry * math.sin(t)
            pts.append((x + px * math.cos(tilt) - py * math.sin(tilt), y + px * math.sin(tilt) + py * math.cos(tilt)))
        self.shape(pts, 'white', w, seed)

    def dot(self, x, y, r):
        for m, v in ((self.ink, 255), (self.white, 0)):
            ImageDraw.Draw(m).ellipse(((x - r) * K, (y - r) * K, (x + r) * K, (y + r) * K), fill=v)

    def render(self, size=1024, edge=True, fill=FILL):
        a, k, w = [np.asarray(m, dtype='float32') / 255 for m in (self.alpha, self.ink, self.white)]
        rgb = np.zeros(a.shape + (3,), dtype='float32') + np.array(fill, dtype='float32')
        rgb = rgb * (1 - w[..., None]) + 255 * w[..., None]
        rgb = rgb * (1 - k[..., None])
        im = Image.fromarray(np.dstack([rgb, a * 255]).round().astype('uint8'), 'RGBA')
        if edge:  # el borde claro, para que se vea en la barra oscura de Windows
            pad = 40 * K
            big = Image.new('RGBA', (im.width + pad * 2, im.height + pad * 2)); big.paste(im, (pad, pad))
            m = big.getchannel('A').filter(ImageFilter.GaussianBlur(15 * K)).point(lambda v: max(0, min(255, int((v - 12) * 16))))
            out = Image.new('RGBA', big.size, EDGE + (0,)); out.putalpha(m); out.alpha_composite(big)
            box = out.getbbox(); s = max(box[2] - box[0], box[3] - box[1]) + 8
            im = Image.new('RGBA', (s, s)); im.alpha_composite(out.crop(box), ((s - box[2] + box[0]) // 2, (s - box[3] + box[1]) // 2))
        return im.resize((size, size), Image.LANCZOS)


def angry(f, mouth=True):
    # los mismos ojos negros de la seria, cortados por unas cejas que bajan al centro
    f.shape([(272, 600), (300, 612), (345, 640), (383, 662), (376, 700), (345, 722), (308, 716), (280, 680)], 'ink', 14, 3)
    f.shape([(598, 600), (570, 612), (527, 640), (489, 664), (494, 702), (526, 726), (562, 720), (590, 684)], 'ink', 14, 4)
    f.line([(240, 556, 34), (310, 590, 46), (398, 646, 40)], seed=5)
    f.line([(632, 552, 34), (562, 590, 46), (474, 648, 40)], seed=6)
    if not mouth: return
    f.shape([(362, 772), (380, 738), (438, 728), (498, 738), (518, 770), (498, 796), (438, 800), (380, 797)], 'white', 22, 7)
    f.line([(372, 768), (438, 764), (508, 767)], 11, 8)
    for x in (404, 438, 474): f.line([(x, 736), (x + 1, 794)], 11, x)


def scared(f):
    f.ring(332, 610, 64, 78, 28, 3)
    f.ring(546, 614, 66, 78, 28, 4)
    f.dot(344, 616, 16); f.dot(538, 620, 16)
    f.line([(258, 504, 24), (302, 478, 32), (350, 470, 26)], seed=5)
    f.line([(622, 512, 24), (578, 484, 32), (530, 476, 26)], seed=6)
    f.line([(372, 756), (396, 736), (420, 756), (444, 738), (468, 757), (494, 738)], 24, 7)
    f.shape([(684, 520), (706, 562), (704, 596), (680, 608), (658, 594), (662, 560)], 'white', 20, 8)


def crazy(f):
    f.ring(334, 586, 82, 86, 30, 3)
    f.dot(346, 596, 17)
    f.ring(560, 612, 56, 54, 28, 4)
    f.dot(552, 616, 15)
    f.line([(476, 540, 26), (540, 536, 36), (640, 574, 30)], seed=5)
    # sonrisa enorme, torcida, con los dientes en punta
    top = [(268, 700), (350, 734), (440, 744), (540, 730), (650, 676)]
    f.shape([(258, 690), (350, 728), (440, 736), (540, 722), (662, 664), (640, 736), (560, 784), (440, 794), (330, 776)], 'white', 24, 6)
    f.line([(268, 716), (306, 762), (338, 730), (376, 780), (412, 742), (452, 786), (490, 740), (530, 778), (566, 722), (604, 748), (636, 688)], 13, 7, smooth=False)


def happy(f):
    f.line([(276, 640, 32), (304, 580, 40), (342, 562, 42), (380, 582, 40), (406, 642, 32)], seed=3)
    f.line([(474, 644, 32), (502, 584, 40), (542, 564, 42), (582, 586, 40), (610, 646, 32)], seed=4)
    f.shape([(352, 700), (438, 712), (526, 700), (512, 762), (438, 792), (368, 764)], 'ink', 22, 5)
    f.shape([(384, 716), (438, 722), (496, 716), (488, 738), (438, 744), (392, 738)], 'white', 6, 6)


DRAWN = {'angry': angry, 'scared': scared, 'crazy': crazy, 'happy': happy}
# lamina y casilla de cada una: sin boca, menos la feliz (el, 29/12). Con boca: 'scared' (2, 1, 0) y 'crazy' (2, 0, 1)
GEMINI = {'angry': (1, 0, 0), 'scared': (1, 1, 0), 'crazy': (1, 0, 1), 'happy': (2, 1, 1)}
ZONE = ((200, 520), (250, 400), (560, 380), (760, 390), (745, 560), (738, 790), (640, 800), (500, 822), (330, 812), (240, 770), (226, 700), (256, 660), (222, 590))


def gemini(name):
    """La tinta y el blanco de la cara de Gemini, a 1024: sin el verde, sin el ruido del jpg y sin su cabeza (la nuestra es la original)."""
    sheet, x, y = GEMINI[name]
    a = np.asarray(Image.open(os.path.join(HERE, 'gemini_%d.jpg' % sheet)).convert('RGB').crop((x * 512, y * 512, x * 512 + 512, y * 512 + 512))).astype('float32')
    zone = Image.new('L', (1024, 1024)); ImageDraw.Draw(zone).polygon(ZONE, fill=255)

    def up(m):
        im = Image.fromarray((np.clip(m, 0, 1) * 255).astype('uint8')).resize((1024, 1024), Image.BICUBIC).filter(ImageFilter.GaussianBlur(1.5))
        return ImageChops.multiply(im.point(lambda v: max(0, min(255, int((v - 127) * 3.4 + 127)))), zone)
    return up((72 - a.max(2)) / 60), up((a.min(2) - 90) / 140), zone


def big(m):
    return m.resize((1024 * K, 1024 * K), Image.BICUBIC)


def small(ink, white, zone):
    """Para 32 px o menos: fuera las arrugas sueltas, trazo mas gordo y un contorno alrededor de lo blanco."""
    from scipy import ndimage as nd
    lab, n = nd.label(np.asarray(ink) > 110)
    size = nd.sum(np.ones_like(lab), lab, range(1, n + 1))
    keep = Image.fromarray((np.isin(lab, [i + 1 for i, v in enumerate(size) if v > 1500]) * 255).astype('uint8')).filter(ImageFilter.MaxFilter(9))
    white = white.filter(ImageFilter.MaxFilter(5))
    halo = white.filter(ImageFilter.MaxFilter(21))
    return ImageChops.subtract(ImageChops.multiply(ImageChops.lighter(keep, halo), zone), white), white


def put(base, ink, white):
    face = Face(base).blank()
    face.ink = ImageChops.lighter(face.ink, big(ink))
    face.white = ImageChops.subtract(big(white), face.ink)
    return face


def build(job):
    """Una cara: la grande y la de 32 px o menos."""
    name, base, folder, drawn = job
    if name in ('neutral', 'ko'):
        face = less = Face(base)
        if name == 'ko':  # en pequeno, los ojos con el trazo mas gordo
            less = Face(base)
            zone = Image.new('L', (1024, 1024)); ImageDraw.Draw(zone).polygon(((268, 470), (640, 470), (640, 710), (268, 710)), fill=255)
            less.ink = ImageChops.lighter(less.ink, ImageChops.multiply(big(base[1].resize((1024, 1024)).filter(ImageFilter.MaxFilter(13))), big(zone)))
    elif drawn:
        face = less = Face(base).blank(); DRAWN[name](face)
    else:
        ink, white, zone = gemini(name)
        face = put(base, ink, white)
        if name == 'angry':  # la suya, en pequeno, no se distingue de la seria: los ojos grandes de la mia, sin boca
            less = Face(base).blank(); angry(less, mouth=False)
        else:
            less = put(base, *small(ink, white, zone))
    head, mini = face.render(edge=False), less.render(edge=False, fill=SMALL)
    os.makedirs(os.path.join(folder, 'cabezas'), exist_ok=True)
    head.save(os.path.join(folder, 'cabezas', name + '.png')); mini.save(os.path.join(folder, 'cabezas', name + '_small.png'))  # sin ovalo y rectas
    finish((name, folder))


def finish(job):
    """De la cabeza recta al icono: girarla y ponerla en el ovalo. Con --giro solo se hace esto, en segundos."""
    name, folder = job
    for end, size in (('', 1024), ('_small', 256)):
        badge(Image.open(os.path.join(folder, 'cabezas', name + end + '.png')), size).save(os.path.join(folder, name + end + '.png'))


def oval(size):
    """El ovalo rojo del icono de BF (art/icons/iconOG.png), entero: la elipse que pasa por el borde que se ve, en su sitio."""
    a = np.asarray(Image.open(os.path.join(HERE, '..', 'iconOG.png')).convert('RGBA')).astype(int)
    red = (a[..., 3] > 127) & (a[..., 0] > 200) & (a[..., 1] < 60) & (a[..., 2] < 60)
    clear = np.asarray(Image.fromarray(((a[..., 3] < 20) * 255).astype('uint8')).filter(ImageFilter.MaxFilter(5))) > 0
    y, x = np.nonzero(red & clear)
    x, y = x / 300 - 1, y / 300 - 1
    q = np.linalg.lstsq(np.c_[x * x, x * y, y * y, x, y], np.ones(len(x)), rcond=None)[0]
    v = (np.arange(size * 2) + 0.5) / size - 1
    X, Y = np.meshgrid(v, v)
    inside = q[0] * X * X + q[1] * X * Y + q[2] * Y * Y + q[3] * X + q[4] * Y < 1
    out = Image.new('RGBA', (size, size), (255, 0, 0, 0))
    out.putalpha(Image.fromarray((inside * 255).astype('uint8')).resize((size, size), Image.BOX))
    return out


HEAD = 0.89  # lo que ocupa la cabeza en el cuadro del icono
TILT = 12  # grados: la inclinacion de la cabeza de BF en su icono (gorra 6, mandibula 12, visera 14, comparado con icon-bf.png)


def badge(head, size=1024, tilt=TILT):
    """La cabeza, inclinada, sobre el ovalo: como el icono de BF."""
    out = oval(size)
    head = head.rotate(tilt, Image.BICUBIC, expand=True); head = head.crop(head.getbbox())
    k = size * HEAD / max(head.size)
    w, h = round(head.width * k), round(head.height * k)
    out.alpha_composite(head.resize((w, h), Image.LANCZOS), ((size - w) // 2, min(size - h, max(0, round(size * 0.515 - h / 2)))))
    return out


if __name__ == '__main__':
    from concurrent.futures import ProcessPoolExecutor
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    folder, drawn = args[0] if args else HERE, '--dibujadas' in sys.argv
    only = [a[7:] for a in sys.argv if a.startswith('--solo=')]
    names = [n for n in ('neutral', 'ko', *GEMINI) if not only or n in only]
    with ProcessPoolExecutor(3) as pool:
        if '--giro' in sys.argv:
            list(pool.map(finish, [(n, folder) for n in names]))
        else:
            neutral, ko = layers()
            list(pool.map(build, [(n, ko if n == 'ko' else neutral, folder, drawn) for n in names]))
