"""Genera el mundo 4 (W4), el bosque (`world4`; hasta el 07/12/2026 era el mundo 2, `world2`), segun el boceto del usuario (05/12/2026): el grafo y el arte del mapa.

Uso:  python tools/build_world4.py [vista_previa.png] [--dry-run] [--force]
Necesita Pillow y numpy. Con --dry-run solo hace la vista previa. Si world4.json se ha guardado desde el editor (o
tocado a mano), no lo sobrescribe salvo con --force (se perderian esos cambios): entonces se cambia el JSON a mano o
desde el editor.

Escribe:
  assets/shared/overworlds/world4.json         el mundo (nodos, caminos, el terreno como tiles y los arboles)
  assets/shared/images/overworld/world4/       tiles.* (el terreno troceado en 8x8)
  assets/shared/music/overworld/world4.ogg     solo si falta: la del mundo 2 de Mario's Madness (warpzone/2). La de
                                               verdad es de Touhou: la saca tools/ports/touhou_music.py
y lo copia a las builds que existan (export/*/...).

Estetica: la del mundo 2 de Mario's Madness (assets/images/warpzone/2/bg1.png de su mod): hierba verde clara con
matitas, bosque denso de arboles con ojos (los de la biblioteca de decorados: props/mm_forest y props/smw_forest) y un
lago azul con su orilla blanca. El terreno se dibuja por codigo con el metodo del mundo 1 (capas con su costa y
acantilado); el acantilado es el marron de SMW, que es el que reconoce OverworldTerrain para poner las escaleras solas.

Boceto (el bosque es una meseta grande; abajo hay mar, que separa este mundo del 1):
  - Se llega nadando desde la salida norte del mundo 1 (pasado Endless): por abajo a la izquierda, primero un nivel en
    un islote y, trepando por la escalera del acantilado, otro nivel; encima de este, la tuberia gris a W0 (abierta
    desde que se llega).
  - De ahi el camino va a la derecha y arriba hasta un nivel que se bifurca alrededor del lago: a la derecha y abajo,
    otro nivel que baja al cruce; abajo y a la derecha, otro nivel que llega al cruce. Las dos esquinas del anillo son
    redondas (revision del usuario del 07/12/2026: que no forme un cuadrado) y el cruce no se ve.
  - Del cruce: a la derecha el castillo final (torre con el cartel del 4; la estrella detras, arriba, va a W5) y
    abajo, por otra escalera, la tienda de Gaster (gaster_w4) en un islote; la abre w4-5.
  Canciones de relleno: los niveles de prueba tutorial1..5 (se terminan solos a los 3 s).
"""
import json
import math
import os
import shutil
import sys
import xml.etree.ElementTree as ET

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_world1 as w1  # noqa: E402  (atlas, mar, fotogramas de nodos y el formato del JSON)
import world_kit as k  # noqa: E402  (aspectos de nodo: tuberia gris, torre con cartel)

ROOT = w1.ROOT
NAME = 'world4'
OUT = os.path.join(ROOT, 'assets', 'shared', 'overworlds', NAME + '.json')
IMAGES = w1.IMAGES
OWN_DIR = os.path.join(IMAGES, 'overworld', NAME)
PROPS_DIR = os.path.join(IMAGES, 'overworld', 'props')
MM_MUSIC = 'C:/Users/david/Downloads/QsychEngine2.0/QsychEngine2.0/mamami/assets/music/warpzone/2.ogg'
MUSIC_OUT = os.path.join(ROOT, 'assets', 'shared', 'music', 'overworld', NAME + '.ogg')

T = 8
W, H = 416, 256  # mas que la ventana del mapa (222x166 a zoom 3): la camara sigue a BF

# ------------------------------------------------------------------------------------------ grafo
LEVEL_LOOK = dict(w1.LEVEL_LOOK)
LEVEL_MID_LOOK = dict(w1.LEVEL_MID_LOOK)
CASTLE_LOOK = k.smw_castle(4, 'l')  # el castillo final: torre de SMW con el cartel del 4
PIPE_GRAY_LOOK = dict(k.PIPE_GRAY)  # la tuberia gris al mundo principal (W0)
SHOP_LOOK = dict(w1.SHOP_LOOK)
STAR_LOOK = dict(w1.STAR_LOOK)
DOT_LOOK = dict(w1.DOT_LOOK)
HIDDEN_LOOK = dict(w1.HIDDEN_LOOK)

