"""Las monedas de los niveles de plataformas: no dan nada, dicen por donde se va (el, 26/12/2026; docs/specs/platforming.md).

    python tools/platform_coins.py --proponer [nivel ...]   # las saca del recorrido de la solucion (antes, check.py y camera.py) y las deja en tools/platform_coins.json
    python tools/platform_coins.py --proponer <nivel> --separadas 14   # mas lejos un grupo de otro: los cinco niveles largos
    python tools/platform_coins.py --poner [nivel ...]      # las del json, al nivel y a las builds; a uno `edited` (suyo), solo si se nombra, y con copia antes
    python tools/platform_coins.py --ver [nivel ...]        # el nivel en letras, con ellas

En la rejilla son `$`, y para la partida es aire (PlatformWorld no las mira). build_platform_levels.py las vuelve a poner al generar.
OJO: --proponer pisa lo quitado a mano: en Hakurei II, las tres de la escena de Raymond (fila 17, desde la columna 150).
"""
import csv, json, os, shutil, sys, time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LEVELS = os.path.join(ROOT, 'assets', 'shared', 'data', 'platform')
PATHS = os.path.join(ROOT, '.claude', 'plataformas', 'camara')
LIST = os.path.join(ROOT, 'tools', 'platform_coins.json')
BUILDS = [os.path.join(ROOT, 'export', kind, 'windows', 'bin', 'assets', 'shared', 'data', 'platform') for kind in ('debug', 'release')]
GAP = 8  # casillas, como poco, entre el centro de un grupo y el de otro (con --separadas N, otras: en los cinco niveles largos van a 14, y asi salen tan juntas como en los suyos)


def every():
    return sorted(f[:-5] for f in os.listdir(LEVELS) if f.endswith('.json'))


def level(name):
    with open(os.path.join(LEVELS, name + '.json'), encoding='utf-8') as f: return json.load(f)


def listed():
    if not os.path.exists(LIST): return {}
    with open(LIST, encoding='utf-8') as f: return json.load(f)


def propose(name):
    data = level(name); rows = [r.replace('$', '.') for r in data['rows']]
    busy = set()
    for t in data.get('things', []):
        for x in range(int(t.get('x', 0)), int(t.get('x', 0)) + int(t.get('w', 1))): busy.add((x, int(t.get('y', 0))))
    path = []
    with open(os.path.join(PATHS, name + '.csv'), encoding='utf-8') as f:
        for r in csv.DictReader(f): path.append((float(r['bf_x']) / 16, (float(r['pies']) - 12) / 16, r['suelo'] == '1'))
    coins, centers = [], []
    end = len(path) - 90 - 60  # lo ultimo es la meta, que ya se ve

    def free(x, y):
        return 0 <= y < len(rows) and 0 <= x < len(rows[0]) and rows[y][x] == '.' and (x, y) not in busy and not any(abs(x - a) < 2 and abs(y - b) < 2 for a, b in coins)

    def group(cells, apart=None):
        """Todas o casi todas, juntas y lejos del grupo de antes: una suelta no dice nada."""
        cells = [(int(x), int(y)) for x, y in cells]
        good = []
        for c in cells:
            if free(*c) and not any(abs(c[0] - a) < 2 and abs(c[1] - b) < 2 for a, b in good): good.append(c)
        if len(good) < 2 or len(good) < len(cells) - 1: return
        apart = apart or GAP
        x, y = sum(c[0] for c in good) / len(good), sum(c[1] for c in good) / len(good)
        if any((x - a) ** 2 + (y - b) ** 2 < apart ** 2 for a, b in centers): return
        centers.append((x, y)); coins.extend(good)

    i = 0
    while i < end:
        j = i
        while j < len(path) and path[j][2] == path[i][2]: j += 1
        part = path[i:j]; way = [0.0]
        for a, b in zip(part, part[1:]): way.append(way[-1] + ((a[0] - b[0]) ** 2 + (a[1] - b[1]) ** 2) ** 0.5)
        top = min(p[1] for p in part); high = part[0][1] - top; far = abs(part[-1][0] - part[0][0])
        if part[0][2]:
            if far >= 10:  # un buen trecho andando: tres en fila
                x = (part[0][0] + part[-1][0]) / 2
                group([(x + 2 * k, part[0][1]) for k in (-1, 0, 1)], 12)
        elif way[-1] >= 20:  # un vuelo (burbujas, pluma, corrientes): el rastro entero
            for k in range(1, int(way[-1] / 9)):
                near = [part[min(range(len(way)), key=lambda n: abs(way[n] - (9 * k + 2 * d)))] for d in (-1, 0, 1)]
                group([(q[0], q[1]) for q in near])
        elif far >= 4:  # un salto que lleva a otro sitio: un arco, con el centro en lo mas alto
            crest = [p[0] for p in part if p[1] < top + 0.3]; x = sum(crest) / len(crest)
            wide = (-4, -2, 0, 2, 4) if far >= 11 else (-2, 0, 2)
            group([(int(x) + d, int(top) + (0 if d == 0 else 1 if abs(d) == 2 else 2)) for d in wide])
        elif high >= 3:  # hacia arriba: una columna
            x = min(part, key=lambda p: p[1])[0]
            group([(x, top + 2 * k) for k in range(2 if high < 4.5 else 3)], 5)
        i = j
    return coins


