"""Arte, patrones y sonidos del danmaku de los castillos (states/DanmakuState.hx), todo de Touhou Tales of Danmaku (Nyux, MIT).

Uso:  python tools/build_danmaku.py

Desde el 19/12/2026 (decision del usuario) las jugables, los enemigos, los jefes, los patrones y los fondos son los de
`touhou-tales` (D:/fnf-mods, solo lectura): ya no hay BF ni jefes propios. Lo que se usa se copia tal cual a
art/tales_of_danmaku/ (con su LICENSE), asi que despues el mod no hace falta.

Escribe (y lo copia a las builds que existan):
  images/danmaku/sprites.png/.xml     Reimu y Marisa con sus trajes, sus disparos y bombas, enemigos, jefes, balas y objetos
  images/danmaku/masterspark.png      el rayo de Marisa (se suma al campo)
  images/danmaku/wave.png             la onda del grito de las mandragoras (se escala)
  images/danmaku/fields/<nivel>.png   el campo: un fondo suyo con su dibujo tal cual y el color del mundo, siempre oscuro
  images/danmaku/spells/<nivel>.png   el fondo de la carta, sin tocar
  images/danmaku/frames/<nivel>.png   el marco del panel, del color del mundo
  images/danmaku/portraits/*.png      los retratos; los de los trajes, recoloreados a juego
  data/danmaku/patterns.json          los patrones de bala que usan los niveles (data/danmaku/<nivel>.json), con sus numeros
  sounds/danmaku/*.ogg                sus sonidos que no salen de Touhou 10 (tools/ports/touhou_sfx.py)

Un nivel nuevo: su JSON en data/danmaku/, su fila en LEVELS y volver a ejecutar esto. Necesita Pillow y numpy. La vineta, las
gemas, las fuentes, los efectos del jefe y los sonidos de los menus salen de tools/ports/tales_of_danmaku.py.
"""
import ast
import colorsys
import json
import math
import os
import shutil
import subprocess

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHARED = os.path.join(ROOT, 'assets', 'shared')
OUT = os.path.join(SHARED, 'images', 'danmaku')
DATA = os.path.join(SHARED, 'data', 'danmaku')
ART = os.path.join(ROOT, 'art', 'tales_of_danmaku')
MOD = 'D:/fnf-mods/touhou-tales'
FFMPEG = 'C:/Program Files/Krita (x64)/bin/ffmpeg.exe'
BUILDS = [os.path.join(ROOT, 'export', b, 'windows', 'bin', 'assets', 'shared') for b in ('debug', 'release')]

FIELD_W, FIELD_H = 320, 352
K = 1.25  # ToD juega en 256x280: posiciones y velocidades x1,25 (DanmakuState.K)

