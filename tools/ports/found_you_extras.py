"""Lo que falta de found-you despues de sonic_exe.py --only=found-you (que vuelve a traer el atlas de la tele sin recortar).

Uso:  python tools/ports/found_you_extras.py

1. Las calificaciones y los numeros del combo de Vs Sonic.exe (assets/shared/images del mod, y los de pixelUI), a
   images/sonic_exe/ratings y a su carpeta pixel (objects/SonicRatings.hx): los usan todas las canciones del mod.
2. La tele del escenario (images/found-you/stage/tv), recortada con su mascara. El atlas lleva las letras verdes de la pantalla
   ("static_big_screen") recortadas por una capa de mascara, y nuestro flxanimate no la aplica: las letras se salian de la tele y
   tapaban la pared, detras del robot (visto el 28/12/2026 contra un video del mod). Aqui se deja hecho en la imagen: a cada uno de
   los cinco dibujos se le quita lo que cae fuera de la mascara, y la mascara se va del JSON.
Es idempotente: sin capa de mascara, la tele se queda como esta.
"""
import json
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/, para mods_root
from mods_root import mod_dir  # noqa: E402  (carpeta de los mods de origen, solo lectura)

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
IMAGES = os.path.join(ROOT, 'assets', 'base_game', 'shared', 'images')
TV = os.path.join(IMAGES, 'found-you', 'stage', 'tv')
RATINGS = os.path.join(IMAGES, 'sonic_exe', 'ratings')


def ratings():
    source = os.path.join(mod_dir('sanic'), 'assets', 'shared', 'images')
    pixel = os.path.join(RATINGS, 'pixel')
    os.makedirs(pixel, exist_ok=True)
    for name in ['sick', 'good', 'bad', 'shit'] + ['num%d' % i for i in range(10)]:
        Image.open(os.path.join(source, name + '.webp')).convert('RGBA').save(os.path.join(RATINGS, name + '.png'), optimize=True)
        Image.open(os.path.join(source, 'pixelUI', name + '-pixel.webp')).convert('RGBA').save(os.path.join(pixel, name + '.png'), optimize=True)
    print('calificaciones y numeros:', RATINGS)


def matrix(element):
    m = element['M3D']
    return m[0], m[1], m[4], m[5], m[12], m[13]


def clip_tv():
    path = os.path.join(TV, 'Animation.json')
    with open(path, encoding='utf-8-sig') as f:
        anim = json.load(f)
    symbols = {s['SN']: s['TL']['L'] for s in anim['SD']['S']}
    layers = next((ls for ls in symbols.values() if any(l.get('LT') == 'Clp' for l in ls)), None)
    if layers is None:
        print('la tele ya estaba recortada')
        return
    with open(os.path.join(TV, 'spritemap1.json'), encoding='utf-8-sig') as f:
        rects = {s['SPRITE']['name']: s['SPRITE'] for s in json.load(f)['ATLAS']['SPRITES']}
    sheet_path = os.path.join(TV, 'spritemap1.png')
    sheet = np.array(Image.open(sheet_path).convert('RGBA'))

    def box(name):
        r = rects[name]
        return slice(r['y'], r['y'] + r['h']), slice(r['x'], r['x'] + r['w'])

    # la mascara: un simbolo con una sola imagen
    clipper = next(l for l in layers if l.get('LT') == 'Clp')
    holder = clipper['FR'][0]['E'][0]['SI']
    inner = symbols[holder['SN']][0]['FR'][0]['E'][0]['ASI']
    mask = sheet[box(inner['N'])][..., 3].astype(np.float32) / 255
    mx, my = holder['M3D'][12] + inner['M3D'][12], holder['M3D'][13] + inner['M3D'][13]
    mask = np.pad(mask, 1)  # un pixel vacio alrededor, para el borde

    clipped = next(l for l in layers if l.get('Clpb') == clipper['LN'])
    done = set()
    for frame in clipped['FR']:
        for element in frame['E']:
            name = element['ASI']['N']
            if name in done:
                continue
            done.add(name)
            a, b, c, d, tx, ty = matrix(element['ASI'])
            pixels = sheet[box(name)]
            y, x = np.mgrid[0:pixels.shape[0], 0:pixels.shape[1]] + 0.5
            u = np.clip(a * x + c * y + tx - mx + 0.5, 0, mask.shape[1] - 1.001)
            v = np.clip(b * x + d * y + ty - my + 0.5, 0, mask.shape[0] - 1.001)
            iu, iv = u.astype(int), v.astype(int)
            fu, fv = u - iu, v - iv
            alpha = (mask[iv, iu] * (1 - fu) * (1 - fv) + mask[iv, iu + 1] * fu * (1 - fv)
                     + mask[iv + 1, iu] * (1 - fu) * fv + mask[iv + 1, iu + 1] * fu * fv)
            pixels[..., 3] = np.round(pixels[..., 3] * alpha).astype(np.uint8)
            pixels[pixels[..., 3] == 0] = 0
    layers.remove(clipper)
    del clipped['Clpb']
    Image.fromarray(sheet).save(sheet_path, optimize=True)
    with open(path, 'w', encoding='utf-8') as f:
        json.dump(anim, f, ensure_ascii=False, separators=(',', ':'))
    print('recortadas:', ', '.join(sorted(done)))


if __name__ == '__main__':
    ratings()
    clip_tv()
