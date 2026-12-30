"""El menu de pausa al estilo de Touhou 11 (20/12/2026, peticion del usuario): textos y el ovalo, en un atlas.

Uso:  python tools/build_pause_th11.py [--solo-danmaku]
      --solo-danmaku: solo regenera pause/th11_danmaku (el atlas de las canciones, pause/th11, no se toca)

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

Segundo atlas, pause/th11_danmaku (22/12/2026, punto 29): lo que solo usan la pausa y el game over del danmaku (DanmakuState), con el mismo
estilo y sin tocar el de las canciones: los nombres pequenos «Back to Extras» / «Back to the Map», las cinco opciones del game over (mas
pequenas, a 40 y 19), «Game Over / Severely Wounded», el ovalo en rojo y el nombre de cada nivel (el `place` de data/danmaku/castleN.json).
Desde el 22/12/2026 (bloque 1 de la UX) la pausa lleva una cuarta fila, «Choose Another Heroine / Change Character» (`dp_change`), a su escala.
"""
import glob
import json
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

# --- pause/th11_danmaku
# En el danmaku el menu es mas pequeno que el de las canciones (como en Touhou 11, donde el menu no llena la pantalla; el usuario, 22/12/2026): 0,72 de la
# escala de las canciones, con las letras dibujadas ya a ese tamano (no reducidas) para que se lean nitidas.
DP_SCALE = 0.72
DP_TITLE_SIZE = 40
DP_LINE_SIZE = 35
DP_SUB_SIZE = 17
GO_LINE_SIZE = 32  # las del game over, mas pequenas aun (caben cinco)
GO_SUB_SIZE = 16
GO_SMALL_SIZE = 16  # "Game Over" (blanco) sobre el titulo
GO_TITLE_SIZE = 38  # "Severely / Wounded"
LEVEL_SIZE = 52  # el nombre del nivel, grande y apagado al fondo del game over
LEVEL_COLOR = (150, 80, 90, 170)
# la pausa del danmaku: las mismas frases que las canciones (resume, restart, exit) a escala pequena, con el nombre de volver segun de donde se venga
DP_KEYS = ('resume', 'restart', 'exit')
DM_SUBS = {'dp_extras_sub': 'Back to Extras', 'dp_map_sub': 'Back to the Map'}
# clave -> (frase, nombre pequeno). Los nombres de "volver" cambian segun de donde se venga: go_extras_sub y go_map_sub
GO_LINES = {
    'go_continue': ('Keep at it & Rechallenge', 'Continue'),
    'go_title': ('Return to Title Screen', None),
    'go_replay': ('Store a Replay', 'Save Replay'),
    'go_retry': ('Redo from the Beginning', 'Give up and Retry'),
    'go_skip': ('Take the Offer & Move On', 'Pay 800 EXP'),  # la de Raymond (30/12/2026), en el hueco de Save Replay
    'go_change': ('Choose Another Heroine', 'Change Character'),
}
# go_boss_sub: la de «Keep at it & Rechallenge» con el Spell Bookmark (reintentar desde la jefa, 23/12/2026)
GO_SUBS = {'go_boss_sub': 'Retry from the Boss', 'go_extras_sub': 'Back to Extras', 'go_map_sub': 'Back to the Map'}
DATA = os.path.join(ROOT, 'assets', 'shared', 'data', 'danmaku')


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


def pack(frames, left_col, name):
    """Un atlas Sparrow: `left_col` (la clave del dibujo alto de la izquierda, o None) y el resto en filas a su derecha, de mas alto a mas bajo."""
    places = {}
    left = 0
    if left_col:
        places[left_col] = (0, 0)
        left = frames[left_col].width + 2
    x, y, row_h = left, 0, 0
    for key in sorted((k for k in frames if k != left_col), key=lambda k: -frames[k].height):
        im = frames[key]
        if x + im.width > 1024:
            x, y, row_h = left, y + row_h + 2, 0
        places[key] = (x, y)
        x += im.width + 2
        row_h = max(row_h, im.height)
    sheet = Image.new('RGBA', (1024, max(y + row_h, frames[left_col].height if left_col else 0)))
    lines = ['<?xml version="1.0" encoding="utf-8"?>', '<TextureAtlas imagePath="%s.png">' % name]
    for key, im in frames.items():
        sheet.paste(im, places[key])
        lines.append('\t<SubTexture name="%s0000" x="%d" y="%d" width="%d" height="%d"/>' % (key, places[key][0], places[key][1], im.width, im.height))
    lines += ['</TextureAtlas>', '']
    for folder in [OUT] + [b for b in BUILDS if os.path.isdir(os.path.dirname(os.path.dirname(b)))]:
        os.makedirs(folder, exist_ok=True)
        sheet.save(os.path.join(folder, name + '.png'), optimize=True)
        with open(os.path.join(folder, name + '.xml'), 'w', encoding='utf-8', newline='\n') as f:
            f.write('\n'.join(lines))
    print('pause/%s: %d dibujos, %dx%d' % (name, len(frames), sheet.width, sheet.height))


