"""Genera los mundos cuyo terreno es un dibujo aprobado por el usuario (13/12/2026): W0-W10, W-1, WA, WB y WX.

Uso:  python tools/build_drawn_worlds.py [world0 world5 ...] [--preview carpeta] [--dry-run] [--force]
Sin mundos, todos. Necesita Pillow y numpy (world_kit.py). Si un mundo se ha guardado desde el editor, no lo sobrescribe
salvo con --force.

Lee (art/overworld_source/terrain/):
  <mundo>.png      el terreno, sin caminos, nodos, puentes ni agarres; el agua, la lava y el cielo, transparentes
  <mundo>_bg.png   (W6-W10, WA y WB) los 4 fotogramas de lo que hay detras (liquido, cielo), uno debajo de otro
  ../sprites/      lo que no esta en las hojas de SMW: la calavera y la hoguera de WB, calcadas de la captura, y los cinco
                   edificios en ruinas de WX (ruins.png)
Escribe:
  assets/shared/overworlds/<mundo>.json
  assets/shared/images/overworld/<mundo>/tiles.* (y bg.* en W6-W10, WA y WB)
y lo copia a las builds que existan (export/*/...).

Los dibujos son las maquetas aprobadas (art/world_sketches/), hechas con tiles de Super Mario World a partir de las
capturas que mando el usuario. W0, W3, W6-W10, WA y WB son una pantalla fija (campo `camera`: lo que ensena la ventana del mapa a
zoom 3; W9 es algo mas ancho y la camara lo recorre); W1, W2, W4, W5, W-1 y WX comparten el mar (data/overworld_regions.json,
que escribe build_main_map.py).
W1 y W2 salen de las capturas de la pradera y del volcan: sus nodos y decorados van en las coordenadas de la captura, una
pantalla de SMW de 224x168 cuya esquina cae en `corner` del dibujo (`at`). WA y WB son la captura entera, tile a tile.
Los colores de cada terreno (que es pared, que es contorno) van en `terrain`, y el aspecto de sus caminos, en `roads`
(ver OverworldData.OverworldTerrainColors y OverworldRoadStyle). Los puentes y agarres con los colores de cada mundo los
hace build_road_sprites.py; el castillo de W10 y los carteles de W0, build_node_sprites.py.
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
BOWSER_CASTLE = {'image': 'overworld/nodes/smw_bowser_castle', 'anim': 'nosign', 'animDone': '', 'fps': 4}
DARK_CASTLE = {'image': 'overworld/nodes/smw_bowser_castle_dark', 'anim': 'idle', 'animDone': '', 'fps': 0}
MID = k.LEVEL_MID


class Drawn(k.World):
    """Un mundo con el terreno dibujado. `fixed`: una pantalla fija con su propio fondo (si lo tiene)."""

    def __init__(self, name, display, start, music=None, fixed=False):
        land = Image.open(os.path.join(TERRAIN, name + '.png')).convert('RGBA')
        super().__init__(name, land.width, land.height, 'desert', display, 'overworld/' + (music or name), SEA, start=start)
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

    def warp(self, node_id, x, y, look, world, title, unlocked=False, pair=''):
        """`pair`: la puerta de alla con la que hace pareja, si entre los dos mundos hay mas de una."""
        self.node(node_id, x, y, title, kind='warp', look=look, world=world, unlocked=unlocked)
        if pair:
            self.nodes[-1]['pair'] = pair

    def gray(self, x, y):
        """La tuberia gris al mundo principal: una por mundo, abierta desde el principio."""
        self.warp('tuberia', x, y, k.PIPE_GRAY, 'world0', 'Warp Zone', unlocked=True)

    def bend(self, a, b, middle, r=8, move='walk', by=''):
        """Un camino por los vertices de `middle`, con las esquinas redondeadas (radio r)."""
        at = {n['id']: (n['x'], n['y']) for n in self.nodes}
        self.path(a, b, k.rounded([at[a]] + middle + [at[b]], r=r), move=move)
        if by:
            self.paths[-1]['unlockedBy'] = by

    def chain(self, *ids):
        """Caminos rectos de cada nodo al siguiente."""
        for a, b in zip(ids, ids[1:]):
            self.path(a, b)

    def sprite(self, image, anim, x, y, fps=0, flip=False):
        self.extra_sprites.append({'image': image, 'anim': anim, 'fps': fps, 'x': x, 'y': y, 'flipX': flip, 'flipY': False,
                                   'scale': 1, 'alpha': 1, 'front': False})

    def props(self, atlas, **places):
        """Decorados de images/overworld/props/<atlas>, cada uno con sus sitios: (x, y) o, del reves, (x, y, True)."""
        for name, spots in places.items():
            for spot in spots:
                self.put(atlas, name, spot[0], spot[1], flip=len(spot) > 2)

    def at(self, x, y):
        """De las coordenadas de la captura a las del mundo."""
        return x + self.corner[0], y + self.corner[1]

    def exit(self, node_id, x, y, world, title, unlocked=False):
        """Una salida andando o a nado a otro mundo. Entre dos del mapa principal, cae en el mismo punto que la de vuelta. La
        que no abre ningun nivel de su mundo se abre al llegar desde el otro."""
        self.node(node_id, x, y, title, kind='exit', look=w1.HIDDEN_LOOK, world=world, unlocked=unlocked)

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
    """El hub: una pantalla con 10 tuberias grises (las impares arriba, las pares abajo), cada una con su cartel."""
    w = Drawn('world0', 'Warp Zone', 'cruce-1', fixed=True)
    w.walk_speed = 60
    up, lane, down = 56, 75, 97
    for i in range(5):
        x = 30 + 36 * i
        w.node('cruce-%d' % (i + 1), x, lane, 'Warp Zone', kind='empty', look=w1.HIDDEN_LOOK, unlocked=True)
        for n, y in ((2 * i + 1, up), (2 * i + 2, down)):
            w.warp('tuberia-%d' % n, x, y, k.PIPE_GRAY, 'world%d' % n, 'World %d' % n)
            w.path('cruce-%d' % (i + 1), 'tuberia-%d' % n)
            w.sprite('overworld/nodes/smw_sign', 'n%02d' % n, x + 10, y - 18)
        if i:
            w.path('cruce-%d' % i, 'cruce-%d' % (i + 1))
    return w


def world1():
    """La pradera de la captura del usuario y lo que se abre en el mar al acabar su castillo: el puente al islote de la
    casa, el nivel del agua (al norte W2; al este, el anillo de rocas), y el castillo del otro islote, de donde se sigue
    a W4."""
    w = Drawn('world1', 'World 1', 'w1-1')
    w.corner = (16, 112)
    w.keep = ('props', 'fish', 'ladder')  # los usan tambien otros mundos
    w.gray(*w.at(40, 88))
    w.level('w1-1', *w.at(40, 120), look=LEVEL_RED, unlocked=True, unlocks=['w1-2', 'palacio'])
    w.level('palacio', *w.at(8, 108), look=k.switch('yellow'), name='Yellow Switch')
    w.level('w1-2', *w.at(104, 120), look=YOSHI_HOUSE, unlocks=['w1-3'])
    w.level('w1-3', *w.at(152, 120), unlocks=['w1-4'])
    w.level('w1-4', *w.at(152, 88), unlocks=['w1-5'])
    w.level('w1-5', *w.at(200, 88), unlocks=['w1-6'])
    w.level('w1-6', *w.at(120, 56), unlocks=['castillo-final'])
    w.level('castillo-final', *w.at(72, 40), look=k.smw_castle(1, 'r'), unlocks=['w1-7'], name='Grass Castle', danmaku='conch')
    w.level('w1-7', 88, 42, look=HOUSE, unlocks=['w1-8'])
    w.level('w1-8', 88, 6, unlocks=['salida-norte', 'w1-9'])  # en el agua
    w.exit('salida-norte', 88, -8, 'world2', 'To World 2')
    w.level('w1-9', 188, 48, look=LEVEL_RED, unlocks=['castillo-islote'])  # en el anillo de rocas
    w.level('castillo-islote', 268, 48, look=k.CLASSIC_CASTLE, unlocks=['salida-este'], name='Islet Castle')
    w.exit('salida-este', 348, 38, 'world4', 'To World 4')

    w.chain('tuberia', 'w1-1', 'w1-2', 'w1-3', 'w1-4', 'w1-5')
    w.bend('w1-1', 'palacio', [w.at(24, 120), w.at(24, 108)], 6)
    w.bend('w1-5', 'w1-6', [w.at(200, 56)], 10)
    w.bend('w1-6', 'castillo-final', [w.at(120, 84), w.at(108, 100), w.at(82, 100), w.at(72, 84)], 4)
    w.path('castillo-final', 'w1-7')  # cruza el prado hacia el norte y, por un puente, llega al islote
    w.path('w1-7', 'w1-8', move='swim')
    w.path('w1-8', 'salida-norte', move='swim')
    w.bend('w1-8', 'w1-9', [(188, 6)], 14, move='swim')
    w.path('w1-9', 'castillo-islote', move='swim')
    w.bend('castillo-islote', 'salida-este', [(348, 48)], 8, move='swim')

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
    w = Drawn('world2', 'World 2', 'w2-1')
    w.corner = (8, 56)
    w.falls()
    w.roads('E8C890', holds='overworld/smw_holds')
    w.terrain(['422B1E'], ['0D0C0D', 'F0F0F0', 'A8D0F8'])
    w.exit('salida-sur', 48, 246, 'world1', 'To World 1', unlocked=True)
    w.level('w2-1', *w.at(40, 112), unlocked=True, unlocks=['w2-2'])
    w.level('w2-2', *w.at(104, 112), unlocks=['w2-3'])  # en el puente
    w.level('w2-3', *w.at(200, 144), unlocks=['castillo'])
    w.level('castillo', *w.at(200, 64), look=k.CLASSIC_CASTLE, unlocks=['w2-4', 'tuberia'], name='Falls Castle')
    # la gris solo se alcanza desde ese castillo: se abre con el, y entonces tambien la suya de W0
    w.warp('tuberia', *w.at(215, -4), k.PIPE_GRAY, 'world0', 'Warp Zone')
    w.level('w2-4', *w.at(136, 48), unlocks=['w2-5'])  # en el lago
    w.level('w2-5', *w.at(56, 32), look=LEVEL_RED, unlocks=['w2-6', 'palacio'])
    w.level('palacio', *w.at(56, 8), look=k.switch('green'), name='Green Switch')
    w.level('w2-6', *w.at(8, 32), unlocks=['castillo-final'])
    w.level('castillo-final', *w.at(8, 80), look=k.smw_castle(2, 'r'), unlocks=['tuberia-verde'], name='Cliff Castle', danmaku='turntable')
    w.warp('tuberia-verde', *w.at(8, 112), w1.PIPE_LOOK, 'world3', 'To World 3')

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
    que acaba en el castillo. La isla de en medio es la tienda de Gaster."""
    w = Drawn('world3', 'World 3', 'tuberia-w2', fixed=True)
    w.roads('304860', bridge=True, holds=True)
    w.terrain(['304860'], ['001028', 'B0E8F8'])
    w.warp('tuberia-w2', 8, 48, w1.PIPE_LOOK, 'world2', 'To World 2', unlocked=True)
    w.level('w3-1', 8, 128, unlocked=True, unlocks=['w3-2'])
    w.level('w3-2', 88, 160, unlocks=['w3-3'])
    w.gray(88, 134)
    w.level('w3-3', 168, 160, unlocks=['w3-4'])
    w.level('w3-4', 200, 96, look=LEVEL_RED, unlocks=['tienda', 'w3-5'])
    w.node('tienda', 120, 96, "Gaster's Shop", kind='shop', look=dict(w1.SHOP_LOOK))
    w.nodes[-1]['shop'] = 'gaster_w3'
    w.level('w3-5', 200, 16, unlocks=['w3-6'])
    w.level('w3-6', 152, 16, unlocks=['w3-7'])
    w.level('w3-7', 88, 16, look=HOUSE, unlocks=['w3-8'])
    w.level('w3-8', 40, 16, unlocks=['castillo-final'])
    w.level('castillo-final', 40, 48, look=k.smw_castle(3, 'r'), unlocks=['tuberia-verde'], name='Crystal Castle', danmaku='crystal')
    w.warp('tuberia-verde', 40, 80, w1.PIPE_LOOK, 'worldx', 'To World X')
    w.path('tuberia-w2', 'w3-1')
    w.bend('w3-1', 'w3-2', [(8, 160)], r=16)
    w.path('w3-2', 'tuberia')
    w.path('w3-2', 'w3-3')
    w.bend('w3-3', 'w3-4', [(200, 160)], r=14)
    w.chain('w3-4', 'tienda')
    w.chain('w3-4', 'w3-5', 'w3-6', 'w3-7', 'w3-8', 'castillo-final', 'tuberia-verde')
    return w


