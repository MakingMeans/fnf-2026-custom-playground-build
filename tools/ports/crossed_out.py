"""Importa Crossed Out y Choma de Indie Cross: Crossed Out (GameBanana 633697).

Uso:  python tools/ports/crossed_out.py [carpeta del mod]   (por defecto <MODS>/indie-cross-crossed-out)

El mod va sobre un fork del motor de Indie Cross y toda su logica esta dentro del exe (no hay codigo publicado). Lo que
hace cada cancion sale de leer el exe sin ejecutarlo (desensamblado; notas en `docs/specs/crossed-out.md`) y del codigo
publico de Indie Cross (github.com/brightfyregit/Indie-Cross-Public), del que es fork. Los personajes estan escritos
en el codigo (Character::new del exe): sus datos ya descifrados van en `tools/ports/crossed_out/chardefs.json`.
Los charts, sus eventos y las imagenes de Choma van en una biblioteca escondida dentro del exe ("hidden"): se sacan
de alli (solo se lee).

Deja (en assets/base_game):
  shared/data/crossed-out/crossed-out.json, shared/data/choma/choma.json   charts (formato viejo: Psych los convierte)
  songs/crossed-out/, songs/choma/                                         audio
  shared/images/characters/crossedout/                                     personajes (solo las animaciones que
                                                                           usan, reducidos al tamano al que se ven)
  shared/characters/co-*.json                                              personajes de Psych
  shared/images/crossedout/                                                escenarios, HUD, notas, efectos
  shared/sounds/crossedout/, shared/videos/crossedout/                     sonidos y videos
  shared/stages/crossed-out.json, choma.json; shared/weeks/fp_crossed_out.json
Es idempotente.
"""
import io
import json
import os
import shutil
import struct
import sys
import tempfile

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # tools/ports
from mods_root import mod_dir  # noqa: E402
import atlas_tools as at  # noqa: E402
import codename as cn  # noqa: E402
import texture_fit as tf  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = sys.argv[1] if len(sys.argv) > 1 and not sys.argv[1].startswith('--') else mod_dir('indie-cross-crossed-out')
EXE = os.path.join(SRC, 'Indie Cross - Crossed Out.exe')
ASSETS = os.path.join(SRC, 'assets')
HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'crossed_out')
SHARED = os.path.join(ROOT, 'assets', 'base_game', 'shared')
SONGS_DIR = os.path.join(ROOT, 'assets', 'base_game', 'songs')
VIDEO_DIR = os.path.join(ROOT, 'assets', 'videos')
LISTS = os.path.join(ROOT, 'assets', 'shared')

IMG = 'crossedout'
CHAR_IMG = 'characters/crossedout'
WEEK = 'fp_crossed_out'
ONLY = [a[2:] for a in sys.argv[1:] if a.startswith('--') and a not in ('--force',)]

# Personajes de Crossed Out (songType 0, mecanicas "standard", ruta normal) -> zoom maximo de camara con el que se
# ven: el del acto (optZoom 1 * defaultCamZoom) con margen para el golpe de camara (bumpForce hasta 1,25: +0,019) y
# los tweens de zoom de la batalla (+0,2). Sin reducir por debajo de lo que se ve (texture_fit).
ZOOM_CUP = 0.61 * 1.1
ZOOM_HALL = 0.9 * 1.25
ZOOM_BATTLE = 0.35 + 0.25
ZOOM_BENDY = 0.56 * 1.15
CO_CHARS = {
    'bfNormal': ZOOM_CUP, 'cuphead': ZOOM_CUP, 'bfRain': ZOOM_CUP, 'cuphead-mad': ZOOM_CUP,
    'bfSans': ZOOM_HALL, 'sans': ZOOM_HALL, 'bfSans2': ZOOM_HALL, 'sans2': ZOOM_HALL,
    'bfbattle': ZOOM_BATTLE, 'sansbattle': ZOOM_BATTLE,
    'bfWF': ZOOM_HALL, 'sansWfPac': ZOOM_HALL, 'cupheadWF': ZOOM_HALL,
    'bfGuitarNormal': ZOOM_BATTLE,
    'bfBendy': ZOOM_BENDY, 'bendy': ZOOM_BENDY,
    'bfPov': ZOOM_BENDY, 'cupheadNightmare': ZOOM_BENDY, 'nmBendyFinal': ZOOM_BENDY, 'NMSans': ZOOM_BENDY,
}
# Crossed Out Nightmare (songType 1): los del acto con el zoom de ese acto (Cuphead pesadilla 0,65 con los tweens de los
# laseres; cascada 0,55; Bendy pesadilla 0,36; el final 0,45, que sube hasta ~0,7 con el tween del paso 3523). Los que
# ya estan en CO_CHARS se quedan con el mayor de los dos.
ZOOM_NM_CUP = 0.8
ZOOM_NM_WF = 0.55 * 1.15
ZOOM_NM_BENDY = 0.36 * 1.25
ZOOM_NM_FINAL = 0.75
NM_CHARS = {
    'bfNMC': ZOOM_NM_CUP, 'cupheadNightmare': ZOOM_NM_CUP,
    'bfNMS': ZOOM_HALL, 'sansNightmare': ZOOM_HALL, 'sansNightmareUT': ZOOM_BATTLE, 'bfDuo': ZOOM_NM_WF,
    'bfwhoareyou': ZOOM_BENDY, 'bfBendyNM': ZOOM_NM_BENDY, 'bendyNightmare': ZOOM_NM_BENDY,
    'bfBendyNMFlip': ZOOM_NM_BENDY, 'bendyNightmareFlip': ZOOM_NM_BENDY,
    'bfPov': ZOOM_NM_FINAL, 'BfPovNM': ZOOM_NM_FINAL, 'nmCupFinal': ZOOM_NM_FINAL, 'nmSansFinal': ZOOM_NM_FINAL,
    'bendyNMGiant': ZOOM_NM_FINAL,
}
# los dos "Flip" de Bendy pesadilla (boyfriendAlt y nmBendyAlt) usan la misma hoja que el normal: un solo atlas
SHARE_IMAGE = {'bfBendyNMFlip': 'bfBendyNM', 'bendyNightmareFlip': 'bendyNightmare'}
# Choma ("Choma based": las cuatro cajas en camChoma, que no hace zoom): a tamano real. Los de pesadilla (NM) salen en
# el paso 3062 y los nuevos (NMNew) en el 3328.
CHOMA_CHARS = {name: 1.0 for name in (
    'chomaBF', 'chomaBFGuitar', 'chomaCuphead', 'chomaSans', 'chomaBendy', 'chomaCupheadNM', 'chomaSansNM',
    'chomaBendyNM', 'chomaCupheadNMNew', 'chomaSansNMNew', 'chomaBendyNMNew')}
