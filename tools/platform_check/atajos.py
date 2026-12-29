"""Las salas de los niveles de plataformas, una a una (el, 28/12/2026: «que no se pueda saltar una cosa porque si, que todo tenga una razon de ser»).

    python tools/platform_check/atajos.py <nivel> [sala ...]            todo: se pasa, no hay atajos, cada pieza hace falta y va fluida
    python tools/platform_check/atajos.py <nivel> [sala ...] --pasar    solo si se pasa y cuanto se tarda (segundos)
    python tools/platform_check/atajos.py <nivel> --cadena              el nivel entero, sala tras sala, con y sin interruptores, y desde cada punto de control
    ... --fondo                                                         los atajos, hasta mirarlo todo (minutos por sala: para el final); sin esto, millon y medio de intentos cada uno
    python tools/platform_check/atajos.py <nivel> [sala ...] --gente    tres jugadores de mentira (experto, normal y torpe): cuantas veces muere cada uno y si acaba. Con
                                                                        FNF_GENTE_MINUTOS (7), lo que se les deja pensar: «SIN TIEMPO DE CALCULO» no es que no pueda
    ... --ver                                                           ademas, el plano de cada sala con el recorrido (.claude/plataformas/salas/<nivel>_<sala>.png)

Las salas las apunta el constructor (`sala`, en tools/build_platform_levels.py) en tools/platform_check/salas/<nivel>.json. La busqueda, Rooms.hx: la fisica del juego.

- **Se pasa**: con BF como es y con uno un 6 % peor, parado en la entrada; con casetes, entrando en cuatro momentos del turno.
- **Cerrada**: rellenando los huecos desde dentro no se sale mas que por su entrada y su salida.
- **Sin atajos**: por cada pieza, un BF un 6 % MEJOR que el de verdad intenta llegar a la salida sin usarla, entrando parado, a toda carrera, saltando y con un salto guardado; puede ir hacia
  atras, patear paredes y salir por arriba. Se prueban TODOS los estados que alcanza. Si llega, esa pieza sobra o la sala se salta, salvo que `why` diga que es a proposito (`libre`).
- **Suelos y pinchos**: los trozos de suelo sueltos, quitandolos; los pinchos, viendo que sin ellos se pasaria sin alguna pieza.
"""
import contextlib
import json
import os
import shutil
import subprocess
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor, as_completed

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LEVELS = os.path.join(ROOT, 'assets', 'shared', 'data', 'platform')
ROOMS = os.path.join(ROOT, 'tools', 'platform_check', 'salas')
DEMOS = os.path.join(ROOT, '.claude', 'plataformas')
LOW = getattr(subprocess, 'BELOW_NORMAL_PRIORITY_CLASS', 0)


def free():
    """Memoria libre, en GB."""
    try:
        import ctypes
        class Status(ctypes.Structure):
            _fields_ = [('size', ctypes.c_ulong), ('load', ctypes.c_ulong)] + [(n, ctypes.c_ulonglong) for n in ('total', 'free', 'a', 'b', 'c', 'd', 'e')]
        status = Status()
        status.size = ctypes.sizeof(status)
        ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(status))
        return status.free / 2 ** 30
    except Exception: return 4


@contextlib.contextmanager
def slot():
    """Un sitio para una busqueda, contando TODO el equipo: cinco como mucho (siete con mas de 3 GB libres) entre todas las que haya abiertas, y con menos de 1,5 GB, de una en una (hay mas sesiones
    compilando y el puede estar jugando). Son archivos bloqueados: si algo se cierra a medias, el sitio se libera solo."""
    import msvcrt
    while True:
        for k in range(7 if free() > 3 else 5 if free() > 1.5 else 1):
            file = open(os.path.join(tempfile.gettempdir(), 'fnf_salas_%d.lock' % k), 'a+b')
            try:
                file.seek(0)
                msvcrt.locking(file.fileno(), msvcrt.LK_NBLCK, 1)
            except OSError:
                file.close()
                continue
            try: yield
            finally:
                file.seek(0)
                msvcrt.locking(file.fileno(), msvcrt.LK_UNLCK, 1)
                file.close()
            return
        time.sleep(.25)


JOBS = int(os.environ.get('FNF_CHECK_JOBS', 5))
WORSE, BETTER = 940, 1060
TAKES = ('key', 'touch', 'crystal', 'bubble', 'feather')
RIDES = ('slide', 'crumble', 'log', 'fall', 'zip', 'cloud', 'puff', 'mover', 'bridge')
COLORS = ['yellow', 'green', 'red', 'blue', 'orange', 'purple', 'brown', 'black']


def build(folder):
    source = os.path.join(folder, 'src', 'backend', 'platform')
    os.makedirs(source, exist_ok=True)
    for name in ('PlatformWorld.hx', 'PlatformBoss.hx'): shutil.copy(os.path.join(ROOT, 'source', 'backend', 'platform', name), source)
    for name in ('Rooms.hx', 'Duel.hx'): shutil.copy(os.path.join(ROOT, 'tools', 'platform_check', name), os.path.join(folder, 'src'))
    out = os.path.join(folder, 'rooms.js')
    subprocess.run(['haxe', '-cp', os.path.join(folder, 'src'), '-main', 'Rooms', '-js', out, '-D', 'js-es=6', '-D', 'analyzer-optimize'], check=True, cwd=folder)
    return out


