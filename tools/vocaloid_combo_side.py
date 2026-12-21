"""Lado del SICK!! y del combo en cada cancion de video del Vocaloid Pack (20/12/2026, peticion del usuario: que no tapen las
notas que suben y que se note poco).

Uso:  python -I tools/vocaloid_combo_side.py

Saca 16 fotogramas de cada video (assets/videos/vocaloid, con el ffmpeg de Krita) a una carpeta temporal y mide, en la parte
del video que se ve en el juego, cuanto "pasa" a cada lado de las flechas centradas, a la altura del SICK!!: bordes (la media del
gradiente) y piel (caras y manos). Escribe la lista de las que van a la derecha (las que tienen ese lado al menos un 10 % mas libre)
para COMBO_RIGHT de source/states/stages/VocaloidVideoStage.hx; las demas van a la izquierda.
"""
import os
import re
import subprocess
import tempfile

import numpy as np
from PIL import Image

FFMPEG = 'C:/Program Files/Krita (x64)/bin/ffmpeg.exe'
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
VIDEOS = os.path.join(ROOT, 'assets', 'videos', 'vocaloid')


def frames(path, folder, count=16):
    info = subprocess.run([FFMPEG, '-i', path], capture_output=True, text=True, errors='ignore').stderr
    h, m, s = re.search(r'Duration: (\d+):(\d+):([\d.]+)', info).groups()
    length = int(h) * 3600 + int(m) * 60 + float(s)
    out = []
    for i in range(count):
        dst = os.path.join(folder, '%02d.png' % i)
        t = length * (0.06 + 0.88 * i / (count - 1))
        subprocess.run([FFMPEG, '-v', 'error', '-y', '-ss', '%.2f' % t, '-i', path, '-frames:v', '1', '-vf', 'scale=640:-2', dst], check=True)
        out.append(dst)
    return out


def skin(a):
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    spread = np.maximum(np.maximum(r, g), b) - np.minimum(np.minimum(r, g), b)
    return (r > 120) & (g > 80) & (b > 60) & (r > g) & (r > b) & (r - g > 8) & (r - g < 70) & (spread > 12) & (spread < 110)


def busy(a, x0, x1, y0=110, y1=230):
    """En 640 de ancho: la zona del SICK!! (en el juego, x 100-390 o 890-1180 e y 220-460)."""
    zone = a[y0:y1, x0:x1]
    lum = zone.mean(axis=2)
    return np.abs(np.diff(lum, axis=1)).mean() + np.abs(np.diff(lum, axis=0)).mean() + skin(zone).mean() * 40


def main():
    right = []
    with tempfile.TemporaryDirectory() as folder:
        for name in sorted(os.listdir(VIDEOS)):
            if not name.endswith('.mp4'):
                continue
            left_sum = right_sum = 0
            shots = frames(os.path.join(VIDEOS, name), folder)
            for shot in shots:
                a = np.asarray(Image.open(shot).convert('RGB')).astype(np.int32)
                top = max(0, (a.shape[0] - 360) // 2)  # el video va al ancho y se recorta por arriba y por abajo
                a = a[top:top + 360]
                left_sum += busy(a, 50, 195)
                right_sum += busy(a, 445, 590)
            side = 'derecha' if right_sum < left_sum * 0.9 else 'izquierda'
            print('%-32s izq %6.2f  der %6.2f  -> %s' % (name[:-4], left_sum / len(shots), right_sum / len(shots), side))
            if side == 'derecha':
                right.append(name[:-4])
    print('\nCOMBO_RIGHT = ' + repr(right).replace("'", "'"))


if __name__ == '__main__':
    main()
