"""Las vinetas de los finales de Raymond, como la intro de Undertale (el usuario, 25/12/2026): python tools/build_raymond_endings.py [hoja.png]

Pocos colores y siluetas. **Reglas, para que todas parezcan de la misma mano:**
 - 200x108 puntos, a x3 en el juego, y siete tonos (PALS). Nada suavizado.
 - Raymond es siempre `her`: la misma cabeza (la silueta de su retrato `sinister`), las mangas un tono por encima, y los ojos y la sonrisa encendidos.
 - BF, siempre `boy`: la misma postura, mas pequeno que ella. Buggy, con la cara encendida como la de ella.
 - El rojo es solo para el alma del jugador. Las otras seis (backend/Souls) salen siempre que ella se queda la suya, en el tono claro.
 - De dia, cielo claro y colinas; en su cuarto, pared oscura y ventana; a oscuras, un foco.

Un dibujo por frase: cual va con cual, en states/RaymondFinaleState (PICTURES). Salida: images/raymond/endings/<nombre>.png
"""
import math, os, random, sys
import xml.etree.ElementTree as ET
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageOps
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))).replace(os.sep, '/') + '/'
RAY, CH, SG = R + 'assets/shared/images/raymond/', R + 'assets/shared/images/characters/', R + 'assets/base_game/shared/images/characters/star-gamble/'
W, H, K = 200, 108, 8
# tono 0 negro, 1 el mas oscuro ... 5 el claro del fondo, 6 el alma, 7 su brillo
PALS = {
    'sepia': [(0, 0, 0), (44, 22, 8), (78, 42, 12), (106, 54, 22), (142, 80, 32), (194, 134, 44), (222, 34, 34), (255, 214, 120)],
    'violeta': [(0, 0, 0), (22, 12, 40), (48, 28, 84), (78, 46, 128), (118, 78, 174), (176, 140, 226), (236, 30, 52), (240, 226, 255)],
    'gris': [(0, 0, 0), (20, 20, 24), (48, 48, 54), (78, 78, 86), (120, 120, 130), (184, 184, 194), (236, 24, 36), (244, 244, 250)],
    'alba': [(0, 0, 0), (58, 26, 40), (104, 44, 58), (160, 74, 66), (218, 122, 78), (252, 198, 122), (236, 40, 52), (255, 240, 200)],
}

class Pic:
    def __init__(s, back=5): s.a = np.full((H, W), back, 'uint8')
    def _put(s, m, tone): s.a[m] = tone
    def shape(s, draw, tone):
        """Dibuja a lo grande y se queda con los puntos que ocupan mas de la mitad: bordes limpios, sin suavizar."""
        im = Image.new('L', (W * K, H * K)); draw(ImageDraw.Draw(im)); s._put(np.asarray(im.resize((W, H), Image.BOX)) > 127, tone); return s
    def poly(s, pts, tone, smooth=False): return s.shape(lambda d: d.polygon([(x * K, y * K) for x, y in (curve(pts) if smooth else pts)], fill=255), tone)
    def ell(s, x0, y0, x1, y1, tone): return s.shape(lambda d: d.ellipse((x0 * K, y0 * K, x1 * K, y1 * K), fill=255), tone)
    def rect(s, x0, y0, x1, y1, tone):
        if x1 >= 0 and y1 >= 0: s.a[max(0, y0):y1 + 1, max(0, x0):x1 + 1] = tone
        return s
    def line(s, pts, w, tone, smooth=False):
        p = [(x * K, y * K) for x, y in (curve(pts, False) if smooth else pts)]
        def go(d):
            d.line(p, fill=255, width=int(w * K), joint='curve')
            for x, y in p: r = w * K / 2; d.ellipse((x - r, y - r, x + r, y + r), fill=255)
        return s.shape(go, tone)
    def rows(s, x, y, art, tones, n=1):
        for j, r in enumerate(art):
            for i, ch in enumerate(r):
                if ch in tones: s.rect(x + i * n, y + j * n, x + i * n + n - 1, y + j * n + n - 1, tones[ch])
        return s
    def fig(s, im, x, y, h, tones, flip=False, clip=None, cut=1.0, small=26, holes=14, mute=None):
        """Una figura reducida a tonos: `tones` es [(luz desde, tono), ...]; x, su centro; y, sus pies; clip, lo que se enmascara."""
        im = im.crop(im.getchannel('A').getbbox()); im = im.crop((0, 0, im.width, int(im.height * cut)))
        if flip: im = ImageOps.mirror(im)
        w = max(1, round(im.width * h / im.height)); a = np.asarray(im).astype(float); al = a[..., 3:] / 255
        pre = Image.fromarray((a[..., :3] * al).astype('uint8')).convert('L').resize((w, h), Image.BOX); alpha = np.asarray(im.getchannel('A').resize((w, h), Image.BOX)).astype(float)
        lum = np.asarray(pre).astype(float) / np.maximum(alpha / 255, .01); x0, y0 = round(x - w / 2), y - h
        out = np.full((h, w), 255, 'uint8')
        base = sorted(tones)[0][1]
        for low, tone in sorted(tones): out[(alpha > 127) & (lum >= low)] = tone
        if mute is not None: # la cara y el cuello, silueta sin mas
            m = out[max(0, mute[1] - y0):max(0, mute[3] - y0), max(0, mute[0] - x0):max(0, mute[2] - x0)]; m[m < 255] = base
        out = clean(out, base, small, holes)
        for j in range(h):
            for i in range(w):
                if out[j, i] < 255 and 0 <= y0 + j < H and 0 <= x0 + i < W and (clip is None or clip(x0 + i, y0 + j)): s.a[y0 + j, x0 + i] = out[j, i]
        return s
    def image(s, pal='sepia'): return Image.fromarray(np.array(PALS[pal], 'uint8')[s.a])

