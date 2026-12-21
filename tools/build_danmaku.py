"""Arte, patrones y sonidos del danmaku de los castillos (states/DanmakuState.hx), todo de Touhou Tales of Danmaku (Nyux, MIT).

Uso:  python tools/build_danmaku.py

Desde el 19/12/2026 (decision del usuario) las jugables, los enemigos, los jefes, los patrones y los fondos son los de
`touhou-tales` (D:/fnf-mods, solo lectura): ya no hay BF ni jefes propios. Lo que se usa se copia tal cual a
art/tales_of_danmaku/ (con su LICENSE), asi que despues el mod no hace falta.

Escribe (y lo copia a las builds que existan):
  images/danmaku/sprites.png/.xml     Reimu y Marisa con sus trajes, sus disparos y bombas, enemigos, jefes, balas y objetos
  images/danmaku/masterspark.png      el rayo de Marisa (se suma al campo)
  images/danmaku/wave.png             la onda del grito de las mandragoras (se escala)
  images/danmaku/fields/<nivel>.png   el campo: un fondo suyo con su dibujo tal cual y el color del mundo, siempre oscuro
  images/danmaku/spells/<nivel>.png   el fondo de la carta, sin tocar
  images/danmaku/frames/<nivel>.png   el marco del panel, del color del mundo
  images/danmaku/portraits/*.png      los retratos; los de los trajes, recoloreados a juego
  data/danmaku/patterns.json          los patrones de bala que usan los niveles (data/danmaku/<nivel>.json), con sus numeros
  sounds/danmaku/*.ogg                sus sonidos que no salen de Touhou 10 (tools/ports/touhou_sfx.py)

Un nivel nuevo: su JSON en data/danmaku/, su fila en LEVELS y volver a ejecutar esto. Necesita Pillow y numpy. La vineta, las
gemas, las fuentes, los efectos del jefe y los sonidos de los menus salen de tools/ports/tales_of_danmaku.py.
"""
import ast
import colorsys
import json
import math
import os
import shutil
import subprocess

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHARED = os.path.join(ROOT, 'assets', 'shared')
OUT = os.path.join(SHARED, 'images', 'danmaku')
DATA = os.path.join(SHARED, 'data', 'danmaku')
ART = os.path.join(ROOT, 'art', 'tales_of_danmaku')
MOD = 'D:/fnf-mods/touhou-tales'
FFMPEG = 'C:/Program Files/Krita (x64)/bin/ffmpeg.exe'
BUILDS = [os.path.join(ROOT, 'export', b, 'windows', 'bin', 'assets', 'shared') for b in ('debug', 'release')]

FIELD_W, FIELD_H = 320, 352
K = 1.25  # ToD juega en 256x280: posiciones y velocidades x1,25 (DanmakuState.K)

# nivel -> campo (fondo suyo, tono 0-360 y saturacion del mundo), fondo de la carta y color del marco
LEVELS = {
    'castle1': dict(field=('stage3_bg', 112, .62), spell='stage2_daiyousei_spellcard', frame=(120, .5)),
}
CHARACTERS = {'reimu': (19, ('default', 'blue', 'green')), 'marisa': (6, ('default', 'green', 'purple'))}
# el retrato de la eleccion y los de los dialogos (los jefes no tienen trajes)
FACES = {'reimu': ('neutral', 'smug', 'angry', 'smile'), 'marisa': ('tuff', 'playful', 'happy', 'neutral')}
BOSSES = {'daiyousei': (7, 'daiyouseimoving')}
# nombre -> (hoja, ancho de cada fotograma, fotogramas)
ENEMIES = {
    'fairy_blue': ('fairies/bluefairy_spritesheet', 32, 5), 'fairy_red': ('fairies/redfairy_spritesheet', 32, 5),
    'fairy_green': ('fairies/greenfairy_spritesheet', 32, 5), 'bubblefairy': ('fairies/bubblefairy_spritesheet', 32, 5),
    'moth': ('bugs/moth_spritesheet', 32, 3), 'mandragora_hidden': ('mandragora/mandragora-hidden', 32, 1),
    'mandragora_screaming': ('mandragora/mandragora-screaming', 32, 1),
}
SOUNDS = {'player/seal': 'seal', 'player/masterspark': 'masterspark', 'player/bomblife': 'bomblife', 'enemies/mandragora': 'mandragora',
          'ui/letter': 'letter'}