# iconos de la barra: el del rival de Choma es el de Cuphead (el fork no tiene uno suyo y cae en "cuphead-Idle")
HEALTH_ICONS = {'chomaCuphead': 'co-cuphead'}
# donde los pone el fork (setPosition tras cada cambio de personaje; los grupos del escenario estan en 0,0, asi que
# en Psych van como `position` del JSON)
POSITIONS = {
    'bfNormal': (904, 411), 'cuphead': (-129, 472), 'bfRain': (904, 411), 'cuphead-mad': (-129, 472),
    'bfSans': (616.3, 375.1), 'sans': (-310.6, 245), 'bfSans2': (616.3, 375.1), 'sans2': (-310.6, 245),
    'bfbattle': (158.3, 1248.7), 'sansbattle': (155.1, 436.5),
    'bfWF': (616.3, 375.1), 'sansWfPac': (-390.6, 245), 'cupheadWF': (-10.6, 385),
    'bfGuitarNormal': (155.1, 1026.5),
    'bfBendy': (700, 710), 'bendy': (-340, 170),
    'bfPov': (380, 592), 'cupheadNightmare': (-406, 234), 'NMSans': (1263, -95), 'nmBendyFinal': (441, 335),
    # Nightmare (los que comparte con la normal los coloca el escenario en cada cambio)
    'bfNMC': (816, 933), 'bfNMS': (616.3, 375.1), 'sansNightmare': (-336, -160), 'sansNightmareUT': (169, 21),
    'bfDuo': (209, 735), 'bfwhoareyou': (700, 710), 'bfBendyNM': (1136, 821), 'bendyNightmare': (-555, 14),
    'bfBendyNMFlip': (-590, 829), 'bendyNightmareFlip': (1188, 22), 'BfPovNM': (434, 965), 'nmCupFinal': (1358, 492),
    'nmSansFinal': (-1011, 542), 'bendyNMGiant': (309, 151),
}
# la barra de vida del fork no usa los colores de los personajes: fijos por acto (cupHealth y bendyHealth)
BAR_DAD_CUP = [171, 22, 74]  # 0xffab164a
BAR_DAD_BENDY = [22, 22, 22]  # 0xff161616
BAR_BF = [9, 192, 228]  # 0xff09c0e4
HEALTH_COLORS = {'cuphead': BAR_DAD_CUP, 'cuphead-mad': BAR_DAD_CUP, 'bendy': BAR_DAD_BENDY,
                 'cupheadNightmare': BAR_DAD_BENDY, 'chomaCuphead': BAR_DAD_CUP,
                 'bendyNightmare': [33, 33, 33]}  # 0xff212121 (bendyHealthBar de Nightmare)
# los que hacen de jugador (Boyfriend en el mod): Psych les da la vuelta al flipX
PLAYERS = {'bfNormal', 'bfRain', 'bfSans', 'bfSans2', 'bfbattle', 'bfWF', 'bfGuitarNormal', 'bfBendy', 'bfRun',
           'bfRunDark', 'bfPov', 'bfBendyNMFlip', 'chomaBF', 'chomaBFGuitar', 'chomaBFFull',
           'bfNMC', 'bfNMS', 'bfDuo', 'bfwhoareyou', 'bfBendyNM', 'BfPovNM'}


def psych_name(fork):
    return 'co-' + fork


def src(*parts):
    return os.path.join(ASSETS, *parts)


