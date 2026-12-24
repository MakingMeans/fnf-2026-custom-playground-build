"""Los personajes que dibujo GPT (limpios y aprobados por el usuario uno a uno, 22-23/12/2026) metidos en el danmaku. Lo usa
`tools/build_danmaku.py`: no se ejecuta solo.

Fuentes en art/gpt_personajes/ (copias de `limpio/`, con retoques a mano: NO rehacerlas desde los originales de GPT):
  <nombre>_combate.png           celdas de 48x48. Jefas, 8 fotogramas (4 quieta, 4 moviendose a la derecha); jugadoras, fila de arriba 8
                                 quieta de espaldas y fila de abajo 4 inclinada a la izquierda
  <personaje>_proyectiles_anim.png + proyectiles_anim.json   las 76 balas con sus fotogramas, ritmo y hacia donde viajan

En el atlas:
  <quien>_<traje>_00..07 y lean_<quien>_<traje>_0..3   las jugadoras (los trajes de color que vende Gaster, por cambio de paleta)
  boss_<jefa>_0..3 y bossmove_<jefa>_0..3              las jefas
  <personaje>_<pieza>_<n>                              las balas (con el personaje delante: «rana», «corazon» y «lanza» se repiten)
y data/danmaku/bullets.json dice como se pasa cada bala (`DanmakuData.skin`). Un patron la lleva en `skin` (y `skinScale`): solo cambia el
dibujo, el tipo de bala (choque, giro, rebote) sigue siendo el de `bullet`, asi la dificultad no cambia.
"""
import copy
import json
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(ROOT, 'art', 'gpt_personajes')

# ------------------------------------------------------------------------------------------------- jugadoras
# traje -> (hoja, cambio de paleta)
REIMU_RED = ('#fa132a', '#b50620', '#750622', '#ff4f4c')  # lazo y falda; el pelo, la piel y el contorno no se tocan
MARISA_DRESS = ('#29172f', '#47354f', '#695879')  # vestido y sombrero; el contorno (#18091d) se queda


def swap(old, new):
    return dict(zip(old, new))


PLAYERS = {
    'reimu': {
        'default': ('reimu_normal', {}),
        'blue': ('reimu_normal', swap(REIMU_RED, ('#2a7bff', '#1746c8', '#0c2470', '#62b4ff'))),
        'green': ('reimu_normal', swap(REIMU_RED, ('#2cc44a', '#148a34', '#0a5228', '#72e878'))),
        'black': ('reimu_normal', swap(REIMU_RED, ('#4c4c56', '#2f2f38', '#1b1b22', '#77778a'))),
        'kourindou': ('reimu_kourindou', {}),
        'pc98': ('reimu_pc98', {}),
    },
    'marisa': {
        'default': ('marisa_normal', {}),
        'blue': ('marisa_normal', swap(MARISA_DRESS, ('#1f1d52', '#323176', '#5553a6'))),  # el azul de sus retratos de Touhou 13.5
        'green': ('marisa_normal', swap(MARISA_DRESS, ('#12391f', '#1f6b36', '#3c9c52'))),
        'purple': ('marisa_normal', swap(MARISA_DRESS, ('#3d1466', '#6b2aa0', '#9a55d0'))),
        'kourindou': ('marisa_kourindou', {}),
        'pc98': ('marisa_pc98', {}),
    },
}

# ------------------------------------------------------------------------------------------------- jefas
BOSSES = ['cirno', 'meiling', 'suwako', 'satori', 'rin', 'sakuya',
          # castillos 6 a 14 (23/12/2026)
          'youmu', 'alice', 'nitori', 'aya', 'sanae', 'yuyuko', 'kaguya', 'utsuho', 'remilia']


def sheet(name):
    return Image.open(os.path.join(ART, name + '_combate.png')).convert('RGBA')


def cell(img, column, row=0):
    return img.crop((column * 48, row * 48, column * 48 + 48, row * 48 + 48))


def recolor(img, table):
    if not table:
        return img
    rgb = {tuple(bytes.fromhex(k[1:])): tuple(bytes.fromhex(v[1:])) for k, v in table.items()}
    out = img.copy()
    px = out.load()
    used = set()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if a and (r, g, b) in rgb:
                used.add((r, g, b))
                px[x, y] = rgb[(r, g, b)] + (a,)
    assert used, 'el cambio de paleta no ha tocado nada'
    return out


