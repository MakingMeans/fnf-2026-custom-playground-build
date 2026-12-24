"""Los dos danmakus secretos de Raymond (24/12/2026, docs/specs/danmaku.md, «Las dos batallas de Raymond»): sus patrones, sus balas, su sprite
de combate, sus retratos, fondos, marcos y el ambiente del primero.

Uso:  python -B tools/danmaku_raymond.py
Hace images/danmaku/{portraits/raymond, cutins/raymond.png, fields, spells, frames}/raymond*, data/danmaku/bullets_raymond.json y
music/danmaku/raymond_ambient.ogg, y copia la hoja de combate a art/touhou_combate/th08/ desde el paquete del usuario (solo lectura).
Las balas y el sprite entran en el atlas con `python -B tools/danmaku_touhou.py` (que llama a `frames()`); los patrones (`PATTERNS`),
en patterns.json con `build_patterns()` de tools/build_danmaku.py (los recoge danmaku_custom_patterns).

Ella es la Reimu negra: la Reimu rival de Touhou 8 (stg4aenm_reimu) recoloreada, con balas de Reimu en negro, morado y rojo oscuro.
Los ataques son nuestros: ninguno calca una carta de ZUN.
"""
import json
import math
import os
import shutil
import struct
import subprocess
import sys
import tempfile

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHARED = os.path.join(ROOT, 'assets', 'shared')
OUT = os.path.join(SHARED, 'images', 'danmaku')
DATA = os.path.join(SHARED, 'data', 'danmaku')
SHEET = os.path.join(ROOT, 'art', 'touhou_combate', 'th08', 'stg4aenm_reimu.png')
PACK = os.path.expanduser('~/Downloads/sprites-batalla-th06-th11/TH08-Imperishable-Night/hojas/stg4aenm_reimu.png')
FFMPEG = 'C:/Program Files/Krita (x64)/bin/ffmpeg.exe'
FACES = ('neutral', 'happy', 'confident', 'determined', 'angry', 'confused', 'worried', 'surprised', 'defeated')
TAU = math.pi * 2
PI = math.pi

# ------------------------------------------------------------------------------------------------------------------ balas
TONES = {'rojo': ((150, 8, 38), (255, 82, 108)), 'morado': ((78, 14, 130), (204, 122, 255)), 'negro': ((14, 10, 24), (226, 222, 255))}


