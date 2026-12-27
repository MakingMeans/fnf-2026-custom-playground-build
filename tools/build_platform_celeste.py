"""Lo que los niveles de plataformas toman de Celeste (docs/specs/platforming.md y docs/CREDITS.md): sonidos y sprites del material que descargo el usuario
(25/12/2026). Se copia al repo; el material de origen no se toca.

    python tools/build_platform_celeste.py [carpeta_de_sonidos carpeta_de_sprites]     (por defecto, sus Descargas)

Salida: sounds/platform/*.ogg e images/platform/celeste.png + .xml. Dos sonidos de esa carpeta NO son de Celeste y este programa no los toca: check.ogg y
appear.ogg (la aparicion de Raymond), de Sonic the Hedgehog 3 (SEGA; extraidos por Mr Lange), convertidos y nivelados una vez desde S3K_63.wav y S3K_9C.wav. Despues, python tools/check_sounds.py assets/shared/sounds/platform
"""
import os
import shutil
import subprocess
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DOWNLOADS = os.path.join(os.path.expanduser('~'), 'Downloads')
SOUNDS = os.path.join(DOWNLOADS, 'sonidos-celeste')
SPRITES = os.path.join(DOWNLOADS, 'sprites-celeste', 'Gameplay')
OUT_SOUNDS = os.path.join(ROOT, 'assets', 'shared', 'sounds', 'platform')
OUT_IMAGES = os.path.join(ROOT, 'assets', 'shared', 'images', 'platform')

# el suelo que pisa BF -> la carpeta de Celeste: 4 pisadas y 2 caidas de cada uno
SURFACES = {'grass': '07_grass', 'wet': '10_wetgrass', 'dirt': '00_dirt', 'brick': '01_brick', 'molten': '09_moltenrock', 'moon': '10_moon', 'wood': '03_wood',
            'walkway': '00_woodwalkway', 'metal': '01_metalgirder', 'dream': '02_dreamblockactive', 'stone': '04_whiteblock', 'soft': '10_dreamclouds'}
LANDS = {'walkway': '00_woodwalk', 'soft': '10_moon'}  # alli se llaman un pelo distinto, o no los hay

