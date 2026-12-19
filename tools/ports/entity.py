"""Importa Promenade, Shotgun Shell, Parasite y Godrays del mod Entity (demo final; entity-demo, motor Psych 0.4.2
con su logica dentro de Entity.exe, sin codigo publicado) a este juego.

Uso:  python tools/ports/entity.py [carpeta assets del mod]
      (por defecto <MODS>/entity-demo/assets)

Lo que se ve viene de los archivos del mod: personajes (characters/*.json), escenarios (stages/*.lua y *.json),
charts de Kade (data/<cancion>/<cancion>-hard.json) y el video de fondo de Parasite (videos/agoti.mp4, el que abre
el exe con VLC: 'videoBackground'). El exe no se ejecuta; de el solo salen nombres (que Godrays va en 'city', que el
escenario 'void' lleva un video de fondo). Este script deja:
  assets/base_game/shared/characters/entity-*.json e images/characters/entity/*   (atlas reempaquetados sin perdida:
      solo las animaciones que se usan)
  assets/base_game/shared/images/entity/*        capas de los escenarios: recortado lo transparente y reducidas al zoom
                                                 maximo de cada escenario (texture_fit), atlas animados igual
  assets/base_game/shared/stages/entity-*.json   con un campo "entity" que lee EntityStage (capas, video)
  assets/base_game/shared/data/<cancion>/<cancion>-hard.json   (Kade -> Psych 1.0; solo hay Hard en el juego)
  assets/base_game/songs/<cancion>/Inst.ogg, Voices.ogg
  assets/videos/entity/agoti.mp4
  assets/base_game/shared/images/icons/icon-entity-*.png
  assets/base_game/shared/weeks/fp_entity.json

Cambios respecto al mod:
  - Escenarios con prefijo 'entity-' ('hall' ya es de Broken Reality).
  - Promenade: la GF del mod esta en y = -2000 (fuera de pantalla): no se carga (hide_girlfriend).
  - Game over: el de Psych 0.4.2 (el BF de siempre), aqui 'bf-dead'; los BF con luz no guardan sus muertes. La musica
    (gameOver y gameOverEnd) es la del mod, que no es la de Psych: music/entity/, con gameOverLoop/gameOverEnd del chart.
  - El escenario 'void-crazy', 'agoti-crazy' y Ridge son de una cancion sin audio en la demo: fuera.
  - BF de Shotgun Shell y Parasite: 'entity-bf', el BF del juego con los offsets del bf.json del mod (el de Psych
    0.4.2 tiene singUP/singDOWN/singUPmiss/hurt distintos: hasta 17 px). Los tres BF llevan el icono de BF del mod
    (images/icons/icon-bf.png, redibujado, 3 cuadros) como icon-entity-bf.
  - Flechas y chispazos: las del mod (images/Arrows.png y NOTESPLASHES.png; el exe las pone por defecto en lugar de
    NOTE_assets: no aparece en sus textos). Supuestos (el exe no se lee): las flechas del mod estan dibujadas al doble
    (310 px frente a 157 de las de Psych) y se llevan a 155 px, para que midan lo mismo que las de siempre; sus notas
    largas (50 px de ancho, como las de Psych) se dejan como estan. Los chispazos (640x577) van a la mitad, centrados en
    su flecha.
Es idempotente. Opciones (despues de la carpeta del mod, si se da): --only=bf,notes,gameover,charts rehace solo esas partes
(sin tocar atlas, escenarios ni audio).
"""
import os
import sys
import tempfile
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/, para mods_root
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # tools/ports
from mods_root import mod_dir  # noqa: E402  (carpeta de los mods de origen, solo lectura)
import codename as cn  # noqa: E402
import atlas_tools as at  # noqa: E402
import texture_fit as tf  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
_ARGS = [a for a in sys.argv[1:] if not a.startswith('--')]
_ONLY = next((a[len('--only='):].split(',') for a in sys.argv[1:] if a.startswith('--only=')), None)
SRC = _ARGS[0] if _ARGS else mod_dir('entity-demo') + '/assets'
SHARED = os.path.join(ROOT, 'assets', 'base_game', 'shared')
SONGS = os.path.join(ROOT, 'assets', 'base_game', 'songs')
LISTS = os.path.join(ROOT, 'assets', 'shared')
VIDEOS = os.path.join(ROOT, 'assets', 'videos')