def _down(im, k=4):
    return im.resize((im.width // k, im.height // k), Image.LANCZOS)


def _ofuda(tone):
    body, rim = TONES[tone]
    k = 4
    im = Image.new('RGBA', (20 * k, 30 * k))
    d = ImageDraw.Draw(im)
    d.rectangle((1 * k, 1 * k, 19 * k, 29 * k), fill=rim + (255,))
    d.rectangle((3 * k, 3 * k, 17 * k, 27 * k), fill=body + (255,))
    mark = (255, 255, 255, 235)
    d.line((10 * k, 6 * k, 10 * k, 24 * k), fill=mark, width=2 * k)
    for y in (9, 15, 21):
        d.line((6 * k, y * k, 14 * k, (y - 1) * k), fill=mark, width=int(1.5 * k))
    return _down(im)


def _needle(tone):
    body, rim = TONES[tone]
    k = 4
    im = Image.new('RGBA', (12 * k, 40 * k))
    d = ImageDraw.Draw(im)
    d.polygon([(6 * k, 0), (11 * k, 12 * k), (6 * k, 40 * k), (1 * k, 12 * k)], fill=rim + (255,))
    d.polygon([(6 * k, 5 * k), (9 * k, 13 * k), (6 * k, 31 * k), (3 * k, 13 * k)], fill=body + (255,))
    d.line((6 * k, 9 * k, 6 * k, 24 * k), fill=(255, 255, 255, 235), width=int(1.2 * k))
    return _down(im)


def _yinyang(tone, turn):
    body, rim = TONES[tone]
    k = 4
    s = 40 * k
    im = Image.new('RGBA', (s, s))
    d = ImageDraw.Draw(im)
    d.ellipse((0, 0, s - 1, s - 1), fill=rim + (255,))
    a, b = 3 * k, s - 3 * k
    c, r = s / 2, (b - a) / 2
    dark, light = (8, 4, 14, 255), (body if tone != 'negro' else (112, 100, 146)) + (255,)
    d.ellipse((a, a, b, b), fill=light)
    d.pieslice((a, a, b, b), 90, 270, fill=dark)
    d.ellipse((c - r / 2, a, c + r / 2, c), fill=dark)
    d.ellipse((c - r / 2, c, c + r / 2, b), fill=light)
    for y, fill in ((a + r / 2, light), (c + r / 2, dark)):
        d.ellipse((c - r / 6, y - r / 6, c + r / 6, y + r / 6), fill=fill)
    return _down(im.rotate(turn, Image.BICUBIC))


def _orb(tone):
    body, rim = TONES[tone]
    k = 4
    s = 24 * k
    im = Image.new('RGBA', (s, s))
    d = ImageDraw.Draw(im)
    d.ellipse((0, 0, s - 1, s - 1), fill=rim + (90,))
    d.ellipse((2 * k, 2 * k, s - 2 * k, s - 2 * k), fill=rim + (255,))
    d.ellipse((5 * k, 5 * k, s - 5 * k, s - 5 * k), fill=body + (255,))
    d.ellipse((8 * k, 7 * k, 13 * k, 11 * k), fill=(255, 255, 255, 210))
    return _down(im)


def bullet_art():
    """Nombre del dibujo -> (fotogramas, ritmo, hacia donde apunta, tamano para el circulo de choque)."""
    table = {}
    for tone in TONES:
        table['raymond_ofuda_' + tone] = ([_ofuda(tone)], 0.2, 1, 12)
        table['raymond_aguja_' + tone] = ([_needle(tone)], 0.2, 1, 8)
        table['raymond_yin_' + tone] = ([_yinyang(tone, -i * 90) for i in range(4)], 0.09, 0, 20)
        table['raymond_orbe_' + tone] = ([_orb(tone)], 0.2, 0, 12)
    return table


def bullet_table():
    out = {}
    for name, (frames_, rate, face, size) in bullet_art().items():
        out[name] = {'anim': ['%s_%d' % (name, i) for i in range(len(frames_))], 'rate': rate, 'face': face, 'size': size}
    return out


# ------------------------------------------------------------------------------------------------------------------ ella
def _black(cell):
    """La Reimu de Touhou 8, negra: el rojo del vestido y los lazos a casi negro, el pelo castano a gris muy oscuro; volantes, piel y panuelo, igual."""
    a = np.asarray(cell.convert('RGBA')).astype(float)
    r, g, b = a[..., 0] / 255, a[..., 1] / 255, a[..., 2] / 255
    mx = np.maximum(np.maximum(r, g), b)
    mn = np.minimum(np.minimum(r, g), b)
    d = mx - mn + 1e-9
    hue = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) * 60
    sat = (mx - mn) / (mx + 1e-9)
    red = ((hue < 24) | (hue > 325)) & (sat > .5) & (a[..., 3] > 0)
    hair = (mx < .5) & ~red & (a[..., 3] > 0) & (hue < 45) & (sat > .2)
    out = a.copy()
    v = (mx * 255)
    for mask, k, tint in ((red, .21, (1.0, .92, 1.14)), (hair, .46, (1.0, .97, 1.08))):
        for i in range(3):
            out[..., i][mask] = np.clip(v[mask] * k * tint[i] + 8, 0, 255)
    return Image.fromarray(out.astype(np.uint8), 'RGBA')


def _rim(im, color=(196, 70, 150), alpha=.75):
    """Un halo morado alrededor: en negro sobre el fondo oscuro no se veria."""
    pad = Image.new('RGBA', (im.width + 8, im.height + 8))
    pad.paste(im, (4, 4))
    mask = pad.getchannel('A').filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(1.4))
    glow = Image.new('RGBA', pad.size, color + (0,))
    glow.putalpha(mask.point(lambda v: int(v * alpha)))
    glow.alpha_composite(pad)
    return glow


def boss_frames():
    """boss_raymond_0..3 (quieta) y bossmove_raymond_0..3, al doble del campo como el resto de la hoja."""
    sheet = Image.open(SHEET).convert('RGBA')
    k = 2 * 320 / 384
    out = {}
    for name, y, xs in (('boss_raymond', 0, (0, 1, 2, 3)), ('bossmove_raymond', 80, (2, 3, 3, 2))):
        for i, x in enumerate(xs):
            cell = _black(sheet.crop((x * 64, y, x * 64 + 64, y + 80)))
            out['%s_%d' % (name, i)] = _rim(cell.resize((round(64 * k), round(80 * k)), Image.BICUBIC))
    return out


