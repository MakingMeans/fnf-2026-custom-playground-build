"""Dibuja animaciones de un atlas de Adobe Animate (Animation.json + spritemap1) y las deja en un atlas Sparrow (25/12/2026, Star Gamble).

Nuestro flxanimate carga un atlas por sprite (con su textura y su arbol de simbolos). Cuando un mod reparte un personaje en muchas capas del
mismo atlas (el BF que corre de Star Gamble: cinco sprites a la vez) o solo se ven a un tamano mucho menor, sale mas barato dibujar aqui cada
fotograma y usar un Sparrow normal, del que salen todos los sprites.

    lib = Library(carpeta)
    lib.bounds('Normal/BF Idle Top')          -> (x0, y0, x1, y1) de toda la animacion, en coordenadas del simbolo
    lib.render('Normal/BF Idle Top', 3, 0.7)  -> (imagen, x, y): el fotograma 3 al 70 %, y donde va su esquina (tambien al 70 %)
    write_atlas(png, xml, entries)            entries: [(nombre, imagen, x, y, ancho, alto)] sobre un lienzo comun de ancho x alto

Sin mascaras ni filtros (Star Gamble no los usa; si aparecen, avisa). Colores: AD, CA y T.
"""
import hashlib
import json
import math
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import atlas_tools as at  # noqa: E402

Image.MAX_IMAGE_PIXELS = None


def _json(path):
    with open(path, encoding='utf-8-sig') as f:
        return json.load(f)


def _matrix(node):
    if 'MX' in node:
        return tuple(node['MX'])
    m = node['M3D']
    if isinstance(m, dict):
        return m['m00'], m['m01'], m['m10'], m['m11'], m['m30'], m['m31']
    return m[0], m[1], m[4], m[5], m[12], m[13]


def _mul(p, c):
    """p despues de c: primero la matriz del hijo y luego la del padre."""
    a, b, cc, d, tx, ty = p
    a2, b2, c2, d2, tx2, ty2 = c
    return a * a2 + cc * b2, b * a2 + d * b2, a * c2 + cc * d2, b * c2 + d * d2, a * tx2 + cc * ty2 + tx, b * tx2 + d * ty2 + ty


def _color(node):
    """(multiplicadores RGBA, sumas RGBA) de un efecto de color."""
    if not node:
        return None
    kind = node['M']
    if kind == 'CA':
        return (1, 1, 1, node['AM']), (0, 0, 0, 0)
    if kind == 'T':
        k, c = node['TM'], node['TC'].lstrip('#')
        rgb = [int(c[i:i + 2], 16) for i in (0, 2, 4)]
        return (1 - k, 1 - k, 1 - k, 1), tuple(v * k for v in rgb) + (0,)
    if kind == 'AD':
        return (node['RM'], node['GM'], node['BM'], node['AM']), (node['RO'], node['GO'], node['BO'], node['AO'])
    if kind == 'CBRT':
        k = node['BRT']
        return ((1 - abs(k),) * 3 + (1,)), ((255 * k if k > 0 else 0,) * 3 + (0,))
    raise SystemExit('Efecto de color sin portar: %s' % node)


def _join(outer, inner):
    if outer is None:
        return inner
    if inner is None:
        return outer
    (m1, o1), (m2, o2) = outer, inner
    return tuple(a * b for a, b in zip(m1, m2)), tuple(b * m + a for a, b, m in zip(o1, o2, m1))


