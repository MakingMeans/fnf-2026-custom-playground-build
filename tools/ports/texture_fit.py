"""Reduce texturas demasiado grandes sin perder calidad visible (herramienta comun de los ports).

Regla del usuario (17/11/2026): un atlas solo se reduce hasta la resolucion a la que de verdad se ve, nunca por
debajo. Si un sprite se dibuja a escala 0.1 y la camara llega como mucho a zoom 1.6, en pantalla se ve a 0.16 de
su tamano: guardar mas pixeles que esos solo gasta memoria de la grafica.

Uso desde otro script:

    import texture_fit as tf
    f = tf.fit_factor(display_scale=0.1, max_zoom=1.6)          # 0.16, o 1.0 si no compensa
    info = tf.fit_sparrow(src_png, src_xml, dst_png, dst_xml, f)  # atlas Sparrow (PNG + XML)
    info = tf.fit_image(src_png, dst_png, f)                       # imagen suelta
    # y despues, en el juego, la escala del sprite se divide entre info['factor']

Como lo compensa quien lo usa:
  - Sprite con escala fija (`spr.scale.set(s, s)`): pasa a `s / factor`. Si despues se llama a `updateHitbox()`,
    el resultado es identico (ancho, alto, offset y origen se recalculan con el tamano nuevo).
  - Sprite con `setGraphicSize(w, h)`: no hay que tocar nada (la escala sale sola del tamano nuevo).
  - Personaje de Psych 1.0 (`objects/Character.hx`): en el JSON, `scale /= factor` y cada offset se corrige con
    `compensate_offset` (ver alli por que). Lo hace `codename.convert_character(..., texture_factor=f)`.

Por que es identico en pantalla (flixel 5.6, FlxSprite.drawComplex): un pixel q del fotograma (en coordenadas de
su tamano original, `frameWidth x frameHeight`) se dibuja en
    pantalla = (x - offset) + origin + (q - origin) * scale
Con el atlas reducido por f: q' = f*q, scale' = scale/f y, si el origen tambien encoge (origin' = f*origin, que es
lo que hacen `centerOrigin()` y `updateHitbox()`), queda (x - offset') + f*origin + (q - origin)*scale. Para
dibujarse igual, offset' = offset - (1 - f) * origin. Con `updateHitbox()` ese offset ya sale solo (-0.5 * (ancho
escalado - frameWidth)); con offsets fijos (personajes de Psych) hay que aplicarlo a mano. Volteado en X/Y da la
misma cuenta (flixel voltea dentro del fotograma). El redondeo de los fotogramas a pixeles enteros deja errores de
como mucho medio pixel del atlas reducido (menos de un pixel de pantalla).

Cada fotograma se reduce por separado y se vuelve a pegar en su sitio (escalado): reducir el atlas entero de golpe
mezclaria los bordes de fotogramas vecinos (van pegados, sin margen). El remuestreo es Lanczos con alfa
premultiplicada (sin halos oscuros en los bordes). Ademas se recorta la parte del atlas que no usa ningun
fotograma (sin perdida).
"""
import math
import os
import re
from xml.sax.saxutils import quoteattr

from PIL import Image

Image.MAX_IMAGE_PIXELS = None  # atlas de 8192x8192

#: Por debajo de este ahorro de memoria (1 - f^2) no merece la pena remuestrear.
MIN_SAVING = 0.25


def fit_factor(display_scale, max_zoom=1.0, screen_scale=1.0, min_saving=MIN_SAVING):
    """Factor de reduccion (0-1] para una textura que se dibuja a `display_scale` con una camara que llega a
    `max_zoom`. `screen_scale` cuenta la ventana: 1 = 1280x720; 1.5 = pantalla completa a 1920x1080 (todo se
    dibuja 1,5 veces mas grande). Nunca amplia (maximo 1) y devuelve 1 si el ahorro de memoria es menor que
    `min_saving` (25 %)."""
    f = abs(display_scale) * max_zoom * screen_scale
    if f >= 1:
        return 1.0
    if 1 - f * f < min_saving:
        return 1.0
    return f


