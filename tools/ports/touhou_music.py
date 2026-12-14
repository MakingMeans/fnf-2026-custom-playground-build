"""Saca de los Touhou del usuario las musicas de los mundos, del menu principal, de las opciones, de los codigos y del danmaku.

Uso:  python tools/ports/touhou_music.py [--force] [clave ...]      (p. ej. overworld/world4)

Los juegos (los suyos, en Documents/Touhou Lib) guardan la musica en thbgm.dat: PCM crudo a 44100 Hz, todas las pistas
seguidas. Donde empieza cada una, su intro y su largo vienen en thbgm.fmt, dentro del .dat del juego (cifrado:
tools/ports/thdat.py). Cada pista es intro + un bucle; el juego vuelve al punto de bucle al acabar, y aqui igual:
assets/shared/music/loops.json guarda ese punto (en ms) y backend/MusicLoops.hx se lo pone a la musica que suene.
TH06 es distinto: cada pista es un wav suelto (bgm/), con el principio y el final de su bucle en un .pos de th06e_MD.DAT;
lo que el wav trae despues del final del bucle no se usa.

Que pista es cada una sale del musiccmt.txt de cada juego (la sala de musica), y su titulo va al lado en TRACKS. Las de los 19
mundos las eligio el usuario el 14/12/2026.

Las pasa a OGG Vorbis con el ffmpeg de Krita (no hay otro; solo trae el codificador vorbis nativo, experimental) a un volumen
medio parecido al de las demas (-16 dB, sin pasar de -0,5 dB de pico) y las copia a las builds que existan. Sin --force no rehace
las que ya existen; con claves, hace solo esas.
"""
import json
import os
import shutil
import struct
import subprocess
import sys
import tempfile
import wave

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import thdat  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
MUSIC = os.path.join(ROOT, 'assets', 'shared', 'music')
LOOPS = os.path.join(MUSIC, 'loops.json')
GAMES = os.path.expanduser('~/Documents/Touhou Lib/Touhou Danmakus')
FFMPEG = 'C:/Program Files/Krita (x64)/bin/ffmpeg.exe'
TARGET_MEAN = -16.0
MAX_PEAK = -0.5

TH06 = ('TH06 ~ The Embodiment of Scarlet Devil', 'th06e_MD.DAT', 'th06')
TH07 = ('TH07 ~ Perfect Cherry Blossom', 'Th07.dat', 'th07')
TH08 = ('TH08 ~ Imperishable Night', 'th08.dat', 'th08')
TH09 = ('TH09 ~ Phantasmagoria of Flower View', 'th09.dat', 'th09')
TH10 = ('TH10 ~ Mountain of Faith', 'th10.dat', 'th95')
TH11 = ('TH11 ~ Subterranean Animism', 'th11.dat', 'th95')
TH12 = ('TH12 ~ Undefined Fantastic Object', 'th12.dat', 'th12')
TH14 = ('TH14 ~ Double Dealing Character', 'th14.dat', 'th14')
TH15 = ('TH15 ~ Legacy of Lunatic Kingdom', 'th15.dat', 'th14')
TH16 = ('TH16 ~ Hidden Star in Four Seasons', 'th16.dat', 'th14')

