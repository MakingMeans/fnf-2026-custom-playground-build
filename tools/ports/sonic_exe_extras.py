"""Importa "You Can't Run", "Triple Trouble", "Too Slow" y "Yourself" (STORY MODE), "Hellbent", "Gotta Go" y "Fate" (LORD X), "Fight or Flight"
(STARVED), "Fatality" (FATAL), "Godspeed" (EXE) y "Vanilla Milk" y "Chocolate Milk" (SUNKY) de Vs Sonic.exe (carpeta sanic) a este juego, solo para Freeplay (semana fp_sonic_exe).

Uso:  python tools/ports/sonic_exe_extras.py [carpeta sanic] [--only=cancion[,cancion]]
      (por defecto <MODS>/vs-sonic-exe (antes sanic))
      --only=fatality: solo esas canciones (you-cant-run, fight-or-flight, fatality, triple-trouble, godspeed, vanilla-milk,
      chocolate-milk, too-slow, hellbent, gotta-go, fate, yourself)
Necesita Pillow y numpy. Usa las piezas de tools/ports/sonic_exe.py (lectura del exe, recortes de las .webp, atlas de
Animate, pausa y splashes), como prey.py.

La logica de cada cancion va en Haxe: source/states/stages/YouCantRunStage.hx, FightOrFlightStage.hx, FatalityStage.hx y
TripleTroubleStage.hx, GodspeedStage.hx, TooSlowStage.hx, HellbentStage.hx, GottaGoStage.hx, FateStage.hx, YourselfStage.hx y
SunkyStage.hx con VanillaMilkStage.hx y ChocolateMilkStage.hx (todas heredan de SonicStage). No se copia ningun Lua: lo que el mod tenia en scripts (stages/*.hx, data/<cancion>/*.lua
y *.hx, custom_events y custom_notetypes) esta en esas clases.
Es idempotente: se puede volver a ejecutar. Anade las canciones a fp_sonic_exe.json, los escenarios a stageList.txt y los
personajes a characterList.txt.
"""
import io
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sonic_exe as S  # noqa: E402  (lee sys.argv para la carpeta del mod: mismo primer argumento)

STORY = 'contents/STORY MODE/'
STARVED = 'contents/STARVED/'
FATAL = 'contents/FATAL/'
EXE = 'contents/EXE/'
SUNKY = 'contents/SUNKY/'
_ported_images = set()


# ---------------------------------------------------------------- piezas comunes
def image(mod, src_noext, dst_noext):
    """Imagen suelta (con su .xml si es atlas Sparrow); cada una se copia una vez por ejecucion."""
    if dst_noext in _ported_images:
        return
    _ported_images.add(dst_noext)
    S.port_image(mod, src_noext, dst_noext)


def fill_empty_frames(rel):
    """Los fotogramas de 0x0 de un atlas Sparrow pasan a ser un pixel transparente: flixel avisa de cada uno y, en debug, abre la consola encima de la cancion."""
    path = os.path.join(S.SHARED, 'images', rel + '.xml')
    with open(path, encoding='utf-8-sig', newline='') as f:
        text = f.read()
    box = '%s%s x="0" y="0" width="1" height="1" frameX="0" frameY="0"'
    fixed = re.sub(r'(<SubTexture )(name="[^"]*") x="\d+" y="\d+" width="0" height="0" frameX="-?\d+" frameY="-?\d+"', lambda m: box % m.groups(), text)
    if fixed != text:
        from PIL import Image
        assert Image.open(path[:-4] + '.png').getchannel('A').getpixel((0, 0)) == 0
        with open(path, 'w', encoding='utf-8', newline='') as f:
            f.write(fixed)


def character(mod, json_id, name, image_src, image_dst, icon, icon_src=None, edit=None, mirrored=False):
    """Un personaje del mod con otro nombre: su imagen (Sparrow o atlas de Animate) y su icono."""
    data = mod.json(json_id)
    atlas = image_src + '/Animation.json' in mod.assets
    if image_dst not in _ported_images:
        _ported_images.add(image_dst)
        if atlas:
            S.port_atlas(mod, image_src, 'characters/' + image_dst)
        else:
            S.port_image(mod, image_src, 'characters/' + image_dst)
    data['image'] = 'characters/' + image_dst
    data['healthicon'] = icon
    data.pop('_editor_isPlayer', None)
    if edit:
        edit(data)
    if atlas:
        S.fix_indices_symbol_clash(data, data['image'])
        S.fix_indices_out_of_range(data, data['image'])
        S.convert_atlas_offsets(data, data['image'], mirrored)
    S.write_json('characters/%s.json' % name, data)
    if icon_src:
        image(mod, icon_src, 'icons/icon-' + icon)


def fix_events(events, names, fix=None):
    """Eventos con los personajes renombrados ("Change Character"); `fix(sub)` devuelve el evento cambiado o None (fuera)."""
    out = []
    for time, subs in events:
        kept = []
        for sub in subs:
            sub = list(sub)
            if fix:
                sub = fix(sub)
                if sub is None:
                    continue
            if sub[0] == 'Change Character':
                sub[2] = names.get(sub[2].strip(), sub[2])
            kept.append(sub)
        if kept:
            out.append([time, kept])
    return out


def events_file(mod, src_id, dst_song, names, fix=None):
    """data/<cancion>/events.json del mod (ver fix_events)."""
    data = mod.json(src_id)
    song = data.get('song', data) if isinstance(data.get('song'), dict) else data
    out = fix_events(song.get('events', []), names, fix)
    S.write_json('data/%s/events.json' % dst_song, {'events': out, 'format': 'psych_v1'})
    return sum(len(e[1]) for e in out)


def chart(mod, src_id, dst_song, names, stage, arrow_skin, extra=None, fix=None):
    """El chart (como S.port_chart) con sus eventos arreglados como los de events.json (fix_events)."""
    notes, _ = S.port_chart(mod, src_id, dst_song, names, stage, arrow_skin, extra)
    path = os.path.join(S.SHARED, 'data', dst_song, dst_song + '-hard.json')
    with open(path, encoding='utf-8') as f:
        data = json.load(f)
    events = fix_events(data.get('events', []), names, fix)
    data['events'] = events
    S.write_json('data/%s/%s-hard.json' % (dst_song, dst_song), data)
    return notes, sum(len(e[1]) for e in events)


def stage_json(mod, src_id, name, **extra):
    data = mod.json(src_id)
    data['directory'] = ''
    for key in ('preload', '_editorMeta'):
        data.pop(key, None)
    data.update({'camera_boyfriend': [0, 0], 'camera_opponent': [0, 0], 'camera_girlfriend': [0, 0], 'camera_speed': 1})
    data.update(extra)
    S.write_json('stages/%s.json' % name, data)


def copy(mod, src_id, rel):
    S.write(rel, mod.read(src_id))


FFMPEG = os.environ.get('FFMPEG', 'C:/Program Files/Krita (x64)/bin/ffmpeg.exe')  # el de Krita (ver codename.py)


def remux_ogg(folder, names):
    """Rehace el contenedor Ogg de cada archivo (mismo audio: -c:a copy, sin las etiquetas)."""
    import subprocess
    for name in names:
        path = os.path.join(folder, name)
        tmp = path + '.remux.ogg'
        subprocess.run([FFMPEG, '-v', 'error', '-y', '-i', path, '-map_metadata', '-1', '-c:a', 'copy', tmp], check=True)
        os.replace(tmp, path)


def pause_minis(mod, song, minis):
    for mini in minis:
        image(mod, 'assets/exe/pause/mini-sonics/' + mini, 'sonic_exe/pause/mini/' + mini)


def start_screen(mod, folder, song):
    """Pantalla de inicio "slide" de StartScreen.lua (circulo y titulo)."""
    for part in ('circle', 'text'):
        image(mod, 'contents/images/StartScreens/%s/%s' % (folder, part), '%s/StartScreen/%s' % (song, part))


def blood_splashes(mod, pixel=False):
    """Splashes de sangre de noteSplashGlobal.lua (la de por defecto y la pixel)."""
    names = ('BloodSplashPixel', 'holds/BloodSplashPixelHOLD') if pixel else ('BloodSplash', 'holds/BloodSplashHOLD')
    for name in names:
        image(mod, 'contents/images/exeSplashes/' + name, 'sonic_exe/splashes/' + name)


def ycr_event(sub):
    """Fuera los "Set Property" de gameplayCam.settings (la camara del motor del mod: aqui la lleva SonicStage), y
    "dad.animSuffix" (un campo del Character del mod que el nuestro no tiene) pasa a "ycrEvents dadAnimSuffix"."""
    if sub[0] == 'Set Property' and sub[1].strip().startswith('gameplayCam'):
        return None
    if sub[0] == 'Set Property' and sub[1].strip() == 'dad.animSuffix':
        return ['ycrEvents', 'dadAnimSuffix', sub[2]]
    return sub


# ---------------------------------------------------------------- You Can't Run (STORY MODE)
YCR = 'you-cant-run'
YCR_CHARACTERS = {  # personaje del mod -> aqui
    'bf': 'you-cant-run-bf',
    'bfpixel': 'you-cant-run-bf-pixel',
    'gf parada': 'you-cant-run-gf',
    'gf pixel yrc': 'you-cant-run-gf-pixel',
    'sonic.exe 2': 'you-cant-run-xeno',
    'sonic.exe 2 p': 'you-cant-run-xeno-pixel',
    'sonic.exe 2-grito': 'you-cant-run-xeno-scream',
    'bfexe-dead': 'you-cant-run-bf-dead',
    'bf-dead-ycr': 'you-cant-run-bf-dead-pixel',
}
# fondo de stages/you-cant-run.hx (yrc/...): las de animacion llevan .xml
YCR_STAGE_IMAGES = ['vc', 'sky', 'backBackRocks', 'middleRocks', 'backRocks', 'floor', 'frontRocks', 'caverna', 'fondocaberna',
                    'piso2', 'piso', 'backRocksCrystal', 'floorCrystal', 'frontRocksCrystal', 'glow']
# sonicHUD.lua (HUD pixel de la parte pixel)
YCR_PIXEL_HUD = ['score', 'time', 'misses', 'misses-alt', 'numbers', 'health']