# nivel -> campo (fondo suyo, tono 0-360 y saturacion del mundo), fondo de la carta y color del marco
LEVELS = {
    'castle1': dict(field=('stage3_bg', 112, .62), spell='stage2_daiyousei_spellcard', frame=(120, .5)),
    # W2, el volcan con agua: el bosque de Rumia en rojo; W3, el subterraneo de cristal: el lago de Cirno en azul hielo (21/12/2026)
    'castle2': dict(field=('stage1_forest', 8, .7), spell='stage1_spellcard', frame=(10, .55)),
    'castle3': dict(field=('stage2_lake', 196, .55), spell='stage2_cirno_spellcard', frame=(200, .5)),
    # los otros once (21/12/2026; se juegan con -danmaku hasta que se disene su mundo), con el color de cada mundo (worlds.md)
    'castle4': dict(field=('stage1_forest', 0, .8), spell='stage1_spellcard', frame=(0, .6)),  # W4, infierno
    'castle5': dict(field=('stage3_gate_bg', 215, .25), spell='stage3_meiling_spellcard', frame=(215, .25)),  # W5, fortaleza
    'castle6': dict(field=('stage3_bg', 105, .6), spell='stage3_mystia_spellcard', frame=(105, .5)),  # W6, bosque
    'castle7': dict(field=('stage1_forest', 150, .55), spell='stage1_spellcard', frame=(150, .45)),  # W7, bosque oscuro
    'castle8': dict(field=('stage2_lake', 172, .6), spell='stage2_cirno_spellcard', frame=(172, .5)),  # W8, tropico
    'castle9': dict(field=('stage2_lake', 210, .65), spell='stage2_cirno_spellcard', frame=(210, .55)),  # W9, cataratas
    'castle10': dict(field=('stage3_bg', 70, .55), spell='stage3_mystia_spellcard', frame=(70, .5)),  # W10, pantano
    'castle11': dict(field=('stage2_lake', 200, .2), spell='stage2_cirno_spellcard', frame=(200, .2)),  # W11, nieve
    'castle12': dict(field=('stage1_forest', 265, .6), spell='stage1_spellcard', frame=(265, .5)),  # W12, estrellas
    'castle13': dict(field=('stage3_gate_bg', 22, .8), spell='stage3_meiling_spellcard', frame=(22, .65)),  # W13, lava
    'castle14': dict(field=('stage3_gate_bg', 310, .6), spell='stage3_meiling_spellcard', frame=(310, .5)),  # W14, el final
}
CHARACTERS = {'reimu': (19, ('default', 'blue', 'green')), 'marisa': (6, ('default', 'green', 'purple'))}
# el retrato de la eleccion y los de los dialogos (los jefes no tienen trajes)
FACES = {'reimu': ('neutral', 'smug', 'angry', 'smile'), 'marisa': ('tuff', 'playful', 'happy', 'neutral')}
# jefe -> (carpeta, dibujo quieto, ancho de cada fotograma, fotogramas, dibujo al moverse o None si es el mismo)
BOSSES = {
    'daiyousei': ('daiyousei', 'daiyousei_spritesheet', 32, 7, 'daiyouseimoving'),
    'rumia': ('rumia', 'rumia', 32, 1, 'rumiamoving'),
    'rumiadark': ('rumia', 'rumiadark', 32, 1, 'rumiadarkmoving'),
    'cirno': ('cirno', 'cirno_spritesheet', 32, 5, None),
    'rumialantern': ('rumia', 'rumialantern', 32, 1, None),
    'mystia': ('mystia', 'mystia_spritesheet', 36, 4, None),
    'meiling': ('meiling', 'meiling_spritesheet', 40, 4, None),
}
# los retratos de cada jefe: (carpeta, [caras]); el primero tambien va sin cara (<jefe>.png). Daiyousei solo tiene uno
BOSS_FACES = {
    'daiyousei': ('daiyousei', ['daiyousei']),
    'rumia': ('rumia', ['rumia_neutral', 'rumia_angry', 'rumia_happy', 'rumia_smile', 'rumia_weak']),
    'rumiadark': ('rumia', ['darkrumia']),
    'cirno': ('cirno', ['cirno_confident', 'cirno_angry', 'cirno_neutral', 'cirno_smile']),
    'rumialantern': ('rumia', ['rumia_neutral', 'rumia_angry', 'rumia_happy', 'rumia_smile', 'rumia_weak']),
    'mystia': ('mystia', ['mystia_happy']),
    'meiling': ('meiling', ['meiling_neutral', 'meiling_angry', 'meiling_sleep', 'meiling_smile', 'meiling_worried']),
}
# nombre -> (hoja, ancho de cada fotograma, fotogramas)
ENEMIES = {
    'fairy_blue': ('fairies/bluefairy_spritesheet', 32, 5), 'fairy_red': ('fairies/redfairy_spritesheet', 32, 5),
    'fairy_green': ('fairies/greenfairy_spritesheet', 32, 5), 'bubblefairy': ('fairies/bubblefairy_spritesheet', 32, 5),
    'moth': ('bugs/moth_spritesheet', 32, 3), 'mandragora_hidden': ('mandragora/mandragora-hidden', 32, 1),
    'mandragora_screaming': ('mandragora/mandragora-screaming', 32, 1),
    'icebutterfly': ('bugs/icebutterfly_spritesheet', 40, 5),
    # 21/12/2026, para los castillos 4-14: Spirit.ts, MiniSpirit.ts, Nenuphar.ts, Spinning.ts y FairyCannon.ts
    'spirit_white': ('spirits/spirit_spritesheet', 32, 7), 'spirit_red': ('spirits/redspirit_spritesheet', 32, 7),
    'spirit_blue': ('spirits/bluespirit_spritesheet', 32, 7), 'spirit_purple': ('spirits/purplespirit_spritesheet', 32, 7),
    'minispirit': ('spirits/minispirit_spritesheet', 16, 7), 'nenuphar': ('spirits/nenupharspirit_spritesheet', 24, 5),
    'spinning_blue': ('spinning/spinningblue_spritesheet', 24, 4), 'spinning_red': ('spinning/spinningred_spritesheet', 24, 4),
    'fairycannon': ('fairies/cannonfairy', 39, 1),
}
# con su aura de frio pintada alrededor (radio de ToD; drawFreezeAura.ts): IceButterfly.ts y GiantSnowflakeBullet.ts
AURAS = {'icebutterfly': 64, 'giantsnowflake': 48}
SOUNDS = {'player/seal': 'seal', 'player/masterspark': 'masterspark', 'player/bomblife': 'bomblife', 'enemies/mandragora': 'mandragora',
          'ui/letter': 'letter',
          # 21/12/2026, castillos 4-14: laseres, canon de Meiling, barrido de Mystia y pared de chi
          'enemies/laser': 'laser', 'enemies/cannon': 'cannon', 'enemies/cannonball': 'cannonball', 'enemies/mystiasweep': 'mystiasweep',
          'enemies/wall': 'wall'}

