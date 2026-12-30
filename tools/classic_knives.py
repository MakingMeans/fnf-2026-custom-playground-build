"""Las notas de cuchillo de Night of Nights (Classic) (30/12/2026, pedido por el usuario: «usar un poco las notas de cuchillo»).

    python tools/classic_knives.py [--ver]

En las partes fuertes, una de cada ocho notas del jugador pasa a `Knife Note` en su chart, sin mover ni anadir ninguna: la que mejor cae en el compas de cada
grupo de ocho. Nunca una larga, un acorde ni una nota pegada a un reloj. Las partes fuertes salen del volumen de la cancion (LOUD). Se puede repetir: primero
quita las que hubiera. El chart se cambia renglon a renglon, sin tocar lo demas.
"""
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))).replace('\\', '/') + '/'
SONG = 'night-of-nights-(classic)'
CHART = ROOT + f'assets/base_game/shared/data/{SONG}/{SONG}-hard.json'
BEAT = 60000 / 260
#: segundos, medidos en el audio: lo que suena por encima de la media, de cuatro en cuatro compases
LOUD = [(9.2, 36.9), (72.0, 94.1), (114.5, 140.3), (145.8, 153.2), (167.9, 177.0)]
EACH = 8
KNIFE = 'Knife Note'


def notes(data):
    """Las notas del jugador: (ms, carril, largo, tipo), con el carril tal como va en el chart."""
    for section in data['notes']:
        for note in section['sectionNotes']:
            if note[1] >= 0 and (note[1] < 4) == bool(section['mustHitSection']):
                yield note[0], note[1], note[2], note[3] if len(note) > 3 else ''


def choose(data):
    every = sorted(notes(data))
    clocks = [n[0] for n in every if n[3] == 'Clock Note']
    out = []
    for a, b in LOUD:
        part = [n for n in every if a * 1000 <= n[0] < b * 1000 and n[3] != 'Clock Note']
        for i in range(0, len(part) - EACH + 1, EACH):
            fits = [n for n in part[i:i + EACH] if n[2] <= 0 and sum(1 for o in every if abs(o[0] - n[0]) < 2) == 1
                    and not any(abs(t - n[0]) < 900 for t in clocks) and (not out or n[0] - out[-1][0] > 700)]
            if fits:  # la mas cerca del principio de un compas, y si no, de un pulso
                out.append(min(fits, key=lambda n: (min(n[0] / BEAT % 4, 4 - n[0] / BEAT % 4) > 0.1, min(n[0] / BEAT % 1, 1 - n[0] / BEAT % 1) > 0.1, n[0])))
    return out


def main():
    with open(CHART, encoding='utf8', newline='') as f:
        text = f.read()
    end = '\r\n' if '\r\n' in text else '\n'
    text = re.sub(r',\s*"Knife Note"', '', text)
    data = json.loads(text)
    data = data['song'] if isinstance(data['song'], dict) else data
    chosen = choose(data)
    for when, lane, long, _ in chosen:
        found = re.findall(r'\[\s*%s,\s*%d,\s*%s\s*\]' % (re.escape(repr(when) if isinstance(when, float) else str(when)), lane, re.escape(str(long))), text)
        assert len(found) == 1, (when, lane, long, len(found))
        old = found[0]
        pad = re.search(r'\n(\s*)\S+\s*\]$', old).group(1)
        text = text.replace(old, re.sub(r'\s*\]$', '', old) + ',' + end + pad.replace('\r', '') + f'"{KNIFE}"' + old[re.search(r'\s*\]$', old).start():])
    json.loads(text)
    mine = sum(1 for n in notes(data))
    print(f'{len(chosen)} cuchillos de {mine} notas del jugador: ' + ', '.join('%.1f' % (n[0] / 1000) for n in chosen))
    if '--ver' not in sys.argv:
        with open(CHART, 'w', encoding='utf8', newline='') as f:
            f.write(text)


if __name__ == '__main__':
    main()