PLAYER_ANIMS = ('idle', 'singLEFT', 'singDOWN', 'singUP', 'singRIGHT',
                'singLEFTmiss', 'singDOWNmiss', 'singUPmiss', 'singRIGHTmiss')
GF_ANIMS = ('danceLeft', 'danceRight', 'sad')
# personaje del mod -> (nuestro, animaciones que se quedan; None = todas)
CHARACTERS = {
    'niku': ('entity-niku', None),           # Nikusa (Promenade)
    'bf-niku': ('entity-bf-niku', PLAYER_ANIMS),
    'aldryx': ('entity-aldryx', None),       # Aldryx (Shotgun Shell)
    'gf-market': ('entity-gf-market', GF_ANIMS),
    'agoti': ('entity-agoti', None),         # AGOTI (Parasite)
    'gf-rock': ('entity-gf-rock', GF_ANIMS),
    'sol': ('entity-sol', None),             # Solazar (Godrays)
    'bf-glow': ('entity-bf-glow', PLAYER_ANIMS),
    'gf-glow': ('entity-gf-glow', GF_ANIMS),
    'bf': ('entity-bf', None),               # el BF del juego con los offsets del mod (port_bf)
    'gf': ('gf', None),
}
ICONS = ['niku', 'aldryx', 'agoti', 'sol', 'bf']  # 'bf': el icono redibujado del mod (3 cuadros), no el del juego
COLOR = [146, 113, 253]  # weeks/*.json del mod

# (titulo, carpeta, escenario del mod, nuestro escenario, jugador, rival, gf)
SONG_LIST = [
    ('Promenade', 'promenade', 'hall', 'entity-hall', 'bf-niku', 'niku', 'gf'),
    ('Shotgun Shell', 'shotgun-shell', 'market', 'entity-market', 'bf', 'aldryx', 'gf-market'),
    ('Parasite', 'parasite', 'void', 'entity-void', 'bf', 'agoti', 'gf-rock'),
    ('Godrays', 'godrays', 'city', 'entity-city', 'bf-glow', 'sol', 'gf-glow'),  # el chart no dice escenario: el exe
]

# capas de stages/<escenario>.lua, en orden: (nombre, imagen del mod, x, y, scroll, escala, solo sin lowQuality, prefijo
# de animacion si es animado)
LAYERS = {
    'hall': [('hall', 'nikusa/NikusaBG', -1000, -425, 1, 1, False, None)],
    'market': [('bg', 'aldryx/AldryxBG', -650, -50, 1, 1, False, None)],
    'void': [
        ('tower', 'agoti/tower', -225, -425, 0.5, 1, False, None),
        ('agotirock', 'agoti/rock', -300, -200, 0.8, 1, True, None),
        ('ground', 'agoti/floor', -830, -720, 1, 1.2, False, None),
    ],
    'city': [
        ('sky', 'sol/BG_Sol_1', -1000, -425, 0.4, 1, False, None),
        ('bgCity', 'sol/BG_Sol_2', -1000, -425, 0.7, 1, True, None),
        ('ground', 'sol/BG_Sol_3', -1000, -425, 1, 1, False, None),
        ('limo', 'sol/BG_Sol_Limo', 0, 300, 1, 1.65, False, None),
        ('agoti', 'sol/Agoti_Beat_Glow', 1190, 330, 1, 0.85, True, 'Agoti beat'),
        ('aldryx', 'sol/Aldryx_Beat_Glow', 1740, 270, 1, 0.85, True, 'Aldryx_Bop'),
    ],
}


