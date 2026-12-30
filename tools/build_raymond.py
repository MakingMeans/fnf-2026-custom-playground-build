"""Dibujos, sonidos, iconos y pagina de Raymond (24/12/2026, docs/specs/raymond.md).

uso: python -I tools/build_raymond.py [dibujos] [susto] [iconos] [sonidos] [pagina]     (sin nada, todo)

Sale de material local que no va al repo (`.claude/`): los retratos de la Reimu negra de Touhou 12.3 que recoloreo GPT, la voz y la
risa que dio el usuario (`.claude/maquetas-raymond/sonidos/`). La pagina, de art/raymond/. Escribe en assets/shared/:
  images/raymond/<cara>.png     las nueve caras, a su tamano (1,18) y con las mangas cortadas a regla rematadas
  images/raymond/scare.png      «El fallo», la cara del susto
  images/raymond/orb.png        el yin-yang de Reimu de Touhou 11, para «Girls are now playing...» (de images/danmaku/sprites; antes, ella de espaldas)
  (images/raymond/slash.png no sale de aqui: los seis spr_strike de Undertale en fila, de Giaxeri/Determination-Battle-Simulator)
  images/raymond/stake_*.png    los dibujos de los carteles de las dos apuestas
  data/raymond/icon_*.ico       el icono del .exe y de la ventana (backend/Raymond lo cambia): `before`, BF, y sus seis caras, de art/icons/raymond/
  data/raymond/shop.html        «The Offering Box»: art/raymond/shop.html con los fumos de art/raymond/fumos/ dentro
  sounds/raymond/*.ogg          su voz (subida 8 dB), su risa, el golpe del susto y los sonidos de Undertale de sus menus (snd_*, del repositorio del tajo)
"""
import base64
import io
import json
import math
import os
import random
import re
import struct
import subprocess
import sys
import xml.etree.ElementTree as ET

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageFont, ImageOps

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LOCAL = os.path.join(REPO, '.claude', 'maquetas-raymond')
GPT = os.path.join(REPO, '.claude', 'prompt-gpt-personajes', 'entrega-2026-12-23')
FACES = os.path.join(GPT, 'alternativas', 'reimu-12.3-negro', 'expresiones')
PAGE = os.path.join(REPO, 'art', 'raymond')
SHARED = os.path.join(REPO, 'assets', 'shared')
IMAGES = os.path.join(SHARED, 'images', 'raymond')
DATA = os.path.join(SHARED, 'data', 'raymond')
SOUNDS = os.path.join(SHARED, 'sounds', 'raymond')
FFMPEG = 'C:/Program Files/Krita (x64)/bin/ffmpeg.exe'
NAMES = ('neutral', 'happy', 'confident', 'confused', 'surprised', 'worried', 'determined', 'angry', 'defeated')
SCALE = 1.18
W, H = 1280, 720


# ------------------------------------------------------------------ dibujos
def soften_edge(im, right):
    """Remata los trozos cortados a regla en un lado del dibujo. Cada trozo, por separado y solo en su borde: el gohei, las cintas y lo que
    quede cerca no se tocan (el 24/12/2026 el remate partia el gohei en dos y se comia la punta de una cinta; lo vio el usuario)."""
    alpha = im.getchannel('A')
    x0, y0, x1, y1 = alpha.getbbox()
    px = alpha.load()
    edge, step = (x1 - 1, -1) if right else (x0, 1)
    solid = [all(px[edge + i * step, y] > 90 for i in range(2)) for y in range(im.height)] + [False]
    runs, start = [], None
    for y, on in enumerate(solid):
        if on and start is None:
            start = y
        elif not on and start is not None:
            runs.append((start, y - 1))
            start = None
    k = 4
    keep = Image.new('L', (im.width * k, im.height * k), 255)
    line = Image.new('L', keep.size, 0)
    for top, bottom in runs:
        if bottom - top < 5:
            continue

        def depth(y):  # casi nada en las puntas (ahi la tela llega inclinada: morder mas deja una muesca) y una onda suave en medio
            return 1 + 5 * abs(math.sin((y - top) / 44.0)) * min(1, (y - top) / 24.0, (bottom - y) / 24.0)

        pts = [((edge + step * depth(y)) * k, y * k) for y in range(top, bottom + 1)]
        out = (edge - step * 8) * k
        ImageDraw.Draw(keep).polygon([(out, pts[0][1])] + pts + [(out, pts[-1][1])], fill=0)
        ImageDraw.Draw(line).line(pts, fill=255, width=int(2.6 * k), joint='curve')
    keep = keep.resize(im.size, Image.LANCZOS)
    line = line.resize(im.size, Image.LANCZOS)
    ink = Image.new('RGBA', im.size, (18, 12, 28, 255))
    ink.putalpha(ImageChops.multiply(line, alpha))
    res = im.copy()
    res.putalpha(ImageChops.multiply(alpha, keep))
    res.alpha_composite(ink)
    return res


