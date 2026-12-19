"""Importa Glitcher de Hex V3 (V-Slice "Preview #4", de KadeDev y YingYang48) a este juego (18/12/2026).

Uso:  python tools/ports/hex.py      (carpeta del mod con mod_dir('hex-v3'))

Dos canciones, las dos versiones de Glitcher que trae el mod (decision del usuario, 18/12):
  - Glitcher (la clasica: glitcher-chart.json, Inst.ogg) en 'hex-glitcher'.
  - Glitcher 2026 Ver. (la variacion "new": glitcher-chart-new.json, Inst-new.ogg) en 'hex-glitcher-2026' (el mismo
    escenario con sus texturas nuevas).
Ni "Glitcher (Remix)" (otra cancion) ni las demas de Hex.

El mod no sigue la estructura de V-Slice (sus carpetas van por hex/gameplay/<tipo>/<id>/ y sus texturas son DDS
DXT5): este script las pasa a PNG y escribe el JSON de Psych con las mismas cuentas que tools/ports/vslice.py
(posicion = centro de abajo del primer fotograma de su primer baile (vs.start_frame_size); camara = su centro). Los atlas se reempaquetan
solo con las animaciones que salen (atlas_tools: bf-old y wirebf traen 496 fotogramas y solo se usan 269; gf-old,
252 y se usan 64). El chart pasa por vslice.convert_chart; sus "SwitchCharacters" (Hex y BF "de cable" en los
pulsos 144-208 y 272-336) van a "Change Character" de Psych. Lo demas (fondo de cable, destello rojo, borde de luz de
BF y GF, HUD de Hex y su pantalla azul de game over) lo hace HexStage. Sin dialogos ni escenas del modo historia.
"""
import os
import re
import sys
import xml.etree.ElementTree as ET

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/, para mods_root
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # tools/ports
from mods_root import mod_dir  # noqa: E402
import codename as cn  # noqa: E402
import vslice as vs  # noqa: E402
import atlas_tools as at  # noqa: E402
from PIL import Image  # noqa: E402

Image.MAX_IMAGE_PIXELS = None

MOD = mod_dir('hex-v3') + '/hex'
GP = MOD + '/gameplay'
UI = MOD + '/ui'
IMG = 'hex'                   # images/hex/... (escenario, HUD, game over, looks, notas)
CHAR_IMG = 'characters/hex'
WEEK = 'fp_hex'
COLOR = [239, 58, 45]         # el rojo de la barra de vida de Hex en Glitcher (KE_QOL.hx)
FONTS = os.path.join(vs.ROOT, 'assets', 'fonts')
SCRATCH = os.path.join(os.environ.get('TEMP', '.'), 'hex-port')

SONGS = {
    'glitcher': {'title': 'Glitcher', 'variation': '', 'stage': 'hex-glitcher', 'src_stage': 'xstage_glitcher'},
    'glitcher-2026-ver': {'title': 'Glitcher 2026 Ver.', 'variation': 'new', 'stage': 'hex-glitcher-2026',
                          'src_stage': 'xstage_glitcher_new'},
}

# id del mod -> (nombre en Psych, animaciones que salen, jugador, color de la barra, icono)
# Colores de la barra: los de KE_QOL.hx (Hex en Glitcher, rojo; BF, 48,177,209). GF no canta: sin 'sad' (V-Slice no la
# pone al fallar, solo 'drop70' al romper un combo de 70) ni sus animaciones de pelo, cantar o miedo.
BF_ANIMS = ['idle', 'singLEFT', 'singDOWN', 'singUP', 'singRIGHT',
            'singLEFTmiss', 'singDOWNmiss', 'singUPmiss', 'singRIGHTmiss']
CHARS = {
    'bf-old': ('hex-bf-old', BF_ANIMS, True, [48, 177, 209], 'bf'),
    'wirebf': ('hex-wire-bf', BF_ANIMS, True, [48, 177, 209], 'bf'),
    'gf-old': ('hex-gf-old', ['danceLeft', 'danceRight', 'cheer', 'combo50', 'drop70'], False, [165, 0, 77], 'gf'),
    'glitcherhex': ('hex-glitcher', None, False, COLOR, 'hex-wire'),
    'wirehex': ('hex-wire', None, False, COLOR, 'hex-wire'),
}
# SwitchCharacters: id del mod -> personaje de Psych; target 0 = BF, 1 = rival
SWITCH_TARGET = {0: 'bf', 1: 'dad', 2: 'gf'}
# borde de luz (CharacterRim.hx): look "glitcher" de bf-old y gf-old
LOOKS = ['bf-old-glitcher-inner', 'bf-old-glitcher-rim', 'gf-old-glitcher-inner', 'gf-old-glitcher-rim']
NOTE_SCALE = 0.65 / 0.7       # notas del mod a 0,65 (hex.json); Psych las pinta a 0,7


