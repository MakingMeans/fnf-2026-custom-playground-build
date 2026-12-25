"""Arte y datos de los eventos del mapa (source/objects/events/, docs/specs/map-events.md).

    python tools/build_map_events.py

Lee los mundos tal como estan (no los toca) y escribe:
  assets/shared/images/events/w8_props.png/.xml   los cinco decorados de W8 que se caen: la pieza, su reverso de carton y la hierba que los tapa
  assets/shared/data/overworld_events.json        donde estan los arboles de W7 y las estrellas del rotulo de Lost World
Los dos dibujos sueltos (teto_drill.png y femme_coin.png) y los ruidos de sounds/events/ vienen de las maquetas y no se regeneran.
Si se cambian de sitio los arboles de W7 o los decorados de W8 en el editor, se vuelve a ejecutar.
"""
import json
import os
import random
import xml.etree.ElementTree as ET

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHARED = os.path.join(ROOT, 'assets', 'shared')
IMAGES = os.path.join(SHARED, 'images')

# W8, en pixeles del mundo: palmera, arbol, arbol, palmera y arbol. Son casillas del terreno, no decorados sueltos.
PROPS = [(164, 18, 182, 34), (121, 38, 138, 56), (152, 38, 170, 56), (14, 7, 32, 25), (35, 44, 51, 61)]
GRASS = {(0, 192, 112), (0, 152, 88)}


def frames_of(key):
    """Los fotogramas de un atlas, cada uno en su lienzo; una imagen suelta, tal cual."""
    sheet = Image.open(os.path.join(IMAGES, key + '.png')).convert('RGBA')
    path = os.path.join(IMAGES, key + '.xml')
    if not os.path.exists(path):
        return {'': sheet}
    out = {}
    for sub in ET.parse(path).getroot():
        x, y, w, h = (int(sub.get(k)) for k in ('x', 'y', 'width', 'height'))
        canvas = Image.new('RGBA', (int(sub.get('frameWidth', w)), int(sub.get('frameHeight', h))))
        canvas.paste(sheet.crop((x, y, x + w, y + h)), (-int(sub.get('frameX', 0)), -int(sub.get('frameY', 0))))
        out[sub.get('name')] = canvas
    return out


def world(name):
    with open(os.path.join(SHARED, 'overworlds', name + '.json'), encoding='utf-8') as file:
        return json.load(file)


def terrain(name):
    """El suelo de un mundo a 1x, sin caminos ni nodos."""
    sprites = world(name)['sprites']
    canvas = Image.new('RGBA', (int(max(s['x'] for s in sprites)) + 48, int(max(s['y'] for s in sprites)) + 48))
    atlases = {}
    for s in sprites:
        frames = atlases.setdefault(s['image'], frames_of(s['image']))
        names = sorted(n for n in frames if n.startswith(s.get('anim') or ''))
        piece = frames[names[0]]
        if s.get('flipX'):
            piece = piece.transpose(Image.FLIP_LEFT_RIGHT)
        if s.get('flipY'):
            piece = piece.transpose(Image.FLIP_TOP_BOTTOM)
        x, y = round(s['x']), round(s['y'])
        canvas.alpha_composite(piece, (max(0, x), max(0, y)), (max(0, -x), max(0, -y)))
    return canvas


def trees():
    """Los arboles con cara de W7: la esquina de cada uno (los ojos van en x+6 y x+9, y+4)."""
    land = terrain('world7')
    face = land.crop((29, 20, 35, 27)).tobytes()
    return [[x - 5, y - 4] for y in range(land.height - 7) for x in range(land.width - 6)
            if land.crop((x, y, x + 6, y + 7)).tobytes() == face]


