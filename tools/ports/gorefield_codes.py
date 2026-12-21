"""Copia la pantalla de codigos de Gorefield (mod de Codename Engine, carpeta `field` del paquete Qsych) y crea el
boton "codes" del menu principal.

Uso:  python tools/ports/gorefield_codes.py [carpeta del mod] [--force]
      (por defecto <MODS>/gorefield (antes field)/mods/gorefield)
Solo lee la carpeta del mod (no la toca).

En el mod los codigos estan dentro del menu de historia (data/states/gorefield/StoryMenuScreen.hx, "CODES MENU" y
"CODES LIST"): un panel que sale por la izquierda con su pestana CODES, un cuadro donde se escribe, el boton ENTER,
la tele de la derecha y una hoja de papel con los codigos ya conseguidos. Aqui es su propio estado,
source/states/CodesState.hx, que se abre desde el menu principal. Lo que hace cada codigo es nuestro: lo dice
data/codes.json (lo edita el usuario; ver el formato al principio de CodesState.hx).

Escribe:
  assets/base_game/shared/images/gorefield_codes/
      panel            el panel (MENU_CODE_STATIC) con la pestana CODES
      caret            el cursor de texto (carcet)
      enter.png/.xml   el boton ENTER (idle y "enter press")
      paper            la hoja con los codigos conseguidos (papel)
      text_box         el cuadro de avisos (TEXT_BOX)
      tv               la tele apagada/encendida (TV_CODE0002+TV_CODE0002, 2 fotogramas de 450x465): decorado
      background       el mosaico de lasanas y Garfields del fondo (menus/WEA_ATRAS)
      easter/*         las imagenes de los codigos de broma del mod (HUMUNGOSAURIO, PERUFIELD, PIJURRO, BUFFIELD y
                       las 4 de PENKARU)
      (la vineta negra es la de Cataclysm, images/gorefield/stages/god/black_vignette: el mismo archivo)
  assets/base_game/shared/sounds/gorefield_codes/
      write (Code_Write_Song), enter (Enter_Code_Sound), panel (Open_and_Close_Secret_Menu), wrong (locked),
      secret_song (secretsong), show_paper, hide_paper, vine_boom, confirm y cancel (menu/confirmMenu, cancelMenu)
  assets/fonts/gorefield-pixelart.ttf (fonts/pixelart.ttf), assets/fonts/gorefield-papercuts.ttf (papercuts-2.ttf)
      (Harbinger_Caps.otf ya la copio tools/ports/gorefield.py)
  assets/videos/gorefield_codes/<codigo>.mp4
      los videos de los codigos de broma del mod (CodesFunctions.meme), con el nombre del codigo (~240 MB)
  assets/base_game/shared/data/codes.json      los codigos (SOLO si no existe: lo edita el usuario; --force lo rehace)
  assets/base_game/shared/weeks/fp_codes.json  semana solo de Freeplay con la cancion "Test" (la del codigo TEST);
      tampoco se sobrescribe sin --force. No toca weekList.txt (la semana la registra quien compila).
Es idempotente.
"""
import json
import os
import shutil
import sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/, para mods_root
from mods_root import mod_dir  # noqa: E402  (carpeta de los mods de origen, solo lectura)

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
args = list(sys.argv[1:])
FORCE = '--force' in args
if FORCE:
    args.remove('--force')
MOD = args[0] if args else mod_dir('field') + '/mods/gorefield'
SHARED = os.path.join(ROOT, 'assets', 'base_game', 'shared')
FONTS = os.path.join(ROOT, 'assets', 'fonts')