def compensate_offset(offset, origin_old, origin_new, scale, factor):
    """Offset fijo (los de las animaciones de un personaje de Psych) para el atlas reducido.

    pantalla = (x - offset) + origin + (q - origin) * scale. Con q' = f*q y scale' = scale/f:
        offset' = offset - origin * (1 - scale) + origin' * (1 - scale / f)
    que con origin' = f * origin es offset - (1 - f) * origin. Se usa el origen nuevo de verdad (la mitad del
    primer fotograma ya redondeado) para no arrastrar el redondeo."""
    return [offset[i] - origin_old[i] * (1 - scale) + origin_new[i] * (1 - scale / factor) for i in (0, 1)]


# ------------------------------------------------------------------ Sparrow
_SUB_RE = re.compile(r'<SubTexture\b([^>]*?)/?>', re.S)
_ATTR_RE = re.compile(r'([\w:]+)\s*=\s*"([^"]*)"')


def read_sparrow(xml_path):
    """[(atributos como dict)] de un atlas Sparrow, en orden. Quita el BOM si lo hay."""
    text = open(xml_path, encoding='utf-8-sig').read()
    return [dict(_ATTR_RE.findall(attrs)) for attrs in _SUB_RE.findall(text)]


def write_sparrow(xml_path, image_name, subs):
    lines = ['<?xml version="1.0" encoding="utf-8"?>', '<TextureAtlas imagePath=%s>' % quoteattr(image_name)]
    order = ('name', 'x', 'y', 'width', 'height', 'frameX', 'frameY', 'frameWidth', 'frameHeight', 'rotated', 'flipX', 'flipY')
    for sub in subs:
        keys = [k for k in order if k in sub] + [k for k in sub if k not in order]
        lines.append('\t<SubTexture %s/>' % ' '.join('%s=%s' % (k, quoteattr(str(sub[k]))) for k in keys))
    lines.append('</TextureAtlas>')
    os.makedirs(os.path.dirname(xml_path), exist_ok=True)
    with open(xml_path, 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(lines) + '\n')


def _num(value):
    return float(value) if value is not None else 0.0


def _resize(img, size):
    """Lanczos con alfa premultiplicada (RGBa) para no oscurecer los bordes semitransparentes."""
    size = (max(1, size[0]), max(1, size[1]))
    if img.size == size:
        return img
    return img.convert('RGBa').resize(size, Image.LANCZOS).convert('RGBA')


def _scaled_span(start, length, f):
    """Escala un tramo [start, start+length) a pixeles enteros sin huecos ni solapes entre vecinos."""
    a = int(round(start * f))
    b = int(round((start + length) * f))
    return a, max(1, b - a)


def used_size(subs):
    """Ancho y alto del atlas que de verdad usan los fotogramas."""
    w = h = 0
    for sub in subs:  # width/height del XML son el rectangulo en el atlas (tambien si va girado)
        w = max(w, int(_num(sub['x'])) + int(_num(sub['width'])))
        h = max(h, int(_num(sub['y'])) + int(_num(sub['height'])))
    return w, h


