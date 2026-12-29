"""Los ataques de las secciones de alma (24/12/2026): junta en hojas los dibujos de Undertale de `art/soul_source/` y pasa sus sonidos a ogg.

    python tools/build_soul_art.py

Los dibujos y sonidos son de Undertale, del repositorio que paso el usuario (Giaxeri/Determination-Battle-Simulator, `assets/sprites` y `assets/sfx`).
Los patrones con que se usan son nuestros (states/stages/objects/SoulPhase). El hielo (`ice`) y el huevo (`egg`) los dibuja este guion.
Sale en `assets/shared/images/soul/` y `assets/shared/sounds/soul/`.
"""
import os
import subprocess
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FROM = os.path.join(ROOT, 'art', 'soul_source')
IMAGES = os.path.join(ROOT, 'assets', 'shared', 'images', 'soul')
SOUNDS = os.path.join(ROOT, 'assets', 'shared', 'sounds', 'soul')
FFMPEG = 'C:/Program Files/Krita (x64)/bin/ffmpeg.exe'


def sheet(name, parts, size):
    """Los dibujos en fila, cada uno centrado en su casilla."""
    out = Image.new('RGBA', (size[0] * len(parts), size[1]))
    for i, part in enumerate(parts):
        image = Image.open(os.path.join(FROM, part + '.png')).convert('RGBA')
        out.paste(image, (i * size[0] + (size[0] - image.width) // 2, (size[1] - image.height) // 2))
    out.save(os.path.join(IMAGES, name + '.png'), optimize=True)


def hearts():
    """Las almas: las cinco de Undertale y, desde el 29/12/2026 (Choma), las otras dos, que en el juego no salen: la roja con su color."""
    sheet('hearts', ['spr_heart_0', 'spr_heartblue_0', 'spr_heartgreen_0', 'spr_heartyellow_flip_0', 'spr_heartpurple_0', 'spr_heart_0', 'spr_heart_0'], (16, 16))
    path = os.path.join(IMAGES, 'hearts.png')
    out = Image.open(path).convert('RGBA')
    for i, color in ((5, (66, 252, 255)), (6, (252, 166, 0))):
        for x in range(i * 16, i * 16 + 16):
            for y in range(16):
                r, g, b, a = out.getpixel((x, y))
                if a:
                    out.putpixel((x, y), tuple(c * r // 255 for c in color) + (a,))
    out.save(path, optimize=True)


def ice():
    """Un carambano de 10x18, blanco (el juego le pone el color)."""
    out = Image.new('RGBA', (10, 18))
    d = ImageDraw.Draw(out)
    d.polygon([(4, 0), (5, 0), (9, 5), (9, 10), (5, 17), (4, 17), (0, 10), (0, 5)], fill=(255, 255, 255, 255))
    d.line([(4, 3), (2, 6), (2, 10), (4, 13)], fill=(150, 190, 215, 255))
    d.line([(6, 5), (7, 9)], fill=(205, 228, 240, 255))
    out.save(os.path.join(IMAGES, 'ice.png'), optimize=True)


def egg():
    out = Image.new('RGBA', (8, 10))
    d = ImageDraw.Draw(out)
    d.ellipse([0, 0, 7, 9], fill=(255, 255, 255, 255))
    d.line([(2, 6), (3, 7), (5, 7)], fill=(170, 170, 190, 255))
    out.save(os.path.join(IMAGES, 'egg.png'), optimize=True)


def main():
    os.makedirs(IMAGES, exist_ok=True)
    os.makedirs(SOUNDS, exist_ok=True)
    sheet('arrow', ['spr_bullet_test_l_0', 'spr_bullet_test_l_1', 'spr_bullet_testx_arrow_0'], (28, 24))
    sheet('fire', ['spr_firebullet_0', 'spr_firebullet_1'], (16, 16))
    sheet('blaster', ['spr_gasterblaster_%d' % i for i in range(6)], (43, 57))
    sheet('spider', ['spr_spiderbullet1_0'], (24, 24))
    sheet('croissant', ['spr_croissantl_0'], (24, 24))
    sheet('donut', ['spr_donutbullet_0'], (24, 24))
    hearts()
    ice()
    egg()
    for name in ('arrow', 'bell', 'impact', 'break1', 'squeak', 'vaporized'):
        subprocess.run([FFMPEG, '-y', '-loglevel', 'error', '-i', os.path.join(FROM, 'snd_%s.wav' % name), '-ac', '2',
                        '-c:a', 'vorbis', '-strict', '-2', '-q:a', '5', os.path.join(SOUNDS, name + '.ogg')], check=True)
    print('almas: dibujos y sonidos')


if __name__ == '__main__':
    main()
