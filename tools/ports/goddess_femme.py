"""Importa Swing's Hell Tequilla ("Goddess Reflux Funkin", demo de Codename Engine) a este juego: es el duelo de Femme (docs/specs/shops.md).

Uso:  python tools/ports/goddess_femme.py [carpeta del mod]     (por defecto <MODS>/goddess-femme/mods/Drunkness)

Deja:
  assets/base_game/shared/data/swings-hell-tequilla/{swings-hell-tequilla-hard,dustin}.json   chart y configuracion del escenario
  assets/base_game/songs/swings-hell-tequilla/{Inst,Voices}.ogg
  assets/base_game/shared/stages/pandemonium.json, characters/femme.json y images/characters/goddess-femme/
  assets/base_game/shared/images/goddess-femme/   bar, luces, barra de vida, flechas
  assets/base_game/shared/images/icons/icon-femme.png y icon-tequilla-bf.png, weeks/fp_goddess_femme.json
Los shaders son los de Friday Night Dustin' (dustin-*.frag): el mod los toma de alli. La letra, femme-condensed.ttf (tools/build_shops.py) es la misma.
Lo que hacen los scripts del mod, en source/states/stages/TequillaStage.hx. Es idempotente.
"""
import json
import os
import shutil
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # tools/ports
from PIL import Image  # noqa: E402
from mods_root import mod_dir  # noqa: E402
import codename as cn  # noqa: E402
import texture_fit as tf  # noqa: E402

Image.MAX_IMAGE_PIXELS = None
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
MOD = sys.argv[1] if len(sys.argv) > 1 else os.path.join(mod_dir('goddess-femme'), 'mods', 'Drunkness')
SHARED = os.path.join(ROOT, 'assets', 'base_game', 'shared')
SONGS = os.path.join(ROOT, 'assets', 'base_game', 'songs')
SONG, KEY, STAGE = 'swings-hell-tequilla', 'goddess-femme', 'pandemonium'
TITLE = "Swing's Hell Tequilla"
PINK, BLUE = [255, 67, 123], [49, 176, 209]
#: lo mas cerca que se ve la camara: 0.8 al empezar (a oscuras) y 0.6 + 0.3 en los golpes del final
ZOOM = 0.7


def src(*p):
    return os.path.join(MOD, *p)


def dst(*p):
    path = os.path.join(SHARED, *p)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    return path


