"""Importa las canciones de V.S. Whitty: X-PANSION (V-Slice 0.8) a este juego (18/12/2026).

Uso:  python tools/ports/whitty.py [canciones...]     (sin nombres, todas; carpeta del mod con mod_dir)

Canciones (decision suya del 17/12/2026: todas con BF, nada de Pico):
  - Lo-Fight y Overhead ('hard'), en `whittyAlley`.
  - Lo-Fight Erect y Overhead Erect (variacion 'erect', dificultad 'nightmare' desde el 26/12/2026; antes 'erect'), en `whittyAlleyErect`.
  - Ballistic ('hard'), en `whittyAlleyBallistic`.
Con el conversor comun (tools/ports/vslice.py): charts con sus eventos de V-Slice, Whitty y la GF de pie del mod
(atlas de Animate; Whitty con sus animaciones de otros atlas solo donde se usan) y nuestro BF ('vs-bf') en lugar del
de V-Slice, que el mod no trae. Lo propio de cada cancion (scripts .hxc del mod) lo hace `WhittyStage`.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/, para mods_root
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # tools/ports
from mods_root import mod_dir  # noqa: E402
import codename as cn  # noqa: E402
import vslice as vs  # noqa: E402

MOD = mod_dir('whitty-x-pansion')
IMG = 'whitty'                # images/whitty/... (escenarios)
CHAR_IMG = 'characters/whitty'
WEEK = 'fp_whitty'
COLOR = [76, 59, 92]

# animaciones de Whitty que estan en su atlas principal; las demas se piden por cancion
WHITTY_BASE = ['idle', 'singLEFT', 'singDOWN', 'singUP', 'singRIGHT', 'singLEFTmiss', 'singDOWNmiss', 'singUPmiss',
               'singRIGHTmiss', 'hey']
WHITTY_XPLODE = ['singUP-xplode', 'singUP-xplode-hold']
WHITTY_ANGRY = ['idle-alt', 'idle-alt-hold', 'idle-embarrassed', 'idle-embarrassed-hold', 'idle-cool', 'idle-pissed',
                'idle-pissed-hold', 'singLEFT-alt', 'singDOWN-alt', 'singUP-alt', 'singRIGHT-alt', 'calmDown',
                'rabies', 'charge', 'charge-hold', 'punch', 'kick', 'stabbed', 'stabbed-hold']

SONGS = {
    'lo-fight': {'title': 'Lo-Fight', 'song': 'lo-fight', 'stage': 'whitty-alley', 'opponent': 'whitty'},
    'overhead': {'title': 'Overhead', 'song': 'overhead', 'stage': 'whitty-alley', 'opponent': 'whitty'},
    'ballistic': {'title': 'Ballistic', 'song': 'ballistic', 'stage': 'whitty-alley-ballistic',
                  'opponent': 'whitty-ballistic'},
    'lo-fight-erect': {'title': 'Lo-Fight Erect', 'song': 'lo-fight', 'variation': 'erect', 'difficulty': 'nightmare',
                       'stage': 'whitty-alley-erect', 'opponent': 'whitty'},
    # V-Slice: bf-whitty y gf-standing-sparrow (la misma GF en Sparrow, por el filtro de color); aqui, la de Animate
    'overhead-erect': {'title': 'Overhead Erect', 'song': 'overhead', 'variation': 'erect', 'difficulty': 'nightmare',
                       'stage': 'whitty-alley-erect', 'opponent': 'whitty-angry', 'player': 'vs-bf-whitty'},
}
# bf-whitty: nuestro BF con las cuatro poses "alt" de characters/bfWhittyAlts (Animate). Su sitio, medido alineando
# los pies de cada pose con los de nuestro BF en la misma direccion (DOWN, UP y RIGHT: -228/-221/-216, -242/-244;
# LEFT se va a -265 por la mano en el suelo): offsets [-222, -243] para las cuatro, como en el mod (todas [46, 2]).
BF_ALT_OFFSETS = [-222, -243]
SOUNDS = ['carPass0', 'carPass1', 'carPass2', 'carPass3', 'Badnoise1', 'Badnoise2', 'Badnoise3', 'bombTicks',
          'whittyBlowsUp']
# Ballistic: la bomba del HUD y el humo de BF y la GF (scripts/songs/ballistic.hxc)
EXTRA_ATLASES = ['whitty/xplodeTimer/bombGraphic', 'characters/bfBallisticSmoke', 'characters/gfBallisticSmoke']
EXTRA_IMAGES = ['whitty/xplodeTimer/fuse', 'whitty/xplodeTimer/fuseBurn']


def characters():
    vs.vslice_bf()
    vs.convert_character(MOD, 'gf-standing', 'whitty-gf', CHAR_IMG, icon='gf', color=[165, 0, 77])
    vs.convert_character(MOD, 'whitty', 'whitty', CHAR_IMG, anims=WHITTY_BASE + WHITTY_XPLODE)
    vs.copy_icon(MOD, 'whitty', 'whitty')
    vs.convert_character(MOD, 'whitty', 'whitty-angry', CHAR_IMG, anims=WHITTY_BASE + WHITTY_ANGRY)
    bf_whitty()
    vs.convert_character(MOD, 'whitty-ballistic', 'whitty-ballistic', CHAR_IMG)
    vs.copy_icon(MOD, 'whitty-ballistic', 'whitty-ballistic')


def bf_whitty():
    folder = os.path.join(MOD, 'shared', 'images', 'characters', 'bfWhittyAlts')
    vs.copy_animate(folder, os.path.join(vs.SHARED, 'images', 'characters', 'bfWhittyAlts'))
    info = vs.animate_info(folder)
    data = vs.psych_variant('vs-bf', 'vs-bf-whitty')
    anims = [a for a in data['animations'] if not a['anim'].endswith('-alt')]
    for d, label in (('LEFT', 'bfWhittyAltLeft'), ('DOWN', 'bfWhittyAltDown'), ('UP', 'bfWhittyAltUp'),
                     ('RIGHT', 'bfWhittyAltRight')):
        start, length = info['labels'][label]
        anims.append({'anim': f'sing{d}-alt', 'name': info['symbol'], 'fps': 24, 'loop': False,
                      'indices': list(range(start, start + length)), 'offsets': BF_ALT_OFFSETS,
                      'atlas': 'characters/bfWhittyAlts'})
    data['animations'] = anims
    cn.write_json(os.path.join(vs.SHARED, 'characters', 'vs-bf-whitty.json'), data)


def stages():
    vs.convert_stage(MOD, 'whittyAlley', 'whitty-alley', IMG)
    vs.convert_stage(MOD, 'whittyAlleyBallistic', 'whitty-alley-ballistic', IMG)
    # la capa "overlay" (4831x2960, una luz difuminada) va de textura del filtro: a la mitad
    vs.convert_stage(MOD, 'whittyAlleyErect', 'whitty-alley-erect', IMG + '/erect', factors={'overlay': 0.5})


def extras():
    src = os.path.join(MOD, 'shared', 'images')
    for folder in EXTRA_ATLASES:
        vs.copy_animate(os.path.join(src, folder), os.path.join(vs.SHARED, 'images', folder))
    for img in EXTRA_IMAGES:
        for ext in ('.png', '.xml'):
            if os.path.exists(os.path.join(src, img + ext)):
                cn.copy_file(os.path.join(src, img + ext), os.path.join(vs.SHARED, 'images', img + ext))


def sounds():
    for name in SOUNDS:
        cn.copy_file(os.path.join(MOD, 'shared', 'sounds', 'whitty', name + '.ogg'),
                     os.path.join(vs.SHARED, 'sounds', 'whitty', name + '.ogg'))


def song(key):
    c = SONGS[key]
    meta, _ = vs.song_files(MOD, c['song'], c.get('variation', ''))
    suf = '-' + c['variation'] if c.get('variation') else ''
    inst = cn.probe(os.path.join(MOD, 'songs', c['song'], f'Inst{suf}.ogg'))['duration'] * 1000
    chart, unknown = vs.convert_chart(MOD, c['song'], title=c['title'], player=c.get('player', 'vs-bf'),
                                      opponent=c['opponent'],
                                      gf='whitty-gf', stage=c['stage'], variation=c.get('variation', ''),
                                      difficulty=c.get('difficulty', 'hard'), note_kinds=c.get('kinds'),
                                      inst_ms=inst, extra={'gameOverChar': 'vs-bf-dead'})
    vs.write_chart(key, chart)
    audio = vs.copy_audio(MOD, c['song'], key, variation=c.get('variation', ''), player_voice='bf',
                          opponent_voice='whitty')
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
    vs.write_week(WEEK, 'V.S. Whitty', [(SONGS[k]['title'], 'whitty', COLOR) for k in SONGS])
    print('Hecho. Falta registrar', WEEK, 'en weekList.txt y los escenarios en PlayState (WhittyStage).')


if __name__ == '__main__':
    main()
