"""Los doce niveles de plataformas (docs/specs/platforming.md): los ocho interruptores y los cuatro castillos con key item. Salida: data/platform/<nivel>.json.

    python tools/build_platform_levels.py [--ver]      (con --ver, ademas un plano de cada uno en .claude/plataformas/)
    python tools/platform_check/check.py               despues, siempre: demuestra que se pueden pasar (y Cataclysm, solo con el negro)

Cada nivel se escribe de izquierda a derecha con un cursor. Las alturas (`h`) cuentan desde abajo, en casillas, y son donde quedan los pies. BF sube 4 casillas de
un salto (5 corriendo) y cruza 4 andando y 8 corriendo: aqui se pide 3 de alto y 6 de largo como mucho, y los bloques de los demas interruptores acortan lo dificil.
"""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'assets', 'shared', 'data', 'platform')
LETTER = {'yellow': 'y', 'green': 'g', 'red': 'r', 'blue': 'b', 'orange': 'o', 'purple': 'p', 'brown': 'n', 'black': 'k'}


class Level:
    def __init__(self, name, theme, plank='wood', front='', back=None, height=16, color=None):
        self.name, self.theme, self.plank, self.front, self.back, self.height, self.color = name, theme, plank, front, back or theme, height, color
        self.cells, self.things, self.x, self.h, self.extra = {}, [], 0, 4, {}

    def put(self, x, h, char):
        self.cells[(x, self.height - h)] = char

    def land(self, w, h=None):
        """Tierra hasta abajo del todo."""
        if h is not None: self.h = h
        for x in range(self.x, self.x + w):
            for k in range(1, self.h + 1): self.put(x, k, '#')
        self.x += w
        return self

    def isle(self, w, h, thick=2):
        """Tierra que flota."""
        self.h = h
        for x in range(self.x, self.x + w):
            for k in range(h - thick + 1, h + 1): self.put(x, k, '#')
        self.x += w
        return self

    def gap(self, w):
        self.x += w
        return self

    def back_to(self, w):
        self.x -= w
        return self

    def plank_at(self, dx, h, w=3):
        for x in range(w): self.put(self.x + dx + x, h, '=')
        return self

    def block(self, letter, dx, h, w=1, tall=1):
        for x in range(w):
            for k in range(tall): self.put(self.x + dx + x, h - k, letter)
        return self

    def spring(self, dx, h):
        self.put(self.x + dx, h, '^')
        return self

    def thing(self, kind, at, h, w=3, **more):
        self.things.append(dict(kind=kind, x=self.x + at, y=self.height - h, w=w, **more))
        return self

    def slide(self, dx, h, w=3, across=0, up=0, period=260, phase=0):
        return self.thing('slide', dx, h, w, dx=across, dy=-up, period=period, phase=phase)

    def crumble(self, dx, h, w=3): return self.thing('crumble', dx, h, w)
    def log(self, dx, h, w=3): return self.thing('log', dx, h, w)
    def blink(self, dx, h, turn, w=3): return self.thing('blink', dx, h, w, phase=turn)

    def start(self, x=3):
        self.put(x, self.h + 1, 'S')
        return self

    def button(self, h=None):
        """La explanada del boton, con sus bloques alrededor (se llenan al pulsarlo)."""
        own = LETTER[self.color]
        self.land(26, h)
        x = self.x - 26
        self.put(x + 15, self.h + 1, 'B')
        for dx, up, w in ((3, 3, 2), (6, 5, 2), (9, 7, 2), (12, 8, 8), (21, 7, 2), (24, 5, 2)):
            for k in range(w): self.put(x + dx + k, self.h + up, own)
        return self

    def door(self, w=14, h=None):
        self.land(w, h)
        self.put(self.x - 5, self.h + 1, 'D')
        return self

    def save(self, file):
        width = max([self.x] + [x + 1 for x, _ in self.cells])
        rows = [''.join(self.cells.get((x, y), '.') for x in range(width)) for y in range(self.height)]
        data = dict(name=self.name, theme=self.theme, back=self.back, plank=self.plank, front=self.front, goal='switch' if self.color else 'door')
        if self.color: data['color'] = self.color
        data.update(self.extra)
        data.update(rows=rows, things=self.things)
        os.makedirs(OUT, exist_ok=True)
        with open(os.path.join(OUT, file + '.json'), 'w', encoding='utf-8', newline='\n') as out:
            text = json.dumps(data, ensure_ascii=False, indent='\t')
            out.write(text + '\n')
        return rows


