"""Importa canciones de Doki Doki Takeover Plus (motor propio derivado de Kade; codigo en GitHub, Apache-2.0).

Uso:  python tools/ports/ddto.py [carpeta assets del mod]   (por defecto <MODS>/doki-doki-takeover-plus/assets)

La logica (escenarios, cambios por paso, camara, notas markov, HUD) esta en source/PlayState.hx del codigo publico
(https://github.com/Team-TBD-Studio/Doki-Doki-Takeover); aqui la hace DDTOStage.hx (+ objects/DDTOHUD.hx).
Este script deja, para cada cancion de SONGS:
  assets/base_game/shared/data/<cancion>/<cancion>-hard.json   chart de Kade pasado a Psych 1.0 (ver convert_chart)
  assets/base_game/shared/data/<cancion>/ddto.json             rotulo del mod (meta.json: nombre, artista, icono)
  assets/base_game/songs/<cancion>/Inst.ogg y Voices.ogg
y lo comun:
  personajes ddto-* (atlas reempaquetados sin perdida: solo las animaciones que usan), iconos (tres caras)
  escenarios ddto-school y ddto-school-evil (JSON e imagenes en images/ddto/)
  flechas pixel (pixelUI/ddto/: las normales y las markov), calificaciones pixel (ddtoUI/), chispazos con su .json
  HUD: healthBar y timeBar del mod, fuentes Aller y Riffic, musica y sonidos del game over
  assets/base_game/shared/weeks/fp_ddto.json

Conversion del chart (Kade -> Psych 1.0):
  - notas: la columna pasa a la de Psych (0-3 BF, 4-7 rival) segun mustHitSection, como Song.convert.
  - tipos (notes[n][3], numeros): 1 -> "Alt Animation"; 2 -> "DDTO Markov" (tocarla mata; la hace el escenario).
  - secciones: altAnim, mustHitSection y lengthInSteps (16 -> sectionBeats 4) se quedan; centeredcamera, milfZoom y
    noteSwap se copian tal cual a la seccion (los lee el escenario con Reflect: camara al centro, golpe de zoom en cada
    pulso, notas pixel en Glitcher).
  - las secciones altAnim con un rival que tiene "idle-alt" llevan el evento "Alt Idle Animation" (Kade bailaba con
    dance(altAnim)).
  - los cambios de personaje que el mod hace por codigo (evilswap de Your Demise) van como eventos "Change Character".
"""
import os
import re
import sys
import tempfile

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # tools/ports
from mods_root import mod_dir  # noqa: E402
import codename as cn  # noqa: E402
import atlas_tools as at  # noqa: E402
import texture_fit as tf  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = sys.argv[1] if len(sys.argv) > 1 else mod_dir('doki-doki-takeover-plus') + '/assets'
SHARED = os.path.join(ROOT, 'assets', 'base_game', 'shared')
SONGS_DIR = os.path.join(ROOT, 'assets', 'base_game', 'songs')
FONTS = os.path.join(ROOT, 'assets', 'fonts')
LISTS = os.path.join(ROOT, 'assets', 'shared')

