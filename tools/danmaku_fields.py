"""Los fondos de los danmakus, cada uno como la fase de su personaje en Touhou (el usuario, 28/12/2026).

    python -I tools/danmaku_fields.py [carpeta de texturas] [--solo castle5,castle6] [--salida carpeta]

Sale de las texturas de Touhou 6 a 16 que dejo el usuario (Downloads/fondos-touhou-danmaku, solo lectura): aqui se colocan como en cada fase, no son capturas.
Escribe assets/shared/images/danmaku/fields/castleN.png: 320 px de ancho, sin costura de arriba abajo y oscuros (luminancia media de 25 a 38, sin brillos que
tapen las balas). Los que no estan aqui (4 Rin, 9 Aya y 13 Utsuho) ya eran los de su fase: docs/PLAN_ARTE_GPT.md, seccion 4. Los de las cartas no se tocan.
"""
import glob, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
W, H = 320, 640
SRC = os.path.join(os.path.expanduser('~'), 'Downloads', 'fondos-touhou-danmaku')


def tex(ref, box=None):
    game, name = ref.split('/')
    found = glob.glob(os.path.join(SRC, game + '*', 'fases', name + '.png'))
    if not found: raise SystemExit('No esta la textura ' + ref)
    im = Image.open(found[0]).convert('RGBA')
    return im.crop(box) if box else im


def size(im, w, h): return im.resize((round(w), round(h)), Image.LANCZOS)


def tiled(im, w=W, h=H):
    out = Image.new('RGBA', (w, h))
    for y in range(0, h, im.height):
        for x in range(0, w, im.width): out.alpha_composite(im, (x, y)) if x + im.width <= w and y + im.height <= h else out.paste(im, (x, y))
    return out


def seamless(im, band=96):
    """Quita la costura de arriba abajo: el final se funde con lo que va antes del principio."""
    a = np.asarray(im).astype(float); h = a.shape[0] - band
    k = np.linspace(0, 1, band)[:, None, None]
    out = a[:h].copy(); out[:band] = a[:band] * k + a[h:h + band] * (1 - k)
    return Image.fromarray(out.astype(np.uint8), 'RGBA')


def faded(im, k):
    a = np.asarray(im).copy(); a[..., 3] = (a[..., 3] * k).astype(np.uint8)
    return Image.fromarray(a, 'RGBA')


def tint(im, rgb):
    a = np.asarray(im).astype(float); a[..., :3] = np.clip(a[..., :3] * np.array(rgb), 0, 255)
    return Image.fromarray(a.astype(np.uint8), 'RGBA')


def put(base, im, x, y):
    """Pega dando la vuelta por arriba y por abajo, para que no haya corte al repetirse."""
    x, y = round(x), round(y)
    for dy in (-base.height, 0, base.height):
        layer = Image.new('RGBA', base.size); layer.paste(im, (x, y + dy)); base.alpha_composite(layer)


def color(c, h=H): return Image.new('RGBA', (W, h), c)


def suwako():  # MoF Extra: las tablas con hiedra del templo Moriya
    a = size(tex('TH10/stg7bg'), W, W); b = color('#04070c')
    put(b, a, 0, 0); put(b, a.transpose(Image.FLIP_TOP_BOTTOM), 0, W)
    return b


def satori():  # SA 4: el damero del Palacio de la Tierra y sus vidrieras
    b = color('#050102'); plain = size(tex('TH11/stage04a'), W, W); glass = size(tex('TH11/stage04b'), W, W)
    put(b, plain, 0, 0); put(b, plain, 0, W); put(b, tint(glass, (0.6, 0.6, 0.6)), 0, 0)
    return b


def cirno():  # EoSD 2: el lago de la niebla
    a = size(tex('TH06/stg2bg'), W, W + 60); a = seamless(a, 60)
    b = color('#02040c'); a = tint(a, (0.42, 0.62, 1.05)); put(b, a, 0, 0); put(b, a, 0, W)
    mist = size(tex('TH06/stg2bg'), W * 2, W * 2).filter(ImageFilter.GaussianBlur(26)).crop((60, 0, 60 + W, H)); put(b, faded(mist, 0.14), 0, 0)
    return b