def world1():
    """El primero: huecos y tablas, nada que se mueva."""
    l = Level('Yellow Switch Palace', 'w1', color='yellow')
    l.land(14, 4).start()
    l.gap(3).land(7).gap(4).land(5, 5).land(6, 7)
    l.plank_at(2, 8, 4).block('g', 7, 7, 2).gap(9).land(8, 6)
    l.gap(4).isle(4, 8).gap(4).isle(4, 10).gap(3).isle(3, 12)
    l.gap(4).land(9, 6)
    l.plank_at(3, 7).plank_at(9, 9).block('r', 6, 8, 3).gap(14).land(6, 9)
    l.block('b', 1, 9, 3).gap(5).land(5, 8).block('g', 2, 8, 2).gap(6).land(8, 6)
    l.plank_at(2, 8).plank_at(8, 10).gap(12).land(7, 8).gap(4)
    l.button(5)
    return l


def world2():
    """Tablas que van y vienen sobre el agua."""
    l = Level('Green Switch Palace', 'w2', front='water', color='green')
    l.land(12, 5).start()
    l.gap(3).land(6)
    l.slide(1, 5, across=6, period=300).block('y', 5, 5, 3).gap(12).land(6, 5)
    l.gap(4).land(5, 7)
    l.slide(1, 7, up=5, period=280).gap(5).isle(5, 12)
    l.gap(4).plank_at(-1, 10, 2).isle(4, 9)
    l.slide(1, 8, across=5, period=260).slide(10, 8, across=5, period=260, phase=130).block('y', 8, 6, 2).gap(20).land(6, 8)
    l.gap(5).isle(3, 9).gap(5).isle(3, 9).gap(4)
    l.slide(0, 9, up=-4, period=240).slide(6, 6, up=5, period=300).block('y', 4, 7, 2).gap(11).land(7, 10)
    l.gap(5).land(4, 8)
    l.slide(2, 8, across=9, period=360).block('r', 7, 9, 2).gap(17).land(6, 7).gap(4)
    l.button(5)
    return l


def world4():
    """Sobre la lava, tablas que no aguantan."""
    l = Level('Red Switch Palace', 'w4', 'grey', 'lava', color='red')
    l.land(12, 5).start()
    l.crumble(2, 5).gap(7).land(5, 5)
    l.crumble(2, 6).crumble(7, 7).crumble(12, 8).block('y', 6, 6, 1).block('y', 11, 7, 1).gap(17).land(6, 8)
    l.gap(5).isle(3, 10).gap(5).isle(3, 10)
    l.crumble(3, 9).crumble(8, 7).crumble(13, 9).block('g', 6, 8, 2).block('g', 11, 7, 2).gap(18).land(6, 9)
    l.land(3, 12).gap(4)
    l.crumble(0, 11, 2).crumble(5, 11, 2).crumble(10, 11, 2).block('y', 3, 10, 2).gap(15).land(7, 8)
    l.slide(2, 8, across=6, period=280).gap(13).isle(4, 9)
    l.crumble(3, 10).crumble(9, 11).crumble(15, 9).block('g', 7, 10, 2).block('y', 13, 9, 2).gap(20).land(6, 7).gap(5)
    l.button(6)
    return l


def world5():
    """Una torre: se sube."""
    l = Level('Blue Switch Palace', 'w5', 'grey', height=78, color='blue')
    H, W = 78, 40
    for h in range(1, H + 1):
        for x in list(range(0, 3)) + list(range(W - 3, W)): l.put(x, h, '#')
    def shelf(x, h, w, thick=2):
        for k in range(w):
            for t in range(thick): l.put(x + k, h - t, '#')
    shelf(3, 5, 10, 5); l.h = 5; l.start(5)
    shelf(30, 5, 7, 5)
    l.slide(14, 5, 4, across=11, period=340)
    shelf(24, 8, 4)
    l.plank_at(17, 11, 4).plank_at(10, 13, 4); shelf(3, 16, 6)
    l.block('y', 14, 10, 3)
    l.slide(10, 17, 3, up=8, period=300)
    shelf(14, 25, 7); shelf(25, 27, 5)
    l.plank_at(32, 30, 5).plank_at(26, 33, 4)
    l.block('g', 30, 28, 2)
    shelf(16, 35, 8)
    l.crumble(9, 37).crumble(5, 40).block('r', 3, 38, 2)
    shelf(10, 43, 5)
    l.slide(16, 44, 3, across=8, period=300).block('y', 19, 43, 4)
    shelf(29, 46, 8)
    l.plank_at(25, 49, 3).plank_at(30, 52, 3).plank_at(25, 55, 3)
    l.block('r', 28, 50, 2)
    l.slide(19, 55, 3, up=7, period=280)
    shelf(12, 62, 6)
    l.plank_at(6, 65, 4).crumble(3, 68, 3).block('g', 7, 68, 3)
    # arriba: el boton
    shelf(9, 70, 22)
    l.put(22, 71, 'B')
    for x, h, w in ((11, 74, 3), (16, 75, 3), (27, 74, 3), (31, 72, 2)):
        for k in range(w): l.put(x + k, h, 'b')
    l.x = W
    return l