# personajes del mod -> nombre aqui
CHARS = {
    'pixelbf-new': 'ddto-bf-pixel',
    'pixelbfangry-new': 'ddto-bf-pixel-angry',
    'bf-pixel-dead': 'ddto-bf-pixel-dead',
    'gameover-generic': 'ddto-doki-dead',
    'gf-pixel': 'ddto-gf-pixel',
    'nogf-pixel': 'ddto-nogf-pixel',
    'monika-pixelnew': 'ddto-monika-pixel',
    'monika-angry': 'ddto-monika-angry',
    'playablesenpai': 'ddto-senpai',
    'duetnew': 'ddto-duet',
    # festival
    'bf-doki': 'ddto-bf',
    'gf-realdoki': 'ddto-gf',
    'natsuki': 'ddto-natsuki',
    'sayori': 'ddto-sayori',
    'yuri': 'ddto-yuri',
    'monika': 'ddto-monika',
    # Epiphany: Monika grande, con vestido (la de la letra, que muere ella misma) y la de su game over
    'bigmonika': 'ddto-bigmonika',
    'bigmonika-dress': 'ddto-bigmonika-dress',
    'bigmonika-dead': 'ddto-bigmonika-dead',
}
# Glitcher: en sus tramos pixel el mod pone a los tres pixel en el festival con otros desplazamientos (addcharacter con
# isPixelUI): copias del personaje con esos desplazamientos sumados
GLITCHER_PIXEL = {
    'pixelbf-new': ('ddto-bf-pixel-glitcher', (141, 160)),
    'monika-pixelnew': ('ddto-monika-pixel-glitcher', (156, -74)),
    'gf-pixel': ('ddto-gf-pixel-glitcher', (275, 272)),
}
# desplazamientos que el mod suma en codigo al poner al rival (addcharacter, PlayState.hx ~4175): Monika pixel (y Senpai)
# +150/+10; Monika mayor +15/+10 y, como solo sale en la version 1 de schoolEvilEX, otros 300 a la derecha y 69 arriba.
# (El "duet" +150/+30 no cuenta: el switch del mod mira "duet" y el personaje de Poems n' Thorns es "duetnew".)
POSITION_EXTRA = {'monika-pixelnew': (150, 10), 'monika-angry': (15 + 300, 10 - 69)}
# animaciones que estas canciones no usan (la cuenta atras y el cuello roto de GF, el "hmph" de Natsuki, el "sayonara"
# de Sayori, la respiracion de Yuri, el temblor de BF): fuera del atlas y del JSON
DROP_ANIMS = {
    'gf-realdoki': ('countdownThree', 'countdownTwo', 'countdownOne', 'countdownGo', 'necksnap'),
    'natsuki': ('hmmph',),
    'sayori': ('nara',),
    'yuri': ('breath',),
    'bf-doki': ('scared',),
}
# icono del mod -> nombre aqui (icon-<nombre>.png)
ICONS = {
    'bf-pixel': 'ddto-bf-pixel',
    'gf': 'ddto-gf',
    'monika-pixelnew': 'ddto-monika-pixel',
    'monika-angrynew': 'ddto-monika-angry',
    'senpai': 'ddto-senpai',
    'duet': 'ddto-duet',
    'bf': 'ddto-bf',
    'natsuki': 'ddto-natsuki',
    'sayori': 'ddto-sayori',
    'yuri': 'ddto-yuri',
    'monika': 'ddto-monika',
    'bigmonika': 'ddto-bigmonika',
    'pen-pixel': 'ddto-pen-pixel',
    'pen-demise': 'ddto-pen-demise',
    'pen': 'ddto-pen',
}

# escenario del mod -> (nombre aqui, posiciones de los personajes con los desplazamientos que el mod suma en codigo)
# school: BF +200,+220 y GF +180,+300 (addcharacter de PlayState.hx); schoolEvilEX en su version 0 igual para BF.
STAGES = {
    'school': 'ddto-school',
    'schoolEvilEX': 'ddto-school-evil',
    'dokifestival': 'ddto-festival',
    'dokiglitcher': 'ddto-glitcher',
    'clubroomevil': 'ddto-epiphany',
}

# (carpeta del mod, titulo aqui). Orden de la semana de Freeplay: el de la historia del mod.
SONGS = [
    ('high school conflict', 'High School Conflict'),
    ('your reality', 'Your Reality'),
    ('poems n thorns', "Poems n' Thorns"),
    ('your demise', 'Your Demise'),
    ('beathoven (natsuki mix)', 'Beathoven (Natsuki Mix)'),
    ("it's complicated (sayori mix)", "It's Complicated (Sayori Mix)"),
    ('crucify (yuri mix)', 'Crucify (Yuri Mix)'),
    ('glitcher (monika mix)', 'Glitcher (Monika Mix)'),
    ('epiphany', 'Epiphany'),
    ('epiphany', 'Epiphany (Lyrics)'),
]
# Epiphany con letra: la dificultad "hard" del mod (storyDifficulty 2): su chart, Monika con vestido, las voces con letra
# (Voices_Lyrics) y la letra en pantalla (lyrics.txt, "paso::frase")
VARIANTS = {
    'Epiphany (Lyrics)': {'chart': 'epiphany-hard', 'player2': 'bigmonika-dress', 'voices': 'Voices_Lyrics',
                          'lyrics': True},
}
# game over por cancion (killPlayer y GameOverSubstate del mod): en Epiphany muere Monika grande donde esta ella
GAME_OVER_SONG = {
    'Epiphany': ('ddto-bigmonika-dead', 'ddto/fnf_loss_sfx-bigmonika'),
    'Epiphany (Lyrics)': ('ddto-bigmonika-dress', 'ddto/fnf_loss_sfx-bigmonika'),
}
# rotulo de las del festival ("playManually" en su meta.json): entra y sale en estos pasos (stepHit del mod)
META_STEPS = {
    'beathoven (natsuki mix)': (192, 252),
    "it's complicated (sayori mix)": (260, 320),
    'crucify (yuri mix)': (128, 192),
    'glitcher (monika mix)': (64, 128),
}
# Glitcher: gopixel() y becomefumo() del mod, por paso
GLITCHER_PIXEL_STEPS = [576, 1088, 1360, 1392, 1424, 1456]
GLITCHER_NORMAL_STEPS = [832, 1343, 1376, 1408, 1440, 1472]
WEEK_COLOR = [255, 184, 227]  # el rosa de Monika

