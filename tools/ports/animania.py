"""Dad Battle y Winter Horrorland de ANIMANIA! (KerSive, V-Slice 0.6.x), con el conversor comun vslice.py (27/12/2026).

Uso:  python tools/ports/animania.py            (todo: personajes, escenarios, notas, HUD, sonidos, charts y semana)
      python tools/ports/animania.py charts     (solo los charts y el audio)

El mod es un fork de V-Slice con camara propia (`stageCamera`: el punto de camara de cada personaje, en coordenadas del
escenario), eventos propios (AngleCamera, CinematicBars, AddCameraZoom, ScreenShake, Blank), scripts por cancion y su HUD
"AMTake" para las canciones del juego base. Todo eso lo hacen source/states/stages/AnimaniaStage.hx (lo comun),
AnimaniaDadStage.hx y AnimaniaWinterStage.hx.

Sin GF: en los dos escenarios queda detras del fondo (zIndex -19 y -200) y en los videos del mod no se ve.
Reducciones de textura (nunca por debajo de lo que se ve con el zoom maximo de cada escenario): ver FACTORS.
"""
import json
import os
import random
import re
import shutil
import sys

from PIL import Image, ImageChops, ImageFilter, ImageMath

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/, para mods_root
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # tools/ports
from mods_root import mod_dir  # noqa: E402
import animate_bake as ab  # noqa: E402
import atlas_tools as at  # noqa: E402
import codename as cn  # noqa: E402
import texture_fit as tf  # noqa: E402
import vslice as vs  # noqa: E402

Image.MAX_IMAGE_PIXELS = None

MOD = os.path.join(mod_dir('animania060'), 'assets')
IMG = 'animania'                          # images/animania/...
CHAR_IMG = 'characters/animania'
ASSETS = os.path.join(vs.ROOT, 'assets')
DATA = os.path.join(vs.SHARED, 'data')
WEEK = 'fp_animania'

DAD_BF = 'amtake-bf'
MONSTER = 'amtake-monster'


def src(path):
    return os.path.join(MOD, path.replace('/', os.sep))


def dst_img(rel):
    return os.path.join(vs.SHARED, 'images', rel.replace('/', os.sep))


def copy(path_in_mod, rel_out):
    cn.copy_file(src(path_in_mod), os.path.join(vs.SHARED, rel_out.replace('/', os.sep)))


# ------------------------------------------------------------------ atlas Sparrow
def sparrow_frames(png, xml):
    """[(nombre, imagen sin girar, frameX, frameY, frameWidth, frameHeight)] de un atlas Sparrow."""
    sheet = Image.open(png).convert('RGBA')
    out = []
    for s in tf.read_sparrow(xml):
        x, y, w, h = (int(float(s[k])) for k in ('x', 'y', 'width', 'height'))
        img = sheet.crop((x, y, x + w, y + h))
        if str(s.get('rotated', 'false')) == 'true':
            img = img.transpose(Image.ROTATE_90)   # guardado girado 90 grados a la derecha
        fw = int(float(s.get('frameWidth', img.width)))
        fh = int(float(s.get('frameHeight', img.height)))
        out.append((s['name'], img, int(float(s.get('frameX', 0))), int(float(s.get('frameY', 0))), fw, fh))
    return out


def scaled(frame, factor):
    name, img, fx, fy, fw, fh = frame
    if factor == 1:
        return frame
    size = (max(1, round(img.width * factor)), max(1, round(img.height * factor)))
    img = img.convert('RGBa').resize(size, Image.LANCZOS).convert('RGBA')
    return (name, img, round(fx * factor), round(fy * factor), round(fw * factor), round(fh * factor))


def write_sparrow_atlas(rel, frames):
    """images/<rel>.png y .xml con esos fotogramas (sin giros)."""
    pos, width, height = at.pack([(f[1].width + 2, f[1].height + 2) for f in frames])
    sheet = Image.new('RGBA', (width, height), (0, 0, 0, 0))
    subs = []
    for f, p in zip(frames, pos):
        name, img, fx, fy, fw, fh = f
        sheet.paste(img, (p[0] + 1, p[1] + 1))
        sub = {'name': name, 'x': str(p[0] + 1), 'y': str(p[1] + 1), 'width': str(img.width), 'height': str(img.height),
               'frameX': str(fx), 'frameY': str(fy), 'frameWidth': str(fw), 'frameHeight': str(fh)}
        subs.append(sub)
    png = dst_img(rel + '.png')
    os.makedirs(os.path.dirname(png), exist_ok=True)
    sheet.save(png)
    tf.write_sparrow(dst_img(rel + '.xml'), os.path.basename(png), subs)
    return sheet.size


# ------------------------------------------------------------------ pieles de flechas
NOTE_STYLES = {'amtake': 'amtake_base', 'amtake-xmas': 'amtake_xmas'}
# Psych dibuja notas y flechas al 0.7; el mod, al 0.675
NOTE_SCALE = 0.675 / 0.7
STATIC_NAMES = {'LeftStatic': 'arrowLEFT', 'DownStatic': 'arrowDOWN', 'UpStatic': 'arrowUP', 'RightStatic': 'arrowRIGHT'}
COLORS = ['purple', 'blue', 'green', 'red']


