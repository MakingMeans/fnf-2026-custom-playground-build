"""Dibujos y sonidos de las mecanicas propias de Yourself y Happy Ending (Star Road, 28/12/2026).

    python -I tools/build_star_road_songs.py [cracks|sounds|half_heart]

- yourself/stage/cracks.png + .xml: las siete grietas del espejo. Son los trozos de cristal del dibujo roto del propio mod (broken/2-sharpBroken.png),
  del mas pequeno al mas grande y aclarados (lit); cada fotograma ocupa el dibujo entero, asi que van todos en el sitio de `broken2`.
- sounds/yourself/crack.ogg y shatter.ogg: del espejo que se rompe en Silly Billy (hit-single/billy/mirror_break.ogg): el primer chasquido y el sonido entero.
- w7/half-heal.png: el corazon de «ya se cura», con media parte apagada (curar la mitad).
"""
import os
import subprocess
import sys
from collections import deque

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STAGE = os.path.join(ROOT, 'assets', 'base_game', 'shared', 'images', 'yourself', 'stage')
FFMPEG = 'C:/Program Files/Krita (x64)/bin/ffmpeg.exe'
HEARTS = os.path.join(ROOT, 'assets', 'shared', 'images', 'w7')


def shards(im):
    """Los trozos sueltos del dibujo, de menos a mas grandes: [mascara]."""
    solid = np.array(im)[:, :, 3] > 40
    seen, out = np.zeros(solid.shape, bool), []
    for y0, x0 in zip(*np.where(solid)):
        if seen[y0, x0]: continue
        queue, mask = deque([(y0, x0)]), np.zeros(solid.shape, bool)
        seen[y0, x0] = True
        while queue:
            y, x = queue.popleft(); mask[y, x] = True
            for yy, xx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
                if 0 <= yy < solid.shape[0] and 0 <= xx < solid.shape[1] and solid[yy, xx] and not seen[yy, xx]:
                    seen[yy, xx] = True; queue.append((yy, xx))
        if mask.sum() > 300: out.append(mask)
    return sorted(out, key=lambda m: m.sum())


def grow(mask):
    """El borde suave del trozo, que se queda fuera de la mascara."""
    out = mask.copy()
    for dy in (-2, -1, 0, 1, 2):
        for dx in (-2, -1, 0, 1, 2): out |= np.roll(np.roll(mask, dy, 0), dx, 1)
    return out


def lit(im):
    """Los mismos trazos, a la luz: el azul oscuro del mod no se veia sobre el cristal. El trazo negro pasa al palido de los brillos del espejo y lo de dentro, a un velo."""
    a = np.array(im).astype(float)
    line = np.clip(1 - a[..., 2] / 60, 0, 1)  # 1 en el trazo, 0 en el azul de dentro
    a[..., :3] = np.array([206, 218, 246])
    a[..., 3] *= 0.16 + 0.76 * line
    return Image.fromarray(a.round().astype(np.uint8))


def cracks():
    im = Image.open(os.path.join(STAGE, 'broken', '2-sharpBroken.png')).convert('RGBA')
    pieces = shards(im)
    assert len(pieces) == 8, len(pieces)
    im = lit(im)
    groups = [[pieces[1]], [pieces[0], pieces[2]], [pieces[3]], [pieces[4]], [pieces[5]], [pieces[6]], [pieces[7]]]
    frames, x, h = [], 0, 0
    for group in groups:
        a = np.array(im); a[~np.any([grow(m) for m in group], axis=0)] = 0
        cut = Image.fromarray(a); box = cut.getbbox(); cut = cut.crop(box)
        frames.append((cut, box, x)); x += cut.width + 2; h = max(h, cut.height)
    sheet = Image.new('RGBA', (x, h))
    xml = ['<?xml version="1.0" encoding="utf-8"?>', '<TextureAtlas imagePath="cracks.png">']
    for i, (cut, box, at) in enumerate(frames):
        sheet.paste(cut, (at, 0))
        xml.append('\t<SubTexture name="crack%d0000" x="%d" y="0" width="%d" height="%d" frameX="%d" frameY="%d" frameWidth="%d" frameHeight="%d"/>'
                   % (i + 1, at, cut.width, cut.height, -box[0], -box[1], im.width, im.height))
    xml.append('</TextureAtlas>')
    sheet.save(os.path.join(STAGE, 'cracks.png'), optimize=True)
    with open(os.path.join(STAGE, 'cracks.xml'), 'w', encoding='utf-8', newline='\n') as f: f.write('\n'.join(xml) + '\n')
    print('cracks', sheet.size)


def sounds():
    folder = os.path.join(ROOT, 'assets', 'base_game', 'shared', 'sounds')
    source = os.path.join(folder, 'hit-single', 'billy', 'mirror_break.ogg')
    for name, start, length, speed, gain in (('crack', 0.08, 0.42, 1.3, 2.2), ('shatter', 0, 2.4, 1, 2.3)):
        chain = 'atrim=%s:%s,asetpts=PTS-STARTPTS,asetrate=%d,aresample=44100,afade=t=out:st=%.2f:d=%.2f,volume=%s,alimiter=limit=0.95' % (
            start, start + length, 44100 * speed, length / speed * 0.45, length / speed * 0.55, gain)
        subprocess.run([FFMPEG, '-v', 'error', '-y', '-i', source, '-af', chain, '-ac', '2', '-c:a', 'vorbis', '-strict', '-2', '-q:a', '5',
                        os.path.join(folder, 'yourself', name + '.ogg')], check=True)


def half_heart():
    a = np.array(Image.open(os.path.join(HEARTS, 'heal.png')).convert('RGBA')).astype(float)
    half = a[:, a.shape[1] // 2:]
    grey = half[..., :3] @ np.array([.3, .59, .11])
    half[..., :3] = grey[..., None] * 0.45
    Image.fromarray(a.astype(np.uint8)).save(os.path.join(HEARTS, 'half-heal.png'), optimize=True)


if __name__ == '__main__':
    for step in sys.argv[1:] or ['cracks', 'sounds', 'half_heart']: globals()[step]()
