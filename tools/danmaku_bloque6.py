"""Migracion del bloque 6 (22/12/2026) de los JSON de data/danmaku/castleN.json, a mano y una sola vez (es idempotente):

  - `music` pasa a las dos pistas de cada castillo (`music` = la del nivel y `musicBoss` = la de la jefa) y `musicTitle`/`bossTitle` a sus titulos,
    sacados de TRACKS de tools/ports/touhou_music.py.
  - Cada fase lleva `bar`: la barra de la jefa a la TH11. Un ataque normal y la carta que le sigue comparten barra (el tramo blanco es el normal;
    el rojo, la carta); una carta sin normal delante lleva su barra entera.
  - Los castillos 3, 6 y 13 acababan en un ataque normal: se les anade una carta final (patrones DM_ de danmaku_custom_patterns.py).

Se edita el texto (no se reescribe el JSON) para no cambiar el formato a mano de los archivos. Despues hay que reescribir patterns.json
(los DM_ nuevos): desde tools/, `python -c "import build_danmaku as b; b.build_patterns()"`.
"""
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = os.path.join(ROOT, 'assets', 'shared', 'data', 'danmaku')
sys.path.insert(0, os.path.join(ROOT, 'tools', 'ports'))
import touhou_music  # noqa: E402

GAMES = {'TH06': 'Touhou 6: The Embodiment of Scarlet Devil', 'TH07': 'Touhou 7: Perfect Cherry Blossom', 'TH08': 'Touhou 8: Imperishable Night',
         'TH09': 'Touhou 9: Phantasmagoria of Flower View', 'TH10': 'Touhou 10: Mountain of Faith', 'TH11': 'Touhou 11: Subterranean Animism'}

NEW_CARDS = {
    3: '{"name": "Frost Sign \\"Lattice of Winter\\"", "hp": 480, "time": 45, "drift": 40, "every": 3, "drops": {"point": 5, "bomb": 1}, '
       '"cycle": [["DM_CIRNO_LATTICE_A", "DM_CIRNO_LATTICE_B", "DM_CIRNO_LATTICE_SNOW"], ["DM_CIRNO_LATTICE_A", "DM_CIRNO_LATTICE_CUBES", "DM_CIRNO_LATTICE_SNOW"]], '
       '"cycleTime": 5, "patterns": ["DM_CIRNO_LATTICE_A", "DM_CIRNO_LATTICE_B", "DM_CIRNO_LATTICE_SNOW", "DM_CIRNO_LATTICE_CUBES"]}',
    6: '{"name": "Song Sign \\"Nocturne of Falling Feathers\\"", "hp": 520, "time": 45, "move": "sides", "drift": 85, "every": 3.2, "drops": {"point": 5, "bomb": 1}, '
       '"cycle": [["DM_MYSTIA_NOCTURNE_FEATHERS", "DM_MYSTIA_NOCTURNE_NOTES"], ["DM_MYSTIA_NOCTURNE_FEATHERS_REV", "DM_MYSTIA_NOCTURNE_ORBS"]], '
       '"cycleTime": 4.5, "patterns": ["DM_MYSTIA_NOCTURNE_FEATHERS", "DM_MYSTIA_NOCTURNE_FEATHERS_REV", "DM_MYSTIA_NOCTURNE_NOTES", "DM_MYSTIA_NOCTURNE_ORBS"]}',
}
RAINBOW = ['RED', 'ORANGE', 'YELLOW', 'GREEN', 'CYAN', 'BLUE', 'PURPLE']
_cw = ['DM_MEILING_MANDALA_CW_' + c for c in RAINBOW]
_ccw = ['DM_MEILING_MANDALA_CCW_' + c for c in RAINBOW]
_q = lambda names: json.dumps(names)
NEW_CARDS[13] = ('{"name": "Furnace Sign \\"Ember Mandala\\"", "hp": 600, "time": 50, "move": "stops", "stops": [[128, 50], [84.5, 50], [128, 50], [171.5, 50]], '
                 '"every": 3, "at": [128, 50], "drops": {"point": 5, "life": 1}, "cycle": [%s, %s, %s], "cycleTime": [4, 4, 5], "patterns": %s}' % (
                     _q(_cw), _q(_ccw + ['DM_MEILING_MANDALA_RAIN']), _q(['S3_MEILING_BOSS_P4_QI_WALL_L', 'S3_MEILING_BOSS_P6_EDGE_SWARM', 'DM_MEILING_MANDALA_RAIN']),
                     _q(_cw + _ccw + ['DM_MEILING_MANDALA_RAIN', 'S3_MEILING_BOSS_P4_QI_WALL_L', 'S3_MEILING_BOSS_P6_EDGE_SWARM'])))


def title(key):
    for game, _track, k, t in touhou_music.TRACKS:
        if k == key:
            return '%s (%s)' % (re.sub(r'^No\.\d+\s+', '', t), GAMES[game[0].split(' ')[0]])
    raise KeyError(key)


def bars(names):
    out, bar, prev_normal = [], -1, False
    for is_card in names:
        if not is_card:
            bar += 1
            prev_normal = True
        else:
            if not prev_normal:
                bar += 1
            prev_normal = False
        out.append(bar)
    return out


def process(n):
    path = os.path.join(DATA, 'castle%d.json' % n)
    text = open(path, encoding='utf-8').read()
    if n in NEW_CARDS and 'DM_' not in text:
        # la ultima linea de fase del jefe antes del `]` que cierra "phases" (la del nivel, no la del minijefe)
        i = text.rindex('\n\t]\n}')
        text = text[:i] + ',\n\t\t' + NEW_CARDS[n] + text[i:]
    lines = text.split('\n')
    in_phases = False
    block = []  # indices de linea de la lista de fases en curso
    groups = []
    for i, line in enumerate(lines):
        if re.search(r'"phases": \[\s*$', line):
            in_phases, block = True, []
            continue
        if in_phases and re.match(r'^\t\t\{', line):
            block.append(i)
        elif in_phases and re.match(r'^\t\]', line):
            groups.append(block)
            in_phases = False
    for block in groups:
        cards = [json.loads(re.sub(r',\s*$', '', lines[i].strip())).get('name') is not None for i in block]
        for i, b in zip(block, bars(cards)):
            if '"bar"' not in lines[i]:
                lines[i] = lines[i].replace('{', '{"bar": %d, ' % b, 1)
    text = '\n'.join(lines)
    stage, boss = 'danmaku/castle%d_stage' % n, 'danmaku/castle%d_boss' % n
    text = re.sub(r'\t"music": "[^"]*",\n\t"musicTitle": "[^"]*",\n',
                  '\t"music": "%s",\n\t"musicBoss": "%s",\n\t"musicTitle": %s,\n\t"bossTitle": %s,\n' % (
                      stage, boss, json.dumps(title(stage)), json.dumps(title(boss))), text)
    json.loads(text)  # que siga siendo JSON
    open(path, 'w', encoding='utf-8', newline='\n').write(text)


if __name__ == '__main__':
    for n in range(1, 15):
        process(n)
        print('castle%d listo' % n)
