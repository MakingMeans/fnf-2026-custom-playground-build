"""Un solo video con todo lo corregido, para que el lo revise de una vez (27/12/2026). Sin ventanas y sin que el juego suene.

    python tools/video/revision.py grabar <guion.json> <carpeta> [clip ...]     las tomas, de dos en dos (.claude/lineas/carriles.sh)
    python tools/video/revision.py lamina <carpeta> <clip> <salida.png> [desde hasta] [cada]   fotos con su segundo, para elegir los cortes
    python tools/video/revision.py montar <guion.json> <carpeta> <salida.mp4> [clip ...]

El guion: {"tomas": {"<clip>": {"args": "...", "desde": s, "segundos": s, "sola": true}}, "partes": [{"clip", "corte": [a, b] o "cancion": [a, b] (segundos de la cancion), "titulo", "texto"} | {"cartel": "...", "lineas": [...], "segundos": s}]}.
Los cortes cuentan desde el primer fotograma grabado. Cada parte lleva su numero (`"sigue": true` conserva el de la anterior) para poder decir cual esta mal.
Hace falta el exe de pruebas (.claude/lineas/aparte.sh) y un ffmpeg con libx264 en FNF_FFMPEG. El juego graba con `-film` (objects/platform/PlatformRecorder).
"""
import json, os, shutil, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mezclar
ROOT, FF, RATE, BAR = mezclar.ROOT, mezclar.FF, mezclar.RATE, mezclar.BAR
GOLD, WHITE, DARK = (236, 190, 72), (240, 240, 245), (14, 12, 20)


def slashes(path):
    return os.path.abspath(path).replace('\\', '/')


def unpack(work, name):
    """De los fotogramas seguidos (`todo.raw`, sin comprimir y boca abajo) a un JPG cada uno."""
    folder = os.path.join(work, name)
    raw = os.path.join(folder, 'todo.raw')
    if not os.path.isfile(raw): return
    wide, high = open(os.path.join(folder, 'medidas.txt')).read().split()
    subprocess.run([FF, '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgba', '-s', wide + 'x' + high, '-r', '30', '-i', raw, '-vf', 'vflip,format=yuvj420p', '-q:v', '3', '-threads', '8',
                    '-fps_mode', 'passthrough', os.path.join(folder, 'f%05d.jpg')], check=True)
    os.remove(raw)
    times = rows(work, name)
    print(name, len(times), 'fotogramas,', round(len(times) * 1000 / max(1, times[-1][0] - times[0][0]), 1), 'por segundo', flush=True)


def record(guide, work, only):
    names = [name for name in guide['tomas'] if not only or name in only]
    pairs, free = [], None
    for name in names:  # `"sola": true`: sin otra al lado (el danmaku no pasa de 1/30 s por fotograma: por debajo de 30 iria lento)
        if guide['tomas'][name].get('sola'): pairs.append([name])
        elif free is None: pairs.append(free := [name])
        else:
            free.append(name)
            free = None
    for pair in pairs:  # y se comprimen antes de seguir: sin comprimir son 200 MB por segundo
        call = [shutil.which('bash'), '.claude/lineas/carriles.sh']
        for name in pair:
            take, frames = guide['tomas'][name], os.path.join(work, name)
            shutil.rmtree(frames, ignore_errors=True)
            since, seconds = take.get('desde', 0), take['segundos']
            args = '%s -mute -raymond-pc Sam -film %s %s %s -recsound %s' % (take['args'], slashes(frames), since, seconds, slashes(frames + '.sonidos.txt'))
            call += ['v_%s|%s|%d' % (name, args, since + seconds + 25), '--']
        subprocess.run(call[:-1], cwd=ROOT, env=dict(os.environ, VIEJO='1'), stdin=subprocess.DEVNULL)
        for name in pair: unpack(work, name)


def rows(work, name):
    with open(os.path.join(work, name, 'horas.txt'), encoding='utf-8') as file:
        return [(float(b[0]), float(b[2]), b[3]) for b in (line.split() for line in file) if len(b) > 3]


