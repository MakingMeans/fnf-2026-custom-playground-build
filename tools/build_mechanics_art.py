"""Los dibujos de las mecanicas y las barras de los contadores (24/12/2026, elegidos por el usuario; docs/PLAN_SUPER.md, seccion 9).

    python -B tools/build_mechanics_art.py [barras] [fondos] [mods] [simples] [gpt]     (sin nada, todo)

- `barras`: `images/meters/`, la barra de rabia de Whitty (Overhead Pico Mix, whitty-x-pansion) en cinco colores, el corazon que late en su bola y los
  iconos de encima, cada uno apagado y encendido. Los pinta states/stages/objects/SongMeter.
- `mods`: los que se cambian por los de otros mods (bomba, mira y cargador, patos, caparazon, interferencias, sin senal, ojos, pisoton y puerta).
- `gpt`: las seis piezas de su lote del 24/12 que se quedan (lasana, tarjeta del quiz y sus fichas).
- `simples`: los que se redibujan mas simples (tools/flat_icons.py), con cuatro fotogramas de borde movido donde la nota tenia cuatro.

Cada dibujo sale con el tamano de lienzo del que sustituye, y ocupando lo mismo: la mecanica no se mueve. Los de antes estan en
tools/remaster/mecanicas_antes/. Los guiones que los dibujaban (build_w*_art) llaman a este al acabar, para que no vuelvan los viejos.
"""
import colorsys
import io
import json
import os
import random
import re
import sys

import numpy as np
from PIL import Image, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import flat_icons as F  # noqa: E402
from mods_root import mod_dir  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IMAGES = os.path.join(ROOT, 'assets', 'shared', 'images')
OLD = os.path.join(ROOT, 'tools', 'remaster', 'mecanicas_antes')
LANCZOS, NEAREST = Image.LANCZOS, Image.NEAREST


def save(im, name):
    path = os.path.join(IMAGES, *(name + '.png').split('/'))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path, optimize=True)


def old(name):
    return Image.open(os.path.join(OLD, name.replace('/', '_') + '.png')).convert('RGBA')


def trim(im):
    return im.crop(im.getbbox())


def frames(path, pick=None):
    """[(nombre, dibujo)] de un atlas de Sparrow."""
    im = Image.open(path).convert('RGBA')
    out = []
    for tag in re.findall(r'<SubTexture ([^>]*)>', open(path[:-4] + '.xml', encoding='utf-8', errors='replace').read()):
        a = dict(re.findall(r'(\w+)="([^"]*)"', tag))
        if pick and not re.search(pick, a['name'], re.I):
            continue
        x, y, w, h = (int(float(a[k])) for k in ('x', 'y', 'width', 'height'))
        cell = im.crop((x, y, x + w, y + h))
        out.append((a['name'], cell.rotate(90, expand=True) if a.get('rotated') == 'true' else cell))
    return out


def fit(im, w, h, how=LANCZOS):
    """Lo mas grande que quepa en w x h."""
    k = min(w / im.width, h / im.height)
    return im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), how)


def cell(im, w, h, cx=None, cy=None):
    """Centrado en un lienzo de w x h."""
    out = Image.new('RGBA', (w, h))
    out.alpha_composite(im, (max(0, round((w if cx is None else cx * 2) / 2 - im.width / 2)), max(0, round((h if cy is None else cy * 2) / 2 - im.height / 2))))
    return out


def strip(cells, step=None):
    """Los fotogramas en fila, cada `step` pixeles."""
    step = step or cells[0].width
    out = Image.new('RGBA', (step * (len(cells) - 1) + cells[-1].width, cells[0].height))
    for i, c in enumerate(cells):
        out.alpha_composite(c, (i * step, 0))
    return out


def boil(draw, n=4):
    """El mismo icono n veces, con el borde un poco distinto."""
    out = []
    for i in range(n):
        F.SEED = i * 100
        out.append(draw().done())
    F.SEED = 0
    return out


