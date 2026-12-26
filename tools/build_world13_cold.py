"""W13 antes del incendio (docs/specs/map-events.md, evento `fire`; lamina A de .claude/star-gamble/maquetas/01_w13.png, elegida por el usuario el 25/12/2026):
la lava fria, las hogueras apagadas y el castillo sin luz. El suelo sale entero en una lamina (`ground.png`) que se pone encima del de siempre, y el fuego la va
borrando. **Si se cambia el suelo de W13 en el editor, hay que volver a pasar este script.**

    python tools/build_world13_cold.py
"""
import json
import os
import xml.etree.ElementTree as ET
from PIL import Image


ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHARED = os.path.join(ROOT, 'assets', 'shared')
MAPS = os.path.join(SHARED, 'images', 'overworld')
COLD = os.path.join(MAPS, 'world13_cold')
LAVA = {'E83000': '2C2230', 'FF6838': '443444', 'F44818': '382A3A', 'D02000': '241C28', 'E84810': '382A3A', 'FF7040': '5C4850', 'F04818': '443440',
        'FFB890': '6C5860', 'F06830': '4C3C48', 'C00000': '302030', 'E00000': '302030', 'F80000': '3C2C3C', 'F86800': '4C3C48', 'D80000': '2C2030'}
WINDOWS = {'F8F848': '484058', 'F8F800': '484058', 'F8D800': '3C3450', 'F8F8A8': '504868'}
rgb = lambda text: tuple(int(text[i:i + 2], 16) for i in (0, 2, 4))


def swap(image, table):
    colors = {rgb(a): rgb(b) for a, b in table.items()}
    pixels = image.load()
    for y in range(image.height):
        for x in range(image.width):
            r, g, b, a = pixels[x, y]
            if a and (r, g, b) in colors: pixels[x, y] = colors[(r, g, b)] + (a,)
    return image


def copy(source, name, change):
    image = change(Image.open(os.path.join(MAPS, source + '.png')).convert('RGBA'))
    image.save(os.path.join(COLD, name + '.png'))
    with open(os.path.join(MAPS, source + '.xml'), encoding='utf-8') as file: xml = file.read()
    with open(os.path.join(COLD, name + '.xml'), 'w', encoding='utf-8', newline='\n') as file: file.write(xml)


def ground():
    """El fondo y los decorados del suelo, en su orden, con los colores de antes."""
    with open(os.path.join(SHARED, 'overworlds', 'world13.json'), encoding='utf-8') as file: world = json.load(file)
    atlases = {}

    def frame(image, name):
        if image not in atlases:
            sheet = swap(Image.open(os.path.join(SHARED, 'images', image + '.png')).convert('RGBA'), LAVA)
            if image.endswith('/fire'): out(sheet)
            atlases[image] = (sheet, ET.parse(os.path.join(SHARED, 'images', image + '.xml')).getroot())
        sheet, root = atlases[image]
        cut = next(item for item in root if item.get('name').startswith(name))
        x, y, w, h = (int(cut.get(key)) for key in ('x', 'y', 'width', 'height'))
        return sheet.crop((x, y, x + w, y + h))

    result = frame(world['bg'], world['bgAnim'])
    for item in world['sprites']:
        if item['front'] or item.get('depth') not in (None, 'ground') : continue
        piece = frame(item['image'], item['anim'])
        if item['flipX']: piece = piece.transpose(Image.FLIP_LEFT_RIGHT)
        if item['flipY']: piece = piece.transpose(Image.FLIP_TOP_BOTTOM)
        layer = Image.new('RGBA', result.size)
        layer.paste(piece, (item['x'], item['y']))
        result = Image.alpha_composite(result, layer)
    result.save(os.path.join(COLD, 'ground.png'))


def out(image):
    """Las hogueras: solo los lenos, quemados y frios, sin nada de naranja (el usuario, 25/12/2026)."""
    swap(image, {'FFC038': '40343A', 'FF7810': '382A30', 'E03810': '2C2026', 'B87858': '6C5C58', '683018': '483A3A'})
    pixels = image.load()
    for fy in range(0, image.height, 16):
        for fx in range(0, image.width, 16):
            for y in range(11):
                for x in range(16): pixels[fx + x, fy + y] = (0, 0, 0, 0)
    return image


if __name__ == '__main__':
    os.makedirs(COLD, exist_ok=True)
    ground()
    copy('nodes/smw_bowser_castle', 'smw_bowser_castle', lambda im: swap(im, dict(LAVA, **WINDOWS)))
    print('hecho')
