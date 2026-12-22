"""Saca de Touhou 11 (la copia del usuario, solo lectura) el «tic» del reloj de las cartas del danmaku (22/12/2026, punto 28).

Uso:  python -I tools/ports/touhou_danmaku_th11.py

Los efectos van como .wav dentro de th11.dat (formato THA1, tools/ports/thdat.py). Se pasan a OGG Vorbis con el ffmpeg de Krita a
assets/shared/sounds/danmaku/ y se copian a las builds que existan. `timeout` suena en cada segundo de los ultimos 10 s de un ataque y
`timeout2` en los 3 ultimos (como en el juego; antes `timeout` era el de Touhou 10, de touhou_sfx.py). La musica del game over
(`danmaku/game_over`) sale de touhou_music.py.
"""
import os
import shutil
import subprocess
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import thdat  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, 'assets', 'shared', 'sounds', 'danmaku')
BUILDS = [os.path.join(ROOT, 'export', b, 'windows', 'bin', 'assets', 'shared', 'sounds', 'danmaku') for b in ('debug', 'release')]
GAME = os.path.expanduser('~/Documents/Touhou Lib/Touhou Danmakus/TH11 ~ Subterranean Animism')
FFMPEG = 'C:/Program Files/Krita (x64)/bin/ffmpeg.exe'

SOUNDS = {'timeout': 'se_timeout.wav', 'timeout2': 'se_timeout2.wav'}


def main():
    raw = open(os.path.join(GAME, 'th11.dat'), 'rb').read()
    entries = {e[0].lower(): e for e in thdat.th95_entries(raw)}
    os.makedirs(OUT, exist_ok=True)
    for name, src in SOUNDS.items():
        data = thdat.th95_read(raw, entries[src])
        tmp = tempfile.NamedTemporaryFile(suffix='.wav', delete=False)
        tmp.write(data)
        tmp.close()
        dst = os.path.join(OUT, name + '.ogg')
        subprocess.run([FFMPEG, '-y', '-hide_banner', '-loglevel', 'error', '-i', tmp.name, '-ac', '2',
                        '-c:a', 'vorbis', '-strict', '-2', '-b:a', '128k', dst], check=True)
        os.remove(tmp.name)
        print('%-9s <- %s' % (name, src))
    for build in BUILDS:
        if os.path.isdir(os.path.dirname(build)):
            os.makedirs(build, exist_ok=True)
            for name in SOUNDS:
                shutil.copy(os.path.join(OUT, name + '.ogg'), build)


if __name__ == '__main__':
    main()
