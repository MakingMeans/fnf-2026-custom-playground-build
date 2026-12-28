"""Arte de la portada y del menu principal (images/nightmenu/): los kanjis del titulo, el anillo de la luna y las visiones del menu.

Uso:  python tools/build_menu_art.py [capa ...]              el anillo y los kanjis (ring, kanji0...), o solo esos
      python tools/build_menu_art.py --visions [vision ...]  las vistas previas del menu, o solo esas

Las capas las dibuja tools/menu_art/art.html en Edge sin ventana (los kanjis llevan KaiTi, que viene con Windows; por eso van ya
dibujados). Las visiones son capturas del propio juego a 1280x720 (en SHOTS, local, con el nombre de la vision; VISIONS dice que trozo
se usa), recortadas en un circulo de 400 px que cabe justo dentro del anillo del menu. Lo que cambia se copia a las builds que existan.
"""
import os
import random
import re
import shutil
import subprocess
import sys
import tempfile
import time

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'assets', 'shared', 'images', 'nightmenu')
PAGE = os.path.join(ROOT, 'tools', 'menu_art', 'art.html')
EDGE = r'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe'
SHOTS = os.path.join(ROOT, '.claude', 'maquetas-menus', 'visiones')
SIZE = 400
MARGIN = 24  # alrededor del circulo: con la ondulacion (VisionShader), sin el se cortaria

# vision -> (x, y, diametro): el centro y lo ancho del circulo que se ensena de su captura, <vision>.png
VISIONS = {
    # -overworld <mundo>: donde empieza, el cruce, la cueva de Bowser, la vuelta y la luna
    'world1': (690, 340, 420), 'world1x': (640, 350, 400), 'world2x': (640, 350, 400), 'world3x': (640, 390, 400), 'world12': (700, 380, 440),
    'song1': (330, 340, 560), 'song2': (370, 340, 480), 'song3': (390, 350, 560), 'song4': (520, 360, 520),  # godrays, heatwave, chaos, zavodila
    'codes': (200, 425, 440),
    'extras1': (330, 380, 560), 'extras2': (400, 400, 500), 'extras3': (800, 320, 600),  # la carta de una jefa, la bomba de Reimu y Stage Select
    'platform1': (640, 400, 560), 'platform2': (640, 420, 560), 'platform3': (620, 420, 560),  # w1, chaos y uprising (tools/build_platform_previews.py)
    'achievements': (640, 216, 330), 'options': (385, 340, 500),
    'credits1': (760, 420, 560), 'credits2': (640, 474, 640), 'credits3': (440, 300, 480),  # los largos, los de Raymond y su carta
    'exit1': (640, 360, 560), 'exit2': (640, 360, 560),  # no son capturas: las pinta way_out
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
        # Edge (desde la 159) devuelve el control antes de guardarla
        size_before = -1
        for _ in range(120):
            now = os.path.getsize(shot) if os.path.exists(shot) else 0
            if now > 0 and now == size_before:
                break
            size_before = now
            time.sleep(0.25)
        im = Image.open(shot).convert('RGBA').crop((0, 0) + size)
    return im


def vision(path, circle):
    im = Image.open(path).convert('RGB')
    x, y, d = circle
    im = im.crop((x - d // 2, y - d // 2, x + d // 2, y + d // 2)).resize((SIZE, SIZE), Image.LANCZOS if d > SIZE else Image.BICUBIC)
    # un halo suave sobre lo claro, como en un sueno
    im = Image.blend(im, ImageChops.screen(im, im.filter(ImageFilter.GaussianBlur(9))), 0.34)
    # un circulo de borde desvanecido: cabe justo dentro del anillo del menu, sin tapar sus letras
    mask = Image.new('L', (SIZE, SIZE), 0)
    ImageDraw.Draw(mask).ellipse((7, 7, SIZE - 7, SIZE - 7), fill=255)
    im.putalpha(mask.filter(ImageFilter.GaussianBlur(7)))
    out = Image.new('RGBA', (SIZE + MARGIN * 2, SIZE + MARGIN * 2))
    out.paste(im, (MARGIN, MARGIN))
    return out


def way_out(hers):
    """La salida: una puerta abierta en un vacio de estrellas y, cuando Raymond ya se ha presentado (`hers`), ella en medio."""
    rnd = random.Random(12)
    im = Image.new('RGB', (1280, 720), (5, 3, 12))
    draw = ImageDraw.Draw(im)
    for _ in range(260):
        x, y, r, light = rnd.randrange(1280), rnd.randrange(720), rnd.choice((1, 1, 1, 2)), rnd.randrange(60, 210)
        draw.rectangle((x, y, x + r, y + r), fill=(light, light, min(255, light + 30)))
    glow = Image.new('RGB', im.size)
    lit = ImageDraw.Draw(glow)
    lit.rectangle((556, 176, 724, 520), fill=(255, 206, 150))
    lit.polygon(((556, 520), (724, 520), (860, 640), (420, 640)), fill=(110, 78, 60))
    im = ImageChops.screen(ImageChops.screen(im, glow.filter(ImageFilter.GaussianBlur(46))), glow.filter(ImageFilter.GaussianBlur(3)))
    draw = ImageDraw.Draw(im)
    draw.rectangle((546, 166, 734, 176), fill=(58, 40, 52))
    for x in (546, 724): draw.rectangle((x, 166, x + 10, 520), fill=(58, 40, 52))
    draw.polygon(((734, 166), (806, 126), (806, 566), (734, 520)), fill=(40, 26, 38), outline=(70, 48, 60))
    draw.ellipse((745, 338, 755, 350), fill=(214, 176, 96))
    if hers:
        her = Image.open(os.path.join(ROOT, 'assets', 'shared', 'images', 'raymond', 'shadow.png')).convert('RGBA').resize((340, 340), Image.LANCZOS)
        im.paste(her, (470, 206), her)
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
            if name.startswith('exit'): way_out(name == 'exit2').save(os.path.join(SHOTS, name + '.png'))
            save(vision(os.path.join(SHOTS, name + '.png'), VISIONS[name]), 'visions/' + name)
        return
    for name, size in layers().items():
        if not args or name in args:
            save(bake(name, size), name)


if __name__ == '__main__':
    main(sys.argv[1:])
