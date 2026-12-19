"""Atlas mas pequenos sin perder nada (herramienta comun de los ports, fase 0 de la cuarta tanda, 17/12/2026).

texture_fit.py reduce un atlas hasta la resolucion a la que se ve y recorta solo el borde de abajo y de la derecha que no
usa ningun fotograma. Muchos atlas de los mods llevan ademas mucho aire: fotogramas con margen transparente, huecos entre
ellos, fotogramas repetidos o animaciones que el personaje no usa. Esto lo quita sin cambiar un solo pixel en pantalla:

  1. Solo las animaciones usadas (`keep`: prefijos de los nombres de fotograma; None = todas).
  2. Cada fotograma se recorta a su parte no transparente (el frameX/frameY del XML guarda donde iba: flixel lo
     dibuja en el mismo sitio). Los fotogramas girados o volteados en el XML no se recortan.
  3. Los fotogramas iguales (mismo rectangulo en el atlas o los mismos pixeles en otro sitio) se guardan una vez.
  4. Se vuelven a empaquetar por estanterias (de mas alto a mas bajo) con 2 px de margen (sin sangrado al filtrar).

Uso desde otro script:

    import atlas_tools as at
    info = at.repack_sparrow(src_png, src_xml, dst_png, dst_xml, keep=['idle', 'sing'])
    print(at.describe('papyrus', info))
    # despues, si se ve pequeno, texture_fit.fit_sparrow(dst_png, dst_xml, ..., factor) como siempre

Uso suelto (informe de lo que ahorraria, sin escribir nada):  python tools/ports/atlas_tools.py atlas.png [atlas.xml]
"""
import hashlib
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import texture_fit as tf  # noqa: E402

Image.MAX_IMAGE_PIXELS = None

PADDING = 2
MAX_SIDE = 8192


def _num(v):
    return float(v) if v not in (None, '') else 0.0


def _shelf_pack(sizes, width):
    """Posiciones (x, y) para `sizes` [(w, h)] en estanterias de ancho `width`; devuelve (posiciones, alto total)."""
    order = sorted(range(len(sizes)), key=lambda i: (-sizes[i][1], -sizes[i][0]))
    pos = [None] * len(sizes)
    x = y = shelf_h = 0
    for i in order:
        w, h = sizes[i]
        if x > 0 and x + w > width:
            y += shelf_h + PADDING
            x = shelf_h = 0
        pos[i] = (x, y)
        x += w + PADDING
        shelf_h = max(shelf_h, h)
    return pos, y + shelf_h


def pack(sizes):
    """El empaquetado de menos area entre varios anchos (como mucho MAX_SIDE de lado si cabe)."""
    if not sizes:
        return [], 1, 1
    area = sum((w + PADDING) * (h + PADDING) for w, h in sizes)
    widest = max(w for w, _ in sizes)
    best = None
    for k in (0.8, 0.9, 1.0, 1.1, 1.25, 1.4, 1.6, 1.8, 2.0):
        width = int(max(widest, min(MAX_SIDE, (area ** 0.5) * k)))
        pos, height = _shelf_pack(sizes, width)
        used_w = max(p[0] + s[0] for p, s in zip(pos, sizes))
        cost = used_w * height + (10 ** 12 if height > MAX_SIDE else 0)
        if best is None or cost < best[0]:
            best = (cost, pos, used_w, height)
    return best[1], best[2], best[3]


