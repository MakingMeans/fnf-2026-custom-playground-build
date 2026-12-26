"""Comprueba los niveles de plataformas con la misma fisica del juego (source/backend/platform/PlatformWorld.hx, compilada a js para node):

    python tools/platform_check/check.py [nivel ...]
    (FNF_CHECK_JOBS=1 si el portatil va justo de memoria)

- Cada nivel se puede pasar sin ningun interruptor, con un BF un 6 % peor que el de verdad, y tambien con todos los demas pulsados.
- Cataclysm solo se puede con el negro: con los otros siete, no.
Deja las soluciones en .claude/plataformas/ (para verlas en el juego: -platform <nivel> -platform-demo).
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LEVELS = os.path.join(ROOT, 'assets', 'shared', 'data', 'platform')
DEMOS = os.path.join(ROOT, '.claude', 'plataformas')
COLORS = ['yellow', 'green', 'red', 'blue', 'orange', 'purple', 'brown', 'black']
LIMIT = 600000  # por tramo
# la torre va de lado a lado: por donde se sube (columna y altura)
ROUTES = {'w5': [[26, 8], [19, 11], [12, 13], [6, 16], [11.5, 25], [17, 25], [27, 27], [34, 30], [28, 33], [20, 35], [10.5, 37], [6.5, 40], [12, 43], [25.5, 44], [32, 46], [26.5, 49],
                 [31.5, 52], [26.5, 55], [20.5, 61], [15, 62], [8, 65], [4.5, 68], [10, 70], [23, 72]]}


def build(folder):
    source = os.path.join(folder, 'src', 'backend', 'platform')  # aparte: el import.hx de source/ trae flixel
    os.makedirs(source)
    shutil.copy(os.path.join(ROOT, 'source', 'backend', 'platform', 'PlatformWorld.hx'), source)
    shutil.copy(os.path.join(ROOT, 'tools', 'platform_check', 'Check.hx'), os.path.join(folder, 'src'))
    out = os.path.join(folder, 'check.js')
    subprocess.run(['haxe', '-cp', os.path.join(folder, 'src'), '-main', 'Check', '-js', out, '-D', 'js-es=6', '-D', 'analyzer-optimize'], check=True, cwd=folder)
    return out


def flight(up, drop, speed_x=576, late=8):
    """Lo mas lejos que se llega, en pixeles, saliendo a esa velocidad hacia arriba y acabando `drop` pixeles mas abajo (o mas arriba): sin soltar el salto."""
    y, speed, frames = 0, -up, 0
    while speed < 0 or y < drop * 256:
        y += speed
        speed = min(1024, speed + 48)
        frames += 1
        if speed >= 0 and y >= drop * 256: break
    return (frames + late) * speed_x / 256 + 10, speed


def peak(up):
    height = 0
    while up > 0:
        height += up
        up -= 48
    return height / 256


# lo que da de si cada cosa desde la que se puede salir: (velocidad hacia arriba, velocidad de lado, pasos de propina, pixeles de propina)
JUMPS = {'ground': (1434, 576, 8, 0), 'spring': (1860, 576, 8, 0), 'crystal': (1290, 576, 0, 0), 'bubble': (1340, 1120, 0, 72), 'wall': (1180, 760, 0, 0),
         'zip': (1946, 1120, 8, 0)}


def impossible(level, solid):
    """Demuestra que no se llega a la meta: hay un sitio del que ningun salto pasa. Desde todo lo que se pisa antes de el se mira, encadenando los cristales, las
    burbujas y los muelles de pared, si hay alguna forma de pisar algo del otro lado, con el salto mas largo que existe y sin contar paredes ni techos."""
    rows, high = level['rows'], len(level['rows'])
    letters = {'yellow': 'y', 'green': 'g', 'red': 'r', 'blue': 'b', 'orange': 'o', 'purple': 'p', 'brown': 'n', 'black': 'k'}
    firm = '#=^<>' + ''.join(letters[c] for c in solid)
    spots = []  # izquierda, derecha, arriba (la altura mas alta y la mas baja, en pixeles desde arriba), con que se sale, se pisa
    for y, row in enumerate(rows):
        for x, char in enumerate(row):
            if char in firm:
                spots.append((x * 16, x * 16 + 16, y * 16, y * 16, 'spring' if char == '^' else 'ground', True))
                if char in '<>': spots.append((x * 16, x * 16 + 16, y * 16, y * 16, 'wall', False))
    for t in level['things']:
        xs, ys = sorted((t['x'], t['x'] + t.get('dx', 0))), sorted((t['y'], t['y'] + t.get('dy', 0)))
        if t['kind'] in ('crystal', 'bubble'):
            spots.append((t['x'] * 16, t['x'] * 16 + 16, t['y'] * 16, t['y'] * 16, t['kind'], False))
            continue
        low = high * 16 if t['kind'] in ('log', 'fall') else ys[1] * 16
        spots.append((xs[0] * 16, (xs[1] + t['w']) * 16, ys[0] * 16, low, 'zip' if t['kind'] == 'zip' else 'ground', True))
    wind = level.get('winds', [])
    gust = 1 + max((abs(w['vx']) for w in wind), default=0) / 576
    walls = []
    for cut in sorted({s[1] for s in spots if s[5]}):
        before, after = [s for s in spots if s[5] and s[0] < cut], [s for s in spots if s[5] and s[0] >= cut]
        if not after or any(s[1] > cut for s in before): continue
        if any(w['vy'] and w['x'] * 16 <= cut + 160 and (w['x'] + w['w']) * 16 >= cut - 160 for w in wind): continue  # con aire hacia arriba no se demuestra
        def reach(a, b):
            up, side, late, extra = JUMPS[a[4]]
            drop = b[3] - a[2]
            return -drop < peak(up) and flight(up, drop, side * gust, late)[0] + extra >= b[0] - a[1]
        seen, queue, over = set(), list(before), False
        pieces = [s for s in spots if not s[5]]
        while queue and not over:
            a = queue.pop()
            if any(reach(a, b) for b in after): over = True
            for piece in pieces:
                if piece not in seen and (reach(a, piece) or -(piece[3] - a[2]) < peak(JUMPS[a[4]][0]) and abs(piece[0] - a[1]) < 24):
                    seen.add(piece)
                    queue.append(piece)
        if not over: walls.append(cut // 16)
    return walls


def main(names):
    os.makedirs(DEMOS, exist_ok=True)
    names = names or sorted(f[:-5] for f in os.listdir(LEVELS) if f.endswith('.json'))
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as folder:
        script = build(folder)
        jobs, bad = [], 0
        for name in names:
            with open(os.path.join(LEVELS, name + '.json'), encoding='utf-8') as file: level = json.load(file)
            others = [c for c in COLORS if c != level.get('color')]
            demo = os.path.join(DEMOS, name)
            if name == 'cataclysm':
                jobs += [(name, 'solo el negro', ['black'], 940, demo + '.json', True), (name, 'todos', COLORS, 940, demo + '_todos.json', True),
                         ]
                walls = impossible(level, COLORS[:-1])
                print('%-4s %-10s sin el negro, huecos que ningun salto cruza en las columnas %s; con el, %s' % ('ok' if walls and not impossible(level, COLORS) else 'MAL', name, walls, impossible(level, COLORS)))
                bad += not walls
            else:
                jobs += [(name, 'ninguno', [], 940, demo + '.json', True), (name, 'los demas', others, 940, demo + '_todos.json', True)]

        def run(job):
            name, what, solid, skill, demo, wanted = job
            args = ['node', '--max-old-space-size=1800', script, os.path.join(LEVELS, name + '.json'), ','.join(solid) or '-', str(LIMIT * (12 if name in ROUTES else 1)), str(skill)] + [demo] + ([json.dumps(ROUTES[name])] if name in ROUTES else [])
            result = subprocess.run(args, capture_output=True, text=True)
            return job, json.loads(result.stdout) if result.returncode == 0 else {'ok': None, 'error': result.stderr[-300:]}

        with ThreadPoolExecutor(int(os.environ.get('FNF_CHECK_JOBS', 3))) as pool:  # con el a la vez, en 1: cada uno se come hasta 1,8 GB
            for (name, what, _, _, _, wanted), result in pool.map(run, jobs):
                fine = result['ok'] == wanted and (wanted or result.get('done'))
                bad += not fine
                print('%-4s %-10s %-22s %s' % ('ok' if fine else 'MAL', name, what, result))
    print('mal:', bad)
    return bad


if __name__ == '__main__':
    sys.exit(1 if main(sys.argv[1:]) else 0)
