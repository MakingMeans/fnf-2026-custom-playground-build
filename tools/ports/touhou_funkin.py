"""Importa las 4 canciones de Touhou Funkin' (mod de Psych 0.5.2h, carpeta mods/flowering) a este juego.

Uso:  python tools/ports/touhou_funkin.py [carpeta del mod]   (por defecto <MODS>/touhou-funkin/mods/flowering)

Canciones (decision suya del 17/12/2026; sin el danmaku, que el mod tampoco tiene):
  Lunadial, Flowering Night, Night of Nights (Sakuya; en NoN entra Flandre un rato) y Scarlet (Flandre).
Deja:
  assets/base_game/shared/data/<cancion>/<cancion>-hard.json    chart (la "lunatic" del mod: la unica que trae)
  assets/base_game/shared/data/<cancion>/touhou-funkin.json      camara y textos de esa cancion (los de su script.lua)
  assets/base_game/songs/<cancion>/Inst.ogg y Voices.ogg
  assets/base_game/shared/stages/touhou-mansion.json             el escenario "mansion" entero en "objects" (Psych 1.0)
  assets/base_game/shared/images/touhou-funkin/                  fondo, los 4 que bailan detras y las notas del mod
  assets/base_game/shared/images/touhou-funkinUI/                calificaciones del mod (y numeros/combo del juego)
  assets/base_game/shared/images/characters/touhou-funkin/       Flandre, recortada y a su tamano en pantalla, y Sakuya
      (la de FNF 2024 Copy-Paste, decision del 19/12/2026: la escribe copy_paste.write_sakuya; la del mod ya no se usa)
  assets/base_game/shared/characters/touhou-sakuya.json, touhou-flandre.json, e iconos icon-touhou-*.png
  assets/base_game/shared/sounds/touhou-funkin/, music/touhou-funkin/  (game over y musica de pausa del mod)
  assets/base_game/shared/weeks/fp_touhou_funkin.json
Lo que hacen sus scripts (notas Knife/Red/Clock/Flandre, evento Invert, camara que se asoma, middlescroll, textos,
sonido de muerte) lo hace TouhouStage.hx.

Cambios respecto al mod:
  - BF: el del juego. El modifiedBF del mod es el mismo BOYFRIEND (diferencia media < 1/255 por pixel) con las
    animaciones de muerte dentro, que aqui ya estan en bf-dead.
  - Texturas: recorte sin perdida (atlas_tools) y reducidas a lo que se ven (zoom 0,6 del escenario; los cuatro de
    fondo van a 0,25-0,3).
  - Sin dialogos (solo de modo historia), ni Seal Note ni Switch Scroll (ninguna cancion los usa).
Es idempotente.
"""
import os
import re
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # tools/ports
from mods_root import mod_dir  # noqa: E402
import atlas_tools as at  # noqa: E402
import codename as cn  # noqa: E402
import copy_paste  # noqa: E402
import texture_fit as tf  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = sys.argv[1] if len(sys.argv) > 1 else mod_dir('touhou-funkin') + '/mods/flowering'
SHARED = os.path.join(ROOT, 'assets', 'base_game', 'shared')
SONGS_DIR = os.path.join(ROOT, 'assets', 'base_game', 'songs')
BASE_IMAGES = os.path.join(ROOT, 'assets', 'shared', 'images')
LISTS = os.path.join(ROOT, 'assets', 'shared')

KEY = 'touhou-funkin'
STAGE = 'touhou-mansion'
ZOOM = 0.6         # defaultZoom del escenario
MAX_ZOOM = 0.65    # con el bote de camara de cada compas (+0,015) y margen
SCREEN_SCALE = 1.0

# carpeta del mod -> (titulo en el juego, rival, camara del rival y de BF (xx, yy, xx2, yy2 de su script.lua),
#                     los dos textos de abajo a la izquierda)
SONGS = [
    ('lunadial', 'Lunadial', 'sakuya', (600, 520, 920, 520), 'sakuya best girl', 'Luna Dial (Psych Engine 0.5.2h)'),
    ('flowering', 'Flowering Night', 'sakuya', (780, 520, 1020, 520), 'Maids are pretty cool',
     'Flowering (Psych Engine 0.5.2h)'),
    ('nightofnights', 'Night of Nights', 'sakuya', (600, 520, 920, 520), 'sub to beatMARIO now',
     'Night of Nights (Psych Engine 0.5.2h)'),
    ('scarlet', 'Scarlet', 'flandre', (600, 520, 920, 520), "It's actually U.N. Owen was her?",
     'Scarlet (Psych Engine 0.5.2h)'),
]
CHARS = {'sakuya': 'touhou-sakuya', 'flandre': 'touhou-flandre'}
ICONS = {'scarlet': 'touhou-flandre'}
# las semanas del mod: "flowering" (Lunadial, Flowering, Night of Nights) y "scarlet"
WEEK_COLORS = {'sakuya': [126, 113, 153], 'flandre': [246, 33, 73]}

report = []


