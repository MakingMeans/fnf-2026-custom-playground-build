"""Importa cuatro canciones mas de FNF 2024 Copy-Paste (Psych 0.7.2h), elegidas por el usuario el 19/12/2026:
Su Vecindad, Blackened y Daisuki (carpeta mods/Zmemes) y Power Hour (mods/Main).

Uso:  python -I tools/ports/copy_paste_songs.py [cancion ...]     (por defecto, las cuatro)

Por cada una deja el chart con sus eventos (los del chart y los de events.json, sin repetir), el audio, el rotulo
(songcard.json: el del mod, "Torta de Jamon - Su Vecindad"...), los personajes (cp-*, con su atlas reempaquetado sin perdida),
el escenario (posiciones; los dibujos van en images/copy-paste/<escenario>/) y sus iconos. La semana es la de copy_paste.py.
Lo que hacian sus scripts, en source/states/stages: CopyPasteStage (lo comun), VecindadStage, TrialgroundsStage, SakuraStage
y BedroomPowerStage.

Cambios respecto al mod:
  - Solo la dificultad Hard, la que tenian sus semanas.
  - Fuera los eventos que en el mod no hacian nada (Camera Flash, con el script entero comentado).
  - El personaje del game over de Blackened solo traia `firstDeath`: aqui tambien deathLoop y deathConfirm (la misma imagen).
Es idempotente.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # tools/ports
from PIL import Image  # noqa: E402
from mods_root import mod_dir  # noqa: E402
import atlas_tools as at  # noqa: E402
import codename as cn  # noqa: E402
import copy_paste as cp  # noqa: E402
import texture_fit as tf  # noqa: E402

KEY = cp.KEY
dst = cp.dst
FONTS = os.path.join(cp.ROOT, 'assets', 'fonts')

# personaje del mod -> (nombre aqui, atlas aqui, icono aqui, carpeta)
CHARS = {
    'su-vecindad': {
        'Chavo': ('cp-chavo', 'chavo', 'chavo'), 'ChavoQ': ('cp-chavo-quico', 'chavo', 'quico'),
        'Chavo2': ('cp-chavo-pov', 'chavo-pov', 'chavo'), 'Quico': ('cp-quico', 'quico', 'quico'),
        'bf-luigi': ('cp-bf-vecindad', 'bf-vecindad', 'bf-vecindad'), 'bf-asustado': ('cp-bf-scared', 'bf-scared', 'bf-vecindad'),
        'ChavoToma': ('cp-chavo-hit', 'chavo-hit', 'chavo'), 'QuicoMami': ('cp-quico-hit', 'quico-hit', 'quico'),
        'QuicoDown': ('cp-quico-down', 'quico-down', 'quico'),
    },
    'blackened': {
        'ito': ('cp-shuichi', 'shuichi', 'shuichi'), 'ito2': ('cp-shuichi-close', 'shuichi-close', 'rebuttal'),
        'kokichi': ('cp-kokichi', 'kokichi', 'kokichi'), 'kokichi2': ('cp-kokichi-close', 'kokichi-close', 'rebuttal'),
        'monokuma': ('cp-monokuma', 'monokuma', 'monokuma'), 'nagito': ('cp-nagito', 'nagito', 'nagito'),
        'mewhenclairdelune': ('cp-shuichi-dead', 'shuichi-dead', 'shuichi'),
    },
    'daisuki': {
        'bf_post': ('cp-bf-post', 'bf-post', 'bf-post'), 'gfpost': ('cp-gf-post', 'gf-post', 'gf-post'), 'gf': ('cp-gf', 'gf', 'gf'),
    },
    'power-hour': {
        'shitstain powerhour': ('cp-sleeper', 'sleeper', 'sleeper'), 'shitstain sleepy': ('cp-sleeper-tired', 'sleeper-tired', 'sleeper'),
        'shitstain end': ('cp-sleeper-end', 'sleeper-tired', 'sleeper'),
        'shitstain dead normal': ('cp-sleeper-dead', 'sleeper-dead', 'sleeper'),
        'big boyle': ('cp-boyle', 'boyle', 'boyle'), 'big cocaine': ('cp-boyle-crack', 'boyle-crack', 'boyle'),
        'big goyle': ('cp-goyle', 'goyle', 'boyle'),
    },
}
ICONS = {'chavo': 'Zmemes/chavo', 'quico': 'Zmemes/icon-quico', 'bf-vecindad': 'Zmemes/icon-bf_luigi', 'shuichi': 'Zmemes/icon-drshuichi',
         'rebuttal': 'Zmemes/icon-drgaypeople', 'kokichi': 'Zmemes/icon-drkokichi', 'monokuma': 'Zmemes/icon-drmonokuma',
         'nagito': 'Zmemes/icon-drnagito', 'bf-post': 'Zmemes/icon-pbf', 'gf-post': 'Zmemes/icon-pgf', 'sleeper': 'Main/icon-boof',
         'boyle': 'Main/icon-boyp-n-girk'}

SONGS = {
    'su-vecindad': dict(mod='Zmemes', title='Su Vecindad', banner='Torta de Jamon', stage='vecindad', here='cp-vecindad',
                        dead=None, icon='cp-chavo', color=[232, 150, 60]),
    'blackened': dict(mod='Zmemes', title='Blackened', banner='Imposter SUS', stage='trialgrounds', here='cp-trialgrounds',
                      dead='cp-shuichi-dead', icon='cp-kokichi', color=[204, 58, 243]),
    'power-hour': dict(mod='Main', title='Power Hour', banner='Time to Sleep', stage='bedroom-power', here='cp-bedroom',
                       dead='cp-sleeper-dead', icon='cp-boyle', color=[126, 53, 255]),
    'daisuki': dict(mod='Zmemes', title='Daisuki', banner='The End', stage='sakura', here='cp-sakura', dead=None, icon='cp-gf-post',
                    color=[255, 120, 160]),
}
# dibujos sueltos de cada escenario: (imagen del mod, nombre aqui); los que tienen .xml van con el
IMAGES = {
    'su-vecindad': [('chavobg/Vecindad', 'yard'), ('chavobg/VecindadPOV', 'yard-pov'), ('chavobg/Quico_Background', 'quico-bg'),
                    ('chavobg/GF', 'gf-bg')],
    'blackened': [('background', 'court'), ('backgroundpanic', 'court-panic'), ('backgroundrebuttal', 'court-rebuttal'),
                  ('light', 'light'), ('lightpanic', 'light-panic'), ('stand', 'stand'), ('eyecatchKo', 'eyecatch-kokichi'),
                  ('eyecatchSh', 'eyecatch-shuichi'), ('thumbnail', 'end'), ('bgcharacters/himiko', 'himiko'),
                  ('bgcharacters/tenko', 'tenko'), ('bgcharacters/kiibo', 'kiibo'), ('bgcharacters/kaito', 'kaito')],
    'daisuki': [('Sakura', 'forest'), ('sakuraoverlay', 'overlay')] + [('pereba%d' % i, 'words%d' % i) for i in range(1, 6)],
    'power-hour': [('bedroom/bedroom_backdrop', 'room'), ('bedroom/bed', 'bed'), ('bedroom/bedside_table', 'table'),
                   ('bedroom/lamp', 'lamp'), ('bedroom/the_cool_star_thing', 'stars'), ('healthBarNEW', 'healthbar')],
}


def src(*parts):
    return os.path.join(mod_dir('fnf-2024-copy-paste'), 'mods', *parts)


def write_characters(song, folder):
    done = {}
    for name, (here, atlas, icon) in CHARS[song].items():
        data = cn.read_json(src(folder, 'characters', name + '.json'))
        image = 'characters/copy-paste/' + atlas
        base = src(folder, 'images', *data['image'].split('/'))
        frames = {s['name'] for s in tf.read_sparrow(base + '.xml')}
        # fuera las animaciones sin fotogramas en el atlas (las de muerte que no trae)
        anims = [a for a in data['animations'] if any(f.startswith(a['name']) for f in frames)]
        if here == 'cp-shuichi-dead':
            anims += [dict(anims[0], anim=extra) for extra in ('deathLoop', 'deathConfirm')]
        if atlas not in done:
            keep = {a['name'] for other, spec in CHARS[song].items() if spec[1] == atlas
                    for a in cn.read_json(src(folder, 'characters', other + '.json'))['animations']}
            info = at.repack_sparrow(base + '.png', base + '.xml', dst('images', image + '.png'), dst('images', image + '.xml'), keep=sorted(keep))
            print(at.describe(here, info))
            done[atlas] = True
        if icon == 'gf':  # el de siempre
            cp.write_character(here, data, image, 'gf', animations=anims)
            continue
        mod, file = ICONS[icon].split('/')
        cn.copy_file(src(mod, 'images', 'icons', file + '.png'), dst('images', 'icons', 'icon-cp-%s.png' % icon))
        cp.write_character(here, data, image, 'cp-' + icon, animations=anims)


def write_stage(song, info):
    for image, name in IMAGES[song]:
        base = src(info['mod'], 'images', *image.split('/'))
        out = dst('images', KEY, info['here'][3:], name)
        if os.path.exists(base + '.xml'):
            print(at.describe(name, at.repack_sparrow(base + '.png', base + '.xml', out + '.png', out + '.xml')))
        else:
            Image.open(base + '.png').convert('RGBA').save(out + '.png')
    stage = cn.read_json(src(info['mod'], 'stages', info['stage'] + '.json'))
    stage.update(directory='', isPixelStage=False, hide_girlfriend=False)
    for field in ('camera_boyfriend', 'camera_opponent', 'camera_girlfriend'):
        stage.setdefault(field, [0, 0])
    stage.setdefault('camera_speed', 1)
    cn.write_json(dst('stages', info['here'] + '.json'), stage)
    cn.add_to_list(os.path.join(cp.LISTS, 'data', 'stageList.txt'), info['here'])


def merged_events(song, chart_events, extra_events, animations):
    """Los eventos del chart y de events.json (el juego lanzaba los dos), sin repetir y con los nombres de aqui."""
    chars = {old: new[0] for old, new in CHARS[song].items()}
    times, seen = {}, set()
    for events in (extra_events, chart_events):
        for time, group in events:
            for name, v1, v2 in group:
                key = (round(time), name, v1, v2)
                if key in seen or name == 'Camera Flash':
                    continue
                seen.add(key)
                if name == 'Change Character':
                    v2 = chars[v2]
                elif name == 'Play Animation' and v1 not in animations:
                    continue
                times.setdefault(time, []).append([name, v1, v2])
    return [[time, times[time]] for time in sorted(times)]


def write_song(song, info):
    folder = src(info['mod'], 'data', song)
    chart = cn.read_json(os.path.join(folder, song + '-hard.json'))
    data = chart['song'] if isinstance(chart.get('song'), dict) else chart
    extra = cn.read_json(os.path.join(folder, 'events.json'))
    extra = extra['song'] if isinstance(extra.get('song'), dict) else extra
    animations = {a['anim'] for name in CHARS[song] for a in cn.read_json(src(info['mod'], 'characters', name + '.json'))['animations']}
    for section in data['notes']:
        for note in section['sectionNotes']:
            if len(note) > 3 and note[3] == 'normal':  # un tipo que no existe: era una nota corriente
                note[3] = ''
    names = {old: new[0] for old, new in CHARS[song].items()}
    for field in ('arrowSkin', 'splashSkin', 'player3', 'validScore'):
        data.pop(field, None)
    data.update(song=info['title'], stage=info['here'], player1=names[data['player1']], player2=names[data['player2']],
                gfVersion=names[data['gfVersion']], needsVoices=True, events=merged_events(song, data.get('events') or [], extra['events'], animations))
    if info['dead']:
        data['gameOverChar'] = info['dead']
    cn.write_json(dst('data', song, song + '-hard.json'), {'song': data})
    cn.write_json(dst('data', song, 'songcard.json'), {'subtitle': info['banner']})
    for track in ('Inst', 'Voices'):
        cn.convert_audio(src(info['mod'], 'songs', song, track + '.ogg'), os.path.join(cp.SONGS, song, track + '.ogg'))


def main():
    wanted = sys.argv[1:] or list(SONGS)
    for song in wanted:
        info = SONGS[song]
        write_characters(song, info['mod'])
        write_stage(song, info)
        write_song(song, info)
        print(info['title'], 'lista')
    cn.copy_file(src('Zmemes', 'fonts', 'goodbyeDespair.ttf'), os.path.join(FONTS, 'copypaste-despair.ttf'))
    cn.copy_file(src('Main', 'fonts', 'Andy.ttf'), os.path.join(FONTS, 'copypaste-andy.ttf'))
    cn.copy_file(src('Zmemes', 'sounds', 'horn.ogg'), dst('sounds', KEY, 'horn.ogg'))
    cn.copy_file(src('Main', 'sounds', 'fnf_loss_sfx.ogg'), dst('sounds', KEY, 'loss-power-hour.ogg'))  # el de Power Hour al morir
    cp.write_week()


if __name__ == '__main__':
    main()
