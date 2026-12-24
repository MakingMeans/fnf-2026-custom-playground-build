"""Importa Killbind y TR-BK (Evil B01-K1LL3R, mod de FPS Plus 1.9) a este juego.

Uso:  python -I tools/ports/evil_bk_killbind.py [carpeta del mod]     (por defecto <MODS>/evil-b01-k1ll3r)

Va despues de evil_bk.py (Launch Sequence): reutiliza sus imagenes del garaje y su atlas de BK. En dificil (nivel 6).
Deja, por cancion (killbind y tr-bk):
  assets/base_game/shared/data/<cancion>/<cancion>-hard.json   chart, con los tipos de nota del mod, y eventos "KB ..."
  assets/base_game/songs/<cancion>/Inst.ogg, Voices-Player.ogg, Voices-Opponent.ogg
y para las dos:
  assets/base_game/shared/sounds/evil-bk/start-up.ogg, laughing.ogg     la entrada de TR-BK
  assets/base_game/shared/stages/killbind-garage.json
  assets/base_game/shared/images/evil-bk/dad, einhoff (atlas de Animate), turn-off y force-miss (.png/.xml)
  assets/base_game/shared/images/characters/evil-bk/bf/
  assets/base_game/shared/characters/bf-bk.json, bf-bk-dead.json, bk-rival.json
Lo que hace el codigo del mod (BkGarage.hxc, BKNotes.hxc, BKEvents.hxc) y su motor, en KillbindStage.
No van en ninguna semana, ni en Freeplay ni en el mapa: las abre la historia (o `-song killbind` / `-song tr-bk`). Es idempotente.
"""
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # tools/ports
from PIL import Image  # noqa: E402
from mods_root import mod_dir  # noqa: E402
import codename as cn  # noqa: E402
import vslice as vs  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
MOD = sys.argv[1] if len(sys.argv) > 1 else mod_dir('evil-b01-k1ll3r')
ART = os.path.join(MOD, 'images', 'tuesday1')
SHARED = os.path.join(ROOT, 'assets', 'base_game', 'shared')
SONGS = os.path.join(ROOT, 'assets', 'base_game', 'songs')
LISTS = os.path.join(ROOT, 'assets', 'shared')
KEY = 'evil-bk'
# id de la cancion aqui -> (nombre que se ve, carpeta de su audio en el mod)
TRACKS = {'tr-bk': ('TR-BK', 'TR-BK'), 'killbind': ('Killbind', 'Killbind')}
ZOOM = 0.8

# BaseStage de FPS Plus (dad 314.5,867; bf 975.5,862; gf 751.5,778) con lo que mueve BkGarage.hxc: los pies centrados
DAD = (314.5, 847)
BF = (1105.5, 872)
GF = (731.5, 758)


