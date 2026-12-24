"""Port de Mew4Mew (mod de NightmareVision, D:/fnf-mods/mew-mew): Cutie Mew Mew Magic, Mew 4 Mew y su Meaner Mix.

    python -B tools/ports/mew_mew.py

Convierte personajes, iconos, escenarios, sonidos, sombreadores, canciones y charts. Lo que hacian sus scripts .hx esta
reescrito en source/states/stages/Mew*.hx. Suki y la version Legacy no se portan.

Los charts:
 - El tercer carril de Cutie (datos 8-11, el de Maddie) no puede ir en el chart de Psych: va en data/<cancion>/maddie.json.
 - En Cutie el jugador pasa a tocar las flechas de Pink en dos tramos (su "cam transitions.hx" cambiaba quien controla cada
   campo): aqui esas notas cambian de lado en el chart, con el tipo "Mew Swap" para que cante quien toca.
 - El selector de personaje de Mew 4 Mew (elegir a Pink) no se porta: se juega siempre con Maddie.
"""
import json
import os
import shutil
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from mods_root import mod_dir  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
SHARED = os.path.join(ROOT, 'assets', 'base_game', 'shared')
SONGS = os.path.join(ROOT, 'assets', 'base_game', 'songs')
LISTS = os.path.join(ROOT, 'assets', 'shared')
SRC = os.path.join(mod_dir('mew-mew'), 'content', 'Mew-Mew')
FFMPEG = 'C:/Program Files/Krita (x64)/bin/ffmpeg.exe'

# id nuestro, carpeta del mod, escenario, titulo
SONG_LIST = [
    ('cutie-mew-mew-magic', 'Cutie-MewMew-Magic', 'mewCutie', 'Cutie Mew Mew Magic', 'mew-pinktes'),
    ('mew-4-mew', 'mew-4-mew', 'mewSchool', 'Mew 4 Mew', 'mew-pinktes'),
    ('mew-4-mew-(meaner-mix)', 'mew-4-mew-meaner', 'mewNight', 'Mew 4 Mew (Meaner Mix)', 'mew-pinktes'),
]
CHARACTERS = {'kris': 'mew-kris', 'mewmew': 'mew-mewmew', 'maddie': 'mew-maddie', 'pink': 'mew-pink',
              'Maddie CMMM': 'mew-maddie-cutie'}
ICONS = {'kris': 'mew-kris', 'maddie': 'mew-maddie', 'pinktes': 'mew-pinktes'}
STAGES = {'mewCutie': 'Cutie', 'mewSchool': 'Mew School', 'mewNight': 'School Night'}

STEP_CUTIE = 60000 / 180 / 4
# pasos: (desde, hasta, las del rival las toca el jugador)
SWAPS = [(512, 848, True), (848, 864, False), (1629, 1648, False), (1648, 1984, True), (1984, 2024, False)]


def load(path):
    with open(path, encoding='utf-8-sig') as f:
        return json.load(f)


def write_json(path, value):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write(json.dumps(value, indent='\t', ensure_ascii=False) + '\n')


def copy(src, *dst):
    path = os.path.join(SHARED, *dst)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    shutil.copyfile(os.path.join(SRC, *src.split('/')), path)


def add_to_list(list_file, entry):
    path = os.path.join(LISTS, *list_file.split('/'))
    with open(path, encoding='utf-8') as f:
        text = f.read()
    if entry not in text.split():
        with open(path, 'w', encoding='utf-8', newline='\n') as f:
            f.write(text.rstrip('\n') + '\n' + entry + '\n')


def port_characters():
    for src, name in CHARACTERS.items():
        data = load(os.path.join(SRC, 'data', 'characters', src + '.json'))
        image = data['image'].split('/')[-1]
        dst = 'mew-mew/' + name[len('mew-'):]
        for ext in ('.png', '.xml'):
            copy('images/characters/' + image + ext, 'images', 'characters', 'mew-mew', name[len('mew-'):] + ext)
        colour = data['healthbar_colour'] & 0xFFFFFF
        write_json(os.path.join(SHARED, 'characters', name + '.json'), {
            'animations': [{'anim': a['anim'], 'name': a['name'], 'fps': a['fps'], 'loop': a['loop'],
                            'indices': a.get('indices') or [], 'offsets': a['offsets']} for a in data['animations']],
            'image': 'characters/' + dst,
            'scale': data['scale'],
            'sing_duration': round(data['sing_duration'], 2),
            'healthicon': ICONS[data['healthicon']],
            'position': data['position'],
            'camera_position': data['camera_position'],
            'flip_x': data['flip_x'],
            'no_antialiasing': data['no_antialiasing'],
            'healthbar_colors': [colour >> 16, (colour >> 8) & 255, colour & 255],
            'vocals_file': '',
        })
        add_to_list('data/characterList.txt', name)
    for src, name in ICONS.items():
        copy('images/ui/icons/icon-%s.png' % src, 'images', 'icons', 'icon-%s.png' % name)


