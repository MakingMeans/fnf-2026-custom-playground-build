"""El escenario de cada danmaku, tal cual es en la fase de su jefa en Touhou (29/12/2026; el usuario: «de esa misma stage de Touhou 8, utilizar esos mismos fondos»).

    python tools/danmaku_stages.py [castle12 ...]                  escribe data/danmaku/stages/<nivel>.json e images/danmaku/stages/<nivel>_<n>.png
    python tools/danmaku_stages.py --ver castle12 <carpeta> [s,s]   lo dibuja aqui, sin el juego, a esos segundos del nivel (jefa: `b` y los segundos: b0,b5)

Los juegos guardan cada fase en dos archivos: el `.std` (las piezas, donde va cada una, y el guion de la camara y de la niebla) y el `.anm` (las texturas y lo
que hace cada pieza: correr, encenderse, cambiar de color). Se leen de las copias del usuario (solo lectura) con tools/ports/thdat.py. Aqui se pasa todo a un
formato unico, con el tiempo ya desenrollado (nada de saltos ni bucles: momentos y valores), y lo dibuja source/objects/danmaku/DmStage.hx.

Los formatos: https://github.com/thpatch/thtk y lo que se ve en los propios archivos. Donde los cuatro motores no hacen lo mismo:
  TH06        la `y` va al reves; el ojo sale de la mirada (SetupCamera): (192 + x, -224 - y, -z * 836), mirando a (192, -224, 0), a 30 grados
  TH07, TH08  el ojo es la posicion y mira a posicion + mirada; las piezas con `anchor` van cogidas por su esquina
  TH10, TH11  igual, y todas las piezas por su centro
"""
import json
import math
import os
import struct
import sys

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'ports'))
import thdat  # noqa: E402

GAMES = os.path.join(os.path.expanduser('~'), 'Documents', 'Touhou Lib', 'Touhou Danmakus')
DATA = os.path.join(ROOT, 'assets', 'shared', 'data', 'danmaku', 'stages')
ART = os.path.join(ROOT, 'assets', 'shared', 'images', 'danmaku', 'stages')
W, H = 320, 352      # el campo del juego
TW, TH = 384, 448    # el de Touhou
LENGTH = 40000       # fotogramas que se desenrollan (666 s)

ARCHIVES = {
    6: ('TH06 ~ The Embodiment of Scarlet Devil/th06e_ST.DAT', thdat.th06_entries, thdat.th06_read),
    7: ('TH07 ~ Perfect Cherry Blossom/Th07.dat', thdat.th07_entries, thdat.th07_read),
    8: ('TH08 ~ Imperishable Night/th08.dat', thdat.th08_entries, lambda r, e: thdat.th08_read(r, e, 'th08')),
    10: ('TH10 ~ Mountain of Faith/th10.dat', thdat.th95_entries, thdat.th95_read),
    11: ('TH11 ~ Subterranean Animism/th11.dat', thdat.th95_entries, thdat.th95_read),
}

"""
De que fase es cada castillo. `path`: por que fotograma de la fase se empieza; `boss`: a cual se salta al salir la jefa (sin el, sigue el mismo recorrido, como en
la suya); `acts`: a cual, con cada barra nueva; `labels`: cuando se le da al guion cada etiqueta, que es como su jefa le cambia la fase; `end`: hasta donde da su
recorrido. `enter`: lo que se saltan de su principio la parte de la jefa y cada barra, para entrar ya colocadas en el fundido de DmStage y no por un
fogonazo, un negro o unos arboles que llegan de golpe (30/12/2026). `spell`: la imagen de sus cartas (archivo y guiones, de abajo a arriba). `light` y `top`: la luz media que se le deja y de donde no pasa, para que no
tape las balas.
"""
STAGES = {
    'castle1': dict(game=10, std='stage07.std', anm='stage07.anm', path=420, spell=('stgenm07.anm', 27, 28)),
    'castle2': dict(game=11, std='stage04.std', anm='stage04.anm', path=360, boss=3256, spell=('stgenm04.anm', 12, 13)),
    'castle3': dict(game=6, std='stage2.std', anm='stg2bg.anm', path=0, light=72, spell=('eff02.anm', 0)),
    'castle4': dict(game=11, std='stage05.std', anm='stage05.anm', path=1100, spell=('stgenm05.anm', 16, 17)),
    'castle5': dict(game=6, std='stage5.std', anm='stg5bg.anm', path=1600, gain=.85, boss=8800, end=26000, spell=('eff05.anm', 0)),
    'castle6': dict(game=7, std='stage5.std', anm='stg5bg.anm', path=900, boss=9652, spell=('eff05.anm', 0, 1)),
    'castle7': dict(game=7, std='stage3.std', anm='stg3bg.anm', path=1190, boss=8310, spell=('eff03.anm', 0)),
    'castle8': dict(game=10, std='stage03.std', anm='stage03.anm', path=1100, spell=('stgenm03.anm', 18, 19)),
    'castle9': dict(game=10, std='stage04.std', anm='stage04.anm', path=200, light=66, gain=.35, lift={4: 2.2}, boss=8688, enter=[120], spell=('stgenm04.anm', 19, 20)),
    'castle10': dict(game=10, std='stage05.std', anm='stage05.anm', path=1250, gain=.6, spell=('stgenm05.anm', 12, 13)),
    'castle11': dict(game=7, std='stage6.std', anm='stg6bg.anm', path=390, seam=(0, 0, 0, 512, 256), boss=7000, acts=[14000, 21000, 28000], enter=[0, 330, 90, 90], labels=[(7000, 1), (14000, 2), (21000, 3), (28000, 4)],
                     spell=('eff06.anm', 0, 1)),
    'castle12': dict(game=8, std='stage7.std', anm='stg7bg.anm', path=400, gain=.9, spellGain=1.0, gone=7188, boss=7000, acts=[14000, 21000, 28000], enter=[270, 0, 0, 0], labels=[(7000, 1), (14000, 2), (21000, 3), (28000, 4)],
                     rings=[(2, 7200, 14000, (128, 32, 255)), (2, 14000, 21000, (255, 32, 32)), (3, 21000, 28000, (255, 32, 32)), (3, 28000, LENGTH, (255, 32, 255))],
                     spell=('eff07.anm', -16, -15)),
    'castle13': dict(game=11, std='stage06.std', anm='stage06.anm', path=300, boss=6952, enter=[65], spell=('stgenm06.anm', 18, 17)),
    'castle14': dict(game=6, std='stage6.std', anm='stg6bg.anm', path=0, boss=4400, spell=('eff06.anm', 0)),
}