def red(oval_img):
    """El ovalo en rojo, como en el game over de Touhou 11 (los canales azul y rojo cambian de sitio)."""
    r, g, b, a = oval_img.split()
    return Image.merge('RGBA', [b.point(lambda v: min(255, int(v * 1.1))), g.point(lambda v: int(v * .3)), r.point(lambda v: int(v * .3)), a])


def ghost(text, font, color, blur=1.0):
    """Un texto suelto, apagado y con un poco de desenfoque (el nombre del nivel al fondo del game over)."""
    left, top, right, bottom = font.getbbox(text)
    pad = 8
    im = Image.new('RGBA', (right - left + pad * 2, bottom - top + pad * 2), (0, 0, 0, 0))
    ImageDraw.Draw(im).text((pad - left, pad - top), text, font=font, fill=color)
    im = im.filter(ImageFilter.GaussianBlur(blur))
    return im.crop(im.getbbox())


def main():
    serif_title = ImageFont.truetype(SERIF, TITLE_SIZE)
    serif = ImageFont.truetype(SERIF, LINE_SIZE)
    sans = ImageFont.truetype(SANS, SUB_SIZE)
    sans.set_variation_by_name('SemiBold')
    oval_img = oval()
    frames = {
        'oval': oval_img,
        'title': shadowed('Suspension', serif_title, (255, 255, 255), 3, 2.0),
        'title_sub': shadowed('Pause Menu', sans, GREEN, 2, 1.0),
    }
    for key, (line, sub) in LINES.items():
        frames[key] = shadowed(line, serif, (255, 255, 255))
        if sub: frames[key + '_sub'] = shadowed(sub, sans, YELLOW, 2, 1.0)
    for key, sub in EXTRA_SUBS.items():
        frames[key + '_sub'] = shadowed(sub, sans, YELLOW, 2, 1.0)
    if '--solo-danmaku' not in sys.argv:
        pack(frames, 'oval', 'th11')

    # la pausa y el game over del danmaku, a escala pequena (DP_SCALE)
    def font(path, size, variation=None):
        f = ImageFont.truetype(path, size)
        if variation: f.set_variation_by_name(variation)
        return f
    dp_title, dp_line, dp_sub = font(SERIF, DP_TITLE_SIZE), font(SERIF, DP_LINE_SIZE), font(SANS, DP_SUB_SIZE, 'SemiBold')
    small_oval = oval_img.resize((round(OVAL[0] * DP_SCALE), round(OVAL[1] * DP_SCALE)), Image.LANCZOS)
    dm = {'dp_oval': small_oval, 'oval_red': red(small_oval)}
    dm['dp_title'] = shadowed('Suspension', dp_title, (255, 255, 255), 2, 1.5)
    dm['dp_title_sub'] = shadowed('Pause Menu', dp_sub, GREEN, 2, 1.0)
    for key in DP_KEYS:
        line, sub = LINES[key]
        dm['dp_' + key] = shadowed(line, dp_line, (255, 255, 255), 2, 1.5)
        dm['dp_' + key + '_sub'] = shadowed(sub, dp_sub, YELLOW, 2, 1.0)
    # la fila de cambiar de heroina tambien en la pausa (22/12/2026): la misma frase que en el game over, a la escala de la pausa
    line, sub = GO_LINES['go_change']
    dm['dp_change'] = shadowed(line, dp_line, (255, 255, 255), 2, 1.5)
    dm['dp_change_sub'] = shadowed(sub, dp_sub, YELLOW, 2, 1.0)
    for key, sub in DM_SUBS.items():
        dm[key] = shadowed(sub, dp_sub, YELLOW, 2, 1.0)
    go_line, go_sub = font(SERIF, GO_LINE_SIZE), font(SANS, GO_SUB_SIZE, 'SemiBold')
    for key, (line, sub) in GO_LINES.items():
        dm[key] = shadowed(line, go_line, (255, 255, 255), 2, 1.5)
        if sub: dm[key + '_sub'] = shadowed(sub, go_sub, YELLOW, 2, 1.0)
    for key, sub in GO_SUBS.items():
        dm[key] = shadowed(sub, go_sub, YELLOW, 2, 1.0)
    dm['go_header'] = shadowed('Game Over', font(SANS, GO_SMALL_SIZE, 'SemiBold'), (255, 255, 255), 2, 1.0)
    go_title = font(SERIF, GO_TITLE_SIZE)
    dm['go_severely'] = shadowed('Severely', go_title, (255, 255, 255), 2, 1.5)
    dm['go_wounded'] = shadowed('Wounded', go_title, (255, 255, 255), 2, 1.5)
    level_font = font(SERIF, LEVEL_SIZE)
    for path in sorted(glob.glob(os.path.join(DATA, 'castle*.json')), key=lambda p: int(os.path.basename(p)[6:-5])):
        level = os.path.basename(path)[:-5]
        info = json.load(open(path, encoding='utf-8'))
        dm['over_' + level] = ghost(info['place'], level_font, LEVEL_COLOR)
    pack(dm, 'oval_red', 'th11_danmaku')


if __name__ == '__main__':
    main()
