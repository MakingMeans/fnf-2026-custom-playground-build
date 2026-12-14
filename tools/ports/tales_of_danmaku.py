"""Fondos e interfaz del minijuego danmaku con el diseno de Touhou Tales of Danmaku (pedido del 05/12/2026).

Uso:  python tools/ports/tales_of_danmaku.py [--fields]   (--fields: solo los fondos de los campos y de las cartas)

Origen: https://github.com/NyuxRGB/Touhou-Tales-of-Danmaku (licencia MIT, (c) 2026 Nyux; sprites de Nyux). Las piezas
que se usan estan copiadas tal cual en art/tales_of_danmaku/ (con su LICENSE), asi que no hace falta el repositorio.
Fuentes: Sburbits (JewishDanny, OFL) y Press Start 2P (CodeMan38, OFL 1.1), con la licencia dentro del propio .ttf.

Escribe (y lo copia a las builds que existan):
  assets/shared/images/danmaku/frame.png            el fondo rojo del bosque de su HUD (menubg) a 640x360, con el hueco
                                                    del campo y su borde de 1 px #333
  assets/shared/images/danmaku/fields/<campo>.png   fondo del campo de cada castillo (320 de ancho, se repite en vertical)
  assets/shared/images/danmaku/spells/<campo>.png   fondo de las cartas de hechizo (gira en dos capas, como en ToD)
  assets/shared/images/danmaku/spell_vignette.png   vineta radial de las cartas (0 -> 0,4 de negro)
  assets/shared/images/danmaku/gems/life.png, bomb.png
  assets/fonts/sburbits.ttf, PressStart2P-Regular.ttf
  assets/shared/images/danmaku/effects/bosscharge, bosshurt, destruction.png    efectos del jefe
  assets/shared/sounds/danmaku/menu_pause, menu_move, menu_select, gameover, boss_charge.ogg   sonidos (menus, carga)
                                                    (con el ffmpeg de Krita)

Las balas de ToD (art/tales_of_danmaku/bullets/) las mete en el atlas tools/build_danmaku.py.

Cada castillo usa un fondo de ToD; los que no tienen uno a juego (nieve, desierto, cueva, fortaleza, lava, Bowser) van
recoloreados con un mapa de degradado sobre la luminancia. Necesita Pillow y numpy.
"""
import os
import shutil
import subprocess
import sys

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, 'art', 'tales_of_danmaku')
SHARED = os.path.join(ROOT, 'assets', 'shared')
OUT = os.path.join(SHARED, 'images', 'danmaku')
FONTS = os.path.join(ROOT, 'assets', 'fonts')
BUILDS = [os.path.join(ROOT, 'export', b, 'windows', 'bin', 'assets') for b in ('debug', 'release')]

FIELD_W, FIELD_H = 320, 352
BRIGHTNESS = 1.15  # brillo de un fondo recoloreado respecto al de su imagen de origen
FRAME_DIM = 0.42   # el bosque rojo del marco, oscurecido
FFMPEG = 'C:/Program Files/Krita (x64)/bin/ffmpeg.exe'
SFX = {'pause': 'menu_pause', 'highlight': 'menu_move', 'select': 'menu_select', 'gameover': 'gameover',
       'charge': 'boss_charge'}  # suyo -> nuestro
PF = (8, 4, 328, 356)  # campo dentro de la pantalla de 640x360 (x0, y0, x1, y1), como DanmakuState

