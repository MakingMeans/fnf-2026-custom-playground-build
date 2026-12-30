"""Dibujos de los logros nuevos, en pixel art (version 2 de la maqueta 07e, elegida por el usuario el 20/12/2026).

Cada logro es un cuadro de 30x30 pixeles de pixel art ampliado a 150x150 (x5): marco negro con una banda del color de su grupo con
relieve, fondo tramado (Bayer 4x4) de ese color y, encima, un dibujo del propio juego ampliado por un entero. Las reglas para
disenar los que falten estan en docs/specs/achievement-art.md: seguirlas para que todos se vean iguales.

uso: python -I tools/build_achievements.py [--out DIR] [--comprobar]   (por defecto, assets/shared/images/achievements)"""
import math
import os
import re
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
# el color de cada grupo: el mapa (sus mundos), el danmaku, explorar, morir, las canciones (los de Psych, 21/12/2026) y los ocultos de
# Psych. Un grupo nuevo, un color nuevo
GRUPO = {'mapa': (255, 204, 0), 'danmaku': (70, 150, 255), 'explorar': (70, 200, 80), 'morir': (232, 60, 60),
         'canciones': (168, 96, 255), 'oculto': (40, 196, 196), 'starpower': (255, 110, 180)}
# las flechas de pixel del juego (pixelUI/noteSkins/NOTE_assets: mascara RGB) se pintan como en el juego, con ClientPrefs.arrowRGBPixel
FLECHA = [((0xE2, 0x76, 0xFF), (0xFF, 0xF9, 0xFF), (0x60, 0x00, 0x8D)), ((0x3D, 0xCA, 0xFF), (0xF4, 0xFF, 0xFF), (0x00, 0x30, 0x60)),
          ((0x71, 0xE3, 0x00), (0xF6, 0xFF, 0xE6), (0x00, 0x31, 0x00)), ((0xFF, 0x88, 0x4E), (0xFF, 0xFA, 0xF5), (0x6C, 0x00, 0x00))]
# la chapa W<n> de los logros de un mundo, con el color del mundo (los demas, al disenarlos)
MUNDO = {1: (72, 186, 60), 2: (226, 84, 34), 3: (88, 120, 210), 4: (196, 40, 48), 5: (128, 136, 152), 6: (150, 158, 40), 7: (62, 60, 128), 8: (24, 176, 164), 9: (64, 140, 208), 10: (46, 104, 116), 11: (122, 176, 224), 12: (92, 60, 176),
         13: (176, 52, 20), 14: (96, 16, 44), '1x': (232, 130, 60), '2x': (170, 30, 60), 'l': (120, 96, 140), '3x': (110, 190, 214)}
TACHA = (232, 40, 50)

# la letra de 3x5 (y la W y el % de 5 de ancho)
F35 = {'0': '111101101101111', '1': '010110010010111', '2': '111001111100111', '3': '111001111001111', '4': '101101111001001',
       '5': '111100111001111', '6': '111100111101111', '7': '111001001010010', '8': '111101111101111', '9': '111101111001111', 'x': '101101010101101', 'l': '100100100100111', 'K': '101101110101101'}
ANCHAS = {'W': ['10001', '10001', '10101', '10101', '01010'], '%': ['11001', '11010', '00100', '01011', '10011']}
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def mezcla(a, b, t):
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


# ---------------------------------------------------------------------------------------------- los dibujos del juego


def lapiz():
    """Un lapiz de 14x14 en diagonal, con la punta abajo a la izquierda (nuestro)."""
    im = Image.new('RGBA', (14, 14))
    colores = [(255, 214, 64), (244, 164, 36), (196, 116, 20)]
    for i in range(14):
        for j, dentro in ((-2, NEGRO), (-1, colores[0]), (0, colores[1]), (1, colores[2]), (2, NEGRO)):
            x, y = i + (j + 1) // 2, 13 - i + j // 2
            if not (0 <= x < 14 and 0 <= y < 14): continue
            c = dentro
            if i < 2: c = (40, 40, 52) if abs(j) < 2 else NEGRO
            elif i < 4 and dentro != NEGRO: c = (250, 220, 176)
            elif i > 11 and dentro != NEGRO: c = (240, 110, 140)
            elif i == 11 and dentro != NEGRO: c = (190, 196, 210)
            im.putpixel((x, y), c + (255,))
    return im


def raymond():
    """La Raymond de los niveles de plataformas (estilo SMW), de frente."""
    return recorte(imagen('platform/raymond.png').crop((84, 0, 102, 30)))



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


def recorte(im):
    return im.crop(im.getbbox())


