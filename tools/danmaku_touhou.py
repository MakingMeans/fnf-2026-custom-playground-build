"""El combate del danmaku con los sprites de Touhou 6 a 11 (decision del usuario, 23/12/2026, maqueta «B: todo de Touhou»).

Uso:  python -B tools/danmaku_touhou.py [copiar]
  copiar   trae a art/touhou_combate/ las hojas que hacen falta de la carpeta que preparo el usuario (Downloads/sprites-batalla-th06-th11, solo lectura)

Escribe images/danmaku/sprites.png/.xml con LOS MISMOS NOMBRES que la hoja de pixel art (art/danmaku_pixel/, la que hace build_danmaku.py) y al DOBLE del tamano
del campo: `DmSprite.UNIT` la pinta a la mitad y suavizada, asi cada pixel de la hoja es uno de la pantalla. Un pixel de Touhou son 0,8333 del campo (el suyo mide
384 de ancho y el nuestro 320). Lo que no tiene pareja en Touhou sale del pixel art, agrandado con Scale2x. Los choques no dependen de nada de esto.
Tambien los efectos (effects/, masterspark.png y wave.png). `bullets.json` no cambia: los fotogramas son los mismos.
"""
import glob, math, os, re, shutil, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

import danmaku_raymond

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, 'art', 'touhou_combate'); PIXEL = os.path.join(ROOT, 'art', 'danmaku_pixel')
OUT = os.path.join(ROOT, 'assets', 'shared', 'images', 'danmaku')
FOLDER = os.path.expanduser('~/Downloads/sprites-batalla-th06-th11')
K = 2 * 320 / 384  # de pixeles de Touhou a pixeles de la hoja
SHEETS = {
    'th06': 'stg1enm2_rumia stg2enm_daiyousei+hadas stg3enm_meiling+hadas stg6enm2_remilia etama3_balas',
    'th07': 'etama2_balas stg3enm_hadas+koakuma+patchouli+alice stg4enm_hadas+lunasa+merlin+lyrica+lily-white+prismriver-notas player00_reimu',
    'th08': 'stg9enm_sk_sakuya stg9enm_ym_youmu stg9enm_al_alice stg9enm_yy_yuyuko stg7enm2_kaguya stg9enm_rm_remilia stg2enm_mystia etama2_balas etama6_balas enemy_enemigos',
    'th09': 'pl05_bs_cirno',
    'th10': 'stg7enm_suwako stg3enm_nitori stg4enm_aya stg5enm_sanae etama2_balas etama6_balas etama_balas enemy_enemigos pl00_reimu',
    'th11': 'stg4enm_orin-gato+satori stg5enm_orin stg6enm_utsuho etama_balas etama2_balas etama6_balas etama8_balas enemy_enemigos enemy2_enemigos pl00_reimu pl01_marisa',
}
cache = {}


def copy_sheets():
    for g, names in SHEETS.items():
        src = glob.glob(os.path.join(FOLDER, g.upper() + '-*', 'hojas'))[0]
        os.makedirs(os.path.join(SRC, g), exist_ok=True)
        for n in names.split(): shutil.copyfile(os.path.join(src, n + '.png'), os.path.join(SRC, g, n + '.png'))


def cut(sheet, x, y, w=16, h=None):
    if sheet not in cache: cache[sheet] = Image.open(os.path.join(SRC, sheet + '.png')).convert('RGBA')
    return cache[sheet].crop((x, y, x + w, y + (h or w)))


# ---------------------------------------------------------------------------------------------- retoques
def size(im, w, h): return im.resize((max(1, round(w)), max(1, round(h))), Image.BICUBIC)
def up(im, k=1.0): return size(im, im.width * K * k, im.height * K * k)
def turn(im, deg): return im.rotate(-deg, Image.BICUBIC, expand=False)
def tight(im):
    """Recorta el aire sin mover el centro (los giros van sobre el)."""
    b = im.getbbox()
    if b is None: return im
    dx, dy = min(b[0], im.width - b[2]), min(b[1], im.height - b[3])
    return im.crop((dx, dy, im.width - dx, im.height - dy))
def fit(im, w, h):
    """El dibujo, sin aire, a `w` x `h` del CAMPO (sin deformar si uno es None)."""
    im = im.crop(im.getbbox()); k = [2 * a / b for a, b in ((w, im.width), (h, im.height)) if a]
    return size(im, im.width * (k[0] if w else k[-1]), im.height * (k[-1] if h else k[0]))
def fade(im, a):
    im = im.copy(); im.putalpha(im.getchannel('A').point(lambda v: round(v * a))); return im


def hsv(a):
    r, g, b = [a[..., i] / 255 for i in range(3)]; mx = np.maximum(np.maximum(r, g), b); mn = np.minimum(np.minimum(r, g), b); d = mx - mn + 1e-9
    return np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) * 60, (mx - mn) / (mx + 1e-9), mx


def rgb(h, s, v):
    f = lambda n: v - v * s * np.maximum(0, np.minimum(np.minimum((n + h / 60) % 6, 4 - (n + h / 60) % 6), 1))
    return np.stack([f(5), f(3), f(1)], -1) * 255


