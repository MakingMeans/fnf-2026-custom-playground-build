"""El incendio de W13 (docs/specs/map-events.md, evento `ray`; el usuario, 26/12/2026): el muro de fuego de Angel Island, de Sonic the Hedgehog 3, y sus sonidos.

El material lo mandó él y está en `.claude/s3k/` (local, fuera de git): la hoja `muro_sonic3.png` (recortada por Paraemon; SEGA) y `zip/`, los sonidos de
Sonic 3 & Knuckles por número (extraídos por Mr Lange).

Salen:
- `images/overworld/events/firewall.png`, 256 x 256, lo que `objects/events/WorldFire` monta por columnas: a la izquierda la hoja tal cual y a la derecha en
  espejo; de arriba abajo, el borde de arriba (64 filas), el bloque que se repite (128) y el borde de abajo (64). El morado de la hoja es lo transparente.
- `sounds/events/fire_catch` (prende, 43), `fire_wall` (el muro que sube, CC con C2 encima), `fire_loop` (el fuego en bucle, C2; `fire_chase`, el mismo mas fuerte) y `fire_burst` (se va, 48),
  cada uno al volumen del que habia antes.

    python -B tools/build_world13_fire.py
"""
import os
import subprocess
import wave
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EVENTS = os.path.join(ROOT, 'assets', 'shared', 'images', 'overworld', 'events')
SOUNDS = os.path.join(ROOT, 'assets', 'shared', 'sounds', 'events')
SOURCE = os.path.join(ROOT, '.claude', 's3k')
FFMPEG = r'C:\Program Files\Krita (x64)\bin\ffmpeg.exe'

KEY = (131, 76, 158)  # el fondo de la hoja
TILE, EDGE = 128, 64
RATE = 44100


def wall():
    sheet = np.array(Image.open(os.path.join(SOURCE, 'muro_sonic3.png')).convert('RGB'))
    top, mid, bottom = [sheet[y:y + 256, 24:24 + TILE] for y in (500, 764, 1028)]
    # el borde de arriba acaba siendo ya el bloque del medio, y el de abajo empieza siendolo: con estas dos franjas empalma
    assert (top[EDGE:TILE] == mid[EDGE:TILE]).all() and (bottom[:TILE] == mid[:TILE]).all()
    strip = np.concatenate([top[:EDGE], mid[:TILE], bottom[256 - EDGE:]])
    both = np.concatenate([strip, strip[:, ::-1]], axis=1)
    alpha = np.where((both == KEY).all(2), 0, 255).astype(np.uint8)
    rgba = np.dstack([np.where(alpha[..., None] > 0, both, 0).astype(np.uint8), alpha])
    Image.fromarray(rgba, 'RGBA').save(os.path.join(EVENTS, 'firewall.png'), optimize=True)


def original(number):
    with wave.open(os.path.join(SOURCE, 'zip', 'S3K_%s.wav' % number)) as file:
        assert file.getsampwidth() == 2 and file.getframerate() == RATE and file.getnchannels() == 2
        raw = file.readframes(file.getnframes())
    return np.frombuffer(raw, '<i2').reshape(-1, 2).astype(np.float64) / 32768


def rms(sound):
    return float(np.sqrt((sound ** 2).mean()))


def level(sound, decibels):
    """Al volumen pedido (RMS), sin pasar de -1 dB de pico."""
    gain = 10 ** (decibels / 20) / rms(sound)
    return sound * min(gain, 10 ** (-1 / 20) / np.abs(sound).max())


def loudest(sound):
    """El RMS de su cuarto de segundo mas fuerte: en los golpes sueltos es lo que se oye."""
    step = RATE // 4
    return max(rms(sound[i:i + step]) for i in range(0, max(1, len(sound) - step // 2), step))


def save(name, sound):
    path = os.path.join(SOUNDS, name + '.ogg')
    pcm = (np.clip(sound, -1, 1) * 32767).astype('<i2').tobytes()
    subprocess.run([FFMPEG, '-hide_banner', '-loglevel', 'error', '-y', '-f', 's16le', '-ac', '2', '-ar', str(RATE), '-i', '-',
                    '-c:a', 'vorbis', '-strict', '-2', '-q:a', '6', path], input=pcm, check=True)


def hit(number, decibels):
    """Un golpe suelto, con su cuarto mas fuerte a `decibels`."""
    sound = original(number)
    return level(sound, decibels + 20 * np.log10(rms(sound) / loudest(sound)))


def rise():
    """El muro que sube: CC, que ruge, con C2 encima; y se apaga para dejar paso al bucle."""
    roar, fire = original('CC_sus'), original('C2_sus')
    length = int(4.0 * RATE)
    mix = roar[:length] + fire[:length]
    fade = np.ones(length)
    tail = int(1.4 * RATE)
    fade[-tail:] = np.linspace(1, 0, tail) ** 1.5
    return level(mix * fade[:, None], -12.2)


def loop():
    """C2 cerrado sobre si mismo: el final se funde con el principio y no salta al repetir."""
    sound = original('C2_sus')
    cross = int(0.5 * RATE)
    head, body, tail = sound[:cross], sound[cross:-cross], sound[-cross:]
    t = np.linspace(0, np.pi / 2, cross)[:, None]
    return level(np.concatenate([body, tail * np.cos(t) + head * np.sin(t)]), -20.5)


if __name__ == '__main__':
    wall()
    save('fire_catch', hit('43', -9))
    save('fire_wall', rise())
    save('fire_loop', loop())
    save('fire_chase', level(loop(), -10.5))  # la persecucion de Cataclysm: el mismo, para oirlo por encima de la musica (el, 26/12/2026)
    save('fire_burst', hit('48', -14))
    print('hecho')