def first_frame_size(xml):
    s = next(ET.parse(xml).getroot().iter('SubTexture'))
    return float(s.get('frameWidth', s.get('width'))), float(s.get('frameHeight', s.get('height')))


def frame_used(name, prefix, indices):
    """Si flixel usa el fotograma `name` para addByPrefix(prefix) o addByIndices(prefix, indices)."""
    if not name.startswith(prefix):
        return False
    if not indices:
        return True
    rest = name[len(prefix):]
    return rest.isdigit() and int(rest) in indices


def convert_char(char_id):
    psych, keep, is_player, color, icon = CHARS[char_id]
    data = vs.read_json(os.path.join(GP, 'characters', char_id, char_id + '.json'))
    src_xml = os.path.join(GP, 'characters', char_id, char_id + '.xml')
    src_img = os.path.join(GP, 'characters', char_id, char_id + '.dds')
    anims = [a for a in data['animations'] if keep is None or a['name'] in keep]
    # XML solo con los fotogramas que salen (atlas_tools reempaqueta y quita los repetidos)
    tree = ET.parse(src_xml)
    root = tree.getroot()
    total = 0
    for s in list(root.iter('SubTexture')):
        total += 1
        if not any(frame_used(s.get('name'), a['prefix'], a.get('frameIndices')) for a in anims):
            root.remove(s)
    os.makedirs(SCRATCH, exist_ok=True)
    filtered = os.path.join(SCRATCH, char_id + '.xml')
    tree.write(filtered, encoding='utf-8')
    dst = os.path.join(vs.SHARED, 'images', CHAR_IMG, psych)
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    info = at.repack_sparrow(src_img, filtered, dst + '.png', dst + '.xml')
    print(at.describe(psych, info), f'({len(root.findall("SubTexture"))} de {total} fotogramas)')
    # Caja que mide V-Slice: el primer fotograma de su primer baile ('danceLeft' o 'idle'), no el primer fotograma del
    # XML (resetCharacter hace dance(true) y luego updateHitbox). Prueba (18/12): bf-old y wirebf tienen los mismos
    # offsets y el mismo idle (411x412) pero su primer fotograma del XML mide 499 y 435 de alto: con el del XML el BF de
    # cable saldria 64 px mas abajo en el cambio (stageMark: los dos en el sitio del escenario); con el idle, los pies
    # de los dos en y = 885, el sitio de BF del V-Slice normal.
    W, H = vs.start_frame_size(src_xml, data)
    out_anims = []
    for a in anims:
        name = a['name']
        psych_name = name[:-5] + '-loop' if name.endswith('-hold') else name
        out_anims.append({'anim': psych_name, 'name': a['prefix'], 'fps': a.get('frameRate', 24),
                          'loop': bool(a.get('looped', False)), 'indices': a.get('frameIndices', []) or [],
                          'offsets': [round(v) for v in a.get('offsets', [0, 0])]})
    out = {
        'animations': out_anims,
        'image': CHAR_IMG + '/' + psych,
        'scale': 1,
        'sing_duration': data.get('singTime', 8.0),
        'healthicon': icon,
        'position': [round(-W / 2), round(-H)],
        'camera_position': [0, round(-H / 2)],
        'flip_x': bool(data.get('flipX', False)) != is_player,
        'no_antialiasing': False,
        'healthbar_colors': color,
        'vocals_file': '',
        '_editor_isPlayer': is_player,
    }
    cn.write_json(os.path.join(vs.SHARED, 'characters', psych + '.json'), out)
    cn.add_to_list(os.path.join(vs.LISTS, 'data', 'characterList.txt'), psych)


def dds(src, dst):
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    Image.open(src).convert('RGBA').save(dst, optimize=False, compress_level=6)


