"""Genera los mundos cuyo terreno es un dibujo aprobado por el usuario (13/12/2026): W0-W14, W1X, W2X, W3X y Lost World.

Uso:  python tools/build_drawn_worlds.py [world0 world5 ...] [--preview carpeta] [--dry-run] [--force]
Sin mundos, todos. Necesita Pillow y numpy (world_kit.py). Si un mundo se ha guardado desde el editor, no lo sobrescribe
salvo con --force.

Lee (art/overworld_source/terrain/):
  <mundo>.png      el terreno, sin caminos, nodos, puentes ni agarres; el agua, la lava y el cielo, transparentes
  <mundo>_bg.png   (W4, W5 y W9-W14) los 4 fotogramas de lo que hay detras (liquido, cielo), uno debajo de otro
  ../sprites/      lo que no esta en las hojas de SMW: la calavera y la hoguera de W13, calcadas de la captura, y los cinco
                   edificios en ruinas de W1X (ruins.png)
Escribe:
  assets/shared/overworlds/<mundo>.json
  assets/shared/images/overworld/<mundo>/tiles.* (y bg.* en W4, W5 y W9-W14)
y lo copia a las builds que existan (export/*/...).

Los numeros y los nombres son los que eligio el usuario (NAMES). Los dibujos son las maquetas aprobadas
(art/world_sketches/), hechas con tiles de Super Mario World a partir de las capturas que mando el usuario. W0, W3, W4, W5,
W9-W14 y el Lost World son una pantalla fija (campo `camera`: lo que ensena la ventana del mapa a zoom 3; W5 es algo mas ancho
y la camara lo recorre); W1, W2, W6, W7, W8, W1X, W2X y W3X comparten el mar (data/overworld_regions.json, que escribe
build_main_map.py).
W1 y W2 salen de las capturas de la pradera y del volcan: sus nodos y decorados van en las coordenadas de la captura, una
pantalla de SMW de 224x168 cuya esquina cae en `corner` del dibujo (`at`). W8, W9, W10, W13 y el Lost World son la captura
entera, tile a tile.
Los colores de cada terreno (que es pared, que es contorno) van en `terrain`, y el aspecto de sus caminos, en `roads`
(ver OverworldData.OverworldTerrainColors y OverworldRoadStyle). Los puentes y agarres con los colores de cada mundo los
hace build_road_sprites.py; el castillo de W14 y los carteles de W0, build_node_sprites.py.
Niveles de prueba de 3 s (tutorial1..5).
"""
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_world1 as w1  # noqa: E402
import world_kit as k  # noqa: E402

TERRAIN = os.path.join(k.ROOT, 'art', 'overworld_source', 'terrain')
SPRITES = os.path.join(k.ROOT, 'art', 'overworld_source', 'sprites')
SEA = 'overworld/backgrounds/world1_sea'
WATERFALL = (88, 160, 248)  # en un dibujo, el agua que cae: pasa a un sprite animado (Drawn.falls)
WATER, WAVE = (64, 136, 247), w1.WAVE  # el mar y sus olas (world1_sea): lo que cae es del mismo color
VIEW = [0, 0, 222, 166]  # lo que cabe en la ventana del mapa a zoom 3
SONGS = ['tutorial1', 'tutorial2', 'tutorial3', 'tutorial4', 'tutorial5']

HOUSE = {'image': 'overworld/nodes/smw_house', 'anim': 'idle', 'animDone': '', 'fps': 0}
YOSHI_HOUSE = {'image': 'overworld/nodes/smw_yoshi_house', 'anim': 'idle', 'animDone': '', 'fps': 0}
LEVEL_RED = {'image': 'overworld/level_dot', 'anim': 'mid_red', 'animDone': '', 'fps': 6}
BIG_RED = dict(LEVEL_RED, anim='red')
PIPE_DARK = {'image': 'overworld/nodes/smw_pipe_dark', 'anim': 'idle', 'animDone': '', 'fps': 0}
PIPE_PURPLE = {'image': 'overworld/nodes/smw_pipe_purple', 'anim': 'idle', 'animDone': '', 'fps': 0}
PIPE_ICE = {'image': 'overworld/nodes/smw_pipe_ice', 'anim': 'idle', 'animDone': '', 'fps': 0}
BOWSER_CASTLE = {'image': 'overworld/nodes/smw_bowser_castle', 'anim': 'nosign', 'animDone': '', 'fps': 4}
PIPE_GOLD = {'image': 'overworld/nodes/smw_pipe_gold', 'anim': 'idle', 'animDone': '', 'fps': 0}
STAR_RINGS = ((192, 240, 255), (120, 184, 216), (80, 136, 160), (56, 88, 112))  # las estrellas del Lost World
LOST_CASTLE = {'image': 'overworld/nodes/smw_lost_castle', 'anim': 'idle', 'animDone': '', 'fps': 0}
SUNK_CASTLE = {'image': 'overworld/nodes/smw_sunk_castle', 'anim': 'idle', 'animDone': '', 'fps': 4}
MUSHROOMS = {'image': 'overworld/nodes/smw_mushrooms', 'anim': 'idle', 'animDone': '', 'fps': 0}
DARK_CASTLE = {'image': 'overworld/nodes/smw_bowser_castle_dark', 'anim': 'idle', 'animDone': '', 'fps': 0}
MID = k.LEVEL_MID

# el numero y el nombre de cada mundo, como los eligio el usuario (13/12/2026): los dos salen en el marco del mapa, y el
# nombre, en las puertas que llevan a el
NAMES = {
    'world0': ('W0', 'Warp Zone'),
    'world1': ('W1', 'Meadow of Harmony'),
    'world2': ('W2', 'Ripped Cliffs'),
    'world3': ('W3', 'Iron Blue'),
    'world4': ('W4', 'Paths of Ruin'),
    'world5': ('W5', 'Metallic Madness'),
    'world6': ('W6', 'Mad Forest'),
    'world7': ('W7', 'Lament of Innocence'),
    'world8': ('W8', 'Tropic of LARPing'),
    'world9': ('W9', 'Niagara Falls'),
    'world10': ('W10', 'Dwelling of Doom'),
    'world11': ('W11', 'Sky Sanctuary'),
    'world12': ('W12', 'Circle of the Moon'),
    'world13': ('W13', 'Valley of Despair'),
    'world14': ('W14', 'Abyss of Sorrow'),
    'world1x': ('W1X', 'Twilight Pass'),
    'world2x': ('W2X', 'Belmont Pass'),
    'world3x': ('W3X', 'Rondo of Return'),
    'worldl': ('WL', 'Lost World REFLUX'),
    'worlds': ('WS', 'Star Road'),
}


# el islote de W3X, al pie de la pared de W1: donde esta en su dibujo (x, y, ancho, alto), donde cae en el de W1 (build_main_map.py,
# ORIGINS) y el nivel que lo saca del mar (14/12/2026)
MOUND = (8, 0, 64, 56)
MOUND_IN_W1 = (88, 256)
MOUND_NODE = 'x3-3'


