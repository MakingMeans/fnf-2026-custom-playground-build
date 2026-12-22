"""Portadas del Freeplay (300x300) para las canciones sin arte oficial: un recorte cuadrado de una captura del escenario,
que llena el cuadro entero (18/12/2026; antes era la captura en 4:3 con dos franjas desenfocadas).

Las capturas, de 1280x720 y con el nombre de la cancion, estan en .claude/capturas-freeplay/ (local). Las saca
tools/freeplay_stage_shots.ps1; `--add <carpeta>` trae las nuevas (les quita los bordes de la ventana). CROPS dice que
cuadrado se queda de cada una: casi siempre, el rival o los dos personajes.

Las de RIVALS no salen de una captura (19/12/2026, lo pidio el usuario): el rival, recortado de su atlas, grande y centrado
sobre un trozo de su escenario algo desenfocado. Las demas de captura (20/12/2026, RETRATO), igual: el escenario sin personajes
(la segunda captura de freeplay_stage_shots.ps1 -NoChars) alrededor de donde estaba el rival y el rival del chart grande, cortado
por abajo si es alto (AUTO solo dice su pose). La primera version (rival entero sobre su captura muy desenfocada) no le gusto. Las de VIDEO (las del Vocaloid Pack de video, que no
tienen al rival en sprites): un fotograma de su video, cuadrado y centrado en la cara (sacado con el ffmpeg de Krita). La del mod FNF 2024 Copy-Paste (covers/copy_paste.png), que no tiene logo, es
PACK: un rival de cada una de sus canciones, en franjas, y su nombre.

uso: python -I tools/freeplay_stage_covers.py [id ...] [--add CARPETA] [--out DIR] [--no-copy]
  id         solo esas canciones (o `copy_paste`, la portada del mod)
  --out DIR  escribe ahi (para mirarlas antes); por defecto, assets/shared/images/freeplay/songs
  --no-copy  no copia a las builds de export/"""
import glob
import json
import os
import shutil
import sys
import xml.etree.ElementTree as ET

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SONGS = os.path.join(REPO, 'assets', 'shared', 'images', 'freeplay', 'songs')
MODS = os.path.join(REPO, 'assets', 'shared', 'images', 'freeplay', 'covers')
SHOTS = os.path.join(REPO, '.claude', 'capturas-freeplay')
CAJAS = os.path.join(SHOTS, 'cajas.json')  # donde estaba el rival en cada captura (x, y, ancho, alto), de -NoChars
S = 300
W, H = 1280, 720