def src(*parts):
    return os.path.join(SRC, *parts)


def dst(*parts):
    path = os.path.join(SHARED, *parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    return path


def song_path(title):
    """Como Paths.formatToSongPath."""
    path = re.sub(r"[~&;:<>#\s]", '-', title)
    return re.sub(r"[.,'\"%?!]", '', path).strip().lower()


def first_frame_size(xml):
    s = tf.read_sparrow(xml)[0]
    return (float(s.get('frameWidth') or s['width']), float(s.get('frameHeight') or s['height']))


def fit_atlas(name, out_key, display_scale, keep=None):
    """Atlas recortado sin perdida y reducido a lo que se ve. Devuelve el factor (1 = tamano original)."""
    with tempfile.TemporaryDirectory() as tmp:
        png, xml = os.path.join(tmp, 'a.png'), os.path.join(tmp, 'a.xml')
        info = at.repack_sparrow(src('images', name + '.png'), src('images', name + '.xml'), png, xml, keep=keep,
                                 compress_level=1)
        report.append(at.describe(out_key, info))
        fit = tf.fit_sparrow(png, xml, dst('images', out_key + '.png'), dst('images', out_key + '.xml'),
                             tf.fit_factor(display_scale, MAX_ZOOM, SCREEN_SCALE))
        report.append(tf.describe(out_key, fit))
        return fit['factor']


def fit_image(name, out_key, display_scale):
    fit = tf.fit_image(src('images', name + '.png'), dst('images', out_key + '.png'),
                       tf.fit_factor(display_scale, MAX_ZOOM, SCREEN_SCALE))
    report.append(tf.describe(out_key, fit))
    return fit['factor']


# ------------------------------------------------------------------ escenario (stages/mansion.lua + mansion.json)
def write_stage():
    objects = []

    def sprite(name, image, x, y, scale, scroll=(1, 1), anim=None):
        obj = {'type': 'animatedSprite' if anim else 'sprite', 'name': name, 'image': image, 'x': x, 'y': y,
               'scale': [scale, scale], 'scroll': list(scroll), 'color': '#FFFFFF', 'alpha': 1, 'angle': 0,
               'antialiasing': True, 'filters': 3}  # 3 = calidad baja y alta, historia y Freeplay
        if anim:
            obj['animations'] = [{'anim': 'dance', 'name': anim, 'fps': 24, 'loop': True, 'offsets': [0, 0],
                                  'indices': []}]
            obj['firstAnimation'] = 'dance'
        objects.append(obj)

    f = fit_image('mansion', KEY + '/mansion', 1.2)
    f2 = fit_image('mansion2', KEY + '/mansion2', 1.2)
    # atras, en el orden de addLuaSprite(..., false): la mansion y los tres que bailan
    sprite('mansion', KEY + '/mansion', -450, -120, 1.2 / f)
    for name, prefix, x, y, scale in (('patchybop', 'patchybop', 1600, 350, 0.25), ('koabop', 'koabop', 1300, 380, 0.25),
                                      ('meilingbop', 'meilingbop', -40, 220, 0.3)):
        fa = fit_atlas(name, KEY + '/' + name, scale)
        sprite(name, KEY + '/' + name, x, y, scale / fa, (0.95, 0.95), prefix)
    objects += [{'type': 'gfGroup'}, {'type': 'dadGroup'}, {'type': 'boyfriendGroup'}]
    # delante (addLuaSprite(..., true)): la barandilla y Cirno
    sprite('mansion2', KEY + '/mansion2', -450, -120, 1.2 / f2)
    fc = fit_atlas('Cirnobop', KEY + '/cirnobop', 2 * 0.8 / 0.8)  # escala 2 (el scroll 0,8 no cambia el tamano)
    sprite('cirnobop', KEY + '/cirnobop', -300, 750, 2 / fc, (0.8, 0.8), 'Cirno Bop')
    cn.write_json(dst('stages', STAGE + '.json'), {
        'directory': '', 'defaultZoom': ZOOM, 'isPixelStage': False, 'stageUI': KEY,
        'boyfriend': [1200, 280], 'girlfriend': [600, 250], 'opponent': [300, 280], 'hide_girlfriend': False,
        'camera_boyfriend': [0, 0], 'camera_opponent': [0, 0], 'camera_girlfriend': [0, 0], 'camera_speed': 1,
        'objects': objects,
    })


# ------------------------------------------------------------------ notas, calificaciones, sonidos y musica
def write_ui():
    for name in ('NOTE_knife', 'NOTE_clock', 'NOTE_flandre'):
        cn.copy_file(src('images', name + '.png'), dst('images', KEY, name + '.png'))
        cn.copy_xml(src('images', name + '.xml'), dst('images', KEY, name + '.xml'))
    ui = KEY + 'UI'
    for name in ('sick', 'good', 'bad', 'shit'):  # las del mod (pisaban las del juego en todo el mod)
        cn.copy_file(src('images', name + '.png'), dst('images', ui, name + '.png'))
    for name in ['combo'] + ['num%d' % i for i in range(10)]:  # el mod no los cambia: los del juego
        cn.copy_file(os.path.join(BASE_IMAGES, name + '.png'), dst('images', ui, name + '.png'))
    for name in ('death', 'graze', 'knife', 'shot', 'timestop'):
        cn.convert_audio(src('sounds', name + '.ogg'), dst('sounds', KEY, name + '.ogg'))
    # su gameOver.ogg y tea-time.ogg pisaban la musica del juego: aqui solo en sus canciones
    for name in ('gameOver', 'tea-time'):
        cn.convert_audio(src('music', name + '.ogg'), dst('music', KEY, name + '.ogg'))


# ------------------------------------------------------------------ personajes
def write_character(mod_name):
    data = cn.read_json(src('characters', mod_name + '.json'))
    image = data['image'].split('/')[-1]
    out = CHARS[mod_name]
    keep = [a['name'] for a in data['animations']]
    with tempfile.TemporaryDirectory() as tmp:
        png, xml = os.path.join(tmp, 'a.png'), os.path.join(tmp, 'a.xml')
        info = at.repack_sparrow(src('images', 'characters', image + '.png'), src('images', 'characters', image + '.xml'),
                                 png, xml, keep=keep, compress_level=1)
        report.append(at.describe(out, info))
        origin_old = first_frame_size(xml)
        scale = float(data.get('scale', 1))
        factor = tf.fit_factor(scale, MAX_ZOOM, SCREEN_SCALE)
        key = 'characters/%s/%s' % (KEY, out)
        fit = tf.fit_sparrow(png, xml, dst('images', key + '.png'), dst('images', key + '.xml'), factor)
        report.append(tf.describe(out, fit))
    factor = fit['factor']
    if factor < 1:
        origin_new = tuple(v * 0.5 for v in fit['first_frame_after'])
        half_old = tuple(v * 0.5 for v in origin_old)
        for a in data['animations']:
            a['offsets'] = [round(v, 2) for v in tf.compensate_offset(a['offsets'], half_old, origin_new, scale, factor)]
        data['scale'] = round(scale / factor, 6)
    data['image'] = key
    data['healthicon'] = ICONS[data['healthicon']]
    data.setdefault('vocals_file', '')
    cn.write_json(dst('characters', out + '.json'), data)
    cn.copy_file(src('images', 'icons', 'icon-%s.png' % {v: k for k, v in ICONS.items()}[data['healthicon']]),
                 dst('images', 'icons', 'icon-%s.png' % data['healthicon']))
    cn.add_to_list(os.path.join(LISTS, 'data', 'characterList.txt'), out)


# ------------------------------------------------------------------ canciones
def write_song(folder, title, rival, cam, message, engine):
    path = song_path(title)
    chart = cn.read_json(src('data', folder, folder + '-lunatic.json'))
    song = chart['song']
    song['song'] = title
    song['stage'] = STAGE
    song['player1'] = 'bf'
    song['player2'] = CHARS[rival]
    song['gfVersion'] = 'gf'
    for event in song.get('events', []):
        for e in event[1]:
            if e[0] == 'Change Character':
                e[2] = CHARS.get(e[2], e[2])
    for sec in song['notes']:
        for n in sec['sectionNotes']:
            if n[1] < 0 and len(n) > 2 and n[2] == 'Change Character':
                n[4] = CHARS.get(n[4], n[4])
    cn.write_json(dst('data', path, path + '-hard.json'), chart)
    cn.write_json(dst('data', path, KEY + '.json'), {'camera': list(cam), 'message': message, 'engine': engine})
    for audio in ('Inst', 'Voices'):
        out = os.path.join(SONGS_DIR, path, audio + '.ogg')
        os.makedirs(os.path.dirname(out), exist_ok=True)
        cn.convert_audio(src('songs', folder, audio + '.ogg'), out)
    return path


def main():
    if not os.path.isdir(SRC):
        raise SystemExit('No encuentro el mod en ' + SRC)
    write_stage()
    write_ui()
    write_character('flandre')
    copy_paste.write_sakuya()
    week = []
    for folder, title, rival, cam, message, engine in SONGS:
        path = write_song(folder, title, rival, cam, message, engine)
        week.append([title, CHARS[rival], WEEK_COLORS[rival]])
        print(folder, '->', path)
    cn.write_json(dst('weeks', 'fp_touhou_funkin.json'), {
        'songs': week, 'weekCharacters': ['', 'bf', 'gf'], 'weekBackground': 'stage', 'storyName': "Touhou Funkin'",
        'weekBefore': '', 'weekName': "Touhou Funkin'", 'startUnlocked': True, 'difficulties': '',
        'hideStoryMode': True, 'hideFreeplay': False,
    })
    cn.add_to_list(os.path.join(LISTS, 'data', 'stageList.txt'), STAGE)
    print('\n'.join(report))
    print('Falta registrar fp_touhou_funkin en weekList.txt (lo hace quien compila).')


if __name__ == '__main__':
    main()
