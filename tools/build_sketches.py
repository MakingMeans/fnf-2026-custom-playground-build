"""Los dibujos de las secciones de calcar (24/12/2026): la imagen de cada uno en la hoja, sus trazos y la hoja.

    python tools/build_sketches.py [--arte] [vista.png]

Los dibujos son de su Gemini (26/12/2026) y estan en art/raymond/sketch/, sin tocar: lo que ya viene hecho, en negro; lo que hay que dibujar, en
color. De cada uno sale `assets/shared/images/sketch/<nombre>.png` (se ve tal cual: lo hecho en tinta y lo que falta en rojo claro, para dibujar
encima) y, en `assets/shared/data/sketches.json`, `done` y `todo`: listas de trazos [x, y, x, y...] en px de la hoja, para puntuar y para el bot.
Desde el 30/12/2026 no se calca todo lo rojo, sino una parte grande y seguida (`BUDGET`); lo demas ya viene en tinta (el usuario: «bastantes menos lineas rojas»).
Una imagen con varios dibujos sueltos se parte en `PARTS`, sin tocar la suya.
Uno nuevo: dejar su .jpg o .png en esa carpeta, ejecutar esto y ponerlo en `song_extras.json` (y en `tools/song_extras.py`).
Con `--arte`, ademas la hoja y los sonidos (los suyos, de art/raymond/sketch/sonidos/). Con un .png, una lamina con todos para verlos.
"""
import json
import math
import os
import random
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IMAGES = os.path.join(ROOT, 'assets', 'shared', 'images', 'sketch')
W, H = 470, 600
STEP = 4
RATE = 44100
FFMPEG = 'C:/Program Files/Krita (x64)/bin/ffmpeg.exe'

# de los viejos, los tres en que el negro tapaba parte del rojo que puntua: tambien con la imagen tal cual (28/12/2026, con su si)
SHARP = ('code_3_forms', 'code_crima_again', 'code_good_end')


def even(points):
    """Los mismos trazos con un punto cada STEP px."""
    out, left = [points[0]], STEP
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        d = math.hypot(x1 - x0, y1 - y0)
        at = left
        while at <= d:
            out.append((x0 + (x1 - x0) * at / d, y0 + (y1 - y0) * at / d))
            at += STEP
        left = at - d
    if len(out) < 3:
        out.append(points[-1])
    return out


# de su Gemini: lineas sobre blanco. Todo lo que tenga color es lo que falta (a veces usa azul, verde o amarillo ademas del rojo)
SOURCE = os.path.join(ROOT, 'art', 'raymond', 'sketch')
AREA = (14, 66, 456, 544)  # donde cae el dibujo en la hoja
DONE = (58, 54, 66)
TODO = (240, 112, 112)
# cuanto se calca de cada uno (30/12/2026, su respuesta A: una parte grande, de unas 16 lineas): px de linea, y el trazo mas corto que vale por si solo
BUDGET = 1500
# los que salen en una cancion con poco hueco (9 a 13 s), una parte menor: lo que da tiempo a calcar bien, a unos 95 px por segundo
SMALL = {850: ('fumo_gohei', 'code_carried_away_4', 'icon_vbuck', 'meme_ciervo_chibi', 'meme_ciervo_saludo'),  # Bake no Hana
         950: ('fumo_office', 'code_crima_again', 'icon_lol', 'code_carried_away_5', 'meme_number', 'meme_wifi_sakuya'),  # Terminated
         1200: ('fumo_interview', 'code_best_movie', 'icon_valorant', 'meme_circus', 'meme_tele_abrazo', 'fumo_id_card', 'code_3_forms', 'icon_reimu', 'meme_cirno',
                'meme_sombrero_ojos')}  # Ievan Polkka BF Mix
SPECK = 18
FAR, LEAST = 26, 550  # con LEAST px ya calcados, lo que quede a mas de FAR px de la zona se queda en tinta: nada de trocitos sueltos
JOIN = 7  # un trocito que une dos trazos rojos tambien es rojo: los cortes salen de los cruces del esqueleto, no del dibujo
SKIP = ('fumo_angry',)  # no es un dibujo de calcar: es el fumo enfadado de la tienda


# imagenes suyas con varios dibujos: cada trozo (x0, y0, x1, y1 en px de su imagen) es una hoja
PARTS = {'icons': {'icon_vbuck': (0, 0, 512, 540), 'icon_reimu': (512, 0, 1024, 540), 'icon_troll': (0, 540, 512, 1024),
                   'icon_lol': (512, 540, 752, 1024), 'icon_valorant': (752, 540, 1024, 1024)}}