def port_you_cant_run(mod):
    names = YCR_CHARACTERS
    notes, _ = chart(mod, STORY + 'data/you-cant-run/you-cant-run.json', YCR, names, 'you-cant-run', 'sonic_exe/NOTE_assets', {
        'gfVersion': names['gf parada'],
        # gameOver.hx: bfexe-dead (bf-dead-ycr en la parte pixel, lo cambia el escenario), la musica de STORY MODE y su sonido
        'gameOverChar': names['bfexe-dead'], 'gameOverSound': 'fnf_loss_sfx',
        'gameOverLoop': 'you-cant-run/gameOver', 'gameOverEnd': 'you-cant-run/gameOverEnd'}, ycr_event)
    events = events_file(mod, STORY + 'data/you-cant-run/events.json', YCR, names, ycr_event)
    for name in ('cameraSettings.json', 'lyrics.json'):
        copy(mod, STORY + 'data/you-cant-run/' + name, 'data/you-cant-run/' + name)
    stage_json(mod, STORY + 'stages/you-cant-run.json', 'you-cant-run', stageUI='normal')

    # personajes (bf es el general del mod: assets/shared)
    character(mod, 'assets/shared/characters/bf.json', names['bf'], 'assets/shared/images/characters/bfUnofficial',
              'you-cant-run/bf', names['bf'], 'assets/shared/images/icons/icon-bf')
    character(mod, STORY + 'characters/bfpixel.json', names['bfpixel'], STORY + 'images/characters/bfp',
              'you-cant-run/bf-pixel', names['bfpixel'], STORY + 'images/icons/icon-bfp')
    character(mod, STORY + 'characters/gf parada.json', names['gf parada'], STORY + 'images/characters/gf yrc', 'you-cant-run/gf', 'gf')
    character(mod, STORY + 'characters/gf pixel yrc.json', names['gf pixel yrc'], STORY + 'images/characters/gfp',
              'you-cant-run/gf-pixel', 'gf')
    character(mod, STORY + 'characters/sonic.exe 2.json', names['sonic.exe 2'], STORY + 'images/characters/atlasxeno',
              'you-cant-run/xeno', names['sonic.exe 2'], STORY + 'images/icons/XENO-P2')
    character(mod, STORY + 'characters/sonic.exe 2 p.json', names['sonic.exe 2 p'], STORY + 'images/characters/Sonic_EXE_Pixel',
              'you-cant-run/xeno-pixel', names['sonic.exe 2 p'], STORY + 'images/icons/XENO-P2P')
    character(mod, STORY + 'characters/sonic.exe 2-grito.json', names['sonic.exe 2-grito'], STORY + 'images/characters/grito',
              'you-cant-run/xeno-scream', names['sonic.exe 2'])
    character(mod, STORY + 'characters/bfexe-dead.json', names['bfexe-dead'], STORY + 'images/gameovers/tooslow/gameluisover',
              'you-cant-run/bf-dead', names['bf'])
    S.soften_glow('characters/you-cant-run/bf-dead')
    character(mod, STORY + 'characters/bf-dead-ycr.json', names['bf-dead-ycr'], STORY + 'images/gameovers/youcantrun/Bf-Pixel-Death',
              'you-cant-run/bf-dead-pixel', names['bfpixel'])
    # el icono que pone el escenario desde el paso 800 (XENO-P22)
    image(mod, STORY + 'images/icons/XENO-P22', 'icons/icon-you-cant-run-xeno-angry')

    for name in YCR_STAGE_IMAGES:
        image(mod, STORY + 'images/yrc/' + name, 'you-cant-run/stage/' + name)
    image(mod, 'contents/images/VG', 'sonic_exe/VG')
    image(mod, 'contents/images/hud/hud_general', 'sonic_exe/hud/hud_general')  # marco de la barra (customHealthBar.lua)
    for name in YCR_PIXEL_HUD:
        image(mod, STORY + 'images/pixelUI/' + name, 'you-cant-run/pixelHUD/' + name)
    for name in ('continue', 'star'):
        image(mod, STORY + 'images/gameovers/youcantrun/' + name, 'you-cant-run/gameover/' + name)
    # flechas: las del mod (sonic_exe/NOTE_assets, ya portadas) y su version pixel (pixelUI/noteSkins de STORY MODE), que
    # Psych busca como pixelUI/<skin> al pasar a la parte pixel
    image(mod, STORY + 'images/pixelUI/noteSkins/NOTE_assets', 'pixelUI/sonic_exe/NOTE_assets')
    image(mod, STORY + 'images/pixelUI/noteSkins/NOTE_assetsENDS', 'pixelUI/sonic_exe/NOTE_assetsENDS')
    image(mod, STORY + 'images/noteSkins/dani', 'you-cant-run/phantom')  # Phantom Note
    blood_splashes(mod)
    blood_splashes(mod, pixel=True)  # "Swap Pixel Combo"
    start_screen(mod, "you-can't-run", YCR)
    pause_minis(mod, YCR, ['you-cant-run', 'you-cant-run-2'])

    for name in ('ChromaticAbberation', 'glitchChromatic'):  # shaders.hx
        copy(mod, STORY + 'shaders/%s.frag' % name, 'shaders/you-cant-run-%s.frag' % name)
    for name in ('phantom', 'simplejumpsound'):
        copy(mod, STORY + 'sounds/%s.ogg' % name, 'sounds/you-cant-run/%s.ogg' % name)
    for name in ('gameOver', 'gameOverEnd'):
        copy(mod, STORY + 'music/%s.ogg' % name, 'music/you-cant-run/%s.ogg' % name)
    # video.lua: YRC antes de la cancion (la primera vez) y tripletrouble al acabar
    for name in ('YRC', 'tripletrouble'):
        S.write(os.path.join(S.ROOT, 'assets', 'videos', YCR, name + '.mp4'), mod.read(STORY + 'videos/%s.mp4' % name))
    S.port_audio(mod, 'STORY MODE', YCR, ['Inst.ogg', 'Voices.ogg'])
    S.port_week_and_lists([("You Can't Run", names['sonic.exe 2'], [36, 1, 116])], ['you-cant-run'],
                          [v for v in names.values()], 'fp_sonic_exe')
    print("you-cant-run: %d notas, %d eventos (events.json)" % (notes, events))


# ---------------------------------------------------------------- Fight or Flight (STARVED)
FOF = 'fight-or-flight'
FOF_CHARACTERS = {'bf-tails': 'fight-or-flight-tails', 'starved': 'fight-or-flight-starved'}
# fondo de stages/starved.hx: 'new bg/...' (con .xml los animados) y los animales, cada uno con su version oscura en dark/
FOF_BG = ['sky', 'bg', 'tv', 'floor', 'metal', 'tails', 'starv', 'light']
FOF_ANIMALS = ['bee', 'moto', 'sonic', 'shoe', 'picky', 'mrcrabs', 'pocky', 'ricky', 'cucky', 'flicky', 'fish']


def port_fight_or_flight(mod):
    names = FOF_CHARACTERS
    notes, events = chart(mod, STARVED + 'data/fight-or-flight/fight-or-flight.json', FOF, names, 'starved', 'sonic_exe/NOTE_assets', {
        # gameOver.hx: sin sonido de muerte (lo pone el escenario: '' no cabe en el chart), BF oculto (el mismo de la
        # cancion: asi no se carga otro) y dos videos
        'gameOverChar': names['bf-tails'], 'gameOverLoop': 'fight-or-flight/gameOver', 'gameOverEnd': 'fight-or-flight/gameOverEnd'})
    for name in ('cameraSettings.json',):
        copy(mod, STARVED + 'data/fight-or-flight/' + name, 'data/fight-or-flight/' + name)
    stage_json(mod, STARVED + 'stages/starved.json', 'starved', stageUI='normal')

    character(mod, STARVED + 'characters/bf-tails.json', names['bf-tails'], STARVED + 'images/characters/starved_tails',
              'fight-or-flight/tails', names['bf-tails'], STARVED + 'images/icons/icon-tailsstarved')
    character(mod, STARVED + 'characters/starved.json', names['starved'], STARVED + 'images/characters/starveddream',
              'fight-or-flight/starved', names['starved'], STARVED + 'images/icons/icon-starved')

    for name in FOF_BG:
        image(mod, STARVED + 'images/starved/new bg/' + name, 'fight-or-flight/stage/' + name)
    for name in FOF_ANIMALS:
        image(mod, STARVED + 'images/starved/' + name, 'fight-or-flight/stage/' + name)
        image(mod, STARVED + 'images/starved/dark/' + name, 'fight-or-flight/stage/dark/' + name)
    for name in ('vinevrom', 'fearbar', 'fearbarBG'):
        image(mod, STARVED + 'images/starved/' + name, 'fight-or-flight/' + name)
    image(mod, STARVED + 'images/hud/hud_fight-or-flight', 'fight-or-flight/hud')
    image(mod, 'contents/images/VG', 'sonic_exe/VG')
    blood_splashes(mod)
    start_screen(mod, 'fight-or-flight', FOF)
    pause_minis(mod, FOF, ['fight-or-flight', 'fight-or-flight-2'])
    for name in ('brightness', 'chromabber', 'wavyDistortion', 'followedglitch'):
        copy(mod, STARVED + 'shaders/%s.frag' % name, 'shaders/fight-or-flight-%s.frag' % name)
    for name in ('gameOver', 'gameOverEnd'):
        copy(mod, STARVED + 'music/%s.ogg' % name, 'music/fight-or-flight/%s.ogg' % name)
    # game over: death (no se puede reintentar hasta que acaba) y loop en bucle
    for name in ('death', 'loop'):
        S.write(os.path.join(S.ROOT, 'assets', 'videos', FOF, name + '.mp4'), mod.read(STARVED + 'videos/%s.mp4' % name))
    S.port_audio(mod, 'STARVED', FOF, ['Inst.ogg', 'Voices.ogg', 'Voices-Opponent.ogg'])
    S.port_week_and_lists([('Fight or Flight', names['starved'], [140, 20, 20])], ['starved'],
                          list(names.values()), 'fp_sonic_exe')
    print('fight-or-flight: %d notas, %d eventos' % (notes, events))


# ---------------------------------------------------------------- Fatality (FATAL)
FAT = 'fatality'
FAT_CHARACTERS = {
    'bf-fatal': 'fatality-bf',
    'bf-fatal-tiny': 'fatality-bf-tiny',
    'bf-fatal-dead': 'fatality-bf-dead',
    'fatal-sonic': 'fatality-fatal',
    'fatal-glitched': 'fatality-fatal-glitched',
    'true-fatal': 'fatality-true-fatal',
}
# fondo de stages/fatal.hx (fatality/new/...): los animados llevan .xml
FAT_STAGE_IMAGES = ['bgmask'] + ['launchbase/' + n for n in ('fondo1', 'agua1', 'montanas', 'agua2', 'pla', 'planta', 'piso')] + \
    ['domain/' + n for n in ('popupsbg', 'montanas', 'edificios', 'planta2', 'piso2', 'piso2fatal', 'Bot', 'tails',
                             'mecha-and-egg', 'knux')] + ['final/' + n for n in ('finaledificios', 'pops', 'bush', 'floor')]
# healthbar.lua y popups.lua (la barra de vida de arriba, la de corrupcion de abajo, las manos y las ventanas)
FAT_HEALTHBAR = ['bar', 'life', 'hand', 'icon_win', 'icon_lose', 'MButton', 'XButton', 'corruption_bar', 'corruption_fill']
FAT_BUTTONS = ['XButton', 'closeButton', 'closeDisabledButton', 'okButton', 'leavemeButton', 'yesButton', 'noButton']
# el escritorio de la version de movil (stages/fatal.hx, buildWallpaperDesktop)
FAT_DESKTOP = ['desktopIcons/%d' % i for i in range(1, 9)] + ['desktopIcons/mint', 'volume', 'network', 'printer', 'notifications']


def port_fatality(mod):
    names = FAT_CHARACTERS
    # sin cuenta atras en este juego: los intro*-fatal y pixelUI/one, two, go del mod no se usan
    notes, events = chart(mod, FATAL + 'data/fatality/fatality.json', FAT, names, 'fatal', 'fatality/NOTE_assets', {
        # gameOver.hx: bf-fatal-dead, su sonido y su musica (la frase de Fatal la pone el escenario)
        'gameOverChar': names['bf-fatal-dead'], 'gameOverSound': 'fatality/gameover',
        'gameOverLoop': 'fatality/gameOver', 'gameOverEnd': 'fatality/gameOverEnd'})
    copy(mod, FATAL + 'data/fatality/cameraSettings.json', 'data/fatality/cameraSettings.json')
    stage_json(mod, FATAL + 'stages/fatal.json', 'fatal')

    character(mod, FATAL + 'characters/bf-fatal.json', names['bf-fatal'], FATAL + 'images/characters/Bf-Fatality', 'fatality/bf', 'bf')
    character(mod, FATAL + 'characters/bf-fatal-tiny.json', names['bf-fatal-tiny'], FATAL + 'images/characters/bf-tiny',
              'fatality/bf-tiny', 'bf')
    character(mod, FATAL + 'characters/bf-fatal-dead.json', names['bf-fatal-dead'], FATAL + 'images/characters/Bf-Fatality',
              'fatality/bf', 'bf')
    character(mod, FATAL + 'characters/fatal-sonic.json', names['fatal-sonic'], FATAL + 'images/characters/Fatal-error',
              'fatality/fatal', names['fatal-sonic'], FATAL + 'images/icons/icon-fatal-sonic')
    character(mod, FATAL + 'characters/fatal-glitched.json', names['fatal-glitched'], FATAL + 'images/characters/Fatal-error-glitch',
              'fatality/fatal-glitched', names['fatal-sonic'])
    character(mod, FATAL + 'characters/true-fatal.json', names['true-fatal'], FATAL + 'images/characters/true-fatal',
              'fatality/true-fatal', names['true-fatal'], FATAL + 'images/icons/icon-true-fatal')

    for name in FAT_STAGE_IMAGES:
        image(mod, FATAL + 'images/fatality/new/' + name, 'fatality/stage/' + name)
    for name in FAT_HEALTHBAR:
        image(mod, FATAL + 'images/fatality/healthbar/' + name, 'fatality/healthbar/' + name)
    for i in range(1, 10):
        image(mod, FATAL + 'images/fatality/newPopups/popup-variant-%d' % i, 'fatality/popups/popup-variant-%d' % i)
    for name in FAT_BUTTONS:
        image(mod, FATAL + 'images/fatality/newPopups/buttons/' + name, 'fatality/popups/buttons/' + name)
    image(mod, FATAL + 'images/fatality/newPopups/fatal_mouse_cursor', 'fatality/popups/cursor')
    image(mod, FATAL + 'images/fatality/fatalscreen', 'fatality/fatalscreen')
    image(mod, FATAL + 'images/statix', 'fatality/statix')  # FatalityFlashin.lua
    for name in FAT_DESKTOP:
        image(mod, 'assets/exe/access/fatal/mobile/' + name, 'fatality/desktop/' + name)
    # flechas pixel del mod (NOTE_assets, distintas de las de STORY MODE) y las del rival (NOTEFATAL)
    for name in ('NOTE_assets', 'NOTE_assetsENDS', 'NOTEFATAL_assets', 'NOTEFATAL_assetsENDS'):
        image(mod, FATAL + 'images/pixelUI/noteSkins/' + name, 'pixelUI/fatality/' + name)
    blood_splashes(mod)
    blood_splashes(mod, pixel=True)  # "Swap Pixel Combo" en el segundo 0
    pause_minis(mod, FAT, ['fatality', 'fatality-3'])

    for name in ('fatalrain', 'fatal', 'pseudo', 'smear', 'decimate'):  # rgbcurves: su evento no sale en el chart
        copy(mod, FATAL + 'shaders/%s.frag' % name, 'shaders/fatality-%s.frag' % name)
    for name in ['gameover', 'simplejumpsound', 'tumbalacasamami'] + ['deadlines/%d' % i for i in range(1, 10)]:
        copy(mod, FATAL + 'sounds/%s.ogg' % name, 'sounds/fatality/%s.ogg' % name)
    for name in ('gameOver', 'gameOverEnd'):
        copy(mod, FATAL + 'music/%s.ogg' % name, 'music/fatality/%s.ogg' % name)
    # fondo del escritorio (en bucle y sin sonido) y la letra de sus carpetas y su reloj
    S.write(os.path.join(S.ROOT, 'assets', 'videos', FAT, 'wallpaper.mp4'), mod.read('assets/exe/access/fatal/mobile/bakamitai.mp4'))
    # la fuente va embebida como clase de fuente (no como recurso de archivo): se lee la copia suelta del mod. Es una
    # fuente variable (la unica del juego) y el texto de lime no usa sus ejes: se guarda su instancia fija Regular
    from fontTools.ttLib import TTFont
    from fontTools.varLib import instancer
    font = TTFont(os.path.join(mod.root, 'assets', 'fonts', 'UbuntuSans.ttf'))
    axes = {axis.axisTag: axis.defaultValue for axis in font['fvar'].axes}
    static = instancer.instantiateVariableFont(font, axes)
    out = io.BytesIO()
    static.save(out)
    S.write(os.path.join(S.ROOT, 'assets', 'fonts', 'fatality-ubuntusans.ttf'), out.getvalue())
    S.port_audio(mod, 'FATAL', FAT, ['Inst.ogg', 'Voices.ogg', 'Voices-Opponent.ogg'])
    # el Inst tal cual cuelga el juego (acceso invalido dentro de lime.ndll al decodificarlo, 15/12/2026); rehecho el
    # contenedor con el ffmpeg de Krita (-c:a copy: mismo audio, sin recodificar) se carga bien
    remux_ogg(os.path.join(S.SONGS, FAT), ['Inst.ogg', 'Voices.ogg', 'Voices-Opponent.ogg'])
    S.port_week_and_lists([('Fatality', names['fatal-sonic'], [255, 35, 15])], ['fatal'], list(names.values()), 'fp_sonic_exe')
    print('fatality: %d notas, %d eventos' % (notes, events))


