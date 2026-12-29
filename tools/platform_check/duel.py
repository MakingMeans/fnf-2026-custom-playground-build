"""Lo dificil que es la pelea contra MariSAD (docs/specs/platforming.md): la juegan jugadores de mentira, que ven las cosas tarde y a veces se equivocan.

    python tools/platform_check/duel.py [cuantos] [nivel]     (sin nada, 30 de cada clase en test_boss; menos de un minuto)

Dice cuantas veces pierde cada uno antes de ganar, lo que dura la pelea que gana y con que ataque le dan (prestadas, fuego, capa, estrellas, Master Spark, embestida, lluvia, columnas, Spark desde el
aire, estrellas en fila, orbes y el Spark que falla).

    python tools/platform_check/duel.py --grabar <salida.json> [nivel] [derrotas]

deja una partida entera (la solucion guardada hasta la sala, y la pelea de un jugador bueno, que pierde esas veces antes de ganar) para verla en el juego con -platform-demo.
Que se puede ganar sin un golpe lo comprueba check.py.
"""
import json
import os
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from check import LEVELS, ROOT, build  # noqa: E402

# clase: pasos (1/60 s) que ve tarde, y de cada mil decisiones, cuantas son un disparate
CLASSES = {'bueno': (8, 0), 'normal': (14, 30), 'torpe': (20, 60)}


def record(out, level='test_boss', lose=0):
    route = os.path.join(ROOT, '.claude', 'plataformas', level + '.json')
    with tempfile.TemporaryDirectory() as folder:
        options = dict(boss=1, slow=8, clumsy=0 if not lose else 30, seed=1, lose=lose, tape=os.path.abspath(out), route=route)
        print(subprocess.run(['node', build(folder), os.path.join(LEVELS, level + '.json'), '-', '0', '940', '-', '-', json.dumps(options)], capture_output=True, text=True).stdout.strip() or 'ninguna')


def main():
    many = int(sys.argv[1]) if len(sys.argv) > 1 else 30
    level = sys.argv[2] if len(sys.argv) > 2 else 'test_boss'
    with tempfile.TemporaryDirectory() as folder:
        out = build(folder)

        def crowd(name):
            slow, clumsy = CLASSES[name]
            told = subprocess.run(['node', out, os.path.join(LEVELS, level + '.json'), '-', '0', '1000', '-', '-', json.dumps(dict(boss=many, slow=slow, clumsy=clumsy))], capture_output=True, text=True).stdout
            return [json.loads(line) for line in told.splitlines() if line.startswith('{')]
        with ThreadPoolExecutor(int(os.environ.get('FNF_CHECK_JOBS', 3))) as pool:
            for name, all_ in zip(CLASSES, pool.map(crowd, CLASSES)):
                lost = sorted(one['lost'] for one in all_)
                hits = [sum(one['hits'][k] for one in all_) for k in range(12)]
                print('%-7s pierde %d-%d veces, casi siempre hasta %d; %.0f s; golpes %s' % (name, lost[0], lost[-1], lost[int(len(lost) * .8)], sum(one['seconds'] for one in all_) / len(all_), hits))


if __name__ == '__main__':
    if '--grabar' in sys.argv:
        record(sys.argv[2], *sys.argv[3:4], lose=int(sys.argv[4]) if len(sys.argv) > 4 else 0)
    else:
        main()
