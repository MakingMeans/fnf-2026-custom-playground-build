"""Los charts de 4 teclas de las canciones de 5 y 6 (el usuario, 29/12/2026; el efecto del Heart Locket, source/backend/FourKeys.hx).

    python tools/four_keys.py [--ver]

El chart no se toca: sale `assets/shared/data/four_keys.json`. Por cancion, uno de los dos:
 - `add`: [[ms, carril], ...]. Las notas de la tecla del medio (ESPACIO), que en 4 teclas son una flecha mas. Carril -1: no se pone, porque en ese momento ya
   hay dos flechas a la vez.
 - `swap`: [[ms, carril del chart, carril nuevo], ...]. Las notas de los dos carriles de en medio de Rempalago («Extra Lane»).
Las cinco de `six_keys.json` tienen ya su chart de 4 debajo: solo hay que no pasarlas a 6 (`song_extras` no crea SixKeysExtra).

Nunca encima de otra: ni en el mismo carril a menos de GAP ms, ni dentro de una larga, ni un tercer dedo a la vez. Se comprueba al acabar.
"""
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import six_keys

ROOT = six_keys.ROOT
STAGES = os.path.join(ROOT, 'source', 'states', 'stages')
GAP = 110      # ms entre dos flechas del mismo carril, como poco
GOOD = 260     # a partir de aqui da igual cuanto mas lejos
TOGETHER = 30  # ms: a la vez
SONGS = ['violent', 'vivacious', 'execution-clap', 'fantasy-girl-01', 'future-sound', 'ievan-polkka', 'ievan-polkka-bf-mix']


def source(name):
    return open(os.path.join(STAGES, name), encoding='utf-8').read()


def number(text, name):
    value = re.search(r'%s(?::Float)? = ([^;]+);' % name, text).group(1)
    return float(eval(value))


def table(text, name):
    return json.loads(re.search(name + r':Array<[^=]+> = (\[.*?\]);', text, re.S).group(1).replace('\t', '').replace('\n', ''))


def shared(name):
    return json.load(open(os.path.join(ROOT, 'assets', 'shared', 'data', name), encoding='utf-8-sig'))


def center(song):
    """Los momentos de las notas de la tecla del medio, en el mismo orden que los da su escenario."""
    if song == 'execution-clap':
        text = source('ExecutionClapStage.hx')
        beat, offset = number(text, 'BEAT'), number(text, 'OFFSET')
        return [(bar[0] * 4 + half / 2) * beat + offset for bar in table(text, 'CLAPS') for half in bar[1:]]

    if song in ('violent', 'vivacious'):
        data = json.load(open(os.path.join(ROOT, 'assets', 'base_game', 'shared', 'data', song, song + '-hard.json'), encoding='utf-8'))
        data = data['song'] if isinstance(data.get('song'), dict) else data
        return sorted(float(e[0]) for e in data['events'] for inner in e[1] if inner[0] == 'VS SpaceBarNote')
    return shared('song_extras.json')[song]['leeks' if song.startswith('ievan') else 'claps']


def others(song):
    """Los bloques «!» y las flechas negras: tambien ocupan sitio."""
    out = [(t, lane, 0) for t, lane in six_keys.taken(song)]
    black = shared('black_notes.json').get(song)
    for note in black or []:
        out.append((float(note[0]), int(note[1]) % 4, float(note[2]) if len(note) > 2 else 0))
    return out


def room(busy, lane, start, end):
    """Los ms libres en ese carril alrededor de [start, end]; negativo, encima."""
    best = 9999
    for t, other, length in busy:
        if other == lane:
            best = min(best, start - (t + length) if t <= start else t - end)
    return best


def place(busy, start, length, last):
    """El carril para una nota que empieza en `start`, o -1."""
    now = [n for n in busy if n[0] - TOGETHER <= start <= n[0] + n[2] + TOGETHER]
    if len(now) >= 2:
        return -1
    best, choice = None, -1
    for lane in range(4):
        free = room(busy, lane, start, start + length)
        if free < GAP:
            continue
        score = min(free, GOOD)
        if now and (now[0][1] < 2) == (lane < 2):
            score -= 40  # con otra a la vez, mejor la otra mano
        if last and lane == last[-1]:
            score -= 60  # y no siempre la misma tecla
        elif last and lane == last[-2 % len(last)]:
            score -= 15
        score -= [0, 1, 1, 0][lane] * 0.5
        if best is None or score > best:
            best, choice = score, lane
    return choice


def notes_of(song, swap):
    out = []
    for t, lane, length, kind in six_keys.player(song):
        if swap and kind == 'Extra Lane':
            continue
        out.append((t, lane, length))
    return out


def build():
    data = {}
    for song in SONGS:
        busy = notes_of(song, False) + others(song)
        rows, last = [], []
        for t in center(song):
            lane = place(busy, t, 0, last)
            rows.append([round(t, 3), lane])
            if lane >= 0:
                busy.append((t, lane, 0))
                last.append(lane)
        data[song] = {'add': rows}
        report(song, [r[1] for r in rows])
    song = 'rempalago'
    extra = [n for n in six_keys.player(song) if n[3] == 'Extra Lane']
    busy = notes_of(song, True) + others(song)
    rows, last = [], []
    for t, lane, length, _ in extra:
        to = place(busy, t, length, last)
        rows.append([round(t, 3), lane, to])
        if to >= 0:
            busy.append((t, to, length))
            last.append(to)
    data[song] = {'swap': rows}
    report(song, [r[2] for r in rows])
    return data


def report(song, lanes):
    """Como ha quedado."""
    placed = [l for l in lanes if l >= 0]
    print('%-20s %3d notas del medio: %3d puestas (%s), %d fuera' % (song, len(lanes), len(placed), ' '.join(str(placed.count(l)) for l in range(4)), lanes.count(-1)))


def check(data):
    """Con el chart entero ya montado: ninguna nota nueva a menos de GAP de otra de su carril, ni dentro de una larga, ni tres a la vez."""
    bad = 0
    for song, entry in data.items():
        swap = 'swap' in entry
        old = notes_of(song, swap) + others(song)
        if swap:
            sizes = {(round(t, 3), lane): length for t, lane, length, kind in six_keys.player(song) if kind == 'Extra Lane'}
            new = [(t, to, sizes[(t, lane)]) for t, lane, to in entry['swap'] if to >= 0]
        else:
            new = [(t, lane, 0) for t, lane in entry['add'] if lane >= 0]
        for i, (t, lane, length) in enumerate(new):
            rest = old + new[:i] + new[i + 1:]
            if room(rest, lane, t, t + length) < GAP - 0.01:
                bad += 1
                print('  ENCIMA', song, t, lane)
            if sum(1 for n in rest if abs(n[0] - t) <= TOGETHER) >= 2:
                bad += 1
                print('  TRES A LA VEZ', song, t, lane)
    return bad


if __name__ == '__main__':
    data = build()
    assert check(data) == 0
    print('ninguna encima de otra')
    if '--ver' not in sys.argv:
        path = os.path.join(ROOT, 'assets', 'shared', 'data', 'four_keys.json')
        body = ',\n'.join('\t%s: {"%s": [\n%s\n\t]}' % (json.dumps(song), key, ',\n'.join(
            '\t\t' + ', '.join(json.dumps(row) for row in rows[i:i + 10]) for i in range(0, len(rows), 10)))
            for song, entry in data.items() for key, rows in entry.items())
        open(path, 'w', encoding='utf-8', newline='\n').write('{\n' + body + '\n}\n')
        json.load(open(path, encoding='utf-8'))