def soften_cuts(im):
    """Los dibujos de 512 traen mangas, gohei y lazo cortados a regla: se rematan con su contorno por los dos lados y por arriba."""
    im = soften_edge(soften_edge(im, False), True)
    return soften_edge(im.transpose(Image.TRANSPOSE), False).transpose(Image.TRANSPOSE)


# el dibujo pequeno viene con el pelo castano y restos de naranja y rojo: a los colores de sus retratos
SMALL = {tuple(a) + (255,): tuple(b) + (255,) for a, b in (
    ((69, 12, 37), (30, 24, 42)), ((36, 10, 33), (20, 14, 26)), ((59, 24, 40), (28, 23, 35)),  # contornos
    ((104, 59, 68), (58, 52, 66)), ((81, 41, 53), (42, 37, 50)), ((136, 80, 90), (84, 78, 94)),  # pelo
    ((230, 195, 215), (199, 192, 240)), ((166, 114, 140), (130, 120, 164)),  # sombra de lo blanco
    ((255, 153, 132), (119, 119, 138)), ((133, 42, 43), (60, 60, 70)))}  # motas y zapatos
# la marca de enfado de `angry`: es roja a proposito
KEEP_RED = {'angry': (180, 80, 240, 158)}


def source(name):
    """El dibujo de la entrega, sin los restos rojos del traje de antes: motas en los bordes y, junto a la coleta, un trozo que el
    recoloreado se dejo (lo vio el usuario, 24/12/2026). Pasan al gris del traje."""
    im = Image.open(os.path.join(FACES, name + '.png')).convert('RGBA')
    px = im.load()
    keep = KEEP_RED.get(name, (0, 0, 0, 0))

    def red(x, y, least, sat):
        r, g, b, a = px[x, y]
        return a > 0 and r - g > least and r - b > least and g - b < 0.35 * (r - b) and (r - min(g, b)) / r > sat

    def free(x, y):
        return 0 <= x < im.width and 0 <= y < im.height and not (keep[0] <= x < keep[2] and keep[1] <= y < keep[3])

    spots = {(x, y) for y in range(im.height) for x in range(im.width) if free(x, y) and red(x, y, 20, 0.36)}
    # y lo que las rodea, si tambien tira a rojo (el suavizado de su borde)
    spots |= {(x + i, y + j) for x, y in spots for i in (-1, 0, 1) for j in (-1, 0, 1) if free(x + i, y + j) and red(x + i, y + j, 8, 0.12)}
    for x, y in spots:
        r, g, b, a = px[x, y]
        v = round(0.35 * r + 0.65 * min(g, b))
        px[x, y] = (v, v, min(255, round(v * 1.08)), a)
    return im


