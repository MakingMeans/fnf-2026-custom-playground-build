"""Dibujos, letras y sonidos de las tiendas de Femme, Tetoling y Spongephanes (24/12/2026; docs/specs/shops.md).

    python tools/build_shops.py [femme] [tetoling] [tetos] [phanes] [quiz] [letras] [sonidos] [trajes]     (sin nada, todo)

Fuentes, todas de solo lectura: los dibujos y sonidos del juego de Femme (Downloads del usuario), su mod de FNF (goddess-femme) y Bikini Horrors
(tools/mods_root.py). Las 100 Tetos salen de `.claude/super-plan/tetohd/` (local; las rehace `.claude/super-plan/maquetas/tetohd.py`), y las voces, de
`.claude/super-plan/voces/`. Los tamanos y sitios son los de las maquetas aprobadas (pantalla de 1280x720). Escribe en images/shops, fonts, sounds/shops y en
las compilaciones que ya existan."""
import glob, math, os, re, shutil, sys
from PIL import Image, ImageDraw, ImageEnhance, ImageOps
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mods_root import mod_dir

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))).replace('\\', '/') + '/'
HOME = os.path.expanduser('~').replace('\\', '/') + '/Downloads/'
FAM = HOME + 'sprites-drunken-goddess-reflux/'
FAM_SOUNDS = HOME + 'sonidos-drunken-goddess-reflux/efectos/ogg/'
PLAN = ROOT + '.claude/super-plan/'
OUT = 'images/shops/'
SCREEN = (1280, 720)
BUILDS = [ROOT + 'assets/shared/'] + [ROOT + f'export/{b}/windows/bin/assets/shared/' for b in ('debug', 'release')]


def pand(): return str(mod_dir('goddess-femme')).replace('\\', '/') + '/mods/Drunkness/'
def bik(): return str(mod_dir('bikini-horrors')).replace('\\', '/') + '/mods/bikini-horrors/'
def op(path): return Image.open(path).convert('RGBA')
def sc(im, k): return im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
def trim(im): return im.crop(im.getbbox())
def blank(size=SCREEN, color=(0, 0, 0, 0)): return Image.new('RGBA', size, color)


def fade(im, a):
    im = im.copy(); im.putalpha(im.getchannel('A').point(lambda v: int(v * a))); return im


def put(base, im, x, y, a=1.0):
    layer = blank(base.size); layer.paste(fade(im, a) if a != 1 else im, (round(x), round(y))); base.alpha_composite(layer)


def save(im, name, quality=None):
    for i, build in enumerate(BUILDS):
        if i and not os.path.isdir(build): continue
        path = build + OUT + name; os.makedirs(os.path.dirname(path), exist_ok=True); im.save(path, optimize=i == 0)
    print(name, im.size)


def copy(src, name):
    for i, build in enumerate(BUILDS):
        if i and not os.path.isdir(build): continue
        os.makedirs(os.path.dirname(build + name), exist_ok=True); shutil.copyfile(src, build + name)


def smooth(size, q, draw):
    """Lo que dibuja `draw(d, q)` a q veces su tamano, reducido."""
    im = blank((size[0] * q, size[1] * q)); draw(ImageDraw.Draw(im), q); return im.resize(size, Image.LANCZOS)


def atlas(name, frames, width=4096):
    """Un atlas de Sparrow con esos fotogramas (nombre, dibujo, x, y): el sprite va siempre en (0, 0) y cada uno cae en su sitio de la pantalla."""
    x = y = row = 0; places = []
    for n, im, px, py in frames:
        box = im.getbbox(); im = im.crop(box)
        if x + im.width > width: x = 0; y += row + 2; row = 0
        places.append((n, im, x, y, px + box[0], py + box[1])); x += im.width + 2; row = max(row, im.height)
    sheet = blank((max(p[2] + p[1].width for p in places), y + row)); xml = ['<?xml version="1.0" encoding="utf-8"?>', f'<TextureAtlas imagePath="{os.path.basename(name)}.png">']
    for n, im, x, y, px, py in places:
        sheet.paste(im, (x, y)); xml.append(f'\t<SubTexture name="{n}" x="{x}" y="{y}" width="{im.width}" height="{im.height}" frameX="{-round(px)}" frameY="{-round(py)}" frameWidth="1280" frameHeight="720"/>')
    save(sheet, name + '.png')
    for i, build in enumerate(BUILDS):
        if i and not os.path.isdir(build): continue
        open(build + OUT + name + '.xml', 'w', encoding='utf-8', newline='\n').write('\n'.join(xml + ['</TextureAtlas>', '']))