def sakuya():  # EoSD 5: el pasillo de la mansion, con su alfombra y la luz de las ventanas
    atlas = tex('TH06/stg5bg'); carpet = atlas.crop((16, 17, 81, 48)).convert('RGB').convert('RGBA')
    light, trim = atlas.crop((96, 10, 158, 56)), atlas.crop((164, 8, 238, 52))
    b = color('#1d0f14'); d = ImageDraw.Draw(b)
    for y in range(0, H, 40):                       # las losas del suelo
        for x in range(0, W, 40):
            if (x + y) // 40 % 2: d.rectangle((x, y, x + 39, y + 39), fill='#12080d')
    strip = size(carpet, 132, 64)
    for y in range(0, H, 64): b.paste(strip if y // 64 % 2 else strip.transpose(Image.FLIP_TOP_BOTTOM), (94, y))
    d = ImageDraw.Draw(b)
    for x in (92, 226): d.rectangle((x, 0, x + 2, H), fill='#c89a48')
    small = size(trim, 40, 24).rotate(90, expand=True)
    for y in range(0, H, 80):
        put(b, faded(small, 0.75), 97, y + 20); put(b, faded(small.transpose(Image.FLIP_LEFT_RIGHT), 0.75), 199, y + 20)
    lit = faded(size(light, 118, 92), 0.42)
    for y in range(0, H, 160): put(b, lit, -14, y + 30); put(b, lit.transpose(Image.FLIP_LEFT_RIGHT), 216, y + 30)
    return b


def youmu():  # PCB 5: la escalera de Hakugyokurou, con los arbustos y las nubes de petalos
    stone = size(tex('TH07/stg5bg', (0, 256, 256, 512)), W, W); b = color('#000000'); put(b, stone, 0, 0); put(b, stone.transpose(Image.FLIP_TOP_BOTTOM), 0, W)
    b = tint(b, (0.62, 0.62, 0.72)); steps = Image.new('RGBA', (W, H)); d = ImageDraw.Draw(steps)
    for y in range(0, H, 32):
        d.rectangle((52, y, W - 53, y + 2), fill=(255, 255, 255, 70)); d.rectangle((52, y + 3, W - 53, y + 12), fill=(0, 0, 0, 110))
    d.rectangle((0, 0, 51, H), fill=(6, 14, 10, 190)); d.rectangle((W - 52, 0, W, H), fill=(6, 14, 10, 190))
    b.alpha_composite(steps)
    one, two = tex('TH07/stg5bg', (262, 16, 370, 126)), tex('TH07/stg5bg', (396, 6, 504, 126))
    for i, y in enumerate(range(0, H, 80)):
        put(b, one if i % 2 else two, -34, y); put(b, two if i % 2 else one, W - 74, y + 40)
    cloud = tex('TH07/stg5bg', (268, 270, 508, 400)); low = tex('TH07/stg5bg', (268, 410, 508, 512))
    put(b, faded(cloud, 0.5), 10, 90); put(b, faded(low, 0.5), 70, 400)
    return b


def alice():  # PCB 3: el cielo de noche sobre las nubes, con hojas (la luna no: el campo baja y pasaria una y otra vez)
    sky = seamless(size(tex('TH07/stg3bg', (0, 0, 256, 512)), W, H + 120), 120); b = color('#020608'); put(b, sky, 0, 0)
    leaves = size(tex('TH07/stg3bg', (256, 256, 512, 512)), W, W)
    put(b, faded(leaves, 0.55), 0, 0); put(b, faded(leaves.transpose(Image.FLIP_LEFT_RIGHT), 0.55), 0, W)
    return b


def nitori():  # MoF 3: el barranco de Genbu: el rio entre los arces y la roca
    water = size(tex('TH10/stg3bg2'), 160, 160); b = tint(tiled(water), (0.55, 0.85, 0.95))
    bank = size(tex('TH10/stg3bg'), 400, 400); left, right = bank.crop((0, 0, 205, 400)), bank.crop((205, 0, 400, 400))
    left, right = [seamless(i, 80) for i in (left, right)]
    for y in (0, 320): put(b, tint(left, (0.8, 0.8, 0.8)), -82, y); put(b, tint(right, (0.55, 0.55, 0.6)), W - 118, y)
    return b


def sanae():  # MoF 5: el camino de piedra del templo, de noche
    a = size(tex('TH10/stg5bg2'), 160, 320); b = color('#01040a')
    for y in (0, 320): put(b, a, 0, y); put(b, a.transpose(Image.FLIP_LEFT_RIGHT), 160, y)
    return b


def yuyuko():  # PCB 6: los cerezos de Hakugyokurou a los lados y la luz al fondo
    glow = size(tex('TH07/stg6bg', (0, 256, 256, 512)), W, W); b = tint(tiled(glow), (0.7, 0.55, 1.1))
    trees = tex('TH07/stg6bg', (0, 0, 512, 256)); left, right = trees.crop((0, 0, 256, 256)), trees.crop((256, 0, 512, 256))
    for i in (0, 1):
        y = i * 320
        l, r = [seamless(size(t, 300, 380), 60) for t in (left, right)]
        put(b, tint(l, (0.85, 0.72, 0.85)), -190, y); put(b, tint(r, (0.85, 0.72, 0.85)), W - 110, y)
    return b


def kaguya():  # IN 6B: el pasillo de Eientei, con sus puertas pintadas y la niebla violeta
    fog = size(tex('TH08/stg6bg', (256, 0, 512, 256)), W, W); b = color('#07040f'); put(b, fog, 0, 0); put(b, fog, 0, W)
    door = tex('TH08/stg6bg', (0, 0, 256, 256)); stars = np.random.default_rng(6)
    d = ImageDraw.Draw(b)
    for x, y, s in zip(stars.integers(96, W - 96, 70), stars.integers(0, H, 70), stars.integers(60, 200, 70)): d.point((int(x), int(y)), fill=(int(s), int(s), 255, 255))
    panel = size(door.crop((8, 0, 232, 256)), 150, 160)
    for y in range(0, H, 160): put(b, panel, -62, y); put(b, panel.transpose(Image.FLIP_LEFT_RIGHT), W - 88, y)
    return b


def remilia():  # EoSD 6: el damasco azul de la mansion, con el resplandor de la luna roja (la luna entera va en sus cartas)
    cell = size(tex('TH06/stg6bg', (0, 0, 128, 128)), 160, 160); b = Image.alpha_composite(color('#04020a'), tint(tiled(cell), (1, 1, 0.72)))
    glow = Image.new('RGBA', (W, H)); d = ImageDraw.Draw(glow)
    for y in (0, 320, 640): d.ellipse((40, y - 110, W - 40, y + 110), fill=(120, 8, 16, 95))
    b.alpha_composite(glow.filter(ImageFilter.GaussianBlur(44)))
    return b


# (como se hace, luminancia media, tope de brillo)
FIELDS = {'castle1': (suwako, 30, 110), 'castle2': (satori, 26, 100), 'castle3': (cirno, 34, 105), 'castle5': (sakuya, 27, 100), 'castle6': (youmu, 32, 100),
          'castle7': (alice, 27, 95), 'castle8': (nitori, 34, 105), 'castle10': (sanae, 27, 95), 'castle11': (yuyuko, 33, 95), 'castle12': (kaguya, 24, 70),
          'castle14': (remilia, 24, 95)}


CHANNEL = 118


def lum(a): return a[..., :3] @ np.array([.3, .59, .11])


def dark(im, mean, top):
    a = np.asarray(im.convert('RGB')).astype(float); a *= min(3.2, mean / max(lum(a).mean(), 1e-3))
    # los brillos se comprimen por encima de la mitad del tope, sin cambiar el tono: asi no tapan las balas ni quedan planos
    l = lum(a); knee = top * 0.5; over = l > knee
    want = np.where(over, knee + (top - knee) * (1 - np.exp(-(l - knee) / (top - knee))), l)
    a = a * (want / np.maximum(l, 1e-3))[..., None]
    # un azul o un rojo puros tienen poca luminancia y saltan a la vista igual: ningun canal pasa de `CHANNEL`
    m = a.max(axis=2); knee = CHANNEL * 0.55
    soft = np.where(m > knee, knee + (CHANNEL - knee) * (1 - np.exp(-(m - knee) / (CHANNEL - knee))), m)
    return Image.fromarray(np.clip(a * (soft / np.maximum(m, 1e-3))[..., None], 0, 255).astype(np.uint8), 'RGB')


if __name__ == '__main__':
    args = sys.argv[1:]; only = None; out = os.path.join(ROOT, 'assets', 'shared', 'images', 'danmaku', 'fields')
    if '--solo' in args: i = args.index('--solo'); only = args[i + 1].split(','); del args[i:i + 2]
    if '--salida' in args: i = args.index('--salida'); out = args[i + 1]; del args[i:i + 2]
    if args: SRC = args[0]
    os.makedirs(out, exist_ok=True)
    for name, (make, mean, top) in FIELDS.items():
        if only and name not in only: continue
        im = dark(make(), mean, top); im.save(os.path.join(out, name + '.png'), optimize=True); a = lum(np.asarray(im).astype(float))
        print('%-9s %dx%d luz %.0f (max %.0f)' % (name, im.width, im.height, a.mean(), a.max()))