# game over por BF de la cancion: (personaje, sonido). El "bf" del mod (bf-doki) muere con el BF de siempre; aqui, con la papelera de DDLC que el mod
# trae para los personajes sin muerte propia (gameover-generic; el usuario pidio el de DDLC, 27/12/2026)
GAME_OVER = {
    'pixelbf-new': ('ddto-bf-pixel-dead', 'ddto/fnf_loss_sfx-pixel'),
    'pixelbfangry-new': ('ddto-bf-pixel-dead', 'ddto/fnf_loss_sfx-pixel'),
    'playablesenpai': ('ddto-senpai', 'ddto/fnf_loss_sfx-senpai'),
    'bf-doki': ('ddto-doki-dead', 'ddto/fnf_loss_sfx-doki'),
}

# cambios de personaje que el mod hace por codigo, por paso: (paso, 'Dad'|'BF', personaje del mod)
CODE_SWAPS = {
    # evilswap(1) a los 328 y 1640, evilswap(0) a los 840 (stepHit de PlayState.hx)
    'your demise': [(328, 'Dad', 'ddto-monika-angry'), (840, 'Dad', 'ddto-monika-pixel'), (1640, 'Dad', 'ddto-monika-angry')],
    # Glitcher: los tres pasan a pixel y vuelven
    'glitcher (monika mix)': sorted(
        [(st, who, name) for st in GLITCHER_PIXEL_STEPS for who, name in
         (('GF', 'ddto-gf-pixel-glitcher'), ('Dad', 'ddto-monika-pixel-glitcher'), ('BF', 'ddto-bf-pixel-glitcher'))] +
        [(st, who, name) for st in GLITCHER_NORMAL_STEPS for who, name in
         (('GF', 'ddto-gf'), ('Dad', 'ddto-monika'), ('BF', 'ddto-bf'))]),
}

report = []


def src(*parts):
    return os.path.join(SRC, *parts)


def dst(*parts):
    return os.path.join(SHARED, *parts)


def song_path(title):
    """Como Paths.formatToSongPath."""
    path = re.sub(r"[~&;:<>#\s]", '-', title)
    return re.sub(r"[.,'\"%?!]", '', path).strip().lower()


# ------------------------------------------------------------------ personajes
def write_character(mod_name):
    data = cn.read_json(src('data', 'characters', mod_name + '.json'))
    out = CHARS[mod_name]
    image = data['image']
    data['animations'] = [a for a in data['animations'] if a['anim'] not in DROP_ANIMS.get(mod_name, ())]
    # con el primer fotograma del atlas, aunque no se use: Psych mide con el al personaje (Yuri: la camara, 18 px mas alta)
    keep = sorted({a['name'] for a in data['animations']} | {tf.read_sparrow(src('images', image + '.xml'))[0]['name']})
    key = 'characters/ddto/' + out
    info = at.repack_sparrow(src('images', image + '.png'), src('images', image + '.xml'),
                             dst('images', key + '.png'), dst('images', key + '.xml'), keep=keep, compress_level=6)
    report.append(at.describe(out, info))
    for k in ('costumes', 'costumelist', 'gameover_character', 'death_sound', 'win_sound'):
        data.pop(k, None)
    data['image'] = key
    data['healthicon'] = ICONS[data['healthicon']]
    extra = POSITION_EXTRA.get(mod_name)
    if extra:
        data['position'] = [data['position'][0] + extra[0], data['position'][1] + extra[1]]
    data.setdefault('vocals_file', '')
    cn.write_json(dst('characters', out + '.json'), data)
    cn.add_to_list(os.path.join(LISTS, 'data', 'characterList.txt'), out)