frames = {}  # nombre -> imagen RGBA
written = []


def tod(rel, kind='assets/sprites'):
    """Una pieza de ToD: la copia de art/ (la trae del mod la primera vez)."""
    local = os.path.join(ART, rel)
    if not os.path.exists(local):
        os.makedirs(os.path.dirname(local), exist_ok=True)
        shutil.copyfile(os.path.join(MOD, kind, rel), local)
    return local


def sprite(rel):
    return Image.open(tod(rel + '.png')).convert('RGBA')


def strip(rel, w, count):
    img = sprite(rel)
    return [img.crop((i * w, 0, i * w + w, img.height)) for i in range(count)]


def canvas(w, h):
    img = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


# ------------------------------------------------------------------------------------------------- patrones
def number(v):
    """'PI*3/4', '-PI / 2'...: los numeros de sus JSON, solo con cuentas."""
    if not (isinstance(v, str) and 'PI' in v):
        return v

    def calc(n):
        if isinstance(n, ast.Constant):
            return float(n.value)
        if isinstance(n, ast.Name) and n.id == 'PI':
            return math.pi
        if isinstance(n, ast.UnaryOp):
            return -calc(n.operand)
        a, b = calc(n.left), calc(n.right)
        if isinstance(n.op, ast.Add):
            return a + b
        if isinstance(n.op, ast.Sub):
            return a - b
        return a * b if isinstance(n.op, ast.Mult) else a / b
    return round(calc(ast.parse(v.strip(), mode='eval').body), 6)


def numbers(p):
    """Las cuentas con PI de un patron, tambien las de su transformacion (morphConfig)."""
    return {k: numbers(v) if isinstance(v, dict) else number(v) for k, v in p.items() if k != 'difficulties'}


def all_patterns():
    local = os.path.join(ART, 'patterns')
    if not os.path.isdir(local):
        shutil.copytree(os.path.join(MOD, 'src', 'patterns', 'data'), local)
    out = {}
    for base, _, files in os.walk(local):
        for f in files:
            for name, p in json.load(open(os.path.join(base, f), encoding='utf-8')).items():
                out[name] = numbers(p)
    # los propios (22/12/2026): tools/danmaku_custom_patterns.py
    import sys
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import danmaku_custom_patterns
    out.update(danmaku_custom_patterns.PATTERNS)
    return out