# cancion -> (centro x, centro y, lado) del cuadrado, en pixeles de la captura. Sin entrada: el centro, entero de alto
CROPS = {
    'abandoned': (500, 360, 640),
    'atrocity': (556, 400, 640),
    'bad-day': (870, 360, 720),
    'beathoven-(natsuki-mix)': (480, 360, 720),
    'cat-patella': (730, 360, 720),
    'cataclysm': (653, 360, 720),
    'choma': (215, 537, 330),
    'crossed-out': (170, 440, 340),
    'crossed-out-nightmare': (170, 440, 340),
    'crucify-(yuri-mix)': (470, 360, 720),
    'demise': (560, 400, 600),
    'dictator': (640, 400, 640),
    'epiphany': (665, 360, 720),
    'epiphany-(lyrics)': (665, 360, 720),
    'execution-clap': (610, 358, 560),
    'fantasy-girl-01': (468, 432, 484),
    'flowering-night': (610, 360, 720),
    'future-sound': (512, 370, 640),
    'glitcher': (560, 355, 570),
    'glitcher-(monika-mix)': (740, 360, 720),
    'glitcher-2026-ver': (540, 352, 570),
    'godrays': (430, 360, 720),
    'golden-land': (370, 390, 600),
    'high-school-conflict': (480, 360, 720),
    'ievan-polkka': (800, 360, 720),
    'ievan-polkka-bf-mix': (900, 470, 480),
    'im-talking-to-you': (420, 360, 720),
    'its-complicated-(sayori-mix)': (480, 360, 720),
    'konton-boogie': (650, 400, 640),
    'konton-boogie-sekai': (500, 360, 720),
    'larping-the-rooms': (640, 360, 720),
    'last-course': (674, 380, 680),
    'laughing-fit': (380, 390, 600),
    'let-there-be-light': (740, 400, 640),
    'lunadial': (610, 360, 720),
    'mario-sing-and-game-rythm-9': (390, 430, 540),
    'markov': (740, 330, 620),
    'miku': (1000, 440, 560),
    'mondaylovania': (620, 360, 720),
    'mortal-dash': (540, 360, 720),
    'night-of-nights': (610, 360, 720),
    'night-of-nights-(classic)': (460, 360, 720),
    'no-hero-remix': (490, 360, 720),
    'no-party': (642, 480, 480),
    'override': (860, 370, 700),
    'override-sekai': (880, 360, 720),
    'paranoia': (600, 380, 680),
    'parasite': (365, 360, 720),
    'perfect-math': (390, 330, 600),
    'poems-n-thorns': (580, 360, 720),
    'promenade': (530, 360, 720),
    'rabbit-hole': (590, 358, 590),
    'rabbit-hole-metal': (500, 360, 720),
    'red-terror': (760, 400, 640),
    'rolling-girl': (960, 380, 640),
    'rot-for-clout': (650, 360, 720),
    'scarlet': (672, 360, 720),
    'shotgun-shell': (430, 360, 720),
    'silly-billy': (620, 360, 720),
    'so-sorry': (663, 390, 640),
    'space-girl': (620, 420, 580),
    'split-dance': (640, 290, 450),
    'suffering-siblings': (620, 360, 720),
    'suffering-siblings-v3': (440, 360, 720),
    'termination': (520, 360, 720),
    'test': (955, 335, 650),
    'toxic-gossip-train': (650, 360, 720),
    'ultra-field': (640, 360, 720),
    'unbeatable': (620, 405, 580),
    'ursed': (480, 360, 720),
    'world-is-mine': (590, 330, 640),
    'world-of-chaos': (260, 400, 480),
    'yararara': (300, 400, 600),
    'your-demise': (575, 360, 720),
    'your-reality': (420, 360, 720),
}


# cancion -> personaje, animacion, fotograma, alto en la portada (de 300), centro x de la figura en su recorte (0-1), y de
# sus pies (300 = abajo del todo), capas del fondo, su recorte y su brillo del fondo
DDTO_SCHOOL = ['ddto/weeb/weebSky', 'ddto/weeb/weebSchool', 'ddto/weeb/weebStreet']
RIVALS = {
    'poems-n-thorns': ('ddto-duet', 'singRIGHT', 2, 344, 0.47, 372, DDTO_SCHOOL, (75, 0, 236, 161), 0.95),
    'high-school-conflict': ('ddto-monika-pixel', 'singLEFT', 2, 420, 0.44, 440, DDTO_SCHOOL, (100, 0, 261, 161), 0.95),
    'ursed': ('hit-single-ursed', 'idle', 2, 276, 0.5, 290, ['hit-single/isaac/background'], (900, 60, 2100, 1260), 1.15),
    'bad-day': ('bad-day-mario', 'singRIGHT', 1, 243, 0.45, 280, ['bad-day/lumpy'], (1000, 0, 2200, 1200), 0.95),
    'red-terror': ('fmn-doll', 'singRIGHT', 2, 452, 0.42, 470, ['fmn/doll-house'], (1400, 500, 2900, 2000), 0.8),
    'su-vecindad': ('cp-chavo', 'idle', 2, 268, 0.5, 284, ['copy-paste/vecindad/yard'], (500, 100, 1700, 1300), 1.0),
    'blackened': ('cp-kokichi-close', 'idle', 2, 286, 0.48, 306, ['copy-paste/trialgrounds/court-rebuttal'], (0, 0, 1060, 1060), 1.1),
    'power-hour': ('cp-boyle', 'idle', 2, 304, 0.47, 310, ['copy-paste/bedroom/room'], (900, 0, 2100, 1200), 1.0),
    'daisuki': ('cp-gf-post', 'idle', 2, 370, 0.5, 392, ['copy-paste/sakura/forest'], (430, 0, 1870, 1440), 1.05),
}
# 20/12/2026: el rival del chart (None) o el que se diga, y su animacion; las que no estan se quedan con la captura (sin
# rival en sprites, con atlas de Animate o que se ven peor: atrocity, termination, test, future-sound, glitcher, world-of-chaos)
AUTO = {song: (None, 'idle') for song in (
    'abandoned', 'cat-patella', 'cataclysm', 'choma', 'crossed-out', 'crossed-out-nightmare', 'demise', 'dictator', 'epiphany',
    'flowering-night', 'godrays', 'golden-land', 'ievan-polkka-bf-mix', 'last-course', 'let-there-be-light',
    'mario-sing-and-game-rythm-9', 'markov', 'mondaylovania', 'mortal-dash', 'no-hero-remix', 'no-party', 'paranoia', 'parasite',
    'perfect-math', 'promenade', 'scarlet', 'shotgun-shell', 'silly-billy', 'space-girl', 'suffering-siblings', 'ultra-field',
    'unbeatable', 'yararara', 'your-demise')}