def hold_frames(folder, names):
    """Las colas de V-Slice: 8 columnas (trozo y punta de cada direccion). Psych estira el alto y las dibuja al 0.7, que
    es el ancho que se ve en los videos del mod (unos 47 px), asi que van sin reescalar."""
    sheet = Image.open(src(f'images/ui/notes/{folder}/note-holds.png')).convert('RGBA')
    w = sheet.width // 8
    out = []
    for i, color in enumerate(names):
        for j, kind in enumerate(('hold piece', 'hold end')):
            col = sheet.crop(((i * 2 + j) * w, 0, (i * 2 + j + 1) * w, sheet.height))
            if j:
                col = col.crop((0, 0, w, col.getbbox()[3]))
            out.append((f'{color} {kind}0000', col, 0, 0, col.width, col.height))
    return out


def note_skin(key, folder):
    base = f'images/ui/notes/{folder}/'
    frames = []
    for f in sparrow_frames(src(base + 'notes.png'), src(base + 'notes.xml')):
        frames.append(scaled(f, NOTE_SCALE))
    for f in sparrow_frames(src(base + 'strums.png'), src(base + 'strums.xml')):
        name = f[0]
        for old, new in STATIC_NAMES.items():
            if name.startswith(old):
                name = new + name[len(old):]
        frames.append(scaled((name,) + f[1:], NOTE_SCALE))
    frames += hold_frames(folder, COLORS)
    write_sparrow_atlas(f'{IMG}/notes/{key}', frames)


def splash_skin(key, folder):
    base = f'images/ui/notes/{folder}/noteSplashes'
    cn.copy_file(src(base + '.png'), dst_img(f'{IMG}/notes/{key}-splash.png'))
    cn.copy_xml(src(base + '.xml'), dst_img(f'{IMG}/notes/{key}-splash.xml'), f'{key}-splash')
    anims = {}
    for n in (1, 2):
        for i, color in enumerate(COLORS):
            name = color if n == 1 else f'{color}{n}'
            # offsets: el centro de la chispa (261x271 al 0.9) sobre el centro de la flecha
            anims[name] = {'name': name, 'noteData': i + (n - 1) * 4, 'prefix': f'note splash {color} {n}', 'indices': [],
                           'offsets': [-43, -44], 'fps': [22, 26]}
    cn.write_json(dst_img(f'{IMG}/notes/{key}-splash.json'),
                  {'animations': anims, 'scale': 0.9, 'allowRGB': False, 'allowPixel': False, 'rgb': None})


def notes():
    for key, folder in NOTE_STYLES.items():
        note_skin(key, folder)
        splash_skin(key, folder)
        cn.copy_file(src(f'images/ui/notes/{folder}/strum-holds.png'), dst_img(f'{IMG}/notes/{key}-holds.png'))
        cn.copy_xml(src(f'images/ui/notes/{folder}/strum-holds.xml'), dst_img(f'{IMG}/notes/{key}-holds.xml'), f'{key}-holds')
    # "solotime": sus notas (con los nombres de Psych) y su chispa propia
    base = 'images/ui/notes/solotimenotes/'
    names = {'solotime left note': 'purple', 'solotime down note': 'blue', 'solotime up note': 'green',
             'solotime right note': 'red'}
    frames = []
    for f in sparrow_frames(src(base + 'solotime_NOTES.png'), src(base + 'solotime_NOTES.xml')):
        for old, new in names.items():
            if f[0].startswith(old):
                frames.append((new + f[0][len(old):],) + f[1:])
    frames += hold_frames('amtake_base', COLORS)
    write_sparrow_atlas(f'{IMG}/notes/solotime', frames)
    cn.copy_file(src(base + 'solotime_SPLASHES.png'), dst_img(f'{IMG}/notes/solotime-splash.png'))
    cn.copy_xml(src(base + 'solotime_SPLASHES.xml'), dst_img(f'{IMG}/notes/solotime-splash.xml'), 'solotime-splash')


# ------------------------------------------------------------------ HUD
def icon_sheet(key):
    """(png, xml) Sparrow del icono animado del mod: 'bf', 'monster' o 'dad' (este, horneado de su atlas de Animate)."""
    if key == 'bf':
        return src('images/icons/icon-bf-amtake.png'), src('images/icons/icon-bf-amtake.xml')
    if key == 'monster':
        return src('images/icons/extra/monster-boss.png'), src('images/icons/extra/monster-boss.xml')
    return dst_img(f'{IMG}/icons/dad.png'), dst_img(f'{IMG}/icons/dad.xml')


