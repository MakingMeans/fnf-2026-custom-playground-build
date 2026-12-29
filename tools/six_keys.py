"""Las canciones que pasan a 6 teclas a mitad (24/12/2026): que notas van a los dos carriles nuevos.

    python tools/six_keys.py [--ver]

El chart no se toca: sale `assets/shared/data/six_keys.json`, {cancion: {from: ms del cambio, notes: [[ms, carril del chart, carril nuevo], ...]}}, y
states/stages/objects/SixKeys mueve esas notas al empezar. Son las mismas notas en el mismo momento; solo cambian de carril, y como mucho una de cada
cuatro: primero la segunda de dos seguidas en la misma tecla, luego las de las rafagas. El 4 (F) lo toca la mano izquierda y el 5 (J) la derecha, asi que
una nota va al suyo: izquierda y abajo, al 4; arriba y derecha, al 5.
"""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
#: Solo canciones faciles o relativamente faciles, con Rempalago de modelo (el usuario, 24/12/2026: fuera Rabbit Hole, Night of Nights, OEEA y Lunadial). Scarlet vuelve a su
#: chart de cuatro teclas y las suyas pasan a Butcher Vanity (el, 29/12/2026).
SONGS = {'butcher-vanity': 130.0, 'paracetamol': 130.4, 'casanova': 79.5, 'pop-a-corn': 134.2, 'miku': 104.6}  # en un hueco cada una


def player(song):
    data = json.load(open(os.path.join(ROOT, 'assets', 'base_game', 'shared', 'data', song, song + '-hard.json'), encoding='utf-8'))
    if isinstance(data.get('song'), dict):
        data = data['song']
    new = str(data.get('format', '')).startswith('psych_v1')
    out = {}
    for section in data['notes']:
        for note in section['sectionNotes']:
            lane = int(note[1])
            if lane < 0 or ((lane < 4) != (True if new else section['mustHitSection'])):
                continue
            kind = note[3] if len(note) > 3 else ''
            out[(round(float(note[0]), 3), lane % 4)] = (float(note[2] or 0), kind)
    return sorted((t, lane, length, kind) for (t, lane), (length, kind) in out.items())


def taken(song):
    """Los bloques «!» y las notas malas, que se quedan donde estan."""
    base = os.path.join(ROOT, 'assets', 'shared', 'data')
    blocks = json.load(open(os.path.join(base, 'song_blocks.json'), encoding='utf-8')).get(song, [])
    return [(b['time'], b['lane']) for b in blocks]


def moves(song, start):
    notes = [n for n in player(song) if n[0] >= start * 1000 + 900]
    fixed = taken(song)
    chosen = {}
    busy = {4: -9999, 5: -9999}

    def pick(i, near):
        t, lane, length, kind = notes[i]
        to = 4 if lane < 2 else 5
        if i in chosen or kind or any(abs(t - b) < 60 and l == lane for b, l in fixed):
            return
        if any(j in chosen for j in range(max(0, i - near), min(len(notes), i + near + 1))):  # una de cada cuatro, como mucho
            return
        for j, other in chosen.items():
            t2, _, l2, _ = notes[j]
            if other == to and t2 - 130 < t + length and t - 130 < t2 + l2:
                return
        chosen[i] = to
    for i in range(1, len(notes)):  # dos seguidas en la misma tecla
        before = [j for j in range(max(0, i - 3), i) if notes[j][1] == notes[i][1]]
        if before and notes[i][0] - notes[before[-1]][0] < 240:
            pick(i, 3)
    for i in range(3, len(notes)):  # rafagas
        if notes[i][0] - notes[i - 3][0] < 620:
            pick(i, 3)
    for i in range(2, len(notes)):  # y alguna suelta, para que los dos carriles no se queden parados
        pick(i, 6)
    return notes, sorted([round(notes[i][0], 3), notes[i][1], to] for i, to in chosen.items())


if __name__ == '__main__':
    data = {}
    for song, start in SONGS.items():
        notes, moved = moves(song, start)
        data[song] = {'from': round(start * 1000), 'notes': moved}
        left = sum(1 for m in moved if m[2] == 4)
        print('%-16s desde %.1f: %d notas, %d a los carriles nuevos (%d %%): %d a la F, %d a la J' % (song, start, len(notes), len(moved), 100 * len(moved) / len(notes), left, len(moved) - left))
        assert len(moved) <= len(notes) / 4 + 1
    if '--ver' not in sys.argv:
        with open(os.path.join(ROOT, 'assets', 'shared', 'data', 'six_keys.json'), 'w', encoding='utf-8', newline='\n') as f:
            f.write('{\n' + ',\n'.join('\t%s: {\n\t\t"from": %d,\n\t\t"notes": %s\n\t}' % (json.dumps(s), d['from'], json.dumps(d['notes'], separators=(',', ':'))) for s, d in data.items()) + '\n}\n')
    # quien las enciende es el codigo: las dos listas tienen que ser la misma (29/12/2026: al pasar las de Scarlet a Butcher Vanity se quedo sin cambiar)
    code = open(os.path.join(ROOT, 'source', 'states', 'stages', 'extras', 'SongExtras.hx'), encoding='utf-8').read()
    line = [l for l in code.splitlines() if 'new SixKeysExtra(song)' in l][0]
    there = set(line.split(':')[0].replace('case', '').replace("'", '').replace(' ', '').strip().split('|'))
    assert there == set(SONGS), 'SongExtras.hx enciende las 6 teclas en %s, y los datos son de %s' % (sorted(there), sorted(SONGS))
