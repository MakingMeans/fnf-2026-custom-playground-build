"""Importa canciones de Bikini Horrors (mod de Codename Engine, carpeta sponge) y las piezas comunes del mod.

Uso:  python tools/ports/bikini_horrors.py [carpeta mods/bikini-horrors del mod] [--only=powerscaling,paracetamol]
                                           [--screen-scale 1.5] [--register]
      (por defecto <MODS>/bikini-horrors (antes sponge)/mods/bikini-horrors)
Necesita Pillow y el ffmpeg de Krita (tools/ports/codename.py). Es idempotente.
  --register  solo anade escenarios y personajes a stageList/characterList y la semana a weekList.txt (listas
              compartidas: se hace aparte, con el candado de compilar si hay otra linea de trabajo a la vez)

Hoy: Powerscaling, Paracetamol, Rempalago, Trick or Trouble, SteamUnlocked, Barnacles y, desde el 18/12/2026, Miles de
Likes, Pop-a-Corn, Sorry Missclick y Flintstone (charts/hard.json). La logica va en Haxe:
  source/states/stages/BikiniStage.hx           lo comun del mod (songs/PlayScripts.hx, holdNoteAnim.hx, eventos de
                                                data/events/, pausa data/states/pauseMenu.hx, game over
                                                data/scripts/customGameOver.hx, titulos de ventana)
  source/states/stages/objects/BikiniHUD.hx     textos KrabbyPatty, calificaciones y lo de la barra de vida
  source/substates/BikiniPauseSubState.hx       la pausa
  source/states/stages/PowerscalingStage.hx     escenario "bob_cave"
  source/states/stages/ParacetamolStage.hx      escenario "paracetamol"
  source/states/stages/RempalagoStage.hx        escenario "karate" (6 teclas)
  source/states/stages/MilesDeLikesStage.hx     escenario "bite" (barra de YouTube, sustos)
  source/states/stages/PopACornStage.hx         escenario "circus" (CRT, reloj)
  source/states/stages/SorryMissclickStage.hx   escenario "missclick" (tripulantes, reunion, flechas que botan)
  source/states/stages/FlintstoneStage.hx       escenario "semen" (pixel, camara de fondo, barro)
Una cancion nueva: una entrada en SONGS con su funcion de escenario, su clase que
herede de BikiniStage y lo que necesite de comun en COMMON_* (shaders, pieles de notas, sonidos...).

Lo que escribe:
  Comun (images/bikini/, music/bikini/, sounds/bikini/, shaders/bikini-*.frag, assets/fonts/bikini-krabbypatty.otf):
    images/bikini/notes/<piel>    flechas del mod (default; rempalago es la de 6 teclas)
    images/bikini/score/          calificaciones y numeros del combo (game/score del mod)
    images/bikini/pause/          dibujos de la pausa; images/bikini/vignette (evento Screen Vignette)
    music/bikini/                 breakfast (pausa), gameOver y gameOverEnd (game over normal de Codename)
    sounds/bikini/gameOverSFX
  Por cancion:
    data/<cancion>/<cancion>-hard.json   chart (Codename -> psych_v1; eventos como "CNE <nombre>" [params JSON])
    data/<cancion>/extra-singers.json     strumlines que cantan sin ser ni jugador ni rival (ExtraSingers.hx)
    data/<cancion>/bikini.json            configuracion que lee BikiniStage (titulo de ventana, descripcion de la
                                          pausa, eventos usados, videos, texturas reducidas o recortadas, game over)
    data/<cancion>/songcard.json          rotulo de la cancion (sin cuenta atras)
    characters/<cancion>-*.json + images/characters/<cancion>/   personajes
    stages/bikini-<escenario>.json + images/<cancion>/<escenario>/   escenario
    songs/<cancion>/ (Inst, Voices), assets/videos/<cancion>/
  Semana: weeks/fp_bikini_horrors.json (solo Freeplay).

Texturas (regla del usuario, 17/11/2026): cada imagen se reduce como mucho hasta la resolucion a la que se ve (escala
x zoom maximo de su camara mientras se ve; texture_fit.py). Las imagenes sueltas ademas se recortan al rectangulo
que tiene algo dibujado (sin perdida): BikiniStage coloca el recorte donde estaba (bikini.json "textures").
"""
import json
import os
import re
import shutil
import sys
import tempfile
import xml.etree.ElementTree as ET

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import codename as cn  # noqa: E402
import texture_fit as tf  # noqa: E402
from PIL import Image  # noqa: E402
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/, para mods_root
from mods_root import mod_dir  # noqa: E402  (carpeta de los mods de origen, solo lectura)

Image.MAX_IMAGE_PIXELS = None

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SHARED = os.path.join(ROOT, 'assets', 'base_game', 'shared')
SONGS_DIR = os.path.join(ROOT, 'assets', 'base_game', 'songs')
LISTS = os.path.join(ROOT, 'assets', 'shared')
FONTS = os.path.join(ROOT, 'assets', 'fonts')
VIDEOS = os.path.join(ROOT, 'assets', 'videos')

args = sys.argv[1:]
SCREEN_SCALE = 1.0
if '--screen-scale' in args:
    i = args.index('--screen-scale')
    SCREEN_SCALE = float(args[i + 1])
    del args[i:i + 2]
REGISTER = '--register' in args
if REGISTER:
    args.remove('--register')
#: Pool-Parti sale de una version posterior del mod (<MODS>/bikini-horrors): con --no-common no se tocan las piezas comunes de la otra.
COMMON = '--no-common' not in args
if not COMMON:
    args.remove('--no-common')
ONLY = None
for a in list(args):
    if a.startswith('--only='):
        ONLY = [s.strip() for s in a[len('--only='):].split(',') if s.strip()]
        args.remove(a)
SRC = args[0] if args else mod_dir('sponge') + '/mods/bikini-horrors'

copied = []
report = []


def src(*parts):
    return os.path.join(SRC, *parts)


def dst(rel):
    return rel if os.path.isabs(rel) else os.path.join(SHARED, *rel.split('/'))


def copy(source, rel):
    path = dst(rel)
    cn.copy_file(source, path)
    copied.append(path)
    return path


def write_json(rel, value):
    path = dst(rel)
    cn.write_json(path, value)
    copied.append(path)


def convert_sound(source, rel):
    how = cn.convert_audio(source, dst(rel))
    copied.append(dst(rel))
    if how != 'copiado':
        report.append('%s: %s a OGG Vorbis' % (rel, how))


# ------------------------------------------------------------------ comun del mod
#: Pieles de flechas (images/game/notes/<piel> del mod -> images/bikini/notes/<piel>).
COMMON_NOTE_SKINS = ['default', 'rempalago']
#: Shaders de los eventos (Bloom/Saturation/Contrast Effect) y de las canciones de aqui: shaders/bikini-<nombre>.frag.
COMMON_SHADERS = ['bloom', 'saturation', 'red', 'yellow', 'splitScreen', 'dissolve']
#: Iconos del mod -> icon-bikini-<nombre> (Psych: 2 cuadros; los del mod ya lo son).
COMMON_ICONS = ['icon-fleetway', 'icon-bubbleman', 'icon-ketchup', 'icon-krabity', 'icon-perlita', 'icon-tmk',
                'icon-shaggybob', 'icon-shaggynight', 'icon-mattbob', 'icon-mattnight', 'icon-zarrior', 'nothing']
FONT = 'bikini-krabbypatty.otf'


def fix_shader(text):
    """Arreglos para el GLSL 1.20 de Psych (los mismos que dustin.py)."""
    text = text.replace('1.0 / quality', '1.0 / float(quality)').replace('(i / quality)', '(i / float(quality))')
    return text


def port_splash():
    """La chispa por defecto del motor (Codename 1.1: assets/data/splashes/default.xml, que esta en el motor y no en el mod) -> images/bikini/splashes/
    default y su .json de Psych, con los offsets como en gorefield.py: port_splash (29/12/2026)."""
    engine = os.path.join(os.path.dirname(os.path.dirname(SRC)), 'assets')
    root = ET.parse(os.path.join(engine, 'data', 'splashes', 'default.xml')).getroot()
    base = os.path.join(engine, 'images', *root.get('sprite').split('/'))
    rel = 'images/bikini/splashes/default'
    copy(base + '.png', rel + '.png')
    cn.copy_xml(base + '.xml', dst(rel + '.xml'), 'default.png')
    copied.append(dst(rel + '.xml'))
    subs = tf.read_sparrow(base + '.xml')
    strums = tf.read_sparrow(src('images', 'game', 'notes', 'default.xml'))
    animations = {}
    for strum in root.findall('strum'):
        data = int(strum.get('id'))
        arrow = next(s for s in strums if s['name'].startswith(('arrowLEFT', 'arrowDOWN', 'arrowUP', 'arrowRIGHT')[data]))
        sw, sh = (v * 0.7 for v in tf._frame_size(arrow))
        for k, anim in enumerate(strum.findall('anim')):
            fw, fh = tf._frame_size(next(s for s in subs if s['name'].startswith(anim.get('anim'))))
            name = ('purple', 'blue', 'green', 'red')[data] + ('' if k == 0 else str(k + 1))
            fps = int(float(anim.get('fps', 24)))
            animations[name] = {
                'noteData': data + 4 * k, 'prefix': anim.get('anim'), 'name': name, 'indices': [], 'fps': [fps, fps],
                'offsets': [round((fw - sw) / 2 + float(anim.get('x', 0)) - 0.95 * 112 - 10, 2),
                            round((fh - sh) / 2 + float(anim.get('y', 0)) - 112 - 10, 2)],
            }
    write_json(rel + '.json', {'animations': animations, 'allowRGB': False, 'allowPixel': False, 'scale': 1,
                               'modAlpha': float(root.get('alpha', 1))})


def port_common():
    port_splash()
    for skin in COMMON_NOTE_SKINS:
        copy(src('images', 'game', 'notes', skin + '.png'), 'images/bikini/notes/%s.png' % skin)
        out = dst('images/bikini/notes/%s.xml' % skin)
        cn.copy_xml(src('images', 'game', 'notes', skin + '.xml'), out, skin + '.png')
        # rempalago: "purple head0000" -> "purple0000" (Psych busca "<color>0" para la cabeza de la nota)
        with open(out, encoding='utf-8') as f:
            text = f.read()
        fixed = re.sub(r'name="(\w+) head(\d{4})"', r'name="\1\2"', text)
        if fixed != text:
            with open(out, 'w', encoding='utf-8', newline='\n') as f:
                f.write(fixed)
        copied.append(out)
    for name in ['sick', 'good', 'bad', 'shit', 'combo'] + ['num%d' % i for i in range(10)]:
        copy(src('images', 'game', 'score', name + '.png'), 'images/bikini/score/%s.png' % name)
    copy(src('images', 'vignette.png'), 'images/bikini/vignette.png')
    for name in ('pause_note', 'pause_box', 'starved_pause'):
        copy(src('images', 'menus', 'pause', name + '.png'), 'images/bikini/pause/%s.png' % name)
    convert_sound(src('music', 'breakfast.ogg'), 'music/bikini/breakfast.ogg')
    convert_sound(src('music', 'gameOver.ogg'), 'music/bikini/gameOver.ogg')
    convert_sound(src('sounds', 'gameOverEnd.ogg'), 'music/bikini/gameOverEnd.ogg')  # Psych lo toca con Paths.music
    convert_sound(src('sounds', 'gameOverSFX.ogg'), 'sounds/bikini/gameOverSFX.ogg')
    for name in COMMON_SHADERS:
        text = fix_shader(open(src('shaders', name + '.frag'), encoding='utf-8-sig').read())
        path = dst('shaders/bikini-%s.frag' % name)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        if name == 'splitScreen' and os.path.exists(path) and 'iView' in open(path, encoding='utf-8').read():
            continue  # el arreglo de Paracetamol (iView, 16/12/2026) no se pisa con el del mod
        with open(path, 'w', encoding='utf-8', newline='\n') as f:
            f.write(text)
        copied.append(path)
    for icon in COMMON_ICONS:
        copy_icon(icon)
    path = os.path.join(FONTS, FONT)
    cn.copy_file(src('fonts', 'KrabbyPatty.otf'), path)
    copied.append(path)


