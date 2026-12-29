"""Conversor comun V-Slice (Funkin' 0.5-0.9) -> Psych 1.0 (18/12/2026). Lo usan los ports de mods de V-Slice
(whitty.py, vamp.py, mid_fight_masses.py, hex.py...). Fiel: lo que el conversor de `VSlice.hx` aplana o pierde se
guarda como eventos y lo hace `source/states/stages/VSliceStage.hx`.

Charts (`convert_chart`):
  - Notas: el carril `d` de V-Slice ya es el de Psych 1.0 (0-3 jugador, 4-7 rival); la duracion `l` en ms tambien. El
    tipo `k` pasa por `note_kinds` (por defecto 'alt' -> "Alt Animation", 'noanim' -> "No Animation"); los demas tipos
    se quedan con su nombre (el escenario de la cancion los trata) o fallan si `strict_kinds`.
  - `timeChanges`: secciones de n pulsos (n/d del compas, en negras de Psych) con `changeBPM` donde cambia el tempo. Un
    pulso de V-Slice dura 60/bpm * 4/d s.
  - Eventos: `['VS <nombre>', JSON de sus valores, '']` (FocusCamera, ZoomCamera, SetCameraBop, PlayAnimation,
    ScrollSpeed y los propios del mod). `mustHitSection` sale del ultimo FocusCamera a BF o al rival (solo para el
    editor: la camara la mueven los eventos).
Personajes (`convert_character`): sparrow, multisparrow, animateatlas y multianimateatlas.
  - Posicion: en V-Slice la posicion del escenario es el centro de abajo del personaje (`characterOrigin` = ancho/2,
    alto del primer fotograma; en un atlas de Animate, de los limites de toda su linea de tiempo, que V-Slice 0.8 pone
    en x,y). `offsets` del personaje (globales) y de cada animacion se multiplican por la escala, como en V-Slice. Aqui:
    `position` = -origen + global y los offsets de animacion incluyen el del atlas (para los de Animate, la esquina de
    sus limites, porque flxanimate pone el (0,0) del simbolo en x,y).
  - Animaciones de un atlas de Animate: por etiqueta de fotograma de la linea de tiempo principal (V-Slice) ->
    indices del simbolo principal (Psych). Las de otros atlas (multianimateatlas) llevan `atlas`: el motor carga un
    FlxAnimate por atlas y cambia al de la animacion (Character.hx, 18/12/2026).
  - Las animaciones "-hold" de V-Slice 0.8 (bucle al acabar la animacion) pasan a "-loop", que Psych ya hace igual.
  - `camera_position` = punto de camara de V-Slice respecto a la posicion del escenario (centro del personaje +
    `cameraOffsets`); el de la posicion del escenario va en el JSON del escenario (`camera_boyfriend`...).
Escenarios (`convert_stage`): posiciones de los personajes, zoom y los props (imagen, color, animaciones, scroll,
zIndex, alpha, blend, danceEvery) en `vslice.props` del JSON del escenario; las imagenes se copian (o se reducen a lo
que se ven con `factors`).
"""
import json
import os
import shutil
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # tools/ports
import codename as cn  # noqa: E402
import texture_fit as tf  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SHARED = os.path.join(ROOT, 'assets', 'base_game', 'shared')
SONGS = os.path.join(ROOT, 'assets', 'base_game', 'songs')
LISTS = os.path.join(ROOT, 'assets', 'shared')

DEFAULT_KINDS = {'alt': 'Alt Animation', 'noanim': 'No Animation'}
# blend de un prop de V-Slice -> modo del filtro vslice-overlay (0 overlay, 1 hue, 2 color)
OVERLAY_MODES = {'overlay': 0, 'hue': 1, 'color': 2}


# ------------------------------------------------------------------ rutas del mod
def asset_dirs(mod):
    """Carpetas donde V-Slice busca 'images/...' (biblioteca shared, la de la raiz y las demas)."""
    out = [os.path.join(mod, 'shared', 'images'), os.path.join(mod, 'images')]
    for name in sorted(os.listdir(mod)):
        d = os.path.join(mod, name, 'images')
        if os.path.isdir(d) and d not in out:
            out.append(d)
    return out


