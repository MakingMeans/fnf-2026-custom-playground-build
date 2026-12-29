"""Los sonidos del ultimo Master Spark de MariSAD, el que se le estropea (28/12/2026, suyo: «que el audio se corte y se ponga sonido de efecto acorde a que se estropeo»).

    python tools/build_marisad_sounds.py

  platform/spark_dies.ogg     el Master Spark de Touhou, frenandose hasta pararse, y lo que suena al caer un jefe de Super Mario World
  platform/spark_sputter.ogg  el motor de Super Mario World tosiendo tres veces, cada vez con menos ganas

Los de Super Mario World salen de la carpeta que dejo el en Descargas (solo lectura); despues, `python tools/check_sounds.py`.
"""
import os
import subprocess
import sys

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOUNDS = os.path.join(ROOT, 'assets', 'shared', 'sounds')
SMW = os.path.join(os.path.expanduser('~'), 'Downloads', 'SNES - Super Mario World - Miscellaneous - Sound Effects')
FFMPEG = r'C:\Program Files\Krita (x64)\bin\ffmpeg.exe'
RATE = 44100


def read(path):
    raw = subprocess.run([FFMPEG, '-v', 'error', '-i', path, '-ac', '1', '-ar', str(RATE), '-f', 's16le', '-'], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.int16).astype(float) / 32768


def write(name, sound):
    sound = sound / max(1, np.abs(sound).max() / 0.95)
    fade = min(len(sound), 400)
    sound[-fade:] *= np.linspace(1, 0, fade)
    path = os.path.join(SOUNDS, 'platform', name + '.ogg')
    subprocess.run([FFMPEG, '-v', 'error', '-y', '-f', 's16le', '-ar', str(RATE), '-ac', '1', '-i', '-', '-ac', '2', '-c:a', 'vorbis', '-strict', '-2', '-q:a', '5', path], input=(sound * 32767).astype(np.int16).tobytes(), check=True)
    print(name, round(len(sound) / RATE, 2), 's')


def pitched(sound, speeds):
    """El sonido, a la velocidad que diga `speeds` en cada muestra."""
    at = np.cumsum(speeds)
    at = at[at < len(sound) - 1]
    return np.interp(at, np.arange(len(sound)), sound)


def mix(length, parts):
    out = np.zeros(int(length * RATE))
    for at, volume, sound in parts:
        i = int(at * RATE)
        sound = sound[:len(out) - i]
        out[i:i + len(sound)] += sound * volume
    return out


def main():
    spark = read(os.path.join(SOUNDS, 'danmaku', 'spark.ogg'))[int(0.45 * RATE):]
    k = np.linspace(0, 1, int(0.75 * RATE))
    slow = pitched(spark, 1 - 0.94 * k ** 0.7) # como un disco al que le quitan la corriente
    slow *= np.linspace(1, 0.35, len(slow))
    fall = read(os.path.join(SMW, 'boss-fall.wav'))
    fall = pitched(fall, np.full(int(len(fall) / 0.62), 0.62))
    loud = lambda s: s / np.abs(s).max()
    write('spark_dies', mix(1.25, [(0, 0.8, loud(slow)), (0.3, 0.5, loud(fall))]))
    cough = loud(read(os.path.join(SMW, 'engine.wav')))
    parts = [(at, volume, pitched(cough, np.full(int(len(cough) / speed), speed))) for at, volume, speed in
             ((0, 0.9, 1), (0.13, 0.8, 0.92), (0.34, 0.75, 0.84), (0.6, 0.6, 0.7))]
    write('spark_sputter', mix(0.95, parts))


if __name__ == '__main__':
    sys.exit(main())
