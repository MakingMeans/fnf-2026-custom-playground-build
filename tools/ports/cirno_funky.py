"""Importa Perfect Math de Cirno's Funky Rappin' (mod de Psych 0.6.2 compilado, carpeta cirno-funky) a este juego.

Uso:  python -I tools/ports/cirno_funky.py [carpeta del mod]     (por defecto <MODS>/cirno-funky)

Del mod, solo la cancion que pidio el usuario (19/12/2026), en dificil. Deja:
  assets/base_game/shared/data/perfect-math/perfect-math-hard.json   chart y eventos, tal cual
  assets/base_game/songs/perfect-math/Inst.ogg, Voices.ogg
  assets/base_game/shared/stages/pmath.json                     sitios del escenario
  assets/base_game/shared/images/cirno-funky/                   el aula, el autobus, la tormenta, flechas y chispazos
  assets/base_game/shared/images/characters/cirno-funky/        las tres Cirno, los dos BF y sus muertes, reempaquetados
  assets/base_game/shared/characters/cirno-*.json, bf-bus*.json, bf-pm3*.json e icons/icon-cirno.png
  assets/base_game/shared/sounds/cirno-funky/fnf_loss_sfx_explode.ogg
  assets/base_game/shared/weeks/fp_cirno_funky.json
El codigo del mod solo esta dentro de su exe: lo que hace el escenario y sus cuatro eventos se leyo desensamblandolo (sin
ejecutarlo) y esta en PerfectMathStage.hx.

Cambios respecto al mod:
  - De las tres dificultades, la dificil: "lunatic" es el mismo chart a 3,1 y sin barra de vida, y "baka" no lleva hielos.
  - Atlas reempaquetados sin perdida (venian en hojas de 8192x4096 casi vacias) y sin las animaciones "censor", que esta
    cancion no usa. La Cirno del autobus se dibuja a la mitad: va reducida a lo que se ve.
  - bf-pm3-death no tenia animacion de espera ni de reintentar: se queda en su ultimo fotograma.
Es idempotente.
"""
import os
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # tools/ports
from mods_root import mod_dir  # noqa: E402
import atlas_tools as at  # noqa: E402
import codename as cn  # noqa: E402
import texture_fit as tf  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ASSETS = os.path.join(sys.argv[1] if len(sys.argv) > 1 else mod_dir('cirno-funky'), 'assets')
SHARED = os.path.join(ROOT, 'assets', 'base_game', 'shared')
SONGS = os.path.join(ROOT, 'assets', 'base_game', 'songs')
LISTS = os.path.join(ROOT, 'assets', 'shared')
KEY = 'cirno-funky'
SONG = 'perfect-math'
MAX_ZOOM = 1.6  # el autobus y la tormenta van a 1,5, mas los golpes

# personaje del mod: (atlas de salida, animaciones que no se traen)
CHARACTERS = {
    'cirno-pm1': ('cirno-pm1', ()), 'cirno-bus': ('cirno-bus', ('-alt',)), 'cirno-pm3': ('cirno-pm3', ()),
    'bf-bus': ('bf-bus', ('scared', 'dodge', 'attack')), 'bf-bus-death': ('bf-bus-death', ()),
    'bf-pm3': ('bf-pm3', ()), 'bf-pm3-death': ('bf-pm3-death', ('idle',)),
}
IMAGES = {'phase1': ['addOverlay', 'farbg', 'frontbg', 'ground', 'middlebg', 'sign', 'sky'], 'phase2': ['bgScroll', 'bus'],
          'phase3': ['bgFog', 'bgIce', 'bgLightingBACK', 'bgScrollingIce', 'bgScrollingIceBACK']}


def src(*parts):
    return os.path.join(ASSETS, *parts)


