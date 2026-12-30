"""Copia al juego la musica de la historia: los momentos de Raymond, sus dos batallas, las tiendas y el quiz (24/12/2026).

Uso:  python tools/story_music.py [clave ...] [--sin-builds]      (--sin-builds: solo en assets, si esta jugando)

La eligio el usuario escena a escena (`docs/PLAN_SUPER.md`, seccion 5). Sale de carpetas suyas, de **solo lectura**: los sonidos de sus Touhou 6 a 11, la musica
de Hero of Ice Fairy, la de Drunken Goddess Reflux y los mods de D:/fnf-mods. La pasa a OGG con el ffmpeg de Krita a un volumen medio parecido al de lo que ya
sonaba en cada sitio, apunta su bucle en `music/loops.json` y la copia a las builds que existan. La velocidad de las lentas la pone el juego (`RaymondState.MUSIC`).
"""
import glob
import json
import os
import re
import shutil
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from check_sounds import measure  # noqa: E402
from mods_root import mod_dir  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MUSIC = os.path.join(ROOT, 'assets', 'shared', 'music')
LOOPS = os.path.join(MUSIC, 'loops.json')
DOWNLOADS = os.path.expanduser('~/Downloads')
TOUHOU = os.path.join(DOWNLOADS, 'sonidos-touhou-06-a-11')
ICE = os.path.join(DOWNLOADS, 'musica-hero-of-ice-fairy')
FFMPEG = 'C:/Program Files/Krita (x64)/bin/ffmpeg.exe'
TALK = -18.0  # como el tema de la tienda de Gaster
FIGHT = -16.0  # como los demas danmakus
MAX_PEAK = -0.5


def th(game, track):
    path = glob.glob(os.path.join(TOUHOU, 'TH%s-*' % game, 'musica', track + '-*.ogg'))[0]
    folder = os.path.basename(os.path.dirname(os.path.dirname(path)))
    with open(os.path.join(TOUHOU, 'bucles.json'), encoding='utf-8') as f:
        return path, json.load(f)[folder][os.path.splitext(os.path.basename(path))[0]]['bucle_ms']


def ice(name, loop=0):
    return os.path.join(ICE, name + '.ogg'), loop


def mod(name):
    folder, rest = name.split('/', 1)
    return os.path.join(mod_dir(folder), rest + '.ogg'), 0


def tracks():
    """clave -> (archivo o archivos seguidos, bucle en ms, volumen medio)"""
    return {
        'raymond/keycard': (*th('11', '08'), TALK),  # Heartfelt Fancy
        'raymond/bet': (*mod('whitty-x-pansion/shared/music/whitty/talkingSmackTension'), TALK),
        'raymond/curse': (*mod('doki-doki-takeover-plus/assets/shared/music/ghost'), TALK),
        'raymond/castle_mid': (*th('09', '17'), TALK),  # Mound where the Flowers Reflect ~ Mound of Shigan
        'raymond/castle_late': (*th('11', '14'), TALK),  # Last Remote
        'raymond/after': (*ice('persecucion/persecucion-viento'), TALK - 4),
        'raymond/seventh': (*mod('hex-v3/hex/gameplay/hex/story/music/glitcherSuspense'), TALK),
        'raymond/code': (*th('06', '09'), TALK),  # Locked Girl
        # despues de Broken Reality y despues de Unbeatable (el usuario, 30/12/2026: distintas de la de siempre)
        'raymond/after_reality': (*th('10', '04'), TALK),  # The Road of the Misfortune God ~ Dark Road
        'raymond/after_unbeatable': (*th('09', '14'), TALK),  # Higan Retour ~ Riverside View
        'raymond/before_song': (*ice('persecucion/persecucion-de-p1-a-p2-a'), TALK),
        'raymond/good_end': (*ice('finales/finales-siesta-de-primavera'), TALK),
        'raymond/fall': (*mod('vs-sonic-exe/assets/shared/music/minigame/thevalley/thevalley'), TALK),
        # el teatro de MariSAD en W14 (28/12/2026), elegidas por el: antes de empezar, la del hub de Power Star Archives (34 compases a 130, sin el silencio del final); y dibujando, CACO_PHONY (el, 29/12; probe tambien 2MUCH2BEAR, de la misma carpeta)
        'raymond/show_before': (mod('power-star-archives/assets/music/Floor1')[0], None, TALK),
        **{'raymond/' + key: (os.path.join(DOWNLOADS, 'musica-caco-phony-y-2much2bear', 'CACO_PHONY.ogg'), None, FIGHT) for key in ('show', 'show_end')},
        # W13 antes del incendio (el, 26/12/2026). La parte -b de su juego es el final de esta: entera una vez y luego desde ahi; cada vuelta, 46,897 s (68 pulsos a 87)
        'overworld/world13_cold': (*ice('aldea-silenciosa/aldea-silenciosa-a', 46888.8), TALK, 93.7931),
        'danmaku/raymond1_boss': (*th('07', '18'), FIGHT),  # Necrofantasia
        'danmaku/raymond2_boss': (*ice('reimu/reimu-preludio', 80300), FIGHT),
        # los doce niveles de plataformas, elegidas por el el 25/12/2026 y, seis de ellas, otra vez el 26/12
        **{'platform/' + level: (*song, TALK) for level, song in PLATFORMS().items()},
        # las que entran a mitad de nivel (26/12/2026): las carreras contra MariSAD, su tema de siempre; y el incendio de Cataclysm, el de Utsuho (el 26/12; antes, el de Mokou)
        'platform/hakurei_race': (*th('08', '10'), FIGHT),  # Love-Colored Master Spark
        'platform/marisad_boss': (*th('09', '03'), FIGHT),  # la pelea contra MariSAD en el Black Switch (27/12/2026): Oriental Dark Flight
        'platform/cataclysm_fire': (*th('11', '13'), FIGHT),  # Solar Sect of Mystic Wisdom ~ Nuclear Fusion
        'shops/femme': (os.path.join(DOWNLOADS, FEMME), 0, TALK),
        'shops/tetoling': (*ice('rabbit-time/rabbit-time-bucle-a', 1230), TALK),
        'shops/spongephanes': (*mod(PHANES), TALK),
        'shops/quiz': ([ice('gran-altar-hakurei/gran-altar-hakurei-nuevo-juego-recreativo-bucle-' + p)[0] for p in 'ab'], None, TALK),
    }


