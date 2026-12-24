"""Las laminas de los cuatro finales de Raymond (24/12/2026): python tools/build_raymond_endings.py

PROVISIONALES: el usuario aun no ha decidido que se ve en cada final. Se dibujan con los retratos que ya hay, ventanas de Windows 98 inventadas y
objetos de pixel. El titulo y los textos los pone states/RaymondFinaleState por debajo (desde y = 520). Salida: images/raymond/ending1..3.png y good.png.
"""
import math, os, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IMG = os.path.join(ROOT, 'assets', 'shared', 'images')
W, H = 1280, 720
GRAY, DARK, LIGHT, BLUE = (198, 198, 206), (96, 96, 108), (250, 250, 255), (54, 34, 110)


def font(size, name='8bit-jve.ttf'):
    return ImageFont.truetype(os.path.join(ROOT, 'assets', 'fonts', name), size)


def text(im, xy, s, size, fill, anchor='la', name='8bit-jve.ttf'):
    ImageDraw.Draw(im).text(xy, s, font=font(size, name), fill=fill, anchor=anchor)


def face(name, size, light=1.0, tint=None):
    im = Image.open(os.path.join(IMG, 'raymond', name + '.png')).convert('RGBA').resize((size, size), Image.LANCZOS)
    a = np.asarray(im).astype(float)
    a[..., :3] *= light
    if tint is not None:
        a[..., :3] = a[..., :3] * .55 + np.array(tint) * .45 * a[..., :3].mean(-1, keepdims=True) / 128
    return Image.fromarray(np.clip(a, 0, 255).astype('uint8'), 'RGBA')