class Lab:
    """Compila una vez y reparte encargos entre unos pocos procesos, con prioridad baja."""
    def __enter__(self):
        self.folder = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
        self.script, self.count = build(self.folder.name), 0
        self.pool = ThreadPoolExecutor(JOBS)
        return self

    def __exit__(self, *_):
        self.pool.shutdown()
        self.folder.cleanup()

    def one(self, job):
        self.count += 1
        path = os.path.join(self.folder.name, 'j%d.json' % self.count)
        with slot(): return self.ask(job, path)

    def ask(self, job, path):
        with open(path, 'w', encoding='utf-8') as file: json.dump([job], file)
        done = subprocess.run(['node', '--max-old-space-size=2200', self.script, path], capture_output=True, text=True, creationflags=LOW)
        os.remove(path)
        if done.returncode: return dict(name=job.get('name'), ok=None, all=False, error=(done.stderr.partition('Error:')[1] + done.stderr.partition('Error:')[2])[:500] or done.stderr[-400:], seconds=0, tries=0, acts=[])
        return json.loads(done.stdout.strip().splitlines()[-1])

    def run(self, jobs):
        return list(self.pool.map(self.one, jobs))


def read(path):
    with open(path, encoding='utf-8') as file: return json.load(file)


def load(name):
    return read(os.path.join(LEVELS, name + '.json')), read(os.path.join(ROOMS, name + '.json'))


def crop(level, box, high):
    """Un trozo del nivel: fuera, a los lados y por arriba, es tierra; por debajo, el vacio. Devuelve tambien que pieza es cada una."""
    x0, x1, lo, hi = box
    y0, y1 = max(0, high - hi), min(high, high - lo + 1)
    out = {k: v for k, v in level.items() if k not in ('event', 'race', 'boss', 'scene', 'limit', 'tip', 'route', 'slips', 'rows', 'things', 'winds', 'hills')}
    out['rows'] = [row[x0:x1].replace('$', '.').replace('S', '.').replace('C', '.') for row in level['rows'][y0:y1]]
    out['things'], index = [], []
    for i, t in enumerate(level['things']):
        if t['kind'] != 'board' and x0 - 4 <= t['x'] < x1 and y0 - 12 <= t['y'] < y1 + 2:
            out['things'].append(dict(t, x=t['x'] - x0, y=t['y'] - y0))
            index.append(i)
    out['winds'] = [dict(w, x=w['x'] - x0, y=w['y'] - y0) for w in level.get('winds', []) if x0 - w['w'] < w['x'] < x1 and y0 - w['h'] < w['y'] < y1]
    out['hills'] = [dict(h, x=h['x'] - x0, y=h['y'] - y0) for h in level.get('hills', []) if x0 - h['w'] < h['x'] < x1 and y0 <= h['y'] < y1]
    return out, index, x0, y0