def curve(pts, closed=True, n=10):
    out, L = [], len(pts)
    for i in range(L if closed else L - 1):
        p = [pts[(i + k) % L] if closed else pts[min(L - 1, max(0, i + k))] for k in (-1, 0, 1, 2)]
        for j in range(n):
            t = j / n
            out.append(tuple(.5 * (2 * p[1][c] + (p[2][c] - p[0][c]) * t + (2 * p[0][c] - 5 * p[1][c] + 4 * p[2][c] - p[3][c]) * t * t + (3 * p[1][c] - p[0][c] - 3 * p[2][c] + p[3][c]) * t ** 3) for c in (0, 1)))
    return out if closed else out + [pts[-1]]

def clean(a, base, small, holes):
    """Fuera las motas: las manchas de menos de `small` puntos, al tono de la silueta; los agujeros de menos de `holes` dentro de una mancha, rellenos."""
    a = a.copy(); h, w = a.shape
    for _ in range(2):
        seen = np.zeros((h, w), bool)
        for j in range(h):
            for i in range(w):
                if seen[j, i]: continue
                t, todo, spot, near = a[j, i], [(j, i)], [], {}
                seen[j, i] = True
                while todo:
                    y, x = todo.pop(); spot.append((y, x))
                    for b, c in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
                        if not (0 <= b < h and 0 <= c < w): continue
                        if a[b, c] == t:
                            if not seen[b, c]: seen[b, c] = True; todo.append((b, c))
                        else: near[a[b, c]] = near.get(a[b, c], 0) + 1
                if t == 255 or not near: continue
                inside = {k: v for k, v in near.items() if k != 255}
                if t != base and len(spot) < small:
                    for y, x in spot: a[y, x] = base
                elif t == base and len(spot) < holes and inside and 255 not in near:
                    k = max(inside, key=inside.get)
                    for y, x in spot: a[y, x] = k
    return a

def ray(n): return Image.open(RAY + n + '.png').convert('RGBA')
def frame(sheet, name):
    t = next(t for t in ET.parse(sheet + '.xml').getroot() if (t.get('name') or '') == name); x, y, w, h = (int(float(t.get(k))) for k in ('x', 'y', 'width', 'height'))
    m = Image.open(sheet + '.png').convert('RGBA').crop((x, y, x + w, y + h)); return m.rotate(90, expand=True) if t.get('rotated') == 'true' else m
def bf(n): return frame(CH + 'BOYFRIEND', n)