def world8():
    """Muelles."""
    l = Level('Orange Switch Palace', 'w8', 'mush', height=20, color='orange')
    l.land(13, 4).start().spring(-2, 5)
    l.land(6, 10)
    l.gap(5).land(5, 9)
    l.isle(1, 4, 4).spring(-1, 5).gap(4).isle(1, 4, 4).spring(-1, 5).block('y', -4, 6, 3).gap(3).land(6, 9)
    l.gap(4).plank_at(-1, 10, 3).gap(2).isle(3, 11).gap(5).isle(3, 9)
    l.gap(4).isle(3, 5, 5).spring(-2, 6).gap(3).isle(5, 14)
    l.gap(4).isle(2, 14).block('g', -5, 14, 2).gap(5).land(5, 8)
    l.gap(4).isle(1, 5, 5).spring(-1, 6).gap(6).isle(1, 7, 7).spring(-1, 8).block('b', -6, 8, 3).gap(6).isle(6, 13)
    l.gap(5).isle(3, 11).gap(6).isle(3, 9).block('r', -7, 10, 3).gap(4)
    l.land(8, 5).spring(-2, 6).land(4, 12).gap(5)
    l.button(6)
    return l


def world9():
    """Tablas que se turnan: unas estan y otras no."""
    l = Level('Purple Switch Palace', 'w9', 'grey', 'water', height=18, color='purple')
    l.land(12, 5).start()
    l.blink(2, 6, 0, 4).gap(8).land(5, 6)
    l.blink(2, 7, 0, 4).blink(8, 8, 1, 4).block('y', 6, 7, 2).gap(14).land(6, 8)
    l.gap(4).isle(3, 10).gap(4)
    l.blink(0, 11, 1, 3).blink(5, 12, 0, 3).blink(10, 12, 1, 3).block('g', 3, 11, 2).block('b', 8, 11, 2).gap(15).isle(5, 12)
    l.gap(5).land(4, 8)
    l.slide(2, 8, across=5, period=280).blink(12, 9, 0, 4).block('r', 10, 8, 2).gap(18).land(5, 9)
    l.blink(2, 11, 0, 3).blink(2, 14, 1, 3).gap(6).isle(6, 15)
    l.gap(4).isle(3, 13).gap(5).isle(3, 11).gap(5)
    l.blink(0, 10, 0, 4).blink(6, 9, 1, 4).blink(12, 8, 0, 4).block('o', 4, 9, 2).block('y', 10, 8, 2).gap(18).land(5, 7).gap(4)
    l.button(6)
    return l


def world10():
    """Troncos que se hunden."""
    l = Level('Brown Switch Palace', 'w10', 'wood', 'swamp', color='brown')
    l.land(12, 5).start()
    l.log(2, 5, 5).gap(9).land(4, 5)
    l.log(2, 6, 4).log(8, 6, 4).log(14, 6, 4).block('y', 6, 6, 2).block('p', 12, 6, 2).gap(20).land(5, 7)
    l.gap(5).isle(3, 8).gap(5)
    l.log(0, 9).log(5, 10).log(10, 11).block('g', 3, 9, 2).block('o', 8, 10, 2).gap(14).isle(5, 12)
    l.gap(4).plank_at(0, 10, 2).gap(2).land(6, 7)
    l.slide(1, 7, across=4, period=260).log(10, 8, 4).slide(16, 8, up=4, period=260).block('b', 14, 8, 2).gap(20).land(6, 11)
    l.gap(6).isle(3, 9).gap(4)
    l.crumble(0, 9).log(5, 9, 3).crumble(10, 10).log(15, 9, 3).block('r', 8, 9, 2).block('y', 13, 9, 2).gap(20).land(6, 8).gap(5)
    l.button(6)
    return l