# ------------------------------------------------------------------------------------------------ leer
_open = {}


def read(game, name):
    if game not in _open:
        file, entries, reader = ARCHIVES[game]
        raw = open(os.path.join(GAMES, file), 'rb').read()
        _open[game] = (raw, {e[0].lower(): e for e in entries(raw)}, reader)
    raw, entries, reader = _open[game]
    return reader(raw, entries[name])


def text(b): return b.split(b'\0')[0].decode('ascii', 'replace')


def read_std(d, game):
    old = game < 10
    objects, _quads, instances, script, _ = struct.unpack_from('<HHIII', d, 0)
    p = 16 + (128 * 9 if old else 128)
    objs = {}
    for o in struct.unpack_from('<%dI' % objects, d, p):
        ident, layer = struct.unpack_from('<HH', d, o)
        q, quads = o + 28, []
        while True:
            kind, size = struct.unpack_from('<hH', d, q)
            if kind == -1: break
            anm = struct.unpack_from('<H', d, q + 4)[0]
            quads.append((anm,) + struct.unpack_from('<5f', d, q + 8))
            q += size
        objs[ident] = (layer, quads)
    places, q = [], instances
    while True:
        ident = struct.unpack_from('<H', d, q)[0]
        if ident == 0xffff: break
        places.append((ident,) + struct.unpack_from('<3f', d, q + 4))
        q += 16
    code, q = [], script
    while q + 8 <= len(d):
        t, op, size = struct.unpack_from('<iHH', d, q)
        if t == -1 and op == 0xffff or t == -1: break
        n = 12 if old else size - 8
        code.append((q - script, t, op, d[q + 8:q + 8 + n]))
        q += 8 + n
    return objs, places, code


