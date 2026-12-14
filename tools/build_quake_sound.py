"""Hace el sonido del terremoto del mapa (13/12/2026): la isla de Bowser de W2X, que sale del mar al abrirse el camino a su cueva.

Uso:  python tools/build_quake_sound.py
Escribe assets/shared/sounds/overworld/quake.ogg. Es sintetizado: ruido grave que crece, un golpe por cada roca que sale, el
agua al subir la isla y un golpe final. Los tiempos son los de OverworldState (QUAKE_*): si cambian alli, cambiarlos aqui.
"""
import os
import subprocess
import tempfile
import wave

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'assets', 'shared', 'sounds', 'overworld', 'quake.ogg')
FFMPEG = 'C:/Program Files/Krita (x64)/bin/ffmpeg.exe'  # el unico ffmpeg del equipo
RATE = 44100
LENGTH = 12.8

ROCKS_AT, ROCKS_TIME, ROCKS = 2.0, 3.0, 13  # QUAKE_ROCKS_AT, QUAKE_ROCKS_TIME y las rocas del cerco
MAIN_AT, END_AT = 5.6, 10.2                 # QUAKE_MAIN_AT, QUAKE_END_AT

rng = np.random.default_rng(20261213)
t = np.arange(int(RATE * LENGTH)) / RATE


def band(low, high):
    """Ruido entre esas frecuencias, a volumen 1."""
    spectrum = np.fft.rfft(rng.standard_normal(len(t)))
    freqs = np.fft.rfftfreq(len(t), 1 / RATE)
    gain = 1 / (1 + (low / np.maximum(freqs, 1)) ** 6) / (1 + (freqs / high) ** 6)
    noise = np.fft.irfft(spectrum * gain, len(t))
    return noise / np.max(np.abs(noise))


def curve(points):
    return np.interp(t, [p[0] for p in points], [p[1] for p in points])


def hit(at, freq, drop, decay, volume):
    """Un golpe grave: un tono que cae de `freq` a `freq - drop` y se apaga."""
    x = np.maximum(t - at, 0)
    tone = np.sin(2 * np.pi * ((freq - drop) * x + drop * decay * 0.5 * (1 - np.exp(-x / (decay * 0.5)))))
    return volume * tone * np.exp(-x / decay) * (t >= at) * np.minimum(1, x / 0.004)


def channel():
    tremble = 0.72 + 0.28 * np.abs(band(3, 11)) * 2.2  # el temblor no es parejo: va a tirones
    level = curve([(0, 0), (1.4, 0.34), (ROCKS_AT, 0.36), (MAIN_AT, 0.5), (MAIN_AT + 1.2, 0.8), (END_AT, 1), (END_AT + 0.5, 0.55), (LENGTH - 0.3, 0)])
    sound = band(28, 120) * level * tremble * 1.5
    sound += band(140, 420) * level ** 1.6 * tremble * 0.5  # la piedra
    water = curve([(0, 0), (ROCKS_AT, 0), (ROCKS_AT + 0.5, 0.08), (MAIN_AT, 0.1), (MAIN_AT + 1.5, 0.3), (END_AT, 0.36), (END_AT + 1.6, 0.06), (LENGTH - 0.4, 0)])
    sound += band(900, 4200) * water * 0.55
    crack = band(300, 2600)
    for i in range(ROCKS):
        at = ROCKS_AT + ROCKS_TIME * i / (ROCKS - 1)
        sound += hit(at, 92 + 6 * (i % 3), 40, 0.13, 0.42)
        x = np.maximum(t - at, 0)
        sound += crack * np.exp(-x / 0.07) * (t >= at) * 0.34
    sound += hit(END_AT, 88, 52, 0.62, 1.15)
    x = np.maximum(t - END_AT, 0)
    sound += crack * np.exp(-x / 0.28) * (t >= END_AT) * 0.5
    return sound


def main():
    stereo = np.stack([channel(), channel()], axis=1)
    middle = stereo.mean(axis=1, keepdims=True)
    stereo = np.tanh((middle * 0.7 + stereo * 0.3) * 1.1)  # casi todo en el centro, como un ruido grave de verdad
    stereo *= 0.82 / np.max(np.abs(stereo))
    handle, temp = tempfile.mkstemp(suffix='.wav')
    os.close(handle)
    try:
        with wave.open(temp, 'wb') as out:
            out.setnchannels(2)
            out.setsampwidth(2)
            out.setframerate(RATE)
            out.writeframes((stereo * 32767).astype('<i2').tobytes())
        subprocess.run([FFMPEG, '-hide_banner', '-loglevel', 'error', '-y', '-i', temp, '-c:a', 'vorbis', '-strict', '-2', '-q:a', '5', OUT], check=True)
    finally:
        os.remove(temp)
    print('-> ' + os.path.relpath(OUT, ROOT))


if __name__ == '__main__':
    main()
