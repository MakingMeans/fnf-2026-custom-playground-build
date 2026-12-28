#!/usr/bin/env python3
"""Genera el arte del nuevo Freeplay (portadas de mod y de canción) a partir de las carpetas de los mods.

Escribe solo dentro de `assets/shared/images/freeplay/` (y copia el resultado a las builds de `export/` si existen):

  covers/<grupo>.png        400x400, una por grupo de Freeplay (logo o álbum OFICIAL del mod)
  covers/extras/<mod>.png   400x400, las de los mods sueltos que van dentro de "Extras"
  songs/<id-de-canción>.png 300x300, solo canciones con arte oficial por canción en su mod

Reglas:
- Los mods (`D:/fnf-mods`, ruta en `tools/mods_root.py`) son SOLO LECTURA.
- Si el mod trae álbum propio (V-Slice: `albumRoll`), se usa tal cual; si no, recorte cuadrado de su fondo/arte
  con el logo real encima (primer fotograma si el logo es una hoja de sprites con XML).
- Única descarga de internet: la miniatura de GameBanana de OEEA (el mod no trae logo propio). Se guarda en
  `art/freeplay_downloads/` para que el script sea reproducible sin red; solo se abre con Pillow.
- Idempotente: se puede ejecutar las veces que haga falta; sobrescribe lo mismo.

Uso:  python tools/build_freeplay_art.py            (genera todo y copia a export/)
      python tools/build_freeplay_art.py --no-copy  (no copia a export/)
      python tools/build_freeplay_art.py --sheets DIR  (además guarda las hojas de contactos en DIR)
"""
import os
import re
import shutil
import sys
import urllib.request
import xml.etree.ElementTree as ET

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
sys.path.insert(0, HERE)
try:
    from mods_root import MODS as MODS_ROOT  # type: ignore
except Exception:  # pragma: no cover
    MODS_ROOT = "D:/fnf-mods"
MODS_ROOT = str(MODS_ROOT).replace("\\", "/").rstrip("/")

OUT = os.path.join(REPO, "assets", "shared", "images", "freeplay")
OUT_COVERS = os.path.join(OUT, "covers")
OUT_EXTRAS = os.path.join(OUT_COVERS, "extras")
OUT_SONGS = os.path.join(OUT, "songs")
DOWNLOADS = os.path.join(REPO, "art", "freeplay_downloads")

MOD_SIZE = 400
# Canciones de Extras sin arte propio cuya captura de escenario no sirve: llevan la portada de su mod (18/12/2026)
EXTRA_SONG_COVERS = {"akage-reimagined": "akage", "oeea": "oeea"}
SONG_SIZE = 300

OEEA_URL = "https://images.gamebanana.com/img/ss/mods/6af52a9ab1e81.jpg"
OEEA_FILE = os.path.join(DOWNLOADS, "oeea_gb_thumb.jpg")


def M(*parts):
    """Ruta dentro de la carpeta de mods."""
    return os.path.join(MODS_ROOT, *parts)


# ----------------------------------------------------------------------------------------------------------
# Utilidades de imagen
# ----------------------------------------------------------------------------------------------------------
def load(path):
    im = Image.open(path)
    im.load()
    return im.convert("RGBA")


def trim(im, pad=0):
    """Recorta al rectángulo con alfa visible."""
    bbox = im.getchannel("A").point(lambda v: 255 if v > 12 else 0).getbbox()
    if bbox is None:
        return im
    x0, y0, x1, y1 = bbox
    return im.crop((max(0, x0 - pad), max(0, y0 - pad), min(im.width, x1 + pad), min(im.height, y1 + pad)))


def first_frame(png, xml=None, prefix=None):
    """Primer fotograma de una hoja de sprites (XML Sparrow). Respeta frameX/frameY y recorta al contenido."""
    sheet = load(png)
    xml = xml or os.path.splitext(png)[0] + ".xml"
    if not os.path.exists(xml):
        return trim(sheet)
    root = ET.parse(xml).getroot()
    subs = root.findall("SubTexture")
    pick = None
    for s in subs:
        n = s.get("name", "")
        if prefix is not None and not n.startswith(prefix):
            continue
        pick = s
        break
    if pick is None:
        pick = subs[0]
    x, y, w, h = (int(pick.get(k)) for k in ("x", "y", "width", "height"))
    fx, fy = int(pick.get("frameX", 0)), int(pick.get("frameY", 0))
    fw, fh = int(pick.get("frameWidth", w)), int(pick.get("frameHeight", h))
    canvas = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
    canvas.paste(sheet.crop((x, y, x + w, y + h)), (-fx, -fy))
    return trim(canvas)


