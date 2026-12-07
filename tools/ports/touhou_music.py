"""Saca de los Touhou del usuario las musicas del mapa, del menu principal y de los codigos (pedido del 05/12/2026).

Uso:  python tools/ports/touhou_music.py [--force]

Los juegos (los suyos, en Documents/Touhou Lib) guardan la musica en thbgm.dat: PCM crudo a 44100 Hz, todas las pistas
seguidas. Donde empieza cada una, su intro y su largo vienen en thbgm.fmt, dentro del .dat del juego (cifrado:
tools/ports/thdat.py). Cada pista es intro + un bucle; el juego vuelve al punto de bucle al acabar, y aqui igual:
assets/shared/music/loops.json guarda ese punto (en ms) y backend/MusicLoops.hx se lo pone a la musica que suene.

Que pista es cada una sale del musiccmt.txt de cada juego (la sala de musica):
  th07_01  Perfect Cherry Blossom, No.1  "Mystic Dream ~ Snow or Cherry Petal" (titulo)  -> mapa del mundo 1
  th10_02  Mountain of Faith, No.1       "Sealed Gods" (titulo)                         -> mapa del mundo 2 (el bosque)
  th08_01  Imperishable Night, No.1      "Eternal Night Vignette ~ Eastern Night" (titulo) -> mundo de las estrellas
  th11_00  Subterranean Animism, No.1    "Awakening of the Earth Spirits" (titulo)      -> menu principal (freakyMenu)
  th09_00  Phantasmagoria of Flower View, No.1 "Flower Viewing Mound ~ Higan Retour" (titulo) -> pantalla de codigos
Temas de jefe del minijuego danmaku (music/danmaku/<jefe>):
  th10_06  Mountain of Faith, No.7     "Akutagawa Ryuunosuke's Kappa ~ Candid Friend" -> conch (castillo 1, isla)
  th10_04  Mountain of Faith, No.5     "The Dark Side of Fortune"                    -> sentinel (castillo 2, bosque)
  th07_03  Perfect Cherry Blossom, No.3 "Crystallized Silver"                       -> metronome (castillo 3, nieve)
  th08_07  Imperishable Night, No.7    "Plain Asia"                                  -> turntable (castillo 4, desierto)
  th11_05  Subterranean Animism, No.5  "Green-Eyed Jealousy"                         -> crystal (castillo 5, cueva)
  th07_09  Perfect Cherry Blossom, No.9 "Phantom Ensemble"                          -> amp (castillo 6, fortaleza)
  th11_16  Subterranean Animism, No.13 "Solar Sect of Mystic Wisdom ~ Nuclear Fusion" -> drum (castillo 7, lava)
  th08_15  Imperishable Night, No.15   "Flight of the Bamboo Cutter ~ Lunatic Princess" -> maestro (castillo de Bowser)

Las pasa a OGG Vorbis con el ffmpeg de Krita (no hay otro; solo trae el codificador vorbis nativo, experimental) a un volumen medio parecido al de las demas (-16 dB, sin
pasar de -0,5 dB de pico) y las copia a las builds que existan. Sin --force no rehace las que ya existen.
"""
import json
import os
import shutil
import struct
import subprocess
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import thdat  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
MUSIC = os.path.join(ROOT, 'assets', 'shared', 'music')
LOOPS = os.path.join(MUSIC, 'loops.json')
GAMES = os.path.expanduser('~/Documents/Touhou Lib/Touhou Danmakus')
FFMPEG = 'C:/Program Files/Krita (x64)/bin/ffmpeg.exe'
TARGET_MEAN = -16.0
MAX_PEAK = -0.5

# (carpeta del juego, su .dat, formato del .dat, pista, clave de musica en el juego)
TRACKS = [
    ('TH07 ~ Perfect Cherry Blossom', 'Th07.dat', 'th07', 'th07_01.wav', 'overworld/world1'),
    ('TH10 ~ Mountain of Faith', 'th10.dat', 'th95', 'th10_02.wav', 'overworld/world4'),
    ('TH08 ~ Imperishable Night', 'th08.dat', 'th08', 'th08_01.wav', 'overworld/star_world'),
    ('TH11 ~ Subterranean Animism', 'th11.dat', 'th95', 'th11_00.wav', 'freakyMenu'),
    ('TH09 ~ Phantasmagoria of Flower View', 'th09.dat', 'th09', 'th09_00.wav', 'codes'),
    # temas de jefe para el minijuego danmaku de los castillos (states/DanmakuState.hx, data/danmaku/<jefe>.json)
    ('TH10 ~ Mountain of Faith', 'th10.dat', 'th95', 'th10_06.wav', 'danmaku/conch'),
    ('TH10 ~ Mountain of Faith', 'th10.dat', 'th95', 'th10_04.wav', 'danmaku/sentinel'),
    ('TH07 ~ Perfect Cherry Blossom', 'Th07.dat', 'th07', 'th07_03.wav', 'danmaku/metronome'),
    ('TH08 ~ Imperishable Night', 'th08.dat', 'th08', 'th08_07.wav', 'danmaku/turntable'),
    ('TH11 ~ Subterranean Animism', 'th11.dat', 'th95', 'th11_05.wav', 'danmaku/crystal'),
    ('TH07 ~ Perfect Cherry Blossom', 'Th07.dat', 'th07', 'th07_09.wav', 'danmaku/amp'),
    ('TH11 ~ Subterranean Animism', 'th11.dat', 'th95', 'th11_16.wav', 'danmaku/drum'),
    ('TH08 ~ Imperishable Night', 'th08.dat', 'th08', 'th08_15.wav', 'danmaku/maestro'),
]