def repack_sparrow(src_png, src_xml, dst_png, dst_xml, keep=None, trim=True, compress_level=6):
    """Reempaqueta un atlas Sparrow sin perdida (ver arriba). `keep` = prefijos de fotograma a conservar (None = todos).
    Devuelve {'factor': 1, 'before', 'after', 'bytes_before', 'bytes_after', 'frames_before', 'frames_after'}."""
    subs = tf.read_sparrow(src_xml)
    if keep is not None:
        prefixes = tuple(keep)
        subs = [s for s in subs if s.get('name', '').startswith(prefixes)]
    img = Image.open(src_png)
    img.load()
    if img.mode != 'RGBA':
        img = img.convert('RGBA')
    before = img.size
    total_before = len(tf.read_sparrow(src_xml))

    regions = {}  # (x, y, w, h) -> [recorte (tx, ty, tw, th) dentro del rectangulo, imagen, contenido]
    by_content = {}  # mismos pixeles en otro sitio del atlas -> se guarda una vez
    for s in subs:
        key = (int(_num(s['x'])), int(_num(s['y'])), int(_num(s['width'])), int(_num(s['height'])))
        if key in regions:
            continue
        x, y, w, h = key
        region = img.crop((x, y, x + w, y + h))
        fixed = s.get('rotated') == 'true' or s.get('flipX') == 'true' or s.get('flipY') == 'true'
        box = None if (fixed or not trim) else region.getchannel('A').getbbox()
        if box is None and not fixed and trim:
            box = (0, 0, 1, 1)  # fotograma vacio: 1 px transparente
        if box is None:
            box = (0, 0, w, h)
        part = region.crop(box)
        content = (part.size, hashlib.sha1(part.tobytes()).digest())
        if content not in by_content:
            by_content[content] = key
        regions[key] = [box, part, by_content[content]]

    keys = [k for k in regions if regions[k][2] == k]
    sizes = [regions[k][1].size for k in keys]
    pos, out_w, out_h = pack(sizes)
    if out_w * out_h >= before[0] * before[1]:
        # el atlas ya estaba bien empaquetado: se queda como estaba (solo sin los fotogramas que no se usan)
        os.makedirs(os.path.dirname(dst_png) or '.', exist_ok=True)
        img.save(dst_png, compress_level=compress_level)
        tf.write_sparrow(dst_xml, os.path.basename(dst_png), subs)
        return {'factor': 1.0, 'before': before, 'after': before, 'bytes_before': before[0] * before[1] * 4,
                'bytes_after': before[0] * before[1] * 4, 'frames_before': total_before, 'frames_after': len(subs)}
    canvas = Image.new('RGBA', (max(1, out_w), max(1, out_h)), (0, 0, 0, 0))
    placed = {}
    for k, p in zip(keys, pos):
        canvas.paste(regions[k][1], p)
        placed[k] = p
    for k in regions:
        placed[k] = placed[regions[k][2]]

    new_subs = []
    for s in subs:
        key = (int(_num(s['x'])), int(_num(s['y'])), int(_num(s['width'])), int(_num(s['height'])))
        (tx, ty, tx2, ty2), _, _ = regions[key]
        px, py = placed[key]
        new = dict(s)
        has_frame = 'frameX' in s or 'frameWidth' in s
        fw = _num(s.get('frameWidth', s['width']))
        fh = _num(s.get('frameHeight', s['height']))
        fx = _num(s.get('frameX')) if has_frame else 0.0
        fy = _num(s.get('frameY')) if has_frame else 0.0
        new['x'], new['y'] = str(px), str(py)
        new['width'], new['height'] = str(tx2 - tx), str(ty2 - ty)
        if has_frame or (tx, ty, tx2, ty2) != (0, 0, key[2], key[3]):
            new['frameX'] = str(int(round(fx - tx)))
            new['frameY'] = str(int(round(fy - ty)))
            new['frameWidth'] = str(int(round(fw)))
            new['frameHeight'] = str(int(round(fh)))
        new_subs.append(new)

    os.makedirs(os.path.dirname(dst_png) or '.', exist_ok=True)
    canvas.save(dst_png, compress_level=compress_level)
    tf.write_sparrow(dst_xml, os.path.basename(dst_png), new_subs)
    return {'factor': 1.0, 'before': before, 'after': canvas.size, 'bytes_before': before[0] * before[1] * 4,
            'bytes_after': canvas.size[0] * canvas.size[1] * 4, 'frames_before': total_before, 'frames_after': len(new_subs)}


