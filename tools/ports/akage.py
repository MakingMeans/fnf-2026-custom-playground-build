"""Importa AKAGE: Reimagined (LinesAnil y su equipo; port de V-Slice 0.8 de Scooby2372, mod 1.1.0) a este juego
(noche del 18/12/2026).

Uso:  python tools/ports/akage.py            (carpeta del mod con mod_dir('akage-reimagined'))
      python tools/ports/akage.py --sitios   (solo vuelve a poner los sitios de los personajes, de SITIOS)

Una canción, "Akage Reimagined" (la 'hard' del mod), en el escenario `blanco` ('akage-blanco', **`AkageStage`**).
- Personajes: los 28 que cambia el chart (evento ChangeCharacter del mod, aquí el 'Change Character' de Psych, que los
  precarga como el módulo del mod). Mismas cuentas que tools/ports/vslice.py (centro de abajo del primer fotograma);
  los atlas grandes (las Miku de un solo baile y el 'bgthing', de 69 a 138 MB) se reducen a lo que se ven con el zoom
  del escenario (texture_fit) y todos se recortan sin pérdida (atlas_tools), con los offsets corregidos.
- Chart: el conversor común (eventos 'VS <nombre>'); PlayAnimation que cae a la vez que un cambio de personaje, 1 ms
  después (para que lo haga el personaje nuevo). Fuera 'Move Characters', 'move dad' y 'Camera Follow Pos', que el mod
  no maneja (no tienen script).
- Imágenes del escenario y del HUD: los fondos tal cual; los rótulos y caras a pantalla completa (2178x720 centradas),
  recortados a lo que se ve; las caras que saltan (4093x2894), reducidas a su tamaño en pantalla; el fantasma de Miku,
  recortado sin pérdida. Notas de Teto y de Miku (las del mod, sin el color RGB de Psych) con sus salpicaduras.
- Game over: el BF pera del mod sobre blanco ('akage-bf-pear', lo monta AkageStage).
"""
import json
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/, para mods_root
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # tools/ports
from mods_root import mod_dir  # noqa: E402
import atlas_tools as at  # noqa: E402
import codename as cn  # noqa: E402
import texture_fit as tf  # noqa: E402
import vslice as vs  # noqa: E402

MOD = mod_dir('akage-reimagined')
SONG = 'akage-reimagined'
TITLE = 'Akage Reimagined'
STAGE = 'akage-blanco'
IMG = 'akage'
CHAR_IMG = 'characters/akage'
WEEK = 'fp_akage'
COLOR = [193, 94, 108]  # 0xFFC15E6C: la barra de Teto
GREEN = [238, 220, 219]  # 0xFFEEDCDB: la parte de BF de la barra
ZOOM = 0.9 * 1.05  # cameraZoom de blanco y el golpe de cámara
ICON = 'akage-teto'
# personajes del hueco de BF (los demás, del rival o de GF; 'nothing' sale en los tres)
PLAYER = {'bf animation', 'bf estandar', 'bf estandar alt', 'bf shadow', 'bf shadow alt', 'bfdraw', 'gfpico'}
SCREEN = (1280, 720)

ATLAS = {}  # assetPath -> (factor, primer fotograma tras reducir)


def char_name(cid):
    return 'akage-' + cid.replace(' ', '-')


def port_atlas(asset, scale, zoom=ZOOM):
    if asset in ATLAS:
        return ATLAS[asset]
    src_png = vs.find_asset(MOD, asset, '.png')
    src_xml = vs.find_asset(MOD, asset, '.xml')
    base = asset.split('/')[-1].lower().replace(' ', '-')
    image = CHAR_IMG + '/' + base
    dst = os.path.join(vs.SHARED, 'images', image)
    f = tf.fit_factor(scale, zoom)
    src_size = Image.open(src_png).size
    if f < 1:
        info = tf.fit_sparrow(src_png, src_xml, dst + '.png', dst + '.xml', f)
        print(tf.describe(base, info))
        first = info['first_frame_after']
        info = at.repack_sparrow(dst + '.png', dst + '.xml', dst + '.png', dst + '.xml')
    else:
        info = at.repack_sparrow(src_png, src_xml, dst + '.png', dst + '.xml')
        first = vs.first_frame_size(src_xml)
    print(at.describe(base, info))
    ATLAS[asset] = (image, f, first, vs.first_frame_size(src_xml), src_size[0] * src_size[1] * 4, info['bytes_after'])
    return ATLAS[asset]


