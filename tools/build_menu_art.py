"""Arte de la portada, el menu principal y los logros (images/nightmenu/), y las visiones del menu.

Uso:  python tools/build_menu_art.py [capa ...]              las capas (cielo, luna, cerezo, kanjis...), o solo esas
      python tools/build_menu_art.py --visions [vision ...]  las vistas previas del menu, o solo esas

Las capas las dibuja tools/menu_art/art.html en Edge sin ventana (los kanjis llevan KaiTi, que viene con Windows; por eso van ya
dibujados). Las visiones son capturas del propio juego a 1280x720 (en SHOTS, local, con el nombre de la vision; VISIONS dice que trozo
se usa), encajadas en 680x425 y con los bordes desvanecidos. Lo que cambia se copia a las builds que existan.
"""
import os
import re
import shutil
import subprocess
import sys
import tempfile

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'assets', 'shared', 'images', 'nightmenu')
PAGE = os.path.join(ROOT, 'tools', 'menu_art', 'art.html')
EDGE = r'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe'
SHOTS = os.path.join(ROOT, '.claude', 'maquetas-menus', 'visiones')
SIZE = (680, 425)

# vision -> (x, y, ancho) del trozo de su captura, <vision>.png; el alto sale de la proporcion
MAP = (305, 137, 670)
FIELD = (16, 34, 640)
VISIONS = {
    'world1': MAP, 'world12': MAP, 'world4': MAP, 'world9': MAP, 'world8': MAP,  # -overworld <mundo>
    'song1': (190, 205, 640), 'song2': (150, 60, 800), 'song3': (130, 62, 780), 'song4': (250, 30, 750),  # hakurei-ii, thermal-shock, prey, yararara
    'codes': (0, 140, 928),
    'extras1': FIELD, 'extras2': FIELD, 'extras3': FIELD,  # -danmaku maestro / metronome / crystal, con -dm-bot -dm-god
    'achievements': (400, 60, 840), 'mods': (0, 0, 1152), 'credits': (110, 40, 900), 'options': (60, 20, 1120),
}


def layers():
    with open(PAGE, encoding='utf-8') as f:
        block = re.search(r'const LAYERS = \{(.*?)\};', f.read(), re.S).group(1)
    return {n: (int(w), int(h)) for n, w, h in re.findall(r'(\w+): \[(\d+), (\d+)\]', block)}


def bake(name, size):
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as tmp:
        shot = os.path.join(tmp, 'layer.png')
        subprocess.run([EDGE, '--headless=new', '--disable-gpu', '--hide-scrollbars', '--no-first-run', '--allow-file-access-from-files',
                        '--user-data-dir=' + os.path.join(tmp, 'p'), '--window-size=%d,%d' % size, '--force-device-scale-factor=1',
                        '--default-background-color=00000000', '--virtual-time-budget=4000', '--screenshot=' + shot,
                        'file:///' + PAGE.replace('\\', '/') + '#' + name], capture_output=True, timeout=90)
        im = Image.open(shot).convert('RGBA').crop((0, 0) + size)
    if im.getchannel('A').getextrema()[0] == 255:
        im = im.convert('RGB')  # sin transparencia (el cielo)
    return im


def vision(path, crop):
    im = Image.open(path).convert('RGB')
    x, y, w = crop
    im = im.crop((x, y, x + w, y + round(w * SIZE[1] / SIZE[0]))).resize(SIZE, Image.LANCZOS if w > SIZE[0] else Image.BICUBIC)
    # un halo suave sobre lo claro, como en un sueno
    im = Image.blend(im, ImageChops.screen(im, im.filter(ImageFilter.GaussianBlur(9))), 0.34)
    # borde desvanecido: un rectangulo redondeado muy difuminado, sin llegar nunca al canto
    mask = Image.new('L', SIZE, 0)
    ImageDraw.Draw(mask).rounded_rectangle((62, 56, SIZE[0] - 62, SIZE[1] - 56), 90, fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(26))
    edge = Image.new('L', SIZE, 0)
    ImageDraw.Draw(edge).rectangle((12, 12, SIZE[0] - 12, SIZE[1] - 12), fill=255)
    im.putalpha(ImageChops.multiply(mask, edge.filter(ImageFilter.GaussianBlur(5))))
    return im


def save(im, name):
    path = os.path.join(OUT, name + '.png')
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path, optimize=True)
    for build in ('debug', 'release'):
        images = os.path.join(ROOT, 'export', build, 'windows', 'bin', 'assets', 'shared', 'images')
        if os.path.isdir(images):
            dest = os.path.join(images, 'nightmenu', name + '.png')
            os.makedirs(os.path.dirname(dest), exist_ok=True)
            shutil.copyfile(path, dest)
    print('%-18s %s %d KB' % (name, im.size, os.path.getsize(path) // 1024))


def main(args):
    if args and args[0] == '--visions':
        for name in args[1:] or VISIONS:
            save(vision(os.path.join(SHOTS, name + '.png'), VISIONS[name]), 'visions/' + name)
        return
    for name, size in layers().items():
        if not args or name in args:
            save(bake(name, size), name)


if __name__ == '__main__':
    main(sys.argv[1:])
