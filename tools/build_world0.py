"""Genera el mundo principal (`world0`, W0): el hub de Mario's Madness (su mundo 0: assets/images/warpzone/0
del mod) con las 10 tuberias grises, una a cada mundo (W1-W10).

Uso:  python tools/build_world0.py [vista_previa.png] [--dry-run] [--force]
Necesita Pillow, numpy y scipy. Si world0.json se ha guardado desde el editor, no lo sobrescribe salvo con
--force (igual que build_world1.py).

Escribe:
  assets/shared/overworlds/world0.json
  assets/shared/images/overworld/world0/tiles.*           la meseta en tiles 8x8
  assets/shared/images/overworld/backgrounds/hub_water.*  el agua del hub en mosaico (4 fotogramas, como en el mod)
  assets/shared/music/overworld/world0.ogg                la del hub de MM (provisional; solo si falta)
y lo copia a las builds que existan (export/*/...).

Diseno (07/12/2026, plan del usuario): la meseta roja del hub de MM, la misma pieza alargada para que quepan
las 10 tuberias. El dibujo del mod (world.png, 256x249) solo trae el principio de la meseta (se corta por la
derecha, con un letrero a medias) y 4 tuberias torcidas dibujadas en el suelo: se borran y se ponen 10 nodos
`overworld/pipegray` (la tuberia gris del mod). Para alargarla se repite el tramo de las columnas 76-195 (tras
la 195 la 76 encaja sin costura), luego el de las 148-195 (para que el camino no quede pegado al borde de la
derecha, 07/12/2026) y se cierra por la derecha con el principio de la meseta en espejo (sin el
islote de la izquierda). Camino recto por el centro, como el de estrellas del mod, con un cruce sin dibujo
bajo cada tuberia; las tuberias, alternando arriba y abajo. Cada tuberia es la pareja de la gris de su mundo
y se abre cuando BF ha llegado a ese mundo por el camino normal (OverworldData.isWorldVisited).
"""
import json
import os
import shutil
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_world1 as w1  # noqa: E402  (atlas, formato del JSON y aspectos de los nodos)

ROOT = w1.ROOT
NAME = 'world0'
OUT = os.path.join(ROOT, 'assets', 'shared', 'overworlds', NAME + '.json')
OWN_DIR = os.path.join(w1.IMAGES, 'overworld', NAME)
MM0 = 'C:/Users/david/Downloads/QsychEngine2.0/QsychEngine2.0/mamami/assets/images/warpzone/0'
MM_MUSIC = 'C:/Users/david/Downloads/QsychEngine2.0/QsychEngine2.0/mamami/assets/music/warpzone/0.ogg'
WATER_KEY = 'overworld/backgrounds/hub_water'

T = 8
W, H = 432, 224  # algo mas de una pantalla de ancho (la camara se mueve un poco)

GROUND = (216, 136, 104)
# las 4 tuberias del dibujo y sus 2 brillos sueltos (x0, x1, y0, y1 en world.png, medidos): se borran
PIPES_DRAWN = [(170, 186, 79, 93), (114, 131, 89, 103), (169, 175, 93, 101), (72, 89, 124, 139),
               (195, 208, 132, 142), (57, 63, 141, 149)]
REPEAT = (76, 196)   # columnas que se repiten (tras la 195 la 76 encaja sin costura)
EXTRA = (148, 196)   # y un trozo mas (tras la 195 la 148 tambien encaja), para que la meseta pase de la ultima tuberia
CAP_FROM = 76        # el cierre de la derecha: columnas 76 -> 19 (el borde izquierdo de la meseta) en espejo
OFFSET = (-1, -8)    # donde va la esquina de world.png en el mapa: el islote, cortado en el dibujo, toca el borde

LANE = 111 + OFFSET[1]   # la fila del camino de estrellas del mod (y 103-119 en world.png)
PIPE_X0, PIPE_STEP = 74, 32   # centradas en la meseta (de x 20 a 418)
PIPE_DY = 22             # tuberias a esta distancia por encima y por debajo del camino
WORLDS = 10


# ------------------------------------------------------------------------------------------ arte
def mm_hub():
    """world.png del mod sin las tuberias dibujadas: (dibujo entero, solo la meseta grande)."""
    img = np.array(Image.open(os.path.join(MM0, 'world.png')).convert('RGBA')).astype(np.uint8)
    for x0, x1, y0, y1 in PIPES_DRAWN:
        img[y0 - 2:y1 + 3, x0 - 2:x1 + 3] = GROUND + (255,)
    labels, _ = ndimage.label(img[..., 3] > 0)
    body = img.copy()
    body[labels != labels[110, 100]] = 0
    return img, body


