"""Los sonidos de Sonic 3 & Knuckles que eligio el usuario, de oido, el 26/12/2026 (docs/specs/engine-changes.md, «Sonidos de Sonic 3»).

El zip lo mando el (sonidos extraidos por Mr Lange; SEGA) y esta abierto en `.claude/s3k/zip/` (local, fuera de git), por numero. Salen en `sounds/s3k/`, cada uno
al volumen del que sonaba antes en ese sitio, asi que en el codigo solo cambia el nombre. Los del incendio van con `build_world13_fire.py`, y el checkpoint y la
aparicion de Raymond, con los de plataformas.

    python -B tools/build_s3k_sounds.py      -> despues, python tools/check_sounds.py assets/shared/sounds/s3k
"""
import os
import shutil
import subprocess
import wave
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOUNDS = os.path.join(ROOT, 'assets', 'shared', 'sounds')
SOURCE = os.path.join(ROOT, '.claude', 's3k', 'zip')
FFMPEG = r'C:\Program Files\Krita (x64)\bin\ffmpeg.exe'
RATE = 44100
# nombre: (numero, el que sonaba, segundos como mucho)
LIST = {
    'recharge': ('41', 'w10/recharge', None),    # Hito Mania, la bateria se recarga
    'shutdown': ('85', 'w10/shutdown', None),    # Hito Mania, el movil se apaga
    'bolt': ('79', 'w7/powercut', None),         # Midnight, se va la luz
    'ice': ('80', 'w13/chill', None),            # Thermal Shock, la nota de hielo
    'boom': ('4E', 'w1x/boom', None),            # las bombas de Whitty y el medidor de Thermal Shock
    'bumper': ('AA', 'w1x/return', None),        # devolver una bomba
    'quake': ('CB_sus', 'events/rumble', 3.6),   # W10, tiembla el pantano (el temblor dura 3,4 s)
    'collapse': ('59', 'overworld/plank', None),  # W12, se suelta la primera tabla
    'ghost': ('92', 'events/pop', None),         # W7, los primeros ojos
    'super': ('9F', 'danmaku/spell', None),      # la estrella
    'ring_loss': ('B9', 'danmaku/damage', None),  # un anillo salva de un fallo
    'register': ('B0', 'cards/equip', None),     # vender
}


def level(x):
    """Volumen medio de lo que suena (sin contar los silencios)."""
    peak = np.abs(x).max()
    return np.sqrt((x[np.abs(x) > peak * 0.05] ** 2).mean())


def read(path):
    raw = subprocess.run([FFMPEG, '-v', 'error', '-i', path, '-ac', '1', '-ar', str(RATE), '-f', 'f32le', '-'], capture_output=True, check=True).stdout
    return np.frombuffer(raw, '<f4').astype(float)


def make(name):
    code, before, seconds = LIST[name]
    with wave.open(os.path.join(SOURCE, 'S3K_%s.wav' % code)) as w:
        assert w.getsampwidth() == 2 and w.getframerate() == RATE
        x = np.frombuffer(w.readframes(w.getnframes()), '<i2').astype(float).reshape(-1, w.getnchannels()) / 32768
    loud = np.where(np.abs(x).max(1) > 0.002)[0]
    x = x[loud[0]:loud[-1] + 1].copy()  # sin el silencio de los lados
    if seconds and len(x) > seconds * RATE:
        x = x[:int(seconds * RATE)]
        fade = int(0.5 * RATE)
        x[-fade:] *= np.linspace(1, 0, fade)[:, None]
    gain = min(level(read(os.path.join(SOUNDS, before + '.ogg'))) / level(x.mean(1)), 0.94 / np.abs(x).max())
    out = os.path.join(SOUNDS, 's3k', name + '.ogg')
    x = np.repeat(x, 2, axis=1) if x.shape[1] == 1 else x
    subprocess.run([FFMPEG, '-v', 'error', '-y', '-f', 'f32le', '-ar', str(RATE), '-ac', '2', '-i', '-', '-c:a', 'vorbis', '-strict', '-2', '-b:a', '128k', out],
                   input=(x * gain).astype('<f4').tobytes(), check=True)
    print('%-10s S3K_%-7s %4.2f s %+5.1f dB' % (name, code, len(x) / RATE, 20 * np.log10(gain)))
    return out


if __name__ == '__main__':
    os.makedirs(os.path.join(SOUNDS, 's3k'), exist_ok=True)
    made = [make(name) for name in LIST]
    # la build de pruebas lee los assets de la debug; la release no se toca aqui
    target = os.path.join(ROOT, 'export', 'debug', 'windows', 'bin', 'assets', 'shared', 'sounds', 's3k')
    if os.path.isdir(os.path.dirname(target)):
        os.makedirs(target, exist_ok=True)
        for path in made:
            shutil.copy2(path, target)
