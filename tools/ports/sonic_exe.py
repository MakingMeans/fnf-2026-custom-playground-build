"""Importa "chaos" (FLEETWAY), "endless-us" y "endless-jp" (MAJIN) y "found-you" (NORMALCD) de Vs Sonic.exe
(carpeta sanic) a este juego.

Uso:  python tools/ports/sonic_exe.py [carpeta sanic] [--pause] [--only=cancion[,cancion]]
      (por defecto <MODS>/vs-sonic-exe (antes sanic))
      --pause: solo copia lo del menu de pausa (substates/SonicPauseSubState.hx), sin rehacer las canciones
      --only=endless-jp: solo esas canciones (chaos, endless-us, endless-jp, found-you); la pausa se copia siempre
Necesita Pillow (para pasar las imagenes .webp a .png) y numpy.
chaos y endless-us van en la semana del mundo 1 (world1.json); endless-jp y found-you, solo en Freeplay
(fp_sonic_exe.json).

El mod es un Psych 1.0.4 modificado y compilado. Charts, personajes, escenarios y scripts van DENTRO
de "Vs Sonic.exe" como recursos de Haxe: este script los saca de la tabla de recursos de hxcpp
(cada entrada: nombre, tamano y puntero a los datos; el manifiesto manifest/default.json dice que
nombre lleva cada archivo). Las imagenes estan fuera, en .webp, y algunas recortadas: el exe trae
contents/shared/data/image_trims.json con [x, y, ancho original, alto original, ancho, alto] y aqui
se les devuelve su tamano original para que las coordenadas del mod sigan valiendo.

La logica que el mod tenia en su motor (camara por posiciones, esmeraldas, laser, HUD...) va en
Haxe: source/states/stages/SonicStage.hx, FleetwayStage.hx (chaos), MajinStage.hx (endless-us),
MazinStage.hx (endless-jp) y NCDStage.hx (found-you).
Los scripts Lua que solo usan funciones normales de Psych se copian como scripts de la cancion.
Es idempotente: se puede volver a ejecutar.
"""
import colorsys
import io
import json
import math
import os
import re
import shutil
import struct
import sys
import urllib.parse

import numpy as np
from PIL import Image, ImageFilter
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/, para mods_root
from mods_root import mod_dir  # noqa: E402  (carpeta de los mods de origen, solo lectura)

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = next((a for a in sys.argv[1:] if not a.startswith('--')), mod_dir('sanic'))
EXE = os.path.join(SRC, 'Vs Sonic.exe')
SHARED = os.path.join(ROOT, 'assets', 'base_game', 'shared')
SONGS = os.path.join(ROOT, 'assets', 'base_game', 'songs')
LISTS = os.path.join(ROOT, 'assets', 'shared')

copied = []


# ---------------------------------------------------------------- manifiesto (serializacion de Haxe)
class _Unserializer:
    def __init__(self, text):
        self.s, self.p, self.scache = text, 0, []

    def _int(self):
        start = self.p
        if self.s[self.p] == '-':
            self.p += 1
        while self.p < len(self.s) and self.s[self.p].isdigit():
            self.p += 1
        return int(self.s[start:self.p])

    def read(self):
        c = self.s[self.p]
        self.p += 1
        if c == 'n':
            return None
        if c in 'tf':
            return c == 't'
        if c == 'z':
            return 0
        if c == 'i':
            return self._int()
        if c == 'd':
            start = self.p
            while self.s[self.p] in '0123456789.-+eE':
                self.p += 1
            return float(self.s[start:self.p])
        if c == 'y':
            length = self._int()
            self.p += 1  # ':'
            value = urllib.parse.unquote(self.s[self.p:self.p + length])
            self.p += length
            self.scache.append(value)
            return value
        if c == 'R':
            return self.scache[self._int()]
        if c == 'a':
            out = []
            while self.s[self.p] != 'h':
                out.append(self.read())
            self.p += 1
            return out
        if c == 'o':
            out = {}
            while self.s[self.p] != 'g':
                key = self.read()
                out[key] = self.read()
            self.p += 1
            return out
        raise ValueError('token %r en %d' % (c, self.p - 1))


# ---------------------------------------------------------------- recursos del exe
class ExeResources:
    def __init__(self, exe_path):
        self.data = open(exe_path, 'rb').read()
        d = self.data
        pe = struct.unpack_from('<I', d, 0x3C)[0]
        nsec = struct.unpack_from('<H', d, pe + 6)[0]
        opt_size = struct.unpack_from('<H', d, pe + 20)[0]
        opt = pe + 24
        self.image_base = struct.unpack_from('<Q', d, opt + 24)[0]
        self.sections = []
        for i in range(nsec):
            off = opt + opt_size + i * 40
            vsize, va, rawsize, rawptr = struct.unpack_from('<IIII', d, off + 8)
            self.sections.append((va, vsize, rawptr, rawsize))

    def _va_to_off(self, addr):
        rva = addr - self.image_base
        for va, vsize, rawptr, rawsize in self.sections:
            if va <= rva < va + rawsize:
                return rawptr + (rva - va)
        return None

    def _off_to_va(self, off):
        for va, vsize, rawptr, rawsize in self.sections:
            if rawptr <= off < rawptr + rawsize:
                return self.image_base + va + (off - rawptr)
        return None

    def get(self, class_name, size):
        """Datos del recurso de lime "__ASSET__:file_<className>" (comprueba su tamano)."""
        d = self.data
        name_off = d.find(('__ASSET__:file_' + class_name).encode() + b'\0')
        if name_off < 0:
            raise SystemExit('No esta en el exe: ' + class_name)
        ref = d.find(struct.pack('<Q', self._off_to_va(name_off)))
        _, _, length, ptr = struct.unpack_from('<qQqQ', d, ref - 8)
        if length != size:
            raise SystemExit('Tamano inesperado de %s: %d (manifiesto: %d)' % (class_name, length, size))
        if length == 0:
            return b''
        start = self._va_to_off(ptr)
        return d[start:start + length]


class Mod:
    def __init__(self, root):
        self.root = root
        manifest = json.load(open(os.path.join(root, 'manifest', 'default.json'), encoding='utf-8'))
        self.assets = {a['id']: a for a in _Unserializer(manifest['assets']).read()}
        self.exe = ExeResources(EXE)
        self.trims = json.loads(self.read('contents/shared/data/image_trims.json').decode('utf-8'))

    def read(self, asset_id):
        asset = self.assets.get(asset_id)
        if asset is not None and 'className' in asset:
            return self.exe.get(asset['className'], asset.get('size', 0))
        path = os.path.join(self.root, *asset_id.split('/'))
        if not os.path.exists(path):
            raise SystemExit('No existe en el mod: ' + asset_id)
        return open(path, 'rb').read()

    def text(self, asset_id):
        return self.read(asset_id).decode('utf-8-sig')

    def json(self, asset_id):
        return json.loads(self.text(asset_id))

    def image(self, asset_id_noext):
        """PNG de una imagen .webp del mod, con el margen que le quito su recorte."""
        img = Image.open(io.BytesIO(self.read(asset_id_noext + '.webp'))).convert('RGBA')
        key = asset_id_noext.split('contents/', 1)[-1]
        trim = self.trims.get(key)
        # si la imagen ya no mide lo que dice su recorte (los dos anillos de Gotta Go), el mod la dibuja tal cual: medido contra un video
        if trim and abs(img.width - trim[4]) < 2 and abs(img.height - trim[5]) < 2:
            # algunos recortes vienen con decimales (3.0), y nueve llevan un septimo dato: el dibujo esta guardado esas veces mas pequeno. Aqui
            # se deja pequeno, con su margen encogido igual, y el escenario multiplica su escala por ese numero (SHRUNK de cada uno)
            shrunk = trim[6] if len(trim) > 6 else 1
            x, y, width, height = (int(v) if shrunk == 1 else round(v / shrunk) for v in trim[:4])
            full = Image.new('RGBA', (width, height), (0, 0, 0, 0))
            full.paste(img, (x, y))
            img = full
        out = io.BytesIO()
        img.save(out, 'PNG', optimize=True)
        return out.getvalue()