def write_glitcher_variants():
    for mod_name, (out, (dx, dy)) in GLITCHER_PIXEL.items():
        data = cn.read_json(dst('characters', CHARS[mod_name] + '.json'))
        data['position'] = [data['position'][0] + dx, data['position'][1] + dy]
        cn.write_json(dst('characters', out + '.json'), data)
        cn.add_to_list(os.path.join(LISTS, 'data', 'characterList.txt'), out)


def write_icons():
    for mod_name, out in ICONS.items():
        cn.copy_file(src('images', 'icons', 'icon-%s.png' % mod_name), dst('images', 'icons', 'icon-%s.png' % out))


# ------------------------------------------------------------------ escenarios
def write_stages():
    weeb = src('week6', 'images', 'weeb')
    out = dst('images', 'ddto', 'weeb')
    for name in ('weebSky', 'weebSchool', 'weebStreet', 'weebTreesBack', 'weebTrees', 'FinaleBG_1', 'FinaleBG_2', 'FinaleFG'):
        cn.copy_file(os.path.join(weeb, name + '.png'), os.path.join(out, name + '.png'))
    cn.copy_file(os.path.join(weeb, 'weebTrees.txt'), os.path.join(out, 'weebTrees.txt'))
    for name in ('petals', 'bgFreaks', 'animatedEvilSchool'):
        cn.copy_file(os.path.join(weeb, name + '.png'), os.path.join(out, name + '.png'))
        cn.copy_xml(os.path.join(weeb, name + '.xml'), os.path.join(out, name + '.xml'))
    # HomeStatic: 12 fotogramas de 1920x1080 estirados a la pantalla (1280x720): a 2/3 no pierde nada
    fit = tf.fit_sparrow(src('doki', 'images', 'HomeStatic.png'), src('doki', 'images', 'HomeStatic.xml'),
                         dst('images', 'ddto', 'HomeStatic.png'), dst('images', 'ddto', 'HomeStatic.xml'), 2 / 3)
    report.append(tf.describe('HomeStatic', fit))

    school = cn.read_json(src('data', 'stages', 'school.json'))
    bf, gf, dad = school['boyfriend'], school['girlfriend'], school['opponent']
    common = {'directory': '', 'isPixelStage': True, 'stageUI': 'ddto-pixel', 'hide_girlfriend': False,
              'camera_boyfriend': [0, 0], 'camera_opponent': [0, 0], 'camera_girlfriend': [0, 0], 'camera_speed': 1}
    cn.write_json(dst('stages', 'ddto-school.json'), dict(common, defaultZoom=school['defaultZoom'],
                                                          boyfriend=[bf[0] + 200, bf[1] + 220],
                                                          girlfriend=[gf[0] + 180, gf[1] + 300],
                                                          opponent=dad))
    evil = cn.read_json(src('data', 'stages', 'schoolEvilEX.json'))
    bf, gf, dad = evil['boyfriend'], evil['girlfriend'], evil['opponent']
    # GF no sale en Your Demise (su chart no la trae: en el mod era "gf" detras del fondo negro): oculta
    cn.write_json(dst('stages', 'ddto-school-evil.json'), dict(common, defaultZoom=evil['defaultZoom'],
                                                               hide_girlfriend=True,
                                                               boyfriend=[bf[0] + 200, bf[1] + 220],
                                                               girlfriend=gf, opponent=dad))
    # festival (dokifestival / dokiglitcher): el MainBG y compania a x1,6; las luces, reempaquetadas sin perdida (se ven
    # a x1,6); las Dokis del fondo, reducidas a 0,7 (el tamano al que las pone el mod)
    fest = src('doki', 'images', 'festival')
    for name in ('FarBack', 'MainBG', 'FestivalBanner', 'DesksFestival'):
        cn.copy_file(os.path.join(fest, name + '.png'), dst('images', 'ddto', 'festival', name + '.png'))
    for name in ('lights_back', 'lights_front'):
        info = at.repack_sparrow(os.path.join(fest, name + '.png'), os.path.join(fest, name + '.xml'),
                                 dst('images', 'ddto', 'festival', name + '.png'),
                                 dst('images', 'ddto', 'festival', name + '.xml'), compress_level=6)
        report.append(at.describe(name, info))
    for name in ('monika', 'sayori', 'natsuki', 'protag', 'yuri'):
        fit = tf.fit_sparrow(src('doki', 'images', 'bgdoki', name + '.png'), src('doki', 'images', 'bgdoki', name + '.xml'),
                             dst('images', 'ddto', 'bgdoki', name + '.png'), dst('images', 'ddto', 'bgdoki', name + '.xml'), 0.7)
        report.append(tf.describe('bgdoki/' + name, fit))
    for mod_name in ('dokifestival', 'dokiglitcher'):
        data = cn.read_json(src('data', 'stages', mod_name + '.json'))
        cn.write_json(dst('stages', STAGES[mod_name] + '.json'), dict(common, defaultZoom=data['defaultZoom'],
                                                                     isPixelStage=False, stageUI='ddto',
                                                                     boyfriend=data['boyfriend'],
                                                                     girlfriend=data['girlfriend'],
                                                                     opponent=data['opponent']))

    # clubroomevil (Epiphany): el cielo, las nubes y la sala a tamano original; el popup de "borrar" (844 fotogramas)
    # reempaquetado sin perdida
    big = src('doki', 'images', 'bigmonika')
    for name in ('Sky', 'Clouds', 'mask', 'BG', 'WindowLight', 'lights', 'FG'):
        cn.copy_file(os.path.join(big, name + '.png'), dst('images', 'ddto', 'bigmonika', name + '.png'))
    info = at.repack_sparrow(os.path.join(big, 'bigika_delete.png'), os.path.join(big, 'bigika_delete.xml'),
                             dst('images', 'ddto', 'bigmonika', 'bigika_delete.png'),
                             dst('images', 'ddto', 'bigmonika', 'bigika_delete.xml'))
    report.append(at.describe('bigika_delete', info))
    cn.copy_file(src('images', 'scrollingBG.png'), dst('images', 'ddto', 'scrollingBG.png'))
    data = cn.read_json(src('data', 'stages', 'clubroomevil.json'))
    # addcharacter del mod en clubroomevil: Monika a (340, -139); sin GF ni BF a la vista
    cn.write_json(dst('stages', 'ddto-epiphany.json'), dict(common, defaultZoom=data['defaultZoom'], isPixelStage=False,
                                                            stageUI='ddto', hide_girlfriend=True,
                                                            boyfriend=data['boyfriend'], girlfriend=data['girlfriend'],
                                                            opponent=[340, -139]))

    for name in STAGES.values():
        cn.add_to_list(os.path.join(LISTS, 'data', 'stageList.txt'), name)