def find_asset(mod, path, ext):
    """Ruta de un asset de V-Slice ('shared:characters/bf' o 'whitty/whittyBack') con extension `ext` ('' = carpeta)."""
    lib = None
    if ':' in path:
        lib, path = path.split(':', 1)
    dirs = asset_dirs(mod)
    if lib:
        dirs = [os.path.join(mod, lib, 'images')] + dirs
    for d in dirs:
        p = os.path.join(d, path + ext)
        if (os.path.isdir(p) if ext == '' else os.path.isfile(p)):
            return p
    raise SystemExit(f'No encuentro {path}{ext} en {mod}')


def read_json(path):
    with open(path, encoding='utf-8-sig') as f:
        return json.load(f)


# ------------------------------------------------------------------ atlas de Animate
def _mat(e):
    if 'MX' in e:
        m = e['MX']
        return (m[0], m[1], m[2], m[3], m[4], m[5])
    m = e['M3D']
    if isinstance(m, dict):
        m = [m[k] for k in ('m00', 'm01', 'm02', 'm03', 'm10', 'm11', 'm12', 'm13', 'm20', 'm21', 'm22', 'm23',
                            'm30', 'm31', 'm32', 'm33')]
    return (m[0], m[1], m[4], m[5], m[12], m[13])


def _mul(p, c):
    a, b, cc, d, tx, ty = p
    a2, b2, c2, d2, tx2, ty2 = c
    return (a * a2 + cc * b2, b * a2 + d * b2, a * c2 + cc * d2, b * c2 + d * d2, a * tx2 + cc * ty2 + tx,
            b * tx2 + d * ty2 + ty)


def _tl_len(tl):
    return max((fr['I'] + fr['DU'] for L in tl['L'] for fr in L['FR']), default=1)


def _bounds(syms, sprites, tl, f, m, acc):
    for L in reversed(tl['L']):
        for fr in L['FR']:
            if not (fr['I'] <= f < fr['I'] + fr['DU']):
                continue
            local = f - fr['I']
            for e in fr['E']:
                if 'ASI' in e:
                    s = e['ASI']
                    w, h = sprites[s['N']]
                    mm = _mul(m, _mat(s))
                    for x, y in ((0, 0), (w, 0), (0, h), (w, h)):
                        X = mm[0] * x + mm[2] * y + mm[4]
                        Y = mm[1] * x + mm[3] * y + mm[5]
                        acc[0], acc[1] = min(acc[0], X), min(acc[1], Y)
                        acc[2], acc[3] = max(acc[2], X), max(acc[3], Y)
                elif 'SI' in e:
                    s = e['SI']
                    sub = syms.get(s['SN'])
                    if sub is None:
                        continue
                    n = _tl_len(sub)
                    ff = s.get('FF', 0)
                    lp = s.get('LP', 'LP')
                    sf = ff if lp == 'SF' else (min(ff + local, n - 1) if lp == 'PO' else (ff + local) % n)
                    _bounds(syms, sprites, sub, sf, _mul(m, _mat(s)), acc)
            break
    return acc


def animate_info(folder):
    """{'symbol': nombre del simbolo principal, 'labels': {etiqueta: (inicio, duracion)}, 'bounds': [x0,y0,x1,y1] de
    toda la linea de tiempo, 'fps', 'spritemaps': [png...]} de un atlas de Animate (formato optimizado)."""
    a = read_json(os.path.join(folder, 'Animation.json'))
    if 'AN' not in a:
        raise SystemExit(f'{folder}: atlas de Animate sin optimizar (falta portarlo)')
    sprites, maps = {}, []
    i = 1
    while os.path.isfile(os.path.join(folder, 'spritemap%d.json' % i)):
        sm = read_json(os.path.join(folder, 'spritemap%d.json' % i))
        for s in sm['ATLAS']['SPRITES']:
            s = s['SPRITE']
            sprites[s['name']] = (s['h'], s['w']) if s.get('rotated') else (s['w'], s['h'])
        maps.append('spritemap%d' % i)
        i += 1
    syms = {s['SN']: s['TL'] for s in a.get('SD', {}).get('S', [])}
    tl = a['AN']['TL']
    acc = [1e9, 1e9, -1e9, -1e9]
    for f in range(_tl_len(tl)):
        _bounds(syms, sprites, tl, f, (1, 0, 0, 1, 0, 0), acc)
    labels = {}
    for L in tl['L']:
        for fr in L['FR']:
            if 'N' in fr:
                labels[fr['N']] = (fr['I'], fr['DU'])
    return {'symbol': a['AN']['SN'], 'labels': labels, 'bounds': acc,
            'fps': a.get('MD', {}).get('FRT', 24), 'spritemaps': maps}


