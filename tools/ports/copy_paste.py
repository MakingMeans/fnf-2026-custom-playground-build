"""Importa Night of Nights de FNF 2024 Copy-Paste (Psych 0.7.2h, carpeta mods/Miku) y la Sakuya de ese mod.

Uso:  python -I tools/ports/copy_paste.py [carpeta del mod]     (por defecto <MODS>/fnf-2024-copy-paste)

Del mod (el antiguo `ogmod`), solo lo que pidio el usuario el 19/12/2026: esta cancion, y que su Sakuya sustituya a la de
Touhou Funkin' en Lunadial, Flowering Night y Night of Nights. Deja:
  assets/base_game/shared/data/night-of-nights-(classic)/    chart (dificil) con sus eventos
  assets/base_game/songs/night-of-nights-(classic)/Inst.ogg  (su Voices.ogg dura 0 segundos: needsVoices false)
  assets/base_game/shared/stages/wiik4.json, images/copy-paste/wiik4/   las diez capas, recortadas sin perdida
  assets/base_game/shared/images/copy-paste/musicBar.png, assets/fonts/copypaste-comic.ttf y copypaste-cuphead.ttf (mods/Main)   el
      rotulo del principio; desde el 19/12, tambien el de todas las canciones sin rotulo propio (objects/SongCard, estilo "jukebox")
  assets/base_game/shared/characters/sakuya-classic, bf-copypaste, bf-copypaste-dead y gf-copypaste (.json)
  assets/base_game/shared/images/characters/copy-paste/      la muerte de BF y GF del mod (BF es el de Project Funkin)
  assets/base_game/shared/characters/touhou-sakuya.json e images/characters/touhou-funkin/touhou-sakuya.*  (write_sakuya,
      que tambien llama touhou_funkin.py: un solo atlas para las dos)
  assets/base_game/shared/weeks/fp_copy_paste.json           la semana, con las cuatro canciones de copy_paste_songs.py
Lo que hacen sus scripts (wiik4.lua, aaa.lua, INTRO.lua, combo_counter_v110.lua y los eventos Set Cam Zoom, badapplelol y
Cinematics), en Wiik4Stage.hx.

Cambios respecto al mod:
  - Titulo "Night of Nights (Classic)": ya habia una Night of Nights (Touhou Funkin', otro chart). El mod la rotula
    "A classic - Night Of Nights".
  - Los eventos venian dos veces (chart y events.json, iguales): aqui una.
  - En el sitio de la Sakuya vieja, la nueva va con los pies y el centro donde los tenia aquella (a su escala, 1,2, mide
    lo mismo: 800 px frente a 796).
Es idempotente.
"""
import os
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # tools/ports
from PIL import Image  # noqa: E402
from mods_root import mod_dir  # noqa: E402
import atlas_tools as at  # noqa: E402
import codename as cn  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SHARED = os.path.join(ROOT, 'assets', 'base_game', 'shared')
SONGS = os.path.join(ROOT, 'assets', 'base_game', 'songs')
LISTS = os.path.join(ROOT, 'assets', 'shared')
KEY = 'copy-paste'
STAGE = 'wiik4'
TITLE = 'Night of Nights (Classic)'
SONG = 'night-of-nights-(classic)'
SAKUYA_IMAGE = 'characters/touhou-funkin/touhou-sakuya'
# Sitio de Sakuya en la mansion de Touhou Funkin': pies (y 760) y centro (x 169,5) de la vieja, medidos en su idle
TOUHOU_FEET = 760
TOUHOU_CENTER = 169.5

# (imagen, y, scroll) en el orden de wiik4.lua; todas en x -775, escala 1
LAYERS = [('SKY', -200, 0.2), ('MOON', -200, 0.2), ('WATER', -200, 0.5), ('WAWAROCK1', 200, 0.8), ('WAWAROCK2', 200, 0.8),
          ('LAVA', 400, 1), ('RIGHTROCK', 600, 0.8), ('LEFTROCK', 600, 0.8), ('PLATFORM', 400, 1), ('FRONTROCK', 250, 0.9)]


def mod_path(*parts):
    base = sys.argv[1] if len(sys.argv) > 1 and os.path.basename(sys.argv[0]) == 'copy_paste.py' else mod_dir('fnf-2024-copy-paste')
    return os.path.join(base, 'mods', 'Miku', *parts)


