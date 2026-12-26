"""El sonido de las notas de anillo (la tecla del medio; states/stages/objects/SpaceNotes): python tools/build_ring_note_sound.py

Una palmada fuerte, elegida por el usuario entre ocho (25/12/2026): tres golpes de ruido casi juntos, como dos manos, y un poco de sala. Sintetizada.
Salida: assets/shared/sounds/ring_note.ogg. Despues, python tools/check_sounds.py.
"""
import math, os, subprocess, tempfile, wave
import numpy as np
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FFMPEG = 'C:/Program Files/Krita (x64)/bin/ffmpeg.exe'
RATE = 44100
LEVEL = 0.38  # la fuerza de sus 90 ms mas altos

def band(a, low, high):
    F = np.fft.rfft(a); f = np.fft.rfftfreq(len(a), 1 / RATE)
    return np.fft.irfft(F / (1 + (low / np.maximum(f, 1)) ** 6) / (1 + (f / high) ** 6), len(a))

def make():
    rng = np.random.default_rng(11)
    noise = lambda n: rng.normal(0, 1, n)
    t = np.arange(int(RATE * 0.22)) / RATE
    env = sum(g * np.where(t >= d, np.exp(-(t - d) * k), 0) for d, g, k in ((0, .7, 330), (.0095, .8, 330), (.020, 1, 62)))
    x = band(noise(len(t)), 850, 2900) * env + .35 * band(noise(len(t)), 2500, 9000) * env
    r = np.arange(int(RATE * 0.16)) / RATE  # la sala
    room = noise(len(r)) * np.exp(-r * 26); room /= np.sqrt((room ** 2).sum()); n = len(x) + len(room)
    x = np.pad(x, (0, len(room))) + .22 * np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(band(room, 400, 5000), n), n)
    e = np.nonzero(np.abs(x) > np.abs(x).max() * .04)[0]; x = x[max(0, e[0] - 40):e[-1] + 1].copy()
    n = min(len(x), 900); x[-n:] *= np.linspace(1, 0, n)
    y = band(np.pad(x, (0, RATE // 5)), 300, 9000) ** 2; w = int(.09 * RATE)
    return np.tanh(x * LEVEL / math.sqrt(np.convolve(y, np.ones(w) / w).max()) * 1.05) / 1.02

if __name__ == '__main__':
    x = np.concatenate([make(), np.zeros(int(RATE * .06))])
    with tempfile.TemporaryDirectory() as tmp:
        raw = os.path.join(tmp, 'a.wav')
        with wave.open(raw, 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE); w.writeframes((x * 32000).astype(np.int16).tobytes())
        subprocess.run([FFMPEG, '-v', 'error', '-y', '-i', raw, '-ac', '2', '-c:a', 'vorbis', '-strict', '-2', '-q:a', '7', os.path.join(ROOT, 'assets', 'shared', 'sounds', 'ring_note.ogg')], check=True, stdin=subprocess.DEVNULL)