def build_patterns():
    """Solo los que nombran los niveles. Devuelve las balas que hacen falta: (tipo, color)."""
    known, used = all_patterns(), {}
    for level in LEVELS:
        data = json.load(open(os.path.join(DATA, level + '.json'), encoding='utf-8'))
        for part in data['waves'] + data['phases'] + data.get('midboss', {}).get('phases', []):
            for name in part.get('patterns', []) + [n for mate in part.get('partners', []) for n in mate.get('patterns', [])]:
                used[name] = known[name]
    path = os.path.join(DATA, 'patterns.json')
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write('{\n' + ',\n'.join('\t%s: %s' % (json.dumps(n), json.dumps(used[n])) for n in sorted(used)) + '\n}\n')
    written.append(path)
    bullets = set()
    rainbow = ('red', 'purple', 'blue', 'cyan', 'green', 'yellow', 'orange')
    for p in used.values():
        for q in (p, p.get('morphConfig')):
            if q:
                bullets.add((q.get('bullet', 'ball'), q.get('color', 'blue')))
        # lo que sueltan los tipos de patron que crean sus propias balas (PatternEngine.ts)
        t, c = p.get('type'), p.get('color', 'blue')
        if p.get('bullet') == 'lasertrail':
            bullets |= {('orb', c if c in ('blue', 'yellow', 'orange', 'purple', 'cyan') else 'purple'), ('traildot', '')}
        if t in ('star-shed-orbit', 'sweep-shed-orbit'):
            bullets |= {('orb', 'yellow'), ('star', 'yellow')}
        elif t == 'orbiting-spiral':
            bullets |= {('arrowhead', c), ('arrowhead', p.get('finalColor', 'blue'))}
        elif t == 'lullaby-laser':
            bullets.add(('feather', ''))
        elif t == 'cannonball':
            bullets |= {('cannonball', ''), ('rice', 'orange'), ('ovallaser', ''), ('cannonfire', '')}
        elif t == 'rice-thread-spray':
            bullets |= {('rice', x) for x in p.get('threadColors', rainbow)}
        elif t == 'edge-swarm':
            bullets |= {('ball', x) for x in p.get('threadColors', rainbow)}
        elif t == 'qi-wall':
            bullets.add(('chi', ''))
    # el velo de Rumia (Abyssal Veil): faroles, su anillo de arroz y bolas, y las bolas que suben
    for level in LEVELS:
        data = json.load(open(os.path.join(DATA, level + '.json'), encoding='utf-8'))
        for ph in data['phases'] + data.get('midboss', {}).get('phases', []):
            if 'veil' in ph:
                bullets |= {('lantern', ''), ('rice', 'yellow'), ('ball', 'yellow'), ('ball', 'purple')}
    return bullets


