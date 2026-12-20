"""Fondos e interfaz del minijuego danmaku con el diseno de Touhou Tales of Danmaku (pedido del 05/12/2026).

Uso:  python tools/ports/tales_of_danmaku.py

Origen: https://github.com/NyuxRGB/Touhou-Tales-of-Danmaku (licencia MIT, (c) 2026 Nyux; sprites de Nyux). Las piezas
que se usan estan copiadas tal cual en art/tales_of_danmaku/ (con su LICENSE), asi que no hace falta el repositorio.
Fuentes: Sburbits (JewishDanny, OFL) y Press Start 2P (CodeMan38, OFL 1.1), con la licencia dentro del propio .ttf.

Escribe (y lo copia a las builds que existan):
  assets/shared/images/danmaku/frame.png            el fondo rojo del bosque de su HUD (menubg) a 640x360, con el hueco
                                                    del campo y su borde de 1 px #333
  assets/shared/images/danmaku/spell_vignette.png   vineta radial de las cartas (0 -> 0,4 de negro)
  assets/shared/images/danmaku/gems/life.png, bomb.png
  assets/fonts/sburbits.ttf, PressStart2P-Regular.ttf
  assets/shared/images/danmaku/effects/bosscharge, bosshurt, destruction.png    efectos del jefe
  assets/shared/sounds/danmaku/menu_pause, menu_move, menu_select, gameover, boss_charge.ogg   sonidos (menus, carga)
                                                    (con el ffmpeg de Krita)

Lo demas (jugables, enemigos, balas, retratos y los fondos de cada nivel, con el color de su mundo) lo hace
tools/build_danmaku.py. Necesita Pillow y numpy.
"""
import os
import shutil
import subprocess

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, 'art', 'tales_of_danmaku')
SHARED = os.path.join(ROOT, 'assets', 'shared')
OUT = os.path.join(SHARED, 'images', 'danmaku')
FONTS = os.path.join(ROOT, 'assets', 'fonts')
BUILDS = [os.path.join(ROOT, 'export', b, 'windows', 'bin', 'assets') for b in ('debug', 'release')]

FIELD_W, FIELD_H = 320, 352
FRAME_DIM = 0.42   # el bosque rojo del marco, oscurecido
FFMPEG = 'C:/Program Files/Krita (x64)/bin/ffmpeg.exe'
SFX = {'pause': 'menu_pause', 'highlight': 'menu_move', 'select': 'menu_select', 'gameover': 'gameover',
       'charge': 'boss_charge'}  # suyo -> nuestro
PF = (8, 4, 328, 356)  # campo dentro de la pantalla de 640x360 (x0, y0, x1, y1), como DanmakuState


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


def main():
    written = []

    def save(img, *rel):
        path = os.path.join(OUT, *rel)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        img.save(path)
        written.append(path)

    save(build_frame(), 'frame.png')
    save(build_vignette(), 'spell_vignette.png')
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
    main()
