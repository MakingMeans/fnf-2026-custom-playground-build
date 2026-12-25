"""Dibujos y sonidos propios de las mecanicas de W6 y W7 (23/12/2026). Escribe:
  assets/shared/images/w6/  petal (petalo con ojo, tres fotogramas: cerrado, a medias y abierto; Bake no Hana), cupcake (la nota quemada de
                            Beathoven, atlas con xml) y silhouette-white / silhouette-black (las flechas M1KU en silueta; Bad Apple)
  assets/shared/images/w7/  no-heal y heal (corazon tachado y entero: Rolling Girl y Silly Billy)
  assets/shared/sounds/w6/  burnt.ogg    assets/shared/sounds/w7/  thunder.ogg, powercut.ogg, noheal.ogg, heal.ogg
Uso: python -B tools/build_w6_w7_art.py   (los sonidos, con el ffmpeg de Krita)
"""
import math
import os
import re

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

from build_w4_w5_art import INK, IMG, ROOT, S, capsule, save, sound

SKIN = os.path.join(ROOT, 'assets', 'base_game', 'shared', 'images', 'vocaloid', 'NOTE_assets-M1KU')


# ---------------------------------------------------------------- petalo con ojo
def petal():
    w, h = 170, 230
    W, H = w * S, h * S
    # la forma: dos arcos que se juntan en las dos puntas, con la de abajo mas estrecha
    ys = np.linspace(0, 1, 160)
    half = np.sin(np.pi * ys ** 0.82) ** 0.72 * 0.44
    bend = 0.045 * np.sin(np.pi * ys * 1.3)
    left = [((0.5 + b - k) * W, (0.03 + 0.94 * y) * H) for y, k, b in zip(ys, half, bend)]
    right = [((0.5 + b + k) * W, (0.03 + 0.94 * y) * H) for y, k, b in zip(ys, half, bend)]
    shape = left + right[::-1]
    sheet = Image.new('RGBA', (w * 3, h), (0, 0, 0, 0))
    for frame, open_ in enumerate((0.0, 0.5, 1.0)):
        img = Image.new('RGBA', (W, H), (0, 0, 0, 0))
        mask = Image.new('L', (W, H), 0)
        ImageDraw.Draw(mask).polygon(shape, fill=255)
        yy, xx = np.mgrid[0:H, 0:W]
        t = yy / H
        top, low = np.array([246, 214, 104]), np.array([176, 104, 34])
        col = top[None, None, :] * (1 - t[..., None]) + low[None, None, :] * t[..., None]
        # nervios a lo largo
        u = (xx / W - 0.5) / np.maximum(0.05, np.interp(t, 0.03 + 0.94 * ys, half))
        vein = 0.5 + 0.5 * np.cos(u * 15)
        col = col * (0.86 + 0.14 * vein[..., None])
        fill = Image.fromarray(np.dstack([np.clip(col, 0, 255).astype(np.uint8), np.full((H, W), 255, np.uint8)]), 'RGBA')
        img.paste(fill, (0, 0), mask)
        d = ImageDraw.Draw(img)
        d.line(shape + [shape[0]], fill=INK, width=5 * S, joint='curve')
        # el ojo
        cx, cy, ex, ey = 0.5 * W + 4 * S, 0.47 * H, 48 * S, 33 * S
        lid = [(cx + math.cos(a) * ex, cy + math.sin(a) * ey * (max(open_, 0.06) if math.sin(a) < 0 else max(open_, 0.06) * 0.8 + 0.12 * (1 - open_))) for a in np.linspace(0, math.tau, 90)]
        eye = Image.new('L', (W, H), 0)
        ImageDraw.Draw(eye).polygon(lid, fill=255)
        ball = Image.new('RGBA', (W, H), (238, 240, 250, 255))
        b = ImageDraw.Draw(ball)
        for r, c in ((26, (40, 48, 120, 255)), (22, (92, 108, 214, 255)), (17, (58, 68, 168, 255)), (10, (10, 8, 24, 255))):
            b.ellipse([cx - r * S, cy - r * S, cx + r * S, cy + r * S], fill=c)
        b.ellipse([cx - 14 * S, cy - 15 * S, cx - 5 * S, cy - 6 * S], fill=(255, 255, 255, 255))
        if open_ > 0:
            img.paste(ball, (0, 0), eye)
        d = ImageDraw.Draw(img)
        d.line(lid + [lid[0]], fill=INK, width=(5 if open_ else 4) * S, joint='curve')
        for a in (-2.45, -1.95, -1.57, -1.19, -0.69):  # pestanas
            x, y = cx + math.cos(a) * ex, cy + math.sin(a) * ey * max(open_, 0.06)
            capsule(d, (x, y), (x + math.cos(a) * 12 * S, y + math.sin(a) * 12 * S), 1.7 * S, INK)
        sheet.paste(img.resize((w, h), Image.LANCZOS), (w * frame, 0))
    save(sheet, 'w6/petal.png')


