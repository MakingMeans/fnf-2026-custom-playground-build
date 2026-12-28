"""Las uniones que pidio el usuario la noche del 27/12/2026: W4 con W1X y W8 (tuberia naranja), Overhead y W9 en el Star Road y un camino por estrella.

Uso:  python tools/map_links.py [--a carpeta]     sin carpeta, sobre assets/ (a las builds llega al compilar: hay imagenes nuevas)
Es para una sola vez, y repetirlo no cambia nada: si W4 ya tiene su tuberia nueva, no toca nada. Los mundos llevan cambios a mano: nunca se regeneran.

- W4 crece 32 px por la izquierda (todo se corre 32 a la derecha): camino secreto de Crucify hasta la tuberia naranja, entre rocas.
- W1X: liana desde el puente de Overhead (secreta) a un islote plano con la estrella del Star Road; ese islote y el de hielo, 40 px mas abajo que antes;
  la isla morada, del rojo de las demas y con la tuberia naranja en vez de la estrella.
- W10: Dictator se queda sin su estrella y vuelve la tuberia de adorno. Su punta del Star Road es la de W9.
- Star Road: cada estrella abre solo el camino a su nodo (en el sentido del reloj); ganar el nodo abre el de la estrella siguiente.
"""
import os
import sys
import xml.etree.ElementTree as ET

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_world1 as w1  # noqa: E402
import star_road as sr  # noqa: E402
import world_kit as k  # noqa: E402

WORLDS = ('world1x', 'world4', 'world9', 'world10', 'worlds')
GROW = 32        # lo que crece W4
DOWN = 40        # lo que bajan los dos islotes de W1X
PIPE = {'image': 'overworld/nodes/smw_pipe_orange', 'anim': 'idle', 'animDone': '', 'fps': 0}
TERRAIN = os.path.join(k.ROOT, 'art', 'overworld_source', 'terrain')


def sprite(image, anim, x, y, **more):
    return dict({'image': image, 'anim': anim, 'fps': 0, 'x': x, 'y': y, 'flipX': False, 'flipY': False, 'scale': 1, 'alpha': 1, 'front': False}, **more)


def pipe(node_id, x, y, world, name, pair):
    return dict(sr.star(node_id, x, y, pair), **PIPE, world=world, name=name)


def frames_of(images, atlas):
    path = os.path.join(images, *atlas.split('/'))
    sheet, out = Image.open(path + '.png').convert('RGBA'), {}
    for s in ET.parse(path + '.xml').getroot().iter('SubTexture'):
        x, y, w, h = (int(s.get(v)) for v in ('x', 'y', 'width', 'height'))
        out[s.get('name')] = sheet.crop((x, y, x + w, y + h))
        out.setdefault(s.get('name')[:-4], out[s.get('name')])
    return out


def recolor(img, tones):
    out = Image.new('RGBA', img.size)
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = img.getpixel((x, y))
            tone = tones.get((r, g, b), (r, g, b)) if a else None
            if tone:
                out.putpixel((x, y), tone + (255,))
    return out


# ------------------------------------------------------------------------------------------------ W4
# las rocas de la zona nueva, por la esquina de arriba a la izquierda (el usuario: «llenarla de rocas»)
ROCKS = ((1, 57), (19, 60), (-7, 73), (10, 76), (2, 108), (20, 106), (37, 111), (-7, 124), (8, 121), (40, 128), (-6, 159), (10, 161), (28, 160), (45, 161))


def world4(data, src, out):
    tiles, at = 'overworld/world4/tiles', {(s['x'], s['y']): s for s in data['sprites']}
    column = {y: at[0, y]['anim'] for y in range(0, 168, 8) if (0, y) in at}
    for spot in ((8, 144), (16, 144), (8, 152), (16, 152)):  # la roca que tapaba el paso: ahora la pone el camino cerrado (`rocks`)
        at[spot]['anim'] = 't0004'
    grown = []
    for x in range(-GROW, 0, 8):
        for y, anim in column.items():
            if y in (128, 136):  # aqui el borde cortaba una roca: se completa
                anim = ('t0008' if y == 128 else 't0013') if x == -8 else 't0004'
            grown.append(sprite(tiles, anim, x, y))
    data['sprites'] = grown + data['sprites']
    for s in data['sprites']:
        s['x'] += GROW
    data['sprites'] += [sprite('overworld/world4/props', 'rock', x, y) for x, y in ROCKS]
    for n in data['nodes']:
        n['x'] += GROW
    for p in data['paths']:
        p['points'] = [[x + GROW, y] for x, y in p['points']]
    data['camera'] = [0, 0, 222 + GROW, 166]
    data['roads']['zones'][0]['x'] += GROW
    data['rocks']['skip'][0][0] += GROW
    x, y = sr.node(data, 'w4-4')['x'], sr.node(data, 'w4-4')['y']
    sr.secret_star(data, 'w4-4', pipe('tuberia-w1x-b', x - 48, y, 'world1x', 'Twilight Pass', 'tuberia-w4-b'), sr.road('w4-4', 'tuberia-w1x-b'))
    # la lava de debajo, del mismo ancho
    sheet, frames = Image.open(os.path.join(src, 'overworld', 'world4', 'bg.png')).convert('RGBA'), []
    for i, (fx, fy) in enumerate(((0, 0), (224, 0), (0, 168), (224, 168))):
        old = sheet.crop((fx, fy, fx + 224, fy + 168))
        new = Image.new('RGBA', (224 + GROW, 168))
        new.paste(old, (GROW, 0))
        new.paste(old.crop((0, 0, GROW, 168)), (0, 0))
        frames.append(('idle%04d' % i, new))
    return ('world4', 'bg', frames)


