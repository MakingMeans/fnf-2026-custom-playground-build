"""Importa canciones de Hit Single (build "carti dropped", motor propio derivado de Psych; carpeta content/<semana>).

Uso:  python tools/ports/hit_single.py [carpeta content del mod]   (por defecto <MODS>/hit-single/content)

Hoy: **Ursed** (semana ISAAC), **Let There Be Light** (semana LTBL, write_ltbl) y **Silly Billy** (semana YOURSELF,
write_silly_billy). Ursed deja:
  assets/base_game/shared/data/ursed/ursed-hard.json       chart (el unico del mod, "Normal") con sus eventos dentro
  assets/base_game/songs/ursed/Inst.ogg y Voices.ogg
  assets/base_game/shared/stages/hit-single-isaac.json
  assets/base_game/shared/images/hit-single/isaac/         fondo, sombras, flechas, chispazos e interfaz de papel
  assets/base_game/shared/images/characters/hit-single/    BF, GF y "the Ursed" de la semana (a su tamano: ~40 MB)
  assets/base_game/shared/characters/hit-single-*.json, iconos icon-hit-single-*.png
  assets/base_game/shared/sounds/hit-single/isaac/         quejidos y muerte de Isaac
  assets/fonts/hit-single-*.ttf                            las dos fuentes de su HUD
  assets/base_game/shared/weeks/fp_hit_single.json
Lo que hace su stages/isaac.hx (corazones, HUD de papel, muerte, camara por animacion) lo hace UrsedStage.hx.

Eventos del motor del mod que Psych 1.0 no tiene, renombrados para el escenario:
  "Set Property" beatsPerZoom N  ->  "Hit Single Bop" (N = cada cuantos pulsos bota la camara; 1111111111 = nunca)
  "" cutDie                      ->  "Hit Single Cut" (la camara del juego se queda en negro al final)
Los "Set Property" de defaultCamZoom y los "Add Camera Zoom" son los de Psych. Es idempotente.

Let There Be Light deja (lo de su stages/ltbl.hx y scripts/menus/substates/VideoGO.hx, en LetThereBeLightStage.hx):
  assets/base_game/shared/data/let-there-be-light/let-there-be-light-hard.json   chart ("Normal", el unico)
  assets/base_game/songs/let-there-be-light/Inst.ogg y Voices.ogg
  assets/base_game/shared/stages/hit-single-ltbl.json
  assets/base_game/shared/images/hit-single/ltbl/          fondos de las dos fases, fuego, logo y las dos muertes
  assets/base_game/shared/images/characters/hit-single/ltbl/   Mega Man y Dust Man de las dos fases (tal cual)
  assets/base_game/shared/characters/hit-single-{megaman,dustman}[-2].json, iconos icon-hit-single-*light.png
  assets/base_game/shared/sounds/hit-single/ltbl/          golpe y muerte
  assets/videos/hit-single/ltbl/                           la escena de la mitad y los tres del game over
La imagen LetThereBeRemaster-downscroll.png de la semana no la usa ningun script: no se copia.

Silly Billy deja (lo de su stages/billy.hxs y songs/silly-billy/healthbar.hxs, en SillyBillyStage.hx):
  assets/base_game/shared/data/silly-billy/silly-billy-hard.json   chart (Hard, como las otras); los eventos sin nombre de su script
      pasan a "Silly Billy" (zoomin, hurt, setZoom, removeLock) y su "Set Zoom" a "Hit Single Set Zoom"
  assets/base_game/songs/silly-billy/Inst.ogg y Voices.ogg
  assets/base_game/shared/stages/hit-single-billy.json
  assets/base_game/shared/images/hit-single/billy/          espejo (entero y roto), suelo y primer plano (las tres piezas
      de bgAssets sueltas), vineta, franjas, la barra de vida y sus iconos y la letra (atlas de Animate)
  assets/base_game/shared/images/characters/hit-single/billy/   BF y los Lookalike (reempaquetados sin perdida)
  assets/base_game/shared/characters/hit-single-billy-*.json, iconos icon-hit-single-billy[-bf].png
  assets/base_game/shared/sounds/hit-single/billy/mirror_break.ogg, shaders/hit-single-blue.frag
  assets/fonts/hit-single-times.ttf, assets/videos/hit-single/billy/ (open y SO_STAY_FINAL, sin sonido)
Silly_clouds.png y Bar/Bar.png no los usa ningun script: no se copian.
"""
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # tools/ports
from mods_root import mod_dir  # noqa: E402
import codename as cn  # noqa: E402
import texture_fit as tf  # noqa: E402
import atlas_tools as at  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = sys.argv[1] if len(sys.argv) > 1 else mod_dir('hit-single') + '/content'
SHARED = os.path.join(ROOT, 'assets', 'base_game', 'shared')
SONGS_DIR = os.path.join(ROOT, 'assets', 'base_game', 'songs')
FONTS = os.path.join(ROOT, 'assets', 'fonts')
LISTS = os.path.join(ROOT, 'assets', 'shared')