def fit_animate(src_dir, dst_dir, factor, compress_level=6):
    """Atlas de Animate (Animation.json + spritemap1.json/png) reducido a `factor` (Avulsion, 17/12/2026).

    Cada pieza del spritemap se recorta, se reduce por separado (sin sangrado de las vecinas) y se vuelve a empaquetar;
    cada instancia de pieza (ASI) del Animation.json lleva su matriz multiplicada por lo que se ha reducido su pieza
    (ancho y alto por separado, por el redondeo), asi que en pantalla todo queda en el mismo sitio y del mismo tamano.
    Las piezas giradas (rotated) se guardan giradas igual: su ancho logico es el alto guardado. Nuestro flxanimate no
    lee meta.resolution, por eso se corrigen las matrices. Devuelve before/after/bytes como repack_sparrow."""
    import json
    with open(os.path.join(src_dir, 'spritemap1.json'), encoding='utf-8-sig') as f:
        sheet = json.load(f)
    with open(os.path.join(src_dir, 'Animation.json'), encoding='utf-8-sig') as f:
        anim = json.load(f)
    img = Image.open(os.path.join(src_dir, sheet['meta']['image'])).convert('RGBA')
    before = img.size
    sprites = [e['SPRITE'] for e in sheet['ATLAS']['SPRITES']]
    pieces, sizes, ratio = [], [], {}
    for s in sprites:
        x, y, w, h = int(s['x']), int(s['y']), int(s['w']), int(s['h'])
        nw, nh = max(1, int(round(w * factor))), max(1, int(round(h * factor)))
        piece = img.crop((x, y, x + w, y + h)).resize((nw, nh), Image.LANCZOS)
        pieces.append(piece)
        sizes.append((nw, nh))
        # escala de las coordenadas logicas de la pieza (x, y); girada: el ancho logico es el alto guardado
        ratio[s['name']] = (h / nh, w / nw) if s.get('rotated') else (w / nw, h / nh)
    pos, width, height = pack(sizes)
    canvas = Image.new('RGBA', (width, height), (0, 0, 0, 0))
    for s, piece, p in zip(sprites, pieces, pos):
        canvas.paste(piece, p)
        s['x'], s['y'] = p
        s['w'], s['h'] = piece.size
    sheet['meta']['size'] = {'w': width, 'h': height}

    def walk(o):
        if isinstance(o, dict):
            asi = o.get('ASI')
            if asi is not None and asi.get('N') in ratio:
                sx, sy = ratio[asi['N']]
                m = asi.get('M3D')
                if isinstance(m, list):
                    m[0] *= sx; m[1] *= sx; m[4] *= sy; m[5] *= sy  # noqa: E702
                elif isinstance(m, dict):
                    m['m00'] *= sx; m['m01'] *= sx; m['m10'] *= sy; m['m11'] *= sy  # noqa: E702
                else:
                    mx = asi.get('MX')
                    mx[0] *= sx; mx[1] *= sx; mx[2] *= sy; mx[3] *= sy  # noqa: E702
            for v in o.values():
                walk(v)
        elif isinstance(o, list):
            for v in o:
                walk(v)
    walk(anim)
    os.makedirs(dst_dir, exist_ok=True)
    canvas.save(os.path.join(dst_dir, sheet['meta']['image']), compress_level=compress_level)
    with open(os.path.join(dst_dir, 'spritemap1.json'), 'w', encoding='utf-8') as f:
        json.dump(sheet, f, separators=(',', ':'))
    with open(os.path.join(dst_dir, 'Animation.json'), 'w', encoding='utf-8') as f:
        json.dump(anim, f, separators=(',', ':'))
    return {'factor': factor, 'before': before, 'after': canvas.size, 'bytes_before': before[0] * before[1] * 4,
            'bytes_after': width * height * 4, 'frames_before': len(sprites), 'frames_after': len(sprites)}


def describe(name, info):
    return '%s: reempaquetado %dx%d -> %dx%d, %.0f -> %.0f MB de textura (%d -> %d fotogramas)' % (
        name, info['before'][0], info['before'][1], info['after'][0], info['after'][1], info['bytes_before'] / 1048576,
        info['bytes_after'] / 1048576, info['frames_before'], info['frames_after'])


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        return
    png = sys.argv[1]
    xml = sys.argv[2] if len(sys.argv) > 2 else os.path.splitext(png)[0] + '.xml'
    import tempfile
    with tempfile.TemporaryDirectory() as tmp:
        info = repack_sparrow(png, xml, os.path.join(tmp, 'a.png'), os.path.join(tmp, 'a.xml'))
    print(describe(os.path.basename(png), info))


if __name__ == '__main__':
    main()