def _mx_to_m3d(node):
    """Las matrices "MX" (6 valores, BTA 1.3 de V-Slice 0.8) a "M3D" (16): el flxanimate de Psych solo lee M3D y
    con MX no dibujaba nada (personajes invisibles)."""
    if isinstance(node, dict):
        if 'MX' in node:
            a, b, c, d, tx, ty = node.pop('MX')
            node['M3D'] = [a, b, 0, 0, c, d, 0, 0, 0, 0, 1, 0, tx, ty, 0, 1]
        for v in node.values():
            _mx_to_m3d(v)
    elif isinstance(node, list):
        for v in node:
            _mx_to_m3d(v)


def _mark_blends(node, lighten):
    """Las mezclas de los simbolos ("B", BTA 1.3), que nuestro flxanimate no lee. 0 (sumar): marca en `IN` que entiende `PsychFlxAnimate`. 8 (aclarar):
    en el mod no se ve (medido en el video de la muerte de Winter Horrorland: la olla sale con su color), asi que se queda transparente."""
    found = False
    if isinstance(node, dict):
        if 'SN' in node and node.get('B') == 0:
            node['IN'] = 'mz-add'
            found = True
        if 'SN' in node and node.get('B') == 8 and lighten:
            node['C'] = {'M': 'CA', 'AM': 0}
        for v in node.values():
            found = _mark_blends(v, lighten) or found
    elif isinstance(node, list):
        for v in node:
            found = _mark_blends(v, lighten) or found
    return found


# atlas con mezcla «aclarar» comprobada en video y con una mascara cuyo dibujo es ya lo que se ve (el borde de la olla): (atlas) -> simbolos con la mascara
LIGHTEN_OFF = ('bf-xmas-wh-death',)
MASK_PICTURE = {'bf-xmas-wh-death': ('котёл - копия',)}


def _mask_to_picture(data, symbols):
    """Nuestro flxanimate no recorta bien con mascaras (la olla de Winter Horrorland salia tapada por una mancha negra). En estos simbolos la capa que hace
    de mascara es el mismo dibujo ya recortado: se queda ella, como capa normal, y las recortadas se van."""
    for sym in data['SD']['S']:
        if sym['SN'] in symbols:
            layers = [layer for layer in sym['TL']['L'] if not layer.get('Clpb')]
            for layer in layers:
                layer.pop('LT', None)
            sym['TL']['L'] = layers


def copy_animate(src, dst):
    """Copia un atlas de Animate (Animation.json y spritemaps) si ha cambiado; Animation.json, con las matrices en M3D."""
    os.makedirs(dst, exist_ok=True)
    for name in os.listdir(src):
        if name == 'Animation.json':
            data = read_json(os.path.join(src, name))
            _mx_to_m3d(data)
            atlas = os.path.basename(os.path.normpath(dst))
            if _mark_blends(data, atlas in LIGHTEN_OFF):
                data['mzAdd'] = True
            _mask_to_picture(data, MASK_PICTURE.get(atlas, ()))
            text = json.dumps(data, separators=(',', ':'), ensure_ascii=False)
            out = os.path.join(dst, name)
            old = open(out, encoding='utf-8').read() if os.path.exists(out) else None
            if old != text:
                with open(out, 'w', encoding='utf-8', newline='\n') as f:
                    f.write(text)
        elif name.endswith(('.json', '.png')):
            cn.copy_file(os.path.join(src, name), os.path.join(dst, name))


# ------------------------------------------------------------------ personajes
def first_frame_size(xml):
    s = tf.read_sparrow(xml)[0]
    w = float(s.get('frameWidth', s['width']))
    h = float(s.get('frameHeight', s['height']))
    return w, h