def sheet(work, name, target, since, until, every):
    times = rows(work, name)
    start = times[0][0]
    until = min(until, (times[-1][0] - start) / 1000)
    shots, at = [], 0
    while since <= until:
        while at + 1 < len(times) and times[at + 1][0] - start <= since * 1000: at += 1
        img = Image.open(os.path.join(work, name, 'f%05d.jpg' % (at + 1))).resize((384, 216))
        d = ImageDraw.Draw(img)
        d.rectangle((0, 0, 383, 17), fill=DARK)
        d.text((4, 0), '%s %.1f  c%.1f %s' % (name, since, times[at][1] / 1000, times[at][2]), font=mezclar.font(12), fill=GOLD)
        shots.append(img)
        since += every
    wide = 6
    page = Image.new('RGB', (wide * 386, (len(shots) + wide - 1) // wide * 218))
    for i, img in enumerate(shots): page.paste(img, (i % wide * 386, i // wide * 218))
    page.save(target)
    print(target, len(shots), 'fotos;', round((times[-1][0] - start) / 1000, 1), 's,', len(times), 'fotogramas')


def encode(video, target, sound, strip, seconds):
    raw = target + '.f32'
    sound.astype(np.float32).tofile(raw)
    subprocess.run([FF, '-v', 'error', '-y', *video, '-loop', '1', '-i', strip, '-f', 'f32le', '-ac', '2', '-ar', str(RATE), '-i', raw, '-filter_complex',
                    '[0:v]fps=30,scale=1280:720,setsar=1,pad=1280:%d[a];[a][1:v]overlay=0:720,format=yuv420p[v]' % (720 + BAR), '-map', '[v]', '-map', '2:a', '-r', '30', '-c:v', 'libx264',
                    '-preset', 'veryfast', '-crf', '24', '-threads', '3', '-c:a', 'aac', '-b:a', '128k', '-t', '%.3f' % seconds, target], check=True)
    os.remove(raw)


def card(part, target):
    img = Image.new('RGB', (1280, 720), DARK)
    d = ImageDraw.Draw(img)
    d.text((80, 70), part['cartel'], font=mezclar.font(46), fill=GOLD)
    y = 160
    for line in part['lineas']:
        d.text((80, y), line, font=mezclar.font(24), fill=WHITE)
        y += 36
    img.save(target)


def assemble(guide, work, target, only):
    out = os.path.join(work, 'partes')
    os.makedirs(out, exist_ok=True)
    number, jobs, index, at = 0, [], [], 0.0
    for part in guide['partes']:
        if 'cancion' in part:  # el corte, en segundos de la cancion: la carga no siempre tarda lo mismo
            times = [row for row in rows(work, part['clip']) if row[2].startswith('PlayState')]
            start = rows(work, part['clip'])[0][0]
            part['corte'] = [(next(row[0] for row in times if row[1] >= second * 1000) - start) / 1000 for second in part['cancion']]
    for i, part in enumerate(guide['partes']):
        if 'cartel' in part: seconds = part['segundos']
        else:
            seconds = part['corte'][1] - part['corte'][0]
            if not part.get('sigue'):
                number += 1
                index.append((at, number, part['titulo']))
        jobs.append((i, part, number, seconds))
        at += seconds

    def make(job):
        i, part, n, seconds = job
        piece = os.path.join(out, '%02d.mp4' % i)
        if only and part.get('clip') not in only and os.path.isfile(piece): return piece
        strip = os.path.join(out, '%02d.png' % i)
        if 'cartel' in part:
            card(part, strip + '.cartel.png')
            Image.new('RGB', (1280, BAR), DARK).save(strip)
            encode(['-loop', '1', '-framerate', '30', '-i', strip + '.cartel.png'], piece, np.zeros((int(seconds * RATE), 2)), strip, seconds)
            return piece
        name = part['clip']
        mezclar.strip('%d · %s' % (n, part['titulo']), part['texto']).save(strip)
        times = [row[0] for row in rows(work, name)]
        begin, k, names = times[0] + part['corte'][0] * 1000, 0, []
        for frame in range(int(seconds * 30) + 1):
            while k + 1 < len(times) and times[k + 1] <= begin + frame * 1000 / 30: k += 1
            names.append("file '%s'\nduration %f\n" % (slashes(os.path.join(work, name, 'f%05d.jpg' % (k + 1))), 1 / 30))
        listing = os.path.join(out, '%02d.txt' % i)
        with open(listing, 'w', encoding='utf-8') as file: file.write(''.join(names))
        sound = mezclar.mix(os.path.join(work, name + '.sonidos.txt'), begin, seconds)
        edge = np.minimum(1, np.minimum(np.arange(len(sound)), np.arange(len(sound))[::-1]) / (RATE * 0.12))
        encode(['-f', 'concat', '-safe', '0', '-i', listing], piece, sound * edge[:, None], strip, seconds)
        return piece

    with ThreadPoolExecutor(2) as pool: pieces = list(pool.map(make, jobs))
    listing = os.path.join(out, 'todo.txt')
    with open(listing, 'w', encoding='utf-8') as file: file.write(''.join("file '%s'\n" % slashes(p) for p in pieces))
    subprocess.run([FF, '-v', 'error', '-y', '-f', 'concat', '-safe', '0', '-i', listing, '-c', 'copy', '-movflags', '+faststart', target], check=True)
    for when, n, title in index: print('%d:%02d  %d. %s' % (when // 60, when % 60, n, title))
    print(target, '%d:%02d' % (at // 60, at % 60), round(os.path.getsize(target) / 1e6, 1), 'MB')


if __name__ == '__main__':
    what = sys.argv[1]
    if what == 'lamina':
        rest = [float(x) for x in sys.argv[5:]]
        sheet(sys.argv[2], sys.argv[3], sys.argv[4], *(rest + [0, 999, 1.0][len(rest):]))
    else:
        with open(sys.argv[2], encoding='utf-8') as file: guide = json.load(file)
        os.makedirs(sys.argv[3], exist_ok=True)
        if what == 'grabar': record(guide, sys.argv[3], sys.argv[4:])
        else: assemble(guide, sys.argv[3], sys.argv[4], sys.argv[5:])