def paint(im, mask, hue=None, sat=1.0, val=1.0, gray=False, add=0.0):
    a = np.asarray(im).astype(float).copy(); h, s, v = hsv(a); m = mask(h, s, v) & (a[..., 3] > 0)
    c = rgb(np.full_like(h, hue) if hue is not None else h, np.zeros_like(s) if gray else np.clip(s * sat + (add if hue is not None else 0), 0, 1), np.clip(v * val, 0, 1)); a[m, :3] = c[m]
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), 'RGBA')


RED = lambda h, s, v: ((h < 22) | (h > 330)) & (s > .45)
DRESS = lambda h, s, v: (s < .3) & (v < .55)  # el negro del vestido y el sombrero de Marisa; el blanco y la escoba no entran
HAIR = lambda h, s, v: (s < .35) & (v < .5)
ALL = lambda h, s, v: s >= 0
REIMU = {'default': [], 'blue': [(RED, dict(hue=216))], 'green': [(RED, dict(hue=135, val=.82))], 'black': [(RED, dict(gray=True, val=.3))],
         'kourindou': [(RED, dict(hue=354, val=.72))], 'pc98': [(HAIR, dict(hue=285, add=.6, val=1.7))]}
MARISA = {'default': [], 'blue': [(DRESS, dict(hue=222, add=.62, val=1.25))], 'purple': [(DRESS, dict(hue=272, add=.55, val=1.3))], 'green': [(DRESS, dict(hue=140, add=.6, val=1.05))],
          'kourindou': [(lambda h, s, v: DRESS(h, s, v) & (np.arange(v.shape[0])[:, None] > 17), dict(gray=True, val=2.9))], 'pc98': [(DRESS, dict(hue=300, add=.5, val=1.5))]}

def hair(raw, im):
    """El pelo de Marisa, que asoma bajo el sombrero, rubio como en su retrato. Se busca en `raw`, el dibujo sin vestir, y se pinta al final sobre `im`: el
    recoloreado de la ropa no lo mancha."""
    a = np.asarray(raw).astype(float); h, s, v = hsv(a); y = np.mgrid[0:v.shape[0], 0:v.shape[1]][0]; out = np.asarray(im).astype(float).copy()
    m = (s < .4) & (v > .55) & (y >= 16) & (y < 20) & (a[..., 3] > 0); lo, hi = (120, 66, 10), (255, 208, 92)
    t = np.clip(v / .95, 0, 1)[..., None]; c = np.array(lo) + (np.array(hi) - np.array(lo)) * t; out[m, :3] = c[m]
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), 'RGBA')


# ------------------------------------------------------------------------------------------------- las jugables
PLAYERS = 'zun'  # 'zun': las de Touhou 11, Reimu de pelo negro y Marisa rubia, con los trajes recoloreados (decision del usuario, 23/12/2026, noche); 'gpt': las de GPT con el acabado de ZUN (maqueta E)
BLACK = 75  # por debajo de este brillo, un pixel de GPT es contorno


def soft(im, w, h, how):
    """Cambia de tamano sin que el color de los pixeles transparentes manche el borde."""
    a = np.asarray(im).astype(np.float32) / 255; a = np.concatenate([a[..., :3] * a[..., 3:], a[..., 3:]], -1)
    a = np.stack([np.asarray(Image.fromarray(a[..., i], 'F').resize((w, h), how)) for i in range(4)], -1); al = a[..., 3:]
    return Image.fromarray((np.clip(np.concatenate([np.where(al > 1e-4, a[..., :3] / np.maximum(al, 1e-4), 0), al], -1), 0, 1) * 255 + .5).astype(np.uint8), 'RGBA')


def zun(im, k=.8):
    """Un dibujo de pixel art con el acabado de los de ZUN: el contorno negro pasa a sombra del color de al lado (el de fuera, medio transparente), los escalones se
    suavizan y se agranda como los suyos. Su punto de impacto, el (24, 26) de 48x48, queda en el centro."""
    pad = Image.new('RGBA', (im.width, im.height + 4)); pad.paste(im, (0, 0))
    a = np.asarray(pad).astype(float); solid = a[..., 3] > 0; dark = solid & (a[..., :3].max(-1) < BLACK); out = a.copy(); q = np.pad(solid, 1)
    edge = solid & ~(q[:-2, 1:-1] & q[2:, 1:-1] & q[1:-1, :-2] & q[1:-1, 2:])
    for y, x in zip(*np.nonzero(dark)):
        near = (slice(max(0, y - 1), y + 2), slice(max(0, x - 1), x + 2)); ok = solid[near] & ~dark[near]
        if ok.any(): out[y, x, :3] = a[y, x, :3] * (1 - k) + a[near][..., :3][ok].mean(0) * .55 * k
        if edge[y, x]: out[y, x, 3] = 255 * (1 - .62 * k)
    big = smooth2x(smooth2x(Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), 'RGBA')))
    return soft(soft(big, pad.width, pad.height, Image.BOX), round(pad.width * K), round(pad.height * K), Image.BICUBIC)


