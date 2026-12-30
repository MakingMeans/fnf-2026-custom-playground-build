"""El destello de la nota del medio (30/12/2026): el de las flechas de Vs Sonic.exe («note impact 1 red»), en dorado, como en la maqueta que eligio el
usuario (docs/SUPER_DECISIONES.html, 19-B). Sale images/ring_splash.png y su .xml, que usa states/stages/objects/SpaceNotes.

    python tools/build_ring_splash.py
"""
import os
import xml.etree.ElementTree as ET
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCE = os.path.join(ROOT, 'assets', 'base_game', 'shared', 'images', 'sonic_exe', 'splashes', 'noteSplashes')
OUT = os.path.join(ROOT, 'assets', 'shared', 'images', 'ring_splash')
HUE = 32  # el dorado, en la rueda de 256 de Pillow


def gold(frame):
    h, s, v = frame.convert('RGB').convert('HSV').split()
    return Image.merge('RGBA', Image.merge('HSV', (h.point(lambda _: HUE), s, v)).convert('RGB').split() + (frame.getchannel('A'),))


sheet = Image.open(SOURCE + '.png').convert('RGBA')
frames = []
for tex in sorted(ET.parse(SOURCE + '.xml').getroot(), key=lambda t: t.get('name')):
    if not tex.get('name').startswith('note impact 1 red'):
        continue
    n = lambda key, other=0: int(float(tex.get(key, other)))
    piece = sheet.crop((n('x'), n('y'), n('x') + n('width'), n('y') + n('height')))
    frames.append((gold(piece), n('frameX'), n('frameY'), n('frameWidth', piece.width), n('frameHeight', piece.height)))

atlas = Image.new('RGBA', (sum(f[0].width + 2 for f in frames), max(f[0].height for f in frames)))
lines, x = [], 0
for i, (piece, fx, fy, fw, fh) in enumerate(frames):
    atlas.paste(piece, (x, 0))
    lines.append('\t<SubTexture name="splash%04d" x="%d" y="0" width="%d" height="%d" frameX="%d" frameY="%d" frameWidth="%d" frameHeight="%d"/>'
                 % (i, x, piece.width, piece.height, fx, fy, fw, fh))
    x += piece.width + 2
atlas.save(OUT + '.png', optimize=True)
with open(OUT + '.xml', 'w', encoding='utf-8', newline='\n') as f:
    f.write('<?xml version="1.0" encoding="utf-8"?>\n<TextureAtlas imagePath="ring_splash.png">\n%s\n</TextureAtlas>\n' % '\n'.join(lines))
print(len(frames), 'fotogramas,', atlas.size)