def read_fmt(game_dir, dat_name, kind):
    raw = open(os.path.join(game_dir, dat_name), 'rb').read()
    if kind == 'th07':
        entries = thdat.th07_entries(raw)
        read = lambda e: thdat.th07_read(raw, e)
    elif kind == 'th95':
        entries = thdat.th95_entries(raw)
        read = lambda e: thdat.th95_read(raw, e)
    else:
        entries = thdat.th08_entries(raw)
        read = lambda e: thdat.th08_read(raw, e, kind)
    entry = next(e for e in entries if e[0].lower() == 'thbgm.fmt')
    return thdat.fmt_tracks(read(entry))


def find_file(folder, name):
    for f in os.listdir(folder):
        if f.lower() == name.lower():
            return os.path.join(folder, f)
    raise FileNotFoundError(os.path.join(folder, name))


def volume(path):
    out = subprocess.run([FFMPEG, '-hide_banner', '-i', path, '-af', 'volumedetect', '-f', 'null', '-'],
                         capture_output=True, text=True).stderr
    mean = float(out.split('mean_volume:')[1].split('dB')[0])
    peak = float(out.split('max_volume:')[1].split('dB')[0])
    return mean, peak


def extract(game, dat_name, kind, track, key, loops):
    game_dir = os.path.join(GAMES, game)
    info = next(t for t in read_fmt(game_dir, dat_name, kind) if t[0] == track)
    _name, offset, intro, total, rate = info
    with open(find_file(game_dir, 'thbgm.dat'), 'rb') as f:
        f.seek(offset)
        pcm = f.read(total)
    out = os.path.join(MUSIC, *key.split('/')) + '.ogg'
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, 'track.wav')
        with open(wav, 'wb') as w:
            w.write(b'RIFF' + struct.pack('<I', 36 + len(pcm)) + b'WAVEfmt ' +
                    struct.pack('<IHHIIHH', 16, 1, 2, rate, rate * 4, 4, 16) + b'data' + struct.pack('<I', len(pcm)))
            w.write(pcm)
        mean, peak = volume(wav)
        gain = min(TARGET_MEAN - mean, MAX_PEAK - peak)
        subprocess.run([FFMPEG, '-hide_banner', '-loglevel', 'error', '-y', '-i', wav, '-af', 'volume=%.2fdB' % gain,
                        '-c:a', 'vorbis', '-strict', '-2', '-b:a', '192k', out], check=True)
    loops[key] = round(intro / (rate * 4) * 1000, 1)
    print('%-22s %s  %.1f s (bucle desde %.2f s), %+.1f dB' % (key, track, total / (rate * 4), loops[key] / 1000, gain))
    return out


def main(args):
    force = '--force' in args
    loops = {}
    if os.path.exists(LOOPS):
        with open(LOOPS, encoding='utf-8') as f:
            loops = json.load(f)
    made = []
    for game, dat_name, kind, track, key in TRACKS:
        out = os.path.join(MUSIC, *key.split('/')) + '.ogg'
        if not force and os.path.exists(out) and key in loops:
            print('ya esta: ' + key)
            continue
        made.append((key, extract(game, dat_name, kind, track, key, loops)))
    with open(LOOPS, 'w', encoding='utf-8', newline='\n') as f:
        json.dump(dict(sorted(loops.items())), f, indent='\t')
        f.write('\n')

    for build in ('debug', 'release'):
        music = os.path.join(ROOT, 'export', build, 'windows', 'bin', 'assets', 'shared', 'music')
        if not os.path.isdir(music):
            continue
        for key, path in made:
            dest = os.path.join(music, *key.split('/')) + '.ogg'
            os.makedirs(os.path.dirname(dest), exist_ok=True)
            shutil.copyfile(path, dest)
        shutil.copyfile(LOOPS, os.path.join(music, 'loops.json'))
        print('-> ' + music)


if __name__ == '__main__':
    main(sys.argv[1:])
