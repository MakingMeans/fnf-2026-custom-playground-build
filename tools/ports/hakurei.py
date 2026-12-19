"""Importa "Hakurei II" (mod de Codename Engine de OneQuart, carpeta hakurei) a este juego.

Uso:  python tools/ports/hakurei.py [carpeta del mod] [--screen-scale 1.5]
      (por defecto <MODS>/hakurei-ii (antes hakurei))
      --screen-scale: tamano de la ventana para el que se reducen las texturas (1 = 1280x720, el de la regla del
      17/11/2026; 1.5 = pantalla completa a 1080p: atlas mas grandes)
Necesita Pillow y el ffmpeg de Krita (tools/ports/codename.py).

El mod es una cancion "Touhou": casi todo esta en su data/stages/Hakurei II.hx (HScript de Codename) y aqui va en
Haxe (source/states/stages/HakureiStage.hx, que hereda de CodenameStage.hx; HUD en objects/HakureiHUD.hx, pausa
en substates/HakureiPauseSubState.hx). Este script solo pone los archivos:
  assets/base_game/shared/data/hakurei-ii/hakurei-ii-hard.json   chart (Codename "lunatic" -> psych_v1)
  assets/base_game/shared/data/hakurei-ii/textures.json          cuanto se redujo cada imagen (lo lee el escenario)
  assets/base_game/shared/characters/hakurei-reimu.json, hakurei-flandre.json
  assets/base_game/shared/stages/hakurei-ii.json
  assets/base_game/shared/images/characters/hakurei-ii/          Reimu y Flandre de la fase 2 (reducidos)
  assets/base_game/shared/images/hakurei-ii/                      minis, hadas, balas, retratos, marco, flechas
  assets/base_game/shared/images/icons/icon-hakurei-*.png
  assets/base_game/shared/shaders/hakurei-ii-*.frag              fondos raymarching y saturacion
  assets/base_game/shared/sounds/hakurei-ii/, music/hakurei-ii/
  assets/base_game/shared/weeks/fp_hakurei.json                  semana solo de Freeplay
  assets/base_game/songs/hakurei-ii/                             Inst, Voices-Player, Voices-Opponent
  assets/videos/hakurei-ii/video.mp4                             el video del paso 4080 a 720p 60 fps
  assets/fonts/Airnt.otf                                         la de la pausa y el game over
No toca weekList.txt (la semana la registra quien compila). Es idempotente.

Texturas: el mod cargaba unos 900 MB de textura (cuatro atlas de 8192x8192). Cada imagen se reduce como mucho
hasta el tamano al que se ve (escala del sprite x zoom maximo de la camara; tools/ports/texture_fit.py) y el
escenario divide su escala por lo mismo (textures.json); los personajes llevan escala y offsets ya corregidos.
"""
import os
import sys
import xml.etree.ElementTree as ET

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import codename as cn  # noqa: E402
import texture_fit as tf  # noqa: E402
from PIL import Image  # noqa: E402
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/, para mods_root
from mods_root import mod_dir  # noqa: E402  (carpeta de los mods de origen, solo lectura)

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
args = [a for a in sys.argv[1:]]
SCREEN_SCALE = 1.0
if '--screen-scale' in args:
    i = args.index('--screen-scale')
    SCREEN_SCALE = float(args[i + 1])
    del args[i:i + 2]
SRC = args[0] if args else mod_dir('hakurei')
SHARED = os.path.join(ROOT, 'assets', 'base_game', 'shared')
SONGS = os.path.join(ROOT, 'assets', 'base_game', 'songs')
LISTS = os.path.join(ROOT, 'assets', 'shared')
SONG = 'hakurei-ii'
TITLE = 'Hakurei II'
STAGE = 'hakurei-ii'

#: Zoom maximo de camGame en la cancion: 1.05 del escenario, "Camera Zoom" x1.1 y x0.9 (231-234 s) y x1.5 a los
#: 314,3 s (unos 1,56 durante 8 pasos), mas los "bops" (no pasan de 1.35). Con margen.
MAX_ZOOM = 1.6
#: camHUD solo hace "bops" (+0.03 por pulso, vuelve a 1): margen hasta 1.1.
HUD_ZOOM = 1.1