# ------------------------------------------------------------------------------------------------- balas
SMALL = dict(gray=0, red=2, purple=4, blue=6, cyan=8, green=10, yellow=13, orange=14, pink=4, white=15)
BIG = dict(gray=0, red=1, purple=2, blue=3, cyan=4, green=5, yellow=6, white=7, pink=2)
E, E6, E8 = 'th11/etama_balas', 'th11/etama6_balas', 'th11/etama8_balas'


def small(row, color): return cut(E, SMALL[color] * 16, row)
def big(row, color):
    if color == 'orange': return paint(cut(E6, 6 * 32, row, 32), lambda h, s, v: s > .05, hue=30, sat=1.1)
    return cut(E6, BIG[color] * 32, row, 32)


def smooth2x(im):
    """Scale2x: agranda el pixel art sin escalones."""
    a = np.asarray(im.convert('RGBA')).astype(np.int32); c = (a[..., 0] << 24) | (a[..., 1] << 16) | (a[..., 2] << 8) | a[..., 3]; p = np.pad(c, 1, mode='edge')
    u, d, l, r = p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]; ok = (u != d) & (l != r); o = np.empty((c.shape[0] * 2, c.shape[1] * 2), c.dtype)
    o[::2, ::2] = np.where(ok & (l == u), l, c); o[::2, 1::2] = np.where(ok & (u == r), r, c); o[1::2, ::2] = np.where(ok & (l == d), l, c); o[1::2, 1::2] = np.where(ok & (d == r), r, c)
    q = np.stack([(o >> 24) & 255, (o >> 16) & 255, (o >> 8) & 255, o & 255], -1).astype(np.uint8); return Image.fromarray(q, 'RGBA')


def glow(r, color, power=1.6, alpha=1.0):
    n = round(r * 4); y, x = np.mgrid[0:n, 0:n]; d = np.hypot(x - n / 2 + .5, y - n / 2 + .5) / (n / 2); a = np.clip(1 - d, 0, 1) ** power * 255 * alpha
    return Image.fromarray(np.dstack([np.full((n, n), c) for c in color] + [a]).astype(np.uint8), 'RGBA')


