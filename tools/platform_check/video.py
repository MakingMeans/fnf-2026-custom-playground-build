"""Un video corto de cada nivel de plataformas, jugado solo con las soluciones de check.py, sin ventanas y sin que suene:

    python tools/platform_check/video.py [nivel ...] [--work <carpeta>] [--sin-grabar] [--sufijo _algo]

Con --sufijo, los videos salen con ese final en el nombre (w1_walljump.mp4) y no pisan los de antes.

Necesita el exe de pruebas compilado (.claude/lineas/aparte.sh), que no haya cambiado el movimiento desde check.py, y un ffmpeg con libx264 en FNF_FFMPEG
(el de Krita no lo trae).
Deja los videos en .claude/pruebas/plataformas_videos/ y los fotogramas en la carpeta de trabajo (por defecto, una temporal que se borra).
El juego graba sus fotogramas (objects/platform/PlatformRecorder) y apunta lo que suena (-recsound); el sonido y el rotulo los pone tools/video/mezclar.py.
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
DEMOS = os.path.join(ROOT, '.claude', 'plataformas')
OUT = os.path.join(ROOT, '.claude', 'pruebas', 'plataformas_videos')
FFMPEG = os.environ.get('FNF_FFMPEG', '')
NAMES = {'w1': 'W1 · interruptor amarillo', 'w2': 'W2 · interruptor verde', 'w4': 'W4 · interruptor rojo', 'w5': 'W5 · interruptor azul',
         'w8': 'W8 · interruptor naranja', 'w9': 'W9 · interruptor morado', 'w10': 'W10 · interruptor marrón', 'wl': 'Lost World · interruptor negro',
         'test_boss': 'La pelea contra MariSAD (Black Switch)', 'test_engine': 'Prueba · el motor de The Uprising', 'test_fire': 'Prueba · el incendio de Cataclysm', 'test_bridge': 'Prueba · el puente de World of Chaos',
         'uprising': 'The Uprising', 'cataclysm': 'Cataclysm (con el interruptor negro)', 'chaos': 'World of Chaos', 'hakurei': 'Hakurei II'}

# lo que se ve en cada uno (el rotulo del video, para el usuario)
TEXTS = {'w1': 'Nuevo: salto en la pared. El primer pozo tiene suelo; se sube de pared en pared. Y las nubes azules.', 'w2': 'El suelo que solo se pisa una vez y los bloques que se caen.',
         'w4': 'Bloques que arrancan, suelo que se rompe y, nuevo, una chimenea sobre la lava (salto en la pared).', 'w5': 'Interruptores que abren compuertas, en tres pisos, y muelles de pared.',
         'w8': 'Burbujas que disparan a BF y nubes rosas de un solo uso.', 'w9': 'El viento, que sube o empuja, y los cristales que dan un salto más.',
         'w10': 'El bloque con flecha, que se dirige con arriba y abajo; troncos y tentáculos.', 'wl': 'Rehecho: el suelo lleva el ritmo y el cristal es el contratiempo. Al final, MariSAD.',
         'test_boss': 'Se lleva el interruptor, caen dos pilares y hay que pisarla cinco veces.', 'test_engine': 'Se cuelga de la cuerda y se encienden las trampas, que estaban apagadas.', 'test_fire': 'Tira la antorcha y el fuego persigue a BF hasta la meta.',
         'test_bridge': 'Corta el puente, BF cae a otra parte del nivel y vuelve a subir.',
         'uprising': 'Rehecho: el asalto a un castillo, con foso, montacargas, torre y almenas. Al final, la carrera contra MariSAD.', 'cataclysm': 'Rehecho: nada se queda quieto. Al final, la huida del fuego, más larga.',
         'chaos': 'Rehecho: se cae con el puente y se sube la torre por dentro, con nubes, viento, burbujas y plumas.', 'hakurei': 'Rehecho: cada sala junta dos cosas ya sabidas. Al final, la segunda carrera contra MariSAD.'}


def slashes(path):
    return os.path.abspath(path).replace('\\', '/')


def record(level, work, demo=None, extra=''):
    """`demo`: la solucion (si no, la del nivel); `extra`: mas argumentos para el juego (-platform-file, un nivel de pruebas)."""
    frames, log = os.path.join(work, level + '.frames'), os.path.join(work, level + '.sonidos.txt')
    demo = demo or os.path.join(DEMOS, level + '.json')
    with open(demo, encoding='utf-8') as file: data = json.load(file)
    # grabando, el juego va mas despacio que de verdad (lo que se ve se rehace por pasos, abajo): margen de sobra, que al pasar el nivel se cierra solo
    steps, race = len(data['acts']) * data['hold'], demo.replace('.json', '_carrera.json')
    if os.path.isfile(race):  # detras va la carrera, con su solucion: sin contarla, el video se cortaba a mitad (29/12/2026)
        with open(race, encoding='utf-8') as file: lap = json.load(file)
        steps += len(lap['acts']) * lap['hold'] + 60 * 60  # y la escena
    most = int(steps / 10) + 30  # hay niveles que grabando van a 11 pasos por segundo
    args = '-platform %s -platform-solid %s -platform-demo %s -platform-record %s %d -recsound %s -raymond-pc Sam %s' % (
        level, 'black' if level == 'cataclysm' else '-', slashes(demo), slashes(frames), most, slashes(log), extra)
    done = subprocess.run([shutil.which('bash'), '.claude/lineas/carriles.sh', 'plataformas_v_%s|%s|%d' % (level, args, most + 40)], cwd=ROOT,
                          env=dict(os.environ, VIEJO='1'), stdin=subprocess.DEVNULL, capture_output=True, text=True, encoding='utf-8', errors='replace')
    print(level, (done.stdout.strip().splitlines() or [done.stderr[-300:]])[-1], flush=True)


def clock(times, steps):
    """La hora de cada fotograma contada en pasos del juego (60 por segundo): grabando va a unos 45, y por el reloj el video saldria a camara lenta.
    Con el juego parado (carteles, menus) o al reaparecer cuenta el reloj; un fotograma suelto sin paso es que guardarlo ha tardado, y no cuenta."""
    game, start = [0.0], 0  # start: el ultimo fotograma en el que avanzo
    still = [False] * len(times)
    for i in range(1, len(times) + 1):
        if i < len(times) and steps[i] == steps[start]: continue
        if times[i - 1] - times[start] > 300: still[start + 1:i] = [True] * (i - 1 - start)
        start = i
    for i in range(1, len(times)):
        moved = steps[i] - steps[i - 1]
        game.append(game[-1] + (moved * 1000 / 60 if moved > 0 else times[i] - times[i - 1] if moved < 0 or still[i] else 0))
    return [times[0] + g for g in game]


def retime(log, target, times, game):
    """Lo que sono, a las horas del video. La posicion de cada sonido se corrige lo mismo que su hora, para que la mezcla lo vea seguido."""
    drift, out = {}, []
    with open(log, encoding='utf-8') as file:
        for line in file:
            bits = line.rstrip('\r\n').split('\t')
            if bits[0] == 'S' or len(bits) < 6:
                out.append(line.rstrip('\r\n'))
                continue
            now = float(bits[0])
            at = now + float(np.interp(now, times, [g - t for g, t in zip(game, times)]))
            shift = drift.setdefault((bits[1], bits[2]), now - at)
            bits[0] = '%.0f' % at
            bits[3] = '%.0f' % max(0, float(bits[3]) - ((now - at) - shift))
            out.append('\t'.join(bits))
    with open(target, 'w', encoding='utf-8') as file:
        file.write('\n'.join(out) + '\n')


def assemble(level, work, title=None, text=None, target=None, suffix=''):
    text = text or TEXTS.get(level, 'BF juega solo')
    frames = os.path.join(work, level + '.frames')
    with open(os.path.join(frames, 'horas.txt')) as file: rows = [line.split() for line in file if line.strip()]
    real = [float(row[0]) for row in rows]
    times = clock(real, [int(row[1]) for row in rows])
    log, mixed = os.path.join(work, level + '.sonidos.txt'), os.path.join(work, level + '.juego')
    os.makedirs(mixed, exist_ok=True)
    retime(log, os.path.join(mixed, level + '.sonidos.txt'), real, times)
    count = int((times[-1] - times[0]) * 30 / 1000) + 1
    listing, at = [], 0
    for k in range(count):  # el fotograma que habia en pantalla en cada treintavo de segundo
        now = times[0] + k * 1000 / 30
        while at + 1 < len(times) and times[at + 1] <= now:
            at += 1
        listing.append("file '%s'\nduration %f\n" % (slashes(os.path.join(frames, 'f%05d.jpg' % (at + 1))), 1 / 30))
    names = os.path.join(work, level + '.lista.txt')
    with open(names, 'w', encoding='utf-8') as file: file.write(''.join(listing))
    subprocess.run([FFMPEG, '-v', 'error', '-y', '-f', 'concat', '-safe', '0', '-i', names, '-frames:v', str(count), '-r', '30', '-vf', 'scale=1280:720:flags=neighbor,format=yuv420p',
                    '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '17', os.path.join(mixed, level + '.mudo.mp4')], check=True)
    with open(os.path.join(mixed, level + '.hora.txt'), 'w') as file: file.write('%.0f %d 0\n' % (times[0], count))
    notes = os.path.join(mixed, level + '.rotulos.json')
    with open(notes, 'w', encoding='utf-8') as file:
        json.dump({'titulo': title or NAMES.get(level, level), 'rotulos': [[0, text]], 'crf': 25}, file, ensure_ascii=False)
    sheet = target is None
    target = target or os.path.join(OUT, level + suffix + '.mp4')
    subprocess.run([sys.executable, os.path.join(ROOT, 'tools', 'video', 'mezclar.py'), mixed, level, target, notes], env=dict(os.environ, FNF_FFMPEG=FFMPEG), check=True)
    if not sheet:
        return
    # y doce fotos repartidas, en una lamina
    subprocess.run([FFMPEG, '-v', 'error', '-y', '-i', target, '-vf', 'select=not(mod(n\\,%d)),scale=640:-1,tile=3x4' % max(1, count // 12), '-frames:v', '1',
                    os.path.join(OUT, level + suffix + '.png')], check=True)


def main():
    if not os.path.isfile(FFMPEG):
        sys.exit('Falta FNF_FFMPEG: la ruta de un ffmpeg con libx264.')
    args = sys.argv[1:]
    work = None
    if '--work' in args:
        i = args.index('--work')
        work = args[i + 1]
        del args[i:i + 2]
    suffix = ''
    if '--sufijo' in args:
        i = args.index('--sufijo')
        suffix = args[i + 1]
        del args[i:i + 2]
    levels = [a for a in args if not a.startswith('--')] or list(NAMES)
    keep = work is not None
    work = work or tempfile.mkdtemp(prefix='plataformas_video_')
    os.makedirs(work, exist_ok=True)
    os.makedirs(OUT, exist_ok=True)
    for level in levels:
        if '--sin-grabar' not in sys.argv:
            record(level, work)
        try:
            assemble(level, work, suffix=suffix)
        except Exception as error:  # sigue con los demas
            print('FALLO', level, error, flush=True)
        if not keep:
            shutil.rmtree(os.path.join(work, level + '.frames'), ignore_errors=True)
    if not keep:
        shutil.rmtree(work, ignore_errors=True)


if __name__ == '__main__':
    main()