# ------------------------------------------------------------------------------------------------ W1X
RED = {(136, 104, 192): (184, 100, 100), (112, 80, 168): (148, 70, 72), (72, 56, 112): (112, 48, 52), (168, 144, 208): (56, 52, 56)}  # la isla morada
GREEN = {(0, 0, 0): None, (0, 192, 112): (184, 100, 100), (0, 152, 88): (148, 70, 72), (0, 112, 64): (112, 48, 52), (0, 88, 56): (84, 36, 40), (0, 88, 48): (84, 36, 40)}
VINE = {(136, 112, 184): (0, 192, 112), (112, 88, 160): (0, 152, 88), (88, 64, 136): (0, 112, 64), (48, 32, 72): (16, 40, 32)}
ICE = (88, 152, 160, 216)       # donde estaba el islote de hielo
PURPLE = (320, 48, 400, 128)


def flat_islet():
    """Un islote plano como el del interruptor de W8, de 32x40, en el rojo de W1X."""
    land = Image.open(os.path.join(TERRAIN, 'world8.png')).convert('RGBA')
    piece = lambda *box: recolor(land.crop(box), GREEN)  # noqa: E731
    left, right, flip = piece(8, 80, 24, 96), piece(40, 80, 56, 96), Image.FLIP_TOP_BOTTOM
    out = Image.new('RGBA', (32, 40))
    for img, x, y in ((left.transpose(flip), 0, 0), (right.transpose(flip), 16, 0), (piece(8, 24, 24, 32), 0, 16), (piece(40, 24, 56, 32), 16, 16), (left, 0, 24), (right, 16, 24)):
        out.paste(img, (x, y))
    return out


def world1x(data, src, out):
    tiles, atlas = 'overworld/world1x/tiles', 'overworld/world1x/islets'
    frames, names, inside = frames_of(src, tiles), {}, lambda s, b: b[0] <= s['x'] < b[2] and b[1] <= s['y'] < b[3]

    def name_of(img):
        return names.setdefault(img.tobytes(), ('i%04d' % len(names), img))[0]
    for s in data['sprites']:
        if s['image'] != tiles:
            continue
        if inside(s, ICE):
            s['y'] += DOWN
        elif inside(s, PURPLE):
            old = frames[s['anim']]
            new = recolor(old, RED)
            if new.tobytes() != old.tobytes():
                s['image'], s['anim'] = atlas, name_of(new)
    islet, x0, y0 = flat_islet(), 124, 90 + DOWN
    first = next(i for i, s in enumerate(data['sprites']) if s['image'] not in (tiles, atlas))
    data['sprites'][first:first] = [sprite(atlas, name_of(islet.crop((x, y, x + 8, y + 8))), x0 + x, y0 + y, depth='ground') for y in range(0, 40, 8) for x in range(0, 32, 8)]
    for s in data['sprites']:  # lo que habia en el agua donde ahora va algo
        spot = {(136, 118): (100, 168), (140, 226): (72, 206), (110, 236): (20, 236)}.get((s['x'], s['y']))
        if spot and s['image'] in ('overworld/props/smw_green', 'overworld/world1/fish'):
            s['x'], s['y'] = spot
    # Overhead: la liana y la estrella del Star Road
    sr.secret_star(data, 'x1-2', sr.star('estrella-ws', 140, 112 + DOWN, 'estrella-w1x'), sr.road('x1-2', 'estrella-ws'))
    data['roads']['vine'] = 'overworld/smw_vine_w1x'
    data['terrain'].setdefault('zones', []).append({'x': 128, 'y': 70, 'w': 24, 'h': 27 + DOWN, 'kind': 'vine'})
    # el hielo, mas abajo: a nado, rodeando
    sr.node(data, 'tuberia-w11')['y'] += DOWN
    y = 174 + DOWN
    next(p for p in data['paths'] if p['a'] == 'tuberia-w11').update(points=[list(map(float, q)) for q in k.rounded([(120, y), (164, y), (164, 174), (236, 174)], r=8)[1:-1]])
    for zone in list(data['roads']['zones']):
        if zone['color'] == 'B8B0E8':
            zone['y'] += DOWN
        elif zone['color'] == '483870':
            data['roads']['zones'].remove(zone)
    # la isla que era morada: por tuberia, desde W4
    old = sr.node(data, 'estrella-w12')
    data['nodes'][data['nodes'].index(old)] = pipe('tuberia-w4-b', old['x'], old['y'], 'world4', 'Paths of Ruin', 'tuberia-w1x-b')
    for p in data['paths']:
        for end in 'ab':
            if p[end] == 'estrella-w12':
                p[end] = 'tuberia-w4-b'
    vine = recolor(Image.open(os.path.join(src, 'overworld', 'smw_vine_w12.png')).convert('RGBA'), VINE)
    vine.save(os.path.join(out, 'overworld', 'smw_vine_w1x.png'))
    return ('world1x', 'islets', sorted(names.values()))