class Room:
    def __init__(self, level, data, room):
        self.data, self.high = room, data['height']
        self.name = room['name']
        self.level, self.index, self.x0, self.y0 = crop(level, room['box'], self.high)
        rows = self.level['rows']
        if not any('1' in r or '2' in r for r in rows): self.level.pop('tempo', None)  # sin casetes, el reloj da igual
        self.tempo = self.level.get('tempo')
        x, h = room['entry']
        self.entry = (x - self.x0, self.high - h - self.y0)
        x, h, tall = room['out']
        self.out = [x - self.x0, self.high - h - tall - self.y0, x - self.x0 + room.get('wide', 2), self.high - h - self.y0]
        # un salto guardado solo se trae si en esta sala o pegado a su entrada hay un cristal
        self.gems = any(t['kind'] == 'crystal' and abs(t['x'] - room['entry'][0]) < 26 and abs(self.high - t['y'] - room['entry'][1]) < 20 for t in level['things'])
        self.way = room.get('dir') or (1 if room['out'][0] >= room['entry'][0] else -1)
        self.via = []
        for v in room['via']:
            if isinstance(v, list): self.via.append([v[0] - self.x0, self.high - v[1] - 1 - self.y0, v[2] if len(v) > 2 else 2, v[3] if len(v) > 3 else 0])
            else: self.via.append([self.index.index(v)])
        self.region = self.flood()[0]
        for i, k in enumerate(self.index):  # las llaves y los interruptores de la sala, siempre: los que `via` no nombra, despues de lo que dice
            t = level['things'][k]
            if t['kind'] in ('key', 'touch') and k not in room['via'] and self.inside(t['x'] - self.x0, 0) and self.owns([(t['x'] - self.x0, t['y'] - self.y0)]): self.via.append([i])
        self.why = {}
        for w in data['why']:
            if 'thing' in w and w['thing'] in self.index: self.why[('thing', self.index.index(w['thing']))] = w['why']
            elif 'cell' in w and 0 <= w['cell'][0] - self.x0 < len(rows[0]) and 0 <= w['cell'][1] - self.y0 < len(rows):
                self.why[('cell', w['cell'][0] - self.x0, w['cell'][1] - self.y0)] = w['why']
        self.solid = room.get('solid', [])  # Cataclysm: donde hace falta el negro
        event = level.get('event') or {}
        self.fire = dict(event, at=-99) if event.get('kind') == 'fire' and room['entry'][0] >= event['at'] - 8 and h < 30 else None  # en estas salas, con el fuego detras

    # ------------------------------------------------------------ encargos
    def job(self, **more):
        return dict(dict(level=self.level, solid=self.solid, mode='pasar', starts=[[self.entry[0], self.entry[1]]], exit=self.out, via=self.via, name=self.name, ground=not self.data.get('fall')), **more)

    def fast(self):
        """Todas las formas de entrar: parado, andando, a toda carrera, saltando a distintas alturas, y lo mismo con un salto guardado."""
        x, y = self.entry
        w = self.way
        out = [[x, y], [x, y, 576 * w, 0, 60], [x, y, 768 * w, 0, 112], [x, y, 768 * w, -1482, 112, 0, 7], [x, y - 1, 768 * w, -900, 112, 0, 7], [x, y - 1, 768 * w, 0, 112, 0, 7]]
        if self.data.get('carries', self.gems): out += [[x, y - 1, 768 * w, -900, 112, 1, 7], [x, y, 768 * w, -1482, 112, 1, 7]]
        return out

    def reach(self, name, ban=None, level=None, **more):
        clocks = [0] if not self.tempo else [round(k * 28800 / self.tempo / 4) for k in range(4)]
        starts = [s + [None] * (7 - len(s)) + [c] if c else s for s in self.fast() for c in clocks]
        starts = [[0 if v is None else v for v in s] for s in starts]
        # los pilares y las prensas solo estorban: sin ellos se llega a mas sitios (menos la prensa que se monta: `monta`)
        level = level or self.level
        level = dict(level, things=[dict(t, kind='board') if t['kind'] in ('skewer', 'press') and not self.data.get('monta') else t for t in level['things']])
        # lo que cede, aqui aguanta siempre: tambien se llega a mas sitios, y no hay que recordar cuando se piso (y si es lo que se quita, se quita)
        gone, rows = set((ban or {}).get('rides', [])), [list(r) for r in level['rows']]
        for i, t in enumerate(level['things']):
            if t['kind'] != 'crumble': continue
            for x in range(int(t['x']), int(t['x']) + t['w']):
                if i not in gone and 0 <= x < len(rows[0]) and 0 <= int(t['y']) < len(rows) and rows[int(t['y'])][x] == '.': rows[int(t['y'])][x] = '='
        level = dict(level, rows=[''.join(r) for r in rows], things=[dict(t, kind='board') if t['kind'] == 'crumble' or i in gone else t for i, t in enumerate(level['things'])])
        return self.job(mode='llegar', skill=BETTER, starts=starts, via=[], ground=False, ban=ban or {}, level=level, name=name, runway=bool(self.data.get('runway')), limit=30000000 if '--fondo' in sys.argv else self.data.get('limit', 1500000), **more)

    # ------------------------------------------------------------ lo que hay en la sala
    def inside(self, x, y):
        """Dentro de lo que es la sala, no del trozo de las de al lado que entra en el recorte."""
        x0, x1 = sorted((self.entry[0], self.out[0]))
        own = self.data.get('own')
        if own: x0, x1 = own[0] - self.x0, own[1] - self.x0
        if own and len(own) > 2 and not own[2] <= self.high - y - self.y0 <= own[3]: return False  # en una torre, los pisos van uno encima de otro
        return x0 - 3 <= x <= x1 + 3

    def pieces(self):
        """(nombre, clave, prohibicion) de cada cosa que se usa. `ajeno`: lo que asoma del piso de al lado."""
        return [p for p in self.every() if not any(word in p[0] for word in self.data.get('ajeno', ()))]

    def every(self):
        out = []
        for i, t in enumerate(self.level['things']):
            if not self.inside(t['x'] + t.get('w', 1) / 2, t['y']) or not self.owns(self.spans(t)): continue
            kind = t['kind']
            where = '%s (%d, %d)' % (kind, t['x'] + self.x0, self.high - t['y'] - self.y0)
            if kind in TAKES: out.append((where, ('thing', i), dict(takes=[i])))
            elif kind in RIDES: out.append((where, ('thing', i), dict(rides=[i])))
            elif kind == 'press' and self.data.get('monta'): out.append((where, ('thing', i), dict(rides=[i])))  # la que se pisa: sin ella, ni su costado
            elif kind in ('skewer', 'press'):
                ys = sorted((t['y'], t['y'] + t.get('dy', 0)))
                xs = sorted((t['x'], t['x'] + t.get('dx', 0)))
                out.append((where, ('thing', i), dict(zones=[[xs[0] + .4, ys[0], xs[1] + t['w'] - .4, ys[1] + t['h'] - .1]])))
            elif kind == 'creep': out.append((where, ('thing', i), dict(stand=[[t['x'] + k, t['y']] for k in range(t['w'])])))
        for w in self.level['winds']:
            if not self.inside(w['x'] + w['w'] / 2, w['y']) or not self.owns([(w['x'], w['y'] + w['h'] - 1), (w['x'], w['y'])]): continue
            out.append(('aire (%d, %d)' % (w['x'] + self.x0, self.high - w['y'] - self.y0), ('wind', w['x'], w['y']), dict(zones=[[w['x'] + .3, w['y'], w['x'] + w['w'] - .3, w['y'] + w['h']]])))
        return out

    def clusters(self):
        """Los trozos de suelo sueltos (que no tocan la roca de los bordes), y los muelles, pinchos y casetes por grupos."""
        rows = self.level['rows']
        high, wide = len(rows), len(rows[0])
        seen, out = set(), []
        for y in range(high):
            for x in range(wide):
                char = rows[y][x]
                if char in '.BD' or (x, y) in seen: continue
                same = '#' if char == '#' else char
                queue, group = [(x, y)], []
                seen.add((x, y))
                while queue:
                    a, b = queue.pop()
                    group.append((a, b))
                    for c, d in ((a + 1, b), (a - 1, b), (a, b + 1), (a, b - 1)):
                        if 0 <= c < wide and 0 <= d < high and (c, d) not in seen and (rows[d][c] == same or d == b and rows[d][c] in '12' and same in '12'):  # los dos colores, uno al lado del otro: se cae en el que este
                            seen.add((c, d))
                            queue.append((c, d))
                if char == '#' and any(a in (0, wide - 1) or b in (0, high - 1) for a, b in group): continue
                mid = sum(a for a, _ in group) / len(group)
                if not self.inside(mid, 0) or not self.owns(group): continue
                out.append((char, group))
        return out

    def without(self, group, fill='.'):
        rows = [list(r) for r in self.level['rows']]
        for x, y in group: rows[y][x] = fill
        return dict(self.level, rows=[''.join(r) for r in rows])

    def locked(self):
        """Con las puertas y las compuertas cerradas no hay hueco hasta la salida: sin llaves ni interruptores, seguro que no se pasa."""
        rows = [list(r) for r in self.level['rows']]
        for t in self.level['things']:
            if t['kind'] in ('lock', 'gate'):
                for x in range(int(t['x']), int(t['x']) + t['w']):
                    for y in range(int(t['y']), int(t['y']) + t.get('h', 1)):
                        if 0 <= y < len(rows) and 0 <= x < len(rows[0]): rows[y][x] = '#'
        at = (int(self.entry[0]), int(self.entry[1]) - 1)
        queue, seen = [at], {at}
        while queue:
            x, y = queue.pop()
            if self.out[0] <= x < self.out[2] and self.out[1] <= y < self.out[3]: return False
            for c, d in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if 0 <= d < len(rows) and 0 <= c < len(rows[0]) and (c, d) not in seen and rows[d][c] not in '#^<>':
                    seen.add((c, d))
                    queue.append((c, d))
        return True

    def flood(self):
        """Lo que se toca desde la entrada sin pasar por ella ni por la salida, y los huecos por los que se saldria de la sala (en casillas del nivel)."""
        rows = self.level['rows']
        high, wide = len(rows), len(rows[0])
        solid = set('#^<>')
        doors = {(x, y) for y in range(int(self.out[1]), int(self.out[3])) for x in range(int(self.out[0]), int(self.out[2]))}
        ex, ey = int(self.entry[0]), int(self.entry[1])
        start = (ex, ey - 1)
        # el hueco de entrada y el de salida, enteros: hasta el techo
        for x, y in [(ex - self.way, ey - 1)] + ([] if self.data.get('fall') else [(x, int(self.out[3]) - 1) for x in range(int(self.out[0]), int(self.out[2]))]):  # si se sale cayendo, por encima se sigue pasando
            while y >= 0 and 0 <= x < wide and rows[y][x] not in solid:
                doors.add((x, y))
                y -= 1
        queue, seen, leaks = [start], {start}, []
        while queue:
            x, y = queue.pop()
            for c, d in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if (c, d) in seen or (c, d) in doors: continue
                if d >= high:
                    if self.data['box'][2] > 1: leaks.append((c + self.x0, 'abajo'))
                    continue
                if d < 0 and self.y0 == 0 or c < 0 and self.x0 == 0: continue  # el borde del nivel es tierra
                if d < 0 or c < 0 or c >= wide:
                    leaks.append((c + self.x0, self.high - d - self.y0))
                    continue
                if rows[d][c] in solid: continue
                seen.add((c, d))
                queue.append((c, d))
        return seen, leaks

    def sealed(self): return self.flood()[1]

    def risky(self, x, y):
        """Que cerca de donde se cae (cuatro columnas a cada lado) hay algo que mata: si no lo hay, saltar sin verlo no tiene peligro."""
        rows = self.level['rows']
        for c in range(max(0, int(x) - 4), min(len(rows[0]), int(x) + 5)):
            below = ''.join(row[c] for row in rows[int(y) + 1:])
            firm = min([below.find(k) for k in '#=^' if k in below] + [999])
            if firm == 999 or any(k in below[:firm + 1] for k in 'AVLR'): return True
        return False

    def owns(self, cells):
        """De esta sala: alguna de sus casillas, o una pegada, se toca desde la entrada."""
        return any((int(x) + a, int(y) + b) in self.region for x, y in cells for a, b in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)))

    def spans(self, t):
        return [(t['x'] + k, t['y'] + j) for k in range(t.get('w', 1)) for j in range(max(1, t.get('h', 1) or 1))] + [(t['x'] + (t.get('dx') or 0), t['y'] + (t.get('dy') or 0))]