def world4():
    """El bosque, una isla del mapa principal. Es la de antes del 13/12/2026 (el usuario la prefirio a la de costa
    irregular), con el mar en medio en vez del lago: entra por un canal que el camino de abajo cruza por un puente.
    Las orillas del canal van en x multiplo de 8 (176 y 200): asi los troncos del puente salen enteros. Del castillo se
    sube por la arboleda y un puente a W5, que esta justo encima."""
    w = Drawn('world4', 'World 4', 'w4-1')
    # la llegada desde W1: se sale nadando por abajo, y BF entra por aqui al venir del castillo del islote
    w.exit('salida-sur', 44, 196, 'world1', 'To World 1', unlocked=True)
    w.level('w4-1', 44, 162, unlocked=True, unlocks=['w4-2'])
    w.level('w4-2', 44, 82, look=k.LEVEL, unlocks=['w4-3'])
    w.gray(44, 36)
    w.level('w4-3', 126, 40, look=BIG_RED, unlocks=['w4-4', 'w4-5'])
    w.level('w4-4', 212, 76, unlocks=['tienda'])
    w.level('w4-5', 160, 112, unlocks=['castillo'])
    w.node('tienda', 212, 182, "Gaster's Shop", kind='shop', look=w1.SHOP_LOOK)
    w.nodes[-1]['shop'] = 'gaster_w4'
    w.level('castillo', 272, 112, look=k.smw_castle(4, 'l'), unlocks=['salida-norte'], name='Forest Castle', danmaku='sentinel')
    w.exit('salida-norte', 272, -16, 'world5', 'To World 5')  # en medio del puente
    w.path('salida-sur', 'w4-1', move='swim')
    w.path('w4-1', 'w4-2', move='swim')  # a nado hasta el acantilado y por la escalera arriba
    w.path('w4-2', 'tuberia')
    w.path('w4-2', 'w4-3', [[90, 82], [90, 40]])
    # las dos ramas del anillo se cruzan sin nodo: la de la derecha baja a la tienda y la de abajo sigue al castillo
    w.bend('w4-3', 'w4-4', [(212, 40)], r=20)
    w.bend('w4-3', 'w4-5', [(126, 112)], r=20)
    w.path('w4-4', 'tienda', move='swim')
    w.chain('w4-5', 'castillo', 'salida-norte')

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
    for x, y, flip in ((161, 55, False), (104, 176, True), (0, 158, False)):  # peces; el primero, en el mar de en medio
        w.sprite('overworld/world1/fish', 'idle', x, y, fps=8, flip=flip)
    return w


