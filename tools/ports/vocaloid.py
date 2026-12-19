"""Importa las canciones de video del pack Vocaloid V10 (motor Psych 1.0.4) a este juego.

Uso:  python tools/ports/vocaloid.py [carpeta del mod]
      (por defecto <MODS>/vocaloid-pack)

En el mod, cada cancion es solo su chart, su Inst y un video que se ve detras de todo
(data/<cancion>/script_video_cam_game.lua, el mismo script en todas): personajes y escenario
son imagenes de relleno de 1x1. Aqui lo hace la clase VocaloidVideoStage (escenario
'vocaloid-video'); este script deja:
  assets/base_game/shared/data/<cancion>/<cancion>-hard.json   chart (escenario y personaje vacio)
  assets/base_game/songs/<cancion>/Inst.ogg                    (el mod no trae voces)
  assets/videos/vocaloid/<cancion>.mp4                         video sin audio, <= 720p: el original en mejor calidad
                                                               si esta en <MODS>/vocaloid-hq (ver abajo); si no, el del mod
  assets/base_game/shared/characters/vocaloid-blank.json       personaje vacio (tambien el del game over)
  assets/base_game/shared/images/characters/vocaloid/blank.*   atlas de 2x2 transparente
  assets/base_game/shared/images/icons/icon-vocaloid.png       el icono transparente del mod (icon-non)
  assets/base_game/shared/stages/vocaloid-video.json
  assets/base_game/shared/weeks/fp_vocaloid.json               semana de Freeplay, en el orden del mod
  assets/base_game/shared/data/<cancion>/vocaloid.json         colores de la barra de vida de esa cancion
  assets/base_game/shared/images/vocaloid/                     HUD propio del pack (ver abajo)

HUD propio del pack (decision suya del 17/12/2026, elegido con maquetas; lo monta VocaloidVideoStage):
  - Flechas y chispazos M1KU de Hatsune Miku: Project Funkin (pack de Teto, <MODS>/qsych-teto-pack/mods/
    HatsuneMiku-ProjectFunkin): NOTE_assets-M1KU y noteSplashes, con su color (disableNoteRGB); los chispazos,
    centrados en la flecha con noteSplashes.txt.
  - Barra de vida de ese mismo mod (hud/healthbarBorder + healthbarWhite), sin iconos; los adornos de color
    de los extremos del borde pasan a blanco y negro (recolor_border). El relleno, con dos colores por
    cancion (HUD_COLORS: sacados de 8 fotogramas de cada video y aprobados por el tal cual).
  - Midscroll siempre y las flechas del rival ocultas (eso lo hace la clase, no el chart).

Videos en mejor calidad (18/12/2026, docs/VIDEOS_VOCALOID_HQ.md): los del mod son copias de 360p; los originales
los baja tools/vocaloid_hq.py a <MODS>/vocaloid-hq/<cancion>.<ext> (comprobados contra el del mod). Aqui se recortan a
la duracion del video del mod y, si van desfasados (HQ_OFFSETS, medido a 30 fps), se recodifican en H.264 con el
ffmpeg del usuario (Krita no trae libx264) para que empiecen en el mismo fotograma. Sin vocaloid-hq, el del mod.
HQ_KEEP_MOD: los que se quedan con el del mod porque no ganan (mismo tamano y la del mod igual o mas limpia).

Cambios respecto al mod:
  - Solo la dificultad Hard (la unica del juego).
  - Nombres de las canciones con mayusculas y sin parentesis ("Bad Apple Sekai"): Freeplay saca de
    ese nombre la carpeta. "sosorry" pasa a "So Sorry" (carpeta so-sorry).
  - No se copian los PNG de relleno (BOYFRIEND, GF_assets, none, pico, BOYFRIEND_DEAD de 21x8),
    DADDY_DEAREST (sin usar) ni dad.json/gf.json: el personaje vacio es un atlas propio de 2x2.
  - Los videos se llaman como la carpeta de la cancion (en el mod, "bakenohana", "sosorry"...).
    "bakanohana.mp4" no lo usa ninguna cancion y no se copia.
Laughing Fit e Ievan Polkka BF Mix (las dos sin video; noche del 18/12/2026): el pack pide a "miku" en los escenarios
mainStage y mainStageErect de V-Slice, que no trae. Decision suya: la Miku normal (M1KU) de Hatsune Miku: Project Funkin
en las dos, en el escenario base del juego (stage 'vocaloid-miku', una copia de 'stage'; VocaloidMikuStage pone el HUD
del pack). Sus charts piden voces que no hay: needsVoices a false. La barra, con los colores de Miku y de BF.
Fuera: YARARARA (ya esta en el juego, del pack de Teto).
Es idempotente: se puede volver a ejecutar.
"""
import json
import os
import re
import sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/, para mods_root
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # tools/ports, para codename
from mods_root import mod_dir  # noqa: E402  (carpeta de los mods de origen, solo lectura)
import codename as cn  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = sys.argv[1] if len(sys.argv) > 1 else mod_dir('vocaloid-pack')
SHARED = os.path.join(ROOT, 'assets', 'base_game', 'shared')
SONGS = os.path.join(ROOT, 'assets', 'base_game', 'songs')
VIDEOS = os.path.join(ROOT, 'assets', 'videos', 'vocaloid')
LISTS = os.path.join(ROOT, 'assets', 'shared')

