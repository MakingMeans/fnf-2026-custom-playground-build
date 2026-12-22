"""Los pajaros de Bird Brain (22/12/2026, punto 16 de PLAN_CORRECCIONES_W1_W3.md): los «Birds on Yoshi's House» de la hoja de animaciones de SMW.

Recorta de `art/overworld_source/smw_animated_sprite_objects.png` los cuatro pajaros (verde, rojo, azul y amarillo; cinco fotogramas de 8x8 cada uno,
con el magenta de la hoja como fondo) y los junta en un atlas Sparrow con el fondo transparente:
  assets/base_game/shared/images/birdbrain/birds.png / birds.xml   (fotogramas `green0000`..`green0004`, `red...`, `blue...`, `yellow...`)

Uso: python -I tools/build_birdbrain_birds.py   (solo Pillow)
"""
import os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHEET = os.path.join(ROOT, 'art', 'overworld_source', 'smw_animated_sprite_objects.png')
OUT = os.path.join(ROOT, 'assets', 'base_game', 'shared', 'images', 'birdbrain')
COLORS = ['green', 'red', 'blue', 'yellow']
ROW_Y = [104, 120, 136, 152]      # arriba de cada fila de pajaros en la hoja
COL_X = [216, 232, 248, 264, 280]  # izquierda de cada fotograma
MAGENTA = (248, 0, 248)
SIZE = 8


def main():
    sheet = Image.open(SHEET).convert('RGBA')
    atlas = Image.new('RGBA', (SIZE * 5, SIZE * 4), (0, 0, 0, 0))
    xml = ['<?xml version="1.0" encoding="utf-8"?>', '<TextureAtlas imagePath="birds.png">']
    for r, color in enumerate(COLORS):
        for c in range(5):
            cell = sheet.crop((COL_X[c], ROW_Y[r], COL_X[c] + SIZE, ROW_Y[r] + SIZE))
            px = cell.load()
            for y in range(SIZE):
                for x in range(SIZE):
                    if px[x, y][:3] == MAGENTA:
                        px[x, y] = (0, 0, 0, 0)
            atlas.paste(cell, (c * SIZE, r * SIZE))
            xml.append('\t<SubTexture name="%s%04d" x="%d" y="%d" width="%d" height="%d"/>' % (color, c, c * SIZE, r * SIZE, SIZE, SIZE))
    xml.append('</TextureAtlas>')
    os.makedirs(OUT, exist_ok=True)
    atlas.save(os.path.join(OUT, 'birds.png'))
    with open(os.path.join(OUT, 'birds.xml'), 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(xml) + '\n')
    print('birds.png', atlas.size)


if __name__ == '__main__':
    main()
