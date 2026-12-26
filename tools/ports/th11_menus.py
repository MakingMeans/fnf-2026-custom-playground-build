"""Los menus del danmaku y las alas del panel, como en Touhou 11 (maquetas 01A, 02A, 03A y 04 elegidas por el usuario el 23/12/2026).

    python -B tools/ports/th11_menus.py            todo
    python -B tools/ports/th11_menus.py cards      solo una parte: base, cards, players, outfits, frames, data

Parte de `art/th11_menus/` (de su Touhou 11 y del parche en ingles de THCRAP: la tela del menu, las flores de las tarjetas de dificultad, la
ficha de personaje, el cartel «Clear'd!» y el ala del marco) y de los JSON de `data/danmaku/`. **Volver a ejecutarlo si cambia** el nombre, el lema, el
color o la jefa de un castillo, o un retrato. Las letras de Windows y Office (Old English, Mistral, Tempus Sans, Agency, Castellar y KaiTi) no van al
repositorio: aqui se dibujan los rotulos y el juego solo usa las imagenes. El texto que cambia (records, teclas) lo escribe el juego con sus letras.

Escribe `images/danmaku/menu/*.png`, `images/danmaku/frames/castleN.png` y `data/danmaku/menu.json` (que cara lleva cada jefa en el menu, el ancho de
los nombres para poner las estrellas detras y la caja de cada retrato).
"""
import json, os, sys
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))).replace('\\', '/')
SRC, IMG, DATA = R + '/art/th11_menus/', R + '/assets/shared/images/danmaku/', R + '/assets/shared/data/danmaku/'
OUT = IMG + 'menu/'
W = 'C:/Windows/Fonts/'
FONTS = {'bio': R + '/assets/fonts/touhou-biolinum.otf', 'goth': W + 'OLDENGL.TTF', 'brush': W + 'MISTRAL.TTF', 'sub': W + 'TEMPSITC.TTF', 'cond': W + 'AGENCYB.TTF',
         'kai': W + 'simkai.ttf', 'band': W + 'CASTELAR.TTF'}
N = 14
# Por castillo: el nombre en kanji (traduccion mia, sin revisar por nadie que sepa japones)
KANJI = {1: '調和草原', 2: '燻煙瀑布', 3: '水晶洞窟', 4: '灯籠地獄', 5: '鉄門', 6: '夜雀森林', 7: '無光樹海', 8: '妖精潟湖', 9: '凍結瀑布', 10: '水底合唱', 11: '純白之塔',
         12: '無星夜空', 13: '竜神熔炉', 14: '恐怖城門'}
# Por jefa: el apodo de su juego y la cara del menu
BOSSES = {'suwako': ('The Highest of the Native Gods', 'happy'), 'satori': ('The Girl Even the Evil Spirits Fear', 'confident'), 'cirno': ('Fairy of the Ice', 'confident'),
          'rin': ("Hell's Traffic Accident", 'happy'), 'sakuya': ('Perfect and Elegant Maid', 'neutral'), 'youmu': ('Half-Human Half-Phantom Gardener', 'determined'),
          'alice': ('Seven-Colored Puppeteer', 'confident'), 'nitori': ('Kappa of the Valley', 'happy'), 'aya': ('Traditional Reporter of Fantasy', 'confident'),
          'sanae': ('Deified Human of the Wind', 'happy'), 'yuyuko': ('Ghost Girl of the Netherworld', 'happy'), 'kaguya': ('Princess of Eternity and the Instant', 'neutral'),
          'utsuho': ('Scorching, Troublesome Divine Flame', 'confident'), 'remilia': ('Eternally Young Scarlet Moon', 'confident'), 'koishi': ('Closed Eyes of Love', 'happy'),
          'meiling': ('Chinese Girl', 'confident'), 'mokou': ('Figure of the Person of Hourai', 'confident'), 'flandre': ("Sister of the Devil", 'happy'),
          'mystia': ('Night Sparrow Apparition', 'happy'), 'rumia': ('Youkai of the Dusk', 'happy')}
