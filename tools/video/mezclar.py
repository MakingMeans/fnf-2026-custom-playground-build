"""Pone sonido y rotulos a un clip de grabar.ps1. El sonido se monta aparte con lo que apunto el juego (-recsound): el juego no llega a sonar.

    python mezclar.py <carpeta> <clip> <salida.mp4> [rotulos.json]

`rotulos.json`: {"titulo": "...", "corte": [desde, hasta], "rotulos": [[segundo, "texto"], ...]}. Van en una franja debajo del juego, sin
taparlo, y sus segundos cuentan desde el corte.
El ffmpeg, en la variable FNF_FFMPEG.
"""
import json, os, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont

FF = os.environ['FNF_FFMPEG']
RATE = 44100
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
BIN = os.path.join(ROOT, 'export', 'debug', 'windows', 'bin')
BAR = 88
PIECE = RATE * 20


CACHE = {}


def load(path):
    cache = CACHE
    if path not in cache:
        if sum(len(one) for one in cache.values()) > RATE * 600:
            cache.clear()  # de una toma a otra cambian: no se guardan mas de diez minutos de sonido
        full = path if os.path.isabs(path) else os.path.join(BIN, path)
        raw = subprocess.run([FF, '-v', 'error', '-i', full, '-f', 'f32le', '-ac', '2', '-ar', str(RATE), '-'], capture_output=True).stdout
        cache[path] = np.frombuffer(raw, np.float32).reshape(-1, 2)
    return cache[path]


def segments(log):
    """Trozos seguidos de cada objeto: mismo archivo, sin huecos y avanzando a su velocidad."""
    names, rows = {}, {}
    for line in open(log, encoding='utf-8'):
        bits = line.rstrip('\r\n').split('\t')
        if bits[0] == 'S':
            names[bits[1]] = bits[2]
            continue
        if len(bits) < 6:
            continue
        rows.setdefault(bits[1], []).append((float(bits[0]), bits[2], float(bits[3]), float(bits[4]), float(bits[5])))
    for samples in rows.values():
        now = [samples[0]]
        for before, after in zip(samples, samples[1:]):
            step = after[0] - before[0]
            if after[1] != before[1] or step > 400 or abs(after[2] - before[2] - step * after[4]) > 140 + step * 0.5:
                yield names[now[0][1]], now
                now = []
            now.append(after)
        yield names[now[0][1]], now


def mix(log, begin, seconds):
    out = np.zeros((int(seconds * RATE) + RATE, 2), np.float64)
    for path, rows in segments(log):
        sound = load(path)
        if len(sound) < 1:
            continue
        t = np.array([r[0] for r in rows]) - begin
        pitch = rows[len(rows) // 2][4] or 1
        offset = float(np.median(t - np.array([r[2] for r in rows]) / pitch))  # cuando habria empezado desde cero
        first = offset if rows[0][2] < 90 else t[0]
        length = len(sound) / RATE * 1000
        last = t[-1] + 34
        if rows[-1][2] > length - 220 or (len(rows) < 3 and length < 400):
            last = offset + length / pitch
        a, b = max(0, int(first * RATE / 1000)), min(len(out), int(last * RATE / 1000))
        if b <= a:
            continue
        times, levels = t, [r[3] for r in rows]
        cut = last < offset + length / pitch - 1
        for start in range(a, b, PIECE):  # a trozos: una cancion entera de golpe pasaba de 1 GB
            stop = min(b, start + PIECE)
            when = np.arange(start, stop) / RATE * 1000
            at = (when - offset) * pitch * RATE / 1000
            keep = (at >= 0) & (at < len(sound) - 1)
            low = np.clip(at.astype(int), 0, len(sound) - 2)
            part = (at - low)[:, None]
            wave = sound[low] * (1 - part) + sound[low + 1] * part
            volume = np.interp(when, times, levels) * keep
            edge = np.minimum(1, (b - np.arange(start, stop)) / 220) if cut else 1
            out[start:stop] += wave * (volume * edge)[:, None]
    out = out[:int(seconds * RATE)] * 0.85
    top = np.abs(out).max() if len(out) else 0
    return (np.tanh(out) if top > 1 else out).astype(np.float32)


def font(size):
    return ImageFont.truetype('C:/Windows/Fonts/segoeui.ttf', size)


def strip(title, text):
    img = Image.new('RGB', (1280, BAR), (14, 12, 20))
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, 1280, 3), fill=(236, 190, 72))
    d.text((24, 10), title, font=font(21), fill=(236, 190, 72))
    size = 28
    while d.textlength(text, font=font(size)) > 1232:
        size -= 1
    d.text((24, 40), text, font=font(size), fill=(240, 240, 245))
    return img


def main():
    folder, clip, target = sys.argv[1:4]
    begin, frames = [float(x) for x in open(f'{folder}/{clip}.hora.txt').read().split()[:2]]
    seconds = frames / 30
    info = json.load(open(sys.argv[4], encoding='utf-8')) if len(sys.argv) > 4 else {}
    a, b = info.get('corte') or [0, seconds]
    mix(f'{folder}/{clip}.sonidos.txt', begin, seconds)[int(a * RATE):int(b * RATE)].tofile(f'{folder}/{clip}.f32')
    call = [FF, '-v', 'error', '-y', '-i', f'{folder}/{clip}.mudo.mp4', '-f', 'f32le', '-ac', '2', '-ar', str(RATE), '-i', f'{folder}/{clip}.f32']
    seconds = b - a
    cut = f'[0:v]trim={a}:{b},setpts=PTS-STARTPTS'
    graph = cut + '[v]'
    if info:
        graph = cut + f',pad=1280:{720 + BAR}:0:0[b]'
        marks = info['rotulos'] + [[seconds + 1, '']]
        for i, (at, text) in enumerate(info['rotulos']):
            strip(info['titulo'], text).save(f'{folder}/{clip}.r{i}.png')
            call += ['-i', f'{folder}/{clip}.r{i}.png']
            graph += f";[{'b' if i == 0 else 'x%d' % (i - 1)}][{i + 2}:v]overlay=0:720:enable='between(t,{at},{marks[i + 1][0]})'[x{i}]"
        graph += f";[x{len(info['rotulos']) - 1}]null[v]"
    call += ['-filter_complex', graph, '-map', '[v]', '-map', '1:a', '-c:v', 'libx264', '-preset', 'medium', '-crf', str(info.get('crf') or 23), '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '160k',
             '-t', f'{seconds:.3f}', '-movflags', '+faststart', target]
    subprocess.run(call, check=True)
    os.remove(f'{folder}/{clip}.f32')
    print(target, round(seconds, 1), 's', round(os.path.getsize(target) / 1e6, 1), 'MB')


if __name__ == '__main__':
    main()
