"""Portadas de los grupos de Freeplay que son un mod de una a tres canciones (30/12/2026): el dibujo de su canción y, debajo, el nombre del mod,
como la que tenía FNF 2024 Copy-Paste. Las de los mods que traen la suya (Hex, QT, Akage...) no se hacen aquí.

    python -I tools/freeplay_mod_covers.py [id ...]
"""
import os, sys
from PIL import Image, ImageDraw, ImageFont, ImageEnhance

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(ROOT, 'assets', 'shared', 'images', 'freeplay')
FONT = os.path.join(ROOT, 'assets', 'fonts', 'copypaste-cuphead.ttf')
SIZE, BAND = 400, 293  # el lado y dónde empieza la franja
YELLOW, WHITE = (255, 214, 84), (255, 255, 255)

# id: (canciones, línea pequeña, línea grande)
COVERS = {
    'miku_funkin': (['future-sound', 'fantasy-girl-01'], 'HATSUNE MIKU', "PROJECT FUNKIN'"),
    'vocaloid_cover': (['ochame-kinou', 'yararara', 'happy-ending'], 'VOCALOID', 'COVER MOD'),
    'twinsomnia': (['power-hour'], "FRIDAY NIGHT FUNKIN'", 'TWINSOMNIA'),
    'chavo': (['su-vecindad'], 'FNF', 'EL CHAVO DEL 8'),
    'nonstop_debate': (['blackened'], 'FNF', 'NON-STOP DEBATE'),
    'trollge': (['daisuki'], 'THE BLUEBALLS INCIDENT', 'TROLLGE FILES'),
    'broken_moon': (['night-of-nights-(classic)'], 'FNF', 'BROKEN MOON'),
    'cirno_rappin': (['perfect-math'], "CIRNO'S", "FUNKY RAPPIN'"),
    'club_p': (['world-of-chaos'], 'THE', 'CLUB P LITERATURE'),
    'downtown_philly': (['laughing-fit'], 'FNF', 'DOWNTOWN PHILLY'),
}


def fit(text, height, width):
    """La letra más grande que cabe, sin pasar de `height`."""
    while True:
        font = ImageFont.truetype(FONT, height)
        if font.getlength(text) <= width or height < 12: return font
        height -= 1


def cover(songs, small, big):
    art = [Image.open(os.path.join(ART, 'songs', s + '.png')).convert('RGB') for s in songs]
    out = Image.new('RGB', (SIZE, SIZE), (12, 10, 20))
    if len(art) == 1: out.paste(art[0].resize((SIZE, SIZE), Image.LANCZOS), (0, 0))
    else:
        n, lean = len(art), 26 # franjas inclinadas, como en la de Copy-Paste
        for i, pic in enumerate(art):
            tall = BAND + 10
            pic = pic.resize((tall, tall), Image.LANCZOS)
            strip = Image.new('RGB', (SIZE, SIZE))
            strip.paste(pic, (round(SIZE * (i + .5) / n - tall / 2), 0))
            left, right = SIZE * i / n, SIZE * (i + 1) / n
            edge = lambda at, d: -SIZE if at <= 0 else SIZE * 3 if at >= SIZE else (at + d) * 2  # noqa: E731
            mask = Image.new('L', (SIZE * 2, SIZE * 2))
            ImageDraw.Draw(mask).polygon([(edge(left, lean), 0), (edge(right, lean), 0), (edge(right, -lean), SIZE * 2), (edge(left, -lean), SIZE * 2)], fill=255)
            out.paste(strip, (0, 0), mask.resize((SIZE, SIZE), Image.LANCZOS))
            if i: ImageDraw.Draw(out).line([(left + lean, 0), (left - lean, SIZE)], fill=WHITE, width=3)
    draw = ImageDraw.Draw(out)
    draw.rectangle((0, BAND + 3, SIZE, SIZE), fill=(12, 10, 20))
    draw.rectangle((0, BAND, SIZE, BAND + 4), fill=WHITE)
    for text, y, height, color in ((small, 324, 30, YELLOW), (big, 366, 48, WHITE)):
        draw.text((SIZE / 2, y), text, font=fit(text, height, SIZE - 28), fill=color, anchor='mm', stroke_width=2, stroke_fill=(0, 0, 0))
    return out


if __name__ == '__main__':
    for key in sys.argv[1:] or COVERS:
        cover(*COVERS[key]).save(os.path.join(ART, 'covers', key + '.png'), optimize=True)
        print(key)
