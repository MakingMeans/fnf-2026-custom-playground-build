"""Importa "MARIO SING AND GAME RYTHM 9", "Abandoned" y "Unbeatable" de Mario's Madness V2 (carpeta marios-madness-v2,
antes mamami). Complementa a mario_madness.py (que trae las otras canciones del mod): usa sus funciones y sus listas.

Uso:  python tools/ports/mario_madness_extra.py [carpeta assets del mod] [--only=<cancion>[,<cancion>]] [--pause]
      (por defecto las tres; la carpeta por defecto es <MODS>/marios-madness-v2/assets)
      Necesita Pillow. Es idempotente.

La logica del mod esta en su PlayState.hx (repo publico) y aqui va en Haxe:
  source/states/stages/SomariStage.hx      MARIO SING AND GAME RYTHM 9 (escenario `somari`)
  source/states/stages/WetWorldStage.hx    Abandoned (escenario `wetworld`)
  source/states/stages/NesBeatStage.hx     Unbeatable (escenario `nesbeat`) y sus piezas

Destino de los archivos (como en mario_madness.py): charts en assets/base_game/shared/data/<cancion>/, personajes en
characters/<cancion>-*.json, imagenes en images/<carpeta de la cancion>/, audio en assets/base_game/songs/<cancion>/,
videos en assets/videos/<cancion>/, semana fp_mario_madness.
"""
import json
import os
import shutil
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mario_madness as mm  # noqa: E402  (lee sys.argv al importarse: la carpeta del mod; --only= se quita antes)

ROOT = mm.ROOT
SHARED = mm.SHARED
SRC = mm.SRC

EXTRA_ONLY = next((a.split('=', 1)[1] for a in sys.argv[1:] if a.startswith('--only=')), None)
mm.ONLY = None  # selected_songs() de mm no se usa aqui

VIDEOS = os.path.join(ROOT, 'assets', 'videos')


def nes_splash_atlas(from_rel, to_rel, columns=4, rows=4, scale=6, offsets=(0, 0)):
    """splash-NES del mod es una rejilla de 4x4 (cada columna, una animacion de 4 fotogramas hacia abajo): se convierte
    en un atlas Sparrow con el .json de Psych 1.0 (sin tinte, escala 6 como el mod)."""
    from PIL import Image
    dst = os.path.join(SHARED, *to_rel.split('/'))
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    with Image.open(mm.src(from_rel + '.png')) as img:
        img = img.convert('RGBA')
        cw, ch = img.width // columns, img.height // rows
        img.save(dst + '.png', optimize=True)
    lines = ['<?xml version="1.0" encoding="utf-8"?>', '<TextureAtlas imagePath="%s.png">' % to_rel.split('/')[-1]]
    for col in range(columns):
        for row in range(rows):
            lines.append('\t<SubTexture name="splash%d%04d" x="%d" y="%d" width="%d" height="%d"/>'
                         % (col, row, col * cw, row * ch, cw, ch))
    lines.append('</TextureAtlas>')
    with open(dst + '.xml', 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(lines) + '\n')
    animations = {}
    for data, color in enumerate(('purple', 'blue', 'green', 'red')):
        animations[color] = {'prefix': 'splash%d' % data, 'fps': [24, 24], 'offsets': list(offsets),
                             'indices': [], 'name': color, 'noteData': data}
    mm.write_json(dst + '.json', {'animations': animations, 'scale': scale, 'allowRGB': False, 'allowPixel': False,
                                  'rgb': None})
    mm.copied.append(dst + '.png')
    mm.copied.append(dst + '.xml')


def strip_bom(path):
    """Algunos .xml del mod empiezan con el BOM dos veces (el XML no se podria leer para recortar atlas)."""
    with open(path, 'rb') as f:
        data = f.read()
    clean = data
    while clean.startswith(b'\xef\xbb\xbf'):
        clean = clean[3:]
    if clean != data:
        with open(path, 'wb') as f:
            f.write(clean)


def copy_video(name, to_name):
    dst = os.path.join(VIDEOS, to_name)
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    shutil.copyfile(mm.src('videos/' + name), dst)
    mm.copied.append(dst)


