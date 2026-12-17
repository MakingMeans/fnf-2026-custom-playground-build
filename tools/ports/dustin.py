"""Importa canciones de Friday Night Dustin' (mod de Codename Engine, carpeta dustin) y las piezas comunes del mod.

Uso:  python tools/ports/dustin.py [carpeta mods/dustin del mod] [--only=thermal-shock,cornered] [--screen-scale 1.5]
      (por defecto <MODS>/dustin/mods/dustin)
Necesita Pillow y el ffmpeg de Krita (tools/ports/codename.py). Es idempotente.

Hoy: Thermal Shock, Cornered, Perseverance y Broken Reality (charts/hard.json, NO las variantes "Final Hours"). La
logica va en Haxe:
  source/states/stages/DustinStage.hx          lo comun del mod (camara, zoom por personaje, HUD, eventos, shaders,
                                               letras, videos, pausa UndertalePause y game over gameOverUndertale)
  source/states/stages/objects/DustinHUD.hx    barra de vida/tiempo, textos, calificaciones y rotulo Undertale
  source/substates/DustinPauseSubState.hx      la pausa
  source/states/stages/ThermalShockStage.hx    escenario "core"
  source/states/stages/CorneredStage.hx        escenario "waterfall"
  source/states/stages/PerseveranceStage.hx    escenario "ruins_exit" (Gaster Blaster, seccion pixel)
  source/states/stages/BrokenRealityStage.hx   escenario "hall" (ataques con barra, flechas que cambian de sentido)
Una cancion nueva: anadir una entrada a SONGS (con su funcion de escenario) y lo que necesite de comun a COMMON_*
(shaders, pieles de barra y de notas...).

Lo que escribe:
  Comun (images/dustin/, sounds/dustin/, shaders/dustin-*.frag, assets/fonts/dustin-*.ttf):
    images/dustin/ui/healthbar_<piel>(+fill), timebar_<piel>, timebar_fill_<piel>  pieles de las barras
    images/dustin/ratings                                                          calificaciones (sick, good...)
    images/dustin/notes/<piel>, notes/types/NOTE_undyne                            flechas
    images/dustin/gameover/                                                       corazon, corazon roto, "GAME OVER"
    images/dustin/pause/<nombre>                                                  dibujos de la pausa
    sounds/dustin/  (letra a letra, menu, rotura del corazon, voces "talk/")
  Por cancion:
    data/<cancion>/<cancion>-hard.json   chart (Codename -> psych_v1; eventos como "CNE <nombre>" [params JSON])
    data/<cancion>/extra-singers.json     strumlines ocultas que cantan (ExtraSingers.hx): "line2", "line3"...
    data/<cancion>/dustin.json            configuracion que lee DustinStage (rotulo, color, pieles, zoom por linea,
                                          puntos de camara, pausa, game over, eventos usados, texturas reducidas...)
    characters/<cancion>-*.json + images/characters/<cancion>/   personajes (reducidos si se puede)
    stages/<escenario>.json + images/<cancion>/                 escenario
    songs/<cancion>/ (Inst, Voices-Player, Voices-Opponent), music/<cancion>/gameover, sounds/<cancion>/gameover-retry
    assets/videos/<cancion>/
  Semana: weeks/fp_dustin.json (solo Freeplay). Anade escenarios y personajes a stageList/characterList. No toca
  weekList.txt (la semana la registra quien compila).

Texturas (regla del usuario, 17/11/2026): cada atlas se reduce como mucho hasta la resolucion a la que se ve (escala
del sprite x zoom maximo de la camara mientras se ve; texture_fit.py). Los zooms maximos van comentados en SONGS.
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
from mods_root import MODS  # noqa: E402  (carpeta de los mods de origen, solo lectura)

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
ONLY = None
for a in list(args):
    if a.startswith('--only='):
        ONLY = [s.strip() for s in a[len('--only='):].split(',') if s.strip()]
        args.remove(a)
SRC = args[0] if args else MODS + '/dustin/mods/dustin'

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


# ------------------------------------------------------------------ comun del mod
#: Pieles de barra de vida/tiempo (atributo healthBarSkin/timeBarSkin del escenario; "snowdin" si no tiene).
COMMON_BAR_SKINS = ['snowdin', 'waterfall', 'br', 'br_monotone', 'psychopath']
#: Pieles de flechas (noteSkin del escenario; "default" si no tiene). Las "_pixel" son de 17x17 (Change Strum Skin).
COMMON_NOTE_SKINS = ['default', 'cornered', 'br', 'notes_psychopath']
COMMON_PIXEL_NOTE_SKINS = ['default_pixel']
COMMON_NOTE_TYPES = ['NOTE_undyne']
#: Shaders que usa la base (eventos y game over) y los de las canciones de aqui. Se copian como dustin-<nombre>.frag
#: con arreglos para el GLSL de Psych (fix_shader y SHADER_FIXES).
COMMON_SHADERS = ['bloom', 'saturation', 'coloredVignette', 'iconshader', 'glitching',
                  'warp', 'heatwave', 'impact_frames', 'tapenoise', 'waterDistortion', 'blue',
                  # Perseverance
                  'blackwhite', 'static', 'pixel', 'bloom_new', 'fog', 'gradient', 'chromaticWarp', 'glitching2', 'snow',
                  # Broken Reality
                  'forceColor', 'vig', 'light_preprocess', 'dust']
#: Arreglos de un shader concreto (el GLSL de escritorio de Psych no convierte int en float por su cuenta).
SHADER_FIXES = {
    'snow': [('((LAYERS-i)*.2)', '(float(LAYERS-i)*.2)'), ('flixelColor.a == 0 &&', 'flixelColor.a == 0.0 &&')],
    'dust': [('((LAYERS-i)*.2)', '(float(LAYERS-i)*.2)'), ('flixelColor.a == 0 &&', 'flixelColor.a == 0.0 &&')],
    'fog': [('col.a == 0 &&', 'col.a == 0.0 &&'), ('applyY+FEATHER', 'applyY+float(FEATHER)'),
            ('(dist / FEATHER)', '(dist / float(FEATHER))')],
    'gradient': [('gradientCol*2,', 'gradientCol*2.0,')],
    'light_preprocess': [('((1.0-bright)/20)', '((1.0-bright)/20.0)'), ('cos(time+.32/2)', 'cos(time+.32/2.0)'),
                         ('sin(time/2)', 'sin(time/2.0)'), ('col *= 1;', 'col *= 1.0;')],
}
#: Sonidos de Undertale (sounds/undertale/ del mod -> sounds/dustin/undertale/): ataques de Broken Reality.
COMMON_UNDERTALE_SOUNDS = ['snd_b', 'snd_laz', 'snd_laz_c', 'snd_noise', 'snd_damage_c', 'snd_break2', 'snd_spearrise',
                           'snd_hurt1']
#: Fuentes nuevas (las de la tienda de Gaster, 8bit-jve y DTM-Mono, ya estan con su nombre).
COMMON_FONTS = {'fallen-down.ttf': 'dustin-fallen-down.ttf', 'japan.ttf': 'dustin-japan.ttf',
                'papyrus.ttf': 'dustin-papyrus.ttf', 'pixel-comic.ttf': 'dustin-pixel-comic.ttf',
                'comic.ttf': 'dustin-comic.ttf', '8bit-jve.ttf': '8bit-jve.ttf', 'DTM-Mono.ttf': 'DTM-Mono.ttf'}


def fix_shader(text):
    """Arreglos para el GLSL 1.20 de Psych: las funciones de camara de Codename (getCamPos/textureCam: aqui la textura
    del filtro ya es la camara), divisiones float/int y comparaciones con enteros."""
    helpers = []
    if 'getCamPos' in text and 'vec2 getCamPos' not in text:
        helpers.append('vec2 getCamPos(vec2 uv) { return uv; }')
    if 'textureCam' in text and 'vec4 textureCam' not in text:
        helpers.append('vec4 textureCam(sampler2D tex, vec2 uv) { return flixel_texture2D(tex, uv); }')
    if helpers:
        text = text.replace('#pragma header', '#pragma header\n' + '\n'.join(helpers), 1)
    text = text.replace('1.0 / quality', '1.0 / float(quality)').replace('(i / quality)', '(i / float(quality))')
    text = text.replace('threshold == -1)', 'threshold == -1.0)')
    text = text.replace('float(col.rgb)', 'col.r')
    text = text.replace('uvCentered.y *= -1;', 'uvCentered.y *= -1.0;')
    text = text.replace('meltiness = 0;', 'meltiness = 0.0;')
    return text


def port_common():
    ui = src('images', 'game', 'ui')
    for skin in COMMON_BAR_SKINS:
        for kind in ('healthbar_', 'healthbar_fill_', 'timebar_', 'timebar_fill_'):
            p = os.path.join(ui, kind + skin + '.png')
            if os.path.exists(p):
                copy(p, 'images/dustin/ui/%s%s.png' % (kind, skin))
    copy(src('images', 'game', 'ratings.png'), 'images/dustin/ratings.png')
    cn.copy_xml(src('images', 'game', 'ratings.xml'), dst('images/dustin/ratings.xml'), 'ratings.png')
    copied.append(dst('images/dustin/ratings.xml'))
    for skin in COMMON_NOTE_SKINS:
        copy(src('images', 'game', 'notes', skin + '.png'), 'images/dustin/notes/%s.png' % skin)
        cn.copy_xml(src('images', 'game', 'notes', skin + '.xml'), dst('images/dustin/notes/%s.xml' % skin), skin + '.png')
        copied.append(dst('images/dustin/notes/%s.xml' % skin))
    for skin in COMMON_PIXEL_NOTE_SKINS:
        copy(src('images', 'game', 'notes', skin + '.png'), 'images/dustin/notes/%s.png' % skin)
        ends = src('images', 'game', 'notes', skin + '_ENDs.png')
        if os.path.exists(ends):
            copy(ends, 'images/dustin/notes/%s_ENDs.png' % skin)
    for kind in COMMON_NOTE_TYPES:
        copy(src('images', 'game', 'notes', 'types', kind + '.png'), 'images/dustin/notes/types/%s.png' % kind)
        cn.copy_xml(src('images', 'game', 'notes', 'types', kind + '.xml'), dst('images/dustin/notes/types/%s.xml' % kind), kind + '.png')
        copied.append(dst('images/dustin/notes/types/%s.xml' % kind))
    for name in ('gay_over', 'heart', 'heart_broken', 'monster_heart', 'monster_heart_broken'):
        copy(src('images', 'game', 'gameover', name + '.png'), 'images/dustin/gameover/%s.png' % name)
    # dibujos de la pausa (pequenos: se copian todos para las canciones que vengan)
    pause_dir = src('images', 'game', 'ui', 'pause', 'characterIcons')
    for f in sorted(os.listdir(pause_dir)):
        if f.lower().endswith('.png'):
            copy(os.path.join(pause_dir, f), 'images/dustin/pause/%s' % f.lower())
    # sonidos
    for name, out in (('default_text', 'default_text'), ('startBreak', 'start_break'), ('endBreak', 'end_break')):
        convert_sound(src('sounds', name + '.ogg'), 'sounds/dustin/%s.ogg' % out)
    for name in ('scroll', 'select'):
        convert_sound(src('sounds', 'menu', name + '.ogg'), 'sounds/dustin/menu_%s.ogg' % name)
    talk = src('sounds', 'talk')
    for f in sorted(os.listdir(talk)):
        if f.endswith('.ogg'):
            convert_sound(os.path.join(talk, f), 'sounds/dustin/talk/%s' % f.replace('_talk', ''))
    for name in COMMON_SHADERS:
        text = fix_shader(open(src('shaders', name + '.frag'), encoding='utf-8-sig').read())
        for old, new in SHADER_FIXES.get(name, []):
            if old not in text:
                raise SystemExit('shader %s: no se encuentra "%s" (ha cambiado el mod?)' % (name, old))
            text = text.replace(old, new)
        path = dst('shaders/dustin-%s.frag' % name)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, 'w', encoding='utf-8', newline='\n') as f:
            f.write(text)
        copied.append(path)
    # barra de ataque de Undertale y circulo de "mantener para saltar" (Broken Reality)
    und = src('images', 'game', 'undertale')
    copy(os.path.join(und, 'spr_target.png'), 'images/dustin/undertale/spr_target.png')
    copy(os.path.join(und, 'spr_targetchoice.png'), 'images/dustin/undertale/spr_targetchoice.png')
    cn.copy_xml(os.path.join(und, 'spr_targetchoice.xml'), dst('images/dustin/undertale/spr_targetchoice.xml'), 'spr_targetchoice.png')
    copied.append(dst('images/dustin/undertale/spr_targetchoice.xml'))
    copy(src('images', 'menus', 'holdCircle.png'), 'images/dustin/hold_circle.png')
    cn.copy_xml(src('images', 'menus', 'holdCircle.xml'), dst('images/dustin/hold_circle.xml'), 'hold_circle.png')
    copied.append(dst('images/dustin/hold_circle.xml'))
    for name in COMMON_UNDERTALE_SOUNDS:
        convert_sound(src('sounds', 'undertale', name + '.ogg'), 'sounds/dustin/undertale/%s.ogg' % name)
    for name, out in COMMON_FONTS.items():
        path = os.path.join(FONTS, out)
        if not os.path.exists(path):
            cn.copy_file(src('fonts', name), path)
        copied.append(path)


def convert_sound(source, rel):
    how = cn.convert_audio(source, dst(rel))
    copied.append(dst(rel))
    if how != 'copiado':
        report.append('%s: %s a OGG Vorbis' % (rel, how))


# ------------------------------------------------------------------ chart
def load_chart(song_dir, difficulty='hard'):
    """codename.load_chart sin fallar con un events.json que tiene "events": null (Thermal Shock)."""
    chart = cn.read_json(os.path.join(song_dir, 'charts', difficulty + '.json'))
    events = list(chart.get('events') or [])
    events_path = os.path.join(song_dir, 'events.json')
    if os.path.exists(events_path):
        extra = cn.read_json(events_path)
        events += (extra.get('events') or []) if isinstance(extra, dict) else (extra or [])
    meta_path = os.path.join(song_dir, 'meta.json')
    meta = cn.read_json(meta_path) if os.path.exists(meta_path) else {}
    events.sort(key=lambda e: e['time'])
    return chart, events, meta


def make_event_hook(char_names, lines):
    """Gancho para convert_chart. "Change Character" ([strumline, personaje, ...], el evento propio del mod) pasa al de
    Psych si la strumline es bf/dad/gf (`lines` = {indice: 'bf'|'dad'|'gf'}); si es otra (una strumline oculta que
    canta), queda como "CNE Change Character" con [indice, personaje nuevo] para el escenario. Los personajes que no
    existen (los eventos basura de despues del final de Thermal Shock) se descartan. Lo demas, como Codename."""
    names = {k.lower(): v for k, v in char_names.items()}

    def hook(e):
        p = e['params']
        if e['name'] == 'Change Character' and len(p) >= 2:
            char = names.get(str(p[1]).lower())
            if char is None:
                return []
            target = lines.get(int(p[0]))
            if target is not None:
                return [['Change Character', target, char]]
            return [['CNE Change Character', json.dumps([int(p[0]), char]), '']]
        return None
    return hook


def port_chart(song):
    song_dir = src('songs', song['folder'])
    chart, events, meta = load_chart(song_dir)
    length = cn.probe(os.path.join(song_dir, 'song', 'Inst.ogg'))['duration'] * 1000
    # todo lo de despues del final (cambios de BPM y personajes inexistentes de Thermal Shock) fuera
    dropped = [e for e in events if e['time'] > length]
    events = [e for e in events if e['time'] <= length]
    lines = {song['player']: 'bf', song['opponent']: 'dad'}
    if song.get('gf_line') is not None:
        lines[song['gf_line']] = 'gf'
    out, extras, stats = cn.convert_chart(
        chart, events, song=song['title'], player=song['player'], opponent=song['opponent'],
        bpm=meta.get('bpm', chart.get('bpm', 120)), stage=song['stage'], player1=song['player1'],
        player2=song['player2'], gf=song.get('gf', 'gf'), note_types=song.get('note_types', {}),
        event_hook=make_event_hook(song['char_names'], lines), end_time=length,
        extra={'arrowSkin': 'dustin/notes/' + song['note_skin'], 'splashSkin': '', 'disableNoteRGB': True})
    name = song['name']
    write_json('data/%s/%s-hard.json' % (name, name), out)
    rename = {i: 'line%d' % i for i in extras}
    singers = cn.write_extra_singers(dst('data/%s/extra-singers.json' % name), extras, rename)
    if singers:
        copied.append(dst('data/%s/extra-singers.json' % name))
    used = sorted({e['name'] for e in events})
    stats['dropped_after_end'] = len(dropped)
    stats['singers'] = {k: len(v) for k, v in (singers or {}).items()}
    return stats, used, meta, length


# ------------------------------------------------------------------ personajes
def fix_descending_indices(root, data):
    """Rangos al reves en indices="11..0" (attack_back de bf_itsover, Broken Reality): Codename los recorre hacia atras;
    codename.parse_indices los deja vacios (y Psych tocaria la animacion entera hacia delante)."""
    wanted = {}
    for node in root.findall('anim'):
        text = node.get('indices') or ''
        if '..' not in text:
            continue
        out = []
        for part in text.split(','):
            part = part.strip()
            if '..' in part:
                a, b = (int(x) for x in part.split('..'))
                out.extend(range(a, b + 1) if a <= b else range(a, b - 1, -1))
            elif part:
                out.append(int(part))
        wanted[(node.get('name'), node.get('anim'))] = out
    for anim in data['animations']:
        indices = wanted.get((anim['anim'], anim['name']))
        if indices is not None and indices != anim['indices']:
            anim['indices'] = indices
            report.append('%s: indices de "%s" al reves (%d..%d)' % (root.get('icon'), anim['anim'], indices[0], indices[-1]))


def clean_sheet_name(path):
    base = path.replace('\\', '/').rstrip('/').split('/')
    return '_'.join(p for p in base if p not in ('..', 'characters'))[-60:].replace(' ', '_').lower()


def port_character(song, mod_name, info, stage, tmp):
    """Copia el XML del mod a una carpeta temporal con los atlas renombrados (rutas "../characters/..." y carpetas de
    atlas como bf_cornered/1, bf_cornered/2) y lo convierte con codename.convert_character."""
    out_name, slot_name, psych_player, max_zoom = info
    xml_path = src('data', 'characters', mod_name + '.xml')
    root = ET.parse(xml_path).getroot()
    atlas_root = src('images', 'characters')
    sheets = []
    for sheet in cn.character_sheets(root, mod_name):
        full = os.path.normpath(os.path.join(atlas_root, sheet))
        if os.path.isdir(full):  # carpeta con varios atlas (Codename los junta)
            for f in sorted(os.listdir(full)):
                if f.endswith('.xml'):
                    sheets.append(os.path.join(full, f[:-4]))
        else:
            sheets.append(full)
    atlas_dir = os.path.join(tmp, out_name)
    os.makedirs(atlas_dir, exist_ok=True)
    names = []
    for full in sheets:
        rel = os.path.relpath(full, atlas_root)
        name = clean_sheet_name(rel)
        shutil.copyfile(full + '.png', os.path.join(atlas_dir, name + '.png'))
        cn.copy_xml(full + '.xml', os.path.join(atlas_dir, name + '.xml'))
        names.append(name)
    root.set('sprite', ','.join(names))
    for node in list(root):
        if node.tag in ('spritesheet', 'sheet'):
            root.remove(node)
    if root.get('icon'):
        root.set('icon', root.get('icon').replace('\\', '/').split('/')[-1])
    else:
        root.set('icon', mod_name)
    xml_tmp = os.path.join(tmp, out_name + '.xml')
    ET.ElementTree(root).write(xml_tmp, encoding='utf-8')
    # None = personaje que crea un script sin hueco del escenario (new Character(x, y, nombre)): sin escala de hueco
    slot = stage['slots'][slot_name] if slot_name is not None else dict(
        cn.DEFAULT_SLOTS['dad'], scale=[1.0, 1.0], camxoffset=0.0, camyoffset=0.0, alpha=1.0, node=None)
    scale = float(root.get('scale', 1)) * slot['scale'][0]
    factor = tf.fit_factor(scale, max_zoom, SCREEN_SCALE)
    data, conv = cn.convert_character(
        xml_tmp, atlas_dir, image_prefix='characters/%s/' % song['name'], slot=slot, psych_player=psych_player,
        icon_names=song['icons'], texture_factor=factor, out_images_dir=os.path.join(SHARED, 'images'))
    fix_descending_indices(root, data)
    write_json('characters/%s.json' % out_name, data)
    for sheet, fit in conv['texture']:
        copied.append(dst('images/characters/%s/%s.png' % (song['name'], sheet)))
        copied.append(dst('images/characters/%s/%s.xml' % (song['name'], sheet)))
        report.append('%s (%s): %s' % (out_name, mod_name, tf.describe(sheet, fit)))
    # camx/camy del XML + desplazamiento del hueco: lo que Codename guarda en cameraOffset (los scripts lo pisan)
    cam_offset = [float(root.get('camx', 0)) + slot['camxoffset'], float(root.get('camy', 0)) + slot['camyoffset']]
    return out_name, cam_offset


# ------------------------------------------------------------------ imagenes
def fit_image(source, key, display_scale, zoom, textures):
    """Imagen suelta reducida a images/<key>.png (factor en textures, que lee el escenario)."""
    f = tf.fit_factor(display_scale, zoom, SCREEN_SCALE)
    info = tf.fit_image(source, dst('images/%s.png' % key), f)
    copied.append(dst('images/%s.png' % key))
    if info['factor'] < 1:
        textures[key] = round(info['factor'], 6)
        report.append(tf.describe(key, info))


def fit_atlas(source_png, source_xml, key, display_scale, zoom, textures):
    f = tf.fit_factor(display_scale, zoom, SCREEN_SCALE)
    info = tf.fit_sparrow(source_png, source_xml, dst('images/%s.png' % key), dst('images/%s.xml' % key), f)
    copied.extend([dst('images/%s.png' % key), dst('images/%s.xml' % key)])
    if info['factor'] < 1:
        textures[key] = round(info['factor'], 6)
        report.append(tf.describe(key, info))


def copy_icon(mod_icon, new_name):
    path = src('images', 'icons', mod_icon + '.png')
    if not os.path.exists(path):
        return None
    im = Image.open(path).convert('RGBA')
    if im.size[0] > im.size[1] * 2:  # Psych: 2 cuadros
        im = im.crop((0, 0, im.size[1] * 2, im.size[1]))
    out = dst('images/icons/icon-%s.png' % new_name)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    im.save(out)
    copied.append(out)
    offsets = None
    xml = src('images', 'icons', mod_icon + '.xml')
    if os.path.exists(xml):
        r = ET.parse(xml).getroot()
        offsets = [float(r.get('offsetX', 0) or 0), float(r.get('offsetY', 0) or 0)]
    return offsets


# ------------------------------------------------------------------ escenarios
def stage_core(song, textures):
    """Thermal Shock, escenario "core" (data/stages/core.xml). Zoom maximo: 0.8 hasta el paso 950 y entre el 1224
    y el 1718 (+ los "bops"), 1.2 en la fase homicida (pasos 950-1224) y 0.45 en la plataforma (1718-final)."""
    img = lambda *p: src('images', 'stages', 'core', *p)  # noqa: E731
    for layer in ('back', 'core', 'lights', 'tube', 'floor'):  # solo fuera de la fase homicida: 0.85
        fit_image(img(layer + '.png'), 'thermal-shock/core/' + layer, 1, 0.85, textures)
    fit_image(img('bg.png'), 'thermal-shock/core/bg', 1, 1.25, textures)
    fit_atlas(img('bg_spark.png'), img('bg_spark.xml'), 'thermal-shock/core/bg_spark', 1, 1.25, textures)
    fit_image(img('impact.png'), 'thermal-shock/core/impact', 2.3, 0.5, textures)
    fit_atlas(img('rotate.png'), img('rotate.xml'), 'thermal-shock/core/rotate', 0.7, 1.05, textures)
    for name in ('fondo', 'pilares'):
        fit_atlas(img('tense', name + '.png'), img('tense', name + '.xml'), 'thermal-shock/core/' + name, 2.3, 0.5, textures)
    for name in ('platform', 'light'):
        fit_image(img('tense', name + '.png'), 'thermal-shock/core/' + name, 2.3, 0.5, textures)


def stage_waterfall(song, textures):
    """Cornered, escenario "waterfall": todo se ve a escala >= 1 con zoom hasta 1.15: solo se copia (los atlas
    recortan lo que no usan). El bf_cornered.png que el mod dejo en la carpeta del escenario no se usa: fuera."""
    img = lambda *p: src('images', 'stages', 'waterfall', *p)  # noqa: E731
    for name in ('rest_of_the_bg_2', 'rest_of_the_bg_2_END', 'rest_of_the_bg_1', 'walls_part_1', 'walls_part_2',
                 'Bridge_part', 'cracks', 'BlueBones', 'glow_shards_purple', 'ilumination_end',
                 'undyneimpact1', 'undyneimpact2', 'undyneimpact3', 'impact1', 'impact2', 'impact3'):
        fit_image(img(name + '.png'), 'cornered/waterfall/' + name.lower(), 1, 1.15, textures)
    fit_atlas(img('attackbutton.png'), img('attackbutton.xml'), 'cornered/waterfall/attackbutton', 1.2, 1.15, textures)
    copy(src('images', 'particle_cornered.png'), 'images/cornered/waterfall/particle.png')
    # boneHealth.hx: el hueso sobre la barra de vida de la fase de Undyne la Inmortal (62x1577, a escala 1: solo se copia)
    copy(src('images', 'game', 'mechanics', 'bone_assets.png'), 'images/cornered/waterfall/bone_assets.png')
    cn.copy_xml(src('images', 'game', 'mechanics', 'bone_assets.xml'), dst('images/cornered/waterfall/bone_assets.xml'),
                'bone_assets.png')
    copied.append(dst('images/cornered/waterfall/bone_assets.xml'))


def stage_ruins_exit(song, textures):
    """Perseverance, escenario "ruins_exit": capas del bosque a escala 1 (el BG4 a 0.82) con zoom hasta 1.0 (paso 1168 y
    los "Add Camera Zoom"), el Gaster Blaster a 1.2 y los impactos a pantalla completa: nada se ve por debajo de su
    resolucion, solo se copia (los atlas recortan lo que no usan). PILLARS es pixel art (x7, sin suavizado)."""
    img = lambda *p: src('images', 'stages', 'ruins_exit', *p)  # noqa: E731
    for name in ('background_back', 'background_front', 'middleground', 'foreground'):
        fit_image(img('forest', name + '.png'), 'perseverance/ruins_exit/' + name, 1, 1.05, textures)
    copy(img('pixel', 'pillars.png'), 'images/perseverance/ruins_exit/pillars.png')
    fit_atlas(img('mechanics', 'gasterblaster.png'), img('mechanics', 'gasterblaster.xml'), 'perseverance/ruins_exit/gasterblaster',
              1.2, 1.05, textures)
    fit_atlas(img('mechanics', 'space_press.png'), img('mechanics', 'space_press.xml'), 'perseverance/ruins_exit/space_press',
              1, 1, textures)  # zoomFactor 0: siempre a escala 1 en pantalla
    for name in ('blasterimpact1', 'blasterimpact2'):
        fit_image(img('mechanics', name + '.png'), 'perseverance/ruins_exit/' + name, 1, 1.05, textures)


def stage_hall(song, textures):
    """Broken Reality, escenario "hall". El suelo y la luz (7111x4000, 113 MB de grafica cada uno) van a escala 1 con
    scrollFactor 1: se ven a la escala del zoom de camGame. Ese zoom llega como mucho a ~0.82 (revision del 16/12/2026):
      - base: 0.455-0.525; las lineas de zoom de los eventos llegan a 0.68 (pasos de 342,7 a 367,5 s);
      - "Add Camera Zoom" (+0.2 una vez a 40,7 s con base 0.46; +0.05 las demas) y los bops de Camera Modulo Change (+0.015 x
        fuerza <= 1.4);
      - los ataques (attackFrame 13): camGame.zoom += 0.35 con la camara ya en 0.40-0.43 (stealCamera: 0.575 x 0.7) = ~0.8;
      - cineHit: +0.12 sobre ~0.5.
    Se redondea a 0.85 (con margen): 6044x3400, 82 MB cada una, y a ese zoom se ve a 1:1. Con la pantalla a 1280x720 (los
    filtros de camGame ya renderizan a esa resolucion). Las demas imagenes, a escala 1: solo se copian. Las imagenes "cine"
    son de pantalla completa (zoomFactor 0). BrokenRealityStage las compensa con `textures` (DustinStage.stageSprite)."""
    img = lambda *p: src('images', 'stages', 'hall', *p)  # noqa: E731
    for name, zoom in (('back', 1.0), ('ground', HALL_MAX_ZOOM), ('light', HALL_MAX_ZOOM), ('fg_split', 1.0)):
        fit_image(img(name + '.png'), 'broken-reality/hall/' + name.lower(), 1, zoom, textures)
    for name in ('pico', 'gf', 'sans', 'paps', 'Undyne', 'mettaton', 'dt_extractor', 'flowey'):
        fit_image(img('cine', name + '.png'), 'broken-reality/hall/cine_' + name.lower(), 1, 1.0, textures)


#: Zoom maximo de camGame en Broken Reality con el suelo y la luz a la vista (ver stage_hall).
HALL_MAX_ZOOM = 0.85


# ------------------------------------------------------------------ canciones
#: personaje del mod -> (nombre aqui, hueco del escenario, va en el hueco del jugador de Psych, zoom maximo mientras se ve)
SONGS = [
    {
        'name': 'thermal-shock', 'title': 'Thermal Shock', 'folder': 'thermal-shock', 'stage': 'core',
        'stage_xml': 'core', 'stage_func': stage_core, 'note_skin': 'cornered',
        'player': 1, 'opponent': 0, 'gf_line': None, 'hide_gf': True,
        'player1': 'thermal-shock-papyrus', 'player2': 'thermal-shock-chara', 'gf': 'gf',
        'voices': {'Voices_Boyfriend.ogg': 'Voices-Player.ogg', 'Voices_Opponent.ogg': 'Voices-Opponent.ogg'},
        'characters': {
            'chara': ('thermal-shock-chara', 'dad', False, 0.85),
            'chara_red': ('thermal-shock-chara-red', 'dad', False, 0.5),
            'swapPapsPlay': ('thermal-shock-papyrus', 'boyfriend', True, 0.85),  # tambien la copia de la linea 3
            'swapPapsPlayRed': ('thermal-shock-papyrus-red', 'boyfriend', True, 0.5),
            'swapSansPlay': ('thermal-shock-phantom-sans', 'boyfriend', True, 0.75),  # jugador 131-184 s, linea 3 al final
            'papyrus_homiecide_play': ('thermal-shock-papyrus-homiecide', 'boyfriend', True, 1.25),
            'homiecide_phantom': ('thermal-shock-homiecide-phantom', 'dad', False, 1.25),
        },
        'icons': {'swapcharaicons': 'thermal-shock-chara', 'dustswap-paps': 'thermal-shock-papyrus',
                  'dustswap-sans': 'thermal-shock-sans'},
        'week_icon': 'thermal-shock-chara', 'week_color': [146, 113, 253],
        # la strumline 3 (oculta) canta sola: copia de Papyrus y, tras el video, Phantom Sans
        'extra_lines': {'3': {'slot': 'boyfriend', 'player': True, 'visible': False,
                              'characters': ['thermal-shock-papyrus', 'thermal-shock-phantom-sans']}},
        'video': ('thermalshock.mp4', 'thermal-shock/thermalshock'),
        'gameover_voice': 'swapsans',
    },
    {
        'name': 'cornered', 'title': 'Cornered', 'folder': 'cornered', 'stage': 'waterfall',
        'stage_xml': 'waterfall', 'stage_func': stage_waterfall, 'note_skin': 'cornered',
        'player': 1, 'opponent': 0, 'gf_line': 2, 'hide_gf': False,
        'player1': 'cornered-bf', 'player2': 'cornered-sans', 'gf': 'cornered-undyne',
        'voices': {'Voices_BF.ogg': 'Voices-Player.ogg', 'Voices_Opponent.ogg': 'Voices-Opponent.ogg'},
        'note_types': {'No Anim Note': 'No Animation'},  # NOTE_undyne se queda con su nombre (CorneredStage)
        'characters': {
            # zoom maximo de la cancion: 1.1 (pasos 124, 592, 615) + "bops" de 0.024 => 1.15
            'sans_cornered': ('cornered-sans', 'dad', False, 1.15),
            'sans_cornered_mad': ('cornered-sans-mad', 'dad', False, 1.15),
            'sans_cornered_worried': ('cornered-sans-worried', 'dad', False, 0.95),  # 193,7 s-final: 0.9
            'phantom_paps': ('cornered-phantom-paps', 'dad', False, 0.65),  # 95-138 s: zoom 0.6
            'bf_cornered': ('cornered-bf', 'boyfriend', True, 1.15),
            'undyne': ('cornered-undyne', 'girlfriend', False, 1.15),
            'undyne_hurt': ('cornered-undyne-hurt', 'girlfriend', False, 1.05),  # 164-193 s: hasta 1.0
            'undyne_undying': ('cornered-undyne-undying', 'girlfriend', False, 0.95),  # 193-273 s: hasta 0.9
            'undyne_dying': ('cornered-undyne-dying', 'girlfriend', False, 0.65),  # 273 s-final: 0.6
            'LightBeameye': ('cornered-light-beam', 'girlfriend', False, 0.95),
            # undyne_hurt_white (otra copia de 176 MB) no se trae: CorneredStage tine de blanco la normal
        },
        'icons': {'cornered-sans': 'cornered-sans',
                   'phantompaps': 'cornered-phantom-paps', 'undyne': 'cornered-undyne',
                  'undying': 'cornered-undying', 'bf_cornered': 'cornered-bf', 'genocides-sans': 'cornered-genocides-sans'},  # antes pisaba a cornered-sans (18/11/2026)
        'week_icon': 'cornered-sans', 'week_color': [32, 36, 127],
        'extra_lines': {'2': {'gf': True}},
        'gameover_voice': 'gf',
    },
    {
        # Sans (strumline 0, izquierda) contra BF/Frisk (1); la GF fantasma (2, oculta y sin notas) flota al final
        'name': 'perseverance', 'title': 'Perseverance', 'folder': 'perseverance', 'stage': 'ruins_exit',
        'stage_xml': 'ruins_exit', 'stage_func': stage_ruins_exit, 'note_skin': 'default',
        'player': 1, 'opponent': 0, 'gf_line': 2, 'hide_gf': False,
        'player1': 'perseverance-bf', 'player2': 'perseverance-sans', 'gf': 'perseverance-gf',
        'voices': {'Voices_Boyfriend.ogg': 'Voices-Player.ogg', 'Voices_Opponent.ogg': 'Voices-Opponent.ogg'},
        'note_types': {'pixel': 'pixel'},  # las 223 notas de la seccion pixel (PerseveranceStage las pinta a pixel)
        'characters': {
            # zoom maximo: 1.0 (jugador, paso 1168) + "bops" y "Add Camera Zoom"
            'sans_perseverance': ('perseverance-sans', 'dad', False, 1.05),
            'sans_pixel': ('perseverance-sans-pixel', 'dad', False, 1.05),
            'bf_frisk': ('perseverance-bf', 'boyfriend', True, 1.05),
            'gf_phantom': ('perseverance-gf', 'girlfriend', False, 0.9),  # solo desde el paso 2280 (zoom <= 0.8)
        },
        'icons': {'perseverance-sans': 'perseverance-sans', 'bf': 'dustin-bf'},
        'week_icon': 'perseverance-sans', 'week_color': [146, 113, 253],
        'extra_lines': {'2': {'gf': True}},
    },
    {
        # BF (strumline 1, IZQUIERDA) contra Sans (0, derecha, con su propia velocidad 3); Papyrus fantasma (3) canta
        # solo; la GF de Codename (2) es invisible: solo punto de camara (zoom 0.2)
        'name': 'broken-reality', 'title': 'Broken Reality', 'folder': 'broken-reality', 'stage': 'hall',
        'stage_xml': 'hall', 'stage_func': stage_hall, 'note_skin': 'br',
        'player': 1, 'opponent': 0, 'gf_line': None, 'hide_gf': True,
        'player1': 'broken-reality-bf', 'player2': 'broken-reality-sans', 'gf': 'gf',
        'voices': {'Voices-bf.ogg': 'Voices-Player.ogg', 'Voices-opponents.ogg': 'Voices-Opponent.ogg'},
        'note_types': {'No Animation': 'No Animation'},
        'characters': {
            # zoom de la camara 0.455-0.68; los ataques suman 0.35 mirando a Sans
            'sans_br': ('broken-reality-sans', 'dad', False, 0.95),
            'sans_br_alt': ('broken-reality-sans-alt', 'dad', False, 0.95),
            'bf_itsover': ('broken-reality-bf', 'boyfriend', True, 0.95),
            'phantom_paps_br': ('broken-reality-phantom-paps', 'dad', False, 0.9),  # rival (143 s) y la strumline 3
            'phantom_paps_br_head': ('broken-reality-phantom-paps-head', 'dad', False, 0.9),
            'phantom_paps_br_body': ('broken-reality-phantom-paps-body', None, False, 0.9),  # lo crea el script
            'bf_soul': ('broken-reality-bf-soul', 'boyfriend', True, 0.75),  # 342-395 s: zoom 0.58-0.68
            'gf_soul': ('broken-reality-gf-soul', 'dad', False, 0.72),  # ahi el rival se ve a 0.48-0.525
        },
        'icons': {'br-sans': 'broken-reality-sans', 'bf-br': 'broken-reality-bf', 'bf-br-red': 'broken-reality-bf-red',
                  'phantompaps-br': 'broken-reality-phantom-paps', 'bf': 'dustin-bf'},
        'week_icon': 'broken-reality-sans', 'week_color': [27, 16, 59],
        'extra_lines': {'3': {'slot': 'dad', 'player': False, 'characters': ['broken-reality-phantom-paps']}},
        # el de la entrada ya es 1080p (8 MB): tal cual; el de "let's go" es 4K (1,9 s, 10 MB): a 1080p
        'videos': [('br_opening.mp4', 'broken-reality/br_opening', None),
                   ('br-letsgo.mp4', 'broken-reality/br-letsgo', (1920, 1080, 24))],
    },
]


def port_song(song):
    name = song['name']
    stage = cn.read_stage(src('data', 'stages', song['stage_xml'] + '.xml'))
    stage_root = stage['root']
    textures = {}
    char_map = {}
    cam_offsets = {}
    with tempfile.TemporaryDirectory(prefix='dustin_') as tmp:
        for mod_name, info in song['characters'].items():
            out_name, cam_offset = port_character(song, mod_name, info, stage, tmp)
            char_map[mod_name] = out_name
            cam_offsets[out_name] = cam_offset
    icon_offsets = {}
    for mod_icon, new in song['icons'].items():
        off = copy_icon(mod_icon, new)
        if off:
            icon_offsets[new] = off
    song['char_names'] = char_map
    stats, used_events, meta, length = port_chart(song)
    song['stage_func'](song, textures)

    def pos(slot):
        s = stage['slots'][slot]
        return [s['x'], s['y']]
    write_json('stages/%s.json' % song['stage'], {
        'directory': '', 'defaultZoom': stage['zoom'], 'isPixelStage': False, 'stageUI': 'normal',
        'hide_girlfriend': song['hide_gf'], 'boyfriend': pos('boyfriend'), 'opponent': pos('dad'),
        'girlfriend': pos('girlfriend'), 'camera_boyfriend': [0, 0], 'camera_opponent': [0, 0],
        'camera_girlfriend': [0, 0], 'camera_speed': 1,
    })

    # audio, musica y sonido del game over, video
    song_dir = src('songs', song['folder'], 'song')
    for f, out in [('Inst.ogg', 'Inst.ogg')] + list(song['voices'].items()):
        cn.convert_audio(os.path.join(song_dir, f), os.path.join(SONGS_DIR, name, out))
        copied.append(os.path.join(SONGS_DIR, name, out))
    convert_sound(src('music', 'gameovers', name + '.ogg'), 'music/%s/gameover.ogg' % name)
    convert_sound(src('sounds', 'gameovers', name + '.ogg'), 'sounds/%s/gameover-retry.ogg' % name)
    videos = {}
    if song.get('video'):
        file, key = song['video']
        out = os.path.join(VIDEOS, *(key + '.mp4').split('/'))
        cn.copy_file(src('videos', file), out)  # 1744x1062 a 24 fps, 1,4 MB: tal cual
        copied.append(out)
        videos[os.path.splitext(file)[0]] = key
    for file, key, size in song.get('videos', []):
        out = os.path.join(VIDEOS, *(key + '.mp4').split('/'))
        if size is None:
            cn.copy_file(src('videos', file), out)
        else:
            before, after = cn.reencode_video(src('videos', file), out, size[0], size[1], size[2], bitrate='8M', maxrate='12M')
            report.append('video %s: %.1f -> %.1f MB (%dx%d)' % (file, before / 1048576, after / 1048576, size[0], size[1]))
        copied.append(out)
        videos[os.path.splitext(file)[0]] = key

    # configuracion para DustinStage (data/<cancion>/dustin.json)
    cv = meta.get('customValues') or {}
    go = cv.get('gameover') or {}

    def zoom_attr(attr):
        v = stage_root.get(attr)
        return float(v) if v is not None else -1
    line_points = {}
    if song['hide_gf']:
        # la GF oculta del mod (la de Codename, sin camx/camy) sigue siendo un punto de camara ("Camera Movement" 2):
        # centro del primer fotograma de GF_assets (703x657) + (150, -100), en el hueco del escenario
        g = stage['slots']['girlfriend']
        line_points['2'] = [round(g['x'] + 703 / 2 + 150 + g['camxoffset'], 2), round(g['y'] + 657 / 2 - 100 + g['camyoffset'], 2)]
    config = {
        'title': cv.get('customName', song['title']),
        'subtitle': cv.get('titleCardSubtext', '* Someone made this song/pause(0.5)/\n  but you dont know who'),
        'color': cv.get('mainColor', '#FFFFFF'),
        'stageZoom': stage['zoom'],
        'lineZooms': {'0': zoom_attr('opponentZoom'), '1': zoom_attr('playerZoom'), '2': zoom_attr('gfZoom')},
        'linePoints': line_points,
        'skins': {'health': stage_root.get('healthBarSkin', 'snowdin'), 'time': stage_root.get('timeBarSkin', 'snowdin'),
                  'notes': stage_root.get('noteSkin', 'default'), 'splash': stage_root.get('splashSkin')},
        'strumRatios': {str(i): line.get('strumLinePos', 0.25) for i, line in enumerate(cn.read_json(
            os.path.join(src('songs', song['folder']), 'charts', 'hard.json'))['strumLines'])},
        'pause': {'character': cv.get('character') or name, 'x': cv.get('characterX') or 0, 'y': cv.get('characterY') or 0,
                  'stats': cv.get('stats', '* GASTER - ?? ATK ?? DEF\n* Dark, yet darker.\n* You are not supposed to see this.'),
                  'isMonster': go.get('isMonster')},
        'gameOver': {'isMonster': go.get('isMonster'), 'quote': go.get('quote', "Don't lose hope!"),
                     'voice': go.get('sound', 'default'), 'music': '%s/gameover' % name, 'retry': '%s/gameover-retry' % name},
        'events': used_events,
        'videos': videos,
        'extraLines': song.get('extra_lines', {}),
        'camOffsets': cam_offsets,
        'iconOffsets': icon_offsets,
        'textures': textures,
        'songLength': round(length),
    }
    write_json('data/%s/dustin.json' % name, config)
    cn.add_to_list(os.path.join(LISTS, 'data', 'stageList.txt'), song['stage'])
    for out_name in char_map.values():
        if out_name != 'cornered-light-beam':
            cn.add_to_list(os.path.join(LISTS, 'data', 'characterList.txt'), out_name)
    return stats


def port_week(songs):
    write_json('weeks/fp_dustin.json', {
        'songs': [[s['title'], s['week_icon'], s['week_color']] for s in songs],
        'weekCharacters': ['', 'bf', 'gf'],
        'weekBackground': 'stage',
        'storyName': "Friday Night Dustin'",
        'weekBefore': '',
        'weekName': "Friday Night Dustin'",
        'startUnlocked': True,
        'difficulties': '',
        'hideStoryMode': True,
        'hideFreeplay': False,
    })


def main():
    if not os.path.isdir(SRC):
        raise SystemExit('No existe la carpeta del mod: ' + SRC)
    port_common()
    songs = [s for s in SONGS if ONLY is None or s['name'] in ONLY]
    for song in songs:
        stats = port_song(song)
        print('%s: %d notas (%s), %d eventos (%d descartados tras el final), BPM %s, %d secciones, cantantes extra %s' % (
            song['title'], stats['notes'], ', '.join('%s %d' % kv for kv in sorted(stats['types'].items())) or 'normales',
            stats['events'], stats['skipped_events'] + stats['dropped_after_end'], stats['bpm_changes'],
            stats['sections'], stats['singers']))
    port_week(SONGS)  # la semana siempre con todas
    for line in report:
        print('  ' + line)
    total = sum(os.path.getsize(p) for p in set(copied) if os.path.exists(p))
    print('%d archivos, %.1f MB' % (len(set(copied)), total / 1048576))


if __name__ == '__main__':
    main()
