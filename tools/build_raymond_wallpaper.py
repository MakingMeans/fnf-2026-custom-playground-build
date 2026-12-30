"""El fondo de pantalla que pone Raymond (docs/specs/mischief.md): la foto del usuario, sus peluches de Reimu, entera y centrada sobre ella misma ampliada y
desenfocada (el usuario, 29/12/2026). Uso: python -I tools/build_raymond_wallpaper.py

La foto es art/raymond/wallpaper_reimus.*: para cambiarla por una mas grande basta con dejarla ahi (png, jpg o webp; de haber varias, gana la mayor) y
volver a pasar esto. Es lo unico que hay que hacer: el juego la copia de assets/shared/images/raymond/wallpaper.jpg."""
import glob
import os
from PIL import Image, ImageEnhance, ImageFilter, ImageOps

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
W, H = 1920, 1080


def main():
    files = glob.glob(os.path.join(REPO, 'art', 'raymond', 'wallpaper_reimus.*'))
    photos = [ImageOps.exif_transpose(Image.open(f)).convert('RGB') for f in files]  # las de movil vienen giradas y con la vuelta apuntada
    photo = max(photos, key=lambda im: im.width * im.height)

    back = ImageOps.fit(photo, (W, H), Image.LANCZOS, centering=(0.5, 0.4)).filter(ImageFilter.GaussianBlur(38))
    back = ImageEnhance.Brightness(back).enhance(0.62)
    k = min(W / photo.width, H / photo.height)
    size = (round(photo.width * k), round(photo.height * k))
    at = ((W - size[0]) // 2, (H - size[1]) // 2)
    shade = Image.new('L', (W, H))
    shade.paste(150, (at[0], at[1], at[0] + size[0], at[1] + size[1]))
    back.paste((0, 0, 0), (0, 0), shade.filter(ImageFilter.GaussianBlur(26)))
    sharp = photo.resize(size, Image.LANCZOS)
    if k > 1.2:  # ampliada: un poco de nitidez
        sharp = sharp.filter(ImageFilter.UnsharpMask(2.2, 60, 2))
    back.paste(sharp, at)
    back.save(os.path.join(REPO, 'assets', 'shared', 'images', 'raymond', 'wallpaper.jpg'), quality=92)
    print('hecho: %d x %d, ampliada %.2f veces' % (photo.width, photo.height, k))


if __name__ == '__main__':
    main()