def cover_crop(im, size, focus=(0.5, 0.5), zoom=1.0):
    """Recorte cuadrado (sin estirar). `focus` = punto del recorte en [0,1]; `zoom` > 1 acerca."""
    w, h = im.size
    side = min(w, h) / zoom
    cx = focus[0] * w
    cy = focus[1] * h
    x0 = min(max(cx - side / 2, 0), w - side)
    y0 = min(max(cy - side / 2, 0), h - side)
    box = (int(round(x0)), int(round(y0)), int(round(x0 + side)), int(round(y0 + side)))
    return im.crop(box).resize((size, size), Image.LANCZOS)


def vignette(im, strength=0.55):
    w, h = im.size
    mask = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(mask)
    d.ellipse((-w * 0.25, -h * 0.25, w * 1.25, h * 1.25), fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(w / 5))
    black = Image.new("RGBA", (w, h), (0, 0, 0, 255))
    dark = Image.composite(im, black, mask)
    return Image.blend(im, dark, strength)


def gradient(size, top, bottom):
    g = Image.new("RGBA", (size, size))
    px = g.load()
    for y in range(size):
        t = y / (size - 1)
        c = tuple(round(top[i] + (bottom[i] - top[i]) * t) for i in range(3)) + (255,)
        for x in range(size):
            px[x, y] = c
    return g


def paste_logo(bg, logo, max_w=0.88, max_h=0.62, cy=0.5, shadow=True):
    """Pone el logo centrado (con sombra para que se lea) dentro de `bg`."""
    S = bg.width
    logo = trim(logo)
    r = min(S * max_w / logo.width, S * max_h / logo.height)
    lg = logo.resize((max(1, round(logo.width * r)), max(1, round(logo.height * r))), Image.LANCZOS)
    x = (S - lg.width) // 2
    y = int(S * cy - lg.height / 2)
    if shadow:
        sh = Image.new("RGBA", bg.size, (0, 0, 0, 0))
        a = lg.getchannel("A").point(lambda v: int(v * 0.85))
        blk = Image.new("RGBA", lg.size, (0, 0, 0, 255))
        blk.putalpha(a)
        sh.alpha_composite(blk, (x + 3, y + 5))
        sh = sh.filter(ImageFilter.GaussianBlur(5))
        bg.alpha_composite(sh)
    bg.alpha_composite(lg, (x, y))
    return bg


def darken(im, f):
    return ImageEnhance.Brightness(im).enhance(f)


def logo_cover(bg, logo, size=MOD_SIZE, dark=0.55, vign=0.45, **kw):
    """Fondo (cualquier tamaño) recortado + logo encima."""
    if isinstance(bg, tuple):  # (path, focus, zoom)
        path, focus, zoom = (list(bg) + [None, None])[:3]
        bgim = cover_crop(load(path), size, focus or (0.5, 0.5), zoom or 1.0)
    else:
        bgim = bg.resize((size, size), Image.LANCZOS) if bg.size != (size, size) else bg
    bgim = darken(bgim, dark)
    if vign:
        bgim = vignette(bgim, vign)
    return paste_logo(bgim, logo, **kw)


def save_png(im, path, size):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im = im.convert("RGBA")
    if im.size != (size, size):
        im = im.resize((size, size), Image.LANCZOS)
    # Sin alfa útil: guardar RGB (más pequeño)
    if im.getchannel("A").getextrema()[0] == 255:
        im = im.convert("RGB")
    im.save(path, "PNG", optimize=True)


def square_pad(im, size, bg=(18, 18, 24)):
    """Para arte que ya es (casi) cuadrado."""
    return cover_crop(im, size)