def stage(key):
    """xstage_glitcher[_new].json -> stages/<escenario>.json (formato de vslice.convert_stage). El fondo de cable
    (songs/glitcher/wire_weekx_back, de glitcher.hxc) va de prop 'wireBack' con el scroll por defecto de StageProp
    (1, no el 0,9 del fondo), encima del fondo: HexStage lo esconde hasta que cambian los personajes."""
    c = SONGS[key]
    src = os.path.join(GP, 'stages', c['src_stage'])
    data = vs.read_json(os.path.join(src, c['src_stage'] + '.json'))
    folder = IMG + '/' + c['stage']
    props = []
    back = None
    for p in data['props']:
        base = folder + '/' + p['assetPath'].split('/')[-1]
        dds(os.path.join(src, p['assetPath'].split('/')[-1] + '.dds'), os.path.join(vs.SHARED, 'images', base + '.png'))
        scale = p.get('scale', [1, 1])
        prop = {'name': p['name'], 'x': p['position'][0], 'y': p['position'][1], 'zIndex': p.get('zIndex', 0),
                'scroll': p.get('scroll', [1, 1]), 'alpha': p.get('alpha', 1), 'flipX': False, 'flipY': False,
                'angle': 0, 'blend': '', 'danceEvery': 0, 'antialias': True, 'scale': list(scale), 'image': base}
        props.append(prop)
        if p['name'] == 'stageBack':
            back = prop
    wire = IMG + '/wire_weekx_back'
    dds(os.path.join(GP, 'songs', 'glitcher', 'wire_weekx_back.dds'), os.path.join(vs.SHARED, 'images', wire + '.png'))
    props.append({'name': 'wireBack', 'x': back['x'], 'y': back['y'], 'zIndex': back['zIndex'] + 1, 'scroll': [1, 1],
                  'alpha': 1, 'flipX': False, 'flipY': False, 'angle': 0, 'blend': '', 'danceEvery': 0,
                  'antialias': True, 'scale': [1, 1], 'image': wire})
    chars = data['characters']
    out = {
        'directory': '',
        'defaultZoom': data.get('cameraZoom', 1.0),
        'isPixelStage': False,
        'stageUI': 'normal',
        'hide_girlfriend': False,
        'boyfriend': chars['bf']['position'], 'opponent': chars['dad']['position'],
        'girlfriend': chars['gf']['position'],
        'camera_boyfriend': chars['bf']['cameraOffsets'], 'camera_opponent': chars['dad']['cameraOffsets'],
        'camera_girlfriend': chars['gf']['cameraOffsets'],
        'camera_speed': 1,
        'vslice': {'props': props, 'overlays': [],
                   'zIndex': {k2: chars[k]['zIndex'] for k, k2 in (('bf', 'bf'), ('dad', 'dad'), ('gf', 'gf'))}},
    }
    cn.write_json(os.path.join(vs.SHARED, 'stages', c['stage'] + '.json'), out)
    cn.add_to_list(os.path.join(vs.LISTS, 'data', 'stageList.txt'), c['stage'])


def _crop_frame(sheet, s):
    x, y, w, h = (int(float(s.get(k))) for k in ('x', 'y', 'width', 'height'))
    return sheet.crop((x, y, x + w, y + h))