def frames():
    """Todo lo suyo del atlas (lo llaman tools/danmaku_touhou.py, para los dos juegos de dibujos)."""
    out = boss_frames()
    for name, (cells, *_rest) in bullet_art().items():
        for i, im in enumerate(cells):
            out['%s_%d' % (name, i)] = im
    return out


# ------------------------------------------------------------------------------------------------------------------ patrones
PATTERNS = {}


def add(name, kind, bullet, skin, **k):
    p = {'type': kind, 'bullet': bullet, 'color': 'purple'}
    p.update({key: (round(v, 4) if isinstance(v, float) else v) for key, v in k.items()})
    if skin:
        p['skin'] = 'raymond_' + skin
    PATTERNS['DM_RAYMOND_' + name] = p


def morph(kind, bullet, skin, **k):
    p = {'type': kind, 'bullet': bullet, 'color': 'red'}
    p.update({key: (round(v, 4) if isinstance(v, float) else v) for key, v in k.items()})
    p['skin'] = 'raymond_' + skin
    return p


# --- batalla 1, «Survive Raymond»: solo balas que van rectas (se esquivan sin disparar)
# carta 1, la key card: dos anillos de amuletos que giran al reves y tres que van a por ella
add('KEY_RING_A', 'circle', 'jellybean', 'ofuda_rojo', count=14, speed=56, startAngle=0, rotStep=0.21, cooldown=1.06, delay=0.6)
add('KEY_RING_B', 'circle', 'jellybean', 'ofuda_morado', count=14, speed=56, startAngle=0.22, rotStep=-0.21, cooldown=1.06, delay=1.22)
add('KEY_AIM', 'spread', 'jellybean', 'ofuda_negro', count=3, spread=0.55, speed=98, cooldown=1.61, delay=1.8)
# carta 2, la RAM: agujas que caen en filas y orbes lentos
add('RAM_ROWS_A', 'rain', 'rice', 'aguja_morado', count=5, speed=74, rainAngle=1.43, rainEven=True, rainXMin=-10, rainXMax=250, noBoundsTime=1.0, cooldown=0.77,
    delay=0.4)
add('RAM_ROWS_B', 'rain', 'rice', 'aguja_rojo', count=4, speed=74, rainAngle=1.71, rainEven=True, rainXMin=30, rainXMax=260, noBoundsTime=1.0, cooldown=0.77,
    delay=0.85)
add('RAM_CHIPS', 'circle', 'ball', 'orbe_negro', count=10, speed=42, startAngle=0.1, rotStep=0.33, cooldown=1.95, delay=1.2)
# carta 3, todo o nada: dos helices espejo
add('GAMBLE_L', 'helix', 'jellybean', 'ofuda_rojo', count=3, startAngle=0.3, angleStep=0.19, speed=66, cooldown=0.2, delay=0.6)
add('GAMBLE_R', 'helix', 'jellybean', 'ofuda_morado', count=3, startAngle=0.3, angleStep=-0.19, speed=66, cooldown=0.2, delay=0.72)
add('GAMBLE_DICE', 'volley', 'ball', 'orbe_negro', count=3, speed=78, deltaSpeed=20, cooldown=2.21, delay=1.6)
# carta 4, el icono: yin-yang que se paran y se abren en corros de agujas
add('ICON_SEEDS', 'circle', 'orb', 'yin_morado', count=5, speed=0, initSpeed=90, accelTime=1.3, startAngle=0.3, rotStep=0.57, cooldown=2.38, delay=0.5,
    morphDelay=1.5, morphDeactivate=True, morphConfig=morph('circle', 'rice', 'aguja_rojo', count=10, speed=62, startAngle=0, rotStep=0.17))