# ---------------------------------------------------------------- cupcake quemado
def cupcake():
    n = 190
    N = n * S
    frames = []
    for f in range(4):
        img = Image.new('RGBA', (N, N), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        p = lambda x, y: (((x - 78) * 1.25 + 95) * S, ((y - 156) * 1.25 + 184) * S)  # pensado en 156 x 156
        # humo: tres hilos que ondulan
        smoke = Image.new('RGBA', (N, N), (0, 0, 0, 0))
        sd = ImageDraw.Draw(smoke)
        for k, x0 in enumerate((52, 80, 106)):
            pts = [p(x0 + math.sin(i / 3.2 + f * math.pi / 2 + k * 1.7) * (2 + i * 0.35), 44 - i * 2.1) for i in range(20)]
            for i, q in enumerate(pts):
                r = (3.2 + i * 0.12) * S
                sd.ellipse([q[0] - r, q[1] - r, q[0] + r, q[1] + r], fill=(120, 112, 124, max(0, 150 - i * 7)))
        # el papel del molde
        cup = [p(34, 92), p(122, 92), p(108, 150), p(48, 150)]
        d.polygon(cup, fill=(96, 34, 34, 255))
        for i in range(7):
            a, b = 34 + i * 88 / 7, 48 + i * 60 / 7
            if i % 2:
                d.polygon([p(a, 92), p(a + 88 / 7, 92), p(b + 60 / 7, 150), p(b, 150)], fill=(66, 20, 24, 255))
        d.line(cup + [cup[0]], fill=INK, width=5 * S, joint='curve')
        # la masa y el glaseado carbonizados
        blobs = [(78, 84, 52, 19), (78, 66, 41, 17), (78, 50, 28, 14), (79, 37, 14, 9)]
        for grow, dark in ((4, True), (0, False)):
            for i, (x, y, rx, ry) in enumerate(blobs):
                c = INK if dark else [(40, 32, 38), (50, 40, 46), (60, 48, 54), (72, 58, 62)][i] + (255,)
                d.ellipse([*p(x - rx - grow, y - ry - grow), *p(x + rx + grow, y + ry + grow)], fill=c)
        for x, y, r in ((44, 82, 8), (66, 62, 6), (62, 46, 5)):  # brillo sucio
            d.ellipse([*p(x - r, y - r * 0.45), *p(x + r, y + r * 0.45)], fill=(104, 90, 98, 255))
        # grietas al rojo, que laten
        hot = [(255, 120, 30, 255), (255, 160, 60, 255), (255, 90, 20, 255), (220, 60, 16, 255)][f]
        for line in ([(56, 92), (64, 82), (60, 74), (72, 66)], [(98, 94), (92, 84), (102, 76), (96, 64)], [(76, 58), (84, 50), (80, 42)], [(112, 86), (118, 80)]):
            pts = [p(*q) for q in line]
            d.line(pts, fill=(120, 20, 10, 255), width=5 * S, joint='curve')
            d.line(pts, fill=hot, width=int(2.4 * S), joint='curve')
        # calavera pequena en el papel: se ve de lejos que es mala
        d.ellipse([*p(66, 104), *p(90, 126)], fill=(246, 232, 214, 255))
        d.rectangle([*p(71, 120), *p(85, 132)], fill=(246, 232, 214, 255))
        for x in (72, 84):
            d.ellipse([*p(x - 3.8, 111), *p(x + 3.8, 119)], fill=(60, 14, 18, 255))
        for x in (75.6, 80.4):
            d.line([p(x, 126), p(x, 132)], fill=(60, 14, 18, 255), width=int(1.6 * S))
        # borde claro y resplandor al rojo: los fondos de Beathoven son oscuros y sin esto casi no se veia
        solid = img.getchannel('A')
        ring = solid.resize((n, n), Image.LANCZOS).filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(0.8)).resize((N, N), Image.BICUBIC)
        glow = ring.filter(ImageFilter.GaussianBlur(6 * S))
        full = Image.new('RGBA', (N, N), (255, 96, 24, 0))
        full.putalpha(glow.point(lambda v: int(v * 0.75)))
        full.alpha_composite(smoke.filter(ImageFilter.GaussianBlur(1.4 * S)))
        edge = Image.new('RGBA', (N, N), (255, 214, 140, 255))
        edge.putalpha(ring)
        full.alpha_composite(edge)
        full.alpha_composite(img)
        img = full
        frames.append(img.resize((n, n), Image.LANCZOS))
    sheet = Image.new('RGBA', (n * 4 + 6, n), (0, 0, 0, 0))
    xml = ['<?xml version="1.0" encoding="utf-8"?>', '<TextureAtlas imagePath="cupcake.png">']
    for i, im in enumerate(frames):
        sheet.paste(im, (i * (n + 2), 0))
    for color in ('purple', 'blue', 'green', 'red'):
        for k in range(16):  # cada dibujo, cuatro fotogramas de los 24 por segundo
            xml.append('\t<SubTexture name="%s%04d" x="%d" y="0" width="%d" height="%d"/>' % (color, k, (k // 4) * (n + 2), n, n))
    xml.append('</TextureAtlas>')
    save(sheet, 'w6/cupcake.png')
    with open(os.path.join(IMG, 'w6', 'cupcake.xml'), 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(xml) + '\n')


# ---------------------------------------------------------------- siluetas de las flechas M1KU
def silhouettes():
    src = Image.open(SKIN + '.png').convert('RGBA')
    text = open(SKIN + '.xml', encoding='utf-8').read()
    parts = []
    for m in re.finditer(r'<SubTexture name="([^"]+)" x="(\d+)" y="(\d+)" width="(\d+)" height="(\d+)"([^/]*)/>', text):
        if re.match(r'(purple|blue|green|red|pruple)', m[1]):
            parts.append((m[1], *map(int, m.groups()[1:5]), m[6].rstrip()))
    assert len(parts) == 12, [p[0] for p in parts]
    for name, body, ring in (('white', (255, 255, 255), (0, 0, 0)), ('black', (0, 0, 0), (255, 255, 255))):
        out = Image.new('RGBA', (sum(p[3] + 4 for p in parts), max(p[4] for p in parts)), (0, 0, 0, 0))
        xml = ['<?xml version="1.0" encoding="utf-8"?>', '<TextureAtlas imagePath="silhouette-%s.png">' % name]
        x = 0
        for label, sx, sy, w, h, extra in parts:
            alpha = src.crop((sx, sy, sx + w, sy + h)).split()[3]
            hold = 'hold' in label
            pad = 14
            big = Image.new('L', (w + pad * 2, h + pad * 2), 0)
            if hold and 'end' not in label:
                big = alpha.resize((w, h + pad * 2))  # los trozos siguen por arriba y por abajo: sin borde ahi
                wide = Image.new('L', (w + pad * 2, h + pad * 2), 0)
                wide.paste(big, (pad, 0))
                big = wide
            else:
                big.paste(alpha, (pad, pad))
                if hold:
                    big.paste(alpha.crop((0, 0, w, 1)).resize((w, pad)), (pad, 0))
            inner = big.filter(ImageFilter.MinFilter(9 if hold else 17)).filter(ImageFilter.GaussianBlur(0.8)).crop((pad, pad, pad + w, pad + h))
            im = Image.composite(Image.new('RGB', (w, h), body), Image.new('RGB', (w, h), ring), inner)
            im.putalpha(alpha)
            out.paste(im, (x, 0))
            xml.append('\t<SubTexture name="%s" x="%d" y="0" width="%d" height="%d"%s/>' % (label, x, w, h, extra))
            x += w + 4
        xml.append('</TextureAtlas>')
        save(out, 'w6/silhouette-%s.png' % name)
        with open(os.path.join(IMG, 'w6', 'silhouette-%s.xml' % name), 'w', encoding='utf-8', newline='\n') as f:
            f.write('\n'.join(xml) + '\n')


# ---------------------------------------------------------------- corazon tachado
def no_heal(crossed=True):
    n = 96 * S
    img = Image.new('RGBA', (n, n), (0, 0, 0, 0))
    pts = []
    for a in np.linspace(0, math.tau, 200):
        x = 16 * math.sin(a) ** 3
        y = -(13 * math.cos(a) - 5 * math.cos(2 * a) - 2 * math.cos(3 * a) - math.cos(4 * a))
        pts.append((n / 2 + x * 2.35 * S, n / 2 + y * 2.35 * S))
    d = ImageDraw.Draw(img)
    d.polygon(pts, fill=(224, 60, 84, 255))
    d.line(pts, fill=(255, 255, 255, 255), width=5 * S, joint='curve')
    d.ellipse([28 * S, 28 * S, 42 * S, 38 * S], fill=(255, 160, 176, 255))
    if crossed:
        capsule(d, (20 * S, 78 * S), (76 * S, 18 * S), 7 * S, INK)
        capsule(d, (20 * S, 78 * S), (76 * S, 18 * S), 4 * S, (255, 214, 70, 255))
    mask = img.split()[3].filter(ImageFilter.MaxFilter(4 * S + 1 if (4 * S + 1) % 2 else 4 * S + 2))
    back = Image.new('RGBA', (n, n), INK)
    back.putalpha(mask)
    back.alpha_composite(img)
    save(back, 'w7/no-heal.png' if crossed else 'w7/heal.png', (96, 96))


# ---------------------------------------------------------------- sonidos
def sounds():
    rate = 44100
    rng = np.random.default_rng(67)

    def band(n, mid, width):
        spec = np.fft.rfft(rng.normal(0, 1, n))
        f = np.fft.rfftfreq(n, 1 / rate)
        x = np.fft.irfft(spec * np.exp(-((np.log(f + 1) - math.log(mid)) / width) ** 2), n)
        return x / np.abs(x).max()

    # trueno: el chasquido y un retumbo que rueda
    t = np.arange(int(rate * 2.2)) / rate
    crack = band(len(t), 2600, 0.8) * np.exp(-t * 16) * 0.8
    roll = band(len(t), 95, 0.7) * (np.exp(-t * 1.9) * (0.75 + 0.25 * np.sin(math.tau * 5.3 * t) * np.sin(math.tau * 1.7 * t + 1)))
    x = (crack + roll) * np.minimum(1, t / 0.004) * np.minimum(1, (t[-1] - t) / 0.4)
    sound('w7/thunder.ogg', x / np.abs(x).max() * 0.85)
    # se va la luz: chasquido y zumbido que cae
    t = np.arange(int(rate * 0.55)) / rate
    fall = np.sin(math.tau * np.cumsum(60 + 340 * np.exp(-t * 9)) / rate)
    x = band(len(t), 1800, 0.5) * np.exp(-t * 70) + np.sign(fall) * 0.28 * np.exp(-t * 6)
    sound('w7/powercut.ogg', x / np.abs(x).max() * 0.5)
    # sin cura (dos notas que bajan) y vuelve la cura (dos que suben)
    t = np.arange(int(rate * 0.55)) / rate
    bell = lambda fr, at: np.sin(math.tau * fr * np.maximum(0, t - at)) * np.where(t > at, np.exp(-np.maximum(0, t - at) * 9), 0)
    sound('w7/noheal.ogg', (bell(587, 0) + bell(415, 0.13) + 0.4 * bell(207, 0.13)) * 0.33)
    sound('w7/heal.ogg', (bell(659, 0) + bell(988, 0.11)) * 0.33)
    # quemarse: siseo con un crujido
    t = np.arange(int(rate * 0.45)) / rate
    x = band(len(t), 5200, 0.5) * np.exp(-t * 9) * np.minimum(1, t / 0.01) + band(len(t), 300, 0.6) * np.exp(-t * 28)
    sound('w6/burnt.ogg', x / np.abs(x).max() * 0.6)


if __name__ == '__main__':
    petal()
    cupcake()
    silhouettes()
    no_heal()
    no_heal(False)
    sounds()
    print('hecho')
    import apply_remaster  # los objetos redibujados por GPT, encima de los de aqui
    apply_remaster.main()
