"""Arte y sonidos del minijuego danmaku de los castillos (states/DanmakuState.hx). BF, jefes y enemigos de diseno
propio (los jefes y los enemigos antiguos, dibujados con el estilo de ToD en tools/danmaku_pixel.py); las balas (salvo
las flechas de FNF), los objetos y los demas enemigos son piezas de Touhou Tales of Danmaku.

Uso:  python tools/build_danmaku.py

Escribe:
  assets/shared/images/danmaku/sprites.png/.xml   balas, objetos, BF (efectos), jefes, enemigos, iconos del HUD
  assets/base_game/shared/images/mainmenu/menu_extras.png/.xml   boton del menu principal
  assets/shared/sounds/danmaku/*.ogg              efectos sintetizados de reserva (solo si faltan: los de verdad salen
                                                  de Touhou 10 con tools/ports/touhou_sfx.py)
y lo copia a las builds que existan (para probar sin recompilar lo que no sea un atlas nuevo).

El marco, los fondos del campo y de las cartas, las gemas y las fuentes salen de Touhou Tales of Danmaku
(tools/ports/tales_of_danmaku.py). Necesita Pillow y numpy. Los jefes (data/danmaku/<jefe>.json) y sus patrones van aparte, a mano.
"""
import math
import os
import random
import shutil
import subprocess
import sys
import tempfile
import wave

import numpy as np
from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import danmaku_pixel  # noqa: E402  (jefes y enemigos antiguos con el estilo de ToD)

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHARED = os.path.join(ROOT, 'assets', 'shared')
BASE = os.path.join(ROOT, 'assets', 'base_game', 'shared')
FFMPEG = 'C:/Program Files/Krita (x64)/bin/ffmpeg.exe'
BUILDS = [os.path.join(ROOT, 'export', b, 'windows', 'bin', 'assets', 'shared') for b in ('debug', 'release')]


COLORS = {
    'red': (249, 57, 63), 'pink': (255, 96, 170), 'purple': (194, 75, 153), 'blue': (80, 120, 255),
    'cyan': (0, 225, 255), 'green': (40, 235, 40), 'yellow': (255, 214, 60), 'orange': (255, 140, 30),
    'white': (225, 225, 255),
}
NOTE_COLORS = [(194, 75, 153), (0, 255, 255), (18, 250, 5), (249, 57, 63)]  # izquierda, abajo, arriba, derecha

frames = {}  # nombre -> imagen RGBA


def canvas(w, h):
    img = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def rgba(c, a=255):
    return tuple(c[:3]) + (a,)


def lighter(c, k=0.45):
    return tuple(int(v + (255 - v) * k) for v in c[:3])


def darker(c, k=0.45):
    return tuple(int(v * (1 - k)) for v in c[:3])


# ------------------------------------------------------------------------------------------------- balas
# Las balas son las de Touhou Tales of Danmaku (Nyux, MIT; copiadas en art/tales_of_danmaku/bullets/), pedido del
# 06/12/2026. Los colores que ToD no trae se sacan recoloreando otro de la misma forma (tono y saturacion en HSV).
TOD_BULLETS = os.path.join(ROOT, 'art', 'tales_of_danmaku', 'bullets')
# tipo nuestro -> (prefijo del archivo de ToD, color de ToD del que sale cada color que falta)
TOD_KINDS = {
    'orb': ('ball', {'pink': 'red', 'white': 'blue'}),  # bolita de 12x12
    'big': ('orb', {'red': 'purple', 'green': 'cyan', 'pink': 'purple', 'white': 'blue'}),  # bola de 24x24
    'rice': ('rice', {'pink': 'red', 'white': 'blue'}),  # grano de 6x10, en ToD apunta hacia arriba
    'bean': ('jellybean', {'red': 'orange', 'pink': 'purple', 'white': 'blue'}),  # judia de 10x16, apunta arriba
    'dart': ('arrowhead', {'pink': 'red', 'orange': 'yellow', 'white': 'blue'}),  # punta de flecha de 12x12, arriba
    'star': ('star', {c: 'yellow' for c in ('red', 'pink', 'purple', 'blue', 'cyan', 'green', 'orange', 'white')}),  # 17x17
}
POINT_UP = ('rice', 'bean', 'dart')  # aqui las que giran se dibujan apuntando a la derecha
LASER_ROWS = (26, 30)  # franja del centro del laser ovalado de ToD (laserorange.png): el cuerpo del rayo
NOTE_FRAMES = 4  # musicnote_spritesheet.png: 4 fotogramas de 25x25, magenta con sombra azul