def anim_offsets(off, scale, f, old, new):
    """Offset de V-Slice -> Psych (como vslice.convert_character) y, si el atlas se redujo, corregido (texture_fit)."""
    o = [off[0] * scale + 0.5 * old[0] * (1 - scale), off[1] * scale + 0.5 * old[1] * (1 - scale)]
    if f < 1:
        o = tf.compensate_offset(o, (old[0] / 2, old[1] / 2), (new[0] / 2, new[1] / 2), scale, f)
    return [round(o[0]), round(o[1])]


def idle_frame_size(data):
    """Tamano de origen del primer fotograma de la animacion inicial ('idle') del personaje: lo que V-Slice mide como
    caja del personaje (`characterOrigin` = ancho/2, alto) porque en `resetCharacter` llama a `updateHitbox()` con
    esa animacion ya puesta, no con el primer fotograma del XML. Los cuatro Tetos de ropa (chef, house, medic,
    classic) llevan los mismos offsets y solo cuadran los pies con la medida de su 'idle' (que es la misma); con el
    primer fotograma del XML (216x318, 222x415, 305...) chef y classic salian 165-190 px mas abajo que house y medic.
    (El origen del giro de Psych sigue siendo el primer fotograma del XML: eso va en `anim_offsets`.)"""
    xml = vs.find_asset(MOD, data['assetPath'], '.xml')
    start = data.get('startingAnimation') or 'idle'
    anim = next((a for a in data['animations'] if a['name'] == start), data['animations'][0])
    frames = [s for s in tf.read_sparrow(xml) if s['name'].startswith(anim['prefix'])]

    def number(s):  # flixel ordena por el numero que sigue al prefijo
        tail = s['name'][len(anim['prefix']):].strip()
        return int(tail) if tail.isdigit() else 0
    frames.sort(key=number)
    indices = anim.get('frameIndices') or []
    pick = frames[indices[0]] if indices and indices[0] < len(frames) else frames[0]
    return (float(pick.get('frameWidth', pick['width'])), float(pick.get('frameHeight', pick['height'])))