frames = {}  # nombre -> imagen RGBA
written = []


def tod(rel, kind='assets/sprites'):
    """Una pieza de ToD: la copia de art/ (la trae del mod la primera vez)."""
    local = os.path.join(ART, rel)
    if not os.path.exists(local):
        os.makedirs(os.path.dirname(local), exist_ok=True)
        shutil.copyfile(os.path.join(MOD, kind, rel), local)
    return local


def sprite(rel):
    return Image.open(tod(rel + '.png')).convert('RGBA')


def strip(rel, w, count):
    img = sprite(rel)
    return [img.crop((i * w, 0, i * w + w, img.height)) for i in range(count)]


def canvas(w, h):
    img = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


# ------------------------------------------------------------------------------------------------- patrones
def number(v):
    """'PI*3/4', '-PI / 2'...: los numeros de sus JSON, solo con cuentas."""
    if not (isinstance(v, str) and 'PI' in v):
        return v

    def calc(n):
        if isinstance(n, ast.Constant):
            return float(n.value)
        if isinstance(n, ast.Name) and n.id == 'PI':
            return math.pi
        if isinstance(n, ast.UnaryOp):
            return -calc(n.operand)
        a, b = calc(n.left), calc(n.right)
        if isinstance(n.op, ast.Add):
            return a + b
        if isinstance(n.op, ast.Sub):
            return a - b
        return a * b if isinstance(n.op, ast.Mult) else a / b
    return round(calc(ast.parse(v.strip(), mode='eval').body), 6)


def all_patterns():
    local = os.path.join(ART, 'patterns')
    if not os.path.isdir(local):
        shutil.copytree(os.path.join(MOD, 'src', 'patterns', 'data'), local)
    out = {}
    for base, _, files in os.walk(local):
        for f in files:
            for name, p in json.load(open(os.path.join(base, f), encoding='utf-8')).items():
                out[name] = {k: number(v) for k, v in p.items() if k != 'difficulties'}
    return out


def build_patterns():
    """Solo los que nombran los niveles. Devuelve las balas que hacen falta: (tipo, color)."""
    known, used = all_patterns(), {}
    for level in LEVELS:
        data = json.load(open(os.path.join(DATA, level + '.json'), encoding='utf-8'))
        for part in data['waves'] + data['phases']:
            for name in part.get('patterns', []):
                used[name] = known[name]
    path = os.path.join(DATA, 'patterns.json')
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write('{\n' + ',\n'.join('\t%s: %s' % (json.dumps(n), json.dumps(used[n])) for n in sorted(used)) + '\n}\n')
    written.append(path)
    bullets = set()
    for p in used.values():
        for q in (p, p.get('morphConfig')):
            if q:
                bullets.add((q.get('bullet', 'ball'), q.get('color', 'blue')))
    return bullets


# ------------------------------------------------------------------------------------------------- atlas
def build_bullets(bullets):
    for kind, color in sorted(bullets):
        if kind.startswith('sunflower'):
            frames['sunflower'] = sprite('bullets/hostile/sunflower')
        elif kind.startswith('bubble'):
            for size in ('big', 'medium', 'small'):
                frames['bubble_' + size] = sprite('bullets/hostile/bubble' + size)
        else:
            frames['%s_%s' % (kind, color)] = sprite('bullets/hostile/' + kind + color)


