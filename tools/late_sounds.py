"""Efectos que suenan tarde porque su archivo empieza con silencio (26/12/2026: el salto de SMW traia 234 ms, y en las plataformas parecia desincronizado).

    python tools/late_sounds.py                    -> los de las plataformas y Star Gamble que tardan mas de 60 ms en oirse
    python tools/late_sounds.py carpeta|archivo... -> esos
    python tools/late_sounds.py --cut archivo...   -> les quita el silencio de delante (solo el silencio: de lo que se oye no toca nada)

Lo usan tools/build_platform_art.py y tools/ports/star_gamble.py con el salto. Ojo: hay sonidos que crecen poco a poco a proposito (revive, touch_last), y los de
las canciones van como en su mod.
"""
import glob
import os
import shutil
import subprocess
import sys

import numpy as np

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KRITA = r'C:\Program Files\Krita (x64)\bin\ffmpeg.exe'
FFMPEG = os.environ.get('FNF_FFMPEG') or (KRITA if os.path.isfile(KRITA) else shutil.which('ffmpeg') or 'ffmpeg')
RATE = 44100
QUIET = 0.003  # -50 dB


def wave(path):
    raw = subprocess.run([FFMPEG, '-v', 'error', '-i', path, '-ac', '1', '-ar', str(RATE), '-f', 'f32le', '-'], capture_output=True, check=True).stdout
    return np.abs(np.frombuffer(raw, np.float32))


def silence(path):
    """Segundos de silencio de verdad al empezar."""
    loud = np.flatnonzero(wave(path) > QUIET)
    return loud[0] / RATE if len(loud) else 0


def heard(path):
    """Milisegundos hasta que se oye (un 10 % de su golpe mas fuerte)."""
    sound = wave(path)
    return int(np.argmax(sound >= sound.max() * 0.1) * 1000 / RATE) if len(sound) and sound.max() > QUIET else 0


def cut(path):
    """Deja 2 ms antes de lo primero que se oye. Si ya empieza a tiempo, no lo toca."""
    late = silence(path)
    if late < 0.02:
        return 0
    there = path + '.tmp.ogg'
    order = [FFMPEG, '-v', 'error', '-y', '-i', path, '-af', 'atrim=start=%.4f,asetpts=PTS-STARTPTS' % (late - 0.002)]
    if subprocess.run(order + ['-c:a', 'libvorbis', '-q:a', '6', there], capture_output=True).returncode:  # el de Krita solo trae el suyo
        subprocess.run(order + ['-c:a', 'vorbis', '-strict', '-2', '-ac', '2', '-b:a', '160k', there], check=True)
    os.replace(there, path)
    return int(late * 1000)


def main():
    args = [a for a in sys.argv[1:] if a != '--cut'] or [os.path.join(REPO, 'assets', p) for p in ('shared/sounds/platform', 'base_game/shared/sounds/star-gamble')]
    files = [f for a in args for f in (sorted(glob.glob(os.path.join(a, '**', '*.ogg'), recursive=True)) if os.path.isdir(a) else [a])]
    for path in files:
        if '--cut' in sys.argv: print(os.path.relpath(path, REPO), 'quitados', cut(path), 'ms')
        elif not os.path.basename(path).startswith('amb_') and heard(path) > 60: print('%5d ms  %s' % (heard(path), os.path.relpath(path, REPO)))


if __name__ == '__main__':
    main()
