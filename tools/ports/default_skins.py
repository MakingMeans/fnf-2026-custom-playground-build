"""BF y GF por defecto: los de Mario's Madness V2 (decisión del usuario, 23/12/2026; docs/PLAN_W4_EN_ADELANTE.md, sección 16).

- BF `MM_Boyfriend_Assets_CAUSAPE` (en el mod, `bfnew`) con su game over `BF_Gameover_Mario_Assets` (`bfexenewdeath`): en las canciones que llevan el
  BF de siempre (bf, vs-bf, vs-bf-vamp, vs-bf-whitty y entity-bf) y en los tutoriales. No tiene «Hey!»: es su otro «arriba» (COOLUP). Las poses
  COOL son las «-alt»: en Overhead Erect, las de su chart; en las demás, una frase de vez en cuando (backend/AltPhrases). Ni «attack» ni «pre-attack»: ninguna de esas canciones los usa.
- GF `Promotion_GF_Assets` (`gf-promo`): en las canciones donde se ve la de siempre de fondo (Casanova, Vamp, Violent y las cuatro de Touhou). No canta,
  así que en los tutoriales sigue GF_assets. «cheer» es una vuelta entera de su baile.

Reempaqueta las hojas (solo lo que se usa, sin aire: atlas_tools) y escribe los personajes. El mod es solo lectura.
Uso: python -I -X utf8 tools/ports/default_skins.py [--knife]   (--knife: solo el sonido del cuchillo)
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))
import atlas_tools as at  # noqa: E402
import mods_root  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))
MOD = os.path.join(mods_root.MODS, 'marios-madness-v2', 'assets')
IMG = os.path.join(ROOT, 'assets', 'shared', 'images', 'characters')
SHARED = os.path.join(ROOT, 'assets', 'shared', 'characters')
BASE = os.path.join(ROOT, 'assets', 'base_game', 'shared', 'characters')

BF_KEEP = ['IDLE', 'LEFT', 'DOWN', 'UP', 'RIGHT', 'MISSLEFT', 'MISSDOWN', 'MISSUP', 'MISSRIGHT', 'COOLLEFT', 'COOLDOWN', 'COOLUP', 'COOLRIGHT', 'DODGE', 'HIT', 'SCAREDIDLE']
# animación -> (prefijo, desplazamiento); los números son los de `bfnew.json` del mod
BF = [('idle', 'IDLE', (-4, 30)), ('singLEFT', 'LEFT', (4, 31)), ('singDOWN', 'DOWN', (-21, -6)), ('singUP', 'UP', (-28, 90)), ('singRIGHT', 'RIGHT', (-46, 31)),
      ('singLEFTmiss', 'MISSLEFT', (3, 37)), ('singDOWNmiss', 'MISSDOWN', (-29, 40)), ('singUPmiss', 'MISSUP', (-28, 94)), ('singRIGHTmiss', 'MISSRIGHT', (-45, 59)),
      ('hey', 'COOLUP', (-29, 150)), ('hurt', 'HIT', (0, 108)), ('scared', 'SCAREDIDLE', (-4, 30)), ('dodge', 'DODGE', (12, 78))]
BF_ALT = [('singLEFT-alt', 'COOLLEFT', (47, 34)), ('singDOWN-alt', 'COOLDOWN', (-20, -32)), ('singUP-alt', 'COOLUP', (-29, 150)), ('singRIGHT-alt', 'COOLRIGHT', (-10, 20))]
DEAD = [('firstDeath', 'BF dies', (0, 0)), ('deathLoop', 'BF Death Loop', (0, 0)), ('deathConfirm', 'BF Dead confirm', (0, 0))]
BEAT = 'GF Dancing Beat'
GF = [('danceLeft', BEAT, (0, -9), [30] + list(range(15))), ('danceRight', BEAT, (0, -9), list(range(15, 30))), ('sad', 'gf sad', (0, -18), list(range(13))),
      ('cheer', BEAT, (0, -9), list(range(30)))]


def anims(rows, loops=()):
    return [{'offsets': list(r[2]), 'loop': r[0] in loops, 'fps': 24, 'anim': r[0], 'indices': r[3] if len(r) > 3 else [], 'name': r[1]} for r in rows]


def save(path, data):
    with open(path, 'w', encoding='utf-8', newline='\n') as fh:
        json.dump(data, fh, indent='\t', ensure_ascii=False)
        fh.write('\n')
    print('personaje', os.path.relpath(path, ROOT))


def change(path, image, rows, loops=(), **fields):
    """Cambia el dibujo y las animaciones de un personaje; lo demás (sitio, icono, colores) se queda."""
    data = json.load(open(path, encoding='utf-8'))
    data['image'] = 'characters/' + image
    data['animations'] = anims(rows, loops)
    data.update(fields)
    save(path, data)


def without_marks(png, xml, folder):
    """La hoja del game over lleva dos marcas negras en las esquinas de cada fotograma (para cuadrarlo): se borran, y así se puede recortar el aire."""
    Image.MAX_IMAGE_PIXELS = None
    im = Image.open(png).convert('RGBA')
    for x, y, w, h in {tuple(int(float(s[k])) for k in ('x', 'y', 'width', 'height')) for s in at.tf.read_sparrow(xml)}:
        im.paste((0, 0, 0, 0), (x + w - 32, y, x + w, y + 19))
        im.paste((0, 0, 0, 0), (x, y + h - 21, x + 15, y + h))
    out = os.path.join(folder, 'dead.png')
    im.save(out, compress_level=1)
    return out


def knife():
    """El cuchillo que se clava en el primer fotograma de la calavera. El mod no le pone sonido propio (solo el `fnf_loss_sfx` de FNF, que no parece un
    cuchillo), y el usuario lo echaba en falta (24/12/2026): el golpe de espada de Entity y, encima, la hoja del cuchillo de REQUITAL (Vs Sonic.exe), sin
    los 0,29 s de silencio con que empieza."""
    ffmpeg = 'C:/Program Files/Krita (x64)/bin/ffmpeg.exe'
    hit = os.path.join(mods_root.mod_dir('entity-demo'), 'assets', 'shared', 'sounds', 'notes', 'slash_hit.ogg')
    blade = os.path.join(mods_root.mod_dir('sanic'), 'contents', 'REQUITAL', 'sounds', 'knife.ogg')
    mix = ('[0:a]aformat=sample_rates=44100:channel_layouts=stereo,atrim=start=0.03,asetpts=PTS-STARTPTS,volume=0.9[a];'
           '[1:a]aformat=sample_rates=44100:channel_layouts=stereo,atrim=start=0.29,asetpts=PTS-STARTPTS,volume=2.4[b];'
           '[a][b]amix=inputs=2:duration=longest,volume=1.2,alimiter=limit=0.6:level=false[o]')
    out = os.path.join(ROOT, 'assets', 'shared', 'sounds', 'knife_death.ogg')
    subprocess.run([ffmpeg, '-y', '-loglevel', 'error', '-i', hit, '-i', blade, '-filter_complex', mix, '-map', '[o]', '-map_metadata', '-1',
                    '-c:a', 'vorbis', '-strict', '-2', '-q:a', '6', out], check=True)
    print('sonido', os.path.relpath(out, ROOT))


def main():
    if '--knife' in sys.argv:
        return knife()
    temp = tempfile.TemporaryDirectory()
    for src, dst, keep in (('images/characters/MM_Boyfriend_Assets_CAUSAPE', 'bf-mm', BF_KEEP), ('shared/images/characters/BF_Gameover_Mario_Assets', 'bf-mm-dead', None),
                           ('shared/images/characters/Promotion_GF_Assets', 'gf-mm', [BEAT, 'gf sad'])):
        png = os.path.join(MOD, src + '.png')
        if dst == 'bf-mm-dead':
            png = without_marks(png, os.path.join(MOD, src + '.xml'), temp.name)
        info = at.repack_sparrow(png, os.path.join(MOD, src + '.xml'), os.path.join(IMG, dst + '.png'), os.path.join(IMG, dst + '.xml'), keep=keep, compress_level=9)
        print(at.describe(dst, info))
    change(os.path.join(SHARED, 'bf.json'), 'bf-mm', BF + BF_ALT)
    for name in ('vs-bf', 'entity-bf'):
        change(os.path.join(BASE, name + '.json'), 'bf-mm', BF + BF_ALT)
    change(os.path.join(BASE, 'vs-bf-vamp.json'), 'bf-mm', BF + BF_ALT + [('fuckyouu', 'COOLUP', (-29, 150))])  # el gesto de Violent (0:45), que en la hoja de antes no estaba
    change(os.path.join(BASE, 'vs-bf-whitty.json'), 'bf-mm', BF + BF_ALT)
    dead = {'no_antialiasing': False, 'image': 'characters/bf-mm-dead', 'position': [-170, 70], 'healthicon': 'bf', 'flip_x': True, 'healthbar_colors': [49, 176, 209], 'camera_position': [0, 0],
            'sing_duration': 4, 'scale': 1, 'animations': anims(DEAD, ('deathLoop',))}
    save(os.path.join(SHARED, 'bf-mm-dead.json'), dead)
    # su música, sin las voces de Mario (GameOverSubstate del mod, `bfexenewdeath`); el golpe es el mismo fnf_loss_sfx que ya trae el juego
    for name in ('mario_gameovernew', 'mario_retry'):
        shutil.copyfile(os.path.join(MOD, 'shared', 'music', name + '.ogg'), os.path.join(BASE, '..', 'music', 'mario_madness', name + '.ogg'))
    knife()
    # las de origen Codename (vs-bf) cuentan desde los pies: -208 y -768 de más, como vs-bf-dead respecto a bf-dead
    change(os.path.join(BASE, 'vs-bf-dead.json'), 'bf-mm-dead', DEAD, ('deathLoop',), position=[-170 - 208, 70 - 768])
    gf = json.load(open(os.path.join(SHARED, 'gf.json'), encoding='utf-8'))
    gf['image'] = 'characters/gf-mm'
    gf['animations'] = anims(GF)
    save(os.path.join(SHARED, 'gf-mm.json'), gf)
    change(os.path.join(BASE, 'vs-gf.json'), 'gf-mm', GF + [('combo50',) + GF[3][1:], ('drop70',) + GF[2][1:]])


if __name__ == '__main__':
    main()