# ---------------------------------------------------------------- Triple Trouble (STORY MODE)
TT = 'triple-trouble'
TT_CHARACTERS = {  # personaje del mod -> aqui (bf y bfexe-dead son los de You Can't Run)
    'bf': 'you-cant-run-bf',
    'tails': 'triple-trouble-tails',
    'BEAST': 'triple-trouble-xeno',
    'BEAST-RIGHT': 'triple-trouble-xeno-right',
    'knux': 'triple-trouble-knux',
    'eggman': 'triple-trouble-eggman',
    'bf-perspective': 'triple-trouble-bf-perspective',
    'bfexe-dead': 'you-cant-run-bf-dead',
    'bftails-dead': 'triple-trouble-bf-dead-tails',
    'bfknux-dead': 'triple-trouble-bf-dead-knux',
    'bfegg-dead': 'triple-trouble-bf-dead-egg',
}
# fondo de stages/triple-trouble.hx (tt/...): cada fase en su carpeta; las de fuego (fire/) son la version quemada
TT_STAGE = {
    'bgn': ['bg', 'trees4', 'trees3', 'trees2', 'trees1', 'floor', 'foreground', 'glow'],
    'bgn/fire': ['bg', 'trees4', 'trees3', 'trees2', 'trees1', 'floor', 'foreground', 'FIRE 2', 'fire'],
    'bgx': ['bg', 'trees4', 'trees3', 'trees2', 'trees1', 'crystals', 'floor', 'foreground2', 'foreground', 'NewTitleMenuBG'],
    'bgx/fire': ['bg', 'trees4', 'trees3', 'trees2', 'trees1', 'crystals', 'floor', 'foreground2', 'foreground', 'FIRE 2', 'FIRE'],
    'tails': ['bg5', 'bg4', 'bg3', 'bg2', 'bg1', 'floor'],
    'knux': ['bg', 'platform3', 'fog2', 'platform2', 'platform', 'fog', 'floor'],
    'egg': ['sky', 'bg1', 'bg2', 'bg3', 'floor', 'overlay'],
}
TT_MINIS = ['triple-trouble'] + ['triple-trouble-%d' % i for i in range(2, 8)]


def port_triple_trouble(mod):
    names = TT_CHARACTERS
    notes, _ = chart(mod, STORY + 'data/triple-trouble/triple-trouble.json', TT, names, 'triple-trouble', 'sonic_exe/NOTE_assets', {
        # gameOver.hx: el BF de cada fase (lo cambia el escenario), su musica (Xeno) y su sonido
        'gameOverChar': names['bftails-dead'], 'gameOverSound': 'triple-trouble/dead',
        'gameOverLoop': 'triple-trouble/gameOverXeno', 'gameOverEnd': 'triple-trouble/gameOverEndXeno'})
    copy(mod, STORY + 'data/triple-trouble/cameraSettings.json', 'data/triple-trouble/cameraSettings.json')
    stage_json(mod, STORY + 'stages/triple-trouble.json', 'triple-trouble', stageUI='normal')

    # personajes (bf y su muerte normal ya estan con You Can't Run; aqui se vuelven a escribir igual)
    character(mod, 'assets/shared/characters/bf.json', names['bf'], 'assets/shared/images/characters/bfUnofficial',
              'you-cant-run/bf', names['bf'], 'assets/shared/images/icons/icon-bf')
    character(mod, STORY + 'characters/tails.json', names['tails'], STORY + 'images/characters/TalesDead',
              'triple-trouble/tails', names['tails'], STORY + 'images/icons/tails')
    character(mod, STORY + 'characters/BEAST.json', names['BEAST'], STORY + 'images/characters/xenott',
              'triple-trouble/xeno', names['BEAST'], STORY + 'images/icons/XENO-P3')
    character(mod, STORY + 'characters/BEAST-RIGHT.json', names['BEAST-RIGHT'], STORY + 'images/characters/xenott',
              'triple-trouble/xeno', names['BEAST'], mirrored=True)
    character(mod, STORY + 'characters/knux.json', names['knux'], STORY + 'images/characters/knux',
              'triple-trouble/knux', names['knux'], STORY + 'images/icons/knux')
    character(mod, STORY + 'characters/eggman.json', names['eggman'], STORY + 'images/characters/eggman',
              'triple-trouble/eggman', names['eggman'], STORY + 'images/icons/eggman')
    character(mod, STORY + 'characters/bf-perspective.json', names['bf-perspective'], STORY + 'images/characters/bf perpectiva',
              'triple-trouble/bf-perspective', names['bf-perspective'], STORY + 'images/icons/icon-bfperpective')
    character(mod, STORY + 'characters/bfexe-dead.json', names['bfexe-dead'], STORY + 'images/gameovers/tooslow/gameluisover',
              'you-cant-run/bf-dead', names['bf'])
    S.soften_glow('characters/you-cant-run/bf-dead')
    for old, folder in (('bftails-dead', 'overTails'), ('bfknux-dead', 'overKnux'), ('bfegg-dead', 'overEgg')):
        character(mod, STORY + 'characters/%s.json' % old, names[old], STORY + 'images/gameovers/tripletrouble/' + folder,
                  'triple-trouble/' + old, names['bf'])
        S.soften_glow('characters/triple-trouble/' + old)

    for folder, files in TT_STAGE.items():
        for name in files:
            image(mod, STORY + 'images/tt/%s/%s' % (folder, name), 'triple-trouble/stage/%s/%s' % (folder, name))
    for i in range(1, 7):
        image(mod, STORY + 'images/tt/particles/dust%d' % i, 'triple-trouble/particles/dust%d' % i)
    for name in ('Tails', 'Knuckles', 'Eggman'):
        image(mod, STORY + 'images/tt/jump/' + name, 'triple-trouble/jump/' + name)
    for name in ('Phase3Static', 'Counter', 'heatwave'):
        image(mod, STORY + 'images/tt/' + name, 'triple-trouble/' + name)
    image(mod, STORY + 'images/overlay/fog', 'triple-trouble/fog')
    image(mod, STORY + 'images/slow/hitStatic', 'triple-trouble/hitStatic')  # Static Note fallada sin anillos
    image(mod, STORY + 'images/noteSkins/ring', 'triple-trouble/ring')  # Ring Note y su flecha
    image(mod, STORY + 'images/noteSkins/static nouts', 'triple-trouble/static')  # Static Note
    image(mod, STORY + 'images/noteSkins/dani', 'you-cant-run/phantom')  # Phantom Note
    image(mod, 'contents/images/VG', 'sonic_exe/VG')
    image(mod, 'contents/images/hud/hud_general', 'sonic_exe/hud/hud_general')
    blood_splashes(mod)
    start_screen(mod, 'triple-trouble', TT)
    pause_minis(mod, TT, TT_MINIS)

    for name in ('HeatwaveShader', 'chromabber', 'glitchChromatic', 'wavyDistortion'):  # shaders.lua y el escenario
        copy(mod, STORY + 'shaders/%s.frag' % name, 'shaders/triple-trouble-%s.frag' % name)
    for name in ('Ringer', 'hitStatic1', 'TailsScream', 'KnucklesScream', 'EggmanScream', 'dead'):
        copy(mod, STORY + 'sounds/%s.ogg' % name, 'sounds/triple-trouble/%s.ogg' % name)
    copy(mod, STORY + 'sounds/phantom.ogg', 'sounds/you-cant-run/phantom.ogg')
    for line in ('1', '2', '3', 't', 'k', 'e'):
        copy(mod, STORY + 'sounds/voicelines/ttxeno-%s.ogg' % line, 'sounds/triple-trouble/voicelines/ttxeno-%s.ogg' % line)
    for name in ('gameOverXeno', 'gameOverEndXeno'):
        copy(mod, STORY + 'music/%s.ogg' % name, 'music/triple-trouble/%s.ogg' % name)
    with open(os.path.join(mod.root, 'contents', 'STORY MODE', 'fonts', 'EurostileTBla.ttf'), 'rb') as f:  # fuera del exe
        S.write(os.path.join(S.ROOT, 'assets', 'fonts', 'EurostileTBla.ttf'), f.read())
    S.port_audio(mod, 'STORY MODE', TT, ['Inst.ogg', 'Voices.ogg', 'Voices-Opponent.ogg'])
    S.port_week_and_lists([('Triple Trouble', names['BEAST'], [125, 20, 145])], ['triple-trouble'],
                          [v for v in names.values()], 'fp_sonic_exe')
    print("triple-trouble: %d notas" % notes)


# ---------------------------------------------------------------- video de 1080p a 720p (como ghost_train.py)
def video_720(mod, src_id, dst):
    """Un video del mod a 1280x720 sin audio (H.264 de OpenH264, el del ffmpeg de Krita); se usa como cobertura."""
    import subprocess
    import tempfile
    src = os.path.join(tempfile.gettempdir(), 'sonic_exe_video_src.mp4')
    with open(src, 'wb') as f:
        f.write(mod.read(src_id))
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    r = subprocess.run([FFMPEG, '-hide_banner', '-loglevel', 'error', '-y', '-i', src, '-vf', 'scale=1280:720:flags=lanczos',
                        '-c:v', 'libopenh264', '-profile:v', 'high', '-rc_mode', 'bitrate', '-b:v', '2500k', '-maxrate', '4M',
                        '-g', '48', '-an', '-movflags', '+faststart', dst], capture_output=True, text=True)
    os.remove(src)
    if r.returncode != 0:
        raise SystemExit('ffmpeg no pudo recodificar el video: ' + r.stderr)
    print('  video %s: %.1f MB' % (os.path.basename(dst), os.path.getsize(dst) / 1e6))
    S.copied.append(dst)


# ---------------------------------------------------------------- Godspeed (EXE)
GOD = 'godspeed'
GOD_CHARACTERS = {'bfgf': 'godspeed-bf', 'GOD': 'godspeed-god'}
# fondo de stages/god.lua (images/god/...): los animados llevan .xml
GOD_STAGE = ['son', 'mount1', 'mount2', 'grad', '1', 'floor', 'FIRE 2', 'totems/totem1-2', 'totems/totem2-2']


