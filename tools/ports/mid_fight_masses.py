"""Importa las cinco canciones de Mid-Fight Masses: Repented (V-Slice, API 0.6.3) a este juego (18/12/2026).

Uso:  python tools/ports/mid_fight_masses.py [canciones...]   (sin nombres, las cinco; carpeta del mod con mod_dir)

Canciones (dificultad 'hard' de la variacion normal; ni la "alt" de Casanova ni las Pico Mix ni las Erect):
  - Casanova (Selever) en `theNothingWorld` ('mfm-void'), con BF y la GF de siempre.
  - Parish (Sarvente) en `church` ('mfm-church'), con el BF y la GF del mod (bfmasses, gfmasses).
  - Worship (Sarvente enfadada) en `churchRainy` ('mfm-church-rainy'), con BF y GF del coche.
  - Zavodila (Ruv) en `churchStormy` ('mfm-church-stormy'), con BF y GF del coche.
  - Gospel (Sarvente demonio) en `churchDeath` ('mfm-church-death'), con BF y GF del coche.
Con el conversor comun (tools/ports/vslice.py): charts con sus eventos de V-Slice y escenarios con sus props. Los
personajes se escriben aqui con las mismas cuentas (centro de abajo del primer fotograma del atlas principal) porque
cada atlas se reempaqueta con solo los fotogramas de las animaciones que salen en el juego (los del mod son de hasta
8192x8192 con las escenas de modo historia dentro). BF y GF del coche (el mod usa los del juego base) llevan las
texturas que ya hay (las de Psych, de vamp.py) con los offsets del JSON del mod; su muerte, la del BOYFRIEND del mod.
Los atlas animados del escenario se reducen segun el zoom maximo de su cancion y se reempaquetan.
Lo de los scripts .hxc (lluvia, petalos, niebla, filtros de color, borde rojo, estela de Selever, mecanicas de Ruv y
del demonio) lo hace `MFMStage`. Sin dialogos ni escenas de modo historia.
"""
import os
import sys
import xml.etree.ElementTree as ET

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/, para mods_root
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # tools/ports
from mods_root import mod_dir  # noqa: E402
import atlas_tools as at  # noqa: E402
import codename as cn  # noqa: E402
import texture_fit as tf  # noqa: E402
import vslice as vs  # noqa: E402

MOD = mod_dir('mid-fight-masses')
CHAR_IMG = 'characters/mfm'
WEEK = 'fp_mfm'
COLOR = [247, 165, 200]
SCRATCH = os.path.join(os.environ.get('TEMP', '/tmp'), 'mfm-port')
GREEN = [102, 255, 51]
RED = [255, 0, 0]  # la barra de V-Slice es siempre roja (rival) y verde (BF): Constants.COLOR_HEALTH_BAR_RED/GREEN

SONGS = {
    'casanova': {'title': 'Casanova', 'stage': 'mfm-void', 'opponent': 'mfm-selever', 'player': 'vs-bf', 'gf': 'vs-gf',
                 'dead': 'vs-bf-dead', 'voices': ('bf', 'selever'), 'icon': 'mfm-selever'},
    'parish': {'title': 'Parish', 'stage': 'mfm-church', 'opponent': 'mfm-sarvente', 'player': 'mfm-bf',
               'gf': 'mfm-gf', 'dead': 'mfm-bf-dead', 'voices': ('bf', 'sarvente'), 'icon': 'mfm-sarvente'},
    'worship': {'title': 'Worship', 'stage': 'mfm-church-rainy', 'opponent': 'mfm-sarvente-angry',
                'player': 'mfm-bf-car', 'gf': 'mfm-gf-car', 'dead': 'mfm-bf-car-dead', 'voices': ('bf', 'sarvente'),
                'icon': 'mfm-sarvente-angry'},
    'zavodila': {'title': 'Zavodila', 'stage': 'mfm-church-stormy', 'opponent': 'mfm-ruv', 'player': 'mfm-bf-car',
                 'gf': 'mfm-gf-car', 'dead': 'mfm-bf-car-dead', 'voices': ('bf', 'ruv'), 'icon': 'mfm-ruv'},
    # V-Slice busca Voices-<personaje> quitando sufijos: bf-car -> bf, sarvente-demon -> sarvente
    'gospel': {'title': 'Gospel', 'stage': 'mfm-church-death', 'opponent': 'mfm-sarvente-demon',
               'player': 'mfm-bf-car', 'gf': 'mfm-gf-car', 'dead': 'mfm-bf-car-dead', 'voices': ('bf', 'sarvente'),
               'icon': 'mfm-sarvente-demon'},
}