def dst(*parts):
    path = os.path.join(SHARED, *parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    return path


# ---------------------------------------------------------------- biblioteca escondida del exe
_hidden = None


def hidden():
    """{id: bytes} de la biblioteca "hidden" (assets/hidden/...), sacada del exe (solo se lee)."""
    global _hidden
    if _hidden is not None:
        return _hidden
    from sonic_exe import ExeResources, _Unserializer
    ex = ExeResources(EXE)
    d = ex.data
    i = d.find(b'{"name":null,"assets":"aoy4:sizei')
    while i >= 0 and b'__ASSET__assets_hidden_' not in d[i:i + 400]:
        i = d.find(b'{"name":null,"assets":"aoy4:sizei', i + 1)
    if i < 0:
        raise SystemExit('No encuentro el manifiesto de la biblioteca hidden en el exe')
    j = d.find(b'"libraryType":null}', i) + len(b'"libraryType":null}')
    man = json.loads(bytes(c for c in d[i:j] if 0x20 <= c < 0x7f).decode('ascii'))
    out = {}
    for a in _Unserializer(man['assets']).read():
        for pre in ('file_', 'image_', 'sound_', 'music_', 'font_', 'bitmap_'):
            no = d.find(('__ASSET__:' + pre + a['className']).encode() + b'\0')
            if no >= 0:
                break
        else:
            continue
        ref = d.find(struct.pack('<Q', ex._off_to_va(no)))
        ln = struct.unpack_from('<i', d, ref + 8)[0]
        ptr = struct.unpack_from('<Q', d, ref + 16)[0]
        if ln != a['size']:
            raise SystemExit('tamano raro en %s' % a['id'])
        o = ex._va_to_off(ptr)
        out[a['id']] = d[o:o + ln]
    _hidden = out
    print('biblioteca hidden: %d recursos' % len(out))
    return out


_tmp = None


def hidden_file(rel):
    """Ruta en disco (temporal) de assets/hidden/<rel>."""
    global _tmp
    if _tmp is None:
        _tmp = tempfile.mkdtemp(prefix='crossedout_hidden_')
    path = os.path.join(_tmp, *rel.split('/'))
    if not os.path.exists(path):
        data = hidden().get('assets/hidden/' + rel)
        if data is None:
            raise SystemExit('No esta en hidden: ' + rel)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, 'wb') as f:
            f.write(data)
    return path


def lib_image(library, key):
    """Ruta (sin extension) de la imagen `key` de la biblioteca `library` del mod."""
    if library == 'hidden':
        base = hidden_file('images/' + key + '.png')[:-4]
        try:
            hidden_file('images/' + key + '.xml')
        except SystemExit:
            pass
        return base
    for lib in ([library] if library else []) + ['shared', 'images']:
        base = os.path.join(ASSETS, lib, 'images', *key.split('/')) if lib != 'images' else os.path.join(ASSETS, 'images', *key.split('/'))
        if os.path.exists(base + '.png'):
            return base
    raise SystemExit('No encuentro la imagen %s (%s)' % (key, library))


# ---------------------------------------------------------------- personajes
_defs = None


def chardefs():
    global _defs
    if _defs is None:
        _defs = cn.read_json(os.path.join(HERE, 'chardefs.json'))
    return _defs


def char_def(fork):
    c = dict(chardefs()[fork])
    while c.get('aliasOf'):  # case sin cuerpo: comparte el del siguiente
        c = dict(chardefs()[c['aliasOf']])
    return c


def write_character(fork, max_zoom):
    """Personaje de Psych a partir de lo descifrado del exe: escala = setZoom (o scale.set), offsets = los del
    exe * daZoom (su playAnim los multiplica), flipX el del exe, sin updateHitbox (`hitbox`: el ancho y alto sin
    escalar, como el fork). El atlas se queda con las animaciones que usa y se reduce a lo que se ve."""
    c = char_def(fork)
    out = psych_name(fork)
    library = c.get('library') or 'shared'
    base = lib_image(library, c['image'])
    zoom = float(c.get('zoom') or 1)
    if c.get('scale'):
        scale = float(c['scale'][0])
        off_mul = zoom  # daZoom (1 si solo hubo scale.set)
        scale_disp = scale
    else:
        scale = zoom
        off_mul = zoom
        scale_disp = zoom
    subs = tf.read_sparrow(base + '.xml')
    first = subs[0]
    hitbox = [float(first.get('frameWidth', first['width'])), float(first.get('frameHeight', first['height']))]
    anims = [c['anims'][n] for n in c['order'] if n in c['anims']]
    keep = []
    for a in anims:
        keep.append(a['prefix'])
    keep.append(first['name'])
    f = tf.fit_factor(scale_disp, max_zoom)
    if fork in SHARE_IMAGE:
        # la hoja ya escrita del personaje que comparte (mismas animaciones, mismo zoom: mismo factor)
        out_path = dst('images', CHAR_IMG, psych_name(SHARE_IMAGE[fork]))
        info = None
        print('%s: usa la hoja de %s' % (out, psych_name(SHARE_IMAGE[fork])))
    else:
        out_path = dst('images', CHAR_IMG, out)
        if f < 1:
            info = tf.fit_sparrow(base + '.png', base + '.xml', out_path + '.png', out_path + '.xml', f)
            info = at.repack_sparrow(out_path + '.png', out_path + '.xml', out_path + '.png', out_path + '.xml', keep=keep)
        else:
            info = at.repack_sparrow(base + '.png', base + '.xml', out_path + '.png', out_path + '.xml', keep=keep)
        print(at.describe(out, info) + (' (reducido x%.2f)' % f if f < 1 else ''))
    new_first = tf.read_sparrow(out_path + '.xml')
    new_first = next(s for s in new_first if s['name'] == first['name'])
    o_old = (hitbox[0] / 2, hitbox[1] / 2)
    o_new = (float(new_first.get('frameWidth', new_first['width'])) / 2,
             float(new_first.get('frameHeight', new_first['height'])) / 2)

    animations = []
    for a in anims:
        off = c['offsets'].get(a['name'], [0, 0])
        off = [off[0] * off_mul, off[1] * off_mul]
        if f < 1:
            off = tf.compensate_offset(off, o_old, o_new, scale, f)
        animations.append({
            'anim': a['name'], 'name': a['prefix'], 'fps': int(a.get('fps', 24)), 'loop': bool(a.get('loop', False)),
            'indices': list(a.get('indices') or []), 'offsets': [round(off[0], 2), round(off[1], 2)],
        })
    color = BAR_BF if fork in PLAYERS else HEALTH_COLORS.get(fork) or c.get('healthColor') or [161, 161, 161]
    data = {
        'animations': animations,
        'image': CHAR_IMG + '/' + os.path.basename(out_path),
        'scale': round(scale / f, 6),
        'sing_duration': 6,
        'healthicon': 'bf' if fork in PLAYERS else HEALTH_ICONS.get(fork, 'co-' + fork),
        'position': [float(v) for v in POSITIONS.get(fork, (0, 0))],
        'camera_position': [float(v) for v in (c.get('cameraPosition') or [0, 0])],
        'flip_x': bool(c.get('flipX')),
        'no_antialiasing': False,
        'healthbar_colors': [int(v) for v in color],
        'vocals_file': '',
        '_editor_isPlayer': fork in PLAYERS,
        # sin updateHitbox tras escalar (fork de Indie Cross): ancho y alto = los del primer fotograma sin escalar
        'hitbox': [round(v * 1.0, 2) for v in hitbox],
    }
    cn.write_json(dst('characters', out + '.json'), data)
    cn.add_to_list(os.path.join(LISTS, 'data', 'characterList.txt'), out)
    return info