# ------------------------------------------------------------------ interfaz
def write_markov_atlas():
    import xml.etree.ElementTree as ET
    tree = ET.parse(src('images', 'NOTE_assets.xml'))
    root = tree.getroot()
    for sub in list(root):
        name = sub.get('name', '')
        if name.startswith('markov '):
            sub.set('name', name[len('markov '):])
        elif not name.startswith(('arrow', 'left ', 'down ', 'up ', 'right ')):
            root.remove(sub)  # las normales fuera (mismos nombres)
    root.set('imagePath', 'NOTE_assets-markov.png')
    os.makedirs(dst('images', 'ddto'), exist_ok=True)
    tree.write(dst('images', 'ddto', 'NOTE_assets-markov.xml'), encoding='utf-8', xml_declaration=True)
    cn.copy_file(src('images', 'NOTE_assets.png'), dst('images', 'ddto', 'NOTE_assets-markov.png'))


def write_ui():
    pixel = src('shared', 'images', 'pixelUI')
    # flechas pixel: el mod trae 6 filas (la sexta, las markov); Psych lee 5 (4 x 5 de 17 px)
    notes = Image.open(os.path.join(pixel, 'NOTE_assets.png')).convert('RGBA')
    w, h = notes.size
    cell = h // 6
    normal = notes.crop((0, 0, w, cell * 5))
    os.makedirs(dst('images', 'pixelUI', 'ddto'), exist_ok=True)
    normal.save(dst('images', 'pixelUI', 'ddto', 'NOTE_assets.png'))
    markov = normal.copy()
    markov.paste(notes.crop((0, cell * 5, w, cell * 6)), (0, cell))  # la fila de las notas (4-7) con las markov
    markov.save(dst('images', 'pixelUI', 'ddto', 'NOTE_assets-markov.png'))
    # flechas normales (las del festival): sus prefijos son los de siempre
    cn.copy_file(src('images', 'NOTE_assets.png'), dst('images', 'ddto', 'NOTE_assets.png'))
    cn.copy_xml(src('images', 'NOTE_assets.xml'), dst('images', 'ddto', 'NOTE_assets.xml'))
    for out in ('NOTE_assetsENDS', 'NOTE_assets-markovENDS'):
        cn.copy_file(os.path.join(pixel, 'NOTE_assetsENDS.png'), dst('images', 'pixelUI', 'ddto', out + '.png'))
    # calificaciones y numeros pixel (stageUI "ddto-pixel" -> ddtoUI/<nombre>-pixel.png)
    # y las normales del festival ("Doki!!"; stageUI "ddto" -> ddtoUI/<nombre>.png)
    for name in ['sick', 'good', 'bad', 'shit', 'combo'] + ['num%d' % i for i in range(10)]:
        cn.copy_file(os.path.join(pixel, name + '-pixel.png'), dst('images', 'ddtoUI', name + '-pixel.png'))
        cn.copy_file(src('images', name + '.png'), dst('images', 'ddtoUI', name + '.png'))
    # chispazos: pixel (43 px a x6) y normales (376 px), donde los ponia el mod (NoteSplash.hx)
    for name, scale, frame, centre in (('pixel_Splash', 6, 43, 44.1), ('NOTE_splashes_doki', 1, 376, 50.2)):
        cn.copy_file(src('images', name + '.png'), dst('images', 'ddto', name + '.png'))
        cn.copy_xml(src('images', name + '.xml'), dst('images', 'ddto', name + '.xml'))
        write_splash_json(dst('images', 'ddto', name + '.json'), scale, frame, centre)
    # pausa (PauseSubState.hx del mod): musica, panel y logo de la izquierda; el logo, a la mitad (el mod lo ponia a 0,5)
    cn.convert_audio(src('music', 'disco.ogg'), dst('music', 'ddto', 'disco.ogg'))
    cn.copy_file(src('images', 'Credits_LeftSide.png'), dst('images', 'ddto', 'pause', 'Credits_LeftSide.png'))
    fit = tf.fit_sparrow(src('images', 'DDLCStart_Screen_Assets.png'), src('images', 'DDLCStart_Screen_Assets.xml'),
                         dst('images', 'ddto', 'pause', 'DDLCStart_Screen_Assets.png'),
                         dst('images', 'ddto', 'pause', 'DDLCStart_Screen_Assets.xml'), 0.5)
    report.append(tf.describe('DDLCStart_Screen_Assets', fit))
    # HUD: barras del mod
    for name in ('healthBar', 'timeBar'):
        cn.copy_file(src('images', name + '.png'), dst('images', 'ddto', name + '.png'))
    cn.copy_file(src('fonts', 'Aller_Rg.ttf'), os.path.join(FONTS, 'ddto-aller.ttf'))
    cn.copy_file(src('fonts', 'riffic.ttf'), os.path.join(FONTS, 'ddto-riffic.ttf'))
    cn.copy_file(src('fonts', 'HKGrotesk-Bold.otf'), os.path.join(FONTS, 'ddto-grotesk.otf'))  # la letra de Epiphany
    # Epiphany: el susto del 5 % al tocar una markov
    cn.convert_audio(src('shared', 'sounds', 'JarringMonikaSound.ogg'), dst('sounds', 'ddto', 'JarringMonikaSound.ogg'))
    # flechas markov normales (Epiphany): sus fotogramas "markov ..." con el nombre de los normales
    write_markov_atlas()
    # game over: musica y sonidos del mod
    for name in ('gameOver', 'gameOverEnd', 'gameOver-pixel', 'gameOverEnd-pixel'):
        cn.convert_audio(src('shared', 'music', name + '.ogg'), dst('music', 'ddto', name + '.ogg'))
    for name in ('fnf_loss_sfx-pixel', 'fnf_loss_sfx-senpai', 'fnf_loss_sfx-doki', 'fnf_loss_sfx-bigmonika'):
        cn.convert_audio(src('shared', 'sounds', 'gameover', name + '.ogg'), dst('sounds', 'ddto', name + '.ogg'))