SING = ['singLEFT', 'singDOWN', 'singUP', 'singRIGHT']
MISS = [s + 'miss' for s in SING]
HOLD = [s + '-hold' for s in SING]
DEATH = ['firstDeath', 'deathLoop', 'deathConfirm']
# (id del mod, nombre en Psych, animaciones que salen, jugador, color de la barra, icono)
CHARS = [
    ('selever', 'mfm-selever', ['idle'] + SING + ['EYP'], False, RED, 'mfm-selever'),
    ('sarvente', 'mfm-sarvente', ['idle'] + SING, False, RED, 'mfm-sarvente'),
    ('sarventeangry', 'mfm-sarvente-angry',
     ['idle', 'tired', 'idle-hold'] + SING + HOLD + [s + '-alt' for s in SING] + [s + '-alt-hold' for s in SING],
     False, RED, 'mfm-sarvente-angry'),
    ('ruv', 'mfm-ruv', ['idle', 'idle-hold'] + SING + HOLD, False, RED, 'mfm-ruv'),
    ('sarvente-demon', 'mfm-sarvente-demon', ['idle'] + SING, False, RED, 'mfm-sarvente-demon'),
    # BF y GF del mod (Parish). GF sin "sad": en V-Slice no llora al fallar (solo "drop70" al romper un combo de 70)
    ('bfmasses', 'mfm-bf', ['idle'] + SING + MISS, True, GREEN, 'bf'),
    ('gfmasses', 'mfm-gf', ['danceLeft', 'danceRight', 'combo50', 'drop70'], False, [165, 0, 77], 'gf'),
]
ICONS = {'ruv': 'mfm-ruv', 'sarvente-demon': 'mfm-sarvente-demon', 'sarvente': 'mfm-sarvente',
         'sarventeangry': 'mfm-sarvente-angry', 'selever': 'mfm-selever'}

# escenarios: (id del mod, nombre en Psych, carpeta de imagenes, zoom maximo de su cancion, props que no se cargan)
# El zoom maximo sale de sus ZoomCamera (con el golpe de camara); Casanova sube a 1,3 medio segundo al empezar, en
# Selever (las capas grandes son el degradado y el fondo blanco). flyingDove: alpha 0 y ningun script la usa.
STAGES = [
    ('theNothingWorld', 'mfm-void', 'mfm/void', 0.75, []),
    ('church', 'mfm-church', 'mfm/church', 0.75, ['flyingDove']),
    ('churchRainy', 'mfm-church-rainy', 'mfm/church-rainy', 1.0, ['flyingDove']),
    ('churchStormy', 'mfm-church-stormy', 'mfm/church-stormy', 1.05, []),
    ('churchDeath', 'mfm-church-death', 'mfm/church-death', 0.85, []),
]
# blend = 0 (ADD) que les ponen los scripts de los escenarios
ADD_PROPS = {'church': ['sunnyGradient'], 'churchRainy': ['rainyGradient'],
             'churchStormy': ['stormyGradient', 'zavodillaGradient', 'moonglow'],
             'churchDeath': ['theGradient', 'flamingLeft', 'flamingRight']}


def frame_used(name, prefix, indices):
    """Si flixel usa el fotograma `name` para addByPrefix(prefix) o addByIndices(prefix, indices)."""
    if not name.startswith(prefix):
        return False
    if not indices:
        return True
    rest = name[len(prefix):]
    return rest.isdigit() and int(rest) in indices


def anim_entry(a, scale=1.0, hb=(0, 0), name=None):
    n = name or a['name']
    off = a.get('offsets', [0, 0]) or [0, 0]
    return {'anim': n[:-5] + '-loop' if n.endswith('-hold') else n, 'name': a['prefix'],
            'fps': a.get('frameRate', 24), 'loop': bool(a.get('looped', False)),
            'indices': a.get('frameIndices', []) or [],
            'offsets': [round(off[0] * scale + hb[0]), round(off[1] * scale + hb[1])]}