# las semanas de Freeplay de cada cancion (PlayState saca de ahi la carpeta y las dificultades)
# Canciones de relleno: los niveles de prueba (se terminan solos a los 3 s, ver data/tutorialN/quick-end.lua)
WEEKS = {'tutorial%d' % i: 'test_levels' for i in range(1, 6)}

# Posiciones (centro del nodo, en pixeles del mapa)
X_LEFT = 64              # la columna de la izquierda: tuberia, nivel 2, escalera, nivel 1 y la llegada
Y_PIPE, Y_LV2, Y_LV1 = 32, 96, 200
Y_TOP = 40               # la fila de arriba: nivel 3 y la curva hacia el 4
X_TURN = 128             # donde el camino del nivel 2 sube hacia la fila de arriba
X_LV3 = 176
X_CROSS = 288            # nivel 4, cruce y la escalera al islote
Y_LV4 = 88
Y_CROSS = 136            # nivel 5, cruce y castillo
X_LV5 = 232
X_CASTLE = 368
Y_STAR = 48
Y_ISLET = 220
R_RING = 24             # radio de las dos esquinas del anillo del lago (redondas, no en cuadrado)
Y_ARRIVAL = H + 48       # la salida hacia el mundo 1, fuera del mapa por abajo (a nado): BF ya no se ve al llegar


def node(node_id, x, y, name, kind='level', song='', look=None, unlocked=False, unlocks=None, world=''):
    data = {
        'id': node_id, 'x': x, 'y': y, 'type': kind,
        'image': '', 'anim': '', 'animDone': '', 'fps': 0,
        'name': name, 'song': song, 'week': WEEKS.get(song, '') if kind == 'level' else '', 'difficulty': '', 'world': world,
        'unlocked': unlocked, 'unlocks': unlocks or [],
        'needLevels': 0, 'secretUnlocks': [], 'secretMode': 'fc', 'secretMisses': 0, 'secretAccuracy': 95,
        'key': '', 'shop': '',
    }
    if kind == 'shop':
        data['shop'] = 'gaster_w4'
    data.update(look or (LEVEL_LOOK if kind == 'level' else DOT_LOOK))
    return data


def path(a, b, points=None, move='walk'):
    return w1.path(a, b, points, move=move)


def corner(cx, cy, dx, dy, r=R_RING, steps=6):
    """Esquina redondeada en (cx, cy): se llega en horizontal desde el lado `dx` (-1 izquierda, 1 derecha) y se sale en
    vertical hacia `dy` (-1 arriba, 1 abajo). Devuelve los puntos del arco, en orden (como en build_world2.py)."""
    pts = []
    for i in range(steps + 1):
        a = math.pi / 2 * i / steps
        pts.append([int(round(cx + dx * r - dx * r * math.sin(a))), int(round(cy + dy * r - dy * r * math.cos(a)))])
    return pts


def graph():
    nodes = [
        # la llegada desde el mundo 1: se sale nadando por abajo, y BF entra por aqui al venir de su salida norte
        node('salida-sur', X_LEFT, Y_ARRIVAL, 'To World 1', kind='exit', look=HIDDEN_LOOK, unlocked=True, world='world1'),
        node('w4-1', X_LEFT, Y_LV1, 'Tutorial 1', song='tutorial1', look=LEVEL_MID_LOOK, unlocked=True, unlocks=['w4-2']),
        node('w4-2', X_LEFT, Y_LV2, 'Tutorial 2', song='tutorial2', unlocks=['w4-3']),
        # la tuberia gris al mundo principal (W0): abierta desde que se llega al mundo
        node('tuberia', X_LEFT, Y_PIPE, 'Warp Zone', kind='warp', look=PIPE_GRAY_LOOK, world='world0', unlocked=True),
        node('w4-3', X_LV3, Y_TOP, 'Tutorial 3', song='tutorial3', unlocks=['w4-4', 'w4-5']),
        # las dos ramas del anillo del lago llegan al cruce: la de la derecha abre el castillo y la de abajo, la tienda
        node('w4-4', X_CROSS, Y_LV4, 'Tutorial 4', song='tutorial4', look=LEVEL_MID_LOOK, unlocks=['cruce', 'castillo']),
        node('w4-5', X_LV5, Y_CROSS, 'Tutorial 5', song='tutorial5', look=LEVEL_MID_LOOK, unlocks=['cruce', 'tienda']),
        node('cruce', X_CROSS, Y_CROSS, 'Crossroads', kind='empty', look=HIDDEN_LOOK),  # sin circulo: no hace nada
        # la tienda de Gaster en el islote de abajo (la abre w4-5)
        node('tienda', X_CROSS, Y_ISLET, "Gaster's Shop", kind='shop', look=SHOP_LOOK),
        dict(node('castillo', X_CASTLE, Y_CROSS, 'Forest Castle', song='tutorial1', look=CASTLE_LOOK, unlocks=['estrella']),
             danmaku='sentinel'),
        node('estrella', X_CASTLE, Y_STAR, 'To World 5', kind='warp', look=STAR_LOOK, world='world5'),
    ]
    paths = [
        path('salida-sur', 'w4-1', move='swim'),
        path('w4-1', 'w4-2', move='swim'),  # a nado hasta el acantilado y por la escalera arriba
        path('w4-2', 'tuberia'),
        path('w4-2', 'w4-3', [[X_TURN, Y_LV2], [X_TURN, Y_TOP]]),
        # el anillo del lago, con sus dos esquinas redondas (las que el usuario marco con un circulo)
        path('w4-3', 'w4-4', corner(X_CROSS, Y_TOP, -1, 1)),
        path('w4-3', 'w4-5', list(reversed(corner(X_LV3, Y_CROSS, 1, -1)))),
        path('w4-4', 'cruce'),
        path('w4-5', 'cruce'),
        path('cruce', 'castillo'),
        path('castillo', 'estrella'),
        path('cruce', 'tienda', move='swim'),  # por la escalera abajo, al islote
    ]
    return nodes, paths