HEART = ['.##...##.', '####.####', '#########', '#########', '#########', '.#######.', '..#####..', '...###...', '....#....']
STAR = ['....#....', '....#....', '...###...', '#########', '.#######.', '..#####..', '..#####..', '.##...##.', '.#.....#.']
BOW = ['##.....##', '###...###', '####.####', '..#####..', '.#######.', '##.###.##', '##.###.##', '##.###.##']

def heart(p, x, y, n=1, tone=6): return p.rows(x, y, HEART, {'#': tone}, n)
def star(p, x, y, tone, hollow=None, n=1):
    p.rows(x, y, STAR, {'#': tone}, n)
    if hollow is not None:
        for j in range(1, 8):
            for i in range(1, 8):
                if STAR[j][i] == '#' and all(STAR[j + b][i + a] == '#' for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))): p.rect(x + i * n, y + j * n, x + i * n + n - 1, y + j * n + n - 1, hollow)
    return p

# ---------------------------------------------------------------- los personajes
def face(p, x, y, h, tone=7):
    """Lo unico encendido de su cara: `x`, `y`, el centro de arriba de su silueta; `h`, lo que mide."""
    a, b, t = max(2, round(h * .036)), max(3, round(h * .078)), max(1, round(h * .022)); ey = round(y + h * .355)
    p.rect(round(x - b), ey, round(x - a), ey + t - 1, tone); p.rect(round(x + a), ey, round(x + b), ey + t - 1, tone)
    w, cy, deep = h * .085, y + h * .445, h * .05
    p.shape(lambda d: d.chord(((x - w) * K, (cy - deep * 1.6) * K, (x + w) * K, (cy + deep) * K), 8, 172, fill=255), tone)

def sleeve(p, ax, ay, bx, by, h, tone=3, dark=1, hand=True):
    """Una manga suelta, estrecha en el hombro y ancha en la muneca, que cuelga por debajo del brazo, con su cinta."""
    L = math.hypot(bx - ax, by - ay) or 1; dx, dy = (bx - ax) / L, (by - ay) / L; nx, ny = (-dy, dx) if dx >= 0 else (dy, -dx)  # la normal, hacia abajo
    a, up, low = h * .045, h * .055, h * (.09 + .09 * abs(dx))
    if hand: r = h * .045; cx, cy = bx + dx * r * .8, by + dy * r * .8; p.ell(cx - r, cy - r, cx + r, cy + r, dark)
    end = (bx + nx * low - dx * h * .02, by + ny * low + h * .02); rim = (bx - nx * up, by - ny * up)
    p.poly([(ax - nx * a, ay - ny * a), rim, end, ((ax + end[0]) / 2 + nx * h * .035, (ay + end[1]) / 2 + ny * h * .035), (ax + nx * a, ay + ny * a)], tone)
    k = h * .05
    for u, v in ((.12, .42), (.56, .86)):
        q = [(rim[0] + (end[0] - rim[0]) * t - dx * k, rim[1] + (end[1] - rim[1]) * t - dy * k) for t in (u, v)]; p.line(q, max(1, h * .016), dark)
def her(p, x, y, h, left=None, right=None, tone=1, cloth=3, lit=7, legs=False, clip=None):
    """Raymond. `x`, su centro; `y`, lo alto del lazo; `h`, del lazo al final de la falda. `left` y `right`, donde tiene cada mano (si no, caidas)."""
    p.fig(ray('sinister'), x, y + h, h, [(0, tone), (150, cloth)], mute=(0, round(y + h * .23), W, H + 99), clip=clip)
    if legs:
        f = y + h; p.poly([(x - h * .27, f - h * .1), (x + h * .27, f - h * .1), (x + h * .35, f + h * .1), (x - h * .35, f + h * .1)], tone)
        for s in (-1, 1): p.rect(round(x + s * h * .1 - 2), round(f + h * .1), round(x + s * h * .1 + 2), round(f + h * .18), tone); p.rect(round(x + s * h * .11 - 3), round(f + h * .17), round(x + s * h * .11 + 3), round(f + h * .19), tone)
        p.rect(round(x - h * .33), round(f + h * .07), round(x + h * .33), round(f + h * .07), cloth)
    for s, to in ((-1, left), (1, right)):
        if to is False: continue
        ax, ay = x + s * h * .135, y + h * .63
        sleeve(p, ax, ay, *(to or (x + s * h * .215, y + h * .86)), h, cloth, tone, to is not None)
    n = max(1, round(h / 60)); p.rows(round(x - 2.5 * n), round(y + h * .57), ['..#..', '.###.', '#####', '##.##'], {'#': 3 if tone == 2 else 5}, n)  # el panuelo
    if lit: face(p, x, y, h, lit)