def world5():
    """El bosque oscuro, la isla de encima de W4: se llega por el puente que sube de el. El camino de la entrada pasa por
    debajo del puente de troncos. Los caminos cerrados estan tapados por arboles (`rocks`, como las rocas de W2), salvo al pie
    del castillo y a su derecha (`skip`: los dos que tacho el usuario)."""
    w = Drawn('world5', 'World 5', 'w5-1')
    ox, oy = 24, 16
    at = lambda x, y: (x + ox, y + oy)
    w.roads('E0B850', bridge=True, holds=True, bridges=[[ox + 144, oy + 80, 64, 16]])
    w.terrain(['B09030', '907020'], ['000000', '0D0C0D', 'F8F8F8'])
    w.exit('salida-sur', 208, 230, 'world4', 'To World 4', unlocked=True)  # en medio del puente
    w.level('w5-1', *at(184, 152), unlocked=True, unlocks=['w5-2'])
    w.level('w5-2', *at(152, 24), unlocks=['w5-3'])
    w.level('w5-3', *at(104, 24), unlocks=['w5-4'])
    w.level('w5-4', *at(56, 24), look=LEVEL_RED, unlocks=['w5-5'])
    w.gray(*at(16, 24))
    w.level('w5-5', *at(40, 88), unlocks=['w5-6'])
    w.level('w5-6', *at(40, 152), look=LEVEL_RED, unlocks=['w5-7', 'tuberia-oscura'])
    w.warp('tuberia-oscura', *at(8, 152), PIPE_DARK, 'worlda', 'To World A')
    w.level('w5-7', *at(120, 152), unlocks=['castillo'])
    w.level('castillo', *at(120, 88), look=k.smw_castle(5, 'r'), unlocks=['estrella-w6'], name='Dark Forest Castle')
    w.warp('estrella-w6', *at(228, 88), k.STAR, 'world6', 'To World 6')
    w.path('salida-sur', 'w5-1')
    w.bend('w5-1', 'w5-2', [at(184, 24)], r=30)
    w.chain('w5-2', 'w5-3', 'w5-4', 'tuberia')
    w.bend('w5-4', 'w5-5', [at(56, 40), at(40, 68)], r=10)
    w.chain('w5-5', 'w5-6', 'w5-7', 'castillo', 'estrella-w6')
    w.path('w5-6', 'tuberia-oscura')
    tree = w.canvas[96:112, 40:56].copy()  # uno de los arboles del propio dibujo, sin el suelo de alrededor
    tree[(tree[:, :, 1] > 60) & (tree[:, :, 0] < 12)] = 0
    w.own_packed.append(('props', [('tree', Image.fromarray(tree))]))
    w.extra['rocks'] = {'image': 'overworld/world5/props', 'land': ['tree'], 'spacing': 14,
                        'skip': [[130, 110, 28, 18], [160, 94, 18, 18]]}
    return w


