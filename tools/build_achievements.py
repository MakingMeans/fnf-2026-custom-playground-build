"""Dibujos de los logros nuevos, en pixel art (version 2 de la maqueta 07e, elegida por el usuario el 20/12/2026).

Cada logro es un cuadro de 30x30 pixeles de pixel art ampliado a 150x150 (x5): marco negro con una banda del color de su grupo con
relieve, fondo tramado (Bayer 4x4) de ese color y, encima, un dibujo del propio juego ampliado por un entero. Las reglas para
disenar los que falten estan en docs/specs/achievement-art.md: seguirlas para que todos se vean iguales.

uso: python -I tools/build_achievements.py [--out DIR]   (por defecto, assets/shared/images/achievements)"""
import math
import os
import sys
import xml.etree.ElementTree as ET

from PIL import Image, ImageDraw

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IMG = os.path.join(REPO, 'assets', 'shared', 'images')
OUT = os.path.join(IMG, 'achievements')

S = 150        # lado del logro en el juego
P = 30         # lado del cuadro de pixel art (se amplia x5)
NEGRO = (0, 0, 0)
BLANCO = (255, 255, 255)
# el color de cada grupo: el mapa (sus mundos), el danmaku, explorar y morir. Un grupo nuevo, un color nuevo
GRUPO = {'mapa': (255, 204, 0), 'danmaku': (70, 150, 255), 'explorar': (70, 200, 80), 'morir': (232, 60, 60)}
# la chapa W<n> de los logros de un mundo, con el color del mundo (los demas, al disenarlos)
MUNDO = {1: (72, 186, 60), 2: (226, 84, 34)}
TACHA = (232, 40, 50)

# la letra de 3x5 (y la W y el % de 5 de ancho)
F35 = {'0': '111101101101111', '1': '010110010010111', '2': '111001111100111', '3': '111001111001111', '4': '101101111001001',
       '5': '111100111001111', '6': '111100111101111', '7': '111001001010010', '8': '111101111101111', '9': '111101111001111'}
ANCHAS = {'W': ['10001', '10001', '10101', '10101', '01010'], '%': ['11001', '11010', '00100', '01011', '10011']}
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def mezcla(a, b, t):
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


# ---------------------------------------------------------------------------------------------- los dibujos del juego
def atlas(ruta, prefijo, n=0):
    """El fotograma n de un atlas de Sparrow de images/ cuyo nombre empieza por `prefijo`, recortado a lo que se ve."""
    png = Image.open(os.path.join(IMG, ruta + '.png')).convert('RGBA')
    sub = [s for s in ET.parse(os.path.join(IMG, ruta + '.xml')).getroot() if s.get('name', '').startswith(prefijo)][n]
    x, y, w, h = (int(sub.get(k)) for k in ('x', 'y', 'width', 'height'))
    im = png.crop((x, y, x + w, y + h))
    return im.crop(im.getbbox())


def imagen(ruta):
    im = Image.open(os.path.join(IMG, ruta)).convert('RGBA')
    return im.crop(im.getbbox())


