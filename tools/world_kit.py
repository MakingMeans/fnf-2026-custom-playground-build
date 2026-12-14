"""Kit para generar mundos del mapa con el metodo de los mundos 1 y 2: el terreno se pinta por codigo (capas con su
costa y su acantilado) y se trocea en tiles de 8x8; los decorados son objetos enteros de la biblioteca
(images/overworld/props/); el grafo (nodos y caminos) va en el mismo JSON. Lo usa tools/build_drawn_worlds.py.

Las paletas de PALETTES tienen que coincidir con las de backend/OverworldTerrain.hx (GROUND_COLORS y CLIFF_COLORS):
el juego mira el color del terreno para poner solas las carreteras (franja en el suelo, escalera en el acantilado,
puente o puntitos a nado donde no hay nada).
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
import build_world1 as w1  # noqa: E402

ROOT = w1.ROOT
IMAGES = w1.IMAGES
PROPS_DIR = os.path.join(IMAGES, 'overworld', 'props')
BG_DIR = os.path.join(IMAGES, 'overworld', 'backgrounds')
WORLDS_DIR = os.path.join(ROOT, 'assets', 'shared', 'overworlds')
MUSIC_DIR = os.path.join(ROOT, 'assets', 'shared', 'music', 'overworld')
T = 8
BLACK = w1.BLACK
ROAD = (248, 232, 176)

# suelo, sus dos bandas de costa (dark junto al borde negro, mid despues), motitas, acantilado y su sombra, espuma
PALETTES = {
    'snow': {'ground': (168, 240, 200), 'dark': (128, 120, 208), 'mid': (247, 247, 247), 'speck': (247, 247, 247),
             'cliff': (160, 136, 200), 'cliff_shade': (136, 112, 184), 'foam': (247, 247, 247)},
    'desert': {'ground': (215, 199, 167), 'dark': (144, 128, 95), 'mid': (168, 152, 119), 'speck': (168, 152, 119),
               'cliff': (216, 152, 96), 'cliff_shade': (184, 120, 72), 'foam': (240, 240, 240)},
    'cave': {'ground': (136, 184, 192), 'dark': (49, 71, 95), 'mid': (96, 120, 144), 'speck': (112, 136, 168),
             'cliff': (88, 104, 128), 'cliff_shade': (64, 80, 104), 'foam': None},
    'fortress': {'ground': (96, 120, 143), 'dark': (48, 72, 96), 'mid': (72, 96, 120), 'speck': (136, 160, 176),
                 'cliff': (80, 88, 112), 'cliff_shade': (56, 64, 88), 'foam': (200, 208, 232)},
    'ash': {'ground': (152, 152, 160), 'dark': (88, 88, 104), 'mid': (120, 120, 136), 'speck': (184, 184, 192),
            'cliff': (104, 96, 112), 'cliff_shade': (72, 64, 80), 'foam': None},
}

# aspectos de nodo (como en build_world1)
LEVEL = {'image': 'overworld/level_dot', 'anim': 'yellow', 'animDone': '', 'fps': 6}
LEVEL_MID = {'image': 'overworld/level_dot', 'anim': 'mid_yellow', 'animDone': '', 'fps': 6}
SECRET = {'image': 'overworld/level_dot', 'anim': 'red', 'animDone': '', 'fps': 6}
START = {'image': 'overworld/level_dot', 'anim': 'mid_white', 'animDone': '', 'fps': 0}
STAR = {'image': 'overworld/star', 'anim': 'idle', 'animDone': '', 'fps': 8}
PIPE_GRAY = {'image': 'overworld/pipegray', 'anim': 'idle', 'animDone': '', 'fps': 0}
DOT = {'image': 'overworld/dot', 'anim': 'idle', 'animDone': '', 'fps': 6}


def smw_castle(sign, side='l'):
    """Torre de SMW con el cartel del numero del mundo (derrumbada al superarla). Los de dos cifras llevan "_" en la animacion."""
    if sign > 9:
        sign = '_%d' % sign
    return {'image': 'overworld/nodes/smw_castle', 'anim': '%s%s' % (side, sign), 'animDone': 'dead_%s%s' % (side, sign), 'fps': 0}


BOWSER = {'image': 'overworld/nodes/smw_bowser_castle', 'anim': 'idle', 'animDone': '', 'fps': 4}
# castillo clasico (el de antes del mundo 1; en ruinas al superarlo). Sustituye a la 'casa fantasma' de SMW, que era
# solo la mitad de abajo de la torre y se veia cortada (05/12/2026, a peticion del usuario)
CLASSIC_CASTLE = {'image': 'overworld/castle', 'anim': 'idle', 'animDone': 'dead', 'fps': 0}
DIRT = {'image': 'overworld/nodes/smw_dirt_level', 'anim': 'yellow', 'animDone': '', 'fps': 0}


def switch(color):
    return {'image': 'overworld/nodes/smw_switch', 'anim': color, 'animDone': 'pressed_' + color, 'fps': 0}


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


def recolor(frame, tones):
    """Un sprite con otros colores, del mas oscuro al mas claro, sin tocar el contorno negro."""
    a = np.array(frame.convert('RGBA'))
    light = a[:, :, :3].astype(int).sum(2)
    solid = (a[:, :, 3] > 0) & (light > 60)
    levels = sorted(set(light[solid]))
    for i, v in enumerate(levels):
        a[solid & (light == v), :3] = tones[min(len(tones) - 1, i * len(tones) // len(levels))]
    return Image.fromarray(a)


def recolor_sea(mapping, name):
    """Fotogramas del mar del mundo 1 con otros colores (lava, agua oscura...): mapping = {color: color}, por
    luminosidad (el mas oscuro del mar al primero de la lista, etc.). Escribe backgrounds/<name>."""
    frames = w1.sea_frames()
    colors = sorted({c for _n, img in frames for c in img.getdata()}, key=lambda c: sum(c[:3]))
    targets = mapping if isinstance(mapping, list) else None
    table = {}
    for i, c in enumerate(colors):
        t = targets[min(len(targets) - 1, int(i * len(targets) / len(colors)))]
        table[c] = t + (255,)
    out = []
    for frame_name, img in frames:
        img = img.copy()
        img.putdata([table[c] for c in img.getdata()])
        out.append((frame_name, img))
    w1.write_atlas(name, out, folder=BG_DIR)
    return 'overworld/backgrounds/' + name


def flat_bg(color, name, specks=(), seed=1):
    """Fondo liso de 64x64 con motitas (la cueva)."""
    rng = np.random.default_rng(seed)
    img = Image.new('RGBA', (64, 64), color + (255,))
    for speck in specks:
        for _ in range(6):
            img.putpixel((int(rng.integers(0, 64)), int(rng.integers(0, 64))), speck + (255,))
    w1.write_atlas(name, [('idle0000', img)], folder=BG_DIR)
    return 'overworld/backgrounds/' + name


def rounded(points, r=6, steps=4):
    """Una linea quebrada (de nodo a nodo) con las esquinas redondeadas (radio r): tramos rectos unidos por curvas.
    Devuelve solo los puntos de en medio (los extremos son los nodos)."""
    out = []
    for i in range(1, len(points) - 1):
        p0, p1, p2 = points[i - 1], points[i], points[i + 1]
        d0 = math.hypot(p1[0] - p0[0], p1[1] - p0[1])
        d1 = math.hypot(p2[0] - p1[0], p2[1] - p1[1])
        a = [p1[0] + (p0[0] - p1[0]) * min(r, d0 / 2) / d0, p1[1] + (p0[1] - p1[1]) * min(r, d0 / 2) / d0]
        b = [p1[0] + (p2[0] - p1[0]) * min(r, d1 / 2) / d1, p1[1] + (p2[1] - p1[1]) * min(r, d1 / 2) / d1]
        for j in range(steps + 1):
            t = j / steps  # curva de Bezier con el vertice de control
            out.append([round((1 - t) ** 2 * a[c] + 2 * (1 - t) * t * p1[c] + t * t * b[c], 1) for c in (0, 1)])
    return out


def tight_zones(nodes, paths):
    """Los trozos del mapa (slices) que ocupan de verdad los caminos (la franja y un pixel) y el dibujo de cada nodo: los
    decorados puestos a mano pueden arrimarse mas que los del relleno (World.block_graph)."""
    at = {n['id']: (n['x'], n['y']) for n in nodes}
    for n in nodes:
        frame = w1.sparrow_frame(n['image'], n['anim']) if n['image'] else None
        half, up = (frame.width // 2 + 1, frame.height // 2 + 1) if frame is not None else (6, 6)
        lift = {'overworld/nodes/smw_castle': 8}.get(n['image'], 4 if up > 8 else 0)  # las estructuras van mas arriba
        x, y = n['x'], n['y']
        yield slice(max(0, y - up - lift), max(0, y + max(9, up - lift))), slice(max(0, x - half), max(0, x + half))
    for pth in paths:
        pts = [at[pth['a']]] + [tuple(p) for p in pth['points']] + [at[pth['b']]]
        for (ax, ay), (bx, by) in zip(pts, pts[1:]):
            steps = max(1, int(max(abs(bx - ax), abs(by - ay))))
            for s in range(steps + 1):
                x, y = int(ax + (bx - ax) * s / steps), int(ay + (by - ay) * s / steps)
                yield slice(max(0, y - 5), max(0, y + 6)), slice(max(0, x - 5), max(0, x + 6))


class World:
    def __init__(self, name, w, h, palette, display, music, bg, bg_fps=4, start='inicio'):
        self.name, self.W, self.H = name, w, h
        self.pal = PALETTES[palette]
        self.display, self.music, self.bg, self.bg_fps, self.start = display, music, bg, bg_fps, start
        self.canvas = np.zeros((h, w, 4), dtype=np.uint8)
        self.yy, self.xx = np.mgrid[0:h, 0:w].astype(np.float32) + 0.5
        self.ground = np.zeros((h, w), bool)
        self.cliffs = np.zeros((h, w), bool)
        self.dist = np.zeros((h, w), np.int32)
        self.blocked = np.zeros((h, w), bool)
        self.foot = np.zeros((h, w), bool)
        self.decor = []  # (atlas, nombre, x, y, flip)
        # sprites ya hechos (entradas de 'sprites' del JSON) que van despues de los decorados, y archivos que copiar
        # tal cual a images/ (origen, destino relativo a images/): p. ej. las nubes animadas de un mundo de Mario's
        # Madness, delante de BF
        self.extra_sprites = []
        self.extra_files = []
        # atlas propios del mundo, ademas de sus tiles: [(nombre, [(fotograma, imagen)...])] en images/overworld/<mundo>/
        # (p. ej. el fondo animado de una pantalla fija), y campos que anadir al JSON (camera, roads, terrain...)
        self.own_atlases = []
        self.own_packed = []  # lo mismo, para atlas con fotogramas de distinto tamano (decorados; los nombres, sin numero)
        self.under = []  # sprites que van antes que los tiles (la lava animada de una isla)
        self.keep = ()  # atlas de images/overworld/<mundo>/ que no son del generador y hay que conservar al escribir
        self.extra = {}
        self.bg_tile = True
        self.walk_speed = 48
        self.nodes, self.paths = [], []

    # ---------------------------------------------------------------------- formas
    def rect(self, x0, y0, x1, y1, r=10):
        cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
        hx, hy = (x1 - x0) / 2 - r, (y1 - y0) / 2 - r
        qx, qy = np.abs(self.xx - cx) - hx, np.abs(self.yy - cy) - hy
        return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - r

    def trapezoid(self, y0, y1, left0, right0, left1, right1):
        """Una forma que se estrecha (o ensancha) de arriba abajo: en y0 va de left0 a right0 y en y1 de left1 a right1,
        en linea recta. Devuelve su distancia con signo (como rect), para land()."""
        from scipy import ndimage
        t = np.clip((self.yy - y0) / max(1, y1 - y0), 0, 1)
        inside = (self.yy >= y0) & (self.yy <= y1) & (self.xx >= left0 + (left1 - left0) * t) & (self.xx <= right0 + (right1 - right0) * t)
        return ndimage.distance_transform_edt(~inside) - ndimage.distance_transform_edt(inside)

    def capsule(self, x0, y0, x1, y1, r):
        """Una franja de ancho 2r de (x0, y0) a (x1, y1), con las puntas redondas (una rampa en diagonal), para land()."""
        dx, dy = x1 - x0, y1 - y0
        t = np.clip(((self.xx - x0) * dx + (self.yy - y0) * dy) / max(1e-6, dx * dx + dy * dy), 0, 1)
        return np.hypot(self.xx - (x0 + t * dx), self.yy - (y0 + t * dy)) - r

    def land(self, *sdfs, scallop=1.2, period=7.0):
        d = np.minimum.reduce(sdfs)
        return d - scallop * np.abs(np.sin(np.pi * (self.xx + self.yy) / period)) <= 0

    def setpx(self, x, y, color):
        if 0 <= x < self.W and 0 <= y < self.H:
            self.canvas[y, x, :3] = color
            self.canvas[y, x, 3] = 255

    def edge_distance(self, mask, limit=6):
        dist = np.where(mask, limit, 0).astype(np.int32)
        inside = mask.copy()
        h, w = mask.shape
        for step in range(1, limit):
            shrunk = inside.copy()
            # lo de fuera del mapa cuenta como lo del borde (sin dar la vuelta: una tierra que sigue fuera del mapa no
            # lleva contorno en el borde)
            padded = np.pad(inside, 1, mode='edge')
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    shrunk &= padded[1 + dy:1 + dy + h, 1 + dx:1 + dx + w]
            dist[inside & ~shrunk] = step
            inside = shrunk
        return dist

    def layer(self, mask, cliff, seed=0, specks=True):
        """Una capa de tierra: costa negra con dos bandas, motitas y, bajo el borde de abajo, el acantilado (con la
        primera fila en sombra) y su pie con la espuma si la paleta la tiene."""
        pal = self.pal
        rng = np.random.default_rng(seed)
        dist = self.edge_distance(mask)
        colors = {1: BLACK, 2: pal['dark'], 3: pal['mid']}
        for y, x in zip(*np.nonzero(mask)):
            color = colors.get(dist[y, x], pal['ground'])
            if specks and dist[y, x] >= 5 and rng.random() < 0.012:
                color = pal['speck']
            self.setpx(x, y, color)
        rock = np.zeros_like(mask)
        # cliff: alto del acantilado, o una funcion de x (p. ej. mas alto donde cae al mar que donde cae a otra capa)
        if callable(cliff) or cliff > 0:
            bottom = mask & ~np.roll(mask, -1, 0)
            for y, x in zip(*np.nonzero(bottom)):
                length = (cliff(x) if callable(cliff) else cliff) + int(round(0.9 * abs(math.sin(math.pi * x / 6.0))))
                for k in range(1, length + 1):
                    if y + k >= self.H or mask[y + k, x]:
                        break
                    rock[y + k, x] = True
            top = {}
            for y, x in zip(*np.nonzero(rock)):
                top[x] = min(top.get(x, y), y)
            for y, x in zip(*np.nonzero(rock)):
                left = x == 0 or not (rock[y, x - 1] or mask[y, x - 1])
                right = x == self.W - 1 or not (rock[y, x + 1] or mask[y, x + 1])
                self.setpx(x, y, BLACK if left or right else (pal['cliff_shade'] if y - top[x] < 2 else pal['cliff']))
            foot = rock & ~np.roll(rock, -1, 0)
            for y, x in zip(*np.nonzero(foot)):
                self.setpx(x, y + 1, BLACK)
                if pal['foam'] and y + 2 < self.H and not self.ground[y + 2, x] and not mask[y + 2, x]:
                    self.setpx(x, y + 2, pal['foam'])
                    self.setpx(x, y + 3 + (x // 3) % 2, pal['foam'])
        self.ground = (self.ground & ~rock) | mask
        self.cliffs = (self.cliffs & ~mask) | rock
        self.dist = np.where(mask, dist, np.where(rock, 0, self.dist))

    def pool(self, cx, cy, rx, ry, colors):
        """Un lago pintado en el terreno (agua, lava...): borde negro, orilla (colors[0]) y el liquido (colors[1]).
        Ahi no van decorados."""
        d = ((self.xx - cx) / rx) ** 2 + ((self.yy - cy) / ry) ** 2
        inside = d <= 1 + 0.08 * np.sin(np.arctan2(self.yy - cy, self.xx - cx) * 3 + 1.0)
        dist = self.edge_distance(inside, 3)
        for y, x in zip(*np.nonzero(inside)):
            self.setpx(x, y, {1: BLACK, 2: colors[0]}.get(dist[y, x], colors[1]))
        self.blocked[inside] = True

    # ---------------------------------------------------------------------- grafo
    def node(self, node_id, x, y, name, kind='level', song='', look=None, unlocked=False, unlocks=None, world='',
             secret=None, week='test_levels', danmaku=''):
        data = {
            'id': node_id, 'x': x, 'y': y, 'type': kind,
            'image': '', 'anim': '', 'animDone': '', 'fps': 0,
            'name': name, 'song': song, 'week': week if kind == 'level' else '', 'difficulty': '', 'world': world,
            'unlocked': unlocked, 'unlocks': unlocks or [],
            'needLevels': 0, 'secretUnlocks': secret or [], 'secretMode': 'fc', 'secretMisses': 0, 'secretAccuracy': 95,
            'key': '', 'shop': '',
        }
        if danmaku:
            data['danmaku'] = danmaku  # jefe del minijuego danmaku antes de la cancion (la primera vez)
        data.update(look or (LEVEL if kind == 'level' else DOT))
        self.nodes.append(data)

    def path(self, a, b, points=None, move='walk'):
        self.paths.append(w1.path(a, b, points, move=move))

    def _segments(self, pth):
        by_id = {n['id']: n for n in self.nodes}
        pts = [(by_id[pth['a']]['x'], by_id[pth['a']]['y'])] + [tuple(p) for p in pth['points']] + [(by_id[pth['b']]['x'], by_id[pth['b']]['y'])]
        return list(zip(pts, pts[1:]))

    def block_tight(self):
        """Como block_graph, pero con lo justo (tight_zones): para los decorados puestos a mano."""
        for area in tight_zones(self.nodes, self.paths):
            self.blocked[area] = True

    def block_graph(self):
        for n in self.nodes:
            x, y = n['x'], n['y']
            self.blocked[max(0, y - 16):max(0, y + 12), max(0, x - 13):max(0, x + 14)] = True
        for pth in self.paths:
            for (ax, ay), (bx, by) in self._segments(pth):
                steps = max(1, int(max(abs(bx - ax), abs(by - ay))))
                for s in range(steps + 1):
                    x, y = int(ax + (bx - ax) * s / steps), int(ay + (by - ay) * s / steps)
                    self.blocked[max(0, y - 14):max(0, y + 8), max(0, x - 9):max(0, x + 10)] = True

    # ---------------------------------------------------------------------- decorados
    def put(self, atlas, name, x, y, flip=False):
        """Un decorado donde sea (en el cielo, sobre el agua...), sin comprobar nada."""
        frame = prop_frame(atlas, name)
        self.decor.append((atlas, name, int(x), int(y), flip))
        self.blocked[max(0, y):y + frame.height, max(0, x):x + frame.width] = True

    def place(self, atlas, name, x, y, flip=False, overlap=True, edge=3):
        """Un decorado entero sobre el suelo, sin tapar caminos ni nodos y sin pisar la costa. Con overlap, las copas
        se pueden solapar (solo se evita que choquen sus bases)."""
        frame = prop_frame(atlas, name)
        if x < 0 or y < 0 or x + frame.width > self.W or y + frame.height > self.H:
            return False
        area = (slice(y, y + frame.height), slice(x, x + frame.width))
        if overlap:
            inset = frame.width // 5
            foot = (slice(y + frame.height // 2, y + frame.height), slice(x + inset, x + frame.width - inset))
        else:
            foot = area
        if not self.ground[area].all() or self.blocked[area].any() or (self.dist[area] < edge).any() or self.foot[foot].any():
            return False
        self.decor.append((atlas, name, x, y, flip))
        self.foot[foot] = True
        return True

    def fill(self, choices, step, seed, jitter=3, overlap=True, area=None, chance=1.0):
        rng = np.random.default_rng(seed)
        x0, y0, x1, y1 = area or (0, 0, self.W, self.H)
        for gy in range(y0, y1, step):
            for gx in range(x0 - (gy // step % 2) * step // 2, x1, step):
                atlas, name = choices[int(rng.integers(0, len(choices)))]
                x, y = gx + int(rng.integers(-jitter, jitter + 1)), gy + int(rng.integers(-jitter, jitter + 1))
                flip = bool(rng.integers(0, 2))
                if rng.random() <= chance:
                    self.place(atlas, name, x, y, flip=flip, overlap=overlap)

    # ---------------------------------------------------------------------- salida
    def slice_tiles(self):
        names, own, sprites = {}, {}, []
        for row in range(self.H // T):
            for col in range(self.W // T):
                tile = self.canvas[row * T:(row + 1) * T, col * T:(col + 1) * T]
                if not tile[:, :, 3].any():
                    continue
                key = tile.tobytes()
                if key not in names:
                    names[key] = 't%04d' % len(names)
                    own[names[key]] = Image.fromarray(tile.copy(), 'RGBA')
                sprites.append((col * T, row * T, names[key]))
        return sprites, own

    def background_image(self):
        base = os.path.join(IMAGES, *self.bg.split('/'))
        img = Image.open(base + '.png').convert('RGBA')
        for sub in ET.parse(base + '.xml').getroot().iter('SubTexture'):
            x, y, w, h = (int(sub.get(k)) for k in ('x', 'y', 'width', 'height'))
            tile = img.crop((x, y, x + w, y + h))
            break
        out = Image.new('RGBA', (self.W, self.H))
        for y in range(0, self.H, tile.height):
            for x in range(0, self.W, tile.width):
                out.paste(tile, (x, y))
        return out

    def preview(self, out):
        img = self.background_image()
        img.alpha_composite(Image.fromarray(self.canvas, 'RGBA'))
        for atlas, name, x, y, flip in sorted(self.decor, key=lambda d: d[3] + prop_frame(d[0], d[1]).height):
            frame = prop_frame(atlas, name)
            if flip:
                frame = frame.transpose(Image.FLIP_LEFT_RIGHT)
            img.alpha_composite(frame, (max(0, x), max(0, y)))
        px = img.load()
        for pth in self.paths:
            for (ax, ay), (bx, by) in self._segments(pth):
                steps = max(1, int(max(abs(bx - ax), abs(by - ay))))
                for s in range(steps + 1):
                    x, y = int(ax + (bx - ax) * s / steps), int(ay + (by - ay) * s / steps)
                    for dx in (-1, 0, 1):
                        if 0 <= x + dx < self.W and 0 <= y < self.H:
                            px[x + dx, y] = ROAD + (255,)
        for n in self.nodes:
            spr = w1.sparrow_frame(n['image'], n['anim']) if n['image'] else None
            if spr is not None:
                img.alpha_composite(spr, (int(n['x'] - spr.width / 2), int(n['y'] - spr.height / 2)))
        img.resize((self.W * 3, self.H * 3), Image.NEAREST).save(out)

    def json_path(self):
        return os.path.join(WORLDS_DIR, self.name + '.json')

    def edited_by_hand(self):
        if not os.path.exists(self.json_path()):
            return False
        with open(self.json_path(), encoding='utf-8') as f:
            text = f.read()
        try:
            return w1.world_json(json.loads(text)) != text
        except ValueError:
            return True

    def write(self, music_src=None):
        tiles, own = self.slice_tiles()
        own_dir = os.path.join(IMAGES, 'overworld', self.name)
        sprites = self.under + [{'image': 'overworld/%s/tiles' % self.name, 'anim': n, 'fps': 0, 'x': x, 'y': y, 'flipX': False,
                                 'flipY': False, 'scale': 1, 'alpha': 1, 'front': False} for x, y, n in tiles]
        sprites += [{'image': 'overworld/props/' + atlas, 'anim': n, 'fps': 0, 'x': x, 'y': y, 'flipX': flip, 'flipY': False,
                     'scale': 1, 'alpha': 1, 'front': False} for atlas, n, x, y, flip in self.decor]
        sprites += self.extra_sprites
        world = {
            'displayName': self.display,
            'bg': self.bg, 'bgAnim': 'idle', 'bgFps': self.bg_fps, 'bgTile': self.bg_tile,
            'music': self.music, 'zoom': 3, 'gridSize': 8, 'startNode': self.start,
            'player': 'overworld/overworld_bf', 'walkSpeed': self.walk_speed,
            'nodes': self.nodes, 'sprites': sprites, 'paths': self.paths,
        }
        world.update(self.extra)
        if os.path.isdir(own_dir):
            for old in os.listdir(own_dir):
                if os.path.splitext(old)[0] not in self.keep:
                    os.remove(os.path.join(own_dir, old))
        w1.write_atlas('tiles', sorted(own.items()), folder=own_dir)
        for atlas_name, frames in self.own_atlases:
            w1.write_atlas(atlas_name, frames, per_row=2, folder=own_dir)
        for atlas_name, frames in self.own_packed:
            w1.write_packed_atlas(atlas_name, frames, folder=own_dir)
        for src, dst in self.extra_files:
            out = os.path.join(IMAGES, *dst.split('/'))
            os.makedirs(os.path.dirname(out), exist_ok=True)
            shutil.copyfile(src, out)
        music = os.path.join(MUSIC_DIR, self.name + '.ogg')
        if music_src and not os.path.exists(music):  # provisional; no pisa una que ya este (p. ej. de Touhou)
            os.makedirs(MUSIC_DIR, exist_ok=True)
            shutil.copyfile(music_src, music)
        text = w1.world_json(world)
        json.loads(text)
        with open(self.json_path(), 'w', encoding='utf-8', newline='\n') as f:
            f.write(text)
        print('%s: %d tiles (%d distintos), %d decorados -> %s' % (self.name, len(tiles), len(own), len(sprites) - len(tiles), self.json_path()))

        for kind in ('debug', 'release'):
            build = os.path.join(ROOT, 'export', kind, 'windows', 'bin', 'assets', 'shared')
            if not os.path.isdir(build):
                continue
            shutil.copyfile(self.json_path(), os.path.join(build, 'overworlds', self.name + '.json'))
            build_own = os.path.join(build, 'images', 'overworld', self.name)
            if os.path.isdir(build_own):
                shutil.rmtree(build_own)
            shutil.copytree(own_dir, build_own)
            os.makedirs(os.path.join(build, 'images', 'overworld', 'backgrounds'), exist_ok=True)
            for ext in ('.png', '.xml'):
                bg = os.path.join(IMAGES, *self.bg.split('/')) + ext
                shutil.copyfile(bg, os.path.join(build, 'images', *self.bg.split('/')) + ext)
            for _, dst in self.extra_files:
                out = os.path.join(build, 'images', *dst.split('/'))
                os.makedirs(os.path.dirname(out), exist_ok=True)
                shutil.copyfile(os.path.join(IMAGES, *dst.split('/')), out)
            if os.path.exists(music):
                os.makedirs(os.path.join(build, 'music', 'overworld'), exist_ok=True)
                shutil.copyfile(music, os.path.join(build, 'music', 'overworld', self.name + '.ogg'))