def start_frame_size(xml, data):
    """Tamano del primer fotograma del primer baile del personaje en ese atlas: la caja que V-Slice mide
    (`characterOrigin` = ancho/2, alto), porque `resetCharacter` hace `dance(true)` y luego `updateHitbox()`. El primer
    baile es 'danceLeft' si tiene 'danceLeft' y 'danceRight' (Bopper alterna empezando por la izquierda) y si no
    'idle'. El primer fotograma del XML sigue siendo el origen del giro de Psych (va en los offsets). Lo comprueban los
    Tetos de Akage: cuatro ropas con los mismos offsets solo cuadran los pies con esta medida. Si la animacion no esta
    en ese atlas, el primer fotograma."""
    subs = tf.read_sparrow(xml)
    anims = data.get('animations', [])
    names = [a['name'] for a in anims]
    start = 'danceLeft' if 'danceLeft' in names and 'danceRight' in names else (
        'idle' if 'idle' in names else data.get('startingAnimation'))
    anim = next((a for a in anims if a['name'] == start), None)
    frames = [s for s in subs if anim and s['name'].startswith(anim['prefix'])] if anim else []
    if not frames:
        return first_frame_size(xml)

    def number(s):  # flixel ordena por el numero que sigue al prefijo
        tail = s['name'][len(anim['prefix']):].strip()
        return int(tail) if tail.isdigit() else 0
    frames.sort(key=number)
    indices = anim.get('frameIndices') or []
    pick = frames[indices[0]] if indices and indices[0] < len(frames) else frames[0]
    return float(pick.get('frameWidth', pick['width'])), float(pick.get('frameHeight', pick['height']))


def convert_character(mod, char_id, out_name, image_dir, *, anims=None, is_player=False, icon=None,
                      color=None, rename=None, keep_frames=True):
    """Pasa data/characters/<char_id>.json del mod a characters/<out_name>.json de Psych.

    image_dir: carpeta dentro de images/ para sus texturas (por ejemplo 'characters/whitty').
    anims: nombres de animacion a conservar (None = todas; las de atlas que no vengan en el mod se saltan con aviso).
    rename: {animacion de V-Slice: nombre en Psych}. Devuelve un resumen (origen, atlas usados)."""
    data = read_json(os.path.join(mod, 'data', 'characters', char_id + '.json'))
    kind = data.get('renderType', 'sparrow')
    scale = float(data.get('scale', 1))
    goff = data.get('offsets', [0, 0])
    images = []      # rutas de Psych (sin images/)
    atlas_of = {}    # assetPath de V-Slice -> indice en images
    infos = {}
    is_atlas = kind in ('animateatlas', 'multianimateatlas')
    rename = rename or {}

    def add_image(asset):
        if asset in atlas_of:
            return atlas_of[asset]
        base = asset.split(':', 1)[-1].split('/')[-1]
        dst_rel = image_dir + '/' + base
        if is_atlas:
            try:
                src = find_asset(mod, asset, '')
            except SystemExit:
                return None
            copy_animate(src, os.path.join(SHARED, 'images', dst_rel))
            infos[asset] = animate_info(src)
        else:
            try:
                png = find_asset(mod, asset, '.png')
                xml = find_asset(mod, asset, '.xml')
            except SystemExit:
                return None
            cn.copy_file(png, os.path.join(SHARED, 'images', dst_rel + '.png'))
            cn.copy_xml(xml, os.path.join(SHARED, 'images', dst_rel + '.xml'), base)
            infos[asset] = {'xml': xml}
        atlas_of[asset] = len(images)
        images.append(dst_rel)
        return atlas_of[asset]

    main = data['assetPath']
    if add_image(main) is None:
        raise SystemExit(f'{char_id}: no viene su textura principal ({main})')
    if is_atlas:
        b = infos[main]['bounds']
        W, H = (b[2] - b[0]) * scale, (b[3] - b[1]) * scale
        hb = [0, 0]
    else:
        fw, fh = first_frame_size(infos[main]['xml'])      # origen del giro de Psych: primer fotograma del XML
        iw, ih = start_frame_size(infos[main]['xml'], data)  # caja de V-Slice: fotograma inicial de 'idle'
        W, H = iw * scale, ih * scale
        hb = [0.5 * fw * (1 - scale), 0.5 * fh * (1 - scale)]

    out_anims, skipped = [], []
    for a in data.get('animations', []):
        name = a['name']
        if anims is not None and name not in anims:
            continue
        asset = a.get('assetPath') or main   # algunos mods escriben "assetPath": null
        idx = add_image(asset)
        if idx is None:
            skipped.append(name)
            continue
        off = a.get('offsets', [0, 0])
        fps = a.get('frameRate', 24)
        psych_name = rename.get(name, name[:-5] + '-loop' if name.endswith('-hold') else name)
        entry = {'anim': psych_name, 'fps': fps, 'loop': bool(a.get('looped', False)),
                 'indices': [], 'offsets': None}
        if is_atlas:
            info = infos[asset]
            label = a['prefix']
            if label not in info['labels']:
                skipped.append(name)
                continue
            start, dur = info['labels'][label]
            frames = list(range(start, start + dur))
            if a.get('frameIndices'):
                frames = [start + i for i in a['frameIndices'] if i < dur]
            entry['name'] = info['symbol']
            entry['indices'] = frames
            ob = info['bounds']
            entry['offsets'] = [round(off[0] * scale + ob[0] * scale), round(off[1] * scale + ob[1] * scale)]
            if idx != 0:
                entry['atlas'] = images[idx]
        else:
            entry['name'] = a['prefix']
            entry['indices'] = a.get('frameIndices', []) or []
            entry['offsets'] = [round(off[0] * scale + hb[0]), round(off[1] * scale + hb[1])]
        out_anims.append(entry)

    cam = data.get('cameraOffsets', [0, 0])
    flip = bool(data.get('flipX', False))
    out = {
        'animations': out_anims,
        'image': ','.join(images) if not is_atlas else images[0],
        'scale': scale,
        'sing_duration': data.get('singTime', 8.0),
        'healthicon': icon or data.get('healthIcon', {}).get('id', char_id),
        'position': [round(-W / 2 + goff[0] * scale), round(-H + goff[1] * scale)],
        # V-Slice enfoca el centro del personaje ya colocado (con sus offsets globales) + cameraOffsets
        'camera_position': [round(cam[0] + goff[0] * scale), round(-H / 2 + cam[1] + goff[1] * scale)],
        # V-Slice le da la vuelta a BF (Stage.addCharacter: flipX = !data.flipX) y Psych hace lo mismo con el jugador: el valor es el del mod
        'flip_x': flip,
        'no_antialiasing': bool(data.get('isPixel', False)),
        'healthbar_colors': color or ([102, 255, 51] if is_player else [255, 0, 0]),
        'vocals_file': '',
        '_editor_isPlayer': is_player,
    }
    if is_atlas and len(images) > 1:
        out['extra_atlases'] = images[1:]
    cn.write_json(os.path.join(SHARED, 'characters', out_name + '.json'), out)
    cn.add_to_list(os.path.join(LISTS, 'data', 'characterList.txt'), out_name)
    return {'origin': [W / 2, H], 'atlases': images, 'skipped': skipped,
            'danceEvery': data.get('danceEvery', 1), 'startingAnimation': data.get('startingAnimation')}


