"""Importa Star Gamble (Petrifying Plumbers, de Petrifying Productions; motor NightmareVision) a este juego (25/12/2026).

Uso:  python tools/ports/star_gamble.py [carpeta del mod]     (por defecto <MODS>/power-star-archives)

Es la cancion de Buggy en la caida del puente de W12 (docs/PLAN_BUGGY.md) y, despues, de Freeplay. Deja:
  assets/base_game/shared/data/star-gamble/star-gamble-hard.json   chart (145 BPM) con los eventos del mod ("SG ...")
  assets/base_game/shared/data/star-gamble/layout.json             donde va cada atlas dibujado aqui: {nombre: [x, y, escala]}
  assets/base_game/songs/star-gamble/Inst.ogg, Voices.ogg
  assets/base_game/shared/images/star-gamble/                      fondos, manos, avisos, estrellas, letra y pantalla de fallo
  assets/base_game/shared/images/characters/star-gamble/           personajes, de Animate a Sparrow (animate_bake.py)
  assets/base_game/shared/characters/sg-*.json, stages/star-gamble.json, weeks/fp_power_star.json, iconos, sonidos, musica, shaders y fuente

Lo que hace el codigo del mod (data/stages/hallway.hx, notetypes/StarNote.hx, content/scripts/Events.hx) esta en StarGambleStage.
Entre los pasos 832 y 1248 solo hay notas del rival y en el mod las toca el jugador (cambian los strums de sitio): aqui van ya como notas del
jugador, de tipo "SG Buggy", y el escenario hace cantar a Buggy. El video poststargamble.mp4 no se trae. Es idempotente.
"""
import json
import math
import os
import re
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # tools/ports
from PIL import Image  # noqa: E402

from mods_root import mod_dir  # noqa: E402
import animate_bake as ab  # noqa: E402
import codename as cn  # noqa: E402
import texture_fit as tf  # noqa: E402

Image.MAX_IMAGE_PIXELS = None
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
MOD = os.path.join(sys.argv[1] if len(sys.argv) > 1 else mod_dir('power-star-archives'), 'assets')
ART = os.path.join(MOD, 'images', 'stargamble')
CHARS = os.path.join(MOD, 'images', 'characters')
SHARED = os.path.join(ROOT, 'assets', 'base_game', 'shared')
SONGS = os.path.join(ROOT, 'assets', 'base_game', 'songs')
LISTS = os.path.join(ROOT, 'assets', 'shared')
SONG, KEY = 'star-gamble', 'star-gamble'
SWAP = (832, 1248)  # pasos en los que el jugador toca las notas de Buggy
layout = {}


