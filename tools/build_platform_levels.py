"""Los doce niveles de plataformas (docs/specs/platforming.md): los ocho interruptores y los cuatro castillos con key item. Salida: data/platform/<nivel>.json.

    python tools/build_platform_levels.py [--ver] [nivel ...]     (con --ver, ademas un plano de cada uno en .claude/plataformas/)
    python tools/platform_check/check.py               despues, siempre: demuestra que se pueden pasar (y Cataclysm, solo con el negro)

Cada nivel se escribe de izquierda a derecha con un cursor. Las alturas (`h`) cuentan desde abajo, en casillas, y son donde quedan los pies. BF sube 4 casillas de
un salto (5 corriendo) y cruza 4 andando y 8 corriendo: aqui se pide 3 de alto y 6 de largo como mucho, y los bloques de los demas interruptores acortan lo dificil.
"""
import contextlib
import json
import os
import sys

import platform_coins

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'assets', 'shared', 'data', 'platform')
LETTER = {'yellow': 'y', 'green': 'g', 'red': 'r', 'blue': 'b', 'orange': 'o', 'purple': 'p', 'brown': 'n', 'black': 'k'}


class Level:
    def __init__(self, name, theme, plank='wood', front='', back=None, height=16, color=None):
        self.name, self.theme, self.plank, self.front, self.back, self.height, self.color = name, theme, plank, front, back or theme, height, color
        self.cells, self.things, self.x, self.h, self.extra, self.winds = {}, [], 0, 4, {}, []

    def put(self, x, h, char):
        self.cells[(x, self.height - h)] = char

    def mark(self, x, h):
        self.last = [x, h]
        return self

    def w(self, dx=0, up=0):
        """Lo ultimo que se ha puesto es un sitio de paso (dx y up, desde su centro y su altura)."""
        self.extra.setdefault('route', []).append([self.last[0] + dx, self.last[1] + up])
        return self

    def air(self, dx, h, way):
        """Un sitio de paso en el aire, despedido por un muelle (de suelo o de pared) hacia 'way' (-1 izquierda, 1 derecha), desde el cursor."""
        self.extra.setdefault('route', []).append([self.x + dx, h, way])
        return self

    def through(self, dx, h):
        """Un sitio de paso en el aire (una columna de viento, una pluma), desde el cursor."""
        self.extra.setdefault('route', []).append([self.x + dx, h, 0])
        return self

    def bit(self, dx, h, w, thick=2):
        """Tierra suelta, desde el cursor y sin moverlo."""
        for x in range(w):
            for k in range(h - thick + 1, h + 1): self.put(self.x + dx + x, k, '#')
        return self.mark(self.x + dx + w // 2, h)

    def land(self, w, h=None):
        """Tierra hasta abajo del todo."""
        if h is not None: self.h = h
        for x in range(self.x, self.x + w):
            for k in range(1, self.h + 1): self.put(x, k, '#')
        self.x += w
        return self.mark(self.x - max(2, w // 2), self.h)

    def isle(self, w, h, thick=2, root=None):
        """Tierra que flota. Las anchas llevan por debajo un trozo mas estrecho, como las de SMW: que no sea una tabla de tierra (`root`, cuantas casillas; 0, sin el)."""
        self.h = h
        for x in range(self.x, self.x + w):
            for k in range(h - thick + 1, h + 1): self.put(x, k, '#')
        deep = (2 if self.theme in ('w4', 'w8', 'w9', 'cataclysm') and w >= 5 else 0) if root is None else root
        edge = 1 if w < 7 else 2
        for j in range(deep):
            if w - 2 * (edge + j) < 2: break
            for x in range(self.x + edge + j, self.x + w - edge - j):
                if h - thick - j > 0: self.put(x, h - thick - j, '#')
        self.x += w
        return self.mark(self.x - max(2, (w + 1) // 2), h)

    def hill(self, dx, h, w):
        """Una colina atravesable con el borde a la altura h, desde el cursor y sin moverlo: baja hasta el fondo. Las que se ponen despues van delante."""
        self.extra.setdefault('hills', []).append(dict(x=self.x + dx, y=self.height - h, w=w))
        return self.mark(self.x + dx + w // 2, h)

    def isle_at(self, dx, h, w, thick=1):
        """Tierra suelta a la altura h, desde el cursor y sin moverlo, sin ser un sitio de paso."""
        for x in range(w):
            for k in range(h - thick + 1, h + 1): self.put(self.x + dx + x, k, '#')
        return self

    def mound(self, w, h):
        """Una colina en vez de una isla: mueve el cursor."""
        self.h = h
        self.hill(0, h, w)
        self.x += w
        return self.mark(self.x - max(2, (w + 1) // 2), h)

    def gap(self, w):
        self.x += w
        return self

    def back_to(self, w):
        self.x -= w
        return self

    def plank_at(self, dx, h, w=3):
        for x in range(w): self.put(self.x + dx + x, h, '=')
        return self.mark(self.x + dx + w // 2, h)

    def block(self, letter, dx, h, w=1, tall=1):
        for x in range(w):
            for k in range(tall): self.put(self.x + dx + x, h - k, letter)
        return self.mark(self.x + dx + w // 2, h)

    def spring(self, dx, h):
        self.put(self.x + dx, h, '^')
        return self

    def thing(self, kind, at, up, w=3, **more):
        self.things.append(dict(kind=kind, x=self.x + at, y=self.height - up, w=w, **more))
        return self.mark(self.x + at + w // 2, up)

    def slide(self, dx, h, w=3, across=0, up=0, period=260, phase=0):
        return self.thing('slide', dx, h, w, dx=across, dy=-up, period=period, phase=phase)

    def bridge(self, dx, h, w): return self.thing('bridge', dx, h, w)
    def crumble(self, dx, h, w=3): return self.thing('crumble', dx, h, w)
    def log(self, dx, h, w=3): return self.thing('log', dx, h, w)

    # las del 26/12/2026 (mecanicas de Celeste)
    def cassettes(self, tempo, first):
        """Los bloques '1' y '2' se turnan cada cuatro pulsos de la musica del nivel: `tempo` en pulsos por minuto y `first`, el paso (1/60 s) en el que cae su
        primer compas. Con `beat`, el reloj arranca de modo que los turnos caigan en los compases."""
        self.extra.update(tempo=tempo, beat=round(28800 / tempo) - first)
        return self

    def cas(self, color, dx, h, w=3, tall=1): return self.block(color, dx, h, w, tall)
    def cloud(self, dx, h): return self.thing('cloud', dx, h, 2)
    def puff(self, dx, h): return self.thing('puff', dx, h, 2)
    def creep(self, dx, h, w=3): return self.thing('creep', dx, h, w)  # encima de tierra: h, la altura del suelo
    def feather(self, dx, h): return self.thing('feather', dx, h, 1)
    def key(self, dx, h): return self.thing('key', dx, h, 1)
    def lock(self, dx, h): return self.thing('lock', dx, h, 2, h=2)  # dos por dos; h es la casilla de arriba
    def touch(self, dx, h, group=1): return self.thing('touch', dx, h, 1, group=group)
    def gate(self, dx, h, w=2, tall=3, across=0, up=0, group=1): return self.thing('gate', dx, h, w, h=tall, dx=across, dy=-up, group=group)
    def mover(self, dx, h, far, w=3): return self.thing('mover', dx, h, w, dx=far)

    # las que matan (26/12/2026, tambien suyo): se juega con ellas solo en unos pocos niveles
    def spikes(self, dx, h, w=1, face='A'):
        """Pinchos en la casilla de altura h (sobre un suelo de altura h - 1): 'A' hacia arriba, 'V' cuelgan, 'L' y 'R' hacia los lados."""
        for k in range(w): self.put(self.x + dx + k, h, face)
        return self

    def skewer(self, dx, h, tall, drop, period=190, phase=0):
        """Un pilar con puas: `h`, su casilla de arriba; mide `tall` y baja `drop` de golpe cada `period` pasos."""
        last = self.last  # no es un sitio de paso
        self.thing('skewer', dx, h, 3, h=tall, dy=drop, period=period, phase=phase)
        self.last = last
        return self

    def press(self, dx, h, w=3, tall=3, drop=4, period=190, phase=0, across=0):
        """Un bloque con cara que cae `drop` casillas (o que sale de lado, `across`): solido, y aplasta."""
        last = self.last  # no es un sitio de paso
        self.thing('press', dx, h, w, h=tall, **(dict(dx=across) if across else dict(dy=drop)), period=period, phase=phase)
        self.last = last
        return self

    def way(self, *spots):
        """Por donde se pasa, para tools/platform_check: (dx desde el cursor, altura de los pies) de cada sitio, en orden. El juego no lo usa."""
        self.extra.setdefault('route', []).extend([self.x + dx, h] for dx, h in spots)
        return self

    def check(self, dx, h):
        """Punto de control de pie sobre el suelo de altura h."""
        self.put(self.x + dx, h + 1, 'C')
        return self

    # las de ideas de Celeste (25/12/2026): ver docs/specs/platforming.md
    def crystal(self, dx, h): return self.thing('crystal', dx, h, 1)
    def bubble(self, dx, h): return self.thing('bubble', dx, h, 1)
    def falling(self, dx, h, w=3, tall=2): return self.thing('fall', dx, h, w, h=tall)
    def zip(self, dx, h, w=3, across=0, up=0): return self.thing('zip', dx, h, w, dx=across, dy=-up)

    def wall(self, dx, h, face, tall=1):
        """Muelle de pared: `face` '<' lanza hacia la izquierda, '>' hacia la derecha; `tall` casillas hacia abajo desde h."""
        for k in range(tall): self.put(self.x + dx, h - k, face)
        return self

    def wind(self, dx, h, w, tall, vx=0, vy=0, period=0, on=0):
        """Una corriente desde la altura h hacia abajo; vx y vy en 1/256 de pixel por paso (vy negativo, sube)."""
        self.winds.append(dict(x=self.x + dx, y=self.height - h, w=w, h=tall, vx=vx, vy=vy, **(dict(period=period, on=on) if period else {})))
        return self

    def shaft(self, floor, rise, safe=False, way=True):
        """Para subir saltando de pared en pared (26/12/2026): una pared colgada sobre el suelo de antes (se pasa por debajo), cuatro casillas de hueco y enfrente un
        muro `rise` casillas mas alto que ese suelo. Se pone justo donde acaba el suelo; con `safe`, el hueco tiene suelo. Devuelve el cursor tras el muro."""
        # la pared colgada no puede flotar sola (26/12/2026): en el campo la sostiene una colina, por detras; en las cuevas y en los castillos cuelga del techo
        field = self.theme in ('w1', 'w2', 'w10', 'chaos')
        for x in (self.x - 2, self.x - 1):
            for k in range(floor + 3, floor + rise + 3 if field else self.height + 1): self.put(x, k, '#')
        if field: self.extra.setdefault('hills', []).append(dict(x=self.x - 2, y=self.height - floor - 3, w=2))
        if safe: self.land(4, floor)
        else: self.x += 4
        self.h = floor + rise
        self.land(3)
        return self.way((-2, floor + rise)) if way else self  # (`way`: sitio de paso para check.py, solo en los niveles que ya van por sitios)

    # que no se vea de cajas (el, 27/12/2026: «que se sientan vivos, no tan cuadrados»): techos de roca mellados, islas con la panza rota
    @contextlib.contextmanager
    def at(self, o):
        """Volver atras a poner cosas sobre lo ya hecho: dentro, el cursor esta en la columna `o`."""
        end, self.x = self.x, o
        try: yield self
        finally: self.x = end

    @staticmethod
    def noise(x, salt):
        """Un numero «al azar» que sale siempre igual."""
        v = ((x + 31 * salt) * 73856093 ^ (salt + 7) * 19349663) & 0xffffff
        return (v >> 9) ^ (v & 511)

    def rock(self, dx, w, base, amp=3, salt=1):
        """Techo de roca: desde arriba del todo hasta `base` como mucho, y en escalones de una casilla hasta `amp` mas arriba, con algun colmillo que baja."""
        up = amp // 2
        for i in range(w):
            x = self.x + dx + i
            if i % 2 == 0: up = max(0, min(amp, up + self.noise(x, salt) % 3 - 1))
            low = base if up >= 2 and self.noise(x, salt + 3) % 6 == 0 else base + up
            for k in range(low, self.height + 1): self.put(x, k, '#')
        return self

    def stone(self, dx, lo, hi, w=1):
        """Piedra suelta, de la casilla `lo` a la `hi`."""
        for x in range(w):
            for k in range(lo, hi + 1): self.put(self.x + dx + x, k, '#')
        return self

    def crag(self, w, h, thick=2, deep=3, salt=2):
        """Una isla que flota con la panza rota: mas estrecha cuanto mas abajo, y sin simetria. Mueve el cursor."""
        x0 = self.x
        self.isle(w, h, thick, root=0)
        left, right = x0, x0 + w - 1
        for j in range(deep):
            left += self.noise(left, salt + j) % 2 + (j > 0)
            right -= self.noise(right, salt + j + 5) % 2 + (j > 0)
            if right - left < 0 or h - thick - j < 1: break
            for x in range(left, right + 1): self.put(x, h - thick - j, '#')
        return self.mark(self.x - max(2, (w + 1) // 2), h)

    def ragged(self, x, way, lo, hi, salt):
        """Una pared que no sea un corte a cuchillo: desde la columna `x` hacia dentro (`way`, 1 o -1), en dientes de sierra. Hacia arriba la pared solo vuelve a
        salir (hace de techo, no de suelo), y de repisa a repisa hay doce casillas o mas: por ella no se sube."""
        k = lo
        while k <= hi:
            for deep in (2, 1, 0):
                tall = 4 + self.noise(k, salt + deep) % 2
                for row in range(k, min(hi + 1, k + tall)):
                    for i in range(deep): self.cells.pop((x + way * i, self.height - row), None)
                k += tall
        return self

    def drip(self, x0, x1, under, salt):
        """Colmillos bajo una losa: en la fila `under` y alguno una mas abajo."""
        for x in range(x0, x1):
            v = self.noise(x, salt) % 5
            if v < 2: self.put(x, under, '#')
            if v == 0: self.put(x, under - 1, '#')
        return self

    def trench(self, w, deep):
        """Un foso con suelo, del que se sale de un salto: caerse cuesta tiempo y no una vida. Deja el suelo como estaba."""
        was = self.h
        self.land(w, was - deep)
        self.h = was
        return self

    def slip(self, dx, h):
        """En una carrera, un sitio donde MariSAD puede meter la pata (tools/platform_check/marisa.py). El juego no lo usa."""
        self.extra.setdefault('slips', []).append([self.x + dx, h])
        return self

    def shut(self, dx, floor):
        """Una puerta cerrada en un paso, con un arco de piedra por encima hasta el techo."""
        self.lock(dx, floor + 2)
        for k in range(floor + 3, self.height + 1):
            wide = 0 if k < floor + 5 else 1 if k < floor + 9 else 2
            for x in range(dx - wide, dx + 2 + wide): self.put(self.x + x, k, '#')
        return self

    def start(self, x=3):
        self.put(x, self.h + 1, 'S')
        return self

    def button(self, h=None, boss=False):
        """La explanada del boton, con sus bloques alrededor (se llenan al pulsarlo). `boss`: delante, la pelea contra MariSAD (27/12/2026)."""
        own = LETTER[self.color]
        self.land(26, h)
        x = self.x - 26
        self.put(x + 15, self.h + 1, 'B')
        if boss: self.extra['boss'] = dict(x=x + 5, y=self.height - self.h - 1, w=13)
        self.mark(x + 16, self.h + 2)
        for dx, up, w in ((3, 3, 2), (6, 5, 2), (9, 7, 2), (12, 8, 8), (21, 7, 2), (24, 5, 2)):
            for k in range(w): self.put(x + dx + k, self.h + up, own)
        return self

    def door(self, w=14, h=None):
        self.land(w, h)
        self.put(self.x - 5, self.h + 1, 'D')
        return self.mark(self.x - 5, self.h)

    def save(self, file):
        width = max([self.x] + [x + 1 for x, _ in self.cells])
        rows = [''.join(self.cells.get((x, y), '.') for x in range(width)) for y in range(self.height)]
        rows = platform_coins.merged(rows, platform_coins.listed().get(file, []))  # las monedas del camino
        data = dict(name=self.name, theme=self.theme, back=self.back, plank=self.plank, front=self.front, goal='switch' if self.color else 'door')
        if self.color: data['color'] = self.color
        data.update(self.extra)
        data.update(rows=rows, things=self.things)
        if self.winds: data['winds'] = self.winds
        os.makedirs(OUT, exist_ok=True)
        with open(os.path.join(OUT, file + '.json'), 'w', encoding='utf-8', newline='\n') as out:
            text = json.dumps(data, ensure_ascii=False, indent='\t')
            out.write(text + '\n')
        return rows


def world1():
    """El primero: las nubes azules, que lanzan mucho mas alto si se salta cuando suben, y un muelle."""
    l = Level('Yellow Switch Palace', 'w1', color='yellow', height=26)
    l.land(12, 4).start()
    l.hill(-7, 7, 7).hill(-3, 9, 6)  # dos colinas solapadas: un camino por arriba sobre la salida
    # un pozo con suelo: para salir hay que saltar de pared en pared. Aqui no se puede morir (lejos de las colinas: desde lo alto de ellas se saltaria la pared colgada)
    l.land(12, 4)
    l.extra['tip'] = [l.x, l.x + 3]  # donde se dice como
    l.shaft(4, 7, safe=True, way=False)
    l.h = 4
    # sin peligro: una pared que solo se salta desde la nube, con suelo debajo
    l.land(12).cloud(-6, 5)
    l.land(8, 11)
    # en serio: dos nubes sobre el vacio, y arriba solo se llega saltando a tiempo
    l.gap(16).hill(-13, 5, 7).hill(-9, 6, 6)  # por abajo: quien no llega a las nubes cae aqui y vuelve a probar
    l.cloud(-13, 9).cloud(-6, 10)
    l.land(9, 16).check(-5, 16)
    # la vuelta: abajo una nube, un muelle que sube mucho y, desde lo alto, otra
    l.gap(11).cloud(-7, 11)
    l.mound(3, 8).spring(-2, 9)
    l.gap(10).cloud(-6, 15)
    l.mound(5, 21).check(-3, 21)
    # todo junto: un precipicio enorme de nube en nube
    l.gap(33).cloud(-29, 14).cloud(-19, 14).cloud(-9, 14)
    l.block('g', -24, 16, 2)
    l.button(13)
    l.hill(-7, 15, 6)  # fuera de los bloques que salen al pulsar el boton
    return l


def world2():
    """El suelo que no se pisa dos veces (al dejarlo le salen tentaculos) y bloques que se caen."""
    l = Level('Green Switch Palace', 'w2', front='water', color='green', height=20)
    l.land(12, 5).start()
    l.hill(-9, 8, 7).hill(-5, 10, 6)
    # sin peligro: una franja en llano que se cruza una vez; detras quedan los tentaculos
    l.land(14).creep(-10, 5, 5).w().w(5)
    # en serio: islas de un solo pisar sobre el agua
    l.gap(4).mound(3, 6).creep(-3, 6).w().gap(4).mound(3, 7).creep(-3, 7).w().gap(4).mound(3, 6).creep(-3, 6).w()
    l.gap(5).mound(7, 6).check(-4, 6).w()
    # la vuelta: bloques que se caen para subir de un suelo de un solo pisar a otro
    l.gap(26)
    l.hill(-21, 4, 9).hill(-13, 5, 7)
    l.falling(-24, 7).w().hill(-18, 8, 3).creep(-18, 8).w().falling(-12, 9).w().hill(-6, 10, 3).creep(-6, 10).w()
    l.mound(6, 11).w()
    # todo junto: franjas largas, que se cruzan de una vez y se saltan desde el borde
    l.gap(4).mound(8, 9).creep(-8, 9, 8).w(3).gap(5).mound(5, 9).creep(-5, 9, 5).w(1).gap(6).mound(3, 9).creep(-3, 9).w().gap(5)
    l.block('y', -12, 9, 2)
    l.button(6).w()
    return l


def world4():
    """Bloques que arrancan al pisarlos, y saltar desde ellos en marcha lanza lejos. Y suelo que cede."""
    l = Level('Red Switch Palace', 'w4', 'grey', 'lava', color='red', height=24)
    l.land(7, 5).start()
    # los primeros pinchos, en un rellano
    l.land(13, 6).spikes(-7, 7, 2).w(-1)
    # sin peligro: uno que sube, sobre tierra, hasta la meseta
    l.land(8, 5).zip(-5, 6, up=6).w().w(0, 6)
    l.land(8, 11).w()
    # en serio: atravesando la lava
    l.gap(20).zip(-18, 11, across=11).w().w(11)
    l.bit(-13, 24, 3, 8).spikes(-13, 16, 3, 'V')  # quien salta antes de tiempo da con ellos
    l.isle(6, 10).check(-4, 10).w()
    # la vuelta: saltando del bloque en marcha se llega mucho mas lejos
    l.gap(22).zip(-20, 9, across=7, up=3).w()
    l.isle(9, 15).w(-2)
    # suelo que cede, cuesta abajo
    l.gap(21).crumble(-18, 13).w().crumble(-12, 11).w().crumble(-6, 9).w()
    l.isle(5, 9).check(-3, 9).w()
    # una chimenea sobre la lava
    l.land(6, 9).shaft(9, 8)
    l.h = 9
    # todo junto
    l.gap(28).zip(-26, 9, across=8).w().w(8).crumble(-13, 10).w().zip(-7, 9, across=3, up=4).w().w(3, 4)
    l.block('y', -22, 12, 2)
    l.button(12).w()
    return l


def world5():
    """Una torre con interruptores: cada compuerta se abre al tocar todos los suyos, y se desliza dentro del suelo. Y muelles de pared."""
    l = Level('Blue Switch Palace', 'w5', 'grey', height=66, color='blue')
    H, W = 66, 40
    for h in range(1, H + 1):
        for x in list(range(0, 3)) + list(range(W - 3, W)): l.put(x, h, '#')
    def shelf(x, h, w, thick=2):
        for k in range(w):
            for t in range(thick): l.put(x + k, h - t, '#')
    l.h = 5
    shelf(3, 5, 34, 5)
    l.start(5)

    # primer piso, sin peligro: dos interruptores a la vista y la compuerta encima, en medio
    shelf(3, 17, 15); shelf(22, 17, 15)
    l.x = 18
    l.gate(0, 17, 4, 2, across=-4, group=1)
    l.x = 0
    l.plank_at(8, 8, 4).w().plank_at(3, 11, 4).w().touch(5, 12, 1)
    l.plank_at(30, 8, 4).w().plank_at(33, 11, 4).w().touch(34, 12, 1)
    l.plank_at(24, 9, 4).w().plank_at(17, 11, 5).w().plank_at(18, 14, 4).w().mark(23, 17).w()
    l.check(10, 17)  # a la izquierda de la compuerta: por ahi se pasa para ir al muelle de pared

    # segundo piso, en serio: tres interruptores, con un muelle de pared para subir
    shelf(3, 37, 12); shelf(19, 37, 18, 1)  # de una casilla: hay que poder saltar por debajo
    l.x = 15
    l.gate(0, 37, 4, 2, across=-4, group=2)
    l.x = 0
    l.plank_at(6, 20, 5).w().wall(3, 25, '>', 3).air(5, 25, 1).plank_at(7, 25, 6).w().touch(9, 26, 2)
    l.plank_at(16, 28, 5).w().crumble(23, 30).w().plank_at(29, 32, 5).w().touch(31, 33, 2)
    l.plank_at(21, 33, 5).w().touch(23, 34, 2)
    l.plank_at(15, 34, 4).w().mark(20, 37).w()

    # arriba, la vuelta y todo junto: dos interruptores, uno a cada lado, y el boton tras la ultima compuerta
    shelf(3, 53, 17, 1); shelf(24, 53, 13)
    l.x = 20
    l.gate(0, 53, 4, 2, across=4, group=3)
    l.x = 0
    l.plank_at(29, 40, 5).w().check(31, 40)
    l.wall(36, 45, '<', 3).air(34, 45, -1).plank_at(26, 45, 5).w().plank_at(32, 48, 4).w().touch(33, 49, 3)
    l.crumble(19, 45).w().plank_at(7, 46, 5).w().wall(3, 50, '>', 3).air(5, 50, 1).plank_at(7, 49, 4).w().touch(8, 50, 3)
    l.plank_at(14, 49, 5).w().plank_at(20, 50, 4).w().mark(26, 53).w()
    shelf(8, 56, 11, 1)
    l.put(11, 57, 'B')
    for x, h, w in ((4, 56, 3), (3, 59, 2), (15, 60, 3), (21, 58, 3), (8, 60, 3)):
        for k in range(w): l.put(x + k, h, 'b')
    l.mark(19, 53).w().mark(12, 58).w()
    l.x = W
    return l


def world8():
    """Burbujas que disparan, y nubes rosas que aguantan una sola vez."""
    l = Level('Orange Switch Palace', 'w8', 'mush', height=24, color='orange')
    l.land(6, 4).start()
    l.land(5, 6)
    # sin peligro: una burbuja en llano, para subir a la meseta
    l.land(11, 4).bubble(-5, 6)
    l.land(8, 10).w()
    # en serio: de burbuja en burbuja sobre el vacio
    l.gap(18).bubble(-15, 11).bubble(-8, 12)
    l.isle(7, 10).check(-5, 10).w()
    # la vuelta: nubes rosas entre burbujas
    l.gap(21).puff(-18, 11).w().bubble(-13, 14).puff(-6, 12).w()
    l.isle(6, 13).w()
    # y hacia arriba
    l.gap(14).puff(-11, 15).w().bubble(-7, 17).puff(-3, 19).w()
    l.isle(6, 20).check(-4, 20).w()
    # todo junto, cuesta abajo
    l.gap(26).bubble(-23, 21).puff(-17, 16).w().bubble(-11, 17).puff(-5, 11).w()
    l.block('y', -20, 12, 2)
    l.button(9).w()
    return l


def world9():
    """El viento: corrientes que suben y rachas que van y vienen, con cristales."""
    l = Level('Purple Switch Palace', 'w9', 'grey', 'water', height=24, color='purple')
    l.land(6, 5).start()
    l.land(5, 7)
    # sin peligro: una corriente que sube, sobre tierra
    l.land(11, 5).wind(-5, 17, 4, 12, vy=-120)
    l.land(8, 14).w()
    # en serio: un precipicio con tres columnas de aire
    l.gap(30).wind(-26, 20, 3, 20, vy=-110).wind(-17, 20, 3, 20, vy=-110).wind(-8, 20, 3, 20, vy=-110)
    l.through(-25, 16).through(-16, 16).through(-7, 20).through(-3, 19)
    l.isle(7, 14).check(-5, 14).w()
    # la vuelta: viento en contra a ratos; hay que saltar cuando para, o coger el cristal
    l.gap(8).isle(3, 14).w().gap(8).isle(3, 14).w().gap(9).isle(6, 14).w()
    l.wind(-37, 20, 31, 10, vx=-150, period=200, on=110)
    l.crystal(-31, 16).crystal(-20, 16).crystal(-9, 16)
    # cristales y aire, subiendo
    l.gap(20).wind(-18, 22, 3, 22, vy=-100).crystal(-11, 19).wind(-7, 22, 3, 22, vy=-100)
    l.through(-17, 19).through(-6, 19)
    l.isle(6, 19).check(-4, 19).w()
    # todo junto: bajando con viento a favor, que empuja de mas
    l.gap(12).isle(3, 13).w().gap(12).isle(3, 12).w().gap(14)
    l.wind(-44, 24, 40, 16, vx=170, period=180, on=100).crystal(-22, 15).crystal(-8, 13)
    l.block('y', -26, 10, 2)
    l.button(8).w()
    return l


def world10():
    """El bloque con flecha, que se monta y se dirige con arriba y abajo. Con troncos y tentaculos."""
    l = Level('Brown Switch Palace', 'w10', 'wood', 'swamp', color='brown', height=24)
    l.land(12, 5).start()
    l.hill(-10, 8, 6).hill(-6, 10, 5)
    # sin peligro: se monta sobre tierra y sube a la meseta dirigiendolo
    l.land(18).mover(-16, 6, 10).w()
    l.land(8, 10).w()
    # en serio: cruzar el pantano montado
    l.gap(24).mover(-23, 10, 17).w()
    l.mound(7, 10).check(-5, 10).w()
    # la vuelta: esquivar lo que cuelga y lo que asoma
    l.gap(28).mover(-27, 10, 22).w()
    l.bit(-18, 24, 3, 11).spikes(-18, 13, 3, 'V').bit(-11, 8, 3, 8).spikes(-11, 9, 3)
    l.mound(7, 11).w()
    l.gap(14).log(-11, 10).w().log(-5, 12).w()
    l.hill(-4, 8, 6).hill(0, 10, 5)
    l.mound(7, 13).creep(-5, 13, 3).check(-6, 13).w()
    # todo junto: flecha, tronco y otra flecha
    l.gap(34).mover(-33, 13, 10).w().log(-19, 13).w().mover(-13, 12, 10).w()
    l.block('r', -34, 9, 3)
    l.button(9).w()
    return l


# ------------------------------------------------------------------ el Black Switch: casetes, cristales y, al final, la sala de MariSAD
def w_entrada(l):
    """Sin peligro: dos escalones que se turnan, sobre suelo firme."""
    o = l.x
    l.land(5, 7)
    l.land(18, 6).cas('1', -11, 9).cas('2', -6, 12).way((-10, 9), (-5, 12))
    l.land(9, 14).way((-6, 14))
    with l.at(o): l.rock(0, 32, 22, 3, salt=11)


def w_puente(l):
    """En serio: cuatro turnos seguidos sobre el vacio."""
    l.gap(26).cas('1', -23, 13).cas('2', -17, 13).cas('1', -11, 13).cas('2', -5, 13).way((-22, 13), (-16, 13), (-10, 13), (-4, 13))
    l.crag(8, 13, deep=4).check(-5, 13).way((-4, 13))


def w_cristales(l):
    """La vuelta: el salto del cristal mientras sale el bloque siguiente."""
    l.gap(22).crystal(-19, 15).cas('1', -14, 13).crystal(-8, 15).cas('2', -5, 12).way((-13, 13), (-4, 12))
    l.crag(6, 12, deep=4).way((-3, 12))


def w_pasillo(l):
    """Un pasillo bajo con el suelo lleno de pinchos: los escalones se turnan y hay un suelo que cede entre medias."""
    o = l.x
    l.land(34, 9)
    with l.at(o):
        l.spikes(3, 10, 28)
        l.cas('1', 5, 12).cas('2', 11, 12).crumble(17, 12).cas('1', 23, 12).cas('2', 28, 12)
        l.rock(2, 30, 19, 3, salt=12)
        l.way((6, 12), (12, 12), (18, 12), (24, 12), (29, 12), (33, 9))
    l.land(6, 12).way((-3, 12))


def w_subida(l):
    """Y hacia arriba, de un color al otro."""
    l.gap(14).cas('1', -12, 15).cas('2', -6, 18).cas('1', -11, 21).way((-11, 15), (-5, 18), (-10, 21))
    l.crag(7, 22, deep=5).check(-4, 22).way((-3, 22))


def w_todo(l):
    """Todo junto: bajando, con suelo que cede y cristales."""
    l.gap(30).cas('2', -27, 19, 2).crumble(-22, 17).cas('1', -16, 15, 2).crystal(-11, 16).cas('2', -7, 13)
    l.way((-26, 19), (-21, 17), (-15, 15), (-6, 13))
    l.block('y', -18, 20, 2)


def w_sala(l):
    """La sala de MariSAD, aparte (el, 27/12/2026): ancha, con muros, techo alto y sin las siluetas del boton. Los pilares tapan las dos puertas."""
    l.land(8, 9).way((-4, 9)).check(-3, 9)     # a la puerta de la sala: al perder, no se repite lo de antes
    o = l.x
    l.land(36, 9)
    with l.at(o):
        l.stone(0, 13, l.height, 2).stone(20, 13, l.height, 2)
        l.rock(2, 18, 22, 2, salt=13)
        l.rock(22, 14, 17, 3, salt=14)
    l.extra['boss'] = dict(x=o + 2, y=l.height - 9 - 1, w=18)


def lost():
    """El ultimo interruptor: los bloques de casete, que se turnan al compas de la cancion, y cristales. Al final, MariSAD en su sala, y detras el boton."""
    l = Level('Black Switch Palace', 'wl', 'grey', height=28, color='black')
    l.cassettes(95, 37)
    l.land(7, 6).start()
    for room in (w_entrada, w_puente, w_cristales, w_pasillo, w_subida, w_todo): room(l)
    w_sala(l)
    l.button(9).w()
    return l


# ------------------------------------------------------------------ The Uprising: el castillo por fuera. Llaves, compuertas, ascensores y suelo que cede
def u_patio(l):
    """Sin peligro: una llave a la vista y la primera puerta."""
    l.land(16).plank_at(-13, 7, 4).w().key(-12, 8)
    l.hill(-16, 7, 8).hill(-9, 8, 5)
    l.shut(-5, 4)
    l.land(5).w()


def u_pilares(l):
    """Tres pilares con puas que caen a turnos desde la roca, con sitio para esperar entre uno y otro."""
    o = l.x
    l.land(34)
    with l.at(o):
        l.rock(2, 30, 13, 3, salt=4)
        l.skewer(6, 20, 9, 7, phase=0).skewer(14, 20, 9, 7, phase=63).skewer(22, 20, 9, 7, phase=126)
        l.way((11, 4), (19, 4), (30, 4))
    l.check(-3, l.h)


def u_ascensor(l):
    """La llave esta arriba: por el ascensor y el suelo que cede."""
    l.gap(8).slide(-6, 4, up=6).w().w(0, 6)
    l.crag(4, 11, deep=3).w()
    l.gap(16).crumble(-14, 11).w().crumble(-9, 12).w().crumble(-4, 13).w()
    l.crag(5, 13, deep=5).w().key(-2, 14)
    l.gap(4).crag(3, 9, deep=2).w().gap(4).crag(8, 6, deep=3).check(-5, 6).w()
    l.land(12).spikes(-9, 7, 2)
    l.shut(-4, 6)
    l.land(4).w()


def u_salas(l):
    """Una sala cerrada, como las suyas: tres interruptores (sobre el foso, en la chimenea y en el balcon) abren la compuerta del fondo."""
    o = l.x
    l.land(8, 6)
    l.land(14, 3)
    l.land(36, 6)
    with l.at(o):
        l.rock(2, 50, 23, 3, salt=7).stone(0, 10, l.height, 2)
        l.spikes(9, 4, 12)
        l.crumble(10, 7).crumble(16, 7)
        l.way((12, 7), (17, 7))
        l.touch(18, 11).through(18.5, 9)
        l.way((26, 6))
        l.stone(26, 10, 18, 2).stone(32, 10, 18, 2)
        l.touch(30, 18)
        l.extra['route'].append([o + 30.5, 17, 0])
        l.slide(35, 10, 3, across=5, period=240).way((37, 10))
        l.stone(45, 13, 14, 6).way((47, 14))
        l.touch(49, 17)
        l.extra['route'].append([o + 49.5, 15, 0])
        l.stone(54, 10, l.height, 2).gate(54, 9, 2, 3, up=4)
        l.way((51, 6), (57, 6))
    l.land(8, 6).check(-4, 6).w()


def u_muralla(l):
    """Afuera: se sube por el muro y se corre por las almenas, con aire de cara y dos prensas."""
    l.shaft(6, 7)
    l.crag(9, 13, deep=4).w(-2)
    l.gap(7).crag(5, 13, deep=3).w()
    l.gap(8).wind(-8, 19, 8, 9, vx=-110, period=220, on=90)
    l.crag(7, 12, deep=4).check(-4, 12).w()
    o = l.x
    l.land(24, 10)
    with l.at(o):
        l.press(6, 19, 3, 4, 5, phase=0).press(15, 19, 3, 4, 5, phase=95)
        l.way((11, 10), (20, 10))
    l.gap(6).crag(6, 11, deep=4).w()


def u_torre(l):
    """La torre: un bloque que se cae y uno que arranca hacia arriba."""
    l.gap(6).falling(-4, 12, 3).w()
    l.gap(6).zip(-4, 11, 3, up=8).w()
    l.gap(1).crag(8, 20, deep=5).check(-5, 20).w()


def u_llave(l):
    """Todo junto: la ultima llave, sobre el vacio, y abajo la puerta que abre."""
    l.gap(22).slide(-20, 17, across=6, period=300).w().w(6).crumble(-9, 18).w().crumble(-4, 19).w()
    l.crag(4, 20, deep=4).w().key(-2, 21)
    l.gap(5).crag(3, 17, deep=2).w().gap(5)
    o = l.x
    l.land(34, 7).w()
    with l.at(o): l.hill(1, 10, 9).hill(8, 12, 7).shut(7, 7)


def r_saltos(l, base, key=False):
    """Un tramo mas de carrera (el, 28/12/2026: mas largas y con todo): carrerilla y salto largo; un foso con trampolines, por el que se pasa por arriba de tabla en
    tabla; y una columna de aire a rachas que sube a las islas de arriba, el camino rapido. Todo va con el reloj o esta quieto, y todo foso tiene suelo.
    Con un punto de control: en la carrera, caerse cuesta tiempo y no volver a la salida. Con `key` (el, 28/12/2026: tambien llaves y puertas), una llave encima de la
    tabla de en medio, que tambien se coge desde el trampolin, y al salir del foso, la puerta que abre."""
    l.land(9, base).w()
    l.check(-6, base)
    l.trench(8, 3)
    l.slip(-4, base - 3)
    l.land(6, base).w()
    o = l.x
    l.trench(26, 3)
    with l.at(o):
        l.spring(4, base - 2).spring(12, base - 2).spring(20, base - 2)
        l.plank_at(3, base + 2, 4).w().plank_at(11, base + 4, 4).w().plank_at(19, base + 3, 4).w()
        if key: l.key(12, base + 7)
    l.land(7, base).w()
    if key: l.shut(-3, base)
    o = l.x
    l.land(30, base).w(-6).w(10)
    with l.at(o):
        l.wind(5, base + 8, 3, 8, vy=-115, period=160, on=100)
        l.isle_at(10, base + 6, 6).isle_at(20, base + 4, 5)
        l.spikes(16, base + 1, 3)
        l.slip(22, base)


def r_burbujas(l, base, key=False):
    """Burbujas (el, 28/12/2026): dos sobre un foso con suelo. La primera te traga en el salto y te dispara a la segunda, y esta al otro lado; por abajo tambien se
    pasa, mas despacio. Con `key`, una llave entre las dos, que desde el suelo del foso se alcanza de un salto."""
    l.land(6, base).w()
    l.trench(18, 3).bubble(-15, base + 1).bubble(-8, base + 2)
    if key: l.key(-11, base + 2)
    l.land(7, base).w()
    l.check(-4, base)


def u_carrera(l):
    """La carrera contra MariSAD: solo piezas que van con el reloj. Los fosos tienen suelo: caerse cuesta tiempo. `slip`: donde ella puede meter la pata."""
    o = l.x
    l.land(30, 7)
    with l.at(o):
        l.spikes(9, 8, 2).spikes(21, 8, 2)
        l.way((15, 7), (26, 7))
    l.trench(7, 3)
    l.slip(-4, 4)
    o = l.x
    l.land(28, 7)
    with l.at(o):
        l.way((12, 7), (25, 7))
        l.rock(3, 22, 16, 3, salt=21)
        l.skewer(7, 32, 19, 6, phase=20).skewer(17, 32, 19, 6, phase=115)
    l.land(4, 8).land(4, 9).land(6, 10).w()
    l.trench(8, 3)
    l.slip(-4, 7)
    l.land(9, 10).w()
    o = l.x
    l.land(16, 7)
    with l.at(o):
        l.hill(0, 9, 8).hill(6, 11, 6)
        l.spring(6, 8)
        l.bit(9, 14, 5, 1)
        l.way((13, 7))
        l.slip(11, 14)
    l.trench(20, 3)
    l.slide(-17, 8, 3, across=4, period=170).slide(-9, 8, 3, across=4, period=170, phase=85)
    l.slip(-10, 4)
    o = l.x
    l.land(28, 9).check(-27, 9)
    with l.at(o):
        l.way((8, 9), (17, 9), (26, 9))
        l.spikes(3, 10, 2).press(10, 17, 3, 3, 5, phase=60).press(19, 17, 3, 3, 5, phase=150)
    l.land(6, 7).w(2)
    l.shaft(7, 8, safe=True, way=False)
    l.land(5, 15).w()
    r_saltos(l, 9)
    r_burbujas(l, 9, key=True)
    o = l.x
    l.land(44, 7).w(-6).w(16)
    with l.at(o):
        l.rock(10, 26, 16, 3, salt=22)
        l.spikes(9, 8, 2).skewer(17, 32, 19, 6, phase=70).spikes(29, 8, 3)
        l.shut(24, 7)
    l.put(l.x - 5, l.h + 1, 'D')


def uprising():
    """W1X: el castillo. Cinco salas y, al final, Raymond enciende las trampas y se corre contra MariSAD."""
    l = Level('The Uprising', 'uprising', 'grey', height=32)
    l.land(12, 4).start()
    for room in (u_patio, u_pilares, u_ascensor, u_salas, u_muralla, u_torre, u_llave): room(l)
    l.extra['event'] = dict(kind='engine', at=l.x - 22)
    l.extra['race'] = dict(x=l.x - 18, y=l.height - l.h - 1)
    u_carrera(l)
    return l


# ------------------------------------------------------------------ Cataclysm: sobre la lava, bloques que caen, arrancan y se turnan, y el incendio
def c_entrada(l):
    o = l.x
    l.falling(2, 6).w().falling(8, 7).w().block('y', 5, 6, 2).gap(14).land(5, 8).w()
    with l.at(o): l.rock(0, 17, 19, 3, salt=31)
    l.gap(5).crag(3, 9, deep=3).w().gap(5).crag(4, 9, deep=3).w()
    l.cas('1', 3, 10).w().cas('2', 9, 11).w().block('g', 6, 9, 2).gap(15).crag(7, 12, deep=4).check(-4, 12).w()


def c_flecha(l):
    """El bloque con flecha, por una garganta de pinchos: hay que dirigirlo."""
    o = l.x
    l.land(8, 12).w()
    l.gap(40)
    with l.at(o):
        l.mover(9, 11, 35)
        l.stone(17, 15, l.height, 3).spikes(17, 14, 3, 'V').stone(17, 1, 6, 3).spikes(17, 7, 3)
        l.stone(28, 13, l.height, 3).spikes(28, 12, 3, 'V').stone(28, 1, 4, 3).spikes(28, 5, 3)
        l.way((13, 11), (18, 11), (22, 10), (26, 9), (30, 9), (34, 9), (38, 10), (42, 10))     # de pie sobre el bloque: con sitios en el aire, check.py se iba saltando por delante
    l.crag(8, 12, deep=5).check(-5, 12).w()


def c_hueco(l):
    """El primero solo para el negro: 20 casillas al mismo nivel; un salto corriendo cruza menos de 10."""
    l.block('k', 3, 12, 3).w().block('k', 9, 13, 3).w().block('k', 15, 12, 3).w().gap(20).crag(6, 12, deep=4).check(-3, 12).w()


def c_arranque(l):
    l.gap(4).crag(3, 7, deep=2).spring(-1, 8).w().air(-1, 10, 1).gap(4).crag(5, 14, deep=6).w()
    l.zip(3, 13, across=7).w().w(7).block('r', 6, 11, 2).gap(17).crag(5, 13, deep=5).w()
    l.falling(3, 13, 2).w().falling(8, 14, 2).w().falling(13, 13, 2).w().block('b', 5, 12, 2).block('o', 10, 12, 2).gap(18).crag(5, 12, deep=4).w()
    l.gap(5).crag(3, 13, deep=3).w()


def c_alto(l):
    """El segundo solo para el negro, hacia arriba."""
    l.block('k', 3, 13, 2).w().block('k', 8, 15, 2).w().block('k', 13, 16, 2).w().block('k', 18, 15, 3).w().gap(23).crag(8, 14, deep=6).check(-5, 14).w()


def c_sala(l):
    """El horno: una sala con dos interruptores (uno en la chimenea, otro al final de los casetes) y su compuerta."""
    o = l.x
    l.land(10, 14)
    l.land(30, 8)
    l.land(12, 12)
    with l.at(o):
        l.rock(2, 50, 24, 2, salt=33).stone(0, 18, l.height, 2)
        l.way((7, 14))
        l.spikes(13, 9, 24)
        l.cas('1', 14, 11).cas('2', 20, 11).cas('1', 26, 11).cas('2', 32, 11)
        l.way((15, 11), (21, 11))
        l.stone(20, 16, 20, 1).stone(25, 16, 20, 1)
        l.touch(22, 19)
        l.extra['route'].append([o + 22.5, 18, 0])
        l.way((27, 11), (33, 11), (43, 12))
        l.touch(36, 16)
        l.extra['route'].append([o + 36.5, 15, 0])
        l.stone(48, 16, l.height, 2).gate(48, 15, 2, 3, up=4)
        l.way((51, 12))
    l.land(6, 12).check(-3, 12).w()


def c_final(l):
    """Lo ultimo, todo junto."""
    l.gap(26).cas('1', -24, 13).w().cas('2', -18, 13).w().falling(-12, 12).w().zip(-6, 10, across=2, up=-2).w()
    l.crag(3, 9, deep=2).w().gap(4)
    o = l.x
    l.land(17, 7).press(-14, 14).press(-7, 14, phase=95).w(6)
    with l.at(o): l.rock(0, 17, 17, 3, salt=34)


def c_huida(l):
    """El incendio: se corre hacia la puerta con el fuego detras. Todo seguido, sin nada que haga esperar."""
    l.land(12, 7).check(-9, 7).w(-4)
    l.extra['event'] = dict(kind='fire', at=l.x - 6, speed=420)
    l.gap(4).land(9, 8).w().gap(4).crag(6, 9).w().gap(4).crag(5, 10).w()
    l.gap(8).crumble(-6, 10).w().land(12, 8).w().mound(7, 10).w().land(6, 8).check(-4, 8).w()     # a mitad de la huida
    l.gap(5).crag(6, 9).spring(-2, 10).w().gap(4).crag(6, 13, deep=5).w().gap(5).crag(5, 12, deep=4).w()
    l.gap(9).slide(-7, 11, across=3, period=170).w()
    o = l.x
    l.land(20, 8).w().spikes(-12, 9, 2)
    with l.at(o): l.rock(2, 14, 16, 3, salt=35)
    l.gap(5).crag(4, 9).w().gap(5).crag(4, 10).w()
    l.gap(5).land(8, 8).check(-5, 8).w()
    for tramo in (c_derrumbe, c_garganta, c_saltos, c_recta): tramo(l)
    l.door(18, 8)


# la huida sigue (el, 28/12/2026: «el escape del fuego tiene que ser mas largo»): cuatro tramos mas, cada uno con lo suyo y su punto de control, sin nada que haga esperar
def c_derrumbe(l):
    """El suelo se viene abajo: bloques que caen y tablas que se rompen."""
    o = l.x
    l.gap(44)
    with l.at(o):
        l.falling(3, 8).w().falling(10, 9).w().falling(17, 9).w()
        l.crumble(24, 10, 5).w().crumble(33, 9, 5).w().falling(41, 8).w()
    o = l.x
    l.land(12, 8).spikes(-7, 9, 2).w()
    with l.at(o): l.rock(1, 10, 16, 3, salt=41)
    l.check(-2, 8)


def c_garganta(l):
    """Techo bajo y puas que saltar sin pasarse; a la salida, un precipicio que solo cruzan los negros."""
    o = l.x
    l.land(28, 8)
    with l.at(o):
        l.rock(0, 24, 15, 2, salt=36)
        l.spikes(9, 9, 2).spikes(18, 9, 3)
        l.way((14, 8), (25, 8))
    l.block('k', 3, 9, 3).w().block('k', 10, 10, 3).w().block('k', 17, 9, 3).w().gap(23)
    l.land(10, 8).check(-6, 8).w()


def c_saltos(l):
    """Muelle arriba, por las islas altas, y abajo por las que se mueven y la que sale disparada."""
    l.gap(4).crag(5, 8).spring(-2, 9).w()
    l.gap(4).crag(7, 13, deep=5).w().gap(5).crag(4, 13, deep=4).w()
    l.gap(9).slide(-7, 11, across=3, period=170).w()
    l.crag(5, 10).w()
    l.gap(20).zip(-17, 9, across=9).w().w(9)
    l.land(10, 8).check(-5, 8).w()


def c_recta(l):
    """La ultima: de todo un poco y la puerta al fondo."""
    l.gap(5).crag(3, 9).w().gap(4).crag(3, 10).w()
    l.gap(12).crumble(-9, 9, 6).w()
    o = l.x
    l.land(22, 8).spikes(-15, 9, 2).spikes(-7, 9, 2).w()
    with l.at(o): l.rock(3, 16, 16, 3, salt=37)
    l.gap(5).crag(4, 10).w().gap(5)


def cataclysm():
    """W2X: el castillo de lava. Dos precipicios que solo cruzan los bloques negros y, al final, todo ardiendo."""
    l = Level('Cataclysm', 'cataclysm', 'grey', 'lava', height=28)
    l.cassettes(134, 44)
    l.land(11, 5).start()
    for room in (c_entrada, c_hueco, c_flecha, c_arranque, c_alto, c_sala, c_final, c_huida): room(l)
    l.w()
    return l


# ------------------------------------------------------------------ World of Chaos: la puerta al otro lado del puente, y la torre de vuelta (el, 28/12/2026)
BX, TOP = 46, 70    # donde empieza el puente, y a que altura estan el puente y la puerta
C0 = BX + 22        # la primera columna de la torre, por detras del pilar del castillo (28 de ancho)


def x_llegada(l):
    """El paseo hasta el puente, corto y con suelo debajo: caerse cuesta tiempo. Acaba en un punto de control."""
    l.land(10, 68).start().w()
    l.hill(-7, 72, 5).hill(-1, 66, 6)
    l.trench(7, 4).cloud(-5, 68)
    l.land(7, 68).w().spring(-2, 69)
    l.plank_at(0, 74, 4).w()
    l.trench(12, 4).crumble(-7, 73).w().crumble(-3, 72).w()
    l.land(BX - l.x, TOP).check(-6, TOP).w()


def x_puente(l):
    """La puerta, ahi mismo. Raymond pisa el puente y BF cae hasta abajo; por el tunel de debajo del castillo se llega a la torre."""
    l.extra['event'] = dict(kind='bridge', at=BX + 6)
    l.bridge(0, TOP, 14)
    l.stone(0, 1, 4, 14)                       # el fondo, sin peligro
    l.gap(14)
    l.stone(0, 1, 4, 8).stone(0, 9, TOP, 8)    # el pilar del castillo, con su tunel
    l.put(BX + 17, TOP + 1, 'D')
    l.check(2, 4)
    l.extra.setdefault('route', []).extend([[BX + 9, 4], [BX + 16, 4]])
    l.gap(8)


def x_paredes(l):
    """Primer piso: un foso con suelo que se rompe y, al fondo, una chimenea de salto en pared con puas."""
    l.stone(0, 1, 4, 6).stone(6, 1, 2, 12).spikes(6, 3, 12).stone(18, 1, 4, 10)
    l.way((2, 4)).crumble(8, 5, 2).w().crumble(13, 6, 2).w().way((20, 4))
    l.stone(22, 8, 20, 2).stone(0, 19, 20, 24)
    l.spikes(27, 12, 1, 'L').spikes(24, 16, 1, 'R')
    l.way((26, 4), (23, 20))
    l.check(22, 20)


def x_cielo(l):
    """Segundo piso, hacia atras: nubes sobre las puas y, para subir, una nube rosa, otra azul y un muelle."""
    l.spikes(5, 21, 14)
    l.cloud(16, 23).w().cloud(9, 24).w().way((3, 20))
    l.puff(0, 25).w().cloud(3, 28).w().plank_at(0, 31, 3).w().spring(0, 32)
    l.stone(5, 35, 36, 23)
    l.way((7, 36)).check(6, 36)


def x_viento(l):
    """Tercer piso: dos columnas de aire sobre las puas, y otra mas grande para subir."""
    l.spikes(9, 37, 13)
    l.wind(10, 45, 3, 9, vy=-110).through(11, 43).plank_at(14, 43, 3).w()
    l.wind(18, 46, 3, 10, vy=-110).through(19, 44).way((23, 36))
    l.wind(24, 57, 3, 21, vy=-130).through(25, 53)
    l.stone(0, 51, 52, 23)
    l.way((21, 52)).check(21, 52)


def x_arriba(l):
    """Cuarto piso, hacia atras: de burbuja en burbuja y, al final, la pluma hasta lo alto del castillo."""
    l.spikes(4, 53, 14)
    l.bubble(16, 55).through(16, 55).bubble(10, 58).through(10, 58)
    l.plank_at(0, 59, 4).w().check(2, 59)
    l.feather(1, 61).through(1, 61)


def chaos():
    """W3X: el castillo de las nubes."""
    l = Level('World of Chaos', 'chaos', 'grey', 'clouds', height=84)
    x_llegada(l)
    x_puente(l)
    l.stone(28, 1, TOP + 6, 4)                 # la pared del fondo de la torre
    with l.at(C0):
        for piso in (x_paredes, x_cielo, x_viento, x_arriba): piso(l)
    # la roca, a mordiscos: las dos caras del hueco del puente, el pilar y la pared del fondo (la de la chimenea, no), y colmillos bajo las losas
    for x, way, lo, hi, salt in ((BX - 1, -1, 17, TOP - 3, 3), (BX + 14, 1, 17, TOP - 3, 9), (BX + 21, -1, 24, TOP - 3, 5), (C0 + 28, 1, 24, TOP + 4, 7)):
        l.ragged(x, way, lo, hi, salt)
    for x0, x1, under, salt in ((BX + 15, BX + 21, 8, 2), (C0 + 2, C0 + 22, 18, 11), (C0 + 9, C0 + 27, 34, 13), (C0 + 2, C0 + 20, 50, 17)):
        l.drip(x0, x1, under, salt)
    l.extra['route'] += [[BX + 19, TOP], [BX + 17, TOP]]
    l.x = C0 + 32
    return l


# ------------------------------------------------------------------ Hakurei II: el ultimo, un repaso de todo. Raymond y la carrera
def h_principio(l):
    l.land(12).cloud(-7, 6)
    l.land(6, 11).w()
    l.gap(20).cas('1', -18, 12).w().cas('2', -12, 12).w().cas('1', -6, 13).w()
    l.crag(7, 13, deep=5).check(-4, 13).w()


def h_suelo(l):
    """Suelo de un solo pisar y bloques que se caen."""
    l.gap(18).falling(-16, 13).w().bit(-10, 14, 3).creep(-10, 14).w().falling(-4, 13).w()
    l.crag(5, 14, deep=4).w()


def h_arranque(l):
    l.gap(22).zip(-20, 12, across=8).w().w(8).crystal(-6, 15)
    l.crag(7, 14, deep=5).check(-4, 14).w()


def h_pluma(l):
    l.gap(30).feather(-27, 16)
    l.bit(-18, 28, 3, 12).bit(-10, 10, 3, 10)
    l.crag(7, 11, deep=4).check(-4, 11).w()


def h_santuario(l):
    """La sala del santuario: una campana en la chimenea y otra sobre las burbujas, y la compuerta."""
    o = l.x
    l.land(8, 11)
    l.land(30, 6)
    l.land(10, 11)
    with l.at(o):
        l.rock(2, 46, 24, 2, salt=51).stone(0, 15, l.height, 2)
        l.way((5, 11))
        l.spikes(17, 7, 14)
        l.stone(9, 10, 18, 2).stone(15, 10, 18, 2)
        l.touch(13, 18)
        l.extra['route'].append([o + 13.5, 17, 0])
        l.bubble(18, 9).bubble(24, 12).touch(28, 15).bubble(30, 11)
        l.through(18, 9)
        l.through(24, 12)
        l.extra['route'].append([o + 28.5, 14, 0])
        l.way((34, 6), (41, 11))
        l.stone(42, 15, l.height, 2).gate(42, 14, 2, 3, up=4)
        l.way((46, 11))
    l.land(6, 11).check(-3, 11).w()


def h_pared(l):
    """Y la pared, una vez mas."""
    l.gap(3).land(8, 6).skewer(-5, 26, 14, 6).w(3)
    l.land(10).spikes(-7, 7, 2).shaft(6, 9)


def h_camino(l):
    """El camino del final: aqui sale Raymond. Detras, la carrera."""
    l.gap(2)
    l.land(58, 6)
    l.extra['scene'] = l.x - 46
    l.extra['race'] = dict(x=l.x - 10, y=l.height - l.h - 1)
    l.mark(l.x - 10, l.h).w()
    l.extra['limit'] = l.x - 6


def h_carrera(l):
    """La carrera: el precipicio en el que salta Raymond, y luego fosos con suelo, pilares, la pared y el santuario. `slip`: donde ella puede meter la pata."""
    l.gap(7).land(10, 4).spikes(-4, 5).w(2)
    o = l.x
    l.land(24, 2)
    with l.at(o):
        l.bit(3, 5, 4, 1).w().bit(11, 7, 4, 1).w().bit(18, 7, 4, 1).w().bit(21, 4, 3, 2)
        l.hill(1, 8, 9).hill(12, 10, 8)
        l.slip(9, 2)
    l.land(30, 7).skewer(-23, 26, 13, 6, phase=20).skewer(-15, 26, 13, 6, phase=150).skewer(-7, 26, 13, 6, phase=90).w(-2)
    l.land(6).shaft(7, 9, safe=True, way=False)
    l.w()
    l.gap(16).crystal(-9, 17)
    l.hill(-14, 7, 6).hill(-7, 9, 6)
    l.crag(7, 12, deep=4).check(-4, 12).w()
    l.trench(19, 3)
    l.slide(-17, 12, across=5, period=150).slide(-9, 13, across=5, period=150, phase=75)
    l.slip(-10, 9)
    l.land(8, 12).spring(-2, 13).w(-2)
    l.gap(12).hill(-11, 10, 5).hill(-6, 13, 5)
    l.crag(9, 17, deep=6).w()
    l.gap(6).crag(6, 13).w().gap(6)
    o = l.x
    l.land(22, 8).w(-1)
    with l.at(o): l.spikes(5, 9, 2).spikes(14, 9, 2)
    l.trench(7, 3).slip(-4, 5)
    o = l.x
    l.land(16, 8).w()
    with l.at(o):
        l.spring(5, 9)
        l.bit(8, 15, 5, 1)
        l.slip(10, 15)
    l.land(4, 9).land(4, 10).land(6, 11).w()
    l.gap(5).crag(5, 10).w().gap(5).crag(5, 9).w().gap(5)
    r_saltos(l, 9, key=True)
    r_burbujas(l, 9)
    o = l.x
    l.land(46, 8).w(-8).w(8).w(18)
    with l.at(o):
        l.rock(6, 34, 17, 3, salt=52)
        l.spikes(8, 9, 2).spikes(17, 9, 2).spikes(26, 9, 3).skewer(33, 26, 12, 6, phase=60)
    l.put(l.x - 5, l.h + 1, 'D')


def hakurei():
    """Lost World: el ultimo, un repaso de todo. Al final, un camino largo sin precipicios en el que sale Raymond. Y detras, la carrera contra Marisa (26/12/2026):
    la puerta de ese camino se va volando hasta la `D`. En la carrera, solo piezas que van con el reloj: si no, ella las veria en su sitio y BF no (PlatformRace). Al
    cambiarla: python tools/platform_check/marisa.py"""
    l = Level('Hakurei II', 'hakurei', 'wood', height=28)
    l.cassettes(160, 89)
    l.land(12, 5).start()
    for room in (h_principio, h_suelo, h_arranque, h_pluma, h_santuario, h_pared, h_camino): room(l)
    h_carrera(l)
    return l


def test_engine():
    """Prueba (26/12/2026): Raymond enciende las trampas. Todo lo de detras de la columna 14 esta quieto o escondido hasta entonces."""
    l = Level('Engine test', 'uprising', 'grey', 'lava', height=16)
    l.land(24, 4).start()
    l.extra['event'] = dict(kind='engine', at=14)
    l.land(12).spikes(-8, 5, 2).spikes(-3, 5, 2)
    l.land(16).skewer(-13, 14, 7, 5, phase=0).skewer(-6, 14, 7, 5, phase=95)
    l.land(12, 6).spikes(-8, 7, 3).check(-3, 6)
    l.gap(5).land(14).press(-11, 12, 3, 3, 3).spikes(-4, 7, 2)
    l.door(12)
    return l


def test_fire():
    """Prueba (26/12/2026): el incendio. Persigue a BF hasta la puerta, con un punto de control en medio."""
    l = Level('Fire test', 'cataclysm', 'wood', 'lava', height=16)
    l.land(26, 4).start()
    l.extra['event'] = dict(kind='fire', at=14, speed=420)
    l.gap(4).land(9, 5).gap(4).isle(6, 6).gap(4).isle(5, 7)
    l.gap(8).crumble(-6, 7).land(12, 5).mound(6, 7).land(6, 5).check(-3, 5)
    l.gap(5).isle(6, 6).spring(-2, 7).gap(4).isle(6, 10).gap(5).isle(5, 9).gap(9).slide(-7, 8, across=3, period=170)
    l.land(14, 5).spikes(-9, 6, 2).gap(4)
    l.door(18, 5)
    return l


def test_bridge():
    """Prueba (26/12/2026): Raymond corta el puente. Debajo sigue el nivel, y se vuelve a subir al otro lado."""
    l = Level('Bridge test', 'chaos', 'grey', 'clouds', height=28)
    l.isle(12, 18, 4).start()
    l.extra['event'] = dict(kind='bridge', at=20)
    l.bridge(0, 18, 16)
    for x in range(10, 66):  # el camino de abajo
        for k in range(1, 6): l.put(x, k, '#')
    l.x += 16
    l.isle(14, 18, 4)
    l.bit(-16, 7, 3, 2).bit(-5, 8, 4, 3)
    l.plank_at(3, 8).cloud(8, 9).plank_at(3, 14).plank_at(9, 16)
    l.gap(14).isle(8, 18, 4)
    l.door(12, 18)
    return l


# los test_* no salen en el juego: son para probar lo de Raymond antes de que el lo ponga en los suyos
def test_boss():
    """Prueba (27/12/2026): la pelea contra MariSAD, a unos pasos de la salida."""
    l = Level('Boss test', 'wl', 'grey', height=16, color='black')
    l.land(12, 4).start()
    l.button(4, boss=True)
    return l


LEVELS = {'test_boss': test_boss, 'test_engine': test_engine, 'test_fire': test_fire, 'test_bridge': test_bridge, 'w1': world1, 'w2': world2, 'w4': world4, 'w5': world5, 'w8': world8, 'w9': world9, 'w10': world10, 'wl': lost,
          'uprising': uprising, 'cataclysm': cataclysm, 'chaos': chaos, 'hakurei': hakurei}


def plan(rows, things, file):
    from PIL import Image, ImageDraw
    ink = {'#': (120, 90, 60), '=': (220, 170, 90), 'y': (250, 220, 40), 'g': (60, 200, 80), 'r': (230, 60, 50), 'b': (70, 120, 250), 'o': (250, 150, 40), 'p': (170, 90, 230),
           'n': (150, 100, 60), 'k': (90, 90, 100), '^': (255, 120, 200), 'S': (255, 255, 255), 'B': (255, 0, 0), 'D': (0, 255, 255), '1': (73, 170, 240),
           '2': (240, 73, 190), 'C': (255, 80, 80), '<': (255, 120, 200), '>': (255, 120, 200), 'A': (255, 40, 40), 'V': (255, 40, 40), 'L': (255, 40, 40), 'R': (255, 40, 40)}
    size = 8
    im = Image.new('RGB', (len(rows[0]) * size, len(rows) * size), (18, 18, 34))
    draw = ImageDraw.Draw(im)
    for y, row in enumerate(rows):
        for x, char in enumerate(row):
            if char in '.$': continue
            box = (x * size, y * size, x * size + size - 1, y * size + (2 if char == '=' else size - 1))
            if char in 'ygrbopnk': draw.rectangle(box, outline=ink[char])
            else: draw.rectangle(box, fill=ink[char])
    tone = {'slide': (120, 220, 255), 'crumble': (255, 140, 90), 'log': (160, 200, 120), 'fall': (200, 160, 130), 'zip': (170, 180, 200),
            'crystal': (110, 255, 150), 'bubble': (80, 240, 210), 'cloud': (220, 240, 255), 'puff': (255, 180, 230), 'creep': (200, 50, 100), 'feather': (255, 220, 60),
            'key': (255, 230, 90), 'lock': (170, 100, 60), 'touch': (90, 255, 170), 'gate': (90, 150, 130), 'mover': (140, 120, 220),
            'bridge': (230, 180, 80), 'skewer': (190, 180, 160), 'press': (200, 60, 70)}
    for thing in things:
        for k in ((0, 1) if thing['kind'] in ('slide', 'zip', 'gate', 'skewer', 'press') else (0,)):
            x, y = (thing['x'] + thing.get('dx', 0) * k) * size, (thing['y'] + thing.get('dy', 0) * k) * size
            tall = size * thing.get('h', 1) - 1 if thing['kind'] in ('gate', 'lock', 'skewer', 'press') else 3
            draw.rectangle((x, y, x + thing['w'] * size - 1, y + tall), fill=tone[thing['kind']] if k == 0 else None, outline=tone[thing['kind']])
    im.save(file)


if __name__ == '__main__':
    asked = [a for a in sys.argv[1:] if not a.startswith('--')]
    for file, make in LEVELS.items():
        if asked and file not in asked: continue
        level = make()
        path = os.path.join(OUT, file + '.json')
        if os.path.isfile(path):
            with open(path, encoding='utf-8') as old:
                if json.load(old).get('edited'):  # lo ha cambiado el autor con niveles.bat: no se pisa nunca
                    print('%-10s cambiado a mano con niveles.bat: no se toca' % file)
                    continue
        rows = level.save(file)
        print('%-10s %3d x %d' % (file, len(rows[0]), len(rows)))
        if '--ver' in sys.argv:
            os.makedirs(os.path.join(ROOT, '.claude', 'plataformas'), exist_ok=True)
            plan(rows, level.things, os.path.join(ROOT, '.claude', 'plataformas', 'plano_%s.png' % file))
