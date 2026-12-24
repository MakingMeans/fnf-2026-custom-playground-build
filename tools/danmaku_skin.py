"""El tono de piel de los cuatro personajes que vienen de Touhou 13.5 (Reimu, Marisa, Koishi y Nitori), a medio camino del de los de Touhou 12.3: los suyos son
mas amarillos y se notaban al lado de los demas (el usuario, 23/12/2026: «a medias me parece bien»). Lo usa tools/danmaku_portraits.py; solo toca la piel.

La piel se busca por color y solo dentro de unas cajas por postura (en pixeles del retrato ya recortado): la tela blanca en sombra, el pelo de Marisa y la escoba
tienen tonos casi iguales.
"""
import numpy as np
from PIL import Image
from scipy import ndimage

AMOUNT = 0.5
LIGHT, SHADE = np.array([255, 240, 222.]), np.array([243, 184, 166.])  # media de la luz y de la sombra en los de 12.3
MARGIN = 12  # las cajas valen para todas las caras de su postura, que se mueven unos pixeles
# luz y sombra de su piel, y por postura: que caras son y las cajas (x0, y0, x1, y1)
SKINS = {
    'reimu': ((255, 219, 173), (244, 148, 108), [
        ('neutral happy surprised confused defeated', [(372, 165, 490, 292), (395, 275, 470, 305), (525, 160, 580, 335), (462, 330, 525, 410), (355, 300, 418, 372), (350, 680, 435, 720)]),
        ('confident angry worried', [(605, 190, 715, 300), (645, 295, 715, 318), (587, 297, 622, 350), (585, 425, 650, 490), (730, 675, 785, 720)]),
        ('determined', [(750, 215, 845, 320), (828, 350, 900, 398), (705, 335, 760, 372)])]),
    'marisa': ((255, 232, 183), (220, 140, 100), [
        ('neutral surprised worried confused', [(540, 240, 655, 332), (590, 315, 650, 345), (450, 385, 575, 500), (650, 405, 803, 545), (778, 490, 818, 552)]),
        ('happy confident angry defeated', [(465, 230, 585, 330), (440, 415, 495, 560), (418, 572, 445, 600)]),
        ('determined', [(475, 330, 565, 420), (225, 225, 400, 372), (492, 505, 530, 545)])]),
    'koishi': ((255, 231, 198), (236, 140, 112), [
        ('neutral confident worried confused', [(362, 150, 462, 238), (148, 308, 194, 362), (372, 560, 492, 620)]),
        ('happy angry surprised', [(310, 285, 440, 378), (305, 350, 415, 418), (250, 685, 445, 720)]),
        ('determined', [(505, 160, 622, 268), (270, 535, 352, 612)]),
        ('defeated', [(303, 282, 425, 378), (300, 350, 402, 418), (245, 685, 425, 720)])]),
    'nitori': ((249, 225, 198), (244, 140, 140), [
        ('neutral happy angry surprised', [(425, 178, 530, 278), (388, 192, 406, 236), (205, 215, 352, 292), (560, 262, 642, 382), (468, 565, 562, 667), (612, 470, 692, 572)]),
        ('confident worried confused', [(422, 140, 535, 262), (540, 230, 580, 362), (555, 150, 595, 235), (418, 535, 487, 650), (565, 580, 622, 622)]),
        ('determined', [(428, 95, 545, 212), (328, 155, 452, 293), (555, 250, 607, 330), (520, 400, 715, 590)]),
        ('defeated', [(392, 160, 512, 275), (495, 250, 548, 380), (520, 165, 565, 250), (388, 565, 465, 680), (555, 612, 605, 650)])]),
}

# el arte de carta, sin recortar a su tamano final
SPELLS = {
    'reimu': [(755, 215, 860, 325), (830, 350, 905, 405), (705, 335, 760, 372), (790, 705, 900, 905)],
    'marisa': [(462, 310, 565, 395), (215, 220, 410, 365), (495, 505, 530, 550)],
    'koishi': [(525, 160, 655, 290), (290, 585, 370, 650)],
    'nitori': [(410, 110, 530, 250), (310, 175, 440, 325), (550, 280, 605, 375), (515, 460, 715, 680)],
}


def hsv(a):
    r, g, b = [a[..., i] / 255 for i in range(3)]
    mx, mn = np.maximum(np.maximum(r, g), b), np.minimum(np.minimum(r, g), b)
    d = mx - mn + 1e-9
    return np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) * 60, d / (mx + 1e-9), mx


def mask(who, a, boxes):
    h, s, v = hsv(a)
    h = np.where(h > 330, h - 360, h)
    m = (v > .42) & (a[..., 3] > 60) & (((h > 26) & (h < 48) & (s > .07) & (s < .43)) | ((h >= -8) & (h <= 26) & (s > .07) & (s < .74)))
    if who in ('reimu', 'marisa'):
        m &= ~((h < 10) & (s < .36) & (v > .85))  # la tela blanca en sombra es rosa
    if who == 'marisa':
        m &= ~((h > 23) & (s > .44))  # el pelo
    inside = np.zeros_like(m)
    for x0, y0, x1, y1 in boxes:
        inside[max(0, y0 - MARGIN):y1 + MARGIN, max(0, x0 - MARGIN):x1 + MARGIN] = True
    labels, n = ndimage.label(m & inside)
    sizes = ndimage.sum(m & inside, labels, range(1, n + 1))
    return np.isin(labels, [i + 1 for i in range(n) if sizes[i] >= 25])


def tone(who, img, face=None, boxes=None, amount=AMOUNT):
    """El retrato con la piel en su tono; los demas personajes salen igual."""
    if who not in SKINS:
        return img
    light, shade, poses = SKINS[who]
    light, shade = np.array(light, float), np.array(shade, float)
    if boxes is None:
        boxes = next(b for faces, b in poses if face in faces.split())
    a = np.asarray(img.convert('RGBA')).astype(float).copy()
    m = mask(who, a, boxes)
    luma = lambda c: c[..., 0] * .299 + c[..., 1] * .587 + c[..., 2] * .114
    y, y0, y1 = luma(a), luma(shade), luma(light)
    t = np.clip((y - y0) / (y1 - y0), 0, 1.1)[..., None]
    low = (y < y0)[..., None]
    dark = (y / y0)[..., None]
    src = np.where(low, shade * dark, shade + (light - shade) * t)
    dst = np.where(low, SHADE * dark, SHADE + (LIGHT - SHADE) * t)
    out = np.clip(dst + (a[..., :3] - src) * .55, 0, 255)
    w = ndimage.gaussian_filter(m.astype(float), .5)
    w = (np.where(m, np.maximum(w, .85), 0) * amount)[..., None]
    a[..., :3] = a[..., :3] * (1 - w) + out * w
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), 'RGBA')