def fit_sparrow(src_png, src_xml, dst_png, dst_xml, factor, crop=True, compress_level=6):
    """Reduce un atlas Sparrow por `factor` (1 = solo recorta lo que no se usa, si `crop`). Devuelve
    {'factor', 'before': (w, h), 'after': (w, h), 'bytes_before', 'bytes_after', 'first_frame_before',
    'first_frame_after'} (tamano de origen del primer fotograma: lo que flixel usa de origen)."""
    subs = read_sparrow(src_xml)
    img = Image.open(src_png)
    img.load()
    if img.mode != 'RGBA':
        img = img.convert('RGBA')
    before = img.size
    first_before = _frame_size(subs[0]) if subs else (0, 0)
    f = float(factor)

    if f >= 1:
        f = 1.0
        out_img = img
        new_subs = [dict(s) for s in subs]
        if crop:
            uw, uh = used_size(subs)
            uw, uh = min(uw, img.size[0]), min(uh, img.size[1])
            if (uw, uh) != img.size:
                out_img = img.crop((0, 0, uw, uh))
    else:
        uw, uh = used_size(subs) if crop else img.size
        canvas = Image.new('RGBA', (max(1, int(math.ceil(uw * f))), max(1, int(math.ceil(uh * f)))), (0, 0, 0, 0))
        done = {}
        new_subs = []
        for sub in subs:
            x, y = int(_num(sub['x'])), int(_num(sub['y']))
            w, h = int(_num(sub['width'])), int(_num(sub['height']))
            rot = sub.get('rotated') == 'true'  # flixel: width/height = rectangulo en el atlas
            nx, nw = _scaled_span(x, w, f)
            ny, nh = _scaled_span(y, h, f)
            key = (x, y, w, h)
            if key not in done:
                region = img.crop((x, y, x + w, y + h))
                canvas.paste(_resize(region, (nw, nh)), (nx, ny))
                done[key] = True
            new = dict(sub)
            new['x'], new['y'] = str(nx), str(ny)
            new['width'], new['height'] = str(nw), str(nh)
            if 'frameX' in sub or 'frameWidth' in sub:
                fx, fy = _num(sub.get('frameX')), _num(sub.get('frameY'))
                fw = _num(sub.get('frameWidth', sub['width']))
                fh = _num(sub.get('frameHeight', sub['height']))
                nfx, nfy = int(round(fx * f)), int(round(fy * f))
                sw, sh = (nh, nw) if rot else (nw, nh)  # tamano del recorte en el fotograma
                new['frameX'], new['frameY'] = str(nfx), str(nfy)
                # el redondeo puede dejar el recorte 1 px mas grande que el fotograma: se agranda el fotograma
                new['frameWidth'] = str(max(1, int(round(fw * f)), sw - nfx))
                new['frameHeight'] = str(max(1, int(round(fh * f)), sh - nfy))
            new_subs.append(new)
        out_img = canvas

    os.makedirs(os.path.dirname(dst_png), exist_ok=True)
    out_img.save(dst_png, compress_level=compress_level)
    write_sparrow(dst_xml, os.path.basename(dst_png), new_subs)
    return {
        'factor': f, 'before': before, 'after': out_img.size,
        'bytes_before': before[0] * before[1] * 4, 'bytes_after': out_img.size[0] * out_img.size[1] * 4,
        'first_frame_before': first_before, 'first_frame_after': _frame_size(new_subs[0]) if new_subs else (0, 0),
    }


def _frame_size(sub):
    """Tamano de origen de un fotograma (frameWidth/Height si va recortado)."""
    return (int(_num(sub.get('frameWidth', sub['width']))), int(_num(sub.get('frameHeight', sub['height']))))


def fit_image(src_png, dst_png, factor, compress_level=6):
    """Reduce una imagen suelta (sin atlas). Devuelve {'factor', 'before', 'after', 'bytes_before', 'bytes_after'}.
    El factor real puede diferir un poco del pedido por el redondeo: usa el devuelto (ancho nuevo / ancho viejo)."""
    img = Image.open(src_png)
    img.load()
    if img.mode != 'RGBA':
        img = img.convert('RGBA')
    before = img.size
    f = min(1.0, float(factor))
    if f < 1:
        size = (max(1, int(round(before[0] * f))), max(1, int(round(before[1] * f))))
        img = _resize(img, size)
        f = img.size[0] / before[0]
    os.makedirs(os.path.dirname(dst_png), exist_ok=True)
    img.save(dst_png, compress_level=compress_level)
    return {'factor': f, 'before': before, 'after': img.size,
            'bytes_before': before[0] * before[1] * 4, 'bytes_after': img.size[0] * img.size[1] * 4}


def describe(name, info):
    """Una linea para el informe del script."""
    return '%s: %dx%d -> %dx%d (x%.3f), %.0f -> %.0f MB de textura' % (
        name, info['before'][0], info['before'][1], info['after'][0], info['after'][1], info['factor'],
        info['bytes_before'] / 1048576, info['bytes_after'] / 1048576)