def port_characters():
    total_before = total_after = 0
    for old, (new, anims) in CHARACTERS.items():
        if new == 'gf':  # la GF del mod es la del juego (mismos offsets)
            continue
        if new == 'entity-bf':
            continue  # va en port_bf
        data = cn.read_json(os.path.join(SRC, 'characters', old + '.json'))
        if anims is not None:
            data['animations'] = [a for a in data['animations'] if a['anim'] in anims]
        image = data['image']  # entity/<carpeta>/<atlas>
        # el primer fotograma del atlas da el tamano de la caja del personaje (getMidpoint: la camara); se queda
        # aunque sea de una animacion que no sale, para que la camara apunte donde en el mod
        first = tf.read_sparrow(os.path.join(SRC, 'shared', 'images', image + '.xml'))[0]['name']
        keep = sorted({a['name'] for a in data['animations']} | {first})
        info = at.repack_sparrow(os.path.join(SRC, 'shared', 'images', image + '.png'),
                                 os.path.join(SRC, 'shared', 'images', image + '.xml'),
                                 os.path.join(SHARED, 'images', 'characters', 'entity', new + '.png'),
                                 os.path.join(SHARED, 'images', 'characters', 'entity', new + '.xml'), keep=keep)
        total_before += info['bytes_before']
        total_after += info['bytes_after']
        print(at.describe(new, info))
        data['image'] = 'characters/entity/' + new
        if data['healthicon'] in ICONS:
            data['healthicon'] = 'entity-' + data['healthicon']
        cn.write_json(os.path.join(SHARED, 'characters', new + '.json'), data)
        cn.add_to_list(os.path.join(LISTS, 'data', 'characterList.txt'), new)
    print('personajes: %.0f MB -> %.0f MB decodificados' % (total_before / 2**20, total_after / 2**20))
    port_icons()


def port_icons():
    for icon in ICONS:
        cn.copy_file(os.path.join(SRC, 'images', 'icons', 'icon-%s.png' % icon),
                     os.path.join(SHARED, 'images', 'icons', 'icon-entity-%s.png' % icon))
    # los BF con luz (Promenade, Godrays) llevan el icono del mod
    for name in ('entity-bf-niku', 'entity-bf-glow'):
        path = os.path.join(SHARED, 'characters', name + '.json')
        if os.path.exists(path):
            data = cn.read_json(path)
            if data.get('healthicon') == 'bf':
                data['healthicon'] = 'entity-bf'
                cn.write_json(path, data)


def port_bf():
    """BF de Shotgun Shell y Parasite: el BF del juego (mismo atlas BOYFRIEND, mismos fotogramas) con los offsets del
    bf.json del mod: el de Psych 0.4.2 se coloca distinto en singUP (-29 contra -46), singDOWN (-10 contra -20),
    singUPmiss y hurt."""
    ours = cn.read_json(os.path.join(ROOT, 'assets', 'shared', 'characters', 'bf.json'))
    mod = cn.read_json(os.path.join(SRC, 'characters', 'bf.json'))
    offsets = {a['anim']: a['offsets'] for a in mod['animations']}
    changed = []
    for a in ours['animations']:
        if a['anim'] in offsets and a['offsets'] != offsets[a['anim']]:
            changed.append('%s %s -> %s' % (a['anim'], a['offsets'], offsets[a['anim']]))
            a['offsets'] = offsets[a['anim']]
    ours['healthicon'] = 'entity-bf'  # el icono redibujado del mod (port_icons)
    cn.write_json(os.path.join(SHARED, 'characters', 'entity-bf.json'), ours)
    cn.add_to_list(os.path.join(LISTS, 'data', 'characterList.txt'), 'entity-bf')
    print('entity-bf: offsets del mod (%s)' % '; '.join(changed))


# ------------------------------------------------------------------ flechas y chispazos del mod
# Las flechas del mod miden lo mismo que las de Psych (la flecha, 154x157; las notas largas, 50x44 y 50x64), pero cada
# fotograma lleva 310x315 con margen transparente: se recorta el margen (no se reduce), igual para toda la animacion y
# simetrico alrededor del centro del fotograma, para que las poses queden donde en el mod.
SPLASH_SCALE = 0.5  # chispazos de 640x577 a la mitad (los de Psych miden ~250 px)
SKIN = 'entity/Arrows'
SPLASH = 'entity/NOTESPLASHES'


def port_game_over():
    """Musica de game over del mod (en shared/music/, distinta de la de Psych: 45 s y 5,7 s contra 38 s y 7,2 s). El
    sonido de muerte (fnf_loss_sfx) es el de siempre."""
    for name in ('gameOver', 'gameOverEnd'):
        how = cn.convert_audio(os.path.join(SRC, 'shared', 'music', name + '.ogg'),
                               os.path.join(SHARED, 'music', 'entity', name + '.ogg'))
        print('music/entity/%s.ogg: %s' % (name, how))