def note_skin():
    """notestyles/hex (V-Slice: cabezas noteLeft..., flechas staticLeft/pressLeft/confirmLeft y hex_hold de 8
    columnas de 52x87: trozo y final de cada direccion) -> images/hex/notes/hex (nombres de Psych), a 0,65/0,7 para
    que se vean al tamano del mod (Psych escala las notas a 0,7)."""
    src = os.path.join(GP, 'notestyles', 'hex')
    heads = {'noteLeft': 'purple', 'noteDown': 'blue', 'noteUp': 'green', 'noteRight': 'red'}
    dirs = {'Left': 'left', 'Down': 'down', 'Up': 'up', 'Right': 'right'}
    frames = []  # (nombre, imagen, frameX, frameY, frameWidth, frameHeight) ya escalados
    k = NOTE_SCALE

    def add(name, img, fx=0.0, fy=0.0, fw=None, fh=None):
        w, h = img.size
        nw, nh = max(1, round(w * k)), max(1, round(h * k))
        frames.append((name, img.resize((nw, nh), Image.LANCZOS), round(fx * k), round(fy * k),
                       round((fw or w) * k), round((fh or h) * k)))
    sheet = Image.open(os.path.join(src, 'hex_notes.png')).convert('RGBA')
    for s in ET.parse(os.path.join(src, 'hex_notes.xml')).getroot().iter('SubTexture'):
        prefix = re.sub(r'\d+$', '', s.get('name'))
        add(heads[prefix] + '0000', _crop_frame(sheet, s))
    sheet = Image.open(os.path.join(src, 'hex_noteStrumline.dds')).convert('RGBA')
    for s in ET.parse(os.path.join(src, 'hex_noteStrumline.xml')).getroot().iter('SubTexture'):
        m = re.match(r'(static|press|confirm)(Left|Down|Up|Right)(\d+)$', s.get('name'))
        kind, d, num = m.groups()
        name = ('arrow' + d.upper() if kind == 'static' else dirs[d] + (' press' if kind == 'press' else ' confirm')) + num
        add(name, _crop_frame(sheet, s), -float(s.get('frameX', 0)), -float(s.get('frameY', 0)),
            float(s.get('frameWidth', s.get('width'))), float(s.get('frameHeight', s.get('height'))))
    holds = Image.open(os.path.join(src, 'hex_hold.png')).convert('RGBA')
    cell = holds.width // 8
    width = round(cell * 0.65 / 0.7)  # 52 x 0,65 en pantalla, como el mod
    for i, color in enumerate(['purple', 'blue', 'green', 'red']):
        piece = holds.crop((cell * i * 2, 0, cell * i * 2 + cell, holds.height))
        tail = holds.crop((cell * (i * 2 + 1), 0, cell * (i * 2 + 1) + cell, holds.height))
        alpha = tail.getchannel('A')
        end = next(y for y in range(tail.height) if alpha.crop((0, y, cell, y + 1)).getbbox() is None)
        tail = tail.crop((0, 0, cell, end))  # el final redondo (debajo hay un trozo suelto de la siguiente columna)
        frames.append((f'{color} hold piece0000', piece.resize((width, 44), Image.LANCZOS), 0, 0, width, 44))
        th = round(tail.height * width / cell)
        frames.append((f'{color} hold end0000', tail.resize((width, th), Image.LANCZOS), 0, 0, width, th))
    pos, out_w, out_h = at.pack([f[1].size for f in frames])
    atlas = Image.new('RGBA', (out_w, out_h), (0, 0, 0, 0))
    lines = ['<?xml version="1.0" encoding="utf-8"?>', '<TextureAtlas imagePath="hex.png">']
    for (name, im, fx, fy, fw, fh), (x, y) in zip(frames, pos):
        atlas.paste(im, (x, y))
        extra = ''
        if (fx, fy, fw, fh) != (0, 0, im.width, im.height):
            extra = f' frameX="{-fx}" frameY="{-fy}" frameWidth="{fw}" frameHeight="{fh}"'
        lines.append(f'\t<SubTexture name="{name}" x="{x}" y="{y}" width="{im.width}" height="{im.height}"{extra}/>')
    lines.append('</TextureAtlas>')
    out_dir = os.path.join(vs.SHARED, 'images', IMG, 'notes')
    os.makedirs(out_dir, exist_ok=True)
    atlas.save(os.path.join(out_dir, 'hex.png'), optimize=True)
    with open(os.path.join(out_dir, 'hex.xml'), 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(lines) + '\n')
    print('notas: %d fotogramas, atlas %dx%d' % (len(frames), out_w, out_h))


def extras():
    """HUD (marco de la barra, circulos), pantalla azul del game over, looks del borde de luz, fuentes y sonidos."""
    img = os.path.join(vs.SHARED, 'images', IMG)
    cn.copy_file(os.path.join(UI, 'hex', 'hex_healthBar.png'), os.path.join(img, 'healthBar.png'))
    cn.copy_file(os.path.join(UI, 'hex', 'circle.png'), os.path.join(img, 'circle.png'))
    go = os.path.join(UI, 'hex', 'gameover_hex')
    cn.copy_file(os.path.join(go, 'screen.png'), os.path.join(img, 'gameover', 'screen.png'))
    Image.open(os.path.join(go, 'screenRetry.png')).convert('RGBA').save(os.path.join(img, 'gameover', 'screenRetry.png'))
    dds(os.path.join(go, 'retry.dds'), os.path.join(img, 'gameover', 'retry.png'))
    cn.copy_xml(os.path.join(go, 'retry.xml'), os.path.join(img, 'gameover', 'retry.xml'), 'retry.png')
    for look in LOOKS:
        cn.copy_file(os.path.join(GP, 'looks', look + '.png'), os.path.join(img, 'looks', look + '.png'))
    cn.copy_file(os.path.join(GP, 'characters', 'wirehex', 'icon-wirehex.png'),
                 os.path.join(vs.SHARED, 'images', 'icons', 'icon-hex-wire.png'))
    for src, dst in (('Arista.ttf', 'hex-arista.ttf'), ('AristaLight.ttf', 'hex-arista-light.ttf'),
                     ('SegoeUI.ttf', 'hex-segoeui.ttf')):
        cn.copy_file(os.path.join(UI, 'fonts', src), os.path.join(FONTS, dst))
    snd = os.path.join(vs.SHARED, 'sounds', 'hex')
    for name in ('hex_gameover_loss', 'hex_gameover_pressed', 'title_select', 'title_click'):
        cn.copy_file(os.path.join(UI, 'hex', 'sounds', name + '.ogg'), os.path.join(snd, name + '.ogg'))
    cn.copy_file(os.path.join(UI, 'hex', 'music', 'gameOverHex', 'gameOverHex.ogg'),
                 os.path.join(vs.SHARED, 'music', 'hex', 'gameOverHex.ogg'))