# ------------------------------------------------------------------ mirar una partida
def watch(lab, room, found):
    """Fotograma a fotograma: lo que se espera, los saltos a ciegas y las veces que se pierde la carrera."""
    seen = lab.one(room.job(mode='mirar', acts=found['acts'], hold=found['hold'], starts=found['from']))['frames']
    still, longest, waits, run, blind, lost, was = 0, 0, 0, 0, [], 0, 0
    leave = None
    for k, (x, y, vx, vy, air, ride, meter, heard, act) in enumerate(seen):
        moved = k == 0 or abs(x - seen[k - 1][0]) + abs(y - seen[k - 1][1]) > 0
        still = 0 if moved else still + 1
        waits += not moved
        longest = max(longest, still)
        if air and leave is None: leave = (x, y)
        elif not air and leave is not None:
            dx, dy = (x - leave[0]) / 16, (y - leave[1]) / 16
            if (abs(dx) > 11 or dy > 7.5) and room.risky(x / 16, y / 16): blind.append((round(leave[0] / 16 + room.x0, 1), round(dx, 1), round(-dy, 1)))
            leave = None
        if abs(vx) >= 576: run += 1; was = k
    return dict(seconds=round(len(seen) / 60, 1), still=round(longest / 60, 2), waits=round(waits / 60, 2), run=round(100 * run / max(1, len(seen))), blind=blind, frames=seen)