def world6():
    """El camino de estrellas: del castillo se trepa por la enredadera a la luna y se cruza el puente de cristal."""
    w = Drawn('world6', 'World 6', 'estrella', fixed=True)
    w.roads('483870', bridge=True)
    w.terrain(['A890D0'], ['281848', '302048', '000000'], zones=[(16, 56, 16, 78, 'vine'), (8, 24, 24, 32, 'planks')])
    w.warp('estrella', 200, 136, k.STAR, 'world5', 'To World 5', unlocked=True)
    w.level('w6-1', 152, 136, unlocked=True, unlocks=['w6-2'])
    w.level('w6-2', 120, 136, unlocks=['w6-3'])
    w.gray(120, 106)
    w.level('w6-3', 88, 136, unlocks=['castillo'])
    w.level('castillo', 24, 152, look=k.smw_castle(6, 'r'), unlocks=['w6-4'], name='Star Castle', danmaku='metronome')
    w.level('w6-4', 24, 40, look=w1.HIDDEN_LOOK, unlocks=['w6-5'])  # la luna misma es el nivel: sin punto
    w.level('w6-5', 104, 40, unlocks=['estrella-w7'])
    w.warp('estrella-w7', 184, 40, k.STAR, 'world7', 'To World 7')
    w.chain('estrella', 'w6-1', 'w6-2', 'w6-3')
    w.path('w6-2', 'tuberia')
    w.bend('w6-3', 'castillo', [(72, 136), (40, 152)], r=6)
    w.chain('castillo', 'w6-4', 'w6-5', 'estrella-w7')
    return w


def world7():
    """La montana nevada."""
    w = Drawn('world7', 'World 7', 'estrella', fixed=True)
    w.roads('B8B0E8', holds=True)
    w.terrain(['ECE2E8'], ['484068'])
    w.warp('estrella', 24, 136, k.STAR, 'world6', 'To World 6', unlocked=True)
    w.level('w7-1', 88, 136, unlocked=True, unlocks=['w7-2'])
    w.level('w7-2', 152, 136, unlocks=['w7-3'])
    w.level('w7-3', 184, 56, unlocks=['castillo'])
    w.level('castillo', 136, 56, look=k.CLASSIC_CASTLE, unlocks=['w7-4'], name='Frost Castle')
    w.level('w7-4', 136, 88, look=HOUSE, unlocks=['w7-5'])
    w.level('w7-5', 56, 88, unlocks=['castillo-final'])
    w.gray(28, 88)
    w.level('castillo-final', 56, 32, look=k.smw_castle(7, 'r'), unlocks=['estrella-w-1'], name='Snow Tower', danmaku='maestro')
    w.warp('estrella-w-1', 104, 32, k.STAR, 'worldm1', 'To World -1')
    w.chain('estrella', 'w7-1', 'w7-2')
    w.bend('w7-2', 'w7-3', [(184, 136)], r=20)
    w.chain('w7-3', 'castillo', 'w7-4', 'w7-5', 'castillo-final', 'estrella-w-1')
    w.path('w7-5', 'tuberia')
    return w