def dst(*parts):
    path = os.path.join(SHARED, *parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    return path


def first_frame(xml):
    s = tf.read_sparrow(xml)[0]
    return float(s.get('frameWidth') or s['width']) / 2, float(s.get('frameHeight') or s['height']) / 2


def write_character(name, sheet, skip):
    data = cn.read_json(src('characters', name + '.json'))
    data['animations'] = [a for a in data['animations'] if not a['anim'].endswith(skip or ('\0',))]
    source = src('shared', 'images', data['image'])
    image = 'characters/%s/%s' % (KEY, sheet)
    png, xml = dst('images', image + '.png'), dst('images', image + '.xml')
    with tempfile.TemporaryDirectory() as tmp:
        tmp_png, tmp_xml = os.path.join(tmp, 'a.png'), os.path.join(tmp, 'a.xml')
        info = at.repack_sparrow(source + '.png', source + '.xml', tmp_png, tmp_xml,
                                 # el primer fotograma del atlas, aunque no se use: Psych mide con el al personaje (sitio y camara)
                                 keep=sorted({a['name'] for a in data['animations']} | {tf.read_sparrow(source + '.xml')[0]['name']}),
                                 compress_level=1)
        print(at.describe(name, info))
        half = first_frame(tmp_xml)
        scale = data['scale']
        fit = tf.fit_sparrow(tmp_png, tmp_xml, png, xml, tf.fit_factor(scale, MAX_ZOOM))
        if fit['factor'] < 1:
            print(tf.describe(name, fit))
            half_new = tuple(v / 2 for v in fit['first_frame_after'])
            for a in data['animations']:
                a['offsets'] = [round(v, 2) for v in tf.compensate_offset(a['offsets'], half, half_new, scale, fit['factor'])]
            data['scale'] = round(scale / fit['factor'], 6)
    if name == 'bf-bus-death':
        data['camera_position'] = [-284, -249]  # centrado en el hielo (el game over apunta a medio fotograma sin contar la escala)
    if name == 'bf-pm3-death':
        first = data['animations'][0]
        last = sum(1 for s in tf.read_sparrow(xml) if s['name'].startswith(first['name'])) - 1
        data['animations'] += [dict(first, anim=anim, indices=[last]) for anim in ('deathLoop', 'deathConfirm')]
    data.update(image=image, vocals_file='')
    cn.write_json(dst('characters', name + '.json'), data)
    cn.add_to_list(os.path.join(LISTS, 'data', 'characterList.txt'), name)


def write_art():
    for phase, names in IMAGES.items():
        for name in names:
            cn.copy_file(src('cirno', 'images', 'pmath', phase, name + '.png'), dst('images', KEY, name + '.png'))
    desks = src('cirno', 'images', 'pmath', 'phase1', 'desks')
    print(at.describe('desks', at.repack_sparrow(desks + '.png', desks + '.xml', dst('images', KEY, 'desks.png'),
                                                 dst('images', KEY, 'desks.xml'))))
    for name in ('NOTE_assets', 'HURTNOTE_assets', 'noteSplashes'):
        cn.copy_file(src('shared', 'images', name + '.png'), dst('images', KEY, name + '.png'))
        cn.copy_xml(src('shared', 'images', name + '.xml'), dst('images', KEY, name + '.xml'))
    # chispazos de Psych 0.6: dos por color, donde los pone Psych 1.0
    anims = {}
    for i, color in enumerate(('purple', 'blue', 'green', 'red')):
        for n in (1, 2):
            anims['%s%d' % (color, n)] = {'name': '%s%d' % (color, n), 'noteData': i + (n - 1) * 4, 'prefix': 'note splash %s %d' % (color, n),
                                          'indices': [], 'offsets': [0, 0], 'fps': [22, 26]}
    cn.write_json(dst('images', KEY, 'noteSplashes.json'),
                  {'animations': anims, 'scale': 1, 'allowRGB': False, 'allowPixel': False, 'rgb': None})
    cn.copy_file(src('images', 'icons', 'icon-cirno.png'), dst('images', 'icons', 'icon-cirno.png'))
    cn.convert_audio(src('shared', 'sounds', 'fnf_loss_sfx_explode.ogg'), dst('sounds', KEY, 'fnf_loss_sfx_explode.ogg'))


def write_song():
    chart = cn.read_json(src('data', SONG, SONG + '-hard.json'))
    # BF no se ve hasta el autobus: entra ya con el suyo
    chart['song'].update(player1='bf-bus', arrowSkin=KEY + '/NOTE_assets', splashSkin=KEY + '/noteSplashes', disableNoteRGB=True)
    cn.write_json(dst('data', SONG, SONG + '-hard.json'), chart)
    for audio in ('Inst', 'Voices'):
        cn.convert_audio(src('songs', SONG, audio + '.ogg'), os.path.join(SONGS, SONG, audio + '.ogg'))
    stage = cn.read_json(src('stages', 'pmath.json'))
    stage['directory'] = ''
    cn.write_json(dst('stages', 'pmath.json'), stage)
    cn.add_to_list(os.path.join(LISTS, 'data', 'stageList.txt'), 'pmath')
    cn.write_json(dst('weeks', 'fp_cirno_funky.json'), {
        'songs': [['Perfect Math', 'cirno', [0, 195, 215]]], 'weekCharacters': ['', 'bf', 'gf'], 'weekBackground': 'stage',
        'storyName': "Cirno's Perfect Math Class", 'weekBefore': '', 'weekName': "Cirno's Funky Rappin'", 'startUnlocked': True,
        'difficulties': '', 'hideStoryMode': True, 'hideFreeplay': False,
    })
    cn.add_to_list(os.path.join(LISTS, 'weeks', 'weekList.txt'), 'fp_cirno_funky')


def main():
    if not os.path.isdir(ASSETS):
        raise SystemExit('No encuentro el mod en ' + ASSETS)
    for name, (sheet, skip) in CHARACTERS.items():
        write_character(name, sheet, skip)
    write_art()
    write_song()
    print('Perfect Math lista')


if __name__ == '__main__':
    main()