def port_godspeed(mod):
    names = GOD_CHARACTERS
    notes, events = chart(mod, EXE + 'data/godspeed/godspeed.json', GOD, names, 'god', 'sonic_exe/NOTE_assets')
    for name in ('cameraSettings.json', 'lyrics.json'):
        copy(mod, STORY + 'data/you-cant-run/' + name, 'data/you-cant-run/' + name)
    stage_json(mod, STORY + 'stages/you-cant-run.json', 'you-cant-run', stageUI='normal')

    # personajes (bf es el general del mod: assets/shared)
    character(mod, 'assets/shared/characters/bf.json', names['bf'], 'assets/shared/images/characters/bfUnofficial',
              'you-cant-run/bf', names['bf'], 'assets/shared/images/icons/icon-bf')
    character(mod, STORY + 'characters/bfpixel.json', names['bfpixel'], STORY + 'images/characters/bfp',
              'you-cant-run/bf-pixel', names['bfpixel'], STORY + 'images/icons/icon-bfp')
    character(mod, STORY + 'characters/gf parada.json', names['gf parada'], STORY + 'images/characters/gf yrc', 'you-cant-run/gf', 'gf')
    character(mod, STORY + 'characters/gf pixel yrc.json', names['gf pixel yrc'], STORY + 'images/characters/gfp',
              'you-cant-run/gf-pixel', 'gf')
    character(mod, STORY + 'characters/sonic.exe 2.json', names['sonic.exe 2'], STORY + 'images/characters/atlasxeno',
              'you-cant-run/xeno', names['sonic.exe 2'], STORY + 'images/icons/XENO-P2')
    character(mod, STORY + 'characters/sonic.exe 2 p.json', names['sonic.exe 2 p'], STORY + 'images/characters/Sonic_EXE_Pixel',
              'you-cant-run/xeno-pixel', names['sonic.exe 2 p'], STORY + 'images/icons/XENO-P2P')
    character(mod, STORY + 'characters/sonic.exe 2-grito.json', names['sonic.exe 2-grito'], STORY + 'images/characters/grito',
              'you-cant-run/xeno-scream', names['sonic.exe 2'])
    character(mod, STORY + 'characters/bfexe-dead.json', names['bfexe-dead'], STORY + 'images/gameovers/tooslow/gameluisover',
              'you-cant-run/bf-dead', names['bf'])
    S.soften_glow('characters/you-cant-run/bf-dead')
    character(mod, STORY + 'characters/bf-dead-ycr.json', names['bf-dead-ycr'], STORY + 'images/gameovers/youcantrun/Bf-Pixel-Death',
              'you-cant-run/bf-dead-pixel', names['bfpixel'])
    # el icono que pone el escenario desde el paso 800 (XENO-P22)
    image(mod, STORY + 'images/icons/XENO-P22', 'icons/icon-you-cant-run-xeno-angry')

    for name in YCR_STAGE_IMAGES:
        image(mod, STORY + 'images/yrc/' + name, 'you-cant-run/stage/' + name)
    image(mod, 'contents/images/VG', 'sonic_exe/VG')
    image(mod, 'contents/images/hud/hud_general', 'sonic_exe/hud/hud_general')  # marco de la barra (customHealthBar.lua)
    for name in YCR_PIXEL_HUD:
        image(mod, STORY + 'images/pixelUI/' + name, 'you-cant-run/pixelHUD/' + name)
    for name in ('continue', 'star'):
        image(mod, STORY + 'images/gameovers/youcantrun/' + name, 'you-cant-run/gameover/' + name)
    # flechas: las del mod (sonic_exe/NOTE_assets, ya portadas) y su version pixel (pixelUI/noteSkins de STORY MODE), que
    # Psych busca como pixelUI/<skin> al pasar a la parte pixel
    image(mod, STORY + 'images/pixelUI/noteSkins/NOTE_assets', 'pixelUI/sonic_exe/NOTE_assets')
    image(mod, STORY + 'images/pixelUI/noteSkins/NOTE_assetsENDS', 'pixelUI/sonic_exe/NOTE_assetsENDS')
    image(mod, STORY + 'images/noteSkins/dani', 'you-cant-run/phantom')  # Phantom Note
    blood_splashes(mod)
    blood_splashes(mod, pixel=True)  # "Swap Pixel Combo"
    start_screen(mod, "you-can't-run", YCR)
    pause_minis(mod, YCR, ['you-cant-run', 'you-cant-run-2'])

    for name in ('ChromaticAbberation', 'glitchChromatic'):  # shaders.hx
        copy(mod, STORY + 'shaders/%s.frag' % name, 'shaders/you-cant-run-%s.frag' % name)
    for name in ('phantom', 'simplejumpsound'):
        copy(mod, STORY + 'sounds/%s.ogg' % name, 'sounds/you-cant-run/%s.ogg' % name)
    for name in ('gameOver', 'gameOverEnd'):
        copy(mod, STORY + 'music/%s.ogg' % name, 'music/you-cant-run/%s.ogg' % name)
    # video.lua: YRC antes de la cancion (la primera vez) y tripletrouble al acabar
    for name in ('YRC', 'tripletrouble'):
        S.write(os.path.join(S.ROOT, 'assets', 'videos', YCR, name + '.mp4'), mod.read(STORY + 'videos/%s.mp4' % name))
    S.port_audio(mod, 'STORY MODE', YCR, ['Inst.ogg', 'Voices.ogg'])
    S.port_week_and_lists([("You Can't Run", names['sonic.exe 2'], [36, 1, 116])], ['you-cant-run'],
                          [v for v in names.values()], 'fp_sonic_exe')
    print("you-cant-run: %d notas, %d eventos (events.json)" % (notes, events))


# ---------------------------------------------------------------- Fight or Flight (STARVED)
FOF = 'fight-or-flight'
FOF_CHARACTERS = {'bf-tails': 'fight-or-flight-tails', 'starved': 'fight-or-flight-starved'}
# fondo de stages/starved.hx: 'new bg/...' (con .xml los animados) y los animales, cada uno con su version oscura en dark/
FOF_BG = ['sky', 'bg', 'tv', 'floor', 'metal', 'tails', 'starv', 'light']
FOF_ANIMALS = ['bee', 'moto', 'sonic', 'shoe', 'picky', 'mrcrabs', 'pocky', 'ricky', 'cucky', 'flicky', 'fish']


def port_fight_or_flight(mod):
    names = FOF_CHARACTERS
    notes, events = chart(mod, STARVED + 'data/fight-or-flight/fight-or-flight.json', FOF, names, 'starved', 'sonic_exe/NOTE_assets', {
        # gameOver.hx: sin sonido de muerte (lo pone el escenario: '' no cabe en el chart), BF oculto (el mismo de la
        # cancion: asi no se carga otro) y dos videos
        'gameOverChar': names['bf-tails'], 'gameOverLoop': 'fight-or-flight/gameOver', 'gameOverEnd': 'fight-or-flight/gameOverEnd'})
    for name in ('cameraSettings.json',):
        copy(mod, STARVED + 'data/fight-or-flight/' + name, 'data/fight-or-flight/' + name)
    stage_json(mod, STARVED + 'stages/starved.json', 'starved', stageUI='normal')

    character(mod, STARVED + 'characters/bf-tails.json', names['bf-tails'], STARVED + 'images/characters/starved_tails',
              'fight-or-flight/tails', names['bf-tails'], STARVED + 'images/icons/icon-tailsstarved')
    character(mod, STARVED + 'characters/starved.json', names['starved'], STARVED + 'images/characters/starveddream',
              'fight-or-flight/starved', names['starved'], STARVED + 'images/icons/icon-starved')

    for name in FOF_BG:
        image(mod, STARVED + 'images/starved/new bg/' + name, 'fight-or-flight/stage/' + name)
    for name in FOF_ANIMALS:
        image(mod, STARVED + 'images/starved/' + name, 'fight-or-flight/stage/' + name)
        image(mod, STARVED + 'images/starved/dark/' + name, 'fight-or-flight/stage/dark/' + name)
    for name in ('vinevrom', 'fearbar', 'fearbarBG'):
        image(mod, STARVED + 'images/starved/' + name, 'fight-or-flight/' + name)
    image(mod, STARVED + 'images/hud/hud_fight-or-flight', 'fight-or-flight/hud')
    image(mod, 'contents/images/VG', 'sonic_exe/VG')
    blood_splashes(mod)
    start_screen(mod, 'fight-or-flight', FOF)
    pause_minis(mod, FOF, ['fight-or-flight', 'fight-or-flight-2'])
    for name in ('brightness', 'chromabber', 'wavyDistortion', 'followedglitch'):
        copy(mod, STARVED + 'shaders/%s.frag' % name, 'shaders/fight-or-flight-%s.frag' % name)
    for name in ('gameOver', 'gameOverEnd'):
        copy(mod, STARVED + 'music/%s.ogg' % name, 'music/fight-or-flight/%s.ogg' % name)
    # game over: death (no se puede reintentar hasta que acaba) y loop en bucle
    for name in ('death', 'loop', 'intro'):
        S.write(os.path.join(S.ROOT, 'assets', 'videos', FOF, name + '.mp4'), mod.read(STARVED + 'videos/%s.mp4' % name))
    S.port_audio(mod, 'STARVED', FOF, ['Inst.ogg', 'Voices.ogg', 'Voices-Opponent.ogg'])
    S.port_week_and_lists([('Fight or Flight', names['starved'], [140, 20, 20])], ['starved'],
                          list(names.values()), 'fp_sonic_exe')
    print('fight-or-flight: %d notas, %d eventos' % (notes, events))


# ---------------------------------------------------------------- Fatality (FATAL)
FAT = 'fatality'
FAT_CHARACTERS = {
    'bf-fatal': 'fatality-bf',
    'bf-fatal-tiny': 'fatality-bf-tiny',
    'bf-fatal-dead': 'fatality-bf-dead',
    'fatal-sonic': 'fatality-fatal',
    'fatal-glitched': 'fatality-fatal-glitched',
    'true-fatal': 'fatality-true-fatal',
}
# fondo de stages/fatal.hx (fatality/new/...): los animados llevan .xml
FAT_STAGE_IMAGES = ['bgmask'] + ['launchbase/' + n for n in ('fondo1', 'agua1', 'montanas', 'agua2', 'pla', 'planta', 'piso')] + \
    ['domain/' + n for n in ('popupsbg', 'montanas', 'edificios', 'planta2', 'piso2', 'piso2fatal', 'Bot', 'tails',
                             'mecha-and-egg', 'knux')] + ['final/' + n for n in ('finaledificios', 'pops', 'bush', 'floor')]
# healthbar.lua y popups.lua (la barra de vida de arriba, la de corrupcion de abajo, las manos y las ventanas)
FAT_HEALTHBAR = ['bar', 'life', 'hand', 'icon_win', 'icon_lose', 'MButton', 'XButton', 'corruption_bar', 'corruption_fill']
FAT_BUTTONS = ['XButton', 'closeButton', 'closeDisabledButton', 'okButton', 'leavemeButton', 'yesButton', 'noButton']
# el escritorio de la version de movil (stages/fatal.hx, buildWallpaperDesktop)
FAT_DESKTOP = ['desktopIcons/%d' % i for i in range(1, 9)] + ['desktopIcons/mint', 'volume', 'network', 'printer', 'notifications']