def write_splash_json(path, scale, frame, centre):
    """Config de Psych 1.0 para los chispazos, con el centro donde lo ponia el mod.

    El mod: pixel en (nota + 100) con escala 6, updateHitbox y offset del 30 % del ancho: centro en nota + 44,1;
    normal en (nota - 25) con offset del 30 %: centro en nota + 50,2. Psych pone el sprite en (flecha - 106,4,
    flecha - 112) con offset (10 + x, 10 + y) y escala alrededor del centro del fotograma: el centro cae en
    flecha - 116,4 - x + fotograma / 2 (y en vertical, -122). allowPixel en falso: el sombreador de Psych pixelaria
    un dibujo que ya es pixel (bloques de 6 texeles); el suavizado lo quita DDTOStage."""
    off_x = round(frame / 2 - 116.4 - centre, 1)
    off_y = round(frame / 2 - 122 - centre, 1)
    anims = {}
    for i, color in enumerate(('purple', 'blue', 'green', 'red')):
        anims[color] = {'name': color, 'noteData': i, 'prefix': 'note splash %s' % color, 'indices': [],
                        'offsets': [off_x, off_y], 'fps': [22, 26]}
    cn.write_json(path, {'animations': anims, 'scale': scale, 'allowRGB': False, 'allowPixel': False,
                         'rgb': None})


