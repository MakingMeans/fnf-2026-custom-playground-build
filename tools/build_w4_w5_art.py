"""Dibujos y sonidos propios de las mecanicas de W4 y W5 (23/12/2026). Escribe:
  assets/shared/images/w4/  clap, clap-strum, clap-burst (palmas de Execution Clap), followers y notice (Rot for Clout), flames (Gospel)
  assets/shared/images/w5/  mirror (aviso de Split Dance), heat (termometro de Launch Sequence)
  assets/shared/images/atrocity/bone.png y bone-e.png, assets/shared/images/paranoia/shell.png (lo que tiran los rivales)
  assets/shared/images/items/catnip_cat.png (el gato que gira del objeto Catnip)
  assets/shared/sounds/w4/  notice.ogg (la palmada de Execution Clap es ring_note: build_ring_note_sound.py)
Uso: python tools/build_w4_w5_art.py   (los sonidos, con el ffmpeg de Krita)
"""
import math
import os
import subprocess
import tempfile
import wave

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IMG = os.path.join(ROOT, 'assets', 'shared', 'images')
SND = os.path.join(ROOT, 'assets', 'shared', 'sounds')
FFMPEG = r'C:\Program Files\Krita (x64)\bin\ffmpeg.exe'
VCR = os.path.join(ROOT, 'assets', 'fonts', 'vcr.ttf')
S = 4  # se dibuja a 4x y se reduce
INK = (18, 14, 24, 255)


def save(img, path, size=None):
    if size:
        img = img.resize(size, Image.LANCZOS)
    path = os.path.join(IMG, path)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path)


def capsule(d, a, b, r, fill):
    """Linea gorda de puntas redondas."""
    d.line([a, b], fill=fill, width=int(r * 2))
    for x, y in (a, b):
        d.ellipse([x - r, y - r, x + r, y + r], fill=fill)


