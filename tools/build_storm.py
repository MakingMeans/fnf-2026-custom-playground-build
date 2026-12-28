"""Los sonidos de los truenos de W14 (source/objects/map/MapStorm.hx) y el del tablon que cae en W12 (source/objects/BridgeFall.hx).

    python tools/build_storm.py

  assets/shared/sounds/overworld/thunder_near.ogg       el trueno de Super Mario World, siempre ese (el, 28/12/2026), del mapa de Mario's Madness
  assets/shared/sounds/overworld/thunder_far.ogg        el mismo, mas lento y sin agudos: lejano
  assets/shared/sounds/overworld/plank.ogg              el bloque que se rompe, de Bad Day (Mario's Madness), mas grave

Los de la primera version eran sintetizados y casi todo grave: en unos altavoces pequenos no se oian (25/12/2026). El trueno tiene que oirse fuerte sin bajar
la musica (el usuario, 25/12): se aprieta contra el tope y queda unos 8 dB por encima de la de W14.
"""
import os
import subprocess

from mods_root import MODS

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'assets', 'shared', 'sounds', 'overworld')
MM = os.path.join(MODS, 'marios-madness-v2', 'assets', 'shared', 'sounds')
FFMPEG = r'C:\Program Files\Krita (x64)\bin\ffmpeg.exe'


def make(name, source, chain):
    path = os.path.join(OUT, name + '.ogg')
    subprocess.run([FFMPEG, '-y', '-v', 'error', '-i', source, '-af', chain, '-ar', '44100', '-ac', '2', '-c:a', 'vorbis', '-strict', '-2', '-q:a', '5', path], check=True)
    print(name, os.path.getsize(path) // 1024, 'KB')


#: subirlo mucho y recortar los picos
LOUD = 'volume=5,alimiter=limit=0.95:attack=1:release=25:level=0,volume=1.32'


def main():
    make('thunder_near', os.path.join(MM, 'smw_thunder1.ogg'), LOUD)
    make('thunder_far', os.path.join(MM, 'smw_thunder1.ogg'), 'aresample=44100,asetrate=31752,aresample=44100,lowpass=f=1100,%s,afade=t=in:d=0.25' % LOUD)
    make('plank', os.path.join(MM, 'bad-day', 'smw_break_block.ogg'), 'aresample=44100,asetrate=35280,aresample=44100,volume=2.2')


if __name__ == '__main__':
    main()