def icon_name(mod_icon):
    """icon-fleetway -> bikini-fleetway; nothing -> bikini-nothing."""
    return 'bikini-' + (mod_icon[len('icon-'):] if mod_icon.startswith('icon-') else mod_icon)


def copy_icon(mod_icon):
    path = src('images', 'icons', mod_icon + '.png')
    im = Image.open(path).convert('RGBA')
    if im.size[0] > im.size[1] * 2:  # Psych: 2 cuadros
        im = im.crop((0, 0, im.size[1] * 2, im.size[1]))
    out = dst('images/icons/icon-%s.png' % icon_name(mod_icon))
    os.makedirs(os.path.dirname(out), exist_ok=True)
    im.save(out)
    copied.append(out)


# ------------------------------------------------------------------ chart
def load_chart(song_dir, difficulty='hard', reverse_ties=False):
    """(chart, eventos, meta). reverse_ties: los eventos del mismo instante, del ultimo al primero, que es como los lanza
    Codename (los ordena de mayor a menor tiempo sin desordenar los iguales y los saca por el final con pop()). Se nota en
    Flintstone (21,9 s: la saturacion a 0,1 y a 1 a la vez; gana la que el chart trae primero) y en las letras de Sorry
    Missclick (la "A" va antes que su desplazamiento)."""
    chart = cn.read_json(os.path.join(song_dir, 'charts', difficulty + '.json'))
    events = list(chart.get('events') or [])
    events_path = os.path.join(song_dir, 'events.json')
    if os.path.exists(events_path):
        extra = cn.read_json(events_path)
        events += (extra.get('events') or []) if isinstance(extra, dict) else (extra or [])
    meta_path = os.path.join(song_dir, 'meta.json')
    meta = cn.read_json(meta_path) if os.path.exists(meta_path) else {}
    if reverse_ties:
        events.reverse()
        events.sort(key=lambda e: e['time'])
        return chart, events, meta
    # a la vez, "Change Character" antes que lo demas: un "Play Animation" del mismo instante es para el personaje nuevo
    # (Paracetamol: "phrase" de whatswrong, "sienten" de la abuela Jorgi; el chart los trae antes del cambio)
    events.sort(key=lambda e: (e['time'], e['name'] != 'Change Character'))
    return chart, events, meta


def make_event_hook(song, char_names, lines):
    """"Change Character" ([strumline, personaje]) pasa al de Psych si la strumline es bf/dad/gf; si es otra, queda
    como "CNE Change Character" [indice, personaje nuevo]. Las letras ("Lyrics" Add Text) pasan al ingles con
    song['lyrics']. Lo demas, como Codename."""
    names = {k.lower(): v for k, v in char_names.items()}
    lyrics = song.get('lyrics', {})

    def hook(e):
        p = e['params']
        if e['name'] == 'Change Character' and len(p) >= 2:
            char = names.get(str(p[1]).lower())
            if char is None:
                report.append('%s: Change Character a "%s" (%d ms) sin personaje: fuera' % (song['name'], p[1], e['time']))
                return []
            target = lines.get(int(p[0]))
            if target is not None:
                # lazy_chars: Psych no lo precarga; LazyCharacters carga cada personaje poco antes y suelta los viejos
                return [['Bikini Change Character' if song.get('lazy_chars') else 'Change Character', target, char]]
            return [['CNE Change Character', json.dumps([int(p[0]), char]), '']]
        if e['name'] == 'Lyrics' and len(p) >= 2 and p[0] == 'Add Text' and p[1] in lyrics:
            p = list(p)
            p[1] = lyrics[p[1]]
            return [['CNE Lyrics', json.dumps(p, separators=(',', ':'), ensure_ascii=False), '']]
        return None
    return hook


def port_chart(song):
    song_dir = src('songs', song['folder'])
    chart, events, meta = load_chart(song_dir, reverse_ties=song.get('reverse_ties', False))
    if song.get('chart_pre'):
        song['chart_pre'](song, chart)
    length = cn.probe(os.path.join(song_dir, 'song', 'Inst.ogg'))['duration'] * 1000
    lines = dict(song['lines'])
    out, extras, stats = cn.convert_chart(
        chart, events, song=song['title'], player=song['player'], opponent=song['opponent'],
        bpm=meta.get('bpm', chart.get('bpm', 120)), stage=song['stage'], player1=song['player1'],
        player2=song['player2'], gf=song.get('gf', 'gf'), note_types=song.get('note_types', {}),
        event_hook=make_event_hook(song, song['char_names'], lines), end_time=length,
        # sin disableNoteRGB: las flechas del mod ya traen color (BikiniStage les quita el tinte), pero los chispazos
        # son los de Psych, que se tintan como las notas normales (Codename usaba sus chispazos de colores)
        extra={'arrowSkin': song.get('note_skin', 'bikini/notes/default'), 'splashSkin': ''})
    if song.get('chart_fix'):
        song['chart_fix'](song, chart, out, extras)
    name = song['name']
    write_json('data/%s/%s-hard.json' % (name, name), out)
    rename = {i: 'line%d' % i for i in extras}
    singers = cn.write_extra_singers(dst('data/%s/extra-singers.json' % name), extras, rename)
    if singers:
        copied.append(dst('data/%s/extra-singers.json' % name))
    used = list(dict.fromkeys(e['name'] for e in events))
    # los filtros de los efectos van por orden de aparicion en el chart tal cual, tambien con reverse_ties (Pop-a-Corn salia oscura: 29/12/2026)
    raw = list(dict.fromkeys(e['name'] for e in chart.get('events') or [] if e['name'].endswith(' Effect')))
    fx = iter([n for n in raw if n in used] + [n for n in used if n.endswith(' Effect') and n not in raw])
    used = [next(fx) if n.endswith(' Effect') else n for n in used]
    stats['singers'] = {k: len(v) for k, v in (singers or {}).items()}
    return stats, used, meta, length, chart


# ------------------------------------------------------------------ personajes
def port_character(song, mod_name, info, stage, tmp):
    """El XML del mod a una carpeta temporal con sus atlas y codename.convert_character. Devuelve (nombre, camx/camy)."""
    out_name, slot_name, psych_player, max_zoom = info
    xml_path = src('data', 'characters', mod_name + '.xml')
    root = ET.parse(xml_path).getroot()
    atlas_root = src('images', 'characters')
    sheets = []
    for sheet in cn.character_sheets(root, mod_name):
        # sprite="rempalago/shaggybob" puede ser una carpeta con varios atlas (1, 2, 3): Codename los carga todos
        folder = os.path.join(atlas_root, sheet)
        if os.path.isdir(folder):
            sheets += [(sheet + '/' + f[:-4], sheet.replace('\\', '/').split('/')[-1] + '_' + f[:-4])
                       for f in sorted(os.listdir(folder)) if f.endswith('.xml')]
        else:
            sheets.append((sheet, sheet.replace('\\', '/').split('/')[-1]))
    atlas_dir = os.path.join(tmp, out_name)
    os.makedirs(atlas_dir, exist_ok=True)
    names = []
    for sheet, base_name in sheets:
        full = os.path.normpath(os.path.join(atlas_root, sheet))
        name = base_name.replace(' ', '_').lower()
        shutil.copyfile(full + '.png', os.path.join(atlas_dir, name + '.png'))
        cn.copy_xml(full + '.xml', os.path.join(atlas_dir, name + '.xml'))
        names.append(name)
    root.set('sprite', ','.join(names))
    for node in list(root):
        if node.tag in ('spritesheet', 'sheet'):
            root.remove(node)
    root.set('icon', root.get('icon', mod_name))
    xml_tmp = os.path.join(tmp, out_name + '.xml')
    ET.ElementTree(root).write(xml_tmp, encoding='utf-8')
    slot = stage['slots'][slot_name]
    pose = stage_pose(stage, mod_name)
    if pose is not None:
        # <char name="..."> del escenario: su sitio, escala y cameraOffset en vez de los del hueco (flip no: el evento del
        # mod crea el personaje con el isPlayer de la strumline)
        slot = dict(slot, scale=[pose['scale']] * 2, camxoffset=pose['camxoffset'], camyoffset=pose['camyoffset'])
        if song.get('start_pose'):
            # Stage.isCharFlipped: con pose propia, el volteado es el de la pose (false si no lo dice)
            slot['flip'] = pose['flip']
    scale = float(root.get('scale', 1)) * slot['scale'][0]
    factor = tf.fit_factor(scale, max_zoom, SCREEN_SCALE)
    icons = {i: icon_name(i) for i in COMMON_ICONS + song.get('icons', [])}
    data, conv = cn.convert_character(
        xml_tmp, atlas_dir, image_prefix='characters/%s/' % song['name'], slot=slot, psych_player=psych_player,
        icon_names=icons, texture_factor=factor, out_images_dir=os.path.join(SHARED, 'images'))
    write_json('characters/%s.json' % out_name, data)
    for sheet, fit in conv['texture']:
        copied.append(dst('images/characters/%s/%s.png' % (song['name'], sheet)))
        copied.append(dst('images/characters/%s/%s.xml' % (song['name'], sheet)))
        report.append('%s (%s): %s' % (out_name, mod_name, tf.describe(sheet, fit)))
    cam_offset = [float(root.get('camx', 0)) + slot['camxoffset'], float(root.get('camy', 0)) + slot['camyoffset']]
    if pose is not None:
        poses[out_name] = [pose['x'], pose['y']]
    scales[out_name] = scale
    return out_name, cam_offset, root.get('gameOverChar')


def stage_pose(stage, mod_name):
    """<char name="mod_name" x y scale camxoffset camyoffset/> del XML del escenario, o None."""
    for node in stage['root']:
        if node.tag == 'char' and node.get('name') == mod_name:
            def num(key, default):
                return float(node.get(key)) if node.get(key) is not None else default
            return {'x': num('x', 0), 'y': num('y', 0), 'scale': num('scale', 1), 'camxoffset': num('camxoffset', 0),
                    'camyoffset': num('camyoffset', 0), 'flip': node.get('flip') == 'true' or node.get('flipX') == 'true'}
    return None


#: Poses (<char name>) y escala de Codename (XML x pose o hueco) de los personajes de la cancion que se esta portando.
poses = {}
scales = {}


# ------------------------------------------------------------------ imagenes
def fit_loose(source, key, display_scale, zoom, textures, crop=True):
    """Imagen suelta a images/<key>.png: recortada al rectangulo con algo dibujado (alfa > 0) y reducida hasta la
    resolucion a la que se ve. En `textures[key]` queda {'f': [fx, fy], 'crop': [x, y], 'size': [ancho, alto]}
    (tamano original) para que BikiniStage la dibuje igual que el mod."""
    img = Image.open(source)
    img.load()
    if img.mode != 'RGBA':
        img = img.convert('RGBA')
    w, h = img.size
    box = img.getchannel('A').getbbox() if crop else None
    if box is None:
        box = (0, 0, w, h)
    part = img.crop(box)
    f = tf.fit_factor(display_scale, zoom, SCREEN_SCALE)
    pw, ph = part.size
    if f < 1:
        part = tf._resize(part, (max(1, int(round(pw * f))), max(1, int(round(ph * f)))))
    out = dst('images/%s.png' % key)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    part.save(out, compress_level=6)
    copied.append(out)
    fx, fy = part.size[0] / pw, part.size[1] / ph
    if box != (0, 0, w, h) or f < 1:
        textures[key] = {'f': [round(fx, 6), round(fy, 6)], 'crop': [box[0], box[1]], 'size': [w, h]}
        report.append('%s: %dx%d -> %dx%d (recorte %s, x%.3f), %.0f -> %.0f MB de textura' % (
            key, w, h, part.size[0], part.size[1], box, fx, w * h * 4 / 1048576, part.size[0] * part.size[1] * 4 / 1048576))