# ---------------------------------------------------------------- atlas de Animate: offsets de flixel-animate
# Animate guarda el atlas con claves cortas ("optimizado") o largas (el grito y el "exes!" de Fate): aqui se leen siempre las cortas
SHORT_KEYS = {'ANIMATION': 'AN', 'metadata': 'MD', 'SYMBOL_DICTIONARY': 'SD', 'Symbols': 'S', 'name': 'N', 'StageInstance': 'STI',
              'SYMBOL_Instance': 'SI', 'SYMBOL_name': 'SN', 'TIMELINE': 'TL', 'LAYERS': 'L', 'Layer_name': 'LN', 'Layer_type': 'LT',
              'Clipped_by': 'Clpb', 'Frames': 'FR', 'framerate': 'FRT', 'index': 'I', 'duration': 'DU', 'elements': 'E', 'color':
              'C', 'filters': 'F', 'ATLAS_SPRITE_instance': 'ASI', 'Instance_Name': 'IN', 'symbolType': 'ST', 'firstFrame': 'FF',
              'loop': 'LP', 'transformationPoint': 'TRP', 'Matrix3D': 'M3D', 'blurX': 'BLX', 'blurY': 'BLY'}


def read_animation(path):
    def short(node):
        if isinstance(node, dict):
            return {SHORT_KEYS.get(key, key): short(value) for key, value in node.items()}
        return [short(value) for value in node] if isinstance(node, list) else node

    with open(path, encoding='utf-8-sig') as f:
        data = json.load(f)
    return short(data) if 'ANIMATION' in data else data


class AnimateBounds:
    """Recuadro de cada simbolo de un atlas de Animate, calculado como flixel-animate.

    El mod dibuja sus personajes de atlas con flixel-animate, que coloca cada animacion respecto al
    recuadro de todo el timeline de su simbolo (Timeline.getWholeBounds: union de todos sus
    fotogramas, sin capas ocultas ni mascaras y con el margen de los filtros), y escala desde el centro
    del recuadro del timeline principal. Nuestro flxanimate dibuja el simbolo en sus coordenadas
    propias y escala desde (0, 0). Para que se vean igual: offset nuestro = offset del mod
    + esquina del recuadro * escala - centro principal * (1 - escala) (ver convert_atlas_offsets).
    """

    def __init__(self, folder):
        anim = read_animation(os.path.join(folder, 'Animation.json'))
        sheet = json.load(open(os.path.join(folder, 'spritemap1.json'), encoding='utf-8-sig'))
        self.sprites = {}
        for entry in sheet['ATLAS']['SPRITES']:
            s = entry['SPRITE']
            self.sprites[s['name']] = (s['h'], s['w']) if s.get('rotated') else (s['w'], s['h'])
        self.main = anim['AN']['SN']
        self.symbols = {self.main: anim['AN']['TL']}
        for s in anim.get('SD', {}).get('S', []):
            self.symbols[s['SN']] = s['TL']
        self.counts = {name: max([sum(fr['DU'] for fr in layer.get('FR', [])) for layer in tl['L']] or [0])
                       for name, tl in self.symbols.items()}
        self.cache = {}

    @staticmethod
    def _matrix(el):
        m = el.get('M3D') or el.get('Matrix3D')
        if isinstance(m, dict):
            return (m['m00'], m['m01'], m['m10'], m['m11'], m['m30'], m['m31'])
        if m is None:
            mx = el.get('MX') or el.get('Matrix')
            return tuple(mx) if mx else (1, 0, 0, 1, 0, 0)
        return (m[0], m[1], m[4], m[5], m[12], m[13])

    @staticmethod
    def _mul(p, q):  # q y luego p
        a, b, c, d, tx, ty = p
        e, f, g, h, ux, uy = q
        return (a * e + c * f, b * e + d * f, a * g + c * h, b * g + d * h, a * ux + c * uy + tx, b * ux + d * uy + ty)

    @staticmethod
    def _union(r, s):
        if r is None:
            return s
        if s is None:
            return r
        return (min(r[0], s[0]), min(r[1], s[1]), max(r[2], s[2]), max(r[3], s[3]))

    @staticmethod
    def _frame(layer, index):
        for fr in layer.get('FR', []):
            if fr['I'] <= index < fr['I'] + fr['DU']:
                return fr
        return None

    def _sub_index(self, si, index):
        """SymbolInstance.getFrameIndex (sin LF, que estos atlas no traen)."""
        first = si.get('FF', 0)
        count = self.counts.get(si['SN'], 0)
        loop = si.get('LP', 'LP')
        if count <= 0:
            return 0
        if loop in ('SF', 'singleframe'):
            return first
        if loop in ('PO', 'playonce'):
            return first + min(index, count - first - 1)
        return (first + index) % count

    @staticmethod
    def _filter_margin(filters):
        """FilterRenderer.expandFilterBounds para desenfoque, resplandor y sombra."""
        if isinstance(filters, dict):
            filters = [dict(v, _type=k) for k, v in filters.items()]
        left = top = right = bottom = 0
        for f in filters or []:
            kind = f.get('_type') or f.get('N') or ''
            bx = math.ceil(f.get('BLX', f.get('blurX', 0)) or 0)
            by = math.ceil(f.get('BLY', f.get('blurY', 0)) or 0)
            if kind in ('BLF', 'blurFilter', 'BlurFilter') or (kind in ('GF', 'glowFilter', 'GlowFilter') and not f.get('IN')):
                left, right, top, bottom = left + bx, right + bx, top + by, bottom + by
            elif kind in ('DSF', 'dropShadowFilter', 'DropShadowFilter'):
                dist, ang = f.get('D', f.get('distance', 4)), f.get('AL', f.get('angle', 45))
                ox, oy = int(dist * math.cos(math.radians(ang))), int(dist * math.sin(math.radians(ang)))
                left += math.ceil(max(-ox, 0) + bx)
                right += math.ceil(max(ox, 0) + bx)
                top += math.ceil(max(-oy, 0) + by)
                bottom += math.ceil(max(oy, 0) + by)
        return left, top, right, bottom

    def _element(self, el, local, m, depth):
        if 'SI' in el:
            si = el['SI']
            if si['SN'] not in self.symbols:
                return None
            r = self._timeline(si['SN'], self._sub_index(si, local), self._mul(m, self._matrix(si)), depth + 1)
            if r is not None and si.get('F') and si.get('ST') in ('MC', 'movieclip'):
                l, t, rr, b = self._filter_margin(si['F'])
                r = (r[0] - l, r[1] - t, r[2] + rr, r[3] + b)
            return r
        if 'ASI' in el:
            asi = el['ASI']
            w, h = self.sprites.get(asi['N'], (0, 0))
            mm = self._mul(m, self._matrix(asi))
            xs = [mm[0] * x + mm[2] * y + mm[4] for x, y in ((0, 0), (w, 0), (0, h), (w, h))]
            ys = [mm[1] * x + mm[3] * y + mm[5] for x, y in ((0, 0), (w, 0), (0, h), (w, h))]
            return (min(xs), min(ys), max(xs), max(ys))
        return None

    def _timeline(self, name, index, m, depth=0):
        if depth > 40:
            return None
        layers = self.symbols[name]['L']
        rect = None
        for i, layer in enumerate(layers):
            if layer.get('LT') in ('Clp', 'Clipper'):
                continue  # las mascaras no se dibujan
            mask = None
            if layer.get('Clpb') is not None:
                mask = next((l for l in reversed(layers[:i]) if l.get('LN') == layer['Clpb'] and l.get('LT') in ('Clp', 'Clipper')), None)
                if mask is None:
                    continue  # enmascarada por una capa que no existe: flixel-animate la oculta
            fr = self._frame(layer, index)
            if fr is None or not fr.get('E'):
                continue
            r = None
            for el in fr['E']:
                r = self._union(r, self._element(el, index - fr['I'], m, depth))
            if r is not None and mask is not None:
                mfr = self._frame(mask, index)
                mr = None
                for el in (mfr or {}).get('E', []):
                    mr = self._union(mr, self._element(el, index - mfr['I'], m, depth))
                if mr is not None:
                    r = (max(r[0], mr[0]), max(r[1], mr[1]), min(r[2], mr[2]), min(r[3], mr[3]))
            rect = self._union(rect, r)
        return rect

    def whole(self, name):
        """(x, y, ancho, alto) de todo el timeline del simbolo."""
        if name not in self.cache:
            rect = None
            for i in range(self.counts.get(name, 0)):
                rect = self._union(rect, self._timeline(name, i, (1, 0, 0, 1, 0, 0)))
            self.cache[name] = (0, 0, 0, 0) if rect is None else (rect[0], rect[1], rect[2] - rect[0], rect[3] - rect[1])
        return self.cache[name]


