"""Porta «Happy Ending», del mod vocaloid-cover (Psych; el usuario, 27/12/2026: solo esta cancion).

Uso:  python tools/ports/happy_ending.py [carpeta del mod]     (por defecto <MODS>/vocaloid-cover)

Deja el chart (con sus eventos), los tres audios, Teto y Miku, el escenario 'happy-ending' (la clase es
source/states/stages/HappyEndingStage.hx), la portada de Freeplay y la semana fp_vocaloid_cover.
Los iconos ong-teto y ong-miku ya estaban (lista de niveles). No se copia videos/end.mp4: ninguna parte del mod lo usa.

Cambios en el chart:
  - 'GFBF Character Sing' en el lado del rival: pasa al del jugador, como hace al cargar su Lua (si ya hay una
    flecha del jugador en ese sitio, se quita).
  - El resto de tipos ('MIKU', 'Duo Character Sing', 'GFBF Character Sing') se quedan: los lee el escenario.
  - Quien canta, como suena (el usuario, 28/12/2026; medido nota a nota en Voices-Player.ogg, el chart del mod lo
    tiene mal): en 0:21-0:26 (secciones 13 a 15) suenan las dos voces y el chart se las da solo a GF, asi que pasan
    a 'GFBF Character Sing' (la camara sigue en GF). El resto de tramos suena como lo reparte el chart.
La GF es la del primer acto de All-Stars (Mario's Madness, gfplayable; el usuario, 28/12/2026), con sus poses de
canto, fallo y esquivar, con los pies donde apoyaban los altavoces de la de siempre.
Es idempotente.
"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/, para mods_root
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # tools/ports, para codename
from mods_root import mod_dir  # noqa: E402  (carpeta de los mods de origen, solo lectura)
import codename as cn  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(sys.argv[1] if len(sys.argv) > 1 else mod_dir('vocaloid-cover'), 'mods', 'Happy-ending')
SHARED = os.path.join(ROOT, 'assets', 'base_game', 'shared')
LISTS = os.path.join(ROOT, 'assets', 'shared')

TITLE, PATH = 'Happy Ending', 'happy-ending'
COLOR = [226, 153, 195]  # el de su semana
BOPPERS = ('Cwy', 'little-ty', 'StrandedCARP', 'EmberScar', 'wooolf')  # Icon-BF esta comentado en su escenario
BOTH_SECTIONS = (13, 14, 15)  # suenan BF y GF a la vez
GF_NAME = 'gf-allstars'
# del mod: [0, 290]; en este escenario, centrada donde estaba la de los altavoces y con los pies en su base
GF_POSITION = [150, 225]


def port_chart():
    source = os.path.join(SRC, 'data', 'songs', 'Happy-ending')
    chart = cn.read_json(os.path.join(source, 'happy-ending-hard.json'))
    chart['song'] = TITLE
    chart['stage'] = PATH
    chart['gfVersion'] = GF_NAME
    taken = [(n[0], n[1]) for s in chart['notes'] for n in s['sectionNotes'] if n[1] < 4]
    for index, section in enumerate(chart['notes']):
        notes = []
        for note in section['sectionNotes']:
            if len(note) > 3 and note[3] == 'GFBF Character Sing' and note[1] >= 4:
                lane = note[1] - 4
                if any(data == lane and abs(time - note[0]) < 40 for time, data in taken):
                    continue
                note = [note[0], lane] + note[2:]
            if index in BOTH_SECTIONS and note[1] < 4:
                note = note[:3] + ['GFBF Character Sing']
            notes.append(note)
        section['sectionNotes'] = notes
    data = os.path.join(SHARED, 'data', PATH)
    cn.write_json(os.path.join(data, PATH + '-hard.json'), chart)
    cn.write_json(os.path.join(data, 'events.json'), cn.read_json(os.path.join(source, 'events.json')))


def port_gf():
    mod = mod_dir('marios-madness-v2')
    char = cn.read_json(os.path.join(mod, 'assets', 'characters', 'gfplayable.json'))
    image = os.path.join(mod, 'assets', 'shared', 'images', 'characters', 'AllStars_Girlfriend_Assets_v2')
    char['image'] = 'characters/happy-ending/' + GF_NAME
    char['position'] = GF_POSITION
    cn.write_json(os.path.join(SHARED, 'characters', GF_NAME + '.json'), char)
    for ext in ('.png', '.xml'):
        cn.copy_file(image + ext, os.path.join(SHARED, 'images', 'characters', 'happy-ending', GF_NAME + ext))
    cn.add_to_list(os.path.join(LISTS, 'data', 'characterList.txt'), GF_NAME)


def port_audio():
    for name in ('Inst', 'Voices-Player', 'Voices-Opponent'):
        print(name, cn.convert_audio(os.path.join(SRC, 'songs', 'Happy-ending', name + '.ogg'),
                                     os.path.join(ROOT, 'assets', 'base_game', 'songs', PATH, name + '.ogg')))


def port_characters():
    for name in ('one-teto', 'one-miku'):
        char = cn.read_json(os.path.join(SRC, 'data', 'characters', name + '.json'))
        char['image'] = 'characters/happy-ending/' + name
        cn.write_json(os.path.join(SHARED, 'characters', name + '.json'), char)
        for ext in ('.png', '.xml'):
            cn.copy_file(os.path.join(SRC, 'images', 'characters', name + ext),
                         os.path.join(SHARED, 'images', 'characters', 'happy-ending', name + ext))
        cn.add_to_list(os.path.join(LISTS, 'data', 'characterList.txt'), name)


def port_stage():
    stage = cn.read_json(os.path.join(SRC, 'data', 'stages', 'Happy-ending.json'))
    cn.write_json(os.path.join(SHARED, 'stages', PATH + '.json'), stage)
    images = os.path.join(SHARED, 'images', 'happy-ending')
    cn.copy_file(os.path.join(SRC, 'images', 'stage', 'bg.png'), os.path.join(images, 'bg.png'))
    for name in BOPPERS:
        for ext in ('.png', '.xml'):
            cn.copy_file(os.path.join(SRC, 'images', 'stage', 'boppers', name + ext),
                         os.path.join(images, 'boppers', name + ext))
    cn.add_to_list(os.path.join(LISTS, 'data', 'stageList.txt'), PATH)


def port_cover():
    from PIL import Image
    cover = Image.open(os.path.join(SRC, 'images', 'week', 'Happy-ending.png')).convert('RGB')
    cover.resize((400, 400), Image.LANCZOS).save(os.path.join(LISTS, 'images', 'freeplay', 'songs', PATH + '.png'))


def main():
    if not os.path.isdir(SRC):
        raise SystemExit('No encuentro el mod en %s' % SRC)
    port_chart()
    port_audio()
    port_characters()
    port_gf()
    port_stage()
    port_cover()
    cn.write_json(os.path.join(SHARED, 'weeks', 'fp_vocaloid_cover.json'), {
        'songs': [[TITLE, 'ong-miku', COLOR]],
        'weekCharacters': ['', 'bf', 'gf'],
        'weekBackground': 'stage',
        'storyName': 'Vocaloid Cover',
        'weekBefore': '',
        'weekName': 'Vocaloid Cover',
        'startUnlocked': True,
        'difficulties': '',
        'hideStoryMode': True,
        'hideFreeplay': False,
    })
    cn.add_to_list(os.path.join(LISTS, 'weeks', 'weekList.txt'), 'fp_vocaloid_cover')


if __name__ == '__main__':
    main()