def hand(size, skin, shade, angle, flip):
    """Una mano abierta vista de lado, con contorno: palma, cuatro dedos y pulgar."""
    w = size
    layer = Image.new('RGBA', (w, w), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    u = w / 100
    parts = [((50, 74), (50, 52), 17)] + [((38 + i * 8, 50), (36 + i * 8.6, (26, 18, 17, 25)[i]), 5.4) for i in range(4)] + [((62, 68), (76, 50), 6)]
    for grow, color in ((3.4, INK), (0, skin)):
        for a, b, r in parts:
            capsule(d, (a[0] * u, a[1] * u), (b[0] * u, b[1] * u), (r + grow) * u, color)
    for i in range(3):  # rayas entre los dedos
        x = 41.8 + i * 8.2
        capsule(d, (x * u, 50 * u), (x * u, 36 * u), 1.1 * u, shade)
    if flip:
        layer = layer.transpose(Image.FLIP_LEFT_RIGHT)
    return layer.rotate(angle, resample=Image.BICUBIC)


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
            x = int(n / 2 - size / 2 + (gap if flip else -gap) * S)
            img.alpha_composite(h, (max(0, x), int(n / 2 - size / 2 - 1 * S)))
        return img

    save(hands(badge((255, 196, 60, 255), (122, 44, 110), 255), (255, 228, 205, 255), (196, 140, 130, 255), 11), 'w4/clap.png', (120, 120))
    strum = hands(badge((150, 152, 168, 255), (44, 44, 58), 230), (170, 172, 186, 255), (110, 112, 128, 255), 11)
    save(strum, 'w4/clap-strum.png', (120, 120))
    n = 180 * S
    burst = Image.new('RGBA', (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(burst)
    for i in range(12):
        a = i / 12 * math.tau + 0.13
        r0, r1 = (56, 84) if i % 2 else (58, 74)
        capsule(d, (n / 2 + math.cos(a) * r0 * S, n / 2 + math.sin(a) * r0 * S), (n / 2 + math.cos(a) * r1 * S, n / 2 + math.sin(a) * r1 * S), 3.4 * S, (255, 226, 120, 255))
    save(burst, 'w4/clap-burst.png', (180, 180))


def rot_for_clout():
    n, m = 250 * S, 60 * S
    img = Image.new('RGBA', (n, m), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([0, 0, n - 1, m - 1], 16 * S, fill=(14, 14, 22, 205), outline=(255, 70, 120, 255), width=3 * S)
    # una silueta con un "+"
    d.ellipse([22 * S, 11 * S, 40 * S, 29 * S], fill=(255, 255, 255, 255))
    d.rounded_rectangle([15 * S, 32 * S, 47 * S, 58 * S], 13 * S, fill=(255, 255, 255, 255))
    d.rectangle([12 * S, 48 * S, 50 * S, 58 * S], fill=(14, 14, 22, 255))
    capsule(d, (44 * S, 18 * S), (54 * S, 18 * S), 2.2 * S, (255, 70, 120, 255))
    capsule(d, (49 * S, 13 * S), (49 * S, 23 * S), 2.2 * S, (255, 70, 120, 255))
    save(img, 'w4/followers.png', (250, 60))

    n, m = 500 * S, 104 * S
    img = Image.new('RGBA', (n, m), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([0, 0, n - 1, m - 1], 26 * S, fill=(240, 241, 246, 255), outline=(170, 174, 190, 255), width=2 * S)
    d.rounded_rectangle([18 * S, 20 * S, 68 * S, 70 * S], 14 * S, fill=(255, 70, 120, 255))
    d.polygon([(36 * S, 32 * S), (36 * S, 58 * S), (57 * S, 45 * S)], fill=(255, 255, 255, 255))
    save(img, 'w4/notice.png', (500, 104))


def flames():
    """Ocho fotogramas de fuego de 640 x 150 que empalman por los lados y en bucle (ruido por suma de ondas)."""
    w, h, frames = 640, 150, 8
    rng = np.random.default_rng(4)
    waves = [(int(rng.integers(2, 26)), rng.uniform(.6, 6.5), int(rng.integers(1, 3)), rng.uniform(0, math.tau)) for _ in range(46)]
    xs = np.linspace(0, math.tau, w, endpoint=False)
    ys = np.arange(h)[::-1] / h  # 0 abajo, 1 arriba
    x, y = np.meshgrid(xs, ys)
    sheet = Image.new('RGBA', (w, h * frames))
    for f in range(frames):
        t = f / frames * math.tau
        n = np.zeros_like(x)
        for kx, ky, kt, ph in waves:
            n += np.sin(kx * x + ph + 0.7 * np.sin(ky * y * 3 + ph) + ky * y * 5 - kt * t) / (1 + kx * .07)
        n = n / 9
        heat = 1.02 - y * 1.45 + n * (0.18 + 0.55 * y)
        stops = [(0.0, (60, 0, 8, 0)), (0.12, (120, 6, 14, 130)), (0.3, (205, 26, 22, 220)), (0.52, (248, 96, 26, 240)), (0.78, (255, 188, 60, 248)), (1.1, (255, 246, 190, 255))]
        pos = [s[0] for s in stops]
        rgba = np.stack([np.interp(heat, pos, [s[1][c] for s in stops]) for c in range(4)], axis=-1)
        # arriba del todo, a nada (salian cortadas en plano), y vacias la primera y la ultima fila: al suavizar, el borde de un fotograma
        # cogia el del de al lado y se veia una linea fina alrededor de la pantalla (Gospel; el usuario, 27/12/2026)
        rgba[..., 3] *= np.clip((np.arange(h) - 1) / 22, 0, 1)[:, None]
        rgba[-1, :, 3] = 0
        sheet.paste(Image.fromarray(rgba.astype(np.uint8), 'RGBA'), (0, f * h))
    save(sheet, 'w4/flames.png')


def split_dance():
    n, m = 420 * S, 150 * S
    img = Image.new('RGBA', (n, m), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    def arrow(x0, x1, y, color, r):
        capsule(d, (x0 * S, y * S), (x1 * S, y * S), r * S, color)
        k = 20 if x1 > x0 else -20
        capsule(d, (x1 * S, y * S), ((x1 - k) * S, (y - 19) * S), r * S, color)
        capsule(d, (x1 * S, y * S), ((x1 - k) * S, (y + 19) * S), r * S, color)

    for r, a, b in ((11, INK, INK), (6, (120, 220, 255, 255), (255, 120, 190, 255))):
        arrow(110, 310, 40, a, r)
        arrow(310, 110, 84, b, r)
    font = ImageFont.truetype(VCR, 30 * S)
    d.text((n / 2, 128 * S), 'MIRROR!', font=font, fill=(255, 255, 255, 255), anchor='mm', stroke_width=4 * S, stroke_fill=INK)
    save(img, 'w5/mirror.png', (420, 150))


def heat():
    n, m = 64 * S, 318 * S
    img = Image.new('RGBA', (n, m), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([12 * S, 13 * S, 52 * S, 299 * S], 12 * S, fill=(30, 26, 34, 255), outline=(214, 214, 224, 255), width=4 * S)
    d.rectangle([21 * S, 22 * S, 43 * S - 1, 290 * S - 1], fill=(0, 0, 0, 0))
    for i in range(1, 10):  # rayas cada 10; la de 70, en rojo
        y = 290 - 26.8 * i
        long = i == 7
        d.rectangle([(43 - (12 if long else 6)) * S, (y - 1) * S, 43 * S, (y + 1) * S], fill=(255, 80, 60, 255) if long else (214, 214, 224, 210))
    font = ImageFont.truetype(VCR, 15 * S)
    d.text((n / 2, 6 * S), 'HEAT', font=font, fill=(255, 255, 255, 255), anchor='mm', stroke_width=3 * S, stroke_fill=INK)
    save(img, 'w5/heat.png', (64, 318))


def bone(name, pale, shade, shine):
    """Un femur como los de los esqueletos de Atrocity (skelliebros.png): cana recta, cabezas con aristas, sombra plana abajo y borde negro."""
    n, m = 190 * S, 84 * S
    shape = [(38, 33), (30, 22), (18, 16), (7, 21), (6, 33), (13, 41), (5, 50), (9, 63), (22, 68), (34, 60), (42, 52),
             (148, 50), (157, 60), (169, 67), (181, 61), (184, 49), (175, 41), (183, 31), (179, 19), (166, 16), (155, 23), (149, 33)]
    dark = [(13, 41), (5, 50), (9, 63), (22, 68), (34, 60), (42, 52), (148, 50), (157, 60), (169, 67), (181, 61), (184, 49), (175, 41),
            (166, 52), (152, 44), (40, 45), (26, 53)]
    img = Image.new('RGBA', (n, m), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    pts = [(x * S, y * S) for x, y in shape]
    d.polygon(pts, fill=(0, 0, 0, 255))
    for a, b in zip(pts, pts[1:] + pts[:1]):
        d.line([a, b], fill=(0, 0, 0, 255), width=9 * S)
        d.ellipse([a[0] - 4.5 * S, a[1] - 4.5 * S, a[0] + 4.5 * S, a[1] + 4.5 * S], fill=(0, 0, 0, 255))
    d.polygon(pts, fill=pale)
    d.polygon([(x * S, y * S) for x, y in dark], fill=shade)
    d.line([(52 * S, 38 * S), (112 * S, 37 * S)], fill=shine, width=3 * S)
    d.line([(24 * S, 26 * S), (31 * S, 34 * S)], fill=(0, 0, 0, 255), width=3 * S)
    d.line([(163 * S, 27 * S), (157 * S, 35 * S)], fill=(0, 0, 0, 255), width=3 * S)
    save(img, 'atrocity/%s.png' % name, (190, 84))


def shell():
    """Un caparazon rojo y negro, partido en franjas corridas como los koopas de Paranoia."""
    n, m = 170 * S, 140 * S
    img = Image.new('RGBA', (n, m), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    red, dark = (246, 0, 0, 255), (132, 0, 0, 255)
    d.pieslice([18 * S, 10 * S, 152 * S, 178 * S], 180, 360, fill=(0, 0, 0, 255))
    d.pieslice([27 * S, 19 * S, 143 * S, 169 * S], 180, 360, fill=dark)
    d.rounded_rectangle([10 * S, 90 * S, 160 * S, 124 * S], 15 * S, fill=(0, 0, 0, 255))
    d.rounded_rectangle([18 * S, 97 * S, 152 * S, 117 * S], 10 * S, fill=red)
    d.polygon([(85 * S, 32 * S), (108 * S, 50 * S), (102 * S, 78 * S), (68 * S, 78 * S), (62 * S, 50 * S)], fill=red, outline=(0, 0, 0, 255), width=5 * S)
    for a, b in (((62, 50), (36, 56)), ((108, 50), (134, 56)), ((68, 78), (58, 92)), ((102, 78), (112, 92)), ((85, 32), (85, 18))):
        capsule(d, (a[0] * S, a[1] * S), (b[0] * S, b[1] * S), 2.6 * S, (0, 0, 0, 255))
    img = img.resize((170, 140), Image.LANCZOS)
    rng = np.random.default_rng(9)
    out = Image.new('RGBA', (194, 140), (0, 0, 0, 0))
    y = 0
    while y < 140:
        tall = int(rng.integers(7, 20))
        out.paste(img.crop((0, y, 170, min(140, y + tall))), (12 + int(rng.integers(-11, 12)), y))
        y += tall
    save(out, 'paranoia/shell.png')


def cat():
    """Gato de 16 x 16 mirando a la izquierda, naranja, en pixeles."""
    rows = [
        '................',
        '..k...k.........',
        '.kok.kok........',
        '.kookook......kk',
        'kooooooook...kok',
        'kowkowkook..kok.',
        'kokkokkook..kok.',
        'koowpwoookkkkok.',
        '.kowwwoooooooook',
        '..kkkoodoodooook',
        '...kooodoodoook.',
        '...kowoooooooook',
        '...kowwoooowwook',
        '...kokkok.kokkok',
        '...kwk.kwkkwkkwk',
        '....k...k..k..k.',
    ]
    colors = {'k': (40, 24, 20), 'o': (246, 150, 52), 'd': (206, 106, 26), 'w': (255, 244, 226), 'p': (240, 120, 130)}
    img = Image.new('RGBA', (16, 16), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c in colors:
                img.putpixel((x, y), colors[c] + (255,))
    save(img, 'items/catnip_cat.png')


def sound(name, data, rate=44100):
    os.makedirs(os.path.join(SND, os.path.dirname(name)), exist_ok=True)
    data = np.clip(data, -1, 1)
    with tempfile.TemporaryDirectory() as tmp:
        raw = os.path.join(tmp, 'a.wav')
        with wave.open(raw, 'wb') as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(rate)
            w.writeframes((data * 32000).astype(np.int16).tobytes())
        subprocess.run([FFMPEG, '-v', 'error', '-y', '-i', raw, '-ac', '2', '-c:a', 'vorbis', '-strict', '-2', '-q:a', '5', os.path.join(SND, name)], check=True, stdin=subprocess.DEVNULL)


def sounds():
    rate = 44100
    t = np.arange(int(rate * 0.22)) / rate
    rng = np.random.default_rng(1)
    noise = rng.normal(0, 1, len(t))
    spec = np.fft.rfft(noise)
    f = np.fft.rfftfreq(len(t), 1 / rate)
    noise = np.fft.irfft(spec * np.exp(-((np.log(f + 1) - math.log(1500)) / 0.55) ** 2), len(t))
    noise /= np.abs(noise).max()
    hit = sum(np.where(t > d, np.exp(-np.maximum(0, t - d) * k), 0) * g for d, k, g in ((0, 160, .7), (.011, 160, .8), (.021, 38, 1)))
    t = np.arange(int(rate * 0.4)) / rate
    ding = sum(np.sin(math.tau * fr * np.maximum(0, t - d)) * np.where(t > d, np.exp(-np.maximum(0, t - d) * 13), 0) for fr, d in ((1174, 0), (1760, .09)))
    sound('w4/notice.ogg', ding * 0.35)


if __name__ == '__main__':
    clap()
    rot_for_clout()
    flames()
    split_dance()
    bone('bone', (142, 82, 89, 255), (80, 48, 42, 255), (176, 176, 190, 255))
    bone('bone-e', (204, 204, 204, 255), (146, 184, 204, 255), (232, 238, 244, 255))
    shell()
    cat()
    sounds()
    print('hecho')
    import apply_remaster  # los objetos redibujados por GPT, encima de los de aqui
    apply_remaster.main()
