"""Convierte las capturas de tools/freeplay_stage_shots.ps1 en portadas del Freeplay (300x300) para las canciones sin arte
oficial: el centro del escenario en 4:3 (960x720 de la ventana de 1280x720, donde suelen estar los dos personajes) sobre la
misma captura ampliada, desenfocada y oscurecida.

uso: python -I tools/freeplay_stage_covers.py <carpeta de capturas> [id@x ...] [--out DIR] [--no-copy]
  id@x       mueve el centro horizontal del recorte de esa cancion (0-1; 0.5 por defecto)
  --out DIR  escribe ahi (para mirarlas antes); por defecto, assets/shared/images/freeplay/songs
  --no-copy  no copia a las builds de export/
No pisa una portada oficial (las de tools/build_freeplay_art.py) salvo que se pase su id con @."""
import glob
import os
import shutil
import sys

from PIL import Image, ImageEnhance, ImageFilter

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SONGS = os.path.join(REPO, 'assets', 'shared', 'images', 'freeplay', 'songs')
S = 300


def official_ids():
    """Ids que build_freeplay_art.py saca de arte oficial (no se pisan)."""
    try:
        sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
        import build_freeplay_art as art  # noqa: E402
        return set(art.song_sources()) | set(art.EXTRA_SONG_COVERS)
    except Exception:
        return set()


def cover(path, cx=0.5):
    im = Image.open(path).convert('RGB')
    w, h = im.size
    if w < 1280 or h < 720:
        raise ValueError('captura pequena %s' % (im.size,))
    # la ventana trae bordes de 8 px y la barra de titulo arriba: el juego son los 1280x720 de abajo
    b = (w - 1280) // 2
    top = h - 720 - b
    im = im.crop((b, top, b + 1280, top + 720))
    bg = im.crop((280, 0, 1000, 720)).resize((S, S), Image.LANCZOS).filter(ImageFilter.GaussianBlur(10))
    bg = ImageEnhance.Brightness(bg).enhance(0.45)
    x0 = max(0, min(1280 - 960, int(1280 * cx) - 480))
    fg = im.crop((x0, 0, x0 + 960, 720)).resize((S, S * 3 // 4), Image.LANCZOS)
    bg.paste(fg, (0, (S - fg.height) // 2))
    return bg


def main():
    args = sys.argv[1:]
    if not args or args[0].startswith('-'):
        print(__doc__)
        return 1
    src = args[0]
    out = SONGS
    if '--out' in args:
        out = args[args.index('--out') + 1]
    centers = {a.split('@')[0]: float(a.split('@')[1]) for a in args[1:] if '@' in a}
    skip = official_ids() - set(centers)
    os.makedirs(out, exist_ok=True)
    done = []
    for d in sorted(glob.glob(os.path.join(src, 'winshots_*'))):
        song = os.path.basename(d)[len('winshots_'):]
        if song in skip:
            print('oficial, no se toca:', song)
            continue
        pngs = sorted(glob.glob(os.path.join(d, '*.png')))
        if not pngs:
            print('SIN CAPTURA', song)
            continue
        try:
            cover(pngs[-1], centers.get(song, 0.5)).save(os.path.join(out, song + '.png'), optimize=True)
            done.append(song)
        except ValueError as e:
            print(song, e)
    print('%d portadas en %s' % (len(done), out))
    if out == SONGS and '--no-copy' not in args:
        for build in ('debug', 'release'):
            dst = os.path.join(REPO, 'export', build, 'windows', 'bin', 'assets', 'shared', 'images', 'freeplay', 'songs')
            if os.path.isdir(os.path.dirname(dst)):
                os.makedirs(dst, exist_ok=True)
                for song in done:
                    shutil.copy2(os.path.join(SONGS, song + '.png'), dst)
                print('copiadas a', dst)
    return 0


if __name__ == '__main__':
    sys.exit(main())
