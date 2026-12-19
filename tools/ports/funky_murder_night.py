"""Importa las tres canciones de Funky Murder Night (mod de Codename Engine 1.0.1, carpeta funky-murder-night):
Space Girl (Uzi), Mortal Dash (V) y Red Terror (Doll), contra BF-Drone.

Uso:  python tools/ports/funky_murder_night.py [carpeta del mod]
      (por defecto <MODS>/funky-murder-night)
Necesita Pillow y el ffmpeg de Krita (tools/ports/codename.py). Es idempotente.

La logica va en source/states/stages/FunkyMurderStage.hx (hereda de CodenameStage: camara y eventos de Codename).
El script deja:
  data/<cancion>/<cancion>-hard.json   chart (Codename -> psych_v1; eventos como "CNE <nombre>" [params JSON])
  data/<cancion>/fmn.json              configuracion de FunkyMurderStage: fondo, zoom del escenario, zoom de entrada
                                       (songs/<cancion>/scripts/intro_zoom.hx), notas largas que congelan
                                       (HoldCode.hx), compas inicial (meta.json) y sitio de las flechas (strumLinePos)
  characters/fmn-*.json                V, Doll, Uzi, BF-Drone (y su version del escenario de Uzi, a otra escala) y
                                       BF-Drone-dead; atlas en images/characters/fmn/<personaje> (reducidos hasta lo
                                       que se ve si ahorra, recortados y reempaquetados sin perdida)
  images/fmn/                          fondos (reducidos hasta el tamano al que se ven), flechas y chispazos del mod
                                       (con noteSplashes.json: centrados en su flecha, sin tinte)
  images/icons/icon-fmn-*.png, music/fmn/ (gameOver, gameOverEnd), sounds/fmn/gameOverSFX
  stages/fmn-*.json, weeks/fp_funky_murder_night.json (y las listas)

Diferencias con el mod: sin cuenta atras (el juego no tiene: rotulo de la cancion) ni menus del mod. Lo demas, como
en el mod (ver la clase).
"""
import json
import os
import shutil
import sys
import tempfile
import xml.etree.ElementTree as ET

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/, para mods_root
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # tools/ports
from mods_root import mod_dir  # noqa: E402  (carpeta de los mods de origen, solo lectura)
import codename as cn  # noqa: E402
import texture_fit as tf  # noqa: E402
import atlas_tools as at  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = sys.argv[1] if len(sys.argv) > 1 else mod_dir('funky-murder-night')
SHARED = os.path.join(ROOT, 'assets', 'base_game', 'shared')
SONGS_DIR = os.path.join(ROOT, 'assets', 'base_game', 'songs')
LISTS = os.path.join(ROOT, 'assets', 'shared')

#: Iconos del mod -> icon-fmn-<nombre> (300x150, dos cuadros: como los de Psych).
ICONS = {'V': 'fmn-v', 'Doll': 'fmn-doll', 'Uzi': 'fmn-uzi', 'Bf-Drone': 'fmn-bf-drone'}
#: Codename pinta la barra de vida del rival en rojo si su XML no trae color (Doll y Uzi); el gris del conversor no.
NO_COLOR = [255, 0, 0]

