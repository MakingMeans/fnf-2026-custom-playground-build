"""Dibujos y sonidos de las cartas de los interruptores (14/12/2026): cartas, boton grande, salas del boton, corazon del
inventario, cuadros del tutorial del mapa y la piel de las flechas negras.

Uso:  python tools/build_cards.py            (todo)
      python tools/build_cards.py --preview  (ademas, una hoja con todo ampliado en la carpeta temporal)

Escribe en assets/shared/images/cards/, assets/shared/images/overworld/tutorial/, assets/shared/sounds/cards/ y
assets/shared/images/noteSkins/BLACK_NOTE_assets. Las cartas estan dibujadas aqui; el boton, sus bloques y la sala salen de la
hoja del Switch Palace de SMW que dio el usuario (art/overworld_source/smw_switch_palace.png, a su tamano); del mod Mario's
Madness se copian el BF de su cuadro de bienvenida (warpzone/bfintro, con nuestra pradera detras en vez de su desierto),
su tecla ENTER y tres sonidos, y de Friday Night Dustin' el corazon y dos sonidos de menu (solo se leen). Ver docs/CREDITS.md.
"""
import os
import random
import re
import shutil
import sys
import tempfile

from PIL import Image, ImageDraw
from mods_root import mod_dir  # noqa: E402  (carpeta de los mods de origen, solo lectura)

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHARED = os.path.join(ROOT, 'assets', 'shared')
MM = mod_dir('mamami') + '/assets/'
DUSTIN = mod_dir('dustin') + '/mods/dustin/'

# color de cada carta: (claro, normal, oscuro)
COLORS = {
    'yellow': ((255, 240, 120), (255, 214, 0), (200, 140, 0)),
    'green': ((136, 240, 120), (56, 208, 40), (24, 136, 32)),
    'red': ((255, 160, 152), (248, 80, 80), (176, 32, 48)),
    'blue': ((152, 200, 255), (64, 128, 248), (32, 64, 176)),
    'orange': ((255, 200, 120), (248, 136, 24), (184, 80, 8)),
    'purple': ((216, 168, 255), (160, 80, 232), (96, 32, 168)),
    'brown': ((216, 168, 120), (152, 88, 48), (96, 52, 24)),
    'black': ((152, 152, 176), (64, 64, 76), (32, 32, 42)),
}
ORDER = list(COLORS)
K = (0, 0, 0, 255)
W = (255, 255, 255, 255)


def rgba(c, a=255):
    return (c[0], c[1], c[2], a)


def new(w, h, fill=(0, 0, 0, 0)):
    return Image.new('RGBA', (w, h), fill)


def save(img, *path):
    out = os.path.join(SHARED, 'images', *path)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    img.save(out, optimize=True)


def sparrow(name, frames, *path):
    """Un atlas en una fila. frames = [(nombre, imagen)]; nombre sin numero = su fotograma 0000."""
    w = sum(f.width for _, f in frames)
    h = max(f.height for _, f in frames)
    sheet = new(w, h)
    x = 0
    lines = []
    for label, frame in frames:
        sheet.paste(frame, (x, 0))
        if not re.search(r'\d{4}$', label):
            label += '0000'
        lines.append('\t<SubTexture name="%s" x="%d" y="0" width="%d" height="%d"/>' % (label, x, frame.width, frame.height))
        x += frame.width
    save(sheet, *path, name + '.png')
    xml = '<?xml version="1.0" encoding="utf-8"?>\n<TextureAtlas imagePath="%s.png">\n%s\n</TextureAtlas>\n' % (name, '\n'.join(lines))
    with open(os.path.join(SHARED, 'images', *path, name + '.xml'), 'w', encoding='utf-8', newline='\n') as f:
        f.write(xml)


