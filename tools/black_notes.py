"""Las flechas negras que se anaden a una cancion sin tocar su chart (25/12/2026, docs/specs/souls.md).

    python tools/black_notes.py [--ver]

Sale `assets/shared/data/black_notes.json`, {cancion: {"always": si sale siempre en el mapa, "notes": [[ms, carril], ...]}}. backend/BlackNotes las mete al
generar la cancion: en las de W3X siempre (`always`) y en las seis de las almas solo jugando SOUL. Una negra va a tiempo, en la voz del jugador, y se puede
tocar: o en un hueco, o de acorde con una nota suelta, en un carril que lleve un rato libre. Nunca cerca de una nota mala, un bloque, una palmada ni una
seccion de alma o de dibujo.
"""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = os.path.join(ROOT, 'assets', 'shared', 'data')
#: cancion: (cuantas, si sale siempre). World of Chaos lleva pocas: pide combo completo.
SONGS = {
    'so-sorry': (24, True), 'mew-4-mew': (20, True), 'mew-4-mew-(meaner-mix)': (24, True), 'world-of-chaos': (10, True), 'future-sound': (24, True),
    'found-you': (22, False), 'your-demise': (22, False), 'tetoris': (36, False), 'fatality': (36, False), 'scarlet': (18, False),
    'let-there-be-light': (40, False),
}
FREE = 260     # ms sin ninguna nota para ir en un hueco
CHORD = 170    # ms sin otras notas para ir de acorde
PLAIN = ('', 'No Animation')  # tipos que se tocan como una nota normal
TIGHT = {'scarlet': (260, 90, 185), 'your-demise': (230, 110, 230)}  # sin huecos: las mismas tres medidas, mas justas (en Scarlet, a corchea: 187 ms)
LANE = 330     # ms sin notas en su propio carril


def load(name):
    return json.load(open(os.path.join(DATA, name), encoding='utf-8'))


def chart(song):
    """Las notas del jugador (ms, carril, largo, tipo) y los cambios de compas (ms, BPM)."""
    base = os.path.join(ROOT, 'assets', 'base_game', 'shared', 'data', song)
    path = os.path.join(base, song + '-hard.json')
    data = json.load(open(path if os.path.exists(path) else os.path.join(base, song + '.json'), encoding='utf-8'))
    if isinstance(data.get('song'), dict):
        data = data['song']
    new = str(data.get('format', '')).startswith('psych_v1')
    notes, now, tempo = set(), 0.0, [(0.0, float(data['bpm']))]
    for section in data['notes']:
        if section.get('changeBPM') and section.get('bpm'):
            tempo.append((now, float(section['bpm'])))
        for note in section['sectionNotes']:
            lane = int(note[1])
            if 0 <= lane < 8 and (lane < 4) == (True if new else section['mustHitSection']):
                notes.add((round(float(note[0]), 3), lane % 4, float(note[2] or 0), str(note[3]) if len(note) > 3 and note[3] else ''))
        count = float(section.get('sectionBeats') or (section.get('lengthInSteps') or 16) / 4)
        now += count * 60000 / tempo[-1][1]
    return sorted(notes), tempo


def forbidden(song):
    """Tramos (de, a) donde no va ninguna."""
    extra = load('song_extras.json').get(song, {})
    out = [(t - 420, t + 420) for t, _ in extra.get('traps', [])] + [(t - 400, t + 400) for t in extra.get('claps', []) + extra.get('breaks', [])]
    out += [(part[0] - 1500, part[1] + 1500) for key in ('soul', 'sketch') for part in extra.get(key, [])]
    out += [(b['time'] - 420, b['time'] + 420) for b in load('song_blocks.json').get(song, [])]
    moved = load('six_keys.json').get(song)
    if moved:
        out.append((moved['from'] - 1200, moved['from'] + 1500))  # el cambio a 6 teclas
    return out


def candidates(song):
    """Donde cabe una: de acorde con una nota suelta, o en un hueco. El ritmo del hueco sale de las dos notas que lo rodean, no del compas del chart (hay
    charts desplazados): cae en la media negra mas cercana al centro."""
    notes, tempo = chart(song)
    free, chord, own = TIGHT.get(song, (FREE, CHORD, LANE))
    closed = forbidden(song)
    first, last = notes[0][0], notes[-1][0]
    times = sorted({n[0] for n in notes})
    spots = [(t, True) for t in times]
    for a, b in zip(times, times[1:]):
        half = 30000 / [bpm for at, bpm in tempo if at <= a + 1][-1]
        parts = round((b - a) / half)
        if b - a >= 2 * free and b - a < 2800 and parts > 1 and abs(b - a - parts * half) < 20:
            spots.append((a + (parts // 2) * (b - a) / parts, False))
    found = []
    for t, on in sorted(spots):
        if t < first + 4000 or t > last or any(a <= t <= b for a, b in closed):
            continue
        near = [n for n in notes if t - 4000 < n[0] < t + 1400]
        at = [n for n in near if on and abs(n[0] - t) < 12]
        room = chord if on else free
        if len(at) > 1 or (on and at[0][3] not in PLAIN) or any(n not in at and abs(n[0] - t) < (room if n[3] in PLAIN else CHORD + 90) for n in near):
            continue
        if any(n[0] < t - 1 and n[0] + n[2] > t - 1 for n in near):
            continue  # hay una larga sujeta
        lanes = [lane for lane in range(4) if not any(n[1] == lane and n[0] < t + own and n[0] + n[2] > t - own for n in near)]
        if lanes:
            found.append((t, lanes, on))
    return found


def choose(song, count):
    found = candidates(song)
    assert len(found) >= count, (song, len(found))
    step = (found[-1][0] - found[0][0]) / count
    out, used = [], [0, 0, 0, 0]
    for i in range(count):
        a = found[0][0] + i * step
        room = [c for c in found if a <= c[0] < a + step and (not out or c[0] - out[-1][0] > 700)]
        if not room:
            continue
        gaps = [c for c in room if not c[2]]
        when, lanes, _ = (gaps if gaps and i % 3 else room)[len(gaps if gaps and i % 3 else room) // 2]
        lanes = [lane for lane in lanes if not out or lane != out[-1][1]] or lanes
        lane = min(lanes, key=lambda x: (used[x], (x + i) % 4))
        used[lane] += 1
        out.append([round(when, 3), lane])
    left = [c for c in found if all(abs(c[0] - o[0]) > 1100 for o in out)]
    while len(out) < count and left:  # las que faltan (tramos en los que no canta), repartidas por donde haya sitio
        when, lanes, _ = max(left, key=lambda c: min(abs(c[0] - o[0]) for o in out))
        lane = min(lanes, key=lambda x: used[x])
        used[lane] += 1
        out.append([round(when, 3), lane])
        left = [c for c in left if abs(c[0] - when) > 1100]
    return sorted(out), used


if __name__ == '__main__':
    data = {}
    for song, (count, always) in SONGS.items():
        notes, used = choose(song, count)
        data[song] = {'always': always, 'notes': notes}
        print('%-24s %2d negras, %s por carril, de %.0f a %.0f s' % (song, len(notes), used, notes[0][0] / 1000, notes[-1][0] / 1000))
    if '--ver' not in sys.argv:
        with open(os.path.join(DATA, 'black_notes.json'), 'w', encoding='utf-8', newline='\n') as f:
            f.write('{\n' + ',\n'.join('\t%s: {\n\t\t"always": %s,\n\t\t"notes": %s\n\t}' % (json.dumps(s), json.dumps(d['always']), json.dumps(d['notes'], separators=(',', ':')))
                                       for s, d in data.items()) + '\n}\n')
