#!/usr/bin/env python3
"""Portadas del Freeplay de las canciones de Mew4Mew, Too Slow y Hellbent: el rival (primer fotograma de reposo de su
atlas portado) sobre un recorte de su escenario; la portada del grupo Mew4Mew, el logo del mod sobre su colegio.

uso: python -I tools/build_covers_lote_2312.py"""
import os
import shutil
import sys
import xml.etree.ElementTree as ET

from PIL import Image, ImageEnhance, ImageFilter

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(REPO, 'tools'))
from mods_root import mod_dir  # noqa: E402

Image.MAX_IMAGE_PIXELS = None
MOD = os.path.join(mod_dir('mew-mew'), 'content', 'Mew-Mew', 'images')
IMAGES = os.path.join(REPO, 'assets', 'base_game', 'shared', 'images')
OUT = os.path.join(REPO, 'assets', 'shared', 'images', 'freeplay')


def load(path):
    return Image.open(path).convert('RGBA')


def square(im, size, cx=0.5, cy=0.5, zoom=1.0):
    side = int(min(im.size) / zoom)
    x = int(max(0, min(im.width - side, im.width * cx - side / 2)))
    y = int(max(0, min(im.height - side, im.height * cy - side / 2)))
    return im.crop((x, y, x + side, y + side)).resize((size, size), Image.LANCZOS)


def frame(atlas, prefix):
    base = os.path.join(IMAGES, atlas)
    sheet = load(base + '.png')
    for sub in ET.parse(base + '.xml').getroot():
        if sub.get('name').startswith(prefix):
            x, y, w, h = (int(sub.get(k)) for k in ('x', 'y', 'width', 'height'))
            if sub.get('rotated') == 'true':
                return sheet.crop((x, y, x + h, y + w)).rotate(90, expand=True)
            return sheet.crop((x, y, x + w, y + h))
    raise SystemExit('sin fotograma %s en %s' % (prefix, atlas))


def portrait(background, atlas, prefix, height=1.02):
    bg = background.filter(ImageFilter.GaussianBlur(2))
    bg = ImageEnhance.Brightness(bg).enhance(0.9)
    char = frame(atlas, prefix)
    char = char.crop(char.getbbox())
    scale = 300 * height / char.height
    if char.width * scale > 330:
        scale = 330 / char.width
    char = char.resize((int(char.width * scale), int(char.height * scale)), Image.LANCZOS)
    y = max(10, 300 - char.height) if char.height < 290 else 10
    layer = Image.new('RGBA', (300, 300))
    layer.paste(char, ((300 - char.width) // 2, y), char)
    bg.alpha_composite(layer)
    return bg


def save(im, *parts):
    path = os.path.join(OUT, *parts)
    im.convert('RGB').save(path)
    for build in ('debug', 'release'):
        folder = os.path.join(REPO, 'export', build, 'windows', 'bin', 'assets', 'shared', 'images', 'freeplay', *parts[:-1])
        if os.path.isdir(folder):
            shutil.copy2(path, os.path.join(folder, parts[-1]))
    print(path)


def main():
    songbg = os.path.join(MOD, 'ui', 'menus', 'freeplay', 'songBg')
    school = load(os.path.join(songbg, 'School.png'))
    cover = square(school, 400)
    logo = load(os.path.join(MOD, 'ui', 'menus', 'main', 'logo.png'))
    logo = logo.crop(logo.getbbox())
    logo.thumbnail((388, 300), Image.LANCZOS)
    cover.alpha_composite(logo, ((400 - logo.width) // 2, (400 - logo.height) // 2))
    save(cover, 'covers', 'mew_mew.png')

    save(portrait(square(load(os.path.join(songbg, 'Cutie.png')), 300), 'characters/mew-mew/mewmew', 'mewmew idle'),
         'songs', 'cutie-mew-mew-magic.png')
    save(portrait(square(school, 300), 'characters/mew-mew/pink', 'pink idle'), 'songs', 'mew-4-mew.png')
    night = load(os.path.join(MOD, 'Mew School', 'School Night.png'))
    save(portrait(square(night, 300, 0.33, 0.45, 1.3), 'characters/mew-mew/pink', 'pink idle'),
         'songs', 'mew-4-mew-(meaner-mix).png')
    slow = load(os.path.join(IMAGES, 'too-slow', 'stage', 'bg1.png'))
    sky = load(os.path.join(IMAGES, 'too-slow', 'stage', 'fondo.png'))
    sky.alpha_composite(slow.resize(sky.size))
    save(portrait(square(sky, 300), 'characters/too-slow/xeno', 'idle'), 'songs', 'too-slow.png')
    # Hellbent: su rival es un atlas de Animate, asi que su portada es un recorte de una captura sin HUD
    # (tools/run_songtest.ps1 -Song hellbent -WinShots 60 -Extra -nohud; cuadrado de 330 con centro en 624, 355)


if __name__ == '__main__':
    main()