def boy(p, x, feet, h=38, right=True, dark=1, light=3):
    """BF, siempre en la misma postura."""
    return p.fig(bf('BF idle dance0007'), x, feet, h, [(0, dark), (118, light)], flip=right, small=10, holes=6)

def buggy(p, x, feet, h):
    """Buggy: la gorra un tono por encima, y encendidos los ojos, los dientes y el escudo."""
    im = frame(SG + 'buggy', 'idle_0005'); a = np.asarray(im).astype(int).copy(); r, g, b = a[..., 0], a[..., 1], a[..., 2]
    white = (np.minimum(np.minimum(r, g), b) > 165); cap = (r > 180) & (g > 60) & (g < 190) & (b < 90)
    a[..., :3] = np.where(white, 255, np.where(cap, 128, 0))[..., None]
    return p.fig(Image.fromarray(a.astype('uint8'), 'RGBA'), x, feet, h, [(0, 1), (70, 3), (190, 7)], small=5, holes=4)

# ---------------------------------------------------------------- los decorados
def sky(disc=None):
    p = Pic(5)
    if disc: x, y, r = disc; p.ell(x - r, y - r, x + r, y + r, 7)
    return p
def hills(p, pts, tone): return p.poly(list(pts) + [(200, 108), (0, 108)], tone, True)
def window(p, x0, y0, x1, y1, disc):
    """La ventana de su cuarto, con la luna."""
    p.rect(x0 - 3, y0 - 3, x1 + 3, y1 + 3, 1); p.rect(x0, y0, x1, y1, 5); q = Pic(9); q.ell(disc[0] - disc[2], disc[1] - disc[2], disc[0] + disc[2], disc[1] + disc[2], 7)
    p.a[y0:y1 + 1, x0:x1 + 1] = np.where(q.a[y0:y1 + 1, x0:x1 + 1] == 7, 7, p.a[y0:y1 + 1, x0:x1 + 1]); m = (x0 + x1) // 2; p.rect(m - 1, y0, m + 1, y1, 1); return p
def bell(p, x, base, w, h, tone=7, inside=6, n=1, plate=3):
    """Un alma en su campana de cristal."""
    hw = w / 2; t = 2 if w > 24 else 1
    p.line([(x - hw, base), (x - hw, base - h * .55), (x - hw * .72, base - h * .87), (x, base - h), (x + hw * .72, base - h * .87), (x + hw, base - h * .55), (x + hw, base)], t, tone, True)
    r = max(1.2, w * .07); p.ell(x - r, base - h - r * 2, x + r, base - h, tone); heart(p, round(x - 4.5 * n), round(base - h * .5 - 4.5 * n), n, inside)
    p.rect(round(x - hw - w * .12), base, round(x + hw + w * .12), base + max(1, round(w * .1)), plate); p.rect(round(x - hw - w * .12), base, round(x + hw + w * .12), base, 5); return p
def screen(p, x0, y0, x1, y1):
    """La pantalla: marco oscuro y pie."""
    p.rect(x0 - 5, y0 - 5, x1 + 5, y1 + 6, 1); p.rect(x0, y0, x1, y1, 5); return p
def room(): p = Pic(2); p.rect(0, 84, 199, 107, 3); p.rect(0, 84, 199, 85, 1); return p