def fit_atlas(source_png, source_xml, key, display_scale, zoom, textures):
    f = tf.fit_factor(display_scale, zoom, SCREEN_SCALE)
    info = tf.fit_sparrow(source_png, source_xml, dst('images/%s.png' % key), dst('images/%s.xml' % key), f)
    copied.extend([dst('images/%s.png' % key), dst('images/%s.xml' % key)])
    if info['factor'] < 1:
        textures[key] = {'f': [round(info['factor'], 6)] * 2}
    report.append(tf.describe(key, info))


# ------------------------------------------------------------------ escenarios
def stage_bob_cave(song, textures):
    """Powerscaling, escenario "bob_cave" (data/stages/bob_cave.xml). La cueva (4 capas de 6683x8023 a 0.7) se ve con
    zoom 0.45-0.9 (+ "Add Camera Zoom" y "bops"): como mucho 1.0. El zoom de 2.5 del paso 1878 es en el espacio (la
    cueva queda tapada). El espacio (estrellas, galaxias, brillos) se ve a escala >= 1.25 y llega a ese 2.5: solo se
    recorta. Las vinetas van en panelCam: zoom maximo 0.9 (intro, bob-transform), 0.7 (keep-up), 0.6 (laugh)."""
    img = lambda *p: src('images', 'stages', 'bob_cave', *p)  # noqa: E731
    base = song['name'] + '/bob_cave/'
    for name in ('cave', 'emerald', 'no_se_xd', 'foreground'):
        fit_loose(img(name + '.png'), base + name, 0.7, 1.0, textures)
    fit_atlas(img('patrisio.png'), img('patrisio.xml'), base + 'patrisio', 0.7, 1.0, textures)
    fit_loose(img('trans.png'), base + 'trans', 1, 1, textures, crop=False)
    for i in range(8):
        fit_loose(img('space', '%d.png' % i), base + 'space/%d' % i, 1.25, 2.5, textures)
    for name, scale, zoom in (('intro', 1, 0.9), ('keep-up', 1, 0.7), ('laugh', 1, 0.6), ('bob-transform', 1, 0.9),
                              ('bf-transform', 0.5, 0.9), ('tartar-sauce', 0.5, 0.9)):
        fit_loose(img('renders', name + '.png'), base + 'renders/' + name, scale, zoom, textures)


def stage_paracetamol(song, textures):
    """Paracetamol, escenario "paracetamol" (data/stages/paracetamol.xml). Zoom de la camara 0.35-0.65 (+ "Add Camera
    Zoom" de 0.07 y "bops" al principio): como mucho 0.8; mientras se ven las letras de apendicitis (pasos 1640-1896),
    los pilares (2032-2431 y 2431-2688) y la luz roja, 0.6 + 0.1 de margen. El portatil, la barra y el susto van a
    pantalla completa (sin reducir)."""
    img = lambda *p: src('images', 'stages', 'paracetamol', *p)  # noqa: E731
    base = song['name'] + '/stage/'
    fit_loose(img('paracetamol.png'), base + 'paracetamol', 1, 0.8, textures)
    fit_loose(img('suelo.png'), base + 'suelo', 0.5, 0.8, textures)
    fit_loose(img('luzroja.png'), base + 'luzroja', 1, 0.7, textures)
    for i, scale in ((1, 1.2), (2, 1), (3, 0.8), (4, 0.65)):
        fit_loose(img('pilares_%d.png' % i), base + 'pilares_%d' % i, scale, 0.7, textures)
    fit_atlas(img('apendicitis.png'), img('apendicitis.xml'), base + 'apendicitis', 1, 0.7, textures)
    fit_atlas(img('pilars_move.png'), img('pilars_move.xml'), base + 'pilars_move', 1.2, 0.7, textures)
    for name in ('laptop_default', 'default_bar', 'blackblack', 'parajump', 'perlita'):
        copy(img(name + '.png'), 'images/%s%s.png' % (base, name))
    # antibioticos (galletaMaria, pasos 1328-1536): en el hueco del portatil, con su escala de antibioticos.json
    for f in sorted(os.listdir(img('antibioticos'))):
        if f.endswith('.png'):
            copy(img('antibioticos', f), 'images/%santibioticos/%s' % (base, f))
        elif f.endswith('.xml'):
            cn.copy_xml(img('antibioticos', f), dst('images/%santibioticos/%s' % (base, f)), f[:-4] + '.png')
            copied.append(dst('images/%santibioticos/%s' % (base, f)))
    write_json('data/%s/antibioticos.json' % song['name'], cn.read_json(src('data', 'config', 'antibioticos.json')))
    convert_sound(src('sounds', 'paracetamol_shiny.ogg'), 'sounds/bikini/paracetamol_shiny.ogg')


def stage_karate(song, textures):
    """Rempalago, escenario "karate" (data/stages/karate.xml). Zoom de la camara 0.7-1.66 ("Camera Zoom" directo al
    principio): 1.7, sin reducir (las imagenes son pequenas; solo se recortan). round2 y la jeepeta van al HUD."""
    img = lambda *p: src('images', 'stages', 'karate', *p)  # noqa: E731
    base = song['name'] + '/stage/'
    for name in ('sol', 'indiefondo', 'torre', 'montes', 'montes2', 'indiepiedras', 'suelo2', 'indietierradetras',
                 'suelo', 'indietierra'):
        fit_loose(img(name + '.png'), base + name, 1, 1.7, textures)
    copy(img('round2.png'), 'images/%sround2.png' % base)
    copy(img('la jeepeta.png'), 'images/%sjeepeta.png' % base)


def copy_image(rel_src, key):
    """images/<rel_src>(.png y .xml si es atlas) del mod -> images/<key>."""
    png = src('images', *rel_src.split('/')) + '.png'
    copy(png, 'images/%s.png' % key)
    xml = png[:-4] + '.xml'
    if os.path.exists(xml):
        out = dst('images/%s.xml' % key)
        cn.copy_xml(xml, out, key.split('/')[-1] + '.png')
        copied.append(out)


def shrink_image(rel_src, key, factor):
    """Como copy_image (sin atlas), reducida a `factor`: el escenario la dibuja con escala 1/factor (degradados)."""
    im = Image.open(src('images', *rel_src.split('/')) + '.png').convert('RGBA')
    im = im.resize((max(1, round(im.width * factor)), max(1, round(im.height * factor))), Image.LANCZOS)
    out = dst('images/%s.png' % key)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    im.save(out, compress_level=6)
    copied.append(out)


def stage_tot(song, textures):
    """Trick or Trouble, escenario "tot" (data/stages/tot.xml). Zoom de la camara 0.4-0.9 casi siempre (1.5 un momento
    en la intro y +0.6/0.8 en los cambios de acto): imagenes a escala 1, sin reducir, solo recortadas. Lo que va en el
    HUD (reloj, CORRE, "yo soy el elegido") se copia tal cual. Tambien el HUD propio de la cancion (barra con "ulti",
    semaforo, ojos, contador de victimas), sus sonidos, la fuente y las notas GhostNote/HorrorNote."""
    base = song['name'] + '/stage/'
    for name in ('fondo', 'luz', 'fondo_blue', 'final/cielo', 'final/colina_2', 'final/colina_1', 'final/fondo_final',
                 'final/clockshine', 'title/act1', 'title/act2', 'title/act3', 'muelto'):
        fit_loose(src('images', 'stages', 'tot', *(name + '.png').split('/')), base + name.split('/')[-1], 1, 1.0,
                  textures)
    for name in ('spongesoul', 'IDLE', 'reloj', 'CORRE', 'elegido/yo', 'elegido/soy', 'elegido/el', 'elegido/elegido'):
        copy_image('stages/tot/' + name, base + name.split('/')[-1])
    hud = song['name'] + '/hud/'
    for rel in ('game/healthbar/semaforo/semaforo', 'game/healthbar/semaforo/PRESS', 'game/HOLA/dumped_eye',
                'game/HOLA/horror_eye', 'game/healthbar/tot/fire', 'game/healthbar/tot/healthBar',
                'game/healthbar/tot/healthBarFill', 'game/healthbar/tot/healthBarFondo',
                'game/healthbar/tot/healthBarUlti', 'game/healthbar/ulti/ulti', 'game/healthbar/ulti/ultiFill',
                'game/healthbar/ulti/ultiFondo'):
        copy_image(rel, hud + rel.split('/')[-1])
    for name in ('dumped', 'hallokill', 'horror', 'messenger', 'redMist', 'slendybob'):
        copy_image('killCount/' + name, hud + 'kill_' + name)
    for name in ('GhostNote', 'HorrorNote'):
        copy_image('game/notes/' + name, 'bikini/notes/' + name)
    for name in ('semaforo', 'semafoGO', 'naiu', 'crash', 'ghost_hit'):
        convert_sound(src('sounds', name + '.ogg'), 'sounds/bikini/%s.ogg' % name)
    path = os.path.join(FONTS, 'bikini-unutterable.otf')
    cn.copy_file(src('fonts', 'Unutterable-Regular.otf'), path)
    copied.append(path)


#: SteamUnlocked: (sprite, imagen en images/stages/basement/, escala, zoom maximo, atlas). Zoom: 0.45-0.55 (+0.1 de
#: "Add Camera Zoom" y 0.9 en el paso 284) en el sotano, 0.25-0.3 en la lluvia, 0.6 en el POV y el pixel, 0.18-0.35 en
#: el vacio. Las de pixel art (antialiasing false) no se reducen.
BASEMENT_IMAGES = [
    ('pixelBasement', 'pixel/basement_pixel', 2, 9, True), ('pixelEvil', 'pixel/fondo_evil', 4, 9, True),
    ('arrowsWarning', 'pixel/flechasaviso', 4, 9, True),
    # la transicion se ve 5 s, fundiendose: un poco menos de lo que pide (128 -> 63 MB)
    ('transitionBG', 'transitionBG', 2.75, 0.255, True), ('povBg', 'pov/POV_BG', 1.5, 0.7, True),
    ('bg_basement', 'basement1_1', 1, 0.9, False), ('bg_glitch', 'basementglitch_1', 1, 0.7, False),
    # la lluvia se ve con zoom 0.25-0.3 (los "bops" un momento mas): 0.3
    ('downpourFloor', 'downpour/downpourfloor', 1, 0.4, False), ('reflection', 'downpour/reflection', 2, 0.3, True),
    ('ripple', 'downpour/ripple', 2, 0.3, True), ('downpourWalls', 'downpour/downpourwalls', 1, 0.4, False),
    ('flowersglitch', 'flowerglitch', 1, 0.7, True), ('flowersDownpour', 'downpour/flowers_downpour', 1, 0.4, True),
    ('rainImpact', 'downpour/rain_impact', 2, 0.3, True), ('fly', 'MOSKA', 0.4, 0.9, True),
    ('light', 'basement1_2', 1.5, 0.9, False), ('lightGlitch', 'basementglitch_2', 1.5, 0.7, False),
    ('front', 'basement1_3', 1, 0.9, False), ('front_glitch', 'basementglitch_3', 1, 0.7, False),
    ('rain1', 'downpour/rain1', 2, 0.3, True), ('rain2', 'downpour/rain2', 2, 0.3, True),
    ('downpourLight', 'downpour/downpourskyglow', 1, 0.4, False),
    ('downpourColumn', 'downpour/downpourcolumn', 1, 0.4, False),
    ('columnaIzq', 'pov/povcolumnaizq', 1, 0.7, True), ('columnaDer', 'pov/povcolumnader', 1, 0.7, True),
    ('voidBg', 'sad/voidbg', 3, 0.4, False), ('tijuana', 'sad/personajesfondovoid', 1, 0.4, True),
    ('shadowvoid', 'sad/shadowvoid', 1, 0.4, False), ('feathers', 'sad/voidplumas', 1, 0.4, True),
]