# el mismo rival en varias canciones: otra pose, para que no salgan iguales
AUTO.update({'lunadial': (None, 'singLEFT'), 'night-of-nights': (None, 'singUP'), 'fantasy-girl-01': (None, 'singLEFT'),
             'laughing-fit': (None, 'singRIGHT'), 'suffering-siblings-v3': (None, 'singLEFT'), 'your-reality': (None, 'singLEFT')})
# cancion: (segundo del video, centro x, centro y, lado), en un fotograma de 640 de ancho y en la parte que se ve (640x360)
VIDEO = {
    'execution-clap': (114.1, 350, 220, 160),
    'ievan-polkka': (96.0, 240, 190, 330),
    'im-talking-to-you': (121.9, 300, 220, 340),
    'konton-boogie': (100.0, 316, 120, 336),
    'konton-boogie-sekai': (28.9, 557, 80, 352),
    'larping-the-rooms': (62.0, 337, 340, 360),
    'miku': (128.6, 290, 170, 340),
    'override': (81.4, 318, 180, 224),
    'override-sekai': (76.6, 526, 100, 360),
    'rabbit-hole': (76.3, 469, 200, 224),
    'rabbit-hole-metal': (87.9, 260, 170, 340),
    'rolling-girl': (111.3, 260, 200, 300),
    'rot-for-clout': (53.7, 360, 200, 320),
    'so-sorry': (11.9, 321, 140, 352),
    'split-dance': (8.8, 280, 190, 340),
    'toxic-gossip-train': (111.3, 318, 100, 360),
    'world-is-mine': (105.4, 490, 60, 352),
}
FFMPEG = 'C:/Program Files/Krita (x64)/bin/ffmpeg.exe'

# 20/12/2026 (correccion del usuario: las de AUTO estaban mal): todas las de captura, como las de RIVALS. El fondo, el escenario
# limpio (la captura sin personajes de -NoChars) alrededor de donde estaba el rival, apenas desenfocado; el rival, grande y
# cortado por abajo como en una foto si es alto, o entero si es bajito. Aqui, lo que cambia de cada cancion:
#   char/anim/frame: otro personaje o pose; zoom: mas grande o mas pequeno; dx: correrlo; recorte: sacarlo de la captura
#   (diferencia con la limpia) porque no tiene sprites
# 21/12/2026 (eligio «el rival de la partida»): las siete que seguian con la captura, ya con el rival de su atlas. Test, con el BF pixel
# rival que se habia borrado con el juego base (vuelto a poner); Atrocity y Termination, con otra animacion (no tienen idle); Future Sound,
# con Miku (su rival es invisible); World of Chaos, entera; las dos Glitcher, con la Hex mas clara y un halo para que se vea en su fondo.
SIN_RETRATO = set()
RETRATO = {
    'its-complicated-(sayori-mix)': {'anim': 'danceLeft'},
    'termination': {'anim': 'singUP'}, 'atrocity': {'anim': 'ah', 'frame': 4},
    'future-sound': {'char': 'pf-miku-fs'},
    'world-of-chaos': {'char': 'woc-monica', 'zoom': 0.86},  # la del chart (woc-monica-faker) sale de espaldas
    'glitcher': {'brillo': 1.8, 'halo': (150, 215, 255), 'zoom': 0.68, 'luz': 1.3},
    'glitcher-2026-ver': {'brillo': 1.8, 'halo': (150, 215, 255), 'zoom': 0.68, 'luz': 1.3, 'anim': 'singLEFT'},
}

