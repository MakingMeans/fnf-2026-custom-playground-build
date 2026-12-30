"""Importa Termination de QT, Psyched Up Edition v2.2 (port a Psych 0.5 de Hazardous; la logica va dentro de QT.exe).

Uso:  python tools/ports/qt.py [carpeta assets del mod]   (por defecto <MODS>/qt-psyched-up/assets)

El exe no se ejecuta: lo que hace la cancion sale de su codigo publico (github.com/Hazardous2468/QT-mod, carpeta
"PSYCH ENGINE", source/PlayState.hx y GameOverSubstate.hx), que trae los mismos eventos que el chart del mod. Deja:
  assets/base_game/shared/data/termination/termination-hard.json   el chart "Very Hard" (termination.json del mod; el
                                                                    -hard es "Classic", la version vieja)
  assets/base_game/songs/termination/Inst.ogg y Voices.ogg
  assets/base_game/shared/stages/qt-street-termination.json
  assets/base_game/shared/images/qt/                        calle (normal y con error), tele, sierra, aviso, pinzas,
                                                            vineta del aviso y la sierra que mata (game over)
  assets/base_game/shared/images/characters/qt/             KB, BF y GF y sus versiones "404" (reempaquetados y
                                                            reducidos al zoom de la calle)
  assets/base_game/shared/characters/qt-*.json, icono icon-qt-kb.png
  assets/base_game/shared/sounds/qt/                        avisos, sierra, golpe y esquivar
  assets/base_game/shared/weeks/fp_qt.json
"Change Character OPTIONAL" (el de QT: lo mismo, pero no en calidad baja) pasa a "Change Character" con los nombres de
aqui. Los demas eventos se quedan con su nombre: los hace TerminationStage.hx. Es idempotente.
"""
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # tools/ports
from mods_root import mod_dir  # noqa: E402
import atlas_tools as at  # noqa: E402
import codename as cn  # noqa: E402
import texture_fit as tf  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = sys.argv[1] if len(sys.argv) > 1 else mod_dir('qt-psyched-up') + '/assets'
SHARED = os.path.join(ROOT, 'assets', 'base_game', 'shared')
SONGS_DIR = os.path.join(ROOT, 'assets', 'base_game', 'songs')
LISTS = os.path.join(ROOT, 'assets', 'shared')

STAGE = 'qt-street-termination'
IMG = 'qt'
CHAR_IMG = 'characters/qt'
WEEK = 'fp_qt'
# el zoom mas grande al que se ven: el de la calle con el bote de camara (0,8125 + 0,015) y el game over (0,86)
ZOOM = 0.86
CHARS = {'kb': 'qt-kb', 'kb-404-angry': 'qt-kb-404-angry', 'bf': 'qt-bf', 'bf-404': 'qt-bf-404',
         'gf': 'qt-gf', 'gf-404': 'qt-gf-404'}
# quien canta (él, 30/12/2026): el BF y la GF de Mario's Madness; los del mod (qt-bf y qt-gf) siguen hechos, pero solo salen sus 404
SINGERS = {**CHARS, 'bf': 'bf', 'gf': 'gf-mm'}
ICONS = {'kb': 'qt-kb'}  # bf y gf: los de siempre (iguales)
# solo las animaciones que usa Termination (las demás, fuera del atlas): BF sin hey, attack, pre-attack ni scared
# (las del modo historia), GF sin cheer, notas ni pelo; los "404" no mueren (el game over usa qt-bf)
BF_ANIMS = ['idle', 'singLEFT', 'singDOWN', 'singUP', 'singRIGHT', 'singLEFTmiss', 'singDOWNmiss', 'singUPmiss',
            'singRIGHTmiss', 'hurt', 'dodge']
GF_ANIMS = ['danceLeft', 'danceRight', 'scared', 'sad']
CHAR_ANIMS = {'bf': BF_ANIMS + ['firstDeath', 'deathLoop', 'deathConfirm'], 'bf-404': BF_ANIMS,
              'gf': GF_ANIMS, 'gf-404': GF_ANIMS}
TV_ANIMS = ['TV_Idle', 'TV_Attention', 'TV_Instructions-Normal', 'TV_GoodLuck', 'TV_Watchout', 'TV_brutality',
            'TV_Error', 'TV_Bluescreen']