def build_characters():
    for who, (count, outfits) in CHARACTERS.items():
        for outfit in outfits:
            name = who if outfit == 'default' else who + '_' + outfit
            for i, img in enumerate(strip('entities/player/%s/%s_spritesheet' % (who, name), 32, count)):
                frames['%s_%s_%02d' % (who, outfit, i)] = img
    frames['shot_reimu'] = sprite('bullets/player/amulet')
    frames['shot_marisa'] = sprite('bullets/player/stardust')
    frames['homing'] = sprite('bullets/player/homingamulet')
    frames['option_reimu'] = sprite('entities/other/yingyang')
    frames['option_marisa'] = sprite('entities/other/hakkero')
    for c in ('red', 'blue', 'green'):
        frames['seal_' + c] = sprite('bullets/player/seal' + c).resize((30, 30), Image.LANCZOS)
    img, d = canvas(8, 28)  # HakkeroLaser.ts: 4x24, azul con el centro blanco y brillo
    d.rectangle((1, 1, 6, 26), fill=(74, 184, 255, 70))
    d.rectangle((2, 2, 5, 25), fill=(74, 184, 255, 255))
    d.rectangle((3, 2, 4, 25), fill=(255, 255, 255, 255))
    frames['laser'] = img


def build_enemies():
    for name, (rel, w, count) in ENEMIES.items():
        for i, img in enumerate(strip('entities/enemies/' + rel, w, count)):
            frames['%s_%d' % (name, i)] = img
    for name, (count, moving) in BOSSES.items():
        for i, img in enumerate(strip('entities/enemies/bosses/%s/%s_spritesheet' % (name, name), 32, count)):
            frames['boss_%s_%d' % (name, i)] = img
        frames['bossmove_%s_0' % name] = sprite('entities/enemies/bosses/%s/%s' % (name, moving))


TOD_CYAN = (0, 247, 255)
SUPER = 8  # supermuestreo para imitar el suavizado del canvas de ToD


def glow_compose(cover, fill_rgb, glow_rgb, blur):
    """Forma (cobertura 0-1) con su color encima de su sombra de canvas (shadowBlur = blur, sigma = blur / 2)."""
    g = Image.fromarray((cover * 255).astype(np.uint8), 'L').filter(ImageFilter.GaussianBlur(blur / 2))
    glow = np.asarray(g).astype(float) / 255
    out_a = cover + glow * (1 - cover)
    rgb = np.zeros(cover.shape + (3,))
    for i in range(3):
        rgb[..., i] = np.where(out_a > 0, (fill_rgb[i] * cover + glow_rgb[i] * glow * (1 - cover)) / np.maximum(out_a, 1e-6), 0)
    return Image.fromarray(np.dstack([rgb, out_a * 255]).round().clip(0, 255).astype(np.uint8), 'RGBA')


def coverage(size, inside):
    """Cobertura 0-1 de una forma centrada en la esquina (size/2, size/2), con formulas: queda simetrica al pixel."""
    n = size * SUPER
    k = (np.arange(n) + 0.5) / SUPER - size / 2
    dx, dy = np.meshgrid(k, k)
    return inside(dx, dy).astype(float).reshape(size, SUPER, size, SUPER).mean(axis=(1, 3))


def blades(dx, dy):
    """4 aspas de 12 px (base de 2,4) en cruz alrededor del punto (Player.ts)."""
    out = np.zeros(dx.shape, bool)
    for along, across in ((dx, dy), (-dx, dy), (dy, dx), (-dy, dx)):
        out |= (along >= 0) & (along <= 12) & (np.abs(across) <= 1.2 * (1 - along / 12))
    return out


def build_bits():
    for name in ('power', 'powermini', 'point', 'pointmini', 'bomb', 'life'):
        frames['item_' + name] = sprite('entities/items/' + name)
    # el punto de impacto (radio 1 con trazo de 3: un punto blanco de 2,5) y las aspas de FOCUS, con el centro en una esquina de pixel
    frames['hitbox'] = glow_compose(coverage(20, lambda dx, dy: dx * dx + dy * dy <= 2.5 * 2.5), (255, 255, 255), TOD_CYAN, 6)
    frames['focus_ring'] = glow_compose(coverage(32, blades), TOD_CYAN, TOD_CYAN, 4)
    frames['warning'] = sprite('effects/warning')  # por donde va a subir un enemigo desde abajo
    img, d = canvas(5, 5)  # chispa
    d.ellipse((0, 0, 4, 4), fill=(255, 255, 255, 200))
    d.point((2, 2), fill=(255, 255, 255, 255))
    frames['spark'] = img