# (juego, pista, clave de musica en el juego, numero en su sala de musica y titulo)
TRACKS = [
    # los mundos (los eligio el usuario, 14/12/2026)
    (TH16, 'th16_16.wav', 'overworld/world0', 'No.14  No More Going Through Doors'),
    (TH12, 'th12_00.wav', 'overworld/world1', 'No.2  At the Harbor of Spring'),
    (TH10, 'th10_09.wav', 'overworld/world2', 'No.10  The Primal Scene of Japan the Girl Saw'),
    (TH11, 'th11_03.wav', 'overworld/world3', 'No.4  The Bridge People No Longer Cross'),
    (TH11, 'th11_14.wav', 'overworld/world4', 'No.12  Hellfire Mantle'),
    (TH06, 'th06_11.wav', 'overworld/world5', 'No.11  Lunar Clock ~ Luna Dial'),
    (TH14, 'th14_02.wav', 'overworld/world6', 'No.2  Mist Lake'),
    (TH08, 'th08_00.wav', 'overworld/world7', 'No.2  Illusionary Night ~ Ghostly Eyes'),
    (TH16, 'th16_03.wav', 'overworld/world8', "No.3  A Midsummer Fairy's Dream"),
    (TH10, 'th10_05.wav', 'overworld/world9', 'No.6  The Gensokyo the Gods Loved'),
    (TH14, 'th14_05.wav', 'overworld/world10', 'No.5  Dullahan Under the Willows'),
    (TH16, 'th16_08.wav', 'overworld/world11', 'No.8  Illusionary White Traveler'),
    (TH15, 'th15_03.wav', 'overworld/world12', 'No.4  The Lake Reflects the Cleansed Moonlight'),
    (TH08, 'th08_18.wav', 'overworld/world13', 'No.17  Extend Ash ~ Person of Hourai'),
    (TH14, 'th14_11.wav', 'overworld/world14', 'No.10  The Shining Needle Castle Sinking in the Air'),
    (TH07, 'th07_10.wav', 'overworld/world1x', 'No.10  Eastern Mystical Dream ~ Ancient Temple'),
    (TH06, 'th06_12.wav', 'overworld/world2x', 'No.12  The Young Descendant of Tepes'),
    (TH12, 'th12_21.wav', 'overworld/world3x', 'No.17  Returning Home from the Sky ~ Sky Dream'),
    (TH12, 'th12_18.wav', 'overworld/worldl', 'No.14  UFO Romance in the Night Sky'),
    # menus
    (TH11, 'th11_00.wav', 'freakyMenu', 'No.1  Awakening of the Earth Spirits'),
    (TH09, 'th09_00.wav', 'codes', 'No.1  Flower Viewing Mound ~ Higan Retour'),
    (TH16, 'th16_01.wav', 'options', 'No.1  The Sky Where Cherry Blossoms Flutter Down'),
    # temas de jefe para el minijuego danmaku de los castillos (states/DanmakuState.hx, data/danmaku/<jefe>.json)
    (TH10, 'th10_06.wav', 'danmaku/conch', "No.7  Akutagawa Ryuunosuke's Kappa ~ Candid Friend"),
    (TH10, 'th10_04.wav', 'danmaku/sentinel', 'No.5  The Dark Side of Fortune'),
    (TH07, 'th07_03.wav', 'danmaku/metronome', 'No.3  Crystallized Silver'),
    (TH08, 'th08_07.wav', 'danmaku/turntable', 'No.7  Plain Asia'),
    (TH11, 'th11_05.wav', 'danmaku/crystal', 'No.5  Green-Eyed Jealousy'),
    (TH07, 'th07_09.wav', 'danmaku/amp', 'No.9  Phantom Ensemble'),
    (TH11, 'th11_16.wav', 'danmaku/drum', 'No.13  Solar Sect of Mystic Wisdom ~ Nuclear Fusion'),
    (TH08, 'th08_15.wav', 'danmaku/maestro', 'No.15  Flight of the Bamboo Cutter ~ Lunatic Princess'),
]


def read_fmt(game_dir, dat_name, kind):
    raw = open(os.path.join(game_dir, dat_name), 'rb').read()
    if kind == 'th07':
        entries = thdat.th07_entries(raw)
        read = lambda e: thdat.th07_read(raw, e)
    elif kind in thdat.TH95_PARAMS:
        entries = thdat.th95_entries(raw)
        read = lambda e: thdat.th95_read(raw, e, kind)
    else:
        entries = thdat.th08_entries(raw)
        read = lambda e: thdat.th08_read(raw, e, kind)
    entry = next(e for e in entries if e[0].lower() == 'thbgm.fmt')
    return thdat.fmt_tracks(read(entry))


def read_pcm(game_dir, dat_name, kind, track):
    """El sonido de una pista (intro + un bucle), lo que mide la intro en bytes y su frecuencia."""
    if kind != 'th06':
        _name, offset, intro, total, rate = next(t for t in read_fmt(game_dir, dat_name, kind) if t[0] == track)
        with open(find_file(game_dir, 'thbgm.dat'), 'rb') as f:
            f.seek(offset)
            return f.read(total), intro, rate
    raw = open(os.path.join(game_dir, dat_name), 'rb').read()
    entry = next(e for e in thdat.th06_entries(raw) if e[0] == track.replace('.wav', '.pos'))
    start, end = struct.unpack('<II', thdat.th06_read(raw, entry)[:8])
    with wave.open(os.path.join(game_dir, 'bgm', track)) as w:
        assert (w.getnchannels(), w.getsampwidth()) == (2, 2), track
        return w.readframes(end), start * 4, w.getframerate()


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


def extract(game, track, key, loops):
    folder, dat_name, kind = game
    pcm, intro, rate = read_pcm(os.path.join(GAMES, folder), dat_name, kind, track)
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
    print('%-22s %s  %.1f s (bucle desde %.2f s), %+.1f dB' % (key, track, len(pcm) / (rate * 4), loops[key] / 1000, gain))
    return out


def main(args):
    force = '--force' in args
    loops = {}
    if os.path.exists(LOOPS):
        with open(LOOPS, encoding='utf-8') as f:
            loops = json.load(f)
    made = []
    wanted = [a for a in args if not a.startswith('--')]
    unknown = set(wanted) - {t[2] for t in TRACKS}
    if unknown:
        sys.exit('no hay pista para: ' + ', '.join(sorted(unknown)))
    for game, track, key, _title in TRACKS:
        out = os.path.join(MUSIC, *key.split('/')) + '.ogg'
        if wanted and key not in wanted:
            continue
        if not force and not wanted and os.path.exists(out) and key in loops:
            print('ya esta: ' + key)
            continue
        made.append((key, extract(game, track, key, loops)))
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