def characters(frames):
    for who, outfits in PLAYERS.items():
        for outfit, (name, table) in outfits.items():
            img = recolor(sheet(name), table)
            for i in range(8):
                frames['%s_%s_%02d' % (who, outfit, i)] = cell(img, i)
            for i in range(4):
                frames['lean_%s_%s_%d' % (who, outfit, i)] = cell(img, i, 1)
    for boss in BOSSES:
        img = sheet(boss)
        for i in range(4):
            frames['boss_%s_%d' % (boss, i)] = cell(img, i)
            frames['bossmove_%s_%d' % (boss, i)] = cell(img, i + 4)
    # las dos munecas gigantes de Alice (acompanantes de su ultima carta): su bala, al doble
    with open(os.path.join(ART, 'proyectiles_anim.json'), encoding='utf-8') as f:
        doll = next(p for p in json.load(f)['personajes']['alice']['piezas'] if p['id'] == 'muneca')
    img = Image.open(os.path.join(ART, 'alice_proyectiles_anim.png')).convert('RGBA')
    for i, n in enumerate(doll['secuencia']):
        x = doll['x'] + n * doll.get('paso', 0)
        frames['boss_alicedoll_%d' % i] = img.crop((x, doll['y'], x + doll['w'], doll['y'] + doll['h'])).resize((doll['w'] * 2, doll['h'] * 2), Image.NEAREST)


# ------------------------------------------------------------------------------------------------- balas
FACES = {'arriba': 1, 'abajo': -1}
# las piezas alargadas chocan como un palo y no como un punto (`DmBullet.capsule`): la mitad de lo que mide el palo, en pixeles de ToD, y si
# va de traves a la marcha (el tajo de Youmu) en vez de a lo largo
LONG = {'youmu_tajo': (14, True), 'kaguya_bambu': (12, False), 'remilia_lanza': (26, False)}


# las piezas de borde oscuro se pierden sobre los fondos de su castillo: llevan un pixel de contorno claro, que no cuenta para el choque
RIM = {'aya_pluma': (226, 200, 255), 'remilia_murcielago': (255, 190, 215)}


def rim(img, color):
    out = Image.new('RGBA', (img.width + 2, img.height + 2), (0, 0, 0, 0))
    solid = Image.new('RGBA', img.size, color + (255,))
    for dx, dy in ((0, 1), (2, 1), (1, 0), (1, 2)):
        out.paste(solid, (dx, dy), img.getchannel('A'))
    out.paste(img, (1, 1), img.getchannel('A'))
    return out


def bullets(frames):
    """Mete las 76 piezas en el atlas y devuelve la tabla de data/danmaku/bullets.json."""
    with open(os.path.join(ART, 'proyectiles_anim.json'), encoding='utf-8') as f:
        data = json.load(f)
    table = {}
    for who, info in data['personajes'].items():
        img = Image.open(os.path.join(ART, who + '_proyectiles_anim.png')).convert('RGBA')
        for piece in info['piezas']:
            name = '%s_%s' % (who, piece['id'])
            for i in range(piece['fotogramas']):
                x = piece['x'] + i * piece.get('paso', 0)
                cut = img.crop((x, piece['y'], x + piece['w'], piece['y'] + piece['h']))
                frames['%s_%d' % (name, i)] = rim(cut, RIM[name]) if name in RIM else cut
            table[name] = {'anim': ['%s_%d' % (name, i) for i in piece['secuencia']], 'rate': piece['seg'],
                           'face': FACES.get(piece.get('apunta'), 0), 'size': min(piece['w'], piece['h'])}
            if name in LONG:
                table[name]['face'] = table[name]['face'] or 1  # el bambu tambien se tumba hacia donde va
                table[name]['half'] = LONG[name][0]
                table[name]['across'] = LONG[name][1]
    return table


# ------------------------------------------------------------------------------------------------- que bala lleva cada patron
# Reglas: (tipo de bala, color o None = cualquiera) -> (dibujo, escala). La primera que case manda.
def chi(color):
    return {'red': 'rojo', 'orange': 'naranja', 'yellow': 'amarillo', 'green': 'verde', 'cyan': 'cian', 'blue': 'azul',
            'purple': 'violeta'}.get(color, 'cian')


def knife(color):
    return 'sakuya_cuchillo_' + {'red': 'rojo', 'blue': 'azul', 'purple': 'azul', 'cyan': 'azul', 'green': 'verde'}.get(color, 'plata')


# Suwako: ranas (grandes donde habia orbes) y sus aros donde habia girasoles; las flechas amarillas se quedan, para que se distingan
def suwako(kind, color):
    if kind in ('sunflower', 'sunflower_bounce'):
        return ('suwako_aro', 1.5)
    if kind == 'orb':
        return ('suwako_rana', 1.5)
    if (kind, color) == ('arrowhead', 'green'):
        return ('suwako_rana', 1)
    return None


# Satori: corazones y terceros ojos
def satori(kind, color):
    if kind == 'orb':
        return ('satori_tercer_ojo', 1)
    if kind in ('ball', 'star'):
        return ('satori_corazon', 1)
    return None