# ---------------------------------------------------------------- final 1
def e1a():  # el contrato, y el alma en su mano; detras, los contratos de las otras
    p = room(); window(p, 100, 6, 192, 78, (118, 26, 12))
    her(p, 152, 8, 112, left=(120, 68)); heart(p, 106, 42, 2)
    for x, y in ((6, 8), (22, 8), (6, 30), (22, 30), (6, 52), (22, 52)): p.rect(x, y, x + 12, y + 18, 1); p.rect(x + 1, y + 1, x + 11, y + 17, 4); p.rect(x + 3, y + 3, x + 9, y + 3, 2); p.rect(x + 3, y + 5, x + 8, y + 5, 2); heart(p, x + 2, y + 8, 1, 7)
    p.poly([(42, 14), (90, 14), (90, 92), (42, 92)], 1); p.rect(44, 16, 88, 92, 7); p.rect(39, 10, 93, 17, 1); p.rect(40, 11, 92, 16, 5); p.rect(39, 90, 93, 100, 1); p.rect(40, 91, 92, 99, 5); p.rect(40, 95, 92, 95, 4)  # el suyo, larguisimo
    rnd = random.Random(3); p.rect(53, 21, 79, 23, 2)
    for y in range(28, 88, 4): p.rect(48, y, 48 + rnd.randrange(22, 36), y, 4)
    return p
def e1b():  # en su mesa, y las otras seis en la estanteria
    p = room(); window(p, 126, 8, 192, 74, (146, 26, 13)); her(p, 164, 14, 88)
    for j in (0, 1):
        for i in range(3): bell(p, 17 + i * 22, 30 + j * 34, 15, 20, 7, 7)
        p.rect(2, 32 + j * 34, 70, 34 + j * 34, 1); p.rect(8, 35 + j * 34, 10, 38 + j * 34, 1); p.rect(62, 35 + j * 34, 64, 38 + j * 34, 1)
    p.rect(0, 86, 199, 107, 1); p.rect(0, 86, 199, 87, 3); bell(p, 98, 86, 46, 62, 7, 6, 3); p.rect(84, 95, 112, 103, 5); p.rect(88, 98, 97, 98, 1); p.rect(88, 100, 107, 100, 1); return p
def e1c():  # le apaga las estrellas
    p = Pic(2); hills(p, [(0, 92), (60, 86), (130, 92), (200, 84)], 1)
    for i, (x, y) in enumerate(((12, 26), (34, 40), (56, 22), (78, 44), (98, 28))): p.rect(x + 4, 0, x + 4, y, 3); star(p, x - 4, y, 4, 2, 2)
    p.rect(128, 0, 128, 46, 5); p.rect(126, 44, 130, 48, 5); her(p, 160, 12, 104, left=(131, 54)); boy(p, 54, 98, 36); return p

# ---------------------------------------------------------------- final 2
def e2a():  # el enchufe de la barra de vida
    p = sky(); p.rect(0, 86, 199, 107, 3); p.rect(0, 86, 199, 87, 1)
    heart(p, 10, 14, 2); p.rect(32, 16, 104, 29, 1); p.rect(34, 18, 102, 27, 3); p.rect(34, 18, 36, 27, 7)
    p.line([(104, 24), (114, 34), (104, 50), (88, 58), (92, 74), (112, 76), (120, 66)], 2, 1, True)
    her(p, 160, 8, 112, left=(126, 56)); p.rect(115, 38, 126, 50, 1); p.rect(117, 40, 124, 48, 3); p.rect(117, 32, 118, 38, 1); p.rect(123, 32, 124, 38, 1)
    for x, y in ((112, 28), (120, 25), (129, 29)): p.rect(x, y, x + 1, y + 2, 7)
    return boy(p, 46, 100, 40)
def giant(glyphs):
    p = sky(); her(p, 116, -12, 128, tone=2, cloth=2, left=False, right=False)
    hills(p, [(0, 88), (40, 82), (96, 87), (150, 80), (200, 90)], 1); boy(p, 36, 87, 36); glyphs(p); return p
def e2b():  # enorme, y las estrellas gastadas
    def spent(p):
        for x, y in ((8, 14), (26, 34), (60, 46), (184, 14), (186, 48), (54, 10)): star(p, x, y, 3, 5)
        for x, y in ((58, 93), (88, 96), (122, 90), (154, 94), (14, 96), (182, 97)): star(p, x, y, 3, 1)
    return giant(spent)