# personaje del mod -> (nombre aqui, hueco, va en el hueco del jugador de Psych)
CHARACTERS = {
    'reimu': ('hakurei-reimu', 'boyfriend', True),
    'flandre': ('hakurei-flandre', 'dad', False),
}
ICONS = {'reimu': 'hakurei-reimu', 'flandre': 'hakurei-flandre'}
# "No Anim Note" es la "No Animation" de Psych; danmaku_NOTE y power_NOTE los lleva HakureiStage
NOTE_TYPES = {'No Anim Note': 'No Animation'}

copied = []
textures = {}  # imagen -> factor (para el escenario)
report = []


def src(*parts):
    return os.path.join(SRC, *parts)


def dst(rel):
    return rel if os.path.isabs(rel) else os.path.join(SHARED, *rel.split('/'))


def copy(source, rel):
    path = dst(rel)
    cn.copy_file(source, path)
    copied.append(path)


def write_json(rel, value):
    path = dst(rel)
    cn.write_json(path, value)
    copied.append(path)


# ------------------------------------------------------------------ personajes
def port_characters(stage):
    names = []
    for name, (new_name, slot_name, psych_player) in CHARACTERS.items():
        xml = src('data', 'characters', name + '.xml')
        slot = stage['slots'][slot_name]
        xml_scale = float(ET.parse(xml).getroot().get('scale', 1))
        factor = tf.fit_factor(xml_scale * slot['scale'][0], MAX_ZOOM, SCREEN_SCALE)
        data, info = cn.convert_character(
            xml, src('images', 'characters'), image_prefix='characters/hakurei-ii/', slot=slot,
            psych_player=psych_player, icon_names=ICONS, texture_factor=factor,
            out_images_dir=os.path.join(SHARED, 'images'))
        write_json('characters/%s.json' % new_name, data)
        for sheet, fit in info['texture']:
            copied.append(dst('images/characters/hakurei-ii/%s.png' % sheet))
            report.append(tf.describe(sheet, fit))
        names.append(new_name)
    return names


# ------------------------------------------------------------------ chart
def port_chart():
    song_dir = src('songs', 'Hakurei II')
    chart, events, meta = cn.load_chart(song_dir, 'lunatic')
    inst = os.path.join(song_dir, 'song', 'Inst.ogg')
    length = cn.probe(inst)['duration'] * 1000
    out, extras, stats = cn.convert_chart(
        chart, events, song=TITLE, player=0, opponent=1, bpm=meta.get('bpm', 140), stage=STAGE,
        player1='hakurei-reimu', player2='hakurei-flandre', note_types=NOTE_TYPES, end_time=length,
        # flechas del mod (con sus colores: HakureiStage les quita el tinte RGB y deja el de los chispazos)
        extra={'arrowSkin': 'hakurei-ii/notes/hakurei'})
    write_json('data/%s/%s-hard.json' % (SONG, SONG), out)
    # la strumline 2 (la GF) no tiene notas: no hay cantantes extra (si las tuviera, irian aqui)
    if cn.write_extra_singers(dst('data/%s/extra-singers.json' % SONG), extras):
        copied.append(dst('data/%s/extra-singers.json' % SONG))
    return stats


def port_stage(stage):
    def pos(slot):
        s = stage['slots'][slot]
        return [s['x'], s['y']]
    write_json('stages/%s.json' % STAGE, {
        'directory': '', 'defaultZoom': stage['zoom'],  # sin zoom en el XML: el 1.05 de Codename
        'isPixelStage': False, 'stageUI': 'normal', 'hide_girlfriend': True,  # <girlfriend alpha="0"/>
        'boyfriend': pos('boyfriend'), 'opponent': pos('dad'), 'girlfriend': pos('girlfriend'),
        'camera_boyfriend': [0, 0], 'camera_opponent': [0, 0], 'camera_girlfriend': [0, 0], 'camera_speed': 1,
    })