def world8():
    """El infierno: se llega por el rincon azul de abajo (la tuberia verde de WX). Los caminos cerrados estan tapados por las
    mismas rocas del dibujo (`rocks`), solo en el suelo: ni en la lava ni donde va un puente o una escalera."""
    w = Drawn('world8', 'World 8', 'tuberia-wx', fixed=True)
    w.roads('FFE8B8', bridge=True, holds=True, zones=[{'x': 88, 'y': 126, 'w': 40, 'h': 42, 'color': '304068'}])
    w.terrain(['505050'], ['080008', '000000', 'FFE8B8', 'FF7848', 'FF8860'])
    w.warp('tuberia-wx', 104, 152, w1.PIPE_LOOK, 'worldx', 'To World X', unlocked=True)
    w.level('w8-1', 104, 104, look=LEVEL_RED, unlocked=True, unlocks=['w8-2', 'w8-8'])
    w.level('w8-2', 72, 104, unlocks=['w8-3'])
    w.level('w8-3', 72, 152, unlocks=['w8-4'])
    w.level('w8-4', 40, 152, look=HOUSE, unlocks=['w8-5'])
    w.level('w8-5', 40, 104, unlocks=['castillo'])
    w.level('castillo', 40, 40, look=k.CLASSIC_CASTLE, unlocks=['w8-6'], name='Ash Castle')
    w.level('w8-6', 112, 40, unlocks=['w8-7'])
    w.level('w8-7', 168, 40, unlocks=['castillo-final'])
    w.level('castillo-final', 200, 40, look=k.smw_castle(8, 'l'), unlocks=['estrella'], name='Inferno Castle', danmaku='drum')
    w.warp('estrella', 200, 12, k.STAR, 'world9', 'To World 9')
    w.level('w8-8', 184, 104, unlocks=['palacio'])
    w.level('palacio', 212, 104, look=k.switch('red'), name='Red Switch')
    w.gray(208, 152)
    w.chain('tuberia-wx', 'w8-1', 'w8-2', 'w8-3', 'w8-4', 'w8-5', 'castillo', 'w8-6', 'w8-7', 'castillo-final', 'estrella')
    w.chain('w8-1', 'w8-8', 'palacio')
    w.bend('w8-8', 'tuberia', [(184, 152)], r=2)
    w.own_packed.append(('props', [('rock', cut_out(w.canvas, 16, 56, (176, 168, 176)))]))
    w.extra['rocks'] = {'image': 'overworld/world8/props', 'land': ['rock'], 'skip': [[174, 120, 20, 14]]}  # ahi, los agarres
    return w


def world9():
    """La fortaleza, con un trozo a la izquierda al que solo se llega desde W-1: las dos tuberias moradas van alli (la de la
    izquierda es la de llegada, y la otra, la de ida) y abajo hay una tienda de Gaster."""
    w = Drawn('world9', 'World 9', 'estrella-w8', fixed=True)
    w.roads('406078', holds=True)
    w.terrain(['707070'], ['000000', 'F8F8F8', 'F878F0'])
    w.warp('estrella-w8', 252, 112, k.STAR, 'world8', 'To World 8', unlocked=True)
    w.level('w9-1', 224, 112, look=k.SECRET, unlocked=True, unlocks=['w9-2'])
    w.gray(176, 144)
    w.level('w9-2', 176, 84, unlocks=['w9-3'])
    w.level('w9-3', 176, 112, look=HOUSE, unlocks=['w9-4'])
    w.level('w9-4', 96, 97, unlocks=['palacio', 'w9-5'])
    w.level('palacio', 96, 152, look=k.switch('blue'), name='Blue Switch')
    w.level('w9-5', 116, 36, unlocks=['w9-6'])
    w.level('w9-6', 192, 44, unlocks=['castillo'])
    w.level('castillo', 240, 44, look=k.smw_castle(9, 'l'), unlocks=['estrella'], name='Iron Fortress', danmaku='amp')
    w.warp('estrella', 240, 14, k.STAR, 'worldm1', 'To World -1')
    w.warp('morada-llegada', 34, 20, PIPE_PURPLE, 'worldm1', 'To World -1', pair='morada-ida')  # la abre su pareja
    w.level('w9-7', 20, 66, look=LEVEL_RED, unlocked=True, unlocks=['tienda', 'morada-ida'])
    w.warp('morada-ida', 80, 20, PIPE_PURPLE, 'worldm1', 'To World -1', pair='morada-llegada')
    w.node('tienda', 20, 112, "Gaster's Shop", kind='shop', look=dict(w1.SHOP_LOOK))
    w.nodes[-1]['shop'] = 'gaster_w9'
    w.path('estrella-w8', 'w9-1')
    w.bend('w9-1', 'w9-2', [(224, 84)], r=12)
    w.path('w9-2', 'w9-3')
    w.bend('w9-3', 'w9-4', [(156, 108), (136, 99), (120, 97)], r=12)
    w.path('w9-4', 'palacio')
    w.bend('w9-4', 'w9-5', [(101, 82), (116, 60)], r=10)
    w.bend('w9-5', 'w9-6', [(156, 35), (170, 43)], r=10)
    w.chain('w9-6', 'castillo', 'estrella')
    w.bend('w9-1', 'tuberia', [(224, 144)], r=14)
    w.bend('morada-llegada', 'w9-7', [(20, 20)], r=6)
    w.bend('w9-7', 'morada-ida', [(48, 66), (80, 38)], r=12)
    w.path('w9-7', 'tienda')
    return w


