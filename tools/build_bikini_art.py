"""Dibujos nuestros para Bikini Horrors (30/12/2026, el superplan). Escribe en assets/shared/images/w8/:
  eye-tentacle   los ojos de Monitoring (w12/eye), del color de los tentaculos de la biblioteca de Barnacles
  drain          el corazon que se vacia: el aviso de «Health drain» de Powerscaling (la pareja de w7/no-heal)
Uso: python -B tools/build_bikini_art.py
"""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IMG = os.path.join(ROOT, 'assets', 'shared', 'images')
S = 4
LID, IRIS_DARK, IRIS_LIGHT, GLOW = (122, 62, 98), (104, 30, 74), (206, 118, 164), (226, 186, 208)


def eye():
    """Los fotogramas 0 a 4: cada color del original pasa al suyo guardando su parte de tinta. El 5, el rojo de «te ha visto», se queda."""
    sheet = Image.open(os.path.join(IMG, 'w12', 'eye.png')).convert('RGBA')
    px = np.asarray(sheet).astype(float)
    part = px[:, :sheet.width * 5 // 6]
    rgb = part[..., :3]
    old = np.array([(64, 40, 108), (40, 58, 190), (92, 150, 255), (255, 70, 190), (16, 10, 26), (246, 240, 255), (255, 255, 255)], float)
    new = np.array([LID, IRIS_DARK, IRIS_LIGHT, GLOW, (16, 10, 26), (246, 232, 240), (255, 255, 255)], float)
    near = np.exp(-((rgb[..., None, :] - old) ** 2).sum(-1) / (2 * 40.0 ** 2)) + 1e-9
    near /= near.sum(-1, keepdims=True)
    part[..., :3] = np.clip(rgb + (near[..., None] * (new - old)).sum(-2), 0, 255)
    out = Image.fromarray(px.astype(np.uint8), 'RGBA')
    out.save(os.path.join(IMG, 'w8', 'eye-tentacle.png'))


def drain():
    """El corazon de w7/heal medio vacio y, en vez de la cruz, una flecha hacia abajo del color de su borde."""
    img = Image.open(os.path.join(IMG, 'w7', 'heal.png')).convert('RGBA')
    px = np.asarray(img).astype(float)
    light = np.median(px[(px[..., 3] > 250) & (px[..., 1] > 120)][:, :3], axis=0)
    line = np.median(px[(px[..., 3] > 250) & (px[..., 1] < 60)][:, :3], axis=0)
    h, w = px.shape[:2]
    # el interior entero (con la cruz dentro): lo que no toca el borde de fuera
    solid = Image.fromarray(((px[..., 3] > 128) * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(9)).filter(ImageFilter.MinFilter(9))
    inside = np.asarray(solid.filter(ImageFilter.GaussianBlur(.8))).astype(float)[..., None] / 255
    ys = np.arange(h)[:, None, None]
    level = np.clip(ys - h * .52 - 2.5 * np.sin(np.arange(w)[None, :, None] / 6), 0, 1)
    fill = light * level + light * .38 * (1 - level)
    px[..., :3] = px[..., :3] * (1 - inside) + fill * inside
    img = Image.fromarray(px.astype(np.uint8), 'RGBA').resize((w * S, h * S), Image.LANCZOS)
    d = ImageDraw.Draw(img)
    cx, top, tip = w * .49 * S, h * .24 * S, h * .74 * S
    for width, col in ((15, (255, 255, 255, 255)), (8, tuple(int(v) for v in line) + (255,))):
        r = width * S / 2
        for x0, y0, x1, y1 in ((cx, top, cx, tip), (cx - 14 * S, tip - 15 * S, cx, tip), (cx + 14 * S, tip - 15 * S, cx, tip)):
            d.line([x0, y0, x1, y1], fill=col, width=int(2 * r))
            for x, y in ((x0, y0), (x1, y1)):
                d.ellipse([x - r, y - r, x + r, y + r], fill=col)
    img.resize((w, h), Image.LANCZOS).save(os.path.join(IMG, 'w8', 'drain.png'))


if __name__ == '__main__':
    eye()
    drain()
    print('hecho')
