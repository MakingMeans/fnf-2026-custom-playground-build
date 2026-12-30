"""Importa Launch Sequence (Evil B01-K1LL3R, mod de FPS Plus 1.9) a este juego.

Uso:  python -I tools/ports/evil_bk.py [carpeta del mod]     (por defecto <MODS>/evil-b01-k1ll3r)

De las cuatro canciones del mod, solo la que pidio el usuario (18/12/2026): Launch Sequence-R, en dificil. Deja:
  assets/base_game/shared/data/launch-sequence/launch-sequence-hard.json   chart y eventos (camFocus, camZoom, fadeOutHud)
  assets/base_game/songs/launch-sequence/Inst.ogg, Voices.ogg
  assets/base_game/shared/stages/bk-garage.json                 sitios de BkGarageSolo y los de serie de FPS Plus
  assets/base_game/shared/images/evil-bk/                        el garaje (paredes, cajas, lamparas, vineta...)
  assets/base_game/shared/images/characters/evil-bk/             BK, su muerte y el Dr. Einhoff (atlas de Animate)
  assets/base_game/shared/characters/bk.json, bk-dead.json, einhoff.json e icons/icon-bk.png
  assets/base_game/shared/sounds/evil-bk/blow-up.ogg
  assets/base_game/shared/weeks/fp_evil_bk.json
Lo que hace el codigo del mod (BkGarageSolo.hxc, LaunchSequenceRScript.hxc) y su motor, en LaunchSequenceStage.

Como coloca FPS Plus (Character.hx, AtlasSprite.hx, stages/BaseStage.hx de ThatRozebudDude/FPS-Plus-Public): la caja de
un personaje de Animate es la de toda su linea de tiempo, con los pies centrados en el punto del escenario, igual que
V-Slice (por eso sirve vslice.animate_info).

Cambios respecto al mod:
  - Eventos: los tiempos en pulsos ("3b") pasan a segundos y el zoom ya va multiplicado por el de serie del escenario (0,8).
  - Las lamparas (atlas de Animate de dos fotogramas quietos) son dos imagenes ya montadas.
  - Icono: los fotogramas normal y perdiendo, en celdas de 157x150 con su sitio (el de ganar, "EZ", no cabe en Psych).
  - Musica del game over: la suya (Pico) es del motor y no viene en la carpeta del mod. Si el usuario deja gameOver-pico.ogg y
    gameOverEnd-pico.ogg en la carpeta de los mods o en la de este, se ponen (`python -I tools/ports/evil_bk.py --musica`); si no, la nuestra.
  - Fuera: BF, el rival y las escenas de su semana, que esta cancion no usa.
Es idempotente.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # tools/ports
from PIL import Image  # noqa: E402
from mods_root import mod_dir  # noqa: E402
import codename as cn  # noqa: E402
import vslice as vs  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
MUSIC_ONLY = '--musica' in sys.argv  # solo la musica del game over, sin tocar lo demas
ARGS = [a for a in sys.argv[1:] if not a.startswith('--')]
MOD = ARGS[0] if ARGS else mod_dir('evil-b01-k1ll3r')
ART = os.path.join(MOD, 'images', 'tuesday1')
SHARED = os.path.join(ROOT, 'assets', 'base_game', 'shared')
SONGS = os.path.join(ROOT, 'assets', 'base_game', 'songs')
LISTS = os.path.join(ROOT, 'assets', 'shared')
KEY = 'evil-bk'
SONG = 'launch-sequence'
BPM = 114
BEAT = 60 / BPM
STEP_MS = BEAT * 250
ZOOM = 0.8

IMAGES = ['back-wall', 'ceiling', 'floor', 'right-wall', 'left-wall', 'buttons', 'board', 'closed-box', 'open-box',
          'glow', 'bf-dummy', 'foreground-box', 'vignette']
BK_ANIMS = {  # nombre en Psych: (etiqueta, bucle)
    'danceLeft': 'Idle Up', 'danceRight': 'Idle Down',
    'singLEFT': 'Sing Left', 'singDOWN': 'Sing Down', 'singUP': 'Sing Up', 'singRIGHT': 'Sing Right',
    'singLEFTmiss': 'Miss Left', 'singDOWNmiss': 'Miss Down', 'singUPmiss': 'Miss Up', 'singRIGHTmiss': 'Miss Right',
}


def dst(*parts):
    path = os.path.join(SHARED, *parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    return path


def seconds(value):
    """Tiempo de un evento de FPS Plus: "3b" = pulsos, "2s" = pasos y sin letra, segundos."""
    if value.endswith('b'):
        return float(value[:-1]) * BEAT
    if value.endswith('s'):
        return float(value[:-1]) * BEAT / 4
    return float(value)


def convert_events():
    """camFocus;personaje;x;y;tiempo;curva y camZoom;zoom;tiempo;curva;relativo, con lo que falta como en CameraEvents.hxc."""
    data = cn.read_json(os.path.join(MOD, 'data', 'songs', 'launch-sequence-r', 'events.json'))
    groups = {}
    for event in data['events']:
        name, *args = event['tag'].split(';')

        def arg(i, default):
            return args[i] if i < len(args) and args[i] else default
        if name == 'camFocus':
            values = ['%s,%s,%s' % (arg(0, 'bf'), arg(1, '0'), arg(2, '0')),
                      '%g,%s' % (round(seconds(arg(3, '1.9')), 4), arg(4, 'expoOut'))]
        elif name == 'camZoom':
            relative = arg(3, 'true').lower().startswith('t')
            values = ['%g' % round(float(arg(0, '1')) * (ZOOM if relative else 1), 4),
                      '%g,%s' % (round(seconds(arg(1, '4b')), 4), arg(2, 'quadInOut'))]
        elif name == 'fadeOutHud':
            values = ['%g' % round(seconds(arg(0, '1b')), 4), '']
        else:
            raise SystemExit('Evento sin portar: ' + event['tag'])
        groups.setdefault(event['time'], []).append([name] + values)
    return [[time, group] for time, group in sorted(groups.items())]


def pico_music():
    """La musica del game over de Pico, si el usuario la ha traido: los campos del chart que la piden."""
    fields = {}
    for field, name in (('gameOverLoop', 'gameOver-pico'), ('gameOverEnd', 'gameOverEnd-pico')):
        found = [p for p in (os.path.join(folder, name + '.ogg') for folder in
                             (os.path.dirname(MOD), MOD, os.path.join(MOD, 'music'))) if os.path.exists(p)]
        if not found:
            print('Launch Sequence: falta %s.ogg, se queda la musica de siempre' % name)
            return {}
        cn.convert_audio(found[0], dst('music', KEY, name + '.ogg'))
        fields[field] = KEY + '/' + name
    return fields


def music_only():
    path = dst('data', SONG, SONG + '-hard.json')
    fields = pico_music()
    if fields:
        chart = cn.read_json(path)
        chart.update(fields)
        cn.write_json(path, chart)
        print('Launch Sequence: musica de Pico puesta')


def write_song():
    chart = cn.read_json(os.path.join(MOD, 'data', 'songs', 'launch-sequence-r', 'chart-hard.json'))
    section_ms = STEP_MS * 16
    notes = sorted(chart['notes'], key=lambda n: (n['time'], n['direction']))
    total = int(max(n['time'] for n in notes) // section_ms) + 5
    sections = [{'sectionNotes': [], 'sectionBeats': 4, 'mustHitSection': True, 'gfSection': False, 'altAnim': False,
                 'changeBPM': False, 'bpm': BPM} for _ in range(total)]
    for note in notes:
        assert note['player'] and not note['tag']
        # length va en pasos
        sections[int((note['time'] + 1) // section_ms)]['sectionNotes'].append(
            [note['time'], note['direction'], note['length'] * STEP_MS])
    cn.write_json(dst('data', SONG, SONG + '-hard.json'), {
        'song': 'Launch Sequence', 'notes': sections, 'events': convert_events(), 'bpm': BPM,
        'speed': chart['meta']['scroll'], 'offset': 0, 'needsVoices': True, 'player1': 'bk', 'player2': 'vocaloid-blank',
        'gfVersion': 'einhoff', 'stage': 'bk-garage', 'format': 'psych_v1', 'gameOverChar': 'bk-dead',
        'gameOverSound': KEY + '/blow-up', **pico_music(),
    })
    for audio in ('Inst', 'Voices'):
        cn.convert_audio(os.path.join(MOD, 'songs', 'Launch-Sequence-R', audio + '.ogg'),
                         os.path.join(SONGS, SONG, audio + '.ogg'))
    cn.convert_audio(os.path.join(MOD, 'sounds', 'tuesday1', 'bk-blow-up.ogg'), dst('sounds', KEY, 'blow-up.ogg'))


def write_character(folder, name, anims, *, player, icon='bk', position=(0, 0), death_offset=None):
    """Personaje de un atlas de Animate por etiquetas: {animacion: (etiqueta, bucle)}."""
    info = vs.animate_info(os.path.join(ART, folder))
    image = 'characters/%s/%s' % (KEY, folder)
    vs.copy_animate(os.path.join(ART, folder), dst('images', image, 'x')[:-2])
    x0, y0, x1, y1 = info['bounds']
    animations = []
    for anim, (label, loop) in anims.items():
        start, length = info['labels'][label]
        animations.append({'anim': anim, 'name': info['symbol'], 'fps': 24, 'loop': loop,
                           'indices': list(range(start, start + length)), 'offsets': [round(x0), round(y0)]})
    # en Psych un atlas de Animate no tiene ancho ni alto: la camara del game over se apunta al centro de la caja a mano
    camera = [0, 0] if death_offset is None else [round((x1 - x0) / 2 + death_offset[0]), round((y1 - y0) / 2 + death_offset[1])]
    cn.write_json(dst('characters', name + '.json'), {
        'animations': animations, 'image': image, 'scale': 1, 'sing_duration': 4, 'healthicon': icon,
        'position': [round(-(x1 - x0) / 2 + position[0]), round(-(y1 - y0) + position[1])], 'camera_position': camera,
        'flip_x': player, 'no_antialiasing': False, 'healthbar_colors': [97, 32, 42], 'vocals_file': '',
        '_editor_isPlayer': player,
    })
    cn.add_to_list(os.path.join(LISTS, 'data', 'characterList.txt'), name)


def write_lights():
    """El atlas "lights" (la lampara con su cono de luz encendida, y apagada), montado en dos imagenes del mismo origen."""
    folder = os.path.join(ART, 'stage', 'lights')
    sheet = Image.open(os.path.join(folder, 'spritemap1.png')).convert('RGBA')
    parts = {}
    for sprite in cn.read_json(os.path.join(folder, 'spritemap1.json'))['ATLAS']['SPRITES']:
        s = sprite['SPRITE']
        parts[s['name']] = sheet.crop((s['x'], s['y'], s['x'] + s['w'], s['y'] + s['h']))
    # sitios de Animation.json dentro del simbolo "light" (que va en x 341,55), con la caja empezando en y -1,15
    lamp = [('4', 341.6, 307.75), ('bulb', 426.75, 286.6), ('cone', 0, 315.9), ('0', 341.55, 0)]
    for name, bulb in (('light-on', '2'), ('light-off', '3')):
        canvas = Image.new('RGBA', (937, 1097))
        for part, x, y in lamp:
            if part == 'cone':
                if name == 'light-off':
                    continue
                part = '1'
            layer = Image.new('RGBA', canvas.size)
            layer.paste(parts[bulb if part == 'bulb' else part], (round(x), round(y)))
            canvas = Image.alpha_composite(canvas, layer)
        canvas.save(dst('images', KEY, name + '.png'))


def write_icon():
    """Tres caras de 157x92 (normal, perdiendo, ganando) -> dos de 157x150, 7 px por encima del centro (bk.json: offset 25, -7)."""
    sheet = Image.open(os.path.join(MOD, 'images', 'ui', 'healthIcons', 'bk.png')).convert('RGBA')
    icon = Image.new('RGBA', (314, 150))
    for i in (0, 1):
        icon.paste(sheet.crop((157 * i, 0, 157 * (i + 1), 92)), (157 * i, 22))
    icon.save(dst('images', 'icons', 'icon-bk.png'))


def main():
    if not os.path.isdir(MOD):
        raise SystemExit('No encuentro el mod en ' + MOD)
    write_song()
    write_character('bk', 'bk', {k: (v, False) for k, v in BK_ANIMS.items()}, player=True)
    write_character('bk-death', 'bk-dead', {'firstDeath': ('Explosion', False), 'deathLoop': ('Loop', True),
                                            'deathConfirm': ('Confirm', False)}, player=True, position=(20, -20),
                    death_offset=(0, 90))
    write_character('einhoff', 'einhoff', {'idle': ('Idle', False)}, player=False, position=(0, 20))
    for image in IMAGES:
        cn.copy_file(os.path.join(ART, 'stage', image + '.png'), dst('images', KEY, image + '.png'))
    write_lights()
    write_icon()
    cn.write_json(dst('stages', 'bk-garage.json'), {
        'directory': '', 'defaultZoom': ZOOM, 'isPixelStage': False,
        # BaseStage (314.5,867 / 751.5,778) con lo que mueve BkGarageSolo; BK ocupa el sitio del rival
        'boyfriend': [314.5, 847], 'girlfriend': [731.5, 758], 'opponent': [314.5, 847], 'hide_girlfriend': False,
        'camera_boyfriend': [0, 0], 'camera_opponent': [0, 0], 'camera_girlfriend': [0, 0], 'camera_speed': 1,
    })
    cn.add_to_list(os.path.join(LISTS, 'data', 'stageList.txt'), 'bk-garage')
    cn.write_json(dst('weeks', 'fp_evil_bk.json'), {
        # TR-BK y Killbind (evil_bk_killbind.py) son de la historia de Raymond: cerradas en Freeplay hasta jugarlas con ella
        'songs': [[name, 'bk', [126, 38, 50]] for name in ('Launch Sequence', 'TR-BK', 'Killbind')],
        'weekCharacters': ['', 'bf', 'gf'], 'weekBackground': 'stage', 'storyName': 'Tuesday 1', 'weekBefore': '',
        'weekName': 'Evil B01-K1LL3R', 'startUnlocked': True, 'difficulties': '', 'hideStoryMode': True,
        'hideFreeplay': False,
    })
    cn.add_to_list(os.path.join(LISTS, 'weeks', 'weekList.txt'), 'fp_evil_bk')
    print('Launch Sequence lista')


if __name__ == '__main__':
    music_only() if MUSIC_ONLY else main()