SONG_DATA = {
    'mario-sing-and-game-rythm-9': {
        'title': 'MARIO SING AND GAME RYTHM 9',
        'week': 'fp_mario_madness',
        'week_icon': 'mario-sing-somari',
        'week_color': [70, 70, 70],
        'stage': 'somari',
        # el chart del mod trae un "events.json" aparte (los dos "Show Song"); "somari-hard.json" es un chart antiguo
        # (dsomari y gfexe) que el mod no carga
        'events_file': 'data/songData/mario-sing-and-game-rythm-9/events.json',
        'characters': {'pikafriend': 'mario-sing-bf', 'somari': 'mario-sing-somari', 'eeveefriend': 'mario-sing-gf'},
        'extra_characters': {},
        'images': {
            'characters/pikafriend': 'characters/mario-sing/pikafriend',
            'characters/Somari': 'characters/mario-sing/Somari',
            'characters/eeveefriend': 'characters/mario-sing/eeveefriend',
        },
        'icons': {'pika': 'mario-sing-bf', 'somari': 'mario-sing-somari'},
        # escenario pixel: flechas NES en pixelUI/mario-sing/ (NES_NOTE_assets, y ringNES_ para las "Ring Note")
        'chart': {'arrowSkin': 'mario-sing/NES_NOTE_assets', 'splashSkin': 'mario-sing/splash-NES'},
        'files': dict({
            'shared/images/mario/Somari/%s.%s' % (name, ext): 'images/mario-sing/%s.%s' % (name, ext)
            for name, ext in (('somari_stag1', 'png'), ('buildings_papu', 'png'), ('buildings_papu', 'xml'),
                              ('bgstars', 'png'), ('bgstars', 'xml'), ('platform', 'png'), ('spot', 'png'),
                              ('spot', 'xml'), ('image', 'png'))}, **{
            'images/pixelUI/%s.png' % name: 'images/pixelUI/mario-sing/%s.png' % name
            for name in ('NES_NOTE_assets', 'NES_NOTE_assetsENDS', 'ringNES_NOTE_assets', 'ringNES_NOTE_assetsENDS')}, **{
            'images/pixelUI/title.png': 'images/mario-sing/title.png',
            'images/pixelUI/judgements.png': 'images/mario-sing/judgements.png',
            'images/modstuff/luigi/luigiS.png': 'images/mario-sing/luigiS.png',
            'shared/sounds/ringhit.ogg': 'sounds/mario-sing/ringhit.ogg',
            'shared/sounds/ringloss.ogg': 'sounds/mario-sing/ringloss.ogg',
            'shared/sounds/ringout.ogg': 'sounds/mario-sing/ringout.ogg',
        }),
        'nes_splash': ('images/pixelUI/splash-NES', 'images/mario-sing/splash-NES'),
        # sin musica ni sonido de game over propios (SomariStage los pone en blanco): solo el personaje
        'game_over': {'gameOverChar': 'mario-sing-bf'},
    },

    'abandoned': {
        'title': 'Abandoned',
        'week': 'fp_mario_madness',
        'week_icon': 'abandoned-luigi',
        'week_color': [64, 120, 140],
        'stage': 'wetworld',
        # La GF (gfweird) el mod la creaba invisible: aqui no se crea (hide_girlfriend). A los 106,7 s (disparador 10) el mod
        # cambia a los dos a su version 3D: van como "Bikini Change Character" (LazyCharacters), cargados poco antes.
        'characters': {'bf-back': 'abandoned-bf', 'luigi_fountain': 'abandoned-luigi', 'gfweird': 'gf'},
        'extra_characters': {'abandoned-luigi3d': 'luigi_fountain3d', 'abandoned-bf3d': 'bf-back3d'},
        'images': {
            'characters/Abandoned_BF_Assets': 'characters/abandoned/Abandoned_BF_Assets',
            'characters/Fountain_Luigi_2D_Assets': 'characters/abandoned/Fountain_Luigi_2D_Assets',
            'characters/Abandoned_BF_3D_Assets': 'characters/abandoned/Abandoned_BF_3D_Assets',
            'characters/Abandoned_Luigi_3D_AssetsFINAL': 'characters/abandoned/Abandoned_Luigi_3D_AssetsFINAL',
        },
        'icons': {'wdwluigi': 'abandoned-luigi', 'wdwluigi3D': 'abandoned-luigi3d', 'bf3D': 'abandoned-bf3d'},
        'lazy_changes': {
            'beats_after': 0,
            '10': [['1', 'abandoned-luigi3d'], ['0', 'abandoned-bf3d']],
        },
        'files': dict({
            'shared/images/mario/abandoned/%s.%s' % (name, ext): 'images/abandoned/%s.%s' % (name, ext)
            for name, ext in (
                ('Abandoned_Intro_Assets2', 'png'), ('Abandoned_Intro_Assets2', 'xml'), ('Flood_Assets', 'png'),
                ('Flood_Assets', 'xml'), ('Fountain_Luigi_2D_Laugh', 'png'), ('Fountain_Luigi_2D_Laugh', 'xml'),
                ('Front BG', 'png'), ('Middle', 'png'), ('Wall and buildings', 'png'), ('adelante', 'png'),
                ('atras', 'png'), ('fog', 'png'), ('fondo', 'png'), ('popup', 'png'), ('redstatic', 'png'),
                ('redstatic', 'xml'))}, **{
            'shared/images/waterMario_NOTE_assets.png': 'images/abandoned/waterMario_NOTE_assets.png',
            'shared/images/waterMario_NOTE_assets.xml': 'images/abandoned/waterMario_NOTE_assets.xml',
            'shared/images/mario/promo/Greenio_GameOver_Assets.png': 'images/abandoned/Greenio_GameOver_Assets.png',
            'shared/images/mario/promo/Greenio_GameOver_Assets.xml': 'images/abandoned/Greenio_GameOver_Assets.xml',
            'sounds/waterswitch.ogg': 'sounds/abandoned/waterswitch.ogg',
            'shared/sounds/wetworldinstALT.ogg': 'sounds/abandoned/instALT.ogg',
            'shared/sounds/fnf_loss_sfx2.ogg': 'sounds/abandoned/fnf_loss_sfx2.ogg',
            'shared/music/greenioover.ogg': 'music/abandoned/greenioover.ogg',
        }),
        'videos': {'abandoncut.mp4': 'abandoned/abandoncut.mp4', 'luigifuckingdies.mp4': 'abandoned/luigifuckingdies.mp4'},
        'crop_atlases': ['images/abandoned/' + n for n in (
            'Abandoned_Intro_Assets2', 'Flood_Assets', 'Fountain_Luigi_2D_Laugh', 'redstatic', 'Greenio_GameOver_Assets',
            'waterMario_NOTE_assets')] + ['images/characters/abandoned/' + n for n in (
            'Abandoned_BF_Assets', 'Fountain_Luigi_2D_Assets', 'Abandoned_BF_3D_Assets', 'Abandoned_Luigi_3D_AssetsFINAL')],
        'game_over': {'gameOverChar': 'bf-dead'},
    },

    'unbeatable': {
        'title': 'Unbeatable',
        'week': 'fp_mario_madness',
        'week_icon': 'unbeatable-sys',
        'week_color': [90, 120, 170],
        'stage': 'nesbeat',
        # La GF del chart (player3) es el cazador de Duck Hunt; la GF que se ve (starmanGF) es un sprite suelto. Dad cambia
        # entre mrSYS, mrSYSwb, el cazador y Bowser (koopa) desde los disparadores (NesBeatStage): LazyCharacters.
        'characters': {'ycbu_bf': 'unbeatable-bf', 'mrSYS': 'unbeatable-sys', 'hunter': 'unbeatable-hunter'},
        'extra_characters': {'unbeatable-sys-wb': 'mrSYSwb', 'unbeatable-koopa': 'koopa'},
        'images': {
            'characters/YouCannotBeatUS_BF_Assets': 'characters/unbeatable/YouCannotBeatUS_BF_Assets',
            'characters/YouCannotBeatUS_SuitGuy_Assets': 'characters/unbeatable/YouCannotBeatUS_SuitGuy_Assets',
            'characters/YouCannotBeatUS_SuitGuy_WB': 'characters/unbeatable/YouCannotBeatUS_SuitGuy_WB',
            'characters/YouCannotBeatUS_DuckHunt': 'characters/unbeatable/YouCannotBeatUS_DuckHunt',
            'characters/YouCannotBeatUS_Bowser_Asset': 'characters/unbeatable/YouCannotBeatUS_Bowser_Asset',
        },
        'icons': {'bfcommercial': 'unbeatable-bf', 'sys': 'unbeatable-sys', 'hunt': 'unbeatable-hunter',
                  'bowser': 'unbeatable-koopa'},
        'files': dict({
            'shared/images/mario/beatus/%s.%s' % (name, ext): 'images/unbeatable/%s.%s' % (name, ext)
            for name, ext in (
                ('YouCannotBeatUS_Fellas_Assets', 'png'), ('YouCannotBeatUS_Fellas_Assets', 'xml'), ('Clown_Car', 'png'),
                ('Clown_Car', 'xml'), ('arbust', 'png'), ('bullet', 'png'), ('castle', 'png'), ('castle2', 'png'),
                ('duck0', 'png'), ('duck0', 'xml'), ('duck1', 'png'), ('duck1', 'xml'), ('duck2', 'png'), ('duck2', 'xml'),
                ('duckCrosshair', 'png'), ('fire', 'png'), ('firebar', 'png'), ('firebar', 'xml'), ('grass', 'png'),
                ('neslava', 'png'), ('neslava', 'xml'), ('platnes', 'png'), ('static', 'png'), ('static', 'xml'),
                ('staticbg', 'png'), ('staticbg', 'xml'), ('tree', 'png'), ('ycbu_lightning', 'png'),
                ('ycbu_lightning', 'xml'))}, **{
            'shared/images/characters/YouCannotBeatUS_GF_Assets.png': 'images/unbeatable/YouCannotBeatUS_GF_Assets.png',
            'shared/images/characters/YouCannotBeatUS_GF_Assets.xml': 'images/unbeatable/YouCannotBeatUS_GF_Assets.xml',
            'images/bars.png': 'images/unbeatable/bars.png',
            'images/modstuff/Mario_static.png': 'images/unbeatable/Mario_static.png',
            'images/modstuff/Mario_static.xml': 'images/unbeatable/Mario_static.xml',
            'images/modstuff/static.png': 'images/unbeatable/static_low.png',
            'images/modstuff/static.xml': 'images/unbeatable/static_low.xml',
            'shared/images/invisibleMario_NOTE_assets.png': 'images/unbeatable/invisibleMario_NOTE_assets.png',
            'shared/images/invisibleMario_NOTE_assets.xml': 'images/unbeatable/invisibleMario_NOTE_assets.xml',
            'shared/sounds/UBdeath.ogg': 'sounds/unbeatable/UBdeath.ogg',
            'shared/music/UBgameover.ogg': 'music/unbeatable/UBgameover.ogg',
            'shared/music/UBconfirm.ogg': 'music/unbeatable/UBconfirm.ogg',
            # el game over (NesBeatGameOver): la carta de ajuste con su rotulo y la tele que se apaga
            'images/modstuff/gameovers/YCBU_GameOver_Assets.png': 'images/unbeatable/YCBU_GameOver_Assets.png',
            'images/modstuff/gameovers/YCBU_GameOver_Assets.xml': 'images/unbeatable/YCBU_GameOver_Assets.xml',
            'shared/images/mario/promo/tv_trans.png': 'images/unbeatable/tv_trans.png',
            'shared/images/mario/promo/tv_trans.xml': 'images/unbeatable/tv_trans.xml',
        }),
        'repack_atlases': ['images/characters/unbeatable/' + n for n in (
            'YouCannotBeatUS_BF_Assets', 'YouCannotBeatUS_SuitGuy_Assets', 'YouCannotBeatUS_SuitGuy_WB',
            'YouCannotBeatUS_DuckHunt', 'YouCannotBeatUS_Bowser_Asset')] + [
            'images/unbeatable/YouCannotBeatUS_GF_Assets', 'images/unbeatable/YouCannotBeatUS_Fellas_Assets',
            'images/unbeatable/ycbu_lightning'],
        'game_over': {'gameOverChar': 'bf-dead'},
    },
}