def stage_basement(song, textures):
    """SteamUnlocked, escenario "basement" (data/stages/basement.xml): las imagenes reducidas al zoom de su parte
    (BASEMENT_IMAGES; SteamUnlockedStage las carga y suelta por partes), el HUD (corazones, dado y mapa de la batalla),
    los avisos y el golpe de la batalla, las notas del fondo, "Not Responding", sonidos, shaders y el video de fondo."""
    base = song['name'] + '/stage/'
    pixel = ('pixelBasement', 'pixelEvil', 'arrowsWarning')
    for name, rel, scale, zoom, atlas in BASEMENT_IMAGES:
        png = src('images', 'stages', 'basement', *(rel + '.png').split('/'))
        key = base + name
        if name in pixel:
            copy_image('stages/basement/' + rel, key)
        elif atlas:
            fit_atlas(png, png[:-4] + '.xml', key, scale, zoom, textures)
        else:
            fit_loose(png, key, scale, zoom, textures)
    for i in range(1, 7):
        copy_image('stages/basement/notes/nota%d' % i, base + 'nota%d' % i)
    shrink_image('stages/basement/sad/degradado', base + 'degradado', 1 / 8)  # DEGRADADO_SCALE
    hud = song['name'] + '/hud/'
    for rel in ('sirope/alerta_columna_horizontal', 'sirope/alerta_columna_vertical', 'sirope/glitch_attack',
                'sirope/not_responding', 'game/ui/sirope/1', 'game/ui/sirope/0.5', 'game/ui/sirope/0',
                'game/ui/sirope/gameplay/hud_d6', 'game/ui/sirope/gameplay/hud_d6_red',
                'game/ui/sirope/gameplay/hud_map', 'game/ui/sirope/gameplay/hud_map_red'):
        copy_image(rel, hud + rel.split('/')[-1].replace('.', '_'))
    for i in (1, 2, 3):
        convert_sound(src('sounds', 'sirope', 'glitch%d.ogg' % i), 'sounds/bikini/glitch%d.ogg' % i)
    for name in ('glitching', 'isaacPixelate', 'fishEye'):
        text = fix_shader(open(src('shaders', name + '.frag'), encoding='utf-8-sig').read())
        path = dst('shaders/bikini-%s.frag' % name)
        with open(path, 'w', encoding='utf-8', newline='\n') as f:
            f.write(text)
        copied.append(path)
    out = os.path.join(VIDEOS, song['name'], 'bg.mp4')
    cn.copy_file(src('videos', 'sirope', 'bg.mp4'), out)
    copied.append(out)


def reencode_if_big(source, out, max_bitrate=2500000):
    """Video a assets/videos/...: si pasa de 720p se recodifica a 1280x720 con los mismos fps (regla de los ports,
    como gorefield.port_video; el mod de Barnacles estira sus videos a 1280x720 sin mas), a como mucho el 80 % del
    bitrate del original (entre 0,5 y 2,5 Mb/s: uno de 0,7 Mb/s no tiene por que crecer); si no, se copia."""
    r = cn._run([cn.FFPROBE, '-v', 'error', '-select_streams', 'v:0', '-show_entries',
                 'stream=width,height,r_frame_rate:format=bit_rate', '-of', 'json', source])
    data = json.loads(r.stdout or '{}')
    stream = (data.get('streams') or [{}])[0]
    num, _, den = str(stream.get('r_frame_rate', '30/1')).partition('/')
    fps = float(num) / float(den or 1) if float(den or 1) else 30.0
    if int(stream.get('height', 0)) > 720:
        source_rate = int(float((data.get('format') or {}).get('bit_rate', max_bitrate)))
        rate = int(min(max_bitrate, max(500000, source_rate * 0.8)))
        before, after = cn.reencode_video(source, out, 1280, 720, int(round(min(fps, 60))), str(rate), str(int(rate * 1.8)))
        report.append('video %s: %sx%s -> 1280x720 a %.1f Mb/s (%.1f -> %.1f MB)' % (
            os.path.relpath(out, VIDEOS).replace('\\', '/'), stream.get('width'), stream.get('height'), rate / 1e6,
            before / 1048576, after / 1048576))
    else:
        cn.copy_file(source, out)
    copied.append(out)


#: El fuego del mod mide con su caja, una imagen de 5520x1700; la nuestra es de 1x1 estirada y salia ruido pardo (29/12/2026)
FLAME_BOX = [
    ('    vec2 uv = gl_FragCoord.xy / openfl_TextureSize.xy;\n',
     '    // La caja del mod es una imagen de 5520x1700 y el shader mide con ella; la nuestra es de 1x1 estirada, y salia ruido (29/12/2026).\n'
     '    // Siempre como en una ventana de 1080p (la del video con el que se compara): zoom * 1.5 = 1920 / ancho de la ventana.\n'
     '    const vec2 BOX = vec2(5520.0, 1700.0);\n'
     '    vec2 uv = gl_FragCoord.xy * zoom * 1.5 / BOX;\n'),
    ('openfl_TextureSize.x / openfl_TextureSize.y', 'BOX.x / BOX.y'),
    ('uv * vec2(aspect, 1.0) * zoom * dist', 'uv * vec2(aspect, 1.0) / 1.5 * dist'),
]


def stage_barnacles(song, textures):
    """Barnacles, escenario "a" del mod (data/stages/a.xml: carpeta stages/gacha). La habitacion gacha (zoom 1 hasta el
    paso 445, a escala 1.4: sin reducir, es pequena) y despues el fondo de la biblioteca: tres capas de 6236x4060 a 1.2
    con zoom de camara 0.25-0.6 (+ "Add Camera Zoom" de 0.1 en los pasos finales): 0.65. Tambien el shader de las llamas
    del final (roaring_flame_cut.frag) y los 14 videos del final (uno al azar, BarnaclesCutscenesState)."""
    img = lambda *p: src('images', 'stages', 'gacha', *p)  # noqa: E731
    base = song['name'] + '/stage/'
    fit_loose(img('gacha.png'), base + 'gacha', 1.4, 1.0, textures)
    for name in ('bg_barnacles1', 'bg_barnacles2', 'fg_barnacles'):
        fit_loose(img(name + '.png'), base + name, 1.2, 0.65, textures)
    text = fix_shader(open(src('shaders', 'roaring_flame_cut.frag'), encoding='utf-8-sig').read())
    for old, new in FLAME_BOX:
        if old not in text:
            raise SystemExit('roaring_flame_cut: no esta "%s"' % old)
        text = text.replace(old, new)
    path = dst('shaders/bikini-roaringFlame.frag')
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text)
    copied.append(path)
    for i in range(1, 15):
        reencode_if_big(src('videos', 'barnacles', '%d.mp4' % i), os.path.join(VIDEOS, song['name'], 'end', '%d.mp4' % i))


#: Pasos de Rempalago en que el mod enseña las flechas de Mattpants (camStrumMtt) en vez de las de Shaggy (karate.hx;
#: desde el 1880 las dos filas del rival estan ocultas)
REMPALAGO_MTT_STEPS = [(443, 737), (890, 1057), (1585, 1841)]
#: Tipos de nota que pone el conversor y entiende RempalagoStage
EXTRA_LANE = 'Extra Lane'
GF_SING = 'GF Sing'


def shader(name, out=None, patch=None):
    """shaders/<name>.frag del mod -> shaders/bikini-<out>.frag, con los arreglos comunes y los de `patch` (pares)."""
    text = fix_shader(open(src('shaders', name + '.frag'), encoding='utf-8-sig').read())
    for old, new in patch or []:
        if old not in text:
            raise SystemExit('shader %s: no esta "%s"' % (name, old))
        text = text.replace(old, new)
    path = dst('shaders/bikini-%s.frag' % (out or name))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text)
    copied.append(path)


def font(name, out):
    path = os.path.join(FONTS, out)
    cn.copy_file(src('fonts', name), path)
    copied.append(path)


def stage_bite(song, textures):
    """Miles de Likes, escenario "bite" (data/stages/bite.xml). La camara esta fija a 0.56 (+ "Add Camera Zoom" de 0.05 y
    los "bops"): 0.62. Los atlas de la camara y del susto son de 8192; "josejuanlike" va en el HUD a 0.8. Ademas, los
    botones de la barra de YouTube (images/china) y su fuente."""
    img = lambda *p: src('images', 'stages', 'bite', *p)  # noqa: E731
    base = song['name'] + '/stage/'
    for name in ('bite_bg_behind', 'bite_bg', 'bite_door_r', 'bite_door_l', 'bite_bg_r', 'bite_bg_l', 'bite_fg', 'camara_bg',
                 'PissScare', 'GaryScare'):
        fit_loose(img(name + '.png'), base + name, 1.2, 0.62, textures)
    for name in ('black', 'help_wanted', 'fnab_title', 'win'):
        fit_loose(img(name + '.png'), base + name, 1.45, 0.62, textures)
    fit_atlas(img('camera.png'), img('camera.xml'), base + 'camera', 1.1, 0.62, textures)
    fit_atlas(img('bobscare.png'), img('bobscare.xml'), base + 'bobscare', 1.5, 0.62, textures)
    hud = song['name'] + '/hud/'
    fit_atlas(src('images', 'josejuanlike.png'), src('images', 'josejuanlike.xml'), hud + 'josejuanlike', 0.8, 1, textures)
    for name in ('pause', 'skip', 'volume'):
        copy_image('china/' + name, hud + name)
    font('Roboto-Regular.ttf', 'bikini-roboto.ttf')


#: crt.frag cuenta de 0 a 1 en la textura del filtro, que OpenFL agranda cuando la camara se inclina (ver
#: bikini-splitScreen.frag): iView es el tamano de la vista en pixeles de esa textura.
CRT_PATCH = [
    ('uniform float blur;\n', 'uniform float blur;\nuniform vec2 iView; // vista de la camara en pixeles de la textura (OpenFL '
     'la agranda al inclinarla)\n\nvec2 viewFrac() {\n    if (iView.x > 0.0 && iView.y > 0.0) return min(iView / '
     'openfl_TextureSize, vec2(1.0));\n    return vec2(1.0);\n}\n'),
    ('vec2 curvedUV = curveUV(openfl_TextureCoordv);', 'vec2 frac = viewFrac();\n    vec2 curvedUV = curveUV('
     'openfl_TextureCoordv / frac);'),
    ('vec2 uv = clamp(curvedUV, 0.0, 1.0);', 'vec2 uv = clamp(curvedUV, 0.0, 1.0) * frac;'),
]


def stage_circus(song, textures):
    """Pop-a-Corn, escenario "circus" (data/stages/circus.xml). Zoom de la camara 0.4-0.7 (+ "bops"): 0.75. Las capas del
    circo no se recortan (el shader "glitching" del final corta la imagen entera en franjas); las de Luther, si."""
    img = lambda *p: src('images', 'stages', 'circus', *p)  # noqa: E731
    base = song['name'] + '/stage/'
    for name in ('suelo', 'escenario', 'cortina_detras', 'cortine_delante', 'flores', 'burbujas', 'coso', 'bloques'):
        fit_loose(img(name + '.png'), base + name, 1, 0.75, textures, crop=False)
    for name in ('fondo', 'plataforma4', 'montanas', 'plataforma3', 'plataforma2', 'plataforma1', 'ojos'):
        fit_loose(img('luther', name + '.png'), base + 'luther_' + name, 1, 0.75, textures)
    for name in ('kevin', 'temubob', 'bob_doll', 'banshi'):
        copy_image('stages/circus/' + name, base + name)
    shader('crt', patch=CRT_PATCH)
    shader('glitching')
    font('Camera.ttf', 'bikini-camera.ttf')


#: Sonidos de los tripulantes de Sorry Missclick (missclick.hx)
MISSCLICK_SOUNDS = ['holabobtrip', 'kevindie', 'fazrun', 'fazstop', 'gogglehit1', 'gogglehit2', 'gogglehit3', 'gogglehit4',
                    'popbubble', 'purplejump', 'treesplat', 'shardpurple', 'justhit']


