"""Los videos meme del game over de las canciones de Vocaloid (el usuario, 24/12/2026; docs/specs/songs.md, «Game over de Vocaloid»).

Cinco de Miku y cinco de Teto, elegidos por el usuario:
- del pack de Teto (`qsych-teto-pack/mods`): sus memes van mudos en videos/ y su sonido esta en las canciones del mod;
- del Miku de Project Funkin: la mascota que se cae, muda (aqui, con el primer verso de «World is Mine» y repetida a camara lenta);
- siete de YouTube que paso el con su enlace (YOUTUBE), bajados con yt-dlp a .claude/memes-gameover/<id>.mkv (local, fuera del repo).
Salen a 1280x720 y 30 fps; el que no es 16:9 lleva a los lados el mismo video, grande y borroso. Los mods son solo lectura.

El juego lee la carpeta entera al morir (`substates/VocaloidGameOver`): un .mp4 suelto que empiece por `miku_`, `teto_` o `both_` entra solo.

Uso: python -I -X utf8 tools/ports/vocaloid_gameover.py [nombre...]   (sin nombres, los que falten)
"""
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))
from mods_root import mod_dir  # noqa: E402
from vocaloid import X264_FFMPEG  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))
PACK = os.path.join(mod_dir('teto1'), 'mods')
OUT = os.path.join(ROOT, 'assets', 'videos', 'vocaloid-gameover')
END = 9999


def teto(video):
    return os.path.join(PACK, 'teto', 'videos', video + '.mp4')


def teto_song(song):
    return os.path.join(PACK, 'teto', 'songs', song, 'inst.ogg')


MASCOT = os.path.join(PACK, 'HatsuneMiku-ProjectFunkin', 'images', 'stage', 'new', 'miku.mp4')
PRINCESS = [os.path.join(ROOT, 'assets', 'base_game', 'songs', 'world-is-mine', 'Inst.ogg')]

# nombre -> (id de YouTube, recorte de sus franjas negras)
YOUTUBE = {
    'miku_fortnite': ('1m2sYeTDWzc', ''),       # «Hatsune Miku is FINALLY in Fortnite», ThatOneGuy'sAnimations
    'miku_gatito': ('i4pAxJMfM9A', ''),         # «Eres como Miku?», MikuMex20
    'miku_tulio': ('iesaXOi93hU', 'crop=1080:1874:0:0'),   # «Tulio no quiere a Miku», MikuMex20
    'teto_leccion': ('PiisVbtfszg', ''),        # «Teto da una valiosa leccion...», Teto Explica, Juega, Come y Reacciona
    'teto_jockey': ('paxfXEDBE80', ''),         # «Teto jockey animation meme», Kasane_teto958
    'teto_67': ('tUaFczjtlLk', 'crop=1920:1440:0:240'),    # «S-S-Six Seven...», Sonnick
    'teto_banco': ('6CH9RR3HZ6Q', 'crop=1920:1440:0:240'), # «The bench is wet...», Sonnick (audio de @barnakull0401)
}

# nombre -> (trozos de video, trozos de sonido): cada trozo, (archivo o archivos que suenan a la vez, desde, hasta, velocidad)
MEMES = {
    'miku_1': ([(teto('miku'), 0, END, 1)], [([teto_song('miku')], 0, END, 1)]),
    'miku_5': ([(MASCOT, 0, 5.8, 1), (MASCOT, 3.4, 5.8, .32)], [(PRINCESS, 3.7, 9.5, 1), (PRINCESS, 9.5, 14, .6)]),
    'teto_1': ([(teto('teto1'), 0, END, 1)], [([teto_song('teto')], 0, END, 1)]),
}
for meme, (video, _) in YOUTUBE.items():
    source_file = os.path.join(ROOT, '.claude', 'memes-gameover', video + '.mkv')
    MEMES[meme] = ([(source_file, 0, END, 1)], [([source_file], 0, END, 1)])
FIT = ('split[a][b];[a]scale=1280:720:force_original_aspect_ratio=increase,crop=1280:720,boxblur=24:2,eq=brightness=-0.18[bg];'
       '[b]scale=1280:720:force_original_aspect_ratio=decrease[fg];[bg][fg]overlay=(W-w)/2:(H-h)/2,setsar=1,format=yuv420p[v]')


def build(name):
    images, sounds = MEMES[name]
    crop = YOUTUBE.get(name, ('', ''))[1]
    crop += ',' if crop else ''
    inputs, graph = [], []

    def source(path):
        inputs.extend(['-i', path])
        return len(inputs) // 2 - 1

    for i, (path, start, end, speed) in enumerate(images):
        # las tiras negras de arriba y abajo de los de cine se quedan: el fondo borroso es solo para lo que no es 16:9
        graph.append(f'[{source(path)}:v]trim={start}:{end},setpts=(PTS-STARTPTS)/{speed},fps=30,settb=1/30,setsar=1[v{i}]')
    graph.append(''.join(f'[v{i}]' for i in range(len(images))) + f'concat=n={len(images)}:v=1:a=0,' + crop + FIT)
    for i, (paths, start, end, speed) in enumerate(sounds):
        for k, path in enumerate(paths):
            graph.append(f'[{source(path)}:a]aresample=44100,atrim={start}:{end},asetpts=PTS-STARTPTS[p{i}_{k}]')
        mix = ''.join(f'[p{i}_{k}]' for k in range(len(paths))) + (f'amix=inputs={len(paths)}:normalize=0,' if len(paths) > 1 else '')
        # mas lento = tambien mas grave
        graph.append(mix + (f'asetrate={44100 * speed:.0f},aresample=44100,' if speed != 1 else '') + f'aformat=channel_layouts=stereo[a{i}]')
    graph.append(''.join(f'[a{i}]' for i in range(len(sounds))) + f'concat=n={len(sounds)}:v=0:a=1,loudnorm=I=-17:TP=-1.5,afade=t=in:d=0.03[s]')
    path = os.path.join(OUT, name + '.mp4')
    subprocess.run([X264_FFMPEG, '-y', '-loglevel', 'error', *inputs, '-filter_complex', ';'.join(graph), '-map', '[v]', '-map', '[s]',
                    '-c:v', 'libx264', '-preset', 'slow', '-crf', '22', '-threads', '4', '-c:a', 'aac', '-ar', '44100', '-b:a', '160k',
                    '-shortest', '-movflags', '+faststart', path], check=True)
    return path, round(os.path.getsize(path) / 1e6, 1)


def main():
    os.makedirs(OUT, exist_ok=True)
    names = sys.argv[1:] or [name for name in MEMES if not os.path.exists(os.path.join(OUT, name + '.mp4'))]
    with ThreadPoolExecutor(3) as pool:
        for path, size in pool.map(build, names):
            print(path, size, 'MB')


if __name__ == '__main__':
    main()