# Sitio de cada personaje en el juego ORIGINAL (de Psych), medido el 28/12/2026 en su video (bDaqAFWd0WM) encajando cada fotograma de nuestros atlas en
# la imagen (error, unos 3 px). El port a V-Slice los aproxima con `offsets` que su motor suma dos veces, y copiarlos dejaba a BF, las Tetos y las siluetas
# de 25 a 200 px fuera de sitio. Son los (x, y) que se suman a la caja del personaje, con el escenario en (0, 0); en el diccionario, las animaciones
# cuyo sitio no es el del "idle". La camara esta en 0, -490 o 550 (AkageStage) y `bfdraw` se mide desde la suya (FocusCamera, -200 y -167).
SITIOS = {
    'nothing': (0, 150, {}),
    'nothing alt': (0, 150, {}),
    'teto shadow': (3, 186, {'singUP': (0, 181), 'singDOWN': (1, 190), 'singLEFT': (-9, 187), 'singRIGHT': (15, 191)}),
    'teto shadow alt': (377, 128, {'singUP': (374, 123), 'singDOWN': (378, 132), 'singLEFT': (367, 129), 'singRIGHT': (389, 133)}),
    'bf shadow': (17, 179, {'singUP': (20, 175), 'singRIGHT': (26, 179)}),
    'bf shadow alt': (396, 180, {'singUP': (399, 176), 'singRIGHT': (403, 180)}),
    'teto estandar': (-169, 77, {'singUP': (-173, 74), 'singDOWN': (-166, 95), 'singLEFT': (-199, 88), 'singRIGHT': (-154, 86)}),
    'teto animation': (-302, 153, {}),
    'teto chef': (-88, 226, {'singUP': (-86, 206), 'singDOWN': (-76, 245), 'singLEFT': (-103, 226), 'singRIGHT': (-71, 236)}),
    'teto house': (-88, 200, {'singUP': (-86, 193), 'singDOWN': (-79, 218), 'singLEFT': (-105, 194), 'singRIGHT': (-72, 197)}),
    'teto medic': (-88, 200, {'singUP': (-87, 176), 'singDOWN': (-84, 226), 'singLEFT': (-105, 192), 'singRIGHT': (-73, 215)}),
    'teto classic': (-88, 226, {'singUP': (-92, 217), 'singDOWN': (-80, 250), 'singLEFT': (-106, 220), 'singRIGHT': (-76, 228)}),
    'bf estandar': (172, 188, {'singDOWN': (170, 192), 'singLEFT': (165, 187), 'singRIGHT': (178, 188)}),
    'bf estandar alt': (237, 216, {'singDOWN': (235, 220), 'singLEFT': (230, 220), 'singRIGHT': (245, 214)}),
    'gfpico': (330, 475, {'gf': (332, 458), 'bf': (324, 475)}),
    'bf animation': (309, 357, {}),
    'bfdraw': (-207, 29, {}),
    'aishite1': (80, 363, {}),
    'mikuaishite2': (67, 382, {}),
    'miku motto': (33, 378, {}),
    'mikuaishi3': (55, 381, {}),
    'miku kuroshi': (48, 384, {}),
    'miku hodo': (46, 384, {}),
    'miku miiii': (48, 394, {}),
    'miku': (-203, 275, {}),
    'tetohappy': (-85, 294, {}),
}
# Escenario: BF y Teto, en su sitio de SITIOS; la columna roja (el hueco de GF, con el scroll 0,95 de Psych que le pone AkageStage), medida igual
STAGE_PLACES = {'boyfriend': [0, 0], 'opponent': [0, 0], 'girlfriend': [60, 418], 'camera_speed': 2.4}
JUMP_SCALE = 0.25


def place_char(cid, char, data, factors):
    """Pone en el JSON de Psych el sitio de SITIOS: el del "idle" en `position` y lo que se aparta cada animacion, en sus offsets."""
    scale = float(data.get('scale', 1) or 1)
    idle, goff = idle_frame_size(data), data.get('offsets') or [0, 0]
    x, y, anims = SITIOS.get(cid, (0, 0, {}))  # sin medir solo queda la columna (GF): su sitio va en el escenario
    char['position'] = [round(-idle[0] * scale / 2 + goff[0] * scale) + x, round(-idle[1] * scale + goff[1] * scale) + y]
    for a, src in zip(char['animations'], data['animations']):
        off = anim_offsets(src.get('offsets') or [0, 0], scale, *factors)
        ax, ay = anims.get(src['name'].replace('miss', ''), (x, y))
        a['offsets'] = [off[0] - (ax - x), off[1] - (ay - y)]


def place_stage():
    path = os.path.join(vs.SHARED, 'stages', STAGE + '.json')
    stage = vs.read_json(path)
    stage.update(STAGE_PLACES)
    cn.write_json(path, stage)


def places_only():
    """--sitios: vuelve a poner solo los sitios (personajes y escenario) y las dos caras que saltan, sin tocar lo demas."""
    for cid in SITIOS:
        path = os.path.join(vs.SHARED, 'characters', char_name(cid) + '.json')
        char = vs.read_json(path)
        data = vs.read_json(os.path.join(MOD, 'data', 'characters', cid + '.json'))
        old = vs.first_frame_size(vs.find_asset(MOD, data['assetPath'], '.xml'))
        new = vs.first_frame_size(os.path.join(vs.SHARED, 'images', char['image'] + '.xml'))
        place_char(cid, char, data, (float(data.get('scale', 1) or 1) / char['scale'], old, new))
        cn.write_json(path, char)
    place_stage()
    path = os.path.join(vs.SHARED, 'stages', STAGE + '.json')
    stage = vs.read_json(path)
    stage['vslice']['akage']['jump'] = jump_images()
    cn.write_json(path, stage)


