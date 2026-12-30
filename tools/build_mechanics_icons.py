"""Los dibujos de los avisos de las mecanicas (30/12/2026; docs/specs/mechanics-notices.md): `images/mechanics/<id>.png`, de 96 px como mucho.

Salen del juego (sus notas, sus iconos y las piezas de los niveles de plataformas); lo que no existe suelto se compone aqui con flechas y corazones suyos.
Los usan el aviso de antes de la cuenta atras (substates/MechanicsNotice) y la pagina Mechanics del programa de Raymond (backend/MechanicsGuide).

    python tools/build_mechanics_icons.py             todos
    python tools/build_mechanics_icons.py knife soul  solo esos
    python tools/build_mechanics_icons.py --hoja X    ademas, una hoja con todos en X para mirarlos
"""
import os
import sys
import xml.etree.ElementTree as ET

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))).replace('\\', '/') + '/'
SH = ROOT + 'assets/shared/images/'
BG = ROOT + 'assets/base_game/shared/images/'
OUT = SH + 'mechanics/'
SIZE = 96
SMALL = Image.NEAREST
SOFT = Image.LANCZOS


def picture(path):
    return Image.open(path + '.png').convert('RGBA')


def frame(path, name):
    """El primer fotograma del atlas cuyo nombre empieza por `name`."""
    sheet = picture(path)
    for sub in ET.parse(path + '.xml').getroot():
        if sub.get('name').startswith(name):
            x, y, w, h = (int(float(sub.get(k))) for k in ('x', 'y', 'width', 'height'))
            return sheet.crop((x, y, x + w, y + h))
    raise SystemExit(f'{path}: no hay ningun fotograma {name}')


def fit(image, size=SIZE, pixel=False):
    """Recortada a lo que se ve y a `size` como mucho; los pixeles, siempre en veces enteras."""
    box = image.getbbox()
    if box:
        image = image.crop(box)
    k = size / max(image.size)
    if pixel:
        k = max(1, int(k))
    return image.resize((max(1, round(image.width * k)), max(1, round(image.height * k))), SMALL if pixel else SOFT)


def canvas():
    return Image.new('RGBA', (SIZE, SIZE), (0, 0, 0, 0))


def put(base, image, cx, cy):
    base.alpha_composite(image, (max(0, round(cx - image.width / 2)), max(0, round(cy - image.height / 2))))
    return base


def fade(image, amount):
    image = image.copy()
    image.putalpha(image.getchannel('A').point(lambda v: int(v * amount)))
    return image


# ---------------------------------------------------------------- las flechas de siempre, con sus colores
COLORS = {
    'left': ('purple0', 0xC24B99, 0x3C1F56), 'down': ('blue0', 0x00FFFF, 0x1542B7), 'up': ('green0', 0x12FA05, 0x0A4447), 'right': ('red0', 0xF9393F, 0x651038),
    'mid_right': ('red0', 0xFFCC00, 0x6B3A00), 'mid_left': ('purple0', 0x7A5CFF, 0x24145E),
}


