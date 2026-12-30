"""Los seis iconos de Raymond (29/12/2026), en su version buena: la cabeza que hizo el con Gemini (gemini_cabeza.jpg), limpia y sin ojos,
con las caras que eligio, sacadas con caras.py. El pelo no se toca: la cara se superpone y ya (el, 29/12). La enojada lleva los ojos de la seria.
Las piezas de cada cara bajan y se encogen para caber debajo del flequillo; la forma no cambia.
Uso: python -B art/icons/raymond/montar.py [carpeta de salida] [--solo=cara] [--grandes] [--gruesa]   (unos 15 s)"""
import os, sys, tempfile
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as nd
import caras

HERE = os.path.dirname(os.path.abspath(__file__))
N = 2048  # se monta al doble; las medidas de abajo van en 1024
FILL, SHINE = (0x4d, 0x49, 0x60), (0xaf, 0xaa, 0xc6)
FILL_S, SHINE_S = (0x60, 0x5d, 0x72), (0xc4, 0xc0, 0xd8)  # para 32 px o menos

# Los ojos de todas, a la altura de los de la seria: el centro del izquierdo, en (327, 646), y el del derecho, en (537, 650).
LEFT, RIGHT = 646, 650
# Lo que mide de grueso la linea de los ojos y la de la boca. El eligio esta, la fina (29/12); con --gruesa salen las otras, en anteriores/gruesa/
LINES, THICK = (18, 14), (28, 20)
# cara: [(piezas, centro de origen, centro de destino, escala x, escala y, que es, grosor de origen)]. 'marca': cejas sueltas, arrugas y gotas
FACES = {
    'happy': [((2,), (319, 584.5), (325, LEFT), .79, .79, 'ojo', 31), ((1,), (558, 579.5), (537, RIGHT), .79, .79, 'ojo', 34), (('boca',), (425, 730), (436, 745), .68, .68, 'boca', 17)],
    'angry': [(('ceja2',), (380, 625), (392, 604), .86, .8, 'ojo', 23), (('ceja1',), (447, 625), (470, 606), .70, .8, 'ojo', 23)],  # y los ojos de la seria
    'scared': [((8,), (335, 600.5), (327, LEFT), .75, .75, 'ojo', 18), ((6,), (552, 593.5), (533, RIGHT), .75, .75, 'ojo', 17), ((13, 17), (335, 600.5), (327, LEFT), .75, .75, 'ojera', 13), ((12, 14), (552, 593.5), (533, RIGHT), .75, .75, 'ojera', 13),
               ((5, 3), (345, 455), (307, 454), .80, .74, 'marca', 18),
               ((4, 1), (533, 443), (562, 438), .80, .74, 'marca', 18), ((2,), (703, 497), (712, 545), .80, .80, 'marca', 16), ((7,), (221, 533), (242, 522), .8, .8, 'marca', 10), ((20,), (677, 721), (690, 700), .8, .8, 'marca', 10)],
    'crazy': [((1,), (325, 606), (327, LEFT), .78, .74, 'ojo', 18), ((2,), (540, 600), (535, RIGHT), .74, .74, 'ojo', 17), ((3,), (420, 580), (427, 632), .75, .75, 'marca', 12)],
    'ko': [((1,), (339, 587), (327, LEFT), .74, .74, 'ojo', 30), ((2,), (537, 588), (537, RIGHT), .74, .74, 'ojo', 32), (('boca',), (401, 792), (415, 802), .85, .85, 'nada', 27)],
}
WRINKLES = {'angry': (3, 7), 'scared': (13, 17, 12, 14, 3, 1, 7, 20), 'crazy': (3,)}
BIGGER = {'angry': 1.1, 'happy': 1.12, 'scared': 1.28, 'crazy': 1.3, 'ko': 1.32}  # en pequeno, los ojos mas grandes desde el mismo centro

# en pequeno (32 px o menos): fuera el flequillo y los pliegues del lazo, y la cara a su tamano y en su sitio de siempre
PLAIN = (((152, 597), (190, 490), (236, 404), (676, 408), (694, 597)), ((526, 238), (576, 234), (594, 296), (574, 314), (558, 312)), ((670, 334), (766, 334), (766, 398), (670, 368)))


def mask(*polys):
    m = Image.new('L', (N, N)); d = ImageDraw.Draw(m)
    for q in polys: d.polygon([(x * 2, y * 2) for x, y in q], fill=255)
    return np.asarray(m) > 0