SONGS = [
    {
        'title': 'Space Girl', 'name': 'space-girl', 'folder': 'Space Girl', 'stage_xml': 'Murder Drones Background',
        'stage': 'fmn-murder-drones', 'bg': ('stages/MDbackground/MD.png', 'fmn/murder-drones'),
        # personaje del mod -> (nombre aqui, hueco del escenario, jugador de Psych)
        'chars': {'Uzi': ('fmn-uzi', 'dad', False), 'BF-drone': ('fmn-bf-drone-md', 'boyfriend', True)},
        'chart_chars': {'Uzi': 'fmn-uzi', 'Bf-Drone': 'fmn-bf-drone-md'},
        'voices': {'Voices-BF.ogg': 'Voices-Player.ogg', 'Voices-Uzi.ogg': 'Voices-Opponent.ogg'},
        'intro_steps': 10, 'hold_freeze': False,
        # zoom maximo de la camara en la cancion: el de entrada (1,05; los "Camera Zoom" llegan a 1)
        'max_zoom': 1.05, 'week_icon': 'fmn-uzi',
    },
    {
        'title': 'Mortal Dash', 'name': 'mortal-dash', 'folder': 'Mortal Dash', 'stage_xml': 'V background',
        'stage': 'fmn-vground', 'bg': ('stages/Vground/Vground.png', 'fmn/vground'),
        'chars': {'V': ('fmn-v', 'dad', False), 'BF-drone': ('fmn-bf-drone', 'boyfriend', True)},
        'chart_chars': {'V': 'fmn-v', 'BF-Drone': 'fmn-bf-drone'},
        'voices': {'Voices-BFDrone.ogg': 'Voices-Player.ogg', 'Voices-V.ogg': 'Voices-Opponent.ogg'},
        'intro_steps': 10, 'hold_freeze': True,
        'max_zoom': 1.2,  # "Camera Zoom" a 1,2 en el tramo de las barras de cine (3:34)
        'week_icon': 'fmn-v',
    },
    {
        'title': 'Red Terror', 'name': 'red-terror', 'folder': 'Red Terror', 'stage_xml': 'Doll House',
        'stage': 'fmn-doll-house', 'bg': ('stages/Doll/Doll House.png', 'fmn/doll-house'),
        'chars': {'Doll': ('fmn-doll', 'dad', False), 'BF-drone': ('fmn-bf-drone', 'boyfriend', True)},
        'chart_chars': {'Doll': 'fmn-doll', 'BF-Drone': 'fmn-bf-drone'},
        'voices': {'Voices-BF-Drone.ogg': 'Voices-Player.ogg', 'Voices-V.ogg': 'Voices-Opponent.ogg'},
        'intro_steps': 8, 'hold_freeze': True,
        # entrada a 1,05 y los "Add Camera Zoom" de antes de la primera nota se suman (hasta +0,27)
        'max_zoom': 1.35, 'week_icon': 'fmn-doll',
    },
]
DEAD = 'fmn-bf-drone-dead'

copied = []
report = []


def src(*parts):
    return os.path.join(SRC, *parts)


def dst(rel):
    return os.path.join(SHARED, *rel.split('/'))


def write_json(rel, value):
    cn.write_json(dst(rel), value)
    copied.append(dst(rel))


# ------------------------------------------------------------------ comun
def port_common():
    # flechas (Codename: images/game/notes/default) y chispazos (images/game/splashes/default + data/splashes/default.xml)
    cn.copy_file(src('images', 'game', 'notes', 'default.png'), dst('images/fmn/notes.png'))
    cn.copy_xml(src('images', 'game', 'notes', 'default.xml'), dst('images/fmn/notes.xml'), 'notes.png')
    cn.copy_file(src('images', 'game', 'splashes', 'default.png'), dst('images/fmn/noteSplashes.png'))
    cn.copy_xml(src('images', 'game', 'splashes', 'default.xml'), dst('images/fmn/noteSplashes.xml'), 'noteSplashes.png')
    copied.extend(dst(p) for p in ('images/fmn/notes.png', 'images/fmn/notes.xml', 'images/fmn/noteSplashes.png',
                                   'images/fmn/noteSplashes.xml'))
    write_json('images/fmn/noteSplashes.json', splash_config())
    for mod_icon, name in ICONS.items():
        cn.copy_file(src('images', 'icons', mod_icon + '.png'), dst('images/icons/icon-%s.png' % name))
        copied.append(dst('images/icons/icon-%s.png' % name))
    # game over de Codename: musica gameOver, sonido gameOverSFX y, al reintentar, gameOverEnd (Psych lo toca de music/)
    for folder, name, out in [('music', 'gameOver', 'music/fmn/gameOver.ogg'),
                              ('sounds', 'gameOverSFX', 'sounds/fmn/gameOverSFX.ogg'),
                              ('sounds', 'gameOverEnd', 'music/fmn/gameOverEnd.ogg')]:
        how = cn.convert_audio(src(folder, name + '.ogg'), dst(out))
        copied.append(dst(out))
        if how != 'copiado':
            report.append('%s: %s a OGG Vorbis' % (out, how))