def main():
    stage = cn.read_stage(src('data', 'stages', 'pandemonium.xml'))
    femme, info = cn.convert_character(src('data', 'characters', 'femme.xml'), src('images', 'characters'), image_prefix='characters/%s/' % KEY,
                                       slot=stage['slots']['dad'], icon_names={'femme': 'femme'}, texture_factor=0.5, out_images_dir=os.path.join(SHARED, 'images'))
    cn.write_json(dst('characters', 'femme.json'), femme)
    for name, fit in info['texture']:
        print(tf.describe(name, fit))

    # el bar: (escala en su XML, zoomfactor); la mesa y los objetos van a su tamano
    textures = {}
    for name, scale, factor in (('bottlerack', .75, .75), ('light01', .75, .75), ('light02', .75, .75), ('shadow', .34, 0), ('overlay', 1, 1), ('table', 1, 1),
                                ('lowertable', 1, 1), ('objects1', 1, 1), ('objects2', 1, 1), ('objects3', 1, 1)):
        zoom = 1 + (ZOOM - 1) * factor
        f = tf.fit_factor(scale, zoom) if scale < 1 else 1.0
        key = '%s/%s' % (KEY, name)
        fit = tf.fit_image(src('images', 'stages', 'pandemonium', name + '.png'), dst('images', KEY, name + '.png'), f)
        if fit['factor'] < 1:
            textures[key] = round(fit['factor'], 6)
        print(tf.describe(key, fit))
    for a, b in (('game/healthbar/healthBar', 'bar'), ('game/healthbar/healthBarWhite', 'bar-fill'), ('game/notes/pinknotes', 'notes')):
        shutil.copyfile(src('images', a + '.png'), dst('images', KEY, b + '.png'))
    cn.copy_xml(src('images', 'game', 'notes', 'pinknotes.xml'), dst('images', KEY, 'notes.xml'), 'notes.png')
    for a, b in (('femme', 'femme'), ('bf', 'tequilla-bf')):
        shutil.copyfile(src('images', 'icons', a + '.png'), dst('images', 'icons', 'icon-%s.png' % b))

    song_dir = src('songs', SONG)
    chart, events, meta = cn.load_chart(song_dir, 'hard')
    length = cn.probe(os.path.join(song_dir, 'song', 'Inst.ogg'))['duration'] * 1000
    out, _, stats = cn.convert_chart(chart, events, song=TITLE, player=1, opponent=0, bpm=meta['bpm'], stage=STAGE, player1='bf', player2='femme',
                                     note_types={'No Anim Note': 'No Animation'}, end_time=length,
                                     extra={'arrowSkin': KEY + '/notes', 'splashSkin': ''})  # el tinte lo quita TequillaStage: con disableNoteRGB, los chispazos salen verdes
    cn.write_json(dst('data', SONG, SONG + '-hard.json'), out)
    print({k: v for k, v in stats.items() if k != 'bpm_changes'}, 'eventos:', sorted({e['name'] for e in events}))
    for name in ('Inst', 'Voices'):
        cn.convert_audio(os.path.join(song_dir, 'song', name + '.ogg'), os.path.join(SONGS, SONG, name + '.ogg'))

    root = stage['root']
    # BF no sale: su punto de camara, el del BF de Codename (770+0, 100+350, primer fotograma de 411x412) con el cameraOffset del guion (-185, -450)
    cn.write_json(dst('data', SONG, 'dustin.json'), {
        'title': TITLE, 'color': '#FF437B', 'stageZoom': stage['zoom'],
        'lineZooms': {'0': float(root.get('opponentZoom')), '1': float(root.get('playerZoom')), '2': -1},
        'linePoints': {'1': [770 + 205 - 100 - 185, 100 + 350 + 206 - 100 - 450]},
        'skins': {'splash': 'default'}, 'strumRatios': {'0': 0.25, '1': 0.75}, 'events': sorted({e['name'] for e in events}), 'textures': textures,
        'songLength': round(length)})
    slot = lambda n: [stage['slots'][n]['x'], stage['slots'][n]['y']]  # noqa: E731
    cn.write_json(dst('stages', STAGE + '.json'), {
        'directory': '', 'defaultZoom': stage['zoom'], 'isPixelStage': False, 'stageUI': 'normal', 'hide_girlfriend': True,
        'boyfriend': slot('boyfriend'), 'opponent': slot('dad'), 'girlfriend': slot('girlfriend'),
        'camera_boyfriend': [0, 0], 'camera_opponent': [0, 0], 'camera_girlfriend': [0, 0], 'camera_speed': 1})
    cn.write_json(dst('weeks', 'fp_goddess_femme.json'), {
        'songs': [[TITLE, 'femme', PINK]], 'weekCharacters': ['', 'bf', 'gf'], 'weekBackground': 'stage', 'storyName': 'Goddess Reflux Funkin', 'weekBefore': '',
        'weekName': 'Goddess Reflux Funkin', 'startUnlocked': True, 'difficulties': '', 'hideStoryMode': True, 'hideFreeplay': False})
    lists = os.path.join(ROOT, 'assets', 'shared', 'data')
    cn.add_to_list(os.path.join(lists, 'stageList.txt'), STAGE)
    if os.path.exists(os.path.join(lists, 'characterList.txt')):
        cn.add_to_list(os.path.join(lists, 'characterList.txt'), 'femme')


if __name__ == '__main__':
    main()