# ----------------------------------------------------------------------------------------------------------
# Portadas de mod
# ----------------------------------------------------------------------------------------------------------
def build_mod_covers(report):
    S = MOD_SIZE
    covers = {}  # id -> (imagen, origen)

    # --- Mario's Madness: logo real sobre el castillo rojo del menú principal
    bg = load(M("marios-madness-v2", "assets", "images", "mainmenu", "bgs", "bg0.png"))
    base = gradient(S, (10, 0, 0), (70, 6, 6))
    strip = bg.resize((S * 4, round(bg.height * S * 4 / bg.width)), Image.LANCZOS)
    base.alpha_composite(strip.crop((S, 0, S * 3, strip.height)).resize((S, round(strip.height / 2))), (0, S - round(strip.height / 2)))
    covers["mario_madness"] = (paste_logo(base, load(M("marios-madness-v2", "assets", "images", "title", "MMv2LogoFINAL.png")), 0.92, 0.9, 0.5),
                               "logo MMv2LogoFINAL + castillo del menú (bgs/bg0)")

    # --- Sonic.exe: logo (webp) sobre su fondo rojo de menú (NewTitleMenuBG) oscurecido
    red = load(M("vs-sonic-exe", "contents", "STORY MODE", "images", "tt", "bgx", "NewTitleMenuBG.webp"))
    bgim = darken(cover_crop(red, S, (0.5, 0.5)), 0.5)
    covers["sonic_exe"] = (paste_logo(vignette(bgim, 0.55), load(M("vs-sonic-exe", "assets", "exe", "mainmenu", "logo.webp")), 0.96, 0.8, 0.5),
                           "logo mainmenu/logo.webp + fondo NewTitleMenuBG (rojo)")

    # --- Dustin
    d = M("friday-night-dustin", "mods", "dustin", "images")
    bgim = cover_crop(load(os.path.join(d, "menus", "covers", "Thermal-Shock.jpg")), S, (0.5, 0.5))
    bgim = darken(bgim.filter(ImageFilter.GaussianBlur(10)), 0.35)
    covers["dustin"] = (paste_logo(vignette(bgim, 0.4), load(os.path.join(d, "menus", "main", "logo.png")), 0.97, 0.85, 0.5),
                        "logo menus/main/logo.png + portada de Thermal Shock desenfocada")

    # --- Gorefield
    g = M("gorefield", "mods", "gorefield", "images", "menus")
    logo = first_frame(os.path.join(g, "logoMod.png"), prefix="logo bumpin0000")
    covers["gorefield"] = (logo_cover((os.path.join(g, "menuBG.png"), (0.7, 0.5), 1.0), logo, dark=0.45, max_w=0.94, max_h=0.7, cy=0.42),
                           "logo logoMod.png (1.er fotograma) + fondo menuBG (Garfield)")

    # --- Ourple Guy
    o = M("vs-ourple-guy", "assets", "images")
    logo = first_frame(os.path.join(o, "logobump.png"))
    bgim = gradient(S, (24, 8, 48), (70, 24, 110))
    covers["ourple_guy"] = (paste_logo(vignette(bgim, 0.3), logo, 0.95, 0.85, 0.5),
                            "logo logobump.png (1.er fotograma) sobre degradado morado")

    # --- Bikini Horrors
    b = M("bikini-horrors", "mods", "bikini-horrors", "images", "menus")
    logo = load(os.path.join(b, "titlescreen", "terror_y_diversion.png"))
    covers["bikini_horrors"] = (logo_cover((os.path.join(b, "menuBG.png"), (0.5, 0.5), 1.0), logo, dark=0.75, max_w=0.96, max_h=0.85),
                                "logo titlescreen/terror_y_diversion.png + fondo menuBG")

    # --- Goddess Reflux Funkin (Femme): su logo sobre las botellas de su bar
    g = M("goddess-femme", "mods", "Drunkness", "images")
    covers["goddess_femme"] = (logo_cover((os.path.join(g, "stages", "pandemonium", "bottlerack.png"), (0.5, 0.5), 1.0),
                                          trim(load(os.path.join(g, "menus", "titlescreen", "drunknessLogo.png"))), dark=0.7, max_w=0.96, max_h=0.85),
                               "logo titlescreen/drunknessLogo.png + stages/pandemonium/bottlerack")

    # --- Petrifying Plumbers (Buggy): su logo sobre el pasillo de Star Gamble
    covers["power_star"] = (paste_logo(vignette(darken(star_gamble_hall(), 0.6), 0.3), trim(load(M("power-star-archives", "assets", "images", "mainmenu", "pplogo.png"))),
                                       0.92, 0.8, 0.5),
                            "logo mainmenu/pplogo.png sobre el pasillo de la cancion")

    # --- ANIMANIA!: la portada de album del propio mod (el volumen 1, con su logo)
    covers["animania"] = (cover_crop(load(M("animania060", "assets", "images", "animania-freeplay", "albumRoll", "animania05.png")), MOD_SIZE),
                          "portada de album albumRoll/animania05.png")

    # --- Vocaloid: collage de los álbumes del pack + rótulo oficial "Vocaloid Pack"
    ar = M("vocaloid-pack", "images", "freeplay", "albumroll")
    tiles = [f for f in sorted(os.listdir(ar)) if f.endswith(".png") and not f.endswith("-text.png")]
    cols = 4
    cell = S // cols
    mos = Image.new("RGBA", (S, S), (10, 10, 20, 255))
    for i, f in enumerate(tiles[: cols * cols]):
        t = cover_crop(load(os.path.join(ar, f)), cell)
        mos.alpha_composite(t, ((i % cols) * cell, (i // cols) * cell))
    mos = darken(mos.filter(ImageFilter.GaussianBlur(1.2)), 0.42)
    logo = first_frame(os.path.join(ar, "vocaloid-text.png"), prefix="idle0000")
    covers["vocaloid"] = (paste_logo(vignette(mos, 0.35), logo, 0.9, 0.5, 0.5),
                          "rótulo albumroll/vocaloid-text.png + mosaico de sus álbumes")

    # --- DDTO+: logo "Doki Doki Takeover+" (abajo a la derecha de gallery/logos.png)
    dk = M("doki-doki-takeover-plus", "assets", "images", "gallery")
    sheet = load(os.path.join(dk, "logos.png"))
    logo = sheet.crop((1105, 660, 2008, 1333))
    covers["ddto"] = (logo_cover((os.path.join(dk, "menuBG.png"), (0.5, 0.5), 1.0), logo, dark=0.85, vign=0.25, max_w=0.94, max_h=0.8),
                      "logo gallery/logos.png (Takeover+) + fondo menuBG")

    # --- Whitty X-PANSION: logo sobre el degradado naranja/azul de su portada de Vol.1
    w = M("whitty-x-pansion", "images")
    alb = load(os.path.join(w, "freeplay", "albumRoll", "whittyvol1v1.png"))
    bgim = cover_crop(alb, S).filter(ImageFilter.GaussianBlur(14))
    covers["whitty"] = (paste_logo(vignette(darken(bgim, 0.62), 0.3), load(os.path.join(w, "whittyLogo.png")), 0.96, 0.85, 0.5),
                        "logo whittyLogo.png + degradado de su álbum whittyvol1v1")

    # --- Mid-Fight Masses: álbum oficial
    covers["mid_fight_masses"] = (cover_crop(load(M("mid-fight-masses", "images", "freeplay", "albumRoll", "mfm.png")), S),
                                  "ÁLBUM albumRoll/mfm.png")

    # --- Pibby
    p = M("pibby-apocalypse", "images")
    logo = first_frame(os.path.join(p, "logoBumpin.png"))
    bgim = cover_crop(load(os.path.join(p, "ss", "bg.png")), S, (0.5, 0.5)).filter(ImageFilter.GaussianBlur(5))
    covers["pibby"] = (paste_logo(vignette(darken(bgim, 0.4), 0.5), logo, 0.97, 0.7, 0.5),
                       "logo logoBumpin.png (1.er fotograma) + aula de ss/bg.png desenfocada")

    # --- Entity
    e = M("entity-demo", "assets", "images", "menuassets")
    covers["entity"] = (logo_cover((os.path.join(e, "titleScreen", "bg.png"), (0.55, 0.5), 1.0), load(os.path.join(e, "titleScreen", "logoDemo.png")),
                                   dark=0.7, max_w=0.94, max_h=0.84),
                        "logo titleScreen/logoDemo.png + fondo titleScreen/bg")

    # --- Hit Single
    h = M("hit-single", "assets", "shared", "images", "menus")
    bgim = gradient(S, (8, 12, 16), (26, 34, 40))
    logo = load(os.path.join(h, "title.png"))
    # el rótulo es de 641 px: agrandarlo con LANCZOS queda bien (es texto plano)
    covers["hit_single"] = (paste_logo(vignette(bgim, 0.3), logo, 0.94, 0.5, 0.5),
                            "logo menus/title.png sobre degradado oscuro")

    # --- Touhou Funkin': logo del mod (kanji) sobre la mansión
    t = M("touhou-funkin", "mods", "flowering", "images")
    logo = first_frame(os.path.join(t, "logoBumpin.png"), prefix="logoBumpin0000")
    covers["touhou_funkin"] = (logo_cover((os.path.join(t, "mansion.png"), (0.5, 0.5), 1.0), logo, dark=0.8, vign=0.3, max_w=0.8, max_h=0.84),
                               "logo logoBumpin.png (1.er fotograma) + fondo mansion.png")

    # --- Crossed Out
    c = M("indie-cross-crossed-out", "assets", "images", "menus")
    key = load(os.path.join(c, "loading", "Loading_screen.png"))
    logo = first_frame(os.path.join(c, "title", "logoBumpin.png"), prefix="logo bumpin instance 10000")
    bgim = darken(cover_crop(key, S, (0.5, 0.55)), 0.62)
    top = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    td = ImageDraw.Draw(top)
    for y in range(S // 2):
        td.line((0, y, S, y), fill=(0, 0, 0, int(190 * (1 - y / (S / 2)))))
    bgim.alpha_composite(top)
    covers["crossed_out"] = (paste_logo(vignette(bgim, 0.2), logo, 0.96, 0.4, 0.2), "logo title/logoBumpin.png (1.er fotograma) + arte de loading/Loading_screen")

    # --- VAMP: álbum oficial
    covers["vamp"] = (cover_crop(load(M("vs-vamp", "images", "freeplay", "albumRoll", "vampvol1.png")), S), "ÁLBUM albumRoll/vampvol1.png")

    # --- Evil B01-K1LL3R: el álbum de su semana
    covers["evil_bk"] = (cover_crop(load(M("evil-b01-k1ll3r", "images", "menu", "freeplay", "album", "ebk", "album.png")), S), "ÁLBUM album/ebk/album.png")

    # --- Funky Murder Night
    f = M("funky-murder-night", "images", "Menu_md")
    logo = first_frame(os.path.join(f, "logo_bumpin.png"))
    covers["funky_murder_night"] = (logo_cover((os.path.join(f, "BG.png"), (0.5, 0.5), 1.0), logo, dark=0.8, max_w=0.96, max_h=0.7),
                                    "logo Menu_md/logo_bumpin.png (1.er fotograma) + Menu_md/BG")
    return covers


def build_extra_covers(report):
    """Mods sueltos de "Extras": una portada cada uno + collage."""
    S = MOD_SIZE
    ex = {}
    # Akage Reimagined: icono del mod
    ak = load(M("akage-reimagined", "_polymod_icon.png"))
    ex["akage"] = (cover_crop(ak, S), "icono _polymod_icon.png")
    # OEEA: miniatura de GameBanana (descargada)
    ensure_oeea()
    ex["oeea"] = (cover_crop(load(OEEA_FILE), S, (0.59, 0.5), 1.0), "miniatura GameBanana (descargada)")
    # Ghost Train: álbum
    ex["ghost_train"] = (cover_crop(load(M("ghost-train", "images", "freeplay", "albumRoll", "GhostTrain.png")), S), "ÁLBUM GhostTrain.png")
    # Hakurei II
    ex["hakurei2"] = (cover_crop(load(M("hakurei-ii", "images", "covers", "hakurei2.png")), S), "portada covers/hakurei2.png")
    # QT
    q = M("qt-psyched-up", "assets", "images")
    logo = first_frame(os.path.join(q, "logoBumpin.png"))
    bgim = gradient(S, (60, 12, 40), (120, 24, 70))
    ex["qt"] = (paste_logo(vignette(bgim, 0.3), logo, 0.9, 0.7, 0.5), "logo logoBumpin.png (1.er fotograma)")
    # Atrocity
    ex["atrocity"] = (cover_crop(load(M("skeletons-vs-jellybean", "pack.png")), S), "pack.png")
    # Hex
    hx = M("hex-v3", "hex", "ui", "hex", "main-menu", "title", "logo.png")
    bgim = gradient(S, (4, 60, 90), (8, 150, 200))
    ex["hex"] = (paste_logo(vignette(bgim, 0.3), load(hx), 0.92, 0.8, 0.5), "logo main-menu/title/logo.png")
    # DDTO Bad Ending
    bd = M("doki-doki-takeover-bad-ending", "assets", "images")
    logo = first_frame(os.path.join(bd, "logoBumpin.png"))
    bgim = gradient(S, (30, 0, 0), (90, 10, 14))
    ex["ddto_bad_ending"] = (paste_logo(vignette(bgim, 0.3), logo, 0.94, 0.8, 0.5), "logo logoBumpin.png (1.er fotograma)")
    return ex


def build_extras_collage(ex):
    """Collage ordenado de las portadas de los mods de Extras, con la palabra EXTRAS."""
    S = MOD_SIZE
    order = ["akage", "oeea", "ghost_train", "hakurei2", "qt", "atrocity", "hex"]
    bg = gradient(S, (20, 16, 36), (44, 24, 72))
    d = ImageDraw.Draw(bg)
    gap = 12
    big, small = 118, 88
    top = 100
    tiles = []
    for j in range(3):  # fila 1: 3 grandes
        tiles.append((order[j], (S - (3 * big + 2 * gap)) // 2 + j * (big + gap), top, big))
    for j in range(4):  # fila 2: 4 pequeñas
        tiles.append((order[3 + j], (S - (4 * small + 3 * gap)) // 2 + j * (small + gap), top + big + gap + 6, small))
    for k, x, y, cell in tiles:
        im = ex[k][0].resize((cell, cell), Image.LANCZOS).convert("RGBA")
        bg.alpha_composite(Image.new("RGBA", (cell + 6, cell + 6), (255, 255, 255, 235)), (x - 3, y - 3))
        bg.alpha_composite(im, (x, y))
    # Rótulo EXTRAS (fuente del sistema; si falta, la por defecto)
    font = None
    for fp in ("C:/Windows/Fonts/ariblk.ttf", "C:/Windows/Fonts/arialbd.ttf", "C:/Windows/Fonts/impact.ttf"):
        if os.path.exists(fp):
            font = ImageFont.truetype(fp, 64)
            break
    if font is None:
        font = ImageFont.load_default()
    text = "EXTRAS"
    bb = d.textbbox((0, 0), text, font=font)
    tw, th = bb[2] - bb[0], bb[3] - bb[1]
    tx, ty = (S - tw) // 2 - bb[0], 26 - bb[1]
    for dx, dy in ((3, 3), (2, 4), (4, 2)):
        d.text((tx + dx, ty + dy), text, font=font, fill=(0, 0, 0, 255))
    d.text((tx, ty), text, font=font, fill=(255, 236, 120, 255), stroke_width=2, stroke_fill=(40, 10, 60, 255))
    return bg


def ensure_oeea():
    """Descarga (una vez) la miniatura de GameBanana de OEEA. Solo se abre con Pillow; nunca se ejecuta."""
    if os.path.exists(OEEA_FILE):
        return
    os.makedirs(DOWNLOADS, exist_ok=True)
    req = urllib.request.Request(OEEA_URL, headers={"User-Agent": "Mozilla/5.0"})
    with urllib.request.urlopen(req, timeout=60) as r, open(OEEA_FILE, "wb") as f:
        f.write(r.read())


# ----------------------------------------------------------------------------------------------------------
# Portadas de canción
# ----------------------------------------------------------------------------------------------------------
def song_sources():
    """id de canción -> (ruta, foco, zoom, nota). Siempre un recorte cuadrado que llena la portada; zoom > 1 quita márgenes."""
    S = {}
    sx = M("vs-sonic-exe", "assets", "exe")
    for sid, rel in {
        "fatality": "freeplayassets/covers/fatality.webp",
        "endless-jp": "freeplayassets/covers/endless-jp.webp",
        "found-you": "freeplayassets/covers/found-you.webp",
        "prey": "freeplayassets/covers/prey.webp",
        "chaos": "freeplayassets/covers/chaos.webp",
        "endless-us": "freeplayassets/covers/endless-us.webp",
        "fight-or-flight": "freeplayassets/covers/fight-or-flight.webp",
        "godspeed": "freeplayassets/covers/godspeed.webp",
        "vanilla-milk": "freeplayassets/covers/vanilla-milk.webp",
        "chocolate-milk": "freeplayassets/covers/chocolate-milk.webp",
        "you-cant-run": "cover/you-cant-run.webp",
        "triple-trouble": "cover/triple-trouble.webp",
        "fate": "freeplayassets/covers/fate.webp",
        "gotta-go": "freeplayassets/covers/gotta-go.webp",
        "yourself": "cover/yourself.webp",
        "too-slow": "cover/too-slow.webp",
        "hellbent": "freeplayassets/covers/hellbent.webp",
    }.items():
        S[sid] = (os.path.join(sx, *rel.split("/")), (0.5, 0.5), 1.0, "Sonic.exe " + rel)
    # foco a mano donde el centro corta la cara
    S["found-you"] = (S["found-you"][0], (0.62, 0.5), 1.0, S["found-you"][3])
    S["prey"] = (S["prey"][0], (0.5, 0.5), 1.0, S["prey"][3])
    S["fight-or-flight"] = (S["fight-or-flight"][0], (0.5, 0.5), 1.0, S["fight-or-flight"][3])
    S["fate"] = (S["fate"][0], (0.62, 0.5), 1.0, S["fate"][3])
    S["yourself"] = (S["yourself"][0], (0.55, 0.5), 1.0, S["yourself"][3])
    S["triple-trouble"] = (S["triple-trouble"][0], (0.55, 0.5), 1.0, S["triple-trouble"][3])

    # Bikini Horrors
    bh = M("bikini-horrors", "mods", "bikini-horrors", "images", "menus", "covers")
    for sid, f in {"paracetamol": "paracetamol", "rempalago": "rempalago", "trick-or-trouble": "trick-or-trouble",
                   "steamunlocked": "steamunlocked", "powerscaling": "powerscaling", "barnacles": "barnacles",
                   "miles-de-likes": "miles-de-likes", "pop-a-corn": "pop-a-corn", "sorry-missclick": "sorry-missclick",
                   "flintstone": "flintstone", "pool-parti": "pool-parti"}.items():
        S[sid] = (os.path.join(bh, f + ".png"), (0.5, 0.5), 1.0, "Bikini Horrors covers/%s.png" % f)

    # Pack Vocaloid
    ar = M("vocaloid-pack", "images", "freeplay", "albumroll")
    voc = {
        "bad-apple": "badapple", "bad-apple-sekai": "badapplesekai",
        "bake-no-hana": "bakenohana", "bake-no-hana-sekai": "bakenohana",
        "baumkuchen-end-credits": "baumkuchenendcredits", "birdbrain": "birdbrain",
        "butcher-vanity": "butchervanity", "ego-renegade-boy": "egorenegadeboy",
        "hito-mania": "hitomania", "human": "human",
        "kyu-kurarin": "kyukurarin", "kyu-kurarin-sekai": "kyukurarin",
        "looping-the-rooms": "loopingtherooms", "machine-love": "machinelove",
        "medicine": "medicine", "mesmerizer": "mesmerizer", "monitoring": "monitoring",
        "monitoring-best-friend-remix": "monitoringbestfriendremix", "popipo": "popipo",
        "retry-now": "retrynow", "spoken-for": "spokenfor", "static": "static",
        "tetoris": "tetoris", "teto-the-31st": "tetothe31st", "weathergirl": "weathergirl",
        "young-girl-a": "younggirla",
    }
    for sid, f in voc.items():
        S[sid] = (os.path.join(ar, f + ".png"), (0.5, 0.5), 1.0, "Vocaloid albumroll/%s.png" % f)

    # Dustin (300x300 oficiales)
    dc = M("friday-night-dustin", "mods", "dustin", "images", "menus", "covers")
    for sid, f in {"avulsion": "Avulsion", "bonetravaganza": "Bonetravaganza", "broken-reality": "Broken-Reality",
                   "cornered": "Cornered", "heatwave": "Heatwave", "kinemorto": "Kinemorto",
                   "perseverance": "Perseverance", "the-uprising": "The-Uprising", "thermal-shock": "Thermal-Shock",
                   "you-are": "You-Are"}.items():
        S[sid] = (os.path.join(dc, f + ".jpg"), (0.5, 0.5), 1.0, "Dustin menus/covers/%s.jpg" % f)

    # Ourple Guy: las recreativas de su Freeplay, a todo lo ancho: la pantalla con el título, los mandos y parte del dibujo
    oa = M("vs-ourple-guy", "assets", "images", "freeplay", "arcade")
    for sid in ("bite", "dismantle", "lore", "midnight", "terminated"):
        S[sid] = (os.path.join(oa, sid + ".png"), (0.5, 0.54), 1.0, "Ourple freeplay/arcade/%s.png (recreativa)" % sid)

    # Entity: sus 'freeplay/1-5.png' son solo fondos borrosos de escenario (sin arte por canción): no se usan.

    # Mid-Fight Masses (metadatos: albums)
    mf = M("mid-fight-masses", "images", "freeplay", "albumRoll")
    S["casanova"] = (os.path.join(mf, "selever.png"), (0.5, 0.5), 1.0, "MFM albumRoll/selever.png")
    for sid in ("parish", "worship", "zavodila", "gospel"):
        S[sid] = (os.path.join(mf, "mfm.png"), (0.5, 0.5), 1.0, "MFM albumRoll/mfm.png")

    # Whitty X-PANSION
    wf = M("whitty-x-pansion", "images", "freeplay", "albumRoll")
    for sid, f in {"lo-fight": "whittyvol1v1", "overhead": "whittyvol1v2", "ballistic": "whittyvol1v3",
                   "lo-fight-erect": "whittyvol1erect", "overhead-erect": "whittyvol1erect"}.items():
        S[sid] = (os.path.join(wf, f + ".png"), (0.5, 0.5), 1.0, "Whitty albumRoll/%s.png" % f)

    # VAMP
    vf = M("vs-vamp", "images", "freeplay", "albumRoll", "vampvol1.png")
    for sid in ("vamp", "violent", "vivacious"):
        S[sid] = (vf, (0.5, 0.5), 1.0, "VAMP albumRoll/vampvol1.png")

    # Ghost Train y Hakurei II
    S["ghost-train"] = (M("ghost-train", "images", "freeplay", "albumRoll", "GhostTrain.png"), (0.5, 0.5), 1.0, "Ghost Train albumRoll/GhostTrain.png")
    S["hakurei-ii"] = (M("hakurei-ii", "images", "covers", "hakurei2.png"), (0.5, 0.5), 1.0, "Hakurei II covers/hakurei2.png")
    # ANIMANIA!: la portada de su album, para las dos
    for sid in ("dad-battle", "winter-horrorland"):
        S[sid] = (M("animania060", "assets", "images", "animania-freeplay", "albumRoll", "animania05.png"), (0.5, 0.5), 1.0, "ANIMANIA! albumRoll/animania05.png")
    # Evil B01-K1LL3R: el álbum de su semana
    for sid in ("launch-sequence", "tr-bk", "killbind"):
        S[sid] = (M("evil-b01-k1ll3r", "images", "menu", "freeplay", "album", "ebk", "album.png"), (0.5, 0.5), 1.0, "Evil BK album/ebk/album.png")
    # las que traen margen propio (franjas negras, marco blanco...), por dentro
    for sid, zoom in {"birdbrain": 1.92, "hakurei-ii": 1.12, "monitoring-best-friend-remix": 1.155}.items():
        path, focus, _, note = S[sid]
        S[sid] = (path, focus, zoom, note)
    return S


def star_gamble_hall():
    """El pasillo de Star Gamble (el primer fotograma del atlas ya portado), cuadrado."""
    return cover_crop(first_frame(os.path.join(REPO, "assets", "base_game", "shared", "images", "star-gamble", "hallway.png")), MOD_SIZE, (0.42, 0.5), 1.25)


def star_gamble_cover():
    """La portada de Star Gamble: los dibujos de su pausa (Buggy y BF corriendo) sobre el pasillo."""
    folder = M("power-star-archives", "assets", "images", "pause", "hallway")
    im = vignette(star_gamble_hall(), 0.3)
    S = im.width
    for name, height, x, y in (("hallway3.png", 0.74, 0.02, 0.03), ("hallway2.png", 0.5, 0.42, 0.48)):
        cut = trim(load(os.path.join(folder, name)))
        cut = cut.resize((round(cut.width * S * height / cut.height), round(S * height)), Image.LANCZOS)
        im.alpha_composite(cut, (round(S * x), round(S * y)))
    return im


def build_song_covers(report):
    out = {}
    for sid, (path, focus, zoom, note) in sorted(song_sources().items()):
        if not os.path.exists(path):
            report.append("FALTA el archivo de %s: %s" % (sid, path))
            continue
        res = Image.new("RGBA", (SONG_SIZE, SONG_SIZE), (0, 0, 0, 255))  # sin huecos transparentes (las recreativas)
        res.alpha_composite(cover_crop(load(path), SONG_SIZE, focus, zoom))
        out[sid] = (res, note)
    return out


# ----------------------------------------------------------------------------------------------------------
# Hojas de contactos
# ----------------------------------------------------------------------------------------------------------
def contact_sheet(items, cell, cols, path):
    font = ImageFont.load_default()
    rows = (len(items) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * (cell + 8) + 8, rows * (cell + 24) + 8), (40, 40, 48))
    d = ImageDraw.Draw(sheet)
    for i, (name, im) in enumerate(items):
        x = 8 + (i % cols) * (cell + 8)
        y = 8 + (i // cols) * (cell + 24)
        t = im.convert("RGBA").resize((cell, cell), Image.LANCZOS)
        bgc = Image.new("RGBA", t.size, (0, 0, 0, 255))
        bgc.alpha_composite(t)
        sheet.paste(bgc.convert("RGB"), (x, y + 14))
        d.text((x, y), name[: cell // 6], fill=(255, 255, 120), font=font)
    sheet.save(path)


# ----------------------------------------------------------------------------------------------------------
def copy_to_builds():
    copied = []
    for build in ("debug", "release"):
        base = os.path.join(REPO, "export", build, "windows", "bin")
        if not os.path.isdir(base):
            continue
        dst = os.path.join(base, "assets", "shared", "images", "freeplay")
        if os.path.isdir(dst):
            shutil.rmtree(dst)
        shutil.copytree(OUT, dst)
        copied.append(dst)
    return copied


def main():
    try:
        sys.stdout.reconfigure(encoding="utf-8")
    except Exception:
        pass
    args = sys.argv[1:]
    sheets_dir = None
    if "--sheets" in args:
        sheets_dir = args[args.index("--sheets") + 1]
    report = []

    mods = build_mod_covers(report)
    extras = build_extra_covers(report)
    mods["extras"] = (build_extras_collage(extras), "collage de logos/portadas de los mods de Extras + rótulo EXTRAS")

    for gid, (im, note) in mods.items():
        save_png(im, os.path.join(OUT_COVERS, gid + ".png"), MOD_SIZE)
    for k, (im, note) in extras.items():
        save_png(im, os.path.join(OUT_EXTRAS, k + ".png"), MOD_SIZE)
    songs = build_song_covers(report)
    for sid, key in EXTRA_SONG_COVERS.items():
        songs[sid] = (extras[key][0], "la de su mod en Extras (%s)" % key)
    songs["star-gamble"] = (star_gamble_cover(), "Power Star pause/hallway/hallway3 y 2, sobre su pasillo")
    for sid, (im, note) in songs.items():
        save_png(im, os.path.join(OUT_SONGS, sid + ".png"), SONG_SIZE)

    print("Portadas de mod:", len(mods), "| extras sueltas:", len(extras), "| canciones:", len(songs))
    for gid, (_, note) in mods.items():
        print("  mod  %-20s %s" % (gid, note))
    for k, (_, note) in extras.items():
        print("  xtra %-20s %s" % (k, note))
    for sid, (_, note) in songs.items():
        print("  song %-30s %s" % (sid, note))
    for r in report:
        print("AVISO:", r)

    if sheets_dir:
        os.makedirs(sheets_dir, exist_ok=True)
        contact_sheet([(k, v[0]) for k, v in mods.items()], 200, 6, os.path.join(sheets_dir, "sheet_mods.png"))
        contact_sheet([(k, v[0]) for k, v in songs.items()], 140, 12, os.path.join(sheets_dir, "sheet_songs.png"))
    if "--no-copy" not in args:
        for d in copy_to_builds():
            print("copiado a", d)


if __name__ == "__main__":
    main()