def e2c():  # lo tenia todo
    p = room(); window(p, 58, 6, 142, 70, (76, 22, 10)); her(p, 100, 4, 104, left=False, right=False); p.rect(0, 86, 199, 107, 1); p.rect(0, 86, 199, 87, 3)
    for i, name in enumerate(('heart_locket', 'garfields_plush', 'yin_yang_orb', 'love_letter')):
        x = 24 + i * 50; p.rect(x - 14, 82, x + 14, 85, 5); p.rect(x - 14, 85, x + 14, 85, 3); thing(p, name, x, 82, 28)
    return p
def lock(p, x, y):
    p.line([(x + 6, y + 14), (x + 6, y + 7), (x + 14, y + 1), (x + 22, y + 7), (x + 22, y + 14)], 3, 1, True); p.rect(x, y + 13, x + 28, y + 34, 1); p.rect(x + 2, y + 15, x + 26, y + 32, 5); p.ell(x + 11, y + 18, x + 17, y + 24, 1); p.rect(x + 13, y + 22, x + 15, y + 29, 1); return p
def e2d():  # treinta y dos letras, y cerrado
    p = room(); screen(p, 12, 10, 124, 72); p.rect(12, 10, 124, 17, 2); p.rect(16, 13, 48, 14, 5); p.rect(56, 78, 80, 88, 1); p.rect(44, 88, 92, 91, 1)
    rnd = random.Random(32)
    for j in range(4):
        for i in range(8):
            x, y = 18 + i * 13, 23 + j * 12; p.rect(x, y, x + 9, y + 8, 7)
            for a in range(3): p.rect(x + 2 + a * 2, y + 2 + rnd.randrange(3), x + 3 + a * 2, y + 3 + rnd.randrange(4), 1)
    her(p, 162, 12, 104, left=(130, 62)); return lock(p, 12, 71)
def e2e():  # lo ha cambiado, o no
    signs = {'?': ['.###.', '#...#', '....#', '..##.', '..#..', '.....', '..#..'], '7': ['#####', '....#', '...#.', '..#..', '..#..', '..#..', '..#..'], 'K': ['#...#', '#..#.', '#.#..', '##...', '#.#..', '#..#.', '#...#'],
             '3': ['####.', '....#', '....#', '.###.', '....#', '....#', '####.']}
    def code(p):
        for x, y, k in ((6, 10, '7'), (28, 30, '?'), (52, 8, 'K'), (62, 40, '3'), (178, 10, '?'), (186, 40, '7'), (2, 44, 'K')): p.rows(x, y, signs[k], {'#': 3}, 2)
    return giant(code)

# ---------------------------------------------------------------- final 3
ICONS = {'raymond': BOW, 'gaster': ['..#####..', '.#######.', '##..#..##', '##..#..##', '#########', '.##...##.', '.#######.', '..#####..'], 'femme': ['#.......#', '##.###.##', '.#######.', '#########', '##.###.##', '#.#####.#', '#..###..#', '#.......#'],
         'tetoling': ['...###...', '##.###.##', '#########', '#########', '##.###.##', '##.###.##', '.#.....#.', '.#.....#.'], 'phanes': ['##.....##', '#########', '#########', '#..###..#', '#########', '#.......#', '#########', '#########']}
def tasks(five):
    p = Pic(2); p.poly([(26, 60), (174, 60), (200, 108), (0, 108)], 4); screen(p, 26, 9, 174, 74); p.rect(26, 9, 174, 16, 2); p.rect(166, 11, 171, 14, 5); p.rect(30, 12, 62, 13, 5); p.rect(88, 80, 112, 90, 1); p.rect(70, 90, 130, 93, 1)
    rnd = random.Random(8); last = 5 if five else 1; step = 9
    for i in range(6):
        y = 19 + i * step; on = i >= 6 - last
        if on: p.rect(26, y, 174, y + 8, 1)
        if on: p.rows(31, y, list(ICONS.values())[i - 6 + last if five else 0], {'#': 7})
        else: p.rect(33, y + 2, 37, y + 6, 3)
        p.rect(46, y + 3, 46 + rnd.randrange(34, 66), y + 5, 7 if on else 3); p.rect(148, y + 3, 168, y + 5, 7 if on else 4)
        if on and five and i < 5: p.rect(26, y + 8, 174, y + 8, 2)
    return boy(p, 166, 106, 32, False)