# campo -> (fondo del escenario, degradado o None) y (fondo de las cartas, degradado o None).
# Un degradado son colores de oscuro a claro que sustituyen a la luminancia de la imagen.
FIELDS = {
    'island': (('stage2_lake', None), ('stage2_daiyousei_spellcard', [(0, 6, 14), (0, 70, 90), (60, 200, 220), (200, 250, 255)])),
    'forest': (('stage1_forest', None), ('stage1_spellcard', None)),
    'snow': (('stage2_lake', [(8, 14, 30), (60, 90, 130), (150, 185, 220), (235, 245, 255)]), ('stage2_cirno_spellcard', None)),
    'desert': (('stage3_bg', [(20, 12, 4), (95, 70, 35), (180, 145, 85), (240, 215, 150)]), ('stage3_meiling_spellcard', None)),
    'cave': (('stage1_forest', [(4, 4, 12), (30, 30, 58), (80, 80, 125), (150, 150, 200)]), ('stage3_mystia_spellcard', None)),
    'fortress': (('stage3_bg', [(8, 8, 12), (50, 50, 60), (105, 105, 120), (170, 170, 185)]),
                 ('stage1_spellcard', [(0, 0, 6), (40, 50, 80), (110, 130, 180), (210, 225, 255)])),
    'lava': (('stage3_bg', [(16, 0, 0), (100, 14, 6), (200, 70, 20), (255, 180, 60)]),
             ('stage3_meiling_spellcard', [(0, 0, 0), (110, 10, 0), (240, 90, 20), (255, 230, 120)])),
    'bowser': (('stage2_lake', [(10, 0, 4), (70, 6, 14), (150, 30, 30), (240, 120, 70)]),
               ('stage3_mystia_spellcard', [(0, 0, 0), (90, 0, 20), (220, 60, 50), (255, 210, 110)])),
    # W12, el camino de estrellas (07/12/2026): el morado de su cielo de noche
    'stars': (('stage2_lake', [(8, 6, 22), (46, 36, 92), (128, 108, 200), (236, 226, 255)]),
              ('stage2_cirno_spellcard', [(4, 2, 14), (60, 40, 120), (170, 140, 230), (255, 240, 200)])),
}


def load(name):
    return Image.open(os.path.join(SRC, 'backgrounds', name + '.png')).convert('RGBA')


def gradient_map(img, stops):
    """Sustituye cada color por el del degradado segun su luminancia (estirada al rango de la imagen)."""
    a = np.asarray(img).astype(np.float32)
    lum = a[..., 0] * 0.299 + a[..., 1] * 0.587 + a[..., 2] * 0.114
    lo, hi = np.percentile(lum, 1), np.percentile(lum, 99.5)
    t = np.clip((lum - lo) / max(1.0, hi - lo), 0, 1) * (len(stops) - 1)
    i = np.minimum(t.astype(np.int32), len(stops) - 2)
    f = (t - i)[..., None]
    pal = np.array(stops, dtype=np.float32)
    rgb = pal[i] * (1 - f) + pal[i + 1] * f
    # el mismo brillo medio que la imagen de origen (los fondos de ToD son oscuros para que se lean las balas)
    new_lum = rgb[..., 0] * 0.299 + rgb[..., 1] * 0.587 + rgb[..., 2] * 0.114
    rgb = np.clip(rgb * (lum.mean() * BRIGHTNESS / max(1.0, new_lum.mean())), 0, 255)
    out = np.dstack([rgb, a[..., 3:4]])
    return Image.fromarray(np.round(out).astype(np.uint8), 'RGBA')