def splash_config():
    """data/splashes/default.xml del mod (dos chispazos por direccion, 24 fps, escala 1) en el JSON de Psych 1.0.
    Codename centra el chispazo en su flecha (x + (ancho flecha - ancho chispazo) / 2); Psych lo pone en
    flecha.x - 112 * 0,95 y flecha.y - 112 con offset 10 + el del JSON: para centrar uno de W x H en el hueco de
    112 px, offset = (W / 2 - 171,4, H / 2 - 177)."""
    frames = {}
    for sub in tf.read_sparrow(src('images', 'game', 'splashes', 'default.xml')):
        name = sub['name'].rstrip('0123456789')
        if name not in frames:
            frames[name] = (float(sub.get('frameWidth', sub['width'])), float(sub.get('frameHeight', sub['height'])))
    anims = {}
    for variant in (1, 2):
        for data, color in enumerate(('purple', 'blue', 'green', 'red')):
            prefix = 'note impact %d %s' % (variant, color)
            w, h = frames[prefix]
            key = color if variant == 1 else color + str(variant)
            anims[key] = {'name': key, 'noteData': data + (variant - 1) * 4, 'prefix': prefix, 'indices': [],
                          'offsets': [round(w / 2 - 171.4, 1), round(h / 2 - 177, 1)], 'fps': [24, 24]}
    return {'animations': anims, 'scale': 1, 'allowRGB': False, 'allowPixel': False, 'rgb': None}


# ------------------------------------------------------------------ personajes
def port_character(xml_name, out_name, slot, psych_player, max_zoom, tmp):
    """XML de personaje del mod -> characters/<out_name>.json (cn.convert_character) y su atlas en
    images/characters/fmn/ (reducido hasta lo que se ve, si ahorra, y reempaquetado sin perdida)."""
    xml_path = src('data', 'characters', xml_name + '.xml')
    root = ET.parse(xml_path).getroot()
    sheet = root.get('sprite', xml_name)
    atlas_dir = os.path.join(tmp, out_name)
    os.makedirs(atlas_dir, exist_ok=True)
    image = out_name  # un atlas por personaje: la version del escenario de Uzi va a otra escala (y reduccion)
    shutil.copyfile(src('images', 'characters', sheet + '.png'), os.path.join(atlas_dir, image + '.png'))
    cn.copy_xml(src('images', 'characters', sheet + '.xml'), os.path.join(atlas_dir, image + '.xml'))
    root.set('sprite', image)
    root.set('icon', root.get('icon', 'Bf-Drone' if xml_name.lower().startswith('bf-drone') else xml_name))
    xml_tmp = os.path.join(tmp, out_name + '.xml')
    ET.ElementTree(root).write(xml_tmp, encoding='utf-8')
    scale = float(root.get('scale', 1)) * (slot['scale'][0] if slot else 1)
    factor = tf.fit_factor(scale, max_zoom)
    data, conv = cn.convert_character(
        xml_tmp, atlas_dir, image_prefix='characters/fmn/', slot=slot, psych_player=psych_player,
        icon_names=ICONS, texture_factor=factor, out_images_dir=os.path.join(SHARED, 'images'))
    if root.get('color') is None:
        data['healthbar_colors'] = NO_COLOR
    write_json('characters/%s.json' % out_name, data)
    png, xml = dst('images/characters/fmn/%s.png' % image), dst('images/characters/fmn/%s.xml' % image)
    for sheet_name, fit in conv['texture']:
        report.append('%s: %s' % (out_name, tf.describe(sheet_name, fit)))
    keep = sorted({a['name'] for a in data['animations']})
    info = at.repack_sparrow(png, xml, png, xml, keep=keep)
    report.append('%s: %s' % (out_name, at.describe(image + ' (reempaquetado)', info)))
    copied.extend([png, xml])
    return data