# ------------------------------------------------------------------ canciones
def convert_chart(song, folder):
    """Kade (wrapper "song") -> Psych 1.0 (psych_v1_convert)."""
    rival = song['player2']
    rival_alt_idle = any(a['anim'] == 'idle-alt' for a in cn.read_json(src('data', 'characters', rival + '.json'))['animations'])
    events = []
    step_ms = []  # inicio de cada seccion en ms
    bpm = song['bpm']
    t = 0.0
    sections = []
    last_alt = False
    for sec in song['notes']:
        if sec.get('changeBPM') and sec.get('bpm'):
            bpm = sec['bpm']
        steps = sec.get('lengthInSteps', 16)
        new_notes = []
        for n in sec['sectionNotes']:
            hit = sec['mustHitSection'] if n[1] < 4 else not sec['mustHitSection']
            col = n[1] % 4 + (0 if hit else 4)
            kind = n[3] if len(n) > 3 else 0
            kind = {0: '', 1: 'Alt Animation', 2: 'DDTO Markov'}.get(kind, kind) if not isinstance(kind, str) else kind
            new_notes.append([n[0], col, n[2], kind] if kind else [n[0], col, n[2]])
        new = {'sectionNotes': new_notes, 'sectionBeats': steps / 4, 'mustHitSection': sec['mustHitSection'],
               'altAnim': bool(sec.get('altAnim')), 'gfSection': bool(sec.get('gfSection'))}
        for flag in ('centeredcamera', 'milfZoom', 'noteSwap'):
            if sec.get(flag):
                new[flag] = True
        if sec.get('changeBPM'):
            new['changeBPM'] = True
            new['bpm'] = sec['bpm']
        alt = bool(sec.get('altAnim'))
        if rival_alt_idle and alt != last_alt:
            events.append([round(t, 3), [['Alt Idle Animation', 'Dad', '-alt' if alt else '']]])
        last_alt = alt
        sections.append(new)
        step_ms.append((t, bpm))
        t += steps * 60000 / bpm / 4
    for step, who, char in CODE_SWAPS.get(folder, []):
        sec_i, rest = divmod(step, 16)
        start, sec_bpm = step_ms[sec_i]
        events.append([round(start + rest * 60000 / sec_bpm / 4 - 1, 3), [['Change Character', who, char]]])
    events.sort(key=lambda e: e[0])
    return {
        'song': None,  # lo pone write_song
        'notes': sections,
        'events': events,
        'bpm': song['bpm'],
        'speed': song['speed'],
        'needsVoices': song.get('needsVoices', True),
        'offset': song.get('offset', 0),  # el mod: songPosition = musica + offset, como Psych
        'format': 'psych_v1_convert',
    }


