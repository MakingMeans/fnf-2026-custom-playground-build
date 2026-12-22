"""Genera los atlas de las flechas de bloque (corrección 27, maqueta 02e aprobada el 21/12/2026).

Uso:  python -I tools/build_block_arrows.py

Salida (Sparrow, para Paths.getSparrowAtlas):
  assets/shared/images/cards/block_arrows.png/.xml        canciones normales: la flecha vanilla (noteSkins/NOTE_assets)
  assets/shared/images/cards/block_arrows_pixel.png/.xml  canciones pixel: la flecha vanilla pixel (pixelUI/noteSkins/NOTE_assets), 17x17

Fotogramas: '<color>_<dir>0000' (encendida) y 'empty_<color>_<dir>0000' (apagada), con color en Note.BLOCK_COLORS y dir en
left/down/up/right. Cada fotograma mide lo mismo que la flecha vanilla de esa dirección, para que se coloque como una nota normal.

- Encendida: la flecha con la paleta del bloque (el mismo cálculo que el shader RGB de Psych: rojo = relleno, verde = brillo blanco,
  azul = borde oscuro) y la «!» encima, centrada en el relleno de color del palo (en las pixel, la de 5x9 en la columna 8 de 17).
- Apagada: como el bloque vacío de SMW: solo el borde, fino, a trazos de 2 encendidos y 1 apagado, en el color claro del bloque
  vacío, sin relleno y sin «!». El punteado empieza en la punta, sobre el eje de la flecha, y la otra mitad es su espejo.
Los colores salen de cards/blocks.png (el bloque encendido y el vacío de cada color).
"""
import os
import re
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IMG = os.path.join(ROOT, 'assets', 'shared', 'images')
NAMES = ['yellow', 'green', 'red', 'blue', 'orange', 'purple', 'brown', 'black']
DIRS = ['left', 'down', 'up', 'right']
VANILLA = ['purple', 'blue', 'green', 'red']           # nombre del fotograma vanilla de cada dirección

sheet = Image.open(os.path.join(IMG, 'noteSkins', 'NOTE_assets.png')).convert('RGBA')
xml = open(os.path.join(IMG, 'noteSkins', 'NOTE_assets.xml'), encoding='utf-8').read()
psheet = Image.open(os.path.join(IMG, 'pixelUI', 'noteSkins', 'NOTE_assets.png')).convert('RGBA')
blocks = Image.open(os.path.join(IMG, 'cards', 'blocks.png')).convert('RGBA')


def frame(name):
    x, y, w, h = map(int, re.search(r'name="%s0000" x="(\d+)" y="(\d+)" width="(\d+)" height="(\d+)"' % re.escape(name), xml).groups())
    return sheet.crop((x, y, x + w, y + h))


def pframe(i):
    return psheet.crop(((i % 4) * 17, 17, (i % 4) * 17 + 17, 34))


def block_cols(ci):
    lit = [c for n, c in blocks.crop((ci * 32, 0, ci * 32 + 16, 16)).getcolors(64) if c[3] and c[:3] not in ((0, 0, 0), (248, 248, 248))]
    lit = sorted(lit, key=lambda c: -sum(c[:3]))
    emp = [c for n, c in blocks.crop((ci * 32 + 16, 0, ci * 32 + 32, 16)).getcolors(64) if c[3]]
    return lit[0][:3], lit[-1][:3], emp[0][:3]          # principal, sombra, color del bloque vacío


def palette(img, r, g, b):
    a = np.array(img).astype(float); f = a[:, :, :3] / 255
    rgb = f[:, :, :1] * np.array(r) + f[:, :, 1:2] * np.array(g) + f[:, :, 2:3] * np.array(b)
    out = a.copy(); out[:, :, :3] = np.minimum(rgb, 255); out[a[:, :, 3] == 0] = 0
    return Image.fromarray(out.astype(np.uint8), 'RGBA')


def dark(c, k=0.42):
    return tuple(int(v * k) for v in c)


