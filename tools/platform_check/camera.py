"""Comprueba la camara de los niveles de plataformas: **BF, siempre en el centro** (docs/specs/platforming.md). Usa las soluciones que deja check.py.

    python tools/platform_check/camera.py [nivel ...]

Deja, por nivel, .claude/plataformas/camara/<nivel>.csv (BF y la camara, fotograma a fotograma; de ahi salen tambien las monedas, tools/platform_coins.py) y dice cuanto se
llega a separar BF del centro: de lado tiene que ser 0 y de arriba abajo, 9 pixeles como mucho (PlatformCamera.SLACK).
"""
import csv
import json
import os
import shutil
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LEVELS = os.path.join(ROOT, 'assets', 'shared', 'data', 'platform')
DEMOS = os.path.join(ROOT, '.claude', 'plataformas')
OUT = os.path.join(DEMOS, 'camara')
VIEW_W, VIEW_H, CHEST, SLACK = 1280 / 3, 240, 12, 9  # PlatformCamera


def build(folder):
    source = os.path.join(folder, 'src', 'backend', 'platform')
    os.makedirs(source)
    for name in ('PlatformWorld.hx', 'PlatformCamera.hx'):
        shutil.copy(os.path.join(ROOT, 'source', 'backend', 'platform', name), source)
    shutil.copy(os.path.join(ROOT, 'tools', 'platform_check', 'CameraCheck.hx'), os.path.join(folder, 'src'))
    out = os.path.join(folder, 'camera.js')
    subprocess.run(['haxe', '-cp', os.path.join(folder, 'src'), '-main', 'CameraCheck', '-js', out, '-D', 'js-es=6'], check=True, cwd=folder)
    return out


def main(names):
    os.makedirs(OUT, exist_ok=True)
    names = names or sorted(f[:-5] for f in os.listdir(LEVELS) if f.endswith('.json'))
    bad = 0
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as folder:
        script = build(folder)
        for name in names:
            demo = os.path.join(DEMOS, name + '.json')
            if not os.path.exists(demo):
                print('%-12s sin solucion (pasar antes check.py)' % name)
                continue
            table = os.path.join(OUT, name + '.csv')
            subprocess.run(['node', script, os.path.join(LEVELS, name + '.json'), demo, 'black' if name == 'cataclysm' else '-', table], check=True)
            with open(table, encoding='utf-8') as file: rows = list(csv.DictReader(file))
            side = max(abs(float(r['bf_x']) - float(r['camara_x']) - VIEW_W / 2) for r in rows)
            up = max(abs(float(r['pies']) - CHEST - float(r['camara_y']) - VIEW_H / 2) for r in rows)
            ok = side < 0.01 and up <= SLACK + 0.01
            bad += not ok
            print('%-12s %s  de lado %.2f px, de arriba abajo %.2f px (%d pasos)' % (name, 'ok ' if ok else 'MAL', side, up, len(rows)))
    return bad


if __name__ == '__main__':
    sys.exit(1 if main(sys.argv[1:]) else 0)