def terrain():
    """La meseta alargada, en un lienzo del tamano del mapa."""
    full, body = mm_hub()
    columns = [full[:, x] for x in range(REPEAT[1])]                  # el principio, con el islote
    columns += [body[:, x] for x in range(REPEAT[0], REPEAT[1])]     # el tramo repetido
    columns += [body[:, x] for x in range(EXTRA[0], EXTRA[1])]       # el trozo de mas
    columns += [body[:, x] for x in range(CAP_FROM, 18, -1)]          # el cierre, en espejo
    strip = np.stack(columns, axis=1)
    canvas = np.zeros((H, W, 4), dtype=np.uint8)
    ox, oy = OFFSET
    h, w = strip.shape[:2]
    y0, y1 = max(0, oy), min(H, oy + h)
    x0, x1 = max(0, ox), min(W, ox + w)
    canvas[y0:y1, x0:x1] = strip[y0 - oy:y1 - oy, x0 - ox:x1 - ox]
    return canvas


def clear_under(canvas, nodes, paths):
    """Quita los decorados del suelo (rocas, mesetas, matojos) que pisan las tuberias o los caminos: cada
    trozo distinto del suelo que toque esas zonas, si es pequeno (los bordes de la meseta son un trozo enorme
    y no se tocan). Las marcas sueltas del suelo (+) tambien son trozos, pero tan pequenos que se quedan."""
    zone = np.zeros((H, W), dtype=bool)
    by_id = {n['id']: n for n in nodes}
    for p in paths:
        a, b = by_id[p['a']], by_id[p['b']]
        x0, x1 = sorted((a['x'], b['x']))
        y0, y1 = sorted((a['y'], b['y']))
        zone[max(0, y0 - 6):y1 + 7, max(0, x0 - 6):x1 + 7] = True
    for n in nodes:
        if n['type'] == 'warp':
            zone[n['y'] - 13:n['y'] + 14, n['x'] - 13:n['x'] + 14] = True
    land = canvas[..., 3] > 0
    other = land & ~np.all(canvas[..., :3] == GROUND, axis=2)
    labels, count = ndimage.label(other)
    sizes = ndimage.sum(other, labels, range(1, count + 1))
    dark = other & (canvas[..., :3].max(axis=2) < 48)  # contornos y sombras negras
    near = ndimage.binary_dilation(zone, iterations=3)
    cleared = np.zeros((H, W), dtype=bool)
    for i in range(1, count + 1):
        if sizes[i - 1] >= 400:
            continue
        piece = labels == i
        if (piece & zone).any() and sizes[i - 1] > 6 or (piece & near & dark).any():
            cleared |= piece
    # un decorado son varios trozos (contorno, relleno, sombra; las rocas usan el color del suelo por dentro): se
    # quitan tambien los trozos pequenos a 1-2 px de lo quitado, para que no queden medias rocas; solo cerca de
    # las tuberias y los caminos (si no, se va comiendo los decorados de al lado)
    around = ndimage.binary_dilation(zone, iterations=10)
    for _ in range(3):
        touch = ndimage.binary_dilation(cleared, iterations=2) & ~cleared & other & around
        grow = [i for i in np.unique(labels[touch]) if i and sizes[i - 1] < 400]
        if not grow:
            break
        cleared |= np.isin(labels, grow)
    canvas[cleared] = GROUND + (255,)


def water_frames():
    """El agua del hub (water_hub del mod, 4 fotogramas) en un mosaico de 64x46: el dibujo se repite cada
    8 px de ancho y 23 de alto. Los fotogramas 1 y 3 vienen recortados (frameX): se ponen en su sitio."""
    sheet = Image.open(os.path.join(MM0, 'water_hub.png')).convert('RGBA')
    # (x, y, ancho, alto, frameX) de cada fotograma en water_hub.xml
    subs = [(0, 0, 256, 249, 0), (256, 0, 254, 249, -2), (0, 249, 256, 249, 0), (256, 249, 253, 249, -3)]
    frames = []
    for i, (x, y, w, h, fx) in enumerate(subs):
        full = Image.new('RGBA', (256, 249))
        full.paste(sheet.crop((x, y, x + w, y + h)), (-fx, 0))
        frames.append(('idle%04d' % i, full.crop((64, 23, 128, 69))))
    return frames