def hsv_recolor(img, color):
    """El sprite con el tono (y la saturacion) de `color`; 'white' lo deja casi gris y algo mas claro."""
    hsv = np.asarray(img.convert('RGB').convert('HSV')).astype(np.float32)
    alpha = np.asarray(img)[..., 3]
    if color == 'white':
        hsv[..., 1] *= 0.16
        hsv[..., 2] = hsv[..., 2] * 0.82 + 255 * 0.18
    else:
        target = Image.new('RGB', (1, 1), COLORS[color]).convert('HSV').getpixel((0, 0))
        colored = hsv[..., 1] > 40  # el blanco del centro se queda blanco
        hsv[..., 0] = np.where(colored, target[0], hsv[..., 0])
        hsv[..., 1] = np.where(colored, np.minimum(255, hsv[..., 1] * max(0.35, target[1] / 255)), hsv[..., 1])
    rgb = Image.fromarray(np.clip(hsv, 0, 255).astype(np.uint8), 'HSV').convert('RGB')
    out = rgb.convert('RGBA')
    out.putalpha(Image.fromarray(alpha))
    return out


def hue_rotate(img, color):
    """Gira el tono de todo el sprite (las notas de ToD son magenta con sombra azul: giran las dos)."""
    hsv = np.asarray(img.convert('RGB').convert('HSV')).astype(np.int32)
    alpha = np.asarray(img)[..., 3]
    if color == 'white':
        hsv[..., 1] = hsv[..., 1] * 16 // 100
    else:
        magenta = Image.new('RGB', (1, 1), (230, 30, 230)).convert('HSV').getpixel((0, 0))[0]
        target = Image.new('RGB', (1, 1), COLORS[color]).convert('HSV').getpixel((0, 0))[0]
        hsv[..., 0] = (hsv[..., 0] + target - magenta) % 256
    out = Image.fromarray(np.clip(hsv, 0, 255).astype(np.uint8), 'HSV').convert('RGB').convert('RGBA')
    out.putalpha(Image.fromarray(alpha))
    return out


def build_bullets():
    for kind, (prefix, missing) in TOD_KINDS.items():
        for name in COLORS:
            src = missing.get(name, name)
            img = Image.open(os.path.join(TOD_BULLETS, prefix + src + '.png')).convert('RGBA')
            if src != name:
                img = hsv_recolor(img, name)
            if kind in POINT_UP:
                img = img.rotate(-90, expand=True)
            frames['%s_%s' % (kind, name)] = img

    # rayo laser: una franja de 16x4 que el juego estira a lo largo (y estrecha para el aviso)
    laser = Image.open(os.path.join(TOD_BULLETS, 'laserorange.png')).convert('RGBA').crop((0, LASER_ROWS[0], 16, LASER_ROWS[1]))
    for name in COLORS:
        frames['laser_' + name] = laser if name == 'orange' else hsv_recolor(laser, name)

    # notas musicales de ToD (no giran), un color por cada uno nuestro; los 4 fotogramas se animan en el juego
    sheet = Image.open(os.path.join(TOD_BULLETS, 'musicnote_spritesheet.png')).convert('RGBA')
    size = sheet.height
    for name in COLORS:
        for f in range(NOTE_FRAMES):
            img = sheet.crop((f * size, 0, (f + 1) * size, size))
            frames['note_%s_%d' % (name, f)] = img if name == 'purple' else hue_rotate(img, name)

    # flechas de nota de FNF (izquierda, abajo, arriba, derecha), dibujadas apuntando a la derecha
    for i, c in enumerate(NOTE_COLORS):
        img, d = canvas(14, 13)
        pts = [(13, 6), (7, 0), (7, 3), (1, 3), (1, 9), (7, 9), (7, 12)]
        d.polygon(pts, fill=rgba(c), outline=(255, 255, 255, 255))
        d.line((3, 6, 9, 6), fill=rgba(lighter(c, 0.55)))
        frames['arrow_%d' % i] = img


