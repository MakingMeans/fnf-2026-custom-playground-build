"""Saca de Touhou 10 (la copia del usuario) los efectos de sonido del minijuego danmaku (pedido del 05/12/2026).

Uso:  python tools/ports/touhou_sfx.py

Los efectos van como .wav dentro de th10.dat (formato THA1, tools/ports/thdat.py). Se pasan a OGG Vorbis con el ffmpeg
de Krita a assets/shared/sounds/danmaku/<nombre>.ogg (los nombres que usa states/DanmakuState.hx) y se copian a las
builds que existan. Sustituyen a los sintetizados de tools/build_danmaku.py, que solo escribe un sonido si falta.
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
GAME = os.path.expanduser('~/Documents/Touhou Lib/Touhou Danmakus/TH10 ~ Mountain of Faith')
DAT = 'th10.dat'
FFMPEG = 'C:/Program Files/Krita (x64)/bin/ffmpeg.exe'

# nombre en el juego -> archivo de Touhou 10
SOUNDS = {
    'shot': 'se_plst00.wav',         # disparo de BF
    'damage': 'se_damage00.wav',     # impacto en el jefe
    'boss_hit_low': 'se_damage01.wav',  # impacto con la vida del ataque casi acabada
    'kill': 'se_enep00.wav',         # enemigo derribado / ataque del jefe vencido
    'graze': 'se_graze.wav',         # roce
    'bullet': 'se_tan00.wav',        # disparo de balas
    'item': 'se_item00.wav',         # objeto recogido
    'power': 'se_powerup.wav',       # sube un nivel de poder
    'death': 'se_pldead00.wav',      # BF alcanzado
    'bomb': 'se_slash.wav',          # bomba
    'spell': 'se_cat00.wav',         # declaracion de una carta de hechizo
    'capture': 'se_cardget.wav',     # hechizo capturado (bono)
    'timeout': 'se_timeout.wav',     # ultimos segundos del ataque
    'boss_die': 'se_enep01.wav',     # jefe derrotado
    # los menus del minijuego usan los sonidos de Touhou Tales of Danmaku (tools/ports/tales_of_danmaku.py)
}


def main():
    raw = open(os.path.join(GAME, DAT), 'rb').read()
    entries = {e[0].lower(): e for e in thdat.th95_entries(raw)}
    os.makedirs(OUT, exist_ok=True)
    for name, src in SOUNDS.items():
        data = thdat.th95_read(raw, entries[src])
        tmp = tempfile.NamedTemporaryFile(suffix='.wav', delete=False)
        tmp.write(data)
        tmp.close()
        dst = os.path.join(OUT, name + '.ogg')
        # el vorbis nativo de este ffmpeg solo hace estereo
        subprocess.run([FFMPEG, '-y', '-hide_banner', '-loglevel', 'error', '-i', tmp.name, '-ac', '2',
                        '-c:a', 'vorbis', '-strict', '-2', '-b:a', '128k', dst], check=True)
        os.remove(tmp.name)
        print('%-13s <- %s' % (name, src))
    for build in BUILDS:
        if os.path.isdir(os.path.dirname(build)):
            os.makedirs(build, exist_ok=True)
            for name in SOUNDS:
                shutil.copyfile(os.path.join(OUT, name + '.ogg'), os.path.join(build, name + '.ogg'))
            print('->', build)


if __name__ == '__main__':
    main()
