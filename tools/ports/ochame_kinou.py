"""Porta «Ochame Kinou» (ラマーズP, Lamaze-P), del pack de Teto (Qsych, Psych 1.0.4; el usuario, 29/12/2026: para el nodo de World Is Mine).

Uso:  python tools/ports/ochame_kinou.py [carpeta del mod]     (por defecto <MODS>/qsych-teto-pack/mods/Ochame-Kinou)

Deja el chart con sus eventos, los tres audios, Teto y su icono, el escenario 'ochame-kinou' (la clase es
source/states/stages/OchameKinouStage.hx), la portada de Freeplay (la del mod, images/week/6.png) y la semana fp_teto.
GF es la invisible del pack (yararara-gf, el mismo archivo): solo sirve para que la camara mire al centro.

No se trae:
  - Shader2.lua: pide `scripts/shader`, que el mod no lleva, asi que alli no hace nada (ni el gris, ni las rayas, ni el
    angulo del principio). Lo unico que pinta, un negro en el HUD, se va antes de que el HUD aparezca.
  - images/123.png, BG.xml y menu_teto.png: ninguna parte de la cancion los usa. No tiene videos.
Es idempotente.
"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/, para mods_root
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # tools/ports, para codename
from mods_root import mod_dir  # noqa: E402  (carpeta de los mods de origen, solo lectura)
import codename as cn  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = sys.argv[1] if len(sys.argv) > 1 else os.path.join(mod_dir('teto1'), 'mods', 'Ochame-Kinou')
SHARED = os.path.join(ROOT, 'assets', 'base_game', 'shared')
LISTS = os.path.join(ROOT, 'assets', 'shared')

TITLE, PATH, TETO, GF = 'Ochame Kinou', 'ochame-kinou', 'ochame-teto', 'yararara-gf'
COLOR = [247, 51, 101]  # el de la barra de Teto


def port_chart():
    source = os.path.join(SRC, 'data', 'songs', 'Ochame-Kinou')
    chart = cn.read_json(os.path.join(source, 'ochame-kinou-hard.json'))
    chart.update(song=TITLE, stage=PATH, player2=TETO, gfVersion=GF)
    data = os.path.join(SHARED, 'data', PATH)
    cn.write_json(os.path.join(data, PATH + '-hard.json'), chart)
    cn.write_json(os.path.join(data, 'events.json'), cn.read_json(os.path.join(source, 'events.json')))


def port_audio():
    for name in ('Inst', 'Voices-Player', 'Voices-Opponent'):
        print(name, cn.convert_audio(os.path.join(SRC, 'songs', 'Ochame-Kinou', name + '.ogg'),
                                     os.path.join(ROOT, 'assets', 'base_game', 'songs', PATH, name + '.ogg')))


def port_teto():
    char = cn.read_json(os.path.join(SRC, 'data', 'characters', 'Teto.json'))
    char['image'] = 'characters/%s/teto' % PATH
    char['healthicon'] = TETO
    cn.write_json(os.path.join(SHARED, 'characters', TETO + '.json'), char)
    for ext in ('.png', '.xml'):
        cn.copy_file(os.path.join(SRC, 'images', 'characters', 'Teto' + ext),
                     os.path.join(SHARED, 'images', 'characters', PATH, 'teto' + ext))
    cn.copy_file(os.path.join(SRC, 'images', 'icons', 'teto.png'), os.path.join(SHARED, 'images', 'icons', 'icon-%s.png' % TETO))
    cn.add_to_list(os.path.join(LISTS, 'data', 'characterList.txt'), TETO)


def port_stage():
    cn.write_json(os.path.join(SHARED, 'stages', PATH + '.json'), cn.read_json(os.path.join(SRC, 'data', 'stages', 'BG.json')))
    cn.copy_file(os.path.join(SRC, 'images', 'BG', 'bg.png'), os.path.join(SHARED, 'images', PATH, 'bg.png'))
    cn.copy_file(os.path.join(SRC, 'images', 'tvborder.png'), os.path.join(SHARED, 'images', PATH, 'border.png'))
    cn.add_to_list(os.path.join(LISTS, 'data', 'stageList.txt'), PATH)


def port_cover():
    from PIL import Image
    cover = Image.open(os.path.join(SRC, 'images', 'week', '6.png')).convert('RGB')
    cover.resize((300, 300), Image.LANCZOS).save(os.path.join(LISTS, 'images', 'freeplay', 'songs', PATH + '.png'))


def main():
    if not os.path.isdir(SRC):
        raise SystemExit('No encuentro el mod en %s' % SRC)
    port_chart()
    port_audio()
    port_teto()
    port_stage()
    port_cover()
    cn.write_json(os.path.join(SHARED, 'weeks', 'fp_teto.json'), {
        'songs': [[TITLE, TETO, COLOR]],
        'weekCharacters': ['', 'bf', 'gf'],
        'weekBackground': 'stage',
        'storyName': 'Teto',
        'weekBefore': '',
        'weekName': 'Teto',
        'startUnlocked': True,
        'difficulties': '',
        'hideStoryMode': True,
        'hideFreeplay': False,
    })
    cn.add_to_list(os.path.join(LISTS, 'weeks', 'weekList.txt'), 'fp_teto')


if __name__ == '__main__':
    main()