def write_char(out, data, anims, image, origin, *, is_player, color, icon):
    """characters/<out>.json de Psych con la posicion de V-Slice (ver vslice.convert_character)."""
    scale = float(data.get('scale', 1) or 1)
    goff = data.get('offsets', [0, 0]) or [0, 0]
    cam = data.get('cameraOffsets', [0, 0]) or [0, 0]
    W, H = origin[0] * 2 * scale, origin[1] * scale
    psych = {
        'animations': anims,
        'image': image,
        'scale': scale,
        'sing_duration': data.get('singTime', 8.0),
        'healthicon': icon,
        'position': [round(-W / 2 + goff[0] * scale), round(-H + goff[1] * scale)],
        # V-Slice: el punto de camara es el centro del sprite YA colocado (con los offsets globales) mas cameraOffsets
        'camera_position': [round(cam[0] + goff[0] * scale), round(-H / 2 + cam[1] + goff[1] * scale)],
        # igual que en V-Slice, tambien en el jugador: alli Stage.addCharacter lo gira (flipX = !flipX) y aqui lo hace Character
        'flip_x': bool(data.get('flipX', False)),
        'no_antialiasing': bool(data.get('isPixel', False)),
        'healthbar_colors': color,
        'vocals_file': '',
        '_editor_isPlayer': is_player,
    }
    cn.write_json(os.path.join(vs.SHARED, 'characters', out + '.json'), psych)
    cn.add_to_list(os.path.join(vs.LISTS, 'data', 'characterList.txt'), out)


def mod_char(char_id, out, keep, is_player, color, icon, extra=()):
    """Personaje del mod con su atlas principal reempaquetado (solo los fotogramas de `keep` y de `extra`, las
    animaciones de otro personaje que comparte el atlas). Devuelve (datos del mod, imagen de Psych, origen)."""
    data = vs.read_json(os.path.join(MOD, 'data', 'characters', char_id + '.json'))
    main = data['assetPath']
    by_name = {a['name']: a for a in data['animations']}
    anims = [by_name[n] for n in keep]
    for a in anims:
        if a.get('assetPath', main) != main:
            raise SystemExit(f'{char_id}/{a["name"]}: animacion de otro atlas ({a["assetPath"]})')
    used = anims + list(extra)
    src_png = vs.find_asset(MOD, main, '.png')
    src_xml = vs.find_asset(MOD, main, '.xml')
    tree = ET.parse(src_xml)
    root = tree.getroot()
    total = 0
    for s in list(root.iter('SubTexture')):
        total += 1
        if not any(frame_used(s.get('name'), a['prefix'], a.get('frameIndices')) for a in used):
            root.remove(s)
    os.makedirs(SCRATCH, exist_ok=True)
    filtered = os.path.join(SCRATCH, char_id + '.xml')
    tree.write(filtered, encoding='utf-8')
    image = CHAR_IMG + '/' + out
    dst = os.path.join(vs.SHARED, 'images', image)
    info = at.repack_sparrow(src_png, filtered, dst + '.png', dst + '.xml')
    print(at.describe(out, info), f'({len(root.findall("SubTexture"))} de {total} fotogramas)')
    fw, fh = vs.first_frame_size(src_xml)
    iw, ih = vs.start_frame_size(src_xml, data)  # caja de V-Slice: el fotograma de 'idle' (ver vslice.start_frame_size)
    scale = float(data.get('scale', 1) or 1)
    hb = (0.5 * fw * (1 - scale), 0.5 * fh * (1 - scale))
    write_char(out, data, [anim_entry(a, scale, hb) for a in anims], image, (iw / 2, ih),
               is_player=is_player, color=color, icon=icon)
    return data, image, (iw / 2, ih)


def characters():
    bf_data = vs.read_json(os.path.join(MOD, 'data', 'characters', 'bfmasses.json'))
    bf_anims = {a['name']: a for a in bf_data['animations']}
    car_data = vs.read_json(os.path.join(MOD, 'data', 'characters', 'bf-car.json'))
    car_anims = {a['name']: a for a in car_data['animations']}
    for char_id, out, keep, is_player, color, icon in CHARS:
        # el atlas de BF lleva tambien sus muertes (las de Parish y, con otros offsets, las del coche)
        extra = [bf_anims[n] for n in DEATH] if char_id == 'bfmasses' else []
        data, image, origin = mod_char(char_id, out, keep, is_player, color, icon, extra)
        if char_id == 'bfmasses':
            bf_image = image
            write_char('mfm-bf-dead', data, [anim_entry(bf_anims[n]) for n in DEATH], image, origin,
                       is_player=True, color=GREEN, icon='bf')
    # BF y GF del coche: las texturas de Psych que ya hay (vamp.py) con los JSON del mod (los del juego base de
    # V-Slice: idle de BF a (-5, 0), bucles "-hold" con los fotogramas 10-13, camara de GF 200 px mas arriba)
    car_xml = os.path.join(vs.SHARED, 'images', 'characters', 'bfCar.xml')
    fw, fh = vs.start_frame_size(car_xml, car_data)
    keep = ['idle', 'idle-hold'] + SING + HOLD + MISS
    write_char('mfm-bf-car', car_data, [anim_entry(car_anims[n]) for n in keep], 'characters/bfCar',
               (fw / 2, fh), is_player=True, color=GREEN, icon='bf')
    # su muerte usa el BOYFRIEND (en el mod, el de bfmasses) con el origen del coche, como en V-Slice
    write_char('mfm-bf-car-dead', car_data, [anim_entry(car_anims[n]) for n in DEATH], bf_image,
               (fw / 2, fh), is_player=True, color=GREEN, icon='bf')
    gf_data = vs.read_json(os.path.join(MOD, 'data', 'characters', 'gf-car.json'))
    gf_anims = {a['name']: a for a in gf_data['animations']}
    gw, gh = vs.start_frame_size(os.path.join(vs.SHARED, 'images', 'characters', 'gfCar.xml'), gf_data)
    write_char('mfm-gf-car', gf_data, [anim_entry(gf_anims[n]) for n in ('danceLeft', 'danceRight')],
               'characters/gfCar', (gw / 2, gh), is_player=False, color=[165, 0, 77], icon='gf')
    for icon_id, out in ICONS.items():
        vs.copy_icon(MOD, icon_id, out)