def pack(names, width=512):
    x = y = 1
    row_h, pos = 0, {}
    for n in sorted(names, key=lambda n: (-frames[n].height, n)):
        img = frames[n]
        if x + img.width + 1 > width:
            x, y, row_h = 1, y + row_h + 1, 0
        pos[n] = (x, y)
        x += img.width + 1
        row_h = max(row_h, img.height)
    sheet = Image.new('RGBA', (width, y + row_h + 1), (0, 0, 0, 0))
    xml = ['<?xml version="1.0" encoding="utf-8"?>', '<TextureAtlas imagePath="sprites.png">', '\t<!-- tools/build_danmaku.py -->']
    for n in sorted(pos):
        sheet.alpha_composite(frames[n], pos[n])
        xml.append('\t<SubTexture name="%s" x="%d" y="%d" width="%d" height="%d"/>' % (n, *pos[n], *frames[n].size))
    return sheet, '\n'.join(xml + ['</TextureAtlas>']) + '\n'


# ------------------------------------------------------------------------------------------------- fondos, marco y rayo
def save(img, *rel):
    path = os.path.join(OUT, *rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path)
    written.append(path)


def tint(img, hue, sat, top=78):
    """Su dibujo tal cual con el color del mundo: se guarda la luz de cada pixel (sin pasar de `top`) y cambia el tono."""
    a = np.asarray(img.convert('RGB')).astype(float)
    light = np.minimum(a @ [.3, .59, .11], top)
    c = np.array(colorsys.hsv_to_rgb(hue / 360, sat, 1))
    return Image.fromarray(np.clip(light[..., None] * (c / (c @ [.3, .59, .11])), 0, 255).astype(np.uint8), 'RGB')


def fit_width(img):
    """Al ancho del campo: los de 256 se completan repitiendose y los mas anchos se recortan por el centro."""
    if img.width < FIELD_W:
        out = Image.new('RGB', (FIELD_W, img.height))
        for x in range(0, FIELD_W, img.width):
            out.paste(img, (x, 0))
        return out
    x = (img.width - FIELD_W) // 2
    return img.crop((x, 0, x + FIELD_W, img.height))


def build_levels():
    base = Image.open(os.path.join(OUT, 'frame.png')).convert('RGBA')  # el bosque de su HUD (tales_of_danmaku.py)
    for level, o in LEVELS.items():
        name, hue, sat = o['field']
        save(fit_width(tint(sprite('backgrounds/' + name), hue, sat)), 'fields', level + '.png')
        save(sprite('backgrounds/' + o['spell']).convert('RGB'), 'spells', level + '.png')
        img = tint(base, *o['frame']).convert('RGBA')
        img.putalpha(base.getchannel('A'))
        save(img, 'frames', level + '.png')


def build_effects():
    # el Master Spark de MasterSparkBomb.ts en tres capas de luz, sobre negro (se suma): azul, celeste y el centro blanco
    half = 58 * K
    w, h = int(half * 2) + 80, FIELD_H + 80
    out = np.zeros((h, w, 3))
    for color, inset, blur, alpha in (((58, 125, 255), 0, 11, .55), ((110, 190, 255), 0, 5, .4), ((255, 255, 255), 14, 5, .33)):
        m = Image.new('L', (w, h))
        ImageDraw.Draw(m).rounded_rectangle((40 + inset, -60, w - 41 - inset, h - 41 - inset), 37 - inset, 255)
        out += np.asarray(m.filter(ImageFilter.GaussianBlur(blur))).astype(float)[..., None] / 255 * np.array(color) * alpha
    save(Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), 'RGB'), 'masterspark.png')
    # la onda de ShockwaveBullet.ts, a su tamano final (radio 130)
    size = int(130 * K) * 2 + 12
    img, d = canvas(size, size)
    for i, a in ((0, 90), (1, 255), (5, 255), (6, 90)):
        d.ellipse((2 + i, 2 + i, size - 3 - i, size - 3 - i), outline=(255, 255, 255, a), width=4 if a == 255 else 1)
    save(img, 'wave.png')