# la portada de Copy-Paste: (personaje, animacion, fotograma, alto, centro x, pies) y el fondo de cada franja
PACK = [
    (('sakuya-classic', 'idle', 2, 330, 0.5, 372), (40, 44, 92)), (('cp-chavo', 'idle', 2, 250, 0.45, 342), (214, 120, 48)),
    (('cp-kokichi-close', 'idle', 2, 290, 0.5, 366), (92, 34, 120)), (('cp-boyle', 'idle', 2, 300, 0.62, 366), (44, 16, 92)),
    (('cp-gf-post', 'idle', 2, 330, 0.5, 372), (206, 92, 138)),
]


def official_ids():
    """Ids que build_freeplay_art.py saca de arte oficial (no se tocan)."""
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import build_freeplay_art as art  # noqa: E402
    return set(art.song_sources()) | set(art.EXTRA_SONG_COVERS)


def add(folder):
    """Guarda en SHOTS las capturas de la ventana: los 1280x720 del juego, sin los 8 px de borde ni la barra de titulo."""
    os.makedirs(SHOTS, exist_ok=True)
    for d in sorted(glob.glob(os.path.join(folder, 'winshots_*'))):
        song = os.path.basename(d)[len('winshots_'):]
        pngs = sorted(glob.glob(os.path.join(d, '*.png')))
        if not pngs:
            print('SIN CAPTURA', song)
            continue
        limpia = len(pngs) > 1  # con -NoChars: la primera, con personajes; la segunda, el escenario solo
        for path, name in ((pngs[0], song), (pngs[-1], song + '_limpio')) if limpia else ((pngs[-1], song),):
            im = Image.open(path).convert('RGB')
            w, h = im.size
            if w < W or h < H:
                print('captura pequena', song, im.size)
                break
            b = (w - W) // 2
            im.crop((b, h - H - b, b + W, h - b)).save(os.path.join(SHOTS, name + '.png'), optimize=True)
        box = os.path.join(d, 'dadbox.txt')
        if os.path.exists(box):
            cajas = json.load(open(CAJAS, encoding='utf-8')) if os.path.exists(CAJAS) else {}
            parts = open(box, encoding='utf-8').read().split('DADBOX', 1)[1].split()
            cajas[song] = [int(v) for v in parts[:4]]
            with open(CAJAS, 'w', encoding='utf-8') as f:
                json.dump(cajas, f, indent=1, sort_keys=True)
        print('guardada', song, '(y el escenario limpio)' if limpia else '')