add('ICON_POINTER', 'volley-spread', 'rice', 'aguja_negro', count=3, streams=3, spread=0.7, speed=92, deltaSpeed=16, cooldown=1.78, delay=1.9)
add('ICON_DUST', 'rain', 'ball', 'orbe_rojo', count=1, speed=50, rainDriftMax=10, cooldown=0.64, delay=0.8)
# carta 5, «vivo aqui»: anillos grandes, abanicos y orbes por los lados
add('HOME_RING', 'circle', 'jellybean', 'ofuda_negro', count=20, speed=58, startAngle=0, rotStep=0.13, cooldown=0.98, delay=0.6)
add('HOME_NEEDLES', 'spread', 'rice', 'aguja_rojo', count=5, spread=0.95, speed=104, cooldown=1.44, delay=1.5)
add('HOME_SIDE_L', 'rain', 'orb', 'yin_rojo', count=1, speed=50, rainXMin=4, rainXMax=30, cooldown=0.94, delay=0.4)
add('HOME_SIDE_R', 'rain', 'orb', 'yin_morado', count=1, speed=50, rainXMin=226, rainXMax=252, cooldown=0.94, delay=0.95)
add('HOME_HELIX', 'helix', 'ball', 'orbe_morado', count=2, startAngle=1.1, angleStep=0.29, speed=46, cooldown=0.26, delay=1.0)
# --- la imposible (menos de 200 de star power): lo que se suma desde el segundo 28. El cerco final lo pone DanmakuState
add('DOOM_RING', 'circle', 'jellybean', 'ofuda_rojo', count=34, speed=78, startAngle=0, rotStep=0.09, cooldown=0.55, delay=0.6)
add('DOOM_AIM', 'volley-spread', 'rice', 'aguja_negro', count=5, streams=4, spread=1.4, speed=120, deltaSpeed=24, cooldown=0.85, delay=1.0)
add('DOOM_RAIN', 'rain', 'rice', 'aguja_morado', count=7, speed=130, rainEven=False, cooldown=0.3, delay=0.6)
add('DOOM_LASERS', 'laser-circle', 'ball', '', count=17, startAngle=0.2, rotStep=0.47, warnDuration=0.8, activeDuration=0.5, maxFireDelay=0.35, cooldown=1.7,
    delay=0.4)

# --- batalla 2: con disparo y bombas, cerca de la dificultad de castle14 o algo por encima
add('LAST_RING', 'circle', 'jellybean', 'ofuda_rojo', count=20, speed=66, startAngle=0, rotStep=0.17, cooldown=0.75, delay=0.5)
add('LAST_RING_REV', 'circle', 'jellybean', 'ofuda_morado', count=14, speed=50, startAngle=0.15, rotStep=-0.23, cooldown=1.1, delay=1.0)
add('LAST_NEEDLES', 'volley-spread', 'rice', 'aguja_negro', count=4, streams=3, spread=0.75, speed=100, deltaSpeed=22, cooldown=1.9, delay=1.2)
add('DENIED_LASERS', 'laser-circle', 'ball', '', count=13, startAngle=0.2, rotStep=0.55, warnDuration=1.0, activeDuration=0.5, maxFireDelay=0.4, cooldown=2.5,
    delay=0.9)
add('DENIED_KEYS', 'circle', 'jellybean', 'ofuda_negro', count=24, speed=54, startAngle=0, rotStep=0.13, cooldown=1.05, delay=0.4)
add('DENIED_LOCKS', 'spread', 'orb', 'yin_rojo', count=3, spread=1.1, speed=72, cooldown=2.3, delay=1.6)
add('ERR_ARMS', 'helix', 'jellybean', 'ofuda_morado', count=4, startAngle=0, angleStep=0.17, speed=68, cooldown=0.2, delay=0.5)
add('ERR_ARMS_REV', 'helix', 'jellybean', 'ofuda_rojo', count=3, startAngle=0.4, angleStep=-0.23, speed=80, cooldown=0.28, delay=0.7)
add('ERR_ORBS', 'circle', 'orb', 'yin_negro', count=7, speed=40, startAngle=0.2, rotStep=0.41, cooldown=2.4, delay=1.4)
# «no responde»: las balas se quedan colgadas en el aire y luego siguen
add('HANG_RING', 'circle', 'ball', 'orbe_morado', count=26, speed=84, speedProfile=[{'speed': 0, 'duration': 0.9}, {'speed': 0, 'duration': 0.7},
    {'speed': 72, 'duration': 0.8}], startAngle=0, rotStep=0.11, cooldown=1.35, delay=0.4)
add('HANG_RING_REV', 'circle', 'ball', 'orbe_rojo', count=16, speed=104, speedProfile=[{'speed': 0, 'duration': 0.8}, {'speed': 0, 'duration': 0.9},
    {'speed': 92, 'duration': 0.7}], startAngle=0.2, rotStep=-0.19, cooldown=1.8, delay=1.0)