# ------------------------------------------------------------------ las barras
def tint(img, hue, sat=1., val=1., spread=1.):
    a = np.asarray(img)
    base = np.asarray(img.convert('RGB').convert('HSV')).astype(float) / 255
    h = ((base[..., 0] + .5) % 1 - .5) * spread + hue
    hsv = np.stack([h % 1, np.clip(base[..., 1] * sat, 0, 1), np.clip(base[..., 2] * val, 0, 1)], -1)
    rgb = np.asarray(Image.fromarray((hsv * 255).astype('uint8'), 'HSV').convert('RGB'))
    return Image.fromarray(np.dstack([rgb, a[..., 3]]), 'RGBA')


FILLS = {'red': None, 'green': (.36, .8, .95), 'blue': (.58, .85, 1.), 'orange': (.09, .95, 1.), 'teal': (.48, .75, .95)}


def shells():
    """La barra vacia y el corazon de la bola, del color de cada relleno (el usuario, 30/12/2026: en la verde y en la azul seguian siendo rojos)."""
    for part in ('bar', 'heart'):
        base = Image.open(os.path.join(IMAGES, 'meters', part + '.png')).convert('RGBA')
        for name, how in FILLS.items():
            if how is not None:
                save(tint(base, *how, spread=.3 if part == 'heart' else 1.), 'meters/%s-%s' % (part, name)) # el centro naranja, cerca del tono de la barra


def bars():
    base = mod_dir('whitty-x-pansion') + '/shared/images/whitty/erect/rageMeter/'
    save(Image.open(base + 'rageMeter.png').convert('RGBA'), 'meters/bar')
    red = Image.open(base + 'redStuff.png').convert('RGBA')
    for name, how in FILLS.items():
        save(red if how is None else tint(red, *how), 'meters/fill-' + name)
    sheet = Image.open(base + 'rageHearts/spritemap1.png').convert('RGBA')
    cells = {s['SPRITE']['name']: s['SPRITE'] for s in json.load(open(base + 'rageHearts/spritemap1.json', encoding='utf-8-sig'))['ATLAS']['SPRITES']}

    def heart(name):
        s = cells[name]
        im = sheet.crop((s['x'], s['y'], s['x'] + s['w'], s['y'] + s['h']))
        return im.rotate(90, expand=True) if s.get('rotated') else im
    # el de la bola: apagado y su latido (los sitios, de Animation.json)
    spots = {'0': (0, 0), '1': (0, 0), '2': (7.1, 6.75), '3': (-8.55, -11.5), '4': (-2.45, -6.75), '5': (0, 0)}
    beat = []
    for name, (x, y) in spots.items():
        c = Image.new('RGBA', (90, 90))
        c.alpha_composite(heart(name), (round(19 + x), round(17.5 + y)))
        beat.append(c)
    save(strip(beat), 'meters/heart')
    shells()
    # el icono de encima: apagado y encendido; el corazon grande de Ballistic, ademas, con su latido furioso
    angry = {'7': (0, 0), '8': (13.9, 18), '9': (-9.2, -34.6), '10': (1.8, -21.4), '11': (6.5, 5.8)}
    big = [cell(heart('6'), 120, 150), cell(heart('7'), 120, 150)]
    for name, (x, y) in angry.items():
        c = Image.new('RGBA', (120, 150))
        c.alpha_composite(heart(name), (max(0, round(15 + x)), max(0, round(31 + y))))
        big.append(c)
    save(strip(big), 'meters/icon-heart')
    for name in F.FN:
        save(strip([cell(fit(F.icon(name, on), 72, 72), 120, 150) for on in (False, True)]), 'meters/icon-' + name)


# ------------------------------------------------------------------ los de otros mods
def shaken(im, seed, w, h):
    """Un fotograma glitcheado: tiras corridas a los lados."""
    r = random.Random(seed)
    out = Image.new('RGBA', (w, h))
    base = cell(im, w, h)
    y = 0
    while y < h:
        tall = r.randrange(8, 30)
        shift = r.choice((0, 0, 0, -9, 7, 12, -5))
        row = base.crop((0, y, w, min(h, y + tall)))
        out.alpha_composite(row, (max(0, shift), y), (max(0, -shift), 0))
        y += tall
    return out