def copy_icon(mod, icon_id, out_id):
    """icons/icon-<id>.png del mod (150x150 por cara) a icons/icon-<out_id>.png."""
    src = find_asset(mod, 'icons/icon-' + icon_id, '.png')
    cn.copy_file(src, os.path.join(SHARED, 'images', 'icons', 'icon-' + out_id + '.png'))


# ------------------------------------------------------------------ escenarios
def convert_stage(mod, stage_id, out_name, image_dir, *, factors=None, skip=None, extra=None, hide_gf=False,
                  skip_hidden=False):
    """data/stages/<stage_id>.json del mod -> stages/<out_name>.json de Psych con los props en 'vslice'.

    factors: {nombre del prop: factor de reduccion de su imagen} (la escala del prop se divide entre el factor).
    skip: props que no se cargan (los hace el escenario en Haxe, o no se ven).
    skip_hidden: no carga los props con alpha 0 (solo si ningun script del mod los cambia).
    Las capas con blend "overlay", "hue" o "color" (V-Slice las pinta con sus shaders de mezcla) van a
    'overlays', ordenadas por zIndex: VSliceStage las pone de filtros de la camara."""
    data = read_json(os.path.join(mod, 'data', 'stages', stage_id + '.json'))
    factors = factors or {}
    skip = set(skip or [])
    props, overlays = [], []
    for p in data.get('props', []):
        name = p.get('name', '')
        if name in skip or (skip_hidden and p.get('alpha', 1) == 0):
            continue
        asset = p['assetPath']
        scale = p.get('scale', [1, 1])
        if not isinstance(scale, list):
            scale = [scale, scale]
        mode = OVERLAY_MODES.get(str(p.get('blend', '')).lower())
        if mode is not None:
            # OpenFL no tiene estas mezclas en GPU: filtro de camara (shaders/vslice-overlay.frag, VSliceStage)
            png = find_asset(mod, asset, '.png')
            base = image_dir + '/' + asset.split(':', 1)[-1].split('/')[-1]
            f = factors.get(name, 1.0)
            dst_png = os.path.join(SHARED, 'images', base + '.png')
            if f < 1:
                tf.fit_image(png, dst_png, f)
            else:
                cn.copy_file(png, dst_png)
            from PIL import Image
            w, h = Image.open(png).size
            pos = p.get('position', [0, 0])
            overlays.append({'name': name, 'image': base, 'x': pos[0], 'y': pos[1], 'w': w * scale[0],
                             'h': h * scale[1], 'scroll': p.get('scroll', [1, 1]), 'alpha': p.get('alpha', 1),
                             'mode': mode, 'zIndex': p.get('zIndex', 0)})
            continue
        prop = {'name': name, 'x': p.get('position', [0, 0])[0], 'y': p.get('position', [0, 0])[1],
                'zIndex': p.get('zIndex', 0), 'scroll': p.get('scroll', [1, 1]), 'alpha': p.get('alpha', 1),
                'flipX': p.get('flipX', False), 'flipY': p.get('flipY', False), 'angle': p.get('angle', 0),
                'blend': p.get('blend', ''), 'danceEvery': p.get('danceEvery', 0),
                'antialias': not p.get('isPixel', False), 'scale': list(scale)}
        if p.get('color'):
            prop['tint'] = p['color']
        if asset.startswith('#'):
            prop['color'] = asset
        else:
            base = image_dir + '/' + asset.split(':', 1)[-1].split('/')[-1]
            png = find_asset(mod, asset, '.png')
            anim_type = p.get('animType', 'sparrow')
            animated = bool(p.get('animations'))
            f = factors.get(name, 1.0)
            dst_png = os.path.join(SHARED, 'images', base + '.png')
            if animated:
                xml = find_asset(mod, asset, '.xml')
                if f < 1:
                    tf.fit_sparrow(png, xml, dst_png, os.path.join(SHARED, 'images', base + '.xml'), f)
                else:
                    cn.copy_file(png, dst_png)
                    cn.copy_xml(xml, os.path.join(SHARED, 'images', base + '.xml'), base.split('/')[-1])
                prop['anims'] = [{'name': a['name'], 'prefix': a['prefix'], 'fps': a.get('frameRate', 24),
                                  'loop': a.get('looped', False), 'indices': a.get('frameIndices', []),
                                  'offsets': a.get('offsets', [0, 0]), 'flipX': a.get('flipX', False)}
                                 for a in p['animations']]
                prop['startAnim'] = p.get('startingAnimation', p['animations'][0]['name'])
                if anim_type != 'sparrow':
                    raise SystemExit(f'{stage_id}/{name}: prop {anim_type} (falta portarlo)')
            elif f < 1:
                tf.fit_image(png, dst_png, f)
            else:
                cn.copy_file(png, dst_png)
            if f < 1:
                prop['scale'] = [scale[0] / f, scale[1] / f]
                prop['factor'] = f
            prop['image'] = base
        props.append(prop)
    overlays.sort(key=lambda o: o['zIndex'])
    chars = data.get('characters', {})

    def slot(key):
        c = chars.get(key, {})
        return c.get('position', [0, 0]), c.get('cameraOffsets', [0, 0]), c.get('zIndex', 0), c.get('scroll')
    bf, dad, gf = slot('bf'), slot('dad'), slot('gf')
    out = {
        'directory': '',
        'defaultZoom': data.get('cameraZoom', 1.0),
        'isPixelStage': False,
        'stageUI': 'normal',
        'hide_girlfriend': hide_gf,
        'boyfriend': bf[0], 'opponent': dad[0], 'girlfriend': gf[0],
        'camera_boyfriend': bf[1], 'camera_opponent': dad[1], 'camera_girlfriend': gf[1],
        'camera_speed': 1,
        'vslice': {'props': props, 'overlays': overlays, 'zIndex': {'bf': bf[2], 'dad': dad[2], 'gf': gf[2]},
                   'scroll': {k: v[3] for k, v in (('bf', bf), ('dad', dad), ('gf', gf)) if v[3]}},
    }
    if extra:
        out['vslice'].update(extra)
    cn.write_json(os.path.join(SHARED, 'stages', out_name + '.json'), out)
    cn.add_to_list(os.path.join(LISTS, 'data', 'stageList.txt'), out_name)
    return out