def sheet(path, part=None, smooth=False, budget=BUDGET):
    """La imagen del dibujo (o su trozo) puesta en la hoja (un png del tamano de la hoja) y sus trazos, ya en px de la hoja.
    Con `smooth`, lo que se ve sale de la imagen encogida tal cual y no de los trazos: la letra pequena se lee (los dibujos del 27/12/2026)."""
    image = Image.open(path).convert('RGB')
    rgb = np.asarray(image.crop(part) if part else image).astype(int)
    high, low = rgb.max(2), rgb.min(2)
    color = (high - low > 70) & (high > 110)
    black = ~color & (high < 165) & (high - low <= 70)
    ys, xs = np.nonzero(color | black)
    pad = max(rgb.shape) // 100
    box = (max(0, xs.min() - pad), max(0, ys.min() - pad), min(rgb.shape[1], xs.max() + pad), min(rgb.shape[0], ys.max() + pad))
    ax, ay, bx, by = AREA
    k = min((bx - ax) / (box[2] - box[0]), (by - ay) / (box[3] - box[1]))
    w, h = round((box[2] - box[0]) * k), round((box[3] - box[1]) * k)
    ox, oy = ax + (bx - ax - w) // 2, ay + (by - ay - h) // 2

    layer = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    lines = {}
    if smooth:
        little = np.asarray(Image.fromarray(rgb.astype(np.uint8)).crop(box).resize((w, h), Image.LANCZOS)).astype(float)
        strong, weak = little.max(2), little.min(2)
        tint = np.clip((strong - weak - 14) / 40, 0, 1)[..., None]  # de tinta a rojo, segun lo que tenga de color
    for name, mask, ink in (('todo', color, TODO), ('done', black, DONE)):
        full = Image.fromarray((mask * 255).astype(np.uint8)).crop(box)
        if k < .7:
            full = full.filter(ImageFilter.MaxFilter(3))  # al encoger, las lineas finas se perdian
        small = np.asarray(full.resize((w, h), Image.BOX if k < 1 else Image.BICUBIC)).astype(float) / 255
        one = Image.new('RGBA', (w, h), ink + (0,))
        one.putalpha(Image.fromarray((np.clip(small * 1.9, 0, 1) * 255).astype(np.uint8)))
        placed = Image.new('RGBA', (W, H), (0, 0, 0, 0))
        placed.paste(one, (ox, oy))
        layer.alpha_composite(placed)
        lines[name] = [[(ox + x + .5, oy + y + .5) for x, y in s] for s in strokes(thin(small > .22))]
    if smooth:
        picture = np.dstack([np.array(DONE) * (1 - tint) + np.array(TODO) * tint, np.clip((250 - weak) / 150, 0, 1) * 255]).astype(np.uint8)
        layer = Image.new('RGBA', (W, H), (0, 0, 0, 0))
        layer.paste(Image.fromarray(picture, 'RGBA'), (ox, oy))
    red, rest = part_of(lines['todo'], budget)
    return inked(layer, red, rest), lines['done'] + rest, ordered(red)


def length(line):
    return sum(math.dist(a, b) for a, b in zip(line, line[1:]))


def apart(a, b):
    """Lo que separa dos trazos."""
    a, b = np.array(a), np.array(b)
    return float(np.sqrt(((a[:, None] - b[None]) ** 2).sum(2)).min())


def part_of(lines, budget):
    """La parte que se calca y la que ya viene hecha: desde el trazo mas largo, los que tenga mas cerca hasta llegar a `budget` px."""
    big = [line for line in sorted(lines, key=length, reverse=True) if length(line) >= SPECK] or lines[:1]
    left = big[1:]
    red, total = [big[0]], length(big[0])
    near = {id(line): apart(line, big[0]) for line in left}
    while left and total < budget:
        line = min(left, key=lambda one: near[id(one)] - length(one) * .05)
        if near[id(line)] > FAR and total >= LEAST:
            close = [one for one in left if near[id(one)] <= FAR]
            if not close:
                break
            line = min(close, key=lambda one: near[id(one)])
        left = [one for one in left if one is not line]
        if total + length(line) > budget * 1.12:
            continue
        red.append(line)
        total += length(line)
        for one in left:
            near[id(one)] = min(near[id(one)], apart(one, line))
    taken = {id(line) for line in red}
    for line in lines:
        if id(line) in taken or length(line) >= SPECK:
            continue
        ends = [[one for one in red if apart([end], one) <= JOIN] for end in (line[0], line[-1])]
        if ends[0] and ends[1] and {id(one) for one in ends[0] + ends[1]} != {id(ends[0][0])}:
            red.append(line)
            taken.add(id(line))
    return red, [line for line in lines if id(line) not in taken]


