"""Lo que hace MariSAD en sus dos carreras, la de The Uprising y la de Hakurei II (docs/specs/platforming.md). No espera a nadie (el, 27/12/2026): corre lo mejor que sabe,
un 6 % mas lenta que BF, pero mete la pata. Los sitios donde puede tropezar van en el nivel (`slips`: un foso, un saliente que no lleva a ningun lado) y se graban
varias carreras, cada una con unos tropiezos; el juego saca una al azar en cada intento. Hay que volver a pasarlo cada vez que cambie ese tramo del nivel, tambien si
lo cambia el autor en niveles.bat.

    python tools/platform_check/marisa.py <uprising | hakurei>            graba, y dice lo que tarda en cada carrera y lo que tardaria sin fallar
    python tools/platform_check/marisa.py <uprising | hakurei> --ver      solo dice lo que hay

Salida: assets/shared/data/platform/race/<nivel>.json ({hold, acts, runs}: las teclas, como las soluciones de check.py; `acts` es la primera de `runs`).
"""
import json
import os
import subprocess
import sys
import tempfile

from check import LEVELS, build

# que tropiezos lleva cada carrera (sus numeros, en el orden del nivel): tres de los seis, repartidos (cuatro antes del tramo nuevo del 28/12, dos en el)
RUNS = [(0, 2, 4), (1, 3, 5), (0, 3, 4)]
DAZED = (12, 8, 4, 1, 0)  # turnos que se queda aturdida tras tropezar (si justo ahi resbala, menos)


def search(script, level, target, options):
    args = ['node', '--max-old-space-size=1500', script, level, '-', '600000', '940', target, '-', json.dumps(options)]
    done = subprocess.run(args, capture_output=True, text=True)
    if done.returncode: sys.exit(done.stderr[-600:])
    return json.loads(done.stdout.strip().splitlines()[-1])


def seconds(acts):
    return len(acts) * 6 / 60


def read(path):
    with open(path, encoding='utf-8') as file: return json.load(file)


def leg(script, level, folder, name, before, more):
    """Un tramo: desde lo grabado hasta ahora (`before`, o la salida) a donde diga `more`. Devuelve el archivo, o None si no se puede."""
    path = os.path.join(folder, name + '.json')
    for dazed in (DAZED if before else (0,)):
        options = dict({'race': 3, 'fast': 300}, **more)
        if before: options['after'] = {'file': before, 'column': 99999, 'rest': dazed}
        found = search(script, level, path, options)
        if found['ok']: return path
        if found.get('error') != 'ahi no se puede parar': return None
    return None


def record(script, level, folder, name, slips):
    before = None
    for k, spot in enumerate(slips):
        done = leg(script, level, folder, '%s_%d' % (name, k), before, {'to': spot})
        if done: before = done
        else: print('  por ahi no sabe tropezar: columna %s' % spot)
    done = leg(script, level, folder, name, before, {})
    return read(done)['acts'] if done else None


def main(LEVEL):
    OUT = os.path.join(LEVELS, 'race', LEVEL + '.json')
    level = os.path.join(LEVELS, LEVEL + '.json')
    data = read(level)
    slips = sorted(s for s in data.get('slips', []) if s[0] > data['race']['x'])
    if '--ver' not in sys.argv:
        with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as folder:
            script = build(folder)
            clean = record(script, level, folder, 'limpia', [])
            if clean is None: sys.exit('No llega: el tramo no se puede pasar.')
            print('sin fallar: %.1f s' % seconds(clean))
            runs = []
            for n, which in enumerate(RUNS if slips else [()]):
                acts = record(script, level, folder, 'carrera%d' % n, [slips[i] for i in which if i < len(slips)])
                if acts is None: continue
                runs.append(acts)
                print('carrera %d, tropezando en %s: %.1f s' % (n + 1, [slips[i] for i in which if i < len(slips)], seconds(acts)))
            if not runs: sys.exit('Ninguna carrera llega.')
            os.makedirs(os.path.dirname(OUT), exist_ok=True)
            with open(OUT, 'w', encoding='utf-8', newline='\n') as file: file.write(json.dumps(dict(hold=6, acts=runs[0], runs=runs)) + '\n')
    saved = read(OUT)
    print('ella: %s s' % ', '.join('%.1f' % seconds(a) for a in saved.get('runs', [saved['acts']])))


if __name__ == '__main__':
    main(next(a for a in sys.argv[1:] if not a.startswith('--')))