STAGES = {
    # stages/nesbeat.json del mod: boyfriend [100, 150], girlfriend [250, 150], opponent [400, 100]; camara fija en
    # (620, 450) con zoom 0.9 y empujon 30 para los tres (NesBeatStage)
    'nesbeat': {
        'directory': '',
        'defaultZoom': 0.9,
        'isPixelStage': False,
        'boyfriend': [100, 150],
        'girlfriend': [250, 150],
        'opponent': [400, 100],
        'hide_girlfriend': False,
        'stageUI': 'normal',
        'camera_boyfriend': [0, 0],
        'camera_opponent': [0, 0],
        'camera_girlfriend': [0, 0],
        'camera_speed': 1,
    },
    # stages/wetworld.json del mod: boyfriend [1070, 120, 1020, 300, 0.7, 30], girlfriend [40, 130], opponent
    # [300, 60, 450, 50, 1.2, 30] (los puntos de camara van en WetWorldStage); la GF no se crea
    'wetworld': {
        'directory': '',
        'defaultZoom': 1.2,
        'isPixelStage': False,
        'boyfriend': [1070, 120],
        'girlfriend': [40, 130],
        'opponent': [300, 60],
        'hide_girlfriend': True,
        'stageUI': 'normal',
        'camera_boyfriend': [0, 0],
        'camera_opponent': [0, 0],
        'camera_girlfriend': [0, 0],
        'camera_speed': 1,
    },
    # stages/somari.json del mod: boyfriend [939, 140], girlfriend [922, 283], opponent [503, 119]; su script.lua pone a
    # BF en (945.5, 542), a la GF en (1018, 521.5) y al rival un pixel mas arriba y a la izquierda. Los personajes llevan
    # "position" [0, 390] (se suma a la del escenario): aqui van restadas para que queden en esas posiciones.
    'somari': {
        'directory': '',
        'defaultZoom': 1,
        'isPixelStage': True,
        'boyfriend': [945.5, 152],
        'girlfriend': [1018, 131.5],
        'opponent': [502, 118],
        'hide_girlfriend': False,
        'stageUI': 'pixel',
        'camera_boyfriend': [0, 0],
        'camera_opponent': [0, 0],
        'camera_girlfriend': [0, 0],
        'camera_speed': 1,
    },
}


