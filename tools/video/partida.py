"""Monta en un solo video lo que ha grabado un beta tester (`-beta-film`, backend/BetaFilm).

    python tools/video/partida.py trozos <carpeta de la toma> <carpeta de trozos> "<titulo>"     cada toma, a su mp4 (las que falten)
    python tools/video/partida.py unir <carpeta de trozos> <salida.mp4> [toma-toma ...]          todos seguidos, o solo esos

Cada toma lleva sus fotogramas con su hora, lo que sonaba y sus rotulos, que van en una franja debajo del juego, sin taparlo. Los carteles («fuera del
juego») son para lo que no se puede grabar. Las tomas que aun se estan grabando se dejan para la proxima vez. Con --borrar quita los fotogramas de las ya montadas.
Un ffmpeg con libx264 en FNF_FFMPEG.
"""
import re
import os
import shutil
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mezclar import BAR, FF, RATE, font, mix, strip  # noqa: E402

CODEC = ['-c:v', 'libx264', '-preset', 'veryfast', '-crf', '24', '-pix_fmt', 'yuv420p', '-r', '30', '-c:a', 'aac', '-b:a', '128k', '-ar', str(RATE), '-ac', '2', '-video_track_timescale', '15360']


def read(root):
    """[(numero o None, tipo, texto, texto del cartel)] en orden, y las que ya estan acabadas."""
    rows, closed = [], {}
    for line in open(os.path.join(root, 'tomas.txt'), encoding='utf-8'):
        bits = line.rstrip('\r\n').split('\t')
        if bits[0] == '=':
            closed[bits[1]] = int(bits[2])
        elif bits[0] == '-':
            rows.append((None, 'cartel', bits[2], bits[3] if len(bits) > 3 else ''))
        else:
            rows.append((bits[0], bits[1], bits[2] if len(bits) > 2 else '', ''))
    return rows, closed


def sheet(title, text, path):
    img = Image.new('RGB', (1280, 720 + BAR), (14, 12, 20))
    d = ImageDraw.Draw(img)
    d.rectangle((140, 250, 1140, 254), fill=(236, 190, 72))
    d.text((140, 190), title, font=font(40), fill=(236, 190, 72))
    y = 285
    for paragraph in text.split(' / '):
        line = ''
        for word in paragraph.split():
            if d.textlength(line + ' ' + word, font=font(30)) > 1000:
                d.text((140, y), line, font=font(30), fill=(240, 240, 245))
                y += 44
                line = word
            else:
                line = (line + ' ' + word).strip()
        d.text((140, y), line, font=font(30), fill=(240, 240, 245))
        y += 58
    img.save(path)


def card(title, text, out, seconds=6.5):
    png = out[:-4] + '.png'
    sheet(title, text, png)
    subprocess.run([FF, '-v', 'error', '-y', '-loop', '1', '-t', str(seconds), '-i', png, '-f', 'lavfi', '-t', str(seconds), '-i', 'anullsrc=r=%d:cl=stereo' % RATE] + CODEC + ['-shortest', out], check=True)
    os.remove(png)


