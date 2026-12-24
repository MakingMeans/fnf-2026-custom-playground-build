"""Icono del ejecutable (20/12/2026, eligio la A): 夜, la letra de "noche" de la intro (金曜夜奏), blanca con brillo rosa
sobre morado oscuro. A 48 px o mas, en KaiTi (la de la intro) con brillo; a 16 y 32, en Yu Gothic Bold, que se lee mejor.
Las fuentes son las de Windows. Escribe art/icons/night/ (16, 32, 64 e iconOG de 600). Desde el 24/12/2026 la build se compila con el
icono de FNF (art/icons/) y este lo pone el propio juego tras el susto de Raymond (tools/build_raymond.py, docs/specs/raymond.md).

uso: python -I tools/build_exe_icon.py"""
import os

from PIL import Image, ImageDraw, ImageFilter, ImageFont

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KAI, GOTB = 'C:/Windows/Fonts/simkai.ttf', 'C:/Windows/Fonts/YuGothB.ttc'
ROSA, MORADO, OSCURO = (255, 92, 200), (70, 20, 96), (24, 8, 36)
LETRA = '夜'


def icon(n):
    s = 4
    big = n * s
    im = Image.new('RGBA', (big, big), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((0, 0, big - 1, big - 1), big // 5, fill=OSCURO + (255,))
    glow = Image.new('RGBA', (big, big))
    ImageDraw.Draw(glow).ellipse((big * .1, big * .1, big * .9, big * .9), fill=MORADO + (255,))
    im.alpha_composite(glow.filter(ImageFilter.GaussianBlur(big / 8)))
    mask = Image.new('L', (big, big))
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, big - 1, big - 1), big // 5, fill=255)
    im.putalpha(Image.composite(im.getchannel('A'), Image.new('L', (big, big)), mask))
    ImageDraw.Draw(im).rounded_rectangle((0, 0, big - 1, big - 1), big // 5, outline=ROSA + (255,), width=max(s, big // 40))
    font = ImageFont.truetype(KAI if n >= 48 else GOTB, int(big * (.8 if n >= 48 else .78)))
    text = Image.new('RGBA', (big, big))
    ImageDraw.Draw(text).text((big / 2, big / 2 + big * .02), LETRA, font=font, fill=(255, 255, 255, 255), anchor='mm')
    if n >= 32:
        shine = Image.new('RGBA', (big, big), ROSA + (0,))
        shine.putalpha(text.getchannel('A').filter(ImageFilter.GaussianBlur(big / 22)).point(lambda v: min(255, v * 2)))
        im.alpha_composite(shine)
    im.alpha_composite(text)
    return im.resize((n, n), Image.LANCZOS)


if __name__ == '__main__':
    for n, name in ((16, 'icon16'), (32, 'icon32'), (64, 'icon64'), (600, 'iconOG')):
        icon(n).save(os.path.join(REPO, 'art', 'icons', 'night', name + '.png'))
        print('hecho', name)