# ------------------------------------------------------------------------------------------------- atlas
def aura(img, radius):
    """El dibujo en medio de su aura de frio: un circulo celeste casi transparente con el borde algo mas marcado (x K: es distancia)."""
    r = int(round(radius * K))
    size = max(2 * r + 4, img.width, img.height)
    out, d = canvas(size, size)
    c = size // 2
    d.ellipse((c - r, c - r, c + r, c + r), fill=(80, 180, 255, 20), outline=(120, 220, 255, 64))
    out.alpha_composite(img, (c - img.width // 2, c - img.height // 2))
    return out


def build_bullets(bullets):
    for kind, color in sorted(bullets):
        if kind.startswith('sunflower'):
            frames['sunflower'] = sprite('bullets/hostile/sunflower')
        elif kind == 'star':
            frames['star_yellow'] = sprite('bullets/hostile/staryellow')
        elif kind == 'shadow':
            frames['shadow'] = sprite('bullets/hostile/shadowbullet')
        elif kind.startswith('icecube'):
            frames['icecube'] = sprite('bullets/hostile/icecube')
        elif kind == 'giantsnowflake':
            frames['giantsnowflake'] = aura(sprite('bullets/hostile/giantsnowflake'), AURAS['giantsnowflake'])
        elif kind.startswith('bubble'):
            for size in ('big', 'medium', 'small'):
                frames['bubble_' + size] = sprite('bullets/hostile/bubble' + size)
        elif kind in ('feather', 'purpleflower', 'rock', 'cannonball'):
            frames[kind] = sprite('bullets/hostile/' + kind)
        elif kind == 'musicnote':  # 4 fotogramas de 25, uno cada 0,22 s
            for i, img in enumerate(strip('bullets/hostile/musicnote_spritesheet', 25, 4)):
                frames['musicnote_%d' % i] = img
        elif kind == 'lantern':  # 38 fotogramas de 30x49 a 0,08 s: se queda uno de cada dos (a 0,16 s)
            for i, img in enumerate(strip('bullets/hostile/lantern_spritesheet', 30, 38)[::2]):
                frames['lantern_%d' % i] = img
        elif kind == 'chi':
            for i in range(1, 7):
                frames['chi_%d' % i] = sprite('bullets/hostile/chi%d' % i)
        elif kind == 'ovallaser':
            frames['ovallaser'] = sprite('bullets/hostile/laserorange')
        elif kind == 'cannonfire':  # CannonballBullet.ts: 8 fotogramas de 80 al estallar (como effects/destruction, aparte)
            save(sprite('effects/cannonfire'), 'effects', 'cannonfire.png')
        elif kind == 'traildot':  # LaserTrailBullet.ts: la estela son circulos de 18 px de un color; blanco, se tine en el juego
            img, d = canvas(19, 19)
            d.ellipse((0, 0, 18, 18), fill=(255, 255, 255, 255))
            frames['traildot'] = img
        elif kind in ('invisible', 'lasertrail'):  # la estela lleva el orbe de su color (build_patterns)
            pass
        elif kind == 'burstshadow':
            frames['shadow'] = sprite('bullets/hostile/shadowbullet')
        else:
            frames['%s_%s' % (kind, color)] = sprite('bullets/hostile/' + kind + color)


def build_characters():
    for who, (count, outfits) in CHARACTERS.items():
        for outfit in outfits:
            name = who if outfit == 'default' else who + '_' + outfit
            for i, img in enumerate(strip('entities/player/%s/%s_spritesheet' % (who, name), 32, count)):
                frames['%s_%s_%02d' % (who, outfit, i)] = img
    frames['shot_reimu'] = sprite('bullets/player/amulet')
    frames['shot_marisa'] = sprite('bullets/player/stardust')
    frames['homing'] = sprite('bullets/player/homingamulet')
    frames['option_reimu'] = sprite('entities/other/yingyang')
    frames['option_marisa'] = sprite('entities/other/hakkero')
    for c in ('red', 'blue', 'green'):
        frames['seal_' + c] = sprite('bullets/player/seal' + c).resize((30, 30), Image.LANCZOS)
    img, d = canvas(8, 28)  # HakkeroLaser.ts: 4x24, azul con el centro blanco y brillo
    d.rectangle((1, 1, 6, 26), fill=(74, 184, 255, 70))
    d.rectangle((2, 2, 5, 25), fill=(74, 184, 255, 255))
    d.rectangle((3, 2, 4, 25), fill=(255, 255, 255, 255))
    frames['laser'] = img


def build_enemies():
    for name, (rel, w, count) in ENEMIES.items():
        for i, img in enumerate(strip('entities/enemies/' + rel, w, count)):
            frames['%s_%d' % (name, i)] = aura(img, AURAS[name]) if name in AURAS else img
    for name, (folder, idle, w, count, moving) in BOSSES.items():
        still = strip('entities/enemies/bosses/%s/%s' % (folder, idle), w, count)
        for i, img in enumerate(still):
            frames['boss_%s_%d' % (name, i)] = img
        if moving:
            frames['bossmove_%s_0' % name] = sprite('entities/enemies/bosses/%s/%s' % (folder, moving))
        else:
            for i, img in enumerate(still):
                frames['bossmove_%s_%d' % (name, i)] = img


TOD_CYAN = (0, 247, 255)
SUPER = 8  # supermuestreo (solo para las zonas de choque de las pruebas; el dibujo del punto y las aspas sale del canvas, mas abajo)
CANVAS_DIR = os.path.join(ART, 'hitbox_canvas')


def hitbox_canvas(name):
    """Las aspas y el punto de FOCUS tal como los pinta ToD (Player.ts, render y renderHitbox), rasterizados con **su mismo codigo de canvas**
    en el navegador: tools/danmaku_hitbox_canvas.html. Estan a K = 1,25 (ctx.scale y shadowBlur por K), asi salen ya a nuestro tamano
    (campo de 320x352 frente a su 256x280) sin remuestrear: nada de borron ni de pixeles desiguales. Centro en una esquina de pixel."""
    return Image.open(os.path.join(CANVAS_DIR, name + '_k125.png')).convert('RGBA')


def build_bits():
    for name in ('power', 'powermini', 'point', 'pointmini', 'bomb', 'life'):
        frames['item_' + name] = sprite('entities/items/' + name)
    # el punto de impacto y las aspas de FOCUS, los dibujos de canvas de ToD (22/12/2026: antes, una imitacion con PIL)
    frames['hitbox'] = hitbox_canvas('hitbox')
    frames['focus_ring'] = hitbox_canvas('focus_ring')
    frames['warning'] = sprite('effects/warning')  # por donde va a subir un enemigo desde abajo
    img, d = canvas(5, 5)  # chispa
    d.ellipse((0, 0, 4, 4), fill=(255, 255, 255, 200))
    d.point((2, 2), fill=(255, 255, 255, 255))
    frames['spark'] = img


def pack(names, width=512):
    x = y = 1
    row_h, pos = 0, {}
    for n in sorted(names, key=lambda n: (-frames[n].height, n)):
        img = frames[n]
        if x + img.width + 1 > width:
            x, y, row_h = 1, y + row_h + 1, 0
        pos[n] = (x, y)
        x += img.width + 1
        row_h = max(row_h, img.height)
    sheet = Image.new('RGBA', (width, y + row_h + 1), (0, 0, 0, 0))
    xml = ['<?xml version="1.0" encoding="utf-8"?>', '<TextureAtlas imagePath="sprites.png">', '\t<!-- tools/build_danmaku.py -->']
    for n in sorted(pos):
        sheet.alpha_composite(frames[n], pos[n])
        xml.append('\t<SubTexture name="%s" x="%d" y="%d" width="%d" height="%d"/>' % (n, *pos[n], *frames[n].size))
    return sheet, '\n'.join(xml + ['</TextureAtlas>']) + '\n'


# ------------------------------------------------------------------------------------------------- fondos, marco y rayo
def save(img, *rel):
    path = os.path.join(OUT, *rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path)
    written.append(path)


def tint(img, hue, sat, top=78):
    """Su dibujo tal cual con el color del mundo: se guarda la luz de cada pixel (sin pasar de `top`) y cambia el tono."""
    a = np.asarray(img.convert('RGB')).astype(float)
    light = np.minimum(a @ [.3, .59, .11], top)
    c = np.array(colorsys.hsv_to_rgb(hue / 360, sat, 1))
    return Image.fromarray(np.clip(light[..., None] * (c / (c @ [.3, .59, .11])), 0, 255).astype(np.uint8), 'RGB')


def fit_width(img):
    """Al ancho del campo: los de 256 se completan repitiendose y los mas anchos se recortan por el centro."""
    if img.width < FIELD_W:
        out = Image.new('RGB', (FIELD_W, img.height))
        for x in range(0, FIELD_W, img.width):
            out.paste(img, (x, 0))
        return out
    x = (img.width - FIELD_W) // 2
    return img.crop((x, 0, x + FIELD_W, img.height))


def build_levels():
    base = Image.open(os.path.join(OUT, 'frame.png')).convert('RGBA')  # el bosque de su HUD (tales_of_danmaku.py)
    for level, o in LEVELS.items():
        name, hue, sat = o['field']
        save(fit_width(tint(sprite('backgrounds/' + name), hue, sat)), 'fields', level + '.png')
        save(sprite('backgrounds/' + o['spell']).convert('RGB'), 'spells', level + '.png')
        img = tint(base, *o['frame']).convert('RGBA')
        img.putalpha(base.getchannel('A'))
        save(img, 'frames', level + '.png')


def build_effects():
    # el Master Spark de MasterSparkBomb.ts en tres capas de luz, sobre negro (se suma): azul, celeste y el centro blanco
    half = 58 * K
    w, h = int(half * 2) + 80, FIELD_H + 80
    out = np.zeros((h, w, 3))
    for color, inset, blur, alpha in (((58, 125, 255), 0, 11, .55), ((110, 190, 255), 0, 5, .4), ((255, 255, 255), 14, 5, .33)):
        m = Image.new('L', (w, h))
        ImageDraw.Draw(m).rounded_rectangle((40 + inset, -60, w - 41 - inset, h - 41 - inset), 37 - inset, 255)
        out += np.asarray(m.filter(ImageFilter.GaussianBlur(blur))).astype(float)[..., None] / 255 * np.array(color) * alpha
    save(Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), 'RGB'), 'masterspark.png')
    # la onda de ShockwaveBullet.ts, a su tamano final (radio 130)
    size = int(130 * K) * 2 + 12
    img, d = canvas(size, size)
    for i, a in ((0, 90), (1, 255), (5, 255), (6, 90)):
        d.ellipse((2 + i, 2 + i, size - 3 - i, size - 3 - i), outline=(255, 255, 255, a), width=4 if a == 255 else 1)
    save(img, 'wave.png')