def world10():
    """El mundo final: se llega a pie desde la cueva de W-1 (abajo a la izquierda) y no tiene salida. Musica
    provisional: la de W7 (la de la torre de Mario's Madness)."""
    w = Drawn('world10', 'World 10', 'w10-1', music='world7', fixed=True)
    w.roads('E0C0A8', holds=True)
    w.terrain(['403C28'], ['000000'])
    w.node('salida', 40, 176, 'To World -1', kind='exit', look=w1.HIDDEN_LOOK, world='worldm1', unlocked=True)
    w.level('w10-1', 40, 120, unlocked=True, unlocks=['w10-2'])
    w.level('w10-2', 8, 120, unlocks=['w10-3'])
    w.level('w10-3', 8, 88, look=HOUSE, unlocks=['w10-4'])
    w.level('w10-4', 8, 24, unlocks=['w10-5'])
    w.level('w10-5', 88, 40, unlocks=['castillo'])
    w.level('castillo', 88, 104, look=k.CLASSIC_CASTLE, unlocks=['w10-6'], name='Black Keep')
    w.level('w10-6', 88, 136, unlocks=['w10-7'])
    w.level('w10-7', 152, 152, unlocks=['w10-8'])
    w.level('w10-8', 184, 152, look=HOUSE, unlocks=['w10-9'])
    w.gray(212, 152)
    w.level('w10-9', 184, 104, unlocks=['castillo-10'])
    w.level('castillo-10', 152, 104, look=k.smw_castle('_10', 'r'), unlocks=['castillo-final'], name='Dread Castle')
    w.level('castillo-final', 152, 56, look=DARK_CASTLE, name="Bowser's Castle")
    w.chain('salida', 'w10-1', 'w10-2', 'w10-3', 'w10-4')
    w.bend('w10-4', 'w10-5', [(36, 24)], r=6)
    w.chain('w10-5', 'castillo', 'w10-6')
    w.bend('w10-6', 'w10-7', [(104, 136), (136, 152)], r=6)
    w.chain('w10-7', 'w10-8', 'tuberia')
    w.chain('w10-8', 'w10-9', 'castillo-10', 'castillo-final')
    return w


def skulls(w, x, y):
    """Las cuatro calaveras de la isla del hueco (W-1 y WX), que empieza en (x, y)."""
    for dx, dy, flip in ((26, 12, False), (56, 12, True), (17, 39, False), (65, 39, True)):
        w.sprite('overworld/%s/props' % w.name, 'skull', x + dx, y + dy, flip=flip)


def worldm1():
    """W-1, en medio del mapa principal: dos islas con una estrella de llegada cada una (la de la derecha, desde W9; la
    de la L, desde W7), que acaban a nado en el mismo nivel del agua, y la cueva de Bowser, que lleva a W10. De WB se llega
    por el hueco de la isla de las calaveras y se sigue, por el trozo de W9 que solo abren las tuberias moradas, al castillo
    de la isla de abajo (simetrica, con las rocas en medio), que tambien acaba en el nivel del agua. La isla de las calaveras
    es del color de la de WX. Musica provisional: la del antiguo mundo de las estrellas (TH08)."""
    w = Drawn('worldm1', 'World -1', 'estrella-w9', music='star_world')
    w.roads(holds='overworld/smw_holds', zones=[{'x': 291, 'y': 16, 'w': 95, 'h': 110, 'color': 'E8B880'}])
    w.terrain(['786848', '383438'], ['0D0C0D', 'F0F0F0'])
    w.warp('estrella-w9', 226, 78, k.STAR, 'world9', 'To World 9', unlocked=True)
    w.level('m1-1', 226, 124, unlocked=True, unlocks=['m1-2'])
    w.level('m1-2', 226, 174, unlocks=['m1-5'])
    w.warp('estrella-w7', 137, 21, k.STAR, 'world7', 'To World 7', unlocked=True)
    w.level('m1-3', 87, 21, unlocked=True, unlocks=['m1-4'])
    w.level('m1-4', 34, 65, unlocks=['m1-5'])
    w.level('m1-5', 113, 164, unlocks=['cueva'])
    w.node('cueva', 113, 136, 'To World 10', kind='exit', look=w1.HIDDEN_LOOK, world='world10')
    w.exit('hueco', 341, 72, 'worldb', 'To World B')
    w.level('m1-6', 341, 220, unlocked=True, unlocks=['morada-ida'])
    w.warp('morada-ida', 268, 252, PIPE_PURPLE, 'world9', 'To World 9', pair='morada-llegada')
    w.warp('morada-llegada', 186, 252, PIPE_PURPLE, 'world9', 'To World 9', pair='morada-ida')  # la abre su pareja
    w.level('castillo', 113, 252, look=k.smw_castle('_m1', 'r'), unlocked=True, unlocks=['m1-5'], name='Minus Castle')
    w.chain('estrella-w9', 'm1-1', 'm1-2')
    w.path('estrella-w7', 'm1-3')
    w.bend('m1-3', 'm1-4', [(34, 21)], r=16)
    # el nivel del agua lo abre cualquiera de los tres lados; el camino de los otros, solo su propio ultimo nivel
    w.bend('m1-2', 'm1-5', [(153, 174), (153, 164)], r=5, move='swim', by='m1-2')
    w.bend('m1-4', 'm1-5', [(34, 164)], r=14, move='swim', by='m1-4')
    w.path('castillo', 'm1-5', move='swim')
    w.paths[-1]['unlockedBy'] = 'castillo'
    w.path('m1-5', 'cueva', move='swim')
    w.path('hueco', 'm1-6', move='swim')
    w.bend('m1-6', 'morada-ida', [(341, 252)], r=14)
    w.path('morada-llegada', 'castillo')
    cx, cy = 113, 112  # encima del castillo: el camino sube recto
    for dx, dy in ((0, -42), (-16, -34), (16, -34), (-32, -18), (32, -18), (-48, -2), (48, -2), (-48, 14), (48, 14),
                   (-40, 30), (40, 30), (-24, 38), (24, 38)):
        w.put('smw_green', 'rock_sea', cx + dx - 8, cy + dy - 8)
    w.put('smw_green', 'bowser_valley', cx - 24, cy - 26)
    for i, tile in enumerate(('tile0061', 'tile0062')):  # el barco hundido, como el de W1
        w.sprite('overworld/og_mario/level_tiles', tile, 158 + 16 * i, 151)
    tones = [(152, 72, 40), (184, 104, 72), (216, 136, 104)]
    w.own_packed.append(('props', [('rock', mound(tones)), ('skull', sprite_file('skull.png'))]
                         + [(name, k.recolor(k.prop_frame('smw_desert', prop), tones)) for name, prop in (('small', 'rock_small'), ('pebbles', 'pebbles'))]))
    # entre las dos tuberias no se pasa andando: un desprendimiento, con piedras sueltas alrededor
    for name, x, y in (('rock', 226, 235), ('small', 215, 240), ('pebbles', 243, 246), ('rock', 209, 246), ('rock', 231, 250),
                       ('small', 226, 254), ('pebbles', 203, 264), ('rock', 216, 262), ('small', 247, 262), ('rock', 236, 266),
                       ('rock', 80, 210), ('pebbles', 96, 222), ('small', 123, 204), ('rock', 130, 213), ('small', 88, 256),
                       ('rock', 309, 222), ('pebbles', 324, 214), ('small', 299, 242), ('rock', 360, 212),
                       ('small', 354, 234), ('pebbles', 366, 254), ('rock', 320, 262)):
        w.sprite('overworld/worldm1/props', name, x, y)
    skulls(w, 291, 18)
    return w