def port_fatality(mod):
    names = FAT_CHARACTERS
    # sin cuenta atras en este juego: los intro*-fatal y pixelUI/one, two, go del mod no se usan
    notes, events = chart(mod, FATAL + 'data/fatality/fatality.json', FAT, names, 'fatal', 'fatality/NOTE_assets', {
        # gameOver.hx: bf-fatal-dead, su sonido y su musica (la frase de Fatal la pone el escenario)
        'gameOverChar': names['bf-fatal-dead'], 'gameOverSound': 'fatality/gameover',
        'gameOverLoop': 'fatality/gameOver', 'gameOverEnd': 'fatality/gameOverEnd'})
    copy(mod, FATAL + 'data/fatality/cameraSettings.json', 'data/fatality/cameraSettings.json')
    stage_json(mod, FATAL + 'stages/fatal.json', 'fatal')

    character(mod, FATAL + 'characters/bf-fatal.json', names['bf-fatal'], FATAL + 'images/characters/Bf-Fatality', 'fatality/bf', 'bf')
    character(mod, FATAL + 'characters/bf-fatal-tiny.json', names['bf-fatal-tiny'], FATAL + 'images/characters/bf-tiny',
              'fatality/bf-tiny', 'bf')
    character(mod, FATAL + 'characters/bf-fatal-dead.json', names['bf-fatal-dead'], FATAL + 'images/characters/Bf-Fatality',
              'fatality/bf', 'bf')
    character(mod, FATAL + 'characters/fatal-sonic.json', names['fatal-sonic'], FATAL + 'images/characters/Fatal-error',
              'fatality/fatal', names['fatal-sonic'], FATAL + 'images/icons/icon-fatal-sonic')
    character(mod, FATAL + 'characters/fatal-glitched.json', names['fatal-glitched'], FATAL + 'images/characters/Fatal-error-glitch',
              'fatality/fatal-glitched', names['fatal-sonic'])
    character(mod, FATAL + 'characters/true-fatal.json', names['true-fatal'], FATAL + 'images/characters/true-fatal',
              'fatality/true-fatal', names['true-fatal'], FATAL + 'images/icons/icon-true-fatal')

    for name in FAT_STAGE_IMAGES:
        image(mod, FATAL + 'images/fatality/new/' + name, 'fatality/stage/' + name)
    for name in FAT_HEALTHBAR:
        image(mod, FATAL + 'images/fatality/healthbar/' + name, 'fatality/healthbar/' + name)
    for i in range(1, 10):
        image(mod, FATAL + 'images/fatality/newPopups/popup-variant-%d' % i, 'fatality/popups/popup-variant-%d' % i)
    for name in FAT_BUTTONS:
        image(mod, FATAL + 'images/fatality/newPopups/buttons/' + name, 'fatality/popups/buttons/' + name)
    image(mod, FATAL + 'images/fatality/newPopups/fatal_mouse_cursor', 'fatality/popups/cursor')
    image(mod, FATAL + 'images/fatality/fatalscreen', 'fatality/fatalscreen')
    image(mod, FATAL + 'images/statix', 'fatality/statix')  # FatalityFlashin.lua
    for name in FAT_DESKTOP:
        image(mod, 'assets/exe/access/fatal/mobile/' + name, 'fatality/desktop/' + name)
    # flechas pixel del mod (NOTE_assets, distintas de las de STORY MODE) y las del rival (NOTEFATAL)
    for name in ('NOTE_assets', 'NOTE_assetsENDS', 'NOTEFATAL_assets', 'NOTEFATAL_assetsENDS'):
        image(mod, FATAL + 'images/pixelUI/noteSkins/' + name, 'pixelUI/fatality/' + name)
    blood_splashes(mod)
    blood_splashes(mod, pixel=True)  # "Swap Pixel Combo" en el segundo 0
    pause_minis(mod, FAT, ['fatality', 'fatality-3'])

    for name in ('fatalrain', 'fatal', 'pseudo', 'smear', 'decimate'):  # rgbcurves: su evento no sale en el chart
        copy(mod, FATAL + 'shaders/%s.frag' % name, 'shaders/fatality-%s.frag' % name)
    for name in ['gameover', 'simplejumpsound', 'tumbalacasamami'] + ['deadlines/%d' % i for i in range(1, 10)]:
        copy(mod, FATAL + 'sounds/%s.ogg' % name, 'sounds/fatality/%s.ogg' % name)
    for name in ('gameOver', 'gameOverEnd'):
        copy(mod, FATAL + 'music/%s.ogg' % name, 'music/fatality/%s.ogg' % name)
    # fondo del escritorio (en bucle y sin sonido) y la letra de sus carpetas y su reloj
    S.write(os.path.join(S.ROOT, 'assets', 'videos', FAT, 'wallpaper.mp4'), mod.read('assets/exe/access/fatal/mobile/bakamitai.mp4'))
    # la fuente va embebida como clase de fuente (no como recurso de archivo): se lee la copia suelta del mod. Es una
    # fuente variable (la unica del juego) y el texto de lime no usa sus ejes: se guarda su instancia fija Regular
    from fontTools.ttLib import TTFont
    from fontTools.varLib import instancer
    font = TTFont(os.path.join(mod.root, 'assets', 'fonts', 'UbuntuSans.ttf'))
    axes = {axis.axisTag: axis.defaultValue for axis in font['fvar'].axes}
    static = instancer.instantiateVariableFont(font, axes)
    out = io.BytesIO()
    static.save(out)
    S.write(os.path.join(S.ROOT, 'assets', 'fonts', 'fatality-ubuntusans.ttf'), out.getvalue())
    S.port_audio(mod, 'FATAL', FAT, ['Inst.ogg', 'Voices.ogg', 'Voices-Opponent.ogg'])
    # el Inst tal cual cuelga el juego (acceso invalido dentro de lime.ndll al decodificarlo, 15/12/2026); rehecho el
    # contenedor con el ffmpeg de Krita (-c:a copy: mismo audio, sin recodificar) se carga bien
    remux_ogg(os.path.join(S.SONGS, FAT), ['Inst.ogg', 'Voices.ogg', 'Voices-Opponent.ogg'])
    S.port_week_and_lists([('Fatality', names['fatal-sonic'], [255, 35, 15])], ['fatal'], list(names.values()), 'fp_sonic_exe')
    print('fatality: %d notas, %d eventos' % (notes, events))


# ---------------------------------------------------------------- Triple Trouble (STORY MODE)
TT = 'triple-trouble'
TT_CHARACTERS = {  # personaje del mod -> aqui (bf y bfexe-dead son los de You Can't Run)
    'bf': 'you-cant-run-bf',
    'tails': 'triple-trouble-tails',
    'BEAST': 'triple-trouble-xeno',
    'BEAST-RIGHT': 'triple-trouble-xeno-right',
    'knux': 'triple-trouble-knux',
    'eggman': 'triple-trouble-eggman',
    'bf-perspective': 'triple-trouble-bf-perspective',
    'bfexe-dead': 'you-cant-run-bf-dead',
    'bftails-dead': 'triple-trouble-bf-dead-tails',
    'bfknux-dead': 'triple-trouble-bf-dead-knux',
    'bfegg-dead': 'triple-trouble-bf-dead-egg',
}
# fondo de stages/triple-trouble.hx (tt/...): cada fase en su carpeta; las de fuego (fire/) son la version quemada
TT_STAGE = {
    'bgn': ['bg', 'trees4', 'trees3', 'trees2', 'trees1', 'floor', 'foreground', 'glow'],
    'bgn/fire': ['bg', 'trees4', 'trees3', 'trees2', 'trees1', 'floor', 'foreground', 'FIRE 2', 'fire'],
    'bgx': ['bg', 'trees4', 'trees3', 'trees2', 'trees1', 'crystals', 'floor', 'foreground2', 'foreground', 'NewTitleMenuBG'],
    'bgx/fire': ['bg', 'trees4', 'trees3', 'trees2', 'trees1', 'crystals', 'floor', 'foreground2', 'foreground', 'FIRE 2', 'FIRE'],
    'tails': ['bg5', 'bg4', 'bg3', 'bg2', 'bg1', 'floor'],
    'knux': ['bg', 'platform3', 'fog2', 'platform2', 'platform', 'fog', 'floor'],
    'egg': ['sky', 'bg1', 'bg2', 'bg3', 'floor', 'overlay'],
}
TT_MINIS = ['triple-trouble'] + ['triple-trouble-%d' % i for i in range(2, 8)]


def port_triple_trouble(mod):
    names = TT_CHARACTERS
    notes, _ = chart(mod, STORY + 'data/triple-trouble/triple-trouble.json', TT, names, 'triple-trouble', 'sonic_exe/NOTE_assets', {
        # gameOver.hx: el BF de cada fase (lo cambia el escenario), su musica (Xeno) y su sonido
        'gameOverChar': names['bftails-dead'], 'gameOverSound': 'triple-trouble/dead',
        'gameOverLoop': 'triple-trouble/gameOverXeno', 'gameOverEnd': 'triple-trouble/gameOverEndXeno'})
    copy(mod, STORY + 'data/triple-trouble/cameraSettings.json', 'data/triple-trouble/cameraSettings.json')
    stage_json(mod, STORY + 'stages/triple-trouble.json', 'triple-trouble', stageUI='normal')

    # personajes (bf y su muerte normal ya estan con You Can't Run; aqui se vuelven a escribir igual)
    character(mod, 'assets/shared/characters/bf.json', names['bf'], 'assets/shared/images/characters/bfUnofficial',
              'you-cant-run/bf', names['bf'], 'assets/shared/images/icons/icon-bf')
    character(mod, STORY + 'characters/tails.json', names['tails'], STORY + 'images/characters/TalesDead',
              'triple-trouble/tails', names['tails'], STORY + 'images/icons/tails')
    character(mod, STORY + 'characters/BEAST.json', names['BEAST'], STORY + 'images/characters/xenott',
              'triple-trouble/xeno', names['BEAST'], STORY + 'images/icons/XENO-P3')
    character(mod, STORY + 'characters/BEAST-RIGHT.json', names['BEAST-RIGHT'], STORY + 'images/characters/xenott',
              'triple-trouble/xeno', names['BEAST'], mirrored=True)
    character(mod, STORY + 'characters/knux.json', names['knux'], STORY + 'images/characters/knux',
              'triple-trouble/knux', names['knux'], STORY + 'images/icons/knux')
    character(mod, STORY + 'characters/eggman.json', names['eggman'], STORY + 'images/characters/eggman',
              'triple-trouble/eggman', names['eggman'], STORY + 'images/icons/eggman')
    character(mod, STORY + 'characters/bf-perspective.json', names['bf-perspective'], STORY + 'images/characters/bf perpectiva',
              'triple-trouble/bf-perspective', names['bf-perspective'], STORY + 'images/icons/icon-bfperpective')
    character(mod, STORY + 'characters/bfexe-dead.json', names['bfexe-dead'], STORY + 'images/gameovers/tooslow/gameluisover',
              'you-cant-run/bf-dead', names['bf'])
    S.soften_glow('characters/you-cant-run/bf-dead')
    for old, folder in (('bftails-dead', 'overTails'), ('bfknux-dead', 'overKnux'), ('bfegg-dead', 'overEgg')):
        character(mod, STORY + 'characters/%s.json' % old, names[old], STORY + 'images/gameovers/tripletrouble/' + folder,
                  'triple-trouble/' + old, names['bf'])
        S.soften_glow('characters/triple-trouble/' + old)

    for folder, files in TT_STAGE.items():
        for name in files:
            image(mod, STORY + 'images/tt/%s/%s' % (folder, name), 'triple-trouble/stage/%s/%s' % (folder, name))
    for i in range(1, 7):
        image(mod, STORY + 'images/tt/particles/dust%d' % i, 'triple-trouble/particles/dust%d' % i)
    for name in ('Tails', 'Knuckles', 'Eggman'):
        image(mod, STORY + 'images/tt/jump/' + name, 'triple-trouble/jump/' + name)
    for name in ('Phase3Static', 'Counter', 'heatwave'):
        image(mod, STORY + 'images/tt/' + name, 'triple-trouble/' + name)
    image(mod, STORY + 'images/overlay/fog', 'triple-trouble/fog')
    image(mod, STORY + 'images/slow/hitStatic', 'triple-trouble/hitStatic')  # Static Note fallada sin anillos
    image(mod, STORY + 'images/noteSkins/ring', 'triple-trouble/ring')  # Ring Note y su flecha
    image(mod, STORY + 'images/noteSkins/static nouts', 'triple-trouble/static')  # Static Note
    image(mod, STORY + 'images/noteSkins/dani', 'you-cant-run/phantom')  # Phantom Note
    image(mod, 'contents/images/VG', 'sonic_exe/VG')
    image(mod, 'contents/images/hud/hud_general', 'sonic_exe/hud/hud_general')
    blood_splashes(mod)
    start_screen(mod, 'triple-trouble', TT)
    pause_minis(mod, TT, TT_MINIS)

    for name in ('HeatwaveShader', 'chromabber', 'glitchChromatic', 'wavyDistortion'):  # shaders.lua y el escenario
        copy(mod, STORY + 'shaders/%s.frag' % name, 'shaders/triple-trouble-%s.frag' % name)
    for name in ('Ringer', 'hitStatic1', 'TailsScream', 'KnucklesScream', 'EggmanScream', 'dead'):
        copy(mod, STORY + 'sounds/%s.ogg' % name, 'sounds/triple-trouble/%s.ogg' % name)
    copy(mod, STORY + 'sounds/phantom.ogg', 'sounds/you-cant-run/phantom.ogg')
    for line in ('1', '2', '3', 't', 'k', 'e'):
        copy(mod, STORY + 'sounds/voicelines/ttxeno-%s.ogg' % line, 'sounds/triple-trouble/voicelines/ttxeno-%s.ogg' % line)
    for name in ('gameOverXeno', 'gameOverEndXeno'):
        copy(mod, STORY + 'music/%s.ogg' % name, 'music/triple-trouble/%s.ogg' % name)
    with open(os.path.join(mod.root, 'contents', 'STORY MODE', 'fonts', 'EurostileTBla.ttf'), 'rb') as f:  # fuera del exe
        S.write(os.path.join(S.ROOT, 'assets', 'fonts', 'EurostileTBla.ttf'), f.read())
    S.port_audio(mod, 'STORY MODE', TT, ['Inst.ogg', 'Voices.ogg', 'Voices-Opponent.ogg'])
    S.port_week_and_lists([('Triple Trouble', names['BEAST'], [125, 20, 145])], ['triple-trouble'],
                          [v for v in names.values()], 'fp_sonic_exe')
    print("triple-trouble: %d notas" % notes)