def band(pieces, seed):
    """La interferencia que tapa los carriles: trozos de las notas largas de Pibby, tumbados y descolocados."""
    r = random.Random(seed)
    out = Image.new('RGBA', (460, 120))
    x = -10
    while x < 460:
        c = pieces[r.randrange(len(pieces))].rotate(90, expand=True)
        h, w = r.choice((60, 84, 104)), r.randrange(34, 80)
        c = c.resize((w, h), NEAREST)
        out.alpha_composite(c, (max(0, x), max(0, 60 - h // 2 + r.randrange(-8, 9))))
        x += w - 4
    return out


def snow(im, noise, seed):
    """La silueta de siempre con la nieve de tele de Bikini Horrors por dentro."""
    from scipy import ndimage as nd
    a = np.asarray(im).copy()
    inside = nd.binary_erosion(nd.binary_fill_holes(a[..., 3] > 200), iterations=9)
    h, w = inside.shape
    big = np.kron(np.roll(noise, seed * 37, (0, 1)), np.ones((3, 3), np.uint8))[:h, :w]
    big = np.clip((big.astype(int) - 60) * 1.7, 0, 255).astype(np.uint8)
    a[inside] = np.stack([big, big, big, np.full_like(big, 255)], 2)[inside]
    return Image.fromarray(a)


def gate(eyes):
    """El arco de You Are, con los ojos verdes asomando (`eyes`: lo abiertos que estan, de 0 a 1)."""
    from PIL import ImageDraw
    a = np.asarray(Image.open(mod_dir('dustin') + '/mods/dustin/images/stages/youare/door.png').convert('L').crop((700, 320, 1220, 900))).astype(int)
    h, w = a.shape
    yy, xx = np.mgrid[0:h, 0:w]
    inside = (abs(xx - w / 2) < 205) & (yy > 40) & (yy < h - 6)
    alpha = np.where(inside & (yy > 150), 255, np.clip((a - 70) * 4, 0, 255))
    alpha[(yy <= 150) & (((xx - w / 2) / 200.) ** 2 + ((yy - 190) / 150.) ** 2 < 1)] = 255
    out = Image.fromarray(np.stack([a, a, a, alpha], 2).astype('uint8'), 'RGBA')
    d = ImageDraw.Draw(out)
    for side in (-1, 1):
        x = w / 2 + side * 62
        top = 40 * eyes
        d.polygon([(x - 40, 300 + side * 12 - top * .3), (x + 40, 300 - side * 12 - top * .3 + side * 24 * 0), (x - side * 14, 300 + top)], fill=(120, 255, 70, 255))
    return trim(out)


#: Las celdas de w12/error y w8/nosignal: color, primer sitio, ancho y alto (cuatro fotogramas cada una, a dos pixeles).
CELLS = (('purple', 0, 176, 191), ('blue', 712, 191, 175), ('green', 1484, 191, 175), ('red', 2256, 176, 191))


def reddened(im):
    """Como el escenario de Paranoia: negro y rojo, segun lo clara que sea cada parte."""
    a = np.array(im.convert('RGBA')).astype(float)
    light = (a[..., :3] @ [.299, .587, .114]) / 255
    a[..., 0] = np.interp(light, [0, .12, .35, .62, 1], [0, 70, 139, 215, 255])
    a[..., 1] = a[..., 2] = np.interp(light, [0, .85, 1], [0, 0, 40])
    return Image.fromarray(a.astype(np.uint8), 'RGBA')


def from_mods():
    mm = mod_dir('mamami') + '/assets/'
    bh = mod_dir('sponge') + '/mods/bikini-horrors/images/'
    # 1. la bomba: el Bob-omb
    save(cell(fit(trim(frames(mm + 'shared/images/bombMario_NOTE_assets.png')[0][1]), 128, 136), 130, 140), 'w1x/bomb')
    # 5. el disparo y los cartuchos: la mira y el cargador, de tres a cero
    save(cell(fit(trim(frames(mod_dir('field') + '/mods/gorefield/images/game/notes/types/Shoot Note.png')[0][1]), 150, 150), 150, 150), 'w13/shot')
    clips = [c for _, c in frames(mm + 'shared/images/mario/TooLateBG/street/Bullet Ammo.png')]
    save(strip([cell(fit(trim(c), 92, 130), 96, 132) for c in clips]), 'w13/shells')
    # 6. los patos del Duck Hunt: uno por carril, en tres colores
    ducks = [[c for _, c in frames(mm + 'shared/images/mario/beatus/duck%d.png' % i, 'fly')] for i in range(3)]
    order = {'purple': 0, 'blue': 2, 'green': 0, 'red': 1}
    big = [[cell(c.resize((c.width * 4, c.height * 4), NEAREST), 160, 160) for c in d] for d in ducks]
    out = Image.new('RGBA', (162 * 3, 162 * 3))
    for i, d in enumerate(big):
        for j, c in enumerate(d):
            out.alpha_composite(c, (j * 162, i * 162))
    save(out, 'w14/duck')
    lines = ['<?xml version="1.0" encoding="utf-8"?>', '<TextureAtlas imagePath="duck.png">']
    for color, i in order.items():
        for k in range(16):  # ala arriba, en medio, abajo, en medio: cuatro fotogramas de 24 cada una
            lines.append('\t<SubTexture name="%s%04d" x="%d" y="%d" width="160" height="160"/>' % (color, k, (0, 1, 2, 1)[k // 4] * 162, i * 162))
    lines.append('</TextureAtlas>')
    open(os.path.join(IMAGES, 'w14', 'duck.xml'), 'w', encoding='utf-8', newline='\n').write('\n'.join(lines) + '\n')
    # 7. el caparazon rojo y la senal de Last Course, con el rojo y negro del escenario (el usuario, 27/12/2026)
    save(reddened(cell(fit(Image.open(mm + 'images/modstuff/redshell.png').convert('RGBA'), 160, 136), 194, 140)), 'paranoia/shell')
    save(reddened(Image.open(os.path.join(IMAGES, '..', '..', 'base_game', 'shared', 'images', 'last-course', 'warning.png'))), 'paranoia/warning')
    # 9. las interferencias: la nota de Pibby, temblando, y la banda
    pibby = mod_dir('pibby-apocalypse') + '/images/GlitchNOTE_assets.png'
    parts = frames(pibby)
    out = Image.new('RGBA', (2968, 191))
    for color, x, w, h in CELLS:
        note = trim([c for n, c in parts if n.startswith(color + '0')][0])
        for i in range(4):
            out.alpha_composite(shaken(note, i * 7 + len(color), w, h) if i else cell(note, w, h), (x + i * (w + 2), 0))
    save(out, 'w12/error')
    pieces = [c for n, c in parts if 'piece' in n]
    for i in range(3):
        save(band(pieces, 5 + i * 11), 'w14/glitch%d' % i)
    # 10. sin senal
    noise = np.asarray(Image.open(bh + 'stages/remote/static.png').convert('RGB').crop((0, 0, 512, 288)).convert('L').resize((256, 144), NEAREST))
    was = old('w8/nosignal')
    out = Image.new('RGBA', was.size)
    for color, x, w, h in CELLS:
        for i in range(4):
            at = x + i * (w + 2)
            out.alpha_composite(snow(was.crop((at, 0, at + w, h)), noise, i + x), (at, 0))
    save(out, 'w8/nosignal')
    # 15. el ojo que se cierra, para Power Hour (los de Markov son el atlas del mod, badending/MarkovEyes, desde el 30/12/2026)
    blink = [c for _, c in frames(mod_dir('mid-fight-masses') + '/shared/images/stages/church/death/erect/eyeBlinking.png')]
    lids = [trim(blink[i].rotate(-45, expand=True, resample=Image.BICUBIC)) for i in (0, 36, 38, 40)]
    k = min(146 / max(c.width for c in lids), 92 / lids[0].height)
    lids = [c.resize((round(c.width * k), max(4, round(c.height * k))), LANCZOS) for c in lids]
    save(strip([cell(c, 150, 96) for c in lids[:3] + [lids[3].resize((lids[3].width, 12)), lids[3]]]), 'w9/eye')
    # 16. el salto de MX (Demise): el de su cinematica, a la mitad y sin lo que le sobra alrededor (30/12/2026; antes, el monstruo de Rumbeling)
    jump = trim(Image.open(os.path.join(ROOT, 'assets', 'base_game', 'shared', 'images', 'demise', 'cutscene', 'MXJump.png')).convert('RGBA'))
    save(jump.resize((jump.width // 2, jump.height // 2), LANCZOS), 'w14/mx-jump')


def rim(im, width, color):
    """Un borde de color alrededor del dibujo, para que se vea sobre un fondo negro."""
    out = Image.new('RGBA', (im.width + width * 2, im.height + width * 2))
    out.paste(im, (width, width))
    alpha = out.getchannel('A').filter(ImageFilter.MaxFilter(width * 2 + 1)).filter(ImageFilter.GaussianBlur(1))
    line = Image.new('RGBA', out.size, color + (0,))
    line.putalpha(alpha)
    line.alpha_composite(out)
    return line


def into(cells, step, width=None):
    out = Image.new('RGBA', (width or step * (len(cells) - 1) + cells[0].width, cells[0].height))
    for i, c in enumerate(cells):
        out.alpha_composite(c, (i * step, 0)) if i * step + c.width <= out.width else out.paste(c.crop((0, 0, out.width - i * step, c.height)), (i * step, 0))
    return out


# ------------------------------------------------------------------ los simples
def wide_cloud(dark):
    """La nube, al ancho de antes para que tape lo mismo."""
    c = F.Icon('#8E9CC4' if dark else '#C7D6F2', '#22315E' if dark else '#35508F', 10 + (40 if dark else 0), (210, 125))
    c.shape(F.curve([(20, 62), (30, 40), (54, 38), (68, 18), (100, 10), (128, 22), (142, 34), (170, 34), (190, 56), (182, 78), (150, 86), (105, 88), (60, 88), (30, 82)]), 10)
    for x, y in ((48, 104), (82, 110), (118, 104), (154, 110)):
        c.mark(F.poly([(x + 3, y - 6), (x - 3, y + 8)], False), 8, None, .1)
    return c.done()


def long_arrows():
    """MIRROR!: dos flechas largas, una a cada lado."""
    c = F.Icon('#8DF0FF', '#1277C8', 15, (210, 75))
    f = [(14, 14), (164, 14), (164, 5), (200, 20), (164, 35), (164, 26), (14, 26)]
    c.shape(F.poly(f, n=10), 7, amp=.4)
    c.shape(F.poly([(210 - x, y + 35) for x, y in f], n=10), 7, '#FF9AD8', .4, '#C81272')
    return c.done()


def simples():
    def note(name, draw, w, h, step, width=None):
        was = old(name).crop((0, 0, w, h)).getbbox()
        tall, broad = was[3] - was[1], was[2] - was[0]
        save(into([cell(fit(im, max(broad, tall) * .96, tall * .96), w, h) for im in boil(draw)], step, width), name)
    note('wl/heart', lambda: F.roto('#FF9AC8', '#D3135F'), 150, 150, 152)
    note('w3x/heart', lambda: F.roto('#FF9AC8', '#D3135F'), 150, 150, 152)
    note('w6/cupcake', F.cupcake, 190, 190, 192, 766)
    note('w13/pill', lambda: F.pastilla('#CFFFE9', '#0C9C86'), 150, 150, 152)
    note('w13/pill-bad', lambda: F.pastilla('#E3BDFF', '#6A1FB0', True), 150, 150, 152)
    note('w9/spike', F.pinchos, 190, 190, 192)

    def one(name, im, w, h, share=.97):
        save(cell(fit(im, w * share, h * share), w, h), name)
    one('w7/heal', F.cura().done(), 96, 96)
    one('w7/no-heal', F.nocura().done(), 96, 96)
    one('w11/cloud', wide_cloud(False), 420, 250)
    one('w11/cloud2', wide_cloud(True), 420, 250)
    one('w13/key', F.llave().done(), 190, 190)
    laugh = F.risa().done()
    one('w13/laugh', laugh, 170, 130)
    pair = strip([cell(fit(im, 145, 126), 150, 130) for im in boil(F.risa, 2)])
    save(pair, 'w13/laugh2')
    one('w5/mirror', long_arrows(), 420, 150)
    save(strip([cell(fit(F.vida(*c).done(), 42, 42), 44, 44) for c in (('#8FF5DE', '#0C7F6A'), ('#565A6E', '#23252F'))]), 'w3x/hp')


def charred(im, edge, eyes=False):
    """La lasana de Cataclysm, en negro con el borde claro (el usuario, 29/12/2026: que vaya con el nivel). Los ojos de la nota siguen rojos."""
    px = np.asarray(im.convert('RGBA')).astype(float)
    r, g, b, a = (px[..., i] for i in range(4))
    solid = Image.fromarray(np.where(a > 128, 255, 0).astype('uint8'))
    inner = np.asarray(solid.filter(ImageFilter.MinFilter(edge * 2 - 1))) > 0
    light = (0.30 * r + 0.59 * g + 0.11 * b) / 255
    # la salsa casi negra, el queso gris oscuro y los brillos algo mas claros
    tone = np.interp(light, [0, 0.12, 0.3, 0.75, 0.93, 1], [6, 10, 24, 66, 92, 150])
    out = np.stack([tone * 0.94, tone * 0.95, tone * 1.1, a], axis=-1)
    if eyes:  # las dos pupilas: las manchas rojas pequenas y redondas
        from scipy.ndimage import find_objects, label
        spots, _ = label((r > 150) & (g < 70) & (b < 70) & (a > 128))
        for i, box in enumerate(find_objects(spots)):
            size = (spots[box] == i + 1).sum() / a.size
            if 0.002 < size < 0.006 and 0.9 < (box[0].stop - box[0].start) / (box[1].stop - box[1].start) < 1.8:
                out[spots == i + 1, :3] = (255, 46, 46)
    rim = (a > 0) & ~inner
    out[rim, :3] = (226, 230, 244)
    return Image.fromarray(np.clip(out, 0, 255).astype('uint8'), 'RGBA')


def gpt():
    """Las seis piezas del lote del 24/12 que se usan (tools/remaster/canciones): la lasana, la tarjeta del quiz y sus fichas."""
    from PIL import ImageFilter

    def art(name):
        return Image.open(os.path.join(ROOT, 'tools', 'remaster', 'canciones', name + '.png')).convert('RGBA')
    save(charred(art('lasagna'), 7), 'w2x/lasagna')
    save(art('quiz'), 'w14/quiz')
    for k in 'abc':
        save(strip([art('quiz_' + k)] * 2, 152), 'w14/quiz-' + k)
    note = fit(charred(trim(art('lasagna')), 9), 130, 112)  # sin ojos: solo lasana (el usuario, 30/12/2026)
    cells = []
    for turn in (0, -4, 0, 4):  # se menea; el halo claro, como el borde
        c = cell(note.rotate(turn, expand=True, resample=Image.BICUBIC), 150, 132)
        glow = Image.new('RGBA', c.size, (214, 220, 240, 0))
        glow.putalpha(c.getchannel('A').filter(ImageFilter.MaxFilter(7)).filter(ImageFilter.GaussianBlur(4)))
        glow.alpha_composite(c)
        cells.append(glow)
    save(strip(cells, 152), 'w2x/lasagna-note')


def main(what=()):
    for name, run in (('barras', bars), ('fondos', shells), ('mods', from_mods), ('simples', simples), ('gpt', gpt)):
        if not what or name in what:
            run()
            print('mecanicas:', name)


if __name__ == '__main__':
    main([a for a in sys.argv[1:] if not a.startswith('-')])