def stage_missclick(song, textures):
    """Sorry Missclick, escenario "missclick" (data/stages/missclick.xml). La camara empieza a 2.25 en el cielo y baja; luego
    0.6-1.25: nada se reduce (los atlas de los tripulantes son pequenos), solo se recortan las imagenes sueltas. Ademas, el
    globo de los mensajes de la reunion con sus iconos y los sonidos."""
    img = lambda *p: src('images', 'stages', 'missclick', *p)  # noqa: E731
    base = song['name'] + '/stage/'
    for name, scale in (('sky', 1.1), ('sun', 1), ('suelo', 1), ('wheel', 1), ('volcan', 1), ('sandy_back', 1),
                        ('sandy_mesa', 1), ('tree', 1), ('gun', 1), ('defeat', 2.3), ('among_bird', 0.5)):
        fit_loose(img(name + '.png'), base + name, scale, 2.25, textures)
    copy_image('stages/missclick/cup', base + 'cup')
    for f in sorted(os.listdir(img('crew'))):
        if f.endswith('.png'):
            copy_image('stages/missclick/crew/' + f[:-4], base + 'crew/' + f[:-4])
    for i in range(1, 7):
        copy_image('stages/missclick/shards/purpleshard%d' % i, base + 'shard%d' % i)
    hud = song['name'] + '/hud/'
    for name in ('report', 'diag', 'red', 'tree', 'bf', 'bluezer', 'cabrona', 'mahyo', 'leegee', 'holabob', 'purp', 'cheezit'):
        copy_image('missclick/' + name, hud + name)
    for name in MISSCLICK_SOUNDS:
        convert_sound(src('sounds', name + '.ogg'), 'sounds/bikini/%s.ogg' % name)


def stage_semen(song, textures):
    """Flintstone (data/stages/semen.xml): pixel art a zoom 2, sin reducir ni recortar. La piel de las flechas
    (notes_flintstone), el marco de las flechas con su barra de vida, el barro y su sonido, los shaders de Game Boy y de las
    olas, y el video del final (AfterFlintstoneState)."""
    base = song['name'] + '/stage/'
    for name in ('sky', 'entrance', 'gravestone', 'stage', 'hans', 'foreground'):
        copy_image('stages/semen/' + name, base + name)
    hud = song['name'] + '/hud/'
    for name in ('notes_bg', 'notes_bg_downscroll', 'healthbar_fill', 'mud'):
        copy_image('stages/semen/' + name, hud + name)
    copy_image('game/notes/notes_flintstone', 'bikini/notes/flintstone')
    convert_sound(src('sounds', 'spit.ogg'), 'sounds/bikini/spit.ogg')
    shader('greenPixel')
    shader('holandesShader')
    out = os.path.join(VIDEOS, song['name'], 'end.mp4')
    reencode_if_big(src('videos', 'ME VOY.mp4'), out)


def rempalago_chart(song, chart):
    """El chart de Codename antes de pasarlo a Psych:
      - carriles 4 y 5 del jugador (6 teclas) -> 0 y 1 con el tipo "Extra Lane" (RempalagoStage los devuelve a 4 y 5);
      - mientras el mod enseña la fila de Mattpants (REMPALAGO_MTT_STEPS), sus notas van a la del rival con "GF Sing"
        (Mattpants es la GF de Psych) y las de Shaggy pasan a una strumline extra (3: cantante extra sin flechas)."""
    types = chart.setdefault('noteTypes', [])

    def type_index(name):
        if name not in types:
            types.append(name)
        return types.index(name) + 1

    lines = chart['strumLines']
    extra = type_index(EXTRA_LANE)
    moved = 0
    for n in lines[1]['notes']:
        if int(n['id']) >= 4:
            if n.get('type'):
                report.append('Rempalago: nota del carril %d con tipo %s (%d ms): se queda sin el' % (n['id'], n['type'], n['time']))
            n['id'] = int(n['id']) - 4
            n['type'] = extra
            moved += 1
    step = 60000 / 185 / 4  # 185 BPM fijos hasta el paso 3500
    windows = [(a * step, b * step) for a, b in REMPALAGO_MTT_STEPS]

    def inside(n):
        return any(a <= n['time'] < b for a, b in windows)
    gf_type = type_index(GF_SING)
    shaggy_in = [n for n in lines[0]['notes'] if inside(n)]
    matt_in = [n for n in lines[2]['notes'] if inside(n)]
    # las "No Anim Note" de Mattpants (146-148 s, mientras se transforma) se quedan asi: sin animacion da igual quien cante
    lines[0]['notes'] = [n for n in lines[0]['notes'] if not inside(n)] + [
        n if n.get('type') else dict(n, type=gf_type) for n in matt_in]
    lines[2]['notes'] = [n for n in lines[2]['notes'] if not inside(n)]
    lines.append(dict(lines[0], notes=shaggy_in, characters=['shaggybob'], type=2, visible=False))
    report.append('Rempalago: %d notas en los carriles 4-5; %d de Mattpants a la fila del rival, %d de Shaggy a la '
                  'strumline 3' % (moved, len(matt_in), len(shaggy_in)))


#: Pool-Parti: (sprite, imagen en images/stages/pool-parti/, escala, zoom maximo mientras se ve, atlas). Cada parte se carga y se suelta en
#: PoolPartiStage. El mod las abre todas a la vez: 1,9 GB.
POOL_IMAGES = [
    ('phase1_0', '0', 1.5, 0.9, False), ('phase1_1', '1', 1.5, 0.9, False), ('phase1_2', '2', 1.5, 0.9, False), ('phase1_4', '4', 1.5, 0.9, False),
    ('phase1_5', '5', 1.5, 0.67, True), ('phase1_6', '6', 1.5, 0.67, True), ('phase1_7', '7', 1.5, 0.9, False), ('cartel', '8', 1.5, 0.67, False),
    ('sp_mano', 'pp_phase1_mano', 0.65, 0.9, True), ('underguater_lover', 'underguater_lover', 0.65, 0.9, False),
    ('sp_plataforma', 'sp_plataforma', 1.4, 0.7, False), ('sw_plataforma', 'sw_plataforma', 0.8, 0.9, False),
    ('kenny', 'bobs/brothers', 1, 0.9, True), ('bobTriste', 'bobs/bobeltriste', 1, 0.9, True), ('spongebud', 'bobs/bud', 1, 0.9, True),
    ('spongelord', 'bobs/spongelord', 1, 0.7, True), ('barna_pl', '2_BARNA', 0.8, 0.9, False), ('satan_pl', '2_SATAN', 1.4, 0.9, False),
    ('field_pl', '2-FIELD', 1.4, 0.9, False),
    ('phase2_0', '2_0', 2, 0.6, False), ('phase2_1', '2_1', 1.8, 0.6, False), ('phase2_2', '2_2', 1.4, 0.7, False),
    ('barnacles', 'barnacles', 1, 0.9, True), ('usa', 'p2_bobs/usa', 1, 0.9, False), ('gnomo', 'p2_bobs/gnomo', 1, 0.9, False),
    ('crisbobal', 'p2_bobs/crisbobalpoolparty', 1, 0.9, True), ('sanded', 'p2_bobs/sanded', 1, 0.9, False), ('doll', 'p2_bobs/doll', 1, 0.9, False),
    ('dvd', 'p2_bobs/dvd', 1, 0.9, True), ('ketchup', 'p2_bobs/ketchup', 1, 0.9, False), ('temu', 'p2_bobs/temu', 1, 0.9, False),
    ('mermaid', 'p2_bobs/mermaid', 1, 0.9, True),
    ('cielo', 'floid/cielo', 0.7, 0.7, False), ('isla', 'floid/isla', 0.7, 0.7, False), ('plataformas', 'floid/plataformas', 0.5, 0.7, False),
    ('luz', 'floid/luz', 0.7, 0.7, False),
    # la carretera pasa a toda velocidad: con el zoom de casi siempre (0,5-0,6) sobra
    ('phase3_0', 'p3_props/3_0', 0.9, 0.5, False), ('phase3_1', 'p3_props/3_1', 0.9, 0.5, False), ('phase3_2', 'p3_props/3_2', 0.9, 0.5, False),
    ('phase3_3', 'p3_props/3_3', 0.9, 0.55, False), ('phase3_4', 'p3_props/3_4', 0.9, 0.55, False), ('phase3_4_5', 'p3_props/3_4-5', 0.85, 0.7, True),
    ('phase3_5', 'p3_props/3_5', 0.9, 0.55, False), ('phase3_6', 'p3_props/3_6', 0.9, 0.7, False), ('phase3_7', 'p3_props/3_7', 0.9, 0.55, False),
    ('moto', 'p3_props/pp_phase3_moto', 1, 0.7, True),
    ('bgChains', 'p4_props/bg_chain', 1.1, 0.5, False), ('chains', 'p4_props/sw_chains', 1.1, 0.5, True), ('shine', 'p4_props/shine', 0.9, 0.5, False),
    ('josejuanlike', 'p4_props/josejuanlike', 0.8, 0.65, True),
    ('bgPacma', 'p4_props/pacma_fondo', 0.85, 0.5, False), ('swPacma', 'p4_props/pacma_sw', 0.95, 0.6, False), ('platform', 'p4_props/0', 1, 0.7, False),
]


def stage_pool_parti(song, textures):
    """Pool-Parti, escenario "pool_parti" (data/stages/pool_parti.xml y .hx): los fondos de sus cuatro fases (POOL_IMAGES) y el agua del final."""
    base = song['name'] + '/stage/'
    with tempfile.TemporaryDirectory(prefix='pool_') as tmp:
        for name, rel, scale, zoom, atlas in POOL_IMAGES:
            png = src('images', 'stages', 'pool-parti', *(rel + '.png').split('/'))
            if not atlas:
                fit_loose(png, base + name, scale, zoom, textures)
                continue
            # sin el sitio vacio de debajo y de la derecha (los dos atlas de 8192x8192 usan la mitad)
            text = open(png[:-4] + '.xml', encoding='utf-8-sig', errors='replace').read()
            rects = [tuple(int(float(re.search(r'\b%s="([^"]*)"' % k, t).group(1))) for k in ('x', 'y', 'width', 'height'))
                     for t in re.findall(r'<SubTexture[^>]*>', text)]
            im = Image.open(png)
            w, h = min(im.size[0], max(r[0] + r[2] for r in rects) + 2), min(im.size[1], max(r[1] + r[3] for r in rects) + 2)
            cut = os.path.join(tmp, name)
            im.crop((0, 0, w, h)).save(cut + '.png', compress_level=1)
            with open(cut + '.xml', 'w', encoding='utf-8') as f:
                f.write(re.sub(r'<\?xml[^>]*\?>', '<?xml version="1.0" encoding="utf-8"?>', text))
            fit_atlas(cut + '.png', cut + '.xml', base + name, scale, zoom, textures)
    shader('livinglavidaloca')
    shader('fishEye')


