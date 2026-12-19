"""Importa Markov de *Friday Night Funkin': Doki Doki Takeover BAD ENDING* (Psych Engine 0.5.1 modificado).

Uso:  python tools/ports/ddto_bad_ending.py [carpeta assets del mod]   (por defecto <MODS>/doki-doki-takeover-bad-ending/assets)

Manda lo que hay en disco (el build del 01/07/2022); la logica sale de su PlayState.hx de esa fecha (commit 15c19da de
Team-TBD-Studio/Doki-Doki-Takeover-BAD-ENDING, Apache 2.0). Deja:
  assets/base_game/shared/data/markov/markov-hard.json     chart de Psych 0.5 (Psych 1.0 lo convierte al cargarlo) con
                                                           los eventos dentro
  assets/base_game/songs/markov/Inst.ogg y Voices.ogg
  assets/base_game/shared/stages/be-markov.json
  assets/base_game/shared/images/badending/                fondos, ojos, vineta, flechas y chispazos
  assets/base_game/shared/images/badendingUI/              sus calificaciones y numeros (stageUI "badending")
  assets/base_game/shared/images/characters/badending/     BF triste, Yuri (cinco), GF (dos) y el BF de su game over
  assets/base_game/shared/characters/be-*.json, iconos icon-be-*.png
  assets/base_game/shared/weeks/fp_ddto_bad_ending.json
Eventos propios del mod (tres valores en el mod; Psych 1.0 tiene dos) renombrados con "BE " para BadEndingStage:
  Change Stagnant Stage, Character Visibility, Strumline Visibility, Screen in Darkness, Glitch Effect, Eye Popup,
  Change Camera Zoom, Add/Remove Vignette, remove darkScreen. El tercer valor va detras de una coma en el segundo.
Play Animation, Change Character, Add Camera Zoom y Change Scroll Speed son los de Psych. Es idempotente.
"""
import os
import sys
import xml.etree.ElementTree as ET

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # tools/ports
from mods_root import mod_dir  # noqa: E402
import codename as cn  # noqa: E402
import atlas_tools as at  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = sys.argv[1] if len(sys.argv) > 1 else mod_dir('doki-doki-takeover-bad-ending') + '/assets'
SHARED = os.path.join(ROOT, 'assets', 'base_game', 'shared')
SONGS_DIR = os.path.join(ROOT, 'assets', 'base_game', 'songs')
LISTS = os.path.join(ROOT, 'assets', 'shared')

CHARS = {
    'sadbf': 'be-bf-sad',
    'yuri-closet': 'be-yuri-closet',
    'yuri-closeup': 'be-yuri-closeup',
    'yuri-crazy': 'be-yuri-crazy',
    'yuri-gore': 'be-yuri-gore',
    'gf-realdoki': 'be-gf',
    'gf-markov': 'be-gf-markov',
    'gameover-bf-floormic': 'be-bf-dead',
}
ICONS = {'bfsad': 'be-bf-sad', 'yuri-closet': 'be-yuri-closet', 'yuri-crazy': 'be-yuri-crazy', 'gf': 'gf', 'bf': 'bf'}
CUSTOM_EVENTS = ('Change Stagnant Stage', 'Character Visibility', 'Strumline Visibility', 'Screen in Darkness',
                 'Glitch Effect', 'Eye Popup', 'Change Camera Zoom', 'Add/Remove Vignette', 'remove darkScreen')
report = []


def src(*parts):
    return os.path.join(SRC, *parts)


def dst(*parts):
    return os.path.join(SHARED, *parts)


def write_character(mod_name):
    data = cn.read_json(src('characters', mod_name + '.json'))
    out = CHARS[mod_name]
    image = data['image']
    keep = sorted({a['name'] for a in data['animations']})
    key = 'characters/badending/' + out
    info = at.repack_sparrow(src('shared', 'images', image + '.png'), src('shared', 'images', image + '.xml'),
                             dst('images', key + '.png'), dst('images', key + '.xml'), keep=keep, compress_level=6)
    report.append(at.describe(out, info))
    for k in ('gameover_Character', 'death_Sound'):
        data.pop(k, None)
    data['image'] = key
    data['healthicon'] = ICONS.get(data['healthicon'], data['healthicon'])
    data.setdefault('vocals_file', '')
    cn.write_json(dst('characters', out + '.json'), data)
    cn.add_to_list(os.path.join(LISTS, 'data', 'characterList.txt'), out)


def write_icons():
    for mod_name, out in ICONS.items():
        if mod_name == out:
            continue
        cn.copy_file(src('images', 'icons', 'icon-%s.png' % mod_name), dst('images', 'icons', 'icon-%s.png' % out))


def repack(rel_src, rel_dst):
    info = at.repack_sparrow(src(*rel_src.split('/')) + '.png', src(*rel_src.split('/')) + '.xml',
                             dst('images', *rel_dst.split('/')) + '.png', dst('images', *rel_dst.split('/')) + '.xml',
                             compress_level=6)
    report.append(at.describe(rel_dst, info))