PLAYERS = {'reimu': ('Shrine Maiden of Paradise', 'Reimu Hakurei', '#ff6a5c', '#50a088'), 'marisa': ('Ordinary Magician', 'Marisa Kirisame', '#c878ff', '#7a6ac8')}
FITS = {'reimu': {'default': 'Red Dress', 'kourindou': 'Kourindou Outfit', 'pc98': 'PC-98 Outfit', 'blue': 'Blue Dress', 'green': 'Green Dress', 'black': 'Black Dress'},
        'marisa': {'default': 'Black Dress', 'kourindou': 'Kourindou Outfit', 'pc98': 'PC-98 Outfit', 'blue': 'Blue Dress', 'purple': 'Purple Dress', 'green': 'Green Dress'}}

# ------------------------------------------------------------------ piezas
_f = {}
def font(n, s):
    if (n, s) not in _f: _f[n, s] = ImageFont.truetype(FONTS[n], s)
    return _f[n, s]
def tw(s, f, size): return font(f, size).getlength(s)
def rgb(c):
    if isinstance(c, str): c = c.lstrip('#'); return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))
    return tuple(c[:3])
def mix(a, b, t): a, b = rgb(a), rgb(b); return tuple(round(x + (y - x) * t) for x, y in zip(a, b))
EXTRA = ('raymond1', 'raymond2')  # sus dos batallas, al final del menu DANMAKUS (25/12/2026): sin marco (llevan el suyo) y con el lema de su JSON
def castle(i): return json.load(open(DATA + (f'castle{i}' if isinstance(i, int) else i) + '.json', encoding='utf-8'))
def boss(d): return BOSSES.get(d['boss'], (d.get('epithet', ''), 'confident' if d['boss'] == 'raymond' else 'neutral'))
def hue(c): return Image.new('RGB', (1, 1), rgb(c)).convert('HSV').getpixel((0, 0))[0] * 360 / 255
def sat(c): a = rgb(c); return (max(a) - min(a)) / max(a)