# ---------------------------------------------------------------- charts y audio
def read_hidden_json(rel):
    return json.loads(hidden()['assets/hidden/' + rel].decode('utf-8-sig'))


def write_chart(song_id, title, chart_rel, events_rel, stage, player1, player2, keep_events=None,
                arrow_skin='NOTE_assets'):
    """Chart del mod en formato viejo (Psych lo convierte al cargar) con los eventos de bumprates.json. El fork
    ignora `changeBPM` (siempre false): un solo bpm."""
    chart = read_hidden_json(chart_rel)
    song = chart['song']
    ev = read_hidden_json(events_rel)['song'].get('events') or []
    song['song'] = title
    song['stage'] = stage
    song['player1'] = psych_name(player1)
    song['player2'] = psych_name(player2)
    song['gfVersion'] = ''
    song.pop('player3', None)
    for sec in song['notes']:
        sec.pop('typeOfSection', None)
        sec.pop('focusCamOnPlayer3', None)
        sec['sectionBeats'] = sec.pop('lengthInSteps', 16) / 4
        sec['changeBPM'] = False
        sec['bpm'] = song['bpm']
    events = []
    for time, lst in ev:
        kept = [list(e) for e in lst if keep_events is None or e[0] in keep_events]
        if kept:
            events.append([time, kept])
    song['events'] = events
    song.pop('sectionLengths', None)
    song.pop('sections', None)
    song.pop('sliderVelocities', None)
    song.pop('initialSpeed', None)
    song.pop('noteStyle', None)
    song['splashSkin'] = IMG + '/UI/noteData/splashes/noteSplashes'
    song['arrowSkin'] = IMG + '/UI/noteData/notes/' + arrow_skin
    song['disableNoteRGB'] = True
    cn.write_json(dst('data', song_id, song_id + '.json'), chart)
    return song


def write_audio(song_id, mod_song, voices=True):
    for name in (['Inst', 'Voices'] if voices else ['Inst']):
        path = hidden_file('songs/%s/%s.ogg' % (mod_song, name))
        print(song_id, name, cn.convert_audio(path, os.path.join(SONGS_DIR, song_id, name + '.ogg')))


# ---------------------------------------------------------------- escenarios, HUD y efectos
def src_image(lib, key):
    """Ruta (sin extension) de la imagen `key` de la biblioteca `lib` del mod ('hidden' = la del exe,
    'images' = la por defecto)."""
    if lib == 'hidden':
        return lib_image('hidden', key)
    base = os.path.join(ASSETS, *(['images'] if lib == 'images' else [lib, 'images']), *key.split('/'))
    if not os.path.exists(base + '.png'):
        raise SystemExit('No encuentro %s/%s' % (lib, key))
    return base