# ------------------------------------------------------------------ imagenes
def fit_atlas(src_png, src_xml, key, display_scale, zoom):
    """Atlas Sparrow reducido a images/<key>.png/.xml; apunta el factor en textures.json."""
    f = tf.fit_factor(display_scale, zoom, SCREEN_SCALE)
    info = tf.fit_sparrow(src_png, src_xml, dst('images/%s.png' % key), dst('images/%s.xml' % key), f)
    copied.extend([dst('images/%s.png' % key), dst('images/%s.xml' % key)])
    textures[key] = round(info['factor'], 6)
    report.append(tf.describe(key, info))


def fit_single(src_png, key, display_scale, zoom, record=True):
    """Imagen suelta reducida a images/<key>.png. record=False: se dibuja con setGraphicSize (no hace falta
    compensar nada en el codigo)."""
    f = tf.fit_factor(display_scale, zoom, SCREEN_SCALE)
    info = tf.fit_image(src_png, dst('images/%s.png' % key), f)
    copied.append(dst('images/%s.png' % key))
    if record:
        textures[key] = round(info['factor'], 6)
    if info['factor'] < 1:
        report.append(tf.describe(key, info))


def port_images():
    img = lambda *p: src('images', *p)  # noqa: E731
    # flechas: la piel del mod y las dos notas especiales (sin BOM en el XML)
    for name, out in (('hakurei', 'hakurei'), ('danmaku_NOTE', 'danmaku'), ('power_NOTE', 'power')):
        copy(img('game', 'notes', name + '.png'), 'images/hakurei-ii/notes/%s.png' % out)
        cn.copy_xml(img('game', 'notes', name + '.xml'), dst('images/hakurei-ii/notes/%s.xml' % out), out + '.png')
        copied.append(dst('images/hakurei-ii/notes/%s.xml' % out))
    # balas (66x69 a 0.38: no merece la pena reducirlas); en el mod la extension era .PNG
    for i in range(1, 17):
        copy(img('hakurei_ii', 'danmaku', 'danmaku_%d.PNG' % i), 'images/hakurei-ii/danmaku/%d.png' % i)
    # retratos del dialogo: 0.38 (reimu_card tambien 0.3 en la bomba, flandre_card 0.45 en la tarjeta)
    for file in sorted(os.listdir(img('hakurei_ii', 'dialogue'))):
        base = os.path.splitext(file)[0].lower()
        fit_single(img('hakurei_ii', 'dialogue', file), 'hakurei-ii/dialogue/' + base,
                   0.45 if base == 'flandre_card' else 0.38, HUD_ZOOM)
    # hadas (0.12 en camGame) y las dos "minis" de las fases 1 (0.1 en camGame)
    for color in ('Blue', 'Green', 'Pink'):
        fit_atlas(img('hakurei_ii', 'fairy', '%s Fairy.png' % color), img('hakurei_ii', 'fairy', '%s Fairy.xml' % color),
                  'hakurei-ii/fairy/' + color.lower(), 0.12, MAX_ZOOM)
    for name, out in (('reimu_alt', 'reimu'), ('flandre_alt', 'flandre')):
        fit_atlas(img('characters', name + '.png'), img('characters', name + '.xml'), 'hakurei-ii/mini/' + out, 0.1, MAX_ZOOM)
    # marco Touhou (960x720 desde 1440x1080), estrellas (20 px) y logo (220 px): con setGraphicSize
    fit_single(img('hakurei_ii', 'ui', 'UI.png'), 'hakurei-ii/ui/frame', 960 / 1440, HUD_ZOOM, record=False)
    for star in ('star_red', 'star_green'):
        fit_single(img('hakurei_ii', 'ui', star + '.png'), 'hakurei-ii/ui/' + star, 20 / 160, HUD_ZOOM, record=False)
    fit_single(img('logos', 'hakurei_logo.png'), 'hakurei-ii/ui/logo', 220 / 1024, HUD_ZOOM, record=False)
    # iconos: 305x150 en el mod (Codename los corta en cuadrados de 150): aqui 300x150 para Psych
    for icon, new in ICONS.items():
        im = Image.open(img('icons', icon + '.png')).convert('RGBA')
        im = im.crop((0, 0, im.size[1] * 2, im.size[1]))
        path = dst('images/icons/icon-%s.png' % new)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        im.save(path)
        copied.append(path)
    write_json('data/%s/textures.json' % SONG, textures)