IMG = 'images/gorefield_codes/'
SND = 'sounds/gorefield_codes/'
COPIES = [
    ('images/menus/storymenu/MENU_CODE_STATIC.png', IMG + 'panel.png'),
    ('images/menus/storymenu/carcet.png', IMG + 'caret.png'),
    ('images/menus/storymenu/enter.png', IMG + 'enter.png'),
    ('images/menus/storymenu/papel.png', IMG + 'paper.png'),
    ('images/menus/storymenu/TEXT_BOX.png', IMG + 'text_box.png'),
    ('images/menus/storymenu/TV_CODE0002+TV_CODE0002.png', IMG + 'tv.png'),
    ('images/menus/WEA_ATRAS.png', IMG + 'background.png'),
    ('images/menus/storymenu/wow i love easter what about you/cuy.png', IMG + 'easter/cuy.png'),
    ('images/menus/storymenu/wow i love easter what about you/Dibujo_humungosaurio.png', IMG + 'easter/humungosaurio.png'),
    ('images/menus/storymenu/wow i love easter what about you/PIJURRO.png', IMG + 'easter/pijurro.png'),
    ('images/menus/storymenu/wow i love easter what about you/SPOILER_queacabodehacer_20240130060334.png',
     IMG + 'easter/buffield.png'),
] + [
    ('images/menus/storymenu/wow i love easter what about you/penkarue (%d).png' % i, IMG + 'easter/penkaru%d.png' % i)
    for i in range(1, 5)
] + [
    ('sounds/menu/story/Code_Write_Song.ogg', SND + 'write.ogg'),
    ('sounds/menu/story/Enter_Code_Sound.ogg', SND + 'enter.ogg'),
    ('sounds/menu/story/Open_and_Close_Secret_Menu.ogg', SND + 'panel.ogg'),
    ('sounds/menu/story/locked.ogg', SND + 'wrong.ogg'),
    ('sounds/menu/story/secretsong.ogg', SND + 'secret_song.ogg'),
    ('sounds/showPaper.ogg', SND + 'show_paper.ogg'),
    ('sounds/hidePaper.ogg', SND + 'hide_paper.ogg'),
    ('sounds/vineboom.ogg', SND + 'vine_boom.ogg'),
    ('sounds/menu/confirmMenu.ogg', SND + 'confirm.ogg'),
    ('sounds/menu/cancelMenu.ogg', SND + 'cancel.ogg'),
]
FONT_COPIES = [
    ('fonts/pixelart.ttf', 'gorefield-pixelart.ttf'),
    ('fonts/papercuts-2.ttf', 'gorefield-papercuts.ttf'),
]

#: Codigos de video del mod (su mapa `codes` de StoryMenuScreen.hx, CodesFunctions.meme): codigo -> video de videos/.
#: Se copian a videos/gorefield_codes/<codigo en minusculas, espacios = _>.mp4.
MEME_VIDEOS = [
    # youtubers en espanol
    ('TANUKI', 'irl'), ('CABROS', 'LOOOOL'), ('CANDEL', 'idk what call this one'), ('MAGO', 'Pepe_el_Magin_Video'),
    ('SOY NOCHE', 'IM_NIGHT_Video'), ('DASITO', 'Dasito_Code'), ('PEDAZO', 'pedazo gato tremendo'),
    # youtubers en ingles
    ('TAEYAI', 't'), ('NIFFIRG', 'niffirgflumbo'),
    # del equipo
    ('CASSETTE', 'RAP_PARA_POBRES'), ('ESTOY', 'Test'), ('RECIPE', 'SDFSDF'), ('GOKU BLACK', 'GOKU_NEGRO'),
    ('CHART', 'Gorefield_lore'), ('RETURN', 'gorefield_code_video'), ('MANIAS', 'Manias'),
    ('FREE DIAMOND', 'urisus_in_gorefield_brooo.mp4'),
    # extras
    ('SPIDERS', 'cry'), ('SANS', 'SANS'), ('JLOOR', 'JLOOR'), ('FNF', 'FNF'), ('TOP 5', 'top 5'),
    ('PUEBLO MARRON', 'Pueblo_Marron'),
]
VIDEOS = os.path.join(ROOT, 'assets', 'videos', 'gorefield_codes')


def video_name(code):
    return code.lower().replace(' ', '_')


def video_entry(code, source):
    entry = {'code': code, 'action': 'video', 'value': 'gorefield_codes/' + video_name(code)}
    if code == 'ESTOY':  # en el mod avisaba antes del copyright de su musica
        entry['warning'] = 'The music in this video is copyrighted.\nContinue?'
    return entry


