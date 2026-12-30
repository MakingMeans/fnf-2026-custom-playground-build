"""Importa "OEEA" del mod Vs OEEA Cat (vs-oeea-cat, mods/My-Mod; motor Psych 1.0.x) a este juego.

Uso:  python tools/ports/oeea.py [carpeta del mod]
      (por defecto <MODS>/vs-oeea-cat/mods/My-Mod)

La cancion es un video (videos/Cat.mp4) que tapa todo y un HUD que se mueve con eventos Lua propios
(custom_events/: StrumControl, StrumBounce, DadStrumTransform, Camera Zoom, HideHealthbar, HideSongInfo,
HideScoreInfo, Video Player) y skipCountdown (scripts/skipCountdown.lua). Aqui los hace la clase OeeaStage
(escenario 'oeea'); los eventos de la base (Screen Shake, Change Scroll Speed, Add Camera Zoom) los hace el juego.
Este script deja:
  assets/base_game/shared/data/oeea/oeea-hard.json   chart (eventos tal cual)
  assets/base_game/shared/data/oeea/events.json      los mismos eventos: Psych carga los dos y en el mod se disparan dos veces
  assets/base_game/songs/oeea/Inst.ogg               (el mod no trae voces)
  assets/videos/oeea/cat.mp4                         el video a 720p, sin audio (el original, 1080p con audio)
  assets/base_game/shared/stages/oeea.json           el 'stage' del mod (week1: zoom 0.9), sin decorado
  assets/base_game/shared/images/icons/icon-oeea-cat.png
  assets/base_game/shared/weeks/fp_oeea.json

Cambios respecto al mod:
  - Ni el escenario de la semana 1 ni BF, GF y Dad: el video los tapa siempre (va encima de todo en camGame y,
    con el zoom minimo de la cancion, 0.9, cubre la pantalla). Los personajes son el vacio de vocaloid.py
    ('vocaloid-blank'); el game over es el de BF de siempre, como en el mod.
  - El video sin su audio (la musica es la del Inst, como en el mod, que lo reproducia con el volumen del juego).
  - Fuera lo que no es de la cancion: "Lulu's Scoring Systems" (scripts de puntuacion del pack), data.rar,
    DadBFSwap (no lo usa el chart) y el log de depuracion de "Video Player".
Necesita que vocaloid.py se haya ejecutado (el personaje vacio). Es idempotente.
"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/, para mods_root
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # tools/ports, para codename
from mods_root import mod_dir  # noqa: E402  (carpeta de los mods de origen, solo lectura)
import codename as cn  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = sys.argv[1] if len(sys.argv) > 1 else mod_dir('vs-oeea-cat') + '/mods/My-Mod'
SHARED = os.path.join(ROOT, 'assets', 'base_game', 'shared')
SONGS = os.path.join(ROOT, 'assets', 'base_game', 'songs')
VIDEOS = os.path.join(ROOT, 'assets', 'videos')
LISTS = os.path.join(ROOT, 'assets', 'shared')

SONG = 'OEEA'
PATH = 'oeea'
STAGE = 'oeea'
CHAR = 'vocaloid-blank'
COLOR = [146, 113, 253]


def video():
    """Cat.mp4 (1920x1080, 60 fps, con audio) a 1280x720 sin audio (H.264 de OpenH264, el del ffmpeg de Krita)."""
    src = os.path.join(SRC, 'videos', 'Cat.mp4')
    dst = os.path.join(VIDEOS, 'oeea', 'cat.mp4')
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    r = cn._run([cn.FFMPEG, '-hide_banner', '-loglevel', 'error', '-y', '-i', src,
                 '-vf', 'scale=1280:720:flags=lanczos', '-c:v', 'libopenh264', '-profile:v', 'high',
                 '-rc_mode', 'bitrate', '-b:v', '1500k', '-maxrate', '3M', '-g', '120', '-an',
                 '-movflags', '+faststart', dst])
    if r.returncode != 0:
        raise SystemExit('ffmpeg no pudo recodificar el video: ' + r.stderr)
    print('video: %.1f MB -> %.1f MB' % (os.path.getsize(src) / 1e6, os.path.getsize(dst) / 1e6))


def main():
    if not os.path.isdir(SRC):
        raise SystemExit(f'No encuentro el mod en {SRC}')
    if not os.path.isfile(os.path.join(SHARED, 'characters', CHAR + '.json')):
        raise SystemExit('Falta el personaje vacio: ejecuta antes tools/ports/vocaloid.py')
    chart = cn.read_json(os.path.join(SRC, 'data', 'OEEA', 'oeea-hard.json'))
    chart['song'] = SONG
    chart['stage'] = STAGE
    chart['player1'] = CHAR
    chart['player2'] = CHAR
    chart['gfVersion'] = CHAR
    chart['gameOverChar'] = 'bf-mm-dead'  # la calavera (él, 29/12/2026)
    chart['needsVoices'] = False
    cn.write_json(os.path.join(SHARED, 'data', PATH, PATH + '-hard.json'), chart)
    # data/OEEA/events.json trae los mismos 118 eventos que el chart y Psych carga los dos (events.json aparte y los del
    # chart): en el mod cada evento se dispara dos veces (los "Add Camera Zoom" dan el doble de golpe de camara). Los
    # demas son idempotentes y 'Video Player' lo protege SyncedVideo.start. Se copia tal cual para que sea igual.
    cn.write_json(os.path.join(SHARED, 'data', PATH, 'events.json'), cn.read_json(os.path.join(SRC, 'data', 'OEEA', 'events.json')))
    print('Inst:', cn.convert_audio(os.path.join(SRC, 'songs', 'OEEA', 'Inst.ogg'), os.path.join(SONGS, PATH, 'Inst.ogg')))
    video()
    cn.copy_file(os.path.join(SRC, 'images', 'icons', 'icon-cat.png'),
                 os.path.join(SHARED, 'images', 'icons', 'icon-oeea-cat.png'))
    # el 'stage' de la base que usaba el chart: zoom 0.9 y sus posiciones (el game over pone ahi a BF)
    cn.write_json(os.path.join(SHARED, 'stages', STAGE + '.json'), {
        'directory': '',
        'defaultZoom': 0.9,
        'isPixelStage': False,
        'stageUI': 'normal',
        'hide_girlfriend': True,
        'boyfriend': [770, 100],
        'opponent': [100, 100],
        'girlfriend': [400, 130],
        'camera_boyfriend': [0, 0],
        'camera_opponent': [0, 0],
        'camera_girlfriend': [0, 0],
        'camera_speed': 1,
    })
    week = cn.read_json(os.path.join(SRC, 'weeks', 'week112.json'))
    cn.write_json(os.path.join(SHARED, 'weeks', 'fp_oeea.json'), {
        'songs': [[SONG, 'oeea-cat', week['songs'][0][2]]],
        'weekCharacters': ['', 'bf', 'gf'],
        'weekBackground': 'stage',
        'storyName': week.get('storyName', 'PLANT SHOP'),
        'weekBefore': '',
        'weekName': 'Vs OEEA Cat',
        'startUnlocked': True,
        'difficulties': '',
        'hideStoryMode': True,
        'hideFreeplay': False,
    })
    cn.add_to_list(os.path.join(LISTS, 'data', 'stageList.txt'), STAGE)
    print('Hecho. Falta registrar fp_oeea en weekList.txt (lo hace quien compila).')


if __name__ == '__main__':
    main()