def T(im, xy, s, f, size, fill='#ffffff', st=0, sc='#000000', glow=None, gr=0, gn=1, anchor='la', alpha=1.0, grad=None):
    """Texto con contorno (st, sc), halo (glow, gr) y degradado vertical (grad)."""
    fo = font(f, size); lay = Image.new('RGBA', im.size, (0, 0, 0, 0))
    draw = lambda d, **k: d.text(xy, s, font=fo, anchor=anchor, **k)
    if glow:
        m = Image.new('L', im.size, 0); draw(ImageDraw.Draw(m), fill=255, stroke_width=max(1, st) + gr // 3, stroke_fill=255)
        m = m.filter(ImageFilter.GaussianBlur(gr / 2.2)).point(lambda v: min(255, int(v * (1.5 + gn * .5))))
        g = Image.new('RGBA', im.size, rgb(glow) + (0,)); g.putalpha(m); lay.alpha_composite(g)
    if st: draw(ImageDraw.Draw(lay), fill=rgb(sc), stroke_width=st, stroke_fill=rgb(sc))
    m = Image.new('L', im.size, 0); draw(ImageDraw.Draw(m), fill=255)
    if grad:
        bb = m.getbbox() or (0, 0, 1, 1); g = np.zeros((im.size[1], im.size[0], 4), 'uint8')
        for y in range(bb[1], bb[3]): g[y, :, :3] = mix(grad[0], grad[1], (y - bb[1]) / max(1, bb[3] - bb[1]))
        c = Image.fromarray(g, 'RGBA')
    else: c = Image.new('RGBA', im.size, rgb(fill) + (0,))
    c.putalpha(m); lay.alpha_composite(c)
    if alpha < 1: lay.putalpha(lay.getchannel('A').point(lambda v: int(v * alpha)))
    im.alpha_composite(lay); return fo.getlength(s)
def fit(s, f, size, w):
    while tw(s, f, size) > w: size -= 1
    return size
def shade(im, box, a=.5, color=(0, 0, 0), feather=0):
    m = Image.new('L', im.size, 0); ImageDraw.Draw(m).rectangle(box, fill=int(255 * a))
    if feather: m = m.filter(ImageFilter.GaussianBlur(feather))
    c = Image.new('RGBA', im.size, rgb(color) + (0,)); c.putalpha(m); im.alpha_composite(c)
def huerot(im, frm, to, k=1.0, val=1.0, near=.42):
    h = np.asarray(im.convert('HSV')).astype(float); off = (h[..., 0] * 360 / 255 - frm + 180) % 360 - 180
    h[..., 0] = ((to + off * near) % 360) * 255 / 360; h[..., 1] = np.clip(h[..., 1] * k, 0, 255); h[..., 2] = np.clip(h[..., 2] * val, 0, 255)
    return Image.fromarray(h.astype('uint8'), 'HSV').convert('RGB')
def new(w, h): return Image.new('RGBA', (int(w), int(h)), (0, 0, 0, 0))
def save(im, name, folder=OUT, colors=0):
    os.makedirs(folder, exist_ok=True)
    if colors: im = im.convert('RGB').quantize(colors, Image.MEDIANCUT, dither=Image.FLOYDSTEINBERG)
    im.save(folder + name + '.png', optimize=True)
def trim(im, pad=0):
    """Recorta solo lo vacio de la derecha y de abajo: la esquina de arriba a la izquierda no se mueve."""
    b = im.getbbox(); return im.crop((0, 0, min(im.width, b[2] + pad), min(im.height, b[3] + pad)))

# ------------------------------------------------------------------ partes
def star(r, fill, line):
    k = 4; s = int(r * 2 + 8); z = new(s * k, s * k); p = [((s / 2 + (r if i % 2 == 0 else r * .42) * np.sin(i * np.pi / 5)) * k, (s / 2 - (r if i % 2 == 0 else r * .42) * np.cos(i * np.pi / 5)) * k) for i in range(10)]
    ImageDraw.Draw(z).polygon(p, fill=fill, outline=line, width=k * 2); return z.resize((s, s), Image.LANCZOS)
def header(big, sub):
    """«Stage Select / You must choose a stage»: gotica blanca y azul, y la frase en negro con halo amarillo."""
    im = new(1280, 170); x, y = 34, 18
    T(im, (x + 5, y + 6), big, 'goth', 86, fill='#000000', glow='#000000', gr=10, alpha=.55)
    T(im, (x, y), big, 'goth', 86, st=2, sc='#3a4ae0', glow='#2230c8', gr=6, grad=('#ffffff', '#c4d4ff'))
    T(im, (x + tw(big, 'goth', 86) * .30, y + 69), sub, 'sub', 33, fill='#000000', st=1, glow='#ffe000', gr=11, gn=3); return trim(im)
def base():
    # la tela, con los tonos juntos alrededor del rojo: el juego la gira al color del castillo (ColorSwap, `DmMenu.tint`)
    save(huerot(Image.open(SRC + 'cloth.png').convert('RGB'), 158, 0, .95 * 1.05, .85), 'cloth')
    for n, a, b in (('stage', 'Stage Select', 'You must choose a stage'), ('player', 'Player Select', 'You must choose a human'), ('outfit', 'Outfit Select', 'You must choose a dress')): save(header(a, b), 'title_' + n)
    s = Image.open(SRC + 'cleard.png').convert('RGBa').resize((94, 86), Image.LANCZOS).convert('RGBA'); save(s, 'cleard')
    save(star(12, '#ff1818', '#b00000'), 'star_on'); save(star(12, (0, 0, 0, 0), '#b00000'), 'star_off'); save(star(13, (0, 0, 0, 120), '#806070'), 'star_dim')
    # sombras difuminadas, a media escala (el juego las pone al doble)
    for n, w, h, a, f in (('info', 550, 204, .62, 14), ('player', 550, 420, .6, 26), ('outfit', 606, 510, .72, 22), ('title', 640, 120, .55, 22)):
        im = new(w + f * 6, h + f * 6); shade(im, (f * 3, f * 3, f * 3 + w, f * 3 + h), a, feather=f)
        save(im.resize((im.width // 2, im.height // 2), Image.LANCZOS), 'shade_' + n)
    im = new(380, 96); shade(im, (24, 24, 356, 72), .55, '#8a0000', 6); save(im.resize((190, 48), Image.LANCZOS), 'row')
def leafcard(w, h, tint, on, word):
    """La tarjeta blanca de dificultad: sus flores en acuarela, del color del castillo, y su palabra grande detras."""
    l = np.asarray(Image.open(SRC + 'leaf.png').resize((w, round(88 * w / 252)), Image.LANCZOS)).astype(float) / 255; l = l[max(0, l.shape[0] - h):]
    if l.shape[0] < h: l = np.vstack([np.ones((h - l.shape[0], w)), l])
    light = sum(rgb(tint)) > 620 and sat(tint) < .25  # un color casi blanco no se veria en la tarjeta blanca
    if light: tint = mix(tint, '#3868a0', .4)
    t = np.array(mix(tint, '#404040', .15) if on else (70, 70, 70)) / 255.; c = np.clip(1 - (1 - l)[..., None] * (1 - t) * 1.55, 0, 1) * (1 if on else .62)
    im = Image.fromarray((c * 255).astype('uint8')).convert('RGBA'); lay = Image.new('L', (w, h), 0)
    ImageDraw.Draw(lay).text((w - 18, h * .52), word, font=font('bio', round(h * .86)), fill=255, anchor='rm')
    g = Image.new('RGBA', (w, h), (mix(tint, '#303030', .1) if on else (60, 60, 60)) + (0,)); g.putalpha(lay.point(lambda v: int(v * (.42 if on else .3)))); im.alpha_composite(g); return im
def cards():
    for i in [*range(1, N + 1), *EXTRA]:
        d = castle(i); id = f'castle{i}' if isinstance(i, int) else i
        for on, w, h in ((True, 600, 122), (False, 540, 96)):
            tag = 'on' if on else 'off'
            k = leafcard(w, h, d['color'], on, d['castle']); s = 58 if on else 46
            T(k, (16, 6 if on else 2), d['place'], 'brush', s, fill='#000000'); T(k, (18, h - 34 if on else h - 28), d['subtitle'], 'bio', 25 if on else 21, fill='#101010'); save(k, f'card_{tag}_{id}', colors=128)
            if id in EXTRA: continue
            k = leafcard(w, h, '#707070', False, d['castle']); T(k, (16, 6 if on else 2), '? ? ? ? ?', 'brush', s, fill='#000000')
            T(k, (18, h - 34 if on else h - 28), 'Reach this castle on the map first', 'bio', 25 if on else 21, fill='#101010'); save(k, f'card_{tag}_locked{i}', colors=64)
        # la jefa: apodo y nombre
        im = new(640, 110); e = boss(d)[0]
        T(im, (12, 6), e, 'goth', fit(e, 'goth', 26, 520), fill=mix(d['color'], '#ffffff', .25), st=2); T(im, (22, 34), d['name'], 'goth', fit(d['name'], 'goth', 52, 510), st=3, glow='#000000', gr=8); save(trim(im, 2), f'boss_{id}')
def players():
    for who, (title, name, color, leaf) in PLAYERS.items():
        # la ficha: las ramas de Touhou 11 detras y, encima, titulo y nombre
        im = new(560, 270); p = Image.open(SRC + 'plate.png').convert('RGBA').crop((0, 82, 256, 170)); a = np.asarray(p).astype(float); l = a[..., 0] / 255
        yy = np.linspace(0, 1, 88)[:, None]; f = np.clip(np.minimum(yy, 1 - yy) * 5, 0, 1); c = np.array(rgb(leaf)) / 255.
        o = np.dstack([np.clip(l * (c[k] * .75 + .25 * l), 0, 1) * 255 for k in range(3)] + [a[..., 3] * f]); im.alpha_composite(Image.fromarray(o.astype('uint8'), 'RGBA').resize((520, 179), Image.LANCZOS), (0, 60))
        T(im, (20, 6), title, 'goth', 32, st=2, fill=color); T(im, (34, 36), name, 'goth', 66, st=3, glow='#000000', gr=9); save(trim(im), 'plate_' + who)
        # «Reimu / Marisa», las versalitas de sus menus: la elegida con halo rojo
        for on in (True, False):
            size, parts = 42, [(ch.upper(), 33 if ch.islower() else 42) for ch in name.split()[0]]; w = int(sum(tw(ch, 'bio', z) + 1.3 for ch, z in parts)); im = new(w + 40, 74); lay = Image.new('L', im.size, 0); x = 20
            for ch, z in parts: ImageDraw.Draw(lay).text((x, 52), ch, font=font('bio', z), fill=255, anchor='ls', stroke_width=1, stroke_fill=255); x += tw(ch, 'bio', z) + 1.3
            m = lay.filter(ImageFilter.MaxFilter(7)).filter(ImageFilter.GaussianBlur(3.3)).point(lambda v: min(255, int(v * 1.9)))
            g = Image.new('RGBA', im.size, (rgb('#7a0000') if on else (0, 0, 0)) + (0,)); g.putalpha(m); im.alpha_composite(g); c = Image.new('RGBA', im.size, rgb('#ffffff' if on else '#b06a72') + (0,)); c.putalpha(lay); im.alpha_composite(c); save(im, f'tag_{who}_{"on" if on else "off"}')
def outfits():
    for who in FITS:
        for f, n in FITS[who].items():
            for on in (True, False):
                im = new(330, 66); T(im, (14, 48), n, 'cond', 42 if on else 38, fill='#ffffff' if on else '#a8a0b4', st=3, anchor='ls', glow='#c01010' if on else None, gr=6); save(im, f'outfit_{who}_{f}_{"on" if on else "off"}')
def wing(h=720):
    """El ala de front00 sin sus letras (mediana en la franja de texto y en la columna de kanji) y sin zonas claras que estorben a las cifras."""
    im = Image.open(SRC + 'wing.png').convert('RGB'); a = np.asarray(im).copy(); md = np.asarray(im.filter(ImageFilter.MedianFilter(11)).filter(ImageFilter.MedianFilter(11)))
    m = Image.new('L', im.size, 0); d = ImageDraw.Draw(m); d.rectangle((0, 281, 220, 360), fill=255); d.rectangle((88, 203, 128, 434), fill=255); m = np.asarray(m.filter(ImageFilter.GaussianBlur(2))).astype(float)[..., None] / 255
    # la columna de los kanji: de un borde al otro en cada fila, con el grano de la franja de al lado (con la mediana sola quedaban manchas claras)
    src = np.asarray(im).astype(float); soft = np.asarray(im.filter(ImageFilter.GaussianBlur(5))).astype(float); k = np.linspace(0, 1, 52)[None, :, None]; rows = slice(196, 441)
    side = lambda x: np.asarray(Image.fromarray(src[rows, x:x + 6].mean(1, keepdims=True).repeat(9, 1).clip(0, 255).astype('uint8')).filter(ImageFilter.GaussianBlur(4))).astype(float)[:, 4:5]
    md = md.astype(float); md[rows, 82:134] = side(75) * (1 - k) + side(135) * k + (src - soft)[rows, 136:188] * .8 * ~((np.arange(196, 441) > 276) & (np.arange(196, 441) < 364))[:, None, None]  # en la franja del titulo el grano son sus letras
    a = a * (1 - m) + md * m; low = np.asarray(Image.fromarray(a.astype('uint8')).convert('L').filter(ImageFilter.GaussianBlur(13))).astype(float)[..., None]; a = a * np.minimum(1, 46 / np.maximum(low, 1))
    a = np.clip(a + (a - np.asarray(Image.fromarray(a.astype('uint8')).filter(ImageFilter.GaussianBlur(6))).astype(float)) * .9, 0, 255); return Image.fromarray(a.astype('uint8')).resize((round(220 * h / 480), h), Image.LANCZOS)
def frames():
    """El marco de la partida: las dos alas en espejo, del color del castillo, su nombre en kanji y las franjas con el nombre al pie. El hueco del campo (16,8 640x704), en negro."""
    a = wing(); w = 624; half = w // 2; pair = Image.new('RGB', (w, 720)); k = a.crop((a.width - half, 0, a.width, 720)); pair.paste(k, (0, 0)); pair.paste(k.transpose(Image.FLIP_LEFT_RIGHT), (half, 0))
    for i in range(1, N + 1):
        d = castle(i); c = d['color']; X = 660
        h = np.asarray(pair.convert('HSV')).astype(float); hh = h[..., 0] * 360 / 255; blue = (hh > 150) & (hh < 285); t = hue(c)
        nh = np.where(blue, t + ((hh - 218 + 180) % 360 - 180) * .25, t + 48 + ((hh - 340 + 180) % 360 - 180) * .25); h[..., 0] = (nh % 360) * 255 / 360; h[..., 1] = np.clip(h[..., 1] * (.35 + .75 * sat(c)), 0, 255)
        b = Image.fromarray(h.astype('uint8'), 'HSV').convert('RGB'); im = Image.eval(b.resize((1280, 720)), lambda q: int(q * .55)).convert('RGBA'); im.paste(b, (657, 0))
        lo = new(1280, 720); shade(lo, (640, 436, 1300, 596), .72, mix(c, '#000000', .93), 16); im.alpha_composite(lo.crop((657, 0, 1280, 720)), (657, 0)); lo = new(1280, 720); shade(lo, (X - 30, -30, X + 8, 750), .95, feather=9); im.alpha_composite(lo.crop((657, 0, 1280, 720)), (657, 0))
        fo = font('band', 25); s = (d['place'].upper() + '   ') * 6; lay = new(1280, 720); g = ImageDraw.Draw(lay)
        for q, (y, off, al) in enumerate(((604, -60, 46), (629, -190, 120), (654, -20, 120))):
            x = X + off
            for n, ch in enumerate(s): g.text((x, y), ch, font=fo, fill=(mix(c, '#ffffff', .25) if (q > 0 and (n * 7 + q * 5) % 9 < 3) else (255, 255, 255)) + (al,)); x += fo.getlength(ch) + 1
        m = Image.new('L', im.size, 0); ImageDraw.Draw(m).rectangle((X + 6, 0, 1280, 720), fill=255); lay.putalpha(ImageChops.multiply(lay.getchannel('A'), m)); im.alpha_composite(lay)
        z = KANJI[i]; y0 = 500 - 31 * (len(z) - 1)
        for q, ch in enumerate(z): T(im, (1206, y0 + q * 62), ch, 'kai', 50, anchor='mm', glow=mix(c, '#ffffff', .2), gr=30, gn=-1)
        ImageDraw.Draw(im).rectangle((16, 8, 655, 711), fill=(0, 0, 0, 255)); save(im, f'castle{i}', IMG + 'frames/', colors=256)
def talk():
    """La sombra suave del texto en el dialogo (del pixel 530 del campo al final): por encima de los retratos, como en Touhou 11."""
    m = Image.new('L', (640, 704), 0); ImageDraw.Draw(m).rounded_rectangle((26, 566, 614, 676), 16, fill=185)
    im = new(640, 704); im.putalpha(m.filter(ImageFilter.GaussianBlur(9))); save(im.crop((0, 530, 640, 704)), 'talk_shade')
def data():
    out = {'castles': {}, 'boxes': {}}
    def box(folder, face):
        f = IMG + f'portraits/{folder}/{face}.png'
        if not os.path.exists(f): return False
        a = Image.open(f).convert('RGBA').getchannel('A'); b = a.point(lambda v: 255 if v > 8 else 0).getbbox(); k = np.asarray(a.crop(b)) > 200
        # y si el dibujo viene cortado en seco por la izquierda o por arriba: el juego funde ese lado (`DmFigure`)
        out['boxes'][f'{folder}/{face}'] = [b[0], b[1], b[2] - b[0], b[3] - b[1], int(k[:, 1].sum() > 40), int(k[1].sum() > 60)]; return True
    for i in [*range(1, N + 1), *EXTRA]:
        d = castle(i); face = boss(d)[1]
        if not box(d['boss'], face): face = 'neutral'; box(d['boss'], face)
        out['castles'][f'castle{i}' if isinstance(i, int) else i] = {'face': face, 'epithet': boss(d)[0], 'on': round(tw(d['place'], 'brush', 58)), 'off': round(tw(d['place'], 'brush', 46)), 'sub_on': round(tw(d['subtitle'], 'bio', 25)), 'sub_off': round(tw(d['subtitle'], 'bio', 21))}
    for who in FITS:
        for f in ('confident', 'happy', 'neutral'): box(who, f)
    with open(DATA + 'menu.json', 'w', encoding='utf-8', newline='\n') as f: json.dump(out, f, ensure_ascii=False, indent=1); f.write('\n')

if __name__ == '__main__':
    parts = {'base': base, 'cards': cards, 'players': players, 'outfits': outfits, 'frames': frames, 'talk': talk, 'data': data}
    for n in sys.argv[1:] or parts: parts[n](); print('hecho:', n)