def head():
    """La cabeza en cuatro zonas (0 fuera, 1 color, 2 brillo, 3 linea) y donde estan los dos ojos."""
    im = Image.open(os.path.join(HERE, 'gemini_cabeza.jpg')).convert('RGB').resize((N, N), Image.BICUBIC).filter(ImageFilter.GaussianBlur(1.6))
    a = np.asarray(im).astype('float32')
    out = a[..., 1] - np.maximum(a[..., 0], a[..., 2]) > 70
    l = a[..., 0] * .4 + a[..., 1] * .2 + a[..., 2] * .4
    ink, shine = (l < 40) & ~out, (l > 128) & ~out
    edge = nd.binary_dilation(out, iterations=5) & ~out
    ink |= edge & ((l < 150) | (a[..., 1] > a[..., 0] + 12))
    fill = ~out & ~ink & ~(shine & ~ink)
    solid = nd.binary_opening(fill, iterations=3)
    ink |= fill & ~solid & (l < 92)
    shine |= fill & ~solid & (l >= 92)
    zone = np.zeros(l.shape, 'uint8'); zone[~out] = 1; zone[shine & ~ink] = 2; zone[nd.binary_opening(ink, iterations=1)] = 3
    lab, _ = nd.label(zone == 3)
    eyes = np.isin(lab, [lab[1300, 660], lab[1300, 1080]])
    bald = zone.copy(); bald[nd.binary_dilation(eyes, iterations=4) & (zone != 0)] = 1; bald[(zone == 3) & ~eyes] = 3
    return bald, eyes


def pieces(name, ko):
    """Las piezas sueltas de una cara, a 1024: {numero: (tinta, blanco)}."""
    if name == 'ko':
        k, w = [np.asarray(m.resize((1024, 1024), Image.LANCZOS)).copy() for m in ko[1:]]
    else:
        k, w = [np.asarray(m).copy() for m in caras.gemini(name)[:2]]
    lab, n = nd.label((k > 110) | (w > 110))
    if name == 'ko':  # los numeros de las piezas, por su sitio
        num = {1: lab[587, 339], 2: lab[520, 540]}
    else:
        num = {i: i for i in range(1, n + 1)}
    got = {i: (np.where(nd.binary_dilation(lab == j, iterations=3), k, 0), np.where(lab == j, w, 0)) for i, j in num.items() if (lab == j).sum() > 150}
    if name == 'angry':  # sus cejas, sin el ojo que llevan pegado: una banda que sigue el borde de arriba
        for i, (a, b) in {2: (208, 368), 1: (484, 697)}.items():
            m = got[i][0] > 110; top = np.where(m.any(0), m.argmax(0), 2000)
            band = m & (np.arange(1024)[:, None] < top + 30); band[:, :a] = band[:, b:] = False
            got['ceja%d' % i] = ((nd.gaussian_filter(band.astype('float32'), 2) > .5).astype('uint8') * 255, np.zeros_like(got[i][1]))
    if name in ('happy', 'ko'):  # la boca va pegada a la barbilla: se cierra con su propio contorno
        y, x = np.mgrid[:1024, :1024]
        m = np.where(y > 660, w, 0).astype('uint8')
        if name == 'happy':
            ring = (nd.distance_transform_edt(m <= 110) < 17) | ((k > 110) & (y > 660) & (y < 706) & (x < 425))  # con su comisura
        else:  # una cupula sobre la linea de la barbilla, con el diente abajo
            ring = ((x - 401) / 52) ** 2 + ((y - 792) / 42) ** 2 < 1
        got['boca'] = ((nd.gaussian_filter(ring.astype('float32'), 3) > .5).astype('uint8') * 255, m)
    return got


def move(m, src, dst, sx, sy):
    """Una mascara de 1024, en su sitio nuevo y a 2048, con el borde limpio."""
    im = Image.fromarray(m).transform((N, N), Image.AFFINE, (1 / (sx * 2), 0, src[0] - dst[0] / sx, 0, 1 / (sy * 2), src[1] - dst[1] / sy), Image.BICUBIC)
    return np.asarray(im.filter(ImageFilter.GaussianBlur(3))) > 127


def grow(m, by):
    """Engorda (o adelgaza, en negativo) una mascara tantos pixeles, y la devuelve suave."""
    out = np.zeros(m.shape, 'float32')
    if not m.any(): return out
    y, x = np.nonzero(m.any(1))[0], np.nonzero(m.any(0))[0]
    box = np.s_[max(0, y[0] - 24):y[-1] + 25, max(0, x[0] - 24):x[-1] + 25]  # solo su trozo: diez veces mas rapido
    d = nd.distance_transform_edt(m[box]) - nd.distance_transform_edt(~m[box])
    out[box] = np.clip(d + by + 0.5, 0, 1)
    return out