def outline(img, color=K):
    """Contorno de 1 px alrededor de lo opaco."""
    out = new(img.width, img.height)
    src = img.load()
    dst = out.load()
    for y in range(img.height):
        for x in range(img.width):
            if src[x, y][3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < img.width and 0 <= ny < img.height and src[nx, ny][3]:
                    dst[x, y] = color
                    break
    out.alpha_composite(img)
    return out


def art(rows, colors):
    img = new(max(len(r) for r in rows), len(rows))
    px = img.load()
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in colors:
                c = colors[ch]
                px[x, y] = c if len(c) == 4 else rgba(c)
    return img


# ---------------------------------------------------------------- iconos (el poder de cada carta)
def crop(img):
    return img.crop(img.getbbox())


def pad(img):
    out = new(img.width + 2, img.height + 2)
    out.alpha_composite(img, (1, 1))
    return out


def tint(img, color):
    flat = new(img.width, img.height, rgba(color))
    flat.putalpha(img.getchannel('A'))
    return flat


def icon(card):
    """El dibujo de la carta con su contorno negro entero."""
    return crop(outline(pad(icon_art(card))))


def icon_art(card):
    light, mid, dark = COLORS[card]
    pal = {'#': K, 'W': W, 'l': light, 'c': mid, 'd': dark}
    # las cartas reformadas (20/12/2026, maqueta 02 aprobada): el dado de la amarilla y la nota mala con cruz de la roja; la azul, la
    # de la lamina 02, y la cafe, la A de la 02b (elegidas el 20/12/2026); la naranja, el corazon partido en zigzag (C de la 02c)
    # sombreado como la cafe (02d)
    # 21/12/2026: visto bueno a la 02e, todas sombreadas como la cafe (la verde, el ojo en el triangulo: la B de la 02d)
    shade = dict(pal, p=tuple((a + b) // 2 for a, b in zip(W, light)), k=(46, 46, 58), H=(210, 210, 226), G=(150, 150, 168), g=(98, 98, 116))
    if card == 'yellow':  # dado: el azar de las vidas que se cuentan
        return art(['.ddddddddddd.', 'dWWWWWWWWWWld', 'dW##WWWW##Wld', 'dW##WWWW##Wld', 'dWWWWWWWWWWld', 'dWWWW##WWWWld', 'dWWWW##WWWWld',
                    'dWWWWWWWWWWld', 'dW##WWWW##Wld', 'dW##WWWW##Wld', 'dllllllllllld', 'dcccccccccccd', '.ddddddddddd.'], shade)
    if card == 'blue':  # escudo con corazon: el drenaje no entra
        return art(['ddddddddddd', 'dWllllllccd', 'dllWWlWWccd', 'dlWWWWWWpcd', 'dlWWWWWWpcd', 'dllWWWWpccd', '.dllWWpccd.', '.dlllpcccd.',
                    '..dllcccd..', '...dlccd...', '....dcd....', '.....d.....'], shade)
    if card == 'green':  # el ojo en el triangulo: se gana mas vida
        return art(['......d......', '.....dWd.....', '.....dld.....', '....dllcd....', '....dllcd....', '...dlWWWcd...', '...dWcdcWd...',
                    '..dWWd#dWWd..', '..dlWcdcWcd..', '.dllWWWWWccd.', '.dlllllccccd.', 'ddddddddddddd'], shade)
    if card == 'red':  # nota mala con una cruz: las notas malas no hacen nada
        img = new(15, 15)
        img.alpha_composite(art(['.....k.....', '....kHk....', '...kHGgk...', '..kHGGGgk..', '.kHGGGGGgk.', 'kkkHGGGgkkk', '..kHGGGgk..', '..kHGGGgk..',
                                 '..kHGGGgk..', '..kgggggk..', '..kkkkkkk..'], shade), (0, 0))
        img.alpha_composite(outline(pad(art(['.ddddddd.', 'dllllllcd', 'dlWllcWcd', 'dllWlWccd', 'dlllWcccd', 'dllWcWccd', 'dlWcccWcd', 'dcccccccd',
                                             '.ddddddd.'], shade))), (5, 5))
        return img
    if card == 'purple':  # flecha con candado: las flechas no se mueven
        img = new(17, 16)
        img.alpha_composite(art(['......d......', '.....dWd.....', '....dWlcd....', '...dWllccd...', '..dWlllcccd..', '.dWllllccccd.', 'ddddWllccdddd',
                                 '...dWllccd...', '...dlllccd...', '...dlllccd...', '...dcccccd...', '...ddddddd...'], shade))
        img.alpha_composite(outline(pad(art(['..ooooo..', '.oo...oo.', '.o.....o.', 'ooooooooo', 'oWyyyyyYo', 'oyyy#yyYo', 'oyyy#YYYo', 'oYYYYYYYo',
                                             'ooooooooo'], {'o': (168, 104, 16), 'y': (255, 224, 96), 'Y': (232, 168, 32), '#': K, 'W': W}))), (6, 5))
        return img
    if card == 'orange':  # corazon partido: los fallos quitan la mitad
        return art(['..ddd...kkk..', '.dlccd.kGggk.', 'dlWWd#kkgHHgk', 'dcWccdd#kgggk', 'dcccd#kkGgggk', '.dcccdd#kggk.', '..dcd#kkGgk..',
                    '...dcd#kgk...', '....dd#kk....', '.....d#k.....', '......#......'],
                   dict(pal, g=(72, 72, 86), G=(120, 120, 138), k=(40, 40, 50), H=(170, 170, 186)))
    if card == 'blue-old2':  # escudo con corazon, plano (hasta el 21/12/2026)
        return art(['ddddddddddd', 'dcccccccccd', 'dccWWcWWccd', 'dcWWWWWWWcd', 'dcWWWWWWWcd', 'dccWWWWWccd', 'dcccWWWcccd',
                    '.dcccWcccd.', '..dcccccd..', '...dcccd...', '....ddd....'], pal)
    if card == 'brown':  # la tecla ESPACIO: se pulsa sola
        return art(['.ddddddddddd.', 'dWlllllllllcd', 'dll#lllll#lcd', 'dll#######lcd', 'dlllllllllccd', 'dcccccccccccd', '.ddddddddddd.'], pal)
    if card == 'yellow-old2':  # dado plano (hasta el 21/12/2026)
        return art(['.llllllllll.', 'lWWWWWWWWWWl', 'lW##WWWW##Wl', 'lW##WWWW##Wl', 'lWWWWWWWWWWl', 'lWWWW##WWWWl', 'lWWWW##WWWWl',
                    'lWWWWWWWWWWl', 'lW##WWWW##Wl', 'lW##WWWW##Wl', 'lWWWWWWWWWWl', '.cccccccccc.', '..dddddddd..'], pal)
    if card == 'red-old2':  # nota mala con una cruz, plana (hasta el 21/12/2026)
        bad = {'#': K, 'W': W, 'r': (232, 32, 40)}
        img = new(15, 15)
        img.alpha_composite(art(['.....g.....', '....gGg....', '...gGGGg...', '..gGGGGGg..', '.gGGGGGGGg.', 'gggGGGGGggg', '...gGGGg...', '...gGGGg...',
                                 '...gGGGg...', '...ggggg...'], {'g': (70, 70, 84), 'G': (150, 150, 168)}), (0, 0))
        badge = art(['rrrrrrr', 'rWrrrWr', 'rrWrWrr', 'rrrWrrr', 'rrWrWrr', 'rWrrrWr', 'rrrrrrr'], bad)
        img.alpha_composite(outline(pad(badge)), (6, 6))
        return img
    if card == 'yellow-old':  # la cara de Gaster: avisaba de los secretos (hasta el 20/12/2026)
        return art([
            '....WWWWW....',
            '..WWW#WWWWW..',
            '.WWWW#WWWWWW.',
            '.WWWWW#WWWWW.',
            'WWWWW#WWWWWWW',
            'WW###WWWW##WW',
            'W####WWW####W',
            'WW###WWWW##WW',
            'WWWWWWWWWW#WW',
            'WWWWWWWWW#WWW',
            '.W#WWWWWWW#W.',
            '.WW#######WW.',
            '..WWWWWWWWW..',
            '....WWWWW....'], pal)
    if card == 'green-old2':  # corazon con un mas (hasta el 21/12/2026)
        return art([
            '..lll...ccc..',
            '.llccc.ccccc.',
            'llccccccccccc',
            'lccccWWWccccc',
            'lccccWWWccccc',
            'lccWWWWWWWccd',
            'cccWWWWWWWccd',
            '.ccWWWWWWWcd.',
            '..cccWWWccd..',
            '...ccWWWcd...',
            '....ccccd....',
            '.....ccd.....',
            '......d......'], pal)
    if card == 'red-old':  # escudo: se perdia menos vida (hasta el 20/12/2026)
        return art([
            'WWWWWWWWWWWWW',
            'WlllllcccccdW',
            'WlllllcccccdW',
            'WllllWWWcccdW',
            'WllllWWWcccdW',
            'WllWWWWWWWcdW',
            'WllWWWWWWWcdW',
            'WllWWWWWWWcdW',
            '.WllcWWWccdW.',
            '.WWlcWWWcdWW.',
            '..WWcccddWW..',
            '...WWcdWW....',
            '....WWWWW....',
            '......W......'], pal)
    if card == 'blue-old':  # gota de veneno dentro de una burbuja (hasta el 20/12/2026)
        img = new(15, 15)
        d = ImageDraw.Draw(img)
        d.ellipse((0, 0, 14, 14), fill=rgba(mid), outline=rgba(light))
        d.ellipse((2, 2, 12, 12), fill=rgba(dark))
        img.alpha_composite(art([
            '...p...',
            '...p...',
            '..pqp..',
            '.pqqpp.',
            '.pqpppp',
            'pqppppo',
            'ppppppo',
            '.ppppo.',
            '..ooo..'], {'p': (176, 72, 224), 'q': (232, 176, 255), 'o': (104, 24, 144)}), (4, 3))
        d.point((3, 4), W)
        d.point((4, 3), W)
        return img
    if card == 'orange-old':  # estrella: mas EXP (hasta el 20/12/2026)
        return art([
            '......W......',
            '.....lWl.....',
            '.....lcl.....',
            '....llccd....',
            'lllllcccccccl',
            '.llcc#c#cccd.',
            '..lcc#c#ccd..',
            '...lcccccd...',
            '...lccccccd..',
            '..lccccccccd.',
            '..lccd.dcccd.',
            '.lcd.....dcd.',
            '.dd.......dd.'], pal)
    if card == 'purple-old2':  # flecha con candado, plana (hasta el 21/12/2026)
        img = new(17, 16)
        img.alpha_composite(art([
            '......W......',
            '.....WlW.....',
            '....WlccW....',
            '...WlccccW...',
            '..WlccccccW..',
            '.WlccccccccW.',
            'WWWWlcccWWWWW',
            '...WlcccW....',
            '...WlcccW....',
            '...WlcccW....',
            '...WlcccW....',
            '...WWWWWW....'], pal))
        img.alpha_composite(outline(pad(art([
            '..yyy..',
            '.y...y.',
            '.y...y.',
            'yyyyyyy',
            'yyy#yyy',
            'yyy#yyy',
            'yyyyyyy'], {'y': (255, 224, 96), '#': K}))), (7, 6))
        return img
    if card == 'brown-old':  # calavera con una tirita: se salvaba de un golpe mortal (hasta el 20/12/2026)
        return art([
            '...WWWWWWW...',
            '..WWWWWWWWW..',
            '.WWWWWWWllWW.',
            '.WWWWWWllcWW.',
            'WWWWWWllcclWW',
            'WW###WWcl##WW',
            'WW###WWW###WW',
            'WW###WWW###WW',
            'WWWWWW#WWWWWW',
            '.WWWW###WWWW.',
            '..WWWWWWWWW..',
            '..WW#W#W#WW..',
            '..WW#W#W#WW..',
            '...WWWWWWW...'], pal)
    # black: la flecha negra, con sombras rosa y celeste y dos tiras corridas
    arrow = art([
        '......W......',
        '.....W#W.....',
        '....W###W....',
        '...W#####W...',
        '..W#######W..',
        '.W#########W.',
        'WWWWW###WWWWW',
        '....W###W....',
        '....W###W....',
        '....W###W....',
        '....W###W....',
        '....WWWWW....'], {'W': W, '#': (12, 12, 18)})
    img = new(17, 12)
    for layer, dx in ((tint(arrow, (255, 0, 128)), -1), (tint(arrow, (0, 232, 255)), 1), (arrow, 0)):
        for y in range(arrow.height):
            shift = {3: 1, 4: 1, 8: -1, 9: -1}.get(y, 0)
            img.alpha_composite(layer.crop((0, y, arrow.width, y + 1)), (2 + dx + shift, y))
    return crop(img)


# ---------------------------------------------------------------- las cartas: una baraja de poker
# Diseno elegido por el usuario entre ocho maquetas (14/12/2026): del 8 al as por el orden de los mundos, y la negra es el
# comodin. El palo es el poder de la carta en pequeno.
CARD_W, CARD_H = 38, 54
CREAM = (252, 248, 232)
RANKS = {'yellow': '8', 'green': '9', 'red': '10', 'blue': 'J', 'orange': 'Q', 'purple': 'K', 'brown': 'A', 'black': 'JOKER'}
INK = {'yellow': (200, 136, 0), 'green': (16, 144, 40), 'red': (216, 16, 32), 'blue': (24, 64, 208), 'orange': (224, 104, 0),
       'purple': (128, 40, 200), 'brown': (120, 68, 32), 'black': (240, 240, 248)}
DIGITS = {  # indices, a 5x7
    '8': '.###./##.##/##.##/.###./##.##/##.##/.###.', '9': '.###./##.##/##.##/.####/...##/##.##/.###.',
    '10': '#.###/#.#.#/#.#.#/#.#.#/#.#.#/#.#.#/#.###', 'J': '..###/...##/...##/...##/##.##/##.##/.###.',
    'Q': '.###./##.##/##.##/##.##/##.##/.###./...##', 'K': '##.##/##.##/####./###../####./##.##/##.##',
    'A': '.###./##.##/##.##/##.##/#####/##.##/##.##',
}
JOKER = ['..#/..#/..#/#.#/.#.', '.#./#.#/#.#/#.#/.#.', '#.#/#.#/##./#.#/#.#', '###/#../##./#../###', '##./#.#/##./#.#/#.#']
PIPS = {  # palos, a 5x5
    'yellow': '.###./#.#.#/#####/#...#/.###.', 'green': '.#.#./#####/#####/.###./..#..', 'red': '#####/#####/#####/.###./..#..',
    'blue': '..#../.###./#####/#####/.###.', 'orange': '..#../#####/.###./.###./#...#', 'purple': '.###./.#.#./#####/##.##/#####',
    'brown': '.###./#.#.#/#####/.###./.#.#.',
}


def card_base(fill, rim=None):
    img = new(CARD_W, CARD_H)
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((0, 0, CARD_W - 1, CARD_H - 1), 3, fill=K)
    d.rounded_rectangle((1, 1, CARD_W - 2, CARD_H - 2), 2, fill=rgba(fill), outline=rgba(rim or fill))
    return img, d


def stamp(img, rows, x, y, color):
    img.alpha_composite(art(rows.split('/'), {'#': rgba(color)}), (x, y))


def card_figure(card):
    """El recuadro del centro, doble como en las figuras de una baraja: del derecho arriba y del reves abajo."""
    w, h = 20, 46
    light = COLORS[card][0]
    ink = INK[card]
    ground, stripe = [tuple(round(c + (255 - c) * t) for c in light) for t in (.5, .15)]
    if card == 'black':
        ground, stripe = (64, 64, 80), (44, 44, 56)
    img = new(w, h, rgba(ground))
    d = ImageDraw.Draw(img)
    for x in range(-h, w, 4):
        d.line((x, h, x + h, 0), fill=rgba(stripe))
    ic = icon(card)
    x, y = w // 2 - ic.width // 2, 12 - ic.height // 2
    shadow = new(ic.width, ic.height, (0, 0, 0, 70))
    shadow.putalpha(ic.getchannel('A').point(lambda a: 70 if a else 0))
    for layer, dx, dy in ((shadow, 1, 1), (ic, 0, 0)):  # el candado y la flecha negra rozan el borde: se recorta lo que sobra
        full = new(w, h)
        full.paste(layer, (x + dx, y + dy))
        img.alpha_composite(full)
    below = Image.new('L', (w, h), 0)
    ImageDraw.Draw(below).polygon([(0, 26), (w - 1, 19), (w, h), (0, h)], fill=255)
    img.paste(img.rotate(180), (0, 0), below)
    d = ImageDraw.Draw(img)
    d.line((0, 26, w - 1, 19), fill=rgba(ink))
    d.rectangle((0, 0, w - 1, h - 1), outline=rgba(ink))
    return img


def card_front(card):
    img, _ = card_base((24, 24, 32), (112, 112, 128)) if card == 'black' else card_base(CREAM)
    img.paste(card_figure(card), (9, 4))
    corner = new(CARD_W, CARD_H)
    if card == 'black':
        for i, letter in enumerate(JOKER):
            stamp(corner, letter, 4, 4 + i * 6, INK[card])
    else:
        stamp(corner, DIGITS[RANKS[card]], 3, 4, INK[card])
        stamp(corner, PIPS[card], 3, 13, INK[card])
    img.alpha_composite(corner)
    img.alpha_composite(corner.rotate(180))
    return img


def card_back():
    """El dorso (mientras gira): el rojo de las barajas, con la admiracion de los interruptores."""
    red = (184, 16, 32)
    img, d = card_base(CREAM)
    d.rectangle((3, 3, CARD_W - 4, CARD_H - 4), fill=red)
    for y in range(4, CARD_H - 4):
        for x in range(4, CARD_W - 4):
            if (x + y) % 4 == 0 or (x - y) % 4 == 2:
                img.putpixel((x, y), (248, 152, 152, 255))
    d.ellipse((9, 17, 28, 36), fill=red, outline=CREAM)
    d.rectangle((18, 21, 19, 28), fill=CREAM)
    d.rectangle((18, 30, 19, 31), fill=CREAM)
    return img


def card_locked():
    """Hueco de una carta que aun no se tiene: borde a rayas y una interrogacion."""
    img = new(CARD_W, CARD_H)
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((1, 1, CARD_W - 2, CARD_H - 2), 2, fill=(14, 14, 20, 255))
    gray = (104, 104, 120, 255)
    for x in range(2, CARD_W - 2):
        if x % 5 < 3:
            d.point((x, 1), gray)
            d.point((x, CARD_H - 2), gray)
    for y in range(2, CARD_H - 2):
        if y % 5 < 3:
            d.point((1, y), gray)
            d.point((CARD_W - 2, y), gray)
    mark = art(['.###.', '#...#', '....#', '...#.', '..#..', '..#..', '.....', '..#..'], {'#': gray})
    img.alpha_composite(mark.resize((10, 16), 0), (14, 19))
    return img


def card_slot():
    """Hueco vacio donde se equipa una carta."""
    img = new(CARD_W, CARD_H)
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((0, 0, CARD_W - 1, CARD_H - 1), 3, fill=(255, 255, 255, 255))
    d.rounded_rectangle((1, 1, CARD_W - 2, CARD_H - 2), 2, fill=(0, 0, 0, 255))
    return img


def card_chain():
    """Segundo hueco mientras no se le compra a Gaster: con un candado."""
    img = card_slot()
    d = ImageDraw.Draw(img)
    d.rectangle((1, 1, CARD_W - 2, CARD_H - 2), fill=(22, 22, 28, 255))
    d.arc((13, 17, 24, 32), 180, 360, fill=(160, 160, 176, 255), width=2)
    d.rectangle((11, 25, 26, 36), fill=(160, 160, 176, 255))
    d.rectangle((18, 29, 19, 33), fill=(22, 22, 28, 255))
    return img


# ---------------------------------------------------------------- el boton, sus bloques y la sala (Switch Palace de SMW)
# La hoja que dio el usuario (14/12/2026), a su tamano original. De ella salen tal cual el amarillo y el verde; los otros
# seis son el dibujo del verde con su paleta. El rojo y el azul de la hoja son rosa y lila sin pulsar: aqui llevan los de sus
# interruptores del mapa (nodes/smw_switch), que son los que el usuario prefirio tambien a los puros.
SHEET = os.path.join(ROOT, 'art', 'overworld_source', 'smw_switch_palace.png')
CLEAR = (255, 128, 255)  # el rosa de la hoja: transparente
SWITCH_X = {'yellow': 0, 'green': 40}  # columnas del boton montado sobre su base
BLOCK_X = {'green': 0, 'yellow': 168}  # columnas del bloque "!" y de su hueco punteado
RECOLOR = {  # claro, normal, oscuro
    'red': ((248, 88, 88), (232, 64, 64), (160, 32, 40)),
    'blue': ((72, 128, 248), (56, 104, 232), (32, 64, 160)),
    'orange': ((248, 144, 32), (232, 112, 0), (168, 72, 0)),
    'purple': ((184, 88, 248), (152, 56, 216), (96, 24, 160)),
    'brown': ((176, 112, 64), (144, 80, 40), (96, 48, 16)),
    'black': ((88, 88, 104), (64, 64, 76), (32, 32, 42)),
}
GREENS = {(0, 248, 0): 0, (0, 200, 0): 1, (0, 184, 0): 1, (0, 128, 0): 2, (0, 120, 0): 2}


def piece(x, y, w, h):
    img = Image.open(SHEET).convert('RGBA').crop((x, y, x + w, y + h))
    px = img.load()
    for yy in range(h):
        for xx in range(w):
            if px[xx, yy][:3] == CLEAR:
                px[xx, yy] = (0, 0, 0, 0)
    return img


def recolor(img, card):
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            shade = GREENS.get(px[x, y][:3])
            if shade is not None and px[x, y][3] > 0:
                px[x, y] = rgba(RECOLOR[card][shade])
    return img


def big_switch(card, pressed):
    """El boton en su base: entero (32x32) o hundido (32x16, apoyado abajo del mismo recuadro)."""
    if card in RECOLOR:
        return recolor(big_switch('green', pressed), card)
    x = SWITCH_X[card]
    if not pressed:
        return piece(3 + x, 210, 32, 32)
    img = new(32, 32)
    img.paste(piece(163 + x, 226, 32, 16), (0, 16))
    return img


def block(card, solid):
    """El bloque "!" de su color, o el hueco punteado que hay hasta que se pulsa el boton."""
    if card == 'black' and not solid:  # en negro, los puntos no se verian sobre el fondo
        img = block('green', False)
        return tint(img, (176, 176, 200))
    if card in RECOLOR:
        return recolor(block('green', solid), card)
    return piece((3 if solid else 27) + BLOCK_X[card], 82, 16, 16)


ROOM_MARGIN = 16  # lo que sobra por cada lado, para que al temblar la pantalla no se vea el borde


def room():
    """La sala: 160x90 (x8 en pantalla) y un bloque mas por cada lado. Techo, suelo y paredes rayados, y rombos detras."""
    top, bottom, left, right = 16, 64, 8, 152  # el hueco, en pixeles de la pantalla
    wall = lambda cx, cy: piece(3 + cx * 16, 138 + cy * 16, 16, 16)
    corner = lambda cx, cy: piece(59 + cx * 16, 138 + cy * 16, 16, 16)
    tiles = {
        (0, 0): piece(171, 138, 16, 16),  # fondo
        (0, -1): wall(1, 2), (0, 1): wall(1, 0), (-1, 0): wall(2, 1), (1, 0): wall(0, 1),  # techo, suelo y paredes
        (-1, -1): corner(0, 0), (1, -1): corner(1, 0), (-1, 1): corner(0, 1), (1, 1): corner(1, 1),
    }
    fill = wall(1, 1)
    img = new(160 + ROOM_MARGIN * 2, 90 + ROOM_MARGIN * 2)
    for y in range(top - 48, 90 + ROOM_MARGIN, 16):
        for x in range(left - 32, 160 + ROOM_MARGIN, 16):
            side = (-1 if x < left else 1 if x >= right else 0, -1 if y < top else 1 if y >= bottom else 0)
            edge = left - 16 <= x <= right and top - 16 <= y <= bottom  # los que tocan el hueco; mas alla, relleno
            img.paste(tiles[side] if edge else fill, (x + ROOM_MARGIN, y + ROOM_MARGIN))
    return img.convert('RGB')


# ---------------------------------------------------------------- tutorial: el cuadro de Mario's Madness con nuestra pradera
BOX_W, BOX_H = 214, 213
BOX_BG = (149, 156, 247, 255)


def box_pattern():
    """El cuadro vacio: malva con simbolitos claros, como el de Mario's Madness, y borde negro."""
    stamps = [
        ['...#...', '...#...', '.#####.', '..###..', '.##.##.', '.#...#.'],            # estrella
        ['..###..', '.#####.', '.#####.', '###.###', '#######', '..###..', '.#####.'],   # trebol
        ['..###..', '.#...#.', '..###..', '...#...', '#..#..#', '##.#.##', '.#####.'],   # ancla
        ['.#####.', '#.....#', '.#####.'],                                               # aro
        ['.##.##.', '#######', '#######', '.#####.', '..###..', '...#...'],              # corazon
    ]
    img = new(BOX_W, BOX_H, BOX_BG)
    rng = random.Random(14)
    soft = (196, 200, 252, 255)
    for row, y in enumerate(range(4, BOX_H, 22)):
        for x in range(6 + (row % 2) * 19, BOX_W, 38):
            rows = stamps[rng.randrange(len(stamps))]
            ox, oy = x + rng.randint(-5, 5), y + rng.randint(-4, 4)
            for j, line in enumerate(rows):
                for i, ch in enumerate(line):
                    if ch == '#' and 1 <= ox + i < BOX_W - 1 and 1 <= oy + j < BOX_H - 1:
                        img.putpixel((ox + i, oy + j), soft)
    ImageDraw.Draw(img).rectangle((0, 0, BOX_W - 1, BOX_H - 1), outline=K)
    return img


PANEL = (9, 30, 204, 113)  # el dibujo dentro del cuadro original (con su borde negro)


def meadow_panel():
    """El BF de warpzone/bfintro sobre la pradera de W1 en vez de su desierto."""
    src = Image.open(MM + 'images/warpzone/bfintro.png').convert('RGBA').crop((PANEL[0] + 1, PANEL[1] + 1, PANEL[2], PANEL[3]))
    w, h = src.size
    px = src.load()
    ground = {(0xd8, 0x88, 0x68), (0xb8, 0x68, 0x48), (0x98, 0x48, 0x28), (0xf8, 0xe8, 0xb0), (0x00, 0x64, 0xb9),
              (0x30, 0xb0, 0xb0), (0xff, 0xff, 0xff), (0x78, 0x68, 0x48)}
    # el fondo se llena desde los bordes por sus colores: el contorno de BF lo frena
    seen = [[False] * w for _ in range(h)]
    stack = [(x, 0) for x in range(w)] + [(0, y) for y in range(h)] + [(w - 1, y) for y in range(h)]
    stack = [(x, y) for x, y in stack if px[x, y][:3] in ground]
    while stack:
        x, y = stack.pop()
        if seen[y][x]:
            continue
        seen[y][x] = True
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if 0 <= nx < w and 0 <= ny < h and not seen[ny][nx] and px[nx, ny][:3] in ground:
                stack.append((nx, ny))
    # BF = el trozo grande que queda (los ojos de las nubes y demas motas se van)
    label = [[0] * w for _ in range(h)]
    groups = []
    for y in range(h):
        for x in range(w):
            if seen[y][x] or label[y][x]:
                continue
            group = []
            todo = [(x, y)]
            label[y][x] = len(groups) + 1
            while todo:
                cx, cy = todo.pop()
                group.append((cx, cy))
                for dx in (-1, 0, 1):
                    for dy in (-1, 0, 1):
                        nx, ny = cx + dx, cy + dy
                        if 0 <= nx < w and 0 <= ny < h and not seen[ny][nx] and not label[ny][nx]:
                            label[ny][nx] = len(groups) + 1
                            todo.append((nx, ny))
            groups.append(group)
    groups.sort(key=len, reverse=True)
    bf = new(w, h)
    parts = [g for g in groups if len(g) > 60 and any(px[x, y][:3] == (0xf8, 0xd0, 0xc0) for x, y in g)]  # BF y su otra mano
    pixels = [p for g in parts for p in g]
    for x, y in pixels:
        bf.putpixel((x, y), px[x, y])
    # los huecos de fondo encerrados por BF (entre el pelo y el brazo) son color de suelo dentro del trozo grande
    for x, y in pixels:
        if px[x, y][:3] in {(0xd8, 0x88, 0x68), (0xb8, 0x68, 0x48), (0x98, 0x48, 0x28), (0x00, 0x64, 0xb9), (0x30, 0xb0, 0xb0), (0x78, 0x68, 0x48)}:
            bf.putpixel((x, y), (0, 0, 0, 0))

    img = new(w, h, (104, 184, 248, 255))
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, w, 14), fill=(72, 152, 240))
    d.rectangle((0, 15, w, 17), fill=(88, 168, 244))
    for x, y, cw in ((14, 4, 34), (44, 22, 16), (116, 3, 30), (158, 20, 26)):  # nubes con ojos, como las del original
        d.ellipse((x, y, x + cw, y + cw // 3), fill=W)
        d.ellipse((x + cw // 4, y - cw // 7, x + cw * 3 // 4, y + cw // 4), fill=W)
        ex, ey = x + cw // 2, y + cw // 9
        d.line((ex - 2, ey, ex - 2, ey + 2), fill=K)
        d.line((ex + 1, ey, ex + 1, ey + 2), fill=K)
    # colinas redondas de SMW
    for x0, y0, x1, y1, c, hi in ((-26, 26, 44, 110, (56, 168, 64), (112, 216, 88)), (140, 18, 236, 120, (40, 152, 64), (96, 208, 88)),
                                  (96, 36, 160, 110, (88, 200, 80), (152, 240, 112))):
        d.ellipse((x0, y0, x1, y1), fill=(16, 88, 40))
        d.ellipse((x0 + 1, y0 + 1, x1 - 1, y1), fill=hi)
        d.ellipse((x0 + 3, y0 + 4, x1 - 1, y1), fill=c)
        for k in range(3):
            sx, sy = x0 + (x1 - x0) * (3 + k * 2) // 10, y0 + 10 + k * 5
            d.ellipse((sx, sy, sx + 4, sy + 7), fill=hi)
    # el prado
    d.rectangle((0, 52, w, h), fill=(80, 192, 72))
    d.line((0, 52, w, 52), fill=(16, 88, 40))
    d.line((0, 53, w, 53), fill=(168, 248, 120))
    rng = random.Random(1)
    for _ in range(150):
        x, y = rng.randint(0, w - 1), rng.randint(55, h - 1)
        n = 1 + (y - 52) // 10
        d.line((x, y, x + n, y), fill=rng.choice([(56, 160, 64), (56, 160, 64), (128, 224, 88)]))
    for x, y, c in ((12, 64, (255, 255, 255)), (28, 74, (255, 224, 64)), (40, 60, (255, 144, 160)), (150, 62, (255, 224, 64)),
                    (166, 74, (255, 255, 255)), (184, 63, (255, 144, 160)), (56, 78, (255, 255, 255)), (176, 56, (255, 255, 255))):
        for dx, dy in ((0, -1), (1, 0), (0, 1), (-1, 0)):
            d.point((x + dx, y + dy), rgba(c))
        d.point((x, y), (248, 152, 24, 255))
        d.line((x, y + 2, x, y + 3), fill=(24, 112, 48))
    img.alpha_composite(bf)
    return img


# ---------------------------------------------------------------- las flechas negras
def black_notes():
    """La piel de las notas negras: la de siempre en negro con el borde claro, en 8 fotogramas con tiras corridas y
    fantasmas magenta y cian. El canal rojo del atlas es el relleno; el verde, el brillo, y el azul, el borde."""
    folder = os.path.join(SHARED, 'images', 'noteSkins')
    sheet = Image.open(os.path.join(folder, 'NOTE_assets.png')).convert('RGBA')
    with open(os.path.join(folder, 'NOTE_assets.xml'), encoding='utf-8-sig') as f:
        xml = f.read()
    boxes = {m[0]: tuple(int(v) for v in m[1:5]) for m in re.findall(r'name="([^"]+)" x="(\d+)" y="(\d+)" width="(\d+)" height="(\d+)"', xml)}
    fill, shine, edge = (14, 12, 20), (70, 62, 92), (236, 232, 255)
    rng = random.Random(8)
    pad = 14
    frames = []

    def recolor(img):
        out = new(img.width, img.height)
        src = img.load()
        dst = out.load()
        for y in range(img.height):
            for x in range(img.width):
                r, g, b, a = src[x, y]
                if a:
                    dst[x, y] = tuple(min(255, (r * fill[i] + g * shine[i] + b * edge[i]) // 255) for i in range(3)) + (a,)
        return out

    def flat(img, color):
        out = new(img.width, img.height, rgba(color, 255))
        out.putalpha(img.getchannel('A').point(lambda a: a * 190 // 255))
        return out

    def glitch(img, strength):
        """Tiras horizontales corridas, con el mismo corrimiento para la nota y sus dos fantasmas."""
        out = new(img.width + pad * 2, img.height)
        ghosts = [(flat(img, (255, 0, 128)), -4), (flat(img, (0, 232, 255)), 4)]
        y = 0
        while y < img.height:
            n = rng.randint(6, 26)
            shift = rng.choice([0, 0, 0, rng.randint(-pad + 4, pad - 4)]) if strength else 0
            part = (0, y, img.width, min(img.height, y + n))
            for ghost, dx in ghosts:
                out.alpha_composite(ghost.crop(part), (pad + shift + (dx if shift or strength > 1 else dx // 2), y))
            out.alpha_composite(img.crop(part), (pad + shift, y))
            y += n
        return out

    for color in ('purple', 'blue', 'green', 'red'):
        x, y, w, h = boxes[color + '0000']
        base = recolor(sheet.crop((x, y, x + w, y + h)))
        # quieta casi todo el rato y, de vez en cuando, dos o tres fotogramas rotos
        plan = [0] * 5 + [1, 2, 1] + [0] * 7 + [2, 1] + [0] * 3
        made = {}
        for i, strength in enumerate(plan):
            key = strength if strength == 0 else (strength, i)
            if key not in made:
                made[key] = glitch(base, strength)
            frames.append((color + '%04d' % i, made[key], w, h))
    for piece in ('hold piece', 'hold end'):
        x, y, w, h = boxes['purple hold end0000' if piece == 'hold end' and 'purple hold end0000' in boxes else 'blue ' + piece + '0000']
        base = recolor(sheet.crop((x, y, x + w, y + h)))
        for color in ('purple', 'blue', 'green', 'red'):
            frames.append((color + ' ' + piece + '0000', base, w, h))
    # atlas: cada dibujo distinto, una vez
    unique = {}
    x = y = row = 0
    width = 1700
    for _, img, _, _ in frames:
        if id(img) in unique:
            continue
        if x + img.width > width:
            x, y, row = 0, y + row + 2, 0
        unique[id(img)] = (x, y, img)
        x += img.width + 2
        row = max(row, img.height)
    out = new(width, y + row)
    for ux, uy, img in unique.values():
        out.paste(img, (ux, uy))
    lines = []
    for name, img, w, h in frames:
        ux, uy, _ = unique[id(img)]
        extra = (img.width - w) // 2
        lines.append('\t<SubTexture name="%s" x="%d" y="%d" width="%d" height="%d"%s/>' % (name, ux, uy, img.width, img.height,
                     ' frameX="%d" frameY="0" frameWidth="%d" frameHeight="%d"' % (extra, w, h) if extra else ''))
    save(out, 'noteSkins', 'BLACK_NOTE_assets.png')
    with open(os.path.join(folder, 'BLACK_NOTE_assets.xml'), 'w', encoding='utf-8', newline='\n') as f:
        f.write('<?xml version="1.0" encoding="utf-8"?>\n<TextureAtlas imagePath="BLACK_NOTE_assets.png">\n%s\n</TextureAtlas>\n' % '\n'.join(lines))
    return out


def copy_files():
    """Lo que se copia tal cual de los mods (solo se leen)."""
    sounds = os.path.join(SHARED, 'sounds', 'cards')
    os.makedirs(sounds, exist_ok=True)
    for src, name in ((MM + 'sounds/message.ogg', 'message'), (MM + 'sounds/owCuts/enter.ogg', 'key_show'), (MM + 'sounds/accept.ogg', 'key_press'),
                      (DUSTIN + 'sounds/undertale/snd_save.ogg', 'equip'), (DUSTIN + 'sounds/menu/scroll.ogg', 'move')):
        shutil.copyfile(src, os.path.join(sounds, name + '.ogg'))
    images = os.path.join(SHARED, 'images')
    shutil.copyfile(DUSTIN + 'images/game/undertale/spr_heart_0.png', os.path.join(images, 'cards', 'heart.png'))
    tutorial = os.path.join(images, 'overworld', 'tutorial')
    os.makedirs(tutorial, exist_ok=True)
    for ext in ('png', 'xml'):
        shutil.copyfile(MM + 'images/warpzone/enter.' + ext, os.path.join(tutorial, 'enter.' + ext))


def main():
    fronts = [(card, card_front(card)) for card in ORDER]
    extra = [('back', card_back()), ('locked', card_locked()), ('slot', card_slot()), ('chain', card_chain())]
    sparrow('cards', fronts + extra, 'cards')
    switches = []
    for card in ORDER:
        switches += [(card, big_switch(card, False)), ('pressed_' + card, big_switch(card, True))]
    sparrow('switch', switches, 'cards')
    blocks = []
    for card in ORDER:
        blocks += [(card, block(card, True)), ('empty_' + card, block(card, False))]
    sparrow('blocks', blocks, 'cards')
    hall = room()
    save(hall, 'cards', 'room.png')
    box = box_pattern()
    save(box, 'overworld', 'tutorial', 'box.png')
    panel = meadow_panel()
    framed = new(panel.width + 2, panel.height + 2, K)
    framed.paste(panel, (1, 1))
    save(framed, 'overworld', 'tutorial', 'meadow.png')
    notes = black_notes()
    copy_files()
    print('cartas, boton, salas, tutorial y flechas negras, hechos')

    if '--preview' in sys.argv:
        out = new(1600, 1500, (60, 60, 72, 255))
        x = 10
        for _, img in fronts + extra:
            out.alpha_composite(img.resize((img.width * 3, img.height * 3), 0), (x, 10))
            x += img.width * 3 + 10
        x = 10
        for _, img in switches:
            out.alpha_composite(img.resize((img.width * 3, img.height * 3), 0), (x % 1590, 190))
            x += img.width * 3 + 2
        out.paste(hall.resize((hall.width * 2, hall.height * 2), 0), (10, 350))
        for k, (_, img) in enumerate(blocks):
            out.alpha_composite(img.resize((48, 48), 0), (420 + k * 56, 350))
        out.alpha_composite(box.resize((BOX_W * 3, BOX_H * 3), 0), (10, 640))
        out.alpha_composite(framed.resize((framed.width * 3, framed.height * 3), 0), (670, 640))
        out.alpha_composite(notes.crop((0, 0, 900, min(notes.height, 500))), (670, 920))
        path = os.path.join(tempfile.gettempdir(), 'cards_preview.png')
        out.convert('RGB').save(path)
        print(path)


if __name__ == '__main__':
    main()
    import apply_remaster  # los objetos redibujados por GPT, encima de los de aqui
    apply_remaster.main()
