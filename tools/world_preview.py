"""Vista previa de un mundo tal como se ve en el juego: art/world_previews/<mundo>.png.

Uso:  python tools/world_preview.py world0 world2 ...
Necesita el juego compilado en debug (export/debug/windows/bin) y Pillow.

Para cada mundo hace una copia temporal `zz_<mundo>.json` en la build con todos los nodos abiertos y sin llaves,
la captura con `-overworld zz_<mundo> -shot -fullmap -mute` (mapa entero a escala 1, sin HUD ni BF), la escala x3
sin suavizar (como las demas vistas previas) y borra la copia. La partida del usuario no se toca: el progreso que
escriba la captura va a la copia `zz_`. Las vistas previas de los scripts de cada mundo (build_worldN.py
preview.png) son aproximadas (caminos en linea, sin escaleras ni puentes): las de art/world_previews salen de aqui.
"""
import json
import os
import subprocess
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BIN = os.path.join(ROOT, 'export', 'debug', 'windows', 'bin')
EXE = os.path.join(BIN, 'FNF2026Playground.exe')
WORLDS = os.path.join(BIN, 'assets', 'shared', 'overworlds')
OUT = os.path.join(ROOT, 'art', 'world_previews')
SCALE = 3


def capture(world):
    with open(os.path.join(WORLDS, world + '.json'), encoding='utf-8') as f:
        data = json.load(f)
    for node in data['nodes']:
        node['unlocked'] = True
        node['key'] = ''
    copy = os.path.join(WORLDS, 'zz_%s.json' % world)
    with open(copy, 'w', encoding='utf-8', newline='\n') as f:
        f.write(json.dumps(data, indent='\t'))
    shot = os.path.join(BIN, 'world_shot.png')
    if os.path.exists(shot):
        os.remove(shot)
    try:
        subprocess.run([EXE, '-overworld', 'zz_' + world, '-shot', '-fullmap', '-shotat', '6', '-mute'], cwd=BIN,
                       timeout=120, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    finally:
        os.remove(copy)
    if not os.path.exists(shot):
        raise SystemExit('%s: el juego no ha escrito world_shot.png' % world)
    img = Image.open(shot).convert('RGB')
    img = img.resize((img.width * SCALE, img.height * SCALE), Image.NEAREST)
    out = os.path.join(OUT, world + '.png')
    img.save(out)
    print('%s -> %s' % (world, os.path.relpath(out, ROOT)))


def main(args):
    if not args:
        raise SystemExit(__doc__)
    if not os.path.exists(EXE):
        raise SystemExit('Falta el juego compilado en debug: ' + EXE)
    for world in args:
        capture(world)


if __name__ == '__main__':
    main(sys.argv[1:])