add('HANG_RAIN', 'rain', 'rice', 'aguja_negro', count=3, speed=80, rainDriftMax=14, cooldown=0.5, delay=0.8)
# todo o nada: el vals doble
add('DOUBLE_CW', 'orbit', 'jellybean', 'ofuda_rojo', count=8, angularVel=0.32, radialVel=56, startAngle=0, rotStep=0.19, cooldown=0.62, delay=0.3)
add('DOUBLE_CCW', 'orbit', 'jellybean', 'ofuda_morado', count=8, angularVel=-0.32, radialVel=56, startAngle=0.35, rotStep=-0.19, cooldown=0.62, delay=0.61)
add('DOUBLE_AIM', 'spread', 'rice', 'aguja_negro', count=2, spread=0.16, speed=140, cooldown=1.0, delay=1.4)
add('DOUBLE_CHIPS', 'volley', 'ball', 'orbe_negro', count=5, speed=70, deltaSpeed=16, cooldown=2.2, delay=2.0)
# «esta build es mia»: tres tandas que se turnan
add('MINE_SEEDS', 'circle', 'orb', 'yin_morado', count=7, speed=0, initSpeed=100, accelTime=1.3, startAngle=0.1, rotStep=0.47, cooldown=2.4, delay=0.3,
    morphDelay=1.5, morphDeactivate=True, morphConfig=morph('circle', 'rice', 'aguja_rojo', count=13, speed=68, startAngle=0, rotStep=0.13))
add('MINE_AIM', 'volley-spread', 'rice', 'aguja_negro', count=3, streams=4, spread=0.8, speed=110, deltaSpeed=18, cooldown=1.8, delay=1.4)
add('MINE_FLOOD', 'rain', 'jellybean', 'ofuda_rojo', count=5, speed=82, rainAngle=1.36, rainEven=True, rainXMin=-10, rainXMax=250, noBoundsTime=1.0,
    cooldown=0.62, delay=0.3)
add('MINE_SIDE', 'rain', 'jellybean', 'ofuda_morado', count=4, speed=82, rainAngle=1.78, rainEven=True, rainXMin=20, rainXMax=276, noBoundsTime=1.0,
    cooldown=0.62, delay=0.62)


# ------------------------------------------------------------------------------------------------------------------ dibujos sueltos
def _side_fade(im, frac=.09):
    """Sus dibujos vienen cortados por los lados: se funden."""
    box = im.getbbox()
    im = im.crop((box[0], 0, box[2], im.height))
    w = im.width
    ramp = np.ones(w)
    n = max(2, round(w * frac))
    t = np.linspace(0, 1, n)
    ramp[:n] = t * t * (3 - 2 * t)
    ramp[-n:] = ramp[:n][::-1]
    a = np.asarray(im).astype(float)
    a[..., 3] *= ramp[None, :]
    return Image.fromarray(a.astype(np.uint8), 'RGBA')


def portraits():
    src = os.path.join(SHARED, 'images', 'raymond')
    os.makedirs(os.path.join(OUT, 'portraits', 'raymond'), exist_ok=True)
    for face in FACES:
        im = _side_fade(Image.open(os.path.join(src, face + '.png')).convert('RGBA'))
        im = im.resize((round(im.width * 560 / im.height), 560), Image.LANCZOS)
        im.save(os.path.join(OUT, 'portraits', 'raymond', face + '.png'), optimize=True)
    # el arte de carta: el que tapa un quinto del campo, fundido por los lados y por abajo
    im = _side_fade(Image.open(os.path.join(src, 'determined.png')).convert('RGBA'), .16)
    im = im.crop(im.getbbox())
    a = np.asarray(im).astype(float)
    n = round(im.height * .3)
    t = np.linspace(1, 0, n)
    a[-n:, :, 3] *= (t * t * (3 - 2 * t))[:, None]
    im = Image.fromarray(a.astype(np.uint8), 'RGBA')
    seen = sum(v * c for v, c in enumerate(im.getchannel('A').histogram())) / 255
    k = min(math.sqrt(0.20 * 640 * 704 / seen), 0.72 * 640 / im.width)
    im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS).save(os.path.join(OUT, 'cutins', 'raymond.png'), optimize=True)