def port_char(cid):
    data = vs.read_json(os.path.join(MOD, 'data', 'characters', cid + '.json'))
    is_player = cid in PLAYER
    scale = float(data.get('scale', 1) or 1)
    image, f, new, old, _, _ = port_atlas(data['assetPath'], scale)
    anims = []
    for a in data['animations']:
        if a.get('assetPath', data['assetPath']) != data['assetPath']:
            raise SystemExit(f'{cid}/{a["name"]}: animación de otro atlas')
        n = a['name']
        anims.append({'anim': n[:-5] + '-loop' if n.endswith('-hold') else n, 'name': a['prefix'],
                      'fps': a.get('frameRate', 24), 'loop': bool(a.get('looped', False)),
                      'indices': a.get('frameIndices', []) or [],
                      'offsets': anim_offsets(a.get('offsets') or [0, 0], scale, f, old, new)})
    cam = data.get('cameraOffsets') or [0, 0]
    H = idle_frame_size(data)[1] * scale  # caja de V-Slice (ver idle_frame_size); anim_offsets sigue con `old`
    out = char_name(cid)
    char = {
        'animations': anims,
        'image': image,
        'scale': scale / f,
        'sing_duration': data.get('singTime', 8.0),
        'healthicon': 'bf' if is_player else ICON,
        'position': [0, 0],  # la pone place_char
        'camera_position': [round(cam[0]), round(-H / 2 + cam[1])],
        # igual que en V-Slice, tambien en el jugador: alli Stage.addCharacter lo gira (flipX = !flipX) y aqui lo hace Character
        'flip_x': bool(data.get('flipX', False)),
        'no_antialiasing': bool(data.get('isPixel', False)),
        'healthbar_colors': GREEN if is_player else COLOR,
        'vocals_file': '',
        '_editor_isPlayer': is_player,
    }
    place_char(cid, char, data, (f, old, new))
    cn.write_json(os.path.join(vs.SHARED, 'characters', out + '.json'), char)
    cn.add_to_list(os.path.join(vs.LISTS, 'data', 'characterList.txt'), out)
    return out


def port_pear():
    """BF pera del game over (AkageGameOver.hxc): FlxSprite a escala 0,8 con updateHitbox (offset = el de la caja), sin
    offsets por animación; el primer pulso al acabar 'Act1' o a los 2 s, y al reintentar 'Act2' en bucle."""
    scale = 0.8
    image, f, new, old, _, _ = port_atlas('characters/Pears', scale, 1.0)  # game over: zoom 1
    off = anim_offsets([0, 0], scale, f, old, new)  # el offset que deja updateHitbox
    anims = [{'anim': 'firstDeath', 'name': 'Bf Pear Act1', 'fps': 24, 'loop': False, 'indices': [], 'offsets': off},
             {'anim': 'deathLoop', 'name': 'Bf Pear Act2', 'fps': 24, 'loop': True, 'indices': [], 'offsets': off},
             {'anim': 'deathConfirm', 'name': 'Bf Pear Act2', 'fps': 24, 'loop': True, 'indices': [], 'offsets': off}]
    cn.write_json(os.path.join(vs.SHARED, 'characters', 'akage-bf-pear.json'), {
        'animations': anims, 'image': image, 'scale': scale / f, 'sing_duration': 4, 'healthicon': 'bf',
        'position': [0, 0], 'camera_position': [0, 0], 'flip_x': False, 'no_antialiasing': False,
        'healthbar_colors': GREEN, 'vocals_file': '', '_editor_isPlayer': True})
    cn.add_to_list(os.path.join(vs.LISTS, 'data', 'characterList.txt'), 'akage-bf-pear')


def src_image(rel):
    return vs.find_asset(MOD, rel, '.png')