def port_arrows():
    """images/Arrows.png (la piel por defecto del exe): los fotogramas de flecha sin su margen transparente (ver arriba)
    y los de notas largas ('hold') como estan, con los nombres de Psych (arrowLEFT, purple, purple hold piece...)."""
    subs = tf.read_sparrow(os.path.join(SRC, 'images', 'Arrows.xml'))
    img = Image.open(os.path.join(SRC, 'images', 'Arrows.png'))
    img.load()
    img = img.convert('RGBA')
    def rect(sub):
        return tuple(int(float(sub[k])) for k in ('x', 'y', 'width', 'height'))

    def anim(sub):
        return sub['name'].rstrip('0123456789')

    # caja de cada animacion: lo que se ve en todos sus fotogramas, simetrico alrededor del centro del fotograma
    boxes = {}
    for sub in subs:
        x, y, w, h = rect(sub)
        # el margen del mod lleva un relleno casi invisible (alfa 2 de 255): no cuenta
        bb = img.crop((x, y, x + w, y + h)).getchannel('A').point(lambda a: 255 if a > 4 else 0).getbbox() or (0, 0, w, h)
        u = boxes.get(anim(sub))
        boxes[anim(sub)] = bb if u is None else (min(u[0], bb[0]), min(u[1], bb[1]), max(u[2], bb[2]), max(u[3], bb[3]))
    for name, (l, t, r, b) in list(boxes.items()):
        w, h = rect(next(sub for sub in subs if anim(sub) == name))[2:]
        if 'hold' in name:
            boxes[name] = (0, 0, w, h)
            continue
        hw, hh = max(w / 2 - l, r - w / 2), max(h / 2 - t, b - h / 2)
        boxes[name] = (max(0, int(w / 2 - hw)), max(0, int(h / 2 - hh)), min(w, -int(-(w / 2 + hw))), min(h, -int(-(h / 2 + hh))))
    frames = {}   # (rectangulo del atlas, caja) -> imagen recortada (los fotogramas repetidos comparten rectangulo)
    for sub in subs:
        x, y, w, h = rect(sub)
        l, t, r, b = boxes[anim(sub)]
        key = (x, y, w, h, l, t, r, b)
        if key not in frames:
            frames[key] = img.crop((x + l, y + t, x + r, y + b))
    keys = list(frames)
    pos, out_w, out_h = at.pack([frames[k].size for k in keys])
    canvas = Image.new('RGBA', (out_w, out_h), (0, 0, 0, 0))
    place = {}
    for k, p in zip(keys, pos):
        canvas.paste(frames[k], p)
        place[k] = p
    new_subs = []
    for s in subs:
        key = rect(s) + boxes[anim(s)]
        w, h = frames[key].size
        new_subs.append({'name': s['name'], 'x': str(place[key][0]), 'y': str(place[key][1]), 'width': str(w),
                         'height': str(h)})
    with tempfile.TemporaryDirectory() as tmp:
        png, xml = os.path.join(tmp, 'a.png'), os.path.join(tmp, 'a.xml')
        canvas.save(png, compress_level=1)
        tf.write_sparrow(xml, 'a.png', new_subs)
        info = at.repack_sparrow(png, xml, os.path.join(SHARED, 'images', 'entity', 'Arrows.png'),
                                 os.path.join(SHARED, 'images', 'entity', 'Arrows.xml'))
    print(at.describe('Arrows', info))