def worlda():
    """WA, el pantano de las tuberias viejas: la captura entera. Se llega por la tuberia verde oscura de W5, y el camino que
    sigue por la izquierda lleva a la ciudad de WX. Musica provisional: la de W3."""
    w = Drawn('worlda', 'World A', 'tuberia-w5', music='world3', fixed=True)
    w.roads('B8A868', holds='overworld/smw_holds')
    w.terrain(['94822A'], ['0D0C0D', 'A8A070', '489830'])
    w.warp('tuberia-w5', 8, 40, PIPE_DARK, 'world5', 'To World 5', unlocked=True)
    for i, x in enumerate((40, 72, 104, 136)):
        w.level('wa-%d' % (i + 1), x, 40, unlocked=i == 0, unlocks=['wa-%d' % (i + 2) if i < 3 else 'castillo'])
    w.level('castillo', 168, 40, look=k.CLASSIC_CASTLE, unlocks=['wa-5'], name='Rusty Castle')
    w.level('wa-5', 168, 72, unlocks=['wa-6'])
    w.level('wa-6', 168, 136, unlocks=['wa-7'])  # dentro de la cienaga
    w.level('wa-7', 104, 152, unlocks=['wa-8'])
    w.level('wa-8', 72, 152, unlocks=['castillo-final'])
    w.level('castillo-final', 40, 152, look=k.smw_castle('A', 'l'), unlocks=['salida'], name='Sunken Castle')
    w.exit('salida', -10, 152, 'worldx', 'To World X')
    w.chain('tuberia-w5', 'wa-1', 'wa-2', 'wa-3', 'wa-4', 'castillo', 'wa-5')
    w.path('wa-5', 'wa-6', move='swim')
    w.bend('wa-6', 'wa-7', [(136, 136), (122, 152)], 8, move='swim')
    w.chain('wa-7', 'wa-8', 'castillo-final', 'salida')
    pipe = k.recolor(w1.sparrow_frame('overworld/pipegray', 'idle'), [(96, 72, 24), (152, 120, 56), (200, 168, 96), (232, 208, 144)])
    w.own_packed.append(('props', [('pipe', pipe)]))
    for x, y in ((48, 0), (144, 0), (176, 16), (208, 32), (192, 48), (0, 64), (64, 64), (112, 64), (32, 80), (112, 112)):
        w.sprite('overworld/worlda/props', 'pipe', x, y)
    return w