def flecha(columna, fila=1):
    """La flecha de pixel del juego (17x17): fila 0, la gris de la linea de notas; fila 1, la nota, pintada como RGBPalette.hx."""
    hoja = Image.open(os.path.join(IMG, 'pixelUI', 'noteSkins', 'NOTE_assets.png')).convert('RGBA')
    im = hoja.crop((columna * 17, fila * 17, columna * 17 + 17, fila * 17 + 17))
    if fila == 1:
        r_, g_, b_ = FLECHA[columna]
        px = im.load()
        for y in range(im.height):
            for x in range(im.width):
                r, g, b, a = px[x, y]
                if a: px[x, y] = tuple(min(255, round((r * r_[i] + g * g_[i] + b * b_[i]) / 255)) for i in range(3)) + (a,)
    return im.crop(im.getbbox())


def smw(nombre):
    """Un recorte de la hoja de SMW que dio el usuario (art/overworld_source/sprites/smw_objects)."""
    im = Image.open(os.path.join(REPO, 'art', 'overworld_source', 'sprites', 'smw_objects', nombre + '.png')).convert('RGBA')
    return im.crop(im.getbbox())


def juntas(*dibujos, sep=2):
    """Varios dibujos uno al lado del otro, centrados en alto."""
    out = Image.new('RGBA', (sum(d.width for d in dibujos) + sep * (len(dibujos) - 1), max(d.height for d in dibujos)))
    x = 0
    for d in dibujos:
        out.alpha_composite(d, (x, (out.height - d.height) // 2))
        x += d.width + sep
    return out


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
    if grupo == 'canciones':  # un pentagrama tenue: cinco lineas
        px = bg.load()
        for y in (5, 8, 11, 14, 17):
            for x in range(1, lado - 1):
                if px[x, y][:3] != c2: px[x, y] = mezcla(px[x, y][:3], BLANCO, .12) + (255,)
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
    w = 7 + ancho(str(mundo))  # con dos cifras, mas ancha
    d.rectangle((0, 0, w + 2, 8), fill=NEGRO)
    d.rectangle((1, 1, w + 1, 7), fill=MUNDO[mundo])
    texto(im, 2, 2, 'W', borde=None)
    texto(im, 8, 2, str(mundo), borde=None)


def logro(grupo, dibujo, alto, dy=0, mundo=None, numero=None, tachado=False, abajo=None):
    """El logro: el cuadro de pixel art a x5 y, encima, el dibujo del juego ampliado por un entero (el mayor que no pase de `alto`)."""
    peq = marco(grupo)
    im = peq.resize((S, S), Image.NEAREST)
    k = max(1, alto // dibujo.height)
    dibujo = dibujo.resize((dibujo.width * k, dibujo.height * k), Image.NEAREST)
    im.alpha_composite(dibujo, ((S - dibujo.width) // 2, (S - dibujo.height) // 2 + dy))
    capa = Image.new('RGBA', (P, P))
    if mundo: chapa(capa, mundo)  # encima del dibujo: con dos cifras lo pisa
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


def atlas_corazon():
    return recorte(imagen('cards/heart.png'))


def cartas():
    """Tres cartas de hechizo en abanico, la de delante con su estrella (30/12/2026: capturarlas todas)."""
    im = Image.new('RGBA', (19, 17))
    d = ImageDraw.Draw(im)
    for x, borde, dentro in ((0, (74, 116, 226), (196, 214, 255)), (8, (158, 82, 214), (230, 206, 255)), (4, (214, 52, 60), (250, 246, 232))):
        y = 0 if x == 4 else 2
        d.rectangle((x, y, x + 10, y + 14), fill=NEGRO)
        d.rectangle((x + 1, y + 1, x + 9, y + 13), fill=borde)
        d.rectangle((x + 2, y + 2, x + 8, y + 12), fill=dentro)
    for y, fila in enumerate(('...Y...', '...Y...', 'YYYYYYY', '.YYYYY.', '..YYY..', '.YY.YY.', '.Y...Y.')):
        for x, c in enumerate(fila):
            if c == 'Y': im.putpixel((6 + x, 4 + y), (232, 146, 12, 255))
    return im


# los logros nuevos, por su id de backend/Achievements.hx
def logros():
    bf = bf_muerto()
    mundos = {}
    for n in MUNDO:  # los cuatro de cada mundo: el mismo dibujo con la chapa W<n> de su color (el jugable del danmaku, Reimu, si cambia en un mundo, se cambia aqui)
        if n != '1x': mundos['world%s_castle' % n] = logro('mapa', atlas('overworld/nodes/smw_castle', ''), 100, mundo=n)
        mundos['world%s_complete' % n] = logro('mapa', atlas('items/stars', 'menu_full'), 80, -10, mundo=n, abajo='100%')
        if isinstance(n, str): continue  # los de X y el Lost World no tienen danmaku
        mundos['world%d_nohit' % n] = logro('danmaku', atlas('danmaku/sprites', 'reimu_default_'), 100, mundo=n)
        mundos['world%d_spells' % n] = logro('danmaku', cartas(), 90, 2, mundo=n)
    # star power (21/12/2026): la estrella llena del menu previo y el numero; escalones = Achievements.STAR_POWER_STEPS
    poder = {'star_power_%d' % n: logro('starpower', atlas('items/stars', 'menu_full'), 80, -10, abajo=str(n)) for n in (1, 8, 30, 50, 67, 70, 120, 200, 350, 432)}
    return {**mundos, **poder, **logros_otros(bf)}


def logros_otros(bf):
    return {
        'warp_zone': logro('explorar', atlas('overworld/nodes/smw_star', ''), 90),
        'first_switch': logro('explorar', atlas('overworld/nodes/smw_switch', ''), 90),
        'first_item': logro('explorar', atlas('items/items', 'one_up'), 90),
        'first_secret': logro('explorar', imagen('items/secret_path.png'), 90),
        'death_1': logro('morir', bf, 100, numero='1'),
        'death_10': logro('morir', bf, 100, numero='10'),
        'death_50': logro('morir', bf, 100, numero='50'),
        'death_67': logro('morir', bf, 100, numero='67'),
        # los videos del game over de Vocaloid (24/12/2026): el puerro de Miku y el pan de Teto
        'vocaloid_miku': logro('morir', atlas('items/items', 'leek'), 100, dy=-2),
        'vocaloid_teto': logro('morir', smw('baguette'), 100, dy=-2),
        # los de Psych, a nuestro estilo (21/12/2026, el usuario: «que los logros con diseño vanilla se adapten a nuestro estilo»)
        'friday_night_play': logro('canciones', smw('disco_light_inactive'), 90),
        'ur_bad': logro('canciones', flecha(0, 0), 80, -10, abajo='30%'),
        'ur_good': logro('canciones', flecha(0), 80, -10, abajo='99%'),
        'oversinging': logro('canciones', smw('note_block'), 90, numero='10'),
        'hype': logro('canciones', smw('starman_1'), 90),
        'two_keys': logro('canciones', juntas(flecha(0), flecha(3)), 60),
        # la primera vez con cada mecanica y con cada dificultad de las altas (el usuario, 27/12/2026)
        'first_5k': logro('canciones', flecha(1), 80, -10, abajo='5K'),
        'first_6k': logro('canciones', flecha(3), 80, -10, abajo='6K'),
        'first_drawing': logro('canciones', lapiz(), 90),
        'first_soul': logro('canciones', atlas_corazon(), 90),
        **{'difficulty_%d' % n: logro('canciones', atlas('items/items', 'skull'), 80, -10, abajo=str(n)) for n in (7, 8, 9, 10)},
        # Raymond (24/12/2026): la de SMW, de frente y centrada (el, 27/12/2026; antes, la pequeña de espaldas, que no quedaba en el centro)
        'raymond_met': logro('oculto', raymond(), 100),
        # sus finales: el alma en la campana, la barra al 99 %, el error y lo que se borra
        'raymond_bad1': logro('oculto', atlas_corazon(), 100, abajo='1'),
        'raymond_bad2': logro('oculto', imagen('raymond/stake_ram.png'), 60, -14, abajo='99%'),
        'raymond_bad3': logro('oculto', imagen('raymond/stake_door.png'), 90, tachado=True),
        'raymond_bad4': logro('oculto', atlas('items/stars', 'menu_empty'), 80, -10, abajo='0'),
        'raymond_bad5': logro('oculto', recorte(imagen('raymond/curses.png').crop((0, 0, 16, 16))), 100),
        'raymond_good': logro('oculto', atlas('items/items', 'task_killer'), 100),
        'debugger': logro('oculto', smw('message_block'), 90),
        'pessy_easter_egg': logro('oculto', smw('pink_berry'), 90),
    }


def faltan():
    """Los logros del juego que no tienen su imagen (27/12/2026: ocho nuevos salieron con el «?» porque solo se habian dibujado con --out)."""
    texto = open(os.path.join(REPO, 'source', 'backend', 'Achievements.hx'), encoding='utf-8').read()
    nombres = re.findall(r"\bown\('(\w+)'", texto)
    base = os.path.join(REPO, 'assets', 'base_game', 'shared', 'images', 'achievements')
    return len(nombres), [n for n in nombres if not any(os.path.isfile(os.path.join(d, n + '.png')) for d in (OUT, base))]


def main():
    if '--comprobar' in sys.argv:
        total, sin = faltan()
        print(total, 'logros;', 'sin imagen: ' + ', '.join(sin) if sin else 'todos con su imagen')
        sys.exit(1 if sin else 0)
    out = OUT
    if '--out' in sys.argv: out = sys.argv[sys.argv.index('--out') + 1]
    os.makedirs(out, exist_ok=True)
    solo = [a for a in sys.argv[1:] if not a.startswith('--') and a != out]  # sin nada, todos
    for name, im in logros().items():
        if solo and name not in solo: continue
        # los dos ocultos de Psych viven en base_game (los demas, en shared)
        sitio = out
        if out == OUT and name in ('debugger', 'pessy_easter_egg'):
            sitio = os.path.join(REPO, 'assets', 'base_game', 'shared', 'images', 'achievements')
        im.save(os.path.join(sitio, name + '.png'), optimize=True)
        print('hecho', name)


if __name__ == '__main__':
    main()
