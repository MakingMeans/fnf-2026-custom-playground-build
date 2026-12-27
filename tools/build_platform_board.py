"""La tabla de los controles de las plataformas (27/12/2026, idea del usuario): sale del dibujo del vestibulo de «Power Star Archives» (images/hub/floor1/hub.png),
donde lleva unas teclas fijas. Aqui se le quitan y se dejan sus piezas aparte, para que el juego (objects/platform/PlatformBoard.hx) ponga las que tenga el jugador.

    python -I tools/build_platform_board.py

Deja en assets/shared/images/platform/:
- board.png: la tabla sin teclas, a su tamano (240x88: quince casillas por cinco y media).
- board_keys.png: en blanco, las letras pequenas (fila de arriba), las grandes (la de en medio) y las formas (abajo). El orden y los sitios, en PlatformBoard.

Las letras pequenas son las de la tabla; las que no salen en ella, las de 8bit-jve.ttf, que es la misma letra salvo cinco. Las grandes, smwWORLDS.ttf (identicas), y los signos que no tiene, de star-gamble-smw.ttf.
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
from mods_root import mod_dir  # noqa: E402

OUT = os.path.join(ROOT, 'assets', 'shared', 'images', 'platform')
GREEN, INK, WHITE = (40, 96, 72, 255), (11, 27, 20, 255), (255, 255, 255, 255)
ORDER = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789#+-*/.,;'[]=`\\"
SMALL, BIG = 6, 8  # lo que ocupa cada letra en la tira
# donde esta cada letra en la tabla (esquina de la letra, sobre el recorte de 240x88)
SEEN = {}


def recorte():
    im = Image.open(os.path.join(mod_dir('power-star-archives'), 'assets', 'images', 'hub', 'floor1', 'hub.png')).convert('RGBA')
    return im.crop((152, 128, 392, 216))


def lee(im, texto, x, y, hay):
    """Las letras de 3x5 de un letrero, cada cuatro pixeles; `hay` dice que pixel es letra."""
    for i, c in enumerate(texto):
        SEEN.setdefault(c, [(a, b) for b in range(5) for a in range(3) if hay(im.getpixel((x + i * 4 + a, y + b)))])


def letra(tira, fuente, c, x, y, abajo):
    """Una letra de una fuente, apoyada en su renglon."""
    q = Image.new('L', (24, 24))
    d = ImageDraw.Draw(q)
    d.fontmode = '1'
    d.text((4, 4), c, font=fuente, fill=255)
    caja = q.getbbox()
    if not caja:
        return
    # el renglon, por la H: lo que cuelga o va arriba (comas, comillas) se queda en su sitio
    h = Image.new('L', (24, 24))
    e = ImageDraw.Draw(h)
    e.fontmode = '1'
    e.text((4, 4), 'H', font=fuente, fill=255)
    base = h.getbbox()[3] - abajo
    for b in range(24):
        for a in range(caja[0], caja[2]):
            if q.getpixel((a, b)) and 0 <= b - base < abajo + 1:
                tira.putpixel((x + a - caja[0], y + b - base), WHITE)


def main():
    im = recorte()
    lee(im, 'INTERACT', 165, 18, lambda p: sum(p[:3]) < 110)
    lee(im, 'LSHIFT', 129, 54, lambda p: p == GREEN)
    lee(im, 'SPACE', 67, 69, lambda p: p == GREEN)
    lee(im, 'HOLD', 205, 66, lambda p: sum(p[:3]) < 110)
    lee(im, 'CROUCH', 205, 72, lambda p: sum(p[:3]) < 110)

    SEEN['0'], SEEN['5'] = SEEN['O'], SEEN['S']  # las de esa letra, tan pequenas, no se entienden

    tira = Image.new('RGBA', (len(ORDER) * BIG, 32))
    pequena = ImageFont.truetype(os.path.join(ROOT, 'assets', 'fonts', '8bit-jve.ttf'), 8)
    grande = ImageFont.truetype(os.path.join(ROOT, 'assets', 'fonts', 'smwWORLDS.ttf'), 8)
    signos = ImageFont.truetype(os.path.join(ROOT, 'assets', 'fonts', 'star-gamble-smw.ttf'), 8)  # la misma, con los signos que a la otra le faltan
    for i, c in enumerate(ORDER):
        if c in SEEN:
            for a, b in SEEN[c]:
                tira.putpixel((i * SMALL + a, b), WHITE)
        else:
            letra(tira, pequena, c, i * SMALL, 0, 5)
        letra(tira, signos if c in "+*/,;'[]=`\\" else grande, c, i * BIG, 8, 7)

    def forma(caja, x, hay, lleno=False):
        for b in range(caja[1], caja[3]):
            fila = [a for a in range(caja[0], caja[2]) if hay(im.getpixel((a, b)))]
            if lleno and fila:
                fila = range(fila[0], fila[-1] + 1)  # el circulo, sin su letra
            for a in fila:
                tira.putpixel((x + a - caja[0], 20 + b - caja[1]), WHITE)

    blanco = lambda p: p == (248, 248, 248, 255)
    forma((70, 34, 82, 46), 0, blanco, True)
    forma((127, 52, 130, 61), 16, lambda p: p == INK, True)
    forma((151, 52, 154, 61), 24, lambda p: p == INK, True)
    forma((16, 36, 23, 45), 32, blanco)
    forma((41, 36, 48, 45), 44, blanco)
    forma((177, 36, 184, 44), 56, blanco)
    forma((105, 36, 112, 44), 68, blanco)
    tira.save(os.path.join(OUT, 'board_keys.png'))

    # la tabla: fuera las teclas, y las rayas se quedan
    rayas = [x for x in range(8, 201) if blanco(im.getpixel((x, 40))) and blanco(im.getpixel((x, 72)))]
    for y in range(33, 78):
        for x in range(8, 200):
            if x not in rayas:
                im.putpixel((x, y), GREEN)
    # aqui para bajar no basta con agacharse: hay que saltar a la vez
    for y in range(65, 78):
        for x in range(203, 232):
            if im.getpixel((x, y)) != GREEN:
                im.putpixel((x, y), GREEN)
    for n, texto in enumerate(('CROUCH', '+JUMP')):
        x = 205
        for c in texto:
            i = ORDER.index(c)
            tinta = [(a, b) for b in range(5) for a in range(SMALL) if tira.getpixel((i * SMALL + a, b))[3]]
            for a, b in tinta:
                im.putpixel((x + a, 66 + n * 6 + b), (0, 0, 0, 255))
            x += max(a for a, _ in tinta) + 2
    im.save(os.path.join(OUT, 'board.png'))
    print('rayas en', rayas, '- letras de la tabla:', ''.join(sorted(SEEN)))


if __name__ == '__main__':
    main()
