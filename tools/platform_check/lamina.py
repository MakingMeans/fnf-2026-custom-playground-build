"""Pone juntas las laminas de atajos.py (--ver) para mirarlas de una vez: python tools/platform_check/lamina.py <salida.png> <trozo del nombre> ..."""
import glob
import os
import sys

from PIL import Image

HERE = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), '.claude', 'plataformas', 'salas')
files = [f for part in sys.argv[2:] for f in sorted(glob.glob(os.path.join(HERE, '*%s*.png' % part)), key=os.path.getmtime)]
ims = [Image.open(f) for f in dict.fromkeys(files)]
rows, line, wide = [], [], 0
for im in ims:
    if line and wide + im.width > 2000: rows.append(line); line, wide = [], 0
    line.append(im); wide += im.width + 8
rows.append(line)
out = Image.new('RGB', (max(sum(i.width + 8 for i in r) for r in rows), sum(max(i.height for i in r) + 8 for r in rows)), (200, 0, 200))
y = 0
for r in rows:
    x = 0
    for i in r: out.paste(i, (x, y)); x += i.width + 8
    y += max(i.height for i in r) + 8
if out.width > 1900: out = out.resize((1900, out.height * 1900 // out.width))
out.save(sys.argv[1])
print([os.path.basename(f) for f in files], out.size)