# ------------------------------------------------------------------ Femme (W5): el bar de su cancion y la interfaz de su juego
# su animacion, cuantos fotogramas dura una vuelta a 24 por segundo (el numero de cada PNG es el fotograma en que entra)
FEMME = [('standby', 'T_FAM_STANDBY_A_TYPEA_01'), ('blink', 'T_FAM_STANDBY_A_TYPEA_MABATAKI'), ('suggest', 'T_FAM_SUGGEST_A_TYPEA'), ('yes', 'T_FAM_YES_A_TYPEA'),
         ('win', 'T_FAM_WIN_A_TYPEB'), ('bow', 'T_FAM_BOW_A')]
# las de despues de ganarle su duelo, en otro atlas que solo se carga entonces: (nombre, carpeta, y); las altas se suben para que la barra las corte igual
FEMME_WON = [('cheers', 'T_FAM_CHEERS_A_TYPEA', 52), ('party', 'T_FAM_CHEERS_A_TYPEB', 20), ('dance', 'T_FAM_RESULT_A_TYPEC', 20)]
# y las seis que faltaban (25/12/2026), en dos atlas mas para no pasar de 4096: las que salen siempre y las de despues de ganarle (nombre, carpeta, y, tamano)
FEMME_MORE = [('shuffle', 'T_FAM_SHUFFLE_A_TYPEB', 54, .6), ('pleased', 'T_FAM_RESULT_A_TYPEA_02', 38, .6)]
FEMME_LOOSE = [('sway', 'T_FAM_STANDBY_A_TYPEB', 34, .6), ('melted', 'T_FAM_STANDBY_A_TYPEC_07', 30, .6), ('close', 'T_FAM_STANDBY_A_TYPEC_01', 40, .84)]
# sus otras catorce caras de la espera (T_FAM_STANDBY_A_TYPEA_02 a 15): el cuerpo es el mismo, asi que solo se guarda la cara y va pegada encima
FEMME_FACES = ['smile', 'sly', 'wicked', 'shut', 'sad', 'shock', 'tired', 'serious', 'dark', 'aside', 'dizzy', 'tears', 'scared', 'glad']
# y las caras de ofrecer y asentir, achispada (B) y borracha (C), sobre las de siempre
FEMME_TIPSY = [(name + tag, folder, folder[:-1] + tag) for name, folder in (('suggest', 'T_FAM_SUGGEST_A_TYPEA'), ('yes', 'T_FAM_YES_A_TYPEA')) for tag in 'BC'] + [('purr', 'T_FAM_RESULT_A_TYPEA_02', 'T_FAM_RESULT_A_TYPEB_02')]


def pasted(base, face):
    """El trozo de `face` que no es igual que `base` (los dos, ya a su tamano), con dos pixeles de margen; None si son iguales."""
    from PIL import ImageChops
    flat = [Image.alpha_composite(blank(im.size, (60, 50, 70, 255)), im).convert('RGB') for im in (base, face)]
    light = max(ImageChops.difference(*flat).split(), key=lambda c: c.getextrema()[1])
    box = light.point(lambda v: 255 if v > 24 else 0).getbbox()
    if box is None: return None
    box = (max(0, box[0] - 2), max(0, box[1] - 2), box[2] + 2, box[3] + 2)
    return face.crop(box), box[0], box[1]