def blur_filtered(lib):
    """El horneador no dibuja filtros. El unico del icono es un desenfoque ("BLF") sobre el brillo rojo de "predeath":
    se quita el filtro, se desenfocan las piezas de ese simbolo (con margen) y su matriz se corre lo que mide el margen."""
    elements = [e for tl in lib.symbols.values() for layer in tl['L'] for fr in layer['FR'] for e in fr['E']]
    filtered = {e['SI']['SN']: e['SI'].pop('F') for e in elements if 'SI' in e and e['SI'].get('F')}
    for symbol, filters in filtered.items():
        radius = filters[0].get('BLX', 0) / 2.0
        pad = int(radius * 2) + 1
        for layer in lib.symbols[symbol]['L']:
            for fr in layer['FR']:
                for e in fr['E']:
                    if 'ASI' not in e:
                        raise SystemExit(f'{symbol}: filtro sobre un simbolo compuesto (falta portarlo)')
                    node = e['ASI']
                    name = node['N'] + '~blur'
                    if name not in lib.sprites:
                        piece = lib.sprites[node['N']]
                        canvas = Image.new('RGBA', (piece.width + pad * 2, piece.height + pad * 2), (0, 0, 0, 0))
                        canvas.paste(piece, (pad, pad))
                        lib.sprites[name] = canvas.convert('RGBa').filter(ImageFilter.GaussianBlur(radius)).convert('RGBA')
                    node['N'] = name
                    m = node['M3D'] if 'M3D' in node else node['MX']
                    if len(m) == 16:
                        m[12] -= (m[0] + m[4]) * pad
                        m[13] -= (m[1] + m[5]) * pad
                    else:
                        m[4] -= (m[0] + m[2]) * pad
                        m[5] -= (m[1] + m[3]) * pad


def bake_dad_icon():
    lib = ab.Library(src('images/icons/beast-dearest'))
    blur_filtered(lib)
    info = vs.animate_info(src('images/icons/beast-dearest'))
    symbol = info['symbol']
    total = sum(d for _, d in info['labels'].values())
    b = lib.bounds(symbol)
    x0, y0 = int(b[0]) - 1, int(b[1]) - 1
    cw, ch = int(b[2]) - x0 + 2, int(b[3]) - y0 + 2
    frames = []
    for label, (start, dur) in sorted(info['labels'].items(), key=lambda kv: kv[1][0]):
        for n in range(dur):
            drawn = lib.render(symbol, start + n, 1.0)
            canvas = Image.new('RGBA', (cw, ch), (0, 0, 0, 0))
            if drawn is not None:
                img, x, y = drawn
                canvas.alpha_composite(img, (max(0, int(round(x)) - x0), max(0, int(round(y)) - y0)))
            box = canvas.getbbox() or (0, 0, 1, 1)
            frames.append((f'{label}{n:04d}', canvas.crop(box), -box[0], -box[1], cw, ch))
    write_sparrow_atlas(f'{IMG}/icons/dad', frames)
    return total


