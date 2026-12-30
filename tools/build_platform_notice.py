"""El cartel de Cataclysm (el usuario, 29/12/2026): antes de los primeros bloques negros, dice que sin el interruptor negro no se pasa. Como la tabla de los controles
(images/platform/board.png: su marco y su verde), con dos patas, y dentro el interruptor negro, una flecha y su bloque, primero hueco y despues macizo.

    python -I tools/build_platform_notice.py

Deja assets/shared/images/platform/notice.png. Cuando sale y donde, en states/PlatformState.makeNotice.
"""
import os
import xml.etree.ElementTree as ET

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IMAGES = os.path.join(ROOT, 'assets', 'shared', 'images')
WIDE, HIGH, LEGS = 82, 50, 12
EDGE = 8  # el grueso del marco
WHITE, GREEN = (248, 248, 248, 255), (40, 96, 72, 255)
WOOD = ((0, 0, 0, 255), (120, 72, 32, 255), (88, 48, 24, 255), (0, 0, 0, 255))


def frame(sheet, name):
    path = os.path.join(IMAGES, 'cards', sheet)
    for one in ET.parse(path + '.xml').getroot():
        if one.get('name').startswith(name):
            x, y, w, h = (int(one.get(k)) for k in ('x', 'y', 'width', 'height'))
            return Image.open(path + '.png').convert('RGBA').crop((x, y, x + w, y + h))
    raise SystemExit('no esta ' + name)


def framed(board):
    """El marco de la tabla grande, a este tamano: las esquinas tal cual y los lados, recortados."""
    out = Image.new('RGBA', (WIDE, HIGH), GREEN)
    w, h = board.size
    out.paste(board.crop((EDGE, 0, WIDE - EDGE, EDGE)), (EDGE, 0))
    out.paste(board.crop((EDGE, h - EDGE, WIDE - EDGE, h)), (EDGE, HIGH - EDGE))
    out.paste(board.crop((0, EDGE, EDGE, HIGH - EDGE)), (0, EDGE))
    out.paste(board.crop((w - EDGE, EDGE, w, HIGH - EDGE)), (WIDE - EDGE, EDGE))
    for x, a in ((0, 0), (WIDE - EDGE, w - EDGE)):
        for y, b in ((0, 0), (HIGH - EDGE, h - EDGE)):
            out.paste(board.crop((a, b, a + EDGE, b + EDGE)), (x, y))
    return out


def arrow(d, x, y):
    d.rectangle((x, y - 1, x + 4, y), fill=WHITE)
    for k in range(3):
        d.line((x + 4 + k, y - 3 + k, x + 4 + k, y + 2 - k), fill=WHITE)


def main():
    out = Image.new('RGBA', (WIDE, HIGH + LEGS))
    for x in (14, WIDE - 18):
        for k, color in enumerate(WOOD):
            for y in range(HIGH - 2, HIGH + LEGS):
                out.putpixel((x + k, y), color)
    out.alpha_composite(framed(Image.open(os.path.join(IMAGES, 'platform', 'board.png')).convert('RGBA')))
    d = ImageDraw.Draw(out)
    button, empty, solid = frame('switch', 'black0'), frame('blocks', 'empty_black0'), frame('blocks', 'black0')
    middle = HIGH // 2
    print(button.size, empty.size, solid.size)
    out.alpha_composite(button, (EDGE + 2, middle - button.height // 2))
    arrow(d, EDGE + 2 + button.width + 3, middle)
    out.alpha_composite(solid, (WIDE - EDGE - 2 - solid.width, middle - solid.height // 2))
    out.save(os.path.join(IMAGES, 'platform', 'notice.png'))


main()