STAGE = 'vocaloid-video'
CHAR = 'vocaloid-blank'
# personaje del game over de las canciones de video: el vacio, pero con el firstDeath de 21 fotogramas del mod (ver write_dead_character)
DEAD_CHAR = 'vocaloid-dead'
COLOR = [146, 113, 253]  # el de la semana del mod

HQ_DIR = mod_dir('vocaloid-hq')  # los videos originales que baja tools/vocaloid_hq.py (no son del mod)
# segundos del video original en el instante 0 del del mod (vocaloid_hq.py, afinado a 30 fps el 18/12); el resto, 0
HQ_OFFSETS = {'machine-love': 31.0, 'ievan-polkka': 4.0, 'world-is-mine': -0.067, 'kyu-kurarin': -0.033}
# Bake no Hana ya venia a 720p (y con mas bitrate); Bad Apple y PoPiPo solo existen a 480x360 y la del mod se ve
# igual (Bad Apple) o mas limpia (PoPiPo: la de YouTube es una resubida con mas artefactos)
HQ_KEEP_MOD = {'bake-no-hana', 'bad-apple', 'popipo'}
X264_FFMPEG = os.environ.get('X264_FFMPEG',
                             'C:/Users/david/Documents/Playlist/mp3Converter/ffmpeg-8.0-essentials_build/bin/ffmpeg.exe')
MIKU = mod_dir('teto1') + '/mods/HatsuneMiku-ProjectFunkin'  # de donde sale el HUD (solo lectura)
HUD_IMAGES = os.path.join(SHARED, 'images', 'vocaloid')
ARROW_SKIN = 'vocaloid/NOTE_assets-M1KU'
SPLASH_SKIN = 'vocaloid/noteSplashes'

# las dos sin video, con Miku en el escenario base
MIKU_SONGS = {'laughing-fit', 'ievan-polkka-bf-mix'}
MIKU_STAGE = 'vocaloid-miku'
MIKU_CHAR = 'vocaloid-miku'
# donde pisa: el escenario base pone al rival en (100, 100) pensando en Daddy Dearest (unos 470x770); Miku mide 344x682
MIKU_POSITION = [40, 85]

