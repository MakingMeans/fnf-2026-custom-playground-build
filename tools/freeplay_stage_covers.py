"""Portadas del Freeplay (300x300) para las canciones sin arte oficial: un recorte cuadrado de una captura del escenario,
que llena el cuadro entero (18/12/2026; antes era la captura en 4:3 con dos franjas desenfocadas).

Las capturas, de 1280x720 y con el nombre de la cancion, estan en .claude/capturas-freeplay/ (local). Las saca
tools/freeplay_stage_shots.ps1; `--add <carpeta>` trae las nuevas (les quita los bordes de la ventana). CROPS dice que
cuadrado se queda de cada una: casi siempre, el rival o los dos personajes.

uso: python -I tools/freeplay_stage_covers.py [id ...] [--add CARPETA] [--out DIR] [--no-copy]
  id         solo esas canciones
  --out DIR  escribe ahi (para mirarlas antes); por defecto, assets/shared/images/freeplay/songs
  --no-copy  no copia a las builds de export/"""
import glob
import os
import shutil
import sys

from PIL import Image

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SONGS = os.path.join(REPO, 'assets', 'shared', 'images', 'freeplay', 'songs')
SHOTS = os.path.join(REPO, '.claude', 'capturas-freeplay')
S = 300
W, H = 1280, 720

# cancion -> (centro x, centro y, lado) del cuadrado, en pixeles de la captura. Sin entrada: el centro, entero de alto
CROPS = {
    'abandoned': (500, 360, 640),
    'atrocity': (556, 400, 640),
    'bad-day': (870, 360, 720),
    'beathoven-(natsuki-mix)': (480, 360, 720),
    'cat-patella': (730, 360, 720),
    'cataclysm': (653, 360, 720),
    'choma': (215, 537, 330),
    'crossed-out': (170, 440, 340),
    'crossed-out-nightmare': (170, 440, 340),
    'crucify-(yuri-mix)': (470, 360, 720),
    'demise': (560, 400, 600),
    'dictator': (640, 400, 640),
    'epiphany': (665, 360, 720),
    'epiphany-(lyrics)': (665, 360, 720),
    'execution-clap': (610, 358, 560),
    'fantasy-girl-01': (468, 432, 484),
    'flowering-night': (610, 360, 720),
    'future-sound': (512, 370, 640),
    'glitcher': (560, 355, 570),
    'glitcher-(monika-mix)': (740, 360, 720),
    'glitcher-2026-ver': (540, 352, 570),
    'godrays': (430, 360, 720),
    'golden-land': (370, 390, 600),
    'high-school-conflict': (480, 360, 720),
    'ievan-polkka': (800, 360, 720),
    'ievan-polkka-bf-mix': (900, 470, 480),
    'im-talking-to-you': (420, 360, 720),
    'its-complicated-(sayori-mix)': (480, 360, 720),
    'konton-boogie': (650, 400, 640),
    'konton-boogie-sekai': (500, 360, 720),
    'larping-the-rooms': (640, 360, 720),
    'last-course': (674, 380, 680),
    'laughing-fit': (380, 390, 600),
    'let-there-be-light': (740, 400, 640),
    'lunadial': (610, 360, 720),
    'mario-sing-and-game-rythm-9': (390, 430, 540),
    'markov': (740, 330, 620),
    'miku': (1000, 440, 560),
    'mondaylovania': (620, 360, 720),
    'mortal-dash': (540, 360, 720),
    'night-of-nights': (610, 360, 720),
    'night-of-nights-(classic)': (460, 360, 720),
    'no-hero-remix': (490, 360, 720),
    'no-party': (642, 480, 480),
    'override': (860, 370, 700),
    'override-sekai': (880, 360, 720),
    'paranoia': (600, 380, 680),
    'parasite': (365, 360, 720),
    'perfect-math': (390, 330, 600),
    'poems-n-thorns': (580, 360, 720),
    'promenade': (530, 360, 720),
    'rabbit-hole': (590, 358, 590),
    'rabbit-hole-metal': (500, 360, 720),
    'red-terror': (760, 400, 640),
    'rolling-girl': (960, 380, 640),
    'rot-for-clout': (650, 360, 720),
    'scarlet': (672, 360, 720),
    'shotgun-shell': (430, 360, 720),
    'silly-billy': (620, 360, 720),
    'so-sorry': (663, 390, 640),
    'space-girl': (620, 420, 580),
    'split-dance': (640, 290, 450),
    'suffering-siblings': (620, 360, 720),
    'suffering-siblings-v3': (440, 360, 720),
    'termination': (520, 360, 720),
    'test': (955, 335, 650),
    'toxic-gossip-train': (650, 360, 720),
    'ultra-field': (640, 360, 720),
    'unbeatable': (620, 405, 580),
    'ursed': (480, 360, 720),
    'world-is-mine': (590, 330, 640),
    'world-of-chaos': (260, 400, 480),
    'yararara': (300, 400, 600),
    'your-demise': (575, 360, 720),
    'your-reality': (420, 360, 720),
}


