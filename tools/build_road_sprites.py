"""Dibuja las piezas de SMW que pinta el juego en los caminos: puentes y escaleras (07/12/2026, a peticion del usuario).

Uso:  python tools/build_road_sprites.py
Necesita Pillow.

Escribe (y copia a las builds que existan, export/*/...):
  assets/shared/images/overworld/smw_bridge_h.png   8x16: un pilar del puente de piedra (camino en horizontal)
  assets/shared/images/overworld/smw_bridge_v.png   14x6: dos peldanos del puente de madera (camino en vertical)
  assets/shared/images/overworld/smw_ladder.png     14x8: un peldano de la escalera de la pared marron
  assets/shared/images/overworld/smw_holds.png      10x8: dos agarres de la pared de piedra (izquierda y derecha)
  assets/shared/images/overworld/smw_vine_w12.png   16x8: la enredadera por la que se trepa en W12 (13/12/2026)
  .../smw_bridge_h_<mundo>.png y smw_holds_<mundo>.png: los mismos, con los colores de los mundos de paleta propia
  (W3 a W5, W7, W11, W12 y W14, 13/12/2026); los pide el campo `roads` de su JSON

Calcadas pixel a pixel de las capturas que paso el usuario. El juego las repite a lo largo del camino
(OverworldState.buildRoadPieces): los puentes donde no hay suelo debajo (agua, lava o aire), las escaleras en las
paredes (la de peldanos en las marrones, los agarres en las de piedra gris). Lo transparente deja ver lo de debajo.
El puente vertical original de SMW cortaba cada 5 peldanos con una fila negra entera; aqui se repite cada 6 filas
(los rieles en tramos de 5 con su muesca) y vale para cualquier largo. Las filas negras enteras de los extremos las
pone el juego.
"""
import os
import shutil

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'assets', 'shared', 'images', 'overworld')

H_COLORS = {'#': (0, 0, 0), 'L': (216, 200, 168), 'M': (168, 152, 120), 'D': (144, 128, 96)}
H_PIECE = [  # columna 0 = el borde izquierdo de un pilar; fila 8 = la linea del camino
    '..####..',
    '.#LLMM#.',
    '#LLMDMD#',
    '#LMMDMD#',
    '#LMMDMD#',
    '#LMMMMD#',
    '#LLMMMD#',
    '#LLMMDD#',
    '#LLMMDD#',
    '#LMMMDD#',
    '#L####D#',
    '##LLLL##',
    '#LLMMLM#',
    '#LLDDMM#',
    '.#MMMM#.',
    '..####..',
]

V_COLORS = {'#': (0, 0, 0), 'L': (240, 200, 168), 'B': (120, 80, 48), 'S': (192, 152, 120)}
V_PIECE = [  # columna 7 = la linea del camino; filas 0 y 3 = peldano, 2 y 5 = junta negra
    '#L#BLLLLLLL#L#',
    '#L#BSSSSSSS#L#',
    '#L##########L#',
    '###BLLLLLLL###',
    '#L#BSSSSSSS#L#',
    '#L##########L#',
]

LADDER_COLORS = {'#': (0, 0, 0), 'C': (248, 232, 176), 'T': (216, 200, 168)}
LADDER_PIECE = [  # columna 7 = la linea del camino; filas 0-3 = el peldano, 4-7 = hueco (se ve la pared)
    '#CT########TC#',
    '#CTCCCCCCCCTC#',
    '#CTTTTTTTTTTC#',
    '#CT########TC#',
    '#CT#......#TC#',
    '#CT#......#TC#',
    '#CT#......#TC#',
    '#CT#......#TC#',
]

HOLDS_COLORS = {'#': (0, 0, 0), 'h': (200, 184, 152)}
HOLDS_PIECE = [  # columna 5 = la linea del camino; un agarre a la izquierda (filas 0-2) y otro a la derecha (4-6)
    '####......',
    '#hh#......',
    '####......',
    '..........',
    '......####',
    '......#hh#',
    '......####',
    '..........',
]


# la enredadera de W12: 8 filas que se repiten; columna 8 = la linea del camino
VINE_COLORS = {'#': (48, 32, 72), 'L': (136, 112, 184), 'D': (88, 64, 136), 'M': (112, 88, 160)}
VINE_PIECE = [
    '###...#LD#......',
    '#LL##.#LD#......',
    '.#MMM#LM#...###.',
    '..####LM#.##LL#.',
    '......#LD#LDD#..',
    '......#LD####...',
    '.....#LM#.......',
    '.....#LM#.......',
]

# mundo -> (claro, medio, oscuro, contorno) de sus troncos, y (contorno, claro) de sus agarres
WORLD_BRIDGES = {
    'w3': ((136, 160, 184), (72, 96, 120), (48, 72, 96), (0, 16, 40)),
    'w4': ((136, 168, 208), (80, 104, 152), (48, 64, 104), (0, 0, 0)),
    'w7': ((224, 120, 40), (168, 72, 0), (104, 48, 0), (0, 0, 0)),
    'w12': ((192, 232, 240), (152, 168, 224), (128, 112, 192), (8, 64, 96)),
}
WORLD_HOLDS = {
    'w3': ((0, 16, 40), (136, 184, 192)),
    'w4': ((8, 0, 8), (208, 200, 208)),
    'w5': ((0, 0, 0), (216, 216, 216)),
    'w7': ((0, 0, 0), (224, 184, 80)),
    'w11': ((72, 64, 104), (255, 250, 255)),
    'w14': ((0, 0, 0), (216, 208, 192)),
}


def draw(rows, colors, name):
    img = Image.new('RGBA', (len(rows[0]), len(rows)), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in colors:
                img.putpixel((x, y), colors[ch] + (255,))
    path = os.path.join(OUT, name + '.png')
    img.save(path)
    print('-> ' + os.path.relpath(path, ROOT))
    for build in ('debug', 'release'):
        dst = os.path.join(ROOT, 'export', build, 'windows', 'bin', 'assets', 'shared', 'images', 'overworld')
        if os.path.isdir(dst):
            shutil.copy2(path, os.path.join(dst, name + '.png'))


def main():
    draw(H_PIECE, H_COLORS, 'smw_bridge_h')
    draw(V_PIECE, V_COLORS, 'smw_bridge_v')
    draw(LADDER_PIECE, LADDER_COLORS, 'smw_ladder')
    draw(HOLDS_PIECE, HOLDS_COLORS, 'smw_holds')
    for world, (light, mid, dark, edge) in WORLD_BRIDGES.items():
        draw(H_PIECE, {'#': edge, 'L': light, 'M': mid, 'D': dark}, 'smw_bridge_h_' + world)
    for world, (edge, light) in WORLD_HOLDS.items():
        draw(HOLDS_PIECE, {'#': edge, 'h': light}, 'smw_holds_' + world)
    draw(VINE_PIECE, VINE_COLORS, 'smw_vine_w12')


if __name__ == '__main__':
    main()
