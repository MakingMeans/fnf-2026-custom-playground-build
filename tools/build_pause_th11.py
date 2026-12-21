"""El menu de pausa al estilo de Touhou 11 (20/12/2026, peticion del usuario): textos y el ovalo, en un atlas.

Uso:  python tools/build_pause_th11.py

Escribe assets/shared/images/pause/th11.png y .xml (Sparrow) para substates/PauseSubState.hx. Copia el aspecto de la pausa de
Subterranean Animism con el parche en ingles (captura del usuario): un titulo en letra de pluma con "Pause Menu" en verde encima, y
cada opcion con una frase larga en blanco y debajo, a la derecha, su nombre de verdad en amarillo pequeno. Las frases van ya
dibujadas (como en el juego, que las tiene en una imagen), con su sombra, a su tamano final (en alta: el usuario pidio mejor
calidad que la del juego, que va a 640x480):
  - Las frases y el titulo: Gabriola (de Windows, la del parche ingles); los nombres pequenos: Bahnschrift SemiBold. Las fuentes no
    se copian al juego: solo sus dibujos.
  - El ovalo de hojas de arce de la izquierda sale de la pausa del propio Touhou 11 (ascii/pause.png dentro de front.anm, en th11.dat;
    la copia del usuario, como touhou_menu_sfx.py), ampliado y con el azul con que lo pinta el juego (medido en la captura).
Los textos, en blanco o amarillo: el juego oscurece lo que no esta elegido.
"""
import os
import struct
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'ports'))
import thdat  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'assets', 'shared', 'images', 'pause')
BUILDS = [os.path.join(ROOT, 'export', b, 'windows', 'bin', 'assets', 'shared', 'images', 'pause') for b in ('debug', 'release')]
GAME = os.path.expanduser('~/Documents/Touhou Lib/Touhou Danmakus/TH11 ~ Subterranean Animism/th11.dat')
SERIF = 'C:/Windows/Fonts/Gabriola.ttf'
SANS = 'C:/Windows/Fonts/bahnschrift.ttf'

# los tamanos, sacados de la captura del usuario (x1,5: su ventana es de 640x480)
TITLE_SIZE = 56
LINE_SIZE = 49
SUB_SIZE = 23
YELLOW = (240, 222, 40)
GREEN = (170, 250, 60)
# el ovalo en la captura: 50x407 -> 76x618 a 720 de alto; el juego multiplica su gris por este color
OVAL = (76, 618)
OVAL_TINT = (96, 96, 192)

# clave -> (frase, nombre pequeno). Las de Touhou 11, tal cual las traduce el parche; las demas, a su manera
LINES = {
    'resume': ('Cancel this Moratorium', 'Return to Game'),
    'restart': ('Redo from the Beginning', 'Give up and Retry'),
    'difficulty': ('Alter the Difficulty', 'Change Difficulty'),
    'options': ('Adjust the Settings', 'Options'),
    'exit': ('Leave this Performance', 'Exit to Menu'),
    'charting': ('Leave the Chart Editor', 'Leave Charting Mode'),
    'skip': ('Skip Through Time', 'Skip Time'),
    'end': ('Bring the Song to an End', 'End Song'),
    'practice': ('Practice without Fear', 'Toggle Practice Mode'),
    'botplay': ('Let it Play by Itself', 'Toggle Botplay'),
    'back': ('Go Back', 'Back'),
    'confirm': ('Is This Truly Alright?', 'Really?'),
    'yes': ('Yes', None),
    'no': ('No', None),
    'hard': ('Hard', 'Difficulty'),  # esta build solo tiene Hard; otra dificultad saldria con letra normal
}
# "Exit to Menu" desde el mapa vuelve al mapa
EXTRA_SUBS = {'exit_map': 'Return to the Map'}


def shadowed(text, font, color, shadow=3, blur=2.0):
    """El texto con su sombra negra difuminada abajo a la derecha, como en Touhou."""
    left, top, right, bottom = font.getbbox(text)
    pad = shadow + int(blur * 3) + 2
    w, h = right - left + pad * 2, bottom - top + pad * 2
    sh = Image.new('L', (w, h), 0)
    ImageDraw.Draw(sh).text((pad - left + shadow, pad - top + shadow), text, font=font, fill=230)
    sh = sh.filter(ImageFilter.GaussianBlur(blur))
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    im.putalpha(sh)
    ImageDraw.Draw(im).text((pad - left, pad - top), text, font=font, fill=color + (255,))
    return im.crop(im.getbbox())