def lost():
    """El ultimo interruptor: de todo un poco, sobre la nada."""
    l = Level('Black Switch Palace', 'wl', 'grey', height=20, color='black')
    l.land(11, 6).start()
    l.gap(5).isle(3, 7).gap(5).isle(2, 8)
    l.blink(3, 9, 0).blink(8, 10, 1).block('y', 6, 9, 2).block('g', 11, 10, 2).gap(14).isle(4, 11)
    l.crumble(3, 11).crumble(9, 12).crumble(15, 13).block('r', 6, 11, 3).block('b', 12, 12, 3).gap(21).isle(4, 13)
    l.gap(5).isle(2, 10).spring(-1, 11).gap(4).isle(4, 17)
    l.gap(6).isle(2, 14).gap(4)
    l.slide(0, 13, across=6, period=280).slide(12, 12, up=-5, period=260).block('o', 10, 12, 2).gap(17).isle(4, 9)
    l.log(3, 9).blink(8, 10, 0).log(13, 11).block('p', 6, 9, 2).block('n', 11, 10, 2).gap(19).isle(5, 11)
    l.gap(6).isle(1, 9).gap(5).isle(1, 9).gap(5).isle(1, 9).block('y', -4, 9, 3).block('g', -10, 9, 3).gap(5)
    l.button(7)
    return l


def uprising():
    """W1X: el castillo, por fuera. Ascensores y suelo que cede."""
    l = Level('The Uprising', 'uprising', 'grey', height=22)
    l.land(12, 4).start()
    l.land(4, 7).gap(5).land(4, 8)
    l.slide(1, 8, up=7, period=300).block('y', 5, 9, 2).block('y', 5, 12, 2).gap(6).isle(5, 15)
    l.crumble(2, 15).crumble(7, 14).crumble(12, 13).block('g', 5, 14, 2).block('r', 10, 13, 2).gap(17).isle(4, 13)
    l.gap(5).isle(3, 15).gap(5).isle(3, 17)
    l.slide(2, 16, across=8, period=340).block('b', 7, 15, 3).gap(16).isle(4, 14)
    l.gap(4).isle(3, 11).gap(4).isle(3, 8).gap(3)
    l.slide(0, 8, up=6, period=260).crumble(5, 13).slide(10, 13, up=-6, period=260, phase=130).block('o', 8, 11, 2).gap(15).isle(4, 9)
    l.gap(6).isle(3, 10).block('y', -5, 10, 2).gap(6).isle(3, 11).block('p', -5, 11, 2).gap(6)
    l.crumble(0, 11, 2).crumble(5, 11, 2).crumble(10, 11, 2).block('n', 2, 11, 3).gap(15)
    l.door(16, 8)
    return l


def cataclysm():
    """W2X: sobre la lava, y con dos precipicios que solo cruzan los bloques negros."""
    l = Level('Cataclysm', 'cataclysm', 'grey', 'lava', height=20)
    l.land(11, 5).start()
    l.crumble(2, 6).crumble(8, 7).block('y', 5, 6, 2).gap(14).land(5, 8)
    l.gap(5).isle(3, 9).gap(5).isle(3, 9)
    l.blink(3, 10, 0).blink(9, 11, 1).block('g', 6, 10, 2).gap(15).isle(5, 12)
    # el primero: 20 casillas al mismo nivel; un salto corriendo cruza menos de 10
    l.block('k', 3, 12, 3).block('k', 9, 13, 3).block('k', 15, 12, 3).gap(20).isle(5, 12)
    l.gap(4).isle(2, 7).spring(-1, 8).gap(4).isle(4, 14)
    l.slide(2, 13, across=7, period=300).block('r', 6, 12, 2).gap(15).isle(4, 13)
    l.crumble(3, 13, 2).crumble(8, 14, 2).crumble(13, 13, 2).block('b', 5, 13, 2).block('o', 10, 13, 2).gap(18).isle(4, 12)
    l.gap(5).isle(2, 13)
    # el segundo, hacia arriba
    l.block('k', 3, 13, 2).block('k', 8, 15, 2).block('k', 13, 16, 2).block('k', 18, 15, 3).gap(23).isle(4, 14)
    l.gap(5).isle(3, 11).gap(5).isle(3, 9).gap(4)
    l.door(16, 7)
    return l


def chaos():
    """W3X: entre las nubes. Muelles y ascensores."""
    l = Level('World of Chaos', 'chaos', 'grey', 'clouds', height=24)
    l.land(12, 5).start()
    l.gap(4).isle(2, 5, 5).spring(-1, 6).gap(4).isle(5, 12)
    l.slide(2, 12, up=6, period=300).gap(7).isle(4, 18)
    l.gap(6).isle(3, 16).block('y', -5, 16, 2).gap(6).isle(3, 14)
    l.slide(2, 13, across=6, period=260).slide(12, 13, across=6, period=260, phase=130).block('g', 10, 13, 2).gap(23).isle(4, 13)
    l.gap(4).isle(1, 8).spring(-1, 9).gap(5).isle(1, 9).spring(-1, 10).block('r', -5, 10, 3).gap(5).isle(1, 10).spring(-1, 11).block('b', -5, 11, 3).gap(5).isle(5, 17)
    l.blink(3, 17, 0).blink(9, 17, 1).blink(15, 16, 0).block('o', 6, 16, 2).block('p', 12, 16, 2).gap(20).isle(4, 15)
    l.gap(5).isle(2, 12).gap(6).isle(2, 12).block('n', -5, 12, 2).gap(4)
    l.slide(0, 12, up=-6, period=280).slide(6, 6, up=6, period=280).block('k', 4, 9, 2).gap(11).isle(4, 12)
    l.crumble(3, 12).crumble(9, 11).block('y', 6, 11, 3).gap(15)
    l.door(16, 9)
    return l