def portrait(who, outfit, face):
    """El retrato de ToD con el color del traje: en Reimu cambian los rojos de los lazos y del panuelo (no los ojos) y en Marisa la ropa."""
    img = sprite('portraits/%s/%s_%s' % (who, who, face))
    if outfit == 'default':
        return img
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            if not a:
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            red = s > .75 and v > .25 and (h > .9 or h < .03) and not (18 < x < 46 and 26 < y < 42)
            # el panuelo del pecho (las dos ultimas filas): en la cara "neutral" ToD lo pinta de un rojo mas apagado
            scarf = y > 62 and s > .55 and v > .25 and (h > .9 or h < .06)
            if who == 'reimu' and (red or scarf):
                if scarf:
                    v = .784  # el rojo de las otras tres caras
                new = {'blue': (.61, .85, min(1, v * 1.15)), 'green': (.30, .8, v * .85)}[outfit]
            elif who == 'marisa' and s < .2 and .2 < v < .5:
                new = {'green': (.33, .62, v * .95), 'purple': (.81, .62, v * 1.1)}[outfit]
            else:
                continue
            px[x, y] = (*(int(c * 255) for c in colorsys.hsv_to_rgb(*new)), a)
    return img


# vidas y bombas del panel: estrellas, como en los Touhou (peticion del usuario, 19/12). Contorno, luz, color y sombra
GEM_STAR = '''......#......
.....#L#.....
.....#L#.....
....#LFF#....
#####LFF#####
#LLLLFFFFFSS#
.#LLFFFFFSS#.
..#LFFFFSS#..
...#FFFFS#...
..#LFFFFFS#..
..#FFFSFFS#..
.#FFS###SSS#.
.####...####.'''
GEMS = {'life': ((255, 224, 255), (255, 112, 200), (176, 48, 144)), 'bomb': ((228, 255, 208), (112, 232, 80), (40, 152, 48))}


def build_gems():
    for name, (light, fill, shade) in GEMS.items():
        colors = {'#': (0, 0, 0), 'L': light, 'F': fill, 'S': shade}
        img, _ = canvas(13, 13)
        for y, row in enumerate(GEM_STAR.split('\n')):
            for x, char in enumerate(row):
                if char in colors:
                    img.putpixel((x, y), colors[char] + (255,))
        save(img, 'gems', name + '.png')


def build_portraits():
    for who, faces in FACES.items():
        for outfit in CHARACTERS[who][1]:
            for face in faces:
                save(portrait(who, outfit, face), 'portraits', '%s_%s_%s.png' % (who, outfit, face))
    for boss in BOSSES:
        save(sprite('portraits/%s/%s' % (boss, boss)), 'portraits', boss + '.png')


def build_sounds():
    for src, dst in SOUNDS.items():
        path = os.path.join(SHARED, 'sounds', 'danmaku', dst + '.ogg')
        # el vorbis nativo de este ffmpeg solo hace estereo. Con silencio hasta 0,15 s: un sonido de 20 ms (ui/letter) se quedaba en
        # cero muestras al comprimirlo, el motor no lo daba nunca por acabado y cada letra del dialogo gastaba uno de sus 32 canales:
        # al empezar la pelea ya no sonaba nada mas (19/12)
        subprocess.run([FFMPEG, '-y', '-loglevel', 'error', '-i', tod('sfx/' + src + '.wav', 'assets/audio'), '-af', 'apad=whole_dur=0.15',
                        '-ac', '2', '-c:a', 'vorbis',
                        '-strict', '-2', '-b:a', '96k', path], check=True)
        written.append(path)


def main():
    build_bullets(build_patterns())
    build_characters()
    build_enemies()
    build_bits()
    sheet, xml = pack(list(frames))
    save(sheet, 'sprites.png')
    path = os.path.join(OUT, 'sprites.xml')
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write(xml)
    written.append(path)
    print('atlas: %d fotogramas, %dx%d' % (len(frames), *sheet.size))
    build_levels()
    build_effects()
    build_gems()
    build_portraits()
    build_sounds()
    for build in BUILDS:
        if os.path.isdir(build):
            for p in written:
                dst = os.path.join(build, os.path.relpath(p, SHARED))
                os.makedirs(os.path.dirname(dst), exist_ok=True)
                shutil.copyfile(p, dst)
            print('->', build)
    print('%d archivos' % len(written))


if __name__ == '__main__':
    main()