def image(lib, key, display=None, keep=None, rename=None, out_key=None):
    """Copia una imagen (o atlas Sparrow) del mod a images/crossedout/<lib>/<key>. `display` = escala maxima a la que
    se ve en pantalla (None: tal cual); si es menor que 1 se reduce (texture_fit). `keep` = prefijos de fotograma que
    se usan (el resto fuera). `rename` = {nombre viejo: nuevo} de fotogramas mal escritos en el atlas. `out_key` = otro
    nombre para el archivo (los que llevan espacios o parentesis)."""
    base = src_image(lib, key)
    out = dst('images', IMG, lib, *(out_key or key).split('/'))
    is_atlas = os.path.exists(base + '.xml')
    if not is_atlas:
        if display is None:
            cn.copy_file(base + '.png', out + '.png')
            return 1.0
        info = tf.fit_image(base + '.png', out + '.png', tf.fit_factor(display, 1.0))
        print(tf.describe(IMG + '/' + lib + '/' + key, info))
        return info['factor']
    f = tf.fit_factor(display, 1.0) if display is not None else 1.0
    if f < 1:
        tf.fit_sparrow(base + '.png', base + '.xml', out + '.png', out + '.xml', f)
        info = at.repack_sparrow(out + '.png', out + '.xml', out + '.png', out + '.xml', keep=keep)
    else:
        info = at.repack_sparrow(base + '.png', base + '.xml', out + '.png', out + '.xml', keep=keep)
    if rename:
        text = open(out + '.xml', encoding='utf-8').read()
        for old, new in rename.items():
            text = text.replace('name="%s' % old, 'name="%s' % new)
        open(out + '.xml', 'w', encoding='utf-8', newline='\n').write(text)
    print(at.describe(IMG + '/' + lib + '/' + key, info) + (' (reducido x%.2f)' % f if f < 1 else ''))
    return f


def first_frame_width(lib, key):
    subs = tf.read_sparrow(src_image(lib, key) + '.xml')
    return float(subs[0].get('frameWidth', subs[0]['width']))


def write_stage_images():
    # --- Cuphead (StageBG 'cuphead' y 'cupheadMad', StageFG 'cuphead' y 'cupheadMad')
    for key in ('BG-00', 'BG-01', 'Foreground', 'angry/CH-RN-00', 'angry/CH-RN-01', 'angry/CH-RN-02'):
        image('cup', key)
    # filtros a pantalla completa en camOVERLAY/camAura: setGraphicSize(FlxG.width). El de motas (CUpheqdshid) son 38
    # fotogramas de 1280x720 casi transparentes (127 MB): a la mitad, que en pantalla apenas se nota. El grano
    # (Grainshit) el mod lo crea invisible y no lo enseña nunca: no se copia.
    image('cup', 'CUpheqdshid', display=0.5 * 1280 / first_frame_width('cup', 'CUpheqdshid'),
          keep=['Cupheadshit_gif instance 1'])
    for key in ('angry/NewRAINLayer01', 'angry/NewRainLayer02'):
        image('cup', key, display=1280 / first_frame_width('cup', key), keep=['RainFirstlayer instance 1'])
    # --- Sans (StageBG 'sans': hall x1.5 y Waterfall x1.75; batalla x2)
    for key in ('hall', 'Waterfall', 'battleUI/battle', 'battleUI/GUITAR'):
        image('sans', key)
    # --- Bendy (StageBG 'bendy' x2, StageFG 'bendy')
    for key in ('BACKBACKgROUND', 'BackgroundwhereDEEZNUTSfitINYOmOUTH', 'MidGrounUTS', 'ForegroundEEZNUTS'):
        image('bendy', key)
    image('bendy', 'third/SammyBg', display=1.1 * ZOOM_BENDY, keep=['Sam instance'])
    image('bendy', 'third/Butchergang_Bg', display=3 * ZOOM_BENDY, keep=['Symbol 1 instance 1'])
    # --- Final (StageBG 'finale' y FinaleFG 'balls')
    image('finale', 'BGs/BG')
    for color in ('Red', 'Yellow', 'Pink', 'Blue'):
        # rojos: 50 sin escalar repartidos por el fondo; amarillo x3,5; rosa y azul x2 (FinaleFG)
        scale = {'Red': 1.0, 'Yellow': 3.5}.get(color, 2.0)
        image('hidden', 'portals/portal' + color, display=scale * ZOOM_BENDY, keep=['Idle i'])
    # circulos: setGraphicSize(w/1.196) + updateHitbox y luego scale.set(1.5) (Sans, Cup) o 2 (Bendy)
    for who in ('Sans', 'Cup', 'Bendy'):
        image('images', 'menus/title/%sCircle' % who, display=(2.0 if who == 'Bendy' else 1.5) * ZOOM_BENDY)
    image('finale', 'FX/daPoof', display=ZOOM_BENDY, keep=['poof'])


CHOMA_IMAGES = ['backgrounds', 'backgroundsSansNM', 'backgroundsCup', 'backgroundsCupNM',
                'backgroundsBendo', 'backgroundsBendoNM', 'backgroundsBoyfriend', 'Boxes', 'iconShit', 'iconShitNM',
                'bfOverlay', 'bendyOverlay', 'sansOverlay', 'cupOverlay', 'whiteOverlay', 'texts/Text1B',
                'texts/Text1T', 'texts/chomaONE', 'texts/crossedOutTwo', 'texts/guitarText',
                'texts/crossedOutThreeLeft', 'texts/crossedOutThreeRight']


def write_choma_images():
    """Las cajas de Choma (modo "Choma based"): imagenes de 1280x720 que el fork centra en pantalla. `backgrounds` lleva
    los cuatro fondos normales; `backgroundsSans` (solo el de Sans, igual) no lo usa el modo de cajas: no se copia."""
    for key in CHOMA_IMAGES:
        image('hidden', 'Choma/' + key)