def femme():
    P = pand() + 'images/stages/pandemonium/'; D = FAM + 'interfaz/Daialogue/'
    b = blank(color=(18, 8, 24, 255)); glow = blank(color=(40, 6, 46, 255)); put(glow, op(P + 'light01.png').resize((980, 640)), 150, -60, .55); b.alpha_composite(glow)
    put(b, op(P + 'bottlerack.png').resize((1390, 666), Image.LANCZOS), -55, -90)
    from PIL import ImageChops
    light = blank(color=(0, 0, 0, 255)); put(light, op(P + 'light02.png').resize((1100, 830)), 90, -150, .45); b = ImageChops.add(b.convert('RGB'), light.convert('RGB')).convert('RGBA')
    save(b, 'femme/back.png')
    f = blank(); low = trim(op(P + 'lowertable.png')).resize((1290, 190)); put(f, low, -5, 560); put(f, trim(op(P + 'table.png')).resize((1400, 112), Image.LANCZOS), -60, 500)
    for n, k, x, y in (('objects1', .33, -40, 360), ('objects2', .36, 1080, 395), ('objects3', .45, 950, 500)): put(f, sc(op(P + n + '.png'), k), x, y)
    shade = op(P + 'shadow.png').resize(SCREEN); f.alpha_composite(shade); f.alpha_composite(fade(shade, .5)); save(f, 'femme/front.png')

    def poses(folder, k=.6): return [(os.path.basename(path)[:4], sc(op(path), k)) for path in sorted(glob.glob(FAM + f'fam/animaciones/{folder}/*.png'))]
    atlas('femme/femme', [(name + at, im, 640 - im.width / 2, 52) for name, folder in FEMME for at, im in poses(folder)])
    atlas('femme/won', [(name + at, im, 640 - im.width / 2, y) for name, folder, y in FEMME_WON for at, im in poses(folder)])
    for sheet, group in (('more', FEMME_MORE), ('loose', FEMME_LOOSE)): atlas('femme/' + sheet, [(name + at, im, 640 - im.width / 2, y) for name, folder, y, k in group for at, im in poses(folder, k)])
    faces = []
    for name, below, above in [(name, FEMME[0][1], 'T_FAM_STANDBY_A_TYPEA_%02d' % (i + 2)) for i, name in enumerate(FEMME_FACES)] + FEMME_TIPSY:
        for (at, base), (_, im) in zip(poses(below), poses(above)):
            cut = pasted(base, im)
            if cut is None: cut = (im.crop((im.width // 2, im.height // 2, im.width // 2 + 2, im.height // 2 + 2)), im.width // 2, im.height // 2)  # iguales: dos pixeles suyos
            faces.append((name + at, cut[0], 640 - im.width / 2 + cut[1], (38 if name == 'purr' else 52) + cut[2]))
    atlas('femme/faces', faces, 2048)

    sub = trim(op(D + 'Bacchus_GUI_02_DaialogueSUB/Bacchus_GUI_02_DaialogueSUB_DialogueBox_sub.png'))
    for n, w, h, a in (('main', 620, 232, .9), ('list', 640, 272, .9), ('ask', 540, 200, .9), ('talk', 620, 170, .9), ('pray', 430, 236, .96)): save(fade(sub.resize((w, h), Image.LANCZOS), a), f'femme/panel_{n}.png')
    board = fade(sub.resize((230, 250), Image.LANCZOS), .96); ImageDraw.Draw(board).rectangle((6, 6, 223, 243), outline=(120, 96, 112, 255), width=2); save(board, 'femme/board.png')
    save(trim(op(D + 'Bacchus_GUI_01_DaialogueBASE-02/Bacchus_GUI_01_DaialogueBASE-02_Fam_Obi.png')).resize((608, 54), Image.LANCZOS), 'femme/brush.png')
    money = trim(op(D + 'Bacchus_GUI_08_Money/Bacchus_GUI_08_Money_Money_obi.png')); save(sc(money, 74 / money.height), 'femme/money.png')
    digits = [trim(op(FAM + f'interfaz/Common/Number/N2_{n}_Number_blackborder.png')) for n in range(10)]; digits = [sc(d, 34 / d.height) for d in digits]; w = max(d.width for d in digits)
    sheet = blank((w * 10, 34))
    for i, d in enumerate(digits): sheet.paste(d, (i * w, 0))
    save(sheet, 'femme/digits.png'); print('  anchos de los numeros', [d.width for d in digits])
    hand = sc(trim(op(FAM + 'jugador/manos/T2DArray_Choise_Wait_01.png')), .52); save(ImageOps.mirror(hand), 'femme/hand_left.png'); save(hand, 'femme/hand_right.png')
    for state, folder in (('normal', '01_normal/Bacchus_GUI_06_HandUI_OK-Cancel-01_normal_Hand_normal_obi_2W_Dup_'), ('focus', '02_Focus/Bacchus_GUI_06_HandUI_OK-Cancel-02_Focus_Hand_focus_obi_2W_Dup_')):
        for side, n in (('left', 1), ('right', 0)):
            band = trim(op(D + f'Bacchus_GUI_06_HandUI_OK-Cancel-{folder}{n}.png')); save(sc(band, 300 / band.width), f'femme/band_{side}_{state}.png')
    coin = trim(op(D + 'Bacchus_GUI_06_HandUI_OK-Cancel-01_normal/Bacchus_GUI_06_HandUI_OK-Cancel-01_normal_Hand_money_coin.png')); save(sc(coin, 34 / coin.height), 'femme/coin.png')
    # rezar: sus dos manos juntas ante el muneco (la animacion entera es entrar y salir; se queda con el trozo quieto, en el que se mueven las velas)
    hold = [f for f in sorted(glob.glob(FAM + 'jugador/animaciones/T_PLAYER_PRAY_A/*.png')) if '0056' <= os.path.basename(f)[:4] <= '0074']
    sheet = blank((SCREEN[0] * 3, SCREEN[1] * -(-len(hold) // 3)))
    for i, path in enumerate(hold): sheet.paste(op(path).resize(SCREEN, Image.LANCZOS), (i % 3 * SCREEN[0], i // 3 * SCREEN[1]))
    save(sheet, 'femme/pray.png'); print('  fotogramas de rezar', len(hold))


# ------------------------------------------------------------------ Tetoling (W6): la tienda de Juan Jose y las 100 Tetos
RED = (214, 30, 74, 255); INK = (40, 16, 28, 255); CREAM = (255, 246, 232, 255)


def baguette(w, h, on):
    q = 3; W, H = w * q, h * q; im = blank((W, H)); d = ImageDraw.Draw(im); o = 5 * q
    d.rounded_rectangle((0, 0, W - 1, H - 1), H // 2, fill=(74, 34, 16, 255)); d.rounded_rectangle((o, o, W - 1 - o, H - 1 - o), (H - 2 * o) // 2, fill=(236, 170, 84, 255) if on else (206, 136, 64, 255))
    d.rounded_rectangle((o, o, W - 1 - o, int(H * .55)), (H - 2 * o) // 2, fill=(250, 196, 112, 255) if on else (222, 156, 82, 255)); n = max(4, w // 62)
    for i in range(n):
        x = int(W * (i + .75) / (n + .5)); a, b = H * .2, H * .8; s = H * .24
        d.polygon([(x - s * .5, a), (x + s * .75, a + H * .04), (x + s * .35, b), (x - s * .95, b - H * .04)], fill=(255, 226, 164, 255) if on else (240, 196, 130, 255)); d.line([(x - s * .5, a), (x - s * .95, b - H * .04)], fill=(170, 96, 40, 255), width=2 * q)
    return im.resize((w, h), Image.LANCZOS)


def chosen(w, h):
    """La barra elegida: recien hecha y con un cerco crema y rojo de 14 px (`TetolingSkin.RING`), para que se distinga de las demas (25/12/2026)."""
    ring = smooth((w + 28, h + 28), 3, lambda d, q: (d.rounded_rectangle((0, 0, (w + 28) * q - 1, (h + 28) * q - 1), (h // 2 + 14) * q, fill=RED), d.rounded_rectangle((6 * q, 6 * q, (w + 22) * q - 1, (h + 22) * q - 1), (h // 2 + 8) * q, fill=CREAM)))
    put(ring, baguette(w + 6, h + 6, True), 11, 11); return ring


def bubble(x, y, w, h, tail):
    """El globo de Tetoling, en su sitio de la pantalla: (cx, cy) de donde sale el pico y (tx, ty) a donde apunta."""
    def draw(d, q):
        cx, cy, tx, ty = tail
        for g, c in ((5, RED), (0, CREAM)):
            d.rounded_rectangle(((x - g) * q, (y - g) * q, (x + w + g) * q, (y + h + g) * q), (26 + g) * q, fill=c)
            if cx == x + 14: d.polygon([((cx - 13 - g) * q, (cy - g * 1.5) * q), ((cx + 13 + g) * q, (cy + g * 1.5) * q), ((tx - g * 1.9) * q, ty * q)], fill=c)
            else: d.polygon([((cx - 20 - g) * q, (cy - 4) * q), ((cx + 20 + g) * q, (cy - 4) * q), (tx * q, (ty + g * 1.8) * q)], fill=c)
    return smooth(SCREEN, 3, draw)


def pill(w, h, r, border):
    return smooth((w, h), 3, lambda d, q: (d.rounded_rectangle((0, 0, w * q - 1, h * q - 1), r * q, fill=RED), d.rounded_rectangle((border * q, border * q, (w - border) * q - 1, (h - border) * q - 1), (r - border) * q, fill=CREAM)))


def tetoling():
    P = bik() + 'images/states/shop/'; k = .545; dx, dy = -60, -6
    b = blank(color=(20, 12, 14, 255)); d = ImageDraw.Draw(b); d.rectangle((560, 120, 940, 440), fill=(36, 58, 92, 255)) # por la ventana del fondo, el bosque de noche
    for i in range(14):
        x = 570 + i * 26; h = 60 + ((i * 37) % 50); d.polygon([(x - 26, 440), (x, 440 - h - 90), (x + 26, 440)], fill=(20, 38, 52, 255))
    d.ellipse((820, 150, 862, 192), fill=(236, 232, 206, 255)); put(b, sc(op(P + 'back.png'), k), dx + 20, dy + 30); b = ImageEnhance.Brightness(b.convert('RGB')).enhance(1.35).convert('RGBA'); save(b, 'tetoling/back.png')
    front = sc(op(P + 'front.png'), k); wall = front.crop((0, 690, front.width, 698)).resize((front.width, 60)); full = blank((front.width, 760)); full.paste(front.crop((0, 0, front.width, 698)), (0, 0)); full.paste(wall, (0, 698))
    f = blank(); put(f, full, dx, dy); save(f, 'tetoling/front.png')
    globe = bubble(890, 168, 340, 122, (904, 252, 812, 300)); box = globe.getbbox(); save(globe.crop(box), 'tetoling/bubble.png'); print('  globo en', box)
    save(baguette(152, 54, False), 'tetoling/button.png'); save(chosen(152, 54), 'tetoling/button_on.png'); save(pill(268, 54, 27, 6), 'tetoling/exp.png')
    save(smooth((294, 40), 3, lambda d, q: d.rounded_rectangle((0, 0, 294 * q - 1, 40 * q - 1), 12 * q, fill=RED)), 'tetoling/row.png')
    save(smooth((170, 170), 3, lambda d, q: (d.ellipse((0, 0, 170 * q - 1, 170 * q - 1), fill=RED), d.ellipse((6 * q, 6 * q, 164 * q - 1, 164 * q - 1), fill=CREAM))), 'tetoling/plate.png')


def tetos():
    count = 0
    for r in range(10):
        for c in range(10):
            path = f'{PLAN}tetohd/{r}_{c}.png'
            if not os.path.exists(path): print('  falta', r, c); continue
            im = op(path); im = sc(im, 440 / im.height)
            if im.width > 620: im = sc(im, 620 / im.width)
            for i, build in enumerate(BUILDS):
                if i and not os.path.isdir(build): continue
                os.makedirs(build + OUT + 'tetoling/tetos', exist_ok=True); im.save(build + OUT + f'tetoling/tetos/{r}_{c}.png')
            count += 1
    print('tetos', count)


def quiz():
    b = blank(color=(60, 10, 34, 255)); d = ImageDraw.Draw(b)
    for i in range(24):
        a0, a1 = math.radians(i * 15), math.radians(i * 15 + 7.5); d.polygon([(300, 330), (300 + 1100 * math.cos(a0), 330 + 1100 * math.sin(a0)), (300 + 1100 * math.cos(a1), 330 + 1100 * math.sin(a1))], fill=(96, 16, 50, 255))
    def curtain(d, q):
        for x in range(-40, 1320, 64): d.pieslice((x * q, -46 * q, (x + 66) * q, 54 * q), 0, 180, fill=(196, 24, 62, 255)); d.arc((x * q, -46 * q, (x + 66) * q, 54 * q), 0, 180, fill=(110, 10, 34, 255), width=4 * q)
        d.rectangle((0, 0, 1280 * q, 8 * q), fill=(196, 24, 62, 255)); d.rectangle((0, 640 * q, 1280 * q, 720 * q), fill=(150, 92, 52, 255))
        for y in (666, 694): d.line((0, y * q, 1280 * q, y * q), fill=(116, 66, 34, 255), width=2 * q)
        d.line((0, 640 * q, 1280 * q, 640 * q), fill=(60, 26, 18, 255), width=5 * q)
    b.alpha_composite(smooth(SCREEN, 2, curtain)); save(b, 'tetoling/quiz_back.png')
    def board(d, q):
        w, h = 684, 218; d.rounded_rectangle((2 * q, 2 * q, 682 * q, 216 * q), 26 * q, fill=(255, 206, 74, 255), outline=(90, 40, 14, 255), width=4 * q); d.rounded_rectangle((20 * q, 20 * q, 664 * q, 198 * q), 16 * q, fill=CREAM, outline=(90, 40, 14, 255), width=3 * q)
        for i in range(20):
            for y in (11, 207): x = 26 + i * (680 - 48) / 19; d.ellipse(((x - 5) * q, (y - 5) * q, (x + 5) * q, (y + 5) * q), fill=(255, 250, 220, 255) if i % 2 else (240, 90, 60, 255))
    save(smooth((684, 218), 2, board), 'tetoling/quiz_board.png')
    save(baguette(630, 76, False), 'tetoling/answer.png'); save(chosen(630, 76), 'tetoling/answer_on.png'); globe = bubble(40, 88, 490, 80, (270, 168, 282, 204)); box = globe.getbbox(); save(globe.crop(box), 'tetoling/quiz_bubble.png'); print('  globo en', box)
    save(pill(200, 206, 22, 6), 'tetoling/prize.png')
    for n, c in (('empty', (90, 30, 40, 255)), ('right', (120, 210, 90, 255))): save(smooth((32, 32), 4, lambda d, q: (d.ellipse((0, 0, 32 * q - 1, 32 * q - 1), fill=INK), d.ellipse((3 * q, 3 * q, 29 * q, 29 * q), fill=c))), f'tetoling/dot_{n}.png')


# ------------------------------------------------------------------ Spongephanes (W8): su puesto de Bikini Horrors, con las medidas de FreeplayV2.hx
POSES = ['wave', 'default_talk', 'excited', 'cool', 'feelings', 'triste_talk', 'sad_wave', 'worried', 'left_talk', 'up_talk']
OFFSETS = {'default_talk': (0, 6), 'triste_talk': (0, 6), 'left_talk': (0, 6), 'up_talk': (0, 6), 'wave': (120, 230), 'sad_wave': (150, 230), 'cool': (100, 0), 'excited': (0, -50), 'wait': (50, 50)}


def phanes():
    P = bik() + 'images/states/freeplay_v2/'; K = bik() + 'images/menus/shopkeepers/phanes_freeplay'; k = .75
    b = blank(); put(b, sc(op(P + 'bg.png'), .31), -55, -90); save(b, 'phanes/back.png')
    e = blank(); put(e, sc(op(P + 'painting.png'), .31), 50, -35); box = e.getbbox(); save(e.crop(box), 'phanes/easel.png'); print('  caballete en', box)
    sheet = op(P + 'paint.png'); xml = open(P + 'paint.xml', encoding='utf-8', errors='ignore').read()
    for i, n in enumerate((1, 2)):
        m = re.findall(r'<SubTexture name="[^"]+" x="(\d+)" y="(\d+)" width="(\d+)" height="(\d+)"', xml); a, y, w, h = map(int, m[n % len(m)]); s = trim(sheet.crop((a, y, a + w, y + h))); save(sc(s, min(1, 480 / s.width)), f'phanes/splat{n}.png')
    t = trim(op(bik() + 'images/menus/v2freeplay/textbox.png')); t = t.resize((round(t.width * 204 / t.height), 204), Image.LANCZOS); box = blank((486, 204)); box.paste(t.crop((0, 0, 243, 204)), (0, 0)); box.paste(t.crop((t.width - 243, 0, t.width, 204)), (243, 0)); save(box, 'phanes/textbox.png')
    im = op(K + '.png'); xml = open(K + '.xml', encoding='utf-8', errors='ignore').read(); frames = []
    for pose in POSES:
        ox, oy = OFFSETS.get(pose, (0, 0))
        for m in re.finditer(r'name="(%s\d+)" x="(\d+)" y="(\d+)" width="(\d+)" height="(\d+)"(?: frameX="(-?\d+)" frameY="(-?\d+)" frameWidth="(\d+)" frameHeight="(\d+)")?' % pose, xml):
            a, y, w, h, fx, fy, fw, fh = [int(v) if v else 0 for v in m.groups()[1:]]; fw = fw or w; fh = fh or h
            frames.append((m.group(1), sc(im.crop((a, y, a + w, y + h)), k), 900 + fw / 2 - ox + (-fx - fw / 2) * k, 340 + fh / 2 - oy + (-fy - fh / 2) * k))
    atlas('phanes/phanes', sorted(frames, key=lambda f: f[0]), 3600)


# ------------------------------------------------------------------ las letras (las dos, con licencia OFL)
def letras():
    from fontTools.ttLib import TTFont
    from fontTools.varLib import instancer
    from fontTools import subset
    latin = list(range(0x20, 0x7F)) + [0xD7, 0x2019, 0x201C, 0x201D, 0x2013, 0x2026]
    def cut(font, name, family):
        s = subset.Subsetter(subset.Options(name_IDs=['*'], notdef_outline=True, layout_features=['kern'])); s.populate(unicodes=latin); s.subset(font)
        for r in font['name'].names:
            if r.nameID in (1, 4, 16): r.string = family
            if r.nameID == 6: r.string = family.replace(' ', '')
        for build in [ROOT + 'assets/'] + [ROOT + f'export/{b}/windows/bin/assets/' for b in ('debug', 'release')]:
            if os.path.isdir(build + 'fonts'): font.save(build + 'fonts/' + name)
        print(name, os.path.getsize(ROOT + 'assets/fonts/' + name))
    noto = TTFont('C:/Windows/Fonts/NotoSerifSC-VF.ttf'); subset_first = subset.Subsetter(subset.Options(notdef_outline=True)); subset_first.populate(unicodes=latin); subset_first.subset(noto); noto = instancer.instantiateVariableFont(noto, {'wght': 900}); cut(noto, 'femme-serif.ttf', 'Femme Serif')
    # Barlow Condensed (la de su mod) solo viene en cursiva: enderezada
    bar = TTFont(pand() + 'fonts/BarlowCondensed-ExtraBoldItalic.ttf'); slant = math.tan(math.radians(-bar['post'].italicAngle)); glyf = bar['glyf']
    for n in glyf.keys():
        g = glyf[n]
        if g.isComposite():
            for c in g.components: c.x = round(c.x - c.y * slant)
        elif g.numberOfContours > 0:
            co = g.coordinates
            for i, (x, y) in enumerate(co): co[i] = (round(x - y * slant), y)
            g.program = None if not hasattr(g, 'program') else g.program; g.recalcBounds(glyf)
        lsb = getattr(g, 'xMin', 0) if g.numberOfContours else 0; bar['hmtx'][n] = (bar['hmtx'][n][0], lsb)
    for t in ('fpgm', 'prep', 'cvt ', 'gasp'):
        if t in bar: del bar[t]
    for n in glyf.keys(): glyf[n].removeHinting()
    bar['post'].italicAngle = 0; cut(bar, 'femme-condensed.ttf', 'Femme Condensed')


# ------------------------------------------------------------------ los sonidos y las voces
SOUNDS = {'femme/move': 'FocusButton', 'femme/hand': 'FocusHand', 'femme/coins': 'GainCoins', 'femme/lose': 'LoseCoins', 'femme/open': 'Opendialog', 'femme/error': 'Error', 'femme/pick': 'ClickButton', 'femme/enter': 'DoorBell', 'femme/pray': 'Soul_Gain'}


def sonidos():
    for name, src in SOUNDS.items(): copy(FAM_SOUNDS + src + '.ogg', f'sounds/shops/{name}.ogg')
    for i in range(4):
        for tag, src in (('a', 'A_tranquila'), ('b', 'B_animada'), ('c', 'C_borracha')): copy(f'{PLAN}voces/femme_{src}_{i}.ogg', f'sounds/shops/femme/voice_{tag}{i}.ogg')
        copy(f'{PLAN}voces/B_execution-clap_{i}.ogg', f'sounds/shops/tetoling/voice{i}.ogg'); copy(bik() + f'sounds/dialogues/sp{i}.ogg', f'sounds/shops/phanes/voice{i}.ogg')
    copy(bik() + 'sounds/splat.ogg', 'sounds/shops/phanes/splat.ogg'); print('sonidos', len(SOUNDS) + 21)


# ------------------------------------------------------------------ los trajes que se venden (29/12/2026)
def trajes():
    """Reimu y Marisa como los dibujo GPT (`art/danmaku_original/sprites`), solo de pie y solo los que vende alguna tienda: en el danmaku van los de Touhou."""
    import json, xml.etree.ElementTree as ET
    sold = [i['id'][7:] + '_' for i in json.load(open(ROOT + 'assets/shared/data/gaster_shop/items.json', encoding='utf-8'))['items'] if i['id'].startswith('outfit_')]
    src = ROOT + 'art/danmaku_original/sprites'; sheet = op(src + '.png'); rows = []
    for tag in ET.parse(src + '.xml').getroot().iter('SubTexture'):
        name = tag.get('name')
        if name.rstrip('0123456789') in sold: rows.append((name, sheet.crop([int(tag.get(k)) for k in 'xy'] + [int(tag.get('x')) + int(tag.get('width')), int(tag.get('y')) + int(tag.get('height'))])))
    assert {n.rstrip('0123456789') for n, _ in rows} == set(sold), sold
    w, h = max(i.width for _, i in rows) + 2, max(i.height for _, i in rows) + 2; cols = 8
    out = blank((w * cols, h * -(-len(rows) // cols))); xml = '<?xml version="1.0" encoding="utf-8"?>\n<TextureAtlas imagePath="outfits.png">\n'
    for k, (name, im) in enumerate(sorted(rows, key=lambda r: r[0])):
        x, y = k % cols * w, k // cols * h; out.paste(im, (x, y)); xml += f'\t<SubTexture name="{name}" x="{x}" y="{y}" width="{im.width}" height="{im.height}"/>\n'
    out.save(ROOT + 'assets/shared/' + OUT + 'outfits.png', optimize=True)
    with open(ROOT + 'assets/shared/' + OUT + 'outfits.xml', 'w', encoding='utf-8', newline='\n') as f: f.write(xml + '</TextureAtlas>\n')
    print('trajes', len(sold), 'en', len(rows), 'dibujos', out.size)


if __name__ == '__main__':
    todo = {'femme': femme, 'tetoling': tetoling, 'tetos': tetos, 'quiz': quiz, 'phanes': phanes, 'letras': letras, 'sonidos': sonidos, 'trajes': trajes}
    for name in sys.argv[1:] or todo: todo[name]()