def char_max_zoom(out_name):
    """Zoom maximo con el que se ve un personaje: el de la cancion mas cercana de las que lo usan."""
    zooms = [s['max_zoom'] for s in SONGS for _mod, (name, _slot, _pl) in s['chars'].items() if name == out_name]
    return max(zooms) if zooms else 1.0


# ------------------------------------------------------------------ canciones
def load_chart(song_dir):
    chart = cn.read_json(os.path.join(song_dir, 'charts', 'hard.json'))
    events = list(chart.get('events') or [])
    extra = cn.read_json(os.path.join(song_dir, 'events.json'))
    events += extra['events'] if isinstance(extra, dict) else extra
    meta = cn.read_json(os.path.join(song_dir, 'meta.json'))
    events.sort(key=lambda e: e['time'])
    return chart, events, meta


def port_song(song, tmp):
    name = song['name']
    song_dir = src('songs', song['folder'])
    stage = cn.read_stage(src('data', 'stages', song['stage_xml'] + '.xml'))
    done = set()
    for xml_name, (out_name, slot_name, psych_player) in song['chars'].items():
        if out_name in done or os.path.exists(os.path.join(tmp, out_name + '.done')):
            continue
        port_character(xml_name, out_name, stage['slots'][slot_name], psych_player, char_max_zoom(out_name), tmp)
        open(os.path.join(tmp, out_name + '.done'), 'w').close()
        done.add(out_name)

    chart, events, meta = load_chart(song_dir)
    lines = chart['strumLines']
    player = next(i for i, l in enumerate(lines) if l.get('position') == 'boyfriend')
    opponent = next(i for i, l in enumerate(lines) if l.get('position') == 'dad')
    length = cn.probe(os.path.join(song_dir, 'song', 'Inst.ogg'))['duration'] * 1000
    out, extras, stats = cn.convert_chart(
        chart, events, song=song['title'], player=player, opponent=opponent, bpm=meta.get('bpm', 120),
        stage=song['stage'], player1=song['chart_chars'][lines[player]['characters'][0]],
        player2=song['chart_chars'][lines[opponent]['characters'][0]], end_time=length,
        extra={'arrowSkin': 'fmn/notes', 'splashSkin': 'fmn/noteSplashes', 'disableNoteRGB': True,
               'gameOverChar': DEAD, 'gameOverSound': 'fmn/gameOverSFX', 'gameOverLoop': 'fmn/gameOver',
               'gameOverEnd': 'fmn/gameOverEnd'})
    if extras:
        raise SystemExit('%s: strumlines de mas (%s): esta cancion no las tiene en el mod' % (name, list(extras)))
    write_json('data/%s/%s-hard.json' % (name, name), out)

    # fondo: <sprite> del XML (Codename lo escala desde su centro, sin updateHitbox), reducido hasta lo que se ve
    node = next(n for n in stage['root'] if n.tag == 'sprite')
    sx = float(node.get('scalex', node.get('scale', 1)))
    sy = float(node.get('scaley', node.get('scale', 1)))
    fit = tf.fit_image(src('images', song['bg'][0]), dst('images/%s.png' % song['bg'][1]),
                       tf.fit_factor(max(sx, sy), song['max_zoom']))
    copied.append(dst('images/%s.png' % song['bg'][1]))
    report.append('%s: %s' % (name, tf.describe(song['bg'][1], fit)))
    (w0, h0), (w1, h1) = fit['before'], fit['after']
    fx, fy = w1 / w0, h1 / h0
    background = {
        'image': song['bg'][1],
        # mismo centro que en Codename: x + W/2 (la imagen nueva gira y escala desde su centro, como la original)
        'x': round(float(node.get('x', 0)) + w0 / 2 - w1 / 2, 3),
        'y': round(float(node.get('y', 0)) + h0 / 2 - h1 / 2, 3),
        'scaleX': round(sx / fx, 6), 'scaleY': round(sy / fy, 6),
    }

    def pos(slot):
        s = stage['slots'][slot]
        return [s['x'], s['y']]
    write_json('stages/%s.json' % song['stage'], {
        'directory': '', 'defaultZoom': stage['zoom'], 'isPixelStage': False, 'stageUI': 'normal',
        'hide_girlfriend': True, 'boyfriend': pos('boyfriend'), 'opponent': pos('dad'), 'girlfriend': pos('girlfriend'),
        'camera_boyfriend': [0, 0], 'camera_opponent': [0, 0], 'camera_girlfriend': [0, 0], 'camera_speed': 1,
    })
    bf_node = stage['slots']['boyfriend']['node']
    dad_node = stage['slots']['dad']['node']
    write_json('data/%s/fmn.json' % name, {
        'stageZoom': stage['zoom'],
        'introSteps': song['intro_steps'],
        'holdFreeze': song['hold_freeze'],
        'beatsPerMeasure': meta.get('beatsPerMeasure', 4),
        'strumRatios': {'player': lines[player].get('strumLinePos', 0.75),
                        'opponent': lines[opponent].get('strumLinePos', 0.25)},
        'background': background,
        'bfAngle': float(bf_node.get('angle', 0)) if bf_node is not None else 0,
        'dadAngle': float(dad_node.get('angle', 0)) if dad_node is not None else 0,
    })

    for f, out_file in [('Inst.ogg', 'Inst.ogg')] + list(song['voices'].items()):
        how = cn.convert_audio(os.path.join(song_dir, 'song', f), os.path.join(SONGS_DIR, name, out_file))
        copied.append(os.path.join(SONGS_DIR, name, out_file))
        if how != 'copiado':
            report.append('%s/%s: %s a OGG Vorbis' % (name, out_file, how))
    used = sorted({e['name'] for e in events})
    print('%s: %d notas, %d eventos (%d tras el final), BPM %s, %d secciones; eventos: %s' % (
        song['title'], stats['notes'], stats['events'], stats['skipped_events'], stats['bpm_changes'],
        stats['sections'], ', '.join(used)))