def arrow(name, size):
    """Una nota: su dibujo lleva en rojo, verde y azul lo que en el juego son el relleno, el brillo y el borde."""
    prefix, fill, edge = COLORS[name]
    base = frame(SH + 'noteSkins/NOTE_assets', prefix)
    light = (255, 255, 255)
    fill, edge = [tuple(c >> s & 255 for s in (16, 8, 0)) for c in (fill, edge)]
    out = Image.new('RGBA', base.size)
    out.putdata([(*(min(255, (r * f + g * w + b * e) // 255) for f, w, e in zip(fill, light, edge)), a) for r, g, b, a in zip(*(band.tobytes() for band in base.split()))])
    return fit(out, size)


def pieces(kind, name, pixel=True):
    return fit(frame(SH + 'platform/' + kind, name), pixel=pixel)


def heart(size=64):
    return fit(picture(SH + 'cards/heart'), size, True)


def letters(text, size, color):
    font = ImageFont.truetype(find_font(), size)
    box = font.getbbox(text)
    out = Image.new('RGBA', (box[2] - box[0] + 8, box[3] - box[1] + 8))
    ImageDraw.Draw(out).text((4 - box[0], 4 - box[1]), text, font=font, fill=color, stroke_width=3, stroke_fill=(0, 0, 0))
    return out


def find_font():
    for folder, _, files in os.walk(ROOT + 'assets'):
        if '8bit-jve.ttf' in files:
            return os.path.join(folder, '8bit-jve.ttf')


def bars(colors, wide, step=22):
    out = canvas()
    draw = ImageDraw.Draw(out)
    for i, color in enumerate(colors):
        draw.rectangle((8 + i * step, 18 + i * 24, 8 + i * step + wide, 30 + i * 24), fill=color)
    return out


# ---------------------------------------------------------------- los avisos generales
def drain():
    out = put(canvas(), heart(), 40, 40)
    draw = ImageDraw.Draw(out)
    draw.polygon([(66, 44), (82, 44), (82, 68), (92, 68), (74, 90), (56, 68), (66, 68)], fill=(120, 170, 255), outline=(16, 20, 60), width=3)
    return out


def misses():
    out = put(canvas(), heart(), 40, 40)
    return put(out, letters('x2', 46, (255, 96, 96)), 68, 72)


def soul():
    out = canvas()
    ImageDraw.Draw(out).rectangle((6, 6, 89, 89), fill=(0, 0, 0), outline=(255, 255, 255), width=5)
    return put(out, heart(34), 48, 48)


def sketch():
    page = picture(SH + 'sketch/paper')
    drawing = picture(SH + 'sketch/fumo_classic')
    drawing = fit(drawing, int(page.width * 0.86))
    page.alpha_composite(drawing, ((page.width - drawing.width) // 2, int(page.height * 0.56 - drawing.height / 2)))
    return fit(page)


def moving():
    out = canvas()
    for x, angle, alpha in ((24, 24, 0.3), (72, -24, 0.3), (36, 12, 0.55), (60, -12, 0.55)):
        put(out, fade(arrow('up', 58).rotate(angle, Image.BICUBIC, True), alpha), x, 48)
    return put(out, arrow('up', 62), 48, 48)


def swap():
    out = put(canvas(), arrow('right', 50), 66, 25)
    return put(out, arrow('left', 50), 30, 71)


def flip():
    """Los pisotones de Demise: MX en el aire y las flechas, una arriba y otra abajo."""
    out = put(canvas(), fit(picture(SH + 'w14/mx-jump'), 74), 48, 30)
    put(out, arrow('up', 38), 24, 72)
    return put(out, arrow('down', 38), 72, 72)


def middle():
    out = canvas()
    ImageDraw.Draw(out).rectangle((1, 18, 94, 77), fill=(24, 24, 40), outline=(214, 214, 224), width=3)
    for i, name in enumerate(('left', 'down', 'up', 'right')):
        put(out, arrow(name, 15), 24 + i * 16, 36)
    return out


def invisible():
    ghost = fade(arrow('left', 88), 0.22)
    edge = arrow('left', 88).getchannel('A').point(lambda v: 255 if v > 90 else 0)
    out = put(canvas(), ghost, 48, 48)
    ox, oy = round(48 - edge.width / 2), round(48 - edge.height / 2)
    for y in range(edge.height):
        for x in range(edge.width):
            if edge.getpixel((x, y)) and (x + y) // 7 % 2 == 0:
                near = [(x + dx, y + dy) for dx, dy in ((-2, 0), (2, 0), (0, -2), (0, 2))]
                if any(not (0 <= a < edge.width and 0 <= b < edge.height) or not edge.getpixel((a, b)) for a, b in near):
                    out.putpixel((ox + x, oy + y), (214, 190, 240, 255))
    return out


def six_keys():
    out = canvas()
    for i, name in enumerate(('left', 'down', 'mid_right', 'mid_left', 'up', 'right')):
        put(out, arrow(name, 31), 16 + i % 3 * 32, 30 + i // 3 * 36)
    return out


def ghost():
    out = put(canvas(), arrow('down', 88), 48, 48)
    alpha = out.getchannel('A')
    alpha.putdata([v * max(0, min(100, 128 - (i // SIZE) * 128 // SIZE)) // 100 for i, v in enumerate(alpha.tobytes())])
    out.putalpha(alpha)
    return out


def vanish():
    """Ghost Train: la flecha se apaga y la nota sigue llegando."""
    out = put(canvas(), fade(arrow('up', 60), 0.2), 48, 32)
    return put(out, arrow('up', 60), 48, 64)


def twelve():
    """So Sorry: los doce corazones, con los dos ultimos gastados."""
    sheet = picture(SH + 'w3x/hp')
    size = sheet.height
    out = canvas()
    for i in range(12):
        one = sheet.crop((0, 0, size, size)) if i < 10 else sheet.crop((size, 0, size * 2, size))
        put(out, fit(one, 24), 12 + i % 4 * 24, 24 + i // 4 * 24)
    return out


def note(name, prefix):
    return fit(frame(BG + 'touhou-funkin/NOTE_' + name, prefix))


def sans_bones():
    """Choma: las dos notas de Sans, la azul y la naranja."""
    out = canvas()
    for i, name in enumerate(('BLUENOTE', 'ORANGENOTE')):
        put(out, fit(frame(BG + 'crossedout/UI/noteData/notes/' + name + '_assets', 'red0'), 62), 32 + i * 32, 32 + i * 32)
    return out


def trap_notes():
    """Trick or Trouble: las dos notas que no hay que tocar."""
    out = canvas()
    for i, name in enumerate(('GhostNote', 'HorrorNote')):
        put(out, fit(frame(BG + 'bikini/notes/' + name, 'red0'), 60), 30 + i * 36, 34 + i * 28)
    return out


def five_hearts():
    """SteamUnlocked: los corazones de Isaac, con uno y medio gastados."""
    out = canvas()
    for i, state in enumerate(('1', '1', '1', '0_5', '0')):
        put(out, fit(picture(BG + 'steamunlocked/hud/' + state), 30), (18, 48, 78, 33, 63)[i], 34 if i < 3 else 64)
    return out


# ---------------------------------------------------------------- los de cada cancion (30/12/2026)
def bad(path, prefix='red0'):
    return frame(path, prefix)


def two(a, b, size=60):
    """Dos dibujos en diagonal: el de arriba a la izquierda y el de abajo a la derecha."""
    out = put(canvas(), fit(a, size), size / 2 + 2, size / 2 + 2)
    return put(out, fit(b, size), SIZE - size / 2 - 2, SIZE - size / 2 - 2)


def four(*images):
    out = canvas()
    for i, image in enumerate(images):
        put(out, fit(image, 46), 24 + i % 2 * 48, 24 + i // 2 * 48)
    return out


def meter(fill, icon, level, size=SIZE):
    """El contador de al lado de las flechas (RageBar): su barra, llena hasta `level`, y su icono encendido."""
    bar, inside = picture(SH + 'meters/bar' + ('' if fill == 'red' else '-' + fill)), picture(SH + 'meters/fill-' + fill)
    top = round(9 + (460 - 9) * (1 - level))
    bar.alpha_composite(inside.crop((0, top, inside.width, inside.height)), (0, top))
    sign = picture(SH + 'meters/icon-' + icon)
    sign = fit(sign.crop((sign.width // 2, 0, sign.width, sign.height)), 62)
    out = put(canvas(), fit(bar, 94), 22, 48)
    return put(out, sign, 64, 34)


def strip(name, wide):
    """El primer dibujo de una tira."""
    sheet = picture(SH + name)
    return sheet.crop((0, 0, wide, sheet.height))


def half_bar():
    out = put(canvas(), heart(46), 48, 26)
    draw = ImageDraw.Draw(out)
    draw.rectangle((4, 60, 91, 82), fill=(0, 0, 0), outline=(255, 255, 255), width=3)
    draw.rectangle((49, 64, 87, 78), fill=(92, 230, 92))
    draw.rectangle((8, 64, 46, 78), fill=(84, 70, 124))
    return out


def attack_bar():
    """La barra de atacar de Undertale, con su cursor en el medio."""
    out = put(canvas(), fit(picture(BG + 'dustin/undertale/spr_target').crop((164, 0, 384, 117))), 48, 48)
    ImageDraw.Draw(out).rectangle((56, 14, 64, 81), fill=(255, 255, 255), outline=(0, 0, 0), width=2)
    return out


def captcha():
    out = canvas()
    draw = ImageDraw.Draw(out)
    draw.rectangle((4, 14, 91, 81), fill=(248, 249, 250), outline=(196, 200, 206), width=3)
    draw.rectangle((22, 24, 73, 71), fill=(255, 255, 255), outline=(150, 156, 164), width=4)
    draw.line((32, 48, 44, 60, 66, 32), fill=(30, 168, 82), width=9)
    return out


def dark_hole():
    """La luz se va: solo se ve alrededor de las flechas."""
    out = canvas()
    ImageDraw.Draw(out).rectangle((0, 8, 95, 87), fill=(10, 10, 22), outline=(120, 120, 150), width=3)
    glow = Image.new('L', (SIZE, SIZE))
    for r in range(40, 0, -1):
        ImageDraw.Draw(glow).ellipse((48 - r, 48 - r, 48 + r, 48 + r), fill=round(200 * (1 - r / 40) ** 0.7))
    out.paste(Image.new('RGBA', (SIZE, SIZE), (250, 240, 190, 255)), (0, 0), glow)
    return put(out, arrow('up', 36), 48, 48)


def closing():
    out = canvas()
    ImageDraw.Draw(out).rectangle((0, 8, 95, 87), fill=(10, 10, 16), outline=(150, 40, 50), width=3)
    for i, name in enumerate(('left', 'right')):
        put(out, arrow(name, 30), 31 + i * 34, 48)
    draw = ImageDraw.Draw(out)
    for x, way in ((6, 1), (89, -1)):
        draw.polygon([(x, 38), (x + 9 * way, 48), (x, 58)], fill=(255, 80, 90))
    return out


def near():
    out = canvas()
    for i, alpha in enumerate((0.12, 0.35, 1)):
        put(out, fade(arrow('up', 40), alpha), 48, (78, 50, 20)[i])
    return out


def spinning():
    out = canvas()
    for i, (angle, alpha) in enumerate(((180, 0.25), (110, 0.45), (45, 0.7))):
        put(out, fade(arrow('right', 44).rotate(angle, Image.BICUBIC, True), alpha), 20 + i * 14, 24 + i * 12)
    return put(out, arrow('right', 48), 70, 70)


def hold():
    out = canvas()
    draw = ImageDraw.Draw(out)
    draw.rectangle((38, 34, 57, 92), fill=(18, 250, 5, 170), outline=(10, 68, 71), width=3)
    return put(out, arrow('up', 58), 48, 30)


def screen(draw, box, line=(214, 214, 224)):
    draw.rectangle(box, fill=(24, 24, 40), outline=line, width=3)


def split():
    out = canvas()
    screen(ImageDraw.Draw(out), (1, 18, 94, 77))
    for i, name in enumerate(('left', 'down', 'up', 'right')):
        put(out, arrow(name, 17), (14, 32, 64, 82)[i], 38)
    return out


def mirrored():
    out = canvas()
    for i, name in enumerate(('left', 'right')):
        put(out, arrow(name, 40), 24 + i * 48, 24)
        put(out, arrow(('right', 'left')[i], 40), 24 + i * 48, 72)
    ImageDraw.Draw(out).line((4, 48, 91, 48), fill=(190, 220, 255), width=3)
    return out


def direction():
    out = canvas()
    screen(ImageDraw.Draw(out), (18, 1, 77, 94))
    put(out, fade(arrow('up', 34), 0.35), 48, 24)
    return put(out, arrow('up', 34), 48, 72)


def tilt():
    out = canvas()
    screen(ImageDraw.Draw(out), (12, 24, 83, 71))
    for i, name in enumerate(('left', 'down', 'up', 'right')):
        put(out, arrow(name, 14), 24 + i * 16, 38)
    return out.rotate(16, Image.BICUBIC)


def autoplay():
    out = put(canvas(), arrow('up', 62), 48, 34)
    return put(out, letters('AUTO', 34, (255, 236, 110)), 48, 78)


def empty():
    """Una flecha del HUD, vacia, y lo que cuesta pulsarla."""
    base = fit(frame(SH + 'noteSkins/NOTE_assets', 'arrowUP'), 72)
    return put(put(canvas(), base, 40, 40), letters('-2.5', 34, (255, 96, 96)), 64, 78)


def rain_wind():
    out = canvas()
    draw = ImageDraw.Draw(out)
    for x, y in ((10, 8), (38, 2), (66, 10), (88, 26), (6, 46), (88, 62), (22, 78), (62, 80)):
        draw.line((x, y, x - 7, y + 15), fill=(150, 200, 255), width=3)
    put(out, fade(arrow('up', 52), 0.3), 32, 48)
    return put(out, arrow('up', 52), 60, 48)


def flames():
    """El primer fotograma de las llamas de Gospel, con una flecha delante."""
    sheet = picture(SH + 'w4/flames')
    return fit(sheet.crop((0, 0, 150, sheet.height // 8)))


def board():
    """El tablero de Tetoris, con sus filas grises."""
    base, row = picture(SH + 'w9/board'), picture(SH + 'w9/row')
    for i, gap in enumerate((3, 6, 2, 7, 4)):
        base.alpha_composite(row.crop((gap * 240, 0, gap * 240 + 240, 24)), (8, 304 - 8 - 24 * (i + 1)))
    return fit(base)


def fear():
    """La barra del miedo, a medio llenar, y lo que quita."""
    bar = picture(BG + 'fight-or-flight/fearbarBG')
    ImageDraw.Draw(bar).rectangle((36, 120, 47, 274), fill=(255, 0, 0))
    bar.alpha_composite(picture(BG + 'fight-or-flight/fearbar'))
    out = put(canvas(), fit(bar), 24, 48)
    return put(put(out, heart(44), 68, 34), letters('-', 60, (255, 96, 96)), 70, 74)


def phantom():
    """La de Sonic.exe es casi negra: aqui, con mas luz, que se vea."""
    image = fit(frame(BG + 'you-cant-run/phantom', 'purple0'))
    bands = [band.point(lambda v: min(255, round(v * k))) for band, k in zip(image.split(), (1.9, 1.9, 1.9, 1.6))]
    return Image.merge('RGBA', bands)


def no_miss():
    skull = letters('0', 66, (255, 255, 255))
    out = put(canvas(), skull, 48, 34)
    return put(out, letters('MISS', 34, (255, 96, 96)), 48, 78)


def hits():
    out = put(canvas(), heart(), 42, 50)
    draw = ImageDraw.Draw(out)
    draw.polygon([(92, 2), (52, 34), (66, 38), (44, 62), (80, 40), (68, 34)], fill=(255, 226, 90), outline=(70, 40, 0), width=2)
    return out


def three_hearts():
    out = canvas()
    for i, state in enumerate(('1', '1', '0_5')):
        put(out, fit(picture(BG + 'steamunlocked/hud/' + state), 44), (24, 72, 48)[i], 28 if i < 2 else 68)
    return out


def almost_dead():
    out = put(canvas(), fade(heart(), 0.45), 48, 36)
    draw = ImageDraw.Draw(out)
    draw.rectangle((4, 72, 91, 90), fill=(180, 30, 40), outline=(0, 0, 0), width=3)
    draw.rectangle((84, 75, 88, 87), fill=(92, 230, 92))
    return out


def power():
    out = canvas()
    draw = ImageDraw.Draw(out)
    draw.rectangle((8, 28, 81, 68), fill=(16, 16, 20), outline=(230, 230, 236), width=4)
    draw.rectangle((82, 40, 89, 56), fill=(230, 230, 236))
    for i, color in enumerate(((236, 64, 64), (240, 190, 60))):
        draw.rectangle((15 + i * 16, 35, 27 + i * 16, 61), fill=color)
    return out


def silence():
    out = put(canvas(), fade(arrow('up', 60), 0.25), 48, 30)
    return put(out, letters('. . .', 58, (255, 255, 255)), 48, 74)


def weak():
    return put(put(canvas(), heart(), 40, 40), letters('+', 60, (120, 210, 120)), 74, 72)


def paper():
    out = put(canvas(), fit(picture(BG + 'no-party/paper')), 48, 48)
    ImageDraw.Draw(out).line((18, 54, 30, 40, 40, 58, 52, 42, 62, 56, 78, 42), fill=(230, 60, 60), width=4)
    return out


def quiz():
    out = canvas()
    for i, name in enumerate('abc'):
        put(out, fit(frame(SH + 'w14/quiz-' + name, 'purple0'), 48), (26, 70, 48)[i], (26, 26, 70)[i])
    return out


def broken_hud():
    out = canvas()
    for i, text in enumerate(('Sc0r#', '%&7?', 'M!ss@')):
        put(out, letters(text, 28, ((255, 255, 255), (255, 110, 140), (140, 220, 255))[i]), (40, 58, 44)[i], 20 + i * 28)
    return out


def cracked():
    out = canvas()
    draw = ImageDraw.Draw(out)
    draw.ellipse((14, 2, 81, 93), fill=(150, 196, 226), outline=(214, 170, 80), width=6)
    draw.line((46, 10, 40, 34, 56, 46, 44, 64, 52, 86), fill=(255, 255, 255), width=3)
    draw.line((40, 34, 22, 40), fill=(255, 255, 255), width=3)
    draw.line((56, 46, 74, 38), fill=(255, 255, 255), width=3)
    draw.line((44, 64, 26, 70), fill=(255, 255, 255), width=3)
    return out


def flood():
    out = canvas()
    ImageDraw.Draw(out).rectangle((0, 56, 95, 95), fill=(44, 120, 220, 170))
    return put(out, fit(frame(BG + 'abandoned/waterMario_NOTE_assets', 'blue0'), 70), 48, 44)



ICONS = {
    'space': lambda: fit(frame(BG + 'triple-trouble/ring', 'note circle')),
    'captcha': captcha,
    'object': lambda: fit(picture(SH + 'w13/objection')),
    'windup': lambda: fit(picture(SH + 'w13/key')),
    'wake': lambda: put(put(canvas(), letters('Z', 70, (170, 190, 255)), 34, 58), letters('z', 48, (214, 224, 255)), 74, 26),
    'attack': attack_bar,
    'half': half_bar,
    'ringnotes': lambda: fit(frame(BG + 'prey/ring', 'ring0000'), pixel=True),
    'badnotes': lambda: four(bad(SH + 'w12/error'), bad(SH + 'w11/scribble', 'blue0'), bad(SH + 'w8/nosignal', 'green0'), bad(SH + 'w6/cupcake', 'purple0')),
    'markov': lambda: fit(bad(BG + 'ddto/NOTE_assets-markov')),
    'markov_dead': lambda: put(put(canvas(), fit(bad(BG + 'ddto/NOTE_assets-markov'), 76), 40, 40), letters('X', 56, (255, 60, 60)), 74, 72),
    'phantom': phantom,
    'poison': lambda: fit(bad(BG + 'mario_madness/badMario_NOTE_assets')),
    'lasagna': lambda: fit(bad(SH + 'w2x/lasagna-note')),
    'fakes': lambda: put(put(canvas(), fade(arrow('down', 84), 0.4), 48, 48), letters('?', 64, (255, 255, 255)), 48, 48),
    'colors': lambda: two(frame(BG + 'gorefield/notes/types/blue-note', 'red0'), frame(BG + 'gorefield/notes/types/orange-note', 'red0')),
    'sword': lambda: fit(frame(BG + 'pibby/SwordNOTE_assets', 'red0')),
    'bullets': lambda: fit(frame(BG + 'dictator/BulletBillMario_NOTE_assets', 'red0')),
    'gold': lambda: put(put(canvas(), arrow('mid_right', 74), 48, 58), fit(picture(BG + 'world-is-mine/crown'), 52, True), 48, 16),
    'static': lambda: fit(frame(BG + 'too-slow/static_notes', 'red0')),
    'stolen': lambda: put(put(put(canvas(), fade(arrow('left', 40), 0.25), 22, 48), fade(arrow('left', 48), 0.5), 40, 48), arrow('left', 58), 64, 48),
    'silhouette': lambda: two(frame(SH + 'w6/silhouette-black', 'green0'), frame(SH + 'w6/silhouette-white', 'red0'), 58),
    'near': near,
    'spinning': spinning,
    'holds': hold,
    'split': split,
    'mirrored': mirrored,
    'direction': direction,
    'tilt': tilt,
    'wind': rain_wind,
    'botplay': autoplay,
    'empty': empty,
    'covers': lambda: put(put(canvas(), arrow('up', 60), 48, 32), fit(picture(SH + 'w11/cloud'), 92), 48, 66),
    'blackouts': dark_hole,
    'closing': closing,
    'broken_hud': broken_hud,
    'flames': flames,
    'meter': lambda: meter('green', 'battery', 0.35),
    'rising': lambda: meter('red', 'shock', 0.75),
    'fear': fear,
    'heat': lambda: meter('red', 'fire', 0.75),
    'board': board,
    'followers': lambda: fit(picture(SH + 'w4/followers').crop((9, 7, 62, 51))),
    'starpower': lambda: fit(picture(BG + 'star-gamble/PowerStar')),
    'shells': lambda: fit(strip('w13/shells', 96)),
    'rings': lambda: put(put(put(canvas(), fit(frame(BG + 'prey/ring', 'ring0000'), 46, True), 26, 28), fit(frame(BG + 'prey/ring', 'ring0000'), 46, True), 70, 28),
        fit(frame(BG + 'prey/ring', 'ring0000'), 46, True), 48, 68),
    'hearts3': three_hearts,
    'hits': hits,
    'nomiss': no_miss,
    'everything': lambda: four(frame(SH + 'w14/duck', 'red0'), picture(SH + 'w14/glitch0'), picture(SH + 'cards/heart'), moving()),
    'holdsheal': lambda: put(hold(), heart(34), 76, 74),
    'pills': lambda: two(frame(SH + 'w13/pill', 'red0'), frame(SH + 'w13/pill-bad', 'red0')),
    'weak': weak,
    'almost_dead': almost_dead,
    'mirror': cracked,
    'power': power,
    'silence': silence,
    'flood': flood,
    'quiz': quiz,
    'popups': lambda: put(fit(frame(BG + 'fatality/popups/popup-variant-1', 'end0000')), fit(picture(BG + 'fatality/popups/cursor'), 40, True), 76, 72),
    'write': paper,
    'drain': drain,
    'noheal': lambda: fit(picture(SH + 'w7/no-heal'), pixel=True),
    'misses': misses,
    'soul': soul,
    'sketch': sketch,
    'dodge': lambda: fit(picture(BG + 'last-course/warning')),
    'moving': moving,
    'swap': swap,
    'flip': flip,
    'middle': middle,
    'invisible': invisible,
    'sixkeys': six_keys,
    'ghost': ghost,
    'knife': lambda: note('knife', 'purple0'),
    'clock': lambda: note('clock', ''),
    'flandre': lambda: note('flandre', 'red0'),
    'vanish': vanish,
    'hearts12': twelve,
    'broken_heart': lambda: fit(frame(SH + 'w3x/heart', 'red0')),
    'ink': lambda: fit(frame(BG + 'crossedout/UI/noteData/notes/INKNOTE_choma', 'red0')),
    'sans_bones': sans_bones,
    'scares': lambda: fit(frame(BG + 'crossedout/bendy/Cutouts/BendyCutouts', '02 instance 10012')),
    'hide': lambda: fit(picture(SH + 'w12/eye').crop((1200, 0, 1500, 190))),
    'locks': lambda: fit(picture(SH + 'cards/lock')),
    'leaks': lambda: fit(picture(SH + 'w8/drain'), pixel=True),
    'hearts5': five_hearts,
    'rooms': lambda: fit(frame(BG + 'steamunlocked/stage/arrowsWarning', 'flechasaviso aviso0006')),
    'mud': lambda: fit(picture(BG + 'flintstone/hud/mud')),
    'traffic': lambda: fit(frame(BG + 'trick-or-trouble/hud/semaforo', 'yellow0')),
    'trick': trap_notes,
    'hk_power': lambda: fit(frame(BG + 'hakurei-ii/notes/power', 'purple0')),
    'hk_bullet': lambda: fit(frame(BG + 'hakurei-ii/notes/danmaku', 'red0')),
    'hk_bomb': lambda: fit(picture(BG + 'hakurei-ii/ui/star_green'), pixel=True),
    'hk_deathbomb': lambda: fit(picture(BG + 'hakurei-ii/ui/star_red'), pixel=True),
}

# ---------------------------------------------------------------- los tutoriales del mapa (1 a 11) y las piezas de las plataformas, para la pagina
star = lambda name: fit(frame(SH + 'items/stars', name), pixel=True)
node = lambda name, prefix: fit(frame(SH + 'overworld/' + name, prefix), pixel=True)
ICONS.update({
    'map_1': lambda: node('overworld_bf', ''),
    'map_2': lambda: star('map_full'),
    'map_3': lambda: fit(frame(SH + 'cards/cards', 'yellow'), pixel=True),
    'map_4': lambda: fit(frame(SH + 'items/items', 'green_tea'), pixel=True),
    'map_5': lambda: node('nodes/smw_castle', 'plain'),
    'map_6': lambda: fit(picture(SH + 'raymond/curses').crop((0, 0, 16, 16)), pixel=True),
    'map_7': lambda: node('gaster_door', ''),
    'map_8': lambda: fit(picture(SH + 'items/key'), pixel=True),
    'map_9': lambda: star('map_empty'),
    'map_10': lambda: node('level_dot', 'red'),
    'map_11': lambda: fit(picture(SH + 'items/secret_path'), pixel=True),
    'piece_walljump': lambda: pieces('bf', 'MarioJumpRight0000'),
    'piece_plank': lambda: pieces('things', 'wood_3'),
    'piece_spring': lambda: pieces('things', 'spring0000'),
    'piece_wallspring': lambda: pieces('celeste', 'wallspring0000'),
    'piece_check': lambda: pieces('celeste', 'flag0000'),
    'piece_key': lambda: pieces('celeste', 'key0000'),
    'piece_touch': lambda: pieces('celeste', 'touch_icon0000'),
    'piece_crystal': lambda: pieces('celeste', 'crystal0000'),
    'piece_bubble': lambda: pieces('celeste', 'bubble0000'),
    'piece_feather': lambda: pieces('celeste', 'feather0000'),
    'piece_zip': lambda: pieces('celeste', 'zip3_'),
    'piece_mover': lambda: pieces('celeste', 'arrow0000'),
    'piece_cloud': lambda: pieces('celeste', 'cloud0000'),
    'piece_puff': lambda: pieces('celeste', 'puff0000'),
    'piece_crumble': lambda: pieces('things', 'crumble_3'),
    'piece_creep': lambda: pieces('celeste', 'creep0000'),
    'piece_fall': lambda: pieces('things', 'grey_3'),
    'piece_log': lambda: pieces('things', 'log_3'),
    'piece_skewer': lambda: pieces('things', 'skewer_down'),
    'piece_press': lambda: pieces('celeste', 'face_mad'),
    'piece_beat': lambda: bars([(240, 73, 190), (73, 170, 240), (240, 73, 190)], 40),
    'piece_switch': lambda: fit(frame(SH + 'cards/switch', '')),
    'piece_wind': lambda: bars([(184, 216, 248)] * 3, 52, 14),
})


def main():
    args = sys.argv[1:]
    sheet = args.pop(args.index('--hoja') + 1) if '--hoja' in args else None
    args = [a for a in args if a != '--hoja']
    os.makedirs(OUT, exist_ok=True)
    for name in args or ICONS:
        ICONS[name]().save(OUT + name + '.png', optimize=True)
    print(len(args or ICONS), 'dibujos en', OUT)
    if sheet:
        out = Image.new('RGBA', (10 * 120, (len(ICONS) + 9) // 10 * 130), (0, 0, 0, 255))
        draw = ImageDraw.Draw(out)
        for i, name in enumerate(ICONS):
            icon = picture(OUT + name)
            out.alpha_composite(icon, (i % 10 * 120 + (120 - icon.width) // 2, i // 10 * 130 + (100 - icon.height) // 2))
            draw.text((i % 10 * 120 + 4, i // 10 * 130 + 108), name, fill='white')
        out.save(sheet)


if __name__ == '__main__':
    main()