# nombre aqui -> archivo del material (sin .ogg)
ONES = {
    'air': 'personajes/madeline/char_mad_dash_red_right', 'duck': 'personajes/madeline/char_mad_duck_01',
    'stand': 'personajes/madeline/char_mad_stand_01',
    'revive': 'personajes/madeline/char_mad_revive', 'splash': 'personajes/madeline/char_mad_water_shallow_in_01',
    'wallspring': 'juego/general/game_gen_spring',
    'fall_shake': 'juego/general/game_gen_fallblock_shake', 'fall_hit': 'juego/general/game_gen_fallblock_impact',
    'crystal': 'juego/general/game_gen_diamond_touch_01', 'crystal_back': 'juego/general/game_gen_diamond_return_01',
    'bubble_in': 'juego/04-acantilado/game_04_greenbooster_enter', 'bubble_out': 'juego/04-acantilado/game_04_greenbooster_dash',
    'bubble_back': 'juego/04-acantilado/game_04_greenbooster_reappear',
    'zip_go': 'juego/01-ciudad-abandonada/game_01_zipmover_a_touch_01', 'zip_hit': 'juego/01-ciudad-abandonada/game_01_zipmover_b_impact_01',
    'zip_back': 'juego/01-ciudad-abandonada/game_01_zipmover_c_return_01',
    'launched': 'personajes/madeline/char_mad_jump_assisted',  # saltar con el impulso de un bloque en marcha
    # casetes (el tictac y el cambio), nubes, pluma, llaves e interruptores, bloque con flecha y suelo de tentaculos
    'tick': 'juego/general/game_gen_cassetteblock_switch_1', 'cassette': 'juego/general/game_gen_cassetteblock_switch_2',
    'boost': 'juego/04-acantilado/game_04_cloud_blue_boost', 'boost_pink': 'juego/04-acantilado/game_04_cloud_pink_boost',
    'cloud_back': 'juego/04-acantilado/game_04_cloud_pink_reappear',
    'feather': 'juego/06-reflexion/game_06_feather_get', 'feather_back': 'juego/06-reflexion/game_06_feather_reappear', 'feather_more': 'juego/06-reflexion/game_06_feather_renew',
    'feather_warn': 'juego/06-reflexion/game_06_feather_state_warning', 'feather_end': 'juego/06-reflexion/game_06_feather_state_end',
    'key': 'juego/general/game_gen_key_get', 'unlock': 'juego/03-resort/game_03_key_unlock_m',
    'touch': 'juego/general/game_gen_touchswitch_any', 'touch_last': 'juego/general/game_gen_touchswitch_last',
    'gate': 'juego/general/game_gen_touchswitch_gate_open', 'gate_end': 'juego/general/game_gen_touchswitch_gate_finish',
    'mover': 'juego/04-acantilado/game_04_arrowblock_activate', 'mover_break': 'juego/04-acantilado/game_04_arrowblock_break',
    'mover_back': 'juego/04-acantilado/game_04_arrowblock_reappear',
    'creep_wake': 'juego/03-resort/game_03_fluff_tendril_touch_02', 'creep_out': 'juego/03-resort/game_03_fluff_tendril_emerge_01',
    'creep_grab': 'juego/03-resort/game_03_fluff_tendril_touch_05',
    # el salto en la pared (la capa de pared, sobre el salto de siempre) y el roce al resbalar
    'walljump_left': 'personajes/madeline/char_mad_jump_wall_left', 'walljump_right': 'personajes/madeline/char_mad_jump_wall_right',
    'wallslide': 'personajes/madeline/char_mad_wallslide_general',
    # las alas de la puerta que se escapa (Hakurei II)
    **{'flap_%d' % k: 'juego/10-farewell/game_10_bird_wingflap_%02d' % k for k in range(1, 5)},
    # morir (el golpe, si lo hay, y las bolas; desde el 26/12/2026 tambien al caerse) y el bloque con cara
    'hurt': 'personajes/madeline/char_mad_predeath', 'death': 'personajes/madeline/char_mad_death',
    'press_go': 'juego/06-reflexion/game_06_crushblock_activate', 'press_hit': 'juego/06-reflexion/game_06_crushblock_impact',
    # el ambiente, bajo la musica
    'amb_night': 'ambiente/env_amb_00_main', 'amb_lake': 'ambiente/env_amb_06_lake', 'amb_hot': 'ambiente/env_amb_09_hot',
    'amb_dark': 'ambiente/env_amb_05_interior_dark', 'amb_wind': 'ambiente/env_amb_04_windstrength_0', 'amb_drips': 'ambiente/env_amb_03_interior_basement_water',
    'amb_swamp': 'ambiente/env_amb_02_awake', 'amb_void': 'ambiente/env_amb_09_void', 'amb_castle': 'ambiente/env_amb_05_interior_main',
    'amb_gale': 'ambiente/env_amb_04_windstrength_1', 'amb_shrine': 'ambiente/env_amb_worldmap',
}

GAINS = {'wallslide': 16}


def sounds():
    """Solo lo que antes no sonaba (y la muerte): el salto, el muelle, la puerta y demas siguen siendo los de siempre (build_platform_art.py)."""
    os.makedirs(OUT_SOUNDS, exist_ok=True)
    copies = dict(ONES)
    for name, folder in SURFACES.items():
        for k in range(1, 5): copies['step_%s_%d' % (name, k)] = 'personajes/madeline/char_mad_foot_%s_%02d' % (folder, k)
        for k in range(1, 3): copies['land_%s_%d' % (name, k)] = 'personajes/madeline/char_mad_land_%s_%02d' % (LANDS.get(name, folder), k)
    ffmpeg = os.environ.get('FNF_FFMPEG') or shutil.which('ffmpeg')
    for name, source in copies.items():
        here, there = os.path.join(SOUNDS, *source.split('/')) + '.ogg', os.path.join(OUT_SOUNDS, name + '.ogg')
        if name in GAINS and ffmpeg:  # los que vienen muy flojos
            subprocess.run([ffmpeg, '-v', 'error', '-y', '-i', here, '-af', 'volume=%ddB' % GAINS[name], '-c:a', 'libvorbis', '-q:a', '5', there], check=True)
        else:
            shutil.copyfile(here, there)
    if ffmpeg: scenes(ffmpeg)
    else: print('OJO: sin ffmpeg, la llave y su puerta suenan como en Celeste, a destiempo')
    print('sonidos:', len(copies))