def dst(*parts):
    path = os.path.join(SHARED, *parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    return path


def atlas(name, out, keep):
    info = at.repack_sparrow(mod_path('images', 'characters', name + '.png'), mod_path('images', 'characters', name + '.xml'),
                             dst('images', out + '.png'), dst('images', out + '.xml'), keep=keep)
    print(at.describe(out, info))


def write_character(name, data, image, icon, **changes):
    data = dict(data, image=image, healthicon=icon, vocals_file='', **changes)
    cn.write_json(dst('characters', name + '.json'), data)
    cn.add_to_list(os.path.join(LISTS, 'data', 'characterList.txt'), name)


def write_sakuya():
    """La Sakuya del mod, con un atlas para las dos: la de su cancion y la que sustituye a la de Touhou Funkin'."""
    data = cn.read_json(mod_path('characters', 'Sakuya.json'))
    atlas('Sakuya', SAKUYA_IMAGE, [a['name'] for a in data['animations']])
    cn.copy_file(mod_path('images', 'icons', 'icon-sakuya.png'), dst('images', 'icons', 'icon-touhou-sakuya.png'))
    write_character('sakuya-classic', data, SAKUYA_IMAGE, 'touhou-sakuya')

    idle = next(a for a in data['animations'] if a['anim'] == 'idle')
    frame = next(s for s in at.tf.read_sparrow(dst('images', SAKUYA_IMAGE + '.xml')) if s['name'].startswith(idle['name']))
    scale = data['scale']
    half = float(frame['frameWidth']) / 2, float(frame['frameHeight']) / 2
    left, top = -float(frame['frameX']), -float(frame['frameY'])
    center = -idle['offsets'][0] + half[0] + (left + float(frame['width']) / 2 - half[0]) * scale
    feet = -idle['offsets'][1] + half[1] + (top + float(frame['height']) - half[1]) * scale
    # sing_duration 4: la de la vieja (la camara de TouhouStage se asoma mientras dura la animacion de cantar)
    write_character('touhou-sakuya', data, SAKUYA_IMAGE, 'touhou-sakuya', camera_position=[0, 0], sing_duration=4,
                    position=[round(TOUHOU_CENTER - center), round(TOUHOU_FEET - feet)])


def write_players():
    """BF, su muerte y GF: el pack los cambia para todas sus canciones. Su BOYFRIEND.png es el mismo archivo que el de Project
    Funkin (project_funkin.py: pf-bf), asi que se usa aquel atlas y su icono. Tambien sus offsets: el pack lo movia con
    los del BF normal, que no son los de este dibujo (al cantar abajo se hundia 40 px)."""
    bf = cn.read_json(dst('characters', 'pf-bf.json'))
    anims = [a for a in bf['animations'] if not a['anim'].endswith('-alt') and not a['name'].startswith(('BF dies', 'BF Dead'))]
    write_character('bf-copypaste', bf, bf['image'], bf['healthicon'], animations=anims, camera_position=[0, 0])

    dead = cn.read_json(mod_path('characters', 'bf-dead.json'))
    atlas('RevBFGameOver', 'characters/copy-paste/bf-dead', [a['name'] for a in dead['animations']])
    write_character('bf-copypaste-dead', dead, 'characters/copy-paste/bf-dead', 'pf-bf')

    gf = cn.read_json(mod_path('characters', 'gf.json'))
    atlas('gf_revmix', 'characters/copy-paste/gf', [a['name'] for a in gf['animations']])
    write_character('gf-copypaste', gf, 'characters/copy-paste/gf', 'gf')


def write_stage():
    objects = []
    for name, y, scroll in LAYERS:
        img = Image.open(mod_path('images', 'Wiik4', name + '.png')).convert('RGBA')
        box = img.getchannel('A').getbbox()
        img.crop(box).save(dst('images', KEY, STAGE, name.lower() + '.png'))
        objects.append({
            'type': 'sprite', 'name': name.lower(), 'image': '%s/%s/%s' % (KEY, STAGE, name.lower()), 'x': -775 + box[0],
            'y': y + box[1], 'scale': [1, 1], 'scroll': [scroll, scroll], 'color': '#FFFFFF', 'alpha': 1, 'angle': 0,
            'antialiasing': True, 'filters': 3})
    objects += [{'type': 'gfGroup'}, {'type': 'dadGroup'}, {'type': 'boyfriendGroup'}]
    stage = cn.read_json(mod_path('stages', 'wiik4.json'))
    stage.update(objects=objects, hide_girlfriend=False, camera_boyfriend=[0, 0], camera_opponent=[0, 0],
                 camera_girlfriend=[0, 0], camera_speed=1)
    cn.write_json(dst('stages', STAGE + '.json'), stage)
    cn.add_to_list(os.path.join(LISTS, 'data', 'stageList.txt'), STAGE)
    cn.copy_file(mod_path('images', 'musicBar.png'), dst('images', KEY, 'musicBar.png'))
    cn.copy_file(mod_path('fonts', 'sans.ttf'), os.path.join(ROOT, 'assets', 'fonts', 'copypaste-comic.ttf'))
    cn.copy_file(mod_path('..', 'Main', 'fonts', 'CupheadICFont.ttf'), os.path.join(ROOT, 'assets', 'fonts', 'copypaste-cuphead.ttf'))


def put_clocks(song):
    """Los relojes de Sakuya (el usuario, 26/12/2026; en el mod no los hay): una flecha suelta de cada tramo pasa a ser 'Clock Note', con al menos 12 s
    entre dos, fuera de las siluetas negras y con flechas sueltas detras para los cuchillos (SakuyaNotes). Devuelve sus segundos."""
    mine = sorted((note for section in song['notes'] for note in section['sectionNotes']
                   if (note[1] < 4) == bool(section['mustHitSection'])), key=lambda note: note[0])
    dark, since = [], None
    for time, parts in song['events']:
        for part in parts:
            if part[0] == 'badapplelol':
                if part[1] == 'a': since = time
                elif since is not None: dark.append((since - 2500, time)); since = None
    single = [note for i, note in enumerate(mine) if note[2] <= 0
              and all(abs(other[0] - note[0]) > 5 for other in mine[max(0, i - 1):i + 2] if other is not note)]
    clocks = []
    for note in single:
        if note[0] < 8000: continue  # de entrada, no
        if clocks and note[0] - clocks[-1][0] < 12000 or any(a <= note[0] <= b for a, b in dark): continue
        if len([one for one in single if note[0] + 2200 <= one[0] <= note[0] + 6000]) < 8: continue
        if not any(note[0] - 2000 <= one[0] < note[0] - 300 for one in mine): continue  # nunca la primera flecha de un tramo
        clocks.append(note)
    for note in clocks: note[3:] = ['Clock Note']
    return [round(note[0] / 1000, 1) for note in clocks]


def write_song():
    folder = mod_path('data', 'night-of-nights')
    chart = cn.read_json(os.path.join(folder, 'night-of-nights-hard.json'))
    song = chart['song']
    twin = cn.read_json(os.path.join(folder, 'events.json'))
    assert twin.get('song', twin)['events'] == song['events'], 'events.json ya no es igual que los del chart'
    song.update(song=TITLE, stage=STAGE, player1='bf-copypaste', player2='sakuya-classic', gfVersion='gf-mm',  # la GF de Mario's Madness (el, 29/12/2026); los cuchillos, tools/classic_knives.py
                needsVoices=False, gameOverChar='bf-copypaste-dead')
    print('relojes:', put_clocks(song))
    cn.write_json(dst('data', SONG, SONG + '-hard.json'), chart)
    cn.convert_audio(mod_path('songs', 'night-of-nights', 'Inst.ogg'), os.path.join(SONGS, SONG, 'Inst.ogg'))
    write_week()


def write_week():
    from copy_paste_songs import SONGS as MORE
    songs = [[TITLE, 'touhou-sakuya', [168, 168, 182]]] + [[info['title'], info['icon'], info['color']] for info in MORE.values()]
    cn.write_json(dst('weeks', 'fp_copy_paste.json'), {
        'songs': songs, 'weekCharacters': ['', 'bf', 'gf'], 'weekBackground': 'stage',
        'storyName': 'KeroKero Underground', 'weekBefore': '', 'weekName': 'FNF 2024 Copy-Paste', 'startUnlocked': True,
        'difficulties': '', 'hideStoryMode': True, 'hideFreeplay': False,
    })
    cn.add_to_list(os.path.join(LISTS, 'weeks', 'weekList.txt'), 'fp_copy_paste')


def main():
    if not os.path.isdir(mod_path()):
        raise SystemExit('No encuentro el mod en ' + mod_path())
    write_sakuya()
    write_players()
    write_stage()
    write_song()
    print(TITLE, 'lista')


if __name__ == '__main__':
    main()