def hakurei():
    """Lost World: el ultimo. Al final, un camino largo sin precipicios en el que sale Raymond."""
    l = Level('Hakurei II', 'hakurei', 'wood', height=20)
    l.land(12, 5).start()
    l.plank_at(3, 7).plank_at(8, 9).block('y', 6, 8, 2).gap(13).isle(4, 10)
    l.blink(2, 11, 0).blink(7, 13, 1).blink(12, 14, 0).block('g', 5, 12, 2).block('r', 10, 13, 2).gap(17).isle(5, 14)
    l.gap(6).isle(2, 12).gap(6).isle(2, 12).block('b', -5, 12, 2).gap(6).isle(2, 12).gap(4)
    l.log(0, 11).slide(5, 11, across=5, period=260).log(15, 11).block('o', 13, 11, 2).gap(21).isle(4, 11)
    l.isle(2, 7).spring(-1, 8).gap(3).isle(5, 16)
    l.crumble(3, 15).blink(8, 14, 0).crumble(13, 13).blink(18, 12, 1).block('p', 6, 14, 2).block('n', 11, 13, 2).block('k', 16, 12, 2).gap(24).isle(4, 12)
    l.gap(5).isle(2, 10).gap(5).isle(2, 8).gap(4)
    # el camino del final
    l.land(58, 6)
    l.extra['scene'] = l.x - 46
    l.put(l.x - 10, l.h + 1, 'D')
    l.extra['limit'] = l.x - 6
    l.gap(12)
    l.put(l.x - 1, 20, '.')
    return l


LEVELS = {'w1': world1, 'w2': world2, 'w4': world4, 'w5': world5, 'w8': world8, 'w9': world9, 'w10': world10, 'wl': lost,
          'uprising': uprising, 'cataclysm': cataclysm, 'chaos': chaos, 'hakurei': hakurei}


def plan(rows, things, file):
    from PIL import Image, ImageDraw
    ink = {'#': (120, 90, 60), '=': (220, 170, 90), 'y': (250, 220, 40), 'g': (60, 200, 80), 'r': (230, 60, 50), 'b': (70, 120, 250), 'o': (250, 150, 40), 'p': (170, 90, 230),
           'n': (150, 100, 60), 'k': (90, 90, 100), '^': (255, 120, 200), 'S': (255, 255, 255), 'B': (255, 0, 0), 'D': (0, 255, 255)}
    size = 8
    im = Image.new('RGB', (len(rows[0]) * size, len(rows) * size), (18, 18, 34))
    draw = ImageDraw.Draw(im)
    for y, row in enumerate(rows):
        for x, char in enumerate(row):
            if char == '.': continue
            box = (x * size, y * size, x * size + size - 1, y * size + (2 if char == '=' else size - 1))
            if char in 'ygrbopnk': draw.rectangle(box, outline=ink[char])
            else: draw.rectangle(box, fill=ink[char])
    tone = {'slide': (120, 220, 255), 'crumble': (255, 140, 90), 'log': (160, 200, 120), 'blink': (230, 120, 255)}
    for thing in things:
        for k in ((0, 1) if thing['kind'] == 'slide' else (0,)):
            x, y = (thing['x'] + thing.get('dx', 0) * k) * size, (thing['y'] + thing.get('dy', 0) * k) * size
            draw.rectangle((x, y, x + thing['w'] * size - 1, y + 3), fill=tone[thing['kind']] if k == 0 else None, outline=tone[thing['kind']])
    im.save(file)


if __name__ == '__main__':
    for file, make in LEVELS.items():
        level = make()
        rows = level.save(file)
        print('%-10s %3d x %d' % (file, len(rows[0]), len(rows)))
        if '--ver' in sys.argv:
            os.makedirs(os.path.join(ROOT, '.claude', 'plataformas'), exist_ok=True)
            plan(rows, level.things, os.path.join(ROOT, '.claude', 'plataformas', 'plano_%s.png' % file))
