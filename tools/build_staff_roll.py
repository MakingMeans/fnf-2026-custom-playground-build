"""Los creditos largos, calcados de los de Vs Sonic.exe Unofficial (24/12/2026; docs/PLAN_SUPER.md, 10.1; docs/specs/credits.md).

    python -B tools/build_staff_roll.py

Los pinta states/StaffRollState. Aqui se hacen las piezas:
- `images/staffroll/glow.png` y `glow_letter.png`: el resplandor rojo, medido en su video (con la vineta del rodillo y con la de la carta).
- `images/staffroll/cards/*.jpg`: las capturas de cada mundo (519x295, con su marco), de `.claude/capturas-freeplay/` y `.claude/super-plan/capturas_creditos/`
  (locales). Que captura va con cada mundo, en CARDS.
- `music/staff-roll.ogg` y `fonts/staff-roll.ttf`: su musica y su letra, del mod (D:/fnf-mods, solo lectura).
- `data/staff_roll_beats.json`: los golpes de graves de la cancion, [ms, fuerza], para que lata el rojo.
Los textos estan en `data/staff_roll.json` y se escriben a mano: este guion no los toca.
"""
import json
import os
import shutil
import subprocess
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mods_root import mod_dir  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))).replace('\\', '/') + '/'
SHARED = ROOT + 'assets/shared/'
OUT = SHARED + 'images/staffroll/'
FFMPEG = 'C:/Program Files/Krita (x64)/bin/ffmpeg.exe'
OLD, NEW = ROOT + '.claude/capturas-freeplay/', ROOT + '.claude/super-plan/capturas_creditos/'
# mundo -> capturas, en el orden de sus nodos (n: de las nuevas). Las de Raymond, al final; You Are y Daisuki, solo en el final bueno (lo mira el juego)
CARDS = {
    '1': 'n:lo-fight poems-n-thorns ursed bad-day red-terror', '2': 'n:vamp promenade godrays', '3': 'cat-patella mortal-dash space-girl',
    '4': 'crucify-(yuri-mix) n:heatwave paranoia', '5': 'n:cornered n:found-you n:prey', '6': 'n:casanova mondaylovania',
    '7': 'last-course n:chaos n:silly-billy', '8': 'n:barnacles n:powerscaling', '9': 'n:tetoris n:zavodila n:terminated', '10': 'golden-land dictator',
    '11': 'parasite n:bonetravaganza', '12': 'ultra-field lunadial', '13': 'yararara shotgun-shell n:broken-reality', '1x': 'n:su-vecindad n:the-uprising',
    '2x': 'n:too-slow scarlet', 's': 'hellbent n:yourself', 'l': 'n:ghost-train n:hakurei-ii', '3x': 'n:mew-4-mew future-sound',
    '14': 'n:you-cant-run termination demise n:triple-trouble unbeatable', 'raymond': 'n:tr-bk n:you-are n:daisuki',
}


def glow():
    yy, xx = np.mgrid[0:720, 0:1280].astype(np.float32)
    column = np.interp(yy[:, 0], [0, 200, 250, 300, 360, 420, 520, 570, 620, 680, 719], [0, 1.5, 3, 5, 8, 12.5, 22.5, 28, 35, 41, 43])
    r = np.hypot((xx - 640) / 640, (yy - 360) / 360)
    v = np.interp(r, [0, .44, .58, .72, .9, .96, 1.16, 1.31, 1.45], [1, .98, .9, .8, .6, .55, .29, .13, .08])
    noise = np.random.default_rng(4).random((720, 1280)) - .5
    for name, mask in (('glow', v), ('glow_letter', .35 * v + .65)):
        q = column[:, None] * mask * BRIGHT
        rgb = np.stack([q, q * .09, q * .15], 2) + noise[..., None] * (q[..., None] > 1)  # el ruido quita las bandas
        Image.fromarray(np.clip(rgb, 0, 255).astype('uint8')).save(OUT + name + '.png', optimize=True)


#: Se guardan mas claros y el juego los baja (StaffRollState.BRIGHT): asi puede latir por encima de lo normal sin perder grises.
BRIGHT = 2.2


def cards():
    data = {}
    os.makedirs(OUT + 'cards', exist_ok=True)
    for f in os.listdir(OUT + 'cards'):
        os.remove(OUT + 'cards/' + f)
    for world, names in CARDS.items():
        data[world] = []
        for name in names.split():
            path = NEW + name[2:] + '.png' if name.startswith('n:') else OLD + name + '.png'
            name = name.split(':')[-1]
            im = Image.open(path).convert('RGB')
            if im.size == (1296, 759):
                im = im.crop((8, 31, 1288, 751))
            w, h = 507, 283
            k = max(w / im.width, h / im.height)
            im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
            x, y = (im.width - w) // 2, (im.height - h) // 2
            a = np.asarray(im.crop((x, y, x + w, y + h))).astype(np.float32)
            v, u = np.mgrid[0:h, 0:w]
            shade = 1 - .55 * np.clip(np.hypot((u - w / 2) / (w / 2), (v - h / 2) / (h / 2)) - .55, 0, 1)
            card = Image.new('RGB', (519, 295), (222, 214, 204))
            card.paste(Image.fromarray((a * shade[..., None]).astype('uint8')), (6, 6))
            card.save(OUT + 'cards/' + name + '.jpg', quality=90)
            data[world].append(name)
    return data


def beats(music):
    """Los golpes de graves (30-160 Hz) y su fuerza, de 0 a 1."""
    raw = subprocess.run([FFMPEG, '-v', 'error', '-i', music, '-ac', '1', '-ar', '6000', '-f', 's16le', '-'], capture_output=True, check=True).stdout
    x = np.frombuffer(raw, '<i2').astype(np.float32) / 32768
    hop, win = 100, 512
    n = (len(x) - win) // hop
    s = np.abs(np.fft.rfft(np.stack([x[i * hop:i * hop + win] for i in range(n)]) * np.hanning(win), axis=1))
    f = np.fft.rfftfreq(win, 1 / 6000)
    b = np.log1p(3 * s[:, (f > 30) & (f < 160)].sum(1))
    d = np.maximum(0, np.diff(b, prepend=b[0]))
    peak = d.mean() + 1.6 * d.std()
    found = [i for i in range(2, n - 2) if d[i] > peak and d[i] == d[max(0, i - 10):i + 11].max()]
    top = np.percentile(d[found], 80)
    return [[round(i * 1000 / 60), round(float(min(1, d[i] / top)), 2)] for i in found]


def main():
    sonic = mod_dir('sanic') + '/assets/'
    os.makedirs(OUT, exist_ok=True)
    glow()
    shutil.copyfile(sonic + 'exe/music/creditsroll.ogg', SHARED + 'music/staff-roll.ogg')
    shutil.copyfile(sonic + 'fonts/sonic4.ttf', ROOT + 'assets/fonts/staff-roll.ttf')
    data = {'cards': cards(), 'beats': beats(SHARED + 'music/staff-roll.ogg')}
    with open(SHARED + 'data/staff_roll_beats.json', 'w', encoding='utf-8', newline='\n') as f:
        json.dump(data, f, separators=(',', ':'))
    print('capturas', sum(map(len, data['cards'].values())), '· golpes', len(data['beats']))


if __name__ == '__main__':
    main()