# colores del relleno de la barra por cancion: (rival a la izquierda, tu a la derecha)
HUD_COLORS = {
    'mesmerizer': ('#54C5DC', '#F7012F'),
    'teto-the-31st': ('#55D8A9', '#D1326C'),
    'looping-the-rooms': ('#557CD8', '#CCA856'),
    'young-girl-a': ('#D87355', '#01C2FB'),
    'baumkuchen-end-credits': ('#CC4E4A', '#15C5E5'),
    'kyu-kurarin': ('#55D8B2', '#FC719A'),
    'retry-now': ('#55D894', '#F86FB7'),
    'butcher-vanity': ('#FC3635', '#FCEF00'),
    'bake-no-hana': ('#282830', '#EBEBEB'),
    'bad-apple': ('#282830', '#EBEBEB'),
    'popipo': ('#5BC6CC', '#CC8B5B'),
    'monitoring': ('#CC5B9F', '#5B89CC'),
    'weathergirl': ('#D8B255', '#5B7CCC'),
    'static': ('#2C00DB', '#F6FD09'),
    'spoken-for': ('#1930CC', '#F76F93'),
    'human': ('#282830', '#EBEBEB'),
    'ego-renegade-boy': ('#5587D8', '#F5A217'),
    'tetoris': ('#CC4D61', '#FCD750'),
    'hito-mania': ('#282830', '#EBEBEB'),
    'medicine': ('#282830', '#EBEBEB'),
    'birdbrain': ('#55D8D8', '#D02D2D'),
    'machine-love': ('#5BC4CC', '#DA0143'),
    'so-sorry': ('#5449CC', '#49C8CC'),
    'ievan-polkka': ('#70D6F9', '#D38F33'),
    'toxic-gossip-train': ('#5BA1CC', '#CC7B5B'),
    'split-dance': ('#5ECAD3', '#CC32CA'),
    'rabbit-hole': ('#55D87F', '#E5009C'),
    'miku': ('#D8A255', '#3272CC'),
    'rolling-girl': ('#A15BCC', '#5CA6CE'),
    'world-is-mine': ('#55D8D4', '#E95054'),
    'konton-boogie': ('#1217CC', '#D7335B'),
    'im-talking-to-you': ('#C9CC5B', '#0000FD'),
    'rot-for-clout': ('#55C5D8', '#FC4828'),
    'execution-clap': ('#55D7D8', '#CC211F'),
    'override': ('#DB5A68', '#FCE371'),
    'larping-the-rooms': ('#557DD8', '#CCA651'),
    'kyu-kurarin-sekai': ('#55D8B2', '#FC719A'),
    'bake-no-hana-sekai': ('#55D8CF', '#CC3C46'),
    'bad-apple-sekai': ('#282830', '#EBEBEB'),
    'konton-boogie-sekai': ('#5B78CC', '#CC1640'),
    'override-sekai': ('#62CC5B', '#FADF70'),
    'monitoring-best-friend-remix': ('#D89055', '#5B9ACC'),
    'rabbit-hole-metal': ('#53CCB3', '#F9347B'),
    # sin video: el color de vida de Miku (M1KU.json) y el de BF
    'laughing-fit': ('#00FFF7', '#31B0D1'),
    'ievan-polkka-bf-mix': ('#00FFF7', '#31B0D1'),
}

# carpeta en el mod -> nombre aqui (en el orden de la semana del mod)
SONG_LIST = [
    ('mesmerizer', 'Mesmerizer'),
    ('teto-the-31st', 'Teto the 31st'),
    ('looping-the-rooms', 'Looping the Rooms'),
    ('young-girl-a', 'Young Girl A'),
    ('baumkuchen-end-credits', 'Baumkuchen End Credits'),
    ('kyu-kurarin', 'Kyu-kurarin'),
    ('retry-now', 'Retry Now'),
    ('butcher-vanity', 'Butcher Vanity'),
    ('bake-no-hana', 'Bake no Hana'),
    ('bad-apple', 'Bad Apple'),
    ('popipo', 'PoPiPo'),
    ('monitoring', 'Monitoring'),
    ('weathergirl', 'Weathergirl'),
    ('static', 'Static'),
    ('spoken-for', 'Spoken For'),
    ('human', 'Human'),
    ('ego-renegade-boy', 'Ego Renegade Boy'),
    ('tetoris', 'Tetoris'),
    ('hito-mania', 'Hito Mania'),
    ('medicine', 'Medicine'),
    ('birdbrain', 'Birdbrain'),
    ('machine-love', 'Machine Love'),
    ('sosorry', 'So Sorry'),
    ('ievan-polkka', 'Ievan Polkka'),
    ('toxic-gossip-train', 'Toxic Gossip Train'),
    ('split-dance', 'Split Dance'),
    ('rabbit-hole', 'Rabbit Hole'),
    ('miku', 'Miku'),
    ('rolling-girl', 'Rolling Girl'),
    ('world-is-mine', 'World Is Mine'),
    ('laughing-fit', 'Laughing Fit'),
    ('konton-boogie', 'Konton Boogie'),
    ('im-talking-to-you', "I'm Talking to You"),
    ('rot-for-clout', 'Rot for Clout'),
    ('execution-clap', 'Execution Clap'),
    ('override', 'Override'),
    ('larping-the-rooms', 'Larping the Rooms'),
    ('kyu-kurarin-sekai', 'Kyu-kurarin Sekai'),
    ('bake-no-hana-sekai', 'Bake no Hana Sekai'),
    ('bad-apple-sekai', 'Bad Apple Sekai'),
    ('konton-boogie-sekai', 'Konton Boogie Sekai'),
    ('override-sekai', 'Override Sekai'),
    ('monitoring-best-friend-remix', 'Monitoring Best Friend Remix'),
    ('ievan-polkka-bf-mix', 'Ievan Polkka BF Mix'),
    ('rabbit-hole-metal', 'Rabbit Hole Metal'),
]