def dst(*parts):
    path = os.path.join(SHARED, *parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    return path


def seconds(value, beat):
    """Tiempo de un evento de FPS Plus: "3b" = pulsos, "2s" = pasos y sin letra, segundos."""
    if value.endswith('b'):
        return float(value[:-1]) * beat
    if value.endswith('s'):
        return float(value[:-1]) * beat / 4
    return float(value)


def num(value):
    return '%g' % round(value, 4)


def convert_events(song, beat):
    """Cada evento, "KB <nombre>" con sus valores ya completados (los de serie, de CameraEvents.hxc y compania)."""
    data = cn.read_json(os.path.join(MOD, 'data', 'songs', song, 'events.json'))
    groups = {}
    for event in data['events']:
        name, *args = event['tag'].split(';')

        def arg(i, default):
            return args[i] if i < len(args) and args[i] else default

        def tween(i, default_time, default_ease):
            return '%s,%s' % (num(seconds(arg(i, default_time), beat)), arg(i + 1, default_ease))
        v1, v2 = '', ''
        if name == 'camFocus':
            v1 = '%s,%s,%s' % (arg(0, 'bf'), arg(1, '0'), arg(2, '0'))
            v2 = tween(3, '1.9', 'expoOut')
        elif name == 'camFocusBetween':
            v1 = '%s,%s,%s,%s,%s' % (arg(0, 'dad'), arg(1, 'bf'), arg(2, '0.5'), arg(3, '0'), arg(4, '0'))
            v2 = tween(5, '1.9', 'expoOut')
        elif name == 'camZoom':
            relative = arg(3, 'true').lower().startswith('t')
            v1 = num(float(arg(0, '1')) * (ZOOM if relative else 1))
            v2 = tween(1, '4b', 'quadInOut')
        elif name == 'camBopFreq':
            v1 = arg(0, '4')
        elif name == 'camBop':
            v1, v2 = arg(0, '1'), tween(1, '0.8', 'quintOut')
        elif name == 'camBopIntensity':
            v1 = arg(0, '1')
        elif name in ('toggleAnimLock', 'playVocals'):
            v1 = arg(0, 'bf')
        elif name in ('playAnim', 'setAnimSet'):
            v1, v2 = arg(0, 'bf'), arg(1, '')
        elif name in ('allowDeath', 'allowPlayerInput'):
            v1 = arg(0, 'true')
        elif name == 'tweenHealthToZero':
            v1 = num(seconds(arg(0, '1b'), beat))
        elif name == 'setHudAlpha':
            v1, v2 = arg(0, '1'), num(seconds(arg(1, '0'), beat))
        elif name not in ('toggleVocalVolumeLock', 'garage-gameoverFakeout', 'garage-turnOff'):
            raise SystemExit('Evento sin portar: ' + event['tag'])
        groups.setdefault(event['time'], []).append(['KB ' + name, v1, v2])
    return [[time, group] for time, group in sorted(groups.items())]


def write_song(song):
    title, audio_folder = TRACKS[song]
    chart = cn.read_json(os.path.join(MOD, 'data', 'songs', song, 'chart-hard.json'))
    bpm = chart['meta']['bpm'][0]['bpm']
    assert len(chart['meta']['bpm']) == 1
    step_ms = 60000 / bpm / 4
    section_ms = step_ms * 16
    notes = sorted(chart['notes'], key=lambda n: (n['time'], not n['player'], n['direction']))
    total = int(max(n['time'] for n in notes) // section_ms) + 2
    sections = [{'sectionNotes': [], 'sectionBeats': 4, 'mustHitSection': True, 'gfSection': False, 'altAnim': False,
                 'changeBPM': False, 'bpm': bpm} for _ in range(total)]
    for note in notes:
        # length va en pasos
        out = [note['time'], note['direction'] + (0 if note['player'] else 4), note['length'] * step_ms]
        if note['tag']:
            out.append(note['tag'])
        sections[int((note['time'] + 1) // section_ms)]['sectionNotes'].append(out)
    for section in sections:  # solo para el editor: la camara la mueven los eventos (en psych_v1, 0-3 es siempre el jugador)
        section['mustHitSection'] = sum(1 for n in section['sectionNotes'] if n[1] < 4) * 2 >= len(section['sectionNotes'])
    cn.write_json(dst('data', song, song + '-hard.json'), {
        'song': title, 'notes': sections, 'events': convert_events(song, 60 / bpm), 'bpm': bpm,
        'speed': chart['meta']['scroll'], 'offset': 0, 'needsVoices': True, 'player1': 'bf-bk', 'player2': 'bk-rival',
        'gfVersion': 'gf-mm', 'stage': 'killbind-garage', 'format': 'psych_v1', 'gameOverChar': 'bf-bk-dead',
    })
    for audio in ('Inst', 'Voices-Player', 'Voices-Opponent'):
        cn.convert_audio(os.path.join(MOD, 'songs', audio_folder, audio + '.ogg'),
                         os.path.join(SONGS, song, audio + '.ogg'))


def animations(info, table):
    """table: {animacion: (etiqueta, bucle, ultimos)}; con `ultimos`, solo los ultimos n fotogramas (el bucle final)."""
    x0, y0 = info['bounds'][:2]
    out = []
    for anim, spec in table.items():
        label, loop = spec[0], spec[1]
        start, length = info['labels'][label]
        indices = list(range(start, start + length))
        if len(spec) > 2:
            indices = indices[-spec[2]:]
        out.append({'anim': anim, 'name': info['symbol'], 'fps': 24, 'loop': loop, 'indices': indices,
                    'offsets': [round(x0), round(y0)]})
    return out


def write_character(folder, name, table, *, player, flip, icon, color, reposition=(0, 0)):
    info = vs.animate_info(os.path.join(ART, folder))
    image = 'characters/%s/%s' % (KEY, folder)
    vs.copy_animate(os.path.join(ART, folder), dst('images', image, 'x')[:-2])
    x0, y0, x1, y1 = info['bounds']
    cn.write_json(dst('characters', name + '.json'), {
        'animations': animations(info, table), 'image': image, 'scale': 1, 'sing_duration': 4, 'healthicon': icon,
        'position': [round(-(x1 - x0) / 2 + reposition[0]), round(-(y1 - y0) + reposition[1])], 'camera_position': [0, 0],
        'flip_x': flip, 'no_antialiasing': False, 'healthbar_colors': color, 'vocals_file': '',
        '_editor_isPlayer': player,
    })
    cn.add_to_list(os.path.join(LISTS, 'data', 'characterList.txt'), name)


DIRS = (('LEFT', 'Left'), ('DOWN', 'Down'), ('UP', 'Up'), ('RIGHT', 'Right'))


def bf_table():
    """BfBk.hxc: el reposo alterna danceLeft/danceRight; "-worried" es el set de animaciones de 0:55 en adelante."""
    table = {'danceLeft': ('Idle', False), 'danceRight': ('Idle', False),
             'danceLeft-worried': ('Idle Worried 1', False), 'danceRight-worried': ('Idle Worried 2', False),
             'danceLeft-worried-loop': ('Idle Worried 1', True, 6), 'danceRight-worried-loop': ('Idle Worried 2', True, 6)}
    for up, label in DIRS:
        table['sing' + up] = ('Sing ' + label, False)
        table['sing' + up + '-worried'] = ('Sing %s Worried' % label, False)
        table['sing%smiss' % up] = ('Miss ' + label, False)
        table['sing%smiss-worried' % up] = ('Miss ' + label, False)  # sin miss propio: el normal
    table.update({'hey': ('Hey', False), 'cheer': ('Cheer', False),
                  'fuck': ('Fuck Dude... Fuck...', False), 'fuck-loop': ('Fuck Dude... Fuck...', True, 4),
                  'killbind': ('Killbind', False), 'killbind-loop': ('Killbind', True, 65)})
    return table


def bk_table():
    """Bk.hxc entero: cantos alternativos (una palabra en la cara), risas y el modo del falso game over."""
    table = {'danceLeft': ('Idle Up', False), 'danceRight': ('Idle Down', False),
             'danceLeft-gameover': ('Idle Green', False), 'danceRight-gameover': ('Idle Blue', False),
             'laugh': ('LOL', False), 'laugh-gameover': ('LOL Alt', False), 'startUp': ('Start Up', False),
             'singUP-up': ('Sing Up Up', False), 'singLEFT-keep': ('Sing Left Keep', False),
             'singRIGHT-try': ('Sing Right Try', False), 'singDOWN-to': ('Sing Down To', False),
             'singLEFT-this': ('Sing Left This', False)}
    for up, label in DIRS:
        table['sing' + up] = ('Sing ' + label, False)
    return table


def write_dead():
    """El game over de antes del final: el del BF de Mario's Madness, contado desde los pies (BfBkDead usa el de su motor)."""
    data = cn.read_json(os.path.join(LISTS, 'characters', 'bf-mm-dead.json'))
    idle = next(s for s in vs.tf.read_sparrow(os.path.join(LISTS, 'images', 'characters', 'bf-mm.xml'))
                if s['name'] == 'IDLE0000')
    width, height = float(idle.get('frameWidth', idle['width'])), float(idle.get('frameHeight', idle['height']))
    # en el escenario de serie BF va en (770,450) y el muerto en (600,170)
    data['position'] = [round(-170 - width / 2), round(-280 - height)]
    cn.write_json(dst('characters', 'bf-bk-dead.json'), data)


def write_force_miss():
    """La piel "ForceMiss": la misma X animada en las cuatro columnas, al tamano que en FPS Plus (130 px * 0,8)."""
    folder = os.path.join(ART, 'notes')
    sheet = Image.open(os.path.join(folder, 'miss.png')).convert('RGBA')
    xml = open(os.path.join(folder, 'miss.xml'), encoding='utf-8-sig').read()
    scale = 0.8 / 0.7  # Psych dibuja las notas al 0,7
    size = (round(130 * scale), round(135 * scale))
    frames = []
    for tag in re.findall(r'<SubTexture [^>]*/>', xml):
        a = dict(re.findall(r'(\w+)="([^"]*)"', tag))
        x, y, w, h = (int(a[k]) for k in ('x', 'y', 'width', 'height'))
        canvas = Image.new('RGBA', (130, 135))
        canvas.paste(sheet.crop((x, y, x + w, y + h)), (-int(a.get('frameX', 0)), -int(a.get('frameY', 0))))
        frames.append(canvas.resize(size, Image.LANCZOS))
    atlas = Image.new('RGBA', ((size[0] + 2) * len(frames), size[1]))
    lines = []
    for i, frame in enumerate(frames):
        atlas.paste(frame, ((size[0] + 2) * i, 0))
        for colour in ('purple', 'blue', 'green', 'red'):
            lines.append('\t<SubTexture name="%s%04d" x="%d" y="0" width="%d" height="%d"/>'
                         % (colour, i, (size[0] + 2) * i, size[0], size[1]))
    atlas.save(dst('images', KEY, 'force-miss.png'))
    with open(dst('images', KEY, 'force-miss.xml'), 'w', encoding='utf-8', newline='\n') as f:
        f.write('<?xml version="1.0" encoding="utf-8"?>\n<TextureAtlas imagePath="force-miss.png">\n%s\n</TextureAtlas>\n'
                % '\n'.join(sorted(lines)))


def write_turn_off():
    """El apagado de la tele (atlas de Animate "turn-off"), ya montado en pantalla: el blanco de cada fotograma, al 0,696 del mod y
    centrado en (640, 360). En el atlas la raya se cierra hacia un lado y colocada por su caja salia descentrada. El negro de
    debajo lo pone KillbindStage."""
    folder = os.path.join(ART, 'stage', 'turn-off')
    anim = cn.read_json(os.path.join(folder, 'Animation.json'))
    sheet = Image.open(os.path.join(folder, 'spritemap1.png')).convert('RGBA')
    parts = {}
    for sprite in cn.read_json(os.path.join(folder, 'spritemap1.json'))['ATLAS']['SPRITES']:
        q = sprite['SPRITE']
        part = sheet.crop((q['x'], q['y'], q['x'] + q['w'], q['y'] + q['h']))
        parts[q['name']] = part.transpose(Image.ROTATE_90) if q.get('rotated') else part
    symbols = {x['SN']: x['TL']['L'][0]['FR'][0]['E'][0]['ASI']['N'] for x in anim['SD']['S']}
    layer = next(x for x in anim['AN']['TL']['L'] if x['LN'] == 'Layer 8')
    crops, frames = [], []  # frames: (indice del recorte, x, y en pantalla)
    for key in layer['FR']:
        element = key['E'][0]
        if 'SI' in element:
            symbol = element['SI']
            name, alpha = symbols[symbol['SN']], symbol.get('C', {}).get('AM', 1)
        else:
            name, alpha = element['ASI']['N'], 1
        image = parts[name]
        image = image.resize((round(image.width * 0.696), round(image.height * 0.696)), Image.LANCZOS)
        mask = image.getchannel('A').point(lambda v: 255 if v > 32 else 0)
        left, _, right, _ = mask.getbbox()
        # en alto, el centro de la raya: las filas con al menos la mitad de blanco que la mas llena (los remates no cuentan)
        rows = [sum(mask.crop((0, y, mask.width, y + 1)).histogram()[255:]) for y in range(mask.height)]
        full = [y for y, n in enumerate(rows) if n >= max(rows) / 2]
        x, y = round(640 - (left + right) / 2), round(360 - (full[0] + full[-1] + 1) / 2)
        box = (max(0, -x), max(0, -y), min(image.width, 1280 - x), min(image.height, 720 - y))
        crop = image.crop(box)
        if crop.width == 1280:  # el remate del dibujo sube como un pico en el borde derecho: se sigue la raya hasta el final
            crop.paste(crop.crop((1255, 0, 1256, crop.height)).resize((25, crop.height)), (1255, 0))
        crop.putalpha(crop.getchannel('A').point(lambda v: round(v * alpha)))
        crops.append(crop)
        frames += [(len(crops) - 1, x + box[0], y + box[1])] * key['DU']
    atlas = Image.new('RGBA', (max(c.width for c in crops), sum(c.height + 2 for c in crops)))
    tops, top = [], 0
    for crop in crops:
        atlas.paste(crop, (0, top))
        tops.append(top)
        top += crop.height + 2
    atlas.save(dst('images', KEY, 'turn-off.png'))
    lines = ['\t<SubTexture name="off%04d" x="0" y="%d" width="%d" height="%d" frameX="%d" frameY="%d" frameWidth="1280" '
             'frameHeight="720"/>' % (i, tops[c], crops[c].width, crops[c].height, -x, -y) for i, (c, x, y) in enumerate(frames)]
    with open(dst('images', KEY, 'turn-off.xml'), 'w', encoding='utf-8', newline='\n') as f:
        f.write('<?xml version="1.0" encoding="utf-8"?>\n<TextureAtlas imagePath="turn-off.png">\n%s\n</TextureAtlas>\n'
                % '\n'.join(lines))


def main():
    if not os.path.isdir(MOD):
        raise SystemExit('No encuentro el mod en ' + MOD)
    if not os.path.isfile(os.path.join(SHARED, 'images', KEY, 'back-wall.png')):
        raise SystemExit('Falta el garaje: antes, tools/ports/evil_bk.py')
    for song in TRACKS:
        write_song(song)
    for sound, name in (('bk-start-up', 'start-up'), ('laughing', 'laughing')):
        cn.convert_audio(os.path.join(MOD, 'sounds', 'tuesday1', sound + '.ogg'), dst('sounds', KEY, name + '.ogg'))
    # reposition de BfBk: (32, 5). Mira a la izquierda en el atlas, como el BF de serie (flip_x y jugador)
    write_character('bf', 'bf-bk', bf_table(), player=True, flip=True, icon='bf', color=[49, 176, 209], reposition=(32, 5))
    write_character('bk', 'bk-rival', bk_table(), player=False, flip=False, icon='bk', color=[97, 32, 42])
    write_dead()
    for folder in ('dad', 'einhoff'):
        vs.copy_animate(os.path.join(ART, 'stage', folder), dst('images', KEY, folder, 'x')[:-2])
    write_force_miss()
    write_turn_off()
    gf = vs.tf.read_sparrow(os.path.join(LISTS, 'images', 'characters', 'gf-mm.xml'))[0]
    gf_w, gf_h = float(gf.get('frameWidth', gf['width'])), float(gf.get('frameHeight', gf['height']))
    cn.write_json(dst('stages', 'killbind-garage.json'), {
        'directory': '', 'defaultZoom': ZOOM, 'isPixelStage': False,
        'boyfriend': list(BF), 'girlfriend': [round(GF[0] - gf_w / 2, 1), round(GF[1] - gf_h, 1)], 'opponent': list(DAD),
        'hide_girlfriend': False, 'camera_boyfriend': [0, 0], 'camera_opponent': [0, 0], 'camera_girlfriend': [0, 0],
        'camera_speed': 1,
    })
    cn.add_to_list(os.path.join(LISTS, 'data', 'stageList.txt'), 'killbind-garage')
    print('TR-BK y Killbind listas')


if __name__ == '__main__':
    main()