CACO = lambda bar: 5.278 + bar * 240 / 151  # el compas `bar` de CACO_PHONY: a 151, y el 0 es donde arranca
# Canciones con final propio: (desde, vuelta, fin, cola, fundido) en segundos. Se quita lo de antes de `desde` y, al llegar a `fin`, sigue el trozo que empieza en `vuelta` (`cola` segundos, para que el
# corte del archivo no caiga en la union). Sin fundido, lo que queda sonando tras `fin` se mezcla entero: es para un final que ya se apaga. Con fundido, se pasa de uno a otro en ese tiempo.
# Floor1: 34 compases a 130. CACO_PHONY: el ultimo estribillo (compas 60) repite el primero, asi que tras sus ocho primeros compases sigue por el noveno del primero. Lo de despues, con su paron y su
# remate, es `show_end`: DrawingShowState lo pone al acabar los dibujos
SEAMS = {'raymond/show_before': (0, 0, 34 * 240 / 130, 1, 0), 'raymond/show': (CACO(-1), CACO(8), CACO(68), 1, .012), 'raymond/show_end': (CACO(70), None, 125.9, 0, 0)}


def PLATFORMS():
    return {
        'w1': th('09', '02'),  # Spring Lane ~ Colorful Path
        'w2': ice('koishi-camino/koishi-camino'),
        'w4': th('11', '06'),  # Walking the Streets of a Former Hell
        'w5': ice('remilia/remilia-bucle-a'),
        'w8': th('09', '10'),  # White Flag of Usa Shrine
        'w9': ice('doremy/doremy-bucle-a'),
        'w10': th('11', '05'),  # Green-Eyed Jealousy
        'wl': mod('vs-sonic-exe/assets/exe/music/parallax'),
        'uprising': mod('friday-night-dustin/mods/dustin/music/gameovers/avulsion'),
        'cataclysm': ice('persecucion/persecucion-part2-bucle-a'),
        'chaos': mod('vs-sonic-exe/contents/DEVOID/music/deathSongs/hollow'),
        'hakurei': mod('hakurei-ii/music/petal_drift'),
    }


FEMME = 'sonidos-drunken-goddess-reflux/musica/flac/bgm120.flac'
PHANES = 'bikini-horrors/mods/bikini-horrors/music/gnomes_garden'