# semana ISAAC
ISAAC = 'ISAAC'
STAGE = 'hit-single-isaac'
IMG = 'hit-single/isaac'
CHARS = {'bf': 'hit-single-bfsaac', 'gf': 'hit-single-gfsaac', 'theUrsed': 'hit-single-ursed'}
ICONS = {'hit-single-bfsaac': 'ui/bf icon', 'hit-single-ursed': 'ui/isaac icon'}  # los de su HUD
UI = ['brush', 'stats paper', 'hearts base', 'isaac icon', 'bf icon', 'basebase', 'gameover']
WEEK_COLOR = [146, 113, 253]  # weeks/bindied.json

# semana LTBL (Let There Be Light)
LTBL = 'LTBL'
LTBL_STAGE = 'hit-single-ltbl'
LTBL_IMG = 'hit-single/ltbl'
LTBL_CHARS = {'megaman': 'hit-single-megaman', 'dustman': 'hit-single-dustman',
              'm2': 'hit-single-megaman-2', 'd2': 'hit-single-dustman-2'}
LTBL_ICONS = {'megamanlight': 'hit-single-megamanlight', 'dustmanlight': 'hit-single-dustmanlight'}
LTBL_COLOR = [255, 0, 0]  # weeks/LTBL.json (color de la cancion)
# la muerte de antes de la escena solo sale en el game over, con la camara a 0,775: se reduce a eso (la de despues
# se ve a 1,125 y va entera). LetThereBeLightStage la dibuja a 1/0,775.
LTBL_PRE_DEATH = 0.775
LTBL_VIDEOS = ['scene', 'gameoverINTROFADE', 'gameoverLoop', 'gameoverEND']
VIDEOS = os.path.join(ROOT, 'assets', 'videos')

# Silly Billy (semana YOURSELF): stages/billy.hxs y songs/silly-billy/healthbar.hxs, en SillyBillyStage.hx
BILLY = 'YOURSELF'
BILLY_STAGE = 'hit-single-billy'
BILLY_IMG = 'hit-single/billy'
BILLY_CHARS = {'bfurself': 'hit-single-billy-bf', 'evilLookalike': 'hit-single-billy-evil',
               'bf-lookalike': 'hit-single-billy-small', 'transLookalike': 'hit-single-billy-shrink',
               'transLookalike2': 'hit-single-billy-grow'}  # p2exe no sale (y su imagen no esta en el mod)
BILLY_PIECES = {'Silly_floor': 'floor', 'Silly_idk_1': 'front', 'Silly_idk_2': 'corner'}
BILLY_VIDEOS = ['open', 'SO_STAY_FINAL']
BILLY_COLOR = [49, 176, 209]  # weeks/sillybill.json


def src(*parts):
    return os.path.join(SRC, *parts)