def drawings():
    for name in NAMES:
        im = soften_cuts(source(name))
        im = im.resize((round(im.width * SCALE), round(im.height * SCALE)), Image.LANCZOS)
        # el dibujo acaba cortado a regla: lo de abajo, que tapa el cuadro de dialogo, se desvanece (se ve al salir y al irse)
        fade = Image.new('L', im.size, 255)
        for y in range(515, im.height):
            fade.paste(round(255 * (im.height - 1 - y) / (im.height - 516)), (0, y, im.width, y + 1))
        im.putalpha(ImageChops.multiply(im.getchannel('A'), fade))
        im.save(os.path.join(IMAGES, name + '.png'), optimize=True)
    danmaku = os.path.join(os.path.dirname(IMAGES), 'danmaku', 'sprites')
    orb = [s for s in ET.parse(danmaku + '.xml').getroot() if s.get('name') == 'reimu_yin_yang_0'][0]
    x, y, w, h = (int(orb.get(k)) for k in ('x', 'y', 'width', 'height'))
    Image.open(danmaku + '.png').convert('RGBA').crop((x, y, x + w, y + h)).save(os.path.join(IMAGES, 'orb.png'), optimize=True)
    glow = Image.new('RGBA', (190, 170), (150, 90, 220, 0))
    shine = Image.new('L', glow.size, 0)
    ImageDraw.Draw(shine).ellipse((40, 38, 150, 132), fill=150)
    glow.putalpha(shine.filter(ImageFilter.GaussianBlur(14)))
    glow.save(os.path.join(IMAGES, 'girls_glow.png'), optimize=True)
    for kind in ('card', 'ram', 'soul', 'door'):
        stake(kind).save(os.path.join(IMAGES, 'stake_%s.png' % kind), optimize=True)