def portrait(who, outfit, face):
    """El retrato de ToD con el color del traje: en Reimu cambian los rojos de los lazos y del panuelo (no los ojos) y en Marisa la ropa."""
    img = sprite('portraits/%s/%s_%s' % (who, who, face))
    if outfit == 'default':
        return img
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            if not a:
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            red = s > .75 and v > .25 and (h > .9 or h < .03) and not (18 < x < 46 and 26 < y < 42)
            # el panuelo del pecho (las dos ultimas filas): en la cara "neutral" ToD lo pinta de un rojo mas apagado
            scarf = y > 62 and s > .55 and v > .25 and (h > .9 or h < .06)
            if who == 'reimu' and (red or scarf):
                if scarf:
                    v = .784  # el rojo de las otras tres caras
                new = {'blue': (.61, .85, min(1, v * 1.15)), 'green': (.30, .8, v * .85)}[outfit]
            elif who == 'marisa' and s < .2 and .2 < v < .5:
                new = {'green': (.33, .62, v * .95), 'purple': (.81, .62, v * 1.1)}[outfit]
            else:
                continue
            px[x, y] = (*(int(c * 255) for c in colorsys.hsv_to_rgb(*new)), a)
    return img


# vidas y bombas del panel: estrellas, como en los Touhou (peticion del usuario, 19/12). Contorno, luz, color y sombra
GEM_STAR = '''......#......
.....#L#.....
.....#L#.....
....#LFF#....
#####LFF#####
#LLLLFFFFFSS#
.#LLFFFFFSS#.
..#LFFFFSS#..
...#FFFFS#...
..#LFFFFFS#..
..#FFFSFFS#..
.#FFS###SSS#.
.####...####.'''
GEMS = {'life': ((255, 224, 255), (255, 112, 200), (176, 48, 144)), 'bomb': ((228, 255, 208), (112, 232, 80), (40, 152, 48))}


