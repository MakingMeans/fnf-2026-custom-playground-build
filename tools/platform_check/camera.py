"""Mide la camara de los niveles de plataformas: la de antes y la de ahora, con las soluciones que deja check.py (docs/specs/platforming.md).

    python tools/platform_check/camera.py [nivel ...]

Deja, por nivel, .claude/plataformas/camara/<nivel>.csv (la camara fotograma a fotograma) y en camara/resumen.txt:
  - tirones: veces por minuto que la camara cambia de velocidad de golpe (mas de 0,35 px por paso cada paso);
  - vueltas: veces por minuto que cambia de sentido;
  - quieto: de lo que BF esta parado, en cuanto se mueve ella;
  - delante: lo que se ve por delante de BF, de media y como poco (px de 320);
  - sube en saltos: lo que se mueve arriba y abajo mientras BF esta en el aire y por encima de donde salto.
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


def build(folder):
    source = os.path.join(folder, 'src', 'backend', 'platform')
    os.makedirs(source)
    for name in ('PlatformWorld.hx', 'PlatformCamera.hx'):
        shutil.copy(os.path.join(ROOT, 'source', 'backend', 'platform', name), source)
    shutil.copy(os.path.join(ROOT, 'tools', 'platform_check', 'CameraCheck.hx'), os.path.join(folder, 'src'))
    out = os.path.join(folder, 'camera.js')
    subprocess.run(['haxe', '-cp', os.path.join(folder, 'src'), '-main', 'CameraCheck', '-js', out, '-D', 'js-es=6'], check=True, cwd=folder)
    return out


def measure(rows, key):
    """rows: las filas del csv; key: 'antes' o 'despues'."""
    xs, ys = [float(r[key + '_x']) for r in rows], [float(r[key + '_y']) for r in rows]
    vx = [b - a for a, b in zip(xs, xs[1:])]
    vy = [b - a for a, b in zip(ys, ys[1:])]
    minutes = len(rows) / 3600

    def jerks(v):
        # la media de tres pasos quita el escalon del redondeo a pixeles de pantalla
        soft = [sum(v[max(0, i - 1):i + 2]) / len(v[max(0, i - 1):i + 2]) for i in range(len(v))]
        return sum(1 for a, b in zip(soft, soft[1:]) if abs(b - a) > 0.35)

    def turns(v):
        last, count = 0, 0
        for step in v:
            if abs(step) < 0.2: continue
            sign = 1 if step > 0 else -1
            if last and sign != last: count += 1
            last = sign
        return count

    still = moved = 0
    ahead, hop, floor = [], 0.0, float(rows[0]['pies'])
    for i in range(1, len(rows)):
        r = rows[i]
        if abs(float(r['vx'])) < 8 and r['suelo'] == '1':
            still += 1
            moved += abs(vx[i - 1]) + abs(vy[i - 1]) > 0.2
        if r['suelo'] == '1': floor = float(r['pies'])
        elif float(r['pies']) <= floor + 4: hop += abs(vy[i - 1])
        side = int(r['mira'])
        seen = float(r[key + '_x']) + 320 - float(r['bf_x']) if side > 0 else float(r['bf_x']) - float(r[key + '_x'])
        ahead.append(seen)
    return dict(tirones=round((jerks(vx) + jerks(vy)) / minutes, 1), vueltas=round((turns(vx) + turns(vy)) / minutes, 1), quieto=round(100 * moved / max(1, still)),
                delante=round(sum(ahead) / len(ahead)), minimo=round(min(ahead)), saltos=round(hop / minutes), recorrido=round(sum(map(abs, vy)) / minutes))


def main(names):
    os.makedirs(OUT, exist_ok=True)
    names = names or sorted(f[:-5] for f in os.listdir(LEVELS) if f.endswith('.json'))
    lines = ['%-10s %-8s %8s %8s %7s %8s %7s %13s %15s' % ('nivel', 'camara', 'tirones', 'vueltas', 'quieto', 'delante', 'minimo', 'sube/saltos', 'sube y baja')]
    totals = {}
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as folder:
        script = build(folder)
        for name in names:
            demo = os.path.join(DEMOS, name + '.json')
            if not os.path.exists(demo):
                print('sin solucion (pasar antes check.py):', name)
                continue
            solid = 'black' if name == 'cataclysm' else '-'
            table = os.path.join(OUT, name + '.csv')
            subprocess.run(['node', script, os.path.join(LEVELS, name + '.json'), demo, solid, table], check=True)
            with open(table, encoding='utf-8') as file: rows = list(csv.DictReader(file))
            for key, label in (('antes', 'antes'), ('despues', 'ahora')):
                m = measure(rows, key)
                for k, v in m.items(): totals.setdefault((label, k), []).append(v)
                lines.append('%-10s %-8s %8s %8s %6s%% %8s %7s %13s %15s' % (name, label, m['tirones'], m['vueltas'], m['quieto'], m['delante'], m['minimo'], m['saltos'], m['recorrido']))
    for label in ('antes', 'ahora'):
        if (label, 'tirones') not in totals: continue
        mean = lambda k: round(sum(totals[(label, k)]) / len(totals[(label, k)]), 1)
        lines.append('%-10s %-8s %8s %8s %6s%% %8s %7s %13s %15s' % ('TODOS', label, mean('tirones'), mean('vueltas'), mean('quieto'), mean('delante'), mean('minimo'), mean('saltos'), mean('recorrido')))
    text = '\n'.join(lines)
    print(text)
    with open(os.path.join(OUT, 'resumen.txt'), 'w', encoding='utf-8', newline='\n') as file: file.write(text + '\n')


if __name__ == '__main__':
    main(sys.argv[1:])
