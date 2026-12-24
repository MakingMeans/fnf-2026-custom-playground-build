"""Los retratos de dialogo y el arte de carta del danmaku: pasa la entrega del 23/12/2026 a assets/shared/images/danmaku/.

    python -I tools/danmaku_portraits.py [carpeta de la entrega]

No son de GPT: salen de Touhou 12.3, Soku2 y Touhou 13.5 (decision del usuario del 23/12/2026, docs/history/DECISIONS.md; quien los dibujo,
en docs/CREDITS.md). La entrega es local (.claude/prompt-gpt-personajes/entrega-2026-12-23/, fuera de git): lo que vale es lo de assets/.

  portraits/<id>/<cara>.png     de pie, cortados por abajo; miran a la derecha. El juego los coloca por el **centro** y por **abajo**, asi que
                                el sobrante transparente se quita igual por los dos lados y por arriba
  portraits/<id>/<cara>_r.png   solo si va a la derecha (Koishi y Nitori): es el que se voltea
  cutins/<id>.png               el arte de carta: cruza el campo flotando, asi que se funde por donde venga cortado. Sale ya **al tamano al que se ve**
                                (el juego no lo escala): el que tapa SPELL_COVER del campo, sea de medio cuerpo o de cuerpo entero
  portraits/<quien>_<traje>/, cutins/<quien>_<traje>.png   lo mismo de los trajes de color de Reimu y Marisa (Kourindou y PC-98 usan lo de siempre)
"""
import os
import sys

from PIL import Image, ImageChops

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import danmaku_skin  # noqa: E402  la piel de los de Touhou 13.5

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'assets', 'shared', 'images', 'danmaku')
DELIVERY = os.path.join(ROOT, '.claude', 'prompt-gpt-personajes', 'entrega-2026-12-23')
CUT = 30  # pixeles seguidos en el borde para darlo por cortado
FADE = 64
FIELD = 640 * 704  # el campo del danmaku, en pixeles de pantalla
SPELL_COVER = 0.20  # lo que tapa el arte de carta: con esto ocupa a lo ancho lo que los de Touhou 11 a 16 (43-66 % del campo; medido el 23/12/2026)
SPELL_WIDEST = 0.72
SPELL_FADE = 0.16  # del lado que venga cortado, parte del dibujo que se funde; abajo, el doble
FACES = ('neutral', 'happy', 'confident', 'determined', 'angry', 'confused', 'worried', 'surprised', 'defeated')
PLAYERS = ('reimu', 'marisa')  # siempre a la izquierda: sin las _r
SKIP = {('utsuho', 'determined')}  # es un cuadro entero con fondo, no un recorte
# el trozo de la ilustracion grande que sale en la ficha de elegir: x, y, lado


def clean(img):
    """Lo del todo transparente, sin color: el PNG ocupa menos."""
    img = img.convert('RGBA')
    empty = img.getchannel('A').point(lambda a: 255 if a == 0 else 0)
    img.paste((0, 0, 0, 0), (0, 0), empty)
    return img


def trim_centred(img):
    x0, y0, x1, _ = img.getbbox()
    side = min(x0, img.width - x1)
    return img.crop((side, y0, img.width - side, img.height))


def soften(img):
    """El borde derecho del lienzo es el de dentro (los de la derecha van volteados) y no lo tapa nada: si el dibujo viene cortado ahi en seco, se funde."""
    alpha = img.getchannel('A')
    cut = sum(alpha.crop((img.width - 1, 0, img.width, img.height)).histogram()[121:])
    if cut < CUT:
        return img
    ramp = Image.new('L', (FADE, 1))
    for x in range(FADE):
        t = 1 - (x + 1) / FADE
        ramp.putpixel((x, 0), round(255 * t * t * (3 - 2 * t)))
    mask = Image.new('L', img.size, 255)
    mask.paste(ramp.resize((FADE, img.height)), (img.width - FADE, 0))
    img.putalpha(ImageChops.multiply(alpha, mask))
    return img


def melt(img):
    """El arte de carta no se apoya en ningun borde: cada lado por el que venga cortado en seco se funde."""
    alpha = img.getchannel('A')
    w, h = img.size
    edges = {'left': (0, 0, 1, h), 'right': (w - 1, 0, w, h), 'top': (0, 0, w, 1), 'bottom': (0, h - 1, w, h)}
    for side, box in edges.items():
        if sum(alpha.crop(box).histogram()[121:]) < CUT:
            continue
        flat = side in ('left', 'right')
        size = round((w if flat else h) * SPELL_FADE * (2 if side == 'bottom' else 1))
        ramp = Image.new('L', (size, 1))
        for x in range(size):
            t = (x + 0.5) / size
            ramp.putpixel((x, 0), round(255 * t * t * (3 - 2 * t)))
        if side in ('right', 'bottom'):
            ramp = ramp.transpose(Image.FLIP_LEFT_RIGHT)
        ramp = ramp.resize((size, h)) if flat else ramp.transpose(Image.ROTATE_270).resize((w, size))
        mask = Image.new('L', img.size, 255)
        mask.paste(ramp, {'left': (0, 0), 'right': (w - size, 0), 'top': (0, 0), 'bottom': (0, h - size)}[side])
        alpha = ImageChops.multiply(alpha, mask)
    img.putalpha(alpha)
    return img


def fit(img):
    """Todas con la misma presencia: por lo que tapan y no por el alto, que unas son de medio cuerpo y otras de cuerpo entero."""
    seen = sum(v * n for v, n in enumerate(img.getchannel('A').histogram())) / 255
    k = min((FIELD * SPELL_COVER / seen) ** 0.5, 640 * SPELL_WIDEST / img.width)
    return img.convert('RGBa').resize((round(img.width * k), round(img.height * k)), Image.LANCZOS).convert('RGBA')


def save(img, *rel):
    path = os.path.join(OUT, *rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path, optimize=True)
    return os.path.getsize(path)


def main(delivery):
    total = count = 0
    # quien -> (carpeta de las caras, ilustracion grande, arte de carta)
    sets = {who: (os.path.join(delivery, 'expresiones', who), os.path.join(delivery, 'retratos', who + '.png'), os.path.join(delivery, 'spells', who + '.png'))
            for who in os.listdir(os.path.join(delivery, 'expresiones'))}
    for look in os.listdir(os.path.join(delivery, 'trajes')):
        folder = os.path.join(delivery, 'trajes', look)
        sets[look] = (folder, os.path.join(folder, 'retrato.png'), os.path.join(folder, 'spell-card.png'))
    for who, (folder, big, spell) in sorted(sets.items()):
        base = who.split('_')[0]
        for face in FACES:
            for side in ('', '_r'):
                path = os.path.join(folder, face + side + '.png')
                if (who, face) in SKIP or not os.path.exists(path) or (side and base in PLAYERS):
                    continue
                total += save(soften(danmaku_skin.tone(base, trim_centred(clean(Image.open(path))), face)), 'portraits', who, face + side + '.png')
                count += 1
        art = clean(Image.open(spell))
        total += save(clean(fit(melt(danmaku_skin.tone(base, art.crop(art.getbbox()), boxes=danmaku_skin.SPELLS.get(base))))), 'cutins', who + '.png')
        count += 1
    print('%d imagenes, %.1f MB' % (count, total / 1048576))


if __name__ == '__main__':
    main(sys.argv[1] if len(sys.argv) > 1 else DELIVERY)