STAGE_IMAGES = ['streetError', 'streetBackError', 'streetBack', 'streetFront', 'streetFrontError']
SOUNDS = ['alert', 'alertDouble', 'attack', 'attack-double', 'sawbladeHit', 'dodge01']


def src(*parts):
    return os.path.join(SRC, *parts)


def dst(*parts):
    path = os.path.join(SHARED, *parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    return path


def find_image(key):
    for base in (src('shared', 'images'), src('images')):
        if os.path.exists(os.path.join(base, key + '.png')):
            return os.path.join(base, key)
    raise SystemExit('No encuentro la imagen ' + key)


def first_frame(xml):
    s = tf.read_sparrow(xml)[0]
    return s['name'], float(s.get('frameWidth', s['width'])), float(s.get('frameHeight', s['height']))


def port_atlas(key, out, keep, scale=1.0, zoom=ZOOM):
    """Atlas Sparrow: solo los fotogramas de `keep` (y el primero, que da el tamano), reducido a lo que se ve y
    reempaquetado. Devuelve (factor, primer fotograma antes, primer fotograma despues)."""
    base = find_image(key)
    name, w0, h0 = first_frame(base + '.xml')
    # prefijo + cifra: 'GF Dancing Beat' no se lleva los 'GF Dancing Beat Hair...'
    keep = [k + d for k in keep for d in '0123456789'] + [name]
    out_path = dst('images', out)
    f = tf.fit_factor(scale, zoom)
    if f < 1:
        info = tf.fit_sparrow(base + '.png', base + '.xml', out_path + '.png', out_path + '.xml', f)
        print(tf.describe(out, info))
        info = at.repack_sparrow(out_path + '.png', out_path + '.xml', out_path + '.png', out_path + '.xml', keep=keep)
    else:
        info = at.repack_sparrow(base + '.png', base + '.xml', out_path + '.png', out_path + '.xml', keep=keep)
    print(at.describe(out, info))
    _, w1, h1 = first_frame(out_path + '.xml')
    return f, (w0, h0), (w1, h1)


def write_character(name):
    data = cn.read_json(src('characters', name + '.json'))
    out = CHARS[name]
    if name in CHAR_ANIMS:
        data['animations'] = [a for a in data['animations'] if a['anim'] in CHAR_ANIMS[name]]
    image = data['image']  # characters/BOYFRIEND, characters/qt-port/robot...
    scale = float(data.get('scale', 1))
    f, old, new = port_atlas(image, CHAR_IMG + '/' + out, [a['name'] for a in data['animations']], scale)
    data['image'] = CHAR_IMG + '/' + out
    if f < 1:
        data['scale'] = scale / f
        for a in data['animations']:
            o = tf.compensate_offset(a['offsets'], (old[0] / 2, old[1] / 2), (new[0] / 2, new[1] / 2), scale, f)
            a['offsets'] = [round(o[0]), round(o[1])]
    data['healthicon'] = ICONS.get(data['healthicon'], data['healthicon'])
    data.setdefault('vocals_file', '')
    cn.write_json(dst('characters', out + '.json'), data)
    cn.add_to_list(os.path.join(LISTS, 'data', 'characterList.txt'), out)


def convert_events(events):
    out = []
    for time, lst in events:
        new = []
        for ev in lst:
            name, v1, v2 = ev[0], ev[1], ev[2]
            if name == 'Change Character OPTIONAL':
                new.append(['Change Character', v1, SINGERS.get(v2, v2)])
            else:
                new.append([name, v1, v2])
        out.append([time, new])
    return out


def write_chart():
    folder = src('data', 'termination')
    chart = cn.read_json(os.path.join(folder, 'termination.json'))
    song = chart['song']
    song['song'] = 'Termination'
    song['stage'] = STAGE
    song['player1'] = SINGERS['bf']
    song['player2'] = CHARS['kb']
    song['gfVersion'] = SINGERS['gf']
    song['gameOverChar'] = 'bf-mm-dead'  # en el mod, el BF de la calle con sus animaciones de muerte
    song.pop('player3', None)
    song['events'] = convert_events(song.get('events', []))
    cn.write_json(dst('data', 'termination', 'termination-hard.json'), chart)
    for audio in ('Inst', 'Voices'):
        cn.convert_audio(src('songs', 'termination', audio + '.ogg'), os.path.join(SONGS_DIR, 'termination', audio + '.ogg'))


def write_stage():
    for name in STAGE_IMAGES:
        cn.copy_file(find_image('hazard/qt-port/stage/' + name) + '.png', dst('images', IMG, 'stage', name + '.png'))
    # la tele (x1,2, scroll 0,9), la sierra (x1,15) y la que mata en el game over: reempaquetadas, a su tamano
    port_atlas('hazard/qt-port/stage/TV_V5', IMG + '/stage/tv', TV_ANIMS, 1.2)
    port_atlas('hazard/qt-port/attackv6', IMG + '/attack', ['kb_attack_animation_fire', 'kb_attack_animation_prepare'], 1.15)
    port_atlas('hazard/qt-port/sawkillanimation2', IMG + '/sawkill', ['kb_attack_animation_kill_idle', 'kb_attack_animation_kill_moving'], 1)
    # el aviso va en camHUD (x1,5, sin zoom de camara); Termination solo usa el sencillo y el doble
    port_atlas('hazard/qt-port/attack_alert_NEW', IMG + '/alert', ['kb_attack_animation_alert-single', 'kb_attack_animation_alert-double'], 1.5, 1)
    for name in ('pincer-open', 'pincer-close'):
        cn.copy_file(find_image('hazard/qt-port/' + name) + '.png', dst('images', IMG, name + '.png'))
    # vineta roja del aviso: estirada a pantalla completa en camOther, como en el mod (2440x1400 -> 1280x720)
    vignette = Image.open(find_image('hazard/inhuman-port/alert-vignette') + '.png').convert('RGBA')
    vignette.resize((1280, 720), Image.LANCZOS).save(dst('images', IMG, 'alert-vignette.png'), optimize=True)
    # "Alarm Gradient": back-Gradient x1,1 en (-685, -480) de camOther; solo se ve este trozo (y su espejo a la derecha)
    gradient = Image.open(find_image('hazard/inhuman-port/back-Gradient') + '.png').convert('RGBA')
    box = (685 / 1.1, 480 / 1.1, (685 + 1280) / 1.1, (480 + 720) / 1.1)
    gradient.resize((1280, 720), Image.LANCZOS, box=box).save(dst('images', IMG, 'alarm-left.png'), optimize=True)
    flipped = gradient.transpose(Image.FLIP_LEFT_RIGHT)
    flipped.resize((1280, 720), Image.LANCZOS, box=box).save(dst('images', IMG, 'alarm-right.png'), optimize=True)
    for name in SOUNDS:
        cn.convert_audio(src('shared', 'sounds', 'hazard', name + '.ogg'), dst('sounds', IMG, name + '.ogg'))

    stage = cn.read_json(src('stages', 'street-termination.json'))
    stage.update({'stageUI': 'normal', 'hide_girlfriend': False})
    cn.write_json(dst('stages', STAGE + '.json'), stage)
    cn.add_to_list(os.path.join(LISTS, 'data', 'stageList.txt'), STAGE)


def main():
    if not os.path.isdir(SRC):
        raise SystemExit('No encuentro el mod en ' + SRC)
    write_chart()
    for name in CHARS:
        write_character(name)
    for name, out in ICONS.items():
        cn.copy_file(src('images', 'icons', 'icon-%s.png' % name), dst('images', 'icons', 'icon-%s.png' % out))
    write_stage()
    cn.write_json(dst('weeks', WEEK + '.json'), {
        'songs': [['Termination', ICONS['kb'], [255, 0, 0]]], 'weekCharacters': ['', 'bf', 'gf'],
        'weekBackground': 'stage', 'storyName': 'QT', 'weekBefore': '', 'weekName': 'QT', 'startUnlocked': True,
        'difficulties': '', 'hideStoryMode': True, 'hideFreeplay': False,
    })
    print('Hecho: Termination')
    print('Falta registrar fp_qt en weekList.txt (lo hace quien compila).')


if __name__ == '__main__':
    main()