def cover(song):
    cx, cy, side = CROPS.get(song, (W // 2, H // 2, H))
    x = max(0, min(W - side, cx - side // 2))
    y = max(0, min(H - side, cy - side // 2))
    im = Image.open(os.path.join(SHOTS, song + '.png')).convert('RGB')
    return im.crop((x, y, x + side, y + side)).resize((S, S), Image.LANCZOS)


def asset(pattern):
    found = glob.glob(os.path.join(REPO, 'assets', '**', pattern), recursive=True)
    if not found:
        raise SystemExit('no esta: ' + pattern)
    return found[0]


def pose(char, anim, frame):
    with open(asset('characters/%s.json' % char), encoding='utf-8') as f:
        data = json.load(f)
    prefix = next(a['name'] for a in data['animations'] if a['anim'] == anim)
    for image in data['image'].split(','):
        png = asset('images/%s.png' % image.strip())
        frames = [s for s in ET.parse(png[:-4] + '.xml').getroot() if s.get('name', '').startswith(prefix)]
        if not frames:
            continue
        s = frames[min(frame, len(frames) - 1)]
        x, y, w, h = (int(float(s.get(k))) for k in ('x', 'y', 'width', 'height'))
        im = Image.open(png).convert('RGBA').crop((x, y, x + w, y + h))
        if s.get('rotated') == 'true':
            im = im.transpose(Image.ROTATE_90)
        if data['flip_x']:
            im = im.transpose(Image.FLIP_LEFT_RIGHT)
        return im.crop(im.getbbox()), bool(data.get('no_antialiasing'))
    raise SystemExit('sin fotogramas: %s %s' % (char, anim))


def rival_cover(song):
    char, anim, frame, height, center, feet, layers, crop, light = RIVALS[song]
    back = None
    for image in layers:
        im = Image.open(asset('images/%s.png' % image)).convert('RGBA')
        back = im if back is None else Image.alpha_composite(back, im)
    back = back.crop(crop).convert('RGB').resize((S, S), Image.LANCZOS)
    back = ImageEnhance.Brightness(back.filter(ImageFilter.GaussianBlur(2.2))).enhance(light)
    figure, pixel = pose(char, anim, frame)
    k = height / figure.height
    figure = figure.resize((round(figure.width * k), height), Image.NEAREST if pixel else Image.LANCZOS)
    x, y = round(S / 2 - figure.width * center), feet - height
    glow = Image.new('RGBA', (S, S))  # un halo oscuro detras, para que se despegue del fondo
    glow.paste((0, 0, 0, 170), (x, y), figure.getchannel('A'))
    out = Image.alpha_composite(back.convert('RGBA'), glow.filter(ImageFilter.GaussianBlur(9)))
    out.alpha_composite(figure, (max(0, x), max(0, y)), (max(0, -x), max(0, -y)))
    return out.convert('RGB')


def chart_rival(song):
    files = [f for f in glob.glob(os.path.join(REPO, 'assets', '**', 'data', song, '*.json'), recursive=True)
             if os.path.basename(f).startswith(song) and 'events' not in f]
    for path in sorted(files, key=lambda f: (not f.endswith('-hard.json'), f)):
        with open(path, encoding='utf-8') as f:
            data = json.load(f)
        data = data['song'] if isinstance(data.get('song'), dict) else data
        if data.get('player2'):
            return data['player2']
    raise SystemExit('sin rival en el chart: ' + song)


def auto_cover(song):
    char, anim = AUTO[song]
    figure, pixel = pose(char or chart_rival(song), anim, 2)
    k = min(270 / figure.height, 280 / figure.width)
    figure = figure.resize((max(1, round(figure.width * k)), max(1, round(figure.height * k))), Image.NEAREST if pixel else Image.LANCZOS)
    cx, cy, side = CROPS.get(song, (W // 2, H // 2, H))
    x, y = max(0, min(W - side, cx - side // 2)), max(0, min(H - side, cy - side // 2))
    back = Image.open(os.path.join(SHOTS, song + '.png')).convert('RGB').crop((x, y, x + side, y + side)).resize((S, S), Image.LANCZOS)
    back = ImageEnhance.Brightness(back.filter(ImageFilter.GaussianBlur(7))).enhance(0.7)
    fx, fy = round(S / 2 - figure.width / 2), 292 - figure.height
    glow = Image.new('RGBA', (S, S))
    glow.paste((0, 0, 0, 170), (fx, fy), figure.getchannel('A'))
    out = Image.alpha_composite(back.convert('RGBA'), glow.filter(ImageFilter.GaussianBlur(9)))
    out.alpha_composite(figure, (fx, fy))
    return out.convert('RGB')


def _recorte(song, box):
    """El rival sacado de la captura: lo que cambia entre la captura con personajes y la limpia, dentro de su caja."""
    a = Image.open(os.path.join(SHOTS, song + '.png')).convert('RGB')
    b = Image.open(os.path.join(SHOTS, song + '_limpio.png')).convert('RGB')
    x, y, w, h = box
    region = (max(0, x - w // 10), max(0, y - h // 10), min(W, x + w + w // 10), min(H, y + h + h // 10))
    from PIL import ImageChops
    diff = ImageChops.difference(a.crop(region), b.crop(region)).convert('L').point(lambda v: 255 if v > 36 else 0)
    diff = diff.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.MaxFilter(5))
    fig = a.crop(region).convert('RGBA')
    fig.putalpha(diff)
    return fig.crop(diff.getbbox())


def portrait_cover(song):
    o = dict(RETRATO.get(song, {}))
    if song in AUTO:
        o.setdefault('anim', AUTO[song][1])
    cajas = json.load(open(CAJAS, encoding='utf-8')) if os.path.exists(CAJAS) else {}
    box = cajas.get(song)
    limpio = os.path.join(SHOTS, song + '_limpio.png')
    back = Image.open(limpio if os.path.exists(limpio) else os.path.join(SHOTS, song + '.png')).convert('RGB')
    if box:
        bx, by, bw, bh = box
        side = int(max(380, min(H, bh * 1.2)))
        cx, cy = bx + bw / 2, by + bh * 0.42
    else:
        cx, cy, side = CROPS.get(song, (W // 2, H // 2, H))
    x0 = int(max(0, min(W - side, cx - side / 2)))
    y0 = int(max(0, min(H - side, cy - side / 2)))
    back = back.crop((x0, y0, x0 + side, y0 + side)).resize((S, S), Image.LANCZOS)
    back = ImageEnhance.Brightness(back.filter(ImageFilter.GaussianBlur(2.2))).enhance(o.get('luz', 0.95))
    if o.get('recorte') and box and os.path.exists(limpio):
        figure, pixel = _recorte(song, box), False
    else:
        figure, pixel = pose(o.get('char') or chart_rival(song), o.get('anim', 'idle'), o.get('frame', 2))
    fw, fh = figure.size
    kw = 255 / fw
    if fh * kw <= 288:  # bajito: entero, con los pies abajo
        k = min(kw, 282 / fh) * o.get('zoom', 1)
        top = 296 - fh * k
    else:  # alto: grande y cortado por abajo, como una foto
        k = min(kw, 470 / fh) * o.get('zoom', 1)
        top = o.get('top', 10)
    figure = figure.resize((max(1, round(fw * k)), max(1, round(fh * k))), Image.NEAREST if pixel else Image.LANCZOS)
    if o.get('brillo'):
        a = figure.getchannel('A')
        figure = ImageEnhance.Brightness(figure.convert('RGB')).enhance(o['brillo']).convert('RGBA')
        figure.putalpha(a)
    # se centra la cara y el pecho (lo opaco del 40 % de arriba), no el recuadro entero
    alpha = figure.getchannel('A').crop((0, 0, figure.width, max(1, int(figure.height * .4))))
    cols = [sum(alpha.crop((i, 0, i + 1, alpha.height)).tobytes()) for i in range(figure.width)]
    total = sum(cols) or 1
    centro = sum(i * c for i, c in enumerate(cols)) / total
    fx, fy = round(S / 2 + o.get('dx', 0) - centro), round(top)
    glow = Image.new('RGBA', (S, S))
    glow.paste(tuple(o['halo']) + (150,) if o.get('halo') else (0, 0, 0, 170), (fx, fy), figure.getchannel('A'))
    out = Image.alpha_composite(back.convert('RGBA'), glow.filter(ImageFilter.GaussianBlur(9)))
    out.alpha_composite(figure, (max(0, fx), max(0, fy)), (max(0, -fx), max(0, -fy)))
    return out.convert('RGB')


def video_cover(song):
    import subprocess
    import tempfile
    t, cx, cy, side = VIDEO[song]
    frame = os.path.join(tempfile.gettempdir(), 'fnf_cover_%s.png' % song)
    subprocess.run([FFMPEG, '-v', 'error', '-y', '-ss', '%.2f' % t, '-i', os.path.join(REPO, 'assets', 'videos', 'vocaloid', song + '.mp4'),
                    '-frames:v', '1', frame], check=True)
    im = Image.open(frame).convert('RGB')
    os.remove(frame)
    k = im.width / 640
    top = max(0, (im.height / k - 360) / 2)  # en el juego el video va al ancho y se recorta por arriba y por abajo
    x0, y0, s = (cx - side / 2) * k, (cy + top - side / 2) * k, side * k
    x0 = max(0, min(im.width - s, x0))
    y0 = max(top * k, min((top + 360) * k - s, y0))
    return im.crop((round(x0), round(y0), round(x0 + s), round(y0 + s))).resize((S, S), Image.LANCZOS)


def pack_cover():
    size, n = 400, len(PACK)
    out = Image.new('RGBA', (size, size))
    for i, ((char, anim, frame, height, center, feet), color) in enumerate(PACK):
        strip = Image.new('RGBA', (size, size), color + (255,))
        shade = Image.linear_gradient('L').resize((size, size))
        strip = Image.composite(Image.new('RGBA', (size, size), tuple(c // 3 for c in color) + (255,)), strip, shade)
        figure, pixel = pose(char, anim, frame)
        k = height / figure.height
        figure = figure.resize((round(figure.width * k), height), Image.NEAREST if pixel else Image.LANCZOS)
        middle = size * (i + 0.5) / n
        x, y = round(middle - figure.width * center), feet - height
        strip.alpha_composite(figure, (max(0, x), max(0, y)), (max(0, -x), max(0, -y)))
        lean = 26  # las franjas, inclinadas
        left, right = size * i / n, size * (i + 1) / n
        mask = Image.new('L', (size * 2, size * 2))
        edge = lambda at, d: -size if at <= 0 else size * 3 if at >= size else (at + d) * 2  # noqa: E731
        ImageDraw.Draw(mask).polygon([(edge(left, lean), 0), (edge(right, lean), 0), (edge(right, -lean), size * 2), (edge(left, -lean), size * 2)], fill=255)
        out.paste(strip, (0, 0), mask.resize((size, size), Image.LANCZOS))
        if i:
            ImageDraw.Draw(out).line([(left + lean, 0), (left - lean, size)], fill=(255, 255, 255, 255), width=3)
    draw = ImageDraw.Draw(out)
    draw.rectangle((0, 296, size, size), fill=(12, 10, 20, 255))
    draw.rectangle((0, 293, size, 297), fill=(255, 255, 255, 255))
    font = os.path.join(REPO, 'assets', 'fonts', 'copypaste-cuphead.ttf')
    for text, y, height, color in (('FNF 2024', 324, 34, (255, 214, 84)), ('COPY-PASTE', 366, 52, (255, 255, 255))):
        draw.text((size / 2, y), text, font=ImageFont.truetype(font, height), fill=color, anchor='mm', stroke_width=2, stroke_fill=(0, 0, 0))
    return out.convert('RGB')


def main():
    args = sys.argv[1:]
    out = SONGS
    if '--out' in args:
        i = args.index('--out')
        out = args[i + 1]
        del args[i:i + 2]
    if '--add' in args:
        i = args.index('--add')
        add(args[i + 1])
        del args[i:i + 2]
    copy = '--no-copy' not in args and out == SONGS
    wanted = [a for a in args if not a.startswith('--')]
    official = official_ids()
    os.makedirs(out, exist_ok=True)
    done = []
    if not wanted or 'copy_paste' in wanted:
        pack_cover().save(os.path.join(MODS if out == SONGS else out, 'copy_paste.png'), optimize=True)
        if copy:
            for build in ('debug', 'release'):
                dst = os.path.join(REPO, 'export', build, 'windows', 'bin', 'assets', 'shared', 'images', 'freeplay', 'covers')
                if os.path.isdir(dst):
                    shutil.copy2(os.path.join(MODS, 'copy_paste.png'), dst)
    shots = {os.path.splitext(os.path.basename(path))[0] for path in glob.glob(os.path.join(SHOTS, '*.png'))}
    shots = {s for s in shots if not s.endswith('_limpio')}  # el escenario sin personajes de -NoChars no es una cancion
    for song in sorted(shots | set(RIVALS)):
        if song in official or (wanted and song not in wanted):
            continue
        make = rival_cover if song in RIVALS else video_cover if song in VIDEO else portrait_cover if song not in SIN_RETRATO else cover
        make(song).save(os.path.join(out, song + '.png'), optimize=True)
        done.append(song)
    print('%d portadas en %s' % (len(done), out))
    if copy:
        for build in ('debug', 'release'):
            dst = os.path.join(REPO, 'export', build, 'windows', 'bin', 'assets', 'shared', 'images', 'freeplay', 'songs')
            if os.path.isdir(dst):
                for song in done:
                    shutil.copy2(os.path.join(SONGS, song + '.png'), dst)
                print('copiadas a', dst)
    return 0


if __name__ == '__main__':
    sys.exit(main())