def write_song(folder, title):
    path = song_path(title)
    var = VARIANTS.get(title, {})
    kade = cn.read_json(src('data', 'songs', folder, var.get('chart', folder) + '.json'))['song']
    if 'player2' in var:
        kade['player2'] = var['player2']
    if kade['player1'] == 'bf':  # Epiphany: el "bf" del mod es el mismo BF que el del festival (bf-doki); no se ve
        kade['player1'] = 'bf-doki'
    meta = cn.read_json(src('data', 'songs', folder, 'meta.json'))['song']
    chart = convert_chart(kade, folder)
    pixel = kade.get('noteStyle') == 'pixel'
    gf = kade.get('gfVersion') or 'gf-pixel'
    chart.update({
        'song': title,
        'stage': STAGES[kade['stage']],
        'player1': CHARS[kade['player1']],
        'player2': CHARS[kade['player2']],
        'gfVersion': CHARS[gf],
        'arrowSkin': 'ddto/NOTE_assets',  # pixel: pixelUI/ddto/; normal: images/ddto/
        'splashSkin': 'ddto/pixel_Splash' if pixel else 'ddto/NOTE_splashes_doki',
        'disableNoteRGB': True,
        # el game over del mod: el personaje y el sonido del BF de la cancion y su musica ("-pixel" solo con Senpai)
        'gameOverChar': GAME_OVER_SONG.get(title, GAME_OVER[kade['player1']])[0],
        'gameOverSound': GAME_OVER_SONG.get(title, GAME_OVER[kade['player1']])[1],
        'gameOverLoop': 'ddto/gameOver-pixel' if kade['player1'] == 'playablesenpai' else 'ddto/gameOver',
        'gameOverEnd': 'ddto/gameOverEnd-pixel' if kade['player1'] == 'playablesenpai' else 'ddto/gameOverEnd',
    })
    # secciones vacias despues del audio fuera (Epiphany trae 2237, la cancion dura 208)
    inst = src('songs', folder, 'Inst.ogg')
    end_ms = cn.probe(inst)['duration'] * 1000
    t, kept = 0.0, []
    for sec in chart['notes']:
        if t >= end_ms and not sec['sectionNotes']:
            break
        kept.append(sec)
        t += sec['sectionBeats'] * 60000 / (sec['bpm'] if sec.get('changeBPM') else kade['bpm'])
    chart['notes'] = kept
    cn.write_json(dst('data', path, path + '-hard.json'), chart)
    if var.get('lyrics'):
        cn.copy_file(src('data', 'songs', folder, 'lyrics.txt'), dst('data', path, 'lyrics.txt'))
    pause = meta.get('pause', 'fumo')
    cn.copy_file(src('images', 'pause', pause + '.png'), dst('images', 'ddto', 'pause', pause + '.png'))
    cn.write_json(dst('data', path, 'ddto.json'), {
        'name': meta.get('name', title),
        'artist': meta.get('artist', ''),
        'icon': ICONS.get(meta.get('icon', 'pen'), 'ddto-pen'),
        'pause': pause,
        'metaSteps': list(META_STEPS[folder]) if folder in META_STEPS else None,
    })
    for name in ('Inst', 'Voices'):
        source = var.get('voices', 'Voices') if name == 'Voices' else name
        cn.convert_audio(src('songs', folder, source + '.ogg'), os.path.join(SONGS_DIR, path, name + '.ogg'))
    # icono de Freeplay: el del rival
    return cn.read_json(dst('characters', chart['player2'] + '.json'))['healthicon']


def main():
    for mod_name in CHARS:
        write_character(mod_name)
    write_glitcher_variants()
    write_icons()
    write_stages()
    write_ui()
    week = []
    for folder, title in SONGS:
        week.append([title, write_song(folder, title), WEEK_COLOR])
    cn.write_json(dst('weeks', 'fp_ddto.json'), {
        'songs': week, 'weekCharacters': ['', 'bf', 'gf'], 'weekBackground': 'stage', 'weekBefore': '',
        'storyName': 'Doki Doki Takeover', 'weekName': 'Doki Doki Takeover', 'startUnlocked': True,
        'difficulties': '', 'hideStoryMode': True, 'hideFreeplay': False,
    })
    print('\n'.join(report))
    print('%d canciones. Falta registrar fp_ddto en weekList.txt (lo hace quien compila).' % len(SONGS))


if __name__ == '__main__':
    main()