def bf_muerto():
    """BF del mapa, un poco azulado, con la aureola de su muerte encima."""
    bf = atlas('overworld/overworld_bf', 'overworld bf walk down')
    muerto = atlas('overworld/dead_overworld_bf', 'overworld bf DEAD')
    aureola = muerto.crop((0, 0, muerto.width, 6))
    aureola = aureola.crop(aureola.getbbox())
    azul = Image.blend(bf, Image.new('RGBA', bf.size, (150, 150, 200, 255)), .35)
    azul.putalpha(bf.getchannel('A'))
    out = Image.new('RGBA', (max(azul.width, aureola.width), azul.height + aureola.height + 1))
    out.alpha_composite(aureola, ((out.width - aureola.width) // 2, 0))
    out.alpha_composite(azul, ((out.width - azul.width) // 2, aureola.height + 1))
    return out


# ---------------------------------------------------------------------------------------------- el pixel art
def letra(c):
    if c in ANCHAS: return ANCHAS[c]
    b = F35[c]
    return [b[i:i + 3] for i in range(0, 15, 3)]


def texto(img, x, y, t, color=BLANCO, borde=NEGRO):
    """Texto en la letra de 3x5, con un pixel de borde negro (borde=None, sin el)."""
    puntos, cx = [], x
    for c in t:
        g = letra(c)
        puntos += [(cx + i, y + j) for j, fila in enumerate(g) for i, v in enumerate(fila) if v == '1']
        cx += len(g[0]) + 1
    if borde:
        for px, py in puntos:
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    if 0 <= px + dx < img.width and 0 <= py + dy < img.height: img.putpixel((px + dx, py + dy), borde + (255,))
    for px, py in puntos:
        img.putpixel((px, py), color + (255,))
    return cx - x - 1


def ancho(t):
    return sum(len(letra(c)[0]) + 1 for c in t) - 1


def tramado(w, h, f):
    """f(x, y) -> (color_a, color_b, t): con el tramado de Bayer, b donde t es alto y a donde es bajo."""
    im = Image.new('RGBA', (w, h))
    px = im.load()
    for y in range(h):
        for x in range(w):
            a, b, t = f(x, y)
            px[x, y] = (b if t * 16 > BAYER[y % 4][x % 4] + .5 else a) + (255,)
    return im


def fondo(grupo):
    """El fondo (22x22): un degradado radial tramado de tres tonos oscuros del color del grupo, y el adorno del grupo."""
    color = GRUPO[grupo]
    c0, c1, c2 = mezcla(color, NEGRO, .55), mezcla(color, NEGRO, .78), (8, 8, 12)
    lado, r = 22, 22 * .7

    def f(x, y):
        t = min(1, math.hypot(x - lado / 2, y - lado / 2) / r) * 2
        return (c1, c0, 1 - t) if t < 1 else (c2, c1, 2 - t)
    bg = tramado(lado, lado, f)
    if grupo == 'danmaku':  # balas tenues
        for p in ((3, 4), (17, 3), (5, 16), (18, 17), (11, 2), (2, 10), (19, 10)):
            bg.putpixel(p, mezcla(color, BLANCO, .3) + (255,))
    if grupo == 'explorar':  # un damero tenue de 4x4
        px = bg.load()
        for y in range(lado):
            for x in range(lado):
                if (x // 4 + y // 4) % 2 and px[x, y][:3] != c2: px[x, y] = mezcla(px[x, y][:3], NEGRO, .3) + (255,)
    return bg


def marco(grupo):
    """El cuadro de 30x30: negro, banda del color del grupo con luz arriba y a la izquierda y sombra abajo y a la derecha, negro y el fondo."""
    color = GRUPO[grupo]
    im = Image.new('RGBA', (P, P), NEGRO + (255,))
    d = ImageDraw.Draw(im)
    luz, sombra = mezcla(color, BLANCO, .45), mezcla(color, NEGRO, .4)
    d.rectangle((1, 1, P - 2, P - 2), fill=color)
    d.line((1, 1, P - 2, 1), fill=luz)
    d.line((1, 1, 1, P - 2), fill=luz)
    d.line((1, P - 2, P - 2, P - 2), fill=sombra)
    d.line((P - 2, 1, P - 2, P - 2), fill=sombra)
    d.rectangle((3, 3, P - 4, P - 4), fill=NEGRO)
    im.alpha_composite(fondo(grupo), (4, 4))
    return im


def chapa(im, mundo):
    """W<n> arriba a la izquierda, en blanco sobre el color del mundo."""
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, 12, 8), fill=NEGRO)
    d.rectangle((1, 1, 11, 7), fill=MUNDO[mundo])
    texto(im, 2, 2, 'W', borde=None)
    texto(im, 8, 2, str(mundo), borde=None)


def logro(grupo, dibujo, alto, dy=0, mundo=None, numero=None, tachado=False, abajo=None):
    """El logro: el cuadro de pixel art a x5 y, encima, el dibujo del juego ampliado por un entero (el mayor que no pase de `alto`)."""
    peq = marco(grupo)
    if mundo: chapa(peq, mundo)
    im = peq.resize((S, S), Image.NEAREST)
    k = max(1, alto // dibujo.height)
    dibujo = dibujo.resize((dibujo.width * k, dibujo.height * k), Image.NEAREST)
    im.alpha_composite(dibujo, ((S - dibujo.width) // 2, (S - dibujo.height) // 2 + dy))
    capa = Image.new('RGBA', (P, P))
    if tachado:
        d = ImageDraw.Draw(capa)
        d.line((6, 23, 23, 6), fill=NEGRO, width=4)
        d.line((6, 23, 23, 6), fill=TACHA, width=2)
    if numero:  # abajo a la derecha
        texto(capa, 26 - ancho(numero), 20, numero)
    if abajo:  # abajo, centrado
        texto(capa, (P - ancho(abajo) + 1) // 2, 20, abajo)
    im.alpha_composite(capa.resize((S, S), Image.NEAREST))
    return im


# los logros nuevos, por su id de backend/Achievements.hx
def logros():
    bf = bf_muerto()
    return {
        'warp_zone': logro('explorar', atlas('overworld/nodes/smw_star', ''), 90),
        'first_switch': logro('explorar', atlas('overworld/nodes/smw_switch', ''), 90),
        'first_item': logro('explorar', atlas('items/items', 'one_up'), 90),
        'first_secret': logro('explorar', imagen('items/secret_path.png'), 90),
        'death_1': logro('morir', bf, 100, numero='1'),
        'death_10': logro('morir', bf, 100, numero='10'),
        'death_50': logro('morir', bf, 100, numero='50'),
        'death_67': logro('morir', bf, 100, numero='67'),
        'world1_castle': logro('mapa', atlas('overworld/nodes/smw_castle', ''), 100, mundo=1),
        'world1_complete': logro('mapa', atlas('items/stars', 'menu_full'), 80, -10, mundo=1, abajo='100%'),
        'world1_nohit': logro('danmaku', atlas('danmaku/sprites', 'reimu_default_'), 100, mundo=1),
        'world1_nobomb': logro('danmaku', atlas('danmaku/sprites', 'item_bomb'), 80, mundo=1, tachado=True),
    }


def main():
    out = OUT
    if '--out' in sys.argv: out = sys.argv[sys.argv.index('--out') + 1]
    os.makedirs(out, exist_ok=True)
    for name, im in logros().items():
        im.save(os.path.join(out, name + '.png'), optimize=True)
        print('hecho', name)


if __name__ == '__main__':
    main()
