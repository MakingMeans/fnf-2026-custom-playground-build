"""Las presentaciones de Bikini Horrors: la tarjeta de episodio de cada cancion (data/states/StartCredits.hx del mod), que pone objects de BikiniStage.

  images/bikini/cards/<cancion>.png   su tarjeta (images/tcards)          music/bikini/intros/<cancion>.ogg   su musica
  images/bikini/cards/water.png       el fondo de los creditos (bg y guater juntos, a lo que se ve)
  sounds/bikini/bubbles.ogg, videos/bikini/bubbles.mp4   las burbujas que dan paso a la cancion
  shaders/bikini-greenscreen.frag     quita el verde de las burbujas        data/bikini_cards.json              quien hizo que
Uso:  python -I tools/ports/bikini_intros.py
"""
import json
import os
import shutil
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.dirname(HERE))
from mods_root import mod_dir  # noqa: E402

SONGS = ['powerscaling', 'paracetamol', 'rempalago', 'trick-or-trouble', 'steamunlocked', 'barnacles', 'miles-de-likes', 'pop-a-corn', 'sorry-missclick',
         'flintstone', 'pool-parti']


def main():
    mod = os.path.join(mod_dir('bikini-horrors'), 'mods', 'bikini-horrors')
    base = os.path.join(ROOT, 'assets', 'base_game', 'shared')
    places = [os.path.join(base, 'images', 'bikini', 'cards'), os.path.join(base, 'music', 'bikini', 'intros'), os.path.join(base, 'sounds', 'bikini'),
              os.path.join(ROOT, 'assets', 'videos', 'bikini')]
    for place in places: os.makedirs(place, exist_ok=True)
    cards = {f.lower(): f for f in os.listdir(os.path.join(mod, 'images', 'tcards'))}
    with open(os.path.join(mod, 'data', 'config', 'tcards.json'), encoding='utf-8-sig') as f: people = json.load(f)
    out = {}
    for song in SONGS:
        Image.open(os.path.join(mod, 'images', 'tcards', cards[song + '.png'])).convert('RGB').save(os.path.join(places[0], song + '.png'), optimize=True)
        shutil.copy(os.path.join(mod, 'music', 'intros', song + '.ogg'), os.path.join(places[1], song + '.ogg'))
        out[song] = {key: people[song].get(field, []) for key, field in (('music', 'musicians'), ('art', 'artists'), ('coding', 'coders'), ('chart', 'charters'))}
    # el fondo: la mancha de agua (al 0,7 y al 30 %) sobre el suelo, solo lo que cabe en la pantalla y lo que la mueve el agua
    wide, high = 1340, 760
    ground = Image.open(os.path.join(mod, 'images', 'tcards', 'bg.png')).convert('RGBA')
    ground = ground.crop(((ground.width - wide) // 2, (ground.height - high) // 2, (ground.width + wide) // 2, (ground.height + high) // 2))
    water = Image.open(os.path.join(mod, 'images', 'tcards', 'guater.png')).convert('RGBA')
    w, h = wide / 0.7, high / 0.7
    water = water.crop((int((water.width - w) / 2), int((water.height - h) / 2), int((water.width + w) / 2), int((water.height + h) / 2))).resize((wide, high), Image.LANCZOS)
    water.putalpha(water.getchannel('A').point(lambda a: int(a * 0.3)))
    Image.alpha_composite(ground, water).convert('RGB').save(os.path.join(places[0], 'water.png'), optimize=True)
    shutil.copy(os.path.join(mod, 'sounds', 'bubbles.ogg'), os.path.join(places[2], 'bubbles.ogg'))
    shutil.copy(os.path.join(mod, 'videos', 'bubbleTrans.mp4'), os.path.join(places[3], 'bubbles.mp4'))
    shutil.copy(os.path.join(mod, 'shaders', 'NebulaGreenscreen.frag'), os.path.join(base, 'shaders', 'bikini-greenscreen.frag'))
    with open(os.path.join(base, 'data', 'bikini_cards.json'), 'w', encoding='utf-8', newline='\n') as f: json.dump(out, f, ensure_ascii=False, indent='\t')
    print(len(out), 'presentaciones')


main()
