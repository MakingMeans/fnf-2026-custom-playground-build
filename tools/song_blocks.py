"""Bloques «!» de cada cancion (20/12/2026, decision del usuario): escribe assets/shared/data/song_blocks.json.

Uso:  python tools/song_blocks.py

Cada bloque se pone por paso de la cancion (como los rayos de Let There Be Light o las partes de Red Terror) y este script
lo pasa a milisegundos con los cambios de BPM del chart, y le busca un carril del jugador sin notas cerca (+-250 ms) para que no
pise ninguna. PlayState los mete al cargar la cancion (addSongBlocks). Ver docs/specs/cards.md, "Bloques".
"""
import glob
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# cancion: [(paso, color)]
BLOCKS = {
    # Ursed: cuatro amarillos repartidos (cada uno, medio corazon)
    'ursed': [(352, 'yellow'), (640, 'yellow'), (928, 'yellow'), (1216, 'yellow')],
    # Red Terror: dos morados al empezar las partes en que mas se mueven las flechas (ola y balanceo; saltos)
    'red-terror': [(900, 'purple'), (2052, 'purple')],
    # Let There Be Light: tres cafes antes de los rayos mas dificiles (el primero tras la escena y los dos dobles)
    'let-there-be-light': [(1448, 'brown'), (2200, 'brown'), (2404, 'brown')],
    # Butcher Vanity (W3, 21/12/2026): tres morados en tres partes densas (a 34 s, 84 s y 126 s)
    'butcher-vanity': [(322, 'purple'), (795, 'purple'), (1193, 'purple')],
    # Space Girl (W3, 23/12/2026): tres morados en partes fuertes (38 s, 102 s y 135 s)
    'space-girl': [(608, 'purple'), (1632, 'purple'), (2160, 'purple')],
    # OJO: los verdes de Flintstone (W2) se pusieron a mano en song_blocks.json y este script los borraria si se ejecuta
}
LANE_ORDER = [1, 2, 0, 3]
GAP_MS = 250


def chart(song):
    files = [f for f in glob.glob(os.path.join(ROOT, 'assets', '**', 'data', song, song + '*.json'), recursive=True)
             if 'events' not in os.path.basename(f)]
    hard = [f for f in files if f.endswith('-hard.json')] or files
    with open(sorted(hard)[0], encoding='utf-8') as fh:
        data = json.load(fh)
    return data['song'] if isinstance(data.get('song'), dict) else data


def timing(song_data):
    """Lista de (paso_inicial, ms_inicial, ms_por_paso) con los cambios de BPM de las secciones."""
    bpm = song_data['bpm']
    out, step, ms = [], 0, 0.0
    for sec in song_data['notes']:
        if sec.get('changeBPM') and sec.get('bpm'):
            bpm = sec['bpm']
        steps = sec.get('sectionBeats', 4) * 4
        crochet = 60000 / bpm / 4
        out.append((step, ms, crochet))
        step += steps
        ms += steps * crochet
    return out


def step_ms(table, step):
    base = table[0]
    for row in table:
        if row[0] <= step:
            base = row
    return base[1] + (step - base[0]) * base[2]


def player_notes(song_data):
    v1 = song_data.get('format', '').startswith('psych_v1')
    notes = []
    for sec in song_data['notes']:
        for n in sec['sectionNotes']:
            lane = int(n[1])
            if lane < 0:
                continue
            mine = lane < 4 if v1 else (lane < 4) == bool(sec.get('mustHitSection', True))
            if mine:
                notes.append((float(n[0]), lane % 4, float(n[2] or 0)))
    return notes


def main():
    out = {}
    for song, blocks in BLOCKS.items():
        data = chart(song)
        table = timing(data)
        notes = player_notes(data)
        out[song] = []
        for step, color in blocks:
            ms = round(step_ms(table, step), 1)
            busy = {lane for t, lane, hold in notes if t - GAP_MS <= ms <= t + hold + GAP_MS}
            lane = next((l for l in LANE_ORDER if l not in busy), None)
            if lane is None:
                raise SystemExit(f'{song}: sin carril libre en el paso {step}')
            out[song].append({'time': ms, 'lane': lane, 'color': color})
            print(f'{song}: paso {step} -> {ms / 1000:.2f} s, carril {lane}, {color}')
    path = os.path.join(ROOT, 'assets', 'shared', 'data', 'song_blocks.json')
    with open(path, 'w', encoding='utf-8', newline='\n') as fh:
        json.dump(out, fh, indent='\t')
        fh.write('\n')
    print('escrito', os.path.relpath(path, ROOT))


if __name__ == '__main__':
    main()
