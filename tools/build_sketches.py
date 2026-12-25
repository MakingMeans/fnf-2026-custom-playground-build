"""Los dibujos de las secciones de calcar (24/12/2026): los trazos de cada uno, la hoja y el lapiz. Todo dibujado aqui, nuestro.

    python tools/build_sketches.py [vista.png]

Sale `assets/shared/data/sketches.json` (cada dibujo, una lista de trazos [x, y, x, y...] en px de la hoja, un punto cada 4 px) y
`assets/shared/images/sketch/` (paper, pencil). Con un argumento, ademas una lamina con todos para verlos.
"""
import json
import math
import os
import random
import subprocess
import sys
import tempfile
import wave
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IMAGES = os.path.join(ROOT, 'assets', 'shared', 'images', 'sketch')
W, H = 470, 600
STEP = 4
RATE = 44100
FFMPEG = 'C:/Program Files/Krita (x64)/bin/ffmpeg.exe'


def arc(cx, cy, rx, ry, a, b, tilt=0):
    """Un trozo de elipse, de `a` a `b` grados (0, a la derecha; 90, abajo)."""
    n = max(8, int(abs(b - a) / 4))
    out = []
    for i in range(n + 1):
        t = math.radians(a + (b - a) * i / n)
        x, y = rx * math.cos(t), ry * math.sin(t)
        c, s = math.cos(math.radians(tilt)), math.sin(math.radians(tilt))
        out.append((cx + x * c - y * s, cy + x * s + y * c))
    return out


def curve(*p):
    """Una curva que pasa por todos los puntos (Catmull-Rom)."""
    p = [p[0]] + list(p) + [p[-1]]
    out = []
    for i in range(1, len(p) - 2):
        a, b, c, d = p[i - 1:i + 3]
        for k in range(12):
            t = k / 12
            out.append(tuple(.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t
                                   + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t ** 3) for j in (0, 1)))
    return out + [p[-2]]


def even(points):
    """Los mismos trazos con un punto cada STEP px."""
    out, left = [points[0]], STEP
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        d = math.hypot(x1 - x0, y1 - y0)
        at = left
        while at <= d:
            out.append((x0 + (x1 - x0) * at / d, y0 + (y1 - y0) * at / d))
            at += STEP
        left = at - d
    if len(out) < 3:
        out.append(points[-1])
    return out


def teru():
    """Un muneco de tela para que no llueva."""
    return [arc(235, 185, 78, 74, 118, 422),
            curve((192, 246), (160, 330), (112, 418), (150, 440), (182, 412), (212, 446), (242, 414), (272, 446), (302, 412), (330, 440), (358, 416), (312, 330), (278, 246)),
            curve((186, 250), (235, 266), (284, 250)),
            [(235, 111), (235, 66)],
            arc(207, 184, 7, 11, 0, 360), arc(263, 184, 7, 11, 0, 360), curve((214, 214), (235, 226), (256, 214))]


def sun():
    out = [arc(235, 280, 88, 88, -90, 270)]
    for i in range(10):
        a = math.radians(i * 36 - 90)
        tip = (235 + 168 * math.cos(a), 280 + 168 * math.sin(a))
        out.append([(235 + 108 * math.cos(a - .17), 280 + 108 * math.sin(a - .17)), tip, (235 + 108 * math.cos(a + .17), 280 + 108 * math.sin(a + .17))])
    return out + [arc(205, 262, 11, 13, 180, 360), arc(265, 262, 11, 13, 180, 360), curve((196, 298), (235, 326), (274, 298))]


def baguette():
    out = [curve((104, 404), (92, 378), (110, 350), (210, 236), (318, 140), (352, 132), (374, 152), (370, 182), (276, 296), (160, 410), (130, 420), (104, 404))]
    for x, y in ((150, 340), (202, 286), (256, 234), (308, 186)):
        out.append(curve((x - 10, y - 4), (x + 16, y + 2), (x + 34, y + 24)))
    return out + [curve((398, 236), (408, 214), (398, 196)), curve((428, 252), (442, 218), (428, 188))]


def flower():
    out = [arc(235, 210, 34, 34, -90, 270)]
    for i in range(5):
        a = -90 + i * 72
        r = math.radians(a)
        out.append(arc(235 + 80 * math.cos(r), 210 + 80 * math.sin(r), 46, 38, 150, -150 + 360 - 360 - 0, a) if False else
                   arc(235 + 78 * math.cos(r), 210 + 78 * math.sin(r), 45, 38, 158, -158, a))
    return out + [curve((235, 324), (242, 390), (232, 470)), curve((238, 420), (290, 372), (334, 380), (300, 424), (238, 432))]