def song_path(title):
    """Como Paths.formatToSongPath."""
    path = re.sub(r"[~&;:<>#\s]", '-', title)
    return re.sub(r"[.,'\"%?!]", '', path).strip().lower()


def video_name(folder):
    """El video de la cancion: el 'nombreVideo' de su script_video_cam_game.lua."""
    with open(os.path.join(SRC, 'data', folder, 'script_video_cam_game.lua'), encoding='utf-8', errors='replace') as f:
        match = re.search(r"nombreVideo\s*=\s*['\"]([^'\"]+)['\"]", f.read())
    if match is None:
        raise SystemExit(f'{folder}: el script no dice que video usa')
    return match.group(1)


def video_streams(path):
    """(trae audio, alto del video) con ffprobe."""
    r = cn._run([cn.FFPROBE, '-v', 'error', '-show_entries', 'stream=codec_type,height', '-of', 'json', path])
    streams = json.loads(r.stdout or '{}').get('streams') or []
    audio = any(s.get('codec_type') == 'audio' for s in streams)
    height = max([int(s.get('height') or 0) for s in streams if s.get('codec_type') == 'video'] or [0])
    return audio, height


def write_blank_character():
    """Personaje vacio: atlas de 2x2 transparente con las animaciones de cantar y las del game over.

    En el mod, BF, el rival, GF y el BF del game over son imagenes de relleno: no se ve nadie,
    tampoco al morir (y suenan el sonido y la musica normales del game over)."""
    from PIL import Image
    image_dir = os.path.join(SHARED, 'images', 'characters', 'vocaloid')
    os.makedirs(image_dir, exist_ok=True)
    Image.new('RGBA', (2, 2), (0, 0, 0, 0)).save(os.path.join(image_dir, 'blank.png'))
    # firstDeath dura lo que el de BF (58 fotogramas a 24 fps): luego empieza la musica del game over
    frames = [('blank idle', 1), ('blank firstDeath', 58), ('blank deathLoop', 1), ('blank deathConfirm', 40)]
    lines = ['<?xml version="1.0" encoding="utf-8"?>', '<TextureAtlas imagePath="blank.png">']
    for prefix, count in frames:
        for i in range(count):
            lines.append(f'\t<SubTexture name="{prefix}{i:04d}" x="0" y="0" width="2" height="2"/>')
    lines.append('</TextureAtlas>')
    with open(os.path.join(image_dir, 'blank.xml'), 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(lines) + '\n')

    def anim(name, prefix, loop=False):
        return {'anim': name, 'name': prefix, 'fps': 24, 'loop': loop, 'indices': [], 'offsets': [0, 0]}
    animations = [anim('idle', 'blank idle')]
    animations += [anim(n, 'blank idle') for n in ('singLEFT', 'singDOWN', 'singUP', 'singRIGHT')]
    animations += [anim('firstDeath', 'blank firstDeath'), anim('deathLoop', 'blank deathLoop', True),
                   anim('deathConfirm', 'blank deathConfirm')]
    cn.write_json(os.path.join(SHARED, 'characters', CHAR + '.json'), {
        'animations': animations,
        'vocals_file': '',
        'no_antialiasing': False,
        'image': 'characters/vocaloid/blank',
        'position': [0, 0],
        'healthicon': 'vocaloid',
        'flip_x': False,
        'healthbar_colors': COLOR,
        'camera_position': [0, 0],
        'sing_duration': 4,
        'scale': 1,
        '_editor_isPlayer': False,
    })
    # el icono del mod (icon-non): 300x150 transparente
    cn.copy_file(os.path.join(SRC, 'images', 'icons', 'icon-non.png'),
                 os.path.join(SHARED, 'images', 'icons', 'icon-vocaloid.png'))


