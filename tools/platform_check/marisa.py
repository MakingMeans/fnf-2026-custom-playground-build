"""Lo que hace Marisa en la carrera de Hakurei II (docs/specs/platforming.md): busca una solucion desde su salida, con las reglas del juego y un 6 % mas lenta que BF, y le mete
descansos para que se le pueda ganar. Hay que volver a pasarlo cada vez que cambie ese tramo del nivel, tambien si lo cambia el autor en niveles.bat.

    python tools/platform_check/marisa.py            busca, y dice lo que tarda ella y lo que tarda BF sin fallar
    python tools/platform_check/marisa.py --ver      solo dice lo que hay

Salida: assets/shared/data/platform/race/hakurei.json ({hold, acts}: las teclas, como las soluciones de check.py).
"""
import json
import os
import subprocess
import sys
import tempfile

from check import DEMOS, LEVELS, ROOT, build

LEVEL = 'hakurei'
OUT = os.path.join(LEVELS, 'race', LEVEL + '.json')
# donde se para a esperar (columnas desde la salida) y cuantos turnos de una decima de segundo: mas largos, mas facil
RESTS = [(56, 18), (95, 28), (126, 28), (172, 32)]


def search(script, level, target, options):
    args = ['node', '--max-old-space-size=1800', script, level, '-', '600000', '940', target, '-', json.dumps(options)]
    done = subprocess.run(args, capture_output=True, text=True)
    if done.returncode: sys.exit(done.stderr[-600:])
    return json.loads(done.stdout)


def seconds(path):
    with open(path, encoding='utf-8') as file: data = json.load(file)
    return len(data['acts']) * data['hold'] / 60


def main():
    level = os.path.join(LEVELS, LEVEL + '.json')
    with open(level, encoding='utf-8') as file: start = json.load(file)['race']['x']
    mine = os.path.join(DEMOS, LEVEL + '_carrera.json')
    if '--ver' not in sys.argv:
        with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as folder:
            script = build(folder)
            path = os.path.join(folder, 'marisa.json')
            found = search(script, level, path, {'race': 3, 'fast': 300})
            print('sin descansos:', found)
            if not found['ok']: sys.exit('No llega: el tramo no se puede pasar.')
            for column, turns in RESTS:
                for more in range(0, 14):  # si justo ahi no se puede (un pilar encima), un poco mas
                    found = search(script, level, path + '.new', {'race': 3, 'fast': 300, 'after': {'file': path, 'column': start + column, 'rest': turns + more}})
                    if found['ok']: break
                print('descanso en la columna %d, %d turnos: %s' % (start + column, turns + more, found))
                if found['ok']: os.replace(path + '.new', path)
            with open(path, encoding='utf-8') as file: data = json.load(file)
            os.makedirs(os.path.dirname(OUT), exist_ok=True)
            with open(OUT, 'w', encoding='utf-8', newline='\n') as file: file.write(json.dumps(data) + '\n')
    print('ella: %.1f s' % seconds(OUT))
    if os.path.isfile(mine): print('BF sin fallar (tambien un 6 %% mas lento): %.1f s, y sale tres casillas por detras' % seconds(mine))


if __name__ == '__main__':
    main()