def port_splashes():
    """images/NOTESPLASHES.png (Note_Impact_<color>, 20 fotogramas de 640x577) a la mitad, con su noteSplashes.json:
    cada direccion con su color, centrado en su flecha, sin tinte."""
    dst_png = os.path.join(SHARED, 'images', 'entity', 'NOTESPLASHES.png')
    dst_xml = os.path.join(SHARED, 'images', 'entity', 'NOTESPLASHES.xml')
    info = tf.fit_sparrow(os.path.join(SRC, 'images', 'NOTESPLASHES.png'), os.path.join(SRC, 'images', 'NOTESPLASHES.xml'),
                          dst_png, dst_xml, SPLASH_SCALE)
    print(tf.describe('NOTESPLASHES', info))
    sizes = {}
    for sub in tf.read_sparrow(dst_xml):
        name = sub['name'].rstrip('0123456789')
        if name not in sizes:
            sizes[name] = (float(sub.get('frameWidth', sub['width'])), float(sub.get('frameHeight', sub['height'])))
    anims = {}
    for data, color in enumerate(('purple', 'blue', 'green', 'red')):
        prefix = 'Note_Impact_' + color.capitalize()
        w, h = sizes[prefix]
        # Psych 1.0 pone el chispazo en flecha.x - 112 * 0,95 y flecha.y - 112 con offset 10 + el del JSON: para
        # centrar uno de W x H en el hueco de 112 px, offset = (W / 2 - 171,4, H / 2 - 177) (como funky_murder_night.py)
        anims[color] = {'name': color, 'noteData': data, 'prefix': prefix, 'indices': [],
                        'offsets': [round(w / 2 - 171.4, 1), round(h / 2 - 177, 1)], 'fps': [22, 26]}
    cn.write_json(os.path.join(SHARED, 'images', 'entity', 'NOTESPLASHES.json'),
                  {'animations': anims, 'scale': 1, 'allowRGB': False, 'allowPixel': False, 'rgb': None})


def port_layer(layer, max_zoom):
    """Una capa del escenario. Devuelve lo que lee EntityStage: dx/dy/w/h = sitio y tamano en el mundo de lo que se ve
    (el Lua escala sin updateHitbox, desde el centro del fotograma)."""
    name, image, x, y, scroll, scale, lq, prefix = layer
    out_key = 'entity/' + image.split('/')[-1]
    src_png = os.path.join(SRC, 'shared', 'images', 'entity', image + '.png')
    dst_png = os.path.join(SHARED, 'images', out_key + '.png')
    f = tf.fit_factor(scale, max_zoom * 1.05)  # 1,05: golpe de camara
    entry = {'name': name, 'image': out_key, 'x': x, 'y': y, 'scroll': scroll, 'hq': lq}  # hq: solo sin lowQuality
    if prefix:
        src_xml = src_png[:-4] + '.xml'
        info = tf.fit_sparrow(src_png, src_xml, dst_png, dst_png[:-4] + '.xml', f)
        fw, fh = info['first_frame_before']
        ff = info['factor']
        # flixel escala desde el centro del primer fotograma: con el atlas reducido, el centro se corre
        entry.update({'anim': prefix, 'scale': scale / ff, 'dx': fw * (1 - ff) / 2, 'dy': fh * (1 - ff) / 2})
        print(' ', tf.describe(name, info))
        return entry
    img = Image.open(src_png)
    img.load()
    if img.mode != 'RGBA':
        img = img.convert('RGBA')
    w, h = img.size
    box = img.getchannel('A').getbbox() or (0, 0, w, h)
    os.makedirs(os.path.dirname(dst_png), exist_ok=True)
    img.crop(box).save(dst_png)
    info = tf.fit_image(dst_png, dst_png, f)
    print('  %s: %dx%d, recorte %s -> %dx%d (x%.3f)' % (name, w, h, box, info['after'][0], info['after'][1], info['factor']))
    entry.update({
        'dx': w * (1 - scale) / 2 + box[0] * scale, 'dy': h * (1 - scale) / 2 + box[1] * scale,
        'w': (box[2] - box[0]) * scale, 'h': (box[3] - box[1]) * scale,
    })
    return entry


def port_stage(mod_stage, stage, hide_gf):
    data = cn.read_json(os.path.join(SRC, 'stages', mod_stage + '.json'))
    zoom = data['defaultZoom']
    extra = {'layers': [port_layer(layer, zoom) for layer in LAYERS[mod_stage]]}
    if mod_stage == 'void':
        extra['video'] = 'entity/agoti'
        cn.copy_file(os.path.join(SRC, 'videos', 'agoti.mp4'), os.path.join(VIDEOS, 'entity', 'agoti.mp4'))
    cn.write_json(os.path.join(SHARED, 'stages', stage + '.json'), {
        'directory': '',
        'defaultZoom': zoom,
        'isPixelStage': False,
        'stageUI': 'normal',
        'hide_girlfriend': hide_gf,
        'boyfriend': data['boyfriend'],
        'opponent': data['opponent'],
        'girlfriend': data['girlfriend'],
        'camera_boyfriend': [0, 0],
        'camera_opponent': [0, 0],
        'camera_girlfriend': [0, 0],
        'camera_speed': 1,
        'entity': extra,
    })
    cn.add_to_list(os.path.join(LISTS, 'data', 'stageList.txt'), stage)