def write_dead_character():
    """Personaje del game over de las 43 canciones de video: el atlas vacio de 'vocaloid-blank' con las duraciones del mod.

    En el pack, el BF del game over es el 'bf-dead' de la base con su propio BOYFRIEND_DEAD.xml (el PNG es de relleno,
    21x8 negro): 21 fotogramas de "BF dies", 5 de "BF Dead Loop" y 3 de "BF Dead confirm", a 24 fps. 'firstDeath' dura asi
    0,875 s (no los 58 fotogramas, 2,4 s, del BF de la base) y la musica del game over entra a los 0,875 s. 'vocaloid-blank'
    se queda con los 58 porque lo comparten Hex, Ghost Train y Glitcher; este usa su atlas con 'indices'."""
    def anim(name, prefix, count, loop=False):
        return {'anim': name, 'name': prefix, 'fps': 24, 'loop': loop, 'indices': list(range(count)), 'offsets': [0, 0]}
    blank = cn.read_json(os.path.join(SHARED, 'characters', CHAR + '.json'))
    blank['animations'] = [anim('idle', 'blank idle', 1), anim('firstDeath', 'blank firstDeath', 21),
                           anim('deathLoop', 'blank deathLoop', 1, True), anim('deathConfirm', 'blank deathConfirm', 3)]
    cn.write_json(os.path.join(SHARED, 'characters', DEAD_CHAR + '.json'), blank)


def write_stage():
    # el vocaloid.json del mod: zoom 1.05 (el video lo recibe) y posiciones; GF oculta (era de relleno)
    stage = cn.read_json(os.path.join(SRC, 'stages', 'vocaloid.json'))
    cn.write_json(os.path.join(SHARED, 'stages', STAGE + '.json'), {
        'directory': '',
        'defaultZoom': stage['defaultZoom'],
        'isPixelStage': False,
        'stageUI': 'normal',
        'hide_girlfriend': True,
        'boyfriend': stage['boyfriend'],
        'opponent': stage['opponent'],
        'girlfriend': stage['girlfriend'],
        'camera_boyfriend': [0, 0],
        'camera_opponent': [0, 0],
        'camera_girlfriend': [0, 0],
        'camera_speed': 1,
    })


def write_miku():
    """M1KU de Project Funkin: solo sus animaciones de cantar y el idle, recortadas sin perdida (8192x2500 de
    origen), su icono y el escenario base copiado como 'vocaloid-miku'."""
    import atlas_tools as at
    data = cn.read_json(os.path.join(MIKU, 'data', 'characters', 'M1KU.json'))
    used = ('idle', 'singLEFT', 'singDOWN', 'singUP', 'singRIGHT')  # "scream" y "cmon_bby" no salen en estos charts
    data['animations'] = [a for a in data['animations'] if a['anim'] in used]
    out_dir = os.path.join(SHARED, 'images', 'characters', 'vocaloid')
    info = at.repack_sparrow(os.path.join(MIKU, 'images', 'characters', 'M1KU.png'),
                             os.path.join(MIKU, 'images', 'characters', 'M1KU.xml'),
                             os.path.join(out_dir, 'miku.png'), os.path.join(out_dir, 'miku.xml'),
                             keep=[a['name'] for a in data['animations']], compress_level=1)
    print(at.describe(MIKU_CHAR, info))
    data['image'] = 'characters/vocaloid/miku'
    data['healthicon'] = MIKU_CHAR
    data['position'] = MIKU_POSITION
    data['vocals_file'] = ''
    cn.write_json(os.path.join(SHARED, 'characters', MIKU_CHAR + '.json'), data)
    cn.copy_file(os.path.join(MIKU, 'images', 'icons', 'icon-M1KU.png'),
                 os.path.join(SHARED, 'images', 'icons', 'icon-%s.png' % MIKU_CHAR))
    cn.add_to_list(os.path.join(LISTS, 'data', 'characterList.txt'), MIKU_CHAR)
    stage = cn.read_json(os.path.join(SHARED, 'stages', 'stage.json'))
    stage.pop('_editorMeta', None)
    cn.write_json(os.path.join(SHARED, 'stages', MIKU_STAGE + '.json'), stage)
    cn.add_to_list(os.path.join(LISTS, 'data', 'stageList.txt'), MIKU_STAGE)