def e3a(): return tasks(False)
def e3c(): return tasks(True)
def monitor():
    p = Pic(2); p.poly([(44, 60), (156, 60), (194, 108), (6, 108)], 4); screen(p, 46, 9, 154, 82); p.rect(52, 14, 148, 82, 7); return p
def through(x, y): return y > 87 or 46 <= x <= 154
def e3b():  # sale de la pantalla
    p = monitor(); her(p, 100, 12, 110, left=(58, 92), right=(142, 92), clip=through); return p
def e3d():  # los cinco
    p = monitor(); S = R + 'assets/shared/images/'; inside = lambda x, y: y < 83 and 46 <= x <= 154
    g = Image.open(S + 'gaster_shop/gaster.png').convert('RGBA'); k = g.height / 11; g = g.crop((0, round(k), g.width, round(k * 2)))
    for im, x, y, h, flip in ((g, 66, 84, 52, False), (frame(S + 'shops/femme/femme', 'standby0001'), 133, 96, 74, False), (Image.open(S + 'shops/tetoling/tetos/0_0.png').convert('RGBA'), 72, 104, 46, False), (frame(S + 'shops/phanes/phanes', 'cool0000'), 134, 100, 42, False)): p.fig(im, x, y, h, [(0, 3 if h > 50 else 2)], clip=inside)
    for x, y in ((66, 45), (133, 41), (73, 70), (131, 70)): p.rect(x - 4, y, x - 2, y + 1, 7); p.rect(x + 2, y, x + 4, y + 1, 7)
    her(p, 100, 12, 110, left=(64, 98), right=(136, 98), clip=through); return p

# ---------------------------------------------------------------- Buggy
def e4a():  # lleno, y su premio
    p = sky(); hills(p, [(0, 84), (60, 78), (130, 84), (200, 76)], 3); buggy(p, 58, 106, 82)
    for x, y in ((6, 10), (24, 30), (6, 62), (184, 8), (182, 46), (104, 8), (108, 84), (92, 60)): star(p, x, y, 7)
    her(p, 150, 6, 112, left=(92, 38)); return p
def e4b():  # sin estrellas y sin luz
    p = Pic(1); p.poly([(88, 0), (112, 0), (148, 94), (52, 94)], 2); p.ell(46, 84, 154, 104, 4); boy(p, 100, 98, 40, dark=0, light=3)
    for x, y in ((12, 80), (30, 94), (162, 92), (182, 78), (24, 66), (170, 66)): star(p, x, y, 3, 1)
    face(p, 168, -22, 116); return p
def e4c():  # la mano; alrededor, las otras seis
    p = Pic(1); p.ell(-22, -18, 126, 130, 2); p.ell(18, 22, 86, 90, 4)
    for t in (196, 165, 134, 103, 72, 41): heart(p, round(52 + 44 * math.cos(math.radians(t)) - 9), round(55 - 44 * math.sin(math.radians(t)) - 9), 2, 7)
    her(p, 150, 4, 122, left=(88, 66), tone=0, cloth=3); heart(p, 38, 43, 3); return p

# ---------------------------------------------------------------- con una maldicion
def e5a():  # se la entrega el; las otras seis cuelgan de su puerta
    p = sky(); hills(p, [(0, 90), (60, 86), (130, 90), (200, 86)], 3); p.rect(108, 0, 113, 90, 4); p.rect(189, 0, 194, 90, 4); p.rect(96, 4, 199, 10, 4); p.rect(102, 17, 199, 20, 4)
    for x, y in ((117, 34), (127, 48), (133, 28), (162, 28), (168, 48), (178, 34)): p.rect(x + 4, 21, x + 4, y, 1); heart(p, x, y, 1, 7)
    her(p, 152, 30, 64, legs=True); boy(p, 44, 102, 42); p.line([(56, 86), (68, 79)], 4, 3); p.ell(66, 74, 73, 81, 1); heart(p, 64, 54, 2); return p