def _yin(d, cx, cy, r, color):
    d.ellipse((cx - r, cy - r, cx + r, cy + r), outline=color, width=2)
    d.arc((cx - r / 2, cy - r, cx + r / 2, cy), 270, 90, fill=color, width=2)
    d.arc((cx - r / 2, cy, cx + r / 2, cy + r), 90, 270, fill=color, width=2)
    for y in (cy - r / 2, cy + r / 2):
        d.ellipse((cx - r / 7, y - r / 7, cx + r / 7, y + r / 7), outline=color, width=2)


def _wrapped(size, paint):
    """Dibuja tres veces (arriba, en su sitio y abajo): sin costura al repetirse hacia abajo."""
    w, h = size
    layer = Image.new('RGBA', (w, h * 3))
    paint(ImageDraw.Draw(layer), h)
    out = Image.new('RGBA', (w, h))
    for i in range(3):
        out.alpha_composite(layer.crop((0, i * h, w, (i + 1) * h)))
    return out


def backgrounds():
    rng = np.random.default_rng(1224)
    w, h = 320, 640

    def base(top, noise):
        a = np.zeros((h, w, 3)) + np.array(top, float)
        x = np.arange(w)[None, :, None]
        a *= 1 + .35 * np.cos((x / w - .5) * PI) - .2
        grain = np.asarray(Image.fromarray((rng.random((h // 4, w // 4)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)).astype(float)
        a += ((grain - 128) * noise)[..., None]
        return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), 'RGB').convert('RGBA')

    # 1: el santuario a oscuras: yin-yang enormes y tiras de amuletos
    def shrine(d, height):
        for base_y in (0, height, height * 2):
            for cx, cy, r in ((60, 110, 92), (268, 420, 118), (150, 610, 46)):
                _yin(d, cx, base_y + cy, r, (120, 26, 58, 150))
            for x, y0, n in ((24, 260, 5), (292, 40, 4), (206, 190, 3), (96, 470, 4)):
                for i in range(n):
                    y = base_y + y0 + i * 34
                    d.rectangle((x, y, x + 13, y + 28), outline=(90, 40, 110, 140), width=1)
                    d.line((x + 6, y + 5, x + 6, y + 22), fill=(150, 40, 70, 130), width=2)

    im = base((24, 8, 20), .12)
    im.alpha_composite(_wrapped((w, h), shrine))
    im.convert('RGB').save(os.path.join(OUT, 'fields', 'raymond1.png'), optimize=True)

    # 2: la build rota: rejilla, ceros y unos y trozos corridos
    def broken(d, height):
        local = np.random.default_rng(7)
        for base_y in (0, height, height * 2):
            for x in range(0, 321, 32):
                d.line((x, base_y, x, base_y + height), fill=(80, 30, 120, 90))
            for y in range(0, height, 32):
                d.line((0, base_y + y, 320, base_y + y), fill=(80, 30, 120, 90))
        seeds = [(int(local.integers(0, 300)), int(local.integers(0, height)), int(local.integers(3, 12))) for _ in range(34)]
        for base_y in (0, height, height * 2):
            for x, y, n in seeds:
                for i in range(n):
                    bit = '1' if (x + y + i * 7) % 3 else '0'
                    d.text((x, base_y + y + i * 11), bit, fill=(150, 60, 190, max(40, 170 - i * 14)))
            for x, y, n in seeds[:12]:
                d.rectangle((x - 30, base_y + y, x + 20 + n * 6, base_y + y + n), fill=(110, 10, 50, 110))

    im = base((17, 6, 26), .10)
    im.alpha_composite(_wrapped((w, h), broken))
    im.convert('RGB').save(os.path.join(OUT, 'fields', 'raymond2.png'), optimize=True)

    # los fondos de carta (cuadrados, giran)
    for n, colors in ((1, ((96, 14, 44), (60, 16, 90))), (2, ((76, 10, 110), (120, 8, 40)))):
        s = 256
        y, x = np.mgrid[0:s, 0:s].astype(float)
        dx, dy = x - s / 2 + .5, y - s / 2 + .5
        r = np.hypot(dx, dy)
        ang = np.arctan2(dy, dx)
        spiral = .5 + .5 * np.sin(ang * 6 + r / 9)
        a = np.array(colors[0], float) * spiral[..., None] + np.array(colors[1], float) * (1 - spiral[..., None])
        a *= np.clip(1.15 - r / s, .25, 1)[..., None]
        if n == 2:
            a = np.where((((x // 8) + (y // 8)) % 5 == 0)[..., None], a * .45, a)
        im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), 'RGB').convert('RGBA')
        lines = Image.new('RGBA', (s, s))
        d = ImageDraw.Draw(lines)
        _yin(d, s / 2, s / 2, 70, (220, 200, 255, 70))
        _yin(d, s / 2, s / 2, 108, (255, 90, 130, 50))
        im.alpha_composite(lines)
        im.convert('RGB').save(os.path.join(OUT, 'spells', 'raymond%d.png' % n), optimize=True)


def side_frames():
    """Las alas del marco, como las de los castillos (tools/ports/th11_menus.py), con lo suyo."""
    sys.path.insert(0, os.path.join(ROOT, 'tools', 'ports'))
    import th11_menus as menus
    keep = menus.save
    menus.N = 2
    menus.KANJI = {1: '黒巫女', 2: '最後抵抗'}
    menus.castle = lambda i: json.load(open(os.path.join(DATA, 'raymond%d.json' % i), encoding='utf-8'))
    menus.save = lambda im, name, *a, **k: keep(im, name.replace('castle', 'raymond'), *a, **k)
    menus.frames()


def ambient():
    """El ambiente del primer combate: un zumbido grave muy bajo, en bucle (todas las ondas caben un numero entero de veces)."""
    rate, secs = 44100, 24
    t = np.arange(rate * secs) / rate
    rng = np.random.default_rng(3)

    def tone(freq, amp, phase=0.0):
        return amp * np.sin(TAU * round(freq * secs) / secs * t + phase)

    swell = .65 + .35 * np.sin(TAU * t / 12)
    left = (tone(55, .5) + tone(55.5, .35, 1) + tone(82.5, .12) * swell + tone(110.25, .06)) * (.8 + .2 * np.sin(TAU * t / 8))
    right = (tone(55.25, .5, 2) + tone(54.75, .35) + tone(82.25, .12, 1) * swell + tone(109.75, .06)) * (.8 + .2 * np.sin(TAU * t / 8 + 2))
    spec = np.fft.rfft(rng.standard_normal(len(t)))
    spec[int(220 * secs):] = 0
    spec[:int(30 * secs)] = 0
    air = np.fft.irfft(spec, len(t))
    air *= .12 / np.max(np.abs(air))
    mix = np.stack([left + air, right + np.roll(air, rate)], 1)
    mix *= .22 / np.max(np.abs(mix))
    pcm = (mix * 32767).astype('<i2').tobytes()
    out = os.path.join(SHARED, 'music', 'danmaku', 'raymond_ambient.ogg')
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, 'a.wav')
        with open(wav, 'wb') as f:
            f.write(b'RIFF' + struct.pack('<I', 36 + len(pcm)) + b'WAVEfmt ' + struct.pack('<IHHIIHH', 16, 1, 2, rate, rate * 4, 4, 16)
                    + b'data' + struct.pack('<I', len(pcm)) + pcm)
        subprocess.run([FFMPEG, '-hide_banner', '-loglevel', 'error', '-y', '-i', wav, '-c:a', 'vorbis', '-strict', '-2', '-b:a', '96k', out], check=True)


def copy_to_builds(paths):
    for build in ('debug', 'release'):
        base = os.path.join(ROOT, 'export', build, 'windows', 'bin', 'assets', 'shared')
        if not os.path.isdir(base):
            continue
        for p in paths:
            dst = os.path.join(base, os.path.relpath(p, SHARED))
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            shutil.copyfile(p, dst)


def main():
    os.makedirs(os.path.dirname(SHEET), exist_ok=True)
    if not os.path.exists(SHEET):
        shutil.copyfile(PACK, SHEET)
    with open(os.path.join(DATA, 'bullets_raymond.json'), 'w', encoding='utf-8', newline='\n') as f:
        table = bullet_table()
        f.write('{\n' + ',\n'.join('\t%s: %s' % (json.dumps(n), json.dumps(table[n])) for n in sorted(table)) + '\n}\n')
    portraits()
    backgrounds()
    side_frames()
    ambient()
    print('hecho')


if __name__ == '__main__':
    main()