def draw(room, name, frames, out):
    sys.path.insert(0, os.path.join(ROOT, 'tools'))
    from PIL import Image, ImageDraw
    import build_platform_levels
    build_platform_levels.plan(room.level['rows'], [t for t in room.level['things'] if t['kind'] != 'board'], out)
    im = Image.open(out).convert('RGB')
    im = im.resize((im.width * 2, im.height * 2), Image.NEAREST)
    d = ImageDraw.Draw(im)
    for w in room.level['winds']: d.rectangle((w['x'] * 16, w['y'] * 16, (w['x'] + w['w']) * 16, (w['y'] + w['h']) * 16), outline=(120, 200, 255))
    for h in room.level['hills']: d.line((h['x'] * 16, h['y'] * 16, (h['x'] + h['w']) * 16, h['y'] * 16), fill=(90, 220, 90), width=3)
    for i, t in enumerate(room.level['things']): d.text((t['x'] * 16 + 3, t['y'] * 16 - 12), '%s%d' % (t['kind'][:3], room.index[i]), fill=(200, 200, 200))
    for x in range(0, im.width, 160): d.text((x, 0), str(x // 16 + room.x0), fill=(255, 255, 255)); d.line((x, 0, x, im.height), fill=(60, 60, 80))
    for y in range(0, im.height, 80): d.text((0, y), str(room.high - y // 16 - room.y0), fill=(255, 255, 255)); d.line((0, y, im.width, y), fill=(60, 60, 80))
    points = [(f[0] + 5, f[1] + 18) for f in frames]
    for a, b in zip(points, points[1:]):
        if abs(a[0] - b[0]) + abs(a[1] - b[1]) < 60: d.line((a, b), fill=(255, 255, 0), width=2)
    for k in range(0, len(points), 30): d.ellipse((points[k][0] - 3, points[k][1] - 3, points[k][0] + 3, points[k][1] + 3), fill=(0, 255, 255))
    d.rectangle([v * 16 for v in room.out], outline=(0, 255, 0), width=2)
    im.save(out)


def study(lab, level, data, name, asked, only, show):
    chosen = [one for one in data['rooms'] if (not asked or one['name'] in asked) and not one.get('entero')]
    bad, table = 0, {}
    with ThreadPoolExecutor(4) as many:
        for done in as_completed([many.submit(each, lab, level, data, name, one, only, show) for one in chosen]):  # segun acaban
            wrong, rows, text = done.result()
            bad += wrong
            table.update(rows)
            print(text, flush=True)
    return bad, table


def each(lab, level, data, name, one, only, show):
    text = []
    def print(*parts): text.append(' '.join(str(p) for p in parts))
    bad, table = 0, {}
    for _ in (0,):
        room = Room(level, data, one)
        clocks = [0] if not room.tempo else [round(k * 28800 / room.tempo / 4) for k in range(4)]
        starts = [[[*room.entry, 0, 0, 0, 0, 0, c]] for c in clocks]
        timed = [t['period'] for t in room.level['things'] if t['kind'] in ('slide', 'skewer', 'press') and room.inside(t['x'], 0)] + [w['period'] for w in room.level['winds'] if w.get('period')]
        if timed and not room.tempo: starts = [[s[0] + [round(k * max(timed) / 4)]] for s in starts for k in range(4)]
        jobs = [room.job(starts=s, beam=one.get('beam', 1000)) for s in starts] + [room.job(starts=starts[0], skill=WORSE, beam=one.get('beam', 1000))]
        def seek(some):
            out = lab.run(some)
            stuck = [k for k, f in enumerate(out) if not f['ok']]  # otra vez, guardando a los que esperan parados
            for k, f in zip(stuck, lab.run([dict(some[k], wait=True, beam=max(2000, some[k]['beam'])) for k in stuck])): out[k] = f
            return out
        found = seek(jobs[:1])
        if not found[0]['ok']: jobs = jobs[:1]  # sin una salida, las demas sobran
        found += seek(jobs[1:])
        for f, j in zip(found, jobs): f['from'] = j['starts']
        again = [k for k, f in enumerate(found) if not f['ok'] and not only][:1]  # sin salida por tandas: una, buscando a fondo
        for k, f in zip(again, lab.run([dict({a: b for a, b in jobs[k].items() if a != 'beam'}, weight=3, limit=one.get('tries', 1500000)) for k in again])):
            if f['ok']: found[k] = dict(f, **{'from': jobs[k]['starts']})
        fine = all(f['ok'] for f in found)
        bad += not fine
        print('%s %-14s %s' % ('ok ' if fine else 'MAL', room.name, one['asks']))
        for f in found:
            if not f['ok']: print('      no sale: %s' % {k: v for k, v in f.items() if k not in ('acts', 'end')}, 'columna', f.get('at') and [round(f['at'][0] + room.x0, 1), round(room.high - room.y0 - f['at'][1] - 1.25, 1)])
        times = [f['seconds'] for f in found[:-1] if f['ok']]
        best = min(found[:-1] or found, key=lambda f: (not f['ok'], f['seconds']))
        if best.get('acts'):
            seen = watch(lab, room, best)
            if len(times) > 1: print('      segun cuando se llega: de %.1f a %.1f s%s' % (min(times), max(times), '  <-- HACE ESPERAR' if max(times) - min(times) > (14400 / room.tempo / 60 * 2 + .15 if room.tempo else 1.5) else ''))  # con casetes se espera, como mucho, a que vuelva el color
            print('      %.1f s (peor BF %.1f) · parado %.2f s como mucho · corriendo %d %%%s · %d intentos' % (seen['seconds'], found[-1]['seconds'], seen['still'], seen['run'], ' · A CIEGAS %s' % seen['blind'] if seen['blind'] else '', best['tries']))
            table[room.name] = {k: v for k, v in seen.items() if k != 'frames'}
            if show:
                os.makedirs(os.path.join(DEMOS, 'salas'), exist_ok=True)
                draw(room, name, seen['frames'], os.path.join(DEMOS, 'salas', '%s_%s.png' % (name, room.name)))
        leaks = [] if one.get('sky') else room.sealed()  # `sky`: al aire libre; ahi solo vale la busqueda
        if leaks:
            bad += 1
            print('MAL   abierta por %s' % sorted(set(leaks), key=str)[:6])
        if only or not fine: continue
        # los atajos
        pieces = room.pieces()
        keys = [k[1] for _, k, _ in pieces if k[0] == 'thing' and room.level['things'][k[1]]['kind'] in ('key', 'touch')]
        tests, labels = [], []
        if keys and not room.locked():
            tests.append(room.reach('sin llaves ni interruptores', dict(takes=keys)))
            labels.append(('sin llaves ni interruptores', None))
        for where, key, ban in pieces:
            if key[0] == 'thing' and key[1] in keys: continue
            tests.append(room.reach(where, ban))
            labels.append((where, key))
        spikes = []
        for char, group in room.clusters():
            where = '%s x%d (%d, %d)' % ({'#': 'suelo', '=': 'tabla', '^': 'muelle', '<': 'muelle de pared', '>': 'muelle de pared', '1': 'casete azul', '2': 'casete rosa'}.get(char, 'pinchos' if char in 'AVLR' else 'bloque ' + char),
                len(group), min(a for a, _ in group) + room.x0, room.high - min(b for _, b in group) - room.y0)
            key = next((('cell', a, b) for a, b in group if ('cell', a, b) in room.why), ('cell', *group[0]))
            if char in 'AVLR':
                spikes.append((where, key, group))
                continue
            if char in 'ygrbopnk' and {'y': 'yellow', 'g': 'green', 'r': 'red', 'b': 'blue', 'o': 'orange', 'p': 'purple', 'n': 'brown', 'k': 'black'}[char] not in room.solid: continue
            shut = room.why.get(key, '').startswith('cortina:')  # lo que cierra el paso se prueba al reves: puesto siempre, no se puede pasar
            if shut: where += ' puesto siempre'
            tests.append(room.reach(where, {}, room.without(group, '#' if char in '^<>' or shut else '.')))
            labels.append((where, key))
        if one.get('sprint'):
            tests.append(room.reach('sin la carrera a tope', dict(sprint=True)))
            labels.append(('sin la carrera a tope', None))
        if one.get('kick'):
            tests.append(room.reach('sin patear paredes', dict(events=['kickleft', 'kickright'])))
            labels.append(('sin patear paredes', None))
        for extra, ban in one.get('bans', {}).items():
            tests.append(room.reach(extra, ban))
            labels.append((extra, None))
        used = []
        for (where, key), r in zip(labels, lab.run(tests)):
            why = room.why.get(key, '') if key else ''
            if r['ok']:
                free = why.startswith(('libre:', 'estorbo:'))
                if not free:
                    # con el BF de verdad (el del 6 % de mas no existe: solo tapa lo que la busqueda gruesa no ve), a lo grueso y a lo fino
                    test = tests[labels.index((where, key))]
                    sure = next((s for s in lab.run([dict(test, skill=1000), dict(test, skill=1000, beam=1500)]) if s['ok']), None)
                    if sure is None:
                        print('  ~   sin %s: solo lo pasa un BF un 6 %% mejor, el de verdad no llega' % where)
                        used.append((where, 'hace falta', why))
                        continue
                    r = dict(sure)
                bad += not free
                print('%s   se pasa sin %s en %.1f s%s' % ('  -' if free else 'MAL', where, r['seconds'], ' (%s)' % why.split(':', 1)[1].strip() if free else ''))
                used.append((where, 'opcional', why))
                if show and not free:
                    seen = lab.one(dict(test, skill=1000, mode='mirar', acts=r['acts'], hold=r['hold'], starts=[test['starts'][r['start']]]))
                    shot = Room.__new__(Room)
                    shot.__dict__.update(room.__dict__, level=test['level'])
                    draw(shot, name, seen['frames'], os.path.join(DEMOS, 'salas', '%s_%s_ATAJO_%s.png' % (name, room.name, ''.join(c if c.isalnum() else '_' for c in where))))
            else:
                used.append((where, 'hace falta', why))
                if not r['all']: print('  ?   sin %s: no sale en %d intentos (no se miro todo; lo mas cerca, a %s; %d estados, %d por mirar)' % (where, r['tries'], r['left'], r['states'], r['peak']))
        for where, key, _ in spikes: used.append((where, 'peligro', room.why.get(key, '')))
        table.setdefault(room.name, {})['pieces'] = used
    return bad, table, '\n'.join(text)


# ------------------------------------------------------------------ el nivel entero
def legs(level, data):
    """Las salas, en casillas del nivel entero, y al final la puerta (o la salida de la carrera)."""
    out = []
    for one in data['rooms']:
        if one.get('entero'):  # lo de Raymond: solo pasa en el nivel de verdad, y ahi se busca
            x, h, tall = one['out']
            out.append(dict(name=one['name'], via=[], ground=True, exit=[x, data['height'] - h - tall, x + 2, data['height'] - h]))
            continue
        room = Room(level, data, one)
        via = [[room.index[v[0]]] if len(v) < 2 else [v[0] + room.x0, v[1] + room.y0, *v[2:]] for v in room.via]
        rows = room.level['rows']
        out.append(dict(name=room.name, box=[room.x0, room.y0, room.x0 + len(rows[0]), room.y0 + len(rows)], via=via, ground=not one.get('fall'), exit=[room.out[0] + room.x0, room.out[1] + room.y0, room.out[2] + room.x0, room.out[3] + room.y0]))
    x, y = next(((r.index('B'), y) for y, r in enumerate(level['rows']) if 'B' in r), None) or next(((r.index('D'), y) for y, r in enumerate(level['rows']) if 'D' in r))
    if level.get('race') and level.get('event'): x, y = level['race']['x'], level['race']['y']
    elif level.get('race'): x, y = level['race']['x'], level['race']['y']
    out.append(dict(name='el final', via=[], win=not level.get('race'), ground=True, exit=[x, y - 1, x + 2, y + 1]))
    return out


def chain(lab, name, level, data, solid=(), skill=WORSE, demo=None, say=print):
    """El nivel entero sala tras sala, y desde cada punto de control. Deja la solucion como las de check.py. Devuelve lo que ha ido mal."""
    path, bad = legs(level, data), 0
    clocks = [0] if not level.get('tempo') else [level.get('beat', 0) + round(k * 28800 / level['tempo'] / 4) for k in range(4)]
    job = dict(level=level, solid=list(solid), mode='cadena', skill=skill, legs=path, name=name)
    # lo de la otra vez, por sala: solo se vuelve a buscar desde donde haya cambiado algo
    kept = os.path.join(DEMOS, 'salas', name + '_cadena.json')
    os.makedirs(os.path.dirname(kept), exist_ok=True)
    was = read(kept) if os.path.isfile(kept) else {}
    for leg in path: leg['acts'] = was.get(leg['name'], [])
    runs = lab.run([dict(job, fight=c == clocks[0], **(dict(clock=c) if level.get('tempo') else {})) for c in clocks])
    for clock, r in zip(clocks, runs):
        bad += not r['ok']
        say('%s %-10s %-22s %s' % ('ok  ' if r['ok'] else 'MAL ', name, 'entero' if clock == clocks[0] else 'entrando en %d' % clock, {k: v for k, v in r.items() if k not in ('acts', 'parts', 'name')}))
    best = runs[0]
    if best.get('parts'):
        good = best['parts'] if best['ok'] else best['parts'][:-1]
        with open(kept, 'w', encoding='utf-8') as file: json.dump(dict(was, **{leg['name']: acts for leg, acts in zip(path, good)}), file)
    if not best['ok']: return bad, None
    if demo:
        with open(demo, 'w', encoding='utf-8') as file: json.dump(dict(hold=6, acts=best['acts']), file)
    # desde cada punto de control: hasta pasar la sala siguiente (alli ya es el mismo sitio que en la solucion entera; con --fondo, hasta el final)
    marks = sorted((x, y) for y, r in enumerate(level['rows']) for x, c in enumerate(r) if c == 'C' and not (level.get('race') and x > level['race']['x']))
    todo = []
    for i, (x, y) in enumerate(marks):
        h, all_ = data['height'] - y - 1, list(enumerate(data['rooms']))
        inside = next((some for some in ([(k, one) for k, one in all_ if in_room(one, x, h, near)] for near in (3, 999)) if some), [])
        here = min(inside, key=lambda r: abs(r[1]['entry'][0] - x) + abs(r[1]['entry'][1] - h))[0] if inside else len(path) - 1
        todo.append((i, path[here:] if '--fondo' in sys.argv else path[here:here + 2]))
    for (i, rest), r in zip(todo, lab.run([dict(job, legs=rest, after=best['acts'], check=i) for i, rest in todo])):
        bad += not r['ok']
        say('%s %-10s %-22s %s' % ('ok  ' if r['ok'] else 'MAL ', name, 'desde el punto %d' % (i + 1), {k: v for k, v in r.items() if k not in ('acts', 'parts', 'name')}))
    return bad, best


PLAYERS = (('experto', 1.0, 0, 12), ('normal', 2.2, 25, 25), ('torpe', 3.5, 55, 40))  # lo que se le va la mano, en pasos; lo que se lo piensa; los intentos que aguanta


def people(lab, level, data, name, asked):
    """Tres jugadores de mentira en cada sala: cuantas veces muere cada uno, y si acaba."""
    rooms = [Room(level, data, one) for one in data['rooms'] if (not asked or one['name'] in asked) and not one.get('entero')]
    jobs = [room.job(**(dict(level=dict(room.level, event=room.fire), event=True) if room.fire else {}), mode='jugar', shake=shake, think=think, most=most, luck=7919 * (k + 1), skill=1000, minutes=int(os.environ.get('FNF_GENTE_MINUTOS', '7'))) for room in rooms for k, (_, shake, think, most) in enumerate(PLAYERS)]
    found, bad, total = lab.pool.map(lab.one, jobs), 0, {who: [0, 0.0] for who, *_ in PLAYERS}  # segun van acabando
    for i, room in enumerate(rooms):
        text = []
        for (who, *_), r in zip(PLAYERS, [next(found) for _ in PLAYERS]):
            bad += not r['ok']
            where = {}
            for x, y, stuck in r.get('deaths', []): where[(x + room.x0) // 3 * 3] = where.get((x + room.x0) // 3 * 3, 0) + 1
            idle = sum(one[2] == 2 for one in r.get('deaths', []))
            total[who][0] += len(r.get('deaths', []))
            total[who][1] += r.get('total', 0)
            text.append('%s %s%d muertes, %.0f s%s' % (who, '' if r['ok'] else 'SIN TIEMPO DE CALCULO, ' if r.get('early') else 'NO ACABA, ', len(r.get('deaths', [])), r.get('total', 0), (' (%d no son muertes: se le va el minuto y medio)' % idle if idle else '') + (' (columnas %s)' % where if len(r.get('deaths', [])) > 3 else '')))
        print('%-14s %s' % (room.name, ' · '.join(text)), flush=True)
    print('en total: ' + ' · '.join('%s, %d muertes y %.0f s' % (who, *total[who]) for who in total))
    return bad


def in_room(one, x, h, near):
    """El punto de control de una sala: la primera que lo tiene entre su entrada y su salida (o entre lo que diga `own`) y a la altura de su caja."""
    x0, x1 = (one.get('own') or sorted((one['entry'][0], one['out'][0])))[:2]
    if one.get('entero') and abs(h - one['out'][1]) <= near and x0 - 3 <= x <= x1 + 3: return True  # al otro lado de lo de Raymond
    return min(x0, one['entry'][0]) - 3 <= x <= max(x1, one['entry'][0]) + 3 and one['box'][2] <= h <= one['box'][3] and abs(h - one['entry'][1]) <= near


def main():
    asked = [a for a in sys.argv[1:] if not a.startswith('--')]
    name, rooms = asked[0], asked[1:]
    level, data = load(name)
    with Lab() as lab:
        if '--gente' in sys.argv:
            bad = people(lab, level, data, name, rooms)
            print('mal:', bad)
            return bad
        if '--cadena' in sys.argv:
            bad, _ = chain(lab, name, level, data, ('black',) if name == 'cataclysm' else (), demo=os.path.join(DEMOS, name + '.json'))
            print('mal:', bad)
            return bad
        bad, table = study(lab, level, data, name, rooms, '--pasar' in sys.argv, '--ver' in sys.argv)
    print('mal:', bad)
    if not rooms and '--pasar' not in sys.argv:
        os.makedirs(os.path.join(DEMOS, 'salas'), exist_ok=True)
        with open(os.path.join(DEMOS, 'salas', name + '.json'), 'w', encoding='utf-8') as file: json.dump(table, file, ensure_ascii=False, indent=1)
    return bad


if __name__ == '__main__':
    sys.stdout.reconfigure(encoding='utf-8')
    sys.exit(1 if main() else 0)