class Library:
    def __init__(self, folder):
        self.folder = folder
        data = _json(os.path.join(folder, 'Animation.json'))
        self.symbols = {s['SN']: s['TL'] for s in data['SD']['S']}
        self.main = data['AN']['SN']
        self.symbols[self.main] = data['AN']['TL']
        sheet = _json(os.path.join(folder, 'spritemap1.json'))
        image = Image.open(os.path.join(folder, sheet['meta']['image'])).convert('RGBA')
        self.sprites = {}
        for entry in sheet['ATLAS']['SPRITES']:
            s = entry['SPRITE']
            piece = image.crop((s['x'], s['y'], s['x'] + s['w'], s['y'] + s['h']))
            self.sprites[s['name']] = piece.transpose(Image.ROTATE_90) if s.get('rotated') else piece

    def labels(self, symbol=None):
        """Las etiquetas de la linea de tiempo: {nombre: (inicio, duracion)}."""
        return {fr['N']: (fr['I'], fr['DU']) for layer in self.symbols[symbol or self.main]['L'] for fr in layer['FR'] if 'N' in fr}

    def length(self, symbol):
        return max(fr['I'] + fr['DU'] for layer in self.symbols[symbol]['L'] for fr in layer['FR'])

    def parts(self, symbol, frame, matrix=(1, 0, 0, 1, 0, 0), color=None):
        """Las piezas del fotograma, de atras a delante: [(nombre, matriz, color)]."""
        out = []
        for layer in reversed(self.symbols[symbol]['L']):
            for fr in layer['FR']:
                if not fr['I'] <= frame < fr['I'] + fr['DU']:
                    continue
                for element in fr['E']:
                    if 'ASI' in element:
                        node = element['ASI']
                        out.append((node['N'], _mul(matrix, _matrix(node)), color))
                        continue
                    node = element['SI']
                    if node.get('F'):
                        raise SystemExit('Filtro sin portar en ' + symbol)
                    count, first, local = self.length(node['SN']), node.get('FF', 0), frame - fr['I']
                    loop = node.get('LP', 'LP')
                    index = first if loop == 'SF' else min(first + local, count - 1) if loop == 'PO' else (first + local) % count
                    out += self.parts(node['SN'], index, _mul(matrix, _matrix(node)), _join(color, _color(node.get('C'))))
        return out

    def _box(self, parts):
        xs, ys = [], []
        for name, m, color in parts:
            if color is not None and color[0][3] == 0:
                continue
            w, h = self.sprites[name].size
            for x, y in ((0, 0), (w, 0), (0, h), (w, h)):
                xs.append(m[0] * x + m[2] * y + m[4])
                ys.append(m[1] * x + m[3] * y + m[5])
        return (min(xs), min(ys), max(xs), max(ys)) if xs else None

    def bounds(self, symbol, frames=None):
        """La caja de todos sus fotogramas (la que usa flixel-animate para colocar el sprite)."""
        boxes = [self._box(self.parts(symbol, f)) for f in (frames or range(self.length(symbol)))]
        boxes = [b for b in boxes if b]
        return min(b[0] for b in boxes), min(b[1] for b in boxes), max(b[2] for b in boxes), max(b[3] for b in boxes)

    def render(self, symbol, frame, scale=1.0, size=(1.0, 1.0)):
        """(imagen, x, y) del fotograma a `scale`; x, y: su esquina respecto al punto 0,0 del simbolo, ya a esa escala. None si esta vacio."""
        parts = self.parts(symbol, frame, (scale * size[0], 0, 0, scale * size[1], 0, 0))
        box = self._box(parts)
        if box is None:
            return None
        x0, y0 = math.floor(box[0]) - 1, math.floor(box[1]) - 1
        width, height = math.ceil(box[2]) + 1 - x0, math.ceil(box[3]) + 1 - y0
        canvas = Image.new('RGBA', (width, height))
        for name, m, color in parts:
            if color is not None and color[0][3] == 0:
                continue
            canvas.alpha_composite(self._place(name, m, color, x0, y0, width, height))
        box = canvas.getchannel('A').point(lambda v: 255 if v > 2 else 0).getbbox()
        return None if box is None else (canvas.crop(box), x0 + box[0], y0 + box[1])

    def _place(self, name, m, color, x0, y0, width, height):
        piece = self.sprites[name]
        a, b, c, d, tx, ty = m
        # reducir antes a un paso intermedio: el bicubico de PIL no promedia y al 50 % o menos dejaba dientes
        down = min(math.hypot(a, b), math.hypot(c, d))
        if 0 < down < 0.75:
            small = (max(1, round(piece.width * down)), max(1, round(piece.height * down)))
            kx, ky = piece.width / small[0], piece.height / small[1]
            piece = piece.convert('RGBa').resize(small, Image.LANCZOS)
            a, b, c, d = a * kx, b * kx, c * ky, d * ky
        else:
            piece = piece.convert('RGBa')
        det = a * d - b * c
        if abs(det) < 1e-9:
            return Image.new('RGBA', (width, height))
        ia, ib, ic, id_ = d / det, -b / det, -c / det, a / det
        ox, oy = x0 - tx, y0 - ty
        out = piece.transform((width, height), Image.AFFINE, (ia, ic, ia * ox + ic * oy, ib, id_, ib * ox + id_ * oy), Image.BICUBIC).convert('RGBA')
        if color is not None:
            mul, add = color
            bands = [band.point(lambda v, k=k, o=o: max(0, min(255, round(v * k + o)))) for band, k, o in zip(out.split(), mul, add)]
            out = Image.merge('RGBA', bands)
        return out


def write_atlas(png, xml, entries, compress_level=6):
    """Empaqueta los fotogramas (los iguales, una vez) y escribe el Sparrow. Devuelve el tamano de la textura."""
    unique, keys = {}, []
    for _, image, *_ in entries:
        key = (image.size, hashlib.sha1(image.tobytes()).digest())
        unique.setdefault(key, image)
        keys.append(key)
    order = list(unique)
    places, width, height = at.pack([unique[k].size for k in order])
    sheet = Image.new('RGBA', (width, height))
    where = {}
    for key, place in zip(order, places):
        sheet.paste(unique[key], place)
        where[key] = place
    os.makedirs(os.path.dirname(png), exist_ok=True)
    sheet.save(png, compress_level=compress_level)
    lines = []
    for (name, image, x, y, w, h), key in zip(entries, keys):
        lines.append('\t<SubTexture name="%s" x="%d" y="%d" width="%d" height="%d" frameX="%d" frameY="%d" frameWidth="%d" frameHeight="%d"/>'
                     % ((name,) + where[key] + image.size + (-round(x), -round(y), w, h)))
    with open(xml, 'w', encoding='utf-8', newline='\n') as f:
        f.write('<?xml version="1.0" encoding="utf-8"?>\n<TextureAtlas imagePath="%s">\n%s\n</TextureAtlas>\n' % (os.path.basename(png), '\n'.join(lines)))
    return width, height