# ------------------------------------------------------------------------------------------ paleta
BLACK = w1.BLACK
GROUND = (120, 184, 64)       # la hierba del bosque de Mario's Madness
GROUND_MID = (40, 176, 16)
GROUND_DARK = (40, 128, 48)
TUFT = (40, 176, 16)          # las matitas de la hierba
BROWN = w1.BROWN              # acantilado: el marron de SMW (lo reconoce OverworldTerrain)
FOAM = w1.FOAM
LAKE = (0, 88, 248)

canvas = np.zeros((H, W, 4), dtype=np.uint8)
YY, XX = np.mgrid[0:H, 0:W].astype(np.float32) + 0.5


def setpx(x, y, color):
    if 0 <= x < W and 0 <= y < H:
        canvas[y, x, :3] = color
        canvas[y, x, 3] = 255


def rounded_rect(x0, y0, x1, y1, r):
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    hx, hy = (x1 - x0) / 2 - r, (y1 - y0) / 2 - r
    qx, qy = np.abs(XX - cx) - hx, np.abs(YY - cy) - hy
    return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - r


def land(*sdfs, scallop=1.2, period=7.0):
    d = np.minimum.reduce(sdfs)
    bump = scallop * np.abs(np.sin(np.pi * (XX + YY) / period))
    return d - bump <= 0


def edge_distance(mask, limit=6):
    dist = np.where(mask, limit, 0).astype(np.int32)
    inside = mask.copy()
    for step in range(1, limit):
        shrunk = inside.copy()
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                shrunk &= np.roll(np.roll(inside, dy, 0), dx, 1)
        dist[inside & ~shrunk] = step
        inside = shrunk
    return dist


GROUND_MASK = np.zeros((H, W), dtype=bool)   # hierba (donde pueden ir arboles)
CLIFF_MASK = np.zeros((H, W), dtype=bool)
DIST = np.zeros((H, W), dtype=np.int32)      # distancia de la hierba a su borde