def convert_atlas_offsets(data, atlas_rel, mirrored=False):
    """Pasa los offsets de un personaje de atlas del mod (flixel-animate) a los de nuestro flxanimate.
    `mirrored`: el que en el mod sale reflejado (flipX). El suyo se refleja dentro del recuadro de cada animacion; el nuestro, dentro del ancho del
    fotograma anterior, y salta de sitio. Aqui se dibuja con la escala X en negativo (y sin flipX), y estos offsets son los de esa escala."""
    bounds = AnimateBounds(os.path.join(SHARED, 'images', *atlas_rel.split('/')))
    scale = data.get('scale', 1)
    main = bounds.whole(bounds.main)
    # origen: centro del recuadro del timeline principal, con el tamano entero (frameWidth/frameHeight)
    origin_x, origin_y = int(main[2]) * 0.5, int(main[3]) * 0.5
    for anim in data['animations']:
        name = anim['name']
        if name not in bounds.symbols:
            print('  aviso: %s no tiene el simbolo "%s"' % (atlas_rel, name))
            continue
        box = bounds.whole(name)
        offsets = anim.get('offsets') or [0, 0]
        side = -(box[0] + box[2]) if mirrored else box[0]
        anim['offsets'] = [round(offsets[0] + side * scale - origin_x * (1 - scale), 1),
                           round(offsets[1] + box[1] * scale - origin_y * (1 - scale), 1)]
    return main


def write(rel, data):
    path = os.path.join(SHARED, *rel.split('/')) if not os.path.isabs(rel) else rel
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'wb') as f:
        f.write(data if isinstance(data, bytes) else data.encode('utf-8'))
    copied.append(path)


def write_json(rel, value):
    write(rel, json.dumps(value, indent='\t', ensure_ascii=False) + '\n')


def add_to_list(list_file, entry):
    path = os.path.join(LISTS, *list_file.split('/'))
    with open(path, encoding='utf-8') as f:
        lines = [line.strip() for line in f.read().splitlines()]
    if entry in lines:
        return
    lines = [line for line in lines if line] + [entry]
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(lines) + '\n')


def replace_once(text, old, new, what):
    if text.count(old) < 1:
        raise SystemExit('No encuentro en %s: %r' % (what, old))
    return text.replace(old, new)


# ---------------------------------------------------------------- chaos (FLEETWAY)
CHAOS_CHARACTERS = {  # personaje del mod -> aqui
    'bffletway': 'chaos-bf',
    'fletway': 'chaos-fleetway',
    'bffleet-dead': 'chaos-bf-dead',
}
CHAOS_CHARACTER_IMAGES = {  # imagen del personaje en el mod -> aqui (las dos primeras son atlas de Animate)
    'characters/bfchaos': 'characters/chaos/bf',
    'characters/super sonic': 'characters/chaos/fleetway',
    'characters/DEAHT': 'characters/chaos/bf-dead',
}
CHAOS_ICONS = {'bffleet': 'chaos-bf', 'bfsuperfleet': 'chaos-bf-super', 'fleet': 'chaos-fleetway'}
# imagenes sueltas (con .xml si son atlas Sparrow): ruta del mod sin extension -> aqui
CHAOS_IMAGES = {
    'bg/1': 'chaos/bg/1', 'bg/2': 'chaos/bg/2', 'bg/3': 'chaos/bg/3', 'bg/4': 'chaos/bg/4',
    'bg/eat': 'chaos/bg/eat', 'bg/puelco': 'chaos/bg/puelco', 'bg/rayo': 'chaos/bg/rayo',
    'grad': 'chaos/grad', 'hud/emerald': 'chaos/hud/emerald', 'hud/hud_chaos': 'chaos/hud/hud_chaos',
    'spacebar': 'chaos/spacebar',
}
CHAOS_IMAGES.update({'bg/emerals/' + c: 'chaos/bg/emerals/' + c
                     for c in ('green', 'yellow', 'blue', 'purple', 'gray', 'cyan', 'red', 'master')})
CHAOS_ATLASES = {'bg/sonic': 'chaos/bg/sonic'}
CHAOS_SOUNDS = ['beam', 'emerald', 'laser_moment', 'robot', 'sonicscream', 'SUPERBF'] + ['voicelines/%d' % i for i in range(1, 13)]


def port_image(mod, src_noext, dst_noext):
    """Imagen suelta: .webp -> .png (con su margen) y su .xml si lo tiene."""
    write('images/%s.png' % dst_noext, mod.image(src_noext))
    if src_noext + '.xml' in mod.assets or os.path.exists(os.path.join(mod.root, *(src_noext + '.xml').split('/'))):
        write('images/%s.xml' % dst_noext, mod.read(src_noext + '.xml'))


def port_atlas(mod, src_folder, dst_folder):
    """Atlas de Animate: Animation.json y spritemap1.json salen del exe y spritemap1.webp se pasa a .png."""
    write('images/%s/Animation.json' % dst_folder, mod.read(src_folder + '/Animation.json'))
    write('images/%s/spritemap1.json' % dst_folder, mod.read(src_folder + '/spritemap1.json'))
    write('images/%s/spritemap1.png' % dst_folder, mod.image(src_folder + '/spritemap1'))
    if dst_folder in FILTERED_ATLASES:
        mod_blur(dst_folder)


# atlas de dentro de las canciones con desenfoques, sombras o resplandores (los de los game over, en soften_glow)
FILTERED_ATLASES = ['characters/fate/lordx4', 'characters/you-cant-run/xeno', 'characters/triple-trouble/tails',
                    'characters/chaos/bf', 'characters/chaos/fleetway', 'chaos/bg/sonic']