def official_ids():
    """Ids que build_freeplay_art.py saca de arte oficial (no se tocan)."""
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import build_freeplay_art as art  # noqa: E402
    return set(art.song_sources()) | set(art.EXTRA_SONG_COVERS)


def add(folder):
    """Guarda en SHOTS las capturas de la ventana: los 1280x720 del juego, sin los 8 px de borde ni la barra de titulo."""
    os.makedirs(SHOTS, exist_ok=True)
    for d in sorted(glob.glob(os.path.join(folder, 'winshots_*'))):
        song = os.path.basename(d)[len('winshots_'):]
        pngs = sorted(glob.glob(os.path.join(d, '*.png')))
        if not pngs:
            print('SIN CAPTURA', song)
            continue
        im = Image.open(pngs[-1]).convert('RGB')
        w, h = im.size
        if w < W or h < H:
            print('captura pequena', song, im.size)
            continue
        b = (w - W) // 2
        im.crop((b, h - H - b, b + W, h - b)).save(os.path.join(SHOTS, song + '.png'), optimize=True)
        print('guardada', song)


def cover(song):
    cx, cy, side = CROPS.get(song, (W // 2, H // 2, H))
    x = max(0, min(W - side, cx - side // 2))
    y = max(0, min(H - side, cy - side // 2))
    im = Image.open(os.path.join(SHOTS, song + '.png')).convert('RGB')
    return im.crop((x, y, x + side, y + side)).resize((S, S), Image.LANCZOS)


def main():
    args = sys.argv[1:]
    out = SONGS
    if '--out' in args:
        i = args.index('--out')
        out = args[i + 1]
        del args[i:i + 2]
    if '--add' in args:
        i = args.index('--add')
        add(args[i + 1])
        del args[i:i + 2]
    copy = '--no-copy' not in args and out == SONGS
    wanted = [a for a in args if not a.startswith('--')]
    official = official_ids()
    os.makedirs(out, exist_ok=True)
    done = []
    for path in sorted(glob.glob(os.path.join(SHOTS, '*.png'))):
        song = os.path.splitext(os.path.basename(path))[0]
        if song in official or (wanted and song not in wanted):
            continue
        cover(song).save(os.path.join(out, song + '.png'), optimize=True)
        done.append(song)
    print('%d portadas en %s' % (len(done), out))
    if copy:
        for build in ('debug', 'release'):
            dst = os.path.join(REPO, 'export', build, 'windows', 'bin', 'assets', 'shared', 'images', 'freeplay', 'songs')
            if os.path.isdir(dst):
                for song in done:
                    shutil.copy2(os.path.join(SONGS, song + '.png'), dst)
                print('copiadas a', dst)
    return 0


if __name__ == '__main__':
    sys.exit(main())