def dst(*parts):
    path = os.path.join(SHARED, *parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    return path


# ---------------------------------------------------------------- chart y eventos

NATIVE = ('Add Camera Zoom', 'Change Scroll Speed', 'Camera Follow Pos', 'Set Property')
OWN = {'Set Cam Zoom': 'SG Zoom', 'CamPosTween': 'SG Camera', 'Lock On Camera': 'SG Lock', 'Cam Zoom Tween': 'SG Zoom Tween', 'HUD Fade': 'SG HUD'}


def convert_events():
    data = cn.read_json(os.path.join(MOD, 'songs', SONG, 'data', 'events.json'))
    data = data.get('song', data) if isinstance(data.get('song', None), dict) else data
    out = []
    for time, group in data['events']:
        events = []
        for name, v1, v2 in group:
            v1, v2 = str(v1), str(v2)
            if name == 'Pause Portrait':
                continue
            if name in NATIVE:
                events.append([name, v1, v2])
            elif name in OWN:
                events.append([OWN[name], v1, v2])
            elif name == 'Star Gamble Events':
                events.append(['SG ' + v1, v2, ''])
            else:
                raise SystemExit('Evento sin portar: ' + name)
        if events:
            out.append([time, events])
    return sorted(out, key=lambda e: e[0])


def write_song():
    data = cn.read_json(os.path.join(MOD, 'songs', SONG, 'data', 'hard.json'))
    song = data['song'] if isinstance(data['song'], dict) else data
    bpm = song['bpm']
    step_ms = 60000 / bpm / 4
    sections, counts = [], {}
    for section in song['notes']:
        assert not section.get('changeBPM')
        notes = []
        for note in section['sectionNotes']:
            time, lane, length = note[:3]
            if lane < 0:
                raise SystemExit('Evento dentro del chart')
            kind = note[3] if len(note) > 3 and isinstance(note[3], str) else ''
            player = bool(section['mustHitSection']) == (lane < 4)
            step = time / step_ms
            if kind == 'StarNote':
                kind = 'SG Star'
            elif SWAP[0] - 0.5 <= step < SWAP[1] - 0.5 and not player:
                player, kind = True, 'SG Buggy'
            counts[kind or ('jugador' if player else 'Buggy')] = counts.get(kind or ('jugador' if player else 'Buggy'), 0) + 1
            notes.append([time, lane % 4 + (0 if player else 4), length] + ([kind] if kind else []))
        sections.append({'sectionNotes': sorted(notes), 'sectionBeats': 4, 'mustHitSection': bool(section['mustHitSection']), 'gfSection': False,
                         'altAnim': False, 'changeBPM': False, 'bpm': bpm})
    cn.write_json(dst('data', SONG, SONG + '-hard.json'), {
        'song': 'Star Gamble', 'notes': sections, 'events': convert_events(), 'bpm': bpm, 'speed': song['speed'], 'offset': 0, 'needsVoices': True,
        'player1': 'sg-bf', 'player2': 'sg-buggy-run', 'gfVersion': 'gf', 'stage': 'star-gamble', 'format': 'psych_v1',
    })
    for audio in ('Inst', 'Voices'):
        cn.convert_audio(os.path.join(MOD, 'songs', SONG, audio + '.ogg'), os.path.join(SONGS, SONG, audio + '.ogg'))
    print('chart:', len(sections), 'secciones,', counts)


# ---------------------------------------------------------------- atlas dibujados aqui

class Group:
    """Un atlas con varias animaciones sobre un lienzo comun: todas se colocan igual y los offsets quedan a 0.

    NightmareVision coloca un atlas de Animate asi (comprobado con la mano que asoma y la que agarra, que casan): la esquina de la caja de TODA la
    animacion va en posicion - offset, sin escalar el offset."""

    def __init__(self, name, density):
        self.name, self.density, self.items = name, density, []

    def add(self, anim, lib, symbol, origin, scale=1.0, frames=None):
        """origin: donde cae en el mundo el (0, 0) del simbolo."""
        for i, frame in enumerate(frames if frames is not None else range(lib.length(symbol))):
            out = lib.render(symbol, frame, scale * self.density)
            if out is not None:
                image, x, y = out
                self.items.append(('%s_%04d' % (anim, i), image, x + origin[0] * self.density, y + origin[1] * self.density))

    def write(self, *path):
        x0, y0 = math.floor(min(i[2] for i in self.items)), math.floor(min(i[3] for i in self.items))
        x1, y1 = max(i[2] + i[1].width for i in self.items), max(i[3] + i[1].height for i in self.items)
        width, height = math.ceil(x1) - x0, math.ceil(y1) - y0
        entries = [(name, image, x - x0, y - y0, width, height) for name, image, x, y in self.items]
        png = dst('images', *path) + '.png'
        size = ab.write_atlas(png, png[:-3] + 'xml', entries)
        layout[self.name] = [round(x0 / self.density, 1), round(y0 / self.density, 1), round(1 / self.density, 4)]
        print('%-12s %4d fotogramas de %dx%d -> atlas de %dx%d (%.0f MB)' % ((self.name, len(entries), width, height) + size + (size[0] * size[1] * 4 / 2 ** 20,)))


def character(name):
    return cn.read_json(os.path.join(MOD, 'data', 'characters', name + '.json'))


_boxes = {}


def box(lib, symbol):
    key = (lib.folder, symbol)
    if key not in _boxes:
        _boxes[key] = lib.bounds(symbol)
    return _boxes[key]


def origin(lib, symbol, x, y, offset=(0, 0), scale=1.0):
    b = box(lib, symbol)
    return x - offset[0] - scale * b[0], y - offset[1] - scale * b[1]


def add_character(group, lib, name, x, y, prefix='', wanted=None, rename=None):
    data = character(name)
    scale = data.get('scale', 1)
    for anim in data['animations']:
        label = anim['anim']
        if wanted is not None and label not in wanted:
            continue
        group.add(prefix + (rename or {}).get(label, label), lib, anim['name'], origin(lib, anim['name'], x, y, anim['offsets'], scale), scale)
    return data


def loose(group, lib, anim, symbol, x, y, scale, frames=None):
    """Un Bopper con updateHitbox (hand, bugE y boyF en hallway.hx): se queda corrido media caja del atlas entero."""
    whole = box(lib, lib.main)
    at = origin(lib, symbol, x + (whole[2] - whole[0]) / 2, y + (whole[3] - whole[1]) / 2, (0, 0), scale)
    group.add(anim, lib, symbol, at, scale, frames)


def write_character(name, image, *, icon, player, flip, density, sing, anims, scale=None):
    cn.write_json(dst('characters', name + '.json'), {
        'animations': [{'anim': anim, 'name': (prefix or anim) + '_', 'fps': 24, 'loop': loop, 'indices': [], 'offsets': [0, 0]}
                       for anim, prefix, loop in anims],
        'image': 'characters/%s/%s' % (KEY, image), 'scale': round(scale or 1 / density, 4), 'sing_duration': sing, 'healthicon': icon,
        'position': [0, 0], 'camera_position': [0, 0], 'flip_x': flip, 'no_antialiasing': False,
        'healthbar_colors': [49, 176, 209] if player else [210, 154, 0], 'vocals_file': '', '_editor_isPlayer': player,
    })
    cn.add_to_list(os.path.join(LISTS, 'data', 'characterList.txt'), name)


SINGS = ['singLEFT', 'singDOWN', 'singUP', 'singRIGHT']
MISSES = [s + 'miss' for s in SINGS]


def write_runner():
    """BF corriendo: el mod lo monta con cinco personajes (brazo de atras, pierna, cuerpo, pierna y brazo de delante) y otros cinco para el salto."""
    lib = ab.Library(os.path.join(CHARS, 'sgbfrun'))
    group = Group('runner', 1.0)
    x, y = 875, 400
    for part, dx, dy, jx, jy in (('bot', 72, 90, 80, 50), ('botlegs', 0, 180, 0, 125), ('mid', 110, 110, 115, 65), ('toplegs', 0, 180, 0, 125), ('top', -5, 0, -5, -60)):
        add_character(group, lib, 'bf-sg-run-' + part, x + dx, y + dy, part + '-', ['idle'] + ([] if 'legs' in part else SINGS + MISSES))
        if 'legs' in part:
            add_character(group, lib, 'bf-sg-run-%s-miss' % part, x + dx, y + dy, part + '-', ['idle'], {'idle': 'miss'})
        add_character(group, lib, 'bf-sg-run-%s-jump' % part, x + jx, y + jy, part + '-', ['jump'])
    group.write(KEY, 'runner')


def write_buggies():
    lib = ab.Library(os.path.join(CHARS, 'sgbuggy1-alt'))
    group = Group('buggy-run', 0.75)
    add_character(group, lib, 'buggy-sg-normal-alt', 265, 0, '', ['idle'] + SINGS)
    group.write('characters', KEY, 'buggy-run')
    write_character('sg-buggy-run', 'buggy-run', icon='sg-buggy', player=False, flip=False, density=0.75, sing=6.1,
                    anims=[(a, None, False) for a in ['idle'] + SINGS])

    # en el final el mod le pone el sufijo -alt (otro reposo y otros lados) y ataca con otro sprite suelto, "interrupted"
    lib = ab.Library(os.path.join(CHARS, 'sgbuggy1'))
    group = Group('buggy', 0.9)
    names = ['idle-alt', 'singLEFT-alt', 'singDOWN', 'singUP', 'singRIGHT-alt']
    add_character(group, lib, 'buggy-sg-normal', -300, -25, '', names, {n: n.replace('-alt', '') for n in names})
    group.write('characters', KEY, 'buggy')
    write_character('sg-buggy', 'buggy', icon='sg-buggy', player=False, flip=False, density=0.9, sing=6.1, anims=[(a, None, False) for a in ['idle'] + SINGS])

    bf = ab.Library(os.path.join(CHARS, 'ppbf'))
    group = Group('attack', 0.65)
    frames = range(20)  # se ve 0,8 s a 24 fps
    loose(group, lib, 'buggy', 'export phase 1/interrupted', -1195, -475, 1.4, [min(f, 15) for f in frames])
    loose(group, bf, 'bf', 'Boyfriend Animations/BF Attack', -1445, -240, 0.95, frames)
    group.write(KEY, 'attack')

    group = Group('bf', 1.0)
    data = add_character(group, bf, 'bf', 1000, 375, '', ['idle'] + SINGS + MISSES)
    group.write('characters', KEY, 'bf')
    write_character('sg-bf', 'bf', icon='sg-bf', player=True, flip=True, density=1.0, sing=data['sing_duration'],
                    anims=[(a, None, False) for a in ['idle'] + SINGS + MISSES])


def write_hiding():
    lib = ab.Library(os.path.join(CHARS, 'sgbfhide'))
    group = Group('bf-hide', 1.0)
    names = ['idle'] + SINGS + MISSES + ['surprise', 'shaking', 'trap']
    data = add_character(group, lib, 'bf-sg-hide', 680, 650, '', names)
    group.write('characters', KEY, 'bf-hide')
    group = Group('grab', 0.6)  # la mano que asoma y la que se lo lleva (en ese dibujo va BF tambien)
    add_character(group, lib, 'bf-sg-hide', 680, 650, '', ['grab'])
    loose(group, lib, 'peek', 'EXPORT/Handshow', 345, 185, 1.15)
    group.write(KEY, 'grab')
    write_character('sg-bf-hide', 'bf-hide', icon='sg-bffront', player=True, flip=True, density=1.0, sing=data['sing_duration'],
                    anims=[(a, None, a in ('idle', 'shaking', 'trap')) for a in names])


def write_dark():
    """Buggy a oscuras, que es un Sparrow normal: las mismas fotos sirven para sus dos sentidos (en el mod, dos personajes con offsets propios)."""
    source = os.path.join(CHARS, 'buggy-sg-dark')
    subs = [dict(s) for s in tf.read_sparrow(source + '.xml')]
    sheet = Image.open(source + '.png').convert('RGBA')
    num = lambda s, k, d=0: float(s.get(k, d))  # noqa: E731
    scale, density = 1.4, 0.7
    first = subs[0]
    middle = (num(first, 'frameWidth') / 2, num(first, 'frameHeight') / 2)  # el centro de la primera foto: su origen, para siempre
    pieces = []
    for flipped, name in ((False, 'buggy-sg-dark'), (True, 'buggy-sg-dark-flipped')):
        for anim in character(name)['animations']:
            frames = sorted((s for s in subs if re.fullmatch(re.escape(anim['name']) + r'\d+', s['name'])), key=lambda s: s['name'])
            for i, s in enumerate(frames):
                w, h = num(s, 'width'), num(s, 'height')
                fw = num(s, 'frameWidth', w)
                left, top = -num(s, 'frameX'), -num(s, 'frameY')
                if flipped:
                    left = fw - left - w
                x = -anim['offsets'][0] + middle[0] * (1 - scale) + left * scale
                y = -anim['offsets'][1] + middle[1] * (1 - scale) + top * scale
                pieces.append((('flip-' if flipped else '') + anim['anim'], i, flipped, s, x, y, w * scale, h * scale))
    x0, x1 = min(p[4] for p in pieces), max(p[4] + p[6] for p in pieces)
    y0, y1 = min(p[5] for p in pieces), max(p[5] + p[7] for p in pieces)
    width, height = math.ceil((x1 - x0) * density), math.ceil((y1 - y0) * density)
    entries, done = [], {}
    for anim, i, flipped, s, x, y, w, h in pieces:
        key = (s['x'], s['y'], s['width'], s['height'])
        if key not in done:
            crop = sheet.crop((int(s['x']), int(s['y']), int(s['x']) + int(s['width']), int(s['y']) + int(s['height'])))
            done[key] = crop.convert('RGBa').resize((round(w * density), round(h * density)), Image.LANCZOS).convert('RGBA')
        image = done[key]
        px, py = round((x - x0) * density), round((y - y0) * density)
        if flipped:  # flipX da la vuelta al lienzo entero
            px = width - px - image.width
        entries.append(('%s_%04d' % (anim, i), image, px, py, width, height))
    png = dst('images', 'characters', KEY, 'buggy-dark.png')
    size = ab.write_atlas(png, png[:-3] + 'xml', entries)
    layout['buggy-dark'] = [round(x0, 1), round(y0, 1), round(1 / density, 4)]  # respecto a su posicion
    print('buggy-dark  ', len(entries), 'fotogramas -> atlas de %dx%d' % size)
    names = ['idle'] + SINGS
    write_character('sg-buggy-dark', 'buggy-dark', icon='sg-buggy', player=False, flip=False, density=density, sing=4,
                    anims=[(a, None, False) for a in names + ['turnaround']])
    write_character('sg-buggy-dark-flip', 'buggy-dark', icon='sg-buggy', player=False, flip=True, density=density, sing=4,
                    anims=[(a, 'flip-' + a, False) for a in names])


def write_props():
    lib = ab.Library(os.path.join(ART, 'handgrab'))
    group = Group('hand', 0.8)
    group.add('grab', lib, lib.main, origin(lib, lib.main, 600, 200))
    group.write(KEY, 'hand')

    lib = ab.Library(os.path.join(ART, 'warnings'))
    group = Group('warnings', 1.0)
    for name in ('jump', 'hide', 'star'):
        group.add(name, lib, name, (0, 0))
    group.write(KEY, 'warnings')
    layout.pop('warnings')  # se centra en la pantalla

    # el pasillo: fuera del circulo es todo negro. Al 68 % (a doble tamano se veia a 1,6 veces; ahora a 2,3) y sin el borde
    sheet = Image.open(os.path.join(ART, 'hallwayanimated.png')).convert('RGB')
    subs = sorted((s for s in tf.read_sparrow(os.path.join(ART, 'hallwayanimated.xml')) if s['name'].startswith('background')), key=lambda s: s['name'])
    frames, left, right = [], 1440, 0
    for s in subs:
        frame = Image.new('RGB', (int(s.get('frameWidth', s['width'])), int(s.get('frameHeight', s['height']))))
        frame.paste(sheet.crop((int(s['x']), int(s['y']), int(s['x']) + int(s['width']), int(s['y']) + int(s['height']))), (-int(s.get('frameX', 0)), -int(s.get('frameY', 0))))
        inside = frame.convert('L').point(lambda v: 255 if v > 6 else 0).getbbox()
        left, right = min(left, inside[0]), max(right, inside[2])
        frames.append(frame)
    left, right = max(0, left - 4), min(frames[0].width, right + 4)
    factor = min(0.68, 4096 / 5 / (right - left) - 0.002)
    entries = []
    for i, frame in enumerate(frames):
        small = frame.crop((left, 0, right, frame.height)).resize((round((right - left) * factor), round(frame.height * factor)), Image.LANCZOS).convert('RGBA')
        entries.append(('background_%04d' % i, small, 0, 0, small.width, small.height))
    png = dst('images', KEY, 'hallway.png')
    size = ab.write_atlas(png, png[:-3] + 'xml', entries)
    layout['hallway'] = [-620 + left * 2, -489, round(2 / factor, 4)]
    print('hallway     ', len(entries), 'fotogramas de %dx%d -> atlas de %dx%d' % (entries[0][4:6] + size))

    for name in ('grayscale_BG', 'grayscale_BG_Peach', 'far_pillar', 'far_pillar_2', 'close_pillar_1', 'close_pillar_2', 'cast_shadow', 'blur_transition',
                 'arena_floor', 'arena_roof', 'arena_buggy_statue', 'arena_far_pillar_1', 'arena_far_pillar_2', 'arena_close_pillar_1', 'arena_close_pillar_2',
                 'fogback', 'fogfront', 'dropshadow', 'PowerStar', 'Jump_Icon', 'Attack_Icon', 'sgglitch', 'error', 'GameOverHead', 'pressspacebar', 'sgfont', 'bfglitch'):
        cn.copy_file(os.path.join(ART, name + '.png'), dst('images', KEY, name + '.png'))
        if os.path.isfile(os.path.join(ART, name + '.xml')):
            cn.copy_xml(os.path.join(ART, name + '.xml'), dst('images', KEY, name + '.xml'), name + '.png')
    # los dos ultimos fotogramas de BF rompiendose miden 0x0 y flixel protesta: un pixel transparente
    glitch = dst('images', KEY, 'bfglitch.xml')
    with open(glitch, encoding='utf-8') as f:
        text = f.read()
    with open(glitch, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text.replace('x="2" y="2" width="0" height="0"', 'x="0" y="0" width="1" height="1"'))
    # el oscurecido por poca vida: 3840x2160 de rojo degradado, que el mod pinta de negro
    vignette = Image.open(os.path.join(MOD, 'images', 'buggy', 'castle', 'fireoverlay.png')).convert('RGBA').getchannel('A').resize((640, 360), Image.LANCZOS)
    black = Image.new('RGBA', (640, 360))
    black.putalpha(vignette)
    black.save(dst('images', KEY, 'vignette.png'))
    # la nota de estrella, la misma en las cuatro columnas
    star = Image.open(os.path.join(MOD, 'images', 'star', 'NOTE_assets.png')).convert('RGBA').crop((0, 0, 178, 170))
    star.save(dst('images', KEY, 'star-note.png'))
    with open(dst('images', KEY, 'star-note.xml'), 'w', encoding='utf-8', newline='\n') as f:
        f.write('<?xml version="1.0" encoding="utf-8"?>\n<TextureAtlas imagePath="star-note.png">\n%s\n</TextureAtlas>\n'
                % '\n'.join('\t<SubTexture name="%s0000" x="0" y="0" width="178" height="170"/>' % c for c in ('blue', 'green', 'purple', 'red')))
    for source, name in (('bfside', 'sg-bfside'), ('bffront', 'sg-bffront'), ('bf', 'sg-bf'), ('bigbuggy', 'sg-buggy')):
        cn.copy_file(os.path.join(MOD, 'images', 'icons', 'icon-%s.png' % source), dst('images', 'icons', 'icon-%s.png' % name))


def write_rest():
    for name in ('starget', 'smw_jump', 'smw_spin_jump', 'smw_shell_ricochet', 'smw_message_block', 'smw_wrong', 'glitchstargamble'):
        cn.convert_audio(os.path.join(MOD, 'sounds', name + '.ogg'), dst('sounds', KEY, name + '.ogg'))
    subprocess.run([sys.executable, os.path.join(ROOT, 'tools', 'late_sounds.py'), '--cut', dst('sounds', KEY, 'smw_jump.ogg')], check=True)  # 234 ms de silencio
    cn.convert_audio(os.path.join(MOD, 'music', 'GambleGameOver.ogg'), dst('music', 'star-gamble-over.ogg'))
    cn.copy_file(os.path.join(MOD, 'fonts', 'GBNumbers.ttf'), os.path.join(ROOT, 'assets', 'fonts', 'star-gamble-numbers.ttf'))
    # la letra de su pantalla de ERROR: «GIVE UP?» (substates/StarGambleOver)
    cn.copy_file(os.path.join(MOD, 'fonts', 'SMW.Monospace.ttf'), os.path.join(ROOT, 'assets', 'fonts', 'star-gamble-smw.ttf'))
    for name in ('crt', 'rainbow'):
        cn.copy_file(os.path.join(MOD, 'shaders', name + '.frag'), dst('shaders', 'star-gamble-%s.frag' % name))
    cn.write_json(dst('stages', 'star-gamble.json'), {
        'directory': '', 'defaultZoom': 0.8, 'isPixelStage': False, 'boyfriend': [0, 0], 'girlfriend': [0, 0], 'opponent': [0, 0], 'hide_girlfriend': True,
        'camera_boyfriend': [0, 0], 'camera_opponent': [0, 0], 'camera_girlfriend': [0, 0], 'camera_speed': 1,
    })
    cn.write_json(dst('weeks', 'fp_power_star.json'), {
        'songs': [['Star Gamble', 'sg-buggy', [210, 154, 0]]], 'weekCharacters': ['', 'bf', 'gf'], 'weekBackground': 'stage', 'storyName': 'Petrifying Plumbers',
        'weekBefore': '', 'weekName': 'Petrifying Plumbers', 'startUnlocked': True, 'difficulties': '', 'hideStoryMode': True, 'hideFreeplay': False,
    })
    cn.add_to_list(os.path.join(LISTS, 'data', 'stageList.txt'), 'star-gamble')
    cn.add_to_list(os.path.join(LISTS, 'weeks', 'weekList.txt'), 'fp_power_star')
    cn.write_json(dst('data', SONG, 'layout.json'), layout)


def main():
    if not os.path.isdir(MOD):
        raise SystemExit('No encuentro el mod en ' + MOD)
    write_song()
    write_runner()
    write_buggies()
    write_hiding()
    write_dark()
    write_props()
    write_rest()
    print(json.dumps(layout))


if __name__ == '__main__':
    main()
