"""Vista previa de un mundo tal como se ve en el juego: art/world_previews/<mundo>.png.

Uso:  python tools/world_preview.py world0 world2 ...     (esos mundos)
      python tools/world_preview.py --region main         (el mapa principal entero: W1, W2, W6, W7, W8, W1X, W2X y W3X)
      python tools/world_preview.py --all                 (todos los mundos de juego y las regiones)
Necesita el juego compilado en debug (export/debug/windows/bin) y Pillow.

Para cada mundo hace una copia temporal `zz_<mundo>.json` en la build con todos los nodos abiertos y sin llaves,
la captura con `-overworld zz_<mundo> -shot -fullmap -mute` (mapa entero a escala 1, sin HUD ni BF), la escala x3
sin suavizar (como las demas vistas previas) y borra la copia. Con `--region` copia todos los mundos de la region (las
copias se ven entre ellas, OverworldRegions) y los captura juntos con `-region`, a escala 2. La partida del usuario no se
toca: el progreso que escriba la captura va a las copias `zz_`. Las vistas previas de los scripts de cada mundo son
aproximadas (caminos en linea, sin escaleras ni puentes): las de art/world_previews salen de aqui.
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
REGIONS = os.path.join(ROOT, 'assets', 'shared', 'data', 'overworld_regions.json')
OUT = os.path.join(ROOT, 'art', 'world_previews')
GAME_WORLDS = ['world%d' % i for i in range(15)] + ['world1x', 'world2x', 'world3x', 'worldl', 'worlds']


def copy_worlds(names):
    """Las copias `zz_` con todo abierto, unidas entre ellas (los enlaces entre copiados van a la copia)."""
    paths = []
    for name in names:
        with open(os.path.join(WORLDS, name + '.json'), encoding='utf-8') as f:
            data = json.load(f)
        for node in data['nodes']:
            node['unlocked'] = True
            node['key'] = ''
            if node.get('world') in names:
                node['world'] = 'zz_' + node['world']
        # lo que se quita al abrirse un nodo de otro mundo (la costa de W1): en la region, quitado; W1 solo se ensena como se ve al
        # empezar, con su costa entera y sin la bajada al islote de W3X
        for spr in data['sprites']:
            world = spr.get('closesWith', '').split('::')[0]
            if not world:
                continue
            if world in names:
                spr['closesWith'] = 'zz_' + spr['closesWith']
            else:
                spr.pop('closesWith')
                for node in data['nodes']:
                    if node['type'] == 'exit' and node.get('world') == world:
                        node['unlocked'] = False
                        node['world'] = 'zz_' + world  # un mundo que no existe: asi no la abre lo que lleve la partida
        for path in data['paths']:  # los caminos que espera el final de un nivel (W2X), tambien abiertos
            path['unlockedBy'] = ''
        paths.append(os.path.join(WORLDS, 'zz_%s.json' % name))
        with open(paths[-1], 'w', encoding='utf-8', newline='\n') as f:
            f.write(json.dumps(data, indent='\t'))
    return paths


def shoot(names, world, out, scale, *extra, height=0):
    """`height`: el alto del mapa, si no cabe en la ventana del juego (720): se saca en varias capturas y se juntan."""
    shot = os.path.join(BIN, 'world_shot.png')
    rows = range(0, max(height, 1), 720)
    parts = []
    copies = copy_worlds(names)
    try:
        for row in rows:
            if os.path.exists(shot):
                os.remove(shot)
            subprocess.run([EXE, '-overworld', 'zz_' + world, '-shot', '-fullmap', '-shotat', '6', '-mute', '-from-row', str(row), *extra],
                           cwd=BIN, timeout=120, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            if not os.path.exists(shot):
                raise SystemExit('%s: el juego no ha escrito world_shot.png' % world)
            parts.append(Image.open(shot).convert('RGB'))
    finally:
        for copy in copies:
            os.remove(copy)
    img = Image.new('RGB', (parts[0].width, sum(p.height for p in parts)))
    for row, part in zip(rows, parts):
        img.paste(part, (0, row))
    img.resize((img.width * scale, img.height * scale), Image.NEAREST).save(out)
    print('%s -> %s' % (world, os.path.relpath(out, ROOT)))


def main(args):
    if not args:
        raise SystemExit(__doc__)
    if not os.path.exists(EXE):
        raise SystemExit('Falta el juego compilado en debug: ' + EXE)
    with open(REGIONS, encoding='utf-8') as f:
        regions = json.load(f)
    worlds = [a for a in args if not a.startswith('--') and a not in regions]
    wanted = [a for a in args if a in regions]
    if '--all' in args:
        worlds, wanted = GAME_WORLDS, list(regions)
    for world in worlds:
        shoot([world], world, os.path.join(OUT, world + '.png'), 3)
    for region in wanted:
        names = [w['world'] for w in regions[region]['worlds']]
        shoot(names, names[0], os.path.join(OUT, 'region_%s.png' % region), 2, '-region', height=regions[region]['height'])


if __name__ == '__main__':
    main(sys.argv[1:])
