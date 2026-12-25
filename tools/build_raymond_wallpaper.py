"""El fondo de pantalla de Raymond (docs/specs/mischief.md): uno de sus dibujos sobre un rojo oscuro. Uso: python -I tools/build_raymond_wallpaper.py"""
import os
import random
from PIL import Image, ImageDraw, ImageFilter, ImageFont

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
W, H = 1920, 1080


def main():
    rng = random.Random(6)
    back = Image.new('RGB', (W, H))
    draw = ImageDraw.Draw(back)
    for y in range(H):
        k = y / H
        draw.line([(0, y), (W, y)], fill=(int(58 - 40 * k), int(8 - 5 * k), int(16 - 8 * k)))
    # la misma frase por toda la pantalla, casi del color del fondo
    font = ImageFont.truetype(os.path.join(REPO, 'assets', 'fonts', 'DTM-Mono.ttf'), 40)
    for row in range(-1, 24):
        x = -rng.randrange(0, 700)
        while x < W:
            text = rng.choice(['LOOK AT ME', 'STILL HERE', 'HELLO', 'NICE ICONS', 'MINE'])
            shade = rng.randrange(6, 20)
            draw.text((x, row * 48), text, font=font, fill=(70 + shade, 12, 24))
            x += int(draw.textlength(text, font=font)) + 60
    her = Image.open(os.path.join(REPO, 'assets', 'shared', 'images', 'raymond', 'smug.png')).convert('RGBA')
    k = 1010 / her.height
    her = her.resize((int(her.width * k), 1010), Image.LANCZOS)
    at = (W - her.width - 150, H - her.height)
    glow = Image.new('RGBA', (W, H))
    glow.paste((200, 20, 44, 190), at, her.getchannel('A'))
    back.paste(glow.filter(ImageFilter.GaussianBlur(46)), (0, 0), glow.filter(ImageFilter.GaussianBlur(46)))
    back.paste(her, at, her)
    big = ImageFont.truetype(os.path.join(REPO, 'assets', 'fonts', 'DTM-Mono.ttf'), 96)
    small = ImageFont.truetype(os.path.join(REPO, 'assets', 'fonts', 'DTM-Mono.ttf'), 44)
    draw = ImageDraw.Draw(back)
    draw.text((170, 400), 'I LIKE IT\nBACK HERE.', font=big, fill=(255, 255, 255), spacing=14)
    draw.text((174, 640), 'You have too many icons.', font=small, fill=(255, 110, 120))
    back.save(os.path.join(REPO, 'assets', 'shared', 'images', 'raymond', 'wallpaper.jpg'), quality=90)
    print('hecho')


main()