# ------------------------------------------------------------------------------------------------ W9, W10 y el Star Road
TIPS = {  # punta: (nodo, mundo, su pareja alli, el nodo del anillo al que lleva)
    (56, 56): ('estrella-w2x-b', 'world2x', 'estrella-ws-b', 'ws-1'), (136, 24): ('estrella-w1x', 'world1x', 'estrella-ws', 'ws-2'),
    (216, 56): ('estrella-w2x', 'world2x', 'estrella-ws', 'ws-3'), (216, 136): ('estrella-w12', 'world12', 'estrella-w1x', 'ws-4'),
    (56, 136): ('estrella-w9', 'world9', 'estrella-w13', 'ws-5')}


def world10(data):
    data['nodes'] = [n for n in data['nodes'] if n['id'] != 'estrella-ws']
    data['paths'] = [p for p in data['paths'] if p['b'] != 'estrella-ws']
    sr.node(data, 'w10-5')['secretUnlocks'].remove('estrella-ws')
    data['sprites'].append(sprite('overworld/world10/props', 'pipe', 112, 112))


def star_road(data):
    ring, new_id = [], {}
    for n in data['nodes']:
        spot = (n['x'], n['y'])
        if n['type'] == 'warp' and spot in TIPS:
            new_id[n['id']], world, n['pair'], level = TIPS[spot]
            n['world'], n['name'] = world, sr.load(world)['displayName'].split(' ', 1)[1]
            ring.append((new_id[n['id']], level))
    for n in data['nodes']:
        n['id'] = new_id.get(n['id'], n['id'])
    own = dict(ring)
    level_star = {level: star for star, level in ring}
    after = {'ws-1': 'ws-2', 'ws-2': 'ws-3', 'ws-3': 'ws-4', 'ws-4': 'ws-5', 'ws-5': 'ws-1'}
    for n in data['nodes']:
        if n['id'] in after:
            n['unlocks'] = [level_star[after[n['id']]]]
    for p in data['paths']:
        p['a'], p['b'] = new_id.get(p['a'], p['a']), new_id.get(p['b'], p['b'])
        star, level = (p['a'], p['b']) if p['a'] in own else (p['b'], p['a'])
        if star in own and own[star] != level:  # el camino que no es el suyo lo abre ganar ese nodo
            p['unlockedBy'] = level


def main(args):
    folder = args[args.index('--a') + 1] if '--a' in args else None
    place = folder or os.path.join(k.ROOT, 'assets', 'shared')
    data = {w: sr.load(w) for w in WORLDS}
    if sr.node(data['world4'], 'tuberia-w1x-b'):
        print('Ya estaba hecho')
        return
    src, out = k.IMAGES, os.path.join(place, 'images')
    os.makedirs(os.path.join(out, 'overworld'), exist_ok=True)
    atlases = [world4(data['world4'], src, out), world1x(data['world1x'], src, out)]
    world10(data['world10'])
    star_road(data['worlds'])
    for world, name, frames in atlases:
        w1.write_atlas(name, frames, per_row=2 if name == 'bg' else 16, folder=os.path.join(out, 'overworld', world))
    os.makedirs(os.path.join(place, 'overworlds'), exist_ok=True)
    for w, d in data.items():
        with open(os.path.join(place, 'overworlds', w + '.json'), 'w', encoding='utf-8', newline='\n') as f:
            f.write(w1.world_json(d))
    print('Hecho en ' + os.path.relpath(place, k.ROOT))


if __name__ == '__main__':
    main(sys.argv[1:])