# ---------------------------------------------------------------- video de 1080p a 720p (como ghost_train.py)
def video_720(mod, src_id, dst):
    """Un video del mod a 1280x720 sin audio (H.264 de OpenH264, el del ffmpeg de Krita); se usa como cobertura."""
    import subprocess
    import tempfile
    src = os.path.join(tempfile.gettempdir(), 'sonic_exe_video_src.mp4')
    with open(src, 'wb') as f:
        f.write(mod.read(src_id))
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    r = subprocess.run([FFMPEG, '-hide_banner', '-loglevel', 'error', '-y', '-i', src, '-vf', 'scale=1280:720:flags=lanczos',
                        '-c:v', 'libopenh264', '-profile:v', 'high', '-rc_mode', 'bitrate', '-b:v', '2500k', '-maxrate', '4M',
                        '-g', '48', '-an', '-movflags', '+faststart', dst], capture_output=True, text=True)
    os.remove(src)
    if r.returncode != 0:
        raise SystemExit('ffmpeg no pudo recodificar el video: ' + r.stderr)
    print('  video %s: %.1f MB' % (os.path.basename(dst), os.path.getsize(dst) / 1e6))
    S.copied.append(dst)


# ---------------------------------------------------------------- Godspeed (EXE)
GOD = 'godspeed'
GOD_CHARACTERS = {'bfgf': 'godspeed-bf', 'GOD': 'godspeed-god'}
# fondo de stages/god.lua (images/god/...): los animados llevan .xml
GOD_STAGE = ['son', 'mount1', 'mount2', 'grad', '1', 'floor', 'FIRE 2', 'totems/totem1-2', 'totems/totem2-2']


def port_godspeed(mod):
    names = GOD_CHARACTERS
    notes, events = chart(mod, EXE + 'data/godspeed/godspeed.json', GOD, names, 'god', 'sonic_exe/NOTE_assets', {
        # gameOver.hx: sin sonido de muerte ni musica (la apaga al llegar a deathLoop; el escenario lo pone) y BF oculto: el
        # mismo de la cancion, asi no se carga otro
        'gameOverChar': names['bfgf']})
    for name in ('cameraSettings.json', 'lyrics.json', 'healthProps.json', 'exeSpeak.txt'):
        copy(mod, EXE + 'data/godspeed/' + name, 'data/godspeed/' + name)
    stage_json(mod, EXE + 'stages/god.json', 'god', stageUI='normal')

    character(mod, EXE + 'characters/bfgf.json', names['bfgf'], EXE + 'images/characters/bfgf', 'godspeed/bf', 'bf')
    character(mod, EXE + 'characters/GOD.json', names['GOD'], EXE + 'images/characters/GOD', 'godspeed/god',
              names['GOD'], EXE + 'images/icons/icon-god')

    for name in GOD_STAGE:
        image(mod, EXE + 'images/god/' + name, 'godspeed/stage/' + name)
    image(mod, EXE + 'images/characters/k', 'godspeed/metal')  # el Metal Sonic que corre detras de BF
    for name in ('chain', 'Flag-Godspeed'):  # healthBar.hx
        image(mod, EXE + 'images/god/hb/' + name, 'godspeed/hb/' + name)
    image(mod, EXE + 'images/black sun/tentacles', 'godspeed/tentacles')  # customHealthBar.lua
    image(mod, 'contents/images/VG', 'sonic_exe/VG')
    image(mod, EXE + 'images/characters/black', 'godspeed/gameover/black')
    image(mod, EXE + 'images/heatwave', 'godspeed/heatwave')
    blood_splashes(mod)
    pause_minis(mod, GOD, ['godspeed'])

    for name in ('brightness', 'chromabber', 'DropShadowShader', 'HeatwaveShader'):  # shaders.lua
        copy(mod, EXE + 'shaders/%s.frag' % name, 'shaders/godspeed-%s.frag' % name)
    copy(mod, EXE + 'sounds/scream.ogg', 'sounds/godspeed/scream.ogg')
    with open(os.path.join(mod.root, 'contents', 'EXE', 'fonts', 'voidspeak.ttf'), 'rb') as f:  # fuera del exe
        S.write(os.path.join(S.ROOT, 'assets', 'fonts', 'voidspeak.ttf'), f.read())
    # el video del cinematic (event "cinematica", sin sonido, sobre el juego)
    video_720(mod, EXE + 'videos/good speed.mp4', os.path.join(S.ROOT, 'assets', 'videos', GOD, 'good-speed.mp4'))
    S.port_audio(mod, 'EXE', GOD, ['Inst.ogg', 'Voices.ogg', 'Voices-Opponent.ogg'])
    S.port_week_and_lists([('Godspeed', names['GOD'], [49, 24, 168])], ['god'], list(names.values()), 'fp_sonic_exe')
    print('godspeed: %d notas, %d eventos' % (notes, events))


# ---------------------------------------------------------------- Vanilla Milk y Chocolate Milk (SUNKY)
VM = 'vanilla-milk'
CM = 'chocolate-milk'
VM_CHARACTERS = {'bf-sunky': 'vanilla-milk-bf', 'sunkympeg': 'vanilla-milk-sunky', 'majinsunky': 'vanilla-milk-majin'}
CM_CHARACTERS = {'bf-sunkeh': 'chocolate-milk-bf', 'gf-sunkeh': 'chocolate-milk-gf', 'sunky': 'chocolate-milk-sunky',
                 'sunkyclassic': 'chocolate-milk-sunky-classic', 'bf-sunkehclassic': 'chocolate-milk-bf-classic',
                 'bf-sunkeh-special': 'chocolate-milk-bf-special'}
CM_RENDERS = ['cereal', 'Ilustracion23', 'SunkyGiveYouCereal', 'sunkyMunch', 'sunkyPose', 'jajaxd', 'SunkehTake1', 'sunkyrender',
              'SUNKYYYYSYSYSYSYSYSY', 'sunkasd', 'sunkehhh', 'lunky', 'sunkyhog', 'sunkypoto', 'sunkypiss', 'sunkyrtx',
              'sunkyevil', 'schio', 'rabty', 'cooks', 'captain', 'cardoso']


def sunky_common(mod):
    """Lo que usan las dos: el escenario de la discoteca, las flechas y splashes de Sunky, su pantalla de inicio y su game over."""
    for name in ('bg', 'floor', 'speaker', 'disco-ball'):
        image(mod, SUNKY + 'images/bg/' + name, 'sunky/bg/' + name)
    image(mod, SUNKY + 'images/noteSkins/NOTE_assets', 'sunky/NOTE_assets')
    image(mod, 'contents/images/exeSplashes/sunky_splash', 'sonic_exe/splashes/sunky_splash')
    image(mod, 'contents/images/exeSplashes/holds/sunky_splashHOLD', 'sonic_exe/splashes/holds/sunky_splashHOLD')
    for name in ('intro-chocolate', 'intro-vanilla'):  # StartScreen.lua (tipo bounce)
        image(mod, 'contents/images/' + name, 'sunky/' + name)
    copy(mod, SUNKY + 'sounds/flatBONK.ogg', 'sounds/sunky/flatBONK.ogg')
    for name in ('gameOver', 'gameOverEnd'):
        copy(mod, SUNKY + 'music/%s.ogg' % name, 'music/sunky/%s.ogg' % name)
    image(mod, 'contents/images/VG', 'sonic_exe/VG')


def port_vanilla_milk(mod):
    names = VM_CHARACTERS
    sunky_common(mod)
    notes, events = chart(mod, SUNKY + 'data/vanilla-milk/vanilla-milk.json', VM, names, 'sunky', 'sunky/NOTE_assets')
    for name in ('cameraSettings.json', 'healthProps.json'):
        copy(mod, SUNKY + 'data/vanilla-milk/' + name, 'data/vanilla-milk/' + name)
    stage_json(mod, SUNKY + 'stages/sunky.json', 'sunky', stageUI='normal')

    character(mod, SUNKY + 'characters/bf-sunky.json', names['bf-sunky'], SUNKY + 'images/characters/vanilla-milk-bf',
              'vanilla-milk/bf', 'sunky-bf', SUNKY + 'images/icons/icon-bf-sunkeh')
    character(mod, SUNKY + 'characters/sunkympeg.json', names['sunkympeg'], SUNKY + 'images/characters/vanilla-milk-sunky',
              'vanilla-milk/sunky', names['sunkympeg'], SUNKY + 'images/icons/icon-sunkympeg')
    character(mod, SUNKY + 'characters/majinsunky.json', names['majinsunky'], SUNKY + 'images/vanilla/tv/majin-tv',
              'vanilla-milk/majin', names['sunkympeg'])
    for name in ('black_screen', 'Hahahaha', 'replay', 'sans', 'tv'):  # la tele (stages/sunky.lua)
        image(mod, SUNKY + 'images/vanilla/tv/' + name, 'vanilla-milk/tv/' + name)
    image(mod, SUNKY + 'images/vanilla/sunkage', 'vanilla-milk/sunkage')  # el susto
    image(mod, SUNKY + 'images/characters/Bf_dancin-vanilla', 'vanilla-milk/gameover/dancin')
    for name in ('vanilla-milk-1', 'vanilla-milk-2'):
        pause_minis(mod, VM, [name])
    copy(mod, SUNKY + 'shaders/blackwhite.frag', 'shaders/vanilla-milk-blackwhite.frag')
    for src, dst in (('images/vanilla/tv/ahhhh.mp4', 'ahhhh.mp4'), ('images/vanilla/tv/bestdayever.mp4', 'bestdayever.mp4'),
                     ("videos/Arin's Dance - GrumpOut.mp4", 'arin.mp4')):
        S.write(os.path.join(S.ROOT, 'assets', 'videos', VM, dst), mod.read(SUNKY + src))
    S.port_audio(mod, 'SUNKY', VM, ['Inst.ogg', 'Voices.ogg', 'Voices-Opponent.ogg'])
    S.port_week_and_lists([('Vanilla Milk', names['sunkympeg'], [146, 113, 253])], ['sunky'], list(names.values()), 'fp_sonic_exe')
    print('vanilla-milk: %d notas, %d eventos' % (notes, events))


def port_chocolate_milk(mod):
    names = CM_CHARACTERS
    sunky_common(mod)
    notes, events = chart(mod, SUNKY + 'data/chocolate-milk/chocolate-milk.json', CM, names, 'sunkeh', 'sunky/NOTE_assets',
                          {'gfVersion': names['gf-sunkeh']})  # la del banco con los cereales (port_chart pone la de siempre)
    for name in ('cameraSettings.json', 'healthProps.json'):
        copy(mod, SUNKY + 'data/chocolate-milk/' + name, 'data/chocolate-milk/' + name)
    stage_json(mod, SUNKY + 'stages/sunkeh.json', 'sunkeh', stageUI='normal')

    chars = SUNKY + 'images/characters/'
    character(mod, SUNKY + 'characters/bf-sunkeh.json', names['bf-sunkeh'], chars + 'bf-sunkeh', 'chocolate-milk/bf',
              'sunky-bf', SUNKY + 'images/icons/icon-bf-sunkeh')
    character(mod, SUNKY + 'characters/bf-sunkehclassic.json', names['bf-sunkehclassic'], chars + 'bf-sunkehclassic',
              'chocolate-milk/bf-classic', 'sunky-bf')
    character(mod, SUNKY + 'characters/bf-sunkeh-special.json', names['bf-sunkeh-special'], chars + 'bf-sunkeh-special-part',
              'chocolate-milk/bf-special', 'sunky-bf')
    character(mod, SUNKY + 'characters/gf-sunkeh.json', names['gf-sunkeh'], chars + 'Gf-sunked', 'chocolate-milk/gf', 'gf')
    character(mod, SUNKY + 'characters/sunky.json', names['sunky'], chars + 'Sunky', 'chocolate-milk/sunky', names['sunky'],
              SUNKY + 'images/icons/icon-sunky')
    character(mod, SUNKY + 'characters/sunkyclassic.json', names['sunkyclassic'], chars + 'sunkyclassic',
              'chocolate-milk/sunky-classic', names['sunky'])
    for name in ('bg1', 'bg2', 'cereal', 'floot', 'milk'):  # stages/sunkeh.lua
        image(mod, SUNKY + 'images/chocolate/bg/' + name, 'chocolate-milk/bg/' + name)
    for name in ('light', 'milk trasition', 'risa', 'sonido'):
        image(mod, SUNKY + 'images/chocolate/' + name, 'chocolate-milk/' + name)
    for name in CM_RENDERS:  # sunkyEvent.lua: los renders que cruzan la pantalla
        image(mod, SUNKY + 'images/chocolate/renders/' + name, 'chocolate-milk/renders/' + name)
    image(mod, SUNKY + 'images/characters/Bf_dancin', 'chocolate-milk/gameover/dancin')
    pause_minis(mod, CM, [CM])
    S.port_audio(mod, 'SUNKY', CM, ['Inst.ogg', 'Voices.ogg', 'Voices-Opponent.ogg'])
    S.port_week_and_lists([('Chocolate Milk', names['sunky'], [146, 113, 253])], ['sunkeh'], list(names.values()), 'fp_sonic_exe')
    print('chocolate-milk: %d notas, %d eventos' % (notes, events))


