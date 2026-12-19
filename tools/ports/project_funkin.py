"""Importa las 2 canciones de Hatsune Miku: Project Funkin (mod de Psych 0.7.2) a este juego.

Uso:  python -I tools/ports/project_funkin.py [carpeta del mod]
      (por defecto <MODS>/hatsune-miku-project-funkin/mods/HatsuneMiku-ProjectFunkin)

Pedidas el 18/12/2026: Future Sound (escenario concert2) y Fantasy Girl 01 (escenario concert). Deja:
  assets/base_game/shared/data/<cancion>/<cancion>-hard.json   chart (la unica del mod) con sus eventos dentro
  assets/base_game/shared/data/project-funkin/textures.json    cuanto se redujo cada imagen (lo lee el escenario)
  assets/base_game/songs/<cancion>/Inst.ogg (y Voices.ogg)
  assets/base_game/shared/stages/pf-concert2.json, pf-concert.json
  assets/base_game/shared/images/project-funkin/               fondos de los cinco escenarios y lo que sale en el HUD
  assets/base_game/shared/images/characters/project-funkin/    las cinco Mikus y su BF
  assets/base_game/shared/characters/pf-*.json e iconos icon-pf-*.png
  assets/base_game/shared/shaders/project-funkin-*.frag        blend, blend3 y test del mod, sin cambios
  assets/videos/project-funkin/intro.mp4                       mikumodcutscene.mp4 (4K a 24 fps) a 720p
  assets/base_game/shared/weeks/fp_project_funkin.json
Lo que hacen stages/concert.lua y concert2.lua lo hacen FantasyGirlStage y FutureSoundStage (base ProjectFunkinStage).
El concierto, su Miku y su BF los usan tambien Laughing Fit e Ievan Polkka BF Mix (tools/ports/vocaloid.py, que va despues).

Las flechas (M1KU) y los chispazos del mod ya estaban en images/vocaloid/, las mismas imagenes (tools/ports/vocaloid.py).

Cambios respecto al mod:
  - Texturas: recorte sin perdida (atlas_tools) y reducidas a lo que se ven (texture_fit).
  - Game over de Future Sound: el Lua pide M1KU_TB, que no tiene animaciones de muerte (y se quedaba quieto); las de
    "Retry" estan en M1KU_FS, que es la que canta: se usa esa.
  - Voces: Voices.ogg, la que usa su motor. Las de cada uno (Voices-M1KU y Voices-boyfriend) no suman lo mismo.
  - Fuera: thx4playingmockup.mp4 ("Thank you for playing", el final de su semana) y mikumodcutscene_2.mp4 (la misma
    intro con otro brillo, que ningun script usa).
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
GAME = sys.argv[1] if len(sys.argv) > 1 else mod_dir('hatsune-miku-project-funkin') + '/mods/HatsuneMiku-ProjectFunkin'
BASE = os.path.join(os.path.dirname(os.path.dirname(GAME)), 'assets', 'shared')  # el juego base que trae el mod
SHARED = os.path.join(ROOT, 'assets', 'base_game', 'shared')
SONGS = os.path.join(ROOT, 'assets', 'base_game', 'songs')
VIDEOS = os.path.join(ROOT, 'assets', 'videos', 'project-funkin')
LISTS = os.path.join(ROOT, 'assets', 'shared')
KEY = 'project-funkin'
COLOR = [40, 255, 255]  # freeplay del mod

# zoom mas cercano de cada escenario (con el bote de camara): decide cuanto se puede reducir cada imagen
CONCERT, CONCERT2, TWIM, RG, TB = 0.98, 0.8, 0.98, 0.98, 1.43

# nombre -> (imagen del mod, escala mayor a la que se pinta, zoom, prefijos del atlas o None si es una imagen suelta)
CONCERT_IMAGES = {
    'back': ('stage/new/bg', 1.2, CONCERT, None),
    'speakers': ('stage/new/speakers', 1, CONCERT, ['backspeakers']),
    'floorback': ('stage/new/floorback', 1.4, CONCERT, None),
    'floor': ('stage/new/floor', 1.4, CONCERT, None),
    'crowd': ('stage/new/crowd', 0.8, CONCERT, ['Crowd']),
    'grad': ('stage/new/grad', 1.26, CONCERT, None),
    'twim-bg': ('stage/TWIM/bggradient', 1.2, TWIM, None),
    'twim-world': ('stage/TWIM/baseworld', 1, TWIM, None),
    'twim-effect': ('stage/TWIM/effect', 1, TWIM, ['effectstage']),
    'twim-gradient': ('stage/TWIM/Gradient', 1.26, TWIM, None),
    'twim-scream': ('stage/TWIM/mikustarteventtwim', 1, 1, ['miku_twim_event']),
    'rg-back': ('stage/RG/back', 0.75, RG, None),
    'rg-piano': ('stage/RG/piano', 0.75, RG, None),
    'rg-gradient': ('stage/RG/gradient', 1.26, RG, None),
    'tb-back': ('stage/TB/bgBaka', 0.6, TB, None),
    'tb-neru': ('stage/TB/neru_idle', 1, TB, ['neru_idle']),
    'tb-teto': ('stage/TB/teto_idle', 1, TB, ['teto_idle']),
}
CONCERT2_IMAGES = {
    'fs-crowd': ('stage/FS/bg', 1, CONCERT2, ['crowd']),
    'fs-front': ('stage/FS/front', 1, CONCERT2, None),
    'grad': ('stage/new/grad', 1.26, CONCERT, None),
    'fs-one': ('stage/FS/events/eventone', 0.8, 1, ['miku_event_one']),
    'fs-two': ('stage/FS/events/eventtwo', 0.8, 1, ['eventtwo']),
    'fs-three': ('stage/FS/events/eventthree', 0.8, 1, ['eventthree']),
}
# personaje del mod -> (nombre aqui, zoom)
CHARS = {
    'M1KU': ('pf-miku', CONCERT),
    'M1KU_TWIM': ('pf-miku-twim', TWIM),
    'M1KU_RG': ('pf-miku-rg', RG),
    'M1KU_TB': ('pf-miku-tb', TB),
    'M1KU_FS': ('pf-miku-fs', 1),  # el game over va a zoom 1
    'bf': ('pf-bf', 1),
    'bf_TB': ('pf-bf-tb', TB),
}
SAME_IMAGE = {'pf-bf-tb': 'pf-bf'}  # las dos con el mismo BOYFRIEND.png, sin reducir
ICONS = {'M1KU': 'pf-miku', 'bf': 'pf-bf'}
SHADERS = {'test': 'color', 'blend': 'blend', 'blend3': 'blend3'}

report = []


def src(*parts):
    return os.path.join(GAME, *parts)


def dst(*parts):
    path = os.path.join(SHARED, *parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    return path


def fit_atlas(png_src, xml_src, out_key, scale, zoom, keep):
    """Atlas recortado sin perdida y reducido a lo que se ve -> (factor, primer fotograma antes, despues)."""
    with tempfile.TemporaryDirectory() as tmp:
        png, xml = os.path.join(tmp, 'a.png'), os.path.join(tmp, 'a.xml')
        info = at.repack_sparrow(png_src, xml_src, png, xml, keep=keep, compress_level=1)
        report.append(at.describe(out_key, info))
        first = tf.read_sparrow(xml)[0]
        before = (float(first.get('frameWidth') or first['width']), float(first.get('frameHeight') or first['height']))
        fit = tf.fit_sparrow(png, xml, dst('images', out_key + '.png'), dst('images', out_key + '.xml'),
                             tf.fit_factor(scale, zoom))
        report.append(tf.describe(out_key, fit))
        return fit['factor'], before, fit.get('first_frame_after', before)


def write_images(images):
    """Las imagenes de un escenario; devuelve {nombre: factor} (solo las reducidas)."""
    factors = {}
    for name, (image, scale, zoom, keep) in images.items():
        key = '%s/%s' % (KEY, name)
        if keep is None:
            fit = tf.fit_image(src('images', image + '.png'), dst('images', key + '.png'), tf.fit_factor(scale, zoom))
            report.append(tf.describe(key, fit))
            factor = fit['factor']
        else:
            factor = fit_atlas(src('images', image + '.png'), src('images', image + '.xml'), key, scale, zoom, keep)[0]
        if factor != 1:
            factors[name] = round(factor, 6)
    return factors


def write_character(mod_name):
    name, zoom = CHARS[mod_name]
    path = src('characters', mod_name + '.json')
    if not os.path.exists(path):  # bf.json es el del juego base del mod, con su BOYFRIEND.png
        path = os.path.join(BASE, 'characters', mod_name + '.json')
    data = cn.read_json(path)
    image = data['image']
    scale = float(data.get('scale', 1))
    key = 'characters/%s/%s' % (KEY, SAME_IMAGE.get(name, name))
    if name in SAME_IMAGE:
        factor = 1
    else:
        factor, before, after = fit_atlas(src('images', image + '.png'), src('images', image + '.xml'), key, scale, zoom,
                                          sorted({a['name'] for a in data['animations']}))
    if factor < 1:
        for a in data['animations']:
            a['offsets'] = [round(v, 2) for v in tf.compensate_offset(
                a['offsets'], [v * 0.5 for v in before], [v * 0.5 for v in after], scale, factor)]
        data['scale'] = round(scale / factor, 6)
    data['image'] = key
    data['healthicon'] = ICONS[data['healthicon']]
    data.setdefault('vocals_file', '')
    cn.write_json(dst('characters', name + '.json'), data)
    cn.add_to_list(os.path.join(LISTS, 'data', 'characterList.txt'), name)


def write_song(folder, title, path, stage, player, opponent, dead, voices):
    chart = cn.read_json(src('data', folder, folder + '.json'))['song']
    chart.pop('eventObjects', None)
    chart['song'] = title
    chart['stage'] = stage
    chart['player1'], chart['player2'], chart['gfVersion'] = player, opponent, 'vocaloid-blank'
    chart['gameOverChar'] = dead
    chart['needsVoices'] = voices
    chart['arrowSkin'] = 'vocaloid/NOTE_assets-M1KU'
    chart['splashSkin'] = 'vocaloid/noteSplashes'
    chart['disableNoteRGB'] = True  # ya traen su color
    events = cn.read_json(src('data', folder, 'events.json'))['song']['events']
    for _, group in events:
        for event in group:
            while len(event) < 3:
                event.append('')
            if event[0] == 'Change Character':
                event[1] = {'bf': '0', 'dad': 'dad'}[event[1]]
                event[2] = CHARS[event[2]][0]
    chart['events'] = events
    cn.write_json(dst('data', path, path + '-hard.json'), {'song': chart})
    for audio in ['Inst'] + (['Voices'] if voices else []):
        cn.convert_audio(src('songs', folder, audio + '.ogg'), os.path.join(SONGS, path, audio + '.ogg'))
    print(folder, '->', path, len(events), 'grupos de eventos')


def write_stage(mod_name, name):
    data = cn.read_json(src('stages', mod_name + '.json'))
    data.setdefault('camera_opponent', [0, 0])
    data.setdefault('camera_girlfriend', [0, 0])
    data['hide_girlfriend'] = True  # su Lua la esconde en las dos
    cn.write_json(dst('stages', name + '.json'), data)
    cn.add_to_list(os.path.join(LISTS, 'data', 'stageList.txt'), name)


def main():
    if not os.path.isdir(GAME):
        raise SystemExit('No encuentro el mod en ' + GAME)
    for mod_name, name in SHADERS.items():
        cn.copy_file(src('shaders', mod_name + '.frag'), dst('shaders', '%s-%s.frag' % (KEY, name)))
    for mod_name, name in ICONS.items():
        cn.copy_file(src('images', 'icons', 'icon-%s.png' % mod_name), dst('images', 'icons', 'icon-%s.png' % name))
    write_stage('concert2', 'pf-concert2')
    write_stage('concert', 'pf-concert')
    for mod_name in CHARS:
        write_character(mod_name)
    write_song('Future-Sound', 'Future Sound', 'future-sound', 'pf-concert2', 'pf-miku-fs', 'vocaloid-blank',
               'pf-miku-fs', False)
    write_song('Fantasy-Girl-01', 'Fantasy Girl 01', 'fantasy-girl-01', 'pf-concert', 'pf-bf', 'pf-miku', 'pf-bf', True)
    cn.write_json(dst('data', KEY, 'textures.json'), write_images({**CONCERT_IMAGES, **CONCERT2_IMAGES}))
    intro = os.path.join(VIDEOS, 'intro.mp4')
    if not os.path.exists(intro):
        print('intro: %d -> %d bytes' % cn.reencode_video(src('videos', 'mikumodcutscene.mp4'), intro, fps=24))
    cn.write_json(dst('weeks', 'fp_project_funkin.json'), {
        'songs': [['Future Sound', 'pf-miku', COLOR], ['Fantasy Girl 01', 'pf-miku', COLOR]],
        'weekCharacters': ['', 'bf', 'gf'], 'weekBackground': 'stage', 'storyName': 'Project Funkin',
        'weekBefore': '', 'weekName': 'Hatsune Miku: Project Funkin', 'startUnlocked': True, 'difficulties': '',
        'hideStoryMode': True, 'hideFreeplay': False,
    })
    cn.add_to_list(os.path.join(LISTS, 'weeks', 'weekList.txt'), 'fp_project_funkin')
    print('\n'.join(report))


if __name__ == '__main__':
    main()
