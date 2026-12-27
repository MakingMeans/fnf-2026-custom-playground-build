"""Comprueba que el cuadro de texto tapa el corte de abajo de todos los dibujos de Raymond (docs/specs/raymond.md, «Como sale y como se va»).

    python tools/raymond_faces.py

Mide en cada png hasta que fila esta entero y lo compara con los numeros de source/objects/RaymondFace.hx; despues lo coloca como cada pantalla y mira
que lo que se desvanece quede dentro del cuadro, tambien por los lados. Pasarlo al anadir o cambiar un dibujo.
"""
import os
import re

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CODE = open(os.path.join(ROOT, 'source', 'objects', 'RaymondFace.hx'), encoding='utf-8').read()


def table(name):
    body = CODE[CODE.index(name + ':Map'):]
    return dict((k, float(v)) for k, v in re.findall(r"'(\w+)' => ([\d.]+)", body[:body.index('];')]))


FACE_X, SOLID = table('FACE_X'), table('SOLID')
LOW = {k: (float(a), float(b)) for k, a, b in re.findall(r"'(\w+)' => \[([\d.]+), ([\d.]+)\]", CODE)}
# pantalla: (donde va la cara, y, borde de arriba del cuadro, izquierda, derecha, usa LOW)
SCENES = {'escenas': (640, 8, 500, 90, 1190, True), 'apuesta': (400, 8, 500, 90, 1190, True), 'visita': (520, -4, 440, 90, 1190, False),
          'interrupcion': (890, 8, 500, 90, 1190, True)}
bad = 0
for face in sorted(FACE_X):
    alpha = Image.open(os.path.join(ROOT, 'assets/shared/images/raymond', face + '.png')).convert('RGBA').split()[3]
    rows = [[v for v in alpha.crop((0, y, 604, y + 1)).tobytes()] for y in range(604)]
    whole = max(y for y, r in enumerate(rows) if sum(v > 8 for v in r) > 60 and sum(v >= 250 for v in r) >= 0.9 * sum(v > 8 for v in r) - 6)
    solid = SOLID.get(face, 516)
    notes = [] if solid <= whole + 1 else ['entero solo hasta %d, y pone %d' % (whole, solid)]
    for name, (at, top, edge, left, right, low) in SCENES.items():
        size, y = LOW.get(face, (1, 0)) if low else (1, 0)
        y += top
        y += max(0, edge + 8 - y - solid * size)
        below = [r for k, r in enumerate(rows) if y + k * size >= edge]
        xs = [k for r in below for k, v in enumerate(r) if v > 8]
        x = at - FACE_X[face] * 1.18  # el centro del crecimiento es la cara
        a, b = (at + (min(xs) - FACE_X[face] * 1.18) * size, at + (max(xs) - FACE_X[face] * 1.18) * size) if xs else (left, right)
        if a < left - 2 or b > right + 2:
            notes.append('%s: se sale del cuadro (%d a %d)' % (name, a, b))
    bad += len(notes) > 0
    print('%-4s %-12s %s' % ('MAL' if notes else 'ok', face, '; '.join(notes)))
print('mal: %d' % bad)