# ---------------------------------------------------------------- Too Slow (STORY MODE) y Hellbent (LORD X)
TS = 'too-slow'
HB = 'hellbent'
LORDX = 'contents/LORD X/'
TS_CHARACTERS = {'bf': 'you-cant-run-bf', 'sonic.exe': 'too-slow-xeno', 'im god': 'too-slow-xeno-god',
                 'bfexe-dead': 'you-cant-run-bf-dead', 'gf': 'too-slow-gf'}
HB_CHARACTERS = {'bf': 'hellbent-bf', 'bf-hellbent': 'hellbent-bf', 'hellbentintro': 'hellbent-intro',
                 'hellbemnt': 'hellbent-lordx', 'hellbenttrans': 'hellbent-trans'}


def exe_event(sub):
    """Los "Set Property" van a la etapa como "exeProp" (nombres del motor del mod que el nuestro no tiene)."""
    if sub[0] == 'Set Property':
        return ['exeProp', sub[1].strip(), sub[2]]
    return sub


def port_too_slow(mod):
    names = TS_CHARACTERS
    extra = {'gameOverChar': names['bfexe-dead'], 'gameOverSound': 'fnf_loss_sfx', 'gfVersion': names['gf'],
             'gameOverLoop': 'you-cant-run/gameOver', 'gameOverEnd': 'you-cant-run/gameOverEnd'}
    notes, _ = chart(mod, STORY + 'data/too-slow/too-slow.json', TS, names, 'tooslow', 'sonic_exe/NOTE_assets', extra, exe_event)
    events = events_file(mod, STORY + 'data/too-slow/events.json', TS, names, exe_event)
    for name in ('cameraSettings.json', 'lyrics.json'):
        copy(mod, STORY + 'data/too-slow/' + name, 'data/too-slow/' + name)
    stage_json(mod, STORY + 'stages/tooslow.json', 'tooslow', stageUI='normal')

    character(mod, 'assets/shared/characters/bf.json', names['bf'], 'assets/shared/images/characters/bfUnofficial',
              'you-cant-run/bf', names['bf'], 'assets/shared/images/icons/icon-bf')
    character(mod, STORY + 'characters/sonic.exe.json', names['sonic.exe'], STORY + 'images/characters/luis',
              'too-slow/xeno', names['sonic.exe'], STORY + 'images/icons/sonicexe')
    character(mod, STORY + 'characters/im god.json', names['im god'], STORY + 'images/characters/anim',
              'too-slow/god', names['sonic.exe'])
    # la GF de su mod, y no la de siempre, que es mas grande (30/12/2026)
    character(mod, 'assets/shared/characters/gf.json', names['gf'], 'assets/shared/images/characters/unofficialGF', 'too-slow/gf', 'gf')
    character(mod, STORY + 'characters/bfexe-dead.json', names['bfexe-dead'], STORY + 'images/gameovers/tooslow/gameluisover',
              'you-cant-run/bf-dead', names['bf'])
    S.soften_glow('characters/you-cant-run/bf-dead')

    for name in ('fondo', 'bg3', 'montains', 'bg2', 'bg1', 'b1 front', 'ojos_tails', 'eggman', 'dialogue', 'lyricgod',
                 'screenstatic', 'simplejump', 'hitStatic', 'flashback/static-flashback', 'flashback/idk',
                 'flashback/plants', 'flashback/ground', 'flashback/pico_ded'):
        image(mod, STORY + 'images/slow/' + name, 'too-slow/stage/' + name.replace(' ', '_'))
    image(mod, STORY + 'images/characters/jumcare', 'too-slow/jumpscare')
    image(mod, STORY + 'images/noteSkins/static nouts', 'too-slow/static_notes')
    image(mod, STORY + 'images/hud/hud_too-slow', 'too-slow/hud')
    blood_splashes(mod)
    start_screen(mod, 'too-slow', TS)
    pause_minis(mod, TS, ['too-slow'])
    for name in ('wavyDistortion', 'blackwhite'):
        copy(mod, STORY + 'shaders/%s.frag' % name, 'shaders/too-slow-%s.frag' % name)
    for name in ('staticBUZZ', 'hitStatic1', 'simplejumpsound', 'jumpscareSound'):
        copy(mod, STORY + 'sounds/%s.ogg' % name, 'sounds/too-slow/%s.ogg' % name)
    for name in ('gameOver', 'gameOverEnd'):
        copy(mod, STORY + 'music/%s.ogg' % name, 'music/you-cant-run/%s.ogg' % name)
    S.write(os.path.join(S.ROOT, 'assets', 'videos', TS, 'tooslow.mp4'), mod.read(STORY + 'videos/tooslow.mp4'))
    S.port_audio(mod, 'STORY MODE', TS, ['Inst.ogg', 'Voices.ogg', 'Voices-Opponent.ogg'])
    S.port_week_and_lists([('Too Slow', names['sonic.exe'], [36, 1, 116])], ['tooslow'], list(names.values()), 'fp_sonic_exe')
    print('too-slow: %d notas, %d eventos (events.json)' % (notes, events))


def flat_symbols(data):
    """El JSON pide "bf/left" (ruta de biblioteca de Animate); en el atlas los simbolos se llaman solo "left"."""
    for anim in data['animations']:
        anim['name'] = anim['name'].split('/')[-1]


def port_hellbent(mod):
    names = HB_CHARACTERS
    extra = {'gameOverLoop': 'hellbent/gameOver', 'gameOverEnd': 'hellbent/gameOverEnd'}
    src = mod.json(LORDX + 'data/hellbent/hellbent.json')
    src = src.get('song', src) if isinstance(src.get('song'), dict) else src
    names = dict(names, **{src['player1']: 'hellbent-bf'})
    notes, events = chart(mod, LORDX + 'data/hellbent/hellbent.json', HB, names, 'hellbent', 'sonic_exe/NOTE_assets', extra, exe_event)
    copy(mod, LORDX + 'data/hellbent/cameraSettings.json', 'data/hellbent/cameraSettings.json')
    stage_json(mod, LORDX + 'stages/hellbent.json', 'hellbent', stageUI='normal')

    character(mod, LORDX + 'characters/bf-hellbent.json', 'hellbent-bf', LORDX + 'images/characters/bfhellbent',
              'hellbent/bf', 'bf', edit=flat_symbols)
    character(mod, LORDX + 'characters/hellbentintro.json', 'hellbent-intro', LORDX + 'images/characters/hellbentintro',
              'hellbent/intro', 'hellbent-lordx', LORDX + 'images/icons/lord-x')
    character(mod, LORDX + 'characters/hellbemnt.json', 'hellbent-lordx',
              LORDX + 'images/' + mod.json(LORDX + 'characters/hellbemnt.json')['image'], 'hellbent/lordx', 'hellbent-lordx')
    character(mod, LORDX + 'characters/hellbenttrans.json', 'hellbent-trans', LORDX + 'images/characters/lordxtransition',
              'hellbent/trans', 'hellbent-lordx')

    for name in ('GUARDIAN-N', 'BG-N1', 'plataformna', 'bgnew/murofuego 3', 'bgnew/hellbentnew', 'bgnew/banderas'):
        image(mod, LORDX + 'images/hellbent/' + name, 'hellbent/stage/' + name.split('/')[-1].replace(' ', '_'))
    image(mod, LORDX + 'images/characters/ojos', 'hellbent/stage/ojos')
    image(mod, LORDX + 'images/daSTAT', 'hellbent/static')
    image(mod, LORDX + 'images/hud/hud_lord_x', 'hellbent/hud')
    blood_splashes(mod)
    start_screen(mod, 'hellbent', HB)
    pause_minis(mod, HB, ['hellbent', 'hellbent-2'])
    for name in ('brightness', 'colorAdjust'):
        copy(mod, LORDX + 'shaders/%s.frag' % name, 'shaders/hellbent-%s.frag' % name)
    copy(mod, LORDX + 'sounds/staticSound.ogg', 'sounds/hellbent/staticSound.ogg')
    for name in ('gameOver', 'gameOverEnd'):
        copy(mod, LORDX + 'music/%s.ogg' % name, 'music/hellbent/%s.ogg' % name)
    S.write(os.path.join(S.ROOT, 'assets', 'videos', HB, 'hellbg.mp4'), mod.read(LORDX + 'images/hellbent/hellbebt-1.mp4'))
    S.port_audio(mod, 'LORD X', HB, ['Inst.ogg', 'Voices.ogg'])
    S.port_week_and_lists([('Hellbent', 'hellbent-lordx', [146, 113, 253])], ['hellbent'], list(set(HB_CHARACTERS.values())),
                          'fp_sonic_exe')
    print('hellbent: %d notas, %d eventos' % (notes, events))


# ---------------------------------------------------------------- Gotta Go (LORD X)
GG = 'gotta-go'
GG_CHARACTERS = {'bf': 'you-cant-run-bf', 'RedGlove': 'gotta-go-redglove', 'go': 'gotta-go-go',
                 'redglovegameover': 'gotta-go-dead'}


def lord_x_common(mod):
    """Lo que comparten Gotta Go y Fate con Hellbent: su marco de la barra, los splashes de sangre y el pantallazo azul."""
    image(mod, LORDX + 'images/hud/hud_lord_x', 'hellbent/hud')
    image(mod, LORDX + 'images/fate/bluescreen', 'gotta-go/bluescreen')
    copy(mod, LORDX + 'shaders/bsodGlitch.frag', 'shaders/gotta-go-bsodGlitch.frag')
    blood_splashes(mod)


def port_gotta_go(mod):
    names = GG_CHARACTERS
    notes, events = chart(mod, LORDX + 'data/gotta-go/gotta-go.json', GG, names, 'gottago', 'sonic_exe/NOTE_assets', {
        # stages/gottago.hx: el personaje y el sonido de la muerte (la musica la pone el escenario: '' no cabe en el chart)
        'gameOverChar': names['redglovegameover'], 'gameOverSound': 'gotta-go/gameOverStart',
        'gameOverEnd': 'gotta-go/gameOverEnd'}, exe_event)
    copy(mod, LORDX + 'data/gotta-go/cameraSettings.json', 'data/gotta-go/cameraSettings.json')
    stage_json(mod, LORDX + 'stages/gottago.json', 'gottago', stageUI='normal')

    # BF no sale (alpha 0): el general del mod, por su icono
    character(mod, 'assets/shared/characters/bf.json', names['bf'], 'assets/shared/images/characters/bfUnofficial',
              'you-cant-run/bf', names['bf'], 'assets/shared/images/icons/icon-bf')
    character(mod, LORDX + 'characters/RedGlove.json', names['RedGlove'], LORDX + 'images/characters/RedGlove',
              'gotta-go/redglove', names['RedGlove'], LORDX + 'images/icons/red')
    character(mod, LORDX + 'characters/go.json', names['go'], LORDX + 'images/characters/go', 'gotta-go/go', names['RedGlove'])
    character(mod, LORDX + 'characters/redglovegameover.json', names['redglovegameover'], LORDX + 'images/gameovers/RED-GLOVES',
              'gotta-go/dead', names['bf'])
    for name in ('bg', 'ring', 'gottagolyrics', 'illegalinstruction'):
        image(mod, LORDX + 'images/gottago/' + name, 'gotta-go/' + name)
    for name in ('bg', 'ring'):  # la escena en azul del game over
        image(mod, LORDX + 'images/gameovers/' + name, 'gotta-go/gameover/' + name)
    image(mod, 'contents/images/VG', 'sonic_exe/VG')
    lord_x_common(mod)
    pause_minis(mod, GG, ['gotta-go'])
    for name in ('AntiPiracyShader', 'CloneImageError', 'fisheye', 'glitch', 'individualGlitches', 'pixel'):
        copy(mod, LORDX + 'shaders/%s.frag' % name, 'shaders/gotta-go-%s.frag' % name)
    copy(mod, LORDX + 'music/gameOverStartGo.ogg', 'sounds/gotta-go/gameOverStart.ogg')
    copy(mod, LORDX + 'music/gameOverGo.ogg', 'music/gotta-go/gameOver.ogg')
    copy(mod, LORDX + 'music/gameOverEndGo.ogg', 'music/gotta-go/gameOverEnd.ogg')
    S.port_audio(mod, 'LORD X', GG, ['Inst.ogg', 'Voices.ogg', 'Voices-Opponent.ogg'])
    S.port_week_and_lists([('Gotta Go', names['RedGlove'], [39, 39, 184])], ['gottago'], list(names.values()), 'fp_sonic_exe')
    print('gotta-go: %d notas, %d eventos' % (notes, events))