def fit_width(img):
    """Al ancho del campo: los de 256 se completan con sus propias columnas del otro lado (se repiten sin costura en
    horizontal) y los mas anchos se recortan por el centro."""
    a = np.asarray(img)
    w = a.shape[1]
    if w >= FIELD_W:
        x0 = (w - FIELD_W) // 2
        return Image.fromarray(a[:, x0:x0 + FIELD_W].copy(), 'RGBA')
    pad = FIELD_W - w
    cols = np.arange(-(pad // 2), w + pad - pad // 2) % w
    return Image.fromarray(a[:, cols].copy(), 'RGBA')


def build_frame():
    """menubg (320x180) a x2 con el hueco del campo transparente y su borde de 1 px #333 (game.css de ToD)."""
    bg = Image.open(os.path.join(SRC, 'ui', 'menubg.png')).convert('RGBA').resize((640, 360), Image.NEAREST)
    a = np.asarray(bg).copy()
    a[..., :3] = np.round(a[..., :3] * FRAME_DIM).astype(np.uint8)  # oscuro como en sus capturas: el texto se lee
    x0, y0, x1, y1 = PF
    a[y0 - 1:y1 + 1, x0 - 1:x1 + 1] = (51, 51, 51, 255)
    a[y0:y1, x0:x1] = (0, 0, 0, 0)
    return Image.fromarray(a, 'RGBA')


def build_vignette():
    """La vineta de SpellcardBackground.ts: radial de size*0.08 a size*0.52 (size = diagonal * 1.15), hasta 0,4."""
    size = np.hypot(FIELD_W, FIELD_H) * 1.15
    y, x = np.mgrid[0:FIELD_H, 0:FIELD_W].astype(np.float32)
    d = np.hypot(x + 0.5 - FIELD_W / 2, y + 0.5 - FIELD_H / 2)
    t = np.clip((d - size * 0.08) / (size * 0.52 - size * 0.08), 0, 1)
    out = np.zeros((FIELD_H, FIELD_W, 4), np.uint8)
    out[..., 3] = np.round(t * 0.4 * 255).astype(np.uint8)
    return Image.fromarray(out, 'RGBA')


def main(only_fields=False):
    written = []

    def save(img, *rel):
        path = os.path.join(OUT, *rel)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        img.save(path)
        written.append(path)

    if not only_fields:
        save(build_frame(), 'frame.png')
        save(build_vignette(), 'spell_vignette.png')
    for field, ((stage, stage_grad), (spell, spell_grad)) in FIELDS.items():
        img = load(stage)
        if stage_grad:
            img = gradient_map(img, stage_grad)
        save(fit_width(img), 'fields', field + '.png')
        img = load(spell)
        if spell_grad:
            img = gradient_map(img, spell_grad)
        save(img, 'spells', field + '.png')
    if only_fields:
        copy_to_builds(written)
        return
    # efectos del jefe (hojas en fila): carga al entrar y al declarar carta, golpe al acabar un ataque, explosion final
    for effect in ('bosscharge', 'bosshurt', 'destruction'):
        save(Image.open(os.path.join(SRC, 'effects', effect + '.png')).convert('RGBA'), 'effects', effect + '.png')
    for gem, name in (('lifegem', 'life'), ('bombgem', 'bomb')):
        save(Image.open(os.path.join(SRC, 'ui', gem + '.png')).convert('RGBA'), 'gems', name + '.png')

    os.makedirs(FONTS, exist_ok=True)
    for font in ('sburbits.ttf', 'PressStart2P-Regular.ttf'):
        dst = os.path.join(FONTS, font)
        shutil.copyfile(os.path.join(SRC, 'fonts', font), dst)
        written.append(dst)

    sounds = os.path.join(ROOT, 'assets', 'shared', 'sounds', 'danmaku')
    os.makedirs(sounds, exist_ok=True)
    for src, dst in SFX.items():
        path = os.path.join(sounds, dst + '.ogg')
        # el vorbis nativo de este ffmpeg solo hace estereo
        subprocess.run([FFMPEG, '-y', '-loglevel', 'error', '-i', os.path.join(SRC, 'sfx', src + '.wav'), '-ac', '2',
                        '-c:a', 'vorbis', '-strict', '-2', '-b:a', '96k', path], check=True)
        written.append(path)
    copy_to_builds(written)


def copy_to_builds(written):
    for build in BUILDS:
        if not os.path.isdir(build):
            continue
        for path in written:
            dst = os.path.join(build, os.path.relpath(path, os.path.join(ROOT, 'assets')))
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            shutil.copyfile(path, dst)
        print('->', build)
    print('%d archivos' % len(written))


if __name__ == '__main__':
    main('--fields' in sys.argv[1:])