def over(*layers):
    w, h = max(i.width for i in layers), max(i.height for i in layers); o = Image.new('RGBA', (w, h))
    for i in layers: o.alpha_composite(i, ((w - i.width) // 2, (h - i.height) // 2))
    return o


def build(old):
    """Nombre -> imagen de la hoja nueva. `old`: las del pixel art (para el tamano y para lo que no tiene pareja)."""
    F = {}
    def strip(name, images):
        for i, im in enumerate(images): F[f'{name}_{i}'] = im
    # ---- las jugadoras: 8 volando y 4 inclinadas a la izquierda
    for who, sheet, fits in (('reimu', 'th11/pl00_reimu', REIMU), ('marisa', 'th11/pl01_marisa', MARISA)):
        for fit_, steps in fits.items():
            def dress(im):
                raw = im
                for mask, how in steps: im = paint(im, mask, **how)
                return up(hair(raw, im) if who == 'marisa' else im)  # Reimu se queda con el pelo negro de Touhou 11 (decision del usuario, 23/12/2026)
            for i in range(8): F[f'{who}_{fit_}_{i:02d}'] = dress(cut(sheet, i * 32, 0, 32, 48))
            strip(f'lean_{who}_{fit_}', [dress(cut(sheet, 128 + i * 32, 48, 32, 48)) for i in range(4)])
    if PLAYERS == 'gpt':
        for n in list(F): F[n] = zun(old[n])
    # ---- las jefas: 4 quieta y 4 yendo a la derecha
    row = lambda s, y, w, h, xs, x0=0: [cut(s, x0 + x * w, y, w, h) for x in xs]
    B = {
        'suwako': (row('th10/stg7enm_suwako', 0, 64, 64, range(4)), row('th10/stg7enm_suwako', 64, 64, 64, range(4))),
        'satori': (row('th11/stg4enm_orin-gato+satori', 0, 48, 64, range(4)), row('th11/stg4enm_orin-gato+satori', 64, 48, 64, range(4))),
        'rin': (row('th11/stg5enm_orin', 0, 64, 64, range(4)), row('th11/stg5enm_orin', 64, 64, 64, (0, 1, 1, 0))),
        'sakuya': (row('th08/stg9enm_sk_sakuya', 0, 64, 80, range(4)), row('th08/stg9enm_sk_sakuya', 80, 64, 80, range(4))),
        'youmu': (row('th08/stg9enm_ym_youmu', 0, 48, 64, range(4)), row('th08/stg9enm_ym_youmu', 64, 48, 64, range(4))),
        'alice': (row('th08/stg9enm_al_alice', 0, 48, 64, range(4)), row('th08/stg9enm_al_alice', 64, 48, 64, (1, 2, 3, 3))),
        'nitori': (row('th10/stg3enm_nitori', 0, 64, 80, range(4)), row('th10/stg3enm_nitori', 80, 64, 80, range(4))),
        'aya': (row('th10/stg4enm_aya', 0, 64, 64, range(4)), row('th10/stg4enm_aya', 64, 64, 64, range(4))),
        'sanae': (row('th10/stg5enm_sanae', 0, 64, 64, range(4)), row('th10/stg5enm_sanae', 64, 64, 64, range(4))),
        'mystia': (row('th08/stg2enm_mystia', 0, 48, 64, range(4)), row('th08/stg2enm_mystia', 64, 48, 64, range(4))),
    }
    F.update(EXTRA_BOSSES(row))
    for who, (idle, move) in B.items():
        strip('boss_' + who, [up(i) for i in idle]); strip('bossmove_' + who, [up(i) for i in move])
    # ---- los enemigos
    fairy = lambda y: [up(cut('th11/enemy_enemigos', x * 32, y, 32)) for x in (0, 1, 2, 3, 4)]
    for name, y in (('fairy_blue', 256), ('fairy_red', 288), ('fairy_green', 320), ('bubblefairy', 352)): strip(name, fairy(y))
    ghost = lambda y: [cut('th11/enemy2_enemigos', x * 32, y, 32) for x in range(7)]
    pale = lambda im: paint(im, ALL, gray=True)
    strip('spirit_red', map(up, ghost(0))); strip('spirit_blue', map(up, ghost(64))); strip('spirit_white', [up(pale(i)) for i in ghost(64)])
    strip('spirit_purple', [up(paint(i, lambda h, s, v: s > .02, hue=278, sat=1.2)) for i in ghost(0)]); strip('minispirit', [up(i, .55) for i in ghost(96)])
    strip('moth', [up(cut('th10/enemy_enemigos', x * 64, 384, 64), .8) for x in range(3)])
    yy = lambda x: cut('th11/enemy_enemigos', x * 32, 192, 32); halo = lambda x: cut('th11/enemy_enemigos', x * 32, 224, 32)
    F['mandragora_hidden_0'] = up(over(fade(halo(1), .55), size(yy(1), 20, 20))); F['mandragora_screaming_0'] = up(over(halo(1), yy(1)), 1.1)
    F['fairycannon_0'] = up(over(size(halo(3), 44, 44), yy(2)), .95)
    strip('nenuphar', [up(over(turn(size(halo(2), 34, 34), i * 18), size(yy(3), 22, 22)), .85) for i in range(5)])
    for c, x in (('blue', 2), ('red', 0)): strip('spinning_' + c, [up(turn(yy(x), i * 90), .8) for i in range(4)])
    strip('icebutterfly', [over(aura(82), up(size(cut(E6, 128, 64, 32), 32 * w, 32), 1.5)) for w in (1, .86, .62, .74, .92)])
    # ---- las balas de los patrones
    for c in ('blue', 'cyan', 'gray', 'green', 'orange', 'purple', 'red', 'yellow'):
        F['ball_' + c] = up(small(32, c)); F['jellybean_' + c] = fit(big(128, c), None, 18)
        if c != 'gray': F['rice_' + c] = up(small(64, c))
        if c not in ('gray', 'orange'): F['arrowhead_' + c] = up(small(16, c))
    for c in ('blue', 'orange', 'purple', 'yellow'): F['orb_' + c] = fit(big(32, c), 24, 24)
    for n, s in (('big', 13), ('medium', 10), ('small', 6)): F['bubble_' + n] = fit(small(176, 'cyan'), s, s)
    F['star_yellow'] = fit(big(0, 'yellow'), 20, None); F['spark'] = glow(3.5, (255, 255, 255), .8); F['traildot'] = glow(9.5, (255, 255, 255), .7)
    F['icecube'] = fit(cut('th06/stg2enm_daiyousei+hadas', 64, 96, 32), None, 22); F['giantsnowflake'] = over(aura(62), up(cut('th07/etama2_balas', 64, 176, 32), 1.2))
    F['sunflower'] = up(cut(E6, 192, 192, 64), .9); F['purpleflower'] = up(paint(cut(E6, 64, 192, 64), lambda h, s, v: s > .05, hue=285), .9)
    F['ovallaser'] = fit(big(128, 'yellow'), 16, 60); F['cannonball'] = fit(small(176, 'gray'), 16, 16); F['feather'] = fit(small(80, 'gray'), None, 20)
    for i, c in enumerate(('red', 'orange', 'yellow', 'green', 'cyan', 'purple')): F[f'chi_{i + 1}'] = up(small(112, c))
    strip('musicnote', [up(cut('th07/stg4enm_hadas+lunasa+merlin+lyrica+lily-white+prismriver-notas', x * 32, 320, 32), .9) for x in range(4)])
    # ---- las piezas de cada jefa (bullets.json)
    J = dict(roja='red', azul='blue', verde='green', amarilla='yellow', blanca='white')
    for n, c in J.items(): strip('kaguya_joya_' + n, [up(small(176, c))] * 5)
    strip('kaguya_bambu', [fit(big(128, 'green'), 10, 32)] * 6)
    strip('cirno_cubito', [turn(fit(cut('th06/stg2enm_daiyousei+hadas', 64, 96, 32), None, 18), 0)] * 6); strip('cirno_copo', [turn(up(cut('th07/etama2_balas', 64, 176, 32), .95), i * 15) for i in range(4)])
    strip('cirno_carambano', [fit(cut('th06/stg2enm_daiyousei+hadas', 96, 96, 32), None, 26)] * 6)
    strip('alice_lanza', [fit(cut(E6, 128, 96, 32), None, 26)] * 6); strip('alice_muneca', [up(cut('th07/stg3enm_hadas+koakuma+patchouli+alice', x * 32, 160, 32), .72) for x in (0, 2)])
    strip('aya_hoja', [turn(up(cut('th11/etama2_balas', 32, 224, 32), .8), i * 45) for i in range(8)]); strip('aya_pluma', [turn(fit(small(80, 'gray'), None, 26), 180)] * 4)
    strip('nitori_burbuja', [fade(fit(big(32, 'cyan'), s, s), .8) for s in (24, 25, 24)]); strip('nitori_gota', [fit(small(128, 'blue'), None, 17)] * 3)
    strip('remilia_murcielago', [fit(cut('th08/stg9enm_rm_remilia', x * 64, 80, 64, 32), 24, None) for x in (0, 2)]); strip('remilia_bala_roja', [up(cut('th11/etama2_balas', x * 32, 144, 32), .95) for x in range(3)])
    spear = over(fade(fit(big(128, 'red'), 16, 64), .7), fit(cut(E6, 32, 96, 32), 12, 60)); strip('remilia_lanza', [spear] * 3)
    strip('sanae_estrella_azul', [turn(up(small(160, 'blue')), i * 18) for i in range(4)]); strip('sanae_estrella_verde', [turn(up(small(160, 'green')), i * 18) for i in range(4)])
    strip('sanae_serpiente', [fit(small(96, 'green'), None, 17)] * 2)
    strip('utsuho_chispa', [up(big(160, 'orange'), k) for k in (.75, .82)]); strip('utsuho_sol', [turn(up(cut(E8, 0, 32, 64)), i * 22.5) for i in range(16)])
    crescent = lambda x: turn(cut('th10/enemy_enemigos', 128 + x * 32, 192, 32, 32), 90)
    strip('youmu_tajo', [fit(crescent(1), 48, 15)] * 9); strip('youmu_fantasma', [fit(cut('th11/enemy2_enemigos', x * 32, 64, 32), 17, None) for x in (0, 3)])
    strip('youmu_petalo', [turn(up(cut('th07/etama2_balas', 96, 176, 32), .5), i * 45) for i in range(8)])
    for n, c in (('cian', 'cyan'), ('rosa', 'pink')): strip('yuyuko_mariposa_' + n, [size(up(big(64, c), .85), 32 * K * .85 * w, 32 * K * .85) for w in (1, .72)])
    strip('yuyuko_hitodama', [fit(cut('th11/enemy2_enemigos', x * 32, 64, 32), 20, None) for x in range(4)]); strip('rin_espiritu', [fit(cut('th11/enemy2_enemigos', x * 32, 0, 32), 17, None) for x in (0, 3)])
    strip('rin_rueda', [turn(fit(cut('th11/stg5enm_orin', 192, 128, 64), 28, None), i * 30) for i in range(12)])
    for n, c in (('amarillo', 'yellow'), ('azul', 'blue'), ('cian', 'cyan'), ('naranja', 'orange'), ('rojo', 'red'), ('verde', 'green'), ('violeta', 'purple')): strip('meiling_chi_' + n, [up(big(160, c), k) for k in (.68, .74, .7)])
    strip('satori_corazon', [turn(fit(cut(E8, 64, 0, 32), s, None), 180) for s in (18, 19)]); strip('satori_tercer_ojo', [fit(cut(E6, 0, 192, 64), 25, 25)] * 3)
    for n, c in (('azul', 'blue'), ('plata', 'gray'), ('rojo', 'red'), ('verde', 'green')): strip('sakuya_cuchillo_' + n, [up(cut(E6, BIG[c] * 32, 96, 32), .95)] * 6)
    strip('suwako_aro', [turn(fit(cut('th11/etama2_balas', 128, 16, 64), 34, 34), i * 22.5) for i in range(4)])
    # ---- lo que lanzan ellas
    amulet = turn(cut('th11/pl00_reimu', 0, 144), -90); strip('reimu_ofuda', [up(amulet)] * 4); strip('reimu_buscador', [turn(up(cut('th11/pl00_reimu', 0, 160)), i * 22.5) for i in range(4)])
    strip('reimu_yin_yang', [turn(up(cut('th11/pl00_reimu', 80, 144)), i * 90) for i in range(4)])
    for n, (x, y) in (('rojo', (128, 16)), ('azul', (192, 16)), ('verde', (64, 80))): strip('reimu_sello_' + n, [turn(up(cut('th11/etama2_balas', x, y, 64)), i * 22.5) for i in range(16)])
    strip('marisa_laser', [size(cut('th11/pl01_marisa', 0, 160, 16), 18, 64)] * 4); strip('marisa_estrella', [turn(up(cut('th11/pl01_marisa', 16, 160)), i * 24) for i in range(3)])
    strip('marisa_orbe', [turn(up(cut('th11/pl01_marisa', 176, 144)), i * 22.5) for i in range(4)])
    # ---- los objetos y el punto de impacto
    I = 'th11/etama2_balas'
    F['item_power'] = up(cut(I, 0, 208)); F['item_point'] = up(cut(I, 16, 208)); F['item_bomb'] = up(cut('th08/etama2_balas', 48, 64)); F['item_life'] = up(cut(I, 96, 208))
    F['item_powermini'] = up(cut(I, 0, 208), .6); F['item_pointmini'] = up(cut(I, 16, 208), .6)
    F['focus_ring'] = up(cut(I, 0, 16, 64)); F['hitbox'] = fit(small(32, 'red'), 10, 10)
    F['shadow'] = shadow(); F['magic_circle'] = up(cut(I, 128, 80, 128), 1.15)
    F.update(danmaku_raymond.frames())  # las balas y el sprite de Raymond (24/12/2026)
    F.update(second_shot())
    return F


def second_shot():
    """El segundo disparo de cada una y su spell card (26/12/2026): las agujas de Reimu y el sello de Evil-Sealing Circle, los misiles de Marisa con su
    humo y su estallido, y las estrellas de Stardust Reverie. Salen iguales en los dos juegos de dibujos: en los de antes no hay nada parecido."""
    F = {}
    def strip(name, frames):
        for i, im in enumerate(frames): F[f'{name}_{i}'] = im
    needle = cut('th10/pl00_reimu', 66, 176, 60, 8); strip('reimu_aguja', [up(needle.rotate(90, expand=True), .8)])
    strip('reimu_yin_yang_b', [turn(up(cut('th11/pl00_reimu', 96, 144)), i * 90) for i in range(4)])
    strip('reimu_circulo', [cut('th07/player00_reimu', 130, 129, 126, 127)])
    rocket = lambda x: up(cut('th11/pl01_marisa', x, 192, 32, 16).rotate(90, expand=True), .9); strip('marisa_misil', [rocket(x) for x in (128, 160)])
    strip('marisa_humo', [up(turn(cut('th11/pl01_marisa', 192, 192), i * 90), .9) for i in range(4)])
    strip('marisa_estallido', [up(cut('th11/pl01_marisa', 128 + i * 32, 224, 32), 1.2) for i in range(4)])
    strip('marisa_orbe_b', [turn(up(cut('th11/pl01_marisa', 160, 144)), i * 22.5) for i in range(4)])
    for i, c in enumerate(('yellow', 'red', 'blue', 'green', 'purple', 'cyan')): F[f'marisa_reverie_{i}'] = up(big(0, c), 1.25)
    return F


def aura(r):
    """El circulo palido de las piezas de hielo, que frena a quien se acerca."""
    n = round(r * 8); im = Image.new('RGBA', (n, n)); ImageDraw.Draw(im).ellipse((4, 4, n - 5, n - 5), fill=(214, 240, 255, 60), outline=(190, 232, 255, 150), width=4); return im.resize((n // 2, n // 2), Image.LANCZOS)


def shadow():
    n = 384; g = Image.new('RGBA', (n, n)); d = ImageDraw.Draw(g); d.ellipse((14, 14, n - 15, n - 15), fill=(150, 50, 230, 255)); g = g.filter(ImageFilter.GaussianBlur(10)); ImageDraw.Draw(g).ellipse((26, 26, n - 27, n - 27), fill=(0, 0, 0, 255)); return g.resize((192, 192), Image.LANCZOS)


def EXTRA_BOSSES(row):
    """Las que no van en filas de cuatro."""
    F = {}
    def put(name, idle, move):
        for i, im in enumerate(idle): F[f'boss_{name}_{i}'] = up(im)
        for i, im in enumerate(move): F[f'bossmove_{name}_{i}'] = up(im)
    c = 'th09/pl05_bs_cirno'; put('cirno', row(c, 0, 64, 64, range(4)), row(c, 128, 64, 64, range(4)))
    m = [cut('th06/stg3enm_meiling+hadas', 0, 208, 48, 48)]; put('meiling', m * 4, [turn(m[0], 8)] * 4)
    d = row('th06/stg2enm_daiyousei+hadas', 208, 48, 48, (0, 1)); put('daiyousei', (d * 4)[:7], d[:1])
    r = 'th06/stg1enm2_rumia'; put('rumia', [cut(r, x * 32, 0, 32, 48) for x in (0, 1, 2, 1)], [cut(r, 32, 48, 32, 48)])
    ye = 'th08/stg9enm_yy_yuyuko'; put('yuyuko', row(ye, 0, 48, 80, (0, 1, 2, 1)), row(ye, 80, 48, 80, (0, 1, 2, 2)))
    k = 'th08/stg7enm2_kaguya'; put('kaguya', row(k, 80, 80, 80, (0, 1, 2, 1)), row(k, 160, 80, 80, (0, 1, 2, 1)))
    u = 'th11/stg6enm_utsuho'; put('utsuho', row(u, 0, 96, 96, (0, 1, 2, 3)), row(u, 96, 96, 96, (0, 1, 2, 3)))
    e = 'th08/stg9enm_rm_remilia'; put('remilia', row(e, 0, 64, 80, (0, 1, 2, 1)), row(e, 0, 64, 80, (2, 2, 1, 2)))
    dark = [paint(cut(r, x * 32, 0, 32, 48), ALL, gray=True, val=.35) for x in (0, 1, 2, 1)]; put('rumiadark', dark, dark[:1])
    lit = [cut(r, x * 32, 0, 32, 48) for x in (3, 4)]; put('rumialantern', lit, lit[:1])
    put('alicedoll', row('th07/stg3enm_hadas+koakuma+patchouli+alice', 160, 32, 32, range(4)), [])
    return F


# ----------------------------------------------------------------------------------------------- efectos
def effects():
    """Los que van aparte de la hoja, tambien al doble: explosion de los enemigos y del canon, carga y golpe de la jefa, Master Spark y la onda."""
    rings = [cut('th11/pl01_marisa', 128 + i * 32, 224, 32) for i in range(4)]
    def save(im, name): im.save(os.path.join(OUT, name + '.png'), optimize=True)
    def boom(name, cell, count, grow, hue=None):
        sheet = Image.new('RGBA', (cell * count, cell))
        for i in range(count):
            t = i / (count - 1); ring = rings[min(3, int(t * 4.5))]; ring = ring if hue is None else paint(ring, ALL, hue=hue, add=.55 * (1 - .3 * t))
            d = cell * (.3 + grow * (1 - (1 - t) ** 2)); im = fade(size(ring, d, d), (1 - t) ** .8 if i else 1)
            for j in range(10):  # chispas que salen del centro
                a = j * 36 + (17 if j % 2 else 0); q = cell * (.08 + (.4 if j % 2 else .32) * t); dot = fade(glow(3.5 if j % 2 else 2.6, (255, 255, 255)), 1 - t * .9)
                if im.width < cell: im = over(im, Image.new('RGBA', (cell, cell)))
                im.alpha_composite(dot, (round(im.width / 2 + math.cos(math.radians(a)) * q - dot.width / 2), round(im.height / 2 + math.sin(math.radians(a)) * q - dot.height / 2)))
            sheet.alpha_composite(im.crop(((im.width - cell) // 2, (im.height - cell) // 2, (im.width + cell) // 2, (im.height + cell) // 2)), (i * cell, 0))
        save(sheet, 'effects/' + name)
    boom('destruction', 160, 8, .62); boom('cannonfire', 160, 8, .62, 24); boom('bosshurt', 96, 7, .6, 285)
    # la jefa se carga: las hojas de arce de Touhou, del borde al centro
    leaf = [cut('th11/etama2_balas', x, 224, 32) for x in (0, 32)]; n, cell = 9, 128; sheet = Image.new('RGBA', (cell * n, cell))
    for i in range(n):
        t = i / (n - 1); im = fade(size(glow(16, (255, 220, 240)), 64 * t + 4, 64 * t + 4), t * .8); im = over(im, Image.new('RGBA', (cell, cell)))
        for j in range(12):
            a = math.radians(j * 30 + t * 110 + (j % 3) * 9); q = (52 - (j % 3) * 7) * (1 - t) ** .8; k = .85 - .4 * t; one = fade(turn(size(leaf[j % 2], 32 * k, 32 * k), j * 47 + t * 300), min(1, t * 3 + .25))
            im.alpha_composite(one, (round(64 + math.cos(a) * q - one.width / 2), round(64 + math.sin(a) * q - one.height / 2)))
        sheet.alpha_composite(im, (i * cell, 0))
    save(sheet, 'effects/bosscharge')
    # Master Spark: nucleo blanco, arcoiris palido a los lados y borde azulado que ondula
    w, h = 188, 576; out = Image.new('RGBA', (w * 2, h)); y, x = np.mgrid[0:h, 0:w].astype(float)
    for f in range(2):
        ph = f * math.pi; half = 74 + 5 * np.sin(y / 21 + ph) + 3 * np.sin(y / 9.5 - ph * 1.7); near = np.clip((h - y) / 34, 0, 1) ** .5; tip = np.clip(y / 26, 0, 1) ** .5; half = half * near * (.55 + .45 * tip)
        u = np.abs(x - w / 2 + .5) / np.maximum(half, 1); hue = np.clip((u - .28) / .6, 0, 1) * 235; sat = np.clip((u - .22) / .45, 0, 1) * .62
        c = rgb(hue, sat, np.ones_like(u)); a = np.clip((1.12 - u) / .3, 0, 1) * 255; streak = 1 + .05 * np.sin(x * .9 + y / 60 + ph); a = np.clip(a * streak, 0, 255)
        out.paste(Image.fromarray(np.dstack([c, a]).astype(np.uint8), 'RGBA'), (f * w, 0))
    save(out, 'masterspark')
    # la onda del grito y del canon (la misma medida de antes: el juego la escala)
    old = 336; g = Image.new('RGBA', (old * 4, old * 4)); d = ImageDraw.Draw(g)
    for i in range(24): d.ellipse((8 + i, 8 + i, old * 4 - 9 - i, old * 4 - 9 - i), outline=(255, 255, 255, round(255 * math.sin(math.pi * (i + 1) / 25))), width=2)
    save(g.resize((old, old), Image.LANCZOS), 'wave')


# ------------------------------------------------------------------------------------------- los de antes
def original():
    """Los dibujos de antes (los de GPT y Tales of Danmaku), tal cual y al doble (cada pixel, 2x2), con los nombres de siempre. Hasta el 26/12/2026 iban en el juego, con un
    ajuste para cambiarlos; el usuario se quedo solo con los de Touhou, y estos se guardan en art/danmaku_original/."""
    to = os.path.join(ROOT, 'art', 'danmaku_original'); os.makedirs(os.path.join(to, 'effects'), exist_ok=True); cells = {}
    double = lambda im: im.resize((im.width * 2, im.height * 2), Image.NEAREST)
    for n, im in read_pixel().items():
        if re.match(r'(lean_)?(reimu|marisa)_(default|kourindou|pc98|blue|green|black|purple)_\d', n):  # su punto de impacto es el (24, 26) de 48x48: con cuatro filas mas, el centro
            pad = Image.new('RGBA', (im.width, im.height + 4)); pad.paste(im, (0, 0)); im = pad
        cells[n] = double(im)
    cells.update(danmaku_raymond.frames())  # Raymond sale igual en los dos juegos de dibujos
    cells.update({n: im for n, im in second_shot().items() if '_b_' not in n})  # el segundo disparo, tambien; los orbes son los suyos
    for n in list(cells):  # con los de antes, los mismos orbes en los dos disparos
        if re.match(r'(reimu_yin_yang|marisa_orbe)_\d$', n): cells[n[:-1] + 'b_' + n[-1]] = cells[n]
    sheet, place = pack(cells); sheet.save(os.path.join(to, 'sprites.png'), optimize=True); write_xml(os.path.join(to, 'sprites.xml'), place)
    for f in glob.glob(os.path.join(PIXEL, 'effects', '*.png')): double(Image.open(f).convert('RGBA')).save(os.path.join(to, 'effects', os.path.basename(f)), optimize=True)
    double(Image.open(os.path.join(PIXEL, 'masterspark.png')).convert('RGBA')).save(os.path.join(to, 'masterspark.png'), optimize=True)
    Image.open(os.path.join(PIXEL, 'wave.png')).save(os.path.join(to, 'wave.png'))
    print('originales:', sheet.size, len(place), 'nombres')


def write_xml(path, place):
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write('<?xml version="1.0" encoding="utf-8"?>\n<TextureAtlas imagePath="sprites.png">\n\t<!-- tools/danmaku_touhou.py: al doble del campo (DmSprite.UNIT) -->\n')
        for n in sorted(place): f.write('\t<SubTexture name="%s" x="%d" y="%d" width="%d" height="%d"/>\n' % ((n,) + place[n]))
        f.write('</TextureAtlas>\n')


# ------------------------------------------------------------------------------------------------- la hoja
def read_pixel():
    im = Image.open(os.path.join(PIXEL, 'sprites.png')).convert('RGBA'); o = {}
    for m in re.finditer(r'<SubTexture name="([^"]+)" x="(\d+)" y="(\d+)" width="(\d+)" height="(\d+)"', open(os.path.join(PIXEL, 'sprites.xml'), encoding='utf-8').read()):
        x, y, w, h = map(int, m.groups()[1:]); o[m[1]] = im.crop((x, y, x + w, y + h))
    return o


def pack(F, width=2048):
    unique = {}; place = {}
    for n in F:
        im = F[n]; key = (im.size, im.tobytes()); unique.setdefault(key, []).append(n)
    items = sorted(unique.items(), key=lambda k: (-k[0][0][1], -k[0][0][0])); x = y = 2; row = 0; spots = []
    for (sz, _), names in items:
        w, h = sz
        if x + w + 2 > width: x = 2; y += row + 2; row = 0
        spots.append((x, y, names)); x += w + 2; row = max(row, h)
    sheet = Image.new('RGBA', (width, y + row + 2))
    for x, y, names in spots:
        im = F[names[0]]; sheet.paste(im, (x, y))
        for n in names: place[n] = (x, y, im.width, im.height)
    return sheet, place


def main():
    old = read_pixel(); new = build(old); left = []; touhou = {re.sub(r'_\d+$', '', k) for k in new if re.search(r'_\d+$', k)}
    for n in list(new):
        if n not in old and not re.match(r'(boss|bossmove)_|mandragora|fairycannon|youmu_petalo|raymond_|reimu_(aguja|circulo|yin_yang_b)|marisa_(misil|humo|estallido|orbe_b|reverie)', n): print('nombre que no existia:', n)
    for n, im in old.items():
        if n in new: continue
        base = re.sub(r'_?\d+$', '', n)
        if n == base and n + '_0' in new: new[n] = new.pop(n + '_0'); continue  # sueltos sin numero
        if base in touhou: continue  # la animacion de Touhou tiene menos fotogramas
        left.append(base); new[n] = smooth2x(im)
    sheet, place = pack(new); sheet.save(os.path.join(OUT, 'sprites.png'), optimize=True)
    write_xml(os.path.join(OUT, 'sprites.xml'), place)
    print(sheet.size, len(place), 'nombres; del pixel art:', ' '.join(sorted(set(left))))
    return new, old


if __name__ == '__main__':
    if 'copiar' in sys.argv: copy_sheets()
    main()
    effects()
    original()