def port_song(song, info):
    notes, events = mm.port_chart(song, info)
    mm.port_characters(info)
    mm.port_files(info['files'])
    for new in info['files'].values():
        if new.endswith('.xml'):
            strip_bom(os.path.join(SHARED, *new.split('/')))
    for rel in info.get('crop_atlases', []):
        sizes = mm.crop_atlas(rel)
        if sizes and sizes[0] != sizes[1]:
            print('  recortado %s: %dx%d -> %dx%d' % ((rel.split('/')[-1],) + sizes[0] + sizes[1]))
    for rel, box in info.get('crop_images', {}).items():
        sizes = mm.crop_image(rel, box)
        if sizes[0] != sizes[1]:
            print('  recortado %s: %dx%d -> %dx%d' % ((rel.split('/')[-1],) + sizes[0] + sizes[1]))
    for rel in info.get('repack_atlases', []):
        sizes = mm.repack_atlas(rel)
        if sizes:
            print('  reempaquetado %s: %dx%d -> %dx%d' % ((rel.split('/')[-1],) + sizes[0] + sizes[1]))
    if 'nes_splash' in info:
        nes_splash_atlas(*info['nes_splash'])
    for old, new in info.get('videos', {}).items():
        copy_video(old, new)
    mm.port_audio(song)
    mm.copy('data/songData/%s/desc.txt' % song, os.path.join(SHARED, 'data', song, 'desc.txt'))
    print('%s: %d notas, %d eventos' % (song, notes, events))