def write_hud():
    for key in ('bars/cuphealthbar', 'bars/sanshealthbar', 'bars/bendyhealthbar', 'bars/timeBar'):
        image('UI', key)
    for color in ('green', 'blue', 'purple', 'red'):
        image('UI', 'guitarOverlays/' + color)
    # el SICK y el combo del fork (states/stages/extras/IndieHud.hx)
    for key in ('sick', 'good', 'bad', 'shit'):
        image('UI', 'ratings/' + key)
    for key in ['comboSpr'] + ['num%d' % i for i in range(10)]:
        image('UI', 'combos/' + key)
    write_icons()


def write_icons():
    """Iconos de Psych (dos fotogramas: normal y perdiendo) a partir del iconSheet del mod ("<personaje>-Idle" y
    "-Lose"); el del jugador es el de BF de siempre."""
    base = src_image('UI', 'iconSheet')
    sheet = Image.open(base + '.png').convert('RGBA')
    frames = {}
    for s in tf.read_sparrow(base + '.xml'):
        name = s['name'].rstrip('0123456789')
        if name in frames:
            continue
        x, y, w, h = (int(float(s[k])) for k in ('x', 'y', 'width', 'height'))
        fx, fy = -int(float(s.get('frameX', 0))), -int(float(s.get('frameY', 0)))
        fw, fh = int(float(s.get('frameWidth', w))), int(float(s.get('frameHeight', h)))
        frame = Image.new('RGBA', (fw, fh))
        frame.paste(sheet.crop((x, y, x + w, y + h)), (fx, fy))
        frames[name] = frame
    for name in sorted({n.rsplit('-', 1)[0] for n in frames}):
        idle = frames.get(name + '-Idle')
        lose = frames.get(name + '-Lose') or idle
        cell = 150
        icon = Image.new('RGBA', (cell * 2, cell))
        for i, fr in enumerate((idle, lose)):
            fr = fr.copy()
            if fr.width > cell or fr.height > cell:
                fr.thumbnail((cell, cell), Image.LANCZOS)
            icon.paste(fr, (i * cell + (cell - fr.width) // 2, (cell - fr.height) // 2), fr)
        icon.save(dst('images', 'icons', 'icon-co-' + name + '.png'))
    print('iconos:', ', '.join(sorted({n.rsplit('-', 1)[0] for n in frames})))


NOTE_SKINS = ['NOTE_assets', 'NOTE_assetsCHOMA', 'CUPNOTE_assets', 'DARKNOTE_assets', 'BLUENOTE_assets', 'ORANGENOTE_assets',
              'bounceONOTE_assets', 'PARRYNOTE_assets', 'INKNOTE_assets', 'SINNOTE_assets']
SPLASH_OFFSETS = {'noteSplashes': [(-38, -40), (-34, -44), (-38, -40), (-31, -39)], 'blueSplashes': [(-36, -44)] * 4,
                  'orangeSplashes': [(-36, -44)] * 4, 'sinSplashes': [(-42, -27)] * 4}
SPLASHES = ['noteSplashes', 'blueSplashes', 'orangeSplashes', 'bounceSplashes', 'parrySplashes', 'sinSplashes']


def write_notes():
    """Flechas y splashes del mod que usa la ruta normal (las de la genocida y las de Nightmare, fuera). El atlas de
    bounceO trae "bluee" por "blue"."""
    for name in NOTE_SKINS:
        image('UI', 'noteData/notes/' + name, rename={'bluee': 'blue'} if name.startswith('bounceO') else None)
    for name in SPLASHES:
        image('UI', 'noteData/splashes/' + name)
    # el centro del aro, en el centro de la flecha (29/12/2026; medido con .claude/lineas/centro_splash.py): sin esto salian 35 px a la izquierda y 43 arriba
    for name, offsets in SPLASH_OFFSETS.items():
        with open(dst('images', 'crossedout', 'UI', 'noteData', 'splashes', name + '.txt'), 'w', newline='\n') as f:
            f.write('note splash\n24 24\n' + '\n'.join('%d %d' % o for o in offsets) + '\n')


def write_mechanics():
    """Sprites de las mecanicas (balas de Cuphead, alarma y esquiva de Sans, iconos de ataque y esquiva, recortes y
    tinta de Bendy)."""
    image('cup', 'bull/Cuphead Hadoken', display=ZOOM_CUP, keep=['Hadolen instance 1', 'BurstFX'])
    image('cup', 'bull/Cupheadshoot', display=ZOOM_CUP)
    # las balas verdes tambien salen en la cascada (zoom 0,9): sin reducir
    image('cup', 'bull/GreenShit', keep=['GreenShit01', 'GreenShit02'])
    # HudStuff de Cuphead: la carta (parry) y su medidor vacio
    image('cup', 'Cardcrap', keep=['PARRY Card Pop out', 'Card Normal Pop out', 'Card Used'])
    image('cup', 'cardempty')
    image('cup', 'cardfull')
    image('sans', 'Mechs/BoneAttacks', keep=['Alarm instance 1', 'Bones boi instance 1'])
    image('sans', 'Mechs/DodgeAnims', keep=['Dodge instance 1'])
    image('UI', 'HudIcons')
    image('bendy', 'Cutouts/BendyCutouts')
    for i in range(1, 5):
        image('bendy', 'Damage0%d' % i)


def write_nightmare_images():
    """Lo que solo sale en Crossed Out Nightmare (songType 1): fondos de cada acto, laseres, alma, Gaster Blasters,
    huesos, saltos de Bendy, balas de Cuphead pesadilla e icono de correr."""
    # Cuphead pesadilla (devilBG x4) y los cuatro laseres (biblioteca escondida; scale 1,25 x 1,4)
    image('cup', 'nightmarecupbg')
    image('hidden', 'animations/strikes', display=1.4 * ZOOM_NM_CUP)
    image('cup', 'bull/NMcupheadBull', display=1.65 * ZOOM_NM_CUP)
    image('cup', 'bull/NMcupheadAttacks', display=ZOOM_NM_CUP, keep=['DeathBlast instance 1'])
    image('cup', 'bull/Roundabout', display=1.5 * ZOOM_NM_WF, keep=['Roundabout instance 1'])
    # Sans pesadilla: pasillo (changeMad), alarma de huesos azules/naranjas, alma, Gaster Blasters (8192x8192 en el
    # mod: se ven a zoom 0,35) y los huesos de la batalla
    image('sans', 'hallNM')
    image('sans', 'nmMechs/BoneAttacksNM', keep=['Alarm instance 1', 'Bones boi instance 1'])
    image('sans', 'Mechs/soulBasic')
    image('sans', 'Mechs/Gaster_blasterss', display=0.45, keep=['fefe instance 1'])
    image('sans', 'nmMechs/nmBone', display=2 * ZOOM_BATTLE)
    # la cascada de Nightmare es el fondo BG2 del final (x3,5)
    image('finale', 'BGs/BG2')
    # Bendy pesadilla (StageBG 'bendyNM': inky depths x2, DespairFire x2,3, primer plano x2,5), sus saltos (x3) y las
    # flechas que avisan del lado (x2)
    image('bendy', 'inky depths', out_key='inkyDepths')
    image('bendy', 'DespairFire', display=2.3 * ZOOM_NM_BENDY, keep=['Penis instance 1'])
    image('bendy', 'nightmareBendy_foreground')
    image('bendy', 'arrowFlicker')
    image('hidden', 'animations/NmBendyJump', display=3 * ZOOM_NM_BENDY)
    image('UI', 'HudIconsRun')
    # el final de Nightmare (x2,5; los colores giran)
    for key in ('BGs/BGNM', 'BGs/LightsNM', 'BGs/StandNM'):
        image('finale', key)
    image('finale', 'BGs/Arrow_colors(Property of Cruel Whispers)', out_key='BGs/ArrowColorsNM')


SOUNDS = [('sans', 'countdown'), ('sans', 'ping'), ('sans', 'notice'), ('sans', 'dodge'), ('sans', 'sansattack'),
          ('sans', 'hurt'), ('bendy', 'flash'), ('bendy', 'cutout'), ('bendy', 'inked'), ('cup', 'poof'),
          ('cup', 'shoot'), ('cup', 'dodge'), ('cup', 'hurt'), ('cup', 'parry')] + \
         [('cup', 'attacks/pea%d' % i) for i in range(6)] + [('cup', 'attacks/chaser%d' % i) for i in range(5)] + \
         [('shared', 'laser'), ('shared', 'jumpscare'), ('sans', 'readygas'), ('sans', 'shootgas'),
          ('bendy', 'nmbendy_jump'), ('bendy', 'nmbendy_land'), ('cup', 'pre_shoot'), ('cup', 'hurtBF')]


def write_sounds():
    for lib, name in SOUNDS:
        path = os.path.join(ASSETS, lib, 'sounds', name + '.ogg')
        out = os.path.join(SHARED, 'sounds', IMG, lib, name + '.ogg')
        print(lib, name, cn.convert_audio(path, out))


VIDEO_NAMES = ['doubleDown', 'finaleOne', 'doubleDownMad', 'bendyScream', 'finalScream']


def write_videos():
    for name in VIDEO_NAMES:
        cn.copy_file(os.path.join(ASSETS, 'videos', 'inGame', name + '.mp4'),
                     os.path.join(VIDEO_DIR, IMG, name + '.mp4'))


def embedded_font(name):
    """Una fuente que el exe lleva dentro (TTF u OTF), por el nombre que lleva en su tabla `name`."""
    data = open(EXE, 'rb').read()
    for sign in (b'OTTO', b'\x00\x01\x00\x00'):
        at_ = data.find(sign)
        while at_ >= 0:
            count = struct.unpack('>H', data[at_ + 4:at_ + 6])[0]
            tables = [(data[at_ + 12 + 16 * k:at_ + 16 + 16 * k],) + struct.unpack('>II', data[at_ + 20 + 16 * k:at_ + 28 + 16 * k])
                      for k in range(count)] if 6 < count < 30 and at_ + 12 + 16 * count < len(data) else []
            names = [t for t in tables if t[0] == b'name']
            if names:
                start, size = at_ + names[0][1], names[0][2]
                if name.encode() in data[start:start + size].replace(b'\0', b''):
                    return data[at_:at_ + max(t[1] + t[2] for t in tables)]
            at_ = data.find(sign, at_ + 4)
    raise SystemExit('No encuentro la fuente %s en el exe' % name)


def write_gameovers():
    """Los game over del mod, uno por acto (`states/stages/objects/IndieGameOvers.hx`)."""
    image('cup', 'BF_Ghost', keep=['thrtr instance 1'])
    for key in ('NewCupheadrunAnim', 'buttons', 'cuphead_death', 'cuphead_death2', 'death'):
        image('cup', key)
    for key in ('Soul_ded', 'Soul_dedBlue', 'gameover'):
        image('sans', key)
    image('bendy', 'restart')
    for lib, name in (('cup', 'death'), ('cup', 'select'), ('sans', 'utDie'), ('sans', 'snd_txtsans'), ('sans', 'snd_txtsansNM'),
                      ('bendy', 'jumpscare'), ('bendy', 'click')):
        print(lib, name, cn.convert_audio(os.path.join(ASSETS, lib, 'sounds', name + '.ogg'),
                                          os.path.join(SHARED, 'sounds', IMG, lib, name + '.ogg')))
    for path in ('shared/music/sans/GameOverSans', 'shared/music/sans/gameOverNormal', 'shared/music/sans/gameOverEnd',
                 'bendy/sounds/heartbeat'):
        name = path.split('/')[-1] + '.ogg'
        print(name, cn.convert_audio(os.path.join(ASSETS, *path.split('/')) + '.ogg', os.path.join(SHARED, 'music', IMG, name)))
    for name, out in (('Cuphead Memphis', 'indiecross-memphis.otf'), ('Comic Sans UT', 'indiecross-sans.ttf')):
        with open(os.path.join(ROOT, 'assets', 'fonts', out), 'wb') as f:
            f.write(embedded_font(name))
    cn.copy_file(os.path.join(ASSETS, 'videos', 'inGame', 'bendyDeath.mp4'), os.path.join(VIDEO_DIR, IMG, 'bendyDeath.mp4'))


def write_stage():
    for name, zoom in (('crossed-out', 0.61), ('crossed-out-nightmare', 0.61), ('choma', 0.9)):
        cn.write_json(dst('stages', name + '.json'), {
            'directory': '', 'defaultZoom': zoom, 'isPixelStage': False, 'stageUI': 'normal',
            'boyfriend': [0, 0], 'girlfriend': [0, 0], 'opponent': [0, 0], 'hide_girlfriend': True,
            'camera_boyfriend': [0, 0], 'camera_opponent': [0, 0], 'camera_girlfriend': [0, 0], 'camera_speed': 1,
        })
        cn.add_to_list(os.path.join(LISTS, 'data', 'stageList.txt'), name)


def write_week():
    cn.write_json(dst('weeks', WEEK + '.json'), {
        'songs': [['Crossed Out', 'co-cuphead', [171, 22, 74]], ['Crossed Out Nightmare', 'co-cupheadNightmare', [22, 22, 22]],
                  ['Choma', 'co-cuphead', [37, 75, 120]]],
        'weekCharacters': ['', 'bf', 'gf'], 'weekBackground': 'stage', 'storyName': 'Indie Cross: Crossed Out',
        'weekBefore': '', 'weekName': 'Indie Cross: Crossed Out', 'startUnlocked': True, 'difficulties': '',
        'hideStoryMode': True, 'hideFreeplay': False,
    })
    cn.add_to_list(os.path.join(LISTS, 'weeks', 'weekList.txt'), WEEK)


def main():
    if not os.path.exists(EXE):
        raise SystemExit('No encuentro el exe en ' + EXE)
    if not ONLY or 'chars' in ONLY:
        zooms = dict(CO_CHARS)
        for fork, zoom in NM_CHARS.items():
            zooms[fork] = max(zoom, zooms.get(fork, 0))
        zooms.update(CHOMA_CHARS)
        # los que comparten hoja, despues del suyo
        for fork, zoom in sorted(zooms.items(), key=lambda kv: kv[0] in SHARE_IMAGE):
            write_character(fork, zoom)
    if not ONLY or 'stage' in ONLY:
        write_stage_images()
        write_choma_images()
        write_nightmare_images()
        write_stage()
    if not ONLY or 'hud' in ONLY:
        write_hud()
        write_notes()
        write_mechanics()
    if not ONLY or 'sfx' in ONLY:
        write_sounds()
        write_videos()
    if not ONLY or 'gameover' in ONLY:
        write_gameovers()
    if not ONLY or 'week' in ONLY:
        write_week()
    if not ONLY or 'chart' in ONLY:
        write_chart('crossed-out', 'Crossed Out', 'data/crossedout/crossedout.json', 'data/crossedout/bumprates.json',
                    'crossed-out', 'bfNormal', 'cuphead')
        write_audio('crossed-out', 'crossedout')
        # Nightmare: el mismo chart y audio (songType 1 solo cambia lo que hace el escenario); empieza con Cuphead
        # enfadado y BF con lluvia (cupMAD desde el principio)
        write_chart('crossed-out-nightmare', 'Crossed Out Nightmare', 'data/crossedout/crossedout.json',
                    'data/crossedout/bumprates.json', 'crossed-out-nightmare', 'bfRain', 'cuphead-mad')
        write_audio('crossed-out-nightmare', 'crossedout')
        # Choma: el chart de verdad es choma.json (2335 notas, sin voces: Voices.ogg es una copia de Inst.ogg); de
        # bumprates.json solo los setBumpRate (la risa de BF la lanza el escenario en los pasos 764 y 766)
        write_chart('choma', 'Choma', 'data/choma/choma.json', 'data/choma/bumprates.json', 'choma', 'chomaBF',
                    'chomaCuphead', keep_events=['setBumpRate'], arrow_skin='NOTE_assetsCHOMA')
        write_audio('choma', 'choma', voices=False)
    print('Hecho')


if __name__ == '__main__':
    main()