def merged(rows, coins):
    out = [list(r.replace('$', '.')) for r in rows]
    for x, y in coins:
        assert out[y][x] == '.', ('ahi hay algo', x, y, out[y][x])
        out[y][x] = '$'
    return [''.join(r) for r in out]


def show(name):
    data = level(name); rows = merged(data['rows'], listed().get(name, []))
    print('\n' + name, data['name'], len(listed().get(name, [])), 'monedas; cosas:', ' '.join('%s@%s,%s' % (t.get('kind', t.get('type', '?')), t.get('x'), t.get('y')) for t in data.get('things', [])))
    print('    ' + ''.join(str(i // 10 % 10) if i % 10 == 0 else ' ' for i in range(len(rows[0]))))
    for i, r in enumerate(rows): print('%3d %s' % (i, r))


def put(name):
    path = os.path.join(LEVELS, name + '.json'); data = level(name)
    if data.get('edited'):
        keep = os.path.join(ROOT, 'partidas', 'copias_niveles', name); os.makedirs(keep, exist_ok=True)
        shutil.copy(path, os.path.join(keep, time.strftime('antes_de_monedas_%Y-%m-%d_%H-%M-%S.json')))
    with open(path, encoding='utf-8') as f: text = f.read()
    at = text.index('"rows"')
    for old, new in zip(data['rows'], merged(data['rows'], listed().get(name, []))):  # fila a fila y por orden: lo demas del archivo no se toca
        at = text.index(json.dumps(old), at)
        text = text[:at] + json.dumps(new) + text[at + len(json.dumps(old)):]
        at += len(json.dumps(new))
    assert json.loads(text)['rows'] == merged(data['rows'], listed().get(name, [])), name
    with open(path, 'w', encoding='utf-8', newline='\n') as f: f.write(text)
    for folder in BUILDS:
        if os.path.isdir(folder): shutil.copy(path, folder)
    print(name, len(listed().get(name, [])), 'monedas')


if __name__ == '__main__':
    names = [a for a in sys.argv[1:] if not a.startswith('--')]
    if '--separadas' in sys.argv:
        GAP = int(sys.argv[sys.argv.index('--separadas') + 1]); names.remove(str(GAP))
    if '--proponer' in sys.argv:
        found = listed()
        for name in names or every():
            if not name.startswith('test_') and not level(name).get('edited') and os.path.exists(os.path.join(PATHS, name + '.csv')): found[name] = propose(name)
        with open(LIST, 'w', encoding='utf-8', newline='\n') as f:
            f.write('{\n' + ',\n'.join('\t%s: %s' % (json.dumps(k), json.dumps([list(c) for c in v])) for k, v in sorted(found.items())) + '\n}\n')
    if '--poner' in sys.argv:
        for name in names or [n for n in listed() if not level(n).get('edited')]: put(name)
    if '--ver' in sys.argv:
        for name in names or every(): show(name)