def paint_layer(mask, cliff, seed=0):
    """Como la del mundo 1, con la hierba del bosque: costa negra con dos bandas de verde y, bajo el borde sur, el
    acantilado marron liso con su pie ondulado, la linea negra y la espuma."""
    global GROUND_MASK, CLIFF_MASK, DIST
    rng = np.random.default_rng(seed)
    dist = edge_distance(mask)
    colors = {1: BLACK, 2: GROUND_DARK, 3: GROUND_MID}
    ys, xs = np.nonzero(mask)
    for y, x in zip(ys, xs):
        setpx(x, y, colors.get(dist[y, x], GROUND))
    rock = np.zeros_like(mask)
    bottom = mask & ~np.roll(mask, -1, 0)
    for y, x in zip(*np.nonzero(bottom)):
        length = cliff + int(round(0.9 * abs(math.sin(math.pi * x / 6.0))))
        for k in range(1, length + 1):
            yy = y + k
            if yy >= H or mask[yy, x]:
                break
            rock[yy, x] = True
    for y, x in zip(*np.nonzero(rock)):
        side = (x == 0 or not (rock[y, x - 1] or mask[y, x - 1])) or (x == W - 1 or not (rock[y, x + 1] or mask[y, x + 1]))
        setpx(x, y, BLACK if side else BROWN)
    foot = rock & ~np.roll(rock, -1, 0)
    for y, x in zip(*np.nonzero(foot)):
        setpx(x, y + 1, BLACK)
        if y + 2 < H and not GROUND_MASK[y + 2, x] and not mask[y + 2, x]:
            wave = (x // 3) % 2
            setpx(x, y + 2, FOAM)
            setpx(x, y + 3 + wave, FOAM)
    GROUND_MASK = (GROUND_MASK & ~rock) | mask
    CLIFF_MASK = (CLIFF_MASK & ~mask) | rock
    DIST = np.where(mask, dist, np.where(rock, 0, DIST))
    _ = rng


def paint_tufts(seed=4):
    """Las matitas de la hierba del bosque de Mario's Madness (crucecitas verdes), en una rejilla con algo de azar."""
    rng = np.random.default_rng(seed)
    shape = [(1, 0), (0, 1), (1, 1), (2, 1), (1, 2), (3, 2)]
    for gy in range(4, H, 9):
        for gx in range(4 + (gy // 9 % 2) * 5, W, 10):
            x, y = gx + int(rng.integers(-2, 3)), gy + int(rng.integers(-2, 3))
            if all(0 <= x + dx < W and 0 <= y + dy < H and GROUND_MASK[y + dy, x + dx] and DIST[y + dy, x + dx] >= 5
                   and tuple(canvas[y + dy, x + dx, :3]) == GROUND for dx, dy in shape):
                for dx, dy in shape:
                    setpx(x + dx, y + dy, TUFT)


def paint_lake(cx, cy, rx, ry):
    """Un lago dentro del bosque (el de Mario's Madness): azul liso con la orilla blanca y negra."""
    d = ((XX - cx) / rx) ** 2 + ((YY - cy) / ry) ** 2
    wobble = 0.08 * np.sin(np.arctan2(YY - cy, XX - cx) * 3 + 1.0)
    inside = d <= 1 + wobble
    dist = edge_distance(inside, 3)
    for y, x in zip(*np.nonzero(inside)):
        setpx(x, y, {1: BLACK, 2: FOAM}.get(dist[y, x], LAKE))
    LAKE_MASK[inside] = True


LAKE_MASK = np.zeros((H, W), dtype=bool)

# Formas: la meseta del bosque es una L (a la izquierda acaba mas arriba); debajo, mar con dos islotes
PLATEAU = land(rounded_rect(8, 6, 408, 118, 10), rounded_rect(136, 6, 408, 166, 10))
PLATEAU_CLIFF = 26
ISLET_LV1 = land(rounded_rect(36, 186, 92, 216, 8))
ISLET_SHOP = land(rounded_rect(246, 198, 330, 238, 8))
LAKE_AT = (232, 88, 34, 26)


# ------------------------------------------------------------------------------------------ decorado
DECOR = []      # [(atlas, fotograma, x, y, flip)]
BLOCKED = np.zeros((H, W), dtype=bool)  # carreteras, nodos, lago y lo ya puesto: ahi no van arboles
_frames = {}


def prop_frame(atlas, name):
    key = (atlas, name)
    if key not in _frames:
        base = os.path.join(PROPS_DIR, atlas)
        img = Image.open(base + '.png').convert('RGBA')
        for sub in ET.parse(base + '.xml').getroot().iter('SubTexture'):
            if sub.get('name') == name + '0000':
                x, y, w, h = (int(sub.get(k)) for k in ('x', 'y', 'width', 'height'))
                _frames[key] = img.crop((x, y, x + w, y + h))
                break
        else:
            raise KeyError('%s/%s' % key)
    return _frames[key]


def block_graph(nodes, paths):
    by_id = {n['id']: n for n in nodes}
    for n in nodes:
        x, y = n['x'], n['y']
        BLOCKED[max(0, y - 14):max(0, y + 12), max(0, x - 12):max(0, x + 13)] = True
    for pth in paths:
        pts = [(by_id[pth['a']]['x'], by_id[pth['a']]['y'])] + [tuple(p) for p in pth['points']] + [(by_id[pth['b']]['x'], by_id[pth['b']]['y'])]
        for (ax, ay), (bx, by) in zip(pts, pts[1:]):
            steps = max(1, int(max(abs(bx - ax), abs(by - ay))))
            for s in range(steps + 1):
                x, y = int(ax + (bx - ax) * s / steps), int(ay + (by - ay) * s / steps)
                # los arboles tapan por arriba: se deja mas sitio por encima del camino que por debajo
                BLOCKED[max(0, y - 14):max(0, y + 8), max(0, x - 9):max(0, x + 10)] = True
    BLOCKED[LAKE_MASK] = True
    # el vacio de la tienda (78x60) va encima de todo: sin decorados debajo, que asomarian por delante de el
    BLOCKED[Y_ISLET - 44:Y_ISLET + 30, X_CROSS - 42:X_CROSS + 42] = True


FOOT = np.zeros((H, W), dtype=bool)  # las bases de los arboles ya puestos (las copas si se pueden solapar)


def footprint(frame, x, y, overlap):
    """La parte del decorado que no puede pisar a otro: con overlap, solo la mitad de abajo y algo estrecha (las copas
    se solapan como en un bosque de verdad; en el juego se ordenan por altura); sin el, todo."""
    if not overlap:
        return slice(y, y + frame.height), slice(x, x + frame.width)
    inset = frame.width // 5
    return slice(y + frame.height // 2, y + frame.height), slice(x + inset, x + frame.width - inset)


def place(atlas, name, x, y, flip=False, overlap=True):
    frame = prop_frame(atlas, name)
    if x < 0 or y < 0 or x + frame.width > W or y + frame.height > H:
        return False
    area = (slice(y, y + frame.height), slice(x, x + frame.width))
    foot = footprint(frame, x, y, overlap)
    # entero sobre la hierba, sin tapar caminos ni nodos y sin pisar la costa
    if not GROUND_MASK[area].all() or BLOCKED[area].any() or (DIST[area] < 3).any() or FOOT[foot].any():
        return False
    DECOR.append((atlas, name, x, y, flip))
    FOOT[foot] = True
    return True


def fill(choices, step, seed, jitter=3, overlap=True):
    rng = np.random.default_rng(seed)
    for gy in range(0, H, step):
        for gx in range(-(gy // step % 2) * step // 2, W, step):
            atlas, name = choices[int(rng.integers(0, len(choices)))]
            place(atlas, name, gx + int(rng.integers(-jitter, jitter + 1)), gy + int(rng.integers(-jitter, jitter + 1)),
                  flip=bool(rng.integers(0, 2)), overlap=overlap)


def decorate(nodes, paths):
    block_graph(nodes, paths)
    # unos cuantos arboles enormes de Mario's Madness y, entre ellos, el bosque denso de arboles pequenos
    fill([('mm_forest', 'tree_big'), ('mm_forest', 'trees_trio'), ('smw_forest', 'tree_big_eyes')], 34, seed=2)
    fill([('mm_forest', 'tree_small'), ('smw_forest', 'tree_round'), ('mm_forest', 'tree_small')], 12, seed=3)
    fill([('mm_forest', 'tree_small'), ('smw_forest', 'tree_round')], 8, seed=5, jitter=2)
    fill([('mm_forest', 'tree_small'), ('smw_forest', 'tree_round')], 5, seed=7, jitter=1)
    # matorrales en los huecos que quedan (junto a los caminos y la orilla del lago queda hierba)
    FOOT[:] = False
    for atlas, name, x, y, flip in DECOR:
        frame = prop_frame(atlas, name)
        FOOT[y:y + frame.height, x:x + frame.width] = True
    fill([('mm_forest', 'bush_round'), ('smw_forest', 'bush_tall'), ('mm_forest', 'bush_pair')], 7, seed=6, jitter=2, overlap=False)
    # los arboles de atras primero, para que los de delante los tapen (en el juego van por altura)
    DECOR.sort(key=lambda d: d[3] + prop_frame(d[0], d[1]).height)


def compose(nodes, paths):
    paint_layer(PLATEAU, PLATEAU_CLIFF, seed=1)
    paint_layer(ISLET_LV1, 10, seed=2)
    paint_layer(ISLET_SHOP, 10, seed=3)
    paint_lake(*LAKE_AT)
    paint_tufts()
    decorate(nodes, paths)


# ------------------------------------------------------------------------------------------ salida
def slice_tiles():
    names, own, sprites = {}, {}, []
    for row in range(H // T):
        for col in range(W // T):
            tile = canvas[row * T:(row + 1) * T, col * T:(col + 1) * T]
            if not tile[:, :, 3].any():
                continue  # mar
            key = tile.tobytes()
            if key not in names:
                names[key] = 'w4_%04d' % len(names)
                own[names[key]] = Image.fromarray(tile.copy(), 'RGBA')
            sprites.append((col * T, row * T, names[key]))
    return sprites, own


def preview(nodes, paths, out):
    """Vista previa a escala 3 (sin animar ni carreteras: esas las pone el juego segun el terreno)."""
    sea = w1.sea_frames()[0][1]
    img = Image.new('RGBA', (W, H))
    for y in range(0, H, 32):
        for x in range(0, W, 32):
            img.paste(sea, (x, y))
    img.alpha_composite(Image.fromarray(canvas, 'RGBA'))
    for atlas, name, x, y, flip in DECOR:
        frame = prop_frame(atlas, name)
        if flip:
            frame = frame.transpose(Image.FLIP_LEFT_RIGHT)
        img.alpha_composite(frame, (x, y))
    by_id = {n['id']: n for n in nodes}
    px = img.load()
    for pth in paths:
        pts = [(by_id[pth['a']]['x'], by_id[pth['a']]['y'])] + [tuple(p) for p in pth['points']] + [(by_id[pth['b']]['x'], by_id[pth['b']]['y'])]
        for (ax, ay), (bx, by) in zip(pts, pts[1:]):
            steps = max(1, int(max(abs(bx - ax), abs(by - ay))))
            for s in range(steps + 1):
                x, y = int(ax + (bx - ax) * s / steps), int(ay + (by - ay) * s / steps)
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
        raise SystemExit('world4.json se ha editado (en el editor o a mano) desde que lo genero este script: '
                         'regenerarlo borraria esos cambios. Usa --dry-run para ver la vista previa, o --force.')

    nodes, paths = graph()
    compose(nodes, paths)
    tiles, own = slice_tiles()
    print('%d tiles (%d distintos), %d arboles y matorrales' % (len(tiles), len(own), len(DECOR)))
    if files:
        preview(nodes, paths, files[0])
    if dry:
        return

    sprites = [{'image': 'overworld/%s/tiles' % NAME, 'anim': name, 'fps': 0, 'x': x, 'y': y, 'flipX': False, 'flipY': False,
                'scale': 1, 'alpha': 1, 'front': False} for x, y, name in tiles]
    sprites += [{'image': 'overworld/props/' + atlas, 'anim': name, 'fps': 0, 'x': x, 'y': y, 'flipX': flip, 'flipY': False,
                 'scale': 1, 'alpha': 1, 'front': False} for atlas, name, x, y, flip in DECOR]
    world = {
        'displayName': 'World 4',
        'bg': w1.SEA_KEY, 'bgAnim': 'idle', 'bgFps': 4, 'bgTile': True,
        'music': 'overworld/' + NAME, 'zoom': 3, 'gridSize': 8, 'startNode': 'w4-1',
        'player': 'overworld/overworld_bf', 'walkSpeed': 48,
        'nodes': nodes, 'sprites': sprites, 'paths': paths,
    }

    w1.write_atlas('tiles', sorted(own.items()), folder=OWN_DIR)
    if not os.path.exists(MUSIC_OUT):  # la de verdad la saca tools/ports/touhou_music.py
        os.makedirs(os.path.dirname(MUSIC_OUT), exist_ok=True)
        shutil.copyfile(MM_MUSIC, MUSIC_OUT)
    text = w1.world_json(world)
    json.loads(text)
    with open(OUT, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text)
    print('-> ' + OUT)

    for kind in ('debug', 'release'):
        build = os.path.join(ROOT, 'export', kind, 'windows', 'bin', 'assets', 'shared')
        if os.path.isdir(build):
            shutil.copyfile(OUT, os.path.join(build, 'overworlds', NAME + '.json'))
            build_own = os.path.join(build, 'images', 'overworld', NAME)
            if os.path.isdir(build_own):
                shutil.rmtree(build_own)
            shutil.copytree(OWN_DIR, build_own)
            music = os.path.join(build, 'music', 'overworld', NAME + '.ogg')
            os.makedirs(os.path.dirname(music), exist_ok=True)
            shutil.copyfile(MUSIC_OUT, music)
            print('-> ' + build)


if __name__ == '__main__':
    main(sys.argv[1:])
