"""Importa canciones de *Pibby: Apocalypse* (carpeta de mod de Psych Engine 0.7, todo en Lua a la vista).

Uso:  python tools/ports/pibby.py [carpeta del mod]   (por defecto <MODS>/pibby-apocalypse)

Canciones: Suffering Siblings (escenario `lab`), No Hero Remix (`lab-nh`) y Suffering Siblings V3 (`lab5`). Toda la logica de sus Lua (scripts/ globales, data/<cancion>/,
custom_events/, custom_notetypes/ y stages/lab.lua) la hace PibbyStage.hx. Este script deja:
  assets/base_game/shared/data/<cancion>/<cancion>-hard.json   el chart (psych_legacy: Psych 1.0 lo convierte al cargar)
      con los eventos de su events.json juntos (repetidos incluidos: el mod los disparaba dos veces)
  assets/base_game/songs/<cancion>/Inst.ogg y Voices.ogg
  assets/base_game/shared/characters/pibby-*.json, images/characters/pibby/* (reempaquetados sin perdida)
  assets/base_game/shared/images/pibby/...   escenario, flechas, chispazos, barra de iconos, cuenta atras, iconos
  assets/base_game/shared/shaders/pibby-*.frag  (NewGlitch2, Glitchyb, vcr y blur del mod, tal cual)
  assets/base_game/shared/stages/pibby-lab*.json, weeks/fp_pibby.json
Eventos propios renombrados con "Pibby " delante; los que en el mod no tenian script (no hacian nada) se quitan.
Es idempotente.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # tools/ports
from mods_root import mod_dir  # noqa: E402
import codename as cn  # noqa: E402
import atlas_tools as at  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = sys.argv[1] if len(sys.argv) > 1 else mod_dir('pibby-apocalypse')
SHARED = os.path.join(ROOT, 'assets', 'base_game', 'shared')
SONGS_DIR = os.path.join(ROOT, 'assets', 'base_game', 'songs')
LISTS = os.path.join(ROOT, 'assets', 'shared')

CHARS = {
    'newbf': 'pibby-bf',
    'finn-R': 'pibby-finn',
    'pibby': 'pibby-pibby',
    'pibby_angy': 'pibby-pibby-angy',
    'pibby_intro': 'pibby-pibby-intro',
    'bf_intro': 'pibby-bf-intro',
    'deathscreen': 'pibby-deathscreen',
    'finn-slash': 'pibby-finn-slash',
    'finn-sword': 'pibby-finn-sword',
    'finn-hurting': 'pibby-finn-hurting',
    'bfsword': 'pibby-bf-sword',
    # No Hero Remix ('bf' es el BF de siempre: el mod no lo trae y Psych usaba el suyo)
    'falsefinn': 'pibby-falsefinn',
    'noherofinn': 'pibby-noherofinn',
    'badfinn': 'pibby-badfinn',
    'assbf': 'pibby-assbf',
    'assbfdead': 'pibby-assbf-dead',
    # Suffering Siblings V3
    'bfscared': 'pibby-bf-scared',
}
# icono del mod -> el nuestro (icons/icon-<nuestro>.png)
ICONS = {'bf': 'pibby-bf', 'finn': 'pibby-finn', 'icon-pibby': 'pibby-pibby', 'pibby': 'pibby-pibby',
         'finn-black': 'pibby-finn-black', 'finnbad': 'pibby-finnbad'}
ICON_FILES = {'pibby-bf': 'icon-bf', 'pibby-finn': 'icon-finn', 'pibby-pibby': 'icon-pibby',
              'pibby-finn-black': 'icon-finn-black', 'pibby-finnbad': 'icon-finnbad'}
SONGS = [
    # (titulo, carpeta del mod, escenario del mod, el nuestro, icono de Freeplay, color)
    ('Suffering Siblings', 'Suffering-Siblings', 'lab', 'pibby-lab', 'pibby-finn', [168, 160, 179]),
    ('No Hero Remix', 'No-Hero-Remix', 'lab-nh', 'pibby-lab-nh', 'pibby-finn-black', [49, 176, 209]),
    ('Suffering Siblings V3', 'Suffering-Siblings-V3', 'lab5', 'pibby-lab5', 'pibby-finn', [168, 160, 179]),
]
STAGE_IMAGES = {'lab': ('bg', 'dark', 'light', 'bulb'), 'lab-nh': ('bgnoherofull', 'place'), 'lab5': ()}
# Suffering Siblings V3: el laboratorio (stages/lab5.lua), las luces de badapplelol, los recuerdos (FLASHBACKS.lua), el rojo
# de las espadas (effect.lua), las sombras (test shoot.lua) y el correo del principio (scorefont.lua). "sword/dont miss"
# es un pixel vacio en el mod: no se copia.
V3_IMAGES = (['ss/bg', 'ss/dark', 'ss/light', 'ss/bulb', 'lights', 'sword/redeffect', 'sword/head', 'ss/blacklightdark',
              'ss/blacklightdarkopp', 'ss/blacklightdarkbf', 'ss/blackkk', 'ss/mails']
             + ['ss/flashback/f%d' % i for i in range(1, 20)])
RENAME_EVENTS = {'Ansfoxy': 'Pibby Ansfoxy', 'Cinema': 'Pibby Cinema',
                 # No Hero Remix
                 'Cam Boom Speed': 'Pibby Cam Boom Speed', 'badapplelol': 'Pibby badapplelol',
                 'Cinematics (UnderLap)': 'Pibby UnderLap', 'Flash Camera': 'Pibby Flash Camera',
                 'Cinematics': 'Pibby Cinematics', 'CamaraZoom': 'Pibby CamaraZoom', 'CamaraZoom1': 'Pibby CamaraZoom1',
                 # Suffering Siblings V3
                 'chat': 'Pibby chat', 'Flashing Camera': 'Pibby Flashing Camera', "Bitto's zoom event": 'Pibby Bitto Zoom',
                 'Set Cam Zoom': 'Pibby Set Cam Zoom', 'Better Cinematics': 'Pibby Better Cinematics',
                 'WhiteFlash': 'Pibby WhiteFlash', 'BlackFlash': 'Pibby BlackFlash'}
# sin script en el mod (Psych 0.7 no los conoce): no hacian nada
DROP_EVENTS = {'noHeroEvents', 'setChrom', 'setDefaultCameraZoom', 'Blammed Lights', 'IconChange', 'newIconVisible',
               'Bopping_Beats', ''}
SHADERS = ('NewGlitch2', 'Glitchyb', 'vcr', 'blur', 'GreenReplacementShader')
report = []


def src(*parts):
    return os.path.join(SRC, *parts)


def dst(*parts):
    return os.path.join(SHARED, *parts)


def shared_images():
    """Personajes del mod que usan la misma imagen (assbf y assbfdead): un solo atlas con las animaciones de todos."""
    groups = {}
    for mod_name in CHARS:
        data = cn.read_json(src('characters', mod_name + '.json'))
        groups.setdefault(data['image'], []).append((mod_name, data))
    return groups


def write_character(mod_name, groups, done):
    data = cn.read_json(src('characters', mod_name + '.json'))
    out = CHARS[mod_name]
    image = data['image']
    owners = groups[image]
    key = 'characters/pibby/' + CHARS[owners[0][0]]
    if key not in done:
        keep = sorted({a['name'] for _, d in owners for a in d['animations']})
        info = at.repack_sparrow(src('images', image + '.png'), src('images', image + '.xml'),
                                 dst('images', key + '.png'), dst('images', key + '.xml'), keep=keep)
        report.append(at.describe(out, info))
        done.add(key)
    data['image'] = key
    data['healthicon'] = ICONS.get(data['healthicon'], data['healthicon'])
    data.setdefault('vocals_file', '')
    cn.write_json(dst('characters', out + '.json'), data)
    cn.add_to_list(os.path.join(LISTS, 'data', 'characterList.txt'), out)


# Jake.lua de cada cancion: sus desplazamientos a mano (idle, izquierda, abajo, arriba, derecha) y sus fps
JAKES = {
    'pibby-jake': ([-14, -48], [137, 3], [15, -131], [114, 306], [25, 45], 20, 24),  # Suffering Siblings
    'pibby-jake-v3': ([-114, -48], [57, 3], [-95, -131], [14, 316], [-75, 40], 16, 19),  # V3
}


def write_death_pibby():
    """La Pibby que llora en el game over de Suffering Siblings (PibbyGameOver.hx): en la carpeta del mod viene suelta, sin usar."""
    key = 'characters/pibby/pibby-death'
    info = at.repack_sparrow(src('images', 'characters', 'Pibby_Death.png'), src('images', 'characters', 'Pibby_Death.xml'),
                             dst('images', key + '.png'), dst('images', key + '.xml'))
    report.append(at.describe('pibby-death', info))


def write_jake():
    """Jake: en el mod es un sprite de Lua (data/<cancion>/Jake.lua) con sus desplazamientos a mano y escala 2."""
    key = 'characters/pibby/pibby-jake'
    info = at.repack_sparrow(src('images', 'characters', 'Jake.png'), src('images', 'characters', 'Jake.xml'),
                             dst('images', key + '.png'), dst('images', key + '.xml'))
    report.append(at.describe('pibby-jake', info))
    for name, (idle, left, down, up, right, fps_idle, fps_sing) in JAKES.items():
        anims = []
        for anim, prefix, offs in (('idle', 'Idle', idle), ('singLEFT', 'Left', left), ('singDOWN', 'Down', down),
                                   ('singUP', 'Up', up), ('singRIGHT', 'Right', right)):
            # el reposo se repite: el Lua lo vuelve a poner cada fotograma si ha acabado
            anims.append({'anim': anim, 'name': prefix, 'fps': fps_idle if anim == 'idle' else fps_sing,
                          'loop': anim == 'idle', 'indices': [], 'offsets': offs})
        cn.write_json(dst('characters', name + '.json'), {
            'animations': anims, 'image': key, 'scale': 2, 'sing_duration': 9999, 'healthicon': 'pibby-finn',
            'position': [0, 0], 'camera_position': [0, 0], 'flip_x': False, 'no_antialiasing': False,
            'healthbar_colors': [255, 217, 67], 'vocals_file': '',
        })
        cn.add_to_list(os.path.join(LISTS, 'data', 'characterList.txt'), name)


def write_ui():
    for ours, theirs in ICON_FILES.items():
        cn.copy_file(src('images', 'icons', theirs + '.png'), dst('images', 'icons', 'icon-%s.png' % ours))
    for name in ('pibby', 'pibbylose', 'jake', 'jakelose'):  # add2Icon.lua
        cn.copy_file(src('images', 'icons', 'healthicon', name + '.png'), dst('images', 'pibby', 'healthicon', name + '.png'))
    # flechas propias (fixNotes.lua: sin colores de Psych), las de espada (Dodge Note) y las balas (Attack Note)
    for name, out in (('NOTE_assets', 'NOTE_assets'), ('SwordNOTE_assets', 'SwordNOTE_assets'),
                      ('opponentNote/butlet', 'butlet')):
        cn.copy_file(src('images', name + '.png'), dst('images', 'pibby', out + '.png'))
        cn.copy_xml(src('images', name + '.xml'), dst('images', 'pibby', out + '.xml'))
    # chispazos: NoteSplashes/noteSplashes.txt de Psych 0.7 (nombre, fps, y un desplazamiento por color y animacion)
    cn.copy_file(src('images', 'NoteSplashes', 'noteSplashes.png'), dst('images', 'pibby', 'noteSplashes.png'))
    cn.copy_xml(src('images', 'NoteSplashes', 'noteSplashes.xml'), dst('images', 'pibby', 'noteSplashes.xml'))
    lines = [l.strip() for l in open(src('images', 'NoteSplashes', 'noteSplashes.txt'), encoding='utf-8') if l.strip()]
    prefix = lines[0]
    fps = [int(v) for v in lines[1].split()]
    offsets = [[float(v) for v in l.split()] for l in lines[2:]]
    anims = {}
    for n in (1, 2):
        for i, color in enumerate(('purple', 'blue', 'green', 'red')):
            offs = offsets[(i + (n - 1) * 4) % len(offsets)]
            anims['%s%d' % (color, n)] = {'name': '%s%d' % (color, n), 'noteData': i + (n - 1) * 4, 'prefix': '%s %s %d' % (prefix, color, n),
                                         'indices': [], 'offsets': offs, 'fps': fps}
    cn.write_json(dst('images', 'pibby', 'noteSplashes.json'),
                  {'animations': anims, 'scale': 1, 'allowRGB': False, 'allowPixel': False, 'rgb': None})
    # HUD: la barra de iconos (healtbar.lua), la cuenta atras (couldown.lua) y el logo de la esquina
    for name, out in (('healthbar/iconbar', 'iconbar'), ('countdown', 'countdown')):
        info = at.repack_sparrow(src('images', name + '.png'), src('images', name + '.xml'),
                                 dst('images', 'pibby', out + '.png'), dst('images', 'pibby', out + '.xml'))
        report.append(at.describe('pibby/' + out, info))
    cn.copy_file(src('images', 'aslogo.png'), dst('images', 'pibby', 'aslogo.png'))
    # No Hero Remix: flechas Glitch (Glitch y GlitchAltSing), la barra de vida animada (healtbar.lua, se tine con
    # GreenReplacementShader) y la escena del principio (stages/lab-nh.lua)
    cn.copy_file(src('images', 'GlitchNOTE_assets.png'), dst('images', 'pibby', 'GlitchNOTE_assets.png'))
    cn.copy_xml(src('images', 'GlitchNOTE_assets.xml'), dst('images', 'pibby', 'GlitchNOTE_assets.xml'))
    for name, out in (('healthbar/healthbarShader', 'healthbarShader'), ('noherocutscenefirst', 'noherocutscenefirst')):
        info = at.repack_sparrow(src('images', name + '.png'), src('images', name + '.xml'),
                                 dst('images', 'pibby', out + '.png'), dst('images', 'pibby', out + '.xml'))
        report.append(at.describe('pibby/' + out, info))
    for name in V3_IMAGES:
        cn.copy_file(src('images', name + '.png'), dst('images', 'pibby', 'v3', os.path.basename(name).replace(' ', '-') + '.png'))
    for font in ('Finn.ttf', 'Thunderman.ttf', 'Gumball.ttf'):
        cn.copy_file(src('fonts', font), os.path.join(ROOT, 'assets', 'fonts', 'pibby-' + font.lower()))
    for name in ('1', '2', '3', 'go', 'glitchhit', 'slice'):
        cn.convert_audio(src('sounds', name + '.ogg'), dst('sounds', 'pibby', name + '.ogg'))
    for name in ('gameOver', 'gameOverEnd', 'gfrevival'):
        cn.convert_audio(src('music', name + '.ogg'), dst('music', 'pibby', name + '.ogg'))
    for name in SHADERS:
        out = name.lower().replace('shader', '')
        cn.copy_file(src('shaders', name + '.frag'), dst('shaders', 'pibby-%s.frag' % out))


# Sitios de los personajes que no son los del port sino los medidos en videos del juego original (24 y 28/12/2026)
STAGE_FIXES = {
    'pibby-lab': {'boyfriend': [1870, 650], 'girlfriend': [1790, 595], 'opponent': [890, 755]},
    'pibby-lab5': {'boyfriend': [2090, 650]},
}


def write_stages():
    for _, _, mod_stage, stage, _, _ in SONGS:
        for name in STAGE_IMAGES[mod_stage]:  # stages/<escenario>.lua
            cn.copy_file(src('images', 'stages', mod_stage, name + '.png'), dst('images', 'pibby', mod_stage, name + '.png'))
        data = cn.read_json(src('stages', mod_stage + '.json'))
        data.update(STAGE_FIXES.get(stage, {}))
        cn.write_json(dst('stages', stage + '.json'), {
            'directory': '', 'defaultZoom': data['defaultZoom'], 'isPixelStage': False, 'stageUI': 'normal',
            'boyfriend': data['boyfriend'], 'girlfriend': data['girlfriend'], 'opponent': data['opponent'],
            'hide_girlfriend': data.get('hide_girlfriend', False),
            'camera_boyfriend': data.get('camera_boyfriend', [0, 0]), 'camera_opponent': data.get('camera_opponent', [0, 0]),
            'camera_girlfriend': data.get('camera_girlfriend', [0, 0]), 'camera_speed': data.get('camera_speed', 1),
        })
        cn.add_to_list(os.path.join(LISTS, 'data', 'stageList.txt'), stage)


def convert_events(groups):
    out = []
    for group in groups:
        time, events = group[0], group[1]  # algunos traen basura detras (None, '')
        new = []
        for e in events:
            name, v1, v2 = e[0], e[1], e[2]
            if name in DROP_EVENTS:
                continue
            if name == 'Change Character':
                v2 = CHARS.get(v2, v2)
            new.append([RENAME_EVENTS.get(name, name), v1, v2])
        if new:
            out.append([time, new])
    return out


def write_song(title, folder, stage):
    song_id = folder.lower()
    chart = cn.read_json(src('data', folder, song_id + '.json'))
    song = chart['song']
    extra = cn.read_json(src('data', folder, 'events.json'))['song'].get('events', [])
    song['events'] = convert_events(song.get('events', []) + extra)
    song.update({
        'song': title,
        'stage': stage,
        'player1': CHARS[song['player1']],
        'player2': CHARS[song['player2']],
        'gfVersion': CHARS.get(song['gfVersion'], song['gfVersion']),
        'arrowSkin': 'pibby/NOTE_assets',
        'splashSkin': 'pibby/noteSplashes',
        'disableNoteRGB': True,
        'gameOverChar': CHARS[song['gameOverChar']],
        'gameOverSound': 'pibby/' + song['gameOverSound'],
        'gameOverLoop': 'pibby/gameOver',
        'gameOverEnd': 'pibby/' + song.get('gameOverEnd', 'gameOverEnd'),
    })
    cn.write_json(dst('data', song_id, song_id + '-hard.json'), chart)
    for name in ('Inst', 'Voices'):
        path = src('songs', folder, name + '.ogg')
        if not os.path.exists(path):
            path = src('songs', folder, name.lower() + '.ogg')
        cn.convert_audio(path, os.path.join(SONGS_DIR, song_id, name + '.ogg'))


def main():
    groups = shared_images()
    done = set()
    for mod_name in CHARS:
        write_character(mod_name, groups, done)
    write_death_pibby()
    write_jake()
    write_ui()
    write_stages()
    for title, folder, _, stage, _, _ in SONGS:
        write_song(title, folder, stage)
    cn.write_json(dst('weeks', 'fp_pibby.json'), {
        'songs': [[title, icon, color] for title, _, _, _, icon, color in SONGS],
        'weekCharacters': ['', 'bf', 'gf'], 'weekBackground': 'stage', 'weekBefore': '',
        'storyName': 'Pibby: Apocalypse', 'weekName': 'Pibby: Apocalypse', 'startUnlocked': True,
        'difficulties': '', 'hideStoryMode': True, 'hideFreeplay': False,
    })
    print('\n'.join(report))
    print('%d canciones. Falta registrar fp_pibby en weekList.txt (lo hace quien compila).' % len(SONGS))


if __name__ == '__main__':
    main()