def stars():
    """Las casillas de 8x8 con estrella del rotulo LOST WORLD, desordenadas siempre igual."""
    sheet = frames_of('overworld/worldl/stars')
    first = sheet[sorted(sheet)[0]]
    found = [[x // 8, y // 8] for y in range(0, first.height, 8) for x in range(0, first.width, 8)
             if first.crop((x, y, x + 8, y + 8)).getchannel('A').getbbox()]
    random.Random(7).shuffle(found)
    return found


def drop_crumbs(piece):
    """Quita lo que entra en el recorte sin ser del decorado (trocitos del borde de la isla): solo queda lo que esta unido a lo mayor."""
    left = {(x, y) for y in range(piece.height) for x in range(piece.width) if piece.getpixel((x, y))[3]}
    groups = []
    while left:
        todo, group = [left.pop()], set()
        while todo:
            x, y = todo.pop()
            group.add((x, y))
            near = {(x + i, y + j) for i in (-1, 0, 1) for j in (-1, 0, 1)} & left
            left -= near
            todo += near
        groups.append(group)
    biggest = max(groups, key=len)
    for group in groups:
        if group is not biggest:
            for spot in group:
                piece.putpixel(spot, (0, 0, 0, 0))


def prop(land, rect):
    piece = land.crop(rect)
    px = piece.load()
    for y in range(piece.height):
        for x in range(piece.width):
            if px[x, y][:3] in GRASS:
                px[x, y] = (0, 0, 0, 0)
    drop_crumbs(piece)
    solid = piece.getchannel('A').point(lambda a: 255 if a else 0)
    grown = solid.filter(ImageFilter.MaxFilter(3))
    hole = Image.new('RGBA', piece.size)
    hole.paste(Image.new('RGBA', piece.size, (0, 192, 112, 255)), (0, 0), grown)
    edge = ImageChops.subtract(grown, grown.filter(ImageFilter.MinFilter(3)))
    back = Image.new('RGBA', piece.size)
    back.paste(Image.new('RGBA', piece.size, (208, 160, 96, 255)), (0, 0), grown)
    back.paste(Image.new('RGBA', piece.size, (88, 56, 24, 255)), (0, 0), edge)
    d = ImageDraw.Draw(back)
    w, h = back.size
    d.line((w // 2, 3, w // 2, h - 3), fill=(120, 80, 40, 255), width=2)
    d.line((4, h // 2, w - 4, h // 2), fill=(120, 80, 40, 255), width=1)
    return piece, back, hole


def main():
    land = terrain('world8')
    pieces = []
    for i, rect in enumerate(PROPS):
        for name, piece in zip(('prop', 'back', 'hole'), prop(land, rect)):
            pieces.append(('%s%d' % (name, i), piece))
    sheet = Image.new('RGBA', (3 * 24, 5 * 24))
    lines = ['<?xml version="1.0" encoding="utf-8"?>', '<TextureAtlas imagePath="w8_props.png">']
    for i, (name, piece) in enumerate(pieces):
        x, y = i % 3 * 24, i // 3 * 24
        sheet.paste(piece, (x, y))
        lines.append('\t<SubTexture name="%s" x="%d" y="%d" width="%d" height="%d"/>' % (name, x, y, piece.width, piece.height))
    out = os.path.join(IMAGES, 'events')
    os.makedirs(out, exist_ok=True)
    sheet.save(os.path.join(out, 'w8_props.png'))
    with open(os.path.join(out, 'w8_props.xml'), 'w', encoding='utf-8', newline='\n') as file:
        file.write('\n'.join(lines + ['</TextureAtlas>', '']))

    data = {'trees': trees(), 'stars': stars(), 'props': [list(rect) for rect in PROPS]}
    with open(os.path.join(SHARED, 'data', 'overworld_events.json'), 'w', encoding='utf-8', newline='\n') as file:
        file.write('{\n' + ',\n'.join('\t"%s": %s' % (key, json.dumps(value)) for key, value in data.items()) + '\n}\n')
    print('%d arboles, %d estrellas, %d decorados' % (len(data['trees']), len(data['stars']), len(PROPS)))


if __name__ == '__main__':
    main()
