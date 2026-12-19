"""Importa "Atrocity" del mod Atrocity Fan Sprites (carpeta skeletons-vs-jellybean, mod de Psych 0.5.2+) a este juego.

Uso:  python tools/ports/skeletons.py [carpeta del mod]
      (por defecto <MODS>/skeletons-vs-jellybean)

Sustituye al port anterior (el mod viejo "Skeletons vs JellyBean": Atrocity y Atrocity Showdown). Atrocity Showdown ya
no existe: el script borra sus archivos y los de los personajes del mod viejo (ver LEGACY).

El mod nuevo es una carpeta de mod de Psych (sin exe) con UNA cancion, Atrocity, que le anade sprites y animaciones a mitad
de cancion. Lo que lleva:
  data/atrocity/atrocity-hard.json  el chart (BPM 190, velocidad 3,3; sin eventos dentro)
  data/atrocity/events.json         los eventos de la cancion (Psych los mezcla con los del chart): Play Animation,
                                    Change Character, Alt Idle Animation, Camera Follow Pos y el propio "defaultCamZoom"
  data/atrocity/script.lua          HUD invisible hasta el paso 128, velocidad de la camara, flash en el 1536, BF fuera al final
  custom_events/defaultCamZoom      evento propio: cambia el zoom por defecto de la camara
  stages/jelly.json + jelly.lua     el escenario: ourple.png y los esqueletos de fondo (skelliebros.png)
  characters/ + images/characters/  seis personajes sobre cuatro atlas (jellybean y jellybeanE comparten atlas, igual
                                    skeleton y skeletonE)
Todo eso lo hace la clase AtrocityStage (escenario 'atrocity'). Este script deja:
  assets/base_game/shared/data/atrocity/atrocity-hard.json  (con los eventos de events.json dentro: nuestro juego los
                                    carga igual y asi no hay dos sitios; el campo extra de uno de ellos se quita)
  assets/base_game/songs/atrocity/Inst.ogg, Voices.ogg
  assets/base_game/shared/characters/atrocity-*.json y images/characters/atrocity/*  (atlas reempaquetados sin
      perdida con atlas_tools: solo las animaciones que usan)
  assets/base_game/shared/images/atrocity/ourple.png, skelliebros.png/.xml (reempaquetado igual)
  assets/base_game/shared/images/icons/icon-atrocity-{jellybean,skeleton}.png
  assets/base_game/shared/stages/atrocity.json
  assets/base_game/shared/weeks/fp_skeletons.json

Cambios respecto al mod:
  - Game over: el mod no trae scripts, asi que se queda el de siempre (el BF de Psych, 'bf-dead'): no se pone gameOverChar.
  - 'white' (white.png), la capa blanca invisible que crea jelly.lua, no se usa nunca: no se porta.
  - La GF no se carga (hide_girlfriend, como en el mod).
Es idempotente.
"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/, para mods_root
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # tools/ports
from mods_root import mod_dir  # noqa: E402  (carpeta de los mods de origen, solo lectura)
import codename as cn  # noqa: E402
import atlas_tools as at  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = sys.argv[1] if len(sys.argv) > 1 else mod_dir('skeletons-vs-jellybean')
SHARED = os.path.join(ROOT, 'assets', 'base_game', 'shared')
SONGS = os.path.join(ROOT, 'assets', 'base_game', 'songs')
LISTS = os.path.join(ROOT, 'assets', 'shared')

# personaje del mod -> nuestro (prefijo para no chocar con los de otros mods)
CHARACTERS = {
    'jellybean': 'atrocity-jellybean',
    'jellybeanE': 'atrocity-jellybean-e',
    'jellybeananims': 'atrocity-jellybean-anims',
    'skeleton': 'atrocity-skeleton',
    'skeletonE': 'atrocity-skeleton-e',
    'skeletonanims': 'atrocity-skeleton-anims',
}
# imagen del mod (images/characters/<x>) -> nombre de nuestro atlas
ATLASES = {
    'jellybean': 'atrocity-jellybean',
    'jellybeananims': 'atrocity-jellybean-anims',
    'skeleton': 'atrocity-skeleton',
    'skeletonanims': 'atrocity-skeleton-anims',
}
ICONS = {'jellybean': 'atrocity-jellybean', 'skeleton': 'atrocity-skeleton'}
STAGE = 'atrocity'
SONG = ('Atrocity', 'atrocity', 'atrocity-skeleton', [195, 195, 195])  # nombre, carpeta, icono de la semana, color

# Lo del mod viejo (Atrocity Showdown y sus personajes): se borra. Rutas desde assets/base_game.
LEGACY = [
    'shared/data/atrocity-showdown',
    'songs/atrocity-showdown',
    'shared/stages/atrocity-showdown.json',
    'shared/images/atrocity/black.png',
    'shared/images/icons/icon-atrocity-guitur.png',
    'shared/images/icons/icon-atrocity-jellybeanpro.png',
    'shared/images/icons/icon-atrocity-jellybeanproalt.png',
    'shared/images/icons/icon-atrocity-skeletonpro.png',
    'shared/images/icons/icon-atrocity-skeletonproalt.png',
] + ['shared/characters/atrocity-%s.json' % n for n in ('guitur', 'jelly', 'jellypro', 'jellypro-bw', 'skele', 'skele-bw')] \
  + ['shared/images/characters/atrocity/atrocity-%s.%s' % (n, e)
     for n in ('guitur', 'jelly', 'jellypro', 'jellypro-bw', 'skele', 'skele-bw') for e in ('png', 'xml')]
LEGACY_LIST_ENTRIES = {  # entrada vieja de las listas de assets/shared
    'data/characterList.txt': ['atrocity-jelly', 'atrocity-guitur', 'atrocity-jellypro', 'atrocity-skele',
                               'atrocity-skele-bw', 'atrocity-jellypro-bw'],
    'data/stageList.txt': ['atrocity-showdown'],
}


def remove_legacy():
    import shutil
    base = os.path.join(ROOT, 'assets', 'base_game')
    for rel in LEGACY:
        path = os.path.join(base, rel)
        if os.path.isdir(path):
            shutil.rmtree(path)
            print('borrado', rel)
        elif os.path.exists(path):
            os.remove(path)
            print('borrado', rel)
    for rel, entries in LEGACY_LIST_ENTRIES.items():
        path = os.path.join(LISTS, rel)
        with open(path, encoding='utf-8') as f:
            lines = f.read().splitlines()
        kept = [line for line in lines if line.strip() not in entries]
        if len(kept) != len(lines):
            with open(path, 'w', encoding='utf-8', newline='\n') as f:
                f.write('\n'.join(kept) + '\n')
            print('quitado de', rel, ':', ', '.join(sorted(set(lines) - set(kept))))


def port_characters():
    # animaciones que usa cada atlas (la union de los personajes que lo comparten)
    keep = {}
    jsons = {old: cn.read_json(os.path.join(SRC, 'characters', old + '.json')) for old in CHARACTERS}
    for data in jsons.values():
        image = data['image'].split('/')[-1]
        keep.setdefault(image, set()).update(a['name'] for a in data['animations'])
    total_before = total_after = 0
    for image, new in ATLASES.items():
        info = at.repack_sparrow(os.path.join(SRC, 'images', 'characters', image + '.png'),
                                 os.path.join(SRC, 'images', 'characters', image + '.xml'),
                                 os.path.join(SHARED, 'images', 'characters', 'atrocity', new + '.png'),
                                 os.path.join(SHARED, 'images', 'characters', 'atrocity', new + '.xml'),
                                 keep=sorted(keep[image]))
        total_before += info['bytes_before']
        total_after += info['bytes_after']
        print(at.describe(new, info))
    print('personajes: %.0f MB -> %.0f MB decodificados' % (total_before / 2**20, total_after / 2**20))
    for old, new in CHARACTERS.items():
        data = jsons[old]
        data['image'] = 'characters/atrocity/' + ATLASES[data['image'].split('/')[-1]]
        data['healthicon'] = ICONS[data['healthicon']]
        cn.write_json(os.path.join(SHARED, 'characters', new + '.json'), data)
        cn.add_to_list(os.path.join(LISTS, 'data', 'characterList.txt'), new)
    for old, new in ICONS.items():
        cn.copy_file(os.path.join(SRC, 'images', 'icons', 'icon-%s.png' % old),
                     os.path.join(SHARED, 'images', 'icons', 'icon-%s.png' % new))


def port_song():
    name, path = SONG[0], SONG[1]
    chart = cn.read_json(os.path.join(SRC, 'data', path, path + '-hard.json'))
    song = chart['song']
    song['song'] = name
    song['stage'] = STAGE
    song['player1'] = CHARACTERS[song['player1']]
    song['player2'] = CHARACTERS[song['player2']]
    song['gfVersion'] = 'gf'  # no se carga: el escenario oculta a la GF
    song.pop('validScore', None)
    # events.json: Psych 0.5.2 lo suma a los eventos del chart. Aqui van dentro del chart (el juego carga igual los dos).
    events = cn.read_json(os.path.join(SRC, 'data', path, 'events.json'))['song']['events']
    merged = list(song.get('events') or [])
    for group in events:
        time, items = group[0], group[1]  # lo que venga despues (null, "Alt Animation") es basura del editor
        items = [list(e) for e in items]
        for event in items:
            if event[0] == 'Change Character':
                event[2] = CHARACTERS[event[2]]
        merged.append([time, items])
    merged.sort(key=lambda g: g[0])
    song['events'] = merged
    cn.write_json(os.path.join(SHARED, 'data', path, path + '-hard.json'), chart)

    for audio in ('Inst.ogg', 'Voices.ogg'):
        print(path, audio, cn.convert_audio(os.path.join(SRC, 'songs', path, audio), os.path.join(SONGS, path, audio)))


def port_stage():
    data = cn.read_json(os.path.join(SRC, 'stages', 'jelly.json'))
    cn.write_json(os.path.join(SHARED, 'stages', STAGE + '.json'), {
        'directory': '',
        'defaultZoom': data['defaultZoom'],
        'isPixelStage': False,
        'stageUI': 'normal',
        'hide_girlfriend': True,
        'boyfriend': data['boyfriend'],
        'opponent': data['opponent'],
        'girlfriend': data['girlfriend'],
        'camera_boyfriend': [0, 0],
        'camera_opponent': [0, 0],
        'camera_girlfriend': [0, 0],
        'camera_speed': data['camera_speed'],  # 100 (la camara salta); el script lo baja a 1 en el paso 128
    })
    cn.add_to_list(os.path.join(LISTS, 'data', 'stageList.txt'), STAGE)
    cn.copy_file(os.path.join(SRC, 'images', 'ourple.png'), os.path.join(SHARED, 'images', 'atrocity', 'ourple.png'))
    info = at.repack_sparrow(os.path.join(SRC, 'images', 'skelliebros.png'), os.path.join(SRC, 'images', 'skelliebros.xml'),
                             os.path.join(SHARED, 'images', 'atrocity', 'skelliebros.png'),
                             os.path.join(SHARED, 'images', 'atrocity', 'skelliebros.xml'),
                             keep=['Skellies Dance', 'SkelliesE Dance', 'Skellies Transform'])
    print(at.describe('skelliebros', info))


def main():
    if not os.path.isfile(os.path.join(SRC, 'data', 'atrocity', 'atrocity-hard.json')):
        raise SystemExit(f'No encuentro el mod en {SRC}')
    remove_legacy()
    port_characters()
    port_song()
    port_stage()
    name, _, icon, color = SONG
    cn.write_json(os.path.join(SHARED, 'weeks', 'fp_skeletons.json'), {
        'songs': [[name, icon, color]],
        'weekCharacters': ['', 'bf', 'gf'],
        'weekBackground': 'stage',
        'storyName': 'atrocity',
        'weekBefore': '',
        'weekName': 'Atrocity Fan Sprites',
        'startUnlocked': True,
        'difficulties': '',
        'hideStoryMode': True,
        'hideFreeplay': False,
    })
    print('Hecho. fp_skeletons ya esta en weekList.txt y el escenario atrocity en PlayState (AtrocityStage).')


if __name__ == '__main__':
    main()