def stake(kind):
    im = Image.new('RGBA', (40, 30), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    if kind == 'card':
        d.rectangle((2, 4, 37, 26), fill=(240, 210, 90))
        d.rectangle((2, 9, 37, 14), fill=(60, 50, 30))
        d.rectangle((7, 19, 16, 22), fill=(120, 100, 50))
    elif kind == 'ram':
        d.rectangle((1, 8, 38, 22), fill=(40, 150, 80))
        for i in range(4):
            d.rectangle((5 + i * 9, 11, 10 + i * 9, 18), fill=(20, 20, 24))
        for i in range(12):
            d.rectangle((3 + i * 3, 23, 4 + i * 3, 27), fill=(240, 200, 80))
    elif kind == 'door':  # una puerta abierta con luz: se va
        d.rectangle((10, 1, 29, 28), fill=(120, 84, 60))
        d.rectangle((12, 3, 27, 28), fill=(255, 244, 190))
        d.polygon(((12, 3), (20, 6), (20, 29), (12, 28)), fill=(168, 116, 78))
        d.rectangle((17, 16, 18, 18), fill=(255, 220, 90))
    else:
        heart = Image.open(os.path.join(SHARED, 'images', 'cards', 'heart.png')).convert('RGBA')
        im.alpha_composite(heart.resize((32, 32), Image.NEAREST), (4, 0), (0, 1, 32, 31))
    return im


# ------------------------------------------------------------------ el susto, «El fallo»
X0, Y0, K, SS = 148.0, 106.0, 6.4, 2


def scare():
    rng = random.Random(9)

    def point(x, y):
        return ((x - X0) * K * SS, (y - Y0) * K * SS)

    def layer():
        return Image.new('RGBA', (W * SS, H * SS), (0, 0, 0, 0))

    def stick(lay, blur=0):
        small = lay.resize((W, H), Image.LANCZOS)
        img.alpha_composite(small.filter(ImageFilter.GaussianBlur(blur)) if blur else small)

    def oval(d, cx, cy, rx, ry, fill):
        x, y = point(cx, cy)
        d.ellipse((x - rx * K * SS, y - ry * K * SS, x + rx * K * SS, y + ry * K * SS), fill=fill)

    def curve(a, b, c, n=60):
        return [point((1 - t) ** 2 * a[0] + 2 * (1 - t) * t * b[0] + t * t * c[0],
                      (1 - t) ** 2 * a[1] + 2 * (1 - t) * t * b[1] + t * t * c[1]) for t in (i / n for i in range(n + 1))]

    back = Image.new('RGBA', (512, 512), (8, 6, 14, 255))
    back.alpha_composite(source('neutral'))
    face = back.crop((int(X0), int(Y0), int(X0 + W / K), int(Y0 + H / K))).resize((W, H), Image.LANCZOS).convert('RGB')
    face = face.filter(ImageFilter.UnsharpMask(radius=5, percent=130, threshold=2))
    face = ImageEnhance.Brightness(ImageEnhance.Color(face).enhance(0.45)).enhance(0.72)
    img = ImageEnhance.Contrast(face).enhance(1.35).convert('RGBA')
    halo = layer()
    for cx in (223.5, 275.5):
        oval(ImageDraw.Draw(halo), cx, 158, 13, 16, (0, 0, 0, 255))
    stick(halo, 5)
    for cx in (224, 275.5):
        glow = Image.new('RGBA', img.size, (0, 0, 0, 0))
        ImageDraw.Draw(glow).ellipse(tuple(v / SS for v in (point(cx - 6, 152) + point(cx + 6, 166))), fill=(255, 10, 40, 235))
        img.alpha_composite(glow.filter(ImageFilter.GaussianBlur(13)))
    lay = layer()
    d = ImageDraw.Draw(lay)
    for cx in (224, 275.5):
        oval(d, cx, 159, 3.0, 4.2, (255, 40, 60, 255))
        oval(d, cx, 159, 0.9, 2.8, (255, 240, 240, 255))
    d.polygon(curve((224, 180), (249, 187), (275, 179)) + curve((275, 179), (249, 207), (224, 180)), fill=(0, 0, 0, 255))
    stick(lay)
    # canales separados, un doble arriba a un lado y unas pocas tiras desplazadas
    r, g, b = img.convert('RGB').split()
    out = Image.merge('RGB', (ImageChops.offset(r, 14, 0), g, ImageChops.offset(b, -14, 3)))
    ghost = out.resize((int(W * 1.16), int(H * 1.16)), Image.LANCZOS).crop((40, 20, 40 + W, 20 + H))
    out = Image.blend(out, ghost, 0.16)
    for y, h, dx, neg in ((64, 30, 70, False), (190, 14, -46, False), (322, 8, 120, True), (420, 46, -64, False),
                          (486, 12, 38, True), (588, 34, 92, False), (668, 18, -110, False)):
        band = ImageChops.offset(out.crop((0, y, W, y + h)), dx, 0)
        out.paste(ImageOps.invert(band) if neg else band, (0, y))
    lines = Image.new('L', (W, H), 0)
    d = ImageDraw.Draw(lines)
    for y in range(0, H, 4):
        d.line((0, y, W, y), fill=110, width=2)
    out.paste(Image.new('RGB', (W, H)), (0, 0), lines)
    d = ImageDraw.Draw(out)
    for _ in range(14):
        x = rng.choice((rng.randrange(0, 260), rng.randrange(960, 1180)))
        y = rng.randrange(120, H - 20)
        d.rectangle((x, y, x + rng.randrange(20, 130), y + rng.randrange(3, 10)),
                    fill=rng.choice(((255, 40, 70), (60, 255, 220), (245, 245, 245))))
    img = out.convert('RGBA')
    mask = Image.new('L', (W, H), 225)
    ImageDraw.Draw(mask).ellipse((150, -40, 1130, 700), fill=0)
    img.paste(Image.new('RGBA', (W, H), (0, 0, 0, 255)), (0, 0), mask.filter(ImageFilter.GaussianBlur(110)))
    rng = random.Random(11)
    n = Image.frombytes('L', (W // 2, H // 2), bytes(rng.randrange(256) for _ in range(W // 2 * H // 2)))
    n = n.resize((W, H), Image.NEAREST).convert('RGB')
    rgb = img.convert('RGB')
    Image.blend(rgb, ImageChops.overlay(rgb, n), 0.18).save(os.path.join(IMAGES, 'scare.png'), optimize=True)


# ------------------------------------------------------------------ iconos
def ico(path, pictures):
    """Un .ico con cada tamano en PNG (Windows los admite desde Vista)."""
    blobs = []
    for im in pictures:
        buf = io.BytesIO()
        im.save(buf, 'PNG', optimize=True)
        blobs.append(buf.getvalue())
    out = struct.pack('<HHH', 0, 1, len(pictures))
    at = 6 + 16 * len(pictures)
    for im, blob in zip(pictures, blobs):
        out += struct.pack('<BBBBHHII', im.width % 256, im.height % 256, 0, 0, 1, 32, len(blob), at)
        at += len(blob)
    with open(path, 'wb') as f:
        f.write(out + b''.join(blobs))


MOODS = ('neutral', 'happy', 'angry', 'scared', 'crazy', 'ko')
ICON_SIZES = (16, 24, 32, 48, 64, 128, 256)


def icons():
    """Los .ico de la partida: el de BF (hasta el susto) y las seis caras de Raymond (30/12/2026, art/icons/raymond/, aprobadas: no se retocan). Hasta
    32 px, del dibujo simplificado (`_small`). Native.exeHasIcon los distingue por su primer dibujo, el de 16: tienen que ser todos distintos."""
    folder = os.path.join(REPO, 'art', 'icons')
    own = {n: Image.open(os.path.join(folder, 'icon%d.png' % n)).convert('RGBA') for n in (16, 32, 64)}
    big = Image.open(os.path.join(folder, 'iconOG.png')).convert('RGBA')
    all_icons = {'before': [own[n].resize((n, n), Image.LANCZOS) if n in own else big.resize((n, n), Image.LANCZOS) for n in ICON_SIZES]}
    for mood in MOODS:
        large, small = (Image.open(os.path.join(folder, 'raymond', mood + end + '.png')).convert('RGBA') for end in ('', '_small'))
        all_icons[mood] = [(small if n <= 32 else large).resize((n, n), Image.LANCZOS) for n in ICON_SIZES]
    firsts = [pictures[0].tobytes() for pictures in all_icons.values()]
    assert len(set(firsts)) == len(firsts), 'dos iconos iguales a 16 px'
    for name, pictures in all_icons.items():
        ico(os.path.join(DATA, 'icon_%s.ico' % name), pictures)


# ------------------------------------------------------------------ sonidos y pagina
# decibelios: lo que sube la voz (sonaba por debajo de la musica) y el pico de los de Undertale
VOICE_GAIN, UT_PEAK = 8, -5


def sounds():
    for src, name in (('raymond_talk.wav', 'talk'), ('risa_corta.ogg', 'laugh_short'), ('risa_media.ogg', 'laugh_medium'),
                      ('risa_larga.ogg', 'laugh_long'), ('susto_b.ogg', 'scare')):
        src, out = os.path.join(LOCAL, 'sonidos', src), os.path.join(SOUNDS, name + '.ogg')
        if src.endswith('.ogg'):
            with open(src, 'rb') as a, open(out, 'wb') as b:
                b.write(a.read())
        else:
            encode(src, out, VOICE_GAIN)
    # los de Undertale vienen muy bajos: todos con el mismo pico
    for name in ('select', 'squeak', 'impact', 'bell', 'power', 'noise', 'vaporized'):
        src = os.path.join(LOCAL, 'sonidos', 'undertale', 'snd_%s.wav' % name)
        found = subprocess.run([FFMPEG, '-hide_banner', '-i', src, '-af', 'volumedetect', '-f', 'null', '-'], capture_output=True, text=True).stderr
        encode(src, os.path.join(SOUNDS, 'snd_%s.ogg' % name), UT_PEAK - float(re.search(r'max_volume: (-?[\d.]+)', found).group(1)))


def encode(src, out, gain):
    subprocess.run([FFMPEG, '-v', 'error', '-y', '-i', src, '-ac', '2', '-af', 'volume=%.1fdB' % gain, '-c:a', 'vorbis', '-strict', '-2', '-q:a', '6', out], check=True)


def data_url(raw, kind):
    return 'data:image/%s;base64,%s' % (kind, base64.b64encode(raw).decode('ascii'))


def page():
    """La plantilla con los fumos dentro (los dio el usuario, 24/12/2026: en la pagina no sale ella). `angry` es `classic` con las cejas puestas."""
    with open(os.path.join(PAGE, 'shop.html'), encoding='utf-8') as f:
        html = f.read()
    fumos = {}
    for name in ('classic', 'kart', 'office', 'standing', 'gohei', 'interview', 'id_card', 'angry'):
        with open(os.path.join(PAGE, 'fumos', name + '.jpg'), 'rb') as f:
            fumos[name] = data_url(f.read(), 'jpeg')
    face = io.BytesIO()
    Image.open(os.path.join(PAGE, 'fumos', 'classic.jpg')).crop((90, 40, 330, 280)).resize((64, 64), Image.LANCZOS).save(face, 'PNG', optimize=True)
    html = html.replace('{{FUMOS}}', json.dumps(fumos)).replace('{{FAVICON}}', data_url(face.getvalue(), 'png'))
    with open(os.path.join(DATA, 'shop.html'), 'w', encoding='utf-8', newline='\n') as f:
        f.write(html)


def note():
    """La hoja de la nota de Hellbent (key item): papel arrancado y con los filos quemados, y lo que alguien escribio al margen. El codigo lo escribe el juego."""
    rng = random.Random(4)
    w, h = 700, 540
    top = [(x, rng.randrange(0, 16)) for x in range(0, w, 18)] + [(w - 1, 6)]
    outline = top + [(w - 1, h - 1), (0, h - 1)]
    mask = Image.new('L', (w, h), 0)
    ImageDraw.Draw(mask).polygon(outline, fill=255)
    paper = Image.new('RGB', (w, h), (228, 216, 188))
    grain = Image.frombytes('L', (w // 3, h // 3), bytes(rng.randrange(225, 256) for _ in range(w // 3 * (h // 3))))
    paper = ImageChops.multiply(paper, grain.resize((w, h), Image.BILINEAR).convert('RGB'))
    burn = Image.new('L', (w, h), 255)
    ImageDraw.Draw(burn).line(outline + [outline[0]], fill=0, width=34, joint='curve')
    paper = Image.composite(paper, Image.new('RGB', (w, h), (110, 62, 34)), burn.filter(ImageFilter.GaussianBlur(16))).convert('RGBA')
    paper.putalpha(mask)
    paper.save(os.path.join(IMAGES, 'soul_paper.png'), optimize=True)  # la de las notas de las almas, sin lo escrito en rojo
    ink = Image.new('RGBA', (w, 150), (0, 0, 0, 0))
    hand = ImageFont.truetype('C:/Windows/Fonts/Inkfree.ttf', 36)
    pen, red = ImageDraw.Draw(ink), (170, 20, 26, 255)
    pen.text((24, 18), "That web page can't touch her.", font=hand, fill=red, stroke_width=1, stroke_fill=red)
    pen.text((52, 66), 'She lives in here. So do it in here.', font=hand, fill=red, stroke_width=1, stroke_fill=red)
    pen.line((60, 116, 420, 108), fill=red, width=3)
    paper.alpha_composite(ink.rotate(4, resample=Image.BICUBIC), (0, 282))
    paper.save(os.path.join(IMAGES, 'note_paper.png'), optimize=True)


STEPS = {'nota': note, 'dibujos': drawings, 'susto': scare, 'iconos': icons, 'sonidos': sounds, 'pagina': page}

if __name__ == '__main__':
    for folder in (IMAGES, DATA, SOUNDS):
        os.makedirs(folder, exist_ok=True)
    steps = sys.argv[1:] or list(STEPS)
    for step in steps:
        STEPS[step]()
        print('hecho', step)
    if 'dibujos' in steps:
        sys.path.insert(0, os.path.join(REPO, 'tools'))
        import apply_remaster  # los objetos redibujados por GPT, encima de los de aqui (los carteles de la apuesta)
        apply_remaster.main()