class Drawn(k.World):
    """Un mundo con el terreno dibujado. `fixed`: una pantalla fija con su propio fondo (si lo tiene)."""

    def __init__(self, name, start, fixed=False):
        land = Image.open(os.path.join(TERRAIN, name + '.png')).convert('RGBA')
        super().__init__(name, land.width, land.height, 'desert', '%s %s' % NAMES[name], 'overworld/' + name, SEA, start=start)
        self.canvas = np.array(land)
        self.levels = 0
        if fixed:
            self.extra['camera'] = [0, 0, max(VIEW[2], land.width - 2), VIEW[3]]
        back = os.path.join(TERRAIN, name + '_bg.png')
        if os.path.exists(back):
            sheet = Image.open(back).convert('RGBA')
            frames = [('idle%04d' % i, sheet.crop((0, land.height * i, land.width, land.height * (i + 1)))) for i in range(4)]
            self.own_atlases.append(('bg', frames))
            self.bg, self.bg_tile = 'overworld/%s/bg' % name, False

    def level(self, node_id, x, y, look=MID, unlocks=(), unlocked=False, name=None, danmaku=''):
        """Un nivel de prueba: las canciones se reparten por orden."""
        n = self.levels % len(SONGS)
        self.levels += 1
        self.node(node_id, x, y, name or 'Tutorial %d' % (n + 1), song=SONGS[n], look=look, unlocks=list(unlocks),
                  unlocked=unlocked, danmaku=danmaku)

    def warp(self, node_id, x, y, look, world, unlocked=False, pair=''):
        """Se llama como el mundo al que lleva. La que no abre ningun nivel de su mundo se abre cuando se abre la de alla. `pair`: la puerta de alla con la que hace pareja, si entre los dos mundos hay mas de una o es del otro tipo."""
        self.node(node_id, x, y, NAMES[world][1], kind='warp', look=look, world=world, unlocked=unlocked)
        if pair:
            self.nodes[-1]['pair'] = pair

    def gray(self, x, y):
        """La tuberia gris al mundo principal: una por mundo. La abre el castillo del cartel (o, en W2, el de al lado), que la
        lleva en sus `unlocks`."""
        self.warp('tuberia', x, y, k.PIPE_GRAY, 'world0')

    def bend(self, a, b, middle, r=8, move='walk', by=''):
        """Un camino por los vertices de `middle`, con las esquinas redondeadas (radio r)."""
        at = {n['id']: (n['x'], n['y']) for n in self.nodes}
        self.path(a, b, k.rounded([at[a]] + middle + [at[b]], r=r), move=move)
        if by:
            self.paths[-1]['unlockedBy'] = by

    def either(self, *pairs):
        """Estos caminos los abre superar cualquiera de sus dos puntas: donde se puede llegar por los dos lados."""
        for a, b in pairs:
            next(p for p in self.paths if (p['a'], p['b']) == (a, b))['unlockedBy'] = '*'

    def chain(self, *ids):
        """Caminos rectos de cada nodo al siguiente."""
        for a, b in zip(ids, ids[1:]):
            self.path(a, b)

    def lift(self, atlas, x, y, w, h, opens):
        """Saca un trozo del dibujo a un sprite (images/overworld/<mundo>/<atlas>) que es suelo, pero no esta hasta que se abre ese
        nodo: entonces sale del mar."""
        self.own_packed.append((atlas, [('idle', Image.fromarray(self.canvas[y:y + h, x:x + w].copy()))]))
        self.canvas[y:y + h, x:x + w] = 0
        self.sprite('overworld/%s/%s' % (self.name, atlas), 'idle', x, y, opens=opens)
        self.extra_sprites[-1]['depth'] = 'ground'

    def sprite(self, image, anim, x, y, fps=0, flip=False, opens=''):
        """`opens`: no esta hasta que se abre ese nodo; entonces sale del mar (OverworldSpriteFile.opensWith)."""
        self.extra_sprites.append({'image': image, 'anim': anim, 'fps': fps, 'x': x, 'y': y, 'flipX': flip, 'flipY': False,
                                   'scale': 1, 'alpha': 1, 'front': False})
        if opens:
            self.extra_sprites[-1]['opensWith'] = opens

    def props(self, atlas, **places):
        """Decorados de images/overworld/props/<atlas>, cada uno con sus sitios: (x, y) o, del reves, (x, y, True)."""
        for name, spots in places.items():
            for spot in spots:
                self.put(atlas, name, spot[0], spot[1], flip=len(spot) > 2)

    def at(self, x, y):
        """De las coordenadas de la captura a las del mundo."""
        return x + self.corner[0], y + self.corner[1]

    def exit(self, node_id, x, y, world, unlocked=False, pair=''):
        """Una salida andando o a nado a otro mundo. Entre dos del mapa principal, cae en el mismo punto que la de vuelta. La
        que no abre ningun nivel de su mundo se abre al llegar desde el otro."""
        self.node(node_id, x, y, NAMES[world][1], kind='exit', look=w1.HIDDEN_LOOK, world=world, unlocked=unlocked)
        if pair:
            self.nodes[-1]['pair'] = pair

    def falls(self):
        """El agua que cae (WATERFALL en el dibujo), en un sprite de 4 fotogramas debajo de los tiles: para el juego sigue
        siendo agua, y ahi pone puentes o BF nada. Como la lava de SMW: del mismo color que la quieta (sin corte entre las
        dos), con puntitos que bajan, tres cada 8x8, y al pie una linea de espuma en zigzag."""
        m = (self.canvas[:, :, :3] == WATERFALL).all(2) & (self.canvas[:, :, 3] > 0)
        self.canvas[m] = 0
        rows, cols = np.nonzero(m)
        x0, y0, x1, y1 = int(cols.min()), int(rows.min()), int(cols.max()) + 1, int(rows.max()) + 1
        yy, xx = np.mgrid[0:self.H, 0:self.W]
        under = [np.vstack([m[n:], np.zeros((n, self.W), bool)]) for n in (1, 2)]
        last, above = m & ~under[0], m & under[0] & ~under[1]  # las dos filas del pie de cada cascada
        frames = []
        for i in range(4):
            a = np.zeros((self.H, self.W, 4), np.uint8)
            a[m] = WATER + (255,)
            for x, y in ((2, 0), (6, 1), (1, 4)):
                a[m & (xx % 8 == x) & ((yy - i * 2 - y) % 8 == 0)] = WAVE + (255,)
            for rows, start in ((above, 2), (last, 0)):  # la espuma, que cambia de lado cada dos fotogramas
                a[rows] = WATER + (255,)
                a[rows & ((xx - start + i // 2 * 2) % 4 < 2)] = WAVE + (255,)
            frames.append(('fall%04d' % i, Image.fromarray(a[y0:y1, x0:x1])))
        self.own_atlases.append(('falls', frames))
        self.under.append({'image': 'overworld/%s/falls' % self.name, 'anim': 'fall', 'fps': 8, 'x': x0, 'y': y0, 'flipX': False,
                           'flipY': False, 'scale': 1, 'alpha': 1, 'front': False, 'depth': 'ground'})

    def twinkle(self):
        """Las estrellas en aspa del Lost World (colores STAR_RINGS en el dibujo, del centro a la punta), en un sprite de 8
        fotogramas encima del suelo: cada una se encoge y vuelve a abrirse a su ritmo, sin llegar a apagarse, para que las
        letras que forman se lean siempre."""
        ring = np.full((self.H, self.W), -1)
        for r, color in enumerate(STAR_RINGS):
            ring[(self.canvas[:, :, :3] == color).all(2) & (self.canvas[:, :, 3] > 0)] = r
        m = ring >= 0
        self.canvas[m] = (0, 0, 0, 255)
        rows, cols = np.nonzero(m)
        x0, y0, x1, y1 = int(cols.min()), int(rows.min()), int(cols.max()) + 1, int(rows.max()) + 1
        yy, xx = np.mgrid[0:self.H, 0:self.W]
        phase = ((xx - x0) // 8 * 3 + (yy - y0) // 8 * 5) % 8
        frames = []
        for i in range(8):
            size = np.array([3, 3, 3, 3, 2, 1, 1, 2])[(i + phase) % 8]
            tone = np.where(ring > 0, ring + 3 - size, 0)  # encogida, las puntas se oscurecen antes de desaparecer
            a = np.zeros((self.H, self.W, 4), np.uint8)
            shown = m & (tone < 4)
            a[shown, :3] = np.array(STAR_RINGS)[tone[shown]]
            a[shown, 3] = 255
            frames.append(('star%04d' % i, Image.fromarray(a[y0:y1, x0:x1])))
        self.own_atlases.append(('stars', frames))
        self.extra_sprites.append({'image': 'overworld/%s/stars' % self.name, 'anim': 'star', 'fps': 8, 'x': x0, 'y': y0, 'flipX': False,
                                   'flipY': False, 'scale': 1, 'alpha': 1, 'front': False, 'depth': 'ground'})

    def roads(self, color=None, bridge=False, holds=False, **more):
        """El aspecto de los caminos; `bridge`/`holds`: con los colores de este mundo (smw_bridge_h_wN, smw_holds_wN)."""
        style = {}
        n = 'w' + self.name[len('world'):]
        if color:
            style['color'] = color
        if bridge:
            style['bridge'] = bridge if isinstance(bridge, str) else 'overworld/smw_bridge_h_' + n
        if holds:
            style['holds'] = holds if isinstance(holds, str) else 'overworld/smw_holds_' + n
        style.update(more)
        self.extra['roads'] = style

    def terrain(self, cliffs, edges, zones=()):
        self.extra['terrain'] = {'cliffs': cliffs, 'edges': edges}
        if zones:
            self.extra['terrain']['zones'] = [dict(zip(('x', 'y', 'w', 'h', 'kind'), z)) for z in zones]


def cut_rows(frame, y0, y1):
    """Un dibujo sin sus filas y0..y1-1 (una colina mas baja)."""
    a = np.array(frame)
    return Image.fromarray(np.concatenate([a[:y0], a[y1:]]))


def swap(frame, colors):
    """Un dibujo con unos colores cambiados por otros."""
    a = np.array(frame)
    out = a.copy()
    for old, new in colors.items():
        out[(a[:, :, :3] == old).all(2) & (a[:, :, 3] > 0), :3] = new
    return Image.fromarray(out)


def sprite_file(name, box=None):
    """Un dibujo de art/overworld_source/sprites, entero o recortado por `box` y sin lo transparente de alrededor."""
    im = Image.open(os.path.join(SPRITES, name)).convert('RGBA')
    if box:
        im = im.crop(box)
        im = im.crop(im.getbbox())
    return im


def mound(tones):
    """El monticulo de roca de la cueva de SMW, con los tonos de otro suelo."""
    return k.recolor(k.prop_frame('smw_cave', 'rock_mound'), tones)


def cut_out(canvas, x, y, ground, size=16):
    """Un decorado de size x size del propio dibujo, sin el suelo (color `ground`) que lo rodea: solo se quita el que llega al
    borde, porque algunos usan el mismo color en sus brillos."""
    a = canvas[y:y + size, x:x + size].copy()
    same = (a[:, :, :3] == ground).all(2)
    todo = [(i, j) for i in range(size) for j in range(size) if same[i, j] and (i in (0, size - 1) or j in (0, size - 1))]
    while todo:
        i, j = todo.pop()
        if 0 <= i < size and 0 <= j < size and same[i, j]:
            same[i, j] = False
            a[i, j] = 0
            todo += [(i + 1, j), (i - 1, j), (i, j + 1), (i, j - 1)]
    return Image.fromarray(a)


def world0():
    """El hub: 14 tuberias grises, cada una con su cartel, las impares arriba y las pares abajo. Es mas ancho que la
    pantalla: la camara sigue a BF, como en W5."""
    w = Drawn('world0', 'cruce-1', fixed=True)
    w.walk_speed = 60
    up, lane, down = 56, 75, 97
    for i in range(7):
        x = 30 + 36 * i
        w.node('cruce-%d' % (i + 1), x, lane, 'Warp Zone', kind='empty', look=w1.HIDDEN_LOOK, unlocked=True)
        for door, y in ((2 * i + 1, up), (2 * i + 2, down)):
            w.warp('tuberia-%d' % door, x, y, k.PIPE_GRAY, 'world%d' % door)
            w.path('cruce-%d' % (i + 1), 'tuberia-%d' % door)
            w.sprite('overworld/nodes/smw_sign', 'n%02d' % door, x + 10, y - 18)
        if i:
            w.path('cruce-%d' % i, 'cruce-%d' % (i + 1))
    return w


def world1():
    """La pradera de la captura del usuario y lo que se abre en el mar al acabar su castillo: el puente al islote de la
    casa, el nivel del agua (al norte W2; al este, el anillo de rocas), y el castillo del otro islote, de donde se sigue
    a W6."""
    w = Drawn('world1', 'w1-2')
    w.corner = (16, 112)
    w.keep = ('props', 'fish', 'ladder')  # los usan tambien otros mundos
    w.roads(stone=[[112, 246, 16, 18]])  # a W3X se baja por agarres
    w.gray(*w.at(40, 88))
    w.level('w1-2', *w.at(104, 120), look=YOSHI_HOUSE, unlocked=True, unlocks=['w1-1', 'w1-3'])  # la casa: aqui empieza la partida
    w.exit('salida-sur', 120, 261, 'world3x')
    w.level('w1-1', *w.at(40, 120), look=LEVEL_RED, unlocks=['palacio'])
    w.level('palacio', *w.at(8, 108), look=k.switch('yellow'), name='Yellow Switch')
    w.level('w1-3', *w.at(152, 120), unlocks=['w1-4'])
    w.level('w1-4', *w.at(152, 88), unlocks=['w1-5'])
    w.level('w1-5', *w.at(200, 88), unlocks=['w1-6'])
    w.level('w1-6', *w.at(120, 56), unlocks=['castillo-final'])
    w.level('castillo-final', *w.at(72, 40), look=k.smw_castle(1, 'r'), unlocks=['w1-7', 'tuberia'], name='Grass Castle')
    w.level('w1-7', 88, 42, look=HOUSE, unlocks=['w1-8'])
    w.level('w1-8', 88, 6, unlocks=['salida-norte', 'w1-9'])  # en el agua
    w.exit('salida-norte', 88, -8, 'world2')
    w.level('w1-9', 188, 48, look=LEVEL_RED, unlocks=['castillo-islote'])  # en el anillo de rocas
    w.level('castillo-islote', 268, 48, look=k.CLASSIC_CASTLE, unlocks=['salida-este'], name='Islet Castle')
    w.exit('salida-este', 348, 38, 'world6')

    w.chain('tuberia', 'w1-1', 'w1-2', 'w1-3', 'w1-4', 'w1-5')
    w.bend('w1-1', 'palacio', [w.at(24, 120), w.at(24, 108)], 6)
    w.path('w1-2', 'salida-sur')  # por la pared, al islote de W3X: se abre al llegar desde alli
    w.bend('w1-5', 'w1-6', [w.at(200, 56)], 10)
    w.bend('w1-6', 'castillo-final', [w.at(120, 84), w.at(108, 100), w.at(82, 100), w.at(72, 84)], 4)
    w.path('castillo-final', 'w1-7')  # cruza el prado hacia el norte y, por un puente, llega al islote
    w.path('w1-7', 'w1-8', move='swim')
    w.path('w1-8', 'salida-norte', move='swim')
    w.bend('w1-8', 'w1-9', [(188, 6)], 14, move='swim')
    w.path('w1-9', 'castillo-islote', move='swim')
    w.bend('castillo-islote', 'salida-este', [(348, 48)], 8, move='swim')

    # W1 se dibuja encima de los mundos vecinos: donde va el islote de W3X lleva un hueco con su forma. Hasta que sale del mar, la costa
    # entera lo tapa (14/12/2026, el usuario: «la isla w1 se ve normal sin el corte»)
    mx, my, mw, mh = MOUND
    x0, y0 = MOUND_IN_W1
    mound_land = np.array(Image.open(os.path.join(TERRAIN, 'world3x.png')).convert('RGBA'))[my:my + mh, mx:mx + mw]
    coast = w.canvas[y0:y0 + mh, x0:x0 + mw].copy()
    coast[mound_land[:coast.shape[0], :, 3] == 0] = 0
    w.canvas[y0:y0 + mh, x0:x0 + mw][mound_land[:coast.shape[0], :, 3] > 0] = 0
    w.own_packed.append(('coast', [('idle', Image.fromarray(coast))]))
    w.sprite('overworld/world1/coast', 'idle', x0, y0)
    w.extra_sprites[-1].update(depth='ground', closesWith='world3x::' + MOUND_NODE)

    hill = w1.sparrow_frame('overworld/world1/props', 'pillar24px')
    teal = {(64, 168, 32): (64, 184, 96), (64, 136, 32): (64, 152, 96)}
    w.own_packed.append(('hills', [('hill_short', swap(cut_rows(hill, 10, 18), teal)), ('hill_tall', swap(hill, teal))]))
    for name, x, y in (('hill_tall', 120, 0), ('hill_tall', 176, 0), ('hill_short', 136, 16)):
        w.sprite('overworld/world1/hills', name, *w.at(x, y))
    for c, r in ((4, 0), (5, 0), (11, 0), (6, 1), (5, 2), (14, 2), (24, 2), (15, 3), (16, 3), (23, 3), (24, 3), (14, 4), (17, 4), (18, 4), (25, 4),
                 (10, 5), (15, 5), (18, 5), (21, 5), (13, 6), (2, 10), (3, 11), (16, 11), (6, 12), (15, 12), (21, 12), (21, 14), (23, 14), (25, 14),
                 (22, 15), (25, 15)):
        w.sprite('overworld/world1/props', 'bush', *w.at(c * 8, r * 8))
    w.sprite('overworld/world1/props', 'bush', *w.at(7, 116))  # en la captura, donde ahora pasa el camino del palacio
    for x, y in ((25, 16), (81, 8), (41, 32), (153, 16), (169, 24), (177, 64), (89, 80), (185, 96)):
        w.sprite('overworld/world1/props', 'rock', *w.at(x, y))
    for x, y in ((56, 96), (128, 96), (128, 64), (152, 64), (184, 32)):
        w.sprite('overworld/props/smw_green', 'hill_eyes_small', *w.at(x, y))
    w.sprite('overworld/world1/props', 'pillar21px', 64, 20)  # el islote de la casa
    w.sprite('overworld/world1/props', 'bush', 100, 34)
    w.sprite('overworld/world1/props', 'tuft', 78, 50)
    ring = [(-24, -26), (24, -26), (-40, -12), (39, -12), (-40, 7), (-24, 21), (0, 27), (24, 21)]
    w.props('smw_green', rock_sea=[(180 + x, 41 + y) for x, y in ring] + [(64, 72), (96, 72), (244, 112), (262, 132, True)])
    for x, y, flip in ((20, 8, False), (126, 44, True), (258, 190, False)):
        w.sprite('overworld/world1/fish', 'idle', x, y, fps=8, flip=flip)
    return w


def world2():
    """El volcan de la captura del usuario, en marron y con agua en vez de lava: baja en cascada del crater al mar. Se llega
    a nado desde W1 y se trepa al primer nivel; el castillo de la derecha abre la tuberia gris y el resto de la isla, que
    acaba en la verde a W3, debajo del castillo final. Los caminos cerrados estan tapados por rocas (`rocks`), salvo por
    el agua."""
    w = Drawn('world2', 'w2-1')
    w.corner = (8, 56)
    w.falls()
    w.roads('E8C890', holds='overworld/smw_holds')
    w.terrain(['422B1E'], ['0D0C0D', 'F0F0F0', 'A8D0F8'])
    w.exit('salida-sur', 48, 246, 'world1')
    w.level('w2-1', *w.at(40, 112), unlocked=True, unlocks=['w2-2'])
    w.level('w2-2', *w.at(104, 112), unlocks=['w2-3'])  # en el puente
    w.level('w2-3', *w.at(200, 144), unlocks=['castillo'])
    w.level('castillo', *w.at(200, 64), look=k.CLASSIC_CASTLE, unlocks=['w2-4', 'tuberia'], name='Falls Castle')
    # la gris solo se alcanza desde ese castillo: se abre con el, y entonces tambien la suya de W0
    w.warp('tuberia', *w.at(215, -4), k.PIPE_GRAY, 'world0')
    w.level('w2-4', *w.at(136, 48), unlocks=['w2-5'])  # en el lago
    w.level('w2-5', *w.at(56, 32), look=LEVEL_RED, unlocks=['w2-6', 'palacio'])
    w.level('palacio', *w.at(56, 8), look=k.switch('green'), name='Green Switch')
    w.level('w2-6', *w.at(8, 32), unlocks=['castillo-final'])
    w.level('castillo-final', *w.at(8, 80), look=k.smw_castle(2, 'r'), unlocks=['tuberia-verde'], name='Cliff Castle')
    w.warp('tuberia-verde', *w.at(8, 112), w1.PIPE_LOOK, 'world3')

    w.path('salida-sur', 'w2-1', move='swim')  # a nado hasta la pared y por los agarres arriba
    w.chain('w2-1', 'w2-2')
    w.bend('w2-2', 'w2-3', [w.at(152, 112), w.at(152, 132), w.at(164, 144)], 6)
    w.path('w2-3', 'castillo')
    w.bend('castillo', 'tuberia', [w.at(215, 64)], 4)
    w.bend('castillo', 'w2-4', [w.at(184, 64), w.at(172, 48)], 6, move='swim')
    w.bend('w2-4', 'w2-5', [w.at(96, 48), w.at(84, 32)], 6, move='swim')
    w.path('w2-5', 'palacio')
    w.chain('w2-5', 'w2-6', 'castillo-final', 'tuberia-verde')

    w.own_packed.append(('props', [('rock', mound([(50, 30, 18), (78, 50, 30), (106, 72, 46)]))]))
    w.extra['rocks'] = {'image': 'overworld/world2/props', 'land': ['rock']}
    for x, y in ((18, 8), (33, 8), (70, 0), (88, 8), (168, 32), (56, 40), (32, 48), (56, 56), (80, 56), (40, 64), (152, 64), (168, 120), (208, 136),
                 (216, 112)):
        w.sprite('overworld/world2/props', 'rock', *w.at(x, y))
    return w


def world3():
    """El subterraneo helado: del suelo de piedra se cruza el rio por abajo y se sube por la derecha a la corona de hielo,
    que acaba en el castillo. La isla de en medio es la tienda de Gaster. Del nivel del puente se nada a una cueva que sale en
    la laguna de W6; como tambien se llega por ahi, los caminos de antes de ese nivel se abren por los dos lados (`either`)."""
    w = Drawn('world3', 'w3-1', fixed=True)
    w.roads('304860', bridge=True, holds=True)
    w.terrain(['304860'], ['001028', 'B0E8F8'])
    w.warp('tuberia-w2', 8, 48, w1.PIPE_LOOK, 'world2')
    w.level('w3-1', 8, 128, unlocked=True, unlocks=['w3-2'])
    w.level('w3-2', 88, 160, unlocks=['w3-3'])
    w.gray(88, 134)
    w.level('w3-3', 168, 160, look=LEVEL_RED, unlocked=True, unlocks=['w3-4', 'rio', 'w3-2'])
    w.exit('rio', 168, 141, 'world6')
    w.level('w3-4', 200, 96, look=LEVEL_RED, unlocks=['tienda', 'w3-5'])
    w.node('tienda', 120, 96, "Gaster's Shop", kind='shop', look=dict(w1.SHOP_LOOK))
    w.nodes[-1]['shop'] = 'gaster_w3'
    w.level('w3-5', 200, 16, unlocks=['w3-6'])
    w.level('w3-6', 152, 16, unlocks=['w3-7'])
    w.level('w3-7', 88, 16, look=HOUSE, unlocks=['w3-8'])
    w.level('w3-8', 40, 16, unlocks=['castillo-final'])
    w.level('castillo-final', 40, 48, look=k.smw_castle(3, 'r'), unlocks=['tuberia-verde', 'tuberia'], name='Crystal Castle')
    w.warp('tuberia-verde', 40, 80, w1.PIPE_LOOK, 'world1x')
    w.path('tuberia-w2', 'w3-1')
    w.bend('w3-1', 'w3-2', [(8, 160)], r=16)
    w.path('w3-2', 'tuberia')
    w.path('w3-2', 'w3-3')
    w.either(('w3-1', 'w3-2'), ('w3-2', 'w3-3'))
    w.bend('w3-3', 'w3-4', [(200, 160)], r=14)
    w.chain('w3-4', 'tienda')
    w.chain('w3-4', 'w3-5', 'w3-6', 'w3-7', 'w3-8', 'castillo-final', 'tuberia-verde')
    w.path('w3-3', 'rio', move='swim')
    return w


def world4():
    """El infierno: se llega por el rincon azul de abajo (la tuberia verde de W1X). Los caminos cerrados estan tapados por las
    mismas rocas del dibujo (`rocks`), solo en el suelo: ni en la lava ni donde va un puente o una escalera."""
    w = Drawn('world4', 'w4-1', fixed=True)
    w.roads('FFE8B8', bridge=True, holds=True, zones=[{'x': 88, 'y': 126, 'w': 40, 'h': 42, 'color': '304068'}])
    w.terrain(['505050'], ['080008', '000000', 'FFE8B8', 'FF7848', 'FF8860'])
    w.warp('tuberia-w1x', 104, 152, w1.PIPE_LOOK, 'world1x')
    w.level('w4-1', 104, 104, look=LEVEL_RED, unlocked=True, unlocks=['w4-2', 'w4-8'])
    w.level('w4-2', 72, 104, unlocks=['w4-3'])
    w.level('w4-3', 72, 152, unlocks=['w4-4'])
    w.level('w4-4', 40, 152, look=HOUSE, unlocks=['w4-5'])
    w.level('w4-5', 40, 104, unlocks=['castillo'])
    w.level('castillo', 40, 40, look=k.CLASSIC_CASTLE, unlocks=['w4-6'], name='Ash Castle')
    w.level('w4-6', 112, 40, unlocks=['w4-7'])
    w.level('w4-7', 168, 40, unlocks=['castillo-final'])
    w.level('castillo-final', 200, 40, look=k.smw_castle(4, 'l'), unlocks=['estrella', 'tuberia'], name='Inferno Castle')
    w.warp('estrella', 200, 12, k.STAR, 'world5')
    w.level('w4-8', 184, 104, unlocks=['palacio'])
    w.level('palacio', 212, 104, look=k.switch('red'), name='Red Switch')
    w.gray(208, 152)
    w.chain('tuberia-w1x', 'w4-1', 'w4-2', 'w4-3', 'w4-4', 'w4-5', 'castillo', 'w4-6', 'w4-7', 'castillo-final', 'estrella')
    w.chain('w4-1', 'w4-8', 'palacio')
    w.bend('w4-8', 'tuberia', [(184, 152)], r=2)
    w.own_packed.append(('props', [('rock', cut_out(w.canvas, 16, 56, (176, 168, 176)))]))
    w.extra['rocks'] = {'image': 'overworld/world4/props', 'land': ['rock'], 'skip': [[174, 120, 20, 14]]}  # ahi, los agarres
    return w


def world5():
    """La fortaleza, con un trozo a la izquierda al que solo se llega desde W2X: las dos tuberias moradas van alli (la de la
    izquierda es la de llegada, y la otra, la de ida) y abajo hay una tienda de Gaster."""
    w = Drawn('world5', 'w5-1', fixed=True)
    w.roads('406078', holds=True)
    w.terrain(['707070'], ['000000', 'F8F8F8', 'F878F0'])
    w.warp('estrella-w4', 252, 112, k.STAR, 'world4')
    w.level('w5-1', 224, 112, look=k.SECRET, unlocked=True, unlocks=['w5-2'])
    w.gray(176, 144)
    w.level('w5-2', 176, 84, unlocks=['w5-3'])
    w.level('w5-3', 176, 112, look=HOUSE, unlocks=['w5-4'])
    w.level('w5-4', 96, 97, unlocks=['palacio', 'w5-5'])
    w.level('palacio', 96, 152, look=k.switch('blue'), name='Blue Switch')
    w.level('w5-5', 116, 36, unlocks=['w5-6'])
    w.level('w5-6', 192, 44, unlocks=['castillo'])
    w.level('castillo', 240, 44, look=k.smw_castle(5, 'l'), unlocks=['estrella', 'tuberia'], name='Iron Fortress')
    w.warp('estrella', 240, 14, k.STAR, 'world2x')
    w.warp('morada-llegada', 34, 20, PIPE_PURPLE, 'world2x', pair='morada-ida')  # la abre su pareja
    w.level('w5-7', 20, 66, look=LEVEL_RED, unlocked=True, unlocks=['tienda', 'morada-ida'])
    w.warp('morada-ida', 80, 20, PIPE_PURPLE, 'world2x', pair='morada-llegada')
    w.node('tienda', 20, 112, "Gaster's Shop", kind='shop', look=dict(w1.SHOP_LOOK))
    w.nodes[-1]['shop'] = 'gaster_w5'
    w.path('estrella-w4', 'w5-1')
    w.bend('w5-1', 'w5-2', [(224, 84)], r=12)
    w.path('w5-2', 'w5-3')
    w.bend('w5-3', 'w5-4', [(156, 108), (136, 99), (120, 97)], r=12)
    w.path('w5-4', 'palacio')
    w.bend('w5-4', 'w5-5', [(101, 82), (116, 60)], r=10)
    w.bend('w5-5', 'w5-6', [(156, 35), (170, 43)], r=10)
    w.chain('w5-6', 'castillo', 'estrella')
    w.bend('w5-1', 'tuberia', [(224, 144)], r=14)
    w.bend('morada-llegada', 'w5-7', [(20, 20)], r=6)
    w.bend('w5-7', 'morada-ida', [(48, 66), (80, 38)], r=12)
    w.path('w5-7', 'tienda')
    return w


def world6():
    """El bosque, una isla del mapa principal. Es la de antes del 13/12/2026 (el usuario la prefirio a la de costa
    irregular), con el mar en medio en vez del lago: entra por un canal que el camino de abajo cruza por un puente.
    Las orillas del canal van en x multiplo de 8 (176 y 200): asi los troncos del puente salen enteros. Del castillo se
    sube por la arboleda y un puente a W7, que esta justo encima. En la pared de la laguna esta la cueva del rio de W3: se llega
    o se sale por ella desde `w6-5`, y por eso los caminos hasta el se abren por los dos lados (`either`)."""
    w = Drawn('world6', 'w6-1')
    # la llegada desde W1: se sale nadando por abajo, y BF entra por aqui al venir del castillo del islote
    w.exit('salida-sur', 44, 196, 'world1')
    w.level('w6-1', 44, 162, unlocked=True, unlocks=['w6-2'])
    w.level('w6-2', 44, 82, look=k.LEVEL, unlocks=['w6-3'])
    w.gray(44, 36)
    w.level('w6-3', 126, 40, look=BIG_RED, unlocks=['w6-4', 'w6-5', 'w6-2'])
    w.level('w6-4', 212, 76, unlocks=['tienda'])
    w.level('w6-5', 160, 112, look=LEVEL_RED, unlocked=True, unlocks=['castillo', 'cueva-rio', 'w6-3'])
    w.exit('cueva-rio', 160, 66, 'world3')
    w.node('tienda', 212, 182, "Gaster's Shop", kind='shop', look=w1.SHOP_LOOK)
    w.nodes[-1]['shop'] = 'gaster_w6'
    w.level('castillo', 272, 112, look=k.smw_castle(6, 'l'), unlocks=['salida-norte', 'tuberia'], name='Forest Castle')
    w.exit('salida-norte', 272, -16, 'world7')  # en medio del puente
    w.path('salida-sur', 'w6-1', move='swim')
    w.path('w6-1', 'w6-2', move='swim')  # a nado hasta el acantilado y por la escalera arriba
    w.path('w6-2', 'tuberia')
    w.path('w6-2', 'w6-3', [[90, 82], [90, 40]])
    # las dos ramas del anillo se cruzan sin nodo: la de la derecha baja a la tienda y la de abajo sigue al castillo
    w.bend('w6-3', 'w6-4', [(212, 40)], r=20)
    w.bend('w6-3', 'w6-5', [(126, 112)], r=20)
    w.path('w6-4', 'tienda', move='swim')
    w.chain('w6-5', 'castillo', 'salida-norte')
    w.path('cueva-rio', 'w6-5', move='swim')
    w.either(('w6-1', 'w6-2'), ('w6-2', 'w6-3'), ('w6-3', 'w6-5'))

    w.props('smw_forest',
            tree_round=[(76, 7), (188, 7, 1), (12, 8, 1), (99, 8), (159, 9), (118, 9), (202, 10), (241, 21, 1), (64, 33, 1), (235, 34, 1),
                        (223, 36), (58, 46), (240, 48), (101, 54), (13, 57), (286, 60), (247, 62), (238, 70)],
            bush_tall=[(142, 27), (158, 27), (96, 48), (218, 50), (280, 56), (259, 60), (133, 66), (14, 86), (56, 88), (66, 88), (24, 88),
                       (236, 99), (252, 121), (289, 121), (158, 122), (54, 152), (57, 163)],
            stone_post=[(58, 36), (106, 48), (135, 78), (90, 89), (284, 121)],
            hill_eyes_small=[(68, 62), (218, 92), (142, 118), (220, 119)],
            rock_wedge=[(120, 118)], rock_small=[(80, 88)], pebbles=[(178, 27)], pond_small=[(279, 72)],
            rock_sea=[(70, 116), (-2, 128), (84, 144), (292, 162), (120, 170), (274, 170), (132, 182)])
    w.props('mm_forest',
            tree_small=[(62, 8), (173, 8), (235, 9, 1), (247, 9, 1), (145, 9), (135, 10), (86, 10, 1), (223, 13), (252, 13),
                        (286, 15, 1), (16, 18, 1), (60, 21, 1), (221, 21, 1), (231, 24), (11, 27), (286, 34), (16, 39, 1), (229, 46, 1),
                        (10, 47), (286, 49, 1), (231, 61, 1), (101, 63), (11, 70, 1), (286, 71, 1), (227, 72, 1), (101, 74, 1),
                        (105, 112, 1)],
            bush_pair=[(103, 91, 1)], bush_round=[(274, 125)])
    for x, y, flip in ((174, 47, False), (104, 176, True), (0, 158, False)):  # peces; el primero, en el mar de en medio
        w.sprite('overworld/world1/fish', 'idle', x, y, fps=8, flip=flip)
    return w


def world7():
    """El bosque oscuro, la isla de encima de W6: se llega por el puente que sube de el. El camino de la entrada pasa por
    debajo del puente de troncos. Los caminos cerrados estan tapados por arboles (`rocks`, como las rocas de W2), salvo al pie
    del castillo y a su derecha (`skip`: los dos que tacho el usuario). Del nivel rojo de arriba se sale por entre los arboles
    a la costa y se nada a W8; como tambien se llega por ahi, los caminos de antes se abren por los dos lados (`either`)."""
    w = Drawn('world7', 'w7-1')
    ox, oy = 24, 16
    at = lambda x, y: (x + ox, y + oy)
    w.roads('E0B850', bridge=True, holds=True, bridges=[[ox + 144, oy + 80, 64, 16]])
    w.terrain(['B09030', '907020'], ['000000', '0D0C0D', 'F8F8F8'])
    w.exit('salida-sur', 208, 230, 'world6')  # en medio del puente
    w.level('w7-1', *at(184, 152), unlocked=True, unlocks=['w7-2'])
    w.level('w7-2', *at(152, 24), unlocks=['w7-3'])
    w.level('w7-3', *at(104, 24), unlocks=['w7-4', 'w7-2'])
    w.level('w7-4', *at(56, 24), look=LEVEL_RED, unlocked=True, unlocks=['w7-5', 'salida-norte', 'w7-3'])
    w.exit('salida-norte', 80, -28, 'world8')
    w.gray(*at(16, 24))
    w.level('w7-5', *at(40, 88), unlocks=['w7-6'])
    w.level('w7-6', *at(40, 152), look=LEVEL_RED, unlocks=['w7-7', 'tuberia-oscura'])
    w.warp('tuberia-oscura', *at(8, 152), PIPE_DARK, 'world10')
    w.level('w7-7', *at(120, 152), unlocks=['castillo'])
    w.level('castillo', *at(120, 88), look=k.smw_castle(7, 'r'), unlocks=['estrella-w11', 'tuberia'], name='Dark Forest Castle')
    w.warp('estrella-w11', *at(228, 88), k.STAR, 'world11')
    w.path('salida-sur', 'w7-1')
    w.bend('w7-1', 'w7-2', [at(184, 24)], r=30)
    w.chain('w7-2', 'w7-3', 'w7-4', 'tuberia')
    w.path('w7-4', 'salida-norte', move='swim')
    w.either(('w7-1', 'w7-2'), ('w7-2', 'w7-3'), ('w7-3', 'w7-4'))
    w.bend('w7-4', 'w7-5', [at(56, 40), at(40, 68)], r=10)
    w.chain('w7-5', 'w7-6', 'w7-7', 'castillo', 'estrella-w11')
    w.path('w7-6', 'tuberia-oscura')
    tree = w.canvas[96:112, 40:56].copy()  # uno de los arboles del propio dibujo, sin el suelo de alrededor
    tree[(tree[:, :, 1] > 60) & (tree[:, :, 0] < 12)] = 0
    w.own_packed.append(('props', [('tree', Image.fromarray(tree))]))
    w.extra['rocks'] = {'image': 'overworld/world7/props', 'land': ['tree'], 'spacing': 14,
                        'skip': [[130, 110, 28, 18], [160, 94, 18, 18], [64, 0, 32, 18]]}
    return w


def world8():
    """W8, las islas tropicales: la captura entera, en el mapa principal, a la derecha de W1X. Se llega a nado desde la isla de la
    estrella de W1X o desde W7, que esta justo debajo: del agua se trepa al anillo, y por eso sus caminos se abren por los dos
    lados (`either`). En la isla del interruptor esta la tienda de Gaster y, del anillo, sale hacia arriba el puente a W9.
    Musica provisional: la de W6."""
    w = Drawn('world8', 'w8-1')
    w.roads('F8E8B0')
    w.terrain(['E89860'], ['0D0C0D', 'F0F0F0'])
    w.exit('entrada', -12, 80, 'world1x')
    w.level('w8-1', 32, 80, look=LEVEL_RED, unlocked=True, unlocks=['w8-2', 'palacio'])
    w.level('palacio', 32, 32, look=k.switch('orange'), name='Orange Switch')
    w.node('tienda', 32, 136, "Gaster's Shop", kind='shop', look=dict(w1.SHOP_LOOK))
    w.nodes[-1]['shop'] = 'gaster_w8'
    w.level('w8-2', 112, 80, unlocks=['w8-3'])
    w.level('w8-3', 112, 112, look=LEVEL_RED, unlocked=True, unlocks=['castillo-final', 'w8-5', 'w8-2'])
    w.exit('salida-sur', 68, 176, 'world7')
    w.level('castillo-final', 176, 112, look=k.smw_castle(8, 'l'), unlocks=['w8-4', 'tuberia'], name='Lagoon Castle')
    w.level('w8-4', 176, 48, unlocks=['puente-w9'])
    w.exit('puente-w9', 208, -10, 'world9')
    w.gray(112, 46)
    # el nodo de la isla de la tienda (23/12/2026, edicion del usuario): sin puente entre w8-1 y la tienda
    w.level('w8-5', 68, 136, look=MID, unlocked=True, unlocks=['tienda', 'w8-3', 'salida-sur'])
    w.path('entrada', 'w8-1', move='swim')
    w.path('w8-1', 'w8-2', move='swim')
    w.path('palacio', 'w8-1')
    w.chain('tuberia', 'w8-2', 'w8-3', 'castillo-final', 'w8-4')
    w.bend('w8-4', 'puente-w9', [(208, 48)], r=2)
    w.path('w8-5', 'tienda')
    w.path('salida-sur', 'w8-5', move='swim')
    w.bend('w8-5', 'w8-3', [(94, 136), (94, 150), (112, 150)], r=5, move='swim', by='*')
    w.either(('w8-1', 'w8-2'), ('w8-2', 'w8-3'))
    w.props('smw_green', rock_sea=[(66, 20), (120, 0), (206, 90), (44, 172, True), (150, 146)])
    for x, y, flip in ((62, 44, True), (196, 118, False)):
        w.sprite('overworld/world1/fish', 'idle', x, y, fps=8, flip=flip)
    return w


def world9():
    """W9, la montana de las cataratas: la captura entera, con el cielo detras. Se llega por abajo, por el puente que sube de
    W8, y acaba en la cueva, con la estrella que lleva a la isla de W13. Musica provisional: la de W11."""
    w = Drawn('world9', 'w9-1', fixed=True)
    w.falls()
    w.roads('A090D0', bridge='overworld/smw_bridge_h_w4', zones=[{'x': 184, 'y': 70, 'w': 32, 'h': 28, 'color': 'E8B850'}],
            bridges=[[176, 80, 8, 16]])
    w.terrain(['A090D0', '605088', 'E89860', 'D89860'], ['403870', '0D0C0D', 'F0F0F0', 'B8E0FF'],
              zones=[(146, 44, 18, 22, 'planks'),  # la cueva de la estrella: se entra andando
                     (104, 12, 32, 36, 'vine')])
    w.exit('entrada', 40, 176, 'world8')
    w.level('w9-1', 40, 140, unlocked=True, unlocks=['w9-2'])
    w.level('w9-2', 40, 104, look=LEVEL_RED, unlocks=['w9-3', 'palacio'])
    w.level('palacio', 32, 46, look=k.switch('purple'), name='Purple Switch')
    w.level('w9-3', 120, 104, unlocks=['castillo'])
    w.level('castillo', 168, 136, look=k.CLASSIC_CASTLE, unlocks=['w9-4'], name='Cascade Keep')
    w.level('w9-4', 200, 136, unlocks=['w9-5'])
    w.level('w9-5', 200, 87, unlocks=['w9-6'])  # en el cuadro de hierba
    w.level('w9-6', 152, 87, unlocks=['w9-7'])
    w.level('w9-7', 88, 87, unlocks=['castillo-final'])
    w.level('castillo-final', 120, 56, look=k.smw_castle(9, 'l'), unlocks=['estrella-w13', 'tuberia'], name='Glacier Castle')
    w.warp('estrella-w13', 152, 57, k.STAR, 'world13')
    w.gray(120, 16)  # encima de la colina, por la que BF trepa sin escalera (zona `vine`)
    w.chain('entrada', 'w9-1', 'w9-2', 'w9-3')
    w.bend('w9-2', 'palacio', [(40, 88), (32, 78)], r=4)
    w.bend('w9-3', 'castillo', [(120, 136)], r=14)
    w.chain('castillo', 'w9-4', 'w9-5', 'w9-6', 'w9-7')
    w.bend('w9-7', 'castillo-final', [(88, 56)], r=24)
    w.path('castillo-final', 'estrella-w13')
    w.path('castillo-final', 'tuberia')
    return w


def world10():
    """W10, el pantano de las tuberias viejas: la captura entera. Se llega por la tuberia verde oscura de W7, y el camino que
    sigue por la izquierda lleva a la ciudad de W1X. De `w10-4`, el nivel de la cienaga, se sale por la derecha y se trepa
    al interruptor cafe. Musica provisional: la de W3."""
    w = Drawn('world10', 'w10-1', fixed=True)
    w.roads('B8A868', holds='overworld/smw_holds')
    w.terrain(['94822A'], ['0D0C0D', 'A8A070', '489830'])
    w.warp('tuberia-w7', 8, 40, PIPE_DARK, 'world7')
    w.level('w10-1', 40, 40, unlocked=True, unlocks=['w10-2'])
    w.level('w10-2', 104, 40, unlocks=['castillo'])
    w.level('castillo', 168, 40, look=k.CLASSIC_CASTLE, unlocks=['w10-3'], name='Rusty Castle')
    w.level('w10-3', 168, 72, unlocks=['w10-4'])
    w.level('w10-4', 168, 136, look=LEVEL_RED, unlocks=['w10-5', 'palacio'])  # dentro de la cienaga
    w.level('w10-5', 104, 152, unlocks=['castillo-final'])
    w.level('castillo-final', 40, 152, look=k.smw_castle(10, 'l'), unlocks=['salida', 'tuberia'], name='Sunken Castle')
    w.exit('salida', -10, 152, 'world1x')
    w.level('palacio', 200, 64, look=k.switch('brown'), name='Brown Switch')
    w.gray(120, 80)
    w.chain('tuberia-w7', 'w10-1', 'w10-2', 'castillo', 'w10-3')
    w.path('w10-3', 'w10-4', move='swim')
    w.bend('w10-4', 'w10-5', [(136, 136), (122, 152)], 8, move='swim')
    w.chain('w10-5', 'castillo-final', 'salida')
    w.bend('w10-4', 'palacio', [(200, 136)], 8, move='swim')
    w.bend('w10-2', 'tuberia', [(104, 58), (120, 58)], 5)  # entre las tuberias viejas, la unica que funciona
    pipe = k.recolor(w1.sparrow_frame('overworld/pipegray', 'idle'), [(96, 72, 24), (152, 120, 56), (200, 168, 96), (232, 208, 144)])
    w.own_packed.append(('props', [('pipe', pipe)]))
    for x, y in ((32, 4), (64, 0), (144, 0), (176, 16), (208, 32), (0, 64), (64, 64), (32, 80), (112, 112)):
        w.sprite('overworld/world10/props', 'pipe', x, y)
    return w


def world11():
    """La montana nevada. Del nivel de antes del primer castillo, por una tuberia helada, se va a la isla nevada de W1X; como
    tambien se llega por ahi, los caminos de antes se abren por los dos lados (`either`)."""
    w = Drawn('world11', 'w11-1', fixed=True)
    w.roads('B8B0E8', holds=True)
    w.terrain(['ECE2E8'], ['484068'])
    w.warp('estrella', 24, 136, k.STAR, 'world7')
    w.level('w11-1', 88, 136, unlocked=True, unlocks=['w11-2'])
    w.level('w11-2', 152, 136, unlocks=['w11-3'])
    w.level('w11-3', 184, 56, look=LEVEL_RED, unlocked=True, unlocks=['castillo', 'tuberia-helada', 'w11-2'])
    w.warp('tuberia-helada', 212, 56, PIPE_ICE, 'world1x')
    w.level('castillo', 136, 56, look=k.CLASSIC_CASTLE, unlocks=['w11-4'], name='Frost Castle')
    w.level('w11-4', 136, 88, look=HOUSE, unlocks=['w11-5'])
    w.level('w11-5', 56, 88, unlocks=['castillo-final'])
    w.gray(28, 88)
    w.level('castillo-final', 56, 32, look=k.smw_castle(11, 'r'), unlocks=['estrella-w12', 'tuberia'], name='Snow Tower')
    w.warp('estrella-w12', 104, 32, k.STAR, 'world12')
    w.chain('estrella', 'w11-1', 'w11-2')
    w.bend('w11-2', 'w11-3', [(184, 136)], r=20)
    w.chain('w11-3', 'castillo', 'w11-4', 'w11-5', 'castillo-final', 'estrella-w12')
    w.path('w11-5', 'tuberia')
    w.path('w11-3', 'tuberia-helada')
    w.either(('w11-1', 'w11-2'), ('w11-2', 'w11-3'))
    return w


def world12():
    """El camino de estrellas: del castillo se trepa por la enredadera a la luna y se cruza el puente de cristal. Del nivel del
    puente cuelga otra enredadera hasta una meseta, con la estrella que lleva a la isla de W1X de la que se nada a W8."""
    w = Drawn('world12', 'w12-1', fixed=True)
    # las dos enredaderas no estan en el terreno: son parte de su camino, y salen con el (el usuario, 13/12/2026)
    w.roads('483870', bridge=True, vine='overworld/smw_vine_w12')
    w.terrain(['A890D0'], ['281848', '302048', '000000'], zones=[(16, 48, 16, 80, 'vine'), (8, 24, 24, 24, 'planks'), (96, 46, 16, 20, 'vine')])
    w.warp('estrella', 200, 136, k.STAR, 'world11')
    w.level('w12-1', 152, 136, unlocked=True, unlocks=['w12-2'])
    w.level('w12-2', 120, 136, unlocks=['w12-3'])
    w.gray(120, 106)
    w.level('w12-3', 88, 136, unlocks=['castillo'])
    w.level('castillo', 24, 152, look=k.smw_castle(12, 'r'), unlocks=['w12-4', 'tuberia'], name='Star Castle')
    w.level('w12-4', 24, 40, look=w1.HIDDEN_LOOK, unlocks=['w12-5'])  # la luna misma es el nivel: sin punto
    w.level('w12-5', 104, 40, look=LEVEL_RED, unlocks=['estrella-w2x', 'estrella-w1x'])
    w.warp('estrella-w2x', 184, 40, k.STAR, 'world2x')
    w.warp('estrella-w1x', 74, 72, k.STAR, 'world1x')
    w.chain('estrella', 'w12-1', 'w12-2', 'w12-3')
    w.path('w12-2', 'tuberia')
    w.bend('w12-3', 'castillo', [(72, 136), (40, 152)], r=6)
    w.chain('castillo', 'w12-4', 'w12-5', 'estrella-w2x')
    w.bend('w12-5', 'estrella-w1x', [(104, 72)], r=2)
    return w


def world13():
    """W13, el valle de lava: la captura entera. Se llega por el camino de la derecha desde el hueco de W1X, y la escalera de
    arriba lleva al de W2X. A la isla se llega por su estrella, desde la cueva de W9, y el camino de detras del castillo de
    Bowser lleva al Lost World. Musica provisional: la de W4."""
    w = Drawn('world13', 'w13-1', fixed=True)
    w.roads('444044', holds='overworld/smw_holds', zones=[{'x': 72, 'y': 0, 'w': 80, 'h': 114, 'color': 'FFE4AC'}])
    w.terrain(['505050', '3C0400'], ['0D0C0D', '200400', 'FF7040', 'F04818'], zones=[(32, 0, 16, 33, 'vine')])
    w.exit('entrada', 232, 130, 'world1x')
    w.level('w13-1', 200, 120, unlocked=True, unlocks=['w13-2'])
    w.level('w13-2', 200, 88, unlocks=['w13-3'])
    w.level('w13-3', 168, 88, look=HOUSE, unlocks=['w13-4'])
    w.level('w13-4', 168, 152, unlocks=['w13-5'])
    w.level('w13-5', 136, 152, unlocks=['castillo'])
    w.level('castillo', 104, 152, look=k.CLASSIC_CASTLE, unlocks=['w13-6'], name='Ember Keep')
    w.level('w13-6', 40, 152, unlocks=['w13-7'])
    w.level('w13-7', 40, 120, unlocks=['castillo-final'])
    w.level('castillo-final', 40, 88, look=k.smw_castle(13, 'r'), unlocks=['escalera', 'tuberia'], name='Skull Castle')
    w.exit('escalera', 40, -10, 'world2x')
    w.warp('estrella', 88, 88, k.STAR, 'world9')
    w.level('castillo-isla', 120, 88, look=k.CLASSIC_CASTLE, unlocked=True, unlocks=['castillo-bowser'], name='Gate Castle')
    w.level('castillo-bowser', 120, 56, look=BOWSER_CASTLE, unlocks=['lost-world'], name="Bowser's Castle")
    w.exit('lost-world', 120, -10, 'worldl')
    w.bend('entrada', 'w13-1', [(214, 120)], 6)
    w.chain('w13-1', 'w13-2', 'w13-3', 'w13-4', 'w13-5', 'castillo', 'w13-6', 'w13-7', 'castillo-final', 'escalera')
    w.gray(200, 142)
    w.path('w13-1', 'tuberia')
    w.chain('estrella', 'castillo-isla', 'castillo-bowser', 'lost-world')
    fire = sprite_file('campfire.png')
    w.own_atlases.append(('fire', [('burn%04d' % i, fire.crop((16 * i, 0, 16 * i + 16, 16))) for i in range(3)]))
    w.own_packed.append(('props', [('skull', sprite_file('skull.png'))]))
    for x, y in ((0, 0), (48, 120), (144, 128), (176, 96), (208, 96)):
        w.sprite('overworld/world13/fire', 'burn', x, y, fps=8)
    for x, y, flip in ((0, 88, False), (96, 56, True), (128, 56, False), (176, 112, False), (208, 80, True)):
        w.sprite('overworld/world13/props', 'skull', x, y, flip=flip)
    return w


def world14():
    """El mundo final: se llega a pie desde la cueva de W2X (abajo a la izquierda) y no tiene salida. Musica
    provisional: la de W11 (la de la torre de Mario's Madness)."""
    w = Drawn('world14', 'w14-1', fixed=True)
    w.roads('E0C0A8', holds=True)
    w.terrain(['403C28'], ['000000'])
    w.exit('salida', 40, 176, 'world2x')
    w.level('w14-1', 40, 120, unlocked=True, unlocks=['w14-2'])
    w.level('w14-2', 8, 120, unlocks=['w14-3'])
    w.level('w14-3', 8, 88, look=HOUSE, unlocks=['w14-4'])
    w.level('w14-4', 8, 24, unlocks=['w14-5'])
    w.level('w14-5', 88, 40, unlocks=['castillo'])
    w.level('castillo', 88, 104, look=k.CLASSIC_CASTLE, unlocks=['w14-6'], name='Black Keep')
    w.level('w14-6', 88, 136, unlocks=['w14-7'])
    w.level('w14-7', 152, 152, unlocks=['w14-8'])
    w.level('w14-8', 184, 152, look=HOUSE, unlocks=['w14-9'])
    w.gray(212, 152)
    w.level('w14-9', 184, 104, unlocks=['castillo-14'])
    w.level('castillo-14', 152, 104, look=k.smw_castle(14, 'r'), unlocks=['castillo-final', 'tuberia'], name='Dread Castle')
    w.level('castillo-final', 152, 56, look=DARK_CASTLE, name="Bowser's Castle")
    w.chain('salida', 'w14-1', 'w14-2', 'w14-3', 'w14-4')
    w.bend('w14-4', 'w14-5', [(36, 24)], r=6)
    w.chain('w14-5', 'castillo', 'w14-6')
    w.bend('w14-6', 'w14-7', [(104, 136), (136, 152)], r=6)
    w.chain('w14-7', 'w14-8', 'tuberia')
    w.chain('w14-8', 'w14-9', 'castillo-14', 'castillo-final')
    return w


def skulls(w, x, y):
    """Las cuatro calaveras de la isla del hueco (W2X y W1X), que empieza en (x, y)."""
    for dx, dy, flip in ((26, 12, False), (56, 12, True), (17, 39, False), (65, 39, True)):
        w.sprite('overworld/%s/props' % w.name, 'skull', x + dx, y + dy, flip=flip)


def world1x():
    """W1X, el cruce del dibujo del usuario, con los colores del volcan rojo que fue W2: la tuberia de arriba viene de W3 y la
    de abajo lleva a W4; la ciudad en ruinas (del color de W10) es la llegada desde W10, y el hueco de la isla de las
    calaveras, la salida a W13. Cada isla, del color del mundo al que lleva: la nevada, a W11, y la morada (la de la estrella de
    W12), a nado, a W8. A `x1-4` se llega por varios lados: sus caminos los abre cualquiera de sus puntas (`either`). Musica
    provisional: la de W2."""
    w = Drawn('world1x', 'x1-1')
    w.roads('E8B880', bridge='overworld/smw_bridge_h_w4', holds='overworld/smw_holds_w4',
            zones=[{'x': 0, 'y': 0, 'w': 122, 'h': 145, 'color': 'B8A868'}, {'x': 90, 'y': 146, 'w': 66, 'h': 70, 'color': 'B8B0E8'},
                   {'x': 328, 'y': 56, 'w': 72, 'h': 60, 'color': '483870'}])
    w.terrain(['383438', '94822A'], ['0D0C0D', 'F0F0F0'])
    w.warp('tuberia-w3', 188, 94, w1.PIPE_LOOK, 'world3')
    w.level('x1-1', 188, 62, unlocked=True, unlocks=['x1-3'])
    w.level('x1-2', 140, 62, unlocked=True)  # en medio del puente
    w.exit('ciudad', 92, 62, 'world10')
    w.level('x1-3', 285, 122, unlocks=['hueco'])
    w.exit('hueco', 285, 54, 'world13')
    w.level('x1-4', 236, 174, look=LEVEL_RED, unlocked=True, unlocks=['tuberia-w4', 'tuberia-w11', 'x1-3'])  # en el agua
    w.warp('tuberia-w4', 236, 232, w1.PIPE_LOOK, 'world4')
    w.warp('tuberia-w11', 120, 174, PIPE_ICE, 'world11')
    w.warp('estrella-w12', 362, 80, k.STAR, 'world12')
    w.exit('salida-w8', 408, 32, 'world8', unlocked=True)
    w.path('tuberia-w3', 'x1-1')
    w.path('x1-1', 'x1-2')
    w.path('x1-2', 'ciudad')
    w.bend('x1-1', 'x1-3', [(234, 62), (234, 122)], r=12, move='swim')
    w.path('x1-3', 'hueco')
    w.bend('x1-3', 'x1-4', [(285, 174)], r=12, move='swim')
    w.path('x1-4', 'tuberia-w4', move='swim')
    w.path('tuberia-w11', 'x1-4', move='swim')
    w.bend('estrella-w12', 'salida-w8', [(408, 80)], r=10, move='swim')
    w.either(('x1-1', 'x1-2'), ('x1-1', 'x1-3'), ('x1-3', 'x1-4'))

    ruins = [('ruin%d' % i, sprite_file('ruins.png', (48 * i, 0, 48 * i + 48, 52))) for i in range(5)]
    red = mound([(112, 48, 52), (148, 70, 72), (184, 100, 100)])
    w.own_packed.append(('props', ruins + [('rock', red), ('skull', sprite_file('skull.png'))]))
    feet = ((20, 49), (63, 56), (38, 87), (28, 107), (65, 110))  # donde pisa cada edificio: x de la izquierda e y de la base
    for (name, image), (x, y) in zip(ruins, feet):
        w.sprite('overworld/world1x/props', name, x, y - image.height)
    for x, y in ((163, 36), (198, 32), (162, 74), (199, 78), (298, 110), (180, 222), (212, 236), (250, 238), (280, 220)):
        w.sprite('overworld/world1x/props', 'rock', x, y)
    skulls(w, 236, 0)
    w.props('smw_green', rock_sea=[(136, 24), (222, 18), (136, 118), (58, 168), (306, 172), (306, 236, True), (140, 226),
                                   (60, 236, True), (200, 142)])
    for x, y, flip in ((216, 96, False), (20, 170, True), (330, 140, True), (110, 236, False)):
        w.sprite('overworld/world1/fish', 'idle', x, y, fps=8, flip=flip)
    return w


def world2x():
    """W2X, en medio del mapa principal: dos islas con una estrella de llegada cada una (la de la derecha, desde W5; la
    de la L, desde W12), que acaban a nado en el mismo nivel del agua, y la cueva de Bowser, que lleva a W14 y no se ve hasta
    superar ese nivel: entonces sale del mar con un terremoto (`opens`). De W13 se llega
    por el hueco de la isla de las calaveras y se sigue, por el trozo de W5 que solo abren las tuberias moradas, al castillo
    de la isla de abajo (simetrica, con las rocas en medio), que tambien acaba en el nivel del agua. La isla de las calaveras
    es del color de la de W1X. Musica provisional: la del antiguo mundo de las estrellas (TH08)."""
    w = Drawn('world2x', 'x2-1')
    w.roads(holds='overworld/smw_holds', zones=[{'x': 291, 'y': 16, 'w': 95, 'h': 110, 'color': 'E8B880'}])
    w.terrain(['786848', '383438'], ['0D0C0D', 'F0F0F0'])
    w.warp('estrella-w5', 226, 78, k.STAR, 'world5')
    w.level('x2-1', 226, 124, unlocked=True, unlocks=['x2-2'])
    w.level('x2-2', 226, 174, unlocks=['castillo'])
    w.warp('estrella-w12', 137, 21, k.STAR, 'world12')
    w.level('x2-3', 87, 21, unlocked=True, unlocks=['x2-4'])
    w.level('x2-4', 34, 65, unlocks=['castillo'])
    w.level('x2-5', 113, 220, unlocked=True, unlocks=['castillo'])
    w.exit('cueva', 113, 136, 'world14')
    w.exit('hueco', 341, 72, 'world13')
    w.level('x2-6', 341, 220, unlocked=True, unlocks=['morada-ida'])
    w.warp('morada-ida', 268, 252, PIPE_PURPLE, 'world5', pair='morada-llegada')
    w.warp('morada-llegada', 186, 252, PIPE_PURPLE, 'world5', pair='morada-ida')  # la abre su pareja
    # el castillo, hundido en el agua (23/12/2026): su atlas, images/overworld/nodes/smw_sunk_castle (maqueta castillo.py)
    w.level('castillo', 113, 164, look=SUNK_CASTLE, unlocks=['cueva'], name='Fossil Castle')
    w.chain('estrella-w5', 'x2-1', 'x2-2')
    w.path('estrella-w12', 'x2-3')
    w.bend('x2-3', 'x2-4', [(34, 21)], r=16)
    # el nivel del agua lo abre cualquiera de los tres lados; el camino de los otros, solo su propio ultimo nivel
    w.bend('x2-2', 'castillo', [(153, 174), (153, 164)], r=5, move='swim', by='x2-2')
    w.bend('x2-4', 'castillo', [(34, 164)], r=14, move='swim', by='x2-4')
    w.path('x2-5', 'castillo', move='swim')
    w.paths[-1]['unlockedBy'] = 'x2-5'
    w.path('castillo', 'cueva', move='swim')
    w.path('hueco', 'x2-6', move='swim')
    w.bend('x2-6', 'morada-ida', [(341, 252)], r=14)
    w.path('morada-llegada', 'x2-5')
    z = w.paths[-1]  # espejo del camino de la otra tuberia
    z['points'] = [[round(454 - x, 1), y] for x, y in next(q for q in w.paths if q['a'] == 'x2-6' and q['b'] == 'morada-ida')['points'][::-1]]
    cx, cy = 113, 112  # encima del castillo: el camino sube recto
    for dx, dy in ((0, -42), (-16, -34), (16, -34), (-32, -18), (32, -18), (-48, -2), (48, -2), (-48, 14), (48, 14),
                   (-40, 30), (40, 30), (-24, 38), (24, 38)):
        w.sprite('overworld/props/smw_green', 'rock_sea', cx + dx - 8, cy + dy - 8, opens='cueva')
    w.sprite('overworld/props/smw_green', 'bowser_valley', cx - 24, cy - 26, opens='cueva')
    for i, tile in enumerate(('tile0061', 'tile0062')):  # el barco hundido, como el de W1
        w.sprite('overworld/og_mario/level_tiles', tile, 158 + 16 * i, 151)
    tones = [(152, 72, 40), (184, 104, 72), (216, 136, 104)]
    w.own_packed.append(('props', [('rock', mound(tones)), ('skull', sprite_file('skull.png'))]
                         + [(name, k.recolor(k.prop_frame('smw_desert', prop), tones)) for name, prop in (('small', 'rock_small'), ('pebbles', 'pebbles'))]))
    # entre las dos tuberias no se pasa andando: un desprendimiento, con piedras sueltas alrededor
    # las piedras de la isla de abajo (23/12/2026): cada una con su pareja al otro lado, y dos en el eje
    ancho = dict((n, f.size[0]) for n, f in w.own_packed[-1][1])
    piedras = [('rock', 89, 209), ('small', 97, 227), ('pebbles', 98, 243), ('small', 123, 204), ('rock', 130, 213), ('pebbles', 127, 231),
               ('small', 143, 239), ('pebbles', 207, 238), ('rock', 202, 244), ('small', 211, 259)]
    piedras += [(n, 454 - x - ancho[n] + 1, y) for n, x, y in piedras] + [('rock', 227 - ancho['rock'] // 2, 234), ('rock', 227 - ancho['rock'] // 2, 249)]
    for name, x, y in sorted(piedras, key=lambda v: v[2]):
        w.sprite('overworld/world2x/props', name, x, y)
    skulls(w, 291, 18)
    return w


def world3x():
    """W3X, el final de la vuelta secreta, en el mapa principal, debajo de W1: de la tuberia dorada del Lost World se va, por las
    setas, a nado y por el castillo, al islote de donde se sube a la casa azul en la que empezo la partida. Del dibujo del
    usuario. Musica provisional: la de W11."""
    w = Drawn('world3x', 'x3-1')
    w.roads(zones=[{'x': 16, 'y': 7, 'w': 240, 'h': 137, 'color': 'B8B0E8'}])
    w.terrain(['ECE2E8', 'D89860'], ['0D0C0D', 'F0F0F0'], zones=[(36, 0, 8, 7, 'planks')])  # el borde del islote, aun en la pared de W1
    w.warp('tuberia', 232, 97, PIPE_GOLD, 'worldl')
    w.level('x3-1', 200, 97, unlocked=True, unlocks=['x3-2'])
    w.level('x3-2', 168, 97, look=MUSHROOMS, unlocks=['castillo'])
    w.level('castillo', 40, 97, look=LOST_CASTLE, unlocks=['x3-3'], name='Homeward Castle')
    w.level(MOUND_NODE, 40, 20, unlocks=['salida-w1'])
    w.lift('mound', *MOUND, opens=MOUND_NODE)
    w.exit('salida-w1', 40, 5, 'world1')
    w.chain('tuberia', 'x3-1', 'x3-2')
    w.path('x3-2', 'castillo', move='swim')
    w.chain('castillo', 'x3-3', 'salida-w1')
    w.props('smw_green', rock_sea=[(112, 74)] + [(x, 62) for x in (136, 160, 184, 208, 232)])
    w.sprite('overworld/world1/fish', 'idle', 78, 34, fps=8)
    return w


def worldl():
    """El Lost World: el dibujo de la captura del usuario, con las mismas vueltas y menos nodos. Se llega por detras del castillo
    de Bowser de W13 y acaba en el interruptor negro y la tuberia dorada a W3X. BF anda mas deprisa, que hay poco que pisar. Musica
    provisional: la de W2X."""
    w = Drawn('worldl', 'wl-1', fixed=True)
    w.walk_speed = 72
    w.twinkle()
    w.roads('487884')
    w.terrain(['FF00FF'], ['F0F0F0'])  # sin paredes: el negro es el suelo
    w.exit('entrada', 8, 176, 'world13')
    w.level('wl-1', 8, 80, unlocked=True, unlocks=['wl-2'])
    w.level('wl-2', 40, 64, unlocks=['wl-3'])
    w.level('wl-3', 104, 32, unlocks=['wl-4'])
    w.level('wl-4', 152, 64, unlocks=['castillo'])
    w.level('castillo', 208, 32, look=LOST_CASTLE, unlocks=['palacio'], name='Lost Castle')
    w.level('palacio', 208, 96, look=k.switch('black'), unlocks=['tuberia'], name='Black Switch')
    w.warp('tuberia', 168, 96, PIPE_GOLD, 'world3x')
    w.path('entrada', 'wl-1')
    w.bend('wl-1', 'wl-2', [(8, 32), (40, 32)], r=1)
    w.bend('wl-2', 'wl-3', [(88, 64), (88, 32)], r=1)
    w.bend('wl-3', 'wl-4', [(120, 32), (120, 64)], r=1)
    w.bend('wl-4', 'castillo', [(152, 32)], r=1)
    w.chain('castillo', 'palacio', 'tuberia')
    return w


def worlds():
    """El Star Road (27/12/2026): el dibujo del usuario, el de Super Mario World. Cinco estrellas en las puntas y cinco niveles en un anillo
    cerrado, cada uno entre dos estrellas; en la punta de la montana, la que lleva a W13, que se abre al superar los cinco (`needLevels`) y a la que
    se trepa sin que se vea escalera, como a la tuberia gris de W9. El terreno y el cielo los saca de su dibujo tools/star_road_art.py. Las canciones
    las pondra el: de momento, el tutorial. Las estrellas de los otros mundos las puso tools/star_road.py."""
    w = Drawn('worlds', 'ws-1', fixed=True)
    w.roads('ECEC8D')
    w.terrain(['8D73BB', '4A336A'], ['6A62C5', '251F42', '7C96BB'], zones=[(118, 54, 36, 41, 'vine')])
    for star, x, y, world, pair in STAR_ROAD:
        w.warp(star, x, y, k.STAR, world, pair=pair)
    ring = [('ws-1', 104, 56, 'estrella-w2x', 'estrella-w12'), ('ws-2', 168, 56, 'estrella-w12', 'estrella-w10'),
            ('ws-3', 184, 88, 'estrella-w10', 'estrella-w9'), ('ws-4', 136, 104, 'estrella-w9', 'estrella-w2x-b'),
            ('ws-5', 88, 88, 'estrella-w2x-b', 'estrella-w2x')]
    for node, x, y, a, b in ring:
        w.node(node, x, y, 'Tutorial', song='tutorial', look=LEVEL_RED, unlocks=[a, b], unlocked=True)
    corner = {('ws-3', 'estrella-w9'): [(184, 104)], ('estrella-w2x-b', 'ws-5'): [(88, 104)]}
    for node, x, y, a, b in ring:
        for ends in ((a, node), (node, b)):
            w.bend(ends[0], ends[1], corner.get(ends, []), r=3)
    w.nodes[[n['id'] for n in w.nodes].index('estrella-w13')]['needLevels'] = 5
    w.path('ws-4', 'estrella-w13')
    return w


# las estrellas del Star Road: (id, x, y, mundo, estrella de alla)
STAR_ROAD = (('estrella-w2x', 56, 56, 'world2x', 'estrella-ws'), ('estrella-w12', 136, 24, 'world12', 'estrella-w1x'),
             ('estrella-w10', 216, 56, 'world10', 'estrella-ws'), ('estrella-w9', 216, 136, 'world9', 'estrella-w13'),
             ('estrella-w2x-b', 56, 136, 'world2x', 'estrella-ws-b'), ('estrella-w13', 136, 57, 'world13', 'estrella'))


WORLDS = {f.__name__: f for f in (world0, world1, world2, world3, world4, world5, world6, world7, world8, world9, world10, world11, world12, world13,
                                  world14, world1x, world2x, world3x, worldl, worlds)}


def main(args):
    dry, force = '--dry-run' in args, '--force' in args
    folder = args[args.index('--preview') + 1] if '--preview' in args else None
    names = [a for a in args if a in WORLDS] or list(WORLDS)
    for name in names:
        w = WORLDS[name]()
        if not dry and not force and w.edited_by_hand():
            print('%s.json se ha editado (en el editor o a mano): usa --force para sobrescribirlo.' % name)
            continue
        if not dry:
            w.write()
        if folder:
            w.preview(os.path.join(folder, name + '.png'))


if __name__ == '__main__':
    main(sys.argv[1:])