def recolor_border(src, dst):
    """El borde de la barra de Miku con sus adornos de color (rosa, cian y verde, en los 110 px de cada
    extremo) pasados a gris segun su brillo. El morado oscuro del contorno y el cuerpo gris se quedan igual."""
    import colorsys
    from PIL import Image
    image = Image.open(src).convert('RGBA')
    pixels = image.load()
    width, height = image.size
    changed = 0
    for y in range(height):
        for x in range(width):
            r, g, b, a = pixels[x, y]
            if a == 0 or 110 <= x < width - 110:
                continue
            h, sat, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if sat > 0.12 and not (0.58 <= h <= 0.75 and v < 0.45):
                c = int(255 * v)
                pixels[x, y] = (c, c, c, a)
                changed += 1
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    image.save(dst)
    return changed


def write_hud():
    """Flechas, chispazos y barra de vida de Hatsune Miku: Project Funkin (ver el comentario de arriba)."""
    images = os.path.join(MIKU, 'images')
    cn.copy_file(os.path.join(images, 'noteSkins', 'NOTE_assets-M1KU.png'), os.path.join(HUD_IMAGES, 'NOTE_assets-M1KU.png'))
    cn.copy_xml(os.path.join(images, 'noteSkins', 'NOTE_assets-M1KU.xml'), os.path.join(HUD_IMAGES, 'NOTE_assets-M1KU.xml'))
    cn.copy_file(os.path.join(images, 'noteSplashes.png'), os.path.join(HUD_IMAGES, 'noteSplashes.png'))
    cn.copy_xml(os.path.join(images, 'noteSplashes.xml'), os.path.join(HUD_IMAGES, 'noteSplashes.xml'))
    # Psych coloca los chispazos sin configuracion pensando en fotogramas de ~300 px; los de Miku son de 168x200 y
    # salian arriba a la izquierda de la flecha (medido en captura: 90 y 80 px). Ajuste en el formato .txt de 0.7
    # que el motor sigue leyendo (prefijo, fps minimo y maximo, desplazamiento x y).
    with open(os.path.join(HUD_IMAGES, 'noteSplashes.txt'), 'w', encoding='utf-8', newline='\n') as f:
        f.write('note splash\n22 26\n-88 -80\n')
    cn.copy_file(os.path.join(images, 'hud', 'healthbarWhite.png'), os.path.join(HUD_IMAGES, 'healthbarWhite.png'))
    changed = recolor_border(os.path.join(images, 'hud', 'healthbarBorder.png'), os.path.join(HUD_IMAGES, 'healthbarBorder.png'))
    print(f'HUD: borde de la barra con {changed} pixeles de los adornos en blanco y negro')


def copy_if_changed(copy, src, dst):
    """Copia solo si falta o cambio de tamano (volver a ejecutar el script no reescribe ~1 GB de videos)."""
    if not (os.path.exists(dst) and os.path.getsize(dst) == os.path.getsize(src)):
        copy(src, dst)


def video_duration(path):
    r = cn._run([cn.FFPROBE, '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', path])
    return float(r.stdout.strip())


def hq_video(path, mod_video, dst):
    """El original de vocaloid-hq, recortado a lo que dura el del mod y alineado con el. False si no hay original."""
    files = [f for f in os.listdir(HQ_DIR) if os.path.splitext(f)[0] == path] if os.path.isdir(HQ_DIR) else []
    if path in HQ_KEEP_MOD or not files:
        return False
    src = os.path.join(HQ_DIR, files[0])
    if os.path.exists(dst) and os.path.getmtime(dst) >= os.path.getmtime(src) and \
            os.path.getsize(dst) != os.path.getsize(mod_video):
        return True  # ya convertido
    length = video_duration(mod_video) + 0.5
    offset = HQ_OFFSETS.get(path, 0.0)
    tmp = dst + '.tmp.mp4'
    if offset == 0:  # mismo arranque: se copia el flujo tal cual, cortado al final
        args = ['-i', src, '-map', '0:v:0', '-t', f'{length:.3f}', '-c', 'copy']
    else:  # recortar (o rellenar con el primer fotograma) al fotograma exacto: hay que recodificar
        pre = ['-ss', f'{offset:.3f}'] if offset > 0 else []
        vf = [] if offset > 0 else ['-vf', f'tpad=start_duration={-offset:.3f}:start_mode=clone']
        # calidad alta, pero sin pasar de ~1,3 veces el bitrate del original (si no, CRF 18 lo hinchaba x3-x5 sin ganar nada)
        # bitrate real = tamano / duracion (el campo bit_rate de ffprobe sale mal en los MP4 fragmentados de YouTube)
        kbps = max(int(os.path.getsize(src) * 8 / video_duration(src) / 1000), 500)
        args = pre + ['-i', src, '-map', '0:v:0'] + vf + ['-t', f'{length:.3f}', '-c:v', 'libx264', '-preset', 'slow',
                                                       '-crf', '18', '-maxrate', f'{kbps * 13 // 10}k',
                                                       '-bufsize', f'{kbps * 26 // 10}k', '-pix_fmt', 'yuv420p']
    cn._run([X264_FFMPEG, '-v', 'error', '-y'] + args + ['-an', '-map_metadata', '-1', '-movflags', '+faststart', tmp])
    os.replace(tmp, dst)
    return True