# ------------------------------------------------------------------ audio, video, shaders, fuente
def port_media():
    for name, out in (('hakurei_ii_phase1', 'phase1'), ('hakurei_ii_phase2', 'phase2'), ('saturation', 'saturation')):
        copy(src('shaders', name + '.frag'), 'shaders/%s-%s.frag' % (SONG, out))
    for name, out in (('danmaku_hit', 'danmaku_hit'), ('power_up', 'power_up'), ('spellcard', 'spellcard'),
                      ('touhou_death', 'death')):
        how = cn.convert_audio(src('sounds', name + '.ogg'), dst('sounds/%s/%s.ogg' % (SONG, out)))
        copied.append(dst('sounds/%s/%s.ogg' % (SONG, out)))
        if how != 'copiado':
            report.append('sounds/%s.ogg: %s a OGG Vorbis (era WAV)' % (name, how))
    cn.convert_audio(src('music', 'touhou_gameover_theme.ogg'), dst('music/%s/gameover.ogg' % SONG))
    copied.append(dst('music/%s/gameover.ogg' % SONG))
    song_dir = src('songs', 'Hakurei II', 'song')
    for name, out in (('Inst.ogg', 'Inst.ogg'), ('Voices-bf.ogg', 'Voices-Player.ogg'), ('Voices-dad.ogg', 'Voices-Opponent.ogg')):
        cn.convert_audio(os.path.join(song_dir, name), os.path.join(SONGS, SONG, out))
        copied.append(os.path.join(SONGS, SONG, out))
    video_dst = os.path.join(ROOT, 'assets', 'videos', SONG, 'video.mp4')
    before, after = cn.reencode_video(src('videos', 'HakureiVid.mp4'), video_dst, 1280, 720, 60)
    copied.append(video_dst)
    report.append('video: 1920x1080 a 144 fps (%.1f MB) -> 1280x720 a 60 fps (%.1f MB)' % (before / 1048576, after / 1048576))
    sys.path.insert(0, os.path.join(ROOT, 'tools'))
    import build_menu_font  # la misma, sin ligaduras y con los signos que le faltan: es tambien la de los menus
    build_menu_font.build(src('fonts', 'Airnt.otf'))
    copied.append(build_menu_font.OUT)


def port_week(names):
    week_path = dst('weeks/fp_hakurei.json')
    write_json(week_path, {
        'songs': [[TITLE, 'hakurei-flandre', [255, 45, 184]]],  # el rosa del mod (Reimu, fondos)
        'weekCharacters': ['', 'bf', 'gf'],
        'weekBackground': 'stage',
        'storyName': 'Hakurei II',
        'weekBefore': '',
        'weekName': 'Hakurei II',
        'startUnlocked': True,
        'difficulties': '',
        'hideStoryMode': True,
        'hideFreeplay': False,
    })
    cn.add_to_list(os.path.join(LISTS, 'data', 'stageList.txt'), STAGE)
    for name in names:
        cn.add_to_list(os.path.join(LISTS, 'data', 'characterList.txt'), name)


def main():
    if not os.path.isdir(SRC):
        raise SystemExit('No existe la carpeta del mod: ' + SRC)
    stage = cn.read_stage(src('data', 'stages', 'Hakurei II.xml'))
    names = port_characters(stage)
    stats = port_chart()
    port_stage(stage)
    port_images()
    port_media()
    port_week(names)
    total = sum(os.path.getsize(p) for p in set(copied) if os.path.exists(p))
    print('%s: %d notas (%s), %d eventos (%d descartados tras el final), BPM %s, %d secciones' % (
        TITLE, stats['notes'], ', '.join('%s %d' % kv for kv in sorted(stats['types'].items())), stats['events'],
        stats['skipped_events'], stats['bpm_changes'], stats['sections']))
    for line in report:
        print('  ' + line)
    print('%d archivos, %.1f MB' % (len(set(copied)), total / 1048576))


if __name__ == '__main__':
    main()
