"""Importa "Ghost Train" (mod ghost-train, V-Slice 0.8.6) a este juego.

Uso:  python tools/ports/ghost_train.py [carpeta del mod]
      (por defecto <MODS>/ghost-train)

En el mod, la cancion es un video (videos/videos/GTV.mp4) encima de todo, notas con piel de Miku y de Teto
(scripts/notekinds/miku.hxc, teto.hxc), solo las flechas del jugador (centradas) y un modchart del HUD con tres
eventos propios: SetCameraBop (de la base de V-Slice), ArrowsControl y ControlHUD (scripts/events/). Aqui lo hace
la clase GhostTrainStage (escenario 'ghost-train'). Este script deja:
  assets/base_game/shared/data/ghost-train/ghost-train-hard.json   chart convertido a Psych 1.0
  assets/base_game/songs/ghost-train/Inst.ogg
  assets/videos/ghost-train/ghost-train.mp4                         el video a 720p, sin audio (1080p con audio)
  assets/base_game/shared/images/notes/ghost-train/{miku,teto}.*    pieles de nota en el formato de Psych
  assets/base_game/shared/stages/ghost-train.json
  assets/base_game/shared/weeks/fp_ghost_train.json

El chart (V-Slice 2.0.0) va a 80 BPM en compas de x/8: en V-Slice un pulso dura 60/80 * 4/8 s = 375 ms, que en
Psych (siempre en negras) son 160 BPM; los tiempos de notas y eventos ya estan en ms y no cambian. Notas: carril
0-3 del jugador, 4-7 del rival (aqui no hay ninguna del rival); el tipo de nota ('miku', 'teto') pasa a "Miku" y
"Teto". Eventos: SetCameraBop (valor 1 = cada cuantos pulsos, valor 2 = intensidad), ArrowsControl y ControlHUD
(valor 1 = apply/reset, valor 2 = JSON con lo que usa el chart). El script comprueba que el chart no usa nada mas
(posiciones, giros, lado del rival...): si cambiara, falla en vez de perderlo.

Cambios respecto al mod:
  - Sin personajes (el chart no trae ninguno y el video tapa el escenario): el vacio de vocaloid.py, tambien en el
    game over. Iconos ocultos con la barra de vida.
  - Las pieles de nota en un atlas por cantante con los nombres de Psych (purple0000, purple hold piece0000...):
    cabezas tal cual; los trozos de las notas largas al tamano de los de Psych (50x44 y el final 50x64), con su dibujo.
Necesita que vocaloid.py se haya ejecutado (el personaje vacio). Es idempotente.
"""
import json
import os
import sys
import xml.etree.ElementTree as ET
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/, para mods_root
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # tools/ports, para codename
from mods_root import mod_dir  # noqa: E402  (carpeta de los mods de origen, solo lectura)
import codename as cn  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = sys.argv[1] if len(sys.argv) > 1 else mod_dir('ghost-train')
SHARED = os.path.join(ROOT, 'assets', 'base_game', 'shared')
SONGS = os.path.join(ROOT, 'assets', 'base_game', 'songs')
VIDEOS = os.path.join(ROOT, 'assets', 'videos')
LISTS = os.path.join(ROOT, 'assets', 'shared')

SONG = 'Ghost Train'
PATH = 'ghost-train'
STAGE = 'ghost-train'
CHAR = 'vocaloid-blank'
COLOR = [146, 113, 253]
NOTE_KINDS = {'miku': 'Miku', 'teto': 'Teto'}

# ArrowsControl / ControlHUD: lo que el chart deja siempre igual (si cambiara, el port se quedaria corto)
ARROWS_FIXED = {'arrowAngle': 0, 'arrowSpin': False, 'arrowX': 0, 'arrowY': 0, 'strumX': 0, 'strumY': 0,
                'strumSide': 'player', 'shakeSide': 'player', 'shakeAllArrows': True}
ARROWS_USED = ['strumControl', 'strumAlpha', 'strumMoveBeats', 'arrowControl', 'arrow', 'arrowAlpha',
               'arrowMoveBeats', 'shakeControl', 'shakeEnabled', 'shakeStrength']
HUD_FIXED = {'x': 0, 'y': 0, 'angle': 0, 'scale': 1, 'drunk': False, 'noteTilt': False, 'swayTarget': 'hud'}
HUD_USED = ['duration', 'turnBeats', 'returnBeats', 'sway', 'swayStyle', 'swayPower', 'swayBeats', 'swaySharpness',
            'beatBop', 'jumpStyle', 'jumpPower', 'jumpBeats', 'beatZoom', 'flashBop', 'flashPower']