# los que alli acompanan a una escena mas larga que la nuestra, recolocados: (cuando suena aqui, desde, hasta) en segundos del original.
# La llave, sin el golpe sordo de antes de las campanas. La puerta (PlatformState.LOCK_KEY y los cuadros de 'lock'): la llave vuela, el candado salta y revienta.
# La compuerta se abre en 0,8 s (GATE_OPEN) y alli tarda casi tres: el temblor, el roce y ya suena 'gate_end'.
SCENES = {'key': [(0, 0.21, 2.66)], 'unlock': [(0, 0, 0.22), (0.208, 1.755, 2.05), (0.567, 2.39, 2.68)],
          'gate': [(0, 0.03, 0.25), (0.15, 0.62, 1.42)]}


def scenes(ffmpeg):
    for name, parts in SCENES.items():
        cut = ['[0:a]atrim=%.3f:%.3f,asetpts=PTS-STARTPTS,afade=t=in:d=0.004,afade=t=out:st=%.3f:d=%.3f,adelay=%d:all=1[p%d]'
               % (a, b, (b - a) - min(0.3, (b - a) / 2), min(0.3, (b - a) / 2), round(at * 1000), k) for k, (at, a, b) in enumerate(parts)]
        graph = ';'.join(cut) + ';%samix=inputs=%d:normalize=0:duration=longest[o]' % (''.join('[p%d]' % k for k in range(len(parts))), len(parts))
        subprocess.run([ffmpeg, '-v', 'error', '-y', '-i', os.path.join(SOUNDS, *ONES[name].split('/')) + '.ogg', '-filter_complex', graph, '-map', '[o]',
                        '-c:a', 'libvorbis', '-q:a', '6', os.path.join(OUT_SOUNDS, name + '.ogg')], check=True)


def frame(folder, name):
    return Image.open(os.path.join(SPRITES, *folder.split('/'), name)).convert('RGBA')


def pack(frames, width=1024):
    """frames: [(nombre, imagen)] -> images/platform/celeste.png + .xml (Sparrow), cada uno con su marco entero."""
    x = y = row = 0
    spots = []
    for name, im in frames:
        if x + im.width > width: x, y, row = 0, y + row + 1, 0
        spots.append((x, y))
        x += im.width + 1
        row = max(row, im.height)
    out = Image.new('RGBA', (width, y + row))
    text = ['<?xml version="1.0" encoding="utf-8"?>', '<TextureAtlas imagePath="celeste.png">']
    for (name, im), (x, y) in zip(frames, spots):
        out.paste(im, (x, y))
        text.append('\t<SubTexture name="%s" x="%d" y="%d" width="%d" height="%d"/>' % (name, x, y, im.width, im.height))
    out.save(os.path.join(OUT_IMAGES, 'celeste.png'), optimize=True)
    with open(os.path.join(OUT_IMAGES, 'celeste.xml'), 'w', encoding='utf-8', newline='\n') as f: f.write('\n'.join(text + ['</TextureAtlas>', '']))
    return out


