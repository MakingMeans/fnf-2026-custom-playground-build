"""Los dos islotes bajos de W2X con las estrellas del Star Road (el usuario, 27/12/2026, jugando la release).

Uso:  python tools/w2x_islets.py [--a carpeta]     sin carpeta, sobre assets/
Es para una sola vez, y repetirlo no cambia nada. El terreno que pusieron `star_road.py` (el islote alto junto a W1 y el trozo de mas de la isla de Flowering
Night) se quita, y vuelve la isla como la dibujo el; las dos estrellas van en islotes planos como el de W1X (`map_links.flat_islet`), a la altura de su nodo.
"""
import os
import subprocess
import json
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_world1 as w1  # noqa: E402
import map_links as ml  # noqa: E402
import star_road as sr  # noqa: E402
import world_kit as k  # noqa: E402

BASE = '4db6d38'  # el mundo antes del Star Road
TONES = {(184, 100, 100): (216, 136, 104), (148, 70, 72): (184, 104, 72), (112, 48, 52): (152, 72, 40), (84, 36, 40): (152, 72, 40)}
# estrella: (nodo del que sale, x, y)
STARS = {'estrella-ws': ('x2-4', -40, 65), 'estrella-ws-b': ('x2-2', 288, 174)}


def main(args):
    place = args[args.index('--a') + 1] if '--a' in args else os.path.join(k.ROOT, 'assets', 'shared')
    data = sr.load('world2x')
    if any(s['image'] == 'overworld/world2x/islets' for s in data['sprites']):
        print('Ya estaba hecho')
        return
    base = json.loads(subprocess.run(['git', 'show', BASE + ':assets/shared/overworlds/world2x.json'], cwd=k.ROOT, capture_output=True, check=True).stdout)
    names = {}
    islet = ml.recolor(ml.flat_islet(), TONES)
    tiles = []
    for node_id, (level, x, y) in STARS.items():
        sr.node(data, node_id).update(x=x, y=y)
        path = next(p for p in data['paths'] if node_id in (p['a'], p['b']))
        path.update(points=[], move='swim')
        for ty in range(0, islet.height, 8):
            for tx in range(0, islet.width, 8):
                img = islet.crop((tx, ty, tx + 8, ty + 8))
                name = names.setdefault(img.tobytes(), ('i%04d' % len(names), img))[0]
                tiles.append(ml.sprite('overworld/world2x/islets', name, x - 16 + tx, y - 22 + ty, depth='ground'))
    at = next(i for i, s in enumerate(base['sprites']) if s['image'] != 'overworld/world2x/tiles')
    data['sprites'] = base['sprites'][:at] + tiles + base['sprites'][at:]
    w1.write_atlas('islets', sorted(names.values()), per_row=16, folder=os.path.join(place, 'images', 'overworld', 'world2x'))
    os.makedirs(os.path.join(place, 'overworlds'), exist_ok=True)
    with open(os.path.join(place, 'overworlds', 'world2x.json'), 'w', encoding='utf-8', newline='\n') as f:
        f.write(w1.world_json(data))
    print('Hecho en ' + os.path.relpath(place, k.ROOT))


if __name__ == '__main__':
    main(sys.argv[1:])