def clip(folder, title, out, work):
    os.makedirs(work, exist_ok=True)
    hours = [float(x) for x in open(os.path.join(folder, 'horas.txt')).read().split()]
    frames = sorted(f for f in os.listdir(folder) if f.endswith('.jpg'))[:len(hours)]
    if len(frames) < 12:
        return False
    hours = hours[:len(frames)]
    begin, seconds = hours[0], (hours[-1] - hours[0]) / 1000 + 1 / 30
    listing = os.path.join(work, 'fotogramas.txt')
    with open(listing, 'w', encoding='utf-8') as f:
        f.write('ffconcat version 1.0\n')
        for i, name in enumerate(frames):
            step = (hours[i + 1] - hours[i]) / 1000 if i + 1 < len(frames) else 1 / 30
            f.write("file '%s'\nduration %.4f\n" % (os.path.abspath(os.path.join(folder, name)).replace('\\', '/'), max(step, 0.001)))
        f.write("file '%s'\n" % os.path.abspath(os.path.join(folder, frames[-1])).replace('\\', '/'))
    sound = mix(os.path.join(folder, 'sonidos.txt'), begin, seconds)
    edge = min(len(sound) // 2, int(0.12 * RATE))
    ramp = np.linspace(0, 1, edge, dtype=np.float32)[:, None]
    sound[:edge] *= ramp
    sound[len(sound) - edge:] *= ramp[::-1]
    pcm = os.path.join(work, 'sonido.f32')
    sound.astype(np.float32).tofile(pcm)
    texts = []
    for line in open(os.path.join(folder, 'rotulos.txt'), encoding='utf-8'):
        when, text = line.rstrip('\r\n').split('\t', 1)
        first = text.split(' · ')[0] + ' '
        text = text.replace(first + '· ' + first, first + '· ') if text.count(first) > 1 else text  # «W0 · W0 Warp Zone»
        if re.fullmatch(r'[a-z0-9-]+', text):  # la cancion que abre un codigo no tiene nodo: llega con el nombre de su carpeta
            text = 'Canción de un código · ' + text.replace('-', ' ').title()
        texts.append((max(0, (float(when) - begin) / 1000), text))
    call = [FF, '-v', 'error', '-y', '-f', 'concat', '-safe', '0', '-i', listing, '-f', 'f32le', '-ar', str(RATE), '-ac', '2', '-i', pcm]
    graph, last = '[0:v]fps=30,scale=1280:720,pad=1280:%d:0:0[v0]' % (720 + BAR), 'v0'
    for i, (when, text) in enumerate(texts):
        png = os.path.join(work, 'rotulo%d.png' % i)
        strip(title, text).save(png)
        call += ['-i', png]
        end = texts[i + 1][0] if i + 1 < len(texts) else 99999
        graph += ";[%s][%d:v]overlay=0:720:enable='between(t,%.3f,%.3f)'[v%d]" % (last, i + 2, 0 if i == 0 else when, end, i + 1)
        last = 'v%d' % (i + 1)
    subprocess.run(call + ['-filter_complex', graph, '-map', '[%s]' % last, '-map', '1:a', '-t', '%.3f' % seconds] + CODEC + [out], check=True)
    return True


def parts(root, target, title, clean):
    os.makedirs(target, exist_ok=True)
    rows, closed = read(root)
    order = []
    for i, (number, kind, text, more) in enumerate(rows):
        name = '%04d_%s.mp4' % (i, kind)
        out = os.path.join(target, name)
        order.append(name)
        folder = os.path.join(root, number) if number else None
        if not os.path.exists(out):
            try:
                if number is None:
                    card(text, more, out)
                elif number in closed and os.path.isdir(folder):
                    if clip(folder, title, out + '.tmp.mp4', os.path.join(target, 'tmp')):
                        os.replace(out + '.tmp.mp4', out)
            except (subprocess.CalledProcessError, ValueError, OSError) as error:
                print('no sale', name, error)
                continue
        if clean and number and os.path.exists(out) and os.path.isdir(folder):
            for f in os.listdir(folder):
                if f.endswith('.jpg'):
                    os.remove(os.path.join(folder, f))
    ready = [n for n in order if os.path.exists(os.path.join(target, n))]
    open(os.path.join(target, 'orden.txt'), 'w', encoding='utf-8').write('\n'.join(ready))
    print(len(ready), 'de', len(rows), 'trozos')


def join(target, out, chosen):
    names = open(os.path.join(target, 'orden.txt'), encoding='utf-8').read().split('\n')
    if chosen:
        spans = [[int(x) for x in (c.split('-') if '-' in c else [c, c])] for c in chosen]
        names = [n for a, b in spans for n in names if a <= int(n[:4]) <= b]  # en el orden en que se piden
    listing = os.path.join(target, 'unir.txt')
    open(listing, 'w', encoding='utf-8').write(''.join("file '%s'\n" % os.path.abspath(os.path.join(target, n)).replace('\\', '/') for n in names))
    subprocess.run([FF, '-v', 'error', '-y', '-f', 'concat', '-safe', '0', '-i', listing, '-c', 'copy', '-movflags', '+faststart', out], check=True)
    print(out, len(names), 'trozos', round(os.path.getsize(out) / 1e6), 'MB')


if __name__ == '__main__':
    flags = [a for a in sys.argv[1:] if a.startswith('--')]
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    if args[0] == 'trozos':
        parts(args[1], args[2], args[3], '--borrar' in flags)
        shutil.rmtree(os.path.join(args[2], 'tmp'), ignore_errors=True)
    else:
        join(args[1], args[2], args[3:])
