"""Importa las canciones de VS VAMP (V-Slice 0.8, de st4rcannon) a este juego (18/12/2026).

Uso:  python tools/ports/vamp.py [canciones...]     (sin nombres, las tres; carpeta del mod con mod_dir)

Canciones (dificultad 'hard', variacion normal; ni Erect ni Pico Mix):
  - Vamp y Violent, en `vampireCastle` ('vamp-castle'), con BF y la GF de siempre.
  - Vivacious, en `vampireCastleEvil` ('vamp-castle-evil'), con BF y la GF del coche (con viento).
Con el conversor comun (tools/ports/vslice.py): charts con sus eventos de V-Slice, Vamp (atlas de Animate) y nuestro
BF y nuestra GF con la posicion de V-Slice (el mod no los trae: usa los del juego base). Las animaciones que el mod
anade a BF (`_merge`: "fuckyouu", "cheer" con viento y la muerte "combust") van de atlas aparte. Lo propio de cada
cancion (scripts .hxc: notas de espacio, murcielagos, filtros de color, frases de Vamp en el game over) lo hace
`VampStage`. Sin escenas ni videos del modo historia.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/, para mods_root
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # tools/ports
from mods_root import mod_dir  # noqa: E402
import codename as cn  # noqa: E402
import vslice as vs  # noqa: E402

MOD = mod_dir('vs-vamp')
# BF y GF del coche de Psych (los del juego base, iguales en varios mods de Psych): de aqui. Hasta el 18/12/2026 salian
# del Skeletons vs JellyBean viejo, que ya no esta (su carpeta tiene ahora Atrocity Fan Sprites); los PNG son identicos
CAR_MOD = mod_dir('touhou-funkin')
IMG = 'vamp'                  # images/vamp/... (escenarios, notas de espacio)
CHAR_IMG = 'characters/vamp'
WEEK = 'fp_vamp'
COLOR = [138, 21, 56]

SONGS = {
    'vamp': {'title': 'Vamp', 'stage': 'vamp-castle', 'opponent': 'vamp', 'player': 'vs-bf', 'gf': 'vs-gf',
             'dead': 'vs-bf-dead'},
    'violent': {'title': 'Violent', 'stage': 'vamp-castle', 'opponent': 'vamp', 'player': 'vs-bf-vamp',
                'gf': 'vs-gf', 'dead': 'vs-bf-combust', 'combust': True},
    'vivacious': {'title': 'Vivacious', 'stage': 'vamp-castle-evil', 'opponent': 'vamp-windy-vicious',
                  'player': 'vs-bf-car-vamp', 'gf': 'vs-gf-car', 'dead': 'vs-bf-car-combust', 'combust': True},
}
VAMP_ANIMS = ['idle', 'singUP', 'singDOWN', 'singLEFT', 'singRIGHT', 'hey']  # "balenci" (otro atlas) no sale en ellas

# Las animaciones de `_merge` (atlas de Animate) sobre nuestro BF de sparrow: offset de Psych = offset del mod + esquina
# de los limites del atlas + esta correccion, medida alineando los pies con el idle (fotogramas pintados con PIL):
# (7, 72) sobre BOYFRIEND y (12, 72) sobre bfCar. Las cuatro poses comprobadas superpuestas al idle (18/12/2026).
FIX = {'bf': (7, 72), 'car': (12, 72)}
BF_EXTRA = {'bf': [('fuckyouu', 'BF F You', (-1, -46), False)],
            'car': [('fuckyouu', 'BF F You Windy', (1, -47), False), ('cheer', 'BF Cheer Windy', (-8, -51), False)]}
COMBUST = [('firstDeath', 'BF Combustion ', False), ('deathLoop', 'Death Loop Combust', True),
           ('deathConfirm', 'Death Retry', False)]
COMBUST_OFF = {'bf': (263, 73), 'car': (289, 72)}
# camara del game over (Psych: centro del personaje + esto): el atlas incluye la explosion y el RETRY de abajo
DEATH_CAM = [120, 100]

SPACE_IMAGES = ['game/space-note/note', 'game/space-note/strum', 'game/space-note/splash', 'game/uiSplatter1',
                'game/uiSplatter2', 'game/uiSplatter3', 'game/uiSplatter4']
STAGE_IMAGES = ['vampBat', 'vampClouds', 'vampDust']
SOUNDS = ['bloodNote', 'vampBats']
VOICELINES = [('vamp', 5), ('vivacious', 18), ('streamer', 4)]


def atlas_anim(folder, label, off, fix, loop=False, name=None):
    """Animacion de Psych de un atlas de Animate copiado a images/<folder> (label de su linea de tiempo)."""
    info = vs.animate_info(os.path.join(vs.SHARED, 'images', folder))
    start, dur = info['labels'][label]
    b = info['bounds']
    return {'anim': name or label, 'name': info['symbol'], 'fps': 24, 'loop': loop,
            'indices': list(range(start, start + dur)),
            'offsets': [round(off[0] + b[0] + fix[0]), round(off[1] + b[1] + fix[1])]}


def gf_specials():
    """La GF base de V-Slice lleva "combo50" (su "cheer") y "drop70" (su "sad"): VSliceStage las usa al llegar a 50 de
    combo y al romper uno de 70 o mas. La de Psych no las trae (los 'vs-gf' de Vamp y de Mid-Fight Masses)."""
    path = os.path.join(vs.SHARED, 'characters', 'vs-gf.json')
    data = cn.read_json(path)
    anims = data['animations']
    by = {a['anim']: a for a in anims}
    for new, base in (('combo50', 'cheer'), ('drop70', 'sad')):
        if new not in by and base in by:
            anims.append(dict(by[base], anim=new))
    cn.write_json(path, data)


def characters():
    src = os.path.join(MOD, 'shared', 'images', 'characters')
    for folder in ('bf-anims-vamp', 'bf-combust'):
        vs.copy_animate(os.path.join(src, folder), os.path.join(vs.SHARED, 'images', CHAR_IMG, folder))
    green = [102, 255, 51]
    # BF y GF de siempre, con la posicion de V-Slice
    vs.vslice_bf()
    gf = cn.read_json(os.path.join(vs.LISTS, 'characters', 'gf.json'))
    vs.vslice_psych(os.path.join(vs.LISTS, 'characters', 'gf.json'), 'vs-gf',
                    os.path.join(vs.LISTS, 'images', gf['image'] + '.xml'), color=[165, 0, 77])
    gf_specials()
    # los del coche (Psych): texturas y JSON del juego base
    car_src = os.path.join(CAR_MOD, 'assets')
    for name in ('bfCar', 'gfCar'):
        cn.copy_file(os.path.join(car_src, 'shared', 'images', 'characters', name + '.png'),
                     os.path.join(vs.SHARED, 'images', 'characters', name + '.png'))
        cn.copy_xml(os.path.join(car_src, 'shared', 'images', 'characters', name + '.xml'),
                    os.path.join(vs.SHARED, 'images', 'characters', name + '.xml'), name)
    car_xml = os.path.join(vs.SHARED, 'images', 'characters', 'bfCar.xml')
    vs.vslice_psych(os.path.join(car_src, 'characters', 'gf-car.json'), 'vs-gf-car',
                    os.path.join(vs.SHARED, 'images', 'characters', 'gfCar.xml'), color=[165, 0, 77])
    car = vs.vslice_psych(os.path.join(car_src, 'characters', 'bf-car.json'), 'vs-bf-car', car_xml, color=green)
    bf = cn.read_json(os.path.join(vs.SHARED, 'characters', 'vs-bf.json'))
    # BF con las animaciones de `_merge`
    for kind, base, out in (('bf', bf, 'vs-bf-vamp'), ('car', car, 'vs-bf-car-vamp')):
        data = dict(base)
        anims = list(base['animations'])
        for name, label, off, loop in BF_EXTRA[kind]:
            a = atlas_anim(CHAR_IMG + '/bf-anims-vamp', label, off, FIX[kind], loop, name)
            a['atlas'] = CHAR_IMG + '/bf-anims-vamp'
            anims.append(a)
        data['animations'] = anims
        cn.write_json(os.path.join(vs.SHARED, 'characters', out + '.json'), data)
        cn.add_to_list(os.path.join(vs.LISTS, 'data', 'characterList.txt'), out)
        # muerte "combust": personaje de game over propio, en el mismo sitio que BF
        dead = {'animations': [atlas_anim(CHAR_IMG + '/bf-combust', label, COMBUST_OFF[kind], FIX[kind], loop, name)
                               for name, label, loop in COMBUST],
                'image': CHAR_IMG + '/bf-combust', 'scale': 1, 'sing_duration': 4, 'healthicon': 'bf',
                'position': base['position'], 'camera_position': DEATH_CAM, 'flip_x': base.get('flip_x', True),
                'no_antialiasing': False, 'healthbar_colors': green, 'vocals_file': '', '_editor_isPlayer': True}
        dead_name = 'vs-bf-combust' if kind == 'bf' else 'vs-bf-car-combust'
        cn.write_json(os.path.join(vs.SHARED, 'characters', dead_name + '.json'), dead)
        cn.add_to_list(os.path.join(vs.LISTS, 'data', 'characterList.txt'), dead_name)
    # Vamp
    vs.convert_character(MOD, 'vamp', 'vamp', CHAR_IMG, anims=VAMP_ANIMS)
    vs.convert_character(MOD, 'vamp-windy-vicious', 'vamp-windy-vicious', CHAR_IMG, icon='vamp')
    vs.copy_icon(MOD, 'vamp', 'vamp')


def stages():
    # redNuts (3123x1744, un rojo difuminado) va de textura del filtro overlay: a la mitad
    for src, out in (('vampireCastle', 'vamp-castle'), ('vampireCastleEvil', 'vamp-castle-evil')):
        vs.convert_stage(MOD, src, out, IMG, factors={'redNuts': 0.5}, skip_hidden=True)


def extras():
    src = os.path.join(MOD, 'images')
    for img in SPACE_IMAGES:
        for ext in ('.png', '.xml'):
            p = os.path.join(src, img + ext)
            if os.path.exists(p):
                cn.copy_file(p, os.path.join(vs.SHARED, 'images', IMG, img + ext))
    stage_src = os.path.join(MOD, 'shared', 'images', 'vamp', 'vampCastle')
    for img in STAGE_IMAGES:
        for ext in ('.png', '.xml'):
            p = os.path.join(stage_src, img + ext)
            if os.path.exists(p):
                cn.copy_file(p, os.path.join(vs.SHARED, 'images', IMG, img + ext))


def sounds():
    dst = os.path.join(vs.SHARED, 'sounds', 'vamp')
    for name in SOUNDS:
        cn.copy_file(os.path.join(MOD, 'sounds', 'vamp', name + '.ogg'), os.path.join(dst, name + '.ogg'))
    cn.copy_file(os.path.join(MOD, 'shared', 'sounds', 'gameplay', 'gameover', 'fnf_loss_sfx-combust.ogg'),
                 os.path.join(dst, 'fnf_loss_sfx-combust.ogg'))
    # frases de Vamp en el game over (idioma por defecto del mod: ingles)
    for suffix, count in VOICELINES:
        for i in range(1, count + 1):
            name = f'vamp-{suffix}-{i}.ogg'
            cn.copy_file(os.path.join(MOD, 'sounds', 'vamp', 'voicelines', 'english', name),
                         os.path.join(dst, 'voicelines', name))


def song(key):
    c = SONGS[key]
    inst = cn.probe(os.path.join(MOD, 'songs', key, 'Inst.ogg'))['duration'] * 1000
    extra = {'gameOverChar': c['dead']}
    if c.get('combust'):
        extra['gameOverSound'] = 'vamp/fnf_loss_sfx-combust'
    chart, unknown = vs.convert_chart(MOD, key, title=c['title'], player=c['player'], opponent=c['opponent'],
                                      gf=c['gf'], stage=c['stage'], inst_ms=inst, extra=extra)
    vs.write_chart(key, chart)
    audio = vs.copy_audio(MOD, key, key, player_voice='bf', opponent_voice='vamp')
    notes = sum(len(s['sectionNotes']) for s in chart['notes'])
    print(f"{c['title']}: {notes} notas, {sum(len(e[1]) for e in chart['events'])} eventos, {chart['bpm']} BPM,"
          f" velocidad {chart['speed']}; tipos sin convertir: {unknown}; audio: {sorted(audio)}")


def main():
    keys = sys.argv[1:] or list(SONGS)
    characters()
    stages()
    extras()
    sounds()
    for k in keys:
        song(k)
    vs.write_week(WEEK, 'VS VAMP', [(SONGS[k]['title'], 'vamp', COLOR) for k in SONGS])
    print('Hecho. Falta registrar', WEEK, 'en weekList.txt y los escenarios en PlayState (VampStage).')


if __name__ == '__main__':
    main()