def leek():
    return [[(214, 420), (222, 230)], [(262, 420), (256, 230)],
            curve((214, 420), (206, 448), (238, 462), (270, 448), (262, 420)),
            curve((220, 462), (212, 478), (216, 492)), curve((238, 464), (238, 482), (234, 498)), curve((256, 462), (264, 478), (262, 492)),
            curve((222, 230), (196, 170), (142, 118), (112, 112), (156, 168), (206, 246)),
            curve((228, 226), (222, 150), (238, 82), (254, 150), (250, 226)),
            curve((256, 230), (284, 172), (334, 126), (364, 122), (318, 180), (270, 250)),
            curve((214, 382), (238, 390), (263, 382))]


def music():
    """Dos corcheas unidas, con cara."""
    return [arc(156, 398, 56, 44, 0, 360, -16), arc(318, 360, 56, 44, 0, 360, -16),
            [(208, 384), (208, 176), (370, 138), (370, 346)], [(208, 214), (370, 176)],
            arc(138, 392, 5, 8, 0, 360), arc(174, 384, 5, 8, 0, 360), curve((142, 412), (160, 418), (174, 404)),
            arc(300, 354, 5, 8, 0, 360), arc(336, 346, 5, 8, 0, 360), curve((304, 374), (322, 380), (336, 366))]


def bear():
    """Un oso de cuerda: un ojo de cristal, la mandibula atornillada y su llave."""
    return [arc(235, 290, 118, 106, -118, 242), arc(140, 196, 42, 42, 118, 342), arc(330, 196, 42, 42, 198, 422),
            [(235, 184), (235, 146)], arc(213, 126, 21, 19, 20, 350), arc(257, 126, 21, 19, 190, 520),
            arc(188, 268, 9, 12, 0, 360), arc(284, 266, 27, 27, 0, 360), arc(284, 266, 10, 10, 0, 360),
            arc(235, 306, 17, 11, 0, 360), [(235, 317), (235, 336)], [(168, 336), (302, 336)],
            arc(156, 340, 7, 7, 0, 360), arc(314, 340, 7, 7, 0, 360)]


DRAWINGS = {'teru': teru, 'sun': sun, 'baguette': baguette, 'flower': flower, 'leek': leek, 'music': music, 'bear': bear}


def paper():
    rnd = random.Random(24)
    out = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(out)
    d.rounded_rectangle([2, 2, W - 3, H - 3], 7, fill=(254, 254, 254, 255), outline=(84, 82, 90, 255), width=3)
    for y in range(74, H - 24, 26):  # cuadricula muy suave
        d.line([(6, y), (W - 7, y)], fill=(222, 226, 232, 255))
    for x in range(22, W - 8, 26):
        d.line([(x, 60), (x, H - 7)], fill=(232, 233, 234, 255))
    d.line([(6, 60), (W - 7, 60)], fill=(226, 150, 150, 255), width=2)
    for _ in range(500):  # fibras
        x, y = rnd.randrange(6, W - 8), rnd.randrange(6, H - 8)
        d.point((x, y), fill=(238, 238, 240, 255))
    for x in range(40, W - 30, 39):  # agujeros de la espiral
        d.ellipse([x, 14, x + 13, 27], fill=(0, 0, 0, 0), outline=(150, 140, 130, 255), width=2)
    out.save(os.path.join(IMAGES, 'paper.png'), optimize=True)


def pencil():
    """La punta, abajo a la izquierda (0, 63)."""
    k = 4
    big = Image.new('RGBA', (64 * k, 64 * k))
    d = ImageDraw.Draw(big)

    def quad(a, b, half, color):
        # a y b, distancia a la punta a lo largo de la diagonal
        n = 2 ** -.5
        pts = [(a * n - half * n, 63 - a * n - half * n), (a * n + half * n, 63 - a * n + half * n), (b * n + half * n, 63 - b * n + half * n),
               (b * n - half * n, 63 - b * n - half * n)]
        d.polygon([(x * k, y * k) for x, y in pts], fill=color)
    quad(18, 84, 8.5, (52, 40, 44, 255))
    d.polygon([(0, 63 * k), ((18 - 8.5) * .7071 * k, (63 - (18 + 8.5) * .7071) * k), ((18 + 8.5) * .7071 * k, (63 - (18 - 8.5) * .7071) * k)], fill=(52, 40, 44, 255))
    quad(19, 66, 6.2, (246, 183, 60, 255))
    quad(19, 66, 2, (255, 214, 120, 255))
    quad(66, 72, 6.2, (190, 196, 206, 255))
    quad(72, 82, 6.2, (240, 130, 140, 255))
    d.polygon([(2.2 * k, 60.8 * k), ((19 - 6.2) * .7071 * k, (63 - (19 + 6.2) * .7071) * k), ((19 + 6.2) * .7071 * k, (63 - (19 - 6.2) * .7071) * k)], fill=(240, 212, 170, 255))
    d.polygon([(1 * k, 62 * k), (3.4 * k, 55.6 * k), (7.4 * k, 59.6 * k)], fill=(52, 40, 44, 255))
    big.resize((64, 64), Image.LANCZOS).save(os.path.join(IMAGES, 'pencil.png'), optimize=True)