# ------------------------------------------------------------------ charts
def song_files(mod, song, variation=''):
    suf = '-' + variation if variation else ''
    base = os.path.join(mod, 'data', 'songs', song)
    return (read_json(os.path.join(base, f'{song}-metadata{suf}.json')),
            read_json(os.path.join(base, f'{song}-chart{suf}.json')))


def build_sections(changes, end_ms):
    """Secciones de Psych (una por compas) siguiendo los `timeChanges` de V-Slice."""
    sections = []
    for i, c in enumerate(changes):
        beat_ms = 60000 / c['bpm'] * 4 / c.get('d', 4)
        beats = c.get('n', 4)
        start = c['t']
        stop = changes[i + 1]['t'] if i + 1 < len(changes) else max(end_ms, start) + beat_ms * beats
        t = start
        first = True
        while t < stop - 1:
            sec_beats = beats
            if t + beat_ms * beats > stop + 1 and i + 1 < len(changes):
                sec_beats = round((stop - t) / beat_ms * 4) / 4  # trozo hasta el cambio (en pasos enteros)
            sections.append({'sectionNotes': [], 'sectionBeats': sec_beats, 'mustHitSection': True,
                             'gfSection': False, 'altAnim': False, 'changeBPM': first and i > 0,
                             'bpm': round(c['bpm'] * c.get('d', 4) / 4, 6), 't': t})
            first = False
            t += beat_ms * sec_beats
    return sections