def oval():
    """El ovalo de hojas de la pausa de Touhou 11, ya en el azul del juego."""
    raw = open(GAME, 'rb').read()
    entries = {e[0].lower(): e for e in thdat.th95_entries(raw)}
    data = thdat.th95_read(raw, entries['front.anm'])
    off = 0
    while True:
        name_off, = struct.unpack_from('<I', data, off + 16)
        thtx, = struct.unpack_from('<I', data, off + 28)
        nxt, = struct.unpack_from('<I', data, off + 36)
        name = data[off + name_off:data.index(b'\0', off + name_off)].decode()
        if name == 'ascii/pause.png':
            t = off + thtx
            _, fmt, w, h, size = struct.unpack_from('<HHHHI', data, t + 4)
            assert fmt == 5, fmt  # ARGB4444
            px = data[t + 16:t + 16 + size]
            rgba = bytearray()
            for i in range(0, len(px), 2):
                v = px[i] | px[i + 1] << 8
                rgba += bytes(((v >> 8 & 15) * 17, (v >> 4 & 15) * 17, (v & 15) * 17, (v >> 12 & 15) * 17))
            sheet = Image.frombytes('RGBA', (w, h), bytes(rgba))
            break
        off += nxt
    piece = sheet.crop((5, 1, 45, 208))  # el ovalo (a su derecha empiezan los textos en japones)
    big = piece.resize(OVAL, Image.LANCZOS)
    r, g, b, a = big.split()
    return Image.merge('RGBA', [r.point(lambda v, t=t: v * t // 255) for t in OVAL_TINT] + [a])


def main():
    serif_title = ImageFont.truetype(SERIF, TITLE_SIZE)
    serif = ImageFont.truetype(SERIF, LINE_SIZE)
    sans = ImageFont.truetype(SANS, SUB_SIZE)
    sans.set_variation_by_name('SemiBold')
    frames = {
        'oval': oval(),
        'title': shadowed('Suspension', serif_title, (255, 255, 255), 3, 2.0),
        'title_sub': shadowed('Pause Menu', sans, GREEN, 2, 1.0),
    }
    for key, (line, sub) in LINES.items():
        frames[key] = shadowed(line, serif, (255, 255, 255))
        if sub: frames[key + '_sub'] = shadowed(sub, sans, YELLOW, 2, 1.0)
    for key, sub in EXTRA_SUBS.items():
        frames[key + '_sub'] = shadowed(sub, sans, YELLOW, 2, 1.0)

    # el ovalo en la columna de la izquierda y lo demas en filas a su derecha, de mas alto a mas bajo
    places = {'oval': (0, 0)}
    left = frames['oval'].width + 2
    x, y, row_h = left, 0, 0
    for key in sorted((k for k in frames if k != 'oval'), key=lambda k: -frames[k].height):
        im = frames[key]
        if x + im.width > 1024:
            x, y, row_h = left, y + row_h + 2, 0
        places[key] = (x, y)
        x += im.width + 2
        row_h = max(row_h, im.height)
    sheet = Image.new('RGBA', (1024, max(y + row_h, frames['oval'].height)))
    lines = ['<?xml version="1.0" encoding="utf-8"?>', '<TextureAtlas imagePath="th11.png">']
    for key, im in frames.items():
        sheet.paste(im, places[key])
        lines.append('\t<SubTexture name="%s0000" x="%d" y="%d" width="%d" height="%d"/>' % (key, places[key][0], places[key][1], im.width, im.height))
    lines += ['</TextureAtlas>', '']
    for folder in [OUT] + [b for b in BUILDS if os.path.isdir(os.path.dirname(os.path.dirname(b)))]:
        os.makedirs(folder, exist_ok=True)
        sheet.save(os.path.join(folder, 'th11.png'), optimize=True)
        with open(os.path.join(folder, 'th11.xml'), 'w', encoding='utf-8', newline='\n') as f:
            f.write('\n'.join(lines))
    print('pause/th11: %d dibujos, %dx%d' % (len(frames), sheet.width, sheet.height))


if __name__ == '__main__':
    main()