# ------------------------------------------------------------------ canciones
#: personaje del mod -> (nombre aqui, hueco del escenario, va en el hueco del jugador de Psych, zoom maximo mientras se ve)
SONGS = [
    {
        # Bubbleman (strumline 1) contra Fleetway Bob (0); la GF de Codename (2) es invisible (alpha 0 en el escenario)
        # pero es punto de camara ("Camera Movement" 2) y el script la mueve
        'name': 'powerscaling', 'title': 'Powerscaling', 'folder': 'powerscaling', 'stage': 'bikini-bob-cave',
        'stage_xml': 'bob_cave', 'stage_func': stage_bob_cave, 'hide_gf': False, 'reverse_ties': True,
        'player': 1, 'opponent': 0, 'lines': {1: 'bf', 0: 'dad', 2: 'gf'},
        'player1': 'powerscaling-bubbleman', 'player2': 'powerscaling-bob', 'gf': 'powerscaling-gf',
        'voices': {'Voices.ogg': 'Voices.ogg'},
        'note_types': {'No Anim Note': 'No Animation', 'Alt Anim Note': 'Alt Animation'},
        'characters': {
            # zoom de la camara 0.45-0.9 (+ "Add Camera Zoom" y "bops"): nada baja de 1 => sin reducir (solo recorte)
            'fleetway_bob': ('powerscaling-bob', 'dad', False, 1.0),
            'mermaidbobgrandote': ('powerscaling-mermaid-bob', 'dad', False, 1.0),
            'sorpresa': ('powerscaling-bob-surprised', 'dad', False, 1.0),
            'enfado': ('powerscaling-bob-angry', 'dad', False, 1.0),
            'phantasm_sponge': ('powerscaling-phantasm', 'dad', False, 1.0),
            'bf_fleetway': ('powerscaling-bubbleman', 'boyfriend', True, 1.0),
            'shimmy': ('powerscaling-shimmy', 'boyfriend', True, 1.0),
            'bubblemangrandoote': ('powerscaling-bubbleman-big', 'boyfriend', True, 1.0),
            'peleota': ('powerscaling-fight', 'boyfriend', True, 1.0),
            'mic_gf_r': ('powerscaling-gf', 'girlfriend', False, 1.0),
            'bf_fleetway_game_over': ('powerscaling-bubbleman-dead', 'boyfriend', True, 1.0),
        },
        'week_icon': 'bikini-fleetway', 'week_color': [255, 102, 0],
        'window_title': 'THE GREAT MERMAID BOB!!!!!!!!',
        'videos': ['tortilla_de_overdue'],
        'card': {'subtitle': 'Mermaid Bob vs. Bubbleman'},
    },
    {
        # Barnacles (0, la habitacion gacha y despues la biblioteca) contra Rainbow Dash (1) y Sans (2: la GF de Psych, con
        # su strumline oculta que canta con extra-singers.json). 20 personajes, algunos de 8192x8192: "Change
        # Character" sin precarga (lazy_chars). Intro en video (24,5 s con el HUD oculto), llamas del final (shader) y,
        # en el paso 3820, uno de los 14 videos del final al azar (BarnaclesStage).
        'name': 'barnacles', 'title': 'Barnacles', 'folder': 'barnacles', 'stage': 'bikini-gacha',
        'stage_xml': 'a', 'stage_func': stage_barnacles, 'hide_gf': False, 'reverse_ties': True, 'lazy_chars': True, 'reencode_videos': True,
        'player': 1, 'opponent': 0, 'lines': {1: 'bf', 0: 'dad', 2: 'gf'},
        'player1': 'barnacles-rd-gacha', 'player2': 'barnacles-gacha', 'gf': 'barnacles-sans-gacha',
        'voices': {'Voices.ogg': 'Voices.ogg'},
        'note_types': {},
        'icons': ['icon-dbtg-gacha', 'icon-rd-gacha', 'icon-sans', 'icon-doesbarnaclethingssponge', 'icon-rd',
                  'icon-bnwdbts'],
        'characters': {
            # zoom 1.0 en la habitacion gacha (hasta el paso 445); despues 0.25-0.6: cada uno, el de su parte
            # (sin margen de mas: "Add Camera Zoom" +0.1 solo en los ultimos pasos)
            'barnacles_gacha': ('barnacles-gacha', 'dad', False, 1.0),
            'hereweare': ('barnacles-hereweare', 'dad', False, 1.0),
            'doesbarnaclethingssponge': ('barnacles-main', 'dad', False, 0.5),
            'DBTSPperspective': ('barnacles-perspective', 'dad', False, 0.5),
            'temiroasibienvoid': ('barnacles-void', 'dad', False, 0.45),
            'barnacles-crashout': ('barnacles-crashout', 'dad', False, 0.45),
            'dbtsphase2': ('barnacles-phase2', 'dad', False, 0.4),
            'barnaclesfinal+': ('barnacles-final', 'dad', False, 0.5),
            'rd_gacha': ('barnacles-rd-gacha', 'boyfriend', True, 1.0),
            # rd y rdsad comparten atlas (rd.png): el mismo factor
            'rd': ('barnacles-rd', 'boyfriend', True, 0.5),
            'rdsad': ('barnacles-rd-sad', 'boyfriend', True, 0.5),
            'rainbowspatula': ('barnacles-rainbow-spatula', 'boyfriend', True, 0.5),
            'rdblanconegro': ('barnacles-rd-bw', 'boyfriend', True, 0.45),
            'rainbow-crashout': ('barnacles-rd-crashout', 'boyfriend', True, 0.45),
            'rdangry': ('barnacles-rd-angry', 'boyfriend', True, 0.65),
            'sans_gacha': ('barnacles-sans-gacha', 'girlfriend', False, 1.0),
            'sans': ('barnacles-sans', 'girlfriend', False, 0.5),
            'sansnegroblanco': ('barnacles-sans-bw', 'girlfriend', False, 0.45),
            'sans-crashout': ('barnacles-sans-crashout', 'girlfriend', False, 0.45),
            'sans_death': ('barnacles-sans-death', 'girlfriend', False, 0.4),
        },
        'week_icon': 'bikini-doesbarnaclethingssponge', 'week_color': [163, 73, 63],
        'window_title': 'DO NOT OPEN!!!!!!!!!!',
        'videos': ['barnacles-intro', 'paralimpico'],
        'gameover_video': 'credits',
        'card': {'subtitle': 'Barnacles vs. Rainbow Dash & Sans'},
    },
    {
        # Krabity Pattity (1) contra Mr. Ketchup y los suyos (0); la 2 esta vacia y la 3 es TMK (la GF, invisible:
        # solo punto de camara). Game over: el video de creditos (meta.json "customGameOver": "credits").
        'name': 'paracetamol', 'title': 'Paracetamol', 'folder': 'paracetamol', 'stage': 'bikini-paracetamol',
        # lazy_chars: Ketchup, What's Wrong, Perlita (y disfrazada) y la abuela Jorgi (515 MB) no a la vez
        'stage_xml': 'paracetamol', 'stage_func': stage_paracetamol, 'hide_gf': False, 'reverse_ties': True, 'lazy_chars': True,
        'player': 1, 'opponent': 0, 'lines': {1: 'bf', 0: 'dad', 3: 'gf'},
        'player1': 'paracetamol-krabity', 'player2': 'paracetamol-ketchup-eyes', 'gf': 'paracetamol-tmk',
        'voices': {'Voices.ogg': 'Voices.ogg'},
        'note_types': {},
        'characters': {
            # zoom 0.35-0.65 (+ "Add Camera Zoom" y "bops"): 0.8
            'mr_ketchup_eyes': ('paracetamol-ketchup-eyes', 'dad', False, 0.8),
            'mr_ketchup': ('paracetamol-ketchup', 'dad', False, 0.8),
            'whatswrong': ('paracetamol-whatswrong', 'dad', False, 0.8),
            'perlita': ('paracetamol-perlita', 'dad', False, 0.8),
            'perlitadisfraz': ('paracetamol-perlita-costume', 'dad', False, 0.8),
            'mr_jorgi': ('paracetamol-jorgi', 'dad', False, 0.8),
            'krabity_pattity': ('paracetamol-krabity', 'boyfriend', True, 0.8),
            # invisible (alpha 0 en el escenario): solo punto de camara
            'tmkevil': ('paracetamol-tmk', 'girlfriend', False, 0.25),
        },
        'lyrics': {'*risa de DEMONIO*': '*demonic laughter*'},
        'week_icon': 'bikini-ketchup', 'week_color': [248, 0, 0],
        'window_title': 'KETCHUP!!!!!!',
        'videos': ['pasame-la-cuchara', 'PARACETAMOLFINAL'],
        'gameover_video': 'credits',
        'card': {'subtitle': 'Mr. Ketchup vs. Krabity Pattity'},
    },
    {
        # Zarrior (1, 6 teclas desde el paso 1841; con Zarrior de noche y El Espiritu en la misma strumline) contra
        # Shaggy Bob (0) y Mattpants (2, la GF de Psych). Ver rempalago_chart y RempalagoStage.
        'name': 'rempalago', 'title': 'Rempalago', 'folder': 'rempalago', 'stage': 'bikini-karate',
        'stage_xml': 'karate', 'stage_func': stage_karate, 'hide_gf': False, 'chart_pre': rempalago_chart,
        'player': 1, 'opponent': 0, 'lines': {1: 'bf', 0: 'dad', 2: 'gf'},
        'player1': 'rempalago-zarrior', 'player2': 'rempalago-shaggy', 'gf': 'rempalago-mattpants',
        'voices': {'Voices.ogg': 'Voices.ogg'},
        'note_types': {'No Anim Note': 'No Animation'},
        'characters': {
            # zoom 0.7-1.66 ("Camera Zoom" directo): 1.7
            'shaggybob': ('rempalago-shaggy', 'dad', False, 1.7),
            'shaggybob_night': ('rempalago-shaggy-night', 'dad', False, 1.7),
            'zarrior': ('rempalago-zarrior', 'boyfriend', True, 1.7),
            'zarrior_night': ('rempalago-zarrior-night', 'boyfriend', True, 1.7),
            'el_espiritu': ('rempalago-espiritu', 'boyfriend', True, 1.7),
            'mattpants': ('rempalago-mattpants', 'girlfriend', False, 1.7),
            'mattpants_night': ('rempalago-mattpants-night', 'girlfriend', False, 1.7),
        },
        # los otros dos personajes de la strumline del jugador (cantan sus notas; RempalagoStage)
        'extra_lines': {
            '11': {'slot': 'boyfriend', 'player': True, 'characters': ['rempalago-zarrior-night']},
            '12': {'slot': 'boyfriend', 'player': True, 'characters': ['rempalago-espiritu']},
        },
        'week_icon': 'bikini-nothing', 'week_color': [255, 255, 255],
        'window_title': 'postroff',
        # el mod acaba la descripcion en espanol: lo que ve el jugador va en ingles
        'description_fix': ('fernando abre el tenkaichi', 'Fernando, open up Tenkaichi!'),
        'videos': ['bombacha', 'jbalvinharegresado'],
        'card': {'subtitle': 'Shaggy Bob & Mattpants vs. Zarrior'},
    },
    {
        # SpongeWarlord (1) contra Slendy Bob y los que vienen detras (0: Horror Bob, Dumped, Squidward, Plankton...);
        # la 2 es un microfono invisible (punto de camara). 13 personajes: "Change Character" sin precarga
        # (lazy_chars, LazyCharacters). Semaforo, GhostNote/HorrorNote, ojos, contador... en TrickOrTroubleStage.
        'name': 'trick-or-trouble', 'title': 'Trick or Trouble', 'folder': 'trick-or-trouble', 'stage': 'bikini-tot',
        'stage_xml': 'tot', 'stage_func': stage_tot, 'hide_gf': False, 'reverse_ties': True, 'lazy_chars': True,
        'player': 1, 'opponent': 0, 'lines': {1: 'bf', 0: 'dad', 2: 'gf'},
        'player1': 'tot-warlord', 'player2': 'tot-slendybob', 'gf': 'tot-mic',
        'voices': {'Voices.ogg': 'Voices.ogg'},
        'note_types': {'No Anim Note': 'No Animation'},  # GhostNote y HorrorNote se quedan con su nombre
        'icons': ['icon-bobeltriste', 'icon-spongewarrior', 'icon-horror', 'icon-squid', 'icon-pacma'],
        'characters': {
            # zoom de la camara 0.4-0.9 (1.5 un momento): sin reducir
            'tot_slendybob': ('tot-slendybob', 'dad', False, 1.0),
            'tot_horror_first': ('tot-horror-first', 'dad', False, 1.0),
            'tot_dumped': ('tot-dumped', 'dad', False, 1.0),
            'tot_horrorbob_2': ('tot-horrorbob-2', 'dad', False, 1.0),
            'tot_squidward': ('tot-squidward', 'dad', False, 1.0),
            'tot_plankton': ('tot-plankton', 'dad', False, 1.0),
            'tot_horrorbob_final': ('tot-horrorbob-final', 'dad', False, 1.0),
            'tot_warlord': ('tot-warlord', 'boyfriend', True, 1.0),
            'tot_spongewarlord_horror': ('tot-warlord-horror', 'boyfriend', True, 1.0),
            'tot_warrior_2': ('tot-warrior-2', 'boyfriend', True, 1.0),
            'tot_warrior_2_blue': ('tot-warrior-2-blue', 'boyfriend', True, 1.0),
            'tot_warlord_3': ('tot-warlord-3', 'boyfriend', True, 1.0),
            'tot_spongewarlord_end': ('tot-warlord-end', 'boyfriend', True, 1.0),
            'mic_gf_l': ('tot-mic', 'girlfriend', False, 1.0),
        },
        'week_icon': 'bikini-horror', 'week_color': [172, 143, 16],
        'window_title': 'selected room: a',
        'description_fix': ('kasekuaces', 'henchmen'),
        'videos': ['helados_y_gacelas'],
        'gameover_video': 'credits',
        'card': {'subtitle': 'Horror Bob vs. SpongeWarlord'},
    },
    {
        # Isaac (1) contra Cristobal (0); 2 es la GF invisible (punto de camara) y 3-5 Meat Boy, el castillo y Galaga, que
        # cantan en el vacio. 20 personajes: "Change Character" sin precarga (lazy_chars). Corazones, batalla, notas del
        # fondo, POV, pixel, vacio y steam en SteamUnlockedStage. Zoom de cada uno: el de su parte (ver BASEMENT_IMAGES).
        'name': 'steamunlocked', 'title': 'SteamUnlocked', 'folder': 'steamunlocked', 'stage': 'bikini-basement',
        'stage_xml': 'basement', 'stage_func': stage_basement, 'hide_gf': False, 'lazy_chars': True,
        'player': 1, 'opponent': 0, 'lines': {1: 'bf', 0: 'dad', 2: 'gf'},
        'player1': 'su-isaac1', 'player2': 'su-cristobal1', 'gf': 'su-gf',
        'voices': {'Voices.ogg': 'Voices.ogg'},
        'note_types': {'No Anim Note': 'No Animation'},
        'icons': ['crisbobicon1', 'crisbobicon2', 'isaacicon1'],
        'characters': {
            'cristobal1': ('su-cristobal1', 'dad', False, 0.9),
            'cristobal2': ('su-cristobal2', 'dad', False, 0.7),
            'cristobal2glitch': ('su-cristobal2glitch', 'dad', False, 0.7),
            'cristobaltrans': ('su-cristobaltrans', 'dad', False, 0.7),
            'cris_grande': ('su-cris-grande', 'dad', False, 0.4),
            'cris_pov': ('su-cris-pov', 'dad', False, 0.7),
            'cris_steam': ('su-cris-steam', 'dad', False, 0.8),
            'isaac1': ('su-isaac1', 'boyfriend', True, 0.9),
            'isaac2': ('su-isaac2', 'boyfriend', True, 0.7),
            'isaac3': ('su-isaac3', 'boyfriend', True, 0.4),
            'isaac_pov': ('su-isaac-pov', 'boyfriend', True, 0.7),
            # pixel art a escala 0.2 (0.14 en pantalla): a 0.35 sigue sobrando resolucion (141 -> 17 MB)
            'isaac_pixel': ('su-isaac-pixel', 'boyfriend', True, 1.75),
            'isaac_sad1': ('su-isaac-sad1', 'boyfriend', True, 0.4),
            'isaac_sad2': ('su-isaac-sad2', 'boyfriend', True, 0.4),
            'isaac_steam': ('su-isaac-steam', 'boyfriend', True, 0.8),
            'aura_monster': ('su-aura-monster', 'boyfriend', True, 0.4),
            # la GF de Codename (invisible): casi nada
            'gf': ('su-gf', 'girlfriend', False, 0.05),
            'meatboy': ('su-meatboy', 'dad', False, 0.4),
            'castle': ('su-castle', 'dad', False, 0.4),
            'galaga': ('su-galaga', 'dad', False, 9),  # pixel art
        },
        'extra_lines': {
            '3': {'slot': 'dad', 'characters': ['su-meatboy']},
            '4': {'slot': 'dad', 'characters': ['su-castle']},
            '5': {'slot': 'dad', 'characters': ['su-galaga']},
        },
        'week_icon': 'bikini-nothing', 'week_color': [255, 255, 255],
        'window_title': 'isaac-ng',
        'videos': ['sirope/eres_suficientemente_buena', 'sirope/san_patricio', 'sirope/LA GORDA', 'sirope/HOLA SOY YO'],
        'gameover_video': 'credits',
        'card': {'subtitle': 'Cristobal vs. Isaac'},
    },
    {
        # Jose Juan (1; centrado, con las flechas mas separadas) contra Bobby (0), Bobnie (2), Piss Bobby (3) y Gary (4), con
        # sus flechas ocultas. La camara no se mueve. Barra de YouTube, puertas, camaras y sustos en MilesDeLikesStage.
        'name': 'miles-de-likes', 'title': 'Miles de Likes', 'folder': 'miles-de-likes', 'stage': 'bikini-bite',
        'stage_xml': 'bite', 'stage_func': stage_bite, 'hide_gf': True, 'reverse_ties': True, 'start_pose': True,
        'player': 1, 'opponent': 0, 'lines': {1: 'bf', 0: 'dad'},
        'player1': 'miles-juan', 'player2': 'miles-bobby',
        'voices': {'Voices.ogg': 'Voices.ogg'},
        'note_types': {}, 'icons': ['icon'],
        'characters': {
            'bobby': ('miles-bobby', 'dad', False, 0.62),
            'juanbite': ('miles-juan', 'boyfriend', True, 0.62),
            'juanintro': ('miles-juan-intro', 'boyfriend', True, 0.62),
            'bobnie': ('miles-bobnie', 'dad', False, 0.62),
            'pissbobby': ('miles-pissbobby', 'dad', False, 0.62),
            'gary': ('miles-gary', 'dad', False, 0.62),
        },
        'extra_lines': {
            '2': {'slot': 'dad', 'characters': ['miles-bobnie'], 'posed': True},
            '3': {'slot': 'dad', 'characters': ['miles-pissbobby'], 'posed': True},
            '4': {'slot': 'dad', 'characters': ['miles-gary'], 'posed': True},
        },
        'week_icon': 'bikini-icon', 'week_color': [190, 225, 46],
        'window_title': 'boton de plata, boton de oro',
        'gameover_video': 'CALLATEMIERDA',
        'card': {'subtitle': "Bobby's crew vs. Jose Juan"},
    },
    {
        # Popbob (0; Banshi en el centro de la cancion) contra Pomni (1). La GF de Psych es "el chico que se parece mucho a
        # Pomni" (2, punto de camara); Cathy (3) canta medio transparente en el final y Cainephanes (4) solo reacciona.
        'name': 'pop-a-corn', 'title': 'Pop-a-Corn', 'folder': 'pop-a-corn', 'stage': 'bikini-circus',
        'stage_xml': 'circus', 'stage_func': stage_circus, 'hide_gf': False, 'reverse_ties': True, 'start_pose': True,
        'player': 1, 'opponent': 0, 'lines': {1: 'bf', 0: 'dad', 2: 'gf'},
        'player1': 'popacorn-pomni', 'player2': 'popacorn-popbob', 'gf': 'popacorn-chico',
        'voices': {'Voices.ogg': 'Voices.ogg'},
        'note_types': {}, 'icons': ['icon-popbob', 'icon-pomni', 'icon-banshi'],
        'characters': {
            # zoom 0.4-0.7 (+ "bops" y "Add Camera Zoom"): 0.75
            'popbob': ('popacorn-popbob', 'dad', False, 0.75),
            'banshi': ('popacorn-banshi', 'dad', False, 0.75),
            'pomni': ('popacorn-pomni', 'boyfriend', True, 0.75),
            'chicoqueseparece': ('popacorn-chico', 'girlfriend', False, 0.75),
            'chicoqueseparece_amor': ('popacorn-chico-love', 'girlfriend', False, 0.75),
            'cathy': ('popacorn-cathy', 'dad', False, 0.75),
            'cainephanes': ('popacorn-cainephanes', 'girlfriend', False, 0.75),
        },
        'extra_lines': {
            '3': {'slot': 'dad', 'characters': ['popacorn-cathy'], 'posed': True},
            '4': {'slot': 'girlfriend', 'characters': ['popacorn-cainephanes'], 'posed': True},
        },
        'week_icon': 'bikini-popbob', 'week_color': [227, 9, 255],
        'window_title': 'Esta cancion nos presenta a un chico que se parece mucho a Pomni',
        'gameover_video': 'credits',
        'card': {'subtitle': 'Popbob vs. Pomni'},
    },
    {
        # Los "among bobs": Bob (0) contra Boy (1), con Girl de punto de camara (2, la GF de Psych: flip de su pose). Cada
        # personaje tiene su sitio (<char name>) tambien al principio. Los tripulantes, la reunion y las flechas que botan
        # (scripts/notechart.hx) en SorryMissclickStage.
        'name': 'sorry-missclick', 'title': 'Sorry Missclick', 'folder': 'sorry-missclick', 'stage': 'bikini-missclick',
        'stage_xml': 'missclick', 'stage_func': stage_missclick, 'hide_gf': False, 'reverse_ties': True, 'start_pose': True,
        'player': 1, 'opponent': 0, 'lines': {1: 'bf', 0: 'dad', 2: 'gf'},
        'player1': 'missclick-boy', 'player2': 'missclick-bob', 'gf': 'missclick-girl',
        'voices': {'Voices.ogg': 'Voices.ogg'},
        'note_types': {'No Anim Note': 'No Animation', 'Alt Anim Note': 'Alt Animation'},  # InvisNote: su nombre
        'icons': ['amongbob-icon', 'amongboy1-icon', 'amongboy2-icon', 'icon-bobeltriste'],
        'characters': {
            'amongbob1': ('missclick-bob', 'dad', False, 1.5),
            'amongbobsus': ('missclick-bob-sus', 'dad', False, 1.5),
            'amongbobmeeting': ('missclick-bob-meeting', 'dad', False, 1.5),
            'amongboy1': ('missclick-boy', 'boyfriend', True, 1.5),
            'amongboycrew': ('missclick-boy-crew', 'boyfriend', True, 1.5),
            'amongboymeeting': ('missclick-boy-meeting', 'boyfriend', True, 1.5),
            'amongboyangry': ('missclick-boy-angry', 'boyfriend', True, 1.5),
            'amonggirl': ('missclick-girl', 'girlfriend', False, 1.5),
        },
        'week_icon': 'bikini-amongbob-icon', 'week_color': [172, 14, 14],
        'window_title': 'among us in real life',
        'videos': ['brovoteoutskull', 'amongusviralscene', 'stabkiller'],
        'card': {'subtitle': 'Among Bob vs. Among Boy'},
    },
    {
        # Patchy (1) contra SpongeBob (0), Gargar y Burbuja (3) y el Holandes (5); la 2 es la tele que se vuelve DVD, que
        # canta las notas "dvdSings" del jugador. La 4 no tiene personaje: es el pitido de poca vida (Voicesbeep.ogg), que
        # aqui va de voces del rival. Pixel art, flechas propias y camara de fondo en FlintstoneStage.
        'name': 'flintstone', 'title': 'Flintstone', 'folder': 'flintstone', 'stage': 'bikini-flintstone',
        'stage_xml': 'semen', 'stage_func': stage_semen, 'hide_gf': True, 'reverse_ties': True, 'start_pose': True,
        'note_skin': 'bikini/notes/flintstone',
        'player': 1, 'opponent': 0, 'lines': {1: 'bf', 0: 'dad'},
        'player1': 'flintstone-patchy', 'player2': 'flintstone-bob',
        'voices': {'Voices.ogg': 'Voices-Player.ogg', 'Voicesbeep.ogg': 'Voices-Opponent.ogg'},
        'note_types': {}, 'icons': ['icon-carmaland1'],
        'characters': {
            'sandedbob': ('flintstone-bob', 'dad', False, 3),
            'patchyflintstone': ('flintstone-patchy', 'boyfriend', True, 3),
            'antena3': ('flintstone-tv', 'boyfriend', False, 3),
            'dvdflintstone': ('flintstone-dvd', 'boyfriend', False, 3),
            'gargar': ('flintstone-gargar', 'dad', False, 3),
            'burbuja': ('flintstone-burbuja', 'dad', False, 3),
            'holandes': ('flintstone-holandes', 'dad', False, 3),
        },
        'extra_lines': {
            '2': {'slot': 'boyfriend', 'characters': ['flintstone-tv', 'flintstone-dvd'], 'posed': True},
            '3': {'slot': 'dad', 'characters': ['flintstone-gargar', 'flintstone-burbuja'], 'posed': True},
            '5': {'slot': 'dad', 'characters': ['flintstone-holandes'], 'posed': True},
        },
        'week_icon': 'bikini-carmaland1', 'week_color': [80, 235, 126],
        'gameover_video': 'credits',
        'card': {'subtitle': 'Patchy vs. the lost episode'},
    },
    {
        # El duelo de Spongephanes (24/12/2026; docs/specs/shops.md). Spongewarrior (1) contra Spongephanes, Jellyfield, Jose Juan y Plankton (0); 2 es
        # Satanpants, en el hueco de la GF. Cuatro fases y 19 personajes: sin precarga (lazy_chars). Fondos, tramos y pasos, en PoolPartiStage.
        'name': 'pool-parti', 'title': 'Pool-Parti', 'folder': 'pool-parti', 'stage': 'bikini-pool-parti',
        'stage_xml': 'pool_parti', 'stage_func': stage_pool_parti, 'hide_gf': False, 'reverse_ties': True, 'lazy_chars': True,
        'player': 1, 'opponent': 0, 'lines': {1: 'bf', 0: 'dad', 2: 'gf'},
        'player1': 'pp-warrior1', 'player2': 'pp-phanes1', 'gf': 'pp-satanpants',
        'voices': {'Voices.ogg': 'Voices.ogg'},
        'note_types': {t: 'Pool ' + t for t in ('subaruSings', 'squidwirdySings', 'krabitipatitiSings', 'SwAndSubaru', 'SwAndSquid', 'SwAndKrabity', 'EverybodySings')},
        'icons': ['icon-pp-sp', 'icon-pp-sw', 'icon-pp-satanpants', 'icon-pp-jellyfish', 'icon-pp-jj', 'icon-pp-sp4', 'icon-pp-sw4', 'icon-bfinfinete'],
        'characters': {
            'spongephanse_phase1': ('pp-phanes1', 'dad', False, 0.9),
            'sw_phase1': ('pp-warrior1', 'boyfriend', True, 0.9),
            'satanpants': ('pp-satanpants', 'girlfriend', False, 0.7),
            'jellyfield': ('pp-jellyfield', 'dad', False, 0.9),
            'sw_phase2': ('pp-warrior2', 'boyfriend', True, 0.7),
            'josejuanpoolparti': ('pp-jj', 'dad', False, 0.8),
            'sw_phase3': ('pp-warrior3', 'boyfriend', True, 0.9),
            'josejuanbonk': ('pp-jj-bonk', 'dad', False, 0.7),
            'josejuandarnell': ('pp-jj-darnell', 'dad', False, 0.7),
            'diga': ('pp-jj-diga', 'dad', False, 0.8),
            'tulallevas': ('pp-jj-tag', 'dad', False, 0.8),
            'tulallevas_anim': ('pp-jj-tag2', 'dad', False, 0.8),
            'sw_phase3_chain': ('pp-warrior3-chain', 'boyfriend', True, 0.9),
            'plankton': ('pp-plankton', 'dad', False, 0.55),
            'spongephanse_phase4': ('pp-phanes4', 'dad', False, 0.55),
            'ultrawarrior': ('pp-warrior4', 'boyfriend', True, 0.7),
            'subaru_phase4': ('pp-subaru', 'boyfriend', True, 0.7),
            'squidwirdy_phase4': ('pp-squidwirdy', 'boyfriend', True, 0.7),
            'krabitipatiti_phase4': ('pp-krabitipatiti', 'boyfriend', True, 0.7),
        },
        'lyrics': {'JAJAJAJAJAJAJAJAJA': 'HAHAHAHAHAHAHAHAHA'},
        'week_icon': 'bikini-pp-sp', 'week_color': [181, 40, 24],
        'window_title': 'POOL PARTI',
        'videos': ['phoskitos', 'la-parranda', 'salsa_tartara', 'SPARTA', 'AAAAAAAA', 'convenio', 'conglomerado', 'picha'], 'reencode_videos': True,
        'gameover_video': 'credits', 'intro_video': 'pizza_tower',
        'card': {'subtitle': 'Spongephanes vs. SpongeWarrior'},
    },
]


