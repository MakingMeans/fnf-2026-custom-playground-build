"""Arte de la portada y del menu principal (images/nightmenu/): los kanjis del titulo, el anillo de la luna y las visiones del menu.

Uso:  python tools/build_menu_art.py [capa ...]              el anillo y los kanjis (ring, kanji0...), o solo esos
      python tools/build_menu_art.py --visions [vision ...]  las vistas previas del menu, o solo esas

Las capas las dibuja tools/menu_art/art.html en Edge sin ventana (los kanjis llevan KaiTi, que viene con Windows; por eso van ya
dibujados). Las visiones son capturas del propio juego a 1280x720 (en SHOTS, local, con el nombre de la vision; VISIONS dice que trozo
se usa), recortadas en un circulo de 400 px que cabe justo dentro del anillo del menu. Lo que cambia se copia a las builds que existan.
"""
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
import xml.etree.ElementTree as ET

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
    'exit1': (237, 237, 474), 'exit2': (237, 237, 474),  # no son capturas: las pinta way_out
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


def frames(name):
    """Los dibujos sueltos de un atlas de images/ (platform/things...), por su nombre."""
    base = os.path.join(ROOT, 'assets', 'shared', 'images', *name.split('/'))
    im = Image.open(base + '.png').convert('RGBA')
    out = {}
    for t in ET.parse(base + '.xml').getroot().iter('SubTexture'):
        x, y, w, h = (int(t.get(k)) for k in ('x', 'y', 'width', 'height'))
        out[t.get('name')] = im.crop((x, y, x + w, y + h))
    return out


def pick(atlas, start):
    return next(im for name, im in atlas.items() if name.startswith(start))


def shine(im, box, color, blur, much):
    """Un resplandor en esa caja, sobre lo que ya hay."""
    glow = Image.new('RGB', im.size)
    ImageDraw.Draw(glow).ellipse(box, fill=tuple(int(c * much) for c in color))
    return ImageChops.screen(im.convert('RGB'), glow.filter(ImageFilter.GaussianBlur(blur))).convert('RGBA')


def way_out(hers):
    """La salida: BF llega de noche a la puerta del final de un nivel de plataformas y, cuando Raymond ya se ha presentado (`hers`), ella espera dentro.
    Es la maqueta A del 29/12/2026, elegida por el usuario. Todo son dibujos del juego (images/platform), a su tamano y ampliados al triple."""
    size, ground = 158, 116
    platform = os.path.join(ROOT, 'assets', 'shared', 'images', 'platform')
    im = Image.new('RGBA', (size, size))
    im.alpha_composite(Image.open(os.path.join(platform, 'backs', 'w1_sky.png')).convert('RGBA').crop((120, 40, 120 + size, 40 + size)))
    im.alpha_composite(Image.open(os.path.join(platform, 'backs', 'w1.png')).convert('RGBA').crop((60, 0, 60 + size, 147)), (0, ground - 88))
    things, plants = frames('platform/things'), frames('platform/plants')
    bush = pick(plants, 'w1_mid')
    dark = Image.blend(bush, Image.new('RGBA', bush.size, (8, 30, 60, 255)), 0.35)
    dark.putalpha(bush.getchannel('A'))
    im.alpha_composite(dark.crop((34, 0) + dark.size), (0, ground - 56))
    tiles = Image.open(os.path.join(platform, 'w1.png')).convert('RGBA')
    for x in range(-4, size, 16):
        for y in range(ground, size, 16):
            row = 0 if y == ground else 16
            im.alpha_composite(tiles.crop((16 + max(0, -x), row, 32, row + 16)), (max(0, x), y))
    # la puerta, abierta: la luz sale por ella y por el suelo
    door = pick(things, 'door_cataclysm')
    dx, dy = 84, ground - door.height
    im = shine(im, (dx - 26, dy - 18, dx + door.width + 26, ground + 12), (255, 196, 110), 13, 0.75)
    im.alpha_composite(door, (dx, dy))
    draw = ImageDraw.Draw(im)
    draw.rectangle((dx + 9, dy + 5, dx + 22, ground - 1), fill=(255, 244, 206))
    draw.rectangle((dx + 11, dy + 3, dx + 20, dy + 5), fill=(255, 244, 206))
    for x in (dx + 8, dx + 23): draw.rectangle((x, dy + 5, x, ground - 1), fill=(96, 0, 0))
    light = Image.new('RGBA', im.size)
    ImageDraw.Draw(light).polygon(((dx + 9, ground), (dx + 22, ground), (dx + 40, ground + 13), (dx - 10, ground + 13)), fill=(255, 226, 150, 96))
    im.alpha_composite(light)
    for i, x in enumerate((dx - 15, dx + door.width + 1)):
        torch = pick(things, 'torch000%d' % i)
        im = shine(im, (x - 6, dy + 2, x + torch.width + 6, dy + 26), (255, 110, 30), 7, 0.7)
        im.alpha_composite(torch, (x, dy + 6))
    im.alpha_composite(pick(plants, 'w1_small'), (6, ground - 15))
    if hers:
        her = pick(frames('platform/raymond'), 'front')
        im.alpha_composite(her, (dx + 8, ground - her.height))
    bf = pick(frames('platform/bf'), 'MarioRight')
    im.alpha_composite(bf, (48, ground - bf.height))
    return im.resize((size * 3, size * 3), Image.NEAREST)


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
