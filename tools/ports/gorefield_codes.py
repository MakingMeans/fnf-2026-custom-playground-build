"""Copia la pantalla de codigos de Gorefield (mod de Codename Engine, carpeta `field` del paquete Qsych) y crea el
boton "codes" del menu principal.

Uso:  python tools/ports/gorefield_codes.py [carpeta del mod] [--force]
      (por defecto C:/Users/david/Downloads/QsychEngine2.0/QsychEngine2.0/field/mods/gorefield)
Necesita Pillow. Solo lee la carpeta del mod (no la toca).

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
  assets/base_game/shared/images/mainmenu/menu_codes.png/.xml
      el boton del menu principal ("codes idle" / "codes selected"), dibujado aqui con papercuts-2 imitando a los de
      Psych (letras negras con borde blanco; elegido: blancas, borde negro y sombra, mas grandes)
  assets/videos/gorefield_codes/<codigo>.mp4
      los videos de los codigos de broma del mod (CodesFunctions.meme), con el nombre del codigo (~240 MB)
  assets/base_game/shared/data/codes.json      los codigos (SOLO si no existe: lo edita el usuario; --force lo rehace)
  assets/base_game/shared/weeks/fp_codes.json  semana solo de Freeplay con la cancion "Test" (la del codigo TEST);
      tampoco se sobrescribe sin --force. No toca weekList.txt (la semana la registra quien compila).
Es idempotente.
"""
import json
import os
import random
import shutil
import sys

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
args = list(sys.argv[1:])
FORCE = '--force' in args
if FORCE:
    args.remove('--force')
MOD = args[0] if args else 'C:/Users/david/Downloads/QsychEngine2.0/QsychEngine2.0/field/mods/gorefield'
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


#: Los codigos de ejemplo (data/codes.json). Formato: ver la cabecera de source/states/CodesState.hx.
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


# ------------------------------------------------------------------ boton del menu principal
def render_word(text, font, fill, stroke, stroke_width, shadow, seed):
    """Una palabra con cada letra un poco girada y movida (el temblor de los botones de Psych)."""
    rng = random.Random(seed)
    pad = stroke_width * 2 + 12
    letters = []
    for ch in text:
        l, t, r, b = font.getbbox(ch, stroke_width=stroke_width)
        w, h = r - l + pad * 2, b - t + pad * 2
        img = Image.new('RGBA', (w, h), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        d.text((pad - l, pad - t), ch, font=font, fill=fill, stroke_width=stroke_width, stroke_fill=stroke)
        img = img.rotate(rng.uniform(-4, 4), resample=Image.BICUBIC, expand=True)
        letters.append((img, rng.randint(-3, 3), font.getlength(ch)))
    spacing = stroke_width * 1.3  # que el borde de una letra no tape a la de al lado
    width = int(sum(adv + spacing for _, _, adv in letters) + pad * 4)
    height = max(img.height for img, _, _ in letters) + 16
    word = Image.new('RGBA', (width, height), (0, 0, 0, 0))
    x = pad
    for img, dy, adv in letters:
        word.alpha_composite(img, (int(x - (img.width - adv) / 2) + pad // 2, max(0, 6 + dy)))
        x += adv + spacing
    if shadow:
        # sombra negra desplazada debajo, como la de los botones elegidos de Psych
        alpha = word.split()[3]
        shade = Image.new('RGBA', word.size, (0, 0, 0, 255))
        shade.putalpha(alpha)
        canvas = Image.new('RGBA', (word.width + shadow[0], word.height + shadow[1]), (0, 0, 0, 0))
        canvas.alpha_composite(shade, shadow)
        canvas.alpha_composite(word, (0, 0))
        word = canvas
    return word.crop(word.getbbox())


def build_menu_button():
    font_path = os.path.join(MOD, 'fonts', 'papercuts-2.ttf')
    # contorno blanco grueso, como los otros botones del menu de Psych (con 7 px desentonaba)
    idle_font = ImageFont.truetype(font_path, 116)
    sel_font = ImageFont.truetype(font_path, 132)
    idle = [render_word('CODES', idle_font, (0, 0, 0, 255), (255, 255, 255, 255), 14, None, 10 + i) for i in range(3)]
    sel = [render_word('CODES', sel_font, (255, 255, 255, 255), (0, 0, 0, 255), 9, (6, 9), 20 + i) for i in range(3)]

    # todos los fotogramas de una animacion con el mismo tamano (frameWidth/frameHeight)
    def pad_all(frames):
        w = max(f.width for f in frames)
        h = max(f.height for f in frames)
        res = []
        for f in frames:
            c = Image.new('RGBA', (w, h), (0, 0, 0, 0))
            c.alpha_composite(f, ((w - f.width) // 2, (h - f.height) // 2))
            res.append(c)
        return res

    idle = pad_all(idle)
    sel = pad_all(sel)
    sheet_w = max(idle[0].width, sel[0].width) + 2
    sheet_h = sum(f.height + 1 for f in sel + idle) + 1
    sheet = Image.new('RGBA', (sheet_w, sheet_h), (0, 0, 0, 0))
    entries = []
    y = 1
    for i, f in enumerate(sel):
        sheet.alpha_composite(f, (1, y))
        entries.append(('codes selected%04d' % i, 1, y, f.width, f.height))
        y += f.height + 1
    for i, f in enumerate(idle):
        sheet.alpha_composite(f, (1, y))
        # como los de Psych: 9 fotogramas de idle, cada dibujo 3 veces
        for k in range(3):
            entries.append(('codes idle%04d' % (i * 3 + k), 1, y, f.width, f.height))
        y += f.height + 1
    entries.sort(key=lambda e: (0 if 'idle' in e[0] else 1, e[0]))
    png = out('images/mainmenu/menu_codes.png')
    os.makedirs(os.path.dirname(png), exist_ok=True)
    sheet.save(png)
    xml = ['<?xml version="1.0" encoding="utf-8"?>', '<TextureAtlas imagePath="menu_codes.png">',
           '\t<!-- tools/ports/gorefield_codes.py (fuente papercuts-2 de Gorefield) -->']
    for name, x, y, w, h in entries:
        xml.append('\t<SubTexture name="%s" x="%d" y="%d" width="%d" height="%d"/>' % (name, x, y, w, h))
    xml.append('</TextureAtlas>')
    path = out('images/mainmenu/menu_codes.xml')
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(xml) + '\n')
    written.extend([png, path])


def main():
    if not os.path.isdir(MOD):
        sys.exit('No existe la carpeta del mod: %s' % MOD)
    for src, dst in COPIES:
        copy(src, out(dst))
    copy_xml('images/menus/storymenu/enter.xml', out(IMG + 'enter.xml'), 'enter.png')
    for src, name in FONT_COPIES:
        copy(src, os.path.join(FONTS, name))
    build_menu_button()
    for code, source in MEME_VIDEOS:
        dst = os.path.join(VIDEOS, video_name(code) + '.mp4')
        src = os.path.join(MOD, 'videos', source + '.mp4')
        if not (os.path.exists(dst) and os.path.getsize(dst) == os.path.getsize(src)):
            os.makedirs(VIDEOS, exist_ok=True)
            shutil.copyfile(src, dst)
        written.append(dst)
    write_json(out('data/codes.json'), EXAMPLE_CODES, True)
    write_json(out('weeks/fp_codes.json'), CODES_WEEK, True)
    for path in written:
        print('  ' + os.path.relpath(path, ROOT))
    print('%d archivos.' % len(written))


if __name__ == '__main__':
    main()