def port_art():
    for src, dst in (('Cutie Mew/floor', 'floor'), ('Cutie Mew/CheirL', 'chairLeft'), ('Cutie Mew/cheirR', 'chairRight'),
                     ('Cutie Mew/Overlay', 'overlay'), ('Mew School/School', 'school'), ('Mew School/School Night', 'schoolNight'),
                     ('ui/healthBar', 'healthBar'), ('ui/border/borderPink', 'borderPink'), ('ui/border/borderAlt', 'borderAlt'),
                     ('ui/menus/universal/arrow', 'arrow')):
        copy('images/%s.png' % src, 'images', 'mew-mew', dst + '.png')
    for stage, src in STAGES.items():
        data = load(os.path.join(SRC, 'data', 'stages', src, 'data.json'))
        data['directory'] = ''
        data['stageUI'] = 'normal'
        write_json(os.path.join(SHARED, 'stages', stage + '.json'), data)
        add_to_list('data/stageList.txt', stage)
    shutil.copyfile(os.path.join(SRC, 'fonts', 'Deltarune.ttf'), os.path.join(ROOT, 'assets', 'fonts', 'Deltarune.ttf'))
    for name, dst in (('blue', 'blue'), ('ChromaticAbberationShader', 'chromatic')):
        copy('shaders/%s.frag' % name, 'shaders', 'mew-%s.frag' % dst)


def port_sounds():
    for i in range(1, 14):
        out = os.path.join(SHARED, 'sounds', 'mew-mew', 'gameover_%d.ogg' % i)
        os.makedirs(os.path.dirname(out), exist_ok=True)
        subprocess.run([FFMPEG, '-y', '-v', 'error', '-i', os.path.join(SRC, 'sounds', 'gameoverLines', 'mew_gameover_%d.wav' % i),
                        '-ac', '2', '-c:a', 'vorbis', '-strict', '-2', '-q:a', '5', out], check=True)


def swap_at(time):
    step = (time + 5) / STEP_CUTIE
    for start, end, takes in SWAPS:
        if start <= step < end:
            return takes
    return None


def port_song(song, folder, stage):
    chart = load(os.path.join(SRC, 'songs', folder, 'data', 'hard.json'))['song']
    third, events = [], []
    player = opponent = swapped = 0
    for section in chart['notes']:
        notes = []
        for note in section['sectionNotes']:
            time, data, length = note[0], int(note[1]), note[2]
            kind = note[3] if len(note) > 3 and isinstance(note[3], str) else ''
            if data >= 8:
                third.append([round(time, 3), data % 4, round(length, 3)])
                continue
            takes = swap_at(time) if song == 'cutie-mew-mew-magic' else None
            if takes is not None:
                if data >= 4 and takes:
                    data, kind, swapped = data - 4, 'Mew Swap', swapped + 1
                elif data < 4:
                    data, kind = data + 4, 'Mew Swap'
            player += data < 4
            opponent += data >= 4
            notes.append([time, data, length] + ([kind] if kind else []))
        section['sectionNotes'] = notes
    for time, group in chart.get('events') or []:
        events.append([time, [[str(e[0]), str(e[1]) if len(e) > 1 else '', str(e[2]) if len(e) > 2 else ''] for e in group]])
    chart.update({'song': song, 'stage': stage, 'format': 'psych_v1_convert', 'events': events, 'gfVersion': 'gf',
                  'player1': CHARACTERS[chart['player1']], 'player2': CHARACTERS[chart['player2']],
                  'gameOverSound': 'fnf_loss_sfx'})
    for key in ('lanes', 'keys', 'arrowSkins', 'trackSwap'):
        chart.pop(key, None)
    out = os.path.join(SHARED, 'data', song)
    write_json(os.path.join(out, song + '.json'), chart)
    if third:
        third.sort()
        write_json(os.path.join(out, 'maddie.json'), third)
    audio = os.path.join(SONGS, song)
    os.makedirs(audio, exist_ok=True)
    for src, dst in (('Inst', 'Inst'), ('Voices-player', 'Voices-Player'), ('Voices-opp', 'Voices-Opponent')):
        shutil.copyfile(os.path.join(SRC, 'songs', folder, 'audio', src + '.ogg'), os.path.join(audio, dst + '.ogg'))
    print('%s: jugador %d, rival %d, tercer carril %d, cambiadas al jugador %d, eventos %d, velocidad %s, bpm %s'
          % (song, player, opponent, len(third), swapped, len(events), chart['speed'], chart['bpm']))


def port_week():
    path = os.path.join(SHARED, 'weeks', 'fp_mew_mew.json')
    write_json(path, {
        'songs': [[title, icon, [252, 109, 207]] for _, _, _, title, icon in SONG_LIST],
        'weekCharacters': ['', 'bf', 'gf'], 'weekBackground': 'stage', 'storyName': 'Mew4Mew', 'weekBefore': '',
        'weekName': 'Mew4Mew', 'startUnlocked': True, 'difficulties': '', 'hideStoryMode': True, 'hideFreeplay': False,
    })
    add_to_list_line('weeks/weekList.txt', 'fp_mew_mew')


def add_to_list_line(list_file, entry):
    path = os.path.join(LISTS, *list_file.split('/'))
    with open(path, encoding='utf-8') as f:
        lines = f.read().rstrip('\n').split('\n')
    if entry not in lines:
        with open(path, 'w', encoding='utf-8', newline='\n') as f:
            f.write('\n'.join(lines + [entry]) + '\n')


if __name__ == '__main__':
    port_characters()
    port_art()
    port_sounds()
    for song, folder, stage, _, _ in SONG_LIST:
        port_song(song, folder, stage)
    port_week()