def bang_center(img, vertical_arrow):
    """Centro de la «!»: en el relleno de color (canal rojo) del palo; en las de izquierda/derecha, a media altura del relleno."""
    a = np.array(img); A = a[:, :, 3] > 40; F = (a[:, :, 0] > 128) & A
    h, w = A.shape
    if not vertical_arrow:
        cols = [x for x in range(w) if F[:, x].any()]
        ys = [(np.nonzero(F[:, x])[0].min() + np.nonzero(F[:, x])[0].max()) / 2 for x in cols[len(cols) // 3: 2 * len(cols) // 3]]
        return w / 2, float(np.median(ys)) + 0.5
    xs = [(np.nonzero(F[y])[0].min() + np.nonzero(F[y])[0].max()) / 2 for y in range(int(h * 0.30), int(h * 0.70)) if F[y].any()]
    return float(np.median(xs)) + 0.5, h / 2


def bang_smooth(im, center):
    im = im.copy(); w, h = im.size; S = 4
    big = Image.new('RGBA', (w * S, h * S), (0, 0, 0, 0)); d = ImageDraw.Draw(big)
    bw, bh, gap, dot, o = w * 0.15 * S, h * 0.33 * S, h * 0.07 * S, w * 0.15 * S, w * 0.035 * S
    cx, cy = center[0] * S, center[1] * S; top = cy - (bh + gap + dot) / 2
    for pad_, col in ((o, (0, 0, 0, 255)), (0, (250, 250, 250, 255))):
        d.rounded_rectangle((cx - bw / 2 - pad_, top - pad_, cx + bw / 2 + pad_, top + bh + pad_), radius=bw / 2 + pad_, fill=col)
        d.ellipse((cx - dot / 2 - pad_, top + bh + gap - pad_, cx + dot / 2 + pad_, top + bh + gap + dot + pad_), fill=col)
    im.alpha_composite(big.resize((w, h), Image.LANCZOS)); return im


BANG = [".aaa.", "addda", "addda", "addda", "addda", ".aaa.", ".aaa.", "addda", ".aaa."]


def bang_pixel(im):
    im = im.copy(); px = im.load(); ox, oy = (im.width - 5) // 2, (im.height - 9) // 2
    for y, row in enumerate(BANG):
        for x, ch in enumerate(row):
            if ch != '.': px[ox + x, oy + y] = (0, 0, 0, 255) if ch == 'a' else (248, 248, 248, 255)
    return im


DIR8 = [(0, -1), (-1, -1), (-1, 0), (-1, 1), (0, 1), (1, 1), (1, 0), (1, -1)]


def moore(M):
    """Contorno exterior de una máscara, en orden (seguimiento de Moore). M debe tener margen vacío alrededor."""
    ys, xs = np.nonzero(M); i = np.lexsort((xs, ys))[0]; start = (ys[i], xs[i])
    p, b = start, (start[0], start[1] - 1); path = [start]
    for _ in range(20000):
        k0 = DIR8.index((b[0] - p[0], b[1] - p[1]))
        for k in range(1, 9):
            dy, dx = DIR8[(k0 + k) % 8]; c = (p[0] + dy, p[1] + dx)
            if M[c]:
                pdy, pdx = DIR8[(k0 + k - 1) % 8]; b = (p[0] + pdy, p[1] + pdx); p = c; break
        if p == start: break
        path.append(p)
    return path


def pad(img, n=4):
    c = Image.new('RGBA', (img.width + 2 * n, img.height + 2 * n), (0, 0, 0, 0)); c.paste(img, (n, n)); return c


def half_walk(path, d, axis):
    """Desde la punta (sobre el eje) recorre el contorno hasta volver a cruzar el eje. d: 0 izq, 1 abajo, 2 arriba, 3 der."""
    vert = d in (1, 2)
    off = lambda p: (p[1] if vert else p[0]) - axis
    near = [i for i, p in enumerate(path) if abs(off(p)) <= 0.5] or [min(range(len(path)), key=lambda i: abs(off(path[i])))]
    key = {0: lambda p: p[1], 1: lambda p: -p[0], 2: lambda p: p[0], 3: lambda p: -p[1]}[d]
    t = min(near, key=lambda i: key(path[i]))
    ring = path[t:] + path[:t]
    half = [ring[0]]
    for p in ring[1:]:
        half.append(p)
        if abs(off(p)) <= 0.5 and len(half) > 3: break
    return half, vert


def off_pixel(img, col, d):
    P = pad(img); q = np.array(P).astype(int)
    M = (q[:, :, 3] > 0) & ((q[:, :, 0] > 100) | (q[:, :, 1] > 100))
    ys, xs = np.nonzero(M); vert = d in (1, 2)
    axis = (xs.min() + xs.max()) / 2 if vert else (ys.min() + ys.max()) / 2
    half, vert = half_walk(moore(M), d, axis)
    out = np.zeros(M.shape + (4,), np.uint8)
    for i, (y, x) in enumerate(half):
        if i % 3 != 2:
            out[y, x] = col + (255,)
            my, mx = (y, int(round(2 * axis - x))) if vert else (int(round(2 * axis - y)), x)
            out[my, mx] = col + (255,)
    return Image.fromarray(out, 'RGBA').crop((4, 4, 4 + img.width, 4 + img.height))


def off_smooth(img, col, unit, d):
    P = pad(img, unit); M = P.getchannel('A').point(lambda a: 255 if a > 90 else 0)
    inner = np.array(M.filter(ImageFilter.MinFilter(2 * (unit // 2) + 1))) > 0
    ys, xs = np.nonzero(inner); vert = d in (1, 2)
    axis = round((xs.min() + xs.max()) / 2) if vert else round((ys.min() + ys.max()) / 2)
    half, vert = half_walk(moore(inner), d, axis)
    S = 4; big = Image.new('RGBA', (P.width * S, P.height * S), (0, 0, 0, 0)); dd = ImageDraw.Draw(big)
    dist, seg = 0.0, [(half[0][1] * S + S / 2, half[0][0] * S + S / 2)]

    def flush():
        if len(seg) > 1: dd.line(seg, fill=col + (255,), width=unit * S, joint='curve')
    for i in range(1, len(half)):
        (y0, x0), (y1, x1) = half[i - 1], half[i]
        dist += ((y1 - y0) ** 2 + (x1 - x0) ** 2) ** 0.5
        pt = (x1 * S + S / 2, y1 * S + S / 2)
        if ((dist + unit) % (3 * unit)) < 2 * unit: seg.append(pt)
        else: flush(); seg = []
    flush()
    c = axis * S + S / 2
    mir = big.transform(big.size, Image.AFFINE, (-1, 0, 2 * c, 0, 1, 0) if vert else (1, 0, 0, 0, -1, 2 * c), resample=Image.NEAREST)
    big.alpha_composite(mir)
    return big.resize(P.size, Image.LANCZOS).crop((unit, unit, unit + img.width, unit + img.height))


def pack(frames, out_name, gap=2):
    """Empaqueta en filas de 8 y escribe el png y el xml Sparrow."""
    cols = 8; rows = (len(frames) + cols - 1) // cols
    cw = max(f.width for n, f in frames) + gap; ch = max(f.height for n, f in frames) + gap
    atlas = Image.new('RGBA', (cols * cw, rows * ch), (0, 0, 0, 0)); lines = []
    for i, (n, f) in enumerate(frames):
        x, y = (i % cols) * cw, (i // cols) * ch
        atlas.paste(f, (x, y))
        lines.append('\t<SubTexture name="%s0000" x="%d" y="%d" width="%d" height="%d"/>' % (n, x, y, f.width, f.height))
    base = os.path.join(IMG, 'cards', out_name)
    atlas.save(base + '.png')
    with open(base + '.xml', 'w', encoding='utf-8', newline='\n') as fh:
        fh.write('<?xml version="1.0" encoding="utf-8"?>\n<TextureAtlas imagePath="%s.png">\n' % out_name)
        fh.write('\n'.join(lines) + '\n</TextureAtlas>\n')
    print(base + '.png', atlas.size, len(frames), 'fotogramas')


def main():
    cols = [(NAMES[i],) + block_cols(i) for i in range(8)]
    notes = [frame(n) for n in VANILLA]
    pnotes = [pframe(i) for i in range(4)]
    unit = round(max(notes[0].size) / 17)            # un «píxel» de la flecha pixel a la escala de la vanilla
    smooth, pixel = [], []
    for name, main_, shade, emp in cols:
        for d, dn in enumerate(DIRS):
            n = notes[d]
            smooth.append(('%s_%s' % (name, dn), bang_smooth(palette(n, main_, (255, 255, 255), dark(shade)), bang_center(n, d in (1, 2)))))
            smooth.append(('empty_%s_%s' % (name, dn), off_smooth(n, emp, unit, d)))
            pixel.append(('%s_%s' % (name, dn), bang_pixel(palette(pnotes[d], main_, (255, 255, 255), dark(shade)))))
            pixel.append(('empty_%s_%s' % (name, dn), off_pixel(pnotes[d], emp, d)))
    pack(smooth, 'block_arrows')
    pack(pixel, 'block_arrows_pixel', gap=1)


if __name__ == '__main__':
    main()