def build_gems():
    for name, (light, fill, shade) in GEMS.items():
        colors = {'#': (0, 0, 0), 'L': light, 'F': fill, 'S': shade}
        img, _ = canvas(13, 13)
        for y, row in enumerate(GEM_STAR.split('\n')):
            for x, char in enumerate(row):
                if char in colors:
                    img.putpixel((x, y), colors[char] + (255,))
        save(img, 'gems', name + '.png')


def build_portraits():
    for who, faces in FACES.items():
        for outfit in CHARACTERS[who][1]:
            for face in faces:
                save(portrait(who, outfit, face), 'portraits', '%s_%s_%s.png' % (who, outfit, face))
    for boss, (folder, faces) in BOSS_FACES.items():
        for i, face in enumerate(faces):
            img = sprite('portraits/%s/%s' % (folder, face))
            if i == 0:
                save(img, 'portraits', boss + '.png')
            if '_' in face:
                save(img, 'portraits', boss + '_' + face.split('_')[-1] + '.png')


def build_sounds():
    for src, dst in SOUNDS.items():
        path = os.path.join(SHARED, 'sounds', 'danmaku', dst + '.ogg')
        # el vorbis nativo de este ffmpeg solo hace estereo. Con silencio hasta 0,15 s: un sonido de 20 ms (ui/letter) se quedaba en
        # cero muestras al comprimirlo, el motor no lo daba nunca por acabado y cada letra del dialogo gastaba uno de sus 32 canales:
        # al empezar la pelea ya no sonaba nada mas (19/12)
        subprocess.run([FFMPEG, '-y', '-loglevel', 'error', '-i', tod('sfx/' + src + '.wav', 'assets/audio'), '-af', 'apad=whole_dur=0.15',
                        '-ac', '2', '-c:a', 'vorbis',
                        '-strict', '-2', '-b:a', '96k', path], check=True)
        written.append(path)


def main():
    build_bullets(build_patterns())
    build_characters()
    build_enemies()
    build_bits()
    sheet, xml = pack(list(frames))
    save(sheet, 'sprites.png')
    path = os.path.join(OUT, 'sprites.xml')
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write(xml)
    written.append(path)
    print('atlas: %d fotogramas, %dx%d' % (len(frames), *sheet.size))
    build_levels()
    build_effects()
    build_gems()
    build_portraits()
    build_sounds()
    for build in BUILDS:
        if os.path.isdir(build):
            for p in written:
                dst = os.path.join(build, os.path.relpath(p, SHARED))
                os.makedirs(os.path.dirname(dst), exist_ok=True)
                shutil.copyfile(p, dst)
            print('->', build)
    print('%d archivos' % len(written))


if __name__ == '__main__':
    main()