def sound(name, data):
    out = os.path.join(ROOT, 'assets', 'shared', 'sounds', 'sketch')
    os.makedirs(out, exist_ok=True)
    data = np.clip(data / max(1e-6, np.abs(data).max()) * .7, -1, 1)
    with tempfile.TemporaryDirectory() as tmp:
        path = os.path.join(tmp, 'a.wav')
        with wave.open(path, 'wb') as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes((data * 32767).astype('<i2').tobytes())
        subprocess.run([FFMPEG, '-y', '-loglevel', 'error', '-i', path, '-ac', '2', '-c:a', 'vorbis', '-strict', '-2', '-q:a', '5', os.path.join(out, name + '.ogg')], check=True)


def tones(notes, each, tail):
    out = np.zeros(int((len(notes) * each + tail) * RATE))
    for i, f in enumerate(notes):
        t = np.arange(int((each + tail) * RATE)) / RATE
        note = (np.sin(2 * np.pi * f * t) + .35 * np.sin(4 * np.pi * f * t) + .12 * np.sin(6 * np.pi * f * t)) * np.exp(-t * 7) * np.minimum(1, t * 300)
        at = int(i * each * RATE)
        out[at:at + len(note)] += note[:len(out) - at]
    return out


def sounds():
    rnd = np.random.default_rng(24)
    t = np.arange(int(.8 * RATE)) / RATE
    hiss = np.diff(rnd.normal(size=len(t) + 1))
    flutter = np.clip(np.sin(2 * np.pi * (9 + 16 * t) * t), 0, 1) ** 2
    thud = np.sin(2 * np.pi * 85 * t) * np.exp(-((t - .27) / .05) ** 2) * 3
    sound('page', hiss * (.25 + flutter) * np.exp(-t * 4.5) + thud)
    sound('good', tones([523.25, 659.25, 783.99, 1046.5], .085, .6))
    sound('bad', tones([311.13, 261.63, 196.0], .16, .6))


def main():
    os.makedirs(IMAGES, exist_ok=True)
    paper()
    pencil()
    sounds()
    data = {}
    for name, make in DRAWINGS.items():
        strokes = [even(s) for s in make()]
        data[name] = [[round(v, 1) for p in s for v in p] for s in strokes]
        print(name, len(strokes), 'trazos,', sum(len(s) for s in strokes) * STEP, 'px')
    with open(os.path.join(ROOT, 'assets', 'shared', 'data', 'sketches.json'), 'w', encoding='utf-8', newline='\n') as f:
        f.write('{\n' + ',\n'.join('\t%s: %s' % (json.dumps(k), json.dumps(v, separators=(',', ':'))) for k, v in data.items()) + '\n}\n')
    if len(sys.argv) > 1:
        sheet = Image.new('RGB', (W * 4, H * 2), (60, 60, 80))
        page = Image.open(os.path.join(IMAGES, 'paper.png'))
        tip = Image.open(os.path.join(IMAGES, 'pencil.png'))
        for i, (name, strokes) in enumerate(data.items()):
            p = page.copy()
            d = ImageDraw.Draw(p)
            for s in strokes:
                for j in range(0, len(s), 2):
                    if (j // 2) % 3 < 2:
                        d.ellipse([s[j] - 2, s[j + 1] - 2, s[j] + 2, s[j + 1] + 2], fill=(110, 120, 150, 255))
            sheet.paste(p, (i % 4 * W, i // 4 * H), p)
        sheet.paste(tip.resize((256, 256)), (3 * W + 100, H + 150), tip.resize((256, 256)))
        sheet.resize((W * 2, H)).save(sys.argv[1])


if __name__ == '__main__':
    main()