# Rin: espiritus, y ruedas de carreta donde habia orbes y estelas
def rin(kind, color):
    if kind in ('lasertrail', 'orb') or (kind, color) == ('ball', 'yellow'):
        return ('rin_rueda', 1)
    if kind == 'ball':
        return ('rin_espiritu', 1)
    return None


# Sakuya: cuchillos en sus cuatro colores
def sakuya(kind, color):
    if kind in ('rice', 'ball'):
        return (knife(color), 1)
    return None


# Youmu: petalos donde habia plumas y espiritus donde habia orbes (sus tajos, en los patrones DM_YOUMU_...)
def youmu(kind, color):
    if kind == 'feather':
        return ('youmu_petalo', 1)
    if kind == 'orb':
        return ('youmu_fantasma', 1)
    return None


def cirno(kind, color):
    if kind in ('icecube', 'icecube_bounce'):
        return ('cirno_cubito', 1.25)
    if kind in ('rice', 'arrowhead'):
        return ('cirno_carambano', 1)
    if kind == 'orb':
        return ('cirno_copo', 1)
    return None


def meiling(kind, color):
    if kind == 'ball':
        return ('meiling_chi_' + chi(color), 1)
    return None


# los patrones copiados para una jefa nueva: <prefijo><nombre de ToD>
COPIES = {'SW_': suwako, 'SA_': satori, 'RN_': rin, 'SK_': sakuya, 'YM_': youmu}
# los que ya eran de una jefa con dibujo nuevo, en todos sus castillos
OWN = {'CIRNO_': cirno, 'DM_CIRNO_': cirno, 'S3_MEILING_': meiling, 'DM_MEILING_': meiling}
# retoques sueltos: el patron copiado que lleva otra cosa
ONE = {'SK_S3_MEILING_BOSS_SWIRL_FWD_RED_PRE': ('sakuya_reloj', 1), 'SK_S3_MEILING_BOSS_SWIRL_REV_RED_PRE': ('sakuya_reloj', 1),
       'SK_S3_MEILING_BOSS_SWIRL_FWD_ORANGE_POST': ('sakuya_reloj', 1), 'SK_S3_MEILING_BOSS_SWIRL_REV_ORANGE_POST': ('sakuya_reloj', 1)}


def dress(pattern, rule):
    skin = rule(pattern.get('bullet', 'ball'), pattern.get('color', 'blue'))
    if skin:
        pattern['skin'] = skin[0]
        if skin[1] != 1:
            pattern['skinScale'] = skin[1]
    if 'morphConfig' in pattern:
        dress(pattern['morphConfig'], rule)


def pattern(name, known):
    """El patron `name`, con su dibujo: copia de uno de ToD si lleva prefijo de jefa nueva."""
    for prefix, rule in COPIES.items():
        if name.startswith(prefix):
            out = copy.deepcopy(known[name[len(prefix):]])
            dress(out, rule)
            if name in ONE:
                out['skin'] = ONE[name][0]
            return out
    out = copy.deepcopy(known[name])
    for prefix, rule in OWN.items():
        if name.startswith(prefix):
            dress(out, rule)
    return out


# ------------------------------------------------------------------------------------------------- el Master Spark
def masterspark(height):
    """El rayo de Marisa con sus tres piezas (base abajo, el tramo repetido y la punta arriba), 2 fotogramas en fila. `height` es lo que
    tiene que medir como poco; se dibuja a 1x y el juego lo amplia."""
    with open(os.path.join(ART, 'proyectiles_anim.json'), encoding='utf-8') as f:
        pieces = {p['id']: p for p in json.load(f)['personajes']['marisa']['piezas']}
    img = Image.open(os.path.join(ART, 'marisa_proyectiles_anim.png')).convert('RGBA')

    def piece(name, i):
        p = pieces[name]
        x = p['x'] + i * p['paso']
        return img.crop((x, p['y'], x + p['w'], p['y'] + p['h']))

    tip, mid, base = piece('rayo_punta', 0), piece('rayo_tramo', 0), piece('rayo_base', 0)
    count = max(1, -(-(height - tip.height - base.height) // mid.height))
    width = max(tip.width, mid.width, base.width)
    total = tip.height + count * mid.height + base.height
    out = Image.new('RGBA', (width * 2, total), (0, 0, 0, 0))
    for f in range(2):
        x = f * width
        tip, mid, base = piece('rayo_punta', f), piece('rayo_tramo', f), piece('rayo_base', f)
        out.alpha_composite(tip, (x + (width - tip.width) // 2, 0))
        for i in range(count):
            out.alpha_composite(mid, (x + (width - mid.width) // 2, tip.height + i * mid.height))
        out.alpha_composite(base, (x + (width - base.width) // 2, total - base.height))
    return out, width, total