def e5b():  # de paseo, con las siete
    p = sky((152, 38, 30)); hills(p, [(0, 82), (50, 76), (120, 82), (200, 74)], 3); hills(p, [(0, 98), (100, 92), (200, 98)], 1); hand = (121, 66)
    for x, y in ((6, 54), (32, 48), (58, 52), (4, 74), (24, 68), (78, 62)): p.line([(x + 8, y + 4), ((x + 8 + hand[0]) / 2, (y + 4 + hand[1]) / 2 + 6), hand], 1, 1, True); heart(p, x, y, 1, 7); p.rect(x, y + 4, x + 8, y + 4, 1)
    p.line([(72, 86), (100, 84), hand], 1.4, 7, True); heart(p, 46, 74, 3); p.rect(45, 85, 73, 87, 1); p.rect(57, 88, 61, 91, 7)
    her(p, 152, 20, 68, left=(126, 63), legs=True); return p

# ---------------------------------------------------------------- el bueno
def good():  # la ultima cancion, y ella deshaciendose
    p = sky((100, 62, 32))
    for y, h in ((20, 2), (32, 1), (46, 2)): p.a[y:y + h] = np.where(p.a[y:y + h] == 5, 4, p.a[y:y + h])
    hills(p, [(0, 88), (60, 82), (130, 84), (200, 90)], 2); boy(p, 48, 98, 42, dark=1, light=1)
    q = Pic(99); her(q, 150, 10, 76, legs=True, lit=0, cloth=1); rnd = random.Random(6)
    for j in range(0, H, 3):
        for i in range(0, W, 3):
            c = q.a[j:j + 3, i:i + 3]; k = min(1, max(0, (i - 138) / 40))
            if (c != 99).sum() < 5: continue
            if rnd.random() < k * 1.1:
                if rnd.random() < .5: x, y = i + 6 + rnd.randrange(34), j - rnd.randrange(30); p.rect(x, y, x + 1, y + 1, rnd.choice((1, 2, 7)))
            else: p.a[j:j + 3, i:i + 3] = np.where(c != 99, 1, p.a[j:j + 3, i:i + 3])
    return p

def thing(p, name, x, base, h):
    """Un objeto del inventario, a tonos."""
    t = next(t for t in ET.parse(R + 'assets/shared/images/items/items.xml').getroot() if (t.get('name') or '').startswith(name)); a, b, w, hh = (int(float(t.get(k))) for k in ('x', 'y', 'width', 'height'))
    return p.fig(Image.open(R + 'assets/shared/images/items/items.png').convert('RGBA').crop((a, b, a + w, b + hh)), x, base, h, [(0, 1), (90, 3), (170, 7)], small=3, holes=2)

ALL = [('ending1_a', e1a), ('ending1_b', e1b), ('ending1_off', e1c), ('ending2_a', e2a), ('ending2_b', e2b), ('ending2_items', e2c), ('ending2_code', e2d), ('ending2_changed', e2e), ('ending3_a', e3a), ('ending3_b', e3b), ('ending3_five', e3c), ('ending3_all', e3d),
       ('ending4_a', e4a), ('ending4_b', e4b), ('ending4_c', e4c), ('ending5_a', e5a), ('ending5_b', e5b), ('good', good)]
if __name__ == '__main__':
    if len(sys.argv) > 1:
        n, c = 3, 5; s = Image.new('RGB', (c * (W * n + 12) + 12, math.ceil(len(ALL) / c) * (H * n + 12) + 12), (30, 30, 38))
        for i, (name, f) in enumerate(ALL): s.paste(f().image('alba' if name == 'good' else 'sepia').resize((W * n, H * n), 0), (12 + i % c * (W * n + 12), 12 + i // c * (H * n + 12)))
        s.save(sys.argv[1]); print(s.size)
    else:
        out = R + 'assets/shared/images/raymond/endings/'; os.makedirs(out, exist_ok=True)
        for name, f in ALL: f().image('alba' if name == 'good' else 'sepia').save(out + name + '.png', optimize=True)
        print(len(ALL), 'dibujos')