def worldb():
    """WB, el valle de lava: la captura entera. Se llega por el camino de la derecha desde el hueco de WX, y la escalera de
    arriba lleva al de W-1. La estrella de la isla lleva a W0. Musica provisional: la de W8."""
    w = Drawn('worldb', 'World B', 'wb-1', music='world8', fixed=True)
    w.roads('444044', holds='overworld/smw_holds', zones=[{'x': 72, 'y': 0, 'w': 80, 'h': 114, 'color': 'FFE4AC'}])
    w.terrain(['505050', '3C0400'], ['0D0C0D', '200400', 'FF7040', 'F04818'], zones=[(32, 0, 16, 33, 'vine')])
    w.exit('entrada', 232, 130, 'worldx', 'To World X', unlocked=True)
    w.level('wb-1', 200, 120, unlocked=True, unlocks=['wb-2'])
    w.level('wb-2', 200, 88, unlocks=['wb-3'])
    w.level('wb-3', 168, 88, look=HOUSE, unlocks=['wb-4'])
    w.level('wb-4', 168, 152, unlocks=['wb-5'])
    w.level('wb-5', 136, 152, unlocks=['castillo'])
    w.level('castillo', 104, 152, look=k.CLASSIC_CASTLE, unlocks=['wb-6'], name='Ember Keep')
    w.level('wb-6', 40, 152, unlocks=['castillo-2'])
    w.level('castillo-2', 40, 120, look=k.CLASSIC_CASTLE, unlocks=['castillo-final'], name='Cinder Keep')
    w.level('castillo-final', 40, 88, look=k.smw_castle('B', 'r'), unlocks=['escalera'], name='Skull Castle')
    w.exit('escalera', 40, -10, 'worldm1', 'To World -1')
    w.warp('estrella', 88, 88, k.STAR, 'world0', 'Warp Zone', unlocked=True)
    w.level('castillo-isla', 120, 88, look=k.CLASSIC_CASTLE, unlocked=True, unlocks=['castillo-bowser'], name='Gate Castle')
    w.level('castillo-bowser', 120, 56, look=BOWSER_CASTLE, name="Bowser's Castle")
    w.bend('entrada', 'wb-1', [(214, 120)], 6)
    w.chain('wb-1', 'wb-2', 'wb-3', 'wb-4', 'wb-5', 'castillo', 'wb-6', 'castillo-2', 'castillo-final', 'escalera')
    w.chain('estrella', 'castillo-isla', 'castillo-bowser')
    fire = sprite_file('campfire.png')
    w.own_atlases.append(('fire', [('burn%04d' % i, fire.crop((16 * i, 0, 16 * i + 16, 16))) for i in range(3)]))
    w.own_packed.append(('props', [('skull', sprite_file('skull.png'))]))
    for x, y in ((0, 0), (48, 120), (144, 128), (176, 96), (208, 96)):
        w.sprite('overworld/worldb/fire', 'burn', x, y, fps=8)
    for x, y, flip in ((0, 88, False), (96, 56, True), (128, 56, False), (176, 112, False), (208, 80, True)):
        w.sprite('overworld/worldb/props', 'skull', x, y, flip=flip)
    return w


def worldx():
    """WX, el cruce del dibujo del usuario, con los colores del volcan rojo que fue W2: la tuberia de arriba viene de W3 y la
    de abajo lleva a W8; la ciudad en ruinas (del color de WA) es la llegada desde WA, y el hueco de la isla de las
    calaveras, la salida a WB. Musica provisional: la de W2."""
    w = Drawn('worldx', 'World X', 'tuberia-w3', music='world2')
    w.roads('E8B880', bridge='overworld/smw_bridge_h_w8', holds='overworld/smw_holds_w8',
            zones=[{'x': 0, 'y': 0, 'w': 122, 'h': 150, 'color': 'B8A868'}])
    w.terrain(['383438', '94822A'], ['0D0C0D', 'F0F0F0'])
    w.warp('tuberia-w3', 213, 132, w1.PIPE_LOOK, 'world3', 'To World 3', unlocked=True)
    w.level('wx-1', 213, 62, unlocked=True, unlocks=['wx-3'])
    w.level('wx-2', 152, 62, unlocked=True)  # en medio del puente
    w.exit('ciudad', 92, 62, 'worlda', 'To World A')
    w.level('wx-3', 338, 132, unlocks=['tuberia-w8', 'hueco'])
    w.exit('hueco', 338, 56, 'worldb', 'To World B')
    w.warp('tuberia-w8', 288, 284, w1.PIPE_LOOK, 'world8', 'To World 8')
    w.path('tuberia-w3', 'wx-1')
    w.path('wx-1', 'wx-2')  # se puede llegar por cualquiera de las dos puntas
    w.paths[-1]['unlockedBy'] = '*'
    w.path('wx-2', 'ciudad')
    w.bend('wx-1', 'wx-3', [(282, 62), (282, 132)], r=14, move='swim')
    w.path('wx-3', 'hueco')
    w.bend('wx-3', 'tuberia-w8', [(338, 200), (288, 200)], r=14, move='swim')

    ruins = [('ruin%d' % i, sprite_file('ruins.png', (48 * i, 0, 48 * i + 48, 52))) for i in range(5)]
    red = mound([(112, 48, 52), (148, 70, 72), (184, 100, 100)])
    w.own_packed.append(('props', ruins + [('rock', red), ('skull', sprite_file('skull.png'))]))
    feet = ((20, 49), (63, 56), (38, 87), (28, 107), (65, 110))  # donde pisa cada edificio: x de la izquierda e y de la base
    for (name, image), (x, y) in zip(ruins, feet):
        w.sprite('overworld/worldx/props', name, x, y - image.height)
    for x, y in ((190, 24), (226, 30), (190, 88), (230, 104), (350, 119), (311, 138), (200, 268), (262, 300), (328, 300), (362, 280)):
        w.sprite('overworld/worldx/props', 'rock', x, y)
    skulls(w, 288, 2)
    w.props('smw_green', rock_sea=[(146, 20), (132, 140), (268, 24), (262, 170), (60, 176), (150, 210), (112, 250, True), (40, 290),
                                   (160, 316, True), (376, 190)])
    for x, y, flip in ((150, 120, False), (70, 226, True), (388, 110, True), (110, 320, False), (200, 176, True)):
        w.sprite('overworld/world1/fish', 'idle', x, y, fps=8, flip=flip)
    return w


WORLDS = {f.__name__: f for f in (world0, world1, world2, world3, world4, world5, world6, world7, world8, world9, world10, worldm1, worlda, worldb, worldx)}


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
