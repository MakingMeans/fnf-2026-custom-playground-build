"""Las notas de Markov del jugador en Epiphany (Lyrics) (30/12/2026, pedido por el usuario): las 248 de Epiphany, llevadas al chart de la letra.

    python tools/epiphany_markov.py [--ver]

Los dos charts no son iguales, asi que ninguna cae encima de otra nota: si en su carril hay una buena a menos de CLOSE ms que en el normal no estaba, va al
carril libre mas cercano; si no queda ninguno (los acordes del final), se quita. Matan igual que en la normal (`DDTOStage.setupMarkov`). Se puede repetir: primero
quita las que haya. Con `--ver`, solo dice lo que haria.
"""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = os.path.join(ROOT, 'assets', 'base_game', 'shared', 'data')
KIND = 'DDTO Markov'
CLOSE = 110  # ms: menos que esto no da tiempo a soltar una y dejar pasar la otra; dos semicorcheas de esta cancion son 114


def chart(name):
    path = os.path.join(DATA, name, name + '-hard.json')
    with open(path, encoding='utf-8') as f:
        text = f.read()
    return path, text, json.loads(text)


def mine(data):
    """Las del jugador (carriles 0 a 3): buenas y de Markov."""
    notes = [n for s in data['notes'] for n in s['sectionNotes'] if 0 <= n[1] < 4]
    marked = lambda n: len(n) > 3 and n[3] == KIND
    return [n for n in notes if not marked(n)], [n for n in notes if marked(n)]


def gap(ms, lane, notes):
    """Lo que hay hasta la nota mas cercana de ese carril, cola incluida."""
    return min((0 if n[0] <= ms <= n[0] + n[2] else min(abs(ms - n[0]), abs(ms - n[0] - n[2])) for n in notes if n[1] == lane), default=1e9)


def dump(data):
    return json.dumps(data, indent='\t', ensure_ascii=False)


def main():
    _, _, normal = chart('epiphany')
    path, text, lyrics = chart('epiphany-(lyrics)')
    assert dump(lyrics).split() == text.split(), 'el chart no sale igual al guardarlo'
    for section in lyrics['notes']:
        section['sectionNotes'] = [n for n in section['sectionNotes'] if not (0 <= n[1] < 4 and len(n) > 3 and n[3] == KIND)]
    theirs, marks = mine(normal)
    good, _ = mine(lyrics)
    seen, put, moved, lost = set(), [], 0, []
    for ms, lane, *_ in sorted(marks, key=lambda n: (n[0], n[1])):
        if (round(ms), lane) in seen:  # en el normal hay alguna repetida
            continue
        seen.add((round(ms), lane))
        if gap(ms, lane, good) < min(CLOSE, gap(ms, lane, theirs)):
            free = [k for k in range(4) if gap(ms, k, good) >= CLOSE and gap(ms, k, put) >= CLOSE and not any(n[1] == k and abs(n[0] - ms) < CLOSE for n in marks)]
            if not free:
                lost.append((round(ms), lane))
                continue
            lane = min(free, key=lambda k: (abs(k - lane), k))
            moved += 1
        put.append([ms, lane, 0, KIND])
    beat, start, starts = 60000 / lyrics['bpm'], 0, []
    for section in lyrics['notes']:
        starts.append(start)
        if section.get('changeBPM'):
            beat = 60000 / section['bpm']
        start += beat * section['sectionBeats']
    for n in put:
        at = max(i for i, s in enumerate(starts) if s <= n[0] + 1)
        lyrics['notes'][at]['sectionNotes'].append(n)
    for section in lyrics['notes']:
        section['sectionNotes'].sort(key=lambda n: n[0])
    print('en el normal', len(marks), '(distintas %d)' % len(seen), '| puestas', len(put), '| a otro carril', moved, '| quitadas', len(lost), lost)
    print('la mas cercana a una buena:', round(min(gap(n[0], n[1], good) for n in put)), 'ms; en el normal,', round(min(gap(n[0], n[1], theirs) for n in marks)))
    if '--ver' not in sys.argv:
        with open(path, 'w', encoding='utf-8', newline='\n') as f:
            f.write(dump(lyrics) + ('\n' if text.endswith('\n') else ''))


if __name__ == '__main__':
    main()