def dst(*parts):
    path = os.path.join(SHARED, *parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    return path


def make_icon(source, name):
    """Icono de Freeplay: el del HUD del mod, centrado en un cuadro de 150 (o mas) sin reescalar."""
    im = Image.open(source).convert('RGBA')
    side = max(150, im.size[0], im.size[1])
    out = Image.new('RGBA', (side, side), (0, 0, 0, 0))
    out.alpha_composite(im, ((side - im.size[0]) // 2, (side - im.size[1]) // 2))
    out.save(dst('images', 'icons', 'icon-%s.png' % name))


def write_character(week, mod_name):
    data = cn.read_json(src(week, 'characters', mod_name + '.json'))
    out = CHARS[mod_name]
    image = data['image'].split('/')[-1]
    key = 'characters/hit-single/' + image
    cn.copy_file(src(week, 'images', 'characters', image + '.png'), dst('images', key + '.png'))
    cn.copy_xml(src(week, 'images', 'characters', image + '.xml'), dst('images', key + '.xml'))
    data['image'] = key
    data['healthicon'] = out if out in ICONS else 'gf'
    data.setdefault('vocals_file', '')
    # "cameraOffset" de cada animacion (de su motor) se queda en el JSON: lo lee UrsedStage
    cn.write_json(dst('characters', out + '.json'), data)
    cn.add_to_list(os.path.join(LISTS, 'data', 'characterList.txt'), out)
    if out in ICONS:
        make_icon(src(week, 'images', ICONS[out] + '.png'), out)


def convert_events(events):
    out = []
    for time, lst in events:
        new = []
        for name, v1, v2 in lst:
            if name == 'Set Property' and v1 == 'beatsPerZoom':
                new.append(['Hit Single Bop', v2, ''])
            elif name == '' and v1 == 'cutDie':
                new.append(['Hit Single Cut', '', ''])
            else:
                new.append([name, v1, v2])
        out.append([time, new])
    return out


def write_ursed():
    week = ISAAC
    chart = cn.read_json(src(week, 'songs', 'ursed', 'ursed.json'))
    song = chart['song']
    song['song'] = 'Ursed'
    song['stage'] = STAGE
    song['player1'] = CHARS['bf']
    song['player2'] = CHARS['theUrsed']
    song['gfVersion'] = CHARS['gf']
    song.pop('player3', None)
    song['arrowSkin'] = IMG + '/noteskin'
    song['splashSkin'] = IMG + '/noteskinplash'
    song['disableNoteRGB'] = True  # sus flechas ya vienen pintadas
    song['events'] = convert_events(cn.read_json(src(week, 'songs', 'ursed', 'events.json'))['song']['events'])
    cn.write_json(dst('data', 'ursed', 'ursed-hard.json'), chart)
    for audio in ('Inst', 'Voices'):
        out = os.path.join(SONGS_DIR, 'ursed', audio + '.ogg')
        cn.convert_audio(src(week, 'songs', 'ursed', audio + '.ogg'), out)

    for name in CHARS:
        write_character(week, name)

    # escenario: fondo, sombras y la superposicion que su script crea pero no anade (no se copia)
    cn.copy_file(src(week, 'images', 'background.png'), dst('images', IMG, 'background.png'))
    cn.copy_file(src(week, 'images', 'circle.png'), dst('images', IMG, 'circle.png'))
    for name in UI:
        cn.copy_file(src(week, 'images', 'ui', name + '.png'), dst('images', IMG, 'ui', name + '.png'))
    cn.copy_file(src(week, 'images', 'ui', 'heart.png'), dst('images', IMG, 'ui', 'heart.png'))
    cn.copy_xml(src(week, 'images', 'ui', 'heart.xml'), dst('images', IMG, 'ui', 'heart.xml'))
    cn.copy_file(src(week, 'images', 'noteSkins', 'noteskin.png'), dst('images', IMG, 'noteskin.png'))
    cn.copy_xml(src(week, 'images', 'noteSkins', 'noteskin.xml'), dst('images', IMG, 'noteskin.xml'))
    cn.copy_file(src(week, 'images', 'noteSplashes', 'noteskinplash.png'), dst('images', IMG, 'noteskinplash.png'))
    cn.copy_xml(src(week, 'images', 'noteSplashes', 'noteskinplash.xml'), dst('images', IMG, 'noteskinplash.xml'))
    # Psych coloca los chispazos pensando en fotogramas de ~300 px; los del mod son de 153x187: este desplazamiento
    # (formato .txt de 0.7: prefijo, fps minimo y maximo, x y) los centra en la flecha (de 141x152 a escala 0,7)
    with open(dst('images', IMG, 'noteskinplash.txt'), 'w', encoding='utf-8', newline='\n') as f:
        f.write('note splash\n24 24\n-89 -82\n')
    for name in ('hurt-grunt-0', 'hurt-grunt-1', 'hurt-grunt-2', 'isaac-dies-new-0', 'isaac-dies-new-1',
                 'isaac-dies-new-2'):
        cn.convert_audio(src(week, 'sounds', name + '.ogg'), dst('sounds', IMG, name + '.ogg'))
    cn.copy_file(src(week, 'fonts', 'upheavtt.ttf'), os.path.join(FONTS, 'hit-single-upheaval.ttf'))
    cn.copy_file(src(week, 'fonts', 'Sonic Advanced 2.ttf'), os.path.join(FONTS, 'hit-single-sonic-advance.ttf'))

    stage = cn.read_json(src(week, 'stages', 'isaac.json'))
    stage.update({'stageUI': 'normal', 'hide_girlfriend': False})
    cn.write_json(dst('stages', STAGE + '.json'), stage)
    cn.add_to_list(os.path.join(LISTS, 'data', 'stageList.txt'), STAGE)
    return ['Ursed', CHARS['theUrsed'], WEEK_COLOR]


def write_ltbl():
    week = LTBL
    folder = src(week, 'songs', 'let-there-be-light')
    chart = cn.read_json(os.path.join(folder, 'let-there-be-light.json'))
    song = chart['song']
    song['song'] = 'Let There Be Light'
    song['stage'] = LTBL_STAGE
    song['player1'] = LTBL_CHARS['megaman']
    song['player2'] = LTBL_CHARS['dustman']
    song['gfVersion'] = 'gf'  # el escenario la oculta
    for key in ('player3', 'lanes', 'keys'):  # de su motor (2 jugadores de 4 teclas)
        song.pop(key, None)
    # sus eventos: "Change Scroll Speed" (el de Psych) y "vid" (la escena: LetThereBeLightStage)
    cn.write_json(dst('data', 'let-there-be-light', 'let-there-be-light-hard.json'), chart)
    for audio in ('Inst', 'Voices'):
        cn.convert_audio(os.path.join(folder, audio + '.ogg'), os.path.join(SONGS_DIR, 'let-there-be-light', audio + '.ogg'))

    for name, out in LTBL_CHARS.items():
        data = cn.read_json(src(week, 'characters', name + '.json'))
        image = data['image'].split('/')[-1]
        key = 'characters/hit-single/ltbl/' + image
        cn.copy_file(src(week, 'images', 'characters', image + '.png'), dst('images', key + '.png'))
        cn.copy_xml(src(week, 'images', 'characters', image + '.xml'), dst('images', key + '.xml'))
        data['image'] = key
        data['healthicon'] = LTBL_ICONS[data['healthicon']]
        data.setdefault('vocals_file', '')
        # "cameraOffset" de cada animacion (de su motor) se queda en el JSON: lo lee LetThereBeLightStage
        cn.write_json(dst('characters', out + '.json'), data)
        cn.add_to_list(os.path.join(LISTS, 'data', 'characterList.txt'), out)
    for name, out in LTBL_ICONS.items():  # ya son de dos caras (300x150), como los de Psych
        cn.copy_file(src(week, 'images', 'icons', 'icon-%s.png' % name), dst('images', 'icons', 'icon-%s.png' % out))

    for name in ('lettherebebg', 'BackGround', 'Junk', 'junkfire'):
        cn.copy_file(src(week, 'images', 'stage', name + '.png'), dst('images', LTBL_IMG, 'stage', name + '.png'))
    cn.copy_xml(src(week, 'images', 'stage', 'junkfire.xml'), dst('images', LTBL_IMG, 'stage', 'junkfire.xml'))
    cn.copy_file(src(week, 'images', 'logo.png'), dst('images', LTBL_IMG, 'logo.png'))
    # las muertes (~190 MB cada una sin reducir): el escenario las carga en segundo plano
    pre = dst('images', LTBL_IMG, 'death', 'pre')
    info = tf.fit_sparrow(src(week, 'images', 'death', 'pre.png'), src(week, 'images', 'death', 'pre.xml'),
                          pre + '.png', pre + '.xml', LTBL_PRE_DEATH)
    print(tf.describe('ltbl/death/pre', info))
    cn.copy_file(src(week, 'images', 'death', 'post.png'), dst('images', LTBL_IMG, 'death', 'post.png'))
    cn.copy_xml(src(week, 'images', 'death', 'post.xml'), dst('images', LTBL_IMG, 'death', 'post.xml'))
    for name in ('damage', 'death'):
        cn.convert_audio(src(week, 'sounds', name + '.ogg'), dst('sounds', LTBL_IMG, name + '.ogg'))
    for name in LTBL_VIDEOS:  # la escena va sin sonido (la musica es la del Inst); las del game over, con el suyo
        out = os.path.join(VIDEOS, 'hit-single', 'ltbl', name + '.mp4')
        os.makedirs(os.path.dirname(out), exist_ok=True)
        cn.copy_file(src(week, 'videos', name + '.mp4'), out)

    stage = cn.read_json(src(week, 'stages', 'ltbl.json'))
    stage.update({'stageUI': 'normal'})
    cn.write_json(dst('stages', LTBL_STAGE + '.json'), stage)
    cn.add_to_list(os.path.join(LISTS, 'data', 'stageList.txt'), LTBL_STAGE)
    return ['Let There Be Light', LTBL_ICONS['megamanlight'], LTBL_COLOR]


def write_silly_billy():
    week = BILLY
    folder = src(week, 'songs', 'silly-billy')
    chart = cn.read_json(os.path.join(folder, 'silly-billy.json'))
    song = chart['song']
    song['song'] = 'Silly Billy'
    song['stage'] = BILLY_STAGE
    song['player1'] = BILLY_CHARS['bfurself']
    song['player2'] = BILLY_CHARS['evilLookalike']
    song['gfVersion'] = 'gf'  # el escenario la oculta (hide_girlfriend)
    for key in ('player3', 'lanes', 'keys'):
        song.pop(key, None)
    events = []
    for time, lst in song.get('events', []):
        new = []
        for name, v1, v2 in lst:
            if name == 'Set Property' and v1 == 'beatsPerZoom':
                new.append(['Hit Single Bop', v2, ''])
            elif name == '':  # los sin nombre de su script (zoomin, hurt, setZoom, removeLock)
                new.append(['Silly Billy', v1, v2])
            elif name == 'Set Zoom':  # el de su script (no es el de Psych)
                new.append(['Hit Single Set Zoom', v1, v2])
            elif name == 'Change Character':
                new.append([name, v1, BILLY_CHARS[{c.lower(): c for c in BILLY_CHARS}[v2.lower()]]])
            else:  # Add Camera Zoom, Play Animation y Set Property cameraSpeed: los de Psych; ill make e icon switch
                new.append([name, v1, v2])
        events.append([time, new])
    song['events'] = events
    cn.write_json(dst('data', 'silly-billy', 'silly-billy-hard.json'), chart)
    for audio in ('Inst', 'Voices'):
        cn.convert_audio(os.path.join(folder, audio + '.ogg'), os.path.join(SONGS_DIR, 'silly-billy', audio + '.ogg'))

    # personajes: atlas reempaquetados sin perdida (el de Lookalike lo comparten el grande y el pequeno)
    done = set()
    for name, out in BILLY_CHARS.items():
        data = cn.read_json(src(week, 'characters', name + '.json'))
        image = data['image'].split('/')[-1]
        key = 'characters/hit-single/billy/' + image
        if image not in done:
            done.add(image)
            info = at.repack_sparrow(src(week, 'images', 'characters', image + '.png'),
                                     src(week, 'images', 'characters', image + '.xml'),
                                     dst('images', key + '.png'), dst('images', key + '.xml'))
            print(tf.describe('billy/' + image, info))
        data['image'] = key
        data['healthicon'] = 'hit-single-billy-bf' if name == 'bfurself' else 'hit-single-billy'
        data.setdefault('vocals_file', '')
        # "cameraOffset" de cada animacion (de su motor) se queda en el JSON: lo lee SillyBillyStage
        cn.write_json(dst('characters', out + '.json'), data)
        cn.add_to_list(os.path.join(LISTS, 'data', 'characterList.txt'), out)

    # iconos de Freeplay: la cara por defecto (la 1 de 5) de Billy y el de BF (ya de dos caras)
    faces = Image.open(src(week, 'images', 'Bar', 'icons', 'billyicon.png')).convert('RGBA')
    w = faces.size[0] // 5
    tmp = dst('images', BILLY_IMG, 'ui', 'billy-face.png')
    faces.crop((w, 0, 2 * w, faces.size[1])).save(tmp)
    make_icon(tmp, 'hit-single-billy')
    os.remove(tmp)
    cn.copy_file(src(week, 'images', 'Bar', 'icons', 'bficon.png'), dst('images', 'icons', 'icon-hit-single-billy-bf.png'))

    # escenario: las tres piezas de bgAssets que usa (sin "Yo_y_mi_silly_pana", que no sale), cada una suelta en su sitio
    sheet = Image.open(src(week, 'images', 'bg', 'bgAssets.png')).convert('RGBA')
    for sub in tf.read_sparrow(src(week, 'images', 'bg', 'bgAssets.xml')):
        if sub['name'] not in BILLY_PIECES:
            continue
        x, y, wd, ht = (int(sub[k]) for k in ('x', 'y', 'width', 'height'))
        sheet.crop((x, y, x + wd, y + ht)).save(dst('images', BILLY_IMG, BILLY_PIECES[sub['name']] + '.png'), optimize=True)
        print('  %s: %dx%d en (%d, %d)' % (sub['name'], wd, ht, -int(sub.get('frameX', 0)), -int(sub.get('frameY', 0))))
    for name in ('silly_mirror', 'broken_mirror'):
        cn.copy_file(src(week, 'images', 'bg', name + '.png'), dst('images', BILLY_IMG, name + '.png'))
    for name in ('vignette', 'bars'):
        cn.copy_file(src(week, 'images', name + '.png'), dst('images', BILLY_IMG, name + '.png'))
    cn.copy_file(src(week, 'images', 'Bar', 'Silly_Healthbar.png'), dst('images', BILLY_IMG, 'ui', 'healthbar.png'))
    for name in ('bficon', 'billyicon'):
        cn.copy_file(src(week, 'images', 'Bar', 'icons', name + '.png'), dst('images', BILLY_IMG, 'ui', name + '.png'))
    for name in ('Animation.json', 'spritemap1.json', 'spritemap1.png'):  # la letra del final (atlas de Animate)
        cn.copy_file(src(week, 'images', 'lyric', name), dst('images', BILLY_IMG, 'lyric', name))
    cn.convert_audio(src(week, 'sounds', 'mirror_break.ogg'), dst('sounds', BILLY_IMG, 'mirror_break.ogg'))
    cn.copy_file(src(week, 'shaders', 'blue.frag'), dst('shaders', 'hit-single-blue.frag'))
    cn.copy_file(src(week, 'fonts', 'Times New Roman.ttf'), os.path.join(FONTS, 'hit-single-times.ttf'))
    for name in BILLY_VIDEOS:  # los dos van sin sonido (los abre "muted"): la musica es la del Inst
        out = os.path.join(VIDEOS, 'hit-single', 'billy', name + '.mp4')
        os.makedirs(os.path.dirname(out), exist_ok=True)
        cn.copy_file(src(week, 'videos', name + '.mp4'), out)

    stage = cn.read_json(src(week, 'stages', 'billy.json'))
    stage.update({'stageUI': 'normal'})
    cn.write_json(dst('stages', BILLY_STAGE + '.json'), stage)
    cn.add_to_list(os.path.join(LISTS, 'data', 'stageList.txt'), BILLY_STAGE)
    return ['Silly Billy', 'hit-single-billy', BILLY_COLOR]


def main():
    if not os.path.isdir(SRC):
        raise SystemExit('No encuentro el mod en ' + SRC)
    songs = [write_ursed(), write_ltbl(), write_silly_billy()]
    cn.write_json(dst('weeks', 'fp_hit_single.json'), {
        'songs': songs, 'weekCharacters': ['', 'bf', 'gf'], 'weekBackground': 'stage', 'storyName': 'Hit Single',
        'weekBefore': '', 'weekName': 'Hit Single', 'startUnlocked': True, 'difficulties': '',
        'hideStoryMode': True, 'hideFreeplay': False,
    })
    print('Hecho:', ', '.join(s[0] for s in songs))
    print('Falta registrar fp_hit_single en weekList.txt (lo hace quien compila).')


if __name__ == '__main__':
    main()