def static_icon(key, out, flip=False):
    """icons/icon-<out>.png de Psych (normal y perdiendo, 150x150) para Freeplay, pausa y resultados."""
    png, xml = icon_sheet(key)
    frames = {f[0]: f for f in sparrow_frames(png, xml)}
    canvas = Image.new('RGBA', (300, 150), (0, 0, 0, 0))
    for i, label in enumerate(('basic', 'lose')):
        name = next(n for n in sorted(frames) if re.sub(r'\d+$', '', n) == label)
        _, img, fx, fy, fw, fh = frames[name]
        full = Image.new('RGBA', (fw, fh), (0, 0, 0, 0))
        full.alpha_composite(img, (max(0, -fx), max(0, -fy)))
        full = full.crop(full.getbbox())
        k = min(1.0, 148.0 / max(full.size))
        full = full.resize((max(1, round(full.width * k)), max(1, round(full.height * k))), Image.LANCZOS)
        if flip:
            full = full.transpose(Image.FLIP_LEFT_RIGHT)
        canvas.alpha_composite(full, (i * 150 + (150 - full.width) // 2, (150 - full.height) // 2))
    canvas.save(os.path.join(vs.SHARED, 'images', 'icons', f'icon-{out}.png'))


def hud():
    for name, out in (('GAMEPLAY_UI_ASSETS.png', 'ratings.png'), ('GAMEPLAY_UI_ASSETS.xml', 'ratings.xml')):
        p = src('shared/images/ui/ratings/' + name)
        if name.endswith('.xml'):
            cn.copy_xml(p, dst_img(f'{IMG}/hud/{out}'), 'ratings')
        else:
            cn.copy_file(p, dst_img(f'{IMG}/hud/{out}'))
    copy('shared/images/ui/healthbar/HEALTHBAR.png', f'images/{IMG}/hud/healthbar.png')
    copy('shared/images/ui/healthbar/WHITEBAR.png', f'images/{IMG}/hud/whitebar.png')  # el degradado rojo de Dad Battle
    # el relleno, ya colocado dentro del marco (su basicOffset 24, 5): la barra de Psych no desplaza sus dos mitades
    frame = Image.open(src('shared/images/ui/healthbar/HEALTHBAR.png'))
    fill = Image.new('RGBA', frame.size, (0, 0, 0, 0))
    fill.paste(Image.open(src('shared/images/ui/healthbar/WHITEBAR.png')).convert('RGBA'), (24, 5))
    fill.save(dst_img(f'{IMG}/hud/healthfill.png'))
    for key, out in (('bf', 'bf'), ('monster', 'monster')):
        png, xml = icon_sheet(key)
        cn.copy_file(png, dst_img(f'{IMG}/icons/{out}.png'))
        cn.copy_xml(xml, dst_img(f'{IMG}/icons/{out}.xml'), out)
    bake_dad_icon()
    static_icon('dad', 'amtake-dad')
    static_icon('monster', 'amtake-monster')
    static_icon('bf', 'amtake-bf')


# ------------------------------------------------------------------ personajes
def shrink_animate(rel, factor):
    """Reduce en su sitio un atlas de Animate ya copiado (con las matrices compensadas: en pantalla no cambia)."""
    folder = dst_img(rel)
    info = at.fit_animate(folder, folder, factor)
    print('  ' + at.describe(rel, info))


def edit_character(name, **changes):
    path = os.path.join(vs.SHARED, 'characters', name + '.json')
    data = cn.read_json(path)
    data.update(changes)
    cn.write_json(path, data)
    return data


def bf_dead_classic():
    """El game over de BF (Dad Battle): sus tres animaciones son un Sparrow dentro de un multianimateatlas."""
    char = vs.read_json(src('data/characters/bf.json'))
    base = vs.read_json(os.path.join(vs.SHARED, 'characters', DAD_BF + '.json'))
    png, xml = src('shared/images/characters/amtake/bf/bf-classic-dead.png'), src(
        'shared/images/characters/amtake/bf/bf-classic-dead.xml')
    cn.copy_file(png, dst_img(f'{CHAR_IMG}/bf-classic-dead.png'))
    cn.copy_xml(xml, dst_img(f'{CHAR_IMG}/bf-classic-dead.xml'), 'bf-classic-dead')
    anims = []
    for a in char['animations']:
        if a['name'] in ('firstDeath', 'deathLoop', 'deathConfirm'):
            anims.append({'anim': a['name'], 'name': a['prefix'], 'fps': a.get('frameRate', 24),
                          'loop': a.get('looped', False), 'indices': [], 'offsets': a['offsets']})
    base.update({'animations': anims, 'image': f'{CHAR_IMG}/bf-classic-dead'})
    base.pop('extra_atlases', None)
    cn.write_json(os.path.join(vs.SHARED, 'characters', DAD_BF + '-dead.json'), base)
    cn.add_to_list(os.path.join(vs.LISTS, 'data', 'characterList.txt'), DAD_BF + '-dead')


def characters():
    vs.convert_character(MOD, 'dad-beast', 'amtake-dad', CHAR_IMG, icon='amtake-dad')
    vs.convert_character(MOD, 'bf', DAD_BF, CHAR_IMG, is_player=True, icon='amtake-bf')
    bf_dead_classic()
    live = [a['name'] for a in vs.read_json(src('data/characters/bf-christmas.json'))['animations']
            if 'death' not in a['name'].lower()]
    vs.convert_character(MOD, 'bf-christmas', 'amtake-bf-xmas', CHAR_IMG, anims=live, is_player=True, icon='amtake-bf')
    shrink_animate(f'{CHAR_IMG}/bf-xmas', 0.75)
    # su game over: contra el monstruo, el mod usa siempre la version "-wh" (modules/BfWHGameOver.hx)
    dead = ['firstDeath-wh', 'deathLoop-wh', 'deathConfirm-wh', 'deathConfirm-wh-loop']
    vs.convert_character(MOD, 'bf-christmas', 'amtake-bf-xmas-dead', CHAR_IMG, anims=dead, is_player=True,
                         icon='amtake-bf', rename={'firstDeath-wh': 'firstDeath', 'deathLoop-wh': 'deathLoop',
                                                   'deathConfirm-wh': 'deathConfirm',
                                                   'deathConfirm-wh-loop': 'deathConfirm-loop'})
    data = cn.read_json(os.path.join(vs.SHARED, 'characters', 'amtake-bf-xmas-dead.json'))
    image = data['animations'][0]['atlas']
    for a in data['animations']:
        a.pop('atlas', None)
    data['image'] = image
    data.pop('extra_atlases', None)
    # el punto de camara de la muerte, medido en el juego (BF cae en la olla del monstruo y tiene que verse entero): los
    # numeros del mod (death.cameraOffsets y modules/BfWHGameOver.hx) van con el punto medio de V-Slice, que aqui es otro
    data['camera_position'] = [655, 330]
    cn.write_json(os.path.join(vs.SHARED, 'characters', 'amtake-bf-xmas-dead.json'), data)
    shrink_animate(image, 0.55)   # solo se ve con el zoom de la muerte (0.4 x 1.1 x 1.15)
    vs.convert_character(MOD, 'monster-plant', MONSTER, CHAR_IMG, icon='amtake-monster',
                         rename={'danceLeft': 'danceLeft-alt', 'danceRight': 'danceRight-alt'})
    shrink_animate(f'{CHAR_IMG}/monster-plant', 0.75)
    edit_character('amtake-dad', healthbar_colors=[255, 0, 0])
    edit_character(MONSTER, healthbar_colors=[255, 0, 0])


# ------------------------------------------------------------------ escenarios
ALLEY = 'stages/serviceEnterance/'
MALL = 'stages/xMassCityMallNasty/'
# nombre de la imagen -> reduccion (los degradados borrosos, a 1/4)
ALLEY_IMAGES = {'skybox': 0.7, 'bg_mist': 0.5, 'bg': 0.8, 'vending_machine_lights': 1.0,
                'fg_mist': 0.5, 'bottom_overlay': 0.5, 'red_stuff': 0.25, 'mistMid': 0.5, 'mistBack': 0.5}
ALLEY_ATLASES = {'pillar': 0.8, 'fg boxes': 0.9, 'rain spritemap': 0.75}
MALL_IMAGES = {'ha': 0.75, 'fog1': 0.25, 'horrorlight': 0.25, 'darklight': 0.25}
MALL_ATLASES = {'ceiling': 0.75, 'TV': 0.75, 'bg creeps': 0.75, 'intro-cutscene': 1.0}


def stage_images():
    for folder, images, atlases, out in ((ALLEY, ALLEY_IMAGES, ALLEY_ATLASES, f'{IMG}/alley'),
                                         (MALL, MALL_IMAGES, MALL_ATLASES, f'{IMG}/mall')):
        for name, factor in images.items():
            png = src(f'shared/images/{folder}{name}.png')
            if factor < 1:
                tf.fit_image(png, dst_img(f'{out}/{name}.png'), factor)
            else:
                cn.copy_file(png, dst_img(f'{out}/{name}.png'))
        for name, factor in atlases.items():
            vs.copy_animate(src(f'shared/images/{folder}{name}'), dst_img(f'{out}/{name}'))
            if factor < 1:
                shrink_animate(f'{out}/{name}', factor)
    for name in ('tentacles', 'skull'):
        folder = f'shared/images/{MALL}'
        factor = 0.75 if name == 'tentacles' else 1
        if factor < 1:
            tf.fit_sparrow(src(folder + name + '.png'), src(folder + name + '.xml'), dst_img(f'{IMG}/mall/{name}.png'),
                           dst_img(f'{IMG}/mall/{name}.xml'), factor)
        else:
            cn.copy_file(src(folder + name + '.png'), dst_img(f'{IMG}/mall/{name}.png'))
            cn.copy_xml(src(folder + name + '.xml'), dst_img(f'{IMG}/mall/{name}.xml'), name)
    alley_fix()
    tv_noise()


def tv_noise():
    """La nieve de las dos teles del centro comercial. En el atlas, el cristal morado mezcla en "overlay" sobre la nieve y FlxAnimate no sabe
    hacerlo: lo pintaba opaco y la tapaba. Aqui se deja ya mezclado en los cuatro dibujos de la nieve. Repetirlo no hace nada."""
    folder = dst_img(f'{IMG}/mall/TV')
    data = cn.read_json(os.path.join(folder, 'Animation.json'))
    layers = data['AN']['TL']['L']

    def cel(lay, i):
        frame = next(f for f in lay['FR'] if f['I'] <= i < f['I'] + f['DU'])
        return frame['E'][0]['SI'] if frame['E'] else None

    glass = next(l for l in layers if (cel(l, 0) or {}).get('B') == 11 or (cel(l, 4) or {}).get('SN') == 'Pediki/tv glow')
    if cel(glass, 0) is None:
        return
    noise = next(l for l in layers if (cel(l, 0) or {}).get('SN') == 'Pediki/noise')
    over = next(l for l in layers if (cel(l, 0) or {}).get('SN') == '_bta_asi_6')
    symbols = {x['SN']: x['TL']['L'][0]['FR'] for x in data['SD']['S']}
    sheet_path = os.path.join(folder, 'spritemap1.png')
    sheet = Image.open(sheet_path).convert('RGBA')
    boxes = {x['SPRITE']['name']: (x['SPRITE']['x'], x['SPRITE']['y'], x['SPRITE']['x'] + x['SPRITE']['w'], x['SPRITE']['y'] + x['SPRITE']['h'])
             for x in cn.read_json(os.path.join(folder, 'spritemap1.json'))['ATLAS']['SPRITES']}

    def piece(si, frame, base, size, unit):
        """El dibujo de un simbolo, colocado en el lienzo de la nieve."""
        asi = symbols[si['SN']][frame]['E'][0]['ASI']
        x, y = si['M3D'][12] + asi['M3D'][12] - base[0], si['M3D'][13] + asi['M3D'][13] - base[1]
        out = Image.new('RGBA', size)
        out.paste(sheet.crop(boxes[asi['N']]), (round(x / unit), round(y / unit)))
        return out

    glow = cel(glass, 0)
    for i in range(4):
        si = cel(noise, i)
        asi = symbols['Pediki/noise'][i]['E'][0]['ASI']
        base, unit = si['M3D'][12:14], asi['M3D'][0]
        img = sheet.crop(boxes[asi['N']])
        alpha = img.getchannel('A')
        top = piece(cel(over, i), 0, base, img.size, unit)
        mask = top.getchannel('A').point(lambda v, a=cel(over, i)['C']['AM']: round(v * a))
        rgb = Image.composite(top.convert('RGB'), img.convert('RGB'), mask)
        tint = piece(glow, 0, base, img.size, unit)
        rgb = Image.composite(ImageChops.overlay(rgb, tint.convert('RGB')), rgb, tint.getchannel('A'))
        sheet.paste(Image.merge('RGBA', (*rgb.split(), alpha)), boxes[asi['N']][:2])
    sheet.save(sheet_path, optimize=True)
    for lay in (glass, over):
        lay['FR'] = [{'I': 0, 'DU': 4, 'E': []}] + [f for f in lay['FR'] if f['I'] >= 4]
    write_compact(os.path.join(folder, 'Animation.json'), data)
    print('  teles: nieve horneada')


def animate_blur(img, size, passes):
    """El desenfoque de Animate: una caja de `size` pixeles, `passes` veces. `img`: RGB o RGBA ya multiplicado por su alfa."""
    for _ in range(passes):
        img = img.filter(ImageFilter.BoxBlur(max(0, (size - 1) / 2)))
    return img


CITY_SCALE = 0.5                          # va muy desenfocada: con la mitad sobra
CITY_CORNER = (-1160, -460)               # la esquina del dibujo, en coordenadas de su simbolo
CITY_SIZE = (4860, 2280)
GLOW_CORNER, GLOW_SIZE = (900, -320), (900, 760)


def city_far():
    """La ciudad del callejon, a dos imagenes: su atlas son dibujos con filtros de desenfoque, que FlxAnimate no pinta.
    city_far.png (lo normal) y city_glow.png (el resplandor de las letras NG, que suma luz). AnimaniaDadStage las coloca."""
    folder = src(f'shared/images/{ALLEY}city far')
    data = vs.read_json(os.path.join(folder, 'Animation.json'))
    sheet = Image.open(os.path.join(folder, 'spritemap1.png')).convert('RGBA')
    pieces = {}
    for s in vs.read_json(os.path.join(folder, 'spritemap1.json'))['ATLAS']['SPRITES']:
        s = s['SPRITE']
        img = sheet.crop((s['x'], s['y'], s['x'] + s['w'], s['y'] + s['h']))
        pieces[s['name']] = img.transpose(Image.ROTATE_90) if s.get('rotated') else img
    symbols = {}
    for s in data['SD']['S']:
        asi = s['TL']['L'][0]['FR'][0]['E'][0]['ASI']
        symbols[s['SN']] = (pieces[asi['N']], asi['MX'])

    def layer(si, corner, size):
        """Una pieza colocada en el lienzo y desenfocada, con el color ya multiplicado por el alfa."""
        img, inner = symbols[si['SN']]
        m = si['MX']
        k = m[0] * inner[0] * CITY_SCALE
        img = img.resize((max(1, round(img.width * k)), max(1, round(img.height * k))), Image.LANCZOS)
        x = (m[4] + m[0] * inner[4] - corner[0]) * CITY_SCALE
        y = (m[5] + m[0] * inner[5] - corner[1]) * CITY_SCALE
        alpha = img.getchannel('A')
        flat = Image.composite(img.convert('RGB'), Image.new('RGB', img.size), alpha)
        canvas = Image.new('RGBA', (round(size[0] * CITY_SCALE), round(size[1] * CITY_SCALE)), (0, 0, 0, 0))
        canvas.paste(Image.merge('RGBA', (*flat.split(), alpha)), (round(x), round(y)))
        for f in si.get('F', []):
            canvas = animate_blur(canvas, f['BLX'] * CITY_SCALE, f['Q'])
        a = si.get('C', {}).get('AM', 1)
        return canvas if a == 1 else canvas.point(lambda v: round(v * a))

    normal = Image.new('RGBA', (round(CITY_SIZE[0] * CITY_SCALE), round(CITY_SIZE[1] * CITY_SCALE)), (0, 0, 0, 0))
    glow = Image.new('RGB', (round(GLOW_SIZE[0] * CITY_SCALE), round(GLOW_SIZE[1] * CITY_SCALE)))
    for lay in reversed(data['AN']['TL']['L']):          # la primera capa de la lista es la de delante
        for e in lay['FR'][0]['E']:
            si = e['SI']
            if si.get('B') == 0:                          # sumar
                glow = ImageChops.add(glow, layer(si, GLOW_CORNER, GLOW_SIZE).convert('RGB'))
                continue
            img = layer(si, CITY_CORNER, CITY_SIZE)
            keep = ImageChops.invert(img.getchannel('A'))
            normal = ImageChops.add(img, ImageChops.multiply(normal, Image.merge('RGBA', (keep,) * 4)))
    # de color multiplicado por el alfa al normal, sin perder los bordes
    r, g, b, a = normal.split()
    out = Image.merge('RGBA', [ImageMath.lambda_eval(lambda v: v['convert'](v['min'](v['c'] * 255 / v['max'](v['a'], 1), 255), 'L'), c=c, a=a)
                               for c in (r, g, b)] + [a])
    out.save(dst_img(f'{IMG}/alley/city_far.png'), optimize=True)
    glow.save(dst_img(f'{IMG}/alley/city_glow.png'), optimize=True)
    print('  city_far', out.size, 'city_glow', glow.size)


def write_compact(path, data):
    """En una linea, como salen de Animate (con sangrias, un atlas son miles de lineas)."""
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write(json.dumps(data, ensure_ascii=False, separators=(',', ':')))


def alley_fix():
    """Lo que el callejon del mod no pinta tal como esta en sus atlas (visto en su video, 28/12/2026)."""
    city_far()
    # las dos luces de la farola mezclan en "overlay" sobre un fondo casi negro: en el mod no se ven
    path = dst_img(f'{IMG}/alley/pillar/Animation.json')
    data = cn.read_json(path)
    layers = data['AN']['TL']['L']
    data['AN']['TL']['L'] = [l for l in layers if l['FR'][0]['E'][0].get('SI', {}).get('SN') not in ('pillar light', 'light circle')]
    write_compact(path, data)
    # las salpicaduras, cada una por su cuadro (su script pone firstFrame al azar en las capas de "rain particle")
    dice = random.Random(6)
    for name in ('rain spritemap', 'fg boxes'):
        path = dst_img(f'{IMG}/alley/{name}/Animation.json')
        data = cn.read_json(path)
        for lay in data['AN']['TL']['L']:
            for fr in lay['FR']:
                for e in fr['E']:
                    if e.get('SI', {}).get('SN') == 'rain particle':
                        e['SI']['FF'] = dice.randint(0, 8)
        write_compact(path, data)


def stages():
    # las props de atlas de Animate, las de zoomFactor y las que mueven los scripts las pone el escenario en Haxe
    data = vs.read_json(src('data/stages/serviceEnterance.json'))
    cam = {k: c['stageCamera'] for k, c in data['characters'].items() if 'stageCamera' in c}  # GF tambien: hay eventos que la miran
    vs.convert_stage(MOD, 'serviceEnterance', 'animania-alley', f'{IMG}/alley', hide_gf=True,
                     skip=['skybox', 'skyboxCity', 'bulbb', 'holygrad', 'fgBoxes', 'rain', 'fgOverlay'],
                     factors={'bgMist1': 0.5, 'stageBG': 0.8, 'fgMist': 0.5, 'fgRedOverlay': 0.25},
                     extra={'camera': cam, 'cameraPoints': data['cameraPoints']})
    data = vs.read_json(src('data/stages/xMasCityMallNastyAmTake.json'))
    cam = {k: c['stageCamera'] for k, c in data['characters'].items() if 'stageCamera' in c}  # GF tambien: hay eventos que la miran
    factors = {p['name']: 0.75 for p in data['props']}
    factors.update({'blend1': 0.25, 'blend2': 0.25, 'horrorlight': 0.25, 'darkLight': 0.25, 'snowfgrad': 0.25,
                    'snowman': 1.0})
    vs.convert_stage(MOD, 'xMasCityMallNastyAmTake', 'animania-mall', f'{IMG}/mall', hide_gf=True,
                     skip=['ceiling', 'tentacleLeft', 'tentacleRight', 'blend1'], factors=factors,
                     extra={'camera': cam, 'ratingsOffset': data.get('ratingsOffset', [0, 0])})


# ------------------------------------------------------------------ sonidos y video
def sounds():
    out = f'sounds/{IMG}/'
    for name in ('attack', 'bfhit', 'cowbell', 'dodge', 'failed', 'parry', 'success'):
        copy(f'sounds/mechanics/{name}.ogg', out + name + '.ogg')
    copy('sounds/mechanics/tentacle 1.ogg', out + 'tentacle1.ogg')
    copy('sounds/mechanics/tentacle 2.ogg', out + 'tentacle2.ogg')
    for name in ('car', 'carAmbience', 'rainAmbience'):
        copy(f'sounds/gameplay/stages/serviceEnterance/{name}.ogg', out + name + '.ogg')
    copy('sounds/songs/lemon-intro.ogg', out + 'lemon-intro.ogg')
    for suffix in ('', '-xmas-wh'):
        copy(f'shared/sounds/gameplay/gameover/fnf_loss_sfx{suffix}.ogg', out + f'loss{suffix}.ogg')
        copy(f'shared/music/gameplay/gameover/gameOver{suffix}.ogg', f'music/{IMG}/gameOver{suffix}.ogg')
        copy(f'shared/music/gameplay/gameover/gameOverEnd{suffix}.ogg', f'music/{IMG}/gameOverEnd{suffix}.ogg')
    dst = os.path.join(ASSETS, 'videos', IMG)
    os.makedirs(dst, exist_ok=True)
    cn.copy_file(src('videos/DADBATTLE_SOLOTIME_CUTSCENE.mp4'), os.path.join(dst, 'dadbattle-solo.mp4'))
    mech = 'mechanincs'
    for name in ('FIGHTING_UI', 'fighting_splash', 'beat-dot', 'beat-stripe', 'ratings'):
        for ext in ('.png', '.xml'):
            try:
                p = vs.find_asset(MOD, f'{mech}/{name}', ext)
            except SystemExit:
                continue
            out_path = dst_img(f'{IMG}/mech/{name}{ext}')
            if ext == '.xml':
                cn.copy_xml(p, out_path, name)
            else:
                cn.copy_file(p, out_path)


# ------------------------------------------------------------------ letra (subtitulos del monstruo)
def srt_time(t):
    h, m, rest = t.split(':')
    s, ms = rest.split(',')
    return int(h) * 3600000 + int(m) * 60000 + int(s) * 1000 + int(ms)


def subtitle_font():
    """La letra de los subtitulos (Ruthless Sketch), que el mod lleva dentro de su exe: se busca por su nombre y se copia (el exe no se abre)."""
    exe = open(src('../Animania.exe'), 'rb').read()
    start = exe.find(b'\x00\x01\x00\x00')
    while start >= 0:
        count = int.from_bytes(exe[start + 4:start + 6], 'big')
        rows = [exe[start + 12 + 16 * i:start + 28 + 16 * i] for i in range(count)] if 8 <= count <= 30 else []
        tables = {r[:4]: (int.from_bytes(r[8:12], 'big'), int.from_bytes(r[12:16], 'big')) for r in rows}
        if b'name' in tables and b'cmap' in tables:
            at, size = tables[b'name']
            if 'Ruthless Sketch'.encode('utf-16-be') in exe[start + at:start + at + size]:
                data = exe[start:start + max(a + b for a, b in tables.values())]
                with open(os.path.join(os.path.dirname(os.path.dirname(vs.SHARED)), 'fonts', 'ruthless.ttf'), 'wb') as f:
                    f.write(data)
                return len(data)
        start = exe.find(b'\x00\x01\x00\x00', start + 4)
    raise SystemExit('No esta la letra de los subtitulos en el exe del mod')


def lyrics():
    """[{start, end, parts: [[texto, color o '', tamano o 0]]}] de subtitles/song-lyrics.srt."""
    text = open(src('data/songs/winter-horrorland/subtitles/song-lyrics.srt'), encoding='utf-8-sig').read()
    out = []
    for block in re.split(r'\n\s*\n', text.replace('\r', '')):
        rows = [r for r in block.split('\n') if r.strip() != '']
        if len(rows) < 3 or '-->' not in rows[1]:
            continue
        a, b = [srt_time(x.strip()) for x in rows[1].split('-->')]
        body = '\n'.join(rows[2:])
        parts, stack = [], [('', 0)]  # las etiquetas <font> van anidadas: manda la de dentro
        for tok in re.split(r'(<font[^>]*>|</font>)', body):
            if tok.startswith('<font'):
                color = re.search(r'color="(#[0-9a-fA-F]{6})"', tok)
                size = re.search(r'size\s*=\s*"(\d+)"', tok)
                stack.append((color.group(1) if color else stack[-1][0], int(size.group(1)) if size else stack[-1][1]))
            elif tok == '</font>':
                if len(stack) > 1:
                    stack.pop()
            elif tok:
                parts.append([tok, stack[-1][0], stack[-1][1]])
        out.append({'start': a, 'end': b, 'parts': parts})
    cn.write_json(os.path.join(DATA, 'winter-horrorland', 'lyrics.json'), out)
    return len(out)


# ------------------------------------------------------------------ charts
KINDS = {'mom': 'Alt Animation', 'noAnimation': 'No Animation', 'solotime': 'solotime', 'fresh': 'fresh',
         'blush': 'blush', 'cheer': 'cheer'}
SONGS = {
    'dad-battle': {'mod': 'dadbattle', 'title': 'Dad Battle', 'player': DAD_BF, 'opponent': 'amtake-dad',
                   'stage': 'animania-alley', 'skin': 'amtake', 'voices': ('bf', 'dad'), 'dead': DAD_BF + '-dead'},
    'winter-horrorland': {'mod': 'winter-horrorland', 'title': 'Winter Horrorland', 'player': 'amtake-bf-xmas',
                          'opponent': MONSTER, 'stage': 'animania-mall', 'skin': 'amtake-xmas',
                          'voices': ('animania-bf-christmas', 'monster-christmas'), 'dead': 'amtake-bf-xmas-dead'},
}


def song(key):
    c = SONGS[key]
    inst = cn.probe(src(f'songs/{c["mod"]}/Inst.ogg'))['duration'] * 1000
    extra = {'gameOverChar': c['dead'], 'arrowSkin': f'{IMG}/notes/{c["skin"]}',
             'splashSkin': f'{IMG}/notes/{c["skin"]}-splash', 'disableNoteRGB': True}
    chart, unknown = vs.convert_chart(MOD, c['mod'], title=c['title'], player=c['player'], opponent=c['opponent'],
                                      gf='gf', stage=c['stage'], note_kinds=KINDS, inst_ms=inst, extra=extra)
    vs.write_chart(key, chart)
    audio = vs.copy_audio(MOD, c['mod'], key, player_voice=c['voices'][0], opponent_voice=c['voices'][1])
    notes_n = sum(len(s['sectionNotes']) for s in chart['notes'])
    print(f"{c['title']}: {notes_n} notas, {sum(len(e[1]) for e in chart['events'])} eventos, {chart['bpm']} BPM,"
          f" velocidad {chart['speed']}; tipos sin convertir: {unknown}; audio: {sorted(audio)}")


def main():
    only_charts = sys.argv[1:] == ['charts']
    if not only_charts:
        notes()
        hud()
        characters()
        stage_images()
        stages()
        sounds()
        print('letra:', lyrics(), 'lineas;', subtitle_font(), 'bytes de fuente')
    for k in SONGS:
        song(k)
    vs.write_week(WEEK, 'Animania!', [('Dad Battle', 'amtake-dad', [175, 102, 206]),
                                      ('Winter Horrorland', 'amtake-monster', [210, 87, 167])])
    print('Hecho. Falta registrar', WEEK, 'en weekList.txt y los escenarios en PlayState.')


if __name__ == '__main__':
    main()