def dst_image(rel):
    path = os.path.join(vs.SHARED, 'images', IMG, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    return path


def copy_sparrow(src_rel, dst_rel):
    cn.copy_file(src_image(src_rel), dst_image(dst_rel + '.png'))
    cn.copy_xml(vs.find_asset(MOD, src_rel, '.xml'), dst_image(dst_rel + '.xml'), dst_rel.split('/')[-1])


def screen_crop(src_rel, dst_rel, margin=24):
    """Imagen de pantalla completa que el mod centra (screenCenter): se queda lo que se ve (con margen para el
    temblor) y sin lo transparente. Devuelve [x, y] en pantalla del recorte."""
    im = Image.open(src_image(src_rel)).convert('RGBA')
    W, H = im.size
    x0, y0 = (SCREEN[0] - W) / 2, (SCREEN[1] - H) / 2
    vis = (max(0, int(-x0) - margin), max(0, int(-y0) - margin),
           min(W, int(-x0 + SCREEN[0]) + margin), min(H, int(-y0 + SCREEN[1]) + margin))
    part = im.crop(vis)
    box = part.getchannel('A').getbbox() or (0, 0, 1, 1)
    part.crop(box).save(dst_image(dst_rel + '.png'), compress_level=6)
    return [round(x0 + vis[0] + box[0]), round(y0 + vis[1] + box[1])]


def jump_images():
    """Las caras que saltan ("Jump Image"): en el juego original salen a un cuarto de su tamaño (medido en su video), no al que pide el port."""
    jump = {}
    for name in ['BfHappy', 'TetoHappy']:
        src = src_image('Jump/' + name)
        W, H = Image.open(src).size
        f = JUMP_SCALE * 1.03  # golpe de cámara del HUD
        tf.fit_image(src, dst_image('jump/' + name.lower() + '.png'), f)
        jump[name] = {'w': W, 'h': H, 'f': f, 'scale': JUMP_SCALE}
    return jump


def port_images():
    hud = {}
    for name in ['a', 'ak', 'aka', 'akage', 'AHH', 'dropit', 'yep']:
        hud[name] = screen_crop('HUD/' + name, 'hud/' + name.lower())
    game = {}
    for name in ['tetored1', 'tetored2', 'tetored3', 'tetosmile1', 'tetosmile2', 'tetosmile3', 'tetoslender1',
                 'tetoslender2', 'tetoslender3', 'tet1', 'tet2', 'bfscared']:
        game[name] = screen_crop('Game/' + name, 'game/' + name)
    jump = jump_images()
    for name in ['tetobg', 'otherbg', 'whitebg', 'akagetransparent', 'akageword']:
        cn.copy_file(src_image('bg/' + name), dst_image('bg/' + name + '.png'))
    cn.copy_file(src_image('Game/meme'), dst_image('game/meme.png'))
    info = at.repack_sparrow(src_image('Miku Ghost'), vs.find_asset(MOD, 'Miku Ghost', '.xml'),
                             dst_image('miku-ghost.png'), dst_image('miku-ghost.xml'))
    print(at.describe('miku-ghost', info))
    for src, dst in [('Life Bar', 'hud/life-bar'), ('BFAnimIcon', 'hud/icon-bf'), ('TetoIcon', 'hud/icon-teto'),
                     ('Icon Miku', 'hud/icon-miku'), ('Icon Teto Scary', 'hud/icon-teto-scary')]:
        copy_sparrow(src, dst)
    # notas (mismos nombres que las de Psych) y salpicaduras ('note splash <color> 1/2', 243x257 como la "2" de Psych)
    splash_anims = {}
    for i, color in enumerate(['purple', 'blue', 'green', 'red']):
        for n in (1, 2):
            key = color + ('' if n == 1 else '2')
            splash_anims[key] = {'prefix': f'note splash {color} {n}', 'fps': [22, 26], 'offsets': [-52, -48],
                                 'indices': [], 'name': key, 'noteData': i + (0 if n == 1 else 4)}
    for style, notes, splash in [('teto', 'Akage_Notes', 'Akage_Splashes'), ('miku', 'MikuerNotres', 'MikuerSplash')]:
        copy_sparrow(notes, 'notes/' + style)
        copy_sparrow(splash, 'notes/' + style + '-splash')
        cn.write_json(dst_image('notes/' + style + '-splash.json'),
                      {'animations': splash_anims, 'scale': 1, 'allowRGB': False, 'allowPixel': False})
    # icono de Freeplay: las dos caras de Teto de la barra (normal y llorando), en 150x150
    xml = vs.find_asset(MOD, 'TetoIcon', '.xml')
    subs = {s['name']: s for s in tf.read_sparrow(xml)}
    sheet = Image.open(src_image('TetoIcon')).convert('RGBA')
    icon = Image.new('RGBA', (300, 150))
    for i, name in enumerate(['M icon0000', 'M cry0000']):
        s = subs[name]
        x, y, w, h = (int(float(s[k])) for k in ('x', 'y', 'width', 'height'))
        face = sheet.crop((x, y, x + w, y + h))
        k = min(150 / w, 150 / h)
        face = face.resize((round(w * k), round(h * k)), Image.LANCZOS)
        icon.alpha_composite(face, (i * 150 + (150 - face.width) // 2, (150 - face.height) // 2))
    icon.save(os.path.join(vs.SHARED, 'images', 'icons', 'icon-' + ICON + '.png'))
    return {'hud': hud, 'game': game, 'jump': jump}


def port_chart(char_names):
    chart, unknown = vs.convert_chart(
        MOD, SONG, title=TITLE, player=char_names['nothing'], opponent=char_names['nothing'],
        gf=char_names['nothing'], stage=STAGE,
        drop_events=('Move Characters', 'move dad', 'Camera Follow Pos'),
        extra={'arrowSkin': IMG + '/notes/teto', 'splashSkin': IMG + '/notes/teto-splash', 'disableNoteRGB': True,
               'gameOverChar': 'akage-bf-pear'})
    if unknown:
        raise SystemExit(f'tipos de nota sin portar: {unknown}')
    flat = []
    changes = set()
    for t, rows in chart['events']:
        for name, v1, v2 in rows:
            if name == 'VS ChangeCharacter':
                v = json.loads(v1)
                slot = {'bf': '0', 'dad': 'dad', 'gf': 'gf'}[v['character']]
                flat.append([t, 'Change Character', slot, char_names[v['newchar']]])
                changes.add(round(t, 3))
            else:
                flat.append([t, name, v1, v2])
    for e in flat:
        if e[1] == 'VS PlayAnimation' and round(e[0], 3) in changes:
            e[0] += 1
    events = {}
    for t, name, v1, v2 in flat:
        events.setdefault(t, []).append([name, v1, v2])
    chart['events'] = [[t, rows] for t, rows in sorted(events.items())]
    vs.write_chart(SONG, chart)
    print('chart:', sum(len(s['sectionNotes']) for s in chart['notes']), 'notas,',
          sum(len(r) for _, r in chart['events']), 'eventos')


def main():
    chart = vs.read_json(os.path.join(MOD, 'data', 'songs', SONG, SONG + '-chart.json'))
    ids = {'nothing'}
    for e in chart['events']:
        if e['e'] == 'ChangeCharacter':
            ids.add(e['v']['newchar'])
    names = {cid: port_char(cid) for cid in sorted(ids)}
    port_pear()
    before = sum(a[4] for a in ATLAS.values())
    after = sum(a[5] for a in ATLAS.values())
    print('personajes: %.0f MB -> %.0f MB decodificados' % (before / 2**20, after / 2**20))
    extra = port_images()
    vs.convert_stage(MOD, 'blanco', STAGE, IMG, extra={'akage': extra})
    place_stage()
    port_chart(names)
    print('audio:', vs.copy_audio(MOD, SONG, SONG, opponent_voice='nothing'))
    vs.write_week(WEEK, 'Akage Reimagined', [(TITLE, ICON, COLOR)])


if __name__ == '__main__':
    places_only() if '--sitios' in sys.argv else main()
