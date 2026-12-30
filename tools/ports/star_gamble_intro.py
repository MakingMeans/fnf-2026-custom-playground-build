"""Buggy antes de Star Gamble (26/12/2026, pedido por el usuario): un trozo del poststargamble.mp4 del mod y su risa.

Uso:  FNF_FFMPEG=<ffmpeg con libx264> python tools/ports/star_gamble_intro.py

Deja:
  assets/videos/star-gamble/intro.mp4                       desde «You haven't seen ANYTHING yet!» hasta que se apaga la tele: lo de antes habla de una cancion ya ganada
  assets/base_game/shared/sounds/star-gamble/laugh.ogg      la risa sola (con la musica del video por debajo: suelta no la trae el mod)
Lo pone states/RaymondFallState. Aparte de star_gamble.py para no rehacer la cancion entera.
"""
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # tools/ports
from mods_root import mod_dir  # noqa: E402
import codename as cn  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(mod_dir('power-star-archives'), 'assets', 'videos', 'poststargamble.mp4')
VIDEO = os.path.join(ROOT, 'assets', 'videos', 'star-gamble', 'intro.mp4')
LAUGH = os.path.join(ROOT, 'assets', 'base_game', 'shared', 'sounds', 'star-gamble', 'laugh.ogg')
START, END = 24.84, 50.35
LAUGH_START, LAUGH_LENGTH = 29.95, 3.9
LOUDER = 'volume=7dB,alimiter=limit=0.95:level=disabled'  # mas fuerte en todas partes (el, 29/12/2026)


def main():
    x264 = os.environ.get('FNF_FFMPEG') or sys.exit('Falta FNF_FFMPEG: la ruta de un ffmpeg con libx264.')
    length = END - START
    os.makedirs(os.path.dirname(VIDEO), exist_ok=True)
    subprocess.run([x264, '-v', 'error', '-y', '-ss', str(START), '-i', SRC, '-t', f'{length:.2f}', '-vf', 'scale=1280:720:flags=lanczos,fade=t=in:d=0.12',
                    '-af', f'afade=t=in:d=0.05,afade=t=out:st={length - 0.2:.2f}:d=0.2,{LOUDER}', '-c:v', 'libx264', '-preset', 'slow', '-crf', '20', '-maxrate', '4M', '-bufsize', '8M', '-pix_fmt', 'yuv420p',
                    '-c:a', 'aac', '-b:a', '192k', '-map_metadata', '-1', '-movflags', '+faststart', VIDEO], check=True)
    subprocess.run([cn.FFMPEG, '-v', 'error', '-y', '-ss', str(LAUGH_START), '-i', SRC, '-t', str(LAUGH_LENGTH), '-vn', '-ac', '2',
                    '-af', f'afade=t=in:d=0.04,afade=t=out:st={LAUGH_LENGTH - 0.35:.2f}:d=0.35,{LOUDER}', '-c:a', 'vorbis', '-strict', '-2', '-q:a', '6', '-map_metadata', '-1', LAUGH], check=True)
    for file in (VIDEO, LAUGH):
        print(os.path.relpath(file, ROOT), f'{os.path.getsize(file) / 1e6:.2f} MB')


if __name__ == '__main__':
    main()