def port_song(song):
    name = song['name']
    stage = cn.read_stage(src('data', 'stages', song['stage_xml'] + '.xml'))
    textures = {}
    poses.clear()
    scales.clear()
    char_map = {}
    cam_offsets = {}
    dead = {}
    hold_chars = []
    for icon in song.get('icons', []):
        copy_icon(icon)
    with tempfile.TemporaryDirectory(prefix='bikini_') as tmp:
        for mod_name, info in song['characters'].items():
            out_name, cam_offset, go_char = port_character(song, mod_name, info, stage, tmp)
            char_map[mod_name] = out_name
            cam_offsets[out_name] = cam_offset
            if go_char:
                dead[out_name] = go_char
            # songs/holdNoteAnim.hx: holdNoteAnim="true" en el XML
            xml_root = ET.parse(src('data', 'characters', mod_name + '.xml')).getroot()
            if xml_root.get('holdNoteAnim', '').lower() == 'true':
                hold_chars.append(out_name)
    # game over de Codename: el personaje "gameOverChar" del jugador (bf-dead si no tiene)
    game_over_chars = {k: char_map.get(v, 'bf-dead') for k, v in dead.items()}
    song['char_names'] = char_map
    stats, used_events, meta, length, chart = port_chart(song)
    song['stage_func'](song, textures)

    def pos(slot):
        # start_pose: el personaje del principio tambien tiene su <char name> (Codename lo busca antes que el hueco)
        start = {'boyfriend': song['player1'], 'dad': song['player2'], 'girlfriend': song.get('gf')}[slot]
        if song.get('start_pose') and start in poses:
            return list(poses[start])
        s = stage['slots'][slot]
        return [s['x'], s['y']]
    write_json('stages/%s.json' % song['stage'], {
        'directory': '', 'defaultZoom': stage['zoom'], 'isPixelStage': False, 'stageUI': 'normal',
        'hide_girlfriend': song['hide_gf'], 'boyfriend': pos('boyfriend'), 'opponent': pos('dad'),
        'girlfriend': pos('girlfriend'), 'camera_boyfriend': [0, 0], 'camera_opponent': [0, 0],
        'camera_girlfriend': [0, 0], 'camera_speed': 1,
    })

    # audio y videos
    song_dir = src('songs', song['folder'], 'song')
    for f, out in [('Inst.ogg', 'Inst.ogg')] + list(song['voices'].items()):
        cn.convert_audio(os.path.join(song_dir, f), os.path.join(SONGS_DIR, name, out))
        copied.append(os.path.join(SONGS_DIR, name, out))
    videos = {}
    for video in song.get('videos', []):
        out = os.path.join(VIDEOS, name, video + '.mp4')
        if song.get('reencode_videos'):  # los de mas de 720p pasan a 1280x720
            reencode_if_big(src('videos', video + '.mp4'), out)
        else:
            cn.copy_file(src('videos', video + '.mp4'), out)
            copied.append(out)
        videos[video] = '%s/%s' % (name, video)
    game_over_video = None
    if song.get('gameover_video'):
        out = os.path.join(VIDEOS, name, song['gameover_video'] + '.mp4')
        cn.copy_file(src('videos', song['gameover_video'] + '.mp4'), out)
        copied.append(out)
        game_over_video = '%s/%s' % (name, song['gameover_video'])
    if song.get('intro_video'):  # songCutscenes de NewFreeplayState.hx: se ve antes de entrar en la cancion
        reencode_if_big(src('videos', song['intro_video'] + '.mp4'), os.path.join(VIDEOS, name, 'intro.mp4'))

    # configuracion para BikiniStage (data/<cancion>/bikini.json)
    desc = cn.read_json(src('data', 'config', 'pauseDesc.json')).get(name.lower(), {}).get('description', 'No song.')
    tcards = cn.read_json(src('data', 'config', 'tcards.json')).get(name.lower(), {})
    slots = {k: {'alpha': v['alpha']} for k, v in stage['slots'].items()}
    config = {
        'title': song['title'],
        'windowTitle': song.get('window_title'),
        'description': song.get('description', desc.replace(*song['description_fix']) if song.get('description_fix') else desc),
        'stageZoom': stage['zoom'],
        'slots': slots,
        'events': used_events,
        'videos': videos,
        'gameOver': {'chars': game_over_chars, 'video': game_over_video},
        # strumlines de Codename que no son ni jugador ni rival: las de la GF de Psych (aunque no tengan notas: son
        # punto de camara) y las de personajes propios ("extra_lines")
        'extraLines': dict({str(k): {'gf': True} for k, v in song['lines'].items()
                            if v == 'gf' and k not in (song['player'], song['opponent'])}, **song.get('extra_lines', {})),
        'holdNoteAnim': hold_chars,
        'camOffsets': cam_offsets,
        'poses': dict(poses),
        'cnScales': dict(scales),
        'textures': textures,
        'songLength': round(length),
    }
    write_json('data/%s/bikini.json' % name, config)
    # sin songcard.json: el rotulo por defecto, como todas (el, 27/12/2026); la presentacion del mod, en bikini_intros.py
    song['_registered'] = [c for c in char_map.values()]
    return stats