def glow(cx, cy, rx, ry, color, power=1.0, back=(0, 0, 0)):
    y, x = np.mgrid[0:H, 0:W]
    k = np.clip(1 - np.sqrt(((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2), 0, 1) ** 1.6 * power
    a = np.array(back)[None, None] * (1 - k[..., None]) + np.array(color)[None, None] * k[..., None]
    return Image.fromarray(np.clip(a, 0, 255).astype('uint8'), 'RGB').convert('RGBA')


def fade(im, top=470, bottom=520):
    """Lo de abajo, a negro: ahi van los textos."""
    a = np.asarray(im).astype(float)
    k = np.clip((bottom - np.arange(H)) / (bottom - top), 0, 1)[:, None, None]
    a[..., :3] *= k
    return Image.fromarray(a.astype('uint8'), 'RGBA')


def window(im, x, y, w, h, title, active=True):
    d = ImageDraw.Draw(im)
    d.rectangle((x + 8, y + 8, x + w + 7, y + h + 7), fill=(0, 0, 0, 255))
    d.rectangle((x, y, x + w - 1, y + h - 1), fill=GRAY)
    d.line((x, y + h - 1, x, y, x + w - 1, y), fill=LIGHT, width=3)
    d.line((x, y + h - 2, x + w - 2, y + h - 2, x + w - 2, y), fill=DARK, width=3)
    d.rectangle((x + 6, y + 6, x + w - 8, y + 42), fill=BLUE if active else (120, 120, 132))
    text(im, (x + 16, y + 24), title, 32, LIGHT, 'lm')
    d.rectangle((x + w - 42, y + 11, x + w - 14, y + 37), fill=GRAY, outline=DARK)
    text(im, (x + w - 27, y + 24), 'X', 32, (0, 0, 0), 'mm')


def button(im, x, y, w, h, label, down=False):
    d = ImageDraw.Draw(im)
    a, b = (DARK, LIGHT) if down else (LIGHT, DARK)
    d.rectangle((x, y, x + w, y + h), fill=GRAY)
    d.line((x, y + h, x, y, x + w, y), fill=a, width=3)
    d.line((x, y + h, x + w, y + h, x + w, y), fill=b, width=3)
    text(im, (x + w // 2, y + h // 2), label, 32, (0, 0, 0), 'mm')


def heart(size):
    return Image.open(os.path.join(IMG, 'cards', 'heart.png')).convert('RGBA').resize((size, size), Image.NEAREST)


def save(im, name):
    im.convert('RGB').save(os.path.join(IMG, 'raymond', name + '.png'), optimize=True)


def ending1():
    """El alma, en una campana de cristal sobre su mesa."""
    im = glow(560, 260, 760, 420, (74, 34, 120), .8, (6, 3, 12))
    im.alpha_composite(face('confident', 640, .5, (120, 60, 200)), (600, -30))
    d = ImageDraw.Draw(im)
    d.rectangle((0, 430, W, 440), fill=(92, 58, 70))
    d.rectangle((0, 440, W, H), fill=(44, 26, 38))
    halo = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(halo).ellipse((230, 120, 610, 460), fill=(255, 40, 60, 90))
    im.alpha_composite(halo.filter(ImageFilter.GaussianBlur(60)))
    im.alpha_composite(heart(112), (364, 262))
    glass = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    g = ImageDraw.Draw(glass)
    g.rounded_rectangle((290, 120, 550, 640), 128, fill=(190, 200, 255, 34), outline=(214, 220, 255, 210), width=5)
    g.arc((318, 146, 430, 420), 176, 268, fill=(255, 255, 255, 200), width=8)
    g.rectangle((280, 424, 560, 660), fill=(0, 0, 0, 0))
    im.alpha_composite(glass)
    d = ImageDraw.Draw(im)
    d.rectangle((262, 418, 578, 446), fill=(58, 34, 30), outline=(20, 10, 12), width=4)
    d.ellipse((408, 100, 432, 124), fill=(224, 200, 120), outline=(70, 50, 20), width=3)
    d.rectangle((338, 452, 502, 494), fill=(236, 226, 196), outline=(60, 40, 30), width=3)
    text(im, (420, 473), '1x SOUL', 32, (60, 30, 40), 'mm')
    save(fade(im, 500, 516), 'ending1')


def ending2():
    """La ventana del apagado, cancelada al 99 %, y ella encima."""
    im = glow(640, 220, 820, 420, (52, 24, 92), .9, (4, 2, 8))
    im.alpha_composite(face('happy', 560, .92), (360, -64))
    window(im, 300, 290, 680, 210, 'Shutdown')
    text(im, (330, 352), 'Shutting down Raymond...', 32, (0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle((330, 392, 950, 428), fill=LIGHT, outline=DARK, width=3)
    for i in range(26):
        d.rectangle((336 + i * 23, 398, 354 + i * 23, 422), fill=(120, 60, 200) if i < 25 else (220, 40, 60))
    button(im, 580, 444, 170, 40, 'Close', False)
    button(im, 770, 444, 180, 40, 'CANCEL', True)
    text(im, (330, 464), '99%', 32, (170, 20, 40), 'lm')
    save(fade(im, 502, 518), 'ending2')


def ending3():
    """La lista de tareas: todo se puede cerrar menos ella."""
    im = glow(640, 250, 900, 460, (24, 26, 74), .9, (3, 3, 10))
    im.alpha_composite(face('confident', 520, .8), (806, 20))
    window(im, 90, 40, 700, 440, 'Task List')
    d = ImageDraw.Draw(im)
    d.rectangle((112, 98, 766, 400), fill=LIGHT, outline=DARK, width=3)
    rows = [('System', 'Running'), ('Clock', 'Running'), ('Your fan', 'Screaming'), ('FNF 2027 Raymonds Revenge', 'Running'), ('Raymond', 'Watching you'),
            ('Raymond (2)', 'Watching you'), ('Hope', 'Not responding')]
    for i, (a, b) in enumerate(rows):
        y = 104 + i * 41
        if i == 4: d.rectangle((116, y, 762, y + 38), fill=BLUE)
        text(im, (128, y + 19), a, 32, LIGHT if i == 4 else (20, 20, 30), 'lm')
        text(im, (750, y + 19), b, 32, LIGHT if i == 4 else (110, 20, 40) if i == 6 else (90, 90, 104), 'rm')
    button(im, 590, 416, 176, 44, 'End Task', True)
    window(im, 380, 226, 500, 190, 'Error')
    d = ImageDraw.Draw(im)
    d.ellipse((408, 288, 460, 340), fill=(214, 40, 50), outline=(90, 0, 10), width=3)
    text(im, (435, 315), 'X', 48, LIGHT, 'mm')
    text(im, (480, 286), 'Raymond could not be ended.', 32, (0, 0, 0))
    text(im, (480, 318), 'Access denied. Nice try.', 32, (0, 0, 0))
    button(im, 566, 360, 130, 42, 'OK')
    save(fade(im, 500, 516), 'ending3')


def good():
    """Amanece en el escritorio: su carpeta, vacia, y lo que queda de ella deshaciendose."""
    y = np.linspace(0, 1, H)[:, None]
    stops = [(0, (38, 30, 84)), (.35, (140, 84, 146)), (.6, (246, 158, 128)), (.8, (255, 220, 164)), (1, (255, 236, 196))]
    sky = np.zeros((H, W, 3))
    for c in range(3): sky[..., c] = np.interp(y * 1.25, [s[0] for s in stops], [s[1][c] for s in stops])
    im = Image.fromarray(sky.astype('uint8'), 'RGB').convert('RGBA')
    rnd = random.Random(24)
    d = ImageDraw.Draw(im)
    for _ in range(90):
        x, h, r = rnd.randrange(W), int(abs(rnd.gauss(0, 90))), rnd.choice((2, 2, 3))
        d.rectangle((x, h, x + r, h + r), fill=(255, 250, 230))
    # ella: se borra hacia la derecha, en cuadraditos
    a = np.asarray(face('defeated', 560)).astype(float)
    n = 10
    rng = np.random.default_rng(7)
    for by in range(0, 560, n):
        for bx in range(0, 560, n):
            k = np.clip((bx - 130) / 330, 0, 1)
            if rng.random() < k * 1.15: a[by:by + n, bx:bx + n, 3] = 0
            else: a[by:by + n, bx:bx + n, 3] *= 1 - .45 * k
    im.alpha_composite(Image.fromarray(a.astype('uint8'), 'RGBA'), (90, -4))
    d = ImageDraw.Draw(im)
    for by in range(0, 560, n):
        for bx in range(0, 560, n):
            if a[by + 4, bx + 4, 3] == 0 and rng.random() < .05:
                far = rng.random() * 340
                x, yy = 90 + bx + far, by - far * .5
                d.rectangle((x, yy, x + 7, yy + 7), fill=(250, 240, 255, 255) if rng.random() < .6 else (70, 50, 110, 255))
    window(im, 700, 170, 470, 260, 'unused')
    d = ImageDraw.Draw(im)
    d.rectangle((722, 228, 1146, 372), fill=LIGHT, outline=DARK, width=3)
    text(im, (934, 300), 'This folder is empty.', 32, (120, 120, 136), 'mm')
    text(im, (724, 400), '0 items', 32, (40, 40, 52), 'lm')
    save(fade(im, 470, 520), 'good')


if __name__ == '__main__':
    for f in (ending1, ending2, ending3, good): f()
    print('hecho')