def mod_blur(atlas_rel):
    """Los desenfoques de un atlas, del tamano que tienen en el mod: por 0,22, la medida de soften_glow (su flixel-animate los hace mucho mas
    pequenos que nuestro flxanimate). Sin esto, la cara y el fuego del X gigante de Fate salian borrosos al gritar. La marca "BLUR" del
    archivo hace que repetirlo no lo encoja otra vez."""
    path = os.path.join(SHARED, 'images', *atlas_rel.split('/'), 'Animation.json')
    with open(path, encoding='utf-8-sig') as f:
        text = f.read()
    if text.startswith('{"BLUR":'):
        return
    text, count = re.subn(r'("(?:BL|blur)[XY]"\s*:\s*)([-0-9.eE]+)', lambda m: m.group(1) + repr(round(float(m.group(2)) * 0.22, 3)), text)
    write('images/%s/Animation.json' % atlas_rel, '{"BLUR":0.22,' + text.lstrip()[1:])
    print('  %s: %d desenfoques a la medida del mod' % (atlas_rel, count // 2))


def soften_glow(atlas_rel):
    """Los resplandores de los game over, como se ven en el mod. Su motor pinta los atlas con flixel-animate y el nuestro con flxanimate, que
    hace los filtros mucho mas grandes: los ojos de Xeno eran dos bolas rojas y la luz del craneo al reintentar se salia de la cabeza. Medido
    contra video del mod (28/12/2026): desenfoques por 0,22, el rosa menos saturado y los ojos sin resplandor propio (queda su punto rojo).
    Se puede repetir: sobre un atlas ya ajustado no hace nada."""
    path = os.path.join(SHARED, 'images', *atlas_rel.split('/'), 'Animation.json')
    with open(path, encoding='utf-8-sig') as f:
        text = f.read()
    glows = [m for m in re.findall(r'"STR"\s*:\s*([-0-9.eE]+)', text) if float(m) != 0]
    if not glows and not re.search(r'"SAT"\s*:\s*73(?:\.0)?\s*[,}]', text):
        return
    text = re.sub(r'("BL[XY]"\s*:\s*)([-0-9.eE]+)', lambda m: m.group(1) + repr(round(float(m.group(2)) * 0.22, 3)), text)
    text = re.sub(r'("SAT"\s*:\s*)73(?:\.0)?(?=\s*[,}])', r'\g<1>45.0', text)
    text = re.sub(r'("STR"\s*:\s*)([-0-9.eE]+)', r'\g<1>0.0', text)
    write('images/%s/Animation.json' % atlas_rel, text)


def fix_indices_symbol_clash(data, atlas_rel):
    """Una animacion por indices que se llama igual que su simbolo (el "idle" de Metal en found-you).

    Nuestro flxanimate guarda cada animacion por indices como un simbolo nuevo con el nombre de la animacion
    (addBySymbolIndices -> symbolDictionary.set(Name, ...)), que apunta al simbolo del que saca los fotogramas.
    Si los dos se llaman igual, el nuevo sustituye al original y se apunta a si mismo: al dibujarlo se llamaria
    a si mismo sin fin. flixel-animate (el del mod) no registra simbolos y no tenia el problema. Se renombra el
    simbolo en el atlas (y donde se usa) a "<nombre>-symbol" y la animacion lo pide con ese nombre."""
    clashes = {a['name'] for a in data['animations'] if a.get('indices') and a['anim'] == a['name']}
    if not clashes:
        return
    renames = {old: old + '-symbol' for old in clashes}
    path = os.path.join(SHARED, 'images', *atlas_rel.split('/'), 'Animation.json')
    with open(path, encoding='utf-8-sig') as f:
        anim = json.load(f)

    def walk(node):
        if isinstance(node, dict):
            for key, value in node.items():
                if key == 'SN' and value in renames:
                    node[key] = renames[value]
                else:
                    walk(value)
        elif isinstance(node, list):
            for value in node:
                walk(value)

    walk(anim)
    write('images/%s/Animation.json' % atlas_rel, json.dumps(anim, ensure_ascii=False, separators=(',', ':')))
    for a in data['animations']:
        if a['name'] in renames:
            a['name'] = renames[a['name']]
    print('  %s: simbolo renombrado %s' % (atlas_rel, ', '.join('%s -> %s' % kv for kv in renames.items())))


def fix_indices_out_of_range(data, atlas_rel):
    """Indices que se salen del simbolo (el "idle" de Metal en found-you: el simbolo tiene 14 fotogramas y el JSON del
    mod pide 0-14 para idle y 15-29 para idle-loop). Nuestro flxanimate vuelve a empezar el simbolo con los que sobran,
    asi que se colaba otro golpe del rebote justo antes de cada pulso (el usuario, 18/11/2026: "rebota doble vez por
    tempo"). Se quitan los indices de mas y las animaciones que se quedan sin ninguno."""
    path = os.path.join(SHARED, 'images', *atlas_rel.split('/'), 'Animation.json')
    anim = read_animation(path)
    lengths = {}
    for sym in anim.get('SD', {}).get('S', []):
        lengths[sym['SN']] = max([fr['I'] + fr['DU'] for layer in sym['TL']['L'] for fr in layer.get('FR', [])] or [1])
    kept = []
    for a in data['animations']:
        indices = a.get('indices')
        length = lengths.get(a['name'])
        if indices and length:
            inside = [i for i in indices if i < length]
            if not inside:
                print('  %s: fuera %s (indices fuera del simbolo %s, %d fotogramas)' % (atlas_rel, a['anim'], a['name'], length))
                continue
            if len(inside) != len(indices):
                print('  %s: %s recortada a %d fotogramas' % (atlas_rel, a['anim'], len(inside)))
                a['indices'] = inside
        kept.append(a)
    data['animations'] = kept


def port_characters(mod, folder, names, images, icons):
    atlases = set()
    for old, new in images.items():
        src = 'contents/%s/images/%s' % (folder, old)
        if src + '/Animation.json' in mod.assets:
            port_atlas(mod, src, new)
            atlases.add(new)
        else:
            port_image(mod, src, new)
    for old, new in names.items():
        data = mod.json('contents/%s/characters/%s.json' % (folder, old))
        data['image'] = images[data['image']]
        data['healthicon'] = icons.get(data['healthicon'], data['healthicon'])
        data.pop('_editor_isPlayer', None)
        if data['image'] in atlases:
            fix_indices_symbol_clash(data, data['image'])
            fix_indices_out_of_range(data, data['image'])
            convert_atlas_offsets(data, data['image'])
        write_json('characters/%s.json' % new, data)
    for old, new in icons.items():
        src = 'contents/%s/images/icons/%s' % (folder, old)
        if src + '.webp' not in mod.assets:
            src = 'contents/%s/images/icons/icon-%s' % (folder, old)
        write('images/icons/icon-%s.png' % new, mod.image(src))


def port_chart(mod, src_id, dst_song, names, stage, arrow_skin, extra=None):
    chart = mod.json(src_id)
    chart = chart.get('song', chart) if isinstance(chart.get('song'), dict) else chart
    chart['player1'] = names[chart['player1']]
    chart['player2'] = names[chart['player2']]
    chart['gfVersion'] = 'gf'
    chart['stage'] = stage
    chart['arrowSkin'] = arrow_skin
    chart['splashSkin'] = None
    chart['disableNoteRGB'] = True
    chart['format'] = 'psych_v1'  # el mod ya las guardaba con los carriles de Psych 1.0 (psych_v1_convert)
    chart.pop('validScore', None)
    if extra:
        chart.update(extra)
    write_json('data/%s/%s-hard.json' % (dst_song, dst_song), chart)
    return sum(len(sec['sectionNotes']) for sec in chart['notes']), sum(len(e[1]) for e in chart.get('events', []))


def port_audio(mod, folder, song, files):
    for name in files:
        data = mod.read('contents/%s/songs/%s/%s' % (folder, song, name))
        path = os.path.join(SONGS, song, name)
        write(path, data)


# semanas que crea el script si aun no existen (solo Freeplay: hideStoryMode). Hay que anadirlas a weekList.txt.
WEEK_TEMPLATES = {
    'fp_sonic_exe': {
        'songs': [], 'weekCharacters': ['', 'bf', 'gf'], 'weekBackground': 'stage', 'storyName': 'Vs Sonic.exe',
        'weekBefore': '', 'weekName': 'Vs Sonic.exe', 'startUnlocked': True, 'difficulties': '',
        'hideStoryMode': True, 'hideFreeplay': False,
    },
}


def port_week_and_lists(songs, stages, characters, week_name='world1'):
    week_path = os.path.join(SHARED, 'weeks', week_name + '.json')
    if os.path.exists(week_path):
        with open(week_path, encoding='utf-8') as f:
            week = json.load(f)
    else:
        week = json.loads(json.dumps(WEEK_TEMPLATES[week_name]))
    for title, icon, color in songs:
        folder = title.lower().replace(' ', '-')
        if not any(entry[0].lower().replace(' ', '-') == folder for entry in week['songs']):
            week['songs'].append([title, icon, color])
    with open(week_path, 'w', encoding='utf-8', newline='\n') as f:
        f.write(json.dumps(week, indent='\t', ensure_ascii=False) + '\n')
    for stage in stages:
        add_to_list('data/stageList.txt', stage)
    for name in characters:
        add_to_list('data/characterList.txt', name)


# ---------------------------------------------------------------- endless-us (MAJIN)
ENDLESS_CHARACTERS = {'bf m': 'endless-us-bf', 'majin': 'endless-us-majin'}
ENDLESS_CHARACTER_IMAGES = {'characters/BOYFRIEND': 'characters/endless-us/bf', 'characters/USendless': 'characters/endless-us/majin'}
ENDLESS_ICONS = {'bf': 'endless-us-bf', 'majin': 'endless-us-majin'}
ENDLESS_STAGE_IMAGES = ['bg', '33', '3', '22', '2', '11', '1', 'a', 'three', 'two', 'one', 'gofun']
ENDLESS_SHADERS = ['chromabber', 'brightness', 'blackwhite', 'DropShadowShader']


def port_endless_stage(mod):
    stage = mod.json('contents/MAJIN/stages/majin.json')
    stage['directory'] = ''
    stage.pop('preload', None)
    stage.pop('_editorMeta', None)
    for obj in stage['objects']:
        if 'image' in obj:
            obj['image'] = obj['image'].replace('majin/', 'endless-us/stage/', 1)
    write_json('stages/majin.json', stage)

    lua = mod.text('contents/MAJIN/stages/majin.lua')
    lua = re.sub(r'path = "majin/', 'path = "endless-us/stage/', lua)
    lua = replace_once(lua, "playSound('sonic sfx', 0.8, 'USSpin')", "playSound('endless-us/sonic sfx', 0.8, 'USSpin')", 'majin.lua')
    write('stages/majin.lua', lua.replace('\r\n', '\n'))
    for name in ENDLESS_STAGE_IMAGES:
        port_image(mod, 'contents/MAJIN/images/majin/' + name, 'endless-us/stage/' + name)


def port_endless_scripts(mod):
    out = 'data/endless-us/'
    write(out + 'script.lua', mod.text('contents/MAJIN/data/endless-us/script.lua').replace('\r\n', '\n'))
    # evento propio de la cancion (en custom_events/ seria global)
    lua = mod.text('contents/MAJIN/custom_events/changenoteSkin.lua').replace('\r\n', '\n')
    lua = lua.replace("'noteSkins/NOTE_assets_ENDLESS'", "'endless-us/noteSkins/NOTE_assets_ENDLESS'")
    lua = lua.replace("'noteSkins/'..", "'endless-us/noteSkins/'..")
    write(out + 'event-changenoteskin.lua', lua)
    write(out + 'events.json', mod.read('contents/MAJIN/data/endless-us/events.json'))
    for name in ENDLESS_SHADERS:
        write('shaders/endless-us-%s.frag' % name, mod.read('contents/MAJIN/shaders/%s.frag' % name))
    port_image(mod, 'contents/MAJIN/images/noteSkins/NOTE_assets_ENDLESS', 'endless-us/noteSkins/NOTE_assets_ENDLESS')
    write('sounds/endless-us/sonic sfx.ogg', mod.read('contents/MAJIN/sounds/sonic sfx.ogg'))


def port_endless_game_over(mod):
    """Game over de endless-us: el BF muerto general del mod (atlas "game over"), los majins y sus sonidos."""
    port_atlas(mod, 'assets/shared/images/characters/game over', 'characters/endless-us/bf-dead')
    soften_glow('characters/endless-us/bf-dead')
    data = mod.json('assets/shared/characters/bf-dead.json')
    data['image'] = 'characters/endless-us/bf-dead'
    data['healthicon'] = 'endless-us-bf'
    data.pop('_editor_isPlayer', None)
    convert_atlas_offsets(data, data['image'])
    write_json('characters/endless-us-bf-dead.json', data)
    port_atlas(mod, 'contents/MAJIN/images/gameovers/us/us', 'endless-us/gameover/us')
    soften_glow('endless-us/gameover/us')
    port_image(mod, 'contents/MAJIN/images/gameovers/us/evil majin', 'endless-us/gameover/evil majin')
    port_image(mod, 'contents/MAJIN/images/hud/blueVg', 'endless-us/hud/blueVg')
    write('sounds/endless-us/death.ogg', mod.read('contents/MAJIN/sounds/deathSounds/endless-us-sfx.ogg'))
    for name in ('firstLOOK', 'secondLOOK'):
        write('sounds/endless-us/%s.ogg' % name, mod.read('contents/MAJIN/sounds/deathSounds/%s.ogg' % name))
    write('music/endless-us/gameOver.ogg', mod.read('contents/MAJIN/music/deathSongs/endless-us.ogg'))
    write('music/endless-us/gameOverEnd.ogg', mod.read('contents/MAJIN/music/gameOverEnd.ogg'))


def port_common(mod):
    """Lo que usan las dos canciones: skin de notas, splashes (noteSplashGlobal.lua) y la fuente de la cuenta atras."""
    port_image(mod, 'assets/shared/images/noteSkins/NOTENORMAL_assets', 'sonic_exe/NOTENORMAL_assets')
    for name in ('noteSplashes', 'noteSplashes-endless-us', 'holds/noteSplashesHOLD', 'holds/noteSplashesHOLD-endless-us'):
        port_image(mod, 'contents/images/exeSplashes/' + name, 'sonic_exe/splashes/' + name)
    # las fuentes van compiladas como clases (no como recursos), pero el mod deja una copia en disco
    with open(os.path.join(mod.root, 'assets', 'fonts', 'SonicCD.ttf'), 'rb') as f:
        write(os.path.join(ROOT, 'assets', 'fonts', 'SonicCD.ttf'), f.read())


# ---------------------------------------------------------------- pantalla de inicio de chaos
# El mod no trae pantalla de inicio para chaos (la de endless es un circulo lila y ENDLESS ACT con el
# infinito). El usuario quiso la de endless en amarillo: el circulo es el de endless con el tono girado
# al oro, y el texto, CHAOS ACT 1 con letras de otras pantallas del mod (todas usan la misma letra).
START_SHADOW = 7  # la sombra negra de cada letra del titulo se sale por la derecha y por abajo


def start_screen(mod, name, part):
    """Una pantalla de inicio del mod a pantalla completa (1280x720, con su margen) como array RGBA."""
    data = mod.image('contents/images/StartScreens/%s/%s' % (name, part))
    return np.array(Image.open(io.BytesIO(data)).convert('RGBA'))


def start_title(a):
    """Filas del titulo (las letras blancas) y la caja en x de cada letra."""
    white = (a[..., 0] > 235) & (a[..., 1] > 235) & (a[..., 2] > 235) & (a[..., 3] > 200)
    rows = set(np.nonzero(white.sum(axis=1) > 3)[0].tolist())
    y0 = y1 = min(rows)
    while y1 + 1 in rows:
        y1 += 1
    cols = white[y0:y1 + 1].any(axis=0)
    letters, start = [], None
    for x, c in enumerate(cols):
        if c and start is None:
            start = x
        elif not c and start is not None:
            letters.append((start, x))
            start = None
    return y0, y1 + 1, letters


def start_letter(a, index):
    """Una letra del titulo con su sombra: el trozo, la fila de su base dentro de el y su ancho."""
    y0, y1, letters = start_title(a)
    x0, x1 = letters[index]
    right = x1 + START_SHADOW
    if index + 1 < len(letters):
        right = min(right, letters[index + 1][0] - 1)
    return a[y0 - 3:y1 + START_SHADOW, x0 - 2:right].copy(), y1 - (y0 - 3), x1 - x0


def paste_rgba(dst, piece, x, y):
    """Pega `piece` encima de `dst` en (x, y), mezclando bien tambien sobre lo transparente."""
    h, w = piece.shape[:2]
    region = dst[y:y + h, x:x + w]
    src_a = piece[..., 3:4].astype(np.float32) / 255
    dst_a = region[..., 3:4].astype(np.float32) / 255
    out_a = src_a + dst_a * (1 - src_a)
    rgb = piece[..., :3] * src_a + region[..., :3] * dst_a * (1 - src_a)
    region[..., :3] = np.where(out_a > 0, rgb / np.maximum(out_a, 1e-6), 0).astype(np.uint8)
    region[..., 3] = (out_a[..., 0] * 255).astype(np.uint8)


def golden(a):
    """El circulo de endless en amarillo: relleno lila -> amarillo y borde azul -> naranja."""
    out = a.copy()
    for y, x in zip(*np.nonzero(a[..., 3])):
        h, s, v = colorsys.rgb_to_hsv(*(a[y, x, :3] / 255.0))
        rgb = colorsys.hsv_to_rgb(0.14 if h > 0.66 else 0.09, min(1.0, s * 1.9), min(1.0, v * 1.05))
        out[y, x, :3] = [int(c * 255) for c in rgb]
    return out


def port_chaos_start_screen(mod):
    """CHAOS ACT 1 sobre la pantalla de HEDGE (tambien de cinco letras; su ACT 1 se queda): C y S de
    CYCLES, H y A de HAZE y O de TOO SLOW, alineadas por la base, con el halo blanco de las originales."""
    text = start_screen(mod, 'hedge', 'text')
    y0, y1, letters = start_title(text)
    text[y0 - 12:y1 + START_SHADOW + 12, letters[0][0] - 12:letters[-1][1] + START_SHADOW + 12] = 0
    title = np.zeros_like(text)
    x, gap = letters[0][0], letters[1][0] - letters[0][1]
    for name, index in [('cycles', 0), ('haze', 0), ('haze', 1), ('too-slow', 1), ('cycles', 5)]:
        piece, base, width = start_letter(start_screen(mod, name, 'text'), index)
        paste_rgba(title, piece, x - 2, y1 - base)
        x += width + gap
    white = (title[..., 0] > 235) & (title[..., 3] > 200)
    halo = np.array(Image.fromarray((white * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(5)))
    glow = np.zeros_like(text)
    glow[..., :3] = (255, 255, 236)
    glow[..., 3] = (halo.astype(np.float32) * 0.55).astype(np.uint8)
    paste_rgba(text, glow, 0, 0)
    paste_rgba(text, title, 0, 0)
    write('images/chaos/StartScreen/text.png', png_bytes(text))
    write('images/chaos/StartScreen/circle.png', png_bytes(golden(start_screen(mod, 'endless-us', 'circle'))))


def png_bytes(a):
    out = io.BytesIO()
    Image.fromarray(a).save(out, 'PNG', optimize=True)
    return out.getvalue()


def port_chaos(mod):
    notes, events = port_chart(mod, 'contents/FLEETWAY/data/chaos/chaos.json', 'chaos', CHAOS_CHARACTERS, 'fleetw',
                               'sonic_exe/NOTENORMAL_assets', {
                                   # gameOver.hx del mod (bffleet-dead, laser_moment y la musica de FLEETWAY)
                                   'gameOverChar': 'chaos-bf-dead', 'gameOverSound': 'chaos/laser_moment',
                                   'gameOverLoop': 'chaos/gameOver', 'gameOverEnd': 'chaos/gameOverEnd'})
    stage = mod.json('contents/FLEETWAY/stages/fleetw.json')
    stage.update({'stageUI': 'normal', 'camera_boyfriend': [0, 0], 'camera_opponent': [0, 0], 'camera_girlfriend': [0, 0], 'camera_speed': 1})
    write_json('stages/fleetw.json', stage)
    for name in ('cameraSettings.json', 'lyrics.json', 'healthProps.json'):
        write('data/chaos/' + name, mod.read('contents/FLEETWAY/data/chaos/' + name))
    port_characters(mod, 'FLEETWAY', CHAOS_CHARACTERS, CHAOS_CHARACTER_IMAGES, CHAOS_ICONS)
    for old, new in CHAOS_IMAGES.items():
        port_image(mod, 'contents/FLEETWAY/images/' + old, new)
    for old, new in CHAOS_ATLASES.items():
        port_atlas(mod, 'contents/FLEETWAY/images/' + old, new)
    for name in CHAOS_SOUNDS:
        write('sounds/chaos/%s.ogg' % name, mod.read('contents/FLEETWAY/sounds/%s.ogg' % name))
    for name in ('gameOver', 'gameOverEnd'):
        write('music/chaos/%s.ogg' % name, mod.read('contents/FLEETWAY/music/%s.ogg' % name))
    port_chaos_start_screen(mod)
    port_audio(mod, 'FLEETWAY', 'chaos', ['Inst.ogg', 'Voices.ogg', 'Voices-Opponent.ogg'])
    print('chaos: %d notas, %d eventos' % (notes, events))


def port_endless(mod):
    notes, events = port_chart(mod, 'contents/MAJIN/data/endless-us/endless-us.json', 'endless-us', ENDLESS_CHARACTERS, 'majin',
                               'sonic_exe/NOTENORMAL_assets', {
                                   # raimbow death screens.hx del mod (bf-dead general y los sonidos de MAJIN)
                                   'gameOverChar': 'endless-us-bf-dead', 'gameOverSound': 'endless-us/death',
                                   'gameOverLoop': 'endless-us/gameOver', 'gameOverEnd': 'endless-us/gameOverEnd'})
    for name in ('cameraSettings.json', 'healthProps.json'):
        write('data/endless-us/' + name, mod.read('contents/MAJIN/data/endless-us/' + name))
    port_characters(mod, 'MAJIN', ENDLESS_CHARACTERS, ENDLESS_CHARACTER_IMAGES, ENDLESS_ICONS)
    port_endless_stage(mod)
    port_endless_scripts(mod)
    port_endless_game_over(mod)
    port_image(mod, 'contents/MAJIN/images/hud/hud_majin', 'endless-us/hud/hud_majin')
    for name in ('circle', 'text'):
        port_image(mod, 'contents/images/StartScreens/endless-us/' + name, 'endless-us/StartScreen/' + name)
    port_audio(mod, 'MAJIN', 'endless-us', ['Inst.ogg', 'Voices.ogg'])
    print('endless-us: %d notas, %d eventos (+ events.json)' % (notes, events))


# ---------------------------------------------------------------- endless-jp (MAJIN)
# Mismo mod que endless-us; escenario "mazin" (no "majin"). Su logica (stages/mazin.hx, data/endless-jp/
# shaders.lua y gameOver.hx) va en MazinStage.hx. Se quedan en Lua modchart.lua (solo funciones de Psych) y el
# evento "sign". custom_events/mazinEvents.lua no se trae: tocaba sprites que ya no existen (sky, city...),
# los cambios de fondo los hace mazin.hx.
ENDLESS_JP_CHARACTERS = {'bf jp': 'endless-jp-bf', 'mazin': 'endless-jp-mazin'}
ENDLESS_JP_CHARACTER_IMAGES = {'characters/BFJP': 'characters/endless-jp/bf', 'characters/MAZIN JP': 'characters/endless-jp/mazin'}
ENDLESS_JP_ICONS = {'bfjp': 'endless-jp-bf', 'mazin': 'endless-jp-mazin'}
# capas de newBG (cielo, focos, isla, ciudad, suelo), la sala de las teles (bg-2) y los carteles del evento "sign"
ENDLESS_JP_STAGE_IMAGES = ['newBG/1', 'newBG/2', 'newBG/3', 'newBG/4', 'newBG/5', 'bg-2', 'futureSign', 'pastSign']

# custom_events/sign.lua del mod con las rutas propias. Cambio: en el mod, onTweenCompleted reaccionaba a todos
# los tweens que empiezan por "sign" (tambien los del angulo y la escala, y los de salida) e intentaba mover
# objetos que no existen ("signfuture89600a"...): en debug llenaba la consola de avisos. Aqui solo reacciona al
# tween de subida, y al acabar el de salida borra el cartel (en el mod se quedaba fuera de la pantalla).
SIGN_LUA = """-- Evento "sign" de endless-jp (custom_events/sign.lua de Vs Sonic.exe): un cartel "Future" o "Past" sube
-- desde abajo hasta el centro de la pantalla en 2 pulsos, girando y encogiendo, y se va por arriba en otros 2.
function onEvent(n, v1)
	if n == 'sign' then
		local trg = 'sign'..v1..math.floor(getSongPosition())
		local time = crochet / (1000 / 2) / playbackRate
		makeLuaSprite(trg, 'endless-jp/stage/'..v1..'Sign')
		setObjectCamera(trg, 'hud')
		scaleObject(trg, 0.75, 0.75, false)
		screenCenter(trg)
		setProperty(trg..'.angle', 10)
		setProperty(trg..'.y', screenHeight)
		doTweenY(trg, trg, (screenHeight - getProperty(trg..'.height')) / 2, time, 'cubeOut')
		doTweenAngle(trg..'a', trg, 0, time, 'cubeOut')
		doTweenX(trg..'x', trg..'.scale', 0.5, time, 'cubeOut')
		doTweenY(trg..'y', trg..'.scale', 0.5, time, 'cubeOut')
		addLuaSprite(trg, true)
	end
end

function onTweenCompleted(t)
	if string.match(t, '^sign%a+%d+$') then
		local time = crochet / (1000 / 2) / playbackRate
		doTweenY(t..'out', t, -getProperty(t..'.height'), time, 'expoIn')
		doTweenAngle(t..'outa', t, -10, time, 'expoIn')
		doTweenX(t..'outx', t..'.scale', 0.75, time, 'expoIn')
		doTweenY(t..'outy', t..'.scale', 0.75, time, 'expoIn')
		return
	end
	local gone = string.match(t, '^(sign%a+%d+)out$')
	if gone then removeLuaSprite(gone, true) end
end
"""


def port_endless_jp_stage(mod):
    stage = mod.json('contents/MAJIN/stages/mazin.json')
    stage['directory'] = ''
    stage.pop('preload', None)
    stage.pop('_editorMeta', None)
    write_json('stages/mazin.json', stage)
    for name in ENDLESS_JP_STAGE_IMAGES:
        port_image(mod, 'contents/MAJIN/images/mazin/' + name, 'endless-jp/stage/' + name)
    # el anuncio que sale en la tele de bg-2 (720x480, sin audio); el mod lo cargaba desde images/
    write(os.path.join(ROOT, 'assets', 'videos', 'endless-jp', 'commercial.mp4'), mod.read('contents/MAJIN/images/mazin/commercial.mp4'))


def port_endless_jp_scripts(mod):
    out = 'data/endless-jp/'
    for name in ('cameraSettings.json', 'healthProps.json'):
        write(out + name, mod.read('contents/MAJIN/data/endless-jp/' + name))
    write(out + 'modchart.lua', mod.text('contents/MAJIN/data/endless-jp/modchart.lua').replace('\r\n', '\n'))
    write(out + 'event-sign.lua', SIGN_LUA)
    port_image(mod, 'contents/MAJIN/images/noteSkins/NOTE_assetsJP', 'endless-jp/noteSkins/NOTE_assetsJP')
    for name in ('noteSplashes-endless-jp', 'holds/noteSplashesHOLD-endless-jp'):
        port_image(mod, 'contents/images/exeSplashes/' + name, 'sonic_exe/splashes/' + name)


def port_endless_jp_game_over(mod):
    """data/endless-jp/gameOver.hx: mosaico de BF (2), el titulo (1) y su brillo (11); ojojojo y la musica de MAJIN.
    El BF muerto es el bf-dead general del mod (como en endless-us), escondido: solo marca cuando empieza el bucle."""
    for name in ('1', '2', '11'):
        port_image(mod, 'contents/MAJIN/images/gameovers/jp/' + name, 'endless-jp/gameover/' + name)
    write('sounds/endless-jp/ojojojo.ogg', mod.read('contents/MAJIN/sounds/ojojojo.ogg'))
    for name in ('gameOver', 'gameOverEnd'):
        write('music/endless-jp/%s.ogg' % name, mod.read('contents/MAJIN/music/%s.ogg' % name))


# Carteles Future/Past (revision del usuario, 16/12/2026). En el mod cada cartel sube en 2 pulsos y se va en otros 2, asi
# que ya no se ve cuando se canta la palabra, que va con el cambio de fondo (1,6 s despues del evento). Aqui el evento se
# retrasa 2 pulsos: el cartel llega al centro justo en la palabra. Y el de 140,8 s decia "past", pero a los 142,4 s se
# canta lo mismo que a los 91,2 s (el "future" del primero; comparado en el espectrograma de Voices.ogg) y el fondo
# pasa otra vez a la sala de las teles ("cfbg", el futuro): aqui es "future".
SIGN_FIXES = {140800: 'future'}


def fix_endless_jp_signs(path=None):
    path = path or os.path.join(SHARED, 'data', 'endless-jp', 'endless-jp-hard.json')
    with open(path, encoding='utf-8-sig') as f:
        chart = json.load(f)
    song = chart['song'] if isinstance(chart.get('song'), dict) else chart
    delay = 2 * 60000 / song['bpm']
    signs, kept = [], []
    for time, group in song.get('events', []):
        rest = [e for e in group if e[0] != 'sign']
        signs += [(time, e) for e in group if e[0] == 'sign']
        if rest:
            kept.append([time, rest])
    if not signs or any(abs(t - (140800 + delay)) < 1 for t, _ in signs):
        return 0  # ya arreglado
    for time, e in signs:
        new = [e[0], SIGN_FIXES.get(round(time), e[1]), e[2]]
        at = round(time + delay, 4)
        group = next((g for g in kept if abs(g[0] - at) < 0.5), None)
        if group:
            group[1].append(new)
        else:
            kept.append([at, [new]])
    kept.sort(key=lambda g: g[0])
    song['events'] = kept
    write(path, json.dumps(chart, indent='\t', ensure_ascii=False) + '\n')
    return len(signs)


def port_endless_jp(mod):
    notes, events = port_chart(mod, 'contents/MAJIN/data/endless-jp/endless-jp.json', 'endless-jp', ENDLESS_JP_CHARACTERS, 'mazin',
                               'endless-jp/noteSkins/NOTE_assetsJP', {
                                   # gameOver.hx del mod: bf-dead general (el de endless-us), ojojojo y la musica de MAJIN
                                   'gameOverChar': 'endless-us-bf-dead', 'gameOverSound': 'endless-jp/ojojojo',
                                   'gameOverLoop': 'endless-jp/gameOver', 'gameOverEnd': 'endless-jp/gameOverEnd'})
    fix_endless_jp_signs()
    port_characters(mod, 'MAJIN', ENDLESS_JP_CHARACTERS, ENDLESS_JP_CHARACTER_IMAGES, ENDLESS_JP_ICONS)
    port_endless_jp_stage(mod)
    port_endless_jp_scripts(mod)
    port_endless_jp_game_over(mod)
    for name in ('circle', 'text'):
        port_image(mod, 'contents/images/StartScreens/endless-jp/' + name, 'endless-jp/StartScreen/' + name)
    port_audio(mod, 'MAJIN', 'endless-jp', ['Inst.ogg', 'Voices.ogg'])
    print('endless-jp: %d notas, %d eventos' % (notes, events))


# ---------------------------------------------------------------- found-you (NORMALCD)
# Escenario "ncd". Todo lo que el mod tenia en scripts (stages/ncd.lua y ncd.hx, data/found-you/shaders.lua,
# gameOver.hx, amyIcon.lua y fakeCountdown.lua, custom_events/ScreenBorders.lua, la pantalla de inicio "card" de
# scripts/StartScreen.lua y la parte de NORMALCD de customHealthBar.lua y noteSplashGlobal.lua) va en
# NCDStage.hx: no se copia ningun Lua. Las notas "BF Sing" y "BF and GF Sing" (compiladas en el exe) tambien.
FOUND_YOU_CHARACTERS = {'metal': 'found-you-metal', 'normal': 'found-you-normal', 'amy': 'found-you-amy'}
FOUND_YOU_CHARACTER_IMAGES = {  # los tres son atlas de Animate
    'characters/metal': 'characters/found-you/metal',
    'characters/normalcd': 'characters/found-you/normal',
    'characters/amycd': 'characters/found-you/amy',
}
FOUND_YOU_ICONS = {'metal': 'found-you-metal', 'normal': 'found-you-normal', 'amy': 'found-you-amy'}
# fondo de ncd.lua (bg/foreground y bg/tv no los usa: la tele es el atlas characters/tv)
FOUND_YOU_STAGE_IMAGES = ['bg', 'bg2', 'char1', 'char2', 'doorbangin', 'glow', 'shadow', 'shadow2']
FOUND_YOU_STAGE_ATLASES = {'characters/tv': 'found-you/stage/tv', 'characters/robot': 'found-you/stage/robot'}
# gameOver.hx: Normal riendose (Sparrow), el bucle y el boton de reintentar ("game over atlas" no se usa)
FOUND_YOU_GAME_OVER_IMAGES = {'normal cd': 'normal-cd', 'loop': 'loop', 'retry': 'retry'}
# shaders.lua: los cinco de NORMALCD y pixelsplash, que esta en contents/shaders (global del mod)
FOUND_YOU_SHADERS = {'contents/NORMALCD/shaders/' + n: n for n in ('chromabber', 'blackwhite', 'brightness', 'wavyDistortion', 'DropShadowShader')}
FOUND_YOU_SHADERS['contents/shaders/pixelsplash'] = 'pixelsplash'


def port_found_you(mod):
    notes, events = port_chart(mod, 'contents/NORMALCD/data/found-you/found-you.json', 'found-you', FOUND_YOU_CHARACTERS, 'ncd',
                               # el chart no trae arrowSkin: el mod usaba su skin por defecto (noteSkins/NOTE_assets)
                               'sonic_exe/NOTE_assets', {
                                   'gfVersion': 'found-you-amy',
                                   # gameOver.hx: BF muerto general del mod (escondido: solo marca cuando empieza el
                                   # bucle; es el de endless-us), su sonido die.ogg y la musica de NORMALCD
                                   'gameOverChar': 'endless-us-bf-dead', 'gameOverSound': 'found-you/die',
                                   'gameOverLoop': 'found-you/gameOver', 'gameOverEnd': 'found-you/gameOverEnd'})
    stage = mod.json('contents/NORMALCD/stages/ncd.json')
    stage.update({'stageUI': 'normal', 'camera_boyfriend': [0, 0], 'camera_opponent': [0, 0], 'camera_girlfriend': [0, 0], 'camera_speed': 1})
    write_json('stages/ncd.json', stage)
    for name in ('cameraSettings.json', 'lyrics.json', 'events.json'):
        write('data/found-you/' + name, mod.read('contents/NORMALCD/data/found-you/' + name))

    port_characters(mod, 'NORMALCD', FOUND_YOU_CHARACTERS, FOUND_YOU_CHARACTER_IMAGES, FOUND_YOU_ICONS)
    for name in FOUND_YOU_STAGE_IMAGES:
        port_image(mod, 'contents/NORMALCD/images/bg/' + name, 'found-you/stage/' + name)
    for old, new in FOUND_YOU_STAGE_ATLASES.items():
        port_atlas(mod, 'contents/NORMALCD/images/' + old, new)
    port_image(mod, 'contents/images/VG', 'found-you/VG')  # la vineta de "activateVignette"
    # pantalla de inicio "card" de StartScreen.lua (pixel art: se dibuja a x3)
    port_image(mod, 'contents/images/StartScreens/cardBar', 'found-you/StartScreen/cardBar')
    port_image(mod, 'contents/images/StartScreens/cardText-normalcd', 'found-you/StartScreen/cardText')
    for old, new in FOUND_YOU_GAME_OVER_IMAGES.items():
        port_image(mod, 'contents/NORMALCD/images/characters/' + old, 'found-you/gameover/' + new)

    for src, name in FOUND_YOU_SHADERS.items():
        write('shaders/found-you-%s.frag' % name, mod.read(src + '.frag'))
    # noteSplashGlobal.lua: found-you no esta en su lista, asi que usa la de por defecto (BloodSplash)
    for name in ('BloodSplash', 'holds/BloodSplashHOLD'):
        port_image(mod, 'contents/images/exeSplashes/' + name, 'sonic_exe/splashes/' + name)
    port_image(mod, 'assets/shared/images/noteSkins/NOTE_assets', 'sonic_exe/NOTE_assets')

    write('sounds/found-you/die.ogg', mod.read('contents/NORMALCD/sounds/die.ogg'))
    for i in range(1, 8):
        write('sounds/found-you/voicelines/cd%d.ogg' % i, mod.read('contents/NORMALCD/sounds/voicelines/cd%d.ogg' % i))
    for name in ('gameOver', 'gameOverEnd'):
        write('music/found-you/%s.ogg' % name, mod.read('contents/NORMALCD/music/%s.ogg' % name))
    port_audio(mod, 'NORMALCD', 'found-you', ['Inst.ogg', 'Voices.ogg', 'Voices-Opponent.ogg'])
    print('found-you: %d notas, %d eventos (+ events.json)' % (notes, events))


# ---------------------------------------------------------------- menu de pausa
# La pausa del mod va compilada en el exe (states.substates.PauseSubState, sin script): solo quedan sus
# imagenes (pixel art: titulo PAUSE, panel negro con borde en sierra, opciones, raya de la elegida y un
# Sonic en miniatura por cancion), su musica y los sonidos de menu. substates/SonicPauseSubState.hx la rehace.
PAUSE_IMAGES = ['pauseText', 'pauseText-normal', 'separator', 'selected', 'continue', 'restart', 'options', 'exit']
# cancion -> mini-sonics/<nombre> del mod. endless-jp-2 (Sonic en una tele) no es una cancion: MazinStage lo
# pone mientras sale el anuncio (suposicion: la pausa del mod va compilada y no se sabe cuando lo usaba)
PAUSE_MINIS = {'chaos': 'chaos', 'endless-us': 'endless-us', 'endless-jp': 'endless-jp', 'endless-jp-2': 'endless-jp-2',
               'found-you': 'found-you', 'prey': 'prey'}
PAUSE_SOUNDS = {'assets/shared/sounds/scrollMenu.ogg': 'scrollMenu', 'assets/shared/sounds/confirmMenu.ogg': 'confirmMenu',
                'assets/shared/sounds/cancelMenu.ogg': 'cancelMenu'}


def port_pause(mod):
    for name in PAUSE_IMAGES:
        port_image(mod, 'assets/exe/pause/' + name, 'sonic_exe/pause/' + name)
    for song, mini in PAUSE_MINIS.items():
        port_image(mod, 'assets/exe/pause/mini-sonics/' + mini, 'sonic_exe/pause/mini/' + song)
    write('music/sonic_exe/pause.ogg', mod.read('assets/exe/music/pause.ogg'))
    for asset, name in PAUSE_SOUNDS.items():
        write('sounds/sonic_exe/%s.ogg' % name, mod.read(asset))


def main():
    if not os.path.isdir(SRC):
        raise SystemExit('No existe la carpeta del mod: ' + SRC)
    mod = Mod(SRC)
    port_pause(mod)
    if '--pause' in sys.argv:
        print('Vs Sonic.exe: pausa, %d archivos' % len(set(copied)))
        return
    only = next((a.split('=', 1)[1].split(',') for a in sys.argv[1:] if a.startswith('--only=')), None)

    def wanted(song):
        return only is None or song in only

    if wanted('chaos') or wanted('endless-us'):
        port_common(mod)
    if wanted('chaos'):
        port_chaos(mod)
    if wanted('endless-us'):
        port_endless(mod)
    if wanted('chaos') or wanted('endless-us'):
        port_week_and_lists(
            [('Chaos', 'chaos-fleetway', [146, 113, 253]), ('Endless US', 'endless-us-majin', [0, 15, 255])],
            ['fleetw', 'majin'],
            list(CHAOS_CHARACTERS.values()) + list(ENDLESS_CHARACTERS.values()) + ['endless-us-bf-dead'])
    if wanted('endless-jp'):
        # usa el BF muerto de endless-us (endless-us-bf-dead): tiene que estar ya importado
        port_endless_jp(mod)
        port_week_and_lists([('Endless JP', 'endless-jp-mazin', [66, 113, 253])], ['mazin'],
                            list(ENDLESS_JP_CHARACTERS.values()), 'fp_sonic_exe')
    if wanted('found-you'):
        # su game over usa el BF muerto de endless-us (endless-us-bf-dead): tiene que estar ya importado
        port_found_you(mod)
        port_week_and_lists([('Found You', 'found-you-normal', [146, 113, 253])], ['ncd'],
                            list(FOUND_YOU_CHARACTERS.values()), 'fp_sonic_exe')
    total = sum(os.path.getsize(path) for path in set(copied))
    print('Vs Sonic.exe: %d archivos, %.1f MB' % (len(set(copied)), total / 1048576))


if __name__ == '__main__':
    main()
