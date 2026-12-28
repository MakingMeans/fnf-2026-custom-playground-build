"""Las fotos de los niveles de plataformas que se ven en PLATFORMING (images/platform/previews/<nivel>.png, 512x384) y sus tres visiones del menu principal.

Salen de capturas del propio juego (SHOTS, local, <nivel>.png a cualquier tamano 16:9), hechas sin ventana:
  bash .claude/lineas/carriles.sh "pv_w1|-mute -platform w1 -platform-at 60|4" ...
Uso:  python tools/build_platform_previews.py [--desde .claude/pruebas]   (con --desde, coge antes las capturas pv_<nivel>)
Si se cambia un nivel (niveles.bat), basta con repetir su captura. Lo que sale se copia tambien a las builds que existan.
"""
import glob
import os
import shutil
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHOTS = os.path.join(ROOT, '.claude', 'maquetas-menus', 'plataformas')
VISIONS = os.path.join(ROOT, '.claude', 'maquetas-menus', 'visiones')
OUT = os.path.join('assets', 'shared', 'images', 'platform', 'previews')
LEVELS = ['w1', 'w2', 'w4', 'w5', 'w8', 'w9', 'w10', 'wl', 'uprising', 'cataclysm', 'chaos', 'hakurei']
# lo que se ensena: un trozo 4:3 con BF algo a la izquierda y sin el marcador de arriba (en una captura de 1280x720)
BOX = (300, 96, 300 + 800, 96 + 600)


def main():
    os.makedirs(SHOTS, exist_ok=True)
    if '--desde' in sys.argv:
        origin = os.path.join(ROOT, sys.argv[sys.argv.index('--desde') + 1])
        for level in LEVELS:
            for shot in glob.glob(os.path.join(origin, 'pv_' + level, 'winshots_mapa', '*.png')): shutil.copy(shot, os.path.join(SHOTS, level + '.png'))
    os.makedirs(os.path.join(ROOT, OUT), exist_ok=True)
    builds = [b for b in (os.path.join(ROOT, 'export', kind, 'windows', 'bin') for kind in ('debug', 'release')) if os.path.isdir(b)]
    for level in LEVELS:
        path = os.path.join(SHOTS, level + '.png')
        if not os.path.isfile(path):
            print('falta', level)
            continue
        shot = Image.open(path).convert('RGB').resize((1280, 720), Image.LANCZOS)
        name = os.path.join(OUT, level + '.png')
        shot.crop(BOX).resize((512, 384), Image.LANCZOS).quantize(255).save(os.path.join(ROOT, name), optimize=True)
        for build in builds:
            os.makedirs(os.path.join(build, OUT), exist_ok=True)
            shutil.copy(os.path.join(ROOT, name), os.path.join(build, name))
    for vision, level in (('platform1', 'w1'), ('platform2', 'chaos'), ('platform3', 'uprising')):
        Image.open(os.path.join(SHOTS, level + '.png')).convert('RGB').resize((1280, 720), Image.LANCZOS).save(os.path.join(VISIONS, vision + '.png'))
    print(len(os.listdir(os.path.join(ROOT, OUT))), 'fotos')


main()