def face(name, ko, lines, bigger=1., skip=()):
    ink, white = np.zeros((N, N), 'float32'), np.zeros((N, N), 'float32')
    got = pieces(name, ko)
    for ids, src, dst, sx, sy, what, was in FACES[name]:
        if bigger > 1 and what == 'boca': sx, sy = sx * 1.22, sy * 1.22  # en pequeno, la sonrisa mas grande
        now = was * (sx + sy) / 2 * bigger
        want = {'ojo': lines[0], 'boca': lines[1], 'marca': was if lines[0] > 20 else now, 'ojera': was if lines[0] > 20 else now, 'nada': now}[what]
        by = want - now
        if what == 'ojera':  # el ojo engorda hacia fuera: sus arrugas se apartan lo mismo
            out = (lines[0] - 13) / 2 + 1; dst = (dst[0] + out * (-.8 if dst[0] < 430 else .35), dst[1] + out * .75)
        for i in ids:
            if i in skip: continue
            k, w = got[i]
            whole, w = grow(move(np.maximum(k, w), src, dst, sx * bigger, sy * bigger), by), move(w, src, dst, sx * bigger, sy * bigger)
            if w.any():
                w = grow(w, -by if bigger == 1 else 5); white = np.maximum(white, w)
                whole = whole * (1 - w)
            ink = np.maximum(ink, whole)
    return ink * (1 - white), white


def base(job):
    """La cabeza ya pintada, sin cara: color, opacidad y linea. Es la misma para las seis."""
    bald, small = job
    if small: bald = np.where(mask(*PLAIN) & (bald == 3), 1, bald)
    f, s = (FILL_S, SHINE_S) if small else (FILL, SHINE)
    alpha = grow(bald > 0, 6 if small else 0)
    line = grow(bald == 3, 7 if small else 0)
    shine = nd.gaussian_filter((bald == 2).astype('float32'), .8)
    under = nd.gaussian_filter((nd.binary_dilation(bald == 2, iterations=5) & (bald != 1)).astype('float32'), .8)  # que no asome el color entre brillo y linea
    shine = np.maximum(shine, under)[..., None]
    rgb = np.array(f, 'float32') * (1 - shine) + np.array(s, 'float32') * shine
    rgb[bald == 0] = 0
    return rgb, alpha, line


def paint(head, ink, white):
    rgb, alpha, line = head
    rgb = rgb * (1 - white[..., None]) + 255 * white[..., None]
    rgb = rgb * (1 - np.maximum(line, ink)[..., None])
    return Image.fromarray(np.dstack([rgb, alpha * 255]).round().astype('uint8'), 'RGBA').resize((1024, 1024), Image.LANCZOS)


def old_layers():
    """caras.layers() tarda 12 s: se guarda en la carpeta temporal mientras no cambie su imagen."""
    src = os.path.join(HERE, 'original_reimu.png')
    keep = os.path.join(tempfile.gettempdir(), 'raymond_capas_%d.npz' % os.path.getmtime(src))
    if os.path.exists(keep):
        z = np.load(keep)['z']
        return [[Image.fromarray(m) for m in who] for who in z]
    got = caras.layers()
    np.savez_compressed(keep, z=np.array([[np.asarray(m) for m in who] for who in got]))
    return got


def one(job):
    name, small, painted, eyes, old, folder, lines = job
    slim = 0 if small else -(THICK[0] - lines[0]) * .8  # los ojos de la seria, que son una mancha, adelgazan por el borde
    if name == 'neutral': ink, white = grow(eyes, 4 if small else slim), np.zeros((N, N), 'float32')
    elif small: ink, white = face(name, old[1], (42 if name == 'ko' else 34, 24), BIGGER[name], WRINKLES.get(name, ()))
    else: ink, white = face(name, old[1], lines)
    if name == 'angry': ink = np.maximum(ink, grow(eyes, 4 if small else slim))
    im = paint(painted, ink, white)
    end = '_small' if small else ''
    im.save(os.path.join(folder, 'cabezas', name + end + '.png'))
    caras.badge(im, 256 if small else 1024).save(os.path.join(folder, name + end + '.png'))


if __name__ == '__main__':
    from concurrent.futures import ProcessPoolExecutor
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    only = [a[7:] for a in sys.argv if a.startswith('--solo=')]
    lines = THICK if '--gruesa' in sys.argv else LINES
    folder = args[0] if args else os.path.join(HERE, 'anteriores', 'gruesa') if '--gruesa' in sys.argv else HERE
    os.makedirs(os.path.join(folder, 'cabezas'), exist_ok=True)
    with ProcessPoolExecutor(3) as pool:
        wait = pool.submit(old_layers)  # su imagen original: de ahi sale la K.O.
        bald, eyes = head()
        sizes = (False, True) if '--grandes' not in sys.argv else (False,)
        heads = dict(zip(sizes, pool.map(base, [(bald, small) for small in sizes])))
        jobs = [(n, small, heads[small], eyes, wait.result(), folder, lines) for n in ('neutral', *FACES) if not only or n in only for small in sizes]
        list(pool.map(one, jobs))