def write_stage():
    # case 'markov' de su PlayState: cielo (Sky de Monika grande), la sala del vacio, el boceto, el papel y el armario
    for name in ('Sky', 'BG'):
        cn.copy_file(src('doki', 'images', 'bigmonika', name + '.png'), dst('images', 'badending', 'bigmonika', name + '.png'))
    cn.copy_file(src('doki', 'images', 'ClosetBG.png'), dst('images', 'badending', 'ClosetBG.png'))
    cn.copy_file(src('doki', 'images', 'vignette.png'), dst('images', 'badending', 'vignette.png'))
    for name in ('BGsketch', 'PaperBG', 'MarkovEyes'):
        repack('doki/images/' + name, 'badending/' + name)
    stage = cn.read_json(src('stages', 'markov.json'))
    cn.write_json(dst('stages', 'be-markov.json'), {
        'directory': '', 'defaultZoom': stage['defaultZoom'], 'isPixelStage': False, 'stageUI': 'badending',
        'boyfriend': stage['boyfriend'], 'girlfriend': stage['girlfriend'], 'opponent': stage['opponent'],
        'hide_girlfriend': False, 'camera_boyfriend': [0, 0], 'camera_opponent': [0, 0], 'camera_girlfriend': [0, 0],
        'camera_speed': 1,
    })
    cn.add_to_list(os.path.join(LISTS, 'data', 'stageList.txt'), 'be-markov')


def write_ui():
    # sus flechas (las rosas de DDTO de 2022) y chispazos de Psych 0.5 (dos por color, donde los pone Psych 1.0)
    cn.copy_file(src('images', 'NOTE_assets.png'), dst('images', 'badending', 'NOTE_assets.png'))
    cn.copy_xml(src('images', 'NOTE_assets.xml'), dst('images', 'badending', 'NOTE_assets.xml'))
    cn.copy_file(src('images', 'noteSplashes.png'), dst('images', 'badending', 'noteSplashes.png'))
    cn.copy_xml(src('images', 'noteSplashes.xml'), dst('images', 'badending', 'noteSplashes.xml'))
    anims = {}
    for i, color in enumerate(('purple', 'blue', 'green', 'red')):
        for n in (1, 2):
            anims['%s%d' % (color, n)] = {'name': '%s%d' % (color, n), 'noteData': i + (n - 1) * 4,
                                           'prefix': 'note splash %s %d' % (color, n), 'indices': [],
                                           'offsets': [0, 0], 'fps': [22, 26]}
    cn.write_json(dst('images', 'badending', 'noteSplashes.json'),
                  {'animations': anims, 'scale': 1, 'allowRGB': False, 'allowPixel': False, 'rgb': None})
    for name in ('sick', 'good', 'bad', 'shit', 'combo'):
        cn.copy_file(src('shared', 'images', name + '.png'), dst('images', 'badendingUI', name + '.png'))
    for i in range(10):
        cn.copy_file(src('images', 'num%d.png' % i), dst('images', 'badendingUI', 'num%d.png' % i))
    # game over: su musica y el sonido de BF (ddto_loss_sfx)
    for name in ('gameOver', 'gameOverEnd'):
        cn.convert_audio(src('shared', 'music', name + '.ogg'), dst('music', 'badending', name + '.ogg'))
    cn.convert_audio(find_sound('ddto_loss_sfx'), dst('sounds', 'badending', 'ddto_loss_sfx.ogg'))


def find_sound(name):
    for folder in (('shared', 'sounds'), ('sounds',), ('doki', 'sounds')):
        path = src(*folder, name + '.ogg')
        if os.path.exists(path):
            return path
    raise FileNotFoundError(name)


def convert_events(events):
    out = []
    for time, group in events:
        new = []
        for e in group:
            name, v1, v2 = e[0], e[1] if len(e) > 1 else '', e[2] if len(e) > 2 else ''
            v3 = e[3] if len(e) > 3 and e[3] is not None else ''
            if name == 'Change Character':
                v2 = CHARS.get(v2, v2)
            if name in CUSTOM_EVENTS:
                name = 'BE ' + name
                if v3 != '':
                    v2 = '%s,%s' % (v2, v3)
            new.append([name, '' if v1 is None else str(v1), '' if v2 is None else str(v2)])
        out.append([time, new])
    return out


def write_song():
    chart = cn.read_json(src('data', 'markov', 'markov-hard.json'))['song']
    events = cn.read_json(src('data', 'markov', 'events.json'))['song']['events']
    chart.update({
        'song': 'Markov',
        'stage': 'be-markov',
        'player1': CHARS[chart['player1']],
        'player2': CHARS[chart['player2']],
        'gfVersion': CHARS[chart['gfVersion']],
        'events': convert_events(chart.get('events', []) + events),
        'arrowSkin': 'badending/NOTE_assets',
        'splashSkin': 'badending/noteSplashes',
        'disableNoteRGB': True,
        'gameOverChar': 'be-bf-dead',
        'gameOverSound': 'badending/ddto_loss_sfx',
        'gameOverLoop': 'badending/gameOver',
        'gameOverEnd': 'badending/gameOverEnd',
    })
    chart.setdefault('offset', 0)
    cn.write_json(dst('data', 'markov', 'markov-hard.json'), {'song': chart})
    for name in ('Inst', 'Voices'):
        cn.convert_audio(src('songs', 'markov', name + '.ogg'), os.path.join(SONGS_DIR, 'markov', name + '.ogg'))


def main():
    for mod_name in CHARS:
        write_character(mod_name)
    write_icons()
    write_stage()
    write_ui()
    write_song()
    cn.write_json(dst('weeks', 'fp_ddto_bad_ending.json'), {
        'songs': [['Markov', 'be-yuri-crazy', [146, 113, 253]]], 'weekCharacters': ['', 'bf', 'gf'],
        'weekBackground': 'stage', 'weekBefore': '', 'storyName': 'Doki Doki Takeover: Bad Ending',
        'weekName': 'Doki Doki Takeover: Bad Ending', 'startUnlocked': True, 'difficulties': '',
        'hideStoryMode': True, 'hideFreeplay': False,
    })
    print('\n'.join(report))
    print('Markov. Falta registrar fp_ddto_bad_ending en weekList.txt (lo hace quien compila).')


if __name__ == '__main__':
    main()
