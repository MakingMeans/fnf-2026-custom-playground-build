"""Escribe el mapa principal (13/12/2026): donde cae cada mundo en la region que comparten W1, W2, W4, W5, W-1 y WX.

Uso:  python tools/build_main_map.py
Escribe assets/shared/data/overworld_regions.json y lo copia a las builds que existan (export/*/...). La vista previa:
python tools/world_preview.py --region main

Los mundos los hace build_drawn_worlds.py; aqui solo se dice donde van. Donde se pasa de uno a otro, la salida de los dos
tiene que caer en el mismo punto de la region (se comprueba al ejecutarlo; antes hay que generar los mundos):
  W1 (88, -8) = W2 (48, 246)   a nado      W1 (348, 38) = W4 (44, 196)   a nado
  W4 (272, -16) = W5 (208, 230)   por un puente: la distancia en y entre los dos mundos, multiplo de 6 (lo que mide la
  pieza del puente), para que las dos mitades casen
W-1 y WX estan sueltos: se ven en el mismo mar, pero se llega a ellos por sus tuberias, estrellas y salidas a otros mundos. WX
va encima de W2 y a la izquierda de W5, donde no hay nada mas.
"""
import json
import os
import shutil

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REGION = (768, 1016)
ORIGINS = {'world1': (40, 608), 'world2': (80, 354), 'world4': (344, 450), 'worldm1': (360, 688), 'world5': (408, 204), 'worldx': (0, 0)}


def check_exits():
    """Cada salida a otro mundo del mapa principal, en el mismo punto que la de vuelta."""
    nodes = {}
    for name in ORIGINS:
        with open(os.path.join(ROOT, 'assets', 'shared', 'overworlds', name + '.json'), encoding='utf-8') as f:
            nodes[name] = json.load(f)['nodes']
    for name, (x, y) in ORIGINS.items():
        for node in nodes[name]:
            if node['type'] != 'exit' or node['world'] not in ORIGINS:
                continue
            ox, oy = ORIGINS[node['world']]
            back = [(n['x'] + ox, n['y'] + oy) for n in nodes[node['world']] if n['type'] == 'exit' and n['world'] == name]
            if (node['x'] + x, node['y'] + y) not in back:
                raise SystemExit('%s (%s): cae en %s y la vuelta en %s' % (name, node['id'], (node['x'] + x, node['y'] + y), back))


def main():
    check_exits()
    path = os.path.join(ROOT, 'assets', 'shared', 'data', 'overworld_regions.json')
    worlds = ',\n'.join('\t\t\t{"world": "%s", "x": %d, "y": %d}' % (name, x, y) for name, (x, y) in ORIGINS.items())
    text = '{\n\t"main": {\n\t\t"width": %d,\n\t\t"height": %d,\n\t\t"worlds": [\n%s\n\t\t]\n\t}\n}\n' % (*REGION, worlds)
    json.loads(text)
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text)
    for kind in ('debug', 'release'):
        data = os.path.join(ROOT, 'export', kind, 'windows', 'bin', 'assets', 'shared', 'data')
        if os.path.isdir(data):
            shutil.copyfile(path, os.path.join(data, 'overworld_regions.json'))
    print('-> ' + os.path.relpath(path, ROOT))


if __name__ == '__main__':
    main()