def stages():
    for src, out, folder, max_zoom, skip in STAGES:
        data = vs.read_json(os.path.join(MOD, 'data', 'stages', src + '.json'))
        factors = {}
        for p in data['props']:
            if p['assetPath'].startswith('#') or p['name'] in skip:
                continue
            scale = p.get('scale', [1, 1])
            scale = max(scale) if isinstance(scale, list) else scale
            f = tf.fit_factor(scale, max_zoom * 1.05)  # 1,05: golpe de camara
            if f < 1:
                factors[p['name']] = round(f, 3)
        res = vs.convert_stage(MOD, src, out, folder, factors=factors, skip=skip)
        # los atlas animados, reempaquetados sin perdida (los del mod tienen mucho hueco y fotogramas repetidos)
        for p in res['vslice']['props']:
            if p.get('anims'):
                png = os.path.join(vs.SHARED, 'images', p['image'] + '.png')
                xml = os.path.join(vs.SHARED, 'images', p['image'] + '.xml')
                info = at.repack_sparrow(png, xml, png, xml)
                print(' ', at.describe(p['name'], info))
            if p['name'] in ADD_PROPS.get(src, []):
                p['blend'] = 'add'
        cn.write_json(os.path.join(vs.SHARED, 'stages', out + '.json'), res)
        print(out, 'factores:', factors)


def extras():
    """Lo que anaden los scripts: petalos, niebla (lluvia y tormenta)."""
    src = os.path.join(MOD, 'shared', 'images', 'stages', 'church')
    for name, sub in (('petals', 'petals'), ('mistMid', 'rainy'), ('mistBack', 'rainy')):
        cn.copy_file(os.path.join(src, sub, name + '.png'), os.path.join(vs.SHARED, 'images', 'mfm', name + '.png'))
        if name == 'petals':
            cn.copy_xml(os.path.join(src, sub, name + '.xml'), os.path.join(vs.SHARED, 'images', 'mfm', name + '.xml'),
                        name + '.png')


def song(key):
    c = SONGS[key]
    inst = cn.probe(os.path.join(MOD, 'songs', key, 'Inst.ogg'))['duration'] * 1000
    chart, unknown = vs.convert_chart(MOD, key, title=c['title'], player=c['player'], opponent=c['opponent'],
                                      gf=c['gf'], stage=c['stage'], inst_ms=inst, extra={'gameOverChar': c['dead']})
    vs.write_chart(key, chart)
    audio = vs.copy_audio(MOD, key, key, player_voice=c['voices'][0], opponent_voice=c['voices'][1])
    notes = sum(len(s['sectionNotes']) for s in chart['notes'])
    print(f"{c['title']}: {notes} notas, {sum(len(e[1]) for e in chart['events'])} eventos, {chart['bpm']} BPM,"
          f" velocidad {chart['speed']}; tipos sin convertir: {unknown}; audio: {sorted(audio)}")


def main():
    keys = sys.argv[1:] or list(SONGS)
    characters()
    stages()
    extras()
    for k in keys:
        song(k)
    vs.write_week(WEEK, 'Mid-Fight Masses', [(SONGS[k]['title'], SONGS[k]['icon'], COLOR) for k in SONGS])
    print('Hecho. Falta registrar', WEEK, 'en weekList.txt y los escenarios en PlayState (MFMStage).')


if __name__ == '__main__':
    main()
