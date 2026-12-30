"""Cuanto silencio lleva delante cada tema del mapa -> music/starts.json ({"overworld/world5": 2780}). Lo salta backend/MusicLoops.
El usuario, 30/12/2026: el tema de W5 tardaba en empezar (llevaba 2,9 s de silencio; tambien W2X, W1X, W13 y el Star Road). El .ogg no se toca.
Uso: python tools/music_starts.py"""
import array
import glob
import json
import math
import os
import subprocess

FF = 'C:/Program Files/Krita (x64)/bin/ffmpeg.exe'
HERE = 'assets/shared/music/'
RATE = 8000
STEP = 160  # 20 ms
QUIET = -55  # dB
MIN = 300  # ms: menos que esto no se nota

out = {}
for path in sorted(glob.glob(HERE + 'overworld/*.ogg')):
    raw = subprocess.run([FF, '-loglevel', 'error', '-t', '8', '-i', path, '-ac', '1', '-ar', str(RATE), '-f', 's16le', '-'], capture_output=True, check=True).stdout
    data = array.array('h', raw)
    for i in range(0, len(data) - STEP, STEP):
        rms = math.sqrt(sum(x * x for x in data[i:i + STEP]) / STEP)
        if rms > 0 and 20 * math.log10(rms / 32768) > QUIET:
            ms = i * 1000 // RATE - 60
            if ms >= MIN:
                out['overworld/' + os.path.basename(path)[:-4]] = ms
            break
with open(HERE + 'starts.json', 'w', encoding='utf-8', newline='\n') as f:
    json.dump(out, f, indent='\t', sort_keys=True)
    f.write('\n')
print(out)