# ------------------------------------------------------------------------------------------------- enemigos de ToD
# Enemigos nuevos montados con piezas y paletas de los de Touhou Tales of Danmaku (art/tales_of_danmaku/enemies/),
# pedido del 06/12/2026 tras la maqueta. Cada uno con todos los fotogramas de su hoja.
TOD_ENEMIES = os.path.join(ROOT, 'art', 'tales_of_danmaku', 'enemies')


def tod_sheet(name, size):
    sheet = Image.open(os.path.join(TOD_ENEMIES, name)).convert('RGBA')
    return [sheet.crop((i * size, 0, (i + 1) * size, sheet.height)) for i in range(sheet.width // size)]


def gmap(im, stops):
    """Cambia la paleta por un degradado segun la luminancia (de oscuro a claro)."""
    a = np.asarray(im).astype(np.float32)
    lum = a[..., 0] * 0.299 + a[..., 1] * 0.587 + a[..., 2] * 0.114
    vis = a[..., 3] > 0
    lo, hi = np.percentile(lum[vis], 2), np.percentile(lum[vis], 99)
    t = np.clip((lum - lo) / max(1.0, hi - lo), 0, 1) * (len(stops) - 1)
    i = np.minimum(t.astype(np.int32), len(stops) - 2)
    f = (t - i)[..., None]
    pal = np.array(stops, dtype=np.float32)
    rgb = pal[i] * (1 - f) + pal[i + 1] * f
    return Image.fromarray(np.dstack([rgb, a[..., 3:4]]).round().astype(np.uint8), 'RGBA')


def build_tod_enemies():
    fire = [(30, 4, 0), (140, 30, 10), (240, 120, 30), (255, 230, 120)]
    ice = [(10, 30, 60), (60, 140, 200), (170, 230, 255), (250, 255, 255)]
    ice_wings = [(20, 40, 80), (90, 150, 220), (190, 230, 255), (255, 255, 255)]
    shade = [(6, 0, 14), (50, 20, 80), (130, 70, 170), (220, 170, 255)]
    gold = [(40, 20, 0), (150, 100, 10), (250, 200, 60), (255, 250, 200)]
    out = {}
    # Ember Moth: la polilla con paleta de fuego
    out['moth'] = [gmap(f, fire) for f in tod_sheet('moth_spritesheet.png', 32)]
    # Frost Wisp: el espiritu en hielo con las alas de la mariposa de hielo detras
    wings = [gmap(f, ice_wings) for f in tod_sheet('icebutterfly_spritesheet.png', 40)]
    for w in wings:
        w.putalpha(w.getchannel('A').point(lambda v: int(v * 0.75)))
    ghosts = [gmap(f, ice) for f in tod_sheet('spirit_spritesheet.png', 32)]
    out['frost'] = []
    for i, g in enumerate(ghosts):
        img = Image.new('RGBA', (40, 40))
        img.alpha_composite(wings[i % len(wings)], (0, 0))
        img.alpha_composite(g, (4, 6))
        out['frost'].append(img)
    # Shadow Fairy: el hada roja en violeta oscuro
    out['shade'] = [gmap(f, shade) for f in tod_sheet('redfairy_spritesheet.png', 32)]
    # Sprout Ghost: el espiritu morado con las hojas de la mandragora en la cabeza
    sprout = Image.open(os.path.join(TOD_ENEMIES, 'mandragora-hidden.png')).convert('RGBA')
    box = sprout.getbbox()
    sprout = sprout.crop((box[0], box[1], box[2], box[1] + 9))
    out['sprout'] = []
    for g in tod_sheet('purplespirit_spritesheet.png', 32):
        img = Image.new('RGBA', (32, 40))
        img.alpha_composite(g, (0, 8))
        gb = g.getbbox()
        img.alpha_composite(sprout, ((32 - sprout.width) // 2, gb[1] + 8 - sprout.height + 2))
        out['sprout'].append(img)
    # Gold Vortex: el remolino en oro con un espiritu pequeno dentro
    minis = tod_sheet('minispirit_spritesheet.png', 16)
    out['vortex'] = []
    for i, f in enumerate(tod_sheet('spinningred_spritesheet.png', 24)):
        img = gmap(f, gold)
        img.alpha_composite(minis[i % len(minis)], (4, 4))
        out['vortex'].append(img)
    for kind, fs in out.items():
        for i, img in enumerate(fs):
            frames['enemy_%s%04d' % (kind, i)] = img


# ------------------------------------------------------------------------------------------------- objetos y BF
TOD_ITEMS = {'item_power': 'powermini', 'item_point': 'pointmini', 'item_bigpower': 'power', 'item_bigpoint': 'point'}


TOD_CYAN = (0, 247, 255)
SUPER = 8  # supermuestreo para imitar el suavizado del canvas de ToD


def glow_compose(cover, fill_rgb, glow_rgb, blur):
    """Forma (cobertura 0-1) con su color encima de su sombra de canvas (shadowBlur = blur, sigma = blur / 2)."""
    from PIL import ImageFilter
    g = Image.fromarray((cover * 255).astype(np.uint8), 'L').filter(ImageFilter.GaussianBlur(blur / 2))
    glow = np.asarray(g).astype(float) / 255
    out_a = cover + glow * (1 - cover)
    rgb = np.zeros(cover.shape + (3,))
    for i in range(3):
        rgb[..., i] = np.where(out_a > 0, (fill_rgb[i] * cover + glow_rgb[i] * glow * (1 - cover)) /
                               np.maximum(out_a, 1e-6), 0)
    arr = np.dstack([rgb, out_a * 255]).round().clip(0, 255).astype(np.uint8)
    return Image.fromarray(arr, 'RGBA')


def coverage(size, inside):
    """Cobertura 0-1 de una forma centrada en la esquina (size/2, size/2): `inside(dx, dy)` dice si cada punto del
    supermuestreo (relativo al centro) esta dentro. Con formulas, la forma queda simetrica al pixel."""
    n = size * SUPER
    k = (np.arange(n) + 0.5) / SUPER - size / 2
    dx, dy = np.meshgrid(k, k)
    m = inside(dx, dy).astype(float)
    return m.reshape(size, SUPER, size, SUPER).mean(axis=(1, 3))


def tod_hitbox():
    """ToD: circulo de radio 1 con trazo blanco de 3 px (queda un punto blanco de radio 2,5) y brillo cian (blur 6).
    20x20 con el centro en la esquina (10, 10), que es el punto de impacto (una esquina, para centrarlo en BF)."""
    return glow_compose(coverage(20, lambda dx, dy: dx * dx + dy * dy <= 2.5 * 2.5), (255, 255, 255), TOD_CYAN, 6)


def tod_focus_blades():
    """ToD: 4 aspas cian de 12 px (base de 2,4) en cruz alrededor del punto, con brillo (blur 4). 32x32, centro en la
    esquina (16, 16)."""
    length, half = 12, 1.2

    def inside(dx, dy):
        out = np.zeros(dx.shape, bool)
        for along, across in ((dx, dy), (-dx, dy), (dy, dx), (-dy, dx)):
            out |= (along >= 0) & (along <= length) & (np.abs(across) <= half * (1 - along / length))
        return out
    return glow_compose(coverage(32, inside), TOD_CYAN, TOD_CYAN, 4)


def build_player_bits():
    # objetos de ToD (06/12/2026): poder (rojo) y puntos (azul), pequenos de 6 px y grandes de 12
    for name, src in TOD_ITEMS.items():
        frames[name] = Image.open(os.path.join(ROOT, 'art', 'tales_of_danmaku', 'items', src + '.png')).convert('RGBA')

    # disparos de BF: los amuletos de ToD (el principal y, semitransparente, el de las opciones), 06/12/2026
    shots = os.path.join(TOD_BULLETS, 'player')
    frames['shot'] = Image.open(os.path.join(shots, 'amulet.png')).convert('RGBA')
    frames['shot_opt'] = Image.open(os.path.join(shots, 'homingamulet.png')).convert('RGBA')

    img, d = canvas(9, 13)  # microfono (opcion que dispara con BF; BF es el del mapa, overworld/overworld_bf)
    d.ellipse((1, 0, 7, 6), fill=(70, 70, 92, 255), outline=(210, 210, 230, 255))
    d.line((2, 2, 6, 2), fill=(140, 140, 165, 255))
    d.line((2, 4, 6, 4), fill=(140, 140, 165, 255))
    d.rectangle((3, 7, 5, 12), fill=(210, 210, 230, 255))
    frames['mic'] = img

    # hitbox y aspas del modo lento como las dibuja ToD (Player.renderHitbox), 06/12/2026
    frames['hitbox'] = tod_hitbox()
    frames['focus_ring'] = tod_focus_blades()

    img, d = canvas(96, 96)  # onda de la bomba (se escala)
    for r, a in ((47, 255), (44, 160), (40, 80)):
        d.ellipse((48 - r, 48 - r, 48 + r, 48 + r), outline=(255, 255, 255, a), width=2)
    frames['bomb_ring'] = img

    img, d = canvas(5, 5)  # chispa
    d.ellipse((0, 0, 4, 4), fill=(255, 255, 255, 200))
    d.point((2, 2), fill=(255, 255, 255, 255))
    frames['spark'] = img

    # circulo magico del jefe: pentagramas en anillo y notas (blanco, se tine con el color del jefe)
    img, d = canvas(120, 120)
    c = 60
    for r, a in ((58, 150), (50, 110), (34, 90)):
        d.ellipse((c - r, c - r, c + r, c + r), outline=(255, 255, 255, a), width=1)
    for i in range(5):  # las cinco lineas del pentagrama entre los dos anillos de fuera
        r = 51 + i * 1.5
        d.ellipse((c - r, c - r, c + r, c + r), outline=(255, 255, 255, 40), width=1)
    for i in range(10):
        ang = i * math.pi / 5 + 0.15
        px, py = c + 54 * math.cos(ang), c + 54 * math.sin(ang)
        d.ellipse((px - 2, py, px + 1, py + 2), fill=(255, 255, 255, 190))
        d.line((px + 1, py + 1, px + 1, py - 5), fill=(255, 255, 255, 190))
    for i in range(6):  # estrella de seis puntas en el centro
        a1 = i * math.pi / 3
        a2 = a1 + 2 * math.pi / 3
        d.line((c + 34 * math.cos(a1), c + 34 * math.sin(a1), c + 34 * math.cos(a2), c + 34 * math.sin(a2)),
               fill=(255, 255, 255, 70))
    frames['circle'] = img

    # HUD
    img, d = canvas(9, 8)
    d.polygon([(4, 7), (0, 3), (0, 1), (1, 0), (3, 0), (4, 1), (5, 0), (7, 0), (8, 1), (8, 3)], fill=(255, 96, 170, 255))
    d.point((2, 1), fill=(255, 220, 240, 255))
    frames['heart'] = img
    img, d = canvas(9, 8)
    d.polygon([(4, 7), (0, 3), (0, 1), (1, 0), (3, 0), (4, 1), (5, 0), (7, 0), (8, 1), (8, 3)], fill=(80, 40, 70, 255))
    frames['heart_empty'] = img
    for name, body in (('bomb_icon', (120, 255, 160)), ('bomb_empty', (40, 80, 55))):
        img, d = canvas(7, 10)
        d.ellipse((0, 0, 6, 6), fill=rgba(body))
        d.rectangle((3, 6, 3, 9), fill=rgba(body))
        if name == 'bomb_icon':
            d.point((2, 2), fill=(255, 255, 255, 255))
        frames[name] = img


# ------------------------------------------------------------------------------------------------- enemigos antiguos y jefes
# Redibujados con el estilo de ToD el 06/12/2026 (tools/danmaku_pixel.py): enemigos de 32x32 y jefes de 40x40, 4
# fotogramas cada uno.
def build_enemies():
    for kind, fn in danmaku_pixel.ENEMIES.items():
        for f in range(danmaku_pixel.ENEMY_FRAMES):
            frames['enemy_%s%04d' % (kind, f)] = fn(f)


def build_bosses():
    for name, fn in danmaku_pixel.BOSSES.items():
        for f in range(danmaku_pixel.BOSS_FRAMES):
            frames['boss_%s%04d' % (name, f)] = fn(f)


# ------------------------------------------------------------------------------------------------- atlas
def pack(names, width=512):
    items = sorted(names, key=lambda n: (-frames[n].height, n))
    x = y = 1
    row_h = 0
    pos = {}
    for n in items:
        img = frames[n]
        if x + img.width + 1 > width:
            x = 1
            y += row_h + 1
            row_h = 0
        pos[n] = (x, y)
        x += img.width + 1
        row_h = max(row_h, img.height)
    sheet = Image.new('RGBA', (width, y + row_h + 1), (0, 0, 0, 0))
    for n, (px, py) in pos.items():
        sheet.alpha_composite(frames[n], (px, py))
    xml = ['<?xml version="1.0" encoding="utf-8"?>', '<TextureAtlas imagePath="sprites.png">',
           '\t<!-- tools/build_danmaku.py -->']
    for n in sorted(pos):
        px, py = pos[n]
        xml.append('\t<SubTexture name="%s" x="%d" y="%d" width="%d" height="%d"/>'
                   % (n, px, py, frames[n].width, frames[n].height))
    xml.append('</TextureAtlas>')
    return sheet, '\n'.join(xml) + '\n'


# ------------------------------------------------------------------------------------------------- boton EXTRAS
def render_word(text, font, fill, stroke, stroke_width, shadow, seed):
    """Igual que el boton CODES (tools/ports/gorefield_codes.py): letras sueltas algo torcidas."""
    rng = random.Random(seed)
    pad = stroke_width * 2 + 12
    letters = []
    for ch in text:
        l, t, r, b = font.getbbox(ch, stroke_width=stroke_width)
        w, h = r - l + pad * 2, b - t + pad * 2
        img = Image.new('RGBA', (w, h), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        d.text((pad - l, pad - t), ch, font=font, fill=fill, stroke_width=stroke_width, stroke_fill=stroke)
        img = img.rotate(rng.uniform(-4, 4), resample=Image.BICUBIC, expand=True)
        letters.append((img, rng.randint(-3, 3), font.getlength(ch)))
    spacing = stroke_width * 1.3
    width = int(sum(adv + spacing for _, _, adv in letters) + pad * 4)
    height = max(img.height for img, _, _ in letters) + 16
    word = Image.new('RGBA', (width, height), (0, 0, 0, 0))
    x = pad
    for img, dy, adv in letters:
        word.alpha_composite(img, (int(x - (img.width - adv) / 2) + pad // 2, max(0, 6 + dy)))
        x += adv + spacing
    if shadow:
        alpha = word.split()[3]
        shade = Image.new('RGBA', word.size, (0, 0, 0, 255))
        shade.putalpha(alpha)
        c = Image.new('RGBA', (word.width + shadow[0], word.height + shadow[1]), (0, 0, 0, 0))
        c.alpha_composite(shade, shadow)
        c.alpha_composite(word, (0, 0))
        word = c
    return word.crop(word.getbbox())


def build_menu_button(written):
    font_path = os.path.join(ROOT, 'assets', 'fonts', 'gorefield-papercuts.ttf')
    idle_font = ImageFont.truetype(font_path, 116)
    sel_font = ImageFont.truetype(font_path, 132)
    idle = [render_word('EXTRAS', idle_font, (0, 0, 0, 255), (255, 255, 255, 255), 14, None, 30 + i) for i in range(3)]
    sel = [render_word('EXTRAS', sel_font, (255, 255, 255, 255), (0, 0, 0, 255), 9, (6, 9), 40 + i) for i in range(3)]

    def pad_all(fr):
        w = max(f.width for f in fr)
        h = max(f.height for f in fr)
        res = []
        for f in fr:
            c = Image.new('RGBA', (w, h), (0, 0, 0, 0))
            c.alpha_composite(f, ((w - f.width) // 2, (h - f.height) // 2))
            res.append(c)
        return res

    idle, sel = pad_all(idle), pad_all(sel)
    sheet = Image.new('RGBA', (max(idle[0].width, sel[0].width) + 2, sum(f.height + 1 for f in sel + idle) + 1))
    entries = []
    y = 1
    for i, f in enumerate(sel):
        sheet.alpha_composite(f, (1, y))
        entries.append(('extras selected%04d' % i, 1, y, f.width, f.height))
        y += f.height + 1
    for i, f in enumerate(idle):
        sheet.alpha_composite(f, (1, y))
        for k in range(3):
            entries.append(('extras idle%04d' % (i * 3 + k), 1, y, f.width, f.height))
        y += f.height + 1
    entries.sort(key=lambda e: (0 if 'idle' in e[0] else 1, e[0]))
    png = os.path.join(BASE, 'images', 'mainmenu', 'menu_extras.png')
    sheet.save(png)
    xml = ['<?xml version="1.0" encoding="utf-8"?>', '<TextureAtlas imagePath="menu_extras.png">',
           '\t<!-- tools/build_danmaku.py (fuente papercuts, como el boton CODES) -->']
    for name, x, y, w, h in entries:
        xml.append('\t<SubTexture name="%s" x="%d" y="%d" width="%d" height="%d"/>' % (name, x, y, w, h))
    xml.append('</TextureAtlas>')
    with open(png[:-4] + '.xml', 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(xml) + '\n')
    written += [png, png[:-4] + '.xml']


# ------------------------------------------------------------------------------------------------- sonidos
RATE = 44100


def tone(freq_from, freq_to, dur, kind='square', vol=0.3, decay=4.0):
    n = int(RATE * dur)
    t = np.arange(n) / RATE
    freq = np.linspace(freq_from, freq_to, n)
    phase = 2 * np.pi * np.cumsum(freq) / RATE
    if kind == 'square':
        w = np.sign(np.sin(phase))
    elif kind == 'tri':
        w = 2 / np.pi * np.arcsin(np.sin(phase))
    else:
        w = np.sin(phase)
    env = np.exp(-decay * t / dur)
    return w * env * vol


def noise(dur, vol=0.3, decay=4.0, seed=1, lowpass=1):
    n = int(RATE * dur)
    w = np.random.default_rng(seed).uniform(-1, 1, n)
    if lowpass > 1:  # media movil: ruido mas grave
        w = np.convolve(w, np.ones(lowpass) / lowpass, mode='same') * math.sqrt(lowpass)
    env = np.exp(-decay * np.arange(n) / n)
    return np.clip(w, -1, 1) * env * vol


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[:len(p)] += p
    return out


def seq(*parts):
    return np.concatenate(parts)


SOUNDS = {
    'shot': lambda: tone(2200, 1600, 0.03, 'square', 0.08, 6),
    'damage': lambda: noise(0.03, 0.12, 5, 2),
    'kill': lambda: mix(tone(900, 200, 0.12, 'square', 0.22, 3), noise(0.1, 0.15, 4, 3)),
    'graze': lambda: tone(3200, 3600, 0.025, 'sine', 0.18, 3),
    'bullet': lambda: tone(1300, 1100, 0.03, 'tri', 0.12, 5),
    'item': lambda: tone(1800, 2400, 0.045, 'square', 0.1, 3),
    'power': lambda: seq(tone(880, 880, 0.05, 'square', 0.15, 1), tone(1320, 1320, 0.08, 'square', 0.15, 3)),
    'death': lambda: mix(tone(1400, 120, 0.45, 'square', 0.3, 2.5), noise(0.45, 0.25, 3, 4, 3)),
    'bomb': lambda: mix(tone(220, 40, 1.0, 'sine', 0.5, 2), noise(1.0, 0.35, 3, 5, 8)),
    'spell': lambda: seq(*[tone(f, f, 0.09, 'tri', 0.25, 1.5) for f in (523, 659, 784, 1046)], tone(1568, 1568, 0.3, 'tri', 0.25, 3)),
    'capture': lambda: seq(*[tone(f, f, 0.07, 'square', 0.16, 1.5) for f in (784, 988, 1175, 1568, 1976)]),
    'timeout': lambda: tone(1000, 1000, 0.06, 'square', 0.18, 2),
    'boss_die': lambda: mix(noise(1.4, 0.4, 2.5, 6, 4), tone(300, 30, 1.4, 'square', 0.25, 2)),
    'boss_hit_low': lambda: noise(0.04, 0.2, 5, 7, 2),
}


def write_ogg(samples, path):
    tmp = tempfile.NamedTemporaryFile(suffix='.wav', delete=False)
    tmp.close()
    data = (np.clip(samples, -1, 1) * 32767).astype('<i2')
    with wave.open(tmp.name, 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(data.tobytes())
    # el vorbis nativo de este ffmpeg solo hace estereo
    subprocess.run([FFMPEG, '-y', '-hide_banner', '-loglevel', 'error', '-i', tmp.name, '-ac', '2',
                    '-c:a', 'vorbis', '-strict', '-2', '-b:a', '96k', path], check=True)
    os.remove(tmp.name)


def build_sounds(written):
    folder = os.path.join(SHARED, 'sounds', 'danmaku')
    os.makedirs(folder, exist_ok=True)
    for name, fn in SOUNDS.items():
        path = os.path.join(folder, name + '.ogg')
        # los de Touhou 10 (tools/ports/touhou_sfx.py) mandan: los sintetizados solo cubren lo que falte
        if os.path.exists(path):
            continue
        write_ogg(fn(), path)
        written.append(path)


# ------------------------------------------------------------------------------------------------- main
def main():
    written = []
    build_bullets()
    build_player_bits()
    build_enemies()
    build_tod_enemies()
    build_bosses()
    out_dir = os.path.join(SHARED, 'images', 'danmaku')
    os.makedirs(out_dir, exist_ok=True)
    sheet, xml = pack(list(frames))
    sheet.save(os.path.join(out_dir, 'sprites.png'))
    with open(os.path.join(out_dir, 'sprites.xml'), 'w', encoding='utf-8', newline='\n') as f:
        f.write(xml)
    written += [os.path.join(out_dir, 'sprites.png'), os.path.join(out_dir, 'sprites.xml')]
    print('atlas: %d fotogramas, %dx%d' % (len(frames), sheet.width, sheet.height))

    build_menu_button(written)
    build_sounds(written)

    for build in BUILDS:
        if not os.path.isdir(build):
            continue
        for path in written:
            rel = os.path.relpath(path, SHARED if path.startswith(SHARED) else BASE)
            dst = os.path.join(build, rel)
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            shutil.copyfile(path, dst)
        print('->', build)
    print('%d archivos' % len(written))


if __name__ == '__main__':
    main()