def convert_events(events):
    out = {}
    for e in events:
        name, v, t = e['e'], e['v'], float(e['t'])
        if name == 'SetCameraBop':
            if float(v.get('offset', 0)) != 0:
                raise SystemExit('SetCameraBop con offset: falta portarlo')
            row = [name, str(v.get('rate', 4)), str(v.get('intensity', 1))]
        elif name in ('ArrowsControl', 'ControlHUD'):
            fixed, used = (ARROWS_FIXED, ARROWS_USED) if name == 'ArrowsControl' else (HUD_FIXED, HUD_USED)
            if v.get('action') != 'reset':
                for key, value in fixed.items():
                    if key in v and v[key] != value:
                        raise SystemExit(f'{name} en {t} ms usa {key}={v[key]}: falta portarlo')
            row = [name, v.get('action', 'apply'),
                   json.dumps({k: v[k] for k in used if k in v}, separators=(',', ':'))]
        else:
            raise SystemExit(f'Evento sin portar: {name}')
        out.setdefault(t, []).append(row)
    return [[t, rows] for t, rows in sorted(out.items())]


def convert_chart():
    base = os.path.join(SRC, 'data', 'songs', PATH)
    meta = cn.read_json(os.path.join(base, PATH + '-metadata.json'))
    chart = cn.read_json(os.path.join(base, PATH + '-chart.json'))
    changes = meta['timeChanges']
    if len(changes) != 1:
        raise SystemExit('Cambios de tempo: falta portarlos')
    change = changes[0]
    beat_ms = 60000 / change['bpm'] * 4 / change.get('d', 4)  # Conductor.beatLengthMs de V-Slice
    bpm = 60000 / beat_ms  # 80 en x/8 -> 160
    beats = change.get('n', 4)
    section_ms = beat_ms * beats
    notes = chart['notes']['hard']
    inst = cn.probe(os.path.join(SRC, 'songs', PATH, 'Inst.ogg'))['duration'] * 1000
    end = max(inst, max(n['t'] + n.get('l', 0) for n in notes))
    sections = [{'sectionNotes': [], 'sectionBeats': beats, 'mustHitSection': True, 'gfSection': False,
                 'altAnim': False, 'changeBPM': False, 'bpm': bpm} for _ in range(int(end // section_ms) + 1)]
    for n in sorted(notes, key=lambda n: n['t']):
        kind = n.get('k', '')
        if kind and kind not in NOTE_KINDS:
            raise SystemExit(f'Tipo de nota sin portar: {kind}')
        row = [n['t'], n['d'], n.get('l', 0)]
        if kind:
            row.append(NOTE_KINDS[kind])
        sections[int(n['t'] // section_ms)]['sectionNotes'].append(row)
    return {
        'song': SONG,
        'notes': sections,
        'events': convert_events(chart['events']),
        'bpm': bpm,
        'needsVoices': False,
        'speed': chart['scrollSpeed']['hard'],
        'offset': 0,
        'player1': CHAR,
        'player2': CHAR,
        'gfVersion': CHAR,
        'gameOverChar': CHAR,
        'stage': STAGE,
        'format': 'psych_v1',
        'artist': meta.get('artist', ''),
        'charter': meta.get('charter', ''),
    }


def note_skins():
    """notes/Notes X (cabezas, prefijos noteLeft0...) + notes/Hold Notes X (8 columnas de 52x87: trozo y final de
    cada direccion) -> un atlas de Psych."""
    from PIL import Image
    images = os.path.join(SRC, 'shared', 'images', 'notes')
    out_dir = os.path.join(SHARED, 'images', 'notes', PATH)
    os.makedirs(out_dir, exist_ok=True)
    colors = ['purple', 'blue', 'green', 'red']  # izquierda, abajo, arriba, derecha
    heads = {'noteLeft': 'purple', 'noteDown': 'blue', 'noteUp': 'green', 'noteRight': 'red'}
    for kind, name in (('miku', 'Miku'), ('teto', 'Teto')):
        sheet = Image.open(os.path.join(images, f'Notes {name}.png')).convert('RGBA')
        holds = Image.open(os.path.join(images, f'Hold Notes {name}.png')).convert('RGBA')
        cell = holds.width // 8
        frames = []  # (nombre, imagen)
        for sub in ET.parse(os.path.join(images, f'Notes {name}.xml')).getroot().iter('SubTexture'):
            prefix = sub.get('name')[:-4]
            if prefix not in heads:
                continue
            x, y, w, h = (int(sub.get(k)) for k in ('x', 'y', 'width', 'height'))
            frames.append((heads[prefix] + '0000', sheet.crop((x, y, x + w, y + h))))
        for i, color in enumerate(colors):
            piece = holds.crop((cell * i * 2, 0, cell * i * 2 + cell, holds.height))
            tail = holds.crop((cell * (i * 2 + 1), 0, cell * (i * 2 + 1) + cell, holds.height))
            tail = tail.crop((0, 0, cell, tail.getbbox()[3]))
            frames.append((f'{color} hold piece0000', piece.resize((50, 44), Image.LANCZOS)))
            frames.append((f'{color} hold end0000', tail.resize((50, 64), Image.LANCZOS)))
        width = sum(im.width for _, im in frames) + 2 * len(frames)
        height = max(im.height for _, im in frames)
        atlas = Image.new('RGBA', (width, height), (0, 0, 0, 0))
        lines = ['<?xml version="1.0" encoding="utf-8"?>', f'<TextureAtlas imagePath="{kind}.png">']
        x = 0
        for frame, im in frames:
            atlas.paste(im, (x, 0))
            lines.append(f'\t<SubTexture name="{frame}" x="{x}" y="0" width="{im.width}" height="{im.height}"/>')
            x += im.width + 2
        lines.append('</TextureAtlas>')
        atlas.save(os.path.join(out_dir, kind + '.png'), optimize=True)
        with open(os.path.join(out_dir, kind + '.xml'), 'w', encoding='utf-8', newline='\n') as f:
            f.write('\n'.join(lines) + '\n')


def video():
    """GTV.mp4 (1920x1080, 24 fps, con audio) a 1280x720 sin audio (H.264 de OpenH264, el del ffmpeg de Krita)."""
    src = os.path.join(SRC, 'videos', 'videos', 'GTV.mp4')
    dst = os.path.join(VIDEOS, PATH, PATH + '.mp4')
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    r = cn._run([cn.FFMPEG, '-hide_banner', '-loglevel', 'error', '-y', '-i', src,
                 '-vf', 'scale=1280:720:flags=lanczos', '-c:v', 'libopenh264', '-profile:v', 'high',
                 '-rc_mode', 'bitrate', '-b:v', '1500k', '-maxrate', '3M', '-g', '48', '-an',
                 '-movflags', '+faststart', dst])
    if r.returncode != 0:
        raise SystemExit('ffmpeg no pudo recodificar el video: ' + r.stderr)
    print('video: %.1f MB -> %.1f MB' % (os.path.getsize(src) / 1e6, os.path.getsize(dst) / 1e6))


def main():
    if not os.path.isdir(SRC):
        raise SystemExit(f'No encuentro el mod en {SRC}')
    if not os.path.isfile(os.path.join(SHARED, 'characters', CHAR + '.json')):
        raise SystemExit('Falta el personaje vacio: ejecuta antes tools/ports/vocaloid.py')
    chart = convert_chart()
    cn.write_json(os.path.join(SHARED, 'data', PATH, PATH + '-hard.json'), chart)
    print('chart: %d notas, %d eventos, %s BPM' % (sum(len(s['sectionNotes']) for s in chart['notes']),
                                                  sum(len(e[1]) for e in chart['events']), chart['bpm']))
    print('Inst:', cn.convert_audio(os.path.join(SRC, 'songs', PATH, 'Inst.ogg'), os.path.join(SONGS, PATH, 'Inst.ogg')))
    note_skins()
    video()
    cn.write_json(os.path.join(SHARED, 'stages', STAGE + '.json'), {
        'directory': '',
        'defaultZoom': 1.0,  # el escenario del mod no pone zoom: el de V-Slice
        'isPixelStage': False,
        'stageUI': 'normal',
        'hide_girlfriend': True,
        'boyfriend': [770, 100],
        'opponent': [100, 100],
        'girlfriend': [400, 130],
        'camera_boyfriend': [0, 0],
        'camera_opponent': [0, 0],
        'camera_girlfriend': [0, 0],
        'camera_speed': 1,
    })
    cn.write_json(os.path.join(SHARED, 'weeks', 'fp_ghost_train.json'), {
        'songs': [[SONG, 'vocaloid', COLOR]],
        'weekCharacters': ['', 'bf', 'gf'],
        'weekBackground': 'stage',
        'storyName': 'Ghost Train',
        'weekBefore': '',
        'weekName': 'Ghost Train',
        'startUnlocked': True,
        'difficulties': '',
        'hideStoryMode': True,
        'hideFreeplay': False,
    })
    cn.add_to_list(os.path.join(LISTS, 'data', 'stageList.txt'), STAGE)
    print('Hecho. Falta registrar fp_ghost_train en weekList.txt (lo hace quien compila).')


if __name__ == '__main__':
    main()