#: Los codigos del mod y los nuestros de prueba. El usuario los quito todos el 19/12/2026 (ahora cada codigo sale de una nota del
#: mapa; ver docs/specs/codes.md): solo se escriben con --force. Formato: ver la cabecera de source/states/CodesState.hx.
EXAMPLE_CODES = {
    'codes': [
        {'code': 'LASAGNA', 'action': 'exp', 'value': 500,
         'message': 'Lasagna smells delicious...\n+500 EXP!'},
        {'code': 'CATNIP', 'action': 'key', 'value': 'catnip_key',
         'message': 'You found the CATNIP KEY!\nIt does not open anything... yet.'},
        {'code': 'TEST', 'action': 'song', 'value': 'test', 'play': True,
         'message': 'New song unlocked in Freeplay: TEST'},
        {'code': 'MONDAY', 'action': 'message', 'message': 'I hate Mondays.'},
        # imagenes del mod (CodesFunctions.image; PENKARU = las 4 seguidas, como su CodesFunctions.penk)
        {'code': 'HUMUNGOSAURIO', 'action': 'image', 'value': 'gorefield_codes/easter/humungosaurio'},
        {'code': 'PERUFIELD', 'action': 'image', 'value': 'gorefield_codes/easter/cuy'},
        {'code': 'PIJURRO', 'action': 'image', 'value': 'gorefield_codes/easter/pijurro'},
        {'code': 'BUFFIELD', 'action': 'image', 'value': 'gorefield_codes/easter/buffield'},
        {'code': 'PENKARU', 'action': 'image', 'value': ['gorefield_codes/easter/penkaru%d' % i for i in range(1, 5)]},
    ] + [video_entry(code, source) for code, source in MEME_VIDEOS]
}

#: Semana solo de Freeplay para las canciones que se desbloquean con un codigo (ocultas hasta entonces).
CODES_WEEK = {
    'songs': [['Test', 'bf', [144, 209, 65]]],
    'weekCharacters': ['', 'bf', 'gf'],
    'weekBackground': 'stage',
    'storyName': 'Code Songs',
    'weekBefore': '',
    'weekName': 'Code Songs',
    'startUnlocked': True,
    'difficulties': '',
    'hideStoryMode': True,
    'hideFreeplay': False,
}

written = []


def out(rel):
    return os.path.join(SHARED, *rel.split('/'))


def copy(src_rel, dst_path):
    src = os.path.join(MOD, *src_rel.split('/'))
    os.makedirs(os.path.dirname(dst_path), exist_ok=True)
    shutil.copyfile(src, dst_path)
    written.append(dst_path)


def copy_xml(src_rel, dst_path, image_name):
    """XML de Sparrow sin BOM y con el imagePath del nombre nuevo."""
    import re
    text = open(os.path.join(MOD, *src_rel.split('/')), encoding='utf-8-sig').read()
    text = re.sub(r'imagePath="[^"]*"', 'imagePath="%s"' % image_name, text, count=1)
    os.makedirs(os.path.dirname(dst_path), exist_ok=True)
    with open(dst_path, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text)
    written.append(dst_path)


def write_json(path, value, only_if_missing):
    if only_if_missing and os.path.exists(path) and not FORCE:
        print('  (se conserva %s: ya existe; --force para rehacerlo)' % os.path.relpath(path, ROOT))
        return
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write(json.dumps(value, indent='\t', ensure_ascii=False) + '\n')
    written.append(path)


def main():
    if not os.path.isdir(MOD):
        sys.exit('No existe la carpeta del mod: %s' % MOD)
    for src, dst in COPIES:
        copy(src, out(dst))
    copy_xml('images/menus/storymenu/enter.xml', out(IMG + 'enter.xml'), 'enter.png')
    for src, name in FONT_COPIES:
        copy(src, os.path.join(FONTS, name))
    for code, source in MEME_VIDEOS:
        dst = os.path.join(VIDEOS, video_name(code) + '.mp4')
        src = os.path.join(MOD, 'videos', source + '.mp4')
        if not (os.path.exists(dst) and os.path.getsize(dst) == os.path.getsize(src)):
            os.makedirs(VIDEOS, exist_ok=True)
            shutil.copyfile(src, dst)
        written.append(dst)
    write_json(out('data/codes.json'), EXAMPLE_CODES, True)
    if FORCE:
        write_json(out('weeks/fp_codes.json'), CODES_WEEK, True)  # quitada con ellos: hay que ponerla tambien en weekList.txt
    for path in written:
        print('  ' + os.path.relpath(path, ROOT))
    print('%d archivos.' % len(written))


if __name__ == '__main__':
    main()
