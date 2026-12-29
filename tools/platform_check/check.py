"""Comprueba los niveles de plataformas con la misma fisica del juego (source/backend/platform/PlatformWorld.hx, compilada a js para node):

    python tools/platform_check/check.py [nivel ...]
    (FNF_CHECK_JOBS=1 si el portatil va justo de memoria)
    python tools/platform_check/check.py --repasar [nivel ...]     solo jugar las soluciones ya guardadas (unos segundos)
    python tools/platform_check/check.py --recortar [nivel ...]    solo quitar las esperas a las soluciones ya guardadas

- Cada nivel se puede pasar sin ningun interruptor, con un BF un 6 % peor que el de verdad, y tambien con todos los demas pulsados.
- Cataclysm solo se puede con el negro: con los otros siete, no.
- Los niveles con casetes (`tempo`), entrando en cuatro momentos distintos del compas.
- La pelea contra MariSAD (`boss`), dentro del recorrido y sin recibir un golpe. Lo que le cuesta a una persona, con duel.py.
- Desde cada punto de control (`C`), tambien: se juega la solucion hasta tocarlo, se cae, y se busca desde ahi.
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
ROOMS = os.path.join(ROOT, 'tools', 'platform_check', 'salas')
COLORS = ['yellow', 'green', 'red', 'blue', 'orange', 'purple', 'brown', 'black']
LOW = getattr(subprocess, 'BELOW_NORMAL_PRIORITY_CLASS', 0)  # con prioridad baja: que no estorbe a quien este jugando mientras tanto
LIMIT = 1500000  # por tramo (con la carrera guardada hay mas caminos que probar: el puente de pruebas pide 1,2 millones)
def build(folder):
    source = os.path.join(folder, 'src', 'backend', 'platform')  # aparte: el import.hx de source/ trae flixel
    os.makedirs(source)
    for name in ('PlatformWorld.hx', 'PlatformBoss.hx'): shutil.copy(os.path.join(ROOT, 'source', 'backend', 'platform', name), source)
    for name in ('Check.hx', 'Duel.hx'): shutil.copy(os.path.join(ROOT, 'tools', 'platform_check', name), os.path.join(folder, 'src'))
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
# de lado, a toda carrera (SPRINT, 768): lo mas que corre BF
JUMPS = {'ground': (1482, 768, 8, 0), 'spring': (1860, 768, 8, 0), 'crystal': (1290, 768, 0, 0), 'bubble': (1340, 1120, 0, 72), 'wall': (1180, 768, 0, 0),
         'zip': (2362, 1768, 16, 0), 'cloud': (1760, 768, 8, 0), 'fast': (1482, 1768, 8, 0)}
# las que dan impulso al saltar en marcha (PlatformWorld.gives); 'fast' es volver a saltar nada mas caer, que la velocidad se conserva
LIFTS = ('zip', 'mover', 'press', 'gate')


def impossible(level, solid):
    """Demuestra que no se llega a la meta: hay un sitio del que ningun salto pasa. Desde todo lo que se pisa antes de el se mira, encadenando los cristales, las
    burbujas y los muelles de pared, si hay alguna forma de pisar algo del otro lado, con el salto mas largo que existe y sin contar paredes ni techos.
    El salto en la pared no hace falta contarlo: sube 1180 y de lado va a toda carrera (768), menos que un salto desde lo alto de esa misma pared, que es un sitio que ya esta."""
    rows, high = level['rows'], len(level['rows'])
    letters = {'yellow': 'y', 'green': 'g', 'red': 'r', 'blue': 'b', 'orange': 'o', 'purple': 'p', 'brown': 'n', 'black': 'k'}
    firm = '#=^<>12' + ''.join(letters[c] for c in solid)  # los casetes, como si estuvieran siempre
    if any(t['kind'] == 'feather' for t in level['things']): return []  # volando no se demuestra nada
    spots = []  # izquierda, derecha, arriba (la altura mas alta y la mas baja, en pixeles desde arriba), con que se sale, se pisa
    for y, row in enumerate(rows):
        for x, char in enumerate(row):
            if char in firm:
                spots.append((x * 16, x * 16 + 16, y * 16, y * 16, 'spring' if char == '^' else 'ground', True))
                if char in '<>': spots.append((x * 16, x * 16 + 16, y * 16, y * 16, 'wall', False))
    for t in level['things']:
        if t['kind'] in ('creep', 'key', 'touch', 'feather', 'skewer', 'board'): continue  # no anaden sitio que pisar
        xs, ys = sorted((t['x'], t['x'] + t.get('dx', 0))), sorted((t['y'], t['y'] + t.get('dy', 0)))
        if t['kind'] in ('crystal', 'bubble'):
            spots.append((t['x'] * 16, t['x'] * 16 + 16, t['y'] * 16, t['y'] * 16, t['kind'], False))
            continue
        low = high * 16 if t['kind'] in ('log', 'fall') else ys[1] * 16
        top = ys[0] * 16
        if t['kind'] == 'mover': top, low = top - 64, low + 64  # arriba y abajo se dirige
        spots.append((xs[0] * 16, (xs[1] + t['w']) * 16, top, low, 'zip' if t['kind'] in LIFTS else 'cloud' if t['kind'] in ('cloud', 'puff') else 'ground', True))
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
            if a[4] in ('zip', 'bubble', 'fast'):
                for b in before:
                    fast = b[:4] + ('fast', True)
                    if fast not in seen and reach(a, b):
                        seen.add(fast)
                        queue.append(fast)
            for piece in pieces:
                if piece not in seen and (reach(a, piece) or -(piece[3] - a[2]) < peak(JUMPS[a[4]][0]) and abs(piece[0] - a[1]) < 24):
                    seen.add(piece)
                    queue.append(piece)
        if not over: walls.append(cut // 16)
    return walls


def replay(names):
    """Juega las soluciones guardadas, sin buscar nada: tras cambiar la fisica, dice en unos segundos si los niveles siguen igual."""
    bad = 0
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as folder:
        script = build(folder)
        for name in names or sorted(f[:-5] for f in os.listdir(LEVELS) if f.endswith('.json')):
            for demo, solid in ((name + '.json', ['black'] if name == 'cataclysm' else []), (name + '_todos.json', None), (name + '_carrera.json', [])):
                path, demo = os.path.join(LEVELS, name + '.json'), os.path.join(DEMOS, demo)
                if not os.path.isfile(demo): continue
                with open(path, encoding='utf-8') as file: level = json.load(file)
                if solid is None: solid = COLORS if name == 'cataclysm' else [c for c in COLORS if c != level.get('color')]
                options = {'replay': demo, **({'race': 0} if '_carrera' in demo else {}), **({'trace': 1} if os.environ.get('FNF_CHECK_TRACE') else {})}
                with open(demo, encoding='utf-8') as file: skill = json.load(file).get('skill', 940)  # los niveles que cambia el autor se miran sin margen
                result = subprocess.run(['node', script, path, ','.join(solid) or '-', '0', str(skill), '-', '-', json.dumps(options)], capture_output=True, text=True, creationflags=LOW)
                end = json.loads(result.stdout) if result.returncode == 0 else {}
                fine = end.get('ok', False)
                # con el motor y la carrera detras (The Uprising), la solucion del nivel acaba donde sale Raymond: la puerta es la de la carrera
                if not fine and level.get('event') and level.get('race') and '_carrera' not in demo: fine = end.get('column', 0) >= level['event']['at']
                bad += not fine
                if 'trace' in options: print(result.stderr) # FNF_CHECK_TRACE=1: por donde va BF, para compararlo con el juego (-platform-trace)
                print('%-4s %-10s %-24s %s' % ('ok' if fine else 'MAL', name, os.path.basename(demo), result.stdout.strip() or result.stderr[-300:]), flush=True)
    print('mal:', bad)
    return bad


def trim(names):
    """Quita las esperas a las soluciones guardadas, sin volver a buscarlas."""
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as folder:
        script = build(folder)
        for name in names or sorted(f[:-5] for f in os.listdir(LEVELS) if f.endswith('.json')):
            for demo, solid in ((name + '.json', ['black'] if name == 'cataclysm' else []), (name + '_todos.json', None)):
                path, demo = os.path.join(LEVELS, name + '.json'), os.path.join(DEMOS, demo)
                if not os.path.isfile(demo): continue
                with open(path, encoding='utf-8') as file: level = json.load(file)
                if solid is None: solid = COLORS if name == 'cataclysm' else [c for c in COLORS if c != level.get('color')]
                args = ['node', script, path, ','.join(solid) or '-', '0', '940', '-', '-', json.dumps({'trim': demo})]
                result = subprocess.run(args, capture_output=True, text=True, creationflags=LOW)
                print('%-10s %-22s %s' % (name, os.path.basename(demo), result.stdout.strip() or result.stderr[-300:]), flush=True)


def main(names):
    os.makedirs(DEMOS, exist_ok=True)
    names = names or sorted(f[:-5] for f in os.listdir(LEVELS) if f.endswith('.json'))
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as folder:
        script = build(folder)
        jobs, bad, paths, after, routes, level_tempo = [], 0, {}, [], {}, {}
        for name in names:
            path = name if name.endswith('.json') else os.path.join(LEVELS, name + '.json')  # con un archivo, uno de pruebas de fuera
            name = os.path.basename(path)[:-5]
            with open(path, encoding='utf-8') as file: level = json.load(file)
            paths[name], level_tempo[name] = os.path.abspath(path), level.get('tempo')
            others = [c for c in COLORS if c != level.get('color')]
            demo = os.path.join(DEMOS, name)
            if os.path.isfile(os.path.join(ROOMS, name + '.json')) and not level.get('edited'):  # los que van por salas (28/12/2026): sala tras sala, con atajos.py
                import atajos
                with atajos.Lab() as lab: wrong, _ = atajos.chain(lab, name, level, atajos.read(os.path.join(ROOMS, name + '.json')), ('black',) if name == 'cataclysm' else (), demo=demo + '.json')
                bad += wrong
                if name == 'cataclysm':
                    walls = impossible(level, COLORS[:-1])
                    print('%-4s %-10s sin el negro, huecos que ningun salto cruza en las columnas %s; con el, %s' % ('ok' if walls and not impossible(level, COLORS) else 'MAL', name, walls, impossible(level, COLORS)))
                    bad += not walls
                if level.get('race'): jobs.append((name, 'la carrera', [], 940, demo + '_carrera.json', True, {'race': 0, 'fast': 300}, []))
                for i, (x, y) in enumerate(sorted((x, y) for y, row in enumerate(level['rows']) for x, char in enumerate(row) if char == 'C')):
                    if level.get('race') and x > level['race']['x']: after.append((name, 'desde el punto %d' % (i + 1), [], 940, '-', True, {'from': demo + '_carrera.json', 'check': i, 'lap': 0, 'fast': 300}, []))
                continue
            if name == 'cataclysm':
                jobs += [(name, 'solo el negro', ['black'], 940, demo + '.json', True), (name, 'todos', COLORS, 940, demo + '_todos.json', True),
                         ]
                walls = impossible(level, COLORS[:-1])
                print('%-4s %-10s sin el negro, huecos que ningun salto cruza en las columnas %s; con el, %s' % ('ok' if walls and not impossible(level, COLORS) else 'MAL', name, walls, impossible(level, COLORS)))
                bad += not walls
            else:
                jobs += [(name, 'ninguno', [], 940, demo + '.json', True), (name, 'los demas', others, 940, demo + '_todos.json', True)]
            mine, solved = ['black'] if name == 'cataclysm' else [], demo + '.json'
            checks = sorted((x, y) for y, row in enumerate(level['rows']) for x, char in enumerate(row) if char == 'C')
            route = None if level.get('edited') else level.get('route')  # por donde se pasa (tools/build_platform_levels.py); si lo ha cambiado el en su editor, ya no vale
            if level.get('race'):  # la carrera contra MariSAD, aparte: desde su salida
                jobs.append((name, 'la carrera', [], 940, demo + '_carrera.json', True, {'race': 0, 'fast': 300}, []))
            # el fuego, no: el juego nunca empieza con el encendido (PlatformEvent, `kind != 'fire'`); morir con el detras ya lo miran los de cada punto de control
            if level.get('event') and level['event']['kind'] != 'fire' and not level.get('race'):  # (con carrera, la escena sale siempre) con lo de Raymond ya hecho: el puente caido o las trampas encendidas
                # (con el puente caido se va por el mismo sitio, y sin la ruta la busqueda no sabe que tiene que dejarse caer)
                jobs.append((name, 'con el evento hecho', mine, 940, '-', True, {'event': 1}, (route or []) if level['event']['kind'] == 'bridge' else []))
            if level.get('tempo'):  # las otras tres cuartas partes de dos turnos
                period = 28800 / level['tempo']
                jobs += [(name, 'entrando en %d/4' % k, mine, 940, '-', True, {'phase': level.get('beat', 0) + round(k * period / 4)}) for k in (1, 2, 3)]
            if route: routes[name] = route
            # desde cada punto, la ruta empieza en el sitio que sigue al mas cercano a el
            for i, (x, y) in enumerate(checks):
                rest = None
                if route:
                    near = min(range(len(route)), key=lambda k: abs(route[k][0] - x) + abs(route[k][1] - (len(level['rows']) - y - 1)))
                    rest = route[near + 1:]
                options = {'from': solved, 'check': i}
                if level.get('race') and x > level['race']['x']:  # de dentro de la carrera: se llega con su solucion
                    options.update({'from': demo + '_carrera.json', 'lap': 0, 'fast': 300})
                    rest = []
                after.append((name, 'desde el punto %d' % (i + 1), mine, 940, '-', True, options, rest))

        def run(job):
            name, what, solid, skill, demo, wanted = job[:6]
            options = job[6] if len(job) > 6 else {}
            route = job[7] if len(job) > 7 else routes.get(name)
            args = ['node', '--max-old-space-size=1800', script, paths[name], ','.join(solid) or '-', str(LIMIT * ((60 if level_tempo.get(name) else 12) if route else 1)), str(skill), demo,
                    json.dumps(route) if route else '-', json.dumps(options)]
            result = subprocess.run(args, capture_output=True, text=True, creationflags=LOW)
            return job, json.loads(result.stdout) if result.returncode == 0 else {'ok': None, 'error': result.stderr[-300:]}

        with ThreadPoolExecutor(int(os.environ.get('FNF_CHECK_JOBS', 3))) as pool:  # con el a la vez, en 1: cada uno se come hasta 1,8 GB
            for round_ in (jobs, after):  # los de los puntos de control parten de las soluciones de la primera vuelta
                for job, result in pool.map(run, round_):
                    name, what, wanted = job[0], job[1], job[5]
                    fine = result['ok'] == wanted and (wanted or result.get('done'))
                    bad += not fine
                    print('%-4s %-10s %-22s %s' % ('ok' if fine else 'MAL', name, what, result), flush=True)
    print('mal:', bad)
    return bad


if __name__ == '__main__':
    if '--recortar' in sys.argv:  # python check.py --recortar [nivel ...]
        sys.exit(trim([a for a in sys.argv[1:] if a != '--recortar']))
    if '--repasar' in sys.argv:  # python check.py --repasar [nivel ...]
        sys.exit(1 if replay([a for a in sys.argv[1:] if a != '--repasar']) else 0)
    sys.exit(1 if main(sys.argv[1:]) else 0)