def port_dead(tmp):
    """BF-Drone-dead: Codename lo crea en el game over con isPlayer y solo su escala (1,3), sin la del hueco."""
    stage = cn.read_stage(src('data', 'stages', 'V background.xml'))
    slot = dict(stage['slots']['boyfriend'], scale=[1.0, 1.0])
    port_character('BF-Drone-dead', DEAD, slot, True, 1.2, tmp)


def port_week():
    def color(hex_color):
        h = hex_color.lstrip('#')
        return [int(h[i:i + 2], 16) for i in (0, 2, 4)]
    metas = {s['name']: cn.read_json(src('songs', s['folder'], 'meta.json')) for s in SONGS}
    write_json('weeks/fp_funky_murder_night.json', {
        'songs': [[s['title'], s['week_icon'], color(metas[s['name']].get('color', '#FFFFFF'))] for s in SONGS],
        'weekCharacters': ['', 'bf', 'gf'],
        'weekBackground': 'stage',
        'storyName': 'Funky Murder Night',
        'weekBefore': '',
        'weekName': 'Funky Murder Night',
        'startUnlocked': True,
        'difficulties': '',
        'hideStoryMode': True,
        'hideFreeplay': False,
    })


def register():
    names = []
    for s in SONGS:
        cn.add_to_list(os.path.join(LISTS, 'data', 'stageList.txt'), s['stage'])
        for out_name, _slot, _pl in s['chars'].values():
            if out_name not in names:
                names.append(out_name)
    for n in names + [DEAD]:
        cn.add_to_list(os.path.join(LISTS, 'data', 'characterList.txt'), n)
    cn.add_to_list(os.path.join(LISTS, 'weeks', 'weekList.txt'), 'fp_funky_murder_night')


def main():
    if not os.path.isdir(SRC):
        raise SystemExit('No existe la carpeta del mod: ' + SRC)
    port_common()
    with tempfile.TemporaryDirectory(prefix='fmn_') as tmp:
        for song in SONGS:
            port_song(song, tmp)
        port_dead(tmp)
    port_week()
    register()
    for line in report:
        print('  ' + line)
    total = sum(os.path.getsize(p) for p in set(copied) if os.path.exists(p))
    print('%d archivos, %.1f MB' % (len(set(copied)), total / 1048576))


if __name__ == '__main__':
    main()