def main():
    if not os.path.isdir(SRC):
        raise SystemExit('No existe la carpeta del mod: ' + SRC)
    chosen = EXTRA_ONLY.split(',') if EXTRA_ONLY else list(SONG_DATA)
    for song in chosen:
        if song not in SONG_DATA:
            raise SystemExit('Cancion desconocida en --only: %s (hay: %s)' % (song, ', '.join(SONG_DATA)))
    mm.port_files(mm.COMMON_FILES)
    mm.port_files(mm.PAUSE_FILES)
    mm.port_fonts()
    mm.SONG_DATA.update({song: SONG_DATA[song] for song in chosen})
    for song in chosen:
        info = SONG_DATA[song]
        stage = info['stage']
        mm.STAGES[stage] = STAGES[stage]
        mm.write_json(os.path.join(SHARED, 'stages', stage + '.json'), STAGES[stage])
        port_song(song, info)
    mm.ONLY = None
    # semanas y listas (sin pasar por selected_songs de mm)
    weeks = {}
    for song in chosen:
        weeks.setdefault(SONG_DATA[song].get('week', 'fp_mario_madness'), []).append((song, SONG_DATA[song]))
    for week_name, songs in weeks.items():
        week_path = os.path.join(SHARED, 'weeks', week_name + '.json')
        with open(week_path, encoding='utf-8') as f:
            old_text = f.read()
        week = json.loads(old_text)
        for song, info in songs:
            if not any(entry[0].lower().replace(' ', '-') == song for entry in week['songs']):
                week['songs'].append([info['title'], info['week_icon'], info['week_color']])
        text = json.dumps(week, indent='\t', ensure_ascii=False) + '\n'
        if text != old_text:
            with open(week_path, 'w', encoding='utf-8', newline='\n') as f:
                f.write(text)
            mm.copied.append(week_path)
    for song in chosen:
        info = SONG_DATA[song]
        mm.add_to_list('data/stageList.txt', info['stage'])
        for name in list(info['characters'].values()) + list(info['extra_characters']):
            if name != 'gf':
                mm.add_to_list('data/characterList.txt', name)
    total = sum(os.path.getsize(path) for path in set(mm.copied))
    print("Mario's Madness (extra): %d archivos, %.1f MB" % (len(set(mm.copied)), total / 1048576))


if __name__ == '__main__':
    main()