def run(args, data=None):
    return subprocess.run([FFMPEG, '-hide_banner'] + args, input=data, capture_output=True).stderr.decode('utf-8', 'replace')


def length(path):
    h, m, s = re.search(r'Duration: (\d+):(\d+):([\d.]+)', run(['-i', path])).groups()
    return int(h) * 3600 + int(m) * 60 + float(s)


def make(item):
    key, (src, loop, target, *cut) = item  # `cut`: segundos, para quitar el silencio del final
    files = src if isinstance(src, list) else [src]
    seam = SEAMS.get(key)
    if loop is None and not seam:  # la segunda parte es lo que se repite
        loop = length(files[0]) * 1000
    inputs = [a for f in files for a in ('-i', f)]
    joined = '%sconcat=n=%d:v=0:a=1,' % (''.join('[%d:a]' % i for i in range(len(files))), len(files)) if len(files) > 1 else '[0:a]'
    text = run(inputs + ['-filter_complex', joined + 'volumedetect', '-f', 'null', '-'])
    mean = float(text.split('mean_volume:')[1].split('dB')[0])
    peak = float(text.split('max_volume:')[1].split('dB')[0])
    gain = min(target - mean, MAX_PEAK - peak)
    out = os.path.join(MUSIC, *key.split('/')) + '.ogg'
    os.makedirs(os.path.dirname(out), exist_ok=True)
    data = None
    if seam:  # muestra a muestra: con los filtros de ffmpeg se colaban 9 ms de silencio en la costura
        wave = np.frombuffer(subprocess.run([FFMPEG, '-v', 'error', '-i', files[0], '-ac', '2', '-ar', '44100', '-f', 'f32le', '-'], capture_output=True).stdout, np.float32).reshape(-1, 2)
        start, back, end, tail, fade = (None if s is None else round(s * 44100) for s in seam)
        again = wave[:0]
        if back is not None:
            again = wave[back:back + tail].copy()
            ring = wave[end:end + (fade or tail)]
            if fade:
                again[:fade] *= np.linspace(0, 1, fade, dtype=np.float32)[:, None]
                ring = ring * np.linspace(1, 0, fade, dtype=np.float32)[:, None]
            again[:len(ring)] += ring
        data = np.concatenate([wave[start:end], again]).tobytes()
        inputs, joined = ['-f', 'f32le', '-ar', '44100', '-ac', '2', '-i', '-'], '[0:a]'
    err = run(['-loglevel', 'error', '-y'] + inputs + ['-filter_complex', joined + 'volume=%.2fdB,aresample=44100' % gain, '-ac', '2'] + (['-t', str(cut[0])] if cut else []) + ['-c:a', 'vorbis', '-strict', '-2',
               '-b:a', '160k', out], data)
    if err.strip():
        sys.exit(key + ': ' + err)
    if seam:  # con lo que suena en el juego: el codificador se come los ultimos 23 ms
        loop = 0 if back is None else (measure(out)[2] - (end - back)) / 44.1
    return key, round(loop, 1), out, '%-24s %6.1f s, bucle desde %6.2f s, %+.1f dB, %d KB' % (key, length(out), loop / 1000, gain, os.path.getsize(out) // 1024)


def main(wanted):
    todo = tracks()
    if wanted:
        todo = {k: v for k, v in todo.items() if k in wanted}
    with ThreadPoolExecutor(6) as pool:
        made = list(pool.map(make, todo.items()))
    with open(LOOPS, encoding='utf-8') as f:
        loops = json.load(f)
    for key, loop, _out, line in made:
        print(line)
        loops.pop(key, None)
        if loop > 0:
            loops[key] = loop
    with open(LOOPS, 'w', encoding='utf-8', newline='\n') as f:
        json.dump(dict(sorted(loops.items())), f, indent='\t')
        f.write('\n')
    for build in () if '--sin-builds' in sys.argv else ('debug', 'release'):
        music = os.path.join(ROOT, 'export', build, 'windows', 'bin', 'assets', 'shared', 'music')
        if not os.path.isdir(music):
            continue
        for key, _loop, out, _line in made:
            dest = os.path.join(music, *key.split('/')) + '.ogg'
            os.makedirs(os.path.dirname(dest), exist_ok=True)
            shutil.copyfile(out, dest)
        shutil.copyfile(LOOPS, os.path.join(music, 'loops.json'))


if __name__ == '__main__':
    main([a for a in sys.argv[1:] if a != '--sin-builds'])