def convert_chart(mod, song, *, title, player, opponent, gf, stage, variation='', difficulty='hard',
                  note_kinds=None, strict_kinds=False, drop_events=(), extra=None, inst_ms=None):
    meta, chart = song_files(mod, song, variation)
    notes = chart['notes'][difficulty]
    kinds = dict(DEFAULT_KINDS)
    kinds.update(note_kinds or {})
    changes = meta['timeChanges']
    end = max([n['t'] + n.get('l', 0) for n in notes] + [e['t'] for e in chart['events']] + [inst_ms or 0])
    sections = build_sections(changes, end)
    starts = [s['t'] for s in sections]

    def sec_of(t):
        lo, hi = 0, len(starts) - 1
        while lo < hi:
            mid = (lo + hi + 1) // 2
            if starts[mid] <= t + 0.5:
                lo = mid
            else:
                hi = mid - 1
        return sections[lo]
    unknown = set()
    for n in sorted(notes, key=lambda n: (n['t'], n['d'])):
        row = [n['t'], n['d'], n.get('l', 0)]
        k = n.get('k', '') or ''
        if k:
            if k in kinds:
                if kinds[k]:
                    row.append(kinds[k])
            elif strict_kinds:
                raise SystemExit(f'{song}: tipo de nota sin portar: {k}')
            else:
                unknown.add(k)
                row.append(k)
        sec_of(n['t'])['sectionNotes'].append(row)
    events = {}
    focus = 1
    for e in sorted(chart['events'], key=lambda e: e['t']):
        if e['e'] in drop_events:
            continue
        v = e.get('v', {})
        events.setdefault(e['t'], []).append(['VS ' + e['e'], json.dumps(v, separators=(',', ':')), ''])
        if e['e'] == 'FocusCamera':
            c = v.get('char', v) if isinstance(v, dict) else v
            if c in (0, 1):
                focus = c
                sec_of(e['t'])['mustHitSection'] = (c == 0)
    for s in sections:
        s.pop('t')
    out = {
        'song': title,
        'notes': sections,
        'events': [[t, rows] for t, rows in sorted(events.items())],
        'bpm': sections[0]['bpm'],
        'needsVoices': True,
        'speed': chart['scrollSpeed'].get(difficulty, chart['scrollSpeed'].get('default', 1)),
        'offset': meta.get('offsets', {}).get('instrumental', 0),
        'player1': player,
        'player2': opponent,
        'gfVersion': gf,
        'stage': stage,
        'format': 'psych_v1',
        'artist': meta.get('artist', ''),
        'charter': meta.get('charter', ''),
    }
    if extra:
        out.update(extra)
    return out, sorted(unknown)