# ---------------------------------------------------------------- Fate (LORD X)
FATE = 'fate'
FATE_CHARACTERS = {'bf': 'you-cant-run-bf', 'lord x v1': 'fate-lordx1', 'lord x m': 'fate-lordxm', 'lord x podrido': 'fate-lordx2',
                   'lord x p3largo': 'fate-lordx3', 'lord x p3scream': 'fate-lordx4', 'bfo': 'fate-bfo', 'bf085': 'fate-bf',
                   'bf-perspective-right': 'fate-bf-right', 'lordx-death': 'fate-dead'}


def port_fate(mod):
    names = FATE_CHARACTERS
    notes, events = chart(mod, LORDX + 'data/fate/fate.json', FATE, names, 'fate', 'sonic_exe/NOTE_assets', {
        'gfVersion': names['lord x m'],
        'gameOverChar': names['lordx-death'], 'gameOverSound': 'fate/crushDeath', 'gameOverLoop': 'hellbent/gameOver',
        'gameOverEnd': 'hellbent/gameOverEnd'}, exe_event)
    copy(mod, LORDX + 'data/fate/cameraSettings.json', 'data/fate/cameraSettings.json')
    stage_json(mod, LORDX + 'stages/fate.json', 'fate', stageUI='normal')

    chars, images, icons = LORDX + 'characters/', LORDX + 'images/characters/', LORDX + 'images/icons/'
    character(mod, 'assets/shared/characters/bf.json', names['bf'], 'assets/shared/images/characters/bfUnofficial',
              'you-cant-run/bf', names['bf'], 'assets/shared/images/icons/icon-bf')
    character(mod, chars + 'bf085.json', names['bf085'], 'assets/shared/images/characters/bfUnofficial', 'you-cant-run/bf', names['bf'])
    character(mod, chars + 'lord x v1.json', names['lord x v1'], images + 'LordXFATEP1', 'fate/lordx1', 'fate-lordx2', icons + 'lordx-p2',
              edit=flat_symbols)
    character(mod, chars + 'lord x m.json', names['lord x m'], images + 'cuerpoM', 'fate/lordxm', 'fate-lordx2')
    character(mod, chars + 'lord x podrido.json', names['lord x podrido'], images + 'lordx po', 'fate/lordx2', 'fate-lordx2')
    character(mod, chars + 'lord x p3largo.json', names['lord x p3largo'], images + 'fateP33larga', 'fate/lordx3', 'fate-lordx3',
              icons + 'lordx-p3')
    character(mod, chars + 'lord x p3scream.json', names['lord x p3scream'], images + 'LORDXFUCKINGDIES', 'fate/lordx4', 'fate-lordx3')
    character(mod, chars + 'bfo.json', names['bfo'], images + 'BFO', 'fate/bfo', names['bf'])
    character(mod, chars + 'bf-perspective-right.json', names['bf-perspective-right'], images + 'pbfright', 'fate/bf-right',
              'fate-bf-right', icons + 'icon-bfperpective')
    character(mod, chars + 'lordx-death.json', names['lordx-death'], LORDX + 'images/gameovers/LORD-X-DEATH', 'fate/dead', names['bf'], mirrored=True)
    S.port_atlas(mod, LORDX + 'images/gameovers/LORD-X-DEATH-HEAD', 'fate/gameover/head')

    fate = LORDX + 'images/fate/'
    for name in ('cells', 'cover1', 'cover2', 'cover3', 'cover4', 'cover5', 'cover6', 'upCovers', 'ground-dark', 'land'):
        image(mod, fate + 'YOUR-FATE/' + name, 'fate/stage/' + name)
    for name in ('niebla', 'niebla 2', 'overlay', 'finalGround', 'spacebar', 'fog', 'illegalinstruction', 'eas'):
        image(mod, fate + name, 'fate/stage/' + name.replace(' ', ''))
    for name in ('lets_pixel', 'lets_normal', 'begin_pixel', 'begin_normal'):
        image(mod, fate + 'lets-begin/' + name, 'fate/stage/' + name)
    image(mod, images + 'mordida', 'fate/stage/bite')
    for name, to in (('caraM', 'm-face'), ('ojosM', 'm-pupils'), ('ojosM2', 'm-eyes')):  # lord x m.lua
        image(mod, images + name, 'fate/stage/' + to)
    image(mod, images + 'bf void', 'fate/stage/bffall')
    S.port_atlas(mod, fate + 'fate', 'fate/stage/exes')
    image(mod, LORDX + 'images/daSTAT', 'hellbent/static')
    lord_x_common(mod)
    start_screen(mod, 'fate', FATE)
    pause_minis(mod, FATE, ['fate'] + ['fate-%d' % i for i in range(2, 6)])
    for name in ('chromabber', 'blackwhite', 'brightness', 'pseudo', 'DropShadowShader', 'NewGlitch2', 'wavyDistortion',
                 'individualGlitches', 'invert', 'ChromaticAbberation', 'pixel'):
        copy(mod, LORDX + 'shaders/%s.frag' % name, 'shaders/fate-%s.frag' % name)
    copy(mod, LORDX + 'sounds/crushDeath.ogg', 'sounds/fate/crushDeath.ogg')
    copy(mod, LORDX + 'sounds/fatewhip.ogg', 'sounds/fate/whip.ogg')
    copy(mod, 'assets/shared/sounds/Metronome_Tick.ogg', 'sounds/fate/tick.ogg')
    for i in range(1, 6):
        copy(mod, LORDX + 'sounds/voicelines/%d.ogg' % i, 'sounds/fate/voice%d.ogg' % i)
    for name in ('gameOver', 'gameOverEnd'):
        copy(mod, LORDX + 'music/%s.ogg' % name, 'music/hellbent/%s.ogg' % name)
    with open(os.path.join(mod.root, *(LORDX + 'fonts/sonic-roco.ttf').split('/')), 'rb') as f:  # fuera del exe
        S.write(os.path.join(S.ROOT, 'assets', 'fonts', 'fate-sonicroco.ttf'), f.read())
    S.port_audio(mod, 'LORD X', FATE, ['Inst.ogg', 'Voices.ogg'])
    S.port_week_and_lists([('Fate', 'fate-lordx2', [86, 90, 103])], ['fate'], list(names.values()), 'fp_sonic_exe')
    print('fate: %d notas, %d eventos' % (notes, events))


# ---------------------------------------------------------------- Yourself (STORY MODE)
YS = 'yourself'
YS_CHARACTERS = {'bf': 'you-cant-run-bf', 'dark gf': 'yourself-gf', 'mirror look2': 'yourself-mirror', 'LookALike': 'yourself-lookalike',
                 'sillybg': 'yourself-sillybg', 'mirror lookbg': 'yourself-mirrorbg', 'bfyourself-dead': 'yourself-dead'}


def port_yourself(mod):
    names = YS_CHARACTERS
    notes, _ = chart(mod, STORY + 'data/yourself/yourself.json', YS, names, 'yourself', 'sonic_exe/NOTE_assets', {
        'gfVersion': names['dark gf'],
        'gameOverChar': names['bfyourself-dead'], 'gameOverSound': 'yourself/dead', 'gameOverLoop': 'yourself/gameOver',
        'gameOverEnd': 'yourself/gameOverEnd'}, exe_event)
    events = events_file(mod, STORY + 'data/yourself/events.json', YS, names, exe_event)
    copy(mod, STORY + 'data/yourself/cameraSettings.json', 'data/yourself/cameraSettings.json')
    stage_json(mod, STORY + 'stages/yourself.json', 'yourself', stageUI='normal')

    chars, images = STORY + 'characters/', STORY + 'images/characters/'
    character(mod, 'assets/shared/characters/bf.json', names['bf'], 'assets/shared/images/characters/bfUnofficial',
              'you-cant-run/bf', names['bf'], 'assets/shared/images/icons/icon-bf')
    character(mod, chars + 'dark gf.json', names['dark gf'], images + 'dark gf', 'yourself/gf', 'gf')
    character(mod, chars + 'mirror look2.json', names['mirror look2'], images + 'lookAlike mirror', 'yourself/mirror', 'yourself-minilook',
              STORY + 'images/icons/minilook')
    character(mod, chars + 'LookALike.json', names['LookALike'], images + 'lookalike', 'yourself/lookalike', 'yourself-lookalike',
              STORY + 'images/icons/lookalike')
    character(mod, chars + 'sillybg.json', names['sillybg'], images + 'Lookalike bg character', 'yourself/sillybg', 'yourself-minilook')
    character(mod, chars + 'mirror lookbg.json', names['mirror lookbg'], images + 'lookAlike mirror', 'yourself/mirror', 'yourself-minilook')
    fill_empty_frames('characters/yourself/mirror')
    character(mod, chars + 'bfyourself-dead.json', names['bfyourself-dead'], STORY + 'images/gameovers/yourself/lookalike gameover',
              'yourself/dead', names['bf'])
    S.soften_glow('characters/yourself/dead')

    eye = STORY + 'images/eye/'
    for name in ('back/0-bg', 'back/1-azul', 'normal/1-black', 'normal/2-azul', 'normal/3-reflection', 'normal/4-glass',
                 'normal/5-shading', 'normal/6-glass', 'normal/7-structure', 'broken/1-glassBroken', 'broken/2-sharpBroken',
                 'broken/3-reflectionBroken', 'broken/4-azulBroken', 'broken/5-shadingBroken', 'buddies/1-og', 'buddies/2-jacket',
                 'buddies/3-damn', 'buddies/4-small', 'buddies/5-horn', 'buddies/6-uh', 'buddies/7-white'):
        image(mod, eye + 'yourself/' + name, 'yourself/stage/' + name)
    for name, here in (('tinas', 'curtain'), ('cor', 'curtains'), ('xcxc', 'lights'), ('spotlight', 'spotlight'), ('lyer', 'city-layer'),
                       ('edificio_fondo', 'city-back'), ('edificio_de_adelante', 'city-front'), ('bg', 'city-floor')):
        image(mod, eye + name, 'yourself/stage/' + here)
    image(mod, STORY + 'images/hud/hud_lookalike', 'yourself/hud')
    blood_splashes(mod)
    pause_minis(mod, YS, ['yourself', 'yourself-2', 'yourself-3', 'yourself-4'])
    for name in ('chromabber', 'blackwhite', 'brightness', 'DropShadowShader'):
        copy(mod, STORY + 'shaders/%s.frag' % name, 'shaders/yourself-%s.frag' % name)
    copy(mod, 'contents/shaders/pixelsplash.frag', 'shaders/yourself-pixelsplash.frag')
    copy(mod, STORY + 'sounds/deathSounds/yourself-sfx.ogg', 'sounds/yourself/dead.ogg')
    copy(mod, STORY + 'music/deathSongs/yourself.ogg', 'music/yourself/gameOver.ogg')
    copy(mod, STORY + 'music/deathSongs/yourself-retry.ogg', 'music/yourself/gameOverEnd.ogg')
    for name, here in (('EYE_TO_EYE intro', 'intro'), ('EYE FOR EYE', 'break')):  # mudos: suena el Inst
        S.write(os.path.join(S.ROOT, 'assets', 'videos', YS, here + '.mp4'), mod.read(STORY + 'videos/%s.mp4' % name))
    S.port_audio(mod, 'STORY MODE', YS, ['Inst.ogg', 'Voices.ogg'])
    S.port_week_and_lists([('Yourself', 'yourself-lookalike', [67, 106, 144])], ['yourself'], list(names.values()), 'fp_sonic_exe')
    print('yourself: %d notas, %d eventos' % (notes, events))


SONGS = {YCR: port_you_cant_run, FOF: port_fight_or_flight, FAT: port_fatality, TT: port_triple_trouble,
         GOD: port_godspeed, VM: port_vanilla_milk, CM: port_chocolate_milk, TS: port_too_slow, HB: port_hellbent,
         GG: port_gotta_go, FATE: port_fate, YS: port_yourself}


def main():
    only = next((a.split('=', 1)[1].split(',') for a in sys.argv[1:] if a.startswith('--only=')), None)
    mod = S.Mod(S.SRC)
    for song, port in SONGS.items():
        if only is None or song in only:
            port(mod)
    total = sum(os.path.getsize(path) for path in set(S.copied))
    print('Vs Sonic.exe (extras): %d archivos, %.1f MB' % (len(set(S.copied)), total / 1048576))


if __name__ == '__main__':
    main()