def rope(wide):
    """El marco del bloque que arranca, de `wide` casillas por 16 px de alto, a partir del cuadro de 24x24 (nueve trozos de 8)."""
    source = frame('objects/zipmover', 'block.png')
    out = Image.new('RGBA', (wide * 16, 16), (26, 30, 40, 255))
    cells = wide * 2
    for col in range(cells):
        piece = 0 if col == 0 else 2 if col == cells - 1 else 1
        for row in range(2):
            out.alpha_composite(source.crop((piece * 8, row * 16, piece * 8 + 8, row * 16 + 8)), (col * 8, row * 8))
    light = frame('objects/zipmover', 'light01.png')
    out.alpha_composite(light.crop((0, 0, light.width, 8)), (out.width // 2 - light.width // 2, 0))
    return out


def faded(im):
    """La bandera sin encender: el trapo, en gris."""
    out = im.copy()
    pixels = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = pixels[x, y]
            if a and r > 160 and r > g + 60:
                grey = (r * 30 + g * 59 + b * 11) // 100
                pixels[x, y] = (grey, grey, grey + 12, a)
    return out


def tendrils(k):
    """Los tentaculos de una casilla de suelo, cuadro `k` de 9: tres hebras de cuatro trozos de Celeste cada una, con borde negro."""
    strands = [frame('danger/triggertentacle', 'wiggle_v%02d.png' % n) for n in range(9)]  # lienzo de 6x3 con el trazo de pie
    out = Image.new('RGBA', (16, 14), (0, 0, 0, 0))
    for j, x in enumerate((0, 5, 10)):
        for i in range(4):  # de abajo arriba; la punta, mas clara
            if j == 1 and i == 3: continue  # la del medio, mas corta
            part = strands[(k + j * 3 + i * 7) % 9]
            paint = Image.new('RGBA', part.size, (150, 40, 90, 255) if i < 2 else (224, 80, 118, 255))
            paint.putalpha(part.split()[3])
            out.alpha_composite(paint, (x, 11 - i * 3))
    edge = out.copy()
    pixels, src = edge.load(), out.load()
    for y in range(out.height):
        for x in range(out.width):
            if src[x, y][3]: continue
            if any(0 <= x + dx < out.width and 0 <= y + dy < out.height and src[x + dx, y + dy][3] for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                pixels[x, y] = (30, 6, 24, 255)
    return edge


def recolour(im, table):
    """La imagen con sus colores cambiados segun `table` ({color: otro}); None es lo transparente."""
    out = im.copy()
    pixels = out.load()
    for y in range(out.height):
        for x in range(out.width):
            key = None if pixels[x, y][3] == 0 else pixels[x, y][:3]
            if key in table: pixels[x, y] = table[key] + (255,)
    return out


# el bloque con flecha es casi negro (Celeste pinta un color debajo): sobre un fondo oscuro no se veia
ARROW_BLOCK = {(4, 3, 23): (71, 64, 112), (18, 11, 41): (160, 148, 214)}


def disc(size):
    """Un circulo blanco de pixeles, para teñirlo: la bola de volar y su cola."""
    out = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    middle = (size - 1) / 2
    for y in range(size):
        for x in range(size):
            if (x - middle) ** 2 + (y - middle) ** 2 <= (size / 2) ** 2 - 0.2: out.putpixel((x, y), (255, 255, 255, 255))
    return out


def rim(art):
    out = Image.new('RGBA', (art.width + 2, art.height + 2), (0, 0, 0, 0))
    black = Image.new('RGBA', art.size, (0, 0, 0, 255))
    for at in ((0, 1), (2, 1), (1, 0), (1, 2)): out.paste(black, at, art)
    return out


def halo(radius):
    """El brillo de alrededor, en cinco escalones."""
    out = Image.new('RGBA', (radius * 2, radius * 2), (0, 0, 0, 0))
    for y in range(radius * 2):
        for x in range(radius * 2):
            far = ((x - radius + 0.5) ** 2 + (y - radius + 0.5) ** 2) ** 0.5 / radius
            if far < 1: out.putpixel((x, y), (255, 255, 255, int((1 - int(far * 5) / 5) * 200)))
    return out


def crusher():
    """El marco del bloque con cara, de 32x32, llevado a los nueve trozos de 8, y el hueco relleno de su granate."""
    source, out = frame('objects/crushblock', 'block00.png'), Image.new('RGBA', (24, 24), (98, 34, 43, 255))
    for i, x in enumerate((0, 1, 3)):
        for j, y in enumerate((0, 1, 3)):
            out.alpha_composite(source.crop((x * 8, y * 8, x * 8 + 8, y * 8 + 8)), (i * 8, j * 8))
    return out


def tiles(names):
    """Los cuadros de 24x24 (nueve trozos de 8) que el juego recorta para pintar bloques de cualquier medida: casete lleno y hueco, compuerta, bloque con flecha y bloque con cara."""
    out = Image.new('RGBA', (24 * len(names) + 24, 24), (0, 0, 0, 0))
    for k, name in enumerate(names):
        folder, file = name.rsplit('/', 1)
        tile = frame(folder, file + '.png').crop((0, 0, 24, 24))
        if folder == 'objects/moveBlock': tile = recolour(tile, ARROW_BLOCK)
        out.paste(tile, (24 * k, 0))
    out.paste(crusher(), (24 * len(names), 0))
    out.save(os.path.join(OUT_IMAGES, 'celeste_tiles.png'), optimize=True)


def sprites():
    frames = []
    add = lambda name, images: frames.extend(('%s%04d' % (name, k), im) for k, im in enumerate(images))
    add('crystal', [frame('objects/refill', 'idle%02d.png' % k) for k in range(5)])
    add('crystal_out', [frame('objects/refill', 'outline.png')])
    add('bubble', [frame('objects/booster', 'booster%02d.png' % k) for k in range(5)])
    add('bubble_in', [frame('objects/booster', 'booster%02d.png' % k) for k in range(5, 9)])
    add('bubble_pop', [frame('objects/booster', 'booster%02d.png' % k) for k in range(9, 18)])
    add('bubble_out', [frame('objects/booster', 'outline.png')])
    # el muelle de Celeste, tumbado: en reposo y al saltar. Apunta a la derecha ('>'); hacia la izquierda se voltea en el juego
    add('wallspring', [frame('objects/spring', '%02d.png' % k).rotate(-90) for k in range(6)])
    for wide in range(2, 7): add('zip%d_' % wide, [rope(wide)])
    add('cog', [frame('objects/zipmover', 'cog.png')])
    # nubes: la azul y la rosa (y como se deshace)
    add('cloud', [frame('objects/clouds', 'cloud00.png')])
    add('puff', [frame('objects/clouds', 'fragile00.png')])
    add('puff_gone', [frame('objects/clouds', 'fragile%02d.png' % k) for k in range(1, 8)])
    add('feather', [frame('objects/flyFeather', 'idle%02d.png' % k) for k in range(0, 21, 2)])
    add('feather_out', [frame('objects/flyFeather', 'outline.png')])
    # la llave, y la puerta cerrada abriendose (el lienzo entero: al abrirse se ensancha)
    add('key', [frame('collectables/key', 'idle%02d.png' % k) for k in range(14)])
    add('lock', [frame('objects/door', 'lockdoor%02d.png' % k) for k in range(19)])
    add('touch_box', [frame('objects/touchswitch', 'container.png')])
    add('touch_icon', [frame('objects/touchswitch', 'icon%02d.png' % k) for k in range(6)])
    add('gate_icon', [frame('objects/switchgate', 'icon%02d.png' % k) for k in range(6)])
    # la flecha y el aspa son huecos en un cuadro oscuro: se rellenan de claro para que se lean
    add('arrow', [recolour(frame('objects/moveBlock', 'arrow00.png'), {None: (255, 244, 140)})])
    add('cross', [recolour(frame('objects/moveBlock', 'x.png'), {None: (255, 150, 150)})])
    add('flag', [frame('decals/1-forsakencity', 'flag%02d.png' % k) for k in range(5)])
    add('flag_off', [faded(frame('decals/1-forsakencity', 'flag00.png'))])
    add('creep', [tendrils(k) for k in range(9)])
    # volando con la pluma: la bola de Madeline y el circulo de su pelo, a los tamanos con los que lo va encogiendo el juego (de 8 a 3), blancos para teñirlos,
    # y el borde de cada uno, que alli es lo mismo pintado en negro un pixel a cada lado
    core, hair = frame('characters/player', 'starFly00.png'), frame('characters/player', 'hair00.png')
    core, hair = core.crop(core.getbbox()), hair.crop(hair.getbbox())
    for name, art in [('ball', core), ('lock8_', hair)] + [('lock%d_' % n, disc(n)) for n in range(3, 8)]:
        add(name, [art])
        add('rim_' + name, [rim(art)])
    add('halo', [halo(16)])
    face = lambda name: frame('objects/crushblock', name).crop((20, 20, 44, 44)) if frame('objects/crushblock', name).width == 64 else frame('objects/crushblock', name)
    add('face_rest', [face('idle_face.png')])
    add('face_mad', [face('hit00.png')])
    out = pack(frames)
    tiles(['objects/cassetteblock/solid', 'objects/cassetteblock/pressed00', 'objects/switchgate/block', 'objects/moveBlock/base'])
    print('sprites:', len(frames), out.size)


if __name__ == '__main__':
    if len(sys.argv) > 2: SOUNDS, SPRITES = sys.argv[1], os.path.join(sys.argv[2], 'Gameplay')
    sounds()
    sprites()