def pixels(fmt, w, h, raw):
    if fmt == 1: return np.frombuffer(raw, np.uint8, w * h * 4).reshape(h, w, 4)[..., [2, 1, 0, 3]]
    if fmt == 7:
        v = np.frombuffer(raw, np.uint8, w * h).reshape(h, w)
        return np.stack([np.full(v.shape, 255, np.uint8)] * 3 + [v], -1)
    v = np.frombuffer(raw, '<u2', w * h).reshape(h, w).astype(int)
    if fmt == 3: parts = [(v >> 11) * 255 // 31, ((v >> 5) & 63) * 255 // 63, (v & 31) * 255 // 31, np.full(v.shape, 255)]
    elif fmt == 5: parts = [((v >> 8) & 15) * 17, ((v >> 4) & 15) * 17, (v & 15) * 17, (v >> 12) * 17]
    else: raise ValueError('formato de textura %d' % fmt)
    return np.stack(parts, -1).astype(np.uint8)


def read_anm(d, game):
    """Texturas, recortes (textura, x, y, ancho, alto) y guiones de cada pieza."""
    import io
    base, textures, sprites, scripts, count = 0, [], {}, {}, 0
    while True:
        if game < 11:
            ns, nc, _s, w, h, _f, _k, name, _u, alpha, _v, _m, thtx, has, _p, nxt, _q = struct.unpack_from('<IIIIIIIIIIIIIHHII', d, base)
        else:
            _v, ns, nc, _s, w, h, _f, name, _x, _y, _m, thtx, has, _l, nxt = struct.unpack_from('<IHHHHHHIHHIIHHI', d, base)
            alpha = 0
        if game == 6:
            im = np.asarray(Image.open(io.BytesIO(read(6, os.path.basename(text(d[base + name:base + name + 99]))))).convert('RGBA')).copy()
            if alpha:
                mask = Image.open(io.BytesIO(read(6, os.path.basename(text(d[base + alpha:base + alpha + 99]))))).convert('L')
                im[..., 3] = np.asarray(mask)
        else:
            _, _, fmt, tw, th, size = struct.unpack_from('<4sHHHHI', d, base + thtx)
            im = pixels(fmt, tw, th, d[base + thtx + 16:base + thtx + 16 + size]).copy()
        number = len(textures)
        textures.append((im, w, h))
        p = base + 64
        shift = 0  # TH07: los numeros de la segunda hoja vuelven a empezar (los recortes, en -1)
        if game == 7 and nc and struct.unpack_from('<iI', d, p + 4 * ns)[0] in scripts: shift = len(scripts)
        for o in struct.unpack_from('<%dI' % ns, d, p):
            ident, x, y, sw, sh = struct.unpack_from('<Iffff', d, base + o)
            sprites[count if game >= 10 else (ident + shift) & 0xffffffff] = (number, x, y, sw, sh)
            count += 1
        p += 4 * ns
        for i in range(nc):
            ident, o = struct.unpack_from('<iI', d, p + 8 * i)
            q, code = base + o, []
            while q + 4 <= len(d):
                if game == 6:
                    t, op, size = struct.unpack_from('<hBB', d, q)
                    code.append((q - base - o, t, op, d[q + 4:q + 4 + size]))
                    q += 4 + size
                    if op == 0: break
                else:
                    op, size, t, _mask = struct.unpack_from('<hHhH', d, q)
                    if op == -1: break
                    code.append((q - base - o, t, op, d[q + 8:q + size]))
                    q += size
            scripts[len(scripts) if game >= 10 else ident + shift] = [(o, t, op, struct.pack('<i', struct.unpack('<i', a)[0] + shift)) if shift and op == 3 else (o, t, op, a) for o, t, op, a in code]
        if not nxt: break
        base += nxt
    return textures, sprites, scripts


# ------------------------------------------------------------------------------------------------ los guiones, fotograma a fotograma
def ease(mode, t, game):
    t = max(0.0, min(1.0, t))
    slow_in = {1: 2, 2: 3, 3: 4} if game >= 10 else {4: 2, 5: 3, 6: 4}
    slow_out = {4: 2, 5: 3, 6: 4} if game >= 10 else {1: 2, 2: 3, 3: 4}
    if mode in slow_in: return t ** slow_in[mode]
    if mode in slow_out: return 1 - (1 - t) ** slow_out[mode]
    if mode == 9: return 2 * t * t if t < 0.5 else 1 - 2 * (1 - t) ** 2
    return t


class Move:
    """Un valor que se queda quieto o va a otro en tantos fotogramas."""

    def __init__(self, *value): self.value, self.goal = list(map(float, value)), None

    def set(self, *value): self.value, self.goal = list(map(float, value)), None

    def go(self, at, time, mode, value):
        if time <= 0: self.set(*value)
        else: self.goal = (at, time, mode, self.value[:], list(map(float, value)))

    def now(self, at, game):
        if self.goal is None: return self.value
        start, time, mode, a, b = self.goal
        k = ease(mode, (at - start) / time, game)
        self.value = [x + (y - x) * k for x, y in zip(a, b)]
        if at - start >= time: self.goal = None
        return self.value


def f3(a, at=0): return struct.unpack_from('<3f', a, at)


def i4(a): return struct.unpack('<%di' % (len(a) // 4), a[:len(a) // 4 * 4])


def f4(a): return struct.unpack('<%df' % (len(a) // 4), a[:len(a) // 4 * 4])


def rgb(v): return ((v >> 16) & 255, (v >> 8) & 255, v & 255)


def run_camera(code, game, interrupts):
    """Un estado por fotograma: ojo o posicion (3), mirada (3), arriba (3), angulo, color de la niebla (3), donde empieza y donde acaba. Y las imagenes planas."""
    pos, face, up, fov = Move(0, 0, 0), Move(0, 0, 1), Move(0, 1, 0), Move(math.radians(30))
    fog = Move(0, 0, 0, 200, 900)
    out, cuts, slots = [], [], []
    pc, t = 0, 0
    pending = {}
    waiting = False
    keys = [(c[1], f3(c[3])) for c in code if c[2] == 0] if game == 6 else None
    interrupts = dict(interrupts or [])
    for frame in range(LENGTH):
        jumped = False
        if frame in interrupts:
            for i, (_o, time, op, a) in enumerate(code):
                if op == 31 and i4(a)[0] == interrupts[frame]: pc, t, waiting, jumped = i + 1, time, False, True
        guard = 0
        while not waiting and pc < len(code) and code[pc][1] <= t and guard < 200:
            guard += 1
            _o, time, op, a = code[pc]
            pc += 1
            if game == 6:
                if op == 1:
                    c = i4(a)
                    go = rgb(c[0]) + f4(a)[1:3]
                    fog.go(frame, pending.pop('fog', 0), 0, go)
                elif op == 2: face.go(frame, pending.pop('face', 0), 0, f3(a))
                elif op == 3: pending['face'] = i4(a)[0]
                elif op == 4: pending['fog'] = i4(a)[0]
            elif game < 10:
                if op == 1: fog.go(frame, pending.pop('fog', 0), 0, rgb(i4(a)[0]) + f4(a)[1:3])
                elif op == 2: pending['fog'] = i4(a)[0]
                elif op == 3:
                    waiting = True
                elif op == 4:
                    pc, t, jumped = i4(a)[0], i4(a)[1], True
                elif op == 5:
                    time, mode = pending.pop('pos', (0, 0))
                    pos.go(frame, time, mode, f3(a))
                    if not time: jumped = True
                elif op == 6: pending['pos'] = i4(a)[:2]
                elif op == 7: face.go(frame, *pending.pop('face', (0, 0)), f3(a))
                elif op == 8: pending['face'] = i4(a)[:2]
                elif op == 9: up.go(frame, *pending.pop('up', (0, 0)), f3(a))
                elif op == 10: pending['up'] = i4(a)[:2]
                elif op == 11: fov.set(f4(a)[0])
                elif op in (14, 15, 16, 17): pending[op] = f3(a)
                elif op == 18: pending['curve'] = (frame, i4(a)[0], pending[14], pending[15], pending[16], pending[17])
                elif op in (29, 30): slots.append((op - 29, i4(a)[0], frame))
            else:
                if op == 1:
                    target = i4(a)
                    pc = next(i for i, c in enumerate(code) if c[0] == target[0])
                    t, jumped = target[1], True
                elif op == 2:
                    pos.set(*f3(a))
                    jumped = True
                elif op == 3: pos.go(frame, i4(a)[0], i4(a)[1], f3(a, 8))
                elif op == 4: face.set(*f3(a))
                elif op == 5: face.go(frame, i4(a)[0], i4(a)[1], f3(a, 8))
                elif op == 6: up.set(*f3(a))
                elif op == 7: fov.set(f4(a)[0])
                elif op == 8: fog.set(*(rgb(i4(a)[0]) + f4(a)[1:3]))
                elif op == 9: fog.go(frame, i4(a)[0], i4(a)[1], rgb(i4(a)[2]) + f4(a)[3:5])
                elif op == 14: slots.append((i4(a)[0], i4(a)[1], frame))
        if game == 6:
            i = max([k for k in range(len(keys)) if keys[k][0] <= frame] or [0])
            j = min(i + 1, len(keys) - 1)
            span = keys[j][0] - keys[i][0]
            k = (frame - keys[i][0]) / span if span else 0
            pos.set(*[x + (y - x) * k for x, y in zip(keys[i][1], keys[j][1])])
        if 'curve' in pending:  # TH07: una curva con la velocidad de salida y la de llegada (en unidades por fotograma)
            start, length, a, b, da, db = pending['curve']
            k = min(1.0, (frame - start) / length)
            h = (2 * k**3 - 3 * k**2 + 1, k**3 - 2 * k**2 + k, -2 * k**3 + 3 * k**2, k**3 - k**2)
            pos.set(*[h[0] * a[n] + h[1] * da[n] * length + h[2] * b[n] + h[3] * db[n] * length for n in range(3)])
            if k >= 1: del pending['curve']
        out.append(pos.now(frame, game)[:] + face.now(frame, game)[:] + up.now(frame, game)[:] + fov.now(frame, game)[:] + fog.now(frame, game)[:])
        if jumped: cuts.append(frame)
        if not waiting: t += 1
    return np.array(out), set(cuts), slots


def run_sprite(code, game, length):
    """El guion de una pieza: lo que no cambia (dict) y un estado por fotograma: opacidad, color (3), sitio (3), escala (2), giro (3) y lo corrido (2)."""
    info = dict(sprite=0, add=False, corner=False, face=False, kind=0)
    alpha, tint, pos, scale, rot = Move(255), Move(255, 255, 255), Move(0, 0, 0), Move(1, 1), Move(0, 0, 0)
    spin, scroll, slide = [0, 0, 0], [0.0, 0.0], [0.0, 0.0]
    out = []
    at = {c[0]: i for i, c in enumerate(code)}
    pc, t, alive = 0, 0, True
    counters = {}
    for frame in range(length):
        guard = 0
        while alive and pc < len(code) and code[pc][1] <= t and guard < 100:
            guard += 1
            here, _t, op, a = code[pc]
            pc += 1
            i = i4(a)
            f = f4(a)
            if game == 6:
                if op == 0: alive = len(out) == 0 and False
                elif op == 1: info['sprite'] = i[0]
                elif op == 2: scale.set(*f[:2])
                elif op == 3: alpha.set(i[0] & 255)
                elif op == 4: tint.set(*rgb(i[0]))
                elif op == 5: pc, t = at[i[0]], code[at[i[0]]][1]
                elif op == 9: rot.set(*f[:3])
                elif op == 10: spin = list(f[:3])
                elif op == 12: alpha.go(frame, i[1], 0, [i[0] & 255])
                elif op == 13: info['add'] = True
                elif op == 14: info['add'] = False
                elif op == 15: alive = False
                elif op == 17: pos.set(*f[:3])
                elif op == 23: info['corner'] = True
                elif op == 27: slide[0] += f[0]
                elif op == 28: slide[1] += f[0]
            elif game < 10:
                if op in (1, 2, 20): alive = False
                elif op == 3: info['sprite'] = i[0] & 0xffffffff
                elif op == 4: pc, t = at[i[0]], i[1]
                elif op == 6: pos.set(*f[:3])
                elif op == 7: scale.set(*f[:2])
                elif op == 8: alpha.set(i[0] & 255)
                elif op == 9: tint.set(*(i[:3] if len(i) > 2 else rgb(i[0])))
                elif op == 12: rot.set(*f[:3])
                elif op == 13: spin = list(f[:3])
                elif op == 15: alpha.go(frame, i[1], 0, [i[0] & 255])
                elif op == 16: info['add'] = bool(i[0])
                elif op == 22: info['corner'] = True
                elif op == 25: info['face'] = True
                elif op == 26: slide[0] += f[0]
                elif op == 27: slide[1] += f[0]
                elif op == 32: pos.go(frame, i[0], i[1], f[2:5])
                elif op == 33: tint.go(frame, i[0], i[1], i[2:5] if len(i) > 4 else rgb(i[2]))
                elif op == 34: alpha.go(frame, i[0], i[1], [i[2]])
                elif op == 36: scale.go(frame, i[0], i[1], f[2:4])
            else:
                if op == 1: alpha.set(0); alive = False
                elif op in (2, 63): alive = False
                elif op == 3: info['sprite'] = i[0]
                elif op == 4: pc, t = at[i[0]], i[1]
                elif op == 48: pos.set(*f[:3])
                elif op == 49: rot.set(*f[:3])
                elif op == 50: scale.set(*f[:2])
                elif op == 51: alpha.set(i[0] & 255)
                elif op == 52: tint.set(*i[:3])
                elif op == 53: spin = list(f[:3])
                elif op == 56: pos.go(frame, i[0], i[1], f[2:5])
                elif op == 57: tint.go(frame, i[0], i[1], i[2:5])
                elif op == 58: alpha.go(frame, i[0], i[1], [i[2]])
                elif op == 60: scale.go(frame, i[0], i[1], f[2:4])
                elif op == 66: info['add'] = i[0] == 1
                elif op == 67:
                    info['kind'] = i[0]
                    info['face'] = i[0] == 6
                elif op == 70: scroll[0] = f[0]
                elif op == 71: scroll[1] = f[0]
        out.append(alpha.now(frame, game) + tint.now(frame, game) + pos.now(frame, game) + scale.now(frame, game) + rot.now(frame, game) + slide)
        slide = [slide[0] + scroll[0], slide[1] + scroll[1]]
        rot.value = [x + y for x, y in zip(rot.value, spin)]
        if alive: t += 1
    return info, np.array(out)


def keys(states, tolerance, cuts=()):
    """Los momentos que hacen falta para que ir en linea recta de uno a otro de lo mismo que fotograma a fotograma. En un corte van dos seguidos con el mismo tiempo."""
    states = np.asarray(states, float)
    tolerance = np.asarray(tolerance, float)
    out = []
    edges = [0] + sorted(c for c in cuts if 0 < c < len(states) and np.any(np.abs(states[c] - 2 * states[c - 1] + states[max(0, c - 2)]) > tolerance * 4)) + [len(states)]

    def piece(a, b):
        """Entre a y b, ambos dentro."""
        stack, marks = [(a, b)], {a, b}
        while stack:
            i, j = stack.pop()
            if j - i < 2: continue
            k = (np.arange(i + 1, j) - i)[:, None] / (j - i)
            off = np.abs(states[i] + (states[j] - states[i]) * k - states[i + 1:j]) / tolerance
            worst = off.max(axis=1)
            m = int(worst.argmax())
            if worst[m] > 1:
                marks.add(i + 1 + m)
                stack += [(i, i + 1 + m), (i + 1 + m, j)]
        return sorted(marks)
    for a, b in zip(edges, edges[1:]):
        last = states[b - 1] + (states[b - 1] - states[max(a, b - 2)])  # hasta el corte sigue como iba
        for m in piece(a, b - 1): out.append((m, states[m]))
        if b < len(states): out.append((b, last))
    return [[int(t)] + [round(float(x), 4) + 0.0 for x in v] for t, v in out]


# ------------------------------------------------------------------------------------------------ montar
def turn(points, r):
    """Gira como D3DXMatrixRotationX, Y y Z, por ese orden."""
    p = np.array(points, float)
    for axis, angle in enumerate(r):
        if not angle: continue
        c, s = math.cos(angle), math.sin(angle)
        a, b = [(1, 2), (2, 0), (0, 1)][axis]
        p[:, [a, b]] = np.stack([p[:, a] * c - p[:, b] * s, p[:, a] * s + p[:, b] * c], 1)
    return p


def build(name):
    cfg = STAGES[name]
    game = cfg['game']
    objs, places, code = read_std(read(game, cfg['std']), game)
    textures, sprites, scripts = read_anm(read(game, cfg['anm']), game)
    camera, cuts, slots = run_camera(code, game, cfg.get('labels'))
    flip = -1 if game == 6 else 1
    used = sorted({q[0] for _l, quads in objs.values() for q in quads})
    flat = [(slot, script, start) for slot, script, start in slots]
    parts, looks = {}, []
    pages, images = [], []

    def look(script, start, flat_image, sheet=None):
        art, cuts_, codes, tag = sheet or (textures, sprites, scripts, 'fase')
        info, states = run_sprite(codes[script], game, LENGTH - start)
        number, x, y, w, h = cuts_[info['sprite']]
        im, tw, th = art[number]
        if (tag, number) not in pages:
            pages.append((tag, number))
            images.append(im)
        looks.append(dict(tex=pages.index((tag, number)), uv=[round(v, 5) for v in (x / tw, y / th, w / tw, h / th)], size=[w, h], add=info['add'], face=info['face'],
                          corner=info['corner'], states=states, start=start, spin=bool(flat_image)))
        return len(looks) - 1

    for script in used: parts[script] = look(script, 0, False)
    shapes = {}
    for ident, (layer, quads) in objs.items():
        shape = []
        for script, x, y, z, w, h in quads:
            o = looks[parts[script]]
            w, h = w or o['size'][0], h or o['size'][1]
            s = o['states'][0]
            sx, sy, r = s[7], s[8], s[9:12]
            hw, hh = w * sx / 2, h * sy / 2
            corners = np.array([(-hw, -hh * flip, 0), (hw, -hh * flip, 0), (hw, hh * flip, 0), (-hw, hh * flip, 0)])  # TH06 le da la vuelta a la `y`; los demas no
            if not o['face']: corners = turn(corners, r)
            centre = np.array([x, y * flip, z], float)
            if o['corner']: centre += (abs(hw), abs(hh) * flip, 0)
            shape.append((parts[script], centre, corners))
        shapes[ident] = (layer, shape)
    if cfg.get('gone'):  # desde ese momento sus piezas no se ven: en el juego original quedaba una asomando, tapada por el marco
        for script in used:
            o = looks[parts[script]]
            o['states'] = np.array(o['states'], float)
            o['states'][cfg['gone']:, 0] = 0
    pictures = []
    for i, (slot, script, start) in enumerate(flat):
        if script not in scripts: continue
        end = min([s for sl, _c, s in flat[i + 1:] if sl == slot] or [LENGTH])
        if end > start: pictures.append(dict(look=look(script, start, True), start=start, end=end))
    # Kaguya: las nubes que salen de la luna en circulo (guiones 11 y 12 de su hoja), de otro color con cada barra
    for number, start, end, colour in cfg.get('rings', []):
        t = np.arange(LENGTH - start, dtype=float)
        states = np.zeros((len(t), 14))
        states[:, 0] = np.minimum(1, t / 120) * 170
        states[:, 1:4] = colour
        states[:, 4], states[:, 5] = 160 + np.minimum(1, t / 4000) * 64, 196  # con los 32 y 16 que se le quitan a todas
        states[:, 7:9] = 1
        states[:, 11], states[:, 12] = t * -.001, t * -.002
        images.append(textures[number][0])
        pages.append(('anillo', number, start))
        looks.append(dict(tex=len(pages) - 1, uv=[0, 0, 1, 1], size=[RING, RING], add=True, face=False, corner=False, states=states, start=start, spin=True, ring=True))
        pictures.append(dict(look=len(looks) - 1, start=start, end=end))
    for i, light in cfg.get('lift', {}).items():  # Aya: el camino es muy claro y su atardecer no; con la misma luz, el sol se quedaba gris
        looks[i]['states'] = np.array(looks[i]['states'], float)
        looks[i]['states'][:, 1:4] *= light
    file, *order = cfg['spell']
    sheet = read_anm(read(game, file), game) + ('carta',)
    spells = [look(n, 0, True, sheet) for n in order]
    if cfg.get('seam'): images[cfg['seam'][0]] = seamless(images[cfg['seam'][0]], cfg['seam'][1:])
    if cfg.get('seam'): places = forest_ends(cfg, images, looks, shapes, places)
    return dict(name=name, cfg=cfg, spells=spells, camera=camera, cuts=cuts, looks=looks, shapes=shapes, places=[(i, x, y * flip, z) for i, x, y, z in places if i in shapes],
                pictures=pictures, textures=images, game=game)


def eye_of(stage, state):
    """Ojo, a donde mira y arriba."""
    pos, face, up = state[0:3], state[3:6], state[6:9]
    if stage['game'] == 6:
        origin = np.array([pos[0], -pos[1], pos[2]])
        eye = origin + (192 + face[0], -224 - face[1], -face[2] * 224 / math.tan(math.radians(15)))
        return eye, origin + (192, -224, 0), np.array([0, 1, 0.])
    return np.array(pos), np.array(pos) + face, np.array(up)


def world_camera(stage):
    """La camara ya resuelta por fotograma: ojo, hacia donde mira (unitario), arriba, distancia focal y niebla."""
    out = []
    for s in stage['camera']:
        eye, at, up = eye_of(stage, s)
        d = at - eye
        out.append(list(eye) + list(d / np.linalg.norm(d)) + list(up / max(1e-6, np.linalg.norm(up))) + [1 / math.tan(s[9] / 2)] + list(s[10:15]))
    return np.array(out)


TOP = .5             # ningun color del fondo pasa de aqui (de 0 a 1): las balas y la jugable, siempre por encima
LIGHT = 58           # y su luz media, de 0 a 255
RING = 420           # el radio de las nubes de Kaguya


def seamless(im, box):
    """Los arboles de Yuyuko se repiten hacia abajo y no casan: el corte recto se deshace poco a poco hacia lo que hay en los dos trozos."""
    x, y, w, h = box
    a = np.array(im)
    al = a[y:y + h, x:x + w, 3].astype(float)
    al[al < 8] = 0
    soft = lambda row: np.convolve(np.pad(row, 24, 'edge'), np.hanning(51)[1:-1] / np.hanning(51).sum(), 'valid')
    both = np.minimum(soft(al[:6].mean(0)), soft(al[-6:].mean(0))) * .8
    reach = 56
    for i in range(reach):
        k = 1 - i / reach
        k = k * k * (3 - 2 * k)
        al[i] = al[i] * (1 - k) + np.minimum(al[i], both) * k
        al[-1 - i] = al[-1 - i] * (1 - k) + np.minimum(al[-1 - i], both) * k
    a[y:y + h, x:x + w, 3] = al.astype(np.uint8)
    return a


def forest_ends(cfg, images, looks, shapes, places):
    """Yuyuko: donde empieza y donde acaba el bosque, la ultima fila de arboles se deshace del todo, para que no se vea un borde recto."""
    page, x, y, w, h = cfg['seam']
    faded = {}
    for top in (True, False):
        a = np.array(images[page])
        k = np.clip(np.arange(h) / (h * .7), 0, 1)
        k = k * k * (3 - 2 * k)
        a[y:y + h, x:x + w, 3] = (a[y:y + h, x:x + w, 3] * (k if top else k[::-1])[:, None]).astype(np.uint8)
        faded[top] = len(images)
        images.append(a)
    rows = [p[2] for p in places]
    out = []
    for i, px, py, pz in places:
        if py in (min(rows), max(rows)):
            far = py == max(rows)
            name = (200 if far else 100) + i
            if name not in shapes:
                layer, quads = shapes[i]
                new = []
                for l, centre, corners in quads:
                    first_is_far = corners[0][1] > corners[2][1]  # la fila de arriba del dibujo cae del lado de lejos
                    looks.append(dict(looks[l], tex=faded[first_is_far == far]))
                    new.append((len(looks) - 1, centre, corners))
                shapes[name] = (layer, new)
            i = name
        out.append((i, px, py, pz))
    return out


def soften(a, gain, top):
    """Lo mismo que hace el sombreado del juego (DmStageShader), con cada capa por su lado."""
    a = np.asarray(a, float) / 255 * gain
    m, knee = a.max(-1, keepdims=True), top * .5
    return a * np.where(m > knee, (knee + (top - knee) * (1 - np.exp(-(m - knee) / (top - knee)))) / np.maximum(m, 1e-6), 1) * 255


def glare(im):
    """Lo claro que es un fondo: su media, o lo que le sobra a lo mas claro (lo que suma luz puede pasarse de `TOP`)."""
    a = np.asarray(im).astype(float)
    return max(a.mean(), LIGHT + np.percentile(a.max(-1), 98) - 160)


def moments(cfg):
    boss = cfg.get('boss', cfg['path'] + 3600)
    return [cfg['path'] + 300, cfg['path'] + 1500, cfg['path'] + 2600, boss + 120, boss + 1500] + [a + 400 for a in cfg.get('acts') or []]


def choose_spell(stage):
    if stage['cfg'].get('spellGain'): return stage['cfg']['spellGain']
    gain = 1.6  # las hay muy oscuras (Cirno, Aya): se les da algo mas de luz
    top = stage['cfg'].get('top', TOP)
    while gain > .2 and glare(draw_spell(stage, 300, (gain, top), 80, 88)) > stage['cfg'].get('light', LIGHT) - 14: gain -= .05
    return round(gain, 2)


def choose_gain(stage):
    """La luz que hay que quitarle: la justa para que de media no pase de `LIGHT`."""
    cfg = stage['cfg']
    top = cfg.get('top', TOP)
    gain = 1.0
    while gain > .2 and max(glare(draw(stage, f, 80, 88, (gain, top))) for f in moments(cfg)) > cfg.get('light', LIGHT): gain -= .05
    return round(gain, 2)


def period(states):
    """Desde donde y cada cuanto se repite, o None si no lo hace."""
    a = states[-9000:]
    if np.ptp(a, axis=0).max() < 1e-6: return None
    same = np.abs(a - a[-1]).max(1) < 1e-3
    for back in np.where(same[:-1])[0][::-1]:
        length = len(a) - 1 - back
        if length * 2 >= len(a): break
        if np.abs(a[length:] - a[:-length]).max() < 1e-3:
            off = np.where(np.abs(states[length:] - states[:-length]).max(1) > 1e-3)[0]
            return (int(off[-1]) + 1 if len(off) else 0), int(length)
    return None


def bake(stage):
    cam = world_camera(stage)
    cfg = stage['cfg']
    gain = cfg.get('gain') or choose_gain(stage)
    looks = []
    for o in stage['looks']:
        s = o['states']
        entry = dict(tex=o['tex'], uv=o['uv'])
        if o['add']: entry['add'] = True
        if o['face']: entry['face'] = True
        if o['start']: entry['start'] = o['start']
        channels = dict(ink=(s[:, [1, 2, 3, 0]] / 255, [.004] * 4), slide=(s[:, 12:14], [.0006] * 2))
        if not o['spin'] and np.ptp(s[:, 4:7], axis=0).max() + np.abs(s[0, 4:7]).max() > 0: channels['move'] = (s[:, 4:7], [.05] * 3)
        if o['spin']:
            entry['size'] = o['size']
            if o['corner']: entry['corner'] = True
            if o.get('ring'): entry['ring'] = True
            channels['place'] = (np.concatenate([s[:, 4:6] - (32, 16), s[:, 7:9], s[:, 11:12]], 1), [.05, .05, .001, .001, .001])
        for key, (states, tolerance) in channels.items():
            loop = None if key == 'slide' else period(states)
            if loop:  # lo que se repite, una sola vez
                start, length = loop
                if length <= 4: states = np.concatenate([states[:start], [states[start:start + length].mean(0)] * 2])  # el parpadeo de fotograma en fotograma, a su media
                else:
                    states = states[:start + length + 1]
                    entry[key + 'Loop'] = [start, length]
            k = keys(states, tolerance)
            if key == 'slide' and np.abs(states).max() == 0: continue
            entry[key] = k[:1] if len(k) == 2 and k[0][1:] == k[1][1:] else k
        looks.append(entry)
    n = lambda v: round(float(v), 2) + 0.0
    enter = cfg.get('enter') or [0] * 4
    into = [cfg['boss'] + enter[0]] if cfg.get('boss') else [None]
    into += [a + e for a, e in zip(cfg.get('acts') or [], enter[1:])]
    data = dict(
        de='tools/danmaku_stages.py, de TH%02d %s' % (stage['game'], cfg['std']), path=cfg['path'], boss=into[0], acts=into[1:] or None, end=cfg.get('end', LENGTH), rate=cfg.get('rate', 1),
        gain=gain, spellGain=choose_spell(stage), top=cfg.get('top', TOP), pages=len(stage['textures']), spells=stage['spells'], looks=looks,
        shapes={str(k): dict(layer=layer, quads=[dict(look=l, at=[n(v) for v in c], corners=[n(v) for p in q for v in p]) for l, c, q in shape]) for k, (layer, shape) in stage['shapes'].items()},
        places=[[i, n(x), n(y), n(z)] for i, x, y, z in stage['places']], pictures=stage['pictures'],
        camera=keys(cam, [.4] * 3 + [.0008] * 3 + [.002] * 3 + [.002] + [1.0] * 3 + [2.0] * 2, stage['cuts']))
    os.makedirs(DATA, exist_ok=True)
    os.makedirs(ART, exist_ok=True)
    for i, im in enumerate(stage['textures']): Image.fromarray(im).save(os.path.join(ART, '%s_%d.png' % (stage['name'], i)), optimize=True)
    path = os.path.join(DATA, stage['name'] + '.json')
    with open(path, 'w', encoding='utf-8', newline='\n') as f: json.dump(data, f, separators=(',', ':'))
    print('%-9s %d texturas, %d piezas, %d sitios, %d momentos de camara, %d KB' % (stage['name'], len(stage['textures']), sum(len(s[1]) for s in stage['shapes'].values()),
                                                                               len(stage['places']), len(data['camera']), os.path.getsize(path) // 1024))


# ------------------------------------------------------------------------------------------------ verlo sin el juego
def sample(im, u, v):
    h, w = im.shape[:2]
    x, y = u * w - .5, v * h - .5
    x0, y0 = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = (x - x0)[:, None], (y - y0)[:, None]
    a, b = im[y0 % h, x0 % w], im[y0 % h, (x0 + 1) % w]
    c, d = im[(y0 + 1) % h, x0 % w], im[(y0 + 1) % h, (x0 + 1) % w]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def draw_spell(stage, frame, light=None, w=W, h=H):
    return draw(dict(stage, places=[], camera=np.zeros((LENGTH, 15)) + [0, 0, 0, 0, 0, 1, 0, 1, 0, 1, 0, 0, 0, 200, 900], pictures=[dict(look=n, start=0, end=LENGTH) for n in stage['spells']],
                     game=8), frame, w, h, light)


def draw(stage, frame, w=W, h=H, light=None):
    lit = lambda c: c if light is None else soften(c, *light)
    cam = world_camera(dict(stage, camera=stage['camera'][frame:frame + 1]))[0]
    eye, z, up, focal, fog, near, far = cam[:3], cam[3:6], cam[6:9], cam[9], cam[10:13], cam[13], cam[14]
    x = np.cross(up, z)
    x /= np.linalg.norm(x)
    y = np.cross(z, x)
    view = np.stack([x, y, z])
    out = np.tile(lit(np.array(fog, float)[None])[0], (h, w, 1)).astype(float)
    gx, gy = np.meshgrid((np.arange(w) + .5 - w / 2) / (h / 2) / focal, -(np.arange(h) + .5 - h / 2) / (h / 2) / focal)
    rays = np.stack([gx.ravel(), gy.ravel(), np.ones(w * h)])
    art = [np.asarray(t, float) for t in stage['textures']]

    def blend(mask, colour, alpha, add):
        flat = out.reshape(-1, 3)
        colour = lit(colour)
        if add: flat[mask] = np.minimum(255, flat[mask] + colour * alpha)
        else: flat[mask] = flat[mask] * (1 - alpha) + colour * alpha

    for p in stage['pictures']:
        if not p['start'] <= frame < p['end']: continue
        o = stage['looks'][p['look']]
        s = o['states'][frame - p['start']]
        k = max(w / TW, h / TH)
        size = np.array(o['size']) * s[7:9] * k
        centre = (s[4:6] - (32, 16)) * k + (np.array(o['size']) * s[7:9] * k / 2 if o['corner'] else 0) + np.array([w - TW * k, h - TH * k]) / 2
        px, py = np.meshgrid(np.arange(w) + .5 - centre[0], np.arange(h) + .5 - centre[1])
        if o.get('ring'):
            away = np.hypot(px, py).ravel() / (RING * k)
            t = sample(art[o['tex']], away + s[12], (np.arctan2(py, px).ravel() - s[11]) / math.pi)
            blend(np.arange(w * h), t[:, :3] * s[1:4] / 255, t[:, 3:] / 255 * s[0] / 255 * np.clip(away / .15, 0, 1)[:, None], True)
            continue
        c, q = math.cos(-s[11]), math.sin(-s[11])
        u, v = ((px * c - py * q) / size[0] + .5).ravel(), ((px * q + py * c) / size[1] + .5).ravel()
        mask = np.where((u >= 0) & (u < 1) & (v >= 0) & (v < 1))[0]
        t = sample(art[o['tex']], o['uv'][0] + u[mask] * o['uv'][2] + s[12], o['uv'][1] + v[mask] * o['uv'][3] + s[13])
        blend(mask, t[:, :3] * s[1:4] / 255, t[:, 3:] / 255 * s[0] / 255, o['add'])
    todo = []
    for n, (ident, *place) in enumerate(stage['places']):
        layer, shape = stage['shapes'][ident]
        d = view[2] @ (np.array(place) + shape[0][1] - eye)
        todo.append((layer, -d, n, np.array(place), shape))
    for layer, _d, _n, place, shape in sorted(todo, key=lambda e: e[:3]):
        for number, centre, corners in shape:
            o = stage['looks'][number]
            s = o['states'][min(frame, len(o['states']) - 1)]
            if s[0] < 1: continue
            c = view @ (place + centre + s[4:7] - eye)
            pts = (corners if o['face'] else corners @ view.T) + c
            if pts[:, 2].max() < 5 or pts[:, 2].min() > far + 50 and far > near: continue
            m = np.stack([pts[1] - pts[0], pts[3] - pts[0], pts[0]], 1)
            if abs(np.linalg.det(m)) < 1e-6: continue
            r = np.linalg.inv(m) @ rays
            with np.errstate(divide='ignore', invalid='ignore'): a, b, depth = r[0] / r[2], r[1] / r[2], 1 / r[2]
            mask = np.where((depth > 5) & (a >= 0) & (a < 1) & (b >= 0) & (b < 1))[0]
            if not len(mask): continue
            t = sample(art[o['tex']], o['uv'][0] + a[mask] * o['uv'][2] + s[12], o['uv'][1] + b[mask] * o['uv'][3] + s[13])
            f = np.clip((depth[mask] - near) / max(1, far - near), 0, 1)[:, None]
            colour = t[:, :3] * s[1:4] / 255 * (1 - f) + (0 if o['add'] else fog) * f
            blend(mask, colour, t[:, 3:] / 255 * s[0] / 255, o['add'])
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))


if __name__ == '__main__':
    args = sys.argv[1:]
    if args and args[0] == '--ver':
        name, folder = args[1], args[2]
        stage = build(name)
        cfg = stage['cfg']
        gain = cfg.get('gain') or choose_gain(stage)
        os.makedirs(folder, exist_ok=True)
        starts = [cfg['path'], cfg.get('boss', cfg['path'] + 3600)] + list(cfg.get('acts') or [])
        for when in (args[3] if len(args) > 3 else '1,10,25,40,b1,b20,s3').split(','):
            kind, second = (when[0], when[1:]) if when[0] in 'bsa' else ('', when)
            frame = int(float(second.split('.')[-1]) * 60)
            top = cfg.get('top', TOP)
            light = (choose_spell(stage), top) if kind == 's' else (gain, top)
            if kind == 's': im = draw_spell(stage, frame, light)
            elif kind == 'a':  # a2.5: a los 5 segundos de la barra 2
                if int(second.split('.')[0]) + 1 >= len(starts): continue
                im = draw(stage, starts[int(second.split('.')[0]) + 1] + frame, light=light)
            else: im = draw(stage, starts[kind == 'b'] + frame, light=light)
            im.save(os.path.join(folder, '%s_%s.png' % (name, when)))
        print(name, 'luz', gain)
    else:
        for name in args or STAGES: bake(build(name))