def inked(layer, red, rest):
    """La imagen con en rojo solo lo que se calca: cada px con color es del trazo que tenga mas cerca."""
    a = np.asarray(layer).astype(float).copy()
    tint = np.clip((a[..., 0] - a[..., 1] - (DONE[0] - DONE[1])) / (TODO[0] - TODO[1] - (DONE[0] - DONE[1])), 0, 1) * (a[..., 3] > 0)
    ys, xs = np.nonzero(tint > 0)
    spots = np.stack([xs + .5, ys + .5], 1)

    def nearest(lines):
        points = np.array([p for line in lines for p in line] or [(-999, -999)])
        return np.concatenate([np.sqrt(((chunk[:, None] - points[None]) ** 2).sum(2)).min(1) for chunk in np.array_split(spots, max(1, len(spots) // 2000))])
    specks = [line for line in rest if length(line) < SPECK and any(apart(line, one) <= JOIN for one in red)]  # un pelo de un trazo rojo: rojo tambien
    mine, own, other = nearest(red), nearest(specks), nearest([line for line in rest if not any(line is one for one in specks)])
    off = (np.minimum(mine, own) > other) | ((mine > 9) & (own > 5))
    a[ys[off], xs[off], :3] = DONE
    return Image.fromarray(a.astype(np.uint8), 'RGBA')


def thin(mask):
    """El esqueleto de las lineas, de un px de ancho (Zhang y Suen)."""
    a = np.pad(mask, 1).astype(np.uint8)
    while True:
        changed = False
        for step in (0, 1):
            p = [np.roll(np.roll(a, dy, 0), dx, 1) for dy, dx in ((1, 0), (1, -1), (0, -1), (-1, -1), (-1, 0), (-1, 1), (0, 1), (1, 1))]
            around = sum(p)
            turns = sum((p[i] == 0) & (p[(i + 1) % 8] == 1) for i in range(8))
            n, e, s, w = p[0], p[2], p[4], p[6]
            sides = ((n & e & s) | (e & s & w)) if step == 0 else ((n & e & w) | (n & s & w))
            out = (a == 1) & (around >= 2) & (around <= 6) & (turns == 1) & (sides == 0)
            if out.any():
                a[out] = 0
                changed = True
        if not changed:
            return a[1:-1, 1:-1]


def strokes(skeleton):
    """Los trazos del esqueleto: se sigue cada linea desde una punta, recto mientras se pueda."""
    left = {(x, y) for y, x in zip(*np.nonzero(skeleton))}
    near = lambda p: [(p[0] + dx, p[1] + dy) for dx, dy in ((1, 0), (0, 1), (-1, 0), (0, -1), (1, 1), (-1, 1), (-1, -1), (1, -1))
                      if (p[0] + dx, p[1] + dy) in left]
    tips = sorted(p for p in left if len(near(p)) == 1)
    out = []
    while left:
        while tips and tips[-1] not in left:
            tips.pop()
        at = tips.pop() if tips else min(left, key=lambda p: (p[1], p[0]))
        left.discard(at)
        line, way = [at], (0, 0)
        while True:
            options = near(at)
            if not options:
                break
            nxt = max(options, key=lambda q: (q[0] - at[0]) * way[0] + (q[1] - at[1]) * way[1])
            way = (nxt[0] - at[0], nxt[1] - at[1])
            left.discard(nxt)
            line.append(nxt)
            at = nxt
        if len(line) >= 6:
            out.append(even(line))
    return out


def ordered(lines):
    """De un trazo al que empiece mas cerca, para que el bot no salte por toda la hoja."""
    rest, at, out = list(lines), (0, 0), []
    while rest:
        best = min(range(len(rest)), key=lambda i: min(math.dist(at, rest[i][0]), math.dist(at, rest[i][-1])))
        line = rest.pop(best)
        if math.dist(at, line[-1]) < math.dist(at, line[0]):
            line = line[::-1]
        out.append(line)
        at = line[-1]
    return out


def paper():
    rnd = random.Random(24)
    out = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(out)
    d.rounded_rectangle([2, 2, W - 3, H - 3], 7, fill=(254, 254, 254, 255), outline=(84, 82, 90, 255), width=3)
    for y in range(74, H - 24, 26):  # cuadricula muy suave
        d.line([(6, y), (W - 7, y)], fill=(222, 226, 232, 255))
    for x in range(22, W - 8, 26):
        d.line([(x, 60), (x, H - 7)], fill=(232, 233, 234, 255))
    d.line([(6, 60), (W - 7, 60)], fill=(226, 150, 150, 255), width=2)
    for _ in range(500):  # fibras
        x, y = rnd.randrange(6, W - 8), rnd.randrange(6, H - 8)
        d.point((x, y), fill=(238, 238, 240, 255))
    for x in range(40, W - 30, 39):  # agujeros de la espiral
        d.ellipse([x, 14, x + 13, 27], fill=(0, 0, 0, 0), outline=(150, 140, 130, 255), width=2)
    out.save(os.path.join(IMAGES, 'paper.png'), optimize=True)


# los de «Blank» (Frickbear's 3), que trajo el (27/12/2026): como se llaman en el juego y cuanto suben o bajan (dB) para sonar parejos
SOUNDS = {'draw': ('dibujar-bucle', 15), 'good': ('enviar-correcto', -4), 'great': ('enviar-correcto-increible', 0),
          'bad': ('enviar-incorrecto', -4), 'page': ('levantar-papel', 2)}


def sounds():
    out = os.path.join(ROOT, 'assets', 'shared', 'sounds', 'sketch')
    os.makedirs(out, exist_ok=True)
    for name, (file, gain) in SOUNDS.items():
        subprocess.run([FFMPEG, '-y', '-loglevel', 'error', '-i', os.path.join(SOURCE, 'sonidos', file + '.wav'), '-af', 'volume=%ddB,alimiter=limit=0.9' % gain,
                        '-ar', str(RATE), '-ac', '2', '-c:a', 'vorbis', '-strict', '-2', '-q:a', '5', os.path.join(out, name + '.ogg')], check=True)


def make(job):
    key, file, part, smooth = job
    layer, done, todo = sheet(os.path.join(SOURCE, file), part, smooth, next((px for px, names in SMALL.items() if key in names), BUDGET))
    layer.save(os.path.join(IMAGES, key + '.png'), optimize=True)
    flat = lambda lines: [[round(v, 1) for p in s for v in p] for s in lines]
    return key, layer, {'image': 'sketch/' + key, 'art': True, 'done': flat(done), 'todo': flat(todo)}


def main():
    """Los dibujos y sus imagenes en la hoja; con --arte, ademas la hoja y los sonidos; con un .png, una lamina con todos."""
    os.makedirs(IMAGES, exist_ok=True)
    if '--arte' in sys.argv:
        paper()
        sounds()
    data, layers, jobs = {}, {}, []
    for file in sorted(os.listdir(SOURCE)):
        name, kind = os.path.splitext(file)
        if name in SKIP or kind.lower() not in ('.jpg', '.png'):
            continue
        for key, part in PARTS.get(name, {name: None}).items():
            jobs.append((key, file, part, name.startswith('meme_') or key in SHARP))
    with ProcessPoolExecutor(4) as pool:
        for key, layer, one in pool.map(make, jobs):
            layers[key], data[key] = layer, one
            print('%-24s hecho %6d px; por hacer %3d trazos, %5d px' % (key, sum(len(s) // 2 for s in one['done']) * STEP, len(one['todo']), sum(len(s) // 2 for s in one['todo']) * STEP))
    with open(os.path.join(ROOT, 'assets', 'shared', 'data', 'sketches.json'), 'w', encoding='utf-8', newline='\n') as f:
        f.write('{\n' + ',\n'.join('\t%s: %s' % (json.dumps(k), json.dumps(v, separators=(',', ':'))) for k, v in data.items()) + '\n}\n')
    out = [a for a in sys.argv[1:] if a.endswith('.png')]
    if out:
        page = Image.open(os.path.join(IMAGES, 'paper.png')).convert('RGBA')
        columns = 5
        board = Image.new('RGB', (W * columns, H * ((len(data) + columns - 1) // columns)), (60, 60, 80))
        for i, name in enumerate(data):
            p = page.copy()
            p.alpha_composite(layers[name])
            d = ImageDraw.Draw(p)
            d.text((24, 40), name, fill=(60, 60, 70, 255))
            board.paste(p, (i % columns * W, i // columns * H), p)
        board.save(out[0])


if __name__ == '__main__':
    main()