def song_files(mod, song, variation=''):
    """Los charts de Hex van en gameplay/songs/<cancion>/ (V-Slice: data/songs/)."""
    suf = '-' + variation if variation else ''
    base = os.path.join(GP, 'songs', song)
    return (vs.read_json(os.path.join(base, f'{song}-metadata{suf}.json')),
            vs.read_json(os.path.join(base, f'{song}-chart{suf}.json')))


def song(key):
    c = SONGS[key]
    var = c['variation']
    suf = '-' + var if var else ''
    inst_path = os.path.join(GP, 'songs', 'glitcher', f'Inst{suf}.ogg')
    inst = cn.probe(inst_path)['duration'] * 1000
    vs.song_files = song_files
    extra = {'arrowSkin': IMG + '/notes/hex', 'splashSkin': '', 'disableNoteRGB': True,
             'gameOverChar': 'vocaloid-blank', 'gameOverLoop': 'hex/gameOverHex'}
    chart, unknown = vs.convert_chart(GP, 'glitcher', title=c['title'], player='hex-bf-old', opponent='hex-glitcher',
                                      gf='hex-gf-old', stage=c['stage'], variation=var, inst_ms=inst,
                                      drop_events=('SwitchCharacters',), extra=extra)
    # SwitchCharacters -> Change Character de Psych (el mod los pone con stageMark: en el sitio del escenario)
    _, raw = song_files(GP, 'glitcher', var)
    events = {t: rows for t, rows in chart['events']}
    switches = 0
    for e in raw['events']:
        if e['e'] != 'SwitchCharacters':
            continue
        v = e['v']
        events.setdefault(e['t'], []).append(['Change Character', SWITCH_TARGET[v.get('target', 0)], CHARS[v['id']][0]])
        switches += 1
    chart['events'] = [[t, rows] for t, rows in sorted(events.items())]
    vs.write_chart(key, chart)
    dst = os.path.join(vs.SONGS, key)
    os.makedirs(dst, exist_ok=True)
    src = os.path.join(GP, 'songs', 'glitcher')
    res = {'Inst': cn.convert_audio(inst_path, os.path.join(dst, 'Inst.ogg')),
           'Player': cn.convert_audio(os.path.join(src, f'Voices-bf{suf}.ogg'), os.path.join(dst, 'Voices-Player.ogg')),
           'Opponent': cn.convert_audio(os.path.join(src, f'Voices-hex{suf}.ogg'),
                                        os.path.join(dst, 'Voices-Opponent.ogg'))}
    notes = sum(len(s['sectionNotes']) for s in chart['notes'])
    print(f"{c['title']}: {notes} notas, {len(chart['events'])} eventos ({switches} cambios de personaje), "
          f"{chart['bpm']} BPM, velocidad {chart['speed']}; tipos sin convertir: {unknown}; audio: {sorted(res)}")


def main():
    if not os.path.isdir(GP):
        raise SystemExit(f'No encuentro el mod en {MOD}')
    for char_id in CHARS:
        convert_char(char_id)
    for key in SONGS:
        stage(key)
    note_skin()
    extras()
    for key in SONGS:
        song(key)
    vs.write_week(WEEK, 'VS Hex', [(SONGS[k]['title'], 'hex-wire', COLOR) for k in SONGS])
    print('Hecho. Falta registrar', WEEK, 'en weekList.txt y los escenarios en PlayState (HexStage).')


if __name__ == '__main__':
    main()