def copy_audio(mod, song, folder, *, variation='', instrumental=None, player_voice=None, opponent_voice=None):
    """Inst y voces de V-Slice (songs/<song>/Inst[-var].ogg, Voices-<personaje>[-var].ogg) a songs/<folder>/."""
    src = os.path.join(mod, 'songs', song)
    suf = '-' + variation if variation else ''
    inst = 'Inst' + ('-' + instrumental if instrumental else suf) + '.ogg'
    dst = os.path.join(SONGS, folder)
    os.makedirs(dst, exist_ok=True)
    res = {'Inst': cn.convert_audio(os.path.join(src, inst), os.path.join(dst, 'Inst.ogg'))}
    for label, voice in (('Player', player_voice), ('Opponent', opponent_voice)):
        if voice:
            p = os.path.join(src, f'Voices-{voice}{suf}.ogg')
            if os.path.isfile(p):
                res[label] = cn.convert_audio(p, os.path.join(dst, f'Voices-{label}.ogg'))
    if 'Player' not in res and 'Opponent' not in res and os.path.isfile(os.path.join(src, f'Voices{suf}.ogg')):
        res['Voices'] = cn.convert_audio(os.path.join(src, f'Voices{suf}.ogg'), os.path.join(dst, 'Voices.ogg'))
    return res


def psych_variant(src_name, out_name, **changes):
    """Copia un personaje de Psych del juego (characters/<src_name>.json) con otros valores (position...)."""
    src = os.path.join(SHARED, 'characters', src_name + '.json')
    if not os.path.isfile(src):
        src = os.path.join(LISTS, 'characters', src_name + '.json')
    data = cn.read_json(src)
    data.update(changes)
    cn.write_json(os.path.join(SHARED, 'characters', out_name + '.json'), data)
    cn.add_to_list(os.path.join(LISTS, 'data', 'characterList.txt'), out_name)
    return data


def vslice_psych(src_json, out_name, xml, *, color, **changes):
    """Personaje de Psych (src_json) con la posicion de V-Slice: centro de abajo del primer fotograma de su primer
    baile (lo que mide V-Slice, ver start_frame_size), sin offsets globales. xml: el de su textura. Devuelve los datos escritos."""
    data = cn.read_json(src_json)
    # la caja de V-Slice: el primer baile (las animaciones de Psych traen 'anim' y 'name' en vez de 'name' y 'prefix')
    as_vs = {'animations': [{'name': a['anim'], 'prefix': a['name'], 'frameIndices': a.get('indices') or []}
                            for a in data.get('animations', [])]}
    fw, fh = start_frame_size(xml, as_vs)
    data.update({'position': [round(-fw / 2), round(-fh)], 'camera_position': [0, round(-fh / 2)],
                 'healthbar_colors': color})
    data.update(changes)
    cn.write_json(os.path.join(SHARED, 'characters', out_name + '.json'), data)
    cn.add_to_list(os.path.join(LISTS, 'data', 'characterList.txt'), out_name)
    return data


def vslice_bf():
    """'vs-bf' y 'vs-bf-dead': nuestro BF con la posicion de V-Slice (centro de abajo del primer fotograma; sin
    offsets globales) y la barra verde de V-Slice. El muerto, con la misma diferencia de posicion que bf-dead."""
    bf = cn.read_json(os.path.join(LISTS, 'characters', 'bf.json'))
    dead = cn.read_json(os.path.join(LISTS, 'characters', 'bf-dead.json'))
    fw, fh = first_frame_size(os.path.join(LISTS, 'images', bf['image'] + '.xml'))
    pos = [round(-fw / 2), round(-fh)]
    psych_variant('bf', 'vs-bf', position=pos, camera_position=[0, round(-fh / 2)], healthbar_colors=[102, 255, 51])
    psych_variant('bf-dead', 'vs-bf-dead', position=[pos[0] + dead['position'][0] - bf['position'][0],
                                                     pos[1] + dead['position'][1] - bf['position'][1]],
                  healthbar_colors=[102, 255, 51])
    return pos


def write_chart(folder, chart):
    cn.write_json(os.path.join(SHARED, 'data', folder, folder + '-hard.json'), chart)


def write_week(name, title, songs, color=None):
    """weeks/<name>.json de Freeplay: songs = [(titulo, icono, [r,g,b])]."""
    cn.write_json(os.path.join(SHARED, 'weeks', name + '.json'), {
        'songs': [list(s) for s in songs],
        'weekCharacters': ['', 'bf', 'gf'],
        'weekBackground': 'stage',
        'storyName': title,
        'weekBefore': '',
        'weekName': title,
        'startUnlocked': True,
        'difficulties': '',
        'hideStoryMode': True,
        'hideFreeplay': False,
    })