def slice_tiles(canvas):
    names, own, sprites = {}, {}, []
    for row in range(H // T):
        for col in range(W // T):
            tile = canvas[row * T:(row + 1) * T, col * T:(col + 1) * T]
            if not tile[:, :, 3].any():
                continue
            key = tile.tobytes()
            if key not in names:
                names[key] = 'hub_%04d' % len(names)
                own[names[key]] = Image.fromarray(tile.copy(), 'RGBA')
            sprites.append((col * T, row * T, names[key]))
    return sprites, own


# ------------------------------------------------------------------------------------------ grafo
def graph():
    nodes, paths = [], []
    for i in range(1, WORLDS + 1):
        x = PIPE_X0 + (i - 1) * PIPE_STEP
        up = i % 2 == 1  # la 1 arriba, la 2 abajo...
        nodes.append(w1.node('cruce-%d' % i, x, LANE, 'Warp Zone', kind='empty', look=w1.HIDDEN_LOOK, unlocked=True))
        nodes.append(w1.node('tuberia-%d' % i, x, LANE - PIPE_DY if up else LANE + PIPE_DY, 'World %d' % i,
                             kind='warp', look=w1.PIPE_GRAY_LOOK, world='world%d' % i))
        paths.append(w1.path('cruce-%d' % i, 'tuberia-%d' % i))
        if i > 1:
            paths.append(w1.path('cruce-%d' % (i - 1), 'cruce-%d' % i))
    return nodes, paths


# ------------------------------------------------------------------------------------------ salida
def preview(canvas, nodes, paths, out):
    water = dict(water_frames())['idle0000']
    img = Image.new('RGBA', (W, H))
    for y in range(0, H, water.height):
        for x in range(0, W, water.width):
            img.paste(water, (x, y))
    img.alpha_composite(Image.fromarray(canvas, 'RGBA'))
    by_id = {n['id']: n for n in nodes}
    px = img.load()
    for p in paths:  # la carretera, aproximada (la de verdad la pone el juego)
        a, b = by_id[p['a']], by_id[p['b']]
        for t in range(101):
            cx = a['x'] + (b['x'] - a['x']) * t / 100.0
            cy = a['y'] + (b['y'] - a['y']) * t / 100.0
            for dx in range(-3, 4):
                for dy in range(-3, 4):
                    x, y = int(cx + dx), int(cy + dy)
                    if 0 <= x < W and 0 <= y < H:
                        px[x, y] = (248, 232, 176, 255)
    for n in nodes:
        spr = w1.sparrow_frame(n['image'], n['anim']) if n['image'] else None
        if spr is not None:
            img.alpha_composite(spr, (int(n['x'] - spr.width / 2), int(n['y'] - spr.height / 2)))
    img.resize((W * 3, H * 3), Image.NEAREST).save(out)
    print('vista previa -> ' + out)


def edited_by_hand():
    if not os.path.exists(OUT):
        return False
    with open(OUT, encoding='utf-8') as f:
        text = f.read()
    try:
        return w1.world_json(json.loads(text)) != text
    except ValueError:
        return True


def main(args):
    dry = '--dry-run' in args
    files = [a for a in args if not a.startswith('--')]
    if not dry and '--force' not in args and edited_by_hand():
        raise SystemExit('world0.json se ha editado (en el editor o a mano): usa --force para sobrescribirlo.')

    canvas = terrain()
    nodes, paths = graph()
    clear_under(canvas, nodes, paths)
    tiles, own = slice_tiles(canvas)
    print('%d tiles (%d distintos)' % (len(tiles), len(own)))
    if files:
        preview(canvas, nodes, paths, files[0])
    if dry:
        return

    image_key = 'overworld/%s/' % NAME
    sprites = [{'image': image_key + 'tiles', 'anim': name, 'fps': 0, 'x': x, 'y': y, 'flipX': False, 'flipY': False,
                'scale': 1, 'alpha': 1, 'front': False} for x, y, name in tiles]
    world = {
        'displayName': 'Warp Zone',
        'bg': WATER_KEY, 'bgAnim': 'idle', 'bgFps': 4, 'bgTile': True,
        'music': 'overworld/' + NAME, 'zoom': 3, 'gridSize': 8, 'startNode': 'cruce-1',
        'player': 'overworld/overworld_bf', 'walkSpeed': 60,
        'nodes': nodes, 'sprites': sprites, 'paths': paths,
    }

    w1.write_atlas('tiles', sorted(own.items()), folder=OWN_DIR)
    w1.write_atlas('hub_water', water_frames(), per_row=2, folder=w1.BG_DIR)
    music = os.path.join(ROOT, 'assets', 'shared', 'music', 'overworld', NAME + '.ogg')
    if not os.path.exists(music):  # provisional: la del hub de MM, hasta que el usuario elija una de Touhou
        os.makedirs(os.path.dirname(music), exist_ok=True)
        shutil.copyfile(MM_MUSIC, music)
    text = w1.world_json(world)
    json.loads(text)
    with open(OUT, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text)
    print('-> ' + OUT)

    for kind in ('debug', 'release'):
        build = os.path.join(ROOT, 'export', kind, 'windows', 'bin', 'assets', 'shared')
        if not os.path.isdir(build):
            continue
        shutil.copyfile(OUT, os.path.join(build, 'overworlds', NAME + '.json'))
        build_own = os.path.join(build, 'images', 'overworld', NAME)
        if os.path.isdir(build_own):
            shutil.rmtree(build_own)
        shutil.copytree(OWN_DIR, build_own)
        for ext in ('png', 'xml'):
            shutil.copyfile(os.path.join(w1.BG_DIR, 'hub_water.' + ext), os.path.join(build, 'images', 'overworld', 'backgrounds', 'hub_water.' + ext))
        os.makedirs(os.path.join(build, 'music', 'overworld'), exist_ok=True)
        shutil.copyfile(music, os.path.join(build, 'music', 'overworld', NAME + '.ogg'))
        print('-> ' + build)


if __name__ == '__main__':
    main(sys.argv[1:])