def port_song(folder, title):
    path = song_path(title)
    chart = cn.read_json(os.path.join(SRC, 'data', folder, f'{folder}-hard.json'))
    chart['song'] = title
    if folder in MIKU_SONGS:
        chart['stage'] = MIKU_STAGE
        chart['player1'] = 'bf'
        chart['player2'] = MIKU_CHAR
        chart['gfVersion'] = 'gf'
    else:
        chart['stage'] = STAGE
        chart['player1'] = CHAR
        chart['player2'] = CHAR
        chart['gfVersion'] = CHAR
        chart['gameOverChar'] = DEAD_CHAR
    chart['needsVoices'] = False
    chart['arrowSkin'] = ARROW_SKIN
    chart['splashSkin'] = SPLASH_SKIN
    chart['disableNoteRGB'] = True  # las M1KU ya traen su color
    cn.write_json(os.path.join(SHARED, 'data', path, f'{path}-hard.json'), chart)
    rival, player = HUD_COLORS[path]
    cn.write_json(os.path.join(SHARED, 'data', path, 'vocaloid.json'), {'rival': rival, 'player': player})
    copy_if_changed(cn.convert_audio, os.path.join(SRC, 'songs', folder, 'Inst.ogg'), os.path.join(SONGS, path, 'Inst.ogg'))
    if folder in MIKU_SONGS:
        return path
    video = video_name(folder)
    src_video = os.path.join(SRC, 'videos', video + '.mp4')
    audio, height = video_streams(src_video)
    if audio or height > 720:
        raise SystemExit(f'{folder}: el video trae audio o pasa de 720p (habria que recodificarlo)')
    dst_video = os.path.join(VIDEOS, path + '.mp4')
    if not hq_video(path, src_video, dst_video):
        copy_if_changed(cn.copy_file, src_video, dst_video)
    return path


def main():
    if not os.path.isdir(SRC):
        raise SystemExit(f'No encuentro el mod en {SRC}')
    write_blank_character()
    write_dead_character()
    write_stage()
    write_hud()
    write_miku()
    week_songs = []
    for folder, title in SONG_LIST:
        path = port_song(folder, title)
        week_songs.append([title, MIKU_CHAR if folder in MIKU_SONGS else 'vocaloid', COLOR])
        print(f'{folder} -> {path}')
    cn.write_json(os.path.join(SHARED, 'weeks', 'fp_vocaloid.json'), {
        'songs': week_songs,
        'weekCharacters': ['', 'bf', 'gf'],
        'weekBackground': 'stage',
        'storyName': 'Vocaloid Pack',
        'weekBefore': '',
        'weekName': 'Vocaloid Pack',
        'startUnlocked': True,
        'difficulties': '',
        'hideStoryMode': True,
        'hideFreeplay': False,
    })
    cn.add_to_list(os.path.join(LISTS, 'data', 'stageList.txt'), STAGE)
    cn.add_to_list(os.path.join(LISTS, 'data', 'characterList.txt'), CHAR)
    print(f'{len(SONG_LIST)} canciones. Falta registrar fp_vocaloid en weekList.txt (lo hace quien compila).')


if __name__ == '__main__':
    main()