def convert_chart(kade, title, stage, player, opponent, gf):
    """Kade (Psych 0.4.2: columnas segun mustHitSection) -> Psych 1.0 (columnas fijas: 0-3 BF, 4-7 rival)."""
    sections = []
    for sec in kade['notes']:
        notes = []
        for n in sec['sectionNotes']:
            hit = sec['mustHitSection'] if n[1] < 4 else not sec['mustHitSection']
            notes.append([n[0], n[1] % 4 + (0 if hit else 4), n[2]])
        new = {'sectionNotes': notes, 'sectionBeats': sec.get('lengthInSteps', 16) / 4,
               'mustHitSection': sec['mustHitSection'], 'altAnim': bool(sec.get('altAnim')), 'gfSection': False}
        if sec.get('changeBPM'):
            new['changeBPM'] = True
            new['bpm'] = sec['bpm']
        sections.append(new)
    return {
        'song': title,
        'notes': sections,
        'events': [],
        'bpm': kade['bpm'],
        'speed': kade['speed'],
        'needsVoices': kade.get('needsVoices', True),
        'offset': 0,
        'stage': stage,
        'player1': player,
        'player2': opponent,
        'gfVersion': gf,
        'format': 'psych_v1_convert',
        # las flechas y los chispazos del mod (ya vienen pintados: sin el color RGB de Psych 1.0)
        'arrowSkin': SKIN,
        'splashSkin': SPLASH,
        'disableNoteRGB': True,
        # la musica de game over del mod (shared/music/gameOver.ogg y gameOverEnd.ogg: no son las de Psych)
        'gameOverLoop': 'entity/gameOver',
        'gameOverEnd': 'entity/gameOverEnd',
    }


def port_song(title, path, stage, player, opponent, gf, audio=True):
    kade = cn.read_json(os.path.join(SRC, 'data', path, path + '-hard.json'))['song']
    chart = convert_chart(kade, title, stage, CHARACTERS[player][0], CHARACTERS[opponent][0], CHARACTERS[gf][0])
    cn.write_json(os.path.join(SHARED, 'data', path, path + '-hard.json'), chart)
    if not audio:
        return
    for audio in ('Inst.ogg', 'Voices.ogg'):
        print(path, audio, cn.convert_audio(os.path.join(SRC, 'songs', path, audio), os.path.join(SONGS, path, audio)))


def main():
    if not os.path.isdir(SRC):
        raise SystemExit(f'No encuentro el mod en {SRC}')
    if _ONLY is not None:  # solo partes sueltas: bf, notes, charts (nada de atlas, escenarios ni audio)
        if 'bf' in _ONLY:
            port_bf()
            port_icons()
        if 'gameover' in _ONLY:
            port_game_over()
        if 'notes' in _ONLY:
            port_arrows()
            port_splashes()
        if 'charts' in _ONLY:
            for title, path, mod_stage, stage, player, opponent, gf in SONG_LIST:
                port_song(title, path, stage, player, opponent, gf, audio=False)
        return
    port_characters()
    port_bf()
    port_icons()
    port_game_over()
    port_arrows()
    port_splashes()
    for title, path, mod_stage, stage, player, opponent, gf in SONG_LIST:
        port_stage(mod_stage, stage, hide_gf=(mod_stage == 'hall'))
        port_song(title, path, stage, player, opponent, gf)
    cn.write_json(os.path.join(SHARED, 'weeks', 'fp_entity.json'), {
        'songs': [[title, 'entity-' + opponent, COLOR] for title, _, _, _, _, opponent, _ in SONG_LIST],
        'weekCharacters': ['', 'bf', 'gf'],
        'weekBackground': 'stage',
        'storyName': 'Entity',
        'weekBefore': '',
        'weekName': 'Entity',
        'startUnlocked': True,
        'difficulties': '',
        'hideStoryMode': True,
        'hideFreeplay': False,
    })
    print('Hecho. Falta registrar fp_entity en weekList.txt y los escenarios en PlayState (lo hace quien compila).')


if __name__ == '__main__':
    main()