def port_week():
    write_json('weeks/fp_bikini_horrors.json', {
        'songs': [[s['title'], s['week_icon'], s['week_color']] for s in SONGS],
        'weekCharacters': ['', 'bf', 'gf'],
        'weekBackground': 'stage',
        'storyName': 'Bikini Horrors',
        'weekBefore': '',
        'weekName': 'Bikini Horrors',
        'startUnlocked': True,
        'difficulties': '',
        'hideStoryMode': True,
        'hideFreeplay': False,
    })


def register(songs):
    for song in songs:
        cn.add_to_list(os.path.join(LISTS, 'data', 'stageList.txt'), song['stage'])
        for out_name, _slot, _player, _zoom in song['characters'].values():
            cn.add_to_list(os.path.join(LISTS, 'data', 'characterList.txt'), out_name)
    cn.add_to_list(os.path.join(LISTS, 'weeks', 'weekList.txt'), 'fp_bikini_horrors')
    print('listas al dia: %s' % ', '.join(s['name'] for s in songs))


def main():
    if not os.path.isdir(SRC):
        raise SystemExit('No existe la carpeta del mod: ' + SRC)
    songs = [s for s in SONGS if ONLY is None or s['name'] in ONLY]
    if REGISTER:
        register(songs)
        return
    if COMMON:
        port_common()
    for song in songs:
        stats = port_song(song)
        print('%s: %d notas (%s), %d eventos (%d descartados tras el final), BPM %s, %d secciones, cantantes extra %s' % (
            song['title'], stats['notes'], ', '.join('%s %d' % kv for kv in sorted(stats['types'].items())) or 'normales',
            stats['events'], stats['skipped_events'], stats['bpm_changes'], stats['sections'], stats['singers']))
    port_week()
    for line in report:
        print('  ' + line)
    total = sum(os.path.getsize(p) for p in set(copied) if os.path.exists(p))
    print('%d archivos, %.1f MB' % (len(set(copied)), total / 1048576))


if __name__ == '__main__':
    main()
